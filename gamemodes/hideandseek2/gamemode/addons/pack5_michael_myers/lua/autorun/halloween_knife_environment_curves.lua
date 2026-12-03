if SERVER then AddCSLuaFile()end
-- Source scene curves; character bone lengths remain untouched. Author: crei.k
HalloweenKnifeEnvironment=HalloweenKnifeEnvironment or {}
local E=HalloweenKnifeEnvironment
function E.SocketMatrix(actor,socket)
 if not IsValid(actor)then return end
 socket=string.lower(socket or "")
 if E.AuthoredSocket then local m=E.AuthoredSocket(actor,socket);if m then return m end end
 if socket=="charactermesh0" then
  local action=HalloweenKnifeAction and HalloweenKnifeAction(actor)
  if action and action.environment then
   local pos,yaw=E.ActorTransform(actor,action)
   local m=Matrix();m:SetTranslation(pos);m:SetAngles(Angle(0,yaw+90,0));return m
  end
 end
 if string.find(socket,"weapon_r",1,true) or socket=="ik_hand_gunsocket" then
  local a=actor.HalloweenKnifeAttachment
  if a then local m=Matrix();m:SetTranslation(a.Pos);m:SetAngles(a.Ang);return m end
 end
 local key=string.gsub(socket,"socket$","")
 local frame=E.SocketFrames and E.SocketFrames[key]
 if frame then
  local bone=actor:LookupBone(frame.bone);local m=bone and actor:GetBoneMatrix(bone)
  if m then
   local correction=Matrix()
   for r=1,3 do for c=1,3 do correction:SetField(r,c,frame.rotation[r][c])end end
   return m*correction
  end
 end
end
function E.Channel(c,t)
 if not c then return 0 end
 local keys=c.keys
 if not keys or #keys==0 then return c.default or 0 end
 if t<=keys[1][1]then return keys[1][2]end
 if t>=keys[#keys][1]then return keys[#keys][2]end
 local low,high=1,#keys
 while high-low>1 do local mid=math.floor((low+high)/2);if keys[mid][1]<=t then low=mid else high=mid end end
 local a,b=keys[low],keys[high];local dt=b[1]-a[1];local f=(t-a[1])/dt
 if a[3]==1 then return a[2]end -- constant
 if a[3]==0 then return Lerp(f,a[2],b[2])end -- linear
 local f2,f3=f*f,f*f*f
 return (2*f3-3*f2+1)*a[2]+(f3-2*f2+f)*dt*a[4]+(-2*f3+3*f2)*b[2]+(f3-f2)*dt*b[5]
end
function E.TrackMatrix(track,t)
 local m=Matrix();local c=track and track.channels
 if track and track.sections then
  for _,section in ipairs(track.sections)do
   if t>=section.start and t<section.stop then c=section.channels;break end
  end
 end
 if not c then return m end
 local v={};for i=1,9 do v[i]=E.Channel(c[i],t)end
 m:SetTranslation(Vector(v[1],-v[2],v[3])*.4416462851050627)
 -- Unreal Rotator pitch/roll signs differ from Source's Angle convention.
 m:SetAngles(Angle(-v[5],-v[6],v[4]));m:SetScale(Vector(v[7],v[8],v[9]))
 return m
end
function E.ActorTransform(actor,action)
 local def=E.Catalog[action.environmentID];local role=action.victim and "Human" or "Killer"
 local base=Matrix();base:SetTranslation(actor:GetNW2Vector("HK.EnvOrigin",actor:GetPos()));base:SetAngles(Angle(0,action.yaw,0))
 local m=base*E.TrackMatrix(def.tracks and def.tracks[role],math.max(0,CurTime()-action.start))
 return m:GetTranslation(),m:GetAngles().y
end
function E.Pelvis(def,role,t)
 local frames=def.pelvis and def.pelvis[role]
 if not frames or #frames==0 then return vector_origin end
 local f=math.Clamp(t/def.duration,0,.999)*(#frames-1)+1;local i=math.floor(f)
 local a,b=frames[i],frames[math.min(i+1,#frames)]
 return LerpVector(f-i,Vector(unpack(a)),Vector(unpack(b)))
end
function E.Tick(s)
 if not IsValid(s.environment)then return end
 local def=s.execution;local now=math.max(0,CurTime()-s.started)
 for _,role in ipairs({"killer","victim"})do
  local actor=role=="killer" and s.p or s.v
  local action={environmentID=def.id,victim=role=="victim",yaw=s.yaw,start=s.started}
  local pos,yaw=E.ActorTransform(actor,action)
  -- StudioMDL applies its SMD-to-Source yaw to skeletal sequence translations.
  local pelvis=E.Pelvis(def,role,now);pelvis.z=0;pelvis:Rotate(Angle(0,yaw+90,0))
  -- Track horizontal root motion. Do not scale or rewrite either skeleton.
  if role=="killer"then s.anchor=pos+pelvis else
   s.target=pos+pelvis
   if IsValid(s.environmentDonor)then
    local d=s.environmentDonor;d:SetPos(pos);d:SetAngles(Angle(0,yaw,0));d:SetCycle(math.Clamp(now/def.duration,0,.999));d:GetBoneMatrix(0)
   end
  end
 end
end
