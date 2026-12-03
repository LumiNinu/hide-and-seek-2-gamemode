HalloweenKnifeChase=HalloweenKnifeChase or {};local C=HalloweenKnifeChase
local sources=setmetatable({}, {__mode="k"});local clients=setmetatable({}, {__mode="k"});local sent=setmetatable({}, {__mode="k"})
util.AddNetworkString("myers/knife/chase-ready");util.AddNetworkString("myers/knife/chase-state")
function C.Contact(owner,victim)
 if not IsValid(owner) or not owner:IsPlayer() or not owner:Alive() or not IsValid(victim)then return end
 local first=not sources[owner];sources[owner]={victim=victim,contact=CurTime()};if first and C.Update then C.Update()end
end
local function send(p,active)
 if not IsValid(p) or not clients[p] or sent[p]==active then return end
 sent[p]=active;net.Start("myers/knife/chase-state");net.WriteBool(active);net.Send(p)
end
function C.Update()
 local now=CurTime();local audience={};local options=HalloweenKnifeOptions
 for owner,s in pairs(sources)do
  local weapon=IsValid(owner) and owner:GetActiveWeapon()
  if not IsValid(owner) or not owner:Alive() or not IsValid(weapon) or weapon:GetClass()~="weapon_halloween_knife"
   or not IsValid(s.victim) or s.victim:Health()<=0 or now-s.contact>options.ChaseGrace:GetFloat()then sources[owner]=nil
  elseif not owner:GetNW2Bool("HK.Shape",false) and owner:GetNW2Int("HK.Phase",0)==0 then
   local mode=options.ChaseAudience:GetInt();local radius=options.ChaseRadius:GetFloat()^2
   for p in pairs(clients)do
    if IsValid(p) and (mode==1 or p==owner or mode==2 and p:GetPos():DistToSqr(owner:GetPos())<=radius)then audience[p]=true end
   end
  end
 end
 for p in pairs(clients)do if IsValid(p)then send(p,audience[p]==true)else clients[p]=nil;sent[p]=nil end end
end
net.Receive("myers/knife/chase-ready",function(_,p)
 if not IsValid(p) or clients[p]then return end;clients[p]=true;C.Update()
end)
timer.Create("myers/knife/chase-update",.2,0,C.Update)
hook.Add("EntityTakeDamage","myers/knife/chase-contact",function(v,d)
 local attacker=d:GetAttacker();local H=HalloweenKnifeHunt
 if not H or not IsValid(v) or not IsValid(attacker) or v==attacker then return end
 if H.Weapon(attacker) and H.Actor(v)then C.Contact(attacker,v)
 elseif H.Weapon(v) and H.Actor(attacker)then C.Contact(v,attacker)end
end)
hook.Add("PlayerDisconnected","myers/knife/chase-cleanup",function(p)clients[p]=nil;sent[p]=nil;sources[p]=nil end)
hook.Add("PostCleanupMap","myers/knife/chase-reset",function()sources=setmetatable({}, {__mode="k"});C.Update()end)
