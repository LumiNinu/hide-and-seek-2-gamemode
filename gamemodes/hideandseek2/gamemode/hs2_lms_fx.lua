--[[ r23 (#10): LMS — «МОМЕНТЫ ПЕСНИ» вместо конфетти.
     Новые типы для effects (lms_tracks.lua) и для lms_moments.lua:
       tension — напряжение: края экрана темнеют и бьются как сердце, сверху падает пепел
       hero    — героический момент: лучи из верхних углов, тёплые края, искры по бокам (big = true — сильнее)
       finale  — последние секунды: сердце бьётся всё чаще, искры по бокам
       embers  — только искры по бокам
       start   — начало LMS (вместо старого конфетти)
       confetti (старый тип) теперь = короткий hero
     Поля: length (сек), power (0.2..1).
     r24: надписи в моменты песни (say / text / callout) убраны — отвлекали; эти поля в треках просто не учитываются.
     Края экрана и искры рисуются ПОД интерфейсом (HUDPaintBackground); центр (прицел) и строка песни
     не перекрываются; живым игрокам бледнее; тряска для живых слабее (x0.4), толчок камеры не больше 2%.
     Выключатели: hs2_lms_visual_effects (сервер), hs2_cl_lmsfx (все эффекты LMS у себя).
     Посмотреть без LMS (консоль): hs2_lms_fx_test hero climax | hs2_lms_fx_test tension ]]

local FX = { list = {}, says = {}, parts = {}, fonts = {}, side = 0, seq = 0, rng = 1234567, last = 0, eE = 0, eA = 0, added = 0, testUntil = 0 }
HS2_LMSFX = FX

local GLOW = Material("sprites/light_glow02_add")
local DEF = { ink = Color(16, 9, 14), accent = Color(205, 34, 44), hi = Color(255, 205, 90), paper = Color(242, 232, 212) }
local MOMENT = { tension = true, hero = true, finale = true, embers = true, start = true, lazer = true }
local LEN = { tension = 5, hero = 2.8, finale = 9, embers = 3, start = 3.5, lazer = 1.4 }

local function CvOn(name)
	local cv = GetConVar(name)
	return not cv or cv:GetFloat() ~= 0
end

local function Enabled()
	return CvOn("hs2_cl_lmsfx") and CvOn("hs2_lms_visual_effects")
end

-- свой генератор (общий math.random игры не трогаем)
local function Rnd()
	FX.rng = (FX.rng * 16807) % 2147483647
	return FX.rng / 2147483647
end

local function Role()
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() then return "spec" end
	if HS2_IsSpectatorClG and HS2_IsSpectatorClG(me) then return "spec" end
	local t = me:Team()
	if t == TEAM_HS_KILLER then return "killer" end
	if t == TEAM_HS_SURVIVOR then return "surv" end
	return "spec"
end

local function Theme()
	local th = HS2_LMSTheme and HS2_LMSTheme()
	if istable(th) and th.ink and th.accent and th.hi and th.paper then return th end
	return DEF
end

local function AddMoment(kind, eff)
	local now = CurTime()
	local len = math.Clamp(tonumber(eff.length) or LEN[kind] or 3, 0.6, 14)
	local pow = math.Clamp(tonumber(eff.power) or 0.75, 0.2, 1)
	if eff.big then pow = math.max(pow, 0.95) end

	FX.stop = nil
	FX.added = now
	FX.list[#FX.list + 1] = { kind = kind, t0 = now, t1 = now + len, len = len, pow = pow, big = eff.big and true or false }
	while #FX.list > 6 do table.remove(FX.list, 1) end
end

-- «тук-тук» сердца: 0..1
local function Heart(t, rate)
	local ph = (t * rate) % 1
	return math.exp(-((ph - 0.1) / 0.055) ^ 2) + 0.65 * math.exp(-((ph - 0.32) / 0.06) ^ 2)
end

-- полосы по краям экрана: плотно у края, к центру — ноль
local function Edges(sw, sh, c, a, thick)
	if a < 1 then return end
	local n = 14
	local st = math.max(1, math.ceil(thick / n))
	for i = 0, n - 1 do
		local k = 1 - i / n
		local o = i * st
		surface.SetDrawColor(c.r, c.g, c.b, a * k * k)
		surface.DrawRect(0, o, sw, st)
		surface.DrawRect(0, sh - o - st, sw, st)
		surface.DrawRect(o, 0, st, sh)
		surface.DrawRect(sw - o - st, 0, st, sh)
	end
end

-- лучи из верхних углов (до середины экрана не достают)
local function Rays(sw, sh, c, a, now)
	local R = sh * 0.58
	for side = 0, 1 do
		local cx = side == 0 and 0 or sw
		for i = 1, 4 do
			local deg = 22 + i * 12 + math.sin(now * 0.7 + i * 1.7 + side * 2) * 3
			if side == 1 then deg = 180 - deg end
			local w = 2.2 + (i % 2) * 1.6
			local a1, a2 = math.rad(deg - w), math.rad(deg + w)
			surface.SetDrawColor(c.r, c.g, c.b, a * (14 + (i % 2) * 9))
			surface.DrawPoly({ { x = cx, y = 0 }, { x = cx + math.cos(a1) * R, y = math.sin(a1) * R }, { x = cx + math.cos(a2) * R, y = math.sin(a2) * R } })
		end
	end
end

-- общий список эффектов трека: effects (lms_tracks.lua) + моменты песни (lms_moments.lua) + финал
function HS2_LMSBuildFX(info)
	local tr = info and info.track
	local list = {}
	if not istable(tr) then return list end

	for _, e in ipairs(istable(tr.effects) and tr.effects or {}) do
		if istable(e) and tonumber(e.time) then list[#list + 1] = e end
	end

	local mom = nil
	if istable(HS2_LMS_MOMENTS) then
		local file = tostring(tr.file or "")
		mom = HS2_LMS_MOMENTS[file:match("[^/\\]+$") or file] or HS2_LMS_MOMENTS[tostring(tr.name or "")]
	end
	for _, e in ipairs(istable(mom) and mom or {}) do
		if istable(e) and tonumber(e.time) then list[#list + 1] = e end
	end

	local fin = false
	for _, e in ipairs(list) do
		if e.type == "finale" then fin = true break end
	end
	if not fin then
		local d = tonumber(tr.duration)
		if not d and IsValid(HS2_LMS_Music) then d = HS2_LMS_Music:GetLength() end
		if d and d > 30 then list[#list + 1] = { time = d - 11, type = "finale", length = 9, power = 0.85, say = "finale" } end
	end

	table.sort(list, function(a, b) return tonumber(a.time) < tonumber(b.time) end)
	return list
end

-- обёртка над HS2_TriggerEffect из cl_init.lua (при перезагрузке файла не оборачиваем дважды)
local base = HS2_TriggerEffect
if base ~= nil and base == HS2_LMSFX_WRAP then base = HS2_LMSFX_BASE end
HS2_LMSFX_BASE = base

HS2_TriggerEffect = function(eff)
	if not istable(eff) or not Enabled() then return end
	local ty = eff.type

	if ty == "confetti" then
		ty = "hero"
		eff = { type = "hero", length = math.min(tonumber(eff.length) or 2.5, 3), power = 0.6 }
	end

	if MOMENT[ty] then
		AddMoment(ty, eff)
		return
	end

	-- r24: надписи в моменты песни убраны (отвлекали): старые callout/say в треках просто пропускаются
	if ty == "callout" or ty == "say" then return end

	-- живым игрокам тряска слабее и толчок камеры не больше 2%: не мешает целиться и убегать
	if (ty == "shake" or ty == "zoom") and Role() ~= "spec" then
		local e2 = table.Copy(eff)
		if ty == "shake" then e2.power = (tonumber(eff.power) or 3) * 0.4 end
		if ty == "zoom" then e2.amount = math.min(tonumber(eff.amount) or 1.05, 1.02) end
		eff = e2
	end

	if base then return base(eff) end
end
HS2_LMSFX_WRAP = HS2_TriggerEffect

-- LMS закончился -> всё быстро гаснет
hook.Add("Think", "HS2_LMSMomentsLife", function()
	if FX.stop or #FX.list == 0 then return end
	local now = CurTime()
	if now - FX.added < 1.5 or now < FX.testUntil then return end
	if GetGlobalBool("HS2_LMS", false) and HS2_LMS_Info then return end

	FX.stop = true
	for _, m in ipairs(FX.list) do m.t1 = math.min(m.t1, now + 0.35) end
end)

-- края, лучи и искры — под интерфейсом
hook.Add("HUDPaintBackground", "HS2_LMSMoments", function()
	local nl, np = #FX.list, #FX.parts
	if nl == 0 and np == 0 then return end
	local now = CurTime()
	local dt = math.Clamp(now - FX.last, 0, 0.1)
	FX.last = now
	if HS2_HUDHiddenCl and HS2_HUDHiddenCl() then return end

	local sw, sh = ScrW(), ScrH()
	local th = Theme()
	local mul = Role() == "spec" and 1 or 0.8
	local dark, heat, warm, rays, ember, ash = 0, 0, 0, 0, 0, 0
	local lazer = 0

	for i = nl, 1, -1 do
		local m = FX.list[i]
		if now >= m.t1 then
			table.remove(FX.list, i)
		else
			local el = math.max(0, now - m.t0)
			local env = math.min(1, el / 0.35) * math.Clamp((m.t1 - now) / 0.6, 0, 1)
			if m.kind == "hero" then
				local burst = math.exp(-el * 2.4)
				warm = math.max(warm, (0.35 + 0.65 * burst) * env * m.pow)
				rays = math.max(rays, env * m.pow * (m.big and 1.25 or 1))
				ember = ember + (m.big and 75 or 48) * (0.45 + burst) * env * m.pow
			elseif m.kind == "lazer" then
				-- короткий «скан»: подсвечиваем края и ведём тонкую линию, центр экрана не трогаем
				local burst = math.exp(-el * 3)
				lazer = math.max(lazer, env * m.pow * (0.45 + 0.55 * burst))
				heat = math.max(heat, env * m.pow * 0.45)
			elseif m.kind == "embers" then
				ember = ember + 40 * env * m.pow
			else
				local fin = m.kind == "finale"
				local hb = Heart(el, fin and (1.45 + 0.9 * el / m.len) or (1.05 + 0.45 * el / m.len))
				dark = math.max(dark, env * m.pow * (0.55 + 0.45 * hb))
				heat = math.max(heat, env * m.pow * hb)
				if fin then ember = ember + 24 * env * m.pow else ash = ash + 16 * env * m.pow end
			end
		end
	end

	draw.NoTexture()
	if dark > 0.01 then
		Edges(sw, sh, th.ink, math.min(255, 175 * dark * mul), sh * 0.17)
		Edges(sw, sh, th.accent, math.min(255, 70 * heat * mul), sh * 0.045)
	end
	if warm > 0.01 then Edges(sw, sh, th.hi, math.min(255, 85 * warm * mul), sh * 0.12) end
	if rays > 0.01 then Rays(sw, sh, th.hi, math.min(1.4, rays) * mul, now) end

	-- лазерный скан: тонкая линия и штрихи у кромок, длится меньше двух секунд
	if lazer > 0.01 then
		local a2 = math.min(190, 165 * lazer * mul)
		local y = sh * (0.5 + 0.44 * math.sin(now * 9))
		surface.SetDrawColor(th.accent.r, th.accent.g, th.accent.b, a2)
		surface.DrawRect(0, y, sw, 2)
		surface.SetDrawColor(th.hi.r, th.hi.g, th.hi.b, a2 * 0.4)
		surface.DrawRect(0, y - 3, sw, 8)
		for i = 1, 10 do
			local x = ((math.sin((i * 7 + math.floor(now * 14)) * 12.9898) * 43758.5453) % 1) * sw
			surface.SetDrawColor(th.accent.r, th.accent.g, th.accent.b, a2 * 0.8)
			surface.DrawRect(x, 0, 2, sh * 0.06)
			surface.DrawRect(x, sh * 0.94, 2, sh * 0.06)
		end
	end

	-- искры снизу по бокам (героика, финал) и пепел сверху (напряжение)
	if FX.stop then
		FX.eE, FX.eA = 0, 0
	else
		FX.eE = math.min(FX.eE + ember * dt, 4)
		FX.eA = math.min(FX.eA + ash * dt, 4)
	end
	while FX.eE >= 1 do
		FX.eE = FX.eE - 1
		if #FX.parts < 150 then
			local x = Rnd() * sw * 0.17
			if Rnd() < 0.5 then x = sw - x end
			FX.parts[#FX.parts + 1] = { e = true, x = x, y = sh + 8, vx = (Rnd() - 0.5) * 50, vy = -(150 + Rnd() * 230), s = 2 + Rnd() * 4, t0 = now, life = 1.1 + Rnd() * 1.3, c = Rnd() < 0.65 and th.hi or th.paper, ph = Rnd() * 6 }
		end
	end
	while FX.eA >= 1 do
		FX.eA = FX.eA - 1
		if #FX.parts < 150 then
			local x = Rnd() * sw * 0.22
			if Rnd() < 0.5 then x = sw - x end
			FX.parts[#FX.parts + 1] = { e = false, x = x, y = -6, vx = (Rnd() - 0.5) * 24, vy = 35 + Rnd() * 55, s = 1.5 + Rnd() * 2.5, t0 = now, life = 2.6 + Rnd() * 1.6, c = Rnd() < 0.3 and th.accent or th.paper, ph = Rnd() * 6 }
		end
	end

	np = #FX.parts
	if np == 0 then return end

	surface.SetMaterial(GLOW)
	for i = 1, np do
		local p = FX.parts[i]
		local k = (now - p.t0) / p.life
		if p.e and k < 1 then
			local g = p.s * 7
			surface.SetDrawColor(p.c.r, p.c.g, p.c.b, 120 * (1 - k) * mul)
			surface.DrawTexturedRect(p.x - g / 2, p.y - g / 2, g, g)
		end
	end

	draw.NoTexture()
	for i = np, 1, -1 do
		local p = FX.parts[i]
		local age = now - p.t0
		local k = age / p.life
		if k >= 1 then
			table.remove(FX.parts, i)
		else
			p.x = p.x + (p.vx + math.sin(age * 3 + p.ph) * 16) * dt
			p.y = p.y + p.vy * dt
			surface.SetDrawColor(p.c.r, p.c.g, p.c.b, (p.e and 235 or 130) * math.min(1, k / 0.08) * (1 - k) * mul)
			surface.DrawRect(p.x - p.s / 2, p.y - p.s / 2, p.s, p.s)
		end
	end
end)

-- посмотреть эффекты без LMS: hs2_lms_fx_test <tension|hero|finale|embers|start> [climax]
concommand.Add("hs2_lms_fx_test", function(_, _, args)
	local ty = args[1] or "hero"
	if not MOMENT[ty] then ty = "hero" end
	FX.testUntil = CurTime() + (LEN[ty] or 3) + 4
	HS2_TriggerEffect({ type = ty, power = 1, big = args[2] == "climax" })
end)
