

SWEP.Category				= "TFA Universal"
SWEP.Author				= "NeoSource"
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= "Fire powerful bullet."
SWEP.MuzzleAttachment			= "1" 	-- Should be "1" for CSS models or "muzzle" for hl2 models
SWEP.ShellEjectAttachment			= "2" 	-- Should be "2" for CSS models or "1" for hl2 models
SWEP.PrintName				= "Desert Eagle"		-- Weapon name (Shown on HUD)	
SWEP.Slot				= 1				-- Slot in the weapon selection menu
SWEP.SlotPos				= 1		-- Position in the slot
SWEP.DrawAmmo				= true		-- Should draw the default HL2 ammo counter
SWEP.DrawWeaponInfoBox			= true		-- Should draw the weapon info box
SWEP.BounceWeaponIcon   		= 	false	-- Should the weapon icon bounce?
SWEP.DrawCrosshair			= true		-- set false if you want no crosshair
SWEP.Weight				= 30			-- rank relative ot other weapons. bigger is better
SWEP.AutoSwitchTo			= true		-- Auto switch to if we pick it up
SWEP.AutoSwitchFrom			= true		-- Auto switch from if you pick up a better weapon
SWEP.HoldType 				= "pistol"		-- how others view you carrying the weapon
-- normal melee melee2 fist knife smg ar2 pistol rpg physgun grenade shotgun crossbow slam passive 
-- you're mostly going to use ar2, smg, shotgun or pistol. rpg and crossbow make for good sniper rifles

SWEP.DisableChambering = false
SWEP.CanBeSilenced		= false
SWEP.ViewModelFOV			= 60
SWEP.ViewModelFlip			= false
SWEP.ViewModel				= "models/weapons/v_thanezdeagle2.mdl"	-- Weapon view model 
SWEP.Base				= "tfa_gun_base"
SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true
SWEP.AdminOnly = true
SWEP.FiresUnderwater = false
SWEP.Akimbo = false

SWEP.SelectiveFire		= false

SWEP.ForceDryFireOff = true --Disables dryfire.  Set to false to enable them.
SWEP.DisableIdleAnimations = true --Disables idle animations.  Set to false to enable them.
SWEP.ForceEmptyFireOff = false --Disables empty fire animations.  Set to false to enable them.

SWEP.WorldModel = "models/weapons/w_pistol.mdl"
SWEP.ShowWorldModel = false

SWEP.WElements = {
	["element_name"] = { type = "Model", model = "models/weapons/w_thanezdeagle1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(-0.5, 0.5, 0), angle = Angle(0, 0, 180), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, material = "", skin = 0, bodygroup = {} }
}

SWEP.Primary.Sound			= Sound("weapons/desert_eagle/de_fire.wav")		-- Script that calls the primary fire sound
SWEP.Primary.RPM			= 200	-- This is in Rounds Per Minute
SWEP.Primary.RPM_Semi				= 200
SWEP.Primary.RPM_Burst = 200
SWEP.Primary.ClipSize			= 7		-- Size of a clip
SWEP.Primary.DefaultClip		= 147		-- Bullets you start with
SWEP.Primary.KickUp				= 0.7-- Maximum up recoil (rise)
SWEP.Primary.Damage				= 150
SWEP.Primary.KickDown			= 0.2	-- Maximum down recoil (skeet)
SWEP.Primary.KickHorizontal		= 0		-- Maximum up recoil (stock)
SWEP.Primary.HullSize = 1
SWEP.Primary.Force              = 0
SWEP.Primary.Automatic			= false		-- Automatic = true; Semi Auto = false
SWEP.Primary.Ammo			= "ammo_udeagle1_tfa"			-- pistol, 357, smg1, ar2, buckshot, slam, SniperPenetratedRound, AirboatGun
-- Pistol, buckshot, and slam always ricochet. Use AirboatGun for a light metal peircing shotgun pellets
SWEP.Primary.Knockback = 0

SWEP.Secondary.IronFOV			= 63		-- How much you 'zoom' in. Less is more! 	

SWEP.IronSightsSensitivity = 0.75

SWEP.data 				= {}				--The starting firemode
SWEP.data.ironsights			= 1

SWEP.DoMuzzleFlash = true --Do a muzzle flash?
SWEP.CustomMuzzleFlash = true --Disable muzzle anim events and use our custom flashes?
SWEP.AutoDetectMuzzleAttachment = false --For multi-barrel weapons, detect the proper attachment?
SWEP.MuzzleFlashEffect = "tfa_muzzleflash_generic" --Change to a string of your muzzle flash effect

SWEP.DamageType = bit.bor(DMG_NEVERGIB,DMG_AIRBOAT,DMG_BLAST)

function SWEP:ShootBullet( damage, num_bullets, aimcone )
	local bullet = {}
	bullet.Num 		= 1
	bullet.Src 		= self.Owner:GetShootPos()			
	bullet.Dir 		= self.Owner:GetAimVector()			
	bullet.Spread 	= Vector( 0,0 ,0 )	
	bullet.HullSize	= 1		
	bullet.Tracer	= 0		
	bullet.Force	= 20						
	bullet.Damage	= 150
	bullet.Callback = function(attacker,tr,dmginfo)
    -- r42: SetHealth(0) обходит блок урона — киллера-цель не трогаем
    if not (IsValid(tr.Entity) and tr.Entity:IsPlayer() and tr.Entity:Team() == TEAM_HS_KILLER) then
        tr.Entity:SetHealth(0)
    end
	dmginfo:SetDamageType(bit.bor(DMG_BLAST,DMG_NEVERGIB,DMG_AIRBOAT))
	end
	self.Owner:FireBullets( bullet )
	self:ShootEffects()
	if self:Clip1()==0 then
	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK_EMPTY)
	end
	
end

SWEP.TracerCount 		= 0 	--0 disables, otherwise, 1 in X chance

SWEP.Primary.NumShots	= 1		-- How many bullets to shoot per trigger pull
SWEP.Primary.Spread		= 0	-- Define from-the-hip accuracy 1 is terrible, .0001 is exact)
SWEP.Primary.IronAccuracy = 0 -- Ironsight accuracy, should be the same for shotguns
SWEP.MaxPenetrationCounter=4

SWEP.Primary.SpreadMultiplierMax = 1.5 --How far the spread can expand when you shoot.
SWEP.Primary.SpreadIncrement = 1/3.5 --What percentage of the modifier is added on, per shot.
SWEP.Primary.SpreadRecovery = 3 --How much the spread recovers, per second.

-- Enter iron sight info and bone mod info below

SWEP.IronSightsPos = Vector(-2.756, 5, 0.416)
SWEP.IronSightsAng = Vector(0, -0.02, 0)

SWEP.RunSightsPos = Vector(1.48, 0, -0.681)
SWEP.RunSightsAng = Vector(-8.5, 22.799, 0)
SWEP.InspectPos = Vector(6.03, -4.222, -0.603)
SWEP.InspectAng = Vector(9.63, 33.06, 0)
SWEP.Offset = {
        Pos = {
        Up = -3.6,
        Right = 2,
        Forward = 5.6,
        },
        Ang = {
        Up = 93,
        Right = -3,
        Forward = -175,
        },
		Scale = 1.2
}
