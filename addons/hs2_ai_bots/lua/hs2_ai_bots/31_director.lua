-- Coarse delayed director hints. Never inject an opponent entity, exact
-- position, LOS, sound event, aura or lastSeen into the individual AI.
local enabledDirector=CreateConVar("hs2_ai_director","1",FCVAR_ARCHIVE,"Enable coarse director hints",0,1)
local intervalCV=CreateConVar("hs2_ai_director_interval","20",FCVAR_ARCHIVE,"Mean hint interval",8,60)
local radiusCV=CreateConVar("hs2_ai_director_radius","650",FCVAR_ARCHIVE,"Search region radius",350,1400)
local samples,delayed={},{}
local sampleAt,nextSearch=0,0
local round
local function cell(pos)
    local x,y,z=math.floor(pos.x/640),math.floor(pos.y/640),math.floor(pos.z/192)
    return x..":"..y..":"..z,Vector((x+0.5)*640,(y+0.5)*640,(z+0.5)*192)
end
function directorUpdate(now)
    if not active() or not enabledDirector:GetBool() then
        samples={}; delayed={}; round=nil; sampleAt=0; nextSearch=0
        return
    end
    if round~=HS2.RoundStartTime then
        samples={}; delayed={}; round=HS2.RoundStartTime; sampleAt=0; nextSearch=0
    end
    if now<sampleAt then return end
    sampleAt=now+4; delayed=samples; samples={}
    for _,p in ipairs(player.GetAll()) do
        local teamID=p:Team()
        if (teamID==TEAM_HS_KILLER or teamID==TEAM_HS_SURVIVOR) and playing(p,teamID) then
            local id,center=cell(p:GetPos())
            local bucket=samples[teamID] or {}; samples[teamID]=bucket
            local old=delayed[teamID] and delayed[teamID][id]
            local item=bucket[id] or {id=id,center=center,count=0,since=old and old.since or now,at=now}
            item.count=item.count+1; bucket[id]=item
        end
    end
end
local function interval()
    return intervalCV:GetFloat()*(GetGlobalBool("HS2_LMS",false) and 0.75 or 1)*math.Rand(0.8,1.2)
end
local function clearGoal(s)
    if s.directorGoal and s.pathGoal==s.directorGoal then
        s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.pathPartial=nil
        s.portalSteer=nil; s.localPathPatch=nil; s.detour=nil; s.steer=nil; s.pathRetryAt=0
    end
    s.directorGoal=nil
end
local function markVisited(s,q,now,duration)
    s.directorVisited=s.directorVisited or {}
    s.directorVisited[sectorID(q)]=now+duration
    for id,t in pairs(s.directorVisited) do if t<=now then s.directorVisited[id]=nil end end
end
function directorRouteFailed(s,now)
    if not s.directorGoal then return end
    markVisited(s,s.directorGoal,now,50)
    s.directorGoal=nil; s.directorHint=nil; s.directorNext=now+6; s.directorInfo=nil
end
local function newHint(p,s,now)
    local killer=p:Team()==TEAM_HS_KILLER
    local enemyTeam=killer and TEAM_HS_SURVIVOR or TEAM_HS_KILLER
    local best,bestScore
    for _,item in pairs(delayed[enemyTeam] or {}) do
        local age=now-item.at
        if age>=3 and age<=12 then
            local d=p:GetPos():Distance(item.center)
            local score=-d+math.Rand(0,100)
            if killer then
                score=math.min(now-item.since,60)*8+item.count*60-math.min(d,6000)*0.065+math.Rand(0,160)
                if s.directorLastCell==item.id and (s.directorLastUntil or 0)>now then score=score-600 end
                for other,o in pairs(states) do
                    if other~=p and playing(other,TEAM_HS_KILLER) and o.directorHint
                        and o.directorHint.id==item.id and o.directorHint.untilTime>now then score=score-1000 end
                end
            end
            if not bestScore or score>bestScore then best,bestScore=item,score end
        end
    end
    if not best then return nil end
    return {id=best.id,center=best.center,radius=radiusCV:GetFloat(),
        untilTime=now+(killer and 30 or 24),remaining=killer and 3 or 0}
end
function directorRefresh(p,s,enemy,now)
    if not enabledDirector:GetBool() then
        clearGoal(s); s.directorHint=nil; s.directorInfo=nil; s.directorNext=nil
        return
    end
    if IsValid(enemy) or (s.seenUntil or 0)>now then
        clearGoal(s); s.directorHint=nil; s.directorInfo=nil
        -- Start the respite once, rather than roll randomness every tick.
        if not s.directorCombat then s.directorCombat=true end
        return
    end
    if s.directorCombat then s.directorCombat=nil; s.directorNext=now+interval() end
    local h=s.directorHint
    if h and now>=h.untilTime then clearGoal(s); s.directorHint=nil; h=nil end
    if not h and now>=(s.directorNext or 0) then
        h=newHint(p,s,now); s.directorHint=h
        s.directorNext=now+(h and interval() or 4)
        if h and p:Team()==TEAM_HS_KILLER then
            s.directorLastCell=h.id; s.directorLastUntil=now+45
        end
    end
    s.directorInfo=h and (p:Team()==TEAM_HS_KILLER and ("Director search "..h.remaining) or "Director danger region") or nil
end
function directorCandidate(s,q,now)
    local h=s.directorHint
    if not enabledDirector:GetBool() or not h or now>=h.untilTime then return nil end
    local delta=q-h.center
    if math.abs(delta.z)>192 or delta:Length2D()>h.radius then return nil end
    if s.directorVisited and (s.directorVisited[sectorID(q)] or 0)>now then return nil end
    return 650*(1-delta:Length2D()/h.radius)
end
function directorDangerCost(p,s,q,now)
    if p:Team()~=TEAM_HS_SURVIVOR or not enabledDirector:GetBool() then return 0 end
    local h=s.directorHint
    if not h or now>=h.untilTime or math.abs(q.z-h.center.z)>192 then return 0 end
    return math.max(0,1-(q-h.center):Length2D()/h.radius)*650
end
function directorSearchGoal(p,s,now)
    local h=s.directorHint
    if not enabledDirector:GetBool() or not h or h.remaining<=0 or now>=h.untilTime then return nil end
    local q=s.directorGoal
    if q then
        local path,index=s.path,s.pathIndex or 1
        local final=not path or s.pathGoal~=q or index>=#path and not (path.tight and path.tight[index])
            and not (path.mustLand and path.mustLand[index])
        if final and sweptArrival(p,q,nil,normalWaypointRadius(),false,false) then
            markVisited(s,q,now,50); h.remaining=h.remaining-1; clearGoal(s); q=nil
        elseif now<(s.directorGoalUntil or 0) then return q
        else
            markVisited(s,q,now,25); h.remaining=h.remaining-1; clearGoal(s); q=nil
        end
    end
    if h.remaining<=0 then s.directorHint=nil; s.directorInfo=nil; return nil end
    -- Do not interrupt a normal patrol in the middle of a committed
    -- doorway, stair flight or temporary collision-checked bypass.
    local path,index=s.path,s.pathIndex or 1
    local portal=s.portalSteer
    if (portal and path and path.portalPairs and path.portalPairs[index]==portal.pair and now<portal.untilTime)
        or activeLocalPatch(s,now) or stairPathPoint(s) or stairArea(s.currentArea) then return nil end
    if now<nextSearch or now<(s.directorTry or 0) then return nil end
    nextSearch=now+0.4; s.directorTry=now+2.5
    q=patrol(p,nil,now,false,"director")
    if not q then h.remaining=h.remaining-1; if h.remaining<=0 then s.directorHint=nil; s.directorInfo=nil end; return nil end
    s.directorGoal=q; s.directorGoalUntil=now+18
    s.path=nil; s.pathGoal=nil; s.pathIndex=nil; s.pathRetryAt=0
    s.portalSteer=nil; s.localPathPatch=nil; s.detour=nil; s.steer=nil
    s.patrol=nil; s.patrolAt=0; s.previewPatrol=nil; s.previewFor=nil; s.flowLead=nil
    s.directorInfo="Director search "..h.remaining
    return q
end
