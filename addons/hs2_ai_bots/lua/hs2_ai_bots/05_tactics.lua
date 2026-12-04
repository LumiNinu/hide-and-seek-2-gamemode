-- HS2 AI Bots V14 | private module environment
function cover(p,point)
    local origin=point+Vector(0,0,42)
    local blocked=0
    for i=0,5 do
        local tr=util.TraceLine({start=origin,endpos=origin+Angle(0,i*60,0):Forward()*300,mask=MASK_SOLID_BRUSHONLY,filter=p})
        if tr.Hit and not tr.StartSolid then blocked=blocked+1 end
    end
    return blocked
end
function freeSpot(p,point)
    local mins,maxs=p:GetHull()
    local tr=util.TraceHull({start=point+Vector(0,0,2),endpos=point+Vector(0,0,2),mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,filter=filter(p)})
    return not tr.Hit and not tr.StartSolid
end
function teammatePenalty(p,point,now,snapshot)
    local score=0
    for _,other in ipairs(snapshot or player.GetAll()) do
        if other~=p and playing(other,p:Team()) then
            score=score+math.max(0,1-point:Distance(other:GetPos())/380)*260
            local o=states[other]
            if o and o.goal and (o.goalUntil or 0)>now then
                score=score+math.max(0,1-point:Distance(o.goal)/480)*520
            end
        end
    end
    return score
end
function ritualSafe(p,s,point,now)
    if not freeSpot(p,point) or cover(p,point)<3 then return false end
    local floor=util.TraceLine({start=point+Vector(0,0,12),endpos=point-Vector(0,0,28),mask=MASK_PLAYERSOLID,filter=filter(p)})
    if not floor.Hit or floor.HitNormal.z<0.7 then return false end
    if s.lastSeen and (s.seenUntil or 0)>now-7 and point:DistToSqr(s.lastSeen)<650*650 then return false end
    for _,t in ipairs(HS2.Tasks or {}) do
        if isvector(t.pos) and point:DistToSqr(t.pos)<190*190 then return false end
    end
    for _,other in ipairs(player.GetAll()) do
        if other~=p and playing(other,TEAM_HS_SURVIVOR) then
            if point:DistToSqr(other:GetPos())<110*110 then return false end
            if other:GetNWBool("HS2_AngelRitOn",false) and point:DistToSqr(other:GetNWVector("HS2_AngelRit",other:GetPos()))<300*300 then return false end
        end
    end
    return true
end
function patrol(p, enemy, now, localOnly, mode)
    local pos=p:GetPos()
    local s=state(p)
    local style=personality(p)
    local spread=traits[style].spread
    local snapshot={}
    for _,other in ipairs(player.GetAll()) do
        if other~=p and playing(other,p:Team()) then
            local o=states[other]
            snapshot[#snapshot+1]={pos=other:GetPos(),goal=o and o.goal and (o.goalUntil or 0)>now and o.goal or nil}
        end
    end
    local function penalty(point)
        local v=0
        for _,other in ipairs(snapshot) do
            v=v+math.max(0,1-point:Distance(other.pos)/380)*260
            if other.goal then v=v+math.max(0,1-point:Distance(other.goal)/480)*520 end
        end
        return v
    end
    local near=not localOnly and (s.currentArea or nearest(pos)) or nil
    local exploring=not enemy and mode~="ritual" and not heatCombat(p,s,now)
    local navHeat=exploring and heatEnabled:GetBool() and navValid(near)
    if navValid(near) then
        local queue={{a=near, cost=0, risk=0}}
        local graph={areas={}}
        local visited={[near:GetID()]=true}
        local candidates={}
        local qi=1
        local limit=(mode=="hunt" or mode=="director") and 170 or (not enemy and mode~="ritual" and 120 or 80)
        local maxRise=navRise(p)
        local stepSize=p:GetStepSize()
        local duck=canDuck(p)
        local drop=math.max(stepSize+2,maxDrop:GetFloat())
        local hullSearch=newHullSearch(p,now)
        local radius=(mode=="hunt" or mode=="director") and (style=="scout" and 4200 or 3500) or (not enemy and mode~="ritual" and 2500 or 1500)
        while qi<=#queue and qi<=limit do
            local node=queue[qi]; qi=qi+1
            local info=navInfo(node.a)
            local center=info.center
            local id=node.a:GetID()
            if enemy then graph.areas[id]=node.a; graph[id]={} end
            local d=pos:Distance(center)
            if d>150 and node.cost<radius then
                local v
                if enemy then
                    v=center:Distance(enemy)*1.25-node.cost*0.25-node.risk*1.6
                    if center:Distance(enemy)<pos:Distance(enemy)-90 then v=v-700 end
                else
                    v=math.min(d,mode=="hunt" and 2100 or 1600)*0.55+math.Rand(0,120)
                end
                if s.badGoal and (s.badGoalUntil or 0)>now and center:DistToSqr(s.badGoal)<180*180 then v=v-2500 end
                local seen=s.visited and s.visited[node.a:GetID()]
                if seen and not navHeat then v=v-math.max(0,1-(now-seen)/55)*(mode=="hunt" and 1100 or 450) end
                v=v-penalty(center)*spread
                if not enemy then
                    v=v-roamPenalty(s,center,now)
                    if exploring then
                        if navHeat then
                            local corridorHeat=node.heatDistance and node.heatDistance/math.max(1,node.cost) or 0
                            v=v-heatValue(p,s,node.a,now)*420-corridorHeat*170
                        else
                            v=v-coveragePenalty(p,s,center,now)
                        end
                    end
                    if reverseElevation(p,s,center,now) then v=v-2500 end
                end
                if not enemy then v=v-directorDangerCost(p,s,center,now) end
                local hint=mode=="director" and directorCandidate(s,center,now) or nil
                if mode~="director" or hint~=nil then
                    candidates[#candidates+1]={pos=center,score=v+(hint or 0),node=node}
                end
            end
            if node.cost<radius then
                local noJumpFrom=bit.band(info.attrs,NAV_MESH_NO_JUMP or 8)~=0
                for _,a in ipairs(info.adj) do
                    if navValid(a) and (enemy or not visited[a:GetID()]) then
                        local pass=not a:IsBlocked()
                        if not pass then
                            local q=portal(node.a,a)
                            local tr=util.TraceLine({start=center+Vector(0,0,32),endpos=q+Vector(0,0,32),mask=MASK_PLAYERSOLID,filter=filter(p)})
                            pass=isDoor(tr.Entity) and (not s.badDoors or (s.badDoors[tr.Entity] or 0)<=now)
                        end
                        local neighbor=navInfo(a)
                        local h=navHeight(node.a,a,info)
                        local noJump=noJumpFrom or bit.band(neighbor.attrs,NAV_MESH_NO_JUMP or 8)~=0
                        if pass and h<=(noJump and stepSize or maxRise) and h>=-drop
                            and (not s.badEdges or (s.badEdges[id..":"..a:GetID()] or 0)<=now)
                            and (duck or bit.band(neighbor.attrs,NAV_MESH_CROUCH or 1)==0) then
                            local mode=hullEdgeProbe(hullSearch,node.a,a)
                            if mode~="blocked" then
                            local c=neighbor.center
                            local step=center:Distance(c)
                            local risk=enemy and math.max(0,1-c:Distance(enemy)/550)*step or 0
                            local k=a:GetID()
                            if enemy then graph[id][#graph[id]+1]=k; graph.areas[k]=a end
                            if not visited[k] and #queue<limit+60 then
                                local heatDistance=navHeat and ((node.heatDistance or 0)+heatValue(p,s,a,now)*step) or nil
                                visited[k]=true
                                queue[#queue+1]={a=a,cost=node.cost+step+(mode=="duck" and 40 or 0),risk=node.risk+risk,parent=id,heatDistance=heatDistance}
                            end
                            end
                        end
                    end
                end
            end
        end
        if enemy then
            for _,c in ipairs(candidates) do c.score=c.score+escapeExitScore(p,s,c.node,graph,enemy,now) end
        end
        table.sort(candidates,function(a,b) return a.score>b.score end)
        local best,score
        for i=1,math.min(#candidates,mode=="ritual" and 12 or 4) do
            local c=candidates[i]
            local point,placement=placeNavPoint(p,c.pos,c.node.a,false,nil,false)
            if point and placement~="door" and (mode~="ritual" or ritualSafe(p,s,point,now)) then
                local v=c.score-(point-c.pos):Length2D()*0.5
                if enemy and point:DistToSqr(enemy)<c.pos:DistToSqr(enemy) then v=v-120 end
                if not enemy and (mode=="ritual" or mode=="hide") then v=v+cover(p,point)*85 end
                if not score or v>score then best,score=point,v end
            end
        end
        if best then return best end
    end
    if mode=="ritual" or mode=="director" then return nil end
    local away=enemy and (pos-enemy):Angle().y or math.Rand(-180,180)
    local best,score
    for _,off in ipairs({0,35,-35,70,-70,110,-110,180}) do
        local point=pos+Angle(0,away+off,0):Forward()*180
        local floor=util.TraceLine({start=point+Vector(0,0,32),endpos=point-Vector(0,0,math.max(56,maxDrop:GetFloat())),mask=MASK_PLAYERSOLID,filter=filter(p)})
        if floor.Hit and floor.HitNormal.z>0.6 and (clearWay(p,floor.HitPos) or (canDuck(p) and clearWay(p,floor.HitPos,nil,true))) then
            local v=(enemy and floor.HitPos:Distance(enemy) or -math.abs(off))-penalty(floor.HitPos)*spread
            v=v-roamPenalty(s,floor.HitPos,now)-directorDangerCost(p,s,floor.HitPos,now)
            if mode=="relocate" then
                v=v-coveragePenalty(p,s,floor.HitPos,now)
                if s.lmsOrigin then v=v+math.min(floor.HitPos:Distance(s.lmsOrigin),450)*1.5 end
            end
            if exploring then
                local area=heatEnabled:GetBool() and standingNavArea(floor.HitPos)
                if area then v=v-heatValue(p,s,area,now)*420 else v=v-coveragePenalty(p,s,floor.HitPos,now) end
            end
            if enemy and not escapeSegmentSafe(pos,floor.HitPos,enemy) then v=-math.huge end
            if enemy and s.badGoal and (s.badGoalUntil or 0)>now and floor.HitPos:DistToSqr(s.badGoal)<180^2 then v=v-1200 end
            if v> -math.huge and (not score or v>score) then best,score=floor.HitPos,v end
        end
    end
    if not best then
        local drop=localDrop(p,s,pos+Angle(0,away,0):Forward()*100,now)
        if drop and (not enemy or escapeSegmentSafe(pos,drop,enemy)) then return drop end
        for _,off in ipairs({0,35,-35,70,-70,110,-110,180}) do
            local point=probeHop(p,pos+Angle(0,away+off,0):Forward()*100)
            if point and (not enemy or escapeSegmentSafe(pos,point,enemy)) then return point end
        end
        -- A closed door can hide all useful local waypoints on a map without NAV.
        -- Consider only a nearby door actually seen from our side, never a hidden entity.
        for _,e in ipairs(ents.FindInSphere(pos,180)) do
            if isDoor(e) and not e.HS2_BustLock and (not s.badDoors or (s.badDoors[e] or 0)<=now) then
                local eye=p:EyePos(); local pt=e:NearestPoint(eye)
                local ray=util.TraceLine({start=eye,endpos=pt+(pt-eye):GetNormalized()*6,mask=MASK_SOLID,filter=filter(p)})
                local dir=e:WorldSpaceCenter()-pos; dir.z=0
                if ray.Entity==e and not ray.StartSolid and dir:Length2D()>12 then
                    local q=pos+dir+dir:GetNormalized()*65; q.z=pos.z
                    local bad=s.badGoal and (s.badGoalUntil or 0)>now and q:DistToSqr(s.badGoal)<180^2
                    if not bad and (not enemy or escapeSegmentSafe(pos,q,enemy)) then return q end
                end
            end
        end
    end
    return best
end
-- Opportunistic exploration of a real, visible doorway when there is no threat.
-- A cooldown and per-door memory avoid oscillating through the same door.
function exploreDoor(p,s,now,preferExit)
    if s.roamDoorGoal and now<(s.roamDoorUntil or 0) and p:GetPos():DistToSqr(s.roamDoorGoal)>45^2 then return s.roamDoorGoal end
    s.roamDoorGoal=nil
    if now<(s.roamDoorAt or 0) then return nil end
    s.roamDoorAt=now+(preferExit and 3 or math.Rand(8,13))
    if not preferExit and math.Rand(0,1)>0.65 then return nil end
    local pos=p:GetPos(); local eye=p:EyePos(); local best,score
    s.roamDoors=s.roamDoors or {}
    for e,untilTime in pairs(s.roamDoors) do if not IsValid(e) or untilTime<=now then s.roamDoors[e]=nil end end
    for _,e in ipairs(ents.FindInSphere(pos,260)) do
        if isDoor(e) and not doorOpen(e) and not doorMoving(e) and not s.roamDoors[e] and (not s.badDoors or (s.badDoors[e] or 0)<=now) then
            local point=e:NearestPoint(eye)
            local dir=point-pos; dir.z=0
            if dir:Length2D()>18 and math.abs(point.z-eye.z)<90 then
                local ray=util.TraceLine({start=eye,endpos=point+(point-eye):GetNormalized()*8,mask=MASK_SOLID,filter=filter(p)})
                if ray.Entity==e and not ray.StartSolid then
                    local v=dir:Length2D()+math.Rand(0,65)
                    if not score or v<score then best,score=e,v end
                end
            end
        end
    end
    if not IsValid(best) then return nil end
    local point=best:NearestPoint(eye); local dir=point-pos; dir.z=0
    local q=pos+dir+dir:GetNormalized()*100; q.z=pos.z
    s.roamDoors[best]=now+45; s.roamDoorGoal=q; s.roamDoorUntil=now+7
    return q
end
-- Stable pairs, not a single crowd following the same leader.
function squadLeader(p)
    local members={}
    for _,other in ipairs(player.GetBots()) do
        if owned(other) and playing(other,TEAM_HS_SURVIVOR) then
            local style=personality(other)
            if style=="team" or style=="support" then members[#members+1]=other end
        end
    end
    table.sort(members,function(a,b) return a:EntIndex()<b:EntIndex() end)
    for i,member in ipairs(members) do
        if member==p and i%2==0 then return members[i-1] end
    end
end
function squadGoal(p,leader,s)
    if not IsValid(leader) then s.following=nil; s.squadSeen=nil; return nil,false end
    if not lineOfSight(p,leader) then
        if s.squadSeen and (s.squadUntil or 0)>CurTime() and p:GetPos():DistToSqr(s.squadSeen)>110*110 then return s.squadSeen,true end
        s.following=nil; return nil,false
    end
    s.squadSeen=leader:GetPos(); s.squadUntil=CurTime()+5
    local distance=p:GetPos():Distance(leader:GetPos())
    if distance>1500 then s.following=nil; return nil,false end
    if distance<145 then s.following=false elseif distance>300 then s.following=true end
    -- Do not stand forever next to an idle leader. Commit to a short independent
    -- excursion, then regroup when separated. A moving leader is followed as usual.
    local now=CurTime()
    if distance<520 and (s.squadExploreUntil or 0)>now then return nil,false end
    if not s.following then
        if leader:GetVelocity():Length2D()<30 then
            s.squadExploreUntil=now+math.Rand(4,7)
            return nil,false
        end
        if distance<110 then return nil,false end
    end
    local forward=leader:GetVelocity(); forward.z=0
    if forward:Length2D()<20 then forward=leader:EyeAngles():Forward(); forward.z=0 end
    forward:Normalize()
    local side=Vector(-forward.y,forward.x,0)*(p:EntIndex()%2==0 and 1 or -1)
    local point=leader:GetPos()-forward*150+side*100
    local a=nearest(point)
    if navValid(a) and not a:IsBlocked() then return a:GetClosestPointOnArea(point),true end
    if clearWay(p,point) then return point,true end
    return nil,false
end
-- Soft local separation only when the alternative is traversable.
function separate(p,way,target)
    if not way then return nil end
    local pos=p:GetPos()
    local delta=way-pos
    if delta:Length2D()<35 then return way end
    local push=Vector(0,0,0)
    for _,other in ipairs(player.GetAll()) do
        if other~=p and playing(other,p:Team()) then
            local away=pos-other:GetPos(); local dz=math.abs(away.z); away.z=0
            local d=away:Length2D()
            if dz<48 and d>1 and d<115 then push=push+away:GetNormalized()*(115-d) end
        end
    end
    if push:Length2D()<8 then return way end
    local point=pos+delta:GetNormalized()*math.min(delta:Length2D(),125)+push
    if clearWay(p,point,target) then return point end
    return way
end
function findEnemy(p, teamID, range, previous)
    local best, dist, reason=nil,math.huge,nil
    local unclaimed, unclaimedDist, unclaimedReason=nil,math.huge,nil
    local now=CurTime()
    for _,other in ipairs(team.GetPlayers(teamID)) do
        if playing(other,teamID) then
            local d=p:GetPos():DistToSqr(other:GetPos())
            local visible=d<=range*range and sight(p,other)
            local aura=not visible and auraReason(p,other,now) or nil
            if (visible or aura) and recognizesOni(p,other,visible,aura,now) then
                local penalty=p:Team()==TEAM_HS_SURVIVOR and 1 or targetPenalty(p,other,previous,now)
                local survivor=p:Team()==TEAM_HS_SURVIVOR
                local score=survivor and d or d*(other==previous and 0.60 or 1)*(visible and 1 or 1.15)
                if penalty==1 and score<unclaimedDist then unclaimed,unclaimedDist,unclaimedReason=other,score,visible and "LOS" or aura end
                if score*penalty<dist then best,dist,reason=other,score*penalty,visible and "LOS" or aura end
            end
        end
    end
    return unclaimed or best,unclaimed and unclaimedReason or reason
end
function taskFree(t)
    return istable(t) and isvector(t.pos) and not t.done and not t.game and not IsValid(t.channelPly)
end
function taskWithinReach(p,t)
    if not p:OnGround() or p:GetPos():DistToSqr(t.pos)>80^2 then return false end
    local tr=util.TraceLine({start=p:EyePos(),endpos=t.pos+Vector(0,0,4),mask=MASK_PLAYERSOLID,filter=filter(p)})
    return not blocked(tr)
end
function chooseTask(p,s)
    if not tasks:GetBool() or not HS2_CompleteTask then return nil end
    local cv=GetConVar("hs2_tasks_enabled")
    if not cv or not cv:GetBool() then return nil end
    local best,dist=nil,1000*1000
    for _,t in ipairs(HS2.Tasks or {}) do
        if taskFree(t) then
            local reserved=false
            for other,o in pairs(states) do
                if other~=p and playing(other,TEAM_HS_SURVIVOR) and o.task==t then reserved=true; break end
            end
            local d=p:GetPos():DistToSqr(t.pos)
            if not reserved and d<dist then best,dist=t,d end
        end
    end
    if taskFree(s.task) then
        for _,t in ipairs(HS2.Tasks or {}) do if t==s.task then return t end end
    end
    return best
end
-- Only profiles belonging to bots created by this addon are changed.
