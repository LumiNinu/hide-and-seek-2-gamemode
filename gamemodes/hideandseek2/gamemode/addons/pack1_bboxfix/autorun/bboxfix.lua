if SERVER then AddCSLuaFile() end

BBoxRealism = BBoxRealism or {}
BBoxRealism.Config = {
	DefaultStandMin = Vector(-16, -16, 0),
	DefaultStandMax = Vector(16, 16, 72),
	DefaultDuckMin = Vector(-16, -16, 0),
	DefaultDuckMax = Vector(16, 16, 36),
	SmallStandMin = Vector(-10, -10, 0),
	SmallStandMax = Vector(10, 10, 68),
	SmallDuckMin = Vector(-10, -10, 0),
	SmallDuckMax = Vector(10, 10, 36),
}

BBoxRealism.NetMessage = "BBoxRealism_ApplyBounds"

local function IsBBoxRealismEnabled()
	local convar = GetConVar("sv_bboxrealism")
	return convar ~= nil and convar:GetBool()
end

local function CanApplyBounds(ply)
	if not IsValid(ply) or not ply:IsPlayer() then return false end
	if TEAM_HS_KILLER and ply:Team() == TEAM_HS_KILLER then return false end
	if HS2 and isfunction(HS2.GetPillEnt) and IsValid(HS2.GetPillEnt(ply)) then return false end
	return true
end

local function ApplyBBoxRealism(ply)
	if not CanApplyBounds(ply) then return end

	local config = BBoxRealism.Config
	if IsBBoxRealismEnabled() then
		ply:SetHull(config.SmallStandMin, config.SmallStandMax)
		ply:SetHullDuck(config.SmallDuckMin, config.SmallDuckMax)
	else
		ply:SetHull(config.DefaultStandMin, config.DefaultStandMax)
		ply:SetHullDuck(config.DefaultDuckMin, config.DefaultDuckMax)
	end
end

local function ApplyCollisionBoundsToAllPlayers()
	for _, ply in ipairs(player.GetAll()) do
		ApplyBBoxRealism(ply)
	end
end

local function ApplyCollisionBoundsOnSpawn(ply)
	if not CanApplyBounds(ply) then return end

	ApplyBBoxRealism(ply)
	timer.Simple(0.5, function()
		if CanApplyBounds(ply) then ApplyBBoxRealism(ply) end
	end)
end

if SERVER then
	util.AddNetworkString(BBoxRealism.NetMessage)
	BBoxRealism.EnabledConVar = CreateConVar("sv_bboxrealism", "1", bit.bor(FCVAR_REPLICATED, FCVAR_NOTIFY, FCVAR_ARCHIVE),
		"Reduces survivor player hull width while preserving model scale.", 0, 1)

	local function SendCollisionBoundsUpdateToClients()
		net.Start(BBoxRealism.NetMessage)
		net.Broadcast()
	end

	hook.Add("PlayerSpawn", "BBoxRealism_ApplyOnPlayerSpawn", function(ply)
		timer.Simple(0, function()
			if not CanApplyBounds(ply) then return end
			ApplyCollisionBoundsOnSpawn(ply)
			SendCollisionBoundsUpdateToClients()
		end)
	end)

	hook.Add("PlayerInitialSpawn", "BBoxRealism_ApplyOnInitialSpawn", function(ply)
		timer.Simple(0, function()
			if not CanApplyBounds(ply) then return end
			ApplyCollisionBoundsOnSpawn(ply)
			SendCollisionBoundsUpdateToClients()
		end)
	end)

	cvars.AddChangeCallback("sv_bboxrealism", function()
		ApplyCollisionBoundsToAllPlayers()
		SendCollisionBoundsUpdateToClients()
	end, "BBoxRealism_OnConVarChanged")
end

if CLIENT then
	net.Receive(BBoxRealism.NetMessage, ApplyCollisionBoundsToAllPlayers)

	hook.Add("InitPostEntity", "BBoxRealism_ApplyOnClientInit", function()
		timer.Simple(0, ApplyCollisionBoundsToAllPlayers)
		timer.Simple(0.5, ApplyCollisionBoundsToAllPlayers)
	end)

	cvars.AddChangeCallback("sv_bboxrealism", ApplyCollisionBoundsToAllPlayers, "BBoxRealism_OnClientConVarChanged")
end
