-- V14: bounded directed escape-graph lookahead; no omniscient enemy coordinates.
function escapeExitScore(p,s,node,graph,enemy,now)
    local id=node.a:GetID(); local origin=node.a:GetCenter()
    local parent=node.parent
    local visited={[id]=true}; if parent then visited[parent]=true end
    local queue={{id=id,depth=0}}; local n=1; local far=0; local outlets=0
    while n<=#queue and n<=22 do
        local item=queue[n]; n=n+1
        for _,k in ipairs(graph[item.id] or {}) do
            if not visited[k] then
                visited[k]=true
                local a=graph.areas[k]
                if a then
                    local q=a:GetCenter(); local distance=q:Distance(origin)
                    if not enemy or q:Distance(enemy)>math.max(140,origin:Distance(enemy)-260) then
                        far=math.max(far,distance)
                        if distance>=230 then outlets=outlets+1 end
                        if item.depth<5 and #queue<32 then queue[#queue+1]={id=k,depth=item.depth+1} end
                    end
                end
            end
        end
    end
    -- An isolated end is a last resort, not a desirable hiding spot. A narrow
    -- corridor with a continuation is allowed even if there is only one exit.
    if #queue==1 then return -1600 end
    if far<120 then return -900 end
    return math.min(far,450)*1.5+math.min(outlets,4)*90
end
-- A remembered threat across a solid world wall is not an open melee
-- radius. Only relax the planar test if all sampled points are shielded.
-- Limit extra brush traces globally; no hidden entity positions are read.
local wallSafetyCache={}
local wallSafetyUntil=0
local wallSafetyBudget=0
local function wallShielded(pos,q,enemy,t)
    local now=CurTime()
    if now>=wallSafetyUntil then wallSafetyCache={}; wallSafetyUntil=now+0.12; wallSafetyBudget=16 end
    local function key(v) return math.floor(v.x/4)..":"..math.floor(v.y/4)..":"..math.floor(v.z/4) end
    local k=key(pos).."|"..key(q).."|"..key(enemy)
    if wallSafetyCache[k]~=nil then return wallSafetyCache[k] end
    if wallSafetyBudget<=0 then return false end
    wallSafetyBudget=wallSafetyBudget-1
    local src=enemy+Vector(0,0,36)
    local function behindWall(point)
        local dest=point+Vector(0,0,36)
        local tr=util.TraceLine({start=src,endpos=dest,mask=MASK_SOLID_BRUSHONLY})
        return tr.HitWorld and not tr.StartSolid and not tr.AllSolid
            and tr.HitPos:DistToSqr(dest)>12^2 and tr.HitPos:DistToSqr(src)>8^2
    end
    local safe=behindWall(pos) and behindWall(pos+(q-pos)*t) and behindWall(q)
    wallSafetyCache[k]=safe
    return safe
end
function escapeSegmentSafe(pos,q,enemy)
    if not enemy then return true end
    local d=q-pos; d.z=0
    local e=enemy-pos; e.z=0
    local t=math.Clamp(e:Dot(d)/math.max(1,d:LengthSqr()),0,1)
    if d:Length2D()<5 then return true end
    local near=(e-d*t):Length2D()
    local start=e:Length2D()
    local finish=(q-enemy):Length2D()
    if math.abs(enemy.z-pos.z)>100 and math.abs(enemy.z-q.z)>100 then return true end
    -- Reject a crossing through the threat, not merely penalize it. An
    -- already close survivor may sidestep or move away, but not move inward.
    local safe
    if start<180 then
        -- Permit a genuine lateral step in a corridor, including short nodes.
        safe=near>=start-6 and finish>=start-3 and (finish>=start+6 or e:Dot(d)<=0)
    else
        safe=not (t>0.02 and near<math.min(190,start*0.88)) and near>=math.min(180,start*0.9)
    end
    if safe then return true end
    return wallShielded(pos,q,enemy,t)
end

local jukes=CreateConVar("hs2_ai_jukes","1",FCVAR_ARCHIVE,"Allow checked survivor feints",0,1)
local ambushes=CreateConVar("hs2_ai_ambushes","1",FCVAR_ARCHIVE,"Allow brief killer corner ambushes",0,1)
local function clearTacticalRoute(s)
    s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.pathRetryAt=0
    s.portalSteer=nil; s.localPathPatch=nil; s.detour=nil; s.detourUntil=0
    s.way=nil; s.steer=nil; s.stop=false
end
local function flatGround(p,q,z)
    local floor=groundPoint(p,q)
    if floor and math.abs(floor.z-z)<=p:GetStepSize()+3 and freeSpot(p,floor) then return floor end
end
local function useJuke(p,s,j,now)
    s.way=j.points[j.index]; s.steer=nil; s.stop=false; s.sprint=true; s.duck=false
    s.goal=j.points[2]; s.goalUntil=now+1.5; s.moveIntent=now+0.8
    s.waypointDetail=j.index==1 and "juke feint" or "juke exit"; s.waypointDetailUntil=now+1
end
function cancelJuke(s,now)
    s.juke=nil; clearTacticalRoute(s); s.fleeAt=0; s.fleeTry=0; s.nextThink=0
end
function advanceJuke(p,s,now)
    local j=s.juke
    if not j then return false end
    if not jukes:GetBool() or now>=j.untilTime or not s.lastSeen or (s.seenUntil or 0)<=now
        or s.doorPlan or s.hop or s.drop or s.unstuck then cancelJuke(s,now); return false end
    local pos=p:GetPos(); local q=j.points[j.index]
    if not escapeSegmentSafe(pos,q,s.lastSeen) then cancelJuke(s,now); return false end
    if (pos-q):Length2D()<=math.Clamp(p:GetVelocity():Length2D()*0.10+9,16,30) and math.abs(pos.z-q.z)<=p:GetStepSize()+3 then
        if j.index==2 then cancelJuke(s,now); return false end
        if not escapeSegmentSafe(pos,j.points[2],s.lastSeen) or not doorSegment(p,pos,j.points[2],false) then
            cancelJuke(s,now); return false
        end
        j.index=2; j.checkAt=now+0.22
    end
    useJuke(p,s,j,now)
    return true
end
function survivorJuke(p,s,enemy,now)
    if s.juke then
        if not advanceJuke(p,s,now) then return false end
        local j=s.juke
        if now>=(j.checkAt or 0) then
            j.checkAt=now+0.22
            if not doorSegment(p,p:GetPos(),j.points[j.index],false) then cancelJuke(s,now); return false end
        end
        return true
    end
    if not jukes:GetBool() or now<(s.jukeAt or 0) or not playing(enemy,TEAM_HS_KILLER)
        or not s.lastSeen or s.doorPlan or s.hop or s.drop or s.unstuck or not p:OnGround()
        or nearNarrowPortal(p,s) or staminaFraction(p)<0.25 or s.recover
        or p.HS2_NGAim or p.HS2_LuckAiming or (s.shoveUntil or 0)>now then return false end
    local pos=p:GetPos(); local away=pos-s.lastSeen; away.z=0
    local d=away:Length2D()
    if d<125 or d>340 or math.abs(pos.z-s.lastSeen.z)>60 then return false end
    s.jukeAt=now+math.Rand(6,10)
    local bad=s.lookRoute and not escapeSegmentSafe(pos,s.lookRoute,s.lastSeen)
    if not bad and math.Rand(0,1)>0.30 then return false end
    away:Normalize()
    local side=Vector(-away.y,away.x,0)
    local sign=math.random(0,1)==0 and -1 or 1
    for _,v in ipairs({sign,-sign}) do
        -- Briefly show one direction, then cut away in the opposite direction.
        -- Neither leg is allowed to cross the known kill radius.
        local a=flatGround(p,pos+away*48+side*v*72,pos.z)
        local b=flatGround(p,pos+away*180-side*v*65,pos.z)
        if a and b and escapeSegmentSafe(pos,a,s.lastSeen) and escapeSegmentSafe(a,b,s.lastSeen)
            and doorSegment(p,pos,a,false) and doorSegment(p,a,b,false) then
            clearTacticalRoute(s)
            local j={points={a,b},index=1,untilTime=now+1.9,checkAt=now+0.22}
            s.juke=j; useJuke(p,s,j,now)
            return true
        end
    end
    return false
end

function killerAmbush(p,s,enemy,now)
    local pos=p:GetPos()
    local phase=s.musicPhase or 0
    local a=s.ambush
    if a then
        local detected=IsValid(enemy) or phase>=4
        if not ambushes:GetBool() or GetGlobalBool("HS2_LMS",false) or detected or now>=a.untilTime
            or s.doorPlan or s.unstuck or s.hop or s.drop then
            s.ambush=nil; s.ambushAt=now+math.Rand(22,35); clearTacticalRoute(s)
            s.lookYaw=nil; s.lookUntil=nil; s.lookReached=nil; s.patrolTry=0
            if detected then
                s.ambushRushUntil=now+3
                if not IsValid(enemy) then s.patrol=a.peek; s.patrolAt=now+5 end
            else
                rememberRoam(s,a.point,now); s.patrol=nil; s.patrolAt=0
            end
            return false
        end
        if a.phase=="approach" then
            if (pos-a.point):Length2D()<=12 then
                a.phase="wait"; a.untilTime=now+math.Rand(3,6)
            elseif not clearWay(p,a.point) then
                s.ambush=nil; s.ambushAt=now+20; clearTacticalRoute(s); return false
            else
                s.way=a.point; s.stop=false; s.sprint=false; s.goal=a.point; s.goalUntil=now+1
                s.moveIntent=now+1
                return true
            end
        end
        s.way=nil; s.steer=nil; s.stop=true; s.sprint=false; s.attack=false; s.moveIntent=0
        s.duck=canDuck(p); s.lookYaw=(a.watch-pos):Angle().y; s.lookUntil=now+0.55
        return true
    end
    if not ambushes:GetBool() or GetGlobalBool("HS2_LMS",false) or IsValid(enemy) or phase>=4
        or s.doorPlan or s.unstuck or s.hop or s.drop or not p:OnGround() or forcedExplore(s,now)
        or now<(s.ambushAt or 0) or nearNarrowPortal(p,s) then return false end
    -- Do not interrupt a genuine remembered visual chase to camp.
    local sound=(s.heardUntil or 0)>now and s.heardPos
    if chaseMomentum(s,now) or (s.seenUntil or 0)>now and not sound then return false end
    if phase<2 and not sound then return false end
    s.ambushAt=now+math.Rand(12,20)
    if math.Rand(0,1)>0.60 then return false end
    local dir=sound and sound-pos or (s.lookRoute and s.lookRoute-pos or p:EyeAngles():Forward()*160)
    dir.z=0
    if dir:Length2D()<20 then return false end
    dir:Normalize()
    local watch=pos+dir*150
    local h=Vector(0,0,42)
    local function obstructed(from,to)
        return util.TraceLine({start=from+h,endpos=to+h,mask=MASK_SOLID_BRUSHONLY,filter=p}).Hit
    end
    if obstructed(pos,watch) then return false end
    local side=Vector(-dir.y,dir.x,0)
    for _,sign in ipairs({1,-1}) do
        for _,distance in ipairs({65,100}) do
            local q=flatGround(p,pos-dir*28+side*distance*sign,pos.z)
            if q and (q-pos):Length2D()>35 and clearWay(p,q) and obstructed(q,watch)
                and doorSegment(p,q,pos,false) and cover(p,q)>=2 then
                clearTacticalRoute(s)
                s.ambush={point=q,peek=pos,watch=watch,phase="approach",untilTime=now+2.6}
                s.way=q; s.goal=q; s.goalUntil=now+1; s.sprint=false; s.moveIntent=now+1
                return true
            end
        end
    end
    return false
end
