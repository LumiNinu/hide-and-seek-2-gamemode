--[[ Pack 2: физган-заморозка. ПКМ по игроку — морозит, касание физганом — размораживает.
     Только админы. Не ломает раунд (не считает выбывшим, не фризит во время скримера).
     Корректно переживает смерть/респавн/конец раунда. ]]

local function HasPhysgun(ply)
	local weapon = IsValid(ply) and ply:GetActiveWeapon() or nil
	return IsValid(weapon) and weapon:GetClass() == "weapon_physgun"
end

local function GetTarget(ply)
	local trace = ply:GetEyeTrace()
	local target = trace.Entity
	if not trace.Hit or not IsValid(target) or not target:IsPlayer() or target == ply or not target:Alive() then
		return nil
	end
	return target
end

-- HS2.FreezePlayer(ply, frozen): обёртка для чат-команд !freeze/!unfreeze
function HS2.FreezePlayer(target, frozen)
	if not IsValid(target) or not target:IsPlayer() then return false end
	if frozen and target.HS2_PhysFrozen then return false end
	if not frozen and not target.HS2_PhysFrozen then return false end

	target.HS2_PhysFrozen = frozen and true or nil
	target:Freeze(frozen)
	if frozen then
		target:SetMoveType(MOVETYPE_NONE)
		target:AddFlags(FL_FROZEN)
	else
		target:SetMoveType(MOVETYPE_WALK)
		target:RemoveFlags(FL_FROZEN)
	end
	return true
end

local function SetFrozen(ply, target, frozen)
	-- не фризим во время скримера/предсмертного состояния
	if frozen and target:GetNWFloat("HS2_PreKill", 0) > CurTime() then return false end
	if not HS2.FreezePlayer(target, frozen) then return false end

	if IsValid(ply) then
		local msg = frozen
			and HS2_TR(ply, "Заморожен: ", "Frozen: ", "Congelado: ")
			or  HS2_TR(ply, "Разморожен: ", "Unfrozen: ", "Descongelado: ")
		ply:ChatPrint("[HS2] " .. msg .. target:Nick())
	end
	local tmsg = frozen
		and HS2_TR(target, "Администратор заморозил вас физганом.", "An admin froze you with the physgun.", "Um admin congelou você com o physgun.")
		or  HS2_TR(target, "Администратор разморозил вас физганом.", "An admin unfroze you with the physgun.", "Um admin descongelou você com o physgun.")
	target:ChatPrint("[HS2] " .. tmsg)
	target:EmitSound(frozen and "physics/glass/glass_impact_bullet1.wav" or "physics/glass/glass_impact_bullet4.wav", 60)
	return true
end

hook.Add("KeyPress", "HS2_PhysgunFreeze", function(ply, key)
	if not IsValid(ply) or not ply:IsAdmin() or not HasPhysgun(ply) then return end
	if key ~= IN_ATTACK2 then return end

	local target = GetTarget(ply)
	if not target then return end
	SetFrozen(ply, target, true)
end)

-- касание физганом до замороженного игрока — разморозка
hook.Add("PhysgunPickup", "HS2_PhysgunUnfreeze", function(ply, target)
	if not IsValid(ply) or not ply:IsAdmin() or not HasPhysgun(ply) then return end
	if not IsValid(target) or not target:IsPlayer() then return end
	if target.HS2_PhysFrozen then
		SetFrozen(ply, target, false)
	end
	return false
end)

local function ClearPhysgunFreeze(ply)
	if not IsValid(ply) or not ply.HS2_PhysFrozen then return end
	HS2.FreezePlayer(ply, false)
end

hook.Add("PlayerSpawn", "HS2_PhysgunUnfreezeOnSpawn", ClearPhysgunFreeze)
hook.Add("PlayerDeath", "HS2_PhysgunUnfreezeOnDeath", ClearPhysgunFreeze)
hook.Add("HS2_RoundEnd", "HS2_PhysgunUnfreezeOnRoundEnd", function()
	for _, p in ipairs(player.GetAll()) do ClearPhysgunFreeze(p) end
end)
hook.Add("PlayerDisconnected", "HS2_PhysgunUnfreezeOnDisconnect", ClearPhysgunFreeze)
