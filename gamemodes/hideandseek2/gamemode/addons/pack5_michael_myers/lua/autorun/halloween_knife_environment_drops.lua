if SERVER then AddCSLuaFile()return end
local E=HalloweenKnifeEnvironment
local impaled={}
-- Tool Stab's transform channels are authored in the gripping hand's space.
-- The original keepWorld switches must retain the last visible tool matrix,
-- not interpret those same channels in the clavicle/head's different axes.
local function toolPinMatrix(node,def,part,index,base,time)
 if def.id~=27 then return end
 local hold,release
 for _,a in ipairs(part.track and part.track.attachments or {})do
  if a.actor=="Killer"then hold=a end
  if a.actor=="Human" and a.keepWorld then release=a;break end
 end
 if not hold or not release then return end
 local stamp=node:GetNW2Float("HK.EnvStart",0)
 local owner=node:GetNW2Entity("HK.EnvUser");local weapon=IsValid(owner) and owner:GetActiveWeapon()
 local victim=IsValid(weapon) and weapon:GetNW2Entity("HK.Target")
 local state=IsValid(victim) and HalloweenKnifeRetargetState(victim)
 local bone=IsValid(victim) and victim:LookupBone("ValveBiped.Bip01_Head1")
 local head=bone and state and state.output and state.output[bone]
 node.HKToolPinLast=node.HKToolPinLast or {}
 if time<release.start then
  if head and time>=hold.start then
   -- Cache both matrices from the same rendered frame. Taking the old tool
   -- against the next frame's head would bake a one-frame jump into the wound.
   node.HKToolPinLast[index]={stamp=stamp,time=time,head=Matrix(head),world=Matrix(base)}
  end
  return
 end
 node.HKHeadPins=node.HKHeadPins or {};local pin=node.HKHeadPins[index]
 if pin and pin.stamp~=stamp then pin=nil;node.HKHeadPins[index]=nil end
 if not pin and head then
  local previous=node.HKToolPinLast[index];local offset
  if previous and previous.stamp==stamp and previous.time<release.start then
   offset=previous.head:GetInverse()*previous.world
  elseif E.NativeSocket then
   -- A newly visible client may not have rendered the handoff. Reconstruct
   -- its authored pre-release frame once; never replace a captured live pose.
   local at=math.max(hold.start,release.start-.001)
   local sourceHand=E.NativeSocket(node,def,"Killer",hold.socket,at)
   local sourceHead=E.NativeSocket(node,def,"Human","head",at)
   local targetHead=E.AuthoredSocket and E.AuthoredSocket(victim,"head")
   if sourceHand and sourceHead and targetHead then
    offset=head:GetInverse()*targetHead*sourceHead:GetInverse()*sourceHand*E.TrackMatrix(part.track,at)
   end
  end
  if offset then
   pin={offset=offset,stamp=stamp,model=part.model,toolReleaseAt=release.start}
   node.HKHeadPins[index]=pin
  end
 end
 if pin and head then pin.last=head*pin.offset;return pin.last end
 return pin and pin.last or nil
end
function E.HeadPinMatrix(node,def,part,index,base,time)
 if def.id==27 then return toolPinMatrix(node,def,part,index,base,time)end
 if not part.headPinAt or time<part.headPinAt then return end
 local owner=node:GetNW2Entity("HK.EnvUser");local weapon=IsValid(owner) and owner:GetActiveWeapon()
 local victim=IsValid(weapon) and weapon:GetNW2Entity("HK.Target")
 local state=IsValid(victim) and HalloweenKnifeRetargetState(victim)
 local bone=IsValid(victim) and victim:LookupBone("ValveBiped.Bip01_Head1")
 local head=bone and state and state.output and state.output[bone]
 node.HKHeadPins=node.HKHeadPins or {};local pin=node.HKHeadPins[index]
 if not pin and head then
  local last=node.HKPreviousFrames and node.HKPreviousFrames[index]
  pin={offset=head:GetInverse()*Matrix(last or base),stamp=node:GetNW2Float("HK.EnvStart",0),model=part.model}
  node.HKHeadPins[index]=pin
 end
 if pin and head then pin.last=head*pin.offset;return pin.last end
 return pin and pin.last or nil
end

hook.Add("HK.EnvironmentPoseApplied","HK.ImpaledObjects",function(rag,pose)
 local node=pose.environmentNode and Entity(pose.environmentNode)
 if not IsValid(node) or not node.HKHeadPins or impaled[rag]then return end
 local head=pose.bones["ValveBiped.Bip01_Head1"];if not head then return end
 local m=Matrix();m:SetTranslation(head.pos);m:SetAngles(head.ang)
 local items={}
 for _,pin in pairs(node.HKHeadPins)do
  if not pin.transferred and pin.stamp==pose.environmentStamp then
   local model=ClientsideModel(pin.model,RENDERGROUP_OPAQUE)
   if IsValid(model)then
    model:SetNoDraw(true);items[#items+1]={model=model,matrix=m*pin.offset};pin.transferred=true
   end
  end
 end
 if #items>0 then impaled[rag]=items end
end)
hook.Add("PostDrawOpaqueRenderables","HK.ImpaledObjects",function(depth,sky)
 if depth or sky then return end
 local r,g,b=render.GetColorModulation();render.SetColorModulation(r*.7,g*.7,b*.7)
 for rag,items in pairs(impaled)do
  if not IsValid(rag)then for _,item in ipairs(items)do if IsValid(item.model)then item.model:Remove()end end;impaled[rag]=nil
  else for _,item in ipairs(items)do if IsValid(item.model)then
   local m=Matrix(item.matrix);m:Rotate(Angle(0,-90,0));item.model:SetPos(m:GetTranslation());item.model:SetAngles(m:GetAngles());item.model:DrawModel()
  end end end
 end
 render.SetColorModulation(r,g,b)
end)
-- Deterministic release motion; used only for cinematic loose objects.
-- This never gates a grab or tests whether an execution may start.
function E.FallMatrix(node,def,part,index,base,time)
 if not part.dropAt or time<part.dropAt then return end
 node.HKDrops=node.HKDrops or {};local drop=node.HKDrops[index]
 if not drop then
  local hold
  for _,a in ipairs(part.track and part.track.attachments or {})do if a.actor=="Killer" and math.abs(a.stop-part.dropAt)<.05 then hold=a;break end end
  local first=hold and E.NativeSocket and E.NativeSocket(node,def,"Killer",hold.socket,math.max(0,hold.start))
  local last=hold and E.NativeSocket and E.NativeSocket(node,def,"Killer",hold.socket,part.dropAt)
  local before=hold and E.NativeSocket and E.NativeSocket(node,def,"Killer",hold.socket,part.dropAt-.03)
  local released=first and last and last*first:GetInverse()*base or Matrix(base)
  local velocity=vector_origin
  if before and first then local older=before*first:GetInverse()*base;velocity=(released:GetTranslation()-older:GetTranslation())/.03 end
  if velocity:Length()>250 then velocity=velocity:GetNormalized()*250 end
  local previous=node.HKPreviousFrames and node.HKPreviousFrames[index]
  if previous and node.HKPreviousTime and math.abs(node.HKPreviousTime-part.dropAt)<.12 then released=Matrix(previous)end
  drop={start=released,velocity=velocity};node.HKDrops[index]=drop
 end
 if drop.settled then return Matrix(drop.settled)end
 local result=Matrix(drop.start);local dt=math.max(0,time-part.dropAt)
 local start=drop.start:GetTranslation();local destination=start+drop.velocity*dt-Vector(0,0,300*dt*dt)
 local low,high=drop.low,drop.high
 if not low then
 low,high=Vector(0,0,0),Vector(0,0,0)
 if part.supportPoints then
  low=Vector(math.huge,math.huge,math.huge);high=Vector(-math.huge,-math.huge,-math.huge)
  for _,point in ipairs(part.supportPoints)do
   local v=drop.start*Vector(unpack(point))-start
   low.x=math.min(low.x,v.x);low.y=math.min(low.y,v.y);low.z=math.min(low.z,v.z)
   high.x=math.max(high.x,v.x);high.y=math.max(high.y,v.y);high.z=math.max(high.z,v.z)
  end
 elseif part.bounds then
  low=Vector(math.huge,math.huge,math.huge);high=Vector(-math.huge,-math.huge,-math.huge)
  local lo,hi=part.bounds[1],part.bounds[2]
  for x=1,2 do for y=1,2 do for z=1,2 do
   local v=drop.start*Vector((x==1 and lo or hi)[1],(y==1 and lo or hi)[2],(z==1 and lo or hi)[3])-start
   low.x=math.min(low.x,v.x);low.y=math.min(low.y,v.y);low.z=math.min(low.z,v.z)
   high.x=math.max(high.x,v.x);high.y=math.max(high.y,v.y);high.z=math.max(high.z,v.z)
  end end end
 end
 drop.low,drop.high=low,high
 end
 local owner=node:GetNW2Entity("HK.EnvUser");local w=IsValid(owner)and owner:GetActiveWeapon();local victim=IsValid(w)and w:GetNW2Entity("HK.Target")
 local tr=util.TraceHull({start=start,endpos=destination,mins=low,maxs=high,filter={node,owner,victim},mask=MASK_SOLID_BRUSHONLY})
 if tr.StartSolid then
  local floor=util.TraceLine({start=start+Vector(0,0,64),endpos=destination+Vector(0,0,low.z),mask=MASK_SOLID_BRUSHONLY})
  if floor.Hit and not floor.StartSolid then destination=floor.HitPos-Vector(0,0,low.z);tr.Hit=true;tr.StartSolid=false;tr.HitPos=destination end
 end
 result:SetTranslation(tr.Hit and not tr.StartSolid and tr.HitPos or destination)
 if tr.Hit and not tr.StartSolid then drop.settled=Matrix(result)end
 return result
end
