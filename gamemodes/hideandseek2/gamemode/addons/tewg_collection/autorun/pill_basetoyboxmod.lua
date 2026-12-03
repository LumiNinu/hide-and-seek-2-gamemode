

-- HS2: подсветка PRwallhaks рисуется режимом (cl_init.lua, HS2_AuraHalos) тем же контуром,
-- что и остальные ауры; оранжевый halo пака по всем player* (и наблюдателям) убран

hook.Add( "PlayerFootstep", "removepillfootsteps", function()
	if CLIENT then
		if IsValid(LocalPlayer().pk_pill_ent) then
			if
				LocalPlayer().pk_pill_ent:GetPillForm() == "pill_exetoybox" ||
				LocalPlayer().pk_pill_ent:GetPillForm() == "pill_EYXtoybox" ||
				LocalPlayer().pk_pill_ent:GetPillForm() == "pill_eldermimictoybox" ||
				LocalPlayer().pk_pill_ent:GetPillForm() == "pill_vitamimictoybox"
			then
				return true
			end
		end
	end
end)


if !pcall(require,"pk_pills") then
	if SERVER then
		hook.Add("PlayerInitialSpawn","pk_pill_extfail_cl",function(ply)
			if game.SinglePlayer() || ply:IsListenServerHost() then
				ply:SendLua('notification.AddLegacy("One or more pill extensions failed to load. Did you forget to install Parakeet\'s Pill Pack?",NOTIFY_ERROR,30)')
			end
		end)
		hook.Add("Initialize","pk_pill_extfail_sv",function(ply)
			print("[ALERT] One or more pill extensions failed to load. Did you forget to install Parakeet's Pill Pack?")
		end)
	end
	return
end

AddCSLuaFile()
include("include/toyboxmod.lua")

if SERVER then
	util.AddNetworkString('PILLSJUMPCAM')
	hook.Add("PlayerDeath", "DisableRagdollPlayerDeath", function(victim)
		-- Remove any ragdoll that may have been spawned manually or otherwise
		timer.Simple(0, function()
			local ragdoll = victim:GetRagdollEntity()
			if victim:GetNWBool("EXERag") == true and IsValid(ragdoll) then
				ragdoll:Remove() -- Remove ragdoll if it was created
			end
		end)
	end)

	hook.Add("SetupPlayerVisibility", "VisibilityHandler", function()
    	for i,plr in ipairs(player.GetAll()) do
        	AddOriginToPVS(plr:GetPos())
    	end
	end)
end

if CLIENT then
	net.Receive('PILLSJUMPCAM', function()
		local ply = LocalPlayer()
		local ent = net.ReadEntity()
		local state = net.ReadBool()
		local hookname = 'pills_playercam_new_' .. tostring(ply)

		if not state then
			hook.Remove('CalcView', hookname)
			return
		end

		local transitionStart = RealTime()

		hook.Add('CalcView', hookname, function(ply, pos, angles, fov)
			if not IsValid(ply) or not ply:Alive() or not IsValid(ent) then
				hook.Remove('CalcView', hookname)
				return
			end	
			local transitionProgress = math.Clamp((RealTime() - transitionStart) / 0.25, 0, 1)
			local cam = ent:GetAttachment(ent:LookupAttachment('camera'))
			return {
				origin = LerpVector(transitionProgress, pos, cam.Pos),
				angles = LerpAngle(transitionProgress, angles, cam.Ang),
				fov = 60,
				drawviewer = false
			}
		end)
	end)
net.Receive("CreatePSludgeEffect2", function()
    local ply = LocalPlayer() -- Always applies to the local player

    if not IsValid(ply) then return end

    -- Create a particle emitter at the player's position
    local emitter = ParticleEmitter(ply:GetPos(), false)

    -- Ensure the emitter is valid
    if not emitter then return end

    -- Emit particles
    for i = 1, 190 do
        local particle = emitter:Add("particle/particle_smokegrenade", ply:GetPos() + Vector(math.Rand(-30, 30), math.Rand(-30, 30), math.Rand(0, 70)))

        if particle then
            particle:SetVelocity(Vector(math.Rand(-20, 20), math.Rand(-20, 20), math.Rand(10, 30))) -- Random movement
            particle:SetDieTime(math.Rand(1, 3)) -- Lifetime of the particle
            particle:SetStartAlpha(150) -- Starting transparency
            particle:SetEndAlpha(0) -- End transparency
            particle:SetStartSize(math.Rand(8, 12)) -- Starting size
            particle:SetEndSize(math.Rand(20, 30)) -- End size
            particle:SetRoll(math.Rand(0, 360)) -- Initial roll
            particle:SetRollDelta(math.Rand(-2, 2)) -- Rolling speed
            particle:SetColor(138,43,226) -- Purple color
            particle:SetGravity(Vector(0, 0, -50)) -- Gravity effect
            particle:SetAirResistance(1) -- Air resistance
            particle:SetCollide(true) -- Particles collide with the world
            particle:SetBounce(0.2) -- Slight bounce when hitting surfaces
        end
    end

    -- Clean up the emitter after a short delay
    timer.Simple(3, function()
        if IsValid(emitter) then
            emitter:Finish()
        end
    end)
end)

end
