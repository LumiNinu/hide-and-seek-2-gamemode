-- A subtle, two-quad vignette while the knife is equipped. Author: crei.k
local left,right=Material("vgui/gradient-l"),Material("vgui/gradient-r")
local fade=0
hook.Add("HUDPaintBackground","HalloweenKnife.EquippedVignette",function()
 local p=LocalPlayer();local w=IsValid(p) and p:GetActiveWeapon()
 local active=IsValid(p) and p:Alive() and IsValid(w) and w:GetClass()=="weapon_halloween_knife"
 fade=Lerp(1-math.exp(-8*RealFrameTime()),fade,active and 1 or 0)
 if fade<.005 or (HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible())then return end
 local width,height=ScrW(),ScrH();surface.SetDrawColor(0,0,0,48*fade)
 surface.SetMaterial(left);surface.DrawTexturedRect(0,0,width*.16,height)
 surface.SetMaterial(right);surface.DrawTexturedRect(width*.84,0,width*.16,height)
end)
