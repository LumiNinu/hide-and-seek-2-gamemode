-- Isolated, disposable LAN test installation ONLY. See PERFORMANCE_RU.md.
-- This file is outside the gamemode, creates 24 bots and manually calls hooks.
-- It needs a second opt-in (a marker in garrysmod/data/) even when copied.
if not SERVER or not game.IsDedicated() or not file.Exists("hs2_perf_bench.txt", "DATA") then return end

hook.Add("InitPostEntity", "HS2_IsolatedBenchmark", function()
	if not GetConVar("sv_lan"):GetBool() or game.GetMap() ~= "gm_construct"
		or #player.GetAll() ~= 0 or game.MaxPlayers() < 24 or not HS2 then return end
	local hooks = hook.GetTable()
	local tick, find, all = engine.TickCount, ents.FindByClass, player.GetAll
	local teamList, trace, delay = team.GetPlayers, util.TraceHull, timer.Simple
	local state = GetGlobalInt("HS2_State", 0)
	local function restore()
		ents.FindByClass, player.GetAll, team.GetPlayers, util.TraceHull = find, all, teamList, trace
		engine.TickCount, timer.Simple = tick, delay
	end
	local function roster(n)
		for i = #all() + 1, n do
			local p = player.CreateNextBot("Bench" .. i)
			assert(IsValid(p), "bot creation failed")
			p:SetTeam(TEAM_HS_SURVIVOR)
			p:Spawn()
			p:UnSpectate()
			p:SetTeam(TEAM_HS_SURVIVOR)
			p:SetMoveType(MOVETYPE_WALK)
			p:SetLocalVelocity(vector_origin)
			p:SetGroundEntity(game.GetWorld())
		end
		local count = 0
		for _ in player.Iterator() do count = count + 1 end
		assert(count == n)
		return all()
	end
	local serial = tick()
	local function nextTick() return serial end
	local function measure(n, name, fn, iterations)
		-- Count calls separately. Timings use the native functions with only
		-- the tick number advanced so snapshot caches cannot span iterations.
		local scans, lists, teams, hulls = 0, 0, 0, 0
		ents.FindByClass = function(s)
			if s == "pill_ent_costume" then scans = scans + 1 end
			return find(s)
		end
		player.GetAll = function() lists = lists + 1 return all() end
		team.GetPlayers = function(...) teams = teams + 1 return teamList(...) end
		util.TraceHull = function(t) hulls = hulls + 1 return trace(t) end
		engine.TickCount = nextTick
		serial = serial + 1
		fn()
		restore()
		engine.TickCount = nextTick
		local samples = {}
		for run = 1, 7 do
			local start = SysTime()
			for i = 1, iterations do
				serial = serial + 1
				fn()
			end
			samples[run] = (SysTime() - start) * 1e6 / iterations
		end
		restore()
		table.sort(samples)
		print(string.format("[PERF] %2d %-10s scans=%d lists=%d teams=%d hulls=%d us=%.2f",
			n, name, scans, lists, teams, hulls, samples[4]))
	end

	local function run()
		local packs = {}
		for key, fn in pairs(hooks.Think) do
			if isstring(key) and (key:find("^TrackPillCostumes") or key == "nosey_gentoi_think"
				or key == "circleThink" or key == "ignitedones_gentoi_think" or key == "SCORPIOS_KeepWallLatch") then
				packs[#packs + 1] = fn
			end
		end
		print("[PERF] costume hooks " .. #packs)
		local function noop() end
		for _, n in ipairs({7, 24}) do
			local players = roster(n)
			players[n]:SetTeam(TEAM_HS_KILLER)
			SetGlobalInt("HS2_State", HS2.State.ACTIVE)
			assert(HS2_WH_RoundActive() and HS2_WH_IsLiveSurvivor(players[1]))
			local function collect()
				for _, p in ipairs(players) do HS2_WH_Collect(p, CurTime(), noop, true) end
			end
			measure(n, "packs", function() for _, fn in ipairs(packs) do fn() end end, 300)
			measure(n, "stuck", hooks.Think.HS2_StuckTrack, 60)
			measure(n, "sets", function()
				hooks.Think.HS2_PillSetCache()
				hooks.Think.HS2_PillExitRestore()
			end, 120)
			measure(n, "WH", collect, 25)
			players[1]:SetNWFloat("HS2_MarkUntil", CurTime() + 10)
			players[n]:SetNWFloat("HS2_NGExposedUntil", CurTime() + 10)
			measure(n, "WH-marked", collect, 25)
			players[1]:SetNWFloat("HS2_MarkUntil", 0)
			players[n]:SetNWFloat("HS2_NGExposedUntil", 0)
			measure(n, "lights", function()
				for _, p in ipairs(players) do hooks.SetupPlayerVisibility.HS2_FlashPVS(p) end
			end, 50)
			players[n]:SetTeam(TEAM_HS_SURVIVOR)
			SetGlobalInt("HS2_State", state)
		end
		local scheduled = {}
		timer.Simple = function(_, fn) scheduled[#scheduled + 1] = fn end
		local p = all()[1]
		for i = 1, 8 do HS2_WhenPillReady(p, noop) end
		print("[PERF] first retries " .. #scheduled)
		timer.Simple = delay
		for _, fn in ipairs(scheduled) do delay(0.05, fn) end
	end
	local ok, err = xpcall(run, debug.traceback)
	restore()
	SetGlobalInt("HS2_State", state)
	print("[PERF] " .. (ok and "OK" or tostring(err)))
end)
