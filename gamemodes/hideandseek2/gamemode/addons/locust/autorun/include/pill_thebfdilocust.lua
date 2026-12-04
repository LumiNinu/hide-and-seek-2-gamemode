local function HS2_LocalOptimizedHalo(...)
    if HS2_OptimizedHalo then return HS2_OptimizedHalo(...) end
    return halo.Add(...)
end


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
                -- r92: model QC events arrive through HandleAnimEvent, not AcceptInput.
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

local LocustBotFinish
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

    local function LocustNativeExit(Player, vector2go2, AngleSet2)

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
    end

    net.Receive("Locust_teleport", function(_, sender)
        local Player = net.ReadEntity()
        local vector2go2 = net.ReadVector()
        local AngleSet2 = net.ReadAngle()
        if Player ~= sender or not IsValid(Player) or not IsValid(Player.pk_pill_ent) then return end
        LocustNativeExit(Player, vector2go2, AngleSet2)
    end)


    local function BotExitRoom(ply, q, ignore)
        if not util.IsInWorld(q) then return false end
        local mn,mx=ply:GetHull()
        local f={ply,ply.pk_pill_ent,ply.pk_pill_ent:GetPuppet(),ignore}
        local at=q+Vector(0,0,2)
        local tr=util.TraceHull({start=at,endpos=at,mins=mn,maxs=mx,filter=f,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})
        if tr.Hit or tr.StartSolid or tr.AllSolid then return false end
        local floor=util.TraceLine({start=at+Vector(0,0,12),endpos=at-Vector(0,0,36),filter=f,mask=MASK_PLAYERSOLID})
        return floor.Hit and not floor.StartSolid and floor.HitNormal.z>=0.65
    end
    function HS2_LocustBotExitPoint(ply,tv)
        if not IsValid(ply) or not ply:IsBot() or not ply.HS2_StandaloneAI or not IsValid(tv) then return end
        local ent=ply.pk_pill_ent
        if not IsValid(ent) or ent:GetPillForm()~="PIll_locust_ah" or not table.HasValue(ent.locust_tvtable or {},tv) then return end
        local ang=tv:GetAngles()+Angle(0,-90,0)
        local q=tv:GetPos()
        if BotExitRoom(ply,q,tv) and BotExitRoom(ply,q+ang:Forward()*50,tv) then return q,ang end
    end
    LocustBotFinish=function(ply,ent)
        local tv=ent.HS2_AIBotTV
        ent.HS2_AIBotTV=nil
        local q,ang
        if HS2 and HS2.GetState and HS2.GetState()==HS2.State.ACTIVE and ent.HS2_AIBotTravelRound==HS2.RoundStartTime
            and not (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(ply)) then q,ang=HS2_LocustBotExitPoint(ply,tv) end
        ent.HS2_AIBotTravelRound=nil
        if q then
            tv:SetBodygroup(1,2)
            if tv.LocusTVUse then tv:LocusTVUse() end
            LocustNativeExit(ply,q,ang)
        else
            -- A removed/moved television must not leave the bot in the domain.
            ent:SetNWBool("locust_indomain_gen",false)
            ent.teleportcooldown=CurTime()+30
            ent:SetNWInt("locusOnesDemonTeleportCooldown_gen",ent.teleportcooldown)
            ply:SetNWInt("Going2Domain",0); ply:SetNWInt("duration2_locust",0)
            ent.locked=false; ent.playingsound=false
            ply:RemoveFlags(FL_NOTARGET); ply:SetMoveType(MOVETYPE_WALK)
            local puppet=ent:GetPuppet()
            if IsValid(puppet) then puppet:SetColor(Color(255,255,255,255)) end
        end
    end
    function HS2_LocustBotTravel(ply,tv)
        local q=HS2_LocustBotExitPoint(ply,tv)
        if not q then return false end
        local ent=ply.pk_pill_ent
        if ent.locked or ent:GetNWBool("locust_indomain_gen",false) or (ent.teleportcooldown or 0)>CurTime()
            or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(ply)) then return false end
        ent.HS2_AIBotTV=tv; ent.HS2_AIBotTravelRound=HS2.RoundStartTime
        ent.formTable.locustkeybinds(ply,ent,KEY_2)
        if not ent:GetNWBool("locust_indomain_gen",false) then ent.HS2_AIBotTV=nil; return false end
        return true
    end

    hook.Add("EntityTakeDamage", "locust_disable_EntityTakeDamage", function(target, dmginfo)
        if target:IsPlayer() then
            local pillentity = target.pk_pill_ent
            if IsValid(pillentity) then
                if pillentity:GetNWBool('locust_indomain_gen') then
                    return false
                end
            end
        end
    end)

    hook.Add("PlayerShouldTakeDamage", "locst_disable_PlayerShouldTakeDamage", function(ply, attacker)
        local pillentity = ply.pk_pill_ent
        if IsValid(pillentity) then
            if pillentity:GetNWBool('locust_indomain_gen') then
                return false
            end
        end
    end)

else


    hook.Add("PreDrawHalos", "Locust_velocityxray", function()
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

                if HS2_AuraHalo then HS2_AuraHalo(entities, Color(255, 255, 255), 3, 3, 5, true, true) else HS2_LocalOptimizedHalo(entities, Color(255, 255, 255), 2, 2, 6, true, true) end

            end
        end
    end)

    local preservedmats = {
        [0] = Material("icons/locust_tv_icon.png"),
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
                local iconsize_bar = math.Clamp(pillentity:GetNWInt("locust_tvtable") / 7, 0, 1)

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

pk_pills.packStart("Analog Horror", "AnalogHorrorPills_gentio", "pills/PIll_locust_ah.png")

pk_pills.register('PIll_locust_ah', {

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
        
    health=2000,
    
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
        ent:StopSound("gentoi/anologhorror/locust/locust_idleloop.wav")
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

            if SERVER then 

                if #ent.locust_tvtable >= 7 then return end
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

                    for _, person in ipairs(ents.FindInSphere(locusttv:LocalToWorld(Vector(0, 0, 50)), 350)) do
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
                    if ply:IsBot() and ply.HS2_StandaloneAI and ent.HS2_AIBotTV~=nil then
                        if ply:Alive() and ply.pk_pill_ent==ent and ent:GetNWBool("locust_indomain_gen",false) then LocustBotFinish(ply,ent) end
                        return
                    end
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
                    -- r97: ambient idle screams/breathing are intentionally disabled.
                    ent:StopSound("gentoi/anologhorror/locust/locust_idleloop.wav")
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