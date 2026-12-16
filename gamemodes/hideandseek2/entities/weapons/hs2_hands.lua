--[[ HS2: руки выжившего (адаптация apex_legends_holster_melee_swep, автор оригинала WebKnight/Buu342)
     Только визуал: анимации рук Apex (деплой, ходьба, бег, присед, прыжок, осмотр на R).
     НИКАКИХ атак, урона, трассировок и звуков: ЛКМ/ПКМ ничего не делают,
     звуковые события модели (Apex_Cloth / Apex_Gear_* — был спам) глушатся.
     Модель: content/models/weapons/c_arms_apex.mdl (в паке режима, отдельный аддон не нужен). ]]
AddCSLuaFile()

SWEP.PrintName = "Руки"
SWEP.Author = "HS2 (анимации: WebKnight/Buu342)"
SWEP.Instructions = ""
SWEP.Category = "Hide and Seek 2"

SWEP.Spawnable = false
SWEP.AdminOnly = true
SWEP.UseHands = true

local arms = "models/weapons/c_arms_apex.mdl"
SWEP.ViewModel = file.Exists(arms, "GAME") and file.Size(arms, "GAME") ~= 0 and Model(arms) or ""
SWEP.WorldModel = ""
SWEP.ViewModelFOV = 64
SWEP.BobScale = 0.45
SWEP.SwayScale = 0.65

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.Slot = 0
SWEP.SlotPos = 0
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false
SWEP.AutoSwitchTo = true
SWEP.AutoSwitchFrom = false
SWEP.DisableDuplicator = true
SWEP.m_bPlayPickupSound = false

function SWEP:SetupDataTables()
	self:NetworkVar("Float", 0, "AnimationTime")
	self:NetworkVar("Int", 0, "AnimPriority")
	self:NetworkVar("String", 0, "CurrentAnim")
	self:NetworkVar("Bool", 0, "LastGroundState")
end

function SWEP:Initialize()
	self:SetHoldType("normal")
end

-- проигрывает секвенцию viewmodel; занятые анимации с большим приоритетом не перебиваются
function SWEP:SetAnim(anim, force, prio)
	if self.ViewModel == "" then return end
	prio = prio or 0
	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() then return end
	if not (self:IsIdle() or (force and self:GetAnimPriority() <= prio)) then return end

	local vm = owner:GetViewModel()
	if not IsValid(vm) then return end
	local seq = vm:LookupSequence(anim)
	if not seq or seq < 0 then return end

	self:SetCurrentAnim(anim)
	vm:SendViewModelMatchingSequence(seq)
	local rate = vm:GetPlaybackRate()
	if not rate or rate <= 0 then rate = 1 end
	self:SetAnimationTime(CurTime() + vm:SequenceDuration() / rate)
	self:SetAnimPriority(prio)
end

function SWEP:IsIdle()
	return self:GetCurrentAnim() == "idle1" or self:GetAnimationTime() < CurTime()
end

function SWEP:Deploy()
	local owner = self:GetOwner()
	local vm = IsValid(owner) and owner:GetViewModel()
	self:SetHoldType("normal")
	if IsValid(vm) then
		vm:SetPlaybackRate(1)
	end
	self:SetCurrentAnim("")
	self:SetAnimPriority(0)
	self:SetAnimationTime(0)
	self:SetAnim("deploy", true, 1)
	return true
end

function SWEP:Holster()
	self.HS2ViewDrop = nil
	return true
end

if CLIENT then
	function SWEP:GetViewModelPosition(pos, ang)
		local owner = self:GetOwner()
		if not IsValid(owner) or owner ~= LocalPlayer() then return pos, ang end
		local target = (owner:KeyDown(IN_DUCK) or owner:Crouching()) and 0.65 or 0
		self.HS2ViewDrop = Lerp(math.min(1, FrameTime() * 12), self.HS2ViewDrop or 0, target)
		return pos + ang:Right() * 0.35 - ang:Up() * (0.6 + self.HS2ViewDrop), ang
	end
end

function SWEP:OnDrop()
	self:Remove()
end

-- атак нет совсем: ни урона, ни звука, ни трассировки
function SWEP:PrimaryAttack() end
function SWEP:SecondaryAttack() end

local INSPECT = { "inspect", "inspect2" }
function SWEP:Reload()
	local cur = self:GetCurrentAnim()
	if cur == INSPECT[1] or cur == INSPECT[2] then return end
	if not self:IsIdle() then return end
	self:SetAnim(INSPECT[math.random(1, 2)], true, 2)
end

local function Moving(o)
	return o:KeyDown(IN_FORWARD) or o:KeyDown(IN_BACK) or o:KeyDown(IN_MOVELEFT) or o:KeyDown(IN_MOVERIGHT)
end

function SWEP:Think()
	if self.ViewModel == "" then return end
	local o = self:GetOwner()
	if not IsValid(o) or not o:IsPlayer() then return end

	if self:GetAnimationTime() ~= 0 and self:GetAnimationTime() < CurTime() then
		self:SetAnimationTime(0)
		self:SetAnimPriority(0)
	end

	local v = o:GetVelocity()
	local spd = math.sqrt(v.x * v.x + v.y * v.y)
	local onGround = o:OnGround()
	local crouch = o:KeyDown(IN_DUCK) or o:Crouching()
	local cur = self:GetCurrentAnim()

	if self:GetLastGroundState() and not onGround and o:GetVelocity().z > 20 then
		self:SetAnim(spd > o:GetRunSpeed() * 0.9 and "jumprun" or "jumpstand", true, 1)
	end

	if Moving(o) and onGround and not crouch and o:WaterLevel() < 2 and spd > o:GetWalkSpeed() * 1.15 and o:KeyDown(IN_SPEED) then
		if cur ~= "sprint" then self:SetAnim("sprint", true) end
	elseif Moving(o) and onGround and o:WaterLevel() < 2
		and spd > 15 then
		if crouch then
			if cur ~= "crouch_walk" then self:SetAnim("crouch_walk", true) end
		elseif cur ~= "walk" then
			self:SetAnim("walk", true)
		end
	else
		local force = (cur == "sprint" or cur == "crouch_walk" or cur == "walk")
			or (cur == "crouch" and onGround and not crouch)
			or (cur == "idle1" and onGround and crouch)
		if crouch and onGround then
			if cur ~= "crouch" then self:SetAnim("crouch", force) end
		elseif cur ~= "idle1" then
			self:SetAnim("idle1", force)
		end
	end

	self:SetLastGroundState(onGround)
end

-- звуковые/прочие события анимаций модели (шорох одежды на каждом шаге) — выключены
function SWEP:FireAnimationEvent(pos, ang, event, options)
	return true
end

function SWEP:PrintWeaponInfo() end
function SWEP:DrawWeaponSelection() end
function SWEP:DrawWorldModel() end
function SWEP:ShouldDropOnDie() return false end
