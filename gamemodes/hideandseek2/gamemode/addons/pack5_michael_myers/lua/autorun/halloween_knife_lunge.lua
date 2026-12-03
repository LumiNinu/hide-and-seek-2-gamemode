if SERVER then AddCSLuaFile()end
-- Sweep the full player hull up/across/down rather than pushing horizontally into ramps.
function HalloweenKnifeLungeStep(p,origin,delta,traceFilter)
 local mins,maxs=p:GetHull();local lift=Vector(0,0,.25)
 local step=math.Clamp(p:GetStepSize(),0,18)
 local function trace(a,b)
  return util.TraceHull({start=a,endpos=b,mins=mins,maxs=maxs,filter=traceFilter or p,
   mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})
 end
 local function floor(tr)
  if not tr.Hit or tr.StartSolid or tr.HitNormal.z<.7 then return false end
  local e=tr.Entity
  return not (IsValid(e) and (e:IsPlayer() or e:IsNPC() or e:IsNextBot()))
 end
 local support=trace(origin+lift,origin-Vector(0,0,4))
 if not floor(support) or (not p:OnGround() and p:GetVelocity().z>35)then return origin end
 local best=origin;local progress=0;local direction=delta:GetNormalized()
 local function route(height)
  local up=trace(origin+lift,origin+Vector(0,0,height+.25))
  if up.StartSolid then return end
  local across=trace(up.HitPos,up.HitPos+delta)
  if across.StartSolid then return end
  local landing=trace(across.HitPos,across.HitPos-Vector(0,0,height+4.5))
  if not floor(landing) or landing.HitPos.z-support.HitPos.z>step+.1 then return end
  local pos=landing.HitPos+Vector(0,0,.03125)
  local traveled=(pos-origin):Dot(direction)
  if traveled>progress then best=pos;progress=traveled end
 end
 route(0);route(step)
 return best
end
