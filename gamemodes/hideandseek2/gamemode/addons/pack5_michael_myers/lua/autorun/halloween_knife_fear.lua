-- Original human cower animation, triggered once near the end of Myers' rise.
-- Author: crei.k
if SERVER then AddCSLuaFile();util.AddNetworkString("HK.GetupFear")end
function HalloweenKnifeFearReaction(p)
 if not IsValid(p) or p:Health()<=0 or p:GetNW2Float("HK.FearEnd",0)<=CurTime() or IsValid(p:GetNW2Entity("HK.ActionWeapon"))then return end
 local w=p:GetNW2Entity("HK.FearWeapon");if not IsValid(w) or w:GetClass()~="weapon_halloween_knife"then return end
 return {weapon=w,sequence="hk_fear_cower",start=p:GetNW2Float("HK.FearStart",0),duration=1.6333333,
  loop=false,yaw=p:GetNW2Float("HK.FearYaw",0),victim=false,phase=7}
end
if CLIENT then
 HalloweenKnifeFrightened=setmetatable({}, {__mode="k"})
 net.Receive("HK.GetupFear",function()
  for i=1,net.ReadUInt(7)do local e=net.ReadEntity();if IsValid(e)then HalloweenKnifeFrightened[e]=CurTime()+2.2 end end
 end)
 return
end
local npcStates=setmetatable({}, {__mode="k"})
function HalloweenKnifeGetupFear(p)
 local w=p:GetActiveWeapon();if not IsValid(w) or w:GetClass()~="weapon_halloween_knife"then return end
 local frightened={}
 for _,v in ipairs(ents.FindInSphere(p:GetPos(),300))do
  if #frightened>=64 then break end
  if v:IsPlayer() and math.max(v.HS2_KitGodUntil or 0, v.HS2_RunnerShoveProtectUntil or 0, v:GetNWFloat("HS2_RunnerShoveProtectUntil",0))>CurTime()then continue end
  if v~=p and (v:IsPlayer() or v:IsNPC()) and v:Health()>0 and (not v:IsPlayer() or v:Alive())
      and not IsValid(v:GetNW2Entity("HK.ActionWeapon")) and not v:GetNW2Bool("HK.Shape",false)
      and v:GetNW2Float("HalloweenKnife.StunUntil",0)<=CurTime() and v:GetNW2Int("HK.MyersReaction",0)==0 and v:LookupBone("ValveBiped.Bip01_Head1")then
   local tr=util.TraceLine({start=p:EyePos(),endpos=v:EyePos(),filter={p,w},mask=MASK_VISIBLE})
   if not tr.Hit or tr.Entity==v then
    v:SetNW2Entity("HK.FearWeapon",w);v:SetNW2Float("HK.FearStart",CurTime());v:SetNW2Float("HK.FearEnd",CurTime()+1.6333333)
    v:SetNW2Float("HK.FearYaw",v:GetAngles().y);frightened[#frightened+1]=v
    if v:IsNPC()then
     if not npcStates[v]then npcStates[v]={state=v:GetNPCState()}end
     v:StopMoving();v:ClearSchedule();v:SetNPCState(NPC_STATE_SCRIPT)
    end
   end
  end
 end
 if #frightened>0 then net.Start("HK.GetupFear");net.WriteUInt(#frightened,7);for _,v in ipairs(frightened)do net.WriteEntity(v)end;net.Broadcast()end
end
local function restore(v)
 local s=npcStates[v];npcStates[v]=nil
 if s and IsValid(v) and v:Health()>0 and v:GetNPCState()==NPC_STATE_SCRIPT and not IsValid(v:GetNW2Entity("HK.ActionWeapon"))then v:SetNPCState(s.state)end
end
hook.Add("Think","HalloweenKnife.FearRestore",function()
 for v in pairs(npcStates)do if not IsValid(v) or not HalloweenKnifeFearReaction(v)then restore(v)end end
end)
hook.Add("PreCleanupMap","HalloweenKnife.FearRestore",function()for v in pairs(npcStates)do restore(v)end end)
hook.Add("EntityRemoved","HalloweenKnife.FearRestore",restore)
