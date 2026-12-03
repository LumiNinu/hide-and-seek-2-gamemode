if SERVER then AddCSLuaFile() end
player_manager.AddValidModel("Shape Ghost (Halloween)","models/player/halloween_shape/shape_ghost.mdl")
list.Set("PlayerOptionsModel","Shape Ghost (Halloween)","models/player/halloween_shape/shape_ghost.mdl")
player_manager.AddValidHands("Shape Ghost (Halloween)","models/player/halloween_shape/shape_ghost_hands.mdl",0,"00000000")
if SERVER then
 for _,ext in ipairs({"mdl","vvd","dx90.vtx","phy"})do resource.AddFile("models/player/halloween_shape/shape_ghost."..ext)end
 for _,ext in ipairs({"mdl","vvd","dx90.vtx"})do resource.AddFile("models/player/halloween_shape/shape_ghost_hands."..ext)end
 for _,name in ipairs(file.Find("materials/models/halloween_shape/*","GAME"))do resource.AddFile("materials/models/halloween_shape/"..name)end
end
if CLIENT then
 local model="models/player/halloween_shape/shape_ghost.mdl"
 local glow=Material("models/halloween_shape/eye_glow")
 local eyes={Vector(3.71,-4.75,1.35),Vector(3.715,-4.75,-1.345)}
 local forward=Vector(.171929,-.985109,0)
 -- Draw after opaque geometry; preserve depth so eyes cannot shine through walls.
 hook.Remove("PostPlayerDraw","HalloweenShape.Eyes")
 hook.Add("PostDrawTranslucentRenderables","HalloweenShape.Eyes",function(depth,skybox)
  if depth or skybox then return end
  local camera=EyePos()
  for _,p in ipairs(player.GetAll())do
   if p:GetModel()==model and p:Alive() and not p:GetNoDraw()
    and not (p:GetNW2Bool("HK.Shape",false) and p~=LocalPlayer())
    and (p~=LocalPlayer() or p:ShouldDrawLocalPlayer()) and camera:DistToSqr(p:GetPos())<3240000 then
    local bone=p:LookupBone("ValveBiped.Bip01_Head1");local m=bone and p:GetBoneMatrix(bone)
    if m then
     local origin=m:GetTranslation();local facing=((m*forward)-origin):GetNormalized()
     local view=(camera-origin):GetNormalized():Dot(facing)
     if view>.1 then
      local alpha=math.Clamp((view-.1)*2.5,0,1)*(.96+.04*math.sin(CurTime()*2.1+p:EntIndex()))
      render.SetMaterial(glow)
      for _,offset in ipairs(eyes)do
       local pos=m*offset
       render.DrawSprite(pos,8,6.5,Color(85,160,255,180*alpha))
       render.DrawSprite(pos,3.2,2.7,Color(220,245,255,255*alpha))
       render.DrawSprite(pos,1.6,1.4,Color(255,255,255,255*alpha))
      end
     end
    end
   end
  end
 end)
end
