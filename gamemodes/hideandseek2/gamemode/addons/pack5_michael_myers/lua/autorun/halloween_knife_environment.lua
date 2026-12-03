if SERVER then AddCSLuaFile() end
-- Environmental executions. Author: crei.k
HalloweenKnifeEnvironment=HalloweenKnifeEnvironment or {}
local E=HalloweenKnifeEnvironment
E.Nodes=E.Nodes or setmetatable({}, {__mode="k"})
local function entry(node)return IsValid(node) and E.Catalog and E.Catalog[node.EnvironmentID]end
E.HoldDuration=.5
function E.SceneFrame(node,id)
 local pos,yaw=node:GetPos(),node:GetAngles().y
 local def=entry(node)
 if def and def.pickupOffset and node:GetNW2Int("HK.PlacementVersion",0)>=44 then
  local offset=Vector(unpack(def.pickupOffset));offset:Rotate(Angle(0,yaw,0));pos=pos-offset
 end
 if node.EnvironmentID==28 and id==29 then
  local offset=Vector(294.19,34.45,0);offset:Rotate(Angle(0,yaw,0));return pos+offset,yaw+180
 end
 return pos,yaw
end
function E.SceneToWorld(node,point,id)
 local pos,yaw=E.SceneFrame(node,id or node.EnvironmentID)
 local offset=Vector(point.x,point.y,point.z);offset:Rotate(Angle(0,yaw,0));return pos+offset
end
function E.InteractionPoint(node,def)
 return E.SceneToWorld(node,def.promptPoint and Vector(unpack(def.promptPoint)) or Vector(0,0,50),def.id)
end
local function interactionDistance(node,def,p)
 local delta=p:GetPos()-E.InteractionPoint(node,def);return delta.x*delta.x+delta.y*delta.y
end
function E.Choice(node,p)
 local def=entry(node)
 if def and node.EnvironmentID==28 and IsValid(p)then
  local other=E.Catalog[29]
  if other and interactionDistance(node,other,p)<interactionDistance(node,def,p)then return other end
 end
 return def
end
function E.Session(p)
 local w=IsValid(p) and p:GetActiveWeapon()
 local s=IsValid(w) and w:GetClass()=="weapon_halloween_knife" and w.HKGrab
 return s and s.p==p and s.phase==1 and s or nil
end
function E.Eligible(s,node)
 local def=E.Choice(node,s and s.p)
 if not s or not def or not IsValid(s.v) or s.v:Health()<=0 then return false end
 if IsValid(node:GetNW2Entity("HK.EnvUser")) then return false end
 if node.IsPlayerHolding and node:IsPlayerHolding()then return false end
 local spot=E.InteractionPoint(node,def)
 if interactionDistance(node,def,s.p)>(def.interactionRadius or 144)^2 or interactionDistance(node,def,s.v)>200^2 then return false end
 if math.abs(s.p:GetPos().z-spot.z)>120 then return false end
 if CurTime()-s.started<1.25 or CurTime()<(s.stabUntil or 0) or s.menuHeld then return false end
 if HalloweenKnifeHunt and HalloweenKnifeHunt.StalkTier(s.p,s.v)<1 then return false end
 -- No free-space/hull gate: requested by the author. Only the interaction is validated.
 return true
end
if SERVER then
 util.AddNetworkString("HK.EnvironmentHold")
 local nextScan=0
  function E.Start(s,node)
   if not E.Eligible(s,node)then return false end
   if E.GroundNode then E.GroundNode(node)end
   if E.PlacementClear and node:GetNW2Bool("HK.ManualPlacement",false) and not E.PlacementClear(node,s.p,s.v)then return false end
  local def=E.Choice(node,s.p)
  local origin,yaw=E.SceneFrame(node,def.id)
  node:SetNW2Int("HK.EnvVariant",def.id)
  s.environment=node;s.execution=def;s.executionReward=25;s.executionVariant=1
  s.phase=2;s.started=CurTime()+.3;s.finish=s.started+def.duration;s.healthCeiling=s.v:Health();s.cues={}
  s.environmentReturn=s.p:GetPos();s.anchor=s.p:GetPos();s.target=s.v:GetPos();s.yaw=yaw
  if E.BeginPlacementCollision then E.BeginPlacementCollision(s)end
  s.w:SetBodyYaw(s.yaw);s.w.PendingImpact=nil;s.w:SetQueuedLights(0)
  node:SetNW2Entity("HK.EnvUser",s.p);node:SetNW2Float("HK.EnvStart",s.started);node:SetNW2Float("HK.EnvElapsed",0)
  if HalloweenKnifeVictimAudio then HalloweenKnifeVictimAudio.Stop(s)end
  if E.Audio then s.cues=E.Audio(def.id,s.v)end
  for _,actor in ipairs({s.p,s.v})do
   if HalloweenKnifeQTE then HalloweenKnifeQTE.Clear(actor)end
   actor:SetNW2Int("HK.EnvID",def.id);actor:SetNW2Entity("HK.EnvNode",node)
   actor:SetNW2Vector("HK.EnvOrigin",origin+Vector(0,0,def.sceneLift or 0))
   actor:SetNW2Bool("HK.BloodExecution",false);actor:SetNW2Int("HK.ExecutionVariant",1)
   actor:SetNW2Float("HK.Yaw",s.yaw);actor:SetNW2Int("HK.Phase",2);actor:SetNW2Float("HK.Start",s.started)
   actor:SetNW2Float("HK.DragSpeed",0)
  end
  local donor=ents.Create("prop_dynamic")
  if IsValid(donor)then
   donor:SetModel("models/halloween/environment_rig_v36.mdl");donor:SetPos(origin);donor:SetAngles(Angle(0,yaw,0));donor:SetNoDraw(true);donor:Spawn();donor:SetSolid(SOLID_NONE);donor:SetMoveType(MOVETYPE_NONE)
   local seq=donor:LookupSequence(def.victim);if seq>=0 then donor:ResetSequence(seq)end;donor:SetPlaybackRate(0);s.environmentDonor=donor
  end
  s.p.HKEnvironmentHold=nil;s.p:SetNW2Float("HK.EnvHoldStart",0)
  return true
 end
 net.Receive("HK.EnvironmentHold",function(_,p)
  local down=net.ReadBool()
  if not down then p.HKEnvironmentHold=nil;p:SetNW2Float("HK.EnvHoldStart",0);return end
  local s=E.Session(p);local node=p:GetNW2Entity("HK.EnvCandidate")
  if p.HKEnvironmentHold or not E.Eligible(s,node)then return end
  p.HKEnvironmentHold={node=node,at=CurTime(),session=s}
  p:SetNW2Float("HK.EnvHoldStart",CurTime())
 end)
 hook.Remove("Think","HalloweenKnife.Environment")
 timer.Create("HalloweenKnife.Environment",.05,0,function()
  for _,p in ipairs(player.GetAll())do
   local s=E.Session(p);local best,dist
   if s then for node in pairs(E.Nodes)do if E.Eligible(s,node)then
    local d=interactionDistance(node,E.Choice(node,p),p)
    if not dist or d<dist then best=node;dist=d end
   end end end
   p:SetNW2Entity("HK.EnvCandidate",best or NULL)
   local hold=p.HKEnvironmentHold
   if hold then
    if hold.session~=s or hold.node~=best or not E.Eligible(s,hold.node)then
     p.HKEnvironmentHold=nil;p:SetNW2Float("HK.EnvHoldStart",0)
    elseif CurTime()-hold.at>=E.HoldDuration then E.Start(s,hold.node)end
   end
  end
 end)
end
local function install()
 if HalloweenKnifeAction and HalloweenKnifeAction~=E.WrappedAction then
  E.BaseAction=HalloweenKnifeAction
  HalloweenKnifeAction=function(p)
   local id=IsValid(p) and p:GetNW2Int("HK.EnvID",0) or 0
   local def=E.Catalog and E.Catalog[id]
   if def and p:GetNW2Int("HK.Phase",0)==2 and IsValid(p:GetNW2Entity("HK.ActionWeapon"))then
    local victim=p:GetNW2Bool("HK.Victim",false)
    return {weapon=p:GetNW2Entity("HK.ActionWeapon"),sequence=victim and def.victim or def.killer,
     start=p:GetNW2Float("HK.Start"),duration=def.duration,phase=2,victim=victim,
     yaw=p:GetNW2Float("HK.Yaw"),environment=true,environmentID=id,loop=false}
   end
   return E.BaseAction(p)
  end
  E.WrappedAction=HalloweenKnifeAction
 end
 if SERVER and HalloweenKnifeRelease and HalloweenKnifeRelease~=E.WrappedRelease then
  E.BaseRelease=HalloweenKnifeRelease
  HalloweenKnifeRelease=function(w)
   local s=IsValid(w) and w.HKGrab
   -- Keep the environment pose available until the base release has finished.
   if s and s.environment and E.ReleasePlacement then E.ReleasePlacement(s)end
   E.BaseRelease(w)
   if s and IsValid(s.environmentDonor)then s.environmentDonor:Remove()end
   if s then
    if IsValid(s.environment)then
     s.environment:SetNW2Float("HK.EnvElapsed",math.Clamp(CurTime()-s.started,0,s.execution.duration))
     s.environment:SetNW2Entity("HK.EnvUser",NULL)
    end
    for _,p in ipairs({s.p,s.v})do if IsValid(p)then
     p:SetNW2Int("HK.EnvID",0);p:SetNW2Entity("HK.EnvNode",NULL)
     p:SetNW2Float("HK.EnvHoldStart",0);p.HKEnvironmentHold=nil
    end end
   end
  end
 end
 if SERVER then E.WrappedRelease=HalloweenKnifeRelease end
end
E.Install=install
hook.Add("OnReloaded","myers/environment/reinstall",function()timer.Simple(0,install)end)
hook.Add("Initialize","HalloweenKnife.EnvironmentInstall",install)
timer.Simple(0,function()if HalloweenKnifeAction and HalloweenKnifeRelease or CLIENT and HalloweenKnifeAction then install()end end)
if CLIENT then
 local binding=CreateClientConVar("halloween_knife_environment_key",tostring(KEY_E),true,true,"Hold for an environmental execution",0,159)
 local pressed=false
 hook.Add("Think","HalloweenKnife.EnvironmentInput",function()
  local p=LocalPlayer();if not IsValid(p)then return end
  local key=binding:GetInt();local blocked=gui.IsGameUIVisible() or vgui.CursorVisible()
  local down=not blocked and key>0 and input.IsButtonDown(key) and IsValid(p:GetNW2Entity("HK.EnvCandidate"))
  if down~=pressed then pressed=down;net.Start("HK.EnvironmentHold");net.WriteBool(down);net.SendToServer()end
 end)
 -- A small vector skull avoids missing-font glyphs and external HUD assets.
 local function skull(x,y,size,alpha)
  local k=size/24
  draw.RoundedBox(7*k,x-10*k,y-12*k,20*k,17*k,Color(235,231,218,alpha))
  surface.SetDrawColor(20,18,18,alpha)
  surface.DrawRect(x-7*k,y-6*k,5*k,5*k);surface.DrawRect(x+2*k,y-6*k,5*k,5*k)
  surface.DrawRect(x-k,y,2*k,3*k)
  surface.SetDrawColor(235,231,218,alpha)
  for i=-1,1 do surface.DrawRect(x+(i*5-2)*k,y+4*k,4*k,6*k)end
 end
 hook.Add("HUDPaint", "HalloweenKnife.EnvironmentPrompt", function()
  local p = LocalPlayer()
  if not IsValid(p) or not p:Alive() then return end
  if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible() then return end
  local phase = p:GetNW2Int("HK.Phase", 0)
  if phase ~= 0 and phase ~= 1 then return end
  local weapon = p:GetActiveWeapon()
  if not IsValid(weapon) or weapon:GetClass() ~= "weapon_halloween_knife" then return end
  local node = phase == 1 and p:GetNW2Entity("HK.EnvCandidate") or NULL
  if phase == 0 then
   local trace = util.TraceLine({
    start = p:EyePos(), endpos = p:EyePos() + p:GetAimVector() * 240,
    filter = p, mask = MASK_SHOT,
   })
   node = trace and trace.Entity or NULL
   for _ = 1, 5 do
    if not IsValid(node) or node.EnvironmentID then break end
    node = node:GetParent()
   end
  end
  local def = E.Choice(node, p)
  if not def then return end
  local pos = E.InteractionPoint(node, def):ToScreen()
  if not pos.visible then return end
  local scale = math.Clamp(ScrH() / 1080, 0.7, 1.6)
  local key = string.upper(input.GetKeyName(binding:GetInt()) or "?")
  surface.SetFont("MyersInstructionTitle")
  local width = math.max(210 * scale, surface.GetTextSize(def.name) + 64 * scale)
  local x = math.Clamp(pos.x, width * 0.5 + 8, ScrW() - width * 0.5 - 8)
  local y = math.Clamp(pos.y, 40 * scale, ScrH() - 65 * scale)
  draw.RoundedBox(4, x - width * 0.5, y - 29 * scale, width, 66 * scale, Color(14, 12, 12, 225))
  surface.SetDrawColor(170, 35, 28, 255)
  surface.DrawRect(x - width * 0.5, y - 29 * scale, 3 * scale, 66 * scale)
  skull(x - width * 0.5 + 25 * scale, y - 5 * scale, 21 * scale, 240)
  draw.SimpleText(def.name, "MyersInstructionTitle", x - width * 0.5 + 46 * scale,
   y - 18 * scale, Color(235, 231, 218), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
  local message = phase == 1 and ("HOLD " .. key .. " — EXECUTE") or "GRAB A VICTIM TO USE"
  if IsValid(node:GetNW2Entity("HK.EnvUser")) then message = "IN USE" end
  draw.SimpleText(message, "MyersInstructionSmall", x - width * 0.5 + 46 * scale,
   y + 4 * scale, Color(190, 185, 178), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
  local at = p:GetNW2Float("HK.EnvHoldStart", 0)
  local fill = phase == 1 and at > 0 and math.Clamp((CurTime() - at) / E.HoldDuration, 0, 1) or 0
  surface.SetDrawColor(65, 40, 40, 240)
  surface.DrawRect(x - width * 0.5 + 10 * scale, y + 28 * scale, width - 20 * scale, 3 * scale)
  surface.SetDrawColor(185, 35, 25, 255)
  surface.DrawRect(x - width * 0.5 + 10 * scale, y + 28 * scale, (width - 20 * scale) * fill, 3 * scale)
 end)
 hook.Add("PopulateToolMenu","HalloweenKnife.EnvironmentOptions",function()
  spawnmenu.AddToolMenuOption("Options","Halloween Knife","HK.Environment","Environmental executions","","",function(panel)
   panel:Help("Carry a victim with Stalk I to an execution object. Hold the selected key for half a second.")
   local bind=vgui.Create("DBinder",panel);bind:SetValue(binding:GetInt());bind.OnChange=function(_,key)RunConsoleCommand("halloween_knife_environment_key",tostring(key))end;panel:AddItem(bind)
   panel:Help("Scenes: Entities > Halloween - Environment.")
  end)
 end)
end
