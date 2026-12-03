-- Settings layout. Author: crei.k
local controls={
    {"Weapon selection menu","halloween_knife_weapon_menu_key"},
    {"Grab / release","halloween_knife_grab_key"},
    {"Enter / leave Shape","halloween_knife_shape_key"},
    {"Killer Sense / Stalk","halloween_knife_sense_key"},
    {"Ability slot 1","halloween_knife_ability1_key"},
    {"Ability slot 2","halloween_knife_ability2_key"},
    {"Ability slot 3","halloween_knife_ability3_key"}
}
local function heading(panel,title,description)
    local banner=vgui.Create("DPanel",panel)
    banner:SetTall(48)
    function banner:Paint(w,h)
        draw.RoundedBox(5,0,0,w,h,Color(27,28,32))
        surface.SetDrawColor(150,39,36);surface.DrawRect(0,0,3,h)
        draw.SimpleText(title,"DermaDefaultBold",13,16,color_white,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
        draw.SimpleText(HS2_TR("ХЭЛЛОУИНСКИЙ НОЖ", "HALLOWEEN KNIFE", "FACA DE HALLOWEEN", "CUCHILLO DE HALLOWEEN"),"DermaDefault",13,33,Color(174,166,155),TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
    end
    panel:AddItem(banner)
    if description then panel:Help(description)end
end
local function binding(panel,entry)
    panel:Help(entry[1])
    local binder=vgui.Create("DBinder",panel)
    binder:SetTall(30);binder:SetValue(GetConVar(entry[2]):GetInt())
    function binder:OnChange(value)
        local conflict=value<1 or value>255
        for _,other in ipairs(controls)do
            if other~=entry and GetConVar(other[2]):GetInt()==value then conflict=true end
        end
        if entry[2]~="halloween_knife_grab_key" then
            conflict=conflict or value==MOUSE_LEFT or value==MOUSE_RIGHT or value==KEY_SPACE or value==KEY_LSHIFT or (value>=KEY_1 and value<=KEY_4)
        end
        if conflict then
            self:SetValue(GetConVar(entry[2]):GetInt())
            notification.AddLegacy("This button is already used by another knife action.",NOTIFY_ERROR,4)
            return
        end
        RunConsoleCommand(entry[2],tostring(value))
    end
    panel:AddItem(binder)
end
hook.Add("PopulateToolMenu","HalloweenKnife.CategorizedSettings",function()
    local function page(id,title,build)
        spawnmenu.AddToolMenuOption("Options","Halloween Knife",id,title,"","",build)
    end
    page("HalloweenKnifeControls","1. Controls",function(panel)
        heading(panel,"CONTROLS","Click a button, then press your preferred key. HUD prompts follow your bindings.")
        for _,entry in ipairs(controls)do binding(panel,entry)end
        panel:Help("When Shape uses Q: hold Q opens the spawn menu; Alt+Q toggles Shape. Q alone locks the third-person camera.")
        panel:Help("Grab: LMB to Stab. Hold RMB and enter a 1-4 sequence to execute. Victims alternate A / D to escape.")
    end)
    page("HalloweenKnifeAbilities","2. Abilities",function(panel)
        heading(panel,"ABILITY LOADOUT","Choose which ability each of your three slots activates.")
        for i=1,3 do
            local slot=i;local cv="halloween_knife_ability_slot"..slot
            panel:Help("Slot "..slot.." - "..HalloweenKnifeHuntKeyName("ability"..slot))
            local combo=vgui.Create("DComboBox",panel);combo:SetTall(30)
            combo:SetValue((HalloweenKnifeHunt.Abilities[GetConVar(cv):GetInt()] or {}).name or "None")
            combo:AddChoice("None",0)
            for id,ability in ipairs(HalloweenKnifeHunt.Abilities)do combo:AddChoice(ability.name,id)end
            function combo:OnSelect(_,_,value)RunConsoleCommand(cv,tostring(value))end
            panel:AddItem(combo)
        end
        panel:Help("Passive Stalk I: 2 seconds of visibility within 600 units. Its icon appears only once the stage is complete.")
        panel:Help("Detection Pulse: reveals living players and NPCs across the map with a red glow.")
        panel:Help("Reality Tear: emergency Shape transition and a nearby stun. Blackout: darkens the vision of nearby victims.")
        panel:Help("Duplicate abilities are disabled. Empty slots keep your normal GMod binding. Changing slots does not reset cooldowns.")
        panel:Help("Shape entry and exit are blocked within 60 units of visible targets, or by observers facing you within 200 units. Walls block these checks; daylight is allowed.")
    end)
    page("HalloweenKnifeDisplay","3. HUD & Cinematics",function(panel)
        heading(panel,"HUD & CINEMATICS","Adjust readability and keep executions clear for screenshots.")
        panel:CheckBox("Realtime blood trails (Viper)","halloween_knife_trailing_enabled")
        panel:NumSlider("Blood effect intensity (0 = off)","halloween_knife_blood",0,1.5,2)
        panel:NumSlider("HUD size","halloween_knife_hud_scale",.7,1.3,2)
        panel:CheckBox("Hide HUD during executions","halloween_knife_hide_execution_hud")
        panel:CheckBox("Show YOU ARE BEING STALKED warning","halloween_knife_stalk_warning")
        panel:Help("HUD returns when the execution ends. This setting leaves the Q menu available.")
        panel:Help("The Shape ring shows recovery. Blue dash bars refill individually while you are in Shape.")
    end)
    page("HalloweenKnifeKnockdown","5. Myers stun / knockdown",function(panel)
        heading(panel,"MYERS STUN / KNOCKDOWN","Server settings: host/admin only. Original fall and get-up animations play in full.")
        local check=panel:CheckBox("Enable stagger and knockdown","")
        local enabled=GetConVar("halloween_knife_knockdown_enabled")
        check:SetValue(enabled and enabled:GetBool() and 1 or 0)
        function check:OnChange(value)RunConsoleCommand("halloween_knife_set_knockdown","enabled",value and "1" or "0")end
        for _,row in ipairs({{"Damage needed for knockdown","threshold",1,2000,45},{"Minimum recovery time (seconds)","duration",1,15,4}})do
            local key=row[2];local slider=panel:NumSlider(row[1],"",row[3],row[4],0)
            local cv=GetConVar("halloween_knife_knockdown_"..key);slider:SetValue(cv and cv:GetFloat() or row[5])
            function slider:OnValueChanged(value)RunConsoleCommand("halloween_knife_set_knockdown",key,tostring(value))end
        end
        panel:Help("Tap SPACE 20 times to recover while downed. At 80%, hold your grab key for 1 second on the marked target for a downed execution. At 100%, Myers gets up. Fall: 3.17 s; get up: 7 s. Strong hits interrupt grabs; executions and Shape stay protected.")
    end)
    page("HalloweenKnifeAudio","4. Audio",function(panel)
        heading(panel,"AUDIO","Set ability volume and victim dialogue separately.")
        panel:NumSlider("Hunt sound volume","halloween_knife_hunt_volume",0,1,2)
        panel:NumSlider("Chase / execution music","halloween_knife_music_volume",0,1,2)
        panel:NumSlider("Downed heartbeat","halloween_knife_heartbeat_volume",0,1,2)
        panel:CheckBox("Victim voices during grabs and executions","halloween_knife_victim_voices")
        panel:Help("Disabling voices mutes pleas, choking and execution voices. Knife impacts and ability effects remain audible.")
    end)
end)
