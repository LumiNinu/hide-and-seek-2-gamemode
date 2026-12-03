-- HS2 AI Bots V13 | private module environment
enabled = CreateConVar("hs2_ai_enabled", "1", FCVAR_ARCHIVE, "Enable HS2 AI input", 0, 1)
tasks = CreateConVar("hs2_ai_tasks", "0", FCVAR_ARCHIVE, "Allow AI to complete uncontested tasks", 0, 1)
abilities = CreateConVar("hs2_ai_abilities", "1", FCVAR_ARCHIVE, "Enable class AI abilities", 0, 1)
rotate = CreateConVar("hs2_ai_rotate_classes", "1", FCVAR_ARCHIVE, "Rotate AI classes between rounds", 0, 1)
fixSpawns = CreateConVar("hs2_ai_safe_spawns", "1", FCVAR_ARCHIVE, "Repair blocked custom round spawns for owned bots only", 0, 1)
auraEnabled = CreateConVar("hs2_ai_auras", "1", FCVAR_ARCHIVE, "Respect real HS2 reveal effects", 0, 1)
doorRush = CreateConVar("hs2_ai_door_rush", "1", FCVAR_ARCHIVE, "Allow ordinary sprint door bust when HS2 permits it", 0, 1)
buttonEnabled = CreateConVar("hs2_ai_door_buttons", "1", FCVAR_ARCHIVE, "Use directly linked door buttons", 0, 1)
unstuckTeleport = CreateConVar("hs2_ai_unstuck_teleport", "1", FCVAR_ARCHIVE, "Allow short checked relocation after walking recovery fails", 0, 1)
local numericConvars={}
function cvnum(name, default)
    local cv=numericConvars[name]
    if not cv then
        cv=GetConVar(name)
        numericConvars[name]=cv
    end
    return cv and cv:GetFloat() or default
end
states = setmetatable({}, {__mode = "k"})
nextPath = 0
aiThinkInterval=CreateConVar("hs2_ai_think_interval", "0.40", FCVAR_ARCHIVE, "Seconds between AI decisions (input stays per tick)", 0.20, 1.0)
aiThinkBudget=CreateConVar("hs2_ai_think_budget_ms", "2.5", FCVAR_ARCHIVE, "Soft per timer AI decision budget in milliseconds", 0.5, 15)
personalities = {"team", "solo", "support", "sneaky", "scout", "team"}
function personality(p)
    if p.HS2_AIPersonality then return p.HS2_AIPersonality end
    local n=tonumber(string.match(p:Nick(), "%d+$")) or p:EntIndex()
    return personalities[(n-1)%#personalities+1]
end
traits = {
    team={spread=1.0, low=0.28, high=0.72},
    solo={spread=1.65, low=0.24, high=0.65},
    support={spread=0.9, low=0.32, high=0.75},
    sneaky={spread=1.4, low=0.35, high=0.80},
    scout={spread=1.25, low=0.20, high=0.60}
}
maxBots = 12
maxDrop=CreateConVar("hs2_ai_max_drop", "128", FCVAR_ARCHIVE, "Maximum intentional drop in units (0 disables)", 0, 192)
dtCountBots=CreateConVar("hs2_ai_dt_count_bots", "0", FCVAR_ARCHIVE, "Count owned AI toward automatic Double Trouble threshold", 0, 1)
predictChase=CreateConVar("hs2_ai_predict_chase", "1", FCVAR_ARCHIVE, "Predict recently observed target motion", 0, 1)
function ready()
    return HS2 and HS2.State and HS2.GetState and TEAM_HS_SURVIVOR and TEAM_HS_KILLER
end
function active() return ready() and HS2.GetState() == HS2.State.ACTIVE end
function owned(p) return IsValid(p) and p:IsPlayer() and p:IsBot() and p.HS2_StandaloneAI == true end
function playing(p, teamID)
    return IsValid(p) and p:IsPlayer() and p:Alive() and p:Team() == teamID and not p.HS2_Dead and not p:GetNWBool("HS2_AngelLimbo", false)
        and not (HS2_IsAFK and HS2_IsAFK(p))
        and (teamID ~= TEAM_HS_SURVIVOR or p:GetObserverMode() == OBS_MODE_NONE)
end
function allowed(p)
    local now = CurTime()
    return enabled:GetBool() and active() and not p.HS2_Editor and not p:IsFrozen()
        and (playing(p, TEAM_HS_SURVIVOR) or playing(p, TEAM_HS_KILLER))
        and GetGlobalFloat("HS2_LockUntil", 0) <= now and (HS2.RoundLockUntil or 0) <= now
        and p:GetNWFloat("HS2_RootUntil", 0) <= now and p:GetNWFloat("HS2_StunUntil", 0) <= now
        and p:GetNWFloat("HS2_SpinUntil", 0) <= now and p:GetNWFloat("HS2_BlindUntil", 0) <= now
        and p:GetNWFloat("HS2_InvertUntil", 0) <= now
        and p:GetNWFloat("HS2_IntroStunAbilityUntil", 0) <= now
        and (p:GetMoveType() == MOVETYPE_WALK or p:GetMoveType() == MOVETYPE_LADDER)
        and not (HS2_IsStunned and HS2_IsStunned(p))
        and not (HS2_IsEmoting and HS2_IsEmoting(p)) and not p.HS2_TaskChannel
end
function state(p)
    local s = states[p]
    if not s then s = {}; states[p] = s end
    return s
end
function filter(p, target)
    local f = {p}
    if HS2.GetPillEnt then
        local pill = HS2.GetPillEnt(p)
        if IsValid(pill) then
            f[#f+1] = pill
            if pill.GetPuppet then local puppet = pill:GetPuppet(); if IsValid(puppet) then f[#f+1] = puppet end end
        end
    end
    if IsValid(target) then
        f[#f+1] = target
        if HS2.GetPillEnt then
            local pill = HS2.GetPillEnt(target)
            if IsValid(pill) then
                f[#f+1] = pill
                if pill.GetPuppet then local puppet = pill:GetPuppet(); if IsValid(puppet) then f[#f+1] = puppet end end
            end
        end
    end
    return f
end
function body(p)
    local pill = HS2.GetPillEnt and HS2.GetPillEnt(p)
    return IsValid(pill) and pill or p
end
