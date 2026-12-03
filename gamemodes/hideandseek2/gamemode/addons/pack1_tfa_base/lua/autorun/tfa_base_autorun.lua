-- HS2: во встроенной копии файлы оружия грузятся через include, и часть из них читает
-- глобальный GAMEMODE на этапе загрузки (hud.lua). Если он ещё не создан - подставляем
-- таблицу режима, иначе падает 'attempt to index global GAMEMODE (a nil value)'.
GAMEMODE = GAMEMODE or GM or {}

if SERVER then AddCSLuaFile() end

TFA = TFA or {}

local version = 4.798
local version_string = "4.7.9.8"

local function testFunc()
end

local my_path = debug.getinfo(testFunc)
if my_path and type(my_path) == "table" and my_path.short_src then
	my_path = my_path["short_src"]
else
	my_path = "legacy"
end

local official_modules_sorted = {
	"tfa_commands.lua",
	"cl_tfa_commands.lua", -- we need to load clientside convars before anything else

	"tfa_envcheck.lua",

	"tfa_data.lua",
	"tfa_ammo.lua",
	"tfa_attachments.lua",
	"tfa_ballistics.lua",
	"tfa_bodygroups.lua",

	"tfa_darkrp.lua",
	"tfa_effects.lua",
	"tfa_functions.lua",
	"tfa_hooks.lua",
	"tfa_keybinds.lua",
	"tfa_keyvalues.lua",
	"tfa_matproxies.lua",
	"tfa_melee_autorun.lua",
	"tfa_meta.lua",
	"tfa_netcode.lua",
	"tfa_small_entities.lua",
	"tfa_npc_teamcolor.lua",
	"tfa_npc_weaponmenu.lua",
	"tfa_nzombies.lua",
	"tfa_particles.lua",
	"tfa_snd_timescale.lua",
	"tfa_soundscripts.lua",
	"tfa_tttpatch.lua",

	"sv_tfa_settingsmenu.lua", -- TFA.BASE_LOAD_COMPLETE server

	"cl_tfa_attachment_icon.lua",
	"cl_tfa_attachment_panel.lua",
	"cl_tfa_attachment_tip.lua",

	"cl_tfa_devtools.lua",
	"cl_tfa_fonts.lua",
	"cl_tfa_hitmarker.lua",
	"cl_tfa_inspection.lua",
	"cl_tfa_materials.lua",
	"cl_tfa_models.lua",
	"cl_tfa_particles_lua.lua",
	"cl_tfa_projtex.lua",
	"cl_tfa_rendertarget.lua",
	"cl_tfa_rtbgblur.lua",
	"cl_tfa_settingsmenu.lua",
	"cl_tfa_vgui.lua",
	"cl_tfa_vm_blur.lua",
	"cl_tfa_stencilsights.lua",
	"cl_tfa_subcategories.lua", -- TFA.BASE_LOAD_COMPLETE client
}

local official_modules = {}

for _, modulename in ipairs(official_modules_sorted) do
	official_modules[modulename] = true
end

TFA_BASE_VERSION = version
TFA_BASE_VERSION_STRING = version_string
TFA_BASE_VERSION_CHANGES = "In-game changelog has been removed.\nCheck GitHub or Steam Workshop change notes."
TFA_FILE_PATH = my_path

TFA.BASE_LOAD_COMPLETE = false

TFA.Enum = TFA.Enum or {}

--[[ HS2: the addon is embedded into the gamemode (gamemode/addons/pack1_tfa_base), so it is no
     longer under lua/, and "tfa/..." paths cannot be found from the lua/ root anymore. The root
     is resolved once: on the server it is <gamemode>/gamemode/addons/..., on the client it is
     addons/... (files downloaded from the server). If the addon is installed separately
     (Workshop), neither probe matches and the plain "tfa/" root is kept. ]]
TFA_HS2_ROOT = "tfa/"
for _, pre in ipairs({
	"addons/pack1_tfa_base/lua/",
	((GM and GM.FolderName) or "hideandseek2") .. "/gamemode/addons/pack1_tfa_base/lua/",
}) do
	if file.Exists(pre .. "tfa/enums/statusnew.lua", "LUA") then
		TFA_HS2_ROOT = pre .. "tfa/"
		break
	end
end

local flist = file.Find(TFA_HS2_ROOT .. "enums/*.lua","LUA")

for _, filename in pairs(flist) do
	local typev = "SHARED"

	if filename:StartWith("cl_") then
		typev = "CLIENT"
	elseif filename:StartWith("sv_") then
		typev = "SERVER"
	end

	if SERVER and typev ~= "SERVER" then
		AddCSLuaFile(TFA_HS2_ROOT .. "enums/" .. filename)
	end

	if SERVER and typev ~= "CLIENT" or CLIENT and typev ~= "SERVER" then
		include(TFA_HS2_ROOT .. "enums/" .. filename)
	end
end

hook.Run("TFABase_PreEarlyInit")

for _, filename in ipairs(official_modules_sorted) do
	if filename:StartWith("cl_") then
		if SERVER then
			AddCSLuaFile(TFA_HS2_ROOT .. "modules/" .. filename)
		else
			include(TFA_HS2_ROOT .. "modules/" .. filename)
		end
	elseif filename:StartWith("sv_") then
		if SERVER then
			include(TFA_HS2_ROOT .. "modules/" .. filename)
		end
	else
		if SERVER then
			AddCSLuaFile(TFA_HS2_ROOT .. "modules/" .. filename)
		end

		include(TFA_HS2_ROOT .. "modules/" .. filename)
	end
end

hook.Run("TFABase_EarlyInit")
hook.Run("TFABase_PreInit")

flist = file.Find(TFA_HS2_ROOT .. "modules/*.lua", "LUA")
local toload = {}
local toload2 = {}

for _, filename in pairs(flist) do
	if not official_modules[filename] then
		local typev = "SHARED"

		if filename:StartWith("cl_") then
			typev = "CLIENT"
		elseif filename:StartWith("sv_") then
			typev = "SERVER"
		end

		if SERVER and typev ~= "SERVER" then
			AddCSLuaFile(TFA_HS2_ROOT .. "modules/" .. filename)
		end

		if SERVER and typev == "SERVER" or CLIENT and typev == "CLIENT" then
			table.insert(toload2, filename)
		elseif typev == "SHARED" then
			table.insert(toload, filename)
		end
	end
end

local yell = #toload ~= 0 or #toload2 ~= 0

table.sort(toload)
table.sort(toload2)

for _, filename in ipairs(toload) do
	include(TFA_HS2_ROOT .. "modules/" .. filename)
	print("[TFA Base] [!] Loaded unofficial module " .. string.sub(filename, 1, -5) .. ".")
end

for _, filename in ipairs(toload2) do
	include(TFA_HS2_ROOT .. "modules/" .. filename)
	print("[TFA Base] [!] Loaded unofficial module " .. string.sub(filename, 1, -5) .. ".")
end

hook.Run("TFABase_Init")
hook.Run("TFABase_PreFullInit")

flist = file.Find(TFA_HS2_ROOT .. "external/*.lua", "LUA")
toload = {}
toload2 = {}

for _, filename in pairs(flist) do
	local typev = "SHARED"

	if filename:StartWith("cl_") then
		typev = "CLIENT"
	elseif filename:StartWith("sv_") then
		typev = "SERVER"
	end

	if SERVER and typev ~= "SERVER" then
		AddCSLuaFile(TFA_HS2_ROOT .. "external/" .. filename)
	end

	if SERVER and typev == "SERVER" or CLIENT and typev == "CLIENT" then
		table.insert(toload2, filename)
	elseif typev == "SHARED" then
		table.insert(toload, filename)
	end
end

table.sort(toload)
table.sort(toload2)

for _, filename in ipairs(toload) do
	include(TFA_HS2_ROOT .. "external/" .. filename)
end

for _, filename in ipairs(toload2) do
	include(TFA_HS2_ROOT .. "external/" .. filename)
end

if yell then
	print("[TFA Base] [!] Some of files not belonging to TFA Base were loaded from tfa/modules/ directory")
	print("[TFA Base] This behavior is kept for backward compatiblity and using this is highly discouraged!")
	print("[TFA Base] Files loaded this way have no pre-defined sorting applied and result of execution of those files is undefined.")
	print("[TFA Base] If you are author of these files, please consider moving your modules to tfa/external/ as soon as possible.")
end

hook.Run("TFABase_FullInit")

if not VLL2_FILEDEF then
	TFAUpdateAttachments(false)
end

hook.Run("TFABase_LateInit")
--[[ HS2: the addon is embedded (gamemode/addons/pack1_tfa_base), so the engine does not scan its
     lua/weapons and lua/effects folders the way it scans lua/ and addons/<addon>/lua/. Everything
     below registers that content manually, using TFA_HS2_ROOT (lua/-relative, resolved above). ]]
do
	local luaRoot = (TFA_HS2_ROOT:gsub("tfa/$", "")) -- .../pack1_tfa_base/lua/

	-- r99: register gun -> bash -> melee, and expose raw tables until weapons.OnLoaded derives them.
	local function RegisterWeaponBase(class, entry, folderBase)
		if weapons.GetStored(class) then return end

		local folder = luaRoot .. "weapons/"
		if folderBase then folder = folder .. class .. "/" end
		SWEP = { Folder = folder, ClassName = class, Primary = {}, Secondary = {} }

		local ok = pcall(include, folder .. entry)
		if ok then
			if not SWEP.Base then SWEP.Base = "weapon_base" end
			weapons.Register(SWEP, class)
			baseclass.Set(class, weapons.GetStored(class))
		else
			print("[TFA Base] HS2: could not load weapon base " .. class)
		end

		SWEP = nil
	end

	RegisterWeaponBase("tfa_gun_base", SERVER and "init.lua" or "cl_init.lua", true)
	RegisterWeaponBase("tfa_bash_base", "tfa_bash_base.lua")
	RegisterWeaponBase("tfa_melee_base", SERVER and "init.lua" or "cl_init.lua", true)

	-- client effects: lua/effects/<class>/init.lua
	if CLIENT then
		local done = {}
		local _, dirs = file.Find(luaRoot .. "effects/*", "LUA")

		for _, class in ipairs(dirs or {}) do
			if not done[class] then
				done[class] = true
				EFFECT = { Folder = luaRoot .. "effects/" .. class .. "/" }

				if pcall(include, luaRoot .. "effects/" .. class .. "/init.lua") then
					effects.Register(EFFECT, class)
				else
					print("[TFA Base] HS2: could not load effect " .. class)
				end

				EFFECT = nil
			end
		end
	end
end