--[[ HS2 МЕНЮ ПЕРСОНАЖЕЙ в духе Forsaken — отдельное окно. Иконки «Персонажи» (с эмоциями) / «Магазин»
     O-меню закрывают O-меню и открывают это окно на нужном разделе; крестик или Esc возвращают в O-меню.
     hs2_chars [killer|survivor|emote|shop] открывает окно из консоли. Разделы: Киллеры / Выжившие / Эмоции /
     Магазин (всё, что ещё не куплено).
     Слева список, в центре модель (крутится мышью), справа описание, способности и характеристики,
     внизу слева — «Купить» / «Выбрать». Деньги, покупки и выбор — через экономику режима (init.lua),
     сервер проверяет каждую покупку. Цены — конвары hs2_price_<id> (P-меню → «Магазин и эмоции»). ]]

function HS2_PriceCV(id)
	return "hs2_price_" .. string.lower(id)
end

-- конвары цен: платные персонажи characters.lua + все эмоции
HS2_PRICE_CVARS = {}
do
	local flags = bit.bor(FCVAR_REPLICATED, SERVER and FCVAR_ARCHIVE or 0)
	local function Make(id, price)
		local name = HS2_PriceCV(id)
		HS2_DEFAULTS[name] = tostring(math.floor(price))
		CreateConVar(name, HS2_DEFAULTS[name], flags, "Shop price: " .. id, 0, 1000000)
		HS2_PRICE_CVARS[name] = id
	end
	local function MakeCharacterPrices()
		for id, c in pairs(HS2_CHARACTERS or {}) do
			if (tonumber(c.price) or 0) > 0 and not c.candyCost and not HS2_PRICE_CVARS[HS2_PriceCV(id)] then
				Make(id, c.price)
			end
		end
	end
	MakeCharacterPrices()
	if CLIENT then hook.Add("HS2_PillPacksLoaded", "HS2_CharacterPrices", MakeCharacterPrices) end
	for _, e in ipairs(HS2_EMOTES or {}) do Make(e.id, e.price or 0) end
end

-- цена предмета: конфетные — из таблицы персонажа, остальные — из конвара
function HS2_ItemPrice(id)
	local c = (HS2_CHARACTERS and HS2_CHARACTERS[id]) or (HS2_EMOTE_BY_ID and HS2_EMOTE_BY_ID[id])
	if c and c.candyCost then return math.max(0, math.floor(tonumber(c.price) or 0)) end
	local cv = GetConVar(HS2_PriceCV(id))
	if cv then return math.max(0, math.floor(cv:GetFloat())) end
	return c and math.max(0, math.floor(tonumber(c.price) or 0)) or 0
end

function HS2_IsCandyCost(id)
	local c = HS2_CHARACTERS and HS2_CHARACTERS[id]
	return c and c.candyCost == true
end

if SERVER then
	util.AddNetworkString("HS2_CharMenuReq")
	util.AddNetworkString("HS2_CharMenuData")

	function HS2.SendCharMenu(ply)
		if not IsValid(ply) then return end
		local p = HS2.GetProfile(ply)
		local t = {
			money = p.money, malice = p.malice, candy = math.floor(tonumber(p.candy) or 0), owned = {}, lvl = {},
			eq_s = p.equipped.survivor, eq_k = p.equipped.killer, emotes = {}, wheel = {},
		}
		for id, v in pairs(p.owned) do if v then t.owned[id] = true end end
		for id, xp in pairs(p.chars) do t.lvl[id] = HS2.GetLevel(xp) end
		for id in pairs(HS2_EMOTE_BY_ID) do
			if HS2.EmoteOwned(p, id) then t.emotes[id] = true end
		end
		for i = 1, HS2_EMOTE_SLOTS do t.wheel[i] = HS2.WheelSlot(p, i) end

		net.Start("HS2_CharMenuData")
		net.WriteTable(t)
		net.Send(ply)
	end

	net.Receive("HS2_CharMenuReq", function(len, ply)
		if (ply.HS2_CMReq or 0) > CurTime() then return end
		ply.HS2_CMReq = CurTime() + 0.3
		HS2.SendCharMenu(ply)
	end)

	hook.Add("PlayerInitialSpawn", "HS2_CharMenuData", function(ply)
		if ply:IsBot() then return end
		-- An explicit request already sent the profile. Keep the fallback for
		-- clients that have not requested it by the end of the spawn delay.
		timer.Simple(4, function()
			if IsValid(ply) and not ply.HS2_CMReq then HS2.SendCharMenu(ply) end
		end)
	end)

	return
end

--[[ КЛИЕНТ ]]

local CM = { tab = "killer", sel = {}, confirm = nil }
HS2_CharMenu = CM

local C = {
	paper = Color(214, 196, 156), paperHi = Color(236, 220, 176), ink = Color(14, 12, 18),
	shadow = Color(40, 90, 210), yellow = Color(240, 200, 70), purple = Color(110, 70, 190),
	red = Color(210, 60, 55), green = Color(120, 190, 110), grey = Color(160, 152, 140),
	navy = Color(29, 25, 53), ice = Color(196, 233, 242), white = Color(240, 236, 226),
}

do
	local fam = (HS2_FONT_CFG and HS2_FONT_CFG.family) or "HS2 Pangolin"
	surface.CreateFont("HS2_CM_Big", { extended = true, font = fam, size = 40, weight = 700 })
	surface.CreateFont("HS2_CM_Tab", { extended = true, font = fam, size = 30, weight = 700 })
	surface.CreateFont("HS2_CM_Mid", { extended = true, font = fam, size = 23, weight = 700 })
	surface.CreateFont("HS2_CM_Small", { extended = true, font = fam, size = 18, weight = 700 })
end

local function L(ru, en, pt, es)
	if HS2_TR then return HS2_TR(ru, en, pt, es) end
	local lang = HS2_LangOf and HS2_LangOf(LocalPlayer()) or "ru"
	if lang == "es" then return es or en or ru or "" end
	if lang == "pt" then return pt or en or ru or "" end
	if lang == "en" then return en or ru or "" end
	return ru or en or ""
end

local function Snd(k) if HS2_PlayUISound then HS2_PlayUISound(k) end end

-- r16: кнопки окна — в цветах O-меню (тёмный обод + фиолетовая заливка, как иконки icon_*.png)
local function Btn(x, y, w, h, active, seed)
	HS2_IconPlate(x, y, w, h, active, seed)
end

local function Shift(pts, dx, dy)
	local o = {}
	for i, v in ipairs(pts) do o[i] = { x = v.x + dx, y = v.y + dy } end
	return o
end

-- плашка: синяя тень -> чёрный рваный контур -> плоская заливка
local function Plate(x, y, w, h, fill, a, seed)
	a = a or 255
	draw.NoTexture()
	surface.SetDrawColor(C.shadow.r, C.shadow.g, C.shadow.b, a * 0.9)
	surface.DrawPoly(Shift(HS2_HandPoly(x, y, w, h, seed, 2), 5, 5))
	surface.SetDrawColor(C.ink.r, C.ink.g, C.ink.b, a)
	surface.DrawPoly(HS2_HandPoly(x - 3, y - 3, w + 6, h + 6, seed + 100, 2))
	surface.SetDrawColor(fill.r, fill.g, fill.b, a)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, seed, 2))
end

-- рисование с увеличением от центра панели (наведение)
local function Grow(pnl, g, w, h, fn)
	local s = 1 + 0.08 * g
	if s < 1.002 then fn() return end
	local x, y = pnl:LocalToScreen(w / 2, h / 2)
	local m = Matrix()
	m:Translate(Vector(x, y, 0))
	m:Scale(Vector(s, s, 1))
	m:Translate(Vector(-x, -y, 0))
	local old = DisableClipping(true)
	cam.PushModelMatrix(m, true)
	fn()
	cam.PopModelMatrix()
	DisableClipping(old)
end

local function Data() return HS2_CharData or {} end

function HS2_CharMenuRequest()
	net.Start("HS2_CharMenuReq")
	net.SendToServer()
end

net.Receive("HS2_CharMenuData", function()
	HS2_CharData = net.ReadTable()
	if IsValid(CM.frame) and CM.Refresh then CM.Refresh() end
end)

-- «Магазин»: ключ строки — "раздел:id"; Cur() отдаёт настоящий раздел и id выбранного
local function Cur()
	local key = CM.sel[CM.tab]
	if CM.tab ~= "shop" or not key then return CM.tab, key end
	return string.match(key, "^(%a+):(.+)$")
end

local function Owned(tab, id)
	local d = Data()
	if tab == "emote" then return istable(d.emotes) and d.emotes[id] == true end
	return istable(d.owned) and d.owned[id] == true
end

-- списки вкладок
local function CharList(role)
	local out = {}
	local eventOn = HS2_HalloweenOn and HS2_HalloweenOn()
	for id, c in pairs(HS2_CHARACTERS or {}) do
		-- ивент-персонаж скрыт, пока ивент выключен (купленный остаётся — его можно выбрать)
		if c.role == role and not (c.eventOnly and not eventOn and not Owned(role, id)) then out[#out + 1] = id end
	end
	table.sort(out, function(a, b)
		local pa, pb = HS2_ItemPrice(a), HS2_ItemPrice(b)
		if pa ~= pb then return pa < pb end
		return (HS2_CHARACTERS[a].name or a) < (HS2_CHARACTERS[b].name or b)
	end)
	return out
end

local function ItemsOf(tab)
	if tab == "emote" then
		local out = {}
		for _, e in ipairs(HS2_EMOTES) do out[#out + 1] = e.id end
		return out
	end
	return CharList(tab)
end

local function Equipped(tab, id)
	local d = Data()
	if tab == "killer" then return d.eq_k == id end
	if tab == "survivor" then return d.eq_s == id end
	for i = 1, HS2_EMOTE_SLOTS do
		if istable(d.wheel) and d.wheel[i] == id then return true, i end
	end
	return false
end

-- всё, что ещё не куплено (запрещённые пиллы не продаются)
local function ShopItems()
	local out = {}
	for _, t in ipairs({ "killer", "survivor", "emote" }) do
		for _, id in ipairs(ItemsOf(t)) do
			if not Owned(t, id) and (t == "emote" or not (HS2.IsCharBanned and HS2.IsCharBanned(id))) then out[#out + 1] = t .. ":" .. id end
		end
	end
	return out
end

local function ItemName(tab, id)
	if tab == "emote" then return HS2_EmoteName(HS2_EMOTE_BY_ID[id], LocalPlayer()) end
	local c = HS2_CHARACTERS[id]
	return c and HS2_CharName(c, LocalPlayer()) or id
end

-- характеристики: из конваров режима (общие для роли), персонаж может переопределить через stats = { ... }
local function StatsOf(id)
	local c = HS2_CHARACTERS[id] or {}
	local s = istable(c.stats) and c.stats or {}
	local N = HS2_CVN
	if c.role == "killer" then
		return {
			{ L("Бег", "Run"), s.run or N("hs2_killer_speed_kmh", 38.5), 60, L("км/ч", "km/h") },
			{ L("Ходьба", "Walk"), s.walk or N("hs2_kl_walk_kmh", 7), 30, L("км/ч", "km/h") },
			{ L("Выносливость", "Stamina"), s.stamina or N("hs2_stamina_killer", 110), 200, "" },
			{ L("Расход на бегу", "Sprint drain"), s.drain or N("hs2_sprint_drain_killer", 9.5), 30, L("/с", "/s") },
			{ L("Восстановление", "Regen"), s.regen or N("hs2_stamina_regen_killer", 21), 50, L("/с", "/s") },
		}
	end
	return {
		{ L("Бег", "Run"), s.run or N("hs2_sv_run_kmh", 37), 60, L("км/ч", "km/h") },
		{ L("Ходьба", "Walk"), s.walk or N("hs2_sv_walk_kmh", 14), 30, L("км/ч", "km/h") },
		{ L("Выносливость", "Stamina"), s.stamina or N("hs2_stamina_survivor", 100), 200, "" },
		{ L("Расход на бегу", "Sprint drain"), s.drain or N("hs2_sprint_drain", 10), 30, L("/с", "/s") },
		{ L("Восстановление", "Regen"), s.regen or N("hs2_stamina_regen", 20), 50, L("/с", "/s") },
	}
end

-- способности: из characters.lua (формат — в шапке файла; HS2_AbilityText) + общие для роли
local function AbilitiesOf(id)
	local c = HS2_CHARACTERS[id] or {}
	local out = {}
	if c.role == "killer" then
		out[#out + 1] = { L("ЛКМ — удар", "LMB — hit"), string.format(L("Бьёт выжившего перед собой. Перезарядка %s с", "Hits a survivor in front. Cooldown %s s"), HS2_CVN("hs2_pill_m1_cd", 1.5)), "claw" }
		if c.climb then out[#out + 1] = { L("ПКМ у стены — лезть вверх", "RMB at a wall — climb"), L("Ползёт по стене, пока зажата ПКМ", "Climbs while RMB is held"), "ladder" } end
	else
		out[#out + 1] = { L("Shift — бег", "Shift — sprint"), L("Тратит выносливость, на нуле — одышка", "Uses stamina"), "run" }
		if HS2_CVN("hs2_flash_enabled", 1) ~= 0 then out[#out + 1] = { L("F — фонарик", "F — flashlight"), L("Светит вперёд с тенями", "Casts shadows"), "torch" } end
	end
	for _, a in ipairs(istable(c.abilities) and c.abilities or {}) do
		if isstring(a) or istable(a) then
			local t, d = HS2_AbilityText(a)
			out[#out + 1] = { t, d, HS2_AbilIconKey and HS2_AbilIconKey(a) or "star" }
		end
	end
	return out
end

local function Close()
	if IsValid(CM.frame) then CM.frame:Remove() end
	CM.frame = nil
end
HS2_CloseCharMenu = Close

local function Send(name, a, b)
	net.Start(name)
	if name == "HS2_EmoteSlot" then
		net.WriteUInt(a, 4)
		net.WriteString(b or "")
	else
		net.WriteString(a)
	end
	net.SendToServer()
end

-- r19 (j): свой перенос строк вместо DLabel SetWrap + AutoStretchVertical (тот пересчитывал высоту
-- с опозданием на кадр -> блоки «Способности / Характеристики» прыгали и налезали друг на друга).
-- Строки и высота считаются из ширины самой панели; SetTall только когда высота реально изменилась.
local function WrapLines(text, font, w)
	surface.SetFont(font)
	local lines = {}
	for para in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do
		local cur = ""
		for word in para:gmatch("%S+") do
			local t = cur == "" and word or (cur .. " " .. word)
			if cur ~= "" and surface.GetTextSize(t) > w then
				lines[#lines + 1] = cur
				cur = word
			else
				cur = t
			end
		end
		lines[#lines + 1] = cur
	end
	local _, lh = surface.GetTextSize("Ag")
	return lines, lh
end

-- ширина под текст до первого PerformLayout (у DScrollPanel ещё может быть 0)
local function WidthHint(parent, used)
	local pw = IsValid(parent) and parent:GetWide() or 0
	if pw < 120 then pw = math.floor(ScrW() * 0.3) end
	return math.max(80, pw - used - 18)
end

local function Lbl(parent, text, font, col, top, left)
	local l = vgui.Create("Panel", parent)
	l:Dock(TOP)
	l:DockMargin(left or 18, top or 4, 22, 0)
	l.text, l.font, l.col, l.ww = text or "", font, col or C.ink, -1
	local function Re(s, w)
		if w < 20 or w == s.ww then return end
		s.ww = w
		s.lines, s.lh = WrapLines(s.text, s.font, w)
		local h = math.max(1, #s.lines) * s.lh
		if s:GetTall() ~= h then s:SetTall(h) end
	end
	Re(l, WidthHint(parent, (left or 18) + 22))
	l.PerformLayout = function(s, w) Re(s, w) end
	l.Paint = function(s)
		for i, ln in ipairs(s.lines or {}) do draw.SimpleText(ln, s.font, 0, (i - 1) * s.lh, s.col) end
	end
	return l
end

-- r19 (g)+(j): строка способности — рисованная иконка 44 px слева, справа имя и описание с переносом
local ICO = 44
local function AbilRow(parent, title, desc, icon, seed)
	local p = vgui.Create("Panel", parent)
	p:Dock(TOP)
	p:DockMargin(18, 8, 22, 0)
	p.ww = -1
	local dcol = Color(60, 50, 60)
	local function Re(s, w)
		if w < 20 or w == s.ww then return end
		s.ww = w
		local tw = math.max(40, w - ICO - 12)
		s.tl, s.tlh = WrapLines(title, "HS2_CM_Mid", tw)
		if desc ~= "" then s.dl, s.dlh = WrapLines(desc, "HS2_CM_Small", tw) else s.dl, s.dlh = {}, 0 end
		local h = math.max(ICO + 4, #s.tl * s.tlh + 2 + #s.dl * s.dlh)
		if s:GetTall() ~= h then s:SetTall(h) end
	end
	Re(p, WidthHint(parent, 40))
	p.PerformLayout = function(s, w) Re(s, w) end
	p.Paint = function(s)
		if HS2_AbilIcon then HS2_AbilIcon(icon or "star", 2, 2, ICO - 2, seed) end
		local x, y = ICO + 12, 0
		for _, ln in ipairs(s.tl or {}) do draw.SimpleText(ln, "HS2_CM_Mid", x, y, C.ink) y = y + s.tlh end
		y = y + 2
		for _, ln in ipairs(s.dl or {}) do draw.SimpleText(ln, "HS2_CM_Small", x, y, dcol) y = y + s.dlh end
	end
	return p
end

local function StatBar(parent, label, val, max, unit, seed)
	local p = vgui.Create("Panel", parent)
	p:Dock(TOP)
	p:DockMargin(18, 4, 22, 0)
	p:SetTall(30)
	p.Paint = function(s, w, h)
		draw.SimpleText(label, "HS2_CM_Small", 0, h / 2, C.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local bx, bw = math.floor(w * 0.42), math.floor(w * 0.58) - 4
		draw.NoTexture()
		surface.SetDrawColor(C.ink.r, C.ink.g, C.ink.b, 255)
		surface.DrawPoly(HS2_HandPoly(bx - 2, 6, bw + 4, h - 12, seed + 3, 1))
		surface.SetDrawColor(C.paperHi.r, C.paperHi.g, C.paperHi.b, 255)
		surface.DrawPoly(HS2_HandPoly(bx, 8, bw, h - 16, seed + 5, 1))
		local f = math.Clamp(val / max, 0.03, 1)
		surface.SetDrawColor(C.shadow.r, C.shadow.g, C.shadow.b, 255)
		surface.DrawRect(bx + 2, 10, math.floor((bw - 4) * f), h - 20)
		draw.SimpleText(string.format("%g %s", math.Round(val, 1), unit), "HS2_CM_Small", bx + bw - 6, h / 2, C.ink, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

local function Header(parent, text, top)
	local p = vgui.Create("Panel", parent)
	p:Dock(TOP)
	p:DockMargin(12, top or 14, 22, 2)
	p:SetTall(34)
	p.Paint = function(s, w, h)
		surface.SetFont("HS2_CM_Mid")
		local tw = surface.GetTextSize(text)
		Plate(6, 3, tw + 24, h - 8, C.yellow, 255, #text + 31)
		draw.SimpleText(text, "HS2_CM_Mid", 18, h / 2 - 1, C.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

--[[ ПРАВАЯ КОЛОНКА ]]
local function BuildInfo()
	local info = CM.info
	if not IsValid(info) then return end
	info:Clear()

	local tab, id = Cur()
	if not id then return end

	local top = vgui.Create("Panel", info)
	top:Dock(TOP)
	top:SetTall(14)

	Lbl(info, ItemName(tab, id), "HS2_CM_Big", C.ink, 4)

	if tab == "emote" then
		local e = HS2_EMOTE_BY_ID[id]
		local description = L("Жест проигрывается один раз", "Plays once")
		if e.pair then
			description = L("Партнёр смотрит на тебя и выбирает «Присоединиться» в колесе эмоций.",
				"Your partner looks at you and selects Join emote in their wheel.")
		elseif e.loop then description = L("Танец повторяется до отмены или лимита", "Loops until cancelled or timed out") end
		Lbl(info, description, "HS2_CM_Small", C.ink, 6)
		if e.snd or e.snd0 then
			local preview = HS2.EmotePreview
			local b = vgui.Create("DButton", info)
			b:SetText("")
			b:Dock(TOP)
			b:DockMargin(14, 8, 18, 0)
			b:SetTall(40)
			b.Paint = function(s, w, h)
				local playing = preview.Active(CM.frame, e)
				Btn(2, 2, w - 4, h - 4, playing or s:IsHovered(), 118)
				local label = playing and L("Остановить", "Stop preview") or L("Прослушать", "Preview sound")
				draw.SimpleText(label, "HS2_CM_Small", w / 2, h / 2, C.white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			b.DoClick = function() preview.Toggle(CM.frame, e) end
		end

		Header(info, L("Колесо эмоций (G)", "Emote wheel (G)"))
		Lbl(info, L("ЛКМ по слоту — поставить выбранную эмоцию, ПКМ — очистить слот.", "LMB on a slot — put the selected emote, RMB — clear."), "HS2_CM_Small", C.ink, 2)

		local grid = vgui.Create("Panel", info)
		grid:Dock(TOP)
		grid:DockMargin(14, 10, 18, 10)
		grid:SetTall(4 * 58)
		grid.PerformLayout = function(s, w, h)
			for i, b in ipairs(s.btns or {}) do
				local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
				b:SetPos(col * math.floor(w / 2), row * 58)
				b:SetSize(math.floor(w / 2) - 6, 52)
			end
		end
		grid.btns = {}
		for i = 1, HS2_EMOTE_SLOTS do
			local b = vgui.Create("DButton", grid)
			b:SetText("")
			b.g = 0
			b.OnCursorEntered = function() Snd("hover") end
			b.Paint = function(s, w, h)
				s.g = Lerp(math.Clamp(FrameTime() * 14, 0, 1), s.g, s:IsHovered() and 1 or 0)
				local wid = istable(Data().wheel) and Data().wheel[i] or ""
				local em = HS2_EMOTE_BY_ID[wid]
				Grow(s, s.g * 0.6, w, h, function()
					Btn(4, 4, w - 12, h - 12, em and wid == id, 120 + i)
					draw.SimpleText(tostring(i), "HS2_CM_Small", 14, h / 2 - 2, Color(C.yellow.r, C.yellow.g, C.yellow.b, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					draw.SimpleText(em and HS2_EmoteName(em) or L("пусто", "empty"), "HS2_CM_Small", w / 2 + 6, h / 2 - 2,
						Color(C.white.r, C.white.g, C.white.b, em and 255 or 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end)
			end
			b.DoClick = function()
				if not Owned("emote", id) then Snd("error") return end
				Snd("equip")
				Send("HS2_EmoteSlot", i, id)
			end
			b.DoRightClick = function()
				Snd("click")
				Send("HS2_EmoteSlot", i, "")
			end
			grid.btns[i] = b
		end
		return
	end

	local c = HS2_CHARACTERS[id]
	local lvl = istable(Data().lvl) and Data().lvl[id]
	local role = c.role == "killer" and L("Киллер", "Killer") or L("Выживший", "Survivor")
	Lbl(info, role .. (lvl and ("  ·  " .. L("уровень ", "level ") .. lvl) or ""), "HS2_CM_Small", C.ink, 0)
	local cdesc = HS2_CharDesc and HS2_CharDesc(c, LocalPlayer()) or L(c.desc or "", c.desc_en or c.desc or "")
	if cdesc ~= "" then Lbl(info, cdesc, "HS2_CM_Mid", C.ink, 10) end

	Header(info, L("Способности", "Abilities"))
	for i, a in ipairs(AbilitiesOf(id)) do AbilRow(info, a[1] or "", a[2] or "", a[3], i * 11) end

	Header(info, L("Характеристики", "Stats"))
	for i, s in ipairs(StatsOf(id)) do StatBar(info, s[1], s[2], s[3], s[4], i * 7) end

	if tab == "killer" then
		Lbl(info, L("Киллер раунда — у кого больше злобы. Играешь выбранным здесь.", "The round killer is whoever has the most malice; you play the one equipped here."), "HS2_CM_Small", Color(60, 50, 60), 14)
	end

	local pad = vgui.Create("Panel", info)
	pad:Dock(TOP)
	pad:SetTall(16)
end

--[[ ЦЕНТР: модель ]]
local function UpdatePreview()
	local mp = CM.model
	if not IsValid(mp) then return end
	local tab, id = Cur()
	if not id then mp:SetModel("") mp.hs2Key = nil return end

	local mdl, emote
	if tab == "emote" or tab == "survivor" then
		-- Своя модель игрока важнее; без неё показываем нормальную модель класса.
		mdl = LocalPlayer():GetModel()
		local classModel = tab == "survivor" and HS2_CHARACTERS[id] and HS2_CHARACTERS[id].model or nil
		if (HS2_InPill and HS2_InPill()) or not util.IsValidModel(mdl or "") then
			mdl = classModel or (HS2_CHARACTERS.survivor_default or {}).model or "models/player/phoenix.mdl"
		end
		emote = tab == "emote" and HS2_EMOTE_BY_ID[id] or nil
	else
		mdl = HS2_CHARACTERS[id].model
	end

	local key = mdl .. (emote and emote.id or "") .. (tab == "survivor" and id or "")
	if mp.hs2Key == key then return end
	mp.hs2Key = key
	mp.yaw = 20
	HS2_PreviewSetup(mp, mdl, { drag = true, yaw = 20, sway = not emote, prefer = emote and (emote.seq or emote.act) or nil })
	-- r19: аксессуар класса (нимб, монетка, перевязь, фуражка) прямо на превью
	local kit = tab == "survivor" and HS2_KITS and HS2_KITS[id] or nil
	mp.PostDrawModel = function(_, ent)
		if kit and kit.Draw and IsValid(ent) then pcall(kit.Draw, ent) end
	end
end

--[[ КНОПКА ДЕЙСТВИЯ (внизу слева, как в Forsaken) ]]
local function ActionState()
	local tab, id = Cur()
	if not id then return nil end
	if tab ~= "emote" and (HS2.IsCharBanned and HS2.IsCharBanned(id)) then return L("Запрещён", "Banned"), C.grey, nil end

	local price = HS2_ItemPrice(id)
	if not Owned(tab, id) then
		local isCandy = tab ~= "emote" and HS2_IsCandyCost and HS2_IsCandyCost(id)
		local unit = isCandy and L("конфет", "candy", "doces", "caramelos") or L("монет", "coins", "moedas", "monedas")
		if CM.confirm == id then return string.format(L("Точно? %d %s", "Sure? %d %s", "Certo? %d %s", "¿Seguro? %d %s"), price, unit), C.red, "buy" end
		return string.format(L("Купить · %d %s", "Buy · %d %s", "Comprar · %d %s", "Comprar · %d %s"), price, unit), C.yellow, "buy"
	end

	local eq = Equipped(tab, id)
	if tab == "emote" then
		if eq then return L("Убрать из колеса", "Remove from wheel"), C.ice, "unslot" end
		return L("В колесо", "Add to wheel", "Colocar na roda", "Colocar en la rueda"), C.purple, "slot"
	end
	if eq then return L("Выбран", "Equipped"), C.green, nil end
	return L("Выбрать", "Equip"), C.purple, "equip"
end

local function DoAction()
	local tab, id = Cur()
	local _, _, act = ActionState()
	if not act then Snd("error") return end

	if act == "buy" then
		local isCandy = tab ~= "emote" and HS2_IsCandyCost and HS2_IsCandyCost(id)
		local have = isCandy and LocalPlayer():GetNWInt("HS2_Candy", Data().candy or 0) or (LocalPlayer():GetNWInt("HS2_Money", Data().money or 0))
		if have < HS2_ItemPrice(id) then
			Snd("error")
			CM.flash = { text = isCandy and L("Не хватает конфет", "Not enough candy", "Doces insuficientes", "Faltan caramelos") or L("Не хватает монет", "Not enough coins", "Moedas insuficientes", "Faltan monedas"), t = RealTime() + 2 }
			return
		end
		if CM.confirm ~= id then
			CM.confirm = id
			Snd("click")
			timer.Create("HS2_CMConfirm", 3, 1, function() CM.confirm = nil end)
			return
		end
		CM.confirm = nil
		CM.pendingBuy = { tab = tab, id = id, t = RealTime() + 5 }
		Send("HS2_BuyItem", id)
	elseif act == "equip" then
		Snd("equip")
		Send("HS2_EquipChar", id)
		-- локально запоминаем выбор киллера: переживёт вайп базы и другой сервер
		local ch = HS2_CHARACTERS and HS2_CHARACTERS[id]
		if ch and ch.role == "killer" and cookie then cookie.Set("hs2_local_killer", id) end
	elseif act == "slot" then
		local wheel = istable(Data().wheel) and Data().wheel or {}
		local slot = nil
		for i = 1, HS2_EMOTE_SLOTS do
			if not HS2_EMOTE_BY_ID[wheel[i] or ""] then slot = i break end
		end
		if not slot then
			Snd("error")
			CM.flash = { text = L("Колесо полное — кликни по слоту справа, чтобы заменить", "Wheel is full — click a slot on the right"), t = RealTime() + 3 }
			return
		end
		Snd("equip")
		Send("HS2_EmoteSlot", slot, id)
	elseif act == "unslot" then
		local _, slot = Equipped(tab, id)
		Snd("click")
		Send("HS2_EmoteSlot", slot, "")
	end
end

--[[ ЛЕВЫЙ СПИСОК ]]
local function BuildList()
	local list = CM.list
	if not IsValid(list) then return end
	list:Clear()

	local tab = CM.tab
	local shop = tab == "shop"
	local items = shop and ShopItems() or ItemsOf(tab)
	if not CM.sel[tab] or not table.HasValue(items, CM.sel[tab]) then
		local d = Data()
		CM.sel[tab] = (tab == "killer" and d.eq_k) or (tab == "survivor" and d.eq_s) or items[1]
		if not table.HasValue(items, CM.sel[tab]) then CM.sel[tab] = items[1] end
	end

	if #items == 0 then
		local l = list:Add("DLabel")
		l:Dock(TOP)
		l:DockMargin(10, 14, 10, 0)
		l:SetFont("HS2_CM_Mid")
		l:SetTextColor(C.ice)
		l:SetWrap(true)
		l:SetAutoStretchVertical(true)
		l:SetText(shop and L("Всё уже куплено!", "Everything is owned!") or L("Пусто", "Empty"))
	end

	for n, key in ipairs(items) do
		local itab, id = tab, key
		if shop then itab, id = string.match(key, "^(%a+):(.+)$") end
		local b = list:Add("DButton")
		b:SetText("")
		b:Dock(TOP)
		b:DockMargin(0, 0, 0, 6)
		b:SetTall(itab == "emote" and 56 or 72)
		b.g = 0
		b.OnCursorEntered = function() Snd("hover") end

		local hasIcon = itab ~= "emote"
		if hasIcon then
			-- r16: живой портрет (голова/плечи) вместо крошечной ModelImage
			local mi = vgui.Create("DModelPanel", b)
			mi:SetPos(14, 7)
			mi:SetSize(54, 54)
			mi:SetMouseInputEnabled(false)
			mi.yaw = 25
			HS2_PreviewSetup(mi, HS2_CHARACTERS[id].model, { head = true, sway = false, fov = 30 })
		end

		b.Paint = function(s, w, h)
			s.g = Lerp(math.Clamp(FrameTime() * 14, 0, 1), s.g, s:IsHovered() and 1 or 0)
			local sel = CM.sel[CM.tab] == key
			local o = math.floor(s.g * 6)
			Btn(6 + o, 4, w - 20, h - 12, sel or s.g > 0.5, 200 + n)
			if sel then
				draw.NoTexture()
				surface.SetDrawColor(C.yellow.r, C.yellow.g, C.yellow.b, 255)
				surface.DrawRect(10 + o, 10, 6, h - 24)
			end

			local tx = (hasIcon and 76 or 24) + o
			local owned, eq = Owned(itab, id), Equipped(itab, id)
			local banned = itab ~= "emote" and (HS2.IsCharBanned and HS2.IsCharBanned(id))
			local sub, col
			if banned then sub, col = L("запрещён", "banned"), Color(255, 120, 110)
			elseif eq then sub, col = (itab == "emote" and L("в колесе", "in wheel") or L("выбран", "equipped")), C.ice
			elseif owned then sub, col = L("куплен", "owned"), C.green
			else
				local isCandy = itab ~= "emote" and HS2_IsCandyCost and HS2_IsCandyCost(id)
				sub = string.format(isCandy and L("%d конфет", "%d candy", "%d doces") or L("%d монет", "%d coins"), HS2_ItemPrice(id))
				col = isCandy and Color(255, 150, 50) or C.yellow
			end
			if shop and itab ~= "emote" then
				sub = (itab == "killer" and L("киллер", "killer") or L("выживший", "survivor")) .. "  ·  " .. sub
			end

			draw.SimpleText(ItemName(itab, id), "HS2_CM_Mid", tx, h / 2 - (itab == "emote" and 3 or 12), C.white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if itab == "emote" then
				draw.SimpleText(sub, "HS2_CM_Small", w - 22 + o, h / 2 - 3, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			else
				draw.SimpleText(sub, "HS2_CM_Small", tx, h / 2 + 12, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		end

		b.DoClick = function()
			if CM.sel[CM.tab] == key then return end
			HS2.EmotePreview.Stop(CM.frame)
			Snd("click")
			CM.sel[CM.tab] = key
			CM.confirm = nil
			BuildInfo()
			UpdatePreview()
		end
	end
end

function CM.Refresh()
	local pb = CM.pendingBuy
	if pb then
		if Owned(pb.tab, pb.id) then
			CM.flash = { text = L("Куплено: ", "Bought: ") .. ItemName(pb.tab, pb.id), t = RealTime() + 3 }
			CM.pendingBuy = nil
		elseif RealTime() > pb.t then
			CM.pendingBuy = nil
		end
	end
	BuildList()
	if IsValid(CM.frame) then
		local tab, id = Cur()
		if not HS2.EmotePreview.Active(CM.frame, tab == "emote" and HS2_EMOTE_BY_ID[id]) then HS2.EmotePreview.Stop(CM.frame) end
	end
	BuildInfo()
	UpdatePreview()
end

local TABS = {
	{ key = "killer", ru = "Киллеры", en = "Killers", pt = "Assassinos", es = "Asesinos" },
	{ key = "survivor", ru = "Выжившие", en = "Survivors", pt = "Sobreviventes", es = "Supervivientes" },
	{ key = "emote", ru = "Эмоции", en = "Emotes", pt = "Emotes", es = "Emotes" },
	{ key = "shop", ru = "Магазин", en = "Shop", pt = "Loja", es = "Tienda" },
}

-- строим интерфейс внутри окна; справа сверху остаётся место под крестик (main.hs2RightPad)
local function Build(main, W, H)
	main:Clear()

	main.Paint = function(s, w, h)
		local d = Data()
		local money = LocalPlayer():GetNWInt("HS2_Money", d.money or 0)
		local candy = LocalPlayer():GetNWInt("HS2_Candy", d.candy or 0)
		local txt = string.format(L("Монеты: %d   ·   Злоба: %d   ·   Конфеты: %d", "Coins: %d   ·   Malice: %d   ·   Candy: %d", "Moedas: %d   ·   Malícia: %d   ·   Doces: %d", "Monedas: %d   ·   Malicia: %d   ·   Caramelos: %d"), money, d.malice or 0, candy)
		local rx = w - (s.hs2RightPad or 0)
		local limit = (s.hs2TabsEnd or 0) + 12
		local font = "HS2_CM_Mid"
		surface.SetFont(font)
		local tw = surface.GetTextSize(txt)
		if rx - tw - 44 < limit then
			font = "HS2_CM_Small"
			surface.SetFont(font)
			tw = surface.GetTextSize(txt)
		end
		if rx - tw - 44 < limit then
			-- узкое окно: только числа, цвет = валюта (монеты жёлтые, злоба фиолетовая, конфеты оранжевые)
			local parts = { { tostring(money), C.yellow }, { tostring(d.malice or 0), C.purple }, { tostring(candy), Color(255, 150, 50) } }
			local sep = "  ·  "
			local sw = surface.GetTextSize(sep)
			tw = sw * (#parts - 1)
			for _, p in ipairs(parts) do tw = tw + surface.GetTextSize(p[1]) end
			local x = rx - tw - 29
			Btn(x - 15, 16, tw + 30, 42, false, 9)
			for i, p in ipairs(parts) do
				if i > 1 then
					draw.SimpleText(sep, font, x, 37, C.grey, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					x = x + sw
				end
				draw.SimpleText(p[1], font, x, 37, p[2], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				x = x + surface.GetTextSize(p[1])
			end
		else
			Btn(rx - tw - 44, 16, tw + 30, 42, false, 9)
			draw.SimpleText(txt, font, rx - tw - 29, 37, C.yellow, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		if CM.flash and CM.flash.t > RealTime() then
			draw.SimpleTextOutlined(CM.flash.text, "HS2_CM_Mid", w / 2, h - 6, C.yellow, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, C.ink)
		end
	end

	-- вкладки сверху: при наведении растут; открыто из O-меню -> только свой раздел (CM.only)
	local tabs = {}
	for _, t in ipairs(TABS) do
		if not CM.only or CM.only[t.key] then tabs[#tabs + 1] = t end
	end
	-- под счётчики справа резервируем больше места, когда показаны ещё и конфеты
	local reserve = 600
	local tabW = math.Clamp(math.floor((W - reserve - (main.hs2RightPad or 0)) / math.max(#tabs, 2)) - 12, W < 900 and 90 or 120, 200)
	for i, t in ipairs(tabs) do
		local b = vgui.Create("DButton", main)
		b:SetText("")
		b:SetPos(10 + (i - 1) * (tabW + 12), 4)
		b:SetSize(tabW, 66)
		b.g = 0
		b.OnCursorEntered = function() Snd("hover") end
		b.Paint = function(s, w, h)
			local act = CM.tab == t.key
			s.g = Lerp(math.Clamp(FrameTime() * 14, 0, 1), s.g, (s:IsHovered() or act) and 1 or 0)
			Grow(s, s:IsHovered() and s.g or s.g * 0.5, w, h, function()
				Btn(8, 8, w - 18, h - 18, act or s:IsHovered(), 40 + i)
				draw.SimpleText(L(t.ru, t.en, t.pt), "HS2_CM_Tab", w / 2 - 4, h / 2 - 3, act and C.yellow or C.white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end)
		end
		b.DoClick = function()
			if CM.tab == t.key or #tabs < 2 then return end
			HS2.EmotePreview.Stop(CM.frame)
			Snd("click")
			CM.tab = t.key
			CM.confirm = nil
			CM.Refresh()
		end
	end

	main.hs2TabsEnd = 10 + (#tabs - 1) * (tabW + 12) + tabW
	local y0, bodyH = 80, H - 80 - 30
	local compact = W < 900
	local listW = math.Clamp(math.floor(W * (compact and 0.24 or 0.27)), compact and 120 or 220, 330)
	local infoW = math.Clamp(math.floor(W * (compact and 0.28 or 0.31)), compact and 140 or 260, 400)

	-- список слева
	local listBg = vgui.Create("Panel", main)
	listBg:SetPos(4, y0)
	listBg:SetSize(listW, bodyH)
	listBg.Paint = function(s, w, h) Plate(8, 6, w - 20, h - 16, C.navy, 255, 13) end
	local list = vgui.Create("DScrollPanel", listBg)
	list:Dock(FILL)
	list:DockMargin(14, 14, 18, 18)
	local vb = list:GetVBar()
	vb:SetWide(8)
	vb:SetHideButtons(true)
	vb.Paint = function() end
	vb.btnGrip.Paint = function(s, w, h) draw.RoundedBox(3, 1, 0, w - 2, h, C.ice) end
	CM.list = list

	-- модель в центре, кнопка действия — внизу слева
	local px = 4 + listW + 6
	local pw = W - px - infoW - 10
	local prev = vgui.Create("Panel", main)
	prev:SetPos(px, y0)
	prev:SetSize(pw, bodyH)
	prev.Paint = function(s, w, h)
		Plate(8, 6, w - 20, h - 16, C.navy, 255, 17)
		draw.SimpleText(L("тяни мышью — повернуть", "drag to rotate"), "HS2_CM_Small", w - 26, 22, Color(C.ice.r, C.ice.g, C.ice.b, 140), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
	end

	local mp = vgui.Create("DModelPanel", prev)
	mp:Dock(FILL)
	mp:DockMargin(18, 40, 26, 90)
	mp:SetAnimated(true)
	mp.yaw = 20 -- камера, свет, анимация, поворот мышью — HS2_PreviewSetup (hs2_preview.lua) в UpdatePreview
	CM.model = mp

	local act = vgui.Create("DButton", prev)
	act:SetText("")
	act:SetSize(math.min(300, pw - 40), 64)
	act:SetPos(20, bodyH - 90)
	act.g = 0
	act.OnCursorEntered = function() Snd("hover") end
	act.Paint = function(s, w, h)
		local text, col, a = ActionState()
		if not text then return end
		s.g = Lerp(math.Clamp(FrameTime() * 14, 0, 1), s.g, (s:IsHovered() and a) and 1 or 0)
		Grow(s, s.g, w, h, function()
			Btn(8, 8, w - 20, h - 20, a and s:IsHovered(), 23)
			-- цвет надписи хранит смысл: жёлтый — купить, красный — подтвердить, зелёный — выбран, серый — недоступно
			local tc = (col == C.purple) and C.white or col
			draw.SimpleText(text, "HS2_CM_Tab", w / 2 - 4, h / 2 - 3, Color(tc.r, tc.g, tc.b, a and 255 or 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end)
	end
	act.DoClick = DoAction

	-- описание справа
	local infoBg = vgui.Create("Panel", main)
	infoBg:SetPos(W - infoW - 4, y0)
	infoBg:SetSize(infoW, bodyH)
	infoBg.Paint = function(s, w, h) Plate(8, 6, w - 20, h - 16, C.paper, 255, 19) end
	local info = vgui.Create("DScrollPanel", infoBg)
	info:Dock(FILL)
	info:DockMargin(10, 8, 16, 18)
	local ivb = info:GetVBar()
	ivb:SetWide(8)
	ivb:SetHideButtons(true)
	ivb.Paint = function() end
	ivb.btnGrip.Paint = function(s, w, h) draw.RoundedBox(3, 1, 0, w - 2, h, C.shadow) end
	CM.info = info

	CM.Refresh()
end

-- отдельное окно; O-меню закрывается только после того, как окно создано (без мигания)
-- раздел -> какие вкладки видны: «Персонажи» = киллеры + выжившие + эмоции, «Магазин» — отдельно
local SECTIONS = { -- r16: эмоции живут в разделе «Персонажи» (отдельной вкладки в O-меню больше нет)
	killer = { killer = true, survivor = true, emote = true },
	survivor = { killer = true, survivor = true, emote = true },
	emote = { killer = true, survivor = true, emote = true },
	shop = { shop = true },
}

-- назад в O-меню (крестик / Esc)
function CM.Back()
	Snd("click")
	Close()
	if HS2_OpenMenu then HS2_OpenMenu() end
end

function HS2_OpenCharMenu(section)
	if SECTIONS[section] then CM.tab = section end
	CM.only = SECTIONS[section]
	Close()
	if HS2_EmoteWheel and HS2_EmoteWheel.Close then HS2_EmoteWheel.Close() end
	CM.confirm = nil
	HS2_CharMenuRequest()

	local W, H = math.min(ScrW() - 60, 1300), math.min(ScrH() - 60, 820)
	local fr = vgui.Create("DFrame")
	fr:SetSize(W, H)
	fr:Center()
	fr:SetTitle("")
	fr:ShowCloseButton(false)
	fr:SetDraggable(false)
	fr:SetSizable(false)
	fr:DockPadding(0, 0, 0, 0)
	fr:MakePopup()
	fr:SetKeyboardInputEnabled(false)
	fr.OnRemove = function(s) HS2.EmotePreview.Stop(s) end
	if HS2_UIFrameSounds then HS2_UIFrameSounds(fr) end
	fr.Paint = function(s, w, h)
		Plate(4, 4, w - 8, h - 8, C.navy, 250, 3)
	end
	CM.frame = fr

	local main = vgui.Create("Panel", fr)
	main:SetPos(14, 12)
	main:SetSize(W - 28, H - 24)
	main.hs2RightPad = 70
	Build(main, W - 28, H - 24)

	local close = vgui.Create("DButton", fr)
	close:SetText("")
	close:SetSize(60, 48)
	close:SetPos(W - 74, 18)
	close.Paint = function(b, w, h) if HS2_DrawCloseBtn then HS2_DrawCloseBtn(b, w, h) end end
	close.DoClick = CM.Back

	if IsValid(HS2_MenuFrame) then HS2_MenuFrame:Close() end
end

-- hs2_chars [killer|survivor|emote|shop]: окно сразу на нужном разделе
concommand.Add("hs2_chars", function(_, _, args)
	HS2_OpenCharMenu(args[1])
end)

hook.Add("InitPostEntity", "HS2_CharMenuPrefetch", function()
	timer.Simple(3, function()
		if not HS2_CharData then HS2_CharMenuRequest() end
	end)
end)
