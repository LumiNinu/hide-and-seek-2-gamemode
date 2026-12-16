--[[ HS2 ЗАСТАВКА НАЧАЛА РАУНДА в духе Forsaken
     Все смотрят сцену киллера этого раунда, но по-разному:
       киллер   — «ТЫ — <ИМЯ>»: модель проявляется из силуэта, вспышка, искры, умения, цель;
       выживший — «ВЫЖИВИ»: киллер остаётся тёмным силуэтом, стук сердца, «тебя ищет: <ИМЯ>», совет;
       зритель  — нейтральная сцена киллера.
     Звук — общий CC0-стингер (у киллера «тёмный», у выживших «бездна») + фирменный звук киллера (voice).
     Сервер шлёт HS2_RoundIntro (init.lua) с длительностью и персонажами киллеров -> у всех одинаково.
     Длина — hs2_round_intro_time (сервер, игроки в это время стоят), вид — hs2_intro_style
     (1 = эта заставка, 0 = простая надпись). Игрок может выключить у себя (O-меню → настройки)
     или пропустить пробелом / ЛКМ. ]]

-- оформление под каждого киллера (ключ = id из characters.lua): tag — фраза, bg/accent — цвета,
-- side — сторона модели, voice — фирменный звук киллера из его пака (r16: играет поверх стингера,
-- у выживших тише)
HS2_INTRO_VARIANTS = {
	killer_pumpkin_rabbit = { tag = "Тыквенный сезон открыт", tag_en = "Pumpkin season is open", tag_pt = "Temporada de abóboras aberta", tag_es = "Empieza la temporada de calabazas", bg = Color(38, 16, 6), accent = Color(240, 130, 30), side = 1, voice = "dark/pr/laugh1.mp3" },
	killer_nosey = { tag = "Он слышит каждый твой вдох", tag_en = "He hears every breath you take", tag_pt = "Ele ouve cada respiração sua", tag_es = "Oye cada una de tus respiraciones", bg = Color(12, 20, 24), accent = Color(150, 214, 200), side = -1, voice = "nosey/echolocation.wav" },
	killer_bendy_redrawn = { tag = "Чернила уже на полу", tag_en = "The ink is already on the floor", tag_pt = "A tinta já está no chão", tag_es = "Ya hay tinta en el suelo", bg = Color(22, 15, 8), accent = Color(228, 192, 92), side = 1, voice = "redrawn/bendy/redrawn_inkportalsummon.wav" },
	killer_locust = { tag = "Время повернулось вспять", tag_en = "Time has turned back", tag_pt = "O tempo voltou atrás", tag_es = "El tiempo ha retrocedido", bg = Color(18, 22, 10), accent = Color(172, 204, 72), side = -1, voice = "gentoi/anologhorror/locust/locust_speech1.wav" },
	killer_rachel = { tag = "Не смотри ей в глаза", tag_en = "Don't look into her eyes", tag_pt = "Não olhe nos olhos dela", tag_es = "No la mires a los ojos", bg = Color(24, 10, 30), accent = Color(204, 124, 232), side = 1, voice = "gentoi/anologhorror/rachel/witchkill.wav" },
	killer_bon_withered = { tag = "Он вернулся за остальными", tag_en = "He came back for the rest", tag_pt = "Ele voltou pelos outros", tag_es = "Ha vuelto a por los demás", bg = Color(10, 14, 32), accent = Color(112, 152, 242), side = -1, voice = "gentoi/witheredbon/bonlaughnew.wav" },
	killer_aka_manto = { tag = "Красный плащ или синий?", tag_en = "Red cloak or blue?", tag_pt = "Capa vermelha ou azul?", tag_es = "¿Capa roja o azul?", bg = Color(30, 6, 8), accent = Color(222, 42, 52), side = 1, voice = "slender/aka_manto/laugh.wav" },
	killer_Ao_Oni = { tag = "Он прячется совсем рядом", tag_en = "He's hiding very close", tag_pt = "Ele está se escondendo muito perto", tag_es = "Se esconde muy cerca", bg = Color(8, 10, 38), accent = Color(92, 122, 255), side = -1, voice = "oni/onitransform.wav" },
	killer_Sonic_EXE = { tag = "Хочешь поиграть?", tag_en = "Wanna play?", tag_pt = "Quer brincar?", tag_es = "¿Quieres jugar?", bg = Color(26, 4, 6), accent = Color(232, 32, 42), side = 1, voice = "dark/exe/tooslow.wav" },
	killer_EYX = { tag = "Конец уже написан", tag_en = "The ending is already written", tag_pt = "O final já está escrito", tag_es = "El final ya está escrito", bg = Color(8, 8, 12), accent = Color(236, 236, 240), side = -1, voice = "dark/eyxnew/eyx_laugh.mp3" },
	killer_ignited_bonnie = { tag = "Глаза мигают — он рядом", tag_en = "The eyes flicker — he's close", tag_pt = "Os olhos piscam — ele está perto", tag_es = "Sus ojos parpadean. Está cerca", bg = Color(30, 12, 6), accent = Color(255, 120, 40), side = 1, voice = "gentoi/anologhorror/ignitedones/glitchout.wav" },
	killer_herobrine = { tag = "Белые глаза в тумане", tag_en = "White eyes in the fog", tag_pt = "Olhos brancos na névoa", tag_es = "Ojos blancos en la niebla", bg = Color(12, 22, 23), accent = Color(181, 222, 216), side = -1, voice = "redimated/herobrine/cave1.wav" },
	killer_indoraptor = { tag = "Следы ведут прямо к тебе", tag_en = "The tracks lead straight to you", tag_pt = "Os rastros levam até você", tag_es = "Las huellas llevan hasta ti", bg = Color(27, 21, 14), accent = Color(237, 177, 69), side = 1, voice = "nexus/indoraptor/indosniff.mp3" },
	killer_default = { tag = "Он уже за дверью", tag_en = "He's already behind the door", tag_pt = "Ele já está atrás da porta", tag_es = "Ya está detrás de la puerta", bg = Color(12, 14, 34), accent = Color(120, 160, 245), side = 1, voice = "dark/bon/bonsound1.mp3" },
	killer_michael_myers = { tag = "Тень ждёт за окном", tag_en = "The Shape waits outside", tag_pt = "A Forma espera lá fora", tag_es = "La Forma aguarda fuera", bg = Color(24, 19, 13), accent = Color(224, 196, 159), side = 1, voice = "halloween/breath_in1.wav" },
}
HS2_INTRO_VARIANTS.killer_bon = HS2_INTRO_VARIANTS.killer_default

if SERVER then
	util.AddNetworkString("HS2_RoundIntro")
	local pending
	local function SendRoundIntro(snapshot, recipient)
		net.Start("HS2_RoundIntro")
		net.WriteUInt(snapshot.serial, 32)
		net.WriteFloat(snapshot.started)
		net.WriteFloat(snapshot.ends)
		net.WriteUInt(snapshot.survivors, 8)
		net.WriteUInt(#snapshot.killers, 4)
		for _, entry in ipairs(snapshot.killers) do
			net.WriteEntity(IsValid(entry.ply) and entry.ply or NULL)
			net.WriteString(entry.id)
			net.WriteString(entry.nick)
		end
		if recipient then net.Send(recipient) else net.Broadcast() end
	end

	function HS2.PublishRoundIntro(killers, started, ends, survivors)
		HS2.RoundIntroSerial = (HS2.RoundIntroSerial or 0) + 1
		local snapshot = {serial = HS2.RoundIntroSerial, started = started, ends = ends,
			survivors = math.Clamp(survivors, 0, 255), killers = {}}
		for _, ply in ipairs(killers) do
			if IsValid(ply) and #snapshot.killers < 15 then
				snapshot.killers[#snapshot.killers + 1] = {ply = ply, id = ply.HS2_CharID or "", nick = ply:Nick()}
			end
		end
		pending = snapshot
		SendRoundIntro(snapshot)
	end

	HS2.NetReceive("HS2_RoundIntroRequest", 1, 2, function(_, ply)
		if pending and CurTime() < pending.ends and HS2.GetState() == HS2.State.ACTIVE then SendRoundIntro(pending, ply) end
	end)
	hook.Add("HS2_RoundEnd", "HS2_RoundIntro", function() pending = nil end)
	return
end

local Profiles, DrawScenes = include("hs2_intro_scenes.lua")

local FALLBACK = HS2_INTRO_VARIANTS.killer_default
local PAPER, SHADOW = Color(236, 226, 204), Color(40, 90, 210)
local MINT = Color(150, 222, 190)
local HEART = "player/heartbeat1.wav"

local function Fonts()
	local fam = (HS2_FONT_CFG and HS2_FONT_CFG.family) or "HS2 Pangolin"
	local sh = ScrH()
	surface.CreateFont("HS2_IN_Big", { font = fam, size = math.Clamp(math.floor(sh * 0.105), 44, 140), weight = 800, extended = true })
	surface.CreateFont("HS2_IN_Big2", { font = fam, size = math.Clamp(math.floor(sh * 0.07), 30, 92), weight = 800, extended = true })
	surface.CreateFont("HS2_IN_Tag", { font = fam, size = math.Clamp(math.floor(sh * 0.040), 20, 52), weight = 700, extended = true })
	surface.CreateFont("HS2_IN_Small", { font = fam, size = math.Clamp(math.floor(sh * 0.024), 14, 30), weight = 700, extended = true })
	surface.CreateFont("HS2_IN_Ghost", { font = fam, size = math.Clamp(math.floor(sh * 0.3), 110, 360), weight = 900, extended = true })
end
Fonts()
hook.Add("OnScreenSizeChanged", "HS2_IntroFonts", Fonts)

local IN = {}
HS2_IntroState = IN

local function Ease(x) x = math.Clamp(x, 0, 1) return 1 - (1 - x) ^ 3 end
local function Mix(c, d, k) return Color(Lerp(k, c.r, d.r), Lerp(k, c.g, d.g), Lerp(k, c.b, d.b)) end

local function Clear()
	IN.token = nil
	for _, stage in ipairs(IN.stages or {}) do
		if IsValid(stage.panel) then stage.panel:Remove() end
	end
	-- сердцебиение — через CreateSound, чтобы гасло в конце заставки и при пропуске
	if IN.hb then IN.hb:Stop() end
	for _, track in ipairs(IN.audio or {}) do
		if IsValid(track) then track:Stop() end
	end
	timer.Remove("HS2_IntroVoice1")
	timer.Remove("HS2_IntroVoice2")
	IN.stages, IN.audio, IN.k, IN.hb = nil, nil, nil, nil
end

local function T(ru, en, pt, es) return HS2_TR and HS2_TR(ru, en, pt, es) or ru end

function HS2_IntroFancyEnabled()
	local st = GetConVar("hs2_intro_style")
	local cl = GetConVar("hs2_cl_intro")
	return (not st or st:GetInt() ~= 0) and (not cl or cl:GetBool())
end

local function Snd(path, fallback)
	if path and HS2.Content.FileStatus("sound/" .. path) == "present" then return path end
	if fallback and HS2.Content.FileStatus("sound/" .. fallback) == "present" then return fallback end
end

-- r22: модель персонажа для заставки. Порядок: модель пилла из его таблицы (с учётом «родителя» пилла
-- и options, которые бывают функцией) -> модель из characters.lua -> живая кукла пилла этого игрока.
-- Раньше у части киллеров модель не находилась вовсе. Модель самого игрока / сущности-костюма не берём
-- (так всплывала своя PM).
local function OkModel(m) return isstring(m) and m ~= "" and util.IsValidModel(m) end

local function PillTableModel(name)
	local get = pk_pills and pk_pills.getPillTable
	if not isfunction(get) or not isstring(name) then return nil end
	local ok, pt = pcall(get, name)
	pt = ok and pt or nil
	for _ = 1, 6 do
		if not istable(pt) then return nil end
		local m = pt.model
		if not isstring(m) then
			local opts = pt.options
			if isfunction(opts) then
				local ok2, res = pcall(opts)
				opts = ok2 and res or nil
			end
			if istable(opts) and istable(opts[1]) then m = opts[1].model end
		end
		if OkModel(m) then return m end
		if not isstring(pt.parent) then return nil end
		ok, pt = pcall(get, pt.parent)
		pt = ok and pt or nil
	end
	return nil
end

local function CharModel(char, kp)
	local m = char and PillTableModel(char.pill)
	if m then return m end
	if char and OkModel(char.model) then return char.model end
	if IsValid(kp) then
		local pill = (HS2.GetPillEnt and HS2.GetPillEnt(kp)) or kp.pk_pill_ent
		local pup = IsValid(pill) and isfunction(pill.GetPuppet) and pill:GetPuppet() or nil
		if IsValid(pup) and OkModel(pup:GetModel()) then return pup:GetModel() end
	end
	return nil
end

-- r22: рамка модели по хитбоксам (они плотно облегают меш); нет хитбоксов — по костям с запасом;
-- совсем ничего — render bounds (у многих моделей они раздуты — из-за этого персонаж был крошечным)
local function IntroBox(ent)
	if ent.InvalidateBoneCache then ent:InvalidateBoneCache() end
	ent:SetupBones()
	local mn = Vector(math.huge, math.huge, math.huge)
	local mx = Vector(-math.huge, -math.huge, -math.huge)
	local n = 0
	local function Add(p)
		n = n + 1
		mn.x, mn.y, mn.z = math.min(mn.x, p.x), math.min(mn.y, p.y), math.min(mn.z, p.z)
		mx.x, mx.y, mx.z = math.max(mx.x, p.x), math.max(mx.y, p.y), math.max(mx.z, p.z)
	end
	local set = (ent.GetHitboxSet and ent:GetHitboxSet()) or 0
	local cnt = (ent.GetHitBoxCount and ent:GetHitBoxCount(set)) or 0
	local a0 = Angle(0, 0, 0)
	for i = 0, cnt - 1 do
		local bone = ent:GetHitBoxBone(i, set)
		local bmn, bmx = ent:GetHitBoxBounds(i, set)
		local m = bone and bone >= 0 and ent:GetBoneMatrix(bone)
		if m and bmn and bmx then
			local pos, ang = m:GetTranslation(), m:GetAngles()
			for c = 0, 7 do
				local v = Vector(c % 2 == 0 and bmn.x or bmx.x, math.floor(c / 2) % 2 == 0 and bmn.y or bmx.y, c < 4 and bmn.z or bmx.z)
				Add((LocalToWorld(v, a0, pos, ang)))
			end
		end
	end
	if n < 8 then
		n = 0
		mn = Vector(math.huge, math.huge, math.huge)
		mx = Vector(-math.huge, -math.huge, -math.huge)
		for b = 0, (ent:GetBoneCount() or 0) - 1 do
			local m = ent:GetBoneMatrix(b)
			if m then Add(m:GetTranslation()) end
		end
		if n >= 2 then
			local pad = (mx - mn) * 0.12 + Vector(3, 3, 3)
			mn, mx = mn - pad, mx + pad
		end
	end
	if n < 2 or mx.z - mn.z < 4 then return ent:GetRenderBounds() end
	return mn, mx
end

local function MakeModel(mdl, v, profile, side, wide, surv)
	local mp = vgui.Create("DModelPanel")
	if not IsValid(mp) then return end
	mp:SetPaintedManually(true)
	mp:SetMouseInputEnabled(false)
	mp:SetSize(math.floor(ScrW() * wide), ScrH())
	mp:SetPos(side > 0 and ScrW() - mp:GetWide() or 0, 0)
	mp:SetModel(mdl)
	local ent = mp.Entity
	if not IsValid(ent) then mp:Remove() return end
	do
		ent:SetModelScale(1, 0)
		mp.hs2Seq = HS2_PreviewIdle and HS2_PreviewIdle(ent, profile.sequence) or -1
		ent:SetPlaybackRate(0)
		-- r22: габариты по хитбоксам в позе ожидания; вписываем по высоте и ширине кадра (глубина почти
		-- не важна — камера смотрит спереди), чтобы и мелкие, и огромные модели были одного роста
		local mn, mx = IntroBox(ent)
		local fit = math.max(mx.z - mn.z, (mx.y - mn.y) * 0.85, (mx.x - mn.x) * 0.5, 12)
		local displayScale = math.Clamp(160 / fit, 0.02, 60)
		ent:SetModelScale(displayScale, 0)
		ent:SetupBones()
		mp.hs2Ctr = ((mn + mx) * 0.5 + Vector(0, 0, (mx.z - mn.z) * 0.12)) * displayScale
		mp.hs2Size = 160
		local ac = v.accent
		mp:SetAmbientLight(Color(ac.r * 0.25, ac.g * 0.25, ac.b * 0.25))
		mp:SetDirectionalLight(BOX_FRONT, surv and Color(95, 110, 125) or Color(255, 245, 230))
		mp:SetDirectionalLight(BOX_TOP, ac)
		-- контровой свет сзади-сбоку: у киллера ярче, у выживших — только контур
		mp:SetDirectionalLight(side > 0 and BOX_LEFT or BOX_RIGHT, Color(math.min(255, ac.r * 1.3), math.min(255, ac.g * 1.3), math.min(255, ac.b * 1.3)))
		mp:SetDirectionalLight(BOX_BACK, ac)
	end
	mp:SetFOV(30)
	mp.LayoutEntity = function(s, e)
		if not IsValid(e) or not HS2_Intro then return end
		local progress = math.Clamp((CurTime() - HS2_Intro.start) / HS2_Intro.dur, 0, 1)
		local beat = Ease((progress - profile.reveal) / 0.48)
		local d = s.hs2Size or 72
		local ctr = s.hs2Ctr or Vector(0, 0, 40)
		local angle = math.rad((profile.yaw + profile.orbit * beat) * side)
		local distance = d * (2.24 - profile.push * beat)
		s:SetLookAt(ctr)
		s:SetCamPos(ctr + Vector(math.cos(angle) * distance, math.sin(angle) * distance, d * (0.12 + profile.lift * (1 - beat))))
		e:SetAngles(Angle(0, 8 * side * (1 - beat), 0))
		if s.hs2Seq >= 0 then e:SetCycle(math.min(0.999, math.max(0, progress - profile.reveal * 0.45) * profile.rate)) end
	end
	mp.PreDrawModel = function()
		if not HS2_Intro then return end
		local p = (CurTime() - HS2_Intro.start) / HS2_Intro.dur
		local reveal = Ease((p - profile.reveal) / 0.22)
		if surv then
			-- r22: силуэт для выживших светлее — почти чёрная модель терялась на тёмном фоне («модели нет»)
			local k = 0.07 + 0.22 * reveal
			local ac = v.accent
			render.SetColorModulation(k + ac.r / 255 * 0.18, k + ac.g / 255 * 0.18, k + ac.b / 255 * 0.18)
		else
			local k = 0.08 + 0.92 * reveal
			render.SetColorModulation(k, k, k)
		end
	end
	mp.PostDrawModel = function() render.SetColorModulation(1, 1, 1) end
	return mp
end

local function PlayCue(path, volume, at)
	if not path then return end
	local token = IN.token
	sound.PlayFile("sound/" .. path, "noplay noblock", function(channel)
		if not IsValid(channel) then return end
		if IN.token ~= token or not HS2_Intro or CurTime() >= HS2_Intro.ends then channel:Stop() return end
		local offset = math.max(0, CurTime() - at)
		local length = channel:GetLength()
		if length > 0 and offset >= length then channel:Stop() return end
		if offset > 0 then channel:SetTime(offset) end
		local mixer = HS2_Vol and HS2_Vol("fx") or 1
		channel:SetVolume(math.Clamp(volume * mixer, 0, 1))
		channel:Play()
		IN.audio[#IN.audio + 1] = channel
	end)
end

function HS2_IntroStart(killers, dur)
	Clear()
	if not HS2_Intro or not HS2_IntroFancyEnabled() or #killers == 0 then return end
	local token = {}
	IN.token, IN.stages, IN.audio = token, {}, {}
	local me = LocalPlayer()
	local mine = killers[1]
	IN.mode = "surv"
	for _, entry in ipairs(killers) do
		if IsValid(me) and entry.ply == me then IN.mode, mine = "killer", entry break end
	end
	if IN.mode ~= "killer" and IsValid(me) and me:Team() == TEAM_SPECTATOR then IN.mode = "watch" end

	local char, key = HS2_FindCharacter(mine.id)
	local v = HS2_INTRO_VARIANTS[key] or FALLBACK
	IN.k, IN.key = v, key
	IN.title = HS2_Upper(char and HS2_CharName(char) or T("Киллер", "Killer"))
	IN.nick = mine.nick or ""
	IN.surv = HS2_Intro.survivors or 0
	IN.abil, IN.extra = {}, {}
	for _, ability in ipairs((char and char.abilities) or {}) do
		if (isstring(ability) or (istable(ability) and ability.name)) and #IN.abil < 3 then
			IN.abil[#IN.abil + 1] = (HS2_AbilityText(ability))
		end
	end
	for _, entry in ipairs(killers) do
		if entry ~= mine then
			local other = HS2_FindCharacter(entry.id)
			IN.extra[#IN.extra + 1] = (other and HS2_CharName(other) or T("Киллер", "Killer"))
		end
	end

	local surv = IN.mode == "surv"
	local started = HS2_Intro.start
	local sting = IN.mode == "killer" and "hs2/intro/sting_dark.ogg" or "hs2/intro/sting_abyss.ogg"
	PlayCue(Snd(sting), 0.53, started)
	if dur >= 1.5 and surv and IsValid(me) and Snd(HEART) then
		IN.hb = CreateSound(me, HEART)
		if IN.hb then
			IN.hb:SetSoundLevel(0)
			IN.hb:PlayEx(0.38 * (HS2_Vol and HS2_Vol("fx") or 1), 100)
		end
	end

	IN.double = #killers > 1
	local wide = IN.double and 0.38 or 0.55
	for i = 1, math.min(2, #killers) do
		local entry = killers[i]
		local stageChar, stageKey = HS2_FindCharacter(entry.id)
		local palette = HS2_INTRO_VARIANTS[stageKey] or FALLBACK
		local profile = Profiles[stageKey] or Profiles.killer_default
		local side = IN.double and (i == 1 and -1 or 1) or palette.side
		local stage = {profile = profile, palette = palette, side = side}
		IN.stages[i] = stage
		local mdl = CharModel(stageChar, entry.ply)
		if mdl and dur >= 0.35 then stage.panel = MakeModel(mdl, palette, profile, side, wide, surv) end

		local cue = Snd(palette.voice, profile.fallback)
		local at = started + dur * math.min(0.78, profile.reveal + (i - 1) * 0.32)
		if cue then
			local function Cue()
				if IN.token ~= token then return end
				PlayCue(cue, surv and 0.48 or 0.72, at)
			end
			local delay = at - CurTime()
			if delay > 0 then timer.Create("HS2_IntroVoice" .. i, delay, 1, Cue) else Cue() end
		end
	end
end

function HS2_IntroStop()
	Clear()
end

-- пропуск у себя: заставка гаснет, HUD сразу выезжает
function HS2_IntroSkip()
	HS2_Intro = nil
	HS2_HUDAnimStart = CurTime()
	HS2_IntroStop()
end

local introSerial = 0
net.Receive("HS2_RoundIntro", function()
	local serial, started, ends = net.ReadUInt(32), net.ReadFloat(), net.ReadFloat()
	local survivors = net.ReadUInt(8)
	local killers, names = {}, {}
	for i = 1, net.ReadUInt(4) do
		local entry = {ply = net.ReadEntity(), id = net.ReadString(), nick = net.ReadString()}
		killers[i], names[i] = entry, entry.nick
	end
	if serial <= introSerial then return end
	introSerial = serial
	HS2_IntroSkip()

	local cv = GetConVar("hs2_cl_chatclear")
	if cv and cv:GetBool() and CustomChat and IsValid(CustomChat.frame) and isfunction(CustomChat.frame.ClearEverything) then
		CustomChat.frame:ClearEverything()
	end
	local now = CurTime()
	local enabled = GetConVar("hs2_cl_intro")
	if ends <= now or ends <= started or (enabled and not enabled:GetBool()) then return end
	HS2_Intro = {start = started, ends = ends, names = names, dur = ends - started, survivors = survivors}
	HS2_HUDAnimStart = ends
	HS2_IntroStart(killers, HS2_Intro.dur)
end)

hook.Add("InitPostEntity", "HS2_RoundIntroRequest", function()
	net.Start("HS2_RoundIntroRequest")
	net.SendToServer()
end)

hook.Add("Think", "HS2_RoundIntroLifetime", function()
	local intro = HS2_Intro
	if not intro then return end
	if CurTime() >= intro.ends then HS2_Intro = nil Clear() return end
	local active = GetGlobalInt("HS2_State", 0) == HS2.State.ACTIVE
	local me = LocalPlayer()
	if (intro.active and not active) or (intro.alive and IsValid(me) and not me:Alive()) then HS2_IntroSkip() return end
	intro.active = intro.active or active
	intro.alive = intro.alive or (IsValid(me) and me:Alive())
end)

hook.Add("ShutDown", "HS2_RoundIntroLifetime", Clear)

-- затемнение по краям ступенями (без текстур)
local function Vignette(W, H, a, col)
	for i = 0, 7 do
		local k = (8 - i) / 8
		local bw, bh = W * 0.025 * (i + 1), H * 0.03 * (i + 1)
		surface.SetDrawColor(col.r, col.g, col.b, 26 * k * a)
		surface.DrawRect(0, 0, bw, H)
		surface.DrawRect(W - bw, 0, bw, H)
		surface.DrawRect(0, 0, W, bh)
		surface.DrawRect(0, H - bh, W, bh)
	end
end

-- овал для свечения (кэш по размеру)
local OVAL = {}
local function Oval(cx, cy, rx, ry)
	local key = math.floor(cx) .. ":" .. math.floor(cy) .. ":" .. math.floor(rx) .. ":" .. math.floor(ry)
	if OVAL[key] then return OVAL[key] end
	local pts = {}
	for i = 0, 31 do
		local ang = i / 32 * math.pi * 2
		pts[#pts + 1] = { x = cx + math.cos(ang) * rx, y = cy + math.sin(ang) * ry }
	end
	OVAL[key] = pts
	return pts
end

local function Typed(text, t0, t)
	local n = math.floor(math.max(0, t - t0) * 24)
	if n <= 0 then return nil end
	local len = utf8.len(text) or #text
	if n >= len then return text end
	return string.sub(text, 1, (utf8.offset(text, n + 1) or (#text + 1)) - 1)
end

-- рисует заставку; false -> пусть рисуется простая (cl_init)
function HS2_IntroFancy(t, dur)
	local v = IN.k
	if not v then return false end
	if dur <= 0 or t < 0 then return false end
	t = math.Clamp(t / dur, 0, 1) * 4.5
	dur = 4.5
	local W, H = ScrW(), ScrH()
	local surv = IN.mode == "surv"
	local isK = IN.mode == "killer"
	local fadeOut = Ease((dur - t) / 0.45)
	local a = Ease(t / 0.25) * fadeOut
	local ac = v.accent
	-- выжившим — холодный фон с оттенком киллера, ui-цвет мятный
	local bg = surv and Mix(v.bg, Color(8, 22, 26), 0.55) or v.bg
	local ui = surv and MINT or ac

	draw.NoTexture()
	surface.SetDrawColor(bg.r, bg.g, bg.b, 255 * a)
	surface.DrawRect(0, 0, W, H)

	-- огромное «призрачное» имя на фоне медленно едет
	surface.SetFont("HS2_IN_Ghost")
	local dbl = IN.double
	local gt = dbl and T("ДВОЙНАЯ УГРОЗА", "DOUBLE TROUBLE") or (surv and T("ВЫЖИВИ", "SURVIVE") or IN.title)
	local gw = surface.GetTextSize(gt)
	local gx = (v.side > 0 and W * 0.9 - t * 26 or W * 0.1 + t * 26) - gw / 2
	draw.SimpleText(gt, "HS2_IN_Ghost", gx, H * 0.5, Color(ui.r, ui.g, ui.b, 16 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	-- рваные полосы-«разрезы»
	for i = 1, 3 do
		local yy = H * (i == 1 and 0.28 or i == 2 and 0.62 or 0.18)
		local hh = H * (i == 1 and 0.16 or i == 2 and 0.05 or 0.025)
		local off = (1 - Ease((t - 0.15 * i) / 0.5)) * W * 1.1
		local c = i == 3 and ui or ac
		surface.SetDrawColor(c.r * 0.55, c.g * 0.55, c.b * 0.55, (i == 1 and 120 or 90) * a)
		surface.DrawPoly(HS2_HandPoly(v.side > 0 and -off or off, yy, W, hh, 900 + i, 6))
	end

	local progress = math.Clamp(t / dur, 0, 1)
	for _, stage in ipairs(IN.stages) do
		local x = dbl and (stage.side < 0 and W * 0.19 or W * 0.81) or (stage.side < 0 and W * 0.28 or W * 0.72)
		local colour = stage.palette.accent
		local sceneAlpha = a * (0.50 + 0.50 * Ease(progress / 0.25))
		local size = math.min(H * (dbl and 0.5 or 0.67), W * (dbl and 0.27 or 0.41))
		for i = 1, 4 do
			surface.SetDrawColor(colour.r, colour.g, colour.b, 8 * sceneAlpha)
			surface.DrawPoly(Oval(x, H * 0.50, size * (0.22 + i * 0.08), size * (0.26 + i * 0.095)))
		end
		DrawScenes[stage.profile.cue](x, H * 0.46, size, progress, colour, sceneAlpha)
	end

	for _, stage in ipairs(IN.stages) do
		if IsValid(stage.panel) then
			stage.panel:SetAlpha(255 * a)
			stage.panel:PaintManual()
		end
	end

	-- Виньетка оставляет характер заставки без мельтешения строчек поверх модели.
	local beat = surv and math.max(0, math.sin(t * 7.5)) ^ 4 or 0
	Vignette(W, H, a * (1 + beat * 0.8), surv and Color(70 * beat, 0, 0) or Color(0, 0, 0))

	-- кинорамка
	local bar = H * 0.095 * Ease(t / 0.4)
	surface.SetDrawColor(0, 0, 0, 255 * fadeOut)
	surface.DrawRect(0, 0, W, bar)
	surface.DrawRect(0, H - bar, W, bar)

	-- The local profile dictates when the reveal can light the frame.
	local reveal = (Profiles[IN.key] or Profiles.killer_default).reveal * dur
	if t > reveal and t < reveal + 0.32 then
		local f = 1 - (t - reveal) / 0.32
		local c = surv and Color(200, 230, 255) or Color(255, 250, 240)
		surface.SetDrawColor(c.r, c.g, c.b, (isK and 150 or 80) * f * f * fadeOut)
		surface.DrawRect(0, 0, W, H)
	end

	-- «ВЫЖИВИ» садится ближе к центру (модель — сбоку)
	local tx = dbl and W * 0.34 or (v.side > 0 and (surv and W * 0.2 or W * 0.08) or (surv and W * 0.44 or W * 0.5))
	local ty = H * 0.36
	if t > 0.85 then
		local k = Ease((t - 0.85) / 0.22)
		local sc = Lerp(k, 1.7, 1)
		local shake = (1 - Ease((t - 1.07) / 0.35)) * (isK and 12 or 9)
		local ox, oy = math.Rand(-shake, shake), math.Rand(-shake, shake)
		local title = (dbl and surv) and T("ДВОЙНАЯ УГРОЗА", "DOUBLE TROUBLE") or (surv and T("ВЫЖИВИ", "SURVIVE") or IN.title)
		local font = "HS2_IN_Big"
		surface.SetFont(font)
		local tw, th = surface.GetTextSize(title)
		if tw > W * (dbl and 0.32 or 0.42) then
			font = "HS2_IN_Big2"
			surface.SetFont(font)
			tw, th = surface.GetTextSize(title)
		end
		local m = Matrix()
		m:Translate(Vector(tx + tw / 2 + ox, ty + oy, 0))
		m:Scale(Vector(sc, sc, 1))
		m:Translate(Vector(-(tx + tw / 2), -ty, 0))
		cam.PushModelMatrix(m, true)
		local pa = 255 * k * fadeOut
		HS2_PastelPlate(tx - 22, ty - th / 2 - 10, tw + 44, th + 20, ui, pa, 911)
		draw.SimpleText(title, font, tx, ty, Color(14, 12, 18, pa), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		cam.PopModelMatrix()

		local label = (dbl and isK) and T("ВАС ДВОЕ — ДВОЙНАЯ УГРОЗА", "THERE ARE TWO OF YOU — DOUBLE TROUBLE") or isK and T("ТЫ — КИЛЛЕР", "YOU ARE THE KILLER") or surv and T("ТЫ — ВЫЖИВШИЙ", "YOU ARE A SURVIVOR") or T("КИЛЛЕР", "KILLER")
		draw.SimpleTextOutlined(label, "HS2_IN_Small", tx, ty - th / 2 - 26, Color(PAPER.r, PAPER.g, PAPER.b, pa), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM, 1, Color(0, 0, 0, pa))

		local ly = ty + th / 2 + 30
		if surv then
			-- кто ищет: имя киллера в его цвете, ниже его фраза
			local hunt = Typed(dbl and (T("Киллеры: ", "Killers: ") .. IN.title .. " + " .. (IN.extra[1] or "?")) or (T("Киллер: ", "Killer: ") .. IN.title), 1.3, t)
			if hunt then
				draw.SimpleTextOutlined(hunt, "HS2_IN_Tag", tx + 4, ly, Color(ac.r, ac.g, ac.b, 255 * fadeOut), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 2, Color(0, 0, 0, 220 * fadeOut))
			end
			ly = ly + H * 0.06
			local tag = Typed("«" .. T(v.tag or "", v.tag_en or v.tag or "", v.tag_pt, v.tag_es) .. "»", 2.0, t)
			if tag then
				draw.SimpleTextOutlined(tag, "HS2_IN_Small", tx + 6, ly, Color(PAPER.r, PAPER.g, PAPER.b, 210 * fadeOut), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, Color(SHADOW.r, SHADOW.g, SHADOW.b, 200 * fadeOut))
			end
			ly = ly + H * 0.055
			if t > 2.2 then
				HS2_PastelChip(T("Прячься и не попадайся — продержись до конца таймера", "Hide and stay unseen — survive until the timer ends"), "HS2_IN_Small", tx, ly, HS2_PASTEL.mint or MINT, 235 * fadeOut, 0, 921)
				ly = ly + H * 0.05
			end
			for i, e in ipairs(IN.extra) do
				if t > 2.35 + i * 0.15 then
					HS2_PastelChip(T("+ ещё киллер: ", "+ another killer: ") .. e, "HS2_IN_Small", tx, ly, HS2_PASTEL.pink, 235 * fadeOut, 0, 922 + i)
					ly = ly + H * 0.05
				end
			end
		else
			local tag = Typed(T(v.tag or "", v.tag_en or v.tag or "", v.tag_pt, v.tag_es), 1.35, t)
			if tag then
				draw.SimpleTextOutlined(tag, "HS2_IN_Tag", tx + 4, ly, Color(PAPER.r, PAPER.g, PAPER.b, 255 * fadeOut), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 2, Color(SHADOW.r, SHADOW.g, SHADOW.b, 200 * fadeOut))
			end
			ly = ly + H * 0.07
			if isK then
				-- умения персонажа и цель
				local cx = tx
				for i, ab in ipairs(IN.abil) do
					if t > 1.6 + i * 0.12 then
						surface.SetFont("HS2_IN_Small")
						local aw = surface.GetTextSize(ab)
						HS2_PastelChip(ab, "HS2_IN_Small", cx, ly, HS2_PASTEL.butter or PAPER, 235 * fadeOut, 0, 940 + i)
						cx = cx + aw + 40
					end
				end
				if #IN.abil > 0 then ly = ly + H * 0.05 end
				if t > 2.0 then
					HS2_PastelChip(string.format(T("Цель: найди и поймай выживших (%d)", "Goal: find and catch the survivors (%d)"), IN.surv), "HS2_IN_Small", tx, ly, HS2_PASTEL.pink, 235 * fadeOut, 0, 913)
					ly = ly + H * 0.05
				end
			elseif IN.nick ~= "" and t > 1.6 then
				HS2_PastelChip(T("играет: ", "played by: ") .. IN.nick, "HS2_IN_Small", tx, ly, HS2_PASTEL.paper, 235 * fadeOut, 0, 913)
				ly = ly + H * 0.05
			end
			for i, e in ipairs(IN.extra) do
				if t > 2.1 + i * 0.15 then
					HS2_PastelChip((isK and T("напарник: ", "partner: ") or "+ ") .. e, "HS2_IN_Small", tx, ly, HS2_PASTEL.pink, 235 * fadeOut, 0, 914 + i)
					ly = ly + H * 0.05
				end
			end
		end
	end

	-- низ: сколько выживших, подсказка пропуска, полоска времени
	local n = team.NumPlayers(TEAM_HS_SURVIVOR)
	if n <= 0 then n = IN.surv or 0 end
	draw.SimpleText(string.format(T("Выживших: %d     ·     пробел / ЛКМ — пропустить", "Survivors: %d     ·     space / LMB — skip"), n), "HS2_IN_Small", W / 2, H - bar / 2, Color(PAPER.r, PAPER.g, PAPER.b, 200 * fadeOut), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	surface.SetDrawColor(ui.r, ui.g, ui.b, 220 * fadeOut)
	surface.DrawRect(0, H - bar, W * math.Clamp(t / dur, 0, 1), 3)

	-- последние 0.45 с — уход в чёрное, HUD выезжает уже из темноты
	if fadeOut < 1 then
		surface.SetDrawColor(0, 0, 0, 255 * (1 - fadeOut) * math.Clamp((dur - t) / 0.2, 0, 1))
		surface.DrawRect(0, 0, W, H)
	end
	return true
end

-- пропуск: пробел / ЛКМ (только у себя; движение сервер всё равно держит до конца заставки)
hook.Add("PlayerBindPress", "HS2_IntroSkip", function(_, bind, pressed)
	if not pressed or not HS2_Intro then return end
	if bind == "+jump" or bind == "+attack" then HS2_IntroSkip() return true end
end)

--[[ ЭКРАН ИТОГА РАУНДА (как в Forsaken): победа киллера / победа выживших / частичная победа,
     отдельные надписи для LMS и двойной угрозы. Сервер шлёт HS2_RoundOutcome каждому (init.lua EndRound). ]]
local OUT = {}
local OUTRO_LEN = 4.5
local OUT_STYLE = {
	killer = { bg = Color(34, 6, 10), ac = Color(232, 52, 60) },
	survivor = { bg = Color(6, 26, 22), ac = Color(120, 230, 170) },
	partial = { bg = Color(28, 24, 8), ac = Color(242, 208, 102) },
}

net.Receive("HS2_RoundOutcome", function()
	OUT.outcome = net.ReadString()
	OUT.lms = net.ReadBool()
	OUT.double = net.ReadBool()
	OUT.mine = net.ReadString()
	OUT.names = net.ReadTable() or {}
	OUT.start = RealTime()
	OUT.sparks = {}
	for i = 1, 36 do
		OUT.sparks[i] = { x = math.Rand(0, 1), y = math.Rand(0, 1), s = math.Rand(2, 5), sp = math.Rand(0.03, 0.12), ph = math.Rand(0, 6.28) }
	end
	local sting = OUT.outcome == "killer" and "hs2/intro/sting_dark.ogg" or "hs2/intro/sting_abyss.ogg"
	if file.Exists("sound/" .. sting, "GAME") then surface.PlaySound(sting) end
end)

local function OutroTitle()
	local o = OUT.outcome
	if o == "killer" then
		if OUT.lms then return T("ПОСЛЕДНИЙ ПАЛ", "THE LAST ONE FELL") end
		return OUT.double and T("КИЛЛЕРЫ ПОБЕДИЛИ", "KILLERS WIN") or T("КИЛЛЕР ПОБЕДИЛ", "KILLER WINS")
	elseif o == "survivor" then
		if OUT.lms then return T("ПОСЛЕДНИЙ ВЫЖИЛ!", "THE LAST ONE SURVIVED!") end
		return T("ВЫЖИВШИЕ ПОБЕДИЛИ", "SURVIVORS WIN")
	end
	return T("ЧАСТИЧНАЯ ПОБЕДА", "PARTIAL VICTORY")
end

local function OutroSub()
	local o = OUT.outcome
	if o == "killer" then
		return OUT.double and T("Двойная угроза поймала всех", "Double Trouble caught everyone") or T("Никто не выбрался", "Nobody made it out")
	elseif o == "survivor" then
		return OUT.lms and T("Один против всех — и выстоял", "One against all — and still standing") or T("Таймер истёк — выжившие продержались", "Time ran out — the survivors held on")
	end
	return T("Выжили не все — награда делится", "Not everyone made it — rewards are shared")
end

local MINE = {
	win = { "Ты победил!", "You won!" },
	lose = { "Ты проиграл — утешительная награда", "You lost — consolation reward" },
	partial = { "Ничья — половина награды", "Draw — half the reward" },
}

hook.Add("HUDPaint", "HS2_Outro", function()
	if not OUT.start then return end
	local t = RealTime() - OUT.start
	if t > OUTRO_LEN then OUT.start = nil return end
	local st = OUT_STYLE[OUT.outcome] or OUT_STYLE.partial
	local W, H = ScrW(), ScrH()
	local fade = math.Clamp(t / 0.3, 0, 1) * math.Clamp((OUTRO_LEN - t) / 0.5, 0, 1)
	local bg, ac = st.bg, st.ac
	draw.NoTexture()
	surface.SetDrawColor(bg.r, bg.g, bg.b, 225 * fade)
	surface.DrawRect(0, 0, W, H)
	for i = 1, 3 do
		local yy = H * (i == 1 and 0.3 or i == 2 and 0.6 or 0.2)
		local hh = H * (i == 1 and 0.17 or i == 2 and 0.05 or 0.025)
		local off = (1 - Ease((t - 0.1 * i) / 0.45)) * W * 1.1
		surface.SetDrawColor(ac.r * 0.5, ac.g * 0.5, ac.b * 0.5, (i == 1 and 130 or 90) * fade)
		surface.DrawPoly(HS2_HandPoly(i == 2 and off or -off, yy, W, hh, 960 + i, 6))
	end
	for _, p in ipairs(OUT.sparks or {}) do
		local px = p.x * W + math.sin(t * 1.3 + p.ph) * 12
		local py = ((p.y - t * p.sp) % 1) * H
		surface.SetDrawColor(ac.r, ac.g, ac.b, 120 * (0.5 + 0.5 * math.sin(t * 8 + p.ph * 3)) * fade)
		surface.DrawRect(px, py, p.s, p.s)
	end
	Vignette(W, H, fade, Color(0, 0, 0))

	local title = OutroTitle()
	local font = "HS2_IN_Big"
	surface.SetFont(font)
	local tw, th = surface.GetTextSize(title)
	if tw > W * 0.8 then font = "HS2_IN_Big2" surface.SetFont(font) tw, th = surface.GetTextSize(title) end
	local k = Ease((t - 0.25) / 0.25)
	local sc = Lerp(k, 1.6, 1)
	local shake = (1 - Ease((t - 0.5) / 0.35)) * 10
	local cx, cy = W / 2, H * 0.37
	local m = Matrix()
	m:Translate(Vector(cx + math.Rand(-shake, shake), cy + math.Rand(-shake, shake), 0))
	m:Scale(Vector(sc, sc, 1))
	m:Translate(Vector(-cx, -cy, 0))
	cam.PushModelMatrix(m, true)
	local pa = 255 * k * fade
	HS2_PastelPlate(cx - tw / 2 - 24, cy - th / 2 - 10, tw + 48, th + 20, ac, pa, 971)
	draw.SimpleText(title, font, cx, cy, Color(14, 12, 18, pa), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.PopModelMatrix()

	local ly = cy + th / 2 + 28
	local sub = Typed(OutroSub(), 0.7, t)
	if sub then
		draw.SimpleTextOutlined(sub, "HS2_IN_Tag", cx, ly, Color(PAPER.r, PAPER.g, PAPER.b, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 2, Color(SHADOW.r, SHADOW.g, SHADOW.b, 200 * fade))
	end
	ly = ly + H * 0.07
	if t > 1.3 and #OUT.names > 0 then
		local label = OUT.outcome == "killer" and T("Победили: ", "Winners: ") or T("Выжили: ", "Survived: ")
		HS2_PastelChip(label .. table.concat(OUT.names, ", ", 1, math.min(#OUT.names, 6)), "HS2_IN_Small", cx, ly, ac, 235 * fade, 1, 975)
		ly = ly + H * 0.055
	end
	local mine = MINE[OUT.mine or ""]
	if mine and t > 1.7 then
		HS2_PastelChip(T(mine[1], mine[2]), "HS2_IN_Small", cx, ly, OUT.mine == "win" and HS2_PASTEL.mint or (OUT.mine == "lose" and HS2_PASTEL.pink or HS2_PASTEL.butter), 235 * fade, 1, 976)
	end
	local bar = H * 0.08 * Ease(t / 0.35) * fade
	surface.SetDrawColor(0, 0, 0, 255 * fade)
	surface.DrawRect(0, 0, W, bar)
	surface.DrawRect(0, H - bar, W, bar)
end)
