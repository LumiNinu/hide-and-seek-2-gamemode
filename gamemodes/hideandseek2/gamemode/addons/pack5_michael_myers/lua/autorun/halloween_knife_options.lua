-- Per-player settings for the main SWEP.
if SERVER then
    AddCSLuaFile()
    util.AddNetworkString("HK.Settings")
    local function apply(p,key,voices)
        key=math.floor(tonumber(key) or KEY_F)
        if key<1 or key>255 then key=KEY_F end
        p:SetNW2Int("HK.GrabKey",key)
        p:SetNW2Bool("HK.VictimVoices",voices~=false)
    end
    hook.Add("PlayerInitialSpawn","HalloweenKnife.SettingsDefault",function(p) apply(p,KEY_F,true) end)
    net.Receive("HK.Settings",function(_,p)
        local key=net.ReadUInt(16)
        local voices=net.ReadBool()
        if p:GetNWString("HS2_CharID","")=="Michael_Myers" then voices=false end
        apply(p,key,voices)
    end)
end

if CLIENT then
    local grab=CreateClientConVar("halloween_knife_grab_key",tostring(KEY_F),true,false,"Any keyboard or mouse button")
    local voices=CreateClientConVar("halloween_knife_victim_voices","1",true,false,"Play victim voices during grabs and finishers")
    local function key()
        local value=tonumber(grab:GetString())
        return value and math.floor(value) or KEY_F
    end
    function HalloweenKnifeGrabKeyName(p)
        local name=input.GetKeyName(IsValid(p) and p:GetNW2Int("HK.GrabKey",KEY_F) or KEY_F) or "F"
        return string.upper(name)
    end
    local function send()
        net.Start("HK.Settings");net.WriteUInt(math.Clamp(key(),1,255),16);net.WriteBool(voices:GetBool());net.SendToServer()
    end
    cvars.AddChangeCallback("halloween_knife_grab_key",function(_,_,new)
        local value=tonumber(new)
        if not value or value<1 or value>255 then RunConsoleCommand("halloween_knife_grab_key",tostring(KEY_F)) return end
        send()
    end,"HalloweenKnife.GrabKey")
    cvars.AddChangeCallback("halloween_knife_victim_voices",function() send() end,"HalloweenKnife.VictimVoices")
    hook.Add("InitPostEntity","HalloweenKnife.SettingsInitial",function() timer.Simple(1,send) end)

end
