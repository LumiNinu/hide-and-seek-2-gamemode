if SERVER then AddCSLuaFile() end

-- Apply the same final floor clearance to the visible victim and its corpse.
function HalloweenKnifeFitExecutionFloor(actor, bones, action)
	if not action or action.environment or not action.victim or action.loop then return end
	if action.phase ~= 2 and action.phase ~= 3 then return end
	local weight = math.Clamp(((CurTime() - action.start) / action.duration - .82) / .14, 0, 1)
	if weight <= 0 then return end
	local lowest
	for name, pad in pairs({Pelvis = 5, Spine2 = 6, Head1 = 5, L_Hand = 2, R_Hand = 2, L_Foot = 2, R_Foot = 2, L_Calf = 3, R_Calf = 3}) do
		local index = actor:LookupBone("ValveBiped.Bip01_" .. name)
		local matrix = index and bones[index]
		if matrix then
			local point = matrix:GetTranslation() - Vector(0, 0, pad * actor:GetModelScale())
			if not lowest or point.z < lowest.z then lowest = point end
		end
	end
	if not lowest then return end
	local start = Vector(lowest.x, lowest.y, actor:GetPos().z + 64)
	local trace = util.TraceLine({start = start, endpos = start - Vector(0, 0, 192), mask = MASK_SOLID_BRUSHONLY, filter = actor})
	if not trace.Hit or trace.StartSolid or trace.HitNormal.z < .65 then return end
	local offset = math.Clamp(trace.HitPos.z - lowest.z, 0, 48) * weight * weight * (3 - 2 * weight)
	if offset <= 0 then return end
	for _, matrix in pairs(bones) do
		matrix:SetTranslation(matrix:GetTranslation() + Vector(0, 0, offset))
	end
end
