-- Build the final pose on the server too: retained NPC ragdolls use server physics.
-- No client-supplied bone transforms are accepted. Author: crei.k
local rig="models/halloween/animation_rig.mdl"
local function validPosition(pos,origin)
 return pos and pos.x==pos.x and pos.y==pos.y and pos.z==pos.z and pos:DistToSqr(origin)<2048^2
end
function HalloweenKnifeCaptureDeathPose(s)
 local victim,owner=s.v,s.p
 if not IsValid(victim) or not IsValid(owner) then return end
 local action=HalloweenKnifeAction(victim)
 if not action or not action.victim then return end
 local reused=IsValid(s.environmentDonor)
 local donor=reused and s.environmentDonor or ents.Create("prop_dynamic")
 if not IsValid(donor) then return end
 local ok,pose=xpcall(function()
  local origin=owner:GetPos();local yaw=s.yaw
  if s.phase==1 then origin=origin+Angle(0,yaw,0):Forward()*30+Vector(0,0,12);yaw=yaw+180 end
  if action.environment then origin,yaw=HalloweenKnifeEnvironment.ActorTransform(victim,action)end
  if not reused then donor:SetModel(action.environment and "models/halloween/environment_rig_v36.mdl" or (string.StartWith(action.sequence,"hk59_") and "models/halloween/weapons_rig_v64_combat.mdl" or (owner:GetNW2Int("HK.ExecutionCategory",0)==4 and "models/halloween/finishing_rig_v58.mdl" or rig)));donor:SetPos(origin);donor:SetAngles(Angle(0,yaw,0))
  donor:SetNoDraw(true);donor:Spawn();donor:SetSolid(SOLID_NONE);donor:SetMoveType(MOVETYPE_NONE)end
  local sequence=donor:LookupSequence(action.sequence)
  if sequence<0 then return end
  if not reused then donor:ResetSequence(sequence);donor:SetPlaybackRate(0)end
  local cycle=(CurTime()-action.start)/action.duration
  if not reused then donor:SetCycle(action.loop and cycle%1 or math.Clamp(cycle,0,.999))end
  -- InvalidateBoneCache is client-only in retail GMod. A fresh server donor
  -- has no previous pose to invalidate; matrix access evaluates its set cycle.
  if donor.SetupBones then donor:SetupBones()end
  if victim.SetupBones then victim:SetupBones()end
  local root=victim:LookupBone("ValveBiped.Bip01_Pelvis")
  if not root then return end
  local old,source,parents={},{},{}
  local authored=action.environment and HalloweenKnifeEnvironment.FinalSourcePose(action.sequence,origin,yaw)
  if not action.environment and not action.loop and cycle >= .99 and HalloweenKnifeExecutionFinalPose then
   authored=HalloweenKnifeExecutionFinalPose(action.sequence,origin,yaw)
  end
  for i=0,victim:GetBoneCount()-1 do
   local name=victim:GetBoneName(i)
   if name and name~="__INVALIDBONE__" then
    local m=victim:GetBoneMatrix(i)
    if m and validPosition(m:GetTranslation(),victim:GetPos())then old[i]=Matrix(m)end
    local index=donor:LookupBone(name);local d=authored and authored[name] or index and donor:GetBoneMatrix(index)
    if d and validPosition(d:GetTranslation(),origin)then source[i]=Matrix(d)end
    parents[i]=victim:GetBoneParent(i)
   end
  end
  if not old[root] or not source[root]then return end
  local function legLength(m)
   local a=victim:LookupBone("ValveBiped.Bip01_L_Thigh");local b=victim:LookupBone("ValveBiped.Bip01_L_Calf");local c=victim:LookupBone("ValveBiped.Bip01_L_Foot")
   if not a or not b or not c or not m[a] or not m[b] or not m[c]then return 1 end
   return m[a]:GetTranslation():Distance(m[b]:GetTranslation())+m[b]:GetTranslation():Distance(m[c]:GetTranslation())
  end
  if s.phase==1 then
   local offset=source[root]:GetTranslation()-origin;offset.z=0
   for _,m in pairs(source)do m:SetTranslation(m:GetTranslation()-offset)end
  end
  local result={};local rootMatrix=Matrix(source[root])
  local offset=rootMatrix:GetTranslation()-origin
  local targetLeg=legLength(old);local sourceLeg=legLength(source)
  if action.environment then
   local bind=HalloweenKnifeEnvironment.BindProfile(victim:GetModel())
   local calf,foot=bind["ValveBiped.Bip01_L_Calf"],bind["ValveBiped.Bip01_L_Foot"]
   local sourceBind=HalloweenKnifeEnvironment.BindProfile(donor:GetModel())
   local sourceCalf,sourceFoot=sourceBind["ValveBiped.Bip01_L_Calf"],sourceBind["ValveBiped.Bip01_L_Foot"]
   if sourceCalf and sourceFoot then sourceLeg=sourceCalf.pos:Length()+sourceFoot.pos:Length()end
   if calf and foot then targetLeg=(calf.pos:Length()+foot.pos:Length())*victim:GetModelScale()end
  end
  local scale=math.Clamp(targetLeg/math.max(sourceLeg,1),.25,4)
  -- Paired actors share one horizontal scene origin, irrespective of height.
  if s.phase==2 or s.phase==3 then offset.z=offset.z*scale else offset=offset*scale end
  rootMatrix:SetTranslation(origin+offset)
  if action.environment then rootMatrix=HalloweenKnifeEnvironment.RetargetBone(victim:GetModel(),donor:GetModel(),victim:GetBoneName(root),rootMatrix,nil,victim:GetModelScale()) or rootMatrix end
  result[root]=rootMatrix
  local function solve(i,depth)
   if result[i] then return result[i]end
   if depth>victim:GetBoneCount() or not old[i]then return end
   local parent=parents[i];local pm=parent and parent>=0 and solve(parent,depth+1)
   if pm and source[i] and source[parent] and old[parent]then
    local m=Matrix(source[i]);local direction=(m:GetTranslation()-source[parent]:GetTranslation()):GetNormalized()
    m:SetTranslation(pm:GetTranslation()+direction*old[i]:GetTranslation():Distance(old[parent]:GetTranslation()))
    if action.environment then m=HalloweenKnifeEnvironment.RetargetBone(victim:GetModel(),donor:GetModel(),victim:GetBoneName(i),source[i],pm,victim:GetModelScale(),source[parent]) or m end
    result[i]=m
   elseif pm and old[parent]then result[i]=action.environment and HalloweenKnifeEnvironment.BindChild(victim,i,pm) or pm*old[parent]:GetInverse()*old[i]
   else result[i]=old[i]end
   return result[i]
  end
  for i in pairs(old)do solve(i,0)end
   if action.environment then
    HalloweenKnifeEnvironment.FitVictimFloor(victim,result,action,source)
    HalloweenKnifeEnvironment.FinishVictimHelpers(victim,result)
   end
  if HalloweenKnifeFitExecutionFloor then HalloweenKnifeFitExecutionFloor(victim,result,action)end
  local finalExecution = not action.loop and cycle >= .99 and (s.phase == 2 or s.phase == 3)
  local snapshot={time=CurTime(),bones={},frozen=action.environment==true or finalExecution,environmentID=action.environmentID,facing=action.yaw}
  local node=victim:GetNW2Entity("HK.EnvNode")
  if action.environment and IsValid(node)then snapshot.environmentNode=node:EntIndex();snapshot.environmentStamp=node:GetNW2Float("HK.EnvStart",0)end
  for i,m in pairs(result)do if validPosition(m:GetTranslation(),origin)then snapshot.bones[victim:GetBoneName(i)]={pos=m:GetTranslation(),ang=m:GetAngles()}end end
  return snapshot
 end,debug.traceback)
 if not reused then donor:Remove()end
 if ok then victim.HKHeldDeathPose=pose;return pose end
 ErrorNoHalt("Halloween Knife death pose: "..tostring(pose).."\n")
end
