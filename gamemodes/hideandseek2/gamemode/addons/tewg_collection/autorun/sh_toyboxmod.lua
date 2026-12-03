if CLIENT then

	net.Receive("EYXcustommessage", function(len)
		local args = net.ReadTable();
		chat.AddText(unpack(args));
	end);

local function EYXEffect(entity)
    if not IsValid(entity) then return end

    -- Create an emitter at the entity's position
    local emitter = ParticleEmitter(entity:GetPos())

    -- Emit the particles around the entity
    local particleCount = 350
    local gravity = Vector(0, 0, 0) -- No gravity to allow particles to expand outwards

    for i = 1, particleCount do
        local particle = emitter:Add("effects/yj_test/line02_alp", entity:GetPos())

        if particle then
            particle:SetLifeTime(0)
            particle:SetDieTime(2) -- Set die time for particles

            -- Set initial size and size delta
            particle:SetStartSize(5)
            particle:SetEndSize(1) -- Size shrinks over time

            -- Set color to red
            particle:SetColor(255, 0, 0) -- Red color for the teleport effect

            -- Set alpha over time
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)

            -- Set roll and roll delta
            particle:SetRoll(math.Rand(-360, 360))
            particle:SetRollDelta(math.Rand(50, 150))

            -- Velocity - make particles expand outward from the entity
            local angle = Angle(0, math.Rand(0, 360), math.Rand(-90, 90)) -- Random direction around entity's body
            local spreadDir = angle:Forward() * math.Rand(50, 100) -- Spread outward from the body
            particle:SetVelocity(spreadDir)

            -- Apply gravity (optional, light gravity to make particles float a bit)
            particle:SetGravity(gravity)

            -- Air resistance to slow down the particles
            particle:SetAirResistance(10) -- Resistance to slow down the particles

            -- Position the particle to surround the entity's body (in 3D space)
            local posOffset = Vector(math.Rand(-15, 15), math.Rand(-15, 15), math.Rand(0, 120)) -- Random offsets around the body
            particle:SetPos(entity:GetPos() + posOffset)

            particle:SetNextThink(CurTime())
        end
    end

            local effect = ClientsideModel("models/props_junk/watermelon01.mdl")
            if not IsValid(effect) then return end
            local player = entity
            effect:SetNoDraw(true)
            effect:SetPos(player:GetPos() + Vector(0, 0, 1))
            local effectDuration = 0.8
            local fadeInTime = .2
            local duration = effectDuration
            local fadeOutTime = .2
            local startTime = CurTime()
            local alpha = 0
            local rotationSpeed = 5

            hook.Add("PostDrawTranslucentRenderables", "DrawAfflictionEffect" .. player:EntIndex(), function()
                if not IsValid(effect) then 
                    hook.Remove("PostDrawTranslucentRenderables", "DrawAfflictionEffect" .. player:EntIndex())
                    return 
                end

                local timeElapsed = CurTime() - startTime

                if timeElapsed < fadeInTime then
                    alpha = math.Clamp((timeElapsed / fadeInTime) * 255, 0, 150)
                elseif timeElapsed < duration then
                    alpha = 150
                elseif timeElapsed < duration + fadeOutTime then
                    alpha = math.Clamp(255 - ((timeElapsed - duration) / fadeOutTime) * 255, 0, 150)
                else
                    alpha = 0
                    effect:Remove()
                    hook.Remove("PostDrawTranslucentRenderables", "DrawAfflictionEffect" .. player:EntIndex())
                    timer.Remove("AfflictionEffectRotate" .. player:EntIndex())
                    return
                end

                local rotationAngle = (CurTime() * rotationSpeed) % 360

                local color = Color(59, 0, 0, alpha)
                local matEffect = Material("effects/lava_05_a")

                render.SetMaterial(matEffect)
                render.DrawQuadEasy(effect:GetPos(), Vector(0, 0, 1), 80, 80, color, rotationAngle)
            end)

            player:CallOnRemove("RemoveAfflictionEffect" .. player:EntIndex(), function()
                if IsValid(effect) then
                    effect:Remove()
                end
                hook.Remove("PostDrawTranslucentRenderables", "DrawAfflictionEffect" .. player:EntIndex())
                timer.Remove("AfflictionEffectRotate" .. player:EntIndex())
            end)
        

    timer.Simple(1.5, function()
        if IsValid(emitter) then
            emitter:Finish()
        end
    end)
end

local function EYXEffect2(entity)
    if not IsValid(entity) then return end

    -- Find the head/skull bone position
    local boneID = entity:LookupBone("ValveBiped.Bip01_Head1") -- Assuming the entity has a head bone
    if not boneID then return end

    local headPos, headAng = entity:GetBonePosition(boneID) + Vector(0,0,2)

    -- Create an emitter at the head's position
    local emitter = ParticleEmitter(headPos)

    -- Emit the particles around the head
    local particleCount = 350
    local gravity = Vector(0, 0, 0) -- No gravity to allow particles to expand outwards

    for i = 1, particleCount do
        local particle = emitter:Add("effects/efx_wisp_03", headPos)

        if particle then
            particle:SetLifeTime(0)
            particle:SetDieTime(2) -- Set die time for particles

            -- Set initial size and size delta
            particle:SetStartSize(3)
            particle:SetEndSize(1) -- Size shrinks over time

            -- Set color to red
            particle:SetColor(255, 0, 0) -- Red color for the effect

            -- Set alpha over time
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)

            -- Set roll and roll delta
            particle:SetRoll(math.Rand(-360, 360))
            particle:SetRollDelta(math.Rand(50, 150))

            -- Velocity - make particles expand outward from the head
            local angle = Angle(0, math.Rand(0, 360), math.Rand(-90, 90)) -- Random direction around the head
            local spreadDir = angle:Forward() * math.Rand(5, 10) -- Spread outward from the head
            particle:SetVelocity(spreadDir)

            -- Apply gravity (optional, light gravity to make particles float a bit)
            particle:SetGravity(gravity)

            -- Air resistance to slow down the particles
            particle:SetAirResistance(10)

            -- Offset to keep particles around the head region
            local posOffset = Vector(math.Rand(-1, 1), math.Rand(-1, 1), math.Rand(-1, 1)) -- Random offsets around the head
            particle:SetPos(headPos + posOffset)

            particle:SetNextThink(CurTime())
        end
    end

    timer.Simple(1.5, function()
        if IsValid(emitter) then
            emitter:Finish()
        end
    end)
end


net.Receive("EYXTPEFFECT", function(len)
    -- HS2: пустое/битое сообщение не должно ронять клиент
    if not len or len < 4 then return end
    local ply = net.ReadEntity()
	local type = len >= 8 and net.ReadFloat() or 0
	if type and type == 2 then
	    EYXEffect2(ply)
	else
	
        EYXEffect(ply)
	end
end)


local jumpscareMaterial = Material("sonicjumpscare")
local jumpscareMaterial2 = Material("sonicjumpscare2")
local jumpscareAlpha = 15 -- Initial alpha for the jumpscare image
local jumpscareStartTime = 0
local isFading = false

hook.Add("HUDPaint", "DisplayJumpscareHUD", function()
    local ply = LocalPlayer()

    if ply:GetNWBool("EYXjumpscare", false) then
        -- Draw the jumpscare material with the current alpha
        surface.SetDrawColor(255, 255, 255, 5)
        surface.SetMaterial(jumpscareMaterial)
        surface.DrawTexturedRect(0, -ScrH() / 2, ScrW(), ScrH() * 2)

    end
    if ply:GetNWBool("EYXjumpscare2", false) then
        -- Draw the jumpscare material with the current alpha
        surface.SetDrawColor(255, 255, 255, 5)
        surface.SetMaterial(jumpscareMaterial2)
        surface.DrawTexturedRect(0, -ScrH() / 2, ScrW(), ScrH() * 2)

    end
end)


end

if SERVER then
util.AddNetworkString( "EYXTPEFFECT" )
util.AddNetworkString( "EYXcustommessage" )
util.AddNetworkString("Transformstart")
util.AddNetworkString("Transformend")
-- Credit to: https://steamcommunity.com/sharedfiles/filedetails/?id=1697376012
local ply = FindMetaTable( "Player" )
function ply:custommessage(...)
	local args = {...}
	
	net.Start( "EYXcustommessage" )
	net.WriteTable(args)
	net.Send(self)
end
end


if SERVER then
util.AddNetworkString("Transformstart")
util.AddNetworkString("Transformend")

hook.Add("PlayerDeath", "DisableRagdollPlayerDeathEYX", function(victim)
    if victim.grab != true then return end
    timer.Simple(0, function()
        local ragdoll = victim:GetRagdollEntity()
        if IsValid(ragdoll) then
            ragdoll:Remove() 
        end
    end)
end)
end