if SERVER then return end

local PILL_ID = "pill_indo"
local fadeFrac = 0

local function GetIndoraptorPill()
	local ply = LocalPlayer()
	if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply, TEAM_HS_KILLER)
		or not pk_pills or not isfunction(pk_pills.getMappedEnt) then return end
	local ent = pk_pills.getMappedEnt(ply)
	if IsValid(ent) and ent:GetPillForm() == PILL_ID then return ent end
end

hook.Add("Think", "INDO_ThermalFadeThink", function()
	local ent = GetIndoraptorPill()
	if not IsValid(ent) then fadeFrac = 0 return end
	local want = IsValid(ent) and ent:GetNWBool("INDORAPTOR_TV_ON", false) and 1 or 0
	fadeFrac = math.Approach(fadeFrac, want, FrameTime() * 2)

	local ply = LocalPlayer()
	if fadeFrac <= 0 or not IsValid(ply) then return end
	local dl = DynamicLight(ply:EntIndex())
	if not dl then return end
	dl.pos = ply:EyePos()
	dl.r, dl.g, dl.b = 10, 10, 10
	dl.brightness = fadeFrac
	dl.size = 3500
	dl.decay = 800
	dl.dietime = CurTime() + 0.1
end)

hook.Add("PrePlayerDraw", "INDO_HideSelfInThermal", function(ply)
	if ply == LocalPlayer() and fadeFrac > 0 then return true end
end)

local function MyPuppet()
	local pill = GetIndoraptorPill()
	return IsValid(pill) and pill:GetPuppet() or nil
end

hook.Add("PreDrawModel", "INDO_BlockPuppetDraw", function(ent)
	if fadeFrac > 0 and ent == MyPuppet() then return true end
end)

net.Receive("PillStartHalo", function()
	local pill = net.ReadEntity()
	local targets = HS2_WH_ReadSnapshot()
	if not IsValid(pill) or GetIndoraptorPill() ~= pill then return end
	pill.HS2_IndoRoarTargets = targets
end)

if CLIENT then
	surface.CreateFont("HelpMe", {
		font = "Russo One",
		extended = true,
		size = 40,
		weight = 700,
		antialias = false,
		outline = true
	})
end

hook.Add("HUDPaint", "PillAbilityHUD", function()
	if GetConVarString("hs2_hud_skin", "") == "forsaken" then return end
	local pillEnt = GetIndoraptorPill()
	if not IsValid(pillEnt) then return end

	local size = 120
	local x, y = 50, ScrH() - 170
	local remaining = math.max(0, pillEnt:GetNWFloat("IndoraptorRoarCooldown", 0) - CurTime())
	local alpha = remaining > 0 and 100 or 255

	surface.SetMaterial(Material("nexus/hud/ability_bg", "smooth"))
	surface.SetDrawColor(255, 255, 255, 255)
	surface.DrawTexturedRect(x, y, size, size)

	surface.SetMaterial(Material("nexus/hud/ability_icon2", "smooth"))
	surface.SetDrawColor(255, 255, 255, alpha)
	surface.DrawTexturedRect(x, y, size, size)

	if remaining > 0 then
		draw.SimpleText(math.ceil(remaining), "HelpMe", x + size / 2, y + size - 24, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local ply = LocalPlayer()
	local key = HS2_KeyFor and HS2_KeyFor(ply, "hs2_key_pill_r") or KEY_R
	local keyName = HS2_KeyName and HS2_KeyName(key) or "R"
	draw.SimpleText(keyName, "HelpMe", x + size + 8, y + size / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end)
