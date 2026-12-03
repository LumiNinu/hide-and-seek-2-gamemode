if SERVER then AddCSLuaFile()end
local surfaces={"concrete","grass","dirt","gravel","metal","wood","carpet","mud"}
if SERVER then
 for _,surface in ipairs(surfaces)do for _,motion in ipairs({"walk","rush"})do for i=1,4 do
  resource.AddFile("sound/halloween/footsteps/"..surface.."_"..motion.."_"..i..".wav")
 end end end
end
hook.Add("PlayerFootstep","myers/knife/custom-step",function(p)
 if HalloweenKnifeHunt and HalloweenKnifeHunt.Weapon(p)then return true end
end)
if CLIENT then
 local states=setmetatable({}, {__mode="k"})
 local timings={halloween_walk={.34585723/2.4333334,.94921273/2.4333334,1.498697/2.4333334,2.1124861/2.4333334},
  halloween_rush={.24767403/1.7333333,.681/1.7333333,1.114/1.7333333,1.547/1.7333333}}
 local kinds={[MAT_GRASS]="grass",[MAT_DIRT]="dirt",[MAT_SAND]="dirt",[MAT_METAL]="metal",[MAT_GRATE]="metal",[MAT_WOOD]="wood"}
 function HalloweenKnifeFootstepFrame(p,w,name,cycle)
  local marks=timings[name]
  if not marks or not p:OnGround() or p:GetVelocity():Length2DSqr()<25 or p:GetNW2Bool("HK.Shape") or IsValid(p:GetNW2Entity("HK.ActionWeapon"))then states[p]=nil;return end
  if not IsValid(LocalPlayer()) or LocalPlayer():GetPos():DistToSqr(p:GetPos())>1200^2 then states[p]=nil;return end
  local state=states[p]
  if not state or state.name~=name then states[p]={name=name,cycle=cycle,last=0};return end
  local previous=state.cycle;state.cycle=cycle
  local delta=(cycle-previous)%1;if delta>.35 then return end
  for _,mark in ipairs(marks)do
   local crossed=cycle>=previous and mark>previous and mark<=cycle or cycle<previous and (mark>previous or mark<=cycle)
   if crossed then
    local tr=util.TraceLine({start=p:GetPos()+Vector(0,0,8),endpos=p:GetPos()-Vector(0,0,24),filter=p,mask=MASK_PLAYERSOLID})
    if not tr.Hit then return end
    local surface=kinds[tr.MatType] or "concrete"
    local data=util.GetSurfaceData(tr.SurfaceProps);local surfaceName=data and string.lower(data.name or "") or ""
    for _,kind in ipairs(surfaces)do if string.find(surfaceName,kind,1,true)then surface=kind;break end end
    local index=math.random(4);if index==state.last then index=index%4+1 end;state.last=index
    local rushing=name==w.RunSequence
    p:EmitSound("halloween/footsteps/"..surface.."_"..(rushing and "rush" or "walk").."_"..index..".wav",rushing and 76 or 72,100,rushing and 1 or .9,CHAN_BODY)
    return
   end
  end
 end
end
