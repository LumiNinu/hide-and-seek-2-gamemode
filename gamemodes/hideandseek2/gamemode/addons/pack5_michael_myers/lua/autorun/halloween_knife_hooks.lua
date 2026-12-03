if SERVER then AddCSLuaFile() end
local class = "weapon_halloween_knife"

-- r21: значения режима читаются из конваров; до CreateClientConVar возвращаем запасное
local function hmCV(name, def, ply)
    if ply and name == "hs2_myers_allow_jump" then return ply:GetNW2Bool("HS2_MyersAllowJump", true) and 1 or 0 end
    if ply and name == "hs2_myers_allow_crouch" then return ply:GetNW2Bool("HS2_MyersAllowCrouch", true) and 1 or 0 end
    local c = GetConVar(name)
    return c and c:GetFloat() or def
end
local function active(ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local weapon = ply:GetActiveWeapon()
    -- A newly networked weapon can exist one frame before SetupDataTables has run.
    if IsValid(weapon) and weapon:GetClass() == class and weapon.GetThirdPersonActive
        and weapon.GetSwingIndex and weapon.GetSwingFinished and weapon.GetBodyYaw
        and weapon:GetThirdPersonActive() then return weapon end
end

local function grounded(ply)
    return not ply:InVehicle() and ply:GetMoveType() == MOVETYPE_WALK and ply:WaterLevel() < 2
end

hook.Add("StartCommand", "HalloweenKnife.AttackInput", function(ply,cmd)
    if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
    local weapon = active(ply)
    if weapon then
        -- Пак вырезал прыжок из КАЖДОЙ команды, пока нож в руках, а нож у Майерса всегда.
        -- Из-за этого он не прыгал совсем, а присед не работал для CTRL+SHIFT.
        if hmCV("hs2_myers_allow_crouch", 1, ply) < 0.5 then cmd:RemoveKey(IN_DUCK) end
        if hmCV("hs2_myers_allow_jump", 1, ply) < 0.5 and not ply:GetNW2Bool("HK.Shape",false) then cmd:RemoveKey(IN_JUMP) end
        if weapon.HandleKnifeCommand then weapon:HandleKnifeCommand(cmd)end
    end
end)

-- A bounded eased step replaces target-distance acceleration and late root drift.
local function rootAt(weapon, time)
	local attack = weapon:GetAttack()
	if not attack or attack.throw then return 0 end
	local curves = HalloweenKnifeArsenal and HalloweenKnifeArsenal.RootMotion
	local curve = curves and curves[attack.sequence]
	if curve then
		local stopTime = math.min(attack.impact + 0.3, HalloweenKnifeAttackRecovery(attack))
		local function sample(at)
			local position = math.Clamp(at / attack.duration, 0, 1) * (#curve - 1)
			local index = math.floor(position) + 1

			return Lerp(position % 1, curve[index], curve[math.min(index + 1, #curve)])
		end
		local total = sample(stopTime)
		if total > 0 then
			return (attack.lungeDistance or 0) * sample(math.min(time, stopTime)) / total
		end
	end
	local start = attack.sequence == "halloween_heavy" and attack.impact - 0.32 or attack.impact * .15
	local finish = attack.impact + .18
	local t = math.Clamp((time - start) / math.max(finish - start, .1), 0, 1)
	local distance = (attack.lungeDistance or 0) * t * t * t * (t * (t * 6 - 15) + 10)
	if attack.sequence == "halloween_heavy" then
		local step = math.Clamp((time - attack.duration * 0.555) / math.max(0.2, attack.duration * 0.146), 0, 1)
		distance = distance + 7 * step * step * (3 - 2 * step)
	end

	return distance
end

function HalloweenKnifeAttackRecovery(attack)
	return math.max(attack.impact + .38, attack.duration * .72)
end

function HalloweenKnifeAssistedStep(weapon, origin, elapsed, dt, distance)
	local attack = weapon:GetAttack()
	local direction = Angle(0, weapon:GetSwingDirection().y, 0):Forward()
	local target = weapon.HKAimTarget
	if not IsValid(target) then target = weapon:GetNW2Entity("HK.LungeTarget") end
	if not attack or attack.throw or not IsValid(target) or target:Health() <= 0 then
		return distance, direction
	end
	local delta = target:GetPos() - origin
	if math.abs(delta.z) > 72 or delta:Length2D() > weapon.AimAssistRadius + 32 then
		return distance, direction
	end
	local length = delta:Length2D()
	if length < 0.01 then return 0, direction end
	direction = Vector(delta.x, delta.y, 0) / length
	local gap = math.max(0, length - math.max(32, weapon:GetMeleeReach() * 0.7))
	if elapsed >= attack.impact then return math.min(distance, gap), direction end
	local start = attack.sequence == "halloween_heavy" and attack.impact - 0.32 or attack.impact * 0.15
	local finish = math.max(start + dt, attack.impact - dt * 2)
	local function progress(time)
		local t = math.Clamp((time - start) / math.max(finish - start, dt), 0, 1)

		return t * t * (3 - 2 * t)
	end
	local current, following = progress(elapsed), progress(elapsed + dt)
	local fraction = current < 1 and (following - current) / (1 - current) or 1
	local assisted = math.min(gap * fraction, 1400 * dt)

	return math.min(math.max(distance, assisted), gap), direction
end

-- Predicted from CMoveData velocity on both realms; no accumulated client-only state.
function HalloweenKnifeGroundVelocity(current,wish,speed,dt)
    local flat=Vector(wish.x,wish.y,0)
    local moving=flat:Length2DSqr()>1
    local target=moving and flat:GetNormalized()*math.min(flat:Length2D(),speed) or vector_origin
    local blend=1-math.exp(-(moving and 10 or 14)*math.max(dt,0))
    local result=Vector(Lerp(blend,current.x,target.x),Lerp(blend,current.y,target.y),0)
    if result:Length2D()>speed then result=result:GetNormalized()*speed end
    if not moving and result:Length2DSqr()<1 then result=Vector() end
    result.z=current.z -- gravity, jumps and slope support remain with Source
    return result
end

function HalloweenKnifeGroundFacing(yaw,wish,viewYaw,dt)
    local target=wish:Angle().y
    -- Smooth turning without the previous backpedal/moonwalk rule.
    -- Always face travel direction, including backward keyboard input.
    local delta=math.AngleDifference(target,yaw)*(1-math.exp(-14*math.max(dt,0)))
    return math.NormalizeAngle(yaw+math.Clamp(delta,-560*dt,560*dt))
end

-- Scope all speed changes to the move command: the gamemode's saved speeds remain intact.
hook.Add("SetupMove", "HalloweenKnife.Movement", function(ply, mv, cmd)
    if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
    local weapon = active(ply)
    if HalloweenKnifeAction and HalloweenKnifeAction(ply) then return end
    if not weapon or not grounded(ply) or ply:GetNW2Float("HalloweenKnife.StunUntil",0) > CurTime() then return end
    if hmCV("hs2_myers_allow_crouch", 1, ply) < 0.5 then
        mv:SetButtons(bit.band(mv:GetButtons(),bit.bnot(IN_DUCK)))
    end
    local attack = weapon:GetAttack()
    local attacking = attack and weapon:GetSwingFinished() > CurTime() and CurTime() < weapon:GetSwingStarted() + HalloweenKnifeAttackRecovery(attack)
    -- r43: потолок скорости берём у игрока (его ставит режим: 210 / 420), а константы ножа
    -- (55 / 111) остаются лишь нижней границей, если режим почему-то ничего не задал
    local sprint = mv:KeyDown(IN_SPEED)
    local pursuit = sprint and ply:GetNWString("HS2_CharID", "") == "Michael_Myers" and HS2_MyersPursuitU() or 0
    local speed = sprint
        and math.max(ply:GetRunSpeed(), weapon.RunSpeed, pursuit)
        or math.max(ply:GetWalkSpeed(), weapon.WalkSpeed)
    attack = attacking and attack
    local definition = HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(weapon)
    local aiming = definition and definition.attacks[5] and definition.attacks[5].throw and weapon:GetThrowAiming()
    local desiredYaw = attacking and weapon:GetSwingDirection().y or aiming and cmd:GetViewAngles().y
    local dt = engine.TickInterval()
    local yaw = weapon:GetBodyYaw()
    if desiredYaw then
        weapon:SetBodyYaw(math.NormalizeAngle(yaw + math.Clamp(math.AngleDifference(desiredYaw, yaw) * (1 - math.exp(-12 * dt)), -240 * dt, 240 * dt)))
    end
    local committed=attack and CurTime()<weapon:GetSwingStarted()+HalloweenKnifeAttackRecovery(attack)
    if committed then
        mv:SetForwardSpeed(0);mv:SetSideSpeed(0)
        mv:SetButtons(bit.band(mv:GetButtons(),bit.bnot(bit.bor(IN_JUMP,IN_DUCK))))
        local v=mv:GetVelocity()
        if ply:OnGround() then mv:SetVelocity(Vector(0,0,v.z)) end
        mv:SetMaxSpeed(0);mv:SetMaxClientSpeed(0)
        return
    end
    if aiming then
        local moveAngle = Angle(0, mv:GetMoveAngles().y, 0)
        local direction = moveAngle:Forward() * mv:GetForwardSpeed() + moveAngle:Right() * mv:GetSideSpeed()
        speed = HalloweenKnifeArsenal.AimWalkSpeed(direction, weapon:GetBodyYaw())
    end
    if mv:KeyDown(IN_WALK) then speed = (aiming and speed or weapon.WalkSpeed) * 0.65 end
    if ply:GetNW2Bool("HK.Sense",false)then speed=weapon.WalkSpeed*.45 end
    mv:SetMaxSpeed(speed) mv:SetMaxClientSpeed(speed)
    local velocity = mv:GetVelocity()
    if ply:OnGround() and velocity:Length2D() > speed then
        local flat = Vector(velocity.x,velocity.y,0):GetNormalized() * speed
        mv:SetVelocity(Vector(flat.x,flat.y,velocity.z))
    end
    local angles = Angle(0,mv:GetMoveAngles().y,0)
    local wish = angles:Forward()*mv:GetForwardSpeed() + angles:Right()*mv:GetSideSpeed()
    if not attacking and not aiming then
        if HS2_CamLockActive and HS2_CamLockActive(ply) then
            weapon:SetBodyYaw(mv:GetMoveAngles().y)
        elseif wish:Length2DSqr() > 1 and ply:OnGround() then
            weapon:SetBodyYaw(HalloweenKnifeGroundFacing(weapon:GetBodyYaw(), wish, angles.y, dt))
        end
    end
    if ply:OnGround() then
        local smoothed=HalloweenKnifeGroundVelocity(mv:GetVelocity(),wish,speed,engine.TickInterval())
        mv:SetVelocity(smoothed)
        if wish:Length2DSqr()>1 then
            -- Source acceleration follows the eased direction instead of instantly
            -- pulling a direction change back toward the unfiltered keyboard input.
            mv:SetForwardSpeed(smoothed:Dot(angles:Forward()))
            mv:SetSideSpeed(smoothed:Dot(angles:Right()))
        end
    end

end)

hook.Add("FinishMove", "HalloweenKnife.RootMotion", function(ply, mv)
    if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
    local weapon = active(ply)
    if HalloweenKnifeAction and HalloweenKnifeAction(ply) then return end
    if not weapon or not grounded(ply) or weapon:GetSwingFinished() <= CurTime() then return end
    local attack=weapon:GetAttack()
    local elapsed=CurTime()-weapon:GetSwingStarted()
    if not attack or attack.throw or elapsed < 0 then return end
    local distance = rootAt(weapon, elapsed + engine.TickInterval()) - rootAt(weapon, elapsed)
    local direction
    distance, direction = HalloweenKnifeAssistedStep(weapon, mv:GetOrigin(), elapsed, engine.TickInterval(), distance)
    if distance <= 0 then return end
    local origin = mv:GetOrigin()
    local steps = math.max(1, math.ceil(distance / 4))
    for _ = 1, steps do
        origin = HalloweenKnifeLungeStep(ply, origin, direction * (distance / steps))
    end
    mv:SetOrigin(origin)
end)

local function sequence(ply, velocity)
    local weapon = active(ply)
    if not weapon or not weapon:HasOriginalAnimations(ply) or ply:InVehicle()
        or ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() >= 2 then return end
    local attack = weapon:GetAttack()
    if attack and weapon:GetSwingFinished() > CurTime() and
        CurTime()<weapon:GetSwingStarted()+HalloweenKnifeAttackRecovery(attack) then
        return weapon, attack.sequence, math.Clamp((CurTime()-weapon:GetSwingStarted())/attack.duration,0,0.999)
    end
    if ply:Crouching() or not ply:OnGround() then return end
    local speed = velocity:Length2D()
    local name = weapon:GetLocomotionSequence(ply, speed, weapon.LastLocomotionSequence)
    weapon.LastLocomotionSequence = name
    return weapon, name
end

hook.Add("CalcMainActivity", "HalloweenKnife.Animations", function(ply, velocity)
    if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
    local weapon, name = sequence(ply, velocity)
    if not weapon then return end
    local id = ply:LookupSequence(name)
    if id >= 0 then return ACT_MP_STAND_IDLE, id end
end)

hook.Add("UpdateAnimation", "HalloweenKnife.AnimationRate", function(ply, velocity)
    if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
    local weapon, name, cycle = sequence(ply, velocity)
    if not weapon then return end
    ply:SetRenderAngles(Angle(0,weapon:GetBodyYaw(),0))
    if CLIENT and HalloweenKnifeFootstepFrame then HalloweenKnifeFootstepFrame(ply,weapon,name,ply:GetCycle())end
    if cycle then
        ply:SetCycle(cycle)
        ply:SetPlaybackRate(0)
    else
        ply:SetPlaybackRate(weapon:GetMotionRate(name, velocity:Length2D()))
    end
    return true
end)

function HalloweenKnifeLookAngles(look,bodyYaw,idle)
    local difference=math.AngleDifference(look.y,bodyYaw)
    local front=idle and math.abs(difference)>100
    if front then difference=math.AngleDifference(look.y+180,bodyYaw)end
    return math.Clamp(difference,-65,65),math.Clamp(math.NormalizeAngle(look.p)*(front and -1 or 1),-35,35)
end
local poses = setmetatable({}, {__mode="k"})
local function clearPose(ply)
    local saved = poses[ply]
    if not saved then return end
    if IsValid(ply) then
        for bone, angle in pairs(saved.bones) do
            if bone < ply:GetBoneCount() then ply:ManipulateBoneAngles(bone,angle,false) end
        end
        if CLIENT then FindMetaTable("Entity").SetRenderAngles(ply,nil) end
    end
    poses[ply] = nil
end
hook.Add("HalloweenKnifeStopped", "HalloweenKnife.ClearPose",clearPose)
hook.Add("Think", "HalloweenKnife.HeadLook", function()
    for ply in pairs(poses) do
        local weapon = active(ply)
        if (HS2_IsEmoting and HS2_IsEmoting(ply)) or not weapon or ply:GetModel() ~= poses[ply].model or not grounded(ply) then clearPose(ply) end
    end
    for _,ply in ipairs(player.GetAll()) do
        if HS2_IsEmoting and HS2_IsEmoting(ply) then
            clearPose(ply)
        else
        local weapon = active(ply)
        if weapon and grounded(ply) then
            local head = ply:LookupBone("ValveBiped.Bip01_Head1")
            local neck = ply:LookupBone("ValveBiped.Bip01_Neck1")
            if head and neck then
                if not poses[ply] then
                    poses[ply] = {bones={[head]=ply:GetManipulateBoneAngles(head),[neck]=ply:GetManipulateBoneAngles(neck)},
                        model=ply:GetModel(),yaw=0,pitch=0}
                end
                local pose = poses[ply]
                local look = ply:EyeAngles()
                local yaw,pitch=HalloweenKnifeLookAngles(look,weapon:GetBodyYaw(),ply:GetVelocity():Length2D()<10 and not ply:GetNW2Bool("HK.Sense",false))
                if weapon:GetSwingFinished() > CurTime() then yaw=0 pitch=0 end
                local dt = math.Clamp(CLIENT and RealFrameTime() or engine.TickInterval(),0,0.05)
                local blend = 1-math.exp(-9*dt)
                pose.yaw = Lerp(blend,pose.yaw,yaw)
                pose.pitch = Lerp(blend,pose.pitch,pitch)
                ply:ManipulateBoneAngles(head,pose.bones[head]+Angle(0,-pose.pitch*0.7,pose.yaw*0.7),false)
                ply:ManipulateBoneAngles(neck,pose.bones[neck]+Angle(0,-pose.pitch*0.3,pose.yaw*0.3),false)
                if CLIENT then FindMetaTable("Entity").SetRenderAngles(ply,Angle(0,weapon:GetBodyYaw(),0)) end
            end
            if weapon:GetAttackSerial() ~= (weapon.LastFallbackGesture or 0) then
                weapon.LastFallbackGesture = weapon:GetAttackSerial()
                local retarget=HalloweenKnifeRetargetState and HalloweenKnifeRetargetState(ply)
                if not weapon:HasOriginalAnimations(ply) and not (retarget and retarget.ready)
                    and ply:GetNWString("HS2_CharID","")~="Michael_Myers"
                    and not (HalloweenKnifeArsenal and HalloweenKnifeArsenal.Get(weapon)) and weapon:GetSwingFinished() > CurTime() then
                    local attack = weapon:GetAttack()
                    ply:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD,
                        attack.heavy and ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE2 or ACT_HL2MP_GESTURE_RANGE_ATTACK_KNIFE,true)
                end
            end
        end
        end
    end
end)

hook.Remove("PlayerFootstep","HalloweenKnife.SilentSprint")

if SERVER then
    if GetConVar("hs2_addons_fastdl"):GetBool() then
        for _, directory in ipairs({"models/halloween/", "materials/models/halloween/", "materials/models/michael_myers_1978/", "sound/halloween/score/"}) do
            local files = file.Find(directory .. "*", "GAME")
            for _, name in ipairs(files) do resource.AddFile(directory .. name) end
        end
    end
    hook.Add("PlayerDeath", "HalloweenKnife.RestoreOnDeath", function(ply)
        local weapon = ply.HalloweenKnifeCharacter
        if IsValid(weapon) then weapon:StopKnife() end
    end)
    hook.Add("PlayerSpawn", "HalloweenKnife.RestoreOnSpawn", function(ply)
        local weapon = ply.HalloweenKnifeCharacter
        if IsValid(weapon) then weapon:StopKnife() end
    end)
    return
end

local function cameraWeapon(ply)
    -- режим первого лица: возвращаем nil, дальше считает штатная камера GMod
    if HS2_MyersFP and HS2_MyersFP(ply) then return nil end
    local weapon = active(ply)
    if weapon and weapon:GetThirdPersonActive() and not ply:InVehicle()
        and ply:GetViewEntity() == ply then return weapon end
end

hook.Add("CalcView", "HalloweenKnife.ThirdPerson", function(ply, origin, angles, fov, znear, zfar)
    if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
    if HalloweenKnifeCinematicView then local view=HalloweenKnifeCinematicView(ply);if view then return view end end
    local cameraW=cameraWeapon(ply);if not cameraW then return end
    local ignored={ply,cameraW};local held=cameraW:GetNW2Entity("HK.Target");if IsValid(held)then ignored[#ignored+1]=held;local hw=held.GetActiveWeapon and held:GetActiveWeapon();if IsValid(hw)then ignored[#ignored+1]=hw end end
    fov=math.Clamp(fov + hmCV("hs2_myers_tp_fov", -15), 40, 110)
    local focus = origin + Vector(0,0,hmCV("hs2_myers_tp_height", 6))
    local desired = focus - angles:Forward()*hmCV("hs2_myers_tp_dist", 86)
        + angles:Right()*hmCV("hs2_myers_tp_shoulder", 20)
    local tr = util.TraceHull({start = origin, endpos = desired, filter = ignored, mask = MASK_SOLID,
        mins = Vector(-5,-5,-5), maxs = Vector(5,5,5)})
    local position = tr and not tr.StartSolid and tr.HitPos or origin
    if tr and tr.Hit and not tr.StartSolid and tr.HitNormal then position = position + tr.HitNormal*2 end
    if ply:GetNW2Bool("HK.Shape") then
     local t=math.Clamp((CurTime()-ply:GetNW2Float("HK.ShapeDashStart",-10))/(HalloweenKnifeShapeConfig and HalloweenKnifeShapeConfig.dash or 1.2),0,1)
     fov=fov+12*math.sin(math.pi*t)
    end
    if HalloweenKnifeShapePassageOffset then position=position+HalloweenKnifeShapePassageOffset(ply)end
    local base={origin = position, angles = angles, fov = fov, znear = 2, zfar = zfar, drawviewer = true}
    local view = (HalloweenKnifeSenseView and HalloweenKnifeSenseView(ply,origin,angles,fov,zfar,base)) or base
    return (HalloweenKnifeExecutionReturnView and HalloweenKnifeExecutionReturnView(ply,view)) or view
end)

hook.Add("ShouldDrawLocalPlayer", "HalloweenKnife.DrawPlayer", function(ply)
    if HS2_MyersFP and HS2_MyersFP(ply) then return false end
    if HalloweenKnifeSenseBlend and HalloweenKnifeSenseBlend()>=.97 then return false end
    if HalloweenKnifeAction and HalloweenKnifeOptions.Camera:GetInt()==0 then local a=HalloweenKnifeAction(ply);if a and (a.phase==2 or a.phase==3)then return true end end
    if cameraWeapon(ply) then return true end
end)
