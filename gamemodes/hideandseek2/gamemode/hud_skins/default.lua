--[[ HS2 DEFAULT HUD SKIN (анимированный, единственный default).
     Раньше жило три копии (этот файл, fallback и SKIN2 в cl_init) — консолидировано сюда.
     Выезд панелей при старте раунда (HS2_UpdateHUDAnim / HS2_HA из cl_init), локализация HS2_TR. ]]

if SERVER then return end

-- HS2_HA и HS2_UpdateHUDAnim — глобальные из cl_init (определяются ниже по файлу,
-- но читаются здесь только в момент отрисовки, когда уже существуют)

local function AC(col, mul)
	return Color(col.r, col.g, col.b, math.Clamp((col.a or 255) * (mul or 1) * (HS2_HA.alpha / 255), 0, 255))
end

local function Text2(str, font, x, y, col, align)
	draw.SimpleTextOutlined(str, font, x, y, AC(col), align or TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 210 * (HS2_HA.alpha / 255)))
end

local function ShadowBox2(x, y, w, h, col, r)
	r = r or 10
	draw.RoundedBox(r, x + 2, y + 3, w, h, Color(0, 0, 0, 120 * (HS2_HA.alpha / 255)))
	draw.RoundedBox(r, x, y, w, h, AC(col))
	draw.RoundedBox(r, x, y, w, 2, Color(255, 255, 255, 26 * (HS2_HA.alpha / 255)))
end

local function StamColor2(f)
	if f > 0.6 then return Color(110, 220, 110) end
	if f > 0.3 then return Color(240, 200, 70) end
	return Color(240, 90, 80)
end

local SKIN2 = {}
SKIN2.name = "Default v2 animated"

local function TimerPanel2(d, cx, y)
	y = y + HS2_HA.top
	local w, h = 240, 54
	local x = cx - w / 2
	local pulse = d.lms and (math.sin(CurTime() * 6) * 0.5 + 0.5) or 0

	ShadowBox2(x, y, w, h, Color(18, 18, 24, 215))
	if d.lms then
		surface.SetDrawColor(255, 60, 60, (60 + pulse * 80) * (HS2_HA.alpha / 255))
		surface.DrawRect(x, y + h - 3, w, 3)
	else
		surface.SetDrawColor(d.teamColor.r, d.teamColor.g, d.teamColor.b, 140 * (HS2_HA.alpha / 255))
		surface.DrawRect(x, y + h - 3, w, 3)
	end

	if d.state == 0 then
		Text2(HS2_TR("ЛОББИ", "LOBBY"), HS2_UI.fontSmall, cx, y + 16, Color(200, 200, 200))
		Text2(HS2_T("hud_players_count", #player.GetAll()), "HS2_ScoreSmall", cx, y + 36, Color(150, 150, 150))
	elseif d.state == 1 then
		Text2(string.FormattedTime(d.timeLeft, "%02i:%02i"), HS2_UI.fontLarge, cx, y + 20, d.lms and Color(255, 120, 120) or Color(255, 255, 255))
		Text2(d.lms and "LMS" or HS2_TR("РАУНД", "ROUND", "RODADA"), "HS2_ScoreSmall", cx, y + 40, d.lms and Color(255, 150, 150) or Color(150, 150, 150))
	else
		Text2(HS2_TR("КОНЕЦ", "END", "FIM"), HS2_UI.fontSmall, cx, y + 27, Color(220, 220, 220))
	end
end

local function RoleChip2(d, cx, y)
	y = y + HS2_HA.top
	local label = d.state == 0 and HS2_TR("ЛОББИ", "LOBBY") or team.GetName(d.team)
	label = HS2_Upper(label or "")
	surface.SetFont("HS2_ScoreSmall")
	local tw = surface.GetTextSize(label)
	local w, h = math.max(150, tw + 36), 24

	ShadowBox2(cx - w / 2, y, w, h, Color(d.teamColor.r, d.teamColor.g, d.teamColor.b, 170), 12)
	Text2(label, "HS2_ScoreSmall", cx, y + h / 2, Color(255, 255, 255, 235))
end

local function MoneyCard2(d, scrW)
	local w, h = 170, 52
	local x = scrW - 14 - w + HS2_HA.right
	local y = 12 + HS2_HA.top

	ShadowBox2(x, y, w, h, Color(18, 18, 24, 215))
	draw.NoTexture()
	surface.SetDrawColor(255, 215, 0, 230 * (HS2_HA.alpha / 255))
	surface.DrawCircle(x + 22, y + 26, 9)
	surface.SetDrawColor(120, 90, 0, 255 * (HS2_HA.alpha / 255))
	surface.DrawCircle(x + 22, y + 26, 4)

	Text2(tostring(d.money), HS2_UI.fontSmall, x + 40, y + 16, HS2_UI.moneyColor, TEXT_ALIGN_LEFT)
	Text2(HS2_TR("В", "S", "S") .. d.levelSurv .. "   " .. HS2_TR("К", "K", "A") .. d.levelKill, "HS2_ScoreSmall", x + 40, y + 36, Color(170, 220, 170), TEXT_ALIGN_LEFT)
end

local function HealthChip2(d)
	local col = d.health > 60 and Color(110, 220, 110) or (d.health > 30 and Color(240, 200, 70) or Color(240, 90, 80))
	ShadowBox2(12, ScrH() - 40 + HS2_HA.bottom, 90, 28, Color(18, 18, 24, 200), 12)
	Text2(HS2_TR("HP ", "HP ", "PV ") .. d.health, "HS2_ScoreSmall", 57, ScrH() - 26 + HS2_HA.bottom, col)
end

local function StaminaBar2(d, cx, scrH)
	local w, h = 340, 24
	local x = cx - w / 2
	local y = scrH - 64 + HS2_HA.bottom
	local col = StamColor2(d.fraction)

	ShadowBox2(x, y, w, h, Color(18, 18, 24, 215), 12)
	draw.RoundedBox(12, x + 3, y + 3, (w - 6) * d.fraction, h - 6, AC(col))
	draw.RoundedBox(12, x + 3, y + 3, (w - 6) * d.fraction, (h - 6) / 2, Color(255, 255, 255, 36 * (HS2_HA.alpha / 255)))
	for i = 1, 9 do
		surface.SetDrawColor(0, 0, 0, 90 * (HS2_HA.alpha / 255))
		surface.DrawRect(x + (w / 10) * i, y + 5, 1, h - 10)
	end
	if d.fraction <= 0.25 then
		local pulse = math.sin(CurTime() * 8) * 0.5 + 0.5
		surface.SetDrawColor(255, 70, 60, (80 + pulse * 120) * (HS2_HA.alpha / 255))
		surface.DrawRect(x, y + h - 2, w, 2)
	end
	Text2(math.floor(d.stamina) .. " / " .. math.floor(d.maxStamina), "HS2_ScoreSmall", cx, y + h / 2, Color(255, 255, 255, 220))
end

local function CrosshairStamina2(d)
	local cx, cy = ScrW() / 2, ScrH() / 2
	local w, h = 64, 6
	local x = cx - w / 2
	local y = cy + 26
	local col = StamColor2(d.fraction)

	draw.RoundedBox(3, x - 1, y - 1, w + 2, h + 2, Color(0, 0, 0, 140 * (HS2_HA.alpha / 255)))
	draw.RoundedBox(3, x, y, w * d.fraction, h, AC(col))
	Text2(tostring(math.floor(d.stamina)), "HS2_ScoreSmall", cx, y + h + 10, col)
end

local function SpeedChip2(d, cx, scrH)
	Text2(d.speed .. HS2_TR(" км/ч", " km/h"), "HS2_ScoreSmall", cx, scrH - 20 + HS2_HA.bottom, Color(200, 200, 200, 200))
end

local function SpecPanel2(d, scrW, scrH)
	if not d.spec then return end
	local w, h = 220, 54
	local x = scrW / 2 - w / 2
	local y = scrH - 120 + HS2_HA.bottom
	local col = StamColor2(d.spec.fraction)

	ShadowBox2(x, y, w, h, Color(18, 18, 24, 200), 10)
	Text2(d.spec.name, "HS2_ScoreSmall", x + w / 2, y + 12, Color(235, 235, 235, 220))
	draw.RoundedBox(6, x + 10, y + 26, w - 20, 8, Color(0, 0, 0, 160 * (HS2_HA.alpha / 255)))
	draw.RoundedBox(6, x + 12, y + 28, (w - 24) * d.spec.fraction, 4, AC(col))
	Text2("HP " .. math.floor(d.spec.health or 0) .. "  |  " .. math.floor(d.spec.stamina or 0) .. "  |  " .. d.spec.speed .. HS2_TR(" км/ч", " km/h"), "HS2_ScoreSmall", x + w / 2, y + 44, col)
end

function SKIN2.Draw(ply, d)
	if HS2_HUDHidden() then return end
	HS2_UpdateHUDAnim()

	local scrW, scrH = ScrW(), ScrH()
	local cx = scrW / 2

	TimerPanel2(d, cx, 12)
	RoleChip2(d, cx, 74)
	MoneyCard2(d, scrW)
	SpeedChip2(d, cx, scrH)

	if d.alive and not (d.team == TEAM_HS_SURVIVOR and HS2_AbilityCardActive and HS2_AbilityCardActive(ply)) then
		HealthChip2(d)
	end

	if d.state == 1 and d.alive and d.team ~= TEAM_HS_WAITING then
		local sa = HS2_StamHUDAlpha and HS2_StamHUDAlpha() or 1
		if sa > 0.01 then
			surface.SetAlphaMultiplier(sa)
			StaminaBar2(d, cx, scrH)
			if GetConVarNumber("hs2_cl_crossstam") == 1 then
				CrosshairStamina2(d)
			end
			surface.SetAlphaMultiplier(1)
		end
	end
end

function SKIN2.DrawSurvivor(ply, d)
	SKIN2.Draw(ply, d)
end

function SKIN2.DrawKiller(ply, d)
	SKIN2.Draw(ply, d)
	if HS2_HUDHidden() then return end
	-- ПНВ: правый нижний угол (раньше y=200 справа — там его перекрывали чипы наград)
	if d.nvOn then
		Text2(HS2_T("nv_active"), "HS2_ScoreSmall", ScrW() - 20, ScrH() - 30, Color(120, 255, 120, 200), TEXT_ALIGN_RIGHT)
	else
		Text2(HS2_T("nv_hint"), "HS2_ScoreSmall", ScrW() - 20, ScrH() - 30, Color(160, 160, 160, 170), TEXT_ALIGN_RIGHT)
	end
end

function SKIN2.DrawSpectator(ply, d)
	if HS2_HUDHidden() then return end
	HS2_UpdateHUDAnim()

	local scrW, scrH = ScrW(), ScrH()
	TimerPanel2(d, scrW / 2, 12)
	ShadowBox2(scrW / 2 - 90, 74 + HS2_HA.top, 180, 26, Color(60, 60, 70, 200), 13)
	Text2(HS2_TR("НАБЛЮДАТЕЛЬ", "SPECTATOR", "ESPECTADOR"), "HS2_ScoreSmall", scrW / 2, 87 + HS2_HA.top, Color(220, 220, 220))
	SpecPanel2(d, scrW, scrH)
	Text2(HS2_T("spec_hint"), "HS2_ScoreSmall", scrW / 2, scrH - 40 + HS2_HA.bottom, Color(180, 180, 180, 200))
end

function SKIN2.DrawLobby(ply, d)
	SKIN2.Draw(ply, d)
end

HS2_RegisterHUDSkin("default", SKIN2)