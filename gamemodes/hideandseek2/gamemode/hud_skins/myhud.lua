--[[ HS2 ARTIST HUD: myhud v4 (точные размеры арт-пака)
     icon 90x70 | money 196x77 | o_menu 926x659 | tab_menu 1000x800 | timer 411x205 ]]
local SKIN = {}
SKIN.name = "Artist HUD"

local CFG = {
	timer = { w = 411, h = 205, y = 0, t1 = 0.225, t2 = 0.455, x1 = 0.50, chip = 0.56 },
	money = { w = 196, h = 77, y = 0, right = 0, t1 = 0.40, t2 = 0.64, tx = 20 },
	menu = { w = 923, h = 659 },
	profile = { w = 560, h = 448 }, -- 1000x800 = 1.25 => 560x448 без искажения
	tab = { w = 90, h = 70, pad = 2, top = 18, left = 30 },
}

local TEX = {
	timer = "timer",
	money = "money_right_up",
	menu = "o_menu",
	profile = "tab_menu",
	icons = { "icon_profile", "icon_people", "icon_characters", "icon_shop", "icon_models", "icon_settings" },
}

HS2_MyHUD_Cache = HS2_MyHUD_Cache or {}
local function TexMat(name)
	if not name or name == "" then return nil end
	if HS2_MyHUD_Cache[name] ~= nil then
		return HS2_MyHUD_Cache[name] ~= false and HS2_MyHUD_Cache[name] or nil
	end
	local m = Material("hs2/hud/" .. name .. ".png", "smooth noclamp")
	if not m or m:IsError() then m = Material("hs2/hud/" .. name) end
	if not m or m:IsError() then
		m = false
		print("[HS2 myhud] MISSING MATERIAL: materials/hs2/hud/" .. name)
	end
	HS2_MyHUD_Cache[name] = m
	return m
end

local function Tex(name, x, y, w, h)
	local m = TexMat(name)
	if not m then
		surface.SetDrawColor(30, 30, 36, 220)
		surface.DrawRect(x, y, w, h)
		return false
	end
	surface.SetMaterial(m)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.DrawTexturedRect(x, y, w, h)
	return true
end

-- иконки: вписать без искажения (родной аспект 90x70)
local function TexIcon(name, x, y, w, h)
	local m = TexMat(name)
	if not m then return end
	local dw, dh = w, h
	local ar = 90 / 70
	if dw / dh > ar then dw = dh * ar else dh = dw / ar end
	surface.SetMaterial(m)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.DrawTexturedRect(x + (w - dw) / 2, y + (h - dh) / 2, dw, dh)
end

local function Text(str, font, x, y, col, align)
	draw.SimpleTextOutlined(str, font, x, y, col, align or TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 210))
end

local function StamColor(f)
	if f > 0.6 then return Color(110, 220, 110) end
	if f > 0.3 then return Color(240, 200, 70) end
	return Color(240, 90, 80)
end

--[[ ===== Выезд HUD после заставки: верх — сверху вниз, правое — справа налево ===== ]]
local ANIM = { top = 0, right = 0 }

local function IntroActive()
	return HS2_Intro ~= nil and (CurTime() - HS2_Intro.start) < (HS2_Intro.dur or 4.5)
end

local function UpdateAnim()
	local t = (CurTime() - (HS2_HUDAnimStart or 0)) / 0.7
	local e = 1 - math.pow(1 - math.Clamp(t, 0, 1), 3)
	ANIM.top = -(CFG.timer.h + 40) * (1 - e)
	ANIM.right = (CFG.money.w + CFG.money.right + 40) * (1 - e)
end

--[[ ===== HUD ===== ]]
local function TimerPanel(d, cx)
	local c = setmetatable({ y = CFG.timer.y + ANIM.top }, { __index = CFG.timer })
	Tex(TEX.timer, cx - c.w / 2, c.y, c.w, c.h)
	if d.state == 0 then
		Text(HS2_T("hud_players_count", #player.GetAll()), "HS2_ScoreSmall", cx, c.y + c.h * c.t2, Color(150, 150, 150))
	elseif d.state == 1 then
		Text(string.FormattedTime(d.timeLeft, "%02i:%02i"), HS2_UI.fontLarge, cx, c.y + c.h * c.t1, d.lms and Color(255, 120, 120) or Color(255, 255, 255))
		Text(d.lms and "LMS" or HS2_TR("РАУНД", "ROUND"), "HS2_ScoreSmall", cx, c.y + c.h * c.t2, d.lms and Color(255, 150, 150) or Color(150, 150, 150))
	else
		Text(HS2_TR("КОНЕЦ", "END"), HS2_UI.fontSmall, cx, c.y + c.h * 0.5, Color(220, 220, 220))
	end
end

local function MoneyCard(d, scrW)
	local c = CFG.money
	local x = scrW - c.right - c.w + ANIM.right
	Tex(TEX.money, x, c.y, c.w, c.h)
	Text(tostring(d.money), HS2_UI.fontSmall, x + c.w - c.tx, c.y + c.h * c.t1, HS2_UI.moneyColor, TEXT_ALIGN_RIGHT)
	Text(HS2_TR("В", "S", "S") .. " " .. d.levelSurv .. "  " .. HS2_TR("К", "K", "A") .. " " .. d.levelKill, "HS2_ScoreSmall", x + c.w - c.tx, c.y + c.h * c.t2, Color(170, 220, 170), TEXT_ALIGN_RIGHT)
end

local function RoleChip(d, cx, y)
	local label = d.state == 0 and HS2_TR("ЛОББИ", "LOBBY") or team.GetName(d.team)
	local tc = d.teamColor or Color(200, 200, 200)
	local pc = Color(math.floor((tc.r + 510) / 3), math.floor((tc.g + 510) / 3), math.floor((tc.b + 510) / 3))
	HS2_ArtChip(HS2_Upper(label or ""), "HS2_ScoreSmall", cx, y, 1, 12, pc, 245)
end

local function HealthChip(d)
	local col = d.health > 60 and Color(110, 220, 110) or (d.health > 30 and Color(240, 200, 70) or Color(240, 90, 80))
	local pc = d.health > 60 and HS2_PASTEL.mint or (d.health > 30 and HS2_PASTEL.butter or HS2_PASTEL.pink)
	HS2_ArtChip(HS2_TR("HP ", "HP ") .. d.health, "HS2_ScoreSmall", 18, ScrH() - 46, 0, 13, pc, 245)
end

-- r16: истощение = окно отдыха с сервера (HS2_ExhUntil, длительность — hs2_exhaust_time).
-- Пока оно идёт, полоска мигает целиком, а дыхание звучит ровно столько же и обрывается вместе с миганием
HS2_StamExhausted = false
local exhSnd

hook.Add("Think", "HS2_StamExhaust", function()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	local on = lp:Alive() and CurTime() < lp:GetNWFloat("HS2_ExhUntil", 0)
	if on and not HS2_StamExhausted then
		HS2_ExhT0 = RealTime()
		local v = math.Clamp((HS2_Vol and HS2_Vol("fx")) or 1, 0, 1)
		if v > 0 then
			exhSnd = CreateSound(lp, "player/breathe1.wav")
			exhSnd:PlayEx(v, 100)
		end
	elseif on and exhSnd and not exhSnd:IsPlaying() then
		exhSnd:Play() -- короткий файл: повторяем до конца отдыха
	elseif not on and exhSnd then
		exhSnd:Stop()
		exhSnd = nil
	end
	HS2_StamExhausted = on
end)

function HS2_ExhBlink()
	return 0.35 + 0.65 * math.abs(math.sin((RealTime() - (HS2_ExhT0 or 0)) * 6))
end

local function StaminaBar(d, cx, scrH)
	local m = HS2_ArtMat and HS2_ArtMat("stamina_bar")
	if m then
		-- арт stamina_bar.png 400x100: рамка тусклая, «заряд» вырезается по доле стамины
		local w, h = 400, 100
		local x, y = cx - w / 2, scrH - 110
		local f = math.Clamp(d.fraction, 0, 1)
		local l, r = 85 / 400, 330 / 400 -- полоса заряда внутри арта
		surface.SetMaterial(m)
		surface.SetDrawColor(255, 255, 255, 90)
		surface.DrawTexturedRect(x, y, w, h)
		local u2 = l + (r - l) * f
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRectUV(x, y, w * u2, h, 0, 0, u2, 1)
		-- истощение: мигает белым вся полоса заряда — тот же размер и место, что у синей
		if HS2_StamExhausted then
			surface.SetDrawColor(255, 255, 255, 200 * HS2_ExhBlink())
			surface.DrawRect(x + w * l, y + h * 0.37, w * (r - l), h * 0.26)
		end
		Text(math.floor(d.stamina) .. " / " .. math.floor(d.maxStamina), "HS2_ScoreSmall", cx, y + h * 0.47, Color(255, 255, 255, 230))
		return
	end
	local w, h = 340, 24
	local x = cx - w / 2
	local y = scrH - 64
	draw.RoundedBox(12, x, y, w, h, Color(18, 18, 24, 215))
	draw.RoundedBox(12, x + 3, y + 3, (w - 6) * d.fraction, h - 6, StamColor(d.fraction))
	if HS2_StamExhausted then draw.RoundedBox(12, x + 3, y + 3, w - 6, h - 6, Color(255, 255, 255, 200 * HS2_ExhBlink())) end
	Text(math.floor(d.stamina) .. " / " .. math.floor(d.maxStamina), "HS2_ScoreSmall", cx, y + h / 2, Color(255, 255, 255, 220))
end

local function SpecPanel(d, scrW, scrH)
	if not d.spec then return end
	local w, h = 220, 54
	local x = scrW / 2 - w / 2
	local y = scrH - 130
	HS2_PastelPlate(x, y, w, h, HS2_PASTEL.lilac, 240, 14)
	local ink = HS2_UI_TEXT
	draw.SimpleText(d.spec.name, "HS2_ScoreSmall", x + w / 2, y + 12, ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	surface.SetDrawColor(22, 18, 30, 255)
	surface.DrawRect(x + 12, y + 27, w - 24, 8)
	local pc = d.spec.fraction > 0.6 and HS2_PASTEL.mint or (d.spec.fraction > 0.3 and HS2_PASTEL.butter or HS2_PASTEL.pink)
	surface.SetDrawColor(pc.r, pc.g, pc.b, 255)
	surface.DrawRect(x + 13, y + 28, (w - 26) * d.spec.fraction, 6)
	draw.SimpleText("HP " .. math.floor(d.spec.health or 0) .. "  |  " .. math.floor(d.spec.stamina or 0) .. "  |  " .. d.spec.speed .. HS2_TR(" км/ч", " km/h"), "HS2_ScoreSmall", x + w / 2, y + 44, ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-- подсказка ПНВ: правый нижний угол (раньше y=220 справа и перекрывалась текстом)
local function NVText()
	local x, y = ScrW() - 20 + ANIM.right, ScrH() - 30
	if HS2_NVOn == true then
		HS2_ArtChip(HS2_T("nv_active"), "HS2_ScoreSmall", x, y - 14, 2, 15, HS2_PASTEL.sky, 240)
	else
		HS2_ArtChip(HS2_T("nv_hint"), "HS2_ScoreSmall", x, y - 14, 2, 16, nil, 200)
	end
end

function SKIN.Draw(ply, d)
	if IntroActive() then return end
	UpdateAnim()
	local scrW, scrH = ScrW(), ScrH()
	local cx = scrW / 2
	TimerPanel(d, cx)
	RoleChip(d, cx, CFG.timer.y + ANIM.top + CFG.timer.h * CFG.timer.chip)
	MoneyCard(d, scrW)
	HS2_ArtChip(d.speed .. HS2_TR(" км/ч", " km/h"), "HS2_ScoreSmall", cx, scrH - 30, 1, 17, nil, 200)
	if d.alive and not (d.team == TEAM_HS_SURVIVOR and HS2_AbilityCardActive and HS2_AbilityCardActive(ply)) then
		HealthChip(d)
	end
	if d.state == 1 and d.alive and d.team ~= TEAM_HS_WAITING then
		-- во время плашки LMS стамина скрыта и затем плавно возвращается
		local sa = HS2_StamHUDAlpha and HS2_StamHUDAlpha() or 1
		if sa > 0.01 then
			surface.SetAlphaMultiplier(sa)
			StaminaBar(d, cx, scrH)
			if GetConVarNumber("hs2_cl_crossstam") == 1 and HS2_HandStaminaRing then
				HS2_HandStaminaRing(d.fraction, HS2_StamExhausted and 220 * HS2_ExhBlink() or 220)
			end
			surface.SetAlphaMultiplier(1)
		end
	end
end

function SKIN.DrawSurvivor(ply, d)
	SKIN.Draw(ply, d)
	if IntroActive() then return end
end

function SKIN.DrawKiller(ply, d)
	SKIN.Draw(ply, d)
	if IntroActive() then return end
	NVText()
end

function SKIN.DrawSpectator(ply, d)
	if IntroActive() then return end
	UpdateAnim()
	local scrW, scrH = ScrW(), ScrH()
	TimerPanel(d, scrW / 2)
	HS2_ArtChip(HS2_TR("НАБЛЮДАТЕЛЬ", "SPECTATOR"), "HS2_ScoreSmall", scrW / 2, CFG.timer.y + ANIM.top + CFG.timer.h * CFG.timer.chip, 1, 18, HS2_PASTEL.lilac, 245)
	if HS2_NVAllowed and HS2_NVAllowed() then NVText() end
	SpecPanel(d, scrW, scrH)
	HS2_ArtChip(HS2_T("spec_hint"), "HS2_ScoreSmall", scrW / 2, scrH - 40, 1, 19, nil, 210)
end

function SKIN.DrawLobby(ply, d)
	SKIN.Draw(ply, d)
end

--[[ Старт LMS: арт художника (materials/hs2/hud/lms_start.png и варианты lms_start_1..6, все 1424x1033).
     Вариант выбирает сервер (глобальная HS2_LMS_Plate, 0 = исходный); если файла нет — исходный.
     Выпрыгивает с перелётом масштаба, трясётся после «удара», слегка покачивается.
     Возвращает нижнюю границу картинки (под ней плашка с именем) или nil, если арта нет. ]]
local LMS_ART_W, LMS_ART_H = 1424, 1033

function HS2_MyHUD_LMSTitle(t, alpha, shake)
	local plate = GetGlobalInt("HS2_LMS_Plate", 0)
	local m = plate > 0 and TexMat("lms_start_" .. plate) or TexMat("lms_start")
	if not m then return nil end

	local sw, sh = ScrW(), ScrH()
	local plateScale = math.Clamp(GetConVarNumber("hs2_lms_plate_scale", 0.78), 0.5, 1)
	local w = math.min(sw * 0.46, sh * 0.54 * LMS_ART_W / LMS_ART_H, 820) * plateScale
	local h = w * LMS_ART_H / LMS_ART_W

	-- 0..0.35 c: вылет из 0.4 в 1.08, затем осадка к 1.0
	local k = math.Clamp(t / 0.35, 0, 1)
	local scale = t < 0.35 and (0.4 + 0.68 * (1 - math.pow(1 - k, 3))) or (1 + 0.08 * math.max(0, 1 - (t - 0.35) / 0.2))
	local dw, dh = w * scale, h * scale
	local cx = sw / 2 + (shake or 0)
	local cy = sh * 0.31 + math.sin(t * 2.2) * 3 + (shake or 0) * 0.5

	surface.SetMaterial(m)
	surface.SetDrawColor(255, 255, 255, alpha * math.Clamp(t / 0.15, 0, 1))
	surface.DrawTexturedRectRotated(cx, cy, dw, dh, math.sin(t * 1.7) * 1.2)

	return cy + h / 2
end

HS2_RegisterHUDSkin("myhud", SKIN)

if HS2_HUDSkins.default and not HS2_HUDSkins.classic then
	HS2_HUDSkins.classic = HS2_HUDSkins.default
end

hook.Add("InitPostEntity", "HS2_MyHUD_AutoSelect", function()
	timer.Simple(1.5, function()
		if cookie.GetString("hs2_hud_chosen", "") == "" then
			RunConsoleCommand("hs2_hud_skin", "forsaken")
			cookie.Set("hs2_hud_chosen", "1")
		elseif cookie.GetString("hs2_forsaken_migrated", "") == "" then
			-- одноразовый переход на Forsaken-стиль (можно вернуть myhud в настройках)
			RunConsoleCommand("hs2_hud_skin", "forsaken")
			cookie.Set("hs2_forsaken_migrated", "1")
		end
	end)
end)

--[[ ===== Убираем ЧЁРНЫЕ фоны контейнеров Derma поверх арта ===== ]]
HS2_NoPaint = HS2_NoPaint or function() end

-- кнопка Derma в палитре o_menu: тёмно-синяя заливка, голубой рваный обод
local function MenuBtnPaint(b, w, h)
	local hov, down = b:IsHovered(), b:IsDown()
	draw.NoTexture()
	surface.SetDrawColor(108, 143, 182, 255)
	surface.DrawPoly(HS2_HandPoly(1, 1, w - 2, h - 2, 541, 2))
	if down then
		surface.SetDrawColor(64, 56, 118, 255)
	elseif hov then
		surface.SetDrawColor(44, 38, 78, 255)
	else
		surface.SetDrawColor(29, 25, 53, 255)
	end
	surface.DrawPoly(HS2_HandPoly(4, 4, w - 8, h - 8, 542, 1))
end

-- r15: строки настроек O-меню — на плашках палитры o_menu (тёмно-синяя заливка, синяя тень)
local function RowPlate(pnl, w, h)
	HS2_HandPlate(2, 2, w - 7, h - 6, pnl:IsHovered() and HS2_ART.navyHi or HS2_ART.navy2, 225, pnl.hs2Seed or 1)
end
local plateSeed = 700

local function StripBG(pnl)
	for _, ch in ipairs(pnl:GetChildren()) do
		local cn = ch:GetClassName()
		-- списки рисуют непрозрачные строки сами; внутрь не лезем (иначе «размазывание» при прокрутке)
		if not (cn == "DListView" or ch.hs2KeepPaint) then
		if cn == "DPanel" or cn == "Panel" or cn == "DScrollPanel" or cn == "DPropertySheet" or cn == "DHorizontalScroller" or cn == "DScrollPanel_Canvas" then
			-- без флага: меню может переназначить Paint при обновлении данных -> снимаем каждый проход
			if ch.Paint ~= HS2_NoPaint then ch.Paint = HS2_NoPaint end
			if ch.SetPaintBackground then ch:SetPaintBackground(false) end
			-- холст скролла после Clear()/добавления меток: пересчёт, иначе текст обрезан до перетаскивания
			if cn == "DScrollPanel" and ch.GetCanvas and IsValid(ch:GetCanvas()) then
				local n = #ch:GetCanvas():GetChildren()
				if ch.hs2N ~= n then
					ch.hs2N = n
					ch:InvalidateLayout(true)
					ch:GetCanvas():InvalidateLayout(true)
				end
			end
		elseif cn == "DNumSlider" and not ch.hs2Styled then
			ch.hs2Styled = true
			plateSeed = plateSeed + 1
			ch.hs2Seed = plateSeed
			ch.Paint = RowPlate
			if IsValid(ch.Label) then ch.Label:SetTextColor(HS2_ART.ice) ch.Label:DockMargin(8, 0, 0, 0) end
			if IsValid(ch.TextArea) then ch.TextArea:SetTextColor(HS2_ART.ice) end
			if IsValid(ch.Slider) then
				ch.Slider.Paint = function(sl, w, h)
					surface.SetDrawColor(HS2_ART.navy.r, HS2_ART.navy.g, HS2_ART.navy.b, 255)
					surface.DrawRect(0, h / 2 - 3, w, 6)
					surface.SetDrawColor(HS2_ART.steel.r, HS2_ART.steel.g, HS2_ART.steel.b, 255)
					surface.DrawRect(0, h / 2 - 3, w * (sl:GetSlideX() or 0), 6)
				end
			end
		elseif cn == "DButton" and not ch.hs2Styled then
			local base = vgui.GetControlTable("DButton")
			if base and ch.Paint == base.Paint then
				ch.hs2Styled = true
				ch.Paint = MenuBtnPaint
				ch.UpdateColours = function(b) b:SetTextStyleColor(Color(196, 233, 242)) end
				if ch.SetFont then ch:SetFont("HS2_ScoreSmall") end
			end
		elseif cn == "DCheckBoxLabel" and not ch.hs2Styled then
			ch.hs2Styled = true
			plateSeed = plateSeed + 1
			ch.hs2Seed = plateSeed
			ch.Paint = RowPlate
			ch:SetTall(math.max(ch:GetTall(), 24))
			if ch.SetIndent then ch:SetIndent(6) end
			ch:SetTextColor(HS2_ART.ice)
		end
		StripBG(ch)
		end
	end
end

--[[ ===== O-MENU: точный размер 926x659 + o_menu фоном ===== ]]
local function HS2_MyHUD_RestyleMenu()
	local frame = HS2_MenuFrame
	if not IsValid(frame) then return end

	frame:SetTitle("")
	-- вкладки — отдельным рядом ПОД звёздочками арта (y ≈ 92), на всю ширину: иконки в родном
	-- размере 90x70 (раньше теснились слева от голубой плашки и сжимались до ~58 px)
	local baseW, baseH = 923, 659
	local scale = math.min(1, (ScrW() - 40) / baseW, (ScrH() - 40) / baseH)
	CFG.menu.w = math.max(320, math.floor(baseW * scale))
	CFG.menu.h = math.max(240, math.floor(baseH * scale))
	CFG.tab.left = math.floor(22 * scale)
	CFG.tab.top = math.floor(104 * scale)
	local nTabs = (IsValid(HS2_MenuSheet) and #(HS2_MenuSheet:GetItems() or {})) or 6
	local avail = CFG.menu.w - CFG.tab.left * 2 - 10
	CFG.tab.w = math.min(math.floor(90 * scale), math.floor(avail / math.max(nTabs, 1)) - 4)
	CFG.tab.h = math.floor(CFG.tab.w * 70 / 90)
	frame:SetSize(CFG.menu.w, CFG.menu.h)
	frame:SetSizable(false)
	frame:Center()
	frame:DockPadding(CFG.tab.left, CFG.tab.top, CFG.tab.left, math.floor(40 * scale))

	-- фон меню — арт o_menu.png; тёмные подложки внутренних панелей снимает StripBG
	frame.Paint = function(self, w, h)
		if not Tex(TEX.menu, 0, 0, w, h) then
			surface.SetDrawColor(28, 28, 34, 250)
			surface.DrawRect(0, 0, w, h)
		end
		-- название в голубой плашке арта (x 49..84%, y 5..12%)
		draw.SimpleText("Hide and Seek 2", HS2_UI.fontLarge, w * 0.665, h * 0.087, Color(14, 22, 52, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local basePL = frame.PerformLayout
	frame.PerformLayout = function(self, w, h)
		if basePL then basePL(self, w, h) end
		if IsValid(self.btnClose) then
			self.btnClose:SetSize(54, 42)
			self.btnClose:SetPos(w - 54 - 38, 30) -- левее, внутри рамки арта (не на обводке)
			self.btnClose:MoveToFront() -- поверх вкладок/листа, кликабельна на любой вкладке
		end
	end

	-- 11: крестик закрытия кодом в стиле HUD; лишние кнопки окна скрыты
	if IsValid(frame.btnMaxim) then frame.btnMaxim:SetVisible(false) end
	if IsValid(frame.btnMinim) then frame.btnMinim:SetVisible(false) end
	if IsValid(frame.btnClose) then
		frame.btnClose:SetText("")
		frame.btnClose:SetZPos(32767)
		frame.btnClose.DoClick = function() HS2_PlayUISound("click") frame:Close() end
		frame.btnClose.Paint = function(b, w, h) HS2_DrawCloseBtn(b, w, h) end
		frame.btnClose.hs2Old = function(b, w, h)
			local hov = b:IsHovered()
			b.hs2Glow = Lerp(FrameTime() * 12, b.hs2Glow or 0, hov and 1 or 0)
			if b.hs2Glow > 0.02 then
				-- свечение: несколько плоских колец, без градиента-текстуры
				for i = 3, 1, -1 do
					draw.RoundedBox(10, -i * 2 + 2, -i * 2 + 2, w + i * 4 - 4, h + i * 4 - 4, Color(120, 200, 255, 50 * b.hs2Glow))
				end
			end
			HS2_IconPlate(2, 2, w - 4, h - 4, hov, 61) -- полностью непрозрачная
			local sz = math.min(w, h) * 0.46
			HS2_HandCross((w - sz) / 2, (h - sz) / 2, sz, Color(255, 255, 255), 255)
		end
	end

	-- снимаем все чёрные подложки контейнеров (sheet/табы/скроллы),
	-- списки и кнопки остаются тёмными для читабельности
	StripBG(frame)
	frame.hs2NextStrip = 0
	local baseThink = frame.Think
	frame.Think = function(self)
		if baseThink then baseThink(self) end
		if CurTime() >= self.hs2NextStrip then
			self.hs2NextStrip = CurTime() + 0.3
			StripBG(self)
		end
	end

	local sheet = HS2_MenuSheet
	if not IsValid(sheet) then return end

	-- вкладки реально 90x70: DPropertySheet сам пересчитывает высоту полосы табов
	if IsValid(sheet.tabScroller) then sheet.tabScroller:SetTall(CFG.tab.h) end
	local basePL = sheet.PerformLayout
	sheet.PerformLayout = function(self, w, h)
		if basePL then basePL(self, w, h) end
		if IsValid(self.tabScroller) then self.tabScroller:SetTall(CFG.tab.h) end
		local at = self:GetActiveTab()
		if IsValid(at) and IsValid(at:GetPanel()) then
			local pad = self:GetPadding()
			local pnl = at:GetPanel()
			-- контент сразу под рядом вкладок
			pnl:SetPos(pad, CFG.tab.h + 10)
			pnl:SetSize(w - pad * 2, h - CFG.tab.h - 10 - pad)
		end
	end
	sheet:InvalidateLayout(true)

	for i, it in ipairs(sheet:GetItems() or {}) do
		local tab = it.Tab
		if IsValid(tab) then
			-- иконку задаёт cl_init (tab.hs2Icon), по порядку — запасной вариант
			local icon = tab.hs2Icon or TEX.icons[i]
			tab.hs2Hover = false
			tab.OnCursorEntered = function(s) s.hs2Hover = true end
			tab.OnCursorExited = function(s) s.hs2Hover = false end

			-- r16: только PNG-иконка Камня; своя нарисованная поверх/вместо больше не рисуется
			if icon then
				local mDis = TexMat(icon .. "_disable")
				local mEn = TexMat(icon .. "_enable")
				tab:SetText("")
				tab.GetTabHeight = function() return CFG.tab.h end
				tab.ApplySchemeSettings = function(s) s:SetSize(CFG.tab.w, CFG.tab.h) end
				tab.PerformLayout = function(s) s:SetSize(CFG.tab.w, CFG.tab.h) end
				tab:SetSize(CFG.tab.w, CFG.tab.h)
				tab.Paint = function(s, w, h)
					local active = (s.IsActive and s:IsActive()) or false
					local m = (active or s.hs2Hover) and (mEn or mDis) or mDis
					if m then
						TexIcon((active or s.hs2Hover) and (icon .. "_enable") or (icon .. "_disable"), CFG.tab.pad, CFG.tab.pad, w - CFG.tab.pad * 2, h - CFG.tab.pad * 2)
					end
				end
			end
		end
	end
end

--[[ ===== PROFILE CARD: tab_menu 1000x800 -> окно 560x448 (аспект 1.25, без искажения) ===== ]]
local function HS2_MyHUD_RestyleProfile()
	local frame = HS2_ProfileFrame
	if not IsValid(frame) then return end

	frame:SetSize(CFG.profile.w, CFG.profile.h)
	frame:Center()
	frame.Think = function() end

	frame.Paint = function(self, w, h)
		if not Tex(TEX.profile, 0, 0, w, h) then
			draw.RoundedBox(10, 0, 0, w, h, Color(15, 15, 18, 245))
		end
	end
end

-- Обёртку держим по самой функции, а не по флагу «уже обернули»: после сохранения файлов режима
-- (автообновление) cl_init заново объявляет HS2_OpenMenu без обёртки, а флаг оставался true —
-- поэтому нарисованное оформление меню пропадало до перезахода. Проверка дешёвая, хук не снимаем.
local function HS2_MyHUD_IsOurMenuWrapper(fn)
	if not isfunction(fn) then return false end
	if fn == HS2_MyHUD_MenuWrapper then return true end
	local info = debug.getinfo(fn, "S")
	return info ~= nil and isstring(info.short_src) and string.find(info.short_src, "myhud", 1, true) ~= nil
end

hook.Add("Think", "HS2_MyHUD_Wrap", function()
	local cur = HS2_OpenMenu
	if not isfunction(cur) or cur == HS2_MyHUD_MenuWrapper then return end

	if HS2_MyHUD_IsOurMenuWrapper(cur) then
		-- уже стоит обёртка из прошлой версии этого файла: запоминаем её, повторно не оборачиваем
		HS2_MyHUD_MenuWrapper = cur
	else
		local base = cur
		HS2_MyHUD_MenuWrapper = function(...)
			base(...)
			HS2_MyHUD_RestyleMenu()
		end
		HS2_OpenMenu = HS2_MyHUD_MenuWrapper
	end

	HS2_MyHUD_WrappedMenu = true
	-- профиль игрока теперь целиком в новом стиле (cl_init), старый фон tab_menu не применяем
	HS2_MyHUD_WrappedProfile = true
end)

--[[ ===== FPS/PING: слева от плашки денег, ничего не перекрываем ===== ]]
-- общий хук HS2_FpsPing (cl_init) зовёт эту отрисовку вместо своей (раньше хук перевешивался через Think)
function HS2_DrawFpsPing(fps, ping)
	local col = fps >= 50 and HS2_PASTEL.mint or (fps >= 30 and HS2_PASTEL.butter or HS2_PASTEL.pink)
	local fx = ScrW() - CFG.money.right - CFG.money.w - 10 + ANIM.right

	HS2_ArtChip("FPS " .. fps .. "  ·  PING " .. ping, "HS2_ScoreSmall", fx, 22, 2, 23, col, 235)
end
