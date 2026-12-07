--[[ HS2: кулдауны способностей киллеров для нашего HUD.

     Перезарядку пилл-паки держат у себя, но часть из них пишет её в NW-переменные
     пилла — такие читаем напрямую (точные цифры, сами подстраиваются при смене кд
     в настройках пака). Там, где пак ничего не отдаёт, считаем от нажатия по таблице
     HS2_KILLER_CD — её можно править руками.

     Формат адаптера: [charID] = { [слот] = { key = "NW-имя", total = секунды, from = "end"|"start", kind = "int"|"f"|"f2" } }
       from = "end"   — в NW лежит абсолютное CurTime() окончания
       from = "start" — в NW лежит момент старта, конец = значение + total
       totalKey       — если длительность тоже лежит в NW (у части паков так)

     СТАТУС ПО ПЕРСОНАЖАМ:
       точные данные пака — Pumpkin Rabbit, Nosey, Witch Sheep, Withered Bon,
                            Locust, Ao Oni, Sonic EXE, Sonic EYX, Ignited Bonnie, Indoraptor;
       оценка от нажатия — Aka Manto (50 с = 20 активности + 30 кд);
       кд нет             — Bon The Rabbit (голос и джампскейр без перезарядки);
       свой HUD           — Bendy, Herobrine, Michael Myers (наши кольца им отключены).
]]

HS2 = HS2 or {}

-- Отсчёт от нажатия: [charID] = { [слот] = секунды }. Работает, когда пак кд не отдаёт.
HS2_KILLER_CD = {}

-- Реальные данные пака (NW на пилле)
HS2_KILLER_CD_NW = {
	Indoraptor = {
		[2] = { key = "IndoraptorRoarCooldown", total = 30, from = "end", kind = "f" },
	},
	The_Aka_Manto = {
		[1] = { key = "AkaManto_SilenceCooldownEnd", total = 30, from = "end", kind = "f", player = true },
	},
	Ignited_Bonnie = {
		[1] = { key = "BonnieRushdown_Gentoi_cooldown", totalKey = "BonnieRushdown_Gentoi_cooldown_max", from = "end", kind = "f" },
	},
	Pumpkin_Rabbit = {
		[1] = { key = "m2CD", total = 45, from = "end" },
	},
	Nosey = {
		[1] = { key = "lasttimeusedNOSEYSCANCooldown", total = 21, from = "end" },
	},
	The_Witch_Sheep = {
		[1] = { key = "RwallhaksCooldown", total = 45, from = "end" },
	},
	The_Withered_Bon = {
		[1] = { key = "Bon_abilitycd", totalKey = "Bon_abilitycd_dur", from = "end", kind = "f2" },
		[2] = { key = "Bon_carry_cd", totalKey = "Bon_carry_cd_dur", from = "end", kind = "f2" },
	},
	The_Locust = {
		[1] = { key = "locusTVCooldown_gen", total = 5, from = "end" },
		[2] = { key = "locusOnesDemonTeleportCooldown_gen", total = 30, from = "end" },
	},
	Ao_Oni = {
		[1] = { key = "OniVisionCooldown", total = 45, from = "start" },
		[2] = { key = "ShapeshiftCooldown", total = 15, from = "start" },
	},
	Sonic_EXE = {
		[1] = { key = "exeDashCD", total = 17, from = "end", kind = "f" },
	},
	Sonic_EYX = {
		[1] = { key = "invisibleCD", total = 20, from = "end" },
		[2] = { key = "jumpCD", total = 20, from = "end", kind = "f" },
	},
}

local function ReadNW(ent, key, kind)
	if not IsValid(ent) then return 0 end
	if kind == "f2" then return ent:GetNW2Float(key, 0) end
	if kind == "f" then return ent:GetNWFloat(key, 0) end
	return ent:GetNWInt(key, 0)
end

local function CharId(ply)
	return ply:GetNWString("HS2_CharID", "")
end

--[[ Осталось секунд: (left, total) или nil. Сначала спрашиваем пак, потом считаем от нажатия. ]]
function HS2_KillerCdLeft(ply, slot)
	if not IsValid(ply) then return nil, nil end
	local id = CharId(ply)

	local adapters = HS2_KILLER_CD_NW[id]
	local a = adapters and adapters[slot]
	if a then
		local ent = a.player and ply or (HS2.GetPillEnt and HS2.GetPillEnt(ply))
		if IsValid(ent) then
			local raw = ReadNW(ent, a.key, a.kind)
			if raw and raw > 0 then
				local total = a.total
				if a.totalKey then
					local t = ReadNW(ent, a.totalKey, a.kind)
					if t and t > 0 then total = t end
				end
				-- в домене Locust стоит «бесконечный» маркер — не показываем
				if raw - CurTime() < 1000 then
					local finish = (a.from == "start") and (raw + (total or 0)) or raw
					local left = finish - CurTime()
					if left > 0 then return left, total or left end
				end
			end
		end
	end

	-- отсчёт от нажатия
	local press = ply.HS2_CdPress and ply.HS2_CdPress[slot]
	local tbl = HS2_KILLER_CD[id]
	local len = tbl and tbl[slot]
	if press and len and len > 0 then
		local left = (press + len) - CurTime()
		if left > 0 then return left, len end
	end
	return nil, nil
end

-- нажали клавишу слота: стартуем отсчёт (если пак сам не отдаёт кд — иначе цифра была бы двойной)
function HS2_KillerCdPress(ply, slot)
	if not IsValid(ply) then return end
	local id = CharId(ply)
	local adapters = HS2_KILLER_CD_NW[id]
	if adapters and adapters[slot] then return end

	local tbl = HS2_KILLER_CD[id]
	local len = tbl and tbl[slot]
	if not len or len <= 0 then return end

	local left = select(1, HS2_KillerCdLeft(ply, slot))
	if left and left > 0 then return end

	ply.HS2_CdPress = ply.HS2_CdPress or {}
	ply.HS2_CdPress[slot] = CurTime()
end

if CLIENT then
	-- Presentation driven by confirmed pack state. Each adapter describes an
	-- effect window, not the length of the ability cooldown.
	local active = {
		Pumpkin_Rabbit = { [1] = { key = "HS2_PRPreyUntil", kind = "f", tint = Color(255, 156, 80) } },
		Nosey = { [1] = { key = "HS2_NoseyWHUntil", kind = "f", tint = Color(255, 103, 95) } },
		The_Witch_Sheep = { [1] = { key = "Rwallhaks", tint = Color(202, 139, 255) } },
		The_Locust = { [2] = { key = "locust_indomain_gen", bool = true, tint = Color(127, 220, 156) } },
		The_Withered_Bon = {
			[1] = { key = "trueform_duration", kind = "f2", tint = Color(193, 215, 232) },
			[2] = { key = "HS2_BonCarry", bool = true, player = true, tint = Color(193, 215, 232) },
		},
		The_Aka_Manto = { [1] = { key = "AkaManto_SilentEnd", flag = "AkaManto_SilentMode", kind = "f", player = true, tint = Color(245, 89, 113) } },
		Ao_Oni = {
			[1] = { key = "OniVision", bool = true, tint = Color(164, 154, 255) },
			[2] = { key = "OniShapeshifted", bool = true, tint = Color(164, 154, 255) },
		},
		Sonic_EXE = { [1] = { key = "HS2_ExeChargeAnimUntil", kind = "f", tint = Color(255, 88, 85) } },
		Sonic_EYX = { [1] = { key = "EYXjumpscare2", bool = true, player = true, tint = Color(223, 121, 218) } },
		Ignited_Bonnie = { [1] = { key = "BonnieRushdown_Gentoi_Duration", kind = "f", tint = Color(255, 131, 76) } },
		Indoraptor = {
			[2] = { key = "HS2_IndoRoarWHUntil", kind = "f", tint = Color(247, 198, 104) },
			[3] = { key = "INDORAPTOR_TV_ON", bool = true, tint = Color(247, 198, 104) },
		},
	}

	function HS2_KillerActiveState(ply, pill, slot, now)
		local char = active[CharId(ply)]
		local effect = char and char[slot]
		if not effect then return end
		local source = effect.player and ply or pill
		if not IsValid(source) or (effect.flag and not source:GetNWBool(effect.flag, false)) then return end
		if effect.bool then
			if source:GetNWBool(effect.key, false) then return true, nil, effect.tint end
		else
			local left = ReadNW(source, effect.key, effect.kind) - now
			if left > 0 then return true, left, effect.tint end
		end
	end
end
