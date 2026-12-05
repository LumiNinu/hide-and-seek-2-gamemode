local function HS2_LocalOptimizedHalo(...)
    if HS2_OptimizedHalo then return HS2_OptimizedHalo(...) end
    return halo.Add(...)
end

AddCSLuaFile()

if SERVER then
    util.AddNetworkString("MFDoorBust")
else
    net.Receive("MFDoorBust", function()
        local prop = net.ReadEntity()
        if not IsValid(prop) then return end
        local mins, maxs = prop:OBBMins(), prop:OBBMaxs()
        prop:SetRenderBounds(mins - Vector(256, 256, 256), maxs + Vector(256, 256, 256))
    end)
end

resource.AddFile("particles/MusicboxGlow.pcf")

hook.Add("PlayerSetModel", "BlockModelOverride", function(ply)
    if ply:GetNWBool("OniShapeshifted") then
        return true
    end
end)

function DisableMovement(ply, bool)
    ply:SetNWBool("DisablePillMovement", bool)
end

hook.Add("SetupMove", "DisablePlayerMovement_Custom", function(ply, mv, cmd)
    if ply:GetNWBool("DisablePillMovement") then
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        mv:SetUpSpeed(0)
        mv:SetButtons(0)
        mv:SetMaxClientSpeed(0)
    end
end)

-- holy shit artful forsaken

function Repurpose(ply, ent)
    local puppet = ent:GetPuppet()

    if ent.repurpose then
        if ent.repurpose == "puppet" then
            ply.OnHold = true
            ply:SetRunSpeed(10)
            ply:SetWalkSpeed(10)

            ent:PillAnim("repSummon")
            timer.Simple(.1, function()
                if not IsValid(ent) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ent:PillAnim("repSummon")
            end)

            timer.Simple(1.5, function()
                if IsValid(ent) then
                    SpawnPuppetAtPos(ply, ent)
                end
            end)

            timer.Simple(3, function()
                if IsValid(ent) then
                    ply.OnHold = false
                    ply:SetWalkSpeed(155)
                    ply:SetRunSpeed(560)
                end
            end) 
        end
    end
end     

function SpawnPuppetAtPos(ply, ent)
    if not SERVER then return end
    local puppet = ent:GetPuppet()

   -- puppet:AddGestureSequence( puppet:LookupSequence( "copywrite" ), true )

 --   timer.Simple(1.4, function()
        if not IsValid(ent) then return end

        local puppet = ents.Create("prop_dynamic")
        puppet:SetModel("models/Puppet.mdl")
        if not IsValid(puppet) then return end

        local targetPos = ply:GetPos() + Vector(0, 0, 0) + ply:GetForward() * 60
        local startPos  = targetPos + Vector(0, 0, 200)
        local ang = Angle(0, ply:GetAngles().y, 0)
        puppet:SetPos(startPos)
        puppet:SetAngles(ang)
        puppet:Spawn()
        --puppet:Freeze(true)


        local step = -3
        local times = 0
        local timerName = "ArtfulPuppetDescend_" .. puppet:EntIndex()

        timer.Create(timerName, .1, 0, function()
            if not IsValid(puppet) then
                timer.Remove(timerName)
                return
            end

            times = times + 1
            local pos = puppet:GetPos()
            pos.z = pos.z + step * times

            if pos.z <= targetPos.z then
                puppet:Remove()
                timer.Remove(timerName)

                puppet = ents.Create("pillnpc_drg_artful_puppet")
                puppet:SetPos(targetPos)
                puppet:SetAngles(ang)
                puppet:Spawn()
            else
                puppet:SetPos(pos)
            end
        end)
  --  end)
end

function SpawnMusicBoxAtPos(ply, ent)
    if not SERVER then return end
    local puppet = ent:GetPuppet()

   -- puppet:AddGestureSequence( puppet:LookupSequence( "copywrite" ), true )

    timer.Simple(1.4, function()
        if not IsValid(ent) then return end

        ent:PillSound("place")

        local musicbox = ents.Create("pillartful_musicbox")
        if not IsValid(musicbox) then return end

        local pos = ply:GetPos() + Vector(0,0,40) + ply:GetForward() * 20
        local ang = Angle(0, ply:GetAngles().y, 0)
        musicbox:SetPos(pos)
        musicbox:SetAngles(ang)
        musicbox:Spawn()
    end)
end

function SpawnWallAtPos(ply, ent)
    if not SERVER then return end
    local puppet = ent:GetPuppet()

   -- puppet:AddGestureSequence( puppet:LookupSequence( "copywrite" ), true )

    timer.Simple(1.4, function()
        if not IsValid(ent) then return end

        ent:PillSound("place")

        local wall = ents.Create("pillartful_wall")
        if not IsValid(wall) then return end

        local targetPos = ply:GetPos() + Vector(0, 0, 25) + ply:GetForward() * 60
        local startPos  = targetPos - Vector(0, 0, 40)
        local ang = Angle(0, ply:GetAngles().y, 0)
        wall:SetPos(startPos)
        wall:SetAngles(ang)
        wall:Spawn()


        local step = 10
        local timerName = "ArtfulWallRise_" .. wall:EntIndex()

        timer.Create(timerName, 1, 0, function()
            if not IsValid(wall) then
                timer.Remove(timerName)
                return
            end

            local pos = wall:GetPos()
            pos.z = pos.z + step

            if pos.z >= targetPos.z then
                wall:SetPos(targetPos)
                timer.Remove(timerName)
            else
                wall:SetPos(pos)
            end
        end)
    end)
end

-- Ao oni

if SERVER then
function AoOniJumpscare(ply, ent, entity)
        if (ply.HS2_OniKillLock or 0) > CurTime() then return end
        if IsValid(entity) then
            if HS2_PillFinisherGate and not HS2_PillFinisherGate(ply, ent, entity, nil) then return end
            local pill = ent:GetPuppet()
            ent.jumpscare_entity = entity
            ply.OnHold = true

            -- Handling players
            if entity:IsPlayer() then
                entity:AddFlags(FL_NOTARGET)
                entity:DrawViewModel(false)
                entity:SetActiveWeapon(nil)
                entity:Freeze(true)
                HS2_PillJumpCam(entity, pill, true, "toybox")
            else
                -- Disable NPC's future thinking to simulate freezing them
                entity:NextThink(CurTime() + 1e9) 
            end

            -- Move the entity into position relative to the pill
            entity:SetPos(pill:GetPos() + pill:GetForward() * 70)

            DisableMovement(ply, true)
            --ply:Freeze(true)

            -- Play the animation and sound for the entity performing the attack
            ent:PillAnim("jumpscare")
            ent:PillSound("melee")

            pill:SetBodygroup(0,0)
            
            ent.JuumpscareStart = CurTime()
            ent.entitylastpos = entity:GetPos()
            ent.entitylastang = entity:GetAngles()
            ent.formTable.HandleAnimEvent_g_aooni(ply, ent, "ragdoll")

            timer.Simple(.9, function()
                if not IsValid(pill) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                pill:SetBodygroup(0,1)
            end)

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

            timer.Simple(2.7, function()
                -- HS2: жертва/пилл могли исчезнуть (конец раунда, выход) — жертву всё равно размораживаем
                if not IsValid(entity) then return end
                if entity:IsPlayer() then
                    -- r94: one-shot finishers must use the protected HS2 Kill path.
                    entity:SetNoDraw(false)
                    entity:SetNotSolid(false)
                    entity:Kill(ply)
                    if IsValid(entity:GetRagdollEntity()) then
                        entity:GetRagdollEntity():Remove()
                    end
                    entity:RemoveFlags(FL_NOTARGET)
                    entity:Freeze(false)
                    entity:DrawViewModel(true)

                    HS2_PillJumpCam(entity, pill, false, "toybox")

                elseif entity:IsNPC() and IsValid(ply) then
                    entity:NextThink(CurTime())
                    entity:TakeDamage(1e9, ply)
                end
                if IsValid(ent) then ent.formTable.HandleAnimEvent_g_aooni(ply, ent, "throw") end
            end)
            -- HS2: снимаем блок движения даже если пилл уже удалён — раньше return по пиллу
            -- оставлял DisablePillMovement, и игрок на Ao Oni стоял до следующего раунда
            timer.Simple(3.1, function()
                if IsValid(ply) then DisableMovement(ply, false) end
                if IsValid(pill) then pill:SetBodygroup(0,0) end
            end)

            
        else
            -- No valid target, perform normal attack animation
        end

        -- Timer to reset hold state
        timer.Simple(3.1, function()
            if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
            ply.OnHold = false
        end)
end

-- Identity is cosmetic. Do not copy subsequent target damage into the killer's real health.
local oniDisplayActive = setmetatable({}, {__mode = "k"})
local function ClearOniDisplay(ply)
    oniDisplayActive[ply] = nil
    if not IsValid(ply) then return end
    ply.HS2_OniDisplayTarget = nil
    ply.HS2_OniDisplaySnapshot = nil
    ply.HS2_OniPickOpen, ply.HS2_OniPickList, ply.HS2_OniPickPill = nil, nil, nil
    ply:SetNWEntity("HS2_OniAs", NULL)
    ply:SetNWString("HS2_OniName", "")
    ply:SetNWString("HS2_OniMimicChar", "")
    ply:SetNWString("HS2_OniDisplay", "")
end

local function UpdateOniDisplay(ply, target)
    local valid = IsValid(target) and target:IsPlayer()
    local name = valid and target:Nick() or "?"
    local hp = valid and math.max(0, target:Health()) or 0
    local maxHp = valid and math.max(1, target:GetMaxHealth()) or 1
    local previous = ply.HS2_OniDisplaySnapshot
    if previous and previous.name == name and previous.hp == hp and previous.max == maxHp then return end
    local snapshot = {name = name, hp = hp, max = maxHp}
    ply.HS2_OniDisplaySnapshot = snapshot
    ply:SetNWString("HS2_OniDisplay", util.TableToJSON(snapshot) or "")
    ply:SetNWString("HS2_OniName", valid and name or "")
    if not valid then ply:SetNWEntity("HS2_OniAs", NULL) end
end

timer.Create("HS2_OniDisplaySync", 0.15, 0, function()
    for ply, target in pairs(oniDisplayActive) do
        if not IsValid(ply) then
            oniDisplayActive[ply] = nil
        else
            local pill = HS2 and HS2.GetPillEnt and HS2.GetPillEnt(ply)
            if ply:Alive() and IsValid(pill) and pill:GetNWBool("OniShapeshifted", false) and GetGlobalInt("HS2_State", 0) == 1 then
                UpdateOniDisplay(ply, target)
            else
                ClearOniDisplay(ply)
            end
        end
    end
end)
local function ResetOniLife(ply)
    ClearOniDisplay(ply)
    if not IsValid(ply) then return end
    ply.HS2_OniOriginalHealth, ply.HS2_OniOriginalMaxHealth = nil, nil
end
hook.Add("PlayerSpawn", "HS2_OniDisplayClear", ResetOniLife)
hook.Add("PlayerDeath", "HS2_OniDisplayClear", ResetOniLife)
hook.Add("PlayerDisconnected", "HS2_OniDisplayClear", ResetOniLife)
hook.Add("HS2_RoundEnd", "HS2_OniDisplayClear", function()
    for ply in pairs(oniDisplayActive) do ClearOniDisplay(ply) end
end)

function HS2_OniRestoreHealth(ply)
    if not IsValid(ply) then return end
    local hp = ply.HS2_OniOriginalHealth
    local maxHp = ply.HS2_OniOriginalMaxHealth
    if ply:Alive() and isnumber(hp) and isnumber(maxHp) then
        ply:SetMaxHealth(math.max(1, maxHp))
        ply:SetHealth(math.Clamp(hp, 0, math.max(1, maxHp)))
    end
    ply.HS2_OniOriginalHealth = nil
    ply.HS2_OniOriginalMaxHealth = nil
    ClearOniDisplay(ply)
end

function Shapeshift(ply, ent, _, target) -- HS2: target = облик, выбранный в окне
    if not IsValid(ply) or not ply:Alive() or not IsValid(ent) then return end
    local puppet = ent:GetPuppet()
    if not IsValid(puppet) then return end
    local bool = ent:GetNWBool("OniShapeshifted") == true
    if not bool and not ply:IsOnGround() then return end

    local newplayers = {}
    if not bool then
        for _, v in ipairs(player.GetAll()) do
            if v ~= ply and HS2_PillVictimOK and HS2_PillVictimOK(v, ply) then
                newplayers[#newplayers + 1] = v
            end
        end
        if #newplayers == 0 or (target ~= nil and not table.HasValue(newplayers, target)) then return end
    end
    ent:PillSound("transform", true)
    ent:SetNWInt("ShapeshiftCooldown", CurTime())
    net.Start("CreatePSludgeEffect2")
    net.Send(ply)

    if bool == false then
        ClearOniDisplay(ply)
        ent:SetNWBool("OniShapeshifted", true)

        if #newplayers > 0 then
            -- HS2: облик из окна выбора; без выбора — случайный, как в паке
            local randomPlayer = IsValid(target) and table.HasValue(newplayers, target) and target or newplayers[math.random(1, #newplayers)]
            ply.HS2_OniDisplayTarget = randomPlayer
            oniDisplayActive[ply] = randomPlayer
            UpdateOniDisplay(ply, randomPlayer)
            ply:SetNWEntity("HS2_OniAs", randomPlayer)
            ply:SetNWString("HS2_OniMimicChar", randomPlayer:GetNWString("HS2_CharID", ""))
            ply:SetNWString("HS2_OniName", randomPlayer:Nick())
            ply.HS2_OniOriginalHealth = ply:Health()
            ply.HS2_OniOriginalMaxHealth = ply:GetMaxHealth()
            ply:SetMaxHealth(math.max(1, randomPlayer:GetMaxHealth()))
            ply:SetHealth(math.Clamp(randomPlayer:Health(), 0, math.max(1, randomPlayer:GetMaxHealth())))
            --print(randomPlayer:GetModel())
            -- Set the model of the entity to the random player's model'
            --print(e)
            local model = randomPlayer:GetModel()--"models/dieofdeath/harken_pm.mdl"--randomPlayer:GetModel()
            local function applyDisguiseModel()
                if IsValid(ply) and ply:Alive() and IsValid(ent) and ent:GetNWBool("OniShapeshifted", false)
                    and ply.HS2_OniDisplayTarget == randomPlayer then ply:SetModel(model) end
            end
            timer.Simple(0, applyDisguiseModel)
            timer.Simple(0.1, applyDisguiseModel)

            if randomPlayer.GetBodyGroups then
                for _, bg in ipairs(randomPlayer:GetBodyGroups()) do
                    ply:SetBodygroup(bg.id, randomPlayer:GetBodygroup(bg.id))
                end
            end

            if randomPlayer.GetPlayerColor and ply.SetPlayerColor then
                ply:SetPlayerColor(randomPlayer:GetPlayerColor())
            end

            if randomPlayer.GetColor then
                ply:SetColor(randomPlayer:GetColor())
            end

            if randomPlayer.GetMaterial then
                ply:SetMaterial(randomPlayer:GetMaterial())
            end

            if ply.GetNumSubMaterials and ply.SetSubMaterial and randomPlayer.GetSubMaterial then
                for i = 0, ply:GetNumSubMaterials() - 1 do
                    local sub = randomPlayer:GetSubMaterial(i)
                    if sub then
                        ply:SetSubMaterial(i, sub)
                    end
                end
            end

            ply:SetSkin(randomPlayer:GetSkin() or 0)


            -- Message the calling player in chat
            ply:ChatPrint(HS2_TR(ply, "Облик: ", "Appearance: ", "Aparência: ", "Apariencia: ") .. randomPlayer:Nick())
        else
            -- No other players to choose from
            ply:ChatPrint(HS2_TR(ply, "Некого копировать: нет других игроков.", "No one to copy: no other players.", "Ninguém para copiar: não há outros jogadores.", "No hay nadie a quien copiar: no hay otros jugadores."))
        end

        puppet:SetRenderMode(RENDERMODE_NONE)
        ply:SetRenderMode(RENDERMODE_NORMAL)

        ent.formTable.camera = {
            offset = Vector(0, 0, 50),
            dist=120
        }
        
        ply:Freeze(false)
        ply:SetJumpPower(200)
        ply:SetWalkSpeed(HS2_SWalkU()) -- HS2: в облике выжившего ходит как выживший
        ply:SetRunSpeed(HS2_KRunU())
        ply:SetCrouchedWalkSpeed(.3)
        ent.formTable.muteSteps = true

        ent.formTable.anims.default.idle = "ref"
        ent.formTable.anims.default.walk = "ref"
        ent.formTable.anims.default.run = "ref"
        ent.formTable.modelScale = 0.4

    elseif bool == true then
        ent:SetNWBool("OniShapeshifted", false)
        ply:SetNWString("HS2_OniMimicChar", "")
        HS2_OniRestoreHealth(ply)
        puppet:SetRenderMode(RENDERMODE_NORMAL)
        ply:SetRenderMode(RENDERMODE_NONE)

        ent.formTable.camera = {
            offset = Vector(0, 10, 110),
            dist=120
        }

        ply:SetCrouchedWalkSpeed(1)
        ply:Freeze(false)
        ply:SetJumpPower(000)
        ply:SetWalkSpeed(HS2_KWalkU())
        ply:SetRunSpeed(HS2_KRunU())
        ent.formTable.muteSteps = true

        ent.formTable.anims.default.idle = "idle"
        ent.formTable.anims.default.walk = "walk"
        ent.formTable.anims.default.run = "run"
        ent.formTable.modelScale = 1

        -- HS2: выход из облика — Они замирает на 1 с, выжившие рядом оглушены на 0.5 с
        if HS2_OniExitStun then HS2_OniExitStun(ply) end
    end
end

function OniVision(ply,ent)

    ent.formTable.anims.default.walk = "walk"
    ent.formTable.anims.default.run = "walk"

    ply:SetRunSpeed(80)
    ply:SetWalkSpeed(80)

    ent:SetNWBool("OniVision", true)
    ent:SetNWInt("OniVisionCooldown", CurTime())

    ply.OnHold = true

    -- HS2: HangEffect/SlashUI в режиме нет — WH по ПКМ не работал. Живые выжившие в радиусе 18000
    -- подсвечиваются красной аурой режима на 4.5 с (рисует cl_init.lua, HS2_AuraHalos по HS2_WH_ONI)
    local whUntil, from = CurTime() + 4.5, ent:GetPos()
    for _, person in ipairs(player.GetAll()) do
        if HS2_PillVictimOK and HS2_PillVictimOK(person, ply) and person:GetPos():DistToSqr(from) <= 18000 * 18000 then
            person:SetNWFloat("HS2_WH_ONI", whUntil)
        end
    end

    timer.Simple(4, function()
        if IsValid(ent) then
            ent:SetNWBool("OniVision", false)

            if ent:GetNWBool("OniShapeshifted") == true then
                ent.formTable.anims.default.walk = "ref"
                ent.formTable.anims.default.run = "ref"
                ply:SetRunSpeed(HS2_KRunU())
                ply:SetWalkSpeed(HS2_SWalkU())
                ply:SetJumpPower(200)
            else
                ent.formTable.anims.default.walk = "walk"
                ent.formTable.anims.default.run = "run"
                ply:SetRunSpeed(HS2_KRunU())
                ply:SetWalkSpeed(HS2_KWalkU())
                ply:SetJumpPower(0)
            end
        end
        if IsValid(ply) then
            ply.OnHold = false
        end
    end) 
end 
end

local alpha = 0
local maxAlpha = 255

local storedmaterial = {
    --
    [1] = Material("icon/aooni/button.png"),
    [2] = Material("noodles/pillarchase2/vignette.png"),
    [3] = Material("icon/aooni/onivisionicon.png"),
    [4] = Material("icon/aooni/onivisiontext.png"),
    [5] = Material("icon/aooni/shapeshifticon.png"),
    [6] = Material("icon/aooni/ShapeshiftText.png"),
}

hook.Add("HUDPaint","AoOniHud", function()
    local ply = LocalPlayer()
    local pillentity = LocalPlayer().pk_pill_ent
    if not IsValid(ply) then return end
    if IsValid(pillentity) then
        if pillentity.formTable.HandleAnimEvent_g_aooni then
            local vision = pillentity:GetNWBool('OniVision')
            local cooldownOniVision = pillentity:GetNWInt('OniVisionCooldown') or CurTime()
            local cooldownShapeshift = pillentity:GetNWInt('ShapeshiftCooldown') or CurTime()
            local sW = ScrW()
            local sH = ScrH()
            local iconSize = sH/5

            local fadeInSpeed = 2.5
            local fadeOutSpeed = 2.5

            --Shapeshift

            --Button
            surface.SetDrawColor(255, 255, 255, 255)
            surface.SetMaterial(storedmaterial[1])
            surface.DrawTexturedRect(sW/1.3, (sH/1.15)-(iconSize/2), iconSize, iconSize)

            --Text
            surface.SetMaterial(storedmaterial[6])
            surface.DrawTexturedRect(sW/1.3, (sH/1.15)-(iconSize/2), iconSize, iconSize)

            --Icon
            if cooldownShapeshift + 15 > CurTime() then
                draw.SimpleText(
                    math.Round((cooldownShapeshift + 15) - CurTime()),
                    "DermaLarge",       -- fonte
                    (sW/1.3)+(iconSize/2),         -- X
                    (sH/1.15),         -- Y
                    Color(255, 255, 255, 255), -- cor
                    TEXT_ALIGN_CENTER,  -- alinhamento horizontal
                    TEXT_ALIGN_CENTER   -- alinhamento vertical
                )
            else
                surface.SetMaterial(storedmaterial[5])
                surface.DrawTexturedRect(sW/1.3, (sH/1.15)-(iconSize/2), iconSize, iconSize)
            end

            --Oni Vision

            --Button
            surface.SetDrawColor(255, 255, 255, 255)
            surface.SetMaterial(storedmaterial[1])
            surface.DrawTexturedRect(sW/1.15, (sH/1.15)-(iconSize/2), iconSize, iconSize)

            --Text
            surface.SetMaterial(storedmaterial[4])
            surface.DrawTexturedRect(sW/1.15, (sH/1.135)-(iconSize/2), iconSize, iconSize)

            --Icon
            if cooldownOniVision + 45 > CurTime() then
                draw.SimpleText(
                    math.Round((cooldownOniVision + 45) - CurTime()),
                    "DermaLarge",       -- fonte
                    (sW/1.15)+(iconSize/2),         -- X
                    (sH/1.15),         -- Y
                    Color(255, 255, 255, 255), -- cor
                    TEXT_ALIGN_CENTER,  -- alinhamento horizontal
                    TEXT_ALIGN_CENTER   -- alinhamento vertical
                )
            else
                surface.SetMaterial(storedmaterial[3])
                surface.DrawTexturedRect(sW/1.15, (sH/1.15)-(iconSize/2), iconSize, iconSize)
            end

            if vision == true then
                alpha = math.min(alpha + fadeInSpeed, maxAlpha)
            else
                alpha = math.max(alpha - fadeOutSpeed, 0)
            end
            
            surface.SetDrawColor(0, 0, 0, alpha)
            surface.SetMaterial(storedmaterial[2])
            surface.DrawTexturedRect(0, 0, sW, sH)
        end
    end
end)

hook.Add("OnEntityCreated", "aooniinit", function(ent)
    timer.Simple(0.01, function()
        if not IsValid(ent) then return end
        if ent:GetClass() ~= "pill_ent_costume" then return end
        if not ent.formTable or not ent.GetPuppet then return end -- HS2: Lua-часть костюма ещё не готова
        if not ent.formTable then return end

        if ent.formTable.HandleAnimEvent_g_aooni then
            local puppet = ent:GetPuppet()
            local ply = ent:GetPillUser()

            ply.OnHold = false

            ent:SetNWBool("OniShapeshifted", false)

            ent.formTable.camera = {
                offset = Vector(0, 10, 110),
                dist=120
            }

            ply:SetCrouchedWalkSpeed(1)
            ply:Freeze(false)
            ply:SetJumpPower(000)
            ply:SetWalkSpeed(HS2_KWalkU())
            ply:SetRunSpeed(HS2_KRunU())
            ent.formTable.muteSteps = true

            ent.formTable.anims.default.idle = "idle"
            ent.formTable.anims.default.walk = "walk"
            ent.formTable.anims.default.run = "run"
            ent.formTable.modelScale = 1

            if not puppet.HS2_OniAnimBridge then
                puppet.HS2_OniAnimBridge = true
                local oldHandle = puppet.HandleAnimEvent
                local oldAccept = puppet.AcceptInput
                function puppet:HandleAnimEvent(event,eventTime,cycle,eventType,options)
                    local name = isstring(eventType) and eventType or (isstring(options) and options or tostring(event))
                    ent.formTable.HandleAnimEvent_g_aooni(ply,ent,name)
                    if isfunction(oldHandle) then return oldHandle(self,event,eventTime,cycle,eventType,options) end
                end
                function puppet:AcceptInput(inputName,activator,caller,data)
                    ent.formTable.HandleAnimEvent_g_aooni(ply,ent,inputName)
                    if isfunction(oldAccept) then return oldAccept(self,inputName,activator,caller,data) end
                    return true
                end
            end

            --[[
            
            ]]
        end
    end)
end)
-- circle shit

-- stolen from mighty foot, should also mean its compatible.

local hullvec, offvec = Vector(4, 4, 4), Vector(0,0,16)

local circleRageDurationMax = 70
local circleRageDuration = 25
local circleDurationPerKill = 25

--local trable = {
--    start = pos,
--    endpos = pos + dist,
--    filter = {ply},
--    mins = -hullvec,
--    maxs = hullvec,
--    mask = 1174421515
--}

--local trace = util.TraceLine(trable)

--if !trace.Hit then trace = util.TraceHull(trable) end

--local velocity = ply:GetVelocity():Length()
--local phys = IsValid(ent:GetPhysicsObjectNum(trace.PhysicsBone)) and ent:GetPhysicsObjectNum(trace.PhysicsBone) or IsValid(ent:GetPhysicsObject()) and ent:GetPhysicsObject()
--local physcalc = dir * (propscaledforce:GetBool() and phys and phys:GetMass() or ply:GetPhysicsObject():GetMass()) ^ 2

--local door = IsValid(ent:GetMoveParent()) and ent:GetMoveParent()

--local prop = MFDoorBust(door, ent)
--if prop then
--    prop:SetPhysicsAttacker(ply, 3)
--    prop:GetPhysicsObject():ApplyForceOffset(physcalc * 3, LerpVector(0.75,pos,prop:WorldSpaceCenter())+offvec)
--end

function CircleDoorBust(door, ent)
    local rety = door:GetClass() == "prop_door_rotating" and "returndelay" or "m_flWait"
    local object = door == ent and door or ent
    if IsValid(object:GetPhysicsObject()) then
        local pos = object:GetPos()
        local ang = object:GetAngles()
        local model = object:GetModel()
        local skin = object:GetSkin()
        local bg = object:GetBodygroup(1)
        local rendermode = object:GetRenderMode()
        local renderfx = object:GetRenderFX()
        local color = object:GetColor()
        local resettime = 20--door:GetInternalVariable(rety)
            
        if resettime != -1 then
            door:SetSaveValue(rety, resettime + 20)
        end
        door:SetNotSolid(true)
        door:SetNoDraw(true)

        local prop = ents.Create("prop_physics_multiplayer")
        prop:SetPos(pos)
        prop:SetAngles(ang)
        prop:SetModel(model)
        prop:SetSkin(skin or 0)
        prop:SetBodygroup(1,bg or 0)
        prop:SetRenderMode(rendermode)
        prop:SetRenderFX(renderfx)
        prop:SetColor(color)
        prop:SetHealth(door:Health())
            for k, v in ipairs(door:GetChildren()) do
                if !IsValid(v:GetModel()) then continue end
                v:SetNotSolid(true)
                v:SetNoDraw(true)
                local extra = ents.Create("prop_dynamic")
                extra:SetPos(v:GetPos())
                extra:SetAngles(v:GetAngles())
                extra:SetModel(v:GetModel())
                extra:SetSkin(v:GetSkin() or 0)
                extra:SetBodygroup(1,v:GetBodygroup(1) or 0)
                extra:SetRenderMode(v:GetRenderMode())
                extra:SetRenderFX(v:GetRenderFX())
                extra:SetColor(v:GetColor())
                extra:SetHealth(v:Health())
                extra:Spawn()
                extra:SetParent(prop)
                extra:SetCollisionGroup(10)
                extra:SetCollisionGroup(COLLISION_GROUP_NONE)
                extra:PhysicsInit(SOLID_NONE)
            end
        prop:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
        prop:SetMoveType(MOVETYPE_VPHYSICS)
        prop:PhysicsInit(SOLID_VPHYSICS)
        prop:SetModelScale(0.9, 0.1)
        prop:Activate()
       -- prop:SetModelScale(1, 1)
        sound.Play("Wood_Furniture.Break", pos, 100, math.random(95,105), 1)
        sound.Play("Plastic_Box.Break", pos, 100, math.random(95,105), 1)

            -- if prop:GetModel() == "models/props_c17/door01_left.mdl" or string.Left(prop:GetModel(), 1) == "*" then
            -- local mins, maxs = prop:GetCollisionBounds()
            --     prop:PhysicsInitBox(mins + dooroffset, maxs - dooroffset)
            --     prop:PhysicsDestroy()
            --     prop:PhysicsInit(SOLID_BBOX)
            --     prop:SetMoveType(MOVETYPE_VPHYSICS)
            --     prop:SetCollisionBounds(mins + dooroffset, maxs - dooroffset)
            -- end

            -- Stole some shit from 8Z with his permission
            -- This is necessary to set the render bounds of func doors
        timer.Simple(0, function()
            if !IsValid(prop) then return end
            local boundsMin, boundsMax = prop:OBBMins(), prop:OBBMaxs()
            prop:SetRenderBounds(boundsMin - Vector(256, 256, 256), boundsMax + Vector(256, 256, 256))
            net.Start("MFDoorBust")
            net.WriteEntity(prop)
            net.Broadcast()
        end)

        timer.Create("CircleDoorBust" .. door:EntIndex(), 2, 1, function()
            if !IsValid(prop) or !IsValid(prop:GetPhysicsObject()) then return end
            local phys = prop:GetPhysicsObject()
            prop:SetCollisionGroup(COLLISION_GROUP_WEAPON)
            phys:RecheckCollisionFilter()
                -- timer.Remove("MFDoorBust" .. door:EntIndex())
        end)

        timer.Create("CircleDoorTimer" .. door:EntIndex(), 20, 1, function()
            if door:IsValid() then
                door:SetSaveValue(rety, resettime)
                for k, v in ipairs(table.Add({[1] = door}, door:GetChildren())) do
                    v:SetNoDraw(false)
                    v:SetRenderMode(2)
                    v:SetRenderFX(24)
                    timer.Simple(1, function()
                        if !v:IsValid() then return end
                        v:SetNotSolid(false)
                        v:SetRenderMode(rendermode)
                        v:SetColor(color)
                        v:SetRenderFX(renderfx)
                    end)
                end
                timer.Simple(1, function()
                door.MFKickedDown = false
                end)
            end
            if prop:IsValid() then
                for k, v in ipairs(table.Add({[1] = prop}, prop:GetChildren())) do
                    v:SetRenderMode(2)
                    v:SetRenderFX(24)
                end
            end

            SafeRemoveEntityDelayed(prop, 1)

            -- timer.Remove("MFDoorTimer" .. door:EntIndex())
        end)
        return IsValid(prop:GetPhysicsObject()) and prop
    end
end

function checkBust(ply, plyEnt)
    if CLIENT then return end
    if not IsValid(ply) then return end

    local radius = 70 -- distância padrão
    local velocity = ply:GetVelocity():Length()

    local pos = ply:GetPos()
    local entsNearby = ents.FindInSphere(pos, radius)

    for _, ent in ipairs(entsNearby) do
        if not IsValid(ent) or velocity < 600 then continue end

        local class = ent:GetClass()

        if class == "prop_door_rotating" 
        or class == "func_door" 
        or class == "func_door_rotating" then
            if ent:GetInternalVariable("m_bLocked") == true then continue end

            if ent.MFKickedDown then continue end
            ent.MFKickedDown = true

            local prop = CircleDoorBust(ent, ent)
            if not IsValid(prop) or plyEnt:GetNWBool("Enraged") ~= true then continue end

            local dir = (prop:GetPos() - ply:GetPos()):GetNormalized()
            local velocity = ply:GetVelocity():Length()
            local phys = prop:GetPhysicsObject()
            if IsValid(phys) then
                local mass = phys:GetMass()
                local force = dir * (mass ^ 2) * 68
                phys:ApplyForceOffset(force, LerpVector(0.75, pos, prop:WorldSpaceCenter()) + offvec)
                prop:SetPhysicsAttacker(ply, 3)
            end
        end
    end
end

hook.Add("OnEntityCreated", "circle_initialize", function(ent)
    if not IsValid(ent) then return end
    if ent:GetClass() ~= "pill_ent_costume" then return end
    if not ent.formTable or not ent.GetPuppet then return end -- HS2: Lua-часть костюма ещё не готова
    if not ent.formTable then return end

    if ent.formTable.circle_initialize then
        local puppet = ent:GetPuppet()
        local entityply = ent:GetPillUser()

        ent:SetNWInt("circleKills", 0)
        ent:SetNWInt("rageDuration", 0)
    end
end)

local lastCheck = 0

sound.Add({
    name = "circleStep",
    channel = CHAN_USER_BASE + 10,
    volume = 1.0,
    level = 100,
    pitch = {90, 110},
    sound = {
        "alyn/ace/Circlestep.mp3",
    }
})

sound.Add({
    name = "circleStepEnraged",
    channel = CHAN_USER_BASE + 10,
    volume = 6.0,
    level = 100,
    pitch = {90, 110},
    sound = {
        "circle/enragedstep.mp3",
    }
})

local startTime = 0
hook.Add("Think", "circleThink", function()
    for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
        if !IsValid(ent) or not ent.formTable or not ent.GetPillUser then continue end -- HS2: Lua-часть костюма ещё не готова
        local ply = ent:GetPillUser()
        local puppet = ent:GetPuppet()

        if IsValid(ply) and not IsValid(puppet) and IsValid(ent) then
            startTime = CurTime()
        end 

        if not IsValid(puppet) or not IsValid(ply) then continue end

        local velocity = ply:GetVelocity():Length()

        if ent.formTable.circle_initialize and ent:GetNWBool("Enraged") ~= true then
            startTime = CurTime()
        elseif ent.formTable.circle_initialize and ent:GetNWBool("Enraged") == true then
            for _, person in ipairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 400)) do
                if IsValid(person) and (person:IsPlayer()) and person.HangEffect then
                    if IsValid(person.pk_pill_ent) then continue end
                    person:HangEffect({
                        name = "Highlighted",
                        time = .1,
                        color = SlashUI.Theme.Red
                    })
                end
            end
        end

        if ent.formTable.circle_initialize and ent:GetNWBool("Enraged") == true and velocity > 600 then
            checkBust(ply, ent)
        end

        if ent.formTable.circle_initialize and ent:GetNWBool("Enraged") and ent:GetNWBool("EnragedLight") then
            if CurTime() < lastCheck or CLIENT then return end -- roda a cada 1 segundo
            if lastCheck == 0 then
                startTime = CurTime()
            end
            lastCheck = CurTime() + 1

            ent:SetNWInt("rageDuration", ent:GetNWInt("rageDuration") - 1)

            print(lastCheck - startTime)

            if ent:GetNWInt("rageDuration") <= 0 or lastCheck - startTime >= circleRageDurationMax then
                local ply = ent:GetPillUser()
                if IsValid(ply) then
                    ent.formTable.enrageStop(ply, ent)
                end
            end
        end
    end
end)

local matBase      = Material("icon/circleRage/rageCircleMeter.png")
local matBack      = Material("icon/circleRage/rageCircleMeterBack.png")
local matBar       = Material("icon/circleRage/rageCircleMeterBar.png")
local matBar2      = Material("icon/circleRage/rageCircleMeterBar2.png")

hook.Add("HUDPaint", "rage_hud", function()
    local ply = LocalPlayer()
    local pillentity = LocalPlayer().pk_pill_ent
    if not IsValid(ply) then return end
    if IsValid(pillentity) then
        if pillentity.formTable.circle_initialize then
            local screenW, screenH = ScrW(), ScrH()
            local sizeW = screenW / 6
            local sizeH = screenW / 2.5
            local size = sizeH
            local x = size * 2.1
            local y = screenH - size * 1.1

            local rageRaw = nil
            local rage = nil

            if pillentity:GetNWBool("Enraged") == true and pillentity:GetNWBool("EnragedLight") == true then
                rageRaw = pillentity:GetNWInt("rageDuration") or 0
                rage = math.Clamp(rageRaw / pillentity:GetNWInt("totalrageDuration"), 0, 1)
            elseif pillentity:GetNWBool("Enraged") == false then
                rageRaw = pillentity:GetNWInt("circleKills") or 0
                rage = math.Clamp(rageRaw / 2, 0, 1)
            end

            if not rageRaw then return end

            local startOffset = 0.22
            local endOffset   = 0.96

            -- Calcula a área real utilizável da barra
            local usableMin = y + sizeH * startOffset
            local usableMax = y + sizeH * endOffset
            local usableHeight = usableMax - usableMin

            -- Quanto da área utilizável vai ser preenchida
            -- Tween suave
            ply._smoothRage = Lerp(FrameTime() * 0.5, ply._smoothRage or rage, rage)
            local smoothRage = math.Clamp(ply._smoothRage, 0, 1)

            -- Quanto da área utilizável vai ser preenchida
            local filled = (usableHeight * smoothRage) * 0.95

            surface.SetDrawColor(255, 255, 255, 255)

            -- 1. ParteDeTras (fundo)
            surface.SetMaterial(matBack)
            surface.DrawTexturedRect(x, y, sizeW, sizeH)

            -- 2. BarraRage (recortada)
            render.SetScissorRect(
                x,
                usableMax - filled,
                x + size,
                usableMax,
                true
            )
            surface.SetMaterial(matBar)
            surface.DrawTexturedRect(x, y, sizeW, sizeH)
            render.SetScissorRect(0, 0, 0, 0, false)

            -- 3. Base
            surface.SetMaterial(matBase)
            surface.DrawTexturedRect(x, y, sizeW, sizeH)

            -- 4. BarraRage2 (TOPO ABSOLUTO)
            render.SetScissorRect(
                x,
                usableMax - filled,
                x + size,
                usableMax,
                true
            )

            surface.SetMaterial(matBar2)
            surface.DrawTexturedRect(x, y, sizeW, sizeH)
            render.SetScissorRect(0, 0, 0, 0, false)
        end
    end
end)

--Bon

-- Network variable names
local bonjumpscare_damageprevention = "BonHost_ds_jumpscare"
local Bon_bonClicking_ds = "Bon_bonClicking_ds"
local Bon_playerClicking_ds = "Bon_playerClicking_ds"
local bon_gameduration = "bon_gameduration"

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
		if ent:GetClass() ~= "pill_ent_costume" then return end
		if not ent.formTable or not ent.GetPuppet then return end -- HS2: Lua-часть костюма ещё не готова

		if istable(ent.foreTable) and ent.foreTable.bon_pill_ds == "IT'S BONNIE" then
			ent.moveSpeedModified = {
				walk = 40,
				run = 535
			}
		end

		ent:SetIK(true)

		local PuppetEntity = ent:GetPuppet()

		if IsValid(ent) then
			ent:SetIK(false)
		end

		if SERVER then
			timer.Simple(0.2, function()
				if IsValid(ent) and CreateCCTVCamera then
					CreateCCTVCamera(ent)
				end
			end)
		end

		if istable(ent.foreTable) and ent.foreTable.HandleAnimEvent_gen and IsValid(PuppetEntity) then
			PuppetEntity.AcceptInput = function(self, inputName, activator, caller, data)
				if IsValid(ent) then
					ent.foreTable.HandleAnimEvent_gen(self, ent, inputName)
				end
			end
		end
	end)
end)

if SERVER then
    AddCSLuaFile()
    util.AddNetworkString('bon_jumpscare_gen')
    util.AddNetworkString("bon_jumpscare_cleanup")
    util.AddNetworkString("bon_emergency_cleanup")

else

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

            if not IsValid(ent) then return end

            people = {}

            for _, person in ipairs(ents.FindInSphere(puppet:LocalToWorld(Vector(0, 0, 50)), 20000)) do
                if IsValid(person) and (person:IsPlayer() or person:IsNextBot() or person:IsNPC()) then
                    person:SetNWBool("bonHL", true)
                    table.insert(people, person)
                end
            end

            timer.Create("Wait", 10, 1, function()
                for _, p in ipairs(people) do
                    if IsValid(p) then
                        p:SetNWBool("bonHL", false)
                    end
                end
            end)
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


--EXE

    local preservedmatsEXE = {
        [0] = Material("icon/exe/TooSlow.png"),
        [1] = Material("icon/exe/ThornyGrave.png")
    }

    hook.Add("HUDPaint", "exe_hudpaint", function()

        local ply = LocalPlayer()
        local pillentity = LocalPlayer().pk_pill_ent
        local screenW, screenH = ScrW(), ScrH()

        if IsValid(pillentity) then
            if pillentity.formTable.exe_initialize then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize / 3
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                -- number counter

                surface.DrawRect(xaxis, yaxis, iconsize*0.1, iconsize)

                local yaxis_bar = yaxis + iconsize
                local iconsize_bar = math.Clamp(pillentity:GetNWInt("exeTraps") / 6, 0, 1)

                local lerpfactoriconsize_bar = Lerp(iconsize_bar, 0, screenW / 12)
                local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis_bar, yaxis)

                surface.SetDrawColor(255, 0, 0, 255) 
                surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize*0.1, lerpfactoriconsize_bar)

                draw.SimpleText("R", "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmatsEXE[1])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу

                draw.SimpleText(HS2_TR("Шипастая могила", "Thorny Grave", "Sepultura Espinhosa", "Tumba Espinosa"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            --[[
            
            ]]
            if pillentity.formTable.exe_initialize then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize + iconsize / 2
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                draw.SimpleText(HS2_TR("Слишком медленно", "Too Slow", "Muito devagar", "Muy lento"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText("M2", "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmatsEXE[0])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу
            

                if pillentity:GetNWInt("exeDashCD") > CurTime() then
                    local yaxis_bar = yaxis + iconsize
                    local iconsize_bar = math.Clamp((pillentity:GetNWInt("exeDashCD") - CurTime() ) / 17, 0, 1)

                    local lerpfactoriconsize_bar = Lerp(iconsize_bar, screenW / 12, 0)
                    local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis, yaxis_bar)

                    surface.SetDrawColor(0, 255, 0, 185) 
                    surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize, lerpfactoriconsize_bar)
                end

            end
        end
    end)


    --EYX

    local preservedmatsEYX = {
        [0] = Material("icon/eyx/phase.png"),
        [1] = Material("icon/eyx/phase.png")
    }

    hook.Add("HUDPaint", "eyx_hudpaint", function()

        local ply = LocalPlayer()
        local pillentity = LocalPlayer().pk_pill_ent
        local screenW, screenH = ScrW(), ScrH()

        if IsValid(pillentity) then
            if pillentity.formTable.eyx_initialize then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize / 3
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                draw.SimpleText(HS2_TR("Фаза", "Phase", "Fase", "Fase"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText("M2", "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmatsEYX[0])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу

                if pillentity:GetNWInt("invisibleCD") > CurTime() then
                    local yaxis_bar = yaxis + iconsize
                    local iconsize_bar = math.Clamp((pillentity:GetNWInt("invisibleCD") - CurTime() ) / 20, 0, 1)

                    local lerpfactoriconsize_bar = Lerp(iconsize_bar, screenW / 12, 0)
                    local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis, yaxis_bar)

                    surface.SetDrawColor(0, 255, 0, 185) 
                    surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize, lerpfactoriconsize_bar)
                end
            end

            --[[
            
            ]]
            if pillentity.formTable.eyx_initialize then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize + iconsize / 2
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                draw.SimpleText(HS2_TR("Нелегальная инструкция", "Illegal Instruction", "Instrução Ilegal", "Instrucción Ilegal"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(HS2_TR("ПРОБЕЛ", "Space", "ESPAÇO", "ESPACIO"), "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmatsEYX[0])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу
            

                if pillentity:GetNWInt("jumpCD") > CurTime() then
                    local yaxis_bar = yaxis + iconsize
                    local iconsize_bar = math.Clamp((pillentity:GetNWInt("jumpCD") - CurTime() ) / 20, 0, 1)

                    local lerpfactoriconsize_bar = Lerp(iconsize_bar, screenW / 12, 0)
                    local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis, yaxis_bar)

                    surface.SetDrawColor(0, 255, 0, 185) 
                    surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize, lerpfactoriconsize_bar)
                end

            end
        end
    end)

    --Vita

    local preservedmatsVita = {
        [0] = Material("icon/vita/Vanish.png"),
        [1] = Material("icon/vita/Instinct.png")
    }

    hook.Add("OnEntityCreated", "Vita_initialize", function(ent)
        timer.Simple(0.01, function()
            if !IsValid(ent) then return end
            if ent:GetClass() ~= "pill_ent_costume" then return end
            if not ent.formTable or not ent.GetPuppet then return end -- HS2: Lua-часть костюма ещё не готова
            if not ent.formTable then return end

            if ent.formTable.vitamimic_initialize or ent.formTable.vitamimic_initialize then
                local puppet = ent:GetPuppet()
                local entityply = ent:GetPillUser()

                ent:SetNWInt("timeInvisible", 0)

                timer.Create("invCD", 1, 0, function()
                    if not IsValid(ent) then
                        timer.Remove("invCD")
                        return
                    end
                    if puppet.Cloaked == true and ent:GetNWInt("timeInvisible") > 0 then

                        ent:SetNWInt("timeInvisible", ent:GetNWInt("timeInvisible") - 1)

                        if puppet.Cloaked == true and ent:GetNWInt("timeInvisible") <= 0 then
                            puppet.Cloaked = false

                            ent.formTable.attack2.func(entityply, ent, true)
                        end
                    elseif ent:GetNWInt("timeInvisible") < 120 then
                        ent:SetNWInt("timeInvisible", ent:GetNWInt("timeInvisible") + 1)
                    end
                end)
            end
        end)
    end)

    hook.Add("OnEntityCreated", "Vita_initialize", function(ent)
        timer.Simple(0.01, function()
            if !IsValid(ent) then return end
            if ent:GetClass() ~= "pill_ent_costume" then return end
            if not ent.formTable or not ent.GetPuppet then return end -- HS2: Lua-часть костюма ещё не готова
            if not ent.formTable then return end

            if ent.formTable.vitamimic_initialize or ent.formTable.eldermimic_initialize then
                local puppet = ent:GetPuppet()
                local entityply = ent:GetPillUser()

                ent:SetNWInt("timeInvisible", 0)

                timer.Create("invCD", 1, 0, function()
                    if not IsValid(ent) then
                        timer.Remove("invCD")
                        return
                    end
                    if puppet.Cloaked == true and ent:GetNWInt("timeInvisible") > 0 then

                        ent:SetNWInt("timeInvisible", ent:GetNWInt("timeInvisible") - 1)

                        if puppet.Cloaked == true and ent:GetNWInt("timeInvisible") <= 0 then
                            puppet.Cloaked = false

                            ent.formTable.attack2.func(entityply, ent, true)
                        end
                    elseif ent:GetNWInt("timeInvisible") < 120 then
                        ent:SetNWInt("timeInvisible", ent:GetNWInt("timeInvisible") + 1)
                    end
                end)
            end
        end)
    end)

    hook.Add("HUDPaint", "vita_hudpaint", function()

        local ply = LocalPlayer()
        local pillentity = LocalPlayer().pk_pill_ent
        local screenW, screenH = ScrW(), ScrH()

        if IsValid(pillentity) then
            if pillentity.formTable.vitamimic_initialize or pillentity.formTable.eldermimic_initialize then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize / 3
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                -- number counter

                surface.DrawRect(xaxis, yaxis, iconsize*0.1, iconsize)

                local yaxis_bar = yaxis + iconsize
                local iconsize_bar = math.Clamp(pillentity:GetNWInt("timeInvisible") / 120, 0, 1)

                local lerpfactoriconsize_bar = Lerp(iconsize_bar, 0, screenW / 12)
                local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis_bar, yaxis)

                surface.SetDrawColor(255, 0, 0, 255) 
                surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize*0.1, lerpfactoriconsize_bar)

                draw.SimpleText("M2", "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmatsVita[0])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу

                draw.SimpleText(HS2_TR("Исчезновение", "Vanish", "Desaparecer", "Desaparecer"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            --[[
            
            ]]
            if pillentity.formTable.vitamimic_initialize or pillentity.formTable.eldermimic_initialize then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize + iconsize / 2
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                draw.SimpleText(HS2_TR("Звериный инстинкт", "Animalistic Instinct", "Instinto Animal", "Instinto Animal"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(HS2_TR("ПРОБЕЛ", "Space", "ESPAÇO", "ESPACIO"), "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmatsVita[1])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу
            

                if pillentity:GetNWInt("hlCD") > CurTime() then
                    local yaxis_bar = yaxis + iconsize
                    local iconsize_bar = math.Clamp((pillentity:GetNWInt("hlCD") - CurTime() ) / 20, 0, 1)

                    local lerpfactoriconsize_bar = Lerp(iconsize_bar, screenW / 12, 0)
                    local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis, yaxis_bar)

                    surface.SetDrawColor(0, 255, 0, 185) 
                    surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize, lerpfactoriconsize_bar)
                end

            end

            if pillentity.formTable.vitamimic_initialize then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize + iconsize + iconsize/1.5
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                local yaxis_bar = yaxis + iconsize
                local iconsize_bar = math.Clamp(pillentity:GetNWInt("kills") / 4, 0, 1)

                local lerpfactoriconsize_bar = Lerp(iconsize_bar, 0, screenW / 12)
                local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis_bar, yaxis)

                surface.SetDrawColor(255, 0, 0, 255) 
                surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize*0.1, lerpfactoriconsize_bar)

                draw.SimpleText(HS2_TR("Вознесение старейшины", "Elder Ascension", "Ascensão do Ancião", "Ascensión del Anciano"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText("R", "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmatsVita[0])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу
            end
        end
    end)

    hook.Add("HUDPaint", "pr_hudpaint", function()

        local ply = LocalPlayer()
        local pillentity = LocalPlayer().pk_pill_ent
        local screenW, screenH = ScrW(), ScrH()

        if IsValid(pillentity) then
            if pillentity.formTable.pr_initialize then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize / 3
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                draw.SimpleText(HS2_TR("Обнаружение душ", "Soul Detection", "Detecção de Almas", "Detección de Almas"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText("M2", "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmatsVita[1])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу
            

                if pillentity:GetNWInt("m2CD") > CurTime() then
                    local yaxis_bar = yaxis + iconsize
                    local iconsize_bar = math.Clamp((pillentity:GetNWInt("m2CD") - CurTime() ) / 45, 0, 1)

                    local lerpfactoriconsize_bar = Lerp(iconsize_bar, screenW / 12, 0)
                    local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis, yaxis_bar)

                    surface.SetDrawColor(0, 255, 0, 185) 
                    surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize, lerpfactoriconsize_bar)
                end

            end
        end
    end)


    --Locust stuff



    hook.Add("OnEntityCreated", "Locust_initialize", function(ent)
        timer.Simple(0.01, function()
            if !IsValid(ent) then return end
            if ent:GetClass() ~= "pill_ent_costume" then return end
            if not ent.formTable or not ent.GetPuppet then return end -- HS2: Lua-часть костюма ещё не готова
            if not ent.formTable then return end

            if ent.formTable._locust_pill_ds then
                local PuppetEntity = ent:GetPuppet()
                local entityply = ent:GetPillUser()

                if ent.formTable.locust_initialize then
                    ent.formTable:locust_initialize(entityply, ent, PuppetEntity)
                end
            end

            if ent.formTable.HandleAnimEvent_gen then
                local PuppetEntity = ent:GetPuppet()
                local entityply = ent:GetPillUser()

                if IsValid(PuppetEntity) then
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

hook.Add("PlayerButtonDown", "DetectUseKey_locst", function(ply, button)
    local pillentity = ply.pk_pill_ent
    if IsValid(pillentity) then
        if pillentity.formTable.locustkeybinds then
            pillentity.formTable.locustkeybinds(ply, pillentity, button)
        end
    end
end)
hook.Add("Think", "TrackPillCostumes_locust", function()
    for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
        if !IsValid(ent) or not ent.formTable or not ent.GetPillUser then continue end -- HS2: Lua-часть костюма ещё не готова
        local ply = ent:GetPillUser()
        local puppet = ent:GetPuppet()

        if not IsValid(puppet) or not IsValid(ply) then continue end

        if ent.formTable.think_n_locust then
            ent.formTable.think_n_locust(ply, ent)
        end
    end
end)

if SERVER then
    AddCSLuaFile()
    util.AddNetworkString('locust_jumpscare_gen')

    util.AddNetworkString("locustdomainpopup_ui")
    util.AddNetworkString("Locust_setbodygrop4tv")

    net.Receive("Locust_setbodygrop4tv", function()

        local INT = net.ReadInt(32)
        local TV = net.ReadEntity()
        local boolen = net.ReadBool()
        if boolen then
            TV:LocusTVUse()
        end

        TV:SetBodygroup(1,INT)
    end)    

    util.AddNetworkString("Locust_teleport")

    net.Receive("Locust_teleport", function()
        local Player = net.ReadEntity()
        local vector2go2 = net.ReadVector()
        local AngleSet2 = net.ReadAngle()

        pk_pills.getMappedEnt(Player):SetNWInt("locusOnesDemonTeleportCooldown_gen", CurTime() + 1e9)
        Player:SetNWInt("FadingOut_locus_gen", CurTime() +1)
        Player:SetNWInt("duration2_locust", CurTime()-5)
        Player:SetNWInt("Going2Domain", CurTime()-5)
        pk_pills.getMappedEnt(Player):SetNWBool('locust_indomain_gen', false)

        local currentcolor = Player.pk_pill_ent:GetPuppet():GetColor()
        Player.pk_pill_ent:GetPuppet():SetColor(Color(currentcolor.r,currentcolor.g,currentcolor.b, 255))

        local dur = Player.pk_pill_ent:GetPuppet():SequenceDuration(Player.pk_pill_ent:GetPuppet():LookupSequence("Tvability"))
        Player.pk_pill_ent:PillAnim('Tvability')

        pk_pills.getMappedEnt(Player):GetPuppet():SetPos(vector2go2)
        pk_pills.getMappedEnt(Player):GetPuppet():SetAngles(AngleSet2)

        Player:SetVelocity(Player:GetForward()*60)

        Player:SetEyeAngles(AngleSet2)
        Player:SetAngles(AngleSet2)
        Player:SetPos(vector2go2+Vector(0,0,20))
        Player:SetMoveType(MOVETYPE_NONE)
        
        timer.Simple(0.01,function()
            if !IsValid(Player) or !IsValid(pk_pills.getMappedEnt(Player)) then return end
            Player:SetMoveType(MOVETYPE_WALK)

            Player:SetEyeAngles(AngleSet2)
            timer.Simple(0.01,function()
                if !IsValid(Player) or !IsValid(pk_pills.getMappedEnt(Player)) then return end
                Player:SetVelocity(-Player:GetVelocity())
                Player:SetEyeAngles(AngleSet2)
                Player:SetPos(vector2go2)
                timer.Simple(0.01,function()
                    if !IsValid(Player) or !IsValid(pk_pills.getMappedEnt(Player)) then return end
                    Player:SetMoveType(MOVETYPE_NONE)
                    Player:SetEyeAngles(AngleSet2)

                end)
            end)
        end)

        timer.Simple(dur,function()
            if !IsValid(Player) or !IsValid(pk_pills.getMappedEnt(Player)) then return end
            pk_pills.getMappedEnt(Player).teleportcooldown = CurTime() + 30
            pk_pills.getMappedEnt(Player):SetNWInt("locusOnesDemonTeleportCooldown_gen", CurTime() + 30)

            Player.pk_pill_ent.locked = false
            Player.pk_pill_ent.playingsound = false

            Player:RemoveFlags(FL_NOTARGET)
            Player:SetMoveType(MOVETYPE_WALK)
            Player:SetPos(Player:GetPos()+pk_pills.getMappedEnt(Player):GetPuppet():GetForward()*50)
        end)
    end)


    hook.Add("EntityTakeDamage", "tewg_disable_EntityTakeDamage", function(target, dmginfo)
        if target:IsPlayer() then
            local pillentity = target.pk_pill_ent
            if IsValid(pillentity) then
                if pillentity:GetNWBool('locust_indomain_gen') then
                    return false
                end
            end
        end
    end)

    hook.Add("PlayerShouldTakeDamage", "tewg_disable_PlayerShouldTakeDamage", function(ply, attacker)
        local pillentity = ply.pk_pill_ent
        if IsValid(pillentity) then
            if pillentity:GetNWBool('locust_indomain_gen') then
                return false
            end
        end
    end)

else


    -- HS2: своё имя хука — "Locust_velocityxray" перезаписывал пак locust, и подсветка
    -- пиллов сборки (Locust, EYX, мимики, Bon) не рисовалась
    hook.Add("PreDrawHalos", "tewg_pill_xray", function()
        local ply = LocalPlayer()

        local pillentity = ply.pk_pill_ent
        if IsValid(pillentity) then
            if pillentity.formTable._locust_pill_ds == "IT\'S THE AMAZING LOCUST" then

                local entities = {}

                for _, ent in ipairs(ents.GetAll()) do
                    if IsValid(ent) then
                        if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
                            if ent == ply then continue end 
                            if ent == pillentity then continue end 
                            if ent:IsPlayer() and ent:Team() == TEAM_SPECTATOR then continue end

                            if ent:GetColor().a <= 30 then continue end
                            if ent:GetClass() == "pill_puppet" then continue end

                            if ent:GetNWInt("OutlineEntity_locust_gen") >= CurTime() then
                                table.insert(entities, ent)
                            end
                        end
                    end
                end

                if HS2_AuraHalo then HS2_AuraHalo(entities, Color(255, 255, 255), 6, 6, 6, true, true) else HS2_LocalOptimizedHalo(entities, Color(255, 255, 255), 6, 6, 6, true, true) end

            -- HS2: подсветку Sonic.EXE (по таймеру) и Pumpkin Rabbit (ПКМ) рисует режим (HS2_AuraHalos)
            elseif pillentity.formTable.eyx_initialize then
                local entities = {}

                for _, ent in ipairs(ents.GetAll()) do
                    if IsValid(ent) then
                        if ent:IsPlayer() then
                        --    print(ent:GetNWBool("EXETrap"))
                            if ent == ply then continue end 
                            if ent == pillentity then continue end 
                            if ent:IsPlayer() and ent:Team() == TEAM_SPECTATOR then continue end

                            if ent:GetColor().a <= 30 then continue end
                            if ent:GetClass() == "pill_puppet" then continue end

                            if (ent:GetNWBool("EYXjumpscare") and ent:GetNWBool("EYXjumpscare") == true) then
                                table.insert(entities, ent)
                            end
                        end
                    end
                end
                if HS2_AuraHalo then HS2_AuraHalo(entities, Color(255, 0, 0), 2, 2, 1, true, true) else halo.Add(entities, Color(255, 0, 0), 2, 2, 1, true, true) end
            elseif pillentity.formTable.vitamimic_initialize or pillentity.formTable.eldermimic_initialize then
                local entities = {}

                for _, ent in ipairs(ents.GetAll()) do
                    if IsValid(ent) then
                        if ent:IsPlayer() then
                        --    print(ent:GetNWBool("EXETrap"))
                            if ent == ply then continue end 
                            if ent == pillentity then continue end 
                            if ent:IsPlayer() and ent:Team() == TEAM_SPECTATOR then continue end

                            if ent:GetColor().a <= 30 then continue end
                            if ent:GetClass() == "pill_puppet" then continue end

                            if (ent:GetNWBool("vitaHL") and ent:GetNWBool("vitaHL") == true) then
                                table.insert(entities, ent)
                            end
                        end
                    end
                end
                if HS2_AuraHalo then HS2_AuraHalo(entities, Color(255, 0, 0), 2, 2, 1, true, true) else halo.Add(entities, Color(255, 0, 0), 2, 2, 1, true, true) end
            elseif pillentity.formTable.think_n_bon then
                local entities = {}

                for _, ent in ipairs(ents.GetAll()) do
                    if IsValid(ent) then
                        if ent:IsPlayer() then
                        --    print(ent:GetNWBool("EXETrap"))
                            if ent == ply then continue end 
                            if ent == pillentity then continue end 
                            if ent:IsPlayer() and ent:Team() == TEAM_SPECTATOR then continue end

                            if ent:GetColor().a <= 30 then continue end
                            if ent:GetClass() == "pill_puppet" then continue end

                            if (ent:GetNWBool("bonHL") and ent:GetNWBool("bonHL") == true) then
                                table.insert(entities, ent)
                            end
                        end
                    end
                end
                if HS2_AuraHalo then HS2_AuraHalo(entities, Color(3, 252, 248), 3, 3, 2, true, true) else halo.Add(entities, Color(3, 252, 248), 3, 3, 2, true, true) end
            end
        end
    end)

    local preservedmats = {
        [0] = Material("icons/Locust_tv_icon.png"),
        [1] = Material("effects/tvscreen_noise002a"),
        [2] = Material("icons/deploytv_locus.png"),
        [3] = Material("icons/locuststalking_gen.png")
    }

    hook.Add("HUDPaint", "locust_hudpaint", function()

        local ply = LocalPlayer()
        local pillentity = LocalPlayer().pk_pill_ent
        local screenW, screenH = ScrW(), ScrH()

        if IsValid(pillentity) then
            if pillentity:GetNWInt("locusTVCooldown_gen") > 0 and ply:GetNWInt("Going2Domain") < CurTime() and ply:GetNWInt("FadingOut_locus_gen") < CurTime() then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize / 3
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)

                -- number counter

                surface.DrawRect(xaxis, yaxis, iconsize*0.1, iconsize)

                local yaxis_bar = yaxis + iconsize
                local iconsize_bar = math.Clamp(pillentity:GetNWInt("locust_tvtable") / 5, 0, 1)

                local lerpfactoriconsize_bar = Lerp(iconsize_bar, 0, screenW / 12)
                local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis_bar, yaxis)

                surface.SetDrawColor(255, 0, 0, 255) 
                surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize*0.1, lerpfactoriconsize_bar)

                draw.SimpleText("1", "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(preservedmats[2])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу

                draw.SimpleText(HS2_TR("Развернуть ТВ", "Deploy TV", "Implantar TV", "Desplegar TV"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                if pillentity:GetNWInt("locusTVCooldown_gen") > CurTime() then
                    local yaxis_bar = yaxis + iconsize
                    local iconsize_bar = math.Clamp((pillentity:GetNWInt("locusTVCooldown_gen") - CurTime() ) / 5, 0, 1)

                    local lerpfactoriconsize_bar = Lerp(iconsize_bar, screenW / 12, 0)
                    local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis, yaxis_bar)

                    surface.SetDrawColor(0, 255, 0, 185) 
                    surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize, lerpfactoriconsize_bar)
                end

            end

            if pillentity:GetNWInt("locusOnesDemonTeleportCooldown_gen") > 0 and ply:GetNWInt("Going2Domain") < CurTime() and ply:GetNWInt("FadingOut_locus_gen") < CurTime() then
                surface.SetDrawColor(35, 35, 35, 255) 
                local iconsize = screenW / 12
                local xaxis = iconsize + iconsize / 2
                local yaxis = screenH - iconsize * 1.4 -- HS2: крупные плашки, отступ от низа экрана
                surface.DrawRect(xaxis, yaxis, iconsize, iconsize)


                if pillentity:GetNWInt("locust_tvtable") <= 0 then 
                    draw.SimpleText(HS2_TR("Отключено", "Disabled", "Desativado", "Desactivado"), "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 0, 0), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                else
                    draw.SimpleText("2", "DermaLarge", xaxis+ScreenScale(1), yaxis+ScreenScale(1), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                    
                end

                if pillentity:GetNWInt("locust_tvtable") <= 0 then 
                    surface.SetDrawColor(0,0, 0, 255)
                else
                    surface.SetDrawColor(255, 255, 255, 255)
                end
                surface.SetMaterial(preservedmats[3])
                surface.DrawTexturedRect(xaxis + iconsize * 0.1, yaxis + iconsize * 0.16, iconsize * 0.8, iconsize * 0.8) -- HS2: иконка крупнее, отступ сверху под клавишу

                draw.SimpleText(HS2_TR("Телевизионная погоня", "Televisional pursuit", "Perseguição pela TV", "Persecución por TV"), "Trebuchet18", xaxis+iconsize/2, yaxis+iconsize*0.85, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            

                if pillentity:GetNWInt("locusOnesDemonTeleportCooldown_gen") > CurTime() then
                    local yaxis_bar = yaxis + iconsize
                    local iconsize_bar = math.Clamp((pillentity:GetNWInt("locusOnesDemonTeleportCooldown_gen") - CurTime() ) / 30, 0, 1)

                    local lerpfactoriconsize_bar = Lerp(iconsize_bar, screenW / 12, 0)
                    local lerpfactoriyaxis_bar = Lerp(iconsize_bar, yaxis, yaxis_bar)

                    surface.SetDrawColor(0, 255, 0, 185) 
                    surface.DrawRect(xaxis, lerpfactoriyaxis_bar, iconsize, lerpfactoriconsize_bar)
                end

            end

            if pillentity:GetNWBool('locust_indomain_gen') or ply:GetNWInt("Going2Domain") >= CurTime() or ply:GetNWInt("FadingOut_locus_gen") >= CurTime() then
                
                --[[ Kind of flashing lights like, don't like
                if pillentity:GetNWBool('locust_indomain_gen') and ply:GetNWInt("Going2Domain") < CurTime() and ply:GetNWInt("FadingOut_locus_gen") < CurTime() and ply:GetNWInt("duration2_locust") < CurTime() then

                    surface.SetMaterial(preservedmats[1])
                    surface.SetDrawColor(255, 255, 255, math.random(100, 200)) 
                    surface.DrawTexturedRectUV(
                        0, 0, screenW, screenH,
                        math.random(), math.random(),
                        math.random(1, 2), math.random(1, 2) 
                    )
                end]]

                local numbfactor = 0.3

                if ply:GetNWInt("Going2Domain") >= CurTime() then
                    local duration = SoundDuration("gentoi/anologhorror/locust/backintime.wav") *0.50
                    local lerpFactor = math.Clamp((ply:GetNWInt("Going2Domain")-CurTime() ) / duration, 0, duration)
                    numbfactor = Lerp(lerpFactor, 0.3, 1)
                end
                if ply:GetNWInt("FadingOut_locus_gen") >= CurTime() then
                    local lerpFactor = math.Clamp((ply:GetNWInt("FadingOut_locus_gen")-CurTime() ) / 1, 0, 1)
                    numbfactor = Lerp(lerpFactor, 1, 0.3)
                end

                local brightnessfactor = 0
                if ply:GetNWInt("duration2_locust") >= CurTime() then 
                    local lerpFactor = math.Clamp((ply:GetNWInt("duration2_locust")-CurTime() ) / 1, 0, 1)
                    brightnessfactor = Lerp(lerpFactor, -1, 0)
                else
                    if ply:GetNWInt("duration2_locust") + 1 >= CurTime() then 
                        local lerpFactor = math.Clamp((ply:GetNWInt("duration2_locust")+1-CurTime() ) / 1, 0, 1)
                        brightnessfactor = Lerp(lerpFactor, 0, -1)
                    end
                end

                local pp_colour_contrast = 1

                local colorModify = {
                    ["$pp_colour_addr"] = 0,
                    ["$pp_colour_addg"] = 0,
                    ["$pp_colour_addb"] = 0,
                    ["$pp_colour_brightness"] = brightnessfactor,
                    ["$pp_colour_contrast"] = 1,
                    ["$pp_colour_colour"] = numbfactor,
                    ["$pp_colour_mulr"] = 0,
                    ["$pp_colour_mulg"] = 0,
                    ["$pp_colour_mulb"] = 0
                }

                DrawColorModify(colorModify)

                -- left
                surface.SetDrawColor(0, 0, 0, 255) 

                local Xaxis = 0
                if ply:GetNWInt("Going2Domain") >= CurTime() then
                    local duration = SoundDuration("gentoi/anologhorror/locust/backintime.wav") *0.50
                    local lerpFactor = math.Clamp((ply:GetNWInt("Going2Domain")-CurTime() ) / duration, 0, duration)
                    Xaxis = Lerp(lerpFactor, 0, 0 - screenW/5)
                end
                if ply:GetNWInt("FadingOut_locus_gen") >= CurTime() then
                    local lerpFactor = math.Clamp((ply:GetNWInt("FadingOut_locus_gen")-CurTime() ) / 1, 0, 1)
                    Xaxis = Lerp(lerpFactor, 0 - screenW/5, 0)
                end

                surface.DrawRect(Xaxis, 0, screenW/5, screenH)

                -- right
                surface.SetDrawColor(0, 0, 0, 255) 

                local Xaxis = screenW-screenW/5
                if ply:GetNWInt("Going2Domain") >= CurTime() then
                    local duration = SoundDuration("gentoi/anologhorror/locust/backintime.wav") *0.50
                    local lerpFactor = math.Clamp((ply:GetNWInt("Going2Domain")-CurTime() ) / duration, 0, duration)
                    Xaxis = Lerp(lerpFactor, screenW-screenW/5, screenW)
                end
                if ply:GetNWInt("FadingOut_locus_gen") >= CurTime() then
                    local lerpFactor = math.Clamp((ply:GetNWInt("FadingOut_locus_gen")-CurTime() ) / 1, 0, 1)
                    Xaxis = Lerp(lerpFactor, screenW, screenW-screenW/5)
                end
                surface.DrawRect(Xaxis, 0, screenW/5, screenH)

                -- top
                surface.SetDrawColor(0, 0, 0, 255) 

                local Yaxis = 0
                if ply:GetNWInt("Going2Domain") >= CurTime() then
                    local duration = SoundDuration("gentoi/anologhorror/locust/backintime.wav") *0.50
                    local lerpFactor = math.Clamp((ply:GetNWInt("Going2Domain")-CurTime() ) / duration, 0, duration)
                    Yaxis = Lerp(lerpFactor, 0, 0-screenH/10)
                end
                if ply:GetNWInt("FadingOut_locus_gen") >= CurTime() then
                    local lerpFactor = math.Clamp((ply:GetNWInt("FadingOut_locus_gen")-CurTime() ) / 1, 0, 1)
                    Yaxis = Lerp(lerpFactor, 0-screenH/10, 0)
                end
                surface.DrawRect(0, Yaxis, screenW, screenH/10)

                -- bottom
                surface.SetDrawColor(0, 0, 0, 255) 

                local Yaxis = screenH-screenH/10
                if ply:GetNWInt("Going2Domain") >= CurTime() then
                    local duration = SoundDuration("gentoi/anologhorror/locust/backintime.wav") *0.50
                    local lerpFactor = math.Clamp((ply:GetNWInt("Going2Domain")-CurTime() ) / duration, 0, duration)
                    Yaxis = Lerp(lerpFactor, screenH-screenH/10, screenH)
                end
                if ply:GetNWInt("FadingOut_locus_gen") >= CurTime() then
                    local lerpFactor = math.Clamp((ply:GetNWInt("FadingOut_locus_gen")-CurTime() ) / 1, 0, 1)
                    Yaxis = Lerp(lerpFactor, screenH, screenH-screenH/10)
                end
                surface.DrawRect(0, Yaxis, screenW, screenH/10)

                if pillentity:GetNWBool('locust_indomain_gen') and ply:GetNWInt("Going2Domain") < CurTime() and ply:GetNWInt("FadingOut_locus_gen") < CurTime() and ply:GetNWInt("duration2_locust") < CurTime() then

                    draw.SimpleText('Television '.. pillentity:GetNWInt("CurrentSpectatingCamera"), "CloseCaption_BoldItalic", 0 +ScreenScale(15), 0 + ScreenScale(15), Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                end

            end
        end
    end)

    net.Receive("locustdomainpopup_ui", function()
        local entity = net.ReadEntity()
        local tvstable = net.ReadTable()
        local player = LocalPlayer()
        if not IsValid(entity) then return end

        local function resetthepowerbreak(chosen, numb, bool)
            for i,v in ipairs(tvstable) do
                net.Start("Locust_setbodygrop4tv")
                    
                if chosen == v then net.WriteInt(numb,32) else net.WriteInt(0,32) end
                net.WriteEntity(v)
                if chosen == v then

                    net.WriteBool(bool)
                else
                    net.WriteBool(false)
                end
                    
                net.SendToServer()
            end
            
        end

        local locustframe = vgui.Create("DFrame")
        locustframe:SetTitle("")
        locustframe:SetSize(900, 200)
        locustframe:Center()
        locustframe:MakePopup()
        locustframe:ShowCloseButton(false)
        locustframe.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 0))
        end
        locustframe:SetPos(ScrW() / 2 - 450, ScrH() - 300)

        local currentTV = tvstable[1]
        locustframe.OnRemove = function() HS2_PillCamReleaseLater() end -- HS2
        resetthepowerbreak(tvstable[1],1, false)
        local selectedIndex = 1 
        pk_pills.getMappedEnt(LocalPlayer()):SetNWInt("CurrentSpectatingCamera",selectedIndex)


        local hookID = "locust_cameraview_" .. LocalPlayer():SteamID()
        HS2_PillCamTakeOver(hookID) -- HS2: захват камеры с возвратом чужих хуков (hs2_addons.lua)

        hook.Add('CalcView', hookID, function(ply, pos, angles, fov)
            if ply == player then
                if not IsValid(currentTV) then
                    hook.Remove('CalcView', hookID)
                    HS2_PillCamReleaseLater()
                    return
                end

                local view = {
                    origin = currentTV:GetPos() + Vector(0,0,10),
                    angles = currentTV:GetAngles()+Angle(0,-90,0), -- I made it so that the TV roted 90 degrees earlier, so time to undo
                    fov = 60,
                    drawviewer = false
                }
                return view
            end
        end)


        for i, tv in ipairs(tvstable) do
            local buttonSize = 100
            local spacing = 15
            local centerX = locustframe:GetWide() / 2 - buttonSize / 2
            local yPos = locustframe:GetTall() / 2 - buttonSize / 2

            local button = vgui.Create("DButton", locustframe)
            button:SetSize(buttonSize, buttonSize)
            button:SetText("")

            if i == 1 then
                button:SetPos(centerX, yPos)
            else
                local step = math.floor((i - 2) / 2) + 1
                local dir = (i % 2 == 0) and 1 or -1
                local xPos = centerX + dir * (step * (buttonSize + spacing))
                button:SetPos(xPos, yPos)
            end

            button.Paint = function(self, w, h)
                if selectedIndex == i then
                    surface.SetDrawColor(0, 255, 0) 
                else
                    surface.SetDrawColor(255, 255, 255) 
                end
                surface.SetMaterial(preservedmats[0])
                surface.DrawTexturedRect(0, 0, buttonSize, buttonSize)

                draw.SimpleText(i, "DermaLarge", 40, h / 2 + 20, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            button.DoClick = function()
                surface.PlaySound("gentoi/anologhorror/locust/camerachance.wav")
                if currentTV ~= tv then
                    currentTV = tv
                    selectedIndex = i
                    pk_pills.getMappedEnt(LocalPlayer()):SetNWInt("CurrentSpectatingCamera",selectedIndex)
                    resetthepowerbreak(tv,1, false)
                else

                    hook.Remove('CalcView', hookID)

                    resetthepowerbreak(tv,2 , true)
                    
                    net.Start("Locust_teleport")
                    net.WriteEntity(LocalPlayer())
                    net.WriteVector(tv:GetPos())
                    net.WriteAngle(tv:GetAngles() + Angle(0,-90,0))
                    net.SendToServer()
                    locustframe:Close()

                    HS2_PillCamReleaseLater()
                    
                end
            end
        end
    end)


    net.Receive('locust_jumpscare_gen', function()
        local ent = net.ReadEntity()
        local state = net.ReadBool()
        local startTime = CurTime()

        local hookID = "locust_jumpscare_" .. LocalPlayer():SteamID()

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
                
                local targetFOV = 80 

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


local function locusjackietien_jumpscare(ply, ent, duration, customanimstuff)
    if not ent.IsInJumpscare then ent.IsInJumpscare = 0 end
    if ent.IsInJumpscare >= CurTime() then return end

    local jumpscare_entity = nil

    for _, ent2 in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 90)) do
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
        
        ent.JuumpscareStart = CurTime()

        ent.jumpscare_entity = jumpscare_entity
        ent.entitylastpos = jumpscare_entity:GetPos()
        ent.entitylastang = jumpscare_entity:GetAngles()

        local targetAngle = (ply:GetPos() - jumpscare_entity:GetPos()):Angle()

        targetAngle.p = 0
        targetAngle.r = 0

        ply:SetNWInt("DisableMovement_jumpscare_pill_locust", duration+CurTime())
        jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_locust", duration+CurTime())

        ent.IsInJumpscare = CurTime() + duration

        local puppet = ent:GetPuppet()

        if jumpscare_entity:IsPlayer() then
            net.Start('locust_jumpscare_gen')
            net.WriteEntity(puppet)
            net.WriteBool(true)
            net.Send(jumpscare_entity)
        else
            jumpscare_entity:NextThink(duration+0.1+CurTime())
        end
        
        jumpscare_entity:AddFlags(FL_NOTARGET)

        timer.Simple(duration, function()
            if !(IsValid(jumpscare_entity)) or !IsValid(ent) then return end
            ent.jumpscare_entity = nil
            jumpscare_entity:SetPos(ent.entitylastpos)
            jumpscare_entity:SetAngles(ent.entitylastang)
            if jumpscare_entity:IsPlayer() then
                net.Start('locust_jumpscare_gen')
                net.WriteEntity(puppet)
                net.WriteBool(false)
                net.Send(jumpscare_entity)
                jumpscare_entity:Kill(ply)
            else
                jumpscare_entity:TakeDamage(1e9, ply)
            end

            ent:RemoveCallOnRemove("locustJumpscare"..ent:EntIndex())

        end)
        ent:CallOnRemove("locustJumpscare"..ent:EntIndex(), function()
            if !IsValid(jumpscare_entity) then return end

            jumpscare_entity:RemoveFlags(FL_NOTARGET)
            ent.jumpscare_entity = nil

            if jumpscare_entity:IsPlayer() then
                net.Start('locust_jumpscare_gen')
                net.WriteEntity(puppet)
                net.WriteBool(false)
                net.Send(jumpscare_entity)
            else
                jumpscare_entity:NextThink(CurTime())
            end
            jumpscare_entity:SetPos(ent.entitylastpos)
            jumpscare_entity:SetAngles(ent.entitylastang)
            jumpscare_entity:SetNWInt("DisableMovement_jumpscare_pill_locust", CurTime())
        end)

        customanimstuff()
    end
end

hook.Add("SetupMove", "DisablePlayerMovement_locust", function(ply, mv, cmd)
    if ply:GetNWInt("DisableMovement_jumpscare_pill_locust") >= CurTime() or ply:GetNWInt("Going2Domain") >= CurTime() then
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        mv:SetUpSpeed(0)
        mv:SetButtons(0)
    end
end)

-- end of locust stuff

pk_pills.packStart("tewg's edited pill collection","tewg's edited pill collection","icon/tewg.png")

--EXE (evil tall FAKE sonic)

pk_pills.register("pill_exemod",{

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

    _exe_pill_smth = "boo",
	
    moveSpeed={
        walk=50,
        run=420,
        ducked=100,
    },
	
    sounds={
		melee="dark/EXE/kill.wav",
        sound1="dark/EXE/g2.wav",
        sound2="dark/EXE/h2.wav",
		jumpscare="dark/EXE/kill.wav",
		charge="dark/EXE/tooslow.wav",
		chargehit="dark/EXE/grab.wav",
		missattack="dark/EXE/missattack.wav",
		placetrap="dark/EXE/placetrap.wav",
		trap="dark/EXE/trap.wav",
		detect="dark/EXE/detect.wav",
        trap="dark/EXE/trap.wav",
    },
	

    type="ply",

    camera={
        offset = Vector(0, 0, 90),
        dist=120
    },
	
    jumpPower=0,
	
    health=25000,
	
	movePoseMode="xy",
		aim={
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
                for i,thing in ipairs(ents.FindInSphere(ent:GetPos(), 90)) do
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
                            if v:GetPos():Distance(ply:GetPos()) > 90 then return "failed" end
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
                                        if v:IsPlayer() and v:Alive() then
                                            -- r94: do not double-account a death or bypass HS2 kill protections.
                                            v.HS2_KillCredit = ply
                                            v:SetNoDraw(false)
                                            v:SetNotSolid(false)
                                            v:Kill(ply)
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
	
    -- HS2: только метка «это EXE» (HUD способностей, подсветка). Подсветку живых раз в
    -- hs2_exe_wh_interval сек делает режим на сервере (hs2_pillfix.lua): здесь она шла только
    -- на клиенте, со сдвинутыми аргументами и общими таймерами "YouCantRun"/"Wait"
    exe_initialize = function() end,
    --Right Click Attack Function
    attack2 = {
        mode = "trigger",
        func = function(ply, ent)
        local cooldownKey = ply:SteamID().."EXE_DASHCOOLDOWN"
        local cooldownTimerKey = ply:SteamID().."dashcooldown"
        
    --[[
     local timeLeft = timer.TimeLeft(cooldownTimerKey)
            if timeLeft and timeLeft > 0 then
                ply:custommessage(
                    Color(137, 222, 255), "You must wait", 
                    Color(255, 34, 39), " " .. math.Round(timeLeft, 1) .. " seconds ", 
                    Color(137, 222, 255), "before you can use ", 
                    Color(139, 0, 0), "Rush ", 
                    Color(137, 222, 255), "again."
                )
            end
    ]]
        if ply:GetNWInt("EXE_DASHCOOLDOWN2") == true then
           
            return
        end
        ply:SetNWBool("EXE_DASHCOOLDOWN2", true)
        ent:SetNWInt("exeDashCD", CurTime() + 17)
            timer.Create(cooldownTimerKey, 17.0, 1, function()
                if IsValid(ply) then
                    ply:SetNWBool("EXE_DASHCOOLDOWN2", false)
                end
            end)

            ent:PillSound("charge")
            ply:SetRunSpeed(550)
            ply:SetWalkSpeed(100)
            ent.formTable.anims.default.run = "charge"
            timer.Simple(0.7, function()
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
                    if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- r22: только живые выжившие (в Double Trouble не задевает второго киллера)
    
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
                    ply:SetRunSpeed(HS2_KRunU())
                    ply:SetWalkSpeed(HS2_KWalkU())
                    if IsValid(ent) then ent.formTable.anims.default.run = "run" end
                end
    
                timer.Remove("damage_heartbeat_" .. ply:EntIndex())
            end)
        end
    },
    
    noragdoll=true,
	
    reload = function(ply, ent)
    -- Ensure variables for the trap entity and its active state
    if not ent.trap then ent.trap = {} end
    if not ent.trapPoint then ent.trapPoint = {} end
    if not ent.isTrapActive then
        ent.isTrapActive = {}
        ent.trappedPlayer = {}
    end

    if #ent.trapPoint < 6 then
        local currentTrap = #ent.trapPoint+1
        -- Set the teleport point at the player's position
        ent.trapPoint[currentTrap] = ply:GetPos()
        ent.isTrapActive[currentTrap] = false
        ent.isTrapActive[currentTrap] = nil

        ent:PillAnim("placetrap")
        ent:PillSound("placetrap")
        ply:Freeze(true)

        timer.Simple(1, function()
            ply:Freeze(false)

            -- Create the trap entity
            local trap = ents.Create("prop_dynamic")
            if not IsValid(trap) then return end
            
            trap:SetModel("models/pep/peppino/trap.mdl") -- Use your trap model
            trap:SetPos(ent.trapPoint[currentTrap])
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

            ent.trap[currentTrap] = trap
            ent:SetNWInt("exeTraps", #ent.trap)
			timer.Simple(180, function()
			    if IsValid(trap) and trap then
				    trap:Remove()
                    ent.trap[currentTrap] = nil
                    ent.trapPoint[currentTrap] = nil
                    ent:SetNWInt("exeTraps", #ent.trap)
				end
			end )

            -- Start the trap detection timer
            timer.Create("TrapCheck_" .. trap:EntIndex(), 0.2, 0, function()
                if not IsValid(trap) then
                    timer.Remove("TrapCheck_" .. trap:EntIndex())
                    return
                end

                for _, v in ipairs(ents.FindInSphere(trap:GetPos(), 64)) do -- 20m detection range
                    if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- r22: только живые выжившие (в Double Trouble не задевает второго киллера)
                    if v ~= ply and not ent.isTrapActive[currentTrap] then
                        if v:IsPlayer() then
                                                    if not IsValid(v) then return end
                        if v:GetNWBool("InPill") == true then return end
                        if v:GetNWInt("badguy") == true then return end
						if !v:Alive() then return end
                        -- HS2: в погоне ускорение от ловушки не выше hs2_exe_boost_chase_kmh (40 км/ч)
                        ply:SetRunSpeed(HS2_ExeTrapBoostU and HS2_ExeTrapBoostU(ply, 550) or 550)
						ply:SetWalkSpeed(200)
						timer.Simple(2, function()
						    if IsValid(ply) and IsValid(ent) then
							    ply:SetRunSpeed(HS2_KRunU())
					    	    ply:SetWalkSpeed(HS2_KWalkU())
							end
						end )
                        if HS2_ExeTrapFX then HS2_ExeTrapFX(trap, v) end
                        -- Trap activation
                        ent.isTrapActive[currentTrap] = true
                        ent.trappedPlayer[currentTrap] = v

                        -- Teleport player to trap
                        -- Apply effects
                        if v:IsPlayer() and v:Team() == TEAM_SPECTATOR then return end
                        v:TakeDamage(15, ply) -- Initial damage
                        v:SetNWBool("EXETrap", true)
                        v:Freeze(true) -- Freeze the player
                        v:EmitSound("player/pl_pain5.wav", 100, 100) -- Agony scream
                        ent:PillSound("detect")
                        -- Damage over time for pain effect
                        timer.Create("TrapDamage_" .. v:EntIndex(), 0.5, 3, function()
                            if IsValid(v) then
                                v:TakeDamage(7, ply)
                                v:EmitSound("dark/EXE/trapgrabbing.wav", 110, 100)
                            end
                        end)

                        -- Unfreeze after 2 seconds
                        timer.Simple(2, function()
                            if IsValid(v) then
                                v:Freeze(false)
                                v:SetNWBool("EXETrap", false)
                                ent.isTrapActive[currentTrap] = false
                                ent.trappedPlayer[currentTrap] = nil

                                -- Remove the trap model
                                if IsValid(trap) then
                                    trap:Remove()
                                end
                                ent.trap[currentTrap] = nil
                                ent.trapPoint[currentTrap] = nil
                                ent:SetNWInt("exeTraps", #ent.trap)
                                timer.Remove("TrapDamage_" .. v:EntIndex())
                                timer.Remove("TrapCheck_" .. trap:EntIndex())
                            end
                        end)
		                ply:custommessage(Color(179, 216, 230), "Trap has been activated!")
                        end
                    end
                end
            end)

            ent:DeleteOnRemove(trap)
            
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

--EYX

pk_pills.register("pill_EYXmod",{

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
        run=420,
        ducked=32,
    },
	
    sounds={
		melee="dark/EYXnew/kill.mp3",
		jumpscare="dark/EYXnew/kill.mp3",
		loop_stare="dark/EYXnew/idle.mp3",
		leap="dark/EYXnew/leap.mp3",
		appear2="dark/EYXnew/appear2.mp3",
		phase="dark/EYXnew/phase.mp3",
		missattack="dark/EYXnew/missattack.mp3",
        land="dark/EYXnew/land.mp3",
    },
	

    type="ply",

    camera={
        dist=170
    },
	
    jumpPower=0,
	
    health=25000,
	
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
        for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 120)) do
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
                    -- r94: one-shot finishers must use the protected HS2 Kill path.
                    entity:SetNoDraw(false)
                    entity:SetNotSolid(false)
                    entity:Kill(ply)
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
            return
        end

        if not ply.isInvisible and not ply.isOnCooldown then
            -- Make the player invisible by setting a fully transparent material and color
            --print(ent:GetPuppet())
            ent.formTable.anims.default.run = "idle"
            ent.formTable.anims.default.walk = "idle"
            ent:GetPuppet():SetColor(Color(0, 0, 0, 0))
			ply:SetNWBool("EYXjumpscare2", true)
            ent:PillSound("phase")
            ply.InvisEYX = false
            ply:SetRunSpeed(550)
            ply:SetWalkSpeed(550)
            ply.isInvisible = true
            net.Start("EYXTPEFFECT")
            net.WriteEntity(ply)
            net.Broadcast()
            timer.Simple(1, function() if IsValid(ply) then ply.InvisEYX = true end end)
        elseif ply.isInvisible and not ply.isOnCooldown and ply.InvisEYX == true then
            ent.formTable.anims.default.run = "run"
            ent.formTable.anims.default.walk = "walk"
		    ply:SetNWBool("EYXjumpscare2", false)
            -- Affect all entities in front of the player within a cone radius
            local startPos = ply:GetPos() + ply:OBBCenter() -- Get the position of the entity
            local forwardDir = ply:GetForward() -- The forward direction
            local coneAngle = math.cos(math.rad(100)) -- Define the cone angle (45 degrees)
            local entitiesInCone = ents.FindInCone(startPos, forwardDir, 100, coneAngle) -- Find entities in the cone with 50 units radius

            -- Loop through each entity found in the cone and apply the effect
            for _, affectedEnt in ipairs(entitiesInCone) do
                if HS2_PillSkipTarget and HS2_PillSkipTarget(affectedEnt, ply) then continue end -- r22: только живые выжившие (в Double Trouble не задевает второго киллера)
                if affectedEnt ~= ply and IsValid(affectedEnt) and affectedEnt:IsPlayer() or affectedEnt:IsNPC() then
                    affectedEnt:SetNWBool("EYXjumpscare", true)
                    timer.Simple(7.3, function() 
                        if IsValid(affectedEnt) then 
                            affectedEnt:SetNWBool("EYXjumpscare", false) 
                        end 
                    end)
					timer.Simple(3, function()
                         if IsValid(affectedEnt) then
                             if affectedEnt:IsPlayer() then
                                affectedEnt:Freeze(false) 
                            end 
                        end 
                    end)
					affectedEnt:EmitSound("dark/EYX/eyx_stun.mp3", 110)
					if affectedEnt:IsPlayer() then affectedEnt:Freeze(true) end
				--	print("DIDJUMPSCARESTATIC")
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
                    ply:SetRunSpeed(HS2_KRunU())
                    ply:SetWalkSpeed(HS2_KWalkU())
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
                    ent:SetNWInt("invisibleCD", CurTime() + 20)
                    timer.Create(ply:SteamID().."invicooldown", 20, 1, function()
                        ply.isOnCooldown = false
                    end)
                end
            end)
        end
    end
},

    eyx_initialize=function(ply,ent, puppet)
        ent:SetNWInt("jumpCD", 0)
        ent:SetNWInt("invisibleCD", 0)
    end,

    noragdoll=true,
	
	-- R click function
   	reload=function(ply,ent)
	end,
	
    -- F Click function
    flashlight=function(ply,ent)
        ent:PillSound("sound2")
    end,
	
	-- Jump Attack Spacebar Function 
    jump = function(ply, ent)
	    if ply.isInvisible == true then return end
        if ply:GetNWInt(ply:SteamID().."EYX_LEAPCOOLDOWN") == 1 then
            
        else
            ent:PillAnim("startleap")
            ent:PillSound("leap")
    
            
            ply:Freeze(true)



    
            local damageActive = true
    
            timer.Simple(0.38, function()
                ent:PillAnim("leap")

                local forwardVelocity = ply:GetForward() * 1700 -- Adjust the forward velocity as needed
                local upwardVelocity = Vector(0, 0, 250) -- Adjust the upward velocity as needed
                local leapVelocity = forwardVelocity + upwardVelocity
                ply:SetVelocity(leapVelocity)
    
                -- Continuously damage entities around the player while in leap animation
                local function damageEntities()
                    if not IsValid(ply) or not IsValid(ent) or not damageActive then
                        return
                    end
    
                    for _, v in pairs(ents.FindInSphere(ent:GetPos(), HS2_CVN("hs2_eyx_leap_radius", 80))) do
                        if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- r22: только живые выжившие (в Double Trouble не задевает второго киллера)
                        if v ~= ply and v:Health() > 0 and (v:IsPlayer() or v:IsNPC()) then
                            v:TakeDamage(999999, ply)
                        end
                    end
                end
    
                -- Create a timer to call `damageEntities` every frame (or every few milliseconds)
                local damageTimer = timer.Create("damage_heartbeat_" .. ply:EntIndex(), 0.1, 0, function()
                    damageEntities()
                end)
    
                timer.Simple(1.05, function()
                    if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    local forwardVelocity = ply:GetForward() * -1000 -- Adjust the forward velocity as needed
                    local upwardVelocity = Vector(0, 0, -1000) -- Adjust the upward velocity as needed
                    local leapVelocity = forwardVelocity + upwardVelocity
                    ply:SetVelocity(leapVelocity)
    
                    ent:PillAnim("land")
                    ent:PillSound("land")
    
                    -- Stop the damage logic
                    damageActive = false
                    timer.Remove("damage_heartbeat_" .. ply:EntIndex())
    
                    timer.Simple(1.6, function()
     if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
     
                            ply:Freeze(false)

                    end)
                end)
    
                ply:SetNWInt(ply:SteamID().."EYX_LEAPCOOLDOWN", 1)
                ent:SetNWInt("jumpCD", CurTime() + 20)
                timer.Create(ply:SteamID().."leapcooldown", 20.0, 1, function()
                    ply:SetNWInt(ply:SteamID().."EYX_LEAPCOOLDOWN", 0)
                end)
            end)
        end
    end
})

-- VITA CARNIS

pk_pills.register('pill_vitamimicmod',{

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
        run=510,
        ducked=0,
    },
	
    sounds={
        jumpscare='VITA/Jumpscares/Mimic_kill.wav',
        ascension='vita/Mimic_ascension.wav',
        descension='vita/Mimic_descension.wav',
        instinct='vita/Mimic_instinct.wav',
    },
	

    type='ply',

    camera={
        dist=90
    },
	
    jumpPower=0,
	
    health=25000,
	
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

                    if ent:GetNWInt("timeInvisible") + 30 < 120 then
                        ent:SetNWInt("timeInvisible", ent:GetNWInt("timeInvisible") + 30)
                    else
                        ent:SetNWInt("timeInvisible", 120)
                    end
                    ply.killstoelder = ply.killstoelder + 1
                    ent:SetNWInt("kills", ply.killstoelder)
                    --ply:ChatPrint('Kills to elder: ' .. ply.killstoelder)
    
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
        func = function(ply, ent,extra)
            if ply.OnHold then return end

            ply.OnHold = true

            local pill = ent:GetPuppet()
            
            if not pill.Cloaked and extra ~= true then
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
                ent:PillSound('ascension')
                ent:PillAnim('crouch')

                ply:Freeze(true)
                timer.Simple(1.2, function()
                    timer.Create( timname, 0, 25, function()  
                        if not IsValid(pill) then return end
                    
                        local color = pill:GetColor()

                        local alpha = color.a - 9

                        color.a = alpha

                        pill:SetColor(color)
                    end)
                
                    -- Variable determined
                    pill.Cloaked = true
                    timer.Simple(2.4, function()
                        if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                        ply:Freeze(false)
                    end)
                end)
            elseif pill.Cloaked or extra == true then
                ply:SetRunSpeed(80)
                ply:SetWalkSpeed(80)
                ent.formTable.anims.default.run = "walk"
                ent:PillSound('descension')
                -- Sets Color
                pill:SetColor(Color(255, 255, 255, 30))

                -- Create unique timername to avoid multiplay bugs
                local timname = 'vitaUncloak'
    
                while timer.Exists(timname) do
                    timname = timname .. '1'
                end

                -- Gradually increase alpha
                timer.Create( timname, 0, 25, function() 
                    if not IsValid(pill) then return end
                    
                    local color = pill:GetColor()

                    local alpha = color.a + 9

                    color.a = alpha

                    pill:SetColor(color)
                end)

                timer.Simple(1.7, function()
                    if not (IsValid(ply) and IsValid(ent) and IsValid(pill)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    ent.formTable.anims.default.run = "run"
                    ply:SetRunSpeed(510)

                    -- Variable determined
                    pill.Cloaked = false
                end)
            end

            -- Timer to reset hold state

            timer.Simple(1.7, function()
                if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ply.OnHold = false
            end)
        end,
    },
    
    vitamimic_initialize=function(ply,ent, puppet)
        ent:SetNWInt("timeInvisible", 5)
    end,

    noragdoll=true,
	
	-- R click function
   	reload=function(ply,ent)
        if ply.killstoelder and ply.killstoelder >= 4 then
            ply:Freeze(true)
         --   ply:ChatPrint('Transforming')
            timer.Simple(0.2, function()
                net.Start('Transformstart')
                net.Send(ply)
            end)
            timer.Simple(2.5, function() if not (IsValid(ply) and IsValid(ent)) then return end -- animation length
                ply:Freeze(false)
                pk_pills.apply(ply, ent.formTable.printName == 'Vita Mimic' and 'pill_eldermimicmod')
                net.Start('Transformend')
                net.Send(ply)
                ply.killstoelder = 0
            end)
        end
    end,
	
    -- F Click function
    flashlight=function(ply,ent)

    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)
        local puppet = ent:GetPuppet()
        print(ent:GetNWInt("hlCD"))
        if ent:GetNWInt("hlCD") < CurTime() and not puppet.OnHold then
            ply:SetRunSpeed(80)
            ent.formTable.anims.default.run = "walk"
            puppet.OnHold = true

            people = {}
    
            ent:SetNWInt("hlCD", CurTime() + 20)

            ent:PillSound("instinct")
            for _, person in ipairs(ents.FindInSphere(puppet:LocalToWorld(Vector(0, 0, 50)), 24000)) do
                if IsValid(person) and (person:IsPlayer() or person:IsNextBot() or person:IsNPC()) then
                    person:SetNWBool("vitaHL", true)
                    table.insert(people, person)
                end
            end

            timer.Create("Waittt", 4, 1, function()
                if not IsValid(ent) then return end
                ent.formTable.anims.default.run = "run"
                ply:SetRunSpeed(510)
                puppet.OnHold = false
            end)

            timer.Create("Wait", 7, 1, function()
                for _, p in ipairs(people) do
                    if not IsValid(p) then return end
                    p:SetNWBool("vitaHL", false)
                end
            end)
        end
    end
})

--Elder mimic

pk_pills.register('pill_eldermimicmod',{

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
        jumpscare='VITA/Jumpscares/ElderMimic-kill.wav',
        ascension='vita/Mimic_ascension.wav',
        descension='vita/Mimic_descension.wav',
        instinct='vita/Mimic_instinct.wav',
    },
	

    type='ply',

    camera={
        dist=90,
    },
	
    jumpPower=0,
	
    health=25000,
	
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

                    if ent:GetNWInt("timeInvisible") + 30 < 120 then
                        ent:SetNWInt("timeInvisible", ent:GetNWInt("timeInvisible") + 30)
                    else
                        ent:SetNWInt("timeInvisible", 120)
                    end
    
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
        func = function(ply, ent,extra)
            if ply.OnHold then return end

            ply.OnHold = true

            local pill = ent:GetPuppet()
            
            if not pill.Cloaked and extra ~= true then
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
                ent:PillSound('ascension')
                ent:PillAnim('crouch')

                ply:Freeze(true)
                timer.Simple(1.2, function()
                    timer.Create( timname, 0, 25, function()  
                        if not IsValid(pill) then return end
                    
                        local color = pill:GetColor()

                        local alpha = color.a - 9

                        color.a = alpha

                        pill:SetColor(color)
                    end)
                
                    -- Variable determined
                    pill.Cloaked = true
                    timer.Simple(2.4, function()
                        if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                        ply:Freeze(false)
                    end)
                end)
            elseif pill.Cloaked or extra == true then
                ply:SetRunSpeed(85)
                ply:SetWalkSpeed(85)
                ent.formTable.anims.default.run = "walk"
                ent:PillSound('descension')
                -- Sets Color
                pill:SetColor(Color(255, 255, 255, 30))

                -- Create unique timername to avoid multiplay bugs
                local timname = 'vitaUncloak'
    
                while timer.Exists(timname) do
                    timname = timname .. '1'
                end

                -- Gradually increase alpha
                timer.Create( timname, 0, 25, function() 
                    if not IsValid(pill) then return end
                    
                    local color = pill:GetColor()

                    local alpha = color.a + 9

                    color.a = alpha

                    pill:SetColor(color)
                end)

                timer.Simple(1.7, function()
                    if not (IsValid(ply) and IsValid(ent) and IsValid(pill)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    ent.formTable.anims.default.run = "run"
                    ply:SetRunSpeed(650)

                    -- Variable determined
                    pill.Cloaked = false
                end)
            end

            -- Timer to reset hold state

            timer.Simple(1.7, function()
                if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ply.OnHold = false
            end)
        end,
    },

    eldermimic_initialize=function(ply,ent, puppet)
        ent:SetNWInt("timeInvisible", 5)
    end,

    noragdoll=true,
	
	-- R click function
   	reload=function(ply,ent)

	end,
	
    -- F Click function
    flashlight=function(ply,ent)

    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)
        local puppet = ent:GetPuppet()
        --print(ent:GetNWInt("hlCD"))
        if ent:GetNWInt("hlCD") < CurTime() and not puppet.OnHold then
            ply:SetRunSpeed(85)
            ent.formTable.anims.default.run = "walk"
            puppet.OnHold = true

            people = {}
    
            ent:SetNWInt("hlCD", CurTime() + 20)

            ent:PillSound("instinct")
            for _, person in ipairs(ents.FindInSphere(puppet:LocalToWorld(Vector(0, 0, 50)), 24000)) do
                if IsValid(person) and (person:IsPlayer() or person:IsNextBot() or person:IsNPC()) then
                    person:SetNWBool("vitaHL", true)
                    table.insert(people, person)
                end
            end

            timer.Create("Waittt", 4, 1, function()
                if not IsValid(ent) then return end
                ent.formTable.anims.default.run = "run"
                ply:SetRunSpeed(650)
                puppet.OnHold = false
            end)

            timer.Create("Wait", 7, 1, function()
                for _, p in ipairs(people) do
                    if not IsValid(p) then return end
                    p:SetNWBool("vitaHL", false)
                end
            end)
        end
    end
})

--Locust
   
pk_pills.register('pill_Locustmod', {

    printName='Locust',
        
    model="models/gentoi/anologhorror/locust.mdl",
        
    modelScale='1.0',
        

    noragdoll = true,
    muteSteps = true,
    _locust_pill_ds = "IT\'S THE AMAZING LOCUST",
        
    anims={
        default={
            idle="idle",
            run="run",
            walk="walk",
            jumpscare="jumpscare",
            crouch = "CrouchIdle",
            crouch_walk = "CrocuhWalk",
            Tvability = "Tvability"
        },
    },


    moveSpeed = {
        walk = 110,
        run = 420,
        ducked=80,
    },
        
    sounds={
        jumpscare = "gentoi/anologhorror/locust/locust_killsfx.wav"
    },

    type='ply',

    camera={
        offset = Vector(0, 0, 75),
        dist=135,
    },
        
    jumpPower=0,
        
    health=17000,
    
    movePoseMode="xy",
        aim={
        xPose="aim_yaw",
        yPose="aim_pitch",
        nocrosshair = true
    },
        
    canAim=function(ply,ent) return ent.active end,    

    HandleAnimEvent_gen = function(ply, ent, event)
        if event == "Step" then
            if not ent.stealthDuration then ent.stealthDuration = 0 end
            if IsValid(ent) then
                if ent.stealthDuration >= CurTime() then return end--
                if ent:GetPuppet():GetSequenceName(ent:GetPuppet():GetSequence()) == "walk" or ent:GetPuppet():GetSequenceName(ent:GetPuppet():GetSequence()) == "run" or ent:GetPuppet():GetSequenceName(ent:GetPuppet():GetSequence()) == "CrocuhWalk" or ent:GetPuppet():GetSequenceName(ent:GetPuppet():GetSequence()) == "Tvability" then
                    AdvancedPillSound({
                        stringe = {"gentoi/anologhorror/locust/locust_body_step1.wav", "gentoi/anologhorror/locust/locust_body_step2.wav", "gentoi/anologhorror/locust/locust_body_step3.wav", "gentoi/anologhorror/locust/locust_body_step4.wav"},
                        soundLevel = 67
                    }, ent)
                end
            end
        end

        if event == "SetAllManipulation0" then
            for i = 0, ent:GetPuppet():GetBoneCount() - 1 do
                ent:GetPuppet():ManipulateBoneScale(i, Vector(0,0,0))
            end
        end
        if event == "UpperTorsoManipulate_appear" then

            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("MiddleTorso"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("UpperTorso"), Vector(1, 1, 1))
        end
        if event == "HeadManipulate_appear" then

            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("NeckHead"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("NeckTail"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("Head"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("Mouth"), Vector(1, 1, 1))
        end
        if event == "LeftArmManipulate_appear" then

            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("UpperArm.L"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("LowerArm.L"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("Needle.L"), Vector(1, 1, 1))
        end
        if event == "RightArmManipulate_appear" then

            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("UpperArm.R"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("LowerArm.R"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("Needle.R"), Vector(1, 1, 1))
        end
        if event == "LowerTorsoManipulate_appear" then
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("LowerTorso"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("Waist"), Vector(1, 1, 1))
        end
        if event == "BothUpperLegAppear" then
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("UpperLeg.L"), Vector(1, 1, 1))
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("UpperLeg.R"), Vector(1, 1, 1))
        end
        if event == "RightLowerLegAppear" then
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("LowerLeg.R"), Vector(1, 1, 1))
        end
        if event == "LeftLowerLegAppear" then
            ent:GetPuppet():ManipulateBoneScale(ent:GetPuppet():LookupBone("LowerLeg.L"), Vector(1, 1, 1))
        end
        if event == "SetAllManipulation1" then
            for i = 0, ent:GetPuppet():GetBoneCount() - 1 do
                ent:GetPuppet():ManipulateBoneScale(i, Vector(1,1,1))
            end
        end
    end,


    attack = {
        mode = 'trigger',
        func = function(ply, ent)
            if ent:GetNWBool('locust_indomain_gen') == true then return end

            local dur = ent:GetPuppet():SequenceDuration(ent:GetPuppet():LookupSequence("jumpscare"))
            locusjackietien_jumpscare(
                ply,
                ent,
                dur,
                function()
                    ent:PillSound('jumpscare')
                    ent:PillAnim('jumpscare')


                    if pk_pills.getMappedEnt(ply).teleportcooldown > CurTime() then
                        pk_pills.getMappedEnt(ply).teleportcooldown = pk_pills.getMappedEnt(ply).teleportcooldown - 15
                        pk_pills.getMappedEnt(ply):SetNWInt("locusOnesDemonTeleportCooldown_gen", pk_pills.getMappedEnt(ply):GetNWInt("locusOnesDemonTeleportCooldown_gen")-15)
                    end
                    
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


    locust_initialize=function(ply,ent, puppet)

        puppet.locust_tvtable = {}
        puppet.tvcooldown = 0
        puppet.teleportcooldown = 0
        puppet.oldalpha = 255
        puppet.IsInJumpscare = 0
        puppet:SetNWInt("locusTVCooldown_gen", 1)
        puppet:SetNWInt("locusOnesDemonTeleportCooldown_gen", 1)
    end,

    locustkeybinds = function(ply, ent, key)
        if not ent.IsInJumpscare then ent.IsInJumpscare = 0 end
        if ent.IsInJumpscare >= CurTime() then return end

        if key == KEY_1 then
--print(#ent.locust_tvtable)
            if SERVER then 
                if #ent.locust_tvtable >= 5 then return end
                if ent.tvcooldown >= CurTime() then return end

                ent:SetNWInt("locusTVCooldown_gen", CurTime() + 5)
                ent.tvcooldown = CurTime() + 5

                local locusttv = ents.Create("prop_dynamic")
                locusttv:SetModel("models/gentoi/anologhorror/locust/tv.mdl")
                locusttv:SetPos(ent:GetPuppet():GetPos())
                locusttv:SetAngles(ent:GetPuppet():GetAngles() + Angle(0, 90, 0))

                locusttv:Spawn()
                locusttv:Activate()

                ent:DeleteOnRemove(locusttv)
                table.insert(ent.locust_tvtable, locusttv)

                locusttv.LocusTVUse = function()
                    for i, v in ipairs(ent.locust_tvtable) do
                        if v == locusttv then

                            local effectdata = EffectData()
                            effectdata:SetOrigin(locusttv:GetPos()+locusttv:GetRight()*40+locusttv:GetUp()*40)
                            util.Effect("GlassImpact", effectdata) 

                            -- Sound
                            sound.Play("physics/glass/glass_sheet_break1.wav", locusttv:GetPos(), 75, 100, 1)

                            hook.Remove("Think", "LocustTVThink_" .. locusttv:EntIndex()) 
                            table.remove(ent.locust_tvtable, i)
                            break
                        end
                    end
                end

                locusttv:CallOnRemove("locusttv"..locusttv:EntIndex(), function()
                    timer.Simple(0, function()
                        if not IsValid(ent) then return end
                        for i, v in ipairs(ent.locust_tvtable) do
                            if v == locusttv then
                                table.remove(ent.locust_tvtable, i)
                                break
                            end
                        end
                        hook.Remove("Think", "LocustTVThink_" .. locusttv:EntIndex()) 
                    end)
                end)

                hook.Add("Think", "LocustTVThink_" .. locusttv:EntIndex(), function()
                    if not IsValid(locusttv) then return end

                    for _, person in ipairs(ents.FindInSphere(locusttv:LocalToWorld(Vector(0, 0, 50)), 650)) do
                        if IsValid(person) and (person:IsPlayer() or person:IsNextBot() or person:IsNPC()) then
                            person:SetNWInt("OutlineEntity_locust_gen", CurTime() + 5)
                        end
                    end
                end)


            end
        end
        
        if key == KEY_2 then
            if SERVER then
                if ent.teleportcooldown >= CurTime() then return end
                if ent:GetNWBool('locust_indomain_gen') == true then return end
                if #ent.locust_tvtable <= 0 then return end

                ent:SetNWBool('locust_indomain_gen', true)
                ent:SetNWBool('locust_indomain_gen', true)

                ent.playingsound = false

                ent.teleportcooldown = CurTime() + 1e9

                ply.pk_pill_ent.locked = true
                local duration = SoundDuration("gentoi/anologhorror/locust/backintime.wav") *0.50
                ply:SetNWInt('Going2Domain', CurTime() + duration*0.95)
                ply:SetNWInt("duration2_locust",CurTime()+duration*1)

                AdvancedPillSound(
                    {
                        stringe = "gentoi/anologhorror/locust/backintime.wav",
                    },
                    ent
                )

                ply:AddFlags(FL_NOTARGET)

                timer.Simple(duration*1,function()
                    if !IsValid(ply) or !IsValid(ent) then return end
                    net.Start("locustdomainpopup_ui")
                    net.WriteEntity(ent)
                    net.WriteTable(ent.locust_tvtable)
                    net.Send(ply)

                end)
            end
        end

    end,
    reload=function(ply,ent)

        if not ent.VoiceLineDelay then ent.VoiceLineDelay = 0 end

        if ent.VoiceLineDelay >= CurTime() then
            return
        end

        local soundgo = {
            [0] = "gentoi/anologhorror/locust/locust_speech1.wav",
            [1] = "gentoi/anologhorror/locust/locust_speech2.wav",
            [2] = "gentoi/anologhorror/locust/locust_speech3.wav",
            [3] = "gentoi/anologhorror/locust/locust_speech4.wav",
            [4] = "gentoi/anologhorror/locust/locust_speech5.wav",
            [5] = "gentoi/anologhorror/locust/locust_speech6.wav",
            [6] = "gentoi/anologhorror/locust/locust_speech7.wav"
        }

        local key = math.random(0,#soundgo)
        

        if soundgo[key] ~= nil then

            if SERVER then
                ent:GetPuppet():AddGestureSequence(ent:GetPuppet():LookupSequence("Spaek"..key+1), true)
            end
            
            local duration = SoundDuration(soundgo[key])

            ent.VoiceLineDelay = CurTime() + duration

            AdvancedPillSound(
                {
                    stringe = soundgo[key],
                },
                ent
            )

            ent:StopSound("gentoi/anologhorror/locust/locust_idleloop.wav")
            ent.breathcooldown = ent.VoiceLineDelay
        end
    end,

    flashlight = function(ply, ent)
    end,
        
    jump = function(ply, ent) end,

    think_n_locust = function(ply, ent)
        if SERVER then
            if ent.locust_tvtable then
                ent:SetNWInt("locust_tvtable",#ent.locust_tvtable)
            end
        end


        if ent:GetNWBool('locust_indomain_gen') == true then
            ply:SetNWInt("DisableMovement_jumpscare_pill_locust", CurTime() +0.5)

            ent:StopSound("gentoi/anologhorror/locust/locust_idleloop.wav")
        else
            if not ent.playingsound then
                ent.playingsound = true
                ent.breathcooldown = 0

                ent:CallOnRemove("locusttv"..ent:EntIndex(), function()

                    ent:StopSound("gentoi/anologhorror/locust/locust_idleloop.wav")
                    if !IsValid(ply) then return end
                    ply:SetNWInt('Going2Domain', CurTime())
                    ply:SetNWInt('duration2_locust', CurTime())
                    ply:SetMoveType(MOVETYPE_WALK)
                end)
            else
                if ply:GetNWInt("DisableMovement_jumpscare_pill_locust") >= CurTime() then

                    --[[
                    if ent.jumpscare_entity then
                        local entity = ent.jumpscare_entity
                        if IsValid(entity) then

                            local lengthofentitybody = (entity:EyePos() - entity:GetPos()):Length() /2

                            local cam = ent:GetPuppet():GetAttachment(ent:GetPuppet():LookupAttachment('camera'))

                            if entity:Health() < 0.1 and entity:IsPlayer() then
                            else
                                local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
                                local lengthofentitybody = (maxs.z - mins.z)/2

                                local lerpFactor = math.Clamp((CurTime() - ent.JuumpscareStart) / 0.5, 0, 1)
                                local newAngle = LerpAngle(lerpFactor, ent.entitylastang, cam.Ang)
                                local NewVector = LerpVector(lerpFactor, ent.entitylastpos, cam.Pos - entity:GetUp() * lengthofentitybody)
                                entity:SetPos(NewVector)
                                entity:SetAngles(newAngle)
                            end
                        end
                    end]]

                    ent:StopSound("gentoi/anologhorror/locust/locust_idleloop.wav")
                    ent.breathcooldown = SoundDuration("gentoi/anologhorror/locust/locust_idleloop.wav") + CurTime()
                    ent.suppressingbreath = true
                else
                    if ent.suppressingbreath then
                        ent.suppressingbreath = false
                        ent.playingsound = true
                        ent.breathcooldown = 0
                    end
                end
                if ent.breathcooldown < CurTime() then

                    ent:StopSound("gentoi/anologhorror/locust/locust_idleloop.wav")
                    ent.breathcooldown = SoundDuration("gentoi/anologhorror/locust/locust_idleloop.wav") + CurTime()
                    AdvancedPillSound({
                        stringe = "gentoi/anologhorror/locust/locust_idleloop.wav",
                        soundLevel = 80
                    }, ent)
                end
            end
        end

        if ply:GetNWInt("Going2Domain") >= CurTime() then
            local duration = SoundDuration("gentoi/anologhorror/locust/backintime.wav") *0.5
            local lerpFactor = math.Clamp((ply:GetNWInt("Going2Domain")-CurTime() ) / duration, 0, duration)
            local alpha = Lerp(lerpFactor, 0, ent.oldalpha or 255)
            local currentcolor = ent:GetPuppet():GetColor()
            ent:GetPuppet():SetColor(Color(currentcolor.r,currentcolor.g,currentcolor.b, alpha))
        end


    end
})

--Miss Circle

pk_pills.register("pill_MissCircleMod", {
    printName = "Miss Circle",
    pills = "pills/Miss_Circles.png",
    model = "models/alyn/Circles.mdl",
    modelScale = 0.120,

    anims = {
        default = {
            idle = "idle",
            jumpscare = "kill",
            walk = "walk",
            run = "run",
            attack = "kill",
            mad = "mad",
            dance = "dance",
        },

        rates = {
            walk = 1, -- rage 1.5
            run = 1, -- rage 1.5
        }
    },

    moveSpeed = {
        walk = 135,
        run = 550,
    },

    sounds = {
        jumpscare = "alyn/ace/Circleskill.mp3",
        rclick = "alyn/ace/Failures.mp3",
        footstep = pk_pills.helpers.makeList("alyn/ace/Circlestep.mp3", 4),
        dance = "alyn/ace/Oreo.mp3",
        rageEnd = "circle/rage_End.mp3",
    },

    abilities = {
        [MOUSE_RIGHT] = {
            name = "Dance",
            delay = 1,
            onActivate = function(ply, ent)
                if not IsValid(ent) then return end

                if ent.PillAnim then
                    pcall(function() ent:PillAnim("dance") end)
                elseif ent.PlayAnim then
                    pcall(function() ent:PlayAnim("dance") end)
                elseif ent.playAnim then
                    pcall(function() ent:playAnim("dance") end)
                elseif ent.LookupSequence and ent.ResetSequence then
                    local seq = ent:LookupSequence("dance")
                    if seq and seq > 0 then
                        pcall(function() ent:ResetSequence(seq) end)
                    end
                end

                if ent.PillSound then
                    ent:PillSound("dance")
                end
            end
        }
    },

    type = "ply",

    camera = {
        dist = 120
    },

    ThirdPersonBone = {
        'Head', 0, 18, 0, 
    },

    jumpPower = 0,
    health = 10000,

    movePoseMode = "xy",

    aim = {
        xPose = "aim_yaw",
        yPose = "aim_pitch",
        nocrosshair = true
    },

    canAim = function(ply, ent)
        return ent.active
    end,

    attack = {
        mode = 'trigger',
        func = function(ply, ent)
            local entity = nil

            for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 90)) do
                if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
                if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                    if v == ent or v == ply then continue end
                    if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or ((v:IsNPC() or v:IsNextBot()) and v:Health() > 0) then
                        entity = v
                        break
                    end
                end
            end

            if IsValid(entity) then
                if ent:GetNWInt("rageDuration") + 25 >= circleRageDurationMax then
                    ent:SetNWInt("rageDuration", circleRageDurationMax)
                    ent:SetNWInt("totalRageDuration", circleRageDurationMax)
                else
                    ent:SetNWInt("rageDuration", ent:GetNWInt("rageDuration") + circleDurationPerKill)
                    ent:SetNWInt("totalRageDuration", ent:GetNWInt("totalRageDuration") + circleDurationPerKill)
                end
                local pill = ent:GetPuppet()

                if entity:IsPlayer() then
                    entity:Freeze(true)
                    entity:AddFlags(FL_NOTARGET)
                    entity:DrawViewModel(false)
                    entity:SetActiveWeapon(nil)

                    HS2_PillJumpCam(entity, pill, true, "toybox")
                else
                    entity:NextThink(CurTime() + 1e9)
                end

                entity:SetPos(pill:GetPos() + pill:GetForward() * 40)
                ply:Freeze(true)

                ent:PillAnim('jumpscare')
                ent:PillSound('jumpscare')

                entity:TakeDamage(1, ply)

                timer.Simple(5, function()
                    if not IsValid(entity) or not IsValid(ent) then return end
                    if entity:IsPlayer() then
                        local finalRagdoll = ents.Create("prop_ragdoll")
                        finalRagdoll:SetModel(entity:GetModel())
                        finalRagdoll:SetPos(entity:GetPos())
                        finalRagdoll:SetAngles(entity:GetAngles())
                        finalRagdoll:Spawn()
                        timer.Simple(5, function()
                            if IsValid(finalRagdoll) then
                                finalRagdoll:Remove()
                            end
                        end)

                        for i = 0, entity:GetBoneCount() - 1 do
                            local phys = finalRagdoll:GetPhysicsObjectNum(i)
                            if IsValid(phys) then
                                local pos, ang = entity:GetBonePosition(i)
                                phys:SetPos(pos)
                                phys:SetAngles(ang)
                                phys:Wake()
                            end
                        end
                    end

                    ply:Freeze(false)

                    timer.Simple(0.5, function()
                         if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                         if ent:GetNWBool("Enraged") then
                            ply:SetRunSpeed(775)
                            ply:SetWalkSpeed(170)
                        else
                            ply:SetRunSpeed(550)
                            ply:SetWalkSpeed(135)
                        end
                    end)

                    if entity:IsPlayer() then
                        entity:TakeDamage(999999, ply)
                        HS2_PillJumpCam(entity, pill, false, "toybox")
                        entity:RemoveFlags(FL_NOTARGET)
                        entity:Freeze(false)
                        entity:DrawViewModel(true)
                    else
                        entity:NextThink(CurTime())
                        entity:TakeDamage(999999, ply)
                    end
                    ent:SetNWInt("circleKills", ent:GetNWInt("circleKills") + 1)
                end)
            end

            timer.Simple(3, function()
                if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ply.OnHold = false
            end)
        end,
    },

    circle_initialize=function(ply,ent, puppet)
        ent:SetNWInt("circleKills", 0)
    end,

    reload = function(ply, ent)
        if ent:GetNWInt("circleKills") >= 2 and ent:GetNWBool("Enraged") == false then

            ent:SetNWInt("totalRageDuration", 0)

            if not ent.EnrageSound then
                ent.EnrageSound = CreateSound(ent, "alyn/ace/Failures.mp3")
                ent.EnrageSound:SetSoundLevel(74)
            end

            ply:SetRunSpeed(775)
            ply:SetWalkSpeed(170)

            ent.formTable.anims.rates.walk = 1.6
            ent.formTable.anims.rates.run = 1.75

            ent.EnrageSound:Play()

            ent:PillAnim("mad")
            ent:SetNWBool("Enraged", true)
            ent:SetNWBool("DisableChaseMusic", true)
            ent:SetNWInt("rageDuration", circleRageDuration)
            ent:SetNWInt("totalRageDuration", circleRageDuration)

            ply:Freeze(true)

            timer.Simple(2.8, function()
                if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ply:Freeze(false)
                ent:SetNWBool("EnragedLight", true)
                ply:SetRunSpeed(775)
                ply:SetWalkSpeed(170)
            end)
        end
    end,

    noragdoll = true,

    enrageStop = function(ply, ent)
        ply.OnHold = false
        if ent.EnrageSound then
            --ent.EnrageSound:FadeOut(0.1)
            ent.EnrageSound:Stop()
            ent.EnrageSound = nil
        end
        ply:SetRunSpeed(550)
        ply:SetWalkSpeed(135)

        ent.formTable.anims.rates.walk = 1
        ent.formTable.anims.rates.run = 1

        ent:PillSound('rageEnd')
        ent:SetNWInt("circleKills", 0)
        ent:SetNWBool("Enraged", false)
        ent:SetNWBool("EnragedLight", false)
    end,

    jump = function(ply, ent)
    end
})

--AO ONI

pk_pills.register("pill_onimod",{

    printName="Ao Oni",
	
    model="models/noodles/pillarchase2/aooni.mdl",
	
	modelScale="1",

    muteSteps = false,
	
    anims={
        default={
            idle="idle",
			run="run",
            walk="walk",
			attack="attack",
			jumpscare="jumpscare",
            missattack="missattack",
            taunt="taunt",
            crouch="idle",
            crouch_walk="walk",
            throw="throw",
            shapeshifted="ref",
        },
    },
	
    moveSpeed={
        walk=80,
        run=420,
        ducked=100,
    },
	
    sounds={
		melee="ONI/onikill.wav",
		jumpscare="ONI/onikill.wav",
        missattack="ONI/missattack.wav",
        exit="ONI/exit.wav",
        transform="ONI/onitransform.wav",
    },
	

    type="ply",

    ThirdPersonBone = {
        'Head', 0, 18, 0, 
    },

    camera={
        offset = Vector(0, 10, 110),
        dist=120
    },
	
    jumpPower=0,
	
    health=25000,
	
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
	attack={
        mode = "trigger",
        func = function(ply,ent)
            if (ply.HS2_OniKillLock or 0) > CurTime() then return end

            local entity = nil
            local puppet = ent:GetPuppet()
            if IsValid(ent) and ent:GetNWBool("OniShapeshifted") ~= true and not ply.OnHold then
                --[[
                
                local seq = puppet:LookupSequence("attack")
                local layer = puppet:AddGestureSequence(seq, 1)
                local duration = puppet:SequenceDuration(seq)

                timer.Simple(duration/2.5, function()
                    if IsValid(ent) then
                        puppet:RemoveLayer(layer)
                    end
                end)

                scrapped, it was wonky to work with
                ]]
                

                -- Find the nearest player or NPC to the trigger entity
                for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 110)) do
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
                    AoOniJumpscare(ply, ent, entity)
                end
            end
        end
    
	},
    
    attack2 = {
        mode = 'trigger',
        func = function(ply, ent)
            local cooldown = 45
            local puppet = ent:GetPuppet()
            if (ent:GetNWInt("OniVisionCooldown") and ent:GetNWInt("OniVisionCooldown") + cooldown > CurTime()) or ply.OnHold then return end -- HS2: было «and not», КД игнорировался во время скримера
            OniVision(ply, ent)
        end
    },

    HandleAnimEvent_g_aooni = function(ply, ent, event)
        event = string.lower(tostring(event or ""))
        if event == "step" then
            if not SERVER or not IsValid(ply) or not ply:Alive() or not ply:IsOnGround() then return end
            if ply:Crouching() or ply:KeyDown(IN_DUCK) then return end
            if ent.formTable.animFreeze or (ent.stealthDuration or 0) >= CurTime() then return end
            local puppet = ent:GetPuppet()
            local seq = string.lower(puppet:GetSequenceName(puppet:GetSequence()) or "")
            local speed = ply:GetVelocity():Length2D()
            local running = seq:find("run",1,true) ~= nil
                or (speed > math.max(1,ply:GetWalkSpeed()*1.15) and ply:KeyDown(IN_SPEED))
            if ent:GetNWBool("OniShapeshifted") then
                local steps = {
                    "player/footsteps/concrete1.wav", "player/footsteps/concrete2.wav",
                    "player/footsteps/concrete3.wav", "player/footsteps/concrete4.wav",
                }
                ent:EmitSound(steps[math.random(#steps)],running and 80 or 72,math.random(95,105),1,CHAN_BODY)
            else
                local kind = running and "run" or "walk"
                ent:EmitSound("oni/footsteps/oni_"..kind.."_step0"..math.random(1,4)..".wav",running and 85 or 78,math.random(95,105),1,CHAN_BODY)
            end
            return
        end
        if event == 'ragdoll' then

            if !IsValid(ent) then return end
            local jumpscare_entity = ent.jumpscare_entity
            if !(IsValid(jumpscare_entity)) then return end

            local ragdoll = ents.Create("prop_ragdoll")
            ragdoll:SetModel(jumpscare_entity:GetModel())
            ragdoll:SetPos(jumpscare_entity:GetPos())
            ragdoll:SetAngles(jumpscare_entity:GetAngles())
            ragdoll:SetSkin(jumpscare_entity:GetSkin() or 0)
            ragdoll:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
            ragdoll:Spawn()

            local physCount = ragdoll:GetPhysicsObjectCount()
            if physCount <= 0 then
                ragdoll:Remove()
                return end

            if not jumpscare_entity:IsPlayer() then
                local wep = jumpscare_entity:GetActiveWeapon()
                if IsValid(wep) then
                    jumpscare_entity.OldWeapon = wep
                    wep:SetNoDraw(true)
                end
            end

            if jumpscare_entity.GetBodyGroups then
                for _, bg in ipairs(jumpscare_entity:GetBodyGroups()) do
                    ragdoll:SetBodygroup(bg.id, jumpscare_entity:GetBodygroup(bg.id))
                end
            end

            if jumpscare_entity.GetPlayerColor and ragdoll.SetPlayerColor then
                ragdoll:SetPlayerColor(jumpscare_entity:GetPlayerColor())
            end

            if jumpscare_entity.GetColor then
                ragdoll:SetColor(jumpscare_entity:GetColor())
            end

            if jumpscare_entity.GetMaterial then
                ragdoll:SetMaterial(jumpscare_entity:GetMaterial())
            end

            if ragdoll.GetNumSubMaterials and ragdoll.SetSubMaterial and jumpscare_entity.GetSubMaterial then
                for i = 0, ragdoll:GetNumSubMaterials() - 1 do
                    local sub = jumpscare_entity:GetSubMaterial(i)
                    if sub then
                        ragdoll:SetSubMaterial(i, sub)
                    end
                end
            end

            jumpscare_entity:SetNoDraw(true)
            jumpscare_entity:SetNotSolid(true)

            ent.CurrentJumpscareRagdoll = ragdoll
            ent:DeleteOnRemove(ragdoll)

            local thinkID = "ragdoll_aooni" .. ent:EntIndex()
            hook.Add("Think", thinkID, function()
                -- HS2: пилл удалён посреди скримера — хук больше не нужен (иначе NULL entity каждый кадр)
                if not IsValid(ragdoll) or not IsValid(ent) or not IsValid(ent:GetPuppet()) then hook.Remove("Think", thinkID) return end
                if SERVER then
                    local headPhys = nil

                    for i = 0, ragdoll:GetPhysicsObjectCount() - 1 do
                        local phys = ragdoll:GetPhysicsObjectNum(i)
                        if IsValid(phys) then
                            local boneIndex = ragdoll:TranslatePhysBoneToBone(i)
                            local boneName = ragdoll:GetBoneName(boneIndex) or ""
                            if string.find(string.lower(boneName), "head") then
                                headPhys = phys
                                break
                            end
                        end
                    end

                    if !IsValid(headPhys) then
                        headPhys = ragdoll:GetPhysicsObject()
                    end

                    if IsValid(headPhys) then
                        local cam = ent:GetPuppet():GetAttachment(ent:GetPuppet():LookupAttachment('camera'))
                        local lerpFactor = math.Clamp((CurTime() - ent.JuumpscareStart) / 0.5, 0, 1)
                        local newAngle = LerpAngle(lerpFactor, ent.entitylastang, cam.Ang)
                        local NewVector = LerpVector(lerpFactor, ent.entitylastpos, cam.Pos)
                        headPhys:SetPos(NewVector)
                        headPhys:SetAngles(newAngle)

                        headPhys:Wake()
                    end
                end
            end)

        end
        if event == "throw" then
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
                            if string.find(string.lower(boneName), "head") then
                                headPhys = phys
                                break
                            end
                        end
                    end

                    if !IsValid(headPhys) then
                        headPhys = ragdoll:GetPhysicsObject()
                    end

                    if IsValid(headPhys) then
                        headPhys:SetVelocity(ent:GetPuppet():GetForward()*300000)


                        headPhys:Wake()

                    end


                end
            end
            hook.Remove('Think', "ragdoll_aooni".. ent:EntIndex())
        end
    end,

    noragdoll=true,

	-- R click function
    reload = function(ply, ent)
        local cooldown = 15
        local puppet = ent:GetPuppet()
        if (ent:GetNWInt("ShapeshiftCooldown") and ent:GetNWInt("ShapeshiftCooldown") + cooldown > CurTime()) or ply.OnHold == true then return end
        -- HS2: вход в облик — через окно выбора (только модели живых выживших); выход — сразу
        if SERVER and ent:GetNWBool("OniShapeshifted") ~= true and ply:IsOnGround() and HS2_OniOpenPicker and HS2_OniOpenPicker(ply, ent) then return end
        Shapeshift(ply, ent, true)
    end,
	
    
    flashlight=function(ply,ent)
        
    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)
    end
})




pk_pills.register('pill_bonmod', {

    printName='Bon the Rabbit',
        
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
        -- HS2: пак Bon (у него та же метка _bon_pill_ds) подменяет Think костюма и поворачивает
        -- куклу ТОЛЬКО по этой таблице. Без неё Bon из сборки навсегда смотрел туда, куда
        -- смотрел при спавне, и анимации бега/ходьбы ломались. Повороты как у оригинального Bon
        ShouldMoveRotate = {
            idle = function(ent)
                if ent:GetNWBool("Shiftlock") then return "shiftlock" end
                return ent:GetPillUser():IsOnGround() and "notanything" or "notshftlock"
            end,
            Crouch = function(ent)
                if ent:GetNWBool("Shiftlock") then return "shiftlock" end
                return ent:GetPillUser():IsOnGround() and "notanything" or "notshftlock"
            end,
            CrawlMovement = function(ent)
                return ent:GetNWBool("Shiftlock") and "shiftlock" or "notshftlock"
            end,
            run = function(ent)
                return ent:GetNWBool("Shiftlock") and "shiftlock" or "notshftlock"
            end,
            walk = function(ent)
                return ent:GetNWBool("Shiftlock") and "shiftlock" or "notshftlock"
            end,
        },
    },
        
    moveSpeed = {
        walk = 40,
        run = 420,
        ducked=40,
    },
        
    moveSpeedModified = {
        walk = 40,
        run = 420
    },
        
    sounds={
        jumpscares = "dark/bon/bon_kill.wav"
    },

    type='ply',

    camera={
        offset = Vector(0, 0, 75),
        dist=115,
    },
        
    jumpPower=50,
        
    health=5000,
    
    movePoseMode="xy",
    aim={
        xPose="aim_yaw",
        yPose="aim_pitch",
        nocrosshair = true
    },
        
    canAim=function(ply,ent) return ent.active end,    

    HandleAnimEvent_gen = function(ply, ent, event)
        if event == "Step" then
            if not ent.stealthDuration then ent.stealthDuration = 0 end
            if IsValid(ent) then
                if ent.stealthDuration >= CurTime() then return end
                if ent:GetPuppet():GetSequenceName(ent:GetPuppet():GetSequence()) == "walk" or ent:GetPuppet():GetSequenceName(ent:GetPuppet():GetSequence()) ==  "CrawlMovement" then
                    AdvancedPillSound({
                        stringe = {"dark/bon/bon_walkstep1.wav", "dark/bon/bon_walkstep2.wav", "dark/bon/bon_walkstep3.wav", "dark/bon/bon_walkstep4.wav", "dark/bon/bon_walkstep5.wav"},
                        pitchPercent = 100,
                        soundLevel = 67
                    }, ent)
                elseif ent:GetPuppet():GetSequenceName(ent:GetPuppet():GetSequence()) == "run" then
                    AdvancedPillSound({
                        stringe = {"dark/bon/bon_runstep1.wav", "dark/bon/bon_runstep2.wav", "dark/bon/bon_runstep3.wav", "dark/bon/bon_runstep4.wav"},
                        pitchPercent = 100,
                        soundLevel =67
                    }, ent)
                end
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
    end,

    flashlight = function(ply, ent)

    end,
        
    jump = function(ply, ent) end,

    think_n_bon = function(ply, ent)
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

pk_pills.register("pill_pumpkinrabbitmod",{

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
        run=420,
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
	

    type='ply',

    camera={
        offset = Vector(0, 0, 75),
        dist=115,
    },
	
    jumpPower=50,
	
    health=10000,
	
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

    local timerName = "CheckPlaySoundPR" .. ent:EntIndex()
    local soundObj = CreateSound(ent, "dark/PR/idle.wav")
    local targetVolume = 1
    local currentVolume = 0
    local fadeSpeed = 0.7

    soundObj:Play()
    soundObj:ChangeVolume(0, 0) -- start muted

    -- Timer to replay the sound every 30 seconds
    timer.Create(timerName .. "_Replay", 30, 0, function()
        if not IsValid(ent) or not IsValid(ply) then
            if soundObj then soundObj:Stop() end
            timer.Remove(timerName .. "_Replay")
            return
        end

        soundObj:Stop()
        soundObj:Play()
        soundObj:ChangeVolume(currentVolume, 0)
    end)

    -- Timer to adjust volume smoothly every 0.1 seconds
    timer.Create(timerName, 0.1, 0, function()
        if not IsValid(ent) or not IsValid(ply) then
            if soundObj then soundObj:Stop() end
            timer.Remove(timerName)
            timer.Remove(timerName .. "_Replay")
            return
        end

        -- Mute if certain lines are playing
        if ent.killlineplaying or ent.highlightlineplaying or ent.laughlineplaying then
            targetVolume = 0
        else
            local speed = ply:GetVelocity():Length2D()
            if speed > 80 then
                targetVolume = 0.35
            else
                targetVolume = 1
            end
        end

        -- Tween volume
        currentVolume = Lerp(fadeSpeed, currentVolume, targetVolume)
        soundObj:ChangeVolume(currentVolume, 0)
    end)
end,



	
--Left Click Attack Function
attack = {
    mode = 'trigger',
    func = function(ply, ent)
        local entity = nil

        if ply.OnHold == true then return end

        -- Find the nearest player or NPC to the trigger entity
        for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 100)) do
            if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
            if v == ent or v == ply then continue end

            if v:IsPlayer() then
                if not v:Alive() then continue end
                if v:GetObserverMode() ~= OBS_MODE_NONE then continue end
                if TEAM_HS_SURVIVOR and v:Team() ~= TEAM_HS_SURVIVOR then continue end

                entity = v
                break
            elseif (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                entity = v
                break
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
                HS2_PillJumpCam(entity, pill, true, "toybox")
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
                if not IsValid(ent) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                ent.killlineplaying = true
                ent:PillSound('killvoice')
            end)


             timer.Simple(0.8, function()
if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)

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
if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)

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

        timer.Simple(3, function()
            if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
            ply.OnHold = false
        end)

        -- Timer to reset hold state
        timer.Simple(10, function()
            if not IsValid(ent) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
            ent.killlineplaying = false
        end)
    end,
},

attack2 = {
    mode = "trigger",
    func = function(ply, ent)
        if not IsValid(ply) then return end

        ent.highlightlineplaying = true

        local cooldown = 45
        local lastUse = ply._lastWallUse or 0
        local now = CurTime()

        if ply.OnHold or ent:GetNWInt("m2CD") > now then return end

        ent:SetNWInt("m2CD", now + cooldown)

        ent:PillSound("highlight")
        timer.Simple(5, function()
            if not IsValid(ent) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
            ent.highlightlineplaying = false
        end)

        people = {}

        ply:SetRunSpeed(50)
        ply:SetWalkSpeed(50)
        ent.formTable.anims.default.run = "walk"

        ply.OnHold = true

        for _, person in ipairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 40000)) do
            if IsValid(person) and (person:IsPlayer() or person:IsNextBot() or person:IsNPC()) then
                person:SetNWBool("PRwallhaksmod", true)
                table.insert(people, person)
            end
        end

        timer.Create("Waittt", 3, 1, function()
            if not IsValid(ent) then return end
            ply.OnHold = false
            ply:SetRunSpeed(HS2_KRunU())
            ply:SetWalkSpeed(HS2_KWalkU())
            ent.formTable.anims.default.run = "run"
        end)

        timer.Create("Waittt2", 8, 1, function()
            for _, p in ipairs(people) do
                if not IsValid(p) then return end
                p:SetNWBool("PRwallhaksmod", false)
            end
            ent.formTable.anims.default.run = "run"
        end)
    end,
},


    pr_initialize=function(ply,ent, puppet)
    end,

    noragdoll=true,
	
	-- R click function
   	reload=function(ply,ent)
        ent.laughlineplaying = true
        ent:PillSound('laugh')
        ent.laughonhold = true
        timer.Simple(2.5, function()
            if not IsValid(ent) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
            ent.laughonhold = false
        end)
        timer.Simple(4, function()
            if not IsValid(ent) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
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

pk_pills.register("pill_roaringknightmod",{ -- to give the PILL ITSELF an icon go into the same materials folder but instead of using the ICON folder put it inside a "pills" folder, and name it the same as your pill_

    printName="Roaring Knight",
	
    model="models/blast/roaringknight/RoaringKnight.mdl", -- the same name as at the top of the qc just with models/ attatched
	
	modelScale="1",
	
    anims={
        default={
            idle="idle",
            jumpscare="kill",
            walk="walk",
            run="run",
            attack="attack 1",
            jump="jump",
        },
    },
	
    moveSpeed={
        walk=36,
        run=550,
        ducked=100,
    },
	
    sounds={
		jumpscare="RoaringKnight/scream.wav",
        rclick="RoaringKnight/r.wav",
        footstep = pk_pills.helpers.makeList("RoaringKnight/step.wav", 2),
    },
	

    type="ply",

    camera={
        dist=120
    },
	
    jumpPower=0,
	
    health=25000,
	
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
	attack={
        mode = 'trigger',
        func = function(ply, ent)
            if not ply.OnHold then
            ply.OnHold = true
            local entity = nil
            damage = 35

            ply:SetRunSpeed(36)
            ply:SetWalkSpeed(36)
            ent.formTable.anims.default.walk = "walk"
            ent.formTable.anims.default.run = "walk"

            ply:LagCompensation(true)
            for k, v in pairs(ents.FindInSphere(ent:GetPos(), 130)) do
                if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
                if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                    if v == ent or v == ply then continue end
    
                    if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or ((v:IsNPC() or v:IsNextBot()) and v:Health() > 0) then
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

            ply:EmitSound( "deltarune/roaring_knight/cut.wav", 350, math.random(80,120), 0.2, CHAN_STATIC)
    
            local trace = util.TraceHull({
                start = ply:GetShootPos(),
                endpos = ply:GetShootPos() + (ply:GetAimVector() * 180),
                filter = ply,
                mins = {-45,-45,-45},
                maxs = {45,45,45}
            })

            ParticleEffect("knight_red_slash", trace.HitPos, Angle(ply:EyeAngles().p, ply:EyeAngles().y, math.random(-360, 360)), ply)

            if IsValid(entity) then
                local newHealth = entity:Health() - damage
                entity:EmitSound("deltarune/damage.wav", 350, math.random(80, 100), 1, CHAN_STATIC)
                if newHealth <= 0 then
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
                    entity:SetPos(pill:GetPos() + pill:GetForward() * 40)

                    ply:Freeze(true)

                    -- Play the animation and sound for the entity performing the attack
                    ent:PillAnim('jumpscare')
                    ent:PillSound('jumpscare')

                    entity:TakeDamage(1, ply)


                    timer.Simple(2.2, function()
                        entity:TakeDamage(1, ply)

                        local offset = ply:GetRight() * math.Rand(0, 0) +
                        pill:GetForward() * math.Rand(40, 40) +
		                ply:GetUp() * math.Rand(80, 80)
                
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

                    timer.Simple(3, function()
                        entity:TakeDamage(1, ply)

                        local offset = ply:GetRight() * math.Rand(0, 0) +
                        pill:GetForward() * math.Rand(40, 40) +
		                ply:GetUp() * math.Rand(80, 80)
                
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
                        effectdata:SetOrigin(ply:GetPos() + offset)
                        effectdata:SetNormal(ent:GetAngles():Forward())
                        effectdata:SetMagnitude(3)
                        effectdata:SetScale(15)
                        effectdata:SetColor(0)
                        effectdata:SetFlags(3)
                        util.Effect("BloodSplash", effectdata)
                        effectdata:SetOrigin(ply:GetPos() + offset)
                        effectdata:SetNormal(ent:GetAngles():Forward())
                        effectdata:SetMagnitude(3)
                        effectdata:SetScale(15)
                        effectdata:SetColor(0)
                        effectdata:SetFlags(3)
                        util.Effect("BloodSplash", effectdata)
                    end)

                    -- Timer to handle the next steps after the animation
                    timer.Simple(4.4, function()
                        if not IsValid(entity) or not IsValid(ent) then return end
                        -- Handling Players
                        local kill_effect = ents.Create("knight_kill_effect")
						kill_effect:SetOwner(entity)
						kill_effect.ply = ply
						kill_effect:Spawn()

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
                        end

                        -- Kill the player or damage the NPC
                        if entity:IsPlayer() then
                            entity:TakeDamage(999999, ply)
                            HS2_PillJumpCam(entity, pill, false, "toybox")
                            entity:RemoveFlags(FL_NOTARGET)
                            entity:Freeze(false)
                            entity:DrawViewModel(true)
                        else
                            entity:NextThink(CurTime()) 
                            entity:TakeDamage(1e9, ply)
                        end
                        ply:SetNWInt("Swords", ply:GetNWInt("Swords") + 3)

                        timer.Simple(0.9, function()
                            if not IsValid(ply) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                            -- Freeze and reset player settings
                            ply:Freeze(false)
                        end)
                    end)
                else
                    entity:TakeDamage(damage, ply)
                end
            end

        -- Find the nearest player or NPC to the trigger entity
        for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 110)) do
            if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
            if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                if v == ent or v == ply then continue end
                if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                    entity = v
                    break
                end
            end
        end


        timer.Simple(1, function()
            if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
            ply:LagCompensation(false)
            ply.OnHold = false
            ply:SetRunSpeed(550)
            ply:SetWalkSpeed(36)
            ent.formTable.anims.default.walk = "walk"
            ent.formTable.anims.default.run = "run"
        end)

            end
        end,
    },
    --Right Click Attack Function
	attack2={
        mode = "trigger",
        func = function(ply, ent)
            --print(ply:GetNWInt("Swords"))
            if CurTime() - ply:GetNWInt("GreaterSwordCD") > 0 and not ply.OnHold and ply:GetNWInt("Swords") > 0 then

        local trace = util.TraceHull({
            start = ply:GetShootPos(),
            endpos = ply:GetShootPos() + (ply:GetAimVector() * 10000),
            filter = ply,
            mins = {-45,-45,-45},
            maxs = {45,45,45}
      
        })

	    local entities = ents.FindInSphere(trace.HitPos, 500)
        local lentities  = {}
	
	
        for _, ent in ipairs(entities) do
            if ent:IsPlayer() and math.max(ent.HS2_KitGodUntil or 0, ent.HS2_RunnerShoveProtectUntil or 0, ent:GetNWFloat("HS2_RunnerShoveProtectUntil",0))>CurTime()then continue end
            if IsValid(ent) and (ent:IsPlayer() or ent:IsNPC()) and ent ~= ply and ( !ent:IsWorld() and ent:IsSolid() ) and ent:GetOwner() ~= ply and ent:Health() > 0 then
                if #lentities < 5 then
				    table.insert(lentities, ent)
			    end
            end
        end

	    if #lentities <= 0 then
		    return
	    end
	
        ply.OnHold = true
        ply:SetRunSpeed(36)
        ply:SetWalkSpeed(36)
        ent.formTable.anims.default.walk = "walk"
        ent.formTable.anims.default.run = "walk"

	    for _, ent in ipairs(lentities) do

		    if ( IsValid(ent) and SERVER ) and ply:GetNWInt("Swords") > 0 then
                ply:SetNWInt("Swords", ply:GetNWInt("Swords") - 1)
			    ent:SetNWBool("knight_IsTarget", true)
			    local pos = ent:GetPos()
			    local max = 500
			    local function dist(dir)
				    return util.TraceLine({
					    start = pos,
					    endpos = pos + dir * max,
					    filter = ent
				    }).Fraction * max
			    end

			    local x = math.Rand(-dist(Vector(-1,0,0)), dist(Vector(1,0,0)))
			    local y = math.Rand(-dist(Vector(0,-1,0)), dist(Vector(0,1,0)))
			    local z = math.Rand(-dist(Vector(0,0,-1)), dist(Vector(0,0,1)))

			    for i = 1, 50 do
				    local p = pos + Vector(x, y, z)
				    if util.IsInWorld(p) then pos = p break end
			    end
			    if SERVER then
				    local sword = ents.Create("knight_sword")
				    if IsValid(sword) then
					    sword:SetOwner(ply)
					    sword.target = ent
					    sword:SetPos(pos)
					    sword:Spawn()
				    end
			    end
		    end
	    end

                timer.Simple(.2, function()
                    if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    ply.OnHold = false
                    ply:SetRunSpeed(550)
                    ply:SetWalkSpeed(36)
                    ent.formTable.anims.default.walk = "walk"
                    ent.formTable.anims.default.run = "run"
                end)
            end
        end,
    },
    
    roaring_knight_think=function(ply, ent)
        --ply.OnHold = false
        if IsValid(ent.formTable.ball) and ply and ent then
            ent.formTable.ball:SetPos(ply:GetPos() + Vector(0,0,20))
        end
    end,

    noragdoll=true,
	
	-- R click function
    reload = function(ply, ent)
        if CurTime() - ply:GetNWInt("KnifesDanceCD") > 0 and not ply.OnHold then

            local entities = ents.FindInSphere(ply:GetPos(), 2000)
            local lentities  = {}

            for _, ent in ipairs(entities) do
                if ent:IsPlayer() and math.max(ent.HS2_KitGodUntil or 0, ent.HS2_RunnerShoveProtectUntil or 0, ent:GetNWFloat("HS2_RunnerShoveProtectUntil",0))>CurTime()then continue end
                if IsValid(ent) and (ent:IsPlayer() or ent:IsNPC()) and ent ~= ply and ( !ent:IsWorld() and ent:IsSolid() ) and ent:GetOwner() ~= ply and ent:Health() > 0 then
                    if #lentities < 3 then
				        table.insert(lentities, ent)
			        end
                end
            end

	        if #lentities <= 0 then
		        return
	        end

            ply.OnHold = true
            ply:SetNWInt("KnifesDanceCD", CurTime() + 25)

	        for _, ent in ipairs(lentities) do
		        if ( IsValid(ent) and SERVER ) then
			        ent:SetNWBool("knight_IsTarget", true)
			        ent:EmitSound("deltarune/b.wav", 400, 100, 1, CHAN_STATIC)
			        for i = 1, 3 do 
				        local pos = ent:GetPos()  + Vector(math.random(-30, 30), math.random(-30, 30), math.random(-30, 30))
				        local max = 1000
				        local function dist(dir)
					        return util.TraceLine({
						        start = pos,
						        endpos = pos + dir * max,
						        filter = ent
					        }).Fraction * max
				        end

				        local x = math.Rand(-dist(Vector(-1,0,0)), dist(Vector(1,0,0)))
				        local y = math.Rand(-dist(Vector(0,-1,0)), dist(Vector(0,1,0)))
				        local z = math.Rand(-dist(Vector(0,0,-1)), dist(Vector(0,0,1)))

				        for i = 1, 50 do
					        local p = pos + Vector(x, y, z)
					        if util.IsInWorld(p) then pos = p break end
				        end
				        if SERVER then
					        local knife = ents.Create("knight_warning_knife")
					        if IsValid(knife) then
						        knife:SetOwner(ply)
						        knife.target = ent
						        knife:SetPos(pos)
						        knife.angle = ((ent:GetPos() - knife:GetPos()) + VectorRand() * 50):Angle()
					
						        knife:Spawn()
					        end
				        end
			        end
		        end
	        end
    
            ply:SetRunSpeed(36)
            ply:SetWalkSpeed(36)
            ent.formTable.anims.default.walk = "walk"
            ent.formTable.anims.default.run = "walk"
        end
        timer.Simple(.4, function()
            if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
            ply.OnHold = false
            ply:SetRunSpeed(550)
            ply:SetWalkSpeed(36)
            ent.formTable.anims.default.walk = "walk"
            ent.formTable.anims.default.run = "run"
        end)
         --ent:PillSound("rclick")
    end,
	
    
    flashlight=function(ply,ent)
        ent:PillSound("rclick")
    end,
	
	-- Jump Attack Spacebar Function 
    jump=function(ply,ent)
        if not ply.OnHold and CurTime() - ent:GetNWInt("dashCD") > 0 then
            local damageActive = true
            ply:Freeze(true)
            ent:GetPuppet():SetColor(Color(0, 0, 0, 0))
            ply.OnHold = true
            ent.formTable.ball = ents.Create("knight_ball")
		    if IsValid(ent.formTable.ball) then
			    ent.formTable.ball:SetOwner(ply)
			    ent.formTable.ball:Spawn()
                ent:DeleteOnRemove(ent.formTable.ball)
		    end
    
            ent:EmitSound("deltarune/b.wav", 400, 100, 1, CHAN_STATIC)

            timer.Simple(0.45, function()
                ply:EmitSound("deltarune/dash.wav", 340, math.random(120,200), 0.15, CHAN_STATIC)

                force = 2000
                ply:SetFriction(0) 
                ply:SetVelocity(ply:GetForward()*force + Vector(0,0,250))
                timer.Simple(1, function() -- friction
                    if IsValid(ply) then
                        ply:SetFriction(1)
                    end
                end)
    
                -- Continuously damage entities around the player while in leap animation
                local function damageEntities()
                    if not IsValid(ply) or not IsValid(ent) or not damageActive then
                        return
                    end
    
                    for _, v in pairs(ents.FindInSphere(ent:GetPos(), 65)) do
                        if v ~= ply and v:Health() > 0 and (v:IsPlayer() or v:IsNPC()) and damageActive
                            and not (v:IsPlayer() and math.max(v.HS2_KitGodUntil or 0, v.HS2_RunnerShoveProtectUntil or 0, v:GetNWFloat("HS2_RunnerShoveProtectUntil",0))>CurTime()) then
                            damageActive = false
                            local kill_effect = ents.Create("knight_kill_effect")
						    kill_effect:SetOwner(ent)
						    kill_effect.ply = ply
						    kill_effect:Spawn()
                            v:TakeDamage(999999, ply)

                            ply:SetNWInt("Swords", ply:GetNWInt("Swords") + 3)

                            if IsValid(ent.formTable.ball) then
                                ent.formTable.ball:Remove()
                            end
                            ent:GetPuppet():SetColor(Color(255, 255, 255, 255))
                        end
                    end
                end
    
                -- Create a timer to call `damageEntities` every frame (or every few milliseconds)
                local damageTimer = timer.Create("damage_heartbeat_" .. ply:EntIndex(), 0.1, 0, function()
                    damageEntities()
                end)
    
                timer.Simple(1.05, function()
                    if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    -- Stop the damage logic
                    damageActive = false
                    if IsValid(ent.formTable.ball) then
                        ent.formTable.ball:Remove()
                    end
                    ent:GetPuppet():SetColor(Color(255, 255, 255, 255))
                    timer.Remove("damage_heartbeat_" .. ply:EntIndex())
                    ply:Freeze(false)
                end)

                timer.Simple(1.7, function()
                    if not (IsValid(ply) and IsValid(ent)) then return end -- HS2: пилл/цель могли исчезнуть (конец раунда)
                    ply:SetRunSpeed(550)
                    ply:SetWalkSpeed(36)
                    ent.formTable.anims.default.walk = "walk"
                    ent.formTable.anims.default.run = "run"
                end)
    
                ply:SetRunSpeed(36)
                ply:SetWalkSpeed(36)
                ent.formTable.anims.default.walk = "walk"
                ent.formTable.anims.default.run = "walk"

                ent:SetNWInt("dashCD", CurTime() + 20)
                ply.OnHold = false
            end)
        end
    end,
})

--"For my next trick, i shall make the civilians of Robloxia VANISH!"

--[[

pk_pills.register("pill_artful", {
    printName = "Artful",
    model = "models/artful.mdl",
    modelScale = 1,

    side = "FACTION_DOD", -- trying make fucker stop attacking ya (tldr: didnt work)

    anims = {
        default = {
            idle = "idle",
            walk = "walk",
            run = "run",
            swing = "Swing",
            copywrite = "copywrite",
            implement = "implement",
            repMusicBox = "Repurpose_MusicBox",
            repSwing = "Repurpose_Swing",
            repSummon = "Repurpose_Summon",
            repWall = "Repurpose_Wall",
        },
    },

    moveSpeed = {
        walk = 155,
        run = 555,
        ducked = 135,
    },

    sounds = {
        swing = "ArtfulSwing.mp3",
        hit = "ArtfulSwingHit.mp3",
        place = "ArtfulPlace.mp3",
        windup = "ArtfulPlaceWindup.mp3"
    },

    type = "ply",

    camera = {
        dist = 120
    },

    ThirdPersonBone = {
        'Head', 0, 18, 0, 
    },

    jumpPower = 0,
    health = 100000,

    movePoseMode = "xy",

    aim = {
        xPose = "aim_yaw",
        yPose = "aim_pitch",
        nocrosshair = true
    },

    canAim = function(ply, ent)
        return ent.active
    end,

    --m1
    attack = {
        mode = 'trigger',
        func = function(ply, ent)
            local entity = nil
            local puppet = ent:GetPuppet()

            for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 130)) do
                if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
                if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                    if v == ent or v == ply then continue end
                    if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or ((v:IsNPC() or v:IsNextBot()) and v:Health() > 0) then
                        entity = v
                        break
                    end
                end
            end
            --ent:PillLayeredAnim("swing") bro fuck this
            ent:PillSound("swing")
            puppet:AddGestureSequence( puppet:LookupSequence( "swing" ), true )
            if IsValid(entity) then
                ent:PillSound("hit")
            end
        end,
    },

    --repurpose
    attack2 = {
        mode = 'trigger',
        func = function(ply, ent)
            puppet = ent:GetPuppet()
            if ent.repurpose then
                 ent:PillAnim("repSummon")
                Repurpose(ply, ent)
            else
                puppet:AddGestureSequence( puppet:LookupSequence( "Repurpose_Swing" ), true )
                for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 70)) do
                    if HS2_PillSkipTarget and HS2_PillSkipTarget(v, ply) then continue end -- HS2: только живые выжившие
                    if v:IsPlayer() or v:IsNextBot() or v:IsNPC() then
                        if v == ent or v == ply then continue end
                        if (v:IsPlayer() and v:Team() ~= TEAM_SPECTATOR) or ((v:IsNPC() or v:IsNextBot()) and v:Health() > 0) then
                            entity = v
                            ent.repurpose = "puppet"
                            break
                        end
                    elseif v:GetClass() == "pillartful_wall" then
                        ent.repurpose = "wall"
                        v:Remove()
                        break
                    elseif v:GetClass() == "pillartful_musicbox" then
                        ent.repurpose = "musicbox"
                        v:Remove()
                        break
                    end
                    ent:PillSound("place", 0.5)
                end
            end
        end,
    },

    artful_initialize=function(ply,ent, puppet)
    end,

    --copywrite
    reload = function(ply, ent)
            ply:SetWalkSpeed(55)
            ply.OnHold = true
         --   ent:PillGesture("copywrite")
            ent:PillAnim("implement")
            ent:PillSound("windup")
            SpawnMusicBoxAtPos(ply, ent)
            timer.Simple(2.5, function()
                if IsValid(ent) then
                    ply.OnHold = false
                    ply:SetWalkSpeed(155)
                end
            end) 
    end,

    noragdoll = true,

    --wall
    jump = function(ply, ent)
            ply:SetWalkSpeed(55)
            ply.OnHold = true
            ent:PillAnim("implement")
            ent:PillSound("windup")
            SpawnWallAtPos(ply, ent)
            timer.Simple(2.5, function()
                if IsValid(ent) then
                    ply.OnHold = false
                    ply:SetWalkSpeed(155)
                end
            end) 
    end
})

]]

if SERVER then
    hook.Add("KeyPress", "MissCircles_Dance_KeyPress", function(ply, key)
        if key ~= IN_ATTACK2 then return end

        ply._MissCircles_LastDance = ply._MissCircles_LastDance or 0
        if CurTime() < ply._MissCircles_LastDance + 1 then return end
        ply._MissCircles_LastDance = CurTime()

        local ent = pk_pills.getMappedEnt(ply)
        if not IsValid(ent) then return end

        if ent.PillAnim then
            pcall(function() ent:PillAnim("dance") end)
        elseif ent.PlayAnim then
            pcall(function() ent:PlayAnim("dance") end)
        elseif ent.playAnim then
            pcall(function() ent:playAnim("dance") end)
        elseif ent.LookupSequence and ent.ResetSequence then
            local seq = ent:LookupSequence("dance")
            if seq and seq > 0 then
                pcall(function() ent:ResetSequence(seq) end)
            end
        end

        if ent.PillSound then
            ent:PillSound("dance")
        end
    end)
end