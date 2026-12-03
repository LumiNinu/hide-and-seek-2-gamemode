if SERVER then AddCSLuaFile()end
-- One reusable entity type per catalog entry. Author: crei.k

local E=HalloweenKnifeEnvironment

local cord=CLIENT and Material("models/halloween_environment/phone_cord_v41")

local function configurePartModel(model,part)
 -- Appearance and sequence IDs do not need to be sent to the engine again on
 -- every camera pass. Values are checked so live catalog edits still apply.
 if model.HKConfigurationModel~=part.model then
  model.HKConfigurationModel=part.model;model.HKConfiguredMaterial=nil
  model.HKConfiguredSubmaterials={};model.HKConfiguredSequenceName=nil
 end
 local material=part.material or ""
 if model.HKConfiguredMaterial~=material then
  model:SetMaterial(material);model.HKConfiguredMaterial=material
 end
 for slot,value in pairs(part.submaterials or {})do
  local index=tonumber(slot)
  if model.HKConfiguredSubmaterials[index]~=value then
   model:SetSubMaterial(index,value);model.HKConfiguredSubmaterials[index]=value
  end
 end
 local name=part.animated and "execute" or "idle"
 if model.HKConfiguredSequenceName~=name or (model.HKConfiguredSequence or -1)<0 then
  model.HKConfiguredSequence=model:LookupSequence(name);model.HKConfiguredSequenceName=name
 end
 return model.HKConfiguredSequence
end

for id,def in pairs(E.Catalog)do

 local pickBoxes={};local pickMin=Vector(math.huge,math.huge,math.huge);local pickMax=-pickMin
 for _,hull in ipairs(def.pickHulls or {})do
  local low=Vector(math.huge,math.huge,math.huge);local high=-low
  for _,v in ipairs(hull)do for axis,key in ipairs({"x","y","z"})do low[key]=math.min(low[key],v[axis]);high[key]=math.max(high[key],v[axis])end end
  pickBoxes[#pickBoxes+1]={low,high}
  for _,key in ipairs({"x","y","z"})do pickMin[key]=math.min(pickMin[key],low[key]);pickMax[key]=math.max(pickMax[key],high[key])end
 end

 local ENT={Type="anim",Base="base_anim",PrintName=id==28 and "Car - Hood / Trunk Slam" or def.name,Category="Halloween - Environment",Spawnable=id~=29,AdminOnly=false,Author="crei.k",EnvironmentID=id,RenderGroup=RENDERGROUP_BOTH}

 function ENT:Initialize()

  if SERVER then

   self:SetModel("models/hunter/blocks/cube025x025x025.mdl");self:SetNoDraw(false)
   self:SetNW2Int("HK.PlacementVersion",44)

   local hulls={}
   for _,points in ipairs(def.pickHulls or {})do
    local hull={};for _,point in ipairs(points)do hull[#hull+1]=Vector(unpack(point))end;hulls[#hulls+1]=hull
   end
   self:SetSolid(SOLID_VPHYSICS)
   if #hulls>0 then self:PhysicsInitMultiConvex(hulls);self:EnableCustomCollisions(true)
   else self:PhysicsInitBox(Vector(-8,-8,0),Vector(8,8,4))end

   self:SetMoveType(MOVETYPE_VPHYSICS);self:SetSolid(SOLID_VPHYSICS)

   self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)

   local phys=self:GetPhysicsObject();if IsValid(phys)then phys:EnableMotion(false)end

  else self.HKParts={};self:SetRenderBounds(Vector(-600,-600,-300),Vector(600,600,math.max(600,def.renderHeight or 0)));self:EnableCustomCollisions(true)end
  if #pickBoxes>0 then self:SetCollisionBounds(pickMin,pickMax)end

  E.Nodes[self]=true

 end

 function ENT:SpawnFunction(p,tr,class)

  if not IsValid(p) or not tr.Hit then return end

  local obj=ents.Create(class);if not IsValid(obj)then return end

  local pos,yaw=tr.HitPos+tr.HitNormal*.2,p:EyeAngles().y

  if def.wallDistance then

   if math.abs(tr.HitNormal.z)>.25 then obj:Remove();p:ChatPrint(HS2_TR("Установи эту казнь у вертикальной стены.", "Place this execution against a vertical wall.", "Coloque esta execução contra uma parede vertical.", "Coloca esta ejecución contra una pared vertical."));return end

   yaw=(-tr.HitNormal):Angle().y-(def.wallYaw or 0)
   local offset=def.wallPlane and Vector(unpack(def.wallPlane)) or Vector(def.wallDistance,0,0);offset:Rotate(Angle(0,yaw,0));pos=tr.HitPos-offset

   local floor=util.TraceLine({start=pos+Vector(0,0,16),endpos=pos-Vector(0,0,512),filter=p,mask=MASK_SOLID})

   if floor.Hit then pos.z=floor.HitPos.z+.2 end

  end

  -- Map-wall placement is authored around the actor root. Free-standing
  -- scenery instead spawns directly under the crosshair like an ordinary prop.
  local offset=def.pickupOffset and Vector(unpack(def.pickupOffset)) or vector_origin
  offset:Rotate(Angle(0,yaw,0))
  obj:SetPos(def.wallDistance and pos+offset or pos);obj:SetAngles(Angle(0,yaw,0));obj:Spawn();obj:Activate()

  obj:SetCreator(p);E.GroundNode(obj);if E.PlacementClear and not E.PlacementClear(obj,p)then obj:Remove();p:ChatPrint(HS2_TR("Недостаточно места для этой казни. Выбери потолок повыше или включи прохождение сквозь стены.", "Not enough room for this execution. Choose a higher ceiling or enable wall clipping.", "Não há espaço suficiente para esta execução. Escolha um teto mais alto ou ative o recorte de paredes.", "No hay espacio suficiente para esta ejecución. Elige un techo más alto o activa el recorte de paredes."));return end;return obj

 end

 if CLIENT then

  -- Client traces use the visible assembly too, without a second simulated
  -- physics object fighting the server's physgun movement.
  function ENT:TestCollision(start,delta,isbox,extents)
   local best;local pad=isbox and extents or vector_origin
   for _,box in ipairs(pickBoxes)do
    local hit,normal,fraction=util.IntersectRayWithOBB(start,delta,self:GetPos(),self:GetAngles(),box[1]-pad,box[2]+pad)
    if hit and (not best or fraction<best.Fraction)then best={HitPos=hit,Normal=normal,Fraction=fraction}end
   end
   return best or false
  end

  function ENT:DrawTranslucent()

   if E.DrawFire then E.DrawFire(self,E.Catalog[self.EnvironmentID])end
   local weapon=LocalPlayer():GetActiveWeapon()
   if def.wallDistance and IsValid(weapon) and weapon:GetClass()=="weapon_physgun" then
    local pos=E.InteractionPoint(self,def)
    render.SetColorMaterial();render.DrawWireframeSphere(pos,7,16,8,Color(100,200,255),false)
   end

  end

  function ENT:Draw()

   if LocalPlayer():GetPos():DistToSqr(self:GetPos())>6000^2 then return end

   self.HKParts=self.HKParts or {}

   local def=E.Catalog[self:GetNW2Int("HK.EnvVariant",self.EnvironmentID)] or E.Catalog[self.EnvironmentID];local active=IsValid(self:GetNW2Entity("HK.EnvUser"))

   local elapsed=self:GetNW2Float("HK.EnvElapsed",0)

   local time=active and math.max(0,CurTime()-self:GetNW2Float("HK.EnvStart",0)) or elapsed

   local stamp=self:GetNW2Float("HK.EnvStart",0)
   if E.UpdateBreaks then E.UpdateBreaks(self,def,time,active,stamp)end

   if self.HKAttachmentStamp~=stamp then self.HKAttachmentStamp=stamp;self.HKAttachmentOffsets={};self.HKPreviousFrames={};self.HKFinalFrames={};self.HKDrops={};self.HKHeadPins={}end

   local origin,yaw=E.SceneFrame(self,def.id)

   local root=Matrix();root:SetTranslation(origin+Vector(0,0,def.sceneLift or 0));root:SetAngles(Angle(0,yaw,0))

   local frames={};local visiting={};local prepared={};local prepare

   local function transform(i)

    if frames[i]then return frames[i]end

    if not active and elapsed>0 and self.HKFinalFrames[i]then frames[i]=root*self.HKFinalFrames[i];return frames[i]end

    local part=def.parts[i];if not part or visiting[i]then return root end;visiting[i]=true

    local parent=part.parent and transform(part.parent) or root

    local originalParent=parent;local attachment

    if active and part.track then

     for _,a in ipairs(part.track.attachments or {})do

      if time>=a.start and time<a.stop then

       local owner=self:GetNW2Entity("HK.EnvUser");local actor=owner

       if a.actor=="Human" and IsValid(owner)then local w=owner:GetActiveWeapon();actor=IsValid(w) and w:GetNW2Entity("HK.Target")end

       if a.actor=="Human" or a.actor=="Killer" then

        local socket=E.SocketMatrix(actor,a.socket)

        if socket then parent=socket;attachment=a end

       elseif a.socket==""then parent=root;attachment=a end

       break

      end

     end

    end

    if part.parent and part.socket then

     prepare(part.parent,true)

     local model=self.HKParts[part.parent];local bone=IsValid(model) and model:LookupBone(part.socket)

     local m=IsValid(model) and E.PropSocket and E.PropSocket(model,part.socket,time) or bone and model:GetBoneMatrix(bone);if m then parent=m end

    end

    local m

    local rest=part.restUntil and time<part.restUntil
    if part.track and part.track.channels and not rest then m=E.TrackMatrix(part.track,time)

    else m=Matrix();m:SetTranslation(part.pos);m:SetAngles(part.ang);m:SetScale(part.scale)end

    if part.track and part.track.channels and not rest and not attachment and part.trackRootZ then m:SetTranslation(m:GetTranslation()+Vector(0,0,part.trackRootZ))end

    if def.id==4 and part.name=="SM_BurningStake" and attachment and attachment.actor=="Human" and attachment.keepWorld then
     -- The last stab is already in the victim. Retain that exact rendered
     -- transform when the hand releases, rather than reusing hand-space keys
     -- as spine-space coordinates and moving the stake beside the body.
     local cached=self.HKAttachmentOffsets[i]
     if not cached or cached.start~=attachment.start then
      local previous=self.HKPreviousFrames[i]
      if not previous and E.NativeSocket then
       local last=E.NativeSocket(self,def,"Killer","weapon_r",attachment.start-.001)
       if last then previous=last*E.TrackMatrix(part.track,attachment.start-.001)end
      end
      cached={start=attachment.start,offset=parent:GetInverse()*(previous or parent*m)}
      self.HKAttachmentOffsets[i]=cached
     end
     m=cached.offset
    elseif attachment and attachment.keepWorld and not (part.track and part.track.channels)then

     local cached=self.HKAttachmentOffsets[i]

     if not cached or cached.start~=attachment.start then

      local native=E.NativeSocket and E.NativeSocket(self,def,attachment.actor,attachment.socket,math.max(0,attachment.start))

      local previous=native and originalParent*m or self.HKPreviousFrames[i] or originalParent*m

      cached={start=attachment.start,offset=(native or parent):GetInverse()*previous};self.HKAttachmentOffsets[i]=cached

     end

     m=cached.offset

    end

    if part.breakOffset and time>=part.showAfter then
     local shift=Vector(unpack(part.breakOffset))*math.Clamp((time-part.showAfter)/.35,0,1);m:SetTranslation(m:GetTranslation()+shift)
    end
    local posed=parent*m
    if def.id==4 and part.pickupLift and part.restUntil and time>=part.restUntil then
     -- Campfire stake rests on top of the ash, then eases into its native
     -- hand track over the pickup's first quarter second.
     local pickup=math.Clamp((time-part.restUntil)/.25,0,1);pickup=pickup*pickup*(3-2*pickup)
     posed:SetTranslation(posed:GetTranslation()+Vector(0,0,part.pickupLift*(1-pickup)))
    end
    frames[i]=(E.HeadPinMatrix and E.HeadPinMatrix(self,def,part,i,posed,time)) or (E.FallMatrix and E.FallMatrix(self,def,part,i,originalParent*m,time)) or posed;visiting[i]=nil;return frames[i]

   end

   prepare=function(i,forSocket)

    if prepared[i]then return end

    local part=def.parts[i];if not part then return end

    if not part.model then
     if IsValid(self.HKParts[i])then self.HKParts[i]:Remove();self.HKParts[i]=nil end
     return
    end
    if part.hidden and not forSocket then return end

    prepared[i]=true

    if part.model then

     local model=self.HKParts[i]

     if not IsValid(model)then model=ClientsideModel(part.model,RENDERGROUP_BOTH);self.HKParts[i]=model;if IsValid(model)then model:SetNoDraw(true)end end

     if IsValid(model)then

      if model:GetModel()~=part.model then model:SetModel(part.model);model.HKWarmup=0;model.HKConfigurationModel=nil end

      -- Animated prop clips already carry their complete cinematic root motion.

      local m=part.animated and root or transform(i);local changed=model:GetPos():DistToSqr(m:GetTranslation())>.001;model:SetPos(m:GetTranslation())

      local orientation=Matrix(m);if not part.animated then orientation:Rotate(Angle(0,-90,0))end;model:SetAngles(orientation:GetAngles())

      local size=m:GetScale()

      -- Static SMD vertices are rotated by StudioMDL; scale in that same basis.

      if not part.animated then size=Vector(size.y,size.x,size.z)end

      local scale=Matrix();scale:SetScale(size);model:EnableMatrix("RenderMultiply",scale)

      local seq=configurePartModel(model,part)

      if seq>=0 then if model:GetSequence()~=seq then model:ResetSequence(seq)end;model:SetCycle(part.animated and math.Clamp(time/part.animated,0,.999) or 0);model:SetPlaybackRate(0)end

      model.HKWarmup=(model.HKWarmup or 0)+1

      if active or changed or model.HKWarmup<4 or model.HKPreparedStamp~=stamp then model:InvalidateBoneCache();model:SetupBones();model.HKPreparedStamp=stamp end
      if def.id==6 and part.name=="sk_Motorcycle_01" then
       self.HKPropGrips={stamp=stamp,time=CurTime()}
       for side,boneName in pairs({R="SteeringGrip_l",L="SteeringGrip_r"})do
        local bone=model:LookupBone(boneName);local pose=bone and model:GetBoneMatrix(bone)
        if pose then self.HKPropGrips[side]=pose:GetTranslation()end
       end
      end
      if part.neckFit and active and time>6 then
       local owner=self:GetNW2Entity("HK.EnvUser");local w=IsValid(owner) and owner:GetActiveWeapon();local victim=IsValid(w) and w:GetNW2Entity("HK.Target")
       local state=IsValid(victim) and HalloweenKnifeRetargetState(victim)
       local neck=IsValid(victim) and victim:LookupBone("ValveBiped.Bip01_Neck1");local target=neck and state and state.output and state.output[neck]
       if target then
        local nearest,dist
        for b=2,11 do local bm=model:GetBoneMatrix(b);if bm then local q=bm:GetTranslation();local dd=q:DistToSqr(target:GetTranslation());if not dist or dd<dist then dist=dd;nearest=q end end end
        if nearest then local weight=math.Clamp((time-6)/.6,0,1)*math.Clamp((27-time)/1,0,1);local delta=(target:GetTranslation()-nearest)*weight
         if delta:Length()>12 then delta=delta:GetNormalized()*12 end
         model:SetPos(model:GetPos()+delta);model:InvalidateBoneCache();model:SetupBones()
        end
       end
      end

     end

    end

   end

   for i in ipairs(def.parts)do prepare(i)end

   local red,green,blue=render.GetColorModulation();render.SetColorModulation(red*.7,green*.7,blue*.7)

   for i,part in ipairs(def.parts)do

    local model=self.HKParts[i]

    local pin=self.HKHeadPins and self.HKHeadPins[i]
    if part.model and IsValid(model) and not (pin and pin.transferred) and not part.hidden and (not part.showAfter or time>=part.showAfter) and (not part.hideAfter or time<part.hideAfter) then
     local lighting=model:WorldSpaceCenter()
     if part.animated then
      local bone=model:LookupBone("end_receiver") or 0;local bm=model:GetBoneMatrix(bone)
      if bm then lighting=bm:GetTranslation()end
     end
     render.SetLightingOrigin(lighting)
     local tint=part.tint or {1,1,1};render.SetColorModulation(red*.7*tint[1],green*.7*tint[2],blue*.7*tint[3]);model:DrawModel()
     render.SetLightingOrigin(self:GetPos())
    end

   end

   render.SetColorModulation(red,green,blue)
   if def.pinAt and time>=def.pinAt then
    -- Freeze exactly the last displayed blade matrix. An authored donor socket
    -- is a different pose and would visibly move/rotate an already embedded knife.
     if not self.HKPinPose then self.HKPinPose=self.HKLastKnife or (E.GetSavedPinPose and E.GetSavedPinPose(self))end
     if self.HKPinPose then
      if E.StorePinPose then E.StorePinPose(self,stamp,self.HKPinPose)end
     if not IsValid(self.HKPinnedKnife)then self.HKPinnedKnife=ClientsideModel("models/halloween/w_knife.mdl");self.HKPinnedKnife:SetNoDraw(true)end
     local base=Matrix();base:SetTranslation(self:GetPos());base:SetAngles(self:GetAngles())
     local m=base*self.HKPinPose;self.HKRenderedKnifeMatrix=Matrix(m);self.HKPinnedKnife:SetPos(m:GetTranslation());self.HKPinnedKnife:SetAngles(m:GetAngles());self.HKPinnedKnife:DrawModel()
    end
   end

   if def.id==9 then

    local phone,mount=self.HKParts[3],self.HKParts[4]

    if IsValid(phone) and IsValid(mount)then

     local bone=phone:LookupBone("reverse_cable_02");local m=bone and phone:GetBoneMatrix(bone)

     if m then

      local a=mount:WorldSpaceCenter()-Vector(0,0,4);local b=m:GetTranslation();local old=a

      render.SetMaterial(cord)

      for i=1,16 do local f=i/16;local q=LerpVector(f,a,b)-Vector(0,0,math.sin(f*math.pi)*math.min(a:Distance(b)*.12,6));render.DrawBeam(old,q,.22,(i-1)/16,f,Color(175,150,110));old=q end

     end

    end

   end

   self.HKPreviousFrames=frames;self.HKPreviousTime=time

   if active then local inverse=root:GetInverse();for i,m in pairs(frames)do self.HKFinalFrames[i]=inverse*m end end

  end

 end

 function ENT:OnRemove()

  E.Nodes[self]=nil

  if CLIENT then for _,m in pairs(self.HKParts or {})do if IsValid(m)then m:Remove()end end;if IsValid(self.HKPinnedKnife)then self.HKPinnedKnife:Remove()end

  else local user=self:GetNW2Entity("HK.EnvUser");local w=IsValid(user) and user:GetActiveWeapon();if IsValid(w) and w.HKGrab and w.HKGrab.environment==self then HalloweenKnifeRelease(w)end end

 end

 if SERVER then
  function ENT:PreEntityCopy()
   duplicator.StoreEntityModifier(self,"HK.EnvironmentState",{variant=self:GetNW2Int("HK.EnvVariant",id),elapsed=self:GetNW2Float("HK.EnvElapsed",0),placementVersion=44,manual=self:GetNW2Bool("HK.ManualPlacement",false),pinPose=E.SerializePinPose and E.SerializePinPose(self)})
  end
  function ENT:PostEntityPaste(p)
   self:SetCreator(p);self.HKPlacementSafe=nil;self:Initialize();E.GroundNode(self)
  end
  function ENT:OnRestore()
   timer.Simple(0,function()
    if not IsValid(self)then return end
    if self:GetNW2Int("HK.PlacementVersion",0)<44 and E.SetSceneOrigin then E.SetSceneOrigin(self,self:GetPos())end
    self:Initialize();E.Nodes[self]=true;E.GroundNode(self)
   end)
  end
 end
 scripted_ents.Register(ENT,"hk_environment_"..id)

end

if SERVER then

 -- GroundNode is installed by halloween_knife_environment_placement.lua.
 duplicator.RegisterEntityModifier("HK.EnvironmentState",function(_,node,data)
  if not IsValid(node) or not E.Nodes[node] or not istable(data)then return end
  node:SetNW2Bool("HK.ManualPlacement",data.manual==true)
  -- Older dupes saved the cinematic origin. Migrate once, preserving scenery.
  if (tonumber(data.placementVersion) or 0)<44 and E.SetSceneOrigin then E.SetSceneOrigin(node,node:GetPos())end
  local variant=tonumber(data.variant);if variant~=node.EnvironmentID and not(node.EnvironmentID==28 and variant==29)then variant=node.EnvironmentID end
  node:SetNW2Int("HK.EnvVariant",variant);node:SetNW2Float("HK.EnvElapsed",math.Clamp(tonumber(data.elapsed) or 0,0,E.Catalog[variant].duration))
  if data.pinPose and E.RestorePinPose then E.RestorePinPose(node,data.pinPose)end
 end)

 hook.Add("PhysgunPickup","HalloweenKnife.EnvironmentPlacement",function(_,node)

  if E.Nodes[node] and IsValid(node:GetNW2Entity("HK.EnvUser"))then return false end
  if E.Nodes[node]then node.HKPlacementSafe=node:GetPos()end

 end)

 hook.Add("PhysgunDrop","HalloweenKnife.EnvironmentPlacement",function(_,node)

  if not E.Nodes[node]then return end

  E.GroundNode(node)

 end)

end

