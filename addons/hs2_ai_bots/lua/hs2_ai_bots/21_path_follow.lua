-- V15: player-bot equivalent of goal tolerance and lookahead. No engine NextBot required.
local waypointRadius=CreateConVar("hs2_ai_waypoint_radius","72",FCVAR_ARCHIVE,"Navigation arrival radius only",64,128)

function normalWaypointRadius()
    return math.Clamp(waypointRadius:GetFloat(),64,128)
end

function inWaypointCircle(pos,q,radius)
    local x,y=q.x-pos.x,q.y-pos.y
    return x*x+y*y<=radius*radius
end
roamSprintEnabled=CreateConVar("hs2_ai_survivor_roam_sprint","1",FCVAR_ARCHIVE,"Short reserve-aware survivor roaming runs",0,1)
-- Project an approximate NAV height only onto a walkable surface near both samples.
local function waypointFloor(p,from,q,step)
    if math.abs(q.z-from.z)>36 or not p:OnGround() then return end
    local flat=Vector(q.x,q.y,from.z)
    local height=Vector(0,0,step+4)
    local floor=util.TraceLine({start=flat+height,endpos=flat-height,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p)})
    if floor.Hit and not floor.StartSolid and floor.HitNormal.z>=0.7
        and math.abs(floor.HitPos.z-from.z)<=step and math.abs(floor.HitPos.z-q.z)<=32 then return floor.HitPos end
end

function navReached(p,q,radius)
    if not q then return false end
    local pos=p:GetPos()
    if not inWaypointCircle(pos,q,radius or normalWaypointRadius()) then return false end
    local step=p:GetStepSize()
    return math.abs(q.z-pos.z)<=math.Clamp(step+3,12,24) or waypointFloor(p,pos,q,step)~=nil
end
-- Request the next decision before braking at the end of the current segment.
function approachingWaypoint(p,q,radius)
    local delta=q-p:GetPos()
    if math.abs(delta.z)>p:GetStepSize()+3 then return false end
    delta.z=0
    local distance=delta:Length2D()
    if distance>200 then return false end
    local velocity=p:GetVelocity()
    local speed=velocity:Length2D()
    return speed>=80 and distance<=(radius or 28)+math.min(100,speed*0.22) and velocity:Dot(delta)>speed*distance*0.5
end
-- Lookahead is deliberately limited to flat/step-height segments, and never ignores a solid door.
function navShortcut(p,q)
    local pos=p:GetPos()
    if math.abs(q.z-pos.z)>p:GetStepSize()+3 or (q-pos):Length2D()>180 then return false end
    if clearWay(p,q) then return true,false end
    if canDuck(p) and clearWay(p,q,nil,true) then return true,true end
    return false
end
-- A long next segment is not inherently blocked merely because the
-- short NAV shortcut has a range limit. Check its first real movement leg.
function waypointContinuation(p,q)
    if not q then return false,false end
    local pos=p:GetPos(); local delta=q-pos; delta.z=0
    local len=delta:Length2D()
    if len<=180 then return navShortcut(p,q) end
    if math.abs(q.z-pos.z)>p:GetStepSize()+3 then return false,false end
    local lead=groundPoint(p,pos+delta:GetNormalized()*100)
    if not lead or math.abs(lead.z-pos.z)>p:GetStepSize()+3 then return false,false end
    local ok,duck=navShortcut(p,lead)
    if ok and fullHullRoom(p,lead,duck) then return true,duck end
    return false,false
end
local waypointProps={
    prop_physics=true, prop_physics_multiplayer=true, prop_physics_override=true,
    prop_dynamic=true, prop_dynamic_override=true, func_physbox=true, func_physbox_multiplayer=true,
}

function waypointBodyRadius(p)
    local mn,mx=hullFor(p,p:Crouching())
    return math.Clamp(math.max(math.abs(mn.x),math.abs(mx.x),math.abs(mn.y),math.abs(mx.y))+6,16,36)
end
-- The personal registration circle is now a cylinder spanning the actual
-- movement hull, including a small tolerance at the feet and head. This
-- is not a new physics hull and must not be used for door alignment.
function waypointBodyHeight(p)
    local mn,mx=hullFor(p,p:Crouching())
    return mn.z-math.Clamp(p:GetStepSize()+2,8,24),mx.z+4
end
function waypointBodyContains(p,from,q,radius)
    local bottom,top=waypointBodyHeight(p)
    local dz=q.z-from.z
    return dz>=bottom and dz<=top
        and inWaypointCircle(from,q,radius or normalWaypointRadius())
end

-- Full-height credit is intentionally limited to a point on our own NAV
-- surface or a verified nearby prop. A different BSP floor is not a prop.
-- Keep these traces out of the ordinary long-range arrival checks.
local function probeBodyVolume(p,from,q)
    local a=standingNavArea(from)
    local same=false
    if navValid(a) then
        local near=a:GetClosestPointOnArea(q)
        same=(near-q):Length2D()<=8 and math.abs(near.z-q.z)<=p:GetStepSize()+3
            and math.abs(near.z-from.z)<=p:GetStepSize()+3
    end
    local f=filter(p)
    local mn,mx=hullFor(p,p:Crouching())
    local sampleZ=math.Clamp(q.z+2,from.z+mn.z+3,from.z+mx.z-2)
    local start=Vector(from.x,from.y,sampleZ)
    local dest=Vector(q.x,q.y,sampleZ)
    local function ray(a,b)
        return util.TraceLine({start=a,endpos=b,mask=MASK_PLAYERSOLID,
            collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    end
    -- Check the height inside our own body, so a floor/ceiling between
    -- the feet and the sample cannot be treated as an arrival.
    local body=ray(from+Vector(0,0,math.max(mn.z+3,3)),start)
    if blocked(body) then return false end
    local tr=ray(start,dest)
    if isDoor(tr.Entity) then return false end
    if not blocked(tr) and same then return true end
    -- A low table or chair can obscure the sample at waypoint height.
    -- Verify the endpoint's own prop at two body heights.
    if same and math.abs(q.z-from.z)<=p:GetStepSize()+3 then
        local low=math.min(mx.z-2,math.max(6,mn.z+6))
        local high=math.min(mx.z-2,math.max(low+2,mx.z*0.65))
        for _,h in ipairs({low,high}) do
            local a=Vector(from.x,from.y,from.z+h)
            local b=Vector(q.x,q.y,from.z+h)
            local r=ray(a,b)
            if isDoor(r.Entity) then return false end
            if r.Hit and not r.StartSolid and not r.AllSolid and IsValid(r.Entity)
                and waypointProps[r.Entity:GetClass()] then
                local at=util.TraceHull({start=b,endpos=b,mins=Vector(-2,-2,-2),maxs=Vector(2,2,2),
                    mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
                if blocked(at) and at.Entity==r.Entity then return true end
            end
        end
    end

    local ent=tr.Entity
    local prop=IsValid(ent) and waypointProps[ent:GetClass()]
    if blocked(tr) then
        local at=util.TraceHull({start=dest,endpos=dest,mins=Vector(-2,-2,-2),maxs=Vector(2,2,2),
            mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        -- Only credit the actual prop containing the endpoint, not an
        -- unrelated obstacle between the bot and the waypoint.
        if prop and blocked(at) and at.Entity==ent then
            if same or math.abs(q.z-from.z)<=p:GetStepSize()+3 then return true end
            if q.z>from.z+p:GetStepSize() then
                local upper=ray(q+Vector(0,0,10),q-Vector(0,0,10))
                return upper.Hit and not upper.StartSolid and upper.Entity==ent and upper.HitNormal.z>=0.65
            end
        end
        -- Static BSP/prop geometry is more ambiguous. Require the same
        -- walkable surface and an endpoint within six units of the hit.
        if same and tr.HitWorld and not tr.StartSolid and not tr.AllSolid
            and (tr.HitPos-dest):Length2D()<=6 then return true end
        return false
    end

    -- A clear sample at tabletop height may be above a different NAV
    -- surface. Confirm actual prop support, not a ceiling or other storey.
    if q.z>from.z+p:GetStepSize() then
        local upper=ray(q+Vector(0,0,10),q-Vector(0,0,10))
        return upper.Hit and not upper.StartSolid and upper.HitNormal.z>=0.65
            and IsValid(upper.Entity) and waypointProps[upper.Entity:GetClass()]==true
    end
    return false
end

function waypointBodyArrived(p,s,q,radius,now)
    local pos=p:GetPos()
    if not q or not p:OnGround() or not waypointBodyContains(p,pos,q,radius) then return false end
    local duck=p:Crouching()
    local bottom,top=waypointBodyHeight(p)
    -- Cache by actual point, not globally for the bot: the old single
    -- throttle made a second point look rejected after checking the first.
    local cache=s.bodyArrivalCache
    if not cache or not cache.entries or now>=cache.untilTime then
        cache={entries={},untilTime=now+0.12,count=0}; s.bodyArrivalCache=cache
    end
    local entry=cache.entries[q]
    if entry and entry.duck==duck and entry.bottom==bottom and entry.top==top
        and pos:DistToSqr(entry.pos)<=4^2 then return entry.ok end
    -- nil is pending, not a confirmed geometric rejection.
    if cache.count>=3 then return nil end
    cache.count=cache.count+1
    local ok=probeBodyVolume(p,pos,q)==true
    cache.entries[q]={pos=pos,duck=duck,bottom=bottom,top=top,ok=ok}
    return ok
end

local function wallEdgeArrival(p,from,q,ray,radius)
    if not p:OnGround() or ray.StartSolid or ray.AllSolid or isDoor(ray.Entity) or not ray.HitWorld then return false end
    if not inWaypointCircle(from,q,radius) then return false end
    local a,b=standingNavArea(from),standingNavArea(q)
    if not navValid(a) or not navValid(b) or a:GetID()~=b:GetID() then return false end
    if math.abs(a:GetClosestPointOnArea(q).z-q.z)>p:GetStepSize()+3 then return false end
    local endpos=Vector(q.x,q.y,ray.HitPos.z)
    -- Accept only a wall at the very end of a sample on the same NAV area,
    -- never a point separated by an entire obstacle or different floor.
    return (ray.HitPos-endpos):Length2D()<=6
end
-- A NAV point may be inside the side of a cabinet/arcade machine rather
-- than on top of it. Check contact against the same obstacle at body height.
-- This is arrival tolerance, not permission to move through a solid.
local function contactArrival(p,from,q,radius,ray,height)
    if not p:OnGround() or from:DistToSqr(p:GetPos())>4^2 then return false end
    if not ray.Hit or isDoor(ray.Entity) or math.abs(q.z-from.z)>math.Clamp(p:GetStepSize()+3,12,24) then return false end
    if not inWaypointCircle(from,q,radius) then return false end
    local f=filter(p)
    local a,b=standingNavArea(from),standingNavArea(q)
    local same=navValid(a) and navValid(b) and a:GetID()==b:GetID()
    local ent=ray.Entity
    local prop=IsValid(ent) and waypointProps[ent:GetClass()]
    -- Brush/static geometry is ambiguous: allow only a very near endpoint
    -- on the very same NAV area, never a point on another side of a wall.
    if not prop and not (ray.HitWorld and same and not ray.StartSolid and not ray.AllSolid and (ray.HitPos-(q+height)):Length2D()<=6) then return false end
    local at=q+height
    local hit=util.TraceHull({start=at,endpos=at,mins=Vector(-2,-2,-2),maxs=Vector(2,2,2),
        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    if not blocked(hit) or isDoor(hit.Entity) then return false end
    if prop then
        if hit.Entity~=ent then return false end
    elseif not hit.HitWorld then return false end
    -- The circle, not the bot hull radius, defines ordinary arrival. A ray
    -- that first hits the endpoint's own prop is enough; another obstacle is not.
    if ray.StartSolid or ray.AllSolid then return false end
    -- A final patrol may only credit contact within its own NAV surface;
    -- intermediate nodes additionally require a physically clear next leg.
    return true,same
end
local function arrivalAt(p,from,q,radius,strict,allowProp)
    if not inWaypointCircle(from,q,radius) then return false end
    local dz=q.z-from.z
    local step=p:GetStepSize()
    local tolerance=math.Clamp(step+3,12,24)

    if math.abs(dz)>tolerance then
        local floor=waypointFloor(p,from,q,step)
        if floor then q=floor; dz=q.z-from.z end
    end
    if strict then
        if math.abs(dz)>tolerance then return false end
        if math.abs(dz)<=step and inWaypointCircle(from,q,2) and p:OnGround() then return true end
        return not blocked(passage(p,from,q,false)) or (canDuck(p) and not blocked(passage(p,from,q,true)))
    end

    -- On stairs a same-circle point can be below the bot's trailing hull.
    -- Require continuous walkable steps, not an arbitrary lower storey.
    if from:DistToSqr(p:GetPos())<=4^2 and dz< -5 and p:OnGround()
        and stepWay(p,q,p:Crouching()) then return true end
    local _,maxs=hullFor(p,p:Crouching())
    local sample={mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p)}
    local support
    -- Only final exploration targets can credit the near side of a tabletop.
    if allowProp and p:OnGround() and dz>=-step and dz<=maxs.z+math.min(step,8) then
        local top=util.TraceLine({start=q+Vector(0,0,12),endpos=q-Vector(0,0,12),
            mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=sample.filter})
        if top.Hit and not top.StartSolid and top.HitNormal.z>=0.7 and IsValid(top.Entity)
            and waypointProps[top.Entity:GetClass()] then support=top.Entity end
    end
    if math.abs(dz)<=tolerance then
        if math.abs(dz)<=step and inWaypointCircle(from,q,2) and p:OnGround() then return true end
        -- Only verify the line to the point. The player's hull need not fit at the exact center.
        local height=Vector(0,0,math.min(24,maxs.z*0.5))
        sample.start=from+height; sample.endpos=q+height
    elseif allowProp and p:OnGround() and dz>0 and dz<=maxs.z+math.min(p:GetStepSize(),8) then
        sample.start=q+Vector(0,0,8); sample.endpos=q-Vector(0,0,10)
        -- Give thin rails a footprint. The exact NAV point can sit a few units off the top.
        sample.mins=Vector(-6,-6,0); sample.maxs=Vector(6,6,2)
        local surface=util.TraceHull(sample)
        if not surface.Hit or surface.StartSolid or surface.HitNormal.z<0.7 then return false end
        local ent=surface.Entity
        local prop=surface.HitWorld and (surface.HitBox or 0)>0
            or (IsValid(ent) and waypointProps[ent:GetClass()])
        if not prop then
            -- A thin brush rail can be part of the BSP. Both sides need floor at our height.
            if not surface.HitWorld then return false end
            local dir=q-from; dir.z=0
            if dir:Length2D()<8 then return false end
            local offset=dir:GetNormalized()*22
            for _,side in ipairs({q-offset,q+offset}) do
                local floor=util.TraceLine({start=side+Vector(0,0,10),endpos=Vector(side.x,side.y,from.z-10),
                    mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=sample.filter})
                if not floor.Hit or floor.StartSolid or floor.HitNormal.z<0.7 or math.abs(floor.HitPos.z-from.z)>10 then return false end
            end
        end
        -- A wall or a closed door still blocks an elevated point.
        sample.endpos=surface.HitPos+Vector(0,0,4)
        sample.start=Vector(from.x,from.y,sample.endpos.z)
    else
        return false
    end
    local ray=util.TraceLine(sample)
    if not blocked(ray) then return true end
    if math.abs(dz)<=tolerance and wallEdgeArrival(p,from,q,ray,radius) then return true end
    if allowProp and math.abs(dz)<=tolerance then
        local contact,same=contactArrival(p,from,q,radius,ray,Vector(0,0,math.min(24,maxs.z*0.5)))
        if contact and (same or (IsValid(ray.Entity) and waypointProps[ray.Entity:GetClass()])) then return true end
    end
    -- A table can obscure its own centre. Accept only the same verified prop,
    -- never a different prop, world wall or door, and never during combat.
    if support and ray.Entity==support and not ray.StartSolid and not ray.AllSolid then
        local height=Vector(0,0,math.min(28,maxs.z*0.5))
        local near=support:NearestPoint(from+height)
        local gap=near-from; gap.z=0
        if gap:Length2D()<=math.min(radius,48) then
            local side=util.TraceLine({start=from+height,endpos=near,mask=MASK_PLAYERSOLID,
                collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=sample.filter})
            return not side.StartSolid and not side.AllSolid and (not side.Hit or side.Entity==support)
        end
    end
    return false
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
-- A full hull can touch a prop even when the centre ray misses it.
-- Credit only a real same-height embedded endpoint, never a door or player.
local function embeddedContact(p,q,radius)
    local pos=p:GetPos()
    if not p:OnGround() or not inWaypointCircle(pos,q,radius)
        or math.abs(q.z-pos.z)>p:GetStepSize()+3 then return false,false end
    local mn,mx=hullFor(p,p:Crouching())
    local lift=Vector(0,0,2); local f=filter(p)
    local function trace(a,b)
        return util.TraceHull({start=a+lift,endpos=b+lift,mins=mn,maxs=mx,mask=MASK_PLAYERSOLID,
            collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    end
    local at=trace(q,q)
    if not blocked(at) or isDoor(at.Entity) then return false,false end
    local tr=trace(pos,q)
    if not tr.Hit or tr.StartSolid or tr.AllSolid or isDoor(tr.Entity)
        or tr.HitNormal.z>0.6 or (tr.HitPos-(pos+lift)):Length2D()>12 then return false,false end
    local ent=tr.Entity
    local prop=IsValid(ent) and waypointProps[ent:GetClass()]
    local a,b=standingNavArea(pos),standingNavArea(q)
    local same=navValid(a) and navValid(b) and a:GetID()==b:GetID()
    if not ((prop and at.Entity==ent) or (same and tr.HitWorld and at.HitWorld)) then return false,false end
    return true,same
end
function patrolArrived(p,s,now)
    local q=s.patrol
    if not q then return false end
    if s.path and ((s.path.tight and s.path.tight[s.pathIndex or 1]) or (s.path.mustLand and s.path.mustLand[s.pathIndex or 1])) then return false end
    local pos=p:GetPos(); local prev=s.patrolSampleGoal==q and now-(s.patrolSampleAt or 0)<0.6 and s.patrolSample or nil
    s.patrolSampleGoal=q; s.patrolSample=pos; s.patrolSampleAt=now
    local exploring=not heatCombat(p,s,now)
    if sweptArrival(p,q,prev,normalWaypointRadius(),false,exploring) then return true end
    if exploring and waypointBodyArrived(p,s,q,normalWaypointRadius(),now) then
        s.waypointDetail="body volume -> patrol"; s.waypointDetailUntil=now+2
        return true
    end
    if exploring and inWaypointCircle(pos,q,normalWaypointRadius()) and now>=(s.patrolContactAt or 0) then
        s.patrolContactAt=now+0.20
        local contact,same=embeddedContact(p,q,normalWaypointRadius())
        if contact and same then
            s.waypointDetail="hull contact -> patrol"; s.waypointDetailUntil=now+2
            return true
        end
    end
    return false
end
-- V20: doorway alignment points must really be reached, otherwise the next
-- segment starts 44 units off-axis and clips the jamb.
function pointRadius(path,i)
    if path and path.tight and path.tight[i] then return alignRadius:GetFloat() end
    return normalWaypointRadius()
end
-- Small registration volumes still require the same floor and real
-- outgoing hull clearance. Do not confuse arrival with physics collision.
function portalInVolume(p,q,radius)
    local pos=p:GetPos()
    return q and p:OnGround() and waypointBodyContains(p,pos,q,radius)
        and math.abs(q.z-pos.z)<=math.Clamp(p:GetStepSize()+3,12,24)
end
local function portalRearClear(p,pair,duck)
    return (p:GetPos()-pair.mid):Dot(pair.dir)>=portalHullHalf(p,pair.dir,duck)+3
end
local function portalExitPoint(p,pair,q,duck)
    if not q then return nil end
    local depth=portalHullHalf(p,pair.dir,duck)+4
    local progress=(q-pair.mid):Dot(pair.dir)
    if progress>=depth then return q end
    -- A short NAV rectangle can clamp the post anchor inside the frame.
    local point=groundPoint(p,q+pair.dir*(depth+6-progress))
    if not point or math.abs(point.z-q.z)>p:GetStepSize()+3
        or (point-pair.mid):Dot(pair.dir)<depth or not fullHullRoom(p,point,duck) then return nil end
    return point
end
local function portalFailed(s,plan,now)
    local f=s.portalFailure
    if not f or f.pair~=plan.pair or now>=f.untilTime then f={pair=plan.pair,count=0,lanes={}} end
    f.count=f.count+1; f.untilTime=now+5
    f.lanes[#f.lanes+1]={q=plan.entry or plan.goal,duck=plan.duck}
    s.portalFailure=f
    s.portalSteer=nil; s.steer=nil; s.stop=true; s.nextThink=0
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
    local pair=path.portalPairs and path.portalPairs[i]
    if pair and (p:GetPos()-pair.mid):Dot(pair.dir)>=0 then return false end
    local q=path[i-1]
    if portalInVolume(p,q,alignRadius:GetFloat()) then return false end
    local ok,duck=navShortcut(p,q)
    if not ok then return false end
    if s.alignRetryPath==path and s.alignRetryIndex==i then return false end
    s.alignRetryPath=path; s.alignRetryIndex=i
    s.alignRetryAt=now+1.5; s.pathIndex=i-1; s.way=q; s.steer=nil; s.detour=nil; s.detourUntil=0
    s.duck=duck or false; s.stop=false; s.blockedSince=nil; s.lastUnstuck="door realign"
    if duck then s.duckUntil=now+1.4 end
    return true
end
-- Pick a committed, collision-checked line through a nearby portal. This
-- also covers open frames made of world brushes, where there is no door entity.
-- Advance a committed portal in the input loop, without rebuilding it.
-- Cheap geometric tests every command; traces only at the actual transition.
function fastPortalAdvance(p,s,now)
    local path,i=s.path,s.pathIndex
    local plan=s.portalSteer
    if not plan or not path or not path.portalPairs or not i or path.portalPairs[i]~=plan.pair
        or s.doorPlan or s.unstuck or s.hop or s.drop then return false end
    local pos=p:GetPos(); local pair=plan.pair
    local function abandon()
        portalFailed(s,plan,now)
        return false
    end
    local distance=(pos-plan.goal):Length2D()
    if not plan.progressAt or distance<(plan.bestDistance or math.huge)-5 then
        plan.bestDistance=distance; plan.progressAt=now
        plan.untilTime=math.min(plan.hardUntil or now+4,math.max(plan.untilTime,now+1.5))
    end
    if now>=plan.untilTime or now-(plan.progressAt or now)>1.4 then return abandon() end
    if not p:OnGround() or math.abs(pos.z-plan.goal.z)>p:GetStepSize()+3 then return false end
    local radius=pointRadius(path,i)
    if not plan.cross then
        if portalInVolume(p,plan.goal,radius) and now>=(plan.switchAt or 0) then
            plan.switchAt=now+0.10
            if doorSegment(p,pos,plan.exit,plan.duck) then
                plan.cross=true; plan.goal=plan.exit; plan.checkAt=now+0.25
                plan.bestDistance=nil; plan.progressAt=nil
                if path.tight[i]=="pre" and path.portalPairs[i+1]==pair then i=i+1; s.pathIndex=i end
                s.steer=plan.exit; s.way=path[i]; s.stop=false
                s.duck=plan.duck; s.duckUntil=plan.duck and now+0.5 or 0
                s.waypointDetail="small cylinder -> cross"; s.waypointDetailUntil=now+1
            elseif distance<=5 then return abandon() end
        end
        return false
    end
    -- Do not finish until the rear of the actual hull clears the doorway.
    if not portalRearClear(p,pair,p:Crouching()) then return false end
    local passed=(pos-plan.exit):Dot(pair.dir)>=0 and math.abs((pos-plan.exit):Dot(pair.side))<=radius
    if not portalInVolume(p,plan.exit,radius) and not passed then return false end
    local j=i
    if path.tight[j]=="pre" and path.portalPairs[j+1]==pair then j=j+1 end
    local nextQ=path[j+1]
    s.pathIndex=j+1; s.way=nextQ; s.steer=nil; s.portalSteer=nil; s.portalFailure=nil
    s.detour=nil; s.detourUntil=0; s.nextThink=0
    s.waypointDetail="portal crossed"; s.waypointDetailUntil=now+2
    -- Keep walking immediately if the next segment is physically clear.
    -- Otherwise give the budgeted brain the next decision, not blind input.
    local clear,duck
    if nextQ and not (path.mustLand and path.mustLand[j+1])
        and (p:Team()~=TEAM_HS_SURVIVOR or not s.lastSeen or (s.seenUntil or 0)<=now
            or escapeSegmentSafe(pos,nextQ,s.lastSeen)) then clear,duck=waypointContinuation(p,nextQ) end
    s.stop=not clear
    if clear then s.duck=duck; s.duckUntil=duck and now+0.5 or 0; s.sprint=not duck and (s.pursuitRun or pursuitPressure(p,s,now)) end
    return true
end

function steerPortal(p,s,now)
    local path,i=s.path,s.pathIndex
    local pair=path and path.portalPairs and path.portalPairs[i or 1]
    if not pair or s.doorPlan then return false end
    local pos=p:GetPos()
    if (pos-pair.mid):Length2D()>150 or math.abs(pos.z-pair.mid.z)>p:GetStepSize()+8 then return false end
    local plan=s.portalSteer
    if plan and plan.pair~=pair then s.portalSteer=nil; plan=nil end
    if not plan then
        if now<(s.portalProbeAt or 0) then return false end
        s.portalProbeAt=now+0.35
        local failure=s.portalFailure
        if failure and (failure.pair~=pair or now>=failure.untilTime) then failure=nil; s.portalFailure=nil end
        local function failedLane(a,duck)
            if not failure then return false end
            for _,v in ipairs(failure.lanes) do
                if v.duck==duck and (a-v.q):Length2D()<8 then return true end
            end
            return false
        end
        local function makePlan(a,b,duck)
            b=portalExitPoint(p,pair,b,duck)
            if not a or not b or failedLane(a,duck) then return nil end
            local progress=(pos-pair.mid):Dot(pair.dir)
            local close=portalInVolume(p,a,pointRadius(path,i))
            local past=progress>=-portalHullHalf(p,pair.dir,duck)
            -- From the small volume, a clear exit matters more than
            -- touching the nominal pre anchor hidden in the corner.
            if (close or past or path.tight[i]=="post") and doorSegment(p,pos,b,duck) then
                return {pair=pair,entry=a,goal=b,exit=b,duck=duck,cross=true,untilTime=now+2.4,hardUntil=now+5.5}
            end
            if progress>=0 or not doorSegment(p,a,b,duck) or not doorSegment(p,pos,a,duck) then return nil end
            return {pair=pair,entry=a,goal=a,exit=b,duck=duck,cross=false,untilTime=now+2.4,hardUntil=now+5.5}
        end
        if pair.pre and pair.post then
            for _,duck in ipairs({false,true}) do
                if not duck or canDuck(p) then plan=makePlan(pair.pre,pair.post,duck) end
                if plan then break end
            end
        end
        -- Test the real standing and duck hulls, not the model or melee hitbox.
        -- On a closed door these checks fail and normal +use handling takes over.
        for _,duck in ipairs({false,true}) do
            if plan then break end
            if not duck or canDuck(p) then
                local depth=math.Clamp(portalHullHalf(p,pair.dir,duck)+18,30,68)
                local sideRoom=math.Clamp(pair.width*0.5-portalHullHalf(p,pair.side,duck)-3,0,20)
                for _,off in ipairs({0,sideRoom,-sideRoom}) do
                    local mid=pair.mid+pair.side*off
                    local a=groundPoint(p,mid-pair.dir*depth)
                    local b=groundPoint(p,mid+pair.dir*depth)
                    if a and b then plan=makePlan(a,b,duck) end
                    if plan then break end
                end
            end
            if plan then break end
        end
        if not plan then
            -- Recheck the directed edge when a close portal cannot be
            -- aligned. A confirmed blocked edge is not a jump target.
            if pair.from and pair.to and (pos-pair.mid):Length2D()<100 then
                local mode=hullEdgeProbe(newHullSearch(p,now),pair.from,pair.to)
                local tr=doorHullTrace(p,pos,path[i],p:Crouching())
                local across=pair.pre and pair.post and doorHullTrace(p,pair.pre,pair.post,p:Crouching())
                -- A physical door in the lane must get its own controller
                -- before a portal failure can blacklist the edge.
                if across and isDoor(across.Entity) and not (s.badDoors and (s.badDoors[across.Entity] or 0)>now)
                    and (doorSegmentMode(p,pos,pair.pre) or usePoint(p,across.Entity,nil,0)) then
                    beginDoor(p,s,across.Entity,pair.dir,across.HitPos,now,pair)
                    updateDoor(p,s,now); return true
                end
                if not isDoor(tr.Entity) and not (across and isDoor(across.Entity)) and (mode=="blocked" or failure and failure.count>=2) then
                    local id=pair.from:GetID()..":"..pair.to:GetID()
                    s.badEdges=s.badEdges or {}; s.badEdges[id]=now+4
                    failRoute(p,s,now); s.portalFailure=nil; s.stop=true; s.nextThink=0
                    s.waypointDetail="hull: portal blocked"; s.waypointDetailUntil=now+2
                    return true
                end
            end
            return false
        end
        s.portalSteer=plan
        if plan.cross and path.tight[i]=="pre" and path.portalPairs[i+1]==pair then
            i=i+1; s.pathIndex=i; s.way=path[i]
        end
    end
    if fastPortalAdvance(p,s,now) then return true end
    if s.portalSteer~=plan then return false end
    if now>=(plan.checkAt or 0) then
        plan.checkAt=now+0.25
        if not doorSegment(p,pos,plan.goal,plan.duck) then portalFailed(s,plan,now); return false end
    end
    s.steer=plan.goal; s.stop=false; s.sprint=plan.cross and not plan.duck and (s.pursuitRun or pursuitPressure(p,s,now)); s.duck=plan.duck
    s.duckUntil=plan.duck and now+0.5 or 0
    s.detour=nil; s.detourUntil=0; s.moveIntent=now+0.8
    s.waypointDetail=plan.duck and "portal duck" or "portal center"; s.waypointDetailUntil=now+0.6
    return true
end

local smoothEnabled=CreateConVar("hs2_ai_path_smooth","1",FCVAR_ARCHIVE,"Verified flat NAV path lookahead",0,1)
-- A shortcut must never erase a portal, staircase, landing, jump/drop,
-- crouch/walk instruction, or an unclassified path node.
function smoothProtected(p,path,i)
    if not path[i] or (path.tight and path.tight[i]) or (path.mustLand and path.mustLand[i])
        or (path.stairs and path.stairs[i]) then return true end
    local a=path.areas and path.areas[i]
    if not navValid(a) or stairArea(a) then return true end
    local flags=bit.bor(NAV_MESH_CROUCH or 1,NAV_MESH_JUMP or 2,NAV_MESH_WALK or 64,NAV_MESH_STOP or 16)
    return bit.band(a:GetAttributes(),flags)~=0
end
local function flatSmoothSweep(p,q,duck)
    local pos=p:GetPos(); local delta=q-pos
    local len=delta:Length2D()
    if len<12 or len>300 or math.abs(delta.z)>8 then return false end
    local mn,mx=hullFor(p,duck); local f=filter(p)
    local lift=Vector(0,0,2)
    local tr=util.TraceHull({start=pos+lift,endpos=q+lift,mins=mn,maxs=mx,
        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    if blocked(tr) then return false end
    -- No diagonal across an open stairwell, ledge or missing floor.
    local count=math.ceil(len/24)
    for k=1,count do
        local at=pos+delta*(k/count)
        local floor=util.TraceLine({start=at+Vector(0,0,8),endpos=at-Vector(0,0,12),
            mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        if not floor.Hit or floor.StartSolid or floor.AllSolid or floor.HitNormal.z<0.7
            or isDoor(floor.Entity) or math.abs(floor.HitPos.z-at.z)>6 then return false end
        local area=standingNavArea(floor.HitPos)
        if not navValid(area) or stairArea(area) or navAttr(area,NAV_MESH_CROUCH or 1)
            or navAttr(area,NAV_MESH_WALK or 64) or navAttr(area,NAV_MESH_JUMP or 2)
            or navAttr(area,NAV_MESH_STOP or 16) then return false end
    end
    return true
end
local function smoothForward(p,s,path,index,now)
    if not smoothEnabled:GetBool() or not p:OnGround() or s.doorPlan or s.unstuck
        or s.hop or s.drop or s.juke or smoothProtected(p,path,index)
        or stairArea(s.currentArea) or now<(s.smoothAt or 0) then return index,false end
    s.smoothAt=now+0.35
    local pos=p:GetPos(); local first=path[index]-pos; first.z=0
    if first:Length2D()>150 then return index,false end
    local last=index
    for j=index+1,math.min(index+3,#path) do
        if smoothProtected(p,path,j) or math.abs(path[j].z-path[j-1].z)>8
            or math.abs(path[j].z-pos.z)>8 or (path[j]-pos):Length2D()>300 then break end
        local d=path[j]-pos; d.z=0
        if first:Length2D()>12 and first:Dot(d)<0 then break end
        last=j
    end
    -- Farthest usable forward node, at most three bounded sweeps.
    for j=last,index+1,-1 do
        local q=path[j]
        if (p:Team()~=TEAM_HS_SURVIVOR or not s.lastSeen or (s.seenUntil or 0)<=now
            or escapeSegmentSafe(pos,q,s.lastSeen)) and flatSmoothSweep(p,q,false) then
            s.waypointDetail="smooth +"..(j-index); s.waypointDetailUntil=now+1.5
            return j,false
        end
    end
    return index,false
end
function followPath(p,s,now)
    local path=s.path
    if not path then return nil end
    local index=s.pathIndex or 1
    local pos=p:GetPos()
    local committed=s.portalSteer
    if committed and path.portalPairs and path.portalPairs[index]==committed.pair and now<committed.untilTime then
        -- decide() clears way/steer before following the path. Restore them,
        -- otherwise its caller sees nil and falls back to another local goal.
        s.way=path[index]; s.steer=committed.goal
        return s.way
    end
    local patch=s.localPathPatch
    if patch and patch.path==path and patch.index==index and now<patch.untilTime then
        s.way=path[index]; s.steer=patch.point
        return s.way
    end
    local previous=s.followSamplePath==path and now-(s.followSampleAt or 0)<0.6 and s.followSample or nil
    s.followSamplePath=path; s.followSample=pos; s.followSampleAt=now
    local duck=false
    local function safeNext(q)
        if p:Team()==TEAM_HS_SURVIVOR and s.lastSeen and (s.seenUntil or 0)>now and not escapeSegmentSafe(pos,q,s.lastSeen) then return false end
        return navShortcut(p,q)
    end
    for _=1,3 do
        local q=path[index]
        if not q then break end
        local strict=path.tight and path.tight[index]
        if path.mustLand and path.mustLand[index] then
            -- Do not credit a raised replacement using body-volume arrival.
            if p:OnGround() and math.abs(pos.z-q.z)<=8 and inWaypointCircle(pos,q,waypointBodyRadius(p)) then
                index=index+1
            end
            break
        end
        local radius=pointRadius(path,index)
        local stair=path.stairs and path.stairs[index]
        local propGoal=not strict and index==#path and q==s.patrol and s.goal==s.patrol and not heatCombat(p,s,now)
        local pair=path.portalPairs and path.portalPairs[index]
        local arrived=false
        if strict and pair then
            -- The portal controller owns pre -> post. No generic pre
            -- arrival may send the bot toward a raw corner anchor.
            arrived=strict=="post" and portalRearClear(p,pair,p:Crouching()) and portalInVolume(p,q,radius)
        elseif stair then
            -- A stair anchor is reached on its own surface, not by the
            -- large ordinary cylinder touching a different tread/storey.
            local gap=(q-pos):Length2D()
            local nearFloor=math.abs(q.z-pos.z)<=p:GetStepSize()+3
            if p:OnGround() and nearFloor then
                if gap<=12 then arrived=true
                elseif gap<=radius and path[index+1] and not (path.tight and path.tight[index+1])
                    and not (path.mustLand and path.mustLand[index+1]) and (path.stairs and path.stairs[index+1]) then
                    local a,b=q-pos,path[index+1]-pos; a.z=0; b.z=0
                    if a:Dot(b)>0.8*a:Length2D()*b:Length2D()
                        and (p:Team()~=TEAM_HS_SURVIVOR or not s.lastSeen or (s.seenUntil or 0)<=now or escapeSegmentSafe(pos,path[index+1],s.lastSeen))
                        and stairWalkTarget(p,path[index+1],p:Crouching(),nil,true) then arrived=true end
                end
            end
        else
            arrived=sweptArrival(p,q,previous,radius,strict,propGoal)
        end
        if not arrived and not strict and not stair and s.sprint and pursuitPressure(p,s,now) and p:OnGround()
            and path[index+1] and not (path.tight and path.tight[index+1]) and not (path.mustLand and path.mustLand[index+1])
            and math.abs(q.z-pos.z)<=p:GetStepSize()+3 and math.abs(path[index+1].z-pos.z)<=p:GetStepSize()+3
            and now>=(s.runAdvanceAt or 0) then
            local v=p:GetVelocity(); v.z=0
            local delta=q-pos; delta.z=0
            local nextDelta=path[index+1]-pos; nextDelta.z=0
            local reach=math.Clamp(v:Length2D()*0.13+radius,radius,78)
            if delta:Length2D()<=reach and v:Length2D()>75 and delta:Dot(v)>=-8*v:Length2D()
                and nextDelta:Dot(v)>0 then
                s.runAdvanceAt=now+0.10
                local clear,crouch=safeNext(path[index+1])
                if clear and not crouch then arrived=true; duck=false end
            end
        end
        if strict=="post" and pair and not portalRearClear(p,pair,p:Crouching()) then arrived=false end
        -- A NAV area is a region, not a dot. When the feet have already
        -- entered this node's real area and circle, accept an ordinary
        -- intermediate point if the next leg is reachable. This does not
        -- credit a final target, a door alignment or a jump landing.
        local nextQ=path[index+1]
        local area=path.areas and path.areas[index]
        if not arrived and not strict and not stair and nextQ and navValid(area) and p:OnGround()
            and not (path.tight and path.tight[index+1]) and not (path.mustLand and path.mustLand[index+1])
            and inWaypointCircle(pos,q,radius) and math.abs(q.z-pos.z)<=p:GetStepSize()+3
            and now>=(s.areaArrivalAt or 0) then
            s.areaArrivalAt=now+0.18
            local here=standingNavArea(pos)
            if navValid(here) and here:GetID()==area:GetID() then
                local nearestPoint=area:GetClosestPointOnArea(pos)
                if (nearestPoint-pos):Length2D()<=4 and math.abs(nearestPoint.z-pos.z)<=p:GetStepSize()+3 then
                    local clear,crouch=safeNext(nextQ)
                    if clear then
                        arrived=true; duck=crouch
                        s.waypointDetail="NAV area -> next"; s.waypointDetailUntil=now+2
                    end
                end
            end
        end
        local bodyArrival
        if not arrived and not strict and not stair then bodyArrival=waypointBodyArrived(p,s,q,radius,now) end
        if bodyArrival then
            -- Do not skip a necessary climb or portal: a reachable next
            -- segment must exist, or this must be the final patrol goal.
            local nextQ=path[index+1]
            if nextQ and not (path.tight and path.tight[index+1]) and not (path.mustLand and path.mustLand[index+1]) then
                local safe=p:Team()~=TEAM_HS_SURVIVOR or not s.lastSeen or (s.seenUntil or 0)<=now
                    or escapeSegmentSafe(pos,nextQ,s.lastSeen)
                local clear,crouch
                if safe then clear,crouch=waypointContinuation(p,nextQ) end
                if clear then arrived=true; duck=crouch end
            elseif not nextQ and propGoal then
                arrived=true
            end
            if arrived then
                s.waypointDetail="body volume -> next"; s.waypointDetailUntil=now+2
            end
        end
        if arrived then
            -- A normal radius hit is an event, not a destination to brake at.
            -- Leave strict pre/post and landing transitions to their own
            -- controllers; ordinary nodes can immediately continue.
            index=index+1
        elseif not strict and not stair and inWaypointCircle(pos,q,radius) then
            -- Contact with an embedded node must not pull the bot back into
            -- the prop. Permit a lateral next segment only with a real hull
            -- sweep, and only for a node at the current floor height.
            local nextIndex
            local toPoint=q-pos; toPoint.z=0
            local contact=false
            if math.abs(q.z-pos.z)<=math.Clamp(p:GetStepSize()+3,12,24) and p:OnGround()
                and now>=(s.contactProbeAt or 0) then
                s.contactProbeAt=now+0.20
                local _,mx=hullFor(p,p:Crouching())
                local h=Vector(0,0,math.min(24,mx.z*0.5))
                local ray=util.TraceLine({start=pos+h,endpos=q+h,mask=MASK_PLAYERSOLID,
                    collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p)})
                contact=contactArrival(p,pos,q,radius,ray,h)
                if not contact then contact=embeddedContact(p,q,radius) end
            end
            for j=index+1,math.min(index+4,#path) do
                if (path.mustLand and path.mustLand[j]) or (path.tight and path.tight[j])
                    or (path.stairs and path.stairs[j]) or (j>index+1 and smoothProtected(p,path,j)) then break end
                local candidate=path[j]
                local toNext=candidate-pos; toNext.z=0
                local immediate=j==index+1
                local side=contact and immediate and not (path.tight and path.tight[j])
                    and math.abs(candidate.z-pos.z)<=p:GetStepSize()+3 and toNext:Length2D()>12
                    and toPoint:Dot(toNext)>=-0.65*toPoint:Length2D()*toNext:Length2D()
                if toPoint:Length2D()<8 or toPoint:Dot(toNext)>=0 or side or (contact and immediate and not (path.tight and path.tight[j])) then
                    local clear,crouch=safeNext(candidate)
                    if clear then
                        nextIndex=j; duck=crouch
                        if contact then s.waypointDetail="prop contact -> next"; s.waypointDetailUntil=now+2 end
                        break
                    end
                end
                if (path.tight and path.tight[j]) or (path.mustLand and path.mustLand[j]) or not inWaypointCircle(pos,candidate,normalWaypointRadius()+16) then break end
            end
            if not nextIndex then break end
            index=nextIndex
        else
            break
        end
    end
    local nextIndex,crouch=smoothForward(p,s,path,index,now)
    if nextIndex~=index then index=nextIndex; duck=crouch end
    s.pathIndex=index; s.way=path[index]
    if duck then s.duck=true; s.duckUntil=math.max(s.duckUntil or 0,now+1.4) end
    return s.way
end
function rememberLanding(p,s,move,now)
    if not move or not move.airborne or not move.origin then return end
    local pos=p:GetPos(); local dz=pos.z-move.origin.z
    local vertical=math.abs(dz)>=p:GetStepSize()+4
    if vertical then s.lastVertical={from=move.origin,to=pos,untilTime=now+9} end
    if vertical and not IsValid(s.enemy) and (s.seenUntil or 0)<=now then
        -- A completed elevation change is exploration, not a reason to return to the takeoff point.
        rememberRoam(s,move.origin,now); rememberRoam(s,pos,now)
        if s.patrol and (s.patrol-move.origin):Length2D()<100 and math.abs(s.patrol.z-move.origin.z)<36 then
            s.patrol=nil; s.patrolAt=0; s.patrolTry=0
        end
    end
    if s.path then
        -- A landing may already be beyond the portal we jumped from. Consume
        -- only nearby, actually reached nodes, never a distant higher floor.
        local path=s.path
        local i=s.pathIndex or 1
        local last=math.min(#path,i+4)
        local travel=pos-move.origin; travel.z=0
        local forward=travel:Length2D()>16 and travel:GetNormalized() or nil
        local old=path[i]
        if path.tight or path.mustLand then
            for j=i,last do
                if (path.tight and path.tight[j]) or (path.mustLand and path.mustLand[j]) then last=j; break end
            end
        end
        for j=last,i,-1 do
            local q=path[j]
            local strict=path.tight and path.tight[j]
            local radius=strict and pointRadius(path,j) or 48
            local mustLand=path.mustLand and path.mustLand[j]
            local close=mustLand and p:OnGround() and math.abs(pos.z-q.z)<=8 and inWaypointCircle(pos,q,waypointBodyRadius(p)) or not mustLand and navReached(p,q,radius)
            local improved=not strict and not mustLand and j>i and forward and old
                and (old-pos):Dot(forward)<0 and (q-pos):Dot(forward)>=-8
                and q:DistToSqr(pos)+16^2<q:DistToSqr(move.origin)
            if (close or improved) and navShortcut(p,q)
                and (p:Team()~=TEAM_HS_SURVIVOR or not s.lastSeen or (s.seenUntil or 0)<=now or escapeSegmentSafe(pos,q,s.lastSeen)) then
                s.pathIndex=j; break
            end
        end
        followPath(p,s,now)
        -- If the remaining node is now behind us, ask the budgeted planner
        -- for a fresh route from the landing, rather than running back.
        local q=s.way
        local goal=s.pathGoal or s.goal
        if q and forward and goal and not (path.tight and path.tight[s.pathIndex or 1]) and not (path.mustLand and path.mustLand[s.pathIndex or 1])
            and (q-pos):Dot(forward)<-12 and goal:DistToSqr(pos)+24^2<goal:DistToSqr(move.origin) then
            s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.pathRetryAt=0; s.way=nil
            s.jumpDetail="landing replan"
        end
        s.nextThink=0; s.repathAt=0; s.steer=nil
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
    if (s.duckUntil or 0)>now then s.roamRunUntil=0; return false end
    local f=staminaFraction(p)
    local style=personality(p)
    local reserve=style=="sneaky" and 0.58 or 0.44
    if f<=reserve then s.roamRunUntil=0; return false end
    if (s.roamRunUntil or 0)>now then return true end
    if f<reserve+0.17 or now<(s.roamRunNext or 0) or (goal-p:GetPos()):Length2D()<145 then return false end
    local max=math.max(1,p:GetNWFloat("HS2_MaxStamina",p.HS2_MaxStamina or 100))
    local drain=math.Clamp(cvnum("hs2_sprint_drain",10),0.25,75)
    local regen=math.max(0.1,cvnum("hs2_stamina_regen",21))
    local dur=style=="scout" and math.Rand(4,6) or style=="sneaky" and math.Rand(1.5,2.5) or math.Rand(3,4.5)
    dur=math.min(dur,(f-reserve)*max/drain)
    if dur<0.5 then return false end
    s.roamRunUntil=now+dur
    s.roamRunNext=s.roamRunUntil+math.Clamp(dur*drain/regen+cvnum("hs2_regen_delay",0.5),1,6)
    return true
end
