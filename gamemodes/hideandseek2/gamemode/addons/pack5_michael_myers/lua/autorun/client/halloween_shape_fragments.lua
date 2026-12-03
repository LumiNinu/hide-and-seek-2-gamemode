-- Original Halloween ash texture, drawn only for the visible local Shape owner.
local materials={}
for i=0,3 do materials[i+1]=Material("models/halloween_shape/ash_"..i..".png","smooth")end
local fragments={};local nextBirth=0;local lastOrigin
local function visible()
 local p=LocalPlayer()
 return IsValid(p) and p:Alive() and p:GetNW2Bool("HK.Shape",false)
  and p:ShouldDrawLocalPlayer() and not p:GetNoDraw()
end
hook.Add("Think","HalloweenShape.Fragments",function()
 if not visible()then fragments={};nextBirth=0;lastOrigin=nil;return end
 local p=LocalPlayer();local now=CurTime();local dt=math.min(FrameTime(),.05)
 local origin=p:GetPos()+(HalloweenKnifeShapePassageOffset and HalloweenKnifeShapePassageOffset(p) or vector_origin);local motion=lastOrigin and origin-lastOrigin or vector_origin;lastOrigin=origin
 if motion:LengthSqr()>9216 then fragments={}end
 for i=#fragments,1,-1 do
  local f=fragments[i]
  if now-f.born>=f.life then table.remove(fragments,i)else
   f.pos=f.pos+motion*(f.trail and 0 or .92)+f.velocity*dt
   f.velocity=f.velocity*math.exp(-3*dt)+Vector(math.sin(now*4+f.seed),math.cos(now*3+f.seed),1)*dt*9
  end
 end
 if now<nextBirth or p:GetNW2Int("HK.ShapePhase")==3 then return end
 nextBirth=now+.035
 local w=p:GetActiveWeapon();local yaw=IsValid(w) and w.GetBodyYaw and w:GetBodyYaw() or p:EyeAngles().y
 local facing=Angle(0,yaw,0);local root=origin
 local dash=p:GetNW2Float("HK.ShapeDashEnd",0)>now
 for _=1,(dash and 3 or 2)do
  if #fragments>=64 then break end
  local t=math.Rand(0,math.pi*2);local radial=facing:Right()*math.cos(t)*11+facing:Forward()*math.sin(t)*7
  fragments[#fragments+1]={pos=root+radial+Vector(0,0,math.Rand(28,51)),
   trail=dash,velocity=radial*.55+Vector(0,0,math.Rand(-3,7))-(dash and facing:Forward()*24 or vector_origin),
   born=now,life=dash and .65 or math.Rand(.5,.95),size=dash and math.Rand(9,16) or math.Rand(4,10),seed=math.Rand(0,20),material=materials[math.random(4)]}
 end
end)
hook.Add("PostDrawTranslucentRenderables","HalloweenShape.Fragments",function(depth,skybox)
 if depth or skybox or not visible()then return end
 local fade=HalloweenKnifeShapeFade and HalloweenKnifeShapeFade() or 1
 for _,f in ipairs(fragments)do
  local t=math.Clamp((CurTime()-f.born)/f.life,0,1)
  local alpha=math.sin(math.pi*t)*(f.trail and 95 or 150)*fade
  render.SetMaterial(f.material)
  render.DrawSprite(f.pos,f.size*(1+t*.4),f.size*(1+t*.65),Color(7,11,17,alpha))
 end
end)
hook.Add("ShutDown","HalloweenShape.FragmentCleanup",function()fragments={}end)
HalloweenShapeFragmentCount=function()return #fragments end
