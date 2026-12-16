--[[ HS2 НАБОР ПЕРСОНАЖА (r17) — общий шаблон для персонажей со своими умениями, звуками и предметами.
     Новый персонаж = запись в characters.lua + один вызов HS2_RegisterKit(id, kit) в своём файле
     (пример — hs2_angel.lua). Поля kit (всё необязательно):
       team       — TEAM_HS_SURVIVOR / TEAM_HS_KILLER: в какой команде умения работают;
       takeSlots  — true: клавиши слотов (1-6, колесо мыши) не переключают оружие, их забирают умения;
       sounds     — { имя = "hs2/.../файл.ogg" }: прекеш + раздача через HS2.Content;
       slots      — { [n] = { bind = "hs2_key_pill_1", cd0 = function() return сек end, uses = -1|N } }
                    cd0 — откат от НАЧАЛА раунда, uses — сколько раз за раунд (-1 = без ограничения);
       Use[n](ply, arg)        — сервер: умение нажато; вернуть true (+ сек отката) если сработало,
                                 false, "текст" — не сработало (текст покажется игроку);
       Press[n](ply)           — клиент: своё действие вместо отправки на сервер (меню выбора и т.п.);
       OnRound(ply)            — сервер: персонаж получен в новом раунде;
       OnRoundEnd()            — сервер: раунд закончился (убрать предметы/сущности);
       Draw(ply)               — клиент: рисовать предмет/эффект на игроке (PostPlayerDraw).
       State[n](ply)           — общее (r18): вернуть "текст" если слот сейчас недоступен (мало зарядов и т.п.),
                                 HUD покажет его серым; nil — обычное «готово / кд».
       HudPips(ply)            — клиент (r18): cur, max, "подпись" — ряд кружков-зарядов в HUD способностей
                                 (или таблица таких рядов { {cur, max, "подпись"}, ... }).
     Общие помощники r18: HS2_KitKillerOf(ent) — киллер по игроку/пиллу/его части; HS2_IsStunned(ply);
     HS2_KitSpeedFx(ply, "set"|"mul"|"cap", значение, сек) — временная скорость (hs2_movement.lua). ]]
--[[     Откаты/заряды лежат в NW (HS2_KitCD<n>, HS2_KitLeft<n>, HS2_KitAct<n>) — HUD способностей
     (hs2_abilityhud.lua) сам дописывает «кд 1:23 / готово / использовано» к строкам с полем slot. ]]

HS2_KITS = HS2_KITS or {}

function HS2_RegisterKit(id, kit)
	HS2_KITS[id] = kit
	if SERVER then
		for _, s in pairs(kit.sounds or {}) do
			if HS2.Content.Register("sound/" .. s, "kits", true) then util.PrecacheSound(s) end
		end
	end
end

function HS2_KitOf(ply)
	if not IsValid(ply) then return nil end
	local id = SERVER and ply.HS2_CharID or ply:GetNWString("HS2_CharID", "")
	local kit = HS2_KITS[id or ""]
	if kit and (not kit.team or ply:Team() == kit.team) then return kit, id end
	return nil
end

function HS2_AbilityBeamVolume(ply,range,halfWidth,halfHeight)
	if not IsValid(ply) then return end
	range=math.max(1,tonumber(range) or 100)
	halfWidth=math.max(1,tonumber(halfWidth) or 6)
	halfHeight=math.max(1,tonumber(halfHeight) or halfWidth)
	return {origin=ply:GetShootPos(),angle=ply:EyeAngles(),mins=Vector(0,-halfWidth,-halfHeight),maxs=Vector(range,halfWidth,halfHeight)}
end

function HS2_AbilityBodyVolume(ply,range,halfWidth,halfHeight)
	if not IsValid(ply) then return end
	range=math.max(1,tonumber(range) or 100)
	halfWidth=math.max(1,tonumber(halfWidth) or 6)
	halfHeight=math.max(1,tonumber(halfHeight) or halfWidth)
	return {origin=ply:GetPos(),angle=Angle(0,ply:GetAngles().y,0),bodyYaw=true,mins=Vector(-16,-halfWidth,-halfHeight),maxs=Vector(range+16,halfWidth,halfHeight)}
end

-- r18: киллер, которому принадлежит сущность (сам игрок, его пилл или часть пилла)
function HS2_KitKillerOf(e)
	if not IsValid(e) then return nil end
	if e:IsPlayer() then return e:Team() == TEAM_HS_KILLER and e or nil end
	for _, x in ipairs({ e, e:GetParent(), e:GetOwner() }) do
		if IsValid(x) then
			if x:IsPlayer() and x:Team() == TEAM_HS_KILLER then return x end
			if isfunction(x.GetPillUser) then
				local u = x:GetPillUser()
				if IsValid(u) and u:IsPlayer() and u:Team() == TEAM_HS_KILLER then return u end
			end
		end
	end
	return nil
end

-- r18: оглушение (Luck): движение и способности заблокированы, M1 остаётся доступен
function HS2_IsStunned(ply)
	return IsValid(ply) and ply:GetNWFloat("HS2_StunUntil", 0) > CurTime()
end

function HS2_ControlEffectScale(source)
	if not HS2_WH_RoundActive() or not HS2_WH_IsLiveSurvivor(source) then return 1 end
	local killerCount = 0
	for _, killer in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
		if HS2_WH_IsRoundPlayer(killer, TEAM_HS_KILLER) then killerCount = killerCount + 1 end
	end
	if killerCount >= 2 then return 1 end
	local charID = source:GetNWString("HS2_CharID", "")
	if charID == "" then return 1 end
	local copies = 0
	for _, survivor in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
		if HS2_WH_IsLiveSurvivor(survivor) and survivor:GetNWString("HS2_CharID", "") == charID then copies = copies + 1 end
	end
	return copies > 1 and math.max(0.5, 1 - 0.25 * (copies - 1)) or 1
end

-- откат/заряды слота (общие для сервера и клиента)
function HS2_KitCDLeft(ply, slot)
	return math.max(0, ply:GetNWFloat("HS2_KitCD" .. slot, 0) - CurTime())
end

--[[ r50: откуда взялся откат.
     1 — ждём с начала раунда (способность ещё ни разу не давали),
     2 — восстановление после использования.
     Раньше это был один таймер без пометки, и HUD не мог показать разницу. ]]
function HS2_KitCDKind(ply, slot)
	return ply:GetNWInt("HS2_KitCDKind" .. slot, 0)
end

function HS2_KitUsesLeft(ply, slot)
	return ply:GetNWInt("HS2_KitLeft" .. slot, -1)
end

function HS2_KitUsesMax(ply, slot)
	local kit = HS2_KitOf(ply)
	local s = kit and kit.slots and kit.slots[slot]
	local uses = tonumber(s and s.uses)
	return uses and uses >= 0 and uses or nil
end

function HS2_RunnerHealInfo(ply)
	local now = CurTime()
	local active = ply:GetNWFloat("HS2_RunnerHealActiveUntil", 0) > now
	local result = ply:GetNWFloat("HS2_RunnerHealResultUntil", 0) > now
	return active, math.floor(ply:GetNWFloat("HS2_RunnerHealed", 0) + 0.5),
		math.max(1, math.floor(ply:GetNWFloat("HS2_RunnerHealMax", 45) + 0.5)), result
end

-- r18: смена оружия блокируется и на СЕРВЕРЕ (раньше только клиентские бинды) — у персонажей с takeSlots
-- клавиши 1-3/колесо заняты умениями. Пропускаем: первое оружие (старого нет), выдачу самим сервером
-- (SelectWeapon ниже ставит флаг) и не-активный раунд.
hook.Add("PlayerSwitchWeapon", "HS2_KitSlots", function(ply, old, new)
	if not IsValid(old) or ply.HS2_KitAllowSwitch then return end
	if GetGlobalInt("HS2_State", 0) ~= 1 or not ply:Alive() then return end
	local kit = HS2_KitOf(ply)
	if kit and kit.takeSlots then return true end
end)

if SERVER then
	hook.Add("PlayerButtonDown","HS2_SurvivorAttackVolume",function(ply,button)
		if button~=IN_ATTACK or ply:Team()~=TEAM_HS_SURVIVOR then return end
		if HS2.GetState()~=HS2.State.ACTIVE or not (HS2_IsLivingParticipant and HS2_IsLivingParticipant(ply,ply:Team())) then return end
		if HS2_SendAttackVolume and HS2_MeleeVolume then HS2_SendAttackVolume(ply,HS2_MeleeVolume(ply),1) end
	end)

	local meta = FindMetaTable("Player")
	if meta and meta.SelectWeapon and not meta.HS2_KitOrigSelect then
		meta.HS2_KitOrigSelect = meta.SelectWeapon
		function meta:SelectWeapon(cls)
			self.HS2_KitAllowSwitch = true
			local ok, err = pcall(meta.HS2_KitOrigSelect, self, cls)
			self.HS2_KitAllowSwitch = nil
			if not ok then ErrorNoHalt(err) end
		end
	end
end

-- «готово / кд 1:23 / использовано / активно» для HUD
function HS2_KitState(ply, slot)
	if ply:GetNWFloat("HS2_KitAct" .. slot, 0) > CurTime() then return HS2_TR("активно", "active"), 2 end
	if HS2_KitUsesLeft(ply, slot) == 0 then return HS2_TR("использовано", "used"), 0 end
	local kit = HS2_KitOf(ply)
	local gate = kit and kit.State and kit.State[slot]
	local gt = gate and gate(ply)
	if isstring(gt) then return gt, 3 end
	local left = HS2_KitCDLeft(ply, slot)
	if left > 0 then return string.format(HS2_TR("кд %d:%02d", "cd %d:%02d"), math.floor(left / 60), math.floor(left % 60)), 0 end
	return HS2_TR("готово", "ready"), 1
end

-- r18: оглушённый киллер стоит и не использует способности; M1 остаётся доступен.
-- Ввод чистится на сервере и в предсказании клиента, поэтому после оглушения всё возвращается само.
hook.Add("StartCommand", "HS2_KitStun", function(ply, cmd)
	if not ply:Alive() or ply:GetNWFloat("HS2_StunUntil", 0) <= CurTime() then return end
	cmd:ClearMovement()
	cmd:SetButtons(bit.band(cmd:GetButtons(), IN_ATTACK))
end)

if SERVER then
	util.AddNetworkString("HS2_KitUse")
	util.AddNetworkString("HS2_KitShot")

	-- r19 (n): выстрел умения (1 пистолет Luck, 2 шокер Night-Guard) — отдача у стрелка, жест/вспышка/искры у всех
	function HS2_KitShot(p, kind, hit, pos)
		if not IsValid(p) then return end
		p:ViewPunch(Angle(kind == 1 and -4 or -2.5, math.Rand(-0.8, 0.8), 0))
		net.Start("HS2_KitShot")
		net.WriteEntity(p)
		net.WriteUInt(kind, 2)
		net.WriteBool(hit and true or false)
		net.WriteVector(pos or p:EyePos())
		net.Broadcast()
	end

	function HS2_KitAction(ply, kind, duration)
		if not IsValid(ply) or not isnumber(kind) then return end
		local now = CurTime()
		ply:SetNWInt("HS2_KitActionKind", math.floor(kind))
		ply:SetNWInt("HS2_KitActionLife", ply:GetNWInt("HS2_WHLife", 0))
		ply:SetNWFloat("HS2_KitActionStart", now)
		ply:SetNWFloat("HS2_KitActionUntil", now + math.max(0.1, tonumber(duration) or 0.5))
	end

	function HS2_KitStun(ply, sec, source)
		if not IsValid(ply) or sec <= 0 then return 0 end
		if HS2_BonShieldBlocks and HS2_BonShieldBlocks(ply, source) then return 0 end
		if IsValid(source) and ply:Team() == TEAM_HS_KILLER then sec = sec * HS2_ControlEffectScale(source) end
		local now = CurTime()
		ply:SetNWFloat("HS2_StunUntil", math.max(ply:GetNWFloat("HS2_StunUntil", 0), now + sec))
		if ply:Team() == TEAM_HS_KILLER and (HS2.RoundLockUntil or 0) > now then
			ply:SetNWFloat("HS2_IntroStunAbilityUntil", math.max(ply:GetNWFloat("HS2_IntroStunAbilityUntil", 0), HS2.RoundLockUntil))
		end
		return sec
	end

	-- размытие экрана + плавный сильный поворот камеры (клиент жертвы проигрывает по NW, длительность и угол
	-- задаёт сервер). k — сила 0..1, spin — градусов поворота
	function HS2_KitDisorient(ply, sec, k, spin, source)
		if not IsValid(ply) or sec <= 0 then return end
		if HS2_BonShieldBlocks and HS2_BonShieldBlocks(ply, source) then return end
		local now = CurTime()
		ply:SetNWFloat("HS2_BlurUntil", now + sec)
		ply:SetNWFloat("HS2_BlurLen", sec)
		ply:SetNWFloat("HS2_BlurK", math.Clamp(k or 1, 0, 1))
		if spin and math.abs(spin) > 1 then
			local dur = math.Clamp(0.5 + math.abs(spin) / 300, 0.5, 1.4)
			ply:SetNWFloat("HS2_SpinStart", now)
			ply:SetNWFloat("HS2_SpinUntil", now + dur)
			ply:SetNWFloat("HS2_SpinYaw", spin)
		end
	end

	function HS2_KitSetCD(ply, slot, sec)
		ply:SetNWFloat("HS2_KitCD" .. slot, CurTime() + math.max(0, sec or 0))
		ply:SetNWInt("HS2_KitCDKind" .. slot, (sec or 0) > 0 and 2 or 0)
	end

	local function CapKey(source)
		if IsValid(source) then
			if source:IsPlayer() and not source:IsBot() then return "p:" .. source:SteamID64() end
			return "e:" .. source:EntIndex()
		end
		return "kit"
	end

	local function RecomputeCap(ply)
		local now, best, bestUntil = CurTime(), nil, 0
		for key, e in pairs(ply.HS2_FxCaps or {}) do
			if e.untilT <= now then
				ply.HS2_FxCaps[key] = nil
			elseif not best or e.val < best then
				best, bestUntil = e.val, e.untilT
			end
		end
		if best then
			ply:SetNWFloat("HS2_FxCapU", best)
			ply:SetNWFloat("HS2_FxCapUntil", bestUntil)
		else
			ply:SetNWFloat("HS2_FxCapU", 0)
			ply:SetNWFloat("HS2_FxCapUntil", 0)
		end
	end

	local function ClearCaps(ply)
		for key in pairs(ply.HS2_FxCaps or {}) do
			timer.Remove("HS2_Cap_" .. ply:EntIndex() .. "_" .. util.CRC(key))
		end
		ply.HS2_FxCaps = nil
		ply:SetNWFloat("HS2_FxCapU", 0)
		ply:SetNWFloat("HS2_FxCapUntil", 0)
	end

	-- r18: временный эффект скорости: kind "set" (не меньше, юн/с), "mul" (множитель), "cap" (не больше, юн/с)
	function HS2_KitSpeedFx(ply, kind, val, sec, source)
		local K = ({ set = "HS2_FxSet", mul = "HS2_FxMul", cap = "HS2_FxCap" })[kind]
		if not K or not IsValid(ply) then return end
		if kind == "cap" and IsValid(source) and ply:Team() == TEAM_HS_KILLER then
			sec = (sec or 0) * HS2_ControlEffectScale(source)
		end
		if kind == "cap" then
			ply.HS2_FxCaps = ply.HS2_FxCaps or {}
			local key = CapKey(source)
			local timerName = "HS2_Cap_" .. ply:EntIndex() .. "_" .. util.CRC(key)
			if sec and sec > 0 then
				ply.HS2_FxCaps[key] = { val = val, untilT = CurTime() + sec }
				timer.Create(timerName, sec, 1, function() if IsValid(ply) then RecomputeCap(ply) end end)
			else
				ply.HS2_FxCaps[key] = nil
				timer.Remove(timerName)
			end
			RecomputeCap(ply)
			return
		end
		ply:SetNWFloat(K .. (kind == "mul" and "" or "U"), val)
		ply:SetNWFloat(K .. "Until", (sec and sec > 0) and CurTime() + sec or 0)
	end

	function HS2_KitGaitFx(ply, walkKmh, runKmh, sec)
		if not IsValid(ply) or not sec or sec <= 0 then return end
		walkKmh = math.max(0, tonumber(walkKmh) or 0)
		runKmh = math.max(walkKmh, tonumber(runKmh) or walkKmh)
		ply:SetNWFloat("HS2_GaitFxWalkU", HS2_KmhToU(walkKmh))
		ply:SetNWFloat("HS2_GaitFxRunU", HS2_KmhToU(runKmh))
		ply:SetNWFloat("HS2_GaitFxUntil", CurTime() + sec)
	end

	function HS2_KitGaitClear(ply)
		if not IsValid(ply) then return end
		ply:SetNWFloat("HS2_GaitFxWalkU", 0)
		ply:SetNWFloat("HS2_GaitFxRunU", 0)
		ply:SetNWFloat("HS2_GaitFxUntil", 0)
	end

	function HS2_KitClearFx(ply)
		ClearCaps(ply)
		HS2_KitGaitClear(ply)
		ply:SetNWInt("HS2_KitActionKind", 0)
		ply:SetNWFloat("HS2_KitActionStart", 0)
		ply:SetNWFloat("HS2_KitActionUntil", 0)
		for _, k in ipairs({ "HS2_FxSetUntil", "HS2_FxMulUntil", "HS2_FxCapUntil", "HS2_StunUntil", "HS2_BlurUntil", "HS2_SpinUntil", "HS2_BlindUntil", "HS2_IntroStunAbilityUntil", "HS2_NGTetherAbilityUntil" }) do
			ply:SetNWFloat(k, 0)
		end
	end

	function HS2_KitSetActive(ply, slot, sec)
		ply:SetNWFloat("HS2_KitAct" .. slot, sec and sec > 0 and CurTime() + sec or 0)
	end

	local function Clear(ply)
		for n = 1, 6 do
			ply:SetNWFloat("HS2_KitCD" .. n, 0)
			ply:SetNWInt("HS2_KitLeft" .. n, -1)
			ply:SetNWFloat("HS2_KitAct" .. n, 0)
			ply:SetNWInt("HS2_KitCDKind" .. n, 0)
		end
	end

	-- вызывается из HS2.SetSurvivor/SetKiller (init.lua) после выбора персонажа
	hook.Add("HS2_CharApplied", "HS2_Kit", function(ply, char)
		ply:SetNWString("HS2_CharID", char and char.id or "")
		local kit = char and HS2_KITS[char.id]
		local active = HS2.GetState() == HS2.State.ACTIVE
		if not kit or not active then
			ply.HS2_KitRound = nil
			Clear(ply)
			return
		end
		-- повторное применение того же персонажа в том же раунде откаты не сбрасывает
		local kitKey = tostring(HS2.RoundStartTime) .. ":" .. ply:GetNWString("HS2_CharID", "")
		if ply.HS2_KitRound == kitKey then return end
		ply.HS2_KitRound = kitKey
		Clear(ply)
		for n, s in pairs(kit.slots or {}) do
			local cd0 = isfunction(s.cd0) and s.cd0() or tonumber(s.cd0) or 0
			ply:SetNWFloat("HS2_KitCD" .. n, HS2.RoundStartTime + cd0)
			ply:SetNWInt("HS2_KitCDKind" .. n, cd0 > 0 and 1 or 0)
			ply:SetNWInt("HS2_KitLeft" .. n, s.uses or -1)
		end
		if kit.OnRound then kit.OnRound(ply) end
	end)

	hook.Add("HS2_RoundEnd", "HS2_Kit", function()
		for _, kit in pairs(HS2_KITS) do
			if kit.OnRoundEnd then kit.OnRoundEnd() end
		end
		for _, ply in ipairs(player.GetAll()) do
			ply.HS2_KitRound = nil
			ply.HS2_KitGodUntil = nil
			ply.HS2_RunnerShoveProtectUntil = nil
			ply:SetNWFloat("HS2_RunnerShoveProtectUntil", 0)
			ply:SetNW2Float("HK.GrabImmuneUntil", 0)
			Clear(ply)
			HS2_KitClearFx(ply)
		end
	end)

	--[[ r19: НАГРАДЫ ВЫЖИВШИМ за отметку киллера / попадание / помощь (монеты профиля, всплывашка справа).
	     kind: "mark" | "hit" | "help". key — защита от фарма (одно событие с тем же key не чаще hs2_reward_mark_cd сек
	     для mark и 3 сек для остальных). Лимит на игрока за раунд — hs2_reward_cap. ]]
	local REW = { mark = { cv = "hs2_reward_mark", d = 15, ru = "отметил киллера", en = "marked a killer" },
		hit = { cv = "hs2_reward_hit", d = 25, ru = "попадание по киллеру", en = "hit a killer" },
		help = { cv = "hs2_reward_help", d = 40, ru = "помог союзнику", en = "helped an ally" } }
	function HS2_KitReward(ply, kind, key, ru, en)
		local r = REW[kind]
		if not r or not IsValid(ply) or not ply:IsPlayer() or ply:Team() ~= TEAM_HS_SURVIVOR then return end
		if HS2.GetState() ~= HS2.State.ACTIVE or not HS2.GetProfile then return end
		if ply.HS2_RewRound ~= HS2.RoundStartTime then
			ply.HS2_RewRound, ply.HS2_RewGot, ply.HS2_RewKeys = HS2.RoundStartTime, 0, {}
		end
		local now = CurTime()
		local k = kind .. ":" .. tostring(key or "")
		local gap = kind == "mark" and HS2_CVN("hs2_reward_mark_cd", 20) or 3
		if (ply.HS2_RewKeys[k] or -1e9) + gap > now then return end
		ply.HS2_RewKeys[k] = now
		local amt = math.floor(HS2_CVN(r.cv, r.d))
		local cap = math.floor(HS2_CVN("hs2_reward_cap", 150))
		if cap > 0 then amt = math.min(amt, cap - ply.HS2_RewGot) end
		if amt <= 0 then return end
		ply.HS2_RewGot = ply.HS2_RewGot + amt
		local p = HS2.GetProfile(ply)
		p.money = (p.money or 0) + amt
		HS2.SaveProfile(ply)
		HS2.SyncNW(ply)
		net.Start("HS2_Reward")
		net.WriteTable({ { text = HS2_T(ply, "reward_money", amt) .. " — " .. HS2_TR(ply, ru or r.ru, en or r.en), r = 255, g = 215, b = 0 } })
		net.Send(ply)
	end

	net.Receive("HS2_KitUse", function(_, ply)
		local slot = net.ReadUInt(3)
		local arg = net.ReadEntity()
		if not IsValid(ply) or (ply.HS2_KitNext or 0) > CurTime() then return end
		ply.HS2_KitNext = CurTime() + 0.3

		local kit = HS2_KitOf(ply)
		local s = kit and kit.slots and kit.slots[slot]
		local use = kit and kit.Use and kit.Use[slot]
		if not s or not use then return end
		if HS2.GetState() ~= HS2.State.ACTIVE or not (HS2_IsLivingParticipant and HS2_IsLivingParticipant(ply, ply:Team())) then return end
		if HS2_IsStunned and HS2_IsStunned(ply) then return end
		if HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(ply) then return end
		if (ply.HS2_NoAbilityUntil or 0) > CurTime() then return end
		if (HS2.RoundLockUntil or 0) > CurTime() then return end

		local function Say(ru, en) if HS2_Toast then HS2_Toast(ply, HS2_TR(ply, ru, en), 0) else ply:PrintMessage(HUD_PRINTCENTER, HS2_TR(ply, ru, en)) end end
		if HS2_KitUsesLeft(ply, slot) == 0 then Say("Уже использовано в этом раунде", "Already used this round") return end
		local left = HS2_KitCDLeft(ply, slot)
		if left > 0 then Say(string.format("Ещё не готово: %d сек", math.ceil(left)), string.format("Not ready: %d s", math.ceil(left))) return end

		local ok, a, b = use(ply, arg)
		if not ok then
			if isstring(a) then Say(a, b or a) end
			return
		end
		if HS2_SendAttackVolume then
			local custom=s.hitbox
			if custom==nil and kit.Hitbox then custom=kit.Hitbox end
			local volume
			if isfunction(custom) then volume=custom(ply,arg) elseif istable(custom) then volume=custom end
			if custom==nil and HS2_MeleeVolume then volume=HS2_MeleeVolume(ply) end
			if volume then HS2_SendAttackVolume(ply,volume,1) end
		end
		local n = HS2_KitUsesLeft(ply, slot)
		if n > 0 then ply:SetNWInt("HS2_KitLeft" .. slot, n - 1) end
		if isnumber(a) then HS2_KitSetCD(ply, slot, a) end
	end)

	-- Оглушение, интро-лок и провод блокируют способности через HS2_KillerAbilityBlocked; M1 остаётся оригинальной атакой пака.

	-- короткая неуязвимость после возрождения/телепорта набора (HS2_KitGodUntil)
	hook.Add("EntityTakeDamage", "HS2_KitGod", function(target)
		if target:IsPlayer() and (target.HS2_KitGodUntil or 0) > CurTime() then return true end
	end)
	hook.Add("HS2_PreKill", "HS2_KitGod", function(ply)
		if (ply.HS2_KitGodUntil or 0) > CurTime() then return true end
	end)
end

if CLIENT then
-- КЛИЕНТ: размытие и поворот камеры (HS2_KitDisorient)
hook.Add("RenderScreenspaceEffects", "HS2_KitBlur", function()
	local me = LocalPlayer()
	if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(me) then return end
	local left = me:GetNWFloat("HS2_BlurUntil", 0) - CurTime()
	if left <= 0 then return end
	local k = me:GetNWFloat("HS2_BlurK", 1) * math.Clamp(left / math.min(1, me:GetNWFloat("HS2_BlurLen", 1)), 0, 1)
	DrawMotionBlur(0.12, 0.85 * k, 0.01)
	DrawColorModify({ ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0, ["$pp_colour_brightness"] = 0,
		["$pp_colour_contrast"] = 1 - 0.15 * k, ["$pp_colour_colour"] = 1 - 0.5 * k, ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0 })
end)

local spinDone, spinKey = 0, 0
local function Ease(f) f = math.Clamp(f, 0, 1) return f * f * (3 - 2 * f) end
hook.Add("CreateMove", "HS2_KitSpin", function(cmd)
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() then return end
	local st, en = me:GetNWFloat("HS2_SpinStart", 0), me:GetNWFloat("HS2_SpinUntil", 0)
	if st ~= spinKey then spinKey, spinDone = st, 0 end
	if en <= st or spinDone >= 1 then return end
	local f = Ease((CurTime() - st) / (en - st))
	local d = f - spinDone
	if d <= 0 then return end
	spinDone = f
	local yaw = me:GetNWFloat("HS2_SpinYaw", 0)
	local a = cmd:GetViewAngles()
	a.y = a.y + yaw * d
	a.p = math.Clamp(a.p + math.sin(f * math.pi * 2) * math.abs(yaw) * d * 0.15, -89, 89)
	cmd:SetViewAngles(a)
end)

-- КЛИЕНТ: клавиши слотов -> умения
local SLOT_KEYS = { [1] = KEY_1, [2] = KEY_2, [3] = KEY_3, [4] = KEY_4, [5] = KEY_5, [6] = KEY_6 }

function HS2_KitSend(slot, ent)
	net.Start("HS2_KitUse")
	net.WriteUInt(slot, 3)
	net.WriteEntity(IsValid(ent) and ent or NULL)
	net.SendToServer()
end

local function HS2_KitKeyPress(ply, btn)
	if not IsFirstTimePredicted() or ply ~= LocalPlayer() then return end
	if gui.IsConsoleVisible() or gui.IsGameUIVisible() or IsValid(vgui.GetKeyboardFocus()) then return end
	local kit = HS2_KitOf(ply)
	if not kit or not ply:Alive() then return end
	for n, s in pairs(kit.slots or {}) do
		if s.bind and HS2_KeyHit(ply, btn, s.bind) then
			if HS2_BtnOnce and not HS2_BtnOnce("kit" .. n, 0.3) then return end
			if kit.Press and kit.Press[n] then
				kit.Press[n](ply)
			else
				HS2_KitSend(n)
			end
			return
		end
	end
end

hook.Add("PlayerButtonDown", "HS2_KitKeys", HS2_KitKeyPress)

-- клавиши 1-6/колесо не листают оружие: их заняли умения
-- r20: глушим только те slotN, под которые в наборе РЕАЛЬНО есть слот. Иначе набор
-- без slots (Michael Myers: takeSlots = true, слотов нет) съедал 1-6 «в никуда»,
-- и казни 1-4 в паке Майерса не получали нажатие.
hook.Add("PlayerBindPress", "HS2_KitSlots", function(ply, bind, pressed)
	local kit = HS2_KitOf(ply)
	if not kit or not kit.takeSlots or not ply:Alive() then return end
	local n = tonumber(string.match(bind, "^slot(%d)$"))
	if n then
		if kit.slots and kit.slots[n] then return true end
		local physicalKey = SLOT_KEYS[n]
		if physicalKey then
			for _, s in pairs(kit.slots or {}) do
				if s.bind and HS2_KeyFor(ply, s.bind) == physicalKey then return true end
			end
		end
	end
	if string.sub(bind, 1, 4) == "slot" or bind == "invnext" or bind == "invprev" or bind == "lastinv" then
		return true
	end
end)

local ACTION_ACTIVITY = {
	[1] = ACT_HL2MP_GESTURE_RELOAD or ACT_HL2MP_GESTURE_RANGE_ATTACK_PISTOL,
	[2] = ACT_GMOD_GESTURE_ITEM_PLACE or ACT_HL2MP_GESTURE_RELOAD,
	[3] = ACT_GMOD_GESTURE_ITEM_DROP or ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE2,
	[4] = ACT_GMOD_GESTURE_ITEM_PLACE or ACT_HL2MP_GESTURE_RELOAD,
	[5] = ACT_HL2MP_GESTURE_RELOAD,
	[6] = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST or ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE2,
	[7] = ACT_HL2MP_GESTURE_RELOAD,
	[8] = ACT_GMOD_GESTURE_ITEM_DROP or ACT_HL2MP_GESTURE_RELOAD,
	[9] = ACT_GMOD_GESTURE_ITEM_PLACE or ACT_HL2MP_GESTURE_RELOAD,
	[10] = ACT_HL2MP_GESTURE_RELOAD,
	[11] = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST or ACT_HL2MP_GESTURE_RELOAD,
	[12] = ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST or ACT_HL2MP_GESTURE_RELOAD,
}
local actionModels, actionStates, actionSeen = {}, setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local actionGlow = Material("sprites/light_glow02_add")

local function ActionModel(key, path, fallback)
	local source = not actionModels[key .. "_failed"] and util.IsValidModel(path) and path
		or (fallback and not actionModels[key .. "_failed"] and util.IsValidModel(fallback) and fallback or nil)
	if not source then return nil end
	local m = actionModels[key]
	if IsValid(m) and m.HS2_ModelPath == source then return m end
	if IsValid(m) then m:Remove() end
	m = ClientsideModel(source, RENDERGROUP_OPAQUE)
	if not IsValid(m) and fallback and source ~= fallback then
		actionModels[key .. "_failed"] = true
		source = fallback
		m = ClientsideModel(source, RENDERGROUP_OPAQUE)
	end
	if not IsValid(m) then return nil end
	m:SetNoDraw(true)
	m.HS2_ModelPath = source
	actionModels[key] = m
	return m
end

local function DrawKitAction(ply)
	local kind = ply:GetNWInt("HS2_KitActionKind", 0)
	local start = ply:GetNWFloat("HS2_KitActionStart", 0)
	local untilT = ply:GetNWFloat("HS2_KitActionUntil", 0)
	local t = CurTime()
	if kind < 1 or untilT <= t or ply:GetNWInt("HS2_KitActionLife", 0) ~= ply:GetNWInt("HS2_WHLife", 0) then return end
	local elapsed = t - start
	local src = HS2_AccEnt and HS2_AccEnt(ply) or ply
	local rb = src:LookupBone("ValveBiped.Bip01_R_Hand")
	local pos = rb and src:GetBonePosition(rb)
	local id = ply:GetNWString("HS2_CharID", "")
	local modelKey, modelPath, fallback, scale
	if kind == 2 and id == "survivor_trapper" then
		modelKey, modelPath, fallback, scale = "wire", "models/props/de_prodigy/spoolwire.mdl", nil, 0.55
	elseif kind == 3 and id == "survivor_trapper" then
		modelKey, modelPath, scale = "mine", "models/props_combine/combine_mine01.mdl", 0.7
	elseif kind == 4 and id == "survivor_default" then
		modelKey, modelPath, fallback, scale = "soda", "models/halloween/environment/sm_beanscan_01a.mdl", "models/props/cs_militia/bottle01.mdl", 0.65
	elseif kind == 9 and id == "survivor_nightguard" then
		modelKey, modelPath, fallback, scale = "camera", "models/props/cs_assault/camera.mdl", "models/props_combine/combine_camera_01.mdl", 0.7
	end
	if kind == 5 and id == "survivor_angel" then
		local f = HS2_AccFrame and HS2_AccFrame(ply)
		if f and f.chest then
			local a = math.Clamp(1 - elapsed / 0.9, 0, 1)
			render.SetMaterial(actionGlow)
			render.DrawSprite(f.chest + f.fwd * 9 * f.s, (26 + elapsed * 18) * f.s, (34 + elapsed * 18) * f.s,
				Color(255, 225, 140, 180 * a))
		end
		return
	end
	if kind == 6 and id == "survivor_default" and pos then
		local a = math.Clamp(1 - elapsed / 0.45, 0, 1)
		render.SetMaterial(actionGlow)
		render.DrawSprite(pos, 16 + elapsed * 30, 16 + elapsed * 30, Color(255, 130, 150, 190 * a))
		return
	end
	if kind == 7 and id == "survivor_default" then
		local f = HS2_AccFrame and HS2_AccFrame(ply)
		if f and f.chest then
			local a = math.Clamp(1 - elapsed / 2, 0, 1) * (0.65 + math.sin(elapsed * 8) * 0.2)
			render.SetMaterial(actionGlow)
			render.DrawSprite(f.chest, 24 * f.s, 30 * f.s, Color(140, 235, 170, 150 * a))
		end
		return
	end
	if kind == 8 and id == "survivor_luck" and pos then
		local a = math.Clamp(1 - elapsed / 0.75, 0, 1)
		render.SetMaterial(actionGlow)
		render.DrawSprite(pos, 12 + elapsed * 16, 12 + elapsed * 16, Color(255, 210, 90, 210 * a))
		return
	end
	if kind == 10 and id == "survivor_angel" then
		local f = HS2_AccFrame and HS2_AccFrame(ply)
		if f and f.chest then
			local a = math.Clamp(1 - elapsed / 1.1, 0, 1)
			render.SetMaterial(actionGlow)
			render.DrawSprite(f.chest + f.fwd * 5 * f.s, (28 + elapsed * 20) * f.s, (36 + elapsed * 20) * f.s,
				Color(255, 235, 180, 190 * a))
		end
		return
	end
	if kind == 11 and id == "survivor_luck" then
		local f = HS2_AccFrame and HS2_AccFrame(ply)
		if f and f.chest then
			local a = math.Clamp(1 - elapsed / 1.2, 0, 1)
			render.SetMaterial(actionGlow)
			render.DrawSprite(f.chest, (22 + elapsed * 18) * f.s, (28 + elapsed * 18) * f.s,
				Color(255, 200, 70, 180 * a))
		end
		return
	end
	if kind == 12 and id == "survivor_default" then
		local f = HS2_AccFrame and HS2_AccFrame(ply)
		if f and f.chest then
			local a = math.Clamp(1 - elapsed / 3.5, 0, 1)
			local pulse = 0.75 + math.sin(elapsed * 10) * 0.25
			render.SetMaterial(actionGlow)
			render.DrawSprite(f.chest, (30 + elapsed * 4) * f.s, (38 + elapsed * 4) * f.s,
				Color(255, 90, 70, 170 * a * pulse))
		end
		return
	end
	if not modelPath or not pos then return end
	if (kind == 2 and elapsed > 0.75) or (kind == 3 and elapsed > 0.5) then return end
	local m = ActionModel(modelKey, modelPath, fallback)
	if not IsValid(m) then return end
	local f = HS2_AccFrame and HS2_AccFrame(ply)
	local s = f and f.s or 1
	local ang = ply:EyeAngles()
	if kind == 4 then
		if elapsed < 2.25 then
			local mouth = ply:EyePos() - ang:Forward() * 3
			if f and f.face then mouth = f.face - f.up * 2 * f.s end
			local k = math.Clamp(elapsed / 0.45, 0, 1)
			k = k * k * (3 - 2 * k)
			pos = LerpVector(k, pos, mouth)
			ang = Angle(65, ang.y, 20)
			ang:RotateAroundAxis(ang:Forward(), elapsed * 90)
		else
			local state = actionStates[ply]
			if not state or state.start ~= start then
				state = { start = start, throwPos = pos, throwAng = ang }
				actionStates[ply] = state
			end
			local e = elapsed - 2.25
			if e > 0.75 then return end
			local dir = ply:GetAimVector()
			dir.z = math.max(dir.z, 0.15)
			dir:Normalize()
			pos = state.throwPos + dir * (150 * e) + Vector(0, 0, 120 * e - 180 * e * e)
			ang = state.throwAng
			ang:RotateAroundAxis(ang:Forward(), e * 720)
		end
	else
		ang = Angle(ang.p, ang.y, 0)
	end
	m:SetRenderOrigin(pos)
	m:SetRenderAngles(ang)
	m:SetModelScale(math.Clamp(s * scale, 0.35, 1.5), 0)
	m:SetupBones()
	m:DrawModel()
end

hook.Add("PrePlayerDraw", "HS2_KitActionGesture", function(ply)
	local kind = ply:GetNWInt("HS2_KitActionKind", 0)
	local start = ply:GetNWFloat("HS2_KitActionStart", 0)
	if kind < 1 or not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply)
		or ply:GetNWInt("HS2_KitActionLife", 0) ~= ply:GetNWInt("HS2_WHLife", 0)
		or ply:GetNWFloat("HS2_KitActionUntil", 0) <= CurTime() then
		actionSeen[ply] = nil
		return
	end
	if actionSeen[ply] == start then return end
	actionSeen[ply] = start
	local activity = ACTION_ACTIVITY[kind]
	if isnumber(activity) then ply:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, activity, true) end
end)

hook.Add("PostPlayerDraw", "HS2_KitDraw", function(ply)
	if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply) or ply:GetNoDraw() then return end
	local mimicID = ply:GetNWString("HS2_OniMimicChar", "")
	if mimicID ~= "" then
		local mimicKit = HS2_KITS[mimicID]
		if mimicKit and mimicKit.Draw then mimicKit.Draw(ply, true) end
		return
	end
	local kit = HS2_KitOf(ply)
	if kit and kit.Draw then kit.Draw(ply) end
	DrawKitAction(ply)
end)

-- r19: аксессуар на игроке, который сейчас рисуется клоном эмоции (hs2_emotes.lua), — вызывает сама эмоция
function HS2_KitDrawFor(ply)
	if not IsValid(ply) or not ply:Alive() then return end
	local kit = HS2_KitOf(ply)
	if kit and kit.Draw then kit.Draw(ply) end
end

--[[ r19: ОПОРНЫЕ ТОЧКИ АКСЕССУАРОВ — по костям и хитбоксам самой модели (любая модель игрока, любой масштаб).
     HS2_AccEnt(ent) — чьи кости брать (во время AM4-эмоции это клон-танцор, иначе сам игрок/превью).
     HS2_AccFrame(ent) -> {
       fwd, right, up — оси корпуса (по плечам и позвоночнику, поворачиваются вместе с анимацией);
       head    — верх головы (поверхность хитбокса головы), face — точка перед лицом;
       chest   — поверхность груди спереди, back — поверхность спины сзади;
       s       — масштаб модели (ширина плеч / эталон 14 ед. × ModelScale), 0.7..1.5 }
     Если у модели нет хитбоксов/костей ValveBiped — разумные значения от позиции. Кэш — 1 кадр. ]]
function HS2_AccEnt(ent)
	if IsValid(ent) and ent:IsPlayer() and IsValid(ent.HS2_EmC) and ent.HS2_EmDrawing then return ent.HS2_EmC end
	return ent
end

local HB_CACHE = {}
local function HitboxOf(ent, bone)
	local key = (ent:GetModel() or "") .. "#" .. bone
	local v = HB_CACHE[key]
	if v ~= nil then return v or nil end
	local set = ent:GetHitboxSet() or 0
	local found = false
	for i = 0, (ent:GetHitBoxCount(set) or 0) - 1 do
		if ent:GetHitBoxBone(i, set) == bone then
			local mn, mx = ent:GetHitBoxBounds(i, set)
			if mn and mx then found = { mn, mx } break end
		end
	end
	HB_CACHE[key] = found
	return found or nil
end

-- точка поверхности хитбокса кости в направлении dir (опорная точка OBB); nil — нет хитбокса
local function Support(ent, bone, dir)
	if not bone then return nil end
	local hb = HitboxOf(ent, bone)
	local m = ent:GetBoneMatrix(bone)
	if not hb or not m then return nil end
	local mn, mx = hb[1], hb[2]
	local c = m * ((mn + mx) * 0.5)
	local best = 0
	for i = 0, 7 do
		local corner = Vector(bit.band(i, 1) > 0 and mx.x or mn.x, bit.band(i, 2) > 0 and mx.y or mn.y, bit.band(i, 4) > 0 and mx.z or mn.z)
		local d = (m * corner - c):Dot(dir)
		if d > best then best = d end
	end
	return c + dir * best, c
end

local function BonePos(ent, name)
	local b = ent:LookupBone(name)
	if not b then return nil, nil end
	local m = ent:GetBoneMatrix(b)
	return m and m:GetTranslation() or ent:GetBonePosition(b), b
end

local FRAMES = {}
function HS2_AccFrame(src)
	local ent = HS2_AccEnt(src)
	if not IsValid(ent) then return nil end
	local fn = FrameNumber()
	local f = FRAMES[ent]
	if f and f.fn == fn then return f end
	f = { fn = fn }
	FRAMES[ent] = f

	local base = ent:GetPos()
	local ra = ent.GetRenderAngles and ent:GetRenderAngles() or ent:GetAngles()
	local yawA = Angle(0, (ra or ent:GetAngles()).y, 0)
	local hp, hb = BonePos(ent, "ValveBiped.Bip01_Head1")
	local sp, sb = BonePos(ent, "ValveBiped.Bip01_Spine2")
	local s4, s4b = BonePos(ent, "ValveBiped.Bip01_Spine4")
	local np = BonePos(ent, "ValveBiped.Bip01_Neck1")
	local lp = BonePos(ent, "ValveBiped.Bip01_L_UpperArm")
	local rp = BonePos(ent, "ValveBiped.Bip01_R_UpperArm")

	local right, up = yawA:Right(), Vector(0, 0, 1)
	local shoulder = 14
	if lp and rp then
		local d = rp - lp
		shoulder = d:Length()
		if shoulder > 1 then right = d / shoulder end
	end
	if np and sp then
		local d = np - sp
		if d:LengthSqr() > 1 then up = d:GetNormalized() end
	end
	local fwd = up:Cross(right)
	if fwd:LengthSqr() < 0.01 then fwd = yawA:Forward() end
	fwd:Normalize()
	right = fwd:Cross(up)
	right:Normalize()
	f.fwd, f.right, f.up = fwd, right, up

	local ms = ent.GetModelScale and ent:GetModelScale() or 1
	f.s = math.Clamp(shoulder / 14, 0.7 * ms, 1.5 * ms)

	-- голова: верх и лицо по хитбоксу (у «голов» без хитбокса — от кости)
	local headUp = up
	if hp and np then
		local d = hp - np
		if d:LengthSqr() > 1 then headUp = (d:GetNormalized() + up):GetNormalized() end
	end
	hp = hp or (ent.EyePos and ent:EyePos()) or (base + Vector(0, 0, 64))
	f.head = Support(ent, hb, headUp) or (hp + headUp * 7 * f.s)
	f.face = Support(ent, hb, fwd) or (hp + fwd * 5 * f.s)
	f.headUp, f.headPos = headUp, hp

	-- грудь/спина: хитбокс Spine2 (или Spine4), иначе кость + отступ
	local cb = (sb and HitboxOf(ent, sb)) and sb or s4b or sb
	local cp = sp or s4 or (base + Vector(0, 0, 50))
	f.chest = Support(ent, cb, fwd) or (cp + fwd * 7 * f.s)
	f.back = Support(ent, cb, -fwd) or (cp - fwd * 6 * f.s)
	f.chestPos = cp
	return f
end

function HS2_AccFrameFor(src, id)
	local base = HS2_AccFrame(src)
	local ent = HS2_AccEnt(src)
	if not base or not IsValid(ent) then return nil end

	local settingsEnt = IsValid(src) and src:IsPlayer() and src or ent
	local prefix = "HS2_AFX_" .. id
	if not settingsEnt:GetNW2Bool(prefix .. "_visible", true) then return nil end

	local f = {}
	for key, value in pairs(base) do
		f[key] = isvector(value) and Vector(value) or value
	end

	local scale = math.Clamp(settingsEnt:GetNW2Float(prefix .. "_scale", 1), 0.5, 2)
	local offset = f.right * math.Clamp(settingsEnt:GetNW2Float(prefix .. "_x", 0), -12, 12)
		+ f.up * math.Clamp(settingsEnt:GetNW2Float(prefix .. "_y", 0), -12, 12)
		+ f.fwd * math.Clamp(settingsEnt:GetNW2Float(prefix .. "_z", 0), -12, 12)
	f.s = f.s * scale
	for _, field in ipairs({ "head", "face", "chest", "back", "headPos", "chestPos" }) do
		if f[field] then f[field] = f[field] + offset end
	end
	return f
end

-- угол для cam.Start3D2D: плоскость лицом по dir (x экрана — вправо, y — вниз по up)
function HS2_AccPlane(f, dir)
	local a = dir:AngleEx(f.up)
	a:RotateAroundAxis(a:Up(), 90)
	a:RotateAroundAxis(a:Forward(), 90)
	return a
end

timer.Create("HS2_AccFrameGC", 10, 0, function()
	for e in pairs(FRAMES) do if not IsValid(e) then FRAMES[e] = nil end end
end)

--[[ r19 (n): ВИДИМЫЙ ВЫСТРЕЛ (пистолет Luck, шокер Night-Guard)
     Стрелок от первого лица: поднятый в руке пистолет/шокер внизу справа (подъём при прицеле), отдача,
     вспышка у ствола, маркер попадания в центре («ПОПАЛ» / «МИМО»). Остальные (и стрелок от третьего лица):
     жест выстрела от бедра, вспышка и свет у руки, искры в точке попадания. Трассер/провод и звук — как раньше. ]]
local SHOT_MODELS = {
	[1] = "models/weapons/v_thanezdeagle2.mdl",
	[2] = "models/realistic_police/taser/c_taser.mdl",
}
local SHOT_FALLBACK = "models/weapons/c_pistol.mdl"
local SHOT = { gun = nil, model = nil, kind = nil, w = 0, last = nil, marker = nil, failedModels = {} }
local flashMat = Material("effects/muzzleflash1")
local glowMat = Material("sprites/light_glow02_add")
local tpFlash = {}
local SHOT_COL = { [1] = Color(255, 214, 120), [2] = Color(150, 200, 255) }

local function PlayShotAnim(model, activity)
	local sequence = model:SelectWeightedSequence(activity)
	if not isnumber(sequence) or sequence < 0 then return false end

	model:ResetSequence(sequence)
	model:SetCycle(0)
	model:SetPlaybackRate(1)

	return model:SequenceDuration(sequence)
end

local function ShotAiming(me)
	local t = CurTime()
	if me:GetNWFloat("HS2_LuckGunUntil", 0) > t then return 1 end
	if me:GetNWFloat("HS2_NGAimUntil", 0) > t then return 2 end
end

-- постоянное оружие персонажа (Pack 1): Luck — Desert Eagle, Night-Guard — шокер
local function KitShotKindFor(me)
	local id = me:GetNWString("HS2_CharID", "")
	if id == "survivor_luck" then return 1 end
	if id == "survivor_nightguard" then return 2 end
	return nil
end

-- прячем дефолтный пистолет: у Luck/Night-Guard своё оружие из Pack 1 (рисуется ниже)
hook.Add("PreDrawViewModel", "HS2_KitHideDefaultVM", function(vm, ply)
	if IsValid(ply) and ply == LocalPlayer() and KitShotKindFor(ply) then return true end
end)

local function FirstPerson(me)
	if HS2_TP and HS2_TP.active then return false end
	return GetViewEntity() == me and not me:ShouldDrawLocalPlayer()
end

net.Receive("HS2_KitShot", function()
	local p = net.ReadEntity()
	local kind = net.ReadUInt(2)
	local hit = net.ReadBool()
	local pos = net.ReadVector()
	if not HS2_WH_RoundActive() or not HS2_WH_IsLiveSurvivor(p) then return end
	local t = CurTime()
	-- жест выстрела (видят все; у стрелка — в виде от третьего лица)
	p:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, ACT_HL2MP_GESTURE_RANGE_ATTACK_PISTOL, true)
	tpFlash[#tpFlash + 1] = { p = p, kind = kind, t0 = t, life = p:GetNWInt("HS2_WHLife", 0) }
	-- искры в точке попадания
	local ed = EffectData()
	ed:SetOrigin(pos)
	ed:SetNormal((p:EyePos() - pos):GetNormalized())
	ed:SetMagnitude(hit and 2 or 1)
	ed:SetScale(1)
	ed:SetRadius(hit and 4 or 2)
	util.Effect(hit and (kind == 1 and "ManhackSparks" or "StunstickImpact") or "MetalSpark", ed)
	if p == LocalPlayer() then
		SHOT.last = { t0 = t, kind = kind }
		SHOT.marker = { t0 = t, hit = hit, kind = kind }
		SHOT.animShotAt = nil
		if hit then surface.PlaySound("buttons/button17.wav") end
	end
end)

-- пистолет/шокер у камеры (рисуем поверх мира, плоско и без освещения карты — в стиле HUD)
hook.Add("HUDPaintBackground", "HS2_KitShotFP", function()
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() then return end
	local t = CurTime()
	local aim = ShotAiming(me)
	local last = SHOT.last
	local since = last and (t - last.t0) or 99
	local baseKind = KitShotKindFor(me)
	local kind = aim or (since < 0.45 and last.kind) or baseKind
	if not kind then
		SHOT.w = 0
		SHOT.kind = nil
		return
	end
	if not FirstPerson(me) then SHOT.w = 0 return end
	-- при прицеле — подъём к центру, без прицела — оружие на бедре (видно всегда)
	SHOT.w = Lerp(math.min(1, FrameTime() * 10), SHOT.w, aim and 1 or 0.5)

	local preferredModel = SHOT_MODELS[kind]
	local modelPath = not SHOT.failedModels[preferredModel] and util.IsValidModel(preferredModel) and preferredModel
		or (util.IsValidModel(SHOT_FALLBACK) and SHOT_FALLBACK or nil)
	if not modelPath then return end

	if SHOT.model ~= modelPath or not IsValid(SHOT.gun) then
		if IsValid(SHOT.gun) then SHOT.gun:Remove() end
		SHOT.gun = ClientsideModel(modelPath, RENDERGROUP_OPAQUE)
		if not IsValid(SHOT.gun) and modelPath ~= SHOT_FALLBACK and util.IsValidModel(SHOT_FALLBACK) then
			SHOT.failedModels[modelPath] = true
			modelPath = SHOT_FALLBACK
			SHOT.gun = ClientsideModel(modelPath, RENDERGROUP_OPAQUE)
		end
		if not IsValid(SHOT.gun) then return end
		SHOT.gun:SetModelScale(1.15, 0) -- keep the weapon proportionate in the custom viewmodel pass
		SHOT.gun:SetNoDraw(true)
		SHOT.model = modelPath
		SHOT.kind = kind
		SHOT.animShotAt = nil
		SHOT.animActivity = ACT_VM_DRAW
		SHOT.animEnd = t + (PlayShotAnim(SHOT.gun, ACT_VM_DRAW) or 0)
	elseif SHOT.kind ~= kind then
		SHOT.kind = kind
		SHOT.animShotAt = nil
		SHOT.animActivity = ACT_VM_DRAW
		SHOT.animEnd = t + (PlayShotAnim(SHOT.gun, ACT_VM_DRAW) or 0)
	end

	if last and last.kind == kind and SHOT.animShotAt ~= last.t0 then
		SHOT.animShotAt = last.t0
		SHOT.animActivity = ACT_VM_PRIMARYATTACK
		SHOT.animEnd = t + (PlayShotAnim(SHOT.gun, ACT_VM_PRIMARYATTACK) or 0)
	elseif SHOT.animActivity ~= ACT_VM_IDLE and t >= (SHOT.animEnd or 0) then
		SHOT.animActivity = ACT_VM_IDLE
		PlayShotAnim(SHOT.gun, ACT_VM_IDLE)
	end
	local eye, ang = EyePos(), EyeAngles()
	local kick = (since < 0.3) and (1 - since / 0.3) or 0
	kick = kick * kick
	local fwd, rt, up = ang:Forward(), ang:Right(), ang:Up()
	local drop = (1 - SHOT.w) * 12
	local moving = math.Clamp(me:GetVelocity():Length2D() / math.max(1, me:GetWalkSpeed()), 0, 1.5)
	SHOT.move = Lerp(math.min(1, FrameTime() * 10), SHOT.move or 0, moving)
	local bob = math.sin(t * 5.5) * 0.25 * SHOT.move
	local pos = eye + fwd * (19 - kick * 4) + rt * 6.8 - up * (6.5 + drop - bob - kick * 1.5)
	local ga = Angle(ang.p - kick * 14, ang.y + 4, ang.r)
	local g = SHOT.gun
	g:FrameAdvance(FrameTime())
	cam.Start3D(eye, ang, 62)
		render.ClearDepth()
		render.SuppressEngineLighting(true)
		render.ResetModelLighting(0.95, 0.92, 0.86)
		if kind == 2 then render.SetColorModulation(0.75, 0.85, 1) else render.SetColorModulation(1, 0.95, 0.85) end
		g:SetRenderOrigin(pos)
		g:SetRenderAngles(ga)
		g:SetupBones()
		-- Luck and Night-Guard render their weapons in this pass.
		HS2.FlashGesture.Draw(g, me, me:GetActiveWeapon(), true)
		g:DrawModel()
		render.SetColorModulation(1, 1, 1)
		render.SuppressEngineLighting(false)
		if since < 0.09 then
			local mz = pos + ga:Forward() * 9 + ga:Up() * 3.2
			local c = SHOT_COL[kind]
			render.SetMaterial(kind == 1 and flashMat or glowMat)
			render.DrawSprite(mz, 10 + math.random(0, 4), 10 + math.random(0, 4), c)
			render.SetMaterial(glowMat)
			render.DrawSprite(mz, 22, 22, Color(c.r, c.g, c.b, 200))
		end
	cam.End3D()
end)

-- маркер попадания / промаха в центре экрана
hook.Add("HUDPaint", "HS2_KitShotMarker", function()
	local m = SHOT.marker
	if not m then return end
	local e = CurTime() - m.t0
	if e > 0.7 then SHOT.marker = nil return end
	local a = math.Clamp(1 - e / 0.7, 0, 1) * 255
	local cx, cy = ScrW() / 2, ScrH() / 2
	draw.NoTexture()
	if m.hit then
		local s = 10 + e * 14
		local c = SHOT_COL[m.kind] or color_white
		for _, d in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
			surface.SetDrawColor(40, 30, 26, a)
			surface.DrawLine(cx + d[1] * 5, cy + d[2] * 5 + 1, cx + d[1] * s, cy + d[2] * s + 1)
			surface.SetDrawColor(c.r, c.g, c.b, a)
			surface.DrawLine(cx + d[1] * 5, cy + d[2] * 5, cx + d[1] * s, cy + d[2] * s)
			surface.DrawLine(cx + d[1] * 5 + 1, cy + d[2] * 5, cx + d[1] * s + 1, cy + d[2] * s)
		end
		draw.SimpleTextOutlined(HS2_TR("ПОПАЛ!", "HIT!"), "HS2_ScoreSmall", cx, cy + 28, Color(c.r, c.g, c.b, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(30, 22, 18, a))
	else
		surface.SetDrawColor(200, 196, 186, a * 0.8)
		local s = 7
		surface.DrawLine(cx - s, cy, cx + s, cy)
		surface.DrawLine(cx, cy - s, cx, cy + s)
		draw.SimpleTextOutlined(HS2_TR("мимо", "miss"), "HS2_ScoreSmall", cx, cy + 22, Color(220, 214, 204, a * 0.85), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(30, 22, 18, a * 0.7))
	end
end)

-- вспышка и свет у руки стрелка (вид со стороны)
hook.Add("PostDrawTranslucentRenderables", "HS2_KitShotTP", function(depth, sky)
	if depth or sky or #tpFlash == 0 or not HS2_WH_RoundActive() then return end
	local t, me = CurTime(), LocalPlayer()
	for i = #tpFlash, 1, -1 do
		local f = tpFlash[i]
		local e = t - f.t0
		if e > 0.12 or not HS2_WH_IsLiveSurvivor(f.p) or f.p:GetNWInt("HS2_WHLife", 0) ~= f.life then
			table.remove(tpFlash, i)
		elseif not (f.p == me and FirstPerson(me)) then
			local src = HS2_AccEnt and HS2_AccEnt(f.p) or f.p
			local rb = src:LookupBone("ValveBiped.Bip01_R_Hand")
			local hp = rb and src:GetBonePosition(rb)
			if hp then
				local mz = hp + f.p:GetAimVector() * 12
				local c = SHOT_COL[f.kind] or color_white
				render.SetMaterial(f.kind == 1 and flashMat or glowMat)
				render.DrawSprite(mz, 14, 14, c)
				render.SetMaterial(glowMat)
				render.DrawSprite(mz, 34, 34, Color(c.r, c.g, c.b, 180 * (1 - e / 0.12)))
				if not f.lit then
					f.lit = true
					local dl = DynamicLight(f.p:EntIndex() + 4096)
					if dl then
						dl.pos, dl.r, dl.g, dl.b = mz, c.r, c.g, c.b
						dl.brightness, dl.size, dl.decay, dl.dietime = 3, 160, 1600, CurTime() + 0.1
					end
				end
			end
		end
	end
end)

hook.Add("HS2_ClientCharacterFXReset", "HS2_KitShotFP", function(_, roundEnded)
	SHOT.last, SHOT.marker, SHOT.animShotAt = nil, nil, nil
	if roundEnded then tpFlash = {} end
end)

hook.Add("ShutDown", "HS2_KitShotFP", function() if IsValid(SHOT.gun) then SHOT.gun:Remove() end end)
end

if SERVER then
	function HS2_BonBloodEcho(killer)
		if not IsValid(killer) or killer:GetNWString("HS2_CharID", "") ~= "killer_default" then return end
		local now = CurTime()
		if HS2.GetState() ~= HS2.State.ACTIVE or (killer.HS2_BonEchoNext or 0) > now then return end
		local nearest, nearestDist
		local origin = HS2.GetPillEnt and HS2.GetPillEnt(killer) or killer
		local basePos = IsValid(origin) and origin:GetPos() or killer:GetPos()
		for _, p in ipairs(player.GetAll()) do
			if p:Alive() and p:Team() == TEAM_HS_SURVIVOR and p:GetObserverMode() == OBS_MODE_NONE then
				local d = basePos:DistToSqr(p:GetPos())
				if d <= 1800 * 1800 and (not nearestDist or d < nearestDist) then nearest, nearestDist = p, d end
			end
		end
		if not IsValid(nearest) then return end
		killer.HS2_BonEchoNext = now + 30
		nearest:SetNWFloat("HS2_WH_BON", now + 2)
		if HS2_Toast then HS2_Toast(killer, HS2_TR("Кровавый след", "Blood Echo"), 1) end
	end
end

HS2_RegisterKit("killer_default", {
	team = TEAM_HS_KILLER,
	takeSlots = true,
	slots = {
		[2] = { bind = "hs2_key_pill_2", cd0 = 0, hitbox = false },
	},
	OnRound = function(ply)
		ply.HS2_BonEchoNext = 0
		ply.HS2_BonScentUses = 0
		local max = HS2.IsDoubleTrouble and HS2.IsDoubleTrouble() and 1 or 2
		ply:SetNWInt("HS2_BonScentLeft", max)
	end,
	HudPips = function(ply)
		local max = HS2.IsDoubleTrouble and HS2.IsDoubleTrouble() and 1 or 2
		return ply:GetNWInt("HS2_BonScentLeft", max), max, HS2_TR("Кровавый нюх", "Blood Scent")
	end,
	Use = {
		[2] = function(ply)
			if HS2.IsLMSActive and HS2.IsLMSActive() then return false, "Недоступно в LMS", "Unavailable in LMS" end
			local now = CurTime()
			local double = HS2.IsDoubleTrouble and HS2.IsDoubleTrouble()
			local max = double and 1 or 2
			if (ply.HS2_BonScentUses or 0) >= max then return false, "Заряды закончились", "No charges left" end
			local pill = HS2.GetPillEnt and HS2.GetPillEnt(ply) or nil
			local origin = IsValid(pill) and pill:GetPos() or ply:GetPos()
			local nearest, nearestDist
			for _, p in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
				if IsValid(p) and p:Alive() and p:GetObserverMode() == OBS_MODE_NONE then
					local d = origin:DistToSqr(p:GetPos())
					if d <= 1200 * 1200 and (not nearestDist or d < nearestDist) then nearest, nearestDist = p, d end
				end
			end
			if not IsValid(nearest) then return false, "Рядом нет выживших", "No survivors nearby" end
			ply.HS2_BonScentUses = (ply.HS2_BonScentUses or 0) + 1
			ply:SetNWInt("HS2_BonScentLeft", math.max(0, max - ply.HS2_BonScentUses))
			ply.HS2_BonEchoNext = now + (double and 55 or 40)
			nearest:SetNWFloat("HS2_WH_BON", now + 3)
			if HS2_Toast then HS2_Toast(ply, HS2_TR("Кровавый нюх", "Blood Scent"), 1) end
			return true, double and 55 or 40
		end,
	},
})

local function RunnerShoveVolume(ply)
	return HS2_AbilityBodyVolume(ply, HS2_CVN("hs2_runner_shove_range", 110), HS2_CVN("hs2_runner_shove_width", 110) * 0.5, HS2_CVN("hs2_runner_shove_height", 72))
end

local function RunnerAdrenaline(ply, roundStart, walkKmh, runKmh, duration)
	timer.Simple(3.5, function()
		if not IsValid(ply) or not ply:Alive() or ply:Team() ~= TEAM_HS_SURVIVOR
			or HS2.GetState() ~= HS2.State.ACTIVE or HS2.RoundStartTime ~= roundStart
			or ply:GetNWString("HS2_CharID", "") ~= "survivor_default" then return end
		HS2_KitGaitFx(ply, walkKmh, runKmh, duration)
		HS2_KitSpeedFx(ply, "set", HS2_KmhToU(walkKmh), duration)
		if HS2_Toast then
			local text = HS2_TR(ply,
				"Адреналин: бег %d км/ч, ходьба %d км/ч",
				"Adrenaline: sprint %d km/h, walk %d km/h",
				"Adrenalina: corrida %d km/h, caminhada %d km/h",
				"Adrenalina: carrera %d km/h, marcha %d km/h")
			HS2_Toast(ply, string.format(text, math.Round(runKmh), math.Round(walkKmh)), 0)
		end
	end)
end

HS2_RegisterKit("survivor_default", {
	team = TEAM_HS_SURVIVOR,
	takeSlots = true,
	slots = {
		[1] = { bind = "hs2_key_pill_1", cd0 = 0, hitbox = RunnerShoveVolume },
		[2] = { bind = "hs2_key_pill_2", cd0 = 0, uses = 3, hitbox = false },
		[3] = { bind = "hs2_key_pill_3", cd0 = 0, hitbox = false },
	},
	OnRound = function(ply)
		ply.HS2_RunnerChannel = nil
		ply.HS2_RunnerShoveProtectUntil = nil
		ply:SetNWFloat("HS2_RunnerShoveProtectUntil", 0)
		ply:SetNW2Float("HK.GrabImmuneUntil", 0)
		ply:SetNWFloat("HS2_RunnerHealActiveUntil", 0)
		ply:SetNWFloat("HS2_RunnerHealResultUntil", 0)
		ply:SetNWFloat("HS2_RunnerHealed", 0)
		ply:SetNWFloat("HS2_RunnerHealMax", 45)
		HS2_KitGaitClear(ply)
	end,
	Use = {
		[1] = function(ply)
			if not ply:IsOnGround() then return false, "Нужно стоять на земле", "You must be on the ground" end
			local now, aim = CurTime(), Angle(0, ply:GetAngles().y, 0):Forward()
			ply.HS2_KitGodUntil = math.max(ply.HS2_KitGodUntil or 0, now + 2.5)
			ply.HS2_RunnerShoveProtectUntil = now + 2.5
			ply:SetNWFloat("HS2_RunnerShoveProtectUntil", now + 2.5)
			ply:SetNW2Float("HK.GrabImmuneUntil", now + 2.5)
			HS2_KitAction(ply, 6, 0.45)
			ply:ViewPunch(Angle(-3, 0, 0))
			local range = HS2_CVN("hs2_runner_shove_range", 110)
			local vertical = HS2_CVN("hs2_runner_shove_vertical", 72)
			local aimDot = HS2_CVN("hs2_runner_shove_dot", 0.15)
			local target, targetDist, targetBody
			for _, p in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
				if IsValid(p) and p:Alive() and p:GetObserverMode() == OBS_MODE_NONE then
					local pill = HS2.GetPillEnt and HS2.GetPillEnt(p) or nil
					local body = IsValid(pill) and pill or p
					local origin = body:GetPos()
					local eye = IsValid(pill) and origin + Vector(0, 0, 40) or p:EyePos()
					local delta = origin - ply:GetPos()
					local d = delta:Length2D()
					if d <= range and math.abs(delta.z) <= vertical and (not targetDist or d < targetDist)
						and aim:Dot((eye - ply:EyePos()):GetNormalized()) >= aimDot then
						local filter = { ply, p }
						if IsValid(pill) then
							filter[#filter + 1] = pill
							if pill.GetPuppet then
								local puppet = pill:GetPuppet()
								if IsValid(puppet) then filter[#filter + 1] = puppet end
							end
						end
						local tr = util.TraceLine({ start = ply:EyePos(), endpos = eye, filter = filter, mask = MASK_SHOT })
						if not tr.Hit then target, targetDist, targetBody = p, d, body end
					end
				end
			end
			if IsValid(target) then
				local dir = targetBody:GetPos() - ply:GetPos()
				dir.z = 0
				if dir:LengthSqr() < 0.01 then dir = aim end
				dir:Normalize()
				local phys = (targetBody.GetPhysicsObject and targetBody:GetPhysicsObject()) or nil
				local force = HS2_CVN("hs2_runner_shove_force", 520)
				local slowTime = HS2_CVN("hs2_runner_shove_slow_time", 1.5)
				if IsValid(phys) then
					target.HS2_PillShoveVel = dir * force + Vector(0, 0, 90)
					target.HS2_PillShoveUntil = now + 0.45
					phys:SetVelocity(target.HS2_PillShoveVel)
					phys:Wake()
				else
					target:SetVelocity(dir * force + Vector(0, 0, 90))
				end
				target:SetNWFloat("HS2_NoRunUntil", math.max(target:GetNWFloat("HS2_NoRunUntil", 0), now + slowTime))
				HS2_KitSpeedFx(target, "mul", HS2_CVN("hs2_runner_shove_slow_mult", 0.55), slowTime)
			end
			return true, HS2_CVN("hs2_runner_shove_cd", 40)
		end,
		[2] = function(ply)
			if ply.HS2_RunnerChannel then return false, "Уже восстанавливаешься", "Already recovering" end
			if ply:Health() >= ply:GetMaxHealth() then return false, "Здоровье уже полное", "Health is already full" end
			local now = CurTime()
			ply.HS2_RunnerChannel = {
				start = now, expires = now + 3, lastTick = now,
				healed = 0, maxHeal = 45, roundStart = HS2.RoundStartTime
			}
			ply:SetNWFloat("HS2_RunnerHealActiveUntil", now + 3)
			ply:SetNWFloat("HS2_RunnerHealResultUntil", 0)
			ply:SetNWFloat("HS2_RunnerHealed", 0)
			ply:SetNWFloat("HS2_RunnerHealMax", 45)
			HS2_KitSpeedFx(ply, "cap", HS2_KmhToU(8), 3, ply)
			HS2_KitAction(ply, 7, 3)
			HS2_KitSetActive(ply, 2, 3)
			return true, 0
		end,
		[3] = function(ply)
			local walkKmh = HS2_CVN("hs2_runner_adrenaline_walk_kmh", 24)
			local runKmh = HS2_CVN("hs2_runner_adrenaline_run_kmh", 47)
			local duration = HS2_CVN("hs2_runner_adrenaline_time", 8)
			HS2_KitGaitClear(ply)
			HS2_KitGaitFx(ply, 10, 10, 3.5)
			HS2_KitAction(ply, 12, 3.5)
			HS2_KitSetActive(ply, 3, 3.5 + duration)
			RunnerAdrenaline(ply, HS2.RoundStartTime, walkKmh, runKmh, duration)
			if HS2_Toast then HS2_Toast(ply, HS2_TR("Адреналин: ускорение через 3.5 сек", "Adrenaline: speed boost in 3.5 sec"), 0) end
			local cd = HS2_CVN("hs2_runner_adrenaline_cd", 35)
			return true, cd
		end,
	},
})

local function FinishRunnerChannel(ply, silent)
	local channel = ply.HS2_RunnerChannel
	if not channel then return end
	ply.HS2_RunnerChannel = nil
	HS2_KitSpeedFx(ply, "cap", 0, 0, ply)
	if ply:GetNWInt("HS2_KitActionKind", 0) == 7 then ply:SetNWFloat("HS2_KitActionUntil", 0) end
	HS2_KitSetActive(ply, 2, 0)
	ply:SetNWFloat("HS2_RunnerHealActiveUntil", 0)
	ply:SetNWFloat("HS2_RunnerHealResultUntil", not silent and CurTime() + 1.5 or 0)
	if not silent and channel.healed > 0 then
		if HS2_Toast then
			local text = HS2_TR(ply, "Второе дыхание: +%d ОЗ", "Catch Breath: +%d HP", "Recuperar o fôlego: +%d PV", "Recuperar el aliento: +%d PS")
			HS2_Toast(ply, string.format(text, math.floor(channel.healed + 0.5)), 1)
		end
	end
end

local function RunnerHealTick(ply, now)
	local channel = ply.HS2_RunnerChannel
	if not channel then return end
	if not ply:Alive() or ply:Team() ~= TEAM_HS_SURVIVOR or HS2.GetState() ~= HS2.State.ACTIVE
		or HS2.RoundStartTime ~= channel.roundStart or ply:GetNWString("HS2_CharID", "") ~= "survivor_default" then
		FinishRunnerChannel(ply, true)
		return
	end

	local tickNow = math.min(now, channel.expires)
	local dt = math.max(0, tickNow - (channel.lastTick or tickNow))
	channel.lastTick = tickNow
	local amount = math.min(channel.maxHeal - channel.healed, dt * 15)
	if amount <= 0 then
		if now >= channel.expires then FinishRunnerChannel(ply) end
		return
	end
	local before = ply:Health()
	local after = math.min(ply:GetMaxHealth(), before + amount)
	local applied = after - before
	if applied > 0 then
		ply:SetHealth(after)
		channel.healed = channel.healed + applied
		ply:SetNWFloat("HS2_RunnerHealed", channel.healed)
	end
	if now >= channel.expires or channel.healed >= channel.maxHeal - 0.01 or after >= ply:GetMaxHealth() then FinishRunnerChannel(ply) end
end

hook.Add("SetupMove", "HS2_RunnerChannel", function(ply, mv)
	local channel = ply.HS2_RunnerChannel
	if not channel or CurTime() > channel.expires then return end
	if ply:KeyDown(IN_SPEED) and (math.abs(mv:GetForwardSpeed()) > 1 or math.abs(mv:GetSideSpeed()) > 1) then
		FinishRunnerChannel(ply)
	end
end)

hook.Add("EntityTakeDamage", "HS2_RunnerChannelDamage", function(target, dmg)
	if target:IsPlayer() and target.HS2_RunnerChannel and dmg:GetDamage() > 0 then FinishRunnerChannel(target) end
end)

timer.Create("HS2_RunnerChannelTick", 0.05, 0, function()
	local now = CurTime()
	for _, ply in ipairs(player.GetAll()) do
		if ply.HS2_RunnerChannel then RunnerHealTick(ply, now) end
	end
end)
