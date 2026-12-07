--[[ HS2 LUCK (r19) — выживший-везунчик. Набор персонажа (шаблон — hs2_charkit.lua).
     «Ты удачливый парень, но где-то тебе всё-таки не повезло...»
     Клавиши 1/2/3 (hs2_key_pill_1/2/3) заняты умениями, оружие ими и колесом не листается (клиент + сервер).
     Заряды удачи: NW HS2_LuckCharges, 0..3 (r19: было 6), сбрасываются каждый раунд.
       1 — «Ты веришь в свою удачу»: монетка; с шансом hs2_luck_coin_chance % +1 заряд, иначе ничего.
           Откат hs2_luck_coin_cd (r19: 1.5 сек). На 3 зарядах не бросается.
       2 — «Это что, оружие?!»: −hs2_luck_gun_cost (2) заряда; замедление (×hs2_luck_gun_slow), через hs2_luck_gun_delay сек
           выстрел из пистолета на hs2_luck_gun_range юнитов. Попал по киллеру (игрок или его пилл) —
           шанс оглушить на 3/5/7 сек (hs2_luck_stun3/5/7_chance), иначе ничего. Урона киллеру нет.
           Оглушение — hs2_charkit.lua (HS2_KitStun): ввод чистится, клавиши пилла режутся, удары/скример
           не проходят; с самим пиллом ничего не делается, поэтому после оглушения всё как было.
       3 — «HELL YEA»: −все 3 заряда; с шансом hs2_luck_hellyea_chance % на hs2_luck_hellyea_time сек
           скорость hs2_luck_hellyea_kmh_min..max км/ч, ходьба ровно на 20 км/ч меньше.
     LMS: hs2_luck_lms 1 (по умолчанию) — всё работает; 0 — в LMS работают только монетки.
     Звуки: content/sound/hs2/luck (CC0, см. README_RU). Отличие: монетка над головой и клевер на груди. ]]

HS2 = HS2 or {}

local ID = "survivor_luck"
local SND = {
	flip = "hs2/luck/coin_flip.ogg",
	win = "hs2/luck/win.ogg",
	lose = "hs2/luck/lose.ogg",
	cock = "weapons/desert_eagle/de_slide.wav",
	shot = "weapons/desert_eagle/de_fire.wav",
	stun = "hs2/luck/stun.ogg",
	dud = "hs2/luck/dud.ogg",
	hellyea = "hs2/luck/hellyea.ogg",
}
local MAXC = 3 -- r19: максимум 3 заряда (пистолет — 3, HELL YEA — все 3)

local function CV(n, d) return HS2_CVN and HS2_CVN(n, d) or d end
local function GunCost() return math.Clamp(math.floor(CV("hs2_luck_gun_cost", 3)), 1, MAXC) end
local function Charges(p) return p:GetNWInt("HS2_LuckCharges", 0) end
local function LMSOff() return GetGlobalBool("HS2_LMS", false) and CV("hs2_luck_lms", 1) == 0 end

local KIT = {
	team = TEAM_HS_SURVIVOR,
	takeSlots = true,
	sounds = SND,
	slots = {
		[1] = { bind = "hs2_key_pill_1", cd0 = 0, uses = -1, hitbox = false },
		[2] = { bind = "hs2_key_pill_2", cd0 = 0, uses = -1, hitbox = function(p) return HS2_AbilityBeamVolume(p,CV("hs2_luck_gun_range",1500),3,3) end },
		[3] = { bind = "hs2_key_pill_3", cd0 = 0, uses = -1, hitbox = false },
	},
	Use = {},
	Press = {},
	State = {},
}

-- «недоступно» для HUD (серым)
KIT.State[1] = function(p)
	if Charges(p) >= MAXC then return HS2_TR("макс.", "max") end
end
KIT.State[2] = function(p)
	if LMSOff() then return HS2_TR("не в LMS", "off in LMS") end
	if Charges(p) < GunCost() then return string.format(HS2_TR("нужно %d", "need %d", "requer %d", "requiere %d"), GunCost()) end
end
KIT.State[3] = function(p)
	if LMSOff() then return HS2_TR("не в LMS", "off in LMS") end
	if Charges(p) < MAXC then return HS2_TR("нужно 3/3", "need 3/3") end
end

if SERVER then
	util.AddNetworkString("HS2_LuckFX")

	-- kind: 1 бросок монетки (val 1/0 — итог), 2 итог монетки, 3 оглушение (val сек), 4 HELL YEA (val 1/0), 5 выстрел мимо/без эффекта
	local function FX(kind, ent, val)
		net.Start("HS2_LuckFX")
		net.WriteUInt(kind, 3)
		net.WriteEntity(IsValid(ent) and ent or NULL)
		net.WriteUInt(math.Clamp(math.floor(val or 0), 0, 255), 8)
		net.Broadcast()
	end

	local function Say(p, ru, en, pt, es, ...)
		if not IsValid(p) then return end
		local text = HS2_TR(p, ru, en, pt, es)
		if select("#", ...) > 0 then text = string.format(text, ...) end
		if HS2_Toast then HS2_Toast(p, text, 0) else p:PrintMessage(HUD_PRINTCENTER, text) end
	end
	local function StillLuck(p)
		return IsValid(p) and p:Alive() and HS2.GetState() == HS2.State.ACTIVE and HS2_KitOf(p) == KIT
	end
	local function SetCharges(p, n) p:SetNWInt("HS2_LuckCharges", math.Clamp(n, 0, MAXC)) end

	local function StopGun(p)
		timer.Remove("HS2_LuckGun" .. p:EntIndex())
		p.HS2_LuckAiming = nil
		p:SetNWFloat("HS2_LuckGunUntil", 0)
	end

	KIT.Use[1] = function(p)
		if Charges(p) >= MAXC then return false, "Уже " .. MAXC .. " заряда удачи", "You already have " .. MAXC .. " luck charges" end
		if p.HS2_LuckFlipping then return false end
		p.HS2_LuckFlipping = true
		HS2_KitAction(p, 8, 0.75)
		local win = math.random(1, 100) <= CV("hs2_luck_coin_chance", 50)
		p:EmitSound(SND.flip, 70, 100, 1)
		FX(1, p, win and 1 or 0)
		timer.Simple(0.75, function()
			if not IsValid(p) then return end
			p.HS2_LuckFlipping = nil
			if not StillLuck(p) then return end
			if win then
				SetCharges(p, Charges(p) + 1)
				p:EmitSound(SND.win, 70, 100, 1)
			else
				p:EmitSound(SND.lose, 70, 100, 1)
			end
			FX(2, p, win and 1 or 0)
		end)
		return true, CV("hs2_luck_coin_cd", 1.5)
	end

	-- киллер на линии выстрела: трасса (игрок/пилл) или узкий конус с прямой видимостью
	local function FindTarget(p, range)
		local src, dir = p:EyePos(), p:GetAimVector()
		local tr = util.TraceHull({ start = src, endpos = src + dir * range, filter = p, mask = MASK_SHOT,
			mins = Vector(-4, -4, -4), maxs = Vector(4, 4, 4) })
		local k = HS2_KitKillerOf(tr.Entity)
		if k and k:Alive() then return k, tr.HitPos end
		local best, bdot = nil, 0.985
		for _, c in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
			if c:Alive() then
				local pill = HS2.GetPillEnt and HS2.GetPillEnt(c)
				local pos = IsValid(pill) and pill:WorldSpaceCenter() or c:WorldSpaceCenter()
				local to = pos - src
				local d = to:Length()
				if d <= range and d > 1 then
					local dot = dir:Dot(to / d)
					if dot > bdot then
						local los = util.TraceLine({ start = src, endpos = pos, mask = MASK_SOLID_BRUSHONLY })
						if not los.Hit then best, bdot = c, dot end
					end
				end
			end
		end
		if best then
			local pill = HS2.GetPillEnt and HS2.GetPillEnt(best)
			return best, IsValid(pill) and pill:WorldSpaceCenter() or best:WorldSpaceCenter()
		end
		return nil, tr.HitPos
	end

	local function Fire(p)
		if not IsValid(p) then return end
		p.HS2_LuckAiming = nil
		if not StillLuck(p) then StopGun(p) return end
		local range = CV("hs2_luck_gun_range", 1500)
		if HS2_SendAttackVolume then HS2_SendAttackVolume(p,HS2_AbilityBeamVolume(p,range,3,3),1) end
		local src = p:EyePos()
		local k, hit = FindTarget(p, range)
		sound.Play(SND.shot, src, 90, math.random(96, 104), 1)
		local ed = EffectData()
		ed:SetStart(src + p:GetAimVector() * 24 - Vector(0, 0, 10))
		ed:SetOrigin(hit or (src + p:GetAimVector() * range))
		ed:SetScale(7000)
		ed:SetFlags(0)
		util.Effect("Tracer", ed, true, true)
		if HS2_KitShot then HS2_KitShot(p, 1, k ~= nil, hit or (src + p:GetAimVector() * range)) end
		if k and HS2_KitReward then HS2_KitReward(p, "hit", "lk" .. k:EntIndex()) end
		if not k then
			p:EmitSound(SND.dud, 70, 100, 1)
			FX(5, p, 0)
			Say(p, "Мимо...", "Missed...")
			return
		end
		local odds = HS2_LuckStunOdds()
		local r, sec = math.random() * 100, 0
		if r < odds[1] then sec = 3 elseif r < odds[1] + odds[2] then sec = 5 elseif r < odds[1] + odds[2] + odds[3] then sec = 7 end
		if sec <= 0 then
			p:EmitSound(SND.dud, 70, 100, 1)
			FX(5, p, 1)
			Say(p, "Попал... но не повезло", "Hit... but no luck")
			return
		end
		sec = HS2_KitStun(k, sec, p)
		if sec <= 0 then
			p:EmitSound(SND.dud, 70, 100, 1)
			Say(p, "Цель заблокировала оглушение", "The target blocked the stun")
			return
		end
		sound.Play(SND.stun, k:WorldSpaceCenter(), 85, 100, 1)
		FX(3, k, sec)
		Say(p, "Оглушение на %s сек!", "Stunned for %s s!", "Atordoado por %s s!", "¡Aturdido durante %s s!", tostring(sec))
		Say(k, "Тебя оглушили на %s сек", "You are stunned for %s s", "Você ficou atordoado por %s s", "Te han aturdido durante %s s", tostring(sec))
	end

	KIT.Use[2] = function(p)
		if LMSOff() then return false, "В LMS пистолет не работает", "The gun is disabled during LMS" end
		local cost = GunCost()
		if Charges(p) < cost then return false, "Нужно " .. cost .. " заряда удачи", "You need " .. cost .. " luck charges" end
		if p.HS2_LuckAiming then return false end
		SetCharges(p, Charges(p) - cost)
		local delay = math.max(0.1, CV("hs2_luck_gun_delay", 1.5))
		p.HS2_LuckAiming = true
		HS2_KitAction(p, 1, 0.65)
		HS2_KitSpeedFx(p, "mul", math.Clamp(CV("hs2_luck_gun_slow", 0.4), 0.05, 1), delay + 0.15)
		HS2_KitSetActive(p, 2, delay)
		p:SetNWFloat("HS2_LuckGunUntil", CurTime() + delay + 0.6)
		p:EmitSound(SND.cock, 75, 100, 1)
		timer.Create("HS2_LuckGun" .. p:EntIndex(), delay, 1, function() Fire(p) end)
		return true, CV("hs2_luck_gun_cd", 45)
	end

	KIT.Use[3] = function(p)
		if LMSOff() then return false, "В LMS HELL YEA не работает", "HELL YEA is disabled during LMS" end
		if Charges(p) < MAXC then return false, "Нужно " .. MAXC .. " заряда удачи (все)", "You need all " .. MAXC .. " luck charges" end
		SetCharges(p, 0)
		if math.random(1, 100) <= CV("hs2_luck_hellyea_chance", 50) then
			local lo = math.Clamp(math.floor(CV("hs2_luck_hellyea_kmh_min", 41)), 10, 80)
			local hi = math.Clamp(math.floor(CV("hs2_luck_hellyea_kmh_max", 45)), lo, 80)
			local kmh = math.random(lo, hi)
			local t = math.max(0.1, CV("hs2_luck_hellyea_time", 3))
			HS2_KitGaitFx(p, math.max(0, kmh - 20), kmh, t)
			HS2_KitSpeedFx(p, "set", HS2_KmhToU(math.max(0, kmh - 20)), t)
			HS2_KitAction(p, 11, math.min(t, 1.2))
			HS2_KitSetActive(p, 3, t)
			p:EmitSound(SND.hellyea, 85, 100, 1)
			FX(4, p, 1)
			Say(p, "HELL YEA! %d км/ч · шаг %d", "HELL YEA! %d km/h · walk %d",
				"HELL YEA! %d km/h · caminhada %d", "HELL YEA! %d km/h · marcha %d", kmh, kmh - 20)
		else
			p:EmitSound(SND.lose, 75, 100, 1)
			FX(4, p, 0)
			Say(p, "...не в этот раз", "...not this time")
		end
		return true, CV("hs2_luck_hellyea_cd", 3)
	end

	KIT.OnRound = function(p)
		SetCharges(p, 0)
		StopGun(p)
		p.HS2_LuckFlipping = nil
		HS2_KitGaitClear(p)
	end
	KIT.OnRoundEnd = function()
		for _, p in ipairs(player.GetAll()) do
			SetCharges(p, 0)
			StopGun(p)
			p.HS2_LuckFlipping = nil
			HS2_KitGaitClear(p)
		end
	end
	hook.Add("PlayerDeath", "HS2_LuckDeath", function(v)
		if IsValid(v) and v:IsPlayer() then
			if v.HS2_LuckAiming then StopGun(v) end
			HS2_KitGaitClear(v)
		end
	end)
	hook.Add("PlayerDisconnected", "HS2_LuckDeath", function(v) timer.Remove("HS2_LuckGun" .. v:EntIndex()) end)

	HS2_RegisterKit(ID, KIT)
	return
end

--[[ КЛИЕНТ ]]
local GOLD, GOLD2, INK, SHADOW = Color(240, 196, 64), Color(190, 140, 30), Color(34, 26, 22), Color(40, 90, 210)
local GREEN, RED = Color(60, 170, 80), Color(200, 70, 60)
local glow = Material("sprites/light_glow02_add")

KIT.HudPips = function(me)
	return Charges(me), MAXC, HS2_TR("Удача", "Luck")
end

local function Disc(r, col, seg)
	seg = seg or 18
	local pts = {}
	for i = 0, seg - 1 do
		local a = i / seg * math.pi * 2
		pts[#pts + 1] = { x = math.cos(a) * r, y = math.sin(a) * r }
	end
	surface.SetDrawColor(col)
	surface.DrawPoly(pts)
end

local function Coin(face)
	Disc(12, GOLD2)
	Disc(10, face or GOLD)
	surface.SetDrawColor(GOLD2)
	surface.DrawRect(-1, -6, 2, 12)
	surface.DrawRect(-5, -1, 10, 2)
end

local function Clover()
	local g, g2 = Color(70, 170, 70), Color(40, 120, 50)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		local cx, cy = math.cos(a) * 6, math.sin(a) * 6
		local pts = {}
		for j = 0, 11 do
			local b = j / 12 * math.pi * 2
			pts[#pts + 1] = { x = cx + math.cos(b) * 5.5, y = cy + math.sin(b) * 5.5 }
		end
		surface.SetDrawColor(g)
		surface.DrawPoly(pts)
	end
	surface.SetDrawColor(g2)
	surface.DrawRect(-1, 0, 2, 14)
end

local flips = setmetatable({}, { __mode = "k" })
local guns = {}  -- [ply] = clientside пистолет
local failedGunModels = {}

local function GunModel(ply)
	local preferred = "models/weapons/w_thanezdeagle1.mdl"
	local fallback = "models/weapons/w_pistol.mdl"
	local path = not failedGunModels[preferred] and util.IsValidModel(preferred)
		and "models/weapons/w_thanezdeagle1.mdl"
		or (not failedGunModels[fallback] and util.IsValidModel(fallback) and fallback or nil)
	if not path then return nil end
	local m = guns[ply]
	if IsValid(m) and m.HS2_ModelPath == path then return m end
	if IsValid(m) then m:Remove() end
	m = ClientsideModel(path, RENDERGROUP_OPAQUE)
	if not IsValid(m) and path ~= fallback then
		failedGunModels[path] = true
		path = fallback
		if not failedGunModels[path] and util.IsValidModel(path) then m = ClientsideModel(path, RENDERGROUP_OPAQUE) end
	end
	if not IsValid(m) then failedGunModels[path] = true return nil end
	m:SetNoDraw(true)
	m.HS2_ModelPath = path
	guns[ply] = m
	return m
end

timer.Create("HS2_LuckGunGC", 5, 0, function()
	for p, m in pairs(guns) do
		if not IsValid(p) then
			if IsValid(m) then m:Remove() end
			guns[p] = nil
		end
	end
end)

KIT.Draw = function(ply, cosmeticOnly)
	-- r19: монетка/клевер по костям и хитбоксам модели (HS2_AccFrame) — без врезаний на любых моделях
	local fr = HS2_AccFrameFor(ply, ID)
	if not fr then return end
	local t, sc = CurTime(), fr.s
	render.CullMode(MATERIAL_CULLMODE_NONE)

	-- монетка над головой: тихо вращается; при броске взлетает и кувыркается, потом светится итогом
	local f = flips[ply]
	local up, spin, face = 7 + math.sin(t * 2) * 0.8, t * 90, nil
	if f and (cosmeticOnly or f.life ~= ply:GetNWInt("HS2_WHLife", 0)) then f = nil end
	local confidence = 0
	if f then
		local e = t - f.t
		if e < 0.75 then
			up = up + math.sin(e / 0.75 * math.pi) * 22
			spin = e * 1400
		elseif e < 2.2 then
			face = f.win and GREEN or RED
			confidence = math.Clamp((2.2 - e) / 0.45, 0, 1)
		else
			flips[ply] = nil
		end
	end
	local cp = fr.head + fr.headUp * up * sc
	local ang = fr.fwd:AngleEx(fr.headUp)
	ang:RotateAroundAxis(fr.headUp, spin % 360)
	ang:RotateAroundAxis(ang:Forward(), 90)
	if face then
		render.SetMaterial(glow)
		render.DrawSprite(cp, 30 * sc, 30 * sc, Color(face.r, face.g, face.b, 150 * confidence))
	end
	cam.Start3D2D(cp, ang, 0.18 * sc)
		draw.NoTexture()
		Coin(face)
	cam.End3D2D()

	-- клевер на груди: на поверхности груди, повёрнут вместе с корпусом
	cam.Start3D2D(fr.chest + fr.fwd * 0.6 * sc + fr.up * 2 * sc, HS2_AccPlane(fr, fr.fwd), 0.22 * sc)
		draw.NoTexture()
		Clover()
	cam.End3D2D()
	render.CullMode(MATERIAL_CULLMODE_CCW)

	if cosmeticOnly then return end
	-- пистолет в руке, пока прицеливается/стреляет
	if ply:GetNWFloat("HS2_LuckGunUntil", 0) > t then
		local be = HS2_AccEnt(ply)
		local rb = be:LookupBone("ValveBiped.Bip01_R_Hand")
		local m = GunModel(ply)
		if rb and IsValid(m) then
			local pos, a = be:GetBonePosition(rb)
			local aim = ply:EyeAngles()
			m:SetRenderOrigin(pos + a:Forward() * 4 * sc + a:Right() * 1.5 * sc)
			m:SetRenderAngles(Angle(aim.p, aim.y, 180))
			m:SetModelScale(sc, 0)
			m:SetupBones()
			m:DrawModel()
		end
	end
end

-- оглушённые: кружатся звёздочки над головой (видят все)
local function Star(cx, cy, r, col)
	local pts = {}
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2 - math.pi / 2
		local rr = (i % 2 == 0) and r or r * 0.45
		pts[#pts + 1] = { x = cx + math.cos(a) * rr, y = cy + math.sin(a) * rr }
	end
	surface.SetDrawColor(col)
	surface.DrawPoly(pts)
end

hook.Add("PostDrawTranslucentRenderables", "HS2_LuckStun", function(depth, sky)
	if depth or sky or not HS2_WH_RoundActive() then return end
	local t = CurTime()
	for _, p in ipairs(player.GetAll()) do
		if HS2_WH_IsRoundPlayer(p, TEAM_HS_KILLER) and p:GetNWFloat("HS2_StunUntil", 0) > t then
			local pill = HS2.GetPillEnt and HS2.GetPillEnt(p)
			local top
			if IsValid(pill) then
				local _, mx = pill:WorldSpaceAABB()
				top = Vector(pill:GetPos().x, pill:GetPos().y, mx.z + 8)
			else
				top = p:EyePos() + Vector(0, 0, 14)
			end
			render.CullMode(MATERIAL_CULLMODE_NONE)
			for i = 0, 4 do
				local a = t * 3 + i / 5 * math.pi * 2
				local pos = top + Vector(math.cos(a) * 16, math.sin(a) * 16, math.sin(t * 6 + i) * 2)
				cam.Start3D2D(pos, Angle(0, EyeAngles().y - 90, 90), 0.25)
					draw.NoTexture()
					Star(1, 1, 10, Color(SHADOW.r, SHADOW.g, SHADOW.b, 160))
					Star(0, 0, 10, Color(255, 225, 80, 240))
				cam.End3D2D()
			end
			render.CullMode(MATERIAL_CULLMODE_CCW)
		end
	end
end)

-- искры за спиной во время HELL YEA
local nextTrail = 0
hook.Add("Think", "HS2_LuckTrail", function()
	local t = CurTime()
	if t < nextTrail or not HS2_WH_RoundActive() then return end
	nextTrail = t + 0.05
	for _, p in ipairs(player.GetAll()) do
		if HS2_WH_IsLiveSurvivor(p) and p:GetNWFloat("HS2_KitAct3", 0) > t and HS2_KitOf(p) == KIT and not p:GetNoDraw() then
			local pos = p:GetPos() + Vector(0, 0, 10)
			local em = ParticleEmitter(pos)
			if em then
				for _ = 1, 3 do
					local pt = em:Add("sprites/light_glow02_add", pos + VectorRand() * 8)
					if pt then
						pt:SetVelocity(-p:GetVelocity() * 0.2 + VectorRand() * 20)
						pt:SetDieTime(0.5)
						pt:SetStartAlpha(220)
						pt:SetEndAlpha(0)
						pt:SetStartSize(6)
						pt:SetEndSize(0)
						pt:SetColor(255, 200, 60)
					end
				end
				em:Finish()
			end
		end
	end
end)

-- крупная надпись итога у себя на экране
local banner = { t = 0, text = "", col = GOLD }
local function Banner(text, col) banner.t, banner.text, banner.col = RealTime(), text, col end

net.Receive("HS2_LuckFX", function()
	local kind = net.ReadUInt(3)
	local ent = net.ReadEntity()
	local val = net.ReadUInt(8)
	local me = LocalPlayer()
	if not HS2_WH_RoundActive() then return end
	if kind == 1 and HS2_WH_IsLiveSurvivor(ent) then
		flips[ent] = { t = CurTime(), win = val == 1, life = ent:GetNWInt("HS2_WHLife", 0) }
	elseif kind == 2 and ent == me then
		if val == 1 then
			Banner(HS2_TR("ПОВЕЗЛО! +1 удача", "LUCKY! +1 luck"), GREEN)
		else
			Banner(HS2_TR("НЕ ПОВЕЗЛО", "UNLUCKY"), RED)
		end
	elseif kind == 3 and IsValid(ent) then
		if ent == me and GetConVarString("hs2_hud_skin") ~= "forsaken" then Banner(string.format(HS2_TR("ОГЛУШЕНИЕ: %s сек", "STUNNED: %s s", "ATORDOAMENTO: %s s", "ATURDIMIENTO: %s s"), tostring(val)), GOLD) end
	elseif kind == 4 and ent == me then
		if val == 1 then Banner("HELL YEA!", GOLD) else Banner(HS2_TR("НЕ ПОВЕЗЛО", "UNLUCKY"), RED) end
	elseif kind == 5 and ent == me then
		Banner(val == 1 and HS2_TR("ПОПАЛ... БЕЗ ЭФФЕКТА", "HIT... NO EFFECT") or HS2_TR("МИМО", "MISS"), RED)
	end
end)

hook.Add("HS2_ClientCharacterFXReset", "HS2_LuckBanner", function(ply)
	banner.text = ""
	flips[ply] = nil
end)

hook.Add("HUDPaint", "HS2_LuckBanner", function()
	if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(LocalPlayer()) then return end
	local e = RealTime() - banner.t
	if e > 1.6 or banner.text == "" then return end
	local a = math.Clamp(e / 0.12, 0, 1) * math.Clamp((1.6 - e) / 0.35, 0, 1)
	surface.SetFont("HS2_ScoreSmall")
	local tw, th = surface.GetTextSize(banner.text)
	local w, h = tw + 40, th + 18
	local x, y = math.floor(ScrW() / 2 - w / 2), math.floor(ScrH() * 0.68)
	draw.NoTexture()
	surface.SetDrawColor(SHADOW.r, SHADOW.g, SHADOW.b, 150 * a)
	surface.DrawPoly(HS2_HandPoly(x + 3, y + 3, w, h, 951, 2))
	surface.SetDrawColor(236, 226, 204, 230 * a)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, 952, 2))
	draw.SimpleText(banner.text, "HS2_ScoreSmall", ScrW() / 2, y + h / 2 - 1, Color(banner.col.r, banner.col.g, banner.col.b, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

HS2_RegisterKit(ID, KIT)
