-- Original fire/smoke atlases adapted to Source rendering. Author: crei.k
if SERVER then AddCSLuaFile()return end
local flame=Material("models/halloween_environment/campfire_flame_v34")
local smoke=Material("models/halloween_environment/campfire_smoke_v34")
local ember=Material("sprites/light_glow02_add")
local ash=Material("effects/fleck_cement1")
local E=HalloweenKnifeEnvironment
-- Retire emitters from an older hot-loaded revision. The impact cloud below
-- uses scene-owned quads, so secondary camera views cannot cull its emitter.
for node in pairs(E.CampfireEmitters or {})do
 local old=node.HKAshEmitter
 if old and old:IsValid()then old:Finish()end
 node.HKAshEmitter=nil
end
E.CampfireEmitters=nil
hook.Remove("Think","HalloweenKnife.CampfirePuffLifetime")
local function firePosition(node,def)
 local p=Vector(unpack(def.fire.pos))
 return E.SceneToWorld and E.SceneToWorld(node,p,def.id) or node:LocalToWorld(p)
end
function E.UpdateCampfireImpact(node,def,time,active,stamp)
 if not def.fire or def.fire.style~="embers" then return end
 if node.HKAshStamp~=stamp then node.HKAshStamp=stamp;node.HKAshImpact=false;node.HKAshCloud=nil;node.HKAshDebug={phase="waiting",stamp=stamp}end
 node.HKAshDebug=node.HKAshDebug or {phase=node.HKAshImpact and "previous_emission" or "waiting",stamp=stamp}
 local debug=node.HKAshDebug;debug.elapsed=time;debug.active=active
 local particles=GetConVar("r_drawparticles");debug.drawParticles=particles and particles:GetString()or "unavailable"
 -- Original Campfire Bodyfall event. One bounded puff per execution.
 local impact=def.fire.impactAt or 2.3666667
 if not active or time<impact or node.HKAshImpact then return end
 node.HKAshImpact=true
 debug.firedTime=time;debug.distance=EyePos():Distance(node:GetPos())
 if time-impact>.25 then debug.phase="late";return end
 if debug.distance>1200 then debug.phase="distant";return end
 local pos=firePosition(node,def)
 debug.pos=tostring(pos);debug.materialError=smoke:IsError()
 local cloud={start=stamp+impact,pos=pos,particles={}}
 node.HKAshCloud=cloud
 debug.createdSmoke=14;debug.createdAsh=28;debug.phase="scene_quads"
 for i=1,42 do
  local smokeParticle=i<=14
  local azimuth=i*2.399963+node:EntIndex()*.37
  local radius=smokeParticle and (9+i%5*2.3) or (i%9*2.2)
  local radial=Vector(math.cos(azimuth),math.sin(azimuth),0)
  cloud.particles[i]={smoke=smokeParticle,offset=radial*radius+Vector(0,0,2+i%3),
   velocity=radial*(smokeParticle and (5+i%4) or (13+i%7*2))+Vector(0,0,smokeParticle and (15+i%5*2) or (24+i%6*3)),
   life=smokeParticle and (3.3+i%4*.2) or (1.1+i%6*.12),size=smokeParticle and (20+i%4*3) or (.45+i%4*.15),frame=i*7%64}
 end
end
local function quad(mat,pos,w,h,frame,alpha,color)
 local right=EyeAngles():Right()*w*.5;local up=Vector(0,0,h)
 local u,v=(frame%8)/8,math.floor(frame/8)/8
 local uv=.125;local inset=.0005
 render.SetMaterial(mat);mesh.Begin(MATERIAL_QUADS,1)
 for _,p in ipairs({{pos-right,u+inset,v+uv-inset},{pos+right,u+uv-inset,v+uv-inset},{pos+right+up,u+uv-inset,v+inset},{pos-right+up,u+inset,v+inset}})do
  mesh.Position(p[1]);mesh.Color(color,color,color,alpha);mesh.TexCoord(0,p[2],p[3]);mesh.AdvanceVertex()
 end
 mesh.End()
end
function HalloweenKnifeEnvironment.DrawFire(node,def)
 if not def.fire or EyePos():DistToSqr(node:GetPos())>1200^2 then return end
 local cloud=node.HKAshCloud
 if cloud then
  local age=CurTime()-cloud.start;local live=0
  if age>=0 and age<4 then
   for _,p in ipairs(cloud.particles)do
    if age<p.life then
     live=live+1;local fraction=age/p.life
     if p.smoke then
      local center=cloud.pos+p.offset+p.velocity*age
      local size=p.size+age*20
      local alpha=185*math.min(age/.12,1)*(1-fraction)^1.2
      quad(smoke,center-Vector(0,0,size*.3),size,size,math.floor(p.frame+age*10)%64,alpha,125)
     else
      local center=cloud.pos+p.offset+p.velocity*age-Vector(0,0,19*age*age)
      render.SetMaterial(ash);render.DrawSprite(center,p.size,p.size,Color(145,141,134,180*(1-fraction)))
     end
    end
   end
  else node.HKAshCloud=nil end
  if node.HKAshDebug then node.HKAshDebug.liveParticles=live;node.HKAshDebug.cloudAge=age;node.HKAshDebug.lastDraw=CurTime();node.HKAshDebug.draws=(node.HKAshDebug.draws or 0)+1 end
 end
 local f=def.fire;local pos=firePosition(node,def);local t=CurTime()+node:EntIndex()*.137
 local phase=math.floor(t*24)%64
 if def.id==4 then
  -- A dying coal bed keeps smoking before and after an execution. Stagger
  -- wisps around the ring so the body cannot conceal the whole plume.
  for i=1,8 do
   local rise=(t/(4.8+i%3*.5)+i/8)%1
   local angle=i*2.399963
   local center=pos+Vector(math.cos(angle)*10+math.sin(t*.31+i)*6,math.sin(angle)*10+rise*7,3+rise*42)
   local alpha=185*math.sin(rise*math.pi)^.55
   quad(smoke,center,39+rise*27,37+rise*22,math.floor(t*10+i*9)%64,alpha,125)
  end
  render.SetMaterial(ember)
  for i=1,12 do
   local rise=(t/(2.6+i%5*.38)+i/12)%1
   local angle=i*2.399963+t*.08
   local radius=8+i%5*3+rise*6
   local center=pos+Vector(math.cos(angle)*radius+math.sin(t*1.4+i)*1.5,math.sin(angle)*radius,2+rise*(30+i%4*6))
   local fade=math.sin(rise*math.pi)
   local size=1.4+(i%3)*.2
   render.DrawSprite(center,size,size*1.45,Color(190,105,42,185*fade))
  end
  return
 end
 if f.style=="embers" then
  render.SetMaterial(ember)
  -- Almost extinguished coals: only three faint, slow sparks above the ash.
  for i=1,3 do
   local phase=(t*.12+i/3)%1
   local p=pos+Vector(math.sin(i*17+t*.2)*21,math.cos(i*9+t*.15)*21,phase*25)
   render.DrawSprite(p,.45,.7,Color(190,110,45,60*math.sin(phase*math.pi)))
  end
 else
 for i=0,0 do
  local offset=node:GetRight()*i*7
  quad(flame,pos+offset,f.width*(i==0 and 1 or .65),f.height*(i==0 and 1 or .72),(phase+i*13)%64,i==0 and 215 or 155,255)
 end
 end
 for i=0,0 do
  local rise=(t*.19+i/3)%1
  quad(smoke,pos+Vector(math.sin(t*.3+i)*5,0,12+rise*50),25+rise*30,35+rise*30,math.floor((t*13+i*19)%64),60*math.sin(rise*math.pi),95)
 end
end
