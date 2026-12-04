
AddCSLuaFile()

-- Keep the shared pill puppet unchanged; only Bon needs this override.
local function RegisterNormalBonPuppet(ent)
	local puppet = table.Copy(ent)
	puppet.Type = "anim"
	puppet.AutomaticFrameAdvance = true
	puppet.Think = function(self)
		self:NextThink(CurTime())
		return true
	end
	scripted_ents.Register(puppet, "pill_bon_normal_overide_puppet")
end

hook.Add("PreRegisterSENT", "pill_bon_normal_overide_puppet", function(ent, class)
	if class == "pill_puppet" then RegisterNormalBonPuppet(ent) end
end)

do
	local stored = scripted_ents.GetStored("pill_puppet")
	if stored and stored.t and not scripted_ents.GetStored("pill_bon_normal_overide_puppet") then
		RegisterNormalBonPuppet(stored.t)
	end
end

hook.Add("PlayerButtonDown", "ActivateKeybind_noodles_bon", function(ply, button)
    local pillentity = ply.pk_pill_ent
    -- r93: normal and withered forms share a callback name; never dispatch both.
    if IsValid(pillentity) then
        local form = pillentity:GetPillForm()
        if (form == "pill_bonmod" or form == "PIll_bon_ds")
            and pillentity.formTable.ActivateKeybind_noodles_bon then
            pillentity.formTable.ActivateKeybind_noodles_bon(ply, pillentity, button)
        end
    end
end)
-- Network variable names
local bonjumpscare_damageprevention = "BonHost_ds_jumpscare"
local Bon_bonClicking_ds = "Bon_bonClicking_ds"
local Bon_playerClicking_ds = "Bon_playerClicking_ds"
local bon_gameduration = "bon_gameduration"

-- r91: Think closes over this helper before its later definition.
local BonStepSound

local player_bonhost = "player_bonhost"

-- variables for the phases
local phase1 = 0 
local phase2 = 1
local phase3 = 2

local gameduration = 5

local speedgainpercentage = (phase2 * 1.2) + phase2

-- CCTV Camera System variables
local camera_id = 0

-- CCTV Camera System Functions (defined globally)
local function CreateCCTVCamera(ent)
    if not SERVER then return end
    
    print("[BON PILL DEBUG] Attempting to create CCTV camera...")
    
    if not IsValid(ent) then 
        print("[BON PILL DEBUG] Pill entity is not valid!")
        return 
    end
    
    -- Check if CCTV Camera System addon is available
    if not weapons.Get("ca_tablet") then
        print("[BON PILL DEBUG] CCTV Camera System addon not found!")
        return
    end
    
    -- Increment camera ID
    camera_id = camera_id + 1
    
    -- Create the camera entity
    local ca_camera = ents.Create("ca_camera")
    if not IsValid(ca_camera) then 
        print("[BON PILL DEBUG] Failed to create CCTV camera")
        return 
    end
    
    local puppet = ent:GetPuppet()
    if not IsValid(puppet) then
        print("[BON PILL DEBUG] Puppet is not valid!")
        ca_camera:Remove()
        return
    end
    
    -- Get head bone
    local headBone = puppet:LookupBone("Head")
    print("[BON PILL DEBUG] Head bone index: " .. tostring(headBone))
    
    -- Make camera invisible
    ca_camera:SetRenderMode(RENDERMODE_NONE)
    ca_camera:SetNoDraw(true)
    ca_camera:DrawShadow(false)
    
    -- Set camera name
    ca_camera:SetCameraName("BON_PILL_VISION_" .. camera_id)
    
    -- Set initial position and angles
    ca_camera:SetPos(puppet:GetPos())
    ca_camera:SetAngles(puppet:GetAngles())
    
    -- Spawn the camera
    ca_camera:Spawn()
    
    -- Set collision properties
    ca_camera:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
    ca_camera:SetSolid(SOLID_NONE)


    -- a comment from Nick, why would Bon not have his headbone?

    -- Attach to head bone if available
    if headBone and headBone >= 0 then
        -- Attach to head bone
        ca_camera:FollowBone(puppet, headBone)
        ca_camera:AddEffects(EF_FOLLOWBONE)
        
        -- Set local position (centered in head)
        ca_camera:SetLocalPos(Vector(5, 10, -10)) 
        
        -- Set local angles for proper view
        ca_camera:SetLocalAngles(Angle(90, 180, 90))
        
        print("[BON PILL DEBUG] Camera attached to head bone " .. headBone .. " - centered in head")
    else
        print("[BON PILL DEBUG] Head bone not found! Using fallback attachment")
        
        ca_camera:SetParent(puppet)
        ca_camera:SetLocalPos(Vector(5, 0, 65)) 
        ca_camera:SetLocalAngles(Angle(90, 180, 90)) 
    end
    
    -- Store camera reference
    ent.CCTVCamera = ca_camera
    ent.CameraID = camera_id
    
    print("[BON PILL DEBUG] CCTV Camera created! EntIndex: " .. ca_camera:EntIndex())
    
    -- Debug position after creation
    timer.Simple(1, function()
        if IsValid(ca_camera) and IsValid(puppet) then
            print("[BON PILL DEBUG] Final camera position: " .. tostring(ca_camera:GetPos()))
            print("[BON PILL DEBUG] Puppet head position: " .. tostring(puppet:GetPos() + puppet:GetUp() * 65))
        end
    end)
    
    -- Sync cameras with all players
    timer.Simple(0.5, function()
        for _, ply in pairs(player.GetAll()) do
            if IsValid(ply) then
                ply:ConCommand("ca_cams_sync_server")
            end
        end
    end)
    
    return ca_camera
end

local function RemoveCCTVCamera(ent)
    if not SERVER then return end
    
    if IsValid(ent.CCTVCamera) then
        print("[BON PILL DEBUG] Removing CCTV Camera ID: " .. tostring(ent.CameraID))
        ent.CCTVCamera:Remove()
        ent.CCTVCamera = nil
        ent.CameraID = nil
        
        -- Sync cameras after removal
        timer.Simple(0.1, function()
            for _, ply in pairs(player.GetAll()) do
                if IsValid(ply) then
                    ply:ConCommand("ca_cams_sync_server")
                end
            end
        end)
    end
end

hook.Add("OnEntityCreated", "bon_modifiedwalkrunspeed", function(ent)
    timer.Simple(0.01, function()
        if not IsValid(ent) then return end

        if ent:GetClass() == "pill_ent_costume" and ent.formTable and ent.GetPuppet then -- HS2: Lua-часть костюма ещё не готова
            if ent.formTable._bon_pill_ds == "IT\'S BONNET" then
                local PuppetEntity = ent:GetPuppet()
                local entityply = ent:GetPillUser()

                if SERVER then
                    local puppet = ents.Create("pill_bon_normal_overide_puppet")
                    if IsValid(puppet) then
                        if IsValid(PuppetEntity) then PuppetEntity:Remove() end
                        puppet:SetModel(ent.formTable.model or "models/Humans/corpse1.mdl")
                        if isfunction(puppet.SetPillForm) then puppet:SetPillForm(ent:GetPillForm()) end
                        if isfunction(puppet.SetPillCostume) then puppet:SetPillCostume(ent) end
                        if isfunction(puppet.SetPillUser) then puppet:SetPillUser(entityply) end
                        puppet:Spawn()
                        ent:DeleteOnRemove(puppet)
                        ent:SetPuppet(puppet)
                        PuppetEntity = puppet
                    end
                end

                ent:SetIK(true)
                if IsValid(PuppetEntity) then PuppetEntity:SetIK(true) end
                
                -- Initialize CCTV Camera for Bon
                if SERVER then
                    --timer.Simple(0.2, function()
                        ---if IsValid(ent) then
                    CreateCCTVCamera(ent)
                        --end
                    --end)
                end

                timer.Simple(0.1, function()
                    if !IsValid(ent) then return end

                    -- HS2: камеру шлём только пиллу, у которого она есть. pill_bonmod (Bon из сборки tewg)
                    -- несёт ту же метку _bon_pill_ds, но без OM_cameratable — отсюда была ошибка каждый кадр
                    if SERVER and ent:GetPillUser():IsPlayer() and isfunction(ent.formTable.OM_cameratable) then
                        net.Start("Gentoi_bon_CameraCode_n")
                        net.WriteEntity(ent)
                        net.Send(ent:GetPillUser())
                    end

                    local self = ent
                    self.formTable = pk_pills.getPillTable(self:GetPillForm())
                    local ply = self:GetPillUser()

                    if not self.formTable or not IsValid(ply) then
                        self:Remove()

                        return
                    end

                    local hull = self.formTable.hull or Vector(32, 32, 72)
                    local duckBy = self.formTable.duckBy or (self.formTable.hull and 0 or 36)
                    if HS2_PillHullSize then
                        hull = HS2_PillHullSize(hull, HS2_PillModelHeight and HS2_PillModelHeight(self:GetPuppet()) or nil)
                    end
                    if HS2_SetPillPlayerHull then
                        HS2_SetPillPlayerHull(ply, hull)
                    else
                        ply:SetHull(-Vector(hull.x / 2, hull.y / 2, 0), Vector(hull.x / 2, hull.y / 2, hull.z))
                        ply:SetHullDuck(-Vector(hull.x / 2, hull.y / 2, 0), Vector(hull.x / 2, hull.y / 2, hull.z - duckBy or 0))--
                    end
                    ply:SetRenderMode(RENDERMODE_NONE)
                    pk_pills.mapEnt(ply, nil)

                    if SERVER or ply == LocalPlayer() then
                        local camOffset = Vector(0, 0, 64)
                        ply:SetViewOffset(camOffset)
                        ply:SetViewOffsetDucked(camOffset - Vector(0, 0, duckBy * 0.15))
                    end
                    if SERVER then
                        if ply:FlashlightIsOn() then
                            ply:Flashlight(false)
                        end

                        ply:Freeze(false)
                        ply:SetNotSolid(false)
                        ply:DrawViewModel(false)

                        ply:SetStepSize(hull.z / 4)
                        
                    end
                    pk_pills.mapEnt(ply, self)

                end)

                local self = ent
                ent.Think = function()
                    local currentanim = 'idle'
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
                            self.plyFrozen = true
                        elseif not self.animFreeze and self.plyFrozen then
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
                        self:SetNWString("Animlastplayed", anim)

                        local ShouldAlternate = table.Copy(self.formTable.anims.ShouldAlternate or {})
                        if type(ShouldAlternate[anim]) == "function" and ShouldAlternate[anim](self) then
                            if ShouldAlternate[anim](self) ~= nil and isstring(ShouldAlternate[anim](self)) then
                                
                                anim = ShouldAlternate[anim](self)
                            end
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
                                    --[[
                                    local vel = ply:GetVelocity()
                                    vel.z = 0

                                    local localvel = puppet:WorldToLocal(puppet:GetPos() + vel)

                                    local maxdim = math.max(math.abs(localvel.x), math.abs(localvel.y))
                                    local clampedvel = (maxdim == 0) and Vector(0,0,0) or (localvel / maxdim)

                                    puppet:SetPoseParameter("move_x", clampedvel.x)
                                    puppet:SetPoseParameter("move_y", -clampedvel.y)
                                    ]]

                                    local dir = ply:GetVelocity()
                                    dir.z = 0
                                    local movement = (puppet:GetAngles()-dir:Angle()):Forward()
                                    
                                    puppet:SetPoseParameter("move_x", movement.x)
                                    puppet:SetPoseParameter("move_y", movement.y)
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
                                local yaw = math.AngleDifference(ply:EyeAngles().y, puppet:GetAngles().y)

                                if self.formTable.aim.xInvert then
                                    yaw = -yaw
                                end

                                puppet:SetPoseParameter(self.formTable.aim.xPose, yaw)
                            end

                            if self.formTable.aim.yPose then
                                local pitch = math.AngleDifference(ply:EyeAngles().p, puppet:GetAngles().p)

                                if self.formTable.aim.yInvert then
                                    pitch = -pitch
                                end

                                puppet:SetPoseParameter(self.formTable.aim.yPose, pitch)
                            end
                        end

                        if not ply:IsOnGround() and not self.touchingWater and ply:WaterLevel() > 0 and self.formTable.land then
                            self.formTable.land(ply, self)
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
                        if self:GetPillUser() ~= LocalPlayer() or pk_pills.convars.cl_thirdperson:GetBool() then
                            puppet:SetNoDraw(false)
                        else
                            puppet:SetNoDraw(true)
                        end

                        local realWep = self:GetPillUser():GetActiveWeapon()

                        if IsValid(realWep) and realWep:GetModel() ~= "" and not realWep:GetNoDraw() then
                            realWep:SetNoDraw(true)
                        end
                    end

                    --Align pos and angles with player
                    if SERVER then
                        puppet:SetPos(ply:GetPos())
                    else
                        puppet:SetRenderOrigin(ply:GetPos())
                    end
                    
                    currentanim = self:GetNWString("Animlastplayed")

                    --if vel > 0 or math.abs(math.AngleDifference(puppet:GetAngles().y, ply:EyeAngles().y)) > 350 then

                    local animsshouldspn = table.Copy(self.formTable.anims.ShouldMoveRotate or {})
                    if animsshouldspn[currentanim] or (type(animsshouldspn[currentanim]) == "function" and animsshouldspn[currentanim](self)) then
                        
                        local typeofitem = (type(animsshouldspn[currentanim]) == "function" and animsshouldspn[currentanim](self)) or animsshouldspn[currentanim]
                        local function SetTargetAngle(ang)
                            ang.p = 0
                            puppet:SetNW2Vector("SyncAng", ang:Forward())
                        end

                        local function GetTargetAngle()
                            local dir = puppet:GetNW2Vector("SyncAng")
                            if not dir or dir == vector_origin then return nil end
                            local ang = dir:Angle()
                            if not ang then return nil end
                            ang.p = 0
                            return ang
                        end

                        if typeofitem == "notshftlock" then
                            local dir = ply:GetVelocity():GetNormalized()
                            local aheadPos = ply:GetPos() + dir * 5
                            local ang = (aheadPos - ply:GetPos()):Angle()
                            ang.p = 0
                            if ply:GetVelocity().x == 0 and ply:GetVelocity().y == 0 then
                            else
                                if SERVER then
                                    SetTargetAngle(ang)
                                    puppet:SetAngles(ang)
                                end

                                if CLIENT then
                                    local targetAng = GetTargetAngle()
                                    if targetAng then
                                        local curAng = puppet:GetRenderAngles()
                                        if not curAng then curAng = targetAng end
                                        if not curAng.p then curAng = Angle(0,0,0) end
                                        local smoothAng = LerpAngle(FrameTime() * 10, curAng, targetAng)
                                        puppet:SetRenderAngles(smoothAng)
                                    end
                                end
                            end

                        elseif typeofitem == "assignedagnles_instant" then
                            local targetAng = self:GetNWAngle("pill_assignedangle")

                            if SERVER then
                                SetTargetAngle(targetAng)
                                puppet:SetAngles(targetAng)
                            end

                            if CLIENT then
                                if targetAng then
                                    puppet:SetRenderAngles(targetAng)
                                end
                            end

                        elseif typeofitem == "shiftlock" then
                            local angs = ply:EyeAngles()
                            angs.p = 0

                            if SERVER then
                                SetTargetAngle(angs)
                                puppet:SetAngles(angs)
                            end

                            if CLIENT then
                                local targetAng = GetTargetAngle()
                                if targetAng then
                                    local curAng = puppet:GetRenderAngles()
                                    if not curAng then curAng = targetAng end
                                    if not curAng.p then curAng = Angle(0,0,0) end
                                    local smoothAng = LerpAngle(FrameTime() * 10, curAng, targetAng)
                                    puppet:SetRenderAngles(smoothAng)
                                end
                            end

                        elseif typeofitem == "Playerangles" then
                            local angs = ply:GetAngles()
                            angs.p = 0

                            if SERVER then
                                SetTargetAngle(angs)
                                puppet:SetAngles(angs)
                            end

                            if CLIENT then
                                local targetAng = GetTargetAngle()
                                if targetAng then
                                    local curAng = puppet:GetRenderAngles()
                                    if not curAng then curAng = targetAng end
                                    if not curAng.p then curAng = Angle(0,0,0) end
                                    local smoothAng = LerpAngle(FrameTime() * 10, curAng, targetAng)
                                    puppet:SetRenderAngles(smoothAng)
                                end
                            end

                        elseif typeofitem == "assignedagnles" then
                            local targetAng = self:GetNWAngle("pill_assignedangle")

                            if SERVER then
                                SetTargetAngle(targetAng)
                                puppet:SetAngles(targetAng)
                            end

                            if CLIENT then
                                if targetAng then
                                    local curAng = puppet:GetRenderAngles()
                                    if not curAng then curAng = targetAng end
                                    if not curAng.p then curAng = Angle(0,0,0) end
                                    local smoothAng = LerpAngle(FrameTime() * 10, curAng, targetAng)
                                    puppet:SetRenderAngles(smoothAng)
                                end
                            end

                        elseif typeofitem == "notanything" then
                        end
                    end
                    local stepSeq = puppet:GetSequenceName(puppet:GetSequence())
                    local stepRun = stepSeq == "run"
                    if SERVER and ply:Alive() and ply:IsOnGround() and not ply:Crouching()
                        and (stepSeq == "walk" or stepSeq == "CrawlMovement" or stepRun) then
                        local now = CurTime()
                        local lastPos = self.HS2_FallbackStepPos
                        if not lastPos then
                            self.HS2_FallbackStepPos = ply:GetPos()
                        elseif lastPos:DistToSqr(ply:GetPos()) >= 28 * 28
                            and now - (self.HS2_LastStepSound or 0) > (stepRun and 0.34 or 0.5) then
                            if BonStepSound(self, stepRun) then self.HS2_FallbackStepPos = ply:GetPos() end
                        end
                    else
                        self.HS2_FallbackStepPos = nil
                    end

                    if self.formTable.think_n_bon then
                        self.formTable.think_n_bon(ply, ent)
                    end

                    self:NextThink(CurTime())

                    return true
                end
            end
            if ent.formTable.HandleAnimEvent_gen then

                local PuppetEntity = ent:GetPuppet()
                local entityply = ent:GetPillUser()

                function PuppetEntity:AcceptInput(inputName, activator, caller, data)
                    return true
                end
                function PuppetEntity:HandleAnimEvent(event, eventTime, cycle, eventType, options)
                    local eventName = isstring(options) and options or tostring(event)
                    ent.formTable.HandleAnimEvent_gen(entityply, ent, eventName)
                    return true
                end
            end
        end
    end)
end)

if SERVER then
    util.AddNetworkString('bon_jumpscare_gen')
    util.AddNetworkString("bon_jumpscare_cleanup")
    util.AddNetworkString("bon_emergency_cleanup")

    util.AddNetworkString("Gentoi_bon_CameraCode_n")

else

    net.Receive("Gentoi_bon_CameraCode_n", function()
        local ply = LocalPlayer()
        local ent = net.ReadEntity()

        timer.Simple(0,function()
            if !IsValid(ent) then return end

            -- HS2: один захват камеры на игрока (см. HS2_PillCamTakeOver в hs2_addons.lua)
            local name6 = "momo_calcview_bon_" .. ply:EntIndex()
            local name5 = "gentoi_remove_bon_" .. ply:EntIndex()
            HS2_PillCamTakeOver(name6, ent)
            hook.Add("EntityRemoved", name5, function(removedent)
                if removedent == ent then
                    hook.Remove("EntityRemoved", name5)
                    HS2_PillCamRelease(ent)
                end
            end)
            
            local lastID = nil
            local lastOrigin = nil
            local lastFOV = nil
            local transitionStart = 0
            local transitionTime = 0.25

            hook.Add("CalcView", name6, function(ply, pos, ang, fov)
                local ent = pk_pills.getMappedEnt(ply)
                if not IsValid(ent) or ply:GetViewEntity() ~= ply then return end

                -- HS2: игрок уже не этот пилл (сменил пилл / стал выжившим) — камеру отпускаем
                if not ent.formTable or not isfunction(ent.formTable.OM_cameratable) then
                    HS2_PillCamReleaseLater()
                    return
                end

                local currentOMTable = ent.formTable.OM_cameratable(ply, ent)
                if not currentOMTable then return end

                if lastID ~= currentOMTable.id then
                    lastID = currentOMTable.id
                    transitionStart = CurTime()
                    lastOrigin = lastOrigin or pos
                    lastFOV = lastFOV or fov
                end

                if transitionTime ~= currentOMTable.transition then
                    transitionTime = currentOMTable.transition
                end

                local up = ang:Up() * currentOMTable.startoffset.z
                local right = ang:Right() * currentOMTable.startoffset.x
                local forward = ang:Forward() * currentOMTable.startoffset.y
                local startpos = ply:GetPos() + up + right + forward
                if currentOMTable.bonecenter then
                    local boneID = ent:GetPuppet():LookupBone(currentOMTable.bonecenter)
                    local bonePos, boneAng = ent:GetPuppet():GetBonePosition(boneID)
                    startpos = bonePos + up + right + forward
                end

                if pk_pills.convars.cl_thirdperson:GetBool() then
                    local dist = currentOMTable.dist
                    local offset = ang:Forward() * -dist

                    local tr = util.TraceHull({
                        start = startpos,
                        endpos = startpos + offset,
                        filter = ent.camTraceFilter,
                        mins = Vector(-5, -5, -5),
                        maxs = Vector(5, 5, 5),
                        mask = MASK_VISIBLE
                    })

                    local targetOrigin = tr.HitPos
                    local targetFOV = currentOMTable.fov

                    local t = math.Clamp((CurTime() - transitionStart) / transitionTime, 0, 1)

                    local smoothOrigin = LerpVector(t, lastOrigin, targetOrigin)
                    local smoothFOV = Lerp(t, lastFOV, targetFOV)

                    lastOrigin = smoothOrigin
                    lastFOV = smoothFOV

                    return {
                        origin = smoothOrigin,
                        angles = ang,
                        fov = smoothFOV,
                        drawviewer = true
                    }
                end
            end)
        end)
    end)

    -- Enhanced CLIENT-SIDE jumpscare with neck-breaking effects
    net.Receive('bon_jumpscare_gen', function()
        local ent = net.ReadEntity()
        local state = net.ReadBool()
        local startTime = CurTime()

        local hookID = "sbon_jumpscare_gen_" .. LocalPlayer():SteamID()
        local effectsHookID = "sbon_jumpscare_effects_" .. LocalPlayer():SteamID()

        hook.Add('CalcView', hookID, function(ply, pos, angles, fov)
            if not IsValid(ply) or not ply:Alive() or not IsValid(ent) or not state then
                hook.Remove('CalcView', hookID)
                hook.Remove('RenderScreenspaceEffects', effectsHookID)
                if IsValid(ply) then
                    ply:RemoveFlags(FL_NOTARGET)
                    ply:Freeze(false)
                    ply:DrawViewModel(true)
                end
                return
            end

            local cam = ent:GetAttachment(ent:LookupAttachment('camera'))
            if not cam then 
                hook.Remove('CalcView', hookID) 
                hook.Remove('RenderScreenspaceEffects', effectsHookID)
                return 
            end

            ply:AddFlags(FL_NOTARGET)
            ply:Freeze(true)
            ply:DrawViewModel(false)

            local lerpFactor = math.Clamp((CurTime() - startTime) / 0.7, 0, 1)
            
            local targetFOV = 60 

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

        -- Enhanced screen effects for neck-breaking scene
        hook.Add("RenderScreenspaceEffects", effectsHookID, function()
            if not IsValid(ent) or not state then
                hook.Remove("RenderScreenspaceEffects", effectsHookID)
                return
            end

            local timeSinceStart = CurTime() - startTime
            
            -- Neck-breaking effects start after 3.25 seconds
            if timeSinceStart >= 3.25 then
                local effectTime = timeSinceStart - 3.25 
                
                if effectTime <= 0.1 then
                    -- Initial flash effect
                    local flashIntensity = 1 - (effectTime / 0.1) 
                    
                    DrawColorModify({
                        ["$pp_colour_brightness"] = flashIntensity * 0.3,
                        ["$pp_colour_contrast"] = 1 + flashIntensity * 0.5,
                        ["$pp_colour_colour"] = 1,
                        ["$pp_colour_addr"] = flashIntensity * 0.8, 
                        ["$pp_colour_addg"] = 0,
                        ["$pp_colour_addb"] = 0,
                        ["$pp_colour_mulr"] = 1 + flashIntensity * 0.5,
                        ["$pp_colour_mulg"] = 1 - flashIntensity * 0.3,
                        ["$pp_colour_mulb"] = 1 - flashIntensity * 0.3
                    })
                    
                else
                    -- Sustained dark/horror effect
                    local constantIntensity = 0.8 
                    
                    -- Motion blur for disorientation
                    DrawMotionBlur(0.15, constantIntensity * 0.9, 0.01)
                    
                    -- Dark, desaturated look
                    DrawColorModify({
                        ["$pp_colour_brightness"] = -constantIntensity * 0.25,
                        ["$pp_colour_contrast"] = 1 + constantIntensity * 0.4,
                        ["$pp_colour_colour"] = 1 - constantIntensity * 0.7, 
                        ["$pp_colour_addr"] = constantIntensity * 0.15,
                        ["$pp_colour_addg"] = 0,
                        ["$pp_colour_addb"] = 0,
                        ["$pp_colour_mulr"] = 1 + constantIntensity * 0.15,
                        ["$pp_colour_mulg"] = 1 - constantIntensity * 0.2,
                        ["$pp_colour_mulb"] = 1 - constantIntensity * 0.2
                    })
                    
                    -- Bloom effect for eerie glow
                    DrawBloom(0.7, constantIntensity * 2.2, 9, 9, 1, 1, 1, 1, 1)
                end
            end
        end)
    end)

    -- Cleanup functions for proper effect removal
    net.Receive("bon_jumpscare_cleanup", function()
        local ent = net.ReadEntity()
        local state = net.ReadBool()
        
        local hookID = "sbon_jumpscare_gen_" .. LocalPlayer():SteamID()
        local effectsHookID = "sbon_jumpscare_effects_" .. LocalPlayer():SteamID()
        
        hook.Remove("CalcView", hookID)
        hook.Remove("RenderScreenspaceEffects", effectsHookID)
        
        local ply = LocalPlayer()
        if IsValid(ply) then
            ply:RemoveFlags(FL_NOTARGET)
            ply:DrawViewModel(true)
        end
        
        print("[BON PILL DEBUG CLIENT] Jumpscare cleaned up")
    end)

    net.Receive("bon_emergency_cleanup", function()
        local ent = net.ReadEntity()
        
        local ply = LocalPlayer()
        local hookID = "sbon_jumpscare_gen_" .. ply:SteamID()
        local effectsHookID = "sbon_jumpscare_effects_" .. ply:SteamID()
        
        hook.Remove("CalcView", hookID)
        hook.Remove("RenderScreenspaceEffects", effectsHookID)
        
        if IsValid(ply) then
            ply:RemoveFlags(FL_NOTARGET)
            ply:DrawViewModel(true)
        end
        
        print("[BON PILL DEBUG CLIENT] Emergency cleanup completed")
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

BonStepSound = function(ent, running)
    if not IsValid(ent) or (ent.stealthDuration or 0) >= CurTime() then return false end
    local sounds = running
        and {"dark/bon/bon_runstep1.wav", "dark/bon/bon_runstep2.wav", "dark/bon/bon_runstep3.wav", "dark/bon/bon_runstep4.wav"}
        or {"dark/bon/bon_walkstep1.wav", "dark/bon/bon_walkstep2.wav", "dark/bon/bon_walkstep3.wav", "dark/bon/bon_walkstep4.wav", "dark/bon/bon_walkstep5.wav"}
    AdvancedPillSound({stringe = sounds, pitchPercent = 100, soundLevel = 67}, ent)
    ent.HS2_LastStepSound = CurTime()
    return true
end

local function bonjackietien_jumpscare(ply, ent, duration, customanimstuff)
    if not ent.IsInJumpscare then ent.IsInJumpscare = 0 end
    if ent.IsInJumpscare >= CurTime() then return end

    local jumpscare_entity = nil

    for _, ent2 in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 70)) do
        if HS2_PillSkipTarget and HS2_PillSkipTarget(ent2, ply) then continue end -- HS2: только живые выжившие
        if (ent2:IsPlayer() or ent2:IsNextBot() or ent2:IsNPC()) and ent2:Health() >= 0.1 then
            if ent2 == ply then continue end
            if ent2:IsPlayer() and ent2:Team() == TEAM_SPECTATOR then continue end

            if IsValid(ent2) then
                jumpscare_entity = ent2
                break
            end
        end
    end

    if jumpscare_entity ~= nil then
        if HS2_PillFinisherGate and not HS2_PillFinisherGate(ply, ent, jumpscare_entity, duration) then return end
        jumpscare_entity:SetPos(ply:GetPos() + ent:GetPuppet():GetForward() * 75)

        local targetAngle = (ply:GetPos() - jumpscare_entity:GetPos()):Angle()

        targetAngle.p = 0
        targetAngle.r = 0

        jumpscare_entity:SetAngles(targetAngle)

        ply:SetNWInt("DisableMovement_jumpscare_pill_bon", duration+CurTime())
        jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_bon", duration+CurTime())

        ent.IsInJumpscare = CurTime() + duration

        local puppet = ent:GetPuppet()

        if jumpscare_entity:IsPlayer() then
            net.Start('bon_jumpscare_gen')
            net.WriteEntity(puppet)
            net.WriteBool(true)
            net.Send(jumpscare_entity)
        else
            jumpscare_entity:NextThink(duration+0.1+CurTime())
        end

        timer.Simple(duration, function()
            if !(IsValid(jumpscare_entity)) or !IsValid(ent) then return end

            if jumpscare_entity:IsPlayer() then
                jumpscare_entity:Kill(ply)

                net.Start('bon_jumpscare_gen')
                net.WriteEntity(puppet)
                net.WriteBool(false)
                net.Send(jumpscare_entity)
            else
                jumpscare_entity:TakeDamage(1e9, ply)
            end
        end)

        customanimstuff()
    end
end

hook.Add("SetupMove", "DisablePlayerMovement_bon", function(ply, mv, cmd)
    if ply:GetNWInt("DisableMovement_jumpscare_pill_bon") >= CurTime() then
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        mv:SetUpSpeed(0)
        mv:SetButtons(0)
    end
end)

pk_pills.packStart("Walten files", "PIll_bon_ds", "pills/PIll_bon_ds.png")

pk_pills.register('PIll_bon_ds', {

    printName='bon',
        
    model="models/gentoi/walterfiles/bon.mdl",
        
    modelScale='1.0',
        
    noragdoll = true,
    muteSteps = true,
    specialthinkcode = true,
    _bon_pill_ds = "IT\'S BONNET",
        
    anims={
        default={
            idle="idle",
            run="run",
            walk="walk",
            jumpscare="kill",
            crouch = "Crouch",
            crouch_walk = "CrawlMovement"
        },
        ShouldMoveRotate={
            idle= function(ent) 
                if ent:GetNWBool("Shiftlock") then return 'shiftlock' end
                if ent:GetPillUser():IsOnGround() then
                    return 'notanything'
                else
                    return 'notshftlock'
                end
            end,
            Crouch= function(ent) 
                if ent:GetNWBool("Shiftlock") then return 'shiftlock' end
                if ent:GetPillUser():IsOnGround() then
                    return 'notanything'
                else
                    return 'notshftlock'
                end
            end,
            CrawlMovement= function(ent)
                if ent:GetNWBool("Shiftlock") then return 'shiftlock' end
                return 'notshftlock'
            end,
            run= function(ent)
                if ent:GetNWBool("Shiftlock") then return 'shiftlock' end
                return 'notshftlock'
            end,
            walk= function(ent)
                if ent:GetNWBool("Shiftlock") then return 'shiftlock' end
                return 'notshftlock'
            end,
        },

        ShouldAlternate={
        },
    },
        

    OM_cameratable = function(ply,ent)
        local basetable =  {
            startoffset = Vector(35,0,35),  -- left-up, front-back, up-down
            dist=100,
            fov = 80,
            id = 0,
            transition = 2,
            bonecenter = "LowerTorso",
        }
        return basetable
    end,
        
    sounds={
        jumpscares = "dark/bon/bon_kill.wav"
    },

    type='ply',

    camera={
        offset = Vector(0, 0, 75),
        dist=135,
    },
        
    health=2000,
    
    movePoseMode="xy",
    aim={
        xPose="aim_yaw",
        yPose="aim_pitch",
        nocrosshair = true
    },
        
    canAim=function(ply,ent) return ent.active end,    

    HandleAnimEvent_gen = function(ply, ent, event)
        if event == "Step" and IsValid(ent) and IsValid(ent:GetPuppet()) then
            local seq = ent:GetPuppet():GetSequenceName(ent:GetPuppet():GetSequence())
            if seq == "walk" or seq == "CrawlMovement" then
                BonStepSound(ent, false)
            elseif seq == "run" then
                BonStepSound(ent, true)
            end
        end
    end,

    attack = {
        mode = 'trigger',
        func = function(ply, ent)
            local dur = ent:GetPuppet():SequenceDuration(ent:GetPuppet():LookupSequence("kill"))
            bonjackietien_jumpscare(
                ply,
                ent,
                dur,
                function()
                    ent:PillSound('jumpscares')
                    ent:PillAnim('jumpscare')
                end
            )
        end
    },

    attack2 = {
        mode = 'trigger',
        func = function(ply, ent)

        end
    },

    noragdoll=true,

    use_bonz=function(ply,ent)
        --[[
        if not ent.jumpscareduratino then ent.jumpscareduratino = -1 end
        if not ent.clickingminigame then ent.clickingminigame = -1 end

        if ent.clickingminigame-CurTime() < 0 then return end

        local current_Bon_bonClicking_ds = ent:GetNWInt("Bon_bonClicking_ds", 0)
        ent:SetNWInt("Bon_bonClicking_ds", current_Bon_bonClicking_ds + 1)]]

    end,

    reload=function(ply,ent)
        --[[
        if not ent.stealthCooldown then ent.stealthCooldown = 0 end

        if ent.stealthDuration >= CurTime() then
            ply:ChatPrint("You must wait ".. math.Round(ent.stealthCooldown - CurTime(), 1) .. " second before you can use stealthiness again. Ability lasts " .. math.Round(ent.stealthDuration - CurTime(), 1) .. " seconds. ")
            return
        end

        if ent.stealthCooldown >= CurTime() then
            ply:ChatPrint("You must wait ".. math.Round(ent.stealthCooldown - CurTime(), 1) .. " second before you can use stealthiness again.")
            return
        end

        ent.stealthDuration = CurTime() + 60
        ent.stealthCooldown = ent.stealthDuration + 30]]


                if SERVER then
                    if ent:GetNWBool("Shiftlock") then
                        ent:SetNWBool("Shiftlock", false)
                    else
                        ent:SetNWBool("Shiftlock", true)
                    end
                end
    end,

    flashlight = function(ply, ent)


    end,

    ActivateKeybind_noodles_bon = function(ply, ent, button)
        if button == KEY_1 then
            if not ent.stealthDuration then ent.stealthDuration = 0 end

            if ent.stealthDuration >= CurTime() then
                return
            end

            local soundgo = {
                [0] = "dark/bon/BONsound1.mp3",
                [1] = "dark/bon/BONsound2.mp3",
                [2] = "dark/bon/BONsound3.mp3"
            }

            local key = math.random(0,2)

            if soundgo[key] ~= nil then
                local duration = SoundDuration(soundgo[key])

                ent.VoiceLineDelay = CurTime() + duration

                AdvancedPillSound(
                    {
                        stringe = soundgo[key],
                    },
                    ent
                )
            end

        end
    end,
        
    jump = function(ply, ent) end,

    bon_gentoi_stats = {
        moveSpeed = {
            walk = 64,
            run = 420,
            ducked= 64,
            jumppower= 0,
        },
    },

    think_n_bon = function(ply, ent)

        local speed = {
            ['walk'] = GetConVar("GentoiPills_normalbon_walkspeed"):GetFloat(),
            ['run'] = GetConVar("GentoiPills_normalbon_runspeed"):GetFloat(),
            ['ducked'] = GetConVar("GentoiPills_normalbon_crouchspeed"):GetFloat(),
            ['jumppower'] = GetConVar("GentoiPills_normalbon_jumppower"):GetFloat()
        }

        if IsValid(ply) and IsValid(ent) then
            ply:SetWalkSpeed(speed["walk"])
            ply:SetRunSpeed(speed["run"])
            ply:SetCrouchedWalkSpeed(speed["ducked"])
            ply:SetJumpPower(speed["jumppower"])
        end

        local puppet = ent:GetPuppet()
        if ent.jumpscarenetity then
            if IsValid( ent.jumpscarenetity ) then 
                if ent.clickingminigame-CurTime() > 0 then 
                    ent.jumpscarenetity:SetPos(puppet:GetPos() + puppet:GetForward() * 70)
                end
            end
        end
    end,

    onRemove = function(ent)
        if SERVER then
            print("[BON PILL DEBUG] Pill entity is being removed, cleaning up...")
            
            -- Remove CCTV camera
            RemoveCCTVCamera(ent)
            
            -- Cleanup any jumpscares
            for _, ply in pairs(player.GetAll()) do
                if IsValid(ply) then
                    -- Remove movement restrictions
                    ply:SetNWInt("DisableMovement_jumpscare_pill_bon", 0)
                    
                    -- Cleanup client effects
                    net.Start("bon_emergency_cleanup")
                    net.WriteEntity(ent:GetPuppet() or ent)
                    net.Send(ply)
                    
                    print("[BON PILL DEBUG] Cleaned up jumpscare state for " .. ply:Nick())
                end
            end
            
            print("[BON PILL DEBUG] Pill cleanup completed")
        end
    end
})