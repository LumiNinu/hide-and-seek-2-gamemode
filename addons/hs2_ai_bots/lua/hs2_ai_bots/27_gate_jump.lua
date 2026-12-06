-- V18: bounded local switch fallback for brush gates, plus thin obstacle hops.
-- No Fire/Open, no bypass of PlayerUse, no changes to player collision boxes.
function brushGate(e)
    if not IsValid(e) then return false end
    local c=e:GetClass()
    return c=="func_door" or c=="func_movelinear"
end
local localButton=CreateConVar("hs2_ai_nearby_gate_buttons","1",FCVAR_ARCHIVE,"Try a nearby visible map button when a brush gate has no known I/O link.",0,1)
function nearbyGateButton(p,d,now)
    if not localButton:GetBool() or not brushGate(d.ent) then return end
    local door=d.ent
    local pos=p:GetPos(); local eye=p:EyePos()
    local best,score
    -- Once per plan, one unverified switch, only within the vicinity of the gate.
    local s=states[p]
    if d.nearbyTried or (s and s.guessedGateAt and (s.guessedGateAt[door] or 0)>now) then return end
    for _,e in ipairs(allButtons(now)) do
        if IsValid(e) and not d.triedButtons[e] then
            local point=e:NearestPoint(eye)
            local dist=point:Distance(pos)
            local gateDist=point:Distance(door:NearestPoint(point))
            if dist<=240 and gateDist<=128 and math.abs(point.z-pos.z)<=112 then
                local ray=util.TraceLine({start=eye,endpos=point+(point-eye):GetNormalized()*6,mask=MASK_SOLID,filter=filter(p)})
                local visible=ray.Entity==e and not ray.StartSolid
                if not visible and canDuck(p) and p.GetViewOffsetDucked then
                    local low=pos+p:GetViewOffsetDucked()
                    local lowPoint=e:NearestPoint(low)
                    local lowRay=util.TraceLine({start=low,endpos=lowPoint+(lowPoint-low):GetNormalized()*6,mask=MASK_SOLID,filter=filter(p)})
                    visible=lowRay.Entity==e and not lowRay.StartSolid
                end
                if visible or buttonCrouchPoint(p,e,pos) then
                    local v=gateDist*2+dist
                    if not score or v<score then score=v; best=e end
                end
            end
        end
    end
    if best then
        d.nearbyTried=true; d.buttonSource="nearby unverified"
        -- Reserve briefly while approaching; the longer cooldown starts on actual E.
        if s then s.guessedGateAt=s.guessedGateAt or setmetatable({}, {__mode="k"}); s.guessedGateAt[door]=now+3 end
        return best
    end
end
-- The old probe only accepted higher landings, rejecting a thin fence with
-- normal floor on its far side. Reject landings on the near side of the hit.
function hopLandingReachable(p,pos,landing,front,dir,rise,onTop)
    local mn,mx=hullFor(p,true)
    local radius=math.max(math.abs(mn.x),math.abs(mn.y),math.abs(mx.x),math.abs(mx.y))
    local distance=(landing-pos):Dot(dir)
    local obstacle=(front.HitPos-pos):Dot(dir)
    -- Landing on top needs a supported centre, not clearance beyond the prop.
    -- A same-height crossing still needs the far side of the obstacle.
    local beyond=onTop and (front.HS2_PointTrace and 0 or radius*0.35) or (front.HS2_PointTrace and radius+4 or radius+4)
    if distance<math.max(12,obstacle+beyond) then return false end
    if landing.z-pos.z>rise+1 then return false end
    -- Horizontal reach estimate, not an artificial jump boost. Account for
    -- crouch origin shift in the existing rise estimate, but don't assume it
    -- increases actual flight time. The game's movement rules remain in charge.
    local gravity=p:GetGravity(); if gravity<=0 then gravity=1 end
    gravity=math.max(1,cvnum("sv_gravity",600)*gravity)
    local power=p:GetJumpPower()
    local z=math.min(landing.z-pos.z,power*power/(2*gravity))
    local flight=(power+math.sqrt(math.max(0,power*power-2*gravity*z)))/gravity
    local walk=HS2_MoveTargetSpeed and HS2_MoveTargetSpeed(p,false,true) or p:GetWalkSpeed()
    local run=HS2_MoveTargetSpeed and HS2_MoveTargetSpeed(p,true,false) or p:GetRunSpeed()
    local speed=math.max(walk or 0,run or 0,p:GetVelocity():Length2D())
    return distance<=math.max(36,speed*flight*0.9)
end
-- HS2 preserves PRE.x/PRE.y on the jump tick; a stationary launch therefore
-- loses much of the horizontal speed. Walk back and accelerate if necessary.
function makeHopPlan(p,s,landing,obstacle,dir,now,onTop)
    local pos=p:GetPos()
    local wantRun=staminaFraction(p)>0.45 and manageSprint(p,s,true,s.danger,now)
    local h={goal=landing,origin=pos,dir=dir,untilTime=now+2.0,run=wantRun}
    if not obstacle then return h end
    local mn,mx=hullFor(p,true)
    local radius=math.max(math.abs(mn.x),math.abs(mn.y),math.abs(mx.x),math.abs(mx.y))
    h.minProgress=onTop and math.max(10,(landing-pos):Dot(dir)*0.55) or math.max(12,(obstacle-pos):Dot(dir)+radius+2)
    h.onTop=onTop==true
    local speed=p:GetVelocity():Dot(dir)
    local walk=HS2_MoveTargetSpeed and HS2_MoveTargetSpeed(p,false,false) or p:GetWalkSpeed()
    local distance=(landing-pos):Length2D()
    if (distance<=88 or onTop and distance<=112) and (s.shortHopFailedUntil or 0)<=now then
        -- Precision hop: no reverse run-up and no sprint on narrow props.
        -- The engine still owns jump velocity and air acceleration.
        h.run=false; h.short=true
        return h
    end
    local desired=math.Clamp(walk*0.8,45,115)
    if wantRun then desired=math.max(desired,110) end
    if speed<desired then
        -- Require a real accessible floor behind the player; never teleport or back off a ledge.
        for _,dist in ipairs({64,44,28}) do
            local back=groundPoint(p,pos-dir*dist)
            if back and math.abs(back.z-pos.z)<=p:GetStepSize() and freeSpot(p,back) and clearWay(p,back) then
                h.back=back; h.prep="back"; h.untilTime=now+3.4; return h
            end
        end
        -- No room to run up: try a normal hop only if there is space to the obstacle.
        if (obstacle-pos):Dot(dir)<12 and speed<25 then return nil end
    end
    return h
end
-- Diagnostic only; never returns a value that could override the mode's PlayerUse.
hook.Add("PlayerUse","HS2_StandaloneAI_ObserveUse",function(p,e)
    if not owned(p) then return end
    local s=states[p]; local d=s and s.doorPlan
    if d and IsValid(e) and e==d.usedTarget then
        s.doorDetail="PlayerUse: "..e:GetClass().." #"..e:MapCreationID()
    end
end)
-- Tall custom pill hulls may need to crouch to put a low wall switch within
-- Source use range. This only plans a posture; GetUseEntity still gates E.
function buttonCrouchPoint(p,e,q)
    if not canDuck(p) or not p.GetViewOffsetDucked or not IsValid(e) then return nil end
    local eye=q+p:GetViewOffsetDucked()
    local point=e:NearestPoint(eye)
    if eye:DistToSqr(point)>78^2 or eye:DistToSqr(point)<1 then return nil end
    local ray=util.TraceLine({start=eye,endpos=point+(point-eye):GetNormalized()*8,mask=MASK_SOLID,filter=filter(p)})
    if ray.Entity==e and not ray.StartSolid then return point end
end
