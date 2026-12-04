-- V17: a bounded weighted search, with the selected path retained (no second A*).
-- Uses only observed/aura/memorized threat positions.
function fleeEdgeRisk(a,b,threat)
    local d=b-a; local e=threat-a
    local t=math.Clamp(e:Dot(d)/math.max(1,d:LengthSqr()),0,1)
    local closest=(e-d*t):Length()
    local start=e:Length(); local finish=b:Distance(threat)
    local approach=math.max(0,start-finish)
    local risk=math.max(0,1-closest/440)*a:Distance(b)*3+approach*2
    -- Leaving a close attacker is preferable to crossing directly in front of it.
    if t<0.08 and finish>start then risk=risk*0.22 end
    if closest<110 and t>0.08 and finish<start+90 then risk=risk+650 end
    return risk,closest
end
function planEscape(p,s,threat,now)
    local pos=p:GetPos(); local start=nearest(pos)
    if not navValid(start) then return nil end
    local sid=start:GetID(); local open={[sid]={a=start,cost=0,len=0,risk=0,pos=pos}}
    local frontier={}
    heapPush(frontier,sid,0)
    local nodes={}; local seen={}; local graph={}; local candidates={}
    local rise,step,duck=navRise(p),p:GetStepSize(),canDuck(p)
    local drop=math.max(step+2,maxDrop:GetFloat()); local f=filter(p)
    local hullSearch=newHullSearch(p,now)
    local checked=0; local maxLen=1450
    local startDistance=pos:Distance(threat)
    local band=bit.band
    local noJumpFlag,crouchFlag=NAV_MESH_NO_JUMP or 8,NAV_MESH_CROUCH or 1
    while checked<100 do
        local n,id,cost
        repeat
            id,cost=heapPop(frontier)
            n=id and open[id]
        until not id or (n and n.cost==cost)
        if not n then break end
        open[id]=nil; seen[id]=true; nodes[id]=n; checked=checked+1; graph[id]={}
        local center=n.pos
        if n.len>=130 and id~=sid then
            local progress=center:Distance(threat)-startDistance
            local score=progress*1.65+math.min(n.len,650)*0.20-n.len*0.28-n.risk*0.72
            if s.badGoal and (s.badGoalUntil or 0)>now and center:DistToSqr(s.badGoal)<180^2 then score=score-1600 end
            if s.fleeVisited and s.fleeVisited[id] then score=score-math.max(0,1-(now-s.fleeVisited[id])/12)*220 end
            if s.visited and s.visited[id] then score=score-70*math.max(0,1-(now-s.visited[id])/10) end
            candidates[#candidates+1]={n=n,id=id,score=score}
        end
        if n.len<maxLen then
            local info=navInfo(n.a)
            local currentNoJump=band(info.attrs,noJumpFlag)~=0
            for _,a in ipairs(info.adj) do
                if navValid(a) then
                    local k=a:GetID()
                    local neighbor=navInfo(a)
                    local h=navHeight(n.a,a,info)
                    local noJump=currentNoJump or band(neighbor.attrs,noJumpFlag)~=0
                    if h<=(noJump and step or rise) and h>=-drop and (duck or band(neighbor.attrs,crouchFlag)==0)
                        and (not s.badEdges or (s.badEdges[id..":"..k] or 0)<=now) then
                        local q=portal(n.a,a); local door=false; local pass=not a:IsBlocked()
                        if not pass then
                            local tr=util.TraceLine({start=center+Vector(0,0,32),endpos=q+Vector(0,0,32),mask=MASK_PLAYERSOLID,filter=f})
                            door=isDoor(tr.Entity) and (not s.badDoors or (s.badDoors[tr.Entity] or 0)<=now)
                            pass=door
                        end
                        local mode,lane="unknown",nil
                        if pass then mode,lane=hullEdgeProbe(hullSearch,n.a,a); pass=mode~="blocked" end
                        if lane and lane.post then q=lane.post end
                        door=door or mode=="door"
                        if pass and id==sid and (not escapeSegmentSafe(pos,q,threat) or not escapeSegmentSafe(q,neighbor.center,threat)) then pass=false end
                        if pass then
                            local dest=neighbor.center; local len=center:Distance(q)+q:Distance(dest)
                            local risk=fleeEdgeRisk(center,q,threat)+fleeEdgeRisk(q,dest,threat)
                            local cost=n.cost+len+risk+(door and 140 or 0)+(h>step and 65 or 0)+(mode=="duck" and 55 or mode=="unknown" and 15 or 0)
                            graph[id][#graph[id]+1]=k
                            if not seen[k] and (not open[k] or cost<open[k].cost) and n.len+len<=maxLen+180 then
                                open[k]={a=a,pos=dest,q=q,lane=lane,parent=id,len=n.len+len,risk=n.risk+risk,cost=cost}
                                heapPush(frontier,k,cost)
                            end
                        end
                    end
                end
            end
        end
    end
    -- Evaluate continuation without retracing the selected escape corridor.
    local function continuation(c)
        local avoid={}; local k=c.n.parent
        while k do avoid[k]=true; k=nodes[k] and nodes[k].parent end
        avoid[c.id]=true
        local queue={{id=c.id,depth=0}}; local far=0; local i=1
        while i<=#queue and i<=18 do
            local item=queue[i]; i=i+1
            for _,nextId in ipairs(graph[item.id] or {}) do
                local n=nodes[nextId]
                if n and not avoid[nextId] then
                    avoid[nextId]=true
                    local from=nodes[item.id].pos
                    local _,closest=fleeEdgeRisk(from,n.pos,threat)
                    if closest>=math.min(160,from:Distance(threat)*0.8) then
                        far=math.max(far,n.pos:Distance(c.n.pos))
                        if item.depth<4 and #queue<22 then queue[#queue+1]={id=nextId,depth=item.depth+1} end
                    end
                end
            end
        end
        return far
    end
    table.sort(candidates,function(a,b) return a.score>b.score end)
    local ranked={}
    for i=1,math.min(#candidates,24) do
        local c=candidates[i]; local far=continuation(c)
        ranked[#ranked+1]={c=c,far=far,value=c.score+(far<100 and -1250 or math.min(far,400)*1.3)}
    end
    table.sort(ranked,function(a,b) return a.value>b.value end)
    local best,outlet,endpoint
    for i=1,math.min(#ranked,4) do
        local r=ranked[i]; local c=r.c
        local point,placement=placeNavPoint(p,c.n.pos,c.n.a,false,nil,false)
        local parent=nodes[c.n.parent]
        if point and placement~="door" and point:Distance(threat)>=c.n.pos:Distance(threat)-48
            and (not parent or escapeSegmentSafe(parent.pos,point,threat)) then
            best,outlet,endpoint=c,r.far,point; break
        end
    end
    if not best then return nil end
    local rev={}; local n=best.n
    while n and n.parent do rev[#rev+1]=n; n=nodes[n.parent] end
    local path={areas={}}
    for i=#rev,1,-1 do
        local parent=nodes[rev[i].parent]
        local aligned=parent and appendAligned(p,path,parent.a,rev[i].a,p:GetStepSize(),rev[i].lane)
        if not aligned then path[#path+1]=rev[i].q; path.areas[#path]=rev[i].a end
        local pair=aligned and path.portalPairs[#path]
        local q
        if i==1 then q=endpoint
        elseif #rev-i<6 then q=placeNavPoint(p,rev[i].pos,rev[i].a,false,nil,false)
        elseif fullHullRoom(p,rev[i].pos,false) or canDuck(p) and fullHullRoom(p,rev[i].pos,true) then q=rev[i].pos end
        -- Keep the actual escape endpoint, but avoid redundant intermediate
        -- centres behind a portal just crossed, as in the normal route.
        if q and (i==1 or not pair or (q-pair.post):Dot(pair.dir)>8) then path[#path+1]=q; path.areas[#path]=rev[i].a end
    end
    if #path==0 then return nil end
    return endpoint,path,outlet,best.n.risk
end
function fleeGoalV17(p,s,threat,now)
    local pos=p:GetPos(); local area=s.currentArea
    s.fleeVisited=s.fleeVisited or {}
    if navValid(area) then s.fleeVisited[area:GetID()]=now end
    for id,t in pairs(s.fleeVisited) do if now-t>18 then s.fleeVisited[id]=nil end end
    local goal=s.fleeGoal
    local path=s.path and s.path[s.pathIndex or 1]
    local threatChanged=not s.fleeThreat or threat:DistToSqr(s.fleeThreat)>140^2
    local unsafe=path and not escapeSegmentSafe(pos,path,threat)
    local nearingEnd=goal and path and s.pathIndex==#s.path and not (s.path.tight and s.path.tight[s.pathIndex])
        and approachingWaypoint(p,goal) and navShortcut(p,goal)
    local invalid=not goal or nearingEnd or navReached(p,goal,65) or (s.badGoal and (s.badGoalUntil or 0)>now and goal:DistToSqr(s.badGoal)<100^2)
    if unsafe then
        s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.escapePlan=nil; s.fleeGoal=nil
        s.portalSteer=nil; s.localPathPatch=nil; s.detour=nil; s.steer=nil
        path=nil; goal=nil; invalid=true; s.fleeTry=0
    end
    if (invalid or not path or threatChanged or unsafe or (s.fleeAt or 0)<=now) and (s.fleeTry or 0)<=now then
        if now>=nextPath then
            nextPath=now+0.20; s.fleeTry=now+1.6
            local q,chosen,outlet,risk=planEscape(p,s,threat,now)
            if q then
                s.fleeGoal=q; s.fleeThreat=threat; s.fleeAt=now+7
                s.path=chosen; s.pathIndex=1; s.pathGoal=q; s.pathPartial=false; s.pathUsesHeat=false; s.repathAt=now+7
                s.escapePlan=q; s.escapeInfo=string.format("escape: %d nodes / exit %.0f / risk %.0f",#chosen,outlet,risk)
                return q
            end
            s.escapePlan=nil; s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.escapeInfo="escape: local fallback"
            s.fleeGoal=patrol(p,threat,now,true); s.fleeAt=now+2; s.fleeThreat=threat
            return s.fleeGoal
        end
    end
    if (invalid or unsafe) and (not path or unsafe) then
        -- Budget wait: a short safe segment, not a random patrol route.
        if (s.fleeLocalAt or 0)<=now then s.fleeLocalAt=now+0.9; s.fleeLocal=patrol(p,threat,now,true) end
        return s.fleeLocal
    end
    return goal
end
