--[[ ===== HS2: аддоны из коллекции Workshop, встроенные в режим =====
     Lua лежит в gamemode/addons/<папка>/ (структура как в lua/ аддона),
     модели/материалы/звуки — в content/ режима для выкладки; игра монтирует только
     копии в рабочих каталогах garrysmod или раздаёт их через Workshop/FastDL.
     Подписываться на аддоны не нужно.

     Если такой же аддон всё-таки установлен на сервере отдельно (его файл-«метка»
     есть в lua/), встроенная копия НЕ грузится — работает установленная, без дублей
     хуков, энтити и модулей. Если у записи есть form, установленная копия считается
     рабочей, только когда её пилл реально зарегистрирован: аддон, подписанный отдельно,
     грузится раньше режима, не находит базу пиллов и молча выходит — тогда грузим свою.

     Порядок как у движка: модули -> autorun/*.lua -> autorun/server|client -> энтити,
     оружие, эффекты. База пиллов идёт первой: паки делают require("pk_pills").

     Клиентам контент раздаётся двумя способами (конвары читаются при запуске карты):
       hs2_addons_fastdl       1 = resource.AddFile на все файлы (FastDL / встроенная закачка)
       hs2_addons_workshop_dl  1 = resource.AddWorkshop: игрок сам качает аддон из Workshop при
                                   входе, БЕЗ подписки (быстрее всего для ~1 ГБ контента) ]]

HS2_EMBEDDED_ADDONS = {
	-- база пиллов (tewg): ей написаны паки коллекции (anims.rates, камера пилла)
	{ id = "3651773302", dir = "ppp", name = "tewg's enhanced parakeets pill pack base",
		guard = "includes/modules/pk_pills.lua", modules = { "pk_pills" }, forceEmbedded = true },
	-- Toybox (Gentoi): модели/звуки EXE и EYX для сборки tewg. Идёт ДО tewg: у них одинаковые
	-- хуки и глобалы, и версия tewg (с балансом Kamen) должна перезаписать оригинал
	{ id = "3487175007", dir = "toybox", name = "Gentoi's Toybox", guard = "autorun/pill_basetoybox.lua",
		form = "pill_exetoybox", forceEmbedded = true },
	-- Всегда загружаем версию режима поверх Workshop-копии: здесь исправленные EXE/EYX и Oni.
	{ id = "3769750508", dir = "tewg_collection", name = "tewg's edited pill collection",
		guard = "autorun/pill_basetoyboxmod.lua", form = "pill_exemod", forceEmbedded = true },
	{ id = "3532749231", dir = "pumpkin_rabbit", name = "Pumpkin Rabbit", guard = "autorun/pr_pill_base.lua",
		form = "pill_PRtoybox", forceEmbedded = true },
	{ id = "3540075490", dir = "bon", name = "Bon The Rabbit", guard = "autorun/bon_ds_start.lua",
		form = "PIll_bon_ds", forceEmbedded = true },
	{ id = "3780475144", dir = "withered_bon", name = "Withered Bon", guard = "autorun/bon_ds_start_withered.lua",
		form = "PIll_bon_ds_withered", forceEmbedded = true },
	{ id = "3554915969", dir = "locust", name = "The Locust", guard = "autorun/locust_ah_start.lua",
		form = "PIll_locust_ah", forceEmbedded = true },
	{ id = "3769757167", dir = "witch_sheep", name = "The Witch Sheep", guard = "autorun/rachel_ah_start.lua",
		form = "PIll_rachel_ah", forceEmbedded = true },
	{ id = "3769757988", dir = "bendy", name = "Redrawn Bendy", guard = "autorun/redrawn_ah_start.lua",
		form = "PIll_redrawnBendy_ah", forceEmbedded = true },
	{ id = "3769761034", dir = "nosey", name = "Nosey", guard = "autorun/walterfiles_nosey.lua",
		form = "pill_gentoi_nosey", forceEmbedded = true },
	{ id = "3816966092", dir = "akamanto", name = "Aka Manto (Hide and Seek)", guard = "autorun/pill_aka_manto_base.lua",
		form = "pill_pakamanto" },
	{ id = "3824692402", dir = "ignited_bonnie", name = "Ignited Bonnie (Hide and Seek)",
		guard = "autorun/ignitedones_jentoi_int.lua", form = "pill_gentoi_ignitedbonnie", forceEmbedded = true },
	{ id = "2151694266", dir = "stealth_door", name = "Stealthy Door Opening", guard = "autorun/server/sv_stealthopendoor.lua" },
	-- чат: его include("custom_chat/...") идут от lua/, поэтому папки лежат рядом с autorun
	-- (путь находится относительно файла); styled_netprefs подгружаем заранее для require
	{ id = "2799307109", dir = "custom_chat", name = "Custom Chat", guard = "autorun/sh_custom_chat.lua",
		modules = { { "styled_netprefs", "autorun/includes/modules/styled_netprefs.lua" } } },
	-- Pack 2 Part 2: контент Pillar Chase. Lua Nextbot-ов требует DrGBase и не используется режимом.
	{ id = "3380174110", name = "Pillar Chase Part 2 (контент Pack 2)", contentOnly = true },
	-- Pack 1: UI/коллизии + оружие из Workshop-паков (Lua — в gamemode/addons/pack1_*/lua, контент — в content/).
	{ id = "pack1_bboxfix", dir = "pack1_bboxfix", name = "Better Boundingbox (Pack 1)", guard = "autorun/bboxfix.lua", forceEmbedded = true },
	{ id = "pack1_smoothscroll", dir = "pack1_smoothscroll", name = "Smooth Scroll (Pack 1)", guard = "autorun/client/smooth_scroll_startup.lua", forceEmbedded = true },
	-- TFA Base обязан грузиться раньше Desert Eagle: сначала модули и базовые классы, потом сам ствол.
	{ id = "pack1_tfa_base", dir = "pack1_tfa_base/lua", name = "TFA Base (Pack 1)", guard = "autorun/tfa_base_autorun.lua" },
	{ id = "pack1_deagle", dir = "pack1_deagle/lua", name = "TFA Desert Eagle (Pack 1)", guard = "autorun/deagle_tfa.lua" },
	{ id = "pack1_taser", dir = "pack1_taser/lua", name = "Taser Stungun (Pack 1)", guard = "weapons/weapon_taser/shared.lua" },
	-- Pack 2: физзаморозка через физгон (RMB замораживает цель, физгон — размораживает).
	-- Custom ULX/ULib из источников пользователя не в бин формате распаковывались, перенесено в сам режим.
	{ id = "pack2_physgun", dir = "pack2_physgun", name = "Physgun Freeze (Pack 2)", guard = "autorun/server/sv_physgunfreeze.lua" },
	-- Pack 2: только модели/материалы/звуки; NPC Lua требует DrGBase и не превращает их в пиллы HS2.
	{ id = "pack2_pillarchase1", name = "Pillar Chase Part 1 assets (Pack 2)", contentOnly = true },
	-- Pack 3: HS2 keeps its own G-key emote wheel; ActMod's HUD, menu and key hooks are not loaded.
	-- wOS DynaBase stays external; HS2 registers AM4 in hs2_am4_dynabase.lua.
	{ id = "2916561591", name = "wOS DynaBase (Workshop dependency)", contentOnly = true },
	{ id = "pack3_am4_assets", name = "AM4 emote assets (Pack 3)", workshopId = "3856615652", contentOnly = true },
	-- Pack 4: only the requested Herobrine and Indoraptor forms are registered.
	{ id = "pack4_herobrine", dir = "pack4_herobrine/lua", name = "[PILL PACK] Herobrine (Pack 4)",
		guard = "autorun/redimated_pill_init.lua", form = "rpp_herobrine", forceEmbedded = true },
	{ id = "pack4_shaders", dir = "pack4_shaders/lua", name = "Simple Custom Shaders (Pack 4)",
		guard = "autorun/client/hs2_custom_shaders.lua", forceEmbedded = true },
	{ id = "pack4_indoraptor", dir = "pack4_indoraptor/lua", name = "Indoraptor (Pack 4)",
		guard = "autorun/pill_basehybrids.lua", form = "pill_indo",
		allowedPills = { pill_indo = true }, forceEmbedded = true },
	-- Pack 5: Майкл Майерс — ивентовый киллер Хэллоуина (покупается за конфеты только во время ивента)
	{ id = "pack5_michael_myers", dir = "pack5_michael_myers/lua", name = "Michael Myers Halloween Killer (Pack 5)", guard = "autorun/halloween_knife_hooks.lua", forceEmbedded = true },
	-- Pack 5: классическая модель Майерса (нужна профилю classic ножа и рукам)
	{ id = "pack5_myers_classic", dir = "pack5_myers_classic/lua", name = "Michael Myers Classic Player Model (Pack 5)", guard = "autorun/myers_classic.lua", forceEmbedded = true },
}

local GMDIR = (GM and GM.FolderName or "hideandseek2") .. "/gamemode/"
local ROOT = GMDIR .. "addons/"

-- список файлов addons/<dir>/<sub>*.lua, по алфавиту (как движок)
local function LuaFiles(sub)
	local files = file.Find(ROOT .. sub .. "*.lua", "LUA") or {}
	table.sort(files)
	return files
end

-- клиентам уходит всё, кроме серверных папок (autorun/server, custom_chat/server)
local function SendTree(rel)
	local files, dirs = file.Find(ROOT .. rel .. "*", "LUA")

	for _, f in ipairs(files or {}) do
		if string.EndsWith(f, ".lua") and not string.find(rel, "/server/", 1, true) then
			AddCSLuaFile("addons/" .. rel .. f)
		end
	end

	for _, d in ipairs(dirs or {}) do
		SendTree(rel .. d .. "/")
	end
end

local function RegisterScripted(a, kind, file_name)
	local class = string.StripExtension(file_name)
	local path = "addons/" .. a.dir .. "/" .. kind .. "/" .. file_name

	if kind == "entities" then
		ENT = { Folder = ROOT .. a.dir .. "/entities/" .. class, ClassName = class }
		include(path)
		if not ENT.Type then ENT.Type = "anim" end
		if not ENT.Base and class ~= "base_entity" then ENT.Base = "base_entity" end
		scripted_ents.Register(ENT, class)
		ENT = nil
	elseif kind == "weapons" then
		SWEP = { Folder = ROOT .. a.dir .. "/weapons/" .. class, ClassName = class, Primary = {}, Secondary = {} }
		include(path)
		if not SWEP.Base and class ~= "weapon_base" then SWEP.Base = "weapon_base" end
		weapons.Register(SWEP, class)
		SWEP = nil
	elseif kind == "effects" and CLIENT then
		EFFECT = { Folder = ROOT .. a.dir .. "/effects/" .. class }
		include(path)
		effects.Register(EFFECT, class)
		EFFECT = nil
	end
end

local function RegisterScriptedFolder(a, kind, class)
	local folder = ROOT .. a.dir .. "/" .. kind .. "/" .. class .. "/"
	local realmFile = SERVER and "init.lua" or "cl_init.lua"
	if not file.Exists(folder .. realmFile, "LUA") then realmFile = "shared.lua" end
	if not file.Exists(folder .. realmFile, "LUA") then return end

	if kind == "entities" then
		if scripted_ents.GetStored(class) then return end
		ENT = { Folder = folder, ClassName = class }
		include(folder .. realmFile)
		if not ENT.Type then ENT.Type = "anim" end
		if not ENT.Base and class ~= "base_entity" then ENT.Base = "base_entity" end
		scripted_ents.Register(ENT, class)
		ENT = nil
	elseif kind == "weapons" then
		if weapons.GetStored(class) then return end
		SWEP = { Folder = folder, ClassName = class, Primary = {}, Secondary = {} }
		include(folder .. realmFile)
		if not SWEP.Base and class ~= "weapon_base" then SWEP.Base = "weapon_base" end
		weapons.Register(SWEP, class)
		SWEP = nil
	elseif kind == "effects" and CLIENT then
		if effects.GetStored and effects.GetStored(class) then return end
		EFFECT = { Folder = folder }
		include(folder .. realmFile)
		effects.Register(EFFECT, class)
		EFFECT = nil
	end
end

local function LoadAddon(a)
	local base = "addons/" .. a.dir .. "/"
		local originalRegister

		if a.allowedPills and pk_pills and isfunction(pk_pills.register) then
			originalRegister = pk_pills.register
			pk_pills.register = function(name, ...)
				if not a.allowedPills[name] then return end
				return originalRegister(name, ...)
			end
		end

		-- wOS: загрузчики вызывают include/AddCSLuaFile("wos/...") относительно autorun/,
		-- а file.Find/file.Exists("wos/...") не видят папку аддона из "LUA".
		-- Резолвим префикс wos/ против корня аддона (include) и полного пути gamemode (fs).
		local realInclude, realAddCS = include, AddCSLuaFile
		local realFind, realExists = file.Find, file.Exists
		local oldENT, oldSWEP, oldEFFECT = ENT, SWEP, EFFECT
		local realAddFile, realAddWorkshop
		if SERVER then
			realAddFile, realAddWorkshop = resource.AddFile, resource.AddWorkshop
			-- Отложить раздачу до успешной регистрации модуля и его формы.
			a.files, a.workshopIDs = {}, {}
			resource.AddFile = function(path)
				if isstring(path) then a.files[path] = true end
			end
			resource.AddWorkshop = function(id)
				if id then a.workshopIDs[tostring(id)] = true end
			end
		end
		if a.rootIncludes then
			local function rooted(p)
				if isstring(p) and string.find(p, "^wos/") then return base .. p end
				return p
			end
			local function rootedFS(p)
				if isstring(p) and string.find(p, "^wos/") then return GMDIR .. base .. p end
				return p
			end
			include = function(p, ...) return realInclude(rooted(p), ...) end
			AddCSLuaFile = function(p, ...) return realAddCS(rooted(p), ...) end
			file.Find = function(p, ...) return realFind(rootedFS(p), ...) end
			file.Exists = function(p, ...) return realExists(rootedFS(p), ...) end
		end

		local moduleSnapshot = {}
		for _, m in ipairs(a.modules or {}) do
			local name = istable(m) and m[1] or m
			moduleSnapshot[name] = {
				loaded = package.loaded[name],
				global = _G[name],
				marked = HS2_EMBEDDED_MODULES[name],
			}
		end

		local ok, err = xpcall(function()
			-- модуль: "имя" (includes/modules/имя.lua) или { "имя", "путь в папке аддона" }
			for _, m in ipairs(a.modules or {}) do
				local name = istable(m) and m[1] or m
				local path = istable(m) and m[2] or ("includes/modules/" .. name .. ".lua")
				local oldLoaded, oldGlobal = package.loaded[name], _G[name]
				package.loaded[name], _G[name] = nil, nil
				local moduleOK, moduleErr = pcall(include, base .. path)
				if not moduleOK then
					package.loaded[name], _G[name] = oldLoaded, oldGlobal
					error(moduleErr, 0)
				end
				-- module() уже записал package.loaded; иначе помечаем сами, чтобы require() не искал файл
				package.loaded[name] = package.loaded[name] or _G[name] or true
				HS2_EMBEDDED_MODULES[name] = true
			end

			for _, f in ipairs(LuaFiles(a.dir .. "/autorun/")) do
				include(base .. "autorun/" .. f)
			end

			local realm = SERVER and "server" or "client"

			for _, f in ipairs(LuaFiles(a.dir .. "/autorun/" .. realm .. "/")) do
				include(base .. "autorun/" .. realm .. "/" .. f)
			end

			for _, kind in ipairs({ "entities", "weapons", "effects" }) do
				local _, dirs = file.Find(ROOT .. a.dir .. "/" .. kind .. "/*", "LUA")
				table.sort(dirs or {})
				for _, class in ipairs(dirs or {}) do
					RegisterScriptedFolder(a, kind, class)
				end
				for _, f in ipairs(LuaFiles(a.dir .. "/" .. kind .. "/")) do
					RegisterScripted(a, kind, f)
				end
			end
		end, debug.traceback)

		if a.rootIncludes then
			include, AddCSLuaFile = realInclude, realAddCS
			file.Find, file.Exists = realFind, realExists
		end
		if SERVER then resource.AddFile, resource.AddWorkshop = realAddFile, realAddWorkshop end
		ENT, SWEP, EFFECT = oldENT, oldSWEP, oldEFFECT
		if originalRegister then pk_pills.register = originalRegister end
		if not ok then
			for name, snap in pairs(moduleSnapshot) do
				package.loaded[name], _G[name], HS2_EMBEDDED_MODULES[name] = snap.loaded, snap.global, snap.marked
			end
			error(err, 0)
		end
	end

HS2_EMBEDDED_LOADED = {}

-- require() встроенных модулей (pk_pills, styled_netprefs): файлов нет в lua/includes/modules,
-- поэтому отдаём уже загруженный модуль, а всё остальное — как обычно
HS2_EMBEDDED_MODULES = HS2_EMBEDDED_MODULES or {}

if not HS2_RealRequire then
	HS2_RealRequire = require

	function require(name, ...)
		if HS2_EMBEDDED_MODULES[name] and package.loaded[name] ~= nil then
			return package.loaded[name]
		end

		return HS2_RealRequire(name, ...)
	end
end

--[[ Камера пилл-паков Bon / Withered Bon (клиент).
     Паки на время пилла снимают ВСЕ остальные хуки CalcView, а вернуть их обещают по EntityRemoved.
     В оригинале имена хуков общие и без защиты от повторного сообщения: если пилл выдан дважды
     подряд (так делает раунд), второй вызов сохранял камеру первого, а потом «возвращал» её навсегда —
     она вызывала formTable.OM_cameratable у любого следующего пилла (ошибка каждый кадр).
     Здесь захват один на игрока: новый захват сначала отпускает старый, хуки режима (HS2*) не трогаем,
     возврат — только тех хуков, что не были добавлены заново, и не во время самого CalcView. ]]
HS2_PillCamState = HS2_PillCamState or { saved = {} }

function HS2_PillCamRelease(ent)
	local st = HS2_PillCamState
	if ent ~= nil and st.ent ~= ent then return end

	if st.name then hook.Remove("CalcView", st.name) end

	local cur = hook.GetTable().CalcView or {}
	for id, fn in pairs(st.saved) do
		if cur[id] == nil then hook.Add("CalcView", id, fn) end
	end

	st.saved, st.name, st.ent, st.lease = {}, nil, nil, nil
end

function HS2_PillCamTakeOver(name, ent)
	HS2_PillCamRelease()

	local st = HS2_PillCamState
	st.name, st.ent, st.lease = name, ent, {}

	for id, fn in pairs(table.Copy(hook.GetTable().CalcView or {})) do
		if id ~= name and not (isstring(id) and string.StartWith(id, "HS2")) then
			st.saved[id] = fn
			hook.Remove("CalcView", id)
		end
	end
end

-- Отложенный возврат камеры принадлежит конкретному захвату.
function HS2_PillCamReleaseLater(ent)
	local st = HS2_PillCamState
	local lease = st.lease
	if not lease or (ent ~= nil and st.ent ~= ent) or lease.releasing then return end
	lease.releasing = true
	timer.Simple(0, function()
		if st.lease == lease then HS2_PillCamRelease(ent) end
	end)
end

if CLIENT then
	local previous
	hook.Add("Think", "HS2_CharacterFXLifecycle", function()
		local ply = LocalPlayer()
		if not IsValid(ply) then return end
		local state = GetGlobalInt("HS2_State", 0)
		local role, life = ply:Team(), ply:GetNWInt("HS2_WHLife", 0)
		local observing = ply:GetObserverMode() ~= OBS_MODE_NONE
		local char, alive = ply:GetNWString("HS2_CharID", ""), ply:Alive()
		if previous and (state ~= previous.state or role ~= previous.role or life ~= previous.life
			or char ~= previous.char or alive ~= previous.alive or observing ~= previous.observing or ply ~= previous.ply) then
			hook.Run("HS2_ClientCharacterFXReset", ply, previous.state == HS2.State.ACTIVE and state ~= HS2.State.ACTIVE)
		end
		if not previous then previous = {} end
		previous.ply, previous.state, previous.role, previous.life = ply, state, role, life
		previous.char, previous.alive, previous.observing = char, alive, observing
	end)

	local camera
	local function ClearCinematic()
		camera = nil
		if HS2_PillCamState.name == "HS2_CinematicView" then HS2_PillCamRelease() end
	end
	hook.Add("HS2_ClientCharacterFXReset", "HS2_CinematicView", ClearCinematic)

	function HS2_CinematicCamera(id, ent, enabled, config)
		if not enabled then
			if camera and camera.id == id and (not IsValid(ent) or camera.ent == ent) then ClearCinematic() end
			return
		end

		local ply = LocalPlayer()
		if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply) or not IsValid(ent) then return end
		local slot = config.attachment or "camera"
		if isstring(slot) then slot = ent:LookupAttachment(slot) end
		if not slot or slot < 1 then return end

		local shot = {
			id = id, ent = ent, viewer = ply, slot = slot, config = config, started = CurTime(),
			life = ply:GetNWInt("HS2_WHLife", 0), role = ply:Team(),
		}
		camera = shot
		HS2_PillCamTakeOver("HS2_CinematicView", ent)
		hook.Add("CalcView", "HS2_CinematicView", function(viewer, pos, angles, fov)
			if not HS2_CinematicActive(viewer) then return end
			local attachment = shot.ent:GetAttachment(shot.slot)
			if not attachment then return end
			local t = math.Clamp((CurTime() - shot.started) / shot.config.transition, 0, 1)
			t = t * t * (3 - 2 * t)
			if shot.config.light then
				local dl = DynamicLight(viewer:EntIndex())
				if dl then
					dl.pos = attachment.Pos
					dl.r, dl.g, dl.b = 230, 240, 255
					dl.brightness, dl.size, dl.decay, dl.dietime = 0.45, 125, 950, CurTime() + 0.1
				end
			end
			return {
				origin = LerpVector(t, pos, attachment.Pos),
				angles = LerpAngle(t, angles, attachment.Ang),
				fov = Lerp(t, fov, shot.config.fov or fov),
				drawviewer = false,
			}
		end)
	end

	function HS2_CinematicActive(viewer)
		return camera ~= nil and viewer == camera.viewer and HS2_PillCamState.name == "HS2_CinematicView"
			and HS2_WH_RoundActive() and HS2_WH_IsRoundPlayer(viewer, camera.role)
			and viewer:GetNWInt("HS2_WHLife", 0) == camera.life and IsValid(camera.ent)
	end

	hook.Add("Think", "HS2_CinematicView", function()
		if not camera then return end
		if not HS2_CinematicActive(LocalPlayer()) or CurTime() - camera.started > 30 then ClearCinematic() end
	end)

	hook.Add("PreDrawViewModel", "HS2_CinematicView", function(_, ply)
		if HS2_CinematicActive(ply) and not camera.config.showWeapon then return true end
	end)

	hook.Add("RenderScreenspaceEffects", "HS2_CinematicView", function()
		if not HS2_CinematicActive(LocalPlayer()) or not camera.config.grade
			or not camera.ent:GetAttachment(camera.slot) then return end
		local impact = CurTime() - camera.started - 3.25
		if impact <= 0 then return end
		local f = math.Clamp(impact / 0.18, 0, 1)
		DrawColorModify({
			["$pp_colour_addr"] = 0.08 * f,
			["$pp_colour_addg"] = 0,
			["$pp_colour_addb"] = 0,
			["$pp_colour_brightness"] = -0.16 * f,
			["$pp_colour_contrast"] = 1 + 0.22 * f,
			["$pp_colour_colour"] = 1 - 0.52 * f,
			["$pp_colour_mulr"] = 0,
			["$pp_colour_mulg"] = 0,
			["$pp_colour_mulb"] = 0,
		})
	end)

	-- Привязка старых сетевых сообщений к камере через модель и конкретный сценарий.
	function HS2_RegisterCinematic(name, config)
		net.Receive(name, function()
			local ent, enabled = net.ReadEntity(), net.ReadBool()
			HS2_CinematicCamera(name, ent, enabled, config)
		end)
	end
end

if SERVER then
	util.AddNetworkString("HS2_PillJumpCam")
	util.AddNetworkString("PILLSJUMPCAM")
end

function HS2_PillJumpCam(target, ent, state, mode)
	if not SERVER or not IsValid(target) or not target:IsPlayer() then return end
	net.Start("HS2_PillJumpCam")
	net.WriteString(mode or "toybox")
	net.WriteEntity(ent)
	net.WriteBool(state and true or false)
	net.Send(target)
end

-- Read-only snapshot for embedded packs. Keep each pack's own hook/order.
-- A costume can spawn or disappear between two hooks in the same tick.
do
	local list, stamp
	local function invalidate(ent)
		if list and ent:GetClass() == "pill_ent_costume" then list = nil end
	end
	hook.Add("OnEntityCreated", "HS2_CostumeList", invalidate)
	hook.Add("EntityRemoved", "HS2_CostumeList", invalidate)

	function HS2.PillCostumes()
		local now = SERVER and engine.TickCount() or FrameNumber()
		if not list or now ~= stamp then
			list = ents.FindByClass("pill_ent_costume")
			stamp = now
		end
		return list
	end
end

-- A networked costume can arrive before its Lua methods, form or puppet.
-- All embedded observers of that entity share one pending retry.
local PILL_READY_TIMEOUT = 15
local pendingPills = {}

local function PillReady(ent)
	return ent.formTable ~= nil and isfunction(ent.GetPuppet) and IsValid(ent:GetPuppet())
end

function HS2_WhenPillReady(ent, fn)
	if not IsValid(ent) then return end
	if PillReady(ent) then fn(ent) return end
	local item = { callback = fn, deadline = RealTime() + PILL_READY_TIMEOUT }
	local waiting = pendingPills[ent]
	if waiting then
		waiting[#waiting + 1] = item
		return
	end

	waiting = { item }
	pendingPills[ent] = waiting
	local function retry()
		if not IsValid(ent) then pendingPills[ent] = nil return end
		if PillReady(ent) then
			pendingPills[ent] = nil
			for _, observer in ipairs(waiting) do
				if not IsValid(ent) then break end
				-- One broken extension must not suppress the remaining observers.
				local ok, err = pcall(observer.callback, ent)
				if not ok then ErrorNoHalt("[HS2] Pill ready: " .. tostring(err) .. "\n") end
			end
			return
		end
		local now = RealTime()
		while waiting[1] and waiting[1].deadline < now do table.remove(waiting, 1) end
		if not waiting[1] then pendingPills[ent] = nil return end
		timer.Simple(0.05, retry)
	end
	timer.Simple(0.05, retry)
end

-- Only opt-in costume handlers need this delay. Leave hook.Add, NPC
-- relationships and other addons' entity creation hooks untouched.
function HS2.OnCostumeCreated(id, fn)
	hook.Add("OnEntityCreated", id, function(ent)
		local class = IsValid(ent) and ent:GetClass()
		if class == "pill_ent_costume" then
			HS2_WhenPillReady(ent, fn)
		elseif not class or class == "" then
			-- During early creation some entities have no classname yet.
			-- Keep the pack's original deferred class check in this case.
			fn(ent)
		end
	end)
end

local function PillBaseReady()
	return type(pk_pills) == "table" and isfunction(pk_pills.getPillTable)
		and isfunction(pk_pills.register) and (isfunction(pk_pills.apply) or isfunction(pk_pills.getMappedEnt))
end

local function FormReady(form)
	if not PillBaseReady() then return false end
	local ok, res = pcall(pk_pills.getPillTable, form)
	return ok and res ~= nil
end

-- отдельно установленный аддон рабочий: его файл есть и (если указан form) пилл зарегистрирован
local function InstalledWorks(a)
	if not file.Exists(a.guard, "LUA") then return false end
	if a.id == "3651773302" then return PillBaseReady() end
	if not a.form then return true end

	return FormReady(a.form)
end

for _, a in ipairs(HS2_EMBEDDED_ADDONS) do
	if a.contentOnly then
		HS2_EMBEDDED_LOADED[a.id] = true
	elseif InstalledWorks(a) and not a.forceEmbedded then
		-- такой аддон установлен на сервере отдельно и работает -> работает он
		a.skipped = true
	elseif a.form and not PillBaseReady() then
		a.error = "pill base unavailable"
		ErrorNoHalt("[HS2] " .. a.name .. " пропущен: база пиллов не готова\n")
	elseif file.Exists(ROOT .. a.dir .. "/" .. a.guard, "LUA") then
		if SERVER then SendTree(a.dir .. "/") end
		if SERVER and a.forceEmbedded and file.Exists(a.guard, "LUA") then
			print("[HS2] встроенная версия " .. a.name .. " заменяет установленную Workshop-версию")
		end

		local oldBase, oldLoaded, oldMarked = pk_pills, package.loaded.pk_pills, HS2_EMBEDDED_MODULES.pk_pills
		local ok, err = pcall(LoadAddon, a)
		if ok and a.id == "3651773302" and not PillBaseReady() then
			ok, err = false, "pk_pills API is incomplete after load"
		elseif ok and a.form and not FormReady(a.form) then
			ok, err = false, "pill form is not registered: " .. a.form
		end

		if ok then
			HS2_EMBEDDED_LOADED[a.id] = true
		else
			if a.id == "3651773302" then
				pk_pills, package.loaded.pk_pills, HS2_EMBEDDED_MODULES.pk_pills = oldBase, oldLoaded, oldMarked
			end
			a.error = tostring(err)
			ErrorNoHalt("[HS2] встроенный аддон " .. a.name .. " не загрузился: " .. a.error .. "\n")
		end
	end
end

-- Майкл Майерс (Pack 5): SWEP лежит папкой (shared.lua + motion.lua), а загрузчик выше умеет
-- только однофайловые оружия. Регистрируем отсюда — путь вниз от корня режима работает;
-- сам shared.lua инклюдит motion.lua относительно себя. На обоих realm'ах.
do
-- Майкл Майерс (Pack 5): SWEP лежит папкой, а загрузчик выше умеет только однофайловые.
-- r26: путь include разный на сервере и клиенте (на сервере файлы под <режим>/gamemode/addons/,
-- на клиенте — под addons/ в lua-корне). Берём тот, который реально существует, и проверяем,
-- что методы оружия действительно загрузились: иначе клиент получал пустой SWEP и падал
-- на w:GetAttack() / w:SetBodyYaw().
do
	local name = (GM and GM.FolderName or "hideandseek2") .. "/gamemode/addons/pack5_michael_myers/lua/weapons/weapon_halloween_knife/"
	local dl = "addons/pack5_michael_myers/lua/weapons/weapon_halloween_knife/"
	local folder = file.Exists(dl .. "shared.lua", "LUA") and dl or name
	if HS2_EMBEDDED_LOADED["pack5_michael_myers"] and not weapons.GetStored("weapon_halloween_knife")
		and file.Exists(folder .. "shared.lua", "LUA") then
		SWEP = { Folder = folder, ClassName = "weapon_halloween_knife", Primary = {}, Secondary = {} }
		local ok, err = pcall(include, folder .. "shared.lua")
		if not ok then print("[HS2] weapon_halloween_knife: " .. tostring(err)) end
		if not isfunction(SWEP.GetAttack) and folder ~= name and file.Exists(name .. "shared.lua", "LUA") then
			-- первый путь дал неполный SWEP — пробуем второй
			SWEP = { Folder = name, ClassName = "weapon_halloween_knife", Primary = {}, Secondary = {} }
			local ok2, err2 = pcall(include, name .. "shared.lua")
			if not ok2 then print("[HS2] weapon_halloween_knife (2): " .. tostring(err2)) end
		end
		if not isfunction(SWEP.GetAttack) then
			print("[HS2] weapon_halloween_knife: shared.lua не загрузился (нет GetAttack) — оружие не регистрируем")
		else
			if not SWEP.Base then SWEP.Base = "weapon_base" end
			weapons.Register(SWEP, "weapon_halloween_knife")
		end
		SWEP = nil
	end
end
end

-- Pack 1: шокер тоже лежит папкой (weapons/weapon_taser/shared.lua), а загрузчик выше
-- регистрирует только однофайловые SWEP. Регистрируем вручную, на обоих realm'ах.
do
	local folder = "addons/pack1_taser/lua/weapons/weapon_taser/"
		local probe = SERVER and (ROOT .. "pack1_taser/lua/weapons/weapon_taser/shared.lua") or (folder .. "shared.lua")
		if HS2_EMBEDDED_LOADED["pack1_taser"] and file.Exists(probe, "LUA") and not weapons.GetStored("weapon_taser") then
		SWEP = { Folder = folder, ClassName = "weapon_taser", Primary = {}, Secondary = {} }
		include(folder .. "shared.lua")
		if not SWEP.Base then SWEP.Base = "weapon_base" end
		weapons.Register(SWEP, "weapon_taser")
		SWEP = nil
	end
end

if CLIENT then
	local function CameraConfig(mode, ent)
		local model = string.lower(IsValid(ent) and ent:GetModel() or "")
		if mode == "indoraptor" or string.find(model, "indoraptor", 1, true) then return 1, 80, "indo" end
		if mode == "pumpkin" or string.find(model, "pumpkin", 1, true) then return "camera", 90, "pr" end
		return "camera", 60, "toybox"
	end

	local function ReceiveCamera(mode, ent, state)
		local attachment, fov = CameraConfig(mode, ent)
		HS2_CinematicCamera(mode, ent, state, { attachment = attachment, fov = fov, transition = 0.25 })
	end

	net.Receive("HS2_PillJumpCam", function()
		local mode = net.ReadString()
		local ent = net.ReadEntity()
		local state = net.ReadBool()
		ReceiveCamera(mode, ent, state)
	end)
	net.Receive("PILLSJUMPCAM", function()
		local ent = net.ReadEntity()
		local state = net.ReadBool()
		ReceiveCamera("legacy", ent, state)
	end)
end

if SERVER then
	local content = HS2.Content
	local manifest = content.Manifest()
	local fastdl = content.Enabled("hs2_addons_fastdl")
	local workshop = content.Enabled("hs2_addons_workshop_dl")
	if content.errors["addons/manifest.lua"] then
		ErrorNoHalt("[HS2] addons/manifest.lua: " .. content.errors["addons/manifest.lua"] .. "\n")
	end
	for _, a in ipairs(HS2_EMBEDDED_ADDONS) do
		local ready = HS2_EMBEDDED_LOADED[a.id] or a.skipped
		local id = a.workshopId or (tonumber(a.id) and a.id)
		if id then content.Workshop(id, ready and workshop) end
		for wsid in pairs(a.workshopIDs or {}) do content.Workshop(wsid, ready and workshop) end
		for path in pairs(a.files or {}) do content.Register(path, a.id, ready and fastdl) end
		for _, path in ipairs(manifest[a.id] or {}) do
			-- Стандартные m/f/z_anm есть даже в чистой игре. Их наличие не означает установку AM4.
			local base = a.id == "pack3_am4_assets" and path:match("^models/[mfz]_anm%.")
			local send = ready and fastdl and (not base or content.FileStatus("models/player/ani_am4/ani_base.mdl") == "present")
			content.Register(path, a.id, send)
		end
		if ready and not fastdl and not (workshop and (id or next(a.workshopIDs or {}))) and #(manifest[a.id] or {}) > 0 then
			print("[HS2] " .. a.name .. ": раздача контента отключена, проверьте установку у клиентов")
		end
	end

	concommand.Add("hs2_addons", function(ply)
		if IsValid(ply) and not ply:IsSuperAdmin() then return end

		for _, a in ipairs(HS2_EMBEDDED_ADDONS) do
			local st = HS2_EMBEDDED_LOADED[a.id] and "встроен" or (a.skipped and "установлен отдельно" or (a.error and ("ошибка: " .. a.error) or "нет файлов"))
			print(string.format("[HS2] %-12s %-45s %s", a.id, a.name, st))
		end
	end)
end
