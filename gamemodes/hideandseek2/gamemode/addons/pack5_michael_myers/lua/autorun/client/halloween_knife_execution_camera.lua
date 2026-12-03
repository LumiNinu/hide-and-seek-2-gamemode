-- Execution views use the server's existing HK.ActionWeapon/HK.Start session.
local settings = {
	fov = CreateClientConVar("mm_execution_camera_fov", "55", true, false, "Cinematic execution FOV", 40, 80),
	distance = CreateClientConVar("mm_execution_camera_distance", "135", true, false, "Opening face distance", 60, 225),
	close = CreateClientConVar("mm_execution_camera_close", "57", true, false, "Close face distance", 25, 98),
	duration = CreateClientConVar("mm_execution_camera_duration", "2.4", true, false, "Camera push duration", 0.5, 6),
	transition = CreateClientConVar("mm_execution_camera_transition", "0.4", true, false, "Camera transition seconds", 0.1, 1),
	shake = CreateClientConVar("mm_execution_camera_shake", "0.2", true, false, "Impact camera shake", 0, 2),
}
local shot, returning, lastSafe
local HULL_MIN = Vector(-4, -4, -4)
local HULL_MAX = Vector(4, 4, 4)
local SAFE_OFFSETS = {Vector(0, 0, 64), Vector(64, 0, 32), Vector(-64, 0, 32)}
local function validVector(value)
	return isvector(value) and value.x == value.x and value.y == value.y and value.z == value.z
		and math.abs(value.x) < 1000000 and math.abs(value.y) < 1000000 and math.abs(value.z) < 1000000
end
local function eased(value)
	local t = math.Clamp(value, 0, 1)

	return t * t * (3 - 2 * t)
end
local function head(actor)
	if not IsValid(actor) then return end
	local position = HalloweenKnifeAnimatedHead and HalloweenKnifeAnimatedHead(actor)
	if validVector(position) and position:DistToSqr(actor:GetPos()) < 256 ^ 2 then return position end
	local bone = actor:LookupBone("ValveBiped.Bip01_Head1")
	local matrix = bone and actor:GetBoneMatrix(bone)
	position = matrix and matrix:GetTranslation()
	if validVector(position) and position:DistToSqr(actor:GetPos()) < 256 ^ 2 then return position end
	position = actor:EyePos()

	return validVector(position) and position or actor:GetPos() + Vector(0, 0, 64)
end
local function ignoreActors(owner, victim, weapon)
	return function(entity)
		return entity ~= owner and entity ~= victim and entity ~= weapon
			and not (IsValid(entity) and entity:IsWeapon())
	end
end
local function faceBasis(actor)
	local attachmentId = actor:LookupAttachment("eyes")
	local eyes = attachmentId and attachmentId > 0 and actor:GetAttachment(attachmentId)
	if eyes and isangle(eyes.Ang) then
		local forward = eyes.Ang:Forward()
		if validVector(forward) then return forward:Angle() end
	end

	return actor:GetAngles()
end
local function safeTrace(from, to, ignore, hull)
	if not validVector(from) or not validVector(to) then
		return {Hit = true, StartSolid = true, AllSolid = true, HitPos = vector_origin, HitNormal = vector_up}
	end
	local query = {start = from, endpos = to, filter = ignore, mask = MASK_SHOT}
	if hull then query.mins, query.maxs = HULL_MIN, HULL_MAX end
	local result
	if hull then result = util.TraceHull(query) else result = util.TraceLine(query) end
	if not istable(result) then
		return {Hit = true, StartSolid = true, AllSolid = true, HitPos = from, HitNormal = vector_up}
	end
	if not validVector(result.HitPos) then result.HitPos = result.Hit and from or to end
	if not validVector(result.HitNormal) then result.HitNormal = vector_up end

	return result
end
local function clearAt(position, ignore)
	local trace = safeTrace(position, position, ignore, true)

	return not trace.StartSolid and not trace.AllSolid
end
local function camera(from, wanted, ignore)
	local trace = safeTrace(from, wanted, ignore, true)
	if trace.StartSolid or trace.AllSolid then
		if clearAt(wanted, ignore) then return wanted end
		if shot and clearAt(shot.origin, ignore) then return shot.origin end
		if clearAt(lastSafe, ignore) then return lastSafe end
		for _, offset in ipairs(SAFE_OFFSETS) do
			local position = wanted + offset
			if clearAt(position, ignore) then return position end
		end

		return validVector(lastSafe) and lastSafe or from
	end

	return trace.HitPos + (trace.Hit and trace.HitNormal * 3 or vector_origin)
end
local function visible(from, to, ignore)
	local trace = safeTrace(from, to, ignore, false)

	return not trace.Hit and not trace.StartSolid and not trace.AllSolid
end
local function finishShot(player)
	if shot and shot.view and IsValid(player) and player:Alive() then
		returning = {start = CurTime(), view = shot.view, player = player}
	else
		returning = nil
	end
	shot = nil
end
function HalloweenKnifeExecutionCameraImpact(victim, strength)
	if not shot or shot.victim ~= victim then return end
	shot.impact = CurTime()
	shot.strength = math.Clamp(strength or 1, 0, 2)
end
function HalloweenKnifeExecutionView(player, action)
	if not IsValid(player) or not player:Alive() or not action or not IsValid(action.weapon) then
		finishShot(player)

		return
	end
	local mode = HalloweenKnifeOptions.Camera:GetInt()
	if mode == 1 then return end
	local owner = action.weapon:GetOwner()
	local victim = action.weapon:GetNW2Entity("HK.Target")
	if not IsValid(owner) or not IsValid(victim) or not owner:Alive() then
		finishShot(player)

		return
	end
	if mode == 0 then
		local actor = action.victim and player or owner
		local origin = head(actor)
		local angles = player:EyeAngles()
		angles = Angle(math.Clamp(math.NormalizeAngle(angles.p), -89, 30), angles.y, angles.r)
		origin = origin + Angle(0, action.yaw or actor:GetAngles().y, 0):Forward() * 3 + Vector(0, 0, 3)

		return {origin = origin, angles = angles, fov = player:GetFOV(), znear = 1, drawviewer = true}
	end
	local focus = head(victim)
	local basis = faceBasis(victim)
	local ignore = ignoreActors(owner, victim, action.weapon)
	if not shot or shot.weapon ~= action.weapon or shot.start ~= action.start then
		returning = nil
		shot = {
			weapon = action.weapon, victim = victim, start = action.start, opened = CurTime(),
			angle = player:EyeAngles(), fov = player:GetFOV(), side = 1,
		}
		local left = focus + basis:Forward() * settings.distance:GetFloat() - basis:Right() * 26
		local right = focus + basis:Forward() * settings.distance:GetFloat() + basis:Right() * 26
		if not visible(right, focus, ignore) and visible(left, focus, ignore) then shot.side = -1 end
	end
	local elapsed = math.max(0, CurTime() - action.start)
	local remaining = math.max(0, action.duration - elapsed)
	local push = eased(elapsed / settings.duration:GetFloat())
	push = push * eased(remaining / settings.transition:GetFloat())
	local distance = Lerp(push, settings.distance:GetFloat(), settings.close:GetFloat())
	local wanted = focus + basis:Forward() * distance + basis:Right() * (26 * shot.side) + Vector(0, 0, 4)
	local goal = camera(focus, wanted, ignore)
	local blend = 1 - math.exp(-8 * math.min(FrameTime(), 0.1))
	local origin = camera(focus, shot.origin and LerpVector(blend, shot.origin, goal) or goal, ignore)
	shot.origin = origin
	local look = (focus - origin):Angle()
	local transition = eased((CurTime() - shot.opened) / settings.transition:GetFloat())
	local angles = LerpAngle(transition, shot.angle, look)
	local shakeAge = shot.impact and CurTime() - shot.impact or 1
	if shakeAge < 0.22 then
		local amplitude = settings.shake:GetFloat() * (shot.strength or 1) * (1 - shakeAge / 0.22)
		angles.p = angles.p + math.sin(shakeAge * 90) * amplitude
		angles.y = angles.y + math.sin(shakeAge * 110) * amplitude * 0.5
	end
	shot.view = {
		origin = origin, angles = angles, fov = Lerp(transition, shot.fov, settings.fov:GetFloat()),
		znear = 1, drawviewer = true,
	}

	return shot.view
end
function HalloweenKnifeExecutionReturnView(player, base)
	if not returning or returning.player ~= player then return end
	if not IsValid(player) or not player:Alive() then returning = nil return end
	local blend = eased((CurTime() - returning.start) / settings.transition:GetFloat())
	if blend >= 1 then returning = nil return end

	return {
		origin = LerpVector(blend, returning.view.origin, base.origin),
		angles = LerpAngle(blend, returning.view.angles, base.angles),
		fov = Lerp(blend, returning.view.fov, base.fov), znear = 1, drawviewer = base.drawviewer,
	}
end
timer.Create("myers/knife/camera-end", 0.05, 0, function()
	local player = LocalPlayer()
	if not IsValid(player) or not player:Alive() then shot = nil returning = nil return end
	local action = HalloweenKnifeAction and HalloweenKnifeAction(player)
	local active = action and (action.phase == 2 or action.phase == 3) and IsValid(action.weapon)
	if shot and not active then finishShot(player) end
	if not active then
		local eye = player:EyePos()
		if clearAt(eye, player) then lastSafe = eye end
	end
end)
hook.Add("HUDPaint", "myers/knife/execution-vignette", function()
	if HalloweenKnifeOptions.Camera:GetInt() ~= 2 then return end
	local fade
	if shot then
		fade = eased((CurTime() - shot.opened) / settings.transition:GetFloat())
	elseif returning then
		fade = 1 - eased((CurTime() - returning.start) / settings.transition:GetFloat())
	else
		return
	end
	local width, height = ScrW(), ScrH()
	surface.SetDrawColor(0, 0, 0, 140 * fade)
	surface.DrawRect(0, 0, width, height * 0.065)
	surface.DrawRect(0, height * 0.935, width, height * 0.065)
	for index = 1, 6 do
		local edge = width * 0.006 * index
		surface.SetDrawColor(0, 0, 0, 5 * fade)
		surface.DrawOutlinedRect(edge, edge, width - edge * 2, height - edge * 2, 3)
	end
end)
hook.Add("PreCleanupMap", "myers/knife/camera-reset", function()
	shot, returning, lastSafe = nil, nil, nil
end)

-- Render-only matrices: never network bone scale or alter the animation pose.
if HalloweenKnifeFirstPersonHeadRestore then HalloweenKnifeFirstPersonHeadRestore()end
local hiddenHead
local function restoreHead()
 if not hiddenHead then return end
 if IsValid(hiddenHead.player)then
  for bone,matrix in pairs(hiddenHead.matrices)do hiddenHead.player:SetBoneMatrix(bone,matrix)end
 end
 hiddenHead=nil
end
HalloweenKnifeFirstPersonHeadRestore=restoreHead
function HalloweenKnifeFirstPersonHeadMask(p)
 if not hiddenHead or hiddenHead.player~=p then return end
 for _,bone in ipairs(hiddenHead.bones)do
  local matrix=p:GetBoneMatrix(bone)
  if matrix then
   if not hiddenHead.matrices[bone]then hiddenHead.matrices[bone]=Matrix(matrix)end
   local invisible=Matrix(matrix);invisible:SetScale(vector_origin)
   invisible:SetTranslation(hiddenHead.origin);p:SetBoneMatrix(bone,invisible)
  end
 end
end
hook.Add("PrePlayerDraw","myers/knife/first-person-head",function(p)
 if p~=LocalPlayer() or not p:Alive() or HalloweenKnifeOptions.Camera:GetInt()~=0 then return end
 local a=HalloweenKnifeAction and HalloweenKnifeAction(p)
 if not a or a.victim or (a.phase~=2 and a.phase~=3)then return end
 restoreHead();p:SetupBones()
 local headBone=p:LookupBone("ValveBiped.Bip01_Head1")
 local matrix=headBone and p:GetBoneMatrix(headBone);if not matrix then return end
 local bones={headBone}
 for bone=0,p:GetBoneCount()-1 do
  local parent=p:GetBoneParent(bone);local remaining=p:GetBoneCount()
  while parent>=0 and remaining>0 do
   if parent==headBone then bones[#bones+1]=bone;break end
   parent=p:GetBoneParent(parent);remaining=remaining-1
  end
 end
 hiddenHead={player=p,origin=matrix:GetTranslation(),bones=bones,matrices={}}
 HalloweenKnifeFirstPersonHeadMask(p)
end)
hook.Add("PostPlayerDraw","myers/knife/first-person-head",function(p)
 if hiddenHead and hiddenHead.player==p then restoreHead()end
end)
hook.Add("PostRender","myers/knife/first-person-head-safety",restoreHead)
hook.Add("PreCleanupMap","myers/knife/first-person-head-cleanup",restoreHead)
hook.Add("ShutDown","myers/knife/first-person-head-cleanup",restoreHead)
