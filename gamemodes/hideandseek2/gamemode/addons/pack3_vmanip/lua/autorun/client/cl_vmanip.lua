--[[
More detail on stuff in lua/vmanip/vmanip_baseanims.lua

Please keep in mind that you do not fire events *through vmanip*. Think of it as a fully
clientside animation system. So instead, you request to play an anim, and if the request
went through (true return value), you do your thing

You probably don't need to snoop around this file, but feel free
]]

VManip={}
VMLegs={}
local curtime=0
local HS2_FLASH_GESTURE = "hs2_shaky_flashlight"
local RestoreApexHands

local function LerpC(t,a,b,powa) --Non linear lerping

return a + (b - a) * math.pow(t,powa)

end

local properang = Angle(-79.750,0,-90)
local leftarmbones={"ValveBiped.Bip01_L_UpperArm",
"ValveBiped.Bip01_L_Forearm",
"ValveBiped.Bip01_L_Hand",
"ValveBiped.Bip01_L_Wrist",
"ValveBiped.Bip01_L_Ulna",
"ValveBiped.Bip01_L_Finger4",
"ValveBiped.Bip01_L_Finger41",
"ValveBiped.Bip01_L_Finger42",
"ValveBiped.Bip01_L_Finger3",
"ValveBiped.Bip01_L_Finger31",
"ValveBiped.Bip01_L_Finger32",
"ValveBiped.Bip01_L_Finger2",
"ValveBiped.Bip01_L_Finger21",
"ValveBiped.Bip01_L_Finger22",
"ValveBiped.Bip01_L_Finger1",
"ValveBiped.Bip01_L_Finger11",
"ValveBiped.Bip01_L_Finger12",
"ValveBiped.Bip01_L_Finger0",
"ValveBiped.Bip01_L_Finger01",
"ValveBiped.Bip01_L_Finger02"}

local playermodelbonesupper={"ValveBiped.Bip01_L_Forearm",
"ValveBiped.Bip01_L_UpperArm",
"ValveBiped.Bip01_L_Clavicle",
"ValveBiped.Bip01_L_Hand",
"ValveBiped.Bip01_Spine4",
"ValveBiped.Bip01_Neck1",
"ValveBiped.Bip01_Head1",
"ValveBiped.Bip01_L_Finger4",
"ValveBiped.Bip01_L_Finger41",
"ValveBiped.Bip01_L_Finger42",
"ValveBiped.Bip01_L_Finger3",
"ValveBiped.Bip01_L_Finger31",
"ValveBiped.Bip01_L_Finger32",
"ValveBiped.Bip01_L_Finger2",
"ValveBiped.Bip01_L_Finger21",
"ValveBiped.Bip01_L_Finger22",
"ValveBiped.Bip01_L_Finger1",
"ValveBiped.Bip01_L_Finger11",
"ValveBiped.Bip01_L_Finger12",
"ValveBiped.Bip01_L_Finger0",
"ValveBiped.Bip01_L_Finger01",
"ValveBiped.Bip01_L_Finger02",
"ValveBiped.Bip01_R_Forearm",
"ValveBiped.Bip01_R_UpperArm",
"ValveBiped.Bip01_R_Clavicle",
"ValveBiped.Bip01_R_Hand",
"ValveBiped.Bip01_R_Finger4",
"ValveBiped.Bip01_R_Finger41",
"ValveBiped.Bip01_R_Finger42",
"ValveBiped.Bip01_R_Finger3",
"ValveBiped.Bip01_R_Finger31",
"ValveBiped.Bip01_R_Finger32",
"ValveBiped.Bip01_R_Finger2",
"ValveBiped.Bip01_R_Finger21",
"ValveBiped.Bip01_R_Finger22",
"ValveBiped.Bip01_R_Finger1",
"ValveBiped.Bip01_R_Finger11",
"ValveBiped.Bip01_R_Finger12",
"ValveBiped.Bip01_R_Finger0",
"ValveBiped.Bip01_R_Finger01"}

local tableintensity={1,1,1}
VManip.Reset = function()
	VManip.Anims={}
	VManip.VMGesture=nil
	VManip.AssurePos=false
	VManip.LockToPly=false
	VManip.LockZ=0
	VManip.VMCam=nil
	VManip.Cam_Ang=properang
	VManip.Cam_AngInt=nil
	VManip.StartCycle=0
	VManip.Cycle=0
	VManip.CurGesture=nil
	VManip.CurGestureData=nil
	VManip.GestureMatrix=nil
	VManip.Lerp_Peak=nil
	VManip.Lerp_Speed_In=nil
	VManip.Lerp_Speed_Out=nil
	VManip.Lerp_Curve=nil
	VManip.Duration=0
	VManip.HoldTime=nil
	VManip.HoldQuit=false
	VManip.PreventQuit=false
	VManip.QueuedAnim=nil
	VManip.Segmented=false
	VManip.SegmentFinished=false
	VManip.CurSegment=nil
	VManip.LastSegment=false
	VManip.SegmentCount=0
	VManip.CurSegmentSequence=nil
	VManip.GesturePastHold=false
	VManip.GestureOnHold=false
	VManip.Attachment=nil
end
VManip.Remove = function()
	if VManip:IsActive() then hook.Run("VManipPreRemove",VManip:GetCurrentAnim()) end
	if IsValid(VManip.VMGesture) then VManip.VMGesture:Remove() end
	if IsValid(VManip.VMCam) then VManip.VMCam:Remove() end
	if RestoreApexHands then RestoreApexHands() end
	if IsValid(VManip.HS2FlashHands) then VManip.HS2FlashHands:Remove() end
	VManip.HS2FlashHands = nil
	VManip.VMGesture=nil
	VManip.AssurePos=false
	VManip.LockToPly=false
	VManip.LockZ=0
	VManip.VMCam=nil
	VManip.Cam_Ang=properang
	VManip.Cam_AngInt=nil
	VManip.Cycle=0
	VManip.StartCycle=0
	VManip.Attachment=nil
	VManip.CurGesture=nil
	VManip.CurGestureData=nil
	VManip.GestureMatrix=nil
	VManip.Lerp_Peak=nil
	VManip.Lerp_Speed_In=nil
	VManip.Lerp_Speed_Out=nil
	VManip.Duration=0
	VManip.HoldTime=nil
	VManip.HoldQuit=false
	VManip.PreventQuit=false
	VManip.QueuedAnim=nil
	VManip.Segmented=false
	VManip.SegmentFinished=false
	VManip.CurSegment=nil
	VManip.LastSegment=false
	VManip.SegmentCount=0
	VManip.CurSegmentSequence=nil
	VManip.GesturePastHold=false
	VManip.GestureOnHold=false
	hook.Run("VManipRemove")
end
VManip:Reset()

VManip.RegisterAnim = function(self,name,tbl) self.Anims[name]=tbl end
VManip.GetAnim = function(self,name) return self.Anims[name] end
VManip.IsActive = function(self) return IsValid(self.VMGesture) end
VManip.GetVMGesture = function(self) return self.VMGesture end
VManip.GetCurrentAnim = function(self) return self.CurGesture end
VManip.GetCurrentSegment = function(self) return self.CurSegment end
VManip.GetCycle = function(self) return self.Cycle end
VManip.SetCycle = function(self,newcycle) self.Cycle=newcycle end
VManip.IsSegmented = function(self) return self.Segmented end
VManip.GetSegmentCount = function(self) return self.SegmentCount end
	local function PlayVMPSound(ent,sound,anim)
		if VManip:GetCurrentAnim()==anim and ent:Alive() then
			ent:EmitSound(sound)
		end
	end
	local function PlaySoundsInTable(tbl,animname)
	
		local ply=LocalPlayer()
		for k,v in pairs(tbl) do
			timer.Simple(v, function() PlayVMPSound(ply,k,animname) end)
		end
	
	end
VManip.PlaySegment = function(self,sequence,lastsegment,soundtable)
	if self:IsActive() and self:IsSegmented() and self.SegmentFinished and !self.LastSegment then
		if self:GetVMGesture():LookupSequence(sequence)!=-1 then
			if hook.Run("VManipPrePlaySegment",self:GetCurrentAnim(),sequence,lastsegment)==false then return end
			self:GetVMGesture():ResetSequence(sequence)
			VManip.CurSegment=sequence
			self:SetCycle(0)
			VManip.SegmentFinished=false
			self.SegmentCount=self.SegmentCount+1
			if lastsegment then self.LastSegment=true VManip.Lerp_Peak = curtime + VManip.CurGestureData["lerp_peak"] end
			if soundtable then PlaySoundsInTable(soundtable,self:GetCurrentAnim()) end
			hook.Run("VManipPlaySegment",self:GetCurrentAnim(),sequence,lastsegment)
			return true
		end
	end
	return false
end
VManip.IsPreventQuit = function(self) return self.PreventQuit end
VManip.QuitHolding = function(self,animtostop)
	if self:IsActive() then
		if hook.Run("VManipPreHoldQuit",self:GetCurrentAnim(),animtostop)==false then return end
		if (!animtostop and !VManip:IsPreventQuit()) or self:GetCurrentAnim()==animtostop then
			self.HoldQuit=true
			if self:IsSegmented() then self.LastSegment=true end
			hook.Run("VManipHoldQuit",self:GetCurrentAnim(),animtostop)
		end
		if self.QueuedAnim==animtostop then
			self.QueuedAnim=nil
		end
	end
end
VManip.QueueAnim = function(self,animtoqueue) if self:GetAnim(animtoqueue) then self.QueuedAnim=animtoqueue end end --For event related animations that you want to make sure will play no matter what


VMLegs.Reset = function()

	VMLegs.Anims={}
	VMLegs.LegParent=nil
	VMLegs.LegModel=nil
	VMLegs.Cycle=0
	VMLegs.StartCycle=0
	VMLegs.SeqID=nil
	VMLegs.CurLegs=nil

end
VMLegs.Remove = function()

	if IsValid(VMLegs.LegParent) then VMLegs.LegParent:Remove() end
	if IsValid(VMLegs.LegModel) then VMLegs.LegModel:Remove() end
	
	VMLegs.LegParent=nil
	VMLegs.LegModel=nil
	VMLegs.Cycle=0
	VMLegs.StartCycle=0
	VMLegs.SeqID=nil
	VMLegs.CurLegs=nil

end
VMLegs:Reset()

VMLegs.RegisterAnim = function(self,name,tbl) self.Anims[name]=tbl end
VMLegs.GetAnim = function(self,name) return self.Anims[name] end
VMLegs.IsActive = function(self) return IsValid(self.LegParent) end
VMLegs.GetCurrentAnim = function(self) return self.CurLegs end

VManip.PlayAnim = function(self,name)

local ply=LocalPlayer()
if ply:GetViewEntity() != ply and !self:IsActive() then return end
if IsValid(ply:GetActiveWeapon()) then if ply:GetActiveWeapon():GetHoldType()=="duel" then return false end --doesnt always work
else return false end
if ply:InVehicle() or !ply:Alive() then return false end
if self:IsActive() then
	if self:GetCurrentAnim() ~= HS2_FLASH_GESTURE or name == HS2_FLASH_GESTURE then return false end
	self:Remove() -- other requested gestures take priority over a cosmetic held flashlight
end

local vm=ply:GetViewModel()
if not IsValid(vm) then return false end

local bypass=hook.Run("VManipPreActCheck",name,vm)
if !bypass then
	if type(ply:GetActiveWeapon().GetStatus) == "function" then if ply:GetActiveWeapon():GetStatus() == 5 then return false end end
	if vm:GetSequenceActivity(vm:GetSequence())==ACT_VM_RELOAD then return false end
end

local animtoplay=self:GetAnim(name)
if !animtoplay then print("Invalid anim",name) return false end

if hook.Run("VManipPrePlayAnim",name)==false then return false end

curtime=CurTime()

self.Remove()
self.GesturePastHold = false
self.GestureOnHold = false
self.CurGestureData = animtoplay
self.CurGesture = name
self.Lerp_Peak = curtime + animtoplay["lerp_peak"]
vmatrixpeakinfo = animtoplay["lerp_peak"]
self.Lerp_Speed_In = animtoplay["lerp_speed_in"] or 1
self.Lerp_Speed_Out = animtoplay["lerp_speed_out"] or 1
self.Loop = animtoplay["loop"]
VManip_modelname = animtoplay["model"]
vmanipholdtime = animtoplay["holdtime"]

self.VMGesture = ClientsideModel( "models/"..VManip_modelname, RENDERGROUP_BOTH )
self.VMCam = ClientsideModel( "models/"..VManip_modelname, RENDERGROUP_BOTH ) --Saves me the headache of attachment shit

self.Cam_AngInt=animtoplay["cam_angint"] or tableintensity

if not IsValid(self.VMGesture) or not IsValid(self.VMCam) then self:Remove() return false end
self.SeqID = self.VMGesture:LookupSequence(animtoplay["sequence"] or name)
if not self.SeqID or self.SeqID < 0 then self:Remove() return false end
if animtoplay["assurepos"] then
	self.VMGesture:SetPos( ply:EyePos() )
	VManip.AssurePos=true
elseif !animtoplay["locktoply"] then
	self.VMGesture:SetPos( vm:GetPos() )
end

if animtoplay["locktoply"] then
	self.LockToPly=true
	local eyepos=ply:EyePos()
	self.VMGesture:SetAngles( ply:EyeAngles() )
	self.VMGesture:SetPos( eyepos )
	self.LockZ=eyepos.z
else
	self.VMGesture:SetAngles( vm:GetAngles() )
	self.VMGesture:SetParent(vm)
end

self.Cam_Ang=animtoplay["cam_ang"] or properang
self.VMCam:SetPos(vector_origin)
self.VMCam:SetAngles( angle_zero )

self.VMGesture:ResetSequenceInfo()
self.VMGesture:SetPlaybackRate( 1 )
self.VMGesture:ResetSequence(self.SeqID)

self.VMCam:ResetSequenceInfo()
self.VMCam:SetPlaybackRate( 1 )
self.VMCam:ResetSequence(self.SeqID)

self.VMatrixlerp=1
self.Speed=animtoplay["speed"] or 1

self.Lerp_Curve=animtoplay["lerp_curve"] or 1
self.StartCycle=animtoplay["startcycle"] or 0
self.Segmented=animtoplay["segmented"] or false
self.HoldTime=animtoplay["holdtime"] or nil
self.HoldTimeData=self.HoldTime
self.PreventQuit=animtoplay["preventquit"] or false
if self.HoldTime then self.HoldTime=curtime+self.HoldTime end
self.Cycle=self.StartCycle
self.VMGesture:SetNoDraw(true)
self.VMCam:SetNoDraw(true)
self.Duration=self.VMGesture:SequenceDuration(self.SeqID)
if animtoplay["sounds"] and animtoplay["sounds"]!={} then
	PlaySoundsInTable(animtoplay["sounds"],self.CurGesture)
end

hook.Run("VManipPostPlayAnim",name)
return true

end



VMLegs.PlayAnim = function(self,name)

if self:IsActive() then return false end
local animtoplay=self:GetAnim(name)
if !animtoplay then print("Invalid anim",name) return false end

local ply=LocalPlayer()
if LocalPlayer():ShouldDrawLocalPlayer() then return end
self.Cycle=0
self.CurLegs=name
self.Speed=animtoplay["speed"]
self.FBoost=animtoplay["forwardboost"]
self.UBoost=animtoplay["upwardboost"]
self.UBoostCache=Vector(0,0,self.UBoost)
local model=animtoplay["model"]
local vm=ply:GetViewModel()
local vmang=vm:GetAngles()
local vmpos=vm:GetPos()

self.LegParent = ClientsideModel( "models/"..model, RENDERGROUP_BOTH )
self.LegParent:SetPos( vmpos )
self.LegParent:SetParent( vm )
local legang=vm:GetAngles()
legang=Angle(0,legang.y,0)
VMLegs.LegParent:SetAngles(legang)

self.LegModel = ClientsideModel( string.Replace(ply:GetModel(),"models/models/","models/"), RENDERGROUP_TRANSLUCENT )
self.LegModel:SetPos( vmpos )
self.LegModel:SetAngles( vmang )

local plyhands=ply:GetHands()
if IsValid(plyhands) then
	self.LegModel.GetPlayerColor=plyhands.GetPlayerColor --yes, this is how you do player color. Fucking lol
end

self.LegModel:SetParent( self.LegParent )
self.LegModel:AddEffects(EF_BONEMERGE)
for i = 0, self.LegModel:GetNumBodyGroups() do
  local bodyg = ply:GetBodygroup(i)
  self.LegModel:SetBodygroup(i,bodyg)
end

for k,v in pairs(playermodelbonesupper) do
local plybone = self.LegModel:LookupBone(v)
if plybone!=nil then
self.LegModel:ManipulateBoneScale( plybone, Vector(0,0,0) )
end
end

self.SeqID = self.LegParent:LookupSequence(name)
self.LegParent:ResetSequenceInfo()
self.LegParent:SetPlaybackRate( 1 )
self.LegParent:ResetSequence(self.SeqID)

end

--#########################--


local posparentcache
local curtimecheck=0 --prevents the hook from ever running twice in the same frame
local scalevec = Vector(1,1,1)

-- Shaky supplies a stock ValveBiped animation rig, not visible hands. HS2's
-- Apex and custom c-models may have extra twist/wrist bones or non-unit scales.
-- Keep the generic VManip path untouched for every other gesture.
local flashBoneCache = setmetatable({}, {__mode = "k"})
local function FlashBoneMap(vm, gesture)
	local cached = flashBoneCache[vm]
	local model, source = vm:GetModel(), gesture:GetModel()
	if cached and cached.model == model and cached.source == source
		and cached.count == vm:GetBoneCount() then return cached end
	local map = {model = model, source = source, count = vm:GetBoneCount(), direct = {}, helper = {}}
	for i = 0, (map.count or 0) - 1 do
		local name = vm:GetBoneName(i)
		if name and string.find(name, "_L_", 1, true) then
			local b = gesture:LookupBone(name)
			if b and b >= 0 then map.direct[i] = b end
		end
	end
	for i = 0, (map.count or 0) - 1 do
		local name = vm:GetBoneName(i)
		if name and string.find(name, "_L_", 1, true) and not map.direct[i] then
			-- Unmatched helper bones follow their nearest matched parent,
			-- preserving their own local transform rather than collapsing onto it.
			local ancestor = vm:GetBoneParent(i)
			for _ = 1, map.count do
				if not ancestor or ancestor < 0 or ancestor == i then break end
				if map.direct[ancestor] then map.helper[i] = ancestor break end
				ancestor = vm:GetBoneParent(ancestor)
			end
			if not map.helper[i] then
				local fallbackName
				if string.find(name, "Ulna", 1, true) then fallbackName = "ValveBiped.Bip01_L_Forearm"
				elseif string.find(name, "Wrist", 1, true) then fallbackName = "ValveBiped.Bip01_L_Hand" end
				local fallback = fallbackName and vm:LookupBone(fallbackName)
				if fallback and map.direct[fallback] then map.helper[i] = fallback end
			end
		end
	end
	flashBoneCache[vm] = map
	return map
end

local function ApplyFlashPose(vm, gesture)
	local map = FlashBoneMap(vm, gesture)
	local weight = 1 - math.pow(math.Clamp(VManip.VMatrixlerp or 1, 0, 1), VManip.Lerp_Curve or 1)
	if weight <= 0 then return end
	local old, pose = {}, {}
	for bone, source in pairs(map.direct) do
		local from, to = vm:GetBoneMatrix(bone), gesture:GetBoneMatrix(source)
		if from and to then
			old[bone] = Matrix(from)
			local scale = from:GetScale()
			if scale.x > 0.0001 and scale.y > 0.0001 and scale.z > 0.0001 then
				local m = Matrix()
				m:SetTranslation(LerpVector(weight, from:GetTranslation(), to:GetTranslation()))
				m:SetAngles(LerpAngle(weight, from:GetAngles(), to:GetAngles()))
				m:SetScale(scale)
				pose[bone] = m
			end
		end
	end
	-- Read every original matrix before writing any bone; helper offsets must
	-- come from the unmodified destination skeleton for this frame.
	for bone, ancestor in pairs(map.helper) do
		local from, parentOld, parentNew = vm:GetBoneMatrix(bone), old[ancestor], pose[ancestor]
		if from and parentOld and parentNew then
			local scale = from:GetScale()
			if scale.x > 0.0001 and scale.y > 0.0001 and scale.z > 0.0001 then
				local pos, ang = WorldToLocal(from:GetTranslation(), from:GetAngles(),
					parentOld:GetTranslation(), parentOld:GetAngles())
				pos, ang = LocalToWorld(pos, ang, parentNew:GetTranslation(), parentNew:GetAngles())
				local m = Matrix()
				m:SetTranslation(pos)
				m:SetAngles(ang)
				m:SetScale(scale)
				pose[bone] = m
			end
		end
	end
	for bone, matrix in pairs(pose) do
		if vm:GetBoneName(bone) ~= "__INVALIDBONE__" then vm:SetBoneMatrix(bone, matrix) end
	end
end

-- The HS2 Apex VM contains animation bones, not hand geometry. Do not
-- overwrite its matrices: gmod_hands bone-merges with this animated skeleton.
-- Render the flashlight's left hand on the original Shaky rig instead,
-- just as the already-working custom kit weapon pass does.
local function IsApexHands(vm, weapon)
	return IsValid(vm) and IsValid(weapon) and weapon:GetClass() == "hs2_hands"
		and string.lower(vm:GetModel() or "") == "models/weapons/c_arms_apex.mdl"
end

local function EnsureFlashHands(ply)
	local hands = ply:GetHands()
	local gesture = VManip:GetVMGesture()
	if not IsValid(hands) or not IsValid(gesture) then return end
	local model = hands:GetModel()
	if not model or model == "" then return end
	local copy = VManip.HS2FlashHands
	if not IsValid(copy) or copy:GetModel() ~= model or copy:GetParent() ~= gesture then
		if IsValid(copy) then copy:Remove() end
		copy = ClientsideModel(model, RENDERGROUP_VIEWMODEL)
		VManip.HS2FlashHands = copy
		if not IsValid(copy) then return end
		copy:SetNoDraw(true)
		copy:SetParent(gesture)
		copy:AddEffects(EF_BONEMERGE)
		for i = 0, (copy:GetBoneCount() or 0) - 1 do
			local name = copy:GetBoneName(i)
			if name and string.find(name, "_R_", 1, true) then copy:ManipulateBoneScale(i, Vector(0, 0, 0)) end
		end
	end
	copy:SetSkin(hands:GetSkin())
	for i = 0, math.min(hands:GetNumBodyGroups(), copy:GetNumBodyGroups()) - 1 do
		copy:SetBodygroup(i, hands:GetBodygroup(i))
	end
	return copy
end

-- Temporarily hide only the original left arm for its own render pass.
-- Restore exact existing bone scales, not Vector(1,1,1), and never
-- change the Apex viewmodel's walking/running/idle animations.
local hiddenApex
local zeroScale = Vector(0, 0, 0)
RestoreApexHands = function()
	local hidden = hiddenApex
	hiddenApex = nil
	if not hidden or not IsValid(hidden.entity) then return end
	for bone, scale in pairs(hidden.scales) do
		hidden.entity:ManipulateBoneScale(bone, scale)
	end
	hidden.entity:InvalidateBoneCache()
end

hook.Add("PreDrawPlayerHands", "HS2_ShakyApexLeft", function(hands, vm, ply, weapon)
	RestoreApexHands()
	if ply ~= LocalPlayer() or not IsValid(hands) or not IsApexHands(vm, weapon) then return end
	if not VManip:IsActive() or VManip:GetCurrentAnim() ~= HS2_FLASH_GESTURE then return end
	-- Luck and Night-Guard have their own working render path even if they
	-- happen to carry hs2_hands. Do not interfere with their custom pass.
	local id = ply:GetNWString("HS2_CharID", "")
	if id == "survivor_luck" or id == "survivor_nightguard" then return end
	if not IsValid(EnsureFlashHands(ply)) then return end
	local scales = {}
	for i = 0, (hands:GetBoneCount() or 0) - 1 do
		local name = hands:GetBoneName(i)
		if name and string.find(name, "_L_", 1, true) then
			scales[i] = hands:GetManipulateBoneScale(i)
			hands:ManipulateBoneScale(i, zeroScale)
		end
	end
	hiddenApex = {entity = hands, scales = scales}
	hands:InvalidateBoneCache()
end)
hook.Add("PostDrawPlayerHands", "HS2_ShakyApexLeft", RestoreApexHands)
-- Safety cleanup if a third-party render hook interrupts the hands pass.
hook.Add("PreDrawViewModels", "HS2_ShakyApexRestore", RestoreApexHands)
hook.Add("ShutDown", "HS2_ShakyApexRestore", RestoreApexHands)

local function DrawVManipGesture(vm,ply,weapon,custom)

if not IsValid(vm) or not IsValid(ply) or not IsValid(weapon) then return end
if VManip:IsActive() then
curtime=CurTime()
if (curtime==curtimecheck and !gui.IsGameUIVisible()) then return end
curtimecheck=CurTime()

local vment = not custom and hook.Run("VManipVMEntity",ply,weapon)
if IsValid(vment) then
	vm = vment
end
local apexFlash = not custom and IsApexHands(vm, weapon) and VManip:GetCurrentAnim() == HS2_FLASH_GESTURE
if VManip:GetCurrentAnim() == HS2_FLASH_GESTURE then
	local gesture = VManip:GetVMGesture()
	if custom then
		if IsValid(gesture:GetParent()) then gesture:SetParent(nil) end
		gesture:SetPos(EyePos())
		gesture:SetAngles(EyeAngles())
	else
		if not apexFlash then
			if IsValid(VManip.HS2FlashHands) then VManip.HS2FlashHands:Remove() end
			VManip.HS2FlashHands = nil
		end
		if gesture:GetParent() ~= vm then gesture:SetParent(vm) end
		gesture:SetPos(vm:GetPos())
		gesture:SetAngles(vm:GetAngles())
	end
end

if VManip.AssurePos then --Some SWEPs have RIDICULOUS offsets
	if posparentcache!=weapon then
		posparentcache=weapon
		VManip.VMGesture:SetParent(nil)
		VManip.VMGesture:SetPos( EyePos() )
		VManip.VMGesture:SetAngles( vm:GetAngles() )
		VManip.VMGesture:SetParent(vm)
	end
end


if VManip.LockToPly then --A more cruel version of AssurePos
	local eyeang=ply:EyeAngles()
	local eyepos=EyePos()
	local vmang=vm:GetAngles()
	local finang=(eyeang-vmang)
	finang.y=0 --fucks up on 180
	local newang=eyeang+(finang*0.25)
	VManip.VMGesture:SetAngles( newang )
	VManip.VMGesture:SetPos(eyepos)
end

if !ply:Alive() then VManip:Remove() return end --fun fact, this only runs on respawn for an obvious reason
--VManip.VMGesture:FrameAdvance(FrameTime()*VManip.Speed) --shit the bed, don't use this


if VManip.Loop then
	if VManip.Cycle>=1 then VManip.Lerp_Peak = curtime + VManip.CurGestureData["lerp_peak"] VManip.Cycle=0 end
	if VManip.HoldQuit then VManip.Loop=false end
end

if !VManip.GestureOnHold then VManip.Cycle=VManip.Cycle+FrameTime()*VManip.Speed end
VManip.VMGesture:SetCycle(VManip.Cycle)
VManip.VMCam:SetCycle(VManip.Cycle)

if VManip.HoldTime then
if curtime>=VManip.HoldTime and !VManip.GestureOnHold and !VManip.GesturePastHold and !VManip.HoldQuit then
	-- local seqdur=VManip.VMGesture:SequenceDuration()
	-- VManip.Cycle=(VManip.HoldTimeData)/(seqdur) ply:ChatPrint(seqdur)
	-- VManip.VMGesture:SetCycle(VManip.Cycle)
	VManip.GestureOnHold=true
elseif VManip.HoldQuit and VManip.GestureOnHold then
	VManip.GestureOnHold=false
	VManip.GesturePastHold=true
	VManip.Lerp_Peak = curtime + VManip.CurGestureData["lerp_peak"]-VManip.CurGestureData["holdtime"]
end
end


if (curtime < VManip.Lerp_Peak or (VManip:IsSegmented() and !VManip.LastSegment)) and (!VManip.GestureOnHold or VManip.GesturePastHold) then
  VManip.VMatrixlerp = math.Clamp(VManip.VMatrixlerp-(FrameTime()*7)*VManip.Lerp_Speed_In,0,1)
elseif !VManip.Loop and (!VManip.GestureOnHold or VManip.GesturePastHold) then
  if !VManip:IsSegmented() or VManip.LastSegment then
	VManip.VMatrixlerp = math.Clamp(VManip.VMatrixlerp+(FrameTime()*7)*VManip.Lerp_Speed_Out,0,1)
  end
end

local rigpick2 = leftarmbones
local rigpick = leftarmbones

if VManip:GetCurrentAnim() == HS2_FLASH_GESTURE then
	VManip.VMGesture:InvalidateBoneCache()
end
VManip.VMGesture:SetupBones()
VManip.VMGesture:DrawModel()

-- Apex uses its own left-hand overlay. Keep the existing custom kit path intact.
if apexFlash then
	local copy = EnsureFlashHands(ply)
	if IsValid(copy) then
		copy:InvalidateBoneCache()
		copy:SetupBones()
		copy:DrawModel()
	end
elseif custom and VManip:GetCurrentAnim() == HS2_FLASH_GESTURE then
	local hands = ply:GetHands()
	local needsHands = not vm:LookupBone("ValveBiped.Bip01_L_Hand")
		or string.find(string.GetFileFromFilename(vm:GetModel() or ""), "^c_") ~= nil
	if needsHands and IsValid(hands) then
		local copy = VManip.HS2FlashHands
		if not IsValid(copy) or copy:GetModel() ~= hands:GetModel() then
			if IsValid(copy) then copy:Remove() end
			copy = ClientsideModel(hands:GetModel(), RENDERGROUP_VIEWMODEL)
			VManip.HS2FlashHands = copy
			if IsValid(copy) then
				copy:SetNoDraw(true)
				copy:SetParent(VManip.VMGesture)
				copy:AddEffects(EF_BONEMERGE)
				for i = 0, (copy:GetBoneCount() or 0) - 1 do
					local bone = copy:GetBoneName(i)
					if bone and string.find(bone, "_R_", 1, true) then copy:ManipulateBoneScale(i, Vector(0, 0, 0)) end
				end
			end
		end
		if IsValid(copy) then
			copy:SetSkin(hands:GetSkin())
			for i = 0, hands:GetNumBodyGroups() - 1 do copy:SetBodygroup(i, hands:GetBodygroup(i)) end
			copy:SetupBones()
			copy:DrawModel()
		end
	elseif IsValid(VManip.HS2FlashHands) then
		VManip.HS2FlashHands:Remove()
		VManip.HS2FlashHands = nil
	end
end

--[[The actual manipulation part below]]

if VManip:GetCurrentAnim() == HS2_FLASH_GESTURE then
	if not apexFlash and (not isfunction(weapon.GetStatus) or weapon:GetStatus() ~= 5) then ApplyFlashPose(vm, VManip.VMGesture) end
else
for k,v in pairs(rigpick) do

VManip.GestureMatrix = nil
if v == "ValveBiped.Bip01_L_Ulna" then
  local lb=VManip.VMGesture:LookupBone("ValveBiped.Bip01_L_Forearm")
  if lb then 
  VManip.GestureMatrix = VManip.VMGesture:GetBoneMatrix(lb)
  end
else
  local lb=VManip.VMGesture:LookupBone(rigpick2[k])
  if lb then
	VManip.GestureMatrix = VManip.VMGesture:GetBoneMatrix(lb)
  end
end

local VMBone = vm:LookupBone(v)
if VMBone !=nil and VManip.GestureMatrix != nil then
  local VMBoneMatrix = vm:GetBoneMatrix(VMBone)
  if VMBoneMatrix then
	local VMBoneMatrixCache = VMBoneMatrix:ToTable()
	local VMGestureMatrixCache = VManip.GestureMatrix:ToTable()
	for k,v in pairs(VMGestureMatrixCache) do
		for l,b in pairs(v) do
		VMGestureMatrixCache[k][l] = LerpC(VManip.VMatrixlerp, b, VMBoneMatrixCache[k][l],VManip.Lerp_Curve)
		end
	end
	local m = Matrix(VMGestureMatrixCache)
	m:SetScale(scalevec)
	if type(ply:GetActiveWeapon().GetStatus) == "function" then if ply:GetActiveWeapon():GetStatus() != 5 then
		vm:SetBoneMatrix(VMBone,m)
	end
	else vm:SetBoneMatrix(VMBone,m) end
  end

end
end
end -- generic VManip gesture path

if VManip.Cycle>=1 and !VManip.Loop then
	if VManip:IsSegmented() and !VManip.SegmentFinished then
		VManip.SegmentFinished=true
		hook.Run("VManipSegmentFinish",VManip:GetCurrentAnim(),VManip:GetCurrentSegment(),VManip.LastSegment,VManip:GetSegmentCount())
	elseif VManip:IsSegmented() and VManip.LastSegment then
		if VManip.VMatrixlerp>=1 then VManip:Remove() end
	elseif !VManip:IsSegmented() then
	if VManip.CurGestureData["loop"] then
		if VManip.VMatrixlerp>=1 then VManip:Remove() end
	else VManip.Remove() return
	end
	end
end

elseif VManip.QueuedAnim then

if VManip:PlayAnim(VManip.QueuedAnim) then VManip.QueuedAnim=nil end

end

end
hook.Add("PostDrawViewModel", "VManip", DrawVManipGesture)
function VManip:DrawHS2Gesture(vm, ply, weapon)
	if self:GetCurrentAnim() == HS2_FLASH_GESTURE then DrawVManipGesture(vm, ply, weapon, true) end
end

local anglef=Angle(0,1,0)
local curtimelegscheck = 0
hook.Add("PostDrawViewModel", "VMLegs", function(vm,ply,weapon) --Very basic stuff, you see

if VMLegs:IsActive() then
	curtime=CurTime()
	if (curtime==curtimelegscheck and !gui.IsGameUIVisible()) then return end
	curtimelegscheck=CurTime()

	local vment = hook.Run("VManipLegsVMEntity",ply,weapon)
	if IsValid(vment) then
		vm = vment
	end

	local legang=vm:GetAngles()
	legang=Angle(0,legang.y,0)
	VMLegs.LegParent:SetAngles(legang)
	VMLegs.LegParent:SetPos(vm:GetPos()+(legang:Forward()*VMLegs.FBoost)+VMLegs.UBoostCache)
	VMLegs.Cycle=VMLegs.Cycle+FrameTime()*VMLegs.Speed
	VMLegs.LegParent:SetCycle(VMLegs.Cycle)
	if VMLegs.Cycle>=1 then VMLegs.Remove() return end

end

end)

concommand.Add("VManip_List",function(ply) PrintTable(VManip.Anims) end)
concommand.Add("VManip_ListSimple",function(ply) for k,v in pairs(VManip.Anims) do print(k," | ",v["model"]) end end)


net.Receive("VManip_SimplePlay",function(len)

local anim=net.ReadString()
VManip:PlayAnim(anim)

end)
--[[Maybe merge these two in one message, using enums]]
net.Receive("VManip_StopHold",function(len)

local anim=net.ReadString()
if anim=="" then VManip:QuitHolding() else VManip:QuitHolding(anim) end

end)

hook.Add("NeedsDepthPass","VManip_RubatPLZ",function() --CalcView attachments need to be retrieved outside of CalcView

--Just gonna slide this in there, yea.
if VManip.QueuedAnim then
local ply=LocalPlayer()
if ply:GetViewEntity()!=ply or ply:ShouldDrawLocalPlayer() then VManip.QueuedAnim=nil end
end
--Good.

if !VManip:IsActive() then return end

if !LocalPlayer():Alive() then VManip:Remove() return end

local allatt=VManip.VMCam:GetAttachments()
if #allatt==0 then return end
local lookup=allatt[1]["id"]
local att=VManip.VMCam:GetAttachment(lookup)
VManip.Attachment=att

end)

local calcang = Angle()
hook.Add("CalcView","VManip_Cam",function(ply,origin,angles,fov,self)

if self == true then return end
if !VManip:IsActive() or !VManip.Attachment then return end
if VManip:GetCurrentAnim() == HS2_FLASH_GESTURE then return end -- never take over HS2 camera for a flashlight
if ply:GetViewEntity()!=ply or ply:ShouldDrawLocalPlayer() then return end
local view={}
local camang=VManip.Attachment.Ang-VManip.Cam_Ang
camang.x = camang.x*VManip.Cam_AngInt[1]
camang.y = camang.y*VManip.Cam_AngInt[2]
camang.z = camang.z*VManip.Cam_AngInt[3]

view.angles = angles

local hookv = hook.Run("CalcView", ply, origin, angles, fov, true)
if hookv.angles then
	hookv.angles:Add(camang)
	view.angles:Set(hookv.angles)
end

view.fov = fov or hookv.fov
view.origin = hookv.origin
return view

end)


hook.Add( "StartCommand", "VManip_PreventReload", function(ply,ucmd) --prevent reload hook
if VManip:GetCurrentAnim() == HS2_FLASH_GESTURE then
	if ply == LocalPlayer() and ucmd:KeyDown(IN_RELOAD) then VManip:Remove() end
	return
end
if VManip:IsActive() and !ply:ShouldDrawLocalPlayer() then ucmd:RemoveKey(8192) end
end)
hook.Add("TFA_PreReload", "VManip_PreventTFAReload", function(wepom,keyreleased) --prevent reload on tfa hook
if VManip:GetCurrentAnim() == HS2_FLASH_GESTURE then VManip:Remove() return end
if VManip:IsActive() then return "no" end
end)



--Time to load everythin'
local function VManip_FindAndImport()

local path="vmanip/anims/"
local anims=file.Find(path.."*.lua","lcl")

for k,v in pairs(anims) do
		include(path..v)
end
print("VManip loaded with "..table.Count(VManip.Anims).." animations")

end


hook.Add("InitPostEntity","VManip_ImportAnims",function()

VManip_FindAndImport()
hook.Remove("InitPostEntity","VManip_ImportAnims")
end)

hook.Add("VManipPreActCheck","VManipArcCWFix",function(name,vm) 

local ply=LocalPlayer()
local activewep=ply:GetActiveWeapon()
if activewep.ArcCW then
	if activewep:ShouldDrawCrosshair() or vm:GetCycle()>0.99 then return true end --crossh check is pretty rudimentary
end --vm getcycle is fucked for some reason except on some anims, makes me wonder

end)
hook.Add("VManipPrePlayAnim","VManipArcCWReload",function()

local ply=LocalPlayer()
local activewep=ply:GetActiveWeapon()
if activewep.ArcCW then
	if activewep:GetNWBool("reloading") then return false end
end

end)
hook.Add("VManipPrePlayAnim","VManipMWBaseReload",function()

local ply=LocalPlayer()
local activewep=ply:GetActiveWeapon()
if activewep.GetIsReloading then
	if activewep:GetIsReloading() then return false end
end

end)

hook.Add("VManipVMEntity", "VManipMWBase", function(ply, weapon)
	local vm = weapon.m_ViewModel
	if IsValid(vm) then
		VManip:GetVMGesture():SetPos(vm:GetPos())
		VManip:GetVMGesture():SetAngles(vm:GetAngles())
		return vm
	end
end)

hook.Add("VManipLegsVMEntity", "VManipMWBase", function(ply, weapon)
	local vm = weapon.m_ViewModel
	if IsValid(vm) then
		return vm
	end
end)

concommand.Add("VManip_FindAndImport",VManip_FindAndImport)
RunConsoleCommand("VManip_FindAndImport") --Runs it again if this file is refreshed