local ROOT = "hs2_pillpacks/"
local API = 1
local MAX_PACKS = 256
local REQUEST, CATALOG = "HS2_PillPackRequest", "HS2_PillPackCatalog"
local Registry = HS2.PillPacks or { records = {}, order = {}, forms = {}, settings = {}, badSequences = {} }
HS2.PillPacks = Registry

local function Need(condition, message)
	if not condition then error(message, 0) end
end

local function ID(value)
	return isstring(value) and #value <= 20 and value:match("^[a-z][a-z0-9_]*$")
		and not value:find("__", 1, true) and value:sub(-1) ~= "_"
end

local function Path(value)
	return isstring(value) and #value <= 220 and value:match("^[%w_][%w_./%-]*$")
		and not value:find("..", 1, true) and not value:find("//", 1, true)
		and not value:find("/%.%/") and value:sub(-1) ~= "/"
end

local function Text(value, limit)
	return isstring(value) and value:find("%S") and #value <= limit and not value:find("%z")
end

local function Number(value)
	return isnumber(value) and value > -math.huge and value < math.huge
end

local function List(value, label, limit)
	if value == nil then return {} end
	Need(istable(value) and #value <= limit, "invalid list: " .. label)
	for index in pairs(value) do
		Need(isnumber(index) and index % 1 == 0 and index >= 1 and index <= #value, "invalid list: " .. label)
	end
	for index = 1, #value do Need(value[index] ~= nil, "missing item in " .. label) end
	return value
end

local function Report(id, message)
	print("[HS2 Pill Packs] " .. id .. " — " .. message)
end

local function ReadLua(pack, relative)
	Need(Path(relative) and relative:sub(-4) == ".lua", "invalid Lua path: " .. tostring(relative))
	local path = pack.root .. relative
	Need(file.Exists(path, "LUA"), "missing Lua file: " .. path)
	pack.files[path] = true
	local result = include(path)
	Need(istable(result), path .. " must return a table")
	return result
end

local function ReadManifest(id)
	local pack = { id = id, root = ROOT .. id .. "/", files = {}, media = {}, warnings = {}, forms = {}, characters = {}, names = {} }
	local description = ReadLua(pack, "pack.lua")
	Need(description.api == API, "unsupported pack API: " .. tostring(description.api))
	Need(Text(description.name, 120), "missing pack name")
	pack.description = description
	pack.dependencies = List(description.depends, "depends", 32)
	for _, dependency in ipairs(pack.dependencies) do Need(ID(dependency), "invalid dependency: " .. tostring(dependency)) end
	pack.workshop = List(description.workshop, "workshop", 32)
	for _, item in ipairs(pack.workshop) do
		Need(isstring(item) and #item <= 20 and item:match("^[1-9]%d*$"), "Workshop IDs must be positive decimal strings")
	end
	for _, relative in ipairs(List(description.files, "files", 128)) do
		Need(Path(relative) and relative:sub(-4) == ".lua", "invalid shared Lua path: " .. tostring(relative))
		local path = pack.root .. relative
		Need(file.Exists(path, "LUA"), "missing Lua file: " .. path)
		pack.files[path] = true
	end
	return pack
end

local function Media(pack, path, required)
	Need(Path(path), "invalid resource path: " .. tostring(path))
	local folder = path:match("^([^/]+)/")
	Need(folder == "models" or folder == "materials" or folder == "sound" or folder == "particles",
		"resource outside supported content folders: " .. path)
	if HS2.Content.FileStatus(path) == "present" then
		pack.media[path] = true
		return true
	end
	Need(not required or CLIENT, "missing required resource: " .. path)
	pack.warnings[path] = true
	return false
end

local function CheckModel(pack, model, required)
	Need(Path(model) and model:sub(1, 7) == "models/" and model:sub(-4) == ".mdl", "invalid model path: " .. tostring(model))
	if not Media(pack, model, required) then return false end
	if CLIENT or util.IsValidModel(model) then return true end
	Need(not required, "engine rejected model: " .. model)
	pack.warnings[model] = true
	return false
end

local function SoundAvailable(pack, value)
	local path = value:gsub("^[@%^%*#<>%)%(]+", "")
	local suffix = path:lower():match("%.(%a+)$")
	if suffix ~= "wav" and suffix ~= "mp3" and suffix ~= "ogg" then return true end
	return Media(pack, "sound/" .. path, false)
end

local function CheckSounds(pack, form)
	Need(form.sounds == nil or istable(form.sounds), "sounds must be a table")
	for key, value in pairs(form.sounds or {}) do
		Need(isstring(key), "sound keys must be strings")
		if isstring(value) and not SoundAvailable(pack, value) then
			form.sounds[key] = nil
		elseif istable(value) then
			local sounds = {}
			for _, sound in pairs(value) do
				Need(sound == false or isstring(sound), "invalid sound variation: " .. key)
				if sound ~= false and SoundAvailable(pack, sound) then sounds[#sounds + 1] = sound end
			end
			form.sounds[key] = #sounds > 0 and sounds or nil
		end
	end
end

local function Inherit(base, name, seen)
	Need(not seen[name], "cyclic pill inheritance: " .. name)
	local original = base and isfunction(base.getPillTable) and base.getPillTable(name)
	Need(istable(original), "legacy pill or parent not registered: " .. name)
	if not original.parent then return table.Copy(original) end
	Need(isstring(original.parent), "invalid pill parent: " .. name)
	seen[name] = true
	local result = table.Merge(Inherit(base, original.parent, seen), table.Copy(original))
	seen[name] = nil
	result.parent = nil
	return result
end

local function StageSettings(pack)
	local settings = pack.description.settings or {}
	Need(istable(settings), "settings must be a table")
	pack.settings = {}
	for name, setting in pairs(settings) do
		Need(ID(name) and istable(setting), "invalid setting: " .. tostring(name))
		Need(Number(setting.min) and Number(setting.max) and Number(setting.default)
			and setting.min <= setting.default and setting.default <= setting.max, "invalid bounds for setting: " .. name)
		Need(setting.desc == nil or Text(setting.desc, 512), "invalid setting description: " .. name)
		local key = "hs2_pp_" .. pack.id .. "__" .. name
		pack.settings[key] = setting
	end
end

local function StageCharacter(pack, entry, name, model)
	if entry.character == nil then return end
	local char = entry.character
	Need(istable(char) and Text(char.name, 100), "missing character name: " .. name)
	Need(char.role == nil or char.role == "killer", "only killer costumes are supported in the HS2 roster")
	Need(not char.noPill, "pill characters must use a costume")
	Need(char.price == nil or (Number(char.price) and char.price >= 0 and char.price <= 1000000), "invalid character price")
	local climb = char.climb
	Need(climb == nil or isbool(climb) or (istable(climb) and Number(climb.speed) and climb.speed > 0), "invalid climb setting")
	for _, field in ipairs({ "name_en", "name_es", "name_pt", "desc", "desc_en", "desc_es", "desc_pt" }) do
		Need(char[field] == nil or Text(char[field], 4096), "invalid character field: " .. field)
	end
	for _, ability in ipairs(List(char.abilities, "abilities", 24)) do
		Need(Text(ability, 4096) or (istable(ability) and Text(ability.name, 256)), "invalid ability description")
		if istable(ability) then
			Need(ability.bind == nil or (isstring(ability.bind) and ability.bind:match("^hs2_key_pill_[%w_]+$")), "invalid ability bind")
			for _, field in ipairs({ "name_en", "name_es", "name_pt", "desc", "desc_en", "desc_es", "desc_pt" }) do
				Need(ability[field] == nil or Text(ability[field], 4096), "invalid ability field: " .. field)
			end
		end
	end
	local id = "killer_hs2_" .. pack.id .. "__" .. entry.id
	Need(not HS2_CHARACTERS[id] and not pack.characters[id], "character already registered: " .. id)
	char = table.Copy(char)
	char.id, char.role, char.pill, char.pack = id, "killer", name, pack.id
	char.model = char.model or model
	char.price = math.floor(char.price or 0)
	if char.model ~= model then CheckModel(pack, char.model, true) end
	if char.icon and char.icon ~= "" then
		Need(Path(char.icon), "invalid character icon")
		-- The material name may omit its extension in existing HS2 menus.
		local icon = char.icon:match("%.%a+$") and char.icon or (char.icon .. ".vmt")
		if not Media(pack, "materials/" .. icon, false) then char.icon = "" end
	end
	pack.characters[id] = char
end

local function StageForm(pack, entry, legacyBase)
	Need(istable(entry) and ID(entry.id), "invalid form ID")
	Need((entry.file ~= nil) ~= (entry.legacy ~= nil), "a form needs one file or legacy reference: " .. entry.id)
	Need(not pack.names[entry.id], "duplicate form ID: " .. entry.id)
	pack.names[entry.id] = true
	local name, form, existing
	if entry.legacy then
		name = entry.legacy
		Need(isstring(name) and #name <= 100 and name:match("^[%w_%-]+$"), "invalid legacy form name")
		existing = pk_pills.getPillTable(name) ~= nil
		form = Inherit(existing and pk_pills or legacyBase, name, {})
	else
		name = "hs2_ext_" .. pack.id .. "__" .. entry.id
		form = table.Copy(ReadLua(pack, entry.file))
		Need(form.parent == nil, "use a shared Lua definition to inherit in new packs: " .. name)
		form.type = form.type or "ply"
		form.hs2ManagedAnimations = true
		Need(istable(form.anims), "animations must be a table: " .. name)
		for group, animations in pairs(form.anims) do
			Need(isstring(group) and istable(animations), "invalid animation group: " .. tostring(group))
			for slot, value in pairs(animations) do
				Need(isstring(slot), "animation keys must be strings")
				local rate = group == "rates" or slot:sub(-5) == "_rate"
				Need((rate and Number(value) and value > 0) or (not rate and Text(value, 128)), "invalid animation entry: " .. slot)
			end
		end
		Need(form.health == nil or (Number(form.health) and form.health > 0), "invalid health: " .. name)
		Need(form.options == nil or isfunction(form.options), "options must be a function")
		Need(form.moveSpeed == nil or istable(form.moveSpeed), "moveSpeed must be a table")
		form.health = form.health or 100
		for _, action in ipairs({ "attack", "attack2" }) do
			local data = form[action]
			Need(data == nil or (istable(data) and isfunction(data.func) and (data.mode == "trigger" or data.mode == "tick")),
				"invalid callback: " .. action)
		end
		for _, action in ipairs({ "keyPressed", "keyReleased", "reload", "hs2Think" }) do
			Need(form[action] == nil or isfunction(form[action]), "invalid callback: " .. action)
		end
	end
	Need(form.type == "ply", "pill must use the native player costume: " .. name)
	Need(istable(form.anims) and istable(form.anims.default) and Text(form.anims.default.idle, 128),
		"missing anims.default.idle: " .. name)
	local key = name:lower()
	Need(not Registry.forms[key] and not pack.forms[key], "pill form already claimed: " .. name)
	for _, char in pairs(HS2_CHARACTERS) do
		Need(not char.pill or char.pill:lower() ~= key, "pill already used by the HS2 roster: " .. name)
	end
	local model = form.model or (istable(entry.character) and entry.character.model)
	Need(form.model ~= nil or isfunction(form.options), "missing costume model: " .. name)
	CheckModel(pack, model, true)
	if not existing then
		if not entry.legacy then
			Need(form.attachments == nil or istable(form.attachments), "attachments must be a table")
			for slot, attachment in pairs(form.attachments or {}) do
				if not CheckModel(pack, attachment, false) then form.attachments[slot] = nil end
			end
		end
		CheckSounds(pack, form)
	end
	pack.forms[key] = { name = name, form = form, existing = existing }
	StageCharacter(pack, entry, name, model)
end

local function RegisterForms(pack, definitions)
	local ok, err = pk_pills.registerManagedPack("hs2-" .. pack.id, pack.description.name, definitions)
	Need(ok, tostring(err))
end

local function Commit(pack, legacyBase)
	Need(pk_pills and isfunction(pk_pills.registerManagedPack), "incompatible or unavailable pk_pills base")
	local resources = pack.description.resources or {}
	Need(istable(resources), "resources must be a table")
	for _, path in ipairs(List(resources.required, "required resources", 1024)) do Media(pack, path, true) end
	for _, path in ipairs(List(resources.optional, "optional resources", 1024)) do Media(pack, path, false) end
	StageSettings(pack)
	local entries = List(pack.description.forms, "forms", 64)
	Need(#entries > 0, "pack has no forms")
	for _, entry in ipairs(entries) do StageForm(pack, entry, legacyBase) end
	local definitions = {}
	for _, entry in ipairs(entries) do
		local name = entry.legacy or ("hs2_ext_" .. pack.id .. "__" .. entry.id)
		local definition = pack.forms[name:lower()]
		if not definition.existing then definitions[#definitions + 1] = definition end
	end
	RegisterForms(pack, definitions)

	local flags = bit.bor(FCVAR_REPLICATED, SERVER and FCVAR_ARCHIVE or 0)
	for key, setting in pairs(pack.settings) do
		Registry.settings[key] = CreateConVar(key, tostring(setting.default), flags, setting.desc or key, setting.min, setting.max)
	end
	for name in pairs(pack.forms) do Registry.forms[name] = pack.id end
	for id, char in pairs(pack.characters) do HS2_CHARACTERS[id] = char end
	for path in SortedPairs(pack.warnings) do Report(pack.id, "resource unavailable: " .. path) end
	Report(pack.id, string.format("loaded %d form(s), %d character(s)", #entries, table.Count(pack.characters)))
end

function Registry.GetSetting(pack, name)
	if not ID(pack) or not ID(name) then return end
	local setting = Registry.settings["hs2_pp_" .. pack .. "__" .. name]
	return setting and setting:GetFloat()
end

function Registry.AnimationSequence(puppet, name, sequence, idle)
	if not sequence then return end
	local index = isstring(sequence) and puppet:LookupSequence(sequence) or -1
	if index >= 0 then return index end
	local key = name .. " " .. puppet:GetModel() .. " " .. tostring(sequence)
	if not Registry.badSequences[key] then
		Registry.badSequences[key] = true
		Report(Registry.forms[name:lower()] or name, "animation not found: " .. key)
	end
	local fallback = puppet:LookupSequence(idle)
	return fallback >= 0 and fallback or nil
end

return function(legacyBase)
	if Registry.started then
		-- shared.lua may rebuild both the base and the built-in roster during a Lua refresh.
		local rebuilt = Registry.base ~= pk_pills
		Registry.base = pk_pills
		for _, pack in ipairs(Registry.order) do
			local ok, err = pcall(function()
				if rebuilt then
					local definitions = {}
					for _, entry in SortedPairs(pack.forms) do
						if not pk_pills.getPillTable(entry.name) then
							definitions[#definitions + 1] = { name = entry.name, form = table.Copy(entry.form) }
						end
					end
					RegisterForms(pack, definitions)
				end
				for id, char in pairs(pack.characters) do HS2_CHARACTERS[id] = char end
			end)
			if not ok then Report(pack.id, tostring(err)) end
		end
		return
	end
	Registry.started = true
	Registry.base = pk_pills

	local function Load(id, allowed)
		local record = Registry.records[id]
		if record then return record.loaded == true end
		record = {}
		Registry.records[id] = record
		local pack
		local ok, err = pcall(function()
			pack = ReadManifest(id)
			for _, dependency in ipairs(pack.dependencies) do
				Need(allowed[dependency], "missing dependency: " .. dependency)
				local state = Registry.records[dependency]
				Need(not state or state.loaded or state.error, "cyclic dependency: " .. dependency)
				Need(Load(dependency, allowed), "dependency failed: " .. dependency)
			end
			Commit(pack, legacyBase)
		end)
		record.loaded = ok
		if not ok then
			record.error = tostring(err)
			Report(id, record.error)
			return false
		end
		record.warnings = pack.warnings
		Registry.order[#Registry.order + 1] = pack
		local sent, issue = pcall(function()
			local content = HS2.Content
			local group = "pack/" .. id
			if SERVER then
				for path in SortedPairs(pack.files) do AddCSLuaFile(path) end
			end
			local workshop = SERVER and content.Enabled("hs2_addons_workshop_dl")
			local fastdl = SERVER and content.Enabled("hs2_addons_fastdl")
			for _, item in ipairs(pack.workshop) do content.Workshop(item, workshop) end
			for path in SortedPairs(pack.media) do content.Register(path, group, fastdl) end
			for path in SortedPairs(pack.warnings) do content.Register(path, group, false) end
		end)
		if not sent then
			record.deliveryError = tostring(issue)
			Report(id, "client delivery: " .. record.deliveryError)
		end
		return true
	end

	if SERVER then
		local _, dirs = file.Find(ROOT .. "*", "LUA")
		local allowed = {}
		for _, id in ipairs(dirs or {}) do
			if file.Exists(ROOT .. id .. "/pack.lua", "LUA") then
				if ID(id) then allowed[id] = true else Report(id, "invalid pack folder name") end
			end
		end
		local count = 0
		for id in SortedPairs(allowed) do
			count = count + 1
			if count > MAX_PACKS then allowed[id] = nil Report(id, "pack limit exceeded") end
		end
		for id in SortedPairs(allowed) do Load(id, allowed) end
		util.AddNetworkString(CATALOG)
		HS2.NetReceive(REQUEST, 0.25, 1, function(len, ply)
			if len ~= 0 then return end
			net.Start(CATALOG)
			net.WriteUInt(#Registry.order, 9)
			for _, pack in ipairs(Registry.order) do net.WriteString(pack.id) end
			net.Send(ply)
		end)
		concommand.Add("hs2_pillpacks", function(ply)
			if IsValid(ply) and not ply:IsAdmin() then return end
			local function Write(id, line)
				if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, "[HS2 Pill Packs] " .. id .. " — " .. line .. "\n")
				else Report(id, line) end
			end
			if not next(Registry.records) then Report("catalog", "no packs discovered in lua/" .. ROOT) end
			for id, record in SortedPairs(Registry.records) do
				Write(id, record.loaded and "loaded" or record.error or "not loaded")
				if record.deliveryError then Write(id, "client delivery: " .. record.deliveryError) end
				for path in SortedPairs(record.warnings or {}) do Write(id, "resource unavailable: " .. path) end
			end
		end)
	else
		net.Receive(CATALOG, function()
			local count = net.ReadUInt(9)
			if Registry.received or count > MAX_PACKS then return end
			local ids, allowed = {}, {}
			for index = 1, count do
				local id = net.ReadString()
				if not ID(id) or allowed[id] then return end
				ids[index], allowed[id] = id, true
			end
			Registry.received = true
			for _, id in ipairs(ids) do Load(id, allowed) end
			hook.Run("HS2_PillPacksLoaded")
		end)
		hook.Add("InitPostEntity", "HS2_RequestPillPacks", function()
			net.Start(REQUEST)
			net.SendToServer()
		end)
	end
end
