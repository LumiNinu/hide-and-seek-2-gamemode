local blood = HalloweenKnifeBlood or {}
HalloweenKnifeBlood = blood
if blood.ClearClothMeshes then blood.ClearClothMeshes() end
if blood.RestoreClothing then blood.RestoreClothing() end
timer.Remove("myers/blood/free-cloth-meshes")
hook.Remove("PostCleanupMap", "myers/blood/free-cloth-meshes")
hook.Remove("ShutDown", "myers/blood/free-cloth-meshes")
hook.Remove("PostDrawTranslucentRenderables", "myers/blood/actor-marks")
blood.ActorMarks = setmetatable({}, {__mode = "k"})
blood.CreateClothPatch, blood.DrawClothPatch, blood.ClothMatrices = nil, nil, nil
blood.ClearClothMeshes = nil
local MAX_ACTORS = 64
local MAX_MATERIALS = 256
local layers, materialCache = {}, {}
local states, queue = {}, {}
local materialCount, actorCount = 0, 0
local stats = {applications = 0, totalMilliseconds = 0, maxMilliseconds = 0}
blood.ClothingStats = stats
local splatter = Material("decals/blood1")
local CLOTHING = {"suit", "shirt", "jacket", "coat", "cloth", "citizen_sheet", "uniform",
	"pants", "vest", "jeans", "trouser", "outfit", "torso", "armor"}
local EXCLUDED = {"eye", "face", "head", "hair", "mouth", "teeth", "mask", "skin", "pupil",
	"glint", "invis", "fluid", "hand", "flesh"}
local function matches(name, words)
	for _, word in ipairs(words) do if string.find(name, word, 1, true) then return true end end
	return false
end
local function restore(actor, state)
	if not IsValid(actor) then return end
	for index, slot in pairs(state.slots) do
		local current = actor:GetSubMaterial(index)
		-- Some client builds return the server override instead of the local one.
		if current == slot.applied or current == slot.original then actor:SetSubMaterial(index, slot.original) end
	end
end
function blood.RestoreClothing()
	for actor, state in pairs(states) do restore(actor, state) end
	states, queue, actorCount = {}, {}, 0
end
local function forget(actor)
	local state = states[actor]
	if not state then return end
	restore(actor, state)
	states[actor] = nil
	actorCount = actorCount - 1
end
local function schedule(actor, state)
	if state.queued then return end
	if #queue >= MAX_ACTORS then
		local dropped = table.remove(queue, 1)
		if states[dropped] then states[dropped].queued = false end
	end
	state.queued = true
	queue[#queue + 1] = actor
end
function blood.SoakClothingActor(actor, amount)
	if not IsValid(actor) then return end
	local state = states[actor]
	if state and (state.model ~= actor:GetModel() or state.skin ~= actor:GetSkin()) then
		forget(actor)
		state = nil
	end
	if not state then
		if actorCount >= MAX_ACTORS then
			local oldest, time
			for entity, entry in pairs(states) do
				if not time or entry.updated < time then oldest, time = entity, entry.updated end
			end
			if oldest then forget(oldest) end
		end
		state = {model = actor:GetModel(), skin = actor:GetSkin(), slots = {}, hits = 0, updated = CurTime()}
		states[actor] = state
		actorCount = actorCount + 1
	end
	if CurTime() < (state.nextHit or 0) then return end
	state.nextHit = CurTime() + 0.15
	state.hits = math.min(state.hits + math.max(amount or 1, 0.5), 4)
	state.updated = CurTime()
	local level = math.Clamp(math.ceil(state.hits), 1, 4)
	if state.level ~= level then state.level = level schedule(actor, state) end
	actor.HKHasTrailingBlood = true
end
local function cloneMaterial(sourceName, level)
	local key = sourceName .. ":" .. level
	if materialCache[key] then return materialCache[key] end
	if materialCount >= MAX_MATERIALS then return end
	local source = Material(string.TrimLeft(sourceName, "!"))
	if source:IsError() or not source:GetTexture("$basetexture") then return end
	if not string.find(source:GetShader(), "VertexLitGeneric", 1, true) then return end
	local values = source:GetKeyValues()
	for name, value in pairs(values) do
		if type(value) == "ITexture" then values[name] = value:GetName() end
		if string.sub(name, 1, 6) == "$flags" then values[name] = nil end
	end
	values["$detail"] = layers[level]:GetName()
	values["$detailblendmode"] = "0"
	values["$detailblendfactor"] = "1"
	values["$detailscale"] = "1"
	materialCount = materialCount + 1
	local name = "myers_cloth_soak_v69_" .. util.CRC(key)
	local material = CreateMaterial(name, "VertexLitGeneric", values)
	materialCache[key] = "!" .. material:GetName()
	return materialCache[key]
end
local function apply(actor, state)
	local names = actor:GetMaterials()
	local hasClothing = false
	for _, name in ipairs(names) do
		if matches(string.lower(name), CLOTHING) then hasClothing = true break end
	end
	for number, name in ipairs(names) do
		local lower = string.lower(name)
		if not matches(lower, EXCLUDED) and (not hasClothing or matches(lower, CLOTHING)) then
			local index = number - 1
			local slot = state.slots[index]
			if not slot then
				local original = actor:GetSubMaterial(index)
				slot = {original = original, source = original ~= "" and original or name}
				state.slots[index] = slot
			end
			-- Respect material overrides installed later by another addon.
			local current = actor:GetSubMaterial(index)
			if current == slot.original or current == slot.applied then
				local replacement = cloneMaterial(slot.source, state.level)
				if replacement then
					slot.applied = replacement
					actor:SetSubMaterial(index, replacement)
				end
			end
		end
	end
end
-- Four shared 256px detail masks; the model's original UVs and GPU skinning
-- handle clothing shape and every animation without another model draw.
local nextLayer = 1
hook.Add("PostRender", "myers/blood/prepare-clothing-masks", function()
	if nextLayer > 4 then
		hook.Remove("PostRender", "myers/blood/prepare-clothing-masks")
		return
	end
	local target = GetRenderTarget("myers_cloth_soak_mask_v69_" .. nextLayer, 256, 256)
	render.PushRenderTarget(target)
	render.Clear(128, 128, 128, 255, true, true)
	cam.Start2D()
	surface.SetMaterial(splatter)
	surface.SetDrawColor(255, 255, 255, 255)
	for index = 1, nextLayer * 2 do
		local size = 46 + nextLayer * 12
		surface.DrawTexturedRect((index * 47) % 180, (index * 71) % 180, size, size * 1.2)
	end
	cam.End2D()
	render.PopRenderTarget()
	layers[nextLayer] = target
	nextLayer = nextLayer + 1
end)
timer.Create("myers/blood/apply-clothing", 0.05, 0, function()
	if not layers[4] or #queue == 0 then return end
	local actor = table.remove(queue, 1)
	local state = states[actor]
	if not state then return end
	state.queued = false
	if not IsValid(actor) or actor:GetModel() ~= state.model or actor:GetSkin() ~= state.skin then
		forget(actor)
		return
	end
	local started = SysTime()
	apply(actor, state)
	local elapsed = (SysTime() - started) * 1000
	stats.applications = stats.applications + 1
	stats.totalMilliseconds = stats.totalMilliseconds + elapsed
	stats.maxMilliseconds = math.max(stats.maxMilliseconds, elapsed)
end)
timer.Create("myers/blood/clean-clothing", 1, 0, function()
	for actor, state in pairs(states) do
		if not IsValid(actor) or actor:GetModel() ~= state.model or actor:GetSkin() ~= state.skin
			or (actor:IsPlayer() and not actor:Alive()) then forget(actor) end
	end
end)
function blood.TransferClothing(actor, ragdoll)
	local state = states[actor]
	if not state or not IsValid(ragdoll) or ragdoll:GetModel() ~= state.model then return end
	local copied = {model = state.model, skin = ragdoll:GetSkin(), slots = {}, hits = state.hits,
		level = state.level, updated = CurTime()}
	for index, slot in pairs(state.slots) do
		copied.slots[index] = {source = slot.source, original = slot.original, applied = slot.applied}
	end
	if not states[ragdoll] then actorCount = actorCount + 1 end
	states[ragdoll] = copied
	schedule(ragdoll, copied)
end
hook.Add("PostCleanupMap", "myers/blood/restore-clothing", blood.RestoreClothing)
hook.Add("ShutDown", "myers/blood/restore-clothing", blood.RestoreClothing)
