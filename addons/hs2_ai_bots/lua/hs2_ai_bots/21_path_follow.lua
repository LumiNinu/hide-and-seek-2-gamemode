-- V15: player-bot equivalent of goal tolerance and lookahead. No engine NextBot required.
waypointRadius=CreateConVar("hs2_ai_waypoint_radius","44",FCVAR_ARCHIVE,"Navigation arrival radius only",24,64)
roamSprintEnabled=CreateConVar("hs2_ai_survivor_roam_sprint","1",FCVAR_ARCHIVE,"Short reserve-aware survivor roaming runs",0,1)
function navReached(p,q,radius)
    if not q then return false end
    local delta=q-p:GetPos()
    return math.abs(delta.z)<=math.Clamp(p:GetStepSize()+3,12,24) and delta:Length2D()<=(radius or waypointRadius:GetFloat())
end
-- Request the next decision before braking at the end of the current segment.
function approachingWaypoint(p,q)
    local delta=q-p:GetPos()
    if math.abs(delta.z)>p:GetStepSize()+3 then return false end
    delta.z=0
    local distance=delta:Length2D()
    if distance>128 then return false end
    local velocity=p:GetVelocity()
    local speed=velocity:Length2D()
    return speed>=80 and distance<=28+speed*0.20 and velocity:Dot(delta)>speed*distance*0.5
end
-- Lookahead is deliberately limited to flat/step-height segments, and never ignores a solid door.
function navShortcut(p,q)
    local pos=p:GetPos()
    if math.abs(q.z-pos.z)>p:GetStepSize()+3 or (q-pos):Length2D()>180 then return false end
    if clearWay(p,q) then return true,false end
    if canDuck(p) and clearWay(p,q,nil,true) then return true,true end
    return false
end
-- Check a swept segment rather than a single sampled position. Arrival is
-- monotonic for the current route; never force a return to the center of a circle.
function sweptArrival(p,q,previous,radius)
    local pos=p:GetPos(); local tolerance=math.Clamp(p:GetStepSize()+3,12,24)
    if navReached(p,q,radius) then return navShortcut(p,q) or (q-pos):Length2D()<8 end
    if not previous or pos:DistToSqr(previous)>180^2 then return false end
    local delta=pos-previous; local flat=Vector(delta.x,delta.y,0)
    local length=flat:LengthSqr(); if length<1 then return false end
    local off=q-previous; off.z=0
    local t=math.Clamp(off:Dot(flat)/length,0,1)
    local near=previous+delta*t
    if math.abs(near.z-q.z)>tolerance or (near-q):Length2D()>radius then return false end
    -- Verify the point from the actual swept position with the player's hull.
    -- This prevents arrival across a wall and does not skip floors.
    if (near-q):Length2D()<6 then return true end
    return not blocked(passage(p,near,q,false)) or (canDuck(p) and not blocked(passage(p,near,q,true)))
end
function patrolArrived(p,s,now)
    local q=s.patrol
    if not q then return false end
    local pos=p:GetPos(); local prev=s.patrolSampleGoal==q and now-(s.patrolSampleAt or 0)<0.6 and s.patrolSample or nil
    s.patrolSampleGoal=q; s.patrolSample=pos; s.patrolSampleAt=now
    return sweptArrival(p,q,prev,math.max(44,waypointRadius:GetFloat()))
end
-- V20: doorway alignment points must really be reached, otherwise the next
-- segment starts 44 units off-axis and clips the jamb.
function pointRadius(path,i)
    if path and path.tight and path.tight[i] then return alignRadius:GetFloat() end
    return waypointRadius:GetFloat()
end
function nearNarrowPortal(p,s)
    local path,i=s.path,s.pathIndex
    if not path or not path.tight or not i then return false end
    local pos=p:GetPos()
    for j=i,math.min(#path,i+2) do
        if path.tight[j] and (path[j]-pos):Length2D()<170 then return true end
    end
    return false
end
-- Blocked while crossing a doorway: go back to its "pre" point once and line up.
function alignRetry(p,s,now)
    local path,i=s.path,s.pathIndex
    if not doorAlign:GetBool() or not path or not path.tight or not i or (s.alignRetryAt or 0)>now then return false end
    if path.tight[i]~="post" or path.tight[i-1]~="pre" or s.way~=path[i] then return false end
    local q=path[i-1]
    if navReached(p,q,alignRadius:GetFloat()) then return false end
    local ok,duck=navShortcut(p,q)
    if not ok then return false end
    s.alignRetryAt=now+1.5; s.pathIndex=i-1; s.way=q; s.steer=nil; s.detour=nil; s.detourUntil=0
    s.duck=duck or false; s.stop=false; s.blockedSince=nil; s.lastUnstuck="door realign"
    if duck then s.duckUntil=now+1.4 end
    return true
end
function followPath(p,s,now)
    local path=s.path
    if not path then return nil end
    local index=s.pathIndex or 1
    local pos=p:GetPos()
    local previous=s.followSamplePath==path and now-(s.followSampleAt or 0)<0.6 and s.followSample or nil
    s.followSamplePath=path; s.followSample=pos; s.followSampleAt=now
    -- Consume a reached point even if the following turn is not yet visible.
    -- But don't mark a point on the other side of a wall as visited.
    for _=1,3 do
        local q=path[index]
        if not q or not sweptArrival(p,q,previous,pointRadius(path,index)) then break end
        index=index+1
    end
    local duck=false
    local probe=now>=(s.followLookAt or 0)
    if probe then s.followLookAt=now+0.25 end
    -- Skip at most two near nodes, only when we can physically reach the later node.
    -- Do not skip height transitions or a corner toward a point behind the bot.
    for _=1,(probe and 2 or 0) do
        local q,nextQ=path[index],path[index+1]
        if not q or not nextQ or (path.tight and path.tight[index]) then break end
        if (q-pos):Length2D()>110 or math.abs(q.z-pos.z)>p:GetStepSize()+3 or math.abs(nextQ.z-q.z)>p:GetStepSize()+3 then break end
        local a,b=q-pos,nextQ-pos; a.z=0; b.z=0
        if a:Dot(b)<0 and a:Length2D()>12 then break end
        if p:Team()==TEAM_HS_SURVIVOR and s.lastSeen and (s.seenUntil or 0)>now and not escapeSegmentSafe(pos,nextQ,s.lastSeen) then break end
        local ok,crouch=navShortcut(p,nextQ)
        if not ok then break end
        index=index+1; duck=crouch
    end
    s.pathIndex=index; s.way=path[index]
    if duck then s.duck=true; s.duckUntil=math.max(s.duckUntil or 0,now+1.4) end
    return s.way
end
function rememberLanding(p,s,move,now)
    if not move or not move.airborne or not move.origin then return end
    local pos=p:GetPos(); local dz=pos.z-move.origin.z
    if math.abs(dz)<p:GetStepSize()+4 then return end
    s.lastVertical={from=move.origin,to=pos,untilTime=now+9}
    if not IsValid(s.enemy) and (s.seenUntil or 0)<=now then
        -- A completed elevation change is exploration, not a reason to return to the takeoff point.
        rememberRoam(s,move.origin,now); rememberRoam(s,pos,now)
        if s.patrol and (s.patrol-move.origin):Length2D()<100 and math.abs(s.patrol.z-move.origin.z)<36 then
            s.patrol=nil; s.patrolAt=0; s.patrolTry=0
        end
    end
    if s.path then
        -- A landing may already be beyond the portal we jumped from. Consume
        -- only nearby, actually reached nodes, never a distant higher floor.
        local i=s.pathIndex or 1
        local last=math.min(#s.path,i+3)
        if s.path.tight then
            for j=i,last do
                if s.path.tight[j] then last=j; break end
            end
        end
        for j=last,i,-1 do
            local radius=s.path.tight and s.path.tight[j] and pointRadius(s.path,j) or 48
            if navReached(p,s.path[j],radius) and navShortcut(p,s.path[j]) then s.pathIndex=j; break end
        end
        followPath(p,s,now)
        s.steer=nil
    end
end
function reverseElevation(p,s,q,now)
    local v=s.lastVertical
    if not v or now>=v.untilTime or IsValid(s.enemy) or (s.seenUntil or 0)>now then return false end
    local pos=p:GetPos()
    return math.abs(pos.z-v.to.z)<28 and math.abs(q.z-v.from.z)<28 and (q-v.from):Length2D()<100 and (pos-v.to):Length2D()<180
end
function roamingSprint(p,s,goal,now)
    if not roamSprintEnabled:GetBool() or not goal or s.taskAt or s.ritualGoal or (s.hideUntil or 0)>now or (s.pauseUntil or 0)>now or s.doorPlan then return false end
    if (goal-p:GetPos()):Length2D()<190 or (s.duckUntil or 0)>now or (s.stairUntil or 0)>now then s.roamRunUntil=0; return false end
    local f=staminaFraction(p)
    if f<=0.65 then s.roamRunUntil=0; s.roamRunNext=math.max(s.roamRunNext or 0,now+3); return false end
    if (s.roamRunUntil or 0)>now then return true end
    if f<0.82 or now<(s.roamRunNext or 0) then return false end
    local style=personality(p)
    local dur=style=="scout" and math.Rand(1.7,2.4) or style=="sneaky" and math.Rand(0.7,1.1) or math.Rand(1.1,1.8)
    s.roamRunUntil=now+dur; s.roamRunNext=s.roamRunUntil+math.Rand(4,8)
    return true
end
