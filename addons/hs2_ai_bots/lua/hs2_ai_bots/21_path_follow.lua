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
local waypointProps={
    prop_physics=true, prop_physics_multiplayer=true, prop_physics_override=true,
    prop_dynamic=true, prop_dynamic_override=true, func_physbox=true, func_physbox_multiplayer=true,
}

local function arrivalAt(p,from,q,radius,strict,allowProp)
    local dx,dy,dz=q.x-from.x,q.y-from.y,q.z-from.z
    if dx*dx+dy*dy>radius*radius then return false end

    local tolerance=math.Clamp(p:GetStepSize()+3,12,24)
    if strict then
        if math.abs(dz)>tolerance then return false end
        return not blocked(passage(p,from,q,false)) or (canDuck(p) and not blocked(passage(p,from,q,true)))
    end

    local _,maxs=hullFor(p,p:Crouching())
    local sample={mask=MASK_PLAYERSOLID,filter=filter(p)}
    if math.abs(dz)<=tolerance then
        -- Only verify the line to the point. The player's hull need not fit at the exact center.
        local height=Vector(0,0,math.min(24,maxs.z*0.5))
        sample.start=from+height; sample.endpos=q+height
    elseif allowProp and p:OnGround() and dz>0 and dz<=maxs.z+math.min(p:GetStepSize(),8) then
        sample.start=q+Vector(0,0,8); sample.endpos=q-Vector(0,0,10)
        local surface=util.TraceLine(sample)
        if not surface.Hit or surface.StartSolid or surface.HitNormal.z<0.7 then return false end
        local ent=surface.Entity
        local prop=surface.HitWorld and (surface.HitBox or 0)>0
            or (IsValid(ent) and waypointProps[ent:GetClass()])
        if not prop then return false end
        -- Sight along the tabletop still has to be clear from the side the bot is on.
        sample.endpos=surface.HitPos+Vector(0,0,4)
        sample.start=Vector(from.x,from.y,sample.endpos.z)
    else
        return false
    end
    return not blocked(util.TraceLine(sample))
end

function sweptArrival(p,q,previous,radius,strict,allowProp)
    local pos=p:GetPos()
    if arrivalAt(p,pos,q,radius,strict,allowProp) then return true end
    if not previous or pos:DistToSqr(previous)>180^2 then return false end
    local dx,dy=pos.x-previous.x,pos.y-previous.y
    local length=dx*dx+dy*dy
    if length<1 then return false end
    local t=((q.x-previous.x)*dx+(q.y-previous.y)*dy)/length
    if t<0 or t>=1 then return false end
    return arrivalAt(p,previous+(pos-previous)*t,q,radius,strict,allowProp)
end
function patrolArrived(p,s,now)
    local q=s.patrol
    if not q then return false end
    if s.path and s.path.tight and s.path.tight[s.pathIndex or 1] then return false end
    local pos=p:GetPos(); local prev=s.patrolSampleGoal==q and now-(s.patrolSampleAt or 0)<0.6 and s.patrolSample or nil
    s.patrolSampleGoal=q; s.patrolSample=pos; s.patrolSampleAt=now
    return sweptArrival(p,q,prev,waypointRadius:GetFloat(),false,not heatCombat(p,s,now))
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
        if not q then break end
        local strict=path.tight and path.tight[index]
        local radius=pointRadius(path,index)
        local elevated=not strict and q.z-pos.z>p:GetStepSize()+3 and not heatCombat(p,s,now)
        local allowProp=elevated and index==#path and q==s.patrol and s.goal==s.patrol
        local onward
        if elevated and index<#path and (q-pos):Length2D()<=radius and sweptArrival(p,q,previous,radius,false,true) then
            -- A route may have both a NAV portal and a center on the same table.
            -- Skip these points only when a clear onward segment stays at our level.
            for j=index+1,math.min(index+3,#path) do
                local nextPoint=path[j]
                if path.tight and path.tight[j] then break end
                local clear,crouch=navShortcut(p,nextPoint)
                if clear then
                    onward=j
                    if crouch then s.duckUntil=math.max(s.duckUntil or 0,now+1.4) end
                    break
                end
                if nextPoint.z-pos.z<=p:GetStepSize()+3 or not sweptArrival(p,nextPoint,previous,pointRadius(path,j),false,true) then break end
            end
        end
        if onward then index=onward
        elseif sweptArrival(p,q,previous,radius,strict,allowProp) then index=index+1
        else break end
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
