-- HS2 AI Bots V13 | private module environment
local radialEnabled=CreateConVar("hs2_ai_radial_avoid","1",FCVAR_ARCHIVE,"Cached local obstacle steering",0,1)
local radialDirs={}
for i=0,11 do radialDirs[i+1]=Angle(0,i*30,0):Forward() end
local function radialAvoid(p,s,dir,now,target)
    if not radialEnabled:GetBool() or not p:OnGround() or s.doorPlan then return false end
    local pos=p:GetPos()
    local scan=s.radialScan
    if not scan or now>=scan.untilTime or pos:DistToSqr(scan.pos)>36^2 then
        -- At most one 12-ray scan per bot per 0.4 s, only when blocked.
        if now<(s.radialNext or 0) then return false end
        s.radialNext=now+0.4+(p:EntIndex()%5)*0.025
        local mn,mx=hullFor(p,p:Crouching())
        local radius=math.Clamp(math.max(math.abs(mn.x),math.abs(mx.x),math.abs(mn.y),math.abs(mx.y))+48,60,112)
        local origin=pos+Vector(0,0,math.min(28,mx.z*0.5))
        scan={pos=pos,origin=origin,radius=radius,fractions={},untilTime=now+0.55}
        local f=filter(p,target)
        for i,d in ipairs(radialDirs) do
            local tr=util.TraceLine({start=origin,endpos=origin+d*radius,mask=MASK_PLAYERSOLID,
                collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
            scan.fractions[i]=tr.StartSolid and 0 or tr.Fraction
        end
        s.radialScan=scan
    end
    local candidates={}
    local minForward=nearNarrowPortal(p,s) and 0.65 or 0.25
    for i,d in ipairs(radialDirs) do
        local forward=d:Dot(dir)
        if forward>minForward and scan.fractions[i]>0.48 then
            local left=scan.fractions[(i+10)%12+1]
            local right=scan.fractions[i%12+1]
            local score=forward*1.6+scan.fractions[i]+math.min(left,right)*0.5
            if s.radialDir then score=score+d:Dot(s.radialDir)*0.25 end
            candidates[#candidates+1]={dir=d,score=score}
        end
    end
    table.sort(candidates,function(a,b) return a.score>b.score end)
    -- Ray results are hints: validate up to three candidates with the real hull
    -- and supported ground. Never use a backward steering candidate.
    for i=1,math.min(3,#candidates) do
        local d=candidates[i].dir
        local q=groundPoint(p,pos+d*54)
        if q and math.abs(q.z-pos.z)<=p:GetStepSize()+3 then
            local duck=p:Crouching() and canDuck(p)
            local tr=passage(p,pos,q,duck,target)
            if not blocked(tr) and clearWay(p,q,target,duck) then
                s.radialDir=d; s.detour=q; s.detourUntil=now+0.65
                s.steer=q; s.duck=duck; s.stop=false; s.sprint=not duck and s.pursuitRun or false
                return true
            end
        end
    end
    return false
end

function localDetour(p,s,dir,now)
    local pos=p:GetPos()
    if s.detour and now<(s.detourUntil or 0) and not reached(pos,s.detour)
        and (s.detour-pos):Dot(dir)>0 then
        local stand=clearWay(p,s.detour)
        if stand or (canDuck(p) and clearWay(p,s.detour,nil,true)) then
            s.steer=s.detour; s.duck=not stand; s.sprint=stand and s.pursuitRun or false; return true
        end
    end
    if now<(s.nextDetourProbe or 0) then return false end
    s.nextDetourProbe=now+0.55
    local best,score,duck
    for _,off in ipairs({30,-30,55,-55,80,-80}) do
        local d=Angle(0,dir:Angle().y+off,0):Forward()
        local point=groundPoint(p,pos+d*84)
        if point then
            local stand=clearWay(p,point)
            local crouch=not stand and canDuck(p) and clearWay(p,point,nil,true)
            if stand or crouch then
                local v=math.abs(off)+(crouch and 10 or 0)
                if s.detour and now<(s.detourUntil or 0) and point:DistToSqr(s.detour)<75*75 then v=v-35 end
                if not score or v<score then best,score,duck=point,v,crouch end
            end
        end
    end
    if best then s.detour=best; s.detourUntil=now+0.9; s.steer=best; s.duck=duck or false; s.sprint=not duck and s.pursuitRun or false end
    return best~=nil
end
-- Repair only the next few ordinary nodes. A side step must have a checked
-- second leg back onto the original path; otherwise use normal avoidance.
local localRepairEnabled=CreateConVar("hs2_ai_local_repath","1",FCVAR_ARCHIVE,"Repair short blocked route segments",0,1)
local function patchThreat(p,s,now)
    return p:Team()==TEAM_HS_SURVIVOR and (s.seenUntil or 0)>now and s.lastSeen or nil
end
local function patchSafe(threat,a,b)
    return not threat or escapeSegmentSafe(a,b,threat)
end
local function patchNode(path,i)
    return path[i] and not (path.tight and path.tight[i]) and not (path.mustLand and path.mustLand[i])
end
function activeLocalPatch(s,now)
    local v=s.localPathPatch
    return v and v.path==s.path and v.index==s.pathIndex and now<v.untilTime
        and not s.doorPlan and not s.unstuck and not s.hop and not s.drop
end
function followLocalPatch(p,s,now,fast)
    local v=s.localPathPatch
    if not activeLocalPatch(s,now) then
        if v then
            if s.steer==v.point then s.steer=nil end
            s.localPathPatch=nil
        end
        return false
    end
    local pos=p:GetPos()
    local threat=patchThreat(p,s,now)
    local function abort()
        s.localPathPatch=nil; s.steer=nil; s.stop=true; s.nextThink=0
        return false
    end
    if not patchSafe(threat,pos,v.point) or not patchSafe(threat,v.point,v.rejoin) then return abort() end
    local distance=(pos-v.point):Length2D()
    if p:OnGround() and math.abs(pos.z-v.point.z)<=p:GetStepSize()+3
        and distance<=math.Clamp(p:GetVelocity():Length2D()*0.10+10,14,26) then
        if now>=(v.switchAt or 0) then
            v.switchAt=now+0.12
            local ok,duck=doorSegmentMode(p,pos,v.rejoin)
            if ok and patchSafe(threat,pos,v.rejoin) then
                s.pathIndex=v.rejoinIndex; s.way=v.rejoin; s.steer=nil; s.localPathPatch=nil
                s.detour=nil; s.detourUntil=0; s.stop=false; s.duck=duck
                s.duckUntil=duck and now+0.6 or 0; s.nextThink=0
                s.waypointDetail="local rejoin"; s.waypointDetailUntil=now+2
                return true
            elseif distance<=5 then return abort() end
        end
    end
    -- Regular revalidation is in the decision loop, not every user command.
    if not fast and now>=(v.checkAt or 0) then
        v.checkAt=now+0.25
        if not doorSegment(p,pos,v.point,v.duck) then return abort() end
    end
    s.way=v.path[v.index]; s.steer=v.point; s.stop=false; s.duck=v.duck
    s.duckUntil=v.duck and now+0.5 or 0
    s.sprint=not v.duck and s.pursuitRun or false; s.moveIntent=now+1
    return true
end
function tryLocalRepath(p,s,now)
    if not localRepairEnabled:GetBool() or s.doorPlan or s.hop or s.drop or s.unstuck
        or not p:OnGround() or nearNarrowPortal(p,s) or now<(s.localPatchAt or 0) then return false end
    local path,i=s.path,s.pathIndex
    if not path or not i or not patchNode(path,i) or not patchNode(path,i+1) then return false end
    local pos=p:GetPos(); local q=path[i]
    if (q-pos):Length2D()>150 or math.abs(q.z-pos.z)>p:GetStepSize()+3 then return false end
    s.localPatchAt=now+0.6+(p:EntIndex()%4)*0.04
    local step=p:GetStepSize()+3
    local threat=patchThreat(p,s,now)
    local dir=q-pos; dir.z=0
    if dir:Length2D()<8 then dir=path[i+1]-pos; dir.z=0 end
    if dir:Length2D()<8 then return false end
    dir:Normalize()
    local last=i
    for j=i+1,math.min(#path,i+3) do
        if not patchNode(path,j) or math.abs(path[j].z-path[j-1].z)>step
            or math.abs(path[j].z-pos.z)>step or (path[j]-pos):Length2D()>180 then break end
        last=j
    end
    -- First try rejoining directly. Never select a point behind the approach.
    for j=last,i+1,-1 do
        local dest=path[j]
        if (dest-pos):Dot(dir)>12 and patchSafe(threat,pos,dest) then
            local ok,duck=doorSegmentMode(p,pos,dest)
            if ok then
                s.pathIndex=j; s.way=dest; s.steer=nil; s.stop=false; s.duck=duck
                s.duckUntil=duck and now+0.6 or 0; s.detour=nil; s.detourUntil=0
                s.waypointDetail="local shortcut"; s.waypointDetailUntil=now+2
                return true
            end
        end
    end
    if last==i then return false end
    local rejoin=path[i+1]
    if (rejoin-pos):Dot(dir)<0 then return false end
    local mn,mx=hullFor(p,false)
    local side=Vector(-dir.y,dir.x,0)
    local width=math.Clamp(math.max(math.abs(mn.x),math.abs(mn.y),math.abs(mx.x),math.abs(mx.y))+32,48,80)
    for _,forward in ipairs({28,64}) do
        for _,sign in ipairs({1,-1}) do
            local sidePoint=groundPoint(p,pos+dir*forward+side*width*sign)
            if sidePoint and math.abs(sidePoint.z-pos.z)<=step and (sidePoint-pos):Length2D()>20
                and patchSafe(threat,pos,sidePoint) and patchSafe(threat,sidePoint,rejoin) then
                local ok,duck=doorSegmentMode(p,pos,sidePoint)
                if ok then
                    local exit=doorSegmentMode(p,sidePoint,rejoin)
                    if exit then
                        s.localPathPatch={path=path,index=i,point=sidePoint,rejoin=rejoin,rejoinIndex=i+1,
                            duck=duck,untilTime=now+1.6,checkAt=now+0.25}
                        s.steer=sidePoint; s.duck=duck; s.duckUntil=duck and now+0.6 or 0
                        s.stop=false; s.sprint=not duck and s.pursuitRun or false; s.detour=nil; s.detourUntil=0; s.moveIntent=now+1
                        s.waypointDetail="local bypass"; s.waypointDetailUntil=now+2
                        return true
                    end
                end
            end
        end
    end
    return false
end

function failRoute(p,s,now)
    directorRouteFailed(s,now)
    local a,b=nearest(p:GetPos()),s.way and nearest(s.way)
    local pair=s.path and s.path.portalPairs and s.path.portalPairs[s.pathIndex or 1]
    if pair and navValid(pair.from) and navValid(pair.to) then a,b=pair.from,pair.to end
    if navValid(a) and navValid(b) and a:GetID()~=b:GetID() then
        s.badEdges=s.badEdges or {}; s.badEdges[tostring(a:GetID())..":"..tostring(b:GetID())]=now+10
    end
    s.badGoal=s.way or s.goal; s.badGoalUntil=now+8
    s.path=nil; s.pathGoal=nil; s.repathAt=0; s.pathRetryAt=0; s.roamDoorGoal=nil; s.patrol=nil; s.patrolAt=0; s.fleeGoal=nil; s.fleeAt=0; s.fleeTry=0; s.escapePlan=nil
    s.localGoal=nil; s.localAt=0; s.ritualGoal=nil; s.ritualTry=now+2
    s.lmsGoal=nil; s.lmsTry=0; s.lmsNavInfo=nil
    s.way=nil; s.steer=nil; s.sprint=false; s.lastPos=nil; s.localPathPatch=nil; clearDoorPlan(s)
end
-- Inspired by G-Bots' proactive obstruction check: look along movement
-- before waiting for a stuck event. Unlike its door-only trace, keep world
-- collision enabled so a door behind a wall cannot be selected.
function probeRouteDoor(p,s,now)
    if s.doorPlan or s.climb or s.hop or s.drop or s.unstuck or s.juke or s.attack or not s.way
        or now<(s.routeDoorAt or 0) then return false end
    s.routeDoorAt=now+0.30
    local pos=p:GetPos()
    local path,i=s.path,s.pathIndex
    local pair=path and path.portalPairs and path.portalPairs[i or 1]
    local function take(tr,dir,known)
        local e=tr.Entity
        if not isDoor(e) or (s.badDoors and (s.badDoors[e] or 0)>now) then return false end
        local passed=s.passedDoors and s.passedDoors[e]
        if doorOpen(e) and passed and passed.untilTime>now and dir:Dot(passed.dir)>0 then return false end
        -- An open leaf can obstruct a real route but must never receive E.
        if p:Team()==TEAM_HS_SURVIVOR and s.lastSeen and (s.seenUntil or 0)>now
            and not escapeSegmentSafe(pos,pos+dir*56,s.lastSeen) then return false end
        beginDoor(p,s,e,dir,tr.HitPos,now,known)
        s.doorDetail=doorOpen(e) and "door probe: open leaf" or "door probe: ahead"
        updateDoor(p,s,now)
        return true
    end
    -- A pre point may be right beside the bot even while the door blocks
    -- the post point. Check the actual planned lane across the doorway.
    if pair and (pos-pair.mid):Length2D()<=115 and math.abs(pos.z-pair.mid.z)<=p:GetStepSize()+8
        and (pos-pair.mid):Dot(pair.dir)<portalHullHalf(p,pair.dir,false)+3 then
        local dest=pair.post
        if dest and (dest-pos):Length2D()<=150 and math.abs(dest.z-pos.z)<=p:GetStepSize()+3 then
            local tr=doorHullTrace(p,pos,dest,p:Crouching())
            if take(tr,pair.dir,pair) then return true end
        end
        -- If the jamb masks the first sweep, the planner's lane can still
        -- reveal the leaf. Require a clear approach or visible handle.
        if pair.pre and pair.post then
            local tr=doorHullTrace(p,pair.pre,pair.post,p:Crouching())
            if isDoor(tr.Entity) and (doorSegmentMode(p,pos,pair.pre) or usePoint(p,tr.Entity,nil,0))
                and take(tr,pair.dir,pair) then return true end
        end
    end
    local dest=s.steer or s.way
    local dir=dest-pos; dir.z=0
    local len=dir:Length2D()
    if len<8 or math.abs(dest.z-pos.z)>p:GetStepSize()+8 then return false end
    dir:Normalize()
    local q=pos+dir*math.min(len,72); q.z=pos.z
    local tr=doorHullTrace(p,pos,q,p:Crouching())
    if not isDoor(tr.Entity) then
        -- Full-height sweep can touch the jamb before the central ray.
        -- Retain world collision; only consider a real visible door.
        local _,mx=hullFor(p,p:Crouching())
        local h=Vector(0,0,math.min(40,mx.z*0.55))
        local ray=util.TraceLine({start=pos+h,endpos=q+h,mask=MASK_PLAYERSOLID,
            collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p)})
        if isDoor(ray.Entity) and not ray.StartSolid then
            -- Convert a surface hit back to the approximate hull origin.
            ray.HitPos=Vector(ray.HitPos.x,ray.HitPos.y,pos.z)-dir*portalHullHalf(p,dir,p:Crouching())
            tr=ray
        end
    end
    return take(tr,dir,nil)
end
function navigateLocal(p,s,now)
    s.duck=false; s.doorAim=nil; s.useTarget=nil; s.stop=false
    if s.climb then return end
    if not s.way then return end
    local pos=p:GetPos()
    if probeRouteDoor(p,s,now) then return end
    if steerPortal(p,s,now) then return end
    if followLocalPatch(p,s,now,false) then return end
    -- Checked stair movement takes priority over generic prop placement,
    -- hops and drops. Stamina/run intent remains owned by the normal mode.
    s.stairRunUntil=0; s.stairRunWay=nil
    local stairTarget=s.attack and s.enemy or nil
    local path,index=s.path,s.pathIndex
    local mandatory=path and index and path.mustLand and path.mustLand[index]
    local tight=path and index and path.tight and path.tight[index]
    local marked=not mandatory and not tight and (stairPathPoint(s) or stairArea(s.currentArea))
    -- A door at the end of a flight is not a reason to disable stair
    -- movement along the entire preceding flight.
    if not mandatory and not tight and (marked or math.abs(s.way.z-pos.z)>5) and not s.doorPlan then
        local q=stairWalkTarget(p,s.way,false,stairTarget,marked)
        local duck=false
        if not q and canDuck(p) then q=stairWalkTarget(p,s.way,true,stairTarget,marked); duck=q~=nil end
        if q then
            s.steer=q; s.duck=duck; s.duckUntil=duck and now+0.5 or 0
            s.stop=false; s.sprint=not duck and s.pursuitRun or false; s.stairUntil=now+0.6
            s.stairRunUntil=not duck and now+0.45 or 0; s.stairRunWay=s.way
            s.detour=nil; s.detourUntil=0; s.door=nil; s.moveIntent=now+1
            s.waypointDetail=duck and "stairs: duck" or s.sprint and "stairs: run" or "stairs: walk"; s.waypointDetailUntil=now+1
            return
        end
    end
    if repairActiveWaypoint(p,s,now) then
        if s.way and not marked and not nearNarrowPortal(p,s) and (beginHop(p,s,s.way,now) or beginClimb(p,s,s.way,now)) then return end
        if s.way and tryLocalRepath(p,s,now) then return end
        return
    end
    if not s.way then return end
    if followLocalPatch(p,s,now,false) then return end
    local path,index=s.path,s.pathIndex
    if path and path.mustLand and index and path.mustLand[index] and s.way==path[index]
        and s.way.z-pos.z>p:GetStepSize()+2 and beginHop(p,s,s.way,now) then return end
    if s.detour and now<(s.detourUntil or 0) and not navReached(p,s.detour,24)
        and (s.detour-pos):Dot(s.way-pos)>=0
        and (clearWay(p,s.detour) or (canDuck(p) and clearWay(p,s.detour,nil,true))) then s.steer=s.detour end
    local dest=s.steer or s.way
    local dir=dest-pos; dir.z=0
    local len=dir:Length2D()
    -- Follow a checked drop using ordinary forward movement; the player falls by gravity.
    if not marked and dest.z<pos.z-p:GetStepSize()-2 and p:OnGround() and now>=(s.dropFailedUntil or 0) then
        local q=dest
        local stand=dropWay(p,q,false)
        local crouch=not stand and canDuck(p) and dropWay(p,q,true)
        if not stand and not crouch and (len<12 or len>150 or not stepWay(p,q,false)) then
            q=localDrop(p,s,dest,now)
            if q then stand=dropWay(p,q,false); crouch=not stand and canDuck(p) and dropWay(p,q,true) end
        end
        if (stand or crouch) and not reverseElevation(p,s,q,now) then
            s.drop={goal=q,origin=pos,untilTime=now+2.0,duck=crouch or false}; s.duck=crouch or false; s.sprint=false; s.door=nil; s.moveIntent=now+2; return
        end
    end
    if len<8 then
        if math.abs(dest.z-pos.z)<=p:GetStepSize()+3 then
            -- A failed strict arrival at point-blank range is still movement intent.
            s.moveIntent=now+0.9
        end
        if math.abs(dest.z-pos.z)>p:GetStepSize()+3 then
            if not marked and beginHop(p,s,dest,now) then return end
            s.stop=true; s.moveIntent=now+1.5
        end
        return
    end
    s.moveIntent=now+0.9
    dir:Normalize()
    local look=pos+dir*math.min(len,math.Clamp(p:GetVelocity():Length2D()*0.22+42,42,110))
    look.z=pos.z+math.Clamp((dest.z-pos.z)*(look-pos):Length2D()/len,-60,60)
    local target=s.attack and s.enemy or nil
    local tr=passage(p,pos,look,false,target)
    -- Never treat a three-unit narrower hull as a passable corridor. The
    -- real pill still collides with the jamb even if that ray was clear.
    -- A supported step or the configured duck hull is the only substitute.
    local crouchFlag=NAV_MESH_CROUCH or 1
    local crouchNav=navAttr(s.currentArea,crouchFlag)
    if not crouchNav and len<105 then
        if s.steerNavWay~=s.way then
            s.steerNavWay=s.way
            s.steerNavArea=standingNavArea(s.way) or nearest(s.way)
        end
        crouchNav=navAttr(s.steerNavArea,crouchFlag)
    end
    local stairs=marked or math.abs(look.z-pos.z)>math.max(8,p:GetStepSize()*0.8)
    if stairs and not mandatory and not tight and p:OnGround() and stepWay(p,look,false,target) then
        s.door=nil; s.sprint=s.pursuitRun; s.stairUntil=now+0.6; s.duckUntil=0
        s.stairRunUntil=now+0.45; s.stairRunWay=s.way; s.steer=look; return
    end
    local holdDuck=canDuck(p) and ((s.duckUntil or 0)>now or (p:Crouching() and not fullHullRoom(p,pos,false,target)))
    if canDuck(p) and (crouchNav or blocked(tr) or holdDuck) then
        local dt=passage(p,pos,look,true,target)
        if not blocked(dt) or (not isDoor(dt.Entity) and stepWay(p,look,true,target)) then
            s.duck=true; s.duckUntil=math.max(s.duckUntil or 0,now+((crouchNav or blocked(tr)) and 1.4 or 0.0))
            if stairs then s.stairUntil=now+0.5 end
            s.sprint=false; s.door=nil; return
        end
    end
    if not blocked(tr) or (not isDoor(tr.Entity) and stepWay(p,look,false,target)) then
        s.door=nil
        if holdDuck then s.duck=true; s.sprint=false end
        if stairs then s.sprint=false; s.stairUntil=now+0.5 end
        return
    end
    s.sprint=false
    if isDoor(tr.Entity) then
        local e=tr.Entity
        -- Open leaf bypass belongs to the door controller, not a
        -- separate waypoint skip that can jump over a protected portal.
        local passed=s.passedDoors and s.passedDoors[e]
        if doorOpen(e) and passed and passed.untilTime>now and dir:Dot(passed.dir)>0 then
            -- Do not start a second interaction with the same leaf immediately.
            if localDetour(p,s,dir,now) then return end
        end
        if s.badDoors and (s.badDoors[e] or 0)>now then
            if not localDetour(p,s,dir,now) then failRoute(p,s,now) end
            return
        end
        beginDoor(p,s,e,dir,tr.HitPos,now)
        updateDoor(p,s,now)
        return
    end
    -- Low obstacles get a checked jump before radial avoidance or edge seeking.
    -- Use the actual path node rather than a lateral detour as the jump direction.
    if not marked and not nearNarrowPortal(p,s) and (beginHop(p,s,s.way,now) or beginClimb(p,s,s.way,now)) then return end
    if tryLocalRepath(p,s,now) then return end
    local path,index=s.path,s.pathIndex
    local waypoint=s.way==s.patrol or (path and index and s.way==path[index] and not (path.tight and path.tight[index]))
    local radius=normalWaypointRadius()
    if waypoint and dest==s.way and len>radius and len<=radius+90 then
        local edge=groundPoint(p,pos+dir*(len-radius+6))
        if edge then
            local clear,duck=navShortcut(p,edge)
            if clear then
                s.steer=edge; s.duck=duck
                return
            end
        end
    end
    local toward=s.way-pos; toward.z=0
    if toward:Length2D()>8 and radialAvoid(p,s,toward:GetNormalized(),now,target) then return end
    -- A flat narrow portal is not a jump obstacle. Its dedicated lane
    -- controller or door handling must solve it, otherwise replan.
    if s.detour and now<(s.detourUntil or 0) and not reached(pos,s.detour) and (s.detour-pos):Dot(dir)>0 and (clearWay(p,s.detour) or (canDuck(p) and clearWay(p,s.detour,nil,true))) then
        s.steer=s.detour; s.duck=not clearWay(p,s.detour); return
    end
    if alignRetry(p,s,now) then return end
    if localDetour(p,s,dir,now) then return end
    s.stop=true
    s.moveIntent=now+1.3
    s.blockedSince=s.blockedSince or now
    if now-s.blockedSince>2 then failRoute(p,s,now); s.blockedSince=nil end
end
-- Recovery is independent of route resets. First try normal input for a few
