if SERVER then AddCSLuaFile()end
-- Aim assistance selects visible living hitboxes, never an expanded damage hull.
function HalloweenKnifeTargetTrace(p,reach,forward,preferred,cone,slopeGrab)
 if not IsValid(p) or p:GetNW2Bool("HK.Shape",false)then return end
 local start=p:GetShootPos();forward=forward or p:GetAimVector()
 local candidates=IsValid(preferred) and {preferred} or ents.FindInSphere(start,reach+40)
 local best,score
 for _,e in ipairs(candidates)do
  if IsValid(e) and e~=p and HalloweenKnifeCanHarm(e,p) and (e:IsPlayer() or e:IsNPC() or e:IsNextBot()) and e:Health()>0
   and not e:GetNW2Bool("HK.Shape",false) and not IsValid(e:GetNW2Entity("HK.ActionWeapon")) then
   if CLIENT then e:SetupBones()end
   local set=e:GetHitboxSet() or 0
   for i=0,math.min(e:GetHitBoxCount(set) or 0,64)-1 do
    local group=e:GetHitBoxHitGroup(i,set)
    if group==HITGROUP_CHEST or group==HITGROUP_STOMACH or group==HITGROUP_HEAD then
     local bone=e:GetHitBoxBone(i,set);local matrix=bone and e:GetBoneMatrix(bone)
     local lo,hi=e:GetHitBoxBounds(i,set)
     if matrix and lo and hi then
      local point=matrix*((lo+hi)*.5);local delta=point-start;local distance=delta:Length()
      local dot=distance>.01 and delta:Dot(forward)/distance or 0
      local aimDot=dot
      if slopeGrab then
       local flat=Vector(delta.x,delta.y,0);local facing=Vector(forward.x,forward.y,0)
       if flat:Length2DSqr()>.01 and facing:Length2DSqr()>.01 then aimDot=flat:GetNormalized():Dot(facing:GetNormalized())end
      end
      if distance<=reach+16 and aimDot>=math.cos(math.rad(cone or 38)) then
       local tr=util.TraceLine({start=start,endpos=start+delta:GetNormalized()*reach,filter=p,mask=MASK_SHOT})
       if tr.Entity==e and tr.Hit and tr.HitBox and tr.HitBox>=0 and not tr.StartSolid then
        local value=(1-dot)*100+tr.HitPos:Distance(start)*.15+(group==HITGROUP_HEAD and 4 or 0)
        if not score or value<score then score=value;best=tr end
       end
      end
     end
    end
   end
  end
 end
 return best
end
