-- Adapted from Realtime Blood Trailing by Viper (Steam ID 3777127141).
-- https://steamcommunity.com/sharedfiles/filedetails/?id=3777127141
-- SWEP integration and resource limits: crei.k. Original author credit retained.
local active={};local particleWindow,particleBudget=0,24
local cv_enabled            = CreateClientConVar("halloween_knife_trailing_enabled", "1", true, false)
local cv_width              = CreateClientConVar("halloween_knife_trailing_width", "0.02", true, false)
local cv_height             = CreateClientConVar("halloween_knife_trailing_height", "0.05", true, false)
local cv_maxsteps           = CreateClientConVar("halloween_knife_trailing_maxsteps", "20", true, false)
local cv_dripspeed          = CreateClientConVar("halloween_knife_trailing_dripspeed", "0.85", true, false)
local cv_dripgap            = CreateClientConVar("halloween_knife_trailing_dripgap", "0.5", true, false)
local cv_pauseenabled       = CreateClientConVar("halloween_knife_trailing_pauseenabled", "0", true, false)
local cv_pausechance        = CreateClientConVar("halloween_knife_trailing_pausechance", "25", true, false)
local cv_imperfections      = CreateClientConVar("halloween_knife_trailing_imperfections", "0", true, false)
local cv_imperfectionchance = CreateClientConVar("halloween_knife_trailing_imperfectionchance", "25", true, false)

local matFlesh = Material("decals/blood1")
local matFloor = Material("decals/blood1")

local particleSize = 1.4
local effectTbl = {
    {"halloween/blood/drop1_particle", particleSize},
    {"halloween/blood/drop2_particle", particleSize},
}

local SpawnBloodParticle
local SpawnDelayedBloodParticle

local function StartDripTrail(ent, boneID, localPos, localNormal, overrideMaxSteps)
    if not IsValid(ent) or not cv_enabled:GetBool() then return end
    local count=0
    for id,expiry in pairs(active)do if expiry<CurTime() or not timer.Exists(id)then active[id]=nil else count=count+1 end end
    if count>=16 or EyePos():DistToSqr(ent:GetPos())>1200^2 then return end

    local maxSteps  = math.Clamp(overrideMaxSteps or cv_maxsteps:GetInt(),1,24)
    local dripSpeed = math.Clamp(cv_dripspeed:GetFloat(),.1,3)
    local dripGap   = math.Clamp(cv_dripgap:GetFloat(),.05,1.5)

    local stepDelay = math.max(0.01, 0.08 / math.max(0.01, dripSpeed))

    local timerID = "HalloweenKnifeBloodDrip_" .. ent:EntIndex() .. "_" .. SysTime() .. "_" .. math.random(1, 9999)
    active[timerID]=CurTime()+maxSteps*stepDelay+3
    ent.HKHasTrailingBlood=true
    local sourceModel = ent:GetModel()
    local currentStep = 0
    local canPause = true

    timer.Create(timerID, stepDelay, maxSteps, function()
        local intensity=GetConVar("halloween_knife_blood")
        if not cv_enabled:GetBool() or HalloweenKnifeOptions.BloodScale:GetFloat()<=0 or (intensity and intensity:GetFloat()<=0) or CurTime()>(active[timerID] or 0)then timer.Remove(timerID);return end
        if not IsValid(ent) then 
            local rag = nil
            if IsValid(rag) then
                ent = rag
            else
                timer.Remove(timerID) 
                return 
            end
        end

        if cv_pauseenabled:GetBool() and canPause and currentStep > 0 and (currentStep % 3 == 0) then
            if math.random(1, 100) <= cv_pausechance:GetInt() then
                canPause = false
                timer.Pause(timerID)
                local pauseDuration = math.Rand(0.4, 1.2) / math.max(0.1, dripSpeed)
                timer.Simple(pauseDuration, function()
                    if timer.Exists(timerID) then
                        timer.UnPause(timerID)
                        timer.Simple(0.5, function()
                            canPause = true
                        end)
                    end
                end)
                return
            end
        end

        currentStep = currentStep + 1

        -- Read prepared bones; never force nested animation setup.
        if ent:GetModel() ~= sourceModel then timer.Remove(timerID) return end
        local state = HalloweenKnifeRetargetState and HalloweenKnifeRetargetState(ent)
        local mat = state and state.output and CurTime() - (state.outputAt or 0) < 0.15
            and state.output[boneID] or ent:GetBoneMatrix(boneID)
        if not mat then 
            timer.Remove(timerID)
            return 
        end

        local bPos = mat:GetTranslation()
        local bAng = mat:GetAngles()

        local worldGravity = bPos + Vector(0, 0, -1)
        local localGravity = WorldToLocal(worldGravity, angle_zero, bPos, bAng):GetNormalized()

        local dot = localGravity:Dot(localNormal)
        local slideDir = (localGravity - (localNormal * dot)):GetNormalized()

        if cv_imperfections:GetBool() and math.random(1, 100) <= cv_imperfectionchance:GetInt() then
            local sideDir = slideDir:Cross(localNormal):GetNormalized()
            local jitterAmount = math.Rand(-0.35, 0.35)
            slideDir = (slideDir + (sideDir * jitterAmount)):GetNormalized()
        end

        localPos = localPos + (slideDir * dripGap)

        if localPos:LengthSqr() > 64^2 then timer.Remove(timerID) return end
        local worldPos = LocalToWorld(localPos, angle_zero, bPos, bAng)
        local worldNormal = LocalToWorld(localNormal, angle_zero, vector_origin, bAng)

        local tr = util.TraceLine({
            start = worldPos + (worldNormal * 4),
            endpos = worldPos - (worldNormal * 4),
            filter = function(hit) return hit == ent end
        })

        if tr.Hit and tr.Entity == ent then
            localPos = WorldToLocal(tr.HitPos, angle_zero, bPos, bAng)
            localNormal = WorldToLocal(tr.HitNormal, angle_zero, vector_origin, bAng)

            if tr.StartSolid or tr.AllSolid or tr.HitPos:DistToSqr(ent:GetPos())>160^2 then timer.Remove(timerID);return end
            if HalloweenKnifeBlood and HalloweenKnifeBlood.ActorStain then
                HalloweenKnifeBlood.ActorStain(ent, tr.HitPos, tr.HitNormal, .07)
            end
        else
            SpawnDelayedBloodParticle(worldPos, Vector(0, 0, -1), ent)
            timer.Remove(timerID)
        end
    end)
end

function SpawnBloodParticle(startPos, initialDir, ignoreEnt)
    local intensity=GetConVar("halloween_knife_blood")
    if not cv_enabled:GetBool() or HalloweenKnifeOptions.BloodScale:GetFloat()<=0 or (intensity and intensity:GetFloat()<=0) or EyePos():DistToSqr(startPos)>1200^2 then return end
    if CurTime()>particleWindow then particleWindow=CurTime()+1;particleBudget=24 end
    if particleBudget<=0 then return end
    particleBudget=particleBudget-1
    local emitter = ParticleEmitter(startPos, false)
    if not IsValid(emitter) then return end

    local curEffect = effectTbl[math.random(1, #effectTbl)]
    local part = emitter:Add(curEffect[1], startPos)

    if part then
        part:SetDieTime(2)

        part:SetStartAlpha(255)
        part:SetEndAlpha(155)

        part:SetStartSize(curEffect[2])
        part:SetEndSize(math.max(0.5, curEffect[2] - 1.5))

        part:SetStartLength(2)
        part:SetEndLength(0)

        local dir = initialDir or Vector(0, 0, -1)
        dir:Rotate(Angle(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10)))

        part:SetGravity(Vector(0, 0, -600))
        part:SetVelocity(dir * math.random(50, 120))
        part:SetAngleVelocity(Angle(0, math.random(-90, 90), 0))
        part:SetAngles(Angle(0, math.random(0, 180), 90))

        local lastPos = startPos

        part:SetNextThink(CurTime())
        part:SetThinkFunction(function(p)
            if not p then return end
            local curPos = p:GetPos()

            local tr = util.TraceHull({
                start = lastPos,
                endpos = curPos,
                mins = Vector(-1, -1, -1),
                maxs = Vector(1, 1, 1),
                filter = function(hit)
                    if IsValid(ignoreEnt) and hit == ignoreEnt then return false end
                    return true
                end,
                mask = MASK_SHOT
            })

            if tr.Hit then
                p:SetDieTime(0)
                if tr.HitSky or tr.StartSolid or tr.AllSolid then return end
                local targetEnt = tr.Entity

                if IsValid(targetEnt) and (targetEnt:IsNPC() or targetEnt:IsNextBot() or targetEnt:IsPlayer() or targetEnt:GetClass() == "prop_ragdoll") then
                    local nearestBone = 0
                    local nearestDist = math.huge

                    for i = 0, targetEnt:GetBoneCount() - 1 do
                        local boneMatrix = targetEnt:GetBoneMatrix(i)
                        local bonePos = boneMatrix and boneMatrix:GetTranslation() or targetEnt:GetBonePosition(i)

                        if bonePos and bonePos ~= Vector(0, 0, 0) then
                            local distSq = bonePos:DistToSqr(tr.HitPos)
                            if distSq < nearestDist then
                                nearestDist = distSq
                                nearestBone = i
                            end
                        end
                    end

                    -- Existing rendered bone pose is sufficient.
                    local boneMatrix = targetEnt:GetBoneMatrix(nearestBone)
                    local localPos = tr.HitPos
                    local localNormal = tr.HitNormal

                    if boneMatrix then
                        local bPos, bAng = boneMatrix:GetTranslation(), boneMatrix:GetAngles()
                        localPos = WorldToLocal(tr.HitPos, angle_zero, bPos, bAng)
                        localNormal = WorldToLocal(tr.HitNormal, angle_zero, vector_origin, bAng)
                    end

                    if boneMatrix and nearestDist <= 40^2 then
                        StartDripTrail(targetEnt, nearestBone, localPos, localNormal, 5)
                    end
                elseif tr.HitWorld or (IsValid(targetEnt) and targetEnt:GetClass()=="prop_physics")then
                    local floorWidth = 0.08
                    local floorHeight = 0.08
                    local hitEnt = (tr.Hit and IsValid(tr.Entity)) and tr.Entity or Entity(0)
                    if HalloweenKnifeBlood and HalloweenKnifeBlood.WorldStain then
                        HalloweenKnifeBlood.WorldStain(tr.HitPos,tr.HitNormal)
                    end
                end
                return
            end

            lastPos = curPos
            p:SetStartLength(math.Clamp(p:GetVelocity():Length() / 150,0,4))
            p:SetNextThink(CurTime() + 0.04)
        end)
    end

    emitter:Finish()
end

function SpawnDelayedBloodParticle(startPos, initialDir, ignoreEnt)
    timer.Simple(0.5, function()
        SpawnBloodParticle(startPos, initialDir, ignoreEnt)
    end)
end


function HalloweenKnifeStartBloodTrail(ent,pos,normal)
 if not cv_enabled:GetBool() or not IsValid(ent)then return false end
 local best,bone,mat
 for i=0,(ent:GetBoneCount() or 0)-1 do
  local m=ent:GetBoneMatrix(i)
  if m then local d=m:GetTranslation():DistToSqr(pos);if not best or d<best then best=d;bone=i;mat=m end end
 end
 if not mat or best>40^2 then return false end
 local localPos=WorldToLocal(pos,angle_zero,mat:GetTranslation(),mat:GetAngles())
 local localNormal=WorldToLocal(normal,angle_zero,vector_origin,mat:GetAngles())
 StartDripTrail(ent,bone,localPos,localNormal)
 return true
end
local function transfer(owner,rag)
 if IsValid(owner) and owner.HKHasTrailingBlood and IsValid(rag) and owner:GetModel()==rag:GetModel() and not rag.HKTrailingTransferred then
  rag:SnatchModelInstance(owner);rag.HKTrailingTransferred=true;rag.HKHasTrailingBlood=true
  if HalloweenKnifeBlood and HalloweenKnifeBlood.TransferActorMarks then
   HalloweenKnifeBlood.TransferActorMarks(owner,rag)
  end
 end
end
hook.Add("CreateClientsideRagdoll","HalloweenKnife.TrailingTransfer",transfer)
hook.Add("CreateEntityRagdoll","HalloweenKnife.TrailingTransfer",transfer)
hook.Add("PostCleanupMap","HalloweenKnife.TrailingCleanup",function()
 for id in pairs(active)do timer.Remove(id)end;active={}
end)
