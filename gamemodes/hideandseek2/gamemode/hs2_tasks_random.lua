-- hs2_tasks_random.lua (server): random task positions for any map.
--
-- hs2_task_mode: 0 = manual points only (old behaviour)
--                1 = manual points first, missing ones filled with random points
--                2 = random points only (manual points stay saved, just unused)
-- hs2_task_count: how many tasks a round should have in modes 1 and 2.
--
-- Where points come from:
--   * navmesh present: random spots in nav areas that are connected (walkable)
--     to a spawn point, so islands/out-of-bounds areas are never used;
--   * no navmesh: a random walk from the spawn points with a player-sized hull,
--     so every point was physically reached from a spawn.
-- Every candidate must pass HS2_TaskSpotOK: solid flat floor, a free standing
-- player hull, no water/slime, no hurt/teleport triggers, doors or movers.
-- The pool is built once per map; each round picks a fresh spread-out subset
-- (farthest-point: every next task is as far as possible from the others and
-- from the survivor spawns), prefers indoor spots (a ceiling above), and
-- avoids last round's random spots, so the layout changes every round.

local HULL_MIN, HULL_MAX = Vector(-16, -16, 0), Vector(16, 16, 72)
local WALK_MIN, WALK_MAX = Vector(-16, -16, 0), Vector(16, 16, 54) -- 72 minus step height
local STEP_UP = Vector(0, 0, 18)
local BAD_NEAR = {
	trigger_hurt = true, trigger_teleport = true, trigger_push = true,
	func_door = true, func_door_rotating = true, prop_door_rotating = true,
	func_movelinear = true, func_tracktrain = true, func_rotating = true,
	func_physbox = true, prop_physics = true, prop_physics_multiplayer = true
}

local pool, poolSource = nil, ""
local lastRandom = {}
local indoor = {} -- [vector] = true: над точкой потолок (внутри здания)

local function SpotOK(pos)
	if not util.IsInWorld(pos + Vector(0, 0, 36)) then return nil end

	local g = util.TraceHull({
		start = pos + Vector(0, 0, 24), endpos = pos - Vector(0, 0, 48),
		mins = Vector(-12, -12, 0), maxs = Vector(12, 12, 8), mask = MASK_PLAYERSOLID
	})

	if not g.Hit or g.StartSolid or g.HitSky or g.HitNormal.z < 0.7 then return nil end

	if not g.HitWorld then
		local e = g.Entity
		if IsValid(e) and BAD_NEAR[e:GetClass()] then return nil end
		if IsValid(e) and e:GetMoveType() == MOVETYPE_VPHYSICS then return nil end
	end

	local p = g.HitPos

	local h = util.TraceHull({
		start = p + Vector(0, 0, 2), endpos = p + Vector(0, 0, 4),
		mins = HULL_MIN, maxs = HULL_MAX, mask = MASK_PLAYERSOLID
	})

	if h.StartSolid or h.Hit then return nil end

	-- a little elbow room so the task is usable from at least one side
	local room = util.TraceHull({
		start = p + Vector(0, 0, 4), endpos = p + Vector(0, 0, 5),
		mins = Vector(-28, -28, 0), maxs = Vector(28, 28, 64), mask = MASK_PLAYERSOLID
	})

	if room.StartSolid then
		local any = false

		for yaw = 0, 315, 45 do
			local dir = Angle(0, yaw, 0):Forward() * 40
			local t = util.TraceHull({ start = p + Vector(0, 0, 4), endpos = p + Vector(0, 0, 4) + dir, mins = HULL_MIN, maxs = HULL_MAX, mask = MASK_PLAYERSOLID })
			if not t.Hit then any = true break end
		end

		if not any then return nil end
	end

	if bit.band(util.PointContents(p + Vector(0, 0, 8)), bit.bor(CONTENTS_WATER, CONTENTS_SLIME)) ~= 0 then return nil end

	-- open sky right above the floor at map edges is usually a skybox ledge
	local up = util.TraceLine({ start = p + Vector(0, 0, 8), endpos = p + Vector(0, 0, 4096), mask = MASK_SOLID_BRUSHONLY })
	if up.HitSky and up.Fraction * 4096 < 80 then return nil end
	local inside = not up.HitSky and up.Fraction * 4096 < 600

	for _, e in ipairs(ents.FindInBox(p + Vector(-72, -72, -16), p + Vector(72, 72, 100))) do
		if BAD_NEAR[e:GetClass()] then return nil end
	end

	local out = p + Vector(0, 0, 5)
	if inside then indoor[out] = true end
	return out
end

HS2_TaskSpotOK = SpotOK

local function SeedPoints()
	local seeds = {}

	for _, list in pairs(HS2.Spawns or {}) do
		for _, s in ipairs(list) do seeds[#seeds + 1] = s.pos end
	end

	for _, t in ipairs(HS2.ManualTasks or {}) do seeds[#seeds + 1] = t.pos end

	for _, cls in ipairs({ "info_player_start", "info_player_deathmatch", "info_player_terrorist", "info_player_counterterrorist", "info_player_combine", "info_player_rebel" }) do
		for _, e in ipairs(ents.FindByClass(cls)) do seeds[#seeds + 1] = e:GetPos() end
	end

	return seeds
end

local function FromNavmesh(seeds)
	if not navmesh or not navmesh.IsLoaded() then return nil end

	local all = navmesh.GetAllNavAreas()
	if not all or #all == 0 then return nil end

	-- flood fill from the spawns: only areas connected to a spawn are used
	local reached, queue = {}, {}

	for _, s in ipairs(seeds) do
		local a = navmesh.GetNearestNavArea(s, false, 256, false, true)
		if IsValid(a) and not reached[a] then reached[a] = true queue[#queue + 1] = a end
	end

	if #queue == 0 then return nil end

	local qi = 1
	while qi <= #queue and qi < 20000 do
		local a = queue[qi]
		qi = qi + 1

		for _, b in ipairs(a:GetAdjacentAreas()) do
			if not reached[b] then reached[b] = true queue[#queue + 1] = b end
		end
	end

	local areas, total = {}, 0

	for _, a in ipairs(queue) do
		if not a:IsUnderwater() and a:GetSizeX() >= 24 and a:GetSizeY() >= 24 then
			local w = math.min(a:GetSizeX() * a:GetSizeY(), 512 * 512)
			total = total + w
			areas[#areas + 1] = { a = a, w = w }
		end
	end

	if #areas == 0 then return nil end

	local out = {}

	for _ = 1, math.min(1500, #areas * 4) do
		local r, pick = math.Rand(0, total), areas[#areas].a

		for _, e in ipairs(areas) do
			r = r - e.w
			if r <= 0 then pick = e.a break end
		end

		local p = SpotOK(pick:GetRandomPoint())
		if p then out[#out + 1] = p end
	end

	return out
end

local function FromWalk(seeds)
	local out = {}

	for _, s in ipairs(seeds) do
		local p = SpotOK(s)
		if p then out[#out + 1] = p end
	end

	if #out == 0 then return out end

	for _ = 1, 1500 do
		local from = out[math.random(#out)]
		local dir = Angle(0, math.Rand(0, 360), 0):Forward()
		local dist = math.Rand(96, 640)

		local mv = util.TraceHull({ start = from + STEP_UP, endpos = from + STEP_UP + dir * dist, mins = WALK_MIN, maxs = WALK_MAX, mask = MASK_PLAYERSOLID })

		if not mv.StartSolid then
			local stop = mv.HitPos - dir * (mv.Hit and 8 or 0)
			-- drop to the floor; never accept big drops (could be a pit you can't leave)
			local dn = util.TraceHull({ start = stop, endpos = stop - Vector(0, 0, 180), mins = WALK_MIN, maxs = WALK_MAX, mask = MASK_PLAYERSOLID })

			if dn.Hit and not dn.StartSolid then
				local p = SpotOK(dn.HitPos)
				if p and math.abs(p.z - from.z) < 160 then out[#out + 1] = p end
			end
		end

		if #out >= 600 then break end
	end

	return out
end

function HS2.BuildTaskPool()
	indoor = {}
	local seeds = SeedPoints()
	local nav = FromNavmesh(seeds)

	if nav and #nav >= 8 then
		pool, poolSource = nav, "navmesh"
	else
		pool, poolSource = FromWalk(seeds), "trace"
	end

	print("[HS2] Random task pool (" .. poolSource .. "): " .. #pool .. " spots")
end

function HS2.InvalidateTaskPool()
	pool = nil
end

local function MinDist(p, list)
	local m = math.huge
	for _, q in ipairs(list) do
		local d = p:DistToSqr(q)
		if d < m then m = d end
	end
	return m
end

-- Returns up to `need` positions, spread out and away from `taken` and the survivor spawns.
-- Farthest-point sampling over a random sample of the pool: indoor spots and spots away
-- from last round's go first, the rest is a fallback for open maps.
-- keepLast (r18, камеры Night-Guard): не запоминать выбор как «прошлые точки заданий»
if not ConVarExists("hs2_task_spawn_dist") then
	CreateConVar("hs2_task_spawn_dist", "1000", FCVAR_ARCHIVE, "Tasks: min distance (units) from survivor/killer spawns", 0, 5000)
end

function HS2.PickRandomTaskSpots(need, taken, keepLast)
	if need <= 0 then return {} end
	if not pool or #pool == 0 then HS2.BuildTaskPool() end
	if #pool == 0 then return {} end

	local used, spawns = {}, {}
	for _, p in ipairs(taken or {}) do used[#used + 1] = p end
	for _, s in ipairs((HS2.Spawns or {}).survivor or {}) do spawns[#spawns + 1] = s.pos end
	for _, s in ipairs((HS2.Spawns or {}).waiting or {}) do spawns[#spawns + 1] = s.pos end
	for _, s in ipairs((HS2.Spawns or {}).killer or {}) do
		if isvector(s.pos) then spawns[#spawns + 1] = s.pos end
	end

	-- r22: задания не ближе hs2_task_spawn_dist (1000) юнитов к спавнам выживших и киллеров —
	-- нельзя взять задание прямо со спавна, а киллеру незачем караулить у спавна.
	-- Если на маленькой карте точек не хватает, расстояние постепенно уменьшается.
	local R = GetConVar("hs2_task_spawn_dist")
	R = R and math.max(0, R:GetFloat()) or 1000
	local cand = {}
	for _, k in ipairs({ 1, 0.75, 0.5, 0.25, 0 }) do
		cand = {}
		local r2 = (R * k) ^ 2
		for i = 1, #pool do
			local p = pool[i]
			if r2 <= 0 or #spawns == 0 or MinDist(p, spawns) >= r2 then cand[#cand + 1] = p end
		end
		if #cand >= need then break end
	end
	for i = #cand, 2, -1 do
		local j = math.random(i)
		cand[i], cand[j] = cand[j], cand[i]
	end
	for i = #cand, 401, -1 do cand[i] = nil end

	local picked = {}

	for pass = 1, 2 do
		while #picked < need do
			local best, bestScore, bestI = nil, -1, nil

			for i, p in ipairs(cand) do
				if pass == 2 or (indoor[p] and MinDist(p, lastRandom) > 300 * 300) then
					local d = #used > 0 and MinDist(p, used) or 1e12
					-- не впритык к спавну выживших: так задания приходится искать
					local sp = #spawns > 0 and math.min(MinDist(p, spawns), 1500 * 1500) or 0
					local score = math.min(d, 4000 * 4000) + sp * 0.5

					if d > 100 * 100 and score > bestScore then best, bestScore, bestI = p, score, i end
				end
			end

			if not best then break end
			picked[#picked + 1] = best
			used[#used + 1] = best
			table.remove(cand, bestI)
		end
	end

	if not keepLast then lastRandom = picked end

	return picked
end

-- Rebuilds HS2.Tasks for a new round according to hs2_task_mode.
function HS2.BuildRoundTasks(survivorCount)
	local mode = math.Clamp(math.floor(GetConVar("hs2_task_mode"):GetFloat()), 0, 2)
	local configured = math.Clamp(math.floor(GetConVar("hs2_task_count"):GetFloat()), 1, 20)
	local survivors = tonumber(survivorCount) or #team.GetPlayers(TEAM_HS_SURVIVOR)
	local want = math.Clamp(math.ceil(survivors * 1.25), math.min(4, configured), math.min(8, configured))

	HS2.Tasks = {}

	if mode ~= 2 then
		for _, t in ipairs(HS2.ManualTasks) do HS2.Tasks[#HS2.Tasks + 1] = t end
	end

	if mode == 0 then return end

	local taken = {}
	for _, t in ipairs(HS2.Tasks) do taken[#taken + 1] = t.pos end

	for _, p in ipairs(HS2.PickRandomTaskSpots(want - #HS2.Tasks, taken)) do
		HS2.Tasks[#HS2.Tasks + 1] = { pos = p, done = false, progress = 0, random = true }
	end
end

-- Outside a round only the saved (manual) points are shown/edited.
function HS2.ResetTasksToManual()
	HS2.Tasks = {}
	for _, t in ipairs(HS2.ManualTasks) do HS2.Tasks[#HS2.Tasks + 1] = t end
end

hook.Add("InitPostEntity", "HS2_TaskPoolBuild", function()
	timer.Simple(3, function()
		if GetConVar("hs2_task_mode"):GetInt() ~= 0 then HS2.BuildTaskPool() end
	end)
end)
