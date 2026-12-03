-- HS2 AI Bots V13 | private module environment
function localDetour(p,s,dir,now)
    local pos=p:GetPos()
    if s.detour and now<(s.detourUntil or 0) and not reached(pos,s.detour) then
        local stand=clearWay(p,s.detour)
        if stand or (canDuck(p) and clearWay(p,s.detour,nil,true)) then
            s.steer=s.detour; s.duck=not stand; s.sprint=false; return true
        end
    end
    if now<(s.nextDetourProbe or 0) then return false end
    s.nextDetourProbe=now+0.55
    local best,score,duck
    for _,off in ipairs({35,-35,65,-65,90,-90,135,-135,180}) do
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
    if best then s.detour=best; s.detourUntil=now+0.9; s.steer=best; s.duck=duck or false; s.sprint=false end
    return best~=nil
end
function failRoute(p,s,now)
    local a,b=nearest(p:GetPos()),s.way and nearest(s.way)
    if navValid(a) and navValid(b) and a:GetID()~=b:GetID() then
        s.badEdges=s.badEdges or {}; s.badEdges[tostring(a:GetID())..":"..tostring(b:GetID())]=now+10
    end
    s.badGoal=s.way or s.goal; s.badGoalUntil=now+8
    s.path=nil; s.pathGoal=nil; s.repathAt=0; s.pathRetryAt=0; s.roamDoorGoal=nil; s.patrol=nil; s.patrolAt=0; s.fleeGoal=nil; s.fleeAt=0; s.fleeTry=0; s.escapePlan=nil
    s.localGoal=nil; s.localAt=0; s.ritualGoal=nil; s.ritualTry=now+2
    s.way=nil; s.steer=nil; s.sprint=false; s.lastPos=nil; clearDoorPlan(s)
end
function navigateLocal(p,s,now)
    s.duck=false; s.doorAim=nil; s.useTarget=nil; s.stop=false
    if not s.way then return end
    local pos=p:GetPos()
    if s.detour and now<(s.detourUntil or 0) and not navReached(p,s.detour,24)
        and (s.detour-pos):Dot(s.way-pos)>=0
        and (clearWay(p,s.detour) or (canDuck(p) and clearWay(p,s.detour,nil,true))) then s.steer=s.detour end
    local dest=s.steer or s.way
    local dir=dest-pos; dir.z=0
    local len=dir:Length2D()
    -- Follow a checked drop using ordinary forward movement; the player falls by gravity.
    if dest.z<pos.z-p:GetStepSize()-2 and p:OnGround() and now>=(s.dropFailedUntil or 0) then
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
        if math.abs(dest.z-pos.z)>p:GetStepSize()+3 then
            if beginHop(p,s,dest,now) then return end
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
    if blocked(tr) and not isDoor(tr.Entity) and doorAlign:GetBool() and not nearNarrowPortal(p,s) then
        local forgiving=passage(p,pos,look,false,target,3)
        if not blocked(forgiving) then tr=forgiving end
    end
    local crouchFlag=NAV_MESH_CROUCH or 1
    local crouchNav=navAttr(s.currentArea,crouchFlag)
    if not crouchNav and len<105 then
        if s.steerNavWay~=s.way then
            s.steerNavWay=s.way
            s.steerNavArea=standingNavArea(s.way) or nearest(s.way)
        end
        crouchNav=navAttr(s.steerNavArea,crouchFlag)
    end
    local stairs=math.abs(dest.z-pos.z)>5
    local holdDuck=canDuck(p) and ((s.duckUntil or 0)>now or (p:Crouching() and not freeSpot(p,pos)))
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
        if doorOpen(e) and s.path and s.pathIndex then
            local i=s.pathIndex
            local last=math.min(#s.path,i+3)
            if s.path.tight then
                for j=i,last-1 do
                    if s.path.tight[j] then last=j; break end
                end
            end
            for j=last,i+1,-1 do
                local q=s.path[j]
                local ok,duck=navShortcut(p,q)
                if ok and (q-pos):Dot(dir)>12 then
                    s.pathIndex=j; s.way=q; s.steer=nil; s.duck=duck; s.stop=false
                    if duck then s.duckUntil=now+1.4 end
                    return
                end
            end
        end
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
    if beginHop(p,s,dest,now) then return end
    if s.detour and now<(s.detourUntil or 0) and not reached(pos,s.detour) and (clearWay(p,s.detour) or (canDuck(p) and clearWay(p,s.detour,nil,true))) then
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
