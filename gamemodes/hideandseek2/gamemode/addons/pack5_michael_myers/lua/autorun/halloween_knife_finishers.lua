if SERVER then AddCSLuaFile() end
-- Server chooses once, after the requested category passes its QTE. Author: crei.k
HalloweenKnifeExecutions={
 [4]={
  {id="backstab",name="Удар в спину",killer="hk_backstab",victim="hk_victim_backstab",duration=12},
  {id="heartstab",name="Нож в сердце",killer="hk_heartstab",victim="hk_victim_heartstab",duration=12.666667}},
 [1]={
  {id="headache",killer="hk_throat",victim="hk_victim_throat",duration=7.3},
  {id="last_whisper",killer="hk_whisper",victim="hk_victim_whisper",duration=14.9}},
 [2]={
  {id="unarmed",killer="hk_neck",victim="hk_victim_neck",duration=16},
  {id="unarmed_bl",killer="hk_unarmed_bl",victim="hk_victim_unarmed_bl",duration=17.016666},
  {id="unarmed_stealth1",killer="hk_unarmed_stealth1",victim="hk_victim_unarmed_stealth1",duration=12},
  {id="unarmed_stealth2",killer="hk_unarmed_stealth2",victim="hk_victim_unarmed_stealth2",duration=17}},
 [3]={
  {id="bloodthirst",killer="hk_bloodthirst",victim="hk_victim_bloodthirst",duration=20.333334},
  {id="slicing",killer="hk_slice",victim="hk_victim_slice",duration=16.033333},
  {id="haddonfield_fillet",killer="hk_fillet",victim="hk_victim_fillet",duration=12.666667}}
}
function HalloweenKnifePickExecution(category,weapon)
 local pool=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Pool(weapon,category) or HalloweenKnifeExecutions[category]
 if not pool then return end
 local index=math.random(1,#pool)
 return pool[index],index
end
HalloweenKnifeDownedExecutions={
 {id="downed_left",killer="hk_down_left",victim="hk_victim_down_left",duration=14.433333},
 {id="downed_right",killer="hk_down_right",victim="hk_victim_down_right",duration=11.633333}
}
local class="weapon_halloween_knife"
local function alive(p)return IsValid(p) and p:Health()>0 and (not p:IsPlayer() or p:Alive())end
local function knife(p)
 if not alive(p) or (not p:IsPlayer() and not p.HKMyersNextbot) then return end
 local w=p:GetActiveWeapon()
 if IsValid(w) and w:GetClass()==class then return w end
end
function HalloweenKnifeAction(p)
 if not IsValid(p) then return end
 if HalloweenKnifeFearReaction then local fear=HalloweenKnifeFearReaction(p);if fear then return fear end end
 if HalloweenKnifeMyersReaction then local reaction=HalloweenKnifeMyersReaction(p);if reaction then return reaction end end
 local w=p:GetNW2Entity("HK.ActionWeapon")
 if not IsValid(w) then return end
 local phase=p:GetNW2Int("HK.Phase")
 if phase==0 then return end
 local victim=p:GetNW2Bool("HK.Victim")
 local started=p:GetNW2Float("HK.Start")
 local seq,duration,loop
 if phase==4 then seq="hk_grab_enter";duration=.4666667
 elseif phase==5 then seq="hk_grab_miss";duration=1.9666667
 elseif phase==1 then
  local stab=p:GetNW2Float("HK.StabStart",-10)
  if not victim and CurTime()-stab>=0 and CurTime()-stab<1.4 then
   return {weapon=w,sequence=victim and "hk_victim_enter" or "hk_held_stab",start=stab,duration=victim and 1.2333333 or 1.4,loop=false,yaw=p:GetNW2Float("HK.Yaw"),victim=victim,phase=phase,stabbing=true}
  end
  if not victim then started=started-p:GetNW2Float("HK.EnterOffset",0)end
  duration=victim and 1.2333333 or .4666667
  if CurTime()-started<duration then seq=victim and "hk_victim_enter" or "hk_grab_enter"
  else seq=victim and "hk_victim_idle" or "hk_grab_idle";started=started+duration;duration=10.166667;loop=true end
 else
  local category=p:GetNW2Int("HK.ExecutionCategory",0);if category<1 then category=phase==3 and 2 or (p:GetNW2Bool("HK.BloodExecution",false) and 3 or 1)end
  local pool=p:GetNW2Int("HK.DownedVariant",0)>0 and HalloweenKnifeDownedExecutions or (HalloweenKnifeArsenal and HalloweenKnifeArsenal.Pool(w,category) or HalloweenKnifeExecutions[category])
  local entry=pool[p:GetNW2Int("HK.DownedVariant",0)>0 and p:GetNW2Int("HK.DownedVariant",1) or p:GetNW2Int("HK.ExecutionVariant",1)] or pool[1]
  seq=victim and entry.victim or entry.killer;duration=entry.duration
 end
 return {weapon=w,sequence=seq,start=started,duration=duration,loop=loop,yaw=p:GetNW2Float("HK.Yaw"),victim=victim,phase=phase}
end
-- Place the victim on their own ground height, following the intervening slope.
function HalloweenKnifeGrabPlacement(p,v,target)
 local mins,maxs=v:OBBMins(),v:OBBMaxs()
 if v:IsPlayer()then mins,maxs=v:GetHull()end
 local hull={GetHull=function()return mins,maxs end,GetStepSize=function()return 18 end,
  OnGround=function()return true end,GetVelocity=function()return vector_origin end}
 local pos=v:GetPos();local delta=target-pos;delta.z=0
 if delta:Length2D()>96 then return end
 local count=math.max(1,math.ceil(delta:Length2D()/4));local step=delta/count
 for _=1,count do
  local nextPos=HalloweenKnifeLungeStep(hull,pos,step,{p,v})
  local traveled=nextPos-pos;traveled.z=0
  if step:Length2D()>0.01 and traveled:Dot(step:GetNormalized())<step:Length2D()-.1 then return end
  pos=nextPos
 end
 return pos
end
local function blocksFlashlight(p)
 if not IsValid(p)then return false end
 local w=p:GetActiveWeapon()
 return IsValid(p:GetNW2Entity("HK.ActionWeapon")) or (IsValid(w) and w:GetClass()=="weapon_halloween_knife")
end
hook.Add("PlayerSwitchFlashlight","HalloweenKnife.NoFlashlight",function(p,on)
 if on and blocksFlashlight(p)then return false end
end)
if SERVER then
 hook.Add("PlayerPostThink","myers/knife/no-flashlight",function(p)
  if p:FlashlightIsOn() and blocksFlashlight(p)then p:Flashlight(false)end
 end)
end
hook.Add("StartCommand","HalloweenKnife.GrabInputLock",function(p,cmd)
 local a=HalloweenKnifeAction(p)
 if a and a.phase==7 then return end
 local stabHeld=a and not a.victim and a.phase==1 and cmd:KeyDown(IN_ATTACK)
 local menuHeld=a and not a.victim and a.phase==1 and cmd:KeyDown(IN_ATTACK2)
 if SERVER and a and not a.victim and a.phase==1 and HalloweenKnifeQTE then
  -- Read RMB before the grab lock clears attack buttons.
  local s=a.weapon.HKGrab
  if s and s.p==p then
   HalloweenKnifeQTE.SetMenu(s,menuHeld and CurTime()>=(s.stabUntil or 0))
   if stabHeld and not s.stabHeld and not menuHeld then HalloweenKnifeStab(p)end
   s.stabHeld=stabHeld
  end
 end
 if a then
  if a.victim or a.phase~=1 then cmd:ClearMovement()end
  cmd:ClearButtons()
  -- Keep the RMB signal in the outgoing user command. Server and SetupMove
  -- suppress attacks; clearing it on the client would make server hold detection fail.
  if CLIENT then cmd:SetButtons(bit.bor(menuHeld and IN_ATTACK2 or 0,stabHeld and IN_ATTACK or 0))end
 end
end)
hook.Add("SetupMove","HalloweenKnife.GrabMovementLock",function(p,mv)
    if HS2_IsEmoting and HS2_IsEmoting(p) then return end
 local a=HalloweenKnifeAction(p)
 if a and a.phase==7 then return end
 if a and a.phase==6 then mv:SetForwardSpeed(0);mv:SetSideSpeed(0);mv:SetUpSpeed(0);mv:SetButtons(0);local velocity=mv:GetVelocity();mv:SetVelocity(HalloweenKnifeKnockbackVelocity and HalloweenKnifeKnockbackVelocity(p,mv) or Vector(0,0,velocity.z));return end
 if a then if a.victim or a.phase~=1 then mv:SetForwardSpeed(0);mv:SetSideSpeed(0)end;mv:SetUpSpeed(0);mv:SetVelocity(vector_origin);mv:SetButtons(0) end
end)
-- Carry uses the killer hull only; the attached victim does not widen door clearance.
hook.Add("Move","HalloweenKnife.CarryMove",function(p,mv)
 local a=HalloweenKnifeAction(p);if not a or a.phase==6 or a.phase==7 then return end
 mv:SetVelocity(vector_origin)
 if a.phase==4 or a.phase==5 then
  local elapsed=CurTime()-a.start;local dt=engine.TickInterval()
  local step=HalloweenKnifeGrabDistance(a.phase,elapsed+dt)-HalloweenKnifeGrabDistance(a.phase,elapsed)
  local origin=mv:GetOrigin();local mins,maxs=p:GetHull()
  local direction=Angle(0,a.yaw,0):Forward()
  local count=math.max(1,math.ceil(math.abs(step)/4))
  for _=1,count do origin=HalloweenKnifeLungeStep(p,origin,direction*(math.max(0,step)/count))end
  mv:SetOrigin(origin)
  return true
 end
 if a.victim or a.phase~=1 or CurTime()-p:GetNW2Float("HK.Start")<1.25 then return true end
 local v=a.weapon:GetNW2Entity("HK.Target");if not IsValid(v)then return true end
 local ang=Angle(0,mv:GetMoveAngles().y,0)
 local wish=ang:Forward()*mv:GetForwardSpeed()+ang:Right()*mv:GetSideSpeed();wish.z=0
 local speed=wish:Length()>1 and 32 or 0;local yaw=a.yaw
 if speed>0 then yaw=math.ApproachAngle(yaw,wish:Angle().y,100*engine.TickInterval())end
 local origin=mv:GetOrigin();local nextPos=origin+wish:GetNormalized()*speed*engine.TickInterval()
 local target=nextPos+Angle(0,yaw,0):Forward()*44
 local function space(e,from,to)
  local mins,maxs=e:OBBMins(),e:OBBMaxs();if e:IsPlayer()then mins,maxs=e:GetHull()end
  -- Each actor keeps its own ground height while straddling a curb.
  local destination=Vector(to.x,to.y,from.z)
  local stepHeight=math.Clamp(p:GetStepSize(),0,18)
  local function trace(a,b)
   return util.TraceHull({start=a,endpos=b,mins=mins,maxs=maxs,filter={p,v},mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})
  end
  local start=from+Vector(0,0,.1)
  local function land(at)
   local floor=trace(at,Vector(at.x,at.y,from.z-stepHeight-.1))
   if floor.Hit and not floor.StartSolid and floor.HitNormal.z>=.7
    and floor.HitPos.z<=from.z+stepHeight+.01 and floor.HitPos.z>=from.z-stepHeight-.01 then return floor.HitPos end
  end
  local direct=trace(start,destination+Vector(0,0,.1))
  if not direct.Hit and not direct.StartSolid then
   local floor=land(direct.HitPos);if floor then return floor end
  end
  -- Sweep up, across, then down: small steps work without crossing walls or ceilings.
  if stepHeight<=0 then return end
  local up=trace(start,from+Vector(0,0,stepHeight+.1))
  if up.StartSolid then return end
  local raised=Vector(destination.x,destination.y,up.HitPos.z)
  local across=trace(up.HitPos,raised)
  if across.Hit or across.StartSolid then return end
  return land(across.HitPos)
 end
 local grounded=space(p,origin,nextPos);local victimGround=grounded and Vector(target.x,target.y,grounded.z)
 if not grounded or not victimGround then speed=0;nextPos=origin;yaw=a.yaw;target=v:GetPos()
 else nextPos=grounded;target=victimGround end
 mv:SetOrigin(nextPos)
 if SERVER then
  local session=a.weapon.HKGrab
  if session then
   session.anchor=nextPos;session.target=target;session.yaw=yaw
   v:SetPos(target);a.weapon:SetBodyYaw(yaw)
   for _,actor in ipairs({p,v})do actor:SetNW2Float("HK.Yaw",yaw);actor:SetNW2Float("HK.DragSpeed",speed);actor:SetNW2Vector("HK.DragDirection",wish:GetNormalized())end
  end
 end
 return true
end)
hook.Add("PlayerSwitchWeapon","HalloweenKnife.GrabWeaponLock",function(p)
 if IsValid(p:GetNW2Entity("HK.ActionWeapon")) and p:GetNW2Bool("HK.Victim") then return true end
 if IsValid(p:GetNW2Entity("HK.ActionWeapon")) and p:GetNW2Int("HK.Phase",0)>=2 then return true end
 if (p.HKChoiceBlock or 0)>CurTime() then return true end
end)
if SERVER then
 local function held(e)
  if not IsValid(e)then return false end
  local victim=IsValid(e.HKHeldVictim) and e.HKHeldVictim or e
  return victim:GetNW2Bool("HK.Victim",false) and IsValid(victim:GetNW2Entity("HK.ActionWeapon"))
 end
 hook.Add("EntityFireBullets","HalloweenKnife.HeldNoFire",function(e)
  if held(e) or (IsValid(e) and held(e:GetOwner()))then return false end
 end)
 hook.Add("PlayerCanPickupWeapon","HalloweenKnife.HeldWeaponPickup",function(_,weapon)
  if IsValid(weapon.HKHeldVictim)then return false end
 end)
 hook.Add("EntityTakeDamage","HalloweenKnife.HeldNoDamage",function(victim,damage)
  local attacker=damage:GetAttacker()
  if held(attacker) or (IsValid(attacker) and held(attacker:GetOwner()))then return true end
  -- Other hostile NPCs cannot damage either actor while the grab is connected.
  local action=IsValid(victim) and victim:GetNW2Entity("HK.ActionWeapon")
  local phase=IsValid(victim) and victim:GetNW2Int("HK.Phase",0) or 0
  if IsValid(action) and action:GetClass()=="weapon_halloween_knife" and phase>=1 and phase<=3
      and IsValid(attacker) and attacker ~= action:GetOwner() and (attacker:IsNPC() or attacker:IsNextBot()
      or (IsValid(attacker:GetOwner()) and (attacker:GetOwner():IsNPC() or attacker:GetOwner():IsNextBot())))then return true end
 end)
 util.AddNetworkString("HK.FinisherChoice")
 resource.AddFile("materials/halloween/ui/knife.png");resource.AddFile("materials/halloween/ui/unarmed.png")
 for _,name in ipairs(file.Find("sound/halloween/*.wav","GAME"))do resource.AddFile("sound/halloween/"..name)end
 local sessions={}
 local attempts={}
 local attackCapabilities=bit.bor(CAP_USE_WEAPONS,CAP_WEAPON_RANGE_ATTACK1,CAP_WEAPON_RANGE_ATTACK2,CAP_WEAPON_MELEE_ATTACK1,CAP_WEAPON_MELEE_ATTACK2,CAP_INNATE_RANGE_ATTACK1,CAP_INNATE_RANGE_ATTACK2,CAP_INNATE_MELEE_ATTACK1,CAP_INNATE_MELEE_ATTACK2)
 local function suspendNPC(s)
  local v=s.v;if not IsValid(v) or not v:IsNPC()then return end
  if not s.npcAttackSaved then
   s.npcAttackSaved=true;s.attackCapabilities=bit.band(v:CapabilitiesGet(),attackCapabilities)
   s.nextNPCAttack=v:GetInternalVariable("m_flNextAttack")
   local weapon=s.hiddenWeapon
   if IsValid(weapon)then
    s.nextWeaponPrimary=weapon:GetNextPrimaryFire();s.nextWeaponSecondary=weapon:GetNextSecondaryFire()
    s.weaponMove=weapon:GetMoveType();s.weaponSolid=weapon:GetSolid();s.weaponCollision=weapon:GetCollisionGroup()
    weapon.HKHeldVictim=v
    local noDrop=bit.band(v:GetSpawnFlags(),SF_NPC_NO_WEAPON_DROP)~=0
    if noDrop then v:RemoveSpawnFlags(SF_NPC_NO_WEAPON_DROP)end
    v:DropWeapon(weapon,nil,vector_origin)
    if noDrop then v:AddSpawnFlags(SF_NPC_NO_WEAPON_DROP)end
    weapon.HKHeldVictim=v;weapon:SetParent(v);weapon:SetMoveType(MOVETYPE_NONE);weapon:SetSolid(SOLID_NONE);weapon:SetNoDraw(true)
   end
  end
  v:CapabilitiesRemove(attackCapabilities)
  v:SetSaveValue("m_flNextAttack",CurTime()+1)
  -- Remove the weapon from the NPC inventory while retaining the exact entity.
  -- Merely hiding/clearing its active handle lets native AI select it again.
  if IsValid(s.hiddenWeapon)then
   s.hiddenWeapon:SetNextPrimaryFire(CurTime()+1);s.hiddenWeapon:SetNextSecondaryFire(CurTime()+1)
  end
  v:SetEnemy(NULL);v:StopMoving();v:ClearSchedule();v:SetNPCState(NPC_STATE_SCRIPT)
 end
 local function restoreNPC(s)
  local v=s.v;if not s.npcAttackSaved or not IsValid(v) or not v:IsNPC()then return end
  v:CapabilitiesAdd(s.attackCapabilities)
  if s.nextNPCAttack~=nil then v:SetSaveValue("m_flNextAttack",s.nextNPCAttack)end
  if IsValid(s.hiddenWeapon)then
   local weapon=s.hiddenWeapon;weapon.HKHeldVictim=nil;weapon:SetParent(NULL);weapon:SetPos(v:WorldSpaceCenter())
   weapon:SetMoveType(s.weaponMove);weapon:SetSolid(s.weaponSolid);weapon:SetCollisionGroup(s.weaponCollision)
   if alive(v) then
    if isfunction(v.PickupWeapon) then
     v:PickupWeapon(weapon)
    elseif isfunction(v.Give) then
     local replacement = v:Give(weapon:GetClass())
     if IsValid(replacement) then
      replacement:SetClip1(weapon:Clip1()); replacement:SetClip2(weapon:Clip2())
      replacement:SetNoDraw(s.weaponWasHidden or false)
      s.hiddenWeapon = replacement
      weapon:Remove()
     end
    end
   end
   s.hiddenWeapon:SetNextPrimaryFire(s.nextWeaponPrimary);s.hiddenWeapon:SetNextSecondaryFire(s.nextWeaponSecondary)
  end
 end
 local function clear(p,saved)
  if not IsValid(p) then return end
  p:SetNW2Int("HK.EnvID",0);p:SetNW2Entity("HK.EnvNode",NULL);p:SetNW2Float("HK.EnvHoldStart",0);p.HKEnvironmentHold=nil
  p:SetNW2Int("HK.ExecutionCategory",0);p:SetNW2Int("HK.DownedVariant",0);p:SetNW2Entity("HK.ActionWeapon",NULL);p:SetNW2Int("HK.Phase",0);p:SetNW2Float("HK.StabStart",-10);p:SetNW2Bool("HK.BloodExecution",false);p:SetNW2Int("HK.ExecutionVariant",1);p:SetNW2Float("HK.DragSpeed",0)
  if p:IsNPC() and saved and p:GetNPCState()==NPC_STATE_SCRIPT and alive(p) then p:SetNPCState(saved) end
 end
 function HalloweenKnifeRelease(w)
  local attempt=attempts[w]
  if attempt then attempts[w]=nil;clear(attempt.p);if IsValid(w)then w.HKNextGrab=CurTime()+.25 end end
  local s=sessions[w];if not s then return end
  if HalloweenKnifeVictimAudio then HalloweenKnifeVictimAudio.Stop(s)end
  sessions[w]=nil;restoreNPC(s);clear(s.p);clear(s.v,s.npcState)
  if s.savedArsenalKey and IsValid(w) then
   w:SetNW2String("HK.WeaponType", s.savedArsenalKey)
   w:SetModel(s.savedWeaponModel)
  end
  if IsValid(w)then w:SetNW2Bool("HK.RequireAttackRelease",true);w.HKAfterGrab=true end
  if HalloweenKnifeQTE then HalloweenKnifeQTE.Clear(s.p);HalloweenKnifeQTE.Clear(s.v)end
  if IsValid(s.v) and s.phase==1 then s.v:SetNW2Float("HK.GrabImmuneUntil",CurTime()+2)end
  if IsValid(s.v) and s.v:IsPlayer()then s.v:Freeze(s.wasFrozen or false)end
  if IsValid(s.v) and s.collisionGroup~=nil then
   if IsValid(s.p) and s.phase==1 and not s.dropInPlace then
    local mins,maxs=s.v:OBBMins(),s.v:OBBMaxs();if s.v:IsPlayer()then mins,maxs=s.v:GetHull()end
    local candidates={s.v:GetPos()}
    for _,radius in ipairs({48,72,96})do for i=0,7 do
     candidates[#candidates+1]=s.p:GetPos()+Angle(0,i*45,0):Forward()*radius+Vector(0,0,1)
    end end
    for _,pos in ipairs(candidates)do
     local tr=util.TraceHull({start=pos,endpos=pos,mins=mins,maxs=maxs,filter=s.v,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})
     if not tr.StartSolid and not tr.AllSolid and not tr.Hit then s.v:SetPos(pos);break end
    end
   end
   s.v:SetCollisionGroup(s.collisionGroup)
  end
  if IsValid(s.hiddenWeapon) then s.hiddenWeapon:SetNoDraw(s.weaponWasHidden) end
  if IsValid(w) then w.HKGrab=nil;w:SetNW2Entity("HK.Target",NULL);w:SetNextPrimaryFire(CurTime()+.4);w:SetNextSecondaryFire(CurTime()+.4)end
  if IsValid(s.p) then HalloweenKnifePlaySound(s.p,"halloween/neck_hands.wav",75,100,1,CHAN_AUTO,true)end
 end
 local function setPhase(s,phase)
  s.phase=phase;s.started=CurTime()
  if phase==2 or phase==3 then s.healthCeiling=s.v:Health()end
  for _,p in ipairs({s.p,s.v})do
   p:SetNW2Entity("HK.ActionWeapon",s.w);p:SetNW2Int("HK.Phase",phase);p:SetNW2Float("HK.Start",s.started)
  end
 end
 local function validVictim(v,p)
  return alive(v) and v~=p and HalloweenKnifeCanHarm(v,p) and (v:IsPlayer() or v:IsNPC()) and v:LookupBone("ValveBiped.Bip01_Pelvis")
   and v:GetNW2Float("HK.GrabImmuneUntil",0)<=CurTime()
   and v:LookupBone("ValveBiped.Bip01_Head1") and not IsValid(v:GetNW2Entity("HK.ActionWeapon"))
   and (not v:IsPlayer() or (not v:InVehicle() and not v:IsFrozen() and v:GetMoveType()==MOVETYPE_WALK and not v:HasGodMode()))
 end
 local function connectGrab(p,w,tr)
  local v=tr.Entity
  if not validVictim(v,p) or math.abs(v:GetPos().z-p:GetPos().z)>64 then return false end
  local yaw=(v:GetPos()-p:GetPos()):Angle().y;local forward=Angle(0,yaw,0):Forward();local anchor=p:GetPos();local target=anchor+forward*44
  target=Vector(target.x,target.y,p:GetPos().z)
  local s={w=w,p=p,v=v,yaw=yaw,anchor=anchor,target=target,expires=CurTime()+22,npcState=v:IsNPC() and (HalloweenKnifeReactionNPCState and HalloweenKnifeReactionNPCState(v) or v:GetNPCState()) or nil}
  s.collisionGroup=v:GetCollisionGroup()
  v:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
  local held=v.GetActiveWeapon and v:GetActiveWeapon()
  if IsValid(held)then s.hiddenWeapon=held;s.weaponWasHidden=held:GetNoDraw();held:SetNoDraw(true)end
  if v:IsPlayer()then s.wasFrozen=v:IsFrozen();v:Freeze(true)end
  sessions[w]=s;w.HKGrab=s;w:SetNW2Entity("HK.Target",v)
  if HalloweenKnifeQTE then HalloweenKnifeQTE.BeginHold(s)end
  w:SetSwingFinished(0);w:SetQueuedLights(0);w.PendingImpact=nil;w:SetBodyYaw(yaw)
  p:SetNW2Bool("HK.Victim",false);v:SetNW2Bool("HK.Victim",true)
  p:SetNW2Float("HK.Yaw",yaw);v:SetNW2Float("HK.Yaw",yaw)
  v:SetNW2Vector("HK.GrabFrom",v:GetPos())
  v:SetPos(target);v:SetLocalVelocity(vector_origin);p:SetLocalVelocity(vector_origin)
  if v:IsNPC() then suspendNPC(s)end
  if v:IsPlayer() then v:SetEyeAngles(Angle(0,yaw+180,0))end
  p:SetNW2Float("HK.EnterOffset",math.min(CurTime()-p:GetNW2Float("HK.Start"),.4666667));setPhase(s,1);HalloweenKnifePlaySound(p,"halloween/grab.wav",72,100,.8);if HalloweenKnifeVictimAudio then HalloweenKnifeVictimAudio.Hold(s)end
  return true
 end
 function HalloweenKnifeTryGrab(p)
  if HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p) then return false end
  if IsValid(p) and p:GetNW2Bool("HK.Shape") and p:GetNW2Int("HK.ShapePhase")==3 then p.HKShapeQueuedGrab=CurTime()+.45;return false end
  local w=knife(p);if not w then return false end
  if sessions[w]then if sessions[w].phase==1 then HalloweenKnifeRelease(w)end return false end
  if attempts[w] or (w.HKNextGrab or 0)>CurTime() or not w:CanBeginAttack() or w:GetSwingFinished()>CurTime() then return false end
  local now=CurTime();local aim=p:GetAimVector()
  local target=HalloweenKnifeTargetTrace(p,w.GrabReach or 90,aim,nil,w.GrabAngle or 75,true)
  if target then aim=(target.HitPos-p:GetShootPos()):GetNormalized()end
  local yaw=aim:Angle().y
  attempts[w]={p=p,started=now,aim=aim,target=target and target.Entity,checked=false}
  w.HKNextGrab=now+.4666667+1.9666667+.2;w:SetQueuedLights(0);w.PendingImpact=nil;w:SetBodyYaw(yaw)
  p:SetNW2Bool("HK.Victim",false);p:SetNW2Float("HK.DragSpeed",0);p:SetNW2Float("HK.Yaw",yaw)
  p:SetNW2Entity("HK.ActionWeapon",w);p:SetNW2Int("HK.Phase",4);p:SetNW2Float("HK.Start",now)
  p:SetLocalVelocity(vector_origin);HalloweenKnifePlaySound(w,"halloween/grab_whoosh1.wav",75,100,1,CHAN_WEAPON)
  return true
 end
 function HalloweenKnifeChoose(p,choice,verified,requestedVariant)
  local w=knife(p);local s=w and sessions[w]
  if not s or s.p~=p or s.phase~=1 then return false end
  if choice==0 then HalloweenKnifeRelease(w)return true end
  if CurTime()-s.started<.35 or CurTime()<(s.stabUntil or 0) then return false end
  if choice~=1 and choice~=2 and choice~=3 and choice~=4 then return false end
  if not p.HKMyersNextbot and HalloweenKnifeHunt and not HalloweenKnifeHunt.FinisherAllowed(p,s.v,choice)then return false end
  if not verified and HalloweenKnifeQTE then return HalloweenKnifeQTE.Start(s,choice)end
  p.HKChoiceBlock=CurTime()+.5
  if not alive(s.v) or s.v:GetPos():DistToSqr(s.target)>80^2 then HalloweenKnifeRelease(w)return false end
  s.p:SetNW2Float("HK.DragSpeed",0);s.v:SetNW2Float("HK.DragSpeed",0)
  s.executionReward=choice==3 and 45 or 20
  local execution,variant=HalloweenKnifePickExecution(choice,w)
  if p.HKMyersNextbot and requestedVariant then
   local pool=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Pool(w,choice) or HalloweenKnifeExecutions[choice]
   if pool and pool[requestedVariant] then execution=pool[requestedVariant];variant=requestedVariant end
  end
  s.execution=execution;s.executionVariant=variant
  for _,actor in ipairs({s.p,s.v})do
   actor:SetNW2Int("HK.ExecutionCategory",choice);actor:SetNW2Bool("HK.BloodExecution",choice==3);actor:SetNW2Int("HK.ExecutionVariant",variant)
  end
  local phase=choice==2 and 3 or 2
  setPhase(s,phase);s.finish=CurTime()+execution.duration;s.cues={}
  if HalloweenKnifeVictimAudio then
   HalloweenKnifeVictimAudio.Stop(s);s.cues=HalloweenKnifeVictimAudio.Cues(choice,variant,execution.duration,s.v,execution.scene)
  end
  return true
 end
 -- Downed executions stay out of normal knife/Bloodthirst random pools.
 function HalloweenKnifeFindDownedTarget(p)
  local best,dist
  for _,v in ipairs(ents.FindInSphere(p:GetPos(),90))do
   if validVictim(v,p) and math.abs(v:GetPos().z-p:GetPos().z)<24 then
    local tr=util.TraceLine({start=p:GetPos()+Vector(0,0,20),endpos=v:WorldSpaceCenter(),filter=p,mask=MASK_SOLID})
    local d=v:GetPos():DistToSqr(p:GetPos())
    if (not tr.Hit or tr.Entity==v) and (not dist or d<dist)then best=v;dist=d end
   end
  end
  return best
 end
 function HalloweenKnifeDownedExecution(p,expected)
  local w=knife(p);if not w or sessions[w] or attempts[w]then return false end
  local best=HalloweenKnifeFindDownedTarget(p)
  if not best or (expected and best~=expected)then return false end
  local yaw=p:GetNW2Float("HK.MyersReactionYaw",w:GetBodyYaw())
  local side=Angle(0,yaw,0):Right():Dot(best:GetPos()-p:GetPos())>=0 and 2 or 1
  if not connectGrab(p,w,{Entity=best})then return false end
  local s=sessions[w];local entry=HalloweenKnifeDownedExecutions[side]
  s.savedArsenalKey = w:GetNW2String("HK.WeaponType", "knife")
  s.savedWeaponModel = w:GetModel()
  w:SetNW2String("HK.WeaponType", "knife")
  w:SetModel("models/halloween/w_knife.mdl")
  s.yaw=yaw;s.execution=entry;s.executionVariant=side;s.executionReward=20
  -- Original paired clips share the fallen killer's origin and orientation.
  s.target=best:GetPos();s.anchor=p:GetPos();w:SetBodyYaw(yaw)
  for _,actor in ipairs({p,best})do actor:SetNW2Float("HK.Yaw",yaw);actor:SetNW2Int("HK.DownedVariant",side)end
  if HalloweenKnifeQTE then HalloweenKnifeQTE.Clear(p);HalloweenKnifeQTE.Clear(best)end
  setPhase(s,2);s.finish=CurTime()+entry.duration;s.cues={}
  if HalloweenKnifeVictimAudio then HalloweenKnifeVictimAudio.Stop(s);s.cues=HalloweenKnifeVictimAudio.Cues(5,side,entry.duration,best)end
  return true
 end
 function HalloweenKnifeStab(p)
  local w=knife(p);local s=w and sessions[w];local now=CurTime()
  if not s or s.p~=p or s.phase~=1 or not alive(s.v) or now-s.started<.35
      or now<(s.stabUntil or 0) or s.menuHeld then return false end
  s.stabUntil=now+1.4;s.stabImpact=now+.48
  if HalloweenKnifeQTE then HalloweenKnifeQTE.SetMenu(s,false)end
  for _,actor in ipairs({s.p,s.v})do actor:SetNW2Float("HK.StabStart",now)end
  HalloweenKnifePlaySound(p,"halloween/grab_whoosh1.wav",72,100,.7,CHAN_WEAPON)
  return true
 end
 local function stabImpact(s)
  if not s.stabImpact or CurTime()<s.stabImpact then return end
  s.stabImpact=nil
  local v,p,w=s.v,s.p,s.w
  if not alive(v) or not alive(p) or sessions[w]~=s or s.phase~=1 then return end
  -- Death hooks may release synchronously inside TakeDamageInfo. Keep the body
  -- at its held position and mark the ragdoll before damage is dispatched.
  s.dropInPlace=true
  v:SetNW2Float("HK.HeldDeathUntil",CurTime()+.5)
  v:SetNW2Float("HK.FinisherDeathUntil",CurTime()+.5)
  if HalloweenKnifeCaptureDeathPose and HalloweenKnifeDamageFor and HalloweenKnifeDamageFor(v,false)>=v:Health()then HalloweenKnifeCaptureDeathPose(s)end
  local d=DamageInfo();d:SetAttacker(p);d:SetInflictor(w);d:SetDamage(HalloweenKnifeDamageFor and HalloweenKnifeDamageFor(v,false) or 35)
  d:SetDamageType(bit.bor(DMG_SLASH,DMG_PREVENT_PHYSICS_FORCE));d:SetDamageForce(vector_origin)
  if HalloweenKnifeBlood then HalloweenKnifeBlood.Emit(v,2,1)end
  d:SetDamagePosition(v:WorldSpaceCenter());if HalloweenKnifeApplyHit then HalloweenKnifeApplyHit(v,d,false)else v:TakeDamageInfo(d)end
  HalloweenKnifePlaySound(p,"halloween/cine_knife_stab_torso_1.wav",72,100,.6,CHAN_WEAPON)
  if alive(v)then
   s.dropInPlace=false;v:SetNW2Float("HK.HeldDeathUntil",0);v:SetNW2Float("HK.FinisherDeathUntil",0)
  else HalloweenKnifeRelease(w)end
 end
 -- Legacy clients may request release, but cannot skip the held-RMB row sequence.
 net.Receive("HK.FinisherChoice",function(_,p)if net.ReadUInt(2)==0 then HalloweenKnifeChoose(p,0)end end)
 hook.Add("PlayerButtonDown","HalloweenKnife.FGrab",function(p,key)
  if key==p:GetNW2Int("HK.GrabKey",KEY_F) then HalloweenKnifeTryGrab(p)end
 end)
 hook.Add("Think","HalloweenKnife.GrabUpdate",function()
  for w,a in pairs(attempts)do
   local p=a.p
   if not IsValid(w) or not alive(p) or knife(p)~=w or p:InVehicle() then HalloweenKnifeRelease(w)
   elseif not a.checked and CurTime()-a.started>=.18 then
    -- The hand can connect throughout the reaching part of the lunge.
    local start=p:GetShootPos()
    p:LagCompensation(true)
    local target=HalloweenKnifeTargetTrace(p,w.GrabReach or 90,p:GetAimVector(),a.target,w.GrabAngle or 75,true)
    if target then
     local desired=(target.HitPos-start):Angle();local old=a.aim:Angle();local step=240*math.min(FrameTime(),.05)
     local aim=Angle(math.ApproachAngle(old.p,desired.p,step),math.ApproachAngle(old.y,desired.y,step),0)
     a.aim=aim:Forward();w:SetBodyYaw(aim.y);p:SetNW2Float("HK.Yaw",aim.y)
    end
    local tr=target or util.TraceLine({start=start,endpos=start+a.aim*(w.GrabReach or 90),filter=p,mask=MASK_SHOT})
    p:LagCompensation(false)
    if connectGrab(p,w,tr)then attempts[w]=nil
    elseif CurTime()-a.started>=.4666667 then
     a.checked=true;p:SetNW2Int("HK.Phase",5);p:SetNW2Float("HK.Start",CurTime());a.ends=CurTime()+1.9666667
    end
   elseif a.ends and CurTime()>=a.ends then HalloweenKnifeRelease(w)end
  end
  for w,s in pairs(sessions)do
   if s.environment and IsValid(s.p) and IsValid(s.v) and HalloweenKnifeEnvironment then
    HalloweenKnifeEnvironment.Tick(s);s.p:SetPos(s.anchor);s.v:SetPos(s.target)
   end
   if not IsValid(w) or not alive(s.p) or not alive(s.v) or knife(s.p)~=w
       or (s.v:IsPlayer() and s.v:InVehicle()) or s.p:GetPos():DistToSqr(s.anchor)>100^2
       or s.v:GetPos():DistToSqr(s.target)>100^2 or (s.phase==1 and CurTime()>s.expires) then HalloweenKnifeRelease(w)
   elseif HalloweenKnifeQTE and not HalloweenKnifeQTE.Update(s)then
    -- Escape cleared the session; do not reposition or execute a released victim.
   else
    s.p:SetLocalVelocity(vector_origin);s.v:SetLocalVelocity(vector_origin)
    s.p:SetPos(s.anchor);s.v:SetPos(s.target)
    if s.v:IsNPC()then
     s.v:SetAngles(Angle(0,s.yaw+180,0));suspendNPC(s)
    end
    if s.phase>1 and s.v:IsNPC()then
     s.healthCeiling=math.min(s.healthCeiling or s.v:Health(),s.v:Health())
     if s.v:Health()>s.healthCeiling then s.v:SetHealth(s.healthCeiling)end
    end
    if s.phase==1 then
     if HalloweenKnifeVictimAudio then HalloweenKnifeVictimAudio.Hold(s)end
     if HalloweenKnifeBlood and not s.environment and CurTime()-s.p:GetNW2Float("HK.Start",CurTime())>3 and CurTime()>=(s.nextMouthBlood or 0)then
      s.nextMouthBlood=CurTime()+2.2;HalloweenKnifeBlood.Emit(s.v,1,.45)
     end
     stabImpact(s)
    end
    if s.phase>1 then
     if s.phase==3 and s.v:GetNW2Int("HK.ExecutionVariant",1)==2 and HalloweenKnifeBlood
       and CurTime()-s.started>2 and CurTime()-s.started<8 and CurTime()>=(s.nextMouthBlood or 0)then
      s.nextMouthBlood=CurTime()+2.2;HalloweenKnifeBlood.Emit(s.v,1,.45)
     end
     if HalloweenKnifeVictimAudio and not s.p:GetNW2Bool("HK.VictimVoices",true)then HalloweenKnifeVictimAudio.Stop(s)end
     for _,cue in ipairs(s.cues)do if not cue.done and CurTime()-s.started>=cue.t then
      cue.done=true
      if cue.voice then
       if HalloweenKnifeVictimAudio then HalloweenKnifeVictimAudio.Play(s,cue.sound)end
      elseif not cue.vocalEffect or s.p:GetNW2Bool("HK.VictimVoices",true)then
       local source=cue.weapon and s.w or (cue.victim and s.v or s.p)
       HalloweenKnifePlaySound(source,"halloween/"..cue.sound..".wav",75,100,.8,CHAN_AUTO)
      end
      if HalloweenKnifeBlood and not s.environment then
       local kind,strength=HalloweenKnifeBlood.Cue(cue.sound)
       if cue.bloodKind then kind=cue.bloodKind;strength=1 end
       if kind then
        if string.find(cue.sound,"pull_out",1,true)then kind=s.lastBloodContact or kind end
        if kind~=1 then s.lastBloodContact=kind end
        HalloweenKnifeBlood.Emit(s.v,kind,strength)
       end
      end
     end end
     if CurTime()>=s.finish then
       local victim,attacker=s.v,s.p
       s.dropInPlace=true
       if HalloweenKnifeCaptureDeathPose then HalloweenKnifeCaptureDeathPose(s)end
      if alive(victim)then
       victim.HKExecutionReward=s.executionReward or 0
       victim:SetLocalVelocity(vector_origin)
       victim:SetNW2Float("HK.FinisherDeathUntil",CurTime()+1)
       local oldDamageMode
       if victim:IsNPC() then
        oldDamageMode = victim:GetInternalVariable("m_takedamage")
        victim:SetSaveValue("m_takedamage", 2)
       end
       local d=DamageInfo();d:SetAttacker(attacker);d:SetInflictor(w);d:SetDamage(math.max(victim:Health()*4,500))
       d:SetDamageType(bit.bor(s.phase==2 and DMG_SLASH or DMG_CLUB,DMG_PREVENT_PHYSICS_FORCE))
       d:SetDamageForce(vector_origin);d:SetDamagePosition(victim:WorldSpaceCenter());HalloweenKnifeDealDamage(victim,d)
       if alive(victim) and victim:IsNPC() then
        local health = victim:Health()
        victim:SetHealth(1)
        d:SetDamageType(bit.bor(DMG_GENERIC, DMG_PREVENT_PHYSICS_FORCE))
        d:SetDamage(math.max(health * 4, 500))
        HalloweenKnifeDealDamage(victim,d)
        if alive(victim) then victim:SetHealth(health) end
       end
       if alive(victim) then
        if oldDamageMode ~= nil then victim:SetSaveValue("m_takedamage", oldDamageMode) end
        victim.HKExecutionReward=nil;victim:SetNW2Float("HK.FinisherDeathUntil",0)
       end
      end
      HalloweenKnifeRelease(w)
     end
    end
   end
  end
 end)
 local function interrupted(p)
  for w,a in pairs(attempts)do if a.p==p then HalloweenKnifeRelease(w)end end
  for w,s in pairs(sessions)do if s.p==p or s.v==p then HalloweenKnifeRelease(w)end end
 end
 hook.Add("PlayerDeath","HalloweenKnife.GrabDeath",interrupted)
 hook.Add("PlayerSilentDeath","HalloweenKnife.GrabSilentDeath",interrupted)
 hook.Add("PlayerDisconnected","HalloweenKnife.GrabDisconnect",interrupted)
 hook.Add("EntityRemoved","HalloweenKnife.GrabRemoved",function(e)if sessions[e] or attempts[e] then HalloweenKnifeRelease(e)else interrupted(e)end end)
 hook.Add("PlayerSpawn","HalloweenKnife.GrabSpawn",interrupted)
 hook.Add("PlayerEnteredVehicle","HalloweenKnife.GrabVehicle",interrupted)
 return
end
local cinematicOrbit
local function executionOrbit(p)
 local a=HalloweenKnifeAction(p)
 if not a or (a.phase~=2 and a.phase~=3)then cinematicOrbit=nil;return end
 if not cinematicOrbit or cinematicOrbit.weapon~=a.weapon or cinematicOrbit.start~=a.start then
  local eye=p:EyeAngles()
  cinematicOrbit={weapon=a.weapon,start=a.start,angle=Angle(math.Clamp(eye.p,-65,65),eye.y,0)}
 end
 return cinematicOrbit,a
end
hook.Add("InputMouseApply","HalloweenKnife.ExecutionOrbit",function(cmd,x,y)
 local state=executionOrbit(LocalPlayer());if not state then return end
 local mode=HalloweenKnifeOptions.Camera:GetInt()
 if mode==0 then
  local yaw=GetConVar("m_yaw");local pitch=GetConVar("m_pitch");local angles=cmd:GetViewAngles()
  angles.y=math.NormalizeAngle(angles.y-x*(yaw and yaw:GetFloat() or .022))
  angles.p=math.Clamp(math.NormalizeAngle(angles.p)+y*(pitch and pitch:GetFloat() or .022),-89,30)
  cmd:SetViewAngles(angles);return true
 elseif mode==2 then return true end
 local yaw=GetConVar("m_yaw");local pitch=GetConVar("m_pitch")
 state.angle.y=math.NormalizeAngle(state.angle.y-x*(yaw and yaw:GetFloat() or .022))
 state.angle.p=math.Clamp(state.angle.p+y*(pitch and pitch:GetFloat() or .022),-65,65)
 -- Mouse moves the camera only, never the paired animation or victim's aim.
 return true
end)
function HalloweenKnifeCinematicView(p)
 local state,a=executionOrbit(p);if not state then return end
 if HalloweenKnifeExecutionView then local view=HalloweenKnifeExecutionView(p,a);if view then return view end end
 local owner=a.weapon:GetOwner();if not IsValid(owner)then return end
 local focus=HalloweenKnifeAnimatedHead and HalloweenKnifeAnimatedHead(owner)
 if not focus then
  local bone=owner:LookupBone("ValveBiped.Bip01_Head1")
  local m=bone and owner:GetBoneMatrix(bone)
  local at=m and m:GetTranslation()
  if at and at:DistToSqr(owner:GetPos())<256^2 and at:DistToSqr(owner:GetPos())>16 then focus=at end
 end
 focus=focus or owner:GetPos()+Vector(0,0,64)
 local blend=1-math.exp(-14*math.min(FrameTime(),.1))
 state.focus=state.focus and LerpVector(blend,state.focus,focus) or focus
 focus=state.focus
 local desired=focus-state.angle:Forward()*112+state.angle:Right()*16
 local tr=util.TraceHull({start=focus,endpos=desired,mins=Vector(-5,-5,-5),maxs=Vector(5,5,5),
  filter=function(e)return e~=owner and e~=a.weapon and not e:IsPlayer() and not e:IsNPC() and not e:IsNextBot() and not e:IsWeapon()end,mask=MASK_SOLID})
 local origin=tr and not tr.StartSolid and tr.HitPos or focus
 if tr and tr.Hit and not tr.StartSolid and tr.HitNormal then origin=origin+tr.HitNormal*2 end
 return {origin=origin,angles=(focus-origin):Angle(),fov=65,znear=2,drawviewer=true}
end
hook.Add("CalcView","HalloweenKnife.VictimView",function(p)if p:GetNW2Bool("HK.Victim")then return HalloweenKnifeCinematicView(p)end end)
hook.Add("ShouldDrawLocalPlayer","HalloweenKnife.ActionDraw",function(p)if not IsValid(p)then return end;local a=HalloweenKnifeAction(p);if a and a.phase~=7 then return true end end)
-- Execution rows are drawn by the Hunt HUD while RMB is held.
hook.Remove("Think","HalloweenKnife.FinisherMenu")
hook.Remove("ShutDown","HalloweenKnife.CloseFinishMenu")
hook.Add("PlayerBindPress","HalloweenKnife.MenuKeys",function(p,bind)
 local a=HalloweenKnifeAction(p)
 if not a or a.victim or a.phase~=1 then return end
 if string.match(bind,"^slot[1-4]$")then return true end
end)

timer.Simple(0,function()if HalloweenKnifeEnvironment and HalloweenKnifeEnvironment.Install then HalloweenKnifeEnvironment.Install()end end)
