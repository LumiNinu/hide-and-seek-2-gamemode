AddCSLuaFile()

pk_pills.packStart('Pumpkin Rabbit','Pumpkin Rabbit','icon/none.png')

pk_pills.register("pill_PRtoybox",{

    printName="Pumpkin Rabbit",
	
    model="models/birdlecandles/PumpkinRabbit.mdl",
	
	modelScale="10",

    muteSteps = true,
	
    anims={
        default={
            idle="idle",
			run="run",
            walk="walk",
			attack="kill",
			jumpscare="kill",
            crouch="cidle",
        },
    },
	
    moveSpeed={
        walk=50,
        run=540,
        ducked=32,
    },
	
    sounds={
		melee="dark/PR/kill.mp3",
		jumpscare="dark/PR/kill.mp3",
		loop_stare="dark/PR/idle.wav",
        killvoice = pk_pills.helpers.makeList("dark/PR/killvoice#.mp3", 3),
        highlight = pk_pills.helpers.makeList("dark/PR/highlight#.mp3", 3),
        laugh = pk_pills.helpers.makeList("dark/PR/laugh#.mp3", 3),
    },
	

    type="ply",

    camera={
        dist=170
    },
	
    jumpPower=0,
	
    health=250000,
	
	movePoseMode="xy",
		aim={
		xPose="aim_yaw",
		yPose="aim_pitch",
		nocrosshair = true
	},
	
	canAim=function(ply,ent)
		return ent.active
	end,

init = function(ply, ent)
    if not IsValid(ent) then return end

    if not SERVER then return end
    local timerName = "CheckPlaySoundPR" .. ent:EntIndex()
    local idle = CreateSound(ent, "dark/PR/idle.wav")
    if not idle then return end
    idle:PlayEx(0, 100)

    local function StopIdle()
        timer.Remove(timerName)
        idle:Stop()
    end
    ent:CallOnRemove("HS2_PumpkinIdleSound", StopIdle)
    timer.Create(timerName, 0.1, 0, function()
        if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply, TEAM_HS_KILLER)
            or not IsValid(ent) then StopIdle() return end
        local volume = ply:GetVelocity():Length2D() > 80 and 0.35 or 1
        if ent.killlineplaying or ent.highlightlineplaying or ent.laughlineplaying then volume = 0 end
        if not idle:IsPlaying() then idle:PlayEx(0, 100) end
        idle:ChangeVolume(volume, volume == 0 and 0.12 or 0.28)
    end)
end,


--Left Click Attack Function
attack = {
    mode = 'trigger',
    func = function(ply, ent)
        local entity = nil

        -- Find the nearest player or NPC to the trigger entity
        for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 200)) do
            if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
            if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                if v == ent or v == ply then continue end
                if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                    entity = v
                    break
                end
            end
        end

        if IsValid(entity) then
            if HS2_PillFinisherGate and not HS2_PillFinisherGate(ply, ent, entity, nil) then return end
            local pill = ent:GetPuppet()

            -- Handling players
            if entity:IsPlayer() then
                entity:Freeze(true)
                entity:AddFlags(FL_NOTARGET)
                entity:DrawViewModel(false)
                entity:SetActiveWeapon(nil)

                -- Start the jump scare camera effect
                HS2_PillJumpCam(entity, pill, true, "pumpkin")
            else
                -- Disable NPC's future thinking to simulate freezing them
                entity:NextThink(CurTime() + 1e9) 
            end

            -- Move the entity into position relative to the pill
            entity:SetPos(pill:GetPos() + pill:GetForward() * 95)

            ply:Freeze(true)

            -- Play the animation and sound for the entity performing the attack
            ent:PillAnim('jumpscare')
            ent:PillSound('jumpscare')
            timer.Simple(4, function()
                ent.killlineplaying = true
                ent:PillSound('killvoice')
            end)


             timer.Simple(0.8, function()

                local offset = ply:GetRight() * math.Rand(0, 0) +
                ply:GetForward() * math.Rand(85, 85) +
		        ply:GetUp() * math.Rand(60, 60)
                
                local effectdata = EffectData()
                effectdata:SetOrigin(ply:GetPos() + offset)
                effectdata:SetNormal(ent:GetAngles():Forward())
                effectdata:SetMagnitude(3)
                effectdata:SetScale(15)
                effectdata:SetColor(0)
                effectdata:SetFlags(3)
                util.Effect("BloodImpact", effectdata)
            end)


            timer.Simple(2.85, function()

                local offset = ply:GetRight() * math.Rand(0, 0) +
                ply:GetForward() * math.Rand(95, 95) +
		        ply:GetUp() * math.Rand(65, 65)
                
                local effectdata = EffectData()
                effectdata:SetOrigin(ply:GetPos() + offset)
                effectdata:SetNormal(ent:GetAngles():Forward())
                effectdata:SetMagnitude(3)
                effectdata:SetScale(15)
                effectdata:SetColor(0)
                effectdata:SetFlags(3)
                util.Effect("bloodspray", effectdata)
                effectdata:SetOrigin(ply:GetPos() + offset)
                effectdata:SetNormal(ent:GetAngles():Forward())
                effectdata:SetMagnitude(3)
                effectdata:SetScale(15)
                effectdata:SetColor(0)
                effectdata:SetFlags(3)
                util.Effect("BloodImpact", effectdata)
                effectdata:SetOrigin(ply:GetPos() + offset)
                effectdata:SetNormal(ent:GetAngles():Forward())
                effectdata:SetMagnitude(3)
                effectdata:SetScale(15)
                effectdata:SetColor(0)
                effectdata:SetFlags(3)
                util.Effect("BloodSplash", effectdata)
            end)

            -- Timer to handle the next steps after the animation
            timer.Simple(2.85, function()
                if not IsValid(entity) or not IsValid(ent) then return end

                

                -- Handling NPCs
                if entity:IsNPC() or entity:IsNextBot() then
                    local headBone = entity:LookupBone("ValveBiped.Bip01_Head1")
                    if headBone then
                        entity:ManipulateBoneScale(headBone, Vector(0, 0, 0))
                    end
                end

                -- Handling Players
                if entity:IsPlayer() then
                    local finalRagdoll = ents.Create("prop_ragdoll")
                    finalRagdoll:SetModel(entity:GetModel())
                    finalRagdoll:SetPos(entity:GetPos())
                    finalRagdoll:SetAngles(entity:GetAngles())
                    finalRagdoll:Spawn()

                    -- Set ragdoll physics
                    for i = 0, entity:GetBoneCount() - 1 do
                        local phys = finalRagdoll:GetPhysicsObjectNum(i)
                        if IsValid(phys) then
                            local pos, ang = entity:GetBonePosition(i)
                            phys:SetPos(pos)
                            phys:SetAngles(ang)
                            phys:Wake()
                        end
                    end

                    -- Manipulate head bone
                    local headBone = finalRagdoll:LookupBone("ValveBiped.Bip01_Head1")
                    if headBone then
                        finalRagdoll:ManipulateBoneScale(headBone, Vector(0, 0, 0))
                    end
                end

                -- Freeze and reset player settings
                ply:Freeze(false)

                -- Kill the player or damage the NPC
                if entity:IsPlayer() then
                    entity:Kill(ply)
                    HS2_PillJumpCam(entity, pill, false, "pumpkin")
                    entity:RemoveFlags(FL_NOTARGET)
                    entity:Freeze(false)
                    entity:DrawViewModel(true)
                else
                    entity:NextThink(CurTime()) 
                    entity:TakeDamage(1e9, ply)
                end
            end)
        else
            -- No valid target, perform normal attack animation
        end

        timer.Simple(3, function()
            ply.OnHold = false
        end)

        -- Timer to reset hold state
        timer.Simple(10, function()
            ent.killlineplaying = false
        end)
    end,
},

attack2 = {
    mode = "trigger",
    func = function(ply, ent)
        if not IsValid(ply) then return end

        ent.highlightlineplaying = true

        local cooldown = 60
        local lastUse = ply._lastWallUse or 0
        local now = CurTime()

        if now - lastUse < cooldown then
            local timeLeft = math.ceil(cooldown - (now - lastUse))
            ply:ChatPrint(string.format(HS2_TR(ply, "Подсветка перезаряжается: осталось %s с.", "Highlight on cooldown: %ss left.", "Destaque em recarga: restam %s s.", "Resaltado en recarga: quedan %s s."), timeLeft))
            return
        end

        if ply.OnHold then return end

        ent:PillSound("highlight")
        ply:SetNWBool("PRwallhaks", true)
        ply.wallsdelay = true
        ply._lastWallUse = now
        timer.Simple(5, function()
            ent.highlightlineplaying = false
        end)

        timer.Simple(10, function()
            if IsValid(ply) then
                ply:SetNWBool("PRwallhaks", false)
            end
        end)

        timer.Simple(cooldown, function()
            if IsValid(ply) then
                ply.wallsdelay = false
            end
        end)
    end,
},




    noragdoll=true,
	
	-- R click function
   	reload=function(ply,ent)
        ent.laughlineplaying = true
        ent:PillSound('laugh')
        ent.laughonhold = true
        timer.Simple(2.5, function()
            ent.laughonhold = false
        end)
        timer.Simple(4, function()
            ent.laughlineplaying = false
        end)
	end,
	
    -- F Click function
    flashlight=function(ply,ent)

    end,
	
	-- Jump Attack Spacebar Function 
    jump = function(ply, ent)
	    
    end
})



