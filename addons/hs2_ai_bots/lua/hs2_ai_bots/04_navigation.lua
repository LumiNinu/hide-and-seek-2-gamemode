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
function appendAligned(p,path,a,b,stepSize)
    if not doorAlign:GetBool() or not navValid(a) or not navValid(b) then return false end
    if math.abs(navHeight(a,b))>stepSize then return false end
    local mid,dir,width=portalSpan(a,b)
    if not mid or width<16 then return false end
    local side=Vector(-dir.y,dir.x,0)
    local half=portalHullHalf(p,side,false)
    if width>=math.max(90,2*half+44) then return false end
    local depth=math.Clamp(portalHullHalf(p,dir,false)+22,32,72)
    local pre=a:GetClosestPointOnArea(Vector(mid.x,mid.y,a:GetCenter().z)-dir*depth)
    local post=b:GetClosestPointOnArea(Vector(mid.x,mid.y,b:GetCenter().z)+dir*depth)
    if not pre or not post or (post-pre):Dot(dir)<8 then return false end
    mid.z=(pre.z+post.z)*0.5
    path.tight=path.tight or {}; path.portalPairs=path.portalPairs or {}
    local pair={mid=mid,dir=dir,side=side,width=width,pre=pre,post=post}
    path[#path+1]=pre; path.tight[#path]="pre"; path.portalPairs[#path]=pair
    path[#path+1]=post; path.tight[#path]="post"; path.portalPairs[#path]=pair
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
function portal(from,to)
    local cached=navInfo(from).portals
    local id=to:GetID()
    if not cached[id] then cached[id]=buildPortal(from,to) end
    return cached[id]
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
    if aid == bid then return {goal} end
    local best, prev, areas, closed, heur = {[aid]=0}, {}, {[aid]=a}, {}, {}
    local finish = navInfo(b).center
    local now=CurTime()
    local f=filter(p)
    local duck=canDuck(p)
    local stepSize=p:GetStepSize()
    local minRise=-math.max(stepSize+2,maxDrop:GetFloat())
    local closest,closestDist=nil,navInfo(a).center:Distance(finish)
    local badEdges=s.badEdges and next(s.badEdges)~=nil and s.badEdges or nil
    local band=bit.band
    local NOJUMP,CROUCH,AVOID=NAV_MESH_NO_JUMP or 8,NAV_MESH_CROUCH or 1,NAV_MESH_AVOID or 128
    local heap={}
    heur[aid]=closestDist; heapPush(heap,aid,closestDist)
    local function buildPath(id,complete)
        local reversed,path={},{}
        while id and id~=aid do reversed[#reversed+1]=id; id=prev[id] end
        local last=a
        for i=#reversed,1,-1 do
            local nextArea=areas[reversed[i]]
            local q=portal(last,nextArea)
            if navHeight(last,nextArea)< -stepSize then
                local inward=nextArea:GetCenter()-q; inward.z=0
                if inward:Length2D()>1 then q=nextArea:GetClosestPointOnArea(q+inward:GetNormalized()*math.min(34,inward:Length2D())) end
            end
            local aligned=appendAligned(p,path,last,nextArea,stepSize)
            if not aligned then path[#path+1]=q end
            local center=nextArea:GetCenter()
            local pair=aligned and path.portalPairs[#path]
            -- Do not turn back toward an area centre after crossing its edge.
            if not pair or (center-pair.post):Dot(pair.dir)>8 then path[#path+1]=center end
            last=nextArea
        end
        if complete then path[#path+1]=goal end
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
                            if not navBlocked or throughDoor then
                                local step=ci.center:Distance(oi.center)
                                local penalty=danger and math.max(0,1-oi.center:Distance(danger)/650)*3 or 0
                                local heat=not danger and useHeat and math.min(1.4,heatCost(p,s,other,now)*0.16) or 0
                                local cost=best[id]+step*(1+penalty+heat+(throughDoor and 0.6 or 0)+(band(oi.attrs,AVOID)~=0 and 2 or 0)+(crouchArea and 0.08 or 0))
                                if not best[k] or cost < best[k] then
                                    best[k],prev[k],areas[k]=cost,id,other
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
