-- V12: bounded prediction, target allocation, exploration memory, round policy.
function targetPenalty(p,other,previous,now)
    if p:Team()~=TEAM_HS_KILLER then return 1 end
    local multiplier=1
    for ally,o in pairs(states) do
        if ally~=p and owned(ally) and playing(ally,TEAM_HS_KILLER) and o.enemy==other and (o.enemyClaimUntil or 0)>now then
            -- If both already claimed the same target, the lower ID keeps it.
            if previous~=other or ally:EntIndex()<p:EntIndex() then multiplier=multiplier*5 end
        end
    end
    return multiplier
end
function chaseGoal(p,s,enemy,reason,now)
    local pos=enemy:GetPos()
    local old=s.observedPos
    local dt=now-(s.observedAt or now)
    local velocity
    if s.observedEnemy==enemy and old and dt>0.08 and dt<1.6 then
        velocity=(pos-old)/dt; velocity.z=0
        -- Filter noisy position samples, but immediately accept a real turn.
        local prev=s.chaseVelocity
        if prev and prev:Dot(velocity)>0 and prev:Length2D()>35 and velocity:Length2D()>35 then
            velocity=prev*0.35+velocity*0.65
        end
    end
    s.chaseVelocity=reason=="LOS" and velocity or nil
    s.observedEnemy=enemy; s.observedPos=pos; s.observedAt=now
    if not predictChase:GetBool() or reason~="LOS" or not velocity then return pos end
    local speed=velocity:Length2D()
    local distance=p:GetPos():Distance(pos)
    if speed<55 or speed>850 or distance<145 then return pos end
    local lead=math.Clamp(distance/650,0.18,0.60)
    local offset=velocity:GetNormalized()*math.min(speed*lead,150)
    local q=pos+offset
    -- Predict only along a traversable visible segment, never query future hidden positions.
    local ray=util.TraceLine({start=pos+Vector(0,0,24),endpos=q+Vector(0,0,24),mask=MASK_PLAYERSOLID,filter=filter(p,enemy)})
    if blocked(ray) then return pos end
    local floor=util.TraceLine({start=q+Vector(0,0,24),endpos=q-Vector(0,0,48),mask=MASK_PLAYERSOLID,filter=filter(p,enemy)})
    if not floor.Hit or floor.StartSolid or floor.HitNormal.z<0.6 then return pos end
    local landing=floor.HitPos
    if math.abs(landing.z-pos.z)>32 then return pos end
    return landing
end
function rememberRoam(s,goal,now)
    if not goal then return end
    s.roamHistory=s.roamHistory or {}
    local last=s.roamHistory[#s.roamHistory]
    if last and last.pos:DistToSqr(goal)<100^2 then return end
    s.roamHistory[#s.roamHistory+1]={pos=goal,t=now}
    if #s.roamHistory>8 then table.remove(s.roamHistory,1) end
end
function roamPenalty(s,point,now)
    local value=0
    for _,v in ipairs(s.roamHistory or {}) do
        if now-v.t<70 then value=value+math.max(0,1-point:Distance(v.pos)/300)*math.max(0,1-(now-v.t)/70)*850 end
    end
    return value
end
function trackRoam(p,s,now)
    if not navValid(s.currentArea) then
        local pos=p:GetPos()
        if not s.enemy and (s.seenUntil or 0)<=now and not s.doorPlan and not s.taskAt and not s.ritualGoal then
            if not s.roamAnchor or pos:DistToSqr(s.roamAnchor)>220^2 then s.roamAnchor=pos; s.roamAnchorAt=now
            elseif now-(s.roamAnchorAt or now)>12 and (s.hideUntil or 0)<=now then
                rememberRoam(s,s.patrol or s.localGoal or pos,now)
                s.roamAnchorAt=now; s.patrol=nil; s.patrolAt=0; s.localGoal=nil; s.localAt=0; s.squadExploreUntil=now+8
            end
        else s.roamAnchor=nil end
        return
    end
    local id=s.currentArea:GetID()
    if s.lastRoamArea==id then return end
    s.lastRoamArea=id
    s.areaHistory=s.areaHistory or {}
    local h=s.areaHistory
    h[#h+1]={id=id,t=now}
    if #h>8 then table.remove(h,1) end
    local n=#h
    if n>=5 and h[n].id==h[n-2].id and h[n].id==h[n-4].id and h[n-1].id==h[n-3].id and now-h[n-4].t<16 then
        if not s.enemy and (s.seenUntil or 0)<=now and not s.doorPlan and not s.taskAt and not s.ritualGoal then
            rememberRoam(s,s.patrol or s.goal,now)
            s.patrol=nil; s.patrolAt=0; s.patrolTry=0; s.roamDoorGoal=nil; s.localGoal=nil; s.localAt=0
            s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.repathAt=0
            s.squadExploreUntil=now+8; s.badGoal=p:GetPos(); s.badGoalUntil=now+16
            s.areaHistory={}
        end
    end
end
-- Preserve native force/override and latched active round. Only the automatic
-- participant threshold is adjusted, only while this addon owns active bots.
local originalDT, wrappedDT, wrappedHS2
function installRoundPolicy()
    if not ready() or not isfunction(HS2.IsDoubleTrouble) then return end
    if wrappedHS2==HS2 and HS2.IsDoubleTrouble==wrappedDT then return end
    if wrappedHS2==HS2 then return end -- do not overwrite a third-party replacement
    wrappedHS2=HS2; originalDT=HS2.IsDoubleTrouble
    local native=originalDT; local mode=HS2
    wrappedDT=function(...)
        if not enabled:GetBool() or dtCountBots:GetBool() or mode.GetState()==mode.State.ACTIVE
            or mode.DoubleTroubleOverride or cvnum("hs2_double_trouble_force",0)~=0 then return native(...) end
        local list=HS2_ActivePlayers and HS2_ActivePlayers() or player.GetAll()
        local count,hasOwned=0,false
        for _,p in ipairs(list) do
            if owned(p) then hasOwned=true else count=count+1 end
        end
        if not hasOwned then return native(...) end
        return cvnum("hs2_double_trouble_enabled",1)~=0 and count>=cvnum("hs2_double_trouble_min_players",6)
    end
    mode.IsDoubleTrouble=wrappedDT
end
