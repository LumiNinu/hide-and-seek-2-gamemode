local function HS2_LocalOptimizedHalo(...)
    if HS2_OptimizedHalo then return HS2_OptimizedHalo(...) end
    return halo.Add(...)
end

local function GetPillEnt(ply)
    if not IsValid(ply) then return nil end
    if pk_pills and pk_pills.getMappedEnt then
        local e = pk_pills.getMappedEnt(ply)
        if IsValid(e) then return e end
    end
    if IsValid(ply.pk_pill_ent) then return ply.pk_pill_ent end
end

hook.Add("PlayerFootstep", "hybridsjw_MuteSteps_PlayerFootstep", function(ply)
    local ent = GetPillEnt(ply)
    if not IsValid(ent) or not ent.formTable then return end
    if ent.formTable.muteSteps == true then
        return true
    end
end)

hook.Add("EntityEmitSound", "hybridsjw_MuteSteps_EmitSound", function(t)
    local e = t.Entity
    if not IsValid(e) then return end

    local ply = nil
    if e:IsPlayer() then
        ply = e
    else
        local parent = e.GetParent and e:GetParent() or nil
        if IsValid(parent) and parent:IsPlayer() then
            ply = parent
        end
    end
    if not IsValid(ply) then return end

    local pillEnt = GetPillEnt(ply)
    if not IsValid(pillEnt) or not pillEnt.formTable or pillEnt.formTable.muteSteps ~= true then return end

    local s = t.SoundName or ""
    if s == "" then return end

    if string.find(s, "player/footsteps/", 1, true) then
        return false
    end
end)

hook.Add("OnEntityCreated", "hybridsjwt_initialize_gem_2", function(ent)
    timer.Simple(0.01, function()
        if !IsValid(ent) then return end
        if ent:GetClass() ~= "pill_ent_costume" then return end


        if ent.formTable then
            local PuppetEntity = ent:GetPuppet()
            local entityply = ent:GetPillUser()


            if ent.formTable.hybridsjw_initialize then
                ent.formTable:hybridsjw_initialize(entityply, ent, PuppetEntity)
                local hookID = "DisableFootstepID_OM:" .. ent:EntIndex()

                hook.Add("PlayerFootstep", hookID, function(ply, pos, foot, sound, volume, filter)
                    if not IsValid(ent) then
                        hook.Remove("PlayerFootstep", hookID)
                        return
                    end
                
                    local owner = ent:GetPillUser()
                    if IsValid(owner) and ply == owner then
                        return true
                    end
                end)
                
                if SERVER then
                    ent:CallOnRemove("RemoveHook_OM" .. ent:EntIndex(), function()
                        hook.Remove("PlayerFootstep", hookID)
                    end)
                end

                local self = ent
                ent.Think = function()
                    local ply = self:GetPillUser()
                    local puppet = self:GetPuppet()
                    if not IsValid(puppet) or not IsValid(ply) then return end
                    local vel = ply:GetVelocity():Length()

                    if SERVER then
                        --Anims
                        local anims = table.Copy(self.formTable.anims.default or {})
                        table.Merge(anims, (IsValid(ply:GetActiveWeapon()) and self.formTable.anims[ply:GetActiveWeapon():GetHoldType()]) or (self.forceAnimSet and self.formTable.anims[self.forceAnimSet]) or {})
                        local anim
                        --local useSeqVel=true
                        local overrideRate

                        if (not self.anim or not anims[self.anim]) then
                            self.animFreeze = nil
                            self.animStart = nil
                        end

                        if self.animFreeze and not self.plyFrozen then
                            ply:SetWalkSpeed(ply:GetWalkSpeed() / 2)
                            ply:SetRunSpeed(ply:GetWalkSpeed() / 2)
                            self.plyFrozen = true
                        elseif not self.animFreeze and self.plyFrozen then
                            local speed = self.formTable.moveSpeed or {}
                            ply:SetWalkSpeed(speed.walk or 200)
                            ply:SetRunSpeed(speed.run or speed.walk or 500)
                            self.plyFrozen = nil
                        end

                        if self.anim and anims[self.anim] then
                            anim = anims[self.anim]
                            overrideRate = anims[self.anim .. "_rate"] or 1
                            local cycle = puppet:GetCycle()

                            if not self.animStart then
                                if cycle == 1 or (self.animCycle and self.animCycle > cycle) or (string.lower(anim) ~= string.lower(puppet:GetSequenceName(puppet:GetSequence()))) then
                                    self.anim = nil
                                    self.animCycle = nil

                                    if self.animFreeze then
                                        self.animFreeze = nil
                                    end
                                elseif self.animCycle then
                                    self.animCycle = cycle
                                end
                            end
                        elseif self.tickAnim and anims[self.tickAnim] then
                            anim = anims[self.tickAnim]
                            overrideRate = anims[self.tickAnim .. "_rate"] or 1
                            self.tickAnim = nil
                        elseif self.burrowed then
                            anim = anims["burrow_loop"]
                        elseif ply:WaterLevel() > 2 then
                            anim = anims["swim"] or anims["glide"] or anims["idle"]
                        elseif ply:IsOnGround() then
                            if ply:Crouching() or ply:KeyDown(IN_DUCK) then
                                if vel > ply:GetCrouchedWalkSpeed() / 4 then
                                    anim = anims["crouch_walk"] or anims["crouch"] or anims["walk"] or anims["idle"]
                                else
                                    anim = anims["crouch"] or anims["idle"]
                                end
                            else
                                if vel > (ply:GetWalkSpeed() + ply:GetRunSpeed()) / 2 then
                                    anim = anims["run"] or anims["walk"] or anims["idle"]
                                elseif vel > ply:GetWalkSpeed() / 4 then
                                    anim = anims["walk"] or anims["idle"]
                                else
                                    anim = anims["idle"]
                                end
                            end
                        else
                            anim = anims["glide"] or anims["idle"]
                        end

                        if anim == anims["idle"] or anim == anims["crouch"] then
                            overrideRate = 1
                        end

                        if (anim and puppet:GetSequence() ~= puppet:LookupSequence(anim)) or self.animStart or (self.formTable.autoRestartAnims and puppet:GetCycle() == 1) then
                            puppet:ResetSequence(puppet:LookupSequence(anim))
                            puppet:SetCycle(0)
                            self.animCycle = 0
                        end

                        self.animStart = nil
                        local seq_vel = puppet:GetSequenceGroundSpeed(puppet:GetSequence())

                        --if true then
                        if self.formTable.movePoseMode ~= "xy" and self.formTable.movePoseMode ~= "xy-bot" and not overrideRate then
                            local rate = overrideRate or vel / seq_vel

                            --goofy limitation (floods console with errors if above 12!)
                            if rate > 12 then
                                rate = 12
                            end

                            puppet:SetPlaybackRate(rate)
                        else
                            --puppet:SetPlaybackRate(1)
                        end

                        --print(puppet:GetCycle())
                        if self.formTable.movePoseMode then
                            --
                            if self.formTable.movePoseMode == "yaw" then
                                local move_dir = puppet:WorldToLocalAngles(ply:GetVelocity():Angle())
                                puppet:SetPoseParameter("move_yaw", move_dir.y)
                            elseif self.formTable.movePoseMode == "xy" then
                                if not overrideRate then
                                    local localvel = ply:WorldToLocal(ply:GetPos() + ply:GetVelocity())
                                    local maxdim = math.Max(math.abs(localvel.x), math.abs(localvel.y))
                                    local clampedvel = maxdim == 0 and Vector(0, 0, 0) or localvel / maxdim
                                    puppet:SetPoseParameter("move_x", clampedvel.x)
                                    puppet:SetPoseParameter("move_y", -clampedvel.y)
                                    seq_vel = puppet:GetSequenceGroundSpeed(puppet:GetSequence())

                                    if seq_vel ~= 0 then
                                        puppet:SetPoseParameter("move_x", math.Clamp(localvel.x / seq_vel, -.99, .99))
                                        puppet:SetPoseParameter("move_y", math.Clamp(-localvel.y / seq_vel, -.99, .99))
                                    end
                                    --print(puppet:GetPlaybackRate())
                                else
                                    puppet:SetPoseParameter("move_x", 0)
                                    puppet:SetPoseParameter("move_y", 0)
                                end
                            elseif self.formTable.movePoseMode == "xy-bot" then
                                if not overrideRate then
                                    local localvel = ply:WorldToLocal(ply:GetPos() + ply:GetVelocity())
                                    local maxdim = math.Max(math.abs(localvel.x), math.abs(localvel.y))
                                    local clampedvel = maxdim == 0 and Vector(0, 0, 0) or localvel / maxdim
                                    local move_dir = puppet:WorldToLocalAngles(ply:GetVelocity():Angle())
                                    puppet:SetPoseParameter("move_x", clampedvel.x)
                                    puppet:SetPoseParameter("move_y", -clampedvel.y)
                                    puppet:SetPoseParameter("move_yaw", move_dir.y)
                                    puppet:SetPoseParameter("move_scale", 1)
                                    seq_vel = puppet:GetSequenceGroundSpeed(puppet:GetSequence())

                                    if seq_vel ~= 0 then
                                        puppet:SetPoseParameter("move_x", math.Clamp(localvel.x / seq_vel, -.99, .99))
                                        puppet:SetPoseParameter("move_y", math.Clamp(-localvel.y / seq_vel, -.99, .99))
                                        puppet:SetPoseParameter("move_scale", math.Clamp(localvel:Length() / seq_vel, -.99, .99))
                                    end
                                    --print(puppet:GetPlaybackRate())
                                else
                                    puppet:SetPoseParameter("move_x", 0)
                                    puppet:SetPoseParameter("move_y", 0)
                                    puppet:SetPoseParameter("move_yaw", 0)
                                    puppet:SetPoseParameter("move_scale", 0)
                                end
                            end
                        end

                        --Aimage
                        if self.formTable.aim then
                            if self.formTable.aim.xPose then
                                local yaw = math.AngleDifference(ply:EyeAngles().y, self:GetAngles().y)

                                if self.formTable.aim.xInvert then
                                    yaw = -yaw
                                end

                                puppet:SetPoseParameter(self.formTable.aim.xPose, yaw)
                            end

                            if self.formTable.aim.yPose then
                                local pitch = math.AngleDifference(ply:EyeAngles().p, self:GetAngles().p)

                                if self.formTable.aim.yInvert then
                                    pitch = -pitch
                                end

                                puppet:SetPoseParameter(self.formTable.aim.yPose, pitch)
                            end
                        end

                        --gliding and landing
                        if not ply:IsOnGround() and ply:WaterLevel() == 0 and self.formTable.glideThink then
                            self.formTable.glideThink(ply, self)
                        end

                        if not ply:IsOnGround() and not self.touchingWater and ply:WaterLevel() > 0 and self.formTable.land then
                            self.formTable.land(ply, self)
                        end

                        --water death
                        self.touchingWater = ply:WaterLevel() > 1

                        if (self.formTable.damageFromWater and self.touchingWater) then
                            if self.formTable.damageFromWater == -1 then
                                --self:PillDie()
                                ply:Kill()
                            else
                                ply:TakeDamage(self.formTable.damageFromWater)
                                --TODO APPLY DAMAGE
                            end
                        end

                        --tick attack
                        if ply:KeyDown(IN_ATTACK) and self.formTable.attack and self.formTable.attack.mode == "tick" then
                            self.formTable.attack.func(ply, self, self.formTable.attack)
                        end

                        if ply:KeyDown(IN_ATTACK2) and self.formTable.attack2 and self.formTable.attack2.mode == "tick" then
                            self.formTable.attack2.func(ply, self, self.formTable.attack2)
                        end

                        --auto attack
                        if ply:KeyDown(IN_ATTACK) and self.formTable.attack and self.formTable.attack.mode == "auto" then
                            if not self.formTable.aim then
                                self:PillLoopSound("attack")
                            else
                                self:PillLoopStop("attack")
                            end

                            if (not self.lastAttack or (self.formTable.attack.interval or self.formTable.attack.delay) < CurTime() - self.lastAttack) then
                                self.formTable.attack.func(ply, self, self.formTable.attack)
                                self.lastAttack = CurTime()
                            end
                        else
                            self:PillLoopStop("attack")
                        end

                        if ply:KeyDown(IN_ATTACK2) and self.formTable.attack2 and self.formTable.attack2.mode == "auto" then
                            if not self.formTable.aim then
                                self:PillLoopSound("attack2")
                            else
                                self:PillLoopStop("attack2")
                            end

                            if not self.lastAttack2 or (self.formTable.attack2.interval or self.formTable.attack2.delay) < CurTime() - self.lastAttack2 then
                                self.formTable.attack2.func(ply, self, self.formTable.attack2)
                                self.lastAttack2 = CurTime()
                            end
                        else
                            self:PillLoopStop("attack2")
                        end

                        --charge
                        if self:GetChargeTime() ~= 0 then
                            if ply:OnGround() then
                                local charge = self.formTable.charge
                                local angs = ply:EyeAngles()
                                self:PillAnimTick("charge_loop")
                                local hit_ent = ply:TraceHullAttack(ply:EyePos(), ply:EyePos() + angs:Forward() * 100, Vector(-20, -20, -20), Vector(20, 20, 20), charge.dmg, DMG_CRUSH, 1, true)

                                if IsValid(hit_ent) then
                                    self:PillAnim("charge_hit", true)
                                    --self:PillGesture("charge_hit")
                                    self:PillSound("charge_hit")
                                    self:SetChargeTime(0)
                                    self:PillLoopStop("charge")
                                end
                            else
                                self:SetChargeTime(0)
                                self:PillLoopStop("charge")
                            end
                        end

                        --Cloak
                        if self.formTable.cloak then
                            local cloak = self.formTable.cloak

                            if self.iscloaked then
                                local cloakamt = self:GetCloakLeft()

                                if cloakamt ~= -1 then
                                    cloakamt = cloakamt - FrameTime()

                                    if cloakamt < 0 then
                                        cloakamt = 0
                                        self:ToggleCloak()
                                    end

                                    self:SetCloakLeft(cloakamt)
                                end
                            else
                                local cloakamt = self:GetCloakLeft()

                                if cloakmt ~= -1 and cloakamt < cloak.max then
                                    cloakamt = cloakamt + FrameTime() * cloak.rechargeRate

                                    if cloakamt > cloak.max then
                                        cloakamt = cloak.max
                                    end

                                    self:SetCloakLeft(cloakamt)
                                end
                            end

                            local color = self:GetPuppet():GetColor()

                            if self.iscloaked then
                                if color.a > 0 then
                                    color.a = color.a - 5
                                    self:GetPuppet():SetColor(color)
                                end
                            else
                                if color.a < 255 then
                                    color.a = color.a + 5
                                    self:GetPuppet():SetColor(color)
                                end
                            end

                            --PrintTable(color)
                            if IsValid(self.wepmdl) and self.wepmdl:GetColor().a ~= color.a then
                                self.wepmdl:SetColor(color)
                            end
                        end

                        --if !IsValid(ply) then self:NextThink(CurTime()) return true end
                        --wepon-no longer SO hackey
                        if not self.formTable.hideWeapons then
                            local realWep = self:GetPillUser():GetActiveWeapon()

                            --&&self:GetPillUser()!=ply or pk_pills.var_thirdperson:GetBool()) then
                            if IsValid(realWep) and realWep:GetModel() ~= "" then
                                --hiding the real thing [BROKEN]
                                --[[if realWep:GetRenderMode()!=RENDERMODE_NONE then
                                    realWep:SetRenderMode(RENDERMODE_NONE)
                                end]]
                                if realWep.pill_attachment then
                                    if IsValid(self.wepmdl) then
                                        self.wepmdl:Remove()
                                    end

                                    self.wepmdl = ents.Create("pill_attachment_wep")
                                    self.wepmdl:SetParent(self:GetPuppet())
                                    self.wepmdl:SetModel(realWep:GetModel())
                                    self.wepmdl.attachment = realWep.pill_attachment
                                    self.wepmdl:Spawn()

                                    if realWep.pill_offset then
                                        self.wepmdl:SetWepOffset(realWep.pill_offset)
                                    end

                                    if realWep.pill_angle then
                                        self.wepmdl:SetWepAng(realWep.pill_angle)
                                    end

                                    realWep.pill_proxy = self.wepmdl
                                elseif not IsValid(self.wepmdl) then
                                    self.wepmdl = ents.Create("pill_attachment_wep")
                                    self.wepmdl:SetParent(self:GetPuppet())
                                    self.wepmdl:SetModel(realWep:GetModel())
                                    self.wepmdl:Spawn()
                                    realWep.pill_proxy = self.wepmdl
                                elseif self.wepmdl:GetModel() ~= realWep:GetModel() then
                                    self.wepmdl:SetModel(realWep:GetModel())
                                end
                            elseif IsValid(self.wepmdl) then
                                self.wepmdl:Remove()
                            end
                        end
                    else
                        self:SetNWBool('clientsideshould', not pk_pills.convars.cl_thirdperson:GetBool())

                        if self:GetPillUser() == LocalPlayer() then
                            puppet:SetNoDraw(pk_pills.convars.cl_thirdperson:GetBool())
                        end

                        local realWep = self:GetPillUser():GetActiveWeapon()

                        if IsValid(realWep) and realWep:GetModel() ~= "" and not realWep:GetNoDraw() then
                            realWep:SetNoDraw(true)
                        end
                    end

                    --Align pos and angles with player
                    if SERVER then
                        puppet:SetPos(ply:GetPos())
                        self:SetAngles(ply:GetAngles())
                    else
                        puppet:SetRenderOrigin(ply:GetPos())
                    end

                    if vel > 0 or math.abs(math.AngleDifference(puppet:GetAngles().y, ply:EyeAngles().y)) > 350 or self:GetNWBool('clientsideshould') then
                        local angs = ply:EyeAngles()
                        angs.p = 0

                        if SERVER then
                            puppet:SetAngles(angs)
                        else
                            --puppet:SetAngles(angs)
                            puppet:SetRenderAngles(angs)
                        end
                    end

                    self:NextThink(CurTime())

                    return true
                end


            else
            end
        end

        if ent.formTable.HandleAnimEvent_g_rac then
            print(1)
            local PuppetEntity = ent:GetPuppet()
            local entityply = ent:GetPillUser()

            if IsValid(PuppetEntity) then
                print(2)
                function PuppetEntity:AcceptInput(inputName, activator, caller, data)
                    ent.formTable.HandleAnimEvent_g_rac(entityply, ent, inputName)
                    return true
                end
            end
        end
    end)
end)

hook.Add("PostDrawOpaqueRenderables", "FNAF4_DrawLocalPillPuppet_FirstPerson", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if ply.hybridsjw_InJumpscareCam then return end

    local ent = pk_pills.getMappedEnt(ply)
    if not IsValid(ent) then return end
    if pk_pills.convars.cl_thirdperson:GetBool() then return end

    local puppet = ent.GetPuppet and ent:GetPuppet() or nil
    if not IsValid(puppet) then return end

    puppet:SetNoDraw(true)

    local eyeAng = ply:EyeAngles()
    local yawAng = Angle(0, eyeAng.y, 0)


    puppet:SetRenderAngles(yawAng)

    puppet:SetupBones()
    puppet:DrawModel()
end)

hook.Add("Think", "TrackPillCostumes_hybridsjw", function()
    for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
        if !IsValid(ent) then continue end
        local ply = ent:GetPillUser()
        local puppet = ent:GetPuppet()

        if not IsValid(puppet) or not IsValid(ply) then continue end

        if ent.formTable.think_n_hybridsjw then
            ent.formTable.think_n_hybridsjw(ply, ent)
        end
    end
end)



if SERVER then
    AddCSLuaFile()
    util.AddNetworkString('hybridsjw_jumpscare_gen')
    util.AddNetworkString('hybridsjw_pilljumpscare_gen')
    util.AddNetworkString("INDOMINUS_StartCooldown")
else

    hook.Add("InitPostEntity", "hybridsjw_Init_CalcView", function()
        hook.Remove("CalcView", "hybridsjw_calcview")

        hook.Add("CalcView", "hybridsjw_calcview", function(ply, pos, ang, fov)
            local ent = pk_pills and pk_pills.getMappedEnt and pk_pills.getMappedEnt(ply)
            if not IsValid(ent) then return end
        
            local hud = ent.formTable and ent.formTable.hud_id
            if hud ~= "indominus_rex" and hud ~= "scorpios" and hud ~= "INDORAPTOR" then
                return
            end

        if IsValid(ent) and ply:GetViewEntity() == ply then
            local startpos

            if ent.formTable.type == "phys" then
                startpos = ent:LocalToWorld(ent.formTable.camera and ent.formTable.camera.offset or Vector(0, 0, 0))
            else
                startpos = pos
            end

            if pk_pills.convars.cl_thirdperson:GetBool() then

                if ent.formTable.ThirdPersonBone then

                    if IsValid(ent:GetPuppet()) then
                        local bonename = ent.formTable.ThirdPersonBone[1]
                        local boneID = ent:GetPuppet():LookupBone(bonename)
                        local bonePos, boneAng = ent:GetPuppet():GetBonePosition(boneID)
                        if not bonePos or bonePos == vector_origin or bonePos:DistToSqr(ply:GetPos()) > (2000 * 2000) then
                            return
                        end

                        local dist

                        if ent.formTable.type == "phys" and ent.formTable.camera and ent.formTable.camera.distFromSize then
                            dist = ent:BoundingRadius() * 5
                        else
                            dist = ent.formTable.camera and ent.formTable.camera.dist or 100
                        end
                        local startpos = bonePos + LocalPlayer():GetForward() * (ent.formTable.ThirdPersonBone[2]) + LocalPlayer():GetUp() * (ent.formTable.ThirdPersonBone[4])+ LocalPlayer():GetRight() * (ent.formTable.ThirdPersonBone[3])
                        local underslung = ent.formTable.camera and ent.formTable.camera.underslung
                        local offset = LocalToWorld(Vector(-dist, 0, underslung and -dist / 5 or dist / 5), Angle(0, 0, 0), Vector(0, 0, 0), ang)

                        local tr = util.TraceHull({
                            start = startpos,
                            endpos = startpos + offset,
                            filter = ent.camTraceFilter,
                            mins = Vector(-5, -5, -5),
                            maxs = Vector(5, 5, 5),
                            mask = MASK_VISIBLE
                        })

                        local view = {}
                        view.origin = tr.HitPos
                        view.angles = ang
                        local pillFOV =
                        ent.formTable.camera and ent.formTable.camera.fov
                        or ent.formTable.viewFOV
                        or fov
                    
                        local finalFOV = pillFOV
                        
                        view.fov = finalFOV
                        view.drawviewer = true

                        return view
                    end
                end

                local dist

                if ent.formTable.type == "phys" and ent.formTable.camera and ent.formTable.camera.distFromSize then
                    dist = ent:BoundingRadius() * 5
                else
                    dist = ent.formTable.camera and ent.formTable.camera.dist or 100
                end

                local underslung = ent.formTable.camera and ent.formTable.camera.underslung
                local offset = LocalToWorld(Vector(-dist, 0, underslung and -dist / 5 or dist / 5), Angle(0, 0, 0), Vector(0, 0, 0), ang)

                local tr = util.TraceHull({
                    start = startpos,
                    endpos = startpos + offset,
                    filter = ent.camTraceFilter,
                    mins = Vector(-5, -5, -5),
                    maxs = Vector(5, 5, 5),
                    mask = MASK_VISIBLE
                })

                local view = {}
                view.origin = tr.HitPos
                view.angles = ang
                local pillFOV =
                ent.formTable.camera and ent.formTable.camera.fov
                or ent.formTable.viewFOV
                or fov
            
                local finalFOV = pillFOV
                
                view.fov = finalFOV
                view.drawviewer = true

                return view
            else
                if ent.formTable.FirstPersonBone then
                    if IsValid(ent:GetPuppet()) then
                        local bonename = ent.formTable.FirstPersonBone[1]
                        local boneID = ent:GetPuppet():LookupBone(bonename)
                        local bonePos, boneAng = ent:GetPuppet():GetBonePosition(boneID)
                        if not bonePos or bonePos == vector_origin or bonePos:DistToSqr(ply:GetPos()) > (2000 * 2000) then
                            return
                        end
                        local view = {}
                        view.origin = bonePos + LocalPlayer():GetForward() * (ent.formTable.FirstPersonBone[2]) + LocalPlayer():GetUp() * (ent.formTable.FirstPersonBone[4])+ LocalPlayer():GetRight() * (ent.formTable.FirstPersonBone[3])
                        view.angles = ang
                        local pillFOV =
                        ent.formTable.camera and ent.formTable.camera.fov
                        or ent.formTable.viewFOV
                        or fov
                    
                        local finalFOV = pillFOV
                        
                        view.fov = finalFOV
                        view.drawviewer = true
                        return view
                    end
                end
            end
        end
    end)
end)

    hook.Add("SetupPlayerVisibility", "Indoraptor_VisibilityHandler", function()
        local ply = LocalPlayer()

        local pillentity = ply.pk_pill_ent
        if IsValid(pillentity) then
            if ( pillentity:GetNWInt('Swallhaks', 0) >= CurTime() ) then

                for _, ent in ipairs(ents.GetAll()) do
                    if IsValid(ent) then
                        if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
                            AddOriginToPVS(ent:GetPos())
                        end
                    end
                end
            end
        end
    end)


    hook.Add( "PreDrawHalos", "hybridsjwseason_v2", function()
        local ply = LocalPlayer()

        local pillentity = ply.pk_pill_ent
        if IsValid(pillentity) then
            if ( pillentity:GetNWInt('Swallhaks', 0) >= CurTime() ) then
                local entities = {}

                for _, ent in ipairs(ents.GetAll()) do
                    if IsValid(ent) then
                        if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
                            if ent == ply then continue end 
                            if ent == pillentity then continue end 
                            if ent:IsPlayer() and ent:Team() == TEAM_SPECTATOR then continue end

                            if ent:GetColor().a <= 30 then continue end
                            if ent:GetClass() == "pill_puppet" then continue end

                            table.insert(entities, ent)
                            
                        end
                    end
                end

                local alpha = 0
                local endTime = pillentity:GetNWInt('Swallhaks', 0) 

                if endTime > CurTime() then
                    local totalDuration = 10
                    local startTime = endTime - totalDuration
                    local fadeDuration = 1
                    if CurTime() < startTime + fadeDuration then
                        alpha = Lerp((CurTime() - startTime) / fadeDuration, 0, 155)
                    elseif CurTime() > endTime - fadeDuration then
                        alpha = Lerp((endTime - CurTime()) / fadeDuration, 0, 155)
                    else
                        alpha = 155
                    end
                end

                HS2_LocalOptimizedHalo(entities, Color(alpha,0,alpha), 5, 5, 50, true, true)
            end
        end
    end )


    net.Receive('hybridsjw_jumpscare_gen', function()
        local ent = net.ReadEntity()
        local state = net.ReadBool()
        local startTime = CurTime()

        local hookID = "hybridsjw_jumpscare_" .. LocalPlayer():SteamID()

        --print(state)

        if not state then
            hook.Remove('CalcView', hookID)
        else
            hook.Add('CalcView', hookID, function(ply, pos, angles, fov)
                if not IsValid(ply) or not ply:Alive() or !IsValid(ent) then
                    hook.Remove('CalcView', hookID)
                    if IsValid(ply) then
                        ply:RemoveFlags(FL_NOTARGET)
                        ply:Freeze(false)
                        ply:DrawViewModel(true)
                    end
                    return
                end

                local cam = ent:GetAttachment(ent:LookupAttachment('camera'))

                ply:AddFlags(FL_NOTARGET)
                ply:Freeze(true)
                ply:DrawViewModel(false)

                local lerpFactor = math.Clamp((CurTime() - startTime) / (0.7/3), 0, 1)
                
                local targetFOV = 75 

                local orgiginlerpto = LerpVector(lerpFactor, pos, cam.Pos)
                local angleslerpto = LerpAngle(lerpFactor, angles, cam.Ang)
                local interpolatedFOV = Lerp(lerpFactor, fov, targetFOV)

                local view = {
                    origin = orgiginlerpto,
                    angles = angleslerpto,
                    fov = interpolatedFOV,
                    drawviewer = false
                }
                return view
            end)
        end
    end)

    net.Receive('hybridsjw_pilljumpscare_gen', function()
        local ent = net.ReadEntity()
        local state = net.ReadBool()
        local startTime = CurTime()
        
    
        local hookID = "hybridsjw_pilljumpscare_" .. LocalPlayer():SteamID()
    
        --print(state)
    
        if not state then
            hook.Remove('CalcView', hookID)
        else
            hook.Add('CalcView', hookID, function(ply, pos, angles, fov)
                if not IsValid(ply) or not ply:Alive() or !IsValid(ent) then
                    hook.Remove('CalcView', hookID)
                    if IsValid(ply) then
                        ply:RemoveFlags(FL_NOTARGET)
                        ply:Freeze(false)
                        ply:DrawViewModel(true)
                    end
                    return
                end
    
                local cam = ent:GetAttachment(ent:LookupAttachment('pillcamera'))
    
                ply:AddFlags(FL_NOTARGET)
                ply:Freeze(true)
                ply:DrawViewModel(true)
    
                local lerpFactor = math.Clamp((CurTime() - startTime) / (0.7/3), 0, 1)
                
                local targetFOV = 75 
    
                local orgiginlerpto = LerpVector(lerpFactor, pos, cam.Pos)
                local angleslerpto = LerpAngle(lerpFactor, angles, cam.Ang)
                local interpolatedFOV = Lerp(lerpFactor, fov, targetFOV)
    
                local view = {
                    origin = orgiginlerpto,
                    angles = angleslerpto,
                    fov = interpolatedFOV,
                    drawviewer = false
                }
                return view
            end)
        end
    end)
end

local function AdvancedPillSound(SoundData, ent)
    if IsValid(ent) then
        SoundData = SoundData or {}
        SoundData.stringe = SoundData.stringe or {}
        SoundData.soundLevel = SoundData.soundLevel or 75
        SoundData.pitchPercent = SoundData.pitchPercent or 100
        SoundData.volume = SoundData.volume or 1
        SoundData.channel = SoundData.channel or CHAN_AUTO
        SoundData.soundFlags = SoundData.soundFlags or 0
        SoundData.dsp = SoundData.dsp or 0
        SoundData.filter = SoundData.filter or nil

        local chosenSound = SoundData.stringe

        if istable(SoundData.stringe) then
            local index = math.random(1, #SoundData.stringe)
            chosenSound = SoundData.stringe[index]
        end

        ent:EmitSound(
            chosenSound,
            SoundData.soundLevel,
            SoundData.pitchPercent,
            SoundData.volume,
            SoundData.channel,
            SoundData.soundFlags,
            SoundData.dsp,
            SoundData.filter
        )
    end
    return true
end


local function hybridsjwjackietien_jumpscare(ply, ent, duration, customanimstuff)
    if not ent.IsInJumpscare then ent.IsInJumpscare = 0 end
    if ent.IsInJumpscare >= CurTime() then return end
    if not ent.IsInJumpscareCooldown then ent.IsInJumpscareCooldown = 0 end
    if ent.IsInJumpscareCooldown >= CurTime() then return end

    local jumpscare_entity = nil

    for _, ent2 in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 90)) do
        if (ent2:IsPlayer() or ent2:IsNextBot() or ent2:IsNPC()) and ent2:Health() >= 0.1 then
            if ent2 == ply then continue end
            if ent2:IsPlayer() and not HS2_PillVictimOK(ent2, ply) then continue end

            if IsValid(ent2) then
                jumpscare_entity = ent2
                break
            end
        end
    end

    if jumpscare_entity ~= nil then
        
        ent.JuumpscareStart = CurTime()

        ent.jumpscare_entity = jumpscare_entity
        ent.entitylastpos = jumpscare_entity:GetPos()
        ent.entitylastang = jumpscare_entity:GetAngles()

        local targetAngle = (ply:GetPos() - jumpscare_entity:GetPos()):Angle()

        targetAngle.p = 0
        targetAngle.r = 0

        ply:SetNWInt("DisableMovement_jumpscare_pill_hybridsjw", duration+CurTime())
        jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_hybridsjw", duration+CurTime())

        ent.IsInJumpscare = CurTime() + duration

        local puppet = ent:GetPuppet()

        if jumpscare_entity:IsPlayer() then
            net.Start('hybridsjw_jumpscare_gen')
            net.WriteEntity(puppet)
            net.WriteBool(true)
            net.WriteString("camera")
            net.Send(jumpscare_entity)
            
            net.Start('hybridsjw_pilljumpscare_gen')
            net.WriteEntity(puppet)
            net.WriteBool(true)
            net.WriteString("pillcamera")
            net.Send(ply)
        else
            jumpscare_entity:NextThink(duration+0.1+CurTime())
        end
        
        jumpscare_entity:AddFlags(FL_NOTARGET)

        ent:CallOnRemove("hybridsjwJumpscare"..ent:EntIndex(), function()
            if !IsValid(jumpscare_entity) then return end

            jumpscare_entity:RemoveFlags(FL_NOTARGET)
            ent.jumpscare_entity = nil

            if jumpscare_entity:IsPlayer() then
                net.Start('hybridsjw_jumpscare_gen')
                net.WriteEntity(puppet)
                net.WriteBool(false)
                net.WriteString("")
                net.Send(jumpscare_entity)
                
                net.Start('hybridsjw_pilljumpscare_gen')
                net.WriteEntity(puppet)
                net.WriteBool(false)
                net.WriteString("")
                net.Send(ply)
            else
                jumpscare_entity:NextThink(CurTime())
            end
            jumpscare_entity:SetPos(ent.entitylastpos)
            jumpscare_entity:SetAngles(ent.entitylastang)
            jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_hybridsjw", CurTime())
        end)

        customanimstuff()
    end
end

hook.Add("SetupMove", "DisablePlayerMovement_hybridsjw", function(ply, mv, cmd)
    if ply:GetNWInt("DisableMovement_jumpscare_pill_hybridsjw") >= CurTime() then
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        mv:SetUpSpeed(0)
        mv:SetButtons(0)
    end
end)

local function SetVictimHidden(v, hidden)
    if not (IsValid(v) and v:IsPlayer()) then return end

    if hidden then
        if v._nb_oldNoDraw == nil then
            v._nb_oldNoDraw = v:GetNoDraw()
        end
        v:SetNoDraw(true)
        v:DrawShadow(false)
    else
        v:SetNoDraw(v._nb_oldNoDraw == true)
        v._nb_oldNoDraw = nil
        v:DrawShadow(true)
    end
end

hook.Add("PlayerFootstep", "hybridsjw_DisableStep", function(ply, pos, foot, sound, volume, rf)
    if ply.pk_pill_ent == nil then return end
    if !IsValid(ply.pk_pill_ent) then return end
end)

-- thermal helpers

if CLIENT then
    FNAF_ThermalHelpers = FNAF_ThermalHelpers or {}
    local regs = FNAF_ThermalHelpers

    local function Thermal_GetMappedPillEnt(lp)
        return pk_pills and pk_pills.getMappedEnt and pk_pills.getMappedEnt(lp)
    end

    local function Thermal_GetAmount(ent, prefix)
        if not IsValid(ent) then return 0 end

        local on = ent:GetNWBool(prefix .. "_TV_ON", false)
        local t0 = ent:GetNWFloat(prefix .. "_TV_T0", 0)
        local rel0 = ent:GetNWFloat(prefix .. "_TV_REL_T0", 0)
        local fadeIn = ent:GetNWFloat(prefix .. "_TV_FADEIN", 0.12)
        local fadeOut = ent:GetNWFloat(prefix .. "_TV_FADEOUT", 0.35)

        if on then
            if t0 <= 0 then return 1 end
            return math.Clamp((CurTime() - t0) / math.max(fadeIn, 0.01), 0, 1)
        end

        if rel0 > 0 then
            return 1 - math.Clamp((CurTime() - rel0) / math.max(fadeOut, 0.01), 0, 1)
        end

        return 0
    end

    local function Thermal_EnsureReg(id)
        regs[id] = regs[id] or {}
        regs[id].lerp = regs[id].lerp or 0
        return regs[id]
    end

    function FNAF_RegisterThermal(id, cfg)
        local reg = Thermal_EnsureReg(id)
        reg.cfg = cfg
    end

    hook.Add("RenderScreenspaceEffects", "FNAF_Thermal_RSE_Master", function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        local pillEnt = Thermal_GetMappedPillEnt(lp)
        if not IsValid(pillEnt) or not pillEnt.formTable then
            for _, reg in pairs(regs) do
                reg.lerp = Lerp(FrameTime() * 12, reg.lerp, 0)
            end
            return
        end

        for id, reg in pairs(regs) do
            local cfg = reg.cfg
            if not cfg then continue end

            if pillEnt.formTable.hud_id ~= cfg.hud_id then
                reg.lerp = Lerp(FrameTime() * 12, reg.lerp, 0)
                continue
            end

            local amt = Thermal_GetAmount(pillEnt, cfg.prefix)
            reg.lerp = Lerp(FrameTime() * 12, reg.lerp, amt)
            if reg.lerp <= 0.001 then continue end

            if cfg.vignette and render.DrawMercVignette then
                render.DrawMercVignette(
                    Lerp(reg.lerp, cfg.vignette.in1 or 1.3, cfg.vignette.in2 or 0.85),
                    Lerp(reg.lerp, cfg.vignette.out1 or 0.0, cfg.vignette.out2 or 0.45)
                )
            end

            if cfg.vhs and render.DrawMercVHS1 then
                local a = reg.lerp * (cfg.vhs.amount or 0.003)
                render.DrawMercVHS1(a, a)
            end

            if cfg.sharpen and DrawSharpen then
                local c = (cfg.sharpen.contrast or 1) * reg.lerp
                local d = (cfg.sharpen.distance or 1)
                DrawSharpen(c, d)
            end

            if cfg.colorModify then
                local cm = cfg.colorModify(reg.lerp)
                if cm then DrawColorModify(cm) end
            end
        end
    end)

    hook.Add("Think", "FNAF_Thermal_NightLight_Master", function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        local pillEnt = Thermal_GetMappedPillEnt(lp)
        if not IsValid(pillEnt) or not pillEnt.formTable then return end

        for id, reg in pairs(regs) do
            local cfg = reg.cfg
            if not cfg or not cfg.nightLight then continue end
            if pillEnt.formTable.hud_id ~= cfg.hud_id then continue end

            if cfg.midKillNW and pillEnt:GetNWBool(cfg.midKillNW, false) then continue end

            local amt = Thermal_GetAmount(pillEnt, cfg.prefix)
            if amt <= 0.02 then continue end

            local eyePos = lp:EyePos()
            local fwd = lp:EyeAngles():Forward()

            local pos
            if cfg.nightLight.noTrace then
                pos = eyePos + fwd * (cfg.nightLight.forward or 40)
            else
                local tr = util.TraceLine({
                    start = eyePos,
                    endpos = eyePos + fwd * (cfg.nightLight.traceDist or 120),
                    filter = lp,
                    mask = MASK_VISIBLE
                })
                pos = tr.Hit and (tr.HitPos - fwd * 2) or (eyePos + fwd * (cfg.nightLight.fallbackForward or 200))
            end

            local d = DynamicLight(lp:EntIndex() + (cfg.nightLight.idOffset or 900))
            if not d then continue end

            local c = cfg.nightLight.color or {r=200,g=150,b=0}
            d.pos = pos
            d.r = c.r or 200
            d.g = c.g or 150
            d.b = c.b or 0

            d.brightness = (cfg.nightLight.brightness or 1) + (amt * (cfg.nightLight.brightnessScale or 1.2))
            d.Decay = cfg.nightLight.decay or 900
            d.Size = (cfg.nightLight.size or 1040) + (amt * (cfg.nightLight.sizeScale or 260))
            d.DieTime = CurTime() + (cfg.nightLight.dieTime or 0.06)
        end
    end)

    hook.Add("PostDrawOpaqueRenderables", "FNAF_Thermal_GlowPlayers_Master", function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        local pillEnt = Thermal_GetMappedPillEnt(lp)
        if not IsValid(pillEnt) or not pillEnt.formTable then return end

        for id, reg in pairs(regs) do
            local cfg = reg.cfg
            if not cfg or not cfg.playerGlow then continue end
            if pillEnt.formTable.hud_id ~= cfg.hud_id then continue end

            if cfg.midKillNW and pillEnt:GetNWBool(cfg.midKillNW, false) then return end

            local amt = Thermal_GetAmount(pillEnt, cfg.prefix)
            local speed = (amt < reg.lerp) and 22 or 12
            reg.lerp = Lerp(FrameTime() * speed, reg.lerp, amt)
            if reg.lerp <= 0.001 then return end

            render.SuppressEngineLighting(true)
            render.MaterialOverride(cfg.playerGlow.mat)

            render.SetBlend(math.Clamp(reg.lerp * (cfg.playerGlow.blendMul or 0.55), 0, 1))
            local mod = cfg.playerGlow.colorMod or {1.3, 0, 0.2}
            render.SetColorModulation(mod[1] or 1, mod[2] or 1, mod[3] or 1)

            for _, v in ipairs(player.GetAll()) do
                if not IsValid(v) then continue end
                if v == lp then continue end
                if v:Team() ~= TEAM_HS_SURVIVOR or not v:Alive() then continue end
                if v:GetNWBool("InPill") == true then continue end
                v:DrawModel()
            end

            render.SetColorModulation(1, 1, 1)
            render.SetBlend(1)
            render.MaterialOverride(nil)
            render.SuppressEngineLighting(false)

            return
        end
    end)
end

local function ThermalVisionToggle(ent, prefix, fadeIn, fadeOut)
    if not IsValid(ent) then return end

    ent:SetNWFloat(prefix .. "_TV_FADEIN", fadeIn or 0.12)
    ent:SetNWFloat(prefix .. "_TV_FADEOUT", fadeOut or 0.35)

    local on = ent:GetNWBool(prefix .. "_TV_ON", false)

    if not on then
        ent:SetNWBool(prefix .. "_TV_ON", true)
        ent:SetNWFloat(prefix .. "_TV_T0", CurTime())
        ent:SetNWFloat(prefix .. "_TV_REL_T0", 0)
    else
        ent:SetNWBool(prefix .. "_TV_ON", false)
        ent:SetNWFloat(prefix .. "_TV_REL_T0", CurTime())
    end
end

hook.Add("PlayerButtonDown", "HorrifyingHybrids_PillHotkeys", function(ply, button)
    if button ~= KEY_N then return end

    local ent = GetPillEnt(ply)
    if not IsValid(ent) or not ent.formTable then return end

    local ft = ent.formTable

    if ft.IndominusThermalVision then
        ft.IndominusThermalVision(ply, ent, button)
        return
    end

    if ft.ScorpiosThermalVision then
        ft.ScorpiosThermalVision(ply, ent, button)
        return
    end

end)



if CLIENT then
    local glowMat = Material("models/debug/debugwhite")

    FNAF_RegisterThermal("indominus", {
        hud_id = "indominus_rex",
        prefix = "INDOMINUS",
        midKillNW = "INDOMINUS_MIDKILL",

        vignette = {in1=1.25, in2=0.9, out1=0.0, out2=0.5},
        vhs = {amount = 0},
        sharpen = {contrast = 5.0, distance = 1.0},

        colorModify = function(a)
            return {
                ["$pp_colour_addr"] = a * 0.1,
                ["$pp_colour_addg"] = a * 0.1,
                ["$pp_colour_addb"] = a * 0.1,
                ["$pp_colour_brightness"] = a * -0.5,
                ["$pp_colour_contrast"] = Lerp(a, 1, 1.06),
                ["$pp_colour_colour"] = Lerp(a, 1, 0),
                ["$pp_colour_mulr"] = 0,
                ["$pp_colour_mulg"] = 0,
                ["$pp_colour_mulb"] = 0
            }
        end,

        nightLight = {
            color = {r=100,g=100,b=100},
            brightness = 2,
            brightnessScale = 2,
            size = 3040,
            sizeScale = 320,
            noTrace = true,
            forward = 40,
            dieTime = 0.06,
            idOffset = 941
        },

        playerGlow = {
            mat = glowMat,
            blendMul = 1,
            colorMod = {255, 255, 255}
        }
    })

    FNAF_RegisterThermal("scorpios", {
        hud_id = "scorpios",
        prefix = "SCORPIOS",
        midKillNW = "SCORPIOS_MIDKILL",

        vignette = {in1=1.25, in2=0.9, out1=0.0, out2=0.5},
        vhs = {amount = 0},
        sharpen = {contrast = 5.0, distance = 1.0},

        colorModify = function(a)
            return {
                ["$pp_colour_addr"] = a * 0.1,
                ["$pp_colour_addg"] = a * 0.1,
                ["$pp_colour_addb"] = a * 0.1,
                ["$pp_colour_brightness"] = a * -0.5,
                ["$pp_colour_contrast"] = Lerp(a, 1, 1.06),
                ["$pp_colour_colour"] = Lerp(a, 1, 0.0),
                ["$pp_colour_mulr"] = a * 0.15,
                ["$pp_colour_mulg"] = 0,
                ["$pp_colour_mulb"] = 0
            }
        end,

        nightLight = {
            color = {r=100,g=100,b=100},
            brightness = 0.1,
            brightnessScale = 2,
            size = 3040,
            sizeScale = 320,
            noTrace = true,
            forward = 40,
            dieTime = 0.06,
            idOffset = 941
        },

        playerGlow = {
            mat = glowMat,
            blendMul = 1,
            colorMod = {255, 0, 0}
        }
    })
end

if CLIENT then
    hook.Add("PostDrawTranslucentRenderables", "PillAttackHitboxDebug", function()
        for _, ent in ipairs(ents.GetAll()) do
            if not IsValid(ent) then continue end

            local untilTime = ent:GetNWFloat("AttackDebugUntil", 0)
            if untilTime <= CurTime() then continue end

            local pos = ent:GetNWVector("AttackDebugPos")
            local radius = ent:GetNWInt("AttackDebugRadius", 130)

            render.SetColorMaterial()
            render.DrawWireframeSphere(pos, radius, 16, 16, Color(255, 0, 0), true)
            render.DrawLine(ent:GetPos(), pos, Color(0, 255, 0), true)
        end
    end)

    net.Receive("IndominusDistantRoar", function()
        local pos = net.ReadVector()
        sound.Play("nexus/indominus/indominusroar_1.mp3", pos, 140, 100, 0.4)
    end)
end

if SERVER then
    util.AddNetworkString("IndominusDistantRoar")
end

-- ability

hook.Add("PlayerButtonDown", "Indominus_PillHotkey1", function(ply, button)
    if button ~= KEY_1 then return end

    local ent = GetPillEnt(ply)
    if not IsValid(ent) or not ent.formTable then return end

    local ft = ent.formTable

    if ft.IndominusSniff then
        ft.IndominusSniff(ply, ent, button)
        return
    end
end)

hook.Add("PlayerButtonDown", "Indominus_PillHotkey3", function(ply, button)
    if button ~= KEY_2 then return end

    local ent = GetPillEnt(ply)
    if not IsValid(ent) or not ent.formTable then return end

    local ft = ent.formTable

    if ft.IndominusRoarEmote then
        ft.IndominusRoarEmote(ply, ent, button)
        return
    end
end)

local INDOMINUS_SNIFF_POINTS = {}
local INDOMINUS_SNIFF_INTERVAL = 0.15
local INDOMINUS_SNIFF_LIFETIME = 12
local INDOMINUS_SNIFF_MAX_POINTS = math.floor(INDOMINUS_SNIFF_LIFETIME / INDOMINUS_SNIFF_INTERVAL)

if SERVER then
    util.AddNetworkString("IndominusSniffTrail")
    util.AddNetworkString("IndominusSniffReveal")

    timer.Create("IndominusSniff_TrackPlayers", INDOMINUS_SNIFF_INTERVAL, 0, function()
        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) then continue end
            if not ply:Alive() then continue end
            if ply:Team() == TEAM_SPECTATOR then continue end

            INDOMINUS_SNIFF_POINTS[ply] = INDOMINUS_SNIFF_POINTS[ply] or {}

            local t = INDOMINUS_SNIFF_POINTS[ply]
            t[#t + 1] = ply:GetPos()

            if #t > INDOMINUS_SNIFF_MAX_POINTS then
                table.remove(t, 1)
            end
        end
    end)
end

if CLIENT then
    local sniffTrail = {}
    local footprintMat = Material("nexus/footprint/footprint")
    local stepSpacingMin = 28
    local footprintLife = 20
    local footprintWidth = 14
    local footprintHeight = 24
    local footOffset = 9

    net.Receive("IndominusSniffTrail", function()
        local pos = net.ReadVector()

        local last = sniffTrail[#sniffTrail]
        if last and last.rawPos:DistToSqr(pos) < (stepSpacingMin * stepSpacingMin) then return end

        local tr = util.TraceLine({
            start = pos + Vector(0, 0, 32),
            endpos = pos - Vector(0, 0, 128),
            mask = MASK_SOLID_BRUSHONLY
        })

        if not tr.Hit then return end

        local yaw = 0

        if last then
            local delta = pos - last.rawPos
            delta.z = 0

            if delta:LengthSqr() > 1 then
                yaw = delta:Angle().y
            else
                yaw = last.yaw or 0
            end
        end

        local ang = Angle(0, yaw, 0)
        local right = ang:Right()
        local isLeft = (#sniffTrail % 2) == 0
        local side = isLeft and -1 or 1

        sniffTrail[#sniffTrail + 1] = {
            rawPos = pos,
            pos = tr.HitPos + tr.HitNormal * 0.15 + right * (footOffset * side),
            normal = tr.HitNormal,
            yaw = yaw,
            rot = yaw + (isLeft and 8 or -8),
            die = CurTime() + footprintLife
        }
    end)

    hook.Add("PostDrawTranslucentRenderables", "IndominusSniff_DrawTrail", function()
        if #sniffTrail == 0 then return end
    
        render.SetMaterial(footprintMat)
    
        for i = #sniffTrail, 1, -1 do
            local data = sniffTrail[i]
    
            if CurTime() >= data.die then
                table.remove(sniffTrail, i)
                continue
            end
    
            local frac = math.Clamp((data.die - CurTime()) / footprintLife, 0, 1)
            local r = 255
            local g = Lerp(frac, 0, 255)
            local b = 0
            local a = Lerp(frac, 120, 255)
    
            render.DrawQuadEasy(
                data.pos,
                data.normal,
                footprintWidth,
                footprintHeight,
                Color(r, g, b, a),
                data.rot
            )
        end
    end)
end

if CLIENT then
    local indominusSniffHaloTarget = nil
    local indominusSniffHaloStart = 0
    local indominusSniffHaloDuration = 5

    net.Receive("IndominusSniffReveal", function()
        local target = net.ReadEntity()

        if IsValid(target) then
            indominusSniffHaloTarget = target
            indominusSniffHaloStart = CurTime()
        end
    end)

    hook.Add("PreDrawHalos", "IndominusSniffHalo", function()
        if not IsValid(indominusSniffHaloTarget) then return end

        local elapsed = CurTime() - indominusSniffHaloStart
        local duration = indominusSniffHaloDuration

        if elapsed >= duration then
            indominusSniffHaloTarget = nil
            return
        end

        local alpha

        if elapsed < 0.5 then
            alpha = Lerp(elapsed / 0.5, 0, 255)
        elseif elapsed < 2.5 then
            alpha = 255
        else
            alpha = Lerp((elapsed - 2.5) / 0.5, 255, 0)
        end

        HS2_LocalOptimizedHalo({indominusSniffHaloTarget}, Color(255, 80, 80, alpha), 1, 12, 50, true, true)
        
        HS2_LocalOptimizedHalo({indominusSniffHaloTarget}, Color(255, 80, 80, alpha), 1, 1, 50, true, true)
    end)
end

AddCSLuaFile()

pk_pills.packStart("JW Hybrids","JW Hybrids","icon/jw_icon.png") --the icon of the pill PACK (would be inside material folder, then another folder named icon)

pk_pills.register("pill_indominus_rex",{ -- to give the PILL ITSELF an icon go into the same materials folder but instead of using the ICON folder put it inside a "pills" folder, and name it the same as your pill_

    printName="Indominus Rex",
	
    model="models/indominus/indominus.mdl", -- the same name as at the top of the qc just with models/ attatched
	
	modelScale="1",

    hud_id = "indominus_rex",

    hull = Vector(50, 50 ,160),
	
    anims={
        default={
            idle="idle",
			run="run",
            walk="walk",
			attack="kill",
			jumpscare="kill",
            crouch="cidle",
            crouch_walk="cwalk",
            roar="roar",
            sniff="sniff",
        },
    },
	
    moveSpeed={
        walk=250,
        run=650,
        ducked=180,
    },
	
    sounds={
		jumpscare="nexus/indominus/indominuskill.mp3",
        rclick="your/sound/path.wav",
        roar="nexus/indominus/indominusroar_1.mp3",
        roar2="nexus/indominus/indominusrexroar1.wav",
        growl=pk_pills.helpers.makeList("nexus/indominus/indominusgrowl-0#.mp3",3),
    },
	

    type="ply",
    muteSteps=true,

    ThirdPersonBone = {
        'bip_neck',
        -200,
        50,
        30,
    },

    camera = {
        dist = 120,
        fov = nil,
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

    think_n_hybridsjw = function(ply, ent)
        if CLIENT then return end
        if not IsValid(ply) or not IsValid(ent) then return end
    
        local puppet = ent:GetPuppet()
        if not IsValid(puppet) then return end
    
        local vel = ply:GetVelocity()
        local speed = Vector(vel.x, vel.y, 0):Length()
    
        ent.IndoLastMove = ent.IndoLastMove or CurTime()
        ent.IndoCloaked = ent.IndoCloaked or false
        ent.IndoCloakAlpha = ent.IndoCloakAlpha or 255
    
        local targetAlpha = 255
    
        if not ply:Crouching() then
            ent.IndoCloaked = false
            ent.IndoLastMove = CurTime()
        else
            if speed > 200 then
                ent.IndoLastMove = CurTime()
            end
    
            if ent.IndoCloaked then
                if speed > 200 then
                    ent.IndoCloaked = false
                    ent.IndoLastMove = CurTime()
                else
                    targetAlpha = 25
                end
            else
                if speed <= 20 and CurTime() - ent.IndoLastMove >= 5 then
                    ent.IndoCloaked = true
                    targetAlpha = 25
                end
            end
        end
    
        if ent.IndoCloaked then
            targetAlpha = 25
        end
    
        ent.IndoCloakAlpha = Lerp(FrameTime() * 8, ent.IndoCloakAlpha, targetAlpha)
        ent.IndoCloakAlpha = math.Clamp(ent.IndoCloakAlpha, 25, 255)
    
        if ent.IndoCloakAlpha >= 254 then
            puppet:SetRenderMode(RENDERMODE_NORMAL)
            puppet:SetColor(Color(255, 255, 255, 255))
            puppet:DrawShadow(true)
        else
            puppet:SetRenderMode(RENDERMODE_TRANSCOLOR)
            puppet:SetColor(Color(255, 255, 255, ent.IndoCloakAlpha))
    
            if ent.IndoCloakAlpha <= 80 then
                puppet:DrawShadow(false)
            else
                puppet:DrawShadow(true)
            end
        end
    end,
    
    onunwear = function(ply, ent)
        if CLIENT then return end
        if not IsValid(ent) then return end
    
        local puppet = ent:GetPuppet()
        if IsValid(puppet) then
            puppet:SetRenderMode(RENDERMODE_NORMAL)
            puppet:SetColor(Color(255, 255, 255, 255))
            puppet:DrawShadow(true)
        end
    
        ent.IndoCloaked = false
        ent.IndoLastMove = nil
        ent.IndoCloakAlpha = 255
    end,

    IndominusThermalVision = function(ply, ent, button)
        if CLIENT then return end
        if button ~= KEY_N then return end
        if not IsValid(ply) or not IsValid(ent) then return end

        ent._INDOMINUS_TV_LAST = ent._INDOMINUS_TV_LAST or 0
        if CurTime() - ent._INDOMINUS_TV_LAST < 0.2 then return end
        ent._INDOMINUS_TV_LAST = CurTime()
    
        local on = ent:GetNWBool("INDOMINUS_TV_ON", false)

        if not on then
            ent:PillSound("visionon")
        else
            ent:PillSound("visionoff")
        end
    
        ThermalVisionToggle(ent, "INDOMINUS", 0.12, 0.35)
    end,

    IndominusRoarEmote = function(ply, ent, button)
        if CLIENT then return end
        if button ~= KEY_2 then return end
        if not IsValid(ply) or not IsValid(ent) then return end

        ent:PillAnim("roar", true)
    
        timer.Simple(0.01, function()
            if not IsValid(ent) then return end
    
            local pos = ent:GetPos()
            local closeDist = 2500 * 2500
    
            sound.Play("nexus/indominus/indominusrexroar2.wav", pos, 140, 100, 1)
    
            for _, v in ipairs(player.GetAll()) do
                if IsValid(v) and v:GetPos():DistToSqr(pos) > closeDist then
                    net.Start("IndominusDistantRoar")
                        net.WriteVector(pos)
                    net.Send(v)
                end
            end
        end)
    end,

    IndominusSniff = function(ply, ent, button)
        if CLIENT then return end
        if button ~= KEY_1 then return end
        if not IsValid(ply) or not IsValid(ent) then return end
    
        if ent.SniffCooldown and ent.SniffCooldown > CurTime() then return end
        ent.SniffCooldown = CurTime() + 25

        net.Start("INDOMINUS_StartCooldown")
        net.WriteString("indominus_sniff")
        net.WriteFloat(25)
        net.Send(ply)
    
        ent:PillAnim("sniff", true)
        ent:PillSound("growl")

        ent.formTable.moveSpeed.walk = 1
        ent.formTable.moveSpeed.run = 1
        ent.formTable.moveSpeed.ducked = 1

        timer.Simple(2, function()
            ent.formTable.moveSpeed.walk = 250
            ent.formTable.moveSpeed.run = 650
            ent.formTable.moveSpeed.ducked = 180
        end)
    
        timer.Simple(1.2, function()
            if not IsValid(ply) or not IsValid(ent) then return end
    
            local valid = {}
    
            for _, v in ipairs(player.GetAll()) do
                if not IsValid(v) then continue end
                if v == ply then continue end
                if not v:Alive() then continue end
                if v:Team() ~= TEAM_HS_SURVIVOR or not v:Alive() then continue end
    
                valid[#valid + 1] = v
            end
    
            if #valid == 0 then return end
    
            local target = valid[math.random(#valid)]
            local trackDuration = 20
            local sendInterval = 0.12
            local timerID = "IndominusSniffTrack_" .. ply:EntIndex()

            net.Start("IndominusSniffReveal")
            net.WriteEntity(target)
        net.Send(ply)
    
            if timer.Exists(timerID) then
                timer.Remove(timerID)
            end
    
            local endTime = CurTime() + trackDuration
    
            timer.Create(timerID, sendInterval, 0, function()
                if not IsValid(ply) or not IsValid(ent) or not IsValid(target) then
                    timer.Remove(timerID)
                    return
                end
    
                if CurTime() >= endTime then
                    timer.Remove(timerID)
                    return
                end
    
                net.Start("IndominusSniffTrail")
                net.WriteVector(target:GetPos())
                net.Send(ply)
            end)
        end)
    end,

    
	
    --Left Click Attack Function
    
    attack = {
        mode = "trigger",
        func = function(ply, ent)
            local entity
            local forward = ply:GetAimVector()
            forward.z = 0
            forward:Normalize()
    
            local offsetPos = ent:GetPos() + forward * 250    
    
            for k, v in pairs(ents.FindInSphere(offsetPos, 140)) do
                if IsValid(v) and v ~= ply and v ~= ent then
                    if v:IsPlayer() or v:IsNPC() or v:IsNextBot() then
                        if (v:IsPlayer() and HS2_PillVictimOK(v, ply)) or ((v:IsNPC() or v:IsNextBot()) and v:Health() > 0) then
                            local trace = util.TraceLine({
                                start = ent:EyePos(),
                                endpos = v:EyePos(),
                                filter = {ent, ply},
                                mask = MASK_VISIBLE
                            })
    
                            if not trace.Hit then
                                entity = v
                                break
                            end
                        end
                    end
                end
            end
    
            if not IsValid(entity) then return end
    
            local pill = ent:GetPuppet()
    
            local rag
            local followHook
    
            if entity:IsPlayer() then
                entity:Freeze(true)
                entity:AddFlags(FL_NOTARGET)
                entity:DrawViewModel(false)
                entity:SetActiveWeapon(nil)
    
                ply:Freeze(true)
                ply:AddFlags(FL_NOTARGET)
                ply:DrawViewModel(false)
    
                net.Start("hybridsjw_jumpscare_gen")
                net.WriteEntity(pill)
                net.WriteBool(true)
                net.WriteString("camera")
                net.Send(entity)
    
                net.Start("hybridsjw_jumpscare_gen")
                net.WriteEntity(pill)
                net.WriteBool(true)
                net.WriteString("camera")
                net.Send(ply)
    
                rag = ents.Create("prop_ragdoll")
                if IsValid(rag) then
                    rag:SetModel(entity:GetModel())
                    rag:SetPos(entity:GetPos())
                    rag:SetAngles(entity:GetAngles())
                    rag:Spawn()
                    rag:SetCollisionGroup(COLLISION_GROUP_NONE)
    
                    rag:SetSkin(entity:GetSkin() or 0)
                    for i = 0, entity:GetNumBodyGroups() - 1 do
                        rag:SetBodygroup(i, entity:GetBodygroup(i))
                    end
                    rag:SetColor(entity:GetColor())
                    rag:SetMaterial(entity:GetMaterial() or "")
    
                    entity:SetNoDraw(true)
                    entity:DrawShadow(false)
                    entity:SetNotSolid(true)
                    entity:SetMoveType(MOVETYPE_NONE)
                    entity:Freeze(true)
    
                    local jawBone = pill:LookupBone("bip_tongue_3")
                    local startTime = CurTime()
                    local TOTAL_KILL_TIME = 3.58
    
                    local POS_OFFSET = Vector(0, 0, 0)
                    local ANG_OFFSET = Angle(0, 0, 0)
    
                    followHook = "indominus_kill_follow_" .. ent:EntIndex()
    
                    hook.Add("Think", followHook, function()
                        if not IsValid(ent) or not IsValid(rag) or not IsValid(pill) or not IsValid(entity) then
                            hook.Remove("Think", followHook)
                            return
                        end
    
                        local elapsed = CurTime() - startTime
                        if elapsed >= TOTAL_KILL_TIME then
                            hook.Remove("Think", followHook)
                            return
                        end
    
                        local scale = 1

                        local bonePos, boneAng = pill:GetBonePosition(jawBone)
                        
                        if bonePos and bonePos ~= vector_origin then
                            local origin = pill:GetPos()
                            bonePos = origin + (bonePos - origin) * scale
                        end
    
                        local forward = boneAng:Forward()
                        local right = boneAng:Right()
                        local up = boneAng:Up()
    
                        local worldOffset = forward * POS_OFFSET.x + right * POS_OFFSET.y + up * POS_OFFSET.z
                        local finalPos = bonePos + worldOffset
                        local finalAng = boneAng + ANG_OFFSET
    
                        local anchorPhys
                        for i = 0, rag:GetPhysicsObjectCount() - 1 do
                            local phys = rag:GetPhysicsObjectNum(i)
                            if IsValid(phys) then
                                local physBone = rag:TranslatePhysBoneToBone(i)
                                local name = string.lower(rag:GetBoneName(physBone) or "")
                                if string.find(name, "head") or string.find(name, "spine") or string.find(name, "pelvis") then
                                    anchorPhys = phys
                                    break
                                end
                            end
                        end
                        anchorPhys = anchorPhys or rag:GetPhysicsObject()
    
                        if IsValid(anchorPhys) then
                            anchorPhys:SetPos(finalPos)
                            anchorPhys:SetAngles(finalAng)
                            anchorPhys:SetVelocityInstantaneous(vector_origin)
                            anchorPhys:Wake()
                        end
    
                        for i = 0, rag:GetPhysicsObjectCount() - 1 do
                            local phys = rag:GetPhysicsObjectNum(i)
                            if IsValid(phys) then
                                phys:Wake()
                            end
                        end
                    end)
                end
            else
                entity:NextThink(CurTime() + 1e9)
                ply:Freeze(true)
            end
    
            entity:SetPos(pill:GetPos() + pill:GetForward() * 50)
    
            ent:PillAnim("jumpscare")
            ent:PillSound("jumpscare")
            ply:ConCommand("pk_pill_cl_thirdperson 0")

            timer.Simple(2.3, function()
                if not IsValid(ent) or not IsValid(rag) or not IsValid(pill) then return end
    
                local effectPos = rag:GetPos()
    
                for i = 1, 6 do
                    local ed = EffectData()
                    ed:SetOrigin(effectPos + VectorRand() * 18)
                    ed:SetNormal((VectorRand() + Vector(0, 0, 1)):GetNormalized())
                    ed:SetScale(25.5)
                    ed:SetRadius(50)
                    ed:SetMagnitude(50)
                    util.Effect("BloodImpact", ed, true, true)

                    ed:SetOrigin(effectPos + VectorRand() * 18)
                    ed:SetNormal((VectorRand() + Vector(0, 0, 1)):GetNormalized())
                    ed:SetScale(25.5)
                    ed:SetRadius(50)
                    ed:SetMagnitude(50)
                    util.Effect("BloodImpact", ed, true, true)

                    ed:SetOrigin(effectPos + VectorRand() * 18)
                    ed:SetNormal((VectorRand() + Vector(0, 0, 1)):GetNormalized())
                    ed:SetScale(25.5)
                    ed:SetRadius(50)
                    ed:SetMagnitude(50)
                    util.Effect("BloodImpact", ed, true, true)
                end
    
                rag:SetModelScale(0.18, 0.2)
                rag:SetRenderMode(RENDERMODE_TRANSCOLOR)
                rag:SetColor(Color(255, 255, 255, 20))
            end)
    
            timer.Simple(2.78, function()
                if not IsValid(ent) then
                    if IsValid(rag) then rag:Remove() end
                    if followHook then hook.Remove("Think", followHook) end
                    return
                end
    
                if not IsValid(ply) or not IsValid(entity) then
                    if IsValid(rag) then rag:Remove() end
                    if followHook then hook.Remove("Think", followHook) end
                    return
                end
    
                ply:Freeze(false)
    
                if entity:IsPlayer() then
                    if followHook then
                        hook.Remove("Think", followHook)
                    end
    
                    if IsValid(rag) then
                        rag:Remove()
                    end
    
                    entity:SetNoDraw(false)
                    entity:DrawShadow(true)
                    entity:SetNotSolid(false)
                    entity:SetMoveType(MOVETYPE_WALK)
    
                    entity:Kill(ply)
    
                    net.Start("hybridsjw_jumpscare_gen")
                    net.WriteEntity(pill)
                    net.WriteBool(false)
                    net.Send(entity)
    
                    net.Start("hybridsjw_jumpscare_gen")
                    net.WriteEntity(pill)
                    net.WriteBool(false)
                    net.Send(ply)
    
                    entity:RemoveFlags(FL_NOTARGET)
                    entity:Freeze(false)
                    entity:DrawViewModel(true)
    
                    ply:RemoveFlags(FL_NOTARGET)
                    ply:Freeze(false)
                    ply:DrawViewModel(true)
                else
                    entity:NextThink(CurTime())
                    entity:TakeDamage(1e9, ply)
                    ply:Freeze(false)
                end
            end)
    
            timer.Simple(2.8, function()
                if IsValid(ply) then
                    ply.OnHold = false
                    ply:ConCommand("pk_pill_cl_thirdperson 1")
                end
            end)

        end
    },
	
    --Right Click Attack Function
	attack2={
        mode = "trigger",
        func = function(ply, ent)
            ent:PillSound("rclick")
    end,
},
    

noragdoll=true,
	
	-- R click function
    reload = function(ply, ent)
    
            if not IsValid(ent) then return end
    
            local pos = ent:GetPos()
            local closeDist = 2500 * 2500
    
            sound.Play("nexus/indominus/indominusroar_1.mp3", pos, 140, 100, 1)
    
            for _, v in ipairs(player.GetAll()) do
                if IsValid(v) and v:GetPos():DistToSqr(pos) > closeDist then
                    net.Start("IndominusDistantRoar")
                        net.WriteVector(pos)
                    net.Send(v)
                end
            end
    end,
	
    
    flashlight=function(ply,ent)
        
    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)
        
    end
})

-- SCORPIOS
-- ==============================================================================================
-- ==============================================================================================

-- swing stuff
-- =============================================================================================
-- =============================================================================================

local function SCORPIOS_StartM1Glow(ent, dur, fadeIn, fadeOut)
    if not IsValid(ent) then return end
    ent:SetNWFloat("SCORPIOS_M1_GLOW_T0", CurTime())
    ent:SetNWFloat("SCORPIOS_M1_GLOW_DUR", dur or 0.3)
    ent:SetNWFloat("SCORPIOS_M1_GLOW_FADEIN", fadeIn or 0.08)
    ent:SetNWFloat("SCORPIOS_M1_GLOW_FADEOUT", fadeOut or 0.18)
end

if CLIENT then
    local SCORPIOSGlowMat = Material("models/debug/debugwhite")

    hook.Add("PostDrawTranslucentRenderables", "SCORPIOS_M1Glow", function()
        for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
            if not IsValid(ent) or not ent.formTable then continue end
            if ent.formTable.hud_id ~= "scorpioSs" then continue end

            local t0 = ent:GetNWFloat("SCORPIOS_M1_GLOW_T0", 0)
            local dur = ent:GetNWFloat("SCORPIOS_M1_GLOW_DUR", 0)
            local fadeIn = ent:GetNWFloat("SCORPIOS_M1_GLOW_FADEIN", 0.08)
            local fadeOut = ent:GetNWFloat("SCORPIOS_M1_GLOW_FADEOUT", 0.18)

            if dur <= 0 then continue end

            local now = CurTime()
            local endTime = t0 + dur
            if now >= endTime then continue end

            local puppet = ent.GetPuppet and ent:GetPuppet() or nil
            if not IsValid(puppet) then continue end

            local amt

            if now < t0 + fadeIn then
                amt = math.Clamp((now - t0) / math.max(fadeIn, 0.001), 0, 1)
            elseif now > endTime - fadeOut then
                amt = math.Clamp((endTime - now) / math.max(fadeOut, 0.001), 0, 1)
            else
                amt = 1
            end

            if amt <= 0 then continue end

            render.SuppressEngineLighting(true)
            render.MaterialOverride(SCORPIOSGlowMat)
            render.SetColorModulation(0.2, 0, 0)
            render.SetBlend(amt * 0.8)

            puppet:DrawModel()

            render.SetBlend(1)
            render.SetColorModulation(1, 1, 1)
            render.MaterialOverride(nil)
            render.SuppressEngineLighting(false)
        end
    end)

    hook.Add("PreDrawHalos", "SCORPIOS_M1GlowHalo", function()
        local entsToHalo = {}

        for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
            if not IsValid(ent) or not ent.formTable then continue end
            if ent.formTable.hud_id ~= "scorpioSs" then continue end

            local t0 = ent:GetNWFloat("SCORPIOS_M1_GLOW_T0", 0)
            local dur = ent:GetNWFloat("SCORPIOS_M1_GLOW_DUR", 0)
            local fadeIn = ent:GetNWFloat("SCORPIOS_M1_GLOW_FADEIN", 0.08)
            local fadeOut = ent:GetNWFloat("SCORPIOS_M1_GLOW_FADEOUT", 0.18)

            if dur <= 0 then continue end

            local now = CurTime()
            local endTime = t0 + dur
            if now >= endTime then continue end

            local puppet = ent.GetPuppet and ent:GetPuppet() or nil
            if not IsValid(puppet) then continue end

            local amt

            if now < t0 + fadeIn then
                amt = math.Clamp((now - t0) / math.max(fadeIn, 0.001), 0, 1)
            elseif now > endTime - fadeOut then
                amt = math.Clamp((endTime - now) / math.max(fadeOut, 0.001), 0, 1)
            else
                amt = 1
            end

            if amt <= 0 then continue end

            table.insert(entsToHalo, {
                puppet = puppet,
                alpha = math.floor(amt * 120)
            })
        end

        for _, data in ipairs(entsToHalo) do
            HS2_LocalOptimizedHalo({data.puppet}, Color(105, 0, 0, 255), 2, 2, 3, true, false)
        end
    end)
end

-- jmpscare fix


-- effects
-- =============================================================================================
-- =============================================================================================

SCORPIOS_Effects = SCORPIOS_Effects or {}

local function SCORPIOS_SetPlayerGlow(ply, dur, fadeIn, fadeOut, r, g, b, blend, haloAlpha)
    if not IsValid(ply) then return end
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_T0", CurTime())
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_DUR", dur or 0.3)
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_FADEIN", fadeIn or 0.08)
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_FADEOUT", fadeOut or 0.18)
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_R", r or 0.2)
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_G", g or 0)
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_B", b or 0)
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_BLEND", blend or 0.8)
    ply:SetNWFloat("SCORPIOS_HIT_GLOW_HALO", haloAlpha or 120)
end

local function SCORPIOS_SetPlayerHitPulse(ply, dur, fadeIn, fadeOut, strength)
    if not IsValid(ply) then return end
    ply:SetNWFloat("SCORPIOS_HITPULSE_T0", CurTime())
    ply:SetNWFloat("SCORPIOS_HITPULSE_DUR", dur or 0.22)
    ply:SetNWFloat("SCORPIOS_HITPULSE_FADEIN", fadeIn or 0.03)
    ply:SetNWFloat("SCORPIOS_HITPULSE_FADEOUT", fadeOut or 0.16)
    ply:SetNWFloat("SCORPIOS_HITPULSE_STRENGTH", strength or 1)
end

if CLIENT then
    hook.Add("RenderScreenspaceEffects", "SCORPIOS_HitPulse", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local t0 = ply:GetNWFloat("SCORPIOS_HITPULSE_T0", 0)
        local dur = ply:GetNWFloat("SCORPIOS_HITPULSE_DUR", 0)
        local fadeIn = ply:GetNWFloat("SCORPIOS_HITPULSE_FADEIN", 0.03)
        local fadeOut = ply:GetNWFloat("SCORPIOS_HITPULSE_FADEOUT", 0.16)
        local strength = ply:GetNWFloat("SCORPIOS_HITPULSE_STRENGTH", 1)

        if dur <= 0 then return end

        local now = CurTime()
        local endTime = t0 + dur
        if now >= endTime then return end

        local amt

        if now < t0 + fadeIn then
            amt = math.Clamp((now - t0) / math.max(fadeIn, 0.001), 0, 1)
        elseif now > endTime - fadeOut then
            amt = math.Clamp((endTime - now) / math.max(fadeOut, 0.001), 0, 1)
        else
            amt = 1
        end

        if amt <= 0 then return end

        amt = amt * strength

        DrawColorModify({
            ["$pp_colour_addr"] = 0.10 * amt,
            ["$pp_colour_addg"] = 0.00,
            ["$pp_colour_addb"] = 0.00,
            ["$pp_colour_brightness"] = -0.04 * amt,
            ["$pp_colour_contrast"] = 1 + (0.12 * amt),
            ["$pp_colour_colour"] = 1 - (0.35 * amt),
            ["$pp_colour_mulr"] = 0,
            ["$pp_colour_mulg"] = 0,
            ["$pp_colour_mulb"] = 0
        })
    end)
end

SCORPIOS_Effects.hitpulse = function(target, dur, fadeIn, fadeOut, strength)
    if not IsValid(target) or not target:IsPlayer() then return end
    SCORPIOS_SetPlayerHitPulse(target, dur or 0.22, fadeIn or 0.03, fadeOut or 0.16, strength or 1)
end

local function SCORPIOS_SetAdrenalineBlur(ply, dur, fadeIn, fadeOut, amount)
    if not IsValid(ply) then return end
    ply:SetNWFloat("SCORPIOS_ADRENALINE_BLUR_T0", CurTime())
    ply:SetNWFloat("SCORPIOS_ADRENALINE_BLUR_DUR", dur or 3)
    ply:SetNWFloat("SCORPIOS_ADRENALINE_BLUR_FADEIN", fadeIn or 0.08)
    ply:SetNWFloat("SCORPIOS_ADRENALINE_BLUR_FADEOUT", fadeOut or 0.2)
    ply:SetNWFloat("SCORPIOS_ADRENALINE_BLUR_AMOUNT", amount or 0.004)
end

SCORPIOS_Effects.adrenaline = function(target, amount, duration, blurAmount, fadeIn, fadeOut)
    if not SERVER then return end
    if not IsValid(target) or not target:IsPlayer() then return end

    if not target._SCORPIOSAdrenalineOldWalk then
        target._SCORPIOSAdrenalineOldWalk = target:GetWalkSpeed()
    end

    if not target._SCORPIOSAdrenalineOldRun then
        target._SCORPIOSAdrenalineOldRun = target:GetRunSpeed()
    end

    target:SetWalkSpeed(amount or 300)
    target:SetRunSpeed(amount or 300)

    SCORPIOS_SetAdrenalineBlur(target, duration or 3, fadeIn or 0.08, fadeOut or 0.2, blurAmount or 0.004)

    local timerID = "SCORPIOS_Adrenaline_" .. target:EntIndex()
    timer.Remove(timerID)
    timer.Create(timerID, duration or 3, 1, function()
        if not IsValid(target) then return end

        target:SetWalkSpeed(target._SCORPIOSAdrenalineOldWalk or 200)
        target:SetRunSpeed(target._SCORPIOSAdrenalineOldRun or 400)

        target._SCORPIOSAdrenalineOldWalk = nil
        target._SCORPIOSAdrenalineOldRun = nil
    end)
end

if CLIENT then
    hook.Add("RenderScreenspaceEffects", "SCORPIOS_AdrenalineRadialBlur", function()
        if not render.DrawMercRadialBlur then return end

        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local t0 = ply:GetNWFloat("SCORPIOS_ADRENALINE_BLUR_T0", 0)
        local dur = ply:GetNWFloat("SCORPIOS_ADRENALINE_BLUR_DUR", 0)
        local fadeIn = ply:GetNWFloat("SCORPIOS_ADRENALINE_BLUR_FADEIN", 0.08)
        local fadeOut = ply:GetNWFloat("SCORPIOS_ADRENALINE_BLUR_FADEOUT", 0.2)
        local amount = ply:GetNWFloat("SCORPIOS_ADRENALINE_BLUR_AMOUNT", 0.004)

        if dur <= 0 then return end

        local now = CurTime()
        local endTime = t0 + dur
        if now >= endTime then return end

        local amt

        if now < t0 + fadeIn then
            amt = math.Clamp((now - t0) / math.max(fadeIn, 0.001), 0, 1)
        elseif now > endTime - fadeOut then
            amt = math.Clamp((endTime - now) / math.max(fadeOut, 0.001), 0, 1)
        else
            amt = 1
        end

        if amt <= 0 then return end

        local blur = amount * amt
        render.DrawMercRadialBlur(0.5, 0.5, blur)
    end)
end

SCORPIOS_Effects.glow = function(target, dur, fadeIn, fadeOut)
    if not IsValid(target) then return end
    SCORPIOS_SetPlayerGlow(target, dur or 0.3, fadeIn or 0.08, fadeOut or 0.18, 0.2, 0, 0, 0.8, 120)
end

SCORPIOS_Effects.venom = function(target, attacker, duration)
    if not SERVER then return end
    if not IsValid(target) or not target:IsPlayer() then return end
    if not target:Alive() then return end

    duration = duration or 10

    target._SCORPIOSVenomLevel = math.Clamp((target._SCORPIOSVenomLevel or 0) + 1, 1, 3)
    target._SCORPIOSVenomEnd = CurTime() + duration

    local level = target._SCORPIOSVenomLevel
    local timerID = "SCORPIOS_Venom_" .. target:EntIndex()

    timer.Remove(timerID)

    timer.Create(timerID, 1, duration, function()
        if not IsValid(target) or not target:IsPlayer() or not target:Alive() then
            timer.Remove(timerID)
            return
        end

        if CurTime() > (target._SCORPIOSVenomEnd or 0) then
            timer.Remove(timerID)
            target._SCORPIOSVenomLevel = nil
            target._SCORPIOSVenomEnd = nil
            return
        end

        local venomLevel = math.Clamp(target._SCORPIOSVenomLevel or 1, 1, 3)

        local hp = target:Health()
        local minHealth = 1
        
        if hp > minHealth then
            local safeDamage = math.min(venomLevel, hp - minHealth)
            if safeDamage > 0 then
                target:TakeDamage(safeDamage, IsValid(attacker) and attacker or target, IsValid(attacker) and attacker or target)
            end
        end

        target:SetNWFloat("SCORPIOS_VENOM_T0", CurTime())
        target:SetNWFloat("SCORPIOS_VENOM_DUR", 0.4)
        target:SetNWBool("SCORPIOS_IS_VENOM_GLOW", true)
        
        timer.Simple(0.45, function()
            if IsValid(target) then
                target:SetNWBool("SCORPIOS_IS_VENOM_GLOW", false)
            end
        end)

        SCORPIOS_SetPlayerGlow(
            target,
            0.35,
            0.05,
            0.22,
            0,
            0.15,
            0.05,
            0.85,
            140
        )
    end)
end

if CLIENT then
    local SCORPIOSHitGlowMat = Material("models/debug/debugwhite")

    hook.Add("PostDrawTranslucentRenderables", "SCORPIOS_HitGlowPlayers", function()
        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) then continue end

            local t0 = ply:GetNWFloat("SCORPIOS_HIT_GLOW_T0", 0)
            local dur = ply:GetNWFloat("SCORPIOS_HIT_GLOW_DUR", 0)
            local fadeIn = ply:GetNWFloat("SCORPIOS_HIT_GLOW_FADEIN", 0.08)
            local fadeOut = ply:GetNWFloat("SCORPIOS_HIT_GLOW_FADEOUT", 0.18)

            if dur <= 0 then continue end

            local now = CurTime()
            local endTime = t0 + dur
            if now >= endTime then continue end

            local amt

            if now < t0 + fadeIn then
                amt = math.Clamp((now - t0) / math.max(fadeIn, 0.001), 0, 1)
            elseif now > endTime - fadeOut then
                amt = math.Clamp((endTime - now) / math.max(fadeOut, 0.001), 0, 1)
            else
                amt = 1
            end

            if amt <= 0 then continue end

            local r = ply:GetNWFloat("SCORPIOS_HIT_GLOW_R", 0.2)
            local g = ply:GetNWFloat("SCORPIOS_HIT_GLOW_G", 0)
            local b = ply:GetNWFloat("SCORPIOS_HIT_GLOW_B", 0)
            local blend = ply:GetNWFloat("SCORPIOS_HIT_GLOW_BLEND", 0.8)

            render.SuppressEngineLighting(true)
            render.MaterialOverride(SCORPIOSHitGlowMat)
            render.SetColorModulation(r, g, b)
            render.SetBlend(amt * blend)

            ply:DrawModel()

            render.SetBlend(1)
            render.SetColorModulation(1, 1, 1)
            render.MaterialOverride(nil)
            render.SuppressEngineLighting(false)
        end
    end)

    hook.Add("PreDrawHalos", "SCORPIOS_HitGlowPlayersHalo", function()
        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) then continue end
            if ply:GetNWBool("SCORPIOS_IS_VENOM_GLOW", false) then continue end

            local t0 = ply:GetNWFloat("SCORPIOS_HIT_GLOW_T0", 0)
            local dur = ply:GetNWFloat("SCORPIOS_HIT_GLOW_DUR", 0)
            local fadeIn = ply:GetNWFloat("SCORPIOS_HIT_GLOW_FADEIN", 0.08)
            local fadeOut = ply:GetNWFloat("SCORPIOS_HIT_GLOW_FADEOUT", 0.18)

            if dur <= 0 then continue end

            local now = CurTime()
            local endTime = t0 + dur
            if now >= endTime then continue end

            local amt

            if now < t0 + fadeIn then
                amt = math.Clamp((now - t0) / math.max(fadeIn, 0.001), 0, 1)
            elseif now > endTime - fadeOut then
                amt = math.Clamp((endTime - now) / math.max(fadeOut, 0.001), 0, 1)
            else
                amt = 1
            end

            if amt <= 0 then continue end

            local haloAlpha = math.floor(amt * ply:GetNWFloat("SCORPIOS_HIT_GLOW_HALO", 120))
            HS2_LocalOptimizedHalo({ply}, Color(105, 0, 0, 255), 2, 2, 3, true, false)
        end
    end)

    hook.Add("PreDrawHalos", "SCORPIOS_VenomHalo", function()
        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) then continue end
    
            local t0 = ply:GetNWFloat("SCORPIOS_VENOM_T0", 0)
            local dur = ply:GetNWFloat("SCORPIOS_VENOM_DUR", 0)
    
            if dur <= 0 then continue end
    
            local now = CurTime()
            if now > t0 + dur then continue end
    
            local amt = 1 - ((now - t0) / dur)
            amt = math.Clamp(amt, 0, 1)
    
            local alpha = math.floor(amt * 140)
    
            HS2_LocalOptimizedHalo({ply}, Color(0, 55, 0, 255), 2, 2, 3, true, false)
        end
    end)

    hook.Add("RenderScreenspaceEffects", "SCORPIOS_VenomDamageGreenPulse", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local t0 = ply:GetNWFloat("SCORPIOS_VENOM_T0", 0)
        local dur = ply:GetNWFloat("SCORPIOS_VENOM_DUR", 0)

        if dur <= 0 then return end

        local now = CurTime()
        if now > t0 + dur then return end

        local frac = math.Clamp((now - t0) / dur, 0, 1)
        local pulse = math.sin(frac * math.pi)

        DrawColorModify({
            ["$pp_colour_addr"] = 0,
            ["$pp_colour_addg"] = 0.04 * pulse,
            ["$pp_colour_addb"] = 0,
            ["$pp_colour_brightness"] = -0.03 * pulse,
            ["$pp_colour_contrast"] = 1 + (0.08 * pulse),
            ["$pp_colour_colour"] = 1 - (0.15 * pulse),
            ["$pp_colour_mulr"] = 0,
            ["$pp_colour_mulg"] = 0.1 * pulse,
            ["$pp_colour_mulb"] = 0
        })
    end)
end

-- abilities

local function SCORPIOS_ShootVenomProjectile(ply, ent)
    if CLIENT then return end
    if not IsValid(ply) or not IsValid(ent) then return end

    local cfg = ent.formTable.venomProjectile or {}

    local model = cfg.model or "models/props_junk/watermelon01.mdl"
    local speed = cfg.speed or 1800
    local damage = cfg.damage or 5
    local lifetime = cfg.lifetime or 6

    local spawnOffset = cfg.spawnOffset or Vector(80, 0, 60)
    local angleOffset = cfg.angleOffset or Angle(0, 0, 0)

    local aimAng = ply:EyeAngles()
    local spawnPos =
        ply:EyePos()
        + aimAng:Forward() * spawnOffset.x
        + aimAng:Right() * spawnOffset.y
        + aimAng:Up() * spawnOffset.z

    local proj = ents.Create("prop_physics")
    if not IsValid(proj) then return end

    proj:SetModel(model)
    proj:SetModelScale(3, 0)
    proj:SetPos(spawnPos)
    proj:SetAngles(aimAng + angleOffset)
    proj:SetOwner(ply)
    proj:Spawn()
    proj:Activate()

    proj:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)
    proj:SetNWBool("SCORPIOS_VENOM_PROJECTILE", true)
    
    local startPos = ply:EyePos()
    local aimDir = ply:GetAimVector()
    
    local tr = util.TraceLine({
        start = startPos,
        endpos = startPos + aimDir * 10000,
        filter = {ply, ent, proj}
    })
    
    local targetPos = tr.HitPos
    local dir = (targetPos - proj:GetPos()):GetNormalized()
    
    local phys = proj:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:EnableGravity(cfg.gravity == true)
        phys:EnableDrag(false)
        phys:EnableCollisions(true)
        phys:SetMass(1)
        phys:SetVelocity(dir * speed)
    end

    proj:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)
    proj:SetNWBool("SCORPIOS_VENOM_PROJECTILE", true)

    local phys = proj:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:EnableGravity(cfg.gravity == true)
        local startPos = ply:EyePos()
        local aimDir = ply:GetAimVector()
        
        local tr = util.TraceLine({
            start = startPos,
            endpos = startPos + aimDir * 10000,
            filter = {ply, ent, proj}
        })
        
        local targetPos = tr.HitPos
        local dir = (targetPos - proj:GetPos()):GetNormalized()
        
        phys:SetVelocity(dir * speed)
    end

    proj:AddCallback("PhysicsCollide", function(self, data)
        if not IsValid(self) then return end

        local hit = data.HitEntity

        if IsValid(hit) and hit ~= ply and hit ~= ent then
            if hit:IsPlayer() and hit:Alive() and hit:Team() ~= TEAM_SPECTATOR then
                hit:TakeDamage(damage, ply, ent)
            
                hit._SCORPIOSVenomLevel = 1
                SCORPIOS_Effects.venom(hit, ply, 10)
            
                net.Start("SCORPIOS_QuillHitmark")
                net.Send(ply)
            elseif hit:IsNPC() or hit:IsNextBot() then
                if hit:Health() > 0 then
                    hit:TakeDamage(damage, ply, ent)
                end
            end
        end

        self:Remove()
    end)

    timer.Simple(lifetime, function()
        if IsValid(proj) then
            proj:Remove()
        end
    end)
end

local function SCORPIOS_WallTrace(ply, ent)
    local forward = ply:GetAimVector()
    forward.z = 0
    forward:Normalize()

    return util.TraceHull({
        start = ply:EyePos(),
        endpos = ply:EyePos() + forward * 140,
        mins = Vector(-14, -14, -14),
        maxs = Vector(14, 14, 14),
        filter = {ply, ent},
        mask = MASK_SOLID
    })
end

local function SCORPIOS_LatchToWall(ply, ent, tr)
    ent.SCORPIOS_Latched = true
    ent.SCORPIOS_LatchNormal = tr.HitNormal
    local desiredPos = tr.HitPos + tr.HitNormal * 28

    local safeTr = util.TraceHull({
        start = tr.HitPos + tr.HitNormal * 4,
        endpos = desiredPos,
        mins = ply:OBBMins(),
        maxs = ply:OBBMaxs(),
        filter = {ply, ent},
        mask = MASK_PLAYERSOLID
    })
    
    ent.SCORPIOS_LatchPos = safeTr.Hit and safeTr.HitPos or desiredPos

    ply:SetMoveType(MOVETYPE_NONE)
    ply:SetPos(ent.SCORPIOS_LatchPos)
    ply:SetLocalVelocity(vector_origin)

    ent:PillAnim("climbidle", true)
end

local function SCORPIOS_UnlatchFromWall(ply, ent)
    ent.SCORPIOS_Latched = false
    ent.SCORPIOS_LatchNormal = nil
    ent.SCORPIOS_LatchPos = nil

    ply:SetMoveType(MOVETYPE_WALK)
end

hook.Add("Think", "SCORPIOS_KeepWallLatch", function()
    if CLIENT then return end

    for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
        if not IsValid(ent) or not ent.formTable then continue end
        if ent.formTable.hud_id ~= "scorpios" then continue end
        if not ent.SCORPIOS_Latched then continue end

        local ply = ent:GetPillUser()
        if not IsValid(ply) then continue end

        ply:SetPos(ent.SCORPIOS_LatchPos)
        ply:SetLocalVelocity(vector_origin)
        ent:PillAnimTick("climbidle")
    end
end)

hook.Add("PlayerButtonDown", "SCORPIOS_AirJumpWallLatch", function(ply, button)
    if CLIENT then return end
    if button ~= KEY_SPACE then return end

    local ent = GetPillEnt(ply)
    if not IsValid(ent) or not ent.formTable then return end
    if ent.formTable.hud_id ~= "scorpios" then return end

    if ent.SCORPIOS_Latched then
        local normal = ent.SCORPIOS_LatchNormal or -ply:GetForward()

        SCORPIOS_UnlatchFromWall(ply, ent)

        ent:PillAnim("jump", true)
        ent:PillSound("jump", true)

        local jumpDir = normal + Vector(0, 0, 0.9)
        jumpDir:Normalize()

        ply:SetLocalVelocity(jumpDir * 800)
        return
    end

    if ply:IsOnGround() then return end

    local tr = SCORPIOS_WallTrace(ply, ent)

    if tr.Hit and not tr.HitSky and tr.HitNormal.z < 0.4 then
        SCORPIOS_LatchToWall(ply, ent, tr)
    end
end)

hook.Add("PlayerButtonDown", "Scorpios_PillHotkey1", function(ply, button)
    if button ~= KEY_1 then return end

    local ent = GetPillEnt(ply)
    if not IsValid(ent) or not ent.formTable then return end

    local ft = ent.formTable

    if ft.ScorpiosQuill then
        ft.ScorpiosQuill(ply, ent, button)
        return
    end
end)

if SERVER then
    util.AddNetworkString("SCORPIOS_QuillHitmark")
end

if CLIENT then
    local quillHitmarkMat = Material("nexus/effecthud/poison_icon")

    local hitStart = 0
    local duration = 0.25 -- how long it lasts (tweak this)

    net.Receive("SCORPIOS_QuillHitmark", function()
        hitStart = CurTime()
        surface.PlaySound("nexus/scorpios/quillhit.mp3")
    end)

    hook.Add("HUDPaint", "SCORPIOS_DrawQuillHitmark", function()
        local t = CurTime() - hitStart
        if t > duration then return end

        local frac = t / duration

        local eased = 1 - (1 - frac)^2

        local startSize = 20
        local endSize = 70
        local size = Lerp(eased, startSize, endSize)

        local alpha = 255 * (1 - frac)

        local x = ScrW() / 2
        local y = ScrH() / 2

        surface.SetMaterial(quillHitmarkMat)
        surface.SetDrawColor(255, 255, 255, alpha)
        surface.DrawTexturedRect(
            x - size / 2,
            y - size / 2,
            size,
            size
        )
    end)
end

pk_pills.register("pill_scorpios_rex",{ -- to give the PILL ITSELF an icon go into the same materials folder but instead of using the ICON folder put it inside a "pills" folder, and name it the same as your pill_

    printName="Scorpios Rex",
	
    model="models/scorpios/scorpios.mdl", -- the same name as at the top of the qc just with models/ attatched
	
	modelScale="1.1",

    hud_id = "scorpios",
	
    anims={
        default={
            idle="idle",
			run="run",
            walk="walk",
			attack="attack2",
            attackss="attackss",
			jumpscare="jumpscare",
            crouch="cidle",
            crouch_walk="cwalk",
            roar="roar",
            throw="quillthrow",
            jump="jump",
            climb="climb",
            climbidle="climbidle",
            glide="falling",
            land="recover",
        },
    },
	
    moveSpeed={
        walk=100,
        run=560,
        ducked=80,
    },
	
    sounds={
		jumpscare="nexus/scorpios/scorpiosjumpscare.mp3",
        attack=pk_pills.helpers.makeList("nexus/scorpios/attack#.mp3",3),
        rclick="your/sound/path.wav",
        roars=pk_pills.helpers.makeList("nexus/scorpios/roar#.mp3",2),
        roar="nexus/scorpios/scorpiosroarfr.mp3",
        throw=pk_pills.helpers.makeList("nexus/scorpios/throw#.mp3",3),
        hit=pk_pills.helpers.makeList("nexus/scorpios/hit-0#.mp3",3),
        jump=pk_pills.helpers.makeList("nexus/scorpios/attack#.mp3",3),
        quillhit="nexus/scorpios/quillhit.mp3",
    },
	

    type="ply",
    muteSteps=true,

    ThirdPersonBone = {
        'def_c_head_joint',
        -60,
        30,
        0,
    },

    camera = {
        dist = 120,
        fov = nil,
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

    ScorpiosThermalVision = function(ply, ent, button)
        if CLIENT then return end
        if button ~= KEY_N then return end
        if not IsValid(ply) or not IsValid(ent) then return end

        ent._SCORPIOS_TV_LAST = ent._SCORPIOS_TV_LAST or 0
        if CurTime() - ent._SCORPIOS_TV_LAST < 0.2 then return end
        ent._SCORPIOS_TV_LAST = CurTime()
    
        local on = ent:GetNWBool("SCORPIOS_TV_ON", false)
    
        ThermalVisionToggle(ent, "SCORPIOS", 0.12, 0.35)
    end,

    venomProjectile = {
        model = "models/scorpios/quill/quill.mdl",
        speed = 3500,
        damage = 2,
        lifetime = 6,
    
        spawnOffset = Vector(40, 80, -20),
        angleOffset = Angle(90, 0, 0),
    
        gravity = false,
    
        burstCount = 7,
        burstDelay = 0.12
    },

    ScorpiosQuill = function(ply, ent, button)
        if CLIENT then return end
        if button ~= KEY_1 then return end
        if not IsValid(ply) or not IsValid(ent) then return end
    
        if CLIENT then return end
        if not IsValid(ply) or not IsValid(ent) then return end
        if ent.SCORPIOS_Latched then return end
        if ent.SCORPIOS_Reloading then return end
        ent.ScorpiosThornCD = ent.ScorpiosThornCD or 0

        if ent.ScorpiosThornCD > CurTime() then return end
    
        ent.SCORPIOS_Reloading = true
    
        ent:PillSound("throw", true)

        timer.Simple(0.3, function()
            if not IsValid(ply) or not IsValid(ent) then return end
            ent:PillAnim("throw", true)
        end)
    
        timer.Simple(0.8, function()
            if not IsValid(ply) or not IsValid(ent) then return end
            

            local cfg = ent.formTable.venomProjectile or {}
            local burstCount = cfg.burstCount or 1
            local burstDelay = cfg.burstDelay or 0.12

            for i = 1, burstCount do
                timer.Simple((i - 1) * burstDelay, function()
                    if not IsValid(ply) or not IsValid(ent) then return end
                    SCORPIOS_ShootVenomProjectile(ply, ent)
                end)
            end

            ent.ScorpiosThornCD = CurTime() + 20

            if SERVER then
                net.Start("INDOMINUS_StartCooldown")
                    net.WriteString("scorpios_thorn")
                    net.WriteFloat(20)
                net.Send(ply)
            end
        end)
        timer.Simple(1.2, function()
            ent.SCORPIOS_Reloading = false
        end)

    end,
	
    --Left Click Attack Function
    
    attack = {
        mode = "trigger",
        func = function(ply, ent)
            if ent.SCORPIOS_Latched then return end
            if ent.SCORPIOS_Reloading then return end
            if not IsValid(ply) or not IsValid(ent) then return end
            local entity
    
            local speed = ent:GetVelocity():Length()
            local fastSwing = speed > 70
            local dmg = 25
    
            local oldWalk = ply:GetWalkSpeed()
    
            ent:PillSound("attack")
    
            if fastSwing then
                ent:PillAnim("attack", true)
                ply:SetWalkSpeed(400)
            else
                ent:PillAnim("attackss", true)
            end
    
            SCORPIOS_StartM1Glow(ent, 0.3, 0.08, 0.18)
    
            timer.Simple(0.18, function()
                if not IsValid(ply) or not IsValid(ent) then return end
            
                local forward = ply:GetAimVector()
                forward.z = 0
                forward:Normalize()
                
                local center = ply:EyePos() + forward * 160 -- closer to you
                
                local radius = 140 -- bigger hitbox
                
                local entity
                

                
                for _, v in ipairs(ents.FindInSphere(center, radius)) do
                    if not IsValid(v) or v == ply or v == ent then continue end
                
                    if (v:IsPlayer() and HS2_PillVictimOK(v, ply)) 
                    or ((v:IsNPC() or v:IsNextBot()) and v:Health() > 0) then
                
                        local tr = util.TraceLine({
                            start = ply:EyePos(),
                            endpos = v:EyePos(),
                            filter = {ply, ent},
                            mask = MASK_VISIBLE
                        })
                
                        if not tr.Hit then
                            entity = v
                            break
                        end
                    end
                end
            
                local v = entity
                if not IsValid(v) then return end
                if not (v:IsPlayer() or v:IsNPC()) then return end
                if v:Health() <= 0 then return end
            
                ent:PillSound("hit")
            
                SCORPIOS_Effects.glow(v, 0.3, 0.08, 0.18)
                SCORPIOS_Effects.hitpulse(v, 0.3, 0.03, 0.16, 2)
            
                if v:IsPlayer() then
                    if v:Health() <= dmg * 2 then
                        if v:Health() > dmg then
                            SCORPIOS_Effects.adrenaline(v, 600, 3, 0.06, 0.08, 0.2)
                        end
                    end
                end
            
                if v:Health() <= dmg then
                    local victim = v
                    local pill = ent:GetPuppet()
                
                    if not IsValid(victim) or not IsValid(pill) then return end
                
                    local rag
                    local followHook
                    local killDuration = 3.4
                    local killTime = 2.6
                    local startTime = CurTime()
                    local killPos = pill:GetPos() + pill:GetForward() * 62 + pill:GetUp() * 8
                    local killAng = Angle(0, pill:GetAngles().y + 180, 0)
                    
                    victim:SetPos(killPos)
                    victim:SetEyeAngles((pill:GetPos() - killPos):Angle())
                
                    if victim:IsPlayer() then
                        victim:Freeze(true)
                        victim:AddFlags(FL_NOTARGET)
                        victim:DrawViewModel(false)
                        victim:SetActiveWeapon(nil)
                
                        net.Start("hybridsjw_jumpscare_gen")
                        net.WriteEntity(pill)
                        net.WriteBool(true)
                        net.WriteString("camera")
                        net.Send(victim)
                
                        net.Start("hybridsjw_pilljumpscare_gen")
                        net.WriteEntity(pill)
                        net.WriteBool(true)
                        net.WriteString("pillcamera")
                        net.Send(ply)

                
                        rag = ents.Create("prop_ragdoll")
                        if IsValid(rag) then
                            rag:SetModel(victim:GetModel())
                            rag:SetPos(victim:GetPos())
                            rag:SetAngles(victim:GetAngles())
                            rag:Spawn()
                
                            rag:SetCollisionGroup(COLLISION_GROUP_NONE)
                
                            rag:SetSkin(victim:GetSkin() or 0)
                            for i = 0, victim:GetNumBodyGroups() - 1 do
                                rag:SetBodygroup(i, victim:GetBodygroup(i))
                            end
                
                            rag:SetColor(victim:GetColor())
                            rag:SetMaterial(victim:GetMaterial() or "")
                
                            victim:SetNoDraw(true)
                            victim:DrawShadow(false)
                            victim:SetNotSolid(true)
                            victim:SetMoveType(MOVETYPE_NONE)
                            victim:Freeze(true)
                
                            local grabBone = pill:LookupBone("def_c_tongue1_joint")
                            if not grabBone then
                                grabBone = pill:LookupBone("def_c_tongue1_joint")
                            end
                
                            local POS_OFFSET = Vector(0, 0, 0)
                            local ANG_OFFSET = Angle(0, 0, 0)
                
                            followHook = "scorpios_kill_follow_" .. ent:EntIndex()
                
                            hook.Add("Think", followHook, function()
                                if not IsValid(ent) or not IsValid(rag) or not IsValid(pill) or not IsValid(victim) then
                                    hook.Remove("Think", followHook)
                                    return
                                end
                
                                if CurTime() - startTime >= killDuration then
                                    hook.Remove("Think", followHook)
                                    return
                                end
                
                                local bonePos, boneAng
                
                                if grabBone then
                                    bonePos, boneAng = pill:GetBonePosition(grabBone)
                                end
                
                                if not bonePos or bonePos == vector_origin then
                                    bonePos = pill:GetPos() + pill:GetForward() * 60 + pill:GetUp() * 45
                                    boneAng = pill:GetAngles()
                                end
                
                                local finalPos =
                                    bonePos
                                    + boneAng:Forward() * POS_OFFSET.x
                                    + boneAng:Right() * POS_OFFSET.y
                                    + boneAng:Up() * POS_OFFSET.z
                
                                local finalAng = boneAng + ANG_OFFSET
                
                                local anchorPhys
                
                                for i = 0, rag:GetPhysicsObjectCount() - 1 do
                                    local phys = rag:GetPhysicsObjectNum(i)
                                    if IsValid(phys) then
                                        local physBone = rag:TranslatePhysBoneToBone(i)
                                        local name = string.lower(rag:GetBoneName(physBone) or "")
                
                                        if string.find(name, "head") or string.find(name, "spine") or string.find(name, "pelvis") then
                                            anchorPhys = phys
                                            break
                                        end
                                    end
                                end
                
                                anchorPhys = anchorPhys or rag:GetPhysicsObject()
                
                                if IsValid(anchorPhys) then
                                    anchorPhys:SetPos(finalPos)
                                    anchorPhys:SetAngles(finalAng)
                                    anchorPhys:SetVelocityInstantaneous(vector_origin)
                                    anchorPhys:Wake()
                                end
                
                                for i = 0, rag:GetPhysicsObjectCount() - 1 do
                                    local phys = rag:GetPhysicsObjectNum(i)
                                    if IsValid(phys) then
                                        phys:Wake()
                                    end
                                end
                            end)
                        end
                    else
                        victim:NextThink(CurTime() + 1e9)
                    end
                
                    victim:SetPos(pill:GetPos() + pill:GetForward() * 62)
                
                    ply:Freeze(true)
                    ply:ConCommand("pk_pill_cl_thirdperson 0")
                
                    ent:SetNWBool("SCORPIOS_MIDKILL", true)
                
                    ent:PillAnim("jumpscare")
                    ent:PillSound("jumpscare")
                
                    timer.Simple(0.3, function()
                        if IsValid(victim) then
                            victim:SetNWBool("isPlayingDeathAnim", true)
                        end
                    end)
                
                    timer.Simple(1.25, function()
                        if not IsValid(rag) then return end
                
                        local effectPos = rag:GetPos()
                
                        for i = 1, 6 do
                            local ed = EffectData()
                            ed:SetOrigin(effectPos + VectorRand() * 18)
                            ed:SetNormal((VectorRand() + Vector(0, 0, 1)):GetNormalized())
                            ed:SetScale(25.5)
                            ed:SetRadius(50)
                            ed:SetMagnitude(50)
                            util.Effect("BloodImpact", ed, true, true)
                        end
                
                        local ed2 = EffectData()
                        ed2:SetOrigin(effectPos + Vector(0, 0, 25))
                        ed2:SetScale(8)
                        ed2:SetRadius(60)
                        ed2:SetMagnitude(80)
                        util.Effect("BloodImpact", ed2, true, true)
                    end)

                    timer.Simple(2.6, function()
                        if not IsValid(rag) then return end
                    
                        local effectPos = rag:GetPos()
                    
                        for i = 1, 10 do
                            local ed = EffectData()
                            ed:SetOrigin(effectPos + VectorRand() * 22)
                            ed:SetNormal((VectorRand() + Vector(0, 0, 1)):GetNormalized())
                            ed:SetScale(30)
                            ed:SetRadius(60)
                            ed:SetMagnitude(80)
                            util.Effect("BloodImpact", ed, true, true)
                        end
                    end)
                
                    timer.Simple(killTime, function()
                        if not IsValid(victim) or not IsValid(ent) then return end

                        if followHook then
                            hook.Remove("Think", followHook)
                        end
                    
                        if IsValid(rag) then
                            rag:Remove()
                        end
                
                        if victim:IsPlayer() then
                            victim:Kill(ply)
                
                            net.Start("hybridsjw_jumpscare_gen")
                            net.WriteEntity(pill)
                            net.WriteBool(false)
                            net.WriteString("")
                            net.Send(victim)
                
                            victim:RemoveFlags(FL_NOTARGET)
                            victim:Freeze(false)
                            victim:DrawViewModel(true)
                            victim:SetNoDraw(false)
                            victim:DrawShadow(true)
                            victim:SetNotSolid(false)
                            victim:SetMoveType(MOVETYPE_WALK)
                        else
                            victim:NextThink(CurTime())
                            victim:TakeDamage(1e9, ply)
                        end
                    end)
                
                    timer.Simple(killDuration, function()
                        if followHook then
                            hook.Remove("Think", followHook)
                        end
                
                        if IsValid(rag) then
                            rag:Remove()
                        end
                
                        ent:SetNWBool("SCORPIOS_MIDKILL", false)
                
                        if IsValid(ply) then
                            ply:Freeze(false)
                
                            net.Start("hybridsjw_pilljumpscare_gen")
                            net.WriteEntity(pill)
                            net.WriteBool(false)
                            net.WriteString("")
                            net.Send(ply)
                
                            ply:ConCommand("pk_pill_cl_thirdperson 1")
                        end
                    end)
                
                    return
                end
            
                debugoverlay.Box(v:WorldSpaceCenter(), Vector(-6, -6, -6), Vector(6, 6, 6), 0.3, Color(0, 255, 0, 120))
            
                v:TakeDamage(dmg, ply)
                SCORPIOS_Effects.venom(v, ply, 10)
            end)
    
            if fastSwing then
                timer.Simple(0.35, function()
                    if not IsValid(ply) then return end
                    ply:SetWalkSpeed(oldWalk)
                end)
            end
        end

    },
	
    --Right Click Attack Function
	attack2={
		mode="tick",
		func=function(ply,ent)
			local start= ply:GetPos()+Vector(0,0,10)
			local dir= ply:GetAimVector()
			dir.z= 0
			dir:Normalize()

			local tracedata = {}
			tracedata.start = start
			tracedata.endpos = start+dir*20
			tracedata.filter = ply
			tracedata.mins = Vector(-8,-8,-8)
			tracedata.maxs = Vector(8,8,8)

			if util.TraceHull(tracedata).Hit then
				if ply:IsOnGround() then
					ply:SetVelocity(Vector(0,0,150))
					ent:PillAnim("climb")
				end
				ply:SetLocalVelocity(Vector(0,0,100))
				ent:PillAnimTick("climb")
			end
		end
	},


noragdoll=true,
	
	-- R click function
    reload = function(ply, ent)
        ply:Freeze(true)
        ent:PillSound("roar")
        ent:PillAnim("roar")
        timer.Simple(4, function()
            ply:Freeze(false)
        end)
    end,
	
    
    flashlight=function(ply,ent)
        
    end,
	
	-- Jump Attack Spacebar Function 
    jump = function(ply, ent)
    
        if ent.SCORPIOS_Latched then
            SCORPIOS_UnlatchFromWall(ply, ent)

            ent:PillAnim("jump", true)
            ent:PillSound("jump", true)
            
            local forward = ply:GetAimVector()
            forward.z = 0
            forward:Normalize()
            
            local launchVel = forward * 750 + Vector(0, 0, 550)
        
            timer.Simple(0, function()
                if not IsValid(ply) then return end
                ply:SetLocalVelocity(launchVel)
            end)
        
            return
        end
    
        local groundTrace = util.TraceLine({
            start = ply:GetPos(),
            endpos = ply:GetPos() - Vector(0, 0, 12),
            filter = {ply, ent},
            mask = MASK_SOLID
        })
        
        if groundTrace.Hit or ply:IsOnGround() then
            ent:PillAnim("jump", true)
            ent:PillSound("jump", true)
            local forward = ply:GetAimVector()
            forward.z = 0
            forward:Normalize()
        
            ply:SetVelocity(forward * 1 + Vector(0, 0, 450))
            return
        end
    
        local tr = SCORPIOS_WallTrace(ply, ent)
    
        if tr.Hit and not tr.HitSky and tr.HitNormal.z < 0.4 then
            SCORPIOS_LatchToWall(ply, ent, tr)
        end
    end,
})

-- INDORATPOR
-- ==============================================================================================
-- ==============================================================================================

local function GetPillEnt(ply)
    if not IsValid(ply) then return nil end
    if pk_pills and pk_pills.getMappedEnt then
        local e = pk_pills.getMappedEnt(ply)
        if IsValid(e) then return e end
    end
    if IsValid(ply.pk_pill_ent) then return ply.pk_pill_ent end
end

hook.Add("PlayerFootstep", "indoraptor_MuteSteps_PlayerFootstep", function(ply)
    local ent = GetPillEnt(ply)
    if not IsValid(ent) or not ent.formTable then return end
    if ent.formTable.muteSteps == true then
        return true
    end
end)

hook.Add("EntityEmitSound", "indoraptor_MuteSteps_EmitSound", function(t)
    local e = t.Entity
    if not IsValid(e) then return end

    local ply = nil
    if e:IsPlayer() then
        ply = e
    else
        local parent = e.GetParent and e:GetParent() or nil
        if IsValid(parent) and parent:IsPlayer() then
            ply = parent
        end
    end
    if not IsValid(ply) then return end

    local pillEnt = GetPillEnt(ply)
    if not IsValid(pillEnt) or not pillEnt.formTable or pillEnt.formTable.muteSteps ~= true then return end

    local s = t.SoundName or ""
    if s == "" then return end

    if string.find(s, "player/footsteps/", 1, true) then
        return false
    end
end)

hook.Add("OnEntityCreated", "indoraptort_initialize_gem_2", function(ent)
    timer.Simple(0.01, function()
        if !IsValid(ent) then return end
        if ent:GetClass() ~= "pill_ent_costume" then return end


        if ent.formTable then
            local PuppetEntity = ent:GetPuppet()
            local entityply = ent:GetPillUser()


            if ent.formTable.indoraptor_initialize then
                ent.formTable:indoraptor_initialize(entityply, ent, PuppetEntity)
                local hookID = "DisableFootstepID_OM:" .. ent:EntIndex()

                hook.Add("PlayerFootstep", hookID, function(ply, pos, foot, sound, volume, filter)
                    if not IsValid(ent) then
                        hook.Remove("PlayerFootstep", hookID)
                        return
                    end
                
                    local owner = ent:GetPillUser()
                    if IsValid(owner) and ply == owner then
                        return true
                    end
                end)
                
                if SERVER then
                    ent:CallOnRemove("RemoveHook_OM" .. ent:EntIndex(), function()
                        hook.Remove("PlayerFootstep", hookID)
                    end)
                end

                local self = ent
                ent.Think = function()
                    local ply = self:GetPillUser()
                    local puppet = self:GetPuppet()
                    if not IsValid(puppet) or not IsValid(ply) then return end
                    local vel = ply:GetVelocity():Length()

                    if SERVER then
                        --Anims
                        local anims = table.Copy(self.formTable.anims.default or {})
                        table.Merge(anims, (IsValid(ply:GetActiveWeapon()) and self.formTable.anims[ply:GetActiveWeapon():GetHoldType()]) or (self.forceAnimSet and self.formTable.anims[self.forceAnimSet]) or {})
                        local anim
                        --local useSeqVel=true
                        local overrideRate

                        if (not self.anim or not anims[self.anim]) then
                            self.animFreeze = nil
                            self.animStart = nil
                        end

                        if self.animFreeze and not self.plyFrozen then
                            ply:SetWalkSpeed(ply:GetWalkSpeed() / 2)
                            ply:SetRunSpeed(ply:GetWalkSpeed() / 2)
                            self.plyFrozen = true
                        elseif not self.animFreeze and self.plyFrozen then
                            local speed = self.formTable.moveSpeed or {}
                            ply:SetWalkSpeed(speed.walk or 200)
                            ply:SetRunSpeed(speed.run or speed.walk or 500)
                            self.plyFrozen = nil
                        end

                        if self.anim and anims[self.anim] then
                            anim = anims[self.anim]
                            overrideRate = anims[self.anim .. "_rate"] or 1
                            local cycle = puppet:GetCycle()

                            if not self.animStart then
                                if cycle == 1 or (self.animCycle and self.animCycle > cycle) or (string.lower(anim) ~= string.lower(puppet:GetSequenceName(puppet:GetSequence()))) then
                                    self.anim = nil
                                    self.animCycle = nil

                                    if self.animFreeze then
                                        self.animFreeze = nil
                                    end
                                elseif self.animCycle then
                                    self.animCycle = cycle
                                end
                            end
                        elseif self.tickAnim and anims[self.tickAnim] then
                            anim = anims[self.tickAnim]
                            overrideRate = anims[self.tickAnim .. "_rate"] or 1
                            self.tickAnim = nil
                        elseif self.burrowed then
                            anim = anims["burrow_loop"]
                        elseif ply:WaterLevel() > 2 then
                            anim = anims["swim"] or anims["glide"] or anims["idle"]
                        elseif ply:IsOnGround() then
                            if ply:Crouching() or ply:KeyDown(IN_DUCK) then
                                if vel > ply:GetCrouchedWalkSpeed() / 4 then
                                    anim = anims["crouch_walk"] or anims["crouch"] or anims["walk"] or anims["idle"]
                                else
                                    anim = anims["crouch"] or anims["idle"]
                                end
                            else
                                if vel > (ply:GetWalkSpeed() + ply:GetRunSpeed()) / 2 then
                                    anim = anims["run"] or anims["walk"] or anims["idle"]
                                elseif vel > ply:GetWalkSpeed() / 4 then
                                    anim = anims["walk"] or anims["idle"]
                                else
                                    anim = anims["idle"]
                                end
                            end
                        else
                            anim = anims["glide"] or anims["idle"]
                        end

                        if anim == anims["idle"] or anim == anims["crouch"] then
                            overrideRate = 1
                        end

                        if (anim and puppet:GetSequence() ~= puppet:LookupSequence(anim)) or self.animStart or (self.formTable.autoRestartAnims and puppet:GetCycle() == 1) then
                            puppet:ResetSequence(puppet:LookupSequence(anim))
                            puppet:SetCycle(0)
                            self.animCycle = 0
                        end

                        self.animStart = nil
                        local seq_vel = puppet:GetSequenceGroundSpeed(puppet:GetSequence())

                        --if true then
                        if self.formTable.movePoseMode ~= "xy" and self.formTable.movePoseMode ~= "xy-bot" and not overrideRate then
                            local rate = overrideRate or vel / seq_vel

                            --goofy limitation (floods console with errors if above 12!)
                            if rate > 12 then
                                rate = 12
                            end

                            puppet:SetPlaybackRate(rate)
                        else
                            --puppet:SetPlaybackRate(1)
                        end

                        --print(puppet:GetCycle())
                        if self.formTable.movePoseMode then
                            --
                            if self.formTable.movePoseMode == "yaw" then
                                local move_dir = puppet:WorldToLocalAngles(ply:GetVelocity():Angle())
                                puppet:SetPoseParameter("move_yaw", move_dir.y)
                            elseif self.formTable.movePoseMode == "xy" then
                                if not overrideRate then
                                    local localvel = ply:WorldToLocal(ply:GetPos() + ply:GetVelocity())
                                    local maxdim = math.Max(math.abs(localvel.x), math.abs(localvel.y))
                                    local clampedvel = maxdim == 0 and Vector(0, 0, 0) or localvel / maxdim
                                    puppet:SetPoseParameter("move_x", clampedvel.x)
                                    puppet:SetPoseParameter("move_y", -clampedvel.y)
                                    seq_vel = puppet:GetSequenceGroundSpeed(puppet:GetSequence())

                                    if seq_vel ~= 0 then
                                        puppet:SetPoseParameter("move_x", math.Clamp(localvel.x / seq_vel, -.99, .99))
                                        puppet:SetPoseParameter("move_y", math.Clamp(-localvel.y / seq_vel, -.99, .99))
                                    end
                                    --print(puppet:GetPlaybackRate())
                                else
                                    puppet:SetPoseParameter("move_x", 0)
                                    puppet:SetPoseParameter("move_y", 0)
                                end
                            elseif self.formTable.movePoseMode == "xy-bot" then
                                if not overrideRate then
                                    local localvel = ply:WorldToLocal(ply:GetPos() + ply:GetVelocity())
                                    local maxdim = math.Max(math.abs(localvel.x), math.abs(localvel.y))
                                    local clampedvel = maxdim == 0 and Vector(0, 0, 0) or localvel / maxdim
                                    local move_dir = puppet:WorldToLocalAngles(ply:GetVelocity():Angle())
                                    puppet:SetPoseParameter("move_x", clampedvel.x)
                                    puppet:SetPoseParameter("move_y", -clampedvel.y)
                                    puppet:SetPoseParameter("move_yaw", move_dir.y)
                                    puppet:SetPoseParameter("move_scale", 1)
                                    seq_vel = puppet:GetSequenceGroundSpeed(puppet:GetSequence())

                                    if seq_vel ~= 0 then
                                        puppet:SetPoseParameter("move_x", math.Clamp(localvel.x / seq_vel, -.99, .99))
                                        puppet:SetPoseParameter("move_y", math.Clamp(-localvel.y / seq_vel, -.99, .99))
                                        puppet:SetPoseParameter("move_scale", math.Clamp(localvel:Length() / seq_vel, -.99, .99))
                                    end
                                    --print(puppet:GetPlaybackRate())
                                else
                                    puppet:SetPoseParameter("move_x", 0)
                                    puppet:SetPoseParameter("move_y", 0)
                                    puppet:SetPoseParameter("move_yaw", 0)
                                    puppet:SetPoseParameter("move_scale", 0)
                                end
                            end
                        end

                        --Aimage
                        if self.formTable.aim then
                            if self.formTable.aim.xPose then
                                local yaw = math.AngleDifference(ply:EyeAngles().y, self:GetAngles().y)

                                if self.formTable.aim.xInvert then
                                    yaw = -yaw
                                end

                                puppet:SetPoseParameter(self.formTable.aim.xPose, yaw)
                            end

                            if self.formTable.aim.yPose then
                                local pitch = math.AngleDifference(ply:EyeAngles().p, self:GetAngles().p)

                                if self.formTable.aim.yInvert then
                                    pitch = -pitch
                                end

                                puppet:SetPoseParameter(self.formTable.aim.yPose, pitch)
                            end
                        end

                        --gliding and landing
                        if not ply:IsOnGround() and ply:WaterLevel() == 0 and self.formTable.glideThink then
                            self.formTable.glideThink(ply, self)
                        end

                        if not ply:IsOnGround() and not self.touchingWater and ply:WaterLevel() > 0 and self.formTable.land then
                            self.formTable.land(ply, self)
                        end

                        --water death
                        self.touchingWater = ply:WaterLevel() > 1

                        if (self.formTable.damageFromWater and self.touchingWater) then
                            if self.formTable.damageFromWater == -1 then
                                --self:PillDie()
                                ply:Kill()
                            else
                                ply:TakeDamage(self.formTable.damageFromWater)
                                --TODO APPLY DAMAGE
                            end
                        end

                        --tick attack
                        if ply:KeyDown(IN_ATTACK) and self.formTable.attack and self.formTable.attack.mode == "tick" then
                            self.formTable.attack.func(ply, self, self.formTable.attack)
                        end

                        if ply:KeyDown(IN_ATTACK2) and self.formTable.attack2 and self.formTable.attack2.mode == "tick" then
                            self.formTable.attack2.func(ply, self, self.formTable.attack2)
                        end

                        --auto attack
                        if ply:KeyDown(IN_ATTACK) and self.formTable.attack and self.formTable.attack.mode == "auto" then
                            if not self.formTable.aim then
                                self:PillLoopSound("attack")
                            else
                                self:PillLoopStop("attack")
                            end

                            if (not self.lastAttack or (self.formTable.attack.interval or self.formTable.attack.delay) < CurTime() - self.lastAttack) then
                                self.formTable.attack.func(ply, self, self.formTable.attack)
                                self.lastAttack = CurTime()
                            end
                        else
                            self:PillLoopStop("attack")
                        end

                        if ply:KeyDown(IN_ATTACK2) and self.formTable.attack2 and self.formTable.attack2.mode == "auto" then
                            if not self.formTable.aim then
                                self:PillLoopSound("attack2")
                            else
                                self:PillLoopStop("attack2")
                            end

                            if not self.lastAttack2 or (self.formTable.attack2.interval or self.formTable.attack2.delay) < CurTime() - self.lastAttack2 then
                                self.formTable.attack2.func(ply, self, self.formTable.attack2)
                                self.lastAttack2 = CurTime()
                            end
                        else
                            self:PillLoopStop("attack2")
                        end

                        --charge
                        if self:GetChargeTime() ~= 0 then
                            if ply:OnGround() then
                                local charge = self.formTable.charge
                                local angs = ply:EyeAngles()
                                self:PillAnimTick("charge_loop")
                                local hit_ent = ply:TraceHullAttack(ply:EyePos(), ply:EyePos() + angs:Forward() * 100, Vector(-20, -20, -20), Vector(20, 20, 20), charge.dmg, DMG_CRUSH, 1, true)

                                if IsValid(hit_ent) then
                                    self:PillAnim("charge_hit", true)
                                    --self:PillGesture("charge_hit")
                                    self:PillSound("charge_hit")
                                    self:SetChargeTime(0)
                                    self:PillLoopStop("charge")
                                end
                            else
                                self:SetChargeTime(0)
                                self:PillLoopStop("charge")
                            end
                        end

                        --Cloak
                        if self.formTable.cloak then
                            local cloak = self.formTable.cloak

                            if self.iscloaked then
                                local cloakamt = self:GetCloakLeft()

                                if cloakamt ~= -1 then
                                    cloakamt = cloakamt - FrameTime()

                                    if cloakamt < 0 then
                                        cloakamt = 0
                                        self:ToggleCloak()
                                    end

                                    self:SetCloakLeft(cloakamt)
                                end
                            else
                                local cloakamt = self:GetCloakLeft()

                                if cloakmt ~= -1 and cloakamt < cloak.max then
                                    cloakamt = cloakamt + FrameTime() * cloak.rechargeRate

                                    if cloakamt > cloak.max then
                                        cloakamt = cloak.max
                                    end

                                    self:SetCloakLeft(cloakamt)
                                end
                            end

                            local color = self:GetPuppet():GetColor()

                            if self.iscloaked then
                                if color.a > 0 then
                                    color.a = color.a - 5
                                    self:GetPuppet():SetColor(color)
                                end
                            else
                                if color.a < 255 then
                                    color.a = color.a + 5
                                    self:GetPuppet():SetColor(color)
                                end
                            end

                            --PrintTable(color)
                            if IsValid(self.wepmdl) and self.wepmdl:GetColor().a ~= color.a then
                                self.wepmdl:SetColor(color)
                            end
                        end

                        --if !IsValid(ply) then self:NextThink(CurTime()) return true end
                        --wepon-no longer SO hackey
                        if not self.formTable.hideWeapons then
                            local realWep = self:GetPillUser():GetActiveWeapon()

                            --&&self:GetPillUser()!=ply or pk_pills.var_thirdperson:GetBool()) then
                            if IsValid(realWep) and realWep:GetModel() ~= "" then
                                --hiding the real thing [BROKEN]
                                --[[if realWep:GetRenderMode()!=RENDERMODE_NONE then
                                    realWep:SetRenderMode(RENDERMODE_NONE)
                                end]]
                                if realWep.pill_attachment then
                                    if IsValid(self.wepmdl) then
                                        self.wepmdl:Remove()
                                    end

                                    self.wepmdl = ents.Create("pill_attachment_wep")
                                    self.wepmdl:SetParent(self:GetPuppet())
                                    self.wepmdl:SetModel(realWep:GetModel())
                                    self.wepmdl.attachment = realWep.pill_attachment
                                    self.wepmdl:Spawn()

                                    if realWep.pill_offset then
                                        self.wepmdl:SetWepOffset(realWep.pill_offset)
                                    end

                                    if realWep.pill_angle then
                                        self.wepmdl:SetWepAng(realWep.pill_angle)
                                    end

                                    realWep.pill_proxy = self.wepmdl
                                elseif not IsValid(self.wepmdl) then
                                    self.wepmdl = ents.Create("pill_attachment_wep")
                                    self.wepmdl:SetParent(self:GetPuppet())
                                    self.wepmdl:SetModel(realWep:GetModel())
                                    self.wepmdl:Spawn()
                                    realWep.pill_proxy = self.wepmdl
                                elseif self.wepmdl:GetModel() ~= realWep:GetModel() then
                                    self.wepmdl:SetModel(realWep:GetModel())
                                end
                            elseif IsValid(self.wepmdl) then
                                self.wepmdl:Remove()
                            end
                        end
                    else
                        self:SetNWBool('clientsideshould', not pk_pills.convars.cl_thirdperson:GetBool())

                        if self:GetPillUser() == LocalPlayer() then
                            puppet:SetNoDraw(pk_pills.convars.cl_thirdperson:GetBool())
                        end

                        local realWep = self:GetPillUser():GetActiveWeapon()

                        if IsValid(realWep) and realWep:GetModel() ~= "" and not realWep:GetNoDraw() then
                            realWep:SetNoDraw(true)
                        end
                    end

                    --Align pos and angles with player
                    if SERVER then
                        puppet:SetPos(ply:GetPos())
                        self:SetAngles(ply:GetAngles())
                    else
                        puppet:SetRenderOrigin(ply:GetPos())
                    end

                    if vel > 0 or math.abs(math.AngleDifference(puppet:GetAngles().y, ply:EyeAngles().y)) > 350 or self:GetNWBool('clientsideshould') then
                        local angs = ply:EyeAngles()
                        angs.p = 0

                        if SERVER then
                            puppet:SetAngles(angs)
                        else
                            --puppet:SetAngles(angs)
                            puppet:SetRenderAngles(angs)
                        end
                    end

                    self:NextThink(CurTime())

                    return true
                end


            else
            end
        end

        if ent.formTable.HandleAnimEvent_g_rac then
            print(1)
            local PuppetEntity = ent:GetPuppet()
            local entityply = ent:GetPillUser()

            if IsValid(PuppetEntity) then
                print(2)
                function PuppetEntity:AcceptInput(inputName, activator, caller, data)
                    ent.formTable.HandleAnimEvent_g_rac(entityply, ent, inputName)
                    return true
                end
            end
        end
    end)
end)

hook.Add("PostDrawOpaqueRenderables", "Indo_DrawLocalPillPuppet_FirstPerson", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local ent = pk_pills.getMappedEnt(ply)
    if not IsValid(ent) then return end
    if pk_pills.convars.cl_thirdperson:GetBool() then return end

    local puppet = ent.GetPuppet and ent:GetPuppet() or nil
    if not IsValid(puppet) then return end

    puppet:SetNoDraw(true)

    local eyeAng = ply:EyeAngles()
    local yawAng = Angle(0, eyeAng.y, 0)

    local pos = ply:EyePos()
        + yawAng:Forward() * -10
        + yawAng:Right() * 0
        + Vector(0, 0, -75)

    puppet:SetRenderOrigin(pos)
    puppet:SetRenderAngles(yawAng)

    puppet:SetupBones()
    puppet:DrawModel()
end)

hook.Add("Think", "TrackPillCostumes_indoraptor", function()
    for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
        if !IsValid(ent) then continue end
        local ply = ent:GetPillUser()
        local puppet = ent:GetPuppet()

        if not IsValid(puppet) or not IsValid(ply) then continue end

        if ent.formTable.think_n_indoraptor then
            ent.formTable.think_n_indoraptor(ply, ent)
        end
    end
end)



if SERVER then
    AddCSLuaFile()
    util.AddNetworkString('indoraptor_jumpscare_gen')
    util.AddNetworkString('indoraptor_pilljumpscare_gen')
else

    hook.Add("InitPostEntity", "indoraptor_Init_CalcView", function()
        hook.Remove("CalcView", "indoraptorjw_calcview")

        hook.Add("CalcView", "indoraptorjw_calcview", function(ply, pos, ang, fov)
            local ent = pk_pills and pk_pills.getMappedEnt and pk_pills.getMappedEnt(ply)
            if not IsValid(ent) then return end

            local hud = ent.formTable and ent.formTable.hud_id
            if hud ~= "indominus_rex" and hud ~= "scorpios" and hud ~= "INDORAPTOR" then
                return
            end
        

        if IsValid(ent) and ply:GetViewEntity() == ply then
            local startpos

            if ent.formTable.type == "phys" then
                startpos = ent:LocalToWorld(ent.formTable.camera and ent.formTable.camera.offset or Vector(0, 0, 0))
            else
                startpos = pos
            end

            if pk_pills.convars.cl_thirdperson:GetBool() then

                if ent.formTable.ThirdPersonBone then

                    if IsValid(ent:GetPuppet()) then
                        local bonename = ent.formTable.ThirdPersonBone[1]
                        local boneID = ent:GetPuppet():LookupBone(bonename)
                        local bonePos, boneAng = ent:GetPuppet():GetBonePosition(boneID)
                        if not bonePos or bonePos == vector_origin or bonePos:DistToSqr(ply:GetPos()) > (2000 * 2000) then
                            return
                        end

                        local dist

                        if ent.formTable.type == "phys" and ent.formTable.camera and ent.formTable.camera.distFromSize then
                            dist = ent:BoundingRadius() * 5
                        else
                            dist = ent.formTable.camera and ent.formTable.camera.dist or 100
                        end
                        local startpos = bonePos + LocalPlayer():GetForward() * (ent.formTable.ThirdPersonBone[2]) + LocalPlayer():GetUp() * (ent.formTable.ThirdPersonBone[4])+ LocalPlayer():GetRight() * (ent.formTable.ThirdPersonBone[3])
                        local underslung = ent.formTable.camera and ent.formTable.camera.underslung
                        local offset = LocalToWorld(Vector(-dist, 0, underslung and -dist / 5 or dist / 5), Angle(0, 0, 0), Vector(0, 0, 0), ang)

                        local tr = util.TraceHull({
                            start = startpos,
                            endpos = startpos + offset,
                            filter = ent.camTraceFilter,
                            mins = Vector(-5, -5, -5),
                            maxs = Vector(5, 5, 5),
                            mask = MASK_VISIBLE
                        })

                        local view = {}
                        view.origin = tr.HitPos
                        view.angles = ang
                        local pillFOV =
                        ent.formTable.camera and ent.formTable.camera.fov
                        or ent.formTable.viewFOV
                        or fov
                    
                        local finalFOV = pillFOV

                        local dur = ent:GetNWFloat("FOXY_FOV_DUR", 0)
                        if dur > 0 then
                            local t0 = ent:GetNWFloat("FOXY_FOV_T0", 0)
                            local delta = ent:GetNWFloat("FOXY_FOV_DELTA", 0)
                            local fadeOut = ent:GetNWFloat("FOXY_FOV_FADEOUT", 0.25)
                        
                            local now = CurTime()
                            local chargeT = math.Clamp((now - t0) / dur, 0, 1)
                        
                            local releaseT0 = ent:GetNWFloat("FOXY_FOV_REL_T0", 0)
                            local releasing = releaseT0 > 0
                        
                            if not releasing then
                                finalFOV = Lerp(chargeT, pillFOV, pillFOV + delta)
                            else
                                local rt = math.Clamp((now - releaseT0) / fadeOut, 0, 1)
                                finalFOV = Lerp(rt, pillFOV + delta, pillFOV)
                            end
                        end

                        local bdur = ent:GetNWFloat("BONNIE_FOV_DUR", 0)
                        if bdur > 0 then
                            local bt0 = ent:GetNWFloat("BONNIE_FOV_T0", 0)
                            local bdelta = ent:GetNWFloat("BONNIE_FOV_DELTA", 10)
                            local bfadeOut = ent:GetNWFloat("BONNIE_FOV_FADEOUT", 0.5)
                        
                            local now = CurTime()
                            local bchargeT = math.Clamp((now - bt0) / bdur, 0, 1)
                        
                            local brelT0 = ent:GetNWFloat("BONNIE_FOV_REL_T0", 0)
                            local breleasing = brelT0 > 0
                        
                            if not breleasing then
                                finalFOV = Lerp(bchargeT, finalFOV, finalFOV + bdelta)
                            else
                                local brt = math.Clamp((now - brelT0) / bfadeOut, 0, 1)
                                finalFOV = Lerp(brt, finalFOV + bdelta, finalFOV)
                            end
                        end
                        
                        view.fov = finalFOV
                        view.drawviewer = true

                        return view
                    end
                end


                local dist

                if ent.formTable.type == "phys" and ent.formTable.camera and ent.formTable.camera.distFromSize then
                    dist = ent:BoundingRadius() * 5
                else
                    dist = ent.formTable.camera and ent.formTable.camera.dist or 100
                end

                local underslung = ent.formTable.camera and ent.formTable.camera.underslung
                local offset = LocalToWorld(Vector(-dist, 0, underslung and -dist / 5 or dist / 5), Angle(0, 0, 0), Vector(0, 0, 0), ang)

                local tr = util.TraceHull({
                    start = startpos,
                    endpos = startpos + offset,
                    filter = ent.camTraceFilter,
                    mins = Vector(-5, -5, -5),
                    maxs = Vector(5, 5, 5),
                    mask = MASK_VISIBLE
                })

                local view = {}
                view.origin = tr.HitPos
                view.angles = ang
                local pillFOV =
                ent.formTable.camera and ent.formTable.camera.fov
                or ent.formTable.viewFOV
                or fov
            
                local finalFOV = pillFOV

                local dur = ent:GetNWFloat("INDORAPTOR_FOV_DUR", 0)
                if dur > 0 then
                    local t0 = ent:GetNWFloat("INDORAPTOR_FOV_T0", 0)
                    local delta = ent:GetNWFloat("INDORAPTOR_FOV_DELTA", 0)
                    local fadeOut = ent:GetNWFloat("INDORAPTOR_FOV_FADEOUT", 0.4)
                
                    local now = CurTime()
                    local chargeT = math.Clamp((now - t0) / dur, 0, 1)
                
                    local relT0 = ent:GetNWFloat("INDORAPTOR_FOV_REL_T0", 0)
                    local releasing = relT0 > 0
                
                    if not releasing then
                        finalFOV = Lerp(chargeT, finalFOV, finalFOV + delta)
                    else
                        local rt = math.Clamp((now - relT0) / fadeOut, 0, 1)
                        finalFOV = Lerp(rt, finalFOV + delta, finalFOV)
                    end
                end
                
                view.fov = finalFOV
                view.drawviewer = true

                return view
            else
                if ent.formTable.FirstPersonBone then
                    if IsValid(ent:GetPuppet()) then
                        local bonename = ent.formTable.FirstPersonBone[1]
                        local boneID = ent:GetPuppet():LookupBone(bonename)
                        local bonePos, boneAng = ent:GetPuppet():GetBonePosition(boneID)
                        if not bonePos or bonePos == vector_origin or bonePos:DistToSqr(ply:GetPos()) > (2000 * 2000) then
                            return
                        end
                        local view = {}
                        view.origin = bonePos + LocalPlayer():GetForward() * (ent.formTable.FirstPersonBone[2]) + LocalPlayer():GetUp() * (ent.formTable.FirstPersonBone[4])+ LocalPlayer():GetRight() * (ent.formTable.FirstPersonBone[3])
                        view.angles = ang
                        local pillFOV =
                        ent.formTable.camera and ent.formTable.camera.fov
                        or ent.formTable.viewFOV
                        or fov
                    
                        local finalFOV = pillFOV

                        local dur = ent:GetNWFloat("INDORAPTOR_FOV_DUR", 0)
                        if dur > 0 then
                            local t0 = ent:GetNWFloat("INDORAPTOR_FOV_T0", 0)
                            local delta = ent:GetNWFloat("INDORAPTOR_FOV_DELTA", 0)
                            local fadeOut = ent:GetNWFloat("INDORAPTOR_FOV_FADEOUT", 0.4)
                        
                            local now = CurTime()
                            local chargeT = math.Clamp((now - t0) / dur, 0, 1)
                        
                            local relT0 = ent:GetNWFloat("INDORAPTOR_FOV_REL_T0", 0)
                            local releasing = relT0 > 0
                        
                            if not releasing then
                                finalFOV = Lerp(chargeT, finalFOV, finalFOV + delta)
                            else
                                local rt = math.Clamp((now - relT0) / fadeOut, 0, 1)
                                finalFOV = Lerp(rt, finalFOV + delta, finalFOV)
                            end
                        end
                        
                        view.fov = finalFOV
                        view.drawviewer = true
                        return view
                    end
                end
            end
        end
    end)
end)

    hook.Add("SetupPlayerVisibility", "Indoraptor_VisibilityHandler", function()
        local ply = LocalPlayer()

        local pillentity = ply.pk_pill_ent
        if IsValid(pillentity) then
            if ( pillentity:GetNWInt('Swallhaks', 0) >= CurTime() ) then

                for _, ent in ipairs(ents.GetAll()) do
                    if IsValid(ent) then
                        if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
                            AddOriginToPVS(ent:GetPos())
                        end
                    end
                end
            end
        end
    end)


    hook.Add( "PreDrawHalos", "indoraptorseason_v2", function()
        local ply = LocalPlayer()

        local pillentity = ply.pk_pill_ent
        if IsValid(pillentity) then
            if ( pillentity:GetNWInt('Swallhaks', 0) >= CurTime() ) then
                local entities = {}

                for _, ent in ipairs(ents.GetAll()) do
                    if IsValid(ent) then
                        if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
                            if ent == ply then continue end 
                            if ent == pillentity then continue end 
                            if ent:IsPlayer() and ent:Team() == TEAM_SPECTATOR then continue end

                            if ent:GetColor().a <= 30 then continue end
                            if ent:GetClass() == "pill_puppet" then continue end

                            table.insert(entities, ent)
                            
                        end
                    end
                end

                local alpha = 0
                local endTime = pillentity:GetNWInt('Swallhaks', 0) 

                if endTime > CurTime() then
                    local totalDuration = 10
                    local startTime = endTime - totalDuration
                    local fadeDuration = 1
                    if CurTime() < startTime + fadeDuration then
                        alpha = Lerp((CurTime() - startTime) / fadeDuration, 0, 155)
                    elseif CurTime() > endTime - fadeDuration then
                        alpha = Lerp((endTime - CurTime()) / fadeDuration, 0, 155)
                    else
                        alpha = 155
                    end
                end

                HS2_LocalOptimizedHalo(entities, Color(alpha,0,alpha), 5, 5, 50, true, true)
            end
        end
    end )


    net.Receive('indoraptor_jumpscare_gen', function()
        local ent = net.ReadEntity()
        local state = net.ReadBool()
        local startTime = CurTime()

        local hookID = "indoraptor_jumpscare_" .. LocalPlayer():SteamID()

        --print(state)

        if not state then
            hook.Remove('CalcView', hookID)
        else
            hook.Add('CalcView', hookID, function(ply, pos, angles, fov)
                if not IsValid(ply) or not ply:Alive() or !IsValid(ent) then
                    hook.Remove('CalcView', hookID)
                    if IsValid(ply) then
                        ply:RemoveFlags(FL_NOTARGET)
                        ply:Freeze(false)
                        ply:DrawViewModel(true)
                    end
                    return
                end

                local cam = ent:GetAttachment(ent:LookupAttachment('camera'))

                ply:AddFlags(FL_NOTARGET)
                ply:Freeze(true)
                ply:DrawViewModel(false)

                local lerpFactor = math.Clamp((CurTime() - startTime) / (0.7/3), 0, 1)
                
                local targetFOV = 75 

                local orgiginlerpto = LerpVector(lerpFactor, pos, cam.Pos)
                local angleslerpto = LerpAngle(lerpFactor, angles, cam.Ang)
                local interpolatedFOV = Lerp(lerpFactor, fov, targetFOV)

                local view = {
                    origin = orgiginlerpto,
                    angles = angleslerpto,
                    fov = interpolatedFOV,
                    drawviewer = false
                }
                return view
            end)
        end
    end)

    net.Receive('indoraptor_pilljumpscare_gen', function()
        local ent = net.ReadEntity()
        local state = net.ReadBool()
        local startTime = CurTime()
    
        local hookID = "indoraptor_pilljumpscare_" .. LocalPlayer():SteamID()
    
        --print(state)
    
        if not state then
            hook.Remove('CalcView', hookID)
        else
            hook.Add('CalcView', hookID, function(ply, pos, angles, fov)
                if not IsValid(ply) or not ply:Alive() or !IsValid(ent) then
                    hook.Remove('CalcView', hookID)
                    if IsValid(ply) then
                        ply:RemoveFlags(FL_NOTARGET)
                        ply:Freeze(false)
                        ply:DrawViewModel(true)
                    end
                    return
                end
    
                local cam = ent:GetAttachment(ent:LookupAttachment('pillcamera'))
    
                ply:AddFlags(FL_NOTARGET)
                ply:Freeze(true)
                ply:DrawViewModel(true)
    
                local lerpFactor = math.Clamp((CurTime() - startTime) / (0.7/3), 0, 1)
                
                local targetFOV = 75 
    
                local orgiginlerpto = LerpVector(lerpFactor, pos, cam.Pos)
                local angleslerpto = LerpAngle(lerpFactor, angles, cam.Ang)
                local interpolatedFOV = Lerp(lerpFactor, fov, targetFOV)
    
                local view = {
                    origin = orgiginlerpto,
                    angles = angleslerpto,
                    fov = interpolatedFOV,
                    drawviewer = false
                }
                return view
            end)
        end
    end)
end

local function AdvancedPillSound(SoundData, ent)
    if IsValid(ent) then
        SoundData = SoundData or {}
        SoundData.stringe = SoundData.stringe or {}
        SoundData.soundLevel = SoundData.soundLevel or 75
        SoundData.pitchPercent = SoundData.pitchPercent or 100
        SoundData.volume = SoundData.volume or 1
        SoundData.channel = SoundData.channel or CHAN_AUTO
        SoundData.soundFlags = SoundData.soundFlags or 0
        SoundData.dsp = SoundData.dsp or 0
        SoundData.filter = SoundData.filter or nil

        local chosenSound = SoundData.stringe

        if istable(SoundData.stringe) then
            local index = math.random(1, #SoundData.stringe)
            chosenSound = SoundData.stringe[index]
        end

        ent:EmitSound(
            chosenSound,
            SoundData.soundLevel,
            SoundData.pitchPercent,
            SoundData.volume,
            SoundData.channel,
            SoundData.soundFlags,
            SoundData.dsp,
            SoundData.filter
        )
    end
    return true
end


local function indoraptorjackietien_jumpscare(ply, ent, duration, customanimstuff)
    if not ent.IsInJumpscare then ent.IsInJumpscare = 0 end
    if ent.IsInJumpscare >= CurTime() then return end
    if not ent.IsInJumpscareCooldown then ent.IsInJumpscareCooldown = 0 end
    if ent.IsInJumpscareCooldown >= CurTime() then return end

    local jumpscare_entity = nil

    for _, ent2 in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 90)) do
        if (ent2:IsPlayer() or ent2:IsNextBot() or ent2:IsNPC()) and ent2:Health() >= 0.1 then
            if ent2 == ply then continue end
            if ent2:IsPlayer() and not HS2_PillVictimOK(ent2, ply) then continue end

            if IsValid(ent2) then
                jumpscare_entity = ent2
                break
            end
        end
    end

    if jumpscare_entity ~= nil then
        
        ent.JuumpscareStart = CurTime()

        ent.jumpscare_entity = jumpscare_entity
        ent.entitylastpos = jumpscare_entity:GetPos()
        ent.entitylastang = jumpscare_entity:GetAngles()

        local targetAngle = (ply:GetPos() - jumpscare_entity:GetPos()):Angle()

        targetAngle.p = 0
        targetAngle.r = 0

        ply:SetNWInt("DisableMovement_jumpscare_pill_indoraptor", duration+CurTime())
        jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_indoraptor", duration+CurTime())

        ent.IsInJumpscare = CurTime() + duration

        local puppet = ent:GetPuppet()

        if jumpscare_entity:IsPlayer() then
            net.Start('indoraptor_jumpscare_gen')
            net.WriteEntity(puppet)
            net.WriteBool(true)
            net.WriteString("camera")
            net.Send(jumpscare_entity)
            
            net.Start('indoraptor_pilljumpscare_gen')
            net.WriteEntity(puppet)
            net.WriteBool(true)
            net.WriteString("pillcamera")
            net.Send(ply)
        else
            jumpscare_entity:NextThink(duration+0.1+CurTime())
        end
        
        jumpscare_entity:AddFlags(FL_NOTARGET)

        ent:CallOnRemove("indoraptorJumpscare"..ent:EntIndex(), function()
            if !IsValid(jumpscare_entity) then return end

            jumpscare_entity:RemoveFlags(FL_NOTARGET)
            ent.jumpscare_entity = nil

            if jumpscare_entity:IsPlayer() then
                net.Start('indoraptor_jumpscare_gen')
                net.WriteEntity(puppet)
                net.WriteBool(false)
                net.WriteString("")
                net.Send(jumpscare_entity)
                
                net.Start('indoraptor_pilljumpscare_gen')
                net.WriteEntity(puppet)
                net.WriteBool(false)
                net.WriteString("")
                net.Send(ply)
            else
                jumpscare_entity:NextThink(CurTime())
            end
            jumpscare_entity:SetPos(ent.entitylastpos)
            jumpscare_entity:SetAngles(ent.entitylastang)
            jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_indoraptor", CurTime())
        end)

        customanimstuff()
    end
end

hook.Add("SetupMove", "DisablePlayerMovement_indoraptor", function(ply, mv, cmd)
    if ply:GetNWInt("DisableMovement_jumpscare_pill_indoraptor") >= CurTime() then
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        mv:SetUpSpeed(0)
        mv:SetButtons(0)
    end
end)

local function SetVictimHidden(v, hidden)
    if not (IsValid(v) and v:IsPlayer()) then return end

    if hidden then
        if v._nb_oldNoDraw == nil then
            v._nb_oldNoDraw = v:GetNoDraw()
        end
        v:SetNoDraw(true)
        v:DrawShadow(false)
    else
        v:SetNoDraw(v._nb_oldNoDraw == true)
        v._nb_oldNoDraw = nil
        v:DrawShadow(true)
    end
end

hook.Add("PlayerFootstep", "indoraptor_DisableStep", function(ply, pos, foot, sound, volume, rf)
    if ply.pk_pill_ent == nil then return end
    if !IsValid(ply.pk_pill_ent) then return end
end)

-- thermal helpers

if CLIENT then
    Indo_ThermalHelpers = Indo_ThermalHelpers or {}
    local regs = Indo_ThermalHelpers

    local function Thermal_GetMappedPillEnt(lp)
        return pk_pills and pk_pills.getMappedEnt and pk_pills.getMappedEnt(lp)
    end

    local function Thermal_GetAmount(ent, prefix)
        if not IsValid(ent) then return 0 end

        local on = ent:GetNWBool(prefix .. "_TV_ON", false)
        local t0 = ent:GetNWFloat(prefix .. "_TV_T0", 0)
        local rel0 = ent:GetNWFloat(prefix .. "_TV_REL_T0", 0)
        local fadeIn = ent:GetNWFloat(prefix .. "_TV_FADEIN", 0.12)
        local fadeOut = ent:GetNWFloat(prefix .. "_TV_FADEOUT", 0.35)

        if on then
            if t0 <= 0 then return 1 end
            return math.Clamp((CurTime() - t0) / math.max(fadeIn, 0.01), 0, 1)
        end

        if rel0 > 0 then
            return 1 - math.Clamp((CurTime() - rel0) / math.max(fadeOut, 0.01), 0, 1)
        end

        return 0
    end

    local function Thermal_EnsureReg(id)
        regs[id] = regs[id] or {}
        regs[id].lerp = regs[id].lerp or 0
        return regs[id]
    end

    function Indo_RegisterThermal(id, cfg)
        local reg = Thermal_EnsureReg(id)
        reg.cfg = cfg
    end

    hook.Add("RenderScreenspaceEffects", "Indo_Thermal_RSE_Master", function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        local pillEnt = Thermal_GetMappedPillEnt(lp)
        if not IsValid(pillEnt) or not pillEnt.formTable then
            for _, reg in pairs(regs) do
                reg.lerp = Lerp(FrameTime() * 12, reg.lerp, 0)
            end
            return
        end

        for id, reg in pairs(regs) do
            local cfg = reg.cfg
            if not cfg then continue end

            if pillEnt.formTable.hud_id ~= cfg.hud_id then
                reg.lerp = Lerp(FrameTime() * 12, reg.lerp, 0)
                continue
            end

            local amt = Thermal_GetAmount(pillEnt, cfg.prefix)
            reg.lerp = Lerp(FrameTime() * 12, reg.lerp, amt)
            if reg.lerp <= 0.001 then continue end

            if cfg.vignette and render.DrawMercVignette then
                render.DrawMercVignette(
                    Lerp(reg.lerp, cfg.vignette.in1 or 1.3, cfg.vignette.in2 or 0.85),
                    Lerp(reg.lerp, cfg.vignette.out1 or 0.0, cfg.vignette.out2 or 0.45)
                )
            end

            if cfg.vhs and render.DrawMercVHS1 then
                local a = reg.lerp * (cfg.vhs.amount or 0.003)
                render.DrawMercVHS1(a, a)
            end

            if cfg.sharpen and DrawSharpen then
                local c = (cfg.sharpen.contrast or 1) * reg.lerp
                local d = (cfg.sharpen.distance or 1)
                DrawSharpen(c, d)
            end

            if cfg.colorModify then
                local cm = cfg.colorModify(reg.lerp)
                if cm then DrawColorModify(cm) end
            end
        end
    end)

    hook.Add("Think", "Indo_Thermal_NightLight_Master", function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        local pillEnt = Thermal_GetMappedPillEnt(lp)
        if not IsValid(pillEnt) or not pillEnt.formTable then return end

        for id, reg in pairs(regs) do
            local cfg = reg.cfg
            if not cfg or not cfg.nightLight then continue end
            if pillEnt.formTable.hud_id ~= cfg.hud_id then continue end

            if cfg.midKillNW and pillEnt:GetNWBool(cfg.midKillNW, false) then continue end

            local amt = Thermal_GetAmount(pillEnt, cfg.prefix)
            if amt <= 0.02 then continue end

            local eyePos = lp:EyePos()
            local fwd = lp:EyeAngles():Forward()

            local pos
            if cfg.nightLight.noTrace then
                pos = eyePos + fwd * (cfg.nightLight.forward or 40)
            else
                local tr = util.TraceLine({
                    start = eyePos,
                    endpos = eyePos + fwd * (cfg.nightLight.traceDist or 120),
                    filter = lp,
                    mask = MASK_VISIBLE
                })
                pos = tr.Hit and (tr.HitPos - fwd * 2) or (eyePos + fwd * (cfg.nightLight.fallbackForward or 200))
            end

            local d = DynamicLight(lp:EntIndex() + (cfg.nightLight.idOffset or 900))
            if not d then continue end

            local c = cfg.nightLight.color or {r=200,g=150,b=0}
            d.pos = pos
            d.r = c.r or 200
            d.g = c.g or 150
            d.b = c.b or 0

            d.brightness = (cfg.nightLight.brightness or 1) + (amt * (cfg.nightLight.brightnessScale or 1.2))
            d.Decay = cfg.nightLight.decay or 900
            d.Size = (cfg.nightLight.size or 1040) + (amt * (cfg.nightLight.sizeScale or 260))
            d.DieTime = CurTime() + (cfg.nightLight.dieTime or 0.06)
        end
    end)

    hook.Add("PostDrawOpaqueRenderables", "Indo_Thermal_GlowPlayers_Master", function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        local pillEnt = Thermal_GetMappedPillEnt(lp)
        if not IsValid(pillEnt) or not pillEnt.formTable then return end

        for id, reg in pairs(regs) do
            local cfg = reg.cfg
            if not cfg or not cfg.playerGlow then continue end
            if pillEnt.formTable.hud_id ~= cfg.hud_id then continue end

            if cfg.midKillNW and pillEnt:GetNWBool(cfg.midKillNW, false) then return end

            local amt = Thermal_GetAmount(pillEnt, cfg.prefix)
            local speed = (amt < reg.lerp) and 22 or 12
            reg.lerp = Lerp(FrameTime() * speed, reg.lerp, amt)
            if reg.lerp <= 0.001 then return end

            render.SuppressEngineLighting(true)
            render.MaterialOverride(cfg.playerGlow.mat)

            render.SetBlend(math.Clamp(reg.lerp * (cfg.playerGlow.blendMul or 0.55), 0, 1))
            local mod = cfg.playerGlow.colorMod or {1.3, 0, 0.2}
            render.SetColorModulation(mod[1] or 1, mod[2] or 1, mod[3] or 1)

            for _, v in ipairs(player.GetAll()) do
                if not IsValid(v) then continue end
                if v == lp then continue end
                if v:Team() ~= TEAM_HS_SURVIVOR or not v:Alive() then continue end
                if v:GetNWBool("InPill") == true then continue end
                v:DrawModel()
            end

            render.SetColorModulation(1, 1, 1)
            render.SetBlend(1)
            render.MaterialOverride(nil)
            render.SuppressEngineLighting(false)

            return
        end
    end)
end

local function ThermalVisionToggle(ent, prefix, fadeIn, fadeOut)
    if not IsValid(ent) then return end

    ent:SetNWFloat(prefix .. "_TV_FADEIN", fadeIn or 0.12)
    ent:SetNWFloat(prefix .. "_TV_FADEOUT", fadeOut or 0.35)

    local on = ent:GetNWBool(prefix .. "_TV_ON", false)

    if not on then
        ent:SetNWBool(prefix .. "_TV_ON", true)
        ent:SetNWFloat(prefix .. "_TV_T0", CurTime())
        ent:SetNWFloat(prefix .. "_TV_REL_T0", 0)
    else
        ent:SetNWBool(prefix .. "_TV_ON", false)
        ent:SetNWFloat(prefix .. "_TV_REL_T0", CurTime())
    end
end

hook.Add("PlayerButtonDown", "Indoraptor_PillHotkeys", function(ply, button)
    if button ~= KEY_N then return end

    local ent = GetPillEnt(ply)
    if not IsValid(ent) or not ent.formTable then return end

    local ft = ent.formTable

    if ft.INDORAPTORThermalVision then
        ft.INDORAPTORThermalVision(ply, ent, button)
        return
    end

end)

if CLIENT then
    local glowMat = Material("models/debug/debugwhite")

    Indo_RegisterThermal("INDORAPTOR", {
        hud_id = "INDORAPTOR",
        prefix = "INDORAPTOR",
        midKillNW = "INDORAPTOR_MIDKILL",

        vignette = {in1=1.3, in2=0.85, out1=0.0, out2=0.45},
        vhs = {amount = 0},
        sharpen = {contrast = 5.0, distance = 2.0},

        colorModify = function(a)
            return {
                ["$pp_colour_addr"] = a * 0.1,
                ["$pp_colour_addg"] = a * 0.1,
                ["$pp_colour_addb"] = a * 0.1,
                ["$pp_colour_brightness"] = a * -0.5,
                ["$pp_colour_contrast"] = Lerp(a, 1, 1.06),
                ["$pp_colour_colour"] = Lerp(a, 1, 0),
                ["$pp_colour_mulr"] = 0,
                ["$pp_colour_mulg"] = 0,
                ["$pp_colour_mulb"] = 0
            }
        end,

        nightLight = {
            color = {r=100,g=100,b=100},
            brightness = 2,
            brightnessScale = 2,
            size = 3040,
            sizeScale = 320,
            noTrace = true,
            forward = 40,
            dieTime = 0.06,
            idOffset = 941
        },

        playerGlow = {
            mat = glowMat,
            blendMul = 1,
            colorMod = {255, 255, 255}
        }
    })
end

if SERVER then util.AddNetworkString("PILL_ThermalToggle") end

if SERVER then
    resource.AddFile("resource/helpme.ttf")
    util.AddNetworkString("PillStartHalo")
end

AddCSLuaFile()

hook.Add("OnEntityCreated","HS2_IndoraptorFootsteps",function(ent)
 timer.Simple(0.01,function()
  if not IsValid(ent) or ent:GetClass()~="pill_ent_costume" or ent:GetPillForm()~="pill_indo" then return end
  local puppet=ent:GetPuppet()
  if not IsValid(puppet) or puppet.HS2_IndoraptorFootsteps then return end
  puppet.HS2_IndoraptorFootsteps=true
  local oldHandle=puppet.HandleAnimEvent
  local oldAccept=puppet.AcceptInput
  local function emit(inputName)
   if not SERVER then return end
   local ply=ent:GetPillUser()
   if not IsValid(ply) or not ply:Alive() or not ply:IsOnGround() then return end
   if ply:Crouching() or ply:KeyDown(IN_DUCK) then return end
   if ent.formTable.animFreeze or (ent.stealthDuration or 0)>=CurTime() then return end
   local name=string.lower(tostring(inputName or ""))
   if not name:find("nexus.indo.",1,true) then return end
   local seq=string.lower(puppet:GetSequenceName(puppet:GetSequence()) or "")
   local running=name:find("runstep",1,true)~=nil or seq:find("run",1,true)~=nil
    or ply:GetVelocity():Length2D()>math.max(1,ply:GetWalkSpeed()*1.15)
   ent:EmitSound("nexus/indoraptor/small_step"..math.random(1,4)..".mp3",running and 85 or 75,math.random(95,105),1,CHAN_BODY)
  end
  function puppet:HandleAnimEvent(event,eventTime,cycle,eventType,options)
   local name=isstring(eventType) and eventType or (isstring(options) and options or tostring(event))
   emit(name)
   if isfunction(oldHandle) then return oldHandle(self,event,eventTime,cycle,eventType,options) end
  end
  function puppet:AcceptInput(inputName,activator,caller,data)
   emit(inputName)
   if isfunction(oldAccept) then return oldAccept(self,inputName,activator,caller,data) end
   return true
  end
 end)
end)

pk_pills.register("pill_indo",{ -- to give the PILL ITSELF an icon go into the same materials folder but instead of using the ICON folder put it inside a "pills" folder, and name it the same as your pill_

    printName="Indoraptor",
	
    model="models/indoraptor/indoraptor.mdl", -- the same name as at the top of the qc just with models/ attatched
	
	modelScale="40",

    hud_id = "INDORAPTOR",
	
    anims={
        default={
            idle="idle",
			run="run",
            walk="walk",
			attack="kill",
			jumpscare="kill",
            crouch="crouchidle",
            crouch_walk="crouchwalk",
            roar="roar",
            stalkidle="stalkidle",
            stalkwalk="stalkwalk",
            jump="jump",
            glide="jumpidle",
        },
    },
	
    moveSpeed={
        walk=24.5,
        run=560,
        ducked=100,
    },
	
    sounds={
		jumpscare="nexus/indoraptor/indoraptorkillsoundv3.mp3",
        rclick=pk_pills.helpers.makeList("nexus/indoraptor/growl#.mp3",2),
        roar="nexus/indoraptor/indoroar.mp3",
        stalkinit=pk_pills.helpers.makeList("nexus/indoraptor/indochirp#.mp3",3),
        jump=pk_pills.helpers.makeList("nexus/indoraptor/jump#.mp3",2),
        sniff="nexus/indoraptor/indosniff.mp3",
        -- stalked="nexus/indoraptor/stalked.mp3"
        stalked=pk_pills.helpers.makeList("nexus/indoraptor/stalked.mp3",1),
    },
	

    type="ply",

    ThirdPersonBone = {
        'def_c_hips_joint',
        70,
        0,
        10,
    },

    camera = {
        dist = 120,
        fov = nil,
    },

    muteSteps=true,
	
    jumpPower=425,
	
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

    INDORAPTORThermalVision = function(ply, ent, button)
        if CLIENT then return end
        if button ~= KEY_N then return end
        if not IsValid(ply) or not IsValid(ent) then return end

        ent._INDORAPTOR_TV_LAST = ent._INDORAPTOR_TV_LAST or 0
        if CurTime() - ent._INDORAPTOR_TV_LAST < 0.2 then return end
        ent._INDORAPTOR_TV_LAST = CurTime()
    
        local on = ent:GetNWBool("INDORAPTOR_TV_ON", false)

        if not on then
            ent:PillSound("rclick")
        else
            ent:PillSound("visionoff")
        end
    
        ThermalVisionToggle(ent, "INDORAPTOR", 0.12, 0.35)
    end,
	
    --Left Click Attack Function
	attack ={
         mode = 'trigger',
    func = function(ply, ent)
        local entity = nil

        -- Find the nearest player or NPC to the trigger entity
        for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 155)) do
            if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                if v == ent or v == ply then continue end
                if (v:IsPlayer() and HS2_PillVictimOK(v, ply)) or ((v:IsNPC() or v:IsNextBot()) and v:Health() > 0) then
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
                HS2_PillJumpCam(entity, pill, true, "indoraptor")
            else
                -- Disable NPC's future thinking to simulate freezing them
                entity:NextThink(CurTime() + 1e9) 
            end

            -- Move the entity into position relative to the pill
            entity:SetPos(pill:GetPos() + pill:GetForward() * 55)

            ent.jumpscare_entity = entity
            ent.entitylastpos = entity:GetPos()
            ent.entitylastang = entity:GetAngles()

            ent.JumpscareStart = CurTime() 


            ply:Freeze(true)

            -- Play the animation and sound for the entity performing the attack
            ent:PillAnim('jumpscare')
            ent:PillSound('jumpscare')


              timer.Simple(0.1, function()

                local offset = ply:GetRight() * math.Rand(0, 0) +
                ply:GetForward() * math.Rand(70, 70) +
                ply:GetUp() * math.Rand(85, 85)

                local effectdata = EffectData()
                effectdata:SetOrigin(ply:GetPos() + offset)
                effectdata:SetNormal(ent:GetAngles():Forward())
                effectdata:SetMagnitude(3)
                effectdata:SetScale(15)
                effectdata:SetColor(0)
                effectdata:SetFlags(3)
                util.Effect("BloodImpact", effectdata)
            end)
            timer.Simple(3.1, function()

                local offset = ply:GetRight() * math.Rand(0, 0) +
                ply:GetForward() * math.Rand(65, 65) +
                ply:GetUp() * math.Rand(20, 20)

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
            timer.Simple(3.1, function()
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
                    timer.Simple(5, function()
                        finalRagdoll:Remove()
                    end)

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
                    -- r94: one-shot finishers must use the protected HS2 Kill path.
                    entity:SetNoDraw(false)
                    entity:SetNotSolid(false)
                    entity:Kill(ply)
                    HS2_PillJumpCam(entity, pill, false, "indoraptor")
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
    end,
    },
	
    --Right Click Attack Function
	attack2={
        mode = "trigger",
        func = function(ply, ent)
            ent:PillSound("rclick")
            
    end,
},
    

noragdoll=true,
	
	-- R click function
    
    reload = function(ply, ent)
        if not SERVER or not IsValid(ply) or not IsValid(ent) then return end

        -- r21: one authoritative cooldown drives the ability and its HUD ring.
        local cooldownTime = 30
        local endTime = CurTime() + cooldownTime
        local timeLeft = ent:GetNWFloat("IndoraptorRoarCooldown", 0) - CurTime()
        if timeLeft > 0 then
            ply:custommessage(HS2_TR and HS2_TR("Эхо рыка перезаряжается: " .. math.ceil(timeLeft) .. " с", "Echoing Roar cooldown: " .. math.ceil(timeLeft) .. " s") or "Echoing Roar cooldown")
            return
        end

        ent:SetNWFloat("IndoraptorRoarCooldown", endTime)
        ent:PillAnim("roar", true)
        ent:PillSound("roar", true)

        net.Start("PillStartHalo")
        net.WriteFloat(5)
        net.Send(ply)
    end,

    flashlight=function(ply,ent)
        
    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)
        ent:PillAnim("jump", true)
        ent:PillSound("jump",true)
    end,



    think_n_indo = function(ply, ent)
        if ent.jumpscare_entity then
            local entity = ent.jumpscare_entity
            if IsValid(entity) then

                local lengthofentitybody = (entity:EyePos() - entity:GetPos()):Length() /2

                local cam = ent:GetPuppet():GetAttachment(ent:GetPuppet():LookupAttachment('camera'))

                if entity:Health() < 0.1 and entity:IsPlayer() then
                    ent.jumpscare_entity = nil
                else
                    local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
                    local lengthofentitybody = (maxs.z - mins.z)/0.7

                    local lerpFactor = math.Clamp((CurTime() - ent.JumpscareStart) / 0.5, 0, 1)
                    local newAngle = LerpAngle(lerpFactor, ent.entitylastang, cam.Ang)
                    local NewVector = LerpVector(lerpFactor, ent.entitylastpos, cam.Pos - entity:GetUp() * lengthofentitybody)
                    entity:SetPos(NewVector)
                    entity:SetAngles(newAngle)
                end
            end
        end
    end
})



    hook.Add("Think", "TrackPillCostumesindo", function()
    for i, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
        if !IsValid(ent) then continue end
        local ply = ent:GetPillUser()
        local puppet = ent:GetPuppet()

        if not IsValid(puppet) or not IsValid(ply) then continue end

        if ent.formTable.think_n_indo then
            ent.formTable.think_n_indo(ply, ent)
        end
    end
end)
