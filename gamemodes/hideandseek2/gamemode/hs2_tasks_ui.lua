--[[ ОКНА ЗАДАНИЙ (клиент)
     Сервер присылает всю игру сразу (HS2_TaskGame2: тип, данные, шаг) — клиент проверяет
     действия сам по тем же правилам, что и init.lua (ACT), и мгновенно показывает результат,
     а каждое действие уходит серверу (HS2_TaskGame2Answer, Int32; -1 = окно закрыто).
     Типы: код (ровно 5 цифр), стрелки, частота (r16, вместо примеров), провода, цифры, рубильники.
     Стиль: арт o_menu.png, плашки в палитре O-меню (тёмно-синие, стальной рваный обод, синяя тень). ]]
if SERVER then return end

local W, H = 560, 400
local ICE = Color(196, 233, 242)
local NAVY = Color(20, 13, 33)
local GOOD = Color(122, 220, 150)
local BAD = Color(236, 96, 112)
local WIRE_COL = {
	Color(236, 92, 92), Color(92, 150, 240), Color(242, 208, 72),
	Color(104, 210, 120), Color(190, 118, 235), Color(245, 150, 64)
}

local G -- текущая игра: type, d, step, ...

local function Steps(t)
	return HS2_TASK_STEPS[t] or 3
end

local function Rounds(t)
	return HS2_TASK_ROUNDS[t] or 1
end

local fontsMade
local function Fonts()
	if fontsMade then return end
	fontsMade = true
	local fam = HS2_FONT_FAMILY or "Trebuchet MS"
	surface.CreateFont("HS2_TaskBig", { extended = true, font = fam, size = 44, weight = 700 })
	surface.CreateFont("HS2_TaskMid", { extended = true, font = fam, size = 30, weight = 700 })
end

-- звуки мини-игр: свои hs2/ui/*.wav (Kenney, CC0), громкость — ползунок «Интерфейс»
local function Snd(s)
	local lp = LocalPlayer()
	if IsValid(lp) then lp:EmitSound(s, 60, 100, HS2_Vol and HS2_Vol("ui") or 1) end
end

local function Send(v)
	net.Start("HS2_TaskGame2Answer")
	net.WriteInt(v, 32)
	net.SendToServer()
end

--[[ рисование: полигоны всегда по часовой (иначе DrawPoly их отбрасывает) ]]
local function Poly(pts)
	local a = 0
	for i = 1, #pts do
		local p, q = pts[i], pts[i % #pts + 1]
		a = a + p.x * q.y - q.x * p.y
	end
	if a < 0 then
		local r = {}
		for i = #pts, 1, -1 do r[#r + 1] = pts[i] end
		pts = r
	end
	surface.DrawPoly(pts)
end

local function Line(x1, y1, x2, y2, w)
	local dx, dy = x2 - x1, y2 - y1
	local l = math.sqrt(dx * dx + dy * dy)
	if l < 0.01 then return end
	local nx, ny = -dy / l * w / 2, dx / l * w / 2
	Poly({ { x = x1 + nx, y = y1 + ny }, { x = x2 + nx, y = y2 + ny }, { x = x2 - nx, y = y2 - ny }, { x = x1 - nx, y = y1 - ny } })
end

local function Circle(cx, cy, r, seg)
	local pts = {}
	seg = seg or 28
	for i = 0, seg - 1 do
		local a = i / seg * math.pi * 2
		pts[#pts + 1] = { x = cx + math.cos(a) * r, y = cy + math.sin(a) * r }
	end
	Poly(pts)
end

local function Col(c, a)
	surface.SetDrawColor(c.r, c.g, c.b, a or 255)
end

-- 0° = вверх, по часовой (так же считает сервер для «Стрелок»)
local function Dir(a)
	local r = math.rad(a)
	return math.sin(r), -math.cos(r)
end

local function Plate(x, y, w, h, seed, fill)
	HS2_ArtPlate(x, y, w, h, 255, seed, fill or HS2_ART.navy2)
end

local function Txt(s, font, x, y, col, ax)
	draw.SimpleText(s, font, x, y, col or ICE, ax or TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

--[[ общие реакции ]]
local TYPES = {}

local function Wrong()
	G.shake = RealTime()
	G.flash, G.flashCol = RealTime(), BAD
	Snd("hs2/ui/task_bad.wav")
end

local function Good()
	G.step = G.step + 1
	G.flash, G.flashCol = RealTime(), GOOD
	local roundChanged = false
	if G.step > Steps(G.type) then
		local round = G.d.round or 1
		if round < Rounds(G.type) then
			G.d.round, G.step = round + 1, 1
			roundChanged = true
			if G.type == "order" then G.d.li = G.d.li % #G.d.lay + 1 end
		else
			G.done = RealTime()
		end
	end
	Snd(G.done and "hs2/ui/task_done.wav" or "hs2/ui/task_step.wav")
	local T = TYPES[G.type]
	if T.next and not G.done then T.next(roundChanged) end
end

local function Inside(mx, my, x, y, w, h)
	return mx >= x and my >= y and mx <= x + w and my <= y + h
end

local CONFIRM_X, CONFIRM_Y, CONFIRM_W, CONFIRM_H = 164, 330, 232, 30

local function PaintConfirm(key, enabled)
	Plate(CONFIRM_X, CONFIRM_Y, CONFIRM_W, CONFIRM_H, 780, enabled and Color(34, 82, 62) or HS2_ART.navy2)
	Txt(HS2_T(key), "HS2_ScoreSmall", W / 2, CONFIRM_Y + CONFIRM_H / 2, enabled and GOOD or HS2_ART.steel)
end

--[[ КЛАВИАТУРА ДЛЯ «КОДА»: ровно CODE_LEN цифр, 5-я цифра сразу отправляет ]]
local CODE_LEN = 5
local KP_X, KP_Y, KW, KH, KG = 320, 104, 62, 36, 6
local KEYS = {
	"1", "2", "3",
	"4", "5", "6",
	"7", "8", "9",
	"C", "0", "<"
}

local function KeyRects()
	local r = {}
	for i, k in ipairs(KEYS) do
		local c, row = (i - 1) % 3, math.floor((i - 1) / 3)
		r[i] = { k = k, x = KP_X + c * (KW + KG), y = KP_Y + row * (KH + KG), w = KW, h = KH }
	end
	r[#r + 1] = { k = "ok", x = KP_X, y = KP_Y + 4 * (KH + KG), w = KW * 3 + KG * 2, h = KH }
	return r
end
local KRECTS = KeyRects()

local function PadSubmit()
	local v = tonumber(G.buf)
	if not v or #G.buf ~= CODE_LEN then Wrong() return end
	Send(v)
	local ok = v == tonumber(G.d.codes[G.step])
	G.buf = ""
	if ok then Good() else Wrong() end
end

local function PadKey(k)
	if G.done then return end
	G.press, G.pressT = k, RealTime()
	if k == "<" then
		G.buf = string.sub(G.buf, 1, -2)
	elseif k == "ok" then
		PadSubmit()
		return
	elseif k == "C" then
		G.buf = ""
	elseif #G.buf < CODE_LEN then
		G.buf = G.buf .. k
	end
	Snd("hs2/ui/type.wav")
	if #G.buf >= CODE_LEN then PadSubmit() end
end

local NUMKEY = {}
for i = 0, 9 do
	NUMKEY[KEY_0 + i] = tostring(i)
	NUMKEY[KEY_PAD_0 + i] = tostring(i)
end
NUMKEY[KEY_DELETE] = "C"
NUMKEY[KEY_BACKSPACE] = "<"
NUMKEY[KEY_ENTER] = "ok"
NUMKEY[KEY_PAD_ENTER] = "ok"

local function PadPaint(prompt, promptFont)
	-- что ввести
	Plate(30, 104, 262, 96, 611)
	Txt(prompt, promptFont, 161, 152)
	-- поле ввода
	local wrong = G.shake and RealTime() - G.shake < 0.4
	Plate(30, 222, 262, 66, 612, wrong and Color(70, 24, 40) or HS2_ART.navyHi)
	-- r16: ровно CODE_LEN клеток, мигает следующая
	local cw = 40
	local cx0 = 161 - (CODE_LEN * cw + (CODE_LEN - 1) * 6) / 2
	local blink = math.floor(RealTime() * 2) % 2 == 0
	for i = 1, CODE_LEN do
		local x = cx0 + (i - 1) * (cw + 6)
		local cur = i == #G.buf + 1
		Col(NAVY) surface.DrawRect(x, 232, cw, 46)
		Col(cur and blink and ICE or HS2_ART.steel) surface.DrawRect(x + 4, 270, cw - 8, 3)
		local ch = string.sub(G.buf, i, i)
		if ch ~= "" then Txt(ch, "HS2_TaskBig", x + cw / 2, 252, wrong and BAD or ICE) end
	end
	for _, r in ipairs(KRECTS) do
		local down = G.press == r.k and RealTime() - (G.pressT or 0) < 0.12
		Plate(r.x, r.y, r.w, r.h, 620 + #r.k, down and HS2_ART.steel or (r.k == "ok" and Color(36, 70, 60) or HS2_ART.navy2))
		local lbl = r.k == "<" and "⌫" or (r.k == "ok" and "OK" or r.k)
		Txt(lbl, HS2_UI.fontSmall, r.x + r.w / 2, r.y + r.h / 2, ICE)
	end
end

local function PadClick(mx, my)
	for _, r in ipairs(KRECTS) do
		if Inside(mx, my, r.x, r.y, r.w, r.h) then PadKey(r.k) return end
	end
end

TYPES.code = {
	init = function() G.buf = "" end,
	paint = function()
		local c = tostring(G.d.codes[math.min(G.step, #G.d.codes)] or "")
		PadPaint(string.gsub(c, "(%d)", "%1 "), "HS2_TaskBig")
	end,
	click = PadClick,
	key = function(k) if NUMKEY[k] then PadKey(NUMKEY[k]) end end
}

local TS_X, TS_Y, TS_W, TS_H = 30, 100, 500, 150
local TK_X, TK_W, TK_Y = 60, 440, 292

local function TuneTarget() return G.d.t[math.min(G.step, #G.d.t)] end
local function TuneOk() return math.abs(math.floor(G.tv + 0.5) - TuneTarget()) <= HS2_TUNE_TOL end
local function TuneStart()
	G.tv = TuneTarget() < 500 and 960 or 40
	G.drag = nil
end

local function Wave(v, col, thick)
	local cyc = 1.5 + v / 1000 * 4.5
	local amp = TS_H * 0.32
	local cy = TS_Y + TS_H / 2
	local ph = RealTime() * 3
	Col(col)
	local px, py
	for i = 0, 64 do
		local x = TS_X + 14 + (TS_W - 28) * i / 64
		local y = cy + math.sin(i / 64 * cyc * math.pi * 2 + ph) * amp
		if px then Line(px, py, x, y, thick) end
		px, py = x, y
	end
end

TYPES.tune = {
	init = TuneStart,
	next = TuneStart,
	think = function()
		if G.done then return end
		if G.drag and G.pnl then
			local mx = G.pnl:CursorPos()
			G.tv = math.Clamp((mx - TK_X) / TK_W * 1000, 0, 1000)
		end
		local dir = (input.IsKeyDown(KEY_D) or input.IsKeyDown(KEY_RIGHT)) and 1 or ((input.IsKeyDown(KEY_A) or input.IsKeyDown(KEY_LEFT)) and -1 or 0)
		if dir ~= 0 then G.tv = math.Clamp(G.tv + dir * 260 * FrameTime(), 0, 1000) end
	end,
	paint = function()
		draw.NoTexture()
		Plate(TS_X, TS_Y, TS_W, TS_H, 641, Color(14, 30, 30))
		Col(Color(40, 80, 70), 160) -- сетка экрана
		for i = 1, 7 do surface.DrawRect(TS_X + i * TS_W / 8, TS_Y + 14, 1, TS_H - 28) end
		for i = 1, 3 do surface.DrawRect(TS_X + 14, TS_Y + i * TS_H / 4, TS_W - 28, 1) end
		local ready = TuneOk()
		Wave(TuneTarget(), Color(GOOD.r, GOOD.g, GOOD.b, 110), 7)
		Wave(G.tv, ready and GOOD or ICE, 3)
		-- шкала и ручка
		Col(NAVY) surface.DrawRect(TK_X - 4, TK_Y - 6, TK_W + 8, 12)
		Col(HS2_ART.steel) surface.DrawRect(TK_X, TK_Y - 2, TK_W, 4)
		for i = 0, 10 do Col(HS2_ART.steel) surface.DrawRect(TK_X + i * TK_W / 10 - 1, TK_Y + 9, 2, i % 5 == 0 and 10 or 5) end
		local kx = TK_X + G.tv / 1000 * TK_W
		Col(NAVY) Circle(kx, TK_Y, 17, 20)
		Col(ready and GOOD or ICE) Circle(kx, TK_Y, 13, 20)
		Col(NAVY) surface.DrawRect(kx - 1, TK_Y - 10, 3, 10)
		Txt(HS2_T("task_tune_title"), "HS2_Tiny", W / 2, TS_Y + TS_H + 17, ICE)
		PaintConfirm("task_tune_capture", ready and not G.done)
	end,
	click = function(mx, my)
		if G.done then return end
		if Inside(mx, my, CONFIRM_X, CONFIRM_Y, CONFIRM_W, CONFIRM_H) then
			if TuneOk() then
				Send(math.floor(G.tv + 0.5))
				Good()
			end
			return
		end
		if my >= TK_Y - 26 and my <= TK_Y + 26 and mx >= TK_X - 24 and mx <= TK_X + TK_W + 24 then
			G.drag = true
			Snd("hs2/ui/toggle.wav")
		end
	end,
	release = function() G.drag = nil end,
}

--[[ «СТРЕЛКИ»: стрелка крутится, остановить в зелёной зоне ]]
local DCX, DCY, DR = W / 2, 222, 104

local function CalibTarget()
	local index = ((G.d.round or 1) - 1) * Steps("calib") + math.min(G.step, Steps("calib"))
	return G.d.z[index]
end

local function CalibAngle()
	if G.hold then return G.holdA end
	local z = CalibTarget()
	return (G.a0 + (RealTime() - G.t0) * z.sp) % 360
end

local function CalibStop()
	if G.done or G.hold then return end
	local z = CalibTarget()
	local a = CalibAngle()
	local v = math.floor(a * 10 + 0.5) % 3600
	Send(v)
	G.hold, G.holdA, G.holdZ = RealTime(), a, z
	if math.abs(math.AngleDifference(v / 10, z.c)) <= z.w / 2 + 5 then
		G.holdOk = true
		Good()
	else
		G.holdOk = false
		Wrong()
	end
end

TYPES.calib = {
	init = function()
		G.t0, G.a0 = RealTime(), math.random(0, 359)
	end,
	next = function()
		G.t0, G.a0 = RealTime(), math.random(0, 359)
	end,
	think = function()
		if G.done then return end
		if G.hold and RealTime() - G.hold > 0.35 then
			G.t0, G.a0 = RealTime(), G.holdA
			G.hold, G.holdZ = nil, nil
		end
	end,
	paint = function()
		local z = G.holdZ or CalibTarget()
		draw.NoTexture()
		-- синяя тень, обод, циферблат
		Col(Color(40, 90, 210), 210) Circle(DCX + 5, DCY + 5, DR + 6, 40)
		Col(HS2_ART.steel) Circle(DCX, DCY, DR + 6, 40)
		Col(HS2_ART.navy2) Circle(DCX, DCY, DR, 40)
		-- зелёная зона
		local a1, a2 = z.c - z.w / 2, z.c + z.w / 2
		local stepA = 3
		local a = a1
		Col(GOOD, 235)
		while a < a2 do
			local b = math.min(a + stepA, a2)
			local s1, c1 = Dir(a)
			local s2, c2 = Dir(b)
			Poly({
				{ x = DCX + s1 * DR, y = DCY + c1 * DR }, { x = DCX + s2 * DR, y = DCY + c2 * DR },
				{ x = DCX + s2 * (DR - 26), y = DCY + c2 * (DR - 26) }, { x = DCX + s1 * (DR - 26), y = DCY + c1 * (DR - 26) }
			})
			a = b
		end
		-- риски
		Col(HS2_ART.steel)
		for i = 0, 11 do
			local s, c = Dir(i * 30)
			Line(DCX + s * (DR - 10), DCY + c * (DR - 10), DCX + s * (DR - 2), DCY + c * (DR - 2), 3)
		end
		-- стрелка
		local na = CalibAngle()
		local s, c = Dir(na)
		local nc = G.hold and (G.holdOk and GOOD or BAD) or ICE
		Col(NAVY) Line(DCX, DCY, DCX + s * (DR - 6), DCY + c * (DR - 6), 9)
		Col(nc) Line(DCX, DCY, DCX + s * (DR - 8), DCY + c * (DR - 8), 5)
		Col(NAVY) Circle(DCX, DCY, 11, 16)
		Col(HS2_ART.steel) Circle(DCX, DCY, 7, 16)
		Txt(HS2_T("task_calib_title"), "HS2_Tiny", W / 2, DCY + DR + 22, ICE)
	end,
	click = function() CalibStop() end,
	key = function(k) if k == KEY_SPACE or k == KEY_ENTER or k == KEY_E then CalibStop() end end
}

--[[ «ПРОВОДА»: 6 верёвочных проводов (Verlet), тащить к гнезду своего цвета ]]
local WN, RN = 6, 12
local WL_X, WR_X = 70, 490
local PULL_X, PULL_Y, PULL_DISTANCE = W / 2, 204, 70

local function WireY(i) return 118 + (i - 1) * 38 end
local function WireBoard() return G.d.boards[G.d.round] end

local function WirePlugOf(i)
	for j = 1, WN do if WireBoard().plugs[j] == i then return j end end
end

local function WireEnd(i, w)
	if w.mode == "drag" then
		local mx, my = G.pnl:CursorPos()
		return math.Clamp(mx, 20, W - 20), math.Clamp(my, 90, H - 50)
	elseif w.mode == "plug" then
		return WR_X - 18, WireY(w.plug)
	end
	return WL_X + 42, WireY(i) + 10
end

local function WireInit()
	G.wires, G.drag, G.pullDrag, G.pull = {}, nil, nil, 0
	for i = 1, WN do
		local w = { mode = "idle", pts = {} }
		if WireBoard().con[i] then w.mode, w.plug = "plug", WirePlugOf(i) end
		G.wires[i] = w
		local ax, ay = WL_X + 14, WireY(i)
		local ex, ey = WireEnd(i, w)
		for k = 1, RN do
			local f = (k - 1) / (RN - 1)
			local x, y = Lerp(f, ax, ex), Lerp(f, ay, ey)
			w.pts[k] = { x = x, y = y, ox = x, oy = y }
		end
		w.seg = math.max(math.Distance(ax, ay, ex, ey) * 1.12, 46) / (RN - 1)
	end
end

local function WireSim(i, w, dt)
	local p = w.pts
	local ax, ay = WL_X + 14, WireY(i)
	local pinned = w.mode ~= "fall"
	local ex, ey = WireEnd(i, w)
	if w.mode == "fall" and RealTime() > w.fallUntil then w.mode = "idle" end
	if pinned then w.seg = math.max(math.Distance(ax, ay, ex, ey) * 1.12, 46) / (RN - 1) end
	local g = 1400 * dt * dt
	for k = 2, RN do
		local q = p[k]
		local vx, vy = (q.x - q.ox) * 0.95, (q.y - q.oy) * 0.95 + g
		q.ox, q.oy = q.x, q.y
		q.x, q.y = q.x + vx, q.y + vy
	end
	for _ = 1, 8 do
		p[1].x, p[1].y = ax, ay
		if pinned then p[RN].x, p[RN].y = ex, ey end
		for k = 1, RN - 1 do
			local a, b = p[k], p[k + 1]
			local dx, dy = b.x - a.x, b.y - a.y
			local d = math.sqrt(dx * dx + dy * dy)
			if d > 0.001 then
				local f = (d - w.seg) / d * 0.5
				a.x, a.y = a.x + dx * f, a.y + dy * f
				b.x, b.y = b.x - dx * f, b.y - dy * f
			end
		end
	end
	p[1].x, p[1].y = ax, ay
	if pinned then p[RN].x, p[RN].y = ex, ey end
	-- пол окна: верёвка не проваливается под арт
	for k = 2, RN do
		if p[k].y > H - 46 then p[k].y = H - 46 end
	end
end

TYPES.wires = {
	init = WireInit,
	next = function(roundChanged) if roundChanged then WireInit() end end,
	think = function()
		if G.pullDrag then
			local _, my = G.pnl:CursorPos()
			G.pull = math.Clamp(my - PULL_Y, 0, PULL_DISTANCE)
		end
		local dt = math.min(FrameTime(), 1 / 30)
		for i, w in ipairs(G.wires) do WireSim(i, w, dt) end
	end,
	paint = function()
		draw.NoTexture()
		-- гнёзда справа (цвет гнезда = цвет нужного провода)
		for j = 1, WN do
			local c = WIRE_COL[WireBoard().plugs[j]]
			local y = WireY(j)
			Plate(WR_X - 14, y - 13, 40, 26, 700 + j)
			Col(NAVY) Circle(WR_X + 6, y, 9, 14)
			Col(c, WireBoard().con[WireBoard().plugs[j]] and 255 or 200) Circle(WR_X + 6, y, 6, 14)
		end
		-- колодки слева
		for i = 1, WN do
			local y = WireY(i)
			Plate(WL_X - 40, y - 13, 48, 26, 710 + i)
			Col(WIRE_COL[i]) surface.DrawRect(WL_X - 30, y - 5, 26, 10)
		end
		-- провода: тёмный обвод + цвет; сверху тянущийся
		local order = {}
		for i = 1, WN do if G.drag ~= i then order[#order + 1] = i end end
		if G.drag then order[#order + 1] = G.drag end
		for _, i in ipairs(order) do
			local p = G.wires[i].pts
			Col(NAVY)
			for k = 1, RN - 1 do Line(p[k].x, p[k].y, p[k + 1].x, p[k + 1].y, 9) end
			Col(WIRE_COL[i])
			for k = 1, RN - 1 do Line(p[k].x, p[k].y, p[k + 1].x, p[k + 1].y, 5) end
			local e = p[RN]
			Col(NAVY) surface.DrawRect(e.x - 9, e.y - 7, 18, 14)
			Col(WIRE_COL[i]) surface.DrawRect(e.x - 7, e.y - 5, 14, 10)
		end
		if G.step == Steps("wires") or G.done then
			Plate(184, 148, 192, 174, 775, HS2_ART.navy)
			Txt(HS2_T("task_wire_pull"), "HS2_ScoreSmall", PULL_X, 170, ICE)
			local hy = PULL_Y + G.pull
			Col(HS2_ART.steel) Line(PULL_X, 188, PULL_X, hy, 5)
			local ready = G.pull >= PULL_DISTANCE - 10
			Plate(PULL_X - 30, hy - 12, 60, 24, 776, ready and Color(34, 82, 62) or HS2_ART.navyHi)
			Col(ready and GOOD or ICE) surface.DrawRect(PULL_X - 18, hy - 3, 36, 6)
			Txt("↓", "HS2_TaskMid", PULL_X, 302, GOOD)
			Txt(HS2_T("task_wire_pull_hint"), "HS2_Tiny", W / 2, 352, ICE)
		else
			Txt(HS2_T("task_wires_title"), "HS2_Tiny", W / 2, 352, ICE)
		end
	end,
	click = function(mx, my)
		if G.done then return end
		if G.step == Steps("wires") then
			if Inside(mx, my, PULL_X - 36, PULL_Y + G.pull - 18, 72, 36) then
				G.pullDrag = true
				G.pnl:MouseCapture(true)
				Snd("hs2/ui/toggle.wav")
			end
			return
		end
		for i = 1, WN do
			local w = G.wires[i]
			if not WireBoard().con[i] then
				local e = w.pts[RN]
				if math.Distance(mx, my, e.x, e.y) < 20 or Inside(mx, my, WL_X - 40, WireY(i) - 14, 60, 28) then
					G.drag, w.mode = i, "drag"
					G.pnl:MouseCapture(true)
					Snd("hs2/ui/toggle.wav")
					return
				end
			end
		end
	end,
	release = function(mx, my)
		if G.pullDrag then
			G.pullDrag = nil
			G.pnl:MouseCapture(false)
			G.pull = math.Clamp(my - PULL_Y, 0, PULL_DISTANCE)
			if G.pull >= PULL_DISTANCE - 10 then
				Send(0)
				Good()
			else
				G.pull = 0
			end
			return
		end
		local i = G.drag
		if not i then return end
		G.drag = nil
		G.pnl:MouseCapture(false)
		local w = G.wires[i]
		for j = 1, WN do
			if math.Distance(mx, my, WR_X, WireY(j)) < 28 then
				Send(i * 8 + j)
				if WireBoard().plugs[j] == i and not WireBoard().con[i] then
					WireBoard().con[i] = true
					w.mode, w.plug = "plug", j
					Snd("hs2/ui/equip.wav")
					Good()
				else
					w.mode, w.fallUntil = "fall", RealTime() + 0.5
					Wrong()
				end
				return
			end
		end
		w.mode, w.fallUntil = "fall", RealTime() + 0.5
	end
}

--[[ «ЦИФРЫ ПО ПОРЯДКУ»: 3x3, ошибка — новая раскладка и счёт с 1 ]]
local TW, TH, TG = 80, 60, 10
local TX, TY = (W - (TW * 3 + TG * 2)) / 2, 106

TYPES.order = {
	paint = function()
		local lay = G.d.lay[G.d.li] or G.d.lay[1]
		for k = 1, 9 do
			local c, r = (k - 1) % 3, math.floor((k - 1) / 3)
			local x, y = TX + c * (TW + TG), TY + r * (TH + TG)
			local n = lay[k]
			local done = n < G.step
			Plate(x, y, TW, TH, 730 + k, done and Color(34, 82, 62) or HS2_ART.navy2)
			Txt(tostring(n), "HS2_TaskMid", x + TW / 2, y + TH / 2, done and GOOD or ICE)
		end
		Txt(HS2_T("task_order_title"), "HS2_Tiny", W / 2, 330, ICE)
	end,
	click = function(mx, my)
		if G.done then return end
		local lay = G.d.lay[G.d.li] or G.d.lay[1]
		for k = 1, 9 do
			local c, r = (k - 1) % 3, math.floor((k - 1) / 3)
			local x, y = TX + c * (TW + TG), TY + r * (TH + TG)
			if Inside(mx, my, x, y, TW, TH) then
				local n = lay[k]
				if n < G.step then return end
				Send(n)
				if n == G.step then
					Good()
				else
					G.step = 1
					G.d.li = G.d.li % #G.d.lay + 1
					Wrong()
				end
				return
			end
		end
	end
}

--[[ «РУБИЛЬНИКИ»: 5 рычагов выставить как горят лампы ]]
local SW_N, SW_GAP = 5, 90
local function SwX(i) return W / 2 + (i - 3) * SW_GAP end

local function SwBoard() return G.d.boards[math.min(G.step, #G.d.boards)] end

local function SwReady()
	local bd = SwBoard()
	for i = 1, SW_N do
		if bd.s[i] ~= bd.t[i] then return false end
	end
	return true
end

TYPES.switches = {
	init = function() G.lv = {} end,
	next = function() G.lv = {} end,
	paint = function()
		local bd = SwBoard()
		draw.NoTexture()
		for i = 1, SW_N do
			local x = SwX(i)
			-- лампа = цель
			local lit = bd.t[i]
			Col(NAVY) Circle(x, 124, 17, 20)
			if lit then
				Col(Color(255, 214, 90), 60) Circle(x, 124, 26, 20)
				Col(Color(255, 214, 90)) Circle(x, 124, 13, 20)
			else
				Col(Color(52, 48, 70)) Circle(x, 124, 13, 20)
			end
			-- рычаг: вверх = вкл
			local on = bd.s[i]
			G.lv[i] = Lerp(math.min(FrameTime() * 18, 1), G.lv[i] or (on and 1 or 0), on and 1 or 0)
			Plate(x - 18, 162, 36, 132, 760 + i)
			local hy = 274 - G.lv[i] * 90
			local match = bd.s[i] == bd.t[i]
			Col(NAVY) surface.DrawRect(x - 4, 178, 8, 100)
			Col(NAVY) surface.DrawRect(x - 16, hy - 12, 32, 24)
			Col(match and GOOD or HS2_ART.steel) surface.DrawRect(x - 13, hy - 9, 26, 18)
		end
		Txt(HS2_T("task_switches_title"), "HS2_Tiny", W / 2, 312, ICE)
		PaintConfirm("task_switches_confirm", SwReady() and not G.done)
	end,
	click = function(mx, my)
		if G.done then return end
		if Inside(mx, my, CONFIRM_X, CONFIRM_Y, CONFIRM_W, CONFIRM_H) then
			if SwReady() then
				Send(0)
				Good()
			end
			return
		end
		local bd = SwBoard()
		for i = 1, SW_N do
			if Inside(mx, my, SwX(i) - 30, 150, 60, 156) then
				bd.s[i] = not bd.s[i]
				Send(i)
				Snd("hs2/ui/toggle.wav")
				return
			end
		end
	end
}

--[[ ОКНО ]]
local function CloseUI(send)
	if not IsValid(HS2_TaskUI) then return end
	if send and G and not G.done then Send(-1) end
	HS2_TaskUI:Remove()
end

function HS2_TaskCloseUI() CloseUI(true) end

local function OpenUI(ty, d, step)
	if IsValid(HS2_TaskUI) then HS2_TaskUI:Remove() end
	if not TYPES[ty] then return end
	Fonts()
	G = { type = ty, d = d, step = math.max(step, 1) }

	local pnl = vgui.Create("EditablePanel")
	HS2_TaskUI = pnl
	G.pnl = pnl
	pnl:SetSize(W, H)
	pnl:Center()
	local bx, by = pnl:GetPos()
	pnl:MakePopup()
	pnl:RequestFocus()

	local T = TYPES[ty]
	if T.init then T.init() end

	local close = vgui.Create("DButton", pnl)
	close:SetText("")
	close:SetSize(54, 42)
	close:SetPos(W - 74, 14)
	close.Paint = function(b, w, h) HS2_DrawCloseBtn(b, w, h) end
	close.DoClick = function()
		HS2_PlayUISound("click")
		CloseUI(true)
	end

	pnl.OnRemove = function()
		if HS2_TaskUI == pnl then HS2_TaskUI = nil end
		HS2_TaskClosedAt = RealTime() -- r16: Esc, закрывший задание, не открывает паузу (cl_pausemenu.lua)
	end

	pnl.Think = function(self)
		local lp = LocalPlayer()
		if not IsValid(lp) or not lp:Alive() or GetGlobalInt("HS2_State", 0) ~= 1 then CloseUI(true) return end
		if input.IsKeyDown(KEY_ESCAPE) then
			CloseUI(true)
			gui.HideGameUI()
			return
		end
		if T.think then T.think() end
		local off = 0
		if G.shake then
			local k = (RealTime() - G.shake) / 0.3
			if k < 1 then off = math.sin(k * 40) * 7 * (1 - k) end
		end
		self:SetPos(bx + off, by)
	end

	pnl.OnKeyCodePressed = function(_, k)
		if T.key and not G.done then T.key(k) end
	end

	pnl.OnMousePressed = function(self, code)
		if code ~= MOUSE_LEFT or G.done then return end
		local mx, my = self:CursorPos()
		if T.click then T.click(mx, my) end
	end

	pnl.OnMouseReleased = function(self, code)
		if code ~= MOUSE_LEFT then return end
		local mx, my = self:CursorPos()
		if T.release then T.release(mx, my) end
	end

	pnl.Paint = function(_, w, h)
		local bg = HS2_ArtMat("o_menu")
		if bg then
			surface.SetMaterial(bg)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRect(0, 0, w, h)
		else
			Plate(8, 8, w - 18, h - 18, 401, HS2_ART.navy)
		end
		-- название — в голубой плашке арта, прогресс — слева в шапке
		Txt(HS2_T("task_name_" .. G.type), HS2_UI.fontSmall, w * 0.665, h * 0.085, NAVY)
		local total = Steps(G.type)
		local doneN = math.Clamp(G.step - 1, 0, total)
		local chipW = HS2_ArtChip(HS2_T("task_step", doneN, total), "HS2_ScoreSmall", 24, 20, 0, 9, HS2_TASK_TYPE_COLORS and HS2_TASK_TYPE_COLORS[G.type])
		local progressX = G.type == "code" and 104 or 24 + chipW + 8
		local progressGap = G.type == "code" and 16 or 14
		for i = 1, total do
			Col(NAVY) surface.DrawRect(progressX + (i - 1) * progressGap, 24, 12, 12)
			Col(i <= doneN and GOOD or Color(60, 60, 92)) surface.DrawRect(progressX + 2 + (i - 1) * progressGap, 26, 8, 8)
		end
		if Rounds(G.type) > 1 then
			Txt(HS2_T("task_stage", G.d.round, Rounds(G.type)), "HS2_ScoreSmall", 24, 65, ICE, TEXT_ALIGN_LEFT)
		end
		if G.d.difficulty then
			local easy = G.d.difficulty == "easy"
			local hard = G.d.difficulty == "hard"
			local diffText = easy and HS2_TR("● Легко", "● Easy", "● Fácil", "● Fácil")
				or (hard and HS2_TR("▲ Сложно", "▲ Hard", "▲ Difícil", "▲ Difícil") or HS2_TR("◆ Средне", "◆ Medium", "◆ Médio", "◆ Media"))
			Txt(diffText, "HS2_Tiny", 24, 88, easy and GOOD or (hard and BAD or HS2_ART.gold), TEXT_ALIGN_LEFT)
		end

		T.paint()

		-- вспышка: зелёная — верно, красная — ошибка
		if G.flash then
			local k = (RealTime() - G.flash) / 0.35
			if k < 1 then
				Col(G.flashCol, 60 * (1 - k))
				surface.DrawRect(22, 92, w - 44, h - 150)
			end
		end

		if G.done then
			HS2_ArtChip(HS2_T("task_done"), HS2_UI.fontLarge, w / 2, h / 2 - 24, 1, 33, GOOD)
		end

		draw.SimpleTextOutlined(HS2_T("task_hint_close"), "HS2_Tiny", w / 2, h - 24, ICE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, NAVY)
	end
end

net.Receive("HS2_TaskGame2", function()
	local ty = net.ReadString()
	local d = net.ReadTable()
	local step = net.ReadUInt(8)

	if ty ~= "close" and (not TYPES[ty] or not istable(d) or not isnumber(step)) then return end

	if ty == "close" then
		if not IsValid(HS2_TaskUI) then return end
		if G and G.done then
			-- задание выполнено: даём секунду увидеть «Готово!»
			local f = HS2_TaskUI
			timer.Simple(0.7, function() if IsValid(f) then f:Remove() end end)
		else
			HS2_TaskUI:Remove()
		end
		return
	end

	OpenUI(ty, d, step)
end)

-- общий стиль маленьких окон (выбор облика Ао Они и т.п.): плашка O-меню + крестик из арта
function HS2_StyleTaskFrame(frame)
	if not IsValid(frame) then return end
	frame:ShowCloseButton(false)
	frame.Paint = function(_, w, h)
		HS2_ArtPlate(8, 8, w - 18, h - 18, 255, 401, HS2_ART.navy)
	end
	local close = vgui.Create("DButton", frame)
	close:SetText("")
	close:SetSize(54, 42)
	close:SetPos(frame:GetWide() - 54 - 14, 14)
	close:SetZPos(32767)
	close.Paint = function(b, w, h) HS2_DrawCloseBtn(b, w, h) end
	close.DoClick = function() HS2_PlayUISound("click") frame:Close() end
end
