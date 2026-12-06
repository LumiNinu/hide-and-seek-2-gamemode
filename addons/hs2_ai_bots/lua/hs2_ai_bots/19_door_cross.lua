-- V14: one-way crossing commitment, collision-checked steering only.
function crossProgress(d,pos) return (pos-d.entry):Dot(d.dir) end
function crossingDone(p,d)
    local pos=p:GetPos()
    local delta=pos-d.cross
    local along=delta:Dot(d.dir)
    local side=Vector(-d.dir.y,d.dir.x,0)
    if d.plane and (pos-d.plane):Dot(d.dir)<portalHullHalf(p,d.dir,p:Crouching())+3 then return false end
    return math.abs(delta.z)<24 and (delta:Length2D()<20 or (along>=-8 and along<75 and math.abs(delta:Dot(side))<25))
end
function finishDoorCross(p,s,d,now)
    local pos=p:GetPos(); local path=d.route; local idx=d.routeIndex or 1
    if path then
        -- Consume only the pair actually crossed, not other nearby doors.
        local pair=d.pair
        if pair and d.plane and (pos-d.plane):Dot(d.dir)>=portalHullHalf(p,d.dir,p:Crouching())+3 then
            while path.portalPairs and path.portalPairs[idx]==pair do idx=idx+1 end
        end
        -- Skip only near ordinary nodes behind us, never a new strict point.
        for _=1,3 do
            local q,nextQ=path[idx],path[idx+1]
            if not q or (path.tight and path.tight[idx]) or (path.mustLand and path.mustLand[idx])
                or (path.stairs and path.stairs[idx]) then break end
            if navReached(p,q,pointRadius(path,idx)) and navShortcut(p,q) then idx=idx+1
            elseif nextQ and (q-pos):Length2D()<110 and (q-pos):Dot(d.dir)<8 and navShortcut(p,nextQ) then idx=idx+1
            else break end
        end
    end
    if IsValid(d.ent) then
        s.passedDoors=s.passedDoors or setmetatable({}, {__mode="k"})
        s.passedDoors[d.ent]={untilTime=now+2.2,dir=d.dir,point=pos}
    end
    clearDoorPlan(s)
    s.detour=nil; s.detourUntil=0; s.steer=nil; s.stop=false; s.portalSteer=nil; s.portalFailure=nil
    s.roamDoorGoal=nil; s.path=path; s.pathIndex=idx; s.pathGoal=d.routeGoal
    s.way=path and path[idx] or nil
    if not s.way then
        s.path=nil; s.pathGoal=nil; s.repathAt=0
        if s.goal and not navReached(p,s.goal) and (clearWay(p,s.goal) or (canDuck(p) and clearWay(p,s.goal,nil,true))) then s.way=s.goal end
    end
    s.nextThink=0
end
local function moveAcross(s,q,duck,now)
    s.way=q; s.steer=q; s.stop=false; s.duck=duck or false; s.sprint=false
    s.doorPhase="cross"; s.doorAim=nil; s.useTarget=nil; s.doorRam=false
    s.detour=nil; s.detourUntil=0; s.stairUntil=0
    s.duckUntil=duck and now+0.65 or 0
    s.moveIntent=now+1.2
    return true
end

function tryDoorExit(p,s,d,now)
    local pos=p:GetPos()
    local function try(q)
        if not q or (q-pos):Dot(d.dir)<=8 then return false end
        if d.plane and (q-d.plane):Dot(d.dir)<portalHullHalf(p,d.dir,true)+4 then return false end
        local clear,duck=doorSegmentMode(p,pos,q)
        if not clear then return false end
        d.phase="cross"; d.cross=q; d.crossCommitted=true
        d.openPlan=nil; d.crossSteer=nil; d.button=nil
        s.doorDetail="clear doorway"
        return moveAcross(s,q,duck,now)
    end
    -- A long route may hit furniture beyond the doorway while the threshold is clear.
    return try(d.thresholdExit) or (d.cross~=d.thresholdExit and try(d.cross))
end

function recheckDoorCross(p,s,d,now)
    local door=d.ent
    if not IsValid(door) or (doorOpen(door) and not doorMoving(door)) then return false end
    local pos=p:GetPos()
    local tr=doorHullTrace(p,pos,d.cross,false)
    if tr.Entity~=door or (canDuck(p) and not blocked(doorHullTrace(p,pos,d.cross,true))) then return false end
    if d.cross~=d.thresholdExit and tryDoorExit(p,s,d,now) then return true end

    d.phase="approach"; d.cross=d.originalCross or d.cross
    d.openPlan=nil; d.crossSteer=nil; d.crossCommitted=nil; d.crossSide=nil
    d.openProbeAt=nil; d.crossScanAt=nil; d.shortExitChecked=nil
    d.directTried=nil; d.directGoal=nil; d.directGoalTried=nil; d.aligned=nil
    d.usedAt=nil; d.usedTarget=nil; d.aimTarget=nil; d.touchTried=nil; d.touchUntil=nil
    d.path=nil; d.nextUse=now+0.2
    d.forwardAt=now; d.bestProgress=nil; d.progressAt=nil; d.progressPos=nil
    s.way=nil; s.steer=nil; s.doorAim=nil; s.useTarget=nil; s.doorRam=false
    s.doorDetail="door closed across route"
    doorWait(s,doorMoving(door) and "waiting for leaf" or "realigning to reopen")
    s.nextThink=0
    return true
end

function crossDoor(p,s,d,now)
    local pos=p:GetPos(); local e=d.ent
    if recheckDoorCross(p,s,d,now) then return true end
    if not d.crossCommitted then
        if tryDoorExit(p,s,d,now) or alignDoorEntry(p,s,d) then return true end
    end
    if d.openPlan or (IsValid(e) and doorOpen(e)) then
        local result=followOpenDoor(p,s,d,now)
        if result~=nil then return result end
    end
    if crossingDone(p,d) then finishDoorCross(p,s,d,now); return false end
    s.doorPhase="cross"; s.doorAim=nil; s.useTarget=nil; s.doorRam=false
    local function usable(q)
        if not q or (q-pos):Dot(d.dir)<-5 then return false end
        return doorSegmentMode(p,pos,q)
    end

    if d.crossSteer and (d.crossSteer-pos):Length2D()>18 then
        local ok,duck=usable(d.crossSteer)
        if ok then return moveAcross(s,d.crossSteer,duck,now) end
    end
    d.crossSteer=nil
    -- Prefer a clear point immediately beyond the threshold, not a point
    -- inside the next wall. Only choose this endpoint once before commitment.
    if not d.crossCommitted and not d.shortExitChecked and d.hit and (not IsValid(e) or doorOpen(e)) then
        d.shortExitChecked=true
        local mn,mx=hullFor(p,false)
        local radius=math.max(math.abs(mn.x),math.abs(mn.y),mx.x,mx.y)
        local depth=crossProgress(d,d.hit)+2*radius+18
        if depth<crossProgress(d,d.cross)-12 then
            local side=Vector(-d.dir.y,d.dir.x,0)
            for _,off in ipairs({0,24,-24,42,-42}) do
                local q=groundPoint(p,d.entry+d.dir*depth+side*off)
                if q and (q-pos):Dot(d.dir)>20 and math.abs(q.z-pos.z)<=p:GetStepSize()+5 then
                    local valid=usable(q)
                    if valid then d.cross=q; break end
                end
            end
        end
    end
    local ok,duck=usable(d.cross)
    if ok then d.crossCommitted=true; return moveAcross(s,d.cross,duck,now) end
    -- The open leaf or the next wall can intersect the original ray. Find a
    -- short forward/lateral waypoint, retaining the original crossing plane.
    if now>=(d.crossScanAt or 0) then
        d.crossScanAt=now+0.55
        local side=Vector(-d.dir.y,d.dir.x,0)
        local remaining=math.max(24,crossProgress(d,d.cross)-crossProgress(d,pos))
        local best,bestDuck,score
        for _,forward in ipairs({math.min(remaining,64),24,0}) do
            for _,off in ipairs({0,28,-28,48,-48}) do
                if forward>0 or off~=0 then
                    local q=groundPoint(p,pos+d.dir*forward+side*off)
                    if q and math.abs(q.z-pos.z)<=p:GetStepSize()+5 then
                        local valid,crouch=usable(q)
                        if valid then
                            local v=forward*2-math.abs(off)*0.45-(crouch and 8 or 0)
                            if d.crossSide and off*d.crossSide<0 then v=v-55 end
                            if not score or v>score then best,bestDuck,score=q,crouch,v end
                        end
                    end
                end
            end
        end
        if best then
            local lateral=(best-pos):Dot(side)
            if math.abs(lateral)>10 then d.crossSide=lateral>0 and 1 or -1 end
            d.crossSteer=best; d.crossCommitted=true
            return moveAcross(s,best,bestDuck,now)
        end
    end
    -- No safe forward point: leave the recovery watchdog active instead of
    -- returning to entry or recalculating a route through the same leaf.
    s.way=d.cross; s.steer=nil; s.stop=true; s.sprint=false; s.moveIntent=now+1.3
    return true
end
