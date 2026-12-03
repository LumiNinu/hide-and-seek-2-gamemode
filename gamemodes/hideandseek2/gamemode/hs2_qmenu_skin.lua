--[[ HS2 r21 — Q-меню (у админов на F1) в стиле меню режима.
	Это отдельный скин Derma «HS2». Он ставится только на меню спавна (Q) и контекстное меню (C):
	остальные окна игры и аддонов не трогаются. Тёмно-синие панели, голубые акценты, светлый текст —
	та же палитра, что у P-меню. Перекрашены вкладки, кнопки, списки, дерево, категории, поля ввода,
	выпадающие списки, ползунки и полосы прокрутки.
	Вернуть стандартный вид GMod: hs2_cl_qmenu_skin 0 (можно прямо с открытым меню). ]]
if SERVER then return end

local cv = CreateClientConVar("hs2_cl_qmenu_skin", "1", true, false, "HS2: style the Q menu (spawn/context menu) like the HS2 menus (0 = default GMod look)")

local SKIN_NAME = "HS2"
local P = {
	frame = Color(12, 17, 32, 252),
	bar = Color(18, 25, 46, 255),
	panel = Color(20, 28, 48, 248),
	panel2 = Color(26, 35, 60, 248),
	head = Color(14, 20, 38, 250),
	chip = Color(30, 38, 60, 245),
	chipHov = Color(52, 66, 100, 250),
	grip = Color(70, 88, 130, 255),
	down = Color(64, 112, 182, 255),
	blue = Color(120, 200, 255),
	text = Color(232, 236, 246),
	white = Color(255, 255, 255),
	dim = Color(130, 138, 160),
	dark = Color(10, 16, 30, 255),
	input = Color(8, 12, 24, 255),
	line = Color(60, 78, 118, 220),
	hl = Color(70, 120, 190),
}

local function Box(r, x, y, w, h, col) draw.RoundedBox(r, x, y, w, h, col) end

local function Arrow(w, h, up, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	local cx, cy = w * 0.5, h * 0.5
	if up then
		surface.DrawPoly({ { x = cx, y = cy - 3 }, { x = cx + 4, y = cy + 2 }, { x = cx - 4, y = cy + 2 } })
	else
		surface.DrawPoly({ { x = cx - 4, y = cy - 2 }, { x = cx + 4, y = cy - 2 }, { x = cx, y = cy + 3 } })
	end
end

local function Call(p, name)
	local f = p[name]
	if isfunction(f) then return f(p) end
end

local function Build()
	local base = derma.GetNamedSkin("Default")
	if not base then return false end
	local SKIN = {}
	SKIN.PrintName = "HS2"
	SKIN.Author = "HS2"
	SKIN.DermaVersion = 1

	local C = table.Copy(base.Colours or {})
	local function set(path, col)
		local t = C
		for i = 1, #path - 1 do
			if not istable(t[path[i]]) then t[path[i]] = {} end
			t = t[path[i]]
		end
		t[path[#path]] = col
	end
	set({ "Window", "TitleActive" }, P.text)
	set({ "Window", "TitleInactive" }, P.dim)
	set({ "Button", "Normal" }, P.text)
	set({ "Button", "Hover" }, P.white)
	set({ "Button", "Down" }, P.white)
	set({ "Button", "Disabled" }, P.dim)
	for _, k in ipairs({ "Normal", "Hover", "Down" }) do
		set({ "Tab", "Active", k }, P.white)
		set({ "Tab", "Inactive", k }, k == "Normal" and P.dim or P.text)
	end
	set({ "Tab", "Active", "Disabled" }, P.dim)
	set({ "Tab", "Inactive", "Disabled" }, P.dim)
	set({ "Label", "Default" }, P.text)
	set({ "Label", "Bright" }, P.white)
	set({ "Label", "Dark" }, P.text)
	set({ "Label", "Highlight" }, P.blue)
	set({ "Tree", "Lines" }, P.line)
	set({ "Tree", "Normal" }, P.text)
	set({ "Tree", "Hover" }, P.white)
	set({ "Tree", "Selected" }, P.blue)
	set({ "Category", "Header" }, P.text)
	set({ "Category", "Header_Closed" }, P.dim)
	for _, ln in ipairs({ "Line", "LineAlt" }) do
		set({ "Category", ln, "Text" }, P.text)
		set({ "Category", ln, "Text_Hover" }, P.white)
		set({ "Category", ln, "Text_Selected" }, P.white)
		set({ "Category", ln, "Button" }, ln == "Line" and P.panel or P.panel2)
		set({ "Category", ln, "Button_Hover" }, P.chipHov)
		set({ "Category", ln, "Button_Selected" }, P.down)
	end
	set({ "Properties", "Line_Normal" }, P.panel)
	set({ "Properties", "Line_Selected" }, P.down)
	set({ "Properties", "Line_Hover" }, P.chipHov)
	set({ "Properties", "Title" }, P.text)
	set({ "Properties", "Column_Normal" }, P.panel2)
	set({ "Properties", "Column_Selected" }, P.down)
	set({ "Properties", "Column_Hover" }, P.chipHov)
	set({ "Properties", "Border" }, P.line)
	set({ "Properties", "Label_Normal" }, P.text)
	set({ "Properties", "Label_Selected" }, P.white)
	set({ "Properties", "Label_Hover" }, P.white)
	C.TooltipText = P.text
	SKIN.Colours = C

	SKIN.colTextEntryText = P.text
	SKIN.colTextEntryTextHighlight = P.hl
	SKIN.colTextEntryTextCursor = P.white
	SKIN.colTextEntryTextPlaceholder = P.dim

	function SKIN:PaintFrame(panel, w, h)
		Box(8, 0, 0, w, h, P.frame)
		Box(8, 0, 0, w, 24, P.bar)
		surface.SetDrawColor(P.blue.r, P.blue.g, P.blue.b, 110)
		surface.DrawRect(0, 24, w, 1)
	end

	function SKIN:PaintPanel(panel, w, h)
		if not panel.m_bBackground then return end
		Box(4, 0, 0, w, h, panel.m_bDisabled and P.dark or P.panel)
	end

	function SKIN:PaintButton(panel, w, h)
		if not panel.m_bBackground then return end
		local col = P.chip
		if Call(panel, "GetDisabled") then col = P.dark
		elseif panel.Depressed or Call(panel, "IsSelected") or Call(panel, "GetToggle") then col = P.down
		elseif panel.Hovered then col = P.chipHov end
		Box(4, 0, 0, w, h, col)
	end

	function SKIN:PaintTab(panel, w, h)
		if Call(panel, "IsActive") then
			Box(4, 0, 0, w, h, P.panel)
			surface.SetDrawColor(P.blue)
			surface.DrawRect(4, 0, w - 8, 2)
		else
			Box(4, 0, 0, w, h, panel.Hovered and P.chipHov or P.chip)
		end
	end

	function SKIN:PaintPropertySheet(panel, w, h)
		local tab = Call(panel, "GetActiveTab")
		local off = IsValid(tab) and (tab:GetTall() - 8) or 0
		Box(6, 0, off, w, h - off, P.panel)
	end

	function SKIN:PaintCategoryList(panel, w, h)
		Box(4, 0, 0, w, h, P.dark)
	end

	function SKIN:PaintCollapsibleCategory(panel, w, h)
		local hh = Call(panel, "GetHeaderHeight") or 20
		if h <= hh then
			Box(4, 0, 0, w, h, P.head)
			if panel.GetExpanded and not panel:GetExpanded() then
				draw.SimpleText("+", "DermaDefaultBold", w - 10, h * 0.5, P.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			return
		end
		Box(4, 0, 0, w, h, P.panel2)
		Box(4, 0, 0, w, hh, P.head)
		surface.SetDrawColor(P.blue.r, P.blue.g, P.blue.b, 90)
		surface.DrawRect(0, hh - 1, w, 1)
	end

	function SKIN:PaintMenu(panel, w, h)
		Box(0, 0, 0, w, h, P.frame)
		surface.SetDrawColor(P.line)
		surface.DrawOutlinedRect(0, 0, w, h)
	end

	function SKIN:PaintMenuSpacer(panel, w, h)
		surface.SetDrawColor(P.line)
		surface.DrawRect(4, math.floor(h / 2), w - 8, 1)
	end

	function SKIN:PaintMenuOption(panel, w, h)
		if panel.m_bBackground and (panel.Hovered or panel.Highlight) then Box(0, 0, 0, w, h, P.chipHov) end
		if Call(panel, "GetChecked") and self.tex and self.tex.Menu_Check then self.tex.Menu_Check(5, h / 2 - 7, 15, 15) end
	end

	function SKIN:PaintTextEntry(panel, w, h)
		if panel.m_bBackground then
			Box(4, 0, 0, w, h, P.input)
			surface.SetDrawColor(panel:HasFocus() and P.blue or P.line)
			surface.DrawOutlinedRect(0, 0, w, h)
		end
		local hl, cur = self.colTextEntryTextHighlight, self.colTextEntryTextCursor
		local ph = Call(panel, "GetPlaceholderText")
		local txt = panel:GetText() or ""
		if isstring(ph) and string.Trim(ph) ~= "" and txt == "" then
			local str = ph
			if string.sub(str, 1, 1) == "#" then str = string.sub(str, 2) end
			panel:SetText(language.GetPhrase(str))
			panel:DrawTextEntryText(P.dim, hl, cur)
			panel:SetText(txt)
			return
		end
		local tc = Call(panel, "GetTextColor")
		panel:DrawTextEntryText(IsColor(tc) and tc or P.text, hl, cur)
	end

	function SKIN:PaintComboBox(panel, w, h)
		local col = P.input
		if panel.Depressed or Call(panel, "IsMenuOpen") then col = P.chip
		elseif panel.Hovered then col = P.chipHov end
		Box(4, 0, 0, w, h, col)
		surface.SetDrawColor(P.line)
		surface.DrawOutlinedRect(0, 0, w, h)
	end

	function SKIN:PaintComboDownArrow(panel, w, h)
		Arrow(w, h, false, P.text)
	end

	function SKIN:PaintListView(panel, w, h)
		if not panel.m_bBackground then return end
		Box(0, 0, 0, w, h, P.input)
	end

	function SKIN:PaintListViewLine(panel, w, h)
		if Call(panel, "IsSelected") then
			surface.SetDrawColor(P.down)
			surface.DrawRect(0, 0, w, h)
		elseif panel.Hovered then
			surface.SetDrawColor(P.chipHov)
			surface.DrawRect(0, 0, w, h)
		elseif panel.m_bAlt then
			surface.SetDrawColor(255, 255, 255, 8)
			surface.DrawRect(0, 0, w, h)
		end
	end

	function SKIN:PaintTree(panel, w, h)
		if not panel.m_bBackground then return end
		Box(0, 0, 0, w, h, P.input)
	end

	function SKIN:PaintVScrollBar(panel, w, h)
		Box(4, 0, 0, w, h, P.dark)
	end

	function SKIN:PaintScrollBarGrip(panel, w, h)
		local col = P.chipHov
		if panel.Depressed then col = P.down elseif panel.Hovered then col = P.grip end
		Box(4, 2, 0, w - 4, h, col)
	end

	function SKIN:PaintButtonUp(panel, w, h)
		Box(4, 1, 1, w - 2, h - 2, panel.Hovered and P.chipHov or P.chip)
		Arrow(w, h, true, P.text)
	end

	function SKIN:PaintButtonDown(panel, w, h)
		Box(4, 1, 1, w - 2, h - 2, panel.Hovered and P.chipHov or P.chip)
		Arrow(w, h, false, P.text)
	end

	function SKIN:PaintNumSlider(panel, w, h)
		surface.SetDrawColor(P.line)
		surface.DrawRect(8, h / 2 - 1, w - 15, 2)
		local n = panel.m_iNotches
		if not n or n <= 0 then return end
		local space = (w - 16) / n
		surface.SetDrawColor(P.dim)
		for i = 0, n do surface.DrawRect(8 + math.ceil(i * space), h / 2 + 4, 1, 4) end
	end

	derma.DefineSkin(SKIN_NAME, "HS2 dark-blue skin for the Q menu", SKIN)
	return true
end

local built = false
local function Ensure()
	if not built then built = Build() and true or false end
	return built
end

local function Apply(pnl)
	if not IsValid(pnl) then return end
	local want = cv:GetBool()
	if want and not Ensure() then return end
	local target = want and SKIN_NAME or nil
	if pnl.HS2_QSkin == target then return end
	pnl.HS2_QSkin = target
	pnl:SetSkin(target or "Default")
	if derma.RefreshSkins then derma.RefreshSkins() end
	pnl:InvalidateChildren(true)
end

local function ApplyAll()
	Apply(g_SpawnMenu)
	Apply(g_ContextMenu)
end
HS2_QMenuSkinApply = ApplyAll

hook.Add("OnSpawnMenuOpen", "HS2_QMenuSkin", function() ApplyAll() end)
hook.Add("OnContextMenuOpen", "HS2_QMenuSkin", function() ApplyAll() end)
hook.Add("PostReloadToolsMenu", "HS2_QMenuSkin", function() timer.Simple(0, ApplyAll) end)
-- F1 может открывать меню в обход хуков — тогда скин подхватится в течение секунды
timer.Create("HS2_QMenuSkin", 1, 0, function()
	if (IsValid(g_SpawnMenu) and g_SpawnMenu:IsVisible()) or (IsValid(g_ContextMenu) and g_ContextMenu:IsVisible()) then ApplyAll() end
end)
cvars.AddChangeCallback("hs2_cl_qmenu_skin", function() timer.Simple(0, ApplyAll) end, "HS2_QMenuSkin")
