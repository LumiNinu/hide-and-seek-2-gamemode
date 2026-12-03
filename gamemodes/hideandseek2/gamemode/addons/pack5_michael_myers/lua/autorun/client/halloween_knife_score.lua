-- Local cinematic mix using original game recordings. Author: crei.k
local volume=CreateClientConVar("halloween_knife_music_volume","0.35",true,false,"Chase and execution music",0,1)
local heartVolume=CreateClientConVar("halloween_knife_heartbeat_volume","0.5",true,false,"Downed heartbeat",0,1)
local failedUntil={};local slots={};local wasDown=false;local beatAt=0;local pulseAt=-10;local redness=0
local musicState,stateAt,nextMusic,lastExecutionStart=nil,0,0,nil
local bags,lastPick={},{}
local atmosphereAt={ambient=0,stalk=0};local stalkTailUntil=0;local lastRiseStart,lastDownStart=nil,nil
local counts={chase=6,execution=3,ambient=3,stalk=3,rise=2,downmusic=1}
local function pick(kind)
 local count=counts[kind] or 1
 local bag=bags[kind]
 if not bag or #bag==0 then bag={};for i=1,count do bag[#bag+1]=i end;bags[kind]=bag end
 local candidates={};for i,v in ipairs(bag)do if v~=lastPick[kind]then candidates[#candidates+1]=i end end
 local index=#candidates>0 and candidates[math.random(#candidates)] or 1
 local value=table.remove(bag,index);lastPick[kind]=value
 return kind..value
end
local gradients={Material("vgui/gradient-l"),Material("vgui/gradient-r"),Material("vgui/gradient-u"),Material("vgui/gradient-d")}
local function stopAll()
 for _,s in pairs(slots)do s.cancel=true;if IsValid(s.channel)then s.channel:Stop()end end
 slots={};musicState=nil;stateAt=0;nextMusic=0;lastExecutionStart=nil;wasDown=false;beatAt=0;pulseAt=-10;redness=0;atmosphereAt={ambient=0,stalk=0};stalkTailUntil=0;lastRiseStart=nil;lastDownStart=nil
end
local function play(key,loop,recording)
 if slots[key] or CurTime()<(failedUntil[key] or 0)then return end
 local s={gain=0,pending=true,loop=loop};slots[key]=s
 sound.PlayFile("sound/halloween/score/"..(recording or key)..".wav","noplay",function(channel)
  s.pending=false
  if s.cancel or slots[key]~=s then if IsValid(channel)then channel:Stop()end;return end
  if not IsValid(channel)then slots[key]=nil;failedUntil[key]=CurTime()+5;return end
  s.channel=channel;channel:EnableLooping(loop);channel:SetVolume(0);channel:Play()
 end)
end
hook.Add("Think","HalloweenKnife.Score",function()
 local p=LocalPlayer();if not IsValid(p)then stopAll();return end
 local isMyers=p:GetNWString("HS2_CharID","")=="Michael_Myers"
 local musicVolume=isMyers and 0 or volume:GetFloat()
 local alive=p:Alive();local reaction=alive and p:GetNW2Int("HK.MyersReaction",0) or 0
 local down=reaction>=2 and reaction<=4
 local phase=p:GetNW2Int("HK.Phase",0)
 local weapon=p:GetActiveWeapon()
 local equipped=alive and IsValid(weapon) and weapon:GetClass()=="weapon_halloween_knife"
 local participant=equipped or (p:GetNW2Bool("HK.Victim",false) and IsValid(p:GetNW2Entity("HK.ActionWeapon")))
 local execution=alive and not down and participant and ((phase==2 or phase==3) or (equipped and p:GetNW2Float("HK.KillMusicUntil",0)>CurTime()))
 local chase=alive and not down and not execution and not p:GetNW2Bool("HK.Shape",false)
    and HalloweenKnifeChaseActive==true and not HalloweenKnifeOptions.ChaseMute:GetBool()
    and p:GetNWString("HS2_CharID","")~="Michael_Myers"
 local shape=equipped and p:GetNW2Bool("HK.Shape",false)
 local sensing=equipped and p:GetNW2Bool("HK.Sense",false)
 local calm=equipped and not down and phase==0 and not shape and not sensing and not chase
    and p:GetNW2Float("HK.NearVisibleUntil",0)<=CurTime()
 local desired=execution and "execution" or (chase and "chase" or (sensing and "stalk" or ((calm or shape) and "ambient" or nil)))
 if down then desired=nil end
 if desired~=musicState then
  local previous=musicState;musicState=desired;stateAt=CurTime()
  if previous=="stalk" and equipped and not down and not execution then stalkTailUntil=CurTime()+1.2 end
  if desired=="stalk" then stalkTailUntil=0 end
  if atmosphereAt[desired or ""] then atmosphereAt[desired]=0 end
  if desired=="chase"then nextMusic=CurTime()end
 end
 local want={chase=0,execution=0}
 local executionStart
 -- One non-looping music cue per execution. Chase uses a shuffled pool with pauses.
 if musicVolume>0 and musicState=="execution" then
  executionStart=(phase==2 or phase==3) and p:GetNW2Float("HK.Start",0) or p:GetNW2Float("HK.KillMusicUntil",0)
  if lastExecutionStart~=executionStart then
   if slots.execution then slots.execution.cancel=true;if IsValid(slots.execution.channel)then slots.execution.channel:Stop()end;slots.execution=nil end
   lastExecutionStart=executionStart;play("execution",false,pick("execution"))
  end
  want.execution=musicVolume
 elseif musicVolume>0 and musicState=="chase"then
  if not slots.chase and CurTime()>=nextMusic then play("chase",false,pick("chase"))end
  want.chase=musicVolume*HalloweenKnifeOptions.ChaseVolume:GetFloat()
 end
 if musicVolume>0 and (musicState=="ambient" or musicState=="stalk") and CurTime()-stateAt>=(musicState=="stalk" and .35 or 2) then
  local kind=musicState
  if not slots[kind] and CurTime()>=(atmosphereAt[kind] or 0) then play(kind,false,pick(kind))end
  want[kind]=musicVolume*(kind=="ambient" and (shape and .28 or .48) or .65)
 end
 -- Keep the current phrase briefly after leaving Stalk, then fade it out.
 -- Re-entering reuses its playing channel instead of restarting the recording.
 if equipped and not down and not execution and not sensing and CurTime()<stalkTailUntil and slots.stalk then
  want.stalk=musicVolume*.65
 end
 if not equipped or down or execution then stalkTailUntil=0 end
 local reactionStart=p:GetNW2Float("HK.MyersReactionStart",0)
 if equipped and down and reaction==2 and lastDownStart~=reactionStart then
  lastDownStart=reactionStart;if musicVolume>0 then play("downmusic",false,pick("downmusic"))end
 end
 if equipped and reaction==4 and lastRiseStart~=reactionStart then
  lastRiseStart=reactionStart;if musicVolume>0 then play("rise",false,pick("rise"))end
 end
 want.downmusic=down and reaction~=4 and musicVolume*.7 or 0
 want.rise=reaction==4 and musicVolume*.7 or 0
 if down and not wasDown and heartVolume:GetFloat()>0 then play("downed",false);beatAt=CurTime()+.35 end
 if down and CurTime()>=beatAt then
  beatAt=CurTime()+.86;pulseAt=CurTime()
  if heartVolume:GetFloat()>0 and not slots.heartbeat then play("heartbeat",false)end
 end
 if not execution then lastExecutionStart=nil end
 wasDown=down
 want.heartbeat=down and heartVolume:GetFloat() or 0
 want.downed=down and heartVolume:GetFloat() or 0
 for key,s in pairs(slots)do
  local target=want[key] or 0
  if counts[key] then
   if s.target~=target then
    s.target=target;s.fadeFrom=s.gain;s.fadeAt=CurTime();s.fadeDuration=target>s.gain and .9 or 1.8
   end
   local t=math.Clamp((CurTime()-s.fadeAt)/s.fadeDuration,0,1)
   s.gain=Lerp(t*t*(3-2*t),s.fadeFrom,target)
  else
   s.gain=math.Approach(s.gain,target,FrameTime()*(target>s.gain and 2.5 or .8))
  end
  if IsValid(s.channel)then
   s.channel:SetVolume(s.gain)
   if (target==0 and s.gain<=0) or (not s.loop and s.channel:GetState()==GMOD_CHANNEL_STOPPED)then s.channel:Stop();slots[key]=nil;if key=="chase"then nextMusic=CurTime() elseif key=="ambient" or key=="stalk"then atmosphereAt[key]=CurTime()+4+math.random()*5 end end
  elseif not s.pending then slots[key]=nil end
 end
 redness=math.Approach(redness,down and 1 or 0,FrameTime()*2)
end)
hook.Add("HUDPaintBackground","HalloweenKnife.DownedRedPulse",function()
 if redness<=0 then return end
 local t=CurTime()-pulseAt
 local beat=math.exp(-t*12)+.45*math.exp(-math.abs(t-.19)*22)
 local alpha=redness*(19+23*beat);local w,h=ScrW(),ScrH()
 surface.SetDrawColor(95,0,0,redness*5);surface.DrawRect(0,0,w,h)
 surface.SetDrawColor(160,0,0,alpha)
 surface.SetMaterial(gradients[1]);surface.DrawTexturedRect(0,0,w*.23,h)
 surface.SetMaterial(gradients[2]);surface.DrawTexturedRect(w*.77,0,w*.23,h)
 surface.SetMaterial(gradients[3]);surface.DrawTexturedRect(0,0,w,h*.22)
 surface.SetMaterial(gradients[4]);surface.DrawTexturedRect(0,h*.78,w,h*.22)
end)
hook.Add("ShutDown","HalloweenKnife.ScoreStop",stopAll)
hook.Add("PreCleanupMap","HalloweenKnife.ScoreStop",stopAll)
