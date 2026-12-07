--[[ HS2 NIGHT-GUARD (r19) — выживший-охранник. Набор персонажа (шаблон — hs2_charkit.lua).
     «Это что за движение на камерах?!»
     Клавиши 1/2/3 (hs2_key_pill_1/2/3) заняты умениями, оружие ими и колесом не листается (клиент + сервер).
	   1 — «Выстрел электрошоком»: первое нажатие поднимает шокер и запускает автозаряд; второе — выстрел.
		   Заряд проходит 3 ступени за hs2_ng_taser_s1/s2/s3 сек; Shift отменяет прицеливание.
             1 ступень: оглушение hs2_ng_taser_stun сек;
             2 ступень: оглушение hs2_ng_taser_stun2 сек + размытие до конца действия шокера;
             3 ступень: оглушение hs2_ng_taser_stun3 сек + размытие hs2_ng_taser_blur3 сек + вперёд/назад наоборот.
           После попадания — провод (hs2_ng_tether_time сек): киллер не быстрее hs2_ng_tether_killer_kmh км/ч,
           охранник не быстрее hs2_ng_tether_guard_kmh км/ч; потом у обоих всё как было. Касается только их двоих.
           Провод рвётся при смерти, конце раунда или если разойтись дальше 1.5× дальности шокера.
		   Заряд ниже первой ступени не стреляет; прицеливание автоматически завершается по hs2_ng_taser_aim_time.
       2 — «У меня есть камеры!»: r19: камеры ставит сам охранник — ЗАЖМИ 2 (0.4 сек) — камера в точку, куда
           смотришь (до hs2_ng_cam_reach юнитов, не больше hs2_ng_cam_count, лишняя заменяет самую старую).
           Моделей камер нет (только мигающий красный огонёк, когда охранник смотрит). Нажми 2 — монитор:
           ЛКМ/ПКМ — следующая/предыдущая, мышь поворачивает камеру (сама она не двигается), 2 — выйти.
           Запас hs2_ng_cam_time сек: вышел раньше — остаток сохраняется; кончился — откат hs2_ng_cam_cd и новый
           запас (всего hs2_ng_cam_uses запасов за раунд). Киллер в кадре камеры (в поле зрения и без стены)
		   можно засветить удержанием R (hs2_key_pill_r) и центра кадра hs2_ng_cam_mark_hold сек: цель видна игрокам столько же времени,
		   а киллер получает отдельное уведомление.
		   Пока смотришь — стоишь на месте.
       3 — «THIS IS F&CKING FLASHLIGHT»: вспышка фонаря; киллеры в конусе hs2_ng_flash_cone° на
           hs2_ng_flash_range юнитах с прямой видимостью слепнут на hs2_ng_flash_blind сек (у них экран тёмно-серый,
           БЕЗ белой вспышки). Откат hs2_ng_flash_cd.
     LMS: hs2_ng_lms 1 — всё работает; 0 — в LMS работает только фонарь.
     Звуки: content/sound/hs2/nightguard (Kenney CC0 + свой синтез CC0, см. README_RU). Модель игрока + фуражка и жетон. ]]

HS2 = HS2 or {}

local ID = "survivor_nightguard"
local SND = {
	charge = "stungun/taser_reload.mp3",
	zap = "stungun/taser_shoot.mp3",
	camon = "hs2/nightguard/cam_on.ogg",
	camoff = "hs2/nightguard/cam_off.ogg",
	camsw = "hs2/nightguard/cam_switch.ogg",
	click = "hs2/nightguard/flash_click.ogg",
	sting = "hs2/nightguard/blind_sting.ogg",
}
local HOLD_PLACE = 0.4 -- сек удержания 2 для установки камеры

local function CV(n, d) return HS2_CVN and HS2_CVN(n, d) or d end
local function KMH(v) return HS2_KmhToU and HS2_KmhToU(v) or v / 3.6 / 0.01905 end
local function LMSOff() return GetGlobalBool("HS2_LMS", false) and CV("hs2_ng_lms", 1) == 0 end
local function Aiming(p) return p:GetNWFloat("HS2_NGAimUntil", 0) > CurTime() end
local function Watching(p) return p:GetNWFloat("HS2_NGWatchUntil", 0) > CurTime() end

-- ступени заряда шокера: пороги автозаряда после первого нажатия 1, всегда по возрастанию
local function Stages()
	local s1 = math.max(0.05, CV("hs2_ng_taser_s1", 0.5))
	local s2 = math.max(s1 + 0.1, CV("hs2_ng_taser_s2", 1.5))
	local s3 = math.max(s2 + 0.1, CV("hs2_ng_taser_s3", 2.8))
	return s1, s2, s3
end
local function StageOf(held)
	local s1, s2, s3 = Stages()
	if held >= s3 then return 3 elseif held >= s2 then return 2 elseif held >= s1 then return 1 end
	return 0
end

local function CameraLimits(p)
	local copies = 0
	for _, survivor in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
		if survivor:GetNWString("HS2_CharID", "") == ID then copies = copies + 1 end
	end
	local reduced = copies > 1
	return reduced and 2 or math.Clamp(math.floor(CV("hs2_ng_cam_count", 4)), 1, 8),
		reduced and 10 or math.max(1, CV("hs2_ng_cam_time", 20)), reduced and 1 or math.max(1, math.floor(CV("hs2_ng_cam_uses", 3)))
end

local function RevealParams()
	return math.max(200, CV("hs2_ng_cam_mark_range", 1800)),
		math.max(10, CV("hs2_ng_cam_mark_pitch", 36)),
		math.max(10, CV("hs2_ng_cam_mark_yaw", 76)),
		math.max(1, CV("hs2_ng_cam_mark_cone", 4)),
		math.max(0.5, CV("hs2_ng_cam_mark_hold", 2.5))
end

-- точка киллера для наведения (пилл, если есть)
local function KillerPos(k)
	local pill = HS2.GetPillEnt and HS2.GetPillEnt(k)
	if IsValid(pill) and isfunction(pill.GetPuppet) then
		local puppet = pill:GetPuppet()
		if IsValid(puppet) then
			local mins, maxs = puppet:WorldSpaceAABB()
			return Vector((mins.x + maxs.x) * 0.5, (mins.y + maxs.y) * 0.5, mins.z + (maxs.z - mins.z) * 0.72)
		end
	end
	return IsValid(pill) and (pill:WorldSpaceCenter() + Vector(0, 0, 10)) or (k:WorldSpaceCenter() + Vector(0, 0, 10))
end

local function CanMarkTarget(cam, target, viewAng)
	if not cam or not IsValid(target) or not isangle(viewAng) then return false end
	if viewAng.p ~= viewAng.p or viewAng.y ~= viewAng.y then return false end
	local range, pitchTol, yawTol, cone = RevealParams()
	local pitchPan = math.NormalizeAngle(viewAng.p - (cam.pitch or 0))
	local yawPan = math.AngleDifference(viewAng.y, (cam.yaw or 0))
	if pitchPan < -35 or pitchPan > 40 or yawPan < -75 or yawPan > 75 then return false end
	local pos = KillerPos(target)
	local delta = pos - cam.pos
	if delta:Length() > range then return false end
	local targetAng = delta:Angle()
	local pitchOffset = math.NormalizeAngle(targetAng.p - viewAng.p)
	local yawOffset = math.AngleDifference(targetAng.y, viewAng.y)
	if math.abs(pitchOffset) > pitchTol or math.abs(yawOffset) > yawTol then return false end
	if viewAng:Forward():Dot(delta:GetNormalized()) < math.cos(math.rad(cone)) then return false end
	local tr = util.TraceLine({ start = cam.pos, endpos = pos, mask = MASK_SOLID_BRUSHONLY })
	return not tr.Hit
end

-- общий для сервера и клиента выбор цели в конусе: лучший по углу, с прямой видимостью (только стены мира)
local function ConeTarget(src, dir, range, coneDeg)
	local best, bdot = nil, math.cos(math.rad(math.Clamp(coneDeg, 1, 89)))
	for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
		if k:Alive() then
			local pos = KillerPos(k)
			local to = pos - src
			local d = to:Length()
			if d <= range and d > 1 then
				local dot = dir:Dot(to / d)
				if dot > bdot then
					local los = util.TraceLine({ start = src, endpos = pos, mask = MASK_SOLID_BRUSHONLY })
					if not los.Hit then best, bdot = k, dot end
				end
			end
		end
	end
	return best
end

-- куда встанет камера: точка взгляда в пределах досягаемости (общая логика для призрака и сервера)
local function CamSpot(p)
	local reach = CV("hs2_ng_cam_reach", 250)
	local src = p:EyePos()
	local tr = util.TraceLine({ start = src, endpos = src + p:GetAimVector() * reach, filter = p, mask = MASK_SOLID_BRUSHONLY })
	if not tr.Hit or tr.HitSky then return nil end
	local n = tr.HitNormal
	local pos = tr.HitPos + n * 7
	local yaw, pitch
	if math.abs(n.z) < 0.7 then
		yaw = n:Angle().y           -- на стене: смотрит от стены
	else
		yaw = p:EyeAngles().y       -- на потолке/полу: туда же, куда смотрел охранник
		if n.z > 0 then pos = pos + Vector(0, 0, 10) end
	end
	pitch = (pos.z > src.z + 16) and 22 or 6
	return pos, yaw, pitch
end

local KIT = {
	team = TEAM_HS_SURVIVOR,
	takeSlots = true,
	sounds = SND,
	slots = {
		[1] = { bind = "hs2_key_pill_1", cd0 = function() return CV("hs2_ng_taser_unlock", 25) end, uses = -1, hitbox = false },
		[2] = { bind = "hs2_key_pill_2", cd0 = 0, uses = -1, hitbox = false },
		[3] = { bind = "hs2_key_pill_3", cd0 = 0, uses = -1, hitbox = false },
	},
	Use = {},
	Press = {},
	State = {},
}

KIT.State[1] = function(p)
	if LMSOff() then return HS2_TR("не в LMS", "off in LMS") end
end
KIT.State[2] = function(p)
	if LMSOff() then return HS2_TR("не в LMS", "off in LMS") end
	if p:GetNWInt("HS2_NGPools", 1) <= 0 then return HS2_TR("закончились", "used up") end
	if p:GetNWInt("HS2_NGCamN", 0) <= 0 then return HS2_TR("держи 2 — поставить", "hold 2 to place") end
end

-- Блокировка атак оружия во время шокера/монитора; при мониторинге также блокируется движение.
local IN_FIRE = bit.bor(IN_ATTACK, IN_ATTACK2)
hook.Add("StartCommand", "HS2_NightGuard", function(ply, cmd)
	if not ply:Alive() then return end
	local aim, watch = Aiming(ply), Watching(ply)
	if not aim and not watch then return end
	cmd:SetButtons(bit.band(cmd:GetButtons(), bit.bnot(IN_FIRE)))
	if watch then cmd:ClearMovement() end
end)

-- Скрытие интерфейса раунда при просмотре камер (layers и chase не начинаются)
hook.Add("HUDShouldDraw", "HS2_NGHideHUD", function(name)
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() or HS2_KitOf(me) ~= KIT then return end
	if Watching(me) then
		-- Скрываем весь HUD раунда при просмотре камер
		if name == "HS2HUD" or name == "CHudGMod" or name == "CHudAmmo" or name == "CHudBattery" 
			or name == "CHudHealth" or name == "CHudSecondaryAmmo" then
			return false
		end
	end
end)

-- Блокировка chase music и layers при просмотре камер
hook.Add("HS2_ChaseShouldStart", "HS2_NGNoChase", function()
	local me = LocalPlayer()
	if IsValid(me) and me:Alive() and HS2_KitOf(me) == KIT and Watching(me) then
		return false
	end
end)

-- r19: 3-я ступень шокера — вперёд/назад наоборот (у того, в кого попали, до конца провода)
hook.Add("StartCommand", "HS2_NGInvert", function(ply, cmd)
	if ply:GetNWFloat("HS2_InvertUntil", 0) <= CurTime() or not ply:Alive() then return end
	cmd:SetForwardMove(-cmd:GetForwardMove())
	local b = cmd:GetButtons()
	local fw, bk = bit.band(b, IN_FORWARD) ~= 0, bit.band(b, IN_BACK) ~= 0
	b = bit.band(b, bit.bnot(bit.bor(IN_FORWARD, IN_BACK)))
	if fw then b = bit.bor(b, IN_BACK) end
	if bk then b = bit.bor(b, IN_FORWARD) end
	cmd:SetButtons(b)
end)

if SERVER then
	util.AddNetworkString("HS2_NGFX")
	util.AddNetworkString("HS2_NGCams")
	util.AddNetworkString("HS2_NGCam")
	util.AddNetworkString("HS2_NGIn")
	util.AddNetworkString("HS2_NGMark")
	util.AddNetworkString("HS2_NGReveal")

	local function Say(p, ru, en, pt, es, ...)
		if not IsValid(p) then return end
		local text = HS2_TR(p, ru, en, pt, es)
		if select("#", ...) > 0 then text = string.format(text, ...) end
		if HS2_Toast then HS2_Toast(p, text, 0) else p:PrintMessage(HUD_PRINTCENTER, text) end
	end
	local function StillNG(p)
		return IsValid(p) and p:Alive() and HS2.GetState() == HS2.State.ACTIVE and HS2_KitOf(p) == KIT
	end

	--[[ КАМЕРЫ: свои у каждого охранника, без моделей ]]
	local function Cams(p)
		p.HS2_NGCams = p.HS2_NGCams or {}
		return p.HS2_NGCams
	end

	local function SendCams(p)
		if not IsValid(p) then return end
		local cams = Cams(p)
		net.Start("HS2_NGCams")
		net.WriteUInt(#cams, 4)
		for _, c in ipairs(cams) do
			net.WriteVector(c.pos)
			net.WriteFloat(c.yaw)
			net.WriteFloat(c.pitch)
		end
		net.Send(p)
		p:SetNWInt("HS2_NGCamN", #cams)
	end

	local function ClearCams(p)
		p.HS2_NGCams = {}
		SendCams(p)
	end

	local function PoolMax(p)
		local _, poolTime = CameraLimits(p)
		return poolTime
	end

	-- выход из монитора: потраченное время списывается с запаса; запас кончился — откат и новый запас
	local function StopWatch(p, silent)
		if not IsValid(p) then return end
		timer.Remove("HS2_NGWatch" .. p:EntIndex())
		local was = p.HS2_NGWatching
		p.HS2_NGWatching = nil
		p:SetNWFloat("HS2_NGWatchUntil", 0)
		p:SetNWVector("HS2_NGCamPos", vector_origin)
		p:SetNWAngle("HS2_NGCamAng", angle_zero)
		HS2_KitSetActive(p, 2, 0)
		if not was then return end
		local left = math.max(0, (p.HS2_NGPoolLeft or PoolMax(p)) - (CurTime() - was))
		if left <= 0.05 then
			local pools = math.max(0, p:GetNWInt("HS2_NGPools", 1) - 1)
			p:SetNWInt("HS2_NGPools", pools)
			left = PoolMax(p)
			if pools > 0 then HS2_KitSetCD(p, 2, CV("hs2_ng_cam_cd", 120)) end
		else
			HS2_KitSetCD(p, 2, 0.5)
		end
		p.HS2_NGPoolLeft = left
		p:SetNWFloat("HS2_NGPool", left)
		if not silent then p:EmitSound(SND.camoff, 60, 100, 0.8) end
	end

	local function SetCam(p, i)
		local cams = Cams(p)
		local n = #cams
		if n == 0 then return end
		i = ((i - 1) % n) + 1
		p:SetNWInt("HS2_NGCam", i)
		p:SetNWVector("HS2_NGCamPos", cams[i].pos)
		p:SetNWAngle("HS2_NGCamAng", Angle(cams[i].pitch, cams[i].yaw, 0))
		p:EmitSound(SND.camsw, 55, 100, 0.6)
	end

	local function PlaceCam(p)
		if not StillNG(p) or p.HS2_NGWatching then return end
		if LMSOff() then Say(p, "В LMS камеры не работают", "Cameras are disabled during LMS") return end
		if (p.HS2_NGPlaceT or 0) > CurTime() then return end
		local pos, yaw, pitch = CamSpot(p)
		if not pos or not util.IsInWorld(pos) then Say(p, "Сюда камеру не поставить (подойди ближе к стене/потолку)", "Can't place a camera here (get closer to a wall/ceiling)") return end
		p.HS2_NGPlaceT = CurTime() + 0.6
		local cams = Cams(p)
		local max = CameraLimits(p)
		while #cams >= max do table.remove(cams, 1) end
		cams[#cams + 1] = { pos = pos, yaw = yaw, pitch = pitch }
		SendCams(p)
		HS2_KitAction(p, 9, 0.8)
		p:EmitSound(SND.camsw, 60, 115, 0.8)
		Say(p, "Камера %d / %d установлена", "Camera %d / %d placed", "Câmera %d / %d instalada", "Cámara %d / %d instalada", #cams, max)
	end

	-- op 0 выйти из монитора, 1 следующая камера (Q), 2 предыдущая камера (E), 3 поставить камеру
	net.Receive("HS2_NGCam", function(_, p)
		if not IsValid(p) or (p.HS2_NGCamNet or 0) > CurTime() then return end
		p.HS2_NGCamNet = CurTime() + 0.2
		local op = net.ReadUInt(2)
		if HS2_KitOf(p) ~= KIT then return end
		if op == 0 then
			if p.HS2_NGWatching then StopWatch(p) end
		elseif op == 1 then
			if p.HS2_NGWatching then SetCam(p, p:GetNWInt("HS2_NGCam", 1) + 1) end
		elseif op == 2 then
			if p.HS2_NGWatching then SetCam(p, p:GetNWInt("HS2_NGCam", 1) - 1) end
		elseif op == 3 then
			PlaceCam(p)
		end
	end)

	-- Клиент сообщает о длительном наведении; сервер проверяет камеру, цель, дистанцию и прямую видимость.
	net.Receive("HS2_NGMark", function(_, p)
		local k = net.ReadEntity()
		local viewAng = net.ReadAngle()
		local now = CurTime()
		if not IsValid(p) or (p.HS2_NGMarkNet or 0) > now then return end
		p.HS2_NGMarkNet = now + 0.2
		if p:GetNWFloat("HS2_NGMarkCDUntil", 0) > now then p.HS2_NGTrack = nil return end
		if not StillNG(p) or not p.HS2_NGWatching then return end
		if not IsValid(k) or not k:IsPlayer() or k:Team() ~= TEAM_HS_KILLER or not k:Alive() then return end
		local c = Cams(p)[p:GetNWInt("HS2_NGCam", 1)]
		if not c then return end
		local _, _, _, _, hold = RevealParams()
		if not CanMarkTarget(c, k, viewAng) then
			p.HS2_NGTrack = nil
			return
		end
		if k:GetNWFloat("HS2_NGExposedUntil", 0) > now then return end
		if not p.HS2_NGTrack or p.HS2_NGTrack.target ~= k or p.HS2_NGTrack.cam ~= p:GetNWInt("HS2_NGCam", 1)
			or now - p.HS2_NGTrack.last > 0.45 then
			p.HS2_NGTrack = { target = k, cam = p:GetNWInt("HS2_NGCam", 1), start = now, last = now }
			return
		end
		p.HS2_NGTrack.last = now
		if now - p.HS2_NGTrack.start < hold then return end
		p.HS2_NGTrack = nil
		k:SetNWFloat("HS2_NGExposedUntil", now + 5)
		p:SetNWFloat("HS2_NGMarkCDUntil", now + 10)
		if HS2_KitReward then HS2_KitReward(p, "mark", k:EntIndex()) end
		local recipients = {}
		for _, survivor in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do recipients[#recipients + 1] = survivor end
		recipients[#recipients + 1] = k
		net.Start("HS2_NGReveal")
		net.WriteEntity(k)
		net.WriteFloat(hold)
		net.Send(recipients)
	end)

	hook.Add("SetupPlayerVisibility", "HS2_NGCamPVS", function(viewer)
		if viewer.HS2_NGWatching then
			local c = Cams(viewer)[viewer:GetNWInt("HS2_NGCam", 1)]
			if c then AddOriginToPVS(c.pos) end
		end
		for _, killer in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
			if killer:GetNWFloat("HS2_NGExposedUntil", 0) > CurTime() then
				local pill = HS2.GetPillEnt and HS2.GetPillEnt(killer)
				AddOriginToPVS(IsValid(pill) and pill:GetPos() or killer:GetPos())
				if IsValid(pill) and isfunction(pill.GetPuppet) then
					local puppet = pill:GetPuppet()
					if IsValid(puppet) and puppet ~= pill then AddOriginToPVS(puppet:GetPos()) end
				end
				AddOriginToPVS(killer:GetPos())
			end
		end
	end)

	KIT.Use[2] = function(p)
		if p.HS2_NGWatching then StopWatch(p) return false end
		if LMSOff() then return false, "В LMS камеры не работают", "Cameras are disabled during LMS" end
		if p:GetNWInt("HS2_NGPools", 1) <= 0 then return false, "Камеры на этот раунд закончились", "No camera time left this round" end
		local cams = Cams(p)
		if #cams == 0 then return false, "Сначала поставь камеру: зажми 2, глядя на стену", "Place a camera first: hold 2 while looking at a wall" end
		if p.HS2_NGAim then return false, "Сначала опусти шокер", "Lower the taser first" end
		local t = math.max(0.1, p.HS2_NGPoolLeft or PoolMax(p))
		p.HS2_NGWatching = CurTime()
		p:SetNWFloat("HS2_NGWatchUntil", CurTime() + t)
		SetCam(p, math.Clamp(p:GetNWInt("HS2_NGCam", 1), 1, #cams))
		HS2_KitSetActive(p, 2, t)
		p:EmitSound(SND.camon, 60, 100, 0.8)
		timer.Create("HS2_NGWatch" .. p:EntIndex(), t, 1, function() StopWatch(p) end)
		return true
	end

	-- Заряд начинается при поднятии шокера; повторное нажатие 1 выстреливает.
	local function StopAim(p, cd)
		if not IsValid(p) then return end
		timer.Remove("HS2_NGAim" .. p:EntIndex())
		timer.Remove("HS2_NGAutoCharge" .. p:EntIndex())
		local was = p.HS2_NGAim
		p.HS2_NGAim = nil
		p.HS2_NGChargeStart = nil
		p:SetNWBool("HS2_NGAiming", false)
		p:SetNWFloat("HS2_NGAimUntil", 0)
		p:SetNWFloat("HS2_NGHoldStart", 0)
		HS2_KitSetActive(p, 1, 0)
		if was then HS2_KitSpeedFx(p, "mul", 1, 0) end
		if was and cd then HS2_KitSetCD(p, 1, cd) end
	end

	local function FX(kind, ent, a, b, hit, to)
		net.Start("HS2_NGFX")
		net.WriteUInt(kind, 3)
		net.WriteEntity(IsValid(ent) and ent or NULL)
		net.WriteVector(a or vector_origin)
		net.WriteVector(b or vector_origin)
		net.WriteBool(hit and true or false)
		if to then net.Send(to) else net.Broadcast() end
	end

	-- провод: держит киллера (≤ hs2_ng_tether_killer_kmh) и охранника (≤ hs2_ng_tether_guard_kmh)
	local function EndTether(p)
		if not IsValid(p) then return end
		timer.Remove("HS2_NGTether" .. p:EntIndex())
		local k = p.HS2_NGTetherK
		p.HS2_NGTetherK = nil
		p.HS2_NGTetherStage = nil
		p:SetNWEntity("HS2_NGTetherEnt", NULL)
		p:SetNWFloat("HS2_NGTetherUntil", 0)
		HS2_KitSpeedFx(p, "cap", 0, 0)
		if IsValid(k) then
			local lockUntil, invertUntil = 0, 0
			for _, other in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
				if other.HS2_NGTetherK == k and HS2_WH_IsLiveSurvivor(other) then
					local ends = other:GetNWFloat("HS2_NGTetherUntil", 0)
					lockUntil = math.max(lockUntil, ends)
					if other.HS2_NGTetherStage == 3 then invertUntil = math.max(invertUntil, ends) end
				end
			end
			k:SetNWFloat("HS2_NGTetherAbilityUntil", lockUntil)
			k:SetNWFloat("HS2_InvertUntil", invertUntil)
			HS2_KitSpeedFx(k, "cap", 0, 0, p)
			if k.HS2_NGBlurBy == p then
				local fade = math.Clamp(k:GetNWFloat("HS2_BlurUntil", 0) - CurTime(), 0, 0.6)
				k:SetNWFloat("HS2_BlurUntil", CurTime() + fade)
				k:SetNWFloat("HS2_BlurLen", fade)
				k.HS2_NGBlurBy = nil
			end
		end
	end

	local function StartTether(p, k, len, stage)
		EndTether(p)
		local untilT = CurTime() + len
		p.HS2_NGTetherK = k
		p.HS2_NGTetherStage = stage
		p:SetNWEntity("HS2_NGTetherEnt", k)
		p:SetNWFloat("HS2_NGTetherUntil", untilT)
		k:SetNWFloat("HS2_NGTetherAbilityUntil", math.max(k:GetNWFloat("HS2_NGTetherAbilityUntil", 0), untilT))
		if stage == 3 then k:SetNWFloat("HS2_InvertUntil", math.max(k:GetNWFloat("HS2_InvertUntil", 0), untilT)) end
		
		-- Скорости в зависимости от стадии
		local guardSpeed, killerSpeed
		if stage == 1 then
			guardSpeed = KMH(CV("hs2_ng_tether_s1_guard_kmh", 14))
			killerSpeed = KMH(CV("hs2_ng_tether_s1_killer_kmh", 10))
		elseif stage == 2 then
			guardSpeed = KMH(CV("hs2_ng_tether_s2_guard_kmh", 10))
			killerSpeed = KMH(CV("hs2_ng_tether_s2_killer_kmh", 7))
		elseif stage == 3 then
			guardSpeed = KMH(CV("hs2_ng_tether_s3_guard_kmh", 7))
			killerSpeed = KMH(CV("hs2_ng_tether_s3_killer_kmh", 4))
		else
			guardSpeed = KMH(CV("hs2_ng_tether_guard_kmh", 7))
			killerSpeed = KMH(CV("hs2_ng_tether_killer_kmh", 4))
		end
		
		HS2_KitSpeedFx(k, "cap", killerSpeed, len, p)
		HS2_KitSpeedFx(p, "cap", guardSpeed, len)
		local maxD = CV("hs2_ng_taser_range", 700) * 1.5
		timer.Create("HS2_NGTether" .. p:EntIndex(), 0.2, 0, function()
			if not IsValid(p) then return end
			local kk = p.HS2_NGTetherK
			if CurTime() >= untilT or not StillNG(p) or not IsValid(kk) or not kk:Alive()
				or p:GetPos():Distance(KillerPos(kk)) > maxD then
				EndTether(p)
			end
		end)
	end

	local function Fire(p, stage)
		if not p.HS2_NGAim then return end
		StopAim(p, CV("hs2_ng_taser_cd", 35))
		local range = CV("hs2_ng_taser_range", 700)
		local src, dir = p:EyePos(), p:GetAimVector()
		local k = ConeTarget(src, dir, range, CV("hs2_ng_taser_cone", 6))
		local hitPos
		if k then
			hitPos = KillerPos(k)
		else
			local tr = util.TraceHull({ start = src, endpos = src + dir * range, filter = p, mask = MASK_SHOT,
				mins = Vector(-3, -3, -3), maxs = Vector(3, 3, 3) })
			k = HS2_KitKillerOf(tr.Entity)
			if k and not k:Alive() then k = nil end
			hitPos = tr.HitPos
		end
		local from = src + dir * 16 - Vector(0, 0, 10)
		sound.Play(SND.zap, src, 75, 100 + stage * 8, 0.7)
		FX(1, p, from, hitPos, k ~= nil)
		if HS2_KitShot then HS2_KitShot(p, 2, k ~= nil, hitPos) end
		local fly = math.Clamp(from:Distance(hitPos) / 2600, 0.05, 0.5)
		if not k then
			timer.Simple(fly, function() Say(p, "Мимо!", "Missed!") end)
			return
		end
		timer.Simple(fly, function()
			if not IsValid(k) or not k:Alive() or not StillNG(p) then return end
		if HS2_BonShieldBlocks and HS2_BonShieldBlocks(k, p) then
			Say(p, "Щит Бона поглотил шокер", "Bon's shield absorbed the taser")
			return
		end
			local stun = stage == 3 and CV("hs2_ng_taser_stun3", 5) or stage == 2 and CV("hs2_ng_taser_stun2", 5) or CV("hs2_ng_taser_stun", 1.5)
			local len = math.max(stun + 1, CV("hs2_ng_tether_time", 8))
			stun = HS2_KitStun(k, stun, p)
			local activeStunSound = "stungun/active_stun.mp3"
			local activeStunTimer = "HS2_NGTaserSound" .. k:EntIndex()
			timer.Remove(activeStunTimer)
			k:StopSound(activeStunSound)
			k:EmitSound(activeStunSound, 75, 100, 1)
			timer.Create(activeStunTimer, 0.1, 0, function()
				if not IsValid(k) or k:GetNWFloat("HS2_StunUntil", 0) <= CurTime() then
					if IsValid(k) then k:StopSound(activeStunSound) end
					timer.Remove(activeStunTimer)
				end
			end)
			StartTether(p, k, len, stage)
			if stage == 2 then
				HS2_KitDisorient(k, len, 0.8, nil, p)
				k.HS2_NGBlurBy = p
			elseif stage == 3 then
				HS2_KitDisorient(k, math.max(0.3, CV("hs2_ng_taser_blur3", 2)), 1, nil, p)
				k.HS2_NGBlurBy = p
			end
			if HS2_KitReward then HS2_KitReward(p, "hit", "tz" .. k:EntIndex()) end
			sound.Play(SND.zap, KillerPos(k), 85, 90 + stage * 5, 1)
			FX(2, k, KillerPos(k), vector_origin, true)
			Say(p, "Попадание! Ступень %d — киллер на проводе", "Hit! Level %d — the killer is tethered",
				"Acertou! Nível %d — o assassino está preso pelo cabo", "¡Impacto! Nivel %d — el asesino está sujeto al cable", stage)
			if stage == 3 then
				Say(k, "Тебя ударило током! Движение вперёд и назад перепутано.", "You got tased! Forward and backward are reversed.",
					"Você levou um choque! Frente e trás estão invertidos.", "¡Has recibido una descarga! Avance y retroceso están invertidos.")
			else
				Say(k, "Тебя ударило током!", "You got tased!", "Você levou um choque!", "¡Has recibido una descarga!")
			end
		end)
	end

	local function Release(p)
		local started = p.HS2_NGChargeStart
		if not p.HS2_NGAim or not started then return end
		local held = CurTime() - started
		local stage = StageOf(held)
		if stage <= 0 then
			Say(p, "Шокер ещё не зарядился", "Taser not charged yet")
			return false
		end
		Fire(p, stage)
		return true
	end

	KIT.Use[1] = function(p)
		if p.HS2_NGWatching then return false end
		if LMSOff() then return false, "В LMS шокер не работает", "The taser is disabled during LMS" end
		-- Повторное нажатие выстреливает заряд, первое поднимает и включает его накопление.
		if p.HS2_NGAim then
			return Release(p)
		end
		local started = CurTime()
		local _, _, stageThree = Stages()
		local t = math.max(stageThree + 0.5, CV("hs2_ng_taser_aim_time", 20))
		p.HS2_NGAim = true
		p.HS2_NGChargeStart = started
		p:EmitSound(SND.charge, 65, 100, 0.7)
		p:SetNWBool("HS2_NGAiming", true)
		p:SetNWFloat("HS2_NGAimStart", started)
		p:SetNWFloat("HS2_NGAimUntil", started + t)
		p:SetNWFloat("HS2_NGHoldStart", started)
		HS2_KitAction(p, 1, 0.65)
		HS2_KitSetActive(p, 1, t)
		HS2_KitSpeedFx(p, "mul", math.Clamp(CV("hs2_ng_taser_aim_slow", 0.6), 0.05, 1), t)
		timer.Create("HS2_NGAim" .. p:EntIndex(), t, 1, function()
			if IsValid(p) and p.HS2_NGAim then StopAim(p) end
		end)
		return true
	end

	-- op 3 отмена шокера по Shift
	net.Receive("HS2_NGIn", function(_, p)
		if not IsValid(p) or HS2_KitOf(p) ~= KIT or not p:Alive() then return end
		local op = net.ReadUInt(2)
		local now = CurTime()
		p.HS2_NGInT = p.HS2_NGInT or {}
		if (p.HS2_NGInT[op] or 0) > now then return end
		p.HS2_NGInT[op] = now + 0.08
		if p.HS2_NGAim then
			if op == 3 then
				StopAim(p, CV("hs2_ng_taser_cancel_cd", 5))
			end
		elseif p.HS2_NGWatching then
			if op == 1 then SetCam(p, p:GetNWInt("HS2_NGCam", 1) + 1)
			elseif op == 3 then SetCam(p, p:GetNWInt("HS2_NGCam", 1) - 1) end
		end
	end)

	--[[ ФОНАРЬ ]]
	KIT.Use[3] = function(p)
		if p.HS2_NGWatching then return false end
		if p.HS2_NGAim then StopAim(p, 1) end
		p:SetNWFloat("HS2_NGFlashUntil", CurTime() + 0.8)
		HS2_KitAction(p, 1, 0.6)
		p:EmitSound(SND.click, 70, 100, 1)
		timer.Simple(0.15, function()
			if not StillNG(p) then return end
			local src, dir = p:EyePos(), p:GetAimVector()
			local range, cone = CV("hs2_ng_flash_range", 600), CV("hs2_ng_flash_cone", 25)
			local cosc = math.cos(math.rad(math.Clamp(cone, 1, 89)))
			local sec = CV("hs2_ng_flash_blind", 3)
			local n = 0
			for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
				if k:Alive() then
					local pos = KillerPos(k)
					local to = pos - src
					local d = to:Length()
					if d <= range and d > 1 and dir:Dot(to / d) > cosc then
						local los = util.TraceLine({ start = src, endpos = pos, mask = MASK_SOLID_BRUSHONLY })
						if not los.Hit then
							k:SetNWFloat("HS2_BlindUntil", CurTime() + sec)
							k:SetNWFloat("HS2_BlindLen", sec)
							FX(3, k, vector_origin, vector_origin, true, k)
							if HS2_KitReward then HS2_KitReward(p, "hit", "fl" .. k:EntIndex()) end
							n = n + 1
						end
					end
				end
			end
			FX(4, p, src, src + dir * range, n > 0)
			if n > 0 then Say(p, "Ослепил!", "Blinded!") else Say(p, "Никого не задел", "Nobody caught") end
		end)
		return true, CV("hs2_ng_flash_cd", 30)
	end

	--[[ РАУНД / СМЕРТЬ ]]
	local function ResetAll(p)
		StopAim(p)
		StopWatch(p, true)
		EndTether(p)
		p.HS2_NGPoolLeft = PoolMax(p)
		p:SetNWFloat("HS2_NGPool", PoolMax(p))
		local _, _, pools = CameraLimits(p)
		p:SetNWInt("HS2_NGPools", pools)
		p:SetNWInt("HS2_NGCam", 1)
		p:SetNWFloat("HS2_NGMarkCDUntil", 0)
		ClearCams(p)
	end
	KIT.OnRound = function(p) ResetAll(p) end
	KIT.OnRoundEnd = function()
		for _, p in ipairs(player.GetAll()) do
			StopAim(p)
			StopWatch(p, true)
			EndTether(p)
			p:SetNWFloat("HS2_NGFlashUntil", 0)
			p:SetNWFloat("HS2_NGMarkCDUntil", 0)
			p:SetNWFloat("HS2_InvertUntil", 0)
			if p.HS2_NGCams and #p.HS2_NGCams > 0 then ClearCams(p) end
		end
	end
	hook.Add("PlayerDeath", "HS2_NGDeath", function(v)
		if not IsValid(v) or not v:IsPlayer() then return end
		if v.HS2_NGAim then StopAim(v) end
		if v.HS2_NGWatching then StopWatch(v, true) end
		if v.HS2_NGTetherK then EndTether(v) end
		v:SetNWFloat("HS2_InvertUntil", 0)
		-- киллер умер/переродился — рвём провода, которые его держат
		for _, g in ipairs(player.GetAll()) do
			if g.HS2_NGTetherK == v then EndTether(g) end
		end
		if v.HS2_NGCams and #v.HS2_NGCams > 0 then ClearCams(v) end
	end)
	hook.Add("PlayerDisconnected", "HS2_NGDeath", function(v)
		timer.Remove("HS2_NGAim" .. v:EntIndex())
		timer.Remove("HS2_NGWatch" .. v:EntIndex())
		timer.Remove("HS2_NGTether" .. v:EntIndex())
		for _, g in ipairs(player.GetAll()) do
			if g ~= v and g.HS2_NGTetherK == v then EndTether(g) end
		end
		if v.HS2_NGTetherK then EndTether(v) end
	end)

	HS2_RegisterKit(ID, KIT)
	return
end

--[[ КЛИЕНТ ]]
local INK, PAPER = Color(34, 26, 22), Color(236, 226, 204)
local NAVY, GOLD = Color(28, 36, 64), Color(230, 186, 70)
local YEL, RED, GRN = Color(255, 220, 70), Color(210, 60, 50), Color(90, 200, 110)
local STAGE_COL = { Color(120, 170, 255), Color(255, 220, 70), Color(235, 70, 55) }
local glow = Material("sprites/light_glow02_add")
local beamMat = Material("cable/blue_elec")
local white = Material("models/debug/debugwhite")

surface.CreateFont("HS2_NGMono", { font = "Courier New", size = math.Clamp(math.floor(ScrH() * 0.03), 16, 34), weight = 800, extended = true })
surface.CreateFont("HS2_NGMonoS", { font = "Courier New", size = math.Clamp(math.floor(ScrH() * 0.02), 12, 22), weight = 700, extended = true })

local CAMS = {} -- только свои камеры (сервер шлёт владельцу)
local NG_TRACK = nil
local camNightVision = CreateClientConVar("hs2_ng_cam_nightvision_on", "1", true, false,
	"Night-Guard camera night vision enabled for this player")

net.Receive("HS2_NGCams", function()
	CAMS = {}
	for i = 1, net.ReadUInt(4) do
		CAMS[i] = { pos = net.ReadVector(), yaw = net.ReadFloat(), pitch = net.ReadFloat() }
	end
end)

net.Receive("HS2_NGReveal", function()
	local target = net.ReadEntity()
	local duration = math.Clamp(net.ReadFloat(), 0.1, 15)
	if not IsValid(target) then return end
	HS2_NGRevealNotice = { target = target, endT = CurTime() + duration }
	local me = LocalPlayer()
	if IsValid(me) then me:EmitSound("buttons/blip1.wav", 45, 100, 0.35) end
end)

local function NetIn(op)
	net.Start("HS2_NGIn")
	net.WriteUInt(op, 2)
	net.SendToServer()
end
local function NetCam(op)
	net.Start("HS2_NGCam")
	net.WriteUInt(op, 2)
	net.SendToServer()
end

-- Q/E переключают камеры; Shift отменяет поднятый шокер.
local prevQ, prevE = false, false
local prevShift = false
hook.Add("CreateMove", "HS2_NGInput", function(cmd)
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() or HS2_KitOf(me) ~= KIT then
		prevQ, prevE, prevShift = false, false, false
		return
	end
	-- R у Night-Guard не перезаряжает (r22: этот блок стоял до проверки и с лишним end — файл не загружался)
	if input.IsKeyDown(KEY_R) then
		cmd:SetButtons(bit.band(cmd:GetButtons(), bit.bnot(IN_RELOAD)))
	end
	local aim, watch = Aiming(me), Watching(me)
	local q, e = input.IsKeyDown(KEY_Q), input.IsKeyDown(KEY_E)
	local shift = cmd:KeyDown(IN_SPEED)
	
	if aim then
		cmd:SetButtons(bit.band(cmd:GetButtons(), bit.bnot(IN_FIRE)))
		local target = ConeTarget(me:EyePos(), cmd:GetViewAngles():Forward(), CV("hs2_ng_taser_range", 700), CV("hs2_ng_taser_cone", 6))
		if target then
			local desired = (KillerPos(target) - me:EyePos()):Angle()
			local current = cmd:GetViewAngles()
			local pitch = math.Clamp(math.AngleDifference(desired.p, current.p) * 0.015, -0.08, 0.08)
			local yaw = math.Clamp(math.AngleDifference(desired.y, current.y) * 0.015, -0.08, 0.08)
			cmd:SetViewAngles(Angle(current.p + pitch, current.y + yaw, current.r))
		end
		if shift and not prevShift then NetIn(3) end
	elseif watch then
		-- Q/E переключают камеры независимо от игровых биндов.
		if q and not prevQ then NetCam(1) end -- следующая камера
		if e and not prevE then NetCam(2) end -- предыдущая камера
		-- ночное видение камер переключает HS2_NGNightVisionKey ниже (ровно одно переключение на нажатие)
		-- Блокируем движение и мышь при просмотре камер
		cmd:ClearMovement()
		cmd:ClearButtons()
		cmd:SetMouseX(0)
		cmd:SetMouseY(0)
	end
	
	prevQ, prevE = q, e
	prevShift = shift
end)

-- r22: ночное видение камер — ровно одно переключение на одно нажатие F.
-- Раньше переключатель жил в CreateMove и сбрасывался, когда монитор на кадр «моргал»
-- (а CreateMove бывает несколько раз за кадр), поэтому одно нажатие щёлкало режим несколько раз.
local ngNVHeld, ngNVNext = false, 0
hook.Add("Think", "HS2_NGNightVisionKey", function()
	local me = LocalPlayer()
	if not IsValid(me) then return end
	local key = HS2_KeyFor and HS2_KeyFor(me, "hs2_key_flash") or KEY_F
	local down = isnumber(key) and key > 0 and input.IsButtonDown(key) or false
	if not down then ngNVHeld = false return end
	if ngNVHeld then return end
	ngNVHeld = true -- до отпускания клавиши больше не переключаем
	if vgui.GetKeyboardFocus() or gui.IsGameUIVisible() then return end
	if HS2_KitOf(me) ~= KIT or not me:Alive() or not Watching(me) then return end
	if CV("hs2_ng_cam_nightvision", 1) == 0 then return end
	local now = RealTime()
	if now < ngNVNext then return end
	ngNVNext = now + 0.25
	local on = not camNightVision:GetBool()
	if camNightVision.SetBool then
		camNightVision:SetBool(on)
	else
		RunConsoleCommand("hs2_ng_cam_nightvision_on", on and "1" or "0")
	end
	me:EmitSound("buttons/blip1.wav", 45, on and 115 or 85, 0.3)
end)

-- клавиша 2: короткое нажатие — монитор (или выход), удержание HOLD_PLACE сек — поставить камеру
local hold -- { t, key, placed }
KIT.Press[1] = function(ply)
	if Watching(ply) then return end
	HS2_KitSend(1)
end
KIT.Press[3] = function(ply)
	if Watching(ply) then return end
	HS2_KitSend(3)
end
KIT.Press[2] = function(ply)
	if Watching(ply) then NetCam(0) return end
	hold = { t = RealTime(), key = HS2_KeyFor(ply, "hs2_key_pill_2") }
end
hook.Add("Think", "HS2_NGHold2", function()
	if not hold then return end
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() or HS2_KitOf(me) ~= KIT then hold = nil return end
	local down = hold.key > 0 and input.IsButtonDown(hold.key)
	local held = RealTime() - hold.t
	if down and held >= HOLD_PLACE and not hold.placed then
		hold.placed = true
		NetCam(3)
	end
	if not down then
		if not hold.placed then HS2_KitSend(2) end
		hold = nil
	end
end)

KIT.HudPips = function(me)
	local pools = math.max(0, me:GetNWInt("HS2_NGPools", 0))
	local _, _, maxPools = CameraLimits(me)
	local left = Watching(me) and (me:GetNWFloat("HS2_NGWatchUntil", 0) - CurTime()) or me:GetNWFloat("HS2_NGPool", CV("hs2_ng_cam_time", 20))
	return pools, maxPools,
		string.format(HS2_TR("Камеры %d · %dс", "Cams %d · %ds"), me:GetNWInt("HS2_NGCamN", 0), math.ceil(math.max(0, left)))
end

--[[ модельки: фуражка (две PHX-детали, выкрашены), шокер и фонарь в руке ]]
local mdl, failedModels = {}, {}
local function M(key, path, fallback)
	local source = not failedModels[path] and util.IsValidModel(path) and path
		or (fallback and not failedModels[fallback] and util.IsValidModel(fallback) and fallback or nil)
	if not source then return nil end
	local m = mdl[key]
	if IsValid(m) and m.HS2_ModelPath == source then return m end
	if IsValid(m) then m:Remove() end
	m = ClientsideModel(source, RENDERGROUP_OPAQUE)
	if not IsValid(m) and fallback and source ~= fallback and util.IsValidModel(fallback) then
		failedModels[source] = true
		source = fallback
		m = ClientsideModel(source, RENDERGROUP_OPAQUE)
	end
	if not IsValid(m) then failedModels[source] = true return nil end
	m:SetNoDraw(true)
	m.HS2_ModelPath = source
	mdl[key] = m
	return m
end
local function Scaled(m, sx, sy, sz)
	local mat = Matrix()
	mat:Scale(Vector(sx, sy, sz))
	m:EnableMatrix("RenderMultiply", mat)
end
local function DrawTinted(m, pos, ang, col)
	m:SetRenderOrigin(pos)
	m:SetRenderAngles(ang)
	m:SetupBones()
	render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)
	render.ModelMaterialOverride(white)
	m:DrawModel()
	render.ModelMaterialOverride(nil)
	render.SetColorModulation(1, 1, 1)
end

local function Badge(col)
	local pts = { { x = 0, y = -9 }, { x = 7, y = -6 }, { x = 6, y = 3 }, { x = 0, y = 9 }, { x = -6, y = 3 }, { x = -7, y = -6 } }
	surface.SetDrawColor(INK)
	surface.DrawPoly({ { x = 0, y = -11 }, { x = 9, y = -7 }, { x = 8, y = 4 }, { x = 0, y = 11 }, { x = -8, y = 4 }, { x = -9, y = -7 } })
	surface.SetDrawColor(col)
	surface.DrawPoly(pts)
	surface.SetDrawColor(INK)
	surface.DrawRect(-1, -4, 2, 7)
	surface.DrawRect(-3, -2, 6, 2)
end

-- r19: всё крепится по кадру персонажа (HS2_AccFrame — кости/хитбоксы, учитывает масштаб модели)
KIT.Draw = function(ply, cosmeticOnly)
	local t = CurTime()
	local f = HS2_AccFrameFor and HS2_AccFrameFor(ply, ID)
	if not f then return end
	local s = f.s
	local crown, visor = M("crown", "models/hunter/misc/sphere025x025.mdl"), M("visor", "models/hunter/plates/plate025x025.mdl")
	if IsValid(crown) and IsValid(visor) and f.head then
		Scaled(crown, 0.82 * s, 0.82 * s, 0.42 * s)
		Scaled(visor, 0.42 * s, 0.62 * s, 0.5 * s)
		local hu = f.headUp or f.up
		local base = f.fwd:AngleEx(hu)
		local top = f.head - hu * 0.6 * s + f.fwd * 0.4 * s
		DrawTinted(crown, top, base, NAVY)
		local va = Angle(base.p, base.y, base.r)
		va:RotateAroundAxis(va:Right(), -12)
		DrawTinted(visor, top + f.fwd * 4.6 * s - hu * 1.2 * s, va, INK)
		-- кокарда на фуражке
		render.CullMode(MATERIAL_CULLMODE_NONE)
		cam.Start3D2D(top + f.fwd * 4.9 * s + hu * 1 * s, HS2_AccPlane(f, f.fwd), 0.13 * s)
			draw.NoTexture()
			Badge(GOLD)
		cam.End3D2D()
		render.CullMode(MATERIAL_CULLMODE_CCW)
	end
	-- жетон на груди (на поверхности груди, а не внутри)
	if f.chest then
		render.CullMode(MATERIAL_CULLMODE_NONE)
		cam.Start3D2D(f.chest + f.fwd * 0.6 * s - f.right * 3.5 * s + f.up * 3 * s, HS2_AccPlane(f, f.fwd), 0.2 * s)
			draw.NoTexture()
			Badge(GOLD)
		cam.End3D2D()
		render.CullMode(MATERIAL_CULLMODE_CCW)
	end
	if cosmeticOnly then return end
	-- в руке: шокер (прицел) или фонарь (вспышка)
	local src = HS2_AccEnt and HS2_AccEnt(ply) or ply
	local rb = src:LookupBone("ValveBiped.Bip01_R_Hand")
	if not rb then return end
	local pos, a = src:GetBonePosition(rb)
	if not pos then return end
	local aim = ply:EyeAngles()
	if Aiming(ply) then
		local g = M("taser", "models/realistic_police/taser/w_taser.mdl", "models/weapons/w_pistol.mdl")
		if IsValid(g) then
			g:SetModelScale(math.Clamp(s, 0.5, 2), 0)
			g:SetRenderOrigin(pos + a:Forward() * 4 * s + a:Right() * 1.5 * s)
			g:SetRenderAngles(Angle(aim.p, aim.y, 0))
			g:SetupBones()
			g:DrawModel()
		end
	elseif ply:GetNWFloat("HS2_NGFlashUntil", 0) > t then
		local fl = M("torch", "models/lamps/torch.mdl")
		if IsValid(fl) then
			fl:SetModelScale(math.Clamp(s, 0.5, 2), 0)
			fl:SetRenderOrigin(pos + a:Forward() * 4 * s)
			fl:SetRenderAngles(Angle(aim.p, aim.y, 0))
			fl:SetupBones()
			fl:DrawModel()
		end
	end
end

timer.Create("HS2_NGModelGC", 10, 0, function()
	local any = false
	for _, p in ipairs(player.GetAll()) do if HS2_KitOf(p) == KIT then any = true break end end
	if any then return end
	for k, m in pairs(mdl) do
		if IsValid(m) then m:Remove() end
		mdl[k] = nil
	end
end)

--[[ эффекты: дротик с проводом, искры, луч фонаря ]]
local shots = {}  -- { from, to, t0, dur, hit, owner }
local flashes = {} -- { ply, from, to, t0 }

hook.Add("HS2_ClientCharacterFXReset", "HS2_NGFX", function(_, roundEnded)
	hold = nil
	if roundEnded then shots, flashes = {}, {} end
end)

net.Receive("HS2_NGFX", function()
	local kind = net.ReadUInt(3)
	local ent = net.ReadEntity()
	local a, b = net.ReadVector(), net.ReadVector()
	local hit = net.ReadBool()
	if not HS2_WH_RoundActive() then return end
	if kind == 1 then
		shots[#shots + 1] = { from = a, to = b, t0 = CurTime(), dur = math.Clamp(a:Distance(b) / 2600, 0.05, 0.5), hit = hit, owner = ent }
	elseif kind == 2 then
		local ed = EffectData()
		ed:SetOrigin(a)
		ed:SetNormal(Vector(0, 0, 1))
		util.Effect("StunstickImpact", ed)
	elseif kind == 3 then
		surface.PlaySound(SND.sting)
	elseif kind == 4 then
		flashes[#flashes + 1] = { ply = ent, from = a, to = b, t0 = CurTime() }
	end
end)

local function Zig(from, to, n, amp, seed, alpha)
	render.StartBeam(n + 1)
	for i = 0, n do
		local f = i / n
		local p = LerpVector(f, from, to)
		if i > 0 and i < n then
			p = p + Vector(math.sin(seed + i * 3.1) , math.cos(seed + i * 2.3), math.sin(seed * 1.7 + i)) * amp
		end
		render.AddBeam(p, 1.8, f, Color(170, 210, 255, alpha or 255))
	end
	render.EndBeam()
end

hook.Add("PostDrawTranslucentRenderables", "HS2_NGFX", function(depth, sky)
	if depth or sky or not HS2_WH_RoundActive() then return end
	local t = CurTime()
	for i = #shots, 1, -1 do
		local s = shots[i]
		local e = t - s.t0
		local life = s.dur + (s.hit and 0.7 or 0.25)
		if e > life then
			table.remove(shots, i)
		else
			local f = math.Clamp(e / s.dur, 0, 1)
			local tip = LerpVector(f, s.from, s.to)
			local from = s.from
			if IsValid(s.owner) then
				local rb = s.owner:LookupBone("ValveBiped.Bip01_R_Hand")
				if rb then from = s.owner:GetBonePosition(rb) or from end
			end
			render.SetMaterial(beamMat)
			local opacity = math.Clamp((life - e) / 0.22, 0, 1)
			Zig(from, tip, 10, (f >= 1 and s.hit) and 2.4 or 1, t * 24, 235 * opacity)
			render.SetMaterial(glow)
			render.DrawSprite(tip, 9, 9, Color(200, 230, 255, 230 * opacity))
			if f >= 1 and s.hit then render.DrawSprite(tip, 27 + math.sin(t * 26) * 4, 27, Color(120, 180, 255, 140 * opacity)) end
		end
	end
	for i = #flashes, 1, -1 do
		local fl = flashes[i]
		local e = t - fl.t0
		if e > 0.6 then
			table.remove(flashes, i)
		else
			local a = 1 - e / 0.6
			render.SetMaterial(glow)
			render.DrawSprite(fl.from, 60 * a + 10, 60 * a + 10, Color(255, 245, 210, 200 * a))
			render.DrawSprite(LerpVector(0.15, fl.from, fl.to), 140 * a, 140 * a, Color(255, 240, 200, 60 * a))
		end
	end
	-- активная камера мигает красным (видно всем — киллер понимает, что за ним смотрят). Моделей камер нет.
	for _, p in ipairs(player.GetAll()) do
		if Watching(p) then
			local cp = p:GetNWVector("HS2_NGCamPos", vector_origin)
			if cp ~= vector_origin and math.floor(t * 2) % 2 == 0 and not (p == LocalPlayer()) then
				render.SetMaterial(glow)
				render.DrawSprite(cp, 18, 18, Color(255, 40, 30, 230))
			end
		end
		-- провод шокера: от руки охранника до киллера, пока он держит
		local k = p:GetNWEntity("HS2_NGTetherEnt")
		if HS2_WH_IsRoundPlayer(k, TEAM_HS_KILLER) and HS2_WH_IsLiveSurvivor(p)
			and p:GetNWFloat("HS2_NGTetherUntil", 0) > t then
			local src = HS2_AccEnt and HS2_AccEnt(p) or p
			local rb = src:LookupBone("ValveBiped.Bip01_R_Hand")
			local from = rb and src:GetBonePosition(rb) or p:WorldSpaceCenter()
			render.SetMaterial(beamMat)
			Zig(from, KillerPos(k), 12, 1.5 + math.sin(t * 30) * 0.8, t * 25 + p:EntIndex())
		end
	end
	-- свои камеры: маленькие метки (видно только охраннику) + «призрак» будущей камеры при удержании 2
	local me = LocalPlayer()
	if IsValid(me) and HS2_KitOf(me) == KIT and me:Alive() and not Watching(me) then
		render.SetMaterial(glow)
		for _, c in ipairs(CAMS) do
			render.DrawSprite(c.pos, 10, 10, Color(120, 220, 140, 160))
		end
		if hold and not hold.placed and RealTime() - hold.t > 0.12 then
			local pos, yaw, pitch = CamSpot(me)
			local col = pos and Color(120, 220, 140, 220) or Color(230, 80, 60, 200)
			if not pos then
				local tr = me:GetEyeTrace()
				pos = tr.HitPos
			else
				render.SetColorMaterial()
				render.DrawLine(pos, pos + Angle(pitch, yaw, 0):Forward() * 40, col, true)
			end
			render.SetMaterial(glow)
			render.DrawSprite(pos, 22 + math.sin(t * 10) * 4, 22, col)
		end
	end
end)

-- свет от вспышки фонаря (мягкий, без засвета)
hook.Add("Think", "HS2_NGFlashLight", function()
	if not HS2_WH_RoundActive() then return end
	local t = CurTime()
	for _, fl in ipairs(flashes) do
		local e = t - fl.t0
		if e < 0.4 then
			local dl = DynamicLight(9000 + (IsValid(fl.ply) and fl.ply:EntIndex() or 0))
			if dl then
				dl.pos = LerpVector(0.25, fl.from, fl.to)
				dl.r, dl.g, dl.b = 255, 240, 200
				dl.brightness = 2 * (1 - e / 0.4)
				dl.size = 500
				dl.decay = 1500
				dl.dietime = t + 0.1
			end
		end
	end
end)

--[[ ОСЛЕПЛЕНИЕ (у киллера): тёмно-серая пелена, без белого. Плавно наползает и плавно сходит. ]]
hook.Add("RenderScreenspaceEffects", "HS2_NGBlind", function()
	local me = LocalPlayer()
	if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(me, TEAM_HS_KILLER) then return end
	local untilT = me:GetNWFloat("HS2_BlindUntil", 0)
	local now = CurTime()
	if untilT <= now then return end
	local len = math.max(0.5, me:GetNWFloat("HS2_BlindLen", 3))
	local since = now - (untilT - len)
	local k = math.Clamp(since / 0.25, 0, 1) * math.Clamp((untilT - now) / 0.8, 0, 1)
	DrawColorModify({ ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
		["$pp_colour_brightness"] = -0.35 * k, ["$pp_colour_contrast"] = 1 - 0.7 * k, ["$pp_colour_colour"] = 1 - k,
		["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0 })
	cam.Start2D()
		surface.SetDrawColor(22, 22, 26, 245 * k)
		surface.DrawRect(0, 0, ScrW(), ScrH())
		-- тусклые «пятна» в глазах (послесвечение, тёмно-фиолетовые, не яркие)
		draw.NoTexture()
		for i = 1, 5 do
			local x = ScrW() * (0.5 + math.sin(now * 0.7 + i * 1.9) * 0.25)
			local y = ScrH() * (0.5 + math.cos(now * 0.5 + i * 2.7) * 0.2)
			local r = ScrH() * (0.06 + 0.03 * math.sin(now + i))
			local pts = {}
			for j = 0, 15 do
				local a = j / 16 * math.pi * 2
				pts[#pts + 1] = { x = x + math.cos(a) * r, y = y + math.sin(a) * r }
			end
			surface.SetDrawColor(60, 46, 70, 40 * k)
			surface.DrawPoly(pts)
		end
	cam.End2D()
end)

--[[ МОНИТОР КАМЕР ]]
-- r19: вид двигается ТОЛЬКО мышью (без автоповорота)
local pan = { y = 0, p = 0 }
local lastCam, switchT = 0, 0

hook.Add("InputMouseApply", "HS2_NGCamPan", function(cmd, x, y)
	local me = LocalPlayer()
	if not IsValid(me) or not Watching(me) then return end
	local s = GetConVarNumber("sensitivity") * 0.022
	pan.y = math.Clamp(pan.y - x * s, -75, 75)
	pan.p = math.Clamp(pan.p + y * s, -35, 40)
	cmd:SetMouseX(0)
	cmd:SetMouseY(0)
	return true
end)

local function CurCam(me)
	local i = me:GetNWInt("HS2_NGCam", 1)
	if i ~= lastCam then lastCam, switchT, pan.y, pan.p = i, RealTime(), 0, 0 end
	local c = CAMS[i]
	if not c then
		local pos = me:GetNWVector("HS2_NGCamPos", vector_origin)
		if pos ~= vector_origin then
			local ang = me:GetNWAngle("HS2_NGCamAng", angle_zero)
			c = { pos = pos, yaw = ang.y, pitch = ang.p }
		end
	end
	return c, i
end
local function CamAng(c) return Angle(math.Clamp(c.pitch + pan.p, -80, 80), c.yaw + pan.y, 0) end
local function CameraSees(c, target)
	if not c or not IsValid(target) then return false end
	local pos = KillerPos(target)
	local offset = (pos - c.pos):Angle()
	local view = CamAng(c)
	if math.abs(math.AngleDifference(offset.y, view.y)) > 40 or math.abs(math.NormalizeAngle(offset.p - view.p)) > 30 then return false end
	local range = RevealParams()
	if pos:DistToSqr(c.pos) > range * range then return false end
	local tr = util.TraceLine({ start = c.pos, endpos = pos, mask = MASK_SOLID_BRUSHONLY })
	return not tr.Hit
end

hook.Add("CalcView", "HS2_NGCamView", function(ply, pos, ang, fov)
	if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
	if ply ~= LocalPlayer() or not Watching(ply) then return end
	local c = CurCam(ply)
	if not c then return end
	return { origin = c.pos, angles = CamAng(c), fov = 80, drawviewer = true }
end)
hook.Add("ShouldDrawLocalPlayer", "HS2_NGCamView", function(ply)
	if Watching(ply) and CAMS[ply:GetNWInt("HS2_NGCam", 1)] then return true end
end)
hook.Add("PreDrawViewModel", "HS2_NGCamView", function()
	local me = LocalPlayer()
	if IsValid(me) and Watching(me) then return true end
end)

-- На сервере сохраняется только время следующей проверки heartbeats камеры.
local nextMarkSend = 0
local markTrack = nil
hook.Add("Think", "HS2_NGSpot", function()
	local me = LocalPlayer()
	if not IsValid(me) or not Watching(me) or HS2_KitOf(me) ~= KIT then markTrack = nil return end
	local markKey = HS2_KeyFor and HS2_KeyFor(me, "hs2_key_pill_r") or KEY_R
	if markKey <= 0 or not input.IsButtonDown(markKey) then markTrack = nil return end
	local c = CurCam(me)
	if not c then return end
	local now = CurTime()
	if me:GetNWFloat("HS2_NGMarkCDUntil", 0) > now then markTrack = nil me:SetNWFloat("HS2_NGMarkStart", 0) return end
	if now < nextMarkSend then return end
	local range, pitchTol, yawTol, cone, hold = RevealParams()
	local target = ConeTarget(c.pos, CamAng(c):Forward(), range, cone)
	if not IsValid(target) or target:GetNWFloat("HS2_NGExposedUntil", 0) > now then markTrack = nil return end
	local viewAng = CamAng(c)
	if not CanMarkTarget(c, target, viewAng) then markTrack = nil return end
	if not markTrack or markTrack.target ~= target then
		markTrack = { target = target, start = now }
		me:SetNWFloat("HS2_NGMarkStart", now) -- r22: полоска прогресса метки в HUD (раньше стояло до поиска цели и сыпало ошибками)
	end
	nextMarkSend = now + 0.15
	net.Start("HS2_NGMark")
	net.WriteEntity(target)
	net.WriteAngle(CamAng(c))
	net.SendToServer()
end)

local function DrawMarkProgress()
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() or not Watching(me) or HS2_KitOf(me) ~= KIT then return end
	if me:GetNWFloat("HS2_NGMarkCDUntil", 0) > CurTime() then return end
	
	-- Проверяем, зажата ли клавиша R
	local markKey = HS2_KeyFor and HS2_KeyFor(me, "hs2_key_pill_r") or KEY_R
	if markKey <= 0 or not input.IsButtonDown(markKey) then return end
	
	local c = CurCam(me)
	if not c then return end
	
	local range, pitchTol, yawTol, cone, hold = RevealParams()
	local target = ConeTarget(c.pos, CamAng(c):Forward(), range, cone)
	
	if not IsValid(target) then return end
	
	-- Считаем прогресс на стороне клиента для плавности
	-- (Сервер подтверждает, но полоска должна двигаться мгновенно)
	local startT = me:GetNWFloat("HS2_NGMarkStart", 0)
	if startT == 0 then startT = CurTime() end
	local progress = math.Clamp((CurTime() - startT) / hold, 0, 1)
	
	local pos = KillerPos(target)
	local sp = pos:ToScreen()
	if not sp.visible then return end
	
	-- РИСОВАНИЕ ПОЛОСКИ
	local barW, barH = 100, 12
	local bx, by = sp.x - barW / 2, sp.y + 30
	
	-- Фон полоски (черный полупрозрачный)
	draw.RoundedBox(4, bx, by, barW, barH, Color(0, 0, 0, 200))
	
	-- Сама заполняющаяся часть (Ярко-оранжевая/желтая)
	draw.RoundedBox(4, bx + 2, by + 2, (barW - 4) * progress, barH - 4, Color(255, 165, 0, 255))
	
	-- Обводка полоски
	surface.SetDrawColor(255, 255, 255, 150)
	surface.DrawOutlinedRect(bx, by, barW, barH, 1)
	
	-- Текст над полоской
	draw.SimpleTextOutlined(HS2_TR("МАРКИРОВКА...", "MARKING...", "MARCANDO..."), "HS2_NGMonoS", sp.x, by - 15, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0))
	
	-- Дополнительный эффект: пульсирующий круг вокруг киллера
	local pulse = 10 + math.sin(CurTime() * 10) * 5
	surface.SetDrawColor(255, 165, 0, 100)
	surface.DrawCircle(sp.x, sp.y, pulse)
end


hook.Add("RenderScreenspaceEffects", "HS2_NGCamLook", function()
	local me = LocalPlayer()
	if not IsValid(me) or not Watching(me) then return end
	local st = math.Clamp(1 - (RealTime() - switchT) / 0.35, 0, 1)
	if CV("hs2_ng_cam_nightvision", 1) ~= 0 and camNightVision:GetBool() then
		DrawColorModify({ ["$pp_colour_addr"] = 0.015, ["$pp_colour_addg"] = 0.07, ["$pp_colour_addb"] = 0.01,
			["$pp_colour_brightness"] = 0.08, ["$pp_colour_contrast"] = 1.15, ["$pp_colour_colour"] = 0.65,
			["$pp_colour_mulr"] = 0.02, ["$pp_colour_mulg"] = 0.12, ["$pp_colour_mulb"] = 0.01 })
	end
	cam.Start2D()
		local w, h = ScrW(), ScrH()
		surface.SetDrawColor(0, 0, 0, 40)
		for y = 0, h, 4 do surface.DrawRect(0, y, w, 1) end
		-- помехи при переключении
		if st > 0 then
			surface.SetDrawColor(70, 74, 70, 230 * st)
			surface.DrawRect(0, 0, w, h)
		end
		for _ = 1, 60 + math.floor(st * 400) do
			local g = math.random(90, 200)
			surface.SetDrawColor(g, g, g, 30 + st * 120)
			surface.DrawRect(math.random(0, w), math.random(0, h), math.random(1, 3), 1)
		end
		-- виньетка
		for i = 0, 7 do
			surface.SetDrawColor(0, 0, 0, 22)
			local m = i * h * 0.012
			surface.DrawRect(0, 0, w, m) surface.DrawRect(0, h - m, w, m)
			surface.DrawRect(0, 0, m, h) surface.DrawRect(w - m, 0, m, h)
		end
	cam.End2D()
end)

local function Box(x, y, w, h, seed, col, a)
	draw.NoTexture()
	surface.SetDrawColor(0, 0, 0, 120 * a)
	if HS2_HandPoly then surface.DrawPoly(HS2_HandPoly(x + 3, y + 3, w, h, seed, 2)) else surface.DrawRect(x + 3, y + 3, w, h) end
	surface.SetDrawColor(col.r, col.g, col.b, (col.a or 255) * a)
	if HS2_HandPoly then surface.DrawPoly(HS2_HandPoly(x, y, w, h, seed + 1, 2)) else surface.DrawRect(x, y, w, h) end
end

local function KillerScreenBounds(killer)
	local ent = killer
	local pill = HS2.GetPillEnt and HS2.GetPillEnt(killer)
	if IsValid(pill) then
		ent = pill
		if isfunction(pill.GetPuppet) then
			local puppet = pill:GetPuppet()
			if IsValid(puppet) then ent = puppet end
		end
	end

	local mins, maxs = ent:WorldSpaceAABB()
	local minX, minY, maxX, maxY, visible = math.huge, math.huge, -math.huge, -math.huge, false
	for _, x in ipairs({ mins.x, maxs.x }) do
		for _, y in ipairs({ mins.y, maxs.y }) do
			for _, z in ipairs({ mins.z, maxs.z }) do
				local point = Vector(x, y, z):ToScreen()
				if point.visible then
					visible = true
					minX, minY = math.min(minX, point.x), math.min(minY, point.y)
					maxX, maxY = math.max(maxX, point.x), math.max(maxY, point.y)
				end
			end
		end
	end

	if visible then
		local width = math.Clamp(maxX - minX + 16, 40, 180)
		local height = math.Clamp(maxY - minY + 16, 54, 220)
		return (minX + maxX) * 0.5, (minY + maxY) * 0.5, width, height
	end

	local point = KillerPos(killer):ToScreen()
	if point.visible then return point.x, point.y, 40, 54 end
end

hook.Add("PostRenderVGUI", "HS2_NGMonitor", function()
	local me = LocalPlayer()
	if not IsValid(me) or not Watching(me) then return end
	local c, idx = CurCam(me)
	if not c then return end
	local w, h = ScrW(), ScrH()
	local left = me:GetNWFloat("HS2_NGWatchUntil", 0) - CurTime()
	local _, total = CameraLimits(me)
	-- верх: CAM N + REC
	local camCount = math.max(#CAMS, me:GetNWInt("HS2_NGCamN", 0))
	draw.SimpleText(string.format(HS2_TR("КАМ %02d / %02d", "CAM %02d / %02d", "CAM %02d / %02d"), idx, camCount), "HS2_NGMono", 40, 34, Color(220, 235, 220, 230))
	if math.floor(RealTime() * 1.6) % 2 == 0 then
		draw.NoTexture()
		surface.SetDrawColor(RED)
		local pts = {}
		for j = 0, 11 do local a = j / 12 * math.pi * 2 pts[#pts + 1] = { x = 52 + math.cos(a) * 8, y = 34 + 50 + math.sin(a) * 8 } end
		surface.DrawPoly(pts)
	end
	draw.SimpleText(HS2_TR("РЕК", "REC", "REC"), "HS2_NGMono", 68, 34 + 50, Color(220, 235, 220, 230), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	local nightVision = CV("hs2_ng_cam_nightvision", 1) ~= 0 and camNightVision:GetBool()
	local visionLabel = nightVision
		and HS2_TR("НОЧНОЕ ВИДЕНИЕ ВКЛ. · F — ПЕРЕКЛЮЧИТЬ", "NIGHT VISION ON · F TOGGLE", "VISÃO NOTURNA LIGADA · F ALTERNA", "VISIÓN NOCTURNA ACTIVADA · F PARA CAMBIAR")
		or HS2_TR("НОЧНОЕ ВИДЕНИЕ ВЫКЛ. · F — ПЕРЕКЛЮЧИТЬ", "NIGHT VISION OFF · F TOGGLE", "VISÃO NOTURNA DESLIGADA · F ALTERNA", "VISIÓN NOCTURNA DESACTIVADA · F PARA CAMBIAR")
	draw.SimpleText(visionLabel, "HS2_NGMonoS", 40, 34 + 82,
		nightVision and Color(120, 255, 150, 235) or Color(180, 180, 180, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	-- таймер сеанса
	local forsaken = GetConVarString("hs2_hud_skin") == "forsaken"
	local timerX = forsaken and 40 or w - 40
	local timerY = forsaken and 150 or 34
	local timerAlign = forsaken and TEXT_ALIGN_LEFT or TEXT_ALIGN_RIGHT
	draw.SimpleText(string.format("%02d:%02d", math.floor(math.max(0, left) / 60), math.ceil(math.max(0, left)) % 60), "HS2_NGMono", timerX, timerY, Color(220, 235, 220, 230), timerAlign)
	local bw = math.floor(w * 0.22)
	local barX = forsaken and 40 or w - 40 - bw
	surface.SetDrawColor(0, 0, 0, 160)
	surface.DrawRect(barX, timerY + 44, bw, 8)
	surface.SetDrawColor(left < 5 and RED or GRN)
	surface.DrawRect(barX, timerY + 44, bw * math.Clamp(left / total, 0, 1), 8)
	for _, killer in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
		if killer:Alive() and killer:GetNWFloat("HS2_NGExposedUntil", 0) > CurTime() and CameraSees(c, killer) then
			local sx, sy, markerW, markerH = KillerScreenBounds(killer)
			if sx then
				surface.SetDrawColor(255, 55, 35, 235)
				surface.DrawOutlinedRect(sx - markerW / 2, sy - markerH / 2, markerW, markerH, 2)
				draw.SimpleTextOutlined(HS2_TR("КИЛЛЕР", "KILLER"), "HS2_NGMonoS", sx, sy - markerH / 2 - 12,
					Color(255, 90, 65), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, Color(0, 0, 0, 220))
			end
		end
	end
	-- карта камер (как в FNAF): точки по XY, текущая подсвечена, «ВЫ» — где стоит охранник
	local pw, ph = math.floor(h * 0.34), math.floor(h * 0.26)
	local px, py = forsaken and 40 or w - pw - 40, h - ph - 70
	Box(px, py, pw, ph, 7301, PAPER, 0.92)
	local minx, miny, maxx, maxy = math.huge, math.huge, -math.huge, -math.huge
	local pts = { me:GetPos() }
	for _, cc in ipairs(CAMS) do pts[#pts + 1] = cc.pos end
	for _, p in ipairs(pts) do
		minx, miny = math.min(minx, p.x), math.min(miny, p.y)
		maxx, maxy = math.max(maxx, p.x), math.max(maxy, p.y)
	end
	local sx, sy = math.max(1, maxx - minx), math.max(1, maxy - miny)
	local function Map(p)
		return px + 30 + (p.x - minx) / sx * (pw - 60), py + 26 + (1 - (p.y - miny) / sy) * (ph - 52)
	end
	for i, cc in ipairs(CAMS) do
		local x, y = Map(cc.pos)
		local cur = i == idx
		Box(x - 26, y - 11, 52, 22, 7400 + i * 3, cur and YEL or Color(120, 130, 120), 1)
		draw.SimpleText(HS2_TR("КАМ", "CAM", "CAM") .. i, "HS2_NGMonoS", x, y, INK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	local mx, my = Map(me:GetPos())
	draw.NoTexture()
	surface.SetDrawColor(RED)
	surface.DrawRect(mx - 4, my - 4, 8, 8)
	draw.SimpleText(HS2_TR("ВЫ", "YOU"), "HS2_NGMonoS", mx, my + 6, RED, TEXT_ALIGN_CENTER)
	-- подсказка
	local markName = HS2_KeyName and HS2_KeyName(HS2_KeyFor(me, "hs2_key_pill_r")) or "R"
	local hint = HS2_TR("Q / E — переключить камеру   ·   мышь — повернуть   ·   2 — выйти   ·   удерживай " .. markName .. " на киллере для метки   ·   ты стоишь на месте!",
		"Q / E — switch camera   ·   mouse — look   ·   2 — exit   ·   hold " .. markName .. " on a killer to mark   ·   you're standing still!",
		"Q / E — trocar câmera   ·   mouse — olhar   ·   2 — sair   ·   segure " .. markName .. " sobre um assassino para marcar   ·   você está parado!",
		"Q / E — cambiar cámara   ·   ratón — mirar   ·   2 — salir   ·   mantén " .. markName .. " sobre un asesino para marcar   ·   ¡estás quieto!")
	surface.SetFont("HS2_NGMonoS")
	local tw = surface.GetTextSize(hint)
	Box(w / 2 - tw / 2 - 16, h - 52, tw + 32, 32, 7501, Color(20, 24, 20, 200), 1)
	draw.SimpleText(hint, "HS2_NGMonoS", w / 2, h - 36, Color(220, 235, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	DrawMarkProgress()
end)

--[[ ПРИЦЕЛ ШОКЕРА ]]
local function Ring(x, y, r, thick, col, seg, frac, rot)
	seg, frac, rot = seg or 32, frac or 1, rot or 0
	surface.SetDrawColor(col)
	local n = math.max(1, math.floor(seg * frac))
	for i = 0, n - 1 do
		local a1 = rot + i / seg * math.pi * 2 - math.pi / 2
		local a2 = rot + (i + 1) / seg * math.pi * 2 - math.pi / 2
		local c1, s1, c2, s2 = math.cos(a1), math.sin(a1), math.cos(a2), math.sin(a2)
		surface.DrawPoly({
			{ x = x + c1 * r, y = y + s1 * r }, { x = x + c2 * r, y = y + s2 * r },
			{ x = x + c2 * (r - thick), y = y + s2 * (r - thick) }, { x = x + c1 * (r - thick), y = y + s1 * (r - thick) },
		})
	end
end

hook.Add("HUDPaint", "HS2_NGAim", function()
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() or not Aiming(me) or HS2_KitOf(me) ~= KIT then return end
	local w, h = ScrW(), ScrH()
	local cx, cy = w / 2, h / 2
	local now = CurTime()
	local s1, s2, s3 = Stages()
	local hs = me:GetNWFloat("HS2_NGHoldStart", 0)
	local held = hs > 0 and (now - hs) or 0
	local stage = hs > 0 and StageOf(held) or 0
	local range, cone = CV("hs2_ng_taser_range", 700), CV("hs2_ng_taser_cone", 6)
	-- радиус круга конуса на экране
	local vf = 2 * math.atan(math.tan(math.rad(me:GetFOV()) / 2) * 3 / 4)
	local rr = math.Clamp(h / 2 * math.tan(math.rad(cone)) / math.tan(vf / 2), 14, h * 0.4)
	draw.NoTexture()
	Ring(cx + 2, cy + 2, rr, 3, Color(0, 0, 0, 120), 40)
	Ring(cx, cy, rr, 3, Color(PAPER.r, PAPER.g, PAPER.b, 200), 40)
	-- заряд: 3 ступени — три дуги (каждая заполняется до своего порога)
	local bounds = { { 0, s1 }, { s1, s2 }, { s2, s3 } }
	for i = 1, 3 do
		local a0, a1 = (i - 1) / 3, i / 3
		local f = math.Clamp((held - bounds[i][1]) / math.max(0.01, bounds[i][2] - bounds[i][1]), 0, 1)
		local rot = a0 * math.pi * 2 + 0.06
		Ring(cx, cy, rr + 9, 5, Color(0, 0, 0, 110), 36, 1 / 3 - 0.02, rot)
		if f > 0 then Ring(cx, cy, rr + 9, 5, STAGE_COL[i], 36, (1 / 3 - 0.02) * f, rot) end
		local mid = (a0 + a1) / 2 * math.pi * 2 - math.pi / 2
		draw.SimpleText(tostring(i), "HS2_ScoreSmall", cx + math.cos(mid) * (rr + 26), cy + math.sin(mid) * (rr + 26),
			stage >= i and STAGE_COL[i] or Color(PAPER.r, PAPER.g, PAPER.b, 140), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	surface.SetDrawColor(PAPER)
	surface.DrawRect(cx - 1, cy - 8, 2, 16)
	surface.DrawRect(cx - 8, cy - 1, 16, 2)
	-- захват цели (та же проверка, что на сервере)
	local k = ConeTarget(me:EyePos(), me:GetAimVector(), range, cone)
	if k then
		local sp = KillerPos(k):ToScreen()
		if sp.visible then
			Ring(sp.x, sp.y, 30, 4, stage > 0 and STAGE_COL[stage] or Color(255, 160, 60), 24, 1, now * 3)
			Ring(sp.x, sp.y, 20, 2, Color(255, 255, 255, 160), 6, 1, -now * 5)
		end
	end
	-- дальность до точки прицела
	local tr = util.TraceLine({ start = me:EyePos(), endpos = me:EyePos() + me:GetAimVector() * 4000, filter = me, mask = MASK_SHOT })
	local d = tr.HitPos:Distance(me:EyePos())
	local inR = d <= range
	local txt = string.format(HS2_TR("%d м / макс. %d м", "%d m / max %d m"), math.Round(d * 0.01905), math.Round(range * 0.01905))
	draw.SimpleText(txt, "HS2_ScoreSmall", cx + 2, cy + rr + 42, Color(0, 0, 0, 160), TEXT_ALIGN_CENTER)
	draw.SimpleText(txt, "HS2_ScoreSmall", cx, cy + rr + 40, inR and PAPER or Color(200, 120, 110), TEXT_ALIGN_CENTER)
	local hint
	if hs <= 0 then
		hint = HS2_TR("Нажми 1 — поднять шокер и копить заряд · нажми 1 снова — выстрел · Shift — отмена", "Press 1 to raise and charge · press 1 again to fire · Shift to cancel")
	elseif stage == 0 then
		hint = HS2_TR("ЗАРЯД... нажми 1 для выстрела", "CHARGING... press 1 to fire")
	else
		hint = string.format(HS2_TR("Ступень %d — нажми 1 для выстрела", "Stage %d — press 1 to fire"), stage)
	end
	draw.SimpleText(hint, "HS2_ScoreSmall", cx, cy + rr + 66, stage > 0 and STAGE_COL[stage] or PAPER, TEXT_ALIGN_CENTER)
end)

hook.Add("HUDPaint", "HS2_NGRevealNotice", function()
	local notice = HS2_NGRevealNotice
	if not notice or notice.endT <= CurTime() then HS2_NGRevealNotice = nil return end
	local left = notice.endT - CurTime()
	local me = LocalPlayer()
	local spotted = IsValid(me) and notice.target == me
	if spotted and GetConVarString("hs2_hud_skin") == "forsaken" then return end
	local text = spotted and HS2_TR("ВАС ЗАСЕКЛИ · ", "YOU HAVE BEEN SPOTTED · ")
		or HS2_TR("КИЛЛЕР ЗАСВЕЧЕН · ", "KILLER EXPOSED · ")
	draw.SimpleTextOutlined(
		text .. math.ceil(left) .. HS2_TR(" сек", " sec"),
		"HS2_NGMono", ScrW() / 2, 72, Color(255, 75, 55), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 230))
end)

-- провод: охраннику — сколько ещё держит
hook.Add("HUDPaint", "HS2_NGTether", function()
	if GetConVarString("hs2_hud_skin") == "forsaken" then return end
	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() then return end
	local left = me:GetNWFloat("HS2_NGTetherUntil", 0) - CurTime()
	if left <= 0 or not IsValid(me:GetNWEntity("HS2_NGTetherEnt")) then return end
	draw.SimpleText(string.format(HS2_TR("Провод держит: %.1f сек", "Wire holds: %.1f s"), left), "HS2_ScoreSmall", ScrW() / 2, ScrH() * 0.72, STAGE_COL[1], TEXT_ALIGN_CENTER)
end)

HS2_RegisterKit(ID, KIT)
