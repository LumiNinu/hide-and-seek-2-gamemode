local blood = HalloweenKnifeBlood or {}
HalloweenKnifeBlood = blood
local enabled = CreateClientConVar("mm_blood_streams", "1", true, false, "Throat and abdomen blood streams", 0, 1)
local duration = CreateClientConVar("mm_blood_stream_duration", "2.8", true, false, "Wound stream seconds", 0.5, 8)
local poolLife = CreateClientConVar("mm_blood_pool_lifetime", "90", true, false, "Blood puddle lifetime", 5, 180)
local STREAM_PROFILES = {
	[2] = {bone = "Spine2", speed = 45, width = 1.1, length = 9, gravity = 460},
	[4] = {bone = "Neck1", speed = 105, width = 0.7, length = 17, gravity = 380},
}
local streams, pools = {}, {}
local material = Material("halloween/blood/drop1_particle")
local streamColor = Color(100, 8, 6, 210)
local particleWindow, particleBudget = 0, 180
local function scale()
	local intensity = GetConVar("halloween_knife_blood")

	return (intensity and intensity:GetFloat() or 1) * HalloweenKnifeOptions.BloodScale:GetFloat()
end
local function boneMatrix(actor, bone)
	local state = HalloweenKnifeRetargetState and HalloweenKnifeRetargetState(actor)
	local matrix = state and state.output and CurTime() - (state.outputAt or 0) < 0.15 and state.output[bone]

	return matrix or actor:GetBoneMatrix(bone)
end
local function ignoreActors(actor)
	local ignore = {actor}
	local weapon = actor:GetNW2Entity("HK.ActionWeapon")
	if IsValid(weapon) then
		ignore[#ignore + 1] = weapon
		local owner = weapon:GetOwner()
		if IsValid(owner) then ignore[#ignore + 1] = owner end
	end

	return ignore
end
local function poolAt(position, normal, amount)
	if normal.z < 0.65 then return end
	for _, pool in ipairs(pools) do
		if pool.position:DistToSqr(position) < 20 ^ 2 then
			pool.size = math.min(pool.size + amount, 32)
			pool.ending = CurTime() + poolLife:GetFloat()

			return
		end
	end
	if #pools >= 24 then table.remove(pools, 1) end
	pools[#pools + 1] = {
		position = position + normal * 0.15, normal = normal, size = 7,
		ending = CurTime() + poolLife:GetFloat(), rotation = math.Rand(0, 360),
	}
end
local function closeStream(index)
	local stream = table.remove(streams, index)
	if stream.emitter then stream.emitter:Finish() end
end
function blood.StartStream(actor, kind, strength, position, direction)
	local profile = STREAM_PROFILES[kind]
	if not enabled:GetBool() or not profile or not IsValid(actor) or scale() <= 0 then return end
	if position:DistToSqr(EyePos()) > 1200 ^ 2 then return end
	local bone = actor:LookupBone("ValveBiped.Bip01_" .. profile.bone)
	local matrix = bone and boneMatrix(actor, bone)
	if not matrix or matrix:GetTranslation():DistToSqr(position) > 48 ^ 2 then return end
	for _, stream in ipairs(streams) do
		if stream.actor == actor and stream.kind == kind then
			stream.ending = CurTime() + duration:GetFloat()
			stream.strength = math.Clamp(strength, 0.2, 2)

			return
		end
	end
	if #streams >= 12 then closeStream(1) end
	local emitter = ParticleEmitter(position)
	if not emitter then return end
	streams[#streams + 1] = {
		actor = actor, model = actor:GetModel(), kind = kind, bone = bone,
		localPosition = WorldToLocal(position, angle_zero, matrix:GetTranslation(), matrix:GetAngles()),
		localDirection = WorldToLocal(direction, angle_zero, vector_origin, matrix:GetAngles()),
		ending = CurTime() + duration:GetFloat(), started = CurTime(), nextPool = 0,
		strength = math.Clamp(strength, 0.2, 2), emitter = emitter,
	}
end
timer.Create("myers/blood/wound-streams", 0.05, 0, function()
	local now = CurTime()
	if now >= particleWindow then particleWindow, particleBudget = now + 1, 180 end
	for index = #streams, 1, -1 do
		local stream = streams[index]
		local actor = stream.actor
		local profile = STREAM_PROFILES[stream.kind]
		if not IsValid(actor) or actor:GetModel() ~= stream.model or now >= stream.ending
			or not enabled:GetBool() or scale() <= 0 then
			closeStream(index)
		else
			local matrix = boneMatrix(actor, stream.bone)
			if matrix then
				local position = LocalToWorld(stream.localPosition, angle_zero, matrix:GetTranslation(), matrix:GetAngles())
				local direction = LocalToWorld(stream.localDirection, angle_zero, vector_origin, matrix:GetAngles())
				local valid = position:DistToSqr(actor:GetPos()) < 180 ^ 2
					and position:DistToSqr(EyePos()) < 1200 ^ 2
				if valid then
					stream.position = position
					local pulse = 0.65 + 0.35 * math.sin((now - stream.started) * 10) ^ 2
					local endpoint = position + direction * profile.length * pulse - Vector(0, 0, 7)
					local trace = util.TraceLine({
						start = position, endpos = endpoint, filter = ignoreActors(actor), mask = MASK_SHOT,
					})
					stream.endpoint = trace and not trace.StartSolid and trace.HitPos or position
					if particleBudget > 0 then
						local count = math.min(particleBudget, math.ceil(3 * stream.strength * math.min(scale(), 2)))
						particleBudget = particleBudget - count
						for _ = 1, count do
							local drop = stream.emitter:Add("halloween/blood/drop2_particle", position)
							if drop then
								drop:SetVelocity(direction * profile.speed * pulse + VectorRand() * 7)
								drop:SetGravity(Vector(0, 0, -profile.gravity))
								drop:SetDieTime(1.2)
								drop:SetStartAlpha(220)
								drop:SetEndAlpha(0)
								drop:SetStartSize(0.6)
								drop:SetEndSize(0.15)
								drop:SetStartLength(1.5)
								drop:SetEndLength(0)
								drop:SetColor(110, 10, 8)
								drop:SetAirResistance(12)
								drop:SetCollide(true)
								drop:SetBounce(0)
								drop:SetCollideCallback(function(particle, contact, normal)
								particle:SetDieTime(0)
								local ground = util.TraceLine({
									start = contact + normal * 2, endpos = contact - normal * 4,
									mask = MASK_SOLID_BRUSHONLY,
								})
								if ground and ground.Hit and not ground.StartSolid and not ground.HitSky then
									poolAt(ground.HitPos, ground.HitNormal, 0.4)
								end
							end)
							end
						end
					end
					if now >= stream.nextPool then
						stream.nextPool = now + 0.35
						local floor = util.TraceLine({
							start = position, endpos = position - Vector(0, 0, 160),
							filter = ignoreActors(actor), mask = MASK_SOLID_BRUSHONLY,
						})
						if floor and floor.Hit and not floor.StartSolid and not floor.HitSky then
							poolAt(floor.HitPos, floor.HitNormal, 1.2 * stream.strength)
						end
					end
				else
					stream.position, stream.endpoint = nil, nil
				end
			else
				stream.position, stream.endpoint = nil, nil
			end
		end
	end
end)
hook.Add("PostDrawTranslucentRenderables", "myers/blood/streams-and-pools", function(depth, skybox)
	if depth or skybox or scale() <= 0 or not enabled:GetBool() then return end
	render.SetMaterial(material)
	for _, stream in ipairs(streams) do
		if stream.position and stream.endpoint and stream.position:DistToSqr(stream.endpoint) <= 32 ^ 2 then
			render.DrawBeam(stream.position, stream.endpoint, STREAM_PROFILES[stream.kind].width, 0, 1, streamColor)
		end
	end
	for index = #pools, 1, -1 do
		local pool = pools[index]
		if pool.ending <= CurTime() then
			table.remove(pools, index)
		elseif pool.position:DistToSqr(EyePos()) < 1600 ^ 2 then
			local fade = math.Clamp((pool.ending - CurTime()) / 4, 0, 1)
			render.DrawQuadEasy(pool.position, pool.normal, pool.size, pool.size,
				Color(90, 5, 4, 220 * fade), pool.rotation)
		end
	end
end)
local function transfer(actor, ragdoll)
	if not IsValid(actor) or not IsValid(ragdoll) or actor:GetModel() ~= ragdoll:GetModel() then return end
	for _, stream in ipairs(streams) do
		if stream.actor == actor then
			local bone = ragdoll:LookupBone(actor:GetBoneName(stream.bone))
			if bone then stream.actor, stream.bone = ragdoll, bone end
		end
	end
end
hook.Add("CreateClientsideRagdoll", "myers/blood/transfer-streams", transfer)
hook.Add("CreateEntityRagdoll", "myers/blood/transfer-streams", transfer)
hook.Add("PostCleanupMap", "myers/blood/clear-streams", function()
	for index = #streams, 1, -1 do closeStream(index) end
	pools = {}
end)
