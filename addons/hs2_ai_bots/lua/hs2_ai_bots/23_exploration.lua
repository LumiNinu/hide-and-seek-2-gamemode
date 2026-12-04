-- V16: long-lived sector coverage and an idle watchdog (no per-tick traces).
function sectorID(q)
    return math.floor(q.x/320)..":"..math.floor(q.y/320)..":"..math.floor(q.z/128)
end
function coveragePenalty(p,s,q,now)
    local id=sectorID(q)
    local c=s.coverage and s.coverage[id]
    local score=0
    if c then score=math.max(0,1-(now-c.last)/180)*650+math.min(c.count,12)*45 end
    if s.exploreFrom and (s.forceExploreUntil or 0)>now and q:DistToSqr(s.exploreFrom)<440^2 then score=score+1500 end
    return score
end
function recordCoverage(p,s,now)
    if now<(s.coverAt or 0) then return end
    s.coverAt=now+1.5
    local pos=p:GetPos(); local id=sectorID(pos)
    s.coverage=s.coverage or {}
    local c=s.coverage[id] or {count=0,last=0}
    c.last=now; c.count=c.count+1; s.coverage[id]=c
    if now>=(s.coverCleanAt or 0) then
        s.coverCleanAt=now+30
        for k,v in pairs(s.coverage) do if now-v.last>300 then s.coverage[k]=nil end end
    end
end
function intentionalIdle(s,now)
    return s.taskAt or (s.hideUntil or 0)>now or (s.pauseUntil or 0)>now or s.resting or s.hop or s.drop or s.unstuck
end
function explorationWatch(p,s,now)
    recordCoverage(p,s,now)
    local lms=GetGlobalBool("HS2_LMS",false) and p:Team()==TEAM_HS_SURVIVOR
    local threatened=IsValid(s.enemy) or (s.seenUntil or 0)>now
    if (heatCombat(p,s,now) and (not lms or threatened)) or intentionalIdle(s,now) or s.doorPlan or s.ambush or s.juke then
        s.idleOrigin=nil; s.idleSince=nil; s.sectorOrigin=nil; s.sectorSince=nil; return
    end
    local pos=p:GetPos()
    if not s.idleOrigin or pos:DistToSqr(s.idleOrigin)>55^2 then s.idleOrigin=pos; s.idleSince=now end
    if not s.sectorOrigin or pos:DistToSqr(s.sectorOrigin)>330^2 then s.sectorOrigin=pos; s.sectorSince=now end
    local idle=now-(s.idleSince or now)>6
    local confined=now-(s.sectorSince or now)>(lms and 12 or 20)
    if not idle and not confined then return end
    -- Do not interrupt a genuine long route because a winding corridor
    -- takes time. Only reset a confined LMS bot with no active NAV progress.
    if lms and not idle and s.path and s.path[s.pathIndex or 1] and s.pathGoal
        and not s.stop and p:GetVelocity():Length2D()>35 then
        if s.lmsWatchPath~=s.path or (s.pathIndex or 1)>(s.lmsWatchIndex or 0) then
            s.lmsWatchPath=s.path; s.lmsWatchIndex=s.pathIndex or 1
            s.sectorSince=now; return
        end
    end
    -- Keep valid combat, special actions, and door sessions outside this watchdog.
    s.exploreFrom=pos; s.forceExploreUntil=now+18
    s.lastExploreReset=idle and "idle >6s" or "same sector >20s"
    rememberRoam(s,s.goal or pos,now)
    failRoute(p,s,now)
    if lms then s.lmsGoal=nil; s.lmsTry=0; s.lmsOrigin=pos end
    s.badGoal=pos; s.badGoalUntil=now+16
    s.patrolTry=0; s.ritualTry=now+18; s.squadExploreUntil=now+18
    s.nextHide=now+18; s.roamDoorAt=now+18; s.detour=nil; s.detourUntil=0
    s.idleOrigin=pos; s.idleSince=now; s.sectorOrigin=pos; s.sectorSince=now
end
function forcedExplore(s,now) return (s.forceExploreUntil or 0)>now end
function takePatrolPreview(s,now)
    local nextGoal
    if s.previewFor==s.patrol and now<=(s.previewUntil or 0) then nextGoal=s.previewPatrol end
    s.previewFor=nil; s.previewPatrol=nil; s.previewUntil=nil
    return nextGoal
end

-- Prepare a short, supported continuation before reaching the circle.
-- This runs only in the budgeted brain, not in every movement command.
function preparePatrolFlow(p,s,now)
    local q=s.patrol
    if not q or heatCombat(p,s,now) or s.doorPlan or nearNarrowPortal(p,s)
        or now<(s.flowProbeAt or 0) then return end
    local pos=p:GetPos(); local delta=q-pos; delta.z=0
    if delta:Length2D()>normalWaypointRadius()+110 or math.abs(q.z-pos.z)>p:GetStepSize()+3 then return end
    s.flowProbeAt=now+0.55+(p:EntIndex()%4)*0.03
    local dir=p:GetVelocity(); dir.z=0
    if dir:Length2D()<30 then dir=delta end
    if dir:Length2D()<8 then dir=p:GetForward(); dir.z=0 end
    if dir:Length2D()<1 then return end
    local yaw=dir:Angle().y
    local best,score
    for _,off in ipairs({0,35,-35,75,-75}) do
        local lead=groundPoint(p,pos+Angle(0,yaw+off,0):Forward()*150)
        if lead and (lead-q):Length2D()>normalWaypointRadius()+12 then
            local clear,duck=navShortcut(p,lead)
            if clear and fullHullRoom(p,lead,duck) then
                local v=math.abs(off)+(duck and 20 or 0)
                if not score or v<score then best,score=lead,v end
            end
        end
    end
    s.flowFor=q; s.flowLead=best; s.flowUntil=now+1.25
end

function finishPatrol(p,s,now)
    local previous=s.patrol
    local flow=s.flowFor==previous and now<=(s.flowUntil or 0) and s.flowLead or nil
    local nextGoal=takePatrolPreview(s,now)
    s.flowFor=nil; s.flowLead=nil; s.flowUntil=nil
    local pos=p:GetPos()
    -- A preview beyond local trace range can still have a clear first
    -- leg. Prefer it rather than changing direction at each circle.
    local function leadTo(q)
        if not q then return nil end
        local delta=q-pos; delta.z=0
        if delta:Length2D()<=120 then return q end
        return groundPoint(p,pos+delta:GetNormalized()*120)
    end
    local previewLead=leadTo(nextGoal)
    -- A local lead is only a fallback when no strategic preview exists.
    -- Do not replace a far goal merely because the direct first leg is blocked.
    if flow and not nextGoal then
        local clear,duck=navShortcut(p,flow)
        if clear and (flow-pos):Length2D()>normalWaypointRadius()+8 then nextGoal=flow end
    end
    s.patrol=nextGoal; s.goal=nextGoal; s.patrolAt=nextGoal and now+20 or 0; s.patrolTry=0
    s.patrolExtensions=0; s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.pathRetryAt=0
    s.way=nil; s.steer=nil; s.detour=nil; s.detourUntil=0; s.nextThink=0
    if not nextGoal then return end
    rememberRoam(s,nextGoal,now)
    local lead=leadTo(nextGoal)
    if lead then
        local clear,duck=navShortcut(p,lead)
        if clear then
            s.way=lead; s.stop=false; s.moveIntent=now+1
            s.duck=duck==true
            if duck then s.duckUntil=math.max(s.duckUntil or 0,now+0.6)
            elseif fullHullRoom(p,pos,false) then s.duckUntil=0 end
            s.sprint=not duck and s.pursuitRun or false
            s.waypointDetail="circle -> next"; s.waypointDetailUntil=now+2
        end
    end
end

-- A long exploration route should not expire simply because it takes time to walk.
function patrolExpired(p,s,now)
    if not s.patrol then return true end
    if patrolArrived(p,s,now) then return true end
    if (s.patrolAt or 0)>now then return false end
    if s.path and s.pathGoal and s.pathGoal:DistToSqr(s.patrol)<140^2 and s.path[s.pathIndex or 1]
        and not s.stop and p:GetVelocity():Length2D()>35 and (s.patrolExtensions or 0)<2 then
        s.patrolExtensions=(s.patrolExtensions or 0)+1; s.patrolAt=now+8; return false
    end
    return true
end
