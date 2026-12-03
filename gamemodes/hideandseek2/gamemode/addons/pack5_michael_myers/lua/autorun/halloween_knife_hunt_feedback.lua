-- Each cue is decoded from the identically named Halloween Wwise event.
-- Playback is local, never an entity broadcast that reveals a hidden killer.
if SERVER then AddCSLuaFile()end
local cues={
 sense_enter={1,.40,"sense"},sense_exit={1,.36,"sense"},
 pulse={4,.40,"ability"},pulse_victim={3,.32,"victim"},reality={2,.34,"ability"},blackout={2,.38,"ability"},
 stalk_start={3,.32,"stalking"},stalk_end={3,.25,"stalking"},
 stalk_tier1={1,.50,"tier"},stalk_tier2={1,.50,"tier"},stalk_tier3={1,.50,"tier"},
 critical_pop={3,.42,"critical"},critical_stress={1,.19,"focus"},
 blood_small={1,.20,"blood"},blood_up={1,.26,"blood"},blood_down={1,.26,"blood"},blood_tier={1,.42,"blood"},
 ability_ready={1,.25,"ready"},ability_cooldown={1,.28,"error"},shape_light={1,.35,"error"},shape_sight={1,.35,"error"},
 qte_start={3,.33,"qte"},qte_good={1,.38,"qte_input"},qte_miss={1,.38,"qte_input"},
 qte_success={1,.36,"qte"},qte_fail={1,.34,"qte"}
}
if SERVER then
    util.AddNetworkString("HK.HuntFeedback")
    for name,def in pairs(cues)do
        for i=1,def[1]do resource.AddFile("sound/halloween/hunt/"..name.."_"..i..".wav")end
    end
    for _,path in ipairs(file.Find("materials/halloween/ui/hunt/*.png","GAME"))do resource.AddFile("materials/halloween/ui/hunt/"..path)end
    function HalloweenKnifeHunt.Feedback(p,name)
        if not IsValid(p) or not p:IsPlayer() or not cues[name]then return end
        p.HKFeedbackNext=p.HKFeedbackNext or {}
        if (p.HKFeedbackNext[name] or 0)>CurTime()then return end
        p.HKFeedbackNext[name]=CurTime()+(name=="blood_small" and 2 or name=="ability_cooldown" and .7 or .1)
        net.Start("HK.HuntFeedback");net.WriteString(name);net.Send(p)
    end
    return
end
if HalloweenKnifeHuntAudioStop then HalloweenKnifeHuntAudioStop()end
local volume=CreateClientConVar("halloween_knife_hunt_volume","0.7",true,false,"Hunt feedback volume",0,1)
local channels,last={},{}
local function stop(slot)
    if channels[slot]then channels[slot].patch:Stop();channels[slot]=nil end
end
function HalloweenKnifeHuntAudioStop()
    for slot in pairs(channels)do stop(slot)end
end
function HalloweenKnifeHuntPlayCue(name)
    local def=cues[name];local p=LocalPlayer()
    if not def or not IsValid(p) or not p:Alive() or volume:GetFloat()<=0 then return end
    local index=math.random(def[1]);if def[1]>1 and last[name]==index then index=index%def[1]+1 end;last[name]=index
    local path="halloween/hunt/"..name.."_"..index..".wav";local slot=def[3]
    stop(slot)
    local patch=CreateSound(p,path);if not patch then return end
    patch:SetSoundLevel(0);patch:PlayEx(def[2]*volume:GetFloat(),100)
    channels[slot]={patch=patch,ending=CurTime()+SoundDuration(path),base=def[2]}
end
net.Receive("HK.HuntFeedback",function()
    local name=net.ReadString();HalloweenKnifeHuntPlayCue(name)
    local H=HalloweenKnifeHunt
    local messages={ability_cooldown="ABILITY ON COOLDOWN",shape_sight=LocalPlayer():GetNW2String("HK.ShapeReason","YOU ARE WATCHED"),shape_light="FIND DARKNESS"}
    if H and messages[name]then H.Warning=messages[name];H.WarningUntil=CurTime()+2.5 end
end)
local sensing=false;local target;local targetAt=0;local focusAt=0;local cooldowns={};local wasEquipped=false
hook.Add("Think","HalloweenKnife.HuntAudio",function()
    local p=LocalPlayer();local H=HalloweenKnifeHunt
    if not IsValid(p) or not p:Alive()then HalloweenKnifeHuntAudioStop();sensing=false;wasEquipped=false;return end
    local equipped=H and H.Weapon(p)
    if wasEquipped and not equipped then HalloweenKnifeHuntAudioStop();cooldowns={};target=nil;sensing=false end
    wasEquipped=not not equipped
    for slot,c in pairs(channels)do
        if CurTime()>=c.ending then stop(slot)else c.patch:ChangeVolume(c.base*volume:GetFloat(),.1)end
    end
    if not equipped then return end
    local sense=p:GetNW2Bool("HK.Sense",false)
    if sense~=sensing then
        HalloweenKnifeHuntPlayCue(sense and "sense_enter" or "sense_exit")
        sensing=sense;target=nil;stop("focus");stop("stalking")
    end
    local current=p:GetNW2Entity("HK.StalkTarget")
    if sense and current~=target and CurTime()>targetAt then
        if IsValid(current)then HalloweenKnifeHuntPlayCue("stalk_start")
        elseif IsValid(target)then HalloweenKnifeHuntPlayCue("stalk_end")end
        target=current;targetAt=CurTime()+.8
    end
    if sense and p:GetNW2Float("HK.CriticalProgress",0)>.05 then
        if CurTime()>=focusAt then HalloweenKnifeHuntPlayCue("critical_stress");focusAt=CurTime()+2 end
    else stop("focus");focusAt=0 end
    for _,def in ipairs(H.Abilities)do
        local ending=p:GetNW2Float("HK.CD."..def.id,0)
        if cooldowns[def.id] and cooldowns[def.id]>CurTime()-.25 and cooldowns[def.id]<=CurTime()then
            HalloweenKnifeHuntPlayCue("ability_ready");cooldowns[def.id]=nil
        elseif ending>CurTime()then cooldowns[def.id]=ending end
    end
end)
hook.Add("ShutDown","HalloweenKnife.HuntAudioStop",HalloweenKnifeHuntAudioStop)
