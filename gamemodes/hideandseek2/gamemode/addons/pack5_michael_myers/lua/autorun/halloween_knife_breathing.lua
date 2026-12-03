if SERVER then AddCSLuaFile() return end
local voices={}
local function stop(p)
 local v=voices[p];if v then if v.patch then v.patch:Stop()end;voices[p]=nil end
end
hook.Add("Think","HalloweenKnife.Breathing",function()
 for p in pairs(voices)do
  local w=IsValid(p) and p:GetActiveWeapon()
  if not IsValid(p) or not p:Alive() or not IsValid(w) or w:GetClass()~="weapon_halloween_knife" or (p:GetNW2Bool("HK.Shape",false) and p~=LocalPlayer()) then stop(p)end
 end
 if not HalloweenKnifeBreaths then return end
 for _,p in ipairs(player.GetAll())do
  local w=p:GetActiveWeapon()
  if p:Alive() and IsValid(w) and w:GetClass()=="weapon_halloween_knife" and not (p:GetNW2Bool("HK.Shape",false) and p~=LocalPlayer()) then
   local v=voices[p]
   if not v then v={next=CurTime()+math.Rand(.05,.35),phase="in",last={}};voices[p]=v end
   if CurTime()>=v.next then
    local bank=HalloweenKnifeBreaths[v.phase];local index=math.random(#bank)
    if index==v.last[v.phase] then index=index%#bank+1 end
    local clip=bank[index];v.last[v.phase]=index
    if v.patch then v.patch:Stop()end
    v.patch=CreateSound(p,clip.sound);v.patch:SetSoundLevel(p==LocalPlayer() and 55 or 68)
    local active=p:GetVelocity():Length2D()>65;local pitch=math.random(97,103)
    v.patch:PlayEx((p==LocalPlayer() and .27 or .48)*math.Rand(.88,1.12),pitch)
    v.next=CurTime()+clip.duration*100/pitch+(v.phase=="in" and math.Rand(.12,.42) or math.Rand(active and .25 or .55,active and .6 or 1.25))
    v.current=clip.sound;v.phase=v.phase=="in" and "out" or "in"
   end
  end
 end
end)
hook.Add("ShutDown","HalloweenKnife.StopBreathing",function()for p in pairs(voices)do stop(p)end end)
hook.Add("HalloweenKnifeStopped","HalloweenKnife.StopBreathingHolster",stop)
HalloweenKnifeBreathingActive=function(p)return voices[p]~=nil end
HalloweenKnifeBreathingState=function(p)return voices[p]end
