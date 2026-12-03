local MODEL="models/player/myers_classic/myers_classic.mdl"

hook.Remove("PostDrawTranslucentRenderables","WhyNotClassic.FaceBlur")

if WhyNotClassicFaceMesh then WhyNotClassicFaceMesh:Destroy();WhyNotClassicFaceMesh=nil end

if WhyNotClassicFaceBands then for _,band in ipairs(WhyNotClassicFaceBands) do band.mesh:Destroy() end end

local data=include("face_stencil.lua")

local white=CreateMaterial("WhyNotClassicStencil6","UnlitGeneric",{["$basetexture"]="color/white",["$model"]="1",["$nocull"]="1"})

local bands={}

local lo,hi=Vector(math.huge,math.huge,math.huge),Vector(-math.huge,-math.huge,-math.huge)

for _,group in ipairs(data) do

 local part=Mesh();mesh.Begin(part,MATERIAL_TRIANGLES,#group.points/3)

 for _,v in ipairs(group.points) do mesh.Position(v);mesh.AdvanceVertex();for a=1,3 do lo[a]=math.min(lo[a],v[a]);hi[a]=math.max(hi[a],v[a]) end end

 mesh.End();bands[#bands+1]={mesh=part,alpha=group.alpha}

end

WhyNotClassicFaceBands=bands;data=nil

local corners={};for x=0,1 do for y=0,1 do for z=0,1 do corners[#corners+1]=Vector(x==0 and lo.x or hi.x,y==0 and lo.y or hi.y,z==0 and lo.z or hi.z) end end end

local capture={}

local small=GetRenderTargetEx("WhyNotClassicFaceSmall2",2,2,RT_SIZE_NO_CHANGE,MATERIAL_RT_DEPTH_NONE,12,0,IMAGE_FORMAT_RGB888)

local result=CreateMaterial("WhyNotClassicResult9","UnlitGeneric",{["$basetexture"]=small:GetName(),["$ignorez"]="1",["$translucent"]="1",["$vertexalpha"]="1"})

function WhyNotClassicDrawBlur(e,w,h,eye)

 if not IsValid(e) or e:GetModel()~=MODEL then return end

 if e:GetPos():DistToSqr(EyePos()) > 1500000 then return end

 if e==LocalPlayer() and not e:ShouldDrawLocalPlayer() then return end

 local group=e:FindBodygroupByName("face_blur");if group<0 or e:GetBodygroup(group)~=1 then return end

 if e:GetBodygroup(e:FindBodygroupByName("mask")) ~= 1 then return end

 local bone=e:LookupBone("ValveBiped.Bip01_Head1");local m=bone and e:GetBoneMatrix(bone);if not m then return end

 w=w or ScrW();h=h or ScrH();local x1,y1,x2,y2=w,h,0,0

 for _,v in ipairs(corners) do local p=(m*v):ToScreen();if p.visible then x1=math.min(x1,p.x);y1=math.min(y1,p.y);x2=math.max(x2,p.x);y2=math.max(y2,p.y) end end

 x1=math.max(0,x1-2);y1=math.max(0,y1-2);x2=math.min(w,x2+2);y2=math.min(h,y2+2)

 if x2-x1<2 or y2-y1<2 then return end

 local active=render.GetRenderTarget();local tw=active and active:Width() or w;local th=active and active:Height() or h;local key=tw.."x"..th

 local cache=capture[key]

 if not cache then

  local rt=GetRenderTargetEx("WhyNotClassicCapture6_"..key,tw,th,RT_SIZE_NO_CHANGE,MATERIAL_RT_DEPTH_NONE,12,0,IMAGE_FORMAT_RGB888)

  cache={rt=rt,mat=CreateMaterial("WhyNotClassicCaptureMat6_"..key,"UnlitGeneric",{["$basetexture"]=rt:GetName(),["$ignorez"]="1"})};capture[key]=cache

 end

 render.CopyRenderTargetToTexture(cache.rt)

 render.PushRenderTarget(small);cam.Start2D();surface.SetDrawColor(255,255,255,255);surface.SetMaterial(cache.mat);surface.DrawTexturedRectUV(0,0,small:Width(),small:Height(),(x1+(x2-x1)*.30)/tw,(y1+(y2-y1)*.30)/th,(x1+(x2-x1)*.70)/tw,(y1+(y2-y1)*.70)/th);
 cam.End2D();render.PopRenderTarget()

 

 render.SetStencilEnable(true);render.ClearStencil();render.SetStencilWriteMask(255);render.SetStencilTestMask(255);render.SetStencilReferenceValue(1);render.SetStencilCompareFunction(STENCIL_ALWAYS);render.SetStencilPassOperation(STENCIL_REPLACE);render.SetStencilFailOperation(STENCIL_KEEP);render.SetStencilZFailOperation(STENCIL_KEEP)

 render.OverrideColorWriteEnable(true,false);render.OverrideAlphaWriteEnable(true,false);render.OverrideDepthEnable(true,false)

 local transform=Matrix(m);transform:SetTranslation(m:GetTranslation()+((eye or EyePos())-m:GetTranslation()):GetNormalized()*.08)

 render.SetMaterial(white);cam.PushModelMatrix(transform);for i,band in ipairs(bands) do render.SetStencilReferenceValue(i);band.mesh:Draw() end;cam.PopModelMatrix()

 render.OverrideDepthEnable(false,false);render.OverrideColorWriteEnable(false,true);render.OverrideAlphaWriteEnable(false,true)

 render.SetStencilCompareFunction(STENCIL_EQUAL);render.SetStencilPassOperation(STENCIL_KEEP)

 cam.Start2D();surface.SetMaterial(result);for i,band in ipairs(bands) do render.SetStencilReferenceValue(i);surface.SetDrawColor(255,255,255,math.floor(band.alpha*255+.5));surface.DrawTexturedRect(x1,y1,x2-x1,y2-y1) end;cam.End2D();render.SetStencilEnable(false)

end

hook.Add("PostDrawTranslucentRenderables","WhyNotClassic.FaceBlur",function(depth,sky)

 if depth or sky then return end

 for _,e in ipairs(ents.FindByModel(MODEL)) do if not e:GetNoDraw() then WhyNotClassicDrawBlur(e) end end

end)













