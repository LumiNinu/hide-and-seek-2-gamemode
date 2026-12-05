-- Original Halloween audio, local to the Shape owner; no networked sound reveals them.
if HalloweenKnifeShapeAudioStop then HalloweenKnifeShapeAudioStop()end
local channels,last={},{}
local volumeScale=.4
local previousPhase,lastDash,lastPass=0,0,-100
local ambientAt,clothAt=0,0
local function stopAll()
 for _,v in pairs(channels)do v.patch:Stop()end
 channels={};previousPhase=0;lastDash=0;lastPass=-100;ambientAt=0;clothAt=0
end
HalloweenKnifeShapeAudioStop=stopAll
local function play(slot,prefix,count,volume)
 local p=LocalPlayer();if not IsValid(p)then return end
 local index=math.random(count)
 if count>1 and index==last[prefix]then index=index%count+1 end
 last[prefix]=index
 local path="halloween/"..prefix..index..".wav"
 if channels[slot]then channels[slot].patch:Stop()end
 local patch=CreateSound(p,path);if not patch then return end
 patch:SetSoundLevel(0);patch:PlayEx(volume*volumeScale,100)
 local duration=SoundDuration(path)
 channels[slot]={patch=patch,path=path,finish=CurTime()+duration}
 return duration
end
hook.Add("Think","HalloweenKnife.ShapeAudio",function()
 local p=LocalPlayer();if not IsValid(p)then stopAll();return end
 local w=p:GetActiveWeapon()
 if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(p, TEAM_HS_KILLER)
  or not IsValid(w) or w:GetClass()~="weapon_halloween_knife" then stopAll();return end
 local active=p:GetNW2Bool("HK.Shape",false)
 local phase=active and p:GetNW2Int("HK.ShapePhase",0) or 0
 local now=CurTime()
 for slot,v in pairs(channels)do if now>=v.finish then v.patch:Stop();channels[slot]=nil end end
 if phase~=previousPhase then
  if phase==1 then
   stopAll();lastPass=p:GetNW2Float("HK.ShapePassStart",-100);play("transition","shape_enter",3,.62);play("voice","shape_voice_enter",6,.52)
   ambientAt=now+.25;clothAt=now+.45
  elseif phase==3 then
   if channels.ambient then channels.ambient.patch:FadeOut(.8);channels.ambient.finish=now+.8 end
   if channels.cloth then channels.cloth.patch:FadeOut(.2);channels.cloth.finish=now+.2 end
   play("transition","shape_exit",3,.60);play("voice","shape_voice_exit",3,.5)
  elseif phase==0 then
   -- Allow only the short, natural exit tail; forced cancellation stops everything.
   if previousPhase~=3 then stopAll()else
    for _,slot in ipairs({"ambient","cloth","dash"})do if channels[slot]then channels[slot].patch:Stop();channels[slot]=nil end end
   end
  end
  previousPhase=phase
 end
 if phase==1 or phase==2 then
  if now>=ambientAt then ambientAt=now+(play("ambient","shape_loop",1,.19) or 28)-.04 end
  local fade=HalloweenKnifeShapeFade and HalloweenKnifeShapeFade() or 1
  if channels.ambient then channels.ambient.patch:ChangeVolume(.19*fade*volumeScale,.15)end
 end
 if phase==2 then
  local passage=p:GetNW2Float("HK.ShapePassStart",-100)
  if passage>lastPass then
   lastPass=passage;play("passage_rattle","score/passage_rattle",14,.28);local patch=CreateSound(p,"halloween/score/passage.wav")
   if patch then if channels.passage then channels.passage.patch:Stop()end;patch:SetSoundLevel(0);patch:PlayEx(.45*volumeScale,100);channels.passage={patch=patch,finish=now+SoundDuration("halloween/score/passage.wav")}end
  end
  local dash=p:GetNW2Float("HK.ShapeDashStart",0)
  if dash>lastDash and p:GetNW2Float("HK.ShapeDashEnd")>now then
   lastDash=dash;play("dash","shape_dash",3,.78);clothAt=now+.6
  end
  if p:GetVelocity():Length2DSqr()>144 then
   if now>=clothAt then
    local fast=p:GetNW2Bool("HK.ShapeSprint")
    clothAt=now+(play("cloth",fast and "shape_fast" or "shape_slow",fast and 16 or 15,fast and .32 or .24) or 1)+math.Rand(.05,.18)
   end
  elseif channels.cloth then channels.cloth.patch:FadeOut(.24);channels.cloth.finish=math.min(channels.cloth.finish,now+.24)end
 end
end)
hook.Add("ShutDown","HalloweenKnife.ShapeAudioStop",stopAll)
hook.Add("OnReloaded","HalloweenKnife.ShapeAudioReload",stopAll)
HalloweenKnifeShapeAudioState=function()
 local result={phase=previousPhase,channels={}}
 for k,v in pairs(channels)do result.channels[k]={path=v.path,playing=v.patch:IsPlaying(),volume=v.patch:GetVolume()}end
 return result
end

-- A lightweight black smoke trail for Shape movement and the Shape dash.
-- It uses built-in particles, so it adds no textures or network traffic.
local nextTrail={}
hook.Add("Think","HalloweenKnife.ShapeBlackTrail",function()
 local now=RealTime()
 local p=LocalPlayer()
 do
  if HS2_WH_RoundActive() and HS2_WH_IsRoundPlayer(p, TEAM_HS_KILLER) and p:GetNW2Bool("HK.Shape",false) and not p:GetNoDraw() then
   local dash=p:GetNW2Float("HK.ShapeDashEnd",0)>CurTime()
   local velocity=p:GetVelocity();local moving=velocity:Length2DSqr()>1600
   local interval=dash and .025 or .085
   if moving and (nextTrail[p] or 0)<=now then
    nextTrail[p]=now+interval
    local backwards=velocity:GetNormalized()*-10
    local origin=p:GetPos()+Vector(0,0,30)+backwards
    local emitter=ParticleEmitter(origin)
    if not emitter then return end
    for _=1,(dash and 2 or 1)do
     local particle=emitter:Add("particle/smokesprites_0001",origin+VectorRand()*5)
     if particle then
      particle:SetVelocity(backwards*math.Rand(2,5)+VectorRand()*math.Rand(7,20)+Vector(0,0,12))
      particle:SetDieTime(dash and .55 or .38);particle:SetStartAlpha(dash and 115 or 58);particle:SetEndAlpha(0)
      particle:SetStartSize(dash and 12 or 7);particle:SetEndSize(dash and 38 or 22)
      particle:SetRoll(math.Rand(-180,180));particle:SetRollDelta(math.Rand(-3,3))
      particle:SetColor(5,7,10);particle:SetLighting(false)
     end
    end
    emitter:Finish()
   end
  elseif p~=nil then nextTrail[p]=nil end
 end
end)

local icon=Material("halloween/ui/shape.png","smooth")
local grabIcon=Material("halloween/ui/grab.png","smooth")
local attackIcon=Material("halloween/ui/attack_knife.png","smooth")
local attackBrightness=0
-- Mouse glyphs explicitly highlight the corresponding physical button.
local function drawAttackHint(x,y,right,alpha)
 local ink=Color(255,255,255,alpha)
 surface.SetDrawColor(ink);surface.SetMaterial(attackIcon)
 surface.DrawTexturedRect(x-37,y-16,74,33)
 draw.RoundedBox(5,x-8,y+28,16,23,ink)
 draw.RoundedBox(4,x-6,y+30,12,19,Color(9,9,9,240))
 draw.RoundedBox(2,x+(right and 1 or -6),y+30,5,8,ink)
 draw.SimpleText(right and "RMB" or "LMB","DermaDefaultBold",x,y+62,ink,TEXT_ALIGN_CENTER)
 draw.SimpleText(right and "HEAVY" or "LIGHT","DermaDefault",x,y+77,ink,TEXT_ALIGN_CENTER)
end
local grabBrightness=0
local brightness=0
hook.Add("HUDPaint","HalloweenKnife.ShapeAvailability",function()
    if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()then return end
 if HalloweenKnifeDrawHuntHUD then return end
 local p=LocalPlayer();if not IsValid(p) or not p:Alive()then return end
 local w=p:GetActiveWeapon();if not IsValid(w) or w:GetClass()~="weapon_halloween_knife" then return end
 local active=p:GetNW2Bool("HK.Shape",false)
 local ready=HalloweenKnifeShapeReady and HalloweenKnifeShapeReady(p)
 local exiting=active and p:GetNW2Int("HK.ShapePhase")==2 and (not HalloweenKnifeHunt or HalloweenKnifeHunt.CanShape(p))
 brightness=Lerp(1-math.exp(-10*RealFrameTime()),brightness,(ready or exiting) and 1 or .3)
 local x,y=ScrW()-83,ScrH()-133;local radius=29
 draw.NoTexture();surface.SetDrawColor(5,5,5,220)
 surface.DrawPoly({{x=x,y=y-radius},{x=x+radius,y=y},{x=x,y=y+radius},{x=x-radius,y=y}})
 local c=Color(255,255,255,255*brightness)
 surface.SetDrawColor(c)
 surface.SetMaterial(icon);surface.DrawTexturedRect(x-23,y-23,46,46)
 draw.RoundedBox(3,x-10,y+33,20,19,Color(9,9,9,220))
 draw.SimpleText(HalloweenKnifeShapeKeyName and HalloweenKnifeShapeKeyName() or "Q","DermaDefaultBold",x,y+42,color_white,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
 local attackAvailable=not active and not IsValid(p:GetNW2Entity("HK.ActionWeapon"))
 attackBrightness=Lerp(1-math.exp(-10*RealFrameTime()),attackBrightness,attackAvailable and 1 or .3)
 drawAttackHint(x-252,y-19,false,255*attackBrightness)
 drawAttackHint(x-168,y-19,true,255*attackBrightness)
 local gx=x-84
 local grabbing=IsValid(w:GetNW2Entity("HK.Target"))
 local available=not active and (grabbing or (w.CanBeginAttack and w:CanBeginAttack() and w:GetSwingFinished()<=CurTime()))
 grabBrightness=Lerp(1-math.exp(-10*RealFrameTime()),grabBrightness,available and 1 or .3)
 draw.NoTexture();surface.SetDrawColor(5,5,5,220)
 surface.DrawPoly({{x=gx,y=y-radius},{x=gx+radius,y=y},{x=gx,y=y+radius},{x=gx-radius,y=y}})
 surface.SetDrawColor(255,255,255,255*grabBrightness)
 surface.SetMaterial(grabIcon);surface.DrawTexturedRect(gx-23,y-23,46,46)
 draw.RoundedBox(3,gx-10,y+33,20,19,Color(9,9,9,220))
 draw.SimpleText(HalloweenKnifeGrabKeyName and HalloweenKnifeGrabKeyName(p) or "F","DermaDefaultBold",gx,y+42,color_white,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
 draw.SimpleText(grabbing and "RELEASE" or "GRAB","DermaDefault",gx,y+58,color_white,TEXT_ALIGN_CENTER)
 local cooldown=HalloweenKnifeOptions.NoCooldowns:GetBool() and 0 or math.max(0,p:GetNW2Float("HK.ShapeNext")-CurTime())
 draw.SimpleText(active and "SHAPE" or (cooldown>0 and string.format("%.1f s",cooldown) or (ready and "READY" or "SHAPE")),"DermaDefault",x,y+58,color_white,TEXT_ALIGN_CENTER)
end)
