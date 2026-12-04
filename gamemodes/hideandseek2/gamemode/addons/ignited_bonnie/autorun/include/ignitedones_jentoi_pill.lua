-- HS2: настройки Rushdown из P-меню (shared.lua HS2_DEFAULTS_GEAR)
function HS2_BonnieRushTime() local cv = GetConVar("hs2_bonnie_rush_time") return cv and cv:GetFloat() or 3 end
function HS2_BonnieRushCD() local cv = GetConVar("hs2_bonnie_rush_cd") return cv and cv:GetFloat() or 25 end
function HS2_BonnieRushU()
    local cv = GetConVar("hs2_bonnie_rush_kmh")
    return HS2_KmhToU and HS2_KmhToU(cv and cv:GetFloat() or 55) or 600
end

hook.Add("OnEntityCreated", "ignitedones_gentoi_iniatlize", function(ent)
    timer.Simple(0.01, function()
        if !IsValid(ent) then return end
        if ent:GetClass() ~= "pill_ent_costume" then return end

        if not ent.formTable or not ent.GetPuppet then return end -- HS2: Lua-часть костюма ещё не готова
        do
            local PuppetEntity = ent:GetPuppet()
            local entityply = ent:GetPillUser()

            if ent.formTable.ignitedones_jentoi_pill_init then
                -- r21: pass the pill arguments directly, without the form table as self.
                ent.formTable.ignitedones_jentoi_pill_init(entityply, ent, PuppetEntity)

                local self = ent
                ent.Think = function()
                    local ply = self:GetPillUser()
                    local puppet = self:GetPuppet()
                    if not IsValid(puppet) or not IsValid(ply) then return end
                    local vel = ply:GetVelocity():Length()
                    local rushNow = self:GetNWFloat("BonnieRushdown_Gentoi_Duration") > CurTime()

                    if SERVER then
                        local anims = table.Copy(self.formTable.anims.default or {})
                        table.Merge(anims, (IsValid(ply:GetActiveWeapon()) and self.formTable.anims[ply:GetActiveWeapon():GetHoldType()]) or (self.forceAnimSet and self.formTable.anims[self.forceAnimSet]) or {})
                        local anim
                        local overrideRate

                        if (not self.anim or not anims[self.anim]) then
                            self.animFreeze = nil
                            self.animStart = nil
                        end

                        -- HS2: скорость задаёт ignitedones_gentoi_think (конвары режима), здесь не трогаем

                        if self.anim and anims[self.anim] then
                            anim = anims[self.anim]
                            overrideRate = anims[self.anim .. "_rate"] or 1
                            local cycle = puppet:GetCycle()

                            if not self.animStart then
                                if cycle == 1 or (self.animCycle and self.animCycle > cycle) or (string.lower(anim) ~= string.lower(puppet:GetSequenceName(puppet:GetSequence()))) then
                                    self.anim = nil
                                    self.animCycle = nil
                                    if self.animFreeze then self.animFreeze = nil end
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
                                if rushNow and vel > 10 then
                                    anim = anims["run"] or anims["walk"] or anims["idle"]
                                elseif vel > (ply:GetWalkSpeed() + ply:GetRunSpeed()) / 2 then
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

                        if self.formTable.movePoseMode then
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
                                else
                                    puppet:SetPoseParameter("move_x", 0)
                                    puppet:SetPoseParameter("move_y", 0)
                                    puppet:SetPoseParameter("move_yaw", 0)
                                    puppet:SetPoseParameter("move_scale", 0)
                                end
                            end
                        end

                        if self.formTable.aim then
                            if self.formTable.aim.xPose then
                                local yaw = math.AngleDifference(ply:EyeAngles().y, self:GetAngles().y)
                                if self.formTable.aim.xInvert then yaw = -yaw end
                                puppet:SetPoseParameter(self.formTable.aim.xPose, yaw)
                            end
                            if self.formTable.aim.yPose then
                                local pitch = math.AngleDifference(ply:EyeAngles().p, self:GetAngles().p)
                                if self.formTable.aim.yInvert then pitch = -pitch end
                                puppet:SetPoseParameter(self.formTable.aim.yPose, pitch)
                            end
                        end

                        if not ply:IsOnGround() and ply:WaterLevel() == 0 and self.formTable.glideThink then
                            self.formTable.glideThink(ply, self)
                        end
                        if not ply:IsOnGround() and not self.touchingWater and ply:WaterLevel() > 0 and self.formTable.land then
                            self.formTable.land(ply, self)
                        end

                        self.touchingWater = ply:WaterLevel() > 1
                        if (self.formTable.damageFromWater and self.touchingWater) then
                            if self.formTable.damageFromWater == -1 then ply:Kill()
                            else ply:TakeDamage(self.formTable.damageFromWater) end
                        end

                        if ply:KeyDown(IN_ATTACK) and self.formTable.attack and self.formTable.attack.mode == "tick" then
                            self.formTable.attack.func(ply, self, self.formTable.attack)
                        end
                        if ply:KeyDown(IN_ATTACK2) and self.formTable.attack2 and self.formTable.attack2.mode == "tick" then
                            self.formTable.attack2.func(ply, self, self.formTable.attack2)
                        end

                        if ply:KeyDown(IN_ATTACK) and self.formTable.attack and self.formTable.attack.mode == "auto" then
                            if not self.formTable.aim then self:PillLoopSound("attack") else self:PillLoopStop("attack") end
                            if (not self.lastAttack or (self.formTable.attack.interval or self.formTable.attack.delay) < CurTime() - self.lastAttack) then
                                self.formTable.attack.func(ply, self, self.formTable.attack)
                                self.lastAttack = CurTime()
                            end
                        else
                            self:PillLoopStop("attack")
                        end

                        if ply:KeyDown(IN_ATTACK2) and self.formTable.attack2 and self.formTable.attack2.mode == "auto" then
                            if not self.formTable.aim then self:PillLoopSound("attack2") else self:PillLoopStop("attack2") end
                            if not self.lastAttack2 or (self.formTable.attack2.interval or self.formTable.attack2.delay) < CurTime() - self.lastAttack2 then
                                self.formTable.attack2.func(ply, self, self.formTable.attack2)
                                self.lastAttack2 = CurTime()
                            end
                        else
                            self:PillLoopStop("attack2")
                        end

                        if self:GetChargeTime() ~= 0 then
                            if ply:OnGround() then
                                local charge = self.formTable.charge
                                local angs = ply:EyeAngles()
                                self:PillAnimTick("charge_loop")
                                local hit_ent = ply:TraceHullAttack(ply:EyePos(), ply:EyePos() + angs:Forward() * 100, Vector(-20, -20, -20), Vector(20, 20, 20), charge.dmg, DMG_CRUSH, 1, true)
                                if IsValid(hit_ent) then
                                    self:PillAnim("charge_hit", true)
                                    self:PillSound("charge_hit")
                                    self:SetChargeTime(0)
                                    self:PillLoopStop("charge")
                                end
                            else
                                self:SetChargeTime(0)
                                self:PillLoopStop("charge")
                            end
                        end

                        if self.formTable.cloak then
                            local cloak = self.formTable.cloak
                            if self.iscloaked then
                                local cloakamt = self:GetCloakLeft()
                                if cloakamt ~= -1 then
                                    cloakamt = cloakamt - FrameTime()
                                    if cloakamt < 0 then cloakamt = 0 self:ToggleCloak() end
                                    self:SetCloakLeft(cloakamt)
                                end
                            else
                                local cloakamt = self:GetCloakLeft()
                                if cloakamt ~= -1 and cloakamt < cloak.max then
                                    cloakamt = cloakamt + FrameTime() * cloak.rechargeRate
                                    if cloakamt > cloak.max then cloakamt = cloak.max end
                                    self:SetCloakLeft(cloakamt)
                                end
                            end
                            local color = self:GetPuppet():GetColor()
                            if self.iscloaked then
                                if color.a > 0 then color.a = color.a - 5 self:GetPuppet():SetColor(color) end
                            else
                                if color.a < 255 then color.a = color.a + 5 self:GetPuppet():SetColor(color) end
                            end
                            if IsValid(self.wepmdl) and self.wepmdl:GetColor().a ~= color.a then self.wepmdl:SetColor(color) end
                        end

                        if not self.formTable.hideWeapons then
                            local realWep = self:GetPillUser():GetActiveWeapon()
                            if IsValid(realWep) and realWep:GetModel() ~= "" then
                                if realWep.pill_attachment then
                                    if IsValid(self.wepmdl) then self.wepmdl:Remove() end
                                    self.wepmdl = ents.Create("pill_attachment_wep")
                                    self.wepmdl:SetParent(self:GetPuppet())
                                    self.wepmdl:SetModel(realWep:GetModel())
                                    self.wepmdl.attachment = realWep.pill_attachment
                                    self.wepmdl:Spawn()
                                    if realWep.pill_offset then self.wepmdl:SetWepOffset(realWep.pill_offset) end
                                    if realWep.pill_angle then self.wepmdl:SetWepAng(realWep.pill_angle) end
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
                        if self:GetPillUser() ~= LocalPlayer() or true then puppet:SetNoDraw(false) end
                        local realWep = self:GetPillUser():GetActiveWeapon()
                        if IsValid(realWep) and realWep:GetModel() ~= "" and not realWep:GetNoDraw() then realWep:SetNoDraw(true) end
                    end

                    if SERVER then
                        puppet:SetPos(ply:GetPos())
                        self:SetAngles(ply:GetAngles())
                    else
                        puppet:SetRenderOrigin(ply:GetPos())
                    end

                    if vel > 0 or math.abs(math.AngleDifference(puppet:GetAngles().y, ply:EyeAngles().y)) > 350 or self:GetNWBool('clientsideshould') then
                        local angs = ply:EyeAngles()
                        angs.p = 0
                        if SERVER then puppet:SetAngles(angs) else puppet:SetRenderAngles(angs) end
                    end

                    self:NextThink(CurTime())
                    return true
                end
            end
        end

        if ent.formTable.HandleAnimEvent_g_ignitedones then
            local PuppetEntity = ent:GetPuppet()
            local entityply = ent:GetPillUser()
            if IsValid(PuppetEntity) then
                function PuppetEntity:AcceptInput(inputName, activator, caller, data)
                    -- r98: legacy packs deliver model events through AcceptInput too.
                    ent.formTable.HandleAnimEvent_g_ignitedones(entityply, ent, inputName)
                    return true
                end
                -- r92: model QC events arrive through HandleAnimEvent, not AcceptInput.
                function PuppetEntity:HandleAnimEvent(event, eventTime, cycle, eventType, options)
                    local eventName = isstring(options) and options or tostring(event)
                    ent.formTable.HandleAnimEvent_g_ignitedones(entityply, ent, eventName)
                    return true
                end
            end
        end
    end)
end)

hook.Add("Think", "ignitedones_gentoi_think", function()
    for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
        if !IsValid(ent) or not ent.formTable or not ent.GetPillUser then continue end -- HS2: Lua-часть костюма ещё не готова
        if not ent.formTable.ignitedones_gentoi_think then continue end -- HS2: чужие пиллы не трогаем
        local ply = ent:GetPillUser()
        local puppet = ent:GetPuppet()
        if not IsValid(puppet) or not IsValid(ply) then continue end
        do
            ent.formTable.ignitedones_gentoi_think(ply, ent)
        end
    end
end)

if SERVER then
    AddCSLuaFile()
    util.AddNetworkString('ignited_jumpscare_gen')
else
    hook.Add("PostDrawOpaqueRenderables","IgnitedCharacters_NoDraw",function()
        for _,ent in ipairs(ents.FindByClass("prop_ragdoll")) do -- HS2: не ents.GetAll() каждый кадр
            if !IsValid(ent) then continue end
            local endTime = ent:GetNWFloat("IgnitedCharacters_NoDraw", 0)
            if endTime > CurTime() and ent:GetNWEntity("IgnitedCharacters_nodrawply", 0) == LocalPlayer() then
                if not ent.IgnitedCharacters_NoDraw_gent then ent.IgnitedCharacters_NoDraw_gent = true ent:SetNoDraw(true) end
            else
                if ent.IgnitedCharacters_NoDraw_gent then ent.IgnitedCharacters_NoDraw_gent = false ent:SetNoDraw(false) end
            end
        end
    end)

    surface.CreateFont("IB_Num",    { font = "Roboto", size = 78, weight = 900, antialias = true })
    surface.CreateFont("IB_Status", { font = "Roboto", size = 64, weight = 900, antialias = true })
    surface.CreateFont("IB_Key",    { font = "Roboto", size = 80, weight = 900, antialias = true })
    surface.CreateFont("IB_Tag",    { font = "Roboto", size = 23, weight = 700,  antialias = true })

    local IB_BG      = Color(10, 14, 30, 235)
    local IB_BLUE    = Color(45, 80, 175, 255)
    local IB_BLUE_HI = Color(70, 120, 230, 255)
    local IB_RED     = Color(210, 35, 35, 255)
    local IB_GRAY    = Color(90, 95, 110, 220)
    local IB_TEXT    = Color(230, 238, 255, 255)

    local function IBCircleFilled(cx, cy, r, col, seg)
        seg = seg or 64
        local pts = {}
        for i = 0, seg - 1 do
            local a = math.rad(i * 360 / seg)
            pts[#pts + 1] = { x = cx + math.cos(a) * r, y = cy + math.sin(a) * r }
        end
        surface.SetDrawColor(col)
        surface.DrawPoly(pts)
    end

    hook.Add("HUDPaint", "gentoi_ignitedbonnie_hud", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local pillentity = ply.pk_pill_ent
        if not IsValid(pillentity) then return end
        if not pillentity.GetPuppet then return end
        if not IsValid(pillentity:GetPuppet()) then return end
        if not pillentity.formTable then return end
        if not pillentity.formTable.ignitedCharacter_gent then return end

        local S = ScreenScale(1)
        local R = 40 * S
        local cx = 40 * S + R
        local cy = ScrH() - 40 * S - R
        local t = CurTime()

        local rushEnabled = pillentity:GetNWBool("GentoiPills_ignitedbonnie_Rushdown")
        local keyName = HS2_KeyName and HS2_KeyFor and HS2_KeyName(HS2_KeyFor(ply, "hs2_key_pill_r")) or "R" -- HS2: клавиша по бинду
        local activeEnd   = pillentity:GetNWFloat("BonnieRushdown_Gentoi_Duration")
        local cdEnd       = pillentity:GetNWFloat("BonnieRushdown_Gentoi_cooldown")
        local cdMax       = pillentity:GetNWFloat("BonnieRushdown_Gentoi_cooldown_max")

        local phase, frac, ringCol, tagCol

        if not rushEnabled then
            phase = "off"
            frac = 0
            ringCol = IB_GRAY
            tagCol = IB_GRAY
        elseif activeEnd > t then
            phase = "active"
            frac = 1
            ringCol = IB_BLUE_HI
            tagCol = IB_BLUE_HI
        elseif cdEnd > t then
            phase = "cooldown"
            frac = (cdMax and cdMax > 0) and math.Clamp((cdEnd - t) / cdMax, 0, 1) or 0
            ringCol = IB_RED
            tagCol = IB_RED
        else
            phase = "ready"
            frac = 0
            ringCol = nil
            tagCol = IB_BLUE
        end

        local Rin = R - 3 * S
        draw.NoTexture()

        if phase == "ready" then
            local p = math.sin(t * 3) * 0.5 + 0.5
            IBCircleFilled(cx, cy, R, Color(math.floor(30 + 40 * p), math.floor(55 + 55 * p), math.floor(120 + 90 * p), math.floor(200 + 55 * p)))
        else
            IBCircleFilled(cx, cy, R, ringCol)
        end

        IBCircleFilled(cx, cy, Rin, IB_BG)

        if phase == "cooldown" then
            local fill = math.Clamp(1 - frac, 0, 1)
            if fill > 0 then
                local redH = 2 * Rin * fill
                draw.NoTexture()
                render.SetScissorRect(cx - Rin, cy - Rin, 2 * Rin, redH, true)
                draw.NoTexture()
                IBCircleFilled(cx, cy, Rin, IB_RED)
                render.SetScissorRect(0, 0, 0, 0, false)
            end
        end

        if phase == "active" or phase == "cooldown" then
            local rem = (phase == "active") and (activeEnd - t) or (cdEnd - t)
            draw.SimpleTextOutlined(tostring(math.ceil(math.max(0, rem))), "IB_Num", cx, cy - 2 * S, IB_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, Color(0, 0, 0, 255))
        elseif phase == "ready" then
            draw.SimpleTextOutlined(HS2_TR("ГОТОВО", "READY", "PRONTO", "LISTO"), "IB_Status", cx, cy - 2 * S, IB_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, Color(0, 0, 0, 255))
        else
            draw.SimpleTextOutlined(HS2_TR("ВЫКЛ", "OFF", "DESLIGADO", "DESACTIVADO"), "IB_Status", cx, cy - 2 * S, IB_GRAY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, Color(0, 0, 0, 255))
        end

        draw.SimpleText(HS2_TR("РУШДАУН", "RUSHDOWN", "RUSHDOWN", "RUSHDOWN"), "IB_Tag", cx, cy + R * 0.62, tagCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleTextOutlined(keyName, #keyName > 1 and "IB_Tag" or "IB_Key", cx + R * 0.72, cy - R * 0.72, IB_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, Color(0, 0, 0, 255))
    end)
	
	    -- ========================================================================
    -- МОРГАНИЕ ГЛАЗ IGNITED BONNIE
    -- Сервер ставит NW-окно мерцания и играет звук замыкания; клиент в это окно
    -- стробит свет из attachment RightEye/LeftEye и сыпет искры.
    -- ========================================================================

    local EYE_FLARE = Material("effects/blueflare1")
    local EYE_CORE  = Material("sprites/light_glow02_add")
    local EYE_LIGHT_TEXTURE = "effects/flashlight001"
    local EYE_LIGHT_MAX = 3
    local eyeLights = {}

    local function EyeLightSupported()
        local c = GetConVar("mat_supportflashlight")
        return (not c or c:GetInt() ~= 0) and render.SupportsPixelShaders_2_0()
    end

    local function EyeLightFor(ent)
        local pt = eyeLights[ent]
        if pt and pt:IsValid() then return pt end
        pt = ProjectedTexture()
        if not pt then return nil end
        pt:SetTexture(EYE_LIGHT_TEXTURE)
        pt:SetNearZ(4)
        pt:SetEnableShadows(true)
        pt:SetShadowFilter(0.1)
        pt:SetColor(Color(255, 18, 12))
        eyeLights[ent] = pt
        return pt
    end

    local function KillEyeLight(ent)
        local pt = eyeLights[ent]
        if pt and pt:IsValid() then pt:Remove() end
        eyeLights[ent] = nil
    end

    local function EyeLightFar(ent, puppet, pos, ang, far)
        local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
        local spread = math.tan(math.rad(58 * 0.5)) * 0.7
        local best = 0
        for _, dir in ipairs({ fwd, fwd + right * spread, fwd - right * spread, fwd + up * spread, fwd - up * spread }) do
            dir = dir:GetNormalized()
            local tr = util.TraceLine({ start = pos, endpos = pos + dir * far, filter = { ent, puppet }, mask = MASK_SOLID_BRUSHONLY })
            best = math.max(best, tr.Fraction * far)
            if best >= far then break end
        end
        return math.Clamp(best + 64, 64, far)
    end

    local function CollectEyeCandidates(now, mePos, drawSprites)
        local candidates = {}
        for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
            if not IsValid(ent) then continue end
            if not ent.formTable or ent.formTable.ignitedCharacter_gent ~= "IgnitedBonnie" then continue end

            local puppet = ent:GetPuppet()
            if not IsValid(puppet) then continue end
            local distSq = puppet:GetPos():DistToSqr(mePos)
            if distSq > 3000 * 3000 then continue end

            local flickering = ent:GetNWFloat("BonnieEyeFlicker_Gentoi_End", 0) > now
            local strobe = math.sin(now * 43.0 + ent:EntIndex()) * 0.6
                         + math.sin(now * 91.0 + ent:EntIndex() * 1.7) * 0.4
            if flickering and strobe <= -0.25 then continue end

            local rushing = ent:GetNWBool("GentoiPills_ignitedbonnie_Rushdown", false)
            local distant = distSq > 650 * 650
            local glint = rushing or distant
            local bright = flickering and (0.75 + 0.25 * math.sin(now * 120.0)) or 0.38
            if glint then bright = math.max(bright, 0.75) end
            local coreSize = (flickering and 7 or 5) * (glint and 1.45 or 1)
            local flareSize = (flickering and 26 or 18) * (glint and 1.7 or 1)
            local eyes = {}
            for _, attName in ipairs({ "RightEye", "LeftEye" }) do
                local attId = puppet:LookupAttachment(attName)
                if attId and attId > 0 then
                    local att = puppet:GetAttachment(attId)
                    if att and att.Pos then
                        eyes[#eyes + 1] = att
                        if drawSprites then
                            render.SetMaterial(EYE_CORE)
                            render.DrawSprite(att.Pos, coreSize * bright, coreSize * bright, Color(255, glint and 110 or 60, glint and 85 or 45, 245))
                            render.SetMaterial(EYE_FLARE)
                            render.DrawSprite(att.Pos, flareSize * bright, flareSize * bright, Color(255, 24, 18, flickering and 220 or (glint and 195 or 150)))
                        end
                    end
                end
            end
            if #eyes == 0 then continue end

            local mid = Vector(0, 0, 0)
            for _, att in ipairs(eyes) do mid = mid + att.Pos end
            mid = mid * (1 / #eyes)
            local head = puppet:LookupBone("ValveBiped.Bip01_Head1") or puppet:LookupBone("Head")
            local forward = puppet:GetForward()
            local matrix = head and puppet:GetBoneMatrix(head)
            if matrix then
                -- This rig is Y-up, so its visual forward axis is local +Z (matrix Up).
                local axis = matrix:GetUp()
                if axis:LengthSqr() > 0.01 then forward = axis end
            end
            local facing = forward:Angle()
            local lightAng = Angle(math.Clamp(facing.p + 6, 0, 40), facing.y, 0)
            candidates[#candidates + 1] = {
                ent = ent, puppet = puppet, mid = mid, ang = lightAng,
                dir = lightAng:Forward(), flickering = flickering, distSq = distSq,
                rushing = rushing, distant = distant, glint = glint
            }
        end
        table.sort(candidates, function(a, b) return a.distSq < b.distSq end)
        return candidates
    end

    hook.Add("PostDrawTranslucentRenderables", "ignitedbonnie_eye_flicker_fx", function(bDrawingDepth, bDrawingSkybox)
        if bDrawingSkybox then return end
        local me = LocalPlayer()
        if not IsValid(me) then return end
        local now = CurTime()
        local candidates = CollectEyeCandidates(now, me:GetPos(), true)
        for i, c in ipairs(candidates) do
            if i > EYE_LIGHT_MAX then break end
            local origin = c.mid + c.dir * 6
            local far = EyeLightFar(c.ent, c.puppet, origin, c.ang, 360)
            local alpha = c.flickering and 22 or 10
            if c.rushing then alpha = alpha * 1.3 end
            render.StartBeam(3, 28, EYE_CORE, Color(255, 18, 12, alpha))
            render.AddBeam(origin, 2, 0, Color(255, 18, 12, alpha))
            render.AddBeam(origin + c.dir * far, 30, 1, Color(255, 18, 12, 0))
            render.EndBeam()
            render.StartBeam(5, 48, EYE_CORE, Color(255, 18, 12, math.floor(alpha * 0.28)))
            render.AddBeam(origin, 4, 0, Color(255, 18, 12, math.floor(alpha * 0.28)))
            render.AddBeam(origin + c.dir * far, 52, 1, Color(255, 18, 12, 0))
            render.EndBeam()
            if c.glint then
                local pulse = 0.75 + 0.25 * math.sin(now * 9 + c.ent:EntIndex())
                local size = (c.rushing and 58 or 38) * pulse
                render.SetMaterial(EYE_FLARE)
                render.DrawSprite(c.mid, size, size, Color(255, 18, 12, c.rushing and 95 or 55))
            end
        end
    end)

    hook.Add("Think", "ignitedbonnie_eye_light_update", function()
        local me = LocalPlayer()
        if not IsValid(me) then return end
        local now = CurTime()
        local candidates = CollectEyeCandidates(now, me:GetPos(), false)
        local projected = EyeLightSupported()
        local used = 0
        local keep = {}
        for _, c in ipairs(candidates) do
            if projected and used < EYE_LIGHT_MAX then
                local pt = EyeLightFor(c.ent)
                if pt then
                    local pos = c.mid + c.dir * 6
                    pt:SetPos(pos)
                    pt:SetAngles(c.ang)
                    pt:SetFarZ(EyeLightFar(c.ent, c.puppet, pos, c.ang, 360))
                    pt:SetFOV(58)
                    pt:SetBrightness(c.flickering and 2.2 or (c.rushing and 1.2 or 0.9))
                    pt:Update()
                    keep[c.ent] = true
                    used = used + 1
                end
            elseif not projected and used < 4 then
                local dl = DynamicLight((c.ent:EntIndex() % 8192) + 16384)
                if dl then
                    dl.pos = c.mid + c.dir * 60
                    dl.r, dl.g, dl.b = 255, 18, 12
                    dl.brightness = c.flickering and 1.4 or 0.55
                    dl.Size = 180
                    dl.Decay = 900
                    dl.DieTime = now + 0.1
                    used = used + 1
                end
            end
        end
        for ent in pairs(eyeLights) do
            if not keep[ent] then KillEyeLight(ent) end
        end
    end)

    hook.Add("PreCleanupMap", "ignitedbonnie_eye_light_cleanup", function()
        for ent in pairs(eyeLights) do KillEyeLight(ent) end
    end)
    hook.Add("ShutDown", "ignitedbonnie_eye_light_cleanup", function()
        for ent in pairs(eyeLights) do KillEyeLight(ent) end
    end)

    net.Receive('ignited_jumpscare_gen', function()
        local ent = net.ReadEntity()
        local state = net.ReadBool()
        local startTime = CurTime()
        local hookID = "ignited_jumpscare_" .. LocalPlayer():SteamID()
        if not state then
            hook.Remove('CalcView', hookID)
        else
            hook.Add('CalcView', hookID, function(ply, pos, angles, fov)
                if not IsValid(ply) or not ply:Alive() or !IsValid(ent) then
                    hook.Remove('CalcView', hookID)
                    if IsValid(ply) then ply:RemoveFlags(FL_NOTARGET) ply:Freeze(false) ply:DrawViewModel(true) end
                    return
                end
                local cam = ent:GetAttachment(ent:LookupAttachment('camera'))
                if not cam then return end -- HS2: у модели нет attachment camera
                ply:AddFlags(FL_NOTARGET)
                ply:Freeze(true)
                ply:DrawViewModel(false)
                local lerpFactor = math.Clamp((CurTime() - startTime) / (0.7/3), 0, 1)
                local targetFOV = 80
                local orgiginlerpto = LerpVector(lerpFactor, pos, cam.Pos)
                local angleslerpto = LerpAngle(lerpFactor, angles, cam.Ang)
                local interpolatedFOV = Lerp(lerpFactor, fov, targetFOV)
                local view = { origin = orgiginlerpto, angles = angleslerpto, fov = interpolatedFOV, drawviewer = false }
                return view
            end)
        end
    end)

    -- ========================================================================
    -- КЛИЕНТСКИЕ ШАГИ IGNITED BONNIE (финальная версия)
    -- Синхронны с визуальным циклом; три уровня громкости; без лишних/двойных
    -- шагов на прыжках, переходах и в воздухе.
    -- ========================================================================

    local STEP_SOUNDS = {
        "gentoi/anologhorror/ignitedones/step_1.wav",
        "gentoi/anologhorror/ignitedones/step_2.wav",
        "gentoi/anologhorror/ignitedones/step_3.wav",
    }

    local STEP_FPS = 60

    -- Ходьба: спокойно.
    local STEP_WALK_LEVEL = 60
    local STEP_WALK_VOLUME = 0.95

    -- Обычный бег: умеренно громче ходьбы, без перебора.
    local STEP_RUN_LEVEL = 62
    local STEP_RUN_VOLUME = 1.05

    -- Rushdown: шаги ЧАЩЕ, поэтому каждый шаг чуть тише обычного бега,
    -- чтобы суммарно не "орало", но скорость читалась (то, что ты просил "убавить").
    local STEP_RUSH_LEVEL = 64
    local STEP_RUSH_VOLUME = 1.0

    -- Защита от пачки/двойных шагов при скачках цикла (старт Rushdown, приземление).
    local STEP_MIN_INTERVAL_NORMAL = 0.16
    local STEP_MIN_INTERVAL_RUSH = 0.10

    -- Мини-тряска камеры на шаг только в Rushdown.
    local STEP_SHAKE_AMPLITUDE_MIN = 6.0
    local STEP_SHAKE_AMPLITUDE_MAX = 12.0
    local STEP_SHAKE_FREQUENCY_MIN = 70
    local STEP_SHAKE_FREQUENCY_MAX = 110
    local STEP_SHAKE_DURATION = 0.12
    local STEP_SHAKE_RADIUS = 150

    local function CycleCrossed(prev, cur, thr)
        if cur >= prev then
            return prev < thr and cur >= thr
        else
            return (prev < thr) or (cur >= thr)
        end
    end

    hook.Add("Think", "ignitedbonnie_client_synced_steps", function()
        local me = LocalPlayer()

        if not IsValid(me) then return end

        local mePos = me:GetPos()

        for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
            if !IsValid(ent) then continue end

            local ft = ent.formTable

            if !ft or ft.ignitedCharacter_gent ~= "IgnitedBonnie" then
                continue
            end

            local puppet = ent:GetPuppet()

            if !IsValid(puppet) then
                continue
            end

            if puppet:GetPos():Distance(mePos) > 2500 then
                continue
            end

            local ply = ent:GetPillUser()

            if not IsValid(ply) then
                continue
            end

            -- Никаких шагов в воздухе (прыжки/приземления из видео) и в приседе (HS2: тихий присед).
            if not ply:IsOnGround() or ply:Crouching() or (ply == me and ply:KeyDown(IN_DUCK)) then
                puppet._stepPrev = nil
                continue
            end

            -- Никаких шагов когда реально не движемся.
            local vel = ply:GetVelocity():Length2D()

            if vel < 20 then
                puppet._stepPrev = nil
                puppet._stepSeq = nil
                continue
            end

            local rushActive = ent:GetNWFloat("BonnieRushdown_Gentoi_Duration", 0) > CurTime()

            local seq = puppet:GetSequence()
            local seqName = string.lower(puppet:GetSequenceName(seq) or "")

            local frames
            local isRun = false

            if string.find(seqName, "run") or string.find(seqName, "sprint") then
                frames = { 5, 25 }
                isRun = true
            elseif string.find(seqName, "croc") or string.find(seqName, "crouch") then
                -- У CrocuhWalk в QC ровно ОДНО событие Step (кадр 50).
                frames = { 50 }
            elseif string.find(seqName, "walk") then
                frames = { 50, 100 }
            else
                puppet._stepPrev = nil
                puppet._stepSeq = nil
                continue
            end

            local total = math.floor((puppet:SequenceDuration(seq) or 0) * STEP_FPS + 0.5)

            if total <= 0 then
                continue
            end

            local cur = puppet:GetCycle() or 0

            if puppet._stepSeq ~= seq then
                puppet._stepSeq = seq
                puppet._stepPrev = cur
            else
                local prev = puppet._stepPrev or cur

                for i = 1, #frames do
                    local thr = frames[i] / total

                    if CycleCrossed(prev, cur, thr) then
                        local now = CurTime()
                        local minInt = rushActive and STEP_MIN_INTERVAL_RUSH or STEP_MIN_INTERVAL_NORMAL

                        if not puppet._stepLastTime or (now - puppet._stepLastTime) >= minInt then
                            puppet._stepLastTime = now

                            local level, volume, pitchMin, pitchMax

                            if rushActive then
                                level, volume = STEP_RUSH_LEVEL, STEP_RUSH_VOLUME
                                pitchMin, pitchMax = 100, 110
                            elseif isRun then
                                level, volume = STEP_RUN_LEVEL, STEP_RUN_VOLUME
                                pitchMin, pitchMax = 97, 104
                            else
                                level, volume = STEP_WALK_LEVEL, STEP_WALK_VOLUME
                                pitchMin, pitchMax = 96, 102
                            end

                            puppet:EmitSound(
                                STEP_SOUNDS[math.random(1, #STEP_SOUNDS)],
                                level,
                                math.random(pitchMin, pitchMax),
                                volume,
                                CHAN_AUTO
                            )

                            if rushActive and (ent == me.pk_pill_ent) then
                                util.ScreenShake(
                                    puppet:GetPos() + Vector(0, 0, 10),
                                    math.Rand(STEP_SHAKE_AMPLITUDE_MIN, STEP_SHAKE_AMPLITUDE_MAX),
                                    math.Rand(STEP_SHAKE_FREQUENCY_MIN, STEP_SHAKE_FREQUENCY_MAX),
                                    STEP_SHAKE_DURATION,
                                    STEP_SHAKE_RADIUS
                                )
                            end
                        end
                    end
                end

                puppet._stepPrev = cur
            end
        end
    end)

    -- ========================================================================
    -- RUSHDOWN ACTIVATION EFFECT
    -- ========================================================================

    local IB_RUSH_FX_TIME = 0.9
    local IB_RUSH_FLASH_TIME = 0.45

    local IB_FX_MAT = Material("effects/blueflare1")
    local IB_SPARK_MAT = Material("effects/spark")

    local function IB_DrawBolt(p1, p2, thickness, alpha)
        if not p1 or not p2 then return end

        local dir = p2 - p1
        local len = dir:Length()

        if len < 2 then return end

        dir:Normalize()

        local up = Vector(0, 0, 1)

        if math.abs(dir:Dot(up)) > 0.9 then
            up = Vector(1, 0, 0)
        end

        local side = dir:Cross(up):GetNormalized()
        local segments = math.random(4, 8)
        local amp = math.Clamp(len * 0.18, 4, 28)

        for i = 1, segments do
            local t = i / segments
            local base = p1 + dir * len * t
            local env = 1 - math.abs(t - 0.5) * 2

            local off =
                side * (math.Rand(-1, 1) * amp * env) +
                up * (math.Rand(-1, 1) * amp * 0.45 * env)

            local pt = base + off

            render.SetMaterial(IB_FX_MAT)
            render.DrawSprite(
                pt,
                thickness * math.Rand(0.7, 1.3),
                thickness * math.Rand(0.7, 1.3),
                Color(180, 220, 255, alpha)
            )
        end

        render.SetMaterial(IB_SPARK_MAT)
        render.DrawSprite(
            p2,
            thickness * 0.6,
            thickness * 0.6,
            Color(230, 245, 255, math.Clamp(alpha + 25, 0, 255))
        )
    end

    hook.Remove("PostDrawTranslucentRenderables", "ignitedbonnie_rushdown_start_fx")
    hook.Remove("HUDPaint", "ignitedbonnie_rushdown_start_flash")

    hook.Add("PostDrawTranslucentRenderables", "ignitedbonnie_rushdown_start_fx", function()
        local me = LocalPlayer()

        if not IsValid(me) then return end

        local mePos = me:GetPos()

        for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
            if not IsValid(ent) then continue end

            local ft = ent.formTable

            if not ft or ft.ignitedCharacter_gent ~= "IgnitedBonnie" then
                continue
            end

            local start = ent:GetNWFloat("BonnieRushdown_Gentoi_StartFX", 0)
            local age = CurTime() - start

            if age < 0 or age > IB_RUSH_FX_TIME then
                continue
            end

            local puppet = ent:GetPuppet()

            if not IsValid(puppet) then
                continue
            end

            if puppet:GetPos():Distance(mePos) > 2500 then
                continue
            end

            local t = math.Clamp(age / IB_RUSH_FX_TIME, 0, 1)
            local fade = 1 - t
            local intensity = fade * fade

            local center = puppet:GetPos() + Vector(0, 0, 60)

            for ring = 1, 2 do
                local rt = math.Clamp(t * 1.35 - ring * 0.12, 0, 1)
                local rr = 25 + rt * 180
                local alpha = math.floor(170 * fade * (1 - rt * 0.75))

                if alpha > 2 then
                    render.SetMaterial(IB_FX_MAT)
                    render.DrawSprite(
                        center,
                        rr,
                        rr,
                        Color(90, 170, 255, alpha)
                    )
                end
            end

            local coreAlpha = math.floor(230 * math.max(0, 1 - t * 2.6))

            if coreAlpha > 2 then
                render.SetMaterial(IB_FX_MAT)
                render.DrawSprite(
                    center,
                    70 + t * 90,
                    70 + t * 90,
                    Color(235, 248, 255, coreAlpha)
                )
            end

            local boneCount = puppet:GetBoneCount() or 0

            if boneCount > 1 then
                local bolts = math.random(3, 5 + math.floor(8 * intensity))

                for _ = 1, bolts do
                    local a = math.random(0, boneCount - 1)
                    local b = math.random(0, boneCount - 1)

                    if a == b then
                        b = (b + 1) % boneCount
                    end

                    local pa = puppet:GetBonePosition(a)
                    local pb = puppet:GetBonePosition(b)

                    if pa and pb then
                        IB_DrawBolt(
                            pa,
                            pb,
                            math.Rand(2.5, 7) * intensity + 1,
                            math.floor(190 * intensity)
                        )
                    end
                end
            end

            local outward = math.random(2, 4 + math.floor(6 * intensity))

            for _ = 1, outward do
                local dir = VectorRand()
                dir:Normalize()

                IB_DrawBolt(
                    center,
                    center + dir * math.Rand(35, 110) * (0.45 + intensity),
                    math.Rand(2, 6) * intensity + 1,
                    math.floor(160 * intensity)
                )
            end
        end
    end)

    hook.Add("HUDPaint", "ignitedbonnie_rushdown_start_flash", function()
        local ply = LocalPlayer()

        if not IsValid(ply) then return end

        local ent = ply.pk_pill_ent

        if
            not IsValid(ent) or
            not ent.formTable or
            ent.formTable.ignitedCharacter_gent ~= "IgnitedBonnie"
        then
            return
        end

        local start = ent:GetNWFloat("BonnieRushdown_Gentoi_StartFX", 0)
        local age = CurTime() - start

        if age < 0 or age > IB_RUSH_FLASH_TIME then
            return
        end

        local k = 1 - age / IB_RUSH_FLASH_TIME
        local a = math.floor(55 * k * k)

        if a <= 1 then return end

        surface.SetDrawColor(70, 140, 255, a)
        surface.DrawRect(0, 0, ScrW(), ScrH())

        local edge = math.floor(95 * k * k)
        local inset = ScrH() * 0.08 * (1 - k)

        surface.SetDrawColor(40, 100, 220, edge)

        surface.DrawRect(0, 0, ScrW(), inset)
        surface.DrawRect(0, ScrH() - inset, ScrW(), inset)
        surface.DrawRect(0, 0, inset, ScrH())
        surface.DrawRect(ScrW() - inset, 0, inset, ScrH())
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
        ent:EmitSound(chosenSound, SoundData.soundLevel, SoundData.pitchPercent, SoundData.volume, SoundData.channel, SoundData.soundFlags, SoundData.dsp, SoundData.filter)
    end
    return true
end

local function racheljackietien_jumpscare(ply, ent, duration, customanimstuff)
    if not ent.IsInJumpscare then ent.IsInJumpscare = 0 end
    if ent.IsInJumpscare >= CurTime() then return end
    if not ent.IsInJumpscareCooldown then ent.IsInJumpscareCooldown = 0 end
    if ent.IsInJumpscareCooldown >= CurTime() then return end

    local jumpscare_entity = nil
    for _, ent2 in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 90)) do
        if (ent2:IsPlayer() or ent2:IsNextBot() or ent2:IsNPC()) and ent2:Health() >= 0.1 then
            if ent2 == ply then continue end
            if ent2:IsPlayer() and ent2:Team() == TEAM_SPECTATOR then continue end
            if HS2_PillSkipTarget and HS2_PillSkipTarget(ent2, ply) then continue end -- HS2: только живые выжившие
            if IsValid(ent2) then jumpscare_entity = ent2 break end
        end
    end

    if jumpscare_entity ~= nil then
        if HS2_PillFinisherGate and not HS2_PillFinisherGate(ply, ent, jumpscare_entity, duration) then return end
        ent.JuumpscareStart = CurTime()
        ent.jumpscare_entity = jumpscare_entity
        ent.entitylastpos = jumpscare_entity:GetPos()
        ent.entitylastang = jumpscare_entity:GetAngles()
        local targetAngle = (ply:GetPos() - jumpscare_entity:GetPos()):Angle()
        targetAngle.p = 0
        targetAngle.r = 0
        ply:SetNWInt("DisableMovement_jumpscare_pill_ignited", duration+CurTime())
        jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_ignited", duration+CurTime())
        ent.IsInJumpscare = CurTime() + duration
        ent.HS2_IgnitedFinishDone = false
        if SERVER then
            timer.Simple(duration * 0.95 + 0.05, function()
                if IsValid(ent) and not ent.HS2_IgnitedFinishDone and IsValid(ent.jumpscare_entity) then
                    ent.formTable.HandleAnimEvent_g_ignitedones(ply, ent, "playerded2")
                end
            end)
        end
        local puppet = ent:GetPuppet()
        if jumpscare_entity:IsPlayer() then
            net.Start('ignited_jumpscare_gen')
            net.WriteEntity(puppet)
            net.WriteBool(true)
            net.Send(jumpscare_entity)
        else
            jumpscare_entity:NextThink(duration+0.1+CurTime())
        end
        jumpscare_entity:AddFlags(FL_NOTARGET)
        ent:CallOnRemove("RachelJumpscare"..ent:EntIndex(), function()
            if !IsValid(jumpscare_entity) then return end
            jumpscare_entity:RemoveFlags(FL_NOTARGET)
            ent.jumpscare_entity = nil
            if jumpscare_entity:IsPlayer() then
                net.Start('ignited_jumpscare_gen')
                net.WriteEntity(puppet)
                net.WriteBool(false)
                net.Send(jumpscare_entity)
            else
                jumpscare_entity:NextThink(CurTime())
            end
            jumpscare_entity:SetPos(ent.entitylastpos)
            jumpscare_entity:SetAngles(ent.entitylastang)
            jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_ignited", CurTime())
            if jumpscare_entity:IsPlayer() and jumpscare_entity:Alive() then -- HS2: скример сорвался — жертва снова видна и твёрдая
                jumpscare_entity:SetNoDraw(false)
                jumpscare_entity:SetNotSolid(false)
            end
        end)

        if !IsValid(ent) then return end
        local jumpscare_entity = ent.jumpscare_entity
        if !(IsValid(jumpscare_entity)) then return end

        local ragdoll = ents.Create("prop_ragdoll")
        ragdoll:SetModel(jumpscare_entity:GetModel())
        ragdoll:SetPos(jumpscare_entity:GetPos())
        ragdoll:SetAngles(jumpscare_entity:GetAngles())
        ragdoll:SetSkin(jumpscare_entity:GetSkin() or 0)
        ragdoll:SetCollisionGroup(COLLISION_GROUP_WEAPON)
        ragdoll:Spawn()
        ragdoll:SetNWFloat("IgnitedCharacters_NoDraw", duration+CurTime())
        ragdoll:SetNWEntity("IgnitedCharacters_nodrawply", jumpscare_entity)
        local physCount = ragdoll:GetPhysicsObjectCount()
        if physCount <= 0 then ragdoll:Remove() return end
        if not jumpscare_entity:IsPlayer() then
            local wep = jumpscare_entity:GetActiveWeapon()
            if IsValid(wep) then jumpscare_entity.OldWeapon = wep wep:SetNoDraw(true) end
        end
        if jumpscare_entity.GetBodyGroups then
            for _, bg in ipairs(jumpscare_entity:GetBodyGroups()) do ragdoll:SetBodygroup(bg.id, jumpscare_entity:GetBodygroup(bg.id)) end
        end
        if jumpscare_entity.GetPlayerColor and ragdoll.SetPlayerColor then ragdoll:SetPlayerColor(jumpscare_entity:GetPlayerColor()) end
        if jumpscare_entity.GetColor then ragdoll:SetColor(jumpscare_entity:GetColor()) end
        if jumpscare_entity.GetMaterial then ragdoll:SetMaterial(jumpscare_entity:GetMaterial()) end
        if ragdoll.GetNumSubMaterials and ragdoll.SetSubMaterial and jumpscare_entity.GetSubMaterial then
            for i = 0, ragdoll:GetNumSubMaterials() - 1 do
                local sub = jumpscare_entity:GetSubMaterial(i)
                if sub then ragdoll:SetSubMaterial(i, sub) end
            end
        end
        jumpscare_entity:SetNoDraw(true)
        jumpscare_entity:SetNotSolid(true)
        ent.CurrentJumpscareRagdoll = ragdoll
        ent:DeleteOnRemove(ragdoll)

        hook.Add("Think", "ragdoll_nosey".. ent:EntIndex(), function()
            if !IsValid(ragdoll) then return end
            if SERVER then
                local headPhys = nil
                for i = 0, ragdoll:GetPhysicsObjectCount() - 1 do
                    local phys = ragdoll:GetPhysicsObjectNum(i)
                    if IsValid(phys) then
                        local boneIndex = ragdoll:TranslatePhysBoneToBone(i)
                        local boneName = ragdoll:GetBoneName(boneIndex) or ""
                        if string.find(string.lower(boneName), "head") then headPhys = phys break end
                    end
                end
                if !IsValid(headPhys) then headPhys = ragdoll:GetPhysicsObject() end
                if IsValid(headPhys) and IsValid(ent) and IsValid(ent:GetPuppet()) then
                    local cam = ent:GetPuppet():GetAttachment(ent:GetPuppet():LookupAttachment('camera'))
                    if not cam then return end -- HS2
                    local lerpFactor = math.Clamp((CurTime() - ent.JuumpscareStart) / 0.5, 0, 1)
                    local NewVector = LerpVector(lerpFactor, ent.entitylastpos, cam.Pos)
                    headPhys:SetPos(cam.Pos)
                    headPhys:SetAngles(cam.Ang)
                    headPhys:Wake()
                end
            end
        end)
        customanimstuff()
    end
end

hook.Add("SetupMove", "DisablePlayerMovement_ignited", function(ply, mv, cmd)
    if ply:GetNWInt("DisableMovement_jumpscare_pill_ignited") >= CurTime() then
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        mv:SetUpSpeed(0)
        mv:SetButtons(0)
    end
end)

hook.Add("PlayerButtonDown", "ActivateKeybind_ignited_gentoi_pills", function(ply, button)
    local pillentity = ply.pk_pill_ent
    if IsValid(pillentity) then
        if pillentity.formTable.noodles_ignited_gentoi_keybinds then
            pillentity.formTable.noodles_ignited_gentoi_keybinds(ply, pillentity, button)
        end
    end
end)

pk_pills.packStart("TheIgnitedOnes_gentoi", "AnalogHorrorPills_gentio_ignitedones", "pills/pill_gentoi_ignitedbonnie.png")

pk_pills.register('pill_gentoi_ignitedbonnie', {
    printName='Ignited Bonnie',
    ignitedCharacter_gent = "IgnitedBonnie",
    model="models/gentoi/anologhorror/ignitedbonnie.mdl",
    modelScale='1.0',
    noragdoll = true,
    muteSteps = true,
    anims={
        default={
            idle="idle",
            run="run",
            walk="walk",
            jumpscare1="jumpscare1",
            jumpscare2="jumpscare2",
            crouch = "CrouchIdle",
            crouch_walk = "CrocuhWalk"
        },
    },
    moveSpeed = { walk = 57, run = 420, ducked = 47 },
    sounds={
        jumpscare1 = "gentoi/anologhorror/ignitedones/bonniekill1.wav",
        jumpscare2 = "gentoi/anologhorror/ignitedones/bonniekill2.wav"
    },
    type='ply',
    FirstPersonBone = { 'Head', 7, 0, 7 },
    ThirdPersonBone = { 'Pelvus', 0, 22, 15 },
    camera={ offset = Vector(0, 0, 75), dist=90 },
    jumpPower=0,
    health=2000,
    movePoseMode="xy",
    aim={ xPose="aim_yaw", yPose="aim_pitch", nocrosshair = true },
    canAim=function(ply,ent) return ent.active end,

    HandleAnimEvent_g_ignitedones = function(ply, ent, event)
        if event == "playerded" or event == "playerded2" then
            if not SERVER then return end
            if ent.HS2_IgnitedFinishDone then return end
            ent.HS2_IgnitedFinishDone = true
            timer.Simple(0.05, function()
                if !IsValid(ent) then return end
                if ent.CurrentJumpscareRagdoll then
                    if IsValid(ent.CurrentJumpscareRagdoll) then
                        ent:DontDeleteOnRemove(ent.CurrentJumpscareRagdoll)
                        local ragdoll = ent.CurrentJumpscareRagdoll
                        local headPhys = nil
                        for i = 0, ragdoll:GetPhysicsObjectCount() - 1 do
                            local phys = ragdoll:GetPhysicsObjectNum(i)
                            if IsValid(phys) then
                                local boneIndex = ragdoll:TranslatePhysBoneToBone(i)
                                local boneName = ragdoll:GetBoneName(boneIndex) or ""
                                if string.find(string.lower(boneName), "head") then headPhys = phys break end
                            end
                        end
                        if !IsValid(headPhys) then headPhys = ragdoll:GetPhysicsObject() end
                        if IsValid(headPhys) then
                            if event ~= "playerded2" then headPhys:SetVelocity(ent:GetPuppet():GetForward() * 900 + Vector(0, 0, 120)) end
                            headPhys:Wake()
                        end
                    end
                end
                hook.Remove('Think', "ragdoll_nosey".. ent:EntIndex())
                local jumpscare_entity = ent.jumpscare_entity
                if !(IsValid(jumpscare_entity)) or !IsValid(ent) then return end
                ent.jumpscare_entity = nil
                jumpscare_entity:SetPos(ent.entitylastpos)
                jumpscare_entity:SetAngles(ent.entitylastang)
                jumpscare_entity:SetNoDraw(false)
                jumpscare_entity:SetNotSolid(false)
                if jumpscare_entity:IsPlayer() then
                    net.Start('ignited_jumpscare_gen')
                    net.WriteEntity(ent:GetPuppet())
                    net.WriteBool(false)
                    net.Send(jumpscare_entity)
                    jumpscare_entity:Kill(ply)
                else
                    jumpscare_entity:NextThink(CurTime())
                    jumpscare_entity:TakeDamage(1e9, ply)
                end
                ent:RemoveCallOnRemove("RachelJumpscare"..ent:EntIndex())
            end)
        end
        -- Блок "Step" намеренно УДАЛЁН с сервера: звук шага играется на клиенте
        -- синхронно с визуалом цикла (см. ignitedbonnie_client_synced_steps).
    end,

    attack = {
        mode = 'trigger',
        func = function(ply, ent)
            local cuddd = math.random(1,2)
            local dur = ent:GetPuppet():SequenceDuration(ent:GetPuppet():LookupSequence("jumpscare"..cuddd))
            racheljackietien_jumpscare(ply, ent, dur, function()
                ent:PillSound('jumpscare'..cuddd)
                ent:PillAnim('jumpscare'..cuddd)
            end)
        end
    },
    attack2 = { mode = "trigger", func = function(ply, ent) end },
    noragdoll=true,
    ignitedones_jentoi_pill_init=function(ply,ent, puppet) puppet.IsInJumpscare = 0 end,
    reload=function(ply,ent) end,
    flashlight = function(ply, ent) end,
    jump = function(ply, ent) end,

    noodles_ignited_gentoi_keybinds = function(ply,ent,button)
        if SERVER then
            if button == KEY_R then
                if HS2_BonnieRushTime() <= 0 then return end -- HS2: P-меню, hs2_bonnie_rush_time
                if ent:GetNWFloat("BonnieRushdown_Gentoi_cooldown") > CurTime() then return end
                if ent:GetNWFloat("BonnieRushdown_Gentoi_Duration") > CurTime() then return end
                if ent:GetNWBool("BonnieRushdown_Gentoi_toggle") then return end

                -- Rushdown: hs2_bonnie_rush_time сек (оригинал 3)
                ent:SetNWFloat("BonnieRushdown_Gentoi_Duration", CurTime() + HS2_BonnieRushTime())

                -- Эффект активации.
                ent:SetNWFloat("BonnieRushdown_Gentoi_StartFX", CurTime())
                ent:EmitSound("ambient/energy/zap1.wav", 95, math.Rand(95, 105), 1, CHAN_STATIC)
                util.ScreenShake(ent:GetPos(), 10, 140, 0.22, 900)
            end
            if button == KEY_SPACE then
                if ent:GetNWFloat("glitchout_playsfx", 0) > CurTime() then return end
                ent:SetNWFloat("glitchout_playsfx", CurTime()+4)
                AdvancedPillSound({
                    stringe = "gentoi/anologhorror/ignitedones/glitchout.wav",
                    pitchPercent = 100,
                    soundLevel = 57
                }, ent)
            end
        end
    end,


    ignitedones_gentoi_think = function(ply, ent)
        if SERVER then
		            -- ===== МОРГАНИЕ ГЛАЗ С ЗВУКОМ ЗАМЫКАНИЯ =====
            -- Раз в случайный интервал открываем "окно мерцания" (NW-float)
            -- и синхронно играем звук электрического замыкания.
            if not ent._eyeFlickerNext then
                ent._eyeFlickerNext = CurTime() + math.Rand(3.0, 7.0)
            end

            if CurTime() >= ent._eyeFlickerNext then
                local rushNow = ent:GetNWFloat("BonnieRushdown_Gentoi_Duration") > CurTime()

                -- окно мерцания 0.45-0.9 сек (клиент по нему стробит глаза)
                ent:SetNWFloat("BonnieEyeFlicker_Gentoi_End", CurTime() + math.Rand(0.45, 0.9))

                -- звук замыкания (короткий щелчок тока, pitch случайный)
                local zap = "ambient/energy/zap1.wav"
                if not file.Exists("sound/" .. zap, "GAME") then
                    zap = "gentoi/anologhorror/ignitedones/glitchout.wav"
                end
                ent:EmitSound(zap, 70, math.Rand(110, 140), 0.55, CHAN_STATIC)

                -- следующее мерцание: в Rushdown чаще, в покое реже
                if rushNow then
                    ent._eyeFlickerNext = CurTime() + math.Rand(0.8, 2.0)
                else
                    ent._eyeFlickerNext = CurTime() + math.Rand(4.0, 9.0)
                end
            end
            -- ===== HS2: скорости из конваров режима (как у всех киллеров) =====
            -- ходьба/бег — hs2_kl_walk_kmh / hs2_killer_speed_kmh, Rushdown — hs2_bonnie_rush_kmh;
            -- присед и прыжок задаёт сам режим (hs2_movement, FixJump), их здесь не трогаем
            local BONNIE_WALK_SPEED = HS2_KWalkU and HS2_KWalkU() or 57
            local BONNIE_RUN_SPEED = HS2_KRunU and HS2_KRunU() or 420
            local BONNIE_RUSH_SPEED = HS2_BonnieRushU()
            local BONNIE_RUSH_MULT = math.Clamp(BONNIE_RUSH_SPEED / math.max(BONNIE_RUN_SPEED, 1), 1, 3)

            ent:SetNWBool("GentoiPills_ignitedbonnie_Rushdown", HS2_BonnieRushTime() > 0)

            local puppet = ent:GetPuppet()
            local rushdownActive = ent:GetNWFloat("BonnieRushdown_Gentoi_Duration") > CurTime()
            local vel = ply:GetVelocity():Length2D()

            local speed = {
                walk = BONNIE_WALK_SPEED,
                run = rushdownActive and BONNIE_RUSH_SPEED or BONNIE_RUN_SPEED,
            }

            -- Playback rate: обычный бег/ходьба = 1 (шаги синхронны);
            -- Rushdown = пропорционально новой скорости.
            if IsValid(puppet) then
                local seq = puppet:GetSequence()
                local seqName = string.lower(puppet:GetSequenceName(seq) or "")

                local isLocomotion =
                    string.find(seqName, "run") or
                    string.find(seqName, "walk") or
                    string.find(seqName, "sprint")

                local justStarted = rushdownActive and not ent._rushWasActive
                ent._rushWasActive = rushdownActive

                if justStarted and isLocomotion then
                    puppet:ResetSequence(puppet:LookupSequence("run"))
                    puppet:SetCycle(0)
                    puppet:SetPlaybackRate(BONNIE_RUSH_MULT)
                elseif rushdownActive and vel > 10 then
                    puppet:SetPlaybackRate(BONNIE_RUSH_MULT)
                else
                    puppet:SetPlaybackRate(1)
                end
            end

            if rushdownActive then
                if not ent:GetNWBool("BonnieRushdown_Gentoi_toggle") then
                    ent:SetNWBool("BonnieRushdown_Gentoi_toggle", true)
                end
            else
                if ent:GetNWBool("BonnieRushdown_Gentoi_toggle") then
                    ent:SetNWBool("BonnieRushdown_Gentoi_toggle", false)

                    local cooldown = HS2_BonnieRushCD() -- HS2: hs2_bonnie_rush_cd

                    ent:SetNWFloat("BonnieRushdown_Gentoi_cooldown", CurTime() + cooldown)
                    ent:SetNWFloat("BonnieRushdown_Gentoi_cooldown_max", cooldown)
                end
            end

            if IsValid(ply) and IsValid(ent) then
                if ply:GetWalkSpeed() ~= speed.walk then ply:SetWalkSpeed(speed.walk) end
                if ply:GetRunSpeed() ~= speed.run then ply:SetRunSpeed(speed.run) end
            end

            if ent.jumpscare_entity then
                local entity = ent.jumpscare_entity

                if IsValid(entity) then
                    local cam = ent:GetPuppet():GetAttachment(ent:GetPuppet():LookupAttachment('camera'))

                    if not cam or (entity:Health() < 0.1 and entity:IsPlayer()) then
                        ent.jumpscare_entity = nil
                    else
                        local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
                        local lengthofentitybody = ((maxs.z - mins.z) / 2) * 4

                        local lerpFactor = math.Clamp((CurTime() - ent.JuumpscareStart) / 0.5, 0, 1)
                        local newAngle = LerpAngle(lerpFactor, ent.entitylastang, cam.Ang)
                        local NewVector = LerpVector(lerpFactor, ent.entitylastpos, cam.Pos - entity:GetUp() * lengthofentitybody)

                        entity:SetPos(NewVector)
                        entity:SetAngles(newAngle)
                    end
                end
            end
        end
    end
})