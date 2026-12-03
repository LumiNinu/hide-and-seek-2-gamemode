local MODEL = "models/player/myers_classic/myers_classic.mdl"
local states = setmetatable({}, {__mode = "k"})
local function animateFace(ent)
	if ent:GetModel() ~= MODEL then return end
	local group = ent:FindBodygroupByName("mask")
	if group < 0 then return end
	local state = states[ent]
	if not state then
		state = {
			blink = ent:GetFlexIDByName("blink"),
			jaw = ent:GetFlexIDByName("jaw_open"),
		}
		states[ent] = state
	end
	if state.blink == nil or state.jaw == nil then return end
	local blurGroup = ent:FindBodygroupByName("face_blur")
	local blurred = blurGroup >= 0 and ent:GetBodygroup(blurGroup) == 1
	ent:SetFlexScale(blurred and 0 or 1)
	local unmasked = ent:GetBodygroup(group) == 1 and not blurred
	local phase = (CurTime() + ent:EntIndex() * 0.17) % 4.7
	local blink = unmasked and math.max(0, 1 - math.abs(phase - 0.13) / 0.13) or 0
	local jaw = 0
	if unmasked and ent:IsPlayer() and ent:IsSpeaking() then
		jaw = math.Clamp(ent:VoiceVolume() * 3, 0, 1)
	end
	ent:SetFlexWeight(state.blink, blink)
	ent:SetFlexWeight(state.jaw, jaw)
end
hook.Add("PrePlayerDraw", "whynot/classic/animate-face", animateFace)
timer.Create("whynot/classic/animate-props", 0.03, 0, function()
	for _, ent in ipairs(ents.FindByModel(MODEL)) do
		if not ent:IsPlayer() then animateFace(ent) end
	end
end)

hook.Add("PreDrawOpaqueRenderables", "whynot/classic/freeze-blurred-face", function()
	for _, ent in ipairs(ents.FindByModel(MODEL)) do
		local group = ent:FindBodygroupByName("face_blur")
		if group >= 0 and ent:GetBodygroup(group) == 1 then
			ent:SetFlexScale(0)
			for flex = 0, ent:GetFlexNum() - 1 do
				ent:SetFlexWeight(flex, 0)
			end
		end
	end
end)
