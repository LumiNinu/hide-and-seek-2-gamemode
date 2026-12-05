-- Local vision only; ending Shape restores the map's own fog hooks.
local targets={}
local nextScan=0
local range=900
local vignette=Material("halloween/shape_vignette.png","smooth")
local glow=CreateMaterial("HKShapeLivingWash","UnlitGeneric",{
 ["$basetexture"]="models/debug/debugwhite",["$model"]="1",
 ["$additive"]="1",["$vertexalpha"]="1",["$vertexcolor"]="1",["$nofog"]="1"
})
local function strength()
 local ply = LocalPlayer()
 if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply, TEAM_HS_KILLER) then return 0 end
 return HalloweenKnifeShapeFade and HalloweenKnifeShapeFade() or 0
end
local function eligible(e,p)
 if not IsValid(e) or e==p or e:IsDormant() or e:GetNoDraw() then return false end
 if e:GetNW2Bool("HK.Victim",false) and e:GetNW2Int("HK.Phase",0)>=2 then return false end
 if not e:IsPlayer() or not HS2_WH_IsLiveSurvivor(e) or HalloweenKnifeShapeActive(e) then return false end
 return e:Health()>0
end
hook.Add("Think","HalloweenKnife.ShapeVisionTargets",function()
 local p=LocalPlayer()
 if strength()<=0 or not IsValid(p) then targets={};return end
 if RealTime()<nextScan then return end
 nextScan=RealTime()+.2;targets={}
 for _,e in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
  if eligible(e,p) then targets[#targets+1]=e end
 end
 table.sort(targets,function(a,b)return a:GetPos():DistToSqr(p:GetPos())<b:GetPos():DistToSqr(p:GetPos())end)
 while #targets>32 do table.remove(targets) end
end)
local function fog(scale)
 local f=strength();if f<=0 then return end
 scale=scale or 1
 render.FogMode(MATERIAL_FOG_LINEAR)
 render.FogColor(58,73,94)
 render.FogStart(90*scale);render.FogEnd(850*scale)
 render.FogMaxDensity(.98*f)
 return true
end
hook.Add("SetupWorldFog","HalloweenKnife.ShapeFog",function()return fog(1)end)
hook.Add("SetupSkyboxFog","HalloweenKnife.ShapeSkyFog",fog)
hook.Add("PostDraw2DSkyBox","HalloweenKnife.ShapeSky",function()
 local f=strength();if f<=0 then return end
 cam.Start2D();surface.SetDrawColor(58,73,94,255*f)
 surface.DrawRect(0,0,ScrW(),ScrH());cam.End2D()
end)
hook.Add("PostDrawTranslucentRenderables","HalloweenKnife.ShapeLivingWash",function(depth,skybox)
 local f=strength();if depth or skybox or f<=0 then return end
 local p=LocalPlayer();local blend=render.GetBlend()
 local r,g,b=render.GetColorModulation()
 render.MaterialOverride(glow);render.SetColorModulation(.65,.83,1)
 for _,e in ipairs(targets) do
  if eligible(e,p) then
   local amount=f*math.Clamp((range-e:GetPos():Distance(p:GetPos()))/180,0,1)
   render.SetBlend(.30*amount);e:DrawModel()
  end
 end
 render.MaterialOverride();render.SetBlend(blend);render.SetColorModulation(r,g,b)
end)
hook.Add("PreDrawHalos","HalloweenKnife.ShapeLivingGlow",function()
 local f=strength();if f<=0 then return end
 local p=LocalPlayer()
 local batches={}
 for _,e in ipairs(targets) do
  if eligible(e,p) then
   local distance=e:GetPos():Distance(p:GetPos())
   local alpha=f*math.Clamp((range-distance)/180,0,1)
   if alpha>.01 then
    -- Respect walls: this is luminous perception, not through-wall tracking.
    -- Identical intensity shares one screen-space halo pass. Keep edge fading exact.
    local batch=batches[alpha]
    if not batch then batch={};batches[alpha]=batch end
    batch[#batch+1]=e
   end
  end
 end
 for alpha,batch in pairs(batches)do
  local visualTargets={}
  for _,e in ipairs(batch) do
   HS2_WH_AddPlayer(visualTargets,e,TEAM_HS_SURVIVOR,p)
  end
  HS2_WH_Highlight(visualTargets,Color(175,215,245),alpha,false)
 end
end)
-- Called after the color grade, before HUD, to keep the menu readable.
function HalloweenKnifeDrawShapeVignette(f)
 if f<=0 then return end
 cam.Start2D()
 surface.SetMaterial(vignette);surface.SetDrawColor(255,255,255,220*f)
 surface.DrawTexturedRect(0,0,ScrW(),ScrH())
 cam.End2D()
end
function HalloweenKnifeShapeVisionTargets()return table.Copy(targets)end
