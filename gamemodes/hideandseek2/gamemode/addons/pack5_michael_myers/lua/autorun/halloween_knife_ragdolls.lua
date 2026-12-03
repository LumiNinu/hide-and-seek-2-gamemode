if SERVER then AddCSLuaFile();util.AddNetworkString("HK.EnvironmentCorpsePose")end
local function passable(owner,rag)
 if not IsValid(owner) or not IsValid(rag) or not owner:GetNW2Bool("HK.KnifeCorpse",false) then return end
 if rag.HKKnifePassable then return end
 rag.HKKnifePassable=true;rag:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
end
if SERVER then
 hook.Add("EntityTakeDamage","HalloweenKnife.TagCorpse",function(v,d)
  if not (v:IsPlayer() or v:IsNPC() or v:IsNextBot())then return end
  local w=d:GetInflictor()
  v:SetNW2Bool("HK.KnifeCorpse",IsValid(w) and w:GetClass()=="weapon_halloween_knife")
 end)
 hook.Add("PlayerSpawn","HalloweenKnife.ResetCorpse",function(p)p:SetNW2Bool("HK.KnifeCorpse",false)end)
end
hook.Add("CreateEntityRagdoll","HalloweenKnife.PassableCorpse",function(owner,rag)
 passable(owner,rag)
end)
local settled=setmetatable({},{__mode="k"})
local function settle(rag)
 if not IsValid(rag) or settled[rag] then return end
 if rag:GetPhysicsObjectCount()==0 then return end
 settled[rag]=true
 -- Keep gravity and world collisions; remove only the inherited launch impulse.
 rag:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
 for i=0,rag:GetPhysicsObjectCount()-1 do
  local phys=rag:GetPhysicsObjectNum(i)
  if IsValid(phys)then phys:SetVelocityInstantaneous(vector_origin);phys:AddAngleVelocity(-phys:GetAngleVelocity());phys:Wake()end
 end
 rag.HalloweenKnifeSettled=true
end
local function applyPose(pose,rag)
  if not pose or (not pose.frozen and CurTime()-pose.time>.5) or not IsValid(rag) or rag.HKHeldPoseApplied then return end
  if rag:GetPhysicsObjectCount()==0 and not (CLIENT and pose.frozen)then return end
  local applied=CLIENT and pose.frozen or false
  for i=0,rag:GetPhysicsObjectCount()-1 do
   local bone=rag:TranslatePhysBoneToBone(i);local transform=pose.bones[rag:GetBoneName(bone)]
   local phys=rag:GetPhysicsObjectNum(i)
   if transform and IsValid(phys)then phys:SetPos(transform.pos);phys:SetAngles(transform.ang);phys:SetVelocityInstantaneous(vector_origin);phys:AddAngleVelocity(-phys:GetAngleVelocity());if pose.frozen then phys:EnableMotion(false)else phys:Wake()end;applied=true end
  end
  if applied then
   rag.HKHeldPoseApplied=true
   if pose.frozen then
    rag.HKEnvironmentPose=pose
    if SERVER then net.Start("HK.EnvironmentCorpsePose");net.WriteUInt(rag:EntIndex(),16);net.WriteTable(pose);net.Broadcast()end
    if CLIENT then
     local low,high=Vector(math.huge,math.huge,math.huge),Vector(-math.huge,-math.huge,-math.huge)
     for _,b in pairs(pose.bones)do for _,axis in ipairs({"x","y","z"})do low[axis]=math.min(low[axis],b.pos[axis]-24);high[axis]=math.max(high[axis],b.pos[axis]+24)end end
     rag:SetRenderBoundsWS(low,high);rag:SetNoDraw(false)
     rag:AddCallback("BuildBonePositions",function(entity,count)
      for i=0,count-1 do local b=pose.bones[entity:GetBoneName(i)];if b then local m=Matrix();m:SetTranslation(b.pos);m:SetAngles(b.ang);entity:SetBoneMatrix(i,m)end end
     end)
     hook.Run("HK.EnvironmentPoseApplied",rag,pose)
    end
   end
  end
  settle(rag)
 end
local function dropHeldPose(owner,rag)
 local pose=IsValid(owner) and owner.HKHeldDeathPose
 if SERVER and pose and pose.frozen then
  local node=owner:GetNW2Entity("HK.EnvNode")
  if IsValid(node)then pose.environmentNode=node:EntIndex();pose.environmentStamp=node:GetNW2Float("HK.EnvStart",0)end
 end
 applyPose(pose,rag)
 if pose and IsValid(rag) and not rag.HKHeldPoseApplied then
  timer.Simple(.05,function()applyPose(pose,rag)end)
 end
end
hook.Add("CreateEntityRagdoll","HalloweenKnife.SettleFinisher",function(owner,rag)
 if IsValid(owner) and owner:GetNW2Float("HK.FinisherDeathUntil",0)>CurTime()then
  dropHeldPose(owner,rag);settle(rag);timer.Simple(0,function()settle(rag)end)
 end
end)
if CLIENT then
 hook.Add("CreateClientsideRagdoll","HalloweenKnife.SettleClientFinisher",function(owner,rag)
  passable(owner,rag)
  dropHeldPose(owner,rag)
  timer.Simple(0,function()dropHeldPose(owner,rag)end)
  local expected=IsValid(owner) and owner.HalloweenKnifeExpectedFinish
  if IsValid(owner) and (owner:GetNW2Float("HK.FinisherDeathUntil",0)>CurTime() or (expected and CurTime()>=expected-.15 and CurTime()<expected+1))then
   settle(rag);timer.Simple(0,function()settle(rag)end)
  end
 end)
 local nextCorpseCheck=0
 hook.Add("Think","HalloweenKnife.SettlePlayerFinisher",function()
  if CurTime()<nextCorpseCheck then return end;nextCorpseCheck=CurTime()+.1
  for _,p in ipairs(player.GetAll())do
   if not p:Alive()then
    local rag=p:GetRagdollEntity()
    if p:GetNW2Bool("HK.PersistentEnvironmentCorpse",false)then
     if IsValid(rag)then rag:SetNoDraw(true)end
    else passable(p,rag);dropHeldPose(p,rag)end
   end
   if not p:Alive() and p:GetNW2Float("HK.FinisherDeathUntil",0)>CurTime()then settle(p:GetRagdollEntity())end
  end
 end)
else
 hook.Add("PlayerSpawn","HalloweenKnife.ClearFinisherDeath",function(p)p:SetNW2Float("HK.FinisherDeathUntil",0);p:SetNW2Bool("HK.PersistentEnvironmentCorpse",false);p.HKHeldDeathPose=nil end)
end

if CLIENT then
 net.Receive("HK.EnvironmentCorpsePose",function()
  local id=net.ReadUInt(16);local pose=net.ReadTable();local attempts=0
  local name="HK.CorpsePose."..id
  timer.Create(name,.05,20,function()
   attempts=attempts+1;local rag=Entity(id)
   if IsValid(rag) and (pose.frozen or rag:GetPhysicsObjectCount()>0)then applyPose(rag.HKEnvironmentPose or pose,rag);timer.Remove(name)end
  end)
 end)
end

if SERVER then
 hook.Add("PlayerDeath","HK.EnvironmentPlayerCorpse",function(p)
  local pose=p.HKHeldDeathPose
  if not pose or not pose.frozen or CurTime()-pose.time>1 then return end
  local model,skin,scale=p:GetModel(),p:GetSkin(),p:GetModelScale()
  local groups={};for _,g in ipairs(p:GetBodyGroups())do groups[g.id]=p:GetBodygroup(g.id)end
  timer.Simple(0,function()
   if not IsValid(p)then return end
   local rag=ents.Create("prop_ragdoll");if not IsValid(rag)then return end
   local pelvis=pose.bones["ValveBiped.Bip01_Pelvis"]
   rag:SetModel(model);rag:SetPos(pelvis and pelvis.pos or p:GetPos());rag:SetAngles(p:GetAngles());rag:SetSkin(skin);rag:SetModelScale(scale,0)
   rag:Spawn();for id,value in pairs(groups)do rag:SetBodygroup(id,value)end
   rag:SetCollisionGroup(COLLISION_GROUP_DEBRIS);applyPose(pose,rag)
   p:SetNW2Bool("HK.PersistentEnvironmentCorpse",true)
   -- The engine player corpse can be rebuilt or faded after respawn. Keep a
   -- persistent server corpse, with the same final pose as NPC executions.
   local ordinary=p:GetRagdollEntity();if IsValid(ordinary)then ordinary:SetNoDraw(true)end
   p:AddCount("ragdolls",rag);cleanup.Add(p,"ragdolls",rag)
  end)
 end)
 hook.Add("PlayerInitialSpawn","HK.EnvironmentCorpseSync",function(p)
  timer.Simple(3,function()
   if not IsValid(p)then return end
   for _,rag in ipairs(ents.FindByClass("prop_ragdoll"))do
    if rag.HKEnvironmentPose then net.Start("HK.EnvironmentCorpsePose");net.WriteUInt(rag:EntIndex(),16);net.WriteTable(rag.HKEnvironmentPose);net.Send(p)end
   end
  end)
 end)
end
