-- Каталог HS2. Проверки диска выполняются при загрузке и по запросу, без Think.
HS2.Content = HS2.Content or { files = {}, workshop = {}, errors = {} }
local C = HS2.Content
-- Захватываем настоящие функции до временных обёрток загрузчика аддонов.
local addFile = SERVER and resource.AddFile
local addWorkshop = SERVER and resource.AddWorkshop

local function ValidPath(path)
	return isstring(path) and path ~= "" and path:sub(1, 1) ~= "/"
		and not path:find("..", 1, true) and not path:find("//", 1, true)
		and not path:find("[:%c*?]") and not path:find("\\", 1, true)
end

function C.FileStatus(path)
	if not ValidPath(path) or not file.Exists(path, "GAME") then return "missing" end
	-- Некоторые виртуальные файловые системы не сообщают размер.
	if file.Size(path, "GAME") == 0 then return "empty" end
	return "present"
end

function C.Enabled(name)
	local cv = GetConVar(name)
	return cv and cv:GetBool() or false
end

function C.Register(path, group, deliver)
	if not ValidPath(path) then
		C.errors[tostring(path)] = "invalid path"
		return false
	end
	local entry = C.files[path]
	if not entry then
		entry = { groups = {}, status = C.FileStatus(path) }
		C.files[path] = entry
	end
	entry.groups[group] = true
	if SERVER and deliver and not entry.queued and entry.status == "present" then
		local ok, err = pcall(addFile, path)
		entry.queued = ok
		if ok then C.errors[path] = nil else C.errors[path] = tostring(err) end
	end
	return entry.status == "present"
end

function C.Workshop(id, deliver)
	id = tostring(id)
	if not id:match("^[1-9]%d*$") then C.errors[id] = "invalid Workshop ID" return end
	local entry = C.workshop[id] or {}
	C.workshop[id] = entry
	if SERVER and deliver and not entry.requested then
		local ok, err = pcall(addWorkshop, id)
		entry.requested = ok
		if ok then C.errors[id] = nil else C.errors[id] = tostring(err) end
	end
end

function C.Manifest()
	if istable(HS2_EMBEDDED_CONTENT) then return HS2_EMBEDDED_CONTENT end
	local path = "addons/manifest.lua"
	local root = (GM and GM.FolderName or "hideandseek2") .. "/gamemode/"
	if file.Exists(root .. path, "LUA") or (CLIENT and file.Exists(path, "LUA")) then
		if SERVER then AddCSLuaFile(path) end
		local ok, err = pcall(include, path)
		if ok and istable(HS2_EMBEDDED_CONTENT) then return HS2_EMBEDDED_CONTENT end
		C.errors[path] = tostring(err or "invalid manifest")
	else
		C.errors[path] = "missing manifest"
	end
	HS2_EMBEDDED_CONTENT = nil
	return {}
end

function C.WelcomeMusic(value)
	if not ValidPath(value) then return end
	local path = value:gsub("^sound/", "")
	if C.FileStatus("sound/" .. path) == "present" then return path end
	local stem, ext = path:match("^(.*)%.(%w+)$")
	if not stem or not ({ogg = true, wav = true, mp3 = true})[ext:lower()] then return end
	for _, suffix in ipairs({".ogg", ".wav", ".mp3"}) do
		if C.FileStatus("sound/" .. stem .. suffix) == "present" then return stem .. suffix end
	end
end

local media = {png = true, vmt = true, vtf = true, jpg = true, jpeg = true, tga = true,
	wav = true, mp3 = true, ogg = true, webm = true, mp4 = true, bik = true}
local function Tree(path, group, deliver)
	local files, dirs = file.Find(path .. "*", "GAME")
	for _, f in ipairs(files or {}) do
		if media[f:lower():match("%.(%w+)$")] then C.Register(path .. f, group, deliver) end
	end
	for _, dir in ipairs(dirs or {}) do Tree(path .. dir .. "/", group, deliver) end
end

local fonts = {
	"HS2Pangolin-Regular", "RubikGlitch-Regular", "MarckScript-Regular",
	"RussoOne-Regular", "YesevaOne-Regular", "RuslanDisplay-Regular",
	"Play-Regular", "BalsamiqSans-Bold", "RubikPixels-Regular",
	"PressStart2P-Regular", "Oi-Regular", "PTM55FT",
	"RubikMonoOne-Regular", "RubikDistressed-Regular", "StalinistOne-Regular",
	"Pacifico-Regular", "RubikBubbles-Regular", "OldStandard-Regular",
	"RubikWetPaint-Regular", "BadScript-Regular", "Kurale-Regular",
	"Forum-Regular", "AmaticSC-Bold", "RubikBurned-Regular",
	"Neucha",
}

function C.Configured(deliver)
	local fastdl = deliver and C.Enabled("hs2_addons_fastdl")
	local function music(f, group)
		local path = HS2.ResolveMusicPath(f) or HS2.MusicPaths(f)[1]
		if path then C.Register(path, group, deliver) end
	end
	for _, track in ipairs(HS2_LMS_TRACKS or {}) do music(track.file, "lms") end
	for _, track in pairs(HS2_CHASE_TRACKS or {}) do
		if istable(track.layers) then
			for _, f in ipairs(track.layers) do music(f, "chase") end
			music(track.chase, "chase")
		elseif istable(track.files) then
			for _, f in ipairs(track.files) do music(f, "chase") end
		else
			music(track.file, "chase")
		end
	end

	local cfg = HS2_WELCOME_CFG or {}
	local function welcome(path)
		if ValidPath(path) then
			C.Register("sound/" .. (C.WelcomeMusic(path) or path:gsub("^sound/", "")), "welcome", deliver)
		end
	end
	welcome(cfg.music)
	for _, f in pairs(cfg.musicBySeason or {}) do welcome(f) end
	if ValidPath(cfg.model) then C.Register(cfg.model, "welcome", false) end
	for _, def in pairs(HS2_INTRO_VARIANTS or {}) do
		if def.voice then C.Register("sound/" .. def.voice, "intro", fastdl) end
	end
	for _, name in ipairs({"sting_abyss", "sting_dark"}) do
		C.Register("sound/hs2/intro/" .. name .. ".ogg", "intro", deliver)
	end
	for _, e in pairs(HS2_EMOTE_BY_ID or {}) do
		if e.snd then C.Register("sound/" .. e.snd, "emotes", fastdl) end
		if e.snd0 then C.Register("sound/" .. e.snd0, "emotes", fastdl) end
	end
	for _, kit in pairs(HS2_KITS or {}) do
		for _, path in pairs(kit.sounds or {}) do C.Register("sound/" .. path, "kits", deliver) end
	end
	for _, path in pairs(HS2_UI and HS2_UI.sounds or {}) do C.Register("sound/" .. path, "ui", deliver) end
	for _, char in pairs(HS2_CHARACTERS or {}) do
		if ValidPath(char.model) then C.Register(char.model, "characters", false) end
		if ValidPath(char.icon) then
			local icon = char.icon:find("%.%w+$") and char.icon or char.icon .. ".vmt"
			C.Register("materials/" .. icon, "icons", false)
		end
	end
	for _, skin in pairs(HS2_SKINS or {}) do
		if ValidPath(skin.model) then C.Register(skin.model, "skins", false) end
	end
	C.Register("particles/Vortigaunt_FX.pcf", "particles", fastdl)
	C.Register("particles/MusicboxGlow.pcf", "particles", fastdl)
	for _, name in ipairs(fonts) do C.Register("resource/fonts/" .. name .. ".ttf", "fonts", deliver) end
	for _, name in ipairs({"ring", "claw", "k0", "k1", "k2", "k3", "s0", "s1", "s2"}) do
		for _, suffix in ipairs({".png", ".vmt"}) do
			C.Register("materials/hs2/forsaken/" .. name .. suffix, "hud", deliver)
		end
	end
	for name, langs in pairs({tfa_base = {"en", "ru", "fr"}, custom_chat = {"en", "ru", "tr", "pt-br", "zh-cn"}}) do
		for _, lang in ipairs(langs) do
			C.Register("resource/localization/" .. lang .. "/" .. name .. ".properties", "localization", fastdl)
		end
	end
	for _, art in ipairs({"tab_plate_info", "tab_plate_player", "tab_menu", "o_menu", "omenu_close", "omenu_close_pressed"}) do
		C.Register("materials/hs2/hud/" .. art .. ".png", "hud", deliver)
	end
	for _, fx in ipairs({"door_bust", "nv_off", "nv_on", "radio_off", "radio_on", "radio_static", "task_done"}) do
		C.Register("sound/hs2/fx/" .. fx .. ".wav", "fx", deliver)
	end
	Tree("materials/hs2/", "hud", deliver)
	for _, dir in ipairs({"ui", "fx", "intro", "angel", "luck", "trap", "nightguard"}) do
		Tree("sound/hs2/" .. dir .. "/", dir, deliver)
	end
end

-- Только по явной команде клиента. Один скрытый аниматор за раз, без воспроизведения.
local function CheckVisuals(lines)
	local sequences = {}
	for _, sex in ipairs({"m", "f"}) do
		for i = 1, 5 do
			local path = string.format("models/player/ani_am4/add_fortnite/anim_%s_%02d.mdl", sex, i)
			if C.FileStatus(path) == "present" and C.FileStatus(path:gsub("%.mdl$", ".ani")) == "present" then
				local model
				local ok = pcall(function()
					model = ClientsideModel(path, RENDERGROUP_OPAQUE)
					if not IsValid(model) then error("model unavailable") end
					model:SetNoDraw(true)
					for n = 0, model:GetSequenceCount() - 1 do
						local key = string.lower(model:GetSequenceName(n) or "")
						if key ~= "" then sequences[key] = path end
					end
				end)
				if IsValid(model) then model:Remove() end
				if not ok then lines[#lines + 1] = "UNAVAILABLE animator " .. path end
			end
		end
	end
	for path, entry in SortedPairs(C.files) do
		if entry.status == "present" and (entry.groups.hud or entry.groups.icons or entry.groups.gcal or path:find("^materials/pills/")) then
			if path:find("^materials/") and (path:find("%.png$") or path:find("%.vmt$")) then
				local name = path:sub(11):gsub("%.vmt$", "")
				local ok, valid = pcall(function() return not Material(name):IsError() end)
				if not ok or not valid then lines[#lines + 1] = "UNAVAILABLE material " .. path end
			end
		end
	end
	return sequences
end

-- Проверяем регистрации без запуска способностей и без создания сетевых сущностей.
local function Runtime(lines, full)
	local function add(s) lines[#lines + 1] = s end
	add("GCAL " .. tostring(HS2.GCALStatus or "unavailable"))
	add("fastdl=" .. tostring(C.Enabled("hs2_addons_fastdl")) .. " workshop=" .. tostring(C.Enabled("hs2_addons_workshop_dl")))
	add("AM4 base marker=" .. C.FileStatus("models/player/ani_am4/ani_base.mdl"))
	for name, state in SortedPairs(C.shaders or {}) do add("shader " .. name .. " " .. state) end
	for _, addon in ipairs(HS2_EMBEDDED_ADDONS or {}) do
		local state = addon.error or (addon.skipped and "external") or
			(HS2_EMBEDDED_LOADED[addon.id] and (addon.contentOnly and "content only" or "loaded")) or "unavailable"
		add("addon " .. addon.id .. " " .. addon.name .. " | " .. state)
	end
	for id, record in SortedPairs(HS2.PillPacks and HS2.PillPacks.records or {}) do
		add("pack " .. id .. " " .. (record.error or record.deliveryError or "loaded"))
		for path in SortedPairs(record.warnings or {}) do add("pack warning " .. id .. " " .. path) end
	end
	for id, char in SortedPairs(HS2_CHARACTERS or {}) do
		local state = "abilities=" .. #(char.abilities or {})
		if char.pill and char.pill ~= "" then
			local ok, form = pcall(pk_pills and pk_pills.getPillTable, char.pill)
			state = state .. " pill=" .. char.pill .. (ok and form and " ready" or " UNAVAILABLE")
		end
		if HS2_KITS and HS2_KITS[id] then
			state = state .. " kit registered"
		end
		add("character " .. id .. " " .. state)
	end
	for _, name in ipairs({"hs2_hands", "weapon_taser", "weapon_halloween_knife", "weapon_tfa_udeagle1"}) do
		local def = weapons.GetStored(name)
		local ready = def and (name ~= "weapon_halloween_knife" or isfunction(def.GetAttack))
		add("SWEP " .. name .. (ready and " ready" or " UNAVAILABLE") .. " vm=" .. tostring(def and def.ViewModel or ""))
	end
	for _, name in ipairs({"HS2_Chase", "HS2_LMS_Music", "HS2_LMS_WH", "HS2_LMS_End", "HS2_LMS_Aura",
		"HS2_RoundIntro", "HS2_RoundIntroRequest", "HS2_EmotePlay", "HS2_EmoteJoin", "HS2_EmoteSlot",
		"HS2_PillPackRequest", "HS2_PillPackCatalog", "HS2_PillJumpCam", "HS2_KitUse", "HS2_KitShot",
		"HS2_AngelFX", "HS2_NGFX", "HS2_LuckFX", "HS2_TrapWires", "GCAL_Play", "GCAL_Stop"}) do
		add("net " .. name .. ((util.NetworkStringToID(name) or 0) > 0 and " registered" or " UNAVAILABLE"))
	end
	local mounted = {}
	for _, addon in ipairs(engine.GetAddons()) do
		if addon.mounted then mounted[tostring(addon.wsid)] = true end
	end
	if mounted["757604550"] and C.FileStatus("models/player/ani_am4/ani_base.mdl") == "present" then
		add("CONFLICT Base Anim-AM4 + wOS Animation Extension Base (Full)")
	end
	for id, item in SortedPairs(C.workshop) do
		local request = SERVER and (" requested=" .. tostring(item.requested or false)) or ""
		add("workshop " .. id .. request .. " mounted=" .. tostring(mounted[id] or false))
	end
	local ply = CLIENT and LocalPlayer()
	local am4 = CLIENT and full and CheckVisuals(lines) or {}
	for _, e in SortedPairs(HS2_EMOTE_BY_ID or {}) do
		if e.pair then
			for _, role in ipairs({"wait", "host", "guest"}) do
				local id = e.pair[role] or ""
				add("pair " .. e.id .. " " .. role .. " " .. id .. (HS2_EMOTE_BY_ID[id] and " registered" or " UNAVAILABLE"))
			end
		end
		if full and e.seq and IsValid(ply) then
			local seq = ply:LookupSequence(e.seq)
			local source = seq and seq >= 0 and "native" or am4[e.seq:lower()] or "UNAVAILABLE"
			add("emote " .. e.id .. " " .. e.seq .. " " .. source)
		end
	end
end

function C.Check(full)
	if CLIENT then
		local manifest = C.Manifest()
		for _, addon in ipairs(HS2_EMBEDDED_ADDONS or {}) do
			local id = addon.workshopId or (tonumber(addon.id) and addon.id)
			if id then C.Workshop(id, false) end
			for _, path in ipairs(manifest[addon.id] or {}) do C.Register(path, addon.id, false) end
		end
	end
	C.Configured(false)
	local counts = {present = 0, missing = 0, empty = 0, queued = 0}
	local files, groups, lines = {}, {}, {}
	for path, entry in SortedPairs(C.files) do
		local status = C.FileStatus(path)
		entry.status = status
		counts[status] = counts[status] + 1
		if entry.queued then counts.queued = counts.queued + 1 end
		local names = {}
		for group in SortedPairs(entry.groups) do
			local g = groups[group] or {present = 0, total = 0}
			groups[group] = g
			g.total = g.total + 1
			if status == "present" then g.present = g.present + 1 end
			names[#names + 1] = group
		end
		if full then
			files[#files + 1] = status .. "\t" .. (entry.queued and "queued" or "-") .. "\t" .. path .. "\t" .. table.concat(names, ",")
		end
	end
	local realm = SERVER and "server" or "client"
	local summary = string.format("[HS2 CONTENT] %s present=%d missing=%d empty=%d queued=%d errors=%d",
		realm, counts.present, counts.missing, counts.empty, counts.queued, table.Count(C.errors))
	print(summary)
	lines[1] = summary
	for name, g in SortedPairs(groups) do
		local msg = "group " .. name .. " " .. g.present .. "/" .. g.total
		lines[#lines + 1] = msg
		if g.present < g.total then print("[HS2 CONTENT] " .. msg) end
	end
	for key, err in SortedPairs(C.errors) do
		lines[#lines + 1] = "error " .. key .. " " .. err
		print("[HS2 CONTENT] " .. lines[#lines])
	end
	local ok, err = pcall(Runtime, lines, full)
	if not ok then
		lines[#lines + 1] = "runtime check error " .. tostring(err)
		print("[HS2 CONTENT] " .. lines[#lines])
	end
	if full then
		local path = "hs2_content_audit_" .. realm .. ".txt"
		local written = file.Write(path, table.concat(lines, "\n") .. "\n\n" .. table.concat(files, "\n") .. "\n")
		print("[HS2 CONTENT] " .. (written == false and "write failed " or "") .. "data/" .. path)
	else
		print("[HS2 CONTENT] " .. (SERVER and "hs2_content_check" or "hs2_content_check_client") .. " full")
	end
	return counts
end

concommand.Add(SERVER and "hs2_content_check" or "hs2_content_check_client", function(ply, _, args)
	if SERVER and IsValid(ply) then return end
	C.Check(args[1] == "full")
end)
