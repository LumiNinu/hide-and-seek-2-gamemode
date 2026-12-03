local nextScan=0
local target
hook.Add("HUDPaint","HalloweenKnife.GrabArea",function()
    if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()then return end
 local p=LocalPlayer();if not IsValid(p) or not p:Alive()then return end
 local w=p:GetActiveWeapon()
 if not IsValid(w) or w:GetClass()~="weapon_halloween_knife" or p:GetNW2Bool("HK.Shape")
  or IsValid(p:GetNW2Entity("HK.ActionWeapon"))then target=nil;return end
 if CurTime()>=nextScan then
  nextScan=CurTime()+.1
  local tr=HalloweenKnifeTargetTrace(p,w.GrabReach or 90,p:GetAimVector(),nil,w.GrabAngle or 75,true)
  target=tr and tr.Entity or nil
 end
 if not IsValid(target)then return end
 local screen=target:WorldSpaceCenter():ToScreen();if not screen.visible then return end
 surface.DrawCircle(screen.x,screen.y,24,225,235,245,210)
 local key=HalloweenKnifeGrabKeyName and HalloweenKnifeGrabKeyName(p) or "F"
 draw.SimpleText(key.."  GRAB","DermaDefaultBold",screen.x,screen.y+30,color_white,TEXT_ALIGN_CENTER)
end)
