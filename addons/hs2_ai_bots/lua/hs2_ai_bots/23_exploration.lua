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
    if heatCombat(p,s,now) or intentionalIdle(s,now) or s.doorPlan then
        s.idleOrigin=nil; s.idleSince=nil; s.sectorOrigin=nil; s.sectorSince=nil; return
    end
    local pos=p:GetPos()
    if not s.idleOrigin or pos:DistToSqr(s.idleOrigin)>55^2 then s.idleOrigin=pos; s.idleSince=now end
    if not s.sectorOrigin or pos:DistToSqr(s.sectorOrigin)>330^2 then s.sectorOrigin=pos; s.sectorSince=now end
    local idle=now-(s.idleSince or now)>6
    local confined=now-(s.sectorSince or now)>20
    if not idle and not confined then return end
    -- Keep valid combat, special actions, and door sessions outside this watchdog.
    s.exploreFrom=pos; s.forceExploreUntil=now+18
    s.lastExploreReset=idle and "idle >6s" or "same sector >20s"
    rememberRoam(s,s.goal or pos,now)
    failRoute(p,s,now)
    s.badGoal=pos; s.badGoalUntil=now+16
    s.patrolTry=0; s.ritualTry=now+18; s.squadExploreUntil=now+18
    s.nextHide=now+18; s.roamDoorAt=now+18; s.detour=nil; s.detourUntil=0
    s.idleOrigin=pos; s.idleSince=now; s.sectorOrigin=pos; s.sectorSince=now
end
function forcedExplore(s,now) return (s.forceExploreUntil or 0)>now end
-- A long exploration route should not expire simply because it takes time to walk.
function patrolExpired(p,s,now,oldWay)
    if not s.patrol then return true end
    if patrolArrived(p,s,now) then return true end
    if oldWay==s.patrol and approachingWaypoint(p,s.patrol) and navShortcut(p,s.patrol) then return true end
    if (s.patrolAt or 0)>now then return false end
    if s.path and s.pathGoal and s.pathGoal:DistToSqr(s.patrol)<140^2 and s.path[s.pathIndex or 1]
        and not s.stop and p:GetVelocity():Length2D()>35 and (s.patrolExtensions or 0)<2 then
        s.patrolExtensions=(s.patrolExtensions or 0)+1; s.patrolAt=now+8; return false
    end
    return true
end
