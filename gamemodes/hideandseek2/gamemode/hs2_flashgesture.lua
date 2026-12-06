-- Local animation contract for Shaky. The flashlight light and networking live in hs2_gear.lua.
local FLASH_ANIM = "hs2_shaky_flashlight"
local DEPLOY = "shaky_flashlight_deploy"
local IDLE = "shaky_flashlight_idle"
local HOLSTER = "shaky_flashlight_holster"
local LEFT_HAND = "ValveBiped.Bip01_L_Hand"

local gesture = {}
HS2.FlashGesture = gesture

local function LegacyBackend()
	if HS2_GCALPresent() then return end
	local vm = rawget(_G, "VManip")
	if istable(vm) and isfunction(vm.DrawHS2Gesture) and isfunction(vm.PlayAnim)
		and isfunction(vm.GetCurrentAnim) and isfunction(vm.IsActive) then return vm end
end

-- Remote clients can receive the pack without the generic loader's file listing.
if not HS2_GCALPresent() and not LegacyBackend() then
	local ok, err = pcall(include, "addons/pack3_vmanip/lua/autorun/client/cl_vmanip.lua")
	if not ok then ErrorNoHalt("[HS2 FLASH] VManip load failed: " .. tostring(err) .. "\n") end
end

local function OwnedBackend()
	local vm = LegacyBackend()
	if vm and vm:IsActive() and vm:GetCurrentAnim() == FLASH_ANIM then return vm end
end

function gesture.IsPlaying()
	return OwnedBackend() ~= nil
end

function gesture.GetModel()
	local vm = OwnedBackend()
	if vm then return vm:GetVMGesture() end
end

function gesture.Stop()
	local vm = OwnedBackend()
	if vm then vm:Remove() end
end

function gesture.Release()
	local vm = OwnedBackend()
	if vm and not vm.LastSegment then vm:SetCycle(1) end
end

function gesture.Draw(viewmodel, ply, weapon)
	local vm = OwnedBackend()
	if vm then vm:DrawHS2Gesture(viewmodel, ply, weapon) end
end

function gesture.Play()
	local vm = LegacyBackend()
	if not vm then
		return HS2_GCALPresent() and "GCAL mounted, Shaky adapter pending" or "HS2 VManip bridge unavailable", 1
	end
	if vm:IsActive() then return "other gesture active" end
	if not file.Exists(HS2_FLASH_MODEL, "GAME") then return "model file missing: " .. HS2_FLASH_MODEL, 1 end

	if not vm:GetAnim(FLASH_ANIM) then
		vm:RegisterAnim(FLASH_ANIM, {
			model = string.sub(HS2_FLASH_MODEL, #"models/" + 1),
			sequence = DEPLOY,
			lerp_peak = 0.75, lerp_speed_in = 0.65, lerp_speed_out = 0.25,
			lerp_curve = 1.25, speed = 1, startcycle = 0, loop = false,
			sounds = {}, segmented = true, preventquit = false,
			locktoply = false, cam_angint = {0, 0, 0},
		})
	end

	if vm:PlayAnim(FLASH_ANIM) then return "gesture started", 0.25 end
	return "VManip rejected PlayAnim (model, sequence or weapon restriction)", 1
end

local shouldHold
function gesture.SetHoldTest(test)
	shouldHold = test
end

hook.Add("VManipSegmentFinish", "HS2_ShakySegment", function(name, _, last)
	if name ~= FLASH_ANIM or last then return end
	local vm = OwnedBackend()
	if not vm then return end
	local hold = shouldHold and shouldHold()
	if vm:PlaySegment(hold and IDLE or HOLSTER, not hold) then
		vm.Speed = hold and 0.2 or 1.4
	else
		vm:QuitHolding(FLASH_ANIM)
	end
end)

local function DescribeRig(ent)
	if not IsValid(ent) then return "none" end
	return (ent:GetModel() or "unknown") .. " leftHand=" .. tostring(ent:LookupBone(LEFT_HAND) ~= nil)
end

function gesture.PrintStatus(ply)
	local vm, weapon = ply:GetViewModel(), ply:GetActiveWeapon()
	local layer = rawget(_G, "GCAL")
	local gcalReady = istable(layer) and isfunction(layer.RegisterAnim) and isfunction(layer.GetTrack)
		and isfunction(layer.Play) and isfunction(layer.PlaySegment)
	local post = hook.GetTable().PostDrawViewModel or {}
	local draw = post.VManip
	local renderer = isfunction(draw) and debug.getinfo(draw, "S")
	print("[HS2 FLASH] gcalMounted=" .. tostring(HS2_GCALPresent()) .. " gcalNativeAPI=" .. tostring(not not gcalReady)
		.. " hs2VManip=" .. tostring(LegacyBackend() ~= nil)
		.. " renderHook=" .. tostring(renderer and renderer.short_src or "none"))

	local id = ply:GetNWString("HS2_CharID", "")
	local kitPass = id == "survivor_luck" or id == "survivor_nightguard"
	print("[HS2 FLASH] weapon=" .. (IsValid(weapon) and weapon:GetClass() or "none")
		.. " kitDrawPass=" .. tostring(kitPass) .. " vm=" .. DescribeRig(vm) .. " hands=" .. DescribeRig(ply:GetHands()))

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
	end
	print("[HS2 FLASH] rig=" .. DescribeRig(source)
		.. " deploy=" .. tostring(source:LookupSequence(DEPLOY))
		.. " idle=" .. tostring(source:LookupSequence(IDLE))
		.. " holster=" .. tostring(source:LookupSequence(HOLSTER))
		.. " attachment2=" .. tostring(source:GetAttachment(2) ~= nil))
	if temporary then source:Remove() end
end

return gesture
