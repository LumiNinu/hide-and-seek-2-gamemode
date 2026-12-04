-- HS2 AI Bots V14 | private module environment
function decide(p,s,now)
    local killer=p:Team()==TEAM_HS_KILLER
    local lms=GetGlobalBool("HS2_LMS",false)
    if s.team~=p:Team() or s.round~=HS2.RoundStartTime then
        for k in pairs(s) do s[k]=nil end
        s.team=p:Team(); s.round=HS2.RoundStartTime
    end
    if s.climb then return end
    if s.hop and now<s.hop.untilTime then return end
    if s.drop and now<s.drop.untilTime then return end
    s.drop=nil
    if s.badEdges then for edge,t in pairs(s.badEdges) do if t<=now then s.badEdges[edge]=nil end end end
    if s.badDoors then for ent,t in pairs(s.badDoors) do if t<=now or not IsValid(ent) then s.badDoors[ent]=nil end end end
    s.hop=nil
    updateScan(p,now)
    local enemy,reason=findEnemy(p,killer and TEAM_HS_SURVIVOR or TEAM_HS_KILLER,killer and 2600 or 1300,s.enemy)
    s.perception=reason
    local previous=s.enemy
    local oldWay=s.way
    s.lookRoute=s.steer or oldWay
    local charging=not killer and (p.HS2_NGAim or p.HS2_LuckAiming or (s.shoveUntil or 0)>now)
    if (not IsValid(enemy) or s.aimTarget~=enemy) and not (charging and playing(s.aimTarget,TEAM_HS_KILLER) and (s.aimUntil or 0)>now) then
        s.aimTarget=nil; s.aimMode=nil; s.aimUntil=nil
    end
    s.pursuitRun=false; s.enemy=enemy; s.enemyClaimUntil=IsValid(enemy) and now+2 or 0; s.attack=false; s.sprint=false; s.way=nil; s.steer=nil; s.duck=false; s.stop=false; s.doorAim=nil; s.useTarget=nil
    updateSenses(p,s,enemy,now)
    directorRefresh(p,s,enemy,now)
    manageSprint(p,s,false,nil,now)
    local pos=p:GetPos()
    local style=personality(p)
    if lms or (s.alertUntil or 0)>now then s.hideUntil=nil; s.pauseUntil=nil end
    if not killer and (s.alertUntil or 0)>now then s.ritualGoal=nil; s.task=nil; s.taskAt=nil end
    s.currentArea=standingNavArea(pos) or nearest(pos)
    if now>=(s.visitAt or 0) then
        s.visitAt=now+1.0
        local a=s.currentArea
        s.visited=s.visited or {}
        if navValid(a) then s.visited[a:GetID()]=now end
        for id,t in pairs(s.visited) do if now-t>75 then s.visited[id]=nil end end
    end
    recordNavHeat(p,s,now)
    trackRoam(p,s,now)
    explorationWatch(p,s,now)
    local goal
    local distance=IsValid(enemy) and pos:Distance(enemy:GetPos()) or nil
    s.danger=distance or (s.lastSeen and (s.seenUntil or 0)>now and pos:Distance(s.lastSeen) or nil)
    if killer and revealDecision(p,s,enemy,reason,now) then s.skillAt=now+0.85 end
    if s.doorPlan then
        if IsValid(enemy) then
            if killer then rememberEnemy(p,s,enemy,now) else rememberThreat(p,s,enemy:GetPos(),now,reason or "LOS") end
        end
        local d=s.doorPlan
        local unsafe=not killer and s.lastSeen and (s.seenUntil or 0)>now and d.phase~="cross"
            and d.cross and not escapeSegmentSafe(pos,d.cross,s.lastSeen)
        if unsafe then
            clearDoorPlan(s); s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.escapePlan=nil; s.fleeTry=0; s.fleeAt=0
        elseif updateDoor(p,s,now) then return end
    end
    if killer and killerAmbush(p,s,enemy,now) then return end
    if not killer and IsValid(enemy) then rememberThreat(p,s,enemy:GetPos(),now,reason or "LOS") end
    if not killer and survivorJuke(p,s,enemy,now) then
        skillDecision(p,s,enemy,distance,now)
        return
    end
    if s.path and s.pathUsesHeat and heatCombat(p,s,now) then
        s.path=nil; s.pathGoal=nil; s.pathIndex=nil; s.pathRetryAt=0
    end
    if not killer and s.lmsGoal and (not lms or IsValid(enemy) or (s.seenUntil or 0)>now) then
        if s.pathGoal==s.lmsGoal then s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.portalSteer=nil; s.localPathPatch=nil end
        s.lmsGoal=nil; s.lmsTry=0; s.lmsNavInfo=nil; s.fleeTry=0
    end
    if IsValid(enemy) then
        if killer then rememberEnemy(p,s,enemy,now) else rememberThreat(p,s,enemy:GetPos(),now,reason or "LOS") end
        s.hideUntil=nil; s.pauseUntil=nil; s.ritualGoal=nil; s.patrol=nil; s.roamDoorGoal=nil; s.squadExploreUntil=nil
        s.task=nil; s.taskAt=nil
        s.sprint=true
        if killer then
            goal=chaseGoal(p,s,enemy,reason,now)
            local reach=meleeReach(p,enemy)
            local delta=enemy:GetPos()-pos
            s.attack=delta:Length2D()<=reach and meleeHeightOK(p,enemy,enemy:GetPos()) and sight(p,enemy)
            if s.attack then goal=enemy:GetPos() end
        else
            goal=fleeGoalV17(p,s,s.lastSeen,now)
            s.sprint=true
        end
    elseif killer and (s.seenUntil or 0)>now and s.lastSeen then
        goal=lostSearchGoal(p,s,now); s.sprint=true
        -- A completed search step does not erase the sighting. If the
        -- nearby search is exhausted, use a fresh hunt route until timeout.
        if not goal and (not s.patrol or patrolExpired(p,s,now)) and now>=(s.patrolTry or 0) then
            s.patrolTry=now+1
            s.patrol=patrol(p,nil,now,false,"hunt"); s.patrolAt=now+12
        end
        goal=goal or s.patrol
    elseif not killer and (s.seenUntil or 0)>now and s.lastSeen then
        local threat=s.lastSeen
        s.ritualGoal=nil; s.hideUntil=nil; s.task=nil; s.taskAt=nil
        goal=fleeGoalV17(p,s,threat,now); s.sprint=true
    elseif not killer and lms then
        -- Keep a usable last escape route until it is consumed; otherwise
        -- choose a new distant NAV relocation without enemy knowledge.
        s.patrol=nil; s.patrolAt=0; s.task=nil; s.taskAt=nil; s.ritualGoal=nil
        if s.fleeGoal and s.path and s.pathGoal==s.fleeGoal and s.path[s.pathIndex or 1]
            and not ((s.pathIndex or 1)==#s.path and not (s.path.tight and s.path.tight[s.pathIndex])
                and not (s.path.mustLand and s.path.mustLand[s.pathIndex]) and sweptArrival(p,s.fleeGoal,nil,65,false,false)) then
            goal=s.fleeGoal
            s.lmsNavInfo="LMS: continue escape route"
        else
            s.fleeGoal=nil; s.escapePlan=nil; s.fleeThreat=nil
            goal=lmsRelocate(p,s,now)
        end
        s.sprint=goal~=nil and chaseMomentum(s,now)
    elseif not killer and chaseMomentum(s,now) then
        -- With no fresh direction, continue the already chosen escape
        -- instead of returning to a squad, tasks or random door exploration.
        if s.fleeGoal and s.path and s.path[s.pathIndex or 1] and not navReached(p,s.fleeGoal,65) then
            goal=s.fleeGoal
        else
            if not s.patrol or patrolExpired(p,s,now) then
                if now>=(s.patrolTry or 0) then
                    s.patrolTry=now+0.9
                    s.patrol=patrol(p,nil,now,false,"hide"); s.patrolAt=now+10
                end
            end
            goal=s.patrol
        end
        s.sprint=true
    else
        s.fleeGoal=nil; s.escapePlan=nil; s.fleeThreat=nil; s.fleeVisited=nil; s.escapeInfo=nil
        if not killer and not lms and (s.alertUntil or 0)<=now and not forcedExplore(s,now) and abilities:GetBool() and p:GetNWString("HS2_CharID","")=="survivor_angel"
            and not p:GetNWBool("HS2_AngelRitOn",false) then
            if (s.ritualTry or 0)<now and (not s.ritualGoal or (s.ritualUntil or 0)<now) then
                s.ritualGoal=ritualSafe(p,s,pos,now) and pos or patrol(p,nil,now,false,"ritual")
                s.ritualTry=now+5; s.ritualUntil=now+20
            end
            goal=s.ritualGoal
            if goal and pos:DistToSqr(goal)<75*75 and not ritualSafe(p,s,pos,now) then s.ritualGoal=nil; goal=nil end
        else s.ritualGoal=nil end
        if not goal and not killer and not lms and not forcedExplore(s,now) and (style=="team" or style=="support") then
            local paired
            goal,paired=squadGoal(p,squadLeader(p),s)
            -- No goal means patrol independently rather than freeze next to the partner.
        end
        if not goal and not killer and (s.alertUntil or 0)<=now and style=="sneaky" and not lms and not forcedExplore(s,now) then
            if (s.hideUntil or 0)>now then
                s.goal=nil; s.task=nil; s.path=nil; s.taskAt=nil; s.lastPos=nil
                skillDecision(p,s,nil,nil,now); return
            end
            if (s.nextHide or 0)<=now and s.patrol and pos:DistToSqr(s.patrol)<70*70 and cover(p,pos)>=3 then
                s.hideUntil=now+math.Rand(3,6); s.nextHide=s.hideUntil+math.Rand(12,20)
                s.patrol=nil; s.goal=nil; s.path=nil; s.lastPos=nil; return
            end
        end
        s.task=not goal and not killer and not lms and (s.alertUntil or 0)<=now and chooseTask(p,s) or nil
        if s.task then
            goal=s.task.pos
            s.goal=goal; s.goalUntil=now+1.5
            if taskWithinReach(p,s.task) then
                if not s.taskAt or s.taskHold~=s.task then
                    s.taskHold=s.task; s.taskAt=now+math.Clamp(tonumber(s.task.targetTime) or 25,15,40)
                end
                if now>=s.taskAt and taskFree(s.task) then
                    local t=s.task
                    s.task=nil; s.taskAt=nil
                    HS2_CompleteTask(t,p)
                end
                return
            end
        end
        s.taskAt=nil
        if killer and not goal then
            goal=directorSearchGoal(p,s,now)
            if goal then s.sprint=pos:DistToSqr(goal)>100^2 end
        end
        if not goal and not killer and not lms and not forcedExplore(s,now) then goal=exploreDoor(p,s,now) end
        if not goal then
            local patrolMode=killer and "hunt" or ((lms or style=="sneaky") and "hide" or nil)
            -- Arrival is not subject to the patrol retry timer. Consume
            -- the finished circle in the brain just as in StartCommand.
            if s.patrol and patrolArrived(p,s,now) then
                preparePatrolFlow(p,s,now)
                finishPatrol(p,s,now)
            end
            if (not s.patrol or (s.patrolAt or 0)<=now and patrolExpired(p,s,now)) and (s.patrolTry or 0)<now then
                s.patrolTry=now+1.5
                local nextPatrol=takePatrolPreview(s,now) or patrol(p,nil,now,false,patrolMode)
                if nextPatrol or patrolArrived(p,s,now) then
                    if nextPatrol~=s.patrol then
                        s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.pathRetryAt=0
                        s.detour=nil; s.detourUntil=0; s.localPathPatch=nil; s.portalSteer=nil
                    end
                    s.patrol=nextPatrol
                end
                rememberRoam(s,s.patrol,now)
                s.patrolExtensions=0
                s.patrolAt=now+(killer and math.Rand(16,25) or math.Rand(15,24))
            elseif s.patrol and (s.previewFor~=s.patrol or (s.previewUntil or 0)<now)
                and (s.patrol-pos):Length2D()<=normalWaypointRadius()+160
                and math.abs(s.patrol.z-pos.z)<=p:GetStepSize()+3
                and not nearNarrowPortal(p,s) then
                s.previewFor=s.patrol; s.previewUntil=now+3
                s.previewPatrol=patrol(p,nil,now,false,patrolMode)
            end
            goal=s.patrol
            if goal then preparePatrolFlow(p,s,now) end
            if killer and goal then s.sprint=pos:DistToSqr(goal)>80^2 or (s.ambushRushUntil or 0)>now or chaseMomentum(s,now) end
        end
    end
    if not killer and not IsValid(enemy) and (s.seenUntil or 0)<=now then
        if chaseMomentum(s,now) then
            s.sprint=goal~=nil
        elseif lms then
            s.sprint=goal~=nil and ((s.lmsBurstUntil or 0)>now or staminaFraction(p)>0.78 and roamingSprint(p,s,goal,now))
        else
            s.sprint=((s.alertUntil or 0)>now and goal~=nil) or roamingSprint(p,s,goal,now)
        end
    end
    s.goal=goal; s.goalUntil=now+1.5
    s.sprint=manageSprint(p,s,s.sprint,s.danger,now)
    skillDecision(p,s,enemy,distance,now)
    -- Preserve intent separately from the geometry controller. Special
    -- abilities may intentionally suppress sprint; do not override those.
    s.pursuitRun=s.sprint -- locomotion intent, including reserve-aware roaming runs
    local skillPill=killer and HS2.GetPillEnt and HS2.GetPillEnt(p)
    if s.abilityMove or (IsValid(skillPill) and (skillPill:GetNWBool("locust_indomain_gen",false) or skillPill:GetNWBool("EnterPortal_redrawn",false))) then
        s.way=nil; s.steer=nil; s.attack=false; s.sprint=false; return
    end
    if not allowed(p) then s.way=nil; s.steer=nil; s.sprint=false; return end
    if not distance and (s.pauseUntil or 0)>now then s.sprint=false; s.path=nil; s.lastPos=nil; return end
    if s.attack and (clearWay(p,goal,enemy) or (canDuck(p) and clearWay(p,goal,enemy,true))) then s.way=goal; navigateLocal(p,s,now); return end
    if not goal then
        local relocate=not killer and lms and (s.seenUntil or 0)<=now
        if not s.localGoal or (s.localAt or 0)<now or approachingWaypoint(p,s.localGoal) or navReached(p,s.localGoal,35) then
            local old=s.localGoal
            if relocate and old then rememberRoam(s,old,now) end
            -- Missing or disconnected NAV: prefer a newly visible exit,
            -- with the same per-door cooldown and normal interaction.
            local exit=relocate and exploreDoor(p,s,now,true) or nil
            s.localGoal=exit or patrol(p,not killer and (s.seenUntil or 0)>now and s.lastSeen or nil,now,true,relocate and "relocate" or nil)
            s.localAt=now+(relocate and 3 or 1.3)
            if relocate then s.lmsNavInfo=exit and "LMS: local door exit" or "LMS: local fallback / NAV retry" end
        end
        s.way=s.localGoal
        if s.way then
            s.sprint=manageSprint(p,s,killer or chaseMomentum(s,now) or roamingSprint(p,s,s.way,now),s.danger,now)
            s.pursuitRun=s.sprint
        end
        navigateLocal(p,s,now); return
    end
    -- A visible/aura-confirmed high target may not be connected by the NAV.
    -- Commit to a checked approach before A* diverts to a distant ground path.
    if killer and goal.z>pos.z+p:GetStepSize()+3 and (goal-pos):Length2D()<=240
        and not s.doorPlan and not nearNarrowPortal(p,s) and not stairArea(s.currentArea) and not stairPathPoint(s) then
        if (goal-pos):Length2D()<=120 and beginHop(p,s,goal,now) then return end
        if beginClimb(p,s,goal,now) then return end
    end
    -- Route commitment: keep a usable route while another bot holds the global
    -- path budget. A moving chase target must not force a random local goal each think.
    local chase=killer and (IsValid(enemy) or (s.seenUntil or 0)>now or chaseMomentum(s,now))
    local fleeing=not killer and s.lastSeen and (s.seenUntil or 0)>now
    -- Preserve an in-flight short portal/bypass across routine replans.
    -- The existing controllers already revalidate their physical segments.
    local portal=s.portalSteer
    local path,index=s.path,s.pathIndex
    local crossing=portal and path and path.portalPairs and index
        and path.portalPairs[index]==portal.pair and now<portal.untilTime
    local patch=activeLocalPatch(s,now)
    local routeStable=s.pathGoal and s.pathGoal:DistToSqr(goal)<=(chase and 260 or 140)^2
    local keepLocal=routeStable and (crossing or patch) and not (IsValid(enemy) and IsValid(previous) and previous~=enemy)
    local direct=clearWay(p,goal,killer and enemy or nil)
    if not direct and canDuck(p) then direct=clearWay(p,goal,killer and enemy or nil,true) end
    if fleeing and direct and (not escapeSegmentSafe(pos,goal,s.lastSeen) or (s.escapePlan==goal and s.path and s.path[s.pathIndex or 1])) then direct=false end
    if not direct and chase and reason=="LOS" then
        -- LOS can extend beyond clearWay's 320-unit cap. Follow a checked forward segment.
        local delta=goal-pos
        if delta:Length2D()>240 then
            local q=pos+delta:GetNormalized()*220
            if clearWay(p,q,enemy) or (canDuck(p) and clearWay(p,q,enemy,true)) then
                direct=true; s.way=q
            end
        end
    end
    -- Keep the existing route near corners unless the actual target is directly
    -- reachable, not merely a short line-of-sight segment in its direction.
    if direct and s.way and s.path and s.path[s.pathIndex or 1] then
        direct=false; s.way=nil
    end
    if chase and direct and s.path and s.path[s.pathIndex or 1] and pos:DistToSqr(goal)>180^2 then
        s.directSince=s.directSince or now
        if now-s.directSince<0.6 then direct=false; s.way=nil end
    elseif not direct then s.directSince=nil end
    if keepLocal or (not killer and lms and s.path and s.pathGoal==goal and s.path[s.pathIndex or 1]) then direct=false; s.way=nil end
    if direct then
        s.path=nil; s.pathGoal=nil; s.pathIndex=nil; s.way=s.way or goal
    else
        local changed=not s.pathGoal or s.pathGoal:DistToSqr(goal)>(chase and 260 or 140)^2
        local exhausted=not s.path or not s.path[s.pathIndex or 1]
        local partialEnd=s.pathPartial and not exhausted and s.pathIndex==#s.path
            and approachingWaypoint(p,s.path[s.pathIndex])
        local switched=IsValid(enemy) and IsValid(previous) and previous~=enemy
        if switched then s.repathAt=0 end
        if not keepLocal and not (not killer and lms and not exhausted and s.pathGoal==goal and not s.pathPartial)
            and (not (fleeing and s.escapePlan==goal and not exhausted and not changed)) and (exhausted or partialEnd or switched or ((changed or s.pathPartial) and (s.repathAt or 0)<=now) or (chase and (s.repathAt or 0)+3<=now)) and now>=nextPath and now>=(s.pathRetryAt or 0) then
            nextPath=now+0.20
            local useHeat=heatEnabled:GetBool() and not chase and not fleeing and not s.task and not s.ritualGoal
                and goal==s.patrol and not heatCombat(p,s,now)
            local path,partial=route(p,pos,goal,fleeing and s.lastSeen or nil,not fleeing,useHeat)
            s.pathRetryAt=now+math.Rand(0.9,1.3)
            if path then
                -- If a refreshed route includes our current area, skip a near
                -- point behind us only when the following segment is reachable.
                local index=1
                if path[2] and not smoothProtected(p,path,1) and not smoothProtected(p,path,2) and oldWay and not reached(pos,oldWay) and path[1]:DistToSqr(pos)<90^2 and path[1]:DistToSqr(oldWay)>path[2]:DistToSqr(oldWay)
                    and (clearWay(p,path[2]) or (canDuck(p) and clearWay(p,path[2],nil,true))) then index=2 end
                s.path=path; s.pathGoal=goal; s.pathIndex=index; s.pathPartial=partial; s.pathUsesHeat=useHeat
                s.repathAt=now+(chase and 1.15 or 2.0)+math.Rand(0,0.5)
            else
                s.repathAt=now+1.0
                -- If a destination is gone, never return to an already traversed node.
                if exhausted then s.path=nil; s.pathIndex=nil; if fleeing then s.fleeAt=0 end end
            end
        end
        if s.path then followPath(p,s,now) end
        -- A previous safe waypoint is better than a new random local destination
        -- during a budget wait, but only when continuing toward the known target.
        if not s.way and (chase or fleeing or chaseMomentum(s,now)) and oldWay and not navReached(p,oldWay)
            and (not fleeing or escapeSegmentSafe(pos,oldWay,s.lastSeen))
            and (not chase or oldWay:DistToSqr(goal)<pos:DistToSqr(goal))
            and (clearWay(p,oldWay) or (canDuck(p) and clearWay(p,oldWay,nil,true))) then s.way=oldWay end
    end
    if not s.way then
        local toward=goal-pos; toward.z=0
        if toward:Length2D()>8 then
            toward:Normalize()
            local tr=passage(p,pos,pos+toward*100,false)
            if isDoor(tr.Entity) and (not s.badDoors or (s.badDoors[tr.Entity] or 0)<=now) then
                beginDoor(p,s,tr.Entity,toward,tr.HitPos,now); updateDoor(p,s,now); return
            end
        end
        if not stairArea(s.currentArea) and not stairPathPoint(s) and (goal-pos):Length2D()<150 and beginHop(p,s,goal,now) then s.way=goal; s.lastPos=nil; return end
        if not s.localGoal or (s.localAt or 0)<now or pos:DistToSqr(s.localGoal)<45*45
            or approachingWaypoint(p,s.localGoal) then
            if chase then
                local toward=goal-pos; toward.z=0
                if toward:Length2D()>8 then
                    toward:Normalize()
                    if localDetour(p,s,toward,now) then s.localGoal=s.steer else s.localGoal=patrol(p,nil,now,true) end
                end
            else
                s.localGoal=patrol(p,fleeing and s.lastSeen or nil,now,true)
            end
            s.localAt=now+1.5
        end
        s.way=s.localGoal
    end
    if fleeing and s.way and not escapeSegmentSafe(pos,s.way,s.lastSeen) then
        s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.escapePlan=nil; s.portalSteer=nil; s.localPathPatch=nil
        s.fleeTry=0; s.fleeAt=0; s.detour=nil; s.steer=nil
        s.way=patrol(p,s.lastSeen,now,true)
        if s.way and not escapeSegmentSafe(pos,s.way,s.lastSeen) then s.way=nil end
        s.waypointDetail="escape: danger ahead"; s.waypointDetailUntil=now+1.5
    end
    if s.way then
        -- Do not overwrite the actual path node; use a separate steering target.
        s.steer=not killer and not fleeing and not nearNarrowPortal(p,s) and not stairPathPoint(s) and not stairArea(s.currentArea) and separate(p,s.way) or nil
        if s.steer then
            local delta=s.way-pos; delta.z=0
            if delta:Length2D()>8 then
                local probe=passage(p,pos,pos+delta:GetNormalized()*math.min(100,delta:Length2D()),false)
                if isDoor(probe.Entity) then s.steer=nil end
            end
        end
        navigateLocal(p,s,now)
        if s.hop or s.doorAim or s.stop or s.doorPlan then return end
        s.blockedSince=nil
    end
end
