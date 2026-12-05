--[[ HS2: Trick or Treat — эффекты тыкв.

     Каждая тыква всё так же даёт конфеты и монеты, но иногда сверху накладывает
     короткий эффект: «угощение» (плюс) или «пакость» (минус). Эффекты подобраны
     так, чтобы не отменять удары и не давать бесплатный побег:
       * скорость максимум ±10% и не дольше 8 с;
       * одновременно активен только один эффект — новый заменяет старый;
       * всё, что видно противнику, видно и тебе (тост + чип в HUD).

     Точка входа: HS2_PumpkinFX_OnCollect(ply) — вызывается из hs2_halloween.lua
     после начисления конфет. ]]

HS2 = HS2 or {}

-- id, роль, тип, длительность, подписи
HS2_PUMPKIN_FX = {
	-- выжившему: угощение
	{ id = "sugar_step",  team = "survivor", kind = "treat", dur = 6,  ru = "Сахарный шаг",     en = "Sugar Step" },
	{ id = "spark",       team = "survivor", kind = "treat", dur = 10, ru = "Искра",            en = "Spark" },
	{ id = "candy_plus",  team = "survivor", kind = "treat", dur = 0,  ru = "Тыквенный мёд",    en = "Pumpkin Honey" },
	{ id = "second_look", team = "survivor", kind = "treat", dur = 3,  ru = "Второй взгляд",    en = "Second Look" },
	-- выжившему: пакость
	{ id = "sour",        team = "survivor", kind = "trick", dur = 6,  ru = "Кислая конфета",   en = "Sour Candy" },
	{ id = "winded",      team = "survivor", kind = "trick", dur = 0,  ru = "Сбитое дыхание",   en = "Winded" },
	{ id = "fake",        team = "survivor", kind = "trick", dur = 0,  ru = "Пустышка",         en = "Fake Pumpkin" },
	{ id = "sticky",      team = "survivor", kind = "trick", dur = 4,  ru = "Липкие руки",      en = "Sticky Hands" },
	{ id = "candy_tax",   team = "survivor", kind = "trick", dur = 0,  ru = "Конфетный налог",  en = "Candy Tax" },
	{ id = "scarecrow",   team = "survivor", kind = "trick", dur = 1,  ru = "Пугало",           en = "Scarecrow" },
	-- киллеру: охота
	{ id = "hunger",      team = "killer",   kind = "treat", dur = 8,  ru = "Голод",            en = "Hunger" },
	{ id = "sense",       team = "killer",   kind = "treat", dur = 4,  ru = "Чутьё",            en = "Killer Sense" }, -- 4 с, 8000 юнитов
	{ id = "heavy",       team = "killer",   kind = "treat", dur = 12, ru = "Тяжёлый шаг",      en = "Heavy Step" },
	{ id = "fear_mark",   team = "killer",   kind = "treat", dur = 4,  ru = "Метка страха",     en = "Fear Mark" },
	{ id = "fed",         team = "killer",   kind = "treat", dur = 0,  ru = "Сытый",            en = "Fed" },
	-- киллеру: пакость
	{ id = "heavy_head",  team = "killer",   kind = "trick", dur = 6,  ru = "Тяжёлая голова",   en = "Heavy Head" },
	{ id = "blind",       team = "killer",   kind = "trick", dur = 6,  ru = "Слепота",          en = "Blind" },
	{ id = "empty",       team = "killer",   kind = "trick", dur = 0,  ru = "Пустая тыква",     en = "Empty Pumpkin" },
	-- редкое, любой роли
	{ id = "rain",        team = "any",      kind = "rare",  dur = 0,  ru = "Тыквенный ливень", en = "Pumpkin Rain" },
	{ id = "jackpot",     team = "any",      kind = "rare",  dur = 0,  ru = "Джекпот",          en = "Jackpot" },
	{ id = "swap",        team = "any",      kind = "rare",  dur = 0,  ru = "Обмен",            en = "Swap" },
}

local BY_ID = {}
for _, e in ipairs(HS2_PUMPKIN_FX) do BY_ID[e.id] = e end

function HS2_PumpkinFXById(id) return BY_ID[id] end

--=====================================================================
-- СЕРВЕР
--=====================================================================
if SERVER then
	util.AddNetworkString("HS2_PumpkinFX")

	local function notify(ply, id, dur, target)
		local e = BY_ID[id]
		if not e then return end
		net.Start("HS2_PumpkinFX")
		net.WriteString(id)
		net.WriteFloat(tonumber(dur) or 0)
		if id == "fear_mark" then net.WriteEntity(IsValid(target) and target or NULL) end
		net.Send(ply)
	end

	--[[ r51: скорость через отдельный множитель HS2_PumpkinFxMul (его применяет hs2_movement).
	     Раньше эффект писал SetRunSpeed/SetWalkSpeed напрямую — пиллы каждый тик
	     переставляют свои скорости и мгновенно затирали ускорение/замедление,
	     поэтому на половине персонажей эффект «не работал». ]]
	local function ApplySpeed(ply, mul, dur)
		if not IsValid(ply) then return end
		ply:SetNWFloat("HS2_PumpkinFxMul", mul)
		ply:SetNWFloat("HS2_PumpkinFxMulUntil", CurTime() + dur)
	end

	local function AddCandy(ply, delta)
		local p = HS2.GetProfile and HS2.GetProfile(ply)
		if not istable(p) then return end
		p.candy = math.max(0, math.floor((tonumber(p.candy) or 0) + delta))
		ply:SetNWInt("HS2_Candy", p.candy)
		if HS2.SaveProfile then HS2.SaveProfile(ply) end
	end

	local function RandomOf(list)
		if not list or #list == 0 then return nil end
		return list[math.random(#list)]
	end

	local function SpawnNear(ply, n)
		for _ = 1, n do
			local base = ply:GetPos() + Vector(math.random(-260, 260), math.random(-260, 260), 0)
			local tr = util.TraceLine({
				start = base + Vector(0, 0, 96),
				endpos = base - Vector(0, 0, 240),
				mask = MASK_SOLID_BRUSHONLY,
			})
			if tr.Hit and not tr.HitSky then
				local e = ents.Create("hs2_pumpkin")
				if IsValid(e) then
					e:SetPos(tr.HitPos + Vector(0, 0, 10))
					e:SetAngles(Angle(0, math.random(0, 359), 0))
					e:Spawn()
				end
			end
		end
	end

	local APPLY = {
		sugar_step = function(ply, e) ApplySpeed(ply, 1.08, e.dur) end,
		sour       = function(ply, e) ApplySpeed(ply, 0.90, e.dur) end,
		hunger     = function(ply, e) ApplySpeed(ply, 1.10, e.dur) end,
		heavy_head = function(ply, e) ApplySpeed(ply, 0.90, e.dur) end,

		spark = function(ply, e)
			ply.HS2_FlashToken = (ply.HS2_FlashToken or 0) + 1
			local token = ply.HS2_FlashToken
			ply.HS2_FlashUntil = CurTime() + e.dur
			ply:SetNW2Bool("HS2_FlashOn", true)
			timer.Simple(e.dur, function()
				if IsValid(ply) and ply.HS2_FlashToken == token then
					ply:SetNW2Bool("HS2_FlashOn", false)
					ply.HS2_FlashUntil = 0
				end
			end)
		end,

		candy_plus = function(ply) AddCandy(ply, 2) end,
		candy_tax  = function(ply) AddCandy(ply, -1) end,
		fed        = function(ply) AddCandy(ply, 3) end,

		winded = function(ply)
			ply.HS2_Stamina = math.max(0, (ply.HS2_Stamina or 0) - 25)
			ply:SetNWFloat("HS2_Stamina", ply.HS2_Stamina)
		end,

		sticky = function(ply, e) ply.HS2_NoAbilityUntil = CurTime() + e.dur end,
		heavy  = function(ply, e) ply.HS2_FXHeavyUntil = CurTime() + e.dur end,
		sense  = function(ply, e) ply.HS2_FXSenseUntil = CurTime() + e.dur end,

		fear_mark = function(ply, e)
			local pool = {}
			for _, p in ipairs(player.GetAll()) do
				if p:Team() == TEAM_HS_SURVIVOR and p:Alive() then pool[#pool + 1] = p end
			end
			local t = RandomOf(pool)
			if IsValid(t) then
				ply.HS2_FXMark = { ent = t, untilT = CurTime() + e.dur }
				return t
			end
		end,

		rain    = function(ply) SpawnNear(ply, 3) end,
		jackpot = function(ply) AddCandy(ply, 3) end,

		swap = function(ply)
			local pool = {}
			for _, p in ipairs(player.GetAll()) do
				if p ~= ply and p:Alive() and p:Team() == ply:Team() then pool[#pool + 1] = p end
			end
			local t = RandomOf(pool)
			if IsValid(t) then
				local a, b = ply:GetPos(), t:GetPos()
				ply:SetPos(b)
				t:SetPos(a)
			end
		end,
	}

	local function Roll(ply)
		local killer = ply:Team() == TEAM_HS_KILLER
		local r = math.random()
		if r < 0.02 then
			return RandomOf({ "rain", "jackpot", "swap" })
		end
		if r < 0.10 then
			if killer then return RandomOf({ "heavy_head", "blind", "empty" }) end
			return RandomOf({ "sour", "winded", "fake", "sticky", "candy_tax", "scarecrow" })
		end
		if r < 0.45 then
			if killer then return RandomOf({ "hunger", "sense", "heavy", "fear_mark", "fed" }) end
			return RandomOf({ "sugar_step", "spark", "candy_plus", "second_look" })
		end
		return nil
	end

	-- сначала бросок (нужен до начисления конфет: «пустышка» их отменяет)
	function HS2_PumpkinFXRoll(ply)
		if not IsValid(ply) then return nil end
		local id = Roll(ply)
		-- r51: один повторный бросок, если выпало то же, что в прошлый раз
		if id and id == ply.HS2_PumpkinLast then
			local again = Roll(ply)
			if again and again ~= id then id = again else id = nil end
		end
		ply.HS2_PumpkinLast = id
		return id
	end

	function HS2_PumpkinFXApply(ply, id)
		if not IsValid(ply) or not id then return end
		local e = BY_ID[id]
		if not e then return end
		local target
		if APPLY[id] then target = APPLY[id](ply, e) end
		notify(ply, id, e.dur, target)
	end

	function HS2_PumpkinFX_OnCollect(ply)
		local id = HS2_PumpkinFXRoll(ply)
		HS2_PumpkinFXApply(ply, id)
	end

	-- «Тяжёлый шаг»: следующий удар на 30% сильнее
	hook.Add("EntityTakeDamage", "HS2_PumpkinHeavy", function(target, dmg)
		local a = dmg:GetAttacker()
		if not IsValid(a) or not a.HS2_FXHeavyUntil then return end
		if CurTime() > a.HS2_FXHeavyUntil then return end
		if not IsValid(target) or target == a then return end
		if target:IsPlayer() and target:Team() == a:Team() then return end
		a.HS2_FXHeavyUntil = nil
		dmg:ScaleDamage(1.3)
	end)

	hook.Add("PlayerDeath", "HS2_PumpkinFXDied", function(ply)
		if not IsValid(ply) then return end
		ply:SetNWFloat("HS2_FxMul", 1)
		ply:SetNWFloat("HS2_FxMulUntil", 0)
		ply:SetNWFloat("HS2_PumpkinFxMul", 1)
		ply:SetNWFloat("HS2_PumpkinFxMulUntil", 0)
		ply:SetNW2Bool("HS2_FlashOn", false)
		ply.HS2_FlashUntil = 0
		ply.HS2_NoAbilityUntil = nil
		ply.HS2_FXHeavyUntil = nil
		ply.HS2_FXSenseUntil = nil
		ply.HS2_FXMark = nil
	end)
end

--=====================================================================
-- КЛИЕНТ
--=====================================================================
if CLIENT then
	local ACTIVE = {}

	local function Font()
		return (HS2_UI and HS2_UI.fontSmall) or "DermaDefaultBold"
	end

	local function Lang(ru, en)
		local l = HS2_LangOf and HS2_LangOf(LocalPlayer()) or "ru"
		return (l == "en" or l == "pt" or l == "es") and en or ru
	end

	--[[ r51: сюда же можно добавить любое временное состояние: HS2_FXAdd(id, name, dur).
	     Плашка справа покажет его наравне с тыквенными эффектами. ]]
	local NAMES, TOTALS = {}, {}
	local fxRows, fxNext = {}, 0
	hook.Add("HS2_ClientCharacterFXReset", "HS2_PumpkinFX", function()
		ACTIVE, NAMES, TOTALS = {}, {}, {}
		HS2_NVBlockUntil, HS2_PumpkinScare, HS2_PumpkinLook, HS2_PumpkinSense, HS2_PumpkinFear = nil, nil, nil, nil, nil
		fxRows, fxNext = {}, 0
	end)

	function HS2_FXAdd(id, name, dur)
		if not isstring(id) or (tonumber(dur) or 0) <= 0 then return end
		local now, total = RealTime(), tonumber(dur)
		NAMES[id] = name or id
		local remaining = (ACTIVE[id] or 0) - now
		if not ACTIVE[id] or remaining <= 0 or total > remaining + 0.25 then
			ACTIVE[id] = now + total
			TOTALS[id] = total
		end
	end

	net.Receive("HS2_PumpkinFX", function()
		local id = net.ReadString()
		local dur = net.ReadFloat()
		local e = BY_ID[id]
		if not e then return end
		local target = id == "fear_mark" and net.ReadEntity() or NULL
		if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(LocalPlayer()) then return end

		if HS2_ShowToast then
			local label = e.kind == "trick" and Lang("ПАКОСТЬ: ", "TRICK: ") or (e.kind == "rare" and Lang("РЕДКОЕ: ", "RARE: ") or Lang("УГОЩЕНИЕ: ", "TREAT: "))
			HS2_ShowToast(label .. Lang(e.ru, e.en), e.kind == "trick" and 2 or (e.kind == "rare" and 1 or 3), 2.6)
		end
		if dur > 0 then
			ACTIVE[id] = RealTime() + dur
			TOTALS[id] = dur
		end

		if id == "scarecrow" then
			HS2_PumpkinScare = RealTime() + 1.0
		elseif id == "blind" then
			HS2_NVOn = false
			HS2_NVBlockUntil = RealTime() + 6
		elseif id == "second_look" then
			HS2_PumpkinLook = RealTime() + 3
		elseif id == "sense" then
			HS2_PumpkinSense = RealTime() + 4
		elseif id == "fear_mark" and IsValid(target) then
			HS2_PumpkinFear = { ent = target, untilT = RealTime() + 4 }
		end
	end)

	--[[ r50: АКТИВНЫЕ ЭФФЕКТЫ — бумажная плашка справа по центру экрана.
	     Одна строка на эффект: название, время, полоска остатка. Раньше всё
	     писалось одной строкой у плашки денег и налезало друг на друга. ]]
	local FX_W, FX_ROW, FX_GAP, FX_MAX = 216, 30, 6, 8

	local function FitText(txt, font, maxW)
		surface.SetFont(font)
		if surface.GetTextSize(txt) <= maxW then return txt end
		local chars = {}
		for _, c in utf8.codes(txt) do chars[#chars + 1] = utf8.char(c) end
		while #chars > 1 do
			chars[#chars] = nil
			local t = table.concat(chars) .. "…"
			if surface.GetTextSize(t) <= maxW then return t end
		end
		return "…"
	end

	-- кэш списка: пересобираем 5 раз в секунду, а не каждый кадр (кадры дороже)
	local function RebuildRows(now)
		local rows = {}
		for id, untilT in pairs(ACTIVE) do
			if now > untilT then
				ACTIVE[id] = nil
				TOTALS[id] = nil
			else
				local e = BY_ID[id]
				if e or NAMES[id] then
					rows[#rows + 1] = {
						name = NAMES[id] or Lang(e.ru, e.en),
						left = untilT - now,
						total = math.max(0.01, tonumber(TOTALS[id]) or (e and e.dur) or (untilT - now)),
						kind = e and e.kind or "buff",
					}
				end
			end
		end
		table.sort(rows, function(a, b) return a.left > b.left end)
		fxRows = rows
	end

	function HS2_FXRows(now)
		if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(LocalPlayer()) then return {} end
		if HS2_NVBlockUntil and HS2_NVBlockUntil > now then
			HS2_FXAdd("nv_block", Lang("Ночное зрение отключено", "Night vision off"), HS2_NVBlockUntil - now)
		end
		if now >= fxNext then
			fxNext = now + 0.2
			RebuildRows(now)
		end
		return fxRows
	end

	local function DrawActiveEffects(now)
		local rows = HS2_FXRows(now)
		if #rows == 0 then return end

		local shown = math.min(#rows, FX_MAX)
		local extra = #rows - shown
		local totalH = shown * FX_ROW + (shown - 1) * FX_GAP
		local x = ScrW() - FX_W - 20
		local y = math.Clamp(ScrH() * 0.5 - totalH / 2, 120, math.max(120, ScrH() - totalH - 120))

		local font = Font()
		local inkName = Color(38, 28, 20, 235)
		local inkTime = Color(96, 62, 40, 235)

		for i = 1, shown do
			local r = rows[i]
			local ry = y + (i - 1) * (FX_ROW + FX_GAP)
			local alpha = math.Clamp(r.left / 0.6, 0, 1)

			if HS2_ArtPlate then
				HS2_ArtPlate(x, ry, FX_W, FX_ROW, 238 * alpha, 900 + i * 7)
			else
				draw.RoundedBox(3, x, ry, FX_W, FX_ROW, Color(236, 224, 196, 238 * alpha))
			end

			local dot = r.kind == "trick" and Color(150, 60, 170)
				or (r.kind == "rare" and Color(200, 60, 120) or Color(70, 70, 70))
			surface.SetDrawColor(dot.r, dot.g, dot.b, 235 * alpha)
			surface.DrawRect(x + 7, ry + 8, 3, FX_ROW - 16)

			local secs = math.ceil(r.left)
			local timeStr = secs >= 60
				and string.format("%d:%02d", math.floor(secs / 60), secs % 60)
				or (secs .. "s")
			surface.SetFont(font)
			local timeW = surface.GetTextSize(timeStr)

			draw.SimpleText(FitText(r.name, font, FX_W - 24 - timeW), font,
				x + 15, ry + FX_ROW * 0.42, Color(inkName.r, inkName.g, inkName.b, inkName.a * alpha),
				TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(timeStr, font,
				x + FX_W - 9, ry + FX_ROW * 0.42, Color(inkTime.r, inkTime.g, inkTime.b, inkTime.a * alpha),
				TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

			local frac = math.Clamp(r.left / r.total, 0, 1)
			surface.SetDrawColor(70, 52, 34, 90 * alpha)
			surface.DrawRect(x + 15, ry + FX_ROW - 7, FX_W - 24, 2)
			surface.SetDrawColor(dot.r, dot.g, dot.b, 200 * alpha)
			surface.DrawRect(x + 15, ry + FX_ROW - 7, (FX_W - 24) * frac, 2)
		end

		if extra > 0 then
			draw.SimpleTextOutlined("+" .. extra, "DermaDefaultBold",
				x + FX_W - 9, y + totalH + 6, Color(230, 216, 190, 200),
				TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 180))
		end
	end

	hook.Add("HUDPaint", "HS2_PumpkinFX_HUD", function()
		if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(LocalPlayer()) then return end
		if HS2_HUDHidden and HS2_HUDHidden() then return end
		local now = RealTime()

		if GetConVarString("hs2_hud_skin") ~= "forsaken" then DrawActiveEffects(now) end

		-- «Второй взгляд»: метка/стрелка на киллера
		if HS2_PumpkinLook and now < HS2_PumpkinLook then
			local lp = LocalPlayer()
			if IsValid(lp) then
				local best, bd
				for _, p in ipairs(player.GetAll()) do
					if p:Team() == TEAM_HS_KILLER and p:Alive() then
						local d = p:GetPos():DistToSqr(lp:GetPos())
						if not bd or d < bd then best, bd = p, d end
					end
				end
				if IsValid(best) then
					local to = best:GetPos() + Vector(0, 0, 60)
					local scr = to:ToScreen()
					local ang = (to - EyePos()):Angle()
					local diff = math.AngleDifference(ang.y, EyeAngles().y)
					local a = math.Clamp((HS2_PumpkinLook - now) / 0.6, 0, 1)
					if scr.visible and math.abs(diff) < 60 then
						draw.SimpleTextOutlined("◆", "DermaLarge", scr.x, scr.y, Color(255, 90, 90, 220 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 200 * a))
					else
						local side = diff >= 0 and 1 or -1
						draw.SimpleTextOutlined(side > 0 and "▶" or "◀", "DermaLarge", ScrW() / 2 + side * (ScrW() * 0.4), ScrH() / 2,
							Color(255, 90, 90, 220 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 200 * a))
					end
				end
			end
		end

		if HS2_PumpkinFear and now < HS2_PumpkinFear.untilT then
			local p = HS2_PumpkinFear.ent
			if IsValid(p) and p:Alive() and p:Team() == TEAM_HS_SURVIVOR then
				local scr = (p:GetPos() + Vector(0, 0, 74)):ToScreen()
				if scr.visible then
					draw.SimpleTextOutlined("◆ " .. p:Nick(), Font(), scr.x, scr.y, Color(255, 80, 80, 235), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))
				end
			end
		end

		-- «Чутьё»: видно всех выживших на карте
		if HS2_PumpkinSense and now < HS2_PumpkinSense then
			local lp = LocalPlayer()
			if IsValid(lp) and lp:Team() == TEAM_HS_KILLER then
				for _, p in ipairs(player.GetAll()) do
					if p:Team() == TEAM_HS_SURVIVOR and p:Alive()
						and lp:GetPos():DistToSqr(p:GetPos()) <= 8000 * 8000 then
						local scr = (p:GetPos() + Vector(0, 0, 74)):ToScreen()
						if scr.visible then
							draw.SimpleTextOutlined("▼ " .. p:Nick(), Font(), scr.x, scr.y, Color(255, 80, 80, 235), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))
						end
					end
				end
			end
		end

		-- «Пугало»: короткий туман
		if HS2_PumpkinScare and now < HS2_PumpkinScare then
			local a = math.Clamp((HS2_PumpkinScare - now) / 1.0, 0, 1)
			surface.SetDrawColor(10, 8, 14, 190 * a)
			surface.DrawRect(0, 0, ScrW(), ScrH())
		end
	end)
end
