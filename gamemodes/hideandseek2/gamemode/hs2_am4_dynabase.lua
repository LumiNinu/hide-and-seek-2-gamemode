-- HS2 AM4 / Workshop bridge for the externally installed wOS DynaBase.
-- This is the HS2-integrated version of the tested hs2_am4_dynabase_fix.
-- Do not load the bundled DynaBase core: the Workshop addon owns that core.
local sources = {}
for i = 1, 5 do
    sources[#sources + 1] = {
        Name = string.format("HS2 AM4 Pack %02d", i),
        Male = string.format("models/player/ani_am4/add_fortnite/anim_m_%02d.mdl", i),
        Female = string.format("models/player/ani_am4/add_fortnite/anim_f_%02d.mdl", i)
    }
end

local function GetBase()
    local base = wOS and wOS.DynaBase
    if not base or not WOS_DYNABASE or not isfunction(base.GetSource)
        or not isfunction(base.RegisterSource) then return end
    return base
end

local function RegisterAM4()
    local base = GetBase()
    if not base then return end
    local changed = false
    for _, source in ipairs(sources) do
        local existing = base:GetSource(source.Name)
        if not existing then
            base:RegisterSource({Name = source.Name, Type = WOS_DYNABASE.EXTENSION,
                Male = source.Male, Female = source.Female})
            changed = true
        elseif not existing.Male or not existing.Female then
            -- DynaBase networking can create a name-only registration.
            existing.Type = WOS_DYNABASE.EXTENSION
            existing.Male = source.Male
            existing.Female = source.Female
            changed = true
        end
    end
    return base, changed
end

-- The gamemode and external autorun can be loaded in either order.
-- InitLoadAnimations fires before DynaBase builds the animation pointers.
hook.Add("InitLoadAnimations", "HS2_AM4_RegisterSources", function()
    RegisterAM4()
end)

hook.Add("PreLoadAnimations", "HS2_AM4_WorkshopMount", function(gender)
    if not GetBase() or not isfunction(IncludeModel) then return end
    RegisterAM4()
    local key
    if gender == WOS_DYNABASE.MALE then key = "Male"
    elseif gender == WOS_DYNABASE.FEMALE then key = "Female"
    else return end
    local count = 0
    for _, source in ipairs(sources) do
        local path = source[key]
        if file.Exists(path, "GAME") then
            IncludeModel(path)
            count = count + 1
        else
            print("[HS2 AM4] Missing: " .. path)
        end
    end
    print("[HS2 AM4] Requested " .. key .. " animation sources: " .. count .. "/5")
end)

-- If the external base has already initialized, rebuild once with the sources
-- present. Normal startup uses DynaBase's own initialization (no extra reload).
local base, changed = RegisterAM4()
if base and changed and base.InitCompleted and isfunction(base.ReloadAnimations) then
    if isfunction(base.ProcessLoadOrder) then base:ProcessLoadOrder() end
    base:ReloadAnimations()
    if SERVER then RunConsoleCommand("r_flushlod") end
end

hook.Add("InitPostEntity", "HS2_AM4_CheckDependency", function()
    if not GetBase() then
        print("[HS2 AM4] wOS DynaBase missing; install Workshop 2916561591 on server and client.")
    end
end)

if CLIENT then
    concommand.Add("hs2_am4_check", function()
        local p = LocalPlayer()
        if not IsValid(p) then return end
        local h = hook.GetTable().PrePlayerDraw or {}
        print("[HS2 AM4] Player model: " .. tostring(p:GetModel()))
        print("[HS2 AM4] DynaBase sequence:", p:LookupSequence("_dynamic_wiltos_enabled_"))
        print("[HS2 AM4] Hello sequence:", p:LookupSequence("amod_fortnite_happywave"))
        print("[HS2 AM4] Emote:", p:GetNWString("HS2_Emote", ""), "Start:", p:GetNWFloat("HS2_EmoteT", 0))
        print("[HS2 AM4] Hook:", isfunction(h.HS2_EmoteAnimator), "Animator:", IsValid(p.HS2_EmA), "Clone:", IsValid(p.HS2_EmC))
        print("[HS2 AM4] Draw local:", p:ShouldDrawLocalPlayer(), "NoDraw:", p:GetNoDraw(), "Color:", p:GetColor())
    end)
end
