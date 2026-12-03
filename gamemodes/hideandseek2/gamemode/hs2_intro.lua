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

if SERVER then return end

-- оформление под каждого киллера (ключ = id из characters.lua): tag — фраза, bg/accent — цвета,
-- side — сторона модели, voice — фирменный звук киллера из его пака (r16: играет поверх стингера,
-- у выживших тише)
HS2_INTRO_VARIANTS = {
	killer_pumpkin_rabbit = { tag = "Тыквенный сезон открыт", tag_en = "Pumpkin season is open", tag_pt = "Temporada de abóboras aberta", bg = Color(38, 16, 6), accent = Color(240, 130, 30), side = 1, voice = "dark/pr/laugh1.mp3" },
	killer_nosey = { tag = "Он слышит каждый твой вдох", tag_en = "He hears every breath you take", tag_pt = "Ele ouve cada respiração sua", bg = Color(12, 20, 24), accent = Color(150, 214, 200), side = -1, voice = "nosey/echolocation.wav" },
	killer_bendy_redrawn = { tag = "Чернила уже на полу", tag_en = "The ink is already on the floor", tag_pt = "A tinta já está no chão", bg = Color(22, 15, 8), accent = Color(228, 192, 92), side = 1, voice = "redrawn/bendy/redrawn_inkportalsummon.wav" },
	killer_locust = { tag = "Время повернулось вспять", tag_en = "Time has turned back", tag_pt = "O tempo virou de costas", bg = Color(18, 22, 10), accent = Color(172, 204, 72), side = -1, voice = "gentoi/anologhorror/locust/locust_speech1.wav" },
	killer_rachel = { tag = "Не смотри ей в глаза", tag_en = "Don't look into her eyes", tag_pt = "Não olhe nos olhos dela", bg = Color(24, 10, 30), accent = Color(204, 124, 232), side = 1, voice = "gentoi/anologhorror/rachel/witchkill.wav" },
	killer_bon_withered = { tag = "Он вернулся за остальными", tag_en = "He came back for the rest", tag_pt = "Ele voltou pelos outros", bg = Color(10, 14, 32), accent = Color(112, 152, 242), side = -1, voice = "gentoi/witheredbon/bonlaughnew.wav" },
	killer_aka_manto = { tag = "Красный плащ или синий?", tag_en = "Red cloak or blue?", tag_pt = "Capa vermelha ou azul?", bg = Color(30, 6, 8), accent = Color(222, 42, 52), side = 1, voice = "slender/aka_manto/laugh.wav" },
	killer_Ao_Oni = { tag = "Он прячется совсем рядом", tag_en = "He's hiding very close", tag_pt = "Ele está se escondendo muito perto", bg = Color(8, 10, 38), accent = Color(92, 122, 255), side = -1, voice = "oni/onitransform.wav" },
	killer_Sonic_EXE = { tag = "Хочешь поиграть?", tag_en = "Wanna play?", tag_pt = "Quer brincar?", bg = Color(26, 4, 6), accent = Color(232, 32, 42), side = 1, voice = "dark/exe/tooslow.wav" },
	killer_EYX = { tag = "Конец уже написан", tag_en = "The ending is already written", tag_pt = "O final já está escrito", bg = Color(8, 8, 12), accent = Color(236, 236, 240), side = -1, voice = "dark/eyxnew/eyx_laugh.mp3" },
	killer_ignited_bonnie = { tag = "Глаза мигают — он рядом", tag_en = "The eyes flicker — he's close", tag_pt = "Os olhos piscam — ele está perto", bg = Color(30, 12, 6), accent = Color(255, 120, 40), side = 1, voice = "gentoi/anologhorror/ignitedones/glitchout.wav" },
	killer_bon = { tag = "Он уже за дверью", tag_en = "He's already behind the door", tag_pt = "Ele já está atrás da porta", bg = Color(12, 14, 34), accent = Color(120, 160, 245), side = 1, voice = "dark/bon/bonsound1.mp3" },
	killer_default = { tag = "Прятки начинаются", tag_en = "Hide and seek begins", tag_pt = "Esconde-esconde começa", bg = Color(20, 10, 34), accent = Color(240, 200, 70), side = 1 },
}

local FALLBACK = HS2_INTRO_VARIANTS.killer_default
local PAPER, SHADOW = Color(236, 226, 204), Color(40, 90, 210)
local MINT, SKY = Color(150, 222, 190), Color(140, 190, 240)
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

-- текущая заставка: k (вариант), mode ("killer"/"surv"/"watch"), title, nick, extra, abil, surv, sparks, mp
local IN = {}
HS2_IntroState = IN

local function Ease(x) x = math.Clamp(x, 0, 1) return 1 - (1 - x) ^ 3 end
local function Mix(c, d, k) return Color(Lerp(k, c.r, d.r), Lerp(k, c.g, d.g), Lerp(k, c.b, d.b)) end

local function Clear()
	if IsValid(IN.mp) then IN.mp:Remove() end
	if IsValid(IN.mp2) then IN.mp2:Remove() end
	-- сердцебиение — через CreateSound, чтобы гасло в конце заставки и при пропуске
	if IN.hb then IN.hb:Stop() end
	if IsValid(IN.st) then IN.st:Stop() end
	if IsValid(IN.vc) then IN.vc:Stop() end
	timer.Remove("HS2_IntroVoice")
	IN.mp, IN.mp2, IN.k, IN.hb, IN.st, IN.vc = nil, nil, nil, nil, nil, nil
end

-- сервер шлёт char.id ("Sonic_EXE"), а таблицы заставки/персонажей — по ключу ("killer_Sonic_EXE"):
-- ищем и так, и так (раньше не находилось -> «???», «Беги.» и нет модели)
local function FindChar(id)
	id = id or ""
	local list = HS2_CHARACTERS or {}
	if list[id] then return list[id], id end
	for key, c in pairs(list) do
		if istable(c) and c.id == id then return c, key end
	end
	return nil, id
end

local function T(ru, en, pt) return HS2_TR and HS2_TR(ru, en, pt) or ru end

function HS2_IntroFancyEnabled()
	local st = GetConVar("hs2_intro_style")
	local cl = GetConVar("hs2_cl_intro")
	return (not st or st:GetInt() ~= 0) and (not cl or cl:GetBool())
end

local function Snd(path, fallback)
	if path and file.Exists("sound/" .. path, "GAME") then return path end
	return fallback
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
		local m = bone and ent:GetBoneMatrix(bone)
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

local function MakeModel(mdl, v, side, wide, surv)
	local mp = vgui.Create("DModelPanel")
	mp:SetPaintedManually(true)
	mp:SetMouseInputEnabled(false)
	mp:SetSize(math.floor(ScrW() * wide), ScrH())
	mp:SetPos(side > 0 and ScrW() - mp:GetWide() or 0, 0)
	mp:SetModel(mdl)
	local ent = mp.Entity
	if IsValid(ent) then
		ent:SetModelScale(1, 0)
		if HS2_PreviewIdle then HS2_PreviewIdle(ent) end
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
		local t = CurTime() - (HS2_Intro and HS2_Intro.start or CurTime())
		local d = s.hs2Size or 72
		local ctr = s.hs2Ctr or Vector(0, 0, 40)
		local push = surv and 0.3 or 0.55
		s:SetLookAt(ctr)
		s:SetCamPos(ctr + Vector(d * (2.3 - push * Ease(t / 3.5)), d * 0.25 * -side, d * (surv and -0.02 or 0.06)))
		e:SetAngles(Angle(0, 8 * side, 0))
		s:RunAnimation()
	end
	mp.PreDrawModel = function()
		local t = CurTime() - (HS2_Intro and HS2_Intro.start or CurTime())
		if surv then
			-- r22: силуэт для выживших светлее — почти чёрная модель терялась на тёмном фоне («модели нет»)
			local k = 0.2 + 0.08 * math.max(0, math.sin(t * 7.5))
			local ac = v.accent
			render.SetColorModulation(k + ac.r / 255 * 0.18, k + ac.g / 255 * 0.18, k + ac.b / 255 * 0.18)
		else
			local k = Ease((t - 0.95) / 0.6)
			render.SetColorModulation(k, k, k)
		end
	end
	mp.PostDrawModel = function() render.SetColorModulation(1, 1, 1) end
	return mp
end

-- killers: { { ply = Entity, id = "killer_Sonic_EXE" }, ... }
function HS2_IntroStart(killers, dur)
	Clear()
	if not HS2_IntroFancyEnabled() or dur < 1.5 then return end
	local me = LocalPlayer()
	local first = killers[1] or {}
	local char, key = FindChar(first.id)
	local v = HS2_INTRO_VARIANTS[key] or FALLBACK
	local mine = first
	IN.mode = "surv"
	for _, kk in ipairs(killers) do
		if kk.ply == me then IN.mode, mine = "killer", kk break end
	end
	if IN.mode ~= "killer" and IsValid(me) and me:Team() == TEAM_SPECTATOR then IN.mode = "watch" end
	-- киллер видит своего персонажа (если киллеров несколько)
	if mine ~= first then
		local c2, k2 = FindChar(mine.id)
		char = c2 or char
		v = HS2_INTRO_VARIANTS[k2] or v
	end
	IN.k = v
	IN.title = HS2_Upper(char and HS2_CharName(char) or T("Киллер", "Killer"))
	IN.nick = IsValid(mine.ply) and mine.ply:Nick() or ""
	IN.surv = math.max(0, #player.GetAll() - #killers)
	IN.abil = {}
	for _, ab in ipairs((char and char.abilities) or {}) do
		if (isstring(ab) or ab.name) and #IN.abil < 3 then IN.abil[#IN.abil + 1] = (HS2_AbilityText(ab)) end
	end
	IN.extra = {}
	for _, kk in ipairs(killers) do
		if kk ~= mine then
			local c = FindChar(kk.id)
			IN.extra[#IN.extra + 1] = (c and HS2_CharName(c) or "?") .. (IsValid(kk.ply) and (" · " .. kk.ply:Nick()) or "")
		end
	end
	-- искры: у киллера в его цвете, у выживших — холодная пыль
	IN.sparks = {}
	for i = 1, 44 do
		IN.sparks[i] = { x = math.Rand(0, 1), y = math.Rand(0, 1), s = math.Rand(2, 5), sp = math.Rand(0.04, 0.14), ph = math.Rand(0, 6.28) }
	end

	-- общий стингер заставки (CC0, см. README_RU): киллеру — «тёмный», выжившим — «бездна»; голос киллера идёт поверх
	local sting = v.sting or (IN.mode == "killer" and "hs2/intro/sting_dark.ogg" or "hs2/intro/sting_abyss.ogg")
	if Snd(sting) then
		sound.PlayFile("sound/" .. sting, "noplay", function(ch)
			if not IsValid(ch) then return end
			if not IN.k then ch:Stop() return end
			ch:SetVolume(0.6)
			ch:Play()
			IN.st = ch
		end)
	end
	-- фирменный звук киллера (r16): через ~0.9 с, когда модель проявляется
	local voice = v.voice
	if voice and Snd(voice) then
		local vol = IN.mode == "surv" and 0.55 or 0.85
		timer.Create("HS2_IntroVoice", 0.9, 1, function()
			if not IN.k then return end
			sound.PlayFile("sound/" .. voice, "noplay", function(ch)
				if not IsValid(ch) then return end
				if not IN.k then ch:Stop() return end
				ch:SetVolume(vol)
				ch:Play()
				IN.vc = ch
			end)
		end)
	end
	if IN.mode == "surv" then
		local hb = Snd(HEART)
		if hb and IsValid(me) then
			IN.hb = CreateSound(me, hb)
			IN.hb:SetSoundLevel(0)
			IN.hb:PlayEx(1, 100)
		end
	end

	-- модель киллера: у киллера и зрителя силуэт -> проявляется, у выживших остаётся тёмным силуэтом.
	-- Двойная угроза: второй киллер стоит с другой стороны экрана
	local surv = IN.mode == "surv"
	local mdl = CharModel(char, mine.ply)
	IN.double = #killers >= 2
	local wide = IN.double and 0.42 or 0.55
	if mdl then IN.mp = MakeModel(mdl, v, v.side, wide, surv) end
	if IN.double then
		local other = killers[1] == mine and killers[2] or killers[1]
		local c2, k2 = FindChar(other.id)
		local m2 = CharModel(c2, other.ply)
		if m2 then IN.mp2 = MakeModel(m2, HS2_INTRO_VARIANTS[k2] or FALLBACK, -v.side, wide, surv) end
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
	local W, H = ScrW(), ScrH()
	local surv = IN.mode == "surv"
	local isK = IN.mode == "killer"
	local fadeOut = math.Clamp((dur - t) / 0.45, 0, 1)
	local a = math.Clamp(t / 0.25, 0, 1) * fadeOut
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

	-- свечение за моделью (у киллера разгорается после удара)
	local glow = isK and Ease((t - 0.85) / 0.5) or 0.45
	local cxs = dbl and { W * 0.21, W * 0.79 } or { v.side > 0 and W * 0.72 or W * 0.28 }
	for _, mcx in ipairs(cxs) do
		for i = 1, 6 do
			surface.SetDrawColor(ac.r, ac.g, ac.b, (surv and 7 or 11) * glow * a)
			surface.DrawPoly(Oval(mcx, H * 0.5, H * (0.07 + i * 0.035), H * (0.12 + i * 0.055)))
		end
	end

	for _, mp in ipairs({ IN.mp, IN.mp2 }) do
		if IsValid(mp) then
			mp:SetAlpha(255 * a)
			mp:PaintManual()
		end
	end

	-- искры / пыль
	for _, p in ipairs(IN.sparks or {}) do
		local px = p.x * W + math.sin(t * 1.4 + p.ph) * 14
		local py = ((p.y - t * p.sp * (isK and 1.6 or 0.7)) % 1) * H
		local fl = 0.5 + 0.5 * math.sin(t * 9 + p.ph * 3)
		local c = surv and SKY or ac
		surface.SetDrawColor(c.r, c.g, c.b, (surv and 70 or 150) * fl * a)
		surface.DrawRect(px, py, p.s, p.s * (isK and 1.6 or 1))
	end

	-- плёночные полосы и виньетка (у выживших пульсирует в такт сердцу)
	surface.SetDrawColor(0, 0, 0, 40 * a)
	for y = (math.floor(CurTime() * 90) % 6), H, 6 do surface.DrawRect(0, y, W, 2) end
	local beat = surv and math.max(0, math.sin(t * 7.5)) ^ 4 or 0
	Vignette(W, H, a * (1 + beat * 0.8), surv and Color(70 * beat, 0, 0) or Color(0, 0, 0))

	-- кинорамка
	local bar = H * 0.095 * Ease(t / 0.4)
	surface.SetDrawColor(0, 0, 0, 255 * fadeOut)
	surface.DrawRect(0, 0, W, bar)
	surface.DrawRect(0, H - bar, W, bar)

	-- вспышка в момент удара
	if t > 0.85 and t < 1.2 then
		local f = 1 - (t - 0.85) / 0.35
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
			local tag = Typed("«" .. T(v.tag or "", v.tag_en or v.tag or "", v.tag_pt or v.tag_en or v.tag or "") .. "»", 2.0, t)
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
			local tag = Typed(T(v.tag or "", v.tag_en or v.tag or "", v.tag_pt or v.tag_en or v.tag or ""), 1.35, t)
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
	if bind == "+jump" or bind == "+attack" then HS2_IntroSkip() end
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
