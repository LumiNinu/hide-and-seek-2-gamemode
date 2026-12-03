-- Contact effects use original scene cue times and the rendered victim pose.
-- Author: crei.k
if SERVER then AddCSLuaFile()return end
local E=HalloweenKnifeEnvironment
local head,chest,neck="Head1","Spine2","Neck1"
local function hit(t,bone,strength,source)return {time=t,bone=bone,strength=strength or .7,source=source}end
-- Seconds from the source Level Sequences, not fractions of total duration.
local impacts={
 [1]={hit(2.8,neck,1),hit(3.9,neck,.3)},
 [2]={hit(1.2,head,.45),hit(7.8,head,1,"HeavyObject")},
 [3]={hit(5.466667,head,1,"knife")},
 [4]={hit(12.633333,chest,1,"stick")},
 [5]={hit(4,neck,1,"Barbell")},
 [6]={hit(10.166667,head,1)},
 [8]={hit(6.783333,chest,1,"knife"),hit(6.883333,chest,.25,"knife")},
 [9]={hit(.9,head,.35,"Phone")},
 [12]={hit(3,head,.7),hit(5.9,head,1)},
 [13]={hit(6.333333,head,1)},
 [14]={hit(3.266667,head,.65)},
 [15]={hit(1.466667,head,.5),hit(9.466667,head,.8),hit(10.933333,head,.5)},
 [17]={hit(1.766667,head,.45,"Flamingo"),hit(7.333333,head,1,"Flamingo")},
 [18]={hit(.566667,head,.7),hit(6.966667,head,.8)},
 [20]={hit(4.066667,head,.7),hit(12.166667,neck,1,"WoodStake")},
 [21]={hit(16.533333,head,1)},
 [22]={hit(4.533333,head,.8)},
 [24]={hit(5.133333,neck,1)},
 [26]={hit(1.766667,head,.45,"Umbrella"),hit(7.333333,head,1,"Umbrella")},
 [27]={hit(5.4,neck,.85,"Screwdriver"),hit(9.833333,head,.9,"Screwdriver"),hit(14.333333,head,1,"Pliers")},
 [28]={hit(.85,head,.5),hit(7.766667,neck,1)},
 [29]={hit(.85,head,.5),hit(7.766667,neck,1)},
 [30]={hit(1.5,head,.85)},
 [31]={hit(2.5,chest,.8,"knife"),hit(3.466667,chest,.8,"knife"),hit(6.1,chest,1,"knife"),hit(7.533333,chest,.3,"knife")},
 [32]={hit(6.033333,"Spine1",1)},
 [33]={hit(2,neck,1)},
 [34]={hit(2,neck,1)},
 [35]={hit(2.8,neck,1),hit(3.9,neck,.3)},
 [38]={hit(1.2,head,.45),hit(7.8,head,1,"HeavyObject")},
 [39]={hit(3.566667,head,.4),hit(6.666667,head,1)},
 [40]={hit(2.3,neck,1,"Hook"),hit(2.9,neck,.3,"Hook")}
}
E.ImpactEvents=impacts
local function scenePoint(node,pos,id)
 local p=isvector(pos) and pos or Vector(unpack(pos))
 return E.SceneToWorld and E.SceneToWorld(node,p,id) or node:LocalToWorld(p)
end
local function matrixFor(v,bone)
 local state=HalloweenKnifeRetargetState and HalloweenKnifeRetargetState(v)
 local index=v:LookupBone("ValveBiped.Bip01_"..bone)
 if not index then return end
 return state and state.output and CurTime()-(state.outputAt or 0)<.15 and state.output[index] or v:GetBoneMatrix(index)
end
local function effectVictim(node)
 local owner=node:GetNW2Entity("HK.EnvUser")
 local weapon=IsValid(owner) and owner:GetActiveWeapon()
 return IsValid(weapon) and weapon:GetNW2Entity("HK.Target"),owner
end
local function weaponOrigin(node,def,event)
 if event.source=="knife" then local m=node.HKRenderedKnifeMatrix;return m and m:GetTranslation()end
 if not event.source then return end
 local best
 for i,p in ipairs(def.parts)do
  if string.find(string.lower(p.name or ""),string.lower(event.source),1,true)
   or string.find(string.lower(p.model or ""),string.lower(event.source),1,true)then
   local m=node.HKPreviousFrames and node.HKPreviousFrames[i]
   if m then best=m:GetTranslation()end
  end
 end
 return best
end
function E.UpdateImpacts(node,def,time,active,stamp)
 if node.HKImpactStamp~=stamp then node.HKImpactStamp=stamp;node.HKImpactEvents={}end
 if not active then return end
 for i,event in ipairs(def.bloodEvents or impacts[def.id] or {})do
  if time>=event.time and not node.HKImpactEvents[i]then
   node.HKImpactEvents[i]=true
   if time-event.time<.2 and HalloweenKnifeBlood and EyePos():DistToSqr(node:GetPos())<1400^2 then
    local v,owner=effectVictim(node)
    local m=IsValid(v) and matrixFor(v,event.bone)
    if m then
     local center=m:GetTranslation();local source=weaponOrigin(node,def,event)
     if not source and IsValid(owner)then local hand=matrixFor(owner,"R_Hand");source=hand and hand:GetTranslation()end
     local direction=source and source-center or -node:GetForward()
     if direction:LengthSqr()<.01 then direction=-node:GetForward()end
     direction:Normalize()
     -- Contact lies on the rendered anatomical region, never on the player's
     -- collision origin, which remains on the floor throughout the cinematic.
     local pos=center+direction*(event.bone==chest and 4 or 2)
     if event.pos then pos=scenePoint(node,event.pos,def.id)end
     HalloweenKnifeBlood.Draw(v,5,event.strength,pos,direction)
    end
   end
  end
 end
end
function E.UpdateBreaks(node,def,time,active,stamp)
 if node.HKBreakStamp~=stamp then node.HKBreakStamp=stamp;node.HKBrokenEvents={}end
 E.UpdateImpacts(node,def,time,active,stamp)
 if E.UpdateCampfireImpact then E.UpdateCampfireImpact(node,def,time,active,stamp)end
 for i,event in ipairs(def.breakEvents or {})do
  if active and time>=event.time and not node.HKBrokenEvents[i]then
   node.HKBrokenEvents[i]=true
   if time-event.time<.25 and EyePos():DistToSqr(node:GetPos())<1200^2 then
    local pos=scenePoint(node,event.pos,def.id)
    local emitter=ParticleEmitter(pos,false)
    if emitter then
     for n=1,18 do
      local particle=emitter:Add(event.glass and "effects/fleck_glass"..(n%3+1) or "particle/particle_smokegrenade",pos+VectorRand()*3)
      if particle then
       particle:SetVelocity(VectorRand()*45+Vector(0,0,20));particle:SetDieTime(event.glass and 1.2 or .6)
       particle:SetStartAlpha(170);particle:SetEndAlpha(0);particle:SetStartSize(event.glass and 1.6 or 3);particle:SetEndSize(event.glass and .4 or 12)
       particle:SetGravity(Vector(0,0,event.glass and -200 or 8));particle:SetColor(160,170,165);particle:SetRoll(n);particle:SetRollDelta(n%3-1)
      end
     end
     emitter:Finish()
    end
   end
  end
 end
end
