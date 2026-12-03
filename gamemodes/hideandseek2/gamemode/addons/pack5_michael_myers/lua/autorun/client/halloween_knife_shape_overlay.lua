-- Override the base draw itself, without changing the player's networked materials.
hook.Remove("PostPlayerDraw","myers/knife/shape-overlay")
if HalloweenKnifeShapeMaterialCleanup then HalloweenKnifeShapeMaterialCleanup()end
hook.Remove("Think","myers/knife/shape-material")
local material=Material("models/halloween_shape/mi_myers_1978_suit")
local drawing=false
local function restore()
 if drawing then render.MaterialOverride();drawing=false end
end
HalloweenKnifeShapeMaterialCleanup=restore
hook.Add("PrePlayerDraw","myers/knife/shape-material",function(p)
 if p~=LocalPlayer() or not p:Alive() or not p:GetNW2Bool("HK.Shape",false)then return end
 material:SetInt("$frame",math.floor(CurTime()*24)%96)
 render.MaterialOverride(material);drawing=true
end)
hook.Add("PostPlayerDraw","myers/knife/shape-material",function(p)
 if p==LocalPlayer()then restore()end
end)
hook.Add("PostDrawOpaqueRenderables","myers/knife/shape-material-safety",restore)
hook.Add("ShutDown","myers/knife/shape-material",restore)
hook.Add("OnReloaded","myers/knife/shape-material",restore)
