if SERVER then AddCSLuaFile()end
-- Scenery-centered pickup and grounded cinematic placement. Author: crei.k
HalloweenKnifeEnvironment=HalloweenKnifeEnvironment or {}
local E=HalloweenKnifeEnvironment
local function pinScene(node)
 if not IsValid(node)or (node.EnvironmentID~=8 and node.EnvironmentID~=31)then return end
 local id=node:GetNW2Int('HK.EnvVariant',node.EnvironmentID)
 if id~=node.EnvironmentID then return end
 return E.Catalog and E.Catalog[id]
end
local function finite(n)return type(n)=='number' and n==n and n>-math.huge and n<math.huge end
local function validPin(pos,ang)
 return pos and ang and finite(pos.x)and finite(pos.y)and finite(pos.z)
  and math.abs(pos.x)<=160 and math.abs(pos.y)<=160 and pos.z>=-64 and pos.z<=192
  and finite(ang.p)and finite(ang.y)and finite(ang.r)
  and math.abs(ang.p)<=360 and math.abs(ang.y)<=360 and math.abs(ang.r)<=360
end
-- The cached matrix is relative to the physical node. Its orientation is
-- captured once at release, never reconstructed from a later actor socket.
function E.GetSavedPinPose(node)
 if not pinScene(node)or not node:GetNW2Bool('HK.PinPoseValid',false)then return end
 local persisted=node:GetNW2Bool('HK.PinPosePersisted',false)
 if persisted then
  if IsValid(node:GetNW2Entity('HK.EnvUser'))then return end
 elseif math.abs(node:GetNW2Float('HK.PinPoseStamp',0)-node:GetNW2Float('HK.EnvStart',0))>.025 then return end
 local pos,ang=node:GetNW2Vector('HK.PinPosePos'),node:GetNW2Angle('HK.PinPoseAng')
 if not validPin(pos,ang)then return end
 local pose=Matrix();pose:SetTranslation(pos);pose:SetAngles(ang);return pose
end
if CLIENT then
 function E.StorePinPose(node,stamp,pose)
  local def=pinScene(node)
  if not def or not pose or node:GetNW2Entity('HK.EnvUser')~=LocalPlayer()then return false end
  if node.HKPinPoseSentStamp==stamp then return false end
  local pos,ang=pose:GetTranslation(),pose:GetAngles()
  if not finite(stamp)or math.abs(stamp-node:GetNW2Float('HK.EnvStart',0))>.025 or not validPin(pos,ang)then return false end
  local elapsed=CurTime()-stamp
  if elapsed<(def.pinAt or 0)-.1 or elapsed>(def.pinAt or 0)+2 then return false end
  node.HKPinPoseSentStamp=stamp
  net.Start('HK.EnvironmentPinPose');net.WriteEntity(node);net.WriteFloat(stamp);net.WriteVector(pos);net.WriteAngle(ang);net.SendToServer()
  return true
 end
 return
end
util.AddNetworkString('HK.EnvironmentPinPose')
function E.ClearSavedPinPose(node,stamp)
 node:SetNW2Bool('HK.PinPoseValid',false);node:SetNW2Bool('HK.PinPosePersisted',false)
 node:SetNW2Float('HK.PinPoseStamp',0);node.HKPinWatchStart=stamp
end
local function savePin(node,stamp,pos,ang,persisted)
 node:SetNW2Bool('HK.PinPoseValid',false)
 node:SetNW2Vector('HK.PinPosePos',pos);node:SetNW2Angle('HK.PinPoseAng',ang)
 node:SetNW2Float('HK.PinPoseStamp',stamp);node:SetNW2Bool('HK.PinPosePersisted',persisted or false)
 node:SetNW2Bool('HK.PinPoseValid',true)
end
function E.SerializePinPose(node)
 local pose=E.GetSavedPinPose(node);if not pose then return end
 local pos,ang=pose:GetTranslation(),pose:GetAngles()
 return {pos={pos.x,pos.y,pos.z},ang={ang.p,ang.y,ang.r}}
end
function E.RestorePinPose(node,data)
 if not pinScene(node)or not istable(data)or not istable(data.pos)or not istable(data.ang)then return false end
 for i=1,3 do if not finite(data.pos[i])or not finite(data.ang[i])then return false end end
 local pos,ang=Vector(unpack(data.pos)),Angle(unpack(data.ang));if not validPin(pos,ang)then return false end
 savePin(node,node:GetNW2Float('HK.EnvStart',0),pos,ang,true);return true
end
net.Receive('HK.EnvironmentPinPose',function(_,sender)
 local node,stamp,pos,ang=net.ReadEntity(),net.ReadFloat(),net.ReadVector(),net.ReadAngle()
 local def=pinScene(node)
 if not def or not E.Nodes[node]or node:GetNW2Entity('HK.EnvUser')~=sender or not validPin(pos,ang)or not finite(stamp)then return end
 local weapon=sender:GetActiveWeapon();local session=IsValid(weapon)and weapon.HKGrab
 if not session or session.p~=sender or session.environment~=node or session.phase~=2 or not session.execution or session.execution.id~=def.id then return end
 local current=node:GetNW2Float('HK.EnvStart',0);local elapsed=CurTime()-current
 if math.abs(stamp-current)>.025 or elapsed<def.pinAt-.1 or elapsed>def.pinAt+2 then return end
 if node.HKPinWatchStart~=current then E.ClearSavedPinPose(node,current)end
 if node:GetNW2Bool('HK.PinPoseValid',false)then return end
 savePin(node,current,pos,ang,false)
end)
hook.Remove('Think','HalloweenKnife.PinPoseLifetime')
timer.Create('HalloweenKnife.PinPoseLifetime',.1,0,function()
 for node in pairs(E.Nodes or {})do
  if pinScene(node)and IsValid(node:GetNW2Entity('HK.EnvUser'))then
   local stamp=node:GetNW2Float('HK.EnvStart',0)
   if node.HKPinWatchStart~=stamp then E.ClearSavedPinPose(node,stamp)end
  end
 end
end)
local function definition(node)return IsValid(node) and E.Catalog and E.Catalog[node.EnvironmentID]end
function E.SetSceneOrigin(node,origin,yaw)
 local def=definition(node);yaw=yaw or node:GetAngles().y
 local offset=def and def.pickupOffset and Vector(unpack(def.pickupOffset)) or vector_origin
 offset:Rotate(Angle(0,yaw,0))
 node:SetNW2Int("HK.PlacementVersion",44);node:SetAngles(Angle(0,yaw,0));node:SetPos(origin+offset)
end
function E.GroundNode(node)
 local def=definition(node);if not def then return end
 if node:GetNW2Bool("HK.ManualPlacement",false)then local phys=node:GetPhysicsObject();if IsValid(phys)then phys:SetPos(node:GetPos());phys:SetAngles(node:GetAngles());phys:SetVelocity(vector_origin);phys:EnableMotion(false);phys:Sleep()end;return end
 node:SetAngles(Angle(0,node:GetAngles().y,0))
 local origin,yaw=E.SceneFrame(node,node.EnvironmentID)
 if def.wallDistance then
  -- Reattach the authored contact plane to the actual map wall after a physgun
  -- move. The character root remains on the walkable side of that plane.
  local forward=Angle(0,yaw+(def.wallYaw or 0),0):Forward()
  local plane=def.wallPlane and Vector(unpack(def.wallPlane)) or Vector(def.wallDistance,0,0)
  plane:Rotate(Angle(0,yaw,0))
  local at=origin+plane+Vector(0,0,48)
  local wall=util.TraceLine({start=at-forward*128,endpos=at+forward*128,filter=node,mask=MASK_SOLID_BRUSHONLY})
  if wall.Hit and not wall.StartSolid and math.abs(wall.HitNormal.z)<.25 then
   local adjust=wall.HitPos-at;adjust.z=0
   node:SetPos(node:GetPos()+adjust);origin=origin+adjust
  end
 end
 local foot=E.SceneToWorld(node,Vector(unpack(def.groundPoint or {0,0,0})))
 local ground=util.TraceLine({start=foot+Vector(0,0,16),endpos=foot-Vector(0,0,512),filter=node,mask=MASK_SOLID_BRUSHONLY})
 if ground.Hit and not ground.StartSolid and ground.HitNormal.z>.5 then
  node:SetPos(node:GetPos()+Vector(0,0,ground.HitPos.z-foot.z+.1));node.HKPlacementSafe=node:GetPos()
 elseif node.HKPlacementSafe then node:SetPos(node.HKPlacementSafe)end
 local phys=node:GetPhysicsObject()
 if IsValid(phys)then phys:SetPos(node:GetPos());phys:SetAngles(node:GetAngles());phys:SetVelocity(vector_origin);phys:EnableMotion(false);phys:Sleep()end
end
function E.ReleasePlacement(s)
 if E.RestorePlacementCollision then E.RestorePlacementCollision(s)end
 if s.placementClipping then return end
 local actor=s.p;if not IsValid(actor) or actor:Health()<=0 then return end
 local mins,maxs=actor:GetHull();local filter={actor,s.v,s.environment}
 local original=actor:GetPos();local candidates={original}
 -- This only releases a completed actor from scenery/floor collisions. It is
 -- deliberately not an execution eligibility / free-space requirement.
 local yaw=s.yaw or 0
 local away=-Angle(0,yaw,0):Forward()
 for _,distance in ipairs({16,32,48,64,96})do candidates[#candidates+1]=original+away*distance end
 if s.environmentReturn then candidates[#candidates+1]=s.environmentReturn end
 for _,position in ipairs(candidates)do
  local floor=util.TraceLine({start=position+Vector(0,0,96),endpos=position-Vector(0,0,256),filter=filter,mask=MASK_SOLID_BRUSHONLY})
  if floor.Hit and not floor.StartSolid then position=Vector(position.x,position.y,floor.HitPos.z+.5)end
  local clear=util.TraceHull({start=position,endpos=position,mins=mins,maxs=maxs,filter=filter,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})
  if not clear.StartSolid and not clear.AllSolid and not clear.Hit then actor:SetPos(position);actor:SetLocalVelocity(vector_origin);return end
 end
end
