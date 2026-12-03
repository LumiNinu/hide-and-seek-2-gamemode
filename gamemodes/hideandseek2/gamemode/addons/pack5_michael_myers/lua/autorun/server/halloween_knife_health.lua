-- Temporary health pool belongs to the player, not to individual weapon copies.
local sessions={}
local function zcity()
 local active=engine and engine.ActiveGamemode and string.lower(engine.ActiveGamemode()) or ""
 local name=GAMEMODE and string.lower(GAMEMODE.Name or "") or ""
 return string.find(active,"zcity",1,true) or string.find(active,"z-city",1,true) or string.find(name,"z%-city") or string.find(name,"z city",1,true)
end
local function restore(p)
 local s=sessions[p];if not s then return end
 sessions[p]=nil
 if not IsValid(p)then return end
 if HS2.GetState and HS2.State and HS2.GetState()~=HS2.State.ACTIVE then
  if p:Alive()then p:SetMaxHealth(100);p:SetHealth(100)end
  return
 end
 local fraction=math.Clamp(p:Health()/50000,0,1)
 p:SetMaxHealth(s.maximum)
 if p:Alive()then p:SetHealth(math.max(1,math.ceil(s.health*fraction)))end
end
function HalloweenKnifeHealthUpdate(p)
 if not IsValid(p)then sessions[p]=nil;return end
 if zcity() then restore(p);return end
 local w=p:GetActiveWeapon()
 local active=p:Alive() and IsValid(w) and w:GetClass()=="weapon_halloween_knife"
 if active and not sessions[p]then
  sessions[p]={health=p:Health(),maximum=p:GetMaxHealth()}
  p:SetMaxHealth(50000);p:SetHealth(50000)
 elseif not active then restore(p)end
end
hook.Add("Think","HalloweenKnife.Health",function()
 for _,p in ipairs(player.GetAll())do HalloweenKnifeHealthUpdate(p)end
end)
hook.Add("HalloweenKnifeStopped","HalloweenKnife.HealthRestore",restore)
hook.Add("PlayerDeath","HalloweenKnife.HealthDeath",restore)
hook.Add("PlayerDisconnected","HalloweenKnife.HealthDisconnect",function(p)sessions[p]=nil end)
