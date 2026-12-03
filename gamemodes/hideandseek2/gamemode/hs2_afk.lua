--[[ HS2 AFK — «отойти от компьютера».
     Включить / выключить: !afk (или /afk, !афк) в чате, кнопка «Отойти (AFK)» в меню паузы (Esc),
     консоль: hs2_afk (hs2_afk 1 — включить, hs2_afk 0 — выключить).
     AFK-игрок — наблюдатель: не попадает в раунд (ни киллером, ни выжившим), НЕ считается выжившим
     (победа, LMS и награды считают только живых выживших) и не считается для старта раунда.
     Выход из AFK: в лобби — сразу, во время раунда — со следующего раунда. ]]

-- AFK ли игрок (общая функция: сервер и клиент)
function HS2_IsAFK(ply)
	return IsValid(ply) and ply:IsPlayer() and ply:GetNWBool("HS2_AFK", false)
end

-- игроки, которые участвуют в раундах (без AFK)
function HS2_ActivePlayers()
	local out = {}
	for _, ply in ipairs(player.GetAll()) do
		if not HS2_IsAFK(ply) then out[#out + 1] = ply end
	end
	return out
end

if SERVER then
	local function RoundActive()
		return HS2 ~= nil and HS2.GetState ~= nil and HS2.State ~= nil and HS2.GetState() == HS2.State.ACTIVE
	end

	local function TellAll(ru, en, nick)
		for _, p in ipairs(player.GetAll()) do
			p:ChatPrint("[HS2] " .. string.format(HS2_TR(p, ru, en), nick))
		end
	end

	-- лобби / итоги раунда: свободная камера наблюдателя (без смерти — иначе респавн по кругу)
	local function SpectateIdle(ply)
		if HS2.RestorePill then HS2.RestorePill(ply) end
		ply:SetTeam(TEAM_SPECTATOR)
		ply.HS2_LastTeam = TEAM_SPECTATOR
		ply:StripWeapons()
		ply:Spectate(OBS_MODE_ROAMING)
	end

	-- во время раунда — как обычный выбывший: мёртвый наблюдатель за игроками (функция режима)
	local function SpectateRound(ply)
		ply.HS2_Dead = true
		HS2.MakeSpectator(ply)
	end

	function HS2_SetAFK(ply, on)
		if not IsValid(ply) or not ply:IsPlayer() then return end
		on = on and true or false
		if HS2_IsAFK(ply) == on then return end

		if (ply.HS2_AFKNext or 0) > CurTime() then
			ply:ChatPrint("[HS2] " .. HS2_TR(ply, "Подождите пару секунд", "Wait a couple of seconds"))
			return
		end
		ply.HS2_AFKNext = CurTime() + 3

		ply:SetNWBool("HS2_AFK", on)
		local active = RoundActive()

		if on then
			local wasPlaying = active and ply:Alive() and (ply:Team() == TEAM_HS_SURVIVOR or ply:Team() == TEAM_HS_KILLER)

			if active then SpectateRound(ply) else SpectateIdle(ply) end

			-- KillSilent не вызывает проверку победы: проверяем сами (вдруг ушёл последний выживший или киллер)
			if wasPlaying and HS2.CheckWinCondition then
				timer.Simple(0.2, function()
					if RoundActive() then HS2.CheckWinCondition() end
				end)
			end

			TellAll("%s отошёл (AFK) и не участвует в раундах", "%s is AFK and won't take part in rounds", ply:Nick())
		else
			if active then
				ply:ChatPrint("[HS2] " .. HS2_TR(ply, "Вы вернулись: в игру попадёте со следующего раунда", "Welcome back: you will join from the next round"))
			else
				ply:UnSpectate()
				ply:SetTeam(TEAM_HS_WAITING)
				ply.HS2_LastTeam = TEAM_HS_WAITING
				ply.HS2_Dead = false
				ply:Spawn()
			end

			TellAll("%s вернулся из AFK", "%s is back from AFK", ply:Nick())
		end
	end

	concommand.Add("hs2_afk", function(ply, _, args)
		if not IsValid(ply) then return end
		local a = args and args[1]
		if a == "1" or a == "0" then
			HS2_SetAFK(ply, a == "1")
		else
			HS2_SetAFK(ply, not HS2_IsAFK(ply))
		end
	end)

	-- свой хук чата для всех игроков (админ-команды через «!» незнакомые слова пропускают)
	local WORDS = { ["!afk"] = true, ["/afk"] = true, ["!афк"] = true, ["/афк"] = true, ["!АФК"] = true, ["/АФК"] = true }

	hook.Add("PlayerSay", "HS2_AFKChat", function(ply, text)
		local raw = string.Trim(text or "")
		if WORDS[raw] or WORDS[string.lower(raw)] then
			HS2_SetAFK(ply, not HS2_IsAFK(ply))
			return ""
		end
	end)

	-- страховка: что бы ни сделал режим (старт/конец раунда, респавны), AFK-игрок остаётся наблюдателем
	timer.Create("HS2_AFKEnforce", 0.5, 0, function()
		if not (HS2 and HS2.GetState and HS2.State and HS2.MakeSpectator) then return end
		local active = RoundActive()

		for _, ply in ipairs(player.GetAll()) do
			if HS2_IsAFK(ply) then
				if active then
					if ply:Team() ~= TEAM_SPECTATOR or ply:Alive() then SpectateRound(ply) end
				elseif ply:Team() ~= TEAM_SPECTATOR or ply:GetObserverMode() == OBS_MODE_NONE then
					SpectateIdle(ply)
				end
			end
		end
	end)
end

if CLIENT then
	local function L(ru, en) return HS2_TR and HS2_TR(ru, en) or ru end

	-- плашка сверху, пока игрок AFK: чтобы не забыл, как вернуться
	hook.Add("HUDPaint", "HS2_AFKBanner", function()
		if not HS2_IsAFK(LocalPlayer()) then return end

		local w = ScrW()
		local t1 = L("ВЫ AFK", "YOU ARE AFK")
		local t2 = L("Вы наблюдатель и не участвуете в раундах. Вернуться: !afk в чате или Esc → «Вернуться из AFK»",
			"You are spectating and won't take part in rounds. To return: type !afk or Esc → \"Back from AFK\"")

		surface.SetFont("HS2_Tiny")
		local tw = surface.GetTextSize(t2)
		local bw = math.min(w - 40, tw + 48)
		local x, y = math.floor(w / 2 - bw / 2), math.floor(ScrH() * 0.11)
		local pulse = 0.75 + math.sin(RealTime() * 3) * 0.25

		if HS2_PastelPlate then
			HS2_PastelPlate(x, y, bw, 62, HS2_PASTEL.paper, 215, 1301)
		else
			draw.RoundedBox(10, x, y, bw, 62, Color(14, 14, 20, 215))
		end
		draw.RoundedBox(4, x, y, 6, 62, HS2_PASTEL.lilac)
		draw.SimpleText(t1, "HS2_ScoreSmall", w / 2, y + 19, HS2_PASTEL.ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(t2, "HS2_Tiny", w / 2, y + 44, HS2_PASTEL.ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end)
end
