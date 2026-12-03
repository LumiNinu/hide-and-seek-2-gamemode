-- HUD

if not CLIENT then return end

INDOMINUSHUD = INDOMINUSHUD or {}
local HUD = INDOMINUSHUD

HUD.pills = HUD.pills or {}
HUD.cooldowns = HUD.cooldowns or {}
HUD.pillStage = HUD.pillStage or 1 -- current stage for pill icon

local KeyFontCache = {}

local function GetKeyFont(size)
    size = size or 30

    if not KeyFontCache[size] then
        local name = "INDOMINUS_HUDKey_" .. size

        surface.CreateFont(name, {
            font = "Russo One",
            extended = true,
            size = size,
            weight = 500,
            antialias = true,
            additive = false
        })

        KeyFontCache[size] = name
    end

    return KeyFontCache[size]
end

surface.CreateFont("INDOMINUS_HUDTimer", {
    font = "Russo One",
    extended = true,
    size = 100,
    weight = 500,
    antialias = true,
    additive = false
})

surface.CreateFont("INDOMINUS_HUDKey", {
    font = "Russo One",
    extended = true,
    size = 30,
    weight = 500,
    antialias = true,
    additive = false
})

-- ability circles
local AB_RADIUS     = 55
local AB_GAP        = 135

-- pill circle
local PILL_RADIUS   = 120
local PILL_OFFSET_X = 140

local GREY = Color(150, 150, 150, 230)

local BASE_X        = 110
local BASE_Y_OFFSET = 220

local KEY_DEFAULT_OFFSET_Y = AB_RADIUS + 10

local ROW_OFFSETS = {
    [1] = -AB_GAP,  -- top
    [2] = 0,        -- middle
    [3] = AB_GAP    -- bottom
}

local function GetLocalPill()
    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end

    local tbl = {
        ply.pk_pill_ent,
        ply.pill_ent,
        ply.pk_pill,
        ply.pill
    }

    for _, v in ipairs(tbl) do
        if IsValid(v) then return v end
    end

    return nil
end

local function GetActiveHUD()
    local pill = GetLocalPill()
    if not IsValid(pill) then return nil end
    if not pill.formTable then return nil end
    if not pill.formTable.hud_id then return nil end

    return HUD.pills[pill.formTable.hud_id]
end

function HUD.RegisterPillHUD(id, data)
    HUD.pills[id] = data
end

function HUD.StartCooldown(slotId, duration)
    HUD.cooldowns[slotId] = {
        endTime = CurTime() + duration,
        duration = duration
    }
end

function HUD.SetPillStage(stage)
    stage = tonumber(stage) or 1
    if stage < 1 then stage = 1 end
    HUD.pillStage = stage
end

net.Receive("INDOMINUS_StartCooldown", function()
    local slotId = net.ReadString()
    local duration = net.ReadFloat()

    if INDOMINUSHUD and INDOMINUSHUD.StartCooldown then
        INDOMINUSHUD.StartCooldown(slotId, duration)
    end
end)

net.Receive("INDOMINUS_SetPillStage", function()
    local stage = net.ReadUInt(8) or 1

    if INDOMINUSHUD and INDOMINUSHUD.SetPillStage then
        INDOMINUSHUD.SetPillStage(stage)
    end
end)

local function GetCooldown(slotId)
    local cd = HUD.cooldowns[slotId]
    if not cd then return 0,0 end

    local remain = cd.endTime - CurTime()
    if remain <= 0 then
        HUD.cooldowns[slotId] = nil
        return 0,0
    end

    return remain, cd.duration
end

hook.Add("HUDPaint", "INDOMINUS_AbilityHUD", function()
    local hud = GetActiveHUD()
    if not hud then return end

    local scrH = ScrH()
    local midY = scrH - BASE_Y_OFFSET

    if hud.pill then
        local pill = hud.pill
        local px = BASE_X + PILL_OFFSET_X + (pill.offsetX or 0)
        local py = midY + (pill.offsetY or 0)

        if pill.bg then
            surface.SetMaterial(pill.bg)
            surface.SetDrawColor(255,255,255)
            local sz = PILL_RADIUS * 2
            surface.DrawTexturedRect(px - PILL_RADIUS, py - PILL_RADIUS, sz, sz)
        end

        local icon = pill.icon
        local stage = HUD.pillStage or 1

        if pill.icons and pill.icons[stage] then
            icon = pill.icons[stage]
        end

        local stagedKey = "icon_stage" .. tostring(stage)
        if pill[stagedKey] then
            icon = pill[stagedKey]
        end

        if icon then
            surface.SetMaterial(icon)
            surface.SetDrawColor(255,255,255)
            local sz = PILL_RADIUS * 1.9
            surface.DrawTexturedRect(px - sz/2, py - sz/2, sz, sz)
        end
    end

    if not hud.slots then return end

    table.sort(hud.slots, function(a,b)
        local ra = a.row or 1
        local rb = b.row or 1
        return ra < rb
    end)

    for _, slot in ipairs(hud.slots) do
        local row = slot.row or 1
    
        local cx = BASE_X + (slot.offsetX or 0)
        local cy = midY + (ROW_OFFSETS[row] or 0) + (slot.offsetY or 0)
    
        local bg   = slot.bg
        local icon = slot.icon
    
        local radius = slot.radius or AB_RADIUS
        local bgScale = slot.bgScale or 2
        local iconScale = slot.iconScale or 1.6
        local keyDefaultOffsetY = slot.keyDefaultOffsetY or (radius + 10)
    
        if bg then
            surface.SetMaterial(bg)
            surface.SetDrawColor(255,255,255)
            local sz = radius * bgScale
            surface.DrawTexturedRect(cx - radius, cy - radius, sz, sz)
        end
    
        local remaining, duration = GetCooldown(slot.id)

        if icon then
            local brightness = remaining > 0 and 100 or 255
        
            surface.SetMaterial(icon)
            surface.SetDrawColor(brightness, brightness, brightness, 255)
        
            local sz = radius * iconScale
            surface.DrawTexturedRect(cx - sz/2, cy - sz/2, sz, sz)
        end
        if remaining > 0 then
            if bg then
                surface.SetMaterial(bg)
                surface.SetDrawColor(GREY.r, GREY.g, GREY.b, GREY.a)
                local sz = radius * bgScale
                surface.DrawTexturedRect(cx - radius, cy - radius, sz, sz)
            else
                draw.NoTexture()
                surface.SetDrawColor(GREY.r, GREY.g, GREY.b, GREY.a)
                
            end
        
            draw.SimpleText(
                math.ceil(remaining),
                "INDOMINUS_HUDTimer",
                cx, cy,
                Color(255,255,255),
                TEXT_ALIGN_CENTER,
                TEXT_ALIGN_CENTER
            )
        else
            if slot.key then
                local keyX = cx + (slot.keyOffsetX or 0)
                local keyY = cy + (slot.keyOffsetY or keyDefaultOffsetY)
    
                local font = GetKeyFont(slot.keySize)

                draw.SimpleText(
                    slot.key,
                    font,
                    keyX, keyY,
                    Color(255,255,255),
                    TEXT_ALIGN_CENTER
                )
            end
        end
    end
end)


local hud_background = nil
local default_offset_key_y = -25

HUD.RegisterPillHUD("indominus_rex", {
    slots = {
        {
            id   = "indominus_roar",
            key  = "2 / R",
            row  = 1,
            bg   = hud_background,
            icon = Material("nexus/hud/indomhudroar"),
            offsetX = 10,
            offsetY = 30,
            keyOffsetX = 0,
            keyOffsetY = AB_RADIUS + default_offset_key_y,
            radius = 55,
            bgScale = 2,
            iconScale = 2
        },
        {
            id   = "indominus_sniff",
            key  = "1",
            row  = 2,
            bg   = hud_background,
            icon = Material("nexus/hud/indomhud"),
            offsetX = 80,
            offsetY = 20,
            keyOffsetX = 0,
            keyOffsetY = AB_RADIUS + default_offset_key_y + 50,
            radius = 155,
            bgScale = 2,
            iconScale = 1.2,
            keySize = 50,
        },
        {
            id   = "indominus_nightvision",
            key  = "N",
            row  = 2,
            bg   = hud_background,
            icon = Material("nexus/hud/indomnvicon"),
            offsetX = -60,
            offsetY = 10,
            keyOffsetX = 0,
            keyOffsetY = AB_RADIUS + default_offset_key_y,
            radius = 55,
            bgScale = 2,
            iconScale = 2,
            keySize = 50,
        },
        
    }
})

HUD.RegisterPillHUD("scorpios", {
    slots = {
        {
            id   = "scorpios_roar",
            key  = "R",
            row  = 1,
            bg   = hud_background,
            icon = Material("nexus/hud/scorpios_roar_icon"),
            offsetX = 10,
            offsetY = 30,
            keyOffsetX = 0,
            keyOffsetY = AB_RADIUS + default_offset_key_y,
            radius = 55,
            bgScale = 2,
            iconScale = 2
        },
        {
            id   = "scorpios_thorn",
            key  = "ONE",
            row  = 2,
            bg   = hud_background,
            icon = Material("nexus/hud/scorpios_thorn_icon"),
            offsetX = 80,
            offsetY = 20,
            keyOffsetX = 0,
            keyOffsetY = AB_RADIUS + default_offset_key_y + 50,
            radius = 155,
            bgScale = 2,
            iconScale = 1.2,
            keySize = 50,
        },
        {
            id   = "scorpios_nightvision",
            key  = "N",
            row  = 2,
            bg   = hud_background,
            icon = Material("nexus/hud/indomnvicon"),
            offsetX = -60,
            offsetY = 10,
            keyOffsetX = 0,
            keyOffsetY = AB_RADIUS + default_offset_key_y,
            radius = 55,
            bgScale = 2,
            iconScale = 2,
            keySize = 50,
        },
    }
})