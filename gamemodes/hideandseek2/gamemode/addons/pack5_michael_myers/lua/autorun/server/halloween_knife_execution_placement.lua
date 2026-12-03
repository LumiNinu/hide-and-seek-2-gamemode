local E=HalloweenKnifeEnvironment;local active=setmetatable({}, {__mode="k"})
function E.PlacementClear(node,owner,victim)
 if not IsValid(node)then return false end
 if HalloweenKnifeOptions.AllowClipping:GetBool()then return true end
 local def=E.Catalog[node.EnvironmentID];if not def then return false end
 local origin=E.SceneFrame(node,node.EnvironmentID);local ignore={node};if IsValid(owner)then ignore[#ignore+1]=owner end;if IsValid(victim)then ignore[#ignore+1]=victim end
 local foot=E.SceneToWorld(node,Vector(unpack(def.groundPoint or {0,0,0})))
 local height=math.Clamp((def.renderHeight or 128)+32,104,2048)
 local ceiling=util.TraceLine({start=foot+Vector(0,0,4),endpos=foot+Vector(0,0,height),filter=ignore,mask=MASK_SOLID_BRUSHONLY})
 -- A low ceiling cannot contain either actor. Tall scenery may touch upper beams.
 if ceiling.StartSolid or ceiling.Hit and ceiling.HitPos.z-foot.z<76 then return false end
 local hull=util.TraceHull({start=origin+Vector(0,0,1),endpos=origin+Vector(0,0,1),mins=Vector(-16,-16,0),maxs=Vector(16,16,72),filter=ignore,mask=MASK_PLAYERSOLID})
 return not hull.StartSolid and not hull.AllSolid
end
function E.BeginPlacementCollision(s)
 if not s or not IsValid(s.p) or not IsValid(s.v) or not HalloweenKnifeOptions.AllowClipping:GetBool()then return end
 s.placementClipping=true;s.placementActors={}
 for _,actor in ipairs({s.p,s.v})do
  s.placementActors[#s.placementActors+1]={entity=actor,solid=actor:GetSolid(),move=actor:GetMoveType(),group=actor:GetCollisionGroup(),position=actor:GetPos()}
  actor:SetSolid(SOLID_NONE);actor:SetMoveType(MOVETYPE_NONE);active[actor]=s
 end
end
function E.RestorePlacementCollision(s)
 if not s or not s.placementActors then return end
 for _,saved in ipairs(s.placementActors)do
  local actor=saved.entity;active[actor]=nil
  if IsValid(actor)then
   -- End at the valid pre-execution location, rather than extracting through a wall.
   if actor:Health()>0 then actor:SetPos(saved.position);actor:SetLocalVelocity(vector_origin)end
   actor:SetSolid(saved.solid);actor:SetMoveType(saved.move);actor:SetCollisionGroup(saved.group)
  end
 end
 s.placementActors=nil
end
hook.Add("PlayerSpawn","myers/knife/placement-spawn",function(p)local s=active[p];if s then E.RestorePlacementCollision(s)end end)
hook.Add("PreCleanupMap","myers/knife/placement-cleanup",function()for _,s in pairs(active)do E.RestorePlacementCollision(s)end end)
timer.Create("myers/knife/placement-lifetime",.1,0,function()
 for actor,s in pairs(active)do if not IsValid(actor) or not IsValid(s.w) or s.w.HKGrab~=s then E.RestorePlacementCollision(s)end end
end)
