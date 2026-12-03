--[[ HS2: удобные и понятные настройки P-меню (вкладки настроек сервера, суперадмин).
     • шапка каждой вкладки: о чём вкладка, поиск, «Только изменённые», «Описания», легенда;
     • поиск сразу по всем вкладкам (название, описание, имя конвара); если на открытой вкладке ничего
       нет — кнопки вкладок, где совпадения есть;
     • описание видно прямо под настройкой (кнопка «Описания» прячет их обратно в подсказки);
     • режимы «0 / 1 / 2» — кнопками с названиями вместо ползунка (список HS2_SETTING_CHOICES ниже);
     • изменённая настройка отмечена жёлтой полоской, кнопка со стрелкой возвращает умолчание;
     • строки-карточки с подсветкой при наведении, заметные заголовки групп.
     Подключается из помощников Page / Group / Check / Num / Tip в cl_init.lua: если этого файла нет,
     меню работает как раньше. ]]

if not CLIENT then return end

-- РЕЖИМЫ: числовые настройки с несколькими вариантами -> кнопки
-- { значение, кнопка RU, кнопка EN, кнопка PT, подсказка RU, подсказка EN, подсказка PT }, label = новое короткое название строки
HS2_SETTING_CHOICES = HS2_SETTING_CHOICES or {}

HS2_SETTING_CHOICES.hs2_task_mode = {
	label = { "Расстановка заданий", "Task placement", "Colocação de tarefas" },
	{ 0, "Ручные", "Manual", "Manuais", "Только точки, поставленные вручную в редакторе", "Only points placed manually in the editor", "Apenas pontos colocados manualmente no editor" },
	{ 1, "Смешанно", "Mixed", "Misto", "Сначала ручные точки, недостающие до нужного числа ставятся случайно", "Manual points first, the missing ones are placed randomly", "Primeiro pontos manuais, os faltantes são colocados aleatoriamente" },
	{ 2, "Случайные", "Random", "Aleatórios", "Только случайные точки, каждый раунд новые (ручные сохраняются, но не используются)", "Random points only, new every round (manual ones are kept but unused)", "Apenas pontos aleatórios, novos a cada rodada (os manuais são mantidos, mas não usados)" },
}

HS2_SETTING_CHOICES.hs2_tp_allow = {
	label = { "Камера 3-го лица", "Third-person camera", "Câmera em terceira pessoa" },
	{ 0, "Нельзя", "Off", "Desligado", "3-е лицо выключено для всех (во время эмоций камера всё равно отъезжает)", "Third person is off for everyone (emotes still pull the camera out)", "Terceira pessoa desligada para todos (durante emotes a câmera ainda se afasta)" },
	{ 1, "Вне раунда", "Outside rounds", "Fora da rodada", "Только в лобби и между раундами", "Only in the lobby and between rounds", "Apenas no lobby e entre rodadas" },
	{ 2, "И в раунде", "Also in rounds", "Também na rodada", "Ещё и живым выжившим во время раунда", "Also for alive survivors during rounds", "Também para sobreviventes vivos durante a rodada" },
}

-- о чём вкладка (показывается в шапке)
local PAGE_INFO = {
	admin_tab_set_round = { "Раунд: время, заставка, исходы и награды. Задания выживших: сколько, где и что дают.",
		"Round: duration, intro, outcomes and rewards. Survivor tasks: how many, where and what they give.",
		"Round: duração, intro, resultados e recompensas. Tarefas dos sobreviventes: quantas, onde e o que dão." },
	admin_tab_set_move = { "Выносливость: запас, расход на бег, восстановление и усталость — отдельно для выживших и киллеров.",
		"Stamina: pool, sprint drain, regeneration and exhaustion — separately for survivors and killers.",
		"Estamina: pool, dreno de sprint, regeneração e exaustão — separadamente para sobreviventes e assassinos." },
	admin_tab_set_chase = { "Погоня (музыка и реакция, когда киллер рядом) и финал LMS — «последний выживший».",
		"Chase (music and reactions when the killer is near) and the LMS finale — last man standing.",
		"Perseguição (música e reações quando o assassino está perto) e a final do LMS — último sobrevivente." },
	admin_tab_set_speed = { "Скорости ходьбы, бега и приседа выживших и киллеров, разгон в прыжке.",
		"Walk, run and crouch speeds for survivors and killers, air acceleration.",
		"Velocidades de caminhada, corrida e agachamento para sobreviventes e assassinos, aceleração no ar." },
	admin_tab_set_pills = { "Киллеры: лазание, удар ЛКМ и камера, способности Bendy, Ао Они и Ignited Bonnie.",
		"Killers: climbing, LMB hit and camera, Bendy, Ao Oni and Ignited Bonnie abilities.",
		"Assassinos: escalada, ataque com LMB e câmera, habilidades de Bendy, Ao Oni e Ignited Bonnie." },
	admin_tab_set_misc = { "Общее: двери, двойной киллер, аддоны, голосовой чат, элементы HUD и Хэллоуин (в конце вкладки).",
		"General: doors, double killer, addons, voice chat, HUD elements and Halloween (at the end of the tab).",
		"Geral: portas, dupla assassina, addons, chat de voz, elementos do HUD e Halloween (no final da aba)." },
	admin_tab_set_light = { "Фонарик выживших (F) и прибор ночного видения киллера.",
		"Survivor flashlight (F) and killer night vision.",
		"Lanterna do sobrevivente (F) e visão noturna do assassino." },
	admin_tab_set_shop = { "Эмоции, способности выживших (The Angel, Luck, Trapper, Night-Guard), камера 3-го лица и цены магазина.",
		"Emotes, survivor abilities (The Angel, Luck, Trapper, Night-Guard), third-person camera and shop prices.",
		"Emotes, habilidades dos sobreviventes (The Angel, Luck, Trapper, Night-Guard), câmera em terceira pessoa e preços da loja." },
	admin_tab_set_defaults = { "Значения по умолчанию: сбросить всё или задать свои умолчания для сервера.",
		"Defaults: reset everything or set your own server defaults.",
		"Padrões: redefinir tudo ou definir seus próprios padrões para o servidor." },
}

HS2_SetUI = HS2_SetUI or {}
local S = HS2_SetUI
S.pages = setmetatable({}, { __mode = "k" }) -- вкладка (DScrollPanel) -> ключ названия
S.counts = setmetatable({}, { __mode = "k" })
S.query = S.query or ""
S.only = S.only or false
S.applying = false

local cvDesc = CreateClientConVar("hs2_setui_desc", "1", true, false, "P-menu: show descriptions under settings (1/0)")

local ICON_RESET = Material("icon16/arrow_rotate_anticlockwise.png", "smooth")
local ICON_FIND = Material("icon16/magnifier.png", "smooth")
local ICON_CLEAR = Material("icon16/cross.png", "smooth")

local COL = {
	card = Color(20, 28, 48, 200),
	cardHov = Color(32, 44, 74, 225),
	head = Color(14, 20, 38, 232),
	group = Color(30, 44, 74, 235),
	blue = Color(120, 200, 255),
	gold = Color(255, 196, 70),
	text = Color(232, 236, 246),
	desc = Color(172, 182, 206),
	dim = Color(130, 138, 160),
	chip = Color(30, 38, 60, 235),
	chipHov = Color(52, 66, 100, 240),
	entry = Color(8, 12, 24, 250),
}

local DESC_LH = 18

local function L(ru, en, pt, es)
	if HS2_TR then return HS2_TR(ru, en or ru, pt or en or ru, es or pt or en or ru) end
	return ru
end

local function Click()
	if HS2_PlayUISound then HS2_PlayUISound("click") end
end

local fontsReady = false
local function EnsureFonts()
	if fontsReady then return end
	fontsReady = true
	local fam = HS2_FontFamily or "Roboto"
	surface.CreateFont("HS2_SetHead", { extended = true, font = fam, size = 22, weight = 800 })
	surface.CreateFont("HS2_SetDesc", { extended = true, font = fam, size = 15, weight = 500 })
	surface.CreateFont("HS2_SetChip", { extended = true, font = fam, size = 15, weight = 700 })
end

-- нижний регистр с кириллицей (string.lower меняет только латиницу)
local function Lower(s)
	s = string.lower(s or "")
	s = string.gsub(s, "\208([\144-\175])", function(c)
		local b = string.byte(c)
		if b <= 159 then return "\208" .. string.char(b + 32) end -- А..П -> а..п
		return "\209" .. string.char(b - 32) -- Р..Я -> р..я
	end)
	s = string.gsub(s, "\208\129", "\209\145") -- Ё -> ё
	-- Latin-1 Supplement: À..Þ (except ÷), Œ, Š, Ž -> lowercase
	s = string.gsub(s, "\195([\128-\158])", function(c)
		local b = string.byte(c)
		if b >= 128 and b <= 158 and b ~= 147 then return "\195" .. string.char(b + 32) end
		return c
	end)
	s = string.gsub(s, "\197\147", "\197\148") -- Œ -> œ
	s = string.gsub(s, "\197\153", "\197\154") -- Š -> š
	s = string.gsub(s, "\197\158", "\197\159") -- Ž -> ž
	return s
end

-- перенос текста по словам под ширину
local function Wrap(text, font, maxW)
	surface.SetFont(font)
	local lines, cur = {}, ""
	for word in string.gmatch(text or "", "%S+") do
		local try = (cur == "") and word or (cur .. " " .. word)
		if cur ~= "" and surface.GetTextSize(try) > maxW then
			lines[#lines + 1] = cur
			cur = word
		else
			cur = try
		end
	end
	if cur ~= "" then lines[#lines + 1] = cur end
	return lines
end

-- умолчание настройки: своё умолчание сервера -> умолчание конвара -> таблицы HS2_DEFAULTS
local function DefaultOf(cvar)
	if not cvar then return nil end
	if HS2_CustomDefs and HS2_CustomDefs[cvar] ~= nil then return tostring(HS2_CustomDefs[cvar]) end
	local cv = GetConVar(cvar)
	if cv then return cv:GetDefault() end
	if HS2_DEFAULTS and HS2_DEFAULTS[cvar] ~= nil then return tostring(HS2_DEFAULTS[cvar]) end
	if HS2_DEFAULTS_GEAR and HS2_DEFAULTS_GEAR[cvar] ~= nil then return tostring(HS2_DEFAULTS_GEAR[cvar]) end
	return nil
end

local function IsChanged(cvar)
	local d = tonumber(DefaultOf(cvar))
	if not d or not HS2_CVVal then return false end
	return math.abs((tonumber(HS2_CVVal(cvar, d)) or d) - d) > 0.0005
end

local function Hay(row)
	if not row.hs2Hay then
		row.hs2Hay = Lower(table.concat({ row.hs2Label or "", row.hs2LabelOverride or "", row.hs2Desc or "", row.hs2Cvar or "" }, " "))
	end
	return row.hs2Hay
end

local function SetVis(p, ok)
	if p.hs2Vis ~= ok then
		p.hs2Vis = ok
		p:SetVisible(ok)
	end
end

-- кнопка-«чип»; getOn ~= nil -> переключатель с квадратиком
local function Chip(parent, getText, getOn, onClick)
	local b = vgui.Create("DButton", parent)
	b:SetText("")
	b.Paint = function(s, w, h)
		draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and COL.chipHov or COL.chip)
		if getOn then
			local on = getOn() and true or false
			draw.RoundedBox(4, 8, math.floor(h / 2 - 7), 14, 14, Color(10, 14, 26, 255))
			if on then draw.RoundedBox(3, 10, math.floor(h / 2 - 5), 10, 10, COL.gold) end
			draw.SimpleText(getText(), "HS2_SetChip", 30, h / 2, on and COL.gold or COL.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText(getText(), "HS2_SetChip", w / 2, h / 2, COL.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	b.DoClick = function(s)
		Click()
		onClick(s)
	end
	return b
end

-- перейти на вкладку с этой страницей настроек
local function GoToPage(page)
	if not IsValid(page) then return end
	local node = page:GetParent()
	for _ = 1, 6 do
		if not IsValid(node) then return end
		local parent = node:GetParent()
		if IsValid(parent) and parent.GetItems and parent.SetActiveTab then
			for _, it in ipairs(parent:GetItems() or {}) do
				if it.Panel == node and IsValid(it.Tab) then
					parent:SetActiveTab(it.Tab)
					return
				end
			end
		end
		node = parent
	end
end

local function FilterPage(page, q, only)
	local filtering = q ~= "" or only
	local shown, groupsOn = 0, {}

	for _, row in ipairs(page.hs2Rows or {}) do
		if IsValid(row) then
			local ok = true
			if q ~= "" and not string.find(Hay(row), q, 1, true) then ok = false end
			if ok and only and not IsChanged(row.hs2Cvar) then ok = false end
			SetVis(row, ok)
			if ok then
				shown = shown + 1
				if IsValid(row.hs2Group) then groupsOn[row.hs2Group] = true end
			end
		end
	end

	local canvas = page.GetCanvas and page:GetCanvas()
	if IsValid(canvas) then
		for _, c in ipairs(canvas:GetChildren()) do
			if c.hs2IsGroup then
				SetVis(c, (not filtering) or groupsOn[c] == true)
			elseif not c.hs2Cvar and not c.hs2Head then
				-- прочие строки вкладки (кнопки сброса и т.п.) — только без фильтра
				SetVis(c, not filtering)
			end
		end
		canvas:InvalidateLayout()
	end
	page:InvalidateLayout()
	return shown
end

local function UpdateHint(page, filtering)
	local head = page.hs2HeadPanel
	if not IsValid(head) then return end

	for _, b in ipairs(head.hs2Chips or {}) do
		if IsValid(b) then b:Remove() end
	end
	head.hs2Chips = {}
	head.hs2Status = nil

	if filtering then
		local here = S.counts[page] or 0
		if here > 0 then
			head.hs2Status = L("Найдено на этой вкладке: ", "Found on this tab: ") .. here
			head.hs2StatusCol = COL.text
		else
			head.hs2Status = L("На этой вкладке ничего не найдено", "Nothing found on this tab")
			head.hs2StatusCol = COL.gold
		end

		local others = {}
		for p, key in pairs(S.pages) do
			if p ~= page and IsValid(p) and (S.counts[p] or 0) > 0 then
				others[#others + 1] = { p = p, key = key, n = S.counts[p] }
			end
		end
		table.sort(others, function(a, b) return a.n > b.n end)

		if #others > 0 then
			head.hs2Status = head.hs2Status .. L(" · ещё на вкладках:", " · also on:")
			for _, o in ipairs(others) do
				local target = o.p
				local text = ((HS2_T and HS2_T(o.key)) or o.key) .. "  " .. o.n
				local b = Chip(head, function() return text end, nil, function() GoToPage(target) end)
				b.hs2Text = text
				head.hs2Chips[#head.hs2Chips + 1] = b
			end
		end
	end

	head:InvalidateLayout()
end

local function ApplyAll()
	if S.applying then return end
	S.applying = true

	local ok, err = pcall(function()
		local q = Lower(string.Trim(S.query or ""))
		local only = S.only == true
		for page in pairs(S.pages) do
			if IsValid(page) then S.counts[page] = FilterPage(page, q, only) end
		end
		for page in pairs(S.pages) do
			if IsValid(page) then
				local se = page.hs2Search
				if IsValid(se) and se:GetValue() ~= (S.query or "") then se:SetText(S.query or "") end
				UpdateHint(page, q ~= "" or only)
			end
		end
	end)

	S.applying = false
	if not ok then ErrorNoHalt("[HS2] Поиск в настройках: " .. tostring(err) .. "\n") end
end

local function RelayoutAll()
	for page in pairs(S.pages) do
		if IsValid(page) then
			for _, row in ipairs(page.hs2Rows or {}) do
				if IsValid(row) then row:InvalidateLayout() end
			end
			page:InvalidateLayout()
		end
	end
end

-- ШАПКА ВКЛАДКИ -----------------------------------------------------------------
function HS2_SetUI_Page(page, key)
	if not IsValid(page) then return end
	EnsureFonts()
	if key == "admin_tab_set_round" then S.query, S.only = "", false end -- новое открытие меню

	S.pages[page] = key
	page.hs2Key = key
	page.hs2Rows = {}
	page.hs2CurGroup = nil

	local info = PAGE_INFO[key]
	local title = (HS2_T and HS2_T(key)) or key
	local about = info and L(info[1], info[2], info[3]) or nil

	local head = vgui.Create("DPanel", page)
	head.hs2Head = true
	head.hs2KeepPaint = true
	head:Dock(TOP)
	head:DockMargin(6, 6, 6, 8)
	head:SetTall(130)
	page.hs2HeadPanel = head

	local search = vgui.Create("DTextEntry", head)
	search:SetFont("HS2_SetDesc")
	search:SetUpdateOnType(true)
	search:SetText(S.query or "")
	search.hs2Placeholder = L("Поиск по всем вкладкам: название, описание или конвар", "Search all tabs: name, description or convar")
	search.Paint = function(s, w, h)
		draw.RoundedBox(6, 0, 0, w, h, COL.entry)
		surface.SetDrawColor(COL.blue.r, COL.blue.g, COL.blue.b, s:HasFocus() and 200 or 70)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		if s:GetValue() == "" and not s:HasFocus() then
			draw.SimpleText(s.hs2Placeholder, "HS2_SetDesc", 8, h / 2, COL.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		s:DrawTextEntryText(COL.text, COL.blue, COL.text)
	end
	search.OnValueChange = function(s, v)
		if S.applying then return end
		S.query = v or ""
		ApplyAll()
	end
	if HS2_MakeEntryTypable then HS2_MakeEntryTypable(search) end
	page.hs2Search = search

	local clear = vgui.Create("DButton", head)
	clear:SetText("")
	clear:SetTooltip(L("Очистить поиск", "Clear search"))
	clear.Paint = function(s, w, h)
		if (S.query or "") == "" then return end
		draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and COL.chipHov or COL.chip)
		surface.SetMaterial(ICON_CLEAR)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRect(math.floor(w / 2 - 8), math.floor(h / 2 - 8), 16, 16)
	end
	clear.DoClick = function()
		if (S.query or "") == "" then return end
		Click()
		S.query = ""
		ApplyAll()
	end

	local only = Chip(head, function() return L("Только изменённые", "Changed only") end, function() return S.only end, function()
		S.only = not S.only
		ApplyAll()
	end)
	only:SetTooltip(L("Показать только настройки, отличающиеся от умолчания (на всех вкладках)", "Show only settings that differ from the default (on all tabs)"))

	local descBtn = Chip(head, function() return L("Описания", "Descriptions") end, function() return cvDesc:GetBool() end, function()
		cvDesc:SetBool(not cvDesc:GetBool())
		RelayoutAll()
		if HS2_SetUI_ApplyTips then HS2_SetUI_ApplyTips() end
	end)
	descBtn:SetTooltip(L("Показывать описание прямо под каждой настройкой (иначе — только при наведении)", "Show the description right under each setting (otherwise only on hover)"))

	head.PerformLayout = function(s, w, h)
		local aboutLines = about and Wrap(about, "HS2_SetDesc", math.max(120, w - 200)) or {}
		s.hs2About = aboutLines
		local y = 38 + #aboutLines * 18 + 8

		descBtn:SetPos(w - 14 - 140, 10)
		descBtn:SetSize(140, 26)

		only:SetSize(190, 30)
		only:SetPos(w - 14 - 190, y)

		local sx = 40
		local sw = math.max(140, w - sx - 14 - 190 - 8 - 34)
		search:SetPos(sx, y)
		search:SetSize(sw, 30)
		clear:SetPos(sx + sw + 4, y)
		clear:SetSize(30, 30)
		s.hs2SearchY = y

		-- строка под поиском: легенда или результаты поиска + кнопки вкладок
		local yh = y + 30 + 8
		s.hs2HintY = yh
		local hintH = 22
		if s.hs2Status then
			surface.SetFont("HS2_SetDesc")
			local x = 16 + surface.GetTextSize(s.hs2Status) + 10
			local line = 0
			surface.SetFont("HS2_SetChip")
			for _, b in ipairs(s.hs2Chips or {}) do
				if IsValid(b) then
					local bw = surface.GetTextSize(b.hs2Text or "") + 22
					if x + bw > w - 14 and x > 16 then x, line = 16, line + 1 end
					b:SetPos(x, yh + line * 26 - 1)
					b:SetSize(bw, 22)
					x = x + bw + 6
				end
			end
			hintH = (line + 1) * 26
		end

		local need = yh + hintH + 6
		if s:GetTall() ~= need then s:SetTall(need) end
	end

	head.Paint = function(s, w, h)
		draw.RoundedBox(8, 0, 0, w, h, COL.head)
		draw.RoundedBoxEx(8, 0, 0, 5, h, COL.blue, true, false, true, false)
		draw.SimpleText(title, "HS2_SetHead", 16, 8, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local y = 38
		for _, ln in ipairs(s.hs2About or {}) do
			draw.SimpleText(ln, "HS2_SetDesc", 16, y, COL.desc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + 18
		end

		surface.SetMaterial(ICON_FIND)
		surface.SetDrawColor(255, 255, 255, 230)
		surface.DrawTexturedRect(16, (s.hs2SearchY or 0) + 7, 16, 16)

		local yh = s.hs2HintY or 0
		if s.hs2Status then
			draw.SimpleText(s.hs2Status, "HS2_SetDesc", 16, yh + 10, s.hs2StatusCol or COL.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else
			-- легенда: что означают полоска и стрелка
			draw.RoundedBox(2, 16, yh + 3, 4, 14, COL.gold)
			local t1 = L("изменено", "changed")
			draw.SimpleText(t1, "HS2_SetDesc", 26, yh + 10, COL.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			surface.SetFont("HS2_SetDesc")
			local x = 26 + surface.GetTextSize(t1) + 18
			surface.SetMaterial(ICON_RESET)
			surface.SetDrawColor(255, 255, 255, 220)
			surface.DrawTexturedRect(x, yh + 2, 16, 16)
			draw.SimpleText(L("вернуть по умолчанию  ·  наведите на настройку — подсказка", "reset to default  ·  hover a setting for a hint"),
				"HS2_SetDesc", x + 22, yh + 10, COL.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	if (S.query or "") ~= "" or S.only then timer.Simple(0, ApplyAll) end
end

-- ЗАГОЛОВОК ГРУППЫ ----------------------------------------------------------------
function HS2_SetUI_Group(page, g, label)
	if not IsValid(g) then return end
	EnsureFonts()
	g.hs2IsGroup = true
	g.hs2KeepPaint = true
	g:SetTall(30)
	g:DockMargin(6, 14, 6, 4)
	if g.SetTextInset then g:SetTextInset(16, 0) end
	if g.SetContentAlignment then g:SetContentAlignment(4) end
	if g.SetTextColor then g:SetTextColor(Color(235, 242, 255)) end
	g.Paint = function(s, w, h)
		draw.RoundedBox(6, 0, 0, w, h, COL.group)
		draw.RoundedBoxEx(6, 0, 0, 5, h, COL.blue, true, false, true, false)
	end
	if IsValid(page) then page.hs2CurGroup = g end
end

-- СТРОКА НАСТРОЙКИ: карточка, отметка «изменено», кнопка возврата умолчания ---------------
function HS2_SetUI_Row(page, row, label, cvar, kind)
	if not IsValid(row) or not cvar then return end
	EnsureFonts()
	row.hs2Cvar = cvar
	row.hs2Kind = kind
	row.hs2Label = isstring(label) and label or ""
	row.hs2Hay = nil
	row.hs2KeepPaint = true -- оформление myhud (StripBG) не снимает фон карточки
	if IsValid(page) then
		page.hs2Rows = page.hs2Rows or {}
		page.hs2Rows[#page.hs2Rows + 1] = row
		row.hs2Group = page.hs2CurGroup
	end

	-- кнопка «вернуть по умолчанию»: яркая, только когда значение изменено
	local rb = vgui.Create("DButton", row)
	rb:SetText("")
	rb:Dock(RIGHT)
	rb:DockMargin(2, 4, 6, 4)
	rb:SetWide(26)
	rb.hs2Tip = function()
		return L("Вернуть значение по умолчанию: ", "Reset to default: ") .. tostring(DefaultOf(cvar) or "?")
	end
	rb:SetTooltip(rb.hs2Tip())
	rb.Paint = function(s, w, h)
		local on = row.hs2Changed
		if on then
			draw.RoundedBox(5, 0, 0, w, h, s:IsHovered() and Color(255, 196, 70, 230) or Color(255, 196, 70, 50))
		end
		surface.SetMaterial(ICON_RESET)
		surface.SetDrawColor(255, 255, 255, on and 255 or 40)
		surface.DrawTexturedRect(math.floor(w / 2 - 8), math.floor(h / 2 - 8), 16, 16)
	end
	rb.DoClick = function(s)
		if not row.hs2Changed then return end
		local d = DefaultOf(cvar)
		if d == nil then return end
		Click()
		if HS2_SrvCV then HS2_SrvCV[cvar] = tostring(d) end
		row.hold, row.nextT = 0, 0
		row.hs2Changed = false
		s:SetTooltip(s.hs2Tip())
		if HS2_AdminSend then HS2_AdminSend("setconvar", cvar, tostring(d)) end
	end
	row.hs2Reset = rb

	row.Paint = function(s, w, h)
		local hov = s:IsHovered() or s:IsChildHovered()
		draw.RoundedBox(6, 0, 0, w, h, hov and COL.cardHov or COL.card)
		if s.hs2Changed then
			draw.RoundedBoxEx(6, 0, 0, 4, h, COL.gold, true, false, true, false)
		end
	end

	local baseThink = row.Think
	row.Think = function(s)
		if baseThink then baseThink(s) end
		local now = RealTime()
		if (s.hs2NextChk or 0) > now then return end
		s.hs2NextChk = now + 0.4
		s.hs2Changed = IsChanged(cvar)
	end
end

-- r26: подсказка при наведении = то же описание. Пока описания видны под настройками (кнопка «Описания»
-- в шапке), при наведении ничего не всплывает; если описания скрыть — они снова показываются при наведении.
-- Подсказки кнопок (сброс к умолчанию, поиск и т.п.) не трогаются.
local TIP_PANELS = setmetatable({}, { __mode = "k" })

local function ApplyTip(pnl)
	if not IsValid(pnl) or not pnl.hs2TipText then return end
	local tip = (not cvDesc:GetBool()) and pnl.hs2TipText or false
	pnl:SetTooltip(tip)
	if pnl.hs2TipKids then
		for _, c in ipairs(pnl:GetChildren()) do
			if c ~= pnl.hs2Reset and not c.hs2TipText then c:SetTooltip(tip) end
		end
	end
end

local function RegisterTip(pnl, text, kids)
	if not IsValid(pnl) or not isstring(text) or text == "" then return end
	pnl.hs2TipText = pnl.hs2TipText or text
	if kids then pnl.hs2TipKids = true end
	TIP_PANELS[pnl] = true
	ApplyTip(pnl)
end

function HS2_SetUI_ApplyTips()
	for pnl in pairs(TIP_PANELS) do
		if IsValid(pnl) then ApplyTip(pnl) else TIP_PANELS[pnl] = nil end
	end
end

-- ОПИСАНИЕ ПОД НАСТРОЙКОЙ (вызывается из Tip) ---------------------------------------------
function HS2_SetUI_Desc(row, text)
	if not IsValid(row) or not isstring(text) or text == "" then return end
	EnsureFonts()
	if IsValid(row.hs2Reset) then row.hs2Reset:SetTooltip(row.hs2Reset.hs2Tip()) end -- Tip() перезаписал подсказки детей
	if row.hs2Cvar then RegisterTip(row, text, true) end -- r26: описание и так под настройкой — при наведении не дублируем
	if not row.hs2Cvar or row.hs2Desc then return end
	row.hs2Desc = text
	row.hs2Hay = nil

	local baseH = row:GetTall()
	local P = { 0, 0, 0, 0 }
	if row.GetDockPadding then
		local l, t, r, b = row:GetDockPadding()
		P = { l or 0, t or 0, r or 0, b or 0 }
	end

	local basePL = row.PerformLayout
	row.PerformLayout = function(s, w, h)
		local need = baseH
		if cvDesc:GetBool() and w > 80 then
			s.hs2DescLines = Wrap(text, "HS2_SetDesc", w - 28)
			need = baseH + #s.hs2DescLines * DESC_LH + 6
		else
			s.hs2DescLines = nil
		end
		local pad = need - baseH
		if s.hs2PadB ~= pad then
			s.hs2PadB = pad
			s:DockPadding(P[1], P[2], P[3], P[4] + pad)
		end
		if s:GetTall() ~= need then s:SetTall(need) end
		if basePL then basePL(s, w, h) end
	end

	local basePO = row.PaintOver
	row.PaintOver = function(s, w, h)
		if basePO then basePO(s, w, h) end
		local lines = s.hs2DescLines
		if not lines then return end
		local y = baseH - 3
		for _, ln in ipairs(lines) do
			draw.SimpleText(ln, "HS2_SetDesc", 14, y, COL.desc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + DESC_LH
		end
	end

	row:InvalidateLayout()
end

-- РЕЖИМ КНОПКАМИ вместо ползунка (вызывается из Num) ------------------------------------
function HS2_SetUI_Choice(row, line, cvar, min, max, send)
	local spec = cvar and HS2_SETTING_CHOICES[cvar]
	if not spec or not IsValid(row) or not isfunction(send) then return end
	EnsureFonts()
	if IsValid(line) then line:SetVisible(false) end

	if spec.label then
		local txt = L(spec.label[1], spec.label[2], spec.label[3])
		row.hs2LabelOverride = txt
		row.hs2Hay = nil
		for _, c in ipairs(row:GetChildren()) do
			if c:GetClassName() == "DLabel" then
				c:SetText(txt)
				break
			end
		end
	end

	local bar = vgui.Create("DPanel", row)
	bar:Dock(FILL)
	bar:DockMargin(0, 3, 4, 3)
	bar:SetPaintBackground(false)
	bar.hs2Btns = {}

	for _, opt in ipairs(spec) do
		local b = vgui.Create("DButton", bar)
		b:SetText("")
		b.hs2Val = opt[1]
		b.hs2Text = L(opt[2], opt[3], opt[4])
		if opt[5] then RegisterTip(b, L(opt[5], opt[6], opt[7])) end -- r26: это уже есть в описании настройки
		b.Paint = function(s, w, h)
			local cur = tonumber(HS2_CVVal and HS2_CVVal(cvar, min) or min) or min
			local on = math.abs(cur - s.hs2Val) < 0.001
			draw.RoundedBox(5, 1, 0, w - 2, h, on and COL.blue or (s:IsHovered() and COL.chipHov or COL.chip))
			local font = "HS2_SetChip"
			surface.SetFont(font)
			if surface.GetTextSize(s.hs2Text) > w - 8 then font = "HS2_SetDesc" end
			draw.SimpleText(s.hs2Text, font, w / 2, h / 2, on and Color(10, 16, 30) or COL.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		b.DoClick = function(s)
			Click()
			if HS2_SrvCV then HS2_SrvCV[cvar] = tostring(s.hs2Val) end
			row.hold = RealTime() + 1.5
			send(s.hs2Val)
		end
		bar.hs2Btns[#bar.hs2Btns + 1] = b
	end

	bar.PerformLayout = function(s, w, h)
		local n = #s.hs2Btns
		if n == 0 then return end
		local bw = math.floor(w / n)
		for i, b in ipairs(s.hs2Btns) do
			b:SetPos((i - 1) * bw, 0)
			b:SetSize(i == n and (w - (n - 1) * bw) or bw, h)
		end
	end
	row.hs2Choice = bar
end

-- =====================================================================================
-- r24: ЕДИНЫЙ СТИЛЬ ВСЕГО P-МЕНЮ
--  • слева — панель разделов (Управление / Настройки сервера / Сервис) вместо длинной полосы вкладок;
--    у вкладок настроек — сколько найдено при поиске и сколько настроек изменено;
--  • вкладки действий («Раунд», «Игроки», «Спавны», «Задания», «Деньги», «LMS», «Запрет пилл паков») —
--    шапка и карточки как у «Настроек сервера»; опасные действия — красной кнопкой;
--  • кнопки, выпадающие списки, поля ввода, переключатели, ползунки и прокрутка — в одной палитре.
-- =====================================================================================
S.COL = COL

local COL2 = {
	red = Color(232, 88, 88),
	redHov = Color(255, 122, 122),
	blueHov = Color(168, 224, 255),
	dark = Color(10, 16, 30),
	off = Color(36, 42, 60, 200),
	navBg = Color(10, 14, 28, 245),
	frameBg = Color(12, 17, 32, 252),
	bar = Color(18, 25, 46, 255),
	entryHov = Color(14, 20, 36, 250),
	knobOff = Color(44, 54, 82),
	menuBg = Color(14, 20, 38, 250),
	track = Color(20, 28, 48, 140),
}

local fonts2 = false
local function Fonts2()
	EnsureFonts()
	if fonts2 then return end
	fonts2 = true
	local fam = HS2_FontFamily or "Roboto"
	surface.CreateFont("HS2_SetTitle", { extended = true, font = fam, size = 17, weight = 700 })
	surface.CreateFont("HS2_SetNav", { extended = true, font = fam, size = 16, weight = 600 })
	surface.CreateFont("HS2_SetNavS", { extended = true, font = fam, size = 14, weight = 600 })
	surface.CreateFont("HS2_SetNavHead", { extended = true, font = fam, size = 13, weight = 800 })
end

local function Cls(p)
	if not IsValid(p) then return "" end
	return p.ClassName or p:GetClassName() or ""
end

local function SetFg(p, c)
	if p.hs2Fg ~= c then
		p.hs2Fg = c
		p:SetTextColor(c)
	end
end

local function IsDefaultPaint(p, cls)
	local t = vgui.GetControlTable(cls)
	return t ~= nil and p.Paint == t.Paint
end

-- кнопка: "primary" (голубая), "danger" (красная), "chip" (тёмная)
function HS2_SetUI_StyleButton(b, kind)
	if not IsValid(b) then return end
	Fonts2()
	b.hs2Kind = kind or b.hs2Kind or "chip"
	b.hs2KeepPaint = true
	b.hs2Styled = true
	b:SetFont("HS2_SetChip")
	b.Paint = function(s, w, h)
		local en = s:IsEnabled()
		local hov = en and s:IsHovered()
		local k = s.hs2Kind
		local bg, fg
		if not en then
			bg, fg = COL2.off, COL.dim
		elseif k == "danger" then
			bg, fg = hov and COL2.redHov or COL2.red, color_white
		elseif k == "primary" then
			bg, fg = hov and COL2.blueHov or COL.blue, COL2.dark
		else
			bg, fg = hov and COL.chipHov or COL.chip, COL.text
		end
		local dn = (en and s:IsDown()) and 1 or 0
		draw.RoundedBox(6, 0, dn, w, h - dn, bg)
		SetFg(s, fg)
	end
end

local function StyleMenu(menu)
	if not IsValid(menu) then return end
	menu.Paint = function(s, w, h)
		draw.RoundedBox(6, 0, 0, w, h, COL2.menuBg)
		surface.SetDrawColor(COL.blue.r, COL.blue.g, COL.blue.b, 70)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end
	local canvas = menu.GetCanvas and menu:GetCanvas() or menu
	if not IsValid(canvas) then return end
	for _, o in ipairs(canvas:GetChildren()) do
		if Cls(o) == "DMenuOption" then
			o:SetFont("HS2_SetDesc")
			o:SetTextColor(COL.text)
			o.Paint = function(s, w, h)
				if s:IsHovered() then draw.RoundedBox(4, 2, 1, w - 4, h - 2, COL.chipHov) end
			end
		end
	end
end

function HS2_SetUI_StyleCombo(c)
	if not IsValid(c) then return end
	Fonts2()
	c.hs2KeepPaint = true
	c.hs2Styled = true
	c:SetFont("HS2_SetDesc")
	c:SetTextColor(COL.text)
	if c.SetTextInset then c:SetTextInset(10, 0) end
	c.Paint = function(s, w, h)
		local hot = s:IsHovered() or (s.IsMenuOpen and s:IsMenuOpen())
		draw.RoundedBox(6, 0, 0, w, h, hot and COL2.entryHov or COL.entry)
		surface.SetDrawColor(COL.blue.r, COL.blue.g, COL.blue.b, hot and 170 or 60)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end
	if IsValid(c.DropButton) then
		c.DropButton.Paint = function(s, w, h)
			local cx, cy = math.floor(w / 2), math.floor(h / 2)
			draw.NoTexture()
			surface.SetDrawColor(COL.blue.r, COL.blue.g, COL.blue.b, 230)
			surface.DrawPoly({ { x = cx - 4, y = cy - 2 }, { x = cx + 4, y = cy - 2 }, { x = cx, y = cy + 3 } })
		end
	end
	if not c.hs2MenuWrap then
		c.hs2MenuWrap = true
		local base = c.OnMenuOpened
		c.OnMenuOpened = function(s, menu)
			if base then base(s, menu) end
			StyleMenu(menu)
		end
	end
end

function HS2_SetUI_StyleEntry(e, placeholder)
	if not IsValid(e) then return end
	Fonts2()
	e.hs2KeepPaint = true
	e.hs2Styled = true
	e:SetFont("HS2_SetDesc")
	if placeholder then e.hs2Placeholder = placeholder end
	if not e.hs2ColWrap then
		e.hs2ColWrap = true
		local baseSet = e.SetTextColor
		e.SetTextColor = function(s, c)
			s.hs2TextCol = c
			if baseSet then return baseSet(s, c) end
		end
	end
	e.Paint = function(s, w, h)
		local en = s:IsEnabled()
		local foc = s:HasFocus()
		draw.RoundedBox(6, 0, 0, w, h, COL.entry)
		surface.SetDrawColor(COL.blue.r, COL.blue.g, COL.blue.b, foc and 200 or (en and 60 or 25))
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		local ph = s.hs2Placeholder
		if not ph and s.GetPlaceholderText then ph = s:GetPlaceholderText() end
		if ph and ph ~= "" and not foc and (s:GetValue() or "") == "" then
			draw.SimpleText(ph, "HS2_SetDesc", 8, h / 2, COL.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		s:DrawTextEntryText(s.hs2TextCol or COL.text, COL.blue, COL.text)
	end
end

-- переключатель вместо квадратного флажка
function HS2_SetUI_StyleCheck(box, onCol)
	if not IsValid(box) then return end
	box.hs2KeepPaint = true
	box.hs2Styled = true
	box.hs2OnCol = onCol
	if box:GetDock() ~= NODOCK then box:SetWide(36) end
	box.Paint = function(s, w, h)
		local on = s:GetChecked() and true or false
		local en = s:IsEnabled()
		local t = s.hs2Anim
		if t == nil then t = on and 1 or 0 end
		t = math.Approach(t, on and 1 or 0, FrameTime() * 8)
		s.hs2Anim = t
		local c = s.hs2OnCol or COL.blue
		local o = COL2.knobOff
		local col = Color(o.r + (c.r - o.r) * t, o.g + (c.g - o.g) * t, o.b + (c.b - o.b) * t, en and 255 or 90)
		if w < 30 then
			-- узкое место под флажок: квадрат в той же палитре
			local d = math.min(w, h)
			local x, y = math.floor((w - d) / 2), math.floor((h - d) / 2)
			draw.RoundedBox(5, x, y, d, d, col)
			if t > 0.02 and d > 10 then
				local k = math.floor((d - 10) * t)
				draw.RoundedBox(3, x + math.floor((d - k) / 2), y + math.floor((d - k) / 2), k, k, en and color_white or COL.dim)
			end
			return
		end
		local th = math.min(h, 18)
		local y = math.floor((h - th) / 2)
		draw.RoundedBox(math.floor(th / 2), 0, y, w, th, col)
		local d = th - 6
		draw.RoundedBox(math.floor(d / 2), math.floor(3 + (w - 6 - d) * t), y + 3, d, d, en and color_white or COL.dim)
	end
end

function HS2_SetUI_StyleSlider(num)
	if not IsValid(num) or num.hs2Styled then return end
	num.hs2Styled = true
	local sl = num.Slider
	if IsValid(sl) then
		sl.Paint = function(s, w, h)
			local y = math.floor(h / 2) - 2
			draw.RoundedBox(2, 7, y, math.max(0, w - 14), 4, COL2.knobOff)
			local f = math.Clamp(s.GetSlideX and s:GetSlideX() or 0, 0, 1)
			draw.RoundedBox(2, 7, y, math.max(0, (w - 14) * f), 4, COL.blue)
		end
		if IsValid(sl.Knob) then
			sl.Knob.Paint = function(s, w, h)
				local d = math.min(w, h, 14)
				local hot = s:IsHovered() or s:IsDown() or sl.Dragging
				draw.RoundedBox(math.floor(d / 2), math.floor((w - d) / 2), math.floor((h - d) / 2), d, d, hot and COL2.blueHov or color_white)
			end
		end
	end
	if IsValid(num.TextArea) then HS2_SetUI_StyleEntry(num.TextArea) end
end

function HS2_SetUI_StyleScroll(sp)
	if not IsValid(sp) or not sp.GetVBar then return end
	local vb = sp:GetVBar()
	if not IsValid(vb) or vb.hs2Styled then return end
	vb.hs2Styled = true
	vb:SetWide(8)
	if vb.SetHideButtons then vb:SetHideButtons(true) end
	vb.Paint = function(s, w, h) draw.RoundedBox(4, 1, 0, w - 2, h, COL2.track) end
	if IsValid(vb.btnGrip) then
		vb.btnGrip.Paint = function(s, w, h)
			draw.RoundedBox(4, 1, 0, w - 2, h, (s:IsHovered() or s.Depressed) and COL.blue or COL.chipHov)
		end
	end
	if IsValid(vb.btnUp) then vb.btnUp.Paint = function() end end
	if IsValid(vb.btnDown) then vb.btnDown.Paint = function() end end
end

-- карточка строки (как у настроек); accent — цвет полоски слева или функция(row) -> цвет / nil
function HS2_SetUI_Card(row, accent)
	if not IsValid(row) then return end
	Fonts2()
	row.hs2KeepPaint = true
	row.hs2Accent = accent
	row.Paint = function(s, w, h)
		local hov = s:IsHovered() or s:IsChildHovered()
		draw.RoundedBox(6, 0, 0, w, h, hov and COL.cardHov or COL.card)
		local a = s.hs2Accent
		if isfunction(a) then a = a(s) end
		if a then draw.RoundedBoxEx(6, 0, 0, 4, h, a, true, false, true, false) end
	end
end

-- переключатели / ползунки / поля внутри строки настройки (вызывается из HS2_SetUI_Row)
function HS2_SetUI_RowControls(row, kind)
	if not IsValid(row) then return end
	local function Walk(p, depth)
		for _, c in ipairs(p:GetChildren()) do
			local cls = Cls(c)
			if cls == "DCheckBox" then
				if kind == "check" then HS2_SetUI_StyleCheck(c) end
			elseif cls == "DNumSlider" then
				HS2_SetUI_StyleSlider(c)
			elseif cls == "DTextEntry" then
				if not c.hs2Styled then HS2_SetUI_StyleEntry(c) end
			end
			if depth < 3 then Walk(c, depth + 1) end
		end
	end
	Walk(row, 0)
end

-- -------------------------------------------------------------------------------------
-- вкладки действий: шапка, группы, карточки
-- -------------------------------------------------------------------------------------
local ACT_INFO = {
	admin_tab_round = {
		"Раунд: запуск и остановка, назначение киллера, возрождение игроков и Double Trouble на следующий раунд.",
		"Round: start and stop, set the killer, revive players and force Double Trouble for the next round.",
	},
	admin_tab_players = {
		"Игроки: обнулить выбранное поле статистики игрока. Выберите игрока и поле, затем нажмите «Выполнить».",
		"Players: reset a chosen stat of a player. Pick the player and the field, then press Run.",
	},
	admin_tab_spawns = {
		"Спавны: точки появления лобби, выживших и киллеров ставятся там, куда вы смотрите. Редактор — полёт, невидимость и маркеры точек.",
		"Spawns: lobby, survivor and killer spawn points are placed where you aim. Editor — fly, invisibility and point markers.",
	},
	admin_tab_tasks = {
		"Задания: поставить точку задания на прицеле или убрать все точки на этой карте.",
		"Tasks: place a task point where you aim or remove all task points on this map.",
	},
	admin_tab_money = {
		"Деньги: выдать монеты игроку (отрицательное число — забрать) или установить точную сумму.",
		"Money: give coins to a player (a negative number takes them) or set an exact amount.",
	},
	admin_tab_lms = {
		"LMS — «последний выживший»: музыкальная тема финала — по персонажу, случайная или выбранная вручную.",
		"LMS — last man standing: the finale music theme — by character, random or picked by hand.",
	},
	admin_tab_pillban = {
		"Запрет пилл паков: запрещённый пилл нельзя купить, выбрать и использовать; купившим сразу вернётся полная цена.",
		"Pill pack ban: a banned pill can't be bought, picked or used; buyers get the full price back right away.",
	},
}

local function AboutOf(key)
	local i = ACT_INFO[key or ""] or PAGE_INFO[key or ""]
	if not i then return nil end
	return L(i[1], i[2], i[3])
end

function HS2_SetUI_ActPage(page, key)
	if not IsValid(page) then return end
	Fonts2()
	local title = (HS2_T and HS2_T(key)) or key
	local about = AboutOf(key)
	local head = vgui.Create("DPanel", page)
	head.hs2KeepPaint = true
	head:Dock(TOP)
	head:DockMargin(6, 6, 6, 8)
	head:SetTall(60)
	head.PerformLayout = function(s, w, h)
		s.hs2About = about and Wrap(about, "HS2_SetDesc", math.max(120, w - 32)) or {}
		local need = 40 + #s.hs2About * DESC_LH + 10
		if h ~= need then s:SetTall(need) end
	end
	head.Paint = function(s, w, h)
		draw.RoundedBox(8, 0, 0, w, h, COL.head)
		draw.RoundedBoxEx(8, 0, 0, 5, h, COL.blue, true, false, true, false)
		draw.SimpleText(title, "HS2_SetHead", 16, 9, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		local y = 40
		for _, ln in ipairs(s.hs2About or {}) do
			draw.SimpleText(ln, "HS2_SetDesc", 16, y, COL.desc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + DESC_LH
		end
	end
	page.hs2ActHead = head
	return head
end

local DANGER = {
	admin_stop = true, admin_reset = true, admin_task_clear = true,
	admin_spawn_clear = true, admin_spawn_clear_waiting = true,
	admin_spawn_clear_survivor = true, admin_spawn_clear_killer = true,
}

-- карточка действия: заголовок и описание слева, кнопка справа;
-- если есть выпадающие списки / поля — они строкой внизу карточки
function HS2_SetUI_Action(row, title, desc, key)
	if not IsValid(row) then return end
	Fonts2()
	local danger = DANGER[key or ""] == true
	row.hs2KeepPaint = true
	row.hs2Title = IsValid(title) and title:GetText() or ""
	row.hs2DescText = IsValid(desc) and desc:GetText() or ""
	if IsValid(title) then title:SetVisible(false) end
	if IsValid(desc) then desc:SetVisible(false) end
	row:DockMargin(6, 3, 6, 3)
	row:DockPadding(16, 10, 12, 10)

	local controls
	for _, c in ipairs(row:GetChildren()) do
		if c ~= title and c ~= desc and Cls(c) == "DPanel" then controls = c break end
	end
	local inputs, buttons = 0, {}
	if IsValid(controls) then
		for _, c in ipairs(controls:GetChildren()) do
			if Cls(c) == "DButton" then buttons[#buttons + 1] = c else inputs = inputs + 1 end
		end
	end
	for _, b in ipairs(buttons) do
		HS2_SetUI_StyleButton(b, b.hs2Kind or (danger and "danger" or "primary"))
	end

	if IsValid(controls) and inputs == 0 and #buttons > 0 then
		row.hs2Inline = buttons
		for _, b in ipairs(buttons) do
			b:SetParent(row)
			b:Dock(NODOCK)
		end
		controls:Remove()
		controls = nil
	elseif IsValid(controls) then
		controls.hs2KeepPaint = true
		controls.Paint = function() end
		controls:SetTall(30)
		controls:DockMargin(0, 6, 0, 0)
		for _, c in ipairs(controls:GetChildren()) do
			local cls = Cls(c)
			if cls == "DComboBox" then HS2_SetUI_StyleCombo(c)
			elseif cls == "DTextEntry" then HS2_SetUI_StyleEntry(c) end
			local d = c:GetDock()
			if d == LEFT then c:DockMargin(0, 0, 8, 0) elseif d == RIGHT then c:DockMargin(8, 0, 0, 0) end
		end
	end
	row.hs2Controls = controls

	row.PerformLayout = function(s, w, h)
		local bw = 0
		if s.hs2Inline then
			for _, b in ipairs(s.hs2Inline) do
				if IsValid(b) then bw = bw + math.max(b:GetWide(), 120) + 8 end
			end
		end
		local tw = math.max(80, w - 16 - 12 - bw)
		s.hs2DescLines = (s.hs2DescText ~= "") and Wrap(s.hs2DescText, "HS2_SetDesc", tw) or {}
		local textBottom = 32 + #s.hs2DescLines * DESC_LH
		local need
		if s.hs2Inline then
			need = math.max(60, textBottom + 10)
			local x = w - 12
			for i = #s.hs2Inline, 1, -1 do
				local b = s.hs2Inline[i]
				if IsValid(b) then
					local bwi = math.max(b:GetWide(), 120)
					x = x - bwi
					b:SetSize(bwi, 32)
					b:SetPos(x, math.floor((need - 32) / 2))
					x = x - 8
				end
			end
		else
			need = textBottom + (IsValid(s.hs2Controls) and 46 or 10)
		end
		if h ~= need then s:SetTall(need) end
	end
	row.Paint = function(s, w, h)
		local hov = s:IsHovered() or s:IsChildHovered()
		draw.RoundedBox(6, 0, 0, w, h, hov and COL.cardHov or COL.card)
		draw.RoundedBoxEx(6, 0, 0, 4, h, danger and COL2.red or COL.blue, true, false, true, false)
		draw.SimpleText(s.hs2Title or "", "HS2_SetTitle", 16, 10, COL.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		local y = 32
		for _, ln in ipairs(s.hs2DescLines or {}) do
			draw.SimpleText(ln, "HS2_SetDesc", 16, y, COL.desc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + DESC_LH
		end
	end
	row:InvalidateLayout()
end

-- обойти страницу и оформить всё, что осталось со стандартной отрисовкой
function HS2_SetUI_Sweep(root)
	if not IsValid(root) then return end
	Fonts2()
	local function Walk(p, depth)
		if depth > 14 then return end
		for _, c in ipairs(p:GetChildren()) do
			if IsValid(c) and not c.hs2Styled then
				local cls = Cls(c)
				if cls == "DComboBox" then
					if IsDefaultPaint(c, "DComboBox") then HS2_SetUI_StyleCombo(c) end
				elseif cls == "DTextEntry" then
					if IsDefaultPaint(c, "DTextEntry") then HS2_SetUI_StyleEntry(c) end
				elseif cls == "DButton" then
					if IsDefaultPaint(c, "DButton") then HS2_SetUI_StyleButton(c, c.hs2Kind or "chip") end
				elseif cls == "DCheckBox" then
					if IsDefaultPaint(c, "DCheckBox") then HS2_SetUI_StyleCheck(c) end
				elseif cls == "DNumSlider" then
					HS2_SetUI_StyleSlider(c)
				elseif cls == "DScrollPanel" then
					HS2_SetUI_StyleScroll(c)
				end
			end
			if IsValid(c) then Walk(c, depth + 1) end
		end
	end
	Walk(root, 0)
end

-- окно в стиле меню: тёмный фон, полоса заголовка, своя кнопка закрытия
function HS2_SetUI_Frame(frame)
	if not IsValid(frame) then return end
	Fonts2()
	frame.hs2KeepPaint = true
	frame:DockPadding(8, 36, 8, 8)
	frame.Paint = function(s, w, h)
		draw.RoundedBox(10, 0, 0, w, h, COL2.frameBg)
		draw.RoundedBoxEx(10, 0, 0, w, 28, COL2.bar, true, true, false, false)
		surface.SetDrawColor(COL.blue.r, COL.blue.g, COL.blue.b, 80)
		surface.DrawRect(0, 28, w, 1)
	end
	if IsValid(frame.lblTitle) then
		frame.lblTitle:SetFont("HS2_SetChip")
		frame.lblTitle:SetTextColor(COL.text)
	end
	if IsValid(frame.btnClose) then
		frame.btnClose.Paint = function(s, w, h)
			local hov = s:IsHovered()
			draw.RoundedBox(6, 0, 0, w, h, hov and COL2.red or COL.chip)
			draw.SimpleText("×", "HS2_SetHead", w / 2, h / 2 - 1, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	local basePL = frame.PerformLayout
	frame.PerformLayout = function(s, w, h)
		if basePL then basePL(s, w, h) end
		if IsValid(s.lblTitle) then
			s.lblTitle:SetPos(12, 4)
			s.lblTitle:SetSize(math.max(0, s:GetWide() - 60), 20)
		end
		if IsValid(s.btnClose) then
			s.btnClose:SetPos(s:GetWide() - 34, 2)
			s.btnClose:SetSize(30, 24)
		end
		if IsValid(s.btnMaxim) then s.btnMaxim:SetVisible(false) end
		if IsValid(s.btnMinim) then s.btnMinim:SetVisible(false) end
	end
	frame:InvalidateLayout()
end

-- горизонтальные вкладки (окна вне P-меню) в той же палитре
function HS2_SetUI_StyleTabs(sheet)
	if not IsValid(sheet) then return end
	Fonts2()
	sheet.Paint = function(s, w, h)
		local th = IsValid(s.tabScroller) and s.tabScroller:GetTall() or 24
		draw.RoundedBox(8, 0, th, w, h - th, COL.head)
	end
	for _, it in ipairs(sheet:GetItems() or {}) do
		local tab = it.Tab
		if IsValid(tab) then
			tab:SetFont("HS2_SetChip")
			tab.Paint = function(s, w, h)
				local active = s:IsActive()
				local hov = s:IsHovered()
				draw.RoundedBoxEx(6, 0, 0, w, h, active and COL.blue or (hov and COL.chipHov or COL.chip), true, true, false, false)
				SetFg(s, active and COL2.dark or COL.text)
			end
		end
	end
end

-- -------------------------------------------------------------------------------------
-- боковая панель разделов P-меню
-- -------------------------------------------------------------------------------------
local NAV_SECTIONS = {
	{ id = "act", ru = "УПРАВЛЕНИЕ", en = "CONTROL", pt = "CONTROLE" },
	{ id = "set", ru = "НАСТРОЙКИ СЕРВЕРА", en = "SERVER SETTINGS", pt = "CONFIGURAÇÕES DO SERVIDOR" },
	{ id = "svc", ru = "СЕРВИС", en = "SERVICE", pt = "SERVIÇO" },
}

local NAV_ICON = {
	admin_tab_round = "icon16/control_play_blue.png",
	admin_tab_players = "icon16/group.png",
	admin_tab_spawns = "icon16/flag_green.png",
	admin_tab_tasks = "icon16/wrench.png",
	admin_tab_money = "icon16/coins.png",
	admin_tab_lms = "icon16/music.png",
	admin_tab_set_round = "icon16/clock.png",
	admin_tab_set_move = "icon16/lightning.png",
	admin_tab_set_chase = "icon16/eye.png",
	admin_tab_set_pills = "icon16/user_red.png",
	admin_tab_set_surv = "icon16/user_green.png",
	admin_tab_set_shop = "icon16/cart.png",
	admin_tab_set_misc = "icon16/cog.png",
	admin_tab_set_defaults = "icon16/arrow_rotate_anticlockwise.png",
	admin_tab_pillban = "icon16/cancel.png",
}
local navMats = {}
local function NavMat(key)
	local path = NAV_ICON[key or ""] or "icon16/page.png"
	if navMats[path] == nil then navMats[path] = Material(path) end
	return navMats[path]
end

local function NavSection(key)
	if key == "admin_tab_set_defaults" or key == "admin_tab_pillban" then return "svc" end
	if isstring(key) and string.find(key, "admin_tab_set_", 1, true) == 1 then return "set" end
	if isstring(key) then return "act" end
	return "svc"
end

local function NavBadge(page)
	if not IsValid(page) or not S.pages[page] then return nil end
	if (S.query or "") ~= "" or S.only then
		local n = S.counts[page] or 0
		return tostring(n), n > 0 and COL.gold or COL.dim
	end
	local n = page.hs2ChangedN or 0
	if n > 0 then return tostring(n), COL.gold end
	return nil
end

function HS2_SetUI_Nav(frame, sheet)
	if not IsValid(frame) or not IsValid(sheet) then return end
	Fonts2()
	local items = sheet:GetItems() or {}
	if #items == 0 then return end

	local fw, fh = math.min(ScrW() - 40, 1080), math.min(ScrH() - 40, 720)
	frame:SetSize(fw, fh)
	frame:Center()
	if frame.SetMinWidth then frame:SetMinWidth(math.min(fw, 780)) end
	if frame.SetMinHeight then frame:SetMinHeight(math.min(fh, 460)) end
	HS2_SetUI_Frame(frame)

	-- без полосы вкладок: страница занимает всю площадь справа
	if IsValid(sheet.tabScroller) then sheet.tabScroller:SetVisible(false) end
	if sheet.SetPadding then sheet:SetPadding(0) end
	sheet.Paint = function() end
	local basePL = sheet.PerformLayout
	sheet.PerformLayout = function(s, w, h)
		if basePL then basePL(s, w, h) end
		if IsValid(s.tabScroller) and s.tabScroller:IsVisible() then s.tabScroller:SetVisible(false) end
		local at = s:GetActiveTab()
		local pnl = IsValid(at) and at:GetPanel() or nil
		if IsValid(pnl) then
			pnl:SetPos(0, 0)
			pnl:SetSize(s:GetWide(), s:GetTall())
		end
	end

	for _, it in ipairs(items) do
		local pnl = it.Panel
		if IsValid(pnl) then
			pnl.Paint = function() end
			local sc = pnl.hs2Scroll
			if IsValid(sc) then
				sc.Paint = function() end
				HS2_SetUI_StyleScroll(sc)
			end
		end
	end

	local nav = vgui.Create("DScrollPanel", frame)
	nav:Dock(LEFT)
	nav:SetWide(226)
	nav:DockMargin(0, 0, 10, 0)
	nav.hs2KeepPaint = true
	nav.Paint = function(s, w, h) draw.RoundedBox(8, 0, 0, w, h, COL2.navBg) end
	HS2_SetUI_StyleScroll(nav)

	for _, sec in ipairs(NAV_SECTIONS) do
		local list = {}
		for _, it in ipairs(items) do
			local key = IsValid(it.Panel) and it.Panel.hs2TabKey or nil
			if NavSection(key) == sec.id then list[#list + 1] = { it = it, key = key } end
		end
		if #list > 0 then
			local hd = vgui.Create("DPanel", nav)
			hd:Dock(TOP)
			hd:SetTall(24)
			hd:DockMargin(8, #nav:GetCanvas():GetChildren() <= 1 and 10 or 14, 8, 4)
			hd.Paint = function(s, w, h)
				draw.SimpleText(L(sec.ru, sec.en, sec.pt), "HS2_SetNavHead", 6, h / 2 - 2, COL.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				surface.SetDrawColor(COL.blue.r, COL.blue.g, COL.blue.b, 30)
				surface.DrawRect(6, h - 1, w - 12, 1)
			end
			for _, e in ipairs(list) do
				local tab, key, pnl = e.it.Tab, e.key, e.it.Panel
				local page = IsValid(pnl) and pnl.hs2Scroll or nil
				local icon = NavMat(key)
				local b = vgui.Create("DButton", nav)
				b:Dock(TOP)
				b:SetTall(34)
				b:DockMargin(6, 2, 6, 0)
				b:SetText("")
				b.hs2Styled = true
				b.hs2KeepPaint = true
				local label = (HS2_T and key and HS2_T(key)) or (IsValid(tab) and tab:GetText()) or "?"
				local about = AboutOf(key)
				if sec.id == "set" then
					about = (about and (about .. "\n\n") or "") .. L("Число справа — сколько настроек на вкладке отличается от умолчания; при поиске — сколько найдено.",
						"The number on the right — how many settings on the tab differ from defaults; while searching — how many were found.")
				end
				if about then b:SetTooltip(about) end
				b.Paint = function(s, w, h)
					local active = IsValid(tab) and sheet:GetActiveTab() == tab
					local hov = s:IsHovered()
					if active then
						draw.RoundedBox(6, 0, 0, w, h, COL.cardHov)
						draw.RoundedBoxEx(6, 0, 0, 4, h, COL.blue, true, false, true, false)
					elseif hov then
						draw.RoundedBox(6, 0, 0, w, h, COL.chip)
					end
					if icon and not icon:IsError() then
						surface.SetMaterial(icon)
						surface.SetDrawColor(255, 255, 255, (active or hov) and 255 or 190)
						surface.DrawTexturedRect(12, math.floor(h / 2 - 8), 16, 16)
					end
					local right = w - 8
					local bt, bc = NavBadge(page)
					if bt then
						surface.SetFont("HS2_SetChip")
						local tw = surface.GetTextSize(bt)
						local bw = math.max(20, tw + 12)
						local bx = w - 8 - bw
						draw.RoundedBox(8, bx, math.floor(h / 2 - 9), bw, 18, Color(bc.r, bc.g, bc.b, 38))
						draw.SimpleText(bt, "HS2_SetChip", bx + bw / 2, h / 2, bc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						right = bx - 6
					end
					local font = "HS2_SetNav"
					surface.SetFont(font)
					if surface.GetTextSize(label) > right - 36 then font = "HS2_SetNavS" end
					draw.SimpleText(label, font, 36, h / 2, active and color_white or (hov and COL.text or COL.desc), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				end
				b.DoClick = function()
					if not IsValid(tab) then return end
					if sheet:GetActiveTab() ~= tab then
						if HS2_PlayUISound then HS2_PlayUISound("tab") end
						sheet:SetActiveTab(tab)
					end
				end
			end
		end
	end

	-- раз в секунду: сколько настроек на каждой вкладке изменено
	nav.Think = function(s)
		local now = RealTime()
		if (s.hs2NextCnt or 0) > now then return end
		s.hs2NextCnt = now + 1
		for page in pairs(S.pages) do
			if IsValid(page) then
				local n = 0
				for _, row in ipairs(page.hs2Rows or {}) do
					if IsValid(row) and row.hs2Cvar and IsChanged(row.hs2Cvar) then n = n + 1 end
				end
				page.hs2ChangedN = n
			end
		end
	end

	-- переключатели / ползунки / поля в строках настроек
	for page in pairs(S.pages) do
		if IsValid(page) then
			for _, row in ipairs(page.hs2Rows or {}) do
				if IsValid(row) then HS2_SetUI_RowControls(row, "check") end
			end
		end
	end

	sheet:InvalidateLayout(true)
	HS2_SetUI_Sweep(sheet)
	timer.Simple(0.6, function()
		if IsValid(sheet) then HS2_SetUI_Sweep(sheet) end
	end)
	frame.hs2Nav = nav
	return nav
end
