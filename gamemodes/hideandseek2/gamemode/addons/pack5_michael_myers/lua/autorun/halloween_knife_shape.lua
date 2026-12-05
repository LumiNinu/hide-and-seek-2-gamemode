if SERVER then AddCSLuaFile()end
local class="weapon_halloween_knife"
HalloweenKnifeShapeConfig={enter=.45,exit=.5,dash=1.5,dashRecharge=5,cooldown=8,drain=7,regen=18}
local cfg=HalloweenKnifeShapeConfig
local enterTime,exitTime=cfg.enter,cfg.exit
local function equipped(p)
 if not IsValid(p) or not p:IsPlayer() or not p:Alive() then return end
 local w=p:GetActiveWeapon();if IsValid(w) and w:GetClass()==class then return w end
end
function HalloweenKnifeShapeActive(p)return IsValid(p) and p:GetNW2Bool("HK.Shape",false)end
function HalloweenKnifeShapeHidden(p,viewer)return HalloweenKnifeShapeActive(p) and p~=viewer end
-- Shared by the actual toggle and the readiness icon; never advertise an invalid entry.
function HalloweenKnifeShapeReady(p,forced)
 local w=equipped(p)
 return w and w.GetSwingFinished and not HalloweenKnifeShapeActive(p)
  and not p:InVehicle() and not p:IsFrozen() and p:GetMoveType()==MOVETYPE_WALK
  and p:OnGround() and p:WaterLevel()<2 and p:GetNW2Float("HalloweenKnife.StunUntil",0)<=CurTime()
  and not IsValid(p:GetNW2Entity("HK.ActionWeapon")) and w:GetSwingFinished()<=CurTime()
  and (forced or HalloweenKnifeCooldownReady(p:GetNW2Float("HK.ShapeNext",0)))
  and (forced or not HalloweenKnifeHunt or HalloweenKnifeHunt.CanShape(p)) or false
end
function HalloweenKnifeShapeFacing(yaw,velocity,dt)
 if velocity:Length2DSqr()<64 then return yaw end
 local difference=math.AngleDifference(velocity:Angle().y,yaw)
 return math.NormalizeAngle(yaw+math.Clamp(difference*(1-math.exp(-12*dt)),-540*dt,540*dt))
end
if SERVER then
 resource.AddFile("materials/halloween/shape_vignette.png")
 resource.AddFile("materials/halloween/ui/shape.png")
 resource.AddFile("materials/halloween/ui/grab.png")
 resource.AddFile("materials/halloween/ui/attack_knife.png")
 resource.AddFile("materials/halloween/ui/shape_dash.png")
 resource.AddFile("models/halloween/shape_animation_rig.mdl")
 util.AddNetworkString("HK.ShapeToggle")
 HalloweenKnifeShapeSessions=HalloweenKnifeShapeSessions or {}
 local sessions=HalloweenKnifeShapeSessions
 function HalloweenKnifeEndShape(p)
  local s=sessions[p];if not s then return end;sessions[p]=nil
  if not IsValid(p)then return end
  p:SetNW2Float("HK.ShapeRecoveredAt",CurTime())
  p:SetNW2Bool("HK.Shape",false);p:SetNW2Int("HK.ShapePhase",0);p:SetNW2Float("HK.ShapeDashEnd",0);p:SetNW2Bool("HK.ShapeSprint",false)
  if HalloweenKnifeShapeUnprotect then HalloweenKnifeShapeUnprotect(p)end
  if p:GetMoveType()==MOVETYPE_FLY then p:SetMoveType(s.move)end
  p.HKShapeNext=CurTime()+(HalloweenKnifeHunt and HalloweenKnifeHunt.ShapeCooldown(p) or cfg.cooldown);p:SetNW2Float("HK.ShapeNext",p.HKShapeNext)
  p.HKShapeFallGrace=CurTime()+3
  -- Settle the eight-unit hover onto valid support, retaining horizontal momentum.
  if p:Alive() and p:GetMoveType()==MOVETYPE_WALK then
   local mins,maxs=p:GetHull()
   local tr=util.TraceHull({start=p:GetPos(),endpos=p:GetPos()-Vector(0,0,12),mins=mins,maxs=maxs,filter=p,mask=MASK_PLAYERSOLID})
   if tr.Hit and not tr.StartSolid and tr.HitNormal.z>=.7 then p:SetPos(tr.HitPos);p:SetGroundEntity(tr.Entity);p:AddFlags(FL_ONGROUND)end
  end
  if IsValid(s.weapon)then s.weapon:SetInputButtons(0);s.weapon:SetNextPrimaryFire(CurTime());s.weapon:SetNextSecondaryFire(CurTime())end
  local queued=p.HKShapeQueuedGrab;p.HKShapeQueuedGrab=nil
  if queued and queued>=CurTime()then timer.Simple(0,function()
   if IsValid(p) and p:Alive() and equipped(p)==s.weapon and HalloweenKnifeTryGrab then HalloweenKnifeTryGrab(p)end
  end)end
 end
 function HalloweenKnifeToggleShape(p,forced)
  if HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p) then return false end
  if not IsValid(p) or (not forced and not HalloweenKnifeCooldownReady(p.HKShapeNext or 0))then return false end
  if sessions[p]then
   if p:GetNW2Int("HK.ShapePhase")~=2 then return false end
   if not forced and HalloweenKnifeHunt and not HalloweenKnifeHunt.CanShape(p)then return false end
   local mins,maxs=p:GetHull()
   local room=util.TraceHull({start=p:GetPos(),endpos=p:GetPos(),mins=mins,maxs=maxs,filter=p,mask=MASK_PLAYERSOLID})
   if room.StartSolid or room.AllSolid then return false end
   p.HKShapeNext=CurTime()+.4;p:SetNW2Float("HK.ShapeNext",p.HKShapeNext)
   local drift=p:GetVelocity();drift.z=0
   p:SetNW2Vector("HK.ShapeExitDrift",drift:GetNormalized()*math.min(drift:Length2D(),90))
   p:SetNW2Int("HK.ShapePhase",3);p:SetNW2Float("HK.ShapePhaseStart",CurTime());p:SetNW2Float("HK.ShapeDashEnd",0)
   return true
  end
  local w=equipped(p)
  if not HalloweenKnifeShapeReady(p,forced) then return false end
  p.HKShapeNext=CurTime()+.4;p:SetNW2Float("HK.ShapeNext",p.HKShapeNext)
  sessions[p]={move=p:GetMoveType(),weapon=w}
  w.PendingImpact=nil;w.PendingSwingSound=nil;w:SetSwingFinished(0);w:SetQueuedLights(0);w:SetComboStep(0);w:SetInputButtons(0)
  p:SetNW2Bool("HK.Sense",false);
  p:SetNW2Int("HK.ShapePhase",1);p:SetNW2Float("HK.ShapePhaseStart",CurTime())
  p.HKShapeResource=p.HKShapeResource or {fuel=100,charges=3,regen=0,recharge=0}
  p:SetNW2Float("HK.ShapeStamina",p.HKShapeResource.fuel);p:SetNW2Int("HK.ShapeCharges",p.HKShapeResource.charges)
  p:SetNW2Bool("HK.Shape",true);p:SetMoveType(MOVETYPE_FLY);w:SetBodyYaw(p:EyeAngles().y)
  if HalloweenKnifeShapeProtect then HalloweenKnifeShapeProtect(p)end
  return true
 end
 function HalloweenKnifeShapeResourceStep(p,dt,now)
  local r=p.HKShapeResource;if not r then return end
  local active=HalloweenKnifeShapeActive(p) and p:GetNW2Int("HK.ShapePhase")==2
  local sprint=active and p:KeyDown(IN_SPEED) and p:GetVelocity():Length2D()>10 and not r.exhausted and r.fuel>0
  if sprint then r.fuel=math.max(0,r.fuel-cfg.drain*dt);r.regen=now+.5
   if r.fuel<=0 then r.exhausted=true end
  elseif now>r.regen then r.fuel=math.min(100,r.fuel+cfg.regen*dt)end
  if r.exhausted and r.fuel>=25 then r.exhausted=false end
  if HalloweenKnifeOptions.NoCooldowns:GetBool()then r.charges=3;r.recharge=now end
  if r.charges<3 and now>=r.recharge then r.charges=r.charges+1;r.recharge=now+cfg.dashRecharge end
  p:SetNW2Float("HK.ShapeStamina",r.fuel);p:SetNW2Int("HK.ShapeCharges",r.charges)
  p:SetNW2Float("HK.ShapeRecharge",r.recharge);p:SetNW2Bool("HK.ShapeSprint",sprint and not r.exhausted)
 end
 function HalloweenKnifeShapeDash(p)
  if HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p) then return false end
  if not HalloweenKnifeShapeActive(p) or p:GetNW2Int("HK.ShapePhase")~=2 then return false end
  local r=p.HKShapeResource;local now=CurTime()
  local unlimited=HalloweenKnifeOptions.NoCooldowns:GetBool()
  if not r or (not unlimited and r.charges<1) or p:GetNW2Float("HK.ShapeDashEnd")+(unlimited and 0 or .15)>now then return false end
  local dir=Angle(0,p.HKShapeCommandYaw or p:EyeAngles().y,0):Forward()
  if unlimited then r.charges=3;r.recharge=now else r.charges=r.charges-1;if r.charges==2 then r.recharge=now+cfg.dashRecharge end end
  p:SetNW2Int("HK.ShapeCharges",r.charges);p:SetNW2Float("HK.ShapeRecharge",r.recharge)
  p:SetNW2Vector("HK.ShapeDashDir",dir);p:SetNW2Float("HK.ShapeDashStart",now);p:SetNW2Float("HK.ShapeDashEnd",now+cfg.dash)
  return true
 end
 hook.Add("KeyPress","HalloweenKnife.ShapeDash",function(p,key)if key==IN_JUMP then HalloweenKnifeShapeDash(p)end end)
 hook.Remove("Think","HalloweenKnife.ShapeResources")
 timer.Create("HalloweenKnife.ShapeResources",.1,0,function()
  for _,p in ipairs(player.GetAll())do if IsValid(p)then HalloweenKnifeShapeResourceStep(p,.1,CurTime())end end
 end)
 net.Receive("HK.ShapeToggle",function(_,p)
  if HalloweenKnifeToggleShape(p)then return end
  local H=HalloweenKnifeHunt
  if not equipped(p) or not H or not H.Feedback then return end
  local allowed,reason=H.CanShape(p)
  H.Feedback(p,not allowed and (reason=="FIND DARKNESS" and "shape_light" or "shape_sight") or "ability_cooldown")
 end)
 hook.Remove("Think","HalloweenKnife.ShapeLifetime")
 timer.Create("HalloweenKnife.ShapeLifetime",.05,0,function()
  for p,s in pairs(sessions)do
   if not IsValid(p)then sessions[p]=nil
   elseif not equipped(p) or p:GetActiveWeapon()~=s.weapon or p:InVehicle() or p:IsFrozen() or p:GetMoveType()~=MOVETYPE_FLY then HalloweenKnifeEndShape(p)
   elseif HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p) then HalloweenKnifeEndShape(p)
   else
    local phase=p:GetNW2Int("HK.ShapePhase");local t=CurTime()-p:GetNW2Float("HK.ShapePhaseStart")
    if phase==1 and t>=enterTime then p:SetNW2Int("HK.ShapePhase",2)
    elseif phase==3 and t>=exitTime then HalloweenKnifeEndShape(p)end
   end
  end
 end)
 hook.Add("HalloweenKnifeStopped","HalloweenKnife.ShapeStop",HalloweenKnifeEndShape)
 hook.Add("PlayerDeath","HalloweenKnife.ShapeDeath",HalloweenKnifeEndShape)
 hook.Add("PlayerSpawn","HalloweenKnife.ShapeSpawn",HalloweenKnifeEndShape)
 hook.Add("PlayerDisconnected","HalloweenKnife.ShapeDisconnect",HalloweenKnifeEndShape)
 hook.Add("CanPlayerEnterVehicle","HalloweenKnife.ShapeVehicle",function(p)if HalloweenKnifeShapeActive(p)then return false end end)
 hook.Add("GetFallDamage","HalloweenKnife.ShapeLanding",function(p)if (p.HKShapeFallGrace or 0)>CurTime()then p.HKShapeFallGrace=nil;return 0 end end)
end
hook.Add("PlayerFootstep","HalloweenKnife.ShapeFootsteps",function(p)if HalloweenKnifeShapeActive(p)then return true end end)
hook.Add("StartCommand","HalloweenKnife.ShapeInput",function(p,c)
    if HS2_IsEmoting and HS2_IsEmoting(p) then return end
 if HalloweenKnifeShapeActive(p)then
  p.HKShapeCommandYaw=c:GetViewAngles().y
  c:SetButtons(bit.band(c:GetButtons(),bit.bnot(bit.bor(IN_ATTACK,IN_ATTACK2,IN_USE,IN_RELOAD))))
 else p.HKShapeCommandYaw=nil end
end)
-- Presentation only: collision is already at the validated exit.
function HalloweenKnifeShapePassageOffset(p)
 if not IsValid(p) or not p:GetNW2Bool("HK.Shape",false)then return vector_origin end
 local duration=p:GetNW2Float("HK.ShapePassDuration",.24)
 local t=math.Clamp((CurTime()-p:GetNW2Float("HK.ShapePassStart",-100))/math.max(duration,.01),0,1)
 local blend=t*t*t*(t*(t*6-15)+10)
 return p:GetNW2Vector("HK.ShapePassOffset",vector_origin)*(1-blend)
end
-- Cross a bounded obstacle only when there is a clear, supported exit for the whole body.
local function passageInWorld(position)
 -- util.IsInWorld is server-only; Move also runs in client prediction.
 if SERVER then return util.IsInWorld(position)end
 return not util.TraceLine({start=position,endpos=position,
  collisiongroup=COLLISION_GROUP_WORLD}).HitWorld
end
function HalloweenKnifeShapePassage(p,origin,direction)
 direction=Vector(direction.x,direction.y,0):GetNormalized()
 if direction:Length2DSqr()<.5 then return end
 local mins,maxs=p:GetHull()
 local padding=Vector(4,4,0)
 local function sweep(a,b,padded)
  return util.TraceHull({start=a,endpos=b,mins=padded and mins-padding or mins,
   maxs=padded and maxs+padding or maxs,filter=p,mask=MASK_PLAYERSOLID,
   collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})
 end
 for distance=8,192,8 do
  local probe=origin+direction*distance
  if passageInWorld(probe) and passageInWorld(probe+Vector(0,0,maxs.z))then
   local room=sweep(probe,probe,true)
   if not room.StartSolid and not room.AllSolid and not room.Hit then
    local floor=sweep(probe,probe-Vector(0,0,72),false)
    local e=floor.Entity
    local actor=IsValid(e) and (e:IsPlayer() or e:IsNPC() or e:IsNextBot())
    if floor.Hit and not floor.StartSolid and floor.HitNormal.z>=.7 and not actor then
     local exit=floor.HitPos+Vector(0,0,8)
     local clear=sweep(floor.HitPos+Vector(0,0,.1),exit,true)
     if not clear.StartSolid and not clear.AllSolid and not clear.Hit then return exit end
    end
   end
  end
 end
end
hook.Add("Move","HalloweenKnife.ShapeFlight",function(p,mv)
 if not HalloweenKnifeShapeActive(p)then return end
 local phase=p:GetNW2Int("HK.ShapePhase",2)
 local a=Angle(0,mv:GetMoveAngles().y,0)
 local wish=a:Forward()*mv:GetForwardSpeed()+a:Right()*mv:GetSideSpeed();wish.z=0
 local dt=engine.TickInterval();local speed=p:GetNW2Bool("HK.ShapeSprint") and 320 or 210
 if phase~=2 then
  local w=equipped(p);local normal=w and (mv:KeyDown(IN_SPEED) and w.RunSpeed or w.WalkSpeed) or 160
  local progress=math.Clamp((CurTime()-p:GetNW2Float("HK.ShapePhaseStart"))/(phase==1 and enterTime or exitTime),0,1)
  speed=phase==1 and Lerp(progress,normal,210) or Lerp(progress,210,normal)
 end

 local desired=wish:LengthSqr()>1 and wish:GetNormalized()*speed or vector_origin
 local previous=mv:GetVelocity();local fallSpeed=math.min(previous.z,0);previous.z=0
 local velocity=LerpVector(1-math.exp(-9*dt),previous,desired)
 if phase==3 and wish:LengthSqr()<=1 then
  local t=math.Clamp((CurTime()-p:GetNW2Float("HK.ShapePhaseStart"))/exitTime,0,1)
  velocity=p:GetNW2Vector("HK.ShapeExitDrift",vector_origin)*(1-t)^2
 end
 local dash=p:GetNW2Float("HK.ShapeDashEnd")>CurTime()
 if dash then
  local elapsed=CurTime()-p:GetNW2Float("HK.ShapeDashStart")
  local t=math.Clamp(elapsed/cfg.dash,0,1)
  local direction=(elapsed<=dt*1.5 or previous:Length2DSqr()<64) and p:GetNW2Vector("HK.ShapeDashDir") or previous:GetNormalized()
  if wish:Length2DSqr()>1 then
   local yaw=direction:Angle().y
   local change=math.AngleDifference(wish:Angle().y,yaw)*(1-math.exp(-8*dt))
   direction=Angle(0,yaw+math.Clamp(change,-240*dt,240*dt),0):Forward()
  end
  velocity=direction*(320+440*math.sin(math.pi*t)^.45)
 end
 local origin=mv:GetOrigin();local mins,maxs=p:GetHull()
 local hover=8;local step=math.Clamp(p:GetStepSize(),0,18)
 local function trace(from,to)
  return util.TraceHull({start=from,endpos=to,mins=mins,maxs=maxs,filter=p,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})
 end
 -- A ground-bound hover: camera pitch/jump/crouch never control altitude.
 -- Sweep up/across/down for curbs; unsupported movement falls instead of freezing.
 local ground=trace(origin+Vector(0,0,.1),origin-Vector(0,0,hover+step+.1))
 local function supported(to)
  local up=trace(origin+Vector(0,0,.1),origin+Vector(0,0,step+.1))
  if up.StartSolid then return end
  local across=trace(up.HitPos,Vector(to.x,to.y,up.HitPos.z))
  if across.StartSolid or across.Hit then return end
  local floor=trace(across.HitPos,Vector(to.x,to.y,origin.z-hover-step-.1))
  if floor.StartSolid or not floor.Hit or floor.HitNormal.z<.7 then return end
  if ground.Hit and floor.HitPos.z-ground.HitPos.z>step+.1 then return end
  local air=trace(floor.HitPos+Vector(0,0,.1),floor.HitPos+Vector(0,0,hover))
  if air.StartSolid then return end
  local z=math.max(floor.HitPos.z+.1,math.Approach(origin.z,air.HitPos.z,100*dt))
  return Vector(to.x,to.y,z)
 end
 -- Substeps retain curb support; blocked motion may cross to a validated exit.
 local supportedLast=false
 local pos=origin;local steps=math.max(1,math.ceil(velocity:Length()*dt/8))
 for i=1,steps do
  local candidate=supported(pos+velocity*dt/steps)
  supportedLast=candidate~=nil
  if not candidate then
   -- Keep horizontal control over an edge, but sweep the hull against walls.
   local across=trace(pos,pos+velocity*dt/steps)
   candidate=across.StartSolid and pos or across.HitPos
   if across.Hit then
    local passage
    if phase==2 and wish:Length2DSqr()>1 and CurTime()>=(p.HKShapePassageNext or 0)then
     p.HKShapePassageNext=CurTime()+.15
     passage=HalloweenKnifeShapePassage(p,across.HitPos,velocity)
    end
    if passage then
     local duration=math.Clamp(pos:Distance(passage)/600,.16,.32)
     p.HKShapePassageNext=CurTime()+duration
     if SERVER then
      p:SetNW2Vector("HK.ShapePassOffset",pos-passage)
      p:SetNW2Float("HK.ShapePassDuration",duration)
      p:SetNW2Float("HK.ShapePassStart",CurTime())
     end
     candidate=passage;supportedLast=true;fallSpeed=0
    else velocity=vector_origin end
   end
  end
  pos=candidate;origin=pos
 end
 if supportedLast then fallSpeed=0 else
  fallSpeed=math.max(fallSpeed-GetConVar("sv_gravity"):GetFloat()*dt,-1000)
  local down=trace(pos,pos+Vector(0,0,fallSpeed*dt))
  if not down.StartSolid then pos=down.HitPos end
  if down.Hit or down.StartSolid then fallSpeed=0 end
 end
 mv:SetOrigin(pos);mv:SetVelocity(Vector(velocity.x,velocity.y,fallSpeed))
 local w=equipped(p);if w and w.SetBodyYaw and w.GetBodyYaw then w:SetBodyYaw(HalloweenKnifeShapeFacing(w:GetBodyYaw(),velocity,dt))end
 return true
end)
if CLIENT then
 local wasDown=false;local typing=false;local fade=0;local shadows={}
 local menuAllowed=false;local qStarted;local qMenu=false
 local function captured(p)
  return equipped(p) and not IsValid(p:GetNW2Entity("HK.ActionWeapon"))
 end
 hook.Add("StartChat","HalloweenKnife.ShapeChat",function()typing=true end)
 hook.Add("FinishChat","HalloweenKnife.ShapeChat",function()typing=false end)
 hook.Add("PlayerBindPress","HalloweenKnife.ShapeQBind",function(p,bind,pressed,code)
  if captured(p) and (code==(HalloweenKnifeShapeKeyCode and HalloweenKnifeShapeKeyCode() or KEY_Q) or (bind=="+menu" and (not HalloweenKnifeShapeKeyCode or HalloweenKnifeShapeKeyCode()==KEY_Q) and input.IsKeyDown(KEY_Q)))then return true end
 end)
 hook.Add("SpawnMenuOpen","HalloweenKnife.ShapeMenu",function()if not menuAllowed and captured(LocalPlayer()) and (not HalloweenKnifeShapeKeyCode or HalloweenKnifeShapeKeyCode()==KEY_Q) and input.IsKeyDown(KEY_Q)then return false end end)
 hook.Add("ContextMenuOpen","HalloweenKnife.ShapeContext",function()
  if equipped(LocalPlayer()) and HalloweenKnifeShapeKeyCode and HalloweenKnifeShapeKeyCode()==KEY_C and HalloweenKnifeShapeKeyDown()then return false end
 end)
 hook.Add("Think","HalloweenKnife.ShapeQ",function()
  local p=LocalPlayer();local down=HalloweenKnifeShapeKeyDown and HalloweenKnifeShapeKeyDown() or (not HalloweenKnifeShapeKeyDown and input.IsKeyDown(KEY_Q))
  local ready=captured(p) and not typing and not gui.IsGameUIVisible() and not gui.IsConsoleVisible() and not IsValid(vgui.GetKeyboardFocus())
  local key=HalloweenKnifeShapeKeyCode and HalloweenKnifeShapeKeyCode() or KEY_Q
  if key==KEY_Q then
   if down and not wasDown and ready then qStarted=RealTime();qMenu=false end
   if down and qStarted and not qMenu and ready and RealTime()-qStarted>=.25 then
    qMenu=true;menuAllowed=true;hook.Run("OnSpawnMenuOpen");menuAllowed=false
   end
   if not down and wasDown and qStarted then
    if qMenu then hook.Run("OnSpawnMenuClose")
    elseif ready and (input.IsKeyDown(KEY_LALT) or input.IsKeyDown(KEY_RALT)) then net.Start("HK.ShapeToggle");net.SendToServer()end
    qStarted=nil;qMenu=false
   end
   if not ready and not qMenu then qStarted=nil end
  else
   if qMenu then hook.Run("OnSpawnMenuClose")end;qMenu=false;qStarted=nil
   if down and not wasDown and ready then net.Start("HK.ShapeToggle");net.SendToServer()end
  end
  wasDown=down
  local desired=HalloweenKnifeShapeActive(p) and 1 or 0
  local phase=p:GetNW2Int("HK.ShapePhase",0);local elapsed=CurTime()-p:GetNW2Float("HK.ShapePhaseStart")
  if phase==1 then desired=math.Clamp(elapsed/enterTime,0,1) elseif phase==3 then desired=1-math.Clamp(elapsed/exitTime,0,1)end
  fade=math.Approach(fade,desired,RealFrameTime()*6)
  for e in pairs(shadows)do
   local owner=IsValid(e) and (e:IsPlayer() and e or e:GetOwner())
   if not IsValid(e)then shadows[e]=nil
   elseif not HalloweenKnifeShapeActive(owner)then e:DrawShadow(true);shadows[e]=nil end
  end
  for _,q in ipairs(player.GetAll())do
   if HalloweenKnifeShapeActive(q)then q:DrawShadow(false);shadows[q]=true;local w=q:GetActiveWeapon();if IsValid(w)then w:DrawShadow(false);shadows[w]=true end
   elseif shadows[q]then q:DrawShadow(true);shadows[q]=nil end
  end
 end)
 hook.Add("PrePlayerDraw","HalloweenKnife.ShapeInvisible",function(p)if HalloweenKnifeShapeHidden(p,LocalPlayer())then return true end end)
 hook.Add("HUDDrawTargetID","HalloweenKnife.ShapeName",function()local tr=LocalPlayer():GetEyeTrace();if HalloweenKnifeShapeHidden(tr.Entity,LocalPlayer())then return true end end)
 hook.Add("RenderScreenspaceEffects","HalloweenKnife.ShapeWorld",function()
  if fade<=0 or not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(LocalPlayer(), TEAM_HS_KILLER) then return end
  DrawColorModify({["$pp_colour_addr"]=-.018*fade,["$pp_colour_addg"]=-.005*fade,["$pp_colour_addb"]=.045*fade,
   ["$pp_colour_brightness"]=-.13*fade,["$pp_colour_contrast"]=1+.05*fade,["$pp_colour_colour"]=1-.78*fade,
   ["$pp_colour_mulr"]=-.08*fade,["$pp_colour_mulg"]=-.02*fade,["$pp_colour_mulb"]=.06*fade})
  if HalloweenKnifeDrawShapeVignette then HalloweenKnifeDrawShapeVignette(fade)end
 end)
 hook.Add("HUDPaint","HalloweenKnife.ShapeHint",function()
    if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()then return end
  if HalloweenKnifeDrawHuntHUD then return end
  if not HalloweenKnifeShapeActive(LocalPlayer())then return end
  local p=LocalPlayer();local width=190;local x=ScrW()/2-width/2;local y=ScrH()-78
  draw.RoundedBox(4,x,y,width,6,Color(8,15,25,220))
  draw.RoundedBox(4,x,y,width*math.Clamp(p:GetNW2Float("HK.ShapeStamina",100)/100,0,1),6,Color(235,235,235,220))
  for i=1,3 do local ready=i<=p:GetNW2Int("HK.ShapeCharges",3)
   draw.RoundedBox(3,ScrW()/2-43+(i-1)*30,y-14,26,5,ready and Color(245,245,245) or Color(55,55,55))
  end
  draw.SimpleText(HS2_TR("ОБЛИК  |  ","SHAPE  |  ","FORMA  |  ","FORMA  |  ")..(HalloweenKnifeShapeKeyName and HalloweenKnifeShapeKeyName() or "Q")..HS2_TR(": выход   |   Пробел: рывок   |   Shift: бег",": Exit   |   Space: Dash   |   Shift: Sprint",": sair   |   Espaço: impulso   |   Shift: correr",": salir   |   Espacio: impulso   |   Shift: correr"),"DermaDefaultBold",ScrW()/2,ScrH()-48,Color(255,255,255,235),TEXT_ALIGN_CENTER)
 end)
 HalloweenKnifeShapeFade=function()return fade end
end
