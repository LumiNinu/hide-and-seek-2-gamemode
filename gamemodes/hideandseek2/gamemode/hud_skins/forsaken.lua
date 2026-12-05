--[[ HS2 HUD skin "Forsaken" v2 — нарисованный худ художника + скетч-элементы.

     ВАЖНО про арты: панели берутся из content/materials/hs2/hud (это та самая графика,
     которую рисовал автор режима и которая раньше жила в myhud.lua):
       timer            411x205  — верхний таймер раунда
       money_right_up   196x77   — плашка денег/конфет справа сверху
       stamina_bar      400x100  — полоса стамины снизу по центру
     Если материала нет (не смонтировался контент) — рисуется прежний скетч-бокс,
     поэтому худ не ломается никогда.

     Остальное: ростер как в Forsaken (круглые аватары, HP/DEAD), кольца способностей
     справа снизу (клавиша сверху, название снизу, кд из набора), задания, скорость,
     стан, стамина на прицеле. ]]
local SKIN = {}
SKIN.name = "Forsaken"

local WHITE = Color(240, 240, 240, 255)
local DIM = Color(200, 200, 200, 160)
local RED = Color(230, 60, 60, 255)
local PINK = Color(240, 120, 130, 255)
local GOLD = Color(240, 200, 90, 255)
local ACTIVE_SURVIVOR = Color(132, 220, 173)

surface.CreateFont("HS2_KHud_Key", { font = "Russo One", size = 18, weight = 800, extended = true, antialias = true })
surface.CreateFont("HS2_KHud_Small", { font = "Russo One", size = 15, weight = 700, extended = true, antialias = true })
surface.CreateFont("HS2_KHud_Big", { font = "Russo One", size = 44, weight = 800, extended = true, antialias = true })

hook.Add("HS2_ClientCharacterFXReset", "HS2_ForsakenAbilityCue", function(ply)
	ply.HS2_HudCool, ply.HS2_HudReadyAt = nil, nil
end)

local function jitter(seed, i) return math.sin(seed * 12.9898 + i * 78.233) * 0.06 end

local function label(txt, font, x, y, col, align)
	draw.SimpleTextOutlined(txt, font, x, y, col, align or TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))
end

-- рисованный арт из materials/hs2/hud (nil, если файла нет)
local function Art(name)
	return HS2_ArtMat and HS2_ArtMat(name) or nil
end
local function ArtTex(m, x, y, w, h, a)
	surface.SetMaterial(m)
	surface.SetDrawColor(255, 255, 255, a or 255)
	surface.DrawTexturedRect(x, y, w, h)
end

-- процедурное скетч-кольцо (без текстуры): портрет, ростер, способности
local function ringProc(cx, cy, r, seed, col, thick, alpha)
	thick = thick or 3
	local n = 30
	draw.NoTexture()
	for pass = 0, 2 do
		local a = (alpha or 255) * (pass == 0 and 1 or 0.45)
		surface.SetDrawColor(col.r, col.g, col.b, a)
		local rr = r - pass * (thick * 0.5)
		for i = 0, n - 1 do
			local a0 = i / n * math.pi * 2
			local a1 = (i + 1.15) / n * math.pi * 2
			local w0 = rr * (1 + jitter(seed + pass * 31, i) * 1.6)
			local w1 = rr * (1 + jitter(seed + pass * 31, i + 1) * 1.6)
			local t0 = (rr - thick) * (1 + jitter(seed + pass * 31, i))
			local t1 = (rr - thick) * (1 + jitter(seed + pass * 31, i + 1))
			surface.DrawPoly({
				{ x = cx + math.cos(a0) * w0, y = cy + math.sin(a0) * w0 },
				{ x = cx + math.cos(a1) * w1, y = cy + math.sin(a1) * w1 },
				{ x = cx + math.cos(a1) * t1, y = cy + math.sin(a1) * t1 },
				{ x = cx + math.cos(a0) * t0, y = cy + math.sin(a0) * t0 },
			})
		end
	end
end

local ringGeomCache = {}
local function ringProcCached(cx, cy, r, seed, col, thick, alpha)
	thick = thick or 3
	local key = string.format("%.2f:%.2f:%.2f:%.2f:%d", cx, cy, r, thick, seed)
	local passes = ringGeomCache[key]
	if not passes then
		passes = {}
		for pass = 0, 2 do
			local polys = {}
			local rr = r - pass * (thick * 0.5)
			for i = 0, 29 do
				local a0 = i / 30 * math.pi * 2
				local a1 = (i + 1.15) / 30 * math.pi * 2
				local w0 = rr * (1 + jitter(seed + pass * 31, i) * 1.6)
				local w1 = rr * (1 + jitter(seed + pass * 31, i + 1) * 1.6)
				local t0 = (rr - thick) * (1 + jitter(seed + pass * 31, i))
				local t1 = (rr - thick) * (1 + jitter(seed + pass * 31, i + 1))
				polys[#polys + 1] = {
					{ x = cx + math.cos(a0) * w0, y = cy + math.sin(a0) * w0 },
					{ x = cx + math.cos(a1) * w1, y = cy + math.sin(a1) * w1 },
					{ x = cx + math.cos(a1) * t1, y = cy + math.sin(a1) * t1 },
					{ x = cx + math.cos(a0) * t0, y = cy + math.sin(a0) * t0 },
				}
			end
			passes[#passes + 1] = polys
		end
		ringGeomCache[key] = passes
	end
	draw.NoTexture()
	for pass = 1, 3 do
		surface.SetDrawColor(col.r, col.g, col.b, (alpha or 255) * (pass == 1 and 1 or 0.45))
		for _, poly in ipairs(passes[pass]) do surface.DrawPoly(poly) end
	end
end

-- цельное сердце: параметрическая кривая, а не два круга с треугольником
local function heart(cx, cy, s, col)
	local pts = {}
	local n = 26
	for i = 0, n do
		local t = (i / n) * math.pi * 2
		local x = 16 * math.pow(math.sin(t), 3)
		local y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
		pts[#pts + 1] = { x = cx + x * s * 0.032, y = cy - y * s * 0.032 }
	end
	draw.NoTexture()
	surface.SetDrawColor(col.r, col.g, col.b, 255)
	surface.DrawPoly(pts)
end

HS2_HudAvatars = HS2_HudAvatars or setmetatable({}, { __mode = "k" })
local function avatar(ply, x, y, s)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	local av = HS2_HudAvatars[ply]
	if not IsValid(av) then
		av = vgui.Create("AvatarImage")
		av:SetPaintedManually(true)
		av:SetPlayer(ply, 64)
		HS2_HudAvatars[ply] = av
	end
	av:SetPos(x, y) av:SetSize(s, s) av:SetAlpha(255)
	av:PaintManual()
end

local function abilitiesOf(ply)
	local id = ply:GetNWString("HS2_CharID", "")
	local char = HS2_CHARACTERS and HS2_CHARACTERS[id]
	if not char and HS2_CHARACTERS then
		-- HS2_CharID хранит char.id, а не ключ таблицы (у Майерса они разные)
		for _, c in pairs(HS2_CHARACTERS) do
			if c.id == id then char = c break end
		end
	end
	if not char or not istable(char.abilities) then return {} end
	return char.abilities
end

local function keyLabel(ply, a)
	if a.passive then return "" end
	local bind = a.bind
	if bind and HS2_KeyFor then
		local k = HS2_KeyFor(ply, bind)
		if k and k > 0 then return string.upper(input.GetKeyName(k) or "") end
	end
	return a.key or ""
end

-- слот способности: из bind (hs2_key_pill_N), иначе порядковый номер
local function slotOf(a, i)
	if a.passive then return nil end
	local n = a.slot
	if not n and a.bind then n = tonumber(string.match(a.bind, "(%d)$")) end
	return tonumber(n) or i
end

-- кольца способностей справа снизу + клавиша сверху, название снизу, кд из набора
local function drawAbilities(ply)
	-- вне активного раунда способности не нужны: иначе кольца висят в лобби и после раунда
	if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply) then return end
	local ab = abilitiesOf(ply)
	local cid = ply:GetNWString("HS2_CharID", "")
	local isKiller = ply:Team() == TEAM_HS_KILLER
	-- Майерс — SWEP-киллер со своим HUD пака; у Bendy и Herobrine тоже родные кольца.
	-- Наши кольца им не рисуем, но плашку удара M1 показываем всем киллерам.
	local noRings = cid == "Michael_Myers" or cid == "killer_michael_myers"
		or cid == "Bendy_RedRawn" or cid == "Herobrine"
	local S = math.Clamp(math.floor(ScrH() * 0.075), 56, 96)
	local gap = math.floor(S * 0.35)
	local n = (noRings or #ab == 0) and 0 or #ab
	local total = n > 0 and (n * S + (n - 1) * gap) or 0
	local x = ScrW() - total - 24
	local y = ScrH() - S - 44

	if n == 0 then return end
	local kit = HS2_KitOf and HS2_KitOf(ply)
	local pill = isKiller and HS2.GetPillEnt(ply)
	local now = CurTime()
	local pipRows = {}
	if kit and kit.HudPips then
		local a, b, c = kit.HudPips(ply)
		if istable(a) then pipRows = a elseif a then pipRows = { { a, b, c } } end
	end
	for j, p in ipairs(pipRows) do
		local pm = math.max(0, tonumber(p[2]) or 0)
		local pc = math.Clamp(tonumber(p[1]) or 0, 0, pm)
		local text = (p[3] or "") .. " " .. pc .. "/" .. pm
		surface.SetFont("HS2_KHud_Small")
		local rowW = surface.GetTextSize(text) + 18
		local rx, ry = x + (total - rowW) * 0.5, y - 30 - (j - 1) * 13
		draw.RoundedBox(3, rx, ry - 7, rowW, 14, Color(18, 22, 30, 190))
		label(text, "HS2_KHud_Small", rx + rowW * 0.5, ry, WHITE)
	end
	for i, a in ipairs(ab) do
		local cx, cy = x + S / 2, y + S / 2
		local slot = slotOf(a, i)
		local trackKey = slot or ("passive" .. i)
		local state
		if slot and kit and HS2_KitState then state = select(1, HS2_KitState(ply, slot)) end
		local cdLeft = 0
		if slot and kit and HS2_KitCDLeft then
			cdLeft = HS2_KitCDLeft(ply, slot) or 0
		elseif slot and HS2_KillerCdLeft then
			-- у киллеров: сначала реальные данные пака, иначе отсчёт от нажатия
			cdLeft = select(1, HS2_KillerCdLeft(ply, slot)) or 0
		end
		local active, activeLeft, activeTint
		if slot then
			if isKiller then
				active, activeLeft, activeTint = HS2_KillerActiveState(ply, pill, slot, now)
			elseif kit then
				activeLeft = ply:GetNWFloat("HS2_KitAct" .. slot, 0) - now
				active, activeTint = activeLeft > 0, ACTIVE_SURVIVOR
			end
		end
		local cooling = cdLeft > 0 and not active

		-- след состояния: как только кд кончился — короткая вспышка «готово»
		ply.HS2_HudCool = ply.HS2_HudCool or {}
		ply.HS2_HudReadyAt = ply.HS2_HudReadyAt or {}
		if cdLeft > 0 then
			ply.HS2_HudCool[trackKey] = true
		elseif ply.HS2_HudCool[trackKey] then
			ply.HS2_HudCool[trackKey] = nil
			ply.HS2_HudReadyAt[trackKey] = CurTime()
		end
		local pulse = 0
		if ply.HS2_HudReadyAt[trackKey] then
			pulse = math.Clamp(1 - (CurTime() - (ply.HS2_HudReadyAt[trackKey] or 0)) / 0.7, 0, 1)
			if pulse <= 0 then ply.HS2_HudReadyAt[trackKey] = nil end
		end

		-- r42: нарисованные бейджи убраны по просьбе — снова свои кольца,
		-- и секунды кд вернулись в центр: без них не видно, когда способность готова
		local ringCol = active and activeTint or (cooling and DIM or WHITE)
		ringProc(cx, cy, S / 2, 100 + i * 13, ringCol, 3 + pulse * 3, math.min(255, (cooling and 170 or 235) + pulse * 20))

		local icon = HS2_AbilIconKey and HS2_AbilIconKey(a) or nil
		if HS2_AbilIcon and icon then
			if cooling then surface.SetAlphaMultiplier(0.2) end
			HS2_AbilIcon(icon, cx - S * 0.3, cy - S * 0.3, S * 0.6, i * 7, false)
			if cooling then surface.SetAlphaMultiplier(1) end
		end

		local usesMax = slot and HS2_KitUsesMax and HS2_KitUsesMax(ply, slot)
		if usesMax then
			local usesLeft = HS2_KitUsesLeft(ply, slot)
			local bx, by = cx + S * 0.27, cy - S * 0.27
			draw.RoundedBox(3, bx - 11, by - 7, 22, 14, Color(18, 22, 30, 220))
			label(usesLeft .. "/" .. usesMax, "HS2_KHud_Small", bx, by, WHITE)
		end

		local healActive, healed, maxHeal, healResult = false, 0, 45, false
		if cid == "survivor_default" and slot == 2 and HS2_RunnerHealInfo then
			healActive, healed, maxHeal, healResult = HS2_RunnerHealInfo(ply)
		end
		if healActive or healResult then
			label("+" .. healed, "HS2_KHud_Key", cx, cy, WHITE)
			if healActive then
				local bw = S * 0.6 * math.Clamp(healed / maxHeal, 0, 1)
				surface.SetDrawColor(112, 174, 143, 255)
				surface.DrawRect(cx - S * 0.3, cy + S * 0.27, bw, 3)
			end
		elseif active and activeLeft then
			label(string.format("%.1f", activeLeft), "HS2_KHud_Key", cx, cy, WHITE)
		elseif cooling then
			local txt = cdLeft >= 10 and tostring(math.ceil(cdLeft)) or string.format("%.1f", cdLeft)
			-- r50: два вида отката подписаны по-разному: «с раунда» и «после использования»
			local kind = HS2_KitCDKind and HS2_KitCDKind(ply, slot) or 0
			if kind == 1 then
				label(txt, "HS2_KHud_Key", cx, cy - 6, WHITE)
				label(HS2_TR("с раунда", "round"), "HS2_KHud_Small", cx, cy + 12, DIM)
			else
				label(txt, "HS2_KHud_Key", cx, cy, WHITE)
			end
		end

		local kl = keyLabel(ply, a)
		if kl ~= "" then label(kl, "HS2_KHud_Key", cx, y - 12, cooling and DIM or WHITE) end

		-- подпись: во время кд — имя (тускло); вместо готово/ready — имя; иначе состояние (использовано/активно/условие)
		local readyTxt = HS2_TR("готово", "ready")
		local abilityName = HS2_AbilityText and HS2_AbilityText(a, ply) or (a.name or "")
		local sub = HS2_FitText and HS2_FitText(abilityName, "HS2_KHud_Small", S * 0.95, "…") or HS2_UTF8Truncate(abilityName, 18, "…")
		if active then
			sub = HS2_TR("Действует", "Active")
		elseif not cooling and state and state ~= readyTxt then
			sub = HS2_FitText and HS2_FitText(state, "HS2_KHud_Small", S * 0.95, "…") or state
		end
		label(sub, "HS2_KHud_Small", cx, y + S + 14, ringCol)
		x = x + S + gap
	end
end

-- рваный скетч-бокс — запасной вариант, если арт не смонтирован
local function sketchRect(x, y, w, h, seed, col, alpha)
	draw.NoTexture()
	surface.SetDrawColor(8, 8, 12, 200)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(col.r, col.g, col.b, alpha or 140)
	local t = 2
	local n = 8
	for e = 0, 3 do
		for i = 0, n - 1 do
			local f0, f1 = i / n, (i + 1.1) / n
			local j0, j1 = jitter(seed + e * 17, i) * 2, jitter(seed + e * 17, i + 1) * 2
			local ax, ay, bx, by
			if e == 0 then ax, ay, bx, by = x + f0 * w, y + j0, x + f1 * w, y + j1
			elseif e == 1 then ax, ay, bx, by = x + f0 * w, y + h + j0, x + f1 * w, y + h + j1
			elseif e == 2 then ax, ay, bx, by = x + j0, y + f0 * h, x + j1, y + f1 * h
			else ax, ay, bx, by = x + w + j0, y + f0 * h, x + w + j1, y + f1 * h end
			surface.DrawPoly({ { x = ax, y = ay }, { x = bx, y = by }, { x = bx, y = by + t }, { x = ax, y = ay + t } })
		end
	end
end

local function fmtTime(t)
	return string.format("%d:%02d", math.floor(t / 60), math.floor(t % 60))
end

-- масштаб артов: считаем от 1080p, чтобы на других разрешениях не «уезжало»
local function artScale() return math.Clamp(ScrH() / 1080, 0.85, 1.35) end

--[[ ВЕРХ: таймер-арт 411x205 по центру, плашка денег 196x77 справа ]]
local function drawTimer(d)
	local k = artScale()
	local w, h = 411 * k, 205 * k
	local x, y = ScrW() / 2 - w / 2, -6 * k
	local m = Art("timer")
	if m then
		ArtTex(m, x, y, w, h)
	else
		sketchRect(ScrW() / 2 - 90 * k, 10, 180 * k, 64 * k, 900, WHITE, 120)
	end

	local cx = ScrW() / 2
	local ty = y + h * (m and 0.235 or 0.45)
	if d.state == 0 then
		label(HS2_T("hud_players_count", #player.GetAll()), "HS2_KHud_Key", cx, ty, WHITE)
	elseif d.state == 1 then
		label(fmtTime(d.timeLeft or 0), "HS2_KHud_Big", cx, ty, d.lms and PINK or WHITE)
		label(d.lms and "LAST MAN STANDING" or HS2_TR("РАУНД", "ROUND", "RODADA", "RONDA"), "HS2_KHud_Small", cx, y + h * (m and 0.46 or 0.72), d.lms and PINK or DIM)
	else
		label(HS2_TR("КОНЕЦ", "END"), "HS2_KHud_Key", cx, ty, WHITE)
	end

	-- погоня обозначается только звуком и реакцией персонажей; отдельная иконка не нужна.
end

local function drawMoney(ply, d)
	local k = artScale()
	local w, h = 196 * k, 77 * k
	local x, y = ScrW() - w - 6 * k, -4 * k
	local m = Art("money_right_up")
	if m then
		ArtTex(m, x, y, w, h)
	else
		sketchRect(x, y + 6, w, h - 10, 930, WHITE, 110)
	end
	local rx = x + w - 20 * k
	label(tostring(d.money or 0), "HS2_KHud_Key", rx, y + h * 0.38, GOLD, TEXT_ALIGN_RIGHT)
	label("S " .. (d.levelSurv or 0) .. "   K " .. (d.levelKill or 0), "HS2_KHud_Small", rx, y + h * 0.66, Color(180, 220, 180), TEXT_ALIGN_RIGHT)
end

-- задания справа под деньгами (только в раунде: в лобби и на конце раунда счётчик не нужен)
local function drawTasks(d)
	if d.state ~= 1 or HS2_ScoreOpen then return end
	if (d.tasksTotal or 0) <= 0 then return end
	local ts = HS2_T and HS2_T("hud_tasks", d.tasksDone or 0, d.tasksTotal) or ("Tasks: " .. (d.tasksDone or 0) .. " / " .. d.tasksTotal)
	surface.SetFont("HS2_KHud_Small")
	local tw = surface.GetTextSize(ts)
	local w = tw + 24
	local x, y = ScrW() - w - 16, 78 * artScale()
	sketchRect(x, y, w, 28, 960, WHITE, 110)
	label(ts, "HS2_KHud_Small", x + w / 2, y + 14, WHITE)
end

local function boltPoints(x, y, w, h)
	return {
		{ x = x, y = y + h * 0.42 },
		{ x = x + w * 0.10, y = y },
		{ x = x + w * 0.22, y = y + h * 0.42 },
		{ x = x + w * 0.38, y = y },
		{ x = x + w * 0.50, y = y + h * 0.42 },
		{ x = x + w * 0.68, y = y },
		{ x = x + w * 0.80, y = y + h * 0.42 },
		{ x = x + w, y = y },
		{ x = x + w * 0.94, y = y + h },
		{ x = x + w * 0.76, y = y + h },
		{ x = x + w * 0.62, y = y + h * 0.58 },
		{ x = x + w * 0.44, y = y + h },
		{ x = x + w * 0.26, y = y + h },
		{ x = x + w * 0.12, y = y + h * 0.58 },
	}
end

local function drawStaminaBolt(x, y, w, h, fraction)
	draw.NoTexture()
	surface.SetDrawColor(12, 12, 16, 245)
	surface.DrawPoly(boltPoints(x, y, w, h))
	surface.SetDrawColor(38, 38, 44, 220)
	surface.DrawPoly(boltPoints(x + 1, y + 1, w - 2, h - 2))
	fraction = math.Clamp(fraction or 0, 0, 1)
	if fraction > 0 then
		local fillW = math.max(1, (w - 2) * fraction)
		local fillH = math.max(2, (h - 2) * (0.3 + 0.7 * fraction))
		local fillY = y + (h - fillH) * 0.5
		surface.SetDrawColor(240, 240, 240, 255)
		surface.DrawPoly(boltPoints(x + 1, fillY, fillW, fillH))
	end
end

--[[ НИЗ СЛЕВА: портрет в кольце + сердце HP + стамина + скорость + стан ]]
local function drawVitals(ply, d)
	local S = math.Clamp(math.floor(ScrH() * 0.11), 80, 130)
	local cx, cy = 24 + S / 2, ScrH() - 24 - S / 2
	ringProcCached(cx, cy, S / 2, 501, WHITE, 4, 240)
	avatar(ply, cx - S * 0.36, cy - S * 0.36, S * 0.72)

	local bx = cx + S / 2 + 18
	local bw = math.Clamp(ScrW() * 0.22, 200, 340)
	local by = cy - 16

	heart(bx + 8, by, 16, PINK)
	local hx = bx + 26
	surface.SetDrawColor(40, 20, 24, 220) surface.DrawRect(hx, by - 5, bw, 10)
	surface.SetDrawColor(PINK.r, PINK.g, PINK.b, 255)
	surface.DrawRect(hx, by - 5, bw * math.Clamp(ply:Health() / math.max(1, ply:GetMaxHealth()), 0, 1), 10)
	label(ply:Health() .. "/" .. ply:GetMaxHealth(), "HS2_KHud_Small", hx + bw + 10, by, PINK, TEXT_ALIGN_LEFT)

	-- стамина (молния)
	local sy = by + 27
	local stamAlpha = HS2_StamHUDAlpha and HS2_StamHUDAlpha() or 1
	surface.SetAlphaMultiplier(stamAlpha)
	drawStaminaBolt(hx, sy - 9, bw, 18, d.fraction or 0)
	label(math.Round(d.stamina or 0) .. "/" .. math.Round(d.maxStamina or 0), "HS2_KHud_Small", hx + bw + 10, sy, WHITE, TEXT_ALIGN_LEFT)
	surface.SetAlphaMultiplier(1)

	label((d.speed or 0) .. HS2_TR(" км/ч", " km/h"), "HS2_KHud_Small", bx + 8, sy + 22, DIM, TEXT_ALIGN_LEFT)
end

local function wallhackState(ply, now)
	local active, left = false, 0
	if HS2_WH and (HS2_WH.endTime or 0) > now then active, left = true, HS2_WH.endTime - now end
	local cid = ply:GetNWString("HS2_CharID", "")
	if cid == "Michael_Myers" or cid == "killer_michael_myers" then
		if ply:GetNW2Bool("HK.Sense", false) or ply:GetNW2Float("HK.PulseUntil", 0) > now then
			active = true
			left = math.max(left, ply:GetNW2Float("HK.PulseUntil", 0) - now)
		end
		return active, left
	end
	if ply:GetNWBool("AkaManto_SilentMode", false) then return true, 0 end
	local pill = HS2.GetPillEnt and HS2.GetPillEnt(ply) or nil
	if not IsValid(pill) then return active, left end
	local form = pill:GetPillForm()
	local function scan(nw, integer)
		for _, v in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
			local endTime = integer and v:GetNWInt(nw, 0) or v:GetNWFloat(nw, 0)
			if endTime > now then active, left = true, math.max(left, endTime - now) end
		end
	end
	if form == "pill_exemod" then
		scan("HS2_WH_EXE") scan("EXETrap")
	elseif form == "pill_onimod" then
		scan("HS2_WH_ONI")
	elseif form == "pill_bonmod" then
		scan("HS2_WH_BON")
	elseif form == "pill_pumpkinrabbitmod" then
		for _, v in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
			if v:GetNWBool("PRwallhaksmod", false) or v:GetNWBool("PRwallhaks", false) then active = true end
		end
	elseif form == "PIll_rachel_ah" then
		local endTime = pill:GetNWInt("Rwallhaks", 0)
		if endTime > now then active, left = true, endTime - now end
	elseif form == "pill_gentoi_nosey" then
		local endTime = pill:GetNWFloat("HS2_NoseyWHUntil", 0)
		if endTime > now then active, left = true, endTime - now end
	elseif form == "rpp_herobrine" then
		local endTime = pill:GetNWFloat("_rpp_SpectralSightcd", 0)
		if endTime > now then active, left = true, endTime - now end
	elseif form == "pill_indo" then
		if pill:GetNWBool("INDORAPTOR_TV_ON", false) then active = true end
		local endTime = pill:GetNWFloat("HS2_IndoRoarWHUntil", 0)
		if endTime > now then active, left = true, math.max(left, endTime - now) end
	elseif form == "PIll_locust_ah" then
		scan("OutlineEntity_locust_gen", true)
	elseif form == "PIll_bon_ds_withered" then
		scan("outline_witheredbon_gentoi_distance")
	end
	return active, left
end

local function drawEffects(ply)
	local now = CurTime()
	local list = {}
	local function add(nw, text, col)
		local left = ply:GetNWFloat(nw, 0) - now
		if left > 0 then list[#list + 1] = { text = text, col = col, left = left } end
	end

	add("HS2_StunUntil", HS2_TR("Оглушение", "Stunned"), RED)
	add("HS2_RootUntil", HS2_TR("Обездвижен", "Rooted"), RED)
	add("HS2_ExhUntil", HS2_TR("Истощение", "Exhausted"), GOLD)
	add("HS2_BlindUntil", HS2_TR("Ослепление", "Blinded"), HS2_PASTEL.lilac)
	add("HS2_InvertUntil", HS2_TR("Инверсия", "Inverted"), HS2_PASTEL.lilac)
	add("HS2_BlurUntil", HS2_TR("Помехи", "Blurred"), HS2_PASTEL.sky)
	add("HS2_SpinUntil", HS2_TR("Головокружение", "Dizzy"), HS2_PASTEL.sky)
	add("HS2_NGExposedUntil", HS2_TR("Замечен охранником", "Exposed"), RED)
	add("HS2_NGTetherUntil", HS2_TR("На проводе", "Tethered"), RED)
	add("HS2_MarkUntil", HS2_TR("Метка Бенди", "Bendy mark"), HS2_PASTEL.pink)
	add("HS2_NoRunUntil", HS2_TR("Не может бежать", "Cannot sprint"), GOLD)
	add("HS2_BonShieldUntil", HS2_TR("Щит из трупа", "Body shield"), HS2_PASTEL.mint)
	add("HS2_FxSetUntil", HS2_TR("Ускорение", "Speed boost"), HS2_PASTEL.mint)
	add("HS2_FxMulUntil", HS2_TR("Изменение скорости", "Speed modifier"), HS2_PASTEL.mint)
	add("HS2_FxCapUntil", HS2_TR("Ограничение скорости", "Speed cap"), GOLD)
	add("HS2_NGWatchUntil", HS2_TR("Ночное видение", "Night watch"), HS2_PASTEL.sky)
	add("HS2_TrapAuraUntil", HS2_TR("Аура ловушек", "Trap aura"), HS2_PASTEL.mint)
	add("HS2_TrapRevealUntil", HS2_TR("Мина! Тебя видят все", "Mine! Everyone can see you"), GOLD)
	add("HS2_TaskChannelUntil", HS2_TR("Связь с терминалом", "Terminal link"), HS2_PASTEL.sky)
	local whActive, whLeft = wallhackState(ply, now)
	local doubleTrouble = GetGlobalBool("HS2_LMS", false) and #team.GetPlayers(TEAM_HS_KILLER) > 1
	if not doubleTrouble then
		if whActive then
			list[#list + 1] = { text = HS2_TR("ВХ", "WH"), col = HS2_PASTEL.pink, left = whLeft }
		else
			local whReady = GetGlobalBool("HS2_LMS", false) and ((HS2_LMS_WHReadyAt or 0) - now) or 0
			if whReady > 0 then
				list[#list + 1] = { text = HS2_TR("ВХ через ", "WH in ") .. math.ceil(whReady) .. HS2_TR("с", "s"), col = HS2_PASTEL.pink, left = whReady }
			end
		end
	end
	if HS2_FXRows then
		for _, fx in ipairs(HS2_FXRows(RealTime())) do
			local col = fx.kind == "trick" and HS2_PASTEL.lilac or (fx.kind == "rare" and HS2_PASTEL.pink or HS2_PASTEL.mint)
			list[#list + 1] = { text = fx.name, col = col, left = fx.left }
		end
	end
	local pill = HS2.GetPillEnt and HS2.GetPillEnt(ply)
	local cloaked = IsValid(pill) and (pill:GetNWBool("HerobrineCloaked", false) or pill.iscloaked == true)
	if cloaked and pill.formTable and pill.formTable.cloak and pill.formTable.cloak.max ~= -1 and isfunction(pill.GetCloakLeft) then
		local left = tonumber(pill:GetCloakLeft()) or 0
		if left > 0 then list[#list + 1] = { text = HS2_TR("Невидимость", "Cloak"), col = HS2_PASTEL.sky, left = left } end
	end
	if #list == 0 then return end

	local rowH = 27
	local w = 238
	local h = #list * rowH + 10
	local x = 20
	local y = math.Clamp(ScrH() * 0.5 - h * 0.5, 70, math.max(70, ScrH() - h - 70))
	for i, fx in ipairs(list) do
		local fy = y + (i - 1) * rowH
		HS2_PastelPlate(x, fy, w, rowH - 3, i % 2 == 0 and HS2_PASTEL.paper or HS2_PASTEL.butter, 232, 310 + i)
		surface.SetDrawColor(fx.col.r, fx.col.g, fx.col.b, 245)
		surface.DrawRect(x, fy, 4, rowH - 3)
		draw.SimpleText(fx.text, "HS2_KHud_Small", x + 12, fy + (rowH - 3) * 0.5, HS2_PASTEL.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if fx.left > 0 then
			draw.SimpleText(math.ceil(fx.left) .. HS2_TR("с", "s"), "HS2_KHud_Small", x + w - 10, fy + (rowH - 3) * 0.5, HS2_PASTEL.ink, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end
end

-- ростер: только выжившие (киллера в списке быть не должно), без «?» вместо аватара
local function rosterFace(ply, x, y, s)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	local bot = ply:IsBot() or ply:SteamID64() == "0"
	if bot then
		-- у ботов нет аватара: рисуем инициал на тёмной плашке, а не пустой чёрный квадрат
		draw.NoTexture()
		surface.DrawCircle(x + s / 2, y + s / 2, s / 2, 24, 22, 32, 235)
		local nick = ply:Nick() or "?"
		label(string.upper(string.sub(nick, 1, 1)), "HS2_KHud_Key", x + s / 2, y + s / 2 - 1, WHITE)
	else
		avatar(ply, x, y, s)
	end
end

local rosterCache, rosterCacheAt = {}, 0
local function drawRoster(ply)
	local now = RealTime()
	if now >= rosterCacheAt then
		rosterCache = {}
		for _, p in ipairs(player.GetAll()) do
			if IsValid(p) and p ~= ply and p:Team() == TEAM_HS_SURVIVOR then rosterCache[#rosterCache + 1] = p end
		end
		rosterCacheAt = now + 0.2
	end
	-- Remove disconnected players and stale teams before sizing and painting.
	for i = #rosterCache, 1, -1 do
		local p = rosterCache[i]
		if not IsValid(p) or p:Team() ~= TEAM_HS_SURVIVOR then
			local av = HS2_HudAvatars[p]
			if not IsValid(p) and IsValid(av) then av:Remove() HS2_HudAvatars[p] = nil end
			table.remove(rosterCache, i)
		end
	end
	local list = rosterCache
	if #list == 0 then return end

	local S = math.Clamp(math.floor(ScrH() * 0.075), 56, 84)
	local bottom = ScrH() - 48 - S - 24
	local available = math.max(100, bottom - 60)
	local maxRows = math.max(2, math.floor(available / 16))
	local total = #list
	local shown = math.min(total, maxRows * 2)
	local overflow = total - shown
	local rows = math.ceil(shown / 2)
	local step = math.min(30, math.max(16, math.floor(available / rows)))
	local s = math.min(24, step - 4)
	local top = bottom - rows * step
	local colGap = 10
	local colWidth = 210

	draw.NoTexture()
	surface.SetDrawColor(10, 10, 14, 175)
	surface.DrawRect(8, top - 8, colWidth * 2 + colGap + 8, rows * step + 12)
	surface.SetDrawColor(120, 110, 90, 70)
	surface.DrawRect(12 + colWidth + colGap * 0.5, top - 4, 1, rows * step + 4)

	for i = 1, shown do
		local p = list[i]
		local row = math.floor((i - 1) / 2)
		local col = (i - 1) % 2
		local alive = p:Alive() and p:GetObserverMode() == OBS_MODE_NONE
		local x = 16 + col * (colWidth + colGap)
		local y = top + row * step
		local ringCol = alive and WHITE or RED
		ringProcCached(x + s / 2, y + s / 2, s / 2 + 3, 700 + p:EntIndex(), ringCol, 2, 220)
		rosterFace(p, x + 2, y + 2, s - 4)

		local nick = HS2_UTF8Truncate and HS2_UTF8Truncate(p:Nick(), 12, "…") or p:Nick()
		local nx = x + s + 12
		label(nick, "HS2_KHud_Small", nx, y + step * 0.2, alive and WHITE or DIM, TEXT_ALIGN_LEFT)
		if alive then
			local hp = math.max(0, p:Health())
			local hc = hp > 60 and Color(140, 220, 140) or (hp > 30 and Color(240, 200, 90) or RED)
			label(hp .. "HP", "HS2_KHud_Small", nx, y + step * 0.55, hc, TEXT_ALIGN_LEFT)
		else
			label("DEAD", "HS2_KHud_Small", nx, y + step * 0.55, RED, TEXT_ALIGN_LEFT)
		end
	end
	if overflow > 0 then
		label("+" .. overflow .. " " .. HS2_TR("ещё", "more"), "HS2_KHud_Small", 20, bottom + 2, DIM, TEXT_ALIGN_LEFT)
	end
end


-- r40: по просьбе — кольцо у прицела вернули, полосу художника убрали.
local function drawStaminaRing(d)
	if d.state ~= 1 or not d.alive then return end
	if GetConVarNumber("hs2_cl_crossstam", 1) ~= 1 then return end
	local f = math.Clamp(d.fraction or 1, 0, 1)
	if f >= 0.999 then return end
	if not HS2_HandStaminaRing then return end
	local a = (HS2_StamExhausted and HS2_ExhBlink) and 220 * HS2_ExhBlink() or 220
	a = a * (HS2_StamHUDAlpha and HS2_StamHUDAlpha() or 1)
	HS2_HandStaminaRing(f, a)
end

function SKIN.Draw(ply, d)
	if HS2_HUDHidden and HS2_HUDHidden() then return end
	drawRoster(ply)
	drawVitals(ply, d)
	drawEffects(ply)
	drawAbilities(ply)
	drawTimer(d)
	drawMoney(ply, d)
	drawTasks(d)
	drawStaminaRing(d)
end
SKIN.DrawSurvivor = SKIN.Draw
SKIN.DrawKiller = SKIN.Draw
SKIN.DrawLobby = SKIN.Draw

function SKIN.DrawSpectator(ply, d)
	if HS2_HUDHidden and HS2_HUDHidden() then return end
	drawRoster(ply)
	drawTimer(d)
	if d.spec then
		label(d.spec.name or "", "HS2_KHud_Key", ScrW() / 2, ScrH() - 64, WHITE)
		label("HP " .. math.floor(d.spec.health or 0) .. "  |  " .. math.floor(d.spec.stamina or 0) .. "  |  " .. (d.spec.speed or 0) .. HS2_TR(" км/ч", " km/h"), "HS2_KHud_Small", ScrW() / 2, ScrH() - 40, DIM)
		label(HS2_T("spec_hint"), "HS2_KHud_Small", ScrW() / 2, ScrH() - 16, DIM)
	end
end

-- публичная отрисовка кольца: killer-HUD рисует им панели способностей паков
function HS2_HUDRing(cx, cy, r, seed, alpha)
	ringProc(cx, cy, r, seed, WHITE, 3, alpha)
end

HS2_RegisterHUDSkin("forsaken", SKIN)
