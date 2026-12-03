--[[ HS2 PAUSE MENU (Esc): собственное меню паузы в стиле HUD
     бежевые рваные плашки, чёрный контур, плоские жёлтый/фиолетовый акценты, синяя тень.
     Shift+Esc — стандартное меню GMod. ]]

local PM = { open = false, t0 = 0, closing = false, cd = 0, confirm = false }
HS2_PauseMenu = PM

local C = {
	paper = Color(214, 196, 156),
	paperHi = Color(236, 220, 176),
	ink = Color(14, 12, 18),
	shadow = Color(40, 90, 210),
	yellow = Color(240, 200, 70),
	purple = Color(110, 70, 190),
	red = Color(210, 60, 55),
	dim = Color(0, 0, 0, 170),
}

local blurMat = Material("pp/blurscreen")
local function L(ru, en) return HS2_TR and HS2_TR(ru, en) or ru end

local function Poly(x, y, w, h, seed, jag)
	if HS2_HandPoly then return HS2_HandPoly(x, y, w, h, seed, jag) end
	return { { x = x, y = y }, { x = x + w, y = y }, { x = x + w, y = y + h }, { x = x, y = y + h } }
end

local function Shift(pts, dx, dy)
	local o = {}
	for i, v in ipairs(pts) do o[i] = { x = v.x + dx, y = v.y + dy } end
	return o
end

-- плашка: синяя тень -> чёрный контур -> плоская заливка
local function Plate(x, y, w, h, fill, a, seed)
	a = a or 255
	draw.NoTexture()
	surface.SetDrawColor(C.shadow.r, C.shadow.g, C.shadow.b, a * 0.9)
	surface.DrawPoly(Shift(Poly(x, y, w, h, seed, 2), 5, 5))
	surface.SetDrawColor(C.ink.r, C.ink.g, C.ink.b, a)
	surface.DrawPoly(Poly(x - 3, y - 3, w + 6, h + 6, seed + 100, 2))
	surface.SetDrawColor(fill.r, fill.g, fill.b, a)
	surface.DrawPoly(Poly(x, y, w, h, seed, 2))
end

local function Ease(t) return 1 - math.pow(1 - math.Clamp(t, 0, 1), 3) end

local function Alpha()
	local t = (RealTime() - PM.t0) / 0.25
	return PM.closing and (1 - Ease(t)) or Ease(t)
end

local function Close(instant)
	if not PM.open then return end
	if instant or not IsValid(PM.frame) then
		if IsValid(PM.frame) then PM.frame:Remove() end
		PM.open, PM.closing, PM.frame = false, false, nil
		return
	end
	PM.closing = true
	PM.t0 = RealTime()
	PM.frame:SetMouseInputEnabled(false)
	timer.Create("HS2_PauseClose", 0.25, 1, function() Close(true) end)
end
PM.Close = Close

local function RoundStateText()
	local st = GetGlobalInt("HS2_State", 0)
	if st == 1 then
		if GetGlobalBool("HS2_LMS", false) then return L("Раунд: LMS", "Round: LMS") end
		local left = math.max(0, GetGlobalFloat("HS2_EndTime", 0) - CurTime())
		return L("Раунд идёт — ", "Round in progress — ") .. string.FormattedTime(left, "%02i:%02i")
	elseif st == 2 then
		return L("Раунд окончен", "Round over")
	end
	return L("Лобби — ожидание игроков", "Lobby — waiting for players")
end

local function Btn(parent, text, y, accent, onClick, seed)
	local b = vgui.Create("DButton", parent)
	b:SetText("")
	b:SetPos(40, y)
	b:SetSize(300, 50)
	b.hs2Off = 0
	b.OnCursorEntered = function()
		if HS2_PlayUISound then HS2_PlayUISound("hover") end
	end
	b.Paint = function(s, w, h)
		local hov = s:IsHovered()
		s.hs2Off = Lerp(FrameTime() * 14, s.hs2Off, hov and 12 or 0)
		local o = math.floor(s.hs2Off)
		local a = 255 * Alpha()
		Plate(4 + o, 4, w - 20, h - 12, hov and C.paperHi or C.paper, a, seed)
		-- плоская полоска-акцент слева
		draw.NoTexture()
		surface.SetDrawColor(accent.r, accent.g, accent.b, a)
		surface.DrawRect(10 + o, 10, 8, h - 24)
		draw.SimpleText(s.hs2Label or text, "HS2_ScoreSmall", 30 + o, h / 2 - 4, Color(C.ink.r, C.ink.g, C.ink.b, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	b.DoClick = function(s)
		if HS2_PlayUISound then HS2_PlayUISound("click") end
		onClick(s)
	end
	return b
end

local function Open()
	if PM.open then return end
	PM.open, PM.closing, PM.confirm = true, false, false
	PM.t0 = RealTime()

	local f = vgui.Create("EditablePanel")
	f:SetSize(ScrW(), ScrH())
	f:SetPos(0, 0)
	f:MakePopup()
	f:SetKeyboardInputEnabled(false)
	PM.frame = f
	if HS2_UIFrameSounds then HS2_UIFrameSounds(f) end

	f.Paint = function(s, w, h)
		local a = Alpha()
		-- затемнение + размытие
		surface.SetDrawColor(255, 255, 255, 255 * a)
		surface.SetMaterial(blurMat)
		for i = 1, 3 do
			blurMat:SetFloat("$blur", i * 1.6 * a)
			blurMat:Recompute()
			render.UpdateScreenEffectTexture()
			surface.DrawTexturedRect(0, 0, w, h)
		end
		surface.SetDrawColor(0, 0, 0, 165 * a)
		surface.DrawRect(0, 0, w, h)
	end

	-- левая колонка выезжает слева
	local col = vgui.Create("Panel", f)
	col:SetSize(380, 560)
	col.Think = function(s)
		local e = Alpha()
		s:SetPos(-380 + (380 + 60) * e, ScrH() / 2 - 280)
	end
	col.Paint = function(s, w, h)
		local a = 255 * Alpha()
		Plate(30, 0, 310, 70, C.yellow, a, 3)
		draw.SimpleText(L("ПАУЗА", "PAUSE"), "HS2_ScoreSmall", 50, 34, Color(C.ink.r, C.ink.g, C.ink.b, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("Hide and Seek 2", "HS2_ScoreSmall", 320, 34, Color(C.ink.r, C.ink.g, C.ink.b, a * 0.8), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleTextOutlined(L("Shift+Esc — стандартное меню", "Shift+Esc — default menu"), "HS2_ScoreSmall", 40, h - 16, Color(220, 220, 220, a * 0.85), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, a))
	end

	local y = 96
	Btn(col, L("Продолжить", "Resume"), y, C.yellow, function() Close() end, 11)
	y = y + 62
	Btn(col, L("Меню", "Menu"), y, C.purple, function()
		Close(true)
		if HS2_OpenMenu then HS2_OpenMenu() end
	end, 12)
	y = y + 62
	Btn(col, L("Настройки игры", "Game settings"), y, C.purple, function()
		Close(true)
		gui.ActivateGameUI()
		RunConsoleCommand("gamemenucommand", "openoptionsdialog")
	end, 13)
	y = y + 62
	Btn(col, L("Игроки / сервер", "Players / server"), y, C.yellow, function()
		-- переключает вид боковой панели: игроки <-> сервер
		PM.view = (PM.view == "players") and "server" or "players"
		if PM.Rebuild then PM.Rebuild() end
	end, 14)
	y = y + 62
	-- AFK (hs2_afk.lua): уйти в наблюдатели и не участвовать в раундах / вернуться
	local afk = HS2_IsAFK and HS2_IsAFK(LocalPlayer())
	Btn(col, afk and L("Вернуться из AFK", "Back from AFK") or L("Отойти (AFK)", "Go AFK"), y, C.yellow, function()
		Close()
		RunConsoleCommand("hs2_afk")
	end, 16)
	y = y + 62
	local disc = Btn(col, L("Отключиться", "Disconnect"), y, C.red, function(s)
		if not PM.confirm then
			PM.confirm = true
			s.hs2Label = L("Точно отключиться? Нажми ещё раз", "Really disconnect? Click again")
			timer.Create("HS2_PauseConfirm", 3, 1, function()
				PM.confirm = false
				if IsValid(s) then s.hs2Label = nil end
			end)
			return
		end
		RunConsoleCommand("disconnect")
	end, 15)

	-- правая боковая панель почти на всю высоту: вкладки «Игроки» / «Сервер»
	PM.view = PM.view or "players"
	local sideW = math.min(520, math.floor(ScrW() * 0.36))
	local side = vgui.Create("Panel", f)
	side:SetSize(sideW, ScrH() - 80)
	side.Think = function(s)
		local e = Alpha()
		s:SetPos(ScrW() - sideW - 30 + (1 - e) * (sideW + 60), 40)
	end
	side.Paint = function(s, w, h)
		Plate(10, 10, w - 30, h - 30, C.paper, 255 * Alpha(), 21)
	end

	local function TabBtn(text, key, x)
		local b = vgui.Create("DButton", side)
		b:SetText("")
		b:SetPos(x, 22)
		b:SetSize(150, 40)
		b.OnCursorEntered = function() if HS2_PlayUISound then HS2_PlayUISound("hover") end end
		b.Paint = function(btn, w, h)
			local act = PM.view == key
			local a = 255 * Alpha()
			Plate(2, 2, w - 10, h - 10, act and C.yellow or (btn:IsHovered() and C.paperHi or C.paper), a, key == "players" and 31 or 32)
			draw.SimpleText(text, "HS2_ScoreSmall", w / 2 - 4, h / 2 - 4, Color(C.ink.r, C.ink.g, C.ink.b, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		b.DoClick = function()
			if HS2_PlayUISound then HS2_PlayUISound("click") end
			PM.view = key
			PM.Rebuild()
		end
	end
	TabBtn(L("Игроки", "Players"), "players", 28)
	TabBtn(L("Сервер", "Server"), "server", 184)

	local body = vgui.Create("DScrollPanel", side)
	body:SetPos(28, 74)
	body:SetSize(sideW - 64, ScrH() - 80 - 110)
	body.Paint = function() end
	local vbar = body:GetVBar()
	vbar:SetWide(8)
	vbar.Paint = function() end
	vbar.btnUp.Paint = function() end
	vbar.btnDown.Paint = function() end
	vbar.btnGrip.Paint = function(g, w, h)
		surface.SetDrawColor(C.purple.r, C.purple.g, C.purple.b, 255 * Alpha())
		surface.DrawRect(1, 0, w - 2, h)
	end

	local function Line(text, col, tall)
		local l = vgui.Create("DLabel", body)
		l:Dock(TOP)
		l:DockMargin(4, 2, 4, 2)
		l:SetTall(tall or 26)
		l:SetFont("HS2_ScoreSmall")
		l:SetText(text)
		l:SetTextColor(col or C.ink)
		return l
	end

	local function TeamInfo(p)
		local t = p:Team()
		if t == TEAM_HS_KILLER then return L("Киллер", "Killer"), C.red end
		if t == TEAM_HS_SURVIVOR then return L("Выживший", "Survivor"), Color(60, 140, 80) end
		return L("Ожидает", "Waiting"), Color(90, 90, 100)
	end

	function PM.Rebuild()
		if not IsValid(body) then return end
		body:Clear()

		if PM.view == "server" then
			Line(L("СЕРВЕР", "SERVER"), C.purple, 30)
			Line(GetHostName())
			Line(L("Режим: ", "Mode: ") .. "Hide and Seek 2")
			Line(L("Карта: ", "Map: ") .. game.GetMap())
			Line(L("Игроков: ", "Players: ") .. player.GetCount() .. " / " .. game.MaxPlayers())
			local st = Line(RoundStateText(), C.purple)
			st.Think = function(l) l:SetText(RoundStateText()) end
			local me = LocalPlayer()
			if IsValid(me) then
				local pl = Line(L("Твой пинг: ", "Your ping: ") .. me:Ping() .. L(" мс", " ms"))
				pl.Think = function(l) if IsValid(me) then l:SetText(L("Твой пинг: ", "Your ping: ") .. me:Ping() .. L(" мс", " ms")) end end
			end
		else
			local list = player.GetAll()
			table.sort(list, function(a, b) return a:Team() > b:Team() end)
			Line(L("ИГРОКИ (", "PLAYERS (") .. #list .. L(")  — ЛКМ: заглушить/вернуть, ПКМ: профиль", ")  — LMB: mute/unmute, RMB: profile"), C.purple, 30)

			for i, p in ipairs(list) do
				local row = vgui.Create("DButton", body)
				row:Dock(TOP)
				row:DockMargin(0, 3, 0, 3)
				row:SetTall(44)
				row:SetText("")
				row.OnCursorEntered = function() if HS2_PlayUISound then HS2_PlayUISound("hover") end end
				row.Paint = function(r, w, h)
					if not IsValid(p) then return end
					local a = 255 * Alpha()
					local hov = r:IsHovered()
					Plate(4, 4, w - 16, h - 12, hov and C.paperHi or Color(226, 210, 170), a, 40 + i)
					local tname, tcol = TeamInfo(p)
					surface.SetDrawColor(tcol.r, tcol.g, tcol.b, a)
					surface.DrawRect(10, 10, 6, h - 24)
					local ink = Color(C.ink.r, C.ink.g, C.ink.b, a)
					local name = p:Nick()
					if p == LocalPlayer() then name = name .. L(" (ты)", " (you)") end
					draw.SimpleText(name, "HS2_ScoreSmall", 24, h / 2 - 4, ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					local status = tname .. (p:Alive() and "" or L(" · мёртв", " · dead")) .. (p:IsMuted() and L(" · заглушён", " · muted") or "")
					draw.SimpleText(status, "HS2_ScoreSmall", w - 90, h / 2 - 4, Color(tcol.r, tcol.g, tcol.b, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
					local ping = p:Ping()
					local pc = ping < 80 and Color(50, 130, 70) or (ping < 150 and Color(170, 120, 20) or C.red)
					draw.SimpleText(ping .. L(" мс", " ms"), "HS2_ScoreSmall", w - 20, h / 2 - 4, Color(pc.r, pc.g, pc.b, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
				end
				row.DoClick = function()
					if IsValid(p) and p ~= LocalPlayer() then
						p:SetMuted(not p:IsMuted())
						if HS2_PlayUISound then HS2_PlayUISound("click") end
					end
				end
				row.DoRightClick = function()
					if IsValid(p) then p:ShowProfile() end
				end
			end
		end

		body:InvalidateLayout(true)
		body:GetCanvas():InvalidateLayout(true)
	end

	PM.Rebuild()

	-- список игроков обновляется сам при входе/выходе
	PM.lastCount = player.GetCount()
	side.Think = (function(base)
		return function(s)
			base(s)
			if player.GetCount() ~= PM.lastCount then
				PM.lastCount = player.GetCount()
				PM.Rebuild()
			end
		end
	end)(side.Think)

	f.Think = function()
		-- закрываемся, если открылось другое меню
		if PM.closing then return end
		if IsValid(HS2_MenuFrame) or IsValid(HS2_AdminFrame) or (HS2_CharMenu and IsValid(HS2_CharMenu.frame)) or (IsValid(g_SpawnMenu) and g_SpawnMenu:IsVisible()) then
			Close(true)
		end
	end
end
PM.Open = Open

hook.Add("OnPauseMenuShow", "HS2_PauseMenu", function()
	-- Esc на титульном экране при входе — закрывает его, а не открывает паузу
	if HS2_Welcome and HS2_Welcome.open then
		HS2_Welcome.Close()
		return false
	end

	-- Esc во время назначения клавиши (вкладка «Бинды») только отменяет захват
	if HS2_BindCapturing then return false end

	-- r16: Esc в окне задания только закрывает задание (и в тот же момент пауза не открывается)
	if IsValid(HS2_TaskUI) then
		if HS2_TaskCloseUI then HS2_TaskCloseUI() else HS2_TaskUI:Remove() end
		return false
	end
	if HS2_TaskClosedAt and RealTime() - HS2_TaskClosedAt < 0.4 then return false end

	-- Esc при открытом O-меню / колесе эмоций закрывает их, а не открывает паузу
	if IsValid(HS2_MenuFrame) and HS2_MenuFrame:IsVisible() then
		HS2_MenuFrame:Close()
		return false
	end

	-- Esc в окне персонажей/магазина/эмоций возвращает в O-меню
	if HS2_CharMenu and IsValid(HS2_CharMenu.frame) and HS2_CharMenu.Back then
		HS2_CharMenu.Back()
		return false
	end

	if HS2_EmoteWheel and HS2_EmoteWheel.open then
		HS2_EmoteWheel.Close()
		return false
	end

	-- Shift+Esc -> стандартное меню
	if input.IsShiftDown() then
		Close(true)
		return
	end

	-- защита от многократного срабатывания
	local now = RealTime()
	if now < PM.cd then return false end
	PM.cd = now + 0.25

	-- r23: вместо отдельного меню паузы Esc открывает приветственный экран режима
	-- (его функции — AFK, меню режима, выход — уже там). Shift+Esc остаётся для стандартного.
	if HS2_Welcome and HS2_Welcome.Open then
		HS2_Welcome.Open(false)
		return false
	end

	if PM.open and not PM.closing then
		Close()
	else
		Open()
	end

	return false
end)

-- на случай, если стандартный UI всё же показался вместе с нашим
hook.Add("Think", "HS2_PauseMenuGuard", function()
	if PM.open and not PM.closing and gui.IsGameUIVisible() and not input.IsShiftDown() then
		gui.HideGameUI()
	end
end)
