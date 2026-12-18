AddCSLuaFile()

pk_pills.packStart("Gentoi's Toybox","Gentoi's Toybox","icon/toybox.png")

pk_pills.register("pill_exetoybox",{

    printName="EXE",
	
    model="models/meyou/meyouva/exe.mdl",
	
	modelScale="11",

    muteSteps = true,
	
    anims={
        default={
            idle="idle",
			run="run",
            walk="walk",
			attack="kill",
			jumpscare="kill",
			placetrap="trap",
			charge="charge",
            chargehit="bite",
        },
    },
	
    moveSpeed={
        walk=50,
        run=540,
        ducked=100,
    },
	
    sounds={
		melee="dark/exe/kill.wav",
        sound1="dark/EXE/g2.wav",
        sound2="dark/EXE/h2.wav",
		jumpscare="dark/exe/kill.wav",
		charge="dark/exe/tooslow.wav",
		chargehit="dark/exe/grab.wav",
		missattack="dark/EXE/missattack.wav",
		placetrap="dark/exe/placetrap.wav",
		trap="dark/exe/trap.wav",
		detect="dark/exe/detect.wav",
        trap="dark/exe/trap.wav",
    },
	

    type="ply",

    camera={
        offset = Vector(0, 0, 90),
        dist=120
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
	
	attack = {
        mode = "trigger",
        func = function(ply, ent)
            if ply.isInvisible then return end
            if not ent.cloaked then
                entAlienOn = true

                local spherePeople = {}
                for i,thing in ipairs(ents.FindInSphere(ent:GetPos(), 150)) do
                    if HS2_PillSkipTarget and HS2_PillSkipTarget(thing, ply) then continue end -- HS2: только живые выжившие
                    if thing:IsPlayer() or thing:IsNPC() or thing:IsNextBot() then
                        if thing:IsPlayer() and thing:Team() == TEAM_SPECTATOR then else table.Add(spherePeople, {thing}) end
                    end
                end
    
                for k, v in pairs(spherePeople) do
                    if v ~= ply and v:Health() > 0 then
                        if v:IsPlayer() or v:IsNPC() or v:IsNextBot() then
                            if not v:IsValid() then return end
                            if v:IsPlayer() and v:Team() == TEAM_SPECTATOR then return end
                            v.hasFlipped = false
                            if v:GetPos():Distance(ply:GetPos()) > 150 then return "failed" end
                            if v:GetNWInt("badguy") == true then return end
                            if ent.grab == true then return end
                            if HS2_PillFinisherGate and not HS2_PillFinisherGate(ply, ent, v, nil) then return end
                            --if v:IsPlayer() and v:Team() == TEAM_SPECTATOR then return end
                            ent.grab = true
                            v.grab = true
                            if not v:IsNextBot() or not v:IsNPC() then
                                if v:IsPlayer() then
                                
                                    local activeWeapon = v:GetActiveWeapon()
                                    if IsValid(activeWeapon) then
                                        activeWeapon:Remove()
                                    end
                                    v:StripWeapons()
                                
                                    v:SetMoveType( MOVETYPE_NONE )
                                    v:SetNoDraw(true)
                                end
                            end
local direction = (ent:GetPos() - v:GetPos()):GetNormalized()

    -- Convert direction to an angle
    local targetAngle = direction:Angle()

    -- Keep pitch (X-axis rotation) level, only rotate around yaw (Y-axis)
    targetAngle.p = 0
    targetAngle.r = 0

    -- Apply new angle instantly
    v:SetAngles(targetAngle)

    -- If it's a player, also adjust their view direction instantly
    if v:IsPlayer() then
        v:SetEyeAngles(targetAngle)
    end
                            
                             
                            ply:Freeze(true)
                            
                            if v:IsNextBot() or v:IsNPC() then
                            
                                v:SetNPCState(NPC_STATE_NONE)
    
                                v:SetSchedule(SCHED_NONE) 
    
                            
                            end

                            local ragdoll_dynamic = ents.Create("prop_dynamic")
                            if not IsValid(ragdoll_dynamic) then return end
                            local seq = ragdoll_dynamic:LookupSequence("wos_exedeath")
                            ragdoll_dynamic:SetModel(v:GetModel())
                            ragdoll_dynamic:SetPos(ent:GetPos() + ent:GetPuppet():GetForward() * 75 + Vector(0, 0, 1))
                            if v:IsNPC() or v:IsNextBot() then
                                ragdoll_dynamic:SetModelScale(0)
                            else
                                ragdoll_dynamic:SetModelScale(1)
                            end

                            timer.Create(v:EntIndex() .. "_SequenceTimer", 0.0001, 500, function()
                                if IsValid(ragdoll_dynamic) then
                                    local seq = ragdoll_dynamic:LookupSequence("wos_exedeath")
                                    ragdoll_dynamic:ResetSequence(seq)
                                    ragdoll_dynamic:SetCycle(0)
                                end
                            end)
                            ragdoll_dynamic:Spawn()

                            for i = 0, ragdoll_dynamic:GetPhysicsObjectCount() - 1 do
                                local phys = ragdoll_dynamic:GetPhysicsObjectNum(i)
                                if IsValid(phys) then
                                    phys:EnableMotion(false)
                                end
                            end
    
                            timer.Simple(.3, function()
                            v:SetNWBool("isPlayingDeathAnim", true)
							end )
                            timer.Simple(.1, function() if not IsValid(ent) then return end ent:SetNWBool("posgrabcheck", true) end)
    
                            local moveUpAmount = 0
                            local moveBackAmount = 40
                            local moveSpeed = 0
                            local moveSpeed2 = 0
    
                            hook.Add("Think", v:EntIndex() .. "_GrabThinkEXE", function()
                                if IsValid(ent) and ent:GetNWBool("posgrabcheck") == true then
                                    moveUpAmount = moveUpAmount + moveSpeed
                                    moveBackAmount = moveBackAmount + moveSpeed
									
									if !IsValid(v) or !IsValid(ent) then
									
									    hook.Remove("Think", v:EntIndex() .. "_GrabThinkEXE")
									
									end
    
                                 

									v:SetPos(ent:GetPos() + ent:GetPuppet():GetForward() * 75)
                                    ragdoll_dynamic:SetPos(ent:GetPos() + ent:GetPuppet():GetForward() * 75 + Vector(0, 0, 1))
    
           
local direction = (ent:GetPos() - v:GetPos()):GetNormalized()

    -- Convert direction to an angle
    local targetAngle = direction:Angle()

    -- Keep pitch (X-axis rotation) level, only rotate around yaw (Y-axis)
    targetAngle.p = 0
    targetAngle.r = 0

    -- Apply new angle instantly
    v:SetAngles(targetAngle)

    -- If it's a player, also adjust their view direction instantly
    if v:IsPlayer() then
        v:SetEyeAngles(targetAngle)
    end
			

    
    
                                else
                                    if not v.hasFlipped then
                                    local puppetAngles = ent:GetPuppet():GetAngles() 
                                    puppetAngles.y = puppetAngles.y - 180 
                                    ragdoll_dynamic:SetAngles(puppetAngles)
		                        	if v:IsPlayer() then
		                        	   // v:SetEyeAngles(puppetAngles)
		                        	end
									//v:SetAngles(puppetAngles)

                                    v.hasFlipped = true 
                                    end


                                v:SetPos(ent:GetPos() + ent:GetPuppet():GetForward() * 75)

                                local puppetAngles = ent:GetPuppet():GetAngles()



                                if v:IsPlayer() then
                                    //v:SetEyeAngles(puppetAngles)
		                        	v:Freeze(true)
                                end
                                end
                            end)
    
                            timer.Simple(2, function()
                                if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                                local effectdata = EffectData()
                                effectdata:SetOrigin(ply:LocalToWorld(Vector(90, 0, 40)))
                                effectdata:SetNormal(ent:GetAngles():Forward())
                                effectdata:SetMagnitude(3)
                                effectdata:SetScale(15)
                                effectdata:SetColor(0)
                                effectdata:SetFlags(3)
                                util.Effect("bloodspray", effectdata)
                            end)
    
                            timer.Simple(2.1, function()
                                hook.Remove("Think", v:EntIndex() .. "_GrabThinkEXE")
                                timer.Remove(v:EntIndex() .. "_SequenceTimer")
                                ply:Freeze(false)
								                            v:SetNWBool("isPlayingDeathAnim", false)
                                
                                local lookUpAngle = Angle(-90, 0, 0)
                                if v:IsPlayer() then
                                    v:Freeze(false)
                                     v:SetEyeAngles(lookUpAngle)
                                end
    
                                if IsValid(ent) and IsValid(v) then
                                    if v:IsNPC() or v:IsNextBot() then
                                        local headBone = v:LookupBone("ValveBiped.Bip01_Head1")
                                        if headBone then
                                            v:ManipulateBoneScale(headBone, Vector(0, 0, 0))
                                        end

                                        local RanimBone = v:LookupBone("ValveBiped.Anim_Attatchment_RH")
                                        if RanimBone then
                                            v:ManipulateBoneScale(RanimBone, Vector(0, 0, 0))
                                        end

                                        local LanimBone = v:LookupBone("ValveBiped.Anim_Attatchment_LH")
                                        if LanimBone then
                                            v:ManipulateBoneScale(LanimBone, Vector(0, 0, 0))
                                        end
                                        
                                        local forwardBone = v:LookupBone("ValveBiped.forward")
                                        if forwardBone then
                                            v:ManipulateBoneScale(forwardBone, Vector(0, 0, 0))
                                        end

                                        local bodyBone = v:LookupBone("ValveBiped.Bip01_Spine")
                                        if bodyBone then
                                            v:ManipulateBoneScale(bodyBone, Vector(0, 0, 0))
                                        end

                                        local bodyBone1 = v:LookupBone("ValveBiped.Bip01_Spine1")
                                        if bodyBone1 then
                                            v:ManipulateBoneScale(bodyBone1, Vector(0, 0, 0))
                                        end

                                        local bodyBone2 = v:LookupBone("ValveBiped.Bip01_Spine2")
                                        if bodyBone2 then
                                            v:ManipulateBoneScale(bodyBone2, Vector(0, 0, 0))
                                        end

                                        local bodyBone3 = v:LookupBone("ValveBiped.Bip01_Spine4")
                                        if bodyBone3 then
                                            v:ManipulateBoneScale(bodyBone3, Vector(0, 0, 0))
                                        end

                                        local pelvisBone = v:LookupBone("ValveBiped.Bip01_Pelvis")
                                        if pelvisBone then
                                            v:ManipulateBoneScale(pelvisBone, Vector(0, 0, 0))
                                        end

                                        local leftshoulderBone = v:LookupBone("ValveBiped.Bip01_L_Clavicle")
                                        if leftshoulderBone then
                                            v:ManipulateBoneScale(leftshoulderBone, Vector(0, 0, 0))
                                        end

                                        local rightshoulderBone = v:LookupBone("ValveBiped.Bip01_R_Clavicle")
                                        if rightshoulderBone then
                                            v:ManipulateBoneScale(rightshoulderBone, Vector(0, 0, 0))
                                        end

                                        local neckBone = v:LookupBone("ValveBiped.Bip01_Neck1")
                                        if neckBone then
                                            v:ManipulateBoneScale(neckBone, Vector(0, 0, 0))
                                        end

                                        local rightupperarmBone = v:LookupBone("ValveBiped.Bip01_R_UpperArm")
                                        if rightupperarmBone then
                                            v:ManipulateBoneScale(rightupperarmBone, Vector(0, 0, 0))
                                        end
                                        
                                        local leftupperarmBone = v:LookupBone("ValveBiped.Bip01_L_UpperArm")
                                        if leftupperarmBone then
                                            v:ManipulateBoneScale(leftupperarmBone, Vector(0, 0, 0))
                                        end

                                        local rightforearmBone = v:LookupBone("ValveBiped.Bip01_R_Forearm")
                                        if rightforearmBone then
                                            v:ManipulateBoneScale(rightforearmBone, Vector(0, 0, 0))
                                        end
                                        
                                        local leftforearmBone = v:LookupBone("ValveBiped.Bip01_L_Forearm")
                                        if leftforearmBone then
                                            v:ManipulateBoneScale(leftforearmBone, Vector(0, 0, 0))
                                        end

                                        local lefthandBone = v:LookupBone("ValveBiped.Bip01_L_Hand")
                                        if lefthandBone then
                                            v:ManipulateBoneScale(lefthandBone, Vector(0, 0, 0))
                                        end

                                        local righthandBone = v:LookupBone("ValveBiped.Bip01_R_Hand")
                                        if righthandBone then
                                            v:ManipulateBoneScale(righthandBone, Vector(0, 0, 0))
                                        end

                                        local LT = v:LookupBone("ValveBiped.Bip01_L_Finger0")
                                        if LT then
                                            v:ManipulateBoneScale(LT, Vector(0, 0, 0))
                                        end

                                        local LT1 = v:LookupBone("ValveBiped.Bip01_L_Finger01")
                                        if LT1 then
                                            v:ManipulateBoneScale(LT1, Vector(0, 0, 0))
                                        end

                                        local LT2 = v:LookupBone("ValveBiped.Bip01_L_Finger02")
                                        if LT2 then
                                            v:ManipulateBoneScale(LT2, Vector(0, 0, 0))
                                        end

                                        local LF1 = v:LookupBone("ValveBiped.Bip01_L_Finger1")
                                        if LF1 then
                                            v:ManipulateBoneScale(LF1, Vector(0, 0, 0))
                                        end

                                        local LF11 = v:LookupBone("ValveBiped.Bip01_L_Finger11")
                                        if LF11 then
                                            v:ManipulateBoneScale(LF11, Vector(0, 0, 0))
                                        end

                                        local LF12 = v:LookupBone("ValveBiped.Bip01_L_Finger12")
                                        if LF12 then
                                            v:ManipulateBoneScale(LF12, Vector(0, 0, 0))
                                        end

                                        local LF2 = v:LookupBone("ValveBiped.Bip01_L_Finger2")
                                        if LF2 then
                                            v:ManipulateBoneScale(LF2, Vector(0, 0, 0))
                                        end

                                        local LF21 = v:LookupBone("ValveBiped.Bip01_L_Finger21")
                                        if LF21 then
                                            v:ManipulateBoneScale(LF21, Vector(0, 0, 0))
                                        end

                                        local LF22 = v:LookupBone("ValveBiped.Bip01_L_Finger22")
                                        if LF22 then
                                            v:ManipulateBoneScale(LF22, Vector(0, 0, 0))
                                        end

                                        local LF3 = v:LookupBone("ValveBiped.Bip01_L_Finger3")
                                        if LF3 then
                                            v:ManipulateBoneScale(LF3, Vector(0, 0, 0))
                                        end

                                        local LF31 = v:LookupBone("ValveBiped.Bip01_L_Finger31")
                                        if LF31 then
                                            v:ManipulateBoneScale(LF31, Vector(0, 0, 0))
                                        end

                                        local LF32 = v:LookupBone("ValveBiped.Bip01_L_Finger32")
                                        if LF32 then
                                            v:ManipulateBoneScale(LF32, Vector(0, 0, 0))
                                        end

                                        local LF4 = v:LookupBone("ValveBiped.Bip01_L_Finger4")
                                        if LF4 then
                                            v:ManipulateBoneScale(LF4, Vector(0, 0, 0))
                                        end

                                        local LF41 = v:LookupBone("ValveBiped.Bip01_L_Finger41")
                                        if LF41 then
                                            v:ManipulateBoneScale(LF41, Vector(0, 0, 0))
                                        end

                                        local LF42 = v:LookupBone("ValveBiped.Bip01_L_Finger42")
                                        if LF42 then
                                            v:ManipulateBoneScale(LF42, Vector(0, 0, 0))
                                        end

                                        local RT = v:LookupBone("ValveBiped.Bip01_R_Finger0")
                                        if RT then
                                            v:ManipulateBoneScale(RT, Vector(0, 0, 0))
                                        end

                                        local RT1 = v:LookupBone("ValveBiped.Bip01_R_Finger01")
                                        if RT1 then
                                            v:ManipulateBoneScale(RT1, Vector(0, 0, 0))
                                        end

                                        local RT2 = v:LookupBone("ValveBiped.Bip01_R_Finger02")
                                        if RT2 then
                                            v:ManipulateBoneScale(RT2, Vector(0, 0, 0))
                                        end

                                        local RF1 = v:LookupBone("ValveBiped.Bip01_R_Finger1")
                                        if RF1 then
                                            v:ManipulateBoneScale(RF1, Vector(0, 0, 0))
                                        end

                                        local RF11 = v:LookupBone("ValveBiped.Bip01_R_Finger11")
                                        if RF11 then
                                            v:ManipulateBoneScale(RF11, Vector(0, 0, 0))
                                        end

                                        local RF12 = v:LookupBone("ValveBiped.Bip01_R_Finger12")
                                        if RF12 then
                                            v:ManipulateBoneScale(RF12, Vector(0, 0, 0))
                                        end


                                        local RF2 = v:LookupBone("ValveBiped.Bip01_R_Finger2")
                                        if RF2 then
                                            v:ManipulateBoneScale(RF2, Vector(0, 0, 0))
                                        end

                                        local RF21 = v:LookupBone("ValveBiped.Bip01_R_Finger21")
                                        if RF21 then
                                            v:ManipulateBoneScale(RF21, Vector(0, 0, 0))
                                        end

                                        local RF22 = v:LookupBone("ValveBiped.Bip01_R_Finger22")
                                        if RF22 then
                                            v:ManipulateBoneScale(RF22, Vector(0, 0, 0))
                                        end

                                        local RF3 = v:LookupBone("ValveBiped.Bip01_R_Finger3")
                                        if RF3 then
                                            v:ManipulateBoneScale(RF3, Vector(0, 0, 0))
                                        end

                                        local RF31 = v:LookupBone("ValveBiped.Bip01_R_Finger31")
                                        if RF31 then
                                            v:ManipulateBoneScale(RF31, Vector(0, 0, 0))
                                        end

                                        local RF32 = v:LookupBone("ValveBiped.Bip01_R_Finger32")
                                        if RF32 then
                                            v:ManipulateBoneScale(RF32, Vector(0, 0, 0))
                                        end

                                        local RF4 = v:LookupBone("ValveBiped.Bip01_R_Finger4")
                                        if RF4 then
                                            v:ManipulateBoneScale(RF4, Vector(0, 0, 0))
                                        end

                                        local RF41 = v:LookupBone("ValveBiped.Bip01_R_Finger41")
                                        if RF41 then
                                            v:ManipulateBoneScale(RF41, Vector(0, 0, 0))
                                        end

                                        local RF42 = v:LookupBone("ValveBiped.Bip01_R_Finger42")
                                        if RF42 then
                                            v:ManipulateBoneScale(RF42, Vector(0, 0, 0))
                                        end
                                    end
                                    local dmg = DamageInfo()
                                    dmg:SetDamage(1000000)
                                    dmg:SetAttacker(ply)
                                    dmg:SetInflictor(ply)
                                    dmg:SetDamageForce(Vector(5, 5, 5)) 
                                    v:TakeDamageInfo(dmg)
                                    if IsValid(v) then
                                        if v:IsPlayer() then
                                            v.HS2_KillCredit = ply
                                            v:KillSilent()
                                            v:SetNoDraw(false)
                                            v.hasFlipped = false
                        
                                        end
                                        if v:IsPlayer() then
                                        local finalRagdoll = ents.Create("prop_ragdoll")
                                        finalRagdoll:SetModel(v:GetModel())
                                        finalRagdoll:SetPos(v:GetPos())
                                        finalRagdoll:SetAngles(v:GetAngles())
                                        finalRagdoll:Spawn()
    
                                        for i = 0, v:GetBoneCount() - 1 do
                                            local phys = finalRagdoll:GetPhysicsObjectNum(i)
                                            if IsValid(phys) then
                                                local pos, ang = v:GetBonePosition(i)
                                                phys:SetPos(pos)
                                                phys:SetAngles(ang)
                                                phys:Wake()
                                            end
                                        end

                                        ragdoll_dynamic:Remove()
    
                                        local headBone = finalRagdoll:LookupBone("ValveBiped.Bip01_Head1")
                                        if headBone then
                                            finalRagdoll:ManipulateBoneScale(headBone, Vector(0, 0, 0))
                                        end

                                        local RanimBone = finalRagdoll:LookupBone("ValveBiped.Anim_Attatchment_RH")
                                        if RanimBone then
                                            finalRagdoll:ManipulateBoneScale(RanimBone, Vector(0, 0, 0))
                                        end

                                        local LanimBone = finalRagdoll:LookupBone("ValveBiped.Anim_Attatchment_LH")
                                        if LanimBone then
                                            finalRagdoll:ManipulateBoneScale(LanimBone, Vector(0, 0, 0))
                                        end
                                        
                                        local forwardBone = finalRagdoll:LookupBone("ValveBiped.forward")
                                        if forwardBone then
                                            finalRagdoll:ManipulateBoneScale(forwardBone, Vector(0, 0, 0))
                                        end

                                        local bodyBone = finalRagdoll:LookupBone("ValveBiped.Bip01_Spine")
                                        if bodyBone then
                                            finalRagdoll:ManipulateBoneScale(bodyBone, Vector(0, 0, 0))
                                        end

                                        local bodyBone1 = finalRagdoll:LookupBone("ValveBiped.Bip01_Spine1")
                                        if bodyBone1 then
                                            finalRagdoll:ManipulateBoneScale(bodyBone1, Vector(0, 0, 0))
                                        end

                                        local bodyBone2 = finalRagdoll:LookupBone("ValveBiped.Bip01_Spine2")
                                        if bodyBone2 then
                                            finalRagdoll:ManipulateBoneScale(bodyBone2, Vector(0, 0, 0))
                                        end

                                        local bodyBone3 = finalRagdoll:LookupBone("ValveBiped.Bip01_Spine4")
                                        if bodyBone3 then
                                            finalRagdoll:ManipulateBoneScale(bodyBone3, Vector(0, 0, 0))
                                        end

                                        local pelvisBone = finalRagdoll:LookupBone("ValveBiped.Bip01_Pelvis")
                                        if pelvisBone then
                                            finalRagdoll:ManipulateBoneScale(pelvisBone, Vector(0, 0, 0))
                                        end

                                        local leftshoulderBone = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Clavicle")
                                        if leftshoulderBone then
                                            finalRagdoll:ManipulateBoneScale(leftshoulderBone, Vector(0, 0, 0))
                                        end

                                        local rightshoulderBone = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Clavicle")
                                        if rightshoulderBone then
                                            finalRagdoll:ManipulateBoneScale(rightshoulderBone, Vector(0, 0, 0))
                                        end

                                        local neckBone = finalRagdoll:LookupBone("ValveBiped.Bip01_Neck1")
                                        if neckBone then
                                            finalRagdoll:ManipulateBoneScale(neckBone, Vector(0, 0, 0))
                                        end

                                        local rightupperarmBone = finalRagdoll:LookupBone("ValveBiped.Bip01_R_UpperArm")
                                        if rightupperarmBone then
                                            finalRagdoll:ManipulateBoneScale(rightupperarmBone, Vector(0, 0, 0))
                                        end
                                        
                                        local leftupperarmBone = finalRagdoll:LookupBone("ValveBiped.Bip01_L_UpperArm")
                                        if leftupperarmBone then
                                            finalRagdoll:ManipulateBoneScale(leftupperarmBone, Vector(0, 0, 0))
                                        end

                                        local rightforearmBone = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Forearm")
                                        if rightforearmBone then
                                            finalRagdoll:ManipulateBoneScale(rightforearmBone, Vector(0, 0, 0))
                                        end
                                        
                                        local leftforearmBone = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Forearm")
                                        if leftforearmBone then
                                            finalRagdoll:ManipulateBoneScale(leftforearmBone, Vector(0, 0, 0))
                                        end

                                        local lefthandBone = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Hand")
                                        if lefthandBone then
                                            finalRagdoll:ManipulateBoneScale(lefthandBone, Vector(0, 0, 0))
                                        end

                                        local righthandBone = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Hand")
                                        if righthandBone then
                                            finalRagdoll:ManipulateBoneScale(righthandBone, Vector(0, 0, 0))
                                        end

                                        local LT = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger0")
                                        if LT then
                                            finalRagdoll:ManipulateBoneScale(LT, Vector(0, 0, 0))
                                        end

                                        local LT1 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger01")
                                        if LT1 then
                                            finalRagdoll:ManipulateBoneScale(LT1, Vector(0, 0, 0))
                                        end

                                        local LT2 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger02")
                                        if LT2 then
                                            finalRagdoll:ManipulateBoneScale(LT2, Vector(0, 0, 0))
                                        end

                                        local LF1 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger1")
                                        if LF1 then
                                            finalRagdoll:ManipulateBoneScale(LF1, Vector(0, 0, 0))
                                        end

                                        local LF11 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger11")
                                        if LF11 then
                                            finalRagdoll:ManipulateBoneScale(LF11, Vector(0, 0, 0))
                                        end

                                        local LF12 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger12")
                                        if LF12 then
                                            finalRagdoll:ManipulateBoneScale(LF12, Vector(0, 0, 0))
                                        end

                                        local LF2 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger2")
                                        if LF2 then
                                            finalRagdoll:ManipulateBoneScale(LF2, Vector(0, 0, 0))
                                        end

                                        local LF21 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger21")
                                        if LF21 then
                                            finalRagdoll:ManipulateBoneScale(LF21, Vector(0, 0, 0))
                                        end

                                        local LF22 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger22")
                                        if LF22 then
                                            finalRagdoll:ManipulateBoneScale(LF22, Vector(0, 0, 0))
                                        end

                                        local LF3 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger3")
                                        if LF3 then
                                            finalRagdoll:ManipulateBoneScale(LF3, Vector(0, 0, 0))
                                        end

                                        local LF31 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger31")
                                        if LF31 then
                                            finalRagdoll:ManipulateBoneScale(LF31, Vector(0, 0, 0))
                                        end

                                        local LF32 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger32")
                                        if LF32 then
                                            finalRagdoll:ManipulateBoneScale(LF32, Vector(0, 0, 0))
                                        end

                                        local LF4 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger4")
                                        if LF4 then
                                            finalRagdoll:ManipulateBoneScale(LF4, Vector(0, 0, 0))
                                        end

                                        local LF41 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger41")
                                        if LF41 then
                                            finalRagdoll:ManipulateBoneScale(LF41, Vector(0, 0, 0))
                                        end

                                        local LF42 = finalRagdoll:LookupBone("ValveBiped.Bip01_L_Finger42")
                                        if LF42 then
                                            finalRagdoll:ManipulateBoneScale(LF42, Vector(0, 0, 0))
                                        end

                                        local RT = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger0")
                                        if RT then
                                            finalRagdoll:ManipulateBoneScale(RT, Vector(0, 0, 0))
                                        end

                                        local RT1 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger01")
                                        if RT1 then
                                            finalRagdoll:ManipulateBoneScale(RT1, Vector(0, 0, 0))
                                        end

                                        local RT2 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger02")
                                        if RT2 then
                                            finalRagdoll:ManipulateBoneScale(RT2, Vector(0, 0, 0))
                                        end

                                        local RF1 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger1")
                                        if RF1 then
                                            finalRagdoll:ManipulateBoneScale(RF1, Vector(0, 0, 0))
                                        end

                                        local RF11 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger11")
                                        if RF11 then
                                            finalRagdoll:ManipulateBoneScale(RF11, Vector(0, 0, 0))
                                        end

                                        local RF12 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger12")
                                        if RF12 then
                                            finalRagdoll:ManipulateBoneScale(RF12, Vector(0, 0, 0))
                                        end


                                        local RF2 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger2")
                                        if RF2 then
                                            finalRagdoll:ManipulateBoneScale(RF2, Vector(0, 0, 0))
                                        end

                                        local RF21 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger21")
                                        if RF21 then
                                            finalRagdoll:ManipulateBoneScale(RF21, Vector(0, 0, 0))
                                        end

                                        local RF22 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger22")
                                        if RF22 then
                                            finalRagdoll:ManipulateBoneScale(RF22, Vector(0, 0, 0))
                                        end

                                        local RF3 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger3")
                                        if RF3 then
                                            finalRagdoll:ManipulateBoneScale(RF3, Vector(0, 0, 0))
                                        end

                                        local RF31 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger31")
                                        if RF31 then
                                            finalRagdoll:ManipulateBoneScale(RF31, Vector(0, 0, 0))
                                        end

                                        local RF32 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger32")
                                        if RF32 then
                                            finalRagdoll:ManipulateBoneScale(RF32, Vector(0, 0, 0))
                                        end

                                        local RF4 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger4")
                                        if RF4 then
                                            finalRagdoll:ManipulateBoneScale(RF4, Vector(0, 0, 0))
                                        end

                                        local RF41 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger41")
                                        if RF41 then
                                            finalRagdoll:ManipulateBoneScale(RF41, Vector(0, 0, 0))
                                        end

                                        local RF42 = finalRagdoll:LookupBone("ValveBiped.Bip01_R_Finger42")
                                        if RF42 then
                                            finalRagdoll:ManipulateBoneScale(RF42, Vector(0, 0, 0))
                                        end
    
                                        for i = 0, finalRagdoll:GetPhysicsObjectCount() - 1 do
                                            local phys = finalRagdoll:GetPhysicsObjectNum(i)
                                            if IsValid(phys) then
                                                phys:EnableMotion(true)
                                                phys:Wake()
                                            end
                                        end

                                        end
                                        ent:SetNWBool("posgrabcheck", false)
                                        ent.grab = false
                                        v.grab = false
                                    end
                                end
                            end)
    
                            ent:PillSound("melee")
                            timer.Simple(0.01, function() if not IsValid(ent) then return end ent:PillAnim("attack") end)
                        end
                    end
                end
            end
    
            if not ent.cloaked then return end
        end
    },
	
    --Right Click Attack Function
    attack2 = {
        mode = "trigger",
        func = function(ply, ent)
        local cooldownKey = ply:SteamID().."EXE_DASHCOOLDOWN"
        local cooldownTimerKey = ply:SteamID().."dashcooldown"
        
    
        if ply:GetNWBool("EXE_DASHCOOLDOWN2", false) then
            local timeLeft = timer.TimeLeft(cooldownTimerKey)
            if timeLeft and timeLeft > 0 then
                ply:custommessage(
                    Color(137, 222, 255), HS2_TR(ply, "Нужно подождать", "You must wait", "Você deve esperar", "Debes esperar"), 
                    Color(255, 34, 39), " " .. math.Round(timeLeft, 1) .. HS2_TR(ply, " сек. ", " seconds ", " segundos ", " segundos "), 
                    Color(137, 222, 255), HS2_TR(ply, "прежде чем снова использовать ", "before you can use ", "antes de poder usar ", "antes de poder usar "), 
                    Color(139, 0, 0), HS2_TR(ply, "Рывок ", "Rush ", "Impulso ", "Embestida "), 
                    Color(137, 222, 255), HS2_TR(ply, "снова.", "again.", "novamente.", "de nuevo.")
                )
            end
            return
        end
        ply:SetNWBool("EXE_DASHCOOLDOWN2", true)
            timer.Create(cooldownTimerKey, 15.0, 1, function()
                if IsValid(ply) then
                    ply:SetNWBool("EXE_DASHCOOLDOWN2", false)
                end
            end)

            ent:PillSound("charge")
            ply:SetRunSpeed(800)
            ply:SetWalkSpeed(100)
            ent.formTable.anims.default.run = "charge"
            timer.Simple(0.8, function()
                if not IsValid(ent) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ent.formTable.anims.default.run = "run"
            end)

            local damageDealt = false -- Flag to track if damage has been dealt
            local chargeDuration = 1.7 -- Duration of the charge
            local coneDistance = 90 -- Maximum range of the cone
            local coneAngleCos = math.cos(math.rad(50)) -- Cosine of the cone angle (30 degrees)
    
      
            -- Function to damage entities within a sphere
            local function damageEntities()
                if not IsValid(ply) or not IsValid(ent) or damageDealt then
                    return
                end
    
                ent.damaged = false -- Track if damage has been dealt
                local origin = ply:GetPos()
                local forward = ent:GetPuppet():GetForward()
                for _, v in pairs(ents.FindInCone(origin, forward, coneDistance, coneAngleCos)) do
    
                    if v ~= ply and v:Health() > 0 and (v:IsPlayer() or v:IsNPC()) then
                    if v:IsPlayer() and v:Team() == TEAM_SPECTATOR then return end
                    if v:IsPlayer() and v:Team() == 1002 then return end
                    if v:GetNWBool("InPill") == true then return end
                    if v:GetNWInt("badguy") == true then return end
                    if v:IsPlayer() then
                        ent.damaged = true
                        ply:Freeze(true)
                        timer.Simple(4.7, function()
                            if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                            ply:Freeze(false)
                        end)
    
                        v:Freeze(true)
    
                        timer.Simple(0.7, function()
                            if IsValid(v) then
                                v:TakeDamage(10, ply)
                            end
                        end)
    
                        timer.Simple(1.6, function()
                            if IsValid(v) then
                                v:TakeDamage(40, ply)
                            end
                        end)
    
                        -- Unfreeze the player after 2 seconds
                        timer.Simple(2.4, function()
                            if IsValid(v) then
                                v:Freeze(false)
                            end
                        end)
                    end
                    end
                end
    
                -- If damage has been dealt, play animation
                if ent.damaged then
                    damageDealt = true -- Set the flag to prevent further damage
                    ent:PillAnim("chargehit")
                    ent:PillSound("chargehit")
                end
            end
    
     
            -- Create a timer to call damageEntities every 0.1 seconds
            timer.Create("damage_heartbeat_" .. ply:EntIndex(), 0.1, chargeDuration / 0.1, function()
                damageEntities()
            end)
    
            -- Reset speed and stop charge after 2 seconds
            timer.Simple(chargeDuration, function()
                if IsValid(ply) then
                    ply:SetRunSpeed(540)
                    ply:SetWalkSpeed(50)
                    ent.formTable.anims.default.run = "run"
                end
    
                timer.Remove("damage_heartbeat_" .. ply:EntIndex())
            end)
        end
    },
    
	

    noragdoll=true,
	
reload = function(ply, ent)
    -- Ensure variables for the trap entity and its active state
    if not ent.trap then ent.trap = nil end
    if not ent.trapPoint then ent.trapPoint = nil end
    if not ent.isTrapActive then
        ent.isTrapActive = false
        ent.trappedPlayer = nil
    end

    if not ent.trapPoint then
        -- Set the teleport point at the player's position
        ent.trapPoint = ply:GetPos()

        ent:PillAnim("placetrap")
        ent:PillSound("placetrap")
        ply:Freeze(true)

        timer.Simple(1, function()
            ply:Freeze(false)

            -- Create the trap entity
            local trap = ents.Create("prop_dynamic")
            if not IsValid(trap) then return end
            
            trap:SetModel("models/pep/peppino/trap.mdl") -- Use your trap model
            trap:SetPos(ent.trapPoint)
            trap:Spawn()
            trap:SetCollisionGroup(COLLISION_GROUP_WORLD)

            -- Rotate the trap to match player's view direction
            local angle = ply:GetAimVector():Angle()
            angle.p = 0
            trap:SetAngles(angle)

            -- Play the trap's idle animation
            trap:ResetSequence(trap:LookupSequence("idle"))
            trap:SetCycle(0)
            trap:SetPlaybackRate(1)

            ent.trap = trap
			timer.Simple(60, function()
			    if IsValid(trap) then
				
				    trap:Remove()
                                ent.trap = nil
                                ent.trapPoint = nil
				end

			
			
			end )

            -- Start the trap detection timer
            timer.Create("TrapCheck_" .. trap:EntIndex(), 0.2, 0, function()
                if not IsValid(trap) then
                    timer.Remove("TrapCheck_" .. trap:EntIndex())
                    return
                end

                for _, v in ipairs(ents.FindInSphere(trap:GetPos(), 64)) do -- 20m detection range
                    if v ~= ply and v:IsPlayer() and not ent.isTrapActive then
                        if not IsValid(v) then return end
                        if v:GetNWBool("InPill") == true then return end
                        if v:GetNWInt("badguy") == true then return end
						if !v:Alive() then return end
                        ply:SetRunSpeed(700)
						ply:SetWalkSpeed(500)
						timer.Simple(2, function()
						    if IsValid(ent) then
							    ply:SetRunSpeed(540)
					    	    ply:SetWalkSpeed(140)
							
							end
						
						
						end )
                        -- Trap activation
                        ent.isTrapActive = true
                        ent.trappedPlayer = v

                        -- Teleport player to trap
                        -- Apply effects
                        if v:IsPlayer() and v:Team() == TEAM_SPECTATOR then return end
                        v:TakeDamage(15, ply) -- Initial damage
                        v:Freeze(true) -- Freeze the player
                        v:EmitSound("player/pl_pain5.wav", 100, 100) -- Agony scream
                        ent:PillSound("detect")
                        -- Damage over time for pain effect
                        timer.Create("TrapDamage_" .. v:EntIndex(), 0.5, 3, function()
                            if IsValid(v) then
                                v:TakeDamage(7, ply)
                                v:EmitSound("dark/exe/trapgrabbing.wav", 110, 100)
                            end
                        end)

                        -- Unfreeze after 2 seconds
                        timer.Simple(2, function()
                            if IsValid(v) then
                                v:Freeze(false)
                                ent.isTrapActive = false
                                ent.trappedPlayer = nil

                                -- Remove the trap model
                                if IsValid(trap) then
                                    trap:Remove()
                                end
                                ent.trap = nil
                                ent.trapPoint = nil
                                timer.Remove("TrapDamage_" .. v:EntIndex())
                                timer.Remove("TrapCheck_" .. trap:EntIndex())
                            end
                        end)
		                ply:custommessage(Color(179, 216, 230), "Trap has been activated!")
                    end
                end
            end)
        end)
    end
end,

    
    -- F Click function
    flashlight=function(ply,ent)
      
    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)

    end
})


pk_pills.register("pill_EYXtoybox",{

    printName="EYX",
	
    model="models/pheonix/pheonixfinch/eyxnew.mdl",
	
	modelScale="3.5",

    muteSteps = true,
	
    anims={
        default={
            idle="idle",
			run="run",
            walk="walk",
			attack="kill",
			jumpscare="kill",
			leap="leap",
            startleap="startleap",
            land="land",
            phase="phase",
        },
    },
	
    moveSpeed={
        walk=32,
        run=540,
        ducked=32,
    },
	
    sounds={
		melee="dark/eyxnew/kill.mp3",
		jumpscare="dark/eyxnew/kill.mp3",
		loop_stare="dark/EYXnew/idle.mp3",
		leap="dark/eyxnew/leap.mp3",
		appear2="dark/eyxnew/appear2.mp3",
		phase="dark/eyxnew/phase.mp3",
		missattack="dark/EYXnew/missattack.mp3",
        land="dark/eyxnew/land.mp3",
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
                if ply.isInvisible == true then return end
                if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or (v:IsNPC() or v:IsNextBot()) and (v:Health() > 0) then
                    if v:Alive() == true then
                        entity = v
                    end
                    break
                end
            end
        end

        if IsValid(entity) then
            if HS2_PillFinisherGate and not HS2_PillFinisherGate(ply, ent, entity, nil) then return end
            local pill = ent:GetPuppet()

            -- Handling players
            if entity:IsPlayer() then
                entity:AddFlags(FL_NOTARGET)
                entity:DrawViewModel(false)
                entity:SetActiveWeapon(nil)
                entity:Freeze(true)

                -- Start the jump scare camera effect
                HS2_PillJumpCam(entity, pill, true, "toybox")
            else
                -- Disable NPC's future thinking to simulate freezing them
                entity:NextThink(CurTime() + 1e9) 
            end

            -- Move the entity into position relative to the pill
            entity:SetPos(pill:GetPos() + pill:GetForward() * 50)

            ply:Freeze(true)

            -- Play the animation and sound for the entity performing the attack
            ent:PillAnim('jumpscare')
            ent:PillSound('jumpscare')


            timer.Simple(2.9, function()
                if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                local effectdata = EffectData()
                effectdata:SetOrigin(ply:LocalToWorld(Vector(90, 0, 40)))
                effectdata:SetNormal(ent:GetAngles():Forward())
                effectdata:SetMagnitude(3)
                effectdata:SetScale(15)
                effectdata:SetColor(0)
                effectdata:SetFlags(3)
                util.Effect("bloodspray", effectdata)
            end)

            -- Timer to handle the next steps after the animation
            timer.Simple(2.9, function()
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
                    local dmg = DamageInfo()
                    dmg:SetDamage(1e9)
                    dmg:SetAttacker(ply)
                    dmg:SetDamageType(DMG_GENERIC)
                    entity:TakeDamageInfo(dmg)
                    if IsValid(entity:GetRagdollEntity()) then
                        entity:GetRagdollEntity():Remove()
                    end
                    HS2_PillJumpCam(entity, pill, false, "toybox")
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

        -- Timer to reset hold state
        timer.Simple(3, function()
            if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
            ply.OnHold = false
        end)
    end,
},

attack2 = {
    mode = "trigger",
    func = function(ply, ent)
        if ply.isOnCooldown == true then
            if timer.TimeLeft(ply:SteamID().."invicooldown") <= 1.9 then
                ply:custommessage(
                    Color(137, 222, 255),
                    HS2_TR(ply, "Нужно подождать", "You must wait", "Você deve esperar", "Debes esperar"),
                    Color(255, 34, 39),
                    " " .. math.Round(timer.TimeLeft(ply:SteamID().."invicooldown"), 1) .. HS2_TR(ply, " сек. ", " second ", " segundo ", " segundo "),
                    Color(137, 222, 255),
                    HS2_TR(ply, "прежде чем снова использовать ", "before you can use ", "antes de poder usar ", "antes de poder usar "),
                    Color(139, 0, 0),
                    HS2_TR(ply, "Способность «Фаза» ", "Phase Ability ", "Habilidade Fase ", "Habilidad Fase "),
                    Color(137, 222, 255),
                    HS2_TR(ply, "снова.", "again.", "novamente.", "de nuevo.")
                )
            else
                ply:custommessage(
                    Color(137, 222, 255),
                    HS2_TR(ply, "Нужно подождать", "You must wait", "Você deve esperar", "Debes esperar"),
                    Color(255, 34, 39),
                    " " .. math.Round(timer.TimeLeft(ply:SteamID().."invicooldown"), 1) .. HS2_TR(ply, " сек. ", " seconds ", " segundos ", " segundos "),
                    Color(137, 222, 255),
                    HS2_TR(ply, "прежде чем снова использовать ", "before you can use ", "antes de poder usar ", "antes de poder usar "),
                    Color(139, 0, 0),
                    HS2_TR(ply, "Способность «Фаза» ", "Phase Ability ", "Habilidade Fase ", "Habilidad Fase "),
                    Color(137, 222, 255),
                    HS2_TR(ply, "снова.", "again.", "novamente.", "de nuevo.")
                )
            end
            return
        end

        if not ply.isInvisible and not ply.isOnCooldown then
            -- Make the player invisible by setting a fully transparent material and color
            ent:GetPuppet():SetColor(Color(0, 0, 0, 0))
			ply:SetNWBool("EYXjumpscare2", true)
            ent:PillSound("phase")
            ply.InvisEYX = false
            ply:SetRunSpeed(800)
            ply:SetWalkSpeed(800)
            ply.isInvisible = true
            net.Start("EYXTPEFFECT")
            net.WriteEntity(ply)
            net.Broadcast()
            timer.Simple(1, function() if IsValid(ply) then ply.InvisEYX = true end end)
        elseif ply.isInvisible and not ply.isOnCooldown and ply.InvisEYX == true then
		    ply:SetNWBool("EYXjumpscare2", false)
            -- Affect all entities in front of the player within a cone radius
            local startPos = ply:GetPos() + ply:OBBCenter() -- Get the position of the entity
            local forwardDir = ply:GetForward() -- The forward direction
            local coneAngle = math.cos(math.rad(100)) -- Define the cone angle (45 degrees)
            local entitiesInCone = ents.FindInCone(startPos, forwardDir, 100, coneAngle) -- Find entities in the cone with 50 units radius

            -- Loop through each entity found in the cone and apply the effect
            for _, affectedEnt in ipairs(entitiesInCone) do
                if affectedEnt ~= ply and IsValid(affectedEnt) and affectedEnt:IsPlayer() or affectedEnt:IsNPC() then
                    affectedEnt:SetNWBool("EYXjumpscare", true)
                    timer.Simple(3.3, function() if IsValid(affectedEnt) then affectedEnt:SetNWBool("EYXjumpscare", false) end end)
					timer.Simple(3, function() if IsValid(affectedEnt) then if affectedEnt:IsPlayer() then affectedEnt:Freeze(false) end end end)
					affectedEnt:EmitSound("dark/EYX/eyx_stun.mp3", 110)
					if affectedEnt:IsPlayer() then affectedEnt:Freeze(true) end
					print("DIDJUMPSCARESTATIC")
					net.Start("EYXTPEFFECT")
                    net.WriteEntity(affectedEnt)
					net.WriteFloat(2)
                    net.Broadcast()
                end
            end

            -- Reset the player to be visible and normal speed
            ent:GetPuppet():SetNoDraw(false)
            timer.Simple(0.1, function()
                if IsValid(ply) and ply.isInvisible then
                    ent:GetPuppet():SetColor(Color(255, 255, 255, 255))
                    ent:PillSound("appear2")
                    ent:PillAnim("phase")
                    ply:SetRunSpeed(560) -- Reset to default run speed
                    ply:SetWalkSpeed(200) -- Reset to default walk speed
                    ply.isInvisible = false
                    ply:Freeze(true)
                    net.Start("EYXTPEFFECT")
                    net.WriteEntity(ply)
                    net.Broadcast()

                    -- Apply cinematic camera angle
                    ply:SetNWBool("CinematicCamera", true) -- Enable cinematic camera
                    timer.Simple(2, function()
                        if IsValid(ply) then
                            ply:SetNWBool("CinematicCamera", false) -- Disable cinematic camera
                        end
                    end)

                    -- Unfreeze the player after 3 seconds
                    timer.Simple(3, function()
                        if IsValid(ply) then
                            ply:Freeze(false)
                        end
                    end)

                    -- Add cooldown after leaving invisibility (adjust time as needed)
                    ply.isOnCooldown = true
                    timer.Create(ply:SteamID().."invicooldown", 20, 1, function()
                        ply.isOnCooldown = false
                    end)
                end
            end)
        end
    end
},



    noragdoll=true,
	
	-- R click function
   	reload=function(ply,ent)
        print(ent:GetPuppet():GetAngles())
	end,
	
    -- F Click function
    flashlight=function(ply,ent)
        ent:PillSound("sound2")
    end,
	
	-- Jump Attack Spacebar Function 
    jump = function(ply, ent)
	    if ply.isInvisible == true then return end
        if ply:GetNWInt(ply:SteamID().."EYX_LEAPCOOLDOWN") == 1 then
            if timer.TimeLeft(ply:SteamID().."leapcooldown") <= 1.9 then
                ply:custommessage(
                    Color(137, 222, 255),
                    HS2_TR(ply, "Нужно подождать", "You must wait", "Você deve esperar", "Debes esperar"),
                    Color(255, 34, 39),
                    " " .. math.Round(timer.TimeLeft(ply:SteamID().."leapcooldown"), 1) .. HS2_TR(ply, " сек. ", " second ", " segundo ", " segundo "),
                    Color(137, 222, 255),
                    HS2_TR(ply, "прежде чем снова использовать ", "before you can use ", "antes de poder usar ", "antes de poder usar "),
                    Color(139, 0, 0),
                    HS2_TR(ply, "Нелегальная инструкция ", "Illegal Instruction ", "Instrução Ilegal ", "Instrucción Ilegal "),
                    Color(137, 222, 255),
                    HS2_TR(ply, "снова.", "again.", "novamente.", "de nuevo.")
                )
            else
                ply:custommessage(
                    Color(137, 222, 255),
                    HS2_TR(ply, "Нужно подождать", "You must wait", "Você deve esperar", "Debes esperar"),
                    Color(255, 34, 39),
                    " " .. math.Round(timer.TimeLeft(ply:SteamID().."leapcooldown"), 1) .. HS2_TR(ply, " сек. ", " seconds ", " segundos ", " segundos "),
                    Color(137, 222, 255),
                    HS2_TR(ply, "прежде чем снова использовать ", "before you can use ", "antes de poder usar ", "antes de poder usar "),
                    Color(139, 0, 0),
                    HS2_TR(ply, "Нелегальная инструкция ", "Illegal Instruction ", "Instrução Ilegal ", "Instrucción Ilegal "),
                    Color(137, 222, 255),
                    HS2_TR(ply, "снова.", "again.", "novamente.", "de nuevo.")
                )
            end
        else
            ent:PillAnim("startleap")
            ent:PillSound("leap")
    
            
                ply:Freeze(true)



    
            local damageActive = true
    
            timer.Simple(0.7, function()
                if not IsValid(ply) or not IsValid(ent) then return end
                ent:PillAnim("leap")

                local forwardVelocity = ply:GetForward() * 1500 -- Adjust the forward velocity as needed
                local upwardVelocity = Vector(0, 0, 350) -- Adjust the upward velocity as needed
                local leapVelocity = forwardVelocity + upwardVelocity
                ply:SetVelocity(leapVelocity)
    
                -- Continuously damage entities around the player while in leap animation
                local function damageEntities()
                    if not IsValid(ply) or not IsValid(ent) or not damageActive then
                        return
                    end
    
                    for _, v in pairs(ents.FindInSphere(ent:GetPos(), HS2_CVN("hs2_eyx_leap_radius", 80))) do
                        if v ~= ply and v:Health() > 0 and (v:IsPlayer() or v:IsNPC())
                            and not (v:IsPlayer() and math.max(v.HS2_KitGodUntil or 0, v.HS2_RunnerShoveProtectUntil or 0, v:GetNWFloat("HS2_RunnerShoveProtectUntil",0))>CurTime()) then
                            v:TakeDamage(999999, ply)
                        end
                    end
                end
    
                -- Stop even if a costume disappears before the normal landing callback.
                local heartbeat = "HS2_EYX_" .. ent:GetCreationID()
                timer.Create(heartbeat, 0.1, 0, function()
                    if not damageActive or not IsValid(ply) or not IsValid(ent) then
                        timer.Remove(heartbeat)
                        return
                    end
                    damageEntities()
                end)

                timer.Simple(1.05, function()
                    timer.Remove(heartbeat)
                    if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    local forwardVelocity = ply:GetForward() * -1000 -- Adjust the forward velocity as needed
                    local upwardVelocity = Vector(0, 0, -1000) -- Adjust the upward velocity as needed
                    local leapVelocity = forwardVelocity + upwardVelocity
                    ply:SetVelocity(leapVelocity)
    
                    ent:PillAnim("land")
                    ent:PillSound("land")
    
                    -- Stop the damage logic
                    damageActive = false
    
                    timer.Simple(1.6, function()
     if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
     
                            ply:Freeze(false)

                    end)
                end)
    
                ply:SetNWInt(ply:SteamID().."EYX_LEAPCOOLDOWN", 1)
                timer.Create(ply:SteamID().."leapcooldown", 20.0, 1, function()
                    if not IsValid(ply) then return end
                    ply:SetNWInt(ply:SteamID().."EYX_LEAPCOOLDOWN", 0)
                end)
            end)
        end
    end
})



-- VITA CARNIS

pk_pills.register('pill_vitamimictoybox',{

    printName='Vita Mimic',
	
    model='models/pheonix/pheonixfinch/vitamimic.mdl',
	
	modelScale='4.5',
	
    muteSteps = true,

    anims={
        default={
            idle='idle',
			run='run',
            walk='walk',
            crouch = 'hide',
			jumpscare='jumpscare',
        },
    },

	
    moveSpeed={
        walk=80,
        run=450,
        ducked=0,
    },
	
    sounds={
        jumpscare='vita/jumpscares/mimic_kill.wav',
    },
	

    type='ply',

    camera={
        dist=90
    },
	
    jumpPower=0,
	
    health=250000,
	
	movePoseMode='xy',
		aim={
		xPose='aim_yaw',
		yPose='aim_pitch',
		nocrosshair = true
	},
	
	canAim=function(ply,ent)
		return ent.active
	end,

    --Left Click Attack Function
    
    attack = {
        mode = 'trigger',
        func = function(ply, ent)
            if not ply.killstoelder then ply.killstoelder = 0 end

            local pill = ent:GetPuppet()

            if ply.OnHold or pill.Cloaked then return end

            local entity = nil
    
            -- Find the nearest player or NPC to the trigger entity
            for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 100)) do
                if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
                if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                    if v == ent or v == ply then continue end
                    if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                        if v:Alive() == true then
                            entity = v
                        end
                        break
                    end
                end
            end
    
            if IsValid(entity) then
                local pill = ent:GetPuppet()
    
                -- Handling players
                if entity:IsPlayer() then
                    entity:Freeze(true)
                    entity:AddFlags(FL_NOTARGET)
                    entity:DrawViewModel(false)
                    entity:SetActiveWeapon(nil)
    
                    -- Start the jump scare camera effect
                    HS2_PillJumpCam(entity, pill, true, "toybox")
                else
                    -- Disable NPC's future thinking to simulate freezing them
                    entity:NextThink(CurTime() + 1e9) 
                end
    
                -- Move the entity into position relative to the pill
                entity:SetPos(pill:GetPos() + pill:GetForward() * 50)
    
                ply:Freeze(true)
    
                -- Play the animation and sound for the entity performing the attack
                ent:PillAnim('jumpscare')
                ent:PillSound('jumpscare')
    
                timer.Simple(3.2, function()
                    if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    local effectdata = EffectData()
                    effectdata:SetOrigin(ply:LocalToWorld(Vector(90, 0, 40)))
                    effectdata:SetNormal(ent:GetAngles():Forward())
                    effectdata:SetMagnitude(3)
                    effectdata:SetScale(15)
                    effectdata:SetColor(0)
                    effectdata:SetFlags(3)
                    util.Effect('bloodspray', effectdata)
                end)

                -- Timer to handle the next steps after the animation
                timer.Simple(3.2, function()
                    if not IsValid(entity) or not IsValid(ent) then return end

                    
    
                    -- Handling NPCs
                    if entity:IsNPC() or entity:IsNextBot() then
                        local headBone = entity:LookupBone('ValveBiped.Bip01_Head1')
                        if headBone then
                            entity:ManipulateBoneScale(headBone, Vector(0, 0, 0))
                        end
                    end
    
                    -- Handling Players
                    if entity:IsPlayer() then
                        local finalRagdoll = ents.Create('prop_ragdoll')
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
                        local headBone = finalRagdoll:LookupBone('ValveBiped.Bip01_Head1')
                        if headBone then
                            finalRagdoll:ManipulateBoneScale(headBone, Vector(0, 0, 0))
                        end
                    end

                    ply.killstoelder = ply.killstoelder + 1
                    ply:ChatPrint('Kills to elder: ' .. ply.killstoelder)
    
                    -- Freeze and reset player settings
                    ply:Freeze(false)
    
                    -- Kill the player or damage the NPC
                    if entity:IsPlayer() then
                        local dmg = DamageInfo()
                        dmg:SetDamage(1e9)
                        dmg:SetAttacker(ply)
                        dmg:SetDamageType(DMG_GENERIC)
                        entity:TakeDamageInfo(dmg)
                        if IsValid(entity:GetRagdollEntity()) then
                            entity:GetRagdollEntity():Remove()
                        end
                        HS2_PillJumpCam(entity, pill, false, "toybox")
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
                --ent:PillAnim('attack')
            end
    
            -- Timer to reset hold state
            timer.Simple(3, function()
                if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ply.OnHold = false
            end)
        end,
    },
    
    
    
    
	
    --Right Click Attack Function
	attack2={
        mode = 'trigger',
        func = function(ply, ent)
            if ply.OnHold then return end

            ply.OnHold = true

            local pill = ent:GetPuppet()
            
            if not pill.Cloaked then
                -- Sets RenderMode to RENDERMODE_TRANSCOLOR so the pill can support transparency 
                pill:SetRenderMode(1)

                -- Sets Color
                pill:SetColor(Color(255, 255, 255, 255))

                -- Create unique timername to avoid multiplay bugs
                local timname = 'vitaCloak'
    
                while timer.Exists(timname) do
                    timname = timname .. '1'
                end

                -- Gradually decrease alpha
                timer.Create( timname, 0, 45, function()  
                    if not IsValid(pill) then return end
                    
                    local color = pill:GetColor()

                    local alpha = color.a - 5

                    color.a = alpha

                    pill:SetColor(color)
                end)
                
                -- Variable determined
                pill.Cloaked = true

            else

                -- Sets Color
                pill:SetColor(Color(255, 255, 255, 30))

                -- Create unique timername to avoid multiplay bugs
                local timname = 'vitaUncloak'
    
                while timer.Exists(timname) do
                    timname = timname .. '1'
                end

                -- Gradually increase alpha
                timer.Create( timname, 0, 45, function()  
                    if not IsValid(pill) then return end
                    
                    local color = pill:GetColor()

                    local alpha = color.a + 5

                    color.a = alpha

                    pill:SetColor(color)
                end)
                
                -- Variable determined
                pill.Cloaked = false
            end

            -- Timer to reset hold state

            timer.Simple(1.3, function()
                if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ply.OnHold = false
            end)
    end,
},
    

noragdoll=true,
	
	-- R click function
   	reload=function(ply,ent)
        if ply.killstoelder and ply.killstoelder >= 3 then
            ply:Freeze(true)
            ply:ChatPrint('Transforming')
            timer.Simple(0.2, function()
                net.Start('Transformstart')
                net.Send(ply)
            end)
            timer.Simple(2.5, function() if not (IsValid(ply) and IsValid(ent)) then return end -- animation length
                ply:Freeze(false)
                pk_pills.apply(ply, ent.formTable.printName == 'Vita Mimic' and 'pill_eldermimictoybox')
                net.Start('Transformend')
                net.Send(ply)
                ply.killstoelder = 0
            end)
        else
            ply:Freeze(true)
            ply:ChatPrint('Transformation is not ready')
            timer.Simple(1, function() if not IsValid(ply) then return end -- animation length
                ply:Freeze(false)
            end)
        end
    end,
	
    -- F Click function
    flashlight=function(ply,ent)

    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)

    end
})


pk_pills.register('pill_eldermimictoybox',{

    printName='Elder Mimic',
	
    model='models/pheonix/pheonixfinch/eldermimic.mdl',
	
	modelScale='6',
	
    muteSteps = true,

    anims={
        default={
            idle='idle',
			run='run',
            walk='walk',
			jumpscare='jumpscare',
            crouch ='cidle',
            crouch_walk ='cwalk'
        },
    },
	
    moveSpeed={
        walk=85,
        run=650,
        ducked=100,
    },
	
    sounds={
        jumpscare='vita/jumpscares/eldermimic-kill.wav',
    },
	

    type='ply',

    camera={
        dist=90,
    },
	
    jumpPower=0,
	
    health=250000,
	
	movePoseMode='xy',
		aim={
		xPose='aim_yaw',
		yPose='aim_pitch',
		nocrosshair = true
	},
	
	canAim=function(ply,ent)
		return ent.active
	end,

    --Left Click Attack Function
	attack={
        mode='trigger',
        func=function(ply,ent)
            local pill = ent:GetPuppet()

            if ply.OnHold or pill.Cloaked then return end
            
            local entity = nil
    
            -- Find the nearest player or NPC to the trigger entity
            for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 100)) do
                if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
                if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                    if v == ent or v == ply then continue end
                    if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                        if v:Alive() == true then
                            entity = v
                        end
                        break
                    end
                end
            end
    
            if IsValid(entity) then
    
                -- Handling players
                if entity:IsPlayer() then
                    entity:Freeze(true)
                    entity:AddFlags(FL_NOTARGET)
                    entity:DrawViewModel(false)
                    entity:SetActiveWeapon(nil)
    
                    -- Start the jump scare camera effect
                    HS2_PillJumpCam(entity, pill, true, "toybox")
                else
                    -- Disable NPC's future thinking to simulate freezing them
                    entity:NextThink(CurTime() + 1e9) 
                end
    
                -- Move the entity into position relative to the pill
                entity:SetPos(pill:GetPos() + pill:GetForward() * 50)
    
                ply:Freeze(true)
    
                -- Play the animation and sound for the entity performing the attack
                ent:PillAnim('jumpscare')
                ent:PillSound('jumpscare')
    
                timer.Simple(2.5, function()
                    if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    local effectdata = EffectData()
                    effectdata:SetOrigin(ply:LocalToWorld(Vector(90, 0, 40)))
                    effectdata:SetNormal(ent:GetAngles():Forward())
                    effectdata:SetMagnitude(3)
                    effectdata:SetScale(15)
                    effectdata:SetColor(0)
                    effectdata:SetFlags(3)
                    util.Effect('bloodspray', effectdata)
                end)

                -- Timer to handle the next steps after the animation
                timer.Simple(2.5, function()
                    if not IsValid(entity) or not IsValid(ent) then return end

                    
    
                    -- Handling NPCs
                    if entity:IsNPC() or entity:IsNextBot() then
                        local headBone = entity:LookupBone('ValveBiped.Bip01_Head1')
                        if headBone then
                            entity:ManipulateBoneScale(headBone, Vector(0, 0, 0))
                        end
                    end
    
                    -- Handling Players
                    if entity:IsPlayer() then
                        local finalRagdoll = ents.Create('prop_ragdoll')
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
                        local headBone = finalRagdoll:LookupBone('ValveBiped.Bip01_Head1')
                        if headBone then
                            finalRagdoll:ManipulateBoneScale(headBone, Vector(0, 0, 0))
                        end
                    end

                    -- Freeze and reset player settings
                    ply:Freeze(false)
    
                    -- Kill the player or damage the NPC
                    if entity:IsPlayer() then
                        local dmg = DamageInfo()
                        dmg:SetDamage(1e9)
                        dmg:SetAttacker(ply)
                        dmg:SetDamageType(DMG_GENERIC)
                        entity:TakeDamageInfo(dmg)
                        if IsValid(entity:GetRagdollEntity()) then
                            entity:GetRagdollEntity():Remove()
                        end
                        HS2_PillJumpCam(entity, pill, false, "toybox")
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
                --ent:PillAnim('attack')
            end
    
            -- Timer to reset hold state
            timer.Simple(3, function()
                if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ply.OnHold = false
            end)
    end
    },
	
    --Right Click Attack Function
	attack2={
        mode = 'trigger',
        func = function(ply, ent)
            if ply.OnHold then return end

            ply.OnHold = true

            local pill = ent:GetPuppet()
            
            if not pill.Cloaked then
                -- Sets RenderMode to RENDERMODE_TRANSCOLOR so the pill can support transparency 
                pill:SetRenderMode(1)

                -- Sets Color
                pill:SetColor(Color(255, 255, 255, 255))

                -- Create unique timername to avoid multiplay bugs
                local timname = 'vitaCloak'
    
                while timer.Exists(timname) do
                    timname = timname .. '1'
                end

                -- Gradually decrease alpha
                timer.Create( timname, 0, 45, function()  
                    if not IsValid(pill) then return end
                    
                    local color = pill:GetColor()

                    local alpha = color.a - 5

                    color.a = alpha

                    pill:SetColor(color)
                end)

                -- Variable determined
                pill.Cloaked = true

            else

                -- Sets Color
                pill:SetColor(Color(255, 255, 255, 30))

                -- Create unique timername to avoid multiplay bugs
                local timname = 'vitaUncloak'
    
                while timer.Exists(timname) do
                    timname = timname .. '1'
                end

                -- Gradually increase alpha
                timer.Create( timname, 0, 45, function()  
                    if not IsValid(pill) then return end
                    
                    local color = pill:GetColor()

                    local alpha = color.a + 5

                    color.a = alpha

                    pill:SetColor(color)
                end)
                
                -- Variable determined
                pill.Cloaked = false
            end

            -- Timer to reset hold state

            timer.Simple(1.3, function()
                if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ply.OnHold = false
            end)
    end,
},
    

noragdoll=true,
	
	-- R click function
   	reload=function(ply,ent)

	end,
	
    -- F Click function
    flashlight=function(ply,ent)

    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)

    end
})


