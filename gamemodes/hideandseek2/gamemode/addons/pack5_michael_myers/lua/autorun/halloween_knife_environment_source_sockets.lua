if SERVER then AddCSLuaFile()end
HalloweenKnifeEnvironment=HalloweenKnifeEnvironment or {}
HalloweenKnifeEnvironment.SourceSockets={}
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_k_sck_env_counterobjectsheavy_register.lua")else include("halloween_environment/socket_hke_k_sck_env_counterobjectsheavy_register.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_k_sck_env_campfire_01.lua")else include("halloween_environment/socket_hke_k_sck_env_campfire_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_h_sck_env_campfire_01.lua")else include("halloween_environment/socket_hke_h_sck_env_campfire_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_k_sck_flamingo_01.lua")else include("halloween_environment/socket_hke_k_sck_flamingo_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_k_sck_window_01.lua")else include("halloween_environment/socket_hke_k_sck_window_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_h_sck_window_01.lua")else include("halloween_environment/socket_hke_h_sck_window_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_k_sck_env_bigrock_01.lua")else include("halloween_environment/socket_hke_k_sck_env_bigrock_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_k_sck_umbrella_01.lua")else include("halloween_environment/socket_hke_k_sck_umbrella_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_k_sck_env_toolbox_01.lua")else include("halloween_environment/socket_hke_k_sck_env_toolbox_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_h_sck_env_toolbox_01.lua")else include("halloween_environment/socket_hke_h_sck_env_toolbox_01.lua")end
if SERVER then AddCSLuaFile("halloween_environment/socket_hke_k_sck_env_counterobjectsheavy_01.lua")else include("halloween_environment/socket_hke_k_sck_env_counterobjectsheavy_01.lua")end
if SERVER then return end
local E=HalloweenKnifeEnvironment
local function frame(row)
 local m=Matrix();m:SetTranslation(Vector(row[1],row[2],row[3]))
 for r=1,3 do for c=1,3 do m:SetField(r,c,row[3+(r-1)*3+c])end end
 return m
end
local function sample(all,track,time,absolute)
 local rows=absolute and track.absolute or track.frames
 if not rows or #rows==0 then return end
 local f=math.Clamp(time/all.duration,0,1)*(#rows-1)+1;local i=math.floor(f)
 local a,b=frame(rows[i]),frame(rows[math.min(i+1,#rows)])
 local delta=Matrix();delta:SetTranslation(LerpVector(f-i,a:GetTranslation(),b:GetTranslation()));delta:SetAngles(LerpAngle(f-i,a:GetAngles(),b:GetAngles()))
 return delta
end
function E.NativeSocket(node,def,role,socket,time)
 local all=E.SourceSockets[role=="Human" and def.victim or def.killer]
 local track=all and all.sockets[string.lower(socket or "")];if not track then return end
 local delta=sample(all,track,time,true);if not delta then return end
 local origin,yaw=E.SceneFrame(node,def.id)
 local root=Matrix();root:SetTranslation(origin+Vector(0,0,def.sceneLift or 0));root:SetAngles(Angle(0,yaw,0))
 local actor=root*E.TrackMatrix(def.tracks and def.tracks[role],time)
 actor:Rotate(Angle(0,90,0));return actor*delta
end
function E.AuthoredSocket(actor,socket,output)
 local action=HalloweenKnifeAction and HalloweenKnifeAction(actor)
 local all=action and E.SourceSockets[action.sequence];local track=all and all.sockets[socket]
 if not track then return end
 local state=HalloweenKnifeRetargetState and HalloweenKnifeRetargetState(actor)
 local bone=actor:LookupBone(track.bone);local pose=output or state and state.output;local actual=bone and pose and pose[bone]
 if not actual then return end
 local delta=sample(all,track,CurTime()-action.start);if not delta then return end
 local base=Matrix(actual)
 if E.BindProfile then
  local target=E.BindProfile(actor:GetModel())[track.bone];local donor=E.BindProfile(state.rig)[track.bone]
  if target and donor then base=base*target.rotation:GetInverse()*donor.rotation end
 end
 return base*delta
end
