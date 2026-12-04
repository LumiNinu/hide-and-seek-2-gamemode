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

-- Recovery is a committed local walk, not another NAV goal. Only run the
-- long-range sensor in the budgeted AI decision loop, never StartCommand.
local escapeDirs={}
for i=0,11 do escapeDirs[i+1]=Angle(0,i*30,0):Forward() end
local function newRecovery(p,s,now,goal,age)
    local pos=p:GetPos()
    local dir=goal and goal-pos or p:GetForward(); dir.z=0
    local yaw=dir:Length2D()>8 and dir:Angle().y or p:EyeAngles().y
    local a,b=nearest(pos),goal and nearest(goal)
    return {origin=pos,started=now,stalledSince=now-(age or 0),yaw=yaw,
        eyeYaw=p:EyeAngles().y,nextTry=0,attempt=0,oldWay=goal,oldGoal=s.goal,
        oldEdge=navValid(a) and navValid(b) and a:GetID()~=b:GetID()
            and (tostring(a:GetID())..":"..tostring(b:GetID())) or nil}
end
local function recoveryWalkPoint(p,pos,dir,dist)
    -- Prefer standing. If crouching is required, use the actual crouched hull.
    local q=recoveryPoint(p,pos,dir,dist,false,false)
    if q then return q,false end
    if canDuck(p) then
        q=recoveryPoint(p,pos,dir,dist,true,false)
        if q then return q,true end
    end
    -- A hull overlapping a chair/prop can report StartSolid even when moving
    -- away from it. Let Source resolve the contact with normal movement.
    -- Require a free destination, ground, and a clear thin body sweep.
    local duck=p:Crouching() and canDuck(p)
    local mins,maxs=hullFor(p,duck); local f=filter(p)
    local point=groundPoint(p,pos+dir*math.min(dist,80))
    if not point or math.abs(point.z-pos.z)>math.min(p:GetStepSize()+2,24) then return end
    point=point+Vector(0,0,1)
    if not util.IsInWorld(point) then return end
    local function hull(a,b)
        return util.TraceHull({start=a,endpos=b,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,
            collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    end
    local at=pos+Vector(0,0,1)
    local initial=hull(at,at)
    if not initial.StartSolid or initial.HitWorld or isDoor(initial.Entity) or blocked(hull(point,point)) then return end
    local h=Vector(0,0,math.min(28,maxs.z*0.5))
    local ray=util.TraceHull({start=pos+h,endpos=point+h,mins=Vector(-3,-3,-3),maxs=Vector(3,3,3),
        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    if blocked(ray) then return end
    -- Sample supporting floor along the short escape; no blind walk into a pit.
    for i=1,3 do
        local sample=pos+(point-pos)*(i/3)
        local floor=groundPoint(p,sample)
        if not floor or math.abs(floor.z-pos.z)>p:GetStepSize()+3 then return end
    end
    return point,duck
end
-- In tight rooms a useful escape may be only 16-32 units long. Probe
-- the real hull, including standing and duck height, without relocating it.
local function shortRecovery(p,s,u,pos,routeDir,stage)
    local yaw=routeDir:Angle().y
    local dirs={0,35,-35,90,-90,145,-145,180}
    local best,bestDuck,bestDir,bestScore
    for _,off in ipairs(dirs) do
        local d=Angle(0,yaw+off,0):Forward()
        if not u.failedDir or d:Dot(u.failedDir)<0.92 then
            -- Long recovery has already failed. Only one short sample per
            -- direction; the next attempt alternates distance.
            local distance=u.attempt%2==0 and 24 or 36
            local q=groundPoint(p,pos+d*distance)
            if q and math.abs(q.z-pos.z)<=p:GetStepSize()+3
                and (q-pos):Length2D()>12 then
                local clear,duck=doorSegmentMode(p,pos,q)
                if clear and fullHullRoom(p,q,duck) then
                    local score=d:Dot(routeDir)*1.5+(duck and -0.15 or 0.15)
                    if p:Team()==TEAM_HS_SURVIVOR and s.lastSeen and (s.seenUntil or 0)>CurTime()
                        and not escapeSegmentSafe(pos,q,s.lastSeen) then score=score-3 end
                    if not bestScore or score>bestScore then best,bestDuck,bestDir,bestScore=q,duck,d,score end
                end
            end
        end
    end
    return best,bestDuck,bestDir,stage
end
local function recoveryChoice(p,s,u,now)
    local pos=p:GetPos()
    local age=now-u.stalledSince
    local stage=age>=1.8 and 3 or age>=0.95 and 2 or 1
    local radius=stage==1 and 144 or 176
    local facing=Angle(0,u.eyeYaw,0):Forward()
    local routeDir=Angle(0,u.yaw,0):Forward()
    local _,mx=hullFor(p,p:Crouching())
    local origin=pos+Vector(0,0,math.min(28,mx.z*0.5))
    local f=filter(p)
    local scan={pos=pos,origin=origin,radius=radius,fractions={},untilTime=now+0.9}
    local candidates={}
    local function add(d,fraction)
        local front=d:Dot(facing); local route=d:Dot(routeDir)
        if (stage==1 and front<0.7 and route<0.7) or (stage==2 and route< -0.15) then return end
        local dist=math.min(radius-16,math.floor(radius*fraction)-12)
        if dist<48 then return end
        if u.failedDir and d:Dot(u.failedDir)>0.92 then return end
        local score=(stage==1 and front*1.6 or route*0.7)+fraction*1.4
        candidates[#candidates+1]={dir=d,dist=dist,score=score}
    end
    for i,d in ipairs(escapeDirs) do
        local tr=util.TraceLine({start=origin,endpos=origin+d*radius,mask=MASK_PLAYERSOLID,
            collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        local fraction=tr.StartSolid and 0 or tr.Fraction
        scan.fractions[i]=fraction
        add(d,fraction)
    end
    s.radialScan=scan
    -- The exact current viewing direction gets first refusal, then the
    -- original route direction. Neither must coincide with the 30-degree grid.
    if stage==1 then
        for _,d in ipairs({facing,routeDir}) do
            if not u.failedDir or d:Dot(u.failedDir)<=0.92 then
                local point,duck=recoveryWalkPoint(p,pos,d,96)
                if point then return point,duck,d,stage end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.score>b.score end)
    -- Bound expensive hull/floor checks to the best three directions per scan.
    for i=1,math.min(3,#candidates) do
        local c=candidates[i]
        local point,duck=recoveryWalkPoint(p,pos,c.dir,c.dist)
        if point then return point,duck,c.dir,stage end
    end
    return shortRecovery(p,s,u,pos,routeDir,stage)
end
-- Sample progress at decision frequency, not per command. A bot can have
-- plenty of velocity while oscillating against the same obstacle. Keep a
-- small time window around a stable route target; clear it on real progress.
local function resetWalkWatch(s)
    s.walkWatch=nil
end
local function walkLoop(p,s,now,goal,protected)
    if not goal or protected or s.attack or s.stop or not p:OnGround() then
        resetWalkWatch(s); return false
    end
    local pos=p:GetPos()
    local distance=pos:Distance(goal)
    local w=s.walkWatch
    if not w or goal:DistToSqr(w.goal)>64^2 or now-w.lastAt>0.9
        or math.abs(pos.z-w.origin.z)>math.max(24,p:GetStepSize()+4)
        or distance<w.initialDistance-32 or pos:DistToSqr(w.origin)>70^2 then
        s.walkWatch={goal=goal,origin=pos,last=pos,lastAt=now,started=now,
            initialDistance=distance,travel=0}
        return false
    end
    if now-w.lastAt<0.25 then return false end
    local moved=(pos-w.last):Length2D()
    if moved>180 then resetWalkWatch(s); return false end
    w.travel=w.travel+moved; w.last=pos; w.lastAt=now
    local elapsed=now-w.started
    -- Several actual steps with little displacement or route progress
    -- indicate oscillation, not an intentional standstill.
    if elapsed>=3.5 and w.travel>=120 and (pos-w.origin):Length2D()<42
        and distance>=w.initialDistance-24 then
        resetWalkWatch(s); return true
    end
    if elapsed>=5 then resetWalkWatch(s) end
    return false
end

function finishRecovery(p,s,now)
    resetWalkWatch(s)
    s.unstuck=nil; s.stuckPos=p:GetPos(); s.stuckAt=now; s.moveIntent=nil
    s.way=nil; s.steer=nil; s.path=nil; s.pathGoal=nil; s.repathAt=0
    s.detour=nil; s.detourUntil=nil; s.radialScan=nil; s.radialDir=nil; s.portalSteer=nil; s.localPathPatch=nil
    s.stop=false; s.lastPos=nil; s.nextThink=0
end
function updateRecovery(p,s,now)
    if s.team~=p:Team() or s.round~=HS2.RoundStartTime then return false end
    if not recoveryAllowed(p) or s.ambush or s.juke or s.climb or s.hop or s.drop or s.resting or s.taskAt or (s.hideUntil or 0)>now or (s.pauseUntil or 0)>now then
        resetWalkWatch(s)
        s.unstuck=nil; s.stuckAt=nil; s.stuckPos=nil; return false
    end
    local pos=p:GetPos()
    local u=s.unstuck
    if s.doorPlan then
        resetWalkWatch(s)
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
        u=newRecovery(p,s,now,goal,0.7)
        s.unstuck=u; s.lastUnstuck="door blocked"
    end
    if not u then
        local goal=s.steer or s.way
        local wants=(s.moveIntent or 0)>now or (goal and ((goal-pos):Length2D()>10 or s.stop))
        if not p:OnGround() then resetWalkWatch(s); s.stuckPos=nil; s.stuckAt=nil; return false end
        if not wants and s.path and s.path[s.pathIndex or 1] then
            local q=s.path[s.pathIndex or 1]
            wants=s.way~=nil and not navReached(p,q,pointRadius(s.path,s.pathIndex or 1))
        end
        if (s.doorAim and IsValid(s.door)) or (IsValid(s.door) and doorMoving(s.door)) or (s.attack and not s.stop and IsValid(s.enemy) and s.inputSightTarget==s.enemy and s.inputSightResult and s.inputSeenPos and (s.inputSeenPos-pos):Length2D()<=combatContact(p,s.enemy)) or not wants then
            resetWalkWatch(s); s.stuckAt=nil; s.stuckPos=nil; return false
        end
        local portal=s.portalSteer
        local committed=portal and s.path and s.path.portalPairs and s.path.portalPairs[s.pathIndex or 1]==portal.pair and now<portal.untilTime
        local stairs=(s.stairUntil or 0)>now or stairArea(s.currentArea) or stairPathPoint(s)
        local protected=committed or stairs or s.localPathPatch~=nil
        local looping=walkLoop(p,s,now,s.way or goal,protected)
        -- Measure true displacement in 3D so walking down a stair is
        -- progress even when the horizontal speed drops temporarily.
        local tolerance=stairs and 8 or 12
        if not s.stuckPos or pos:DistToSqr(s.stuckPos)>tolerance^2 then
            s.stuckPos=pos; s.stuckAt=now
            if not looping then return false end
        end
        local age=now-(s.stuckAt or now)
        local speed=p:GetVelocity():Length2D()
        local delay=stairs and 1.75 or protected and 1.35 or 0.8
        -- Do not interrupt a slow but moving bot on a tight approach.
        if not looping and (age<delay or (speed>=25 and not s.stop and age<delay+0.65)) then return false end
        -- Let the committed portal's bounded progress watchdog try a
        -- different lane before generic recovery discards its history.
        if committed then return false end
        if looping then
            s.waypointDetail="route oscillation"; s.waypointDetailUntil=now+3
            if tryLocalRepath(p,s,now) then s.stuckPos=nil; s.stuckAt=nil; return true end
            age=math.max(age,1.0)
        end
        -- Recovery runs before the normal brain. Give a low obstruction a
        -- checked hop here as well, otherwise repeated recovery suppresses jumping.
        if goal and not looping and not stairs and not s.doorPlan and not nearNarrowPortal(p,s)
            and (beginHop(p,s,s.way or goal,now) or beginClimb(p,s,s.way or goal,now)) then
            s.stuckPos=nil; s.stuckAt=nil
            return true
        end
        u=newRecovery(p,s,now,goal,age)
        s.unstuck=u
        resetWalkWatch(s)
        if looping then s.lastUnstuck="route oscillation" end
    end
    local moved=(pos-u.origin):Length2D()
    if moved>=64 or (u.goal and (pos-u.goal):Length2D()<=(u.short and 7 or 14) and moved>=(u.short and 12 or 28)) then
        -- A short move forward may actually clear a jamb. Do not mark the
        -- original directed edge bad merely because this was a 360 scan.
        local forwardShort=u.short and u.dir and u.dir:Dot(Angle(0,u.yaw,0):Forward())>0.65
        -- Do not immediately send a bot back to the same blocked waypoint.
        if u.stage and u.stage>=2 and not forwardShort then
            if u.oldEdge then s.badEdges=s.badEdges or {}; s.badEdges[u.oldEdge]=now+6 end
            if u.oldWay then s.badGoal=u.oldWay; s.badGoalUntil=now+5 end
            if not heatCombat(p,s,now) and s.patrol and u.oldGoal==s.patrol then
                s.patrol=nil; s.patrolAt=0; s.patrolTry=0
            end
        end
        s.lastUnstuck="escape walked"
        finishRecovery(p,s,now); return false
    end
    -- Keep normal movement active, with no Shift, attacks, abilities or jumping.
    s.attack=false; s.sprint=false; s.hop=nil; s.doorAim=nil; s.useTarget=nil; s.door=nil
    s.aimTarget=nil; s.aimUntil=nil; s.secondaryUntil=nil; s.leapUntil=nil; s.stop=false
    s.detour=nil; s.detourUntil=nil
    if now-u.started>=4.0 then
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
        s.way=u.oldWay; s.goal=u.oldGoal
        failRoute(p,s,now); finishRecovery(p,s,now); return false
    end
    -- Keep a selected point until it is reached or there is actual lack of
    -- progress. Do not replace it simply because a timer expired.
    if u.goal then
        local distance=(u.goal-pos):Length2D()
        if distance<(u.bestDistance or distance+12)-(u.short and 4 or 10) then
            u.bestDistance=distance; u.progressAt=now
        end
        if now-(u.progressAt or now)>=(u.short and 0.95 or 0.65) then
            u.failedDir=u.dir; u.goal=nil
        elseif distance<=(u.short and 7 or 14) then
            u.goal=nil
        end
    end
    if not u.goal and now>=u.nextTry then
        u.attempt=u.attempt+1
        u.nextTry=now+0.45+(p:EntIndex()%4)*0.035
        u.goal,u.duck,u.dir,u.stage=recoveryChoice(p,s,u,now)
        if u.goal then
            u.bestDistance=(u.goal-pos):Length2D(); u.short=u.bestDistance<=40; u.progressAt=now
        end
    end
    s.way=u.goal; s.steer=u.goal; s.duck=u.duck==true
    s.duckUntil=u.duck and now+0.8 or 0
    s.stop=not u.goal
    s.lastUnstuck="escape "..(u.stage==1 and "forward" or u.stage==2 and "side" or "360")
        ..(u.goal and (u.short and (u.duck and " short duck" or " short walk") or " walk") or " scan")
    return true
end
-- Keep the mode's custom spawn selection; repair only an actually obstructed initial spawn.
