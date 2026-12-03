-- Contact-timed cosmetic blood. Author: crei.k
if SERVER then AddCSLuaFile()end
local B=HalloweenKnifeBlood or {};HalloweenKnifeBlood=B
function B.Cue(name)
 name=name or ""
 if string.find(name,"throat_gargle",1,true)then return 1,.5 end
 if string.find(name,"throat_slice",1,true)then return 4,1 end
 if string.find(name,"stab_head",1,true) or string.find(name,"slash_head",1,true)then return 3,1 end
 if string.find(name,"stab_torso",1,true) or string.find(name,"slash_torso",1,true)then return 2,1 end
 if string.find(name,"pull_out",1,true)then return 2,.6 end
 if string.find(name,"neck_break",1,true) or string.find(name,"spine_crush",1,true)then return 1,.65 end
end
if SERVER then
 util.AddNetworkString("HK.ContactBlood")
 for _,n in ipairs({"drop1.vmt","drop1.vtf","drop2.vmt","drop2.vtf","drop1_particle.vmt","drop2_particle.vmt"})do resource.AddFile("materials/halloween/blood/"..n)end
 function B.Emit(victim,kind,strength,pos,normal)
  if not IsValid(victim) and not pos then return end
  strength=math.Clamp((strength or 1)*HalloweenKnifeOptions.BloodScale:GetFloat(),0,5);if strength<=0 then return end
  net.Start("HK.ContactBlood")
  net.WriteEntity(IsValid(victim) and victim or NULL);net.WriteUInt(kind,3);net.WriteFloat(strength or 1)
  net.WriteVector(pos or victim:WorldSpaceCenter());net.WriteVector(normal or vector_origin)
  net.SendPVS(IsValid(victim) and victim:GetPos() or pos)
 end
 return
end
local intensity=CreateClientConVar("halloween_knife_blood","1",true,false,"Blood effect intensity (0 disables)",0,1.5)
local SPLASH_MULTIPLIER = 2.5
local SPLASH_BUDGET = 600
local allowance,nextBudget,decals,nextDecalBudget=SPLASH_BUDGET,0,12,0
local function point(v,kind,fallback)
 local name=kind==2 and "Spine2" or kind==4 and "Neck1" or "Head1"
 local state=HalloweenKnifeRetargetState and HalloweenKnifeRetargetState(v)
 local bone=state and state.bones[name]
 local m=bone and state.output and state.output[bone]
 if not m or CurTime()-(state.outputAt or 0)>.15 then
  bone=v:LookupBone("ValveBiped.Bip01_"..name);m=bone and v:GetBoneMatrix(bone)
 end
 local pos=m and m:GetTranslation() or fallback
 local forward=v:GetForward()
 if kind==1 then
  local eye=v:LookupAttachment("eyes");local at=eye and eye>0 and v:GetAttachment(eye)
  if at then return at.Pos-at.Ang:Up()*4+at.Ang:Forward()*2,at.Ang:Forward()end
  return pos+forward*3-Vector(0,0,3),forward
 end
 return pos+forward*(kind==2 and 4 or 2),forward
end
-- Clothing uses detail masks on the original materials, so engine skinning
-- follows both normal and retargeted poses without CPU-generated decal meshes.
local fleshBlood = Material("decals/blood1")
local bloodColor = Color(255, 255, 255)
function B.WorldStain(pos, normal)
	-- The collision already resolved a world surface. Do not trace again into
	-- a nearby animated actor when placing a floor or wall decal.
	util.DecalEx(fleshBlood, game.GetWorld(), pos, normal, bloodColor, .45, .45)
end
B.ActorMarks = B.ActorMarks or setmetatable({}, {__mode = "k"})
local function actorStain(actor, pos, direction, scale)
	if not IsValid(actor) then return end
	if actor:GetBoneCount() <= 1 then
		util.DecalEx(fleshBlood, actor, pos, direction, bloodColor, scale, scale)
	elseif B.SoakClothingActor then
		B.SoakClothingActor(actor, scale / 0.16)
	end
	actor.HKHasTrailingBlood = true
end
B.ActorStain = actorStain
hook.Remove("PostDrawTranslucentRenderables", "myers/blood/actor-marks")

function B.TransferActorMarks(actor, ragdoll)
	if B.TransferClothing then B.TransferClothing(actor, ragdoll) end
end
hook.Add("CreateClientsideRagdoll", "myers/blood/transfer-actor-marks", B.TransferActorMarks)
hook.Add("CreateEntityRagdoll", "myers/blood/transfer-actor-marks", B.TransferActorMarks)
hook.Add("PostCleanupMap", "myers/blood/clear-actor-marks", function()
	B.ActorMarks = setmetatable({}, {__mode = "k"})
end)

local function stain(part,pos,normal)
 part:SetDieTime(0)
 if CurTime()>=nextDecalBudget then nextDecalBudget=CurTime()+1;decals=12 end
 if decals<=0 then return end
 -- Use the same collision mask for brush surfaces, props and actor meshes.
 local trace=util.TraceLine({start=pos+normal*3,endpos=pos-normal*6,mask=MASK_SHOT})
 if not trace.Hit then return end
 decals=decals-1
 if IsValid(trace.Entity) and not trace.Entity:IsWorld() then
  actorStain(trace.Entity, trace.HitPos, trace.HitNormal, .09)
 else B.WorldStain(trace.HitPos,trace.HitNormal) end
end
local function wallSplatter(victim,pos,strength)
 if CurTime()>=nextDecalBudget then nextDecalBudget=CurTime()+1;decals=12 end
 if decals<=0 then return end
 local filter={victim,LocalPlayer()}
 local actor=IsValid(victim) and victim:GetNW2Entity("HK.ActionWeapon")
 if IsValid(actor)then filter[#filter+1]=actor;filter[#filter+1]=actor:GetOwner()end
 local limit=math.min(decals,math.Clamp(math.ceil(strength*2),1,4));local hits=0
 local rotation=math.Rand(0,math.pi*2)
 for i=1,12 do
  local yaw=rotation+i*math.pi/6
  local ray=Vector(math.cos(yaw),math.sin(yaw),math.Rand(-.22,.22)):GetNormalized()
  local tr=util.TraceLine({start=pos,endpos=pos+ray*110,mask=MASK_SHOT,filter=filter})
  if tr.Hit and not tr.StartSolid and not tr.HitSky and math.abs(tr.HitNormal.z)<.65 then
   if IsValid(tr.Entity) and not tr.Entity:IsWorld() then
    actorStain(tr.Entity, tr.HitPos, tr.HitNormal, .12)
   else B.WorldStain(tr.HitPos,tr.HitNormal) end
   decals=decals-1;hits=hits+1;if hits>=limit then break end
  end
 end
end
local function killerStains(victim, pos)
 local weapon = victim:GetNW2Entity("HK.ActionWeapon")
 local killer = IsValid(weapon) and weapon:GetOwner()
 if not IsValid(killer) or killer == victim then return end
 if CurTime() < (killer.HKNextBloodStain or 0) then return end
 killer.HKNextBloodStain = CurTime() + .4
 local state = HalloweenKnifeRetargetState and HalloweenKnifeRetargetState(killer)
 for _, name in ipairs({"R_Hand", "L_Hand", "Spine2"}) do
  local bone = killer:LookupBone("ValveBiped.Bip01_" .. name)
  local matrix = bone and ((state and state.output and state.output[bone]) or killer:GetBoneMatrix(bone))
  if matrix then
   local target = matrix:GetTranslation()
   if target:DistToSqr(pos) < 100^2 then
    local direction = (pos - target):GetNormalized()
    actorStain(killer, target + direction * 2, direction, name == "Spine2" and .16 or .09)
   end
  end
 end
end
local wounds={}
local function wound(v,pos,dir,mouth)
 if not IsValid(v)then return end
 -- Studio-model decal: the mark belongs to the victim, not the wall behind it.
 -- A wound-sized projection avoids spanning thousands of triangles on dense
 -- character meshes. The original .55/.65 scale covered much of the model.
 actorStain(v, pos, dir, .16)
 killerStains(v, pos)
 if HalloweenKnifeStartBloodTrail and HalloweenKnifeStartBloodTrail(v,pos,dir)then return end
 local closest,best,matrix
 for i=0,(v:GetBoneCount() or 0)-1 do
  local m=v:GetBoneMatrix(i)
  if m then
   local d=m:GetTranslation():DistToSqr(pos)
   if not best or d<best then closest=i;best=d;matrix=m end
  end
 end
 if not matrix or best>40^2 then return end
 local localPos=WorldToLocal(pos,angle_zero,matrix:GetTranslation(),matrix:GetAngles())
 -- Refresh a wound on the same bone instead of stacking permanent emitters.
 for i=#wounds,1,-1 do if wounds[i].victim==v and wounds[i].bone==closest then table.remove(wounds,i)end end
 if #wounds>=24 then table.remove(wounds,1)end
 wounds[#wounds+1]={victim=v,model=v:GetModel(),bone=closest,pos=localPos,ending=CurTime()+(mouth and .9 or 1.8),next=CurTime()+.12}
end
function B.Draw(victim,kind,strength,position,normal)
 if intensity:GetFloat()<=0 or HalloweenKnifeOptions.BloodScale:GetFloat()<=0 or not IsValid(LocalPlayer())then return end
 local pos,dir=position,normal
 if kind~=5 and kind~=6 and IsValid(victim)then pos,dir=point(victim,kind,pos)end
 local distance=EyePos():DistToSqr(pos)
 if distance>1600^2 then return end
 if CurTime()>=nextBudget then nextBudget=CurTime()+1;allowance=SPLASH_BUDGET end
 local mouth=kind==1 or kind==6
 local count=math.min(allowance,math.floor((mouth and 18 or 75*SPLASH_MULTIPLIER)*math.Clamp(strength,0,5)*intensity:GetFloat()*(distance>700^2 and .45 or 1)))
 if count<1 then return end
 local emitter=ParticleEmitter(pos);if not emitter then return end
 allowance=allowance-count
 dir=dir:LengthSqr()>.01 and dir:GetNormalized() or Vector(0,0,1)
 if kind~=6 then wound(victim,pos,dir,mouth)end
 if HalloweenKnifeBlood.StartStream and (kind==2 or kind==4) and IsValid(victim) then
  HalloweenKnifeBlood.StartStream(victim,kind,strength,pos,dir)
 end
 if HalloweenKnifeExecutionCameraImpact and kind~=1 and kind~=6 then
  HalloweenKnifeExecutionCameraImpact(victim,strength)
 end
 if not mouth then wallSplatter(victim,pos,strength*intensity:GetFloat())end
 local carry=IsValid(victim) and victim:GetVelocity()*.3 or vector_origin
 for i=1,count do
  local mist=not mouth and i%9==0
  local particle=emitter:Add("effects/blood_core",pos+VectorRand()*.6)
  if particle then
   particle:SetVelocity(carry+dir*math.Rand(mouth and 8 or 35,mouth and 25 or 130)+VectorRand()*(mouth and 8 or 48))
   particle:SetDieTime(mist and .28 or math.Rand(.8,1.4))
   particle:SetStartAlpha(mist and 90 or 230);particle:SetEndAlpha(0)
   particle:SetStartSize(mist and 2.5 or math.Rand(.55,1.3));particle:SetEndSize(mist and 7 or .15)
   particle:SetColor(180,38,32);particle:SetLighting(true)
   if not mist then particle:SetStartLength(mouth and 1.2 or 2);particle:SetEndLength(mouth and 2.4 or 3.5)end
   particle:SetRoll(math.Rand(-math.pi,math.pi));particle:SetRollDelta(math.Rand(-3,3))
   particle:SetGravity(Vector(0,0,mist and -50 or -480));particle:SetAirResistance(mist and 65 or 12)
   -- Only a few droplets collide; no per-particle Think callbacks.
   if i<=6 then particle:SetCollide(true);particle:SetBounce(0);particle:SetCollideCallback(stain)end
  end
 end
 emitter:Finish()
end
net.Receive("HK.ContactBlood",function()
 local victim=net.ReadEntity();local kind=net.ReadUInt(3);local strength=net.ReadFloat()
 local pos=net.ReadVector();local normal=net.ReadVector()
 B.Draw(victim,kind,strength,pos,normal)
end)

local nextDrip=0
timer.Create("HalloweenKnife.WoundDrips",.12,0,function()
 for i=#wounds,1,-1 do
  local w=wounds[i];local v=w.victim
  if not IsValid(v) or v:GetModel()~=w.model or CurTime()>=w.ending or intensity:GetFloat()<=0 then
   table.remove(wounds,i)
  elseif CurTime()>=w.next then
   w.next=CurTime()+.18
   local state=HalloweenKnifeRetargetState and HalloweenKnifeRetargetState(v)
   local m=state and state.output and CurTime()-(state.outputAt or 0)<.15 and state.output[w.bone] or v:GetBoneMatrix(w.bone)
   if m then
    local pos=LocalToWorld(w.pos,angle_zero,m:GetTranslation(),m:GetAngles())
    B.Draw(v,6,.22,pos,Vector(0,0,-1))
   end
  end
 end
end)
hook.Add("PostCleanupMap","HalloweenKnife.ClearWounds",function()wounds={}end)
