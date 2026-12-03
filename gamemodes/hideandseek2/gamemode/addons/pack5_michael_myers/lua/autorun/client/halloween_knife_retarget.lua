-- Original animation donor is hidden; the selected player mesh is never replaced.
if HalloweenKnifeRetargetCleanup then HalloweenKnifeRetargetCleanup() end
local states = setmetatable({}, {__mode="k"})
local transitions = setmetatable({}, {__mode="k"})
local pelvis = "ValveBiped.Bip01_Pelvis"
local AIM_DIRECTIONS = {"fwd", "fwdlft", "lft", "bcklft", "bck", "bckrgt", "rgt", "fwdrgt"}
local function originalEnvironmentArms(action)
    if not action or not action.environment then return false end
    local id=action.environmentID
    return id==8 or id==17 or id==26 or id==27 or id==31
end
-- Visual hover only: the collision hull and ground-following movement stay unchanged.
function HalloweenKnifeShapeHoverMotion(idle,weight,dt,time)
    weight=math.Approach(weight or 0,idle and 1 or 0,math.min(dt,.05)*3)
    return weight,weight*(5+1.25*math.sin(time*math.pi*2/2.8)),Lerp(weight,1,.38)
end
-- The two contact intervals come from BL_01's original IK notify windows.
function HalloweenKnifeBloodContactWeight(time)
 local function window(a,b)
  local x=math.Clamp((time-a)/.12,0,1)*math.Clamp((b-time)/.12,0,1)
  return x*x*(3-2*x)
 end
 return math.max(window(.8,1.7),window(10.9,14.9))
end
function HalloweenKnifeBloodStabWeight(time)
 local function window(a,b)
  local x=math.Clamp((time-a)/.16,0,1)*math.Clamp((b-time)/.18,0,1)
  return x*x*(3-2*x)
 end
 return math.max(window(.45,1.95),window(10.9,15.05))
end
local function rotationBetween(from,to)
    from=from:GetNormalized();to=to:GetNormalized()
    local cross=from:Cross(to);local sine=cross:Length();local cosine=math.Clamp(from:Dot(to),-1,1)
    local m=Matrix()
    if sine<.00001 then
        if cosine>=0 then return m end
        local axis=from:Cross(Vector(0,0,1))
        if axis:LengthSqr()<.0001 then axis=from:Cross(Vector(0,1,0))end
        axis:Normalize()
        local c={axis.x,axis.y,axis.z}
        for i=1,3 do for j=1,3 do m:SetField(i,j,2*c[i]*c[j]-(i==j and 1 or 0))end end
        return m
    end
    local a=cross/sine;local x,y,z=a.x,a.y,a.z;local t=1-cosine
    local rows={{t*x*x+cosine,t*x*y-sine*z,t*x*z+sine*y},{t*x*y+sine*z,t*y*y+cosine,t*y*z-sine*x},{t*x*z-sine*y,t*y*z+sine*x,t*z*z+cosine}}
    for i=1,3 do for j=1,3 do m:SetField(i,j,rows[i][j])end end
    return m
end
-- Cache the hierarchy once, including twist/helper bones affected by an arm.
local function hierarchy(p)
    local h={parents={},children={}}
    for i=0,p:GetBoneCount()-1 do h.parents[i]=p:GetBoneParent(i);h.children[i]={}end
    for i=0,p:GetBoneCount()-1 do
        local parent=h.parents[i]
        for _=1,p:GetBoneCount()do
            if not parent or parent<0 then break end
            if not h.children[parent]then break end
            h.children[parent][#h.children[parent]+1]=i;parent=h.parents[parent]
        end
    end
    return h
end
local function moveBranch(out,h,root,matrix)
    local inverse=out[root] and out[root]:GetInverse()
    if not inverse then return end
    local correction=matrix*inverse
    for _,i in ipairs(h.children[root] or {})do if out[i]then out[i]=correction*out[i]end end
    out[root]=matrix
end
local function fitArm(p,out,side,target,handOrientation,bendHint,bendWeight)
    local s=states[p];if not s then return end
    local u=s.bones[side.."_UpperArm"];local f=s.bones[side.."_Forearm"];local h=s.bones[side.."_Hand"]
    if not u or not f or not h or not out[u] or not out[f] or not out[h] then return end
    local shoulder,elbow,wrist=out[u]:GetTranslation(),out[f]:GetTranslation(),out[h]:GetTranslation()
    local l1,l2=shoulder:Distance(elbow),elbow:Distance(wrist)
    if l1<.01 or l2<.01 then return end
    local delta=target-shoulder
    if delta:LengthSqr()<.0001 then return end
    local d=math.Clamp(delta:Length(),math.abs(l1-l2)+.01,l1+l2-.01);local dir=delta:GetNormalized()
    local bend=elbow-shoulder
    local action=HalloweenKnifeAction(p)
    if side=="L" and action and action.phase==1 and action.stabbing and s.holdPole then bend=s.holdPole end
    bend=bend-dir*bend:Dot(dir)
    if bend:LengthSqr()<.01 then bend=dir:Cross(Vector(0,0,1))end
    if bend:LengthSqr()<.01 then bend=dir:Cross(Vector(0,1,0))end
    bend:Normalize()
    if bendHint then
        local wanted=bendHint-dir*bendHint:Dot(dir)
        if wanted:LengthSqr()>.0001 then
            wanted:Normalize()
            -- Rotate the pole in the shoulder/wrist plane. A linear blend can
            -- collapse through zero and flip the elbow when poles oppose.
            local angle=math.atan2(dir:Dot(bend:Cross(wanted)),math.Clamp(bend:Dot(wanted),-1,1))
            angle=angle*math.Clamp(bendWeight or 1,0,1)
            bend=bend*math.cos(angle)+dir:Cross(bend)*math.sin(angle)
        end
    end
    if side=="L" and action and action.phase==1 and not action.stabbing then s.holdPole=bend end
    local along=(l1*l1-l2*l2+d*d)/(2*d)
    local newElbow=shoulder+dir*along+bend*math.sqrt(math.max(0,l1*l1-along*along));local newWrist=shoulder+dir*d
    local upper=rotationBetween(elbow-shoulder,newElbow-shoulder)*out[u];upper:SetTranslation(shoulder)
    local rot=rotationBetween(wrist-elbow,newWrist-newElbow)
    local fore=rot*out[f];fore:SetTranslation(newElbow)
    local hand=handOrientation and Matrix(handOrientation) or rot*out[h];hand:SetTranslation(newWrist)
    -- Move twist bones with their parent before replacing the next joint.
    moveBranch(out,s.hierarchy,u,upper);moveBranch(out,s.hierarchy,f,fore);moveBranch(out,s.hierarchy,h,hand)
end
local function contactMatrix(victim,name)
    -- Never query another entity's bones inside BuildBonePositions. Such a query
    -- can enter a nested engine bone build (including third-party callbacks).
    local other=states[victim]
    if not other or not other.output or CurTime()-(other.outputAt or 0)>.15 then return end
    return other.output[other.bones[name]]
end
-- Transfer a contact from the paired source pose to the actual victim skeleton.
-- The original offset is retained (palm on skin, not palm inside the neck bone).
local contactNames={"Head1","Neck1","Spine2","Spine1","Spine","Pelvis","L_UpperArm","R_UpperArm","L_Forearm","R_Forearm","L_Hand","R_Hand"}
local function pairedContact(other,point)
 if not other or not other.output or not other.frames or other.solvedFrame~=FrameNumber()then return end
 local best,distance
 for _,name in ipairs(contactNames)do
  local i=other.bones[name];local src=i and other.frames[i];local dst=i and other.output[i]
  if src and dst then
   local d=point:DistToSqr(src:GetTranslation())
   if not distance or d<distance then best=i;distance=d end
  end
 end
 if not best or distance>=12^2 then return end
 local source,target=other.frames[best],other.output[best]
 local marker=Matrix();marker:SetTranslation(point)
 local mapped=target*source:GetInverse()*marker
 local weight=1-math.Clamp((math.sqrt(distance)-5)/7,0,1)
 weight=weight*weight*(3-2*weight)
 return mapped:GetTranslation(),weight
end
-- Evaluate authored contact points in the actual victim pose. No bone rebuilds.
local function authoredContact(other,action,side)
 local all=HalloweenKnifeContactTracks;local track=all and all[action.sequence]
 if not track or not other or not other.output or other.solvedFrame~=FrameNumber()then return end
 local frame=math.Clamp((CurTime()-action.start)*30+1,1,#track)
 local index=math.floor(frame);local fraction=frame-index
 local function sample(row)
  local c=row[side=="L" and 1 or 2];local bone=other.bones[all.names[c[1]]]
  local m=bone and other.output[bone];if not m then return end
  local contact=Matrix();contact:SetTranslation(Vector(c[2],c[3],c[4]));contact:SetAngles(Angle(c[6],c[7],c[8]))
  return m*contact,c[5]
 end
 local a,wa=sample(track[index]);local b,wb=sample(track[math.min(index+1,#track)])
 if not a or not b then return end
 local result=Matrix();result:SetTranslation(LerpVector(fraction,a:GetTranslation(),b:GetTranslation()))
 result:SetAngles(LerpAngle(fraction,a:GetAngles(),b:GetAngles()))
 return result:GetTranslation(),Lerp(fraction,wa,wb),result
end
local function fitExecutionContacts(p,out,action,s)
 local victim=action.weapon:GetNW2Entity("HK.Target")
 local other=IsValid(victim) and states[victim]
 if not other then return end
 local hatchet = action.weapon:GetNW2String("HK.WeaponType") == "hatchet"
 local function contactTip(socket)
  if hatchet then
   return LocalToWorld(Vector(0, -5.8, 12.5), angle_zero, socket:GetTranslation(), socket:GetAngles())
  end

  return socket:GetTranslation() + socket:GetUp() * 16.6
 end
 for _,side in ipairs({"L","R"})do
  local hand=s.bones[side.."_Hand"];local source=hand and s.frames[hand];local actual=hand and out[hand]
  if source and actual then
   local knife=side=="R" and action.phase==2 and not action.environment and s.socket
   local sourcePoint=source:GetTranslation();local currentPoint=actual:GetTranslation()
   if knife then
    local originalSocket=source*s.socket;local actualSocket=actual*s.socket
    sourcePoint=contactTip(originalSocket)
    currentPoint=contactTip(actualSocket)
   end
   local target,weight,orientation=authoredContact(other,action,side)
   if not HalloweenKnifeContactTracks or not HalloweenKnifeContactTracks[action.sequence]then target,weight=pairedContact(other,sourcePoint)end
   if target then
    local desired=Matrix(actual)
    if orientation then
     if knife then desired=orientation*s.socket:GetInverse()else desired=Matrix(orientation)end
     desired:SetAngles(LerpAngle(weight,actual:GetAngles(),desired:GetAngles()))
     desired:SetTranslation(actual:GetTranslation())
     if knife then local socket=desired*s.socket;currentPoint=contactTip(socket) end
    end
    local correction=target-currentPoint
    if correction:Length()>24 then correction=correction:GetNormalized()*24 end
    local pole,poleWeight
    if (action.environmentID==35 or action.environmentID==1) and side=="L" then
     -- Branch/Rusty Impale share this source clip: keep the neck contact but let the gripping elbow
     -- hang below the shoulder, slightly outward from the torso.
     pole=Vector(0,0,-1)-Angle(0,action.yaw,0):Right()*.35
     local time=CurTime()-action.start
     poleWeight=weight*math.Clamp((time-.35)/.7,0,1)*math.Clamp((5-time)/.7,0,1)
    end
    fitArm(p,out,side,actual:GetTranslation()+correction*weight,desired,pole,poleWeight)
   end
  end
 end
end
-- These two source clips grip a taller donor neck. The visible citizen/rebel
-- neck is 4-8 units lower after retargeting. Correct only the left palm contact;
-- the knife arm, authored elbow pole and local wrist rotation stay independent.
local function fitWallPinNeckGrip(p,out,action,s)
 if not action.environment or action.phase~=2 or (action.environmentID~=8 and action.environmentID~=31)then return end
 local time=CurTime()-action.start
 local finish=action.environmentID==8 and 13.2 or 7.65
 local fade=action.environmentID==8 and 1 or .6
 local weight=math.Clamp(time/.4,0,1)*math.Clamp((finish-time)/fade,0,1)
 weight=weight*weight*(3-2*weight)
 if weight<=0 then return end
 local victim=action.weapon:GetNW2Entity("HK.Target")
 local other=IsValid(victim)and states[victim]
 if not other or not other.output or other.solvedFrame~=FrameNumber()then return end
 local neck=other.bones.Neck1 and other.output[other.bones.Neck1]
 local hand=s.bones.L_Hand
 if not neck or not hand or not out[hand]then return end
 -- Points lie on the visible palm and anterolateral neck skin, not the bone
 -- centres. Citizen and rebel model vertices were checked at the held poses.
 local palm=Vector(2,-.6,-1.5)*p:GetModelScale()
 local contact=neck*(Vector(1.3,-3.8,1.3)*victim:GetModelScale())
 local current=out[hand]*palm;local delta=contact-current
 if delta:Length()>12 then delta=delta:GetNormalized()*12 end
 local goal=current+delta*weight
 -- Account for the palm offset while the forearm turns. Supplying no hand
 -- orientation makes the hand follow that same rotation: no wrist twisting.
 for _=1,3 do fitArm(p,out,"L",out[hand]:GetTranslation()+goal-out[hand]*palm)end
end
function HalloweenKnifeAnimatedHead(p)
 local s=states[p];local i=s and s.bones.Head1
 local m=i and s.output and s.output[i]
 if m and CurTime()-(s.outputAt or 0)<.15 then return m:GetTranslation()end
end
local function weaponFor(p)
    if IsValid(p) and p.HKMyersNextbot and p:Alive() then
        local w = p:GetActiveWeapon()
        if IsValid(w) then return w end
    end
    local action=HalloweenKnifeAction and HalloweenKnifeAction(p)
    if action then return action.weapon end
    if IsValid(p) and p:Alive() and p:GetNW2Bool("HK.Shape",false) then
        local w=p:GetActiveWeapon()
        if IsValid(w) and w:GetClass()=="weapon_halloween_knife" then return w end
    end
    if not IsValid(p) or not p:IsPlayer() or not p:Alive() or p:InVehicle() or p:GetMoveType()~=MOVETYPE_WALK
        or p:WaterLevel()>=2 or p:Crouching() or not p:OnGround()
        or p:GetNW2Float("HalloweenKnife.StunUntil",0)>CurTime() then return end
    local w=p:GetActiveWeapon()
    if IsValid(w) and w:GetClass()=="weapon_halloween_knife" and w.GetThirdPersonActive
        and w:GetThirdPersonActive() then
        -- Bundled Myers now includes the same sequences on the server. Keep the
        -- native pose (and head hitbox) instead of replacing it only on clients.
        if w.HasOriginalAnimations and w:HasOriginalAnimations(p) and CurTime()-p:GetNW2Float("HK.ShapeRecoveredAt",-10)>.25 then return end
        return w
    end
end
local function remove(p)
    local s=states[p]
    if not s then return end
    local held=IsValid(p) and p:IsPlayer() and p:GetActiveWeapon()
    if IsValid(p) and IsValid(held) and p:Alive() and held:GetClass()=="weapon_halloween_knife"
        and s.shape~=p:GetNW2Bool("HK.Shape",false) and s.lastLocal and IsValid(s.donor) then
        local named={}
        for target,source in pairs(s.map)do named[s.donor:GetBoneName(source)]=s.lastLocal[target]end
        transitions[p]={time=CurTime(),poses=named}
    end
    if IsValid(p) and s.callback then p:RemoveCallback("BuildBonePositions",s.callback) end
    if IsValid(p) then p.HalloweenKnifeAttachment=nil;if s.originalBounds then p:SetRenderBounds(s.originalBounds[1],s.originalBounds[2])end end
    if IsValid(s.donor) then s.donor:Remove() end
    if IsValid(s.legs) then s.legs:Remove() end
    states[p]=nil
end
local fearSkeletons={}
local function fearLengths(model)
 if fearSkeletons[model] then return fearSkeletons[model]end
 local ref=ClientsideModel(model,RENDERGROUP_OTHER);if not IsValid(ref)then return {}end
 ref:SetNoDraw(true);if ref.SetLOD then ref:SetLOD(0)end
 ref:SetPos(vector_origin);ref:SetAngles(angle_zero);ref:ResetSequence(0);ref:SetCycle(0);ref:SetupBones()
 local lengths={}
 for i=0,ref:GetBoneCount()-1 do
  local parent=ref:GetBoneParent(i);local a=ref:GetBoneMatrix(i);local b=parent>=0 and ref:GetBoneMatrix(parent)
  if a and b then lengths[ref:GetBoneName(i)]=a:GetTranslation():Distance(b:GetTranslation())end
 end
 ref:Remove();fearSkeletons[model]=lengths;return lengths
end
local function solveBuild(p,count)
    local s=states[p]
    if not s or not s.ready or s.model~=p:GetModel() or not weaponFor(p) then return end
    if s.solvedFrame==FrameNumber() and s.output then
        for i,m in pairs(s.output)do if i<count and p:GetBoneName(i)~="__INVALIDBONE__" then p:SetBoneMatrix(i,m)end end
        return
    end
    local old, out={},{}
    for i=0,count-1 do local m=p:GetBoneMatrix(i);if m then old[i]=Matrix(m) end end
    local root=s.root
    if not old[root] then return end
    -- Bone lengths come from this player's current skeleton, not from Myers.
    local function length(a,b)
        if s.fearLengths and s.hierarchy.parents[a]==b then local n=s.fearLengths[p:GetBoneName(a)];if n then return n*(p.GetModelScale and p:GetModelScale() or 1)end end
        local profile=HalloweenKnifeClassicProfile
        if profile and p:GetModel()==profile.model and s.hierarchy.parents[a]==b then
            local value=profile.lengths[p:GetBoneName(a)]
            if value then return value*(p.GetModelScale and p:GetModelScale() or 1)end
        end
        return old[a] and old[b] and old[a]:GetTranslation():Distance(old[b]:GetTranslation()) or 0 end
    local leg=length(s.calf,s.thigh)+length(s.foot,s.calf)
    local scale=math.Clamp(leg/math.max(s.donorLeg,1),0.25,4)
    if not s.frames[root] then return end
    local rootMat=Matrix(s.frames[root]);local offset=rootMat:GetTranslation()-s.origin
    local pairedAction=HalloweenKnifeAction and HalloweenKnifeAction(p)
    if pairedAction and pairedAction.environment then
     local target=HalloweenKnifeEnvironment.BindProfile(s.model);local source=HalloweenKnifeEnvironment.BindProfile(s.rig)
     local a,b=target["ValveBiped.Bip01_L_Calf"],target["ValveBiped.Bip01_L_Foot"]
     local c,d=source["ValveBiped.Bip01_L_Calf"],source["ValveBiped.Bip01_L_Foot"]
     if a and b and c and d then scale=math.Clamp((a.pos:Length()+b.pos:Length())*p:GetModelScale()/math.max(c.pos:Length()+d.pos:Length(),1),.25,4)end
    end
    if pairedAction and (pairedAction.phase==2 or pairedAction.phase==3)then offset.z=offset.z*scale else offset=offset*scale end
    rootMat:SetTranslation(s.origin+offset)
    if pairedAction and pairedAction.environment and HalloweenKnifeEnvironment.RetargetBone then
        rootMat=HalloweenKnifeEnvironment.RetargetBone(s.model,s.rig,p:GetBoneName(root),rootMat,nil,p:GetModelScale()) or rootMat
    end
    out[root]=(pairedAction and pairedAction.phase==7) and old[root] or rootMat
    local function solve(i,depth)
        if out[i] then return out[i] end
        if depth>count or not old[i] then return end
        local name=p:GetBoneName(i)
        if pairedAction and pairedAction.phase==7 and string.find(name,"_[LR]_") and (string.find(name,"Thigh") or string.find(name,"Calf") or string.find(name,"Foot") or string.find(name,"Toe"))then out[i]=old[i];return out[i]end
        local parent=s.hierarchy.parents[i]
        local parentNew=parent>=0 and solve(parent,depth+1)
        local m=s.frames[i]
        if m and parentNew and s.frames[parent] then
            local delta=m:GetTranslation()-s.frames[parent]:GetTranslation()
            local result=Matrix(m)
            result:SetTranslation(parentNew:GetTranslation()+delta:GetNormalized()*length(i,parent))
            if pairedAction and pairedAction.environment and HalloweenKnifeEnvironment.RetargetBone then
                result=HalloweenKnifeEnvironment.RetargetBone(s.model,s.rig,name,m,parentNew,p:GetModelScale(),s.frames[parent]) or result
            end
            out[i]=result
        elseif parentNew and old[parent] then
            out[i]=pairedAction and pairedAction.environment and HalloweenKnifeEnvironment.BindChild(p,i,parentNew) or parentNew*old[parent]:GetInverse()*old[i]
        else out[i]=old[i] end
        return out[i]
    end
    for i=0,count-1 do solve(i,0)end
    local action=HalloweenKnifeAction and HalloweenKnifeAction(p)
    if action and action.phase==2 and (p:GetNW2Bool("HK.BloodExecution",false) or action.environment) and not action.victim then
        -- Retargeting different leg proportions must not lift Myers above the floor.
        local lowest
        for _,name in ipairs({"ValveBiped.Bip01_L_Foot","ValveBiped.Bip01_R_Foot"})do
            local i=p:LookupBone(name);local m=i and out[i]
            if m and (not lowest or m:GetTranslation().z<lowest.z)then lowest=m:GetTranslation()end
        end
        if lowest then
            local target=action.weapon:GetNW2Entity("HK.Target")
            local groundFilter={p,target}
            if action.environment then groundFilter[#groundFilter+1]=p:GetNW2Entity("HK.EnvNode")end
            local tr=util.TraceLine({start=Vector(lowest.x,lowest.y,p:GetPos().z+32),endpos=Vector(lowest.x,lowest.y,p:GetPos().z-48),filter=groundFilter,mask=MASK_SOLID})
            if tr.Hit and not tr.StartSolid and tr.HitNormal.z>.65 then
                local dz=math.Clamp(tr.HitPos.z+3*scale-lowest.z,-16,16)
                for _,m in pairs(out)do m:SetTranslation(m:GetTranslation()+Vector(0,0,dz))end
            end
        end
    end
    if action and not action.victim then
        local victim=action.weapon:GetNW2Entity("HK.Target")
        local m=IsValid(victim) and contactMatrix(victim,"Head1")
        local elapsed=CurTime()-action.start
        -- Keep the original paired cinematic arm trajectories. In particular,
        -- the unarmed scene is a body hold; do not redirect both arms to the head.
        local heldStab=action.phase==1 and action.stabbing
        if heldStab and IsValid(victim) and s.socket then
            local weight=HalloweenKnifeBloodStabWeight(elapsed)
            if heldStab then
                weight=math.Clamp((elapsed-.12)/.22,0,1)*math.Clamp((1.12-elapsed)/.38,0,1)
                weight=weight*weight*(3-2*weight)
            end
            local hand=p:LookupBone("ValveBiped.Bip01_R_Hand")
            local chest=victim:LookupBone("ValveBiped.Bip01_Spine2")
            local chestMatrix=contactMatrix(victim,"Spine2")
            if weight>0 and hand and out[hand] and chestMatrix then
                -- The knife mesh points along local +Z. Correct the complete hand
                -- and socket together, keeping the handle in the palm.
                local target=chestMatrix:GetTranslation()
                local socket=out[hand]*s.socket
                local delta=target-socket:GetTranslation()
                if delta:LengthSqr()>1 then
                    local direction=delta:GetNormalized()
                    local rotation=rotationBetween(socket:GetUp(),direction)
                    local desired=rotation*out[hand]
                    desired:SetTranslation(out[hand]:GetTranslation())
                    local offset=(desired*s.socket):GetTranslation()-desired:GetTranslation()
                    -- Blade length is 16.6 units; 10 outside the chest gives a
                    -- visible torso penetration without sending the tip to the head.
                    local position=target-direction*10-offset
                    desired:SetAngles(LerpAngle(weight,out[hand]:GetAngles(),desired:GetAngles()))
                    fitArm(p,out,"R",LerpVector(weight,out[hand]:GetTranslation(),position),desired)
                end
            end
        end
        if m and action.phase==1 then
            local neck=victim:LookupBone("ValveBiped.Bip01_Neck1")
            local neckMatrix=contactMatrix(victim,"Neck1")
            local hand=p:LookupBone("ValveBiped.Bip01_L_Hand")
            if neckMatrix and hand and out[hand] then
                local heldFor=CurTime()-p:GetNW2Float("HK.Start")+p:GetNW2Float("HK.EnterOffset",0)
                local weight=math.Clamp((heldFor-.2)/.3,0,1);weight=weight*weight*(3-2*weight)
                local target=neckMatrix:GetTranslation()-Angle(0,action.yaw,0):Forward()*3+Vector(0,0,2)
                local orientation=Matrix(out[hand])
                if not action.stabbing or not s.heldGripAngle then s.heldGripAngle=orientation:GetAngles()end
                if action.stabbing then orientation:SetAngles(s.heldGripAngle)end
                fitArm(p,out,"L",LerpVector(weight,out[hand]:GetTranslation(),target),orientation)
            end
        end
    end
    if action and not action.victim and (action.phase==2 or action.phase==3)then
        -- Keep the retargeted arm pose. Pulling every hand back to donor-world
        -- coordinates after floor/proportion correction twists the elbows and
        -- wrists. Only an actual scene contact may adjust an arm below.
        if originalEnvironmentArms(action)then fitWallPinNeckGrip(p,out,action,s)
        else fitExecutionContacts(p,out,action,s)end
        -- Motorcycle Crush keeps the authored arm swing while Myers approaches,
        -- then topples the bike with his foot. SteeringGrip bones describe the
        -- vehicle, not hand contacts in this clip; reaching for them distorted
        -- both arms throughout the approach (3.6-8.5 seconds).
    end
    if action and action.environment and not action.victim and not originalEnvironmentArms(action) and s.hand and out[s.hand] then
        local E=HalloweenKnifeEnvironment;local def=E.Catalog[action.environmentID]
        local time=CurTime()-action.start
        local victim=action.weapon:GetNW2Entity("HK.Target")
        local other=IsValid(victim) and states[victim]
        local impact=def and def.pinAt
        local region="Spine2";local socket,tip
        if def and (def.id==17 or def.id==26)then
            region="Head1"
            for _,part in ipairs(def.parts)do if part.headPinAt then
                impact=part.headPinAt
                for _,a in ipairs(part.track and part.track.attachments or {})do if a.actor=="Killer" and time>=a.start and time<a.stop then
                    local parent=E.AuthoredSocket(p,string.lower(a.socket),out)
                    if parent then
                        local localProp=E.TrackMatrix(part.track,time)
                        socket=parent*localProp;tip=socket*Vector(0,0,def.id==17 and -2.45 or 0)
                    end
                end end
                break
            end end
        elseif impact and s.socket then
            local name=p:GetBoneName(s.hand);local target,donor=E.BindProfile(s.model)[name],E.BindProfile(s.rig)[name]
            local hand=out[s.hand]
            if target and donor then hand=hand*target.rotation:GetInverse()*donor.rotation end
            socket=hand*s.socket;tip=socket:GetTranslation()+socket:GetUp()*16.6
        end
        if impact and tip and time<impact and other and other.output then
            local target=other.output[other.bones[region]]
            if target then
                local weight=math.Clamp((time-(impact-.55))/.4,0,1);weight=weight*weight*(3-2*weight)
                -- Umbrella only: HL2 Head1 is at the base of the skull. Aim
                -- the last strike inside the visible cranium, not the throat.
                local point=def.id==26 and target*(Vector(4.5,-2,0)*victim:GetModelScale()) or target:GetTranslation()
                local delta=(point-tip)*weight
                fitArm(p,out,"R",out[s.hand]:GetTranslation()+delta,out[s.hand])
            end
        end
        local releaseAt=def and (def.pinAt or ((def.id==17 or def.id==26) and impact))
        if releaseAt then
            local torso=s.bones.Spine2;local hip=s.bones.Pelvis
            local u,f,h=s.bones.R_UpperArm,s.bones.R_Forearm,s.bones.R_Hand
            if torso and out[torso] and u and f and h and out[u] and out[f] and out[h] then
                if time<releaseAt then
                    local inverse=out[torso]:GetInverse()
                    s.pinRelease={start=action.start,bones={[u]=inverse*out[u],[f]=inverse*out[f],[h]=inverse*out[h]},fingers={}}
                    for _,i in ipairs(s.hierarchy.children[h] or {})do
                        local parent=s.hierarchy.parents[i]
                        if string.find(p:GetBoneName(i),"Finger",1,true) and out[i] and out[parent]then
                            s.pinRelease.fingers[i]=out[parent]:GetInverse()*out[i]
                        end
                    end
                elseif s.pinRelease and s.pinRelease.start==action.start and hip and out[hip] then
                    -- The object stays at impact. Release the same grip and lower
                    -- the empty arm; the source's later knife adjustment no longer applies.
                    local shoulder=out[u]:GetTranslation()
                    for _,i in ipairs({u,f,h})do moveBranch(out,s.hierarchy,i,out[torso]*s.pinRelease.bones[i])end
                    -- The clavicle still follows the torso animation. Keep the
                    -- released arm attached to its current shoulder instead of
                    -- replaying the old shoulder position relative to Spine2.
                    local anchored=Matrix(out[u]);anchored:SetTranslation(shoulder)
                    moveBranch(out,s.hierarchy,u,anchored)
                    local weight=math.Clamp((time-releaseAt-.18)/.8,0,1);weight=weight*weight*(3-2*weight)
                    local facing=Angle(0,action.yaw,0)
                    local rest=out[hip]:GetTranslation()+facing:Right()*12+facing:Forward()*3-Vector(0,0,2)
                    fitArm(p,out,"R",LerpVector(weight,out[h]:GetTranslation(),rest))
                    -- Open the captured grip before withdrawing the empty hand.
                    -- Only local joint angles change; every finger keeps its length.
                    local opening=math.Clamp((time-releaseAt)/.4,0,1);opening=opening*opening*(3-2*opening)
                    for i=0,count-1 do
                        local grip=s.pinRelease.fingers[i];local parent=s.hierarchy.parents[i]
                        if grip and out[parent]then
                            local relaxed=E.BindChild(p,i,Matrix())
                            if relaxed then
                                local localPose=Matrix(grip)
                                localPose:SetAngles(LerpAngle(opening,grip:GetAngles(),relaxed:GetAngles()))
                                moveBranch(out,s.hierarchy,i,out[parent]*localPose)
                            end
                        end
                    end
                end
            end
        end
    end
    if action and action.environment and action.victim then
        HalloweenKnifeEnvironment.FitVictimFloor(p,out,action,s.frames)
    end
    if action and action.environment and action.victim then
        HalloweenKnifeEnvironment.FinishVictimHelpers(p,out)
    end
    if action and action.victim and action.phase == 2
        and (action.sequence == "hk59_h_sck_hatchet_05"
            or action.sequence == "hk59_h_sck_hatchet_bl_02") then
        local owner = action.weapon:GetOwner()
        local killer = IsValid(owner) and states[owner]
        local headIndex = killer and killer.bones.Head1
        local head = headIndex and killer.output and killer.output[headIndex]
        if head and CurTime() - (killer.outputAt or 0) < 0.15 then
            local center = head:GetTranslation()
            for _, side in ipairs({"L", "R"}) do
                local handIndex = s.bones[side .. "_Hand"]
                local hand = handIndex and out[handIndex]
                if hand then
                    local delta = hand:GetTranslation() - center
                    local distance = delta:Length()
                    -- Keep the palm outside the mask without moving the shoulder or changing limb lengths.
                    if distance < 9 and distance > 0.01 then
                        local target = center + delta * (9 / distance)
                        fitArm(p, out, side, target)
                    end
                end
            end
        end
    end
    if HalloweenKnifeFitExecutionFloor then HalloweenKnifeFitExecutionFloor(p,out,action)end
    if p.HKMyersNextbot and p.ApplyStalkerLook then p:ApplyStalkerLook(out) end
    for i=0,count-1 do
        local m=out[i]
        if m and old[i] and p:GetBoneName(i)~="__INVALIDBONE__" then
            -- Preserve model/bone scaling while replacing the animated pose.
            m:SetScale(action and action.environment and Vector(1,1,1)*p:GetModelScale() or old[i]:GetScale())
            p:SetBoneMatrix(i,m)
        end
    end
    if s.hand and out[s.hand] and s.socket then
        local hand=out[s.hand]
        if (action and action.environment) or (HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(weaponFor(p))) then
         local E=HalloweenKnifeEnvironment;local name=p:GetBoneName(s.hand)
         local target,donor=E.BindProfile(s.model)[name],E.BindProfile(s.rig)[name]
         if target and donor then hand=hand*target.rotation:GetInverse()*donor.rotation end
        end
        local socket=hand*s.socket
        p.HalloweenKnifeAttachment={Pos=socket:GetTranslation(),Ang=socket:GetAngles()}
    end
    if action and action.victim and action.phase>=1 and action.phase<=3 then
        local finalExecution = not action.loop and CurTime() >= action.start + action.duration * .99 and (action.phase == 2 or action.phase == 3)
        local pose={time=CurTime(),bones={},frozen=action.environment==true or finalExecution,environmentID=action.environmentID,facing=action.yaw}
        for i,m in pairs(out)do pose.bones[p:GetBoneName(i)]={pos=m:GetTranslation(),ang=m:GetAngles()}end
        p.HKHeldDeathPose=pose
    end
    s.output=out;s.outputAt=CurTime();s.solvedFrame=FrameNumber()
    s.applied=FrameNumber()
end
local function build(p,count)
    local s=states[p];if not s or s.inCallback then return end
    s.inCallback=true
    local ok,err=xpcall(function()solveBuild(p,count);if HalloweenKnifeFirstPersonHeadMask then HalloweenKnifeFirstPersonHeadMask(p)end end,debug.traceback)
    s.inCallback=false
    if not ok and CurTime()>(s.errorAt or 0)then s.errorAt=CurTime()+5;ErrorNoHalt("Halloween Knife retarget: "..tostring(err).."\n")end
end
local function prepare(p,w)
    -- Prevent the Classic model's walking-only shoulder callback from adding a
    -- second pose correction on top of an authored SWEP animation.
    local shoulders=MyersSkinClassicShoulderCallbacks and MyersSkinClassicShoulderCallbacks[p]
    if shoulders then shoulders.frame=FrameNumber();shoulders.blend=0 end
    local shape=p:GetNW2Bool("HK.Shape",false)
    local rig=shape and "models/halloween/shape_animation_rig.mdl" or "models/halloween/animation_rig.mdl"
    if p:GetNW2Int("HK.EnvID",0)>0 and p:GetNW2Int("HK.Phase",0)==2 and IsValid(p:GetNW2Entity("HK.ActionWeapon")) then rig="models/halloween/environment_rig_v36.mdl"end
    if p:GetNW2Int("HK.ExecutionCategory",0)==4 and p:GetNW2Int("HK.Phase",0)==2 and IsValid(p:GetNW2Entity("HK.ActionWeapon"))then rig="models/halloween/finishing_rig_v58.mdl"end
    local arsenal=HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(w)
    local action=HalloweenKnifeAction and HalloweenKnifeAction(p)
    if arsenal and not shape and ((action and string.StartWith(action.sequence,"hk59_")) or not action)then rig="models/halloween/weapons_rig_v64_combat.mdl"end
    if HalloweenMyersDoorAction and HalloweenMyersDoorAction(p) then rig="models/halloween/stalker_doors_v70.mdl" end
    local s=states[p]
    if s and s.rig~=rig then remove(p);s=nil end
    if s and s.model~=p:GetModel() then remove(p);s=nil end
    if not s then
        -- Resolve the current studio skeleton before caching indices. Citizens
        -- can acquire their final model after their entity first transmits.
        p:InvalidateBoneCache();p:SetupBones()
        local root=p:LookupBone(pelvis)
        local thigh=p:LookupBone("ValveBiped.Bip01_L_Thigh")
        local calf=p:LookupBone("ValveBiped.Bip01_L_Calf")
        local foot=p:LookupBone("ValveBiped.Bip01_L_Foot")
        if not root or not thigh or not calf or not foot then return end
        local donor=ClientsideModel(rig,RENDERGROUP_OTHER)
        if not IsValid(donor) then return end
        donor:SetNoDraw(true)
        s={rig=rig,shape=shape,donor=donor,model=p:GetModel(),root=root,thigh=thigh,calf=calf,foot=foot,
            hand=p:LookupBone("ValveBiped.Bip01_R_Hand"),map={},frames={},phase=0}
        for i=0,p:GetBoneCount()-1 do
            local d=donor:LookupBone(p:GetBoneName(i))
            if d then s.map[i]=d end
        end
        local previous=transitions[p];transitions[p]=nil
        if previous and CurTime()-previous.time<.4 then
            s.lastLocal={};s.transitionUntil=CurTime()+.30
            for i in pairs(s.map)do s.lastLocal[i]=previous.poses[p:GetBoneName(i)]end
        end
        s.hierarchy=hierarchy(p);s.bones={}
        for _,name in ipairs({"Head1","Neck1","Spine2","Spine1","Spine","Pelvis","L_UpperArm","L_Forearm","L_Hand","R_UpperArm","R_Forearm","R_Hand"})do s.bones[name]=p:LookupBone("ValveBiped.Bip01_"..name)end
        states[p]=s;s.callback=p:AddCallback("BuildBonePositions",build)
    end
    if s.frame==FrameNumber() then return end
    s.frame=FrameNumber();s.ready=false;s.solvedFrame=nil
    local action=HalloweenKnifeAction and HalloweenKnifeAction(p)
    action=(HalloweenMyersDoorAction and HalloweenMyersDoorAction(p)) or action
    s.fearLengths=action and (action.phase==7 or action.environment) and fearLengths(p:GetModel()) or nil
    local attack=w:GetAttack();local swinging=attack and w:GetSwingFinished()>CurTime()
    if action then p.HalloweenKnifeExpectedFinish=(action.phase==2 or action.phase==3) and action.start+action.duration or nil end
    local speed=p:GetVelocity():Length2D()
    if swinging and CurTime()>w:GetSwingStarted()+HalloweenKnifeAttackRecovery(attack) then swinging=false end
    local name=swinging and attack.sequence or w:GetLocomotionSequence(p,speed,s.sequence)
    if shape then
     local phase=p:GetNW2Int("HK.ShapePhase",2)
     if phase==1 then name="hk_shape_enter" elseif phase==3 then name="hk_shape_exit"
     elseif p:GetNW2Float("HK.ShapeDashEnd")>CurTime() then name="hk_shape_sprint"
     elseif speed<(s.sequence=="hk_shape_idle" and 12 or 5) then name="hk_shape_idle"
     elseif p:GetNW2Bool("HK.ShapeSprint") then name="hk_shape_run"
     else name="hk_shape_walk" end
    end
    local aiming = arsenal and w:GetThrowAiming() and not action and not shape
    local aimElapsed = aiming and math.max(0, CurTime() - w:GetThrowAimStarted()) or 0
    local aimEntering = aiming and aimElapsed < arsenal.aimEnterDuration
    if aiming then name = aimEntering and arsenal.aimEnterSequence or arsenal.aimSequence end
    if action then name=action.sequence end
    local hover=shape and not action and name=="hk_shape_idle"
    local hoverOffset,hoverRate
    s.hoverWeight,hoverOffset,hoverRate=HalloweenKnifeShapeHoverMotion(hover,s.hoverWeight,FrameTime(),CurTime())
    local dragSpeed=action and p:GetNW2Float("HK.DragSpeed",0) or 0
    local dragging=action and not action.stabbing and action.phase==1 and dragSpeed>1 and CurTime()-p:GetNW2Float("HK.Start")>=1.25
    local donor=s.donor
    local donorName=(hover or (shape and name=="hk_shape_walk")) and "hk_shape_run" or name
    if s.sequence~=name then
        -- Idle and fast flight share the airborne clip and preserve its current phase.
        if s.donorSequence~=donorName then
            local loops={hk_shape_run=true,hk_shape_walk=true,hk_shape_sprint=true}
            local keepPhase=shape and loops[s.donorSequence] and loops[donorName]
            donor:ResetSequence(donorName);s.phase=keepPhase and (s.phase or 0) or 0
        end
        s.sequence=name;s.donorSequence=donorName;s.motionRate=nil
    end
    local cycle
    if shape then
     local phase=p:GetNW2Int("HK.ShapePhase",2)
     if phase==1 or phase==3 then cycle=math.Clamp((CurTime()-p:GetNW2Float("HK.ShapePhaseStart"))/(phase==1 and HalloweenKnifeShapeConfig.enter or HalloweenKnifeShapeConfig.exit),0,.999)
     else
      local wanted=name=="hk_shape_walk" and .62 or hoverRate
      s.flightRate=Lerp(1-math.exp(-10*math.min(FrameTime(),.05)),s.flightRate or wanted,wanted)
      s.phase=(s.phase+FrameTime()*s.flightRate/math.max(donor:SequenceDuration(),.01))%1;cycle=s.phase
     end
    elseif action then cycle=(CurTime()-action.start)/action.duration;if action.loop then cycle=cycle%1 else cycle=math.Clamp(cycle,0,.999)end
    elseif aiming then
        cycle = aimEntering and math.Clamp(aimElapsed / arsenal.aimEnterDuration, 0, .999)
            or ((aimElapsed - arsenal.aimEnterDuration) / math.max(donor:SequenceDuration(), .01)) % 1
    elseif swinging then cycle=math.Clamp((CurTime()-w:GetSwingStarted())/attack.duration,0,0.999)
    else
        local targetRate=w:GetMotionRate(name,speed)
        local blend=1-math.exp(-10*math.min(FrameTime(),.05))
        s.motionRate=Lerp(blend,s.motionRate or targetRate,targetRate)
        local rate=s.motionRate
        s.phase=(s.phase+FrameTime()*rate/math.max(donor:SequenceDuration(),0.01))%1;cycle=s.phase
    end
    if HalloweenKnifeFootstepFrame then HalloweenKnifeFootstepFrame(p,w,name,cycle)end
    donor:SetPlaybackRate(0);donor:SetCycle(cycle)
    s.origin=p:GetPos()
    if shape then s.origin=s.origin+Vector(0,0,hoverOffset)end
    if action and action.victim and IsValid(w:GetOwner()) then
        s.origin=w:GetOwner():GetPos()
        if action.phase==1 then
            s.origin=s.origin+Angle(0,action.yaw,0):Forward()*30
            local entry=math.Clamp((CurTime()-p:GetNW2Float("HK.Start"))/.55,0,1)
            local blend=entry*entry*(3-2*entry)
            s.origin=LerpVector(blend,p:GetNW2Vector("HK.GrabFrom",p:GetPos()),s.origin)
            s.origin=s.origin+Vector(0,0,12*entry*entry*(3-2*entry))
        else
            local t=CurTime()-action.start
            local release=action.phase==2 and 4.5 or 10.5
            if (action and string.StartWith(action.sequence,"hk59_")) or p:GetNW2Int("HK.ExecutionCategory",0)==4 or p:GetNW2Bool("HK.BloodExecution",false) or p:GetNW2Int("HK.ExecutionVariant",1)>1 or p:GetNW2Int("HK.DownedVariant",0)>0 then release=-1 end
            local lift=1-math.Clamp((t-release)/1.0,0,1)
            s.origin=s.origin+Vector(0,0,7*lift)
        end
    end
    if action and action.environment then s.origin=p:GetNW2Vector("HK.EnvOrigin",p:GetPos())end
    -- A meshless animation rig contains every source bone, including both legs.
    local facing=action and action.yaw or w:GetBodyYaw()
    if action and action.environment then s.origin,facing=HalloweenKnifeEnvironment.ActorTransform(p,action)end
    if shape then
        s.shapeYaw=s.shapeYaw or facing
        s.shapeYaw=math.NormalizeAngle(s.shapeYaw+math.AngleDifference(facing,s.shapeYaw)*(1-math.exp(-18*math.min(FrameTime(),.05))))
        facing=s.shapeYaw
    end
    if action and action.victim and action.phase==1 then facing=facing+180 end
    s.facing=facing;s.lift=action and action.victim and s.origin.z-w:GetOwner():GetPos().z or 0
    donor:SetPos(s.origin);donor:SetAngles(Angle(0,facing,0))
    for _,n in ipairs({"ValveBiped.Bip01_Head1","ValveBiped.Bip01_Neck1"}) do
        local target=p:LookupBone(n);local source=donor:LookupBone(n)
        if target and source then donor:ManipulateBoneAngles(source,(action or shape) and angle_zero or p:GetManipulateBoneAngles(target),false) end
    end
    donor:InvalidateBoneCache();donor:SetupBones()
    for target,source in pairs(s.map) do
        local m=donor:GetBoneMatrix(source);s.frames[target]=m and Matrix(m) or nil
    end
    if not action and not shape and s.frames[s.root] then
        -- Combat motion belongs to the player hull, not an offset visual copy.
        local offset = s.frames[s.root]:GetTranslation() - s.origin
        offset.z = 0
        for _, matrix in pairs(s.frames) do
            matrix:SetTranslation(matrix:GetTranslation() - offset)
        end
    end
    if action and ((action.victim and action.phase==1) or action.phase==4 or action.phase==5 or action.phase==6 or action.phase==7) and s.frames[s.root] then
        -- The original entry also translates its root. The pair already supplies
        -- the approach, so applying both displacements throws the victim away.
        local offset=s.frames[s.root]:GetTranslation()-s.origin;offset.z=0
        for _,m in pairs(s.frames)do m:SetTranslation(m:GetTranslation()-offset)end
    end
    if action and (action.phase==4 or action.phase==5) then
        local low=math.huge
        for _,n in ipairs({"ValveBiped.Bip01_L_Foot","ValveBiped.Bip01_R_Foot"})do local i=p:LookupBone(n);if i and s.frames[i]then low=math.min(low,s.frames[i]:GetTranslation().z)end end
        if low<math.huge then
            local shift=Vector(0,0,s.origin.z+3.5-low)
            for _,m in pairs(s.frames)do m:SetTranslation(m:GetTranslation()+shift)end
        end
    end
    if dragging and not action.victim then
        if not IsValid(s.legs)then s.legs=ClientsideModel("models/halloween/animation_rig.mdl",RENDERGROUP_OTHER);s.legs:SetNoDraw(true);s.legs:ResetSequence("halloween_walk")end
        s.dragPhase=((s.dragPhase or 0)+FrameTime()*dragSpeed/w.WalkAnimationSpeed/math.max(s.legs:SequenceDuration(),.01))%1
        s.legs:SetPos(s.origin);s.legs:SetAngles(Angle(0,action.yaw,0));s.legs:SetCycle(s.dragPhase);s.legs:SetPlaybackRate(0);s.legs:InvalidateBoneCache();s.legs:SetupBones()
        local root=s.legs:GetBoneMatrix(s.map[s.root]);local offset=root and s.frames[s.root]:GetTranslation()-root:GetTranslation() or vector_origin
        for target,source in pairs(s.map)do
            local name=p:GetBoneName(target)
            if string.find(name,"_[LR]_") and (string.find(name,"Thigh")or string.find(name,"Calf")or string.find(name,"Foot")or string.find(name,"Toe"))then
                local m=s.legs:GetBoneMatrix(source);if m then m=Matrix(m);m:SetTranslation(m:GetTranslation()+offset);s.frames[target]=m end
            end
        end
    end
    if aiming and speed > 2 and s.frames[s.root] then
		if not IsValid(s.legs) then
			s.legs = ClientsideModel("models/halloween/aim_legs_v63.mdl", RENDERGROUP_OTHER)
			if IsValid(s.legs) then s.legs:SetNoDraw(true) end
		end
		if IsValid(s.legs) then
			local velocity = p:GetVelocity()
			local delta = math.NormalizeAngle(velocity:Angle().y - facing)
			local direction = math.floor((delta + 22.5) / 45) % 8 + 1
			local walkSequence = s.legs:LookupSequence("hk63_k_aim_walk_" .. AIM_DIRECTIONS[direction])
			if s.legs:GetSequence() ~= walkSequence then
				s.legs:ResetSequence(walkSequence)
				s.aimLegBlend = CurTime()
				s.aimLegPrevious = s.aimLegFrames
			end
			local duration = math.max(s.legs:SequenceDuration(), 0.01)
			local rate = speed / HalloweenKnifeArsenal.AimWalkSpeeds[AIM_DIRECTIONS[direction]]
			s.aimLegCycle = ((s.aimLegCycle or 0) + FrameTime() * rate / duration) % 1
			s.legs:SetPos(s.origin)
			s.legs:SetAngles(Angle(0, facing, 0))
			s.legs:SetPlaybackRate(0)
			s.legs:SetCycle(s.aimLegCycle)
			s.legs:InvalidateBoneCache()
			s.legs:SetupBones()
			local rootIndex = s.legs:LookupBone(pelvis)
			local rootMatrix = rootIndex and s.legs:GetBoneMatrix(rootIndex)
			if rootMatrix then
				local offset = s.frames[s.root]:GetTranslation() - rootMatrix:GetTranslation()
				local weight = math.Clamp((CurTime() - (s.aimLegBlend or 0)) / 0.15, 0, 1)
				local legFrames = {}
				for target in pairs(s.map) do
					local boneName = p:GetBoneName(target)
					if boneName:find("_[LR]_") and (boneName:find("Thigh") or boneName:find("Calf")
						or boneName:find("Foot") or boneName:find("Toe")) then
						local source = s.legs:LookupBone(boneName)
						local matrix = source and s.legs:GetBoneMatrix(source)
						if matrix then
							matrix = Matrix(matrix)
							matrix:SetTranslation(matrix:GetTranslation() + offset)
							local old = s.aimLegPrevious and s.aimLegPrevious[target]
							if old and weight < 1 then
								local position, angles = WorldToLocal(matrix:GetTranslation(), matrix:GetAngles(), s.origin, Angle(0, facing, 0))
								position, angles = LocalToWorld(LerpVector(weight, old.pos, position), LerpAngle(weight, old.ang, angles), s.origin, Angle(0, facing, 0))
								matrix:SetTranslation(position)
								matrix:SetAngles(angles)
							end
							local position, angles = WorldToLocal(matrix:GetTranslation(), matrix:GetAngles(), s.origin, Angle(0, facing, 0))
							legFrames[target] = {pos = position, ang = angles}
							s.frames[target] = matrix
						end
					end
				end
				s.aimLegFrames = legFrames
			end
		end
    end
    local socket=donor:LookupBone("halloween_weapon")
    local hand=s.hand and s.map[s.hand] and donor:GetBoneMatrix(s.map[s.hand])
    local socketMatrix=socket and donor:GetBoneMatrix(socket)
    s.socket=hand and socketMatrix and hand:GetInverse()*socketMatrix or nil
    if arsenal and not action and not swinging and not aiming then
        s.socket = Matrix()
        if w:GetNW2String("HK.WeaponType") == "hatchet" then
            s.socket:SetTranslation(Vector(3.1499531,-1.4257475,-0.3006630))
            s.socket:SetAngles(Angle(176.9104782,67.9163617,11.0266284))
        else
            s.socket:SetTranslation(Vector(1.8215584,-1.5114653,13.0043774))
            s.socket:SetAngles(Angle(177.8479763,67.7968948,7.2513728))
        end
        if w:GetNW2String("HK.WeaponType") == "pickaxe" then
            local gripRotation = Matrix()
            gripRotation:SetAngles(Angle(0,180,0))
            s.socket = s.socket * gripRotation
        end
    end
    if action and not action.victim and action.sequence=="hk_throat" then
        s.socket=Matrix();s.socket:SetTranslation(Vector(2.9304,-1.5209,-.3426));s.socket:SetAngles(Angle(176.9139,67.9197,11.0275))
    end
    if action and not action.victim and action.phase==2 and not action.environment and not string.StartWith(action.sequence,"hk59_") and s.socket then
        -- UE weapon translation is authored for its source hand proportions.
        -- Anchor the Source knife handle in the retargeted palm while keeping
        -- the scene's animated orientation, including reverse-grip stabs.
        s.socket:SetTranslation(Vector(2.9304,-1.5209,-.3426))
    end
    -- Blend pose changes in actor-local space, preserving movement and bone lengths.
    local poseKey=name..":"..tostring(action and p:GetNW2Float("HK.Start") or (swinging and w:GetAttackSerial() or 0))
    if s.poseKey~=poseKey then s.poseKey=poseKey;s.blendFrom=s.lastLocal;s.blendStarted=CurTime()end
    s.blendDuration=(shape or (s.transitionUntil or 0)>CurTime()) and .24 or (swinging and attack.blendIn or (not action and .24 or .12))
    local t=math.Clamp((CurTime()-(s.blendStarted or 0))/s.blendDuration,0,1);t=t*t*t*(t*(t*6-15)+10)
    local actorOrigin=p:GetPos();local actorAngle=Angle(0,facing,0);local localFrames={}
    for i,m in pairs(s.frames)do
        local pos,ang=WorldToLocal(m:GetTranslation(),m:GetAngles(),actorOrigin,actorAngle)
        local prev=s.blendFrom and s.blendFrom[i]
        if prev and t<1 then pos=LerpVector(t,prev.pos,pos);ang=LerpAngle(t,prev.ang,ang)end
        localFrames[i]={pos=pos,ang=ang}
        if prev and t<1 then
            local worldPos,worldAng=LocalToWorld(pos,ang,actorOrigin,actorAngle);m:SetTranslation(worldPos);m:SetAngles(worldAng)
        end
    end
    if shape and HalloweenKnifeShapePassageOffset then
        local offset=HalloweenKnifeShapePassageOffset(p)
        for _,m in pairs(s.frames)do m:SetTranslation(m:GetTranslation()+offset)end
    end
    -- Animated bones can leave the NPC's stationary hull. Include the visible
    -- pose in culling bounds before the renderer decides whether to draw it.
    if action then
        if not s.originalBounds then local low,high=p:GetRenderBounds();s.originalBounds={Vector(low),Vector(high)}end
        local low,high=p:GetPos()-Vector(32,32,32),p:GetPos()+Vector(32,32,96)
        local function includePose(pose)
            for _,matrix in pairs(pose or {})do
                local pos=matrix:GetTranslation()
                low.x=math.min(low.x,pos.x-24);low.y=math.min(low.y,pos.y-24);low.z=math.min(low.z,pos.z-24)
                high.x=math.max(high.x,pos.x+24);high.y=math.max(high.y,pos.y+24);high.z=math.max(high.z,pos.z+24)
            end
        end
        includePose(s.frames);includePose(s.output)
        p:SetRenderBoundsWS(low,high)
    elseif s.originalBounds then
        p:SetRenderBounds(s.originalBounds[1],s.originalBounds[2]);s.originalBounds=nil
    end
    s.lastLocal=localFrames
    local a,b,c=s.frames[s.thigh],s.frames[s.calf],s.frames[s.foot]
    if a and b and c then s.donorLeg=a:GetTranslation():Distance(b:GetTranslation())+b:GetTranslation():Distance(c:GetTranslation());s.ready=true end
end
local function prepareVictim(w)
    local victim=IsValid(w) and w:GetNW2Entity("HK.Target")
    if not IsValid(victim) then return end
    local action=HalloweenKnifeAction(victim)
    if not action then return end
    prepare(victim,w)
    local state=states[victim]
    if state and state.ready and state.solvedFrame~=FrameNumber() and not state.inCallback then
        victim:InvalidateBoneCache();victim:SetupBones()
    end
end
-- Temple's knife can draw before its owner on a different render pass. Reapply
-- this scene's solved bones before the weapon reads the visible right hand.
function HalloweenKnifeEnsureTemplePose(p,w)
    if not IsValid(p) or not IsValid(w) then return end
    local action=HalloweenKnifeAction(p)
    if not action or not action.environment or action.environmentID~=3 or action.victim or action.weapon~=w then return end
    prepareVictim(w);prepare(p,w)
    local state=states[p]
    if not state or not state.ready or state.model~=p:GetModel() or state.inCallback then return end
    p:InvalidateBoneCache();p:SetupBones()
    if state.solvedFrame==FrameNumber()then return state end
end
function HalloweenKnifePrepareNextbot(p)
    if not IsValid(p) or not p.HKMyersNextbot then return end
    local w = weaponFor(p)
    if not IsValid(w) then remove(p) return end
    prepareVictim(w)
    prepare(p, w)
    if states[p] and states[p].applied ~= FrameNumber() then p:InvalidateBoneCache() end
end
hook.Add("PrePlayerDraw","HalloweenKnife.Retarget",function(p)
    if HS2_IsEmoting and HS2_IsEmoting(p) then remove(p) return end
    local w=weaponFor(p)
    if w then
        local action=HalloweenKnifeAction(p)
        if action and not action.victim then prepareVictim(w)end
        prepare(p,w)
        if states[p] and states[p].applied~=FrameNumber()then p:InvalidateBoneCache()end
    else remove(p)end
end)
hook.Add("Think","HalloweenKnife.RetargetCleanup",function()
    -- Only connected victims need a donor. Do not scan every NPC each frame.
    for _,p in ipairs(player.GetAll())do
        local w=p:GetNW2Entity("HK.ActionWeapon")
        if IsValid(w) and w:GetClass()=="weapon_halloween_knife" and not p:GetNW2Bool("HK.Victim",false)then prepareVictim(w)end
    end
    for p,ending in pairs(HalloweenKnifeFrightened or {})do
        if not IsValid(p) or CurTime()>ending then HalloweenKnifeFrightened[p]=nil
        else local w=weaponFor(p);if w then prepare(p,w);local s=states[p];if s and s.ready and s.solvedFrame~=FrameNumber() and not s.inCallback then p:InvalidateBoneCache();p:SetupBones()end end end
    end
    for p,s in pairs(states)do if not weaponFor(p) or p:GetModel()~=s.model then remove(p)end end
end)
hook.Add("HalloweenKnifeStopped","HalloweenKnife.RetargetStop",remove)
hook.Add("EntityRemoved","HalloweenKnife.RetargetRemoved",remove)
hook.Add("ShutDown","HalloweenKnife.RetargetShutdown",function()for p in pairs(states) do remove(p) end end)
HalloweenKnifeRetargetCleanup=function()for p in pairs(states) do remove(p) end end
-- Read-only diagnostic for the local validation fixture.
HalloweenKnifeRetargetState=function(p)return states[p]end


hook.Add("PreDrawViewModel","HalloweenKnife.HideCapturedViewmodel",function()local a=HalloweenKnifeAction(LocalPlayer());if a and a.victim then return true end end)
