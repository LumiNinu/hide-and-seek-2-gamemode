--[[ Модерация чата и голоса (r21).

     Две независимые вещи:

     1) Личные предпочтения КАЖДОГО клиента: громкость конкретного игрока и мут
        конкретного игрока. Раньше состояние нигде не хранилось, из-за чего мьют
        «переезжал» на соседние строки при перестройке списка, а кнопка «плюс»
        рисовала минус (plus.Paint = minus.Paint). Теперь своя таблица по SteamID
        + cookie, чтобы выбор переживал перезаход.

     2) Серверная модерация для супер-админа: полный мут игрока во всём, что видят
        и слышат остальные. Чат режется GM:PlayerSay, голос — GM:PlayerCanHearPlayersVoice
        (тогда сервер просто не пересылает голос остальным). Список мьютов живёт
        на сервере и сохраняется в data/hs2_modmutes.txt, чтобы не слетал при рестарте.
]]

HS2 = HS2 or {}

local FILE_MM = "hs2_modmutes.txt"

--[[ 1. ЛИЧНЫЕ ПРЕДПОЧТЕНИЯ (клиент) ]]

if CLIENT then
	local PREF_COOKIE = "hs2_voice_prefs"

	local function ParsePrefs()
		local out = {}
		local raw = cookie.GetString(PREF_COOKIE, "")
		for sid, vol, mute in string.gmatch(raw, "([^:;,]+):([^:;,]+):([^:;,]+);?") do
			out[sid] = { vol = math.Clamp(tonumber(vol) or 1, 0, 1), mute = mute == "1" }
		end
		return out
	end

	local function SavePrefs()
		local parts = {}
		for sid, pr in pairs(HS2.VoicePrefs or {}) do
			parts[#parts + 1] = sid .. ":" .. string.format("%.2f", pr.vol or 1) .. ":" .. (pr.mute and "1" or "0")
		end
		cookie.Set(PREF_COOKIE, table.concat(parts, ";"))
	end

	HS2.VoicePrefs = ParsePrefs()

	--[[ Возвращает { vol, mute } для игрока и заводит запись при первом обращении. ]]
	function HS2.GetVoicePref(ply)
		if not IsValid(ply) then return { vol = 1, mute = false } end
		local sid = ply:SteamID64() or ply:SteamID()
		local pr = HS2.VoicePrefs[sid]
		if not pr then
			pr = { vol = 1, mute = false }
			HS2.VoicePrefs[sid] = pr
		end
		return pr
	end

	--[[ Применяет предпочтение к самому движку: громкость голоса и мут.
	     Мут делаем и через SetMuted, и через обнуление громкости — если одна из
	     функций в этой сборке GMod отсутствует, вторая всё равно сработает. ]]
	function HS2.ApplyVoicePref(ply)
		if not IsValid(ply) or ply == LocalPlayer() then return end
		local pr = HS2.GetVoicePref(ply)
		local vol = pr.mute and 0 or pr.vol

		if ply.SetVoiceVolumeScale then
			pcall(ply.SetVoiceVolumeScale, ply, vol)
		end
		if ply.SetMuted then
			pcall(ply.SetMuted, ply, pr.mute)
		end
	end

	function HS2.SetVoiceVolume(ply, v)
		local pr = HS2.GetVoicePref(ply)
		pr.vol = math.Clamp(v, 0, 1)
		if pr.vol > 0 then pr.mute = false end
		HS2.ApplyVoicePref(ply)
		SavePrefs()
	end

	function HS2.ToggleVoiceMute(ply)
		local pr = HS2.GetVoicePref(ply)
		pr.mute = not pr.mute
		HS2.ApplyVoicePref(ply)
		SavePrefs()
		return pr.mute
	end

	--[[ Пересчёт при появлении новых игроков и при выходе из меню. ]]
	hook.Add("InitPostEntity", "HS2_VoicePrefsApply", function()
		timer.Simple(3, function()
			for _, p in ipairs(player.GetAll()) do HS2.ApplyVoicePref(p) end
		end)
	end)

	--[[ Кэш серверных мьютов: супер-админ видит, кого он заглушил. Остальным он не нужен,
	     потому что чат и голос режет сервер. ]]
	HS2.ModMutes = HS2.ModMutes or {}

	function HS2.ModMuteState(ply)
		local sid = IsValid(ply) and (ply:SteamID64() or ply:SteamID()) or ""
		return HS2.ModMutes[sid] or { chat = false, voice = false }
	end

	net.Receive("HS2_ModMute", function()
		local target = net.ReadEntity()
		local st = net.ReadTable()
		if IsValid(target) then
			HS2.ModMutes[target:SteamID64() or target:SteamID()] = st
		end
		if HS2.RebuildPlayersUI then HS2.RebuildPlayersUI() end
	end)

	net.Receive("HS2_ModMuteSync", function()
		HS2.ModMutes = net.ReadTable() or {}
		if HS2.RebuildPlayersUI then HS2.RebuildPlayersUI() end
	end)

	-- панель игроков просит свежие данные при открытии (только админ)
	hook.Add("HS2_PlayersPanelOpen", "HS2_ModMuteAsk", function()
		local me = LocalPlayer()
		if IsValid(me) and me:IsAdmin() then
			net.Start("HS2_ModMuteSync")
			net.SendToServer()
		end
	end)
end

--[[ 2. СЕРВЕРНАЯ МОДЕРАЦИЯ ]]

if SERVER then
	local mutes = {} -- steamid -> { chat = true, voice = true }

	local function LoadMutes()
		if not file.Exists(FILE_MM, "DATA") then return end
		local raw = file.Read(FILE_MM, "DATA") or ""
		for sid, a, b in string.gmatch(raw, "([^:;,]+):([^:;,]+):([^:;,]+);?") do
			mutes[sid] = { chat = a == "1", voice = b == "1" }
		end
	end

	local function SaveMutes()
		local parts = {}
		for sid, m in pairs(mutes) do
			parts[#parts + 1] = sid .. ":" .. (m.chat and "1" or "0") .. ":" .. (m.voice and "1" or "0")
		end
		file.Write(FILE_MM, table.concat(parts, ";"))
	end

	LoadMutes()

	local function Sid(ply)
		return IsValid(ply) and (ply:SteamID64() or ply:SteamID()) or ""
	end

	function HS2.ModMuteGet(ply)
		return mutes[Sid(ply)] or { chat = false, voice = false }
	end

	function HS2.ModMuteSet(ply, kind, on)
		local sid = Sid(ply)
		if sid == "" then return end
		local m = mutes[sid] or { chat = false, voice = false }
		m[kind] = on and true or false
		if not m.chat and not m.voice then
			mutes[sid] = nil
		else
			mutes[sid] = m
		end
		SaveMutes()
		print(("[HS2] модерация: %s %s = %s"):format(ply:Nick(), kind, tostring(on)))
	end

	-- клиент-админ просит переключить мут
	util.AddNetworkString("HS2_ModMute")
	net.Receive("HS2_ModMute", function(_, ply)
		if not IsValid(ply) or not ply:IsSuperAdmin() then return end
		local target = net.ReadEntity()
		local kind = net.ReadString()
		local on = net.ReadBool()
		if not IsValid(target) or target == ply then return end
		if kind ~= "chat" and kind ~= "voice" and kind ~= "all" then return end
		if kind == "all" then
			HS2.ModMuteSet(target, "chat", on)
			HS2.ModMuteSet(target, "voice", on)
		else
			HS2.ModMuteSet(target, kind, on)
		end
		-- ответ тому же админу, чтобы панель перерисовалась
		net.Start("HS2_ModMute")
		net.WriteEntity(target)
		net.WriteTable(HS2.ModMuteGet(target))
		net.Send(ply)
	end)

	-- клиент-админ спрашивает состояние всех
	util.AddNetworkString("HS2_ModMuteSync")
	net.Receive("HS2_ModMuteSync", function(_, ply)
		if not IsValid(ply) or not ply:IsAdmin() then return end
		local out = {}
		for _, p in ipairs(player.GetAll()) do
			if p ~= ply then out[Sid(p)] = HS2.ModMuteGet(p) end
		end
		net.Start("HS2_ModMuteSync")
		net.WriteTable(out)
		net.Send(ply)
	end)

	-- чат: полностью скрываем сообщение у всех
	hook.Add("PlayerSay", "HS2_ModMuteChat", function(ply, text, teamOnly)
		local m = HS2.ModMuteGet(ply)
		if m.chat then
			ply:PrintMessage(HUD_PRINTTALK, "[HS2] Ваш чат отключён администратором.")
			return ""
		end
	end)

	-- голос: сервер не передаёт голос остальным, если игрок заглушён
	hook.Add("PlayerCanHearPlayersVoice", "HS2_ModMuteVoice", function(listener, talker)
		if IsValid(talker) and HS2.ModMuteGet(talker).voice then return false end
	end)
end
