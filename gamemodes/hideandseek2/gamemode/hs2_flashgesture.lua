-- GCAL advances Shaky. HS2 draws the model in its own first-person passes.
local FLASH_ANIM = "hs2_shaky_flashlight"
local TRACK = "hs2_shaky_flashlight"
local DEPLOY = "shaky_flashlight_deploy"
local IDLE = "shaky_flashlight_idle"
local HOLSTER = "shaky_flashlight_holster"
local LEFT_HAND = "ValveBiped.Bip01_L_Hand"

local gesture = {}
HS2.FlashGesture = gesture

local function Backend()
	local layer = HS2.GCAL
	if istable(layer) and layer.ManualFirstPersonDraw and isfunction(layer.PlaySegment) then return layer end
end

local function OwnedTrack(layer)
	local track = layer and layer:GetTrack(TRACK)
	if track and track.name == FLASH_ANIM then return track end
end

function gesture.IsPlaying()
	return IsValid(gesture.GetModel())
end

function gesture.GetModel()
	local track = OwnedTrack(Backend())
	return track and track.model
end

function gesture.Stop()
	local layer = Backend()
	if OwnedTrack(layer) then layer:StopTrack(TRACK) end
end

function gesture.Release()
	local layer = Backend()
	local track = OwnedTrack(layer)
	if track and not track.lastSegment then layer:SetCycle(TRACK, 1) end
end

function gesture.Play()
	local layer = Backend()
	if not layer then return "GCAL: " .. (HS2.GCALStatus or "embedded loader not initialized"), 1 end
	local ply = LocalPlayer()
	local weapon = IsValid(ply) and ply:GetActiveWeapon()
	if not IsValid(weapon) or weapon:GetHoldType() == "duel" then
		return "weapon blocks the gesture"
	end
	for id, track in pairs(layer.ActiveTracks) do
		if id ~= "legs" and id ~= TRACK and IsValid(track.model) then return "other gesture active" end
	end
	if not file.Exists(HS2_FLASH_MODEL, "GAME") then return "model file missing: " .. HS2_FLASH_MODEL, 1 end

	if not layer:GetAnim(FLASH_ANIM) then
		layer:RegisterAnim(FLASH_ANIM, {
			model = HS2_FLASH_MODEL, sequence = DEPLOY,
			lerp_peak = 0.75, lerp_speed_in = 0.65, lerp_speed_out = 0.25,
			lerp_curve = 1.25, speed = 1, segmented = true,
			manual_firstperson_draw = true, local_only = true, thirdperson = false,
			cambone = false, gun_mode = "none", addon_name = "Hide and Seek 2",
		})
	end

	layer:Play(FLASH_ANIM, TRACK)
	if gesture.IsPlaying() then return "GCAL gesture started", 0.25 end
	return "GCAL rejected or suppressed the gesture", 1
end

local shouldHold
function gesture.SetHoldTest(test)
	shouldHold = test
end

hook.Add("GCALSegmentFinish", "HS2_ShakySegment", function(id, name, _, last)
	if id ~= TRACK or name ~= FLASH_ANIM or last then return end
	local layer = Backend()
	local track = OwnedTrack(layer)
	if not track then return end
	local hold = shouldHold and shouldHold()
	track.speed = hold and 0.2 or 1.4
	if not layer:PlaySegment(TRACK, hold and IDLE or HOLSTER, not hold) then
		layer:QuitHolding(TRACK, FLASH_ANIM)
	end
end)

hook.Add("GCALTrackStarted", "HS2_ShakyYield", function(id)
	if id ~= TRACK and id ~= "legs" then gesture.Stop() end
end)
hook.Add("HS2_ClientCharacterFXReset", "HS2_ShakyStop", gesture.Stop)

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

local function ApplyFlashPose(vm, gesture, weight)
	local map = FlashBoneMap(vm, gesture)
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

local function IsApexHands(vm, weapon)
	return IsValid(vm) and IsValid(weapon) and weapon:GetClass() == "hs2_hands"
		and string.lower(vm:GetModel() or "") == "models/weapons/c_arms_apex.mdl"
end

local function UsesKitPass(ply)
	local id = ply:GetNWString("HS2_CharID", "")
	return id == "survivor_luck" or id == "survivor_nightguard"
end

local copy
local hiddenApex
local zeroScale = Vector(0, 0, 0)
local normalScale = Vector(1, 1, 1)

local function ClearCopy()
	if IsValid(copy) then copy:Remove() end
	copy = nil
end

local function EnsureFlashHands(ply, source)
	local hands = ply:GetHands()
	if not IsValid(hands) then return end
	local model = hands:GetModel()
	if not model or model == "" then return end

	if not IsValid(copy) or copy:GetModel() ~= model or copy:GetParent() ~= source then
		ClearCopy()
		copy = ClientsideModel(model, RENDERGROUP_VIEWMODEL)
		if not IsValid(copy) then return end
		copy:SetNoDraw(true)
		copy:SetParent(source)
		copy:AddEffects(EF_BONEMERGE)
		copy:SetupBones()
		for i = 0, (copy:GetBoneCount() or 0) - 1 do
			local name = copy:GetBoneName(i)
			if name and string.find(name, "_R_", 1, true) then copy:ManipulateBoneScale(i, zeroScale) end
		end
	end
	copy:SetSkin(hands:GetSkin())
	for i = 0, math.min(hands:GetNumBodyGroups(), copy:GetNumBodyGroups()) - 1 do
		copy:SetBodygroup(i, hands:GetBodygroup(i))
	end
	return copy
end

local function RestoreApexHands()
	local hidden = hiddenApex
	hiddenApex = nil
	if not hidden or not IsValid(hidden.entity) then return end
	for bone, scale in pairs(hidden.scales) do hidden.entity:ManipulateBoneScale(bone, scale) end
	hidden.entity:InvalidateBoneCache()
end

hook.Add("PreDrawPlayerHands", "HS2_ShakyApexLeft", function(hands, vm, ply, weapon)
	RestoreApexHands()
	if ply ~= LocalPlayer() or not IsValid(hands) or not IsApexHands(vm, weapon) or UsesKitPass(ply) then return end
	local source = gesture.GetModel()
	if not IsValid(source) or not IsValid(EnsureFlashHands(ply, source)) then return end
	local scales = {}
	for i = 0, (hands:GetBoneCount() or 0) - 1 do
		local name = hands:GetBoneName(i)
		if name and string.find(name, "_L_", 1, true) then
			scales[i] = hands:GetManipulateBoneScale(i) or normalScale
			hands:ManipulateBoneScale(i, zeroScale)
		end
	end
	hiddenApex = {entity = hands, scales = scales}
	hands:InvalidateBoneCache()
end)

hook.Add("PostDrawPlayerHands", "HS2_ShakyApexLeft", RestoreApexHands)
hook.Add("PreDrawViewModels", "HS2_ShakyApexRestore", RestoreApexHands)
hook.Add("GCALTrackStopped", "HS2_ShakyCleanup", function(id)
	if id ~= TRACK then return end
	RestoreApexHands()
	ClearCopy()
end)

function gesture.Draw(vm, ply, weapon, kitPass)
	local track = OwnedTrack(Backend())
	if not track or ply ~= LocalPlayer() or not IsValid(vm) or not IsValid(weapon)
		or not IsValid(track.model) then return end
	local source = track.model
	local apex = not kitPass and IsApexHands(vm, weapon)
	if kitPass then
		source:SetPos(EyePos())
		source:SetAngles(EyeAngles())
	else
		source:SetPos(vm:GetPos())
		source:SetAngles(vm:GetAngles())
	end
	source:InvalidateBoneCache()
	source:SetupBones()
	source:DrawModel()

	local kitHands = kitPass and (not vm:LookupBone(LEFT_HAND)
		or string.StartWith(string.GetFileFromFilename(vm:GetModel() or ""), "c_"))
	if apex or kitHands then
		local leftHands = EnsureFlashHands(ply, source)
		if IsValid(leftHands) then
			leftHands:InvalidateBoneCache()
			leftHands:SetupBones()
			leftHands:DrawModel()
		end
	else
		ClearCopy()
	end
	if not apex and (not isfunction(weapon.GetStatus) or weapon:GetStatus() ~= 5) then
		local weight = 1 - math.pow(math.Clamp(track.lerpVal, 0, 1), track.lerpCurve)
		ApplyFlashPose(vm, source, weight)
	end
end

hook.Add("PostDrawViewModel", "HS2_ShakyDraw", function(vm, ply, weapon)
	if ply == LocalPlayer() and not UsesKitPass(ply) then gesture.Draw(vm, ply, weapon) end
end)

hook.Add("ShutDown", "HS2_ShakyCleanup", function()
	RestoreApexHands()
	ClearCopy()
end)

local function DescribeRig(ent)
	if not IsValid(ent) then return "none" end
	return (ent:GetModel() or "unknown") .. " leftHand=" .. tostring(ent:LookupBone(LEFT_HAND) ~= nil)
end

function gesture.PrintStatus(ply)
	local vm, weapon = ply:GetViewModel(), ply:GetActiveWeapon()
	local layer = Backend()
	local track = OwnedTrack(layer)
	print("[HS2 FLASH] gcal=" .. tostring(layer ~= nil)
		.. " source=" .. (HS2.GCALStatus or "uninitialized")
		.. " track=" .. tostring(track and track.curSegment or "none")
		.. " cycle=" .. tostring(track and track.cycle or 0))
	print("[HS2 FLASH] weapon=" .. (IsValid(weapon) and weapon:GetClass() or "none")
		.. " kitDrawPass=" .. tostring(UsesKitPass(ply))
		.. " vm=" .. DescribeRig(vm) .. " hands=" .. DescribeRig(ply:GetHands()))

	if not file.Exists(HS2_FLASH_MODEL, "GAME") then
		print("[HS2 FLASH] missing model " .. HS2_FLASH_MODEL)
		return
	end
	local source = gesture.GetModel()
	local temporary = not IsValid(source)
	if temporary then
		source = ClientsideModel(HS2_FLASH_MODEL, RENDERGROUP_VIEWMODEL)
		if not IsValid(source) then print("[HS2 FLASH] unable to create gesture model") return end
		source:SetNoDraw(true)
		source:SetupBones()
	end
	print("[HS2 FLASH] rig=" .. DescribeRig(source)
		.. " deploy=" .. tostring(source:LookupSequence(DEPLOY))
		.. " idle=" .. tostring(source:LookupSequence(IDLE))
		.. " holster=" .. tostring(source:LookupSequence(HOLSTER))
		.. " attachment2=" .. tostring(source:GetAttachment(2) ~= nil))
	if temporary then source:Remove() end
end

return gesture
