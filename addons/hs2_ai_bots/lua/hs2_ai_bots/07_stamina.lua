-- HS2 AI Bots V13 | private module environment
function staminaFraction(p)
    local killer=p:Team()==TEAM_HS_KILLER
    local max=math.max(1,p:GetNWFloat("HS2_MaxStamina",cvnum(killer and "hs2_stamina_killer" or "hs2_stamina_survivor",p.HS2_MaxStamina or 100)))
    return math.Clamp((p.HS2_Stamina or p:GetNWFloat("HS2_Stamina",max))/max,0,1)
end
function beginHop(p,s,way,now)
    if s.hop or now<(s.nextJump or 0) or now<(s.hopProbeAt or 0) or s.recover or not canDuck(p) or not p:OnGround() then return false end
    if not jumpAllowed(p,now) then return false end
    s.hopProbeAt=now+0.40+(p:EntIndex()%4)*0.03
    local a=standingNavArea(p:GetPos()) or nearest(p:GetPos())
    if navAttr(a,NAV_MESH_NO_JUMP or 8) then s.jumpDetail="NAV no jump"; s.jumpProbeUntil=now+1; return false end
    local killer=p:Team()==TEAM_HS_KILLER
    local max=math.max(1,cvnum(killer and "hs2_stamina_killer" or "hs2_stamina_survivor",100))
    local drain=cvnum(killer and "hs2_sprint_drain_killer" or "hs2_sprint_drain",10)
    local cost=math.Clamp(cvnum("hs2_jump_stamina_cost",5),0,30)+drain*0.35
    if cvnum("hs2_stamina_enabled",1)~=0 and staminaFraction(p)*max<cost+max*0.12 then s.jumpDetail="jump stamina reserve"; s.jumpProbeUntil=now+1; return false end
    local landing,obstacle,onTop=probeHop(p,way)
    if not landing then s.jumpDetail="hop: "..tostring(obstacle or "unavailable"); s.jumpProbeUntil=now+1; return false end
    if reverseElevation(p,s,landing,now) then return false end
    local dir=landing-p:GetPos(); dir.z=0; dir:Normalize()
    s.hop=makeHopPlan(p,s,landing,obstacle,dir,now,onTop)
    if not s.hop then s.jumpDetail="hop: no run-up"; s.jumpProbeUntil=now+1; return false end
    s.stop=false
    s.jumpDetail=s.hop.prep and "jump run-up" or s.hop.short and "precision hop" or "planned "..math.floor(landing.z-p:GetPos().z).."u rise"
    s.nextJump=now+0.85
    s.detour=nil; s.detourUntil=0; s.duckUntil=0; s.steer=nil
    return true
end
-- Native HS2 climb/mantle fallback. Never change movement physics.
local climbEnabled=CreateConVar("hs2_ai_climb","1",FCVAR_ARCHIVE,"Use native climbing and Myers mantle",0,1)
local function climbKind(p,now)
    if not climbEnabled:GetBool() or p:Team()~=TEAM_HS_KILLER or not allowed(p)
        or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p)) then return end
    if p:GetNWFloat("HS2_ClimbSpeed",0)>0 and cvnum("hs2_pill_climb",1)~=0 and isfunction(HS2_ClimbWall) then return "wall" end
    if p:GetNWString("HS2_CharID","")=="Michael_Myers" and jumpAllowed(p,now) and (p.HS2_MyersMantleAt or 0)<=now then
        local w=p:GetActiveWeapon()
        if IsValid(w) and w:GetClass()=="weapon_halloween_knife" and (not w.GetSwingFinished or w:GetSwingFinished()<=now)
            and not IsValid(p:GetNW2Entity("HK.ActionWeapon")) and not p:GetNW2Bool("HK.Shape",false) then return "mantle" end
    end
end
local function climbHull(p,a,b)
    local mn,mx=p:GetHull()
    return util.TraceHull({start=a,endpos=b,mins=mn,maxs=mx,mask=MASK_PLAYERSOLID,
        collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p)})
end
local function climbActor(e)
    return IsValid(e) and (e:IsPlayer() or e:IsNPC() or e:IsNextBot())
end
local function climbDebug(s,now,detail)
    s.jumpDetail=detail; s.jumpProbeUntil=now+2
end
-- Match the native RMB contact range (32-unit sweep, 8-unit half hull).
-- During planning we must not turn the actual player's view.
local function climbContact(p,point,dir,kind)
    if kind=="mantle" then
        local h=Vector(0,0,20)
        local tr=util.TraceLine({start=point+h,endpos=point+h+dir*48,mask=MASK_SOLID,filter=p})
        return tr.Hit and not tr.StartSolid and math.abs(tr.HitNormal.z)<0.5 and not isDoor(tr.Entity) and not climbActor(tr.Entity)
    end
    local h=Vector(0,0,10)
    local tr=util.TraceHull({start=point+h,endpos=point+h+dir*32,
        mins=Vector(-8,-8,-8),maxs=Vector(8,8,8),filter={p,p.pk_pill_ent}})
    return tr.Hit and not tr.AllSolid and math.abs(tr.HitNormal.z)<0.5 and not isDoor(tr.Entity) and not climbActor(tr.Entity)
end
local function climbApproachClear(p,pos,q)
    if math.abs(q.z-pos.z)>p:GetStepSize()+3 or not clearWay(p,q) then return false end
    local lift=Vector(0,0,2)
    return not blocked(climbHull(p,q+lift,q+lift))
end
local function climbVerticalClear(p,base,top)
    local up=Vector(base.x,base.y,top.z)
    return not blocked(climbHull(p,base+Vector(0,0,2),up)) and not blocked(climbHull(p,up,top))
end
function beginClimb(p,s,way,now)
    if not way or s.climb or s.hop or s.drop or s.doorPlan or s.unstuck or not p:OnGround()
        or now<(s.climbProbeAt or 0) or s.recover then return false end
    local kind=climbKind(p,now)
    if not kind then return false end
    s.climbProbeAt=now+0.55
    local pos=p:GetPos(); local toward=way-pos; toward.z=0
    local len=toward:Length2D()
    if len<8 or len>240 then return false end
    toward:Normalize()
    local mn,mx=p:GetHull()
    local radius=math.max(math.abs(mn.x),math.abs(mn.y),math.abs(mx.x),math.abs(mx.y))
    local h=Vector(0,0,20)
    local wall=util.TraceLine({start=pos+h,endpos=pos+h+toward*math.min(220,len+radius),mask=MASK_SOLID,filter=filter(p)})
    if not wall.Hit or wall.StartSolid or math.abs(wall.HitNormal.z)>0.5 or isDoor(wall.Entity) or climbActor(wall.Entity) then
        climbDebug(s,now,"climb: no wall"); return false
    end
    -- Face perpendicular to the wall instead of climbing diagonally into its corner.
    local dir=-wall.HitNormal; dir.z=0
    if dir:Length2D()<0.5 then return false end
    dir:Normalize()
    if dir:Dot(toward)<0.45 then return false end
    local half=math.max(math.abs(mn.x),math.abs(mx.x))*math.abs(dir.x)
        +math.max(math.abs(mn.y),math.abs(mx.y))*math.abs(dir.y)
    local maxHeight=kind=="mantle" and 96 or 180
    -- Myers' native mantle checks exactly 18 units beyond the face.
    local beyond=kind=="mantle" and 18 or half+12
    local above=Vector(wall.HitPos.x,wall.HitPos.y,pos.z+maxHeight+4)+dir*beyond
    local floor=util.TraceLine({start=above,endpos=above-Vector(0,0,maxHeight+8),mask=MASK_SOLID,filter=filter(p)})
    if not floor.Hit or floor.StartSolid or floor.HitNormal.z<0.7 or isDoor(floor.Entity) or climbActor(floor.Entity)
        or (not wall.HitWorld and floor.Entity~=wall.Entity) then
        climbDebug(s,now,"climb: no ledge"); return false
    end
    local q=floor.HitPos; local rise=q.z-pos.z
    if rise<=p:GetStepSize()+3 or rise>maxHeight or reverseElevation(p,s,q,now) then return false end
    if way.z<q.z-24 and (way-q):Length2D()<radius then return false end
    if way.z>pos.z+p:GetStepSize()+3 and math.abs(way.z-q.z)>48 then return false end
    local top=q+Vector(0,0,4)
    if not util.IsInWorld(top) or blocked(climbHull(p,top,top)) then
        climbDebug(s,now,"climb: top blocked"); return false
    end
    -- Plan a real standing point outside the obstacle, within the native
    -- climb contact distance. No dependency on already touching the wall.
    local base
    for _,pad in ipairs({5,9,2}) do
        local seed=Vector(wall.HitPos.x,wall.HitPos.y,pos.z)-dir*(half+pad)
        local candidate=groundPoint(p,seed)
        if candidate and climbApproachClear(p,pos,candidate) and climbContact(p,candidate,dir,kind)
            and (kind~="wall" or climbVerticalClear(p,candidate,top)) then base=candidate; break end
    end
    if not base then
        climbDebug(s,now,"climb: approach blocked"); return false
    end
    local travel=(base-pos):Length2D()
    s.climb={kind=kind,origin=pos,goal=q,approach=base,dir=dir,phase="approach",
        untilTime=now+math.Clamp(travel/100+1.4,1.5,4),started=now,
        progressAt=now,bestZ=pos.z,bestDistance=travel,wall=wall.Entity,
        wallPos=IsValid(wall.Entity) and not wall.HitWorld and wall.Entity:GetPos() or nil,
        wallAng=IsValid(wall.Entity) and not wall.HitWorld and wall.Entity:GetAngles() or nil,
        riseTime=math.Clamp(rise/math.max(60,p:GetNWFloat("HS2_ClimbSpeed",100))+1.5,1.5,4.5)}
    s.way=base; s.steer=base; s.stop=false; s.sprint=false; s.attack=false; s.duck=false
    s.detour=nil; s.detourUntil=0; s.portalSteer=nil; s.localPathPatch=nil; s.duckUntil=0
    s.moveIntent=now+2; s.blockedSince=nil
    climbDebug(s,now,"climb approach")
    return true
end
local function finishClimb(p,s,now,ok)
    local c=s.climb
    s.climb=nil; s.way=nil; s.steer=nil; s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.pathRetryAt=0
    s.nextThink=0; s.stuckPos=nil; s.stuckAt=nil; s.climbProbeAt=now+(ok and 0.6 or 2.5)
    s.jumpDetail=ok and "climb landed" or "climb blocked"; s.jumpProbeUntil=now+2
    if ok and c then c.airborne=true; rememberLanding(p,s,c,now) end
end
function climbInput(p,s,cmd,now)
    local c=s.climb
    if not c then return false end
    local pos=p:GetPos()
    if not allowed(p) or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p)) or not climbEnabled:GetBool()
        or (c.kind=="wall" and (cvnum("hs2_pill_climb",1)==0 or p:GetNWFloat("HS2_ClimbSpeed",0)<=0)) then
        finishClimb(p,s,now,false); return true
    end
    if p:OnGround() and pos.z-c.origin.z>p:GetStepSize()+2 and math.abs(pos.z-c.goal.z)<12 and (pos-c.goal):Length2D()<36 then
        finishClimb(p,s,now,true); return true
    end
    if c.wallPos and (not IsValid(c.wall) or c.wall:GetPos():DistToSqr(c.wallPos)>12^2
        or math.abs(math.AngleDifference(c.wall:GetAngles().y,c.wallAng.y))>12
        or math.abs(math.AngleDifference(c.wall:GetAngles().p,c.wallAng.p))>12
        or math.abs(math.AngleDifference(c.wall:GetAngles().r,c.wallAng.r))>12) then
        finishClimb(p,s,now,false); climbDebug(s,now,"climb: obstacle moved"); return true
    end
    if pos.z>c.bestZ+5 then c.bestZ=pos.z; c.progressAt=now end
    if now>c.untilTime or (c.phase=="rise" and now-c.progressAt>0.85) then
        finishClimb(p,s,now,false); return true
    end
    local ang=Angle(0,c.dir:Angle().y,0)
    cmd:SetViewAngles(ang); p:SetEyeAngles(ang)
    if c.phase=="approach" then
        local delta=c.approach-pos; delta.z=0
        local distance=delta:Length2D()
        if distance<c.bestDistance-4 then c.bestDistance=distance; c.progressAt=now end
        if now>=(c.approachCheckAt or 0) then
            c.approachCheckAt=now+0.12
            if p:OnGround() and distance<=8 and climbContact(p,pos,c.dir,c.kind)
                and (c.kind~="wall" or climbVerticalClear(p,pos,c.goal+Vector(0,0,4))) then
                c.phase="rise"; c.untilTime=now+c.riseTime; c.progressAt=now; c.bestZ=pos.z
                s.way=c.goal; s.steer=c.goal
                climbDebug(s,now,c.kind=="wall" and "climb wall" or "native mantle")
            elseif now-c.progressAt>0.85 or not climbApproachClear(p,pos,c.approach) then
                finishClimb(p,s,now,false); climbDebug(s,now,"climb: cannot reach wall"); return true
            end
        end
        if c.phase=="approach" then
            if distance>2 then
                local relative=math.rad(math.AngleDifference(delta:Angle().y,ang.y))
                local speed=math.Clamp(distance*6,35,180)
                cmd:SetForwardMove(math.cos(relative)*speed); cmd:SetSideMove(-math.sin(relative)*speed)
                if math.cos(relative)>0.1 then cmd:AddKey(IN_FORWARD) end
            else
                -- Close the last few units rather than stop outside the contact sweep.
                cmd:SetForwardMove(45); cmd:AddKey(IN_FORWARD)
            end
            return true
        end
    end
    if c.kind=="mantle" then
        if not c.issued then c.issued=true; cmd:AddKey(IN_JUMP) end
        cmd:SetForwardMove(90); cmd:AddKey(IN_FORWARD)
        return true
    end
    if pos.z>=c.goal.z+2 then
        if c.phase~="across" then
            c.phase="across"; c.untilTime=now+1.6
            climbDebug(s,now,"climb crest")
        end
    end
    if c.phase=="rise" then
        cmd:AddKey(IN_ATTACK2); cmd:SetForwardMove(120); cmd:AddKey(IN_FORWARD)
    else
        local delta=c.goal-pos; delta.z=0
        if delta:Dot(c.dir)>4 then
            cmd:SetForwardMove(math.Clamp(delta:Length2D()*4,45,150)); cmd:AddKey(IN_FORWARD)
        end
    end
    return true
end
function manageSprint(p,s,want,danger,now)
    local fraction=staminaFraction(p)
    local killer=p:Team()==TEAM_HS_KILLER
    if cvnum("hs2_stamina_enabled",1)==0 then s.recover=false; return want end
    local trait=traits[personality(p)]
    local hot=chaseMomentum(s,now) or (s.seenUntil or 0)>now
    -- During pursuit, use the reserve rather than resting at 18-35%.
    -- Engine exhaustion and no-run effects still decide actual availability.
    local max=math.max(1,p:GetNWFloat("HS2_MaxStamina",p.HS2_MaxStamina or 100))
    local drain=math.Clamp(cvnum(killer and "hs2_sprint_drain_killer" or "hs2_sprint_drain",10),0.25,75)
    local reserve=math.Clamp(drain*0.65/max,0.07,0.25)
    local low=hot and reserve or (killer and 0.16 or math.max(0.32,trait.low))
    local high=hot and math.max(low+0.12,0.32) or (killer and 0.45 or trait.high)
    if fraction<=low then s.recover=true end
    if fraction>=high then s.recover=false end
    -- Emergency reserve only when a survivor is about to be caught.
    local emergency=not killer and danger and danger<150 and fraction>0.12
    return want and (not s.recover or emergency) and fraction>0.05
        and p:GetNWFloat("HS2_NoRunUntil",0)<=now and p:GetNWFloat("HS2_ExhUntil",0)<=now
        and (p.HS2_ExhaustedUntil or 0)<=now
end
