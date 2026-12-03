local MODEL = "models/player/myers_classic/myers_classic.mdl"
local states = setmetatable({}, {__mode = "k"})
local function updateAppearance(ent)
	if ent:GetModel() ~= MODEL then return end
	local state = states[ent]
	if not state then
		state = {indices = {}, groups = {}}
		for index, name in ipairs(ent:GetMaterials()) do
			state.indices[name:match("[^/]+$"):lower()] = index - 1
		end
		for _, name in ipairs({"mask", "green_suit", "black_mask_hair", "white_pupils", "face_blur"}) do
			state.groups[name] = ent:FindBodygroupByName(name)
		end
		states[ent] = state
	end
	if state.groups.mask < 0 then return end
	local unmasked = ent:GetBodygroup(state.groups.mask) == 1
	local green = ent:GetBodygroup(state.groups.green_suit) == 1
	local black = not unmasked and ent:GetBodygroup(state.groups.black_mask_hair) == 1
	local white = not unmasked and ent:GetBodygroup(state.groups.white_pupils) == 1
	local blurred = unmasked and ent:GetBodygroup(state.groups.face_blur) == 1
	local key = tostring(unmasked) .. tostring(green) .. tostring(black) .. tostring(white) .. tostring(blurred)
	if state.key == key then return end
	state.key = key
	local overrides = {
		mi_myers_1978_eyeshadow = "",
		mi_myers_face = unmasked and "classic_hidden" or "",
		mi_myers_eye = unmasked and "classic_hidden" or "",
		mi_myers_teeth = unmasked and "classic_hidden" or "",
		mi_lacrimal_fluid_kil = unmasked and "classic_hidden" or "",
		mi_eyelashes_s_sparse = unmasked and "classic_hidden" or "",
		unmasked_face = not unmasked and "classic_hidden" or "",
		unmasked_eye = not unmasked and "classic_hidden" or "",
		unmasked_iris = not unmasked and "classic_hidden" or "",
		unmasked_teeth = not unmasked and "classic_hidden" or "",
		unmasked_hair = not unmasked and "classic_hidden" or "",
		unmasked_lashes = (not unmasked or blurred) and "classic_hidden" or "",
		mi_myers_1978_hair = black and "classic_black_hair" or "",
		mi_myers_1978_suit = green and "classic_green_suit" or "",
		classic_blood = unmasked and "classic_hidden" or "",
		classic_white_pupils = unmasked and "classic_hidden" or "",
	}
	for name, material in pairs(overrides) do
		local index = state.indices[name]
		if index then
			ent:SetSubMaterial(index, material ~= "" and "models/myers_classic/" .. material or nil)
		end
	end
end
hook.Add("PrePlayerDraw", "whynot/classic/combine-appearance", updateAppearance)
timer.Create("whynot/classic/combine-props", 0.05, 0, function()
	for _, ent in ipairs(ents.FindByModel(MODEL)) do updateAppearance(ent) end
end)
