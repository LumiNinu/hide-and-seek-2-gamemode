if SERVER then AddCSLuaFile()end
-- Retarget offsets and axes from the visible model's own compiled skeleton.
-- Neither model nor bone lengths are rewritten. Author: crei.k
HalloweenKnifeEnvironment=HalloweenKnifeEnvironment or {}
local E=HalloweenKnifeEnvironment
local profiles,corrections={},{}
local bindParentInverses={}
function E.BindProfile(model)
 if profiles[model] then return profiles[model]end
 local result={};profiles[model]=result
 local f=file.Open(model,"rb","GAME");if not f then return result end
 if f:Size()<164 then f:Close()return result end
 f:Seek(156);local count,offset=f:ReadLong(),f:ReadLong()
 if not count or count<1 or count>512 or offset<0 or offset+count*216>f:Size()then f:Close()return result end
 for i=0,count-1 do
  local at=offset+i*216;f:Seek(at);local nameOffset=f:ReadLong();local parent=f:ReadLong()
  if nameOffset>0 and at+nameOffset<f:Size()then
   f:Seek(at+nameOffset);local chars={}
   for _=1,128 do local b=f:ReadByte();if not b or b==0 then break end;chars[#chars+1]=string.char(b)end
   local name=table.concat(chars)
   f:Seek(at+32);local pos=Vector(f:ReadFloat(),f:ReadFloat(),f:ReadFloat())
   f:Seek(at+96);local inverse=Matrix()
   for row=1,3 do for col=1,4 do inverse:SetField(row,col,f:ReadFloat())end end
   local bind=inverse:GetInverse()
   if bind then bind:SetTranslation(vector_origin);result[name]={pos=pos,rotation=bind,parent=parent,poseToBone=inverse}end
  end
 end
 f:Close();return result
end
function E.RetargetBone(model,rig,name,source,parent,scale,sourceParent)
 local target=E.BindProfile(model)[name];local donor=E.BindProfile(rig)[name]
 if not target or not donor then return end
 local key=model.."|"..rig;local cache=corrections[key]
 if not cache then cache={};corrections[key]=cache end
 if not cache[name]then cache[name]=donor.rotation:GetInverse()*target.rotation end
 local result=source*cache[name]
 if parent then
  local offset=target.pos*(scale or 1);offset:Rotate(parent:GetAngles())
  -- GMod collapses extra source spine/neck joints. Preserve their animated
  -- bend direction while retaining the visible model's segment length.
  if sourceParent and (name=="ValveBiped.Bip01_Spine4" or name=="ValveBiped.Bip01_Head1")then
   local delta=source:GetTranslation()-sourceParent:GetTranslation()
   if delta:LengthSqr()>.0001 then offset=delta:GetNormalized()*target.pos:Length()*(scale or 1)end
  end
  result:SetTranslation(parent:GetTranslation()+offset)
 else result:SetTranslation(source:GetTranslation())end
 return result
end

-- Weapon IK and procedural wrist helpers must not survive into the cinematic.
-- Reconstruct unmapped bones from the model's bind hierarchy instead of its
-- current weapon pose (which may already contain last frame's retargeting).
function E.BindChild(actor,index,parent)
 local profile=E.BindProfile(actor:GetModel())
 local bone=profile[actor:GetBoneName(index)]
 local up=profile[actor:GetBoneName(actor:GetBoneParent(index))]
 if not bone or not up then return end
 -- Compiled bind rotations are immutable for this cached model profile. Keep
 -- the inverse, but build a fresh local pose so scaling cannot mutate it.
 local inverse=bindParentInverses[up]
 if not inverse then inverse=up.rotation:GetInverse();bindParentInverses[up]=inverse end
 local localPose=inverse*bone.rotation
 localPose:SetTranslation(bone.pos*actor:GetModelScale())
 return parent*localPose
end

-- Resolve NPC sleeve, wrist and finger helpers after the final arm pose.
-- The same hierarchy is used by the visible actor and retained corpse.
function E.FinishVictimHelpers(actor,bones)
 local done={}
 local function finish(i)
  if done[i]then return end;done[i]=true
  local parent=actor:GetBoneParent(i);if parent<0 then return end
  finish(parent)
  local name=actor:GetBoneName(i)
  if bones[parent] and (string.find(name,"Wrist",1,true)
   or string.find(name,"Elbow",1,true) or string.find(name,"Trapezius",1,true)
   or string.find(name,"Ulna",1,true))then bones[i]=E.BindChild(actor,i,bones[parent]) or bones[i]end
 end
 for i=0,actor:GetBoneCount()-1 do finish(i)end
end

-- Hood Slam uses the visible head surface, not an assumed radius about Head1.
-- Citizen Head1 is near the neck; its face extends over six units below it.
local hoodHeadPoints={}
local function hoodHeadSurface(actor,head)
 local model=actor:GetModel();if hoodHeadPoints[model]then return hoodHeadPoints[model]end
 local points={};hoodHeadPoints[model]=points
 local bind=E.BindProfile(model)[actor:GetBoneName(head)]
 local f=bind and file.Open(string.gsub(model,"%.mdl$",".vvd"),"rb","GAME")
 if f then
  if f:Size()>=64 and f:Read(4)=="IDSV" then
   f:Seek(16);local count=f:ReadLong();f:Seek(56);local offset=f:ReadLong()
   if count and offset and count>0 and count<=100000 and offset>=64 and offset+count*48<=f:Size()then
    local unique={}
    for i=0,count-1 do
     f:Seek(offset+i*48)
     local weights={f:ReadFloat(),f:ReadFloat(),f:ReadFloat()}
     local ids={f:ReadByte(),f:ReadByte(),f:ReadByte()};local total=f:ReadByte();local weight=0
     for j=1,math.min(total,3)do if ids[j]==head then weight=weight+weights[j]end end
     if weight>.8 then
      local p=bind.poseToBone*Vector(f:ReadFloat(),f:ReadFloat(),f:ReadFloat())
      local key=string.format("%.3f %.3f %.3f",p.x,p.y,p.z)
      if not unique[key]then points[#points+1]=p;unique[key]=true end
     end
    end
   end
  end
  f:Close()
 end
 if #points==0 then
  for i=0,(actor:GetHitBoxCount(0)or 0)-1 do
   if actor:GetHitBoxBone(i,0)==head then
    local lo,hi=actor:GetHitBoxBounds(i,0)
    if lo and hi then for _,x in ipairs({lo.x,hi.x})do for _,y in ipairs({lo.y,hi.y})do for _,z in ipairs({lo.z,hi.z})do
     points[#points+1]=Vector(x,y,z)
    end end end end
   end
  end
 end
 return points
end
local function hoodRotation(from,to)
 from=from:GetNormalized();to=to:GetNormalized()
 local cross=from:Cross(to);local sine=cross:Length();local cosine=math.Clamp(from:Dot(to),-1,1)
 local m=Matrix();if sine<.00001 then return m end
 local a=cross/sine;local x,y,z=a.x,a.y,a.z;local t=1-cosine
 local rows={{t*x*x+cosine,t*x*y-sine*z,t*x*z+sine*y},{t*x*y+sine*z,t*y*y+cosine,t*y*z-sine*x},{t*x*z-sine*y,t*y*z+sine*x,t*z*z+cosine}}
 for i=1,3 do for j=1,3 do m:SetField(i,j,rows[i][j])end end
 return m
end
local function hoodMoveBranch(actor,bones,root,desired)
 if not bones[root]then return end
 local change=desired*bones[root]:GetInverse()
 for i=0,actor:GetBoneCount()-1 do
  local parent=i
  for _=1,actor:GetBoneCount()do
   if parent==root then if bones[i]then bones[i]=change*bones[i]end;break end
   if parent<0 then break end;parent=actor:GetBoneParent(parent)
  end
 end
end
local function hoodKeepHand(actor,bones,side,goal)
 local u=actor:LookupBone("ValveBiped.Bip01_"..side.."_UpperArm")
 local f=actor:LookupBone("ValveBiped.Bip01_"..side.."_Forearm")
 local h=actor:LookupBone("ValveBiped.Bip01_"..side.."_Hand")
 if not goal or not u or not f or not h or not bones[u] or not bones[f] or not bones[h]then return end
 local upper,fore,hand=Matrix(bones[u]),Matrix(bones[f]),Matrix(bones[h])
 local shoulder,elbow,wrist=upper:GetTranslation(),fore:GetTranslation(),hand:GetTranslation()
 local l1,l2=shoulder:Distance(elbow),elbow:Distance(wrist);local delta=goal:GetTranslation()-shoulder
 if l1<.01 or l2<.01 or delta:LengthSqr()<.0001 then return end
 local d=math.Clamp(delta:Length(),math.abs(l1-l2)+.01,l1+l2-.01);local dir=delta:GetNormalized()
 local bend=elbow-shoulder;bend=bend-dir*bend:Dot(dir)
 if bend:LengthSqr()<.0001 then bend=dir:Cross(Vector(0,0,1))end
 if bend:LengthSqr()<.0001 then bend=dir:Cross(Vector(0,1,0))end
 bend:Normalize()
 local along=(l1*l1-l2*l2+d*d)/(2*d)
 local joint=shoulder+dir*along+bend*math.sqrt(math.max(0,l1*l1-along*along));local endPos=shoulder+dir*d
 local a=hoodRotation(elbow-shoulder,joint-shoulder)*upper;a:SetTranslation(shoulder)
 local b=hoodRotation(wrist-elbow,endPos-joint)*fore;b:SetTranslation(joint)
 local c=Matrix(goal);c:SetTranslation(endPos)
 hoodMoveBranch(actor,bones,u,a);hoodMoveBranch(actor,bones,f,b);hoodMoveBranch(actor,bones,h,c)
end
function E.FitHoodVictim(actor,bones,action)
 if action.environmentID~=28 then return end
 local node=actor:GetNW2Entity("HK.EnvNode");if not IsValid(node)then return end
 local head=actor:LookupBone("ValveBiped.Bip01_Head1");local spine=actor:LookupBone("ValveBiped.Bip01_Spine1")
 if not head or not spine or not bones[head] or not bones[spine]then return end
 local surface=hoodHeadSurface(actor,head);if #surface==0 then return end
 local origin,yaw=E.SceneFrame(node,28);local scene=Matrix();scene:SetAngles(Angle(0,yaw,0));scene:SetTranslation(origin)
 local inverse=scene:GetInverse();local pivot=inverse*bones[spine]:GetTranslation()
 local headPose=inverse*bones[head];local points={};local scale=actor:GetModelScale()
 for _,p in ipairs(surface)do points[#points+1]=headPose*(p*scale)end
 -- Measured front radiator crossbar, in the unchanged cinematic scene frame.
 -- Its top reaches z=40.265; vertices outside its footprint require no lift.
 local function penetrates(angle)
  local r=math.rad(angle);local c,s=math.cos(r),math.sin(r)
  for _,p in ipairs(points)do
   local x,z=p.x-pivot.x,p.z-pivot.z
   local xx=pivot.x+c*x-s*z;local zz=pivot.z+s*x+c*z
   if xx>=35 and xx<=47 and p.y>=17 and p.y<=44 and zz<40.55 then return true end
  end
  return false
 end
 if not penetrates(0)then return end
 local lo,hi=0,30
 for _=1,12 do local mid=(lo+hi)*.5;if penetrates(mid)then lo=mid else hi=mid end end
 local tilt=Matrix();tilt:SetAngles(Angle(-hi,0,0));tilt:SetTranslation(pivot-tilt*pivot)
 local change=scene*tilt*inverse;local hands={}
 for _,side in ipairs({"L","R"})do local i=actor:LookupBone("ValveBiped.Bip01_"..side.."_Hand");if i and bones[i]then hands[side]=Matrix(bones[i])end end
 hoodMoveBranch(actor,bones,spine,change*bones[spine])
 for _,side in ipairs({"L","R"})do hoodKeepHand(actor,bones,side,hands[side])end
end

function E.FitSawVictim(actor,bones,action)
 if action.environmentID~=24 then return end
 local node=actor:GetNW2Entity("HK.EnvNode");if not IsValid(node)then return end
 local hip=actor:LookupBone("ValveBiped.Bip01_Pelvis");local chest=actor:LookupBone("ValveBiped.Bip01_Spine4")
 if not hip or not chest or not bones[hip] or not bones[chest]then return end
 local axis=bones[chest]:GetTranslation()-bones[hip]:GetTranslation()
 if axis:LengthSqr()<1 then return end
 -- Blend in only as the victim lies across the table, and out while sliding
 -- off it. Walking, the standing grab and the kneeling final pose stay intact.
 local weight=math.Clamp((.55-math.abs(axis.z)/axis:Length())/.25,0,1)
 if weight==0 then return end
 local origin,yaw=E.SceneFrame(node,24);local scene=Matrix();scene:SetAngles(Angle(0,yaw,0));scene:SetTranslation(origin)
 local inverse=scene:GetInverse();local pelvis=inverse*bones[hip]:GetTranslation()
 weight=weight*math.Clamp((pelvis.x-12)/10,0,1)
 if weight==0 or pelvis.x>94 or pelvis.y< -9 or pelvis.y>36 then return end
 weight=weight*weight*(3-2*weight)
 local scale=actor:GetModelScale();local lowest
 local function sample(m,p)
  local q=inverse*(m*(p*scale))
  if q.x>=11.68 and q.x<=93.75 and q.y>=-9.06 and q.y<=35.94 then lowest=lowest and math.min(lowest,q.z)or q.z end
 end
 -- Only the supported torso/head matter. Arms and legs are allowed to hang
 -- past the saw cabinet. Its original blade and fence retain their animation.
 for i=0,(actor:GetHitBoxCount(0)or 0)-1 do
  local bone=actor:GetHitBoxBone(i,0);local name=bone and actor:GetBoneName(bone)
  if bones[bone] and (name=="ValveBiped.Bip01_Pelvis" or name=="ValveBiped.Bip01_Spine2")then
   local lo,hi=actor:GetHitBoxBounds(i,0)
   if lo and hi then for _,x in ipairs({lo.x,hi.x})do for _,y in ipairs({lo.y,hi.y})do for _,z in ipairs({lo.z,hi.z})do sample(bones[bone],Vector(x,y,z))end end end end
  end
 end
 local head=actor:LookupBone("ValveBiped.Bip01_Head1")
 if head and bones[head]then for _,p in ipairs(hoodHeadSurface(actor,head))do sample(bones[head],p)end end
 if not lowest then return end
 -- z=41.462 is the measured top of both solid table panels in the SMD.
 local lift=math.Clamp(41.612-lowest,0,16)*weight
 if lift>0 then for _,m in pairs(bones)do m:SetTranslation(m:GetTranslation()+Vector(0,0,lift))end end
end

-- Identical floor/contact correction for rendering and the retained ragdoll pose.
function E.FitVictimFloor(actor,bones,action,source)
 E.FitHoodVictim(actor,bones,action)
 E.FitSawVictim(actor,bones,action)
 if action.environmentID==40 then
  local node=actor:GetNW2Entity("HK.EnvNode")
  local spine=actor:LookupBone("ValveBiped.Bip01_Spine4")
  local back=spine and bones[spine]
  if IsValid(node) and back then
   local rack
   for _,part in ipairs(E.Catalog[40].parts)do if part.name=="SM_Hook"then rack=part;break end end
   if rack then
    -- The lower inner hook tip was measured from the actual rack mesh.
    -- Preserve the source sway about that contact, including during the lift.
    local origin,yaw=E.SceneFrame(node,40)
    local offset=rack.pos+Vector(-6.84,4.27,-2)
    local reference=Vector(60.61,8.88,66.73)
    local donor=source and source[spine]
    local sway=donor and donor:GetTranslation()-E.SceneToWorld(node,reference,40) or vector_origin
    offset:Rotate(Angle(0,yaw,0))
    local weight=math.Clamp((CurTime()-action.start-1.2)/1.1,0,1)
    weight=weight*weight*(3-2*weight)
    local delta=(origin+offset+sway-back:GetTranslation())*weight
    for _,m in pairs(bones)do m:SetTranslation(m:GetTranslation()+delta)end
   end
  end
 end
 local lowest
 for name,pad in pairs({Pelvis=5,Spine=5,Spine1=6,Spine2=6,Spine4=5,Head1=5,L_Foot=2,R_Foot=2,L_Calf=3,R_Calf=3})do
  local i=actor:LookupBone("ValveBiped.Bip01_"..name);local m=i and bones[i]
  if m then local q=m:GetTranslation()-Vector(0,0,pad*actor:GetModelScale());if not lowest or q.z<lowest.z then lowest=q end end
 end
 if not lowest then return end
 -- After the bike kick the victim lies on the floor. Shorter GMod proportions
 -- must not leave the entire prone pose suspended above that floor.
 local settle=action.environmentID==6 and math.Clamp(((CurTime()-action.start)/action.duration-.28)/.12,0,1)or 0
 local tr=util.TraceLine({start=lowest+Vector(0,0,24),endpos=lowest-Vector(0,0,2+30*settle),mask=MASK_SOLID_BRUSHONLY,filter=actor})
 if tr.Hit and not tr.StartSolid and tr.HitNormal.z>.65 then
  local dz=math.Clamp(tr.HitPos.z-lowest.z,-20*settle,20)
  for _,m in pairs(bones)do m:SetTranslation(m:GetTranslation()+Vector(0,0,dz))end
 end
end
