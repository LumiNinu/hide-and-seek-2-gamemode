-- HS2 AI Bots V13 | private module environment
function inputTick(p,cmd)
    if not owned(p) or not enabled:GetBool() then return end
    cmd:ClearButtons(); cmd:ClearMovement()
    if ready() and states[p] and states[p].abilityMove and abilityMoveInput(p,states[p],cmd,CurTime()) then return end
    if not ready() or not allowed(p) then if states[p] then states[p].climb=nil; states[p].hop=nil; states[p].drop=nil; states[p].way=nil; states[p].steer=nil; states[p].nextThink=0 end; return end
    local s=states[p]
    if not s then return end
    if p:GetNWString("HS2_CharID","")=="Michael_Myers" and IsValid(p:GetNW2Entity("HK.ActionWeapon")) then return end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    if IsValid(pill) and (pill.locked or pill:GetNWBool("EnterPortal_redrawn",false) or pill:GetNWBool("locust_indomain_gen",false)) then return end
    if IsValid(pill) and (pill.plyFrozen or pill.animFreeze) then s.climb=nil; s.hop=nil; s.drop=nil; clearDoorPlan(s); return end
    local now=CurTime()
    local pos=p:GetPos()
    if s.climb and climbInput(p,s,cmd,now) then return end
    if s.juke then advanceJuke(p,s,now) end
    local hop=s.hop
    local drop=s.drop
    if drop then
        if not p:OnGround() then drop.airborne=true end
        if now>=drop.untilTime or (drop.airborne and p:OnGround()) or p:GetMoveType()~=MOVETYPE_WALK then
            if not drop.airborne then s.dropFailedUntil=now+4; s.dropProbeAt=now+4; s.repathAt=0 end
            if p:OnGround() then rememberLanding(p,s,drop,now) end
            s.drop=nil; drop=nil; s.nextThink=0
        end
    end
    if hop then
        if now>=hop.untilTime or p:GetMoveType()~=MOVETYPE_WALK then
            s.jumpDetail="jump timeout"; s.hop=nil; hop=nil; s.repathAt=0
        elseif hop.started then
            if not p:OnGround() then hop.airborne=true end
            if (hop.airborne and p:OnGround()) or (not hop.airborne and now-hop.started>0.30) then
                if hop.airborne and p:OnGround() then
                    local progress=(pos-hop.origin):Dot(hop.dir)
                    local topLanded=hop.onTop and math.abs(pos.z-hop.goal.z)<=12 and (pos-hop.goal):Length2D()<=24
                    if topLanded or progress>=(hop.minProgress or math.min(32,(hop.goal-hop.origin):Length2D()*0.55)) or (pos:DistToSqr(hop.goal)<24^2 and progress>12) then
                        s.jumpDetail="landed"; s.nextJump=now+0.45; rememberLanding(p,s,hop,now)
                        if s.path then followPath(p,s,now); s.steer=nil end
                    else
                        s.jumpDetail="short jump / blocked"; s.nextJump=now+1.2
                        if hop.short then s.shortHopFailedUntil=now+5 end
                        -- Even an imperfect jump may land past a route point.
                        if progress>16 then rememberLanding(p,s,hop,now) end
                    end
                else s.jumpDetail="jump input blocked"; s.nextJump=now+1.4 end
                s.hop=nil; hop=nil; s.repathAt=0; s.nextThink=0
            end
        elseif not p:OnGround() or not jumpAllowed(p,now) then
            s.jumpDetail="jump unavailable"; s.hop=nil; hop=nil; s.nextThink=0
        elseif hop.prep then
            if hop.prep=="back" and (pos-hop.back):Length2D()<=10 then hop.prep="run"; s.jumpDetail="jump accelerating" end
            if hop.prep=="run" and (hop.origin-pos):Dot(hop.dir)<=8 then
                hop.prep=nil; s.jumpDetail="jump takeoff"
            end
        end
    end
    if not hop and not drop and not s.doorPlan and not s.unstuck then
        fastPortalAdvance(p,s,now)
        if s.localPathPatch then followLocalPatch(p,s,now,true) end
    end
    local activePortal=s.portalSteer and s.path and s.path.portalPairs
        and s.path.portalPairs[s.pathIndex or 1]==s.portalSteer.pair and now<s.portalSteer.untilTime
        and not s.doorPlan and not s.unstuck and not hop and not drop
    local activePatch=activeLocalPatch(s,now)
    local following=not hop and not drop and not s.doorPlan and not s.unstuck and not activePortal and not activePatch and not s.juke and s.way
    if following then
        local path,index=s.path,s.pathIndex
        local onPath=path and index and s.way==path[index]
        if onPath then
            local radius=pointRadius(path,index)
            if s.sprint and pursuitPressure(p,s,now) and not (path.tight and path.tight[index]) and not (path.mustLand and path.mustLand[index]) then
                radius=math.Clamp(radius+p:GetVelocity():Length2D()*0.13,radius,78)
            end
            local inCircle=inWaypointCircle(pos,s.way,radius)
            local entered=inCircle and (not s.advanceInside or s.advancePath~=path or s.advanceIndex~=index)
            s.advanceInside=inCircle; s.advancePath=path; s.advanceIndex=index
            local last=s.followSample
            local samePath=s.followSamplePath==path
            local moved=not samePath or not last or pos:DistToSqr(last)>=6^2
            local retry=moved or now-(s.followSampleAt or 0)>=0.28
            if entered or (retry and now>=(s.advanceAt or 0)) then
                s.advanceAt=now+0.09
                followPath(p,s,now)
                if s.pathIndex~=index then
                    s.steer=nil; s.detour=nil; s.detourUntil=0
                    -- A new ordinary segment should inherit locomotion,
                    -- not the previous segment's stop/crouch flags. Validate
                    -- its first short leg, including a real standing hull.
                    local clear,duck
                    if s.way then
                        local d=s.way-pos; d.z=0
                        if d:Length2D()>8 then
                            local lead=s.way
                            if d:Length2D()>110 then
                                lead=groundPoint(p,pos+d:GetNormalized()*100)
                            end
                            if lead then clear,duck=waypointContinuation(p,s.way) end
                            if not clear then
                                local stair=not (s.path.mustLand and s.path.mustLand[s.pathIndex]) and not (s.path.tight and s.path.tight[s.pathIndex])
                                    and stairWalkTarget(p,s.way,false,nil,stairPathPoint(s))
                                if stair then
                                    clear=true; duck=false; s.steer=stair; s.stairUntil=now+0.5
                                    s.stairRunUntil=now+0.45; s.stairRunWay=s.way
                                end
                            end
                        end
                    end
                    if clear then
                        s.stop=false; s.duck=duck==true
                        if duck then s.duckUntil=now+0.6
                        elseif fullHullRoom(p,pos,false) then s.duckUntil=0 end
                        s.sprint=not duck and s.pursuitRun or false
                        s.moveIntent=now+1
                    else
                        s.stop=true
                    end
                    s.nextThink=0
                end
            end
        end
        if s.way and (not s.steer or s.steer==s.way) and s.earlyThinkWay~=s.way
            and (not onPath or (s.pathIndex==#path and not (path.tight and path.tight[s.pathIndex])))
            and approachingWaypoint(p,s.way,normalWaypointRadius()) then
            s.earlyThinkWay=s.way
            s.nextThink=0
        end
    end
    if following and s.patrol and s.goal==s.patrol and not heatCombat(p,s,now) then
        local inside=inWaypointCircle(pos,s.patrol,normalWaypointRadius())
        local entered=inside and (not s.patrolInside or s.patrolProbeGoal~=s.patrol)
        s.patrolInside=inside; s.patrolProbeGoal=s.patrol
        local last=s.patrolSample
        local moved=not last or pos:DistToSqr(last)>=6^2
        if entered or (now>=(s.patrolProbeAt or 0) and (inside or moved)) then
            s.patrolProbeAt=now+((inside and not moved) and 0.28 or 0.09)
            if patrolArrived(p,s,now) then
                finishPatrol(p,s,now)
                if hop then s.hop=nil; hop=nil; s.nextJump=now end
            end
        end
    end
    if not hop and not drop and s.doorPlan then fastDoorCross(p,s,now) end
    -- A short checked stair lead may be consumed before the next
    -- scheduled brain tick. Request a refresh rather than braking there
    -- for a full think interval. Actual geometry remains budgeted.
    if not hop and not drop and not s.doorPlan and not s.unstuck and not activePortal and not activePatch
        and s.way and s.steer and s.stairRunWay==s.way and (s.stairRunUntil or 0)>now
        and (s.steer-pos):Length2D()<=math.Clamp(p:GetVelocity():Length2D()*0.13+10,14,44) then
        s.nextThink=0
    end
    local hopGoal=hop and (hop.prep=="back" and hop.back or hop.goal)
    local moveGoal=hopGoal or drop and drop.goal or (not s.stop and s.way and (s.steer or s.way) or nil)
    s.resting=false
    if not hop and not drop and s.recover and p:OnGround() and cvnum("hs2_stamina_enabled",1)~=0 and HS2_KmhToU then
        local threshold=HS2_KmhToU(cvnum("hs2_stamina_drain_kmh",45))
        -- When an ability forces speed above the threshold, waiting is the only normal way to slow down.
        if threshold>0 and p:GetNWFloat("HS2_FxSetUntil",0)>now and p:GetNWFloat("HS2_FxSetU",0)>=threshold then
            moveGoal=nil; s.resting=true
        end
    end
    if moveGoal and p:Team()==TEAM_HS_SURVIVOR and not hop and not drop and not s.doorPlan
        and s.lastSeen and (s.seenUntil or 0)>now and not escapeSegmentSafe(pos,moveGoal,s.lastSeen) then
        moveGoal=nil; s.nextThink=0
    end
    local delta=moveGoal and moveGoal-pos or Vector(0,0,0)
    if hop and hop.dir and not hop.prep and delta:Dot(hop.dir)<0 then delta=Vector(0,0,0) end
    local old=p:EyeAngles()
    local desired=delta:Length2D()>8 and delta:Angle().y or old.y
    if not hop and not drop and not s.doorPlan and not s.unstuck and not activePortal and not activePatch and not IsValid(s.enemy) and (s.lookUntil or 0)>now and s.lookYaw then desired=s.lookYaw end
    local step=math.max(1,engine.TickInterval()*480)
    local ang=Angle(0,old.y+math.Clamp(math.AngleDifference(desired,old.y),-step,step),0)
    local function inputSight(target)
        if not IsValid(target) then return false end
        if s.inputSightTarget~=target or now>=(s.inputSightAt or 0) then
            s.inputSightTarget=target; s.inputSightAt=now+0.10; s.inputSightResult=sight(p,target)
            if s.inputSightResult then
                s.inputSeenPos=target:GetPos(); s.inputSeenCenter=target:WorldSpaceCenter()
                s.inputSkillPoint=s.aimTarget==target and (s.aimUntil or 0)>now and abilityAimPoint(target,s.aimMode) or nil
                if p:Team()==TEAM_HS_KILLER and target==s.enemy then
                    s.inputMeleeReach=meleeReach(p,target)
                    s.inputMeleeHeight=meleeHeightOK(p,target,s.inputSeenPos)
                    rememberEnemy(p,s,target,now)
                end
            else s.inputSeenPos=nil; s.inputSeenCenter=nil; s.inputSkillPoint=nil end
        end
        return s.inputSightResult
    end
    local pursuing=p:Team()==TEAM_HS_KILLER and not hop and not drop and not s.doorPlan and not s.unstuck
        and not activePortal and not activePatch and playing(s.enemy,TEAM_HS_SURVIVOR)
    local visible=pursuing and inputSight(s.enemy)
    local attackVisible=false
    if visible then
        local enemy=s.enemy
        local observed=s.inputSeenPos or s.lastSeen
        local gap=(observed-pos):Length2D()
        local reach=s.inputMeleeReach or 0
        attackVisible=not s.stop and gap<reach+12 and s.inputMeleeHeight
        if now>=(s.closeProbeAt or 0) then
            s.closeProbeAt=now+0.14
            s.closeFollow=gap<reach+100 and (clearWay(p,observed,enemy) or (canDuck(p) and clearWay(p,observed,enemy,true)))
            if s.closeFollow then s.closeEnemy=enemy else s.closeEnemy=nil end
        end
        if s.closeFollow and s.closeEnemy==enemy and not s.stop then
            delta=observed-pos
            if gap<=combatContact(p,enemy) then delta=Vector(0,0,0) end
            if not attackVisible and delta:Length2D()>8 then ang=Angle(0,old.y+math.Clamp(math.AngleDifference(delta:Angle().y,old.y),-step,step),0) end
        end
    end
    if attackVisible then
        local aim=(s.inputSeenCenter-p:EyePos()):Angle()
        ang=Angle(math.Clamp(aim.p,-80,80),aim.y,0)
    end
    if not hop and not s.doorPlan and (s.aimUntil or 0)>now and IsValid(s.aimTarget) and inputSight(s.aimTarget) then
        local point=s.inputSkillPoint or s.inputSeenCenter
        local aim=(point-p:EyePos()):Angle()
        ang=Angle(math.Clamp(aim.p,-80,80),aim.y,0)
    end
    if not hop and s.doorAim and IsValid(s.useTarget) then
        local aim=(s.doorAim-p:EyePos()):Angle()
        ang=Angle(math.Clamp(aim.p,-80,80),aim.y,0)
    end
    local portal=activePortal
    local doorway=(s.doorPlan and (s.doorPhase=="cross" or s.doorPhase=="align door") and not s.doorAim) or portal
    if doorway and delta:Length2D()>5 then
        -- Movement commands below are already transformed into view-relative
        -- forward/side input, so waiting for an exact eye yaw causes stalls.
        -- Commit to the checked line without zeroing movement on turns.
        local yaw=delta:Angle().y
        if math.abs(math.AngleDifference(yaw,ang.y))<=12 then ang=Angle(0,yaw,0) end
    end
    cmd:SetViewAngles(ang); p:SetEyeAngles(ang)
    if p:Team()==TEAM_HS_SURVIVOR and not hop and not drop and not s.doorPlan then survivorDefenseInput(p,s,now) end
    if not hop and not drop and not s.doorPlan and not s.unstuck and not activePortal and not activePatch
        and s.lookYaw and (s.lookUntil or 0)>now and math.abs(math.AngleDifference(ang.y,s.lookYaw))<12 then
        if not s.lookReached then s.lookReached=now; s.nextThink=0 end
    end
    local hot=pursuitPressure(p,s,now)
    local portalRun=activePortal and s.portalSteer.cross and not s.portalSteer.duck
    local doorRun=s.doorPlan and s.doorPhase=="cross" and not s.duck and not s.doorAim
    local runNode=(hot or s.pursuitRun) and s.path and s.pathIndex and s.way==s.path[s.pathIndex] and s.path[s.pathIndex+1]
        and not (s.path.tight and s.path.tight[s.pathIndex]) and not (s.path.mustLand and s.path.mustLand[s.pathIndex])
    local runFlow=hot or s.pursuitRun
    local stairRun=not hop and not drop and not s.doorPlan and not s.unstuck and not activePortal and not activePatch
        and s.stairRunWay==s.way and (s.stairRunUntil or 0)>now
    local sprint=(not doorway or runFlow and (portalRun or doorRun)) and (s.sprint or runFlow and (portalRun or doorRun)) and p:GetNWFloat("HS2_NoRunUntil",0)<=now and p:GetNWFloat("HS2_ExhUntil",0)<=now
    local duck=not s.doorRam and canDuck(p) and (s.duck or (s.duckUntil or 0)>now or (not hop and personality(p)=="sneaky" and (s.hideUntil or 0)>now))
    if drop then duck=drop.duck and canDuck(p) end
    if hop then duck=canDuck(p) and hop.started~=nil and (not p:OnGround() or now-hop.started>=0.045) end
    if duck then cmd:AddKey(IN_DUCK) end
    sprint=not drop and not duck and not s.stop and (delta:Length2D()>32 or (hot or s.pursuitRun) and (portalRun or doorRun or runNode or stairRun or s.pursuitRun and (activePatch or s.detour and (s.detourUntil or 0)>now)) and delta:Length2D()>8) and ((not hop and sprint) or (hop and not hop.started and hop.run and hop.prep~="back")) and manageSprint(p,s,true,s.danger,now)
    if not hop and not s.doorRam and (navAttr(s.currentArea,NAV_MESH_WALK or 64) or s.doorAim or s.unstuck or ((s.stairUntil or 0)>now and not stairRun) or s.detour and (s.detourUntil or 0)>now and not s.pursuitRun) then sprint=false end
    -- Roaming reserve applies even between full AI decisions; combat/ram are exempt.
    if sprint and p:Team()==TEAM_HS_SURVIVOR and not hop and not s.doorRam and not IsValid(s.enemy) and (s.seenUntil or 0)<=now and (s.alertUntil or 0)<=now and not chaseMomentum(s,now) and ((s.roamRunUntil or 0)<=now or staminaFraction(p)<=(personality(p)=="sneaky" and 0.58 or 0.44)) then sprint=false end
    s.runInput=sprint==true
    if sprint then cmd:AddKey(IN_SPEED) end
    local tightMove=not hop and not drop and not s.doorPlan and s.path and s.pathIndex
        and s.way==s.path[s.pathIndex] and (not s.steer or s.steer==s.way) and s.path.tight and s.path.tight[s.pathIndex]
    if delta:Length2D()>((hop or drop or tightMove or doorway or activePatch or s.unstuck or (s.stairUntil or 0)>now) and 5 or 10) then
        local speed=HS2_MoveTargetSpeed and HS2_MoveTargetSpeed(p,sprint,duck) or (sprint and p:GetRunSpeed() or p:GetWalkSpeed())
        speed=math.max(0,speed)
        -- HS2 drains stamina even without Shift above its configured velocity threshold.
        if not sprint and not hop and cvnum("hs2_stamina_enabled",1)~=0 and HS2_KmhToU then
            local threshold=HS2_KmhToU(cvnum("hs2_stamina_drain_kmh",45))
            if threshold>0 then speed=math.min(speed,threshold*0.80) end
        end
        if hop and hop.prep=="back" then speed=math.min(speed,math.max(35,delta:Length2D()*6)) end
        if hop and hop.short then speed=math.min(speed,math.max(45,delta:Length2D()*4),hop.onTop and 125 or 165) end
        if (doorway or activePatch) and not (sprint and ((runFlow and (portalRun or doorRun)) or activePatch and s.pursuitRun)) then speed=math.min(speed,170,math.max(65,delta:Length2D()*7)) end
        if not s.doorRam and not hop then
            local path,index=s.path,s.pathIndex
            local nextPoint=path and index and s.way==path[index] and (not s.steer or s.steer==s.way) and not s.doorPlan and path[index+1]
            local straight=false
            if nextPoint then
                local turn=nextPoint-s.way
                local height=turn.z
                turn.z=0
                straight=math.abs(height)<=p:GetStepSize() and turn:Dot(delta)>0.85*turn:Length2D()*delta:Length2D()
                if straight and path.tight and (path.tight[index] or path.tight[index+1]) and not (hot and sprint) then
                    speed=math.min(speed,180)
                end
            end
            local close=visible and s.closeFollow and s.closeEnemy==s.enemy
            local flow=s.patrol and s.goal==s.patrol and s.flowFor==s.patrol and s.flowLead
                and now<=(s.flowUntil or 0) and inWaypointCircle(pos,s.patrol,normalWaypointRadius()+50)
            if not straight and not close and not flow and not doorway and not activePatch and not stairRun and s.doorPhase~="cross" then
                if not s.unstuck then
                    speed=math.min(speed,math.max(nextPoint and (hot and sprint and 145 or 85) or (hot and sprint and 110 or 24),delta:Length2D()*(nextPoint and 8 or 5)))
                end
            end
        end
        local doorPursuit=p:Team()==TEAM_HS_KILLER and (s.seenUntil or 0)>now and not s.stop and (s.doorPhase=="use door" or s.doorPhase=="approach door" or s.doorPhase=="touch door")
        if s.unstuck then speed=math.min(speed,150,math.max(45,delta:Length2D()*6)) end
        if not hop and not s.doorRam and ((s.door and IsValid(s.door) and s.doorPhase~="approach button" and s.doorPhase~="cross" and not doorPursuit) or ((s.stairUntil or 0)>now and not stairRun)) then speed=math.min(speed,100) end
        local relative=math.rad(math.AngleDifference(delta:Angle().y,ang.y))
        local forward,side=math.cos(relative)*speed,-math.sin(relative)*speed
        cmd:SetForwardMove(forward); cmd:SetSideMove(side)
        if forward>1 then cmd:AddKey(IN_FORWARD) elseif forward< -1 then cmd:AddKey(IN_BACK) end
        if side>1 then cmd:AddKey(IN_MOVERIGHT) elseif side< -1 then cmd:AddKey(IN_MOVELEFT) end
    end
    local usingSkill=not hop and not drop and not s.unstuck and not s.doorPlan and abilities:GetBool() and (p.HS2_NoAbilityUntil or 0)<=now and not (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p))
    local sensing=p:GetNW2Bool("HK.Sense",false)
    local heavy=not sensing and usingSkill and (s.secondaryUntil or 0)>now and playing(s.enemy,TEAM_HS_SURVIVOR) and inputSight(s.enemy)
    if heavy then cmd:AddKey(IN_ATTACK2) end
    local leap=usingSkill and not s.leapIssued and (s.leapUntil or 0)>now
        and playing(s.enemy,TEAM_HS_SURVIVOR) and inputSight(s.enemy) and clearCharge(p,s.enemy)
        and p:OnGround() and jumpAllowed(p,now)
    if leap then
        local aim=(s.enemy:WorldSpaceCenter()-p:EyePos()):Angle()
        cmd:SetViewAngles(Angle(0,aim.y,0)); p:SetEyeAngles(Angle(0,aim.y,0))
        cmd:AddKey(IN_JUMP); s.leapIssued=true
    end
    if p:Team()==TEAM_HS_KILLER and attackVisible and not sensing and not heavy and not leap and not (p:GetNWString("HS2_CharID","")=="Sonic_EYX" and p.isInvisible)
        and not (IsValid(pill) and pill:GetNWBool("FakePuppet_witheredbon_gentoi",false)) then
        -- Pulse M1; HS2 and the pill pack own actual cooldown, damage and hitboxes.
        if now>=(s.nextMeleeProbe or 0) and now>=(s.nextAttack or 0) and m1Available(p,now) then
            s.nextMeleeProbe=now+0.12
            if meleeReady(p,s.enemy) then
                cmd:AddKey(IN_ATTACK)
                -- One press, no repeated held input. The mode owns the real cooldown.
                s.nextAttack=now+math.max(0.20,IsValid(pill) and cvnum("hs2_pill_m1_cd",1.5) or 0.25)
            end
        end
    end
    if hop and not hop.prep then
        if not hop.started then
            hop.started=now
            s.jumpDetail="jump input sent"
            cmd:AddKey(IN_JUMP)
        elseif now-hop.started<0.045 and p:OnGround() and jumpAllowed(p,now) then
            cmd:AddKey(IN_JUMP)
        end
        -- Source crouch-jump: start from standing, then hold crouch through the flight.
        if canDuck(p) and (not p:OnGround() or now-hop.started>=0.045) then cmd:AddKey(IN_DUCK) end
    end
    if not hop then doorInput(p,s,cmd,now) end
end
-- V21: measured, so hs2_ai_perf shows the per-tick input cost as well.
hook.Add("StartCommand","HS2_StandaloneAI_Input",function(p,cmd)
    if not owned(p) then return end
    local t0=SysTime()
    inputTick(p,cmd)
    aiPerf=aiPerf or {avg=0,peak=0}
    aiPerf.inputSince=aiPerf.inputSince or t0
    aiPerf.inputAcc=(aiPerf.inputAcc or 0)+(SysTime()-t0)
end)
