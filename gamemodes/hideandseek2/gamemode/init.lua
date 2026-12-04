DeriveGamemode("sandbox")

AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("sv_hs2_netguard.lua") -- защита net от спама; до shared.lua, чтобы модули могли её использовать
-- запасной вариант: если sv_hs2_netguard.lua не установлен, сообщения работают как раньше (без защиты от спама)
HS2 = HS2 or {}

--[[ r56: печать в консоль сервера одним префиксом. Функция вызывалась в LoadProfile,
     но нигде не была определена — каждый заход игрока падал с
     "attempt to call field 'Print' (a nil value)" и профиль не загружался. ]]
if not HS2.Print then
	function HS2.Print(fmt, ...)
		local text = select("#", ...) > 0 and string.format(tostring(fmt), ...) or tostring(fmt)
		MsgC(Color(245, 199, 26), "[HS2] ", Color(230, 230, 230), text .. "\n")
	end
end

if not HS2.NetReceive then
	MsgC(Color(255, 90, 90), "[HS2] ", Color(230, 230, 230), "Файл sv_hs2_netguard.lua не найден: защита сети от спама выключена. Положите его рядом с init.lua.\n")

	function HS2.NetAllow() return true end

	function HS2.NetReceive(name, rate, burst, fn)
		util.AddNetworkString(name)
		net.Receive(name, fn)
	end
end

include("sv_hs2_storage.lua")
include("shared.lua")

HS2_CHARACTERS = HS2_CHARACTERS or {}
HS2_SKINS = HS2_SKINS or {}
HS2_COSMETICS = HS2_COSMETICS or {}
HS2_LMS_TRACKS = HS2_LMS_TRACKS or {}

util.AddNetworkString("HS2_LMS_Music")
util.AddNetworkString("HS2_UnstuckReq")
util.AddNetworkString("HS2_LMS_WH")
util.AddNetworkString("HS2_LMS_End")
util.AddNetworkString("HS2_LMS_Duration")
util.AddNetworkString("HS2_MenuRequest")
util.AddNetworkString("HS2_MenuData")
util.AddNetworkString("HS2_Reward")
util.AddNetworkString("HS2_EquipChar")
util.AddNetworkString("HS2_BuyItem")
util.AddNetworkString("HS2_EquipSkin")
util.AddNetworkString("HS2_ShopResult")
util.AddNetworkString("HS2_AdminCmd")
util.AddNetworkString("HS2_EquipCosmetic")
util.AddNetworkString("HS2_CosmeticsRequest")
util.AddNetworkString("HS2_CosmeticsData")
util.AddNetworkString("HS2_SaveAppearance")
util.AddNetworkString("HS2_AppearanceResult")
util.AddNetworkString("HS2_SpawnsData")
util.AddNetworkString("HS2_Editor")
util.AddNetworkString("HS2_EditorState")
util.AddNetworkString("HS2_EditorPlace")
util.AddNetworkString("HS2_EditorRemove")
util.AddNetworkString("HS2_BustEffect")
util.AddNetworkString("HS2_Chase")
util.AddNetworkString("HS2_TasksData")
util.AddNetworkString("HS2_RoundOutcome")
util.AddNetworkString("HS2_TaskGame2")
util.AddNetworkString("HS2_TaskGame2Answer")
util.AddNetworkString("HS2_LMS_Aura")
util.AddNetworkString("HS2_RoundIntro")
util.AddNetworkString("HS2_RestrictedRequest")
util.AddNetworkString("HS2_RestrictedList")
util.AddNetworkString("HS2_SettingsReq")
util.AddNetworkString("HS2_SettingsData")
util.AddNetworkString("HS2_DefaultsData")

-- Persistent server JSON records, migrated without deleting legacy files.
HS2.RecordRetry = HS2.RecordRetry or {}
HS2.RecordBlocked=HS2.RecordBlocked or {}
local function HS2_StoreRecord(key, data)
	if HS2.RecordBlocked[key] then return HS2.SQLError("record "..key,"original record not loaded; write refused") end
	local json=HS2.SQLJSON(data,"record "..key)
	local ok=json and HS2.SQLAtomic("record "..key,function()
		return HS2.SQLWrite("INSERT OR REPLACE INTO hs2_records (key, value) VALUES ("..sql.SQLStr(key)..", "..sql.SQLStr(json)..")","record "..key)
	end)
	HS2.RecordRetry[key]=not ok and true or nil
	return ok==true
end
sql.Query("CREATE TABLE IF NOT EXISTS hs2_records (key TEXT PRIMARY KEY, value TEXT NOT NULL)")
local function HS2_LoadRecord(key, legacy)
	local rows=HS2.SQLQuery("SELECT value FROM hs2_records WHERE key = "..sql.SQLStr(key),"load record "..key)
	if rows==false then
		HS2.RecordBlocked[key]=true
		return util.JSONToTable(file.Read(legacy,"DATA") or "") or {}
	end
	HS2.RecordBlocked[key]=nil
	if rows and rows[1] then
		local data = util.JSONToTable(rows[1].value or "")
		if istable(data) then return data end
		HS2.RecordBlocked[key]=true
		HS2.SQLError("load record "..key,"invalid JSON; original preserved")
		return util.JSONToTable(file.Read(legacy,"DATA") or "") or {}
	end
	local data = util.JSONToTable(file.Read(legacy, "DATA") or "") or {}
	HS2_StoreRecord(key, data)
	return data
end

-- r16: свои значения «по умолчанию» админа (P-меню → «По умолчанию»), хранятся в data/hs2_defaults.json.
-- Ими пользуются все сбросы, и они ставятся при старте карты для настроек, которые ещё ни разу не меняли
HS2_CustomDefaults = HS2_CustomDefaults or HS2_LoadRecord("custom_defaults", "hs2_defaults.json")

function HS2_DefaultOf(name)
	local v = HS2_CustomDefaults[name]
	if v ~= nil then return tostring(v) end
	local cv = GetConVar(name)
	return cv and cv:GetDefault()
end

function HS2_SendDefaults(to)
	net.Start("HS2_DefaultsData")
	net.WriteTable(HS2_CustomDefaults)
	if to then net.Send(to) else
		local list = {}
		for _, p in ipairs(player.GetAll()) do if p:IsSuperAdmin() then list[#list + 1] = p end end
		net.Send(list)
	end
end

local function HS2_SaveDefaults()
	local ok=HS2_StoreRecord("custom_defaults", HS2_CustomDefaults)
	HS2_SendDefaults()
	return ok
end

local HS2_SetSetting

-- сброс одной настройки к умолчанию (своему или встроенному); true — если значение изменилось
local function HS2_ResetCV(name)
	local cv, d = GetConVar(name), HS2_DefaultOf(name)
	if not cv or not d or cv:GetString() == d then return false end
	cv:SetString(d)
	return HS2_SetSetting("cv_" .. name, cv:GetString())
end

HS2.NetReceive("HS2_SettingsReq", 1, 3, function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end

	local t = {}

	for name in pairs(HS2_AdminConVars) do
		local cv = GetConVar(name)
		if cv then t[name] = cv:GetString() end
	end

	net.Start("HS2_SettingsData")
	net.WriteTable(t)
	net.Send(ply)
	if ply:IsSuperAdmin() then HS2_SendDefaults(ply) end
end)

function HS2_GetCosmeticModelSafe(ply)
	if HS2 and HS2.GetProfile and HS2.GetCosmeticModel then
		return HS2.GetCosmeticModel(ply)
	end

	return "models/player/phoenix.mdl"
end

HS2 = HS2 or {}

HS2.State = { WAITING = 0, ACTIVE = 1, ENDED = 2 }
HS2.CHAR_SURVIVOR = "survivor_default"
HS2.CHAR_KILLER = "killer_default"

local function HS2_CVNum(name, def)
	local cv = GetConVar(name)

	if not cv then return def end

	return cv:GetFloat()
end

local function HS2_CVBool(name, def)
	local cv = GetConVar(name)

	if not cv then return def end

	return cv:GetBool()
end

SetGlobalInt("HS2_State", HS2.State.WAITING)
SetGlobalFloat("HS2_EndTime", 0)
SetGlobalBool("HS2_LMS", false)
SetGlobalFloat("HS2_LMS_EndTime", 0)
SetGlobalString("HS2_LMS_Player", "")
SetGlobalFloat("HS2_AutoStartAt", 0)
SetGlobalInt("HS2_IntermissionCount",0)
SetGlobalInt("HS2_IntermissionNeed",0)
SetGlobalBool("HS2_IntermissionReady",false)

HS2.NextUpdate = 0
HS2.LastUpdate = CurTime()
HS2.ULXRegistered = false
HS2.DoubleTroubleOverride = false
HS2.ForcedKiller = nil
HS2.ForcedLMSTrack = nil
HS2.RoundStartTime = 0
HS2.LMS_Survivor = nil
HS2.AutoStartAt = 0
HS2.RoundLockUntil = 0

--[[ PILL PACK ]]

function HS2.PillBaseInstalled()
	return type(pk_pills) == "table" and isfunction(pk_pills.apply)
end

function HS2.GetPillEnt(ply)
	if not HS2.PillBaseInstalled() then return NULL end
	if not isfunction(pk_pills.getMappedEnt) then return NULL end

	local pill = pk_pills.getMappedEnt(ply)
	if not IsValid(pill) then return NULL end

	-- игрок реально в пилле: родитель/скрытая модель пака. База tewg делает наоборот —
	-- костюм ребёнок игрока, игрок скрыт RENDERMODE_NONE; раньше такой пилл через 1 с
	-- считался «вышедшим», и ЛКМ EXE/Aka Manto шёл в запасной выбив (удалял двери)
	if ply:GetParent() == pill or pill:GetParent() == ply or ply:GetNoDraw() then return pill end

	-- grace-период сразу после apply
	if (ply.HS2_PillApplyTime or 0) + 1.0 > CurTime() then return pill end

	-- всяческий мэппинг после добровольного выхода: пилла НЕТ (иначе ломался выбив дверей —
	-- брались скорость/трейс «мёртвого» пилла и KeyPress-фолбэк выходил по IsValid(pill))
	return NULL
end

-- после выхода из пилла возвращаем «пешее» состояние: скорость ходьбы, флаги буста
hook.Add("Think", "HS2_PillExitRestore", function()
	for _, ply in ipairs(player.GetAll()) do
		if ply.HS2_WasInPill and not IsValid(HS2.GetPillEnt(ply)) then
			ply.HS2_WasInPill = nil
			ply.HS2_NextBust = 0
			ply:SetNoDraw(false)
			if ply:GetParent() ~= NULL and not IsValid(ply:GetParent()) then ply:SetParent(NULL) end
		elseif not ply.HS2_WasInPill and IsValid(HS2.GetPillEnt(ply)) then
			ply.HS2_WasInPill = true
		end
	end
end)

-- Флаги и блоки движения паков живут на самом игроке, а снимают их таймеры, которые гибнут
-- вместе с пиллом (конец раунда/смерть посреди скримера, невидимости EYX, зрения Ao Oni).
-- Залипший DisablePillMovement/Freeze держал игрока на месте до следующего раунда, а
-- OnHold/isInvisible блокировали ЛКМ нового пилла. Снимаем всё: перед apply, при снятии
-- пилла (RestorePill и удаление костюма), при смерти и в конце раунда.
local PACK_PLY_FLAGS = { "OnHold", "isInvisible", "InvisEYX", "isOnCooldown", "wallsdelay", "_isSilent", "_postKillCooldown", "_akaKillBusy", "grab", "HS2_OniKillLock", "_rpp_standstilldur" }
local PACK_PLY_NWBOOLS = { "DisablePillMovement", "CinematicCamera", "PRwallhaks", "AkaManto_SilentMode", "AkaManto_PostKillCooldown", "DisableChaseMusic", "isPlayingDeathAnim" }
local PACK_PLY_NWINTS = { -- блоки движения Gentoi-паков «до момента времени»
	"DisableMovement_jumpscare_pill_bon", "DisableMovement_jumpscare_pill_bon_withered",
	"DisableMovement_jumpscare_pill_locust", "DisableMovement_jumpscare_pill_nosey",
	"DisableMovement_jumpscare_pill_rachel", "DisablePlayerMovement_gentoi_redrawn_stun",
	"DisableMovement_jumpscare_pill_ignited"
}

HS2.SQLWrite("CREATE TABLE IF NOT EXISTS hs2_settings (key TEXT PRIMARY KEY, value TEXT)","settings schema")
HS2.SettingRetry=HS2.SettingRetry or {}
local function HS2_GetSetting(k,def)
	if HS2.SettingRetry[k]~=nil then return HS2.SettingRetry[k] end
	local rows=HS2.SQLQuery("SELECT value FROM hs2_settings WHERE key = "..sql.SQLStr(k),"read setting "..k)
	if rows==false then return nil end
	return istable(rows) and rows[1] and rows[1].value or def
end
HS2_SetSetting=function(k,v)
	v=tostring(v)
	local ok=HS2.SQLAtomic("setting "..k,function()
		return HS2.SQLWrite("INSERT OR REPLACE INTO hs2_settings (key, value) VALUES ("..sql.SQLStr(k)..", "..sql.SQLStr(v)..")","setting "..k)
	end)
	HS2.SettingRetry[k]=not ok and v or nil
	return ok
end
	timer.Simple(0.8, function()
		if HS2_GetSetting("pill_jump_equal_migrated", "") ~= "" then return end
		HS2_SetSetting("pill_jump_equal_migrated", "1")
		local cv = GetConVar("hs2_pill_jump_power")
		if cv and HS2_GetSetting("cv_hs2_pill_jump_power", "") == "" and tonumber(cv:GetString()) == 260 then
			cv:SetString("200")
		end
	end)


function HS2.ClearPackLocks(ply)
	if not IsValid(ply) then return end

	for _, k in ipairs(PACK_PLY_FLAGS) do ply[k] = nil end
	for _, k in ipairs(PACK_PLY_NWBOOLS) do ply:SetNWBool(k, false) end
	for _, k in ipairs(PACK_PLY_NWINTS) do ply:SetNWInt(k, 0) end

	if ply:IsFlagSet(FL_FROZEN) then ply:Freeze(false) end
	ply:RemoveFlags(FL_NOTARGET)
	ply:DrawViewModel(true)

	if ply:Alive() and ply:GetObserverMode() == OBS_MODE_NONE and ply:GetMoveType() == MOVETYPE_NONE then
		ply:SetMoveType(MOVETYPE_WALK)
	end

	-- вне раунда скорость не трогает HS2_SpeedControl: убираем «скримерные» 0/80 ед/с паков
	if HS2.GetState() ~= HS2.State.ACTIVE and not IsValid(HS2.GetPillEnt(ply)) then
		ply:SetWalkSpeed(200)
		ply:SetRunSpeed(400)
		ply:SetCrouchedWalkSpeed(0.3)
	end
end

-- костюм удалён любым путём (restore, смерть, конец раунда, смена пилла): снимаем блоки с
-- его игрока и размораживаем недоеденную жертву скримера. Через тик — чтобы при смене пилла
-- (мимики) не снять блоки уже с нового костюма.
hook.Add("EntityRemoved", "HS2_PillRemovedLocks", function(ent)
	if not IsValid(ent) or not ent.formTable or not isfunction(ent.GetPillUser) then return end

	local ply = ent:GetPillUser()
	local victim = ent.jumpscare_entity

	timer.Simple(0, function()
		if IsValid(ply) and ply:IsPlayer() and not IsValid(HS2.GetPillEnt(ply)) then
			HS2.ClearPackLocks(ply)
		end

		if IsValid(victim) and victim:IsPlayer() and victim:Alive() and victim:IsFlagSet(FL_FROZEN) then
			victim:Freeze(false)
			victim:RemoveFlags(FL_NOTARGET)
			victim:DrawViewModel(true)
		end
	end)
end)

hook.Add("PlayerDeath", "HS2_PackLocksDeath", function(victim)
	HS2.ClearPackLocks(victim)
end)

function HS2.ApplyPill(ply, pillName)
	if not HS2.PillBaseInstalled() then
		print("[HS2] Pill base NOT installed")
		return false
	end

	if not pillName or pillName == "" then
		print("[HS2] Pill type is empty")
		return false
	end

	if not ply:Alive() then
		ply:Spawn()
	end

	HS2.ClearPackLocks(ply)

	-- единые скорости киллеров из конваров ещё до создания костюма
	if HS2_SyncPillSpeeds then HS2_SyncPillSpeeds() end

	local ok, err = pcall(function()
		ply.HS2_PillEnt = pk_pills.apply(ply, pillName, "force")
	end)

	if not ok then
		print("[HS2] Pill apply ERROR: " .. tostring(err))
		return false
	end

	if not IsValid(ply.HS2_PillEnt) then
		print("[HS2] Pill apply FAILED, wrong type?: " .. tostring(pillName))
		return false
	end

	ply.HS2_PillName = pillName
	ply.HS2_PillApplyTime = CurTime()
	HS2_ForcePillJumpPower(ply.HS2_PillEnt)
	if HS2_RestorePillCDs then HS2_RestorePillCDs(ply, ply.HS2_PillEnt) end

	return true
end

function HS2.RestorePill(ply)
	if not IsValid(ply) then return end

	if HS2.GetState() == HS2.State.ACTIVE and isfunction(HS2_OniRestoreHealth) then
		HS2_OniRestoreHealth(ply)
	end

	local restored
	if HS2.PillBaseInstalled() and isfunction(pk_pills.restore) then
		ply.HS2_InternalPillRestore = true
		local ok, err = pcall(function()
			restored = pk_pills.restore(ply, true)
		end)
		ply.HS2_InternalPillRestore = nil
		if not ok then print("[HS2] Pill restore ERROR: " .. tostring(err)) end

		local pill = pk_pills.getMappedEnt(ply)

		if IsValid(pill) then
			local doomed = pill

			timer.Simple(0.25, function()
				if IsValid(doomed) then
					pcall(function()
						doomed:Remove()
					end)
				end
			end)
		end
	end

	ply.HS2_PillEnt = nil
	ply.HS2_PillName = nil

	-- блоки снимаем сразу и ещё раз после удаления костюма (doomed:Remove через 0.25 с)
	HS2.ClearPackLocks(ply)
	timer.Simple(0.3, function()
		if IsValid(ply) and not IsValid(HS2.GetPillEnt(ply)) then HS2.ClearPackLocks(ply) end
	end)

	return restored == true
end

--[[ KILLER = PILL PACK ]]

-- выбранный киллер; запрещённый (пилл в бане) или неизвестный -> киллер по умолчанию
function HS2.GetKillerCharID(p)
	local id = p.equipped.killer

	if not HS2_CHARACTERS[id] or (HS2.IsCharBanned and HS2.IsCharBanned(id)) then
		id = HS2.CHAR_KILLER
	end

	return id
end

function HS2.GetKillerPillType(ply)
	local p = HS2.GetProfile(ply)
	local char = HS2_CHARACTERS[HS2.GetKillerCharID(p)]

	if not char then return nil end
	if char.noPill then return nil end -- SWEP-киллер (Майерс): оружие выдаёт набор, костюм не создаём
	if char.pill then return char.pill end

	if HS2.PillBaseInstalled() then
		local def = HS2_CHARACTERS[HS2.CHAR_KILLER]

		if def and def.pill then return def.pill end
	end

	return nil
end

--[[ LOBBY APPEARANCE ]]

function HS2.GetCosmeticModel(ply)
	local p = HS2.GetProfile(ply)

	if p.cosmetic and p.cosmetic ~= "" and not HS2.IsCosmeticRestricted(p.cosmetic) and util.IsValidModel(p.cosmetic) then
		return p.cosmetic
	end

	local playerModel = IsValid(ply) and ply:GetInfo("cl_playermodel") or ""
	if playerModel ~= "" and util.IsValidModel(playerModel) and not HS2.IsCosmeticRestricted(playerModel) then
		return playerModel
	end

	-- Своя косметика важнее класса; без неё используем нормальную модель выжившего.
	local charID = IsValid(ply) and ply:GetNWString("HS2_CharID", "") or ""
	local char = HS2_CHARACTERS[charID]
	if not char or char.role ~= "survivor" then char = HS2_CHARACTERS[p.equipped.survivor] or HS2_CHARACTERS[HS2.CHAR_SURVIVOR] end

	if char and char.model and util.IsValidModel(char.model) and not HS2.IsCosmeticRestricted(char.model) then
		return char.model
	end

	return "models/player/phoenix.mdl"
end

function HS2.ApplyLobbyAppearance(ply)
	if not IsValid(ply) then return end

	HS2.RestorePill(ply)
	local model = HS2.GetCosmeticModel(ply)
	ply:SetModel(model)
	HS2.ApplyModelAppearance(ply, model)
	if ply:Alive() then
		ply:SetMaxHealth(100)
		ply:SetHealth(100)
	end
	HS2.TeleportToSpawn(ply, "waiting")
end

--[[ PROFILES ]]

HS2.Profiles = HS2.Profiles or {} -- кэш профилей переживает автообновление файла (иначе несохранённое терялось)
HS2.PendingLoads=HS2.PendingLoads or {}
HS2.BotProfiles = HS2.BotProfiles or HS2_LoadRecord("bot_profiles", "hs2_bot_profiles.json")

local function HS2_ValidSteamID64(sid)
	-- Steam individual public accounts span both 7656119 and 7656120.
	-- Keep the 64-bit identifier as a string (Lua numbers lose precision).
	return isstring(sid) and #sid==17 and sid:match("^%d+$")~=nil
		and sid>"76561197960265728" and sid<="76561202255233023"
end

function HS2.ProfileKey(ply)
	if not IsValid(ply) then return nil end
	if ply:IsBot() then return "bot:" .. ply:Nick() end
	local sid=ply:SteamID64()
	if HS2_ValidSteamID64(sid) then ply.HS2_ValidatedProfileKey=sid; return sid end
	-- Steam may become unavailable during teardown. This key was obtained
	-- from this same player entity while authenticated.
	if HS2_ValidSteamID64(ply.HS2_ValidatedProfileKey) then return ply.HS2_ValidatedProfileKey end
	return nil
end

function HS2.ProfileAliases(ply)
	local aliases = {}
	local legacy = IsValid(ply) and ply:SteamID() or nil
	if isstring(legacy) and legacy ~= "" and legacy ~= "0" then aliases[#aliases + 1] = legacy end
	return aliases
end

sql.Query([[CREATE TABLE IF NOT EXISTS hs2_players (
	steamid TEXT PRIMARY KEY,
	money INTEGER,
	malice INTEGER,
	playtime INTEGER,
	wins_survivor INTEGER,
	wins_killer INTEGER,
	kills INTEGER,
	deaths INTEGER,
	lms_survived INTEGER,
	rounds INTEGER,
	chars TEXT,
	loadout TEXT
)]])

do
	local cols = {}
	local info = sql.Query("PRAGMA table_info(hs2_players)")

	if info then
		for _, r in ipairs(info) do
			cols[r.name] = true
		end
	end

	if not cols.chars then
		sql.Query("ALTER TABLE hs2_players ADD COLUMN chars TEXT DEFAULT '{}'")
	end

	if not cols.loadout then
		sql.Query("ALTER TABLE hs2_players ADD COLUMN loadout TEXT DEFAULT '{}'")
	end
end

function HS2.DefaultProfile()
	return {
		money = 0,
		malice = 0,
		playtime = 0,
		wins_survivor = 0,
		wins_killer = 0,
		kills = 0,
		deaths = 0,
		lms_survived = 0,
		rounds = 0,
		candy = 0, -- конфеты Хэллоуина (хранятся в loadout JSON)
		halloweenGiftClaimed = false,
		michaelCandyMigrated = false,
		chars = { survivor_default = 0, killer_default = 0 },
		owned = { survivor_default = true, killer_default = true },
		ownedSkins = {},
		equipped = { survivor = "survivor_default", killer = "killer_default" },
		skins = {},
		cosmetic = "",
		appearance = { models = {}, effects = {} },
		emotes = {},
		wheel = { "hello", "bowdeep" }
	}
end

local HS2_AppearanceKits = {
	"survivor_luck",
	"survivor_nightguard",
	"survivor_trapper",
	"survivor_angel",
}

function HS2.LoadProfile(sid, aliases)
	local p = HS2.DefaultProfile()
	local rows = sql.Query("SELECT * FROM hs2_players WHERE steamid = " .. sql.SQLStr(sid))
	local row = istable(rows) and rows[1] or nil
	local loadErr = rows == false and (sql.LastError() or "SQLite error") or ""
	local foundKey = sid

	if not row and loadErr == "" and istable(aliases) then
		for _, alias in ipairs(aliases) do
			rows = sql.Query("SELECT * FROM hs2_players WHERE steamid = " .. sql.SQLStr(alias))
			row = istable(rows) and rows[1] or nil
			loadErr = rows == false and (sql.LastError() or "SQLite error") or ""
			if rows == false then break end
			if row then foundKey = alias break end
		end
	end

	if row then
		p.HS2_DBKey = foundKey
		if foundKey ~= sid then
			local target = sql.QueryRow("SELECT steamid FROM hs2_players WHERE steamid = " .. sql.SQLStr(sid))
			if not target then
				local migrated=HS2.SQLAtomic("profile key migration",function()
					return HS2.SQLWrite("UPDATE hs2_players SET steamid = "..sql.SQLStr(sid).." WHERE steamid = "..sql.SQLStr(foundKey),"profile key migration")
				end)
				if migrated then p.HS2_DBKey=sid end
			end
		end
	end

	if not row and loadErr ~= "" then
		p.HS2_LoadFailed = true
		if isfunction(HS2.Print) then
			HS2.Print("Failed to load profile %s: %s", sid, loadErr)
		else
			ErrorNoHalt("[HS2] Failed to load profile " .. tostring(sid) .. ": " .. tostring(loadErr) .. "\n")
		end
	end

	if row then
		for _,column in ipairs({"chars","loadout"}) do
			local raw=row[column]
			if raw and raw~="" and raw~="NULL" and not istable(util.JSONToTable(raw)) then
				p.HS2_LoadFailed=true
				HS2.SQLError("profile "..sid,"invalid "..column.." JSON; original preserved")
				return p
			end
		end
		for key in pairs(p) do
			if key ~= "HS2_DBKey" and key ~= "chars" and key ~= "owned" and key ~= "ownedSkins" and key ~= "equipped" and key ~= "skins" and key ~= "cosmetic" and key ~= "appearance" and key ~= "emotes" and key ~= "wheel" and key ~= "halloweenGiftClaimed" and key ~= "michaelCandyMigrated" then
				p[key] = tonumber(row[key]) or 0
			end
		end

		local chars = util.JSONToTable(row.chars or "")

		if istable(chars) then
			for id, xp in pairs(chars) do
				p.chars[id] = tonumber(xp) or 0
			end
		end

		local charsMigrated = false
		for key, char in pairs(HS2_CHARACTERS or {}) do
			if isstring(char.id) and char.id ~= key and p.chars[char.id] ~= nil then
				p.chars[key] = (tonumber(p.chars[key]) or 0) + (tonumber(p.chars[char.id]) or 0)
				p.chars[char.id] = nil
				charsMigrated = true
			end
		end
		if charsMigrated then p.HS2_NeedsSave=true end

		local loadout = util.JSONToTable(row.loadout or "")
		if istable(loadout) then p.candy = math.max(0, math.floor(tonumber(loadout.candy) or 0)) end -- конфеты Хэллоуина
		if istable(loadout) then p.halloweenGiftClaimed = loadout.halloween_r20_gift == true end
		if istable(loadout) then p.michaelCandyMigrated = loadout.michael_candy_v1 == true end

		if istable(loadout) then
			if istable(loadout.appearance) then
				local appearance = loadout.appearance
				if istable(appearance.models) then
					for model, settings in pairs(appearance.models) do
						if isstring(model) and #model <= 260 and util.IsValidModel(model) and istable(settings) then
							local bodygroups = {}
							if istable(settings.bodygroups) then
								for group, value in pairs(settings.bodygroups) do
									local id, amount = tonumber(group), tonumber(value)
									if id and id >= 0 and id < 32 and amount and amount >= 0 and amount < 256 then
										bodygroups[math.floor(id)] = math.floor(amount)
									end
								end
							end
							p.appearance.models[model] = {
								skin = math.Clamp(math.floor(tonumber(settings.skin) or 0), 0, 255),
								bodygroups = bodygroups,
							}
						end
					end
				end
				if istable(appearance.effects) then
					for _, id in ipairs(HS2_AppearanceKits) do
						local settings = appearance.effects[id]
						if istable(settings) then
							p.appearance.effects[id] = {
								visible = settings.visible ~= false,
								scale = math.Clamp(tonumber(settings.scale) or 1, 0.5, 2),
								x = math.Clamp(tonumber(settings.x) or 0, -12, 12),
								y = math.Clamp(tonumber(settings.y) or 0, -12, 12),
								z = math.Clamp(tonumber(settings.z) or 0, -12, 12),
							}
						end
					end
				end
			end

			if istable(loadout.owned) then
				for id, v in pairs(loadout.owned) do
					p.owned[id] = v
				end
			end


			if istable(loadout.owned_skins) then
				for id, v in pairs(loadout.owned_skins) do
					p.ownedSkins[id] = v
				end
			end

			if istable(loadout.skins) then
				for charID, skinID in pairs(loadout.skins) do
					if HS2_SKINS[skinID] and HS2_SKINS[skinID].char == charID then
						p.skins[charID] = skinID
					end
				end
			end

			if isstring(loadout.cosmetic) then
				p.cosmetic = loadout.cosmetic
			end

			if istable(loadout.emotes) then
				for id, v in pairs(loadout.emotes) do
					if v and HS2_EMOTE_BY_ID[id] then p.emotes[id] = true end
				end
			end

			if istable(loadout.wheel) then
				p.wheel = {}
				for i = 1, HS2_EMOTE_SLOTS do
					local id = loadout.wheel[i] or loadout.wheel[tostring(i)]
					p.wheel[i] = (isstring(id) and HS2_EMOTE_BY_ID[id]) and id or ""
				end
			end

			if istable(loadout.equipped) then
				if HS2_CHARACTERS[loadout.equipped.survivor or ""] then
					p.equipped.survivor = loadout.equipped.survivor
				end

				if HS2_CHARACTERS[loadout.equipped.killer or ""] and not (HS2.IsCharBanned and HS2.IsCharBanned(loadout.equipped.killer)) then
					p.equipped.killer = loadout.equipped.killer
				end
			end
		end

		local michael = HS2_CHARACTERS and HS2_CHARACTERS.killer_michael_myers
		if row and michael and michael.candyCost and istable(loadout) and not p.michaelCandyMigrated then
			loadout.owned = istable(loadout.owned) and loadout.owned or {}
			loadout.owned.killer_michael_myers = nil
			p.owned.killer_michael_myers = nil
			if p.equipped.killer == "killer_michael_myers" then p.equipped.killer = HS2.CHAR_KILLER end
			if istable(loadout.equipped) and loadout.equipped.killer == "killer_michael_myers" then loadout.equipped.killer = HS2.CHAR_KILLER end
			loadout.michael_candy_v1 = true
			p.michaelCandyMigrated = true
			p.HS2_NeedsSave=true
		end
	end

	-- Бесплатные персонажи (price = 0, без конфет и ивента) принадлежат всем:
	-- в том числе новому профилю без строки в БД и профилю с битым loadout.
	-- Без этого конвар цены для них не создаётся, TryBuy отвечает shop_not_for_sale,
	-- и такого персонажа (например Michael Myers) нельзя ни купить, ни выбрать.
	for id, c in pairs(HS2_CHARACTERS or {}) do
		if (tonumber(c.price) or 0) <= 0 and not c.candyCost and not c.eventOnly then
			p.owned[id] = true
		end
	end

	return p
end

local function HS2_MergeProfile(dst, src)
	if not istable(dst) or not istable(src) then return end
	for _, key in ipairs({ "money", "malice", "playtime", "wins_survivor", "wins_killer", "kills", "deaths", "lms_survived", "rounds", "candy" }) do
		dst[key] = (tonumber(dst[key]) or 0) + (tonumber(src[key]) or 0)
	end
	for id, xp in pairs(istable(src.chars) and src.chars or {}) do
		if isstring(id) then dst.chars[id] = (tonumber(dst.chars[id]) or 0) + (tonumber(xp) or 0) end
	end
	for id, value in pairs(istable(src.owned) and src.owned or {}) do if value then dst.owned[id] = true end end
	for id, value in pairs(istable(src.ownedSkins) and src.ownedSkins or {}) do if value then dst.ownedSkins[id] = true end end
	for id, value in pairs(istable(src.skins) and src.skins or {}) do dst.skins[id] = value end
	for id, value in pairs(istable(src.emotes) and src.emotes or {}) do if value then dst.emotes[id] = true end end
	if isstring(src.cosmetic) and src.cosmetic ~= "" then dst.cosmetic = src.cosmetic end
	if istable(src.wheel) and next(src.wheel) and (src.wheel[1]~="hello" or src.wheel[2]~="bowdeep" or table.Count(src.wheel)~=2) then dst.wheel=table.Copy(src.wheel) end
	if istable(src.appearance) then
		dst.appearance = dst.appearance or { models = {}, effects = {} }
		for model, settings in pairs(istable(src.appearance.models) and src.appearance.models or {}) do
			dst.appearance.models[model] = settings
		end
		for id, settings in pairs(istable(src.appearance.effects) and src.appearance.effects or {}) do
			dst.appearance.effects[id] = settings
		end
	end
	if src.halloweenGiftClaimed then dst.halloweenGiftClaimed = true end
	if src.michaelCandyMigrated then dst.michaelCandyMigrated = true end
end

function HS2.GetProfile(ply)
	if not IsValid(ply) then return HS2.DefaultProfile() end

	local sid = HS2.ProfileKey(ply)
	if not sid then
		ply.HS2_ProfilePending = true
		ply.HS2_TempProfile = ply.HS2_TempProfile or HS2.DefaultProfile()
		return ply.HS2_TempProfile
	end
	if ply:IsBot() then
		local p = HS2.BotProfiles[sid]
		if not p then
			p = HS2.DefaultProfile()
			HS2.BotProfiles[sid] = p
		end
		for key, value in pairs(HS2.DefaultProfile()) do
			if p[key] == nil then p[key] = value end
		end
		return p
	end

	local p = HS2.Profiles[sid]
	if not p then
		if ply.HS2_TempProfile and (ply.HS2_LoadRetryAt or 0)>CurTime() then return ply.HS2_TempProfile end
		local loaded = HS2.LoadProfile(sid, HS2.ProfileAliases(ply))
		if loaded.HS2_LoadFailed then
			ply.HS2_ProfilePending=true; ply.HS2_LoadRetryAt=CurTime()+5
			ply.HS2_TempProfile=ply.HS2_TempProfile or HS2.DefaultProfile()
			ply.HS2_TempProfile.HS2_LoadFailed=true
			return ply.HS2_TempProfile
		end
		local pending=HS2.PendingLoads[sid]
		if pending then
			HS2_MergeProfile(loaded,pending.profile)
			loaded.HS2_NeedsSave=true
			HS2.PendingLoads[sid]=nil
		end
		if ply.HS2_TempProfile then
			HS2_MergeProfile(loaded, ply.HS2_TempProfile)
			loaded.HS2_NeedsSave = true
			ply.HS2_TempProfile = nil
		end
		p = loaded
		if not p.HS2_LoadFailed then HS2.Profiles[sid] = p end
	end
	ply.HS2_ProfilePending = nil
	if p.HS2_NeedsSave and HS2.SaveProfile(ply) then p.HS2_NeedsSave=nil end

	if not p.HS2_LoadFailed and not p.halloweenGiftClaimed and HS2_HalloweenOn and HS2_HalloweenOn() then
		local oldMoney, oldCandy = p.money, p.candy
		p.money = (tonumber(p.money) or 0) + 100
		p.candy = (tonumber(p.candy) or 0) + 50
		p.halloweenGiftClaimed = true
		if HS2.SaveProfile(ply) then
			ply:ChatPrint(HS2_TR(ply,
				"Спасибо, что дождались хэллоуинского обновления! Вам начислено 100 монет и 50 конфет.",
				"Thanks for waiting for the Halloween update! You received 100 coins and 50 candy.",
				"Obrigado por esperar pela atualização de Halloween! Você recebeu 100 moedas e 50 doces."))
		else
			p.money, p.candy, p.halloweenGiftClaimed = oldMoney, oldCandy, false
		end
	end

	return p
end

function HS2.SaveBotProfiles()
	return HS2_StoreRecord("bot_profiles", HS2.BotProfiles)
end

function HS2.WriteProfileByKey(sid,p)
	if not p or p.HS2_LoadFailed or not HS2_ValidSteamID64(sid) then return false end
	-- числа без NaN/inf: иначе запрос падает целиком и не сохраняется ничего (ни монеты, ни уровни)
	local function N(v)
		v = tonumber(v) or 0
		if v ~= v or v == math.huge or v == -math.huge then return 0 end
		return v
	end

	local chars = {}
	for id, xp in pairs(istable(p.chars) and p.chars or {}) do
		if isstring(id) then chars[id] = (isnumber(xp) or isstring(xp)) and N(xp) or xp end
	end

	local charsJSON=HS2.SQLJSON(chars,"profile chars "..sid)
	local loadoutJSON=HS2.SQLJSON({ owned = p.owned, owned_skins = p.ownedSkins, equipped = p.equipped, skins = p.skins, cosmetic = p.cosmetic, appearance = p.appearance, emotes = p.emotes, wheel = p.wheel, candy = N(p.candy), halloween_r20_gift = p.halloweenGiftClaimed == true, michael_candy_v1 = p.michaelCandyMigrated == true },"profile loadout "..sid)
	if not charsJSON or not loadoutJSON then return false end
	local dbKey=isstring(p.HS2_DBKey) and p.HS2_DBKey~="0" and p.HS2_DBKey or sid
	return HS2.SQLWrite("INSERT OR REPLACE INTO hs2_players (steamid, money, malice, playtime, wins_survivor, wins_killer, kills, deaths, lms_survived, rounds, chars, loadout) VALUES ("
		.. sql.SQLStr(dbKey) .. ", "
		.. N(p.money) .. ", " .. N(p.malice) .. ", " .. N(p.playtime) .. ", "
		.. N(p.wins_survivor) .. ", " .. N(p.wins_killer) .. ", " .. N(p.kills) .. ", " .. N(p.deaths) .. ", "
		.. N(p.lms_survived) .. ", " .. N(p.rounds) .. ", "
		.. sql.SQLStr(charsJSON) .. ", "
		.. sql.SQLStr(loadoutJSON) .. ")", "profile "..sid)

end
HS2.ProfileRetry=HS2.ProfileRetry or {}
function HS2.SaveProfileByKey(sid,p)
	local ok=HS2.SQLAtomic("profile "..sid,function() return HS2.WriteProfileByKey(sid,p) end)
	HS2.ProfileRetry[sid]=not ok and true or nil
	return ok
end
function HS2.SaveProfile(ply,deferBotWrite)
	if not IsValid(ply) then return false end
	local sid=HS2.ProfileKey(ply)
	if not sid then return false end
	local p=ply:IsBot() and HS2.BotProfiles[sid] or HS2.Profiles[sid]
	if not p or p.HS2_LoadFailed then return false end
	if ply:IsBot() then
		if deferBotWrite then return true end
		return HS2.SaveBotProfiles()
	end
	return HS2.SaveProfileByKey(sid,p)
end

concommand.Add("hs2_profile_status", function(ply, _, args)
	if IsValid(ply) and not ply:IsSuperAdmin() then return end
	local target = IsValid(ply) and ply or nil
	if args[1] then
		target = player.GetBySteamID64(args[1]) or player.GetByNick(args[1])
	end
	if not IsValid(target) then
		local rows = sql.Query("SELECT steamid, money, playtime, rounds FROM hs2_players") or {}
		local invalid = 0
		for _, row in ipairs(rows) do
			if not HS2_ValidSteamID64(row.steamid) then
				invalid = invalid + 1
				print(string.format("[HS2] Invalid profile key %s | money=%s | playtime=%s | rounds=%s",
					tostring(row.steamid), tostring(row.money), tostring(row.playtime), tostring(row.rounds)))
			end
		end
		print("[HS2] Invalid profile keys: " .. invalid .. " / " .. #rows)
		return
	end
	local sid = HS2.ProfileKey(target)
	local p = sid and HS2.GetProfile(target) or nil
	local dbKey = p and p.HS2_DBKey or sid
	local row = dbKey and sql.QueryRow("SELECT money, playtime, rounds, chars, loadout FROM hs2_players WHERE steamid = " .. sql.SQLStr(dbKey)) or nil
	print(string.format("[HS2] Profile %s | key=%s | db=%s | row=%s | money=%s | playtime=%s | rounds=%s | loadFailed=%s",
		target:Nick(), tostring(sid), tostring(dbKey), tostring(row ~= nil),
		tostring(row and row.money or "-"), tostring(row and row.playtime or "-"), tostring(row and row.rounds or "-"),
		tostring(p and p.HS2_LoadFailed or false)))
end)

concommand.Add("hs2_profile_migrate", function(ply, _, args)
	if IsValid(ply) and not ply:IsSuperAdmin() then return end
	local canonical, alias = args[1], args[2]
	if not HS2_ValidSteamID64(canonical) or not isstring(alias) or alias == "" then
		print("[HS2] Usage: hs2_profile_migrate <steamid64> <legacy-steamid>")
		return
	end
	if sql.QueryRow("SELECT steamid FROM hs2_players WHERE steamid = " .. sql.SQLStr(canonical)) then
		print("[HS2] Target profile already exists; nothing changed")
		return
	end
	local source = sql.QueryRow("SELECT steamid FROM hs2_players WHERE steamid = " .. sql.SQLStr(alias))
	if not source then
		print("[HS2] Source profile not found: " .. alias)
		return
	end
	local ok = sql.Query("UPDATE hs2_players SET steamid = " .. sql.SQLStr(canonical) .. " WHERE steamid = " .. sql.SQLStr(alias))
	if ok == false then
		print("[HS2] Migration failed: " .. tostring(sql.LastError()))
	else
		print("[HS2] Migrated profile " .. alias .. " -> " .. canonical)
	end
end)

function HS2.SyncAppearanceNW(ply)
	if not IsValid(ply) then return end
	local p = HS2.GetProfile(ply)
	p.appearance = p.appearance or { models = {}, effects = {} }
	p.appearance.effects = p.appearance.effects or {}

	for _, id in ipairs(HS2_AppearanceKits) do
		local settings = p.appearance.effects[id] or {}
		local prefix = "HS2_AFX_" .. id
		ply:SetNW2Bool(prefix .. "_visible", settings.visible ~= false)
		ply:SetNW2Float(prefix .. "_scale", math.Clamp(tonumber(settings.scale) or 1, 0.5, 2))
		ply:SetNW2Float(prefix .. "_x", math.Clamp(tonumber(settings.x) or 0, -12, 12))
		ply:SetNW2Float(prefix .. "_y", math.Clamp(tonumber(settings.y) or 0, -12, 12))
		ply:SetNW2Float(prefix .. "_z", math.Clamp(tonumber(settings.z) or 0, -12, 12))
	end
end

function HS2.ApplyModelAppearance(ply, model)
	if not IsValid(ply) then return end
	model = model or ply:GetModel()
	if not isstring(model) or model == "" then return end

	local p = HS2.GetProfile(ply)
	local settings = p.appearance and p.appearance.models and p.appearance.models[model] or {}
	local skinCount = math.max(ply:SkinCount() or 1, 1)
	ply:SetSkin(math.Clamp(math.floor(tonumber(settings.skin) or 0), 0, skinCount - 1))

	local selected = settings.bodygroups or {}
	for _, group in ipairs(ply:GetBodyGroups() or {}) do
		local amount = math.Clamp(math.floor(tonumber(selected[group.id]) or 0), 0, math.max((group.num or 1) - 1, 0))
		ply:SetBodygroup(group.id, amount)
	end
end

function HS2.FlushPlaytime(ply)
	if not IsValid(ply) then return end

	local key = HS2.ProfileKey(ply)
	local p = ply:IsBot() and HS2.BotProfiles[key] or HS2.Profiles[key]

	if not p then p=ply.HS2_TempProfile end
	if not p then return end

	local now = CurTime()
	local last = ply.HS2_LastFlush or now
	local add = math.floor(now - last)

	if add > 0 then
		p.playtime = p.playtime + add
	end

	-- Carry fractional seconds over to the next tick.
	if add>0 then ply.HS2_LastFlush=last+add
	elseif now<last or not ply.HS2_LastFlush then ply.HS2_LastFlush=now end
end

-- Compare temporary profiles without their load-error metadata.
local function HS2_HasPendingProfile(p)
	if not p then return false end
	local function equal(a,b)
		if type(a)~=type(b) then return false end
		if not istable(a) then return a==b end
		for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
		for k in pairs(b) do if a[k]==nil then return false end end
		return true
	end
	for k,v in pairs(HS2.DefaultProfile()) do
		if not equal(p[k],v) then return true end
	end
	return false
end

-- Save loaded cache entries even when the player entity is gone. An
-- uninitialized or already-saved-and-removed entity is not a failed SQL write.
function HS2.SaveAllProfiles(shuttingDown, issues)
	issues=issues or {}
	local online={}
	local botDirty=false
	for _,ply in ipairs(player.GetAll()) do
		if IsValid(ply) then
			local sid=HS2.ProfileKey(ply)
			if not shuttingDown and ply.HS2_ProfilePending then
				HS2.GetProfile(ply)
				if not ply.HS2_ProfilePending then HS2.SyncNW(ply); HS2.SyncAppearanceNW(ply) end
			end
			HS2.FlushPlaytime(ply)
			if sid then online[sid]=true end
			if ply:IsBot() then
				if sid and HS2.BotProfiles[sid] then botDirty=true end
			elseif HS2_HasPendingProfile(ply.HS2_TempProfile) then
				issues[#issues+1]="temporary profile "..tostring(sid or ply:Nick()).." awaiting identity/load"
			end
		end
	end
	for sid,pending in pairs(HS2.PendingLoads) do
		if not online[sid] then
			local loaded=HS2.LoadProfile(sid,pending.aliases)
			if not loaded.HS2_LoadFailed then
				HS2_MergeProfile(loaded,pending.profile)
				HS2.Profiles[sid]=loaded
				HS2.ProfileRetry[sid]=true
				HS2.PendingLoads[sid]=nil
			else issues[#issues+1]="pending profile "..sid.." could not load" end
		else issues[#issues+1]="pending profile "..sid.." awaiting merge" end
	end
	for sid,profile in pairs(HS2.Profiles) do
		if HS2.SaveProfileByKey(sid,profile) then
			if not online[sid] then HS2.Profiles[sid]=nil end
		else issues[#issues+1]="profile "..sid.." write failed" end
	end
	if botDirty or HS2.RecordRetry.bot_profiles or (shuttingDown and next(HS2.BotProfiles)) then
		if not HS2.SaveBotProfiles() then issues[#issues+1]="bot_profiles write failed" end
	end
	return #issues==0
end
function HS2.FlushStorage(shuttingDown)
	local issues={}
	HS2.SaveAllProfiles(shuttingDown,issues)
	if HS2.CvarsReady and HS2.FlushChangedCVs then
		-- Failed callback/fallback writes are retried below. Only report
		-- settings which remain unsaved after this retry.
		HS2.FlushChangedCVs()
	elseif HS2.CvarRestoreError then
		issues[#issues+1]="settings read failed during initialization"
	end
	for k,v in pairs(HS2.SettingRetry) do
		if not HS2_SetSetting(k,v) then issues[#issues+1]="setting "..k.." write failed" end
	end
	if HS2.RecordRetry.custom_defaults then
		if not HS2_StoreRecord("custom_defaults",HS2_CustomDefaults) then issues[#issues+1]="custom_defaults write failed" end
	end
	for k in pairs(HS2.RecordBlocked) do issues[#issues+1]="record "..k.." blocked: original not loaded" end
	HS2.SQLHealth.flushIssues=issues
	return #issues==0,issues
end
timer.Create("HS2_StatsTick",5,0,function() HS2.FlushStorage() end)
hook.Add("ShutDown","HS2_SaveProfilesOnShutdown",function()
	local ok,issues=HS2.FlushStorage(true)
	if not ok then
		-- Summary only; keep the original SQLite error and its context.
		MsgC(Color(255,90,90),"[HS2 SQL] Shutdown incomplete: "..table.concat(issues,"; ").."\n")
		if HS2.SQLHealth.last then print("[HS2 SQL] Last SQL error: "..HS2.SQLHealth.last) end
	end
end)
concommand.Add("hs2_sql_save",function(ply)
	if IsValid(ply) and not ply:IsSuperAdmin() then return end
	local ok,issues=HS2.FlushStorage()
	local msg="[HS2 SQL] "..(ok and "Save OK" or "Save incomplete: "..table.concat(issues,"; "))
	print(msg); if IsValid(ply) then ply:ChatPrint(msg) end
end)
concommand.Add("hs2_sql_status",function(ply)
	if IsValid(ply) and not ply:IsSuperAdmin() then return end
	local msg=string.format("[HS2 SQL] errors=%d pending profiles=%d settings=%d records=%d last=%s",HS2.SQLHealth.errors,
		table.Count(HS2.ProfileRetry)+table.Count(HS2.PendingLoads),table.Count(HS2.SettingRetry),table.Count(HS2.RecordRetry)+table.Count(HS2.RecordBlocked),tostring(HS2.SQLHealth.last or "-"))
	print(msg); if IsValid(ply) then ply:ChatPrint(msg) end
	local issues=HS2.SQLHealth.flushIssues or {}
	if #issues>0 then print("[HS2 SQL] Last flush: "..table.concat(issues,"; ")) end
end)

function HS2.GetLevel(xp)
	return math.floor(math.sqrt(math.max(0, xp) / 100)) + 1
end

function HS2.GetCharXP(p, charID)
	return p.chars[charID] or 0
end

function HS2.AddCharXP(p, charID, amount)
	p.chars[charID] = (p.chars[charID] or 0) + amount
end

function HS2.SyncNW(ply)
	if not IsValid(ply) then return end

	local p = HS2.GetProfile(ply)

	ply:SetNWInt("HS2_Money", p.money)
	ply:SetNWInt("HS2_Candy", math.floor(tonumber(p.candy) or 0))
	ply:SetNWInt("HS2_LevelSurv", HS2.GetLevel(HS2.GetCharXP(p, p.equipped.survivor)))
	ply:SetNWInt("HS2_LevelKill", HS2.GetLevel(HS2.GetCharXP(p, p.equipped.killer)))
end

-- конфеты (ивент-валюта): начисление/списание только сервером; клиент получает через SyncNW
function HS2.AddCandy(ply, amount)
	if not IsValid(ply) then return end
	amount = math.floor(tonumber(amount) or 0)
	if amount == 0 then return end
	local p = HS2.GetProfile(ply)
	p.candy = math.max(0, math.floor(tonumber(p.candy) or 0) + amount)
	HS2.SaveProfile(ply)
	HS2.SyncNW(ply)
	return p.candy
end

-- extra: строки, которые идут в том же всплывающем сообщении перед монетами/XP
function HS2.GiveRewards(ply, money, xp, charID, extra)
	if not IsValid(ply) then return end

	local p = HS2.GetProfile(ply)
	local oldLevel = 0

	if charID then
		oldLevel = HS2.GetLevel(HS2.GetCharXP(p, charID))
	end

	if money > 0 then
		p.money = p.money + money
	end

	if xp > 0 and charID then
		HS2.AddCharXP(p, charID, xp)
	end

	local msgs = extra or {}

	if money > 0 then
		table.insert(msgs, { text = HS2_T(ply, "reward_money", money), r = 255, g = 215, b = 0 })
	end

	if xp > 0 and charID then
		local label = HS2_CHARACTERS[charID] and HS2_CHARACTERS[charID].name or "Char"

		table.insert(msgs, { text = HS2_T(ply, "reward_xp", xp, label), r = 120, g = 200, b = 255 })

		local newLevel = HS2.GetLevel(HS2.GetCharXP(p, charID))

		if newLevel > oldLevel then
			table.insert(msgs, { text = HS2_T(ply, "reward_levelup", label, newLevel), r = 120, g = 255, b = 120 })
		end
	end

	if #msgs > 0 then
		net.Start("HS2_Reward")
		net.WriteTable(msgs)
		net.Send(ply)
	end

	HS2.SaveProfile(ply)
	HS2.SyncNW(ply)
end

--[[ BASE ]]

function HS2.GetState()
	return GetGlobalInt("HS2_State")
end

function HS2.SetState(state)
	local was = GetGlobalInt("HS2_State")
	SetGlobalInt("HS2_State", state)
	-- раунд закончился любым путём (победа, рестарт админом): наборы персонажей убирают свои вещи
	if was == HS2.State.ACTIVE and state ~= HS2.State.ACTIVE then hook.Run("HS2_RoundEnd") end
	-- старт раунда: подсказки ролям в первые секунды
	if was ~= HS2.State.ACTIVE and state == HS2.State.ACTIVE then
		hook.Run("HS2_RoundStart")
		timer.Simple(1.2, function()
			for _, ply in ipairs(player.GetAll()) do
				if IsValid(ply) and ply:Alive() then
					if ply:Team() == TEAM_HS_KILLER then
						HS2_Toast(ply, HS2_TR(ply, "Охоться на выживших. ЛКМ — атака.", "Hunt the survivors. LMB — attack.", "Cace os sobreviventes. M1 — ataque.", "Caza a los supervivientes. Clic izq. — ataque."), 1, 6)
					elseif ply:Team() == TEAM_HS_SURVIVOR then
						HS2_Toast(ply, HS2_TR(ply, "Прячься и беги. Не дай себя поймать.", "Hide and run. Don't get caught.", "Esconda-se e corra. Não seja pego.", "Escóndete y corre. Que no te atrapen."), 1, 6)
					end
				end
			end
		end)
	end
end

function HS2.IsLMSActive()
	return GetGlobalBool("HS2_LMS", false)
end

-- r22: надписи раунда — своим оформлением (HS2_Toast, клиент — конец cl_init.lua) и сразу. Раньше одна
-- и та же строка шла и в чат, и в центр экрана (дубль), а центр экрана движка держит только одну
-- строку: следующая затирала предыдущую, а под заставкой надписи были не видны и «доходили» позже.
-- kind: 0 — обычное, 1 — важное (раунд), 2 — предупреждение, 3 — хорошее. ply = nil — всем.
util.AddNetworkString("HS2_Toast")

function HS2_Toast(ply, text, kind, dur)
	if not isstring(text) or text == "" then return end
	if ply ~= nil and not (IsValid(ply) and ply:IsPlayer()) then return end
	net.Start("HS2_Toast")
	net.WriteString(text)
	net.WriteUInt(math.Clamp(math.floor(kind or 0), 0, 3), 2)
	net.WriteFloat(dur or 0)
	if ply == nil then net.Broadcast() else net.Send(ply) end
end

function HS2.NotifyAll(key, ...)
	for _, ply in ipairs(player.GetAll()) do
		local text = HS2_T(ply, key, ...)

		HS2_Toast(ply, text, 1)
	end

	print("[HS2] " .. string.format(HS2_LANG.en[key] or key, ...))
end

-- только надпись по центру экрана (без чата): ±время, ожидание добивания и т.п.
function HS2.NotifyCenter(key, ...)
	for _, ply in ipairs(player.GetAll()) do
		HS2_Toast(ply, HS2_T(ply, key, ...), 0)
	end
end

function HS2.NotifyAdmin(ply, key, ...)
	local text = HS2_T(ply, key, ...)

	if IsValid(ply) then
		ply:ChatPrint("[HS2] " .. text)
	else
		print("[HS2] " .. text)
	end
end

function HS2.FindPlayer(name)
	if not name or name == "" then return nil end

	local lower = string.lower(name)

	for _, ply in ipairs(player.GetAll()) do
		if string.lower(ply:Nick()) == lower then
			return ply
		end
	end

	for _, ply in ipairs(player.GetAll()) do
		if string.find(string.lower(ply:Nick()), lower, 1, true) then
			return ply
		end
	end

	return nil
end

function HS2_IsLivingParticipant(ply, teamID)
	if not IsValid(ply) or not ply:Alive() or ply:Team() ~= teamID then return false end
	if HS2_IsAFK and HS2_IsAFK(ply) then return false end
	if teamID == TEAM_HS_SURVIVOR and ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	return true
end

function HS2.GetAlivePlayersByTeam(teamID)
	local result = {}

	for _, ply in ipairs(player.GetAll()) do
		if HS2_IsLivingParticipant(ply, teamID) then
			table.insert(result, ply)
		end
	end

	return result
end

--[[ SPAWN POINTS + TASK POINTS STORAGE ]]

sql.Query("CREATE TABLE IF NOT EXISTS hs2_spawns (map TEXT, type TEXT, pos TEXT, ang TEXT)")
sql.Query("CREATE TABLE IF NOT EXISTS hs2_tasks (map TEXT, pos TEXT, type TEXT)")

do
	local cols = {}
	local info = sql.Query("PRAGMA table_info(hs2_tasks)")

	if info then
		for _, r in ipairs(info) do
			cols[r.name] = true
		end
	end

	if not cols.type then
		sql.Query("ALTER TABLE hs2_tasks ADD COLUMN type TEXT DEFAULT ''")
	end
end

HS2_TASK_TYPES = { code = true, calib = true, tune = true, wires = true, order = true, switches = true }
HS2.Spawns = { waiting = {}, survivor = {}, killer = {} }
HS2.Tasks = {}
HS2.ManualTasks = {}

local function HS2_ParseVec(s)
	local p = string.Explode(",", s or "")

	if #p ~= 3 then return nil end

	return Vector(tonumber(p[1]) or 0, tonumber(p[2]) or 0, tonumber(p[3]) or 0)
end

function HS2.LoadSpawns()
	local map = game.GetMap()

	local rows=HS2.SQLQuery("SELECT type, pos, ang FROM hs2_spawns WHERE map = "..sql.SQLStr(map),"load spawns")
	HS2.Spawns=HS2.Spawns or {waiting={},survivor={},killer={}}
	HS2.SpawnsLoaded=rows~=false
	if not HS2.SpawnsLoaded then return false end
	HS2.Spawns={waiting={},survivor={},killer={}}

	if istable(rows) then
		for _, r in ipairs(rows) do
			local pos = HS2_ParseVec(r.pos)
			local ang = HS2_ParseVec(r.ang) or Angle(0, 0, 0)

			if pos and HS2.Spawns[r.type] then
				table.insert(HS2.Spawns[r.type], { pos = pos, ang = ang })
			end
		end
	end

	print("[HS2] Spawns loaded for " .. map .. ": waiting=" .. #HS2.Spawns.waiting .. " survivor=" .. #HS2.Spawns.survivor .. " killer=" .. #HS2.Spawns.killer)
end

function HS2.LoadTasks()
	local rows=HS2.SQLQuery("SELECT pos, type FROM hs2_tasks WHERE map = "..sql.SQLStr(game.GetMap()),"load tasks")
	HS2.ManualTasks=HS2.ManualTasks or {}
	HS2.TasksLoaded=rows~=false
	if not HS2.TasksLoaded then HS2.ResetTasksToManual(); return false end
	HS2.ManualTasks={}

	if istable(rows) then
		for _, r in ipairs(rows) do
			local pos = HS2_ParseVec(r.pos)

			if pos then
				local ttype = r.type or ""

				if ttype == "simon" then ttype = "calib" end -- старое задание «Саймон» заменено на «Стрелки»
				if ttype == "math" then ttype = "tune" end -- r16: «Примеры» заменены на «Частоту»

				if ttype ~= "" and not HS2_TASK_TYPES[ttype] then
					ttype = ""
				end

				table.insert(HS2.ManualTasks, { pos = pos, done = false, progress = 0, type = ttype ~= "" and ttype or nil, fixed = ttype ~= "" })
			end
		end
	end

	HS2.ResetTasksToManual()

	print("[HS2] Tasks loaded for " .. game.GetMap() .. ": " .. #HS2.ManualTasks)
end

-- Manual points changed: refresh the shown list outside a round, rebuild the random pool.
local function HS2_ManualTasksChanged()
	if HS2.GetState() ~= HS2.State.ACTIVE then
		HS2.ResetTasksToManual()
	end

	HS2.InvalidateTaskPool()
end

include("hs2_tasks_random.lua")

HS2.LoadSpawns()
HS2.LoadTasks()

-- Replace a map's lists as one transaction. On any failure leave the
-- previous rows intact and undo the editor action in RAM.
local function HS2_SaveMapLists(spawns,tasks)
	return HS2.SQLAtomic("map editor",function()
		local map=sql.SQLStr(game.GetMap())
		if spawns then
			if not HS2.SQLWrite("DELETE FROM hs2_spawns WHERE map = "..map,"replace spawns") then return false end
			for t,list in pairs(HS2.Spawns) do
				for _,point in ipairs(list) do
					local pos,ang=point.pos,point.ang
					if not HS2.SQLWrite("INSERT INTO hs2_spawns (map,type,pos,ang) VALUES ("..map..", "..sql.SQLStr(t)..", "..sql.SQLStr(pos.x..","..pos.y..","..pos.z)..", "..sql.SQLStr(ang.p..","..ang.y..","..ang.r)..")","insert spawn") then return false end
				end
			end
		end
		if tasks then
			if not HS2.SQLWrite("DELETE FROM hs2_tasks WHERE map = "..map,"replace tasks") then return false end
			for _,t in ipairs(HS2.ManualTasks) do
				if not HS2.SQLWrite("INSERT INTO hs2_tasks (map,pos,type) VALUES ("..map..", "..sql.SQLStr(t.pos.x..","..t.pos.y..","..t.pos.z)..", "..sql.SQLStr(t.type or "")..")","insert task") then return false end
			end
		end
		return true
	end)
end
local function HS2_EditorReady(ply,spawns,tasks)
	if spawns and not HS2.SpawnsLoaded then HS2.LoadSpawns() end
	if tasks and not HS2.TasksLoaded then HS2.LoadTasks() end
	if (spawns and not HS2.SpawnsLoaded) or (tasks and not HS2.TasksLoaded) then HS2.SQLNotify(ply); return false end
	return true
end

function HS2.BroadcastSpawns(to)
	local data = {}

	for ttype, list in pairs(HS2.Spawns) do
		for _, s in ipairs(list) do
			table.insert(data, {
				type = ttype,
				pos = { s.pos.x, s.pos.y, s.pos.z },
				ang = { s.ang.p, s.ang.y, s.ang.r }
			})
		end
	end

	net.Start("HS2_SpawnsData")
	net.WriteTable(data)
	if IsValid(to) then net.Send(to) else net.Broadcast() end
end

function HS2.BroadcastTasks(to)
	local data = {}

	for _, t in ipairs(HS2.Tasks) do
		table.insert(data, { pos = { t.pos.x, t.pos.y, t.pos.z }, done = t.done, type = t.type or "code", difficulty = t.difficulty, targetTime = t.targetTime })
	end

	net.Start("HS2_TasksData")
	net.WriteTable(data)
	if IsValid(to) then net.Send(to) else net.Broadcast() end
end

function HS2_GetEditorPlacePos(ply)
	local start = ply:GetShootPos()

	local tr = util.TraceLine({
		start = start,
		endpos = start + ply:GetAimVector() * 600,
		filter = ply
	})

	if not tr.Hit then return ply:GetPos() end

	local n = tr.HitNormal

	if n.z < -0.7 then return ply:GetPos() end

	if n.z > 0.7 then
		return tr.HitPos + Vector(0, 0, 5)
	end

	return tr.HitPos + n * 24 + Vector(0, 0, 5)
end

function HS2.AddSpawn(ply, ttype)
	if not IsValid(ply) or not HS2_EditorReady(ply,true,false) then return end
	if not HS2.Spawns[ttype] then return end

	local pos = HS2_GetEditorPlacePos(ply)
	local ang = ply:GetAngles()

	table.insert(HS2.Spawns[ttype], { pos = pos, ang = ang })
	if not HS2_SaveMapLists(true,false) then table.remove(HS2.Spawns[ttype]); HS2.SQLNotify(ply); return end
	HS2.InvalidateTaskPool()
	HS2.BroadcastSpawns()
	HS2.NotifyAdmin(ply, "msg_spawn_added", ttype, #HS2.Spawns[ttype])
end

function HS2.AddTask(ply, ttype)
	if not IsValid(ply) or not HS2_EditorReady(ply,false,true) then return end

	if ttype and not HS2_TASK_TYPES[ttype] then
		ttype = nil
	end

	local pos = HS2_GetEditorPlacePos(ply)

	table.insert(HS2.ManualTasks, { pos = pos, done = false, progress = 0, type = ttype, fixed = ttype ~= nil })
	if not HS2_SaveMapLists(false,true) then table.remove(HS2.ManualTasks); HS2.SQLNotify(ply); return end
	HS2_ManualTasksChanged()
	HS2.BroadcastTasks()
	HS2.NotifyAdmin(ply, "msg_task_added", #HS2.ManualTasks)
end

function HS2.ClearSpawns(ply,ttype)
	local all=ttype=="all" or ttype=="" or not HS2.Spawns[ttype]
	if not HS2_EditorReady(ply,true,all) then return end
	if all then
		local oldSpawns,oldTasks=HS2.Spawns,HS2.ManualTasks
		HS2.Spawns={waiting={},survivor={},killer={}}
		HS2.ManualTasks={}
		if not HS2_SaveMapLists(true,true) then
			HS2.Spawns,HS2.ManualTasks=oldSpawns,oldTasks; HS2.SQLNotify(ply); return
		end
		HS2_ManualTasksChanged(); HS2.BroadcastTasks()
	else
		local old=HS2.Spawns[ttype]
		HS2.Spawns[ttype]={}
		if not HS2_SaveMapLists(true,false) then HS2.Spawns[ttype]=old; HS2.SQLNotify(ply); return end
	end
	HS2.InvalidateTaskPool()
	HS2.BroadcastSpawns()
	HS2.NotifyAdmin(ply,"msg_spawn_cleared",ttype)
end
function HS2.ClearTasks(ply)
	if not HS2_EditorReady(ply,false,true) then return end
	local old=HS2.ManualTasks
	HS2.ManualTasks={}
	if not HS2_SaveMapLists(false,true) then HS2.ManualTasks=old; HS2.SQLNotify(ply); return end
	HS2_ManualTasksChanged(); HS2.BroadcastTasks()
	HS2.NotifyAdmin(ply,"msg_task_cleared")
end

function HS2.RemoveNearestSpawn(ply, ttype)
	if not IsValid(ply) or not HS2_EditorReady(ply,true,false) then return end
	if not HS2.Spawns[ttype] then return end

	local list = HS2.Spawns[ttype]
	local bestIdx, bestDist = nil, 200

	for i, s in ipairs(list) do
		local d = ply:GetPos():Distance(s.pos)

		if d < bestDist then
			bestIdx, bestDist = i, d
		end
	end

	if bestIdx then
		local old=table.remove(list,bestIdx)
		if not HS2_SaveMapLists(true,false) then table.insert(list,bestIdx,old); HS2.SQLNotify(ply); return end
		HS2.InvalidateTaskPool()
		HS2.BroadcastSpawns()
		HS2.NotifyAdmin(ply, "msg_spawn_removed", ttype, #list)
	end
end

function HS2.RemoveNearestTask(ply)
	if not IsValid(ply) or not HS2_EditorReady(ply,false,true) then return end

	local bestIdx, bestDist = nil, 200

	for i, t in ipairs(HS2.ManualTasks) do
		local d = ply:GetPos():Distance(t.pos)

		if d < bestDist then
			bestIdx, bestDist = i, d
		end
	end

	if bestIdx then
		local old=table.remove(HS2.ManualTasks,bestIdx)
		if not HS2_SaveMapLists(false,true) then table.insert(HS2.ManualTasks,bestIdx,old); HS2.SQLNotify(ply); return end
		HS2_ManualTasksChanged()
		HS2.BroadcastTasks()
		HS2.NotifyAdmin(ply, "msg_task_removed", #HS2.ManualTasks)
	end
end

-- свободная точка из списка (случайная, не ближе 64 ед. к живым игрокам)
function HS2.PickSpawn(list, ply)
	if not list or #list == 0 then return nil end

	local candidates = table.Copy(list)

	for i = #candidates, 2, -1 do
		local j = math.random(i)
		candidates[i], candidates[j] = candidates[j], candidates[i]
	end

	local chosen = candidates[1]

	for _, s in ipairs(candidates) do
		local free = true

		for _, other in ipairs(player.GetAll()) do
			if IsValid(other) and other ~= ply and other:Alive() and other:GetPos():Distance(s.pos) < 64 then
				free = false
				break
			end
		end

		if free then
			chosen = s
			break
		end
	end

	return chosen
end

function HS2.TeleportToSpawn(ply, ttype)
	if not IsValid(ply) then return false end

	local chosen = HS2.PickSpawn(HS2.Spawns[ttype], ply)

	if not chosen then return false end

	ply:SetPos(chosen.pos + Vector(0, 0, 5))

	if chosen.ang then
		ply:SetEyeAngles(Angle(0, chosen.ang.y, 0))
	end

	return true
end

--[[ SPAWN EDITOR ]]

function HS2.ToggleEditor(ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end

	ply.HS2_Editor = not ply.HS2_Editor

	if ply.HS2_Editor then
		ply:SetMoveType(MOVETYPE_NOCLIP)
		ply:SetNoDraw(true)
	else
		ply:SetMoveType(MOVETYPE_WALK)
		ply:SetNoDraw(false)
	end

	net.Start("HS2_EditorState")
	net.WriteBool(ply.HS2_Editor)
	net.Send(ply)

	HS2.BroadcastSpawns()
	HS2.BroadcastTasks()
end

HS2.NetReceive("HS2_Editor", 1, 3, function(len, ply)
	HS2.ToggleEditor(ply)
end)

HS2.NetReceive("HS2_EditorPlace", 5, 8, function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end
	if not ply.HS2_Editor then return end

	local t = net.ReadString()

	if string.sub(t, 1, 5) == "task_" then
		HS2.AddTask(ply, string.sub(t, 6))
	elseif t == "task" then
		HS2.AddTask(ply, nil)
	elseif HS2.Spawns[t] then
		HS2.AddSpawn(ply, t)
	end
end)

HS2.NetReceive("HS2_EditorRemove", 5, 8, function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end
	if not ply.HS2_Editor then return end

	local t = net.ReadString()

	if t == "task" or string.sub(t, 1, 5) == "task_" then
		HS2.RemoveNearestTask(ply)
	elseif HS2.Spawns[t] then
		HS2.RemoveNearestSpawn(ply, t)
	end
end)

--[[ ROLES ]]

function HS2.SetSurvivor(ply, silent)
	if not IsValid(ply) then return end

	ply.MyersSpeedLocked = nil
	ply:SetNWFloat("HS2_RootUntil", 0)
	HS2.RestorePill(ply)
	if ply:GetObserverMode() ~= OBS_MODE_NONE then ply:UnSpectate() end
	if not ply:Alive() then ply:Spawn() end

	ply.HS2_Editor = false
	ply.HS2_Dead = false
	ply:SetMoveType(MOVETYPE_WALK)
	ply:SetNoDraw(false)
	ply:SetTeam(TEAM_HS_SURVIVOR)
	ply.HS2_LastTeam = TEAM_HS_SURVIVOR
	ply:StripWeapons()
	ply:SetHealth(100)

	ply.HS2_MaxStamina = GetConVar("hs2_stamina_survivor"):GetFloat()
	ply.HS2_Stamina = ply.HS2_MaxStamina
	ply.HS2_ExhaustedUntil = 0
	ply.HS2_StaminaAirborne = nil
	ply.HS2_StaminaAirborneSince = nil
	ply:SetNWFloat("HS2_ExhUntil", 0)

	ply:SetNWFloat("HS2_MaxStamina", ply.HS2_MaxStamina)
	ply:SetNWFloat("HS2_Stamina", ply.HS2_Stamina)

	local walkU = HS2_KmhToU(GetConVar("hs2_sv_walk_kmh"):GetFloat())
	local runU = HS2_KmhToU(GetConVar("hs2_sv_run_kmh"):GetFloat())

	ply:SetWalkSpeed(walkU)
	ply:SetRunSpeed(runU)
	ply:SetCrouchedWalkSpeed(1) -- скорость приседа задаёт hs2_movement.lua

	local p = HS2.GetProfile(ply)
	local char = HS2_CHARACTERS[p.equipped.survivor] or HS2_CHARACTERS[HS2.CHAR_SURVIVOR]

	if not char then
		ply:SetModel("models/player/phoenix.mdl")
		HS2.ApplyModelAppearance(ply, "models/player/phoenix.mdl")

		if not silent then
			HS2.TeleportToSpawn(ply, "survivor")
		end

		return
	end

	ply.HS2_CharID = char.id
	ply:SetNWString("HS2_CharID", char.id)
	if char.id == "survivor_default" then
		ply:SetWalkSpeed(HS2_KmhToU(14))
		ply:SetRunSpeed(HS2_KmhToU(37))
	end
	ply.HS2_ClimbSpeed = nil
	ply:SetNWFloat("HS2_ClimbSpeed", 0)
	ply:SetNWString("HS2_CharName", char.name)
	hook.Run("HS2_CharApplied", ply, char, silent) -- набор персонажа (hs2_charkit.lua)


	local model = HS2.GetCosmeticModel(ply) -- r19: своя модель игрока, класс её не меняет

	if model and util.IsValidModel(model) then
		ply:SetModel(model)
	else
		ply:SetModel("models/player/phoenix.mdl")
		model = "models/player/phoenix.mdl"
	end
	HS2.ApplyModelAppearance(ply, model)

	if not silent then
		HS2.TeleportToSpawn(ply, "survivor")
	end
end

function HS2.SetKiller(ply, silent)
	if not IsValid(ply) then return end

	ply:SetNWFloat("HS2_RootUntil", 0)
	if not silent and not ply:Alive() then
		ply:Spawn()
	end

	ply.HS2_Editor = false
	ply.HS2_Dead = false
	ply:SetMoveType(MOVETYPE_WALK)
	ply:SetNoDraw(false)
	ply:SetTeam(TEAM_HS_KILLER)
	ply.HS2_LastTeam = TEAM_HS_KILLER
	ply:StripWeapons()
	ply:SetHealth(100)

	ply.HS2_MaxStamina = GetConVar("hs2_stamina_killer"):GetFloat()
	ply.HS2_Stamina = ply.HS2_MaxStamina
	ply.HS2_ExhaustedUntil = 0
	ply.HS2_StaminaAirborne = nil
	ply.HS2_StaminaAirborneSince = nil
	ply:SetNWFloat("HS2_ExhUntil", 0)

	ply:SetNWFloat("HS2_MaxStamina", ply.HS2_MaxStamina)
	ply:SetNWFloat("HS2_Stamina", ply.HS2_Stamina)

	HS2.RestorePill(ply)
	if ply:GetObserverMode() ~= OBS_MODE_NONE then ply:UnSpectate() end

	local walkU = HS2_KmhToU(GetConVar("hs2_kl_walk_kmh"):GetFloat())
	local runU = HS2_KmhToU(GetConVar("hs2_killer_speed_kmh"):GetFloat())

	ply:SetWalkSpeed(walkU)
	ply:SetRunSpeed(runU)
	ply:SetCrouchedWalkSpeed(1) -- скорость приседа задаёт hs2_movement.lua

	local p = HS2.GetProfile(ply)
	local char = HS2_CHARACTERS[HS2.GetKillerCharID(p)]

	if not char then
		ply:SetModel("models/player/phoenix.mdl")
		HS2.ApplyModelAppearance(ply, "models/player/phoenix.mdl")

		if not silent then
			HS2.TeleportToSpawn(ply, "killer")
		end

		return
	end

	ply.HS2_CharID = char.id
	ply:SetNWString("HS2_CharID", char.id)
	ply:SetNWString("HS2_CharName", char.name)
	hook.Run("HS2_CharApplied", ply, char, silent) -- набор персонажа (hs2_charkit.lua)

	-- r43: Майерс — не пилл, обычные «киллерские» конвары его не описывают.
	-- Раньше этот блок стоял в HS2.SetSurvivor (для киллера не вызывается вообще),
	-- поэтому его темп ни разу не применялся.
	ply.MyersSpeedLocked = nil
	if char.noPill then
		local isMyers = char.id == "Michael_Myers"
		ply:SetWalkSpeed(isMyers and HS2_KmhToU(10) or 210)
		ply:SetRunSpeed(isMyers and HS2_KmhToU(34) or 420)
		ply:SetJumpPower(isMyers and 320 or 220)
		ply.MyersSpeedLocked = true
	end

	local pillType = HS2.GetKillerPillType(ply)

	ply.HS2_ClimbSpeed = HS2_CharClimbSpeed(char) -- флаг climb в characters.lua
	ply:SetNWFloat("HS2_ClimbSpeed", ply.HS2_ClimbSpeed or 0)

	if pillType then
		--[[ r21: костюм выдаём С ПОВТОРАМИ. Раньше была одна попытка через 0.2 с: если пак ещё
		     не зарегистрировал тип пилла (первый раунд после входа) или состояние раунда было
		     не ACTIVE, костюм не появлялся вовсе — модель и способности «доезжали» только
		     со следующего раунда (диагностика: pill=no, model=models/cl_playermodel). ]]
		local pillWatch = "HS2_PillWatch_" .. ply:EntIndex()
		timer.Remove(pillWatch)

		local tries = 0
		local function TryPill()
			tries = tries + 1

			if not IsValid(ply) or not ply:Alive() or ply:Team() ~= TEAM_HS_KILLER
				or HS2.GetState() ~= HS2.State.ACTIVE or tries > 24 then
				timer.Remove(pillWatch)
				return
			end

			local cur = HS2.GetPillEnt(ply)
			if IsValid(cur) and (ply.HS2_PillName or "") == pillType then
				timer.Remove(pillWatch)
				return
			end

			HS2.RestorePill(ply)
			if HS2.ApplyPill(ply, pillType) then
				timer.Remove(pillWatch)
			end
		end

		timer.Create(pillWatch, 0.5, 0, TryPill)
		TryPill()

		if not silent then
			HS2.TeleportToSpawn(ply, "killer")
		end

		return
	end

	local model = HS2.GetCosmeticModel(ply)

	-- SWEP-киллер (Майерс): родная модель + нож, остальное оружие убираем
	if char.noPill then
		if char.model and util.IsValidModel(char.model) then model = char.model end
		timer.Simple(0.2, function()
			if IsValid(ply) and ply:Alive() and ply:Team() == TEAM_HS_KILLER then
				ply:StripWeapons()
				ply:Give("weapon_halloween_knife")
				ply:SelectWeapon("weapon_halloween_knife")

				-- хитбокс крупнее, как у пилл-паков, иначе нож промахивается по краям модели
				ply:SetCollisionBounds(Vector(-19, -19, 0), Vector(19, 19, 78))
			end
		end)
	end

	if not util.IsValidModel(model) then
		model = char.model
	end

	if model and util.IsValidModel(model) then
		ply:SetModel(model)
	else
		ply:SetModel("models/player/phoenix.mdl")
		model = "models/player/phoenix.mdl"
	end
	HS2.ApplyModelAppearance(ply, model)

	if not silent then
		HS2.TeleportToSpawn(ply, "killer")
	end
end

-- Майерс: нож и модель доступны ТОЛЬКО киллеру Майерсу, остальным доступ закрыт
local HS2_MYERS_MODEL = "models/player/halloween_shape/shape_ghost.mdl"
hook.Add("PlayerCanPickupWeapon", "HS2_MyersKnifeRestrict", function(ply, wep)
	if IsValid(wep) and wep:GetClass() == "weapon_halloween_knife" and ply.HS2_CharID ~= "Michael_Myers" then return false end
end)
hook.Add("WeaponEquip", "HS2_MyersKnifeRestrict", function(wep, ply)
	if wep:GetClass() == "weapon_halloween_knife" and ply.HS2_CharID ~= "Michael_Myers" then
		timer.Simple(0, function() if IsValid(wep) then wep:Remove() end end)
	end
end)
hook.Add("PlayerSetModel", "HS2_MyersModelRestrict", function(ply)
	if ply:GetModel() == HS2_MYERS_MODEL and ply.HS2_CharID ~= "Michael_Myers" then
		timer.Simple(0, function() if IsValid(ply) then ply:SetModel("models/player/phoenix.mdl") end end)
	end
end)

-- Наблюдатели раунда: живые участники (выжившие/киллеры), за кем можно следить
function HS2.GetSpecTargets()
	local t = {}

	for _, p in ipairs(player.GetAll()) do
		local pt = p:Team()

		if p:Alive() and p:GetObserverMode() == OBS_MODE_NONE and (pt == TEAM_HS_SURVIVOR or pt == TEAM_HS_KILLER) then
			table.insert(t, p)
		end
	end

	return t
end

-- навести камеру наблюдателя: dir = 1/-1 листает цели, nil = случайная цель
function HS2.SpectateTarget(ply, dir)
	local targets = HS2.GetSpecTargets()

	if #targets == 0 then
		ply:Spectate(OBS_MODE_ROAMING)
		return
	end

	local idx = math.random(1, #targets)

	if dir then
		local cur = ply:GetObserverTarget()

		idx = 0

		for i, t in ipairs(targets) do
			if t == cur then
				idx = i
				break
			end
		end

		idx = idx + dir

		if idx > #targets then idx = 1 end
		if idx < 1 then idx = #targets end
	end

	ply:Spectate(OBS_MODE_CHASE)
	ply:SpectateEntity(targets[idx])
end

-- Настоящий наблюдатель до конца раунда (опоздавшие и мёртвые, которых кто-то заспавнил):
-- команда TEAM_SPECTATOR + мёртв + Spectate. Такого игрока не считают выжившим
-- (победа/LMS берут только живых TEAM_HS_SURVIVOR), его нельзя убить или ранить
-- (пиллы, урон, Kill), голос/FX/HUD видят его как наблюдателя.
-- Смерть тихая (KillSilent): PlayerDeath/DoPlayerDeath не вызываются, проверку победы он не дёргает.
function HS2.MakeSpectator(ply)
	HS2.RestorePill(ply)

	ply:SetTeam(TEAM_SPECTATOR)
	ply.HS2_LastTeam = TEAM_SPECTATOR
	ply:StripWeapons()

	ply.HS2_Stamina = 0
	ply.HS2_MaxStamina = 0
	ply:SetNWFloat("HS2_Stamina", 0)
	ply:SetNWFloat("HS2_MaxStamina", 0)

	ply:Spectate(OBS_MODE_ROAMING)

	-- убивать внутри PlayerSpawn нельзя: движок ещё доспавнивает игрока, поэтому на следующем тике
	timer.Simple(0, function()
		if not IsValid(ply) or HS2.GetState() ~= HS2.State.ACTIVE or ply:Team() ~= TEAM_SPECTATOR then return end

		if ply:Alive() then
			ply.HS2_InternalKill = true
			ply:KillSilent()
			ply.HS2_InternalKill = nil
		end

		HS2.SpectateTarget(ply)
	end)
end

function GM:PlayerSpawn(ply)
	ply:UnSpectate()
	ply:SetMoveType(MOVETYPE_WALK)
	ply:SetNoDraw(false)
	local model = HS2_GetCosmeticModelSafe(ply)
	ply:SetModel(model)
	HS2.ApplyModelAppearance(ply, model)
	ply:SetHealth(100)
	ply:SetMaxHealth(100)
	ply:SetWalkSpeed(200)
	ply:SetRunSpeed(400)
	ply:StripWeapons()

	local st = HS2.GetState()

	-- в активном раунде мёртвые и опоздавшие НЕ оживают: только наблюдатель до следующего раунда
	if st == HS2.State.ACTIVE and (ply.HS2_Dead or ply.HS2_LateJoin) then
		HS2.MakeSpectator(ply)
		return
	end

	local prev = ply.HS2_LastTeam

	if st == HS2.State.ACTIVE and (prev == TEAM_HS_SURVIVOR or prev == TEAM_HS_KILLER) then
		ply:SetTeam(prev)

		if prev == TEAM_HS_KILLER then
			HS2.SetKiller(ply, true)
		else
			HS2.SetSurvivor(ply, true)
		end

		return
	end

	ply.HS2_Dead = false
	ply.HS2_LastTeam = TEAM_HS_WAITING
	ply:SetTeam(TEAM_HS_WAITING)
end

-- точки лобби (waiting) заменяют спавны карты: обычный спавн идёт на свободную точку лобби
function GM:PlayerSelectSpawn(ply, transition)
	local st = HS2.GetState()
	local prev = ply.HS2_LastTeam
	local inRound = st == HS2.State.ACTIVE and (prev == TEAM_HS_SURVIVOR or prev == TEAM_HS_KILLER) and not ply.HS2_Dead
	local chosen = not inRound and HS2.PickSpawn(HS2.Spawns.waiting, ply)

	if chosen then
		if not IsValid(HS2.LobbySpawnEnt) then
			HS2.LobbySpawnEnt = ents.Create("info_target")
			HS2.LobbySpawnEnt:Spawn()
		end

		HS2.LobbySpawnEnt:SetPos(chosen.pos + Vector(0, 0, 5))
		HS2.LobbySpawnEnt:SetAngles(Angle(0, chosen.ang and chosen.ang.y or 0, 0))

		return HS2.LobbySpawnEnt
	end

	return self.BaseClass.PlayerSelectSpawn(self, ply, transition)
end

function GM:PlayerLoadout(ply)
	return true
end

-- F1–F4 (gm_showhelp / gm_showteam / gm_showspare*) ничего не открывают: всё меню — на O
function GM:ShowHelp(ply) end
function GM:ShowTeam(ply) end
function GM:ShowSpare1(ply) end
function GM:ShowSpare2(ply) end

-- Double Trouble: авто (по числу игроков), админ override (1) или forced (2 киллера, от 3 игроков)
function HS2.IsDoubleTrouble()
	if HS2.GetState() == HS2.State.ACTIVE and HS2.RoundDoubleTrouble ~= nil then
		return HS2.RoundDoubleTrouble
	end
	local allPlayers = HS2_ActivePlayers and HS2_ActivePlayers() or player.GetAll()
	local n = #allPlayers

	return HS2.DoubleTroubleOverride
		or (GetConVar("hs2_double_trouble_enabled"):GetBool() and n >= GetConVar("hs2_double_trouble_min_players"):GetInt())
		or (GetConVar("hs2_double_trouble_force"):GetBool() and n >= 3)
end

--[[ r44: диагностика раунда на сервере — видно, кому какие роли и персонажи выданы
     и в каком состоянии стартовал раунд (для сравнения первого и второго). ]]
HS2.DiagRound = (HS2.DiagRound or 0)

concommand.Add("hs2_diag", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end
	local say = IsValid(ply) and function(s) ply:PrintMessage(HUD_PRINTTALK, s) end or print
	say(string.format("[HS2 diag] state=%d round=%d dt=%s killers=%s",
		HS2.GetState(), HS2.DiagRound or 0,
		tostring(HS2.IsDoubleTrouble and HS2.IsDoubleTrouble()),
		tostring(HS2.RoundKillerCount or "?")))
	for _, p in ipairs(player.GetAll()) do
		say(string.format("  %s: team=%s char=%s pill=%s model=%s",
			p:Nick(), tostring(team.GetName(p:Team())),
			p:GetNWString("HS2_CharID", "?"),
			tostring(IsValid(HS2.GetPillEnt and HS2.GetPillEnt(p))),
			tostring(p:GetModel())))
	end
end)

--[[ r44: СТОРОЖ МОДЕЛИ. В первом раунде внешний вид игрока иногда не доезжает:
     клиент получает модель раньше, чем догрузил материалы, и остаётся в старой.
     Первые секунды раунда сверяем модель выжившего с нужной и чиним расхождение. ]]
local function HS2_ModelWatchTick()
	if HS2.GetState() ~= HS2.State.ACTIVE then return end
	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply:Alive() and ply:Team() == TEAM_HS_SURVIVOR then
			local want = HS2.GetCosmeticModel(ply)
			if want and util.IsValidModel(want) and ply:GetModel() ~= want then
				ply:SetModel(want)
				if HS2.ApplyModelAppearance then HS2.ApplyModelAppearance(ply, want) end
			end
		end
	end
end

-- 12 проверок по секунде от старта каждого раунда (первый раунд — самый проблемный)
hook.Add("HS2_RoundStart", "HS2_ModelWatch", function()
	timer.Create("HS2_ModelWatch", 1, 12, HS2_ModelWatchTick)
	HS2_ModelWatchTick()
end)

--[[ ROUND FLOW ]]

-- Keep WAITING as the lobby state: shops, AFK, appearance and bots do not
-- need a new round state. The countdown is a separate replicated deadline.
function HS2.ResetIntermission()
	HS2.AutoStartAt=0
	HS2.IntermissionConfig=nil
	SetGlobalFloat("HS2_AutoStartAt",0)
	SetGlobalInt("HS2_IntermissionCount",0)
	SetGlobalInt("HS2_IntermissionNeed",0)
	SetGlobalBool("HS2_IntermissionReady",false)
end

function HS2.IntermissionTick()
	-- Wait for successful SQL restore before using archived ConVars.
	if not HS2.CvarsReady or HS2.GetState()~=HS2.State.WAITING
		or not GetConVar("hs2_intermission_enabled"):GetBool() then
		if HS2.IntermissionConfig or (HS2.AutoStartAt or 0)>0 or GetGlobalBool("HS2_IntermissionReady",false) then HS2.ResetIntermission() end
		return
	end
	local list=HS2_ActivePlayers and HS2_ActivePlayers() or player.GetAll()
	local count,total=0,0
	local bots=GetConVar("hs2_intermission_count_bots"):GetBool()
	for _,ply in ipairs(list) do
		if IsValid(ply) and not (HS2_IsAFK and HS2_IsAFK(ply)) then
			total=total+1
			if bots or not ply:IsBot() then count=count+1 end
		end
	end
	local need=math.Clamp(GetConVar("hs2_intermission_min_players"):GetInt(),2,128)
	local duration=math.Clamp(GetConVar("hs2_intermission_time"):GetInt(),0,600)
	-- A forced two-killer round must leave at least one survivor.
	if HS2.IsDoubleTrouble() then need=math.max(need,3) end
	local config=duration..":"..need..":"..tostring(bots)
	if HS2.IntermissionConfig~=config then
		HS2.ResetIntermission()
		HS2.IntermissionConfig=config
	end
	SetGlobalInt("HS2_IntermissionCount",count)
	SetGlobalInt("HS2_IntermissionNeed",need)
	SetGlobalBool("HS2_IntermissionReady",true)
	if count<need or total<2 then
		HS2.AutoStartAt=0
		SetGlobalFloat("HS2_AutoStartAt",0)
		return
	end
	local now=CurTime()
	if (HS2.AutoStartAt or 0)<=0 then
		HS2.AutoStartAt=now+duration
		SetGlobalFloat("HS2_AutoStartAt",HS2.AutoStartAt)
	end
	if now<HS2.AutoStartAt then return end
	-- Re-evaluated eligible players above on this same tick. The normal
	-- StartRound function selects roles and runs the existing introduction.
	HS2.ResetIntermission()
	if not HS2.StartRound() then
		-- Avoid a tight retry loop if another round-start rule rejects it.
		HS2.IntermissionRetryAt=now+2
	end
end

timer.Create("HS2_Intermission",0.25,0,function()
	if CurTime()<(HS2.IntermissionRetryAt or 0) then return end
	HS2.IntermissionTick()
end)

function HS2.StartRound(forcedKiller)
	if HS2.GetState() == HS2.State.ACTIVE then
		HS2.StopRound()
	end
	-- трупы прошлого раунда (Withered Bon и т.п.) убираем; r24 — все тела, кроме поставленных картой
	timer.Remove("HS2_CorpseCleanup")
	if HS2_ClearCorpses and GetConVar("hs2_corpse_cleanup") and GetConVar("hs2_corpse_cleanup"):GetBool() then
		HS2_ClearCorpses()
	else
		for _, e in ipairs(ents.FindByClass("prop_ragdoll")) do
			if e.HS2_RoundBody then e:Remove() end
		end
	end

	-- AFK-игроки (hs2_afk.lua) в раунд не попадают: ни киллером, ни выжившим
	local allPlayers = HS2_ActivePlayers and HS2_ActivePlayers() or player.GetAll()

	if #allPlayers < 2 then
		HS2.NotifyAll("msg_need_players")
		return false
	end

	for _, ply in ipairs(allPlayers) do
		HS2.RestorePill(ply)
		ply.HS2_Dead = false
		ply.HS2_LateJoin = nil
		if ply:GetObserverMode() ~= OBS_MODE_NONE then ply:UnSpectate() end

		if not ply:Alive() then
			ply:Spawn()
		end
	end

	if not (IsValid(forcedKiller) and forcedKiller:IsPlayer()) then
		forcedKiller = HS2.ForcedKiller
	end

	HS2.ForcedKiller = nil

	local killers = {}

	if IsValid(forcedKiller) and forcedKiller:IsPlayer() and not (HS2_IsAFK and HS2_IsAFK(forcedKiller)) then
		table.insert(killers, forcedKiller)
	end

	local doubleTrouble = HS2.IsDoubleTrouble()
	HS2.RoundDoubleTrouble = doubleTrouble
	local killerCount = doubleTrouble and 2 or 1

	-- r49: назначенный админом второй киллер идёт в раунд первым делом
	local forced2 = HS2.ForcedSecondKiller
	HS2.ForcedSecondKiller = nil
	if killerCount > 1 and IsValid(forced2) and forced2:IsPlayer() and not (HS2_IsAFK and HS2_IsAFK(forced2))
		and not table.HasValue(killers, forced2) then
		table.insert(killers, forced2)
	end

	local pool = table.Copy(allPlayers)
	for i = #pool, 1, -1 do
		if table.HasValue(killers, pool[i]) then table.remove(pool, i) end
	end

	while #killers < killerCount and #pool > 0 do
		local maxMalice = -math.huge
		for _, ply in ipairs(pool) do
			maxMalice = math.max(maxMalice, HS2.GetProfile(ply).malice)
		end

		local tied = {}
		for _, ply in ipairs(pool) do
			if HS2.GetProfile(ply).malice == maxMalice then tied[#tied + 1] = ply end
		end

		local chosen = tied[math.random(#tied)]
		table.insert(killers, chosen)
		table.RemoveByValue(pool, chosen)
	end

	local names = {}

	for _, k in ipairs(killers) do
		table.insert(names, k:Nick())
	end

	HS2.ResetIntermission()
	HS2.SetState(HS2.State.ACTIVE)
	SetGlobalBool("HS2_LMS", false)
	SetGlobalString("HS2_LMS_Player", "")
	SetGlobalString("HS2_LMS_Killer", "")
	SetGlobalString("HS2_LMS_Track", "")
	SetGlobalFloat("HS2_LMS_EndTime", 0)
	SetGlobalFloat("HS2_EndTime", CurTime() + GetConVar("hs2_round_time"):GetFloat())

	HS2.RoundStartTime = CurTime()
	HS2.KillGraceUntil = 0
	HS2.LMS_Survivor = nil
	HS2.AutoStartAt = 0
	HS2.LMS_DurationReceived = false

	local typePool = { "code", "calib", "tune", "wires" }
	if GetConVar("hs2_task_type_order"):GetBool() then typePool[#typePool + 1] = "order" end
	if GetConVar("hs2_task_type_switches"):GetBool() then typePool[#typePool + 1] = "switches" end

	for i = #typePool, 2, -1 do
		local j = math.random(i)
		typePool[i], typePool[j] = typePool[j], typePool[i]
	end

	local ri = 0

	HS2.BuildRoundTasks(math.max(0, #allPlayers - #killers))

	for _, t in ipairs(HS2.Tasks) do
		t.done = false
		t.progress = 0
		t.game, t.resume = nil, nil

		if not t.fixed then
			ri = ri + 1

			if ri <= #typePool then
				t.type = typePool[ri]
			else
				t.type = typePool[math.random(1, #typePool)]
			end
		end

		local roll = math.random()
		t.difficulty = roll <= 0.4 and "easy" or (roll <= 0.8 and "medium" or "hard")
		t.targetTime = t.difficulty == "easy" and 15 or (t.difficulty == "medium" and 25 or 40)
	end

	HS2.BroadcastTasks()

	for _, ply in ipairs(allPlayers) do
		ply.HS2_LateJoin = nil
		ply.HS2_TaskCompletions = 0

		if table.HasValue(killers, ply) then
			HS2.SetKiller(ply)
		else
			HS2.SetSurvivor(ply)
		end
	end

	local introTime = math.Clamp(HS2_CVNum("hs2_round_intro_time", 4.5), 0, 15)

	HS2.RoundLockUntil = CurTime() + introTime
	SetGlobalFloat("HS2_LockUntil", HS2.RoundLockUntil)

	net.Start("HS2_RoundIntro")
	net.WriteTable(names)
	net.WriteFloat(introTime)
	-- персонажи киллеров -> заставка под каждого (hs2_intro.lua)
	net.WriteUInt(math.min(#killers, 15), 4)
	for i = 1, math.min(#killers, 15) do
		net.WriteEntity(killers[i])
		net.WriteString(killers[i].HS2_CharID or "")
	end
	net.Broadcast()

	-- для итога раунда: сколько выживших и киллеров было на старте (частичная победа, «двойная угроза»)
	HS2.RoundSurvStart = #HS2.GetAlivePlayersByTeam(TEAM_HS_SURVIVOR)
	HS2.RoundKillerCount = #killers

	return true
end

function HS2.StopLMS()
	if not HS2.IsLMSActive() then return end

	SetGlobalBool("HS2_LMS", false)
	SetGlobalString("HS2_LMS_Player", "")
	SetGlobalString("HS2_LMS_Killer", "")
	SetGlobalString("HS2_LMS_Track", "")

	net.Start("HS2_LMS_Aura")
	net.WriteUInt(0, 8)
	net.Broadcast()

	net.Start("HS2_LMS_End")
	net.Broadcast()
end

function HS2.StopRound(key, ...)
	HS2.ResetIntermission()
	if HS2.GetState() == HS2.State.WAITING then return end

	HS2.StopLMS()

	HS2.SetState(HS2.State.WAITING)
	HS2.RoundDoubleTrouble = nil
	SetGlobalFloat("HS2_EndTime", 0)
	HS2.RoundLockUntil = 0
	SetGlobalFloat("HS2_LockUntil", 0)

	HS2.ResetTasksToManual()

	for _, t in ipairs(HS2.Tasks) do
		t.done = false
		t.progress = 0
		t.game, t.resume = nil, nil
	end

	HS2.BroadcastTasks()

	net.Start("HS2_Chase")
	net.WriteUInt(0, 3)
	net.WriteString("")
	net.Broadcast()

	for _, ply in ipairs(player.GetAll()) do
		ply.HS2_LastTeam = TEAM_HS_WAITING
		ply.HS2_LateJoin = nil
		ply.HS2_Dead = false
		ply.HS2_KillCredit = nil
		ply:SetNWFloat("HS2_RootUntil", 0)

		ply:UnSpectate()
		HS2.ApplyLobbyAppearance(ply)
		ply:SetTeam(TEAM_HS_WAITING)

		if not ply:Alive() then
			ply:Spawn()
		end

		ply:SetMaxHealth(100)
		ply:SetHealth(100)
		ply.HS2_Stamina = 0
		ply.HS2_MaxStamina = 0

		ply:SetNWFloat("HS2_Stamina", 0)
		ply:SetNWFloat("HS2_MaxStamina", 0)

		ply:SetWalkSpeed(200)
		ply:SetRunSpeed(400)
	end

	if key then
		HS2.NotifyAll(key, ...)
	end
end

-- итог раунда (как в Forsaken): победа = hs2_reward_win_money (+50 XP), частичная = обеим сторонам
-- hs2_reward_partial_money (+25 XP), поражение = утешительные hs2_reward_lose_money. Базовые 10 XP — всем
-- участникам. Бонус LMS — тем же одним сообщением (раньше приходило двумя).
function HS2.ApplyRoundRewards(winnerTeam, lmsWas, outcome)
	local winMoney = math.max(0, GetConVar("hs2_reward_win_money"):GetInt())
	local partMoney = math.max(0, GetConVar("hs2_reward_partial_money"):GetInt())
	local loseMoney = math.max(0, GetConVar("hs2_reward_lose_money"):GetInt())
	local botDirty = false

	for _, ply in ipairs(player.GetAll()) do
		local teamID = ply:Team()

		if teamID == TEAM_HS_SURVIVOR or teamID == TEAM_HS_KILLER then
			local p = HS2.GetProfile(ply)
			local isK = teamID == TEAM_HS_KILLER
			local charID = isK and HS2.GetKillerCharID(p) or (p.equipped.survivor or HS2.CHAR_SURVIVOR)
			local extra = {}

			p.rounds = p.rounds + 1
			p.malice = isK and 0 or (p.malice + 1)

			local money, xp = 0, 10

			if outcome == "partial" then
				money, xp = partMoney, xp + 25
				extra[1] = { text = HS2_T(ply, "reward_partial"), r = 242, g = 208, b = 102 }
			elseif teamID == winnerTeam then
				money, xp = winMoney, xp + 50
				if isK then p.wins_killer = p.wins_killer + 1 else p.wins_survivor = p.wins_survivor + 1 end
			else
				money = loseMoney
				extra[1] = { text = HS2_T(ply, "reward_consolation"), r = 238, g = 184, b = 194 }
			end

			-- победа в LMS: выживший, переживший LMS, или киллеры, поймавшие последнего (суммы — конвары)
			local lmsWin = lmsWas and teamID == winnerTeam and outcome ~= "partial"
				and (isK or HS2.LMS_Survivor == ply)

			if lmsWin then
				local lmsMoney = math.max(0, math.floor(HS2_CVNum("hs2_lms_win_money", tonumber(HS2_DEFAULTS_GEAR.hs2_lms_win_money))))
				local lmsMalice = math.max(0, HS2_CVNum("hs2_lms_win_malice", tonumber(HS2_DEFAULTS_GEAR.hs2_lms_win_malice)))

				money = money + lmsMoney
				p.malice = p.malice + lmsMalice
				extra[#extra + 1] = { text = HS2_T(ply, "reward_lms_win"), r = 255, g = 90, b = 140 }
				if lmsMalice > 0 then
					extra[#extra + 1] = { text = HS2_T(ply, "msg_task_malice", lmsMalice), r = 255, g = 120, b = 120 }
				end

				if not isK then
					p.lms_survived = p.lms_survived + 1
					xp = xp + 40
				end
			end

			HS2.GiveRewards(ply, money, xp, charID, extra)
			HS2.SaveProfile(ply, true)
			if ply:IsBot() then botDirty = true end
		end
	end
	if botDirty then HS2.SaveBotProfiles() end

	HS2.LMS_Survivor = nil
end

-- outcome: "killer" / "survivor" / "partial" (по умолчанию — по winnerTeam)
function HS2.EndRound(winnerTeam, outcome)
	if HS2.GetState() ~= HS2.State.ACTIVE then return end

	local lmsWas = HS2.IsLMSActive()
	outcome = outcome or (winnerTeam == TEAM_HS_KILLER and "killer" or "survivor")

	-- экран итога: победители (киллеры или живые выжившие) и личный итог каждому
	local names = {}
	for _, p in ipairs(HS2.GetAlivePlayersByTeam(outcome == "killer" and TEAM_HS_KILLER or TEAM_HS_SURVIVOR)) do
		names[#names + 1] = p:Nick()
	end
	if outcome == "killer" and #names == 0 then
		for _, p in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do names[#names + 1] = p:Nick() end
	end
	for _, ply in ipairs(player.GetAll()) do
		local tm = ply:Team()
		local mine = ""
		if tm == TEAM_HS_SURVIVOR or tm == TEAM_HS_KILLER then
			mine = outcome == "partial" and "partial" or (tm == winnerTeam and "win" or "lose")
		end
		net.Start("HS2_RoundOutcome")
		net.WriteString(outcome)
		net.WriteBool(lmsWas)
		net.WriteBool((HS2.RoundKillerCount or 1) >= 2)
		net.WriteString(mine)
		net.WriteTable(names)
		net.Send(ply)
	end

	HS2.StopLMS()
	HS2.SetState(HS2.State.ENDED)
	SetGlobalFloat("HS2_EndTime", CurTime())

	HS2.ApplyRoundRewards(winnerTeam, lmsWas, outcome)

	for _, ply in ipairs(player.GetAll()) do
		ply.HS2_LastTeam = TEAM_HS_WAITING
		ply.HS2_Dead = false

		HS2.ApplyLobbyAppearance(ply)
	end

	timer.Simple(5, function()
		if HS2.GetState() == HS2.State.ENDED then
			HS2.StopRound()
		end
	end)
end

--[[ LMS ]]

function HS2_LMS_TrackIndex(track)
	for i, t in ipairs(HS2_LMS_TRACKS) do
		if t == track then
			return i
		end
	end

	return 1
end

--[[ r49: в Double Trouble сначала играют СВОИ треки (dtOnly) — каждый по разу,
     пока они не кончились. Дальше идёт обычный рандом из всех треков режима,
     без ограничения по длине (раньше отсекались длиннее 90 секунд). ]]
HS2.LMS_DT_PLAYS = HS2.LMS_DT_PLAYS or {}
HS2.LMS_DT_MAX_PLAYS = 1

function HS2.PickLMSTrack(lastSurvivor, killer)
	if #HS2_LMS_TRACKS == 0 then return nil end

	if HS2.ForcedLMSTrack then
		for _, t in ipairs(HS2_LMS_TRACKS) do
			if t.name == HS2.ForcedLMSTrack then
				return t
			end
		end
	end

	local dt = HS2.IsDoubleTrouble and HS2.IsDoubleTrouble()

	-- в Double Trouble сначала играют свои DT-треки, по одному разу каждый
	if dt then
		local minPlays, candidates = nil, {}
		for _, t in ipairs(HS2_LMS_TRACKS) do
			if t.dtOnly and t.auto ~= false then
				local n = HS2.LMS_DT_PLAYS[t.name] or 0
				if n < HS2.LMS_DT_MAX_PLAYS then
					if not minPlays or n < minPlays then
						minPlays, candidates = n, { t }
					elseif n == minPlays then
						candidates[#candidates + 1] = t
					end
				end
			end
		end
		if #candidates > 0 then
			local pick = candidates[math.random(1, #candidates)]
			HS2.LMS_DT_PLAYS[pick.name] = (HS2.LMS_DT_PLAYS[pick.name] or 0) + 1
			return pick
		end
	end

	local survChar = IsValid(lastSurvivor) and lastSurvivor.HS2_CharID or nil
	local killChar = IsValid(killer) and killer.HS2_CharID or nil

	local pairPool = {}
	local charPool = {}
	local allPool = {}

	for _, t in ipairs(HS2_LMS_TRACKS) do
		local len = tonumber(t.duration) or 0
		-- dtOnly-треки в обычные пулы не попадают: их выдаёт только блок выше, и только в DT
		local allowed = (t.auto ~= false) and not t.dtOnly
		-- r49: после своих DT-треков идёт обычный рандом из всех треков, без отсева по длине

		if allowed then
			if istable(t.pair) then
				if t.pair.killer == killChar and t.pair.survivor == survChar then
					table.insert(pairPool, t)
				end
			else
				table.insert(allPool, t)

				if istable(t.chars) and #t.chars > 0 then
					for _, cid in ipairs(t.chars) do
						if cid == survChar or cid == killChar then
							table.insert(charPool, t)
							break
						end
					end
				end
			end
		end
	end

	if GetConVar("hs2_lms_mode"):GetInt() == 1 then
		if #pairPool > 0 then
			return pairPool[math.random(1, #pairPool)]
		end

		if #charPool > 0 then
			return charPool[math.random(1, #charPool)]
		end
	end

	if #allPool == 0 then return nil end
	return allPool[math.random(1, #allPool)]
end

--[[ Арт «Last man standing»: 0 = lms_start.png (исходный), 1..HS2_LMS_PLATES = lms_start_N.png.
     Выбирает сервер и кладёт в глобальную переменную — она сетевая, поэтому все игроки,
     зрители и зашедшие позже видят один и тот же вариант. Прошлый вариант не повторяется. ]]
HS2_LMS_PLATES = 6

function HS2.PickLMSPlate()
	local cv = GetConVar("hs2_lms_plate_random")
	local idx = 0

	if cv and cv:GetBool() then
		local prev = GetGlobalInt("HS2_LMS_Plate", -1)
		local pool = {}
		for i = 0, HS2_LMS_PLATES do
			if i ~= prev then pool[#pool + 1] = i end
		end
		idx = pool[math.random(#pool)]
	end

	SetGlobalInt("HS2_LMS_Plate", idx)
end

function HS2.StartLMS(lastSurvivor, killer)
	if HS2.IsLMSActive() then return end
	if not IsValid(lastSurvivor) then return end

	HS2.PickLMSPlate()
	SetGlobalBool("HS2_LMS", true)
	SetGlobalString("HS2_LMS_Player", lastSurvivor:Nick())

	-- r50: ускорение выжившему на старте LMS убрано — оно давало нечестную фору
	-- глушим погоню немедленно, не дожидаясь следующего тика ChaseTick
	net.Start("HS2_Chase")
	net.WriteUInt(0, 3)
	net.WriteString("")
	net.Broadcast()

	HS2.LMS_DurationReceived = false
	HS2.LMS_Survivor = lastSurvivor

	local track = HS2.PickLMSTrack(lastSurvivor, killer)
	local duration = 0

	-- для плашки LMS: название трека и «киллер(ы) VS выживший»
	local kNames = {}
	for _, k in ipairs(HS2.GetAlivePlayersByTeam(TEAM_HS_KILLER)) do
		table.insert(kNames, k:Nick())
	end
	if #kNames == 0 and IsValid(killer) then kNames[1] = killer:Nick() end
	SetGlobalString("HS2_LMS_Killer", table.concat(kNames, " & "))
	SetGlobalString("HS2_LMS_Track", track and (track.name or string.GetFileFromFilename(track.file or "")) or "")

	if track and track.duration then
		duration = track.duration
		HS2.LMS_DurationReceived = true -- длина известна серверу: отчёт клиента не принимаем
	end

	if duration <= 0 then
		duration = GetConVar("hs2_lms_default_duration"):GetFloat()
	end

	SetGlobalFloat("HS2_LMS_EndTime", CurTime() + duration)
	-- r51: таймер раунда ведём по LMS, чтобы не было двух расходящихся значений
	if duration and duration > 0 then
		SetGlobalFloat("HS2_EndTime", CurTime() + duration)
	end

	if track then
		net.Start("HS2_LMS_Music")
		net.WriteUInt(HS2_LMS_TrackIndex(track), 8)
		net.WriteFloat(track.volume or GetConVar("hs2_lms_music_volume"):GetFloat())
		net.Broadcast()
	end

	-- Красный WH: киллер -> последний выживший (энтити, не UserID)
	local whInterval = math.Clamp(HS2_CVNum("hs2_lms_wh_interval", 10), 2, 120)
	if IsValid(killer) and killer ~= lastSurvivor then
		net.Start("HS2_LMS_WH")
		net.WriteEntity(killer)
		net.WriteFloat(math.Clamp(HS2_CVNum("hs2_lms_wh_pulse_surv", 3), 1, 30))
		net.WriteColor(Color(255, 60, 60))
		net.WriteFloat(whInterval)
		net.Send(lastSurvivor)
		hook.Run("HS2_AI_LMSReveal", lastSurvivor, killer, math.Clamp(HS2_CVNum("hs2_lms_wh_pulse_surv", 3), 1, 30))
	end

	-- Зелёный WH: последний выживший -> все живые киллеры
	local killersAlive = HS2.GetAlivePlayersByTeam(TEAM_HS_KILLER)

	if #killersAlive > 0 then
		net.Start("HS2_LMS_WH")
		net.WriteEntity(lastSurvivor)
		net.WriteFloat(math.Clamp(HS2_CVNum("hs2_lms_wh_pulse_killer", 5), 1, 30))
		net.WriteColor(Color(255, 60, 190))
		net.WriteFloat(whInterval)
		net.Send(killersAlive)
		for _, k in ipairs(killersAlive) do
			hook.Run("HS2_AI_LMSReveal", k, lastSurvivor, math.Clamp(HS2_CVNum("hs2_lms_wh_pulse_killer", 5), 1, 30))
		end
	end

	-- Список аур энтитями (клиент хранит, лишний слой не рисует)
	local aura = {}

	for _, k in ipairs(killersAlive) do
		table.insert(aura, k)
	end

	table.insert(aura, lastSurvivor)

	net.Start("HS2_LMS_Aura")
	net.WriteUInt(#aura, 8)

	for _, e in ipairs(aura) do
		net.WriteEntity(e)
	end

	net.Broadcast()

end

--[[ УБИЙСТВО НА ПОСЛЕДНИХ СЕКУНДАХ
     Если время раунда/LMS вышло, а пилл уже начал анимацию убийства, раунд не обрывается:
     ждём конца анимации, но не дольше hs2_kill_grace секунд (один раз на каждое истечение времени).
     Дальше решают обычные правила: жертва умерла и выживших не осталось -> победа киллера,
     иначе (жертва вырвалась / убийство не прошло / остались другие) -> победа выживших.
     Признаки «убийство идёт» (по исходникам паков):
       * пилл киллера: ent.IsInJumpscare > CurTime() (Bon, Withered Bon, Nosey, Bendy, Locust,
         Witch Sheep, Ignited Bonnie, паки tewg) — +0.5 с, чтобы таймер пака успел вызвать Kill();
       * Aka Manto (hs2_pillfix): ply._akaKillBusy;
       * любой пак, замораживающий жертву (Pumpkin Rabbit, tewg): живой выживший с FL_FROZEN. ]]
function HS2_KillInProgress()
	local now = CurTime()

	for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
		if k:Alive() then
			if k._akaKillBusy then return true end

			local pill = k.pk_pill_ent

			if IsValid(pill) and isnumber(pill.IsInJumpscare) and pill.IsInJumpscare + 0.5 > now then
				return true
			end
		end
	end

	for _, v in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
		if v:Alive() and v:GetObserverMode() == OBS_MODE_NONE and v:IsFlagSet(FL_FROZEN) then
			return true
		end
	end

	return false
end

-- время вышло: победа выживших, если только не идёт убийство (тогда ждём, см. выше)
local function HS2_TimeUp()
	local grace = math.Clamp(GetConVar("hs2_kill_grace"):GetFloat(), 0, 60)

	if grace > 0 and HS2_KillInProgress() then
		if (HS2.KillGraceUntil or 0) == 0 then
			HS2.KillGraceUntil = CurTime() + grace
			HS2.NotifyCenter("msg_kill_grace")
		end

		if CurTime() < HS2.KillGraceUntil then return end
	end

	-- LMS пережит -> полная победа; иначе полная, только если живо >= hs2_end_win_survivors
	-- (не больше, чем было на старте), меньше -> частичная (hs2_end_partial)
	local outcome = "survivor"
	if not HS2.IsLMSActive() and GetConVar("hs2_end_partial"):GetBool() then
		local need = math.max(1, math.min(GetConVar("hs2_end_win_survivors"):GetInt(), HS2.RoundSurvStart or 1))
		if #HS2.GetAlivePlayersByTeam(TEAM_HS_SURVIVOR) < need then outcome = "partial" end
	end
	HS2.EndRound(TEAM_HS_SURVIVOR, outcome)
end

function HS2.CheckWinCondition()
	if HS2.GetState() ~= HS2.State.ACTIVE then return end

	local survivors = HS2.GetAlivePlayersByTeam(TEAM_HS_SURVIVOR)
	local killers = HS2.GetAlivePlayersByTeam(TEAM_HS_KILLER)

	if #survivors == 0 then
		HS2.EndRound(TEAM_HS_KILLER)
		return
	end

	if #killers == 0 then
		HS2.EndRound(TEAM_HS_SURVIVOR)
		return
	end

	if HS2.IsLMSActive() then
		if CurTime() >= GetGlobalFloat("HS2_LMS_EndTime", 0) then
			HS2_TimeUp()
		else
			HS2.KillGraceUntil = 0
		end

		return
	end

	-- Double Trouble: финальный LMS стартует с 2 киллерами и выжившими (2 киллера + 3 выживших —
	-- финальная зачистка режима: оба киллера + последние выжившие; старое условие «осталось 2 игрока»
	-- не срабатывало на состав с двумя киллерами, из-за чего LMS падал в обычную 1VS1 систему)
	if GetConVar("hs2_lms_enabled"):GetBool() and HS2.IsDoubleTrouble() then
		if #survivors + #killers <= 2 or (#killers >= 2 and #survivors > 0 and #survivors + #killers <= 5) then
			HS2.StartLMS(survivors[1] or killers[1], killers[1])
			return
		end
	end

	if not HS2.IsDoubleTrouble() and #survivors == 1 and GetConVar("hs2_lms_enabled"):GetBool() then
		HS2.StartLMS(survivors[1], killers[1])
		return
	end

	if CurTime() >= GetGlobalFloat("HS2_EndTime", 0) then
		HS2_TimeUp()
	else
		HS2.KillGraceUntil = 0 -- время снова есть (убийство/задание добавили) -> отсрочка снова доступна
	end
end

--[[ STAMINA ]]

-- позиция для проверки близости: у пилла — его сущность
local function HS2_StamPos(p)
	local pill = HS2.GetPillEnt(p)
	return (IsValid(pill) and pill or p):GetPos()
end

-- рядом ли живой противник (hs2_proximity_radius по горизонтали, hs2_proximity_z по высоте)
function HS2_SpendStamina(ply, cost, now)
	if not IsValid(ply) or (cost or 0) <= 0 or (ply.HS2_Stamina or 0) <= 0 then return false end
	now = now or CurTime()
	ply.HS2_Stamina = math.max(0, ply.HS2_Stamina - cost)
	ply.HS2_LastDrain = now
	if ply.HS2_Stamina <= 0 and now >= (ply.HS2_ExhaustedUntil or 0) then
		local defaults = HS2_DEFAULTS or {}
		ply.HS2_ExhaustedUntil = now + math.Clamp(HS2_CVNum("hs2_exhaust_time", tonumber(defaults.hs2_exhaust_time) or 2), 0, 10)
		ply:SetNWFloat("HS2_ExhUntil", ply.HS2_ExhaustedUntil)
	end
	ply:SetNWFloat("HS2_Stamina", ply.HS2_Stamina)
	return true
end

local staminaProx = { at = -1, teams = {} }
function HS2_StaminaEnemyNear(ply, enemyTeam)
	local now = CurTime()
	if staminaProx.at ~= now then
		staminaProx.at = now
		staminaProx.teams = {}
		staminaProx.r = HS2_CVNum("hs2_proximity_radius", 1000)
		staminaProx.zMax = HS2_CVNum("hs2_proximity_z", 120)
	end
	local list = staminaProx.teams[enemyTeam]
	if not list then
		list = {}
		for _, o in ipairs(team.GetPlayers(enemyTeam)) do
			if o:Alive() and o:GetObserverMode() == OBS_MODE_NONE then
				list[#list + 1] = { ply = o, pos = HS2_StamPos(o) }
			end
		end
		staminaProx.teams[enemyTeam] = list
	end
	local pos = HS2_StamPos(ply)
	local r, zMax = staminaProx.r, staminaProx.zMax
	for _, entry in ipairs(list) do
		if entry.ply ~= ply then
			local op = entry.pos
			local dx, dy = op.x - pos.x, op.y - pos.y
			if dx * dx + dy * dy <= r * r and math.abs(op.z - pos.z) <= zMax then return true end
		end
	end
	return false
end

function HS2.UpdateStamina(ply, deltaTime)
	if not IsValid(ply) then return end
	if not ply:Alive() then return end

	local teamID = ply:Team()

	if teamID ~= TEAM_HS_SURVIVOR and teamID ~= TEAM_HS_KILLER then
		return
	end

	local isKiller = teamID == TEAM_HS_KILLER
	local maxStamina = GetConVar(isKiller and "hs2_stamina_killer" or "hs2_stamina_survivor"):GetFloat()

	if not GetConVar("hs2_stamina_enabled"):GetBool() then
		ply.HS2_Stamina = maxStamina

		ply:SetNWFloat("HS2_Stamina", maxStamina)
		ply:SetNWFloat("HS2_MaxStamina", maxStamina)

		return
	end

	ply.HS2_Stamina = math.Clamp(ply.HS2_Stamina or maxStamina, 0, maxStamina)

	-- трата с дробями (10.25, 9.5) в разумных пределах 0.25..75 в секунду
	local D = HS2_DEFAULTS
	local cvDrain = isKiller and "hs2_sprint_drain_killer" or "hs2_sprint_drain"
	local cvRegen = isKiller and "hs2_stamina_regen_killer" or "hs2_stamina_regen"
	local drain = math.Clamp(HS2_CVNum(cvDrain, tonumber(D[cvDrain])), 0.25, 75) * deltaTime
	local regen = HS2_CVNum(cvRegen, tonumber(D[cvRegen])) * deltaTime
	local regenDelay = HS2_CVNum("hs2_regen_delay", tonumber(D.hs2_regen_delay))

	-- r16: трата, если зажат Shift (и нажата клавиша движения) ИЛИ горизонтальная скорость
	-- не ниже hs2_stamina_drain_kmh (45 км/ч) даже без Shift; скорость меряем у пилла, если игрок в нём
	local pill = HS2.GetPillEnt(ply)
	-- Costume pills are parented visual entities; the player owns their movement.
	-- Only a physical pill has independent movement velocity.
	local physicalPill = IsValid(pill) and pill.formTable and pill.formTable.type == "phys"
	local speed = (physicalPill and pill or ply):GetVelocity():Length2D()
	local now = CurTime()
	local hasMoveInput = ply:KeyDown(IN_FORWARD) or ply:KeyDown(IN_BACK) or ply:KeyDown(IN_MOVELEFT) or ply:KeyDown(IN_MOVERIGHT)
	local shift = ply:KeyDown(IN_SPEED) and hasMoveInput and speed > HS2_KmhToU(0.5)
	local airborne = ply.HS2_StaminaAirborne == true
	if airborne and now >= (ply.HS2_StaminaAirborneSince or 0) + 0.1 then
		local grounded = ply:OnGround()
		if IsValid(pill) and pill.formTable and pill.formTable.type == "phys" then
			local mins, maxs = pill:WorldSpaceAABB()
			local center = pill:WorldSpaceCenter()
			local ground = util.TraceLine({
				start = Vector(center.x, center.y, maxs.z + 2),
				endpos = Vector(center.x, center.y, mins.z - 8),
				filter = { ply, pill }
			})
			grounded = ground.Hit
		end
		if grounded then
			ply.HS2_StaminaAirborne = nil
			ply.HS2_StaminaAirborneSince = nil
			airborne = false
		end
	end
	-- r29: abuz с прыжками. Раньше «в воздухе» определялось только флагом с прыжка, и если
	-- отпустить Shift, трата прекращалась — получалась бесконечная стамина на банни-хопах.
	-- Теперь любой отрыв от земли с движением считается бегом, независимо от Shift.
	local movingNow = hasMoveInput or speed > HS2_KmhToU(2)
	-- у физического пилла OnGround() всегда false (игрок «внутри» пилла), для него оставляем флаг
	local physPill = IsValid(pill) and pill.formTable and pill.formTable.type == "phys"
	if not airborne and not physPill and not ply:OnGround() and movingNow then airborne = true end

	local sprinting = airborne or shift or speed >= HS2_KmhToU(HS2_CVNum("hs2_stamina_drain_kmh", 45))
	-- бег вдали от противника не тратит (и восстанавливает), если включена близость для этой роли
	if sprinting and not airborne and HS2_CVNum(isKiller and "hs2_stamina_proximity" or "hs2_stamina_proximity_surv", isKiller and 1 or 0) ~= 0
		and not HS2_StaminaEnemyNear(ply, isKiller and TEAM_HS_SURVIVOR or TEAM_HS_KILLER) then
		sprinting = false
	end
	local didDrain = false

	if sprinting then
		didDrain = HS2_SpendStamina(ply, drain, now)
	elseif not airborne and now >= (ply.HS2_ExhaustedUntil or 0) and now >= (ply.HS2_LastDrain or 0) + regenDelay then
		ply.HS2_Stamina = math.min(maxStamina, ply.HS2_Stamina + regen)
	end



	local atBound = (ply.HS2_Stamina >= maxStamina or ply.HS2_Stamina <= 0) and ply.HS2_LastSentStamina ~= ply.HS2_Stamina

	if not ply.HS2_LastSentStamina or math.abs(ply.HS2_LastSentStamina - ply.HS2_Stamina) >= 0.25 or atBound then
		ply:SetNWFloat("HS2_Stamina", ply.HS2_Stamina)
		ply.HS2_LastSentStamina = ply.HS2_Stamina
	end

	if ply:GetNWFloat("HS2_MaxStamina", -1) ~= maxStamina then
		ply:SetNWFloat("HS2_MaxStamina", maxStamina)
	end
end

-- старое убийство по ЛКМ (наведение на игрока) удалено полностью

--[[ DOOR BUSTING (fallback без пилла) ]]

local function HS2_IsBustableDoor(ent)
	if not IsValid(ent) then return false end

	local cls = ent:GetClass()

	-- двери только открываются с размаху, стекло/func_breakable бьются; пропы и прочие
	-- энтити карты не трогаем (раньше двери-модели и func_door удалялись насовсем)
	return cls == "func_door" or cls == "func_door_rotating" or cls == "prop_door_rotating"
		or cls == "func_breakable" or cls == "func_breakable_surf"
end

-- игрок в пилле по карте пака, даже если способность пилла сменила родителя/видимость
function HS2_InAnyPill(ply)
	if IsValid(HS2.GetPillEnt(ply)) then return true end
	if not HS2.PillBaseInstalled() or not isfunction(pk_pills.getMappedEnt) then return false end

	return ply:Alive() and IsValid(pk_pills.getMappedEnt(ply))
end

local HS2_BustRotatingDoor, HS2_BustFuncDoor

local function HS2_BustDoorServer(ply, tr)
	local ent = tr.Entity

	if not HS2_IsBustableDoor(ent) then return false end

	local cls = ent:GetClass()

	if cls == "func_breakable_surf" and not HS2_CVBool("hs2_door_bust_glass", true) then
		return false
	end

	if cls == "func_breakable" or cls == "func_breakable_surf" then
		local dmg = DamageInfo()
		dmg:SetAttacker(ply)
		dmg:SetInflictor(ply)
		dmg:SetDamage(100000)
		dmg:SetDamageType(DMG_CRUSH)
		dmg:SetDamagePosition(tr.HitPos)
		ent:TakeDamageInfo(dmg)
	elseif cls == "prop_door_rotating" then
		HS2_BustRotatingDoor(ply, ent, true, tr)
		return true
	else
		HS2_BustFuncDoor(ply, ent, true, tr)
		return true
	end

	local pos = tr.HitPos
	local norm = tr.HitNormal
	local radius = HS2_CVNum("hs2_door_sound_radius", 900)

	if radius <= 0 then radius = 900 end

	net.Start("HS2_BustEffect")
	net.WriteVector(pos)
	net.WriteNormal(norm)
	net.WriteFloat(1.0)

	for _, p in ipairs(player.GetAll()) do
		if IsValid(p) and p:GetPos():Distance(pos) <= radius then
			net.Send(p)
		end
	end

	return true
end

hook.Add("KeyPress", "HS2_BustDoorFallback", function(ply, key)
	if key ~= IN_ATTACK then return end
	if HS2.GetState() ~= HS2.State.ACTIVE then return end
	if not HS2_CVBool("hs2_door_bust", true) then return end
	if not IsValid(ply) or not ply:Alive() or ply:Team() ~= TEAM_HS_KILLER then return end
	if (HS2.RoundLockUntil or 0) > CurTime() then return end
	if (ply.HS2_NextBust or 0) > CurTime() then return end
	-- ЛКМ пилла (EXE, Aka Manto и др.) — это атака пилла, а не выбив дверей
	if HS2_InAnyPill(ply) then return end

	local start = ply:GetShootPos()
	local tr = util.TraceLine({
		start = start,
		endpos = start + ply:GetAimVector() * 90,
		filter = ply,
		mask = MASK_SOLID
	})

	if HS2_BustDoorServer(ply, tr) then
		ply.HS2_NextBust = CurTime() + 0.6
	end
end)

--[[ SPEED CONTROL: общий предсказуемый лимит скорости — hs2_movement.lua ]]

--[[ ПОЛЗАНИЕ ПО СТЕНАМ (ПКМ + стена по курсу) — для персонажей с climb в characters.lua.
     climb = true -> скорость из hs2_pill_climb_speed; climb = { speed = 160 } -> своя скорость.
     phys-пилл двигаем через физику пилла (HS2_PillDrive), костюм-пилл и киллера без пилла —
     через движение самого игрока (HS2_ClimbMove), поэтому работает и у пиллов, которые сами не лазают. ]]
function HS2_CharClimbSpeed(char)
	if not char or not char.climb then return nil end
	if istable(char.climb) and tonumber(char.climb.speed) then return tonumber(char.climb.speed) end
	return GetConVar("hs2_pill_climb_speed"):GetFloat()
end

-- стена по курсу и сам Move-хук ползания — в shared.lua (HS2_ClimbWall, HS2_CanClimb):
-- движение предсказывается и на клиенте, без дёрганья

--[[ PILL DRIVE: мгновенное управление phys-пиллом (без lerp) + ползание phys-пилла ]]

hook.Add("Tick", "HS2_PillDrive", function()
	if HS2.GetState() ~= HS2.State.ACTIVE then return end

	local walkU = HS2_KmhToU(GetConVar("hs2_kl_walk_kmh"):GetFloat())
	local runU = HS2_KmhToU(GetConVar("hs2_killer_speed_kmh"):GetFloat())

	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply:Alive() and ply:Team() == TEAM_HS_KILLER then
			local pill = HS2.GetPillEnt(ply)

			if IsValid(pill) then
				local phys = pill:GetPhysicsObject()

				if IsValid(phys) then
					local exhausted = (ply.HS2_Stamina or 0) <= 0
					local canSprint = ply:GetNWFloat("HS2_NoRunUntil", 0) <= CurTime()
					local shift = ply:KeyDown(IN_SPEED) and not exhausted and canSprint
					local crouch = ply:KeyDown(IN_DUCK) or ply:Crouching()

					local speedU
					if crouch then
						local crU, crRunU = HS2_GetCrouchSpeeds(ply)
						speedU = shift and crRunU or crU
					else
						speedU = (shift and runU or walkU)
						if exhausted then speedU = walkU end
					end
					-- r18: растяжка/мина/оглушение выживших действуют и на phys-пилл
					if HS2_SpeedFxAny and HS2_SpeedFxAny(ply) then speedU = HS2_SpeedFxApply(ply, speedU, crouch) end

					-- в воздухе (пилл не стоит на опоре) скорость не меняем: держим скорость момента отрыва
					local mn = pill:WorldSpaceAABB()
					local pc = pill:WorldSpaceCenter()
					local gtr = util.TraceLine({
						start = Vector(pc.x, pc.y, mn.z + 4),
						endpos = Vector(pc.x, pc.y, mn.z - 10),
						filter = { pill, ply }
					})
					if gtr.Hit then
						if ply.HS2_PillWasGrounded == false then
							ply.HS2_JumpNext = math.max(ply.HS2_JumpNext or 0,
								CurTime() + HS2_CVNum("hs2_move_jump_cooldown", 0.12))
						end
						-- присед/отпустил Shift на земле: скорость падает плавно (как у игроков, hs2_movement.lua)
						local curU = phys:GetVelocity():Length2D()
						if curU > speedU then
							speedU = math.max(speedU, math.min(curU, ply.HS2_PillAirU or curU) - HS2_CVNum("hs2_move_slide_decel", 300) * engine.TickInterval())
						end
						ply.HS2_PillAirU = speedU
					else
						speedU = math.max(speedU, ply.HS2_PillAirU or speedU)
					end
					ply.HS2_PillWasGrounded = gtr.Hit

					local yaw = ply:GetAngles().yaw
					local fwd = Angle(0, yaw, 0):Forward()
					local rgt = Angle(0, yaw, 0):Right()
					local dir = vector_origin

					if ply:KeyDown(IN_FORWARD) then dir = dir + fwd end
					if ply:KeyDown(IN_BACK) then dir = dir - fwd end
					if ply:KeyDown(IN_MOVERIGHT) then dir = dir + rgt end
					if ply:KeyDown(IN_MOVELEFT) then dir = dir - rgt end
					if dir:LengthSqr() > 0.001 then dir:Normalize() end

					local hx, hy = dir.x * speedU, dir.y * speedU

					-- вертикаль сохраняем (прыжок/падение), если не ползём
					local vz = phys:GetVelocity().z

					if HS2_CanClimb(ply) and HS2_ClimbWall(ply, pill:GetPos() + Vector(0, 0, 10), { pill, ply }) then
						vz = ply.HS2_ClimbSpeed
						hx, hy = hx * 0.35, hy * 0.35
					end

					-- мгновенная установка скорости: нет инерции => нет плывучести и задержки поворота
				local finalVel = Vector(hx, hy, vz)
					if (ply.HS2_PillShoveUntil or 0) > CurTime() then
						finalVel = Vector(ply.HS2_PillShoveVel.x, ply.HS2_PillShoveVel.y, vz)
					end
					if phys.SetVelocityInstantaneous then
					phys:SetVelocityInstantaneous(finalVel)
				else
					phys:SetVelocity(finalVel)
				end
					-- Чтобы пилл не "вяз" в земле при приседе, обнуляем трение на время движения
				phys:SetFriction(0)
				end
			end
		end
	end
end)

--[[ DOOR BUSTING (основной, через скорость) ]]

local HS2_IsNoclipping = false

hook.Add("PlayerNoClip", "HS2_NoClipCheck", function(ply, noclip)
	if not IsValid(ply) then return false end

	-- Обычные игроки НЕ входят в noclip вообще: ни биндом, ни командой noclip в консоли.
	-- PlayerNoClip вызывается движком на ЛЮБУЮ попытку переключения, поэтому это авторитетный запрет.
	if not ply:IsAdmin() then
		return false
	end

	HS2_IsNoclipping = noclip and true or false
end)

local function HS2_BustEffects(ply, ent, fx, trace)
	if not IsValid(HS2.GetPillEnt(ply)) then
		ply:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST, true)
	end

	if fx then
		util.ScreenShake(trace.HitPos, 10, 10, 1, 300)
	end

	local radius = HS2_CVNum("hs2_door_sound_radius", 900)
	local receivers = {}

	for _, pl in ipairs(player.GetAll()) do
		if pl:GetPos():Distance(trace.HitPos) <= radius then
			table.insert(receivers, pl)
		end
	end

	if #receivers > 0 then
		net.Start("HS2_BustEffect")
		net.WriteVector(trace.HitPos)
		net.WriteNormal(trace.HitNormal)
		net.WriteFloat(tonumber(ent:GetInternalVariable("speed")) or 100)
		net.Send(receivers)
	end
end

function HS2_BustRotatingDoor(ply, door, fx, trace)
	local state = tonumber(door:GetInternalVariable("m_eDoorState")) or 0

	if state > 0 then return end

	local isLocked = door:GetInternalVariable("m_bLocked")

	if isLocked == true or isLocked == 1 then return end
	if door.HS2_BustLock then return end

	local oldSpeed = tonumber(door:GetInternalVariable("speed")) or 100

	ply:SetName("Buster" .. ply:EntIndex())

	door:Fire("SetSpeed", 500, 0)
	door:Fire("OpenAwayFrom", "Buster" .. ply:EntIndex(), 0)

	door:SetNotSolid(true)
	door.HS2_BustLock = true

	timer.Simple(0.6, function()
		if IsValid(door) then
			door:Fire("SetSpeed", oldSpeed, 0)
		end
	end)

	timer.Simple(5, function()
		if not IsValid(door) then return end

		door:Fire("Close", "", 0)
		door:SetNotSolid(false)
		door.HS2_BustLock = nil
	end)

	if fx then
		HS2_BustEffects(ply, door, true, trace)
	end
end

function HS2_BustFuncDoor(ply, door, fx, trace)
	local state = tonumber(door:GetInternalVariable("m_toggle_state")) or 0

	if state ~= 1 then return end

	local isLocked = door:GetInternalVariable("m_bLocked")

	if isLocked == true or isLocked == 1 then return end
	if door.HS2_BustLock then return end

	local oldSpeed = tonumber(door:GetInternalVariable("speed")) or 100

	ply:SetName("Buster" .. ply:EntIndex())

	door:SetSaveValue("m_hactivator", ply)
	door:Fire("SetSpeed", 500, 0)
	door:Fire("Open", "", 0)

	door:SetNotSolid(true)
	door.HS2_BustLock = true

	timer.Simple(0.6, function()
		if IsValid(door) then
			door:Fire("SetSpeed", oldSpeed, 0)
		end
	end)

	timer.Simple(5, function()
		if not IsValid(door) then return end

		door:Fire("Close", "", 0)
		door:SetNotSolid(false)
		door.HS2_BustLock = nil
	end)

	if fx then
		HS2_BustEffects(ply, door, true, trace)
	end
end

local function HS2_BustGlass(ply, ent, trace)
	if ent:GetClass() == "func_breakable_surf" then
		ent:Fire("Shatter", "0.5 0.5 " .. ent:BoundingRadius())
		HS2_BustEffects(ply, ent, false, trace)
	elseif ent:Health() > 0 and ent:Health() <= ent:GetMaxHealth() then
		ent:TakeDamage(10, ply, ent)
		ent:EmitSound("Glass.Strain")
		HS2_BustEffects(ply, ent, false, trace)
	end
end

hook.Add("Tick", "HS2_DoorBust", function()
	if not GetConVar("hs2_door_bust"):GetBool() then return end
	if (HS2.RoundLockUntil or 0) > CurTime() then return end
	-- раньше тут был ОБЩИЙ флаг HS2_IsNoclipping: его взводил PlayerNoClip, который пак пиллов
	-- дёргает при входе/выходе -> выбивание отключалось у ВСЕХ. Теперь проверка по игроку.
	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply:Alive() and ply:GetMoveType() ~= MOVETYPE_NOCLIP and (ply.HS2_NextBust or 0) <= CurTime() then
			ply.HS2_NextBust = CurTime() + 0.05

			local pill = HS2.GetPillEnt(ply)

			-- пиллы двери/пропы не ломают, пока hs2_pill_door_bust = 0 (см. hs2_pillfix.lua)
			local pillBlocked = HS2_InAnyPill(ply) and not GetConVar("hs2_pill_door_bust"):GetBool()

			local vel = IsValid(pill) and pill:GetVelocity() or ply:GetVelocity()
			local speed = vel:Length2D()

			if speed >= 10 and not pillBlocked then
				local thresh

				-- одна планка для всех: дверь выбивается только с разбега от hs2_door_bust_kmh (20 км/ч)
				thresh = HS2_KmhToU(HS2_CVNum("hs2_door_bust_kmh", 20))

				local shift = ply:KeyDown(IN_SPEED)

				if speed >= thresh and (shift or IsValid(pill)) then
					local dir = Vector(vel.x, vel.y, 0)

					if dir:LengthSqr() > 1 then
						dir:Normalize()

						local filter = IsValid(pill) and { ply, pill } or ply
						local reach = 60

						local origins = { ply:GetPos() }

						if IsValid(pill) then
							table.insert(origins, pill:GetPos())
						end

						local ent, surf, trace, hitPos = nil, nil, nil, nil

						for _, org in ipairs(origins) do
							local p1 = org + Vector(0, 0, ply:GetStepSize() + 1)
							local p2 = org + Vector(0, 0, 40)

							local t1 = util.QuickTrace(p2, dir * reach, filter)
							local t2 = util.QuickTrace(p1, dir * reach, filter)

							if t2.HitNonWorld and IsValid(t1.Entity) and t2.Entity == t1.Entity then
								ent = t1.Entity
								surf = util.GetSurfacePropName(t1.SurfaceProps)
								trace = t2
								hitPos = p1
								break
							end
						end

						if ent then
							local cls = ent:GetClass()

							if cls == "prop_door_rotating" then
								HS2_BustRotatingDoor(ply, ent, true, trace)
							elseif cls == "func_door_rotating" then
								HS2_BustFuncDoor(ply, ent, true, trace)
							elseif GetConVar("hs2_door_bust_glass"):GetBool() and (string.find(surf, "glass") or cls == "func_breakable_surf") then
								-- раньше сюда попадало всё с поверхностью "default" (почти любой проп) и локалось
								HS2_BustGlass(ply, ent, trace)
							end

							if not (string.find(surf, "glass") or string.find(surf, "default")) then
								local rt = Vector(dir.y, -dir.x, dir.z)
								local tr2 = util.QuickTrace(hitPos - rt * 16, dir * (reach + 15), filter)

								if not IsValid(tr2.Entity) or tr2.Entity == ent then
									tr2 = util.QuickTrace(hitPos + rt * 16, dir * (reach + 15), filter)
								end

								if IsValid(tr2.Entity) and tr2.Entity ~= ent then
									local cls2 = tr2.Entity:GetClass()

									if cls2 == "prop_door_rotating" then
										HS2_BustRotatingDoor(ply, tr2.Entity, false, tr2)
									elseif cls2 == "func_door_rotating" then
										HS2_BustFuncDoor(ply, tr2.Entity, false, tr2)
									end
								end
							end
						end
					end
				end
			end
		end
	end
end)

--[[ ADMIN HELPERS ]]

local function HS2_ResetStats(ply, targetName, field)
	local target = HS2.FindPlayer(targetName or "")

	if not IsValid(target) then
		HS2.NotifyAdmin(ply, "msg_target_not_found")
		return
	end

	local p = HS2.GetProfile(target)

	field = field or "all"

	if field == "all" or field == "money" then p.money = 0 end
	if field == "all" or field == "malice" then p.malice = 0 end
	if field == "all" or field == "kills" then p.kills = 0 end
	if field == "all" or field == "deaths" then p.deaths = 0 end
	if field == "all" or field == "playtime" then p.playtime = 0 end

	if field == "all" or field == "wins" then
		p.wins_survivor = 0
		p.wins_killer = 0
		p.lms_survived = 0
		p.rounds = 0
	end

	if field == "all" or field == "xp" then
		for id in pairs(p.chars) do
			p.chars[id] = 0
		end
	end

	local saved=HS2.SaveProfile(target)
	HS2.SyncNW(target)
	if not saved then HS2.SQLNotify(ply); return end
	HS2.NotifyAdmin(ply, "msg_reset", field, target:Nick())
end

function HS2.ForceKiller(ply, targetName)
	if not targetName or targetName == "" then
		HS2.ForcedKiller = nil
		HS2.NotifyAdmin(ply, "msg_forced_cleared")
		return
	end

	local target = HS2.FindPlayer(targetName)

	if not IsValid(target) then
		HS2.NotifyAdmin(ply, "msg_target_not_found")
		return
	end

	if HS2.GetState() == HS2.State.ACTIVE then
		target.HS2_LateJoin = nil
		target.HS2_Dead = false

		for _, other in ipairs(player.GetAll()) do
			if other == target then
				HS2.SetKiller(other)
			elseif other:Team() == TEAM_HS_SURVIVOR or other:Team() == TEAM_HS_KILLER then
				-- наблюдателей (опоздавших) не трогаем: они ждут следующего раунда
				HS2.SetSurvivor(other)
			end
		end

		HS2.NotifyCenter("msg_now_killer", target:Nick())
	else
		HS2.ForcedKiller = target
		HS2.NotifyAdmin(ply, "msg_next_killer", target:Nick())
	end
end

function HS2.RevivePlayer(ply, targetName)
	local target = HS2.FindPlayer(targetName or "")

	if not IsValid(target) then
		HS2.NotifyAdmin(ply, "msg_target_not_found")
		return
	end

	HS2.ReviveTarget(ply, target)
end

-- возрождение конкретного игрока (P-меню, !respawn, !respawnall); quiet — без сообщения админу
function HS2.ReviveTarget(ply, target, quiet)
	if not IsValid(target) then return end

	if target:Alive() and target:GetObserverMode() == OBS_MODE_NONE then
		if quiet then return end
		HS2.NotifyAdmin(ply, "msg_already_alive")
		return
	end

	target.HS2_Dead = false
	target.HS2_LateJoin = nil
	target:UnSpectate()
	target:Spawn()

	if HS2.GetState() == HS2.State.ACTIVE then
		if target:Team() == TEAM_HS_KILLER then
			HS2.SetKiller(target)
		else
			HS2.SetSurvivor(target)
		end
	end

	if not quiet then HS2.NotifyAdmin(ply, "msg_revived", target:Nick()) end
end

function HS2.TryBuy(ply, id)
	local p = HS2.GetProfile(ply)
	if p.HS2_LoadFailed or not HS2.ProfileKey(ply) then return false,"profile_save_failed" end

	local emote = HS2_EMOTE_BY_ID[id]
	if emote then
		if HS2.EmoteOwned(p, id) then return false, "shop_owned" end
		local price = HS2_ItemPrice(id)
		if p.money < price then return false, "shop_no_money" end
		local oldMoney = p.money
		p.money = p.money - price
		p.emotes[id] = true
		if not HS2.SaveProfile(ply) then
			p.money = oldMoney
			p.emotes[id] = nil
			HS2.SyncNW(ply)
			return false, "profile_save_failed"
		end
		HS2.SyncNW(ply)
		return true, "shop_bought", HS2_EmoteName(emote, ply)
	end

	local isSkin = HS2_SKINS[id] ~= nil
	local item = HS2_CHARACTERS[id] or HS2_SKINS[id]

	if not item then return false, "shop_unknown" end
	if (HS2.IsCharBanned and HS2.IsCharBanned(isSkin and item.char or id)) then return false, "shop_banned" end

	if isSkin then
		if p.ownedSkins[id] then return false, "shop_owned" end
		if not p.owned[item.char] then return false, "shop_need_char" end
	else
		if p.owned[id] then return false, "shop_owned" end
	end

	-- EVENT-ONLY characters (Michael Myers): покупаются за конфеты только во время Хэллоуина
	if item.eventOnly then
		if not HS2_HalloweenOn then return false, "shop_event_off" end
		if not HS2_HalloweenOn() then return false, "shop_event_off" end
		local candy = p.candy or 0
		local price = item.price or 0
		if candy < price then return false, "shop_no_candy" end
		p.candy = candy - price
		p.owned[id] = true
		if not HS2.SaveProfile(ply) then
			p.candy = candy
			p.owned[id] = nil
			HS2.SyncNW(ply)
			return false, "profile_save_failed"
		end
		HS2.SyncNW(ply)
		-- обновить NW конфет для HUD
		ply:SetNWInt("HS2_Candy", p.candy)
		return true, "shop_bought", item.name
	end

	-- цена персонажа — конвар hs2_price_<id> (0 у платного персонажа = бесплатно)
	local price = isSkin and (tonumber(item.price) or 0) or HS2_ItemPrice(id)
	local free = not isSkin and HS2_PRICE_CVARS[HS2_PriceCV(id)] ~= nil
	if price <= 0 and not free then
		-- бесплатный персонаж без конвара цены: не тупик «Не продаётся», а выдача за 0
		if not isSkin then
			p.owned[id] = true
			if not HS2.SaveProfile(ply) then
				p.owned[id] = nil
				return false, "profile_save_failed"
			end
			HS2.SyncNW(ply)
			return true, "shop_bought", item.name
		end
		return false, "shop_not_for_sale"
	end
	if p.money < price then return false, "shop_no_money" end

	local oldMoney = p.money
	p.money = p.money - price

	if isSkin then
		p.ownedSkins[id] = true
	else
		p.owned[id] = true
	end

	if not HS2.SaveProfile(ply) then
		p.money = oldMoney
		if isSkin then p.ownedSkins[id] = nil else p.owned[id] = nil end
		HS2.SyncNW(ply)
		return false, "profile_save_failed"
	end

	HS2.SyncNW(ply)

	return true, "shop_bought", item.name
end

hook.Add("PlayerTick", "HS2_NoclipGuard", function(ply)
	if not IsValid(ply) then return end
	if ply:IsAdmin() then return end
	if not ply:Alive() then return end

	if ply:GetMoveType() == MOVETYPE_NOCLIP then
		ply:SetMoveType(MOVETYPE_WALK)
		ply:SetVelocity(vector_origin) -- гасим любой разгон, накопленный в noclip
		HS2_IsNoclipping = false
	end
end)

--[[ COSMETICS ]]

sql.Query("CREATE TABLE IF NOT EXISTS hs2_cosmetic_restrict (model TEXT PRIMARY KEY)")

HS2.CosmeticRestrict = {}

do
	local rows=HS2.SQLQuery("SELECT model FROM hs2_cosmetic_restrict","load restrictions")
	if istable(rows) then
		for _, r in ipairs(rows) do
			HS2.CosmeticRestrict[r.model] = true
		end
	end
end

sql.Query("CREATE TABLE IF NOT EXISTS hs2_settings (key TEXT PRIMARY KEY, value TEXT)")

function HS2.IsCosmeticRestricted(model)
	return HS2.CosmeticRestrict[model] == true
end

function HS2.SetCosmeticRestrict(model,on)
	local query=on and "INSERT OR REPLACE INTO hs2_cosmetic_restrict (model) VALUES ("..sql.SQLStr(model)..")" or "DELETE FROM hs2_cosmetic_restrict WHERE model = "..sql.SQLStr(model)
	if not HS2.SQLAtomic("cosmetic restriction",function() return HS2.SQLWrite(query,"cosmetic restriction") end) then return false end
	HS2.CosmeticRestrict[model]=on and true or nil
	return true
end

function HS2.FindCosmeticByInput(input)
	for _, c in ipairs(HS2_COSMETICS) do
		if c.model == input or string.lower(c.name) == string.lower(input) then
			return c
		end
	end

	return nil
end

-- Missing content at startup is not permission to delete saved restrictions.

concommand.Add("hs2_clear_restrictions", function(ply)
	if IsValid(ply) and not ply:IsSuperAdmin() then return end

	if not HS2.SQLAtomic("clear cosmetic restrictions",function() return HS2.SQLWrite("DELETE FROM hs2_cosmetic_restrict","clear restrictions") end) then HS2.SQLNotify(ply); return end
	HS2.CosmeticRestrict={}

	net.Start("HS2_RestrictedList")
	net.WriteTable({})
	net.Broadcast()

	print("[HS2] All cosmetic restrictions cleared")
end, nil, "Remove ALL cosmetic/model restrictions (superadmin)")

--[[ SPECTATOR SYSTEM ]]

hook.Add("PlayerDeath", "HS2_Spectate", function(victim)
	timer.Simple(1.5, function()
		if not IsValid(victim) then return end
		if victim:Alive() then return end
		if HS2.GetState() ~= HS2.State.ACTIVE then return end

		HS2.SpectateTarget(victim)
	end)
end)

util.AddNetworkString("HS2_SpecCycle")
HS2.NetReceive("HS2_SpecCycle", 4, 8, function(_, ply)
	if not IsValid(ply) or HS2.GetState() ~= HS2.State.ACTIVE then return end
	if ply:Alive() and ply:Team() ~= TEAM_SPECTATOR and ply:GetObserverMode() == OBS_MODE_NONE then return end
	if (ply.HS2_SpecNetAt or 0) > CurTime() then return end
	ply.HS2_SpecNetAt = CurTime() + 0.15

	local dir = net.ReadInt(8)
	if dir == 0 then return end
	HS2.SpectateTarget(ply, dir > 0 and 1 or -1)
end)

hook.Add("PlayerDeathThink", "HS2_NoRespawn", function(ply)
	if HS2.GetState() == HS2.State.ACTIVE then
		return false
	end
end)

--[[ NET ]]

util.AddNetworkString("HS2_MyersPrefs")
net.Receive("HS2_MyersPrefs", function(_, ply)
	if not IsValid(ply) then return end
	local allowJump = net.ReadBool()
	local allowCrouch = net.ReadBool()
	if ply:GetNWString("HS2_CharID", "") == "Michael_Myers" then allowJump = true end
	ply:SetNW2Bool("HS2_MyersAllowJump", allowJump)
	ply:SetNW2Bool("HS2_MyersAllowCrouch", allowCrouch)
end)

HS2.NetReceive("HS2_LMS_Duration", 1, 2, function(len, ply)
	if not HS2.IsLMSActive() then return end
	if HS2.LMS_DurationReceived then return end

	local d = net.ReadFloat()

	-- длину шлёт клиент: отсекаем NaN/inf и подмену (1 с = мгновенная победа выжившего, 1e9 = бесконечный LMS)
	if d and d == d and d >= 30 and d <= 600 then
		HS2.LMS_DurationReceived = true
		SetGlobalFloat("HS2_LMS_EndTime", CurTime() + d)
		SetGlobalFloat("HS2_EndTime", CurTime() + d)
	end
end)

HS2.NetReceive("HS2_MenuRequest", 1, 3, function(len, ply)
	local data = {}

	for _, other in ipairs(player.GetAll()) do
		HS2.FlushPlaytime(other)

		local p = HS2.GetProfile(other)

		table.insert(data, {
			sid = HS2.ProfileKey(other),
			name = other:Nick(),
			bot = other:IsBot(),
			money = p.money,
			malice = p.malice,
			candy = math.floor(tonumber(p.candy) or 0),
			xp_surv = HS2.GetCharXP(p, p.equipped.survivor),
			level_surv = HS2.GetLevel(HS2.GetCharXP(p, p.equipped.survivor)),
			xp_kill = HS2.GetCharXP(p, p.equipped.killer),
			level_kill = HS2.GetLevel(HS2.GetCharXP(p, p.equipped.killer)),
			playtime = p.playtime,
			rounds = p.rounds,
			wins_survivor = p.wins_survivor,
			wins_killer = p.wins_killer,
			kills = p.kills,
			deaths = p.deaths,
			lms_survived = p.lms_survived,
			owned = p.owned,
			owned_skins = p.ownedSkins,
			skins = p.skins,
			cosmetic = p.cosmetic,
			equipped_surv = p.equipped.survivor,
			equipped_kill = p.equipped.killer
		})
	end

	net.Start("HS2_MenuData")
	net.WriteTable(data)
	net.Send(ply)
end)

HS2.NetReceive("HS2_EquipChar", 2, 4, function(len, ply)
	local id = net.ReadString()
	local char = HS2_CHARACTERS[id]

	if not char then return end

	local p = HS2.GetProfile(ply)

	if not p.owned[id] then return end

	if (HS2.IsCharBanned and HS2.IsCharBanned(id)) then
		net.Start("HS2_ShopResult")
		net.WriteBool(false)
		net.WriteString(HS2_T(ply, "shop_banned"))
		net.Send(ply)
		return
	end

	local oldSurv, oldKill = p.equipped.survivor, p.equipped.killer
	if char.role == "survivor" then
		p.equipped.survivor = id
		if HS2.GetState() ~= HS2.State.ACTIVE and ply:Alive() and ply:Team() ~= TEAM_HS_KILLER then
			HS2.RestorePill(ply)
			local model = HS2.GetCosmeticModel(ply)
			ply:SetModel(model)
			HS2.ApplyModelAppearance(ply, model)
		end
	else
		p.equipped.killer = id
	end

	if not HS2.SaveProfile(ply) then
		p.equipped.survivor, p.equipped.killer = oldSurv, oldKill
		net.Start("HS2_ShopResult")
		net.WriteBool(false)
		net.WriteString(HS2_T(ply, "profile_save_failed"))
		net.Send(ply)
		HS2.SendCharMenu(ply)
		return
	end

	HS2.SyncNW(ply)
	HS2.SendCharMenu(ply)
end)

--[[ r30: локальное сохранение у игрока (cookie), чтобы бесплатный персонаж вроде Майерса
     и его выбор не зависели ни от SQL-базы, ни от сервера.
     Клиент может прислать только то, что и так бесплатно: платных так не открыть. ]]
util.AddNetworkString("HS2_LocalPrefs")
util.AddNetworkString("HS2_LocalPrefsAck")

local function IsFreeChar(c)
	return c and (tonumber(c.price) or 0) <= 0 and not c.candyCost and not c.eventOnly
end

HS2.NetReceive("HS2_LocalPrefs", 2, 4, function(len, ply)
	local owned = net.ReadTable()
	local killer = net.ReadString()

	local p = HS2.GetProfile(ply)
	if not istable(p) then return end

	-- 1) бесплатные персонажи принадлежат всем: и с базой, и без неё
	local freeList = {}
	for id, c in pairs(HS2_CHARACTERS or {}) do
		if IsFreeChar(c) then
			p.owned[id] = true
			freeList[#freeList + 1] = id
		end
	end

	-- 2) из cookie принимаем только бесплатных (защита от подделки)
	if istable(owned) then
		for id, v in pairs(owned) do
			if v and IsFreeChar(HS2_CHARACTERS[id]) then p.owned[id] = true end
		end
	end

	-- 3) выбор киллера из cookie — только если он реально принадлежит игроку
	if isstring(killer) and killer ~= "" and p.owned[killer] then
		p.equipped.killer = killer
	end

	HS2.SaveProfile(ply)

	net.Start("HS2_LocalPrefsAck")
	net.WriteTable(freeList)
	net.WriteString(p.equipped.killer or "")
	net.Send(ply)
end)

HS2.NetReceive("HS2_BuyItem", 2, 4, function(len, ply)
	local id = net.ReadString()
	local ok, key, arg = HS2.TryBuy(ply, id)

	net.Start("HS2_ShopResult")
	net.WriteBool(ok)
	net.WriteString(HS2_T(ply, key, arg or ""))
	net.Send(ply)
	HS2.SendCharMenu(ply)
end)

HS2.NetReceive("HS2_EquipSkin", 2, 4, function(len, ply)
	local charID = net.ReadString()
	local skinID = net.ReadString()

	local p = HS2.GetProfile(ply)

	if skinID == "none" then
		local oldSkin = p.skins[charID]
		p.skins[charID] = nil
		if not HS2.SaveProfile(ply) then
			p.skins[charID] = oldSkin
			net.Start("HS2_ShopResult")
			net.WriteBool(false)
			net.WriteString(HS2_T(ply, "profile_save_failed"))
			net.Send(ply)
			return
		end

		net.Start("HS2_ShopResult")
		net.WriteBool(true)
		net.WriteString(HS2_T(ply, "shop_skin_removed"))
		net.Send(ply)

		return
	end

	local skin = HS2_SKINS[skinID]

	if skin and skin.char == charID and p.ownedSkins[skinID] then
		local oldSkin = p.skins[charID]
		p.skins[charID] = skinID
		if not HS2.SaveProfile(ply) then
			p.skins[charID] = oldSkin
			net.Start("HS2_ShopResult")
			net.WriteBool(false)
			net.WriteString(HS2_T(ply, "profile_save_failed"))
			net.Send(ply)
			return
		end

		net.Start("HS2_ShopResult")
		net.WriteBool(true)
		net.WriteString(HS2_T(ply, "shop_skin_equipped"))
		net.Send(ply)
	end
end)

HS2.NetReceive("HS2_EquipCosmetic", 2, 4, function(len, ply)
	if not IsValid(ply) then return end
	if HS2.GetState() == HS2.State.ACTIVE then return end

	local model = net.ReadString()

	if model ~= "" and (#model > 260 or not util.IsValidModel(model)) then return end
	if model ~= "" and HS2.IsCosmeticRestricted(model) then return end

	local p = HS2.GetProfile(ply)
	local oldCosmetic = p.cosmetic
	p.cosmetic = model

	if not HS2.SaveProfile(ply) then
		p.cosmetic = oldCosmetic
		net.Start("HS2_ShopResult")
		net.WriteBool(false)
		net.WriteString(HS2_T(ply, "profile_save_failed"))
		net.Send(ply)
		return
	end
	-- r16: модель меняется сразу, без телепорта на спавн лобби
	if ply:Alive() and ply:Team() ~= TEAM_HS_KILLER then
		HS2.RestorePill(ply)
		local currentModel = HS2.GetCosmeticModel(ply)
		ply:SetModel(currentModel)
		HS2.ApplyModelAppearance(ply, currentModel)
	end
end)

net.Receive("HS2_SaveAppearance", function(_, ply)
	if not IsValid(ply) or HS2.GetState() ~= HS2.State.WAITING then return end
	if (ply.HS2_AppearanceSaveAt or 0) > CurTime() then return end
	ply.HS2_AppearanceSaveAt = CurTime() + 0.5

	local model = net.ReadString()
	local data = net.ReadTable()
	if not isstring(model) or #model > 260 or not util.IsValidModel(model) or HS2.IsCosmeticRestricted(model) or not istable(data) then
		net.Start("HS2_AppearanceResult")
		net.WriteBool(false)
		net.WriteString(HS2_TR(ply, "Selected model or appearance data is invalid.", "Selected model or appearance data is invalid.", "Dados do modelo ou aparência inválidos."))
		net.Send(ply)
		return
	end

	local p = HS2.GetProfile(ply)
	p.appearance = p.appearance or { models = {}, effects = {} }
	p.appearance.models = p.appearance.models or {}
	p.appearance.effects = p.appearance.effects or {}

	ply:SetModel(model)
	local groups = {}
	for _, group in ipairs(ply:GetBodyGroups() or {}) do
		groups[group.id] = math.max((group.num or 1) - 1, 0)
	end

	local bodygroups = {}
	if istable(data.bodygroups) then
		local count = 0
		for group, value in pairs(data.bodygroups) do
			local id, amount = tonumber(group), tonumber(value)
			id, amount = id and math.floor(id), amount and math.floor(amount)
			if id and amount and groups[id] ~= nil and count < 32 then
				bodygroups[id] = math.Clamp(amount, 0, groups[id])
				count = count + 1
			end
		end
	end

	local skinCount = math.max(ply:SkinCount() or 1, 1)
	local skin = math.Clamp(math.floor(tonumber(data.skin) or 0), 0, skinCount - 1)
	p.appearance.models[model] = { skin = skin, bodygroups = bodygroups }
	p.cosmetic = model

	if istable(data.effects) then
		for _, id in ipairs(HS2_AppearanceKits) do
			local value = data.effects[id]
			if istable(value) then
				p.appearance.effects[id] = {
					visible = value.visible ~= false,
					scale = math.Clamp(tonumber(value.scale) or 1, 0.5, 2),
					x = math.Clamp(tonumber(value.x) or 0, -12, 12),
					y = math.Clamp(tonumber(value.y) or 0, -12, 12),
					z = math.Clamp(tonumber(value.z) or 0, -12, 12),
				}
			end
		end
	end

	HS2.ApplyModelAppearance(ply, model)
	HS2.SyncAppearanceNW(ply)
	local saved = HS2.SaveProfile(ply)
	HS2.SyncNW(ply)

	net.Start("HS2_AppearanceResult")
	net.WriteBool(saved)
	net.WriteString(saved and HS2_TR(ply, "Appearance saved.", "Appearance saved.", "Aparência salva.") or HS2_T(ply, "profile_save_failed"))
	net.Send(ply)
end)

HS2.NetReceive("HS2_RestrictedRequest", 1, 3, function(len, ply)
	local list = {}

	for model in pairs(HS2.CosmeticRestrict) do
		table.insert(list, model)
	end

	net.Start("HS2_RestrictedList")
	net.WriteTable(list)
	net.Send(ply)
end)

HS2.NetReceive("HS2_CosmeticsRequest", 2, 4, function(len, ply)
	net.ReadBool()
	local model = net.ReadString()
	if not isstring(model) or #model > 260 or not util.IsValidModel(model) then
		model = HS2.GetCosmeticModel(ply)
	end

	local list = {}
	local seen = {}

	local function AddModel(name, model)
		if not model or model == "" or seen[model] then return end
		seen[model] = true

		table.insert(list, { name = name, model = model, restricted = HS2.IsCosmeticRestricted(model) })
	end

	for _, c in ipairs(HS2_COSMETICS) do
		AddModel(c.name, c.model)
	end

	for id, skin in pairs(HS2_SKINS) do
		AddModel(skin.name, skin.model)
	end

	local p = HS2.GetProfile(ply)
	local appearance = {
		model = model,
		modelSettings = p.appearance and p.appearance.models and p.appearance.models[model] or {},
		effects = p.appearance and p.appearance.effects or {},
	}

	net.Start("HS2_CosmeticsData")
	net.WriteTable(list)
	net.WriteString(p.cosmetic or "")
	net.WriteTable(appearance)
	net.Send(ply)
end)

HS2_AdminConVars = {
	hs2_round_time = true, hs2_round_intro_time = true, hs2_kill_time = true, hs2_task_time = true,
	hs2_task_money = true, hs2_task_malice = true, hs2_task_hold = true,
	hs2_lms_win_money = true, hs2_lms_win_malice = true, hs2_kill_grace = true, hs2_lms_themes = true, hs2_lms_plate_random = true, hs2_voice_panel = true,
	hs2_task_mode = true, hs2_task_count = true, hs2_addons_fastdl = true, hs2_addons_workshop_dl = true,
	hs2_tasks_enabled = true, hs2_task_type_order = true, hs2_task_type_switches = true,
	hs2_stamina_enabled = true, hs2_stamina_survivor = true, hs2_stamina_killer = true,
	hs2_sprint_drain = true, hs2_sprint_drain_killer = true,
	hs2_stamina_regen = true, hs2_stamina_regen_killer = true,
	hs2_regen_delay = true, hs2_exhaust_time = true, hs2_stamina_drain_kmh = true,
	hs2_stamina_proximity = true, hs2_stamina_proximity_surv = true, hs2_proximity_radius = true, hs2_proximity_z = true,
	hs2_killfeed = true, hs2_alive_banner = true, hs2_intro_style = true,
	hs2_flash_enabled = true, hs2_flash_distance = true, hs2_flash_fov = true,
	hs2_flash_brightness = true, hs2_flash_others_max = true, hs2_flash_fallback = true, hs2_nv_range = true,
	hs2_door_bust_kmh = true, hs2_exe_boost_chase_kmh = true,
	hs2_bendy_cards_max = true, hs2_bendy_slow_time = true, hs2_bendy_card_immune = true, hs2_bendy_pull_range = true, hs2_bendy_portal_range = true,
	hs2_pill_m1_cd = true, hs2_pill_melee_range = true, hs2_pill_melee_width = true, hs2_pill_melee_height = true, hs2_attack_hitbox_time = true,
	hs2_pill_cam_collide = true, hs2_oni_exit_root = true, hs2_oni_exit_stun = true, hs2_oni_exit_radius = true,
	hs2_bonnie_rush_kmh = true, hs2_bonnie_rush_time = true, hs2_bonnie_rush_cd = true,
	hs2_chat_cmds = true,
	hs2_vc_3d_dist = true, hs2_vc_far_vol = true, hs2_vc_spec_3d = true,
	hs2_pill_door_bust = true, hs2_exe_wh_interval = true, hs2_exe_wh_time = true, hs2_exe_wh_radius = true, hs2_lms_intro_dim = true, hs2_lms_intro_dim_time = true,
	hs2_lms_intro_time = true, hs2_lms_plate_scale = true,
	hs2_pill_hull_max_width = true, hs2_pill_hull_max_height = true, sv_bboxrealism = true,
	hs2_ng_cam_nightvision = true, hs2_move_jump_cooldown = true,
	hs2_chase_enabled = true, hs2_chase_ambient = true, hs2_chase_layers_killer = true,
	hs2_chase_radius1 = true, hs2_chase_radius2 = true, hs2_chase_radius3 = true,
	hs2_chase_radius4 = true, hs2_chase_decay = true, hs2_chase_wall_hold = true,
	hs2_chase_z = true, hs2_chase_hysteresis = true,
	hs2_lms_enabled = true, hs2_lms_mode = true, hs2_lms_wh_interval = true,
	hs2_lms_wh_pulse_killer = true, hs2_lms_wh_pulse_surv = true, hs2_lms_music_volume = true,
	hs2_lms_default_duration = true, hs2_lms_visual_effects = true,
	hs2_killer_speed_kmh = true, hs2_killer_boost_kmh = true, hs2_killer_boost_time = true,
	hs2_sv_walk_kmh = true, hs2_sv_run_kmh = true, hs2_sv_crouch_kmh = true,
	hs2_runner_shove_cd = true, hs2_runner_shove_range = true, hs2_runner_shove_width = true,
	hs2_runner_shove_height = true, hs2_runner_shove_vertical = true, hs2_runner_shove_force = true,
	hs2_runner_shove_slow_time = true, hs2_runner_shove_slow_mult = true, hs2_runner_shove_dot = true,
	hs2_runner_adrenaline_run_kmh = true, hs2_runner_adrenaline_walk_kmh = true,
	hs2_runner_adrenaline_time = true,
	hs2_runner_adrenaline_cd = true,
	hs2_sv_crouchrun_kmh = true, hs2_kl_walk_kmh = true, hs2_kl_crouch_kmh = true,
	hs2_kl_crouchrun_kmh = true, hs2_pill_crouch_kmh = true, hs2_pill_crouchrun_kmh = true,
	hs2_kl_crawlrun_mult = true, hs2_move_slide_decel = true, hs2_move_ground_accel = true, hs2_move_air_cap = true, hs2_camera_motion = true,
	hs2_door_bust = true, hs2_door_bust_glass = true, hs2_door_sound_radius = true,
	hs2_spawnmenu_in_round = true,
	hs2_double_trouble_enabled = true, hs2_double_trouble_min_players = true, hs2_double_trouble_force = true,
	hs2_end_partial = true, hs2_end_win_survivors = true,
	hs2_reward_win_money = true, hs2_reward_partial_money = true, hs2_reward_lose_money = true,
	hs2_pill_jump_power = true, hs2_pill_climb = true, hs2_pill_climb_speed = true, hs2_pill_min_height = true, hs2_pill_scale_mult = true,
	hs2_vc_enable = true, hs2_vc_radio = true, hs2_vc_team_radio = true, hs2_vc_mute = true, hs2_vc_water = true, hs2_voice_radius = true,
	hs2_unstick_enabled = true,
	hs2_no_player_collision = true,
	hns_fdj_server_force = true,
	hs2_emotes_enabled = true, hs2_emote_lobby = true, hs2_emote_round = true,
	hs2_emote_chase_block = true, hs2_emote_damage_cancel = true,
	hs2_emote_max_time = true, hs2_emote_music = true, hs2_tp_allow = true, hs2_tp_max_dist = true,
	hs2_angel_radius = true, hs2_angel_block_window = true, hs2_angel_block_cd = true, hs2_angel_revive_cd = true,
	hs2_angel_respawn_delay = true, hs2_angel_lms = true, hs2_angel_res_volume = true,
	hs2_luck_coin_chance = true, hs2_luck_coin_cd = true, hs2_luck_gun_delay = true, hs2_luck_gun_slow = true,
	hs2_luck_gun_range = true, hs2_luck_gun_cd = true, hs2_luck_gun_cost = true, hs2_luck_stun3_chance = true, hs2_luck_stun5_chance = true,
	hs2_luck_stun7_chance = true, hs2_luck_hellyea_chance = true, hs2_luck_hellyea_time = true, hs2_luck_hellyea_kmh_min = true,
	hs2_luck_hellyea_kmh_max = true, hs2_luck_hellyea_cd = true, hs2_luck_lms = true,
	hs2_trap_wire_cd = true, hs2_trap_mine_cd = true, hs2_trap_recall_cd = true,
	hs2_trap_reach = true, hs2_trap_wire_len = true, hs2_trap_wire_max = true, hs2_trap_wire_kmh = true,
	hs2_trap_wire_time = true, hs2_trap_mine_max = true, hs2_trap_mine_radius = true, hs2_trap_mine_blur = true,
	hs2_trap_mine_turn = true, hs2_trap_boost_chance = true, hs2_trap_boost_kmh = true, hs2_trap_boost_time = true,
	hs2_trap_recall_radius = true, hs2_trap_recall_mul = true, hs2_trap_lms = true,
	hs2_ng_taser_unlock = true, hs2_ng_taser_cd = true, hs2_ng_taser_range = true, hs2_ng_taser_aim_time = true, hs2_ng_taser_cone = true, hs2_ng_taser_stun = true, hs2_ng_taser_s1 = true, hs2_ng_taser_s2 = true, hs2_ng_taser_s3 = true, hs2_ng_taser_stun2 = true, hs2_ng_taser_stun3 = true, hs2_ng_taser_blur3 = true, hs2_ng_tether_time = true, hs2_ng_tether_killer_kmh = true, hs2_ng_tether_guard_kmh = true, hs2_ng_taser_aim_slow = true, hs2_ng_cam_count = true, hs2_ng_cam_reach = true, hs2_ng_cam_time = true, hs2_ng_cam_cd = true, hs2_ng_cam_uses = true, hs2_ng_cam_mark_range = true, hs2_ng_cam_mark_pitch = true, hs2_ng_cam_mark_yaw = true, hs2_ng_cam_mark_cone = true, hs2_ng_cam_mark_hold = true, hs2_reward_mark = true, hs2_reward_mark_cd = true, hs2_reward_hit = true, hs2_reward_help = true, hs2_reward_cap = true, hs2_task_model_size = true, hs2_ng_flash_blind = true, hs2_ng_flash_cd = true, hs2_ng_flash_range = true, hs2_ng_flash_cone = true, hs2_ng_lms = true,
}

for name in pairs(HS2_DEFAULTS or {}) do HS2_AdminConVars[name] = true end
for name in pairs(HS2_DEFAULTS_GEAR or {}) do HS2_AdminConVars[name] = true end

-- цены магазина (hs2_charmenu.lua)
for name in pairs(HS2_PRICE_CVARS) do HS2_AdminConVars[name] = true end



HS2.NetReceive("HS2_AdminCmd", 10, 20, function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end

	local action = net.ReadString()
	local target = net.ReadString()
	local field = net.ReadString()

	if action == "start" then
		HS2.StartRound()
	elseif action == "stop" then
		HS2.StopRound()
	elseif action == "setkiller" then
		HS2.ForceKiller(ply, target)
	elseif action == "revive" then
		HS2.RevivePlayer(ply, target)
	elseif action == "double" then
		HS2.DoubleTroubleOverride = (target == "1")
		HS2.NotifyAdmin(ply, "msg_double", tostring(HS2.DoubleTroubleOverride))
	elseif action == "setkiller2" then
		-- r49: админ выбирает, кто станет ВТОРЫМ киллером в следующем раунде
		if target == "" then
			HS2.ForcedSecondKiller = nil
			HS2.NotifyAdmin(ply, "msg_forced_cleared")
			return
		end
		local targetPly = HS2.FindPlayer(target)
		if not IsValid(targetPly) then
			HS2.NotifyAdmin(ply, "msg_target_not_found")
			return
		end
		HS2.ForcedSecondKiller = targetPly
		HS2.DoubleTroubleOverride = true -- без этого второй киллер не появится
		HS2.NotifyAdmin(ply, "msg_double", "2 killers")
	elseif action == "reset" then
		HS2_ResetStats(ply, target, field)
	elseif action == "give_money" or action == "set_money" then
		local amount = math.floor(tonumber(field) or 0)

		amount = math.Clamp(amount, -1000000000, 1000000000)

		if action == "give_money" and amount == 0 then return end

		local targetPly = player.GetBySteamID64(target)

		if not IsValid(targetPly) then targetPly = HS2.FindPlayer(target) end

		if not IsValid(targetPly) then
			HS2.NotifyAdmin(ply, "msg_target_not_found")
			return
		end

		local p = HS2.GetProfile(targetPly)

		if action == "set_money" then
			p.money = math.max(0, amount)
		else
			p.money = math.max(0, (p.money or 0) + amount)
		end

		local saved=HS2.SaveProfile(targetPly)
		HS2.SyncNW(targetPly)
		if not saved then HS2.SQLNotify(ply); return end
		HS2.NotifyAdmin(ply, "msg_money_given", targetPly:Nick(), amount)
	elseif action == "stamina" then
		local cv=GetConVar("hs2_stamina_enabled")
		cv:SetInt(target=="1" and 1 or 0)
		if not HS2_SetSetting("cv_hs2_stamina_enabled",cv:GetString()) then HS2.SQLNotify(ply) end
		HS2.NotifyAdmin(ply, target == "1" and "msg_stam_on" or "msg_stam_off")
	elseif action == "lms" then
		local cv=GetConVar("hs2_lms_mode")
		cv:SetInt(target=="1" and 1 or 0)
		if not HS2_SetSetting("cv_hs2_lms_mode",cv:GetString()) then HS2.SQLNotify(ply) end
		HS2.NotifyAdmin(ply, target == "1" and "msg_lms_char" or "msg_lms_random")
	elseif action == "lms_force" then
		if target == "auto" then
			HS2.ForcedLMSTrack = nil
			HS2.NotifyAdmin(ply, "msg_lms_auto")
		else
			HS2.ForcedLMSTrack = target
			HS2.NotifyAdmin(ply, "msg_lms_forced", target)
		end
	elseif action == "restrict" then
		if not ply:IsSuperAdmin() then return end

		local c = HS2.FindCosmeticByInput(target)
		local model = c and c.model or target

		if not HS2.SetCosmeticRestrict(model,field~="off") then HS2.SQLNotify(ply); return end

		local all = {}

		for m in pairs(HS2.CosmeticRestrict) do
			table.insert(all, m)
		end

		net.Start("HS2_RestrictedList")
		net.WriteTable(all)
		net.Broadcast()

		HS2.NotifyAdmin(ply, field ~= "off" and "msg_restrict_on" or "msg_restrict_off", c and c.name or model)
	elseif action == "spawn_add" then
		if HS2.Spawns and HS2.Spawns[target] then
			HS2.AddSpawn(ply, target)
		end
	elseif action == "spawn_clear" then
		HS2.ClearSpawns(ply, target)
	elseif action == "task_add" then
		HS2.AddTask(ply)
	elseif action == "task_clear" then
		HS2.ClearTasks(ply)
	elseif action == "stamina_defaults" then
		if not ply:IsSuperAdmin() then return end

		for k in pairs(HS2_DEFAULTS or {}) do HS2_ResetCV(k) end

	elseif action == "defaults_all" then
		if not ply:IsSuperAdmin() then return end
		for k in pairs(HS2_AdminConVars) do HS2_ResetCV(k) end

	elseif action == "set_default" then
		-- field = значение; "" — забыть своё (вернуть встроенное из shared.lua)
		if not ply:IsSuperAdmin() or not HS2_AdminConVars[target] or not GetConVar(target) then return end
		if HS2.RecordBlocked.custom_defaults then HS2.SQLNotify(ply); return end
		if field == "" then
			HS2_CustomDefaults[target] = nil
		elseif tonumber(field) and #field <= 32 then
			HS2_CustomDefaults[target] = field
		else
			return
		end
		if not HS2_SaveDefaults() then HS2.SQLNotify(ply) end

	elseif action == "defaults_save_all" or action == "defaults_clear_all" then
		-- все текущие значения -> свои умолчания / забыть все свои
		if not ply:IsSuperAdmin() then return end
		if HS2.RecordBlocked.custom_defaults then HS2.SQLNotify(ply); return end
		HS2_CustomDefaults = {}
		if action == "defaults_save_all" then
			for k in pairs(HS2_AdminConVars) do
				local cv = GetConVar(k)
				if cv and cv:GetString() ~= cv:GetDefault() then HS2_CustomDefaults[k] = cv:GetString() end
			end
		end
		if not HS2_SaveDefaults() then HS2.SQLNotify(ply) end

	elseif action == "setconvar" then
		if not ply:IsSuperAdmin() then return end
		if not HS2_AdminConVars[target] then return end

		local cv = GetConVar(target)

		if not cv then return end

		cv:SetString(field)
		if not HS2_SetSetting("cv_" .. target, cv:GetString()) then HS2.SQLNotify(ply) end
	end
end)

--[[ HOOKS ]]

hook.Add("Think", "HS2_Think", function()
	if CurTime() < HS2.NextUpdate then return end

	local deltaTime = CurTime() - HS2.LastUpdate

	if deltaTime <= 0 or deltaTime > 0.5 then
		deltaTime = 0.05
	end

	HS2.LastUpdate = CurTime()
	HS2.NextUpdate = CurTime() + 0.05

	if HS2.GetState() ~= HS2.State.ACTIVE then return end

	HS2.CheckWinCondition()

	if GetConVar("hs2_tasks_enabled"):GetBool() then
		for _, t in ipairs(HS2.Tasks) do
			if t.game then
				local g = t.game

				if not IsValid(g.ply) or not g.ply:Alive() or g.ply:Team() ~= TEAM_HS_SURVIVOR or g.ply:GetPos():Distance(t.pos) > 100 or CurTime() > (g.expires or 0) then
					local victim = g.ply
					g.ply = nil
					t.resume, t.game = g, nil

					if IsValid(victim) then
						HS2_TaskSendGame2(victim, t)
					end
				end
			end
		end
	end

	for _, ply in ipairs(player.GetAll()) do
		HS2.UpdateStamina(ply, deltaTime)

		if IsValid(ply) and ply:Alive() then
			if ply:Team() == TEAM_HS_KILLER then
				local pillType = HS2.GetKillerPillType(ply)

				if pillType then
					-- проверяем «сырой» мэппинг пак-а: GetPillEnt после grace-периода мог
					-- возвращать NULL при живом пилле -> пилл переприменялся каждые 1.5 c
					local mapped = isfunction(pk_pills and pk_pills.getMappedEnt) and pk_pills.getMappedEnt(ply) or NULL

					if IsValid(mapped) or IsValid(ply.HS2_PillEnt) then
						ply.HS2_NoPillSince = nil
					else
						ply.HS2_NoPillSince = ply.HS2_NoPillSince or CurTime()

						if CurTime() - ply.HS2_NoPillSince > 3 and (ply.HS2_PillReapplies or 0) < 3 then
							ply.HS2_NoPillSince = nil
							ply.HS2_PillReapplies = (ply.HS2_PillReapplies or 0) + 1

							HS2.ApplyPill(ply, pillType)
						end
					end
				end

			end
		end
	end
end)

hook.Add("PlayerSpawn", "HS2_PillReapplyReset", function(ply)
	ply.HS2_PillReapplies = 0
	ply:SetNWString("HS2_OniMimicChar", "")
end)

hook.Add("PlayerInitialSpawn", "HS2_PlayerInitialSpawn", function(ply)
	ply:SetTeam(TEAM_HS_WAITING)
	ply:SetNW2Bool("HS2_MyersAllowJump", true)
	ply:SetNW2Bool("HS2_MyersAllowCrouch", true)

	ply:SetNWFloat("HS2_Stamina", 0)
	ply:SetNWFloat("HS2_MaxStamina", 0)

	HS2.GetProfile(ply)
	HS2.SyncNW(ply)
	HS2.SyncAppearanceNW(ply)

	local profileAttempts = 0
	local function RetryProfile()
		profileAttempts = profileAttempts + 1
		if not IsValid(ply) then return end
		if not HS2.ProfileKey(ply) then
			if profileAttempts < 15 then timer.Simple(1, RetryProfile) end
			return
		end
		if ply.HS2_ProfilePending then
			HS2.GetProfile(ply)
			HS2.SyncNW(ply)
			HS2.SyncAppearanceNW(ply)
			HS2.SaveProfile(ply)
		end
	end
	timer.Simple(1, RetryProfile)

	ply.HS2_LastFlush = CurTime()

	-- зашёл после старта раунда -> наблюдатель до конца раунда (GM:PlayerSpawn -> HS2.MakeSpectator)
	local late = HS2.GetState() == HS2.State.ACTIVE

	ply.HS2_LateJoin = late or nil

	if late then
		ply:ChatPrint("[HS2] " .. HS2_T(ply, "msg_late_join"))
	end

	timer.Simple(1, function()
		if IsValid(ply) then
			HS2.BroadcastSpawns(ply)
			HS2.BroadcastTasks(ply)

			local all = {}

			for m in pairs(HS2.CosmeticRestrict) do
				table.insert(all, m)
			end

			net.Start("HS2_RestrictedList")
			net.WriteTable(all)
			net.Send(ply)
		end
	end)
end)

hook.Add("PlayerSpawn", "HS2_EditorOff", function(ply)
	ply.HS2_Editor = false
	ply:SetMoveType(MOVETYPE_WALK)
	ply:SetNoDraw(false)
end)

hook.Add("PlayerDisconnected", "HS2_SaveOnLeave", function(ply)
	HS2.RestorePill(ply)
	HS2.FlushPlaytime(ply)
	local sid = HS2.ProfileKey(ply)
	local saved = HS2.SaveProfile(ply)
	if sid and saved==true then HS2.Profiles[sid]=nil end
	if sid and not HS2.Profiles[sid] and HS2_HasPendingProfile(ply.HS2_TempProfile) then
		local pending=HS2.PendingLoads[sid]
		if pending then HS2_MergeProfile(pending.profile,ply.HS2_TempProfile)
		else HS2.PendingLoads[sid]={profile=ply.HS2_TempProfile,aliases=HS2.ProfileAliases(ply)} end
	end
	if not sid and HS2_HasPendingProfile(ply.HS2_TempProfile) then
		HS2.SQLError("disconnect","temporary progress without authenticated SteamID: "..ply:Nick())
	end
	ply.HS2_TempProfile = nil
	ply.HS2_ProfilePending = nil
end)

-- кто из киллеров стоит за энтити: сам игрок, его пилл, кукла пилла (ребёнок) или снаряд (владелец)
local function KillerFromEnt(ent, depth)
	if not IsValid(ent) then return nil end

	if ent:IsPlayer() then
		return ent:Team() == TEAM_HS_KILLER and ent or nil
	end

	if isfunction(ent.GetPillUser) then
		local user = ent:GetPillUser()
		return (IsValid(user) and user:Team() == TEAM_HS_KILLER) and user or nil
	end

	depth = depth or 0
	if depth >= 2 then return nil end

	return KillerFromEnt(ent:GetParent(), depth + 1) or KillerFromEnt(ent:GetOwner(), depth + 1)
end

--[[ r28: в активном раунде полёт запрещён всем, включая админов:
     это ломало баланс и конфликтовало с клавишами способностей. ]]
function GM:PlayerNoClip(ply, wants)
	if HS2.GetState() == HS2.State.ACTIVE and IsValid(ply)
		and (ply:Team() == TEAM_HS_SURVIVOR or ply:Team() == TEAM_HS_KILLER) then
		return false
	end
	return self.BaseClass.PlayerNoClip(self, ply, wants)
end

--[[ r31: у Майерса скорость постоянно сбрасывалась обратно (пилл/спавн/пак).
     Держим базовые значения: поднимаем, если стало ниже, но не мешаем ускорениям. ]]
timer.Create("HS2_MyersSpeedKeeper", 1, 0, function()
	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply:Alive() and ply:Team() == TEAM_HS_KILLER
			and ply:GetNWString("HS2_CharID", "") == "Michael_Myers" then
			if ply:GetRunSpeed() < HS2_KmhToU(34) then ply:SetRunSpeed(HS2_KmhToU(34)) end
			if ply:GetWalkSpeed() < HS2_KmhToU(10) then ply:SetWalkSpeed(HS2_KmhToU(10)) end
			if ply:GetJumpPower() < 320 then ply:SetJumpPower(320) end
		end
	end
end)

function HS2_AccountSurvivorDeath(victim, killer)
	if HS2.GetState() ~= HS2.State.ACTIVE or not IsValid(victim) or not victim:IsPlayer() or victim:Team() ~= TEAM_HS_SURVIVOR then return end
	local vp = HS2.GetProfile(victim)
	vp.deaths = vp.deaths + 1
	HS2.SaveProfile(victim)

	if IsValid(killer) then
		local kp = HS2.GetProfile(killer)
		kp.kills = kp.kills + 1
		HS2.GiveRewards(killer, 10, 15, HS2.GetKillerCharID(kp))
		HS2.SaveProfile(killer)

		if isfunction(HS2_BonBloodEcho) then HS2_BonBloodEcho(killer) end

		local add = math.floor(GetConVar("hs2_kill_time"):GetFloat() + 0.5)
		local dtNow = HS2.IsDoubleTrouble and HS2.IsDoubleTrouble()
		if add > 0 and not HS2.IsLMSActive() and not dtNow then
			HS2.AddRoundTime(add, "msg_time_plus", add)
		end
	end
end

hook.Add("PlayerDeath", "HS2_PlayerDeath", function(victim, inflictor, attacker)
	if HS2.GetState() ~= HS2.State.ACTIVE then return end

	if IsValid(victim) and victim:IsPlayer() then
		victim.HS2_Dead = true
	end

	if IsValid(victim) and victim:IsPlayer() and victim:Team() == TEAM_HS_SURVIVOR then
		local killer = KillerFromEnt(attacker) or KillerFromEnt(inflictor) or victim.HS2_KillCredit
		victim.HS2_KillCredit = nil
		if not victim.HS2_KillAccounted then HS2_AccountSurvivorDeath(victim, killer) end
		victim.HS2_KillAccounted = nil
	end

	timer.Simple(0.1, function()
		HS2.CheckWinCondition()
	end)
end)

--[[ r51: ХИТБОКСЫ. Когда киллер попадает по выжившему, всем клиентам уходит
     короткое сообщение: они подсвечивают оба хитбокса ещё секунду — видно, куда
     именно пришёлся удар. Сама отрисовка — в hs2_killerhud.lua. ]]
util.AddNetworkString("HS2_HitboxFX")
util.AddNetworkString("HS2_DamageFX")

hook.Add("PlayerHurt", "HS2_HitboxFX", function(target, attacker, healthRemaining, damageTaken)
	if not IsValid(target) or target:GetObserverMode() ~= OBS_MODE_NONE then return end
	if target:Team() ~= TEAM_HS_SURVIVOR then return end
	if not IsValid(attacker) or not attacker:IsPlayer() or attacker == target or attacker:Team() ~= TEAM_HS_KILLER then return end
	if (damageTaken or 0) <= 0 then return end
	if HS2_MarkActiveVolumeHit then HS2_MarkActiveVolumeHit(attacker,target) end

	local volume=attacker.HS2_LastAttackVolume
	if not volume or volume.untilTime<=CurTime() then
		local weapon=attacker:GetActiveWeapon()
		if IsValid(weapon) and isfunction(weapon.GetMeleeVolume) then volume=weapon:GetMeleeVolume()
		elseif isfunction(HS2_MeleeVolume) then volume=HS2_MeleeVolume(attacker) end
	end
	if volume and HS2_SendAttackVolume then HS2_SendAttackVolume(attacker,volume,1) end

	net.Start("HS2_HitboxFX")
	net.WriteEntity(attacker)
	net.WriteEntity(target)
	net.Send(attacker)

	net.Start("HS2_DamageFX")
	net.WriteVector(attacker:GetPos())
	net.WriteFloat(damageTaken)
	net.Send(target)
end)

hook.Add("DoPlayerDeath", "HS2_DoPlayerDeath", function(ply)
	if HS2.GetState() ~= HS2.State.ACTIVE then return end

	timer.Simple(0.1, function()
		HS2.CheckWinCondition()
	end)
end)

hook.Add("EntityTakeDamage", "HS2_BlockKillerDamage", function(target, dmginfo)
	-- единая защита: мёртвые/наблюдатели/не-участники НЕ получают урон ни от чего (в т.ч. от пиллов)
	if IsValid(target) and target:IsPlayer() then
		local t = target:Team()

		if not target:Alive() or target:GetObserverMode() ~= OBS_MODE_NONE
			or t == TEAM_SPECTATOR
			or (HS2.GetState() == HS2.State.ACTIVE and t ~= TEAM_HS_SURVIVOR and t ~= TEAM_HS_KILLER) then
			return true
		end
	end

	if HS2.GetState() ~= HS2.State.ACTIVE then return end

	if IsValid(target) and target:IsPlayer() and target:Team() == TEAM_HS_KILLER then
		if HS2_KitKillerOf then
			local attacker = HS2_KitKillerOf(dmginfo:GetAttacker()) or HS2_KitKillerOf(dmginfo:GetInflictor())
			if IsValid(attacker) and attacker ~= target then target.HS2_KillerFriendlyFireAt = CurTime() end
		end
		dmginfo:SetDamage(0)
		dmginfo:SetDamageForce(vector_origin)
		return true
	end
end)

--[[ DYNAMIC ROUND TIME ]]

function HS2.AddRoundTime(seconds, key, ...)
	if HS2.GetState() ~= HS2.State.ACTIVE then return end
	if HS2.IsLMSActive() then return end
	-- r48: в Double Trouble таймер раунда не уменьшается ничем (задания, штрафы)
	if (seconds or 0) < 0 and HS2.IsDoubleTrouble and HS2.IsDoubleTrouble() then return end

	local cur = GetGlobalFloat("HS2_EndTime", 0)

	if cur <= 0 then return end

	SetGlobalFloat("HS2_EndTime", math.max(CurTime() + 5, cur + seconds))

	HS2.NotifyCenter(key, ...)
end

--[[ TASK MINIGAMES 1: code from paper ]]

function HS2_RandCode()
	return string.format("%05d", math.random(0, 99999))
end

function HS2_CompleteTask(t, ply)
	if t.done then return end -- одна награда за задание (защита от двойного ответа)
	t.done = true
	t.progress = 0
	t.game, t.resume = nil, nil

	HS2.BroadcastTasks()
	-- глобальное изменение: задания больше не вычитают время из таймера (minus убран)

	if IsValid(ply) then
		local p = HS2.GetProfile(ply)
		ply.HS2_TaskCompletions = (ply.HS2_TaskCompletions or 0) + 1
		local early = ply.HS2_TaskCompletions <= 2
		local configuredMoney = GetConVar("hs2_task_money"):GetInt()
		local configuredMalice = GetConVar("hs2_task_malice"):GetFloat()
		local money = math.min(configuredMoney, early and 60 or 15)
		local malice = early and math.min(configuredMalice, 0.1) or 0
		local xp = early and 10 or 0

		p.money = p.money + money
		p.malice = p.malice + malice
		if xp > 0 then HS2.AddCharXP(p, p.equipped.survivor or HS2.CHAR_SURVIVOR, xp) end

		HS2.SaveProfile(ply)
		HS2.SyncNW(ply)

		local rewards = {
			{ text = HS2_T(ply, "reward_money", money), r = 255, g = 215, b = 0 },
		}
		if malice > 0 then rewards[#rewards + 1] = { text = HS2_T(ply, "msg_task_malice", malice), r = 255, g = 120, b = 120 } end
		if xp > 0 then rewards[#rewards + 1] = { text = "XP +" .. xp, r = 150, g = 220, b = 255 } end

		net.Start("HS2_Reward")
		net.WriteTable(rewards)
		net.Send(ply)
	end
end

--[[ TASK MINIGAMES ]]
-- Сервер генерирует всю игру сразу и шлёт её клиенту (HS2_TaskGame2: тип, данные, шаг).
-- Клиент играет без задержки и шлёт каждое действие (Int32, HS2_TaskGame2Answer), сервер
-- применяет те же правила к своей копии (net — надёжный и упорядоченный, копии не расходятся).
-- Ушёл от точки или закрыл окно — прогресс остаётся в t.resume, E продолжает с того же места.
local TASK_IDLE = 30
local SWITCH_N = 5
local WIRE_N = 6

local function Shuffled(n)
	local o = {}
	for i = 1, n do o[i] = i end
	for i = n, 2, -1 do
		local j = math.random(i)
		o[i], o[j] = o[j], o[i]
	end
	return o
end

local function Steps(ttype)
	return HS2_TASK_STEPS[ttype] or 3
end

local function Rounds(ttype)
	return HS2_TASK_ROUNDS[ttype] or 1
end

local GEN = {}

function GEN.code(n)
	local codes = {}
	for i = 1, n do codes[i] = HS2_RandCode() end
	return { codes = codes }
end

-- «Частота»: ручкой совместить свою волну с эталонной (цель 0..1000, допуск TUNE_TOL)
function GEN.tune(n)
	local t = {}
	for i = 1, n do t[i] = math.random(80, 920) end
	return { t = t }
end

function GEN.calib(n)
	local z = {}
	for i = 1, n * Rounds("calib") do
		z[i] = { c = math.random(40, 320), w = math.max(32, 48 - (i - 1)), sp = math.min(300, 160 + (i - 1) * 10) }
	end
	return { z = z, round = 1 }
end

function GEN.wires()
	local boards = {}
	for i = 1, Rounds("wires") do
		boards[i] = { plugs = Shuffled(WIRE_N), con = {} }
	end
	return { boards = boards, round = 1 }
end

-- «Цифры»: 6 раскладок 1..9; ошибка — следующая раскладка и счёт с 1
function GEN.order()
	local lay = {}
	for i = 1, 6 do lay[i] = Shuffled(9) end
	return { lay = lay, li = 1, round = 1 }
end

-- «Рубильники»: n щитков, у каждого целевая схема и стартовое положение (2-3 рычага не так)
function GEN.switches(n)
	local boards = {}
	for b = 1, n do
		local tg, st = {}, {}
		for i = 1, SWITCH_N do
			tg[i] = math.random(0, 1) == 1
			st[i] = tg[i]
		end
		local idx = Shuffled(SWITCH_N)
		for i = 1, math.random(2, 3) do st[idx[i]] = not st[idx[i]] end
		boards[b] = { t = tg, s = st }
	end
	return { boards = boards }
end

-- одно действие игрока; возвращает true, если шаг засчитан
local ACT = {}

function ACT.code(g, v)
	return v == tonumber(g.d.codes[g.step])
end

function ACT.tune(g, v)
	return v >= 0 and v <= 1000 and math.abs(v - g.d.t[g.step]) <= HS2_TUNE_TOL
end

function ACT.calib(g, v)
	local index = ((g.d.round or 1) - 1) * Steps("calib") + g.step
	local z = g.d.z[index]
	return v >= 0 and v < 3600 and math.abs(math.AngleDifference(v / 10, z.c)) <= z.w / 2 + 5
end

function ACT.wires(g, v)
	local bd = g.d.boards[g.d.round]
	if v == 0 then
		if g.step ~= Steps("wires") then return false end
		for i = 1, WIRE_N do
			if not bd.con[i] then return false end
		end
		return true
	end
	local left, j = math.floor(v / 8), v % 8
	if left < 1 or left > WIRE_N or j < 1 or j > WIRE_N or bd.con[left] or bd.plugs[j] ~= left then return false end
	bd.con[left] = true
	return true
end

function ACT.order(g, v)
	if v < g.step or v > 9 then return false end
	if v == g.step then return true end
	g.step = 0 -- ошибка сбрасывает только текущий этап
	g.d.li = g.d.li % #g.d.lay + 1
	return false
end

function ACT.switches(g, v)
	local bd = g.d.boards[g.step]
	if v >= 1 and v <= SWITCH_N then
		bd.s[v] = not bd.s[v]
		return false
	end
	if v ~= 0 then return false end
	for i = 1, SWITCH_N do
		if bd.s[i] ~= bd.t[i] then return false end
	end
	return true
end

function HS2_TaskSendGame2(ply, t)
	local g = t.game

	net.Start("HS2_TaskGame2")
	net.WriteString(g and g.type or "close")
	net.WriteTable(g and g.d or {})
	net.WriteUInt(g and math.max(g.step, 1) or 0, 8)
	net.Send(ply)
end

local function HS2_TaskCancelChannel(ply)
	local channel = ply.HS2_TaskChannel
	if not channel then return end
	if istable(channel.task) and channel.task.channelPly == ply then
		channel.task.channelPly = nil
		channel.task.channelUntil = nil
	end
	ply.HS2_TaskChannel = nil
	ply:SetNWFloat("HS2_TaskChannelUntil", 0)
	ply:SetNWFloat("HS2_RootUntil", channel.rootUntil or 0)
end

function HS2_TaskStartGame(ply, t)
	HS2_TaskCancelChannel(ply)
	local ttype = t.type or "code"
	if not GEN[ttype] then ttype = "code" end

	local g = t.game or t.resume
	if not g or g.type ~= ttype then
		g = { type = ttype, d = GEN[ttype](Steps(ttype)), step = 1 }
	end
	g.d.difficulty = t.difficulty or "medium"
	g.d.targetTime = t.targetTime or 25

	t.resume = nil
	g.ply = ply
	g.expires = CurTime() + TASK_IDLE
	t.game = g

	HS2_TaskSendGame2(ply, t)
end

hook.Add("KeyPress", "HS2_TaskStart", function(ply, key)
	if key ~= IN_USE then return end
	if HS2.GetState() ~= HS2.State.ACTIVE then return end
	if not GetConVar("hs2_tasks_enabled"):GetBool() then return end
	if (HS2.RoundLockUntil or 0) > CurTime() then return end
	if not HS2_IsLivingParticipant(ply, TEAM_HS_SURVIVOR) then return end

	for _, t in ipairs(HS2.Tasks) do
		if not t.done and ply:GetPos():Distance(t.pos) <= 80 then
			if ply.HS2_TaskChannel then return end
			if not t.game or t.game.ply == ply or not IsValid(t.game.ply) then
				local now = CurTime()
				local hold = math.Clamp(GetConVar("hs2_task_hold"):GetFloat(), 0.1, 0.5)
				local channel = { task = t, expires = now + hold, pos = ply:GetPos(), rootUntil = ply:GetNWFloat("HS2_RootUntil", 0) }
				ply.HS2_TaskChannel = channel
				t.channelPly, t.channelUntil = ply, channel.expires
				ply:SetNWFloat("HS2_RootUntil", channel.expires)
				ply:SetNWFloat("HS2_TaskChannelUntil", channel.expires)
				timer.Simple(hold, function()
					if ply.HS2_TaskChannel ~= channel then return end
					local valid = HS2_IsLivingParticipant(ply, TEAM_HS_SURVIVOR)
						and HS2.GetState() == HS2.State.ACTIVE and ply:GetPos():Distance(t.pos) <= 80
					HS2_TaskCancelChannel(ply)
					if valid and not t.done then HS2_TaskStartGame(ply, t) end
				end)
			end

			return
		end
	end
end)

hook.Add("KeyPress", "HS2_TaskChannelCancel", function(ply, key)
	if ply.HS2_TaskChannel and (key == IN_FORWARD or key == IN_BACK or key == IN_MOVELEFT or key == IN_MOVERIGHT or key == IN_JUMP) then
		HS2_TaskCancelChannel(ply)
	end
end)

hook.Add("EntityTakeDamage", "HS2_TaskChannelDamage", function(target)
	if IsValid(target) and target:IsPlayer() then HS2_TaskCancelChannel(target) end
end)

timer.Create("HS2_TaskChannelTick", 0.1, 0, function()
	for _, ply in ipairs(player.GetAll()) do
		local channel = ply.HS2_TaskChannel
		if channel and (not ply:Alive() or not ply:OnGround() or ply:GetPos():Distance(channel.pos) > 12
			or not istable(channel.task) or HS2.GetState() ~= HS2.State.ACTIVE) then
			HS2_TaskCancelChannel(ply)
		end
	end
end)

HS2.NetReceive("HS2_TaskGame2Answer", 10, 20, function(len, ply)
	if len ~= 32 or not IsValid(ply) then return end
	local value = net.ReadInt(32)

	for _, t in ipairs(HS2.Tasks) do
		local g = t.game

		if g and g.ply == ply and not t.done then
			if value == -1 then
				-- окно закрыто: прогресс сохраняем
				g.ply = nil
				t.resume, t.game = g, nil
				return
			end

			if not HS2_IsLivingParticipant(ply, TEAM_HS_SURVIVOR) or HS2.GetState() ~= HS2.State.ACTIVE then return end
			if ply:GetPos():DistToSqr(t.pos) > 100 * 100 or (HS2.RoundLockUntil or 0) > CurTime() then return end
			g.expires = CurTime() + TASK_IDLE

			if ACT[g.type](g, value) or g.step == 0 then
				g.step = g.step + 1

				if g.step > Steps(g.type) then
					local round = g.d.round or 1
					if round < Rounds(g.type) then
						g.d.round, g.step = round + 1, 1
						if g.type == "order" then g.d.li = g.d.li % #g.d.lay + 1 end
					else
						HS2_CompleteTask(t, ply)
						HS2_TaskSendGame2(ply, t)
					end
				end
			end

			return
		end
	end
end)

--[[ CHASE SYSTEM (server) ]]

local function HS2_HasLOS(killer, surv, cache)
	if cache then
		local row = cache[killer]
		if row and row[surv] ~= nil then return row[surv] end
	end
	local pill = HS2.GetPillEnt(killer)

	local startPos = IsValid(pill) and (pill:GetPos() + Vector(0, 0, 20)) or (killer:GetPos() + Vector(0, 0, 60))
	local endPos = surv:GetPos() + Vector(0, 0, 60)

	local filter = { killer, surv }

	if IsValid(pill) then
		table.insert(filter, pill)
	end

	local tr = util.TraceLine({
		start = startPos,
		endpos = endPos,
		mask = MASK_SOLID,
		filter = filter
	})
	local visible = not tr.Hit
	if cache then
		cache[killer] = cache[killer] or {}
		cache[killer][surv] = visible
	end
	return visible
end

-- r21: hidden killers never start chase music or proximity layers.
local PILL_CONCEALED = {
	function(ply, pill) return pill:GetNWBool("OniShapeshifted", false) end,
	function(ply) return ply.isInvisible == true end,
	function(ply) return ply._isSilent == true end,
	function(ply, pill) return pill.iscloaked == true or pill:GetNWBool("HerobrineCloaked", false) end,
	function(ply, pill)
		return pill:GetNWBool("EnterPortal_redrawn", false)
			or pill:GetNWInt("exitportal_redrawn", 0) >= CurTime()
			or pill:GetNWInt("FadingIn_redrawn_gen", 0) >= CurTime()
	end,
	function(ply, pill)
		return pill:GetNWBool("locust_indomain_gen", false)
			or ply:GetNWInt("Going2Domain", 0) >= CurTime()
			or ply:GetNWInt("FadingOut_locus_gen", 0) >= CurTime()
	end,
}

function HS2.IsKillerConcealed(ply)
	local pill = HS2.GetPillEnt(ply)
	if not IsValid(pill) then return false end

	for _, f in ipairs(PILL_CONCEALED) do
		if f(ply, pill) then return true end
	end

	return false
end

local function HS2_ChasePhase(killer, survivors, r1, r2, r3, r4, zMax, hyst, losCache)
	local best = 0
	local myPos = killer:GetPos()

	for _, surv in ipairs(survivors) do
		if IsValid(surv) and surv:Alive() then
			local d = surv:GetPos() - myPos

			if math.abs(d.z) <= zMax then
				local horiz = math.sqrt(d.x * d.x + d.y * d.y)
				local ph = 0

				-- погоня стартует на r4 (600) и держится до r4 + hysteresis (900)
				killer.HS2_ChaseOnK = killer.HS2_ChaseOnK or {}
				local on = killer.HS2_ChaseOnK[surv] == true

				if not on and horiz <= r4 and HS2_HasLOS(killer, surv, losCache) then
					on = true
				elseif on and horiz > r4 + hyst then
					on = false
				end

				killer.HS2_ChaseOnK[surv] = on

				if on then
					ph = 4
				elseif horiz <= r3 then
					ph = 3
				elseif horiz <= r2 then
					ph = 2
				elseif horiz <= r1 then
					ph = 1
				end

				if ph > best then best = ph end
			end
		end
	end

	return best
end

-- киллер сейчас в погоне хотя бы с одним выжившим (для ограничений способностей пиллов)
function HS2.KillerInChase(ply)
	if not IsValid(ply) then return false end

	if istable(ply.HS2_ChaseOnK) then
		for surv, on in pairs(ply.HS2_ChaseOnK) do
			if on and IsValid(surv) and surv:Alive() and surv:Team() == TEAM_HS_SURVIVOR then return true end
		end
	end

	if GetConVar("hs2_chase_enabled"):GetBool() then return false end

	-- музыка погони выключена: «погоня» = выживший в радиусе r4 и на допустимой высоте
	local r4 = GetConVar("hs2_chase_radius4"):GetFloat()
	local zMax = GetConVar("hs2_chase_z"):GetFloat()
	local myPos = ply:GetPos()

	for _, s in ipairs(player.GetAll()) do
		if s:Alive() and s:Team() == TEAM_HS_SURVIVOR then
			local d = s:GetPos() - myPos
			if math.abs(d.z) <= zMax and d.x * d.x + d.y * d.y <= r4 * r4 then return true end
		end
	end

	return false
end

timer.Create("HS2_ChaseTick", 0.3, 0, function()
	if not GetConVar("hs2_chase_enabled"):GetBool() then return end

	local active = HS2.GetState() == HS2.State.ACTIVE and not HS2.IsLMSActive()
	local r1 = GetConVar("hs2_chase_radius1"):GetFloat()
	local r2 = GetConVar("hs2_chase_radius2"):GetFloat()
	local r3 = GetConVar("hs2_chase_radius3"):GetFloat()
	local r4 = GetConVar("hs2_chase_radius4"):GetFloat()
	local zMax = GetConVar("hs2_chase_z"):GetFloat()
	local hyst = GetConVar("hs2_chase_hysteresis"):GetFloat()
	local players = player.GetAll()
	local killers, survivors = {}, {}
	for _, ply in ipairs(players) do
		if IsValid(ply) and ply:Alive() then
			if ply:Team() == TEAM_HS_KILLER then killers[#killers + 1] = ply
			elseif ply:Team() == TEAM_HS_SURVIVOR then survivors[#survivors + 1] = ply end
		end
	end

	-- слои киллера: ближайший выживший (Z и LOS 4->3 внутри HS2_ChasePhase)
	local chase, concealed, losCache = {}, {}, {}

	-- вне активного раунда сбрасываем все «залипшие» состояния погони,
	-- чтобы новый раунд начинался с начальной стадии
	if not active then
		for _, p in ipairs(players) do
			p.HS2_ChaseOnK = nil
			p.HS2_ChaseOnS = nil
		end
	end

	for _, ply in ipairs(killers) do
		if active and HS2.IsKillerConcealed(ply) then
			-- скрытый киллер: стадии сбрасываются, после выхода из личины погоня начнётся заново
			concealed[ply] = true
			ply.HS2_ChaseOnK = nil
			chase[ply] = 0
		else
			chase[ply] = active and HS2_ChasePhase(ply, survivors, r1, r2, r3, r4, zMax, hyst, losCache) or 0
		end
	end

	for _, listener in ipairs(players) do
		local phase = 0
		local charID = ""

		if active and IsValid(listener) and listener:Alive() then
			if listener:Team() == TEAM_HS_KILLER then
				local cfg = HS2_CHASE_TRACKS[listener.HS2_CharID or ""]

				if (not cfg or not cfg.hear or cfg.hear.killer ~= false) then
					phase = chase[listener] or 0
					charID = phase > 0 and (listener.HS2_CharID or "") or ""
				end
			elseif listener:Team() == TEAM_HS_SURVIVOR then
				local bestPh, bestChar = 0, ""

				for _, killer in ipairs(killers) do
					if concealed[killer] and listener.HS2_ChaseOnS then listener.HS2_ChaseOnS[killer] = nil end

					if not concealed[killer] then
						local cfg = HS2_CHASE_TRACKS[killer.HS2_CharID or ""]

						if (not cfg or not cfg.hear or cfg.hear.chased ~= false) then
							local d = killer:GetPos() - listener:GetPos()
							local horiz = math.sqrt(d.x * d.x + d.y * d.y)

							if math.abs(d.z) > zMax then horiz = math.huge end

							listener.HS2_ChaseOnS = listener.HS2_ChaseOnS or {}
							local on = listener.HS2_ChaseOnS[killer] == true

							-- вход в погоню: <= r4 и киллер виден; дальше стены не важны до r4 + hysteresis
							if not on and horiz <= r4 and HS2_HasLOS(killer, listener, losCache) then
								on = true
							elseif on and horiz > r4 + hyst then
								on = false
							end

							listener.HS2_ChaseOnS[killer] = on

							local ph = 0

							if on then
								ph = 4
							elseif horiz <= r3 then
								ph = 3
							elseif horiz <= r2 then
								ph = 2
							elseif horiz <= r1 then
								ph = 1
							end

							if ph > bestPh then
								bestPh = ph
								bestChar = killer.HS2_CharID or ""
							end
						end
					end
				end

				phase = bestPh
				charID = bestChar
			end
		end

		if listener.HS2_LastChaseLvl ~= phase or listener.HS2_LastChaseChar ~= charID then
			listener.HS2_LastChaseLvl = phase
			listener.HS2_LastChaseChar = charID

			net.Start("HS2_Chase")
			net.WriteUInt(phase, 3)
			net.WriteString(charID)
			net.Send(listener)
		end
	end
end)

--[[ RESOURCE ]]

local function HS2_AddMusic(f)
	if not f or f == "" then return end

	if file.Exists("sound/hs2/" .. f, "GAME") then
		resource.AddFile("sound/hs2/" .. f)
		return
	end

	local gm = "gamemodes/hideandseek2/"

	if file.Exists(gm .. f, "GAME") then
		resource.AddFile(gm .. f)
	end
end

for _, track in ipairs(HS2_LMS_TRACKS) do
	HS2_AddMusic(track.file)
end

for id, track in pairs(HS2_CHASE_TRACKS) do
	if istable(track.layers) then
		for _, f in ipairs(track.layers) do
			HS2_AddMusic(f)
		end

		HS2_AddMusic(track.chase)
	elseif istable(track.files) then
		for _, f in ipairs(track.files) do
			HS2_AddMusic(f)
		end
	else
		HS2_AddMusic(track.file)
	end
end

local function HS2_AddMaterials(path)
	local files, dirs = file.Find(path .. "*", "GAME")
	for _, f in ipairs(files or {}) do
		resource.AddFile(path .. f)
	end
	for _, d in ipairs(dirs or {}) do
		HS2_AddMaterials(path .. d .. "/")
	end
end

HS2_AddMaterials("materials/hs2/")
HS2_AddMaterials("sound/hs2/ui/")
HS2_AddMaterials("sound/hs2/fx/")
HS2_AddMaterials("sound/hs2/intro/")
HS2_AddMaterials("sound/hs2/angel/")
HS2_AddMaterials("sound/hs2/luck/")
HS2_AddMaterials("sound/hs2/trap/")
HS2_AddMaterials("sound/hs2/nightguard/")
-- шрифт режима: HS2 Pangolin (Pangolin, SIL OFL 1.1), только свои файлы, а не все шрифты всех аддонов
resource.AddFile("resource/fonts/HS2Pangolin-Regular.ttf")
-- шрифты LMS-треков (Google Fonts, SIL OFL 1.1): у каждого трека свой, все с кириллицей и латиницей
resource.AddFile("resource/fonts/RubikGlitch-Regular.ttf")
resource.AddFile("resource/fonts/MarckScript-Regular.ttf")
resource.AddFile("resource/fonts/RussoOne-Regular.ttf")
resource.AddFile("resource/fonts/YesevaOne-Regular.ttf")
resource.AddFile("resource/fonts/RuslanDisplay-Regular.ttf")
resource.AddFile("resource/fonts/Play-Regular.ttf")
resource.AddFile("resource/fonts/BalsamiqSans-Bold.ttf")
resource.AddFile("resource/fonts/RubikPixels-Regular.ttf")
resource.AddFile("resource/fonts/PressStart2P-Regular.ttf")
resource.AddFile("resource/fonts/Oi-Regular.ttf")
resource.AddFile("resource/fonts/PTM55FT.ttf")
resource.AddFile("resource/fonts/RubikMonoOne-Regular.ttf")
resource.AddFile("resource/fonts/RubikDistressed-Regular.ttf")
resource.AddFile("resource/fonts/StalinistOne-Regular.ttf")
resource.AddFile("resource/fonts/Pacifico-Regular.ttf")
resource.AddFile("resource/fonts/RubikBubbles-Regular.ttf")
resource.AddFile("resource/fonts/OldStandard-Regular.ttf")
resource.AddFile("resource/fonts/RubikWetPaint-Regular.ttf")
resource.AddFile("resource/fonts/BadScript-Regular.ttf")
resource.AddFile("resource/fonts/Kurale-Regular.ttf")
resource.AddFile("resource/fonts/Forum-Regular.ttf")
resource.AddFile("resource/fonts/AmaticSC-Bold.ttf")
resource.AddFile("resource/fonts/RubikBurned-Regular.ttf")
resource.AddFile("resource/fonts/Neucha.ttf")
-- арт Forsaken HUD (референсы пользователя)
for _, f in ipairs({ "ring", "claw", "k0", "k1", "k2", "k3", "s0", "s1", "s2" }) do
	resource.AddFile("materials/hs2/forsaken/" .. f .. ".png")
	resource.AddFile("materials/hs2/forsaken/" .. f .. ".vmt")
end
-- музыка титульного экрана при входе (hs2_welcome.lua; файл меняется в hs2_welcome_config.lua)
resource.AddFile("sound/hs2/music/ambient/ambient_loop.mp3")
resource.AddFile("sound/hs2_menu/normal.ogg")
resource.AddFile("sound/hs2_menu/halloween.ogg")
resource.AddFile("sound/hs2_menu/gloom.ogg")
resource.AddFile("sound/hs2_menu/gloom.wav")

--[[ COMMANDS ]]

local function HS2_CanUseAdminCommand(ply)
	if not IsValid(ply) then
		return true
	end

	return ply:IsAdmin()
end

concommand.Add("hs2_force_start", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	HS2.StartRound()
end)

concommand.Add("hs2_force_stop", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	HS2.StopRound()
end)

concommand.Add("hs2_force_setkiller", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	HS2.ForceKiller(ply, table.concat(args, " "))
end)

concommand.Add("hs2_force_double", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	HS2.DoubleTroubleOverride = (tonumber(args[1]) or 1) == 1

	HS2.NotifyAdmin(ply, "msg_double", tostring(HS2.DoubleTroubleOverride))
end)

concommand.Add("hs2_reset_stats", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	HS2_ResetStats(ply, args[1], args[2])
end)

concommand.Add("hs2_revive", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	HS2.RevivePlayer(ply, table.concat(args, " "))
end)

concommand.Add("hs2_spawn_add", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	local t = args[1] or ""

	if not HS2.Spawns[t] then
		HS2.NotifyAdmin(ply, "msg_spawn_types")
		return
	end

	HS2.AddSpawn(ply, t)
end)

concommand.Add("hs2_spawn_clear", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	HS2.ClearSpawns(ply, args[1] or "all")
end)

concommand.Add("hs2_spawn_editor", function(ply, cmd, args)
	if not HS2_CanUseAdminCommand(ply) then return end

	HS2.ToggleEditor(ply)
end)

-- Per-player запрет прыжка: клиент шлёт RunConsoleCommand("hns_fdj", 0/1)
concommand.Add("hns_fdj", function(ply, cmd, args)
	if not IsValid(ply) then return end

	local val = tonumber(args and args[1]) or 0

	ply:SetNWBool("hns_fdj", val == 1)
end)

--[[ COLLISION, USE, FLASHLIGHT, RAGDOLL ]]

HS2_PillSet = {}

hook.Add("Think", "HS2_PillSetCache", function()
	local set = {}

	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply:Team() == TEAM_HS_KILLER then
			local pill = HS2.GetPillEnt(ply)

			if IsValid(pill) then
				set[pill] = true
			end
		end
	end

	HS2_PillSet = set
end)

local function HS2_NoCollide(a, b)
	if not IsValid(a) or not IsValid(b) then return false end

	local aP = a:IsPlayer()
	local bP = b:IsPlayer()

	if aP and bP then return false end
	if a:GetClass() == "prop_ragdoll" or b:GetClass() == "prop_ragdoll" then return false end
	if aP and HS2_PillSet[b] then return false end
	if bP and HS2_PillSet[a] then return false end
	if HS2_PillSet[a] and HS2_PillSet[b] then return false end

	return true
end

hook.Add("ShouldCollide", "HS2_NoPlayerCollide", HS2_NoCollide)

function GM:ShouldCollide(a, b)
	return HS2_NoCollide(a, b)
end

CreateConVar("hs2_no_player_collision", "1", { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "1 = players pass through each other fully, 0 = engine default avoidance")

--[[ RAGDOLLS: не сталкиваются с игроками и пропами, но лежат на полу (DEBRIS = только мир).
     SetNotSolid здесь нельзя: физика тела отключается и оно проваливается сквозь карту,
     поэтому трупы (например, у Withered Bon) исчезали и их нельзя было поднять ]]
local function HS2_RagdollDebris(e)
	if IsValid(e) and (e:GetClass() == "prop_ragdoll" or e:IsRagdoll()) and e:GetCollisionGroup() ~= COLLISION_GROUP_WORLD then
		e:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
	end
end

hook.Add("OnEntityCreated", "HS2_RagdollNoCollide", function(ent)
	if not IsValid(ent) or not (ent:GetClass() == "prop_ragdoll" or ent:IsRagdoll()) then return end
	HS2_RagdollDebris(ent)
	timer.Simple(0, function() HS2_RagdollDebris(ent) end) -- после Spawn группа могла сброситься
end)

timer.Simple(2, function()
	for _, e in ipairs(ents.FindByClass("prop_ragdoll")) do HS2_RagdollDebris(e) end
end)

--[[ r24: ТРУПЫ ПОСЛЕ РАУНДА. Через hs2_corpse_cleanup_delay секунд после конца раунда (и ещё раз
     в начале следующего) убираются все тела: серверные ragdoll'ы (кроме поставленных картой
     и прицепленных к другим объектам) и клиентские ragdoll'ы у всех игроков — чтобы не грузить
     сервер. hs2_corpse_cleanup 0 — как раньше (убираются только тела Withered Bon в начале раунда). ]]
CreateConVar("hs2_corpse_cleanup", "1", { FCVAR_ARCHIVE }, "1 = remove all corpses after the round")
CreateConVar("hs2_corpse_cleanup_delay", "5", { FCVAR_ARCHIVE }, "Seconds after the round ends before all corpses are removed")
util.AddNetworkString("HS2_ClearCorpses")

function HS2_ClearCorpses()
	local n = 0
	for _, e in ipairs(ents.GetAll()) do
		if IsValid(e) and not e:IsPlayer() and not e:CreatedByMap() and not e.HS2_KeepBody then
			local cls = e:GetClass()
			if (cls == "prop_ragdoll" or cls == "hl2mp_ragdoll" or e:IsRagdoll()) and not IsValid(e:GetParent()) then
				e:Remove()
				n = n + 1
			end
		end
	end
	net.Start("HS2_ClearCorpses")
	net.Broadcast()
	return n
end

hook.Add("HS2_RoundEnd", "HS2_CorpseCleanup", function()
	if not GetConVar("hs2_corpse_cleanup"):GetBool() then return end
	local delay = math.max(0, GetConVar("hs2_corpse_cleanup_delay"):GetFloat())
	timer.Create("HS2_CorpseCleanup", delay, 1, function()
		-- если за это время уже начался новый раунд — его тела не трогаем
		if HS2.GetState() == HS2.State.ACTIVE then return end
		HS2_ClearCorpses()
	end)
end)

hook.Add("PlayerTick", "HS2_NoPlayerCollision", function(ply)
	if not IsValid(ply) then return end

	if GetConVar("hs2_no_player_collision"):GetBool() then
		ply:SetCollisionGroup(COLLISION_GROUP_PASSABLE_DOOR)
		ply:SetAvoidPlayers(false)
	else
		ply:SetCollisionGroup(COLLISION_GROUP_NONE)
		ply:SetAvoidPlayers(true)
	end
end)

function GM:DoPlayerDeath(ply, attacker, damageinfo)
	-- трупов нет: рэгдолл не создаётся, тело исчезает сразу
end

function GM:PlayerUse(ply, ent)
	if IsValid(ent) and ent.HS2_BustLock then
		return false
	end
end

function GM:PlayerSwitchFlashlight(ply, on)
	if not IsValid(ply) then return true end
	-- r22: в мониторе Night-Guard F переключает ночное видение камер, фонарик не трогаем
	if ply.HS2_NGWatching then return false end

	if HS2.GetState() == HS2.State.ACTIVE and ply:Team() == TEAM_HS_KILLER then
		return false
	end

	return true
end

--[[ UNSTUCK без noclip ]]

-- игроки и пиллы НЕ считаются «стеной»: заход в коллизию игрока больше не телепортирует
local function HS2_StuckFilter(ply, pill)
	return function(e)
		if e == ply or e == pill then return false end
		if e:IsPlayer() or e:IsNPC() then return false end
		if HS2_PillSet and HS2_PillSet[e] then return false end
		if e:GetClass() == "prop_ragdoll" then return false end
		return true
	end
end

local function HS2_InSolidPly(ply)
	if not IsValid(ply) then return false end
	local mins, maxs = ply:GetHull()
	if ply:Crouching() or ply:KeyDown(IN_DUCK) then mins, maxs = ply:GetHullDuck() end

	local tr = util.TraceHull({
		start = ply:GetPos(), endpos = ply:GetPos(),
		mins = mins, maxs = maxs,
		mask = MASK_PLAYERSOLID,
		filter = HS2_StuckFilter(ply)
	})

	return tr.StartSolid
end

local function HS2_InSolidPill(pill, ply)
	if not IsValid(pill) then return false end
	if not pill.formTable or pill.formTable.type ~= "phys" then return false end

	local tr = util.TraceHull({
		start = pill:GetPos(), endpos = pill:GetPos(),
		mins = pill:OBBMins(), maxs = pill:OBBMaxs(),
		mask = MASK_PLAYERSOLID,
		filter = HS2_StuckFilter(ply, pill)
	})

	return tr.StartSolid
end

hook.Add("Think", "HS2_StuckTrack", function()
	local now = CurTime()

	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply:Alive() then
			local inSolid = HS2_InSolidPly(ply)
			local pill = HS2.GetPillEnt(ply)

			if IsValid(pill) and pill.formTable and pill.formTable.type == "phys" and HS2_InSolidPill(pill, ply) then
				inSolid = true
			end

			if inSolid then
				ply.HS2_StuckSince = ply.HS2_StuckSince or now
			else
				ply.HS2_StuckSince = nil

				if not ply.HS2_SafeNext or now >= ply.HS2_SafeNext then
					ply.HS2_SafePos = ply:GetPos()
					ply.HS2_SafeNext = now + 0.3
				end
			end
		elseif IsValid(ply) then
			ply.HS2_StuckSince = nil
		end
	end
end)

local function HS2_FindFreeSpot(ply)
	if not IsValid(ply) then return nil end

	local origin = ply:GetPos()
	local pill = HS2.GetPillEnt(ply)
	local physPill = IsValid(pill) and pill.formTable and pill.formTable.type == "phys"
	local pillOffset = physPill and (pill:GetPos() - origin) or vector_origin
	local mins, maxs = ply:GetHull()
	if ply:Crouching() or ply:KeyDown(IN_DUCK) then mins, maxs = ply:GetHullDuck() end

	for radius = 32, 256, 32 do
		for ang = 0, 330, 30 do
			local off = Angle(0, ang, 0):Forward() * radius

			for _, z in ipairs({ 0, 32, -32, 64, -64 }) do
				local pos = origin + off + Vector(0, 0, z)
				local filter = HS2_StuckFilter(ply, physPill and pill or nil)
				local tr = util.TraceHull({ start = pos, endpos = pos, mins = mins, maxs = maxs, mask = MASK_PLAYERSOLID, filter = filter })

				local pillClear = true
				if not tr.StartSolid and physPill then
					local pillPos = pos + pillOffset
					local pillTr = util.TraceHull({ start = pillPos, endpos = pillPos, mins = pill:OBBMins(), maxs = pill:OBBMaxs(), mask = MASK_PLAYERSOLID, filter = filter })
					pillClear = not pillTr.StartSolid
				end
				if not tr.StartSolid and pillClear then
					return pos
				end
			end
		end
	end

	return nil
end

local function HS2_DoUnstuck(ply, force)
	if not IsValid(ply) or not ply:Alive() then return false end
	if (ply.HS2_UnstickCD or 0) > CurTime() then return false end

	local pill = HS2.GetPillEnt(ply)
	local inSolid = HS2_InSolidPly(ply) or (IsValid(pill) and pill.formTable and pill.formTable.type == "phys" and HS2_InSolidPill(pill, ply))

	if not force and not inSolid then return false end

	local target = HS2_FindFreeSpot(ply)

	if not target then return false end

	ply.HS2_UnstickCD = CurTime() + 1.0
	ply.HS2_StuckSince = nil
	local pillOffset = IsValid(pill) and pill.formTable and pill.formTable.type == "phys" and (pill:GetPos() - ply:GetPos()) or nil
	ply:SetPos(target)
	ply:SetVelocity(vector_origin)

	if IsValid(pill) and pillOffset then
		pill:SetPos(target + pillOffset)

		local phys = pill:GetPhysicsObject()

		if IsValid(phys) then phys:SetVelocity(vector_origin) end
	end

	return true
end

hook.Add("KeyPress", "HS2_Unstuck", function(ply, key)
	if key ~= IN_DUCK then return end
	if not HS2_CVBool("hs2_unstick_enabled", true) then return end
	if not ply.HS2_StuckSince or (CurTime() - ply.HS2_StuckSince) < 1 then return end
	if ply:GetVelocity():Length2D() > 20 then return end

	HS2_DoUnstuck(ply, false)
end)

HS2.NetReceive("HS2_UnstuckReq", 1, 2, function(len, ply)
	-- вылезание только по Ctrl (KeyPress выше); сетевой запрос оставлен для совместимости, но без force
	if not IsValid(ply) then return end
	if not ply.HS2_StuckSince then return end

	HS2_DoUnstuck(ply, false)
end)

-- EXHAUST (рубка спринта без выносливости) — общая, в hs2_movement.lua

--[[ ULX ]]

local function HS2_ApplyFDJOverrideToAll()
	local v = GetConVar("hns_fdj_server_force"):GetInt()
	local disabled = (v == 1)

	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) then
			ply:SetNWBool("hns_fdj", disabled)
		end
	end
end

-- ULX/ULib полностью убраны из режима: команды больше не регистрируются.
local function HS2_RegisterULXCommands() return false end

-- ROUND LOCK (заморозка на заставке) — общая, в hs2_movement.lua (GlobalFloat HS2_LockUntil)

--[[ PILL JUMP ]]

function HS2_ForcePillJumpPower(pill)
	if not IsValid(pill) then return end

	if istable(pill.formTable) and pill.formTable.HS2_OrigJump == nil then
		pill.formTable.HS2_OrigJump = tonumber(pill.formTable.jumpPower) or 0
	end

	local power = HS2_CVNum("hs2_pill_jump_power", 200)

	if istable(pill.formTable) then
		pill.formTable.jumpPower = power
		local user = pill:GetPillUser()
		local hull = HS2_PillHullSize(pill.formTable.hull, HS2_PillModelHeight(pill:GetPuppet()))
		local duckBy = tonumber(pill.formTable.duckBy)
		if duckBy == nil then duckBy = math.min(36, hull.z * 0.35) end
		if IsValid(user) then
			user:SetJumpPower(power)
			HS2_SetPillPlayerHull(user, hull)
		end
	end

	pill.jumpPower = power
end

local function HS2_RefreshPillPlayerHulls()
	for _, ply in ipairs(player.GetAll()) do
		local pill = HS2.GetPillEnt(ply)
		if IsValid(pill) and pill:GetClass() == "pill_ent_costume" then HS2_UpdatePillPlayerHull(ply, pill) end
	end
end

cvars.AddChangeCallback("hs2_pill_hull_max_width", HS2_RefreshPillPlayerHulls, "HS2_PillHullWidthChanged")
cvars.AddChangeCallback("hs2_pill_hull_max_height", HS2_RefreshPillPlayerHulls, "HS2_PillHullHeightChanged")

hook.Add("SetupMove", "HS2_KillerPillJump", function(ply)
	if not IsValid(ply) or not ply:Alive() or ply:Team() ~= TEAM_HS_KILLER then return end
	if not IsValid(HS2.GetPillEnt(ply)) then return end
	local power = HS2_CVNum("hs2_pill_jump_power", 200)
	if math.abs(ply:GetJumpPower() - power) > 0.5 then ply:SetJumpPower(power) end
end)

--[[ PROXIMITY VOICE (server)
     Наблюдатель = мёртвый ИЛИ в режиме наблюдения (после респавна в раунде игрок жив, но Spectate).
     * живые слышат живых: до hs2_vc_3d_dist — объёмно (3D, движок сам глушит с расстоянием),
       дальше до hs2_voice_radius — плоско, громкость плавно падает (клиент), раньше было слышно
       только вблизи из-за сильного затухания 3D-голоса в движке;
     * наблюдатели слышат живых по тем же правилам, ТОЖЕ в 3D (hs2_vc_spec_3d), от точки камеры;
     * наблюдатели между собой — глобально; живые наблюдателей не слышат. ]]

function HS2_IsVoiceSpec(p)
	if not IsValid(p) then return true end
	if not p:Alive() then return true end

	local t = p:Team()
	if t == TEAM_SPECTATOR then return true end
	-- живые участники раунда (киллер/выживший) — не наблюдатели, даже если движок держит их в observer-режиме (пиллы)
	if t == TEAM_HS_KILLER or t == TEAM_HS_SURVIVOR then return false end

	return p:GetObserverMode() ~= OBS_MODE_NONE
end

-- откуда «слушает» игрок: наблюдатель — от того, за кем следит (или своя камера)
function HS2_VoiceEarPos(p)
	if p:GetObserverMode() ~= OBS_MODE_NONE then
		local ot = p:GetObserverTarget()
		if IsValid(ot) then return ot:EyePos() end
	end
	return p:EyePos()
end

local HS2_VC_Enable = GetConVar("hs2_vc_enable")
local HS2_VC_Radius = GetConVar("hs2_voice_radius")
local HS2_VC_3D = GetConVar("hs2_vc_3d_dist")
local HS2_VC_Spec3D = GetConVar("hs2_vc_spec_3d")

--[[ r16: РАЦИЯ КОМАНДЫ. Клиент держит клавишу hs2_key_radio и шлёт HS2_Radio; пока NW-флаг HS2_Radio
     включён, говорящего слышит только живая своя команда — плоско и на любом расстоянии (помехи и щелчки
     рисует клиент). Обычный голос (N) — как раньше, объёмный по близости. ]]
util.AddNetworkString("HS2_Radio")
HS2.NetReceive("HS2_Radio", 4, 6, function(_, ply)
	local on = net.ReadBool()
	if on and (HS2_IsVoiceSpec(ply) or not GetConVar("hs2_vc_team_radio"):GetBool()) then on = false end
	ply:SetNWBool("HS2_Radio", on)
end)
hook.Add("PlayerDeath", "HS2_RadioOff", function(ply) ply:SetNWBool("HS2_Radio", false) end)

hook.Add("PlayerCanHearPlayersVoice", "HS2_Voice", function(listener, talker)
	if not IsValid(listener) or not IsValid(talker) then return false, false end
	if listener == talker then return false, false end

	local lSpec = HS2_IsVoiceSpec(listener)
	local tSpec = HS2_IsVoiceSpec(talker)

	if lSpec and tSpec then return true, false end
	if not lSpec and tSpec then return false, false end

	if talker:GetNWBool("HS2_Radio", false) then
		-- рация: только своя живая команда (наблюдатели тоже не слышат — это «закрытый канал»)
		return (not lSpec and listener:Team() == talker:Team()), false
	end
	if not HS2_VC_Enable:GetBool() then return true, false end

	local radius = HS2_VC_Radius:GetFloat()
	if radius <= 0 then radius = 2000 end

	local dist = HS2_VoiceEarPos(listener):Distance(talker:EyePos())

	-- гистерезис 100 юнитов на границе слышимости (без «дребезга» на краю радиуса)
	local st = listener.HS2_VC
	if not st then
		st = {}
		listener.HS2_VC = st
	end

	local idx = talker:EntIndex()
	if st[idx] ~= true then
		if dist <= radius then st[idx] = true end
	elseif dist > radius + 100 then
		st[idx] = false
	end

	if st[idx] ~= true then return false, false end

	local is3D = dist <= math.max(HS2_VC_3D:GetFloat(), 0)
	if lSpec and not HS2_VC_Spec3D:GetBool() then is3D = false end

	return true, is3D
end)

--[[ Качество войса на dedicated: opus-кодек вместо speex — меньше артефактов и задержек ]]
hook.Add("InitPostEntity", "HS2_VoiceQuality", function()
	if not game.IsDedicated() then return end
	-- sv_voicecodec "voice_opus" — НЕ валидное значение в GMod (голос идёт через Steam Voice), убрано
	RunConsoleCommand("sv_voiceenable", "1")
end)

-- чистим состояния ушедшего игрока у всех слушателей (EntIndex может переиспользоваться)
hook.Add("PlayerDisconnected", "HS2_VC_Cleanup", function(ply)
	if not IsValid(ply) then return end
	local idx = ply:EntIndex()
	for _, other in ipairs(player.GetAll()) do
		if other.HS2_VC then
			other.HS2_VC[idx] = nil
		end
	end
end)

--[[ DEDICATED: restore P-menu convar values from SQL on map start ]]

HS2.CvarsReady=false
HS2.CvarObserved={}
function HS2.FlushChangedCVs()
	if not HS2.CvarsReady then return false end
	local ok=true
	for name in pairs(HS2_AdminConVars) do
		local cv=GetConVar(name)
		if cv then
			local current=cv:GetString()
			if HS2.CvarObserved[name]~=nil and HS2.CvarObserved[name]~=current then
				if not HS2_SetSetting("cv_"..name,current) then ok=false end
			end
			HS2.CvarObserved[name]=current
		end
	end
	return ok
end
function HS2.RestoreSavedConVars()
	HS2.CvarsReady=false
	local rows=HS2.SQLQuery("SELECT key, value FROM hs2_settings WHERE key LIKE 'cv_%'","restore settings")
	if rows==false then
		HS2.CvarRestoreError=true
		timer.Create("HS2_CvarRestore",5,1,HS2.RestoreSavedConVars); return
	end
	HS2.CvarRestoreError=nil

	-- r16: свои умолчания админа — для настроек, которые ни разу не сохраняли
	local saved = {}
	for _, r in ipairs(istable(rows) and rows or {}) do saved[string.sub(r.key, 4)] = true end
	for name, v in pairs(HS2_CustomDefaults) do
		local cv = HS2_AdminConVars[name] and not saved[name] and GetConVar(name)
		if cv and HS2.SettingRetry["cv_"..name]==nil then cv:SetString(tostring(v)) end
	end

	-- r19: разовый перенос новых умолчаний (только если стояло старое умолчание — свои значения админа не трогаем)
	timer.Simple(0.7, function()
		if HS2_GetSetting("r19_defaults_migrated", "") ~= "" then return end
		HS2_SetSetting("r19_defaults_migrated", "1")
		for k, ov in pairs({ hs2_luck_coin_cd = "8", hs2_trap_cd = "30", hs2_ng_taser_stun = "2" }) do
			local cv = GetConVar(k)
			if cv and (tonumber(cv:GetString()) == tonumber(ov) or (k == "hs2_trap_cd" and cv:GetFloat() > 10)) then
				local v = HS2_CustomDefaults[k] ~= nil and tostring(HS2_CustomDefaults[k]) or HS2_DEFAULTS[k]
				if k == "hs2_trap_cd" and (tonumber(v) or 10) > 10 then v = "10" end
				cv:SetString(v)
				HS2_SetSetting("cv_" .. k, v)
			end
		end
	end)

	-- разовый перенос R11: новые значения выносливости и скоростей поверх сохранённых старых
	timer.Simple(0.6, function()
		if HS2_GetSetting("r11_defaults_migrated", "") ~= "" then return end
		HS2_SetSetting("r11_defaults_migrated", "1")
		local set = {
			hs2_stamina_survivor = HS2_DEFAULTS.hs2_stamina_survivor, hs2_stamina_killer = HS2_DEFAULTS.hs2_stamina_killer,
			hs2_sprint_drain = HS2_DEFAULTS.hs2_sprint_drain, hs2_sprint_drain_killer = HS2_DEFAULTS.hs2_sprint_drain_killer,
			hs2_stamina_regen = HS2_DEFAULTS.hs2_stamina_regen, hs2_stamina_regen_killer = HS2_DEFAULTS.hs2_stamina_regen_killer,
			hs2_killer_speed_kmh = "38.5", hs2_kl_walk_kmh = "7", hs2_sv_walk_kmh = "14", hs2_sv_run_kmh = "37", hs2_chase_z = "160",
		}
		for k, v in pairs(set) do
			local cv = GetConVar(k)
			if cv then
				cv:SetString(v)
				HS2_SetSetting("cv_" .. k, v)
			end
		end
	end)

	-- r21: единый присед-бег киллеров — 12 км/ч, включая Withered Bon.
	timer.Simple(0.9, function()
		if HS2_GetSetting("r21_pill_crouchrun_migrated", "") ~= "" then return end
		HS2_SetSetting("r21_pill_crouchrun_migrated", "1")
		local cv = GetConVar("hs2_kl_crouchrun_kmh")
		if not cv then return end
		cv:SetString("12")
		HS2_SetSetting("cv_hs2_kl_crouchrun_kmh", cv:GetString())
	end)

	-- r21: старый сохранённый лимит адреналина Runner 40 км/ч поднимаем до 47.
	timer.Simple(1, function()
		if HS2_GetSetting("r21_runner_adrenaline_run_migrated", "") ~= "" then return end
		HS2_SetSetting("r21_runner_adrenaline_run_migrated", "1")
		local cv = GetConVar("hs2_runner_adrenaline_run_kmh")
		if not cv or cv:GetFloat() > 40 then return end
		cv:SetString("47")
		HS2_SetSetting("cv_hs2_runner_adrenaline_run_kmh", cv:GetString())
	end)

	-- разовый перенос: старый радиус голоса 1000 был слишком мал -> новый по умолчанию из HS2_DEFAULTS_GEAR
	timer.Simple(0.5, function()
		if HS2_GetSetting("vc_radius_migrated", "") ~= "" then return end
		HS2_SetSetting("vc_radius_migrated", "1")
		local cv = GetConVar("hs2_voice_radius")
		if cv and cv:GetFloat() <= 1000 then
			cv:SetString(HS2_DEFAULTS_GEAR.hs2_voice_radius)
			HS2_SetSetting("cv_hs2_voice_radius", HS2_DEFAULTS_GEAR.hs2_voice_radius)
		end
	end)

	for _, r in ipairs(istable(rows) and rows or {}) do
		local name = string.sub(r.key, 4)

		if HS2_AdminConVars[name] then
			local cv = GetConVar(name)

			if cv then
				cv:SetString(HS2.SettingRetry[r.key] or r.value)
			end
		end
	end
	-- Track console/other admin changes as well as P-menu writes.
	for name in pairs(HS2_AdminConVars) do
		local cv=GetConVar(name)
		if cv then
			HS2.CvarObserved[name]=cv:GetString()
			cvars.AddChangeCallback(name,function(n,old,new)
				if HS2.CvarsReady and old~=new then
					HS2.CvarObserved[n]=new
					HS2_SetSetting("cv_"..n,new)
				end
			end,"HS2_ImmediateSQL")
		end
	end
	HS2.CvarsReady=true
end
timer.Create("HS2_CvarRestore",1,1,HS2.RestoreSavedConVars)
timer.Create("HS2_CvarFallback",1,0,function() HS2.FlushChangedCVs() end)

--[[ ===== OnOffJump + FixJump (буквально, без адаптации) ===== ]]

-- ---------- FIX JUMP (сила прыжка) ----------
local JUMP_POWER = 200
local CHECK_INTERVAL = 1

local function AjustarJumpPower(ply)
	if not IsValid(ply) then return end
	if not ply:IsPlayer() then return end

	pcall(function()
		if ply.SetJumpPower then
			ply:SetJumpPower(ply.MyersSpeedLocked and 220 or JUMP_POWER)
		end
	end)

	ply.FixJumpEnabled = true

	if ply.SetNWBool then
		pcall(function() ply:SetNWBool("FixJumpEnabled", true) end)
	end
end

hook.Add("PlayerSwitchWeapon", "FixJump_OnSwitchWeapon", function(ply, oldWep, newWep)
	if IsValid(ply) and IsValid(newWep) then
		AjustarJumpPower(ply)
	end
end)

hook.Add("PlayerEquip", "FixJump_OnPlayerEquip", function(ply, weapon)
	if IsValid(ply) and IsValid(weapon) then
		AjustarJumpPower(ply)
	end
end)

hook.Add("PlayerCanPickupWeapon", "FixJump_OnPickupWeapon", function(ply, weapon)
	timer.Simple(0, function()
		if IsValid(ply) then
			AjustarJumpPower(ply)
		end
	end)
end)

hook.Add("PlayerSetModel", "FixJump_OnSetModel", function(ply)
	if IsValid(ply) then
		AjustarJumpPower(ply)
	end
end)

hook.Add("PlayerSpawn", "FixJump_OnSpawn", function(ply)
	timer.Simple(0.1, function()
		if not IsValid(ply) then return end

		if ply.FixJumpEnabled then
			AjustarJumpPower(ply)
			return
		end

		local ok, weps = pcall(function() return ply:GetWeapons() end)

		if ok and type(weps) == "table" and #weps > 0 then
			AjustarJumpPower(ply)
			return
		end
	end)
end)

if not timer.Exists("FixJump_GlobalChecker") then
	timer.Create("FixJump_GlobalChecker", CHECK_INTERVAL, 0, function()
		for _, ply in ipairs(player.GetAll()) do
			if not IsValid(ply) or not ply:IsPlayer() then goto cont end

			if ply.FixJumpEnabled then
				pcall(function()
					-- r43: у Майерса свой прыжок (220), глобальные 200 его не трогают
		if ply.SetJumpPower and not ply.MyersSpeedLocked then ply:SetJumpPower(JUMP_POWER) end
				end)

				goto cont
			end

			local hasWeapons = false
			local ok, weps = pcall(function() return ply:GetWeapons() end)

			if ok and type(weps) == "table" and #weps > 0 then
				hasWeapons = true
			end

			if hasWeapons then
				AjustarJumpPower(ply)
				goto cont
			end

			local currentModel = nil
			local ok2, res = pcall(function() return ply:GetModel() end)

			if ok2 then currentModel = res end

			if ply._FixJumpLastModel ~= currentModel then
				ply._FixJumpLastModel = currentModel

				if currentModel and currentModel ~= "" then
					AjustarJumpPower(ply)
					goto cont
				end
			end

			::cont::
		end
	end)
end

hook.Add("PlayerDisconnected", "FixJump_OnDisconnect", function(ply)
	if ply then
		ply.FixJumpEnabled = nil
		ply._FixJumpLastModel = nil
	end
end)

-- ---------- ONOFF JUMP (запрет прыжка) ----------
CreateConVar("hns_fdj_server_force", "-1", { FCVAR_REPLICATED, FCVAR_ARCHIVE }, "HNS FDJ server override: -1=per-player,0=allow,1=disable")

hook.Add("PlayerInitialSpawn", "HNS_FDJ_InitialSpawn", function(ply)
	local sv = GetConVar("hns_fdj_server_force"):GetInt()

	if sv == 1 then
		ply:SetNWBool("hns_fdj", true)
	else
		ply:SetNWBool("hns_fdj", false)
	end
end)

hook.Add("StartCommand", "HNS_FDJ_BlockJump_Server", function(ply, cmd)
	if not IsValid(ply) or not ply:Alive() then return end
	if ply:GetMoveType() == MOVETYPE_NOCLIP then return end

	local sv = GetConVar("hns_fdj_server_force"):GetInt()
	local disabled

	if sv == 1 then
		disabled = true
	elseif sv == 0 then
		disabled = false
	else
		disabled = ply:GetNWBool("hns_fdj", false)
	end

	if disabled then
		local buttons = cmd:GetButtons()

		if bit.band(buttons, IN_JUMP) ~= 0 then
			cmd:SetButtons(bit.band(buttons, bit.bnot(IN_JUMP)))
		end

		cmd:SetImpulse(0)
	end
end)

-- ULX/ULib убраны: команды OnOffJump больше не регистрируются.
local function RegisterOnOffJumpCommands() return false end

-- Присед пиллов считается в hs2_movement.lua; ULX pillcrouchvalue меняет общие override-конвары.

-- r15: во время раунда из пилла не выйти (включая прямой restore и любое меню);
-- режим сам снимает пилл при смерти и в конце раунда (HS2.RestorePill -> pk_pills.restore(ply, true))
function HS2_NoPillExit(ply)
	return HS2.GetState() == HS2.State.ACTIVE and IsValid(ply) and not ply.HS2_InternalPillRestore and IsValid(HS2.GetPillEnt(ply))
end

hook.Add("PK_PillCanRestore", "HS2_NoPillExit", function(ply)
	if HS2_NoPillExit(ply) then return false end
end)

--[[ PVS FIX: WH/аура доезжают до клиента ]]

local function HS2_ForceEntityPVS(ent)
	if not IsValid(ent) then return end

	if isfunction(AddEntityToPVS) then
		local ok = pcall(AddEntityToPVS, ent)
		if ok then return end
	end

	local pos = ent:GetPos()

	if not isvector(pos) then return end

	AddOriginToPVS(pos)

	local mn, mx

	if ent.OBBMins and ent.OBBMaxs then
		mn = ent:OBBMins()
		mx = ent:OBBMaxs()
	else
		mn = Vector(-16, -16, 0)
		mx = Vector(16, 16, 64)
	end

	if isvector(mn) and isvector(mx) then
		AddOriginToPVS(pos + mn)
		AddOriginToPVS(pos + mx)
		AddOriginToPVS(pos + Vector(mx.x, mn.y, mn.z))
		AddOriginToPVS(pos + Vector(mn.x, mx.y, mn.z))
		AddOriginToPVS(pos + Vector(mn.x, mn.y, mx.z))
		AddOriginToPVS(pos + Vector(mx.x, mx.y, mn.z))
		AddOriginToPVS(pos + Vector(mx.x, mn.y, mx.z))
		AddOriginToPVS(pos + Vector(mn.x, mx.y, mx.z))
	end
end

hook.Add("SetupPlayerVisibility", "HS2_LMS_PVS", function(ply, viewEntity)
	if not IsValid(ply) then return end
	if not HS2.IsLMSActive() then return end

	for _, other in ipairs(player.GetAll()) do
		if IsValid(other) and other:Alive() then
			local t = other:Team()

			if t == TEAM_HS_KILLER or t == TEAM_HS_SURVIVOR then
				HS2_ForceEntityPVS(other)

				local pill = HS2.GetPillEnt(other)

				if IsValid(pill) then
					HS2_ForceEntityPVS(pill)
				end
			end
		end
	end
end)


--[[ LMS: подсветка по кругу до конца LMS. Период считается от включения пульса:
     киллер видит 5 с и отдыхает 5 с, выживший видит 3 с и отдыхает 7 с при периоде 10 с. ]]
do
	local baseStart = HS2.StartLMS

	HS2.StartLMS = function(lastSurvivor, killer, ...)
		local wasActive = HS2.IsLMSActive()
		local r = baseStart(lastSurvivor, killer, ...)

		if wasActive or not HS2.IsLMSActive() then return r end

		local interval = math.Clamp(HS2_CVNum("hs2_lms_wh_interval", 10), 2, 120)

		local function Pulse()
			if not HS2.IsLMSActive() then
				timer.Remove("HS2_LMS_WHPulse")
				return
			end

			local surv = HS2.LMS_Survivor

			if not IsValid(surv) or not surv:Alive() then return end

			local killers = HS2.GetAlivePlayersByTeam(TEAM_HS_KILLER)

			if #killers > 0 then
				local kTime = math.Clamp(HS2_CVNum("hs2_lms_wh_pulse_killer", 5), 1, 30)
				local sTime = math.Clamp(HS2_CVNum("hs2_lms_wh_pulse_surv", 3), 1, 30)

				net.Start("HS2_LMS_WH")
				net.WriteEntity(surv)
				net.WriteFloat(kTime)
				net.WriteColor(Color(255, 60, 190))
				net.WriteFloat(interval)
				net.Send(killers)
				for _, k in ipairs(killers) do hook.Run("HS2_AI_LMSReveal", k, surv, kTime) end

				net.Start("HS2_LMS_WH")
				net.WriteEntity(killers[1])
				net.WriteFloat(sTime)
				net.WriteColor(Color(255, 60, 60))
				net.WriteFloat(interval)
				net.Send(surv)
				hook.Run("HS2_AI_LMSReveal", surv, killers[1], sTime)
			end
		end

		timer.Remove("HS2_LMS_WHPulse")
		timer.Remove("HS2_LMS_WHDelay")
		timer.Create("HS2_LMS_WHPulse", interval, 0, Pulse)

		return r
	end

	local baseStop = HS2.StopLMS

	HS2.StopLMS = function(...)
		timer.Remove("HS2_LMS_WHDelay")
		timer.Remove("HS2_LMS_WHPulse")
		return baseStop(...)
	end
end

--[[ AMBIENT SYNC (server): трек фоновой музыки выбирает сервер (без повтора прошлого),
     клиенты играют один и тот же файл с одной позиции (HS2_AmbTrack / HS2_AmbStart) ]]

local HS2_AmbLast = nil

local function HS2_AmbFileExists(f)
	local gm = "gamemodes/" .. engine.ActiveGamemode() .. "/"
	local base = (string.sub(f, -4) == ".mp3" or string.sub(f, -4) == ".ogg") and string.sub(f, 1, -5) or f

	for _, r in ipairs({ "sound/hs2/", gm }) do
		for _, n in ipairs({ f, base .. ".mp3", base .. ".ogg" }) do
			if file.Exists(r .. n, "GAME") then return true end
		end
	end

	return false
end

local function HS2_AmbPick(amb)
	local raw = istable(amb.files) and amb.files or ((amb.file and amb.file ~= "") and { amb.file } or {})
	local list, pool = {}, {}

	for _, f in ipairs(raw) do
		if HS2_AmbFileExists(f) then table.insert(list, f) end
	end

	if #list == 0 then return nil end

	for _, f in ipairs(list) do
		if f ~= HS2_AmbLast then table.insert(pool, f) end
	end

	if #pool == 0 then pool = list end

	HS2_AmbLast = pool[math.random(1, #pool)]

	return HS2_AmbLast
end

timer.Create("HS2_AmbientSync", 1, 0, function()
	local amb = HS2_CHASE_TRACKS and HS2_CHASE_TRACKS.ambient
	local state = GetGlobalInt("HS2_State", 0)
	local want = amb and GetConVarNumber("hs2_chase_ambient") == 1
		and ((state == 1 and amb.round) or (state == 0 and amb.lobby))
		and not GetGlobalBool("HS2_LMS", false)

	if not want then
		if GetGlobalString("HS2_AmbTrack", "") ~= "" then
			SetGlobalString("HS2_AmbTrack", "")
		end

		return
	end

	if GetGlobalString("HS2_AmbTrack", "") == "" then
		local f = HS2_AmbPick(amb)

		if f then
			SetGlobalFloat("HS2_AmbStart", CurTime())
			SetGlobalString("HS2_AmbTrack", f)
		end
	end
end)

--[[ Фонарик выживших (F) и руки hs2_hands — в gamemode/hs2_gear.lua (подключается из shared.lua) ]]

print("[HS2] init.lua loaded")
