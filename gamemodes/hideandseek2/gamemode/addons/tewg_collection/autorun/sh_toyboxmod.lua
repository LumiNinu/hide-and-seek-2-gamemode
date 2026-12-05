if CLIENT then

	net.Receive("EYXcustommessage", function(len)
		local args = net.ReadTable();
		chat.AddText(unpack(args));
	end);

local pulseMat = Material("effects/lava_05_a")
local ghostArt = Material("sonicjumpscare2")
local hitArt = Material("sonicjumpscare")
local phasePulses = setmetatable({}, { __mode = "k" })
local ghostBlend, hitBlend = 0, 0

local function EYXEffect(ply, hit)
    if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply) or ply:IsDormant() then return end
    local center = ply:WorldSpaceCenter()
    local head = ply:LookupBone("ValveBiped.Bip01_Head1")
    if hit and head then center = ply:GetBonePosition(head) or center end
    local emitter = ParticleEmitter(center)
    if emitter then
        for i = 1, hit and 42 or 64 do
            local particle = emitter:Add("effects/efx_wisp_03", center + VectorRand() * (hit and 6 or 14))
            if particle then
                particle:SetColor(255, hit and 45 or 18, hit and 34 or 70)
                particle:SetVelocity(VectorRand() * (hit and 26 or 66) + Vector(0, 0, 10))
                particle:SetDieTime(math.Rand(0.35, hit and 0.9 or 0.72))
                particle:SetStartAlpha(170)
                particle:SetEndAlpha(0)
                particle:SetStartSize(hit and 2.5 or 5)
                particle:SetEndSize(hit and 1 or 11)
                particle:SetRoll(math.Rand(-180, 180))
                particle:SetRollDelta(math.Rand(-20, 20))
                particle:SetAirResistance(28)
            end
        end
        emitter:Finish()
    end
    if not hit then phasePulses[ply] = { pos = ply:GetPos() + Vector(0, 0, 2), time = CurTime() } end
end

net.Receive("EYXTPEFFECT", function(bits)
    if bits < MAX_EDICT_BITS then return end
    local ply = net.ReadEntity()
    -- Entity-only packets are the phase transition. The legacy hit packet appends a float.
    local hit = bits >= MAX_EDICT_BITS + 32 and net.ReadFloat() == 2
    EYXEffect(ply, hit)
end)

hook.Add("PostDrawTranslucentRenderables", "HS2_EYXPhase", function(depth, sky)
    if depth or sky or not HS2_WH_RoundActive() then return end
    for ply, pulse in pairs(phasePulses) do
        local t = (CurTime() - pulse.time) / 0.9
        if not HS2_WH_IsRoundPlayer(ply, TEAM_HS_KILLER) or t >= 1 then
            phasePulses[ply] = nil
        else
            local a = math.min(t * 5, 1) * (1 - t) ^ 1.4
            local size = 58 + 28 * t
            render.SetMaterial(pulseMat)
            render.DrawQuadEasy(pulse.pos, vector_up, size, size, Color(125, 22, 38, 160 * a), t * 38)
        end
    end
end)

hook.Add("HS2_ClientCharacterFXReset", "HS2_EYXPhase", function(_, roundEnded)
    ghostBlend, hitBlend = 0, 0
    if roundEnded then phasePulses = setmetatable({}, { __mode = "k" }) end
end)

hook.Add("HUDPaint", "DisplayJumpscareHUD", function()
    local ply = LocalPlayer()
    if not HS2_WH_RoundActive() or not HS2_WH_IsRoundPlayer(ply) then return end
    local t = 1 - math.exp(-FrameTime() * 10)
    local ghost = ply:Team() == TEAM_HS_KILLER and ply:GetNWBool("EYXjumpscare2", false)
    local hit = ply:Team() == TEAM_HS_SURVIVOR and ply:GetNWBool("EYXjumpscare", false)
    ghostBlend = Lerp(t, ghostBlend, ghost and 1 or 0)
    hitBlend = Lerp(t, hitBlend, hit and 1 or 0)
    local w, h = ScrW(), ScrH()
    if ghostBlend > 0.01 and not ghostArt:IsError() then
        surface.SetMaterial(ghostArt)
        surface.SetDrawColor(225, 180, 255, 18 * ghostBlend)
        surface.DrawTexturedRect(0, 0, w, h)
    end
    if hitBlend > 0.01 and not hitArt:IsError() then
        surface.SetMaterial(hitArt)
        surface.SetDrawColor(255, 200, 200, 26 * hitBlend)
        surface.DrawTexturedRect(0, 0, w, h)
    end
end)


end

if SERVER then
util.AddNetworkString( "EYXTPEFFECT" )
util.AddNetworkString( "EYXcustommessage" )
util.AddNetworkString("Transformstart")
util.AddNetworkString("Transformend")
-- Credit to: https://steamcommunity.com/sharedfiles/filedetails/?id=1697376012
local ply = FindMetaTable( "Player" )
function ply:custommessage(...)
	local args = {...}
	
	net.Start( "EYXcustommessage" )
	net.WriteTable(args)
	net.Send(self)
end
end


if SERVER then
util.AddNetworkString("Transformstart")
util.AddNetworkString("Transformend")

hook.Add("PlayerDeath", "DisableRagdollPlayerDeathEYX", function(victim)
    if victim.grab != true then return end
    timer.Simple(0, function()
        local ragdoll = victim:GetRagdollEntity()
        if IsValid(ragdoll) then
            ragdoll:Remove() 
        end
    end)
end)
end