local function HS2_LocalOptimizedHalo(...)
    if HS2_OptimizedHalo then return HS2_OptimizedHalo(...) end
    return halo.Add(...)
end

--[[ HS2 TRAPPER (r19) — выживший-ловушечник. Набор персонажа (шаблон — hs2_charkit.lua).
     «Я разбираюсь в данном деле, ловушки — мои друзья :)»
     Клавиши 1/2/3 заняты умениями (оружие не листается — клиент + сервер). После любого умения у всех трёх
	1 и 2 имеют отдельные откаты hs2_trap_wire_cd / hs2_trap_mine_cd; способность 3 ставит общий hs2_trap_recall_cd.
       1 — «Растяжка здесь!»: первое нажатие — конец A, второе — конец B (куда смотришь, до hs2_trap_reach юн.).
           Длина до hs2_trap_wire_len, сквозь стены нельзя, одновременно до hs2_trap_wire_max (3).
           Киллер, пересёкший растяжку: скорость не больше hs2_trap_wire_kmh (30) км/ч на hs2_trap_wire_time сек,
           растяжка рвётся.
       2 — «KA BOOM»: бросает мину (физика), через 1.5 сек она замирает и взводится.
           r19: мина ни с кем не сталкивается (только падает на мир), через 0.5 сек после приземления
           становится полупрозрачной; звук броска — sound/hs2/trap/throw.ogg; общий откат не больше 10 сек. Киллер ближе
           hs2_trap_mine_radius (150): размытие hs2_trap_mine_blur сек + плавный сильный поворот камеры
           на hs2_trap_mine_turn градусов (сервер задаёт, клиент киллера проигрывает — работает и в пилле).
           После размытия киллер с шансом hs2_trap_boost_chance % получает hs2_trap_boost_kmh км/ч на
           hs2_trap_boost_time сек. Мин одновременно до hs2_trap_mine_max.
       3 — «Перезаряжаюсь!»: снимает все свои ловушки. Растяжки просто исчезают; каждая мина хлопает —
           киллеры в hs2_trap_recall_radius получают те же эффекты, ослабленные в hs2_trap_recall_mul раз.
     LMS: hs2_trap_lms 1 — работает; 0 — в LMS новые ловушки не ставятся (уже стоящие работают).
     Все ловушки убираются в конце раунда, при смерти и выходе владельца.
     Звуки: content/sound/hs2/trap (CC0, см. README_RU). Отличие: перевязь с минами через грудь. ]]

HS2 = HS2 or {}

local ID = "survivor_trapper"
local SND = {
	wire = "hs2/trap/wire_set.ogg",
	twang = "hs2/trap/twang.ogg",
	throw = "hs2/trap/throw.ogg",
	arm = "hs2/trap/arm.ogg",
	pop = "hs2/trap/pop.ogg",
	recall = "hs2/trap/recall.ogg",
}
local MINE_MDL = "models/props_combine/combine_mine01.mdl"

local function CV(n, d) return HS2_CVN and HS2_CVN(n, d) or d end
local function LMSOff() return GetGlobalBool("HS2_LMS", false) and CV("hs2_trap_lms", 1) == 0 end
local function Wires(p) return p:GetNWInt("HS2_TrapWires", 0) end
local function Mines(p) return p:GetNWInt("HS2_TrapMines", 0) end
local function Pending(p) return p:GetNWFloat("HS2_TrapAUntil", 0) > CurTime() end

local KIT = {
	team = TEAM_HS_SURVIVOR,
	takeSlots = true,
	sounds = SND,
	slots = {
		[1] = { bind = "hs2_key_pill_1", cd0 = 0, uses = -1, hitbox = false },
		[2] = { bind = "hs2_key_pill_2", cd0 = 0, uses = -1, hitbox = false },
		[3] = { bind = "hs2_key_pill_3", cd0 = 0, uses = -1, hitbox = false },
	},
	Use = {},
	Press = {},
	State = {},
}

KIT.State[1] = function(p)
	if LMSOff() then return HS2_TR("не в LMS", "off in LMS") end
	if Pending(p) then return HS2_TR("ставь конец B", "place end B") end
	if Wires(p) >= CV("hs2_trap_wire_max", 2) then return HS2_TR("макс.", "max") end
end
KIT.State[2] = function(p)
	if LMSOff() then return HS2_TR("не в LMS", "off in LMS") end
	if Mines(p) >= CV("hs2_trap_mine_max", 1) then return HS2_TR("макс.", "max") end
end
KIT.State[3] = function(p)
	if Wires(p) + Mines(p) <= 0 then return HS2_TR("нет ловушек", "no traps") end
end

if SERVER then
	util.AddNetworkString("HS2_TrapWires")

	local wires = {} -- { id, owner, a, b }
	local mines = {} -- [ent] = owner
	local wireId = 0

	local function Say(p, ru, en, pt, es, ...)
		if not IsValid(p) then return end
		local text = HS2_TR(p, ru, en, pt, es)
		if select("#", ...) > 0 then text = string.format(text, ...) end
		if HS2_Toast then HS2_Toast(p, text, 0) else p:PrintMessage(HUD_PRINTCENTER, text) end
	end

	local function TrapAura(p)
		if not IsValid(p) or not p:Alive() or p:Team() ~= TEAM_HS_SURVIVOR or GetGlobalInt("HS2_State", 0) ~= 1 then return end
		local now = CurTime()
		if (p.HS2_TrapAuraNext or 0) > now then
			Say(p, "Аура ловушек будет готова через %d с", "Trap aura ready in %d s",
				"A aura das armadilhas estará pronta em %d s", "El aura de las trampas estará lista en %d s", math.ceil(p.HS2_TrapAuraNext - now))
			return
		end
		p.HS2_TrapAuraNext = now + math.max(0, CV("hs2_trap_aura_cd", 30))
		p:SetNWFloat("HS2_TrapAuraUntil", now + math.max(1, CV("hs2_trap_aura_time", 8)))
		Say(p, "Ловушки подсвечены", "Traps revealed")
	end

	concommand.Add("hs2_trap_aura", TrapAura)
	hook.Add("PlayerSay", "HS2_TrapAuraChat", function(p, text)
		if string.lower(string.Trim(text or "")) == "!traps" then TrapAura(p) return "" end
	end)
	hook.Add("SetupPlayerVisibility", "HS2_TrapAuraPVS", function(p)
		if not IsValid(p) or p:Team() ~= TEAM_HS_SURVIVOR or p:GetNWFloat("HS2_TrapAuraUntil", 0) <= CurTime() then return end
		for m in pairs(mines) do if IsValid(m) then AddOriginToPVS(m:GetPos()) end end
		for _, w in ipairs(wires) do AddOriginToPVS((w.a + w.b) * 0.5) end
	end)

	local function SyncWires(to)
		net.Start("HS2_TrapWires")
		net.WriteUInt(#wires, 8)
		for _, w in ipairs(wires) do
			net.WriteEntity(IsValid(w.owner) and w.owner or NULL)
			net.WriteVector(w.a)
			net.WriteVector(w.b)
		end
		if to then net.Send(to) else net.Broadcast() end
	end

	local function Recount(p)
		if not IsValid(p) then return end
		local nw, nm = 0, 0
		for _, w in ipairs(wires) do if w.owner == p then nw = nw + 1 end end
		for m, o in pairs(mines) do if IsValid(m) and o == p then nm = nm + 1 end end
		p:SetNWInt("HS2_TrapWires", nw)
		p:SetNWInt("HS2_TrapMines", nm)
	end

	local function SharedCD(p)
		local cd = math.max(0, CV("hs2_trap_recall_cd", 25))
		for s = 1, 3 do HS2_KitSetCD(p, s, cd) end
	end

	local function ClearPending(p)
		p:SetNWFloat("HS2_TrapAUntil", 0)
		p.HS2_TrapA = nil
	end

	-- убрать ловушки владельца (nil — всех). Возвращает позиции снятых мин
	local function RemoveTraps(owner)
		local popped = {}
		for i = #wires, 1, -1 do
			if owner == nil or wires[i].owner == owner or not IsValid(wires[i].owner) then table.remove(wires, i) end
		end
		for m, o in pairs(mines) do
			if owner == nil or o == owner or not IsValid(o) then
				if IsValid(m) then
					popped[#popped + 1] = m:WorldSpaceCenter()
					m:Remove()
				end
				mines[m] = nil
			end
		end
		SyncWires()
		if IsValid(owner) then ClearPending(owner) Recount(owner) end
		return popped
	end

	-- точка, куда смотрит игрок (на поверхности, в пределах досягаемости)
	local function AimPoint(p)
		local src = p:EyePos()
		local tr = util.TraceLine({ start = src, endpos = src + p:GetAimVector() * CV("hs2_trap_reach", 60), filter = p, mask = MASK_SOLID })
		if not tr.Hit or tr.HitSky then return nil end
		return tr.HitPos + tr.HitNormal * 2
	end

	KIT.Use[1] = function(p)
		if LMSOff() then return false, "В LMS ловушки не ставятся", "No new traps during LMS" end
		if p:KeyDown(IN_SPEED) or p:GetVelocity():Length2D() > 25 then
			return false, "Для установки растяжки остановись", "Stop moving to place a tripwire"
		end
		local pos = AimPoint(p)
		if not pos then return false, "Смотри на стену или пол поблизости", "Look at a nearby wall or floor" end
		if not Pending(p) or not p.HS2_TrapA then
			if Wires(p) >= CV("hs2_trap_wire_max", 3) then
				return false, "Уже " .. CV("hs2_trap_wire_max", 2) .. " растяжки", "Wire limit reached"
			end
			p.HS2_TrapA = pos
			p:SetNWVector("HS2_TrapA", pos)
			p:SetNWFloat("HS2_TrapAUntil", CurTime() + 25)
			HS2_KitAction(p, 2, 0.65)
			sound.Play(SND.wire, pos, 65, 120, 0.7)
			Say(p, "Конец A есть — теперь конец B", "End A set — now place end B")
			return true -- без отката
		end
		local a = p.HS2_TrapA
		local len = a:Distance(pos)
		if len > CV("hs2_trap_wire_len", 250) then return false, "Слишком длинная растяжка", "The wire is too long" end
		if len < 24 then return false, "Слишком короткая растяжка", "The wire is too short" end
		local los = util.TraceLine({ start = a, endpos = pos, mask = MASK_SOLID_BRUSHONLY })
		if los.Hit and los.Fraction < 0.98 then return false, "Сквозь стену нельзя", "Can't go through walls" end
		ClearPending(p)
		wireId = wireId + 1
		wires[#wires + 1] = { id = wireId, owner = p, a = a, b = pos }
		SyncWires()
		Recount(p)
		HS2_KitAction(p, 2, 0.65)
		sound.Play(SND.wire, pos, 70, 100, 1)
		HS2_KitSetCD(p, 1, CV("hs2_trap_wire_cd", 15))
		return true
	end

	local function Disorient(k, mul, source)
		mul = mul or 1
		local blur = CV("hs2_trap_mine_blur", 3) * mul
		local turn = CV("hs2_trap_mine_turn", 120) * mul * (math.random(0, 1) == 0 and -1 or 1)
		HS2_KitDisorient(k, math.max(0.5, blur), math.Clamp(0.4 + 0.6 * mul, 0, 1), turn, source)
		-- r22: сколько всего длятся эффекты мины на киллере (для подсветки «видят все»)
		local total = math.max(0.5, blur)
		if math.random(1, 100) <= CV("hs2_trap_boost_chance", 100) then
			local kid = "HS2_TrapBoost" .. k:EntIndex()
			local life = k:GetNWInt("HS2_WHLife", 0)
			timer.Create(kid, math.max(0.5, blur), 1, function()
				if HS2_WH_RoundActive() and HS2_WH_IsRoundPlayer(k, TEAM_HS_KILLER)
					and k:GetNWInt("HS2_WHLife", 0) == life then
					HS2_KitSpeedFx(k, "set", HS2_KmhToU(CV("hs2_trap_boost_kmh", 45)), CV("hs2_trap_boost_time", 2) * math.max(mul, 0.5))
				end
			end)
			total = total + CV("hs2_trap_boost_time", 2) * math.max(mul, 0.5)
		end
		return total
	end

	local function MineReaches(pos, target, radiusSqr)
		return pos:DistToSqr(target) <= radiusSqr and HS2_AbilityClearLine(pos, target)
	end

	local function Pop(pos)
		sound.Play(SND.pop, pos, 85, 100, 1)
		local ed = EffectData()
		ed:SetOrigin(pos)
		ed:SetMagnitude(2)
		ed:SetScale(1)
		ed:SetRadius(4)
		util.Effect("cball_explode", ed, true, true)
		util.Effect("Sparks", ed, true, true)
	end

	KIT.Use[2] = function(p)
		if LMSOff() then return false, "В LMS ловушки не ставятся", "No new traps during LMS" end
		if Mines(p) >= CV("hs2_trap_mine_max", 1) then return false, "Больше мин нет", "Mine limit reached" end
		local src, aim = p:EyePos(), p:GetAimVector()
		HS2_KitAction(p, 3, 0.65)
		local tr = util.TraceLine({ start = src, endpos = src + aim * 28, filter = p, mask = MASK_SOLID })
		local m = ents.Create("prop_physics")
		if not IsValid(m) then return false end
		m:SetModel(MINE_MDL)
		m:SetPos(tr.HitPos - aim * 10)
		m:SetAngles(Angle(0, p:EyeAngles().y, 0))
		m:Spawn()
		-- r19: мина не сталкивается ни с игроками, ни с пиллами, ни с пропами (только с миром, чтобы упасть)
		m:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
		local ph = m:GetPhysicsObject()
		if not IsValid(ph) then m:Remove() return false end
		local function Ghost()
			if not IsValid(m) or m.HS2_TrapGhost then return end
			m.HS2_TrapGhost = true
			m:SetRenderMode(RENDERMODE_TRANSCOLOR)
			m:SetColor(Color(255, 255, 255, 120))
		end
		-- r19: через 0.5 сек после приземления — полупрозрачная
		m:AddCallback("PhysicsCollide", function(ent, data)
			if ent.HS2_TrapLanded then return end
			if data.HitEntity ~= game.GetWorld() and IsValid(data.HitEntity) then return end
			ent.HS2_TrapLanded = true
			timer.Simple(0.5, Ghost)
		end)
		m.HS2_TrapMine = true
		m:SetNWEntity("HS2_TrapOwner", p)
		m:SetNWBool("HS2_TrapArmed", false)
		ph:Wake()
		ph:SetVelocity(aim * 420 + Vector(0, 0, 140) + p:GetVelocity() * 0.5)
		mines[m] = p
		Recount(p)
		sound.Play(SND.throw, src, 75, 100, 1) -- r19: звук броска (sound/hs2/trap/throw.ogg), в мире — слышно всегда, и в пилле
		timer.Simple(1.5, function()
			if not IsValid(m) or not mines[m] then return end
			local ph2 = m:GetPhysicsObject()
			if IsValid(ph2) then ph2:EnableMotion(false) end
			m:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE) -- взведённая мина — вообще без столкновений
			m:SetNotSolid(true)
			if not m.HS2_TrapLanded then m.HS2_TrapLanded = true timer.Simple(0.5, Ghost) end
			m:SetNWBool("HS2_TrapArmed", true)
			sound.Play(SND.arm, m:GetPos(), 70, 100, 1)
		end)
		HS2_KitSetCD(p, 2, CV("hs2_trap_mine_cd", 15))
		return true
	end

	KIT.Use[3] = function(p)
		if Wires(p) + Mines(p) <= 0 then return false, "Нечего снимать", "No traps to recall" end
		local popped = RemoveTraps(p)
		HS2_KitAction(p, 3, 0.6)
		p:EmitSound(SND.recall, 75, 100, 1)
		local mul, r = math.Clamp(CV("hs2_trap_recall_mul", 0.35), 0, 1), CV("hs2_trap_recall_radius", 250)
		local radiusSqr = r * r
		local hit = {}
		for _, pos in ipairs(popped) do
			Pop(pos)
			if mul > 0 then
				for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
					if not hit[k] and HS2_WH_IsRoundPlayer(k, TEAM_HS_KILLER) then
						local pill = HS2.GetPillEnt and HS2.GetPillEnt(k)
						local c = IsValid(pill) and pill:WorldSpaceCenter() or k:WorldSpaceCenter()
						if MineReaches(pos, c, radiusSqr) then
							hit[k] = true
							Disorient(k, mul, p)
						end
					end
				end
			end
		end
		SharedCD(p)
		return true
	end

	-- проверка ловушек
	local function KillerBox(k)
		local pill = HS2.GetPillEnt and HS2.GetPillEnt(k)
		local e = IsValid(pill) and pill or k
		local mn, mx = e:WorldSpaceAABB()
		return Vector((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z), mn.z - 4, mx.z + 4, e
	end

	-- 2D: пересекаются ли отрезки p1p2 и q1q2; вернуть параметр вдоль q
	local function Cross2(ax, ay, bx, by) return ax * by - ay * bx end
	local function SegHit(p1, p2, q1, q2)
		local rx, ry, sx, sy = p2.x - p1.x, p2.y - p1.y, q2.x - q1.x, q2.y - q1.y
		local den = Cross2(rx, ry, sx, sy)
		if math.abs(den) < 1e-6 then return nil end
		local qpx, qpy = q1.x - p1.x, q1.y - p1.y
		local t = Cross2(qpx, qpy, sx, sy) / den
		local u = Cross2(qpx, qpy, rx, ry) / den
		if t >= 0 and t <= 1 and u >= 0 and u <= 1 then return u end
	end
	local function NearT(pt, a, b)
		local dx, dy = b.x - a.x, b.y - a.y
		local l2 = dx * dx + dy * dy
		if l2 < 1 then return 0, math.huge end
		local u = math.Clamp(((pt.x - a.x) * dx + (pt.y - a.y) * dy) / l2, 0, 1)
		local cx, cy = a.x + dx * u - pt.x, a.y + dy * u - pt.y
		return u, cx * cx + cy * cy
	end

	local nextCheck = 0
	hook.Add("Tick", "HS2_TrapCheck", function()
		local now = CurTime()
		if now < nextCheck then return end
		nextCheck = now + 0.05
		if HS2.GetState() ~= HS2.State.ACTIVE then return end
		if #wires == 0 and next(mines) == nil then return end
		local changed = false
		for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
			if HS2_WH_IsRoundPlayer(k, TEAM_HS_KILLER) then
				local pos, z0, z1 = KillerBox(k)
				local prev = k.HS2_TrapPrev or pos
				if prev:DistToSqr(pos) > 250 * 250 then prev = pos end -- телепорт/возрождение — не «пересечение»
				k.HS2_TrapPrev = pos
				for i = #wires, 1, -1 do
					local w = wires[i]
					local u = SegHit(prev, pos, w.a, w.b)
					if not u then
						local uu, d2 = NearT(pos, w.a, w.b)
						if d2 <= 14 * 14 then u = uu end
					end
					if u then
						local z = Lerp(u, w.a.z, w.b.z)
						if z >= z0 and z <= z1 then
							HS2_KitSpeedFx(k, "cap", HS2_KmhToU(CV("hs2_trap_wire_kmh", 30)), CV("hs2_trap_wire_time", 3), w.owner)
							sound.Play(SND.twang, LerpVector(u, w.a, w.b), 80, 100, 1)
							Say(k, "Растяжка! Ты замедлен", "Tripwire! You are slowed")
							Say(w.owner, "Киллер задел растяжку!", "A killer hit your tripwire!")
							local o = w.owner
							if HS2_KitReward then HS2_KitReward(o, "hit", "tw" .. tostring(w.id), "растяжка задела киллера", "your tripwire caught a killer") end
							table.remove(wires, i)
							Recount(o)
							changed = true
						end
					end
				end
				local r = CV("hs2_trap_mine_radius", 150)
				local radiusSqr = r * r
				local c = pos + Vector(0, 0, (z1 - z0) / 2)
				for m, o in pairs(mines) do
					local mp
					if not IsValid(m) then
						mines[m] = nil
					elseif m:GetNWBool("HS2_TrapArmed", false) then
						mp = m:WorldSpaceCenter()
					end
					if mp and MineReaches(mp, c, radiusSqr) then
						mines[m] = nil
						m:Remove()
						Pop(mp)
						Recount(o)
						-- всем киллерам в радиусе (Double Trouble — каждому своё)
						for _, k2 in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
							if HS2_WH_IsRoundPlayer(k2, TEAM_HS_KILLER) then
								local p2, a2, b2 = KillerBox(k2)
								if k2 == k or MineReaches(mp, p2 + Vector(0, 0, (b2 - a2) / 2), radiusSqr) then
									local fx = Disorient(k2, 1, o) or 3
									-- r22: киллер подсвечен для всех, пока на нём эффекты мины (клиент: HS2_TrapReveal)
									k2:SetNWFloat("HS2_TrapRevealLen", fx)
									k2:SetNWFloat("HS2_TrapRevealUntil", math.max(k2:GetNWFloat("HS2_TrapRevealUntil", 0), CurTime() + fx))
									Say(k2, "KA BOOM!", "KA BOOM!")
								end
							end
						end
						Say(o, "Мина сработала!", "Your mine went off!")
						if HS2_KitReward then HS2_KitReward(o, "hit", "mn" .. math.floor(now * 100), "мина задела киллера", "your mine caught a killer") end
					end
				end
			end
		end
		if changed then SyncWires() end
	end)

	-- мины неуязвимы и их нельзя поднять/утащить
	local function IsMine(e) return IsValid(e) and e.HS2_TrapMine == true end
	hook.Add("EntityTakeDamage", "HS2_TrapMine", function(e) if IsMine(e) then return true end end)
	hook.Add("AllowPlayerPickup", "HS2_TrapMine", function(_, e) if IsMine(e) then return false end end)
	hook.Add("GravGunPickupAllowed", "HS2_TrapMine", function(_, e) if IsMine(e) then return false end end)
	hook.Add("GravGunPunt", "HS2_TrapMine", function(_, e) if IsMine(e) then return false end end)
	hook.Add("PhysgunPickup", "HS2_TrapMine", function(_, e) if IsMine(e) then return false end end)
	hook.Add("CanProperty", "HS2_TrapMine", function(_, _, e) if IsMine(e) then return false end end)

	KIT.OnRound = function(p)
		RemoveTraps(p)
		ClearPending(p)
	end
	KIT.OnRoundEnd = function()
		RemoveTraps(nil)
		for _, p in ipairs(player.GetAll()) do
			ClearPending(p)
			p:SetNWFloat("HS2_TrapRevealUntil", 0)
			p:SetNWFloat("HS2_TrapAuraUntil", 0)
			p.HS2_TrapAuraNext = nil
			p:SetNWInt("HS2_TrapWires", 0)
			p:SetNWInt("HS2_TrapMines", 0)
			p.HS2_TrapPrev = nil
			timer.Remove("HS2_TrapBoost" .. p:EntIndex())
		end
	end
	hook.Add("PlayerDeath", "HS2_TrapCleanup", function(v)
		if IsValid(v) and (Wires(v) + Mines(v) > 0 or Pending(v)) then RemoveTraps(v) end
	end)
	hook.Add("PlayerDisconnected", "HS2_TrapCleanup", function(v)
		timer.Remove("HS2_TrapBoost" .. v:EntIndex())
		local had = false
		for _, w in ipairs(wires) do if w.owner == v then had = true end end
		for _, o in pairs(mines) do if o == v then had = true end end
		if had then
			for i = #wires, 1, -1 do if wires[i].owner == v then table.remove(wires, i) end end
			for m, o in pairs(mines) do
				if o == v then
					if IsValid(m) then m:Remove() end
					mines[m] = nil
				end
			end
			SyncWires()
		end
	end)
	hook.Add("PlayerInitialSpawn", "HS2_TrapSync", function(p)
		timer.Simple(4, function() if IsValid(p) and #wires > 0 then SyncWires(p) end end)
	end)

	HS2_RegisterKit(ID, KIT)
	return
end

--[[ КЛИЕНТ ]]
local SHADOW, INK = Color(40, 90, 210), Color(34, 26, 22)
local cable = Material("cable/cable2")
local glow = Material("sprites/light_glow02_add")
local cWires = {}

net.Receive("HS2_TrapWires", function()
	cWires = {}
	for _ = 1, net.ReadUInt(8) do
		local o = net.ReadEntity()
		cWires[#cWires + 1] = { owner = o, a = net.ReadVector(), b = net.ReadVector() }
	end
end)

local auraMarks = {}
hook.Add("PreDrawHalos", "HS2_TrapAuraDraw", function()
	local me = LocalPlayer()
	local active = HS2_WH_RoundActive() and HS2_WH_IsLiveSurvivor(me)
		and me:GetNWFloat("HS2_TrapAuraUntil", 0) > CurTime()
	if not active or not HS2_WH_Highlight then
		for _, e in ipairs(auraMarks) do if IsValid(e) then e:Remove() end end
		auraMarks = {}
		return
	end
	local list, markIndex = {}, 0
	for _, e in ipairs(ents.FindByModel(MINE_MDL)) do
		if IsValid(e) and IsValid(e:GetNWEntity("HS2_TrapOwner", NULL)) then list[#list + 1] = e end
	end
	for _, w in ipairs(cWires) do
		for _, pos in ipairs({w.a, w.b}) do
			markIndex = markIndex + 1
			local e = auraMarks[markIndex]
			if not IsValid(e) then
				e = ClientsideModel(MINE_MDL, RENDERGROUP_OTHER)
				if IsValid(e) then e:SetNoDraw(true) e:SetModelScale(0.35, 0) end
				auraMarks[markIndex] = e
			end
			if IsValid(e) then e:SetPos(pos) list[#list + 1] = e end
		end
	end
	for i = markIndex + 1, #auraMarks do
		if IsValid(auraMarks[i]) then auraMarks[i]:Remove() end
		auraMarks[i] = nil
	end
	HS2_WH_Highlight(list, Color(255, 190, 70))
end)

KIT.HudPips = function(me)
	return {
		{ Wires(me), CV("hs2_trap_wire_max", 3), HS2_TR("Растяжки", "Wires") },
		{ Mines(me), CV("hs2_trap_mine_max", 2), HS2_TR("Мины", "Mines") },
	}
end

local function Stake(pos)
	render.SetColorMaterial()
	render.DrawBox(pos, Angle(0, 0, 0), Vector(-1.2, -1.2, -3), Vector(1.2, 1.2, 3), Color(120, 90, 60))
end

local mineList, nextScan = {}, 0
hook.Add("PostDrawTranslucentRenderables", "HS2_TrapDraw", function(depth, sky)
	if depth or sky or not HS2_WH_RoundActive() then return end
	local t = CurTime()
	local me = LocalPlayer()
	local aura = IsValid(me) and me:Team() == TEAM_HS_SURVIVOR and me:GetNWFloat("HS2_TrapAuraUntil", 0) > t
	for _, w in ipairs(cWires) do
		render.SetMaterial(cable)
		render.DrawBeam(w.a, w.b, aura and 2.4 or 1.4, 0, w.a:Distance(w.b) / 32, aura and Color(255, 190, 70) or Color(200, 190, 170))
		Stake(w.a)
		Stake(w.b)
	end
	-- превью растяжки владельцу
	if HS2_WH_IsLiveSurvivor(me) and Pending(me) and HS2_KitOf(me) == KIT then
		local a = me:GetNWVector("HS2_TrapA", vector_origin)
		local tr = util.TraceLine({ start = me:EyePos(), endpos = me:EyePos() + me:GetAimVector() * CV("hs2_trap_reach", 200), filter = me, mask = MASK_SOLID })
		local ok = tr.Hit and a:Distance(tr.HitPos) <= CV("hs2_trap_wire_len", 300)
		if ok then
			local los = util.TraceLine({ start = a, endpos = tr.HitPos + tr.HitNormal * 2, mask = MASK_SOLID_BRUSHONLY })
			ok = not (los.Hit and los.Fraction < 0.98)
		end
		render.SetMaterial(cable)
		render.DrawBeam(a, tr.HitPos, 1, 0, 1, ok and Color(90, 220, 110, 200) or Color(230, 80, 70, 200))
		Stake(a)
	end
	-- мины: мигающий огонёк
	if t > nextScan then
		nextScan = t + 0.5
		mineList = {}
		for _, e in ipairs(ents.FindByModel(MINE_MDL)) do
			if IsValid(e:GetNWEntity("HS2_TrapOwner", NULL)) then mineList[#mineList + 1] = e end
		end
	end
	render.SetMaterial(glow)
	for _, e in ipairs(mineList) do
		if IsValid(e) then
			local armed = e:GetNWBool("HS2_TrapArmed", false)
			local flicker = 0.5 + 0.5 * math.sin(t * (armed and 7 or 14) + e:EntIndex() * 0.8)
			local alpha = 110 + 120 * flicker
			local tint = armed and Color(255, 65, 38, alpha) or Color(255, 189, 62, alpha)
			local size = armed and 12 or 9
			render.DrawSprite(e:WorldSpaceCenter() + Vector(0, 0, 8), size, size, tint)
		end
	end
end)

-- перевязь с минами через грудь
KIT.Draw = function(ply)
	-- r19: на поверхности груди по хитбоксу модели (HS2_AccFrame), повёрнута вместе с корпусом
	local f = HS2_AccFrameFor(ply, ID)
	if not f then return end
	render.CullMode(MATERIAL_CULLMODE_NONE)
	cam.Start3D2D(f.chest + f.fwd * 0.6 * f.s + f.up * 1 * f.s, HS2_AccPlane(f, f.fwd), 0.2 * f.s)
		draw.NoTexture()
		local strap = {
			{ x = -26, y = -34 }, { x = -16, y = -38 }, { x = 26, y = 30 }, { x = 16, y = 34 },
		}
		surface.SetDrawColor(INK.r, INK.g, INK.b, 255)
		surface.DrawPoly({ strap[1], strap[2], strap[3], strap[4] })
		surface.SetDrawColor(110, 80, 50, 255)
		surface.DrawPoly({ { x = -24, y = -33 }, { x = -17, y = -36 }, { x = 24, y = 29 }, { x = 17, y = 32 } })
		for i = 0, 2 do
			local cx, cy = -14 + i * 14, -18 + i * 22
			local pts, pts2 = {}, {}
			for j = 0, 13 do
				local a = j / 14 * math.pi * 2
				pts[#pts + 1] = { x = cx + math.cos(a) * 7, y = cy + math.sin(a) * 7 }
				pts2[#pts2 + 1] = { x = cx + math.cos(a) * 5.5, y = cy + math.sin(a) * 5.5 }
			end
			surface.SetDrawColor(INK)
			surface.DrawPoly(pts)
			surface.SetDrawColor(120, 128, 120, 255)
			surface.DrawPoly(pts2)
			surface.SetDrawColor(220, 60, 50, 255)
			surface.DrawRect(cx - 1.5, cy - 1.5, 3, 3)
		end
	cam.End3D2D()
	render.CullMode(MATERIAL_CULLMODE_CCW)
end

-- подсказка во время установки растяжки
hook.Add("HUDPaint", "HS2_TrapHint", function()
	local me = LocalPlayer()
	if not IsValid(me) or not Pending(me) or HS2_KitOf(me) ~= KIT then return end
	local txt = HS2_TR("Растяжка: смотри на точку B и жми 1 (до ", "Tripwire: aim at end B and press 1 (max ") .. CV("hs2_trap_wire_len", 300) .. ")"
	draw.SimpleTextOutlined(txt, "HS2_ScoreSmall", ScrW() / 2, ScrH() * 0.62, Color(236, 226, 204), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(SHADOW.r, SHADOW.g, SHADOW.b, 200))
end)

--[[ r22: после взрыва мины киллер подсвечен для ВСЕХ, пока на нём эффекты мины (дезориентация +
     ускорение; длительность присылает сервер). Подсвечивается модель пилл-пака (его «кукла»), а не
     скрытый игрок; над головой пилла кружатся «звёздочки оглушения» и тает кольцо оставшегося времени. ]]
local REV, REV2, REV3 = Color(255, 150, 40), Color(255, 232, 140), Color(255, 120, 40)

local function RevealLeft(k)
	if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(k, TEAM_HS_KILLER) then return 0 end
	return k:GetNWFloat("HS2_TrapRevealUntil", 0) - CurTime()
end

-- что подсвечиваем: кукла пилла -> сам пилл -> игрок (только если пилла нет)
local function RevealEnt(k)
	local pill = HS2.GetPillEnt and HS2.GetPillEnt(k)
	if IsValid(pill) then
		local pup = isfunction(pill.GetPuppet) and pill:GetPuppet() or nil
		return IsValid(pup) and pup or pill
	end
	return k
end

-- «макушка» модели пилла: самая высокая кость (кэш 0.3 с); нет костей — верх render bounds
local revTops = setmetatable({}, { __mode = "k" })
local function RevealTop(e)
	local base, now = e:GetPos(), CurTime()
	local c = revTops[e]
	if not c or c.t < now then
		local best = 0
		for b = 0, math.min((e:GetBoneCount() or 0) - 1, 160) do
			local p = e:GetBonePosition(b)
			if p and p ~= base then best = math.max(best, p.z - base.z) end
		end
		if best < 8 then
			local _, mx = e:GetRenderBounds()
			best = mx and mx.z or 64
		end
		c = { t = now + 0.3, dz = math.Clamp(best, 16, 700) }
		revTops[e] = c
	end
	return base + Vector(0, 0, c.dz)
end

hook.Add("PostDrawTranslucentRenderables", "HS2_TrapRevealFX", function(depth, sky)
	if depth or sky then return end
	local me, rt = LocalPlayer(), RealTime()
	local ea = EyeAngles()
	local right, up = ea:Right(), ea:Up()
	local drew = false
	for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
		local left = RevealLeft(k)
		if left > 0 and k ~= me then
			local e = RevealEnt(k)
			if IsValid(e) then
				if not drew then
					cam.IgnoreZ(true)
					render.SetMaterial(glow)
					drew = true
				end
				local top = RevealTop(e) + Vector(0, 0, 14)
				local len = math.max(k:GetNWFloat("HS2_TrapRevealLen", left), 0.1)
				local frac = math.Clamp(left / len, 0, 1)
				local fade = math.Clamp(left / 0.35, 0, 1)
				render.DrawSprite(top, 42, 42, Color(REV.r, REV.g, REV.b, 110 * fade))
				for i = 1, 5 do
					local a = rt * 3.2 + i / 5 * math.pi * 2
					local p = top + Vector(math.cos(a) * 17, math.sin(a) * 17, math.sin(rt * 6 + i * 1.7) * 3)
					render.DrawSprite(p, 13, 13, Color(REV2.r, REV2.g, REV2.b, 235 * fade))
				end
				-- кольцо оставшегося времени (всегда лицом к камере), тает вместе с эффектами
				local dots = math.floor(28 * frac + 0.5)
				for i = 0, dots - 1 do
					local a = i / 28 * math.pi * 2
					render.DrawSprite(top + up * (math.cos(a) * 27) + right * (math.sin(a) * 27), 6, 6, Color(REV3.r, REV3.g, REV3.b, 210 * fade))
				end
			end
		end
	end
	if drew then cam.IgnoreZ(false) end
end)

-- самому киллеру: надпись с таймером, пока его видят все
hook.Add("HUDPaint", "HS2_TrapRevealHUD", function()
	if GetConVarString("hs2_hud_skin") == "forsaken" then return end
	local me = LocalPlayer()
	if not IsValid(me) or me:Team() ~= TEAM_HS_KILLER then return end
	local left = RevealLeft(me)
	if left <= 0 then return end
	local a = math.Clamp(left / 0.35, 0, 1)
	local txt = HS2_TR("Мина! Тебя видят все · ", "Mine! Everyone can see you · ") .. string.format("%.1f", left) .. HS2_TR(" с", "s")
	draw.SimpleTextOutlined(txt, "HS2_ScoreSmall", ScrW() / 2, ScrH() * 0.31, Color(255, 170, 70, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(SHADOW.r, SHADOW.g, SHADOW.b, 200 * a))
end)

HS2_RegisterKit(ID, KIT)
