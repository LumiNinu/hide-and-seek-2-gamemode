if SERVER then AddCSLuaFile() AddCSLuaFile("motion.lua") end
-- r20: include("autorun/halloween_knife_blood.lua") убран: путь считается от папки
-- оружия, такого файла там нет; работало лишь потому, что глобал уже создан autorun-файлом.
local motion = include("motion.lua")

SWEP.Base = "weapon_base"
SWEP.PrintName = "Michael Myers (Halloween)"
SWEP.Author = "crei.k"
SWEP.Instructions = "R: weapons. Hold RMB: aim Hatchet/Pitchfork, release: throw (5s cooldown), heavy attack with other weapons. LMB: combo. MMB: Killer Sense (RMB: focus). Grab: Q-menu binding. While holding a victim, hold RMB and type an execution row with 1-4. Bloodthirsty: Bloodthirst III. Alt+Q: Shape (Q locks the third-person camera). Space: dash. Z/X/C: abilities. Configure in Options > Halloween Knife."
SWEP.Category = "Halloween"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.AdminOnly = false
SWEP.Slot = 0
SWEP.SlotPos = 5
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false
SWEP.UseHands = false
SWEP.ViewModel = "models/halloween/v_knife.mdl"
SWEP.WorldModel = "models/halloween/w_knife.mdl"
SWEP.AnimationModel = "models/halloween/animation_rig.mdl"
SWEP.ViewModelFOV = 65
SWEP.HoldType = "knife"
SWEP.CrouchHoldType = "knife"
SWEP.IdleSequence = "halloween_idle"
SWEP.WalkSequence = "halloween_walk"
SWEP.RunSequence = "halloween_rush"
SWEP.Primary = { ClipSize = -1, DefaultClip = -1, Automatic = false, Ammo = "none" }
SWEP.Secondary = { ClipSize = -1, DefaultClip = -1, Automatic = false, Ammo = "none", Enabled = true }

-- These are GMod tuning values, not recovered Halloween gameplay constants.
SWEP.Damage = 35
SWEP.Reach = 78
-- Wide acquisition steers the swing/lunge; damage still requires contact within Reach.
SWEP.AimAssistRadius = 125
SWEP.AimAssistAngle = 85
SWEP.HullRadius = 10
SWEP.GrabReach = 90
SWEP.GrabAngle = 75
SWEP.WalkAnimationSpeed = motion.walkSpeed
SWEP.RunAnimationSpeed = motion.runSpeed
SWEP.WalkSpeed = motion.walkSpeed
SWEP.RunSpeed = motion.runSpeed
SWEP.RootMotion = motion.attacks
SWEP.WalkMotionScale = 1.65
SWEP.RunMotionScale = 1.85
SWEP.WalkMotionMinRate = 0.75
SWEP.WalkMotionMaxRate = 1.12
SWEP.RunMotionMinRate = 0.90
SWEP.RunMotionMaxRate = 1.42

function SWEP:GetLocomotionSequence(ply, speed, current)
	if speed <= 8 then return self.IdleSequence end
	local walkSpeed = math.max(ply:GetWalkSpeed(), 1)
	if current == self.RunSequence then
		return speed >= walkSpeed * 1.15 and self.RunSequence or self.WalkSequence
	end
	return speed > walkSpeed * 1.35 and self.RunSequence or self.WalkSequence
end

function SWEP:GetMotionRate(name, speed)
	local cadence, scale, minRate, maxRate
	if name == self.RunSequence then
		cadence, scale, minRate, maxRate = self.RunAnimationSpeed, self.RunMotionScale, self.RunMotionMinRate, self.RunMotionMaxRate
	elseif name == self.WalkSequence then
		cadence, scale, minRate, maxRate = self.WalkAnimationSpeed, self.WalkMotionScale, self.WalkMotionMinRate, self.WalkMotionMaxRate
	else
		return 1
	end
	return math.Clamp(speed / math.max(cadence * scale, 1), minRate, maxRate)
end
SWEP.Attacks = {
    { sequence = "halloween_attack1", sound = "halloween/attack1.wav", duration = 1.15, impact = 0.28, chainAt = 0.47, lungeDistance = 20, damage = 35, stun = 0.45 },
    { sequence = "halloween_attack2", sound = "halloween/attack2.wav", duration = 1.75, impact = 0.53, chainAt = 0.73, lungeDistance = 24, damage = 35, stun = 0.40 },
    { sequence = "halloween_attack3", duration = 1.82, impact = 0.56, lungeDistance = 22, damage = 35, stun = 0.45 },
    { sequence = "halloween_heavy", sound = "halloween/heavy.wav", duration = 2.18, impact = 0.86, lungeDistance = 28, damage = 50, stun = 0.85, push = 220, heavy = true }
}
-- Original Halloween attack recordings; contact recordings are decoded from the original gore and impact banks.
SWEP.SwingSound = "weapons/iceaxe/iceaxe_swing1.wav"
SWEP.WorldHitSound = "halloween/surface1.wav"
SWEP.FleshHitSound = "halloween/flesh1.wav"

function SWEP:SetupDataTables()
    self:NetworkVar("Float", 0, "SwingStarted")
    self:NetworkVar("Float", 1, "SwingFinished")
    self:NetworkVar("Float", 2, "BodyYaw")
    self:NetworkVar("Angle", 0, "SwingDirection")
    self:NetworkVar("Int", 0, "SwingIndex")
    self:NetworkVar("Int", 1, "QueuedLights")
    self:NetworkVar("Int", 2, "ComboStep")
    self:NetworkVar("Int", 3, "InputButtons")
    self:NetworkVar("Int", 4, "AttackSerial")
    self:NetworkVar("Bool", 0, "ThirdPersonActive")
    self:NetworkVar("Bool", 1, "ThrowAiming")
    self:NetworkVar("Float", 3, "ThrowAimStarted")
end

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
end

-- The chosen playermodel, skin and bodygroups belong to the player.
function SWEP:HasOriginalAnimations(ply)
    return not (HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(self)) and IsValid(ply) and ply:LookupSequence("halloween_heavy") >= 0
end

function SWEP:GetMeleeReach()
 local def=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(self)
 return def and def.reach or self.Reach
end
function SWEP:GetMeleeVolume()
 local ply=self:GetOwner()
 if not IsValid(ply) then return end
 local def=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(self)
 local reach=def and def.reach or self:GetMeleeReach()
 local radius=self.HullRadius
 local ang=ply:EyeAngles()
 if self:GetSwingStarted()>0 and self:GetSwingFinished()>CurTime() then ang=self:GetSwingDirection()end
 return {origin=ply:GetShootPos(),angle=Angle(ang.p,ang.y,0),mins=Vector(0,-radius,-radius),maxs=Vector(reach,radius,radius)}
end
function SWEP:GetAttackList()
 local def=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(self)
 return def and def.attacks or self.Attacks
end
function SWEP:GetAttack()
    return self:GetAttackList()[self:GetSwingIndex()]
end

function SWEP:CanBeginAttack()
    local ply = self:GetOwner()
    if IsValid(ply) and ply.HKMyersNextbot then
        return ply:Alive() and ply:GetActiveWeapon() == self and ply:IsOnGround()
            and not IsValid(ply:GetNW2Entity("HK.ActionWeapon"))
            and ply:GetNW2Float("HalloweenKnife.StunUntil", 0) <= CurTime()
    end
    return IsValid(ply) and ply:IsPlayer() and ply:Alive() and not ply:InVehicle()
        and ply:GetActiveWeapon() == self and ply:GetMoveType() == MOVETYPE_WALK
        and ply:OnGround() and not ply:Crouching() and ply:WaterLevel() < 2
        and ply:GetNW2Float("HalloweenKnife.StunUntil",0) <= CurTime()
        and not IsValid(ply:GetNW2Entity("HK.ActionWeapon"))
        and not ply:GetNW2Bool("HK.Sense",false) and not ply:GetNW2Bool("HK.Shape",false)
end

function SWEP:Deploy()
    self:SetThrowAiming(false)
    self:SetHoldType(self.HoldType)
    self:SetThirdPersonActive(true)
    self:SetSwingFinished(0)
    self.PendingImpact = nil;self.PendingSwingSound = nil
    self.VMSequenceName = nil
    local ply = self:GetOwner()
    if IsValid(ply) then self:SetBodyYaw(ply:EyeAngles().y) end
    self:SetQueuedLights(0)
    self:SetComboStep(0)
    self:SetInputButtons(0)
    if IsValid(ply) then
        self.CharacterOwner = ply
        if SERVER then ply.HalloweenKnifeCharacter = self end
    end
    return true
end

function SWEP:StopKnife()
    self:SetThrowAiming(false)
    if CLIENT and IsValid(self.HKSocketDonor)then self.HKSocketDonor:Remove();self.HKSocketDonor=nil end
    self.HKAimTarget=nil
    if SERVER and HalloweenKnifeRelease then HalloweenKnifeRelease(self) end
    local ply = self.CharacterOwner or self:GetOwner()
    if IsValid(ply) then hook.Run("HalloweenKnifeStopped",ply) end
    self:SetThirdPersonActive(false)
    self:SetSwingFinished(0)
    self.PendingImpact = nil;self.PendingSwingSound = nil
    self:SetQueuedLights(0)
    self:SetComboStep(0)
    if IsValid(ply) and ply.HalloweenKnifeCharacter == self then ply.HalloweenKnifeCharacter = nil end
    self.CharacterOwner = nil
end

function SWEP:Holster()
    self:StopKnife()
    return true
end

function SWEP:OnDrop() self:StopKnife() end
function SWEP:OnRemove() self:StopKnife() if CLIENT and IsValid(self.HKArsenalModel)then self.HKArsenalModel:Remove()end end
function SWEP:OwnerChanged()
    if SERVER and self.CharacterOwner ~= self:GetOwner() then self:StopKnife() end
end

-- StartCommand supplies press edges even while Source's fire cooldown is active.
-- Engine callbacks outside that command must not turn a held button into extra clicks.
function SWEP:PrimaryAttack()
    if not self.HandlingInput then return end
    if self:GetSwingFinished() > CurTime() then
        local attack = self:GetAttack()
        if attack and attack.chainAt and CurTime()-self:GetSwingStarted() <= attack.chainAt+0.10
            and self:GetComboStep()+self:GetQueuedLights() < 1 then
            self:SetQueuedLights(self:GetQueuedLights()+1)
        end
        return
    end
    if self:CanBeginAttack() then
        self:SetQueuedLights(0)
        self:StartKnifeAttack(1)
    end
end

function SWEP:SecondaryAttack()
    if not self.HandlingInput or self:GetSwingFinished() > CurTime() then return end
    if self:CanBeginAttack() then
        local def=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(self)
        if def and def.attacks[5] then
            if CurTime()<self:GetNW2Float("HK.ThrowUntil",0)then return end
            self:SetQueuedLights(0)
            self:SetThrowAimStarted(CurTime())
            self:SetThrowAiming(true)
        else self:SetQueuedLights(0);self:StartKnifeAttack(4)end
    end
end
function SWEP:Reload()
 if CLIENT and IsFirstTimePredicted() and HalloweenKnifeArsenal then HalloweenKnifeArsenal.Menu(self)end
end

function SWEP:HandleKnifeCommand(cmd)
    local buttons = bit.band(cmd:GetButtons(),bit.bor(IN_ATTACK,IN_ATTACK2))
    local ply=self:GetOwner()
    if IsValid(ply) and HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(ply) then buttons=bit.band(buttons,IN_ATTACK) end
    if IsValid(ply) and ply:GetNW2Bool("HK.Sense",false)then
        self:SetThrowAiming(false);self.HKAfterSense=true;self:SetInputButtons(buttons);return
    end
    if IsValid(ply) and IsValid(ply:GetNW2Entity("HK.ActionWeapon"))then
        self:SetThrowAiming(false);self.HKAfterGrab=true;self:SetInputButtons(buttons);return
    end
    if self.HKAfterSense or self.HKAfterGrab or self:GetNW2Bool("HK.RequireAttackRelease",false)then
        self:SetInputButtons(buttons);self:SetQueuedLights(0)
        if buttons==0 then
            self.HKAfterGrab=nil;self.HKAfterSense=nil
            if SERVER then self:SetNW2Bool("HK.RequireAttackRelease",false)end
        end
        return
    end
    local released = bit.band(self:GetInputButtons(), bit.bnot(buttons))
    if self:GetThrowAiming() then
        if not self:CanBeginAttack() then
            self:SetThrowAiming(false)
        elseif bit.band(released, IN_ATTACK2) ~= 0 then
            self:SetThrowAiming(false)
            if SERVER then self:SetNW2Float("HK.ThrowUntil", CurTime() + 5) end
            self:StartKnifeAttack(5)
        end
        self:SetInputButtons(buttons)
        return
    end
    local pressed = bit.band(buttons,bit.bnot(self:GetInputButtons()))
    self:SetInputButtons(buttons)
    self:AdvanceKnifeCombat()
    self.HandlingInput = true
    if bit.band(pressed,IN_ATTACK) ~= 0 then self:PrimaryAttack()
    elseif bit.band(pressed,IN_ATTACK2) ~= 0 then self:SecondaryAttack() end
    self.HandlingInput = nil
end

function SWEP:StartKnifeAttack(index)
    if not self:CanBeginAttack() then return end
    local ply = self:GetOwner()
    local attack = self:GetAttackList()[index]
    self:SetNextPrimaryFire(CurTime()+attack.duration)
    self:SetNextSecondaryFire(CurTime()+attack.duration)
    self:SetSwingIndex(index)
    self:SetComboStep(attack.heavy and 0 or index)
    self:SetAttackSerial(self:GetAttackSerial()+1)
    self:SetSwingStarted(CurTime())
    self:SetSwingFinished(CurTime()+attack.duration)
    local aim=ply:EyeAngles()
    local target=not attack.throw and HalloweenKnifeTargetTrace and HalloweenKnifeTargetTrace(ply,self.AimAssistRadius,aim:Forward(),nil,self.AimAssistAngle)
    self.HKAimTarget=target and target.Entity or nil
    if SERVER then self:SetNW2Bool("HK.AttackTarget",IsValid(self.HKAimTarget));self:SetNW2Entity("HK.LungeTarget",self.HKAimTarget or NULL) end
    if target then aim=(target.HitPos-ply:GetShootPos()):Angle()end
    self:SetSwingDirection(aim)
    if not attack.throw and HS2_SendAttackVolume then HS2_SendAttackVolume(ply,self:GetMeleeVolume(),1) end
    -- Facing eases toward the committed strike direction in predicted movement.
    if SERVER then
        self.PendingImpact = {time=CurTime()+attack.impact,owner=ply,attack=attack,index=index}
        self.PendingSwingSound={at=CurTime()+math.max(0,attack.impact-.20),path=HalloweenKnifeArsenal.AttackSound(self,attack,index),serial=self:GetAttackSerial()}
    end
end

function SWEP:AdvanceKnifeCombat()
    if self:GetSwingFinished() <= 0 then return end
    local ply = self:GetOwner()
    if not IsValid(ply) or not ply:Alive() or ply:GetActiveWeapon() ~= self then
        self:StopKnife() return
    end
    if ply:GetNW2Float("HalloweenKnife.StunUntil",0) > CurTime() then
        self.PendingImpact = nil;self.PendingSwingSound = nil
        self:SetQueuedLights(0)
        self:SetSwingFinished(0)
        self:SetComboStep(0)
        return
    end
    if IsValid(self.HKAimTarget) and self:GetSwingFinished()>CurTime()
        and CurTime()<self:GetSwingStarted()+self:GetAttack().impact*.55 then
        local tr=HalloweenKnifeTargetTrace(ply,self.AimAssistRadius,ply:GetAimVector(),self.HKAimTarget,self.AimAssistAngle)
        if tr then
            local desired=(tr.HitPos-ply:GetShootPos()):Angle();local old=self:GetSwingDirection();local step=120*engine.TickInterval()
            local aim=Angle(math.ApproachAngle(old.p,desired.p,step),math.ApproachAngle(old.y,desired.y,step),0)
            self:SetSwingDirection(aim)
        else self.HKAimTarget=nil;if SERVER then self:SetNW2Bool("HK.AttackTarget",false) end end
    end
    if SERVER and not IsValid(self.HKAimTarget) then self:SetNW2Bool("HK.AttackTarget",false) end
    if SERVER and self.PendingImpact and CurTime() >= self.PendingImpact.time then
        local pending = self.PendingImpact
        self.PendingImpact = nil
        if pending.attack.throw then HalloweenKnifeArsenal.Throw(self,pending.owner) else self:DoKnifeImpact(pending.owner,pending.attack,pending.index)end
    end
    local attack = self:GetAttack()
    if attack and attack.chainAt and self:GetQueuedLights() > 0
        and CurTime() >= self:GetSwingStarted()+attack.chainAt then
        if self:CanBeginAttack() then
            self:SetQueuedLights(self:GetQueuedLights()-1)
            self:StartKnifeAttack(self:GetComboStep()+1)
            return
        end
        self:SetQueuedLights(0)
    end
    if self:GetSwingFinished() <= CurTime() then
        self:SetSwingFinished(0) self:SetQueuedLights(0) self:SetComboStep(0)
    end
end

function SWEP:DoKnifeImpact(ply, attack, index)
    attack = attack or self:GetAttack() or self:GetAttackList()[1]
    if not SERVER or not IsValid(ply) or not ply:Alive() or ply:GetActiveWeapon() ~= self then return end
    local start, direction = ply:GetShootPos(), self:GetSwingDirection():Forward()
    local def=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(self)
    local finish = start + direction * (def and def.reach or self:GetMeleeReach())
    ply:LagCompensation(true)
    local tr = util.TraceLine({start = start, endpos = finish, filter = ply, mask = MASK_SHOT})
    if not tr.Hit then
        local assisted=HalloweenKnifeTargetTrace and HalloweenKnifeTargetTrace(ply,self:GetMeleeReach(),direction,self.HKAimTarget)
        if assisted then tr=assisted;direction=(tr.HitPos-start):GetNormalized()end
    end
    if not tr.Hit then
        local radius = self.HullRadius
        tr = util.TraceHull({ start = start, endpos = finish, filter = ply,
            mins = Vector(-radius,-radius,-radius), maxs = Vector(radius,radius,radius), mask = MASK_SHOT_HULL })
        if IsValid(tr.Entity) and (tr.Entity:IsPlayer() or tr.Entity:IsNPC() or tr.Entity:IsNextBot()) then
            tr=HalloweenKnifeTargetTrace(ply,self:GetMeleeReach(),direction,tr.Entity) or {Hit=false}
        end
    end
    ply:LagCompensation(false)
    if HS2_SendAttackVolume then HS2_SendAttackVolume(ply,self:GetMeleeVolume(),1,tonumber(attack.damage) or self.Damage,DMG_SLASH,0.1) end
    if not tr.Hit or tr.HitSky then return end
    local ent = tr.Entity
    local flesh = IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot()
        or tr.MatType == MAT_FLESH or tr.MatType == MAT_BLOODYFLESH or tr.MatType == MAT_ALIENFLESH)
    local hitSound = "halloween/"..(flesh and "flesh" or "surface")..math.random(1,6)..".wav"
    self.LastImpactSound = hitSound
    HalloweenKnifePlaySound(self,hitSound,76,math.random(97,103),1,CHAN_STATIC)
    if IsValid(ent) and not ent:IsWorld() then
        local damage = DamageInfo()
        damage:SetAttacker(ply)
        damage:SetInflictor(self)
        damage:SetDamage(HalloweenKnifeDamageFor and HalloweenKnifeDamageFor(ent,attack.heavy) or attack.damage)
        damage:SetDamageType(DMG_SLASH)
        damage:SetDamagePosition(tr.HitPos)
        damage:SetDamageForce(direction * 1500)
        local before = ent:Health()
        if HalloweenKnifeApplyHit then HalloweenKnifeApplyHit(ent,damage,attack.heavy)else ent:TakeDamageInfo(damage)end
        if IsValid(ent) and ent:Health() < before and ent:Health() > 0 and HalloweenKnifeHitReaction then
            HalloweenKnifeHitReaction(ent,ply,attack,index or self:GetSwingIndex(),direction)
        end
    end
    if not flesh then util.Decal("ManhackCut",tr.HitPos+tr.HitNormal*3,tr.HitPos-tr.HitNormal*8,ply)end
    if flesh then
        local scale=HalloweenKnifeOptions.BloodScale:GetFloat()
        if scale<=0 then return end
        -- Actor marks and nearby wall splashes are emitted by ContactBlood.
        -- A second unrestricted studio decal here can hit the retargeted killer
        -- and generate malformed geometry independently of the wound effect.
        if HalloweenKnifeBlood and HalloweenKnifeBlood.Emit then HalloweenKnifeBlood.Emit(ent,5,(attack.heavy and 1.3 or 1),tr.HitPos,tr.HitNormal)
        else
            local fx = EffectData();fx:SetOrigin(tr.HitPos);fx:SetNormal(tr.HitNormal)
            util.Effect("BloodImpact", fx, true, true)
        end
    end
end

function SWEP:Think()
    local ply = self:GetOwner()
    if not IsValid(ply) or (not ply:IsPlayer() and not ply.HKMyersNextbot) then return end
    if SERVER and self.PendingSwingSound and CurTime()>=self.PendingSwingSound.at then
        local cue=self.PendingSwingSound;self.PendingSwingSound=nil
        if ply:Alive() and ply:GetActiveWeapon()==self and self:GetAttackSerial()==cue.serial and self:GetSwingFinished()>CurTime() then
            -- r33: звук привязан к анти-спаму удара. Раньше очередь накликанных ударов
            -- доигрывала цепочкой, и каждый удар давал свой звук — получался спам.
            local atk = self:GetAttack()
            local gap = math.max(0.30, (tonumber(atk and atk.impact) or 0.30) + 0.16)
            if not self.HK_NextSwingSound or CurTime() >= self.HK_NextSwingSound then
                self.HK_NextSwingSound = CurTime() + gap
                HalloweenKnifePlaySound(self,cue.path,80,100,1,CHAN_WEAPON)
                local voice = HalloweenKnifeArsenal.AttackVoice(atk)
                if voice then HalloweenKnifePlaySound(ply,voice,68,100,0.48,CHAN_VOICE) end
            end
        end
    end
    self:AdvanceKnifeCombat()
    -- Think runs on the client in singleplayer too; do not depend on predicted Deploy.
    if CLIENT and ply == LocalPlayer() and ply:GetActiveWeapon() == self and not (HS2_IsEmoting and HS2_IsEmoting(ply)) then
        local attack = self:GetAttackList()[self:GetSwingIndex()]
        local moving = ply:GetVelocity():Length2D() > 5
        local swinging = attack and self:GetSwingFinished() > CurTime()
        local speed = ply:GetVelocity():Length2D()
        local locomotion = self:GetLocomotionSequence(ply, speed, self.LastLocomotionSequence)
        self.LastLocomotionSequence = locomotion
        local name = swinging and attack.sequence or locomotion
        local vm = ply:GetViewModel()
        if IsValid(vm) then
            local id = vm:LookupSequence(name)
            if id >= 0 and (name ~= self.VMSequenceName or (not swinging and CurTime() >= (self.VMRestartAt or 0))) then
                vm:SendViewModelMatchingSequence(id)
                self.VMSequenceName = name
                self.VMRestartAt = CurTime() + math.max(vm:SequenceDuration(id), 0.1)
            end
            if swinging then
                vm:SetCycle(math.Clamp((CurTime()-self:GetSwingStarted())/attack.duration,0,0.999))
                vm:SetPlaybackRate(0)
            else
                vm:SetPlaybackRate(moving and self:GetMotionRate(locomotion, speed) or 1)
            end
        end
    end
end

if CLIENT then
    function SWEP:AdjustMouseSensitivity()
        local p=self:GetOwner()
        if IsValid(p) and p:GetNW2Bool("HK.Sense",false)then return .70 end
    end
    function SWEP:GetViewModelPosition(pos, ang)
        local owner = self:GetOwner()
        if HS2_MyersFP and HS2_MyersFP(owner) then
            return pos - ang:Up() * 68 + ang:Forward() * 8, ang
        end
        return pos, ang
    end

    function SWEP:PreDrawViewModel(vm, weapon, ply)
        local owner = IsValid(ply) and ply or self:GetOwner()
        if HS2_MyersFP and HS2_MyersFP(owner) then
            if HalloweenKnifeCinematicView and HalloweenKnifeCinematicView(owner) then return true end
            return false
        end
        return true
    end

    local function templeKnifeAttachment(ply,weapon)
        -- Temple Stab can render the weapon before the player's opaque pass.
        -- Resolve this frame's visible hand first; a previous draw's world-space
        -- attachment is not a valid socket for another camera/render pass.
        local state=HalloweenKnifeEnsureTemplePose and HalloweenKnifeEnsureTemplePose(ply,weapon)
        if not state or not state.hand or not state.socket then return end
        local hand=ply:GetBoneMatrix(state.hand)
        if not hand then return end
        local E=HalloweenKnifeEnvironment;local name=ply:GetBoneName(state.hand)
        local target,donor=E.BindProfile(state.model)[name],E.BindProfile(state.rig)[name]
        local grip=state.socket
        if target and donor then grip=target.rotation:GetInverse()*donor.rotation*grip end
        local socket=hand*grip
        weapon.HKTempleKnifeRender={frame=FrameNumber(),hand=Matrix(hand),grip=Matrix(grip),matrix=Matrix(socket)}
        return {Pos=socket:GetTranslation(),Ang=socket:GetAngles()}
    end

    function SWEP:DrawWorldModel()
        local p=self:GetOwner();local id=IsValid(p) and p:GetNW2Int("HK.EnvID",0) or 0
        local def=HalloweenKnifeEnvironment and HalloweenKnifeEnvironment.Catalog and HalloweenKnifeEnvironment.Catalog[id]
        if def and not def.knife then return end
        local owner=self:GetOwner()
        if IsValid(owner) and (owner:GetNW2Bool("HK.Shape",false) or owner:GetNW2Int("HK.Phase")==3) then return end
        local ply = self:GetOwner()
        if not IsValid(ply) then
            self:SetRenderOrigin(nil)
            self:SetRenderAngles(nil)
            self:DrawModel()
            return
        end
        local arsenal=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(self)
        local model=arsenal and id==0 and arsenal.model or "models/halloween/w_knife.mdl"
        
        local temple=def and def.id==3
        local attachment
        if temple then
            attachment=templeKnifeAttachment(ply,self)
            if not attachment then return end
        else
            local socketID=ply:LookupAttachment("halloween_knife")
            attachment=ply.HalloweenKnifeAttachment or (socketID>0 and ply:GetAttachment(socketID))
        end
        local socketFrame=FrameNumber()
        if not attachment and self.HKSocketFrame==socketFrame and self.HKSocketOwner==ply and self.HKSocketModel==ply:GetModel() then attachment=self.HKSocketAttachment end
        if not attachment and self:HasOriginalAnimations(ply) then
            -- The player model lacks the animated weapon bone: recover its
            -- changing grip from the animation donor, relative to the real hand.
            local donor=self.HKSocketDonor
            if not IsValid(donor)then
                donor=ClientsideModel("models/halloween/animation_rig.mdl",RENDERGROUP_OTHER)
                self.HKSocketDonor=donor
                if IsValid(donor)then donor:SetNoDraw(true)end
            end
            if IsValid(donor)then
                local name=ply:GetSequenceName(ply:GetSequence())
                local sequence=donor:LookupSequence(name)
                if sequence>=0 then
                    if donor:GetSequence()~=sequence then donor:ResetSequence(sequence)end
                    donor:SetPos(ply:GetPos());donor:SetAngles(Angle(0,self:GetBodyYaw(),0))
                    donor:SetPlaybackRate(0);donor:SetCycle(ply:GetCycle());donor:InvalidateBoneCache();donor:SetupBones()
                    local hand=donor:LookupBone("ValveBiped.Bip01_R_Hand")
                    local socket=donor:LookupBone("halloween_weapon")
                    local real=ply:LookupBone("ValveBiped.Bip01_R_Hand")
                    local h=hand and donor:GetBoneMatrix(hand);local k=socket and donor:GetBoneMatrix(socket)
                    local actual=real and ply:GetBoneMatrix(real)
                    if h and k and actual then
                        local m=actual*h:GetInverse()*k
                        attachment={Pos=m:GetTranslation(),Ang=m:GetAngles()}
                    end
                end
            end
        end
        if not attachment then
            local bone = ply:LookupBone("ValveBiped.Bip01_R_Hand")
            local matrix = bone and ply:GetBoneMatrix(bone)
            if not matrix then return end
            local pos,ang = LocalToWorld(Vector(2.9304,-1.5209,-0.3426),Angle(176.9139,67.9197,11.0275),matrix:GetTranslation(),matrix:GetAngles())
            attachment = {Pos=pos,Ang=ang}
        end
        if def and def.pinAt then
            local node=ply:GetNW2Entity("HK.EnvNode")
            if IsValid(node)then
                local stamp=node:GetNW2Float("HK.EnvStart",0)
                if node.HKPinStamp~=stamp then node.HKPinStamp=stamp;node.HKPinPose=nil;node.HKLastKnife=nil end
                local base=Matrix();base:SetTranslation(node:GetPos());base:SetAngles(node:GetAngles())
                local m=Matrix();m:SetTranslation(attachment.Pos);m:SetAngles(attachment.Ang)
                node.HKRenderedKnifeMatrix=Matrix(m)
                if CurTime()-stamp>=def.pinAt then
                    node.HKPinPose=node.HKPinPose or node.HKLastKnife or HalloweenKnifeEnvironment.GetSavedPinPose(node) or base:GetInverse()*m
                    if HalloweenKnifeEnvironment.StorePinPose then HalloweenKnifeEnvironment.StorePinPose(node,stamp,node.HKPinPose)end
                    node.HKRenderedKnifeMatrix=base*node.HKPinPose
                    return
                end
                node.HKLastKnife=base:GetInverse()*m
            end
        end
        self.HKSocketFrame=socketFrame;self.HKSocketOwner=ply;self.HKSocketModel=ply:GetModel();self.HKSocketAttachment=attachment
        self:SetRenderOrigin(attachment.Pos)
        self:SetRenderAngles(attachment.Ang)
        if temple then
            -- The knife itself also needs new bones after its render transform
            -- changes, including shadow/opaque/RenderView passes in one frame.
            self:InvalidateBoneCache();self:SetupBones()
        end
        if (arsenal or ply.HKMyersNextbot) and id==0 then
            local attack = self:GetAttack()
            if attack and attack.throw and self:GetSwingFinished() > CurTime()
                and CurTime() >= self:GetSwingStarted() + attack.impact then return end
            if not IsValid(self.HKArsenalModel)then
                self.HKArsenalModel=ClientsideModel(model,RENDERGROUP_OPAQUE)
                if IsValid(self.HKArsenalModel)then self.HKArsenalModel:SetNoDraw(true)end
            end
            local prop=self.HKArsenalModel
            if IsValid(prop)then
                if prop:GetModel()~=model then prop:SetModel(model)end
                local gripAngle = Angle(attachment.Ang.p, attachment.Ang.y, attachment.Ang.r)
                if self:GetNW2String("HK.WeaponType") == "pickaxe" then
                    gripAngle:RotateAroundAxis(gripAngle:Up(), 180)
                end
                prop:SetPos(attachment.Pos);prop:SetAngles(gripAngle)
                prop:SetupBones();prop:DrawModel()
            end
        else self:DrawModel()end
    end

    function SWEP:DrawHUD()
    if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()then return end
        if not HalloweenKnifeOptions.Reticle:GetBool()then return end
        local ply = self:GetOwner()
        if not IsValid(ply) or ply:GetNW2Bool("HK.Shape",false) or ply:GetNW2Bool("HK.Sense",false) then return end
        -- Project the player's attack ray so the shoulder camera cannot mislead aim.
        local direction = self:GetSwingFinished() > CurTime() and self:GetSwingDirection():Forward() or ply:GetAimVector()
        local tr = util.TraceLine({start = ply:GetShootPos(), endpos = ply:GetShootPos() + direction * self:GetMeleeReach(),
            filter = ply, mask = MASK_SHOT_HULL})
        local point = tr.HitPos:ToScreen()
        if not point.visible then return end
        surface.SetDrawColor(230,230,230,210)
        surface.DrawOutlinedRect(point.x-2,point.y-2,5,5,1)
    end
end
