AddCSLuaFile()

-- ===== СЕТЕВЫЕ КАНАЛЫ (СЕРВЕР) =====
if SERVER then
    util.AddNetworkString("AkaMantoStartAbility")
    util.AddNetworkString("AkaMantoStartCooldown")
    util.AddNetworkString("PILLSJUMPCAM")
    util.AddNetworkString("AkaMantoSilenceCooldown")
    util.AddNetworkString("AkaMantoKillCooldown")
end

-- ===== HS2: валидные цели Ака Манто (та же схема, что и у другого пилл-пака) =====
-- Наблюдатели/мёртвые/лобби/late-join/киллеры НЕ убиваются: пак бьёт entity:Kill()
-- напрямую, минуя EntityTakeDamage, поэтому гейт живёт здесь, а не в гамemode.
local function HS2_AkaMantoValidTarget(v, ply)
	if not IsValid(v) or v == ply then return false end
	-- NPC/боты: как раньше (только живые)
	if v:IsNPC() or v:IsNextBot() then return v:Health() > 0 end
	if not v:IsPlayer() then return false end
	-- мёртвые и «в полёте» между смертью и спектом
	if not v:Alive() then return false end
	if (v.HS2_KitGodUntil or 0) > CurTime() or (v.HS2_RunnerShoveProtectUntil or 0) > CurTime() then return false end
	-- наблюдатели (OBS_MODE_CHASE/ROAM и любые другие)
	if v:GetObserverMode() ~= OBS_MODE_NONE then return false end
	-- невидимые: редактор спавнов, пилл-пак и т.п.
	if v:GetNoDraw() then return false end
	-- внутри HS2: только живой выживший и только в активном раунде
	if rawget(_G, "HS2") and HS2.GetState then
		if HS2.GetState() ~= HS2.State.ACTIVE then return false end
		if TEAM_HS_SURVIVOR and v:Team() ~= TEAM_HS_SURVIVOR then return false end
		if v.HS2_LateJoin then return false end
	end
	return true
end

pk_pills.packStart("Aka Manto", "Aka Manto", "icon/pill_akamanto.png")

pk_pills.register("pill_pakamanto", {

    printName = "Aka Manto",
    model = "models/astolfo_alter/chillasarts/akamanto/aka_mantov3.mdl",
    modelScale = "1.3",
    muteSteps = true,

    anims = {
        default = {
            idle = "idle",
            run = "walkfast",
            walk = "walk",
            attack = "stab",
            jumpscare = "stab",
            crouch = "idle",
            crouch_walk = "walk",
        },
    },

    moveSpeed = {
        walk = 70,
        run = 420,
        ducked = 100,
    },

    sounds = {
        melee = "slender/aka_manto/slash.wav",
        sound1 = "slender/aka_manto/laugh.wav",
        sound2 = "slender/aka_manto/scream.wav",
        jumpscare = "slender/aka_manto/slash.wav",
        loop_stare = "slender/aka_manto/idle.wav",
        highlight = "slender/aka_manto/detect.wav",
        fleshy = "slender/aka_manto/fleshy.wav",
        ycrcaught = "slender/aka_manto/ycrcaught.wav",
        silence_activate = "slender/aka_manto/detect.wav",
    },

    type = "ply",

    FirstPersonBone = { 'mixamorig:Head', 10, 0, 5 },
    ThirdPersonBone = { 'mixamorig:Spine2', 0, 25, -10 },

    camera = { dist = 90, underslung = false },

    jumpPower = 200,
    health = 4444,
    movePoseMode = "xy",

    aim = {
        xPose = "aim_yaw",
        yPose = "aim_pitch",
        nocrosshair = true
    },

    canAim = function(ply, ent)
        return ent.active
    end,

    init = function(ply, ent)
        ply._postKillCooldown = false
        ply._savedRunSpeed = HS2_KRunU()
        ply._savedWalkSpeed = HS2_KWalkU()
        ply._savedRunAnim = ent.formTable.anims.default.run

        timer.Create("CheckVelocityAndPlaySound" .. ply:EntIndex(), 1, 0, function()
            if not IsValid(ply) then
                timer.Remove("CheckVelocityAndPlaySound" .. ply:EntIndex())
                return
            end
            local velocity = ply:GetVelocity():Length()
            if velocity <= 300 then
                local rand = math.random(2, 20)
                if rand == 2 then
                    ent:PillSound("loop_stare")
                end
            end
        end)
    end,

    -- ===== ATTACK 1 (JUMPSCARE) =====
    attack = {
        mode = 'trigger',
        func = function(ply, ent)
            if ply._postKillCooldown then return end
            if ply._isSilent then return end
            if ply._silenceJustEnded and CurTime() - ply._silenceJustEnded < 2 then return end

         local entity = nil
         for k, v in pairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 60)) do
             if v ~= ent and HS2_AkaMantoValidTarget(v, ply) then
                 entity = v
                 break
             end
         end
         if not IsValid(entity) then return end
            local pill = ent:GetPuppet()

            if entity:IsPlayer() then
                entity:Freeze(true)
                entity:AddFlags(FL_NOTARGET)
                entity:DrawViewModel(false)
                entity:SetActiveWeapon(nil)
                HS2_PillJumpCam(entity, pill, true, "akamanto")
            else
                entity:NextThink(CurTime() + 1e9)
            end

            entity:SetPos(pill:GetPos() + pill:GetForward() * 75)
            ply:Freeze(true)
            ent:PillAnim('jumpscare')
            ent:PillSound('jumpscare')

            timer.Simple(0.7, function()
                if not IsValid(entity) or not IsValid(ent) then return end

                if entity:IsNPC() or entity:IsNextBot() then
                    local headBone = entity:LookupBone("ValveBiped.Bip01_Head1")
                    if headBone then entity:ManipulateBoneScale(headBone, Vector(0, 0, 0)) end
                end

             if entity:IsPlayer() and not HS2_AkaMantoValidTarget(entity, ply) then
                 HS2_PillJumpCam(entity, pill, false, "akamanto")
                 entity:RemoveFlags(FL_NOTARGET)
                 entity:Freeze(false)
                 entity:DrawViewModel(true)
                 ply:Freeze(false)
                 ply._postKillCooldown = false
                 return
             end
             if entity:IsPlayer() then
                 local finalRagdoll = ents.Create("prop_ragdoll")
                    finalRagdoll:SetModel(entity:GetModel())
                    finalRagdoll:SetPos(entity:GetPos())
                    finalRagdoll:SetAngles(entity:GetAngles())
                    finalRagdoll:Spawn()

                    for i = 0, entity:GetBoneCount() - 1 do
                        local phys = finalRagdoll:GetPhysicsObjectNum(i)
                        if IsValid(phys) then
                            local pos, ang = entity:GetBonePosition(i)
                            phys:SetPos(pos)
                            phys:SetAngles(ang)
                            phys:Wake()
                        end
                    end

                    local headBone = finalRagdoll:LookupBone("ValveBiped.Bip01_Head1")
                    if headBone then finalRagdoll:ManipulateBoneScale(headBone, Vector(0, 0, 0)) end
                end

                ply:Freeze(false)

                if entity:IsPlayer() then
                    entity:Kill(ply)
                    HS2_PillJumpCam(entity, pill, false, "akamanto")
                    entity:RemoveFlags(FL_NOTARGET)
                    entity:Freeze(false)
                    entity:DrawViewModel(true)
                else
                    entity:NextThink(CurTime())
                    entity:TakeDamage(1e9, ply)
                end

                ply._postKillCooldown = true
                ply:SetWalkSpeed(70)
                ply:SetRunSpeed(70)
                ply:SetNWBool("AkaManto_PostKillCooldown", true)
                ent.formTable.anims.default.run = "walk"

                if SERVER then
                    net.Start("AkaMantoKillCooldown")
                    net.Send(ply)
                end

                timer.Create("AkaManto_PostKillCooldown_" .. ply:SteamID(), 0.1, 30, function()
                    if not IsValid(ply) then
                        timer.Remove("AkaManto_PostKillCooldown_" .. ply:SteamID())
                        return
                    end
                    if ply._postKillCooldown then
                        ply:SetWalkSpeed(70)
                        ply:SetRunSpeed(70)
                    else
                        timer.Remove("AkaManto_PostKillCooldown_" .. ply:SteamID())
                    end
                end)

                timer.Simple(3, function()
                    if IsValid(ply) and IsValid(ent) then
                        ply._postKillCooldown = false
                        ply:SetWalkSpeed(ply._savedWalkSpeed or HS2_KWalkU())
                        ply:SetRunSpeed(ply._savedRunSpeed or HS2_KRunU())
                        ply:SetNWBool("AkaManto_PostKillCooldown", false)
                        ent.formTable.anims.default.run = ply._savedRunAnim or "walkfast"
                    end
                end)
            end)

            timer.Simple(3, function() ply.OnHold = false end)
            timer.Simple(10, function() ent.killlineplaying = false end)
        end,
    },

    -- ===== ATTACK 2 (ТИШИНА) — СПОСОБНОСТЬ 20 СЕК, КУЛДАУН 30 СЕК =====
    attack2 = {
        mode = "trigger",
        func = function(ply, ent)
            if ply._postKillCooldown then return end

            -- ЕСЛИ СПОСОБНОСТЬ УЖЕ АКТИВНА — ПРЕРЫВАЕМ ЕЁ
            if ply._isSilent then
                ply._isSilent = false
                ply._lastSilence = CurTime() -- Запоминаем момент отмены для расчета кулдауна
                ply._silenceJustEnded = CurTime()
                ply:SetNWFloat("AkaManto_QuickEnd", CurTime())

                timer.Remove('akaSilentFadeOut_' .. ply:SteamID())
                timer.Remove('akaSilentFadeIn_' .. ply:SteamID())
                timer.Remove('akaQuickFade_' .. ply:SteamID())
                timer.Remove('akaSilenceEnd_' .. ply:SteamID())
                timer.Remove('akaSilentQuickHide_' .. ply:SteamID())
                timer.Remove('akaSilentUnlock_' .. ply:SteamID())

                -- Отправляем команду клиенту: "Способность закончилась, стартует кулдаун 30 сек"
                if SERVER then
                    ply:SetNWFloat("AkaManto_SilenceCooldownEnd", CurTime() + 30)
                    net.Start("AkaMantoStartCooldown")
                    net.WriteInt(30, 8)
                    net.Send(ply)
                end

                local pill = ent:GetPuppet()
                if IsValid(pill) then
                    local quickFadeTimer = 'akaQuickFade_' .. ply:SteamID()
                    local quickStep, quickTotal, quickDuration = 0, 16, 0.8
                    local quickInterval = quickDuration / quickTotal
                    local startAlpha = pill:GetColor().a

                    timer.Create(quickFadeTimer, quickInterval, quickTotal, function()
                        if not IsValid(pill) then timer.Remove(quickFadeTimer) return end
                        quickStep = quickStep + 1
                        local alpha = startAlpha + (255 - startAlpha) * (quickStep / quickTotal)
                        pill:SetColor(Color(255, 255, 255, math.Clamp(alpha, startAlpha, 255)))
                        if alpha >= 255 then
                            pill:SetRenderMode(0)
                            timer.Remove(quickFadeTimer)
                        end
                    end)
                end

                -- Возврат анимаций и скорости после плавного появления (0.8 сек)
                timer.Create('akaSilentQuickHide_' .. ply:SteamID(), 0.8, 1, function()
                    if IsValid(ply) and IsValid(ent) then
                        ply:SetNWBool("AkaManto_SilentMode", false)
                        ent.formTable.anims.default.walk = ply._savedWalkAnim or "walk"
                        ent.formTable.anims.default.run = ply._savedRunAnim or "walkfast"
                        ply:SetWalkSpeed(ply._savedWalkSpeed or HS2_KWalkU())
                        ply:SetRunSpeed(ply._savedRunSpeed or HS2_KRunU())
                    end
                end)

                -- Разблокировка атаки через 2 сек
                timer.Create('akaSilentUnlock_' .. ply:SteamID(), 2, 1, function()
                    if IsValid(ply) then
                        ply._silenceJustEnded = nil
                    end
                end)

                return
            end

            -- Проверка кулдауна (прошло ли 30 сек с момента последнего использования/прерывания)
            if ply._lastSilence and CurTime() - ply._lastSilence < 30 then return end
            
            local pill = ent:GetPuppet()
            if not IsValid(pill) then return end

            ply._isSilent = true
            ply._savedWalkAnim = ent.formTable.anims.default.walk
            ply._savedRunAnim = ent.formTable.anims.default.run

            ent:EmitSound("slender/aka_manto/detect.wav", 75, 100, 1.0)
            
            -- Длительность способности 20 сек
            ply:SetNWBool("AkaManto_SilentMode", true)
            ply:SetNWFloat("AkaManto_SilentStart", CurTime())
            ply:SetNWFloat("AkaManto_SilentEnd", CurTime() + 20)
            ply:SetNWFloat("AkaManto_SilenceCooldownEnd", 0)
            ply:SetNWFloat("AkaManto_QuickEnd", 0)

            -- Отправляем команду клиенту: "Способность началась, длительность 20 сек"
            if SERVER then
                net.Start("AkaMantoStartAbility")
                net.WriteInt(20, 8)
                net.Send(ply)
            end

            pill:SetRenderMode(1)
            pill:SetColor(Color(255, 255, 255, 255))

            -- Меняем анимацию на "idle" для бесшумности
            ent.formTable.anims.default.walk = "idle"
            ent.formTable.anims.default.run = "idle"
            
            -- Скорость во время невидимости
            ply:SetWalkSpeed(550)
            ply:SetRunSpeed(550)

            local fadeOutTimer = 'akaSilentFadeOut_' .. ply:SteamID()
            timer.Remove(fadeOutTimer)
            local fadeOutStep, fadeOutTotal, fadeOutDuration = 0, 40, 2
            local fadeOutInterval = fadeOutDuration / fadeOutTotal

            timer.Create(fadeOutTimer, fadeOutInterval, fadeOutTotal, function()
                if not IsValid(pill) or not ply._isSilent then timer.Remove(fadeOutTimer) return end
                fadeOutStep = fadeOutStep + 1
                local alpha = 255 - (255 - 50) * (fadeOutStep / fadeOutTotal)
                pill:SetColor(Color(255, 255, 255, math.Clamp(alpha, 20, 255)))
            end)

            -- Появление начинается за 3 секунды до конца способности (на 17-й секунде из 20)
            timer.Simple(17, function() 
                if IsValid(ply) and IsValid(pill) and ply._isSilent then
                    local fadeInTimer = 'akaSilentFadeIn_' .. ply:SteamID()
                    timer.Remove(fadeInTimer)
                    local fadeInStep, fadeInTotal, fadeInDuration = 0, 60, 3
                    local fadeInInterval = fadeInDuration / fadeInTotal

                    timer.Create(fadeInTimer, fadeInInterval, fadeInTotal, function()
                        if not IsValid(pill) then timer.Remove(fadeInTimer) return end
                        fadeInStep = fadeInStep + 1
                        local alpha = 50 + (255 - 20) * (fadeInStep / fadeInTotal)
                        pill:SetColor(Color(255, 255, 255, math.Clamp(alpha, 20, 255)))
                        if alpha >= 255 then
                            pill:SetRenderMode(0)
                            timer.Remove(fadeInTimer)
                        end
                    end)
                end
            end)

            -- Естественное окончание способности через 20 секунд
            timer.Create('akaSilenceEnd_' .. ply:SteamID(), 20, 1, function() 
                if IsValid(ply) and IsValid(ent) then
                    ply._isSilent = false
                    ply:SetNWBool("AkaManto_SilentMode", false)
                    ply._lastSilence = CurTime() -- Момент окончания способности
                    
                    -- Возвращаем оригинальные анимации и скорость
                    ent.formTable.anims.default.walk = ply._savedWalkAnim or "walk"
                    ent.formTable.anims.default.run = ply._savedRunAnim or "walkfast"
                    ply:SetWalkSpeed(ply._savedWalkSpeed or HS2_KWalkU())
                    ply:SetRunSpeed(ply._savedRunSpeed or HS2_KRunU())
                    
                    -- Отправляем команду клиенту: "Способность сама завершилась, стартует кулдаун 30 сек"
                    if SERVER then
                        ply:SetNWFloat("AkaManto_SilenceCooldownEnd", CurTime() + 30)
                        net.Start("AkaMantoStartCooldown")
                        net.WriteInt(30, 8)
                        net.Send(ply)
                    end
                end
            end)
        end,
    },

    noragdoll = true,
}) -- <<<< КОНЕЦ РЕГИСТРАЦИИ PILL >>>>

-- ===== КЛИЕНТСКАЯ ЧАСТЬ =====
if CLIENT then
    surface.CreateFont("AkaMantoCooldown", { font = "DermaLarge", size = 48, weight = 600, antialias = true })
    surface.CreateFont("AkaMantoKillCooldown", { font = "DermaLarge", size = 40, weight = 600, antialias = true })
    surface.CreateFont("AkaMantoLabel", { font = "DermaDefault", size = 18, weight = 700, antialias = true })

    -- Переменные состояния для Тишины
    local AbilityActiveEnd = 0      
    local CooldownEnd = 0           
    local IsAbilityActive = false   
    local IsOnCooldown = false      

    -- Переменная для Кулдауна Атаки
    local KillCooldownEnd = 0       
    local KillCooldownActive = false

    -- Флаг для звука смеха (чтобы проиграть только один раз при переходе в READY)
    local HasLaughed = false

    -- Обработка получения сигнала о ЗАПУСКЕ СПОСОБНОСТИ
    net.Receive("AkaMantoStartAbility", function()
        local duration = net.ReadInt(8)
        AbilityActiveEnd = CurTime() + duration
        IsAbilityActive = true
        IsOnCooldown = false
        CooldownEnd = 0 
        HasLaughed = false -- Сбрасываем флаг смеха при активации
    end)

    -- Обработка получения сигнала о СТАРТЕ КУЛДАУНА ТИШИНЫ
    net.Receive("AkaMantoStartCooldown", function()
        local cdTime = net.ReadInt(8)
        CooldownEnd = CurTime() + cdTime
        IsOnCooldown = true
        IsAbilityActive = false
        AbilityActiveEnd = 0 
        HasLaughed = false -- Сбрасываем флаг смеха при старте кулдауна
    end)

    -- Обработка получения сигнала о КУЛДАУНЕ АТАКИ (JUMPSCARE)
    net.Receive("AkaMantoKillCooldown", function()
        KillCooldownEnd = CurTime() + 3 
        KillCooldownActive = true
    end)

    -- ===== HUD: ИКОНКА ТИШИНЫ =====
    hook.Add("HUDPaint", "AkaManto_SilenceHUD", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local pillEnt = pk_pills.getMappedEnt(ply)
        if not IsValid(pillEnt) or pillEnt:GetPillForm() ~= "pill_pakamanto" then return end

        local size, x1, y1 = 180, 40, ScrH() - 180 - 50
        local currentTime = CurTime()

        -- 1. Режим Активной Способности (Красный квадрат)
        if IsAbilityActive and currentTime < AbilityActiveEnd then
            local remainingAbility = math.max(0, AbilityActiveEnd - currentTime)
            
            draw.RoundedBox(12, x1, y1, size, size, Color(200, 0, 0, 220))
            draw.RoundedBox(12, x1 + 3, y1 + 3, size - 6, size - 6, Color(150, 0, 0, 180))
            
            local progress = 1 - (remainingAbility / 20) 
            local barHeight = (size - 10) * progress
            draw.RoundedBox(4, x1 + 5, y1 + size - 5 - barHeight, size - 10, barHeight, Color(255, 50, 50, 150))
            
            draw.SimpleText(tostring(math.ceil(remainingAbility)), "AkaMantoCooldown", x1 + size / 2, y1 + size / 2 - 10, Color(255, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(HS2_TR("ТИШИНА [ПКМ]", "SILENCE [RMB]", "SILÊNCIO [M2]", "SILENCIO [CLIC DER.]"), "AkaMantoLabel", x1 + size / 2, y1 + size - 22, Color(255, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            
        -- 2. Режим Кулдауна Тишины (Оранжевый квадрат)
        elseif IsOnCooldown and currentTime < CooldownEnd then
            local remainingCooldown = math.max(0, CooldownEnd - currentTime)
            
            draw.RoundedBox(12, x1, y1, size, size, Color(200, 120, 0, 220))
            draw.RoundedBox(12, x1 + 3, y1 + 3, size - 6, size - 6, Color(150, 90, 0, 180))
            
            local progress = 1 - (remainingCooldown / 30)
            local barHeight = (size - 10) * progress
            draw.RoundedBox(4, x1 + 5, y1 + size - 5 - barHeight, size - 10, barHeight, Color(255, 180, 50, 150))
            
            draw.SimpleText(tostring(math.ceil(remainingCooldown)), "AkaMantoCooldown", x1 + size / 2, y1 + size / 2 - 10, Color(255, 220, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(HS2_TR("ТИШИНА [ПКМ]", "SILENCE [RMB]", "SILÊNCIO [M2]", "SILENCIO [CLIC DER.]"), "AkaMantoLabel", x1 + size / 2, y1 + size - 22, Color(255, 220, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            
        -- 3. Готово к использованию (Зеленый пульсирующий квадрат)
        else
            -- Автоматически сбрасываем флаги, если время вышло
            if IsAbilityActive and currentTime >= AbilityActiveEnd then IsAbilityActive = false end
            if IsOnCooldown and currentTime >= CooldownEnd then 
                IsOnCooldown = false 
                -- Если мы вышли из кулдауна впервые за этот цикл — играем смех
                if not HasLaughed then
                    surface.PlaySound("slender/aka_manto/laugh.wav")
                    HasLaughed = true
                end
            end

            local pulse = math.sin(CurTime() * 4) * 105 + 150
            draw.RoundedBox(12, x1, y1, size, size, Color(0, 180, 0, pulse))
            draw.RoundedBox(12, x1 + 3, y1 + 3, size - 6, size - 6, Color(0, 130, 0, pulse - 50))
            
            draw.SimpleText(HS2_TR("ТИШИНА [ПКМ]", "SILENCE [RMB]", "SILÊNCIO [M2]", "SILENCIO [CLIC DER.]"), "AkaMantoLabel", x1 + size / 2, y1 + size - 22, Color(200, 255, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(HS2_TR("ГОТОВО", "READY", "PRONTO", "LISTO"), "AkaMantoCooldown", x1 + size / 2, y1 + size / 2 - 10, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end)

    -- ===== HUD: ИКОНКА ОТКАТА АТАКИ =====
    hook.Add("HUDPaint", "AkaManto_KillCooldownHUD", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local pillEnt = pk_pills.getMappedEnt(ply)
        if not IsValid(pillEnt) or pillEnt:GetPillForm() ~= "pill_pakamanto" then return end

        local size, x1, y1 = 100, 240, ScrH() - 100 - 50
        
        local remaining = math.max(0, KillCooldownEnd - CurTime())

        if remaining > 0 then
            draw.RoundedBox(10, x1, y1, size, size, Color(180, 100, 0, 220))
            draw.RoundedBox(10, x1 + 3, y1 + 3, size - 6, size - 6, Color(120, 60, 0, 180))
            draw.SimpleText(tostring(math.ceil(remaining)) .. "s", "AkaMantoKillCooldown", x1 + size / 2, y1 + size / 2 - 5, Color(255, 220, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(HS2_TR("ПЕРЕЗАРЯДКА", "COOLDOWN", "RECARGA", "RECARGA"), "AkaMantoLabel", x1 + size / 2, y1 + size - 18, Color(255, 220, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end)

    -- ===== КРАСНЫЙ ЭКРАН =====
    local silentStartTime, silentEndTime, quickEndTime = 0, 0, 0
    hook.Add("Think", "AkaManto_TrackSilentMode", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        if ply:GetNWBool("AkaManto_SilentMode", false) then
            local newStart = ply:GetNWFloat("AkaManto_SilentStart", 0)
            local newEnd = ply:GetNWFloat("AkaManto_SilentEnd", 0)
            local newQuickEnd = ply:GetNWFloat("AkaManto_QuickEnd", 0)
            if newStart > 0 and newStart ~= silentStartTime then silentStartTime, silentEndTime = newStart, newEnd end
            if newQuickEnd > 0 and newQuickEnd ~= quickEndTime then quickEndTime = newQuickEnd end
        else
            if silentStartTime > 0 then silentStartTime, silentEndTime = 0, 0 end
            if quickEndTime > 0 then quickEndTime = 0 end
        end
    end)

    hook.Add("HUDPaint", "AkaManto_SilentRedScreen", function()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:GetNWBool("AkaManto_SilentMode", false) or silentStartTime <= 0 then return end
        local w, h, currentTime = ScrW(), ScrH(), CurTime()
        local maxAlpha, alpha = 45, 45
        local fadeIn = currentTime - silentStartTime
        if fadeIn < 2 then alpha = maxAlpha * (fadeIn / 2) end
        if quickEndTime > 0 then
            local quickElapsed = currentTime - quickEndTime
            alpha = quickElapsed < 0.8 and alpha * (1 - quickElapsed / 0.8) or 0
        else
            local fadeOut = silentEndTime - currentTime
            if fadeOut < 3 then alpha = maxAlpha * (fadeOut / 3) end
        end
        alpha = math.Clamp(alpha, 0, maxAlpha)
        if alpha > 1 then
            surface.SetDrawColor(150, 0, 0, alpha)
            surface.DrawRect(0, 0, w, h)
            for i = 1, 4 do
                local edgeAlpha = alpha * (1 - i / 5)
                surface.SetDrawColor(120, 0, 0, edgeAlpha)
                surface.DrawRect(0, 0, w, i * 30)
                surface.DrawRect(0, h - i * 30, w, i * 30)
                surface.DrawRect(0, 0, i * 30, h)
                surface.DrawRect(w - i * 30, 0, i * 30, h)
            end
        end
    end)

    -- ===== ПОДСВЕТКА ИГРОКОВ =====
    hook.Add("PreDrawHalos", "AkaManto_SilentPlayerHighlight", function()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:GetNWBool("AkaManto_SilentMode", false) then return end
        local myPos, maxDist = ply:GetPos(), 500
        local playersToHighlight = {}
        for _, target in ipairs(player.GetAll()) do
            if target ~= ply and target:Alive() and target:Team() ~= TEAM_SPECTATOR then
                local dist = myPos:Distance(target:GetPos())
                if dist <= maxDist then
                    table.insert(playersToHighlight, { ent = target, color = Color(255, math.Clamp(255 - (dist / maxDist) * 205, 50, 255), math.Clamp(255 - (dist / maxDist) * 205, 50, 255), 255) })
                end
            end
        end
        for _, data in ipairs(playersToHighlight) do if HS2_AuraHalo then HS2_AuraHalo({data.ent}, data.color, 2, 2, 2, true, true) else halo.Add({data.ent}, data.color, 2, 2, 2, true, true) end end
    end)

    -- ===== КАМЕРА (УНИВЕРСАЛЬНАЯ, ПО ОБРАЗЦУ TNAF) =====
    hook.Remove("CalcView", "aka_manto_calcview")
    hook.Remove("CalcView", "AkaManto_MainCam")
    hook.Remove("CalcView", "AkaManto_TP_Robust")
    hook.Remove("CalcView", "AkaManto_FinalCam")
    hook.Remove("CalcView", "AkaManto_TP_Debug")
    hook.Remove("CalcView", "AkaManto_ForceThirdPerson")
    hook.Remove("CalcView", "AkaManto_CameraSystem")
    hook.Remove("CalcView", "AkaManto_PP5Cam")

    hook.Add("CalcView", "aka_manto_calcview", function(ply, pos, ang, fov)
        local ent = pk_pills.getMappedEnt(ply)
        if not IsValid(ent) then return end
        if ent.GetPillForm and ent:GetPillForm() ~= "pill_pakamanto" then return end
        if ply:GetViewEntity() ~= ply then return end

        local ft = ent.formTable
        if not ft then return end

        local puppet = nil
        if type(ent.GetPuppet) == "function" then
            puppet = ent:GetPuppet()
        end

        local filter = ent.camTraceFilter
        if not filter then
            filter = { ply, ent }
            if IsValid(puppet) then
                table.insert(filter, puppet)
            end
        end

        local thirdperson = false
        if pk_pills.convars and pk_pills.convars.cl_thirdperson then
            thirdperson = pk_pills.convars.cl_thirdperson:GetBool()
        end

        if thirdperson then
            if ft.ThirdPersonBone and IsValid(puppet) then
                local boneID = puppet:LookupBone(ft.ThirdPersonBone[1])
                if boneID and boneID >= 0 then
                    local bonePos = puppet:GetBonePosition(boneID)
                    local startpos = bonePos
                        + ply:GetForward() * (ft.ThirdPersonBone[2] or 0)
                        + ply:GetUp()     * (ft.ThirdPersonBone[4] or 0)
                        + ply:GetRight()  * (ft.ThirdPersonBone[3] or 0)

                    local dist = (ft.camera and ft.camera.dist) or 100
                    local underslung = ft.camera and ft.camera.underslung
                    local offset = LocalToWorld(
                        Vector(-dist, 0, underslung and -dist / 5 or dist / 5),
                        Angle(0, 0, 0), Vector(0, 0, 0), ang
                    )

                    local tr = util.TraceHull({
                        start = startpos,
                        endpos = startpos + offset,
                        filter = filter,
                        mins = Vector(-5, -5, -5),
                        maxs = Vector(5, 5, 5),
                        mask = MASK_VISIBLE
                    })

                    return { origin = tr.HitPos, angles = ang, fov = fov, drawviewer = true }
                end
            end

            local dist = (ft.camera and ft.camera.dist) or 100
            local underslung = ft.camera and ft.camera.underslung
            local offset = LocalToWorld(
                Vector(-dist, 0, underslung and -dist / 5 or dist / 5),
                Angle(0, 0, 0), Vector(0, 0, 0), ang
            )

            local tr = util.TraceHull({
                start = pos,
                endpos = pos + offset,
                filter = filter,
                mins = Vector(-5, -5, -5),
                maxs = Vector(5, 5, 5),
                mask = MASK_VISIBLE
            })

            return { origin = tr.HitPos, angles = ang, fov = fov, drawviewer = true }
        else
            if ft.FirstPersonBone and IsValid(puppet) then
                local boneID = puppet:LookupBone(ft.FirstPersonBone[1])
                if boneID and boneID >= 0 then
                    local bonePos = puppet:GetBonePosition(boneID)
                    local origin = bonePos
                        + ply:GetForward() * (ft.FirstPersonBone[2] or 0)
                        + ply:GetUp()     * (ft.FirstPersonBone[4] or 0)
                        + ply:GetRight()  * (ft.FirstPersonBone[3] or 0)

                    return { origin = origin, angles = ang, fov = fov, drawviewer = false }
                end
            end
        end
    end)
end