if !pcall(require,"pk_pills") then
    if SERVER then
        hook.Add("PlayerInitialSpawn","pk_pill_extfail_cl",function(ply)
            if game.SinglePlayer() || ply:IsListenServerHost() then
                ply:SendLua('notification.AddLegacy("One or more pill extensions failed to load. Did you forget to install Parakeet\'s Pill Pack?",NOTIFY_ERROR,30)')
            end
        end)
        hook.Add("Initialize","pk_pill_extfail_sv",function(ply)
            print("[ALERT] One or more pill extensions failed to load. Did you forget to install Enhanced Parakeet's Pill Base?")
        end)
    end
    return
end

AddCSLuaFile()
include("include/pill_thetuckingbon.lua")


-- HS2: конвары создаются в ОБОИХ мирах (REPLICATED): think_n_bon и др. читают их и на клиенте.
-- Раньше они были только на сервере -> на выделенном сервере у клиентов GetConVar(...) = nil
-- (на локальном сервере хост делит конвары с сервером, поэтому ошибки там не было)
do
    local function CreateAConvVarConstant(VarName, DefaultSetting, Text,min,max)
        CreateConVar(VarName, DefaultSetting, bit.bor(SERVER and FCVAR_ARCHIVE or 0, FCVAR_REPLICATED), Text, min, max)
    end
    --rat_gentoi_stats

    CreateAConvVarConstant("GentoiPills_normalbon_walkspeed",64,"", 0,1e9)  
    CreateAConvVarConstant("GentoiPills_normalbon_runspeed",420,"", 0,1e9)  
    CreateAConvVarConstant("GentoiPills_normalbon_crouchspeed",64,"", 0,1e9)  
    CreateAConvVarConstant("GentoiPills_normalbon_jumppower",0,"", 0,1e9)  
end

if CLIENT then

    hook.Add("PopulateToolMenu", "Gentoi_pill_normalbon_populate", function()   

        spawnmenu.AddToolMenuOption("Gentoi Pill Settings", "Pills", "Gentoi_pills_normalbon", "Bon", "", "", function(panel)

            panel:Help("------------ Bon ------------")


            panel:Help("-- Preset --")
            local presettable = {
                name = "Gentoi_pills_normalbon_presets",

                listofdefualtconvars = {
                    "GentoiPills_normalbon_walkspeed",
                    "GentoiPills_normalbon_runspeed",
                    "GentoiPills_normalbon_crouchspeed",
                    "GentoiPills_normalbon_jumppower"
                }
            }

            local presetName = presettable.name
            local listofdefualtconvars = presettable.listofdefualtconvars

            local combo = vgui.Create("DComboBox")
            combo:Dock(TOP)
            combo:SetTall(30)
            combo:SetValue("Default")

            local saveButton = vgui.Create("DButton")
            saveButton:Dock(TOP)
            saveButton:SetTall(25)
            saveButton:SetText(HS2_TR("Сохранить текущий", "Save Current", "Salvar atual", "Guardar actual"))

            local editButton = vgui.Create("DButton")
            editButton:Dock(TOP)
            editButton:SetTall(25)
            editButton:SetText(HS2_TR("Изменить пресеты", "Edit Presets", "Editar predefinições", "Editar preajustes"))

            panel:AddItem(combo)
            panel:AddItem(saveButton)
            panel:AddItem(editButton)

            local PRESET_FOLDER = "OM_LNZ"
            local PRESET_FILE = PRESET_FOLDER .. "/preset_" .. presetName .. ".json"

            local function EnsureFolder()
                if not file.Exists(PRESET_FOLDER, "DATA") then
                    file.CreateDir(PRESET_FOLDER)
                end
            end

            local function LoadPresets()
                EnsureFolder()

                if not file.Exists(PRESET_FILE, "DATA") then
                    return {}
                end

                return util.JSONToTable(file.Read(PRESET_FILE, "DATA")) or {}
            end

            local function SavePresets(presets)
                EnsureFolder()
                file.Write(PRESET_FILE, util.TableToJSON(presets, true))
            end

            local defaultValues = {}

            for _, cvar in ipairs(listofdefualtconvars) do
                local cv = GetConVar(cvar)

                if cv then
                    defaultValues[cvar] = cv:GetDefault()
                end
            end

            local function RefreshDropdown()
                combo:Clear()
                combo:AddChoice("Default")

                for name in pairs(LoadPresets()) do
                    combo:AddChoice(name)
                end
            end

            RefreshDropdown()

            function combo:OnSelect(_, value)
                if value == "Default" then
                    for cvar, default in pairs(defaultValues) do
                        RunConsoleCommand(cvar, tostring(default))
                    end

                    return
                end

                local preset = LoadPresets()[value]
                if not preset then return end

                for cvar, value in pairs(preset) do
                    RunConsoleCommand(cvar, tostring(value))
                end
            end

            saveButton.DoClick = function()
                Derma_StringRequest(
                    "Save Preset",
                    "Preset name:",
                    "",
                    function(name)
                        if not name or name == "" then return end

                        local presets = LoadPresets()
                        presets[name] = {}

                        for _, cvar in ipairs(listofdefualtconvars) do
                            local cv = GetConVar(cvar)

                            if cv then
                                presets[name][cvar] = cv:GetString()
                            end
                        end

                        SavePresets(presets)
                        RefreshDropdown()
                        combo:SetValue(name)
                    end
                )
            end

            local function OpenPresetEditor()
                local presets = LoadPresets()

                local frame = vgui.Create("DFrame")
                frame:SetSize(550, 420)
                frame:Center()
                frame:SetTitle(HS2_TR("Редактор пресетов - ", "Preset Editor - ", "Editor de predefinições - ", "Editor de preajustes - ") .. presetName)
                frame:MakePopup()

                local list = vgui.Create("DListView", frame)
                list:Dock(LEFT)
                list:SetWide(160)
                list:AddColumn("Presets")

                for name in pairs(presets) do
                    list:AddLine(name)
                end

                local right = vgui.Create("DScrollPanel", frame)
                right:Dock(FILL)

                local selected

                list.OnRowSelected = function(_, _, row)
                    right:Clear()
                    selected = row:GetColumnText(1)

                    for cvar, value in pairs(presets[selected] or {}) do
                        local rowPanel = right:Add("DPanel")
                        rowPanel:Dock(TOP)
                        rowPanel:SetTall(30)
                        rowPanel:DockMargin(4, 4, 4, 4)

                        local label = rowPanel:Add("DLabel")
                        label:Dock(LEFT)
                        label:SetWide(250)
                        label:SetText(cvar)

                        local entry = rowPanel:Add("DTextEntry")
                        entry:Dock(FILL)
                        entry:SetValue(value)

                        entry.OnChange = function(self)
                            presets[selected][cvar] = self:GetValue()
                        end
                    end
                end

                local bottom = vgui.Create("DPanel", frame)
                bottom:Dock(BOTTOM)
                bottom:SetTall(35)

                local save = bottom:Add("DButton")
                save:Dock(LEFT)
                save:SetWide(100)
                save:SetText(HS2_TR("Сохранить", "Save", "Salvar", "Guardar"))
                save.DoClick = function()
                    SavePresets(presets)
                    RefreshDropdown()
                end

                local delete = bottom:Add("DButton")
                delete:Dock(RIGHT)
                delete:SetWide(100)
                delete:SetText(HS2_TR("Удалить", "Delete", "Excluir", "Eliminar"))
                delete.DoClick = function()
                    if not selected then return end

                    presets[selected] = nil
                    SavePresets(presets)

                    frame:Close()
                    RefreshDropdown()
                end

                local rename = bottom:Add("DButton")
                rename:Dock(FILL)
                rename:SetText(HS2_TR("Переименовать", "Rename", "Renomear", "Renombrar"))
                rename.DoClick = function()
                    if not selected then return end

                    Derma_StringRequest(
                        "Rename Preset",
                        "New name:",
                        selected,
                        function(name)
                            if not name or name == "" or presets[name] then return end

                            presets[name] = presets[selected]
                            presets[selected] = nil

                            SavePresets(presets)
                            frame:Close()
                            RefreshDropdown()
                        end
                    )
                end
            end

            editButton.DoClick = OpenPresetEditor

            panel:Help("-- Speed --")
            panel:NumSlider("Walk Speed","GentoiPills_normalbon_walkspeed",1,200)
            panel:NumSlider("Run Speed","GentoiPills_normalbon_runspeed",200,500)
            panel:NumSlider("Crouch Speed","GentoiPills_normalbon_crouchspeed",1,200)
            panel:NumSlider("Jump Power","GentoiPills_normalbon_jumppower",0,200)

        end)        
    end)
end