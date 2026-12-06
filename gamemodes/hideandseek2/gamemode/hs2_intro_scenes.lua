-- Each cue describes a local camera move and a procedural backdrop. The round clock drives both.
local scenes = {}
local profiles = {
	killer_pumpkin_rabbit = { cue = "lanterns", yaw = 32, orbit = -38, lift = -0.22, push = 0.45, reveal = 0.24, sequence = "laugh", rate = 0.85, fallback = "ambient/creatures/town_child_scream1.wav" },
	killer_nosey = { cue = "sonar", yaw = -8, orbit = 12, lift = 0.20, push = 0.58, reveal = 0.17, sequence = "scan", rate = 0.55, fallback = "buttons/blip1.wav" },
	killer_bendy_redrawn = { cue = "ink", yaw = -33, orbit = 43, lift = -0.08, push = 0.29, reveal = 0.32, sequence = "walk", rate = 1.1, fallback = "ambient/water/drip1.wav" },
	killer_locust = { cue = "broadcast", yaw = 8, orbit = -18, lift = 0.04, push = 0.16, reveal = 0.31, sequence = "idle", rate = 0.35, fallback = "ambient/levels/canals/windchime2.wav" },
	killer_rachel = { cue = "candlelight", yaw = 24, orbit = -52, lift = 0.45, push = 0.39, reveal = 0.28, sequence = "idle", rate = 0.65, fallback = "ambient/atmosphere/tone_quiet.wav" },
	killer_bon_withered = { cue = "fracture", yaw = -45, orbit = 52, lift = 0.13, push = -0.22, reveal = 0.29, sequence = "idle", rate = 0.50, fallback = "physics/metal/metal_box_impact_soft1.wav" },
	killer_aka_manto = { cue = "ribbons", yaw = 40, orbit = -65, lift = 0.27, push = 0.32, reveal = 0.33, sequence = "walk", rate = 0.65, fallback = "ambient/wind/wind_snippet1.wav" },
	killer_Ao_Oni = { cue = "tiles", yaw = -26, orbit = 39, lift = 0.03, push = 0.61, reveal = 0.38, sequence = "idle", rate = 0.55, fallback = "buttons/combine_button_locked.wav" },
	killer_Sonic_EXE = { cue = "rush", yaw = 60, orbit = -72, lift = -0.15, push = 0.76, reveal = 0.13, sequence = "charge", rate = 1.8, fallback = "ambient/energy/zap1.wav" },
	killer_EYX = { cue = "eye", yaw = 0, orbit = -8, lift = 0.08, push = 0.37, reveal = 0.38, sequence = "idle", rate = 0.24, fallback = "npc/stalker/go_alert2a.wav" },
	killer_ignited_bonnie = { cue = "embers", yaw = -34, orbit = 36, lift = -0.32, push = 0.55, reveal = 0.21, sequence = "run", rate = 1.2, fallback = "ambient/fire/mtov_flame2.wav" },
	killer_herobrine = { cue = "fog", yaw = 46, orbit = -54, lift = 0.34, push = 0.57, reveal = 0.35, sequence = "idle", rate = 0.40, fallback = "ambient/levels/canals/windchime4.wav" },
	killer_indoraptor = { cue = "tracks", yaw = -58, orbit = 67, lift = -0.29, push = 0.65, reveal = 0.24, sequence = "run", rate = 0.9, fallback = "npc/antlion/attack_single1.wav" },
	killer_default = { cue = "door", yaw = 16, orbit = -23, lift = 0.04, push = 0.28, reveal = 0.31, sequence = "walk", rate = 0.58, fallback = "doors/door_latch1.wav" },
	killer_michael_myers = { cue = "blade", yaw = 4, orbit = -18, lift = -0.1, push = 0.23, reveal = 0.44, sequence = "idle", rate = 0.30, fallback = "ambient/creatures/town_zombie_call1.wav" },
}
profiles.killer_bon = profiles.killer_default

local function Ink(c, a)
	surface.SetDrawColor(c.r, c.g, c.b, math.Clamp(a, 0, 255))
end

local function Quad(x, y, w, h, slope)
	surface.DrawPoly({{x = x, y = y}, {x = x + w, y = y}, {x = x + w + slope, y = y + h}, {x = x + slope, y = y + h}})
end

local function Disc(x, y, rx, ry)
	local points = {}
	for i = 0, 23 do
		local theta = i * math.pi / 12
		points[i + 1] = {x = x + math.cos(theta) * rx, y = y + math.sin(theta) * ry}
	end
	surface.DrawPoly(points)
end

local function Ring(x, y, radius, ratio)
	local lastX, lastY = x + radius, y
	for i = 1, 24 do
		local theta = i * math.pi / 12
		local nextX, nextY = x + math.cos(theta) * radius, y + math.sin(theta) * radius * ratio
		surface.DrawLine(lastX, lastY, nextX, nextY)
		lastX, lastY = nextX, nextY
	end
end

function scenes.lanterns(x, y, s, p, c, a)
	for i = -1, 1 do
		local px, py = x + i * s * 0.28, y + s * (0.30 + math.abs(i) * 0.13)
		Ink(c, a * (32 + 28 * (1 - math.abs(i)) + 15 * math.sin(p * 18 + i)))
		Disc(px, py, s * 0.14, s * 0.11)
		Ink(c, a * 95)
		Quad(px - s * 0.02, py - s * 0.15, s * 0.04, s * 0.05, -s * 0.02)
		Disc(px - s * 0.05, py - s * 0.025, s * 0.018, s * 0.016)
		Disc(px + s * 0.05, py - s * 0.025, s * 0.018, s * 0.016)
	end
end

function scenes.sonar(x, y, s, p, c, a)
	for i = 1, 4 do
		local progress = (p * 1.6 + i * 0.23) % 1
		Ink(c, a * 120 * (1 - progress))
		Ring(x, y, s * (0.1 + progress * 0.8), 0.75)
	end
end

function scenes.ink(x, y, s, p, c, a)
	for i = -5, 5 do
		local fall = (p * (1.8 + (i % 3) * 0.23) + i * 0.29) % 1
		local px, py = x + i * s * 0.10, y + (fall - 0.6) * s
		Ink(c, a * (27 + 45 * fall))
		Disc(px, py, s * 0.038, s * (0.03 + fall * 0.13))
	end
	Ink(c, a * 36)
	Disc(x, y + s * 0.48, s * 0.56, s * 0.11)
end

function scenes.broadcast(x, y, s, p, c, a)
	Ink(c, a * 130)
	surface.DrawOutlinedRect(x - s * 0.61, y - s * 0.40, s * 1.22, s * 0.80, 2)
	for i = -10, 10 do
		local scan = (i / 10 + p * 1.7) % 2 - 1
		Ink(c, a * (22 + (i % 3) * 10))
		surface.DrawRect(x - s * 0.58, y + scan * s * 0.38, s * 1.16, i % 4 == 0 and 4 or 1)
	end
end

function scenes.candlelight(x, y, s, p, c, a)
	for i = 1, 5 do
		local angle = i * math.pi * 0.4 + p * 1.75
		local px, py = x + math.cos(angle) * s * 0.57, y + s * 0.28 + math.sin(angle) * s * 0.18
		Ink(c, a * 70)
		surface.DrawRect(px - s * 0.017, py, s * 0.034, s * 0.09)
		Ink(c, a * (100 + 50 * math.sin(p * 27 + i)))
		Disc(px, py - s * 0.034, s * 0.027, s * 0.04)
	end
end

function scenes.fracture(x, y, s, p, c, a)
	for side = -1, 1, 2 do
		for i = 1, 6 do
			local yy = y + (i - 3.5) * s * 0.12
			local xx = x + side * s * (0.32 + p * 0.18)
			Ink(c, a * (75 + 9 * i))
			surface.DrawLine(xx, yy, xx + side * s * 0.18, yy - s * (0.04 + (i % 3) * 0.026))
		end
	end
end

function scenes.ribbons(x, y, s, p, c, a)
	for i = 0, 4 do
		local shift = s * (i * 0.085 + p * 0.22)
		Ink(c, a * (115 - i * 16))
		Quad(x - s * 0.65 + shift, y - s * 0.57, s * 0.08, s * 1.13, -s * 0.28)
		Ink(Color(76, 125, 232), a * (115 - i * 16))
		Quad(x + s * 0.58 - shift, y - s * 0.57, s * 0.08, s * 1.13, s * 0.28)
	end
end

function scenes.tiles(x, y, s, p, c, a)
	for i = 0, 29 do
		local off = (p * 1.65 + (i % 11) * 0.09) % 1
		Ink(c, a * 78 * (1 - off))
		local px, py = x + (i % 6 - 2.5) * s * 0.19, y + (math.floor(i / 6) - 2) * s * 0.17
		local r = s * 0.14 * (1 - off * 0.60)
		surface.DrawOutlinedRect(px - r * 0.5, py - r * 0.5, r, r, 2)
	end
end

function scenes.rush(x, y, s, p, c, a)
	for i = 0, 13 do
		local reach = ((p * 2.3 + i * 0.08) % 1) * s
		local slope = (i - 6.5) * s * 0.055
		Ink(c, a * (70 + 80 * reach / s))
		Quad(x - s * 0.30 - reach, y + slope, s * 0.2 + reach * 0.6, 2 + reach / s * 4, reach * 0.21)
	end
end

function scenes.eye(x, y, s, p, c, a)
	local blink = math.max(0.06, math.min(1, (p - 0.15) * 2.8))
	Ink(c, a * 75)
	Ring(x, y - s * 0.12, s * 0.56, 0.53 * blink)
	Ring(x, y - s * 0.12, s * 0.22, blink)
	Ink(c, a * 32)
	Disc(x + math.sin(p * 5) * s * 0.1, y - s * 0.12, s * 0.11, s * 0.16 * blink)
end

function scenes.embers(x, y, s, p, c, a)
	for i = 0, 27 do
		local lift = (p * (1.4 + i % 5 * 0.12) + i * 0.16) % 1
		local px = x + ((i * 17 % 31) / 30 - 0.5) * s - lift * s * 0.22
		Ink(c, a * 148 * (1 - lift))
		Quad(px, y + (0.48 - lift) * s, 2 + (i % 3), 4 + (i % 3) * 2, -3)
	end
end

function scenes.fog(x, y, s, p, c, a)
	for i = 1, 8 do
		Ink(c, a * (11 + i * 2))
		Quad(x + (math.sin(p * 2 + i) - 1.5) * s * 0.41, y + (i - 3) * s * 0.1, s * (0.9 + i * 0.034), s * 0.08, s * 0.24)
	end
	Ink(Color(240, 250, 255), a * math.Clamp(p * 220, 0, 125))
	surface.DrawRect(x - s * 0.085, y - s * 0.25, s * 0.047, s * 0.02)
	surface.DrawRect(x + s * 0.038, y - s * 0.25, s * 0.047, s * 0.02)
end

function scenes.tracks(x, y, s, p, c, a)
	for i = 1, 6 do
		local side = i % 2 == 0 and 1 or -1
		local px, py = x + side * s * 0.29, y + (0.60 - i * 0.15) * s
		Ink(c, a * math.Clamp((p * 7 - i + 1) * 105, 0, 105))
		Disc(px, py, s * 0.033, s * 0.048)
		for claw = -1, 1 do
			Quad(px + claw * s * 0.042, py - s * 0.08, s * 0.01, s * 0.05, -claw * s * 0.022)
		end
	end
end

function scenes.door(x, y, s, p, c, a)
	local open = math.Clamp((p - 0.14) * 1.5, 0, 0.9)
	Ink(c, a * 75)
	surface.DrawOutlinedRect(x - s * 0.36, y - s * 0.52, s * 0.72, s * 1.06, 3)
	Quad(x + s * (0.33 - open * 0.5), y - s * 0.50, s * open * 0.5, s * 1.04, -s * open * 0.18)
	Ink(c, a * 140)
	Disc(x + s * (0.28 - open * 0.47), y + s * 0.06, s * 0.016, s * 0.016)
end

function scenes.blade(x, y, s, p, c, a)
	Ink(c, a * 42)
	for i = -1, 1 do
		surface.DrawRect(x + s * (i * 0.33 - 0.03), y - s * 0.51, s * 0.05, s)
	end
	local slide = (1 - p) * s * 0.28
	Ink(c, a * 130)
	Quad(x - s * 0.26 + slide, y + s * 0.22, s * 0.39, s * 0.05, -s * 0.15)
	Ink(Color(242, 235, 220), a * 160)
	Quad(x + s * 0.13 + slide, y + s * 0.22, s * 0.26, s * 0.05, -s * 0.15)
end

return profiles, scenes
