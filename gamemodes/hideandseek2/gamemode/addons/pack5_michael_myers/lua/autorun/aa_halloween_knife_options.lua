if SERVER then AddCSLuaFile()end
HalloweenKnifeOptions=HalloweenKnifeOptions or {};local O=HalloweenKnifeOptions
local flags=bit.bor(FCVAR_ARCHIVE,FCVAR_REPLICATED)
O.KillFriendlies = CreateConVar("halloween_knife_kill_friendlies", "1", flags,
	"Allow this SWEP to damage and execute friendly NPCs", 0, 1)
O.NoCooldowns=CreateConVar("halloween_knife_no_cooldowns","0",flags,"Disable ability cooldowns",0,1)
O.DamageMode=CreateConVar("halloween_knife_damage_mode","0",flags,"0: fixed hit count, 1: damage",0,1)
O.LightDamage=CreateConVar("halloween_knife_light_damage","35",flags,"Light knife damage",0,5000)
O.HeavyDamage=CreateConVar("halloween_knife_heavy_damage","50",flags,"Heavy knife damage",0,5000)
O.BloodScale=CreateConVar("halloween_knife_blood_scale","1",flags,"Blood amount multiplier",0,5)
O.ChaseGrace=CreateConVar("halloween_knife_chase_grace","4",flags,"Seconds without contact before chase ends",0,30)
O.ChaseAudience=CreateConVar("halloween_knife_chase_audience","0",flags,"0: owner, 1: everyone, 2: radius",0,2)
O.ChaseRadius=CreateConVar("halloween_knife_chase_radius","2500",flags,"Chase music audience radius",128,20000)
O.AllowClipping=CreateConVar("halloween_knife_execution_clipping","0",flags,"Allow execution actors to intersect map walls",0,1)
function HalloweenKnifeCooldownReady(ending)return O.NoCooldowns:GetBool() or (ending or 0)<=CurTime()end
if SERVER then
 local allowed={kill_friendlies={0,1},no_cooldowns={0,1},damage_mode={0,1},light_damage={0,5000},heavy_damage={0,5000},
  blood_scale={0,5},chase_grace={0,30},chase_audience={0,2},chase_radius={128,20000},execution_clipping={0,1}}
 concommand.Add("halloween_knife_server_setting",function(p,_,args)
  if IsValid(p) and not p:IsAdmin()then return end
  local limits=allowed[args[1]];local value=tonumber(args[2]);if not limits or not value or value~=value then return end
  local cv=GetConVar("halloween_knife_"..args[1]);if cv then cv:SetFloat(math.Clamp(value,limits[1],limits[2]))end
 end)
else
 O.HideHealth=CreateClientConVar("halloween_knife_hide_health","0",true,false,"Hide Myers health HUD",0,1)
 O.Reticle=CreateClientConVar("halloween_knife_reticle","0",true,false,"Show knife reticle",0,1)
 O.ChaseMute=CreateClientConVar("halloween_knife_chase_mute","0",true,false,"Mute chase music",0,1)
 O.ChaseVolume=CreateClientConVar("halloween_knife_chase_volume","1",true,false,"Chase music volume multiplier",0,1)
 O.Camera=CreateClientConVar("halloween_knife_execution_camera","1",true,false,"0: first person, 1: third person, 2: cinematic",0,2)
end
