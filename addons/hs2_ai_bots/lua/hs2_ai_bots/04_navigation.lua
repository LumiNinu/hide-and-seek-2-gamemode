-- HS2 AI Bots V13 | private module environment
function nearest(pos)
    return navmesh.GetNearestNavArea(pos, false, 220, true, true)
end
-- GetNavArea finds the surface underneath the player, even near a large area's edge.
function standingNavArea(pos)
    local area=navmesh.GetNavArea(pos+Vector(0,0,8),40)
    if navValid(area) then return area end
end
-- Local A* bookkeeping: never modifies the engine's global nav search lists.
function navValid(a) return a ~= nil and a:IsValid() end
function navAttr(a, flag)
    return navValid(a) and bit.band(a:GetAttributes(),flag)~=0
end
-- Aim at the shared boundary rather than a diagonal between two room centers.
local function buildPortal(a,b)
    local ai,bi=navInfo(a),navInfo(b)
    local a0,a2=ai.corner0,ai.corner2
    local b0,b2=bi.corner0,bi.corner2
    local x0=math.max(math.min(a0.x,a2.x),math.min(b0.x,b2.x))
    local x1=math.min(math.max(a0.x,a2.x),math.max(b0.x,b2.x))
    local y0=math.max(math.min(a0.y,a2.y),math.min(b0.y,b2.y))
    local y1=math.min(math.max(a0.y,a2.y),math.max(b0.y,b2.y))
    local q
    if x0<=x1+12 and y0<=y1+12 then
        q=b:GetClosestPointOnArea(Vector((x0+x1)*0.5,(y0+y1)*0.5,bi.center.z))
    else
        q=b:GetClosestPointOnArea(a:GetClosestPointOnArea(bi.center))
    end
    local inward=bi.center-q; inward.z=0
    if inward:Length2D()>1 then q=b:GetClosestPointOnArea(q+inward:GetNormalized()*math.min(12,inward:Length2D())) end
    return q
end
-- V20: narrow shared NAV edge (doorway) -> two points on the door's centre line,
-- one before and one after it. The bot lines up instead of cutting the frame corner.
doorAlign=CreateConVar("hs2_ai_door_align","1",FCVAR_ARCHIVE,"Line up with narrow NAV portals (doorways) before crossing",0,1)
alignRadius=CreateConVar("hs2_ai_door_align_radius","18",FCVAR_ARCHIVE,"Arrival radius for doorway alignment points",10,32)
function portalSpan(a,b)
    local ai,bi=navInfo(a),navInfo(b)
    local a0,a2=ai.corner0,ai.corner2
    local b0,b2=bi.corner0,bi.corner2
    local x0=math.max(math.min(a0.x,a2.x),math.min(b0.x,b2.x))
    local x1=math.min(math.max(a0.x,a2.x),math.max(b0.x,b2.x))
    local y0=math.max(math.min(a0.y,a2.y),math.min(b0.y,b2.y))
    local y1=math.min(math.max(a0.y,a2.y),math.max(b0.y,b2.y))
    local wx,wy=x1-x0,y1-y0
    if wx<-12 or wy<-12 then return end
    local ac,bc=ai.center,bi.center
    local mid=Vector((x0+x1)*0.5,(y0+y1)*0.5,0)
    -- Shared edge orientation comes from the separation of the two rectangles.
    -- For overlapping/square samples, use centre displacement as the tie-break.
    local acrossY=wx>wy+4 or (math.abs(wx-wy)<=4 and math.abs(bc.y-ac.y)>=math.abs(bc.x-ac.x))
    if acrossY then return mid,Vector(0,bc.y>=ac.y and 1 or -1,0),wx end
    return mid,Vector(bc.x>=ac.x and 1 or -1,0,0),wy
end
function portalHullHalf(p,axis,duck)
    local mn,mx=hullFor(p,duck)
    return math.max(math.abs(mn.x),math.abs(mx.x))*math.abs(axis.x)
        +math.max(math.abs(mn.y),math.abs(mx.y))*math.abs(axis.y)
end
-- Directed edge feasibility, based on the real configured movement hull.
-- NAV polygons are already inset on some maps: their width is a sampling
-- hint, NOT a physical clearance measurement. Probe the world instead.
-- Per-search budget bounds traces; an untested edge is explicitly unknown.
function newHullSearch(p,now)
    local s=state(p)
    local mn,mx=hullFor(p,false); local dn,dx=hullFor(p,true)
    local key=tostring(mn).."/"..tostring(mx).."/"..tostring(dn).."/"..tostring(dx).."/"..tostring(canDuck(p))
    if not s.hullEdges or s.hullEdgeKey~=key or now>=(s.hullEdgeCleanAt or 0) then
        s.hullEdges={}; s.hullEdgeKey=key; s.hullEdgeCleanAt=now+15
    end
    return {p=p,s=s,now=now,cache=s.hullEdges,left=48,filter=filter(p),duck=canDuck(p)}
end
function hullEdgeProbe(ctx,a,b)
    local p,s,now=ctx.p,ctx.s,ctx.now
    local id=a:GetID()..":"..b:GetID()
    local cached=ctx.cache[id]
    if cached and now<cached.untilTime then
        if not cached.door or (IsValid(cached.door) and (not s.badDoors or (s.badDoors[cached.door] or 0)<=now)) then
            return cached.mode,cached
        end
    end
    local mid,dir,width=portalSpan(a,b)
    local ai,bi=navInfo(a),navInfo(b)
    local step=p:GetStepSize()
    if not mid or width<0 or math.abs(navHeight(a,b,ai))>math.min(step,8)
        or navAttr(a,NAV_MESH_STAIRS or 4096) or navAttr(b,NAV_MESH_STAIRS or 4096)
        or math.abs(ai.corner0.z-ai.corner2.z)>8 or math.abs(bi.corner0.z-bi.corner2.z)>8 then return "unknown" end
    if ctx.left<=0 then return "unknown" end
    local side=Vector(-dir.y,dir.x,0)
    local depth=math.Clamp(portalHullHalf(p,dir,false)+14,26,60)
    local span=math.max(0,width*0.5-2)
    -- In an inset NAV mesh a centre near the NAV edge can still be safe.
    local off=math.min(span,math.max(12,portalHullHalf(p,side,false)+4))
    local offsets=off>=3 and {0,off,-off} or {0}
    local bestDoor
    local complete=true
    local function save(mode,pre,post,lane,door)
        local result={mode=mode,pre=pre,post=post,mid=lane,dir=dir,side=side,width=width,
            door=door,untilTime=now+(mode=="blocked" and 2 or 1.5)}
        ctx.cache[id]=result
        return mode,result
    end
    local function sweep(pre,post,duck,ignore)
        if ctx.left<=0 then complete=false; return nil end
        ctx.left=ctx.left-1
        local mn,mx=hullFor(p,duck); local f=ctx.filter
        if ignore then f={}; for _,e in ipairs(ctx.filter) do f[#f+1]=e end; f[#f+1]=ignore end
        local lift=Vector(0,0,2)
        return util.TraceHull({start=pre+lift,endpos=post+lift,mins=mn,maxs=mx,
            mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    end
    for _,duck in ipairs({false,true}) do
        if not duck or ctx.duck then
            for _,shift in ipairs(offsets) do
                local lane=mid+side*shift
                local pre=a:GetClosestPointOnArea(Vector(lane.x,lane.y,ai.center.z)-dir*depth)
                local post=b:GetClosestPointOnArea(Vector(lane.x,lane.y,bi.center.z)+dir*depth)
                if (post-pre):Dot(dir)>=8 and math.abs(post.z-pre.z)<=8 then
                    lane.z=(pre.z+post.z)*0.5
                    local tr=sweep(pre,post,duck)
                    if not tr then break end
                    if not blocked(tr) then return save(duck and "duck" or "walk",pre,post,lane) end
                    if isDoor(tr.Entity) and not doorOpen(tr.Entity)
                        and (not s.badDoors or (s.badDoors[tr.Entity] or 0)<=now) then
                        -- Ignore the leaf for this geometry test only. The
                        -- normal door/use state machine must still open it.
                        local clear=sweep(pre,post,duck,tr.Entity)
                        if clear and not blocked(clear) then bestDoor={pre=pre,post=post,lane=lane,door=tr.Entity} end
                    elseif isDoor(tr.Entity) or (IsValid(tr.Entity) and (tr.Entity:IsPlayer() or tr.Entity:IsNPC() or tr.Entity:IsNextBot())) then
                        -- Moving occupants or an open leaf may clear later.
                        complete=false
                    end
                else complete=false end
            end
        end
    end
    if bestDoor then return save("door",bestDoor.pre,bestDoor.post,bestDoor.lane,bestDoor.door) end
    -- Wide edges may have another usable lane outside our small sample.
    -- Do not blacklist a whole wide edge on incomplete evidence.
    if complete and width<=120 then return save("blocked") end
    return "unknown"
end
function appendAligned(p,path,a,b,stepSize,lane)
    if not doorAlign:GetBool() or not navValid(a) or not navValid(b) then return false end
    if navAttr(a,NAV_MESH_STAIRS or 4096) or navAttr(b,NAV_MESH_STAIRS or 4096) then return false end
    -- Autogenerated NAV can omit STAIRS. A sloping area is not a flat
    -- doorway even if the height change at its shared edge is near zero.
    local ai,bi=navInfo(a),navInfo(b)
    if math.abs(ai.corner0.z-ai.corner2.z)>8 or math.abs(bi.corner0.z-bi.corner2.z)>8 then return false end
    if math.abs(navHeight(a,b))>stepSize then return false end
    local mid,dir,width=portalSpan(a,b)
    if not mid or (width<16 and not (lane and lane.pre)) then return false end
    local side=Vector(-dir.y,dir.x,0)
    local half=portalHullHalf(p,side,false)
    local shifted=lane and lane.mid and (lane.mid-mid):Length2D()>4
    if width>=math.max(90,2*half+44) and not (lane and lane.pre and (lane.mode=="duck" or lane.mode=="door" or shifted)) then return false end
    local depth=math.Clamp(portalHullHalf(p,dir,false)+22,32,72)
    local pre=a:GetClosestPointOnArea(Vector(mid.x,mid.y,a:GetCenter().z)-dir*depth)
    local post=b:GetClosestPointOnArea(Vector(mid.x,mid.y,b:GetCenter().z)+dir*depth)
    if lane and lane.pre and lane.post then pre=lane.pre; post=lane.post; mid=lane.mid end
    if not pre or not post or (post-pre):Dot(dir)<8 then return false end
    mid.z=(pre.z+post.z)*0.5
    path.tight=path.tight or {}; path.portalPairs=path.portalPairs or {}
    local pair={mid=mid,dir=dir,side=side,width=width,pre=pre,post=post,from=a,to=b,mode=lane and lane.mode,door=lane and lane.door}
    path[#path+1]=pre; path.tight[#path]="pre"; path.portalPairs[#path]=pair
    if path.areas then path.areas[#path]=a end
    path[#path+1]=post; path.tight[#path]="post"; path.portalPairs[#path]=pair
    if path.areas then path.areas[#path]=b end
    return true
end
-- V21: static per-area data is cached (centre, neighbours, attributes, height
-- changes). The old search rescanned the whole open set with GetCenter/Distance
-- on every step: up to ~100k engine calls per route, a 30-80 ms hitch each time.
navCache,navCacheAt={},0
hook.Add("PostCleanupMap","HS2_StandaloneAI_NavCache",function() navCache={}; navCacheAt=0 end)
function navInfo(area)
    local now=CurTime()
    if now>=navCacheAt then navCache={}; navCacheAt=now+30 end
    local id=area:GetID()
    local c=navCache[id]
    if not c then
        c={center=area:GetCenter(),attrs=area:GetAttributes(),adj=area:GetAdjacentAreas(),
            corner0=area:GetCorner(0),corner2=area:GetCorner(2),h={},portals={}}
        navCache[id]=c
    end
    return c
end
function navHeight(from,to,info)
    info=info or navInfo(from)
    local id=to:GetID()
    local height=info.h[id]
    if height==nil then
        height=from:ComputeAdjacentConnectionHeightChange(to)
        info.h[id]=height
    end
    return height
end
-- Some maps omit the stairs flag. A sloping NAV polygon is also a
-- candidate; actual tread clearance must still be verified locally.
function stairArea(a)
    if not navValid(a) then return false end
    if navAttr(a,NAV_MESH_STAIRS or 4096) then return true end
    local i=navInfo(a)
    return math.abs(i.corner0.z-i.corner2.z)>8
end
function stairEdge(a,b,step)
    -- Do not classify a jump/drop between two stair areas as a normal tread.
    return (stairArea(a) or stairArea(b)) and math.abs(navHeight(a,b))<=step+3
end
function stairPathPoint(s)
    local path,i=s.path,s.pathIndex
    return path and i and path.stairs and path.stairs[i] and not (path.tight and path.tight[i])
        and not (path.mustLand and path.mustLand[i])
end
function stairPortal(a,b)
    local mid,dir=portalSpan(a,b)
    if not mid then return portal(a,b) end
    -- Use the shared edge's axis rather than aiming diagonally at the
    -- next polygon centre. Keep the point on the destination surface.
    local z=b:GetCenter().z
    return b:GetClosestPointOnArea(Vector(mid.x,mid.y,z)+dir*8)
end
function appendStairPoint(path,q,a)
    path.stairs=path.stairs or {}
    path[#path+1]=q; path.areas[#path]=a; path.stairs[#path]=true
end
function portal(from,to)
    local cached=navInfo(from).portals
    local id=to:GetID()
    if not cached[id] then cached[id]=buildPortal(from,to) end
    return cached[id]
end
-- Validate only selected goals / the active node, never every A* neighbour.
-- Keep the static NAV cache unchanged: movable props are not static geometry.
local placeEnabled=CreateConVar("hs2_ai_waypoint_placement","1",FCVAR_ARCHIVE,"Collision-aware NAV waypoint placement",0,1)
local placementDirs={}
for i=0,7 do placementDirs[i+1]=Angle(0,i*45,0):Forward() end
local function placementHull(p,q,duck,f)
    local mn,mx=hullFor(p,duck)
    local at=q+Vector(0,0,2)
    return util.TraceHull({start=at,endpos=at,mins=mn,maxs=mx,mask=MASK_PLAYERSOLID,
        collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
end
local function placementGround(p,q,f)
    local step=math.Clamp(p:GetStepSize(),8,32)
    local tr=util.TraceLine({start=q+Vector(0,0,step+4),endpos=q-Vector(0,0,step+5),
        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    if tr.Hit and not tr.StartSolid and not tr.AllSolid and tr.HitNormal.z>=0.65
        and not isDoor(tr.Entity) and math.abs(tr.HitPos.z-q.z)<=step+3 then return tr.HitPos end
end
function placeNavPoint(p,q,a,localCheck,threat,allowHop)
    if not q or not placeEnabled:GetBool() then return q,"original" end
    local f=filter(p)
    local pos=p:GetPos()
    local step=p:GetStepSize()
    local duck=canDuck(p)
    local function fit(point)
        local tr=placementHull(p,point,false,f)
        if not blocked(tr) then return true,false,tr end
        if isDoor(tr.Entity) then return false,false,tr end
        if duck then
            local dt=placementHull(p,point,true,f)
            if not blocked(dt) then return true,true,dt end
        end
        return false,false,tr
    end
    local ok,_,hit=fit(q)
    -- An interactive door is not an ordinary invalid prop. Keep the route
    -- through it for the existing button/use state machine.
    if not ok and isDoor(hit.Entity) then return q,"door" end
    local ground=placementGround(p,q,f)
    if ok and ground and math.abs(ground.z-q.z)<=4 then return q,"clear" end
    -- Do not silently relocate points across walls, onto another floor or
    -- into another NAV polygon. A known area is required for correction.
    if not navValid(a) then return nil,"no area" end
    local function safe(point)
        if threat and not escapeSegmentSafe(pos,point,threat) then return false end
        if not localCheck then return true end
        return clearWay(p,point) or (duck and clearWay(p,point,nil,true))
    end
    local function onArea(point)
        local near=a:GetClosestPointOnArea(point)
        return (near-point):Length2D()<=3 and math.abs(near.z-point.z)<=step+3
    end
    -- Prefer a genuinely reachable surface at the original XY.
    if ground and onArea(ground) and fit(ground) and safe(ground) then return ground,"surface" end
    -- Sample only eight nearby positions, ordered by proximity to the
    -- current approach. No traces in the graph expansion loop.
    local mn,mx=hullFor(p,false)
    local radius=math.Clamp(math.max(math.abs(mn.x),math.abs(mn.y),math.abs(mx.x),math.abs(mx.y))+18,34,72)
    local limit=localCheck and math.min(112,radius+42) or radius
    local nearSide=pos-q; nearSide.z=0
    if nearSide:Length2D()>1 then nearSide:Normalize() end
    local dirs={}
    for _,d in ipairs(placementDirs) do dirs[#dirs+1]={d=d,score=d:Dot(nearSide)} end
    table.sort(dirs,function(x,y) return x.score>y.score end)
    local seen={}
    -- The swept hull origin identifies a reachable near-side contact.
    -- Do not require the centre of a prop to be physically reachable.
    if localCheck and not ok and math.abs(q.z-pos.z)<=step+3 and (q-pos):Length2D()<=140 then
        local lift=Vector(0,0,2)
        local tr=util.TraceHull({start=pos+lift,endpos=q+lift,mins=mn,maxs=mx,mask=MASK_PLAYERSOLID,
            collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        local ent=tr.Entity
        local static=tr.HitWorld or (IsValid(ent) and not ent:IsPlayer() and not ent:IsNPC() and not ent:IsNextBot())
        local sameObstacle=(tr.HitWorld and hit.HitWorld) or (IsValid(ent) and ent==hit.Entity)
        if tr.Hit and not tr.StartSolid and not tr.AllSolid and static and sameObstacle and not isDoor(ent)
            and math.abs(tr.HitNormal.z)<0.6 then
            local seed=tr.HitPos-lift+tr.HitNormal*5
            local floor=placementGround(p,seed,f)
            if floor and (floor-q):Length2D()<=limit and math.abs(floor.z-q.z)<=step+3
                and (onArea(floor) or not tr.HitWorld) and fit(floor) and safe(floor) then
                return floor,"contact"
            end
        end
    end
    for _,dist in ipairs(localCheck and {radius,limit} or {radius}) do
        for _,v in ipairs(dirs) do
            local seed=a:GetClosestPointOnArea(q+v.d*dist)
            local key=math.floor(seed.x/4)..":"..math.floor(seed.y/4)
            if not seen[key] and (seed-q):Length2D()>=8 and (seed-q):Length2D()<=limit+4
                and math.abs(seed.z-q.z)<=step+3 then
                seen[key]=true
                local floor=placementGround(p,seed,f)
                if floor and onArea(floor) and fit(floor) and safe(floor) then return floor,"side" end
            end
        end
    end
    -- A raised destination is valid only when the ordinary jump planner can
    -- identify an actual reachable top. Never guess a distant jump or jump
    -- through a door. The path follower will require physical landing.
    if localCheck and allowHop and p:OnGround() and (q-pos):Length2D()<=112
        and not navAttr(a,NAV_MESH_NO_JUMP or 8) and not navAttr(standingNavArea(pos),NAV_MESH_NO_JUMP or 8) then
        local landing,_,onTop=probeHop(p,q)
        if landing and onTop and landing.z-pos.z>step+2
            and (landing-q):Length2D()<=radius and (a:GetClosestPointOnArea(landing)-landing):Length2D()<=8
            and (not threat or escapeSegmentSafe(pos,landing,threat))
            and fit(landing) then return landing,"top" end
    end
    return nil,"no free point"
end

-- Re-anchor ordinary navigation nodes and static endpoints, not live
-- enemies, buttons, doors or mandatory landings.
function repairActiveWaypoint(p,s,now)
    if not placeEnabled:GetBool() or s.doorPlan or s.climb or s.hop or s.drop or s.unstuck then return false end
    local path,i=s.path,s.pathIndex
    local portalPlan=s.portalSteer
    if portalPlan and path and path.portalPairs and path.portalPairs[i or 1]==portalPlan.pair and now<portalPlan.untilTime then return false end
    local q=s.way
    if not q then return false end
    local onPath=path and i and path[i]==q
    local final=not onPath or i==#path
    local movable=q==s.patrol or q==s.fleeGoal or q==s.searchGoal or q==s.localGoal
    if final and (not movable or s.task or s.ritualGoal or s.attack or IsValid(s.enemy) and p:Team()==TEAM_HS_KILLER) then return false end
    if onPath and ((path.tight and path.tight[i]) or (path.mustLand and path.mustLand[i]) or (path.stairs and path.stairs[i])) then return false end
    local pos=p:GetPos()
    -- Do not relocate a registered circle or a supported descending stair node.
    if inWaypointCircle(pos,q,normalWaypointRadius()) then
        local contact=waypointBodyArrived(p,s,q,normalWaypointRadius(),now)
        if contact==nil then return false end -- probe budget, not rejection
        if contact then
            local nextQ=onPath and path[i+1]
            if final and q==s.patrol and not heatCombat(p,s,now) then
                s.pointReject=nil; finishPatrol(p,s,now)
                return false
            end
            if nextQ and not (path.tight and path.tight[i+1]) and not (path.mustLand and path.mustLand[i+1])
                and (not (p:Team()==TEAM_HS_SURVIVOR and s.lastSeen and (s.seenUntil or 0)>now) or escapeSegmentSafe(pos,nextQ,s.lastSeen)) then
                local clear,duck=waypointContinuation(p,nextQ)
                if clear then
                    s.pathIndex=i+1; s.way=nextQ; s.steer=nil; s.detour=nil; s.detourUntil=0
                    s.pointReject=nil; s.duck=duck; s.stop=false
                    s.duckUntil=duck and now+0.6 or 0
                    s.waypointDetail="capsule -> next"; s.waypointDetailUntil=now+2
                    return false
                end
                -- Try the local checked bypass before moving the registered point.
                if tryLocalRepath(p,s,now) then return false end
            end
        end
    end
    if q.z<pos.z-5 and (q-pos):Length2D()<=150 and stepWay(p,q,p:Crouching()) then return false end
    if (q-pos):Length2D()>180 or math.abs(q.z-pos.z)>navRise(p)+24 then return false end
    local cache=s.pointPlacement
    if cache and cache.path==path and cache.i==i and cache.q==q and now<cache.untilTime then
        -- A rejected node still gets ordinary local avoidance and recovery.
        return false
    end
    if now<(s.pointPlacementAt or 0) then return false end
    s.pointPlacementAt=now+0.38+(p:EntIndex()%4)*0.025
    local area=onPath and path.areas and path.areas[i] or standingNavArea(q) or nearest(q)
    local threat=p:Team()==TEAM_HS_SURVIVOR and (s.seenUntil or 0)>now and s.lastSeen or nil
    local point,mode=placeNavPoint(p,q,area,true,threat,not final)
    s.pointPlacement={path=path,i=i,q=point or q,ok=point~=nil,untilTime=now+(point and 1.5 or 0.45)}
    if not point then
        local nextQ=onPath and path[i+1]
        if nextQ and (not path.tight or path.tight[i+1]~="post")
            and not (path.mustLand and path.mustLand[i+1])
            and (q-pos):Length2D()<=normalWaypointRadius()+36
            and math.abs(q.z-pos.z)<=p:GetStepSize()+3
            and (not threat or escapeSegmentSafe(pos,nextQ,threat)) then
            local clear,duck=waypointContinuation(p,nextQ)
            if clear then
                s.pathIndex=i+1; s.way=nextQ; s.steer=nil; s.detour=nil; s.detourUntil=0
                s.duck=duck; s.nextThink=0; s.pointReject=nil
                s.waypointDetail="embedded -> next"; s.waypointDetailUntil=now+2
                return false
            end
        end
        local reject=s.pointReject
        if not reject or reject.q~=q or reject.path~=path or pos:DistToSqr(reject.pos)>32^2 then
            reject={q=q,path=path,pos=pos,at=now}; s.pointReject=reject
        end
        s.waypointDetail="embedded: reroute"; s.waypointDetailUntil=now+1
        if now-reject.at>=1.15 then
            if q==s.searchGoal then s.searchGoal=nil end
            s.pointReject=nil; failRoute(p,s,now); s.nextThink=0
            return true
        end
        return false
    end
    s.pointReject=nil
    if point~=q then
        if onPath then
            path[i]=point
            if mode=="top" then path.mustLand=path.mustLand or {}; path.mustLand[i]=true end
        end
        if final then
            for _,key in ipairs({"patrol","fleeGoal","escapePlan","searchGoal","localGoal","goal","pathGoal"}) do
                if s[key]==q then s[key]=point end
            end
        end
        s.way=point; s.steer=nil; s.detour=nil; s.detourUntil=0
        s.waypointDetail="waypoint "..mode; s.waypointDetailUntil=now+2
        if (point-pos):Length2D()<=12 then s.nextThink=0 end
    end
    return false
end

function heapPush(h,id,f)
    local n=#h+1; h[n]={f,id}
    while n>1 do
        local parent=math.floor(n/2)
        if h[parent][1]<=h[n][1] then break end
        h[parent],h[n]=h[n],h[parent]; n=parent
    end
end
function heapPop(h)
    local n=#h
    if n==0 then return end
    local top=h[1]; h[1]=h[n]; h[n]=nil; n=n-1
    local i=1
    while true do
        local l,r,m=i*2,i*2+1,i
        if l<=n and h[l][1]<h[m][1] then m=l end
        if r<=n and h[r][1]<h[m][1] then m=r end
        if m==i then break end
        h[i],h[m]=h[m],h[i]; i=m
    end
    return top[2],top[1]
end
function route(p, from, goal, danger, allowPartial, useHeat)
    local maxRise=navRise(p)
    local s=state(p)
    local a, b = nearest(from), nearest(goal)
    if not navValid(a) or not navValid(b) then return nil end
    local aid, bid = a:GetID(), b:GetID()
    if aid == bid then
        local path={areas={}}
        if stairArea(a) then appendStairPoint(path,goal,a) else path[1]=goal; path.areas[1]=a end
        return path
    end
    local best, prev, areas, closed, heur = {[aid]=0}, {}, {[aid]=a}, {}, {}
    local finish = navInfo(b).center
    local now=CurTime()
    local f=filter(p)
    local duck=canDuck(p)
    local hullSearch=newHullSearch(p,now)
    local edgeLanes={}
    local stepSize=p:GetStepSize()
    local minRise=-math.max(stepSize+2,maxDrop:GetFloat())
    local closest,closestDist=nil,navInfo(a).center:Distance(finish)
    local badEdges=s.badEdges and next(s.badEdges)~=nil and s.badEdges or nil
    local band=bit.band
    local NOJUMP,CROUCH,AVOID=NAV_MESH_NO_JUMP or 8,NAV_MESH_CROUCH or 1,NAV_MESH_AVOID or 128
    local heap={}
    heur[aid]=closestDist; heapPush(heap,aid,closestDist)
    local function buildPath(id,complete)
        local reversed,path={},{areas={}}
        while id and id~=aid do reversed[#reversed+1]=id; id=prev[id] end
        local last=a
        for i=#reversed,1,-1 do
            local nextArea=areas[reversed[i]]
            local lane=edgeLanes[nextArea:GetID()]
            local stairs=stairEdge(last,nextArea,stepSize)
            local q=stairs and stairPortal(last,nextArea) or lane and lane.post or portal(last,nextArea)
            if not stairs and navHeight(last,nextArea)< -stepSize then
                local inward=nextArea:GetCenter()-q; inward.z=0
                if inward:Length2D()>1 then q=nextArea:GetClosestPointOnArea(q+inward:GetNormalized()*math.min(34,inward:Length2D())) end
            end
            local aligned=appendAligned(p,path,last,nextArea,stepSize,lane)
            if not aligned then
                if stairs then appendStairPoint(path,q,nextArea)
                else path[#path+1]=q; path.areas[#path]=nextArea end
            end
            local center=nextArea:GetCenter()
            local pair=aligned and path.portalPairs[#path]
            -- Do not turn back toward an area centre after crossing its edge.
            -- Use a fitted interior anchor instead of an unconditionally
            -- inserted centre. If no anchor fits, retain the portal only.
            -- Full relocation only for the first few nearby areas.
            -- Longer paths use a cheap occupancy probe, and their active
            -- segments are still revalidated by the movement controller.
            local anchor
            -- A stair flight already has an entry/exit edge. A centre
            -- between them often introduces a pointless diagonal detour.
            -- Flat landings still retain their checked turning anchor.
            if not stairArea(nextArea) then
                if #reversed-i<6 then anchor=placeNavPoint(p,center,nextArea,false,nil,false)
                elseif fullHullRoom(p,center,false) or canDuck(p) and fullHullRoom(p,center,true) then anchor=center end
            end
            if anchor and (not pair or (anchor-pair.post):Dot(pair.dir)>8)
                and (not path[#path] or path[#path]:DistToSqr(anchor)>12^2) then
                path[#path+1]=anchor; path.areas[#path]=nextArea
            end
            last=nextArea
        end
        if complete then
            if stairArea(b) then appendStairPoint(path,goal,b) else path[#path+1]=goal; path.areas[#path]=b end
        end
        if #path>0 then return path end
    end
    local expanded=0
    while expanded<220 do
        local id,score=heapPop(heap)
        if not id then break end
        -- Lazy deletion: skip stale heap entries and already expanded areas.
        if not closed[id] and score<=best[id]+heur[id]+0.01 then
            expanded=expanded+1
            if id==bid then return buildPath(id,true) end
            local remaining=heur[id]
            if id~=aid and remaining<closestDist-40 then closest,closestDist=id,remaining end
            closed[id]=true
            local current=areas[id]; local ci=navInfo(current)
            local curNoJump=band(ci.attrs,NOJUMP)~=0
            for _, other in ipairs(ci.adj) do
                if navValid(other) then
                    local k=other:GetID()
                    if not closed[k] then
                        local oi=navInfo(other)
                        local h=navHeight(current,other,ci)
                        local retry=badEdges and badEdges[id..":"..k] or 0
                        local noJump=curNoJump or band(oi.attrs,NOJUMP)~=0
                        local crouchArea=band(oi.attrs,CROUCH)~=0
                        if h <= (noJump and stepSize or maxRise) and h >= minRise and retry<=now and (duck or not crouchArea) then
                            local navBlocked=other:IsBlocked()
                            local throughDoor=false
                            if navBlocked then
                                local q=portal(current,other)
                                local tr=util.TraceLine({start=ci.center+Vector(0,0,32),endpos=q+Vector(0,0,32),mask=MASK_PLAYERSOLID,filter=f})
                                throughDoor=isDoor(tr.Entity) and (not s.badDoors or (s.badDoors[tr.Entity] or 0)<=now)
                            end
                            local mode,lane="unknown",nil
                            if not navBlocked or throughDoor then mode,lane=hullEdgeProbe(hullSearch,current,other) end
                            if mode=="door" then throughDoor=true end
                            if (not navBlocked or throughDoor) and mode~="blocked" then
                                local step=ci.center:Distance(oi.center)
                                local penalty=danger and math.max(0,1-oi.center:Distance(danger)/650)*3 or 0
                                local heat=not danger and useHeat and math.min(1.4,heatCost(p,s,other,now)*0.16) or 0
                                local cost=best[id]+step*(1+penalty+heat+(throughDoor and 0.6 or 0)+(band(oi.attrs,AVOID)~=0 and 2 or 0)+(crouchArea and 0.08 or 0)+(mode=="duck" and 0.35 or mode=="unknown" and 0.12 or 0))
                                if not best[k] or cost < best[k] then
                                    best[k],prev[k],areas[k]=cost,id,other
                                    edgeLanes[k]=lane
                                    local hk=heur[k]
                                    if not hk then hk=oi.center:Distance(finish); heur[k]=hk end
                                    heapPush(heap,k,cost+hk)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if allowPartial and closest then return buildPath(closest,false),true end
    return nil
end
-- A cheap geometric cover estimate; no hidden enemy locations are used.
