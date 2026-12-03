-- Original Myers reaction clips; GMod combat balance. Author: crei.k
if SERVER then AddCSLuaFile()end
local flags=bit.bor(FCVAR_ARCHIVE,FCVAR_REPLICATED)
local enabled=CreateConVar("halloween_knife_knockdown_enabled","1",flags,"Enable Myers stagger and knockdown",0,1)
local previousThreshold=GetConVar("halloween_knife_knockdown_threshold")
local threshold=CreateConVar("halloween_knife_knockdown_threshold","45",flags,"Combat damage required to down Myers",1,2000)
local lying=CreateConVar("halloween_knife_knockdown_duration","4",flags,"Seconds lying down, excluding fall/get-up animations",1,15)
local clips={ [1]={"hk_myers_stagger",.7},[2]={"hk_myers_down",3.1666667},[3]={"hk_myers_down_idle",15},[4]={"hk_myers_getup",7} }
function HalloweenKnifeMyersReaction(p)
 if not IsValid(p)then return end
 local id=p:GetNW2Int("HK.MyersReaction",0);local clip=clips[id]
 if not clip or p:GetNW2Float("HK.MyersReactionEnd",0)<=CurTime()then return end
 local w=p:GetActiveWeapon();if not IsValid(w) or w:GetClass()~="weapon_halloween_knife"then return end
 return {weapon=w,sequence=clip[1],start=p:GetNW2Float("HK.MyersReactionStart"),duration=clip[2],loop=id==3,
  yaw=p:GetNW2Float("HK.MyersReactionYaw"),phase=6,victim=false}
end
-- Small grounded retreat during the original falling clip. Engine movement keeps
-- hull collisions; a floor probe prevents sliding backwards off a ledge.
function HalloweenKnifeKnockbackVelocity(p,mv)
 local old=mv:GetVelocity();local still=Vector(0,0,old.z)
 if p:GetNW2Int("HK.MyersReaction",0)~=2 or not p:OnGround()then return still end
 local t=CurTime()-p:GetNW2Float("HK.MyersReactionStart",0)
 if t<1.72 or t>2.30 then return still end
 local direction=-Angle(0,p:GetNW2Float("HK.MyersReactionYaw",0),0):Forward()
 local speed=65*math.sin(math.pi*(t-1.72)/.58)
 local origin=mv:GetOrigin();local ahead=origin+direction*12
 local ground=util.TraceLine({start=ahead+Vector(0,0,8),endpos=ahead-Vector(0,0,20),filter=p,mask=MASK_PLAYERSOLID})
 if not ground.Hit or ground.StartSolid or ground.HitNormal.z<.65 then return still end
 return direction*speed+Vector(0,0,old.z)
end
hook.Add("PlayerSwitchWeapon","HalloweenKnife.MyersReactionLock",function(p)
 if HalloweenKnifeMyersReaction(p)then return true end
end)
if CLIENT then return end
util.AddNetworkString("HK.RecoverInput")
local revision=CreateConVar("halloween_knife_knockdown_balance_version","0",FCVAR_ARCHIVE,"Knockdown settings migration",0,100)
if revision:GetInt()<26 then
 if previousThreshold then threshold:SetFloat(threshold:GetFloat()*(revision:GetInt()<25 and .25 or .5))end
 revision:SetInt(26)
end
local states=setmetatable({},{__mode="k"})
local function releaseStun(p,s)
 if not s or not s.ownedStun then return end
 -- NW2 floats are rounded by the engine; exact equality can leave the hour-long
 -- downed lock active after an execution. Do not erase a different mod's stun.
 local current=p:GetNW2Float("HalloweenKnife.StunUntil",0)
 if math.abs(current-s.ownedStun)<=math.max(.01,math.abs(s.ownedStun)*.0000002)then
  p:SetNW2Float("HalloweenKnife.StunUntil",0)
 end
 s.ownedStun=nil
end
local function resetHold(p,s)
 s.holdAt=nil;s.holdTarget=nil;s.holdKey=nil
 p:SetNW2Float("HK.DownedHoldStart",0)
end
local function clear(p)
 local s=states[p];states[p]=nil
 if not IsValid(p)then return end
 p:SetNW2Int("HK.MyersReaction",0);p:SetNW2Float("HK.MyersReactionEnd",0);p:SetNW2Float("HK.RecoverProgress",0)
 releaseStun(p,s)
 p:SetNW2Entity("HK.DownedTarget",NULL);p:SetNW2Float("HK.DownedHoldStart",0)
end
local function stage(p,s,id,duration)
 s.stage=id;s.ends=CurTime()+duration;s.ownedStun=s.ends
 if id==3 then
  s.progress=0;s.taps=0;s.recoverAfter=CurTime()+lying:GetFloat();s.pressed=false;s.inputAt=0
  p:SetNW2Float("HK.RecoverProgress",0)
 end
 p:SetNW2Int("HK.MyersReaction",id);p:SetNW2Float("HK.MyersReactionStart",CurTime());p:SetNW2Float("HK.MyersReactionEnd",s.ends)
 p:SetNW2Float("HalloweenKnife.StunUntil",s.ends)
 s.ownedStun=p:GetNW2Float("HalloweenKnife.StunUntil",s.ends)
 resetHold(p,s);p:SetNW2Entity("HK.DownedTarget",NULL)
 s.fearAt=id==4 and CurTime()+duration*.7 or nil
end
local function interrupt(p,w,s,down)
 if HalloweenKnifeRelease then HalloweenKnifeRelease(w)end
 w:SetSwingFinished(0);w:SetQueuedLights(0);w.PendingImpact=nil
 p:SetNW2Bool("HK.Sense",false);p:SetNW2Bool("HK.Focusing",false)
 p:SetNW2Float("HK.MyersReactionYaw",w:GetBodyYaw())
 p:SetLocalVelocity(Vector(0,0,p:GetVelocity().z))
 s.stagger=0;s.staggerImmune=CurTime()+2
 if down then s.damage=0;stage(p,s,2,clips[2][2])else stage(p,s,1,.7)end
end
-- Called by HuntDamage before the normal incoming damage is applied.
function HalloweenKnifeMyersDamage(p,d)
 if not enabled:GetBool() or not IsValid(p) or not p:IsPlayer() or not p:Alive()then return end
 local w=p:GetActiveWeapon();if not IsValid(w) or w:GetClass()~="weapon_halloween_knife"then return end
 if p.HasGodMode and p:HasGodMode()then return end
 if p:GetNW2Bool("HK.Shape",false)then return end
 local phase=p:GetNW2Int("HK.Phase",0)
 if phase==2 or phase==3 then d:SetDamage(0);d:SetDamageForce(vector_origin);return true end
 local s=states[p] or {damage=0,stagger=0,last=CurTime()};states[p]=s
 if s.stage then d:SetDamage(0);d:SetDamageForce(vector_origin);return true end
 if d:IsDamageType(DMG_FALL) or d:IsDamageType(DMG_CRUSH)then return end
 local bullet=d:IsDamageType(DMG_BULLET) or d:IsDamageType(DMG_BUCKSHOT)
 local melee=d:IsDamageType(DMG_CLUB) or d:IsDamageType(DMG_SLASH)
 if not bullet and not melee and not d:IsDamageType(DMG_BLAST)then return end
 local attacker=d:GetAttacker()
 if IsValid(attacker) and (attacker==p or attacker:GetNW2Bool("HK.Victim",false) or attacker:GetNW2Bool("HK.Shape",false))then return end
 if phase==1 and IsValid(attacker) and (attacker:IsNPC() or attacker:IsNextBot())then return end
 local raw=math.max(0,d:GetDamage());if raw<=0 then return end
 local damage=raw
 s.damage=s.damage+damage;s.last=CurTime()
 local force=melee and math.max(55,damage*1.5) or damage*.3
 if d:IsDamageType(DMG_BUCKSHOT) then
  local close=IsValid(attacker) and attacker:GetPos():DistToSqr(p:GetPos())<=180^2
  force=damage*(close and 1.6 or .5)
 end
 if bullet then
  if CurTime()>=(s.bulletAt or 0)then s.bulletAt=CurTime()+.25;s.bulletBudget=40 end
  force=math.min(force,s.bulletBudget);s.bulletBudget=s.bulletBudget-force
 end
 s.stagger=s.stagger+force
 local down=s.damage>=threshold:GetFloat() or damage>=p:Health()
 d:SetDamage(math.min(damage,math.max(0,p:Health()-1)))
 if down or (s.stagger>=25 and CurTime()>=(s.staggerImmune or 0))then interrupt(p,w,s,down)end
 return false
end
hook.Remove("Think","HalloweenKnife.MyersReaction")
timer.Create("HalloweenKnife.MyersReaction",.05,0,function()
 for p,s in pairs(states)do
  local w=IsValid(p) and p:GetActiveWeapon()
  if not enabled:GetBool() or not IsValid(p) or not p:Alive() or not IsValid(w) or w:GetClass()~="weapon_halloween_knife"then clear(p)
  elseif s.stage==3 and (s.progress or 0)>=1 and CurTime()>=s.recoverAfter then
   stage(p,s,4,clips[4][2])
  elseif s.stage and CurTime()>=s.ends then
   if s.stage==2 then stage(p,s,3,3600)
   elseif s.stage==3 then stage(p,s,4,clips[4][2])
   else
    local down=s.stage==4;releaseStun(p,s);resetHold(p,s);p:SetNW2Entity("HK.DownedTarget",NULL);s.stage=nil;p:SetNW2Int("HK.MyersReaction",0);p:SetNW2Float("HK.MyersReactionEnd",0);p:SetNW2Float("HK.RecoverProgress",0)
    if down then s.damage=0;s.stagger=0;s.staggerImmune=nil end
   end
  end
  if states[p]==s and s.stage==4 and s.fearAt and CurTime()>=s.fearAt then
   s.fearAt=nil;if HalloweenKnifeGetupFear then HalloweenKnifeGetupFear(p)end
  end
  if states[p]==s and s.stage==3 then
   local target
   if (s.progress or 0)>=.8 and HalloweenKnifeFindDownedTarget then
    if CurTime()>=(s.targetAt or 0)then s.targetAt=CurTime()+.1;s.target=HalloweenKnifeFindDownedTarget(p)end
    target=IsValid(s.target) and s.target or nil
   end
   p:SetNW2Entity("HK.DownedTarget",target or NULL)
   if s.holdAt then
    if not IsValid(target) or target~=s.holdTarget or s.holdKey~=p:GetNW2Int("HK.GrabKey",KEY_F)
       or CurTime()-(s.holdPacket or 0)>.4 then resetHold(p,s)
    elseif CurTime()-s.holdAt>=1 then
     local success=HalloweenKnifeDownedExecution and HalloweenKnifeDownedExecution(p,target)
     resetHold(p,s)
     if success then
      clear(p);states[p]={damage=0,stagger=0,last=CurTime(),}
     end
    end
   end
  end
 end
end)
hook.Add("PlayerDeath","HalloweenKnife.ClearMyersReaction",clear)
hook.Add("PlayerSpawn","HalloweenKnife.ClearMyersReaction",clear)
hook.Add("PlayerDisconnected","HalloweenKnife.ClearMyersReaction",clear)
hook.Add("HalloweenKnifeStopped","HalloweenKnife.ClearMyersReaction",clear)

local options={enabled=enabled,threshold=threshold,duration=lying}
concommand.Add("halloween_knife_set_knockdown",function(p,_,args)
 if IsValid(p) and not p:IsAdmin()then return end
 local cv=options[args[1]];local value=tonumber(args[2])
 if cv and value and value==value and math.abs(value)<100000 then cv:SetFloat(value)end
end)

-- Fresh presses only. Progress and execution eligibility are server-authoritative.
net.Receive("HK.RecoverInput",function(_,p)
 local s=states[p];if not s or s.stage~=3 or not p:Alive()then return end
 local pressed=net.ReadBool()
 if not pressed then s.pressed=false;return end
 if s.pressed or CurTime()<(s.inputAt or 0)then return end
 s.pressed=true;s.inputAt=CurTime()+.07
 s.taps=math.min(20,(s.taps or 0)+1)
 s.progress=s.taps/20
 p:SetNW2Float("HK.RecoverProgress",s.progress)
end)
-- A held input is renewed by the client; completion is timed and validated here.
util.AddNetworkString("HK.DownedHold")
hook.Remove("PlayerButtonDown","HalloweenKnife.DownedExecution")
net.Receive("HK.DownedHold",function(_,p)
 local s=states[p];if not s or s.stage~=3 or not p:Alive()then return end
 if not net.ReadBool()then resetHold(p,s);return end
 if (s.progress or 0)<.8 or CurTime()<(s.holdPacket or 0)+.05 then return end
 s.holdPacket=CurTime()
 local target=HalloweenKnifeFindDownedTarget and HalloweenKnifeFindDownedTarget(p)
 if not IsValid(target)then resetHold(p,s);return end
 if s.holdAt and s.holdTarget~=target then resetHold(p,s);return end
 if not s.holdAt then
  s.holdAt=CurTime();s.holdTarget=target;s.holdKey=p:GetNW2Int("HK.GrabKey",KEY_F)
  p:SetNW2Float("HK.DownedHoldStart",s.holdAt)
 end
end)
