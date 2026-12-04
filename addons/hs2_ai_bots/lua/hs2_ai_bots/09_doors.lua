-- HS2 AI Bots V14 | private module environment
-- Door and gate interaction. All state belongs to this addon's bot only.
-- Map I/O is read, never fired directly. The engine receives +use/+speed.
capturedIO=setmetatable({}, {__mode="k"})
buttonCache,buttonCacheAt={},0
buttonLinksCache=setmetatable({}, {__mode="k"})
hook.Add("EntityKeyValue","HS2_StandaloneAI_MapIO",function(e,k,v)
    if not IsValid(e) or type(k)~="string" or type(v)~="string" then return end
    if string.sub(string.lower(k),1,2)~="on" then return end
    local t=capturedIO[e] or {}; capturedIO[e]=t
    t[#t+1]={key=string.lower(k),value=v}
end)
hook.Add("PostCleanupMap","HS2_StandaloneAI_DoorCache",function() buttonCacheAt=0; buttonLinksCache=setmetatable({}, {__mode="k"}) end)
function outputParts(v)
    if type(v)~="string" then return end
    -- Source BSP outputs use ESC separators; older map outputs use commas.
    local sep=string.find(v,string.char(27),1,true) and string.char(27) or ","
    local a,b=string.match(v,"^([^"..sep.."]+)"..sep.."([^"..sep.."]+)")
    if a and b then return string.Trim(a),string.lower(string.Trim(b)) end
end
function entityOutputs(e)
    local out={}
    for _,v in ipairs(capturedIO[e] or {}) do out[#out+1]=v end
    for k,v in pairs(e:GetKeyValues() or {}) do
        if type(k)=="string" and type(v)=="string" and string.sub(string.lower(k),1,2)=="on" then
            out[#out+1]={key=string.lower(k),value=v}
        end
    end
    return out
end
function outputConnects(e,door,depth,seen)
    if depth>4 or seen[e] then return false end
    seen[e]=true
    local name=door:GetName()
    if name=="" then return false end
    local relay=e:GetClass()=="logic_relay"
    for _,o in ipairs(entityOutputs(e)) do
        local usable=relay and o.key=="ontrigger" or not relay and (o.key=="onpressed" or o.key=="onin" or o.key=="onfullyopen" or o.key=="onuse" or o.key=="onposition")
        if usable then
            local dest,input=outputParts(o.value)
            if dest and string.sub(dest,1,1)~="!" then
                for _,target in ipairs(ents.FindByName(dest)) do
                    if target==door and (input=="open" or input=="openawayfrom" or input=="toggle" or input=="unlock" or input=="setposition" or input=="movetoposition" or input=="setpositionimmediate") then return true end
                    if IsValid(target) and target:GetClass()=="logic_relay" and (input=="trigger" or input=="toggle") and outputConnects(target,door,depth+1,seen) then return true end
                end
            end
        end
    end
    local kv=e:GetKeyValues() or {}
    return kv.target==name or e:GetInternalVariable("target")==name
end
function allButtons(now)
    if now>=buttonCacheAt then
        buttonCacheAt=now+10; buttonCache={}
        for _,cls in ipairs({"func_button","func_rot_button","momentary_rot_button","gmod_button"}) do
            for _,e in ipairs(ents.FindByClass(cls)) do buttonCache[#buttonCache+1]=e end
        end
    end
    return buttonCache
end
function doorMoving(e)
    if not IsValid(e) then return false end
    if e:GetClass()=="prop_door_rotating" then
        local v=tonumber((e:GetInternalVariable("m_eDoorState")))
        return v==1 or v==3 or e:GetVelocity():LengthSqr()>4
    end
    local t=tonumber((e:GetInternalVariable("m_toggle_state")))
    return t==2 or t==3 or e:GetVelocity():LengthSqr()>4
end
function doorOpen(e)
    if not IsValid(e) then return true end
    if e:GetClass()=="prop_door_rotating" then return tonumber((e:GetInternalVariable("m_eDoorState")))==2 end
    return tonumber((e:GetInternalVariable("m_toggle_state")))==0
end
function doorLocked(e)
    if not IsValid(e) then return false end
    local v=e:GetInternalVariable("m_bLocked")
    return e.HS2_BustLock or v==true or v==1
end
-- Direct use/touch are separate from linked map buttons. Spawnflags
-- are advisory here: HS2 can implement its own PlayerUse behavior.
function doorDirectMode(e)
    if not IsValid(e) or doorLocked(e) then return "locked" end
    local c=e:GetClass()
    if c=="prop_door_rotating" then return "use" end
    if (c=="func_door" or c=="func_door_rotating") and e:HasSpawnFlags(1024) and not e:HasSpawnFlags(256) then return "touch" end
    return "use"
end
function usePoint(p,e,hit,attempt)
    if not IsValid(e) then return end
    local eye=p:EyePos()
    if p:GetUseEntity()==e then
        local pt=e:NearestPoint(eye)
        if eye:DistToSqr(pt)<100^2 and eye:DistToSqr(pt)>1 then return pt end
    end
    local points={e:NearestPoint(eye),e:NearestPoint(eye-Vector(0,0,18)),e:NearestPoint(eye+Vector(0,0,12)),hit or e:WorldSpaceCenter(),e:WorldSpaceCenter()}
    for i=1,#points do
        local point=points[(i+attempt-1)%#points+1]
        if eye:DistToSqr(point)<100^2 and eye:DistToSqr(point)>1 then
            local ray=util.TraceLine({start=eye,endpos=point+(point-eye):GetNormalized()*8,mask=MASK_SOLID,filter=filter(p)})
            if ray.Entity==e and not ray.StartSolid then return ray.HitPos end
        end
    end
end
function linkedButton(p,d,now)
    if not buttonEnabled:GetBool() or not IsValid(d.ent) then return end
    local door=d.ent
    local mapped=doorLinks[door:MapCreationID()]
    local best,score
    local cache=buttonLinksCache[door]
    if not cache or cache.untilTime<=now then cache={untilTime=now+15,links={}}; buttonLinksCache[door]=cache end
    for _,e in ipairs(allButtons(now)) do
        if IsValid(e) and not d.triedButtons[e] then
            local distance=p:GetPos():Distance(e:NearestPoint(p:GetPos()))
            local manual=mapped and mapped[e:MapCreationID()]
            if not manual and distance<1200 and cache.links[e]==nil then cache.links[e]=outputConnects(e,door,0,{}) and true or false end
            if manual or (distance<1200 and cache.links[e]) then
                local v=distance-(manual and 2000 or 0)
                if not score or v<score then best,score=e,v end
            end
        end
    end
    if best then d.buttonSource="linked"; return best end
    return nearbyGateButton(p,d,now)
end
function canRam(p,s,e,now)
    if not IsValid(e) or doorOpen(e) or doorLocked(e) or doorMoving(e) or cvnum("hs2_door_bust",1)==0 or not doorRush:GetBool() or p:GetMoveType()~=MOVETYPE_WALK then return false end
    local cls=e:GetClass()
    if cls~="prop_door_rotating" and cls~="func_door_rotating" then return false end
    if HS2_InAnyPill and HS2_InAnyPill(p) and cvnum("hs2_pill_door_bust",1)==0 then return false end
    local speed=HS2_MoveTargetSpeed and HS2_MoveTargetSpeed(p,true,false) or p:GetRunSpeed()
    local threshold=HS2_KmhToU and HS2_KmhToU(cvnum("hs2_door_bust_kmh",20)) or math.huge
    return speed>=threshold and manageSprint(p,s,true,s.danger,now)
end
function nearTask(p)
    if p:Team()~=TEAM_HS_SURVIVOR or cvnum("hs2_tasks_enabled",1)==0 then return false end
    for _,t in ipairs(HS2.Tasks or {}) do
        if not t.done and isvector(t.pos) and p:GetPos():DistToSqr(t.pos)<=80*80 then return true end
    end
    return false
end
function groundPoint(p,point)
    local tr=util.TraceLine({start=point+Vector(0,0,24),endpos=point-Vector(0,0,64),mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p)})
    if tr.Hit and not tr.StartSolid and tr.HitNormal.z>0.6 then return tr.HitPos end
end
-- Choose a reachable standing position in front of a button rather than its origin inside a brush.
function buttonStand(p,e,avoid)
    local pos=p:GetPos(); local near=e:NearestPoint(pos+Vector(0,0,36)); local center=e:WorldSpaceCenter()
    local best,score,bestPath
    local mn,mx=hullFor(p,false); local radius=math.max(math.abs(mn.x),math.abs(mx.x),math.abs(mn.y),math.abs(mx.y))
    for _,base in ipairs({near,center}) do
        for i=0,7 do
            local dir=Angle(0,i*45,0):Forward()
            local q=groundPoint(p,Vector(base.x,base.y,pos.z)+dir*(radius+26))
            if not q then q=groundPoint(p,base+dir*(radius+26)-Vector(0,0,36)) end
            if q and (not avoid or (q-avoid):Length2D()>18) then
                local duck=canDuck(p) and not freeSpot(p,q)
                local hmin,hmax=hullFor(p,duck)
                local tr=util.TraceHull({start=q+Vector(0,0,1),endpos=q+Vector(0,0,1),mins=hmin,maxs=hmax,mask=MASK_PLAYERSOLID,filter=filter(p)})
                local eye=q+(p:EyePos()-pos); local point=e:NearestPoint(eye)
                local ray=util.TraceLine({start=eye,endpos=point+(point-eye):GetNormalized()*8,mask=MASK_SOLID,filter=filter(p)})
                if not blocked(tr) and ((eye:DistToSqr(point)<85^2 and ray.Entity==e) or (isButton(e) and buttonCrouchPoint(p,e,q))) then
                    local direct=clearWay(p,q) or (canDuck(p) and clearWay(p,q,nil,true))
                    local value=pos:Distance(q)+(direct and 0 or 100)
                    if not score or value<score then best,score,bestPath=q,value,direct end
                end
            end
        end
    end
    if best then return best,bestPath and {best} or nil end
end
function doorMove(p,s,point,run)
    local now=CurTime()
    local want=p:Team()==TEAM_HS_KILLER or pursuitPressure(p,s,now) or (s.roamRunUntil or 0)>now
    s.way=point; s.steer=point; s.stop=false; s.sprint=run or (want and s.doorPhase=="cross" and manageSprint(p,s,true,s.danger,now)) or false; s.duck=false
    s.pursuitRun=s.sprint
    if not run then
        local delta=point-p:GetPos(); local q=p:GetPos()+delta:GetNormalized()*math.min(delta:Length(),56)
        if canDuck(p) and blocked(passage(p,p:GetPos(),q,false)) and not blocked(passage(p,p:GetPos(),q,true)) then s.duck=true; s.duckUntil=CurTime()+1.4 end
    end
end
function alignDoorEntry(p,s,d)
    local entry=d.alignEntry
    if not entry or d.aligned or d.directTried then return false end
    local pos=p:GetPos()
    if d.plane and (pos-d.plane):Dot(d.dir)>=0 then d.aligned=true; return false end
    if (pos-entry):Dot(d.dir)<36 and not navReached(p,entry,alignRadius:GetFloat()) then
        local clear,duck=doorSegmentMode(p,pos,entry)
        if clear then
            s.doorPhase="align door"; doorMove(p,s,entry,false)
            if duck then s.duck=true; s.duckUntil=CurTime()+0.65 end
            return true
        end
    end
    d.aligned=true
    return false
end

function doorWait(s,phase)
    s.stop=true; s.sprint=false; s.attack=false; s.doorPhase=phase
end
local function doorPortal(s,hit,dir)
    local path,index=s.path,s.pathIndex
    if not path or not path.tight or not index then return end
    for i=math.max(1,index-2),math.min(#path-1,index+2) do
        if path.tight[i]=="pre" and path.tight[i+1]=="post" then
            local before,after=path[i],path[i+1]
            local middle=(before+after)*0.5
            local axis=after-before; axis.z=0
            if middle:DistToSqr(hit)<=72^2 and axis:Length2D()>1 then
                axis:Normalize()
                local pair=path.portalPairs and path.portalPairs[i]
                if pair then axis=pair.dir end
                if axis:Dot(dir)>0.1 then return before,after,axis,pair end
            end
        end
    end
end

function beginDoor(p,s,e,dir,hit,now,knownPair)
    local pos=p:GetPos()
    local before,after,axis,pair=doorPortal(s,hit,dir)
    if knownPair then
        pair=knownPair; before=pair.pre; after=pair.post; axis=pair.dir
    end
    dir=axis or dir
    -- Door controller owns this maneuver until the hull clears the threshold.
    s.portalSteer=nil; s.portalFailure=nil; s.localPathPatch=nil
    s.detour=nil; s.detourUntil=0; s.pointReject=nil; s.steer=nil
    local dist=math.Clamp(pos:Distance(hit)+110,120,240)
    local cross=groundPoint(p,pos+dir*dist) or pos+dir*dist
    local f=filter(p); f[#f+1]=e
    local mn,mx=hullFor(p,false)
    local lift=math.min(p:GetStepSize(),18)
    local test=util.TraceHull({start=pos+Vector(0,0,lift),endpos=cross+Vector(0,0,lift),mins=Vector(mn.x,mn.y,0),maxs=Vector(mx.x,mx.y,math.max(8,mx.z-lift)),mask=MASK_PLAYERSOLID,filter=f})
    if test.Hit and not test.StartSolid then
        local safe=math.max(0,dist*test.Fraction-8)
        if safe>pos:Distance(hit)+24 then cross=groundPoint(p,pos+dir*safe) or pos+dir*safe end
    end
    local bodyRadius=math.max(math.abs(mn.x),math.abs(mn.y),mx.x,mx.y)
    -- TraceHull.HitPos is the swept hull origin, not the physical door plane.
    -- Use the actual NAV portal plane whenever available, and stay on its axis.
    local plane=pair and pair.mid or hit+dir*portalHullHalf(p,dir,false)
    local clearance=portalHullHalf(p,dir,false)+12
    local thresholdExit=groundPoint(p,plane+dir*clearance)
    if after and (after-plane):Dot(dir)>=clearance then thresholdExit=after end
    if thresholdExit and (thresholdExit-pos):Dot(dir)>8 then cross=thresholdExit end
    s.doorPlan={ent=e,entry=pos,cross=cross,originalCross=cross,thresholdExit=thresholdExit,alignEntry=before,plane=plane,pair=pair,
        dir=dir,hit=hit,started=now,forwardAt=now,triedButtons={},nextUse=0,attempt=0,phase="approach"}
    s.door=e; s.doorSince=now; s.doorDetail="checking gate/door"
    -- Preserve the main route: doorway movement is temporary steering, not a new destination.
    s.doorPlan.route=s.path; s.doorPlan.routeIndex=s.pathIndex
    s.doorPlan.routeGoal=s.pathGoal
    if doorOpen(e) then s.doorPlan.phase="cross" end
end
function doorRouteMove(p,s,d,goal,now)
    local pos=p:GetPos()
    if clearWay(p,goal) or (canDuck(p) and clearWay(p,goal,nil,true)) then doorMove(p,s,goal,false); return true end
    if (d.pathAt or 0)<=now or d.path and d.pathGoal and d.pathGoal:DistToSqr(goal)>32^2 then
        if now<nextPath and not d.path then doorWait(s,"waiting for route"); return true end
        if now>=nextPath then
        nextPath=now+0.20
        local new=route(p,pos,goal,nil); if new then d.path=new; d.pathGoal=goal; d.pathIndex=1 end; d.pathAt=now+2.6
        end
    end
    if d.path then
        while d.path[d.pathIndex] and reached(pos,d.path[d.pathIndex]) do d.pathIndex=d.pathIndex+1 end
        local q=d.path[d.pathIndex]
        if q then
            if d.path[d.pathIndex+1] and (clearWay(p,d.path[d.pathIndex+1]) or (canDuck(p) and clearWay(p,d.path[d.pathIndex+1],nil,true))) then d.pathIndex=d.pathIndex+1; q=d.path[d.pathIndex] end
            if clearWay(p,q) or (canDuck(p) and clearWay(p,q,nil,true)) then doorMove(p,s,q,false); return true end
        end
    end
    local delta=goal-pos; delta.z=0
    if delta:Length2D()>8 and localDetour(p,s,delta:GetNormalized(),now) then s.way=s.steer; return true end
    return false
end
function clearDoorPlan(s)
    s.doorPlan=nil; s.door=nil; s.doorAim=nil; s.useTarget=nil; s.doorRam=false; s.doorPhase=nil
end
function updateDoor(p,s,now)
    local d=s.doorPlan
    if not d then return false end
    local e=d.ent; local pos=p:GetPos()
    s.door=IsValid(e) and e or nil; s.doorAim=nil; s.useTarget=nil; s.doorRam=false; s.attack=false; s.sprint=false; s.duck=false; s.stop=false
    -- Do not keep refreshing a failed approach forever. A real slow moving gate
    -- is still allowed the original longer wait.
    local timedOut=now-d.started>24 or (now-d.started>12 and IsValid(e) and not doorMoving(e) and not d.usedAt and not IsValid(d.button) and d.phase~="cross")
    if timedOut then
        if IsValid(e) then s.badDoors=s.badDoors or {}; s.badDoors[e]=now+12 end
        clearDoorPlan(s); failRoute(p,s,now); return false
    end
    if d.phase=="cross" or not IsValid(e) then
        d.phase="cross"
        return crossDoor(p,s,d,now)
    end
    if tryDoorExit(p,s,d,now) then return true end
    if doorOpen(e) then
        d.phase="cross"
        return crossDoor(p,s,d,now)
    end
    local ep=e:GetPos()
    local ea=e:GetAngles()
    if (d.lastDoorPos and ep:DistToSqr(d.lastDoorPos)>1) or (d.lastDoorAng and math.abs(math.AngleDifference(ea.y,d.lastDoorAng.y))>1) then d.movingUntil=now+0.65; d.motionAt=now end
    d.lastDoorPos=ep; d.lastDoorAng=ea
    if e.HS2_BustLock or (d.movingUntil or 0)>now or doorMoving(e) then doorWait(s,"opening"); return true end
    local useWait=e.stealthopen and 5 or (brushGate(e) and 1.1 or 2.8)
    if d.usedAt and now-d.usedAt<useWait then doorWait(s,"waiting for use"); return true end
    -- A pressed button may have unlocked the gate; try it normally before repeating I/O.
    if d.usedAt then
        if d.usedTarget==e then
            d.useCount=(d.useCount or 0)+1
            d.directTried=d.useCount>=2
            d.aimTarget=nil
        else d.triedButtons[d.usedTarget]=true; d.directTried=false; d.button=nil end
        d.usedAt=nil; d.usedTarget=nil; d.path=nil
    end
    if d.phase=="ram_back" or d.phase=="ram_run" then
        if not canRam(p,s,e,now) or now>(d.ramUntil or 0) then d.phase="approach"; d.ramTried=true; d.ramUntil=nil
        elseif d.phase=="ram_back" then
            s.doorPhase="run-up"
            if pos:DistToSqr(d.back)<18^2 then d.phase="ram_run" else doorMove(p,s,d.back,false); return true end
        end
        if d.phase=="ram_run" then
            s.doorPhase="sprint into door"; s.doorRam=true; s.duckUntil=0; s.stairUntil=0; s.detour=nil; s.detourUntil=0
            doorMove(p,s,d.cross,true); return true
        end
    end
    -- Open normally first, even for killers. Native ramming remains a
    -- fallback after a real failed direct interaction, not the default.
    if not d.ramTried and d.directTried and not IsValid(d.button) and canRam(p,s,e,now) then
        local v=p:GetVelocity(); v.z=0
        local threshold=HS2_KmhToU and HS2_KmhToU(cvnum("hs2_door_bust_kmh",20)) or math.huge
        if v:Dot(d.dir)>=threshold*0.85 then
            d.phase="ram_run"; d.ramUntil=now+2.5
            s.doorPhase="sprint into door"; s.doorRam=true; s.duckUntil=0; s.stairUntil=0
            s.detour=nil; s.detourUntil=0
            doorMove(p,s,d.cross,true); return true
        end
        -- Need space to accelerate. The HS2 Tick hook checks actual velocity and Shift.
        local back
        for _,distance in ipairs({120,90,64}) do
            local q=groundPoint(p,pos-d.dir*distance)
            if q and clearWay(p,q) then back=q; break end
        end
        if back then d.back=back; d.phase="ram_back"; d.ramUntil=now+4; s.doorPhase="run-up"; doorMove(p,s,back,false); return true end
        d.ramTried=true
    end
    if buttonEnabled:GetBool() and (doorLocked(e) or d.directTried or e:GetClass()=="func_movelinear" or e:GetClass()=="func_door") and not IsValid(d.button) and now>=(d.nextLinkScan or 0) then
        d.nextLinkScan=now+1.0; d.button=linkedButton(p,d,now); d.path=nil; d.buttonGoal=nil
        if IsValid(d.button) then s.doorDetail="button "..tostring(d.button:MapCreationID()).." ("..tostring(d.buttonSource)..")"
        elseif brushGate(e) then s.doorDetail="no linked/visible button" end
    end
    local target=IsValid(d.button) and d.button or e
    local point=usePoint(p,target,target==e and d.hit or nil,d.attempt or 0)
    -- If the handle is already reachable, use it before walking back
    -- toward a nominal pre-portal point in a corner.
    if target==e and not d.directTried and doorDirectMode(e)=="touch" and not d.touchTried then
        d.touchUntil=d.touchUntil or now+1.0
        if now<d.touchUntil then s.doorPhase="touch door"; doorMove(p,s,d.cross,false); return true end
        d.touchTried=true
    end
    if target==e and d.repositionProbe then
        d.repositionProbe=nil
        d.directGoal,d.path=buttonStand(p,e,pos)
        d.directGoalTried=true; d.pathIndex=1; d.pathAt=0
        d.repositionUse=d.directGoal~=nil
    end
    if target==e and d.repositionUse then
        if d.directGoal and (pos-d.directGoal):Length2D()>12 and doorRouteMove(p,s,d,d.directGoal,now) then
            s.doorPhase="reposition to door"; return true
        end
        d.repositionUse=nil; d.directGoal=nil
    end
    if target==e and not point and alignDoorEntry(p,s,d) then return true end
    if target~=e and d.buttonReposition and (not d.buttonGoal or (pos-d.buttonGoal):Length2D()>12) then point=nil end
    if point and (target~=e or (not nearTask(p) and not doorLocked(e) and not d.directTried)) then
        if p:EyePos():DistToSqr(point)<78^2 or p:GetUseEntity()==target then
            s.doorAim=point; s.useTarget=target; doorWait(s,target==e and "use door" or "use button")
            if personality(p)=="sneaky" and not s.danger and canDuck(p) then s.duck=true end
            return true
        end
    end
    if target~=e then
        if not d.buttonReposition and not point and not p:Crouching() and buttonCrouchPoint(p,target,pos) then
            doorWait(s,"crouch to button"); s.duck=true; s.duckUntil=now+0.9; return true
        end
        s.doorPhase="approach button"
        if not d.buttonGoal then
            if (d.nextButtonProbe or 0)>now then doorWait(s,"button scan cooldown"); return true end
            d.nextButtonProbe=now+0.7
            d.buttonGoal,d.path=buttonStand(p,target,d.buttonReposition); d.pathIndex=1; d.pathAt=0
        end
        if d.buttonGoal and (pos-d.buttonGoal):Length2D()>12 and doorRouteMove(p,s,d,d.buttonGoal,now) then return true end
        if d.buttonGoal and (pos-d.buttonGoal):Length2D()<=12 then d.buttonReposition=nil end
        if d.buttonGoal and (pos-d.buttonGoal):Length2D()<=12 and (d.buttonAimRetry or 0)<2 then
            d.buttonAimRetry=(d.buttonAimRetry or 0)+1; d.buttonGoal=nil; d.path=nil; doorWait(s,"adjust button aim"); return true
        end
        d.buttonAimRetry=0; d.buttonReposition=nil; d.buttonAimMoves=0
        d.triedButtons[target]=true; d.button=nil; d.buttonGoal=nil; d.path=nil
        doorWait(s,"button unreachable"); return true
    end
    if not doorLocked(e) and not d.touchTried and d.directTried then
        -- Some brush doors open by touch instead of +use. One short walking attempt.
        d.touchUntil=d.touchUntil or now+0.8
        if now<d.touchUntil then s.doorPhase="touch door"; doorMove(p,s,d.cross,false); return true end
        d.touchTried=true
    end
    if not doorLocked(e) and not d.directTried then
        s.doorPhase="approach door"
        -- Stop only once in use range. Contact-operated doors also get a chance to open.
        local q=pos+d.dir*24
        if not blocked(passage(p,pos,q,false)) or (canDuck(p) and not blocked(passage(p,pos,q,true))) then doorMove(p,s,q,false); return true end
        if point and not nearTask(p) then s.doorAim=point; s.useTarget=e; doorWait(s,"use door"); return true end
        if not d.directGoal and not d.directGoalTried then
            d.directGoalTried=true; d.directGoal,d.path=buttonStand(p,e); d.pathIndex=1; d.pathAt=0
        end
        if d.directGoal and pos:DistToSqr(d.directGoal)>16^2 and doorRouteMove(p,s,d,d.directGoal,now) then return true end
        d.directTried=true
        d.touchUntil=now+0.8
        s.doorPhase="touch door"; doorMove(p,s,d.cross,false); return true
    end
    -- Avoid toggling a failed door forever. Blacklist and return to normal pathfinding.
    if (d.attempt or 0)>12 or d.directTried or doorLocked(e) then
        s.badDoors=s.badDoors or {}; s.badDoors[e]=now+12; clearDoorPlan(s); failRoute(p,s,now); return false
    end
    doorWait(s,"waiting"); return true
end
function doorInput(p,s,cmd,now)
    local d=s.doorPlan
    if not d or d.usedAt or not s.doorAim or not IsValid(s.useTarget) or now<(d.nextUse or 0) then return end
    local target=s.useTarget
    if target==d.ent and nearTask(p) then d.nextUse=now+0.5; return end
    if d.aimTarget~=target then d.aimTarget=target; d.nextUse=now+0.04; return end
    if now<(s.doorUseCooldown or 0) then return end
    -- Recheck the actual gate, not only the aimed entity. A linked button
    -- can close an already open door just as easily as direct +use.
    if doorOpen(d.ent) then
        d.phase="cross"; s.doorAim=nil; s.useTarget=nil; s.nextThink=0; return
    end
    if doorMoving(d.ent) or (d.movingUntil or 0)>now then
        d.nextUse=now+0.2; return
    end
    if p:GetUseEntity()==target and (target~=d.ent or not doorLocked(target)) then
        cmd:AddKey(IN_USE); d.usedAt=now; d.usedTarget=target; d.nextUse=now+1; d.attempt=0
        s.doorUseCooldown=now+1
        s.doorUsedAt=now; s.doorDetail="E sent: "..target:GetClass().." #"..target:MapCreationID()
        if target~=d.ent then
            d.buttonReposition=nil; d.buttonAimMoves=0
            if d.buttonSource=="nearby unverified" and s.guessedGateAt then s.guessedGateAt[d.ent]=now+20 end
        end
    else
        d.attempt=(d.attempt or 0)+1; d.nextUse=now+0.12
        s.doorDetail="use aim "..d.attempt.."/5: "..target:GetClass()
        if d.attempt>=5 then
            if target~=d.ent then
                d.buttonGoal=nil
                if (d.buttonAimMoves or 0)<2 then
                    d.buttonAimMoves=(d.buttonAimMoves or 0)+1
                    d.buttonReposition=p:GetPos()
                    d.nextButtonProbe=0
                    s.doorDetail="reposition to button"
                else
                    d.triedButtons[target]=true; d.button=nil; d.buttonReposition=nil; d.buttonAimMoves=0
                end
            else
                -- A failed aim is not a failed E press. Try a reachable
                -- handle position before marking direct use exhausted.
                d.aimFailures=(d.aimFailures or 0)+1
                if d.aimFailures<2 then
                    -- Keep expensive position search in budgeted decide().
                    d.repositionProbe=true
                else d.directTried=true; d.nextLinkScan=0 end
            end
            d.attempt=0; d.path=nil; s.doorAim=nil; s.useTarget=nil; s.nextThink=0
        end
    end
end

linkFile="hs2_ai_bots/"..game.GetMap().."_doors.json"
function saveDoorLinks()
    file.CreateDir("hs2_ai_bots")
    local list={}
    for d,buttons in pairs(doorLinks) do for b,yes in pairs(buttons) do if yes then list[#list+1]={door=d,button=b} end end end
    file.Write(linkFile,util.TableToJSON(list,true))
end
saved=util.JSONToTable(file.Read(linkFile,"DATA") or "[]") or {}
for _,link in ipairs(saved) do
    local d,b=tonumber(link.door),tonumber(link.button)
    if d and b and d>=0 and b>=0 and d%1==0 and b%1==0 then doorLinks[d]=doorLinks[d] or {}; doorLinks[d][b]=true end
end

function fastDoorCross(p,s,now)
    local d=s.doorPlan
    if not d or s.unstuck or now<(d.fastProbeAt or 0) then return end
    local door=d.ent
    local wasBusted=IsValid(door) and door.HS2_BustLock
    if not wasBusted and (d.phase=="ram_back" or d.phase=="ram_run" or s.doorPhase=="approach button") then return end
    d.fastProbeAt=now+0.12
    if d.phase=="cross" then
        if recheckDoorCross(p,s,d,now) then return end
        -- Do not overwrite the committed steering point every input tick.
        if s.doorPhase=="align door" and navReached(p,d.alignEntry,alignRadius:GetFloat()) then
            crossDoor(p,s,d,now)
        elseif d.openPlan then
            -- Local plan may advance from side waypoint without a full brain update.
            if navReached(p,d.openPlan.points[d.openPlan.index],20) then followOpenDoor(p,s,d,now) end
        elseif crossingDone(p,d) then finishDoorCross(p,s,d,now) end
        return
    end
    if tryDoorExit(p,s,d,now) then return end
    if not IsValid(door) or doorOpen(door) then
        d.phase="cross"; crossDoor(p,s,d,now)
    end
end
