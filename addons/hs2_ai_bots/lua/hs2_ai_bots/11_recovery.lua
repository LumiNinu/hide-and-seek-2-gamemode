-- HS2 AI Bots V14 | private module environment
-- seconds; only then allow a small relocation on the same side of solid geometry.
function recoveryAllowed(p)
    if not allowed(p) or p:GetMoveType()~=MOVETYPE_WALK or p:InVehicle() then return false end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    if IsValid(pill) and (pill.plyFrozen or pill.animFreeze or (pill.formTable and pill.formTable.type=="phys")) then return false end
    if IsValid(p:GetNW2Entity("HK.ActionWeapon")) or p:GetNW2Bool("HK.Victim",false) then return false end
    return true
end
function recoveryPoint(p,pos,dir,dist,duck,teleport)
    local q=pos+dir*dist
    local point=groundPoint(p,q)
    if not point or math.abs(point.z-pos.z)>math.max(18,p:GetStepSize())+2 then return end
    point=point+Vector(0,0,1)
    local mins,maxs=hullFor(p,duck)
    local f=filter(p)
    local tr=util.TraceHull({start=point,endpos=point,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    if blocked(tr) or not util.IsInWorld(point) then return end
    if teleport then
        -- Do not skip a locked door, wall or narrow obstacle even if the destination is free.
        -- A small sweep permits escape from an overlapped player hull, not from solid world.
        local offset=Vector(0,0,math.min(24,maxs.z*0.5))
        local ray=util.TraceHull({start=pos+offset,endpos=point+offset,mins=Vector(-4,-4,-4),maxs=Vector(4,4,4),mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        if blocked(ray) then return end
        -- A second trace checks for thin walls at body height as well as closed doors.
        local bodyZ=Vector(0,0,math.min(34,maxs.z-4))
        local bodyRay=util.TraceLine({start=pos+bodyZ,endpos=point+bodyZ,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        if blocked(bodyRay) then return end
        local start=pos+Vector(0,0,1)
        local initial=util.TraceHull({start=start,endpos=start,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        if not blocked(initial) then
            local sweep=util.TraceHull({start=start,endpos=point,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
            if blocked(sweep) and (isDoor(sweep.Entity) or not stepWay(p,point,duck)) then return end
        end
        local a=nearest(pos); local b=nearest(point)
        if navValid(a) and (not navValid(b) or b:IsBlocked()) then return end
        if navValid(a) and navValid(b) and a:GetID()~=b:GetID() then
            local adjacent=false
            for _,other in ipairs(a:GetAdjacentAreas()) do if other:GetID()==b:GetID() then adjacent=true; break end end
            if not adjacent then return end
        end
    else
        if not clearWay(p,point,nil,duck) then return end
    end
    return point
end
function finishRecovery(p,s,now)
    s.unstuck=nil; s.stuckPos=p:GetPos(); s.stuckAt=now; s.moveIntent=nil
    s.way=nil; s.steer=nil; s.path=nil; s.pathGoal=nil; s.repathAt=0
    s.detour=nil; s.detourUntil=nil; s.stop=false; s.lastPos=nil; s.nextThink=0
end
function updateRecovery(p,s,now)
    if s.team~=p:Team() or s.round~=HS2.RoundStartTime then return false end
    if not recoveryAllowed(p) or s.hop or s.drop or s.resting or s.taskAt or (s.hideUntil or 0)>now or (s.pauseUntil or 0)>now then
        s.unstuck=nil; s.stuckAt=nil; s.stuckPos=nil; return false
    end
    local pos=p:GetPos()
    local u=s.unstuck
    if s.doorPlan then
        local d=s.doorPlan
        -- Intentional waits (moving door, one +use, route budget) are not stuck,
        -- but a plan cannot hide a bot that is pushing into a stationary leaf.
        local moving=not s.stop and s.way and (s.way-pos):Length2D()>12
        if d.phase=="cross" then
            local progress=crossProgress(d,pos)
            if not d.bestProgress or progress>d.bestProgress+18 then d.bestProgress=progress; d.forwardAt=now end
            if now-(d.forwardAt or now)<2.8 then return false end
        else
            if not moving then
                d.progressPos=nil; d.progressAt=nil
                if now-d.started<5 or (IsValid(d.ent) and doorMoving(d.ent) and now-(d.motionAt or d.started)<2) or (d.usedAt and now-d.usedAt<3) or (IsValid(d.button) and (s.doorPhase=="use button" or s.doorPhase=="adjust button aim") and now-d.started<12) then return false end
            end
            if moving and (not d.progressPos or pos:DistToSqr(d.progressPos)>28^2) then
                d.progressPos=pos; d.progressAt=now; return false
            end
            if moving and now-(d.progressAt or now)<(s.doorRam and 4.0 or 2.8) then return false end
        end
        if IsValid(d.ent) then s.badDoors=s.badDoors or {}; s.badDoors[d.ent]=now+20 end
        local goal=s.way or d.cross or pos
        clearDoorPlan(s)
        local dir=goal-pos; dir.z=0
        u={origin=pos,started=now,yaw=dir:Length2D()>1 and dir:Angle().y or p:EyeAngles().y,nextTry=0,attempt=0}
        s.unstuck=u; s.lastUnstuck="door blocked"
    end
    if not u then
        local goal=s.steer or s.way
        local wants=(s.moveIntent or 0)>now or (goal and (goal-pos):Length2D()>24)
        if (s.doorAim and IsValid(s.door)) or (IsValid(s.door) and doorMoving(s.door)) or (s.attack and not s.stop and IsValid(s.enemy) and s.inputSightTarget==s.enemy and s.inputSightResult and s.inputSeenPos and (s.inputSeenPos-pos):Length2D()<=combatContact(p,s.enemy)) or not wants then
            s.stuckAt=nil; s.stuckPos=nil; return false
        end
        if not s.stuckPos or pos:DistToSqr(s.stuckPos)>22^2 then s.stuckPos=pos; s.stuckAt=now; return false end
        if now-(s.stuckAt or now)<2.0 then return false end
        local dir=goal and goal-pos or p:GetForward(); dir.z=0
        local yaw=dir:Length2D()>1 and dir:Angle().y or p:EyeAngles().y
        u={origin=pos,started=now,yaw=yaw,nextTry=0,attempt=0}
        s.unstuck=u
    end
    if pos:DistToSqr(u.origin)>34^2 then finishRecovery(p,s,now); return false end
    -- Keep normal movement active, with no Shift, attacks, abilities or jumping.
    s.attack=false; s.sprint=false; s.hop=nil; s.doorAim=nil; s.useTarget=nil; s.door=nil
    s.aimTarget=nil; s.aimUntil=nil; s.secondaryUntil=nil; s.leapUntil=nil; s.stop=false
    s.detour=nil; s.detourUntil=nil
    if now-u.started>=3.0 then
        local landed
        if unstuckTeleport:GetBool() and now>=(s.nextUnstuckTeleport or 0) and (p:OnGround() or not freeSpot(p,pos)) then
            local duck=p:Crouching() and canDuck(p)
            -- Back/side first so the correction is not a free forward dash in chase.
            for _,dist in ipairs({40,64,88}) do
                for _,off in ipairs({180,90,-90,135,-135,45,-45,0}) do
                    local dir=Angle(0,u.yaw+off,0):Forward()
                    landed=recoveryPoint(p,pos,dir,dist,duck,true)
                    if landed then break end
                end
                if landed then break end
            end
            s.nextUnstuckTeleport=now+8
            if landed then p:SetPos(landed); p:SetLocalVelocity(Vector(0,0,0)); s.lastUnstuck="teleport" end
        end
        if not landed then s.lastUnstuck="no safe point" end
        failRoute(p,s,now); finishRecovery(p,s,now); return false
    end
    if now>=u.nextTry or not u.goal or reached(pos,u.goal) then
        u.attempt=u.attempt+1; u.nextTry=now+0.65; u.goal=nil
        local offsets={180,90,-90,135,-135,45,-45,0}
        for i=1,#offsets do
            local off=offsets[(i+u.attempt-2)%#offsets+1]
            local dir=Angle(0,u.yaw+off,0):Forward()
            u.goal=recoveryPoint(p,pos,dir,48,canDuck(p),false)
            if u.goal then break end
        end
        -- If the full hull starts embedded, try walking out anyway before relocation.
        if not u.goal then u.goal=pos+Angle(0,u.yaw+offsets[(u.attempt-1)%#offsets+1],0):Forward()*44 end
    end
    s.way=u.goal; s.steer=u.goal; s.duck=canDuck(p); s.duckUntil=now+1.4
    s.lastUnstuck="walking"; return true
end
-- Keep the mode's custom spawn selection; repair only an actually obstructed initial spawn.
