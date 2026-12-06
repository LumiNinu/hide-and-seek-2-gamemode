DeriveGamemode("sandbox")
include("shared.lua")

function HS2_AdminLabel(label)
	if not isstring(label) then return label end
	local lang = HS2_LangOf and HS2_LangOf(LocalPlayer()) or "en"
	if lang == "pt" then
		if HS2_ADMIN_PT and HS2_ADMIN_PT[label] then return HS2_ADMIN_PT[label] end
		if HS2_ADMIN_EN[label] then return HS2_ADMIN_EN[label] end
		if string.sub(label, 1, 10) == "Цена: " then return "Preço: " .. string.sub(label, 11) end
		return label
	end
	if lang == "es" then
		if HS2_ADMIN_ES and HS2_ADMIN_ES[label] then return HS2_ADMIN_ES[label] end
		if HS2_ADMIN_EN[label] then return HS2_ADMIN_EN[label] end
		if string.sub(label, 1, 10) == "Цена: " then return "Precio: " .. string.sub(label, 11) end
		return label
	end
	if HS2_IsEN and HS2_IsEN() then
		if HS2_ADMIN_EN[label] then return HS2_ADMIN_EN[label] end
		if string.sub(label, 1, 10) == "Цена: " then return "Price: " .. string.sub(label, 11) end
	end
	return label
end

CreateClientConVar( "hs2_cl_intro", "1", true, false)
CreateClientConVar( "hs2_vc_markers", "1", true, false)
CreateClientConVar( "hs2_cl_fpsping", "0", true, false)
CreateClientConVar( "hs2_cl_crossstam", "1", true, false)
CreateClientConVar( "hs2_vol_master", "1", true, false)
CreateClientConVar( "hs2_vol_chase", "1", true, false)
CreateClientConVar( "hs2_vol_ambient", "1", true, false)
CreateClientConVar( "hs2_vol_lms", "1", true, false)
CreateClientConVar( "hs2_vol_ui", "1", true, false)
CreateClientConVar( "hs2_vol_fx", "1", true, false)
CreateClientConVar( "hs2_vol_emotes", "1", true, false)
CreateClientConVar( "hs2_language", "ru", true, true)
CreateClientConVar( "hs2_cl_chatclear", "1", true, false)
CreateClientConVar( "hs2_vc_toggle", "1", true, false, "1 = voice key toggles the mic, 0 = hold to talk")

function HS2_Vol(kind)
	local master = GetConVarNumber("hs2_vol_master")

	if kind == "master" then return master end

	return master * GetConVarNumber("hs2_vol_" .. (kind or "ui"))
end

if CLIENT then
	local CLIENT_CVAR = "hns_fdj_client"

	local cv = GetConVar(CLIENT_CVAR)
	if not cv then
		cv = CreateClientConVar(CLIENT_CVAR, "0", true, false, "1 = disable jump (client), 0 = allow")
	end

	local function SendFDJToServer(disabled)
		RunConsoleCommand("hns_fdj", disabled and "1" or "0")
	end

	if cv then
		cvars.AddChangeCallback(CLIENT_CVAR, function(name, old, new)
			SendFDJToServer(tostring(new) == "1")
		end, "HNS_FDJ_ClientCB")
	end

	hook.Add("InitPostEntity", "HNS_FDJ_SendInitial", function()
		timer.Simple(0.5, function()
			if IsValid(LocalPlayer()) and cv then
				SendFDJToServer(cv:GetBool())
			end
		end)
	end)

	hook.Add("CreateMove", "HNS_FDJ_BlockJump_Client", function(cmd)
		if not cv then return end
		if not cv:GetBool() then return end

		local ply = LocalPlayer()
		if not IsValid(ply) or not ply:Alive() then return end
		if ply:GetMoveType() == MOVETYPE_NOCLIP then return end

		local buttons = cmd:GetButtons()
		if bit.band(buttons, IN_JUMP) ~= 0 then
			cmd:SetButtons(bit.band(buttons, bit.bnot(IN_JUMP)))
		end
		cmd:SetImpulse(0)
	end)
end

local function HS2_ClBool(name, def)
	local cv = GetConVar(name)
	if not cv then return def end
	return cv:GetBool()
end

function HS2_ClNum(name, def)
	local cv = GetConVar(name)
	if not cv then return def end
	return cv:GetFloat()
end

function HS2_PlayUISound(kind)
	local s = HS2_UI.sounds[kind]

	if s and IsValid(LocalPlayer()) then
		LocalPlayer():EmitSound(s, 50, 100, HS2_Vol("ui"))
	end
end
_G.HS2_PlayUISound = HS2_PlayUISound

-- окно: звук открытия сейчас и закрытия при удалении; пересборка окна (закрыл+открыл
-- в один момент) звучит один раз
local uiOpenT = 0
function HS2_UIFrameSounds(frame)
	if RealTime() - uiOpenT > 0.25 then HS2_PlayUISound("open") end
	uiOpenT = RealTime()
	local old = frame.OnRemove
	frame.OnRemove = function(s, ...)
		if RealTime() - uiOpenT > 0.25 then HS2_PlayUISound("close") end
		uiOpenT = RealTime()
		if old then return old(s, ...) end
	end
end

local function HS2_PlayFX(name)
	if IsValid(LocalPlayer()) then
		LocalPlayer():EmitSound(name, 60, 100, HS2_Vol("fx"))
	end
end

HS2_LMS_Music = nil
HS2_LMS_Info = nil
HS2_LMS_BaseVol = 0.8
HS2_WH = nil
HS2_LMS_WHReadyAt = 0
HS2_Flash = nil
HS2_Vignette = nil
HS2_FiredEffects = {}
HS2_MenuFrame = nil
HS2_AdminFrame = nil
HS2_MenuSheets = nil
HS2_MenuList = nil
HS2_MyData = nil
HS2_Rewards = {}
HS2_PlayersData = {}
HS2_ScoreAnim = 0
HS2_ScoreOpen = false
HS2_ScoreClicker = false
HS2_ScoreRows = {}
HS2_ProfileFrame = nil
HS2_NVOn = false
HS2_Intro = nil
HS2_HUDAnimStart = 0
HS2_RestrictedModels = {}
HS2_StamSmooth = nil
HS2_SpecStamSmooth = nil
HS2_SpecSmoothFor = ""
HS2_LMS_AuraEnts = {}
HS2_CosmeticsCatalog = {}
HS2_ModelAppearanceModel = nil
HS2_ModelAppearanceSettings = {}
HS2_AppearanceEditor = nil
HS2_ActiveFX = {}


--[[ LMS MUSIC / WH / AURA / REWARDS ]]

local lmsLoadToken=0
net.Receive("HS2_LMS_Music", function()
	lmsLoadToken=lmsLoadToken+1
	local token=lmsLoadToken
	local index = net.ReadUInt(8)
	local volume = net.ReadFloat()
	local track = HS2_LMS_TRACKS[index]

	if HS2_LMS_Music then
		HS2_LMS_Music:Stop()
		HS2_LMS_Music = nil
	end

	if not track or not track.file then return end

	local paths={}
	for _,path in ipairs(HS2.MusicPaths(track.file)) do
		if file.Exists(path,"GAME") then paths[#paths+1]=path end
	end
	local function TryPath(i,lastError)
		if token~=lmsLoadToken then return end
		if i>#paths then
			HS2.WarnMusic(track.file,lastError or "not mounted")
			return
		end
		sound.PlayFile(paths[i],"noplay",function(channel,err,errName)
			if token~=lmsLoadToken then
				if IsValid(channel) then channel:Stop() end
				return
			end
			if not IsValid(channel) then TryPath(i+1,errName or err); return end

			HS2_LMS_BaseVol = volume
			channel:SetVolume(volume * HS2_Vol("lms"))
			channel:Play()

			HS2_LMS_Music = channel
			HS2_LMS_Info = { track = track, startTime = CurTime() }
			HS2_FiredEffects = {}
			-- r23: вместо конфетти — «начало LMS»: края экрана бьются как сердце (hs2_lms_fx.lua)
			if HS2_ClNum("hs2_lms_visual_effects", 1) ~= 0 and HS2_TriggerEffect then
				HS2_TriggerEffect({ type = "start" })
			end

			net.Start("HS2_LMS_Duration")
			net.WriteFloat(channel:GetLength())
			net.SendToServer()
		end)
	end

	TryPath(1)
end)

-- Сервер шлёт UserID (UInt16). player.GetByUserID в GMod НЕТ -> резолвим перебором.
local function HS2_PlayerByUserID(uid)
	for _, p in ipairs(player.GetAll()) do
		if IsValid(p) and p:UserID() == uid then
			return p
		end
	end

	return nil
end

-- громкость музыки LMS меняется в реальном времени из O-меню
hook.Add("Think", "HS2_LMSVolLive", function()
	if HS2_LMS_Music and IsValid(HS2_LMS_Music) then
		HS2_LMS_Music:SetVolume((HS2_LMS_BaseVol or 0.8) * HS2_Vol("lms"))
	end
end)

net.Receive("HS2_LMS_WH", function()
	local target = net.ReadEntity()
	local duration = net.ReadFloat()
	local color = net.ReadColor()
	local period = net.ReadFloat()

	duration = tonumber(duration) or 0
	if duration <= 0 then duration = 3 end
	if duration > 60 then duration = 60 end
	period = tonumber(period) or 10
	if period < 2 then period = 2 end
	if period > 120 then period = 120 end

	local me = LocalPlayer()

	if not IsValid(target) or not target:IsPlayer() or not target:Alive()
		or target:GetObserverMode() ~= OBS_MODE_NONE
		or (target:Team() ~= TEAM_HS_KILLER and target:Team() ~= TEAM_HS_SURVIVOR) then
		HS2_WH = nil
		return
	end
	-- сервер по ошибке прислал WH на нас самих -> игнорим, не запоминаем
	if IsValid(me) and target == me then return end

	HS2_LMS_WHReadyAt = CurTime() + period
	HS2_WH = {
		ent = target,
		team = target:Team(),
		startTime = CurTime(),
		endTime = CurTime() + duration,
		period = period,
		color = color
	}
end)

net.Receive("HS2_LMS_Aura", function()
	local n = net.ReadUInt(8)

	HS2_LMS_AuraEnts = {}

	for i = 1, n do
		local e = net.ReadEntity()

		if IsValid(e) then
			table.insert(HS2_LMS_AuraEnts, e)
		end
	end
end)

net.Receive("HS2_LMS_End", function()
	lmsLoadToken=lmsLoadToken+1
	if HS2_LMS_Music then
		HS2_LMS_Music:Stop()
		HS2_LMS_Music = nil
	end

	HS2_LMS_Info = nil
	HS2_WH = nil
	HS2_LMS_AuraEnts = {}
	HS2_LMS_WHReadyAt = 0
	HS2_Flash = nil
	HS2_Vignette = nil
	HS2_LMS_AuraEnts = {}
	HS2_ActiveFX = {}

	if HS2_ChaseStopLayers then
		HS2_ChaseStopLayers()
	end

	if HS2_ChaseState then
		HS2_ChaseState.phase = 0
		HS2_ChaseState.charID = ""
	end
end)

net.Receive("HS2_Reward", function()
	local msgs = net.ReadTable()

	for _, m in ipairs(msgs) do
		table.insert(HS2_Rewards, {
			text = m.text,
			r = m.r or 255,
			g = m.g or 255,
			b = m.b or 255,
			endT = CurTime() + 3
		})
	end
end)

net.Receive("HS2_ShopResult", function()
	local ok = net.ReadBool()
	local msg = net.ReadString()

	if ok then
		HS2_PlayUISound("buy")
		table.insert(HS2_Rewards, { text = msg, r = 120, g = 255, b = 120, endT = CurTime() + 3 })
	else
		HS2_PlayUISound("error")
		table.insert(HS2_Rewards, { text = msg, r = 255, g = 80, b = 80, endT = CurTime() + 3 })
	end
end)

--[[ WALLHACK + LMS EFFECTS: контур и мягкая заливка сквозь стены.
     Пилл-киллер: заливается видимая кукла пилла (puppet), а не скрытый игрок. ]]

local function HS2_AuraTargets(ent, out)
	if not IsValid(ent) then return end

	if ent:IsPlayer() then
		local pill = HS2.GetPillEnt(ent)
		if IsValid(pill) then
			local puppet = isfunction(pill.GetPuppet) and pill:GetPuppet() or nil
			out[#out + 1] = IsValid(puppet) and puppet or pill
			return
		end
	end
	out[#out + 1] = ent
end

-- Shared player target validation and pill-to-puppet mapping for every WH source.
function HS2_WH_AddPlayer(out, ply, teamFilter, exclude, includeSelf, excludeBots)
	if not istable(out) or not IsValid(ply) or not ply:IsPlayer() then return false end
	if ply == exclude then return false end
	local me = LocalPlayer()
	if not includeSelf and IsValid(me) and ply == me then return false end
	if excludeBots and ply:IsBot() then return false end
	if not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	local teamID = ply:Team()
	if teamFilter ~= nil and teamID ~= teamFilter then return false end
	if teamID ~= TEAM_HS_KILLER and teamID ~= TEAM_HS_SURVIVOR then return false end
	HS2_AuraTargets(ply, out)
	return true
end

-- наблюдатель: мёртв или смотрит через Spectate (в hs2 такой игрок формально жив)
function HS2_IsSpectatorCl(p)
	if not IsValid(p) then return false end
	if not p:Alive() then return true end

	local t = p:Team()
	if t == TEAM_HS_KILLER or t == TEAM_HS_SURVIVOR then return false end

	return t == TEAM_SPECTATOR or p:GetObserverMode() ~= OBS_MODE_NONE
end

HS2_IsSpectatorClient = HS2_IsSpectatorCl

local specQWas, specEWas = false, false
hook.Add("Think", "HS2_SpecQEClient", function()
	local ply = LocalPlayer()
	if not IsValid(ply) or not HS2_IsSpectatorCl(ply) or GetGlobalInt("HS2_State", 0) ~= HS2.State.ACTIVE
		or vgui.GetKeyboardFocus() or gui.IsGameUIVisible() then
		specQWas, specEWas = false, false
		return
	end

	local q = input.IsKeyDown(KEY_Q)
	local e = input.IsKeyDown(KEY_E)
	if q and not specQWas then
		net.Start("HS2_SpecCycle")
		net.WriteInt(-1, 8)
		net.SendToServer()
	elseif e and not specEWas then
		net.Start("HS2_SpecCycle")
		net.WriteInt(1, 8)
		net.SendToServer()
	end
	specQWas, specEWas = q, e
end)

-- яркие насыщенные ауры: мягкое широкое свечение, яркий контур и тонкий чёткий кант
local HS2_AURA_RED = Color(255, 24, 24)
local HS2_AURA_GREEN = Color(255, 60, 190)
local HS2_AURA_FILL_MAT = CreateMaterial("HS2_AuraFillMat", "UnlitGeneric", {
	["$basetexture"] = "models/debug/debugwhite",
	["$model"] = "1",
	["$vertexalpha"] = "1",
	["$vertexcolor"] = "1",
	["$translucent"] = "1",
	["$nofog"] = "1",
})
local auraFade = {}

-- Local rendering quality only: never changes who is revealed or for how long.
local hs2HaloQuality = CreateClientConVar("hs2_halo_quality", "1", true, false,
    "HS2 halos: 0 low, 1 balanced, 2 high, 3 original", 0, 3)

function HS2_HaloQuality()
    return math.Clamp(hs2HaloQuality:GetInt(), 0, 3)
end

-- Use for pill-specific halos without altering their colors, depth or targets.
function HS2_OptimizedHalo(list, col, bx, by, passes, additive, ignoreZ)
    if not istable(list) or #list == 0 then return end
    local quality = HS2_HaloQuality()
    local cap = quality == 0 and 1 or quality == 1 and 2 or quality == 2 and 4 or nil
    halo.Add(list, col, bx, by, cap and math.min(passes or 1, cap) or passes, additive, ignoreZ)
end


local function HS2_AuraFade(list, col)
	local now = CurTime()
	local alpha = 1
	local tag = tostring(col.r or 255) .. ":" .. tostring(col.g or 255) .. ":" .. tostring(col.b or 255)
	for _, ent in ipairs(list) do
		if IsValid(ent) then
			local key = ent:EntIndex() .. ":" .. tag
			local state = auraFade[key]
			if not state then
				state = { start = now, last = now }
				auraFade[key] = state
			end
			state.last = now
			alpha = math.min(alpha, math.Clamp((now - state.start) / 0.35, 0, 1))
		end
	end
	return alpha
end

hook.Add("Think", "HS2_AuraFadeCleanup", function()
	local now = CurTime()
	for key, state in pairs(auraFade) do
		if now - state.last > 0.8 then auraFade[key] = nil end
	end
end)

function HS2_AuraFill(list, col, strength)
	if HS2_HaloQuality() == 0 then return end -- outline remains visible through walls
	if not istable(list) or #list == 0 then return end
	col = col or Color(255, 255, 255)
	local fade = HS2_AuraFade(list, col)
	local alpha = math.Clamp((strength or 0.24) * 1.6 * fade, 0, 0.65)
	if alpha <= 0 then return end
	local oldBlend = render.GetBlend()
	local oldR, oldG, oldB = render.GetColorModulation()
	local oldIgnoreZ = cam.IgnoreZ()
	render.MaterialOverride(HS2_AURA_FILL_MAT)
	render.SetColorModulation((col.r or 255) / 255, (col.g or 255) / 255, (col.b or 255) / 255)
	render.SetBlend(alpha)
	cam.IgnoreZ(true)
	for _, ent in ipairs(list) do
		if IsValid(ent) and ent ~= LocalPlayer() and ent.DrawModel then ent:DrawModel() end
	end
	cam.IgnoreZ(oldIgnoreZ)
	render.MaterialOverride()
	render.SetBlend(oldBlend)
	render.SetColorModulation(oldR, oldG, oldB)
end

function HS2_AuraHalo(list, col, bx, by, passes, additive, ignoreZ, alpha)
	if not istable(list) or #list == 0 then return end
	col = col or Color(255, 255, 255)
	local r, g, b = col.r or 255, col.g or 255, col.b or 255
	local fade = HS2_AuraFade(list, col)
	alpha = math.Clamp((alpha or 1) * fade, 0, 1)
	if alpha <= 0 then return end
	local pulse = 0.5 + 0.5 * math.sin(RealTime() * 5)
	local iz = ignoreZ ~= false
	local w = math.max(bx or 4, 4) + 4 + 3 * pulse
	local h = math.max(by or bx or 4, 4) + 4 + 3 * pulse
	local soft = Color(math.min(255, r * 1.15 + 20), math.min(255, g * 1.15 + 20), math.min(255, b * 1.15 + 20), math.floor(170 * alpha))
	local core = Color(math.min(255, r * 1.15 + 20), math.min(255, g * 1.15 + 20), math.min(255, b * 1.15 + 20), math.floor(255 * alpha))
	local quality = HS2_HaloQuality()
	if quality == 0 then
		halo.Add(list, core, w, h, 1, true, iz)
	elseif quality == 1 then
		halo.Add(list, core, w, h, 2, true, iz)
	elseif quality == 2 then
		halo.Add(list, soft, w * 1.35, h * 1.35, 1, true, iz)
		halo.Add(list, core, w, h, 3, true, iz)
	else
		halo.Add(list, soft, w * 1.35, h * 1.35, 3, true, iz)
		halo.Add(list, core, w, h, math.max(passes or 4, 6), true, iz)
		halo.Add(list, core, 1, 1, 1, false, iz)
	end
end

function HS2_WH_Highlight(list, col, fillStrength, alpha, throughWalls)
	if not istable(list) or #list == 0 then return end
	local me = LocalPlayer()
	local targets, seen = {}, {}
	for _, ent in ipairs(list) do
		if IsValid(ent) and ent ~= me and not seen[ent] then
			if ent:IsPlayer() then
				local teamID = ent:Team()
				if not ent:Alive() or ent:GetObserverMode() ~= OBS_MODE_NONE
					or (teamID ~= TEAM_HS_KILLER and teamID ~= TEAM_HS_SURVIVOR) then continue end
			end
			seen[ent] = true
			targets[#targets + 1] = ent
		end
	end
	if #targets == 0 then return end
	local through = throughWalls ~= false
	if through then HS2_AuraFill(targets, col, fillStrength or 0.16) end
	HS2_AuraHalo(targets, col, 4, 4, 4, true, through, alpha)
end

hook.Add("PreDrawHalos", "HS2_AuraHalos", function()
	local me = LocalPlayer()
	if not IsValid(me) then return end
	local now = CurTime()

	local exposed = {}
	if me:Team() == TEAM_HS_SURVIVOR or (me:Team() == TEAM_HS_KILLER and me:GetNWFloat("HS2_NGExposedUntil", 0) > now) then
		for _, killer in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
			if (me:Team() == TEAM_HS_SURVIVOR or killer == me) and killer:GetNWFloat("HS2_NGExposedUntil", 0) > now then
				HS2_WH_AddPlayer(exposed, killer, TEAM_HS_KILLER, nil, killer == me)
			end
		end
	end
	HS2_WH_Highlight(exposed, Color(255, 255, 255), 0.16)

	-- LMS pulse: validate target lifetime and role before drawing.
	if HS2_WH then
		local e = HS2_WH.ent
		if not HS2_WH.endTime or now >= HS2_WH.endTime or not IsValid(e) or not e:IsPlayer()
			or not e:Alive() or e:GetObserverMode() ~= OBS_MODE_NONE
			or (HS2_WH.team and e:Team() ~= HS2_WH.team) then
			HS2_WH = nil
		elseif e ~= me then
			local list = {}
			HS2_WH_AddPlayer(list, e, HS2_WH.team)
			HS2_WH_Highlight(list, HS2_WH.color or HS2_AURA_RED, 0.2)
		end
	end

	-- Killer pill WH: server markers are direct target lists, not expanding scan areas.
	local pill = HS2.GetPillEnt(me)
	local ft = IsValid(pill) and pill.formTable or nil
	if me:Alive() and me:Team() == TEAM_HS_KILLER and ft
		and (ft.exe_initialize or ft.pr_initialize or ft.HandleAnimEvent_g_aooni or ft._bon_pill_ds
		or ft._bon_pill_ds_withered or me:GetNWBool("PRwallhaks", false)) then
		local list, prAll = {}, me:GetNWBool("PRwallhaks", false)
		for _, p in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
			local lit = prAll
				or (ft.exe_initialize and (p:GetNWFloat("HS2_WH_EXE", 0) > now or p:GetNWBool("EXETrap", false)))
				or (ft.pr_initialize and p:GetNWBool("PRwallhaksmod", false))
				or (ft.HandleAnimEvent_g_aooni and p:GetNWFloat("HS2_WH_ONI", 0) > now)
				or (ft._bon_pill_ds and p:GetNWFloat("HS2_WH_BON", 0) > now)
				or (ft._bon_pill_ds_withered and p:GetNWFloat("HS2_WH_BON", 0) > now)
			if lit then HS2_WH_AddPlayer(list, p, TEAM_HS_SURVIVOR) end
		end
		HS2_WH_Highlight(list, HS2_AURA_RED, 0.16)
	end

	-- LMS spectators see all living round players with the same team colours.
	if GetGlobalBool("HS2_LMS", false) and HS2_IsSpectatorCl(me) then
		local reds, greens = {}, {}
		for _, p in ipairs(player.GetAll()) do
			if p:Team() == TEAM_HS_KILLER then HS2_WH_AddPlayer(reds, p, TEAM_HS_KILLER)
			elseif p:Team() == TEAM_HS_SURVIVOR then HS2_WH_AddPlayer(greens, p, TEAM_HS_SURVIVOR) end
		end
		HS2_WH_Highlight(reds, HS2_AURA_RED, 0.22)
		HS2_WH_Highlight(greens, HS2_AURA_GREEN, 0.3)
		return
	end

	-- Double Trouble LMS: all living killers and survivors see the other round players.
	if GetGlobalBool("HS2_LMS", false) and not HS2_IsSpectatorCl(me) and me:Alive() then
		local reds, greens, nk = {}, {}, 0
		for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do if k:Alive() then nk = nk + 1 end end
		if nk >= 2 then
			local skip = HS2_WH and HS2_WH.ent
			for _, p in ipairs(player.GetAll()) do
				if p ~= skip then
					if p:Team() == TEAM_HS_KILLER then HS2_WH_AddPlayer(reds, p, TEAM_HS_KILLER)
					elseif p:Team() == TEAM_HS_SURVIVOR then HS2_WH_AddPlayer(greens, p, TEAM_HS_SURVIVOR) end
				end
			end
			HS2_WH_Highlight(reds, HS2_AURA_RED, 0.22)
			HS2_WH_Highlight(greens, HS2_AURA_GREEN, 0.3)
		end
	end
end)

-- LMS target pulses are local presentation state: clear them when the viewer or target dies/changes role.
local function HS2_ClearLocalLMSWH(ply)
	local me = LocalPlayer()
	if not IsValid(ply) or ply == me or (HS2_WH and HS2_WH.ent == ply) then HS2_WH = nil end
end
hook.Add("PlayerDeath", "HS2_LMSWHClear", HS2_ClearLocalLMSWH)
hook.Add("PlayerChangedTeam", "HS2_LMSWHClear", HS2_ClearLocalLMSWH)
hook.Add("OnPlayerChangedTeam", "HS2_LMSWHClearCompat", HS2_ClearLocalLMSWH)

--[[ DARK UI HELPERS ]]

local function HS2_RowPaint(self, w, h)
	-- строка ПОЛНОСТЬЮ закрашивает свою область -> старый текст при прокрутке не остаётся
	local c = HS2_ART
	if self:IsLineSelected() then
		surface.SetDrawColor(64, 56, 118, 255)
	elseif self:IsHovered() then
		surface.SetDrawColor(c.navyHi.r, c.navyHi.g, c.navyHi.b, 255)
	else
		surface.SetDrawColor(c.navy2.r, c.navy2.g, c.navy2.b, 255)
	end
	surface.DrawRect(0, 0, w, h)
	surface.SetDrawColor(108, 143, 182, 70)
	surface.DrawRect(0, h - 1, w, 1)
end

local function HS2_HeaderPaint(self, w, h)
	surface.SetDrawColor(108, 143, 182, 255)
	surface.DrawRect(0, 0, w, h)
	surface.SetDrawColor(20, 13, 33, 255)
	surface.DrawRect(0, h - 1, w, 1)
	surface.DrawRect(w - 1, 0, 1, h)
end

local function HS2_PaintLabel(lbl)
	if not IsValid(lbl) or lbl.HS2_Colored then return end

	lbl.HS2_Colored = true

	if lbl.SetTextColor then
		lbl:SetTextColor(Color(196, 233, 242))
	end
end

local function HS2_DarkList(list)
	if not IsValid(list) then return end

	list.hs2KeepPaint = true
	list.Paint = function(self, w, h)
		-- непрозрачная основа списка: область всегда очищается
		surface.SetDrawColor(20, 13, 33, 255)
		surface.DrawRect(0, 0, w, h)

		for _, col in pairs(self.Columns or {}) do
			if not col.HS2_Colored then
				col.HS2_Colored = true

				col.Paint = HS2_HeaderPaint
				local hb = col.Header
				if IsValid(hb) then
					hb.Paint = HS2_HeaderPaint
					hb.UpdateColours = function(b) b:SetTextStyleColor(Color(14, 22, 52)) end
					if hb.SetFont then hb:SetFont("HS2_ScoreSmall") end
				end
			end
		end

		for _, line in pairs(self:GetLines()) do
			if not line.HS2_Colored then
				line.HS2_Colored = true
				line.Paint = HS2_RowPaint
			end

			for _, lbl in pairs(line.Columns or {}) do
				HS2_PaintLabel(lbl)
			end

			for _, lbl in pairs(line:GetChildren()) do
				HS2_PaintLabel(lbl)
			end
		end

		if #self:GetLines() == 0 then
			local hint = HS2_TR("Нет данных", "No data", "Sem dados", "Sin datos")

			draw.SimpleText(hint, "HS2_ScoreSmall", w / 2, h / 2, Color(150, 150, 150, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	list.OnRowCreated = function(lst, line)
		line.Paint = HS2_RowPaint

		for _, lbl in pairs(line.Columns or {}) do
			HS2_PaintLabel(lbl)
		end

		for _, lbl in pairs(line:GetChildren()) do
			HS2_PaintLabel(lbl)
		end
	end
end

local function HS2_DarkTab(sheet, tab)
	if IsValid(sheet) then
		sheet.Paint = function(self, w, h)
			surface.SetDrawColor(HS2_ART.navy2)
			surface.DrawRect(0, 0, w, h)
		end
	end

	if not IsValid(tab) then return end

	local click = tab.DoClick
	tab.DoClick = function(self, ...)
		if not self:IsActive() then HS2_PlayUISound("tab") end
		if click then return click(self, ...) end
	end

	tab.Paint = function(self, w, h)
		if self:IsActive() then
			surface.SetDrawColor(HS2_ART.navyHi)
		else
			surface.SetDrawColor(HS2_ART.navy)
		end

		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(HS2_ART.steel)
		surface.DrawRect(0, h - 2, w, 2)
	end

	if tab.SetTextColor then
		tab:SetTextColor(color_white)
	end
end

--[[ Текстовые поля во фреймах с отключённой клавиатурой: включаем ввод на время фокуса ]]
-- r22: корень окна для ввода текста — DFrame (по Lua-классу: GetClassName() у DFrame не "DFrame")
-- или самая верхняя панель-попап. Нужен, чтобы при клике в поле забрать клавиатуру у игры.
HS2_TypeRoots = HS2_TypeRoots or {}
function HS2_TypeRoot(pnl)
	local world = vgui.GetWorldPanel()
	local p, top = pnl, nil
	while IsValid(p) and p ~= world do
		if p.ClassName == "DFrame" or p:GetClassName() == "DFrame" then return p end
		top = p
		p = p:GetParent()
	end
	return top
end

function HS2_MakeEntryTypable(entry)
	if not IsValid(entry) then return end

	local function FindFrame(pnl)
		return HS2_TypeRoot(pnl)
	end

	-- TextEntry сам ловит клик движком (OnMousePressed не всегда вызывается),
	-- поэтому клавиатуру включаем по OnGetFocus и страхуемся в Think
	local function Enable(self)
		local fr = FindFrame(self)
		if not IsValid(fr) then return end
		fr:SetMouseInputEnabled(true)
		if not fr:IsKeyboardInputEnabled() then
			fr:SetKeyboardInputEnabled(true)
			HS2_TypeRoots[fr] = RealTime() + 0.3
			self:RequestFocus()
		end
	end

	local baseMouse = entry.OnMousePressed
	entry.OnMousePressed = function(self, code)
		Enable(self)
		self:RequestFocus()
		if baseMouse then baseMouse(self, code) end
	end

	local baseGet = entry.OnGetFocus
	entry.OnGetFocus = function(self)
		Enable(self)
		if baseGet then baseGet(self) end
	end

	local baseThink = entry.Think
	entry.Think = function(self)
		if self:HasFocus() then Enable(self) end
		if baseThink then baseThink(self) end
	end

	local baseLose = entry.OnLoseFocus
	entry.OnLoseFocus = function(self)
		if baseLose then baseLose(self) end
		local fr = FindFrame(self)
		if IsValid(fr) then
			timer.Simple(0, function()
				if not IsValid(fr) then return end
				local focus = vgui.GetKeyboardFocus()
				local focusedFrame = IsValid(focus) and FindFrame(focus) or nil
				if focusedFrame ~= fr then fr:SetKeyboardInputEnabled(false) end
			end)
		end
	end
end

-- r22: во ВСЕХ наших меню (кроме спавн-меню F1 и C-меню — у них своё) клик по полю ввода
-- забирает клавиатуру: ходьба останавливается и можно печатать. Enter, Esc или клик мимо —
-- клавиатура снова у игры и можно ходить.
local function HS2_IsTypeEntry(p)
	if not IsValid(p) then return false end
	if p.ClassName == "DTextEntry" or p.ClassName == "DNumberWang" then return true end
	return p:GetClassName() == "TextEntry"
end

local function HS2_TypeGrab(entry)
	if not HS2_IsTypeEntry(entry) or not entry:IsEnabled() then return end
	local root = HS2_TypeRoot(entry)
	if not IsValid(root) or root.hs2NoAutoType or root == g_SpawnMenu or root == g_ContextMenu then return end
	if not root:IsVisible() or not root:IsMouseInputEnabled() then return end -- не меню, а элемент HUD
	if root:IsKeyboardInputEnabled() then return end
	root:SetKeyboardInputEnabled(true)
	HS2_TypeRoots[root] = RealTime() + 0.3
	entry:RequestFocus()
end

hook.Add("OnTextEntryGetFocus", "HS2_TypeFocusGrab", function(entry) HS2_TypeGrab(entry) end)

local hs2TypeMouseWas = false
hook.Add("Think", "HS2_TypeFocusAuto", function()
	local down = input.IsMouseDown(MOUSE_LEFT)
	if down and not hs2TypeMouseWas then HS2_TypeGrab(vgui.GetHoveredPanel()) end
	hs2TypeMouseWas = down

	if not next(HS2_TypeRoots) then return end
	local focus = vgui.GetKeyboardFocus()
	if HS2_IsTypeEntry(focus) and input.IsKeyDown(KEY_ESCAPE) then
		focus:KillFocus()
		focus = nil
	end
	local now = RealTime()
	for root, grace in pairs(HS2_TypeRoots) do
		if not IsValid(root) then
			HS2_TypeRoots[root] = nil
		elseif now > (tonumber(grace) or 0) and not (HS2_IsTypeEntry(focus) and HS2_TypeRoot(focus) == root) then
			root:SetKeyboardInputEnabled(false)
			HS2_TypeRoots[root] = nil
		end
	end
end)

--[[ MENU (O) ]]

local function HS2_FormatTime(seconds)
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = math.floor(seconds % 60)

	return h .. "h " .. m .. "m " .. s .. "s"
end

-- разделы отдельного окна персонажей (hs2_charmenu.lua), на которые ведут иконки O-меню
local HS2_MENU_JUMPS = { chars = "killer", shop = "shop", emotes = "emote" }

-- openTab: "binds" — сразу открыть вкладку; "chars" / "shop" / "emotes" — сразу окно персонажей
function HS2_OpenMenu(openTab)
	if HS2_MENU_JUMPS[openTab] and HS2_OpenCharMenu then
		HS2_OpenCharMenu(HS2_MENU_JUMPS[openTab])
		return
	end
	if HS2_CloseCharMenu then HS2_CloseCharMenu() end

	if IsValid(HS2_MenuFrame) then
		HS2_MenuFrame:Remove()
		HS2_MenuFrame = nil
		HS2_MenuSheets = nil
		HS2_MenuSheet = nil
		HS2_MenuList = nil
	end

	local w = math.min(ScrW() - 80, 900)
	local h = math.min(ScrH() - 80, 640)

	local frame = vgui.Create("DFrame")
	frame:SetSize(w, h)
	frame:Center()
	frame:SetTitle(HS2_T("menu_title"))
	frame:SetDraggable(true)
	frame:ShowCloseButton(true)
	frame:SetSizable(true)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	HS2_UIFrameSounds(frame)

	frame.Paint = function(self, ww, hh)
		surface.SetDrawColor(HS2_ART.navy2)
		surface.DrawRect(0, 0, ww, hh)
	end

	frame.OnClose = function()
		timer.Remove("HS2_MenuRefresh")
	end

	HS2_MenuFrame = frame

	local sheet = vgui.Create("DPropertySheet", frame)
	sheet:Dock(FILL)

	sheet.Paint = function(self, ww, hh)
		surface.SetDrawColor(HS2_ART.navy2)
		surface.DrawRect(0, 0, ww, hh)
	end

	local function NewTab(nameKey)
		local pnl = vgui.Create("DPanel", sheet)

		pnl.Paint = function(self, w2, h2)
			surface.SetDrawColor(HS2_ART.navy2)
			surface.DrawRect(0, 0, w2, h2)
		end

		local scroll = vgui.Create("DScrollPanel", pnl)
		scroll:Dock(FILL)

		scroll.Paint = function(self, w2, h2)
			surface.SetDrawColor(HS2_ART.navy2)
			surface.DrawRect(0, 0, w2, h2)
		end

		local tabData = sheet:AddSheet(HS2_T(nameKey), pnl)
		HS2_DarkTab(sheet, tabData and tabData.Tab or nil)

		return scroll
	end

	local function NewTabPlain(nameKey)
		local pnl = vgui.Create("DPanel", sheet)

		pnl.Paint = function(self, w2, h2)
			surface.SetDrawColor(HS2_ART.navy2)
			surface.DrawRect(0, 0, w2, h2)
		end

		local tabData = sheet:AddSheet(HS2_T(nameKey), pnl)
		HS2_DarkTab(sheet, tabData and tabData.Tab or nil)

		return pnl, tabData and tabData.Tab
	end

	-- иконка вкладки (скин myhud: materials/hs2/hud/<icon>_enable/_disable.png)
	local function TabIcon(tab, icon, nameKey)
		if not IsValid(tab) then return end
		tab.hs2Icon = icon
		tab:SetTooltip(HS2_T(nameKey))
	end

	-- «Персонажи» (с эмоциями внутри, r16) / «Магазин»: не вкладки, а кнопки — закрывают O-меню и открывают окно персонажей
	local function JumpTab(nameKey, icon, section)
		local _, tab = NewTabPlain(nameKey)
		TabIcon(tab, icon, nameKey)
		if IsValid(tab) then
			tab.DoClick = function()
				if HS2_PlayUISound then HS2_PlayUISound("click") end
				if HS2_OpenCharMenu then HS2_OpenCharMenu(section) end
			end
		end
	end

	local profileScroll = NewTab("tab_profile")
	TabIcon(sheet:GetItems()[1] and sheet:GetItems()[1].Tab, "icon_profile", "tab_profile")
	local playersPanel, playersTab = NewTabPlain("tab_players")
	TabIcon(playersTab, "icon_people", "tab_players")
	JumpTab("tab_characters", "icon_characters", "killer")
	JumpTab("tab_shop", "icon_shop", "shop")
	local modelsPanel, modelsTab = NewTabPlain("tab_models")
	TabIcon(modelsTab, "icon_models", "tab_models")
	local settingsScroll = NewTab("tab_settings")
	local settingsTab = sheet:GetItems()[#sheet:GetItems()].Tab
	TabIcon(settingsTab, "icon_settings", "tab_settings")
	local bindsPanel, bindsTab = NewTabPlain("tab_binds")
	TabIcon(bindsTab, "icon_binds", "tab_binds")
	HS2_BuildBindsTab(bindsPanel)
	-- r15: «Что нового» — отдельная плашка, закрывает O-меню и открывает его обратно при закрытии changelog
	local _, logTab = NewTabPlain("tab_changelog")
	TabIcon(logTab, "icon_changelog", "tab_changelog")
	if IsValid(logTab) then
		logTab.DoClick = function()
			if HS2_PlayUISound then HS2_PlayUISound("click") end
			local menuFrame = HS2_MenuFrame
			if IsValid(menuFrame) then menuFrame:Remove() end
			HS2_MenuFrame = nil
			HS2_OpenChangelog(function()
				if HS2_OpenMenu then HS2_OpenMenu() end
			end)
		end
	end

	local modelsBtn = vgui.Create("DButton", modelsPanel)
	modelsBtn:Dock(TOP)
	modelsBtn:SetTall(60)
	modelsBtn:DockMargin(10, 10, 10, 0)
	modelsBtn:SetText(HS2_T("models_open"))

	modelsBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_OpenModelBrowser()
	end

	-- 3-е лицо и язык настраиваются во вкладке «Настройки» (дубли из профиля убраны)

	local list = vgui.Create("DListView", playersPanel)
	list:Dock(FILL)
	list:AddColumn(HS2_T("col_name"))
	list:AddColumn(HS2_T("col_money"))
	list:AddColumn(HS2_T("col_slevel"))
	list:AddColumn(HS2_T("col_klevel"))
	list:AddColumn(HS2_T("col_malice"))
	list:AddColumn(HS2_T("col_playtime"))

	HS2_DarkList(list)
	HS2_MenuList = list

	local function AddSettingCheck(parent, label, cvar)
		local chk = vgui.Create("DCheckBoxLabel", parent)
		chk:Dock(TOP)
		chk:SetTall(30)
		chk:DockMargin(10, 6, 10, 0)
		chk:SetText(label)
		chk:SetTextColor(HS2_UI.menuText)
		chk:SetChecked(GetConVarNumber(cvar) == 1)

		chk.OnChange = function(pnl, val)
			RunConsoleCommand(cvar, val and "1" or "0")
			HS2_PlayUISound("click")
		end
	end

	local setLangPanel = vgui.Create("DPanel", settingsScroll)
	setLangPanel:Dock(TOP)
	setLangPanel:SetTall(40)
	setLangPanel:SetPaintBackground(false)

	local setLangLabel = vgui.Create("DLabel", setLangPanel)
	setLangLabel:Dock(LEFT)
	setLangLabel:SetWide(90)
	setLangLabel:SetText(HS2_T("lang_label"))
	setLangLabel:SetFont(HS2_UI.fontSmall)
	setLangLabel:SetTextColor(HS2_UI.menuText)

	local setRuBtn = vgui.Create("DButton", setLangPanel)
	setRuBtn:Dock(LEFT)
	setRuBtn:SetWide(60)
	setRuBtn:SetText("RU")

	setRuBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_SetLanguage("ru")
		timer.Simple(0.2, HS2_OpenMenu)
	end

	local setEnBtn = vgui.Create("DButton", setLangPanel)
	setEnBtn:Dock(LEFT)
	setEnBtn:SetWide(60)
	setEnBtn:SetText("EN")

	setEnBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_SetLanguage("en")
		timer.Simple(0.2, HS2_OpenMenu)
	end

	local setAutoBtn = vgui.Create("DButton", setLangPanel)
	setAutoBtn:Dock(LEFT)
	setAutoBtn:DockMargin(6, 0, 0, 0)
	setAutoBtn:SetWide(90)
	setAutoBtn:SetText(HS2_TR("Авто", "Auto"))
	setAutoBtn:SetTooltip(HS2_TR("Язык как в Garry's Mod (gmod_language)", "Same language as Garry's Mod (gmod_language)"))

	setAutoBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_SetLanguage("auto")
		timer.Simple(0.2, HS2_OpenMenu)
	end

	local setPtBtn = vgui.Create("DButton", setLangPanel)
	setPtBtn:Dock(LEFT)
	setPtBtn:SetWide(60)
	setPtBtn:SetText("PT")

	setPtBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_SetLanguage("pt")
		timer.Simple(0.2, HS2_OpenMenu)
	end

	local setEsBtn = vgui.Create("DButton", setLangPanel)
	setEsBtn:Dock(LEFT)
	setEsBtn:SetWide(60)
	setEsBtn:SetText("ES")

	setEsBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_SetLanguage("es")
		timer.Simple(0.2, HS2_OpenMenu)
	end

	AddSettingCheck(settingsScroll, HS2_T("set_chase"), "hs2_cl_chase")
	AddSettingCheck(settingsScroll, HS2_T("set_ambient"), "hs2_cl_ambient")
	AddSettingCheck(settingsScroll, HS2_T("set_lyrics"), "hs2_cl_lyrics")
	AddSettingCheck(settingsScroll, HS2_T("set_lmsfx"), "hs2_cl_lmsfx")
	AddSettingCheck(settingsScroll, HS2_T("set_intro"), "hs2_cl_intro")
	AddSettingCheck(settingsScroll, HS2_T("set_welcome"), "hs2_cl_welcome")
	AddSettingCheck(settingsScroll, HS2_T("set_abilhud"), "hs2_cl_abilhud")
	AddSettingCheck(settingsScroll, HS2_T("set_attack_hitboxes"), "hs2_cl_attack_hitboxes")
	AddSettingCheck(settingsScroll, HS2_T("set_own_hitbox"), "hs2_cl_own_hitbox")
	AddSettingCheck(settingsScroll, HS2_T("set_emote_music"), "hs2_cl_emote_music")
	AddSettingCheck(settingsScroll, HS2_T("set_fpsping"), "hs2_cl_fpsping")
	AddSettingCheck(settingsScroll, HS2_T("set_crossstam"), "hs2_cl_crossstam")
	AddSettingCheck(settingsScroll, HS2_T("set_viewpunch"), "hs2_bust_viewpunch")
	AddSettingCheck(settingsScroll, HS2_T("set_chatclear"), "hs2_cl_chatclear")
	AddSettingCheck(settingsScroll, HS2_T("set_vc_toggle"), "hs2_vc_toggle")

	local function AddSettingSlider(label, cvar, tip)
		local num = vgui.Create("DNumSlider", settingsScroll)
		num:Dock(TOP)
		num:SetTall(40)
		num:DockMargin(10, 4, 10, 0)
		num:SetText(label)
		num:SetMin(0)
		num:SetMax(100)
		num:SetDecimals(0)
		num:SetValue(GetConVarNumber(cvar) * 100)

		if num.Label then
			num.Label:SetTextColor(HS2_UI.menuText)
		end

		num.OnValueChanged = function(pnl, val)
			RunConsoleCommand(cvar, tostring(math.Clamp(val, 0, 100) / 100))
		end

		if tip then
			num:SetTooltip(tip)
			for _, ch in ipairs(num:GetChildren()) do ch:SetTooltip(tip) end
		end
	end

	AddSettingSlider(HS2_T("set_vol_master"), "hs2_vol_master")
	AddSettingSlider(HS2_T("set_vol_chase"), "hs2_vol_chase")
	AddSettingSlider(HS2_T("set_vol_ambient"), "hs2_vol_ambient")
	AddSettingSlider(HS2_T("set_vol_lms"), "hs2_vol_lms")
	AddSettingSlider(HS2_T("set_vol_ui"), "hs2_vol_ui")
	AddSettingSlider(HS2_T("set_vol_fx"), "hs2_vol_fx")
	AddSettingSlider(HS2_T("set_vol_emotes"), "hs2_vol_emotes")
	AddSettingSlider(HS2_T("set_nv_killer"), "hs2_nv_killer", HS2_T("tip_nv_killer"))
	AddSettingSlider(HS2_T("set_nv_spec"), "hs2_nv_spec", HS2_T("tip_nv_spec"))
	AddSettingSlider(HS2_T("set_nv_vignette"), "hs2_nv_vignette", HS2_T("tip_nv_vignette"))
	AddSettingSlider(HS2_T("set_nv_grain"), "hs2_nv_grain", HS2_T("tip_nv_grain"))

	local voiceHint = vgui.Create("DLabel", settingsScroll)
	voiceHint:Dock(TOP)
	voiceHint:DockMargin(10, 6, 10, 0)
	voiceHint:SetFont("HS2_Tiny")
	voiceHint:SetTextColor(Color(225, 225, 225))
	voiceHint:SetText(HS2_T("set_voice_hint"))
	voiceHint:SetWrap(true)
	voiceHint:SetAutoStretchVertical(true)

	local tpChk = vgui.Create("DCheckBoxLabel", settingsScroll)
	tpChk:Dock(TOP)
	tpChk:SetTall(30)
	tpChk:DockMargin(10, 6, 0, 0)
	tpChk:SetText(HS2_T("set_tp"))
	tpChk:SetTextColor(HS2_UI.menuText)
	tpChk:SetConVar("hs2_tp_enabled")

	tpChk.OnChange = function()
		HS2_PlayUISound("click")
	end

	-- камера 3-го лица (hs2_emotes.lua): через плечо, плавно, не в стены
	local langPt = HS2_LangOf and HS2_LangOf(LocalPlayer()) or "en"
	for _, s in ipairs({
		{ HS2_TR("Камера: дистанция", "Camera distance", "Distância da câmera", "Distancia de la cámara"), "hs2_tp_dist", 40, 140 },
		{ HS2_TR("Камера: смещение к плечу", "Shoulder offset", "Deslocamento do ombro", "Desplazamiento del hombro"), "hs2_tp_side", 0, 40 },
		{ HS2_TR("Камера: высота", "Camera height", "Altura da câmera", "Altura de la cámara"), "hs2_tp_up", -10, 30 },
		{ HS2_TR("Камера: плавность (больше — резче)", "Follow speed", "Velocidade de acompanhamento (mais — mais rápido)", "Velocidad de seguimiento (más — más rápido)"), "hs2_tp_smooth", 3, 30 },
	}) do
		local sl = vgui.Create("DNumSlider", settingsScroll)
		sl:Dock(TOP)
		sl:SetTall(30)
		sl:DockMargin(10, 2, 10, 0)
		sl:SetText(s[1])
		sl:SetMinMax(s[3], s[4])
		sl:SetDecimals(0)
		sl:SetConVar(s[2])
		if IsValid(sl.Label) then sl.Label:SetTextColor(HS2_UI.menuText) end
	end
	AddSettingCheck(settingsScroll, HS2_TR("Камера пилла тоже через плечо", "Over-the-shoulder camera in pills", "Câmera sobre ombro também nas pílulas", "Cámara sobre el hombro también en píldoras"), "hs2_tp_pill_side")

	local keysHint = vgui.Create("DLabel", settingsScroll)
	keysHint:Dock(TOP)
	keysHint:DockMargin(10, 8, 10, 0)
	keysHint:SetFont("HS2_Tiny")
	keysHint:SetTextColor(Color(225, 225, 225))
	keysHint:SetText(HS2_TR("Все клавиши режима (меню, эмоции, 3-е лицо, фонарик, способности пилла) — во вкладке «Бинды».",
		"All gamemode keys (menus, emotes, third person, flashlight, pill abilities) are in the Binds tab.",
		"Todas as teclas do modo (menus, emotes, terceira pessoa, lanterna, habilidades de pílula) estão na aba Teclas.",
		"Todas las teclas del modo (menús, emotes, tercera persona, linterna, habilidades de píldora) están en la pestaña Teclas."))
	keysHint:SetWrap(true)
	keysHint:SetAutoStretchVertical(true)

	local setHint = vgui.Create("DLabel", settingsScroll)
	setHint:Dock(TOP)
	setHint:DockMargin(10, 10, 10, 0)
	setHint:SetFont("HS2_Tiny")
	setHint:SetTextColor(Color(225, 225, 225))
	setHint:SetText(HS2_T("set_hint"))
	setHint:SetWrap(true)
	setHint:SetAutoStretchVertical(true)

	HS2_MenuSheets = { profile = profileScroll, players = playersPanel }
	HS2_MenuSheet = sheet

	if openTab == "binds" and IsValid(bindsTab) then sheet:SetActiveTab(bindsTab) end
	if openTab == "settings" and IsValid(settingsTab) then sheet:SetActiveTab(settingsTab) end

	HS2_RequestCosmetics()

	net.Start("HS2_MenuRequest")
	net.SendToServer()

	timer.Create("HS2_MenuRefresh", 2, 0, function()
		if IsValid(HS2_MenuFrame) then
			net.Start("HS2_MenuRequest")
			net.SendToServer()
		else
			timer.Remove("HS2_MenuRefresh")
		end
	end)
end

-- HS2_NGReveal обрабатывает hs2_nightguard.lua (notice + звук); старый дубль с cball_explode убран

net.Receive("HS2_MenuData", function()
	local data = net.ReadTable() or {}

	local sig = #data

	for _, row in ipairs(data) do
		sig = sig .. "|" .. tostring(row.sid) .. ":" .. tostring(row.name) .. ":" .. tostring(row.bot)
			.. ":" .. tostring(row.money) .. ":" .. tostring(row.candy) .. ":" .. tostring(row.malice)
			.. ":" .. tostring(row.xp_surv) .. ":" .. tostring(row.level_surv)
			.. ":" .. tostring(row.xp_kill) .. ":" .. tostring(row.level_kill)
			.. ":" .. tostring(row.playtime) .. ":" .. tostring(row.rounds)
			.. ":" .. tostring(row.wins_survivor) .. ":" .. tostring(row.wins_killer)
			.. ":" .. tostring(row.kills) .. ":" .. tostring(row.deaths) .. ":" .. tostring(row.lms_survived)
			.. ":" .. tostring(row.equipped_surv) .. ":" .. tostring(row.equipped_kill) .. ":" .. tostring(row.cosmetic)
	end

	if sig == HS2_LastMenuSig and IsValid(HS2_MenuList) and #HS2_MenuList:GetLines() == #data then
		for _, row in ipairs(data) do
			if row.sid == LocalPlayer():SteamID64() then
				HS2_MyData = row
				break
			end
		end

		return
	end

	HS2_LastMenuSig = sig
	HS2_PlayersData = data

	if not IsValid(HS2_MenuFrame) or not HS2_MenuSheets then return end

	local mySid = LocalPlayer():SteamID64()
	local me = nil

	for _, row in ipairs(data) do
		if row.sid == mySid then
			me = row
		end
	end

	HS2_MyData = me

	local panel = HS2_MenuSheets.profile
	panel:Clear()

	if me then
		local lines = {
			HS2_T("profile_name", me.name),
			HS2_T("profile_money", me.money),
			HS2_T("profile_malice", me.malice),
			"",
			HS2_T("profile_surv_level", me.level_surv),
			HS2_T("profile_surv_xp", me.xp_surv, 100 * me.level_surv * me.level_surv),
			HS2_T("profile_kill_level", me.level_kill),
			HS2_T("profile_kill_xp", me.xp_kill, 100 * me.level_kill * me.level_kill),
			"",
			HS2_T("profile_surv_wins", me.wins_survivor),
			HS2_T("profile_kill_wins", me.wins_killer),
			HS2_T("profile_lms", me.lms_survived),
			HS2_T("profile_kills", me.kills),
			HS2_T("profile_deaths", me.deaths),
			HS2_T("profile_playtime", HS2_FormatTime(me.playtime))
		}

		table.insert(lines, 4, HS2_T("profile_candy", me.candy or 0))

		for _, text in ipairs(lines) do
			local label = vgui.Create("DLabel", panel)
			label:Dock(TOP)
			label:DockMargin(10, 0, 10, 2)
			label:SetText(text)
			label:SetFont(HS2_UI.fontSmall)
			label:SetTextColor(HS2_UI.menuText)

			if text == "" then
				label:SetTall(12)
			else
				label:SetTall(26)
			end
		end
	end

	-- после Clear()+новых меток холст DScrollPanel оставался высотой 0 -> текст был обрезан,
	-- пока перетаскивание не вызывало перерасчёт. Пересчитываем сразу.
	if IsValid(panel) then
		panel:InvalidateLayout(true)
		if panel.GetCanvas and IsValid(panel:GetCanvas()) then panel:GetCanvas():InvalidateLayout(true) end
	end

	if IsValid(HS2_MenuList) then
		HS2_MenuList:Clear()

		for _, row in ipairs(data) do
			HS2_MenuList:AddLine(row.name, row.money, row.level_surv, row.level_kill, row.malice, HS2_FormatTime(row.playtime))
		end
	end

end)

--[[ ADMIN MENU (P) ]]

function HS2_AdminSend(action, target, field)
	net.Start("HS2_AdminCmd")
	net.WriteString(action)
	net.WriteString(target or "")
	net.WriteString(field or "")
	net.SendToServer()
end


--[[ Сервер-авторитетные значения настроек для P-меню ]]
HS2_SrvCV = HS2_SrvCV or {}
HS2_AdminCVSet = HS2_AdminCVSet or {}

-- Чтение значений для P-меню: реплицированные конвары уже несут серверное значение;
-- присланное сервером (HS2_SettingsData) используется только если конвара на клиенте нет.
function HS2_CVVal(cvar, def)
	local cv = GetConVar(cvar)
	if cv then return cv:GetFloat() end
	if HS2_SrvCV[cvar] ~= nil then return tonumber(HS2_SrvCV[cvar]) or 0 end
	return def or 0
end

-- ВАЖНО: регистрацию НЕ вызываем сразу (раньше это и падало с SetValue),
-- значения применяются асинхронно, когда придёт HS2_SettingsData.
function HS2_RegCV(cvar, fn)
	HS2_AdminCVSet[cvar] = fn
end

function HS2_SettingsRequest()
	local ok = pcall(net.Start, "HS2_SettingsReq")
	if ok then net.SendToServer() end
end

-- r16: свои умолчания админа с сервера (data/hs2_defaults.json)
HS2_CustomDefs = HS2_CustomDefs or {}
net.Receive("HS2_DefaultsData", function()
	HS2_CustomDefs = net.ReadTable() or {}
end)

net.Receive("HS2_SettingsData", function()
	local t = net.ReadTable() or {}

	for k, v in pairs(t) do
		HS2_SrvCV[k] = v
	end

	for cvar, fn in pairs(HS2_AdminCVSet) do
		if HS2_SrvCV[cvar] ~= nil and fn then
			local ok = pcall(fn, tonumber(HS2_SrvCV[cvar]) or 0)
			if not ok then HS2_AdminCVSet[cvar] = nil end
		end
	end
end)

-- предзагрузка значений сразу после входа, чтобы первое же открытие P показывало правду
hook.Add("InitPostEntity", "HS2_SettingsPrefetch", function()
	timer.Simple(2, function()
		HS2_SettingsRequest()
	end)
end)

function HS2_OpenAdminMenu()
	local ply = LocalPlayer()

	if not IsValid(ply) or not ply:IsAdmin() then return end

	if IsValid(HS2_AdminFrame) then
		HS2_AdminFrame:Remove()
		HS2_AdminFrame = nil
	end

	local frame = vgui.Create("DFrame")
	frame:SetSize(math.min(ScrW() - 40, 860), math.min(ScrH() - 40, 660))
	frame:Center()
	frame:SetTitle(HS2_T("admin_title"))
	frame:SetDraggable(true)
	frame:ShowCloseButton(true)
	frame:SetSizable(true)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	HS2_UIFrameSounds(frame)
	HS2_SetUI_Frame(frame)

	HS2_AdminFrame = frame
	HS2_SettingsRequest()

	local sheet = vgui.Create("DPropertySheet", frame)
	sheet:Dock(FILL)

	sheet.Paint = function(self, w, h)
		surface.SetDrawColor(28, 28, 34, 255)
		surface.DrawRect(0, 0, w, h)
	end

	local function NewTab(nameKey)
		local pnl = vgui.Create("DPanel", sheet)

		pnl.Paint = function(self, w, h)
			surface.SetDrawColor(30, 30, 36, 255)
			surface.DrawRect(0, 0, w, h)
		end

		local scroll = vgui.Create("DScrollPanel", pnl)
		scroll:Dock(FILL)

		scroll.Paint = function(self, w, h)
			surface.SetDrawColor(30, 30, 36, 255)
			surface.DrawRect(0, 0, w, h)
		end

		local tabData = sheet:AddSheet(HS2_T(nameKey), pnl)
		HS2_DarkTab(sheet, tabData and tabData.Tab or nil)
		-- r24: ключ вкладки для боковой панели; у вкладок действий — шапка как у «Настроек сервера»
		pnl.hs2TabKey = nameKey
		pnl.hs2Scroll = scroll
		if HS2_SetUI_ActPage and string.find(nameKey, "admin_tab_set_", 1, true) ~= 1 then HS2_SetUI_ActPage(scroll, nameKey) end

		return scroll
	end

	local function AddAction(parent, nameKey, descKey, needsTarget, needsField, run)
		local row = vgui.Create("DPanel", parent)
		row:Dock(TOP)
		row:DockMargin(5, 5, 5, 5)
		row:SetTall(needsTarget and 90 or 60)

		row.Paint = function(self, w, h)
			surface.SetDrawColor(45, 45, 52, 255)
			surface.DrawRect(0, 0, w, h)
		end
		if HS2_SetUI_Card then HS2_SetUI_Card(row) end

		local title = vgui.Create("DLabel", row)
		title:Dock(TOP)
		title:DockMargin(8, 6, 8, 0)
		title:SetText(HS2_T(nameKey))
		title:SetFont(HS2_UI.fontSmall)
		title:SetTextColor(HS2_UI.menuText)

		local desc = vgui.Create("DLabel", row)
		desc:Dock(TOP)
		desc:DockMargin(8, 2, 8, 4)
		desc:SetText(HS2_T(descKey))
		desc:SetFont("HS2_Tiny")
		desc:SetTextColor(Color(160, 160, 160))

		local controls = vgui.Create("DPanel", row)
		controls:Dock(BOTTOM)
		controls:SetTall(26)
		controls:SetPaintBackground(false)

		local targetEntry = nil
		local fieldCombo = nil

		if needsTarget then
			targetEntry = vgui.Create("DComboBox", controls)
			targetEntry:Dock(LEFT)
			targetEntry:SetWide(160)

			for _, pl in ipairs(player.GetAll()) do
				targetEntry:AddChoice(pl:Nick(), pl:Nick())
			end

			targetEntry:ChooseOptionID(1)
		end

		if needsField then
			fieldCombo = vgui.Create("DComboBox", controls)
			fieldCombo:Dock(LEFT)
			fieldCombo:SetWide(120)

			local fields = {
				{ "all", "field_all" },
				{ "money", "field_money" },
				{ "malice", "field_malice" },
				{ "xp", "field_xp" },
				{ "kills", "field_kills" },
				{ "deaths", "field_deaths" },
				{ "playtime", "field_playtime" },
				{ "wins", "field_wins" }
			}

			for _, f in ipairs(fields) do
				fieldCombo:AddChoice(HS2_T(f[2]), f[1])
			end

			fieldCombo:ChooseOptionID(1)
		end

		local btn = vgui.Create("DButton", controls)
		btn:Dock(RIGHT)
		btn:SetWide(120)
		btn:SetText(HS2_T("admin_run"))

		btn.DoClick = function()
			HS2_PlayUISound("click")

			local target = targetEntry and targetEntry:GetOptionData(targetEntry:GetSelectedID() or 1) or ""
			local field = fieldCombo and fieldCombo:GetOptionData(fieldCombo:GetSelectedID() or 1) or ""

			run(target, field)
		end

		-- r24: карточка в едином стиле: заголовок и описание слева, кнопка справа, опасное — красным
		if HS2_SetUI_Action then HS2_SetUI_Action(row, title, desc, nameKey) end
	end

	local tRound = NewTab("admin_tab_round")

	AddAction(tRound, "admin_start", "admin_start_desc", false, false, function()
		HS2_AdminSend("start")
	end)

	AddAction(tRound, "admin_stop", "admin_stop_desc", false, false, function()
		HS2_AdminSend("stop")
	end)

	AddAction(tRound, "admin_setkiller", "admin_setkiller_desc", true, false, function(target)
		HS2_AdminSend("setkiller", target)
	end)

	-- r49: выбор ИМЕННО второго киллера. Первого назначает обычная кнопка выше
	-- или режим по числу игроков; здесь админ говорит, кто будет вторым.
	AddAction(tRound, "admin_setkiller2",
		"Второй киллер в следующем раунде: Double Trouble включится, выбранный игрок станет вторым киллером рядом с первым.",
		true, false, function(target)
			HS2_AdminSend("setkiller2", target)
		end)

	AddAction(tRound, "admin_revive", "admin_revive_desc", true, false, function(target)
		HS2_AdminSend("revive", target)
	end)

	AddAction(tRound, "admin_double_on", "admin_double_on_desc", false, false, function()
		HS2_AdminSend("double", "1")
	end)

	AddAction(tRound, "admin_double_off", "admin_double_off_desc", false, false, function()
		HS2_AdminSend("double", "0")
	end)


	local tPlayers = NewTab("admin_tab_players")

	AddAction(tPlayers, "admin_reset", "admin_reset_desc", true, true, function(target, field)
		HS2_AdminSend("reset", target, field)
	end)

	local tSpawns = NewTab("admin_tab_spawns")

	AddAction(tSpawns, "admin_spawn_add_waiting", "admin_spawn_add_waiting_desc", false, false, function()
		HS2_AdminSend("spawn_add", "waiting")
	end)

	AddAction(tSpawns, "admin_spawn_add_survivor", "admin_spawn_add_survivor_desc", false, false, function()
		HS2_AdminSend("spawn_add", "survivor")
	end)

	AddAction(tSpawns, "admin_spawn_add_killer", "admin_spawn_add_killer_desc", false, false, function()
		HS2_AdminSend("spawn_add", "killer")
	end)

	AddAction(tSpawns, "admin_spawn_clear", "admin_spawn_clear_desc", false, false, function()
		HS2_AdminSend("spawn_clear", "all")
	end)

	AddAction(tSpawns, "admin_spawn_clear_waiting", "admin_spawn_clear_waiting_desc", false, false, function()
		HS2_AdminSend("spawn_clear", "waiting")
	end)

	AddAction(tSpawns, "admin_spawn_clear_survivor", "admin_spawn_clear_survivor_desc", false, false, function()
		HS2_AdminSend("spawn_clear", "survivor")
	end)

	AddAction(tSpawns, "admin_spawn_clear_killer", "admin_spawn_clear_killer_desc", false, false, function()
		HS2_AdminSend("spawn_clear", "killer")
	end)

	AddAction(tSpawns, "admin_spawn_editor", "admin_spawn_editor_desc", false, false, function()
		net.Start("HS2_Editor")
		net.SendToServer()
	end)

	local tTasks = NewTab("admin_tab_tasks")

	AddAction(tTasks, "admin_task_add", "admin_task_add_desc", false, false, function()
		HS2_AdminSend("task_add")
	end)

	AddAction(tTasks, "admin_task_clear", "admin_task_clear_desc", false, false, function()
		HS2_AdminSend("task_clear")
	end)

	if ply:IsAdmin() then
		local tMoney = NewTab("admin_tab_money")

		local rowM = vgui.Create("DPanel", tMoney)
		rowM:Dock(TOP)
		rowM:DockMargin(5, 5, 5, 5)
		rowM:SetTall(90)

		rowM.Paint = function(self, w, h)
			surface.SetDrawColor(45, 45, 52, 255)
			surface.DrawRect(0, 0, w, h)
		end
		if HS2_SetUI_Card then HS2_SetUI_Card(rowM) end

		local mTitle = vgui.Create("DLabel", rowM)
		mTitle:Dock(TOP)
		mTitle:DockMargin(8, 6, 8, 0)
		mTitle:SetText(HS2_T("admin_give_money"))
		mTitle:SetFont(HS2_UI.fontSmall)
		mTitle:SetTextColor(HS2_UI.menuText)

		local mDesc = vgui.Create("DLabel", rowM)
		mDesc:Dock(TOP)
		mDesc:DockMargin(8, 2, 8, 4)
		mDesc:SetText(HS2_T("admin_give_money_desc"))
		mDesc:SetFont("HS2_Tiny")
		mDesc:SetTextColor(Color(160, 160, 160))

		local mControls = vgui.Create("DPanel", rowM)
		mControls:Dock(BOTTOM)
		mControls:SetTall(26)
		mControls:SetPaintBackground(false)

		local mNick = vgui.Create("DComboBox", mControls)
		mNick:Dock(LEFT)
		mNick:SetWide(160)

		for _, pl in ipairs(player.GetAll()) do
			mNick:AddChoice(pl:Nick(), pl:SteamID64() or pl:Nick())
		end

		mNick:ChooseOptionID(1)

		local mSum = vgui.Create("DTextEntry", mControls)
		mSum:Dock(LEFT)
		mSum:SetWide(90)
		mSum:SetNumeric(true)
		mSum:SetText("500")
		HS2_MakeEntryTypable(mSum)

		local mBtn = vgui.Create("DButton", mControls)
		mBtn:Dock(LEFT)
		mBtn:SetWide(120)
		mBtn:SetText(HS2_T("admin_give_money_btn"))

		mBtn.DoClick = function()
			HS2_PlayUISound("click")
			HS2_AdminSend("give_money", mNick:GetOptionData(mNick:GetSelectedID() or 1) or "", string.Trim(mSum:GetValue() or ""))
		end

		local mSet = vgui.Create("DButton", mControls)
		mSet:Dock(LEFT)
		mSet:DockMargin(4, 0, 0, 0)
		mSet:SetWide(120)
		mSet:SetText(HS2_TR("Установить ровно", "Set exactly"))

		mSet.DoClick = function()
			HS2_PlayUISound("click")
			HS2_AdminSend("set_money", mNick:GetOptionData(mNick:GetSelectedID() or 1) or "", string.Trim(mSum:GetValue() or ""))
		end
	end

	local tLMS = NewTab("admin_tab_lms")

	if not ply:IsSuperAdmin() then
		AddAction(tLMS, "admin_lms_char", "admin_lms_char_desc", false, false, function()
			HS2_AdminSend("lms", "1")
		end)

		AddAction(tLMS, "admin_lms_random", "admin_lms_random_desc", false, false, function()
			HS2_AdminSend("lms", "0")
		end)
	end

	local rowF = vgui.Create("DPanel", tLMS)
	rowF:Dock(TOP)
	rowF:DockMargin(5, 5, 5, 5)
	rowF:SetTall(90)

	rowF.Paint = function(self, w, h)
		surface.SetDrawColor(45, 45, 52, 255)
		surface.DrawRect(0, 0, w, h)
	end
	if HS2_SetUI_Card then HS2_SetUI_Card(rowF) end

	local fTitle = vgui.Create("DLabel", rowF)
	fTitle:Dock(TOP)
	fTitle:DockMargin(8, 6, 8, 0)
	fTitle:SetText(HS2_T("admin_lms_force"))
	fTitle:SetFont(HS2_UI.fontSmall)
	fTitle:SetTextColor(HS2_UI.menuText)

	local fDesc = vgui.Create("DLabel", rowF)
	fDesc:Dock(TOP)
	fDesc:DockMargin(8, 2, 8, 4)
	fDesc:SetText(HS2_T("admin_lms_force_desc"))
	fDesc:SetFont("HS2_Tiny")
	fDesc:SetTextColor(Color(160, 160, 160))

	local fControls = vgui.Create("DPanel", rowF)
	fControls:Dock(BOTTOM)
	fControls:SetTall(26)
	fControls:SetPaintBackground(false)

	local trackCombo = vgui.Create("DComboBox", fControls)
	trackCombo:Dock(LEFT)
	trackCombo:SetWide(240)

	for _, t in ipairs(HS2_LMS_TRACKS or {}) do
		trackCombo:AddChoice(t.name, t.name)
	end

	trackCombo:ChooseOptionID(1)

	local autoBtn = vgui.Create("DButton", fControls)
	autoBtn:Dock(RIGHT)
	autoBtn:SetWide(100)
	autoBtn:SetText(HS2_T("admin_lms_auto"))

	autoBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_AdminSend("lms_force", "auto")
	end

	local forceBtn = vgui.Create("DButton", fControls)
	forceBtn:Dock(RIGHT)
	forceBtn:SetWide(120)
	forceBtn:SetText(HS2_T("admin_run"))

	forceBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_AdminSend("lms_force", trackCombo:GetOptionData(trackCombo:GetSelectedID() or 1) or "auto")
	end

	if ply:IsSuperAdmin() then
		-- настройки разложены по вкладкам; Group/DarkRow пишут в текущую tSet
		local tSet = NewTab("admin_tab_set_round")
		if HS2_SetUI_Page then HS2_SetUI_Page(tSet, "admin_tab_set_round") end
		local function Page(key)
			tSet = NewTab(key)
			if HS2_SetUI_Page then HS2_SetUI_Page(tSet, key) end
		end
		local regs = {} -- все настройки для вкладки «По умолчанию»

		local function Group(label)
			label = HS2_AdminLabel(label)
			local g = vgui.Create("DLabel", tSet)
			g:Dock(TOP)
			g:DockMargin(8, 12, 8, 2)
			g:SetText(label)
			g:SetFont(HS2_UI.fontSmall)
			g:SetTextColor(Color(255, 255, 255))
			g:SetTall(24)

			g.Paint = function(self, w, h)
				surface.SetDrawColor(120, 200, 255, 60)
				surface.DrawRect(0, h - 1, w, 1)
			end
			if HS2_SetUI_Group then HS2_SetUI_Group(tSet, g, label) end
		end

		local function DarkRow(h)
			local row = vgui.Create("DPanel", tSet)
			row:Dock(TOP)
			row:DockMargin(6, 3, 6, 3)
			row:SetTall(h)

			row.Paint = function(self, w, hh)
				surface.SetDrawColor(45, 45, 52, 255)
				surface.DrawRect(0, 0, w, hh)
			end

			return row
		end

		local function Check(label, cvar)
			label = HS2_AdminLabel(label)
			local row = DarkRow(30)

			local box = vgui.Create("DCheckBox", row)
			box:Dock(RIGHT)
			box:DockMargin(0, 5, 8, 5)
			box:SetSize(20, 20)
			box:SetChecked(HS2_CVVal(cvar, 0) == 1)
		local function SyncCheck(v)
			if not IsValid(row) or not IsValid(box) then return end
			row.sync=true
			box:SetChecked(v)
			row.sync=nil
		end
		HS2_RegCV(cvar,function(v) SyncCheck(v==1) end)

			box.Paint = function(self, w, h)
				draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 26, 255))
				surface.SetDrawColor(90, 90, 100, 255)
				surface.DrawOutlinedRect(0, 0, w, h, 1)

				if self:GetChecked() then
					draw.RoundedBox(3, 4, 4, w - 8, h - 8, Color(120, 220, 120))
				end
			end

			local lbl = vgui.Create("DLabel", row)
			lbl:Dock(FILL)
			lbl:DockMargin(8, 0, 4, 0)
			lbl:SetText(label)
			lbl:SetFont("HS2_ScoreSmall")
			lbl:SetTextColor(Color(235, 235, 235))

			box.OnChange = function(p, v)
				if row.sync then return end
				HS2_PlayUISound("click")
				HS2_SrvCV[cvar] = v and "1" or "0"
				row.hold = RealTime() + 1.5
				HS2_AdminSend("setconvar", cvar, v and "1" or "0")
			end

			-- живое обновление: изменил другой админ / команда / сброс — видно сразу
			row.Think = function()
				if (row.nextT or 0) > RealTime() or (row.hold or 0) > RealTime() then return end
				row.nextT = RealTime() + 0.5
				local on = HS2_CVVal(cvar, 0) == 1
				if box:GetChecked()~=on then SyncCheck(on) end
			end

			if HS2_SetUI_Row then HS2_SetUI_Row(tSet, row, label, cvar, "check") end
			row.hs2Cvar = cvar
			regs[#regs + 1] = { label = label, cvar = cvar }
			return row
		end

	local function Num(label, cvar, min, max, dec)
		label = HS2_AdminLabel(label)
		-- Keep the two numeric fields alongside the slider.
		local row = DarkRow(30)

		local lbl = vgui.Create("DLabel", row)
		lbl:Dock(LEFT)
		lbl:DockMargin(8, 0, 6, 0)
		lbl:SetText(label)
		lbl:SetFont("HS2_ScoreSmall")
		lbl:SetTextColor(Color(235, 235, 235))
		row.PerformLayout = function(self, w) lbl:SetWide(math.floor(w * 0.52)) end

		local line = vgui.Create("DPanel", row)
		line:Dock(FILL)
		line:DockMargin(0, 2, 8, 2)
		line:SetPaintBackground(false)

		local function CVNow()
			return HS2_CVVal(cvar, min)
		end

		local function Fmt(v) return string.format("%." .. (dec or 0) .. "f", v) end

		local function Round(v)
			local n = v
			if dec and dec > 0 then n = math.Round(n, dec) else n = math.Round(n) end
			return math.Clamp(n, min, max)
		end

		local num = vgui.Create("DNumSlider", line)
		if num.SetMin then num:SetMin(min) end
		if num.SetMax then num:SetMax(max) end
		if num.SetDecimals then num:SetDecimals(dec or 0) end
		if num.SetValue then num:SetValue(CVNow()) end

		local entry = num.TextArea
		entry:SetUpdateOnType(false)
		entry:SetNumeric(false)
		entry:SetWide(64)

		local entry2 = vgui.Create("DTextEntry", line)
		entry2:SetUpdateOnType(false)
		entry2:SetNumeric(false)
		entry2:SetWide(64)

		num.Label:SetVisible(false)
		num.Label:SetWide(0)
		num.Scratch:SetVisible(false)
		entry:SetText(Fmt(CVNow()))
		entry2:SetText(Fmt(CVNow()))

		num.PerformLayout = function(self, w, h)
			self.Label:SetVisible(false)
			self.Label:SetWide(0)
			self.Scratch:SetVisible(false)
			self.TextArea:SetPos(w - 64, 0)
			self.TextArea:SetSize(64, h)
			self.Slider:SetPos(0, 0)
			self.Slider:SetSize(math.max(0, w - 70), h)
			self.Slider:SetSlideX(self.Scratch:GetFraction())
		end
		line.PerformLayout = function(self, w, h)
			num:SetPos(0, 1)
			num:SetSize(math.max(0, w - 70), math.max(0, h - 2))
			entry2:SetPos(w - 64, 1)
			entry2:SetSize(64, math.max(0, h - 2))
		end
		entry.OnChange = function() end
		entry2.OnChange = function() end
		-- Разрешены цифры, десятичные разделители и минус; запятая нормализуется при вводе.
		local function AllowNumberInput(self, ch)
			return not string.find("0123456789.,-", ch, 1, true)
		end
		entry.AllowInput = AllowNumberInput
		entry2.AllowInput = AllowNumberInput

		local last = nil

		local function Send(v)
			HS2_AdminSend("setconvar", cvar, tostring(v))
		end

		num.OnValueChanged = function(self, v)
			if row.sync then return end
			last = Round(v)
			row.hold = RealTime() + 1.5
			if IsValid(entry) and not entry:HasFocus() then entry:SetText(Fmt(last)) end
			if IsValid(entry2) and not entry2:HasFocus() then entry2:SetText(Fmt(last)) end
			local requested=last
			timer.Create("HS2_CVSend_" .. cvar,0.25,1,function() Send(requested) end)
		end

		-- живое обновление раз в 0.5 с, пока поле не редактируется
		row.Think = function()
			if (row.nextT or 0) > RealTime() or (row.hold or 0) > RealTime() then return end
			row.nextT = RealTime() + 0.5
			if entry:IsEditing() or entry2:IsEditing() or (num.IsEditing and num:IsEditing()) then return end
			local v = Round(CVNow())
			local formatted = Fmt(v)
			if formatted ~= entry:GetValue() or formatted ~= entry2:GetValue() then
				row.sync = true
				entry:SetText(formatted)
				entry2:SetText(formatted)
				if num.SetValue then num:SetValue(v) end
				row.sync = nil
			end
		end

		local function Commit(source)
			if not IsValid(source) or row.sync then return end
			-- A focus/blur without typing must not send a rounded or
			-- clamped display value back to the server.
			if source.hs2FocusValue==nil or source:GetValue()==source.hs2FocusValue then return end
			local v = tonumber((string.gsub(source:GetValue() or "", ",", ".")))
			if not v then
				entry:SetText(Fmt(CVNow()))
				entry2:SetText(Fmt(CVNow()))
				return
			end
			local n = Round(v)
			row.sync = true
			if IsValid(num) and num.SetValue then num:SetValue(n) end
			entry:SetText(Fmt(n))
			entry2:SetText(Fmt(n))
			row.sync = nil
			row.hold = RealTime() + 1.5
			last=n
			source.hs2FocusValue=Fmt(n)
			timer.Remove("HS2_CVSend_"..cvar)
			Send(n)
		end

		for _,field in ipairs({entry,entry2}) do
			field.OnGetFocus=function(self) self.hs2FocusValue=self:GetValue() end
		end
		entry.OnEnter = function(self) Commit(self) end
		entry.OnLoseFocus = function(self) Commit(self) end
		entry2.OnEnter = function(self) Commit(self) end
		entry2.OnLoseFocus = function(self) Commit(self) end

		-- печать в поле внутри фрейма с отключённой клавиатурой
		HS2_MakeEntryTypable(entry)
		HS2_MakeEntryTypable(entry2)

		HS2_RegCV(cvar, function(v)
			if not IsValid(row) then return end
			if (row.hold or 0)>RealTime() or entry:HasFocus() or entry2:HasFocus() then return end
			local n = Round(v)
			row.sync = true
			if IsValid(num) then num:SetValue(n) end
			if IsValid(entry) then entry:SetText(Fmt(n)) end
			if IsValid(entry2) then entry2:SetText(Fmt(n)) end
			row.sync = nil
			row.hold = RealTime() + 1.5
			last = n
		end)

		if HS2_SetUI_Choice then HS2_SetUI_Choice(row, line, cvar, min, max, Send) end
		if HS2_SetUI_Row then HS2_SetUI_Row(tSet, row, label, cvar, "num") end
		row.hs2Cvar = cvar
		regs[#regs + 1] = { label = label, cvar = cvar, dec = dec }
		return row
	end

	-- подсказка при наведении на строку настройки
 local function Tip(row, text)
 	if not IsValid(row) then return end
 	local lang = HS2_LangOf and HS2_LangOf() or "ru"
 	local cv, tr = row.hs2Cvar, nil
 	if isstring(cv) then
 		local dict = (lang == "pt") and HS2_TIP_PT or ((lang == "es") and HS2_TIP_ES or ((lang == "en") and HS2_TIP_EN or nil))
 		if istable(dict) then
 			tr = dict[cv]
 			if not tr and string.sub(cv, 1, 10) == "hs2_price_" then tr = dict.hs2_price end
 		end
 	end
 	if not isstring(tr) then
 		tr = isstring(text) and text or ""
 		if HS2_AdminLabel then tr = HS2_AdminLabel(tr) or tr end
 	end
 	row:SetTooltip(tr)
 	for _, c in ipairs(row:GetChildren()) do c:SetTooltip(tr) end
 	if HS2_SetUI_Desc then HS2_SetUI_Desc(row, tr) end
 end

		Group(HS2_T("admin_grp_round"))
		Num(HS2_T("srv_round_time"), "hs2_round_time", 60, 1800)
		Tip(Num(HS2_T("srv_intro_time"), "hs2_round_intro_time", 0, 15, 1),
			"Длина заставки начала раунда (сек). Все в это время стоят, у каждого можно пропустить пробелом/ЛКМ. 0 = без заставки. Рекомендуется 4.5")
		Tip(Check("Заставка под киллера (как в Forsaken)", "hs2_intro_style"),
			"Вкл — у всех одновременно сцена киллера: силуэт модели в его цветах, имя, фраза, звук. Выкл — простая надпись. Рекомендуется вкл")
		Num(HS2_T("srv_kill_time"), "hs2_kill_time", 0, 120)
		Num(HS2_T("srv_task_time"), "hs2_task_time", 0, 120)
		Num(HS2_T("srv_task_money"), "hs2_task_money", 0, 1000)
		Num(HS2_T("srv_task_malice"), "hs2_task_malice", 0, 5, 1)
		Tip(Check("Три исхода раунда (частичная победа)", "hs2_end_partial"),
			"Как в Forsaken: время вышло и в живых не меньше нужного числа выживших — победа выживших; меньше — частичная победа (своя заставка, обе стороны получают награду за частичную); все погибли — победа киллера. Выкл — только победа или поражение. Рекомендуется вкл")
		Tip(Num("Выживших для полной победы", "hs2_end_win_survivors", 1, 32),
			"Сколько выживших должно дожить до конца, чтобы победа была полной. Если в начале раунда выживших меньше — хватит всех, кто был. Рекомендуется 2")
		Tip(Num("Награда: победа, монет", "hs2_reward_win_money", 0, 5000),
			"Сколько монет получает каждый победитель (выжившие при победе или киллер при победе киллера). Рекомендуется 50")
		Tip(Num("Награда: частичная победа, монет", "hs2_reward_partial_money", 0, 5000),
			"Монеты всем участникам раунда (выжившим и киллерам) при частичной победе. Рекомендуется 25")
		Tip(Num("Утешительная награда, монет", "hs2_reward_lose_money", 0, 5000),
			"Утешительные монеты проигравшей стороне, чтобы раунд не был впустую. Рекомендуется 15")
		Tip(Num("Отсрочка для убийства на последних секундах, сек", "hs2_kill_grace", 0, 60),
			"Время раунда или LMS вышло, а пилл уже начал анимацию убийства — раунд ждёт её конца, но не дольше этого числа секунд. Жертва умерла и выживших не осталось — победа киллера, иначе победа выживших. 0 = выкл. Рекомендуется 25")

		Group("Intermission")
		Tip(Check(HS2_TR("Автоматический старт раундов", "Automatic round start", "Início automático das rodadas", "Inicio automático de rondas"), "hs2_intermission_enabled"),
			HS2_TR("Вкл — после ожидания в лобби раунд начинается автоматически. Выкл — только ручной старт.", "Start rounds automatically after the lobby countdown. Off: manual start only.", "Inicia a rodada após a contagem. Desativado: início manual.", "Inicia la ronda tras la cuenta atrás. Desactivado: inicio manual."))
		Num(HS2_TR("Время ожидания, сек", "Countdown, seconds", "Contagem, segundos", "Cuenta atrás, segundos"), "hs2_intermission_time", 0, 600)
		Num(HS2_TR("Минимум игроков", "Minimum players", "Mínimo de jogadores", "Mínimo de jugadores"), "hs2_intermission_min_players", 2, 128)
		Tip(Check(HS2_TR("Учитывать ботов", "Count bots", "Contar bots", "Contar bots"), "hs2_intermission_count_bots"),
			HS2_TR("Боты учитываются только при проверке минимума. AFK не учитываются. При нехватке игроков таймер сбрасывается.", "Bots count toward the threshold. AFK players do not count. Countdown resets when too few players remain.", "Bots contam para o mínimo; AFK não. A contagem reinicia se faltarem jogadores.", "Los bots cuentan para el mínimo; AFK no. La cuenta se reinicia si faltan jugadores."))

		Group(HS2_T("admin_grp_tasks"))
		Check(HS2_T("srv_tasks_on"), "hs2_tasks_enabled")
		Tip(Check("Задание «Цифры по порядку»", "hs2_task_type_order"),
			"Новый тип: 9 плиток с цифрами вперемешку, нажать 1→9 по порядку; ошибка — плитки перемешиваются. Выпадает на случайных точках и на ручных без типа. Ручные точки с этим типом (клавиша 8 в редакторе) работают всегда. Рекомендуется вкл")
		Tip(Check("Задание «Рубильники»", "hs2_task_type_switches"),
			"Новый тип: 5 рычагов и 5 ламп, выставить рычаги как горят лампы, 3 щитка подряд. Выпадает на случайных точках и на ручных без типа (клавиша 9 в редакторе — поставить вручную). Рекомендуется вкл")
		Num(HS2_T("srv_task_hold"), "hs2_task_hold", 0.1, 0.5, 1)
		Tip(Num("Расстановка заданий (0 / 1 / 2)", "hs2_task_mode", 0, 2),
			"0 — только точки, поставленные вручную (редактор). 1 — сначала ручные точки, недостающие до нужного числа ставятся случайно. 2 — только случайные точки (ручные сохраняются, но не используются). Случайные точки берутся из навмеша карты, а без него — проверкой хитбоксом игрока от точек спавна: только достижимые места на полу, не в текстурах и не в воде. Каждый раунд расстановка новая. Рекомендуется 1")
		Tip(Num("Заданий в раунде", "hs2_task_count", 1, 20),
			"Сколько заданий будет в раунде в режимах 1 и 2. Рекомендуется 5")
		Tip(Num("Задания: не ближе к спавнам, юнитов", "hs2_task_spawn_dist", 0, 3000),
			"Задания не появляются ближе этого расстояния к спавнам выживших и киллеров — их нельзя взять прямо со спавна, а киллеру незачем караулить у выхода. Если на маленькой карте подходящих точек не хватает, порог сам уменьшается. 0 — без ограничения. Рекомендуется 1000")

		Page("admin_tab_set_move")
		Group(HS2_T("admin_grp_stamina"))
		Check(HS2_T("srv_stamina_on"), "hs2_stamina_enabled")
		Tip(Num(HS2_T("srv_max_surv"), "hs2_stamina_survivor", 10, 500, 2), "Максимальный запас выносливости выжившего. Рекомендуется 100")
		Tip(Num(HS2_T("srv_max_k"), "hs2_stamina_killer", 10, 500, 2), "Максимальный запас выносливости киллера и пиллов. Рекомендуется 110")
		Tip(Num(HS2_T("srv_drain_surv"), "hs2_sprint_drain", 0.25, 75, 2), "Сколько выносливости выживший тратит за секунду бега. Можно с дробью (например 9.5). От 0.25 до 75. Рекомендуется 10")
		Tip(Num(HS2_T("srv_drain_k"), "hs2_sprint_drain_killer", 0.25, 75, 2), "Сколько киллер тратит за секунду бега. Можно с дробью (например 9.5). От 0.25 до 75. Рекомендуется 9.5")
		Tip(Num(HS2_T("srv_regen_surv"), "hs2_stamina_regen", 1, 100, 2), "Сколько выносливости выживший восстанавливает за секунду. Рекомендуется 20")
		Tip(Num(HS2_T("srv_regen_k"), "hs2_stamina_regen_killer", 1, 100, 2), "Восстановление киллера за секунду. Рекомендуется 21")
		Tip(Num(HS2_T("srv_regen_delay"), "hs2_regen_delay", 0, 5, 1), "Пауза в секундах после бега, прежде чем начнётся восстановление. Рекомендуется 1")
		Tip(Num(HS2_T("srv_exhaust_time"), "hs2_exhaust_time", 0, 10, 1), "Сколько секунд длится отдых после полного расхода выносливости: она не восстанавливается, полоска мигает, звучит дыхание (ровно столько же). 0 = без отдыха. Рекомендуется 2")
		Tip(Num("Трата без Shift от скорости, км/ч", "hs2_stamina_drain_kmh", 0, 80, 1),
			"Зажатый Shift при движении всегда тратит выносливость. Без Shift она тратится, если скорость по горизонтали не ниже этого числа (разгон, ловушки, бусты). Рекомендуется 45")
		Tip(Check("Киллер тратит только рядом с выжившим", "hs2_stamina_proximity"),
			"Вкл — бег киллера тратит выносливость, только когда рядом живой выживший (радиус и высота ниже); вдали от всех она восстанавливается. Рекомендуется вкл")
		Tip(Check("Выживший тратит только рядом с киллером", "hs2_stamina_proximity_surv"),
			"Вкл — бег выжившего тратит выносливость, только когда рядом киллер. Рекомендуется выкл")
		Tip(Num("Близость: радиус (юниты)", "hs2_proximity_radius", 100, 5000),
			"Насколько близко (по горизонтали) должен быть противник, чтобы бег тратил выносливость. Рекомендуется 1000")
		Tip(Num("Близость: разница по высоте (юниты)", "hs2_proximity_z", 20, 1000),
			"Противник на другом этаже (выше/ниже этого) не считается «рядом». Рекомендуется 120")

		do
			local row = DarkRow(34)
			local b = vgui.Create("DButton", row)
			b:Dock(FILL)
			b:DockMargin(8, 4, 8, 4)
			b:SetText(HS2_TR("Сбросить выносливость к рекомендуемым значениям", "Reset stamina to recommended values"))
			b:SetTooltip("Возвращает все настройки выносливости к значениям по умолчанию (своим из вкладки «По умолчанию», иначе из shared.lua)")
			b.DoClick = function()
				HS2_PlayUISound("click")
				HS2_AdminSend("stamina_defaults")
				timer.Simple(0.5, HS2_SettingsRequest)
			end
		end

		Page("admin_tab_set_chase")
		Group(HS2_T("admin_grp_chase"))
		Check(HS2_T("srv_chase_on"), "hs2_chase_enabled")
		Check(HS2_T("srv_ambient_on"), "hs2_chase_ambient")
		Check(HS2_T("srv_layers_k"), "hs2_chase_layers_killer")
		Tip(Num("Музыка погони держится после потери, сек", "hs2_chase_decay", 0, 20, 1),
			"Сколько секунд слои погони ещё звучат, когда киллер отошёл дальше радиусов. Рекомендуется 3")
		Tip(Num("Тема погони за стеной держится, сек", "hs2_chase_wall_hold", 0, 30, 1),
			"Сколько секунд тема погони не обрывается, когда киллер скрылся за стеной. Рекомендуется 6")
		Num(HS2_T("srv_r1"), "hs2_chase_radius1", 100, 3000)
		Num(HS2_T("srv_r2"), "hs2_chase_radius2", 100, 3000)
		Num(HS2_T("srv_r3"), "hs2_chase_radius3", 100, 3000)
		Num(HS2_T("srv_r4"), "hs2_chase_radius4", 100, 3000)
		Tip(Num(HS2_T("srv_chasez"), "hs2_chase_z", 50, 1000),
			"Насколько выше или ниже (юниты) выживший ещё слышит погоню: дальше по вертикали (другой этаж) музыка погони не играет. Старт погони на ближнем радиусе требует прямой видимости, а стены перестают учитываться, только когда выживший дальше 900 юнитов. Рекомендуется 160")
		Num(HS2_T("srv_chase_hyst"), "hs2_chase_hysteresis", 0, 1000)

		Group(HS2_T("admin_grp_lms"))
		Check(HS2_T("srv_lms_on"), "hs2_lms_enabled")
		Check(HS2_T("srv_lms_mode"), "hs2_lms_mode")
		Tip(Num(HS2_T("srv_wh_interval"), "hs2_lms_wh_interval", 2, 60),
			"Период ВХ в LMS и Double Trouble. Считается от момента включения: киллер видит 5 с и отдыхает 5 с, выживший видит 3 с и отдыхает 7 с при периоде 10 с. Рекомендуется 10")
		Num(HS2_T("srv_wh_pulse_k"), "hs2_lms_wh_pulse_killer", 1, 30)
		Num(HS2_T("srv_wh_pulse_s"), "hs2_lms_wh_pulse_surv", 1, 30)
		Num(HS2_T("srv_lms_vol"), "hs2_lms_music_volume", 0, 1, 2)
		Tip(Num("LMS: монеты победителям", "hs2_lms_win_money", 0, 5000),
			"Сколько монет получает победитель LMS: последний выживший, если дожил, или киллер, если убил его. Рекомендуется 150")
		Tip(Num("LMS: злоба победителям", "hs2_lms_win_malice", 0, 50, 2),
			"Сколько злобы получает победитель LMS. Можно с дробью. Рекомендуется 2.5")
		Tip(Check("LMS: своё оформление под каждый трек", "hs2_lms_themes"),
			"Вкл — у плашки LMS свой шрифт, цвета, появление и эффект под каждый трек. Выкл — одинаковая плашка для всех. Рекомендуется вкл")
		Tip(Check("LMS: случайный цвет арта «Last man standing»", "hs2_lms_plate_random"),
			"Вкл — на каждый LMS сервер выбирает один из 7 вариантов арта (оранжевый, красный, бирюзовый, зелёный, малиновый, синий, исходный белый), не повторяя прошлый; у всех игроков и зрителей он одинаковый. Выкл — всегда исходный белый. Рекомендуется вкл")
		Tip(Num("LMS: затемнение под плашкой", "hs2_lms_intro_dim", 0, 1, 2),
			"Насколько темнеет экран под артом «Last man standing», названием LMS и плашкой «киллер VS выживший» (0 = без затемнения, 1 = чёрный). Рекомендуется 0.7")
		Tip(Num("LMS: длительность затемнения, сек", "hs2_lms_intro_dim_time", 0.3, 4, 1),
			"Сколько секунд держится затемнение в начале LMS (вход и выход плавные). Рекомендуется 1.5")
		Tip(Num("LMS: длительность плашки, сек", "hs2_lms_intro_time", 1.2, 8, 1),
			"Сколько секунд показывается стартовая плашка LMS. Рекомендуется 3.2")
		Tip(Num("LMS: размер плашки, ×", "hs2_lms_plate_scale", 0.5, 1, 2),
			"Масштаб арта и информационных плашек LMS. Меньше — открывает больше обзора. Рекомендуется 0.78")

		Page("admin_tab_set_speed")
		Group(HS2_T("admin_grp_speeds"))
		Num(HS2_T("srv_sv_walk"), "hs2_sv_walk_kmh", 1, 80, 1)
		Num(HS2_T("srv_sv_run"), "hs2_sv_run_kmh", 1, 100, 1)
		Num(HS2_T("srv_sv_crouch"), "hs2_sv_crouch_kmh", 1, 40, 1)
		Num(HS2_T("srv_sv_crouchrun"), "hs2_sv_crouchrun_kmh", 1, 60, 1)
		Num("Киллер: ходьба км/ч", "hs2_kl_walk_kmh", 1, 40, 1)
		Num("Киллер: присед км/ч", "hs2_kl_crouch_kmh", 1, 40, 1)
		Num("Киллер: присед-бег км/ч", "hs2_kl_crouchrun_kmh", 1, 60, 1)
		Tip(Num("Пиллы: присед км/ч (0 = роль)", "hs2_pill_crouch_kmh", 0, 40, 1),
			"Общий override приседа для всех пиллов. 0 — брать скорость роли. Рекомендуется 0")
		Tip(Num("Пиллы: присед-бег км/ч (0 = роль)", "hs2_pill_crouchrun_kmh", 0, 60, 1),
			"Общий override присед-бега для всех пиллов. 0 — брать скорость роли. Рекомендуется 0")
		Tip(Num("Анти-Bhop: пауза между прыжками, сек", "hs2_move_jump_cooldown", 0, 0.5, 2),
			"Минимальная пауза между успешными прыжками, чтобы нельзя было бесконечно сохранять скорость распрыжкой. Рекомендуется 0.12")
		Tip(Num("Плавное замедление на земле, ед/с²", "hs2_move_slide_decel", 50, 3000),
			"Как быстро скорость падает до новой при приседе, отпущенном Shift или конце выносливости. Прыжок и присед в прыжке скорость не режут вообще; после приземления в приседе скорость гаснет плавно с этой силой, а не обрывается мгновенно. Больше — резче. Рекомендуется 900")
		Tip(Num("Чёткость движения (разгон на земле), ед/с²", "hs2_move_ground_accel", 0, 10000),
			"С каким ускорением игрок на земле набирает скорость, останавливается и разворачивается. Больше — движение чётче, без «льда» и инерции. 0 — как в движке (вязко). Рекомендуется 2500")
		Tip(Num("Предел разгона в воздухе, × бег", "hs2_move_air_cap", 1, 2, 2),
			"Стрейфами в прыжке нельзя разогнаться выше скорости бега × это число (защита от распрыжки). Скорость, с которой прыгнул, не теряется никогда. Рекомендуется 1.15")
		Tip(Num("Динамика камеры", "hs2_camera_motion", 0, 1.5, 2),
			"Мягкое покачивание и небольшой наклон камеры по скорости и направлению движения. 0 — выключено; не меняет скорости игроков. Рекомендуется 0.7")
		Tip(Num("Киллер: бег км/ч", "hs2_killer_speed_kmh", 1, 80, 1),
			"Скорость бега всех киллеров: без пилла и во всех пиллах режима (characters.lua). 38.5 км/ч = 421 юнит/с. Ходьба всех киллеров — строкой выше (рекомендуется 7). Рекомендуется 38.5")
		Tip(Num("Выбивание дверей от скорости, км/ч", "hs2_door_bust_kmh", 0, 80, 1),
			"Дверь выбивается, только если бежать на неё не медленнее этого числа (и у выжившего с Shift). Медленнее — дверь просто открывается. Рекомендуется 20")

		Page("admin_tab_set_pills")
		Group("Pills / Climb")
		Tip(Check("Пиллы выбивают двери", "hs2_pill_door_bust"),
			"Вкл — пиллы могут выбивать двери; урон по пропам и NPC остаётся заблокирован. Выкл — выбивание дверей пиллами запрещено.")
		Num("Макс. ширина стоячего хитбокса пилла", "hs2_pill_hull_max_width", 32, 96)
		Num("Макс. высота стоячего хитбокса пилла", "hs2_pill_hull_max_height", 72, 128)
		Tip(Check("Ползание по стенам (climb)", "hs2_pill_climb"),
			"Киллеры с флагом climb в characters.lua лезут вверх по стене, пока зажата ПКМ и стена прямо по курсу. Работает и у пиллов, которые сами не лазают. Рекомендуется вкл")
		Tip(Num("Мин. рост модели пилла, ед.", "hs2_pill_min_height", 0, 160),
			"Модели пиллов ниже этого роста увеличиваются до него (максимум в 4 раза), чтобы киллер не был крошечным. Формы, которые сами уменьшаются (облик Ао Они), не меняются. Игрок стоя ≈ 72. 0 — выключено. Рекомендуется 84")
		Tip(Num("Размер моделей пиллов, ×", "hs2_pill_scale_mult", 0.5, 2.5, 2),
			"Общий множитель размера всех моделей киллеров (только внешний вид, хитбокс не меняется). 1 — как в оригинале. Рекомендуется 1.25")
		Tip(Num("Скорость ползания", "hs2_pill_climb_speed", 40, 400),
			"Скорость подъёма по стене, юниты/сек (если у персонажа не задана своя climb = { speed = ... }). Рекомендуется 120")
		Tip(Num("Ускорение подъёма по стене с Shift, ×", "hs2_kl_crawlrun_mult", 1, 3, 2),
			"Множитель скорости подъёма по стене с Shift. На скорость присед-бега не влияет. Рекомендуется 1")
		Num("Сила прыжка пилла", "hs2_pill_jump_power", 50, 600)

		Group("Удар ЛКМ и камера")
		Tip(Num(HS2_TR("ЛКМ: урон пиллов", "M1: pill damage", "M1: dano das pílulas", "M1: daño de píldoras"), "hs2_pill_m1_damage", 1, 200),
			HS2_TR("Урон обычного удара. Если здоровья не больше этого значения — родное добивание пилла. По умолчанию 30.", "Normal hit damage. At or below this health, play the pill's original finisher. Default 30.", "Dano normal. Com vida igual ou inferior, usa a finalização original. Padrão 30.", "Daño normal. Con vida igual o inferior, usa la ejecución original. Predeterminado 30."))
		Tip(Num("ЛКМ: перезарядка, сек", "hs2_pill_m1_cd", 0, 5, 1),
			"Пауза между ударами ЛКМ у всех пиллов режима. Оставшееся время показывается внизу экрана. Рекомендуется 1")
		Tip(Num("ЛКМ: глубина зоны удара", "hs2_pill_melee_range", 30, 300),
			"Как далеко перед киллером (юниты, от края хитбокса) работает удар — зона-коробка как в Forsaken, сзади и сбоку не бьёт. Рекомендуется 95")
		Tip(Num("ЛКМ: ширина зоны удара", "hs2_pill_melee_width", 20, 300),
			"Ширина коробки удара, юниты. Рекомендуется 70")
		Tip(Num("ЛКМ: высота зоны удара", "hs2_pill_melee_height", 20, 300),
			"Высота коробки удара, юниты. Рекомендуется 90")
		Tip(Num(HS2_T("set_attack_hitbox_time"), "hs2_attack_hitbox_time", 0.1, 5, 1),
			"Серверное время активной зоны удара и остаточного показа хитбокса. Меняет реальное попадание и визуализацию сразу, без правки кода. Рекомендуется 1")
		Tip(Check("Камера пилла не заходит в стены", "hs2_pill_cam_collide"),
			"Вкл — камера от третьего лица упирается в стены и потолок и не показывает, что за ними. Рекомендуется вкл")

		Page("admin_tab_set_killers")
		Group("Sonic.EXE")
		Tip(Num("Sonic.EXE: подсветка раз в N сек", "hs2_exe_wh_interval", 3, 120),
			"Sonic.EXE сам, без кнопки, раз в столько секунд видит живых выживших сквозь стены (красный контур, как у ауры). Рекомендуется 19")
		Tip(Num("Sonic.EXE: длительность подсветки", "hs2_exe_wh_time", 1, 15),
			"Сколько секунд держится подсветка Sonic.EXE. Pumpkin Rabbit подсвечивает по ПКМ (перезарядка 45 с, 8 с подсветки). Рекомендуется 3")
		-- hs2_exe_wh_radius is retained for saved configs; global WH no longer uses a radius.
		Tip(Num("Sonic.EXE: ускорение после ловушки в погоне, км/ч", "hs2_exe_boost_chase_kmh", 10, 80, 1),
			"Если ловушка сработала, пока Sonic.EXE в погоне, его ускорение не выше этого числа. Вне погони — обычное ускорение. Эффект ловушки видят все. Рекомендуется 40")

		Group("Bendy")
		Tip(Num("Bendy: картонок одновременно", "hs2_bendy_cards_max", 1, 10),
			"Сколько картонок-ловушек Bendy может стоять одновременно. Рекомендуется 3")
		Tip(Num("Bendy: картонка держит, сек", "hs2_bendy_slow_time", 1, 60),
			"Сколько секунд пойманный выживший замедлен; всё это время его подсветку видят все. Рекомендуется 10")
		Tip(Num("Bendy: защита после картонки, сек", "hs2_bendy_card_immune", 0, 60),
			"После освобождения выжившего картонки не цепляют его столько секунд. Рекомендуется 8")
		Tip(Num("Bendy: дальность притягивания", "hs2_bendy_pull_range", 100, 600),
			"Дальность фронтального объёма притягивания, юниты. Тянет только перед собой, при прямой видимости и в свободное место. Рекомендуется 400")
		Tip(Num("Bendy: ширина притягивания", "hs2_bendy_pull_width", 40, 400, 5),
			"Ширина фронтального объёма притягивания, юниты. Рекомендуется 180")
		Tip(Num("Bendy: высота притягивания", "hs2_bendy_pull_height", 60, 240, 5),
			"Высота фронтального объёма притягивания, юниты. Рекомендуется 120")
		Tip(Num("Bendy Redrawn: дальность установки порта", "hs2_bendy_portal_range", 0, 3000, 0),
			"Радиус установки чернильного порта (первое умение Bendy Redrawn), юниты. 0 — без лимита. Рекомендуется 1500")

		Group("EYX")
		Tip(Num("EYX: радиус урона в прыжке", "hs2_eyx_leap_radius", 45, 160, 5),
			"Радиус урона EYX во время прыжка, юниты. Рекомендуется 80")

		Group("Ао Они")
		Tip(Num("Ао Они: стоит после выхода из облика, сек", "hs2_oni_exit_root", 0, 5, 1),
			"Сколько секунд Они не может двигаться после выхода из облика. Рекомендуется 1")
		Tip(Num("Ао Они: оглушение выживших, сек", "hs2_oni_exit_stun", 0, 5, 1),
			"Выжившие рядом с Они в момент выхода из облика не могут двигаться столько секунд. Рекомендуется 0.5")
		Tip(Num("Ао Они: радиус оглушения", "hs2_oni_exit_radius", 0, 600),
			"Радиус оглушения при выходе из облика, юниты. Рекомендуется 150")

		Group("Ignited Bonnie")
		Tip(Num("Ignited Bonnie: скорость Rushdown, км/ч", "hs2_bonnie_rush_kmh", 10, 100),
			"Скорость бега Бонни во время рывка Rushdown (обычный бег киллера — 38.5). Рекомендуется 55")
		Tip(Num("Ignited Bonnie: длительность Rushdown, сек", "hs2_bonnie_rush_time", 0, 10, 1),
			"Сколько секунд длится рывок. 0 — умение выключено. Рекомендуется 3")
		Tip(Num("Ignited Bonnie: перезарядка Rushdown, сек", "hs2_bonnie_rush_cd", 0, 120),
			"Перезарядка рывка после его окончания. Рекомендуется 25")

		Page("admin_tab_set_misc")
		Group(HS2_T("admin_grp_other"))
		Num("Радиус звука двери", "hs2_door_sound_radius", 100, 3000)
		Tip(Num("Запасная длина LMS, сек", "hs2_lms_default_duration", 20, 600),
			"Длина последнего выжившего, если длину mp3 трека LMS не удалось прочитать. Рекомендуется 100")
		Check(HS2_T("srv_door"), "hs2_door_bust")
		Check(HS2_T("srv_door_glass"), "hs2_door_bust_glass")
		Check(HS2_T("srv_spawnmenu"), "hs2_spawnmenu_in_round")
		Check(HS2_T("srv_double"), "hs2_double_trouble_enabled")
		Num(HS2_T("srv_double_min"), "hs2_double_trouble_min_players", 2, 32)
		Tip(Check("Двойной киллер всегда (от 3 игроков)", "hs2_double_trouble_force"),
			"Вкл — каждый раунд два киллера, если на сервере хотя бы 3 игрока, без учёта порога выше. Киллеры не ранят друг друга; на LMS оба киллера и последний выживший всегда видят друг друга. Рекомендуется выкл")
		Check(HS2_T("srv_unstick"), "hs2_unstick_enabled")
		Tip(Check("Админ-команды в чате через «!»", "hs2_chat_cmds"),
			"Вкл — админы пишут в чат !respawn <ник>, !respawnall, !start, !stop, !killer <ник>, !goto, !bring, !slay, !help. Справа от чата появляется подсказка, Tab дописывает команду. Обычным игрокам команды недоступны. Рекомендуется вкл")
		Tip(Check("Аддоны: раздача контента через FastDL", "hs2_addons_fastdl"),
			"Модели, текстуры и звуки встроенных в режим аддонов (пиллы и т.д.) добавляются в загрузки (resource.AddFile). Нужен sv_downloadurl, иначе качается медленно. Действует после смены карты. Рекомендуется вкл")
		Tip(Check("Аддоны: закачка из Workshop при входе", "hs2_addons_workshop_dl"),
			"Игрок при входе сам скачивает контент встроенных аддонов из Steam Workshop — без подписки и быстро. Lua всё равно идёт из режима. Действует после смены карты. Рекомендуется вкл")
		Check(HS2_T("srv_no_ply_coll"), "hs2_no_player_collision")
		Check(HS2_T("srv_vc_enable"), "hs2_vc_enable")
		Tip(Check("Голос: рация команды (клавиша H)", "hs2_vc_team_radio"),
			"Вкл — по клавише рации (H, меняется в «Биндах») игрока слышит только его живая команда, на любом расстоянии, с помехами и щелчками. Обычный голос (N) остаётся объёмным по близости. Рекомендуется вкл")
		Tip(Check("Голос: щелчок рации", "hs2_vc_radio"),
			"Вкл — в начале и в конце каждой фразы в войсе слышен короткий щелчок рации (только тем, кто слышит говорящего). Рекомендуется выкл")
		Tip(Check("Список выживших в карточке слева", "hs2_alive_banner"),
			"Вкл — в карточке игрока слева под счётчиком «Выживших» список живых выживших с аватарами; погибший гаснет красным и зачёркивается. Выкл — только счётчик. Рекомендуется вкл")
		Tip(Check("Килфид GMod справа сверху", "hs2_killfeed"),
			"Стандартные строки «кто кого убил» справа сверху. Выкл — их нет, вместо них баннер «в живых». Рекомендуется выкл")
		Tip(Check("Голос: плашка «кто говорит» справа", "hs2_voice_panel"),
			"Вкл — справа показываются плашки говорящих: аватар, ник и громкость голоса, в стиле HUD режима. Видны только те, кого ты сейчас слышишь (живые не видят мёртвых). Выкл — плашек нет совсем (стандартная панель GMod всё равно скрыта). Рекомендуется вкл")
		Tip(Num(HS2_T("srv_voice"), "hs2_voice_radius", 100, 6000),
			"Дальше этого расстояния (юниты) голос не слышен совсем. Рекомендуется 2000")
		Tip(Num("Голос: дистанция объёмного звука (3D)", "hs2_vc_3d_dist", 0, 3000),
			"До этого расстояния голос объёмный — слышно, слева или справа говорят. Дальше звук плоский и плавно затихает к радиусу голоса. Рекомендуется 800")
		Tip(Num("Голос: громкость за зоной 3D", "hs2_vc_far_vol", 0, 1, 2),
			"Громкость голоса сразу за зоной 3D (0..1), дальше плавно до тишины на радиусе голоса. Рекомендуется 0.4")
		Tip(Check("Голос: наблюдатели слышат живых в 3D", "hs2_vc_spec_3d"),
			"Вкл — наблюдатели слышат живых объёмно, от точки камеры (того, за кем смотрят). Выкл — плоско")
		Tip(Num(HS2_T("srv_vc_mute"), "hs2_vc_mute", 0, 1, 2), "Во сколько раз стена глушит голос (1 = не глушит). Рекомендуется 0.35")
		Tip(Num(HS2_T("srv_vc_water"), "hs2_vc_water", 0, 1, 2), "Во сколько раз глушится голос говорящего под водой. Рекомендуется 0.5")

		if HS2_HALLOWEEN_BUILD ~= false then -- r25: в сборке «без Хэллоуина» этой группы нет
			Group(HS2_TR("Хэллоуин: ивент «Тыквенная ночь»", "Halloween: “Pumpkin Night” event"))
			Tip(Check(HS2_TR("Ивент Хэллоуина включён", "Halloween event on"), "hs2_halloween"),
				HS2_TR("Главный выключатель ивента. Вкл — весь раунд по карте появляются светящиеся тыквы: кто из игроков раунда пройдёт через тыкву, получает конфеты и монеты. Выкл — тыкв нет совсем (уже стоящие сразу пропадают), конфеты не начисляются и нигде не показываются. Купленное и монеты остаются, накопленные конфеты не стираются. После Хэллоуина — выключить",
					"Master switch for the event. On: glowing pumpkins appear around the map all round long; any player in the round who walks through one gets candy and coins. Off: no pumpkins at all (existing ones vanish at once), candy is neither given nor shown. Purchases and coins stay, saved candy is not deleted. Turn it off after Halloween"))
			Tip(Num(HS2_TR("Тыкв на карте одновременно", "Pumpkins on the map at once"), "hs2_halloween_max", 0, 30),
				HS2_TR("Больше этого числа тыкв на карте не бывает, поэтому нагрузка не растёт. Рекомендуется 12",
					"Never more pumpkins than this on the map, so the load stays low. Recommended 12"))
			Tip(Num(HS2_TR("Новая тыква каждые, сек", "New pumpkin every, sec"), "hs2_halloween_interval", 2, 120),
				HS2_TR("Как часто появляется новая тыква, пока их меньше максимума. В начале раунда сразу появляется весь лимит. Рекомендуется 15",
					"How often a new pumpkin appears while there are fewer than the maximum. The full limit appears right at round start. Recommended 15"))
			Tip(Num(HS2_TR("Тыква гаснет через, сек", "Pumpkin fades after, sec"), "hs2_halloween_life", 0, 600),
				HS2_TR("Невзятая тыква гаснет и появляется в другом месте. 0 — не гаснет. Рекомендуется 120",
					"An untouched pumpkin fades and appears elsewhere. 0 = never. Recommended 120"))
			Tip(Num(HS2_TR("Конфет за тыкву", "Candy per pumpkin"), "hs2_halloween_candy", 0, 20),
				HS2_TR("Конфеты копятся в профиле игрока — пригодятся для ивент-магазина. Рекомендуется 1",
					"Candy is saved in the player profile for the event shop. Recommended 1"))
			Tip(Num(HS2_TR("Монет за тыкву", "Coins per pumpkin"), "hs2_halloween_money", 0, 100),
				HS2_TR("Монеты сразу зачисляются игроку. Рекомендуется 2", "Coins go straight to the player. Recommended 2"))
			Tip(Num(HS2_TR("Не ближе к игрокам, юниты", "Min distance to players, units"), "hs2_halloween_mindist", 0, 3000),
				HS2_TR("Тыква не появляется прямо возле живых игроков — её надо поискать. Рекомендуется 500",
					"Pumpkins don't spawn right next to alive players, they have to be found. Recommended 500"))
		end

		Page("admin_tab_set_light")
		Group("Фонарик выживших (F)")
		Tip(Check("Фонарик выживших на F", "hs2_flash_enabled"),
			"Свой фонарик с анимацией рук вместо стандартного. Только живые выжившие в раунде. Светит с тенями — сквозь стены не пробивает")
		Tip(Num("Фонарик: дальность луча", "hs2_flash_distance", 200, 3000),
			"Как далеко бьёт луч, юниты. Рекомендуется 900")
		Tip(Num("Фонарик: ширина луча", "hs2_flash_fov", 20, 120),
			"Угол конуса света в градусах. Рекомендуется 55")
		Tip(Num("Фонарик: яркость", "hs2_flash_brightness", 0.2, 5, 1),
			"Яркость света фонарика. Рекомендуется 1.5")
		Tip(Num("Фонарик: сколько чужих с тенями", "hs2_flash_others_max", 0, 7),
			"Сколько фонариков других игроков рисуется полноценным светом с тенями (сначала те, что светят на тебя, потом ближайшие в кадре). Движок даёт не больше 8 таких источников вместе со своим. Рекомендуется 4")
		Tip(Check("Фонарик: остальные — мягким светом", "hs2_flash_fallback"),
			"Вкл — фонарики сверх лимита выше светят мягким пятном в точке, куда бьёт луч (без теней, дёшево), так что при 9+ игроках видны все. Может слегка просвечивать сквозь тонкие стены. Рекомендуется вкл")

		Group("ПНВ киллера")
		Tip(Num("ПНВ: дальность", "hs2_nv_range", 300, 4000),
			"Радиус, на котором ПНВ киллера подсвечивает окружение, юниты. Рекомендуется 1400")

		-- магазин (цены во вкладках «Персонажи»/«Магазин» O-меню), эмоции и камера 3-го лица (hs2_charmenu.lua / hs2_emotes.lua)
		Page("admin_tab_set_survivors")
		Group(HS2_T("admin_grp_player_hulls"))
		Tip(Check(HS2_T("set_compact_player_hull"), "sv_bboxrealism"),
			HS2_T("tip_compact_player_hull"))
		Group("Runner")
		Tip(Num("Runner: откат отталкивания, сек", "hs2_runner_shove_cd", 0, 120, 1),
			"Пауза между отталкиваниями. Рекомендуется 40")
		Tip(Num("Runner: дальность зоны, юниты", "hs2_runner_shove_range", 30, 300),
			"Насколько далеко перед Runner может находиться киллер. Рекомендуется 110")
		Tip(Num("Runner: ширина зоны, юниты", "hs2_runner_shove_width", 20, 300),
			"Полная ширина хитбокса отталкивания. Рекомендуется 110")
		Tip(Num("Runner: высота зоны, юниты", "hs2_runner_shove_height", 20, 300),
			"Высота хитбокса отталкивания. Рекомендуется 72")
		Tip(Num("Runner: вертикальный допуск, юниты", "hs2_runner_shove_vertical", 0, 300),
			"Максимальная разница высот Runner и киллера. Рекомендуется 72")
		Tip(Num("Runner: сила толчка, юнитов/сек", "hs2_runner_shove_force", 100, 1500),
			"Скорость, с которой киллер отлетает от Runner. Рекомендуется 520")
		Tip(Num("Runner: замедление, сек", "hs2_runner_shove_slow_time", 0, 10, 1),
			"Длительность запрета спринта и замедления после толчка. Рекомендуется 1.5")
		Tip(Num("Runner: множитель скорости", "hs2_runner_shove_slow_mult", 0.1, 1, 2),
			"Множитель скорости киллера во время замедления. Рекомендуется 0.55")
		Tip(Num("Runner: точность направления", "hs2_runner_shove_dot", -1, 1, 2),
			"Минимальный dot между направлением тела Runner и целью: 1 — строго перед, 0 — полусфера, -1 — вокруг. Рекомендуется 0.15")
		Tip(Num("Runner: адреналин — кулдаун, сек", "hs2_runner_adrenaline_cd", 0, 180, 1),
			"Пауза между активациями адреналина. Рекомендуется 35")
		Tip(Num("Runner: адреналин — бег, км/ч", "hs2_runner_adrenaline_run_kmh", 10, 80, 1),
			"Скорость бега с зажатым Shift во время адреналина. Рекомендуется 47")
		Tip(Num("Runner: адреналин — ходьба, км/ч", "hs2_runner_adrenaline_walk_kmh", 0, 80, 1),
			"Скорость ходьбы без Shift во время адреналина. Рекомендуется 24")
		Tip(Num("Runner: адреналин — длительность, сек", "hs2_runner_adrenaline_time", 0.5, 30, 1),
			"Длительность ускорения после срабатывания. Рекомендуется 8")
		Group("The Angel (выживший)")
		Tip(Num("Ангел: радиус блока", "hs2_angel_radius", 50, 600),
			"Удар киллера по выжившему ближе этого расстояния (юниты) к ангелу с активным блоком целиком уходит на ангела. Рекомендуется 150")
		Tip(Num("Ангел: окно блока, сек", "hs2_angel_block_window", 1, 30),
			"Сколько секунд после нажатия 1 ангел ловит удар. Не поймал — блок всё равно уходит в откат. Рекомендуется 6")
		Tip(Num("Ангел: откат блока ПОСЛЕ использования, сек", "hs2_angel_block_cd", 0, 900),
			"Сколько ждать после срабатывания блока. Возрождение тоже запускает этот откат заново. Рекомендуется 55")
		Tip(Num("Ангел: откат блока С НАЧАЛА раунда, сек", "hs2_angel_block_cd_start", 0, 900),
			"Сколько секунд от старта раунда блок недоступен. Это отдельный откат, не связанный с откатом после использования. Рекомендуется 55")
		Tip(Num("Ангел: возрождение ПОСЛЕ использования, сек", "hs2_angel_revive_cd_after", 0, 1800),
			"Откат возрождения после того, как оно сработало. 0 — раз за раунд и без отката. Рекомендуется 0")
		Tip(Num("Ангел: возрождение С НАЧАЛА раунда, сек", "hs2_angel_revive_cd", 0, 1800),
			"Через сколько секунд от начала раунда ангелу открывается возрождение (раз за раунд). Рекомендуется 240")
		Tip(Num("Ангел: подъём на ритуале через, сек", "hs2_angel_respawn_delay", 0, 10, 1),
			"Пауза между блоком и появлением ангела на его ритуале. Рекомендуется 2")
		Tip(Check("Ангел: блок и возрождение в LMS", "hs2_angel_lms"),
			"Выкл — когда остался последний выживший, блок и возрождение ангела не работают (ритуал — работает). Рекомендуется выкл")
		Tip(Num("Ангел: громкость возрождения на карту", "hs2_angel_res_volume", 0, 1, 2),
			"Звук возрождения слышен на всей карте; это его громкость (0-1). Каждый игрок может ещё приглушить у себя: hs2_cl_angel_res_volume. Рекомендуется 0.35")

		Group("Luck (выживший)")
		Tip(Num("Luck: шанс монетки, %", "hs2_luck_coin_chance", 0, 100),
			"Шанс, что монетка (1) даст +1 заряд удачи (макс. 3). Рекомендуется 50")
		Tip(Num("Luck: откат монетки, сек", "hs2_luck_coin_cd", 0, 120, 1),
			"Откат умения 1 (монетка). Рекомендуется 1.5")
		Tip(Num("Luck: задержка выстрела, сек", "hs2_luck_gun_delay", 0.1, 5, 1),
			"Сколько секунд Luck целится (и замедлен) перед выстрелом. Рекомендуется 1.5")
		Tip(Num("Luck: скорость при прицеливании", "hs2_luck_gun_slow", 0.05, 1, 2),
			"Множитель скорости Luck, пока он целится (0.4 = 40% от обычной). Рекомендуется 0.4")
		Tip(Num("Luck: дальность пистолета", "hs2_luck_gun_range", 200, 5000),
			"Дальность выстрела в юнитах (попадает по игроку-киллеру и по его пиллу). Рекомендуется 1500")
		Tip(Num("Luck: откат пистолета, сек", "hs2_luck_gun_cd", 0, 120),
			"Короткий откат после выстрела (заряды тратятся всё равно). Рекомендуется 5")
		Tip(Num("Luck: цена пистолета, зарядов", "hs2_luck_gun_cost", 1, 3),
			"Сколько зарядов удачи (из 3) тратит пистолет. HELL YEA всегда тратит все 3. Рекомендуется 2")
		Tip(Num("Luck: шанс оглушить на 3 сек", "hs2_luck_stun3_chance", 0, 100),
			"Шанс при попадании. Шансы 3/5/7 сек складываются; остаток — без эффекта. Рекомендуется 30")
		Tip(Num("Luck: шанс оглушить на 5 сек", "hs2_luck_stun5_chance", 0, 100),
			"Шанс при попадании (в сумме с 3 и 7 сек не больше 100). Рекомендуется 20")
		Tip(Num("Luck: шанс оглушить на 7 сек", "hs2_luck_stun7_chance", 0, 100),
			"Шанс при попадании (в сумме с 3 и 5 сек не больше 100). Рекомендуется 10")
		Tip(Num("Luck: шанс HELL YEA, %", "hs2_luck_hellyea_chance", 0, 100),
			"Шанс, что умение 3 (тратит все 3 заряда) даст ускорение. Рекомендуется 50")
		Tip(Num("Luck: длительность HELL YEA", "hs2_luck_hellyea_time", 0.5, 10, 1),
			"Сколько секунд держится ускорение. Рекомендуется 3")
		Tip(Num("Luck: HELL YEA от, км/ч", "hs2_luck_hellyea_kmh_min", 10, 80),
			"Нижняя граница случайной скорости. Рекомендуется 40")
		Tip(Num("Luck: HELL YEA до, км/ч", "hs2_luck_hellyea_kmh_max", 10, 80),
			"Верхняя граница случайной скорости. Рекомендуется 45")
		Tip(Num("Luck: откат HELL YEA, сек", "hs2_luck_hellyea_cd", 0, 120),
			"Короткий откат после умения 3. Рекомендуется 3")
		Tip(Check("Luck: пистолет и HELL YEA в LMS", "hs2_luck_lms"),
			"Выкл — когда остался последний выживший, работают только монетки. Рекомендуется вкл")

		Group("Trapper (выживший)")
		Tip(Num("Trapper: откат растяжки, сек", "hs2_trap_wire_cd", 0, 120),
			"Откат после завершения установки растяжки; постановка первого конца отката не запускает. Рекомендуется 15")
		Tip(Num("Trapper: откат мины, сек", "hs2_trap_mine_cd", 0, 120),
			"Откат после броска мины. Рекомендуется 15")
		Tip(Num("Trapper: откат после снятия ловушек, сек", "hs2_trap_recall_cd", 0, 180),
			"После способности 3 все умения уходят в общий откат. Рекомендуется 25")
		Tip(Num("Trapper: дальность установки", "hs2_trap_reach", 50, 600),
			"Как далеко от себя можно поставить конец растяжки. Рекомендуется 200")
		Tip(Num("Trapper: макс. длина растяжки", "hs2_trap_wire_len", 50, 1500),
			"Наибольшая длина между концами A и B (сквозь стены нельзя). Рекомендуется 300")
		Tip(Num("Trapper: растяжек одновременно", "hs2_trap_wire_max", 1, 10),
			"Сколько растяжек может стоять сразу. Рекомендуется 3")
		Tip(Num("Trapper: скорость после растяжки, км/ч", "hs2_trap_wire_kmh", 5, 60),
			"Киллер, задевший растяжку, бежит не быстрее этого. Рекомендуется 30")
		Tip(Num("Trapper: замедление растяжкой, сек", "hs2_trap_wire_time", 0.5, 15, 1),
			"Сколько секунд держится замедление. Рекомендуется 3")
		Tip(Num("Trapper: мин одновременно", "hs2_trap_mine_max", 1, 6),
			"Сколько мин может лежать сразу. Рекомендуется 2")
		Tip(Num("Trapper: радиус мины", "hs2_trap_mine_radius", 50, 500),
			"Мина срабатывает, когда киллер ближе этого. Рекомендуется 150")
		Tip(Num("Trapper: размытие от мины, сек", "hs2_trap_mine_blur", 0.5, 10, 1),
			"Сколько секунд у киллера размыт экран. Рекомендуется 3")
		Tip(Num("Trapper: поворот камеры, градусы", "hs2_trap_mine_turn", 0, 360),
			"Насколько плавно разворачивает камеру киллера (0 — не разворачивать). Рекомендуется 120")
		Tip(Num("Trapper: шанс ускорения киллера, %", "hs2_trap_boost_chance", 0, 100),
			"После размытия киллер получает рывок — честная компенсация за дезориентацию. Рекомендуется 100")
		Tip(Num("Trapper: скорость рывка киллера", "hs2_trap_boost_kmh", 10, 80),
			"Скорость рывка киллера после мины. Рекомендуется 45")
		Tip(Num("Trapper: длительность рывка, сек", "hs2_trap_boost_time", 0.5, 10, 1),
			"Сколько секунд длится рывок. Рекомендуется 2")
		Tip(Num("Trapper: радиус хлопка при снятии", "hs2_trap_recall_radius", 50, 800),
			"Киллеры ближе этого к мине при снятии ловушек получают ослабленный эффект. Рекомендуется 250")
		Tip(Num("Trapper: сила эффекта при снятии", "hs2_trap_recall_mul", 0, 1, 2),
			"Множитель размытия/поворота/рывка от хлопка при снятии (0 — без эффекта). Рекомендуется 0.35")
		Tip(Check("Trapper: ловушки в LMS", "hs2_trap_lms"),
			"Выкл — когда остался последний выживший, новые ловушки не ставятся (стоящие работают). Рекомендуется вкл")

		Group("Night-Guard (выживший)")
		Check("Night-Guard: ночное видение камер", "hs2_ng_cam_nightvision")
		Tip(Num("Night-Guard: шокер после начала раунда, сек", "hs2_ng_taser_unlock", 0, 300),
			"Первый выстрел шокером доступен только через столько секунд после начала раунда. Рекомендуется 25")
		Tip(Num("Night-Guard: откат шокера, сек", "hs2_ng_taser_cd", 0, 300),
			"Откат после выстрела (попал или нет). Отмена прицела даёт паузу 1 сек. Рекомендуется 35")
		Tip(Num("Night-Guard: дальность шокера", "hs2_ng_taser_range", 100, 3000),
			"Как далеко летит дротик (на прицеле показано в метрах). Рекомендуется 700")
		Tip(Num("Night-Guard: время прицела, сек", "hs2_ng_taser_aim_time", 1, 20),
			"Сколько шокер остаётся поднятым до автоматического опускания. Выстрел — повторным нажатием 1; автоматически не срабатывает. Рекомендуется 20")
		Tip(Num("Night-Guard: конус захвата, °", "hs2_ng_taser_cone", 1, 30),
			"Насколько точно надо целиться: киллер внутри этого угла (и без стены между вами) захватывается. Рекомендуется 6")
		Tip(Num("Night-Guard: оглушение 1-й ступени, сек", "hs2_ng_taser_stun", 0, 10, 1),
			"Оглушение при выстреле на первой ступени автозаряда. Рекомендуется 1.5")
		Tip(Num("Night-Guard: заряд 1-й ступени, сек", "hs2_ng_taser_s1", 0.05, 3, 1),
			"Задержка до первой ступени автозаряда. Текущее значение по умолчанию: 2.5 сек")
		Tip(Num("Night-Guard: заряд 2-й ступени, сек", "hs2_ng_taser_s2", 0.2, 30, 1),
			"Время автозаряда до второй ступени. Текущее значение по умолчанию: 8 сек")
		Tip(Num("Night-Guard: заряд 3-й ступени, сек", "hs2_ng_taser_s3", 0.3, 60, 1),
			"Время автозаряда до третьей ступени. Текущее значение по умолчанию: 16 сек")
		Tip(Num("Night-Guard: оглушение 2-й ступени, сек", "hs2_ng_taser_stun2", 0, 15, 1),
			"Оглушение при выстреле на второй ступени; также размывается экран киллера. Рекомендуется 5")
		Tip(Num("Night-Guard: оглушение 3-й ступени, сек", "hs2_ng_taser_stun3", 0, 15, 1),
			"Оглушение при выстреле на третьей ступени. Рекомендуется 5")
		Tip(Num("Night-Guard: размытие 3-й ступени, сек", "hs2_ng_taser_blur3", 0, 10, 1),
			"3-я ступень: столько секунд размыт экран киллера (а вперёд/назад перепутаны до конца провода). Рекомендуется 2")
		Tip(Num("Night-Guard: провод держит, сек", "hs2_ng_tether_time", 1, 30, 1),
			"Сколько секунд после попадания киллер и охранник связаны проводом (не меньше оглушения + 1). Рвётся, если разойтись дальше 1.5× дальности шокера. Рекомендуется 8")
		Tip(Num("Night-Guard: киллер на проводе, км/ч", "hs2_ng_tether_killer_kmh", 1, 40),
			"После попадания киллер (после оглушения) идёт не быстрее этого, пока провод держит. Рекомендуется 4")
		Tip(Num("Night-Guard: охранник на проводе, км/ч", "hs2_ng_tether_guard_kmh", 2, 40),
			"Пока провод держит киллера, охранник тоже идёт не быстрее этого. Рекомендуется 7")
		Group(HS2_TR("Night-Guard: скорость на проводе по ступеням", "Night-Guard: tether speeds by stage"))
		for stage = 1, 3 do
			for _, side in ipairs({
				{ key = "guard", name = HS2_TR("охранник", "guard") },
				{ key = "killer", name = HS2_TR("киллер", "killer") },
			}) do
				local cvar = "hs2_ng_tether_s" .. stage .. "_" .. side.key .. "_kmh"
				Tip(Num(HS2_TR("Провод: ступень " .. stage .. ", " .. side.name .. ", км/ч", "Tether: stage " .. stage .. ", " .. side.name .. ", km/h"), cvar, 0, 40, 1),
					HS2_TR("Максимальная скорость персонажа этой стороны, пока Night-Guard удерживает её проводом на этой ступени.", "Speed cap for this side while Night-Guard's tether holds at this stage."))
			end
		end
		Tip(Num("Night-Guard: своя скорость при прицеле (×)", "hs2_ng_taser_aim_slow", 0.05, 1, 2),
			"Насколько охранник медленнее, пока держит шокер. Рекомендуется 0.6")
		Tip(Num("Night-Guard: макс. камер", "hs2_ng_cam_count", 1, 8),
			"Охранник ставит камеры сам (зажать 2, глядя на стену/потолок). Больше этого — новая заменяет самую старую. Рекомендуется 4")
		Tip(Num("Night-Guard: дальность установки камеры", "hs2_ng_cam_reach", 50, 800),
			"Как далеко от себя (по взгляду) можно поставить камеру. Рекомендуется 250")
		Tip(Num("Night-Guard: сеанс камер, сек", "hs2_ng_cam_time", 3, 60),
			"Запас времени камер: вышел раньше — остаток сохраняется; кончился — перезарядка и новый запас. Рекомендуется 20")
		Tip(Num("Night-Guard: перезарядка камер, сек", "hs2_ng_cam_cd", 0, 600),
			"Откат, когда запас времени камер кончился (ранний выход отката не даёт). Рекомендуется 120")
		Tip(Num("Night-Guard: запасов камер за раунд", "hs2_ng_cam_uses", 1, 10),
			"Сколько раз за раунд выдаётся полный запас времени камер. Рекомендуется 3")
		Tip(Num("Night-Guard: дальность засветки через камеру", "hs2_ng_cam_mark_range", 200, 5000),
			"На какой дистанции от камеры можно удерживать цель для засветки. Рекомендуется 1800")
		Tip(Num("Night-Guard: допуск по вертикали, °", "hs2_ng_cam_mark_pitch", 10, 90),
			"Допуск по углу вверх/вниз для засветки через камеру. Рекомендуется 36")
		Tip(Num("Night-Guard: допуск по горизонтали, °", "hs2_ng_cam_mark_yaw", 10, 180),
			"Допуск по углу влево/вправо для засветки через камеру. Рекомендуется 76")
		Tip(Num("Night-Guard: конус засветки, °", "hs2_ng_cam_mark_cone", 1, 30),
			"Минимально допустимый угол между направлением камеры и целью для засветки. Рекомендуется 4")
		Tip(Num("Night-Guard: удержание цели для засветки, сек", "hs2_ng_cam_mark_hold", 0.5, 15, 1),
			"Сколько нужно стабильно удерживать цель в кадре, чтобы сработала засветка. Рекомендуется 2.5")
		Tip(Num("Награды: отметка киллера, монет", "hs2_reward_mark", 0, 500),
			"Сколько монет получает выживший, когда его камера Night-Guard замечает киллера. Один и тот же киллер засчитывается не чаще раза в hs2_reward_mark_cd сек. Рекомендуется 15")
		Tip(Num("Награды: повтор отметки того же киллера, сек", "hs2_reward_mark_cd", 0, 300),
			"Пауза перед повторной наградой за того же киллера (против фарма камерой). Рекомендуется 20")
		Tip(Num("Награды: попадание по киллеру, монет", "hs2_reward_hit", 0, 500),
			"Пистолет Luck с оглушением, попадание шокера, срабатывание мины, ослепление фонарём. Рекомендуется 25")
		Tip(Num("Награды: помощь союзнику, монет", "hs2_reward_help", 0, 500),
			"Блок ангела спас выжившего от удара или возрождение погибшего. Рекомендуется 40")
		Tip(Num("Награды: лимит за раунд, монет", "hs2_reward_cap", 0, 5000),
			"Сколько всего монет за отметки, попадания и помощь игрок может получить за один раунд. Задания и победа в лимит не входят. 0 — без лимита. Рекомендуется 150")
		Tip(Num("Задания: размер модели, юнитов", "hs2_task_model_size", 0, 160),
			"Модели заданий (пульты/щитки) ужимаются по габаритам, чтобы не загораживать проходы. 0 — исходный размер. Рекомендуется 48")
		Tip(Num("Night-Guard: ослепление, сек", "hs2_ng_flash_blind", 0.5, 10, 1),
			"Сколько секунд у киллера тёмно-серый экран (без белой вспышки). Рекомендуется 3")
		Tip(Num("Night-Guard: откат фонаря, сек", "hs2_ng_flash_cd", 0, 300),
			"Откат вспышки фонаря. Рекомендуется 30")
		Tip(Num("Night-Guard: дальность фонаря", "hs2_ng_flash_range", 100, 2000),
			"Как далеко бьёт вспышка. Рекомендуется 600")
		Tip(Num("Night-Guard: конус фонаря, °", "hs2_ng_flash_cone", 5, 60),
			"Ширина луча: киллер в этом угле и без стены между вами слепнет. Рекомендуется 25")
		Tip(Check("Night-Guard: шокер и камеры в LMS", "hs2_ng_lms"),
			"Выкл — когда остался последний выживший, работает только фонарь. Рекомендуется вкл")

		Page("admin_tab_set_shop")
		Group("Эмоции (колесо на G)")
		Tip(Check("Эмоции включены", "hs2_emotes_enabled"),
			"Колесо эмоций (G, меняется в O-меню → «Бинды») и покупка эмоций в O-меню → иконка «Эмоции». Выкл — эмоции нельзя запускать (купленные остаются); используйте, если анимации или модели AM4 работают некорректно. Рекомендуется вкл")
		Tip(Check("Эмоции вне раунда (лобби)", "hs2_emote_lobby"),
			"Можно ли танцевать в ожидании и после конца раунда. Рекомендуется вкл")
		Tip(Check("Эмоции живым выжившим в раунде", "hs2_emote_round"),
			"Во время раунда эмоции доступны живым игрокам обеих команд вне формы пилла. Рекомендуется вкл")
		Tip(Check("Запрет эмоций во время погони", "hs2_emote_chase_block"),
			"Если киллер гонится за выжившим, эмоцию не запустить, а начатая прерывается. Рекомендуется вкл")
		Tip(Check("Урон отменяет эмоцию", "hs2_emote_damage_cancel"),
			"Любой полученный урон сразу прерывает эмоцию. Рекомендуется вкл")
		Tip(Num("Макс. длина танца, сек", "hs2_emote_max_time", 0, 300),
			"Сколько максимум длится зацикленная эмоция (танец и т.п.). 0 — пока игрок сам не отменит. Жесты (машет, кивает) играют один раз. Рекомендуется 30")
		Tip(Check("Музыка у эмоций", "hs2_emote_music"),
			"Танцы AM4 играют свою музыку от игрока (её слышат все рядом — киллер тоже). Каждый игрок может выключить у себя в настройках. Рекомендуется вкл")
		Tip(Check("Эмоции ActMod — своя коллекция встроена в режим (Pack 3)", "hs2_cl_emotes_actmod"),
			"Анимации ActMod и Base Anim-AM4 уже встроены в режим (Pack 3). Выкл — эмоции нельзя запускать (купленные остаются). Используйте, если анимации работают некорректно. Рекомендуется вкл")

		Group("Камера 3-го лица")
		Tip(Num("3-е лицо: 0 нельзя / 1 вне раунда / 2 и в раунде", "hs2_tp_allow", 0, 2),
			"0 — 3-е лицо выключено для всех (кроме эмоций — во время танца камера всё равно отъезжает). 1 — только вне раунда. 2 — ещё и живым выжившим в раунде. Киллеру не даётся. Рекомендуется 2")
		Tip(Num("3-е лицо: макс. дистанция камеры", "hs2_tp_max_dist", 40, 300),
			"Игрок сам выбирает дистанцию в O-меню, но не дальше этого числа (юниты). Рекомендуется 140")

		Group("Цены: киллеры и выжившие")
		local chars = {}
		for id in pairs(HS2_CHARACTERS or {}) do
			if HS2_PRICE_CVARS[HS2_PriceCV(id)] then chars[#chars + 1] = id end
		end
		table.sort(chars, function(a, b) return (HS2_CHARACTERS[a].name or a) < (HS2_CHARACTERS[b].name or b) end)
		for _, id in ipairs(chars) do
			Tip(Num("Цена: " .. (HS2_CHARACTERS[id].name or id), HS2_PriceCV(id), 0, 20000),
				"Сколько монет стоит персонаж в O-меню (вкладки «Персонажи» и «Магазин»). 0 — бесплатно (выдаётся по кнопке). Уже купленный остаётся у игрока; при запрете пилла возвращается текущая цена")
		end

		Group("Цены: эмоции")
		for _, e in ipairs(HS2_EMOTES or {}) do
			Tip(Num("Цена: " .. (e.ru or e.id), HS2_PriceCV(e.id), 0, 10000),
				"Сколько монет стоит эмоция в O-меню → иконка «Эмоции». 0 — есть у всех бесплатно")
		end

		-- вкладка «По умолчанию»: у каждой настройки — текущее значение и умолчание.
		-- r16: умолчание можно задать своё (хранится на сервере в data/hs2_defaults.json), все сбросы берут его
		Page("admin_tab_set_defaults")
		local function DefOf(cvar)
			if HS2_CustomDefs[cvar] ~= nil then return tostring(HS2_CustomDefs[cvar]) end
			local cv = GetConVar(cvar)
			return cv and cv:GetDefault()
		end
		local function Same(cvar)
			local d = tonumber(DefOf(cvar))
			return not d or math.abs(HS2_CVVal(cvar, d) - d) < 0.001
		end
		local function TopBtn(text, tip, ask, action)
			local row = DarkRow(34)
			local b = vgui.Create("DButton", row)
			b:Dock(FILL)
			b:DockMargin(8, 4, 8, 4)
			b:SetText(text)
			b:SetTooltip(tip)
			b.DoClick = function()
				Derma_Query(ask, "HS2", HS2_TR("Да", "Yes"), function()
					HS2_AdminSend(action)
					HS2_PlayUISound("click")
				end, HS2_TR("Нет", "No"))
			end
		end
		TopBtn(HS2_TR("Сбросить ВСЕ настройки к умолчаниям", "Reset ALL settings to defaults"),
			"Возвращает каждую настройку из этого меню к её умолчанию: своему (жёлтое поле справа), иначе из shared.lua",
			HS2_TR("Сбросить все настройки к умолчаниям?", "Reset all settings to defaults?"), "defaults_all")
		TopBtn(HS2_TR("Сделать ВСЕ текущие значения умолчаниями", "Make ALL current values the defaults"),
			"Запоминает сейчас выставленные значения как свои умолчания (на сервере, data/hs2_defaults.json). Дальше любой «Сброс» вернёт именно их",
			HS2_TR("Запомнить все текущие значения как умолчания?", "Save all current values as defaults?"), "defaults_save_all")
		TopBtn(HS2_TR("Забыть свои умолчания (вернуть из shared.lua)", "Forget custom defaults (use shared.lua)"),
			"Удаляет все свои умолчания; сбросы снова будут возвращать встроенные значения из shared.lua. Сами настройки не меняются",
			HS2_TR("Забыть все свои умолчания?", "Forget all custom defaults?"), "defaults_clear_all")
		for _, r in ipairs(regs) do
			if DefOf(r.cvar) then
				local row = DarkRow(28)
				local lbl = vgui.Create("DLabel", row)
				lbl:Dock(FILL)
				lbl:DockMargin(8, 0, 4, 0)
				lbl:SetFont("HS2_ScoreSmall")
				local b = vgui.Create("DButton", row)
				b:Dock(RIGHT)
				b:DockMargin(0, 3, 6, 3)
				b:SetWide(70)
				b:SetText(HS2_TR("Сброс", "Reset"))
				b:SetTooltip("Вернуть настройку к её умолчанию")
				b.DoClick = function()
					HS2_PlayUISound("click")
					HS2_AdminSend("setconvar", r.cvar, DefOf(r.cvar))
				end
				local clr = vgui.Create("DButton", row)
				clr:Dock(RIGHT)
				clr:DockMargin(0, 3, 4, 3)
				clr:SetWide(26)
				clr:SetText("×")
				clr:SetTooltip("Забыть своё умолчание этой настройки (вернуть встроенное из shared.lua)")
				clr.DoClick = function()
					HS2_PlayUISound("click")
					HS2_AdminSend("set_default", r.cvar, "")
				end
				local cur = vgui.Create("DButton", row)
				cur:Dock(RIGHT)
				cur:DockMargin(0, 3, 4, 3)
				cur:SetWide(84)
				cur:SetText(HS2_TR("= текущее", "= current"))
				cur:SetTooltip("Сделать текущее значение умолчанием этой настройки")
				cur.DoClick = function()
					HS2_PlayUISound("click")
					local cv = GetConVar(r.cvar)
					HS2_AdminSend("set_default", r.cvar, cv and cv:GetString() or tostring(HS2_CVVal(r.cvar, 0)))
				end
				local ent = vgui.Create("DTextEntry", row)
				ent:Dock(RIGHT)
				ent:DockMargin(0, 3, 4, 3)
				ent:SetWide(64)
				ent:SetNumeric(true)
				ent:SetUpdateOnType(false)
				ent:SetTooltip("Своё умолчание: впишите число и нажмите Enter")
				ent.OnEnter = function(self)
					local v = self:GetValue()
					if tonumber(v) then
						HS2_PlayUISound("click")
						HS2_AdminSend("set_default", r.cvar, v)
					end
				end
				local function Upd()
					local d = DefOf(r.cvar)
					local own = HS2_CustomDefs[r.cvar] ~= nil
					local same = Same(r.cvar)
					local now = string.format("%." .. (r.dec or 0) .. "f", HS2_CVVal(r.cvar, 0))
					lbl:SetText(r.label .. ":  " .. now .. (same and "" or ("   (" .. HS2_TR("по умолчанию ", "default ") .. d .. ")")))
					lbl:SetTextColor(same and Color(160, 160, 170) or Color(255, 214, 120))
					b:SetEnabled(not same)
					clr:SetEnabled(own)
					if not ent:HasFocus() then
						ent:SetText(d)
						ent:SetTextColor(own and Color(255, 214, 120) or Color(240, 245, 250))
					end
				end
				Upd()
				row.Think = function()
					if (row.nextT or 0) > RealTime() then return end
					row.nextT = RealTime() + 0.5
					Upd()
				end
			end
		end

		-- отдельная вкладка: запрет пилл паков (hs2_pillban.lua)
		HS2_BuildPillBanTab(NewTab("admin_tab_pillban"))
	end

	-- r24: слева — панель разделов вместо полосы вкладок; все вкладки в одном стиле
	if HS2_SetUI_Nav then HS2_SetUI_Nav(frame, sheet) end
end

--[[ SPAWN MENU RULES + MENU COMMANDS ]]

-- Обычные игроки: Q-меню (spawnmenu) не открывается НИКОГДА, в лобби и в раунде.
-- Админы/супер-админы: без ограничений.
hook.Add("OnSpawnMenuOpen", "HS2_SpawnMenuRules", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	-- открывается только через F1 (админ)
	if ply:IsAdmin() and HS2_QOpen then
		return
	end
	return false
end)

-- Страховка: если spawnmenu всё же открылся обходным путём (аддон/команда) — закрываем
hook.Add("Think", "HS2_SpawnMenuGuard", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	if ply:IsAdmin() and HS2_QOpen then
		return
	end
	if g_SpawnMenu and IsValid(g_SpawnMenu) and g_SpawnMenu:IsVisible() then
		-- CloseSpawnMenu() в этой сборке отсутствует (nil) -> закрываем через сам панель
		if isfunction(g_SpawnMenu.Close) then
			g_SpawnMenu:Close()
		else
			g_SpawnMenu:SetVisible(false)
		end
		HS2_QOpen = false
	end
end)

HS2_ToggleCD = 0

local function HS2_ToggleMenu()
	if CurTime() < (HS2_ToggleCD or 0) then return end

	HS2_ToggleCD = CurTime() + 0.3

	if IsValid(HS2_MenuFrame) then
		HS2_MenuFrame:Close()
		HS2_MenuFrame = nil
	else
		HS2_OpenMenu()
	end
end

local function HS2_ToggleAdmin()
	if CurTime() < (HS2_ToggleCD or 0) then return end

	HS2_ToggleCD = CurTime() + 0.3

	if IsValid(HS2_AdminFrame) then
		HS2_AdminFrame:Close()
		HS2_AdminFrame = nil
	else
		HS2_OpenAdminMenu()
	end
end

concommand.Add("hs2_menu", function()
	HS2_ToggleMenu()
end)

concommand.Add("hs2_adminmenu", function()
	HS2_ToggleAdmin()
end)

concommand.Add("hs2_models", function()
	HS2_OpenModelBrowser()
end)

--[[ HUD CORE ]]

local oniDisplayCache = setmetatable({}, {__mode = "k"})
local function OniDisplay(ply, pill)
	if not IsValid(pill) or not pill:GetNWBool("OniShapeshifted", false) then
		oniDisplayCache[ply] = nil
		return nil
	end
	local raw = ply:GetNWString("HS2_OniDisplay", "")
	local cached = oniDisplayCache[ply]
	if not cached or cached.raw ~= raw then
		local data = raw ~= "" and util.JSONToTable(raw) or nil
		cached = {raw = raw, data = istable(data) and data or nil}
		oniDisplayCache[ply] = cached
	end
	return cached.data or {name = "?", hp = 0, max = 1}
end

function HS2_GetDisplayName(ply)
	if not IsValid(ply) then return "" end
	local pill = HS2.GetPillEnt and HS2.GetPillEnt(ply)
	local data = OniDisplay(ply, pill)
	if data then return data.name or "?" end
	return ply:Nick()
end

function HS2_GetDisplayHealth(ply)
	if not IsValid(ply) then return 0, 100 end
	local pill = HS2.GetPillEnt and HS2.GetPillEnt(ply)
	local data = OniDisplay(ply, pill)
	if data then return tonumber(data.hp) or 0, math.max(1, tonumber(data.max) or 1) end
	if IsValid(pill) and isfunction(pill.GetPillHealth) then
		return pill:GetPillHealth(), tonumber(pill.formTable and pill.formTable.health) or ply:GetMaxHealth()
	end
	return ply:Health(), ply:GetMaxHealth()
end

local function HS2_HUDData(ply)
	local state = GetGlobalInt("HS2_State", 0)
	local lms = GetGlobalBool("HS2_LMS", false)
	local endTime = GetGlobalFloat("HS2_EndTime", 0)

	if lms then
		endTime = GetGlobalFloat("HS2_LMS_EndTime", 0)

		if endTime <= 0 or CurTime() > endTime + 15 then
			lms = false
			endTime = GetGlobalFloat("HS2_EndTime", 0)
		end
	end

	local stamina = ply:GetNWFloat("HS2_Stamina", 0)
	local maxStamina = ply:GetNWFloat("HS2_MaxStamina", 0)

	if maxStamina <= 0 then
		stamina = 100
		maxStamina = 100
	end

	HS2_StamSmooth = HS2_StamSmooth or stamina
	HS2_StamSmooth = Lerp(math.min(1, FrameTime() * 14), HS2_StamSmooth, stamina)

	if math.abs(HS2_StamSmooth - stamina) < 0.05 then
		HS2_StamSmooth = stamina
	end

	stamina = HS2_StamSmooth

	local tasksTotal = #(HS2_TaskPoints or {})
	local tasksDone = 0

	for _, t in ipairs(HS2_TaskPoints or {}) do
		if t.done then
			tasksDone = tasksDone + 1
		end
	end

	local spec = nil

	if HS2_IsSpectatorCl(ply) then
		local ot = ply:GetObserverTarget()

		if IsValid(ot) and ot:IsPlayer() then
			local sm = ot:GetNWFloat("HS2_MaxStamina", 0)
			local ss = ot:GetNWFloat("HS2_Stamina", 0)

			if sm <= 0 then
				sm = 100
				ss = 100
			end

			if HS2_SpecSmoothFor ~= ot then
				HS2_SpecSmoothFor = ot
				HS2_SpecStamSmooth = ss
			end

			HS2_SpecStamSmooth = Lerp(math.min(1, FrameTime() * 14), HS2_SpecStamSmooth or ss, ss)

			if math.abs(HS2_SpecStamSmooth - ss) < 0.05 then
				HS2_SpecStamSmooth = ss
			end

			local hp, maxHp = HS2_GetDisplayHealth(ot)
			spec = {
				name = HS2_GetDisplayName(ot),
				health = hp,
				maxHealth = maxHp,
				stamina = HS2_SpecStamSmooth,
				maxStamina = sm,
				fraction = math.Clamp(HS2_SpecStamSmooth / sm, 0, 1),
				speed = math.Round(ot:GetVelocity():Length2D() * 0.09144)
			}
		end
	end

	return {
		state = state,
		lms = lms,
		timeLeft = math.max(0, endTime - CurTime()),
		lmsPlayer = GetGlobalString("HS2_LMS_Player", ""),
		money = ply:GetNWInt("HS2_Money", 0),
		levelSurv = ply:GetNWInt("HS2_LevelSurv", 1),
		levelKill = ply:GetNWInt("HS2_LevelKill", 1),
		stamina = stamina,
		maxStamina = maxStamina,
		fraction = math.Clamp(stamina / maxStamina, 0, 1),
		tasksDone = tasksDone,
		tasksTotal = tasksTotal,
		team = ply:Team(),
		teamColor = team.GetColor(ply:Team()) or Color(255, 255, 255),
		alive = ply:Alive(),
		health = ply:Health(),
		speed = math.Round(ply:GetVelocity():Length2D() * 0.09144),
		nvOn = HS2_NVOn == true,
		chasePhase = (HS2_ChaseState and HS2_ChaseState.phase) or 0,
		spec = spec
	}
end

hook.Add("HUDPaint", "HS2_HUDPaint", function()
	local ply = LocalPlayer()

	if not IsValid(ply) then return end
	if ply:GetNWString("HS2_CharID", "") == "survivor_nightguard"
		and ply:GetNWFloat("HS2_NGWatchUntil", 0) > CurTime() then return end

	local skinName = GetConVarString("hs2_hud_skin") or ""
	local skin = HS2_HUDSkins[skinName] or HS2_HUDSkins.myhud or HS2_HUDSkins.default

	if skin then
		local d = HS2_HUDData(ply)
		local fn

		if HS2_IsSpectatorCl(ply) and d.state == 1 then
			fn = skin.DrawSpectator or skin.Draw
		elseif d.team == TEAM_HS_KILLER then
			fn = skin.DrawKiller or skin.Draw
		elseif d.team == TEAM_HS_SURVIVOR then
			fn = skin.DrawSurvivor or skin.Draw
		else
			fn = skin.DrawLobby or skin.Draw
		end

		if fn then
			fn(ply, d)
		end
	end

	local activeRewards = {}
	local ry = 200

	for _, r in ipairs(HS2_Rewards) do
		if CurTime() < r.endT then
			local alpha = math.Clamp((r.endT - CurTime()) / 0.5, 0, 1) * 255

			local pc = Color(math.floor((r.r + 255 * 2) / 3), math.floor((r.g + 255 * 2) / 3), math.floor((r.b + 255 * 2) / 3))
			HS2_PastelChip(r.text, "HS2_ScoreSmall", ScrW() - 24, ry - 12, pc, alpha, 2, 40 + #activeRewards)

			ry = ry + 34

			table.insert(activeRewards, r)
		end
	end

	HS2_Rewards = activeRewards

	if HS2_WH and CurTime() < HS2_WH.endTime and GetConVarString("hs2_hud_skin") ~= "forsaken" then
		-- маленький пастельный чип с «глазом» и обратным отсчётом (вместо крупного текста)
		local left = math.ceil(HS2_WH.endTime - CurTime())
		local wc = HS2_WH.color or Color(255, 60, 60)
		local pc = Color(math.floor((wc.r + 510) / 3), math.floor((wc.g + 510) / 3), math.floor((wc.b + 510) / 3))
		local cw = HS2_PastelChip("     " .. HS2_TR("ВХ ", "WH ") .. left, "HS2_ScoreSmall", ScrW() - 24, 104, pc, 235, 2, 88)
		local ex, ey = ScrW() - 24 - cw + 16, 104 + 12
		draw.RoundedBox(6, ex - 6, ey - 4, 12, 8, Color(22, 18, 30, 235))
		draw.RoundedBox(2, ex - 2, ey - 2, 4, 4, Color(pc.r, pc.g, pc.b, 255))
	end

	if HS2_Flash and CurTime() < HS2_Flash.endTime then
		local remain = (HS2_Flash.endTime - CurTime()) / HS2_Flash.length

		surface.SetDrawColor(HS2_Flash.color.r, HS2_Flash.color.g, HS2_Flash.color.b, HS2_Flash.alpha * remain)
		surface.DrawRect(0, 0, ScrW(), ScrH())
	else
		HS2_Flash = nil
	end

	if HS2_Vignette and CurTime() < HS2_Vignette.endTime then
		surface.SetDrawColor(HS2_Vignette.color.r, HS2_Vignette.color.g, HS2_Vignette.color.b, HS2_Vignette.alpha)
		surface.DrawRect(0, 0, ScrW(), ScrH())
	else
		HS2_Vignette = nil
	end
end)

--[[ COSMETICS SELECTOR: C = браузер моделей для игроков, косметика для админов ]]

HS2_CosmeticsFrame = nil
HS2_CosmeticsList = nil
HS2_CosmeticsPreview = nil
HS2_CosmeticsShowHidden = false

hook.Add("OnContextMenuOpen", "HS2_CosmeticsMenu", function()
	local ply = LocalPlayer()

	if not IsValid(ply) then return end
	-- r16: C открывает браузер моделей у ВСЕХ (раньше у админов не открывалось ничего);
	-- косметика для админов — кнопкой внутри браузера / hs2_cosmetics_menu
	if gui.IsGameUIVisible() or vgui.GetKeyboardFocus() then return false end
	if GetGlobalInt("HS2_State", 0) == 0 then
		if IsValid(HS2_ModelFrame) then
			HS2_ModelFrame:Close()
			HS2_ModelFrame = nil
		else
			HS2_OpenModelBrowser()
		end
	else
		HS2_OpenModelBrowser()
	end

	return false
end)

concommand.Add("hs2_cosmetics_menu", function()
	local ply = LocalPlayer()

	if IsValid(ply) and ply:IsAdmin() then
		HS2_OpenCosmeticsMenu()
	end
end)

function HS2_RequestCosmetics(model)
	net.Start("HS2_CosmeticsRequest")
	net.WriteBool(HS2_CosmeticsShowHidden and LocalPlayer():IsSuperAdmin())
	net.WriteString(model or HS2_ModelSelected or LocalPlayer():GetModel() or "")
	net.SendToServer()
end

function HS2_OpenCosmeticsMenu()
	if IsValid(HS2_CosmeticsFrame) then
		HS2_CosmeticsFrame:Remove()
		HS2_CosmeticsFrame = nil
	end

	local frame = vgui.Create("DFrame")
	frame:SetSize(620, 460)
	frame:Center()
	frame:SetTitle(HS2_T("cos_title"))
	frame:SetSizable(true)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	HS2_UIFrameSounds(frame)
	HS2_SetUI_Frame(frame)

	HS2_CosmeticsFrame = frame

	local preview = vgui.Create("DModelPanel", frame)
	preview:SetPos(10, 30)
	preview:SetSize(220, 390)
	HS2_PreviewSetup(preview, "models/player/phoenix.mdl", { spin = 14 })

	HS2_CosmeticsPreview = preview

	local list = vgui.Create("DListView", frame)
	list:SetPos(240, 30)
	list:SetSize(360, 310)
	list:AddColumn(HS2_T("col_skin"))
	list:AddColumn(HS2_T("col_status"))

	HS2_DarkList(list)

	list.OnRowSelected = function(lst, idx, pnl)
		HS2_PlayUISound("click")

		if HS2_CosmeticsPreview and pnl.hs2_model then
			HS2_PreviewSetup(HS2_CosmeticsPreview, pnl.hs2_model, { spin = 14 })
		end
	end

	list.OnRowRightClick = function(lst, lineid, pnl)
		if not LocalPlayer():IsSuperAdmin() then return end
		if not pnl.hs2_model then return end

		HS2_PlayUISound("click")

		local menu = DermaMenu()

		menu:AddOption(HS2_T("cos_block"), function()
			HS2_AdminSend("restrict", pnl.hs2_model, "on")
			timer.Simple(0.3, HS2_RequestCosmetics)
		end)

		menu:AddOption(HS2_T("cos_unblock"), function()
			HS2_AdminSend("restrict", pnl.hs2_model, "off")
			timer.Simple(0.3, HS2_RequestCosmetics)
		end)

		menu:Open()
	end

	HS2_CosmeticsList = list

	if LocalPlayer():IsSuperAdmin() then
		local showHidden = vgui.Create("DCheckBoxLabel", frame)
		showHidden:SetPos(240, 345)
		showHidden:SetSize(360, 20)
		showHidden:SetText(HS2_T("cos_showhidden"))
		showHidden:SetChecked(HS2_CosmeticsShowHidden)

		showHidden.OnChange = function(pnl, val)
			HS2_CosmeticsShowHidden = val
			HS2_RequestCosmetics()
		end
	end

	local applyBtn = vgui.Create("DButton", frame)
	applyBtn:SetPos(240, 395)
	applyBtn:SetSize(180, 30)
	applyBtn:SetText(HS2_T("cos_apply"))

	applyBtn.DoClick = function()
		HS2_PlayUISound("click")

		if GetGlobalInt("HS2_State", 0) == 1 then
			HS2_PlayUISound("error")
			return
		end

		local sel = list:GetSelectedLine()

		if not sel then return end

		local line = list:GetLine(sel)

		if not line or not line.hs2_model or line.hs2_restricted then return end

		net.Start("HS2_EquipCosmetic")
		net.WriteString(line.hs2_model)
		net.SendToServer()
	end

	local refreshBtn = vgui.Create("DButton", frame)
	refreshBtn:SetPos(430, 395)
	refreshBtn:SetSize(150, 30)
	refreshBtn:SetText(HS2_T("cos_refresh"))

	refreshBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_RequestCosmetics()
	end

	HS2_RequestCosmetics()
end

-- Единственный источник каталога косметики на клиенте.
-- ВАЖНО: не трогаем HS2_RestrictedModels (замки приходят отдельно через HS2_RestrictedList),
-- иначе баны супер-админа затирались бы каждым ответом каталога.
net.Receive("HS2_CosmeticsData", function()
	local list = net.ReadTable() or {}
	local current = net.ReadString() or ""
	local appearance = net.ReadTable() or {}

	HS2_CosmeticsCatalog = list
	if appearance.model == HS2_ModelSelected then
		HS2_ModelAppearanceModel = appearance.model
		HS2_ModelAppearanceSettings = appearance
		if IsValid(HS2_ModelPreview) and HS2_ModelSelected then
			HS2_ApplyModelPreviewAppearance(HS2_ModelSelected, appearance.modelSettings)
		end
	end

	if HS2_RebuildModelGrid then
		HS2_RebuildModelGrid()
	end

	if not IsValid(HS2_CosmeticsList) then return end

	HS2_CosmeticsList:Clear()

	local isSuper = LocalPlayer():IsSuperAdmin()

	for _, c in ipairs(list) do
		local restricted = (c.restricted == true) or (HS2_RestrictedModels[c.model] == true)
		local skip = restricted and not isSuper

		if not skip then
			local status

			if restricted then
				status = HS2_T("cos_hidden")
			elseif c.model == current then
				status = HS2_T("status_equipped")
			else
				status = HS2_T("status_available")
			end

			local line = HS2_CosmeticsList:AddLine(c.name, status)
			line.hs2_model = c.model
			line.hs2_restricted = restricted

			if restricted then
				for _, lbl in pairs(line.Columns or {}) do
					if IsValid(lbl) and lbl.SetTextColor then
						lbl:SetTextColor(Color(140, 140, 140))
					end
				end
			end
		end
	end
end)

net.Receive("HS2_AppearanceResult", function()
	local ok, message = net.ReadBool(), net.ReadString()
	HS2_ShowToast(message, ok and 3 or 2, 4)
	if ok then
		HS2_ModelAppearanceModel = nil
		HS2_RequestCosmetics(HS2_ModelSelected)
	end
end)

-- PlayerButtonDown на клиенте вызывается несколько раз (предикция) -> отсюда «тройные нажатия»
HS2_BtnLast = HS2_BtnLast or {}

function HS2_BtnOnce(btn, cd)
	if not IsFirstTimePredicted() then return false end

	local now = RealTime()

	if (HS2_BtnLast[btn] or 0) > now then return false end

	HS2_BtnLast[btn] = now + (cd or 0.25)

	return true
end

--[[ SPAWN MARKERS + EDITOR ]]

HS2_EditorOn = false
HS2_EditorType = "survivor"
HS2_SpawnPoints = {}
HS2_SpawnMarkers = {}

local HS2_SPAWN_MARKERS = {
	waiting = { color = Color(200, 200, 200) },
	survivor = { color = Color(80, 180, 80) },
	killer = { color = Color(220, 60, 60) }
}

function HS2_RebuildMarkers()
	for _, e in pairs(HS2_SpawnMarkers) do
		if IsValid(e) then
			e:Remove()
		end
	end

	HS2_SpawnMarkers = {}

	if not HS2_EditorOn then return end

	for _, sp in ipairs(HS2_SpawnPoints) do
		local cfg = HS2_SPAWN_MARKERS[sp.type]

		if cfg then
			local m = ClientsideModel("models/props_junk/trafficcone001a.mdl")

			if IsValid(m) then
				local pos = Vector(sp.pos[1] or 0, sp.pos[2] or 0, sp.pos[3] or 0)
				local ang = Angle(sp.ang[1] or 0, sp.ang[2] or 0, sp.ang[3] or 0)

				m:SetPos(pos)
				m:SetAngles(ang)
				m:SetMaterial("models/debug/debugwhite")
				m:SetColor(cfg.color)
				m:Spawn()

				table.insert(HS2_SpawnMarkers, m)
			end
		end
	end
end

net.Receive("HS2_SpawnsData", function()
	HS2_SpawnPoints = net.ReadTable() or {}
	HS2_RebuildMarkers()
end)

net.Receive("HS2_EditorState", function()
	HS2_EditorOn = net.ReadBool()
	HS2_RebuildMarkers()
end)

concommand.Add("hs2_spawn_editor", function()
	net.Start("HS2_Editor")
	net.SendToServer()
end)

hook.Add("PlayerButtonDown", "HS2_EditorKeys", function(ply, btn)
	if not HS2_EditorOn then return end
	if not HS2_BtnOnce("ed" .. btn) then return end

	-- поставить/убрать — бинды (O-меню → «Бинды»), цифры 1–7 — выбор типа точки
	if HS2_KeyHit(ply, btn, "hs2_key_ed_remove") then
		net.Start("HS2_EditorRemove")
		net.WriteString(HS2_EditorType)
		net.SendToServer()
		HS2_PlayUISound("click")
	elseif HS2_KeyHit(ply, btn, "hs2_key_ed_place") then
		net.Start("HS2_EditorPlace")
		net.WriteString(HS2_EditorType)
		net.SendToServer()
		HS2_PlayUISound("equip")
	elseif btn == KEY_1 then
		HS2_EditorType = "waiting"
		HS2_PlayUISound("click")
	elseif btn == KEY_2 then
		HS2_EditorType = "survivor"
		HS2_PlayUISound("click")
	elseif btn == KEY_3 then
		HS2_EditorType = "killer"
		HS2_PlayUISound("click")
	elseif btn == KEY_4 then
		HS2_EditorType = "task_code"
		HS2_PlayUISound("click")
	elseif btn == KEY_5 then
		HS2_EditorType = "task_calib"
		HS2_PlayUISound("click")
	elseif btn == KEY_6 then
		HS2_EditorType = "task_tune"
		HS2_PlayUISound("click")
	elseif btn == KEY_7 then
		HS2_EditorType = "task_wires"
		HS2_PlayUISound("click")
	elseif btn == KEY_8 then
		HS2_EditorType = "task_order"
		HS2_PlayUISound("click")
	elseif btn == KEY_9 then
		HS2_EditorType = "task_switches"
		HS2_PlayUISound("click")
	end
end)

hook.Add("HUDPaint", "HS2_EditorHUD", function()
	if not HS2_EditorOn then return end

	local names = {
		waiting = HS2_T("editor_waiting"),
		survivor = HS2_T("editor_survivor"),
		killer = HS2_T("editor_killer"),
		task = HS2_T("editor_task"),
		task_code = HS2_T("editor_task_code"),
		task_calib = HS2_T("editor_task_calib"),
		task_tune = HS2_T("editor_task_tune"),
		task_wires = HS2_T("editor_task_wires"),
		task_order = HS2_T("editor_task_order"),
		task_switches = HS2_T("editor_task_switches")
	}

	draw.SimpleText(HS2_T("editor_hint"), HS2_UI.fontSmall, ScrW() / 2, 120, Color(255, 255, 120, 230), TEXT_ALIGN_CENTER)
	draw.SimpleText(HS2_T("editor_current", names[HS2_EditorType] or ""), HS2_UI.fontSmall, ScrW() / 2, 145, Color(120, 255, 120, 230), TEXT_ALIGN_CENTER)
end)

--[[ ПИЛЛ / Q-МЕНЮ (3-е лицо и эмоции — hs2_emotes.lua) ]]

function HS2_InPill()
	return type(pk_pills) == "table"
		and isfunction(pk_pills.getMappedEnt)
		and IsValid(pk_pills.getMappedEnt(LocalPlayer()))
end

-- Горячие клавиши O (меню) и P (админ) — только для админов
hook.Add("PlayerButtonDown", "HS2_Hotkeys", function(ply, btn)
	if gui.IsConsoleVisible() then return end

	local focus = vgui.GetKeyboardFocus()
	if IsValid(focus) then return end

	local isMenu = HS2_KeyHit(ply, btn, "hs2_key_menu")
	local isAdmin = not isMenu and HS2_KeyHit(ply, btn, "hs2_key_admin")
	if not isMenu and not isAdmin then return end
	if not HS2_BtnOnce(btn) then return end

	if isMenu then
		-- O-меню доступно ВСЕМ игрокам (профиль/магазин/настройки/бинды)
		HS2_ToggleMenu()
	else
		-- P-меню админское: защита внутри HS2_OpenAdminMenu (IsAdmin)
		HS2_ToggleAdmin()
	end
end)

-- F2 (gm_showteam) ничего не открывает: персонажи/магазин/эмоции — иконки O-меню
function GM:ShowTeam() end

-- Блокировка +noclip, +menu, gm_showhelp для НЕ-админов
hook.Add("PlayerBindPress", "HS2_BlockBindsClient", function(ply, bind, pressed)
	if not IsValid(ply) then return end

	-- Q-меню по Q не открывается НИКОМУ (только F1 у админов); F2 — никому
	if bind == "+menu" or bind == "gm_showhelp" or bind == "gm_showteam" then return true end

	if ply:IsAdmin() then return end

	if bind == "+noclip"
		or bind == "+menu"
		or bind == "gm_showhelp"
		or bind == "gm_showspare1"
		or bind == "gm_showspare2" then
		return true
	end
end)


-- F1 открывает Q-меню ТОЛЬКО для админов, с жёстким кулдауном
HS2_QOpen = false
HS2_F1Lock = false

hook.Add("PlayerButtonDown", "HS2_QMenuF1", function(ply, btn)
	if not HS2_KeyHit(ply, btn, "hs2_key_qmenu") then return end
	if not ply:IsAdmin() then return end
	if not HS2_BtnOnce("f1", 0.4) then return end

	if HS2_QOpen and not (IsValid(g_SpawnMenu) and g_SpawnMenu:IsVisible()) then
		HS2_QOpen = false
	end

	HS2_QOpen = not HS2_QOpen
	RunConsoleCommand(HS2_QOpen and "+menu" or "-menu")
end)

--[[ DOOR BUST EFFECT (client) ]]

local BUST_FX = {}

function BUST_FX:Init(data)
	local Pos = data:GetOrigin()
	local Norm = data:GetNormal()
	local Mag = data:GetMagnitude()
	local emitter = ParticleEmitter(Pos)
	local SurfaceColor = render.GetSurfaceColor(Pos - Norm * 16, Pos - Norm * 16 - Vector(0, 0, 32)) * 255

	SurfaceColor.r = math.Clamp(SurfaceColor.r + 100, 0, 255)
	SurfaceColor.g = math.Clamp(SurfaceColor.g + 100, 0, 255)
	SurfaceColor.b = math.Clamp(SurfaceColor.b + 100, 0, 255)

	for i = 1, 10 do
		local particle = emitter:Add("particle/particle_smokegrenade", Pos - Norm * 8 + (Vector(math.Rand(-Norm.y, Norm.y), math.Rand(-Norm.x, Norm.x), Norm.z) * 20))

		if particle then
			particle:SetVelocity(-Norm * Mag + VectorRand() * 10)
			particle:SetAirResistance(150)
			particle:SetGravity(Vector(0, 0, 0))
			particle:SetDieTime(math.Rand(1, 2))
			particle:SetStartAlpha(math.Rand(100, 150))
			particle:SetEndAlpha(0)
			particle:SetStartSize(math.Rand(10, 15))
			particle:SetEndSize(math.Rand(20, 30))
			particle:SetRoll(math.Rand(180, 480))
			particle:SetRollDelta(math.Rand(-1, 1))
			particle:SetColor(SurfaceColor.r, SurfaceColor.g, SurfaceColor.b)
			particle:SetLighting(true)
			particle:SetCollide(true)
			particle:SetBounce(0.45)
		end
	end

	emitter:Finish()
end

function BUST_FX:Think()
	return false
end

function BUST_FX:Render()
end

effects.Register(BUST_FX, "busteffect")

net.Receive("HS2_BustEffect", function()
	local hitPos = net.ReadVector()
	local normal = net.ReadNormal()
	local magnit = net.ReadFloat()

	local dist = LocalPlayer():GetPos():Distance(hitPos)
	local radius = GetConVarNumber("hs2_door_sound_radius") or 900

	if radius <= 0 then
		radius = 900
	end

	local fade = math.Clamp(1 - dist / radius, 0, 1)

	if fade > 0.01 then
		local vol = HS2_Vol("fx") * fade
		-- 3D-позиционный звук в точке удара: слышно направление и дистанцию
		sound.Play("Wood_Furniture.Break", hitPos, 1400, 100, vol)
		sound.Play("Plastic_Box.Break", hitPos, 1400, 100, vol * 0.8)
	end

	if not HS2_InPill() then
		LocalPlayer():AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST, true)
	end

	local ef = EffectData()
	ef:SetStart(hitPos)
	ef:SetOrigin(hitPos)
	ef:SetNormal(normal)
	ef:SetMagnitude(magnit)

	util.Effect("busteffect", ef)

	if GetConVarNumber("hs2_bust_viewpunch") == 1 then
		local isLeft = math.random(0, 1) == 1

		LocalPlayer():ViewPunch(Angle(10, isLeft and 10 or -10, isLeft and -10 or 10))
	end
end)

--[[ SCOREBOARD (TAB) ]]

function GM:ScoreboardShow()
	HS2_ScoreOpen = true
	HS2_ScoreClicker = false

	net.Start("HS2_MenuRequest")
	net.SendToServer()

	timer.Create("HS2_ScoreRefresh", 2, 0, function()
		if HS2_ScoreOpen then
			net.Start("HS2_MenuRequest")
			net.SendToServer()
		else
			timer.Remove("HS2_ScoreRefresh")
		end
	end)

	return true
end

function GM:ScoreboardHide()
	HS2_ScoreOpen = false
	HS2_ScoreClicker = false

	gui.EnableScreenClicker(false)

	if IsValid(HS2_ProfileFrame) then
		HS2_ProfileFrame:Remove()
		HS2_ProfileFrame = nil
	end

	return true
end

local function HS2_FormatTimeHM(seconds)
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)

	return h .. "h " .. m .. "m"
end

local function HS2_ShortName(name)
	name = tostring(name or "")
	local len = utf8.len(name) or #name
	if len > 20 then
		return HS2_UTF8Truncate(name, 20, "...")
	end

	return name
end

HS2_TASK_NAMES_G = nil
local HS2_TASK_NAMES = {
	code = "task_name_code",
	calib = "task_name_calib",
	tune = "task_name_tune",
	wires = "task_name_wires",
	order = "task_name_order",
	switches = "task_name_switches"
}

function HS2_DrawTasksPanel(ease)
	HS2_TASK_NAMES_G = HS2_TASK_NAMES
	local tasks = HS2_TaskPoints or {}
	local rowH = #tasks > 8 and 16 or (#tasks > 5 and 19 or 24)
	local headH = #tasks > 8 and 24 or 28
	local panelW = 250
	local maxRows = math.max(4, math.min(10, math.floor((ScrH() - 150 - headH) / rowH)))
	local visibleCount = math.min(#tasks, maxRows)
	local panelH = headH + visibleCount * rowH + (#tasks > visibleCount and rowH or 0) + 8
	local x = ScrW() - 16 - panelW * ease
	local y = 100

	HS2_PastelPlate(x, y, panelW, headH - 4, HS2_PASTEL.butter, 240 * ease, 71)
	for i = 1, visibleCount do
		HS2_PastelPlate(x + 8, y + headH + (i - 1) * rowH + 1, panelW - 16, rowH - 2, tasks[i].done and HS2_PASTEL.mint or HS2_PASTEL.paper, 235 * ease, 72 + i)
	end
	if #tasks > visibleCount then
		HS2_PastelPlate(x + 8, y + headH + visibleCount * rowH + 1, panelW - 16, rowH - 2, HS2_PASTEL.sky, 235 * ease, 99)
	end

	local done = 0

	for _, t in ipairs(tasks) do
		if t.done then
			done = done + 1
		end
	end

	draw.SimpleText(HS2_T("hud_tasks", done, #tasks), "HS2_ScoreSmall", x + 12, y + headH / 2, Color(22, 18, 30, 255 * ease), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local ry = y + headH

	for i, t in ipairs(tasks) do
		if i > visibleCount then break end
		local key = HS2_TASK_NAMES[t.type or "code"] or "task_name_code"
		local easy, hard = t.difficulty == "easy", t.difficulty == "hard"
		local mark = easy and "●" or (hard and "▲" or "◆")
		local diffCol = easy and Color(50, 145, 85, 255 * ease) or (hard and Color(190, 65, 70, 255 * ease) or Color(180, 130, 40, 255 * ease))

		draw.SimpleText(mark, "HS2_ScoreSmall", x + 12, ry + rowH / 2, diffCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(HS2_T(key), "HS2_ScoreSmall", x + 30, ry + rowH / 2, Color(22, 18, 30, 255 * ease), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		if t.done then
			draw.SimpleText(HS2_T("task_status_done"), "HS2_ScoreSmall", x + panelW - 20, ry + rowH / 2, Color(30, 110, 60, 255 * ease), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText(HS2_T("task_status_wait"), "HS2_ScoreSmall", x + panelW - 20, ry + rowH / 2, Color(140, 70, 40, 255 * ease), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end

		ry = ry + rowH
	end
	if #tasks > visibleCount then
		draw.SimpleText("+" .. (#tasks - visibleCount), "HS2_ScoreSmall", x + 20, ry + rowH / 2, Color(22, 18, 30, 255 * ease), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	return y + panelH
end

-- r16: состав команд на TAB во время раунда. Погибший остаётся в СВОЕЙ команде,
-- зачёркнут и приглушён (команда запоминается при входе в раунд, т.к. мёртвых
-- позже могут перевести в наблюдатели). Обновляется каждый кадр.
local HS2_Roster = { list = {}, seen = {} }

local function HS2_RosterUpdate()
	local L, S = HS2_Roster.list, HS2_Roster.seen
	for _, p in ipairs(player.GetAll()) do
		local t = p:Team()
		if not S[p] and p:Alive() and (t == TEAM_HS_KILLER or t == TEAM_HS_SURVIVOR) and not HS2_IsSpectatorCl(p) then
			S[p] = { team = t, nick = p:Nick() }
			L[#L + 1] = p
		end
	end
	for i = #L, 1, -1 do
		local p = L[i]
		if not IsValid(p) then
			S[p] = nil
			table.remove(L, i)
		else
			local r = S[p]
			r.dead = not (p:Alive() and p:Team() == r.team)
			if not r.dead then r.nick = p:Nick() end
		end
	end
end

hook.Add("Think", "HS2_RosterReset", function()
	if GetGlobalInt("HS2_State", 0) ~= 1 then
		if #HS2_Roster.list > 0 then HS2_Roster.list, HS2_Roster.seen = {}, {} end
	else
		HS2_RosterUpdate()
	end
end)

function HS2_DrawRoundRoster(ease, y)
	local S = HS2_Roster.seen
	local rowCount = #HS2_Roster.list
	local panelW = 240
	local rowH = rowCount > 12 and 16 or (rowCount > 8 and 18 or 21)
	local x = ScrW() - 16 - panelW * ease
	local groups = {
		{ team = TEAM_HS_SURVIVOR, title = HS2_TR("Выжившие", "Survivors"), col = HS2_PASTEL.mint },
		{ team = TEAM_HS_KILLER, title = HS2_TR("Киллеры", "Killers"), col = HS2_PASTEL.pink },
	}
	local maxY = ScrH() - 20
	for gi, g in ipairs(groups) do
		local rows = {}
		for _, p in ipairs(HS2_Roster.list) do
			if S[p] and S[p].team == g.team then rows[#rows + 1] = S[p] end
		end
		if #rows > 0 and y + 30 < maxY then
			local alive = 0
			for _, r in ipairs(rows) do if not r.dead then alive = alive + 1 end end
			HS2_PastelPlate(x, y, panelW, 23, g.col, 240 * ease, 90 + gi)
			draw.SimpleText(g.title .. "  " .. alive .. "/" .. #rows, "HS2_ScoreSmall", x + 10, y + 11, Color(22, 18, 30, 255 * ease), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			y = y + 26
			for i, r in ipairs(rows) do
				if y + rowH > maxY then break end
				local a = (r.dead and 0.5 or 1) * ease
				HS2_PastelPlate(x + 8, y, panelW - 16, rowH - 3, r.dead and Color(196, 186, 176) or HS2_PASTEL.paper, 235 * a, 100 + gi * 40 + i)
				local nick = HS2_ShortName(r.nick or "?")
				local tc = r.dead and Color(70, 60, 60, 255 * a) or Color(22, 18, 30, 255 * ease)
				draw.SimpleText(nick, "HS2_ScoreSmall", x + 20, y + (rowH - 3) / 2, tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				if r.dead then
					surface.SetFont("HS2_ScoreSmall")
					local nw = surface.GetTextSize(nick)
					surface.SetDrawColor(120, 24, 28, 255 * a)
					surface.DrawRect(x + 17, y + (rowH - 3) / 2, nw + 6, 2)
				end
				y = y + rowH
			end
			y = y + 5
		end
	end
end

hook.Add("HUDPaint", "HS2_Scoreboard", function()
	local target = HS2_ScoreOpen and 1 or 0

	HS2_ScoreAnim = Lerp(math.min(1, FrameTime() * 8), HS2_ScoreAnim or 0, target)

	if HS2_ScoreAnim <= 0.01 then
		HS2_ScoreRows = {}
		return
	end

	local ease = HS2_ScoreAnim
	local data = HS2_PlayersData or {}

	if GetGlobalInt("HS2_State", 0) == 1 then
		-- r19: справа только «Задания» (списки «Выжившие»/«Киллеры» убраны — состав виден в левом списке)
		HS2_DrawTasksPanel(ease)
		return
	end

	-- арт-плашки рисуются в РОДНОМ соотношении сторон 395x91 (равномерный масштаб),
	-- по UV вырезается только видимая полоса — без растяжения
	local panelW = 380
	local sc = panelW / 395
	local mInfo = HS2_ArtMat("tab_plate_info")
	local mRow = HS2_ArtMat("tab_plate_player")
	local headH = mInfo and math.floor(56 * sc) or 30
	local rowH = mRow and math.floor(28 * sc) + 4 or 26
	local panelH = headH + #data * rowH + 12
	local scrW = ScrW()
	local x = scrW - panelW * ease
	local y = 100 -- ниже плашки денег

	-- колонки совпадают с цветными секциями шапки (имя / деньги / malice / время)
	local cx = { name = 22 * sc, money = 215 * sc, malice = 292 * sc, time = 362 * sc }

	if mInfo then
		surface.SetMaterial(mInfo)
		surface.SetDrawColor(255, 255, 255, 255 * ease)
		surface.DrawTexturedRectUV(x, y, panelW, 56 * sc, 0, 0, 1, 56 / 91)
	else
		HS2_HandPlate(x, y, panelW, headH - 4, HS2_HAND.paper, 235 * ease, 3)
	end

	if not mRow then
		HS2_HandPlate(x, y + headH, panelW, panelH - headH, HS2_HAND.ink, 215 * ease, 5)
	end

	local function T(str, px, py, col, al)
		draw.SimpleTextOutlined(str, "HS2_ScoreSmall", px, py, col, al or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200 * ease))
	end

	local hy = y + 26 * sc
	T(HS2_T("col_name"), x + cx.name, hy, Color(255, 255, 255, 235 * ease))
	T(HS2_T("col_money"), x + cx.money, hy, Color(255, 255, 255, 235 * ease), TEXT_ALIGN_CENTER)
	T(HS2_T("col_malice"), x + cx.malice, hy, Color(255, 255, 255, 235 * ease), TEXT_ALIGN_CENTER)
	T(HS2_T("col_playtime"), x + cx.time, hy, Color(255, 255, 255, 235 * ease), TEXT_ALIGN_CENTER)

	local mx, my = gui.MousePos()
	local clickable = HS2_ScoreClicker == true and GetGlobalInt("HS2_State", 0) == 0

	HS2_ScoreRows = {}

	local ry = y + headH

	for _, row in ipairs(data) do
		local hover = clickable and mx >= x and mx <= x + panelW and my >= ry and my <= ry + rowH

		table.insert(HS2_ScoreRows, { x = x, y = ry, w = panelW, h = rowH, sid = row.sid })

		if mRow then
			local c = hover and 255 or 225
			surface.SetMaterial(mRow)
			surface.SetDrawColor(c, c, c, 255 * ease)
			surface.DrawTexturedRectUV(x, ry, panelW, 28 * sc, 0, 44 / 91, 1, 72 / 91)
		else
			HS2_HandPlate(x + 6, ry + 2, panelW - 12, rowH - 4, hover and Color(70, 70, 82) or Color(38, 38, 46), 230 * ease, 20 + (#HS2_ScoreRows))
		end

		local off = hover and 4 or 0
		local pl = player.GetBySteamID64(row.sid)
		local rowColor = Color(235, 235, 235)

		if IsValid(pl) then
			if not pl:Alive() then
				rowColor = Color(170, 170, 170)
			elseif pl:Team() == TEAM_HS_KILLER then
				rowColor = Color(255, 90, 80)
			elseif pl:Team() == TEAM_HS_SURVIVOR then
				rowColor = Color(120, 230, 120)
			end
		end

		local ty = ry + 14 * sc
		local rowName = HS2_ShortName(row.name)
		if row.bot then rowName = HS2_TR("БОТ", "BOT", "BOT", "BOT") .. " · " .. rowName end
		T(rowName, x + cx.name + off, ty, Color(rowColor.r, rowColor.g, rowColor.b, 240 * ease))
		T(tostring(row.money), x + cx.money, ty, Color(255, 215, 0, 240 * ease), TEXT_ALIGN_CENTER)
		T(tostring(row.malice), x + cx.malice, ty, Color(255, 120, 120, 240 * ease), TEXT_ALIGN_CENTER)
		T(HS2_FormatTimeHM(row.playtime), x + cx.time, ty, Color(235, 235, 235, 240 * ease), TEXT_ALIGN_CENTER)

		ry = ry + rowH
	end

	if GetGlobalInt("HS2_State", 0) == 0 and not clickable then
		draw.SimpleText(HS2_T("score_mouse_hint"), "HS2_ScoreSmall", x + 12, y + panelH + 8, Color(160, 160, 160, 200 * ease), TEXT_ALIGN_LEFT)
	end
end)

--[[ PROFILE CARD ]]

local HS2_LastMouseL = false

local function HS2_ScoreMousePressed()
	if not HS2_ScoreOpen then return end
	if GetGlobalInt("HS2_State", 0) ~= 0 then return end

	if not HS2_ScoreClicker then
		HS2_ScoreClicker = true

		gui.EnableScreenClicker(true)

		return
	end

	local mx, my = gui.MousePos()

	if IsValid(HS2_ProfileFrame) then
		local fx, fy = HS2_ProfileFrame:GetPos()
		local fw, fh = HS2_ProfileFrame:GetSize()

		if mx >= fx and mx <= fx + fw and my >= fy and my <= fy + fh then
			return
		end
	end

	for _, r in ipairs(HS2_ScoreRows or {}) do
		if mx >= r.x and mx <= r.x + r.w and my >= r.y and my <= r.y + r.h then
			HS2_OpenProfile(r.sid)

			HS2_PlayUISound("click")

			return
		end
	end
end

hook.Add("Think", "HS2_ScoreMouseThink", function()
	if HS2_ScoreClicker and GetGlobalInt("HS2_State", 0) ~= 0 then
		HS2_ScoreClicker = false

		gui.EnableScreenClicker(false)

		if IsValid(HS2_ProfileFrame) then
			HS2_ProfileFrame:Remove()
			HS2_ProfileFrame = nil
		end
	end

	local down = input.IsMouseDown(MOUSE_LEFT)

	if down and not HS2_LastMouseL then
		HS2_ScoreMousePressed()
	end

	HS2_LastMouseL = down
end)

HS2_MatCache = {}

function HS2_GetMat(path)
	if not path or path == "" then return nil end

	if HS2_MatCache[path] ~= nil then
		return HS2_MatCache[path] ~= false and HS2_MatCache[path] or nil
	end

	local m = Material(path)

	if not m or m:IsError() then
		HS2_MatCache[path] = false
		return nil
	end

	HS2_MatCache[path] = m

	return m
end

function HS2_RoundIcon(parent, x, y, size, matPath, ringCol, fallbackText, fallbackCol)
	local icon = vgui.Create("DPanel", parent)
	icon:SetPos(x, y)
	icon:SetSize(size, size)
	icon:SetPaintBackground(false)
	icon.mat = HS2_GetMat(matPath)

	icon.Paint = function(self, w, h)
		local r = w / 2

		draw.NoTexture()
		surface.SetDrawColor(ringCol.r, ringCol.g, ringCol.b, 255)
		surface.DrawCircle(r, r, r)

		render.ClearStencil()
		render.SetStencilEnable(true)
		render.SetStencilWriteMask(1)
		render.SetStencilTestMask(1)
		render.SetStencilFailOperation(STENCILOPERATION_REPLACE)
		render.SetStencilZFailOperation(STENCILOPERATION_REPLACE)
		render.SetStencilPassOperation(STENCILOPERATION_REPLACE)
		render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_ALWAYS)
		render.SetStencilReferenceValue(1)

		draw.NoTexture()
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawCircle(r, r, r - 3)

		render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_EQUAL)

		surface.SetDrawColor(20, 20, 24, 255)
		surface.DrawRect(0, 0, w, h)

		if self.mat then
			surface.SetMaterial(self.mat)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRect(0, 0, w, h)
		else
			draw.SimpleText(fallbackText, HS2_UI.fontLarge, r, r, fallbackCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		render.SetStencilEnable(false)
	end
end

function HS2_OpenProfile(sid)
	local row = nil

	for _, r in ipairs(HS2_PlayersData or {}) do
		if r.sid == sid then
			row = r
			break
		end
	end

	if not row then return end

	if IsValid(HS2_ProfileFrame) then
		HS2_ProfileFrame:Remove()
		HS2_ProfileFrame = nil
	end

	-- tab_menu.png 1000x800 -> 560x448 (аспект 1.25, без искажения); координаты ниже в пикселях арта
	local W, H = 560, 448
	local k = W / 1000
	local function S(v) return math.floor(v * k + 0.5) end

	local survChar = HS2_CHARACTERS[row.equipped_surv] or HS2_CHARACTERS[HS2.CHAR_SURVIVOR]
	local killChar = HS2_CHARACTERS[row.equipped_kill] or HS2_CHARACTERS[HS2.CHAR_KILLER]
	local skinID = row.skins and row.skins[row.equipped_surv]
	local skin = HS2_SKINS[skinID or ""]
	local survModel = (row.cosmetic and row.cosmetic ~= "" and row.cosmetic) or (skin and skin.model) or (survChar and survChar.model) or "models/player/phoenix.mdl"
	local survIcon = (skin and skin.icon ~= "" and skin.icon) or (survChar and survChar.icon) or nil
	local killIcon = killChar and killChar.icon or nil

	local function IconMat(p)
		if not p or p == "" then return nil end
		if type(p) ~= "string" then return p end
		local m = Material(p, "smooth")
		if m and not m:IsError() then return m end
		return nil
	end

	local mSurv, mKill = IconMat(survIcon), IconMat(killIcon)
	local mBG = HS2_ArtMat("tab_menu")

	local frame = vgui.Create("DFrame")
	frame:SetSize(W, H)
	frame:Center()
	frame:SetTitle("")
	frame:ShowCloseButton(false)
	frame:SetDraggable(false)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	HS2_UIFrameSounds(frame)
	frame.hs2Open = RealTime()
	HS2_ProfileFrame = frame

	local white, ink = Color(240, 244, 250), Color(5, 1, 7, 220)

	-- текст, ужатый по ширине (многоточие), с чёрной обводкой как в арт-HUD
	local function Fit(txt, font, maxW)
		txt = tostring(txt or "")
		surface.SetFont(font)
		if surface.GetTextSize(txt) <= maxW then return txt end
		local len = utf8.len(txt) or #txt
		while len > 1 and surface.GetTextSize(txt .. "...") > maxW do
			txt = utf8.sub(txt, 1, len - 1)
			len = len - 1
		end
		return txt .. "..."
	end

	local function T(txt, font, x, y, col, ax, maxW)
		if maxW then txt = Fit(txt, font, maxW) end
		draw.SimpleTextOutlined(txt, font, x, y, col, ax or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, ink)
	end

	local function Orb(cx, cy, mat, name)
		if mat then
			surface.SetMaterial(mat)
			surface.SetDrawColor(255, 255, 255, 255)
			local s = S(64)
			surface.DrawTexturedRect(S(cx) - s / 2, S(cy) - s / 2 - S(8), s, s)
		end
		T(name or "-", "HS2_ScoreSmall", S(cx), S(cy + 46), white, TEXT_ALIGN_CENTER, S(150))
	end

	frame.Paint = function(self, w, h)
		local a = math.Clamp((RealTime() - self.hs2Open) / 0.15, 0, 1)
		if mBG then
			surface.SetMaterial(mBG)
			surface.SetDrawColor(255, 255, 255, 255 * a)
			surface.DrawTexturedRect(0, 0, w, h)
		else
			HS2_ArtPlate(8, 8, w - 16, h - 16, 250 * a, 611, HS2_ART.navy2)
		end

		-- верхняя правая зона (до шаров): имя и сведения
		local lx, lw = S(425), S(330)
		T(row.name, HS2_UI.fontLarge, lx, S(122), white, TEXT_ALIGN_LEFT, lw)
		T("ID: " .. tostring(row.sid), "HS2_ScoreSmall", lx, S(168), Color(170, 200, 230), TEXT_ALIGN_LEFT, lw)
		T(HS2_T("prof_time", HS2_FormatTime(row.playtime)), "HS2_ScoreSmall", lx, S(208), white, TEXT_ALIGN_LEFT, lw)
		T(HS2_T("prof_kd", row.kills or 0, row.deaths or 0), "HS2_ScoreSmall", lx, S(248), white, TEXT_ALIGN_LEFT, lw)
		T(HS2_T("prof_money", row.money or 0), "HS2_ScoreSmall", lx, S(288), HS2_ART.gold, TEXT_ALIGN_LEFT, lw)
		T(skin and HS2_T("prof_survivor", skin.name) or HS2_T("prof_no_skin"), "HS2_ScoreSmall", lx, S(328), Color(190, 220, 200), TEXT_ALIGN_LEFT, lw)

		-- шары арта: зелёный = выживший, красный = киллер
		Orb(833, 205, mSurv, survChar and survChar.name or "-")
		Orb(833, 345, mKill, killChar and killChar.name or "-")

		-- три плашки статистики (выход / пасть / звёзды)
		local stats = {
			{ x = 507, v = row.wins_survivor, key = "prof_wins_surv" },
			{ x = 673, v = row.wins_killer, key = "prof_wins_kill" },
			{ x = 840, v = row.lms_survived, key = "prof_lms" },
		}
		for _, st in ipairs(stats) do
			T(tostring(st.v or 0), HS2_UI.fontLarge, S(st.x), S(560), white, TEXT_ALIGN_CENTER)
			T(HS2_T(st.key), "HS2_ScoreSmall", S(st.x), S(660), white, TEXT_ALIGN_CENTER, S(160))
		end
	end

	-- модель в левой рамке арта
	local preview = vgui.Create("DModelPanel", frame)
	preview:SetPos(S(122), S(96))
	preview:SetSize(S(400) - S(122) - S(8), S(712) - S(96))
	HS2_PreviewSetup(preview, survModel, { spin = 12, yaw = 25 })

	-- крестик: арт пользователя, поверх рамки справа сверху
	local close = vgui.Create("DButton", frame)
	close:SetText("")
	close:SetSize(54, 42)
	close:SetPos(W - 54 - 6, 4)
	close:SetZPos(32767)
	close.Paint = function(b, w, h) HS2_DrawCloseBtn(b, w, h) end
	close.DoClick = function()
		HS2_PlayUISound("click")
		frame:Remove()
		HS2_ProfileFrame = nil
	end
end

--[[ NIGHT VISION (F) ]]

-- ===== ПНВ: все настройки в одном месте =====
-- Мягкий холодный пастельный оттенок (голубо-бирюзовый), без кислотного зелёного.
HS2_NV_CFG = {
	tint      = Color(176, 214, 222), -- цвет подсветки/оттенка
	sat       = 0.55,  -- насыщенность картинки при полном ПНВ (1 = как есть)
	bright    = 0.07,  -- подъём яркости
	contrast  = 0.94,  -- <1 = мягче, вытягивает тени без пересвета
	addR      = 0.000, addG = 0.012, addB = 0.028, -- лёгкий холодный сдвиг
	mulR      = 0.00,  mulG = 0.03,  mulB = 0.06,  -- подкраска светлых зон
	lightBr   = 1.1,   -- яркость подсветки вокруг (радиус — серверный конвар hs2_nv_range)
	fwdBr     = 0.8,   -- яркость второго света впереди по взгляду
}
-- клиентские настройки (P-меню -> Настройки)
HS2_NV_CVARS = {
	hs2_nv_killer   = "0.85", -- сила ПНВ у киллера (0..1)
	hs2_nv_spec     = "0.65", -- сила ПНВ у зрителя (0..1)
	hs2_nv_vignette = "0.35", -- виньетка (0..1)
	hs2_nv_grain    = "0.15", -- зерно (0..1, 0 = выкл)
	hs2_nv_fade     = "0.3",  -- время плавного вкл/выкл, сек
}
for k, v in pairs(HS2_NV_CVARS) do CreateClientConVar(k, v, true, false) end

HS2_NVAmt = 0 -- текущая доля эффекта 0..1 (плавный фейд)

function HS2_NVStrength()
	local ply = LocalPlayer()
	local cv = (IsValid(ply) and ply:Team() == TEAM_HS_KILLER) and "hs2_nv_killer" or "hs2_nv_spec"
	return math.Clamp(GetConVarNumber(cv), 0, 1)
end

function HS2_NVAllowed()
	local ply = LocalPlayer()

	if not IsValid(ply) then return false end
	if GetGlobalInt("HS2_State", 0) ~= 1 then return false end
	if ply:Team() == TEAM_HS_KILLER then return true end
	if not ply:Alive() and ply:GetObserverMode() ~= OBS_MODE_NONE then return true end

	return false
end

local function HS2_NVOrigin()
	local ply = LocalPlayer()

	if not IsValid(ply) then return Vector(0, 0, 0) end

	if not ply:Alive() then
		local ot = ply:GetObserverTarget()

		if IsValid(ot) then
			if ot:IsPlayer() then
				local pill = HS2.GetPillEnt(ot)

				if IsValid(pill) then
					return pill:GetPos()
				end
			end

			return ot:GetPos()
		end

		return ply:GetPos()
	end

	if HS2_InPill() then
		local pill = pk_pills.getMappedEnt(ply)

		if IsValid(pill) then
			return pill:GetPos()
		end
	end

	return ply:GetPos()
end

hook.Add("PlayerButtonDown", "HS2_NVToggle", function(ply, btn)
	if not HS2_KeyHit(ply, btn, "hs2_key_flash") then return end
	-- «Слепота» из тыквы: ПНВ временно не включается
	if HS2_NVBlockUntil and RealTime() < HS2_NVBlockUntil then return end
	if not HS2_NVAllowed() then return end
	if not HS2_BtnOnce("nv", 0.3) then return end

	HS2_NVOn = not HS2_NVOn

	HS2_PlayFX(HS2_NVOn and "buttons/combine_button7.wav" or "buttons/combine_button8.wav")
end)

hook.Add("Think", "HS2_NVLight", function()
	if HS2_NVBlockUntil and RealTime() < HS2_NVBlockUntil and HS2_NVOn then HS2_NVOn = false end
	if HS2_NVOn and not HS2_NVAllowed() then HS2_NVOn = false end

	local fade = math.max(GetConVarNumber("hs2_nv_fade"), 0.01)
	HS2_NVAmt = math.Approach(HS2_NVAmt, HS2_NVOn and 1 or 0, FrameTime() / fade)
	if HS2_NVAmt <= 0 then return end

	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	local origin = HS2_NVOrigin()
	if not origin or not isvector(origin) then return end

	local c, k = HS2_NV_CFG, HS2_NVAmt * HS2_NVStrength()
	if k <= 0 then return end
	local range = math.Clamp(HS2_CVN("hs2_nv_range", 1400), 100, 6000)
	local dlight = DynamicLight(ply:EntIndex())

	if dlight then
		dlight.Pos = origin + Vector(0, 0, 40)
		dlight.r = c.tint.r
		dlight.g = c.tint.g
		dlight.b = c.tint.b
		dlight.Brightness = c.lightBr * k
		dlight.Size = range
		dlight.Decay = 0
		dlight.DieTime = CurTime() + 0.15
	end

	-- второй свет впереди по взгляду: дальние коридоры тоже видны
	local eye = EyePos()
	local tr = util.TraceLine({ start = eye, endpos = eye + EyeAngles():Forward() * range, mask = MASK_SOLID_BRUSHONLY })
	local fwd = DynamicLight(ply:EntIndex() + 4096)

	if fwd and tr.Fraction > 0.3 then
		fwd.Pos = tr.HitPos + tr.HitNormal * 32
		fwd.r = c.tint.r
		fwd.g = c.tint.g
		fwd.b = c.tint.b
		fwd.Brightness = c.fwdBr * k
		fwd.Size = range * 0.6
		fwd.Decay = 0
		fwd.DieTime = CurTime() + 0.15
	end
end)

HS2_NVTab = {}

HS2_RebuildTaskModelsFn = HS2_RebuildTaskModels
-- r19 (i): смена размера в P-меню сразу пересобирает модели заданий
cvars.AddChangeCallback("hs2_task_model_size", function() timer.Simple(0, HS2_RebuildTaskModels) end, "HS2_TaskModelSize")

-- r16: мягкое свечение над незавершёнными заданиями (один спрайт на задание, только вблизи)
local glowMat = Material("sprites/light_glow02_add")
hook.Add("PostDrawTranslucentRenderables", "HS2_TaskGlow", function(depth, sky)
	if sky or depth or #HS2_TaskModels == 0 then return end
	local eye = EyePos()
	local pulse = 0.75 + math.sin(RealTime() * 2.4) * 0.25
	render.SetMaterial(glowMat)
	for _, m in ipairs(HS2_TaskModels) do
		local t = IsValid(m) and m.hs2Task
		if t and not t.done then
			local c = m:WorldSpaceCenter()
			local d = eye:DistToSqr(c)
			if d < 2250000 then
				local col = HS2_TASK_TYPE_COLORS[t.type or ""] or Color(255, 220, 140)
				local a = 140 * pulse * (1 - math.sqrt(d) / 1500)
				render.DrawSprite(c, 90 * pulse + 40, 90 * pulse + 40, Color(col.r, col.g, col.b, a))
			end
		end
	end
end)

-- смена состояния раунда / редактора: задания появляются только в раунде и пропадают в лобби
do
	local last
	timer.Create("HS2_TaskVisWatch", 0.5, 0, function()
		local v = HS2_TasksVisible()
		if v ~= last then
			last = v
			HS2_RebuildTaskModels()
		end
	end)
end

net.Receive("HS2_TasksData", function()
	local old = HS2_TaskPoints or {}
	local new = net.ReadTable() or {}

	for i, t in ipairs(new) do
		if t.done and old[i] and not old[i].done then
			HS2_PlayFX("buttons/button9.wav")
		end
	end

	HS2_TaskPoints = new

	HS2_RebuildTaskModels()
	HS2_RebuildMarkers()
end)

--[[ SPAWN EDITOR PREVIEW ]]

HS2_EditorPreview = nil

local HS2_EDITOR_COLORS = {
	waiting = Color(200, 200, 200),
	survivor = Color(80, 180, 80),
	killer = Color(220, 60, 60),
	task = Color(220, 190, 40),
	task_code = Color(220, 190, 40),
	task_calib = Color(170, 80, 220),
	task_tune = Color(80, 140, 255),
	task_wires = Color(255, 140, 40),
	task_order = Color(90, 200, 150),
	task_switches = Color(230, 90, 120)
}

function HS2_EditorAimPos()
	local ply = LocalPlayer()

	if not IsValid(ply) then return Vector(0, 0, 0) end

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

hook.Add("Think", "HS2_EditorPreviewThink", function()
	if not HS2_EditorOn then
		if IsValid(HS2_EditorPreview) then
			HS2_EditorPreview:Remove()
			HS2_EditorPreview = nil
		end

		return
	end

	if not IsValid(HS2_EditorPreview) then
		HS2_EditorPreview = ClientsideModel("models/props_junk/trafficcone001a.mdl")

		if IsValid(HS2_EditorPreview) then
			HS2_EditorPreview:SetMaterial("models/debug/debugwhite")
			HS2_EditorPreview:Spawn()
		end
	end

	if IsValid(HS2_EditorPreview) then
		local ply = LocalPlayer()

		if IsValid(ply) then
			HS2_EditorPreview:SetPos(HS2_EditorAimPos())
			HS2_EditorPreview:SetAngles(Angle(0, ply:GetAngles().yaw, 0))
		end

		HS2_EditorPreview:SetColor(HS2_EDITOR_COLORS[HS2_EditorType] or Color(255, 255, 255))
	end
end)

--[[ CONTENT PLAYGROUND ]]

HS2_CONTENT = {
	hud = "hs2/hud/",
	icons = "hs2/icons/",
	ui = "hs2/ui/",
	fx = "hs2/fx/",
	chase = "music/chase/",
	ambient = "music/ambient/"
}

HS2_SoundMap = {
	ui_click = "hs2/ui/click.wav",
	ui_buy = "hs2/ui/buy.wav",
	ui_error = "hs2/ui/error.wav",
	fx_door = "hs2/fx/door_bust.wav",
	fx_task = "hs2/fx/task_done.wav",
	fx_nv_on = "hs2/fx/nv_on.wav",
	fx_nv_off = "hs2/fx/nv_off.wav"
}

HS2_SoundCache = {}

function HS2_HasCustomSound(path)
	if HS2_SoundCache[path] ~= nil then return HS2_SoundCache[path] end

	local ok = file.Exists("sound/" .. path, "GAME")

	HS2_SoundCache[path] = ok

	return ok
end

function HS2_PlayCustom(key, fallback)
	local path = HS2_SoundMap[key]

	if path and HS2_HasCustomSound(path) then
		HS2_PlayFX(path)
		return true
	end

	if fallback then
		HS2_PlayFX(fallback)
	end

	return false
end

--[[ HIDE DEFAULT GMOD HUD ]]

local HS2_HideHUD = {
	CHudHealth = true,
	CHudBattery = true,
	CHudAmmo = true,
	CHudSecondaryAmmo = true,
	CHudDamageIndicator = true
}

hook.Add("HUDShouldDraw", "HS2_HideDefaultHUD", function(name)
	if HS2_HideHUD[name] then
		return false
	end

	-- стандартный чат не мешает заставке раунда (очистить его нельзя — только спрятать)
	if name == "CHudChat" and HS2_Intro and (CurTime() - HS2_Intro.start) < (HS2_Intro.dur or 4.5) then
		return false
	end
end)

local function HS2_SurvivorCrosshairActive()
	local me = LocalPlayer()
	return IsValid(me) and me:Alive() and me:Team() == TEAM_HS_SURVIVOR
		and me:GetObserverMode() == OBS_MODE_NONE and GetGlobalInt("HS2_State", 0) == 1
end

hook.Add("HUDShouldDraw", "HS2_SurvivorCrosshairHide", function(name)
	if name == "CHudCrosshair" and HS2_SurvivorCrosshairActive() then return false end
end)

hook.Add("HUDPaint", "HS2_SurvivorCrosshair", function()
	if not HS2_SurvivorCrosshairActive() or gui.IsGameUIVisible() then return end
	local x, y = ScrW() * 0.5, ScrH() * 0.5
	local gap, len = 4, 7
	surface.SetDrawColor(0, 0, 0, 190)
	surface.DrawLine(x - gap - len, y, x - gap, y)
	surface.DrawLine(x + gap, y, x + gap + len, y)
	surface.DrawLine(x, y - gap - len, x, y - gap)
	surface.DrawLine(x, y + gap, x, y + gap + len)
	surface.SetDrawColor(255, 255, 255, 235)
	surface.DrawLine(x - gap - len, y, x - gap, y)
	surface.DrawLine(x + gap, y, x + gap + len, y)
	surface.DrawLine(x, y - gap - len, x, y - gap)
	surface.DrawLine(x, y + gap, x, y + gap + len)
	surface.DrawRect(x - 1, y - 1, 2, 2)
end)

local HS2_DamageHits = {}
local HS2_DamageFlashUntil = 0

net.Receive("HS2_DamageFX", function()
	local pos = net.ReadVector()
	local damage = net.ReadFloat()
	HS2_DamageHits[#HS2_DamageHits + 1] = { pos = pos, damage = damage, time = CurTime() }
	HS2_DamageFlashUntil = CurTime() + 0.18
end)

hook.Add("HUDPaint", "HS2_DamageIndicator", function()
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then
		HS2_DamageHits = {}
		return
	end

	local now = CurTime()
	local eye = ply:EyePos()
	local yaw = EyeAngles().y
	local cx, cy = ScrW() * 0.5, ScrH() * 0.5
	local radius = math.min(ScrW(), ScrH()) * 0.18

	draw.NoTexture()
	for i = #HS2_DamageHits, 1, -1 do
		local hit = HS2_DamageHits[i]
		local age = now - hit.time
		if age > 0.9 then
			table.remove(HS2_DamageHits, i)
		else
			local delta = math.AngleDifference((hit.pos - eye):Angle().y, yaw)
			local alpha = math.floor(255 * (1 - age / 0.9))
			surface.SetDrawColor(255, 70, 60, alpha)
			for j = 0, 7 do
				local a0 = math.rad(delta - 14 + j * 3.5)
				local a1 = math.rad(delta - 14 + (j + 1) * 3.5)
				surface.DrawLine(cx + math.sin(a0) * radius, cy - math.cos(a0) * radius,
					cx + math.sin(a1) * radius, cy - math.cos(a1) * radius)
			end
		end
	end

	if now < HS2_DamageFlashUntil then
		local alpha = math.floor(110 * (HS2_DamageFlashUntil - now) / 0.18)
		local w, h, edge = ScrW(), ScrH(), math.max(2, math.floor(ScrH() * 0.018))
		surface.SetDrawColor(255, 35, 30, alpha)
		surface.DrawRect(0, 0, w, edge)
		surface.DrawRect(0, h - edge, w, edge)
		surface.DrawRect(0, 0, edge, h)
		surface.DrawRect(w - edge, 0, edge, h)
	end
end)

--[[ COLLISION: players and pills don't block each other ]]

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
	if not IsValid(a) or not IsValid(b) then return end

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

--[[ LOBBY KEY HINTS ]]

hook.Add("HUDPaint","HS2_IntermissionHUD",function()
	if GetGlobalInt("HS2_State",0)~=0 or not GetGlobalBool("HS2_IntermissionReady",false) then return end
	local cv=GetConVar("hs2_intermission_enabled")
	if not cv or not cv:GetBool() or not IsValid(LocalPlayer()) then return end
	local count=GetGlobalInt("HS2_IntermissionCount",0)
	local need=GetGlobalInt("HS2_IntermissionNeed",2)
	local deadline=GetGlobalFloat("HS2_AutoStartAt",0)
	local title=HS2_TR("ПЕРЕРЫВ", "INTERMISSION", "INTERVALO", "INTERMEDIO")
	local line
	if count<need or deadline<=0 then
		line=HS2_TR("Ожидание игроков", "Waiting for players", "Aguardando jogadores", "Esperando jugadores").."  "..count.."/"..need
	else
		local left=math.max(0,math.ceil(deadline-CurTime()))
		line=HS2_TR("До начала раунда", "Round starts in", "A rodada começa em", "La ronda empieza en").."  "..string.format("%02d:%02d",math.floor(left/60),left%60).."   ·   "..count.."/"..need
	end
	local x,y=ScrW()/2,ScrH()-182
	HS2_ArtChip(title.."  |  "..line,"HS2_ScoreSmall",x,y,1,822,nil,240)
end)

hook.Add("HUDPaint", "HS2_LobbyHints", function()
	if GetGlobalInt("HS2_State", 0) ~= 0 then return end

	local ply = LocalPlayer()

	if not IsValid(ply) or not ply:Alive() then return end

	HS2_ArtChip(HS2_T("lobby_hints"), "HS2_ScoreSmall", ScrW() / 2, ScrH() - 104, 1, 821, nil, 220)
end)

--[[ ЯЗЫК: автоопределение по gmod_language ]]
-- Пока игрок сам не выбрал язык в O → Настройки, берём язык клиента Garry's Mod:
-- ru/uk/be → русский, всё остальное → английский. Ручной выбор запоминается в cookie.

function HS2_DetectLanguage()
	local gl = string.lower(GetConVarString("gmod_language") or "")
	if gl == "ru" or gl == "uk" or gl == "be" then return "ru" end
	if gl == "pt" or gl == "br" or gl == "pt-br" or gl == "pt_br" or gl == "pt-pt" or gl == "brazilian" or gl == "portuguese" or string.sub(gl, 1, 3) == "pt-" then return "pt" end
	if gl == "es" or gl == "spanish" or gl == "es-es" or gl == "es-mx" or gl == "es-ar" or string.sub(gl, 1, 3) == "es-" then return "es" end
	return "en"
end

function HS2_SetLanguage(lang)
	if lang == "auto" then
		cookie.Delete("hs2_lang_chosen")
		lang = HS2_DetectLanguage()
	else
		cookie.Set("hs2_lang_chosen", "1")
	end
	RunConsoleCommand("hs2_language", lang)
end

hook.Add("InitPostEntity", "HS2_LangAuto", function()
	if cookie.GetString("hs2_lang_chosen", "") ~= "" then return end
	local want = HS2_DetectLanguage()
	if GetConVarString("hs2_language") ~= want then
		RunConsoleCommand("hs2_language", want)
	end
end)

cvars.AddChangeCallback("gmod_language", function()
	if cookie.GetString("hs2_lang_chosen", "") ~= "" then return end
	RunConsoleCommand("hs2_language", HS2_DetectLanguage())
end, "HS2_LangAuto")

--[[ ROUND INTRO + ANIMATED HUD ]]

HS2_HUDAnimStart = 0

net.Receive("HS2_RoundIntro", function()
	local names = net.ReadTable() or {}
	local dur = net.ReadFloat()

	if not dur or dur <= 0 then
		dur = 4.5
	end

	local killers = {}
	for i = 1, net.ReadUInt(4) do
		killers[i] = { ply = net.ReadEntity(), id = net.ReadString() }
	end

	-- новый раунд — чистый чат (Custom Chat); у стандартного чата очистки нет — он скрыт на время заставки
	if GetConVarNumber("hs2_cl_chatclear") ~= 0 and CustomChat and IsValid(CustomChat.frame) and CustomChat.frame.ClearEverything then
		CustomChat.frame:ClearEverything()
	end

	HS2_Intro = { start = CurTime(), names = names, dur = dur }
	HS2_HUDAnimStart = CurTime() + dur
	HS2_IntroStart(killers, dur)
end)

-- Стабильный выезд HUD при каждом старте раунда (не зависит от интро-нета)
do
	local lastState = GetGlobalInt("HS2_State", 0)

	hook.Add("Think", "HS2_HUDAnimOnRoundStart", function()
		local st = GetGlobalInt("HS2_State", 0)

		if lastState ~= 1 and st == 1 then
			local introRem = 0

			if HS2_Intro then
				introRem = math.max(0, (HS2_Intro.dur or 4.5) - (CurTime() - HS2_Intro.start))
			end

			HS2_HUDAnimStart = CurTime() + introRem
			-- r43: одна точка перевзвода клиента на каждый старт раунда. Всё, что раньше
			-- взводилось один раз (стиль чата, кэши HUD и темы LMS), иначе оставалось
			-- в состоянии загрузочного раунда — отсюда «работает со второго раунда».
			hook.Run("HS2_ClientRoundStart")
		end

		lastState = st
	end)
end

function HS2_HUDHidden()
	return HS2_Intro ~= nil and (CurTime() - HS2_Intro.start) < (HS2_Intro.dur or 4.5)
end

HS2_HA = { e = 1, top = 0, bottom = 0, left = 0, right = 0, alpha = 255 }

function HS2_UpdateHUDAnim()
	local t = (CurTime() - (HS2_HUDAnimStart or 0)) / 0.6
	local e = 1 - math.pow(1 - math.Clamp(t, 0, 1), 3)

	HS2_HA.e = e
	HS2_HA.top = -70 * (1 - e)
	HS2_HA.bottom = 70 * (1 - e)
	HS2_HA.left = -90 * (1 - e)
	HS2_HA.right = 90 * (1 - e)
	HS2_HA.alpha = math.floor(255 * e)
end

hook.Add("HUDPaint", "HS2_RoundIntro", function()
	if not HS2_Intro then return end

	local t = CurTime() - HS2_Intro.start
	local dur = HS2_Intro.dur or 4.5

	if t > dur then
		HS2_Intro = nil
		HS2_IntroStop()
		return
	end

	if HS2_IntroFancy(t, dur) then return end

	local alpha = 1

	if t < 0.5 then
		alpha = t / 0.5
	elseif t > dur - 0.8 then
		alpha = (dur - t) / 0.8
	end

	alpha = math.Clamp(alpha, 0, 1)

	surface.SetDrawColor(0, 0, 0, 200 * alpha)
	surface.DrawRect(0, 0, ScrW(), ScrH())

	local cx = ScrW() / 2
	local cy = ScrH() / 2

	draw.SimpleTextOutlined(HS2_T("intro_title"), HS2_UI.fontLarge, cx, cy - 60, Color(255, 255, 255, 235 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 255))
	draw.SimpleTextOutlined(HS2_T("intro_killers", table.concat(HS2_Intro.names or {}, ", ")), HS2_UI.fontSmall, cx, cy - 20, Color(255, 90, 90, 235 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 255))
	draw.SimpleTextOutlined(HS2_T("intro_survivors", #player.GetAll() - #(HS2_Intro.names or {})), HS2_UI.fontSmall, cx, cy + 10, Color(120, 255, 120, 220 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 255))

	surface.SetDrawColor(255, 60, 60, 180 * alpha)
	surface.DrawRect(cx - 200, cy + 50, 400 * math.Clamp(t / dur, 0, 1), 4)
end)


-- одна карточка слева: игрок (аватар, ник, роль · персонаж), киллеры, выжившие поимённо
-- погибший выживший 2.5 с гаснет красным и зачёркивается, потом пропадает из списка
HS2_AB = { rows = {}, order = {}, av = {} }

function HS2_ABClear()
	for p, av in pairs(HS2_AB.av) do
		if IsValid(av) then av:Remove() end
		HS2_AB.av[p] = nil
	end
	HS2_AB.rows, HS2_AB.order = {}, {}
end

function GM:DrawDeathNotice(x, y)
	if HS2_CVN("hs2_killfeed", 0) == 0 then return end
	return self.BaseClass.DrawDeathNotice(self, x, y)
end

-- обновить список выживших (новые — в конец; погибшие остаются зачёркнутыми и приглушёнными до конца раунда)
function HS2_ABUpdate(now)
	local R, O = HS2_AB.rows, HS2_AB.order
	for _, p in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
		if p:Alive() and not HS2_IsSpectatorCl(p) and not R[p] then
			R[p] = { nick = p:Nick() }
			O[#O + 1] = p
		end
	end
	for i = #O, 1, -1 do
		local p = O[i]
		local r = R[p]
		local alive = IsValid(p) and p:Alive() and p:Team() == TEAM_HS_SURVIVOR
		if alive then
			r.dead = nil
			r.nick = p:Nick()
		elseif not r.dead then
			r.dead = now
		end
		if not IsValid(p) then
			if IsValid(HS2_AB.av[p]) then HS2_AB.av[p]:Remove() end
			HS2_AB.av[p], R[p] = nil, nil
			table.remove(O, i)
		end
	end
end

function HS2_HideAvatars()
	if IsValid(HS2_TopAv) then HS2_TopAv:SetVisible(false) end
	for _, av in pairs(HS2_AB.av) do if IsValid(av) then av:SetVisible(false) end end
end

function HS2_OpenModelBrowser()
	if GetGlobalInt("HS2_State", 0) ~= 0 then
		HS2_ShowToast(HS2_TR("Модели меняются только в лобби", "Models can be changed in the lobby only"), 2, 3)
		return
	end

	if IsValid(HS2_ModelFrame) then
		HS2_ModelFrame:Remove()
		HS2_ModelFrame = nil
	end

	local frame = vgui.Create("DFrame")
	frame:SetSize(ScrW(), ScrH())
	frame:SetPos(0, 0)
	frame:SetDraggable(false)
	frame:SetTitle(HS2_T("models_title"))
	frame:ShowCloseButton(true)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	HS2_UIFrameSounds(frame)

	frame.Paint = function(_, w, h)
		HS2_ArtPlate(0, 0, w, h, 250, 1201, HS2_ART.navy)
	end

	frame.OnClose = function()
		HS2_ModelFrame = nil
	end

	HS2_ModelFrame = frame

	local left = vgui.Create("DPanel", frame)
	left:Dock(LEFT)
	left:SetWide(300)
	left:SetPaintBackground(false)

	local applyBtn = vgui.Create("DButton", left)
	applyBtn:Dock(BOTTOM)
	applyBtn:SetTall(40)
	applyBtn:DockMargin(10, 4, 10, 10)
	applyBtn:SetText(HS2_T("models_apply"))

	applyBtn.DoClick = function()
		if not HS2_ModelSelected then return end

		if GetGlobalInt("HS2_State", 0) ~= 0 then
			HS2_PlayUISound("error")
			return
		end

		HS2_PlayUISound("equip")

		net.Start("HS2_EquipCosmetic")
		net.WriteString(HS2_ModelSelected)
		net.SendToServer()

		HS2_MyData = HS2_MyData or {}
		HS2_MyData.cosmetic = HS2_ModelSelected
	end

	local nameLabel = vgui.Create("DLabel", left)
	nameLabel:Dock(BOTTOM)
	nameLabel:SetTall(24)
	nameLabel:DockMargin(12, 0, 12, 4)
	nameLabel:SetFont(HS2_UI.fontSmall)
	nameLabel:SetTextColor(HS2_UI.menuText)
	nameLabel:SetText(HS2_T("models_current"))

	HS2_ModelNameLabel = nameLabel

	local customizeBtn = vgui.Create("DButton", left)
	customizeBtn:Dock(BOTTOM)
	customizeBtn:SetTall(34)
	customizeBtn:DockMargin(10, 0, 10, 4)
	customizeBtn:SetText(HS2_TR("Настроить модель и эффекты", "Customize model and effects"))
	customizeBtn.DoClick = function()
		HS2_PlayUISound("click")
		HS2_OpenAppearanceEditor()
	end

	if LocalPlayer():IsAdmin() then
		local cosBtn = vgui.Create("DButton", left)
		cosBtn:Dock(BOTTOM)
		cosBtn:SetTall(32)
		cosBtn:DockMargin(10, 0, 10, 4)
		cosBtn:SetText(HS2_TR("Косметика (админ)", "Cosmetics (admin)"))
		cosBtn.DoClick = function()
			HS2_PlayUISound("click")
			HS2_OpenCosmeticsMenu()
		end
	end

	local preview = vgui.Create("DModelPanel", left)
	preview:Dock(FILL)
	preview:DockMargin(10, 10, 10, 6)
	HS2_PreviewSetup(preview, LocalPlayer():GetModel(), { yaw = 25, drag = true })

	preview.PaintOver = function(self, w, h)
		surface.SetDrawColor(60, 60, 70, 255)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end

	HS2_ModelPreview = preview

	local right = vgui.Create("DPanel", frame)
	right:Dock(FILL)
	right:SetPaintBackground(false)

	local search = vgui.Create("DTextEntry", right)
	search:Dock(TOP)
	search:SetTall(28)
	search:DockMargin(10, 10, 10, 6)

	search.OnChange = function()
		HS2_RebuildModelGrid()
	end

	HS2_ModelSearch = search

	local scroll = vgui.Create("DScrollPanel", right)
	scroll:Dock(FILL)
	scroll:DockMargin(10, 0, 10, 10)

	scroll.Paint = function(self, w, h)
		surface.SetDrawColor(18, 18, 24, 255)
		surface.DrawRect(0, 0, w, h)
	end

	local grid = vgui.Create("DIconLayout", scroll)
	grid:Dock(FILL)
	grid:SetSpaceX(6)
	grid:SetSpaceY(6)

	HS2_ModelGrid = grid

	HS2_ModelSelected = LocalPlayer():GetModel()

	net.Start("HS2_RestrictedRequest")
	net.SendToServer()

	HS2_RequestCosmetics()
	HS2_RebuildModelGrid()
end

--[[ FPS + PING overlay ]]

hook.Add("HUDPaint", "HS2_FpsPing", function()
	if GetConVarNumber("hs2_cl_fpsping") ~= 1 then return end

	local ply = LocalPlayer()

	if not IsValid(ply) then return end

	if HS2_Intro and (CurTime() - HS2_Intro.start) < (HS2_Intro.dur or 4.5) then return end

	local fps = math.Round(1 / math.max(FrameTime(), 0.0001))
	local ping = ply:Ping()

	if HS2_DrawFpsPing then HS2_DrawFpsPing(fps, ping) return end

	local col = fps >= 50 and Color(120, 220, 120, 220) or (fps >= 30 and Color(240, 200, 70, 220) or Color(240, 90, 80, 220))

	local fx = ScrW() - 14 - 170 - 12 -- слева от карточки монет (жёлтая зона)
	draw.SimpleTextOutlined("FPS " .. fps, "HS2_ScoreSmall", fx, 20, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))
	draw.SimpleTextOutlined("PING " .. ping, "HS2_ScoreSmall", fx, 38, Color(200, 200, 200, 220), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))
end)

--[[ ===== LMS LYRICS ANIMATION + FX ENGINE (override, hardened) ===== ]]

HS2_ActiveFX = HS2_ActiveFX or {}
HS2_LyricFontCache = HS2_LyricFontCache or {}
HS2_LyricFontSeq = HS2_LyricFontSeq or 0

function HS2_GetLyricFont(fam, size)
	fam = fam or HS2_FontFamily or "HS2 Pangolin"
	size = math.floor(math.Clamp(tonumber(size) or 30, 8, 128))

	local key = fam .. "|" .. size
	local cached = HS2_LyricFontCache[key]

	if cached then return cached end

	HS2_LyricFontSeq = HS2_LyricFontSeq + 1

	local name = "HS2_LyricLive_" .. tostring(HS2_LyricFontSeq)

	surface.CreateFont(name, { font = fam, size = size, weight = 700, extended = true })

	HS2_LyricFontCache[key] = name

	return name
end

-- цвет эффекта: Color(...) или { r, g, b }
local function HS2_EffColor(c, def)
	if IsColor(c) then return c end
	if istable(c) and tonumber(c[1]) then return Color(c[1], c[2] or 0, c[3] or 0) end
	return def
end

function HS2_TriggerEffect(eff)
	if not istable(eff) then return end

	if eff.type == "flash" then
		local length = math.Clamp(tonumber(eff.length) or 0.4, 0.1, 8)
		HS2_Flash = { color = HS2_EffColor(eff.color, Color(255, 255, 255)), alpha = eff.alpha or 180, length = length, endTime = CurTime() + length }
	elseif eff.type == "vignette" then
		HS2_Vignette = { color = HS2_EffColor(eff.color, Color(255, 0, 0)), alpha = eff.alpha or 80, endTime = CurTime() + math.Clamp(tonumber(eff.length) or 2, 0.1, 8) }
	elseif eff.type == "shake" then
		util.ScreenShake(Vector(0, 0, 0), eff.power or 3, 5, math.Clamp(tonumber(eff.length) or 0.5, 0.1, 8), 0)
	elseif eff.type == "zoom" then
		HS2_ActiveFX.zoom = { amount = tonumber(eff.amount) or 1.05, start = CurTime(), endTime = CurTime() + math.Clamp(tonumber(eff.length) or 0.3, 0.1, 8) }
	elseif eff.type == "chroma" then
		HS2_ActiveFX.chroma = { alpha = tonumber(eff.alpha) or 1.5, start = CurTime(), endTime = CurTime() + math.Clamp(tonumber(eff.length) or 1.0, 0.1, 8) }
	elseif eff.type == "grade" then
		local c = istable(eff.color) and eff.color or { 0.1, 0.0, 0.15 }

		HS2_ActiveFX.grade = { color = c, start = CurTime(), endTime = CurTime() + math.Clamp(tonumber(eff.length) or 2.0, 0.1, 8) }
	elseif eff.type == "confetti" then
		HS2_ActiveFX.confetti = {
			start = CurTime(),
			endTime = CurTime() + math.Clamp(tonumber(eff.length) or 3.5, 0.5, 8),
			nextSpawn = CurTime(),
			pieces = {},
		}
	end
end

HS2_HUDHiddenCl = HS2_HUDHidden
HS2_IsSpectatorClG = HS2_IsSpectatorCl
include("hs2_lms_fx.lua")

local HS2_ConfettiColors = {
	Color(255, 82, 82), Color(255, 195, 72), Color(255, 240, 130),
	Color(100, 220, 180), Color(110, 175, 255), Color(225, 140, 255),
}

hook.Add("HUDPaint", "HS2_LMSConfetti", function()
	local effect = HS2_ActiveFX.confetti
	if not effect then return end
	if HS2_ClNum("hs2_lms_visual_effects", 1) == 0 then
		HS2_ActiveFX.confetti = nil
		return
	end

	local now = CurTime()

	while now < effect.endTime and now >= effect.nextSpawn do
		effect.pieces[#effect.pieces + 1] = {
			start = effect.nextSpawn,
			x = math.Rand(0, ScrW()),
			rise = math.Rand(34, 88),
			life = math.Rand(0.75, 1.15),
			drift = math.Rand(-22, 22),
			rotation = math.Rand(0, 360),
			spin = math.Rand(-240, 240),
			size = math.Rand(3, 6),
			color = HS2_ConfettiColors[math.random(#HS2_ConfettiColors)],
		}
		effect.nextSpawn = effect.nextSpawn + 0.075
	end

	local remaining = false
	draw.NoTexture()
	for _, piece in ipairs(effect.pieces) do
		local t = (now - piece.start) / piece.life
		if t >= 0 and t <= 1 then
			remaining = true
			local x = piece.x + piece.drift * t
			local y = ScrH() + 4 - piece.rise * t
			local angle = math.rad(piece.rotation + piece.spin * t)
			local cosA, sinA = math.cos(angle), math.sin(angle)
			local halfSize = piece.size / 2
			local alpha = math.floor(230 * (1 - t) * math.min(1, t * 8))
			surface.SetDrawColor(piece.color.r, piece.color.g, piece.color.b, alpha)
			surface.DrawPoly({
				{ x = x - halfSize * cosA + halfSize * sinA, y = y - halfSize * sinA - halfSize * cosA },
				{ x = x + halfSize * cosA + halfSize * sinA, y = y + halfSize * sinA - halfSize * cosA },
				{ x = x + halfSize * cosA - halfSize * sinA, y = y + halfSize * sinA + halfSize * cosA },
				{ x = x - halfSize * cosA - halfSize * sinA, y = y - halfSize * sinA + halfSize * cosA },
			})
		end
	end
	if now >= effect.endTime and not remaining then HS2_ActiveFX.confetti = nil end
end)

hook.Add("CalcView", "HS2_FXZoom", function(ply, pos, ang, fov)
	local z = HS2_ActiveFX.zoom

	if not z or not z.endTime or CurTime() >= z.endTime then
		HS2_ActiveFX.zoom = nil
		return
	end

	if HS2_TP_On and HS2_TP_On() then return end

	local total = math.max(0.01, (z.endTime or 0) - (z.start or 0))
	local t = math.Clamp((z.endTime - CurTime()) / total, 0, 1)

	return { origin = pos, angles = ang, fov = fov * (1 + ((z.amount or 1.05) - 1) * t), drawviewer = false }
end)

--[[ KILLER FIRST PERSON (как в DBD): камера из FirstPersonBone pill-пака, руки + тело внизу.
     Активно только для киллера-пилла, у которого есть FirstPersonBone (у каждого пэка свой),
     и только когда сторонняя камера (HS2_TP_On) не включена. ]]
-- =====================================================================
-- ВИД МАЙЕРСА + СВЕЧЕНИЕ ГЛАЗ (было в hs2_myerscam.lua)
-- =====================================================================
--[[ Вид Майерса и свечение глаз (r21).

     Вид Майерса: пак всегда ставил третье лицо (SetThirdPersonActive(true) в Deploy),
     поэтому первого лица не было вообще, а дистанция камеры была зашита числом 86 и
     никому не подчинялась — отсюда «то слабо, то слишком сильно». Теперь:
       hs2_myers_tp_dist      — дистанция камеры за спиной (по умолчанию 86)
       hs2_myers_tp_shoulder  — сдвиг через плечо (20)
       hs2_myers_tp_height    — высота точки взгляда (6)
       hs2_myers_tp_fov       — поправка FOV (минус = уже кадр, -15)
       hs2_myers_fp           — 1 = вид от первого лица
     Переключение вида: общий бинд «Третье лицо» из настроек режима или команда hs2_myers_view.

     Свечение глаз: у Ignited Bonnie по описанию «глаза мигают — значит рядом»,
     но в коде этого не было вовсе. Рисуем две аддитивные искры у головы.
]]

local cv = CreateClientConVar
cv("hs2_myers_tp_dist", "86", true, false, "Майерс: дистанция камеры за спиной", 30, 220)
cv("hs2_myers_tp_shoulder", "20", true, false, "Майерс: сдвиг камеры через плечо", -40, 60)
cv("hs2_myers_tp_height", "6", true, false, "Майерс: высота точки взгляда", -20, 40)
cv("hs2_myers_tp_fov", "-15", true, false, "Майерс: поправка FOV (минус — уже кадр)", -30, 20)
cv("hs2_myers_fp", "0", true, false, "Майерс: вид от первого лица (1) или от третьего (0)")
cv("hs2_myers_allow_jump", "1", true, false, "Майерс: разрешить прыжок (пак вырезал его из команд)")
cv("hs2_myers_allow_crouch", "1", true, false, "Майерс: разрешить присед")

local function HS2_PushMyersPrefs()
	if not IsValid(LocalPlayer()) then return end
	net.Start("HS2_MyersPrefs")
	net.WriteBool(GetConVar("hs2_myers_allow_jump"):GetBool())
	net.WriteBool(GetConVar("hs2_myers_allow_crouch"):GetBool())
	net.SendToServer()
end
cvars.AddChangeCallback("hs2_myers_allow_jump", HS2_PushMyersPrefs, "hs2/myers/prefs/jump")
cvars.AddChangeCallback("hs2_myers_allow_crouch", HS2_PushMyersPrefs, "hs2/myers/prefs/crouch")
hook.Add("InitPostEntity", "HS2_MyersPrefs", function() timer.Simple(1, HS2_PushMyersPrefs) end)
hook.Add("HS2_ClientRoundStart", "HS2_MyersPrefs", function() timer.Simple(0, HS2_PushMyersPrefs) end)

--[[ Нужен и паку (он спрашивает через HS2_MyersFP), и нам. Возвращает true,
     когда Майерсу положено первое лицо. ]]
function HS2_MyersFP(ply)
	if not IsValid(ply) or ply ~= LocalPlayer() then return false end
	if GetConVar("hs2_myers_fp"):GetBool() ~= true then return false end
	return ply:GetNWString("HS2_CharID", "") == "Michael_Myers"
end

local function ToggleView()
	local me = LocalPlayer()
	if not IsValid(me) or me:GetNWString("HS2_CharID", "") ~= "Michael_Myers" then return end
	local c = GetConVar("hs2_myers_fp")
	c:SetBool(not c:GetBool())
	chat.AddText(Color(245, 199, 26), "[HS2] ",
		Color(236, 226, 204), c:GetBool() and "вид от первого лица" or "вид от третьего лица")
end
concommand.Add("hs2_myers_view", ToggleView)

hook.Add("Think", "HS2_MyersFPViewModel", function()
	local ply = LocalPlayer()
	if not HS2_MyersFP or not HS2_MyersFP(ply) then return end
	ply:DrawViewModel(true)
	local vm = ply:GetViewModel()
	if IsValid(vm) then vm:SetNoDraw(false) end
end)

local myersFPLegs
local myersFPLegsFailed = false
local myersFPLegCycle = 0
local myersFPLegSequence = -1
local MYERS_FP_DIRECTIONS = { "fwd", "fwdlft", "lft", "bcklft", "bck", "bckrgt", "rgt", "fwdrgt" }

local function MyersFPBodyActive(ply)
	if not HS2_MyersFP or not HS2_MyersFP(ply) or not ply:Alive() or ply:InVehicle() then return false end
	if GetViewEntity() ~= ply then return false end
	if HS2_IsEmoting and HS2_IsEmoting(ply) then return false end
	if HalloweenKnifeCinematicView and HalloweenKnifeCinematicView(ply) then return false end
	if HalloweenKnifeSenseBlend and HalloweenKnifeSenseBlend() >= 0.97 then return false end
	local weapon = ply:GetActiveWeapon()
	return IsValid(weapon) and weapon:GetClass() == "weapon_halloween_knife"
end

local function MyersFPClearLegs()
	if IsValid(myersFPLegs) then myersFPLegs:Remove() end
	myersFPLegs = nil
	myersFPLegsFailed = false
	myersFPLegCycle = 0
	myersFPLegSequence = -1
end

local function DrawMyersFPBody(bDrawingDepth, bDrawingSkybox)
	if bDrawingSkybox then return end
	local ply = LocalPlayer()
	if not MyersFPBodyActive(ply) then return end
	if myersFPLegsFailed then return end
	if not IsValid(myersFPLegs) then
		myersFPLegs = ClientsideModel("models/halloween/aim_legs_v63.mdl", RENDERGROUP_OTHER)
		if not IsValid(myersFPLegs) then
			myersFPLegsFailed = true
			return
		end
		myersFPLegs:SetNoDraw(true)
		myersFPLegs:DrawShadow(false)
		myersFPLegs:SetSolid(SOLID_NONE)
		myersFPLegs:SetMoveType(MOVETYPE_NONE)
		if myersFPLegs.SetLOD then myersFPLegs:SetLOD(0) end
	end

	local weapon = ply:GetActiveWeapon()
	local velocity = ply:GetVelocity()
	local speed = velocity:Length2D()
	local facing = weapon.GetBodyYaw and weapon:GetBodyYaw() or ply:EyeAngles().y
	local direction = "fwd"
	if speed > 2 then
		local delta = math.NormalizeAngle(velocity:Angle().y - facing)
		direction = MYERS_FP_DIRECTIONS[math.floor((delta + 22.5) / 45) % 8 + 1]
	end
	local sequence = myersFPLegs:LookupSequence("hk63_k_aim_walk_" .. direction)
	if sequence < 0 then sequence = myersFPLegs:LookupSequence("hk63_k_aim_walk_fwd") end
	if sequence < 0 then return end
	if myersFPLegSequence ~= sequence then
		myersFPLegs:ResetSequence(sequence)
		myersFPLegSequence = sequence
		myersFPLegCycle = 0
	end
	if speed > 2 then
		local sequenceSpeed = myersFPLegs:GetSequenceGroundSpeed(sequence)
		local rate = sequenceSpeed and sequenceSpeed > 0 and speed / sequenceSpeed or 1
		rate = math.Clamp(rate, 0.35, 2.5)
		myersFPLegCycle = (myersFPLegCycle + FrameTime() * rate / math.max(myersFPLegs:SequenceDuration(sequence), 0.01)) % 1
	else
		myersFPLegCycle = 0
	end

	myersFPLegs:SetPos(ply:GetPos())
	myersFPLegs:SetAngles(Angle(0, facing, 0))
	myersFPLegs:SetModelScale(Vector(1, 1, ply:Crouching() and 0.72 or 1))
	myersFPLegs:SetCycle(myersFPLegCycle)
	myersFPLegs:SetPlaybackRate(0)
	myersFPLegs:SetupBones()
	myersFPLegs:DrawModel()
end

hook.Add("PostDrawOpaqueRenderables", "HS2_MyersFPBody", DrawMyersFPBody)
hook.Add("PreCleanupMap", "HS2_MyersFPBodyCleanup", MyersFPClearLegs)
hook.Add("ShutDown", "HS2_MyersFPBodyCleanup", MyersFPClearLegs)

--[[ ПОДСКАЗКА «R — СМЕНИТЬ ОРУЖИЕ».
     Пак рисует её слева внизу и она наезжала на наш HUD. Убираем пак-хук и рисуем
     свою карточку справа снизу, где у Майерса кольца способностей всё равно не рисуются. ]]
for _, name in ipairs({ "myers/hud/weapon-menu-hint" }) do
	hook.Remove("HUDPaint", name)
end
hook.Add("InitPostEntity", "HS2_MyersHintOff", function()
	hook.Remove("HUDPaint", "myers/hud/weapon-menu-hint")
end)

local hintFont = "HS2_KHud_Small"

hook.Add("HUDPaint", "HS2_MyersWeaponHint", function()
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() then return end
	if me:GetNWString("HS2_CharID", "") ~= "Michael_Myers" then return end
	if GetGlobalInt("HS2_State", 0) ~= 1 then return end
	if gui.IsGameUIVisible() then return end

	local w, h = 216, 44
	local x, y = ScrW() - w - 24, ScrH() - h - 150

	draw.RoundedBox(6, x, y, w, h, Color(12, 10, 14, 214))
	surface.SetDrawColor(186, 36, 28, 255)
	surface.DrawRect(x, y, 4, h)

	draw.SimpleText("R", "HS2_KHud_Key", x + 22, y + h / 2 - 9, Color(255, 196, 70, 240),
		TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(HS2_TR("СМЕНИТЬ ОРУЖИЕ", "SWITCH WEAPON", "TROCAR ARMA", "CAMBIAR ARMA"), hintFont, x + 44, y + h / 2 - 8, Color(238, 234, 226, 240),
		TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end)

--[[ r52: главное меню GMod не видит конвары режима, поэтому состояние ивента
     передаём через cookie: меню читает его в состоянии меню и включает нужную тему. ]]
local function HS2_PushEventCookie()
	local on = HS2_HalloweenOn and HS2_HalloweenOn() or false
	local v = on and "1" or "0"

	cookie.Set("hs2_ev_halloween", v)
	file.Write("hs2_event.js", "window.HS2Event=" .. v .. ";\n")
end
HS2_PushEventCookie()
timer.Simple(0, HS2_PushEventCookie)

hook.Add("InitPostEntity", "HS2_EventCookie", HS2_PushEventCookie)
hook.Add("HS2_ClientRoundStart", "HS2_EventCookie", HS2_PushEventCookie)
if cvars and cvars.AddChangeCallback then
	cvars.AddChangeCallback("hs2_halloween", function() HS2_PushEventCookie() end, "HS2_EventCookie")
end

hook.Add("CalcView", "HS2_KillerFirstPerson", function(ply, pos, ang, fov)
	local me = LocalPlayer()
	if not IsValid(me) or me ~= ply then return end
	if me:Team() ~= TEAM_HS_KILLER then return end
	if HS2_TP_On and HS2_TP_On() then return end

	local pill = HS2_PillOf and HS2_PillOf(me) or nil
	if not IsValid(pill) then return end

	local ft = pill.formTable
	if not istable(ft) or not ft.FirstPersonBone then return end

	local boneID = pill:LookupBone(ft.FirstPersonBone[1])
	if not boneID or boneID < 0 then return end

	local bonePos = pill:GetBonePosition(boneID)
	local origin = bonePos
		+ me:GetForward() * (ft.FirstPersonBone[2] or 0)
		+ me:GetUp() * (ft.FirstPersonBone[4] or 0)
		+ me:GetRight() * (ft.FirstPersonBone[3] or 0)

	local view = { origin = origin, angles = ang, fov = fov, drawviewer = false }

	local z = HS2_ActiveFX and HS2_ActiveFX.zoom
	if z and z.endTime and CurTime() < z.endTime then
		local total = math.max(0.01, (z.endTime or 0) - (z.start or 0))
		local t = math.Clamp((z.endTime - CurTime()) / total, 0, 1)
		view.fov = fov * (1 + ((z.amount or 1.05) - 1) * t)
	end

	return view
end)

-- Имя события БЕЗ пробелов; все индексы защищены; blend не трогаем вообще
hook.Add("RenderScreenspaceEffects", "HS2_FXPost", function()
	local now = CurTime()

	local g = HS2_ActiveFX.grade

	if g and g.endTime and now < g.endTime then
		local c = istable(g.color) and g.color or { 0, 0, 0 }

		DrawColorModify({
			["$pp_colour_addr"] = tonumber(c[1]) or 0,
			["$pp_colour_addg"] = tonumber(c[2]) or 0,
			["$pp_colour_addb"] = tonumber(c[3]) or 0,
			["$pp_colour_brightness"] = 0,
			["$pp_colour_contrast"] = 1.05,
			["$pp_colour_colour"] = 1,
			["$pp_colour_mulr"] = 0,
			["$pp_colour_mulg"] = 0,
			["$pp_colour_mulb"] = 0
		})
	else
		HS2_ActiveFX.grade = nil
	end

	local ch = HS2_ActiveFX.chroma

	if ch and ch.endTime and now < ch.endTime then
		local total = math.max(0.01, (ch.endTime or 0) - (ch.start or 0))
		local t = math.Clamp((ch.endTime - now) / total, 0, 1) * math.Clamp(ch.alpha or 1, 0, 2)

		DrawColorModify({
			["$pp_colour_addr"] = 0.06 * t,
			["$pp_colour_addg"] = 0,
			["$pp_colour_addb"] = 0.06 * t,
			["$pp_colour_brightness"] = 0.05 * t,
			["$pp_colour_contrast"] = 1 + 0.15 * t,
			["$pp_colour_colour"] = 1 - 0.35 * t,
			["$pp_colour_mulr"] = 0,
			["$pp_colour_mulg"] = 0,
			["$pp_colour_mulb"] = 0
		})
	else
		HS2_ActiveFX.chroma = nil
	end
end)

-- def = стиль строк из темы трека (theme.lyric): style / color, если у строки свои не заданы
local function HS2_LyricAnim(l, elapsed, def)
	def = def or {}
	local win = math.max(0.01, tonumber(l.duration) or 2.5)
	local t0 = tonumber(l.time) or 0
	local p = math.Clamp((elapsed - t0) / win, 0, 1)
	local style = l.style or def.style or "fade"
	local text = tostring(l.text or "")

	-- альфа постоянная (255): строка не мигает и не гаснет — слова раскрываются по одному в HUDPaint
	local col = Color(255, 255, 255, 255)
	local lc = istable(l.color) and l.color or (istable(def.color) and def.color or nil)
	if lc then
		col = Color(tonumber(lc[1]) or 255, tonumber(lc[2]) or 255, tonumber(lc[3]) or 255, 255)
	end

	-- лёгкое движение по стилю, не мешающее чтению
	local sizeMul, xOff, yOff = 1, 0, 0
	if style == "punch" then
		sizeMul = 1 + math.max(0, 0.25 * (1 - p * 6))
	elseif style == "rise" then
		yOff = (1 - math.min(1, p * 8)) * 12
	elseif style == "zoom" then
		sizeMul = 1.15 - 0.15 * math.min(1, p * 6)
	elseif style == "bounce" then
		yOff = -math.abs(math.sin(p * 8)) * 4 * (1 - p)
	elseif style == "sway" then
		xOff = math.sin(p * 4) * 4 * (1 - p * 0.5)
	end

	return text, col, sizeMul, xOff, yOff
end

-- декоративные шрифты тем нечитаемы в строках песни — для лирики заменяем на читабельный
LYRIC_UNREADABLE = {
	["Oi"] = true, ["Rubik Glitch"] = true, ["Rubik Pixels"] = true, ["Rubik Wet Paint"] = true,
	["Rubik Burned"] = true, ["Rubik Bubbles"] = true, ["Rubik Distressed"] = true,
}

--[[ Пословное появление (karaoke-lite): вес слова = число гласных групп
     (латиница a e i o u y, кириллица а е ё и о у ы э ю я), минимум 1.
     Длинные слова «поются» дольше коротких, отдельных таймингов слов в данных нет. ]]
local LYRIC_VOWEL = {
	[0x61] = true, [0x65] = true, [0x69] = true, [0x6F] = true, [0x75] = true, [0x79] = true,
	[0x41] = true, [0x45] = true, [0x49] = true, [0x4F] = true, [0x55] = true, [0x59] = true,
	[0x430] = true, [0x435] = true, [0x451] = true, [0x438] = true, [0x43E] = true,
	[0x443] = true, [0x44B] = true, [0x44D] = true, [0x44E] = true, [0x44F] = true,
	[0x410] = true, [0x415] = true, [0x401] = true, [0x418] = true, [0x41E] = true,
	[0x423] = true, [0x42B] = true, [0x42D] = true, [0x42E] = true, [0x42F] = true,
}

-- считаем гласные группы: UTF-8 разбираем руками (string.gmatch(".") режет байты)
local function HS2_LyricVowelGroups(word)
	local groups, prev, i, n = 0, false, 1, #word

	while i <= n do
		local b = string.byte(word, i)
		local cp, len

		if b < 0x80 then
			cp, len = b, 1
		elseif b < 0xE0 then
			cp, len = (b - 0xC0) * 0x40 + ((string.byte(word, i + 1) or 0x80) - 0x80), 2
		elseif b < 0xF0 then
			cp = (b - 0xE0) * 0x1000
				+ ((string.byte(word, i + 1) or 0x80) - 0x80) * 0x40
				+ ((string.byte(word, i + 2) or 0x80) - 0x80)
			len = 3
		else
			cp, len = 0, 4
		end

		local vowel = LYRIC_VOWEL[cp] and true or false
		if vowel and not prev then groups = groups + 1 end
		prev = vowel
		i = i + len
	end

	return math.max(1, groups)
end

-- разбор строки на слова один раз (строки в треках неизменны), ширины кэшируются по шрифту
local HS2_LyricLines = setmetatable({}, { __mode = "k" })

local function HS2_LyricLine(text)
	local words, weights, total = {}, {}, 0

	for w in string.gmatch(text, "%S+") do
		local weight = HS2_LyricVowelGroups(w)
		words[#words + 1] = w
		weights[#weights + 1] = weight
		total = total + weight
	end

	return { text = text, words = words, weights = weights, totalWeight = math.max(1, total), widths = {} }
end

-- ширины всей строки / пробела / каждого слова для конкретного шрифта (созданный шрифт кэширует HS2_GetLyricFont)
local function HS2_LyricMeasure(line, fam, size)
	local font = HS2_GetLyricFont(fam, size)
	local m = line.widths[font]

	if m then return font, m end

	surface.SetFont(font)

	m = { total = surface.GetTextSize(line.text), space = surface.GetTextSize(" "), words = {} }

	for i = 1, #line.words do
		m.words[i] = surface.GetTextSize(line.words[i])
	end

	line.widths[font] = m

	return font, m
end

hook.Add("HUDPaint", "HS2_LMSLyrics", function()
	if not GetGlobalBool("HS2_LMS", false) then return end
	if GetConVarNumber("hs2_cl_lyrics") ~= 1 then return end
	if HS2_HUDHidden and HS2_HUDHidden() then return end

	local info = HS2_LMS_Info

	if not info or not info.track then return end

	local elapsed = CurTime() - (info.startTime or CurTime())
	local track = info.track
	local th = HS2_LMSTheme()
	-- шрифт: lyric_font трека -> шрифт темы -> шрифт режима; декоративные темы -> читабельный
	local fam = (track.lyric_font and track.lyric_font ~= "") and track.lyric_font or th.font or HS2_FontFamily or "Arial"
	if LYRIC_UNREADABLE[fam] then fam = "Verdana" end
	local baseSize = (tonumber(track.lyric_size) or 40) * math.Clamp(ScrH() / 1080, 0.75, 2)
	local baseY = ScrH() - math.floor(ScrH() * 0.14)
	local outline = Color(th.ink.r, th.ink.g, th.ink.b, 255)

	local lyrics = track.lyrics

	if not istable(lyrics) then return end

	-- активна ПОСЛЕДНЯЯ строка с time <= elapsed: она живёт до начала следующей,
	-- но не дольше своего окна + 2.5 с — иначе в длинных проигрышах строка «висит»
	local active, activeT0, nextT0 = nil, nil, nil

	for _, l in ipairs(lyrics) do
		if istable(l) then
			local t0 = tonumber(l.time) or 0
			if elapsed >= t0 and (not activeT0 or t0 >= activeT0) then
				active, activeT0 = l, t0
			end
		end
	end

	if not active then return end

	for _, l in ipairs(lyrics) do
		if istable(l) then
			local t0 = tonumber(l.time) or 0
			if t0 > activeT0 and (not nextT0 or t0 < nextT0) then nextT0 = t0 end
		end
	end

	local dur = math.max(0.01, tonumber(active.duration) or 2.5)
	local holdEnd = activeT0 + dur + 2.5
	if nextT0 and nextT0 < holdEnd then holdEnd = nextT0 end
	if elapsed > holdEnd then return end

	local text, col, mul, xo, yo = HS2_LyricAnim(active, elapsed, th.lyric)

	if text == "" then return end

	local line = HS2_LyricLines[active]

	if not line or line.text ~= text then
		line = HS2_LyricLine(text)
		HS2_LyricLines[active] = line
	end

	-- квант размера: punch/zoom иначе плодят новый CreateFont каждый кадр (лаг)
	local size = math.max(16, math.floor(baseSize * mul / 4 + 0.5) * 4)
	local maxW = ScrW() * 0.92
	local font, m = HS2_LyricMeasure(line, fam, size)

	-- не влезло в 92% ширины экрана — шаг вниз по 4 px и пересчёт ширин
	local steps = 0
	while m.total > maxW and size > 16 and steps < 40 do
		size = math.max(16, size - 4)
		font, m = HS2_LyricMeasure(line, fam, size)
		steps = steps + 1
	end

	-- раскрытие по весу: слово видно, когда накопленный вес его начала <= p * суммарный вес
	-- (+0.05 запаса: первое слово видно сразу, стыки слов не запаздывают)
	local p = math.Clamp((elapsed - activeT0) / dur, 0, 1)
	local revealTo = math.min(1, p + 0.05) * line.totalWeight

	-- центровка по ширине ВСЕЙ строки: слова печатаются слева направо по накопленному x,
	-- поэтому блок стоит на месте и не «ездит» при появлении новых слов
	local x = ScrW() / 2 - m.total / 2 + xo
	local cum = 0

	for i = 1, #line.words do
		if cum > revealTo then break end
		draw.SimpleTextOutlined(line.words[i], font, x, baseY + yo, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 2, outline)
		cum = cum + line.weights[i]
		x = x + (m.words[i] or 0) + m.space
	end
end)

--[[ PROXIMITY VOICE (client): громкость.
     Сервер решает, слышно ли и в 3D ли (см. init.lua). Здесь:
     * до hs2_vc_3d_dist голос 3D — громкость 1, затухание даёт движок;
     * дальше (плоский звук) громкость hs2_vc_far_vol и плавно до 0 к hs2_voice_radius;
     * для живых слушателей — приглушение стенами и водой. ]]

local function HS2_EarPosCl(ply)
	if ply:GetObserverMode() ~= OBS_MODE_NONE then
		local ot = ply:GetObserverTarget()
		if IsValid(ot) then return ot:EyePos() end
	end

	return ply:EyePos()
end

function HS2_UpdateVoiceVolume(listener, talker)
	if not IsValid(listener) or not IsValid(talker) or listener == talker then return end

	if not HS2_ClBool("hs2_vc_enable", true) then
		talker:SetVoiceVolumeScale(1)
		return
	end

	local lSpec = HS2_IsSpectatorCl(listener)
	local tSpec = HS2_IsSpectatorCl(talker)

	if lSpec and tSpec then
		talker:SetVoiceVolumeScale(1)
		return
	end

	-- r16: рация своей команды — ровная громкость на любом расстоянии (чуть тише: «динамик»)
	if talker:GetNWBool("HS2_Radio", false) then
		talker:SetVoiceVolumeScale((not lSpec and listener:Team() == talker:Team()) and 0.85 or 0)
		return
	end

	if not lSpec and tSpec then
		talker:SetVoiceVolumeScale(0)
		return
	end

	local radius = HS2_ClNum("hs2_voice_radius", 2000)
	if radius <= 0 then radius = 2000 end

	local d3 = math.Clamp(HS2_ClNum("hs2_vc_3d_dist", 800), 0, radius)
	local farVol = math.Clamp(HS2_ClNum("hs2_vc_far_vol", 0.4), 0, 1)
	local lPos = HS2_EarPosCl(listener)
	local dist = lPos:Distance(talker:EyePos())

	if dist > radius + 100 then
		talker:SetVoiceVolumeScale(0)
		return
	end

	local spec3D = (not lSpec) or HS2_ClBool("hs2_vc_spec_3d", true)
	local vol

	if dist <= d3 and spec3D then
		vol = 1
	elseif dist <= d3 then
		-- наблюдатель с плоским звуком (hs2_vc_spec_3d 0): громкость сами снижаем от расстояния
		vol = 1 - (1 - farVol) * (dist / math.max(d3, 1))
	else
		local k = math.Clamp((dist - d3) / math.max(radius - d3, 1), 0, 1)
		vol = farVol * (1 - k)
	end

	-- живые: стены и вода глушат голос (наблюдателей не глушим)
	if not lSpec then
		local mute = HS2_ClNum("hs2_vc_mute", 0.35)
		local water = HS2_ClNum("hs2_vc_water", 0.5)

		local tr = util.TraceLine({
			start = lPos,
			endpos = talker:EyePos(),
			filter = function(ent)
				return ent ~= listener and ent ~= talker and not ent:IsPlayer() and not ent:IsNPC() and ent:GetClass() ~= "prop_physics"
			end
		})

		if tr.Hit and (tr.MatType or 0) ~= 71 then
			vol = vol * mute
		end

		if talker:WaterLevel() >= 3 then
			vol = vol * water
		end
	end

	talker:SetVoiceVolumeScale(math.Clamp(vol, 0, 1))
end
