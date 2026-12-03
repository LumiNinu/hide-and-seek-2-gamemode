if SERVER then AddCSLuaFile() end
HalloweenKnifeVictimAudio={
 pleas={{sound="held_plea1",duration=1.18},{sound="held_plea2",duration=1.9733},{sound="held_plea3",duration=3.232},{sound="held_plea4",duration=2.1248}},
 chokes={{sound="held_choke1",duration=7.8281},{sound="held_choke2",duration=11.9178},{sound="held_choke3",duration=13.0749},{sound="held_choke4",duration=13.7449}},

}
local executionScenes={
 [4]={
  {
   {t=0.5,sound="executions/knife_attack_1_1",victim=false},
   {t=0.5333333333333333,sound="executions/knife_stab_torso_2_1",victim=true},
   {t=0.7666666666666667,sound="executions/execution_struggle_667",victim=true},
   {t=1.0666666666666667,sound="executions/hatchet_gore_1",victim=true},
   {t=5.4,sound="executions/knife_pull_out_1_1",victim=true},
   {t=5.566666666666666,sound="executions/execution_death_381",victim=true},
   {t=6.833333333333333,sound="environment/hatchet_knees_human_1",victim=true},
   {t=8.2,sound="environment/fireplace_bodyfall_1",victim=true},
  },
  {
   {t=1.3333333333333333,sound="executions/knife_attack_1_1",victim=false},
   {t=1.4,sound="environment/knife_stab_head_1",victim=true},
   {t=1.4333333333333333,sound="executions/execution_struggle_667",victim=true},
   {t=1.4666666666666666,sound="environment/impale_2_grab_throw_1",victim=true},
   {t=1.6666666666666667,sound="executions/hatchet_gore_1",victim=true},
   {t=8.466666666666667,sound="environment/knife_pull_out_1",victim=true},
   {t=8.5,sound="executions/execution_death_381",victim=true},
   {t=9.266666666666667,sound="executions/knife_bl_bodyfall_1",victim=true},
  },
 },
 [1]={
  {
   {t=0.03333333333333333,voice=true,male={"executions/execution_struggle_667"},female={"executions/execution_struggle_666"},victim=true},
   {t=0.9,sound="executions/knife_throat_slice_1",victim=true},
   {t=1.5666666666666667,sound="executions/knife_slash_torso_2_1",victim=true},
   {t=1.8,sound="executions/knife_throat_gargle_1",vocalEffect=true,victim=true},
   {t=1.8333333333333333,voice=true,male={"executions/execution_death_381"},female={"executions/execution_death_380"},victim=true},
   {t=2.966666666666667,sound="executions/knife_knees_human_1",victim=true},
   {t=4.766666666666667,sound="executions/knife_bodyfall_1",victim=true},
  },
  {
   {t=0.03333333333333333,voice=true,male={"executions/execution_struggle_255"},female={"executions/execution_struggle_254"},victim=true},
   {t=0.6666666666666666,sound="executions/knife_attack_1_1",victim=false},
   {t=0.8333333333333334,sound="executions/knife_stab_torso_1_1",victim=true},
   {t=3.433333333333333,sound="executions/knife_pull_out_1_1",victim=true},
   {t=4.4,sound="executions/knife_attack_2_1",victim=false},
   {t=4.466666666666667,sound="executions/knife_stab_torso_2_1",victim=true},
   {t=7.4,sound="executions/knife_pull_out_2_1",victim=true},
   {t=8.133333333333333,sound="executions/knife_attack_3_1",victim=false},
   {t=8.2,sound="executions/knife_stab_head_1",victim=true},
   {t=8.233333333333333,voice=true,male={"executions/execution_death_262"},female={"executions/execution_death_261"},victim=true},
   {t=11.833333333333334,sound="executions/knife_pull_out_1",victim=true},
   {t=12.466666666666667,sound="executions/knife_bodyfall_1",victim=true},
  },
 },
 [2]={
  {
   {t=0.6333333333333333,sound="executions/unarmed_stealth_body_grab_1",victim=true},
   {t=0.7333333333333333,voice=true,male={"executions/execution_struggle_596","executions/execution_struggle_597"},female={"executions/execution_struggle_594"},victim=true},
   {t=2.533333333333333,sound="executions/unarmed_spine_crush_1",victim=true},
   {t=7.166666666666667,voice=true,male={"executions/execution_death_516","executions/execution_death_517","executions/execution_death_518","executions/execution_death_519"},female={"executions/execution_death_512","executions/execution_death_513","executions/execution_death_514","executions/execution_death_515"},victim=true},
   {t=12.033333333333333,sound="executions/axe_bodyfall_1",victim=true},
  },
  {
   {t=0.03333333333333333,sound="executions/unarmed_body_moves_1",victim=true},
   {t=0.03333333333333333,sound="executions/unarmed_neck_hands_1",victim=false},
   {t=0.3,voice=true,male={"executions/execution_struggle_596","executions/execution_struggle_597"},female={"executions/execution_struggle_594"},victim=true},
   {t=9.0,voice=true,male={"executions/execution_death_188","executions/execution_death_189","executions/execution_death_190","executions/execution_death_191"},female={"executions/execution_death_184","executions/execution_death_185","executions/execution_death_186","executions/execution_death_187"},victim=true},
   {t=13.7,sound="executions/axe_bodyfall_1",victim=true},
  },
  {
   {t=0.03333333333333333,sound="executions/unarmed_stealth_body_moves_1",victim=true},
   {t=0.23333333333333334,voice=true,male={"executions/execution_struggle_596","executions/execution_struggle_597"},female={"executions/execution_struggle_594"},victim=true},
   {t=3.7333333333333334,sound="executions/unarmed_neck_break_1",victim=true},
   {t=3.8,voice=true,male={"executions/execution_death_17"},female={"executions/execution_death_16"},victim=true},
   {t=7.8,sound="executions/hatchet_knees_human_1",victim=true},
   {t=9.2,sound="executions/axe_bodyfall_1",victim=true},
  },
  {
   {t=0.16666666666666666,sound="executions/unarmed_stealth_body_grab_1",victim=true},
   {t=0.7333333333333333,voice=true,male={"executions/execution_struggle_596","executions/execution_struggle_597"},female={"executions/execution_struggle_594"},victim=true},
   {t=1.2333333333333334,sound="executions/unarmed_stealth_hands_1",victim=true},
   {t=3.2666666666666666,sound="executions/unarmed_stealth_spine_crush_1",victim=true},
   {t=8.133333333333333,voice=true,male={"executions/execution_death_188","executions/execution_death_189","executions/execution_death_190","executions/execution_death_191"},female={"executions/execution_death_184","executions/execution_death_185","executions/execution_death_186","executions/execution_death_187"},victim=true},
   {t=11.8,sound="executions/knife_bodyfall_1",victim=true},
  },
 },
 [3]={
  {
   {t=0.03333333333333333,voice=true,male={"executions/execution_struggle_684"},female={"executions/execution_struggle_683"},victim=true},
   {t=0.5,sound="executions/knife_attack_1_1",victim=false},
   {t=0.7,sound="executions/knife_stab_torso_1_1",victim=true},
   {t=1.7666666666666666,sound="executions/knife_pull_out_1",victim=true},
   {t=6.433333333333334,sound="executions/knife_kick_1",victim=false},
   {t=6.7,sound="executions/knife_knees_human_1",victim=true},
   {t=11.1,voice=true,male={"executions/execution_death_262"},female={"executions/execution_death_261"},victim=true},
   {t=11.133333333333333,sound="executions/knife_attack_2_1",victim=false},
   {t=11.166666666666666,sound="executions/knife_stab_torso_2_1",victim=true},
   {t=14.833333333333334,sound="executions/knife_pull_out_1_1",victim=true},
   {t=15.9,sound="executions/knife_bodyfall_1",victim=true},
  },
  {
   {t=0.03333333333333333,voice=true,male={"executions/execution_struggle_204"},female={"executions/execution_struggle_203"},victim=true},
   {t=0.8,sound="executions/knife_attack_1_1",victim=false},
   {t=0.8333333333333334,sound="executions/knife_slash_torso_1_1",victim=true},
   {t=2.3666666666666667,sound="executions/knife_attack_2_1",victim=false},
   {t=2.466666666666667,sound="executions/knife_slash_torso_2_1",victim=true},
   {t=2.8333333333333335,sound="executions/knife_knees_human_1",victim=true},
   {t=3.7666666666666666,sound="executions/knife_attack_3_1",victim=false},
   {t=3.933333333333333,sound="executions/knife_slash_head_1",victim=true},
   {t=4.5,sound="executions/knife_bodyfall_1",victim=true},
   {t=9.266666666666667,sound="executions/knife_attack_1_1",victim=false},
   {t=9.333333333333334,sound="executions/knife_stab_head_1",victim=true},
   {t=9.433333333333334,voice=true,male={"executions/execution_death_34"},female={"executions/execution_death_33"},victim=true},
   {t=10.9,sound="executions/knife_pull_out_1",victim=true},
  },
  {
   {t=0.16666666666666666,voice=true,male={"executions/execution_struggle_1057"},female={"executions/execution_struggle_1056"},victim=true},
   {t=0.6,sound="executions/knife_attack_1_1",victim=false},
   {t=0.6666666666666666,sound="executions/knife_slash_torso_1_1",victim=true},
   {t=2.0,sound="executions/knife_attack_2_1",victim=false},
   {t=2.066666666666667,sound="executions/knife_slash_torso_2_1",victim=true},
   {t=3.3666666666666667,sound="executions/knife_attack_3_1",victim=false,weapon=true},
   {t=3.433333333333333,sound="executions/knife_slash_head_1",victim=true},
   {t=4.466666666666667,sound="executions/knife_bl_grab_1",victim=false},
   {t=5.4,sound="executions/knife_attack_1_1",victim=false},
   {t=5.466666666666667,sound="executions/knife_stab_torso_2_1",victim=true},
   {t=5.666666666666667,voice=true,male={"executions/execution_death_245"},female={"executions/execution_death_244"},victim=true},
   {t=8.366666666666667,sound="executions/knife_grab_throw_1",victim=false},
   {t=9.0,sound="executions/knife_pull_out_1",victim=true},
   {t=9.533333333333333,sound="executions/knife_bl_bodyfall_1",victim=true},
  },
 },
}

HalloweenKnifeVictimAudio.executionScenes=executionScenes
if CLIENT then return end
for _,name in ipairs(file.Find("sound/halloween/executions/*.wav","GAME"))do resource.AddFile("sound/halloween/executions/"..name)end
local V=HalloweenKnifeVictimAudio
function V.Stop(s)
 if s.voicePath and IsValid(s.v)then HalloweenKnifePlaySound(s.v,s.voicePath,76,100,1,CHAN_VOICE,true)end
 s.voicePath=nil
end
function V.Play(s,name,duration)
 V.Stop(s)
 if not s.p:GetNW2Bool("HK.VictimVoices",true)then return end
 s.voicePath="halloween/"..name..".wav"
 HalloweenKnifePlaySound(s.v,s.voicePath,78,100,.85,CHAN_VOICE)
 s.voiceUntil=CurTime()+(duration or SoundDuration(s.voicePath))
end
function V.Hold(s)
 if not s.p:GetNW2Bool("HK.VictimVoices",true)then V.Stop(s);return end
 if CurTime()<(s.nextVoice or 0)then return end
 local pool=s.chokeNext and V.chokes or V.pleas
 local index=math.random(1,#pool)
 if index==s.lastVoiceIndex then index=index%#pool+1 end
 s.lastVoiceIndex=index
 local clip=pool[index]
 V.Play(s,clip.sound,clip.duration)
 s.nextVoice=CurTime()+clip.duration+(s.chokeNext and .7 or .25)
 s.chokeNext=not s.chokeNext
end
function V.Cues(choice,variant,duration,victim,sceneName)
 local rows={};local model=IsValid(victim) and string.lower(victim:GetModel() or "") or ""
 local female=string.find(model,"female",1,true) or string.find(model,"alyx",1,true) or string.find(model,"mossman",1,true)
 local variants=choice==5 and (HalloweenKnifeDownedAudio or {}) or (executionScenes[choice] or {});local scene=(sceneName and HalloweenKnifeArsenal and HalloweenKnifeArsenal.Sounds and HalloweenKnifeArsenal.Sounds[sceneName]) or variants[variant or 1] or {}
 for i,cue in ipairs(scene)do
  local c={};for k,v in pairs(cue)do c[k]=v end
  if c.voice then
   local pool=female and c.female or c.male
   c.sound=pool[#pool==1 and 1 or math.random(1,#pool)]
  end
  rows[i]=c
 end
 return rows
end

