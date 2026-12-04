-- V15: an open door leaf is a physical obstacle, not a +use target.
-- Pick a forward route endpoint and at most one side waypoint. A chosen side
-- stays locked until reached or failure, just like a local path segment.
function doorHullTrace(p,a,b,duck)
    local mins,maxs=hullFor(p,duck)
    local lift=Vector(0,0,2)
    return util.TraceHull({start=a+lift,endpos=b+lift,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p)})
end

function doorSegment(p,a,b,duck)
    if math.abs(b.z-a.z)>p:GetStepSize()+3 or (b-a):Length2D()>240 then return false end
    local tr=doorHullTrace(p,a,b,duck)
    if blocked(tr) and (isDoor(tr.Entity) or a~=p:GetPos() or not stepWay(p,b,duck)) then return false end
    local f=filter(p)
    local n=math.Clamp(math.ceil((b-a):Length2D()/72),1,3)
    for i=1,n do
        local q=a+(b-a)*(i/n)
        local tr=util.TraceLine({start=q+Vector(0,0,20),endpos=q-Vector(0,0,p:GetStepSize()+8),mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        if not tr.Hit or tr.StartSolid or tr.HitNormal.z<0.6 then return false end
    end
    return true
end
function doorSegmentMode(p,a,b)
    if doorSegment(p,a,b,false) then return true,false end
    if canDuck(p) and doorSegment(p,a,b,true) then return true,true end
    return false,false
end
function openDoorEndpoint(p,d)
    local pos=p:GetPos(); local path=d.route
    -- Use the original route, rather than a ray pointed into the rotated leaf.
    if path then
        local first=d.routeIndex or 1
        local last=first-1
        for i=first,math.min(#path,first+3) do
            local samePair=d.pair and path.portalPairs and path.portalPairs[i]==d.pair
            if (path.tight and path.tight[i] and not samePair) or (path.mustLand and path.mustLand[i])
                or (path.stairs and path.stairs[i]) then break end
            last=i
        end
        for i=last,first,-1 do
            local q=path[i]
            local plane=d.plane or d.hit
            if q and (not plane or (q-plane):Dot(d.dir)>=portalHullHalf(p,d.dir,false)+4)
                and (q-d.entry):Dot(d.dir)>28 and (q-pos):Length2D()<=210 and math.abs(q.z-pos.z)<=p:GetStepSize()+3 then
                return q,i
            end
        end
    end
    return d.cross,nil
end
function planOpenDoor(p,d,now)
    local pos=p:GetPos(); local goal,index=openDoorEndpoint(p,d)
    if not goal then return end
    local forward=d.dir; local side=Vector(-forward.y,forward.x,0)
    local mn,mx=hullFor(p,false)
    local radius=math.max(math.abs(mn.x),math.abs(mn.y),mx.x,mx.y)
    local width=math.Clamp(radius+16,32,64)
    local endpoints={}
    local function add(q,i)
        local plane=d.plane or d.hit
        if q and (not plane or (q-plane):Dot(forward)>=portalHullHalf(p,forward,false)+4)
            and (q-pos):Dot(forward)>12 and (q-pos):Length2D()<=240 and math.abs(q.z-pos.z)<=p:GetStepSize()+5 then
            endpoints[#endpoints+1]={q=q,i=i}
        end
    end
    add(goal,index)
    local depth=math.max(crossProgress(d,pos)+30,crossProgress(d,d.hit or d.cross)+radius+22)
    for _,off in ipairs({0,width,-width}) do add(groundPoint(p,d.entry+forward*depth+side*off)) end
    local best,score
    -- Bound work: at most four endpoints, six candidate side positions.
    for _,v in ipairs(endpoints) do
        local ok,duck=doorSegmentMode(p,pos,v.q)
        if ok then
            local cost=pos:Distance(v.q)+(v.i and 0 or 45)
            if not score or cost<score then score=cost; best={points={v.q},duck={duck},index=1,routeIndex=v.i,goal=v.q} end
        end
    end
    if best then return best end
    for _,sign in ipairs({1,-1}) do
        for _,forwardDist in ipairs({10,46,-18}) do
            local q=groundPoint(p,pos+forward*forwardDist+side*sign*width)
            if q and (q-pos):Length2D()>20 then
                local a,ad=doorSegmentMode(p,pos,q)
                if a then
                    for _,v in ipairs(endpoints) do
                        local b,bd=doorSegmentMode(p,q,v.q)
                        if b then
                            local cost=pos:Distance(q)+q:Distance(v.q)+(ad and 15 or 0)+(bd and 15 or 0)+(v.i and 0 or 45)
                            if not score or cost<score then score=cost; best={points={q,v.q},duck={ad,bd},index=1,routeIndex=v.i,goal=v.q} end
                        end
                    end
                end
            end
        end
    end
    return best
end
-- nil = no complete local bypass, let legacy forward crossing/recovery try.
function followOpenDoor(p,s,d,now)
    if not d.openPlan then
        if now<(d.openProbeAt or 0) then return nil end
        d.openProbeAt=now+1.15
        d.openPlan=planOpenDoor(p,d,now)
        if not d.openPlan then return nil end
        d.cross=d.openPlan.goal
        d.crossCommitted=true
    end
    local plan=d.openPlan; local pos=p:GetPos(); local q=plan.points[plan.index]
    if navReached(p,q,20) then
        -- Do not finish on the near side of a thin wall merely by radius.
        local ok=doorSegmentMode(p,pos,q)
        if ok then
            plan.index=plan.index+1; q=plan.points[plan.index]
            if not q then
                local plane=d.plane or d.hit or d.cross
                if (pos-plane):Dot(d.dir)<portalHullHalf(p,d.dir,p:Crouching())+3 then d.openPlan=nil; d.openProbeAt=now+0.3; s.stop=true; return true end
                if plan.routeIndex then d.routeIndex=plan.routeIndex+1 end
                finishDoorCross(p,s,d,now)
                return false
            end
        end
    end
    if now>=(plan.checkAt or 0) then
        plan.checkAt=now+0.3
        local ok,duck=doorSegmentMode(p,pos,q)
        if not ok then d.openPlan=nil; d.openProbeAt=now+0.3; s.stop=true; s.way=q; s.moveIntent=now+1; return true end
        plan.duck[plan.index]=duck
    end
    s.way=q; s.steer=q; s.stop=false; s.duck=plan.duck[plan.index] or false
    s.doorPhase="cross"; s.doorAim=nil; s.useTarget=nil; s.doorRam=false
    s.detour=nil; s.detourUntil=0; s.stairUntil=0
    s.duckUntil=s.duck and now+0.65 or 0
    s.sprint=not s.duck and (s.seenUntil or 0)>now and manageSprint(p,s,true,s.danger,now) or false
    s.moveIntent=now+1.2
    return true
end
