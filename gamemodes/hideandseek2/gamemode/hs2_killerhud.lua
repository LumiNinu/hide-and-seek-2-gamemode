--[[ HS2 r21 — единый вид панелей способностей у киллеров из аддонов.
	Аддон рисует свой HUD как обычно; мы перехватываем его вызовы на один кадр,
	забираем иконки способностей и надписи рядом с ними и рисуем их заново
	одинаковыми карточками внизу экрана: клавиша в углу, затемнение перезарядки
	снизу вверх, цифры по центру, счётчики под карточкой, подсказки над ней.
	Всё остальное (большие надписи, полоски, экранные эффекты) рисуется как было.
	Отключить: hs2_cl_killerhud_skin 0. Ошибка внутри — показываем оригинал. ]]
if SERVER then return end

local cv = CreateClientConVar("hs2_cl_killerhud_skin", "1", true, false, "HS2: draw add-on killer ability panels in the HS2 style (0 = original look)")

-- HUDPaint-хуки аддонов-киллеров, у которых есть панель способностей
-- (скримеры, вспышки и экранные эффекты сюда намеренно не входят)
--[[ r41: хуки, у которых нужно убрать ВСЁ, что они рисуют (и фон, и полноэкранные
     арты меню), но при этом наши данные о способностях берём из characters.lua.
     Для Withered Bon так и просили: его интерфейс уходит целиком. ]]
local BLACKOUT = {
	gent_bon_hudpaint_fnac = true,
}

local HOOKS = {
	-- Bendy и Herobrine используют СВОЙ родной HUD (Herobrine сдвинут вправо ниже), не перехватываются
	"AkaManto_KillCooldownHUD", "AkaManto_SilenceHUD", -- Aka Manto
	"Nosey_pill_painting",                            -- Nosey
	"gent_bon_hudpaint_fnac",                         -- Withered Bon
	"Rachel_hudpaint",                                -- Witch Sheep Rachel
	"locust_hudpaint",                                -- Locust
	"gentoi_ignitedbonnie_hud",                       -- Ignited Bonnie
	"AoOniHud", "rage_hud", "exe_hudpaint", "eyx_hudpaint", "vita_hudpaint", "pr_hudpaint", -- toybox
}
local SET = {}
for _, n in ipairs(HOOKS) do SET[n] = true end
function HS2_KillerHudRegister(name) if isstring(name) then SET[name] = true end end

local COL = {
	card = Color(14, 20, 38, 222),
	edge = Color(120, 200, 255, 170),
	edgeOff = Color(70, 82, 108, 170),
	key = Color(255, 196, 70, 240),
	keyText = Color(20, 22, 30, 255),
	text = Color(236, 240, 250, 255),
	dim = Color(170, 178, 200, 255),
	shade = Color(0, 0, 0, 150),
	chip = Color(22, 30, 52, 230),
}

local S_CACHE
local function CardSize() return math.Clamp(math.floor(ScrH() * 0.085), 64, 120) end
local function Fonts()
	local S = CardSize()
	if S_CACHE == S then return end
	S_CACHE = S
	local fam = isstring(HS2_FontFamily) and HS2_FontFamily or "Roboto"
	surface.CreateFont("HS2_KillerCard_CD", { font = fam, size = math.floor(S * 0.36), weight = 900, extended = true, antialias = true })
	surface.CreateFont("HS2_KillerCard_Key", { font = fam, size = math.floor(S * 0.25), weight = 900, extended = true, antialias = true })
	surface.CreateFont("HS2_KillerCard_Small", { font = fam, size = math.max(14, math.floor(S * 0.22)), weight = 700, extended = true, antialias = true })
end

--[[ перехват ]]
local real = {}
local CAP

local function IsIcon(x, y, w, h)
	if not (isnumber(x) and isnumber(y) and isnumber(w) and isnumber(h)) then return false end
	local H = ScrH()
	if w < 16 or h < 16 or w > H * 0.24 or h > H * 0.24 then return false end
	local ar = w / h
	if ar < 0.6 or ar > 1.67 then return false end
	return y + h * 0.5 > H * 0.55
end

-- UV-вариант (Herobrine): допускаем низкие полосы перезарядки как слой той же иконки
local function IsIconUV(x, y, w, h)
	if not (isnumber(x) and isnumber(y) and isnumber(w) and isnumber(h)) then return false end
	local H = ScrH()
	if w < 16 or h < 6 or w > H * 0.24 or h > H * 0.24 then return false end
	return y + h * 0.5 > H * 0.55
end

local function IsErrMat(m)
	return m and m.IsError and m:IsError()
end

local function TextSize(text, font)
	surface.SetFont(font or "DermaDefault")
	return surface.GetTextSize(tostring(text or ""))
end

local function Begin(blackout)
	CAP = { icons = {}, texts = {}, mat = nil, col = { 255, 255, 255, 255 }, black = blackout and true or false }
	real.SetMaterial, real.SetDrawColor, real.DrawTexturedRect = surface.SetMaterial, surface.SetDrawColor, surface.DrawTexturedRect
	real.DrawTexturedRectUV = surface.DrawTexturedRectUV
	real.DrawTexturedRectRotated = surface.DrawTexturedRectRotated
	real.SimpleText, real.SimpleTextOutlined, real.DrawText = draw.SimpleText, draw.SimpleTextOutlined, draw.DrawText
	-- r21: панели паков (чёрные кубики с полосками) больше не рисуются: у них не было ни текста,
	-- ни читаемых иконок, только фон, который закрывал сам HUD. Крупные эффекты (вспышки
	-- во весь экран) пропускаем.
	real.DrawRect, real.RoundedBox = surface.DrawRect, draw.RoundedBox
	-- r22: гасим ЛЮБЫЕ прямоугольники паков (и фон, и полоски кд): чёрные кубики и мелькающие
	-- зелёные полосы — это их фон/перезарядка. Пропускаем только полноэкранные эффекты.
	surface.DrawRect = function(x, y, w, h)
		if isnumber(w) and isnumber(h) and not (w > ScrW() * 0.9 and h > ScrH() * 0.9) then return end
		return real.DrawRect(x, y, w, h)
	end
	draw.RoundedBox = function(r, x, y, w, h, col)
		if isnumber(w) and isnumber(h) and not (w > ScrW() * 0.9 and h > ScrH() * 0.9) then return end
		return real.RoundedBox(r, x, y, w, h, col)
	end
	-- векторные плашки/полосы паков тоже гасим: именно ими рисовались «кубики» и зелёная полоса
	real.DrawPoly = surface.DrawPoly
	-- r40: паки рисуют «остатки» через DrawOutlinedRect (красные рамки Nosey) и DrawLine
	-- (уголок меню Withered Bon). Ловим и их, иначе наши карточки стоят поверх чужих рамок.
	real.DrawLine = surface.DrawLine
	surface.DrawLine = function() return end
	real.DrawOutlinedRect = surface.DrawOutlinedRect
	surface.DrawOutlinedRect = function() return end
	surface.DrawPoly = function(pts)
		local w, h = 0, 0
		if istable(pts) then
			for _, p in ipairs(pts) do
				if istable(p) then
					if (p.x or 0) > w then w = p.x end
					if (p.y or 0) > h then h = p.y end
				end
			end
		end
		if w > 0 and h > 0 and not (w > ScrW() * 0.9 and h > ScrH() * 0.9) then return end
		return real.DrawPoly(pts)
	end
	surface.SetMaterial = function(m, ...)
		CAP.mat = m
		return real.SetMaterial(m, ...)
	end
	surface.SetDrawColor = function(r, g, b, a)
		if istable(r) then CAP.col = { r.r or 255, r.g or 255, r.b or 255, r.a or 255 }
		else CAP.col = { r or 255, g or 255, b or 255, a or 255 } end
		return real.SetDrawColor(r, g, b, a)
	end
	surface.DrawTexturedRect = function(x, y, w, h)
		if CAP.black then return end
		local err = IsErrMat(CAP.mat)
		if CAP.mat and (err or IsIcon(x, y, w, h)) then
			local c = CAP.col
			CAP.icons[#CAP.icons + 1] = { x = x, y = y, w = w, h = h, mat = CAP.mat, err = err, r = c[1], g = c[2], b = c[3], a = c[4] }
			return
		end
		return real.DrawTexturedRect(x, y, w, h)
	end
	surface.DrawTexturedRectUV = function(x, y, w, h, u0, v0, u1, v1)
		if CAP.black then return end
		local err = IsErrMat(CAP.mat)
		if CAP.mat and (err or IsIconUV(x, y, w, h)) then
			local c = CAP.col
			CAP.icons[#CAP.icons + 1] = { x = x, y = y, w = w, h = h, mat = CAP.mat, err = err, r = c[1], g = c[2], b = c[3], a = c[4] }
			return
		end
		return real.DrawTexturedRectUV(x, y, w, h, u0, v0, u1, v1)
	end
	surface.DrawTexturedRectRotated = function(...)
		if CAP.black then return end
		return real.DrawTexturedRectRotated(...)
	end
	draw.SimpleText = function(text, font, x, y, col, xa, ya)
		if CAP.black then return TextSize(text, font) end
		CAP.texts[#CAP.texts + 1] = { f = real.SimpleText, n = 7, args = { text, font, x, y, col, xa, ya }, text = text, x = tonumber(x) or 0, y = tonumber(y) or 0 }
		return TextSize(text, font)
	end
	draw.SimpleTextOutlined = function(text, font, x, y, col, xa, ya, ow, oc)
		if CAP.black then return TextSize(text, font) end
		CAP.texts[#CAP.texts + 1] = { f = real.SimpleTextOutlined, n = 9, args = { text, font, x, y, col, xa, ya, ow, oc }, text = text, x = tonumber(x) or 0, y = tonumber(y) or 0 }
		return TextSize(text, font)
	end
	draw.DrawText = function(text, font, x, y, col, xa)
		if CAP.black then return TextSize(text, font) end
		CAP.texts[#CAP.texts + 1] = { f = real.DrawText, n = 6, args = { text, font, x, y, col, xa }, text = text, x = tonumber(x) or 0, y = tonumber(y) or 0 }
		return TextSize(text, font)
	end
end

local function Finish()
	if real.SetMaterial then
		surface.SetMaterial, surface.SetDrawColor, surface.DrawTexturedRect = real.SetMaterial, real.SetDrawColor, real.DrawTexturedRect
		surface.DrawTexturedRectUV = real.DrawTexturedRectUV
		surface.DrawTexturedRectRotated = real.DrawTexturedRectRotated
		surface.DrawRect = real.DrawRect
		surface.DrawPoly = real.DrawPoly
		if real.DrawLine then surface.DrawLine = real.DrawLine end
		if real.DrawOutlinedRect then surface.DrawOutlinedRect = real.DrawOutlinedRect end
		draw.RoundedBox = real.RoundedBox
		draw.SimpleText, draw.SimpleTextOutlined, draw.DrawText = real.SimpleText, real.SimpleTextOutlined, real.DrawText
	end
	local c = CAP
	CAP = nil
	return c
end

local function Replay(t) t.f(unpack(t.args, 1, t.n)) end

--[[ разбор ]]
local function Overlap(a, b)
	local x1, y1 = math.max(a.x, b.x), math.max(a.y, b.y)
	local x2, y2 = math.min(a.x + a.w, b.x + b.w), math.min(a.y + a.h, b.y + b.h)
	if x2 <= x1 or y2 <= y1 then return 0 end
	return (x2 - x1) * (y2 - y1) / math.min(a.w * a.h, b.w * b.h)
end

local function DistRect(px, py, s)
	local dx = math.max(s.x - px, 0, px - (s.x + s.w))
	local dy = math.max(s.y - py, 0, py - (s.y + s.h))
	return math.sqrt(dx * dx + dy * dy)
end

local function Classify(s, t)
	local txt = string.Trim(tostring(t.text or ""))
	if txt == "" then return end
	local nearTL = t.x <= s.x + s.w * 0.35 and t.y <= s.y + s.h * 0.35
	local hasSlash = string.find(txt, "/", 1, true) ~= nil
	local num = tonumber(txt)
	if not num and not hasSlash then
		local m = string.match(txt, "^(%d+%.?%d*)")
		if m and #txt - #m <= 3 then num = tonumber(m) end
	end
	if nearTL and #txt <= 3 and not hasSlash and (num or #txt == 1) then
		s.key = txt
	elseif hasSlash then
		s.counter = txt
	elseif num then
		s.cd = math.max(s.cd or 0, num)
	else
		local lang = HS2_LangOf()
		local lookup = lang == "pt" and HS2_PT_Lookup or (lang == "es" and HS2_ES_Lookup)
		s.hint = lookup and lookup(txt) or txt
	end
end

--[[ отрисовка ]]
local STATE = {}

local function Fmt(n)
	if n >= 10 then return tostring(math.ceil(n)) end
	return string.format("%.1f", n)
end

local function Chip(text, cx, y, col, above, maxWidth)
	local limit = tonumber(maxWidth) or 220
	text = HS2_FitText and HS2_FitText(text, "HS2_KillerCard_Small", limit - 14, "…") or HS2_UTF8Truncate(text, 24, "…")
	surface.SetFont("HS2_KillerCard_Small")
	local tw, th = surface.GetTextSize(text)
	local cw, ch = tw + 14, th + 4
	local x = math.Clamp(cx - cw * 0.5, 8, ScrW() - cw - 8)
	local yy = above and (y - ch) or y
	draw.RoundedBox(6, x, yy, cw, ch, COL.chip)
	draw.SimpleText(text, "HS2_KillerCard_Small", x + cw * 0.5, yy + ch * 0.5, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function DrawCard(x, y, S, s, st, now)
	local dim = false
	for _, L in ipairs(s.layers) do
		if (L.r or 255) < 150 and (L.g or 255) < 150 and (L.b or 255) < 150 then dim = true end
	end
	local cooling = s.cd and s.cd > 0
	local ready = not dim and not cooling
	local flash = st.ready and math.Clamp(1 - (now - st.ready) / 0.5, 0, 1) or 0
	local edge = ready and COL.edge or COL.edgeOff
	draw.RoundedBox(10, x - 2, y - 2, S + 4, S + 4, Color(edge.r, edge.g, edge.b, math.min(255, edge.a + flash * 85)))
	draw.RoundedBox(9, x, y, S, S, COL.card)
	local pad = math.floor(S * 0.12)
	for _, L in ipairs(s.layers) do
		if L.err or not L.mat then
			-- битая/отсутствующая текстура аддона: наш плейсхолдер нужного размера внутри карточки
			if HS2_AbilIcon then
				HS2_AbilIcon("star", x + pad, y + pad, S - pad * 2, 11, dim or cooling)
			else
				draw.RoundedBox(6, x + pad, y + pad, S - pad * 2, S - pad * 2, Color(70, 82, 108, 200))
			end
		else
			surface.SetMaterial(L.mat)
			if dim or cooling then surface.SetDrawColor(120, 124, 138, 255) else surface.SetDrawColor(L.r, L.g, L.b, L.a) end
			surface.DrawTexturedRect(x + pad, y + pad, S - pad * 2, S - pad * 2)
		end
	end
	if cooling then
		local frac = (st.max and st.max > 0) and math.Clamp(s.cd / st.max, 0, 1) or 1
		local hh = math.floor((S - 4) * frac)
		if hh > 0 then draw.RoundedBox(8, x + 2, y + S - 2 - hh, S - 4, hh, COL.shade) end
		draw.SimpleTextOutlined(Fmt(s.cd), "HS2_KillerCard_CD", x + S * 0.5, y + S * 0.5, COL.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))
	elseif dim then
		draw.RoundedBox(9, x, y, S, S, Color(0, 0, 0, 90))
	end
	if flash > 0 then draw.RoundedBox(9, x, y, S, S, Color(255, 255, 255, 60 * flash)) end
	if s.key then
		surface.SetFont("HS2_KillerCard_Key")
		local tw, th = surface.GetTextSize(s.key)
		local kw, kh = math.max(th + 6, tw + 12), th + 4
		draw.RoundedBox(6, x - 5, y - 5, kw, kh, COL.key)
		draw.SimpleText(s.key, "HS2_KillerCard_Key", x - 5 + kw * 0.5, y - 5 + kh * 0.5, COL.keyText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	if s.counter then
		local txt = string.gsub(s.counter, "%s*/%s*", " / ")
		Chip(txt, x + S * 0.5, y + S + 5, COL.text, false, S * 1.15)
	end
	if s.hint then Chip(s.hint, x + S * 0.5, y - 10, COL.dim, true, S * 1.15) end
end

local function DrawRow(name, slots)
	Fonts()
	local S = CardSize()
	local G = math.floor(S * 0.2)
	local n = #slots
	local W, H = ScrW(), ScrH()
	local TW = n * S + (n - 1) * G
	-- панель способностей — вправо вниз (как просил пользователь для правых HUD)
	local x = math.floor(W - TW - math.floor(S * 0.4))
	local y = H - S - math.floor(S * 0.55)
	local now = RealTime()
	for i, s in ipairs(slots) do
		local id = name .. "#" .. i
		local st = STATE[id]
		if not st then st = {} STATE[id] = st end
		local cd = s.cd
		if cd and cd > 0 then
			if not st.max or not st.last or cd > st.last + 0.3 then st.max = cd end
			st.last = cd
		else
			if st.last and st.last > 0 then st.ready = now end
			st.last = nil
		end
		DrawCard(x, y, S, s, st, now)
		x = x + S + G
	end
end

--[[ r21: кольца в стиле Forsaken для паков, у которых в characters.lua нет списка способностей.
     Иначе у такого киллера не было вообще ничего (скриншот «нет абилок»). ]]
local function SkinHasAbilities()
	local lp = LocalPlayer()
	if not IsValid(lp) then return false end
	local id = lp:GetNWString("HS2_CharID", "")
	local c = HS2_CHARACTERS and HS2_CHARACTERS[id]
	if not c and HS2_CHARACTERS then
		for _, v in pairs(HS2_CHARACTERS) do
			if v.id == id then c = v break end
		end
	end
	return c ~= nil and istable(c.abilities) and #c.abilities > 0
end

local function PushForsakenRings(slots)
	-- вне активного раунда способности не рисуем: иначе кольца висят после раунда и в лобби
	if GetGlobalInt("HS2_State", 0) ~= 1 then return end
	-- у этих персонажей свой родной HUD: наши кольца им не нужны
	local lp = LocalPlayer()
	if IsValid(lp) then
		local cid = lp:GetNWString("HS2_CharID", "")
		if cid == "Michael_Myers" or cid == "killer_michael_myers"
			or cid == "Bendy_RedRawn" or cid == "Herobrine" then return end
	end
	local n = #slots
	if n == 0 then return end
	local S = math.Clamp(math.floor(ScrH() * 0.075), 56, 96)
	local gap = math.floor(S * 0.35)
	local total = n * S + (n - 1) * gap
	local x = ScrW() - total - 24
	local y = ScrH() - S - 44

	for i, s in ipairs(slots) do
		local cx, cy = x + S / 2, y + S / 2
		local cooling = (s.cd or 0) > 0
		if HS2_HUDRing then HS2_HUDRing(cx, cy, S / 2, 100 + i * 13, cooling and 170 or 235) end

		-- сначала иконка (при кд — еле видна), потом крупные секунды в центре
		if cooling then surface.SetAlphaMultiplier(0.2) end
		local drew = false
		for _, L in ipairs(s.layers) do
			if not L.err and L.mat then
				surface.SetMaterial(L.mat)
				surface.SetDrawColor(255, 255, 255, 255)
				surface.DrawTexturedRect(cx - S * 0.28, cy - S * 0.28, S * 0.56, S * 0.56)
				drew = true
				break
			end
		end
		if not drew and HS2_AbilIcon then
			HS2_AbilIcon("star", cx - S * 0.3, cy - S * 0.3, S * 0.6, i * 7, false)
		end
		if cooling then surface.SetAlphaMultiplier(1) end

		if cooling then
			local cd = s.cd or 0
			local txt = cd >= 10 and tostring(math.ceil(cd)) or string.format("%.1f", cd)
			draw.SimpleTextOutlined(txt, "HS2_KillerCard_Key", cx, cy, Color(245, 245, 245, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))
		end

		local kc = cooling and Color(190, 190, 190, 170) or Color(240, 240, 240, 250)
		if s.key and s.key ~= "" then
			draw.SimpleTextOutlined(s.key, "HS2_KillerCard_Key", cx, y - 12, kc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))
		end
		local sub = cooling and Fmt(s.cd) or s.hint
		if sub and sub ~= "" then
			draw.SimpleTextOutlined(sub, "HS2_KillerCard_Small", cx, y + S + 12, kc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))
		end
		x = x + S + gap
	end
end

local function Present(name, cap)
	local forsaken = GetConVarString("hs2_hud_skin") == "forsaken"
	if cap.black then return end -- весь родной интерфейс пака убран по просьбе
	if #cap.icons == 0 then
		if not forsaken then
			for _, t in ipairs(cap.texts) do Replay(t) end
		end
		return
	end
	local slots = {}
	for _, ic in ipairs(cap.icons) do
		local hit
		for _, s in ipairs(slots) do
			if Overlap(s, ic) > 0.5 then hit = s break end
		end
		if hit then
			hit.layers[#hit.layers + 1] = ic
		else
			slots[#slots + 1] = { x = ic.x, y = ic.y, w = ic.w, h = ic.h, layers = { ic } }
		end
	end
	table.sort(slots, function(a, b) return a.x < b.x end)
	for _, t in ipairs(cap.texts) do
		local best, bd
		for _, s in ipairs(slots) do
			local d = DistRect(t.x, t.y, s)
			if d <= math.max(s.w, s.h) * 0.6 and (not bd or d < bd) then best, bd = s, d end
		end
		if best then Classify(best, t) else Replay(t) end
	end
	if forsaken then
		-- кольца рисует сам скин (в них есть отсчёт кд); здесь — только запасной путь
		local lp = LocalPlayer()
		local isKiller = IsValid(lp) and lp:Team() == TEAM_HS_KILLER
		if isKiller and not SkinHasAbilities() then
			PushForsakenRings(slots)
			HS2_PackRingsAt = RealTime()
		elseif not isKiller and not SkinHasAbilities() then
			PushForsakenRings(slots)
		end
	else
		DrawRow(name, slots)
	end
end

--[[ обёртка хуков ]]
local lastErr = 0
local function OnErr(e)
	if RealTime() - lastErr > 5 then
		lastErr = RealTime()
		ErrorNoHalt("[HS2 killer HUD] " .. tostring(e) .. "\n")
	end
end

local WRAPPED = setmetatable({}, { __mode = "k" })

-- Майерс — самодостаточный SWEP-киллер со своим красивым HUD и подсказками:
-- ничего не перехватываем и не перерисовываем, иначе его интерфейс смешивался с нашим.
local function IsMyersClient()
	local lp = LocalPlayer()
	if not IsValid(lp) then return false end
	local id = lp:GetNWString("HS2_CharID", "")
	return id == "Michael_Myers" or id == "killer_michael_myers"
end

--[[ r51: ХИТБОКСЫ.
     hs2_cl_hitboxes 1 — постоянные боксы всех игроков;
     hs2_cl_own_hitbox 1 — только свой локальный хитбокс;
     hs2_cl_attack_hitboxes 1 — объёмы атак и способностей обоих команд. ]]
local hbCv = CreateClientConVar("hs2_cl_hitboxes", "0", true, false,
	"HS2: показывать хитбоксы всех игроков")
local ownCv = CreateClientConVar("hs2_cl_own_hitbox", "0", true, false,
	"HS2: показывать только свой хитбокс игрока")
local attackCv = CreateClientConVar("hs2_cl_attack_hitboxes", "1", true, false,
	"HS2: показывать хитбоксы атак и способностей")
local function AttackVolumeTime() return math.Clamp(GetConVarNumber("hs2_attack_hitbox_time",1),0.1,5) end

local HIT_UNTIL = {}
local ATTACK_VOLUME = nil
local HB_COL = {
	[TEAM_HS_KILLER] = Color(235, 60, 55, 220),
	[TEAM_HS_SURVIVOR] = Color(90, 200, 255, 210),
}

net.Receive("HS2_AttackVolumeFX", function()
	local kind=net.ReadUInt(2)
	local owner=net.ReadEntity()
	local offset=net.ReadVector()
	local yaw=net.ReadFloat()
	local yawOffset=net.ReadFloat()
	local pitch=net.ReadFloat()
	local mins=net.ReadVector()
	local maxs=net.ReadVector()
	local hold=math.Clamp(net.ReadFloat(),0.1,5)
	ATTACK_VOLUME={kind=kind,owner=owner,offset=offset,yaw=yaw,yawOffset=yawOffset,pitch=pitch,mins=mins,maxs=maxs,untilTime=CurTime()+hold}
end)

net.Receive("HS2_HitboxFX", function()
	local a = net.ReadEntity()
	local v = net.ReadEntity()
	if a == LocalPlayer() then hook.Run("HS2_ClientConfirmedHit") end
	local t = CurTime() + AttackVolumeTime()
	if IsValid(a) then HIT_UNTIL[a] = t end
	if IsValid(v) then HIT_UNTIL[v] = t end
	if ATTACK_VOLUME then ATTACK_VOLUME.untilTime=math.max(ATTACK_VOLUME.untilTime,t) end
end)

local function DrawHull(ply, col, ignoreZ)
	local ang = Angle(0,ply:GetAngles().y,0)
	render.DrawWireframeBox(ply:GetPos(), ang, ply:OBBMins(), ply:OBBMaxs(), col, ignoreZ == true)
end

local function CanDrawPlayerHull(ply)
	local me=LocalPlayer()
	return ply~=me or (IsValid(me) and me:ShouldDrawLocalPlayer())
end

local function ResolveAttackVolume(volume)
	if not volume.owner then return volume end
	local owner=volume.owner
	if not IsValid(owner) then return end
	local yaw=volume.kind==2 and owner:GetAngles().y or owner:EyeAngles().y+volume.yawOffset
	local basis=Angle(0,yaw,0)
	local offset=volume.offset
	local origin=owner:GetPos()+basis:Forward()*offset.x+basis:Right()*offset.y+Vector(0,0,offset.z)
	return {kind=volume.kind,origin=origin,angle=Angle(volume.pitch,yaw,0),mins=volume.mins,maxs=volume.maxs}
end

local function DrawAttackVolume(volume,col)
	if volume.kind==1 then
		render.DrawWireframeSphere(volume.origin,volume.maxs.x,16,12,col,false)
	else
		render.DrawWireframeBox(volume.origin,volume.angle,volume.mins,volume.maxs,col,true)
	end
end

local function CurrentAttackVolume(ply)
	local weapon=ply:GetActiveWeapon()
	if IsValid(weapon) and isfunction(weapon.GetMeleeVolume) then return weapon:GetMeleeVolume() end
	if isfunction(HS2_MeleeVolume) then return HS2_MeleeVolume(ply) end
end

hook.Add("PostDrawTranslucentRenderables", "HS2_HitboxDraw", function(depth, sky)
	if depth or sky then return end
	if GetGlobalInt("HS2_State", 0) ~= 1 then
		HIT_UNTIL = {}
		ATTACK_VOLUME = nil
		return
	end
	local on = hbCv:GetBool()
	local me = LocalPlayer()
	local now = CurTime()

	-- постоянный показ: все игроки
	if on then
		for _, ply in ipairs(player.GetAll()) do
			if IsValid(ply) and ply:Alive() and CanDrawPlayerHull(ply) then
				DrawHull(ply, HB_COL[ply:Team()] or Color(200, 200, 200, 180), true)
			end
		end
	end

	if ownCv:GetBool() and not on and IsValid(me) and me:Alive() and me:ShouldDrawLocalPlayer() then
		DrawHull(me,HB_COL[me:Team()] or Color(120,255,160,220),true)
	end

	-- подсветка после попадания: секунда, цвет — ярче обычного
	for ply, untilT in pairs(HIT_UNTIL) do
		if not IsValid(ply) or now > untilT then
			HIT_UNTIL[ply] = nil
		else
			if CanDrawPlayerHull(ply) then DrawHull(ply, Color(255, 210, 60, 255)) end
		end
	end

	-- r21: attack and ability volumes follow their owner for one second, then disappear.
	if ATTACK_VOLUME and (now>ATTACK_VOLUME.untilTime or not IsValid(ATTACK_VOLUME.owner)) then ATTACK_VOLUME=nil end
	if not IsValid(me) or not me:Alive() or not attackCv:GetBool() then return end
	if ATTACK_VOLUME then
		local volume=ResolveAttackVolume(ATTACK_VOLUME)
		if volume then DrawAttackVolume(volume,Color(255,140,60,190)) else ATTACK_VOLUME=nil end
	elseif on then
		local vol=CurrentAttackVolume(me)
		if vol then DrawAttackVolume(vol,Color(255,140,60,190)) end
	end
end)

local function Wrap(name, fn)
	local w = function(...)
		if CAP or not cv:GetBool() or IsMyersClient() then return fn(...) end
		Begin(BLACKOUT[name])
		local ok, r1, r2 = xpcall(fn, OnErr, ...)
		local cap = Finish()
		if cap then xpcall(Present, OnErr, name, cap) end
		if ok then return r1, r2 end
	end
	WRAPPED[w] = true
	return w
end

local function Rewrap()
	local all = hook.GetTable()
	local t = all and all.HUDPaint
	if not istable(t) then return end
	for name in pairs(SET) do
		local fn = t[name]
		if isfunction(fn) and not WRAPPED[fn] then hook.Add("HUDPaint", name, Wrap(name, fn)) end
	end
end
-- r43: сброс кэша карточек и переустановка обёрток на старте раунда (виден Rewrap)
function HS2_KillerHudResetCache()
	S_CACHE = nil
	Rewrap()
end

hook.Add("HS2_ClientRoundStart", "HS2_KillerHudReset", function()
	HS2_KillerHudResetCache()
end)

hook.Add("HS2_ClientRoundStart", "HS2_HitboxReset", function()
	HIT_UNTIL = {}
	ATTACK_VOLUME = nil
end)


timer.Create("HS2_KillerHudSkin", 3, 0, Rewrap)
hook.Add("InitPostEntity", "HS2_KillerHudSkin", function() timer.Simple(1, Rewrap) end)
timer.Simple(0, Rewrap)

--[[ Herobrine: родной HUD пака, но сдвинутый вправо вниз (не перерисовываем в карточки).
     Во время его HUDPaint сдвигаем только X текстурных rect'ов; Y уже у нижнего края. ]]
local SHIFTED = setmetatable({}, { __mode = "k" })
local function ShiftHerobrine()
	local t = hook.GetTable().HUDPaint
	local fn = t and t["RPP_Herobrine_CooldownHUD"]
	if not isfunction(fn) or SHIFTED[fn] then return end
	local w = function(...)
		local W, H = ScrW(), ScrH()
		local Icon = H * 0.15
		local off = math.max(0, W * 0.5 - Icon - math.floor(H * 0.03))
		local rUV, rR = surface.DrawTexturedRectUV, surface.DrawTexturedRect
		surface.DrawTexturedRectUV = function(x, y, ww, hh, a, b, c, d) return rUV(x + off, y, ww, hh, a, b, c, d) end
		surface.DrawTexturedRect = function(x, y, ww, hh) return rR(x + off, y, ww, hh) end
		local ok, err = pcall(fn, ...)
		surface.DrawTexturedRectUV, surface.DrawTexturedRect = rUV, rR
		if not ok then ErrorNoHalt("[HS2 Herobrine HUD] " .. tostring(err) .. "\n") end
	end
	SHIFTED[w] = true
	hook.Add("HUDPaint", "RPP_Herobrine_CooldownHUD", w)
end
hook.Add("InitPostEntity", "HS2_HerobrineShift", function() timer.Simple(1, ShiftHerobrine) end)
timer.Create("HS2_HerobrineShift", 3, 0, ShiftHerobrine)
timer.Simple(0, ShiftHerobrine)

--[[ ненавязчивые подсказки киллеру снизу справа ]]
local function HintLine(txt, y)
	draw.SimpleTextOutlined(txt, HS2_UI and HS2_UI.fontSmall or "DermaDefault",
		ScrW() - 14, ScrH() - y, Color(200, 205, 220, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM, 1, Color(0, 0, 0, 150))
end

hook.Add("HUDPaint", "HS2_KillerHints", function()
	local lp = LocalPlayer()
	if not IsValid(lp) or not lp:Alive() or lp:Team() ~= TEAM_HS_KILLER then return end

	local y = 6

	-- у Майерса ночное зрение переехало на V (F занята хваткой пака)
	if lp:GetNWString("HS2_CharID", "") == "Michael_Myers" then
		HintLine(HS2_TR and HS2_TR("V — ночное зрение · F — хватка", "V — night vision · F — grab") or "V — night vision · F — grab", y)
	end
end)
