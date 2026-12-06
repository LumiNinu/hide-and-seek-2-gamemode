--[[ HS2 r14: движение без потери скорости в прыжке и приседе (общий файл: сервер + предсказание клиента) ]]

local function Active()
	return GetGlobalInt("HS2_State", 0) == 1
end

local function CVF(name, def)
	local cv = GetConVar(name)
	return cv and cv:GetFloat() or def
end

local function SafeKmhToU(v)
	if HS2_KmhToU then return HS2_KmhToU(v) end
	return v / 3.6 / 0.01905
end

local EMOTE_SPEED = SafeKmhToU(10)
local EMOTE_MOVE = {}
local function Emoting(ply)
	return HS2_IsEmoting and HS2_IsEmoting(ply) or ply:GetNWString("HS2_Emote", "") ~= ""
end
local function StopBlockedEmote(ply)
	if SERVER and HS2.EmoteStop then HS2.EmoteStop(ply) end
end
local function EmoteWish(mv)
	local f, s = mv:GetForwardSpeed(), mv:GetSideSpeed()
	local ang = Angle(0, mv:GetMoveAngles().y, 0)
	local wish = ang:Forward() * f + ang:Right() * s
	if wish:Length2DSqr() < 0.01 then
		mv:SetForwardSpeed(0)
		mv:SetSideSpeed(0)
		return Vector()
	end
	wish = wish:GetNormalized() * EMOTE_SPEED
	mv:SetForwardSpeed(wish:Dot(ang:Forward()))
	mv:SetSideSpeed(wish:Dot(ang:Right()))
	return wish
end

function HS2_MoveStamina(ply)
	if CVF("hs2_stamina_enabled", 1) == 0 then return 1 end
	return ply:GetNWFloat("HS2_Stamina", 1)
end

local function CostumePill(ply)
	local pill = ply.pk_pill_ent
	if not IsValid(pill) then return nil, false end
	return pill, istable(pill.formTable) and pill.formTable.type == "phys"
end

-- Единый расчёт приседа: роль -> общий override пиллов -> особенности формы.
function HS2_GetCrouchSpeeds(ply)
	local pill = ply.pk_pill_ent
	local ft = IsValid(pill) and pill.formTable or nil
	if ft and isfunction(ft.hs2CrouchSpeeds) then
		local base, run = ft.hs2CrouchSpeeds(ply, pill)
		if isnumber(base) and isnumber(run) then return base, run end
	end

	local cKmh, crKmh
	if ply:Team() == TEAM_HS_KILLER then
		cKmh = CVF("hs2_kl_crouch_kmh", 5)
		crKmh = CVF("hs2_kl_crouchrun_kmh", 12)
	else
		cKmh = CVF("hs2_sv_crouch_kmh", 5)
		crKmh = CVF("hs2_sv_crouchrun_kmh", 7)
	end

	if ft and tonumber(ft.hs2CrouchKmh) then cKmh = tonumber(ft.hs2CrouchKmh) end
	if ft and tonumber(ft.hs2CrouchRunKmh) then crKmh = tonumber(ft.hs2CrouchRunKmh) end
	if IsValid(pill) then
		local pillC = CVF("hs2_pill_crouch_kmh", 0)
		local pillR = CVF("hs2_pill_crouchrun_kmh", 0)
		if pillC > 0 then cKmh = pillC end
		if pillR > 0 then crKmh = pillR end
	end

	return SafeKmhToU(cKmh), SafeKmhToU(crKmh)
end

function HS2_SpeedFxApply(ply, v, crouch)
	local now = CurTime()
	if not crouch and ply:GetNWFloat("HS2_FxSetUntil", 0) > now then v = math.max(v, ply:GetNWFloat("HS2_FxSetU", 0)) end
	if ply:GetNWFloat("HS2_FxMulUntil", 0) > now then v = v * ply:GetNWFloat("HS2_FxMul", 1) end
	if ply:GetNWFloat("HS2_FxCapUntil", 0) > now then v = math.min(v, ply:GetNWFloat("HS2_FxCapU", v)) end
	if ply:GetNWFloat("HS2_PumpkinFxMulUntil", 0) > now then v = v * ply:GetNWFloat("HS2_PumpkinFxMul", 1) end
	return v
end

function HS2_SpeedFxAny(ply)
	local now = CurTime()
	return ply:GetNWFloat("HS2_FxSetUntil", 0) > now or ply:GetNWFloat("HS2_FxMulUntil", 0) > now
		or ply:GetNWFloat("HS2_FxCapUntil", 0) > now or ply:GetNWFloat("HS2_PumpkinFxMulUntil", 0) > now
end

function HS2_GaitFxActive(ply, now)
	return ply:GetNWFloat("HS2_GaitFxUntil", 0) > (now or CurTime())
end

function HS2_GaitFxSpeed(ply, sprint)
	if not HS2_GaitFxActive(ply) then return nil end
	local speed = ply:GetNWFloat(sprint and "HS2_GaitFxRunU" or "HS2_GaitFxWalkU", 0)
	return speed > 0 and speed or nil
end

function HS2_RunnerAdrenalineActive(ply, now)
	return HS2_GaitFxActive(ply, now) and ply:GetNWString("HS2_CharID", "") == "survivor_default"
end

local function TargetSpeed(ply, sprintKey, crouchKey)
	local canSprint = ply:GetNWFloat("HS2_NoRunUntil", 0) <= CurTime()
		and HS2_MoveStamina(ply) > 0
	local sprint = sprintKey and canSprint
	local pill, isPhys = CostumePill(ply)

	-- База из ply-скоростей: HS2_SyncPillSpeeds держит их равными конварам у всех паков,
	-- а способности (Rushdown Bonnie и т.п.) поднимают ply:GetRunSpeed() — буст сохраняется.
	local walk, run = ply:GetWalkSpeed(), ply:GetRunSpeed()
	local gaitSpeed = HS2_GaitFxSpeed(ply, sprint)
	local base = gaitSpeed or (sprint and math.max(run, walk) or walk)
	if sprint and ply:GetNWString("HS2_CharID", "") == "Michael_Myers" then
		base = math.max(base, HS2_MyersPursuitU())
	end

	-- r38: раньше присед по клавише засчитывался только при наличии пилла, поэтому у киллеров
	-- без пилла (Майерс) и у обычных игроков CTRL+SHIFT не менял скорость: SetupMove идёт
	-- до смены позы, и ply:Crouching() ещё false. Теперь клавиша считается для всех.
	local crouch = ply:Crouching() or crouchKey == true

	-- пак замораживает игрока на время скримера/атаки (halving скоростей) — сохраняем замедление
	local freeze = IsValid(pill) and (pill.animFreeze or pill.plyFrozen) and 0.5 or 1

	if not crouch then return base * freeze, false end

	local cr, crRun = HS2_GetCrouchSpeeds(ply)
	local crouchTarget = sprint and crRun or cr
	return crouchTarget * freeze, true
end

function HS2_MoveTargetSpeed(ply, sprintKey, crouchKey)
	if Emoting(ply) then return EMOTE_SPEED, false end
	local v, crouch = TargetSpeed(ply, sprintKey, crouchKey)
	if HS2_SpeedFxAny(ply) then v = HS2_SpeedFxApply(ply, v, crouch) end
	return v
end

local PRE = {}
local GROUND_PRE = {}
HS2_DUCK_TIME = 0.25

hook.Add("SetupMove", "HS2_MoveSpeed", function(ply, mv, cmd)
	PRE[ply] = nil
	GROUND_PRE[ply] = nil
	EMOTE_MOVE[ply] = nil
	if not ply:Alive() then return end
	local emoting = Emoting(ply)
	if not Active() and not emoting then return end
	local t = ply:Team()
	if not emoting and t ~= TEAM_HS_SURVIVOR and t ~= TEAM_HS_KILLER then return end
	if ply:GetMoveType() ~= MOVETYPE_WALK then
		if emoting then StopBlockedEmote(ply) end
		return
	end
	local _, phys = CostumePill(ply)
	if phys then
		if emoting then StopBlockedEmote(ply) end
		return
	end

	if emoting then
		if HS2_EmoteMoveBlocked and HS2_EmoteMoveBlocked(ply) then StopBlockedEmote(ply) return end
		if HS2_IsPairEmoting and HS2_IsPairEmoting(ply)
			and (math.abs(mv:GetForwardSpeed()) > 1 or math.abs(mv:GetSideSpeed()) > 1) then
			EMOTE_MOVE[ply] = nil
			StopBlockedEmote(ply)
			return
		end
		mv:SetMaxClientSpeed(EMOTE_SPEED)
		mv:SetMaxSpeed(EMOTE_SPEED)
		EMOTE_MOVE[ply] = EmoteWish(mv)
		return
	end

	if ply:GetCrouchedWalkSpeed() ~= 1 then ply:SetCrouchedWalkSpeed(1) end
	if ply:GetDuckSpeed() ~= HS2_DUCK_TIME then ply:SetDuckSpeed(HS2_DUCK_TIME) end
	if ply:GetUnDuckSpeed() ~= HS2_DUCK_TIME then ply:SetUnDuckSpeed(HS2_DUCK_TIME) end

	local vel = mv:GetVelocity()
	local s2 = vel:Length2D()
	local onGround = ply:OnGround()
	local origin = mv:GetOrigin()
	PRE[ply] = { x = vel.x, y = vel.y, z = vel.z, s2 = s2, ground = onGround, origin = Vector(origin.x, origin.y, origin.z) }
	GROUND_PRE[ply] = PRE[ply]

	if ply:GetNWFloat("HS2_RootUntil", 0) > CurTime() then PRE[ply] = nil return end

	local target = HS2_MoveTargetSpeed(ply, mv:KeyDown(IN_SPEED), mv:KeyDown(IN_DUCK))
	if onGround and s2 > target then
		target = math.max(target, s2 - CVF("hs2_move_slide_decel", 300) * engine.TickInterval())
	end
	mv:SetMaxClientSpeed(target)
	mv:SetMaxSpeed(target)
	if onGround and ply:WaterLevel() < 2 and (not HS2_CanClimb or not HS2_CanClimb(ply)) then
		PRE[ply].target = target
		PRE[ply].boost = not ply:Crouching()
			and (ply:GetNWFloat("HS2_FxSetUntil", 0) > CurTime()
				or (HS2_GaitFxActive(ply) and mv:KeyDown(IN_SPEED))) or nil
	end
end)

hook.Add("SetupMove", "HS2_MyersMantle", function(ply, mv)
	if Emoting(ply) then return end
	if not Active() or not ply:Alive() or ply:Team() ~= TEAM_HS_KILLER then return end
	if ply:GetNWString("HS2_CharID", "") ~= "Michael_Myers" then return end
	if not ply:OnGround() or not mv:KeyPressed(IN_JUMP) or (ply.HS2_MyersMantleAt or 0) > CurTime() then return end
	local weapon = ply:GetActiveWeapon()
	if not IsValid(weapon) or weapon:GetClass() ~= "weapon_halloween_knife" then return end
	if weapon.GetSwingFinished and weapon:GetSwingFinished() > CurTime() then return end
	if IsValid(ply:GetNW2Entity("HK.ActionWeapon")) or ply:GetNW2Bool("HK.Shape", false) then return end

	local dir = mv:GetMoveAngles():Forward()
	dir.z = 0
	if dir:LengthSqr() < 0.01 then return end
	dir:Normalize()
	local origin = ply:GetPos()
	local wall = util.TraceLine({
		start = origin + Vector(0, 0, 20), endpos = origin + Vector(0, 0, 20) + dir * 48,
		filter = ply, mask = MASK_SOLID
	})
	if not wall.Hit or wall.HitNormal.z > 0.7 then return end

	local above = wall.HitPos + dir * 18 + Vector(0, 0, 112)
	local landing = util.TraceLine({
		start = above, endpos = above - Vector(0, 0, 160), filter = ply, mask = MASK_SOLID
	})
	if not landing.Hit or landing.HitNormal.z < 0.7 then return end
	local height = landing.HitPos.z - origin.z
	if height < 20 or height > 96 then return end

	local target = landing.HitPos + Vector(0, 0, 4)
	local hull = util.TraceHull({
		start = target + Vector(0, 0, 8), endpos = target + Vector(0, 0, 8),
		mins = ply:OBBMins(), maxs = ply:OBBMaxs(), filter = ply, mask = MASK_SOLID
	})
	if hull.Hit or hull.StartSolid or hull.AllSolid then return end

	mv:SetOrigin(target)
	mv:SetVelocity(Vector(dir.x * 90, dir.y * 90, 90))
	mv:SetButtons(bit.band(mv:GetButtons(), bit.bnot(IN_JUMP)))
	ply.HS2_MyersMantleAt = CurTime() + 0.45
end)

hook.Add("StartCommand", "HS2_FxBoostInput", function(ply, cmd)
	if Emoting(ply) then return end
	local now = CurTime()
	local gaitBoost = HS2_GaitFxActive(ply, now) and cmd:KeyDown(IN_SPEED)
	if (ply:GetNWFloat("HS2_FxSetUntil", 0) <= now and not gaitBoost) or not ply:Alive() then return end
	local f, sd = cmd:GetForwardMove(), cmd:GetSideMove()
	local l = math.sqrt(f * f + sd * sd)
	if l < 1 then return end
	local need = gaitBoost and ply:GetNWFloat("HS2_GaitFxRunU", 0) or ply:GetNWFloat("HS2_FxSetU", 0)
	if ply:GetNWFloat("HS2_FxCapUntil", 0) > now then need = math.min(need, ply:GetNWFloat("HS2_FxCapU", need)) end
	if l >= need then return end
	local k = need / l
	cmd:SetForwardMove(f * k)
	cmd:SetSideMove(sd * k)
end)

-- Keep engine step/slope and collision handling authoritative. Custom acceleration
-- is only applied on flat, unobstructed ground, identically in both realms.
local function FlatGroundMove(ply, mv, pre, vx, vy)
	if not pre or not pre.ground or not ply:OnGround() then return false end
	if ply:WaterLevel() >= 2 or (HS2_CanClimb and HS2_CanClimb(ply)) then return false end
	if ply:GetNWFloat("HS2_RootUntil", 0) > CurTime() then return false end
	local pos = mv:GetOrigin()
	if math.abs(pos.z - pre.origin.z) > 0.1 then return false end
	local mins, maxs = ply:GetCollisionBounds()
	local filter = {ply}
	if IsValid(ply.pk_pill_ent) then filter[#filter + 1] = ply.pk_pill_ent end
	local ground = util.TraceHull({start = pos + Vector(0,0,2), endpos = pos - Vector(0,0,4),
		mins = mins, maxs = maxs, filter = filter, mask = MASK_PLAYERSOLID, collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT})
	if not ground.Hit or ground.StartSolid or ground.HitNormal.z < 0.999 then return false end
	local advance = Vector(vx, vy, 0) * engine.TickInterval()
	local ahead = util.TraceHull({start = pos, endpos = pos + advance, mins = mins, maxs = maxs,
		filter = filter, mask = MASK_PLAYERSOLID, collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT})
	return not ahead.Hit and not ahead.StartSolid
end

local function CrispGround(ply, mv, pre, nx, ny)
	local accel = CVF("hs2_move_ground_accel", 2500)
	if accel <= 0 then return nil end
	
	local f, sd = mv:GetForwardSpeed(), mv:GetSideSpeed()
	local ang = Angle(0, mv:GetMoveAngles().y, 0)
	local fw, rt = ang:Forward(), ang:Right()
	local wx, wy = fw.x * f + rt.x * sd, fw.y * f + rt.y * sd
	local wl = math.sqrt(wx * wx + wy * wy)
	
	local tx, ty = 0, 0
	if wl > 0.01 then
		local sp = (pre.boost and pre.target) or math.min(pre.target, wl)
		tx, ty = wx / wl * sp, wy / wl * sp
	end
	
	local dx, dy = tx - nx, ty - ny
	local dl = math.sqrt(dx * dx + dy * dy)
	if dl < 0.01 then return nil end
	
	local step = accel * engine.TickInterval()
	if dl > step then 
		dx, dy = dx / dl * step, dy / dl * step 
	end
	
	return nx + dx, ny + dy
end

hook.Add("FinishMove", "HS2_MoveKeep", function(ply, mv)
	local pre = PRE[ply]
	if not pre then return end
	PRE[ply] = nil

	local vel = mv:GetVelocity()
	local nx, ny = vel.x, vel.y
	local jumped = pre.ground and mv:KeyPressed(IN_JUMP) and vel.z > pre.z + 50 and (not HS2_CanClimb or not HS2_CanClimb(ply))

	if jumped then
		ply.HS2_StaminaAirborne = true
		ply.HS2_StaminaAirborneSince = CurTime()

		-- r29: фиксированная цена прыжка. Без неё банни-хоп давал бесплатное ускорение,
		-- потому что в воздухе трата зависела от Shift.
		-- цену списываем только на сервере: стамина серверная, у клиента это предсказание
		local cost = SERVER and math.Clamp(CVF("hs2_jump_stamina_cost", 5), 0, 30) or 0
		if cost > 0 and HS2_SpendStamina then HS2_SpendStamina(ply, cost, CurTime()) end
		ply.HS2_JumpNext = CurTime() + CVF("hs2_move_jump_cooldown", 0.12)
		nx, ny = pre.x, pre.y
	elseif not pre.ground and ply:OnGround() then
		ply.HS2_JumpNext = math.max(ply.HS2_JumpNext or 0, CurTime() + CVF("hs2_move_jump_cooldown", 0.12))
		return
	elseif not ply:OnGround() and not pre.ground then
		local s2 = math.sqrt(nx * nx + ny * ny)
		local pill, isPhys = CostumePill(ply)
		local cap
		if IsValid(pill) and not isPhys then
			cap = ply:Team() == TEAM_HS_KILLER and HS2_KRunU() or HS2_SRunU()
		else
			cap = math.max(ply:GetRunSpeed(), ply:GetWalkSpeed())
			if ply:Team() == TEAM_HS_KILLER and ply:GetNWString("HS2_CharID", "") == "Michael_Myers" and mv:KeyDown(IN_SPEED) then
				cap = math.max(cap, HS2_MyersPursuitU())
			end
		end
		if HS2_GaitFxActive(ply) then cap = math.max(cap, ply:GetNWFloat("HS2_GaitFxRunU", 0)) end
		if HS2_SpeedFxAny(ply) then cap = HS2_SpeedFxApply(ply, cap, false) end
		if ply:GetNWString("HS2_CharID", "") ~= "The_Withered_Bon" then cap = cap * CVF("hs2_move_air_cap", 1.15) end
		if s2 > pre.s2 and s2 > cap then
			local k = math.max(pre.s2, cap) / s2
			nx, ny = nx * k, ny * k
		end
	elseif pre.target and pre.ground and ply:OnGround() then
		nx, ny = CrispGround(ply, mv, pre, nx, ny)
		if not nx or not FlatGroundMove(ply, mv, pre, nx, ny) then return end
	else
		return
	end

	mv:SetVelocity(Vector(nx, ny, vel.z))
end)

hook.Add("PlayerDisconnected", "HS2_MoveKeep", function(ply) PRE[ply] = nil GROUND_PRE[ply] = nil EMOTE_MOVE[ply] = nil end)

-- Гарантируем скорость присед-бега тем же расчётом, что и SetupMove, даже если пак ограничил движение.
hook.Add("FinishMove", "HS2_CrouchSprintAll", function(ply, mv)
	if Emoting(ply) then return end
	local team = ply:Team()
	if not Active() or not ply:Alive() or (team ~= TEAM_HS_KILLER and team ~= TEAM_HS_SURVIVOR) then return end
	if ply:GetMoveType() ~= MOVETYPE_WALK or not ply:OnGround() then return end
	if not (mv:KeyDown(IN_SPEED) and (ply:Crouching() or mv:KeyDown(IN_DUCK))) then return end
	if ply:GetNWFloat("HS2_NoRunUntil", 0) > CurTime() then return end
	if team == TEAM_HS_KILLER and HS2_MoveStamina(ply) <= 0 then return end
	local _, crRun = HS2_GetCrouchSpeeds(ply)
	if HS2_SpeedFxAny(ply) then crRun = HS2_SpeedFxApply(ply, crRun, true) end
	local v = mv:GetVelocity()
	local s = math.sqrt(v.x * v.x + v.y * v.y)
	if s >= crRun then return end
	local f, sd = mv:GetForwardSpeed(), mv:GetSideSpeed()
	local l = math.sqrt(f * f + sd * sd)
	if l < 1 then return end
	local ang = Angle(0, mv:GetMoveAngles().y, 0)
	local fw, rt = ang:Forward(), ang:Right()
	local wx, wy = fw.x * f + rt.x * sd, fw.y * f + rt.y * sd
	local wl = math.sqrt(wx * wx + wy * wy)
	if wl < 0.01 then return end
	local ns = math.min(crRun, s + CVF("hs2_move_ground_accel", 2500) * engine.TickInterval())
	local vx, vy = wx / wl * ns, wy / wl * ns
	if not FlatGroundMove(ply, mv, GROUND_PRE[ply], vx, vy) then return end
	mv:SetVelocity(Vector(vx, vy, v.z))
end)

hook.Add("FinishMove", "HS2_EmoteMoveLock", function(ply, mv)
	if not Emoting(ply) then return end
	if HS2_EmoteMoveBlocked and HS2_EmoteMoveBlocked(ply) then StopBlockedEmote(ply) return end
	local wish = EMOTE_MOVE[ply] or EmoteWish(mv)
	EMOTE_MOVE[ply] = nil
	local vel = mv:GetVelocity()
	mv:SetVelocity(Vector(wish.x, wish.y, vel.z))
end)

hook.Add("StartCommand", "HS2_ExhaustSprint", function(ply, cmd)
	if not Active() or not ply:Alive() or ply:Team() ~= TEAM_HS_KILLER then return end
	if HS2_MoveStamina(ply) > 0 then return end
	cmd:SetButtons(bit.band(cmd:GetButtons(), bit.bnot(IN_SPEED)))
end)

hook.Add("StartCommand", "HS2_JumpCooldown", function(ply, cmd)
	if not Active() or not ply:Alive() or ply:Team() == TEAM_HS_WAITING then return end
	if (ply.HS2_JumpNext or 0) > CurTime() then
		cmd:SetButtons(bit.band(cmd:GetButtons(), bit.bnot(IN_JUMP)))
	end
end)

hook.Add("StartCommand", "HS2_RoundLock", function(ply, cmd)
	if GetGlobalFloat("HS2_LockUntil", 0) <= CurTime() then return end
	if not ply:Alive() or ply:GetMoveType() == MOVETYPE_NOCLIP then return end
	cmd:SetButtons(bit.band(cmd:GetButtons(), bit.bnot(bit.bor(IN_JUMP, IN_ATTACK, IN_ATTACK2, IN_RELOAD, IN_USE, IN_SPEED))))
	cmd:SetForwardMove(0)
	cmd:SetSideMove(0)
end)

hook.Add("StartCommand", "HS2_TetherAbilityLock", function(ply, cmd)
	if ply:GetNWFloat("HS2_NGTetherAbilityUntil", 0) > CurTime() then
		cmd:SetButtons(bit.band(cmd:GetButtons(), bit.bnot(IN_ATTACK2)))
	end
end)

if SERVER and ulx and ULib then
	function ulx.pillcrouchvalue(calling_ply, crouchKmh, crouchRunKmh)
		crouchKmh = math.Clamp(tonumber(crouchKmh) or 0, 0, 40)
		crouchRunKmh = math.Clamp(tonumber(crouchRunKmh) or 0, 0, 60)
		local crouch = GetConVar("hs2_pill_crouch_kmh")
		local crouchRun = GetConVar("hs2_pill_crouchrun_kmh")
		if not crouch or not crouchRun then return end
		crouch:SetFloat(crouchKmh)
		crouchRun:SetFloat(crouchRunKmh)
		if HS2_SetSetting then
			HS2_SetSetting("cv_hs2_pill_crouch_kmh", tostring(crouchKmh))
			HS2_SetSetting("cv_hs2_pill_crouchrun_kmh", tostring(crouchRunKmh))
		end
		ulx.fancyLogAdmin(calling_ply, true, "#A set pill crouch speeds to #i/#i km/h", crouchKmh, crouchRunKmh)
	end

	local cmd = ulx.command("Movement", "ulx pillcrouchvalue", ulx.pillcrouchvalue, "!pillcrouchvalue")
	cmd:addParam{ type = ULib.cmds.NumArg, min = 0, max = 40, hint = "crouch km/h (0 = role default) | присед км/ч (0 = роль) | agachado km/h (0 = padrão da função) | agachado km/h (0 = predeterminado del rol)" }
	cmd:addParam{ type = ULib.cmds.NumArg, min = 0, max = 60, hint = "crouch-run km/h (0 = role default) | присед-бег км/ч (0 = роль) | agachado-corrida km/h (0 = padrão da função) | agachado-carrera km/h (0 = predeterminado del rol)" }
	cmd:defaultAccess(ULib.ACCESS_ADMIN)
	cmd:help("Sets HS2 pill crouch and crouch-run speeds in km/h; 0 uses role defaults | Задаёт скорости приседания и присед-бега пиллов HS2 в км/ч; 0 = значения роли | Define as velocidades de agachamento e agachamento-corrida das pílulas HS2 em km/h; 0 usa os padrões da função | Define las velocidades de agachado y agachado-carrera de las píldoras HS2 en km/h; 0 usa los valores predeterminados del rol")
end
