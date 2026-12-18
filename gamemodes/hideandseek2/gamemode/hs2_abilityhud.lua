--[[ HS2 HUD СПОСОБНОСТЕЙ (r17)
     Слева на экране — бумажная плашка со способностями своего персонажа из characters.lua
     (имя на языке hs2_language, клавиша — из бинда игрока, если у способности есть bind).
     Видит только сам игрок, пока он жив: киллер — всегда, выживший — если у персонажа есть умения
     (The Angel). Строки с полем slot показывают откат набора персонажа (hs2_charkit.lua):
     «кд 1:23 / готово / использовано / активно». Выключить у себя: O-меню → настройки (hs2_cl_abilhud). ]]

if SERVER then return end

--[[ r19 (g): РИСОВАННЫЕ ИКОНКИ СПОСОБНОСТЕЙ — плоские, толстые штрихи, читаются от 18 px (HUD) до 48 px (меню).
     HS2_AbilIconKey(a) — ключ по полю icon у способности или по словам в её имени.
     HS2_AbilIcon(key, x, y, s, seed, grey) — рисует иконку s×s. ]]
local ICON_INK, ICON_PAPER, ICON_ACC, ICON_RED = Color(24, 20, 26), Color(236, 222, 182), Color(240, 196, 60), Color(206, 62, 52)
local IS, IX, IY, ISEED = 1, 0, 0, 1
local GREY_PAPER, GREY_ACC = Color(196, 188, 176), Color(150, 144, 136)
local glyphCache, commands = {}, nil
local function IJ(i) return math.sin(ISEED * 12.9898 + i * 78.233) * 0.012 end
local function IP(pts)
	local o = {}
	for i, p in ipairs(pts) do o[i] = { x = IX + (p[1] + IJ(i)) * IS, y = IY + (p[2] + IJ(i + 7)) * IS } end
	commands[#commands + 1] = o
end
local function IL(x1, y1, x2, y2, t)
	t = (t or 0.11) / 2
	local dx, dy = x2 - x1, y2 - y1
	local l = math.max(1e-4, math.sqrt(dx * dx + dy * dy))
	local nx, ny = -dy / l * t, dx / l * t
	IP({ { x1 + nx, y1 + ny }, { x2 + nx, y2 + ny }, { x2 - nx, y2 - ny }, { x1 - nx, y1 - ny } })
end
local function IC(cx, cy, rx, ry)
	ry = ry or rx
	local pts = {}
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		pts[#pts + 1] = { cx + math.cos(a) * rx, cy + math.sin(a) * ry }
	end
	IP(pts)
end
local function IA(cx, cy, rx, ry, t, a0, a1)
	ry = ry or rx
	local n = math.max(3, math.floor(math.abs(a1 - a0) / 24))
	local px, py
	for i = 0, n do
		local a = math.rad(a0 + (a1 - a0) * i / n)
		local x, y = cx + math.cos(a) * rx, cy + math.sin(a) * ry
		if px then IL(px, py, x, y, t) end
		px, py = x, y
	end
end
local function IStar(cx, cy, ro, ri, n)
	for i = 0, n - 1 do
		local a = math.rad(-90 + i * 360 / n)
		local b1, b2 = a - math.pi / n, a + math.pi / n
		IP({ { cx, cy }, { cx + math.cos(b1) * ri, cy + math.sin(b1) * ri }, { cx + math.cos(a) * ro, cy + math.sin(a) * ro }, { cx + math.cos(b2) * ri, cy + math.sin(b2) * ri } })
	end
end
local function Col(c) commands[#commands + 1] = c end

local GLYPH = {}
GLYPH.claw = function() IL(.34, .16, .2, .84, .12) IL(.54, .12, .4, .88, .12) IL(.74, .16, .6, .84, .12) end
GLYPH.run = function() IL(.18, .24, .44, .5) IL(.44, .5, .18, .76) IL(.48, .24, .74, .5) IL(.74, .5, .48, .76) end
GLYPH.torch = function(a) Col(a) IP({ { .46, .36 }, { .88, .14 }, { .88, .86 }, { .46, .64 } }) Col(ICON_INK) IP({ { .12, .38 }, { .48, .38 }, { .48, .62 }, { .12, .62 } }) end
GLYPH.ladder = function() IL(.32, .1, .32, .9) IL(.68, .1, .68, .9) IL(.32, .3, .68, .3, .09) IL(.32, .5, .68, .5, .09) IL(.32, .7, .68, .7, .09) end
GLYPH.wave = function() IC(.24, .5, .09) IA(.24, .5, .24, .24, .09, -55, 55) IA(.24, .5, .44, .44, .09, -45, 45) IA(.24, .5, .64, .64, .09, -35, 35) end
GLYPH.eye = function(a) IA(.5, .5, .4, .24, .1, 0, 360) Col(a) IC(.5, .5, .13) Col(ICON_INK) IC(.5, .5, .06) end
GLYPH.voice = function() IP({ { .12, .4 }, { .32, .4 }, { .32, .6 }, { .12, .6 } }) IP({ { .3, .4 }, { .52, .2 }, { .52, .8 }, { .3, .6 } }) IA(.52, .5, .16, .16, .08, -50, 50) IA(.52, .5, .32, .32, .08, -45, 45) end
GLYPH.shield = function(a) IP({ { .5, .1 }, { .84, .24 }, { .76, .62 }, { .5, .9 }, { .24, .62 }, { .16, .24 } }) Col(a) IL(.5, .28, .5, .7, .1) IL(.33, .44, .67, .44, .1) end
GLYPH.heart = function(a) Col(ICON_RED) IC(.35, .4, .18) IC(.65, .4, .18) IP({ { .18, .46 }, { .82, .46 }, { .5, .86 } }) Col(ICON_PAPER) IL(.5, .3, .5, .6, .08) IL(.36, .45, .64, .45, .08) end
GLYPH.ring = function(a) IA(.5, .5, .36, .36, .09, 0, 360) Col(a) IStar(.5, .5, .24, .1, 5) end
GLYPH.coin = function(a) IC(.5, .5, .36) Col(a) IC(.5, .5, .27) Col(ICON_INK) IL(.5, .32, .5, .68, .08) IL(.42, .4, .58, .4, .07) IL(.42, .6, .58, .6, .07) end
GLYPH.gun = function() IP({ { .12, .3 }, { .88, .3 }, { .88, .48 }, { .12, .48 } }) IP({ { .18, .46 }, { .42, .46 }, { .36, .84 }, { .14, .84 } }) IL(.42, .5, .5, .62, .07) end
GLYPH.burst = function(a) IStar(.5, .5, .42, .2, 8) Col(a) IStar(.5, .5, .24, .11, 8) end
GLYPH.star = function(a) IStar(.5, .52, .4, .17, 5) Col(a) IC(.5, .54, .07) end
GLYPH.wire = function(a) IL(.18, .26, .18, .84) IL(.82, .26, .82, .84) Col(a) IL(.18, .46, .38, .58, .08) IL(.38, .58, .6, .44, .08) IL(.6, .44, .82, .56, .08) end
GLYPH.mine = function(a) local pts = {} for i = 0, 8 do local r = math.rad(180 + i * 22.5) pts[#pts + 1] = { .5 + math.cos(r) * .3, .66 + math.sin(r) * .3 } end IP(pts) IP({ { .14, .64 }, { .86, .64 }, { .86, .78 }, { .14, .78 } }) Col(a) IL(.5, .3, .5, .14, .07) IL(.62, .26, .74, .12, .06) IL(.38, .26, .26, .12, .06) end
GLYPH.reload = function() IA(.5, .5, .3, .3, .11, 40, 320) IP({ { .62, .16 }, { .9, .32 }, { .62, .48 } }) end
GLYPH.bolt = function(a) Col(a) IP({ { .62, .06 }, { .26, .56 }, { .52, .56 } }) IP({ { .48, .44 }, { .74, .44 }, { .38, .94 } }) Col(ICON_INK) IL(.62, .06, .26, .56, .05) IL(.74, .44, .38, .94, .05) end
GLYPH.camera = function(a) IP({ { .12, .34 }, { .64, .34 }, { .64, .72 }, { .12, .72 } }) IP({ { .62, .46 }, { .88, .32 }, { .88, .74 }, { .62, .6 } }) Col(ICON_RED) IC(.24, .24, .07) Col(a) IC(.38, .53, .09) end
GLYPH.portal = function(a) IA(.5, .5, .36, .36, .1, 0, 300) Col(a) IA(.5, .5, .2, .2, .1, 150, 420) Col(ICON_INK) IC(.5, .5, .06) end
GLYPH.box = function(a) Col(a) IP({ { .2, .4 }, { .36, .2 }, { .82, .2 }, { .66, .4 } }) Col(ICON_INK) IP({ { .18, .4 }, { .66, .4 }, { .66, .84 }, { .18, .84 } }) IP({ { .66, .4 }, { .82, .2 }, { .82, .66 }, { .66, .84 } }) end
GLYPH.hand = function() IP({ { .26, .48 }, { .7, .48 }, { .66, .86 }, { .3, .86 } }) IL(.32, .5, .3, .2, .09) IL(.44, .5, .44, .14, .09) IL(.56, .5, .58, .16, .09) IL(.67, .52, .72, .26, .09) IL(.28, .66, .14, .48, .09) end
GLYPH.tv = function(a) IL(.38, .12, .5, .28, .07) IL(.66, .1, .5, .28, .07) IP({ { .12, .28 }, { .88, .28 }, { .88, .82 }, { .12, .82 } }) Col(a) IP({ { .2, .36 }, { .8, .36 }, { .8, .74 }, { .2, .74 } }) end
GLYPH.mask = function(a) IC(.5, .5, .34, .4) Col(a) IC(.37, .44, .09, .07) IC(.63, .44, .09, .07) IL(.38, .68, .62, .68, .07) end
GLYPH.mute = function() IP({ { .1, .4 }, { .28, .4 }, { .28, .6 }, { .1, .6 } }) IP({ { .26, .4 }, { .46, .2 }, { .46, .8 }, { .26, .6 } }) Col(ICON_RED) IL(.56, .34, .86, .66, .1) IL(.86, .34, .56, .66, .1) end
GLYPH.dash = function(a) IL(.08, .32, .38, .32, .08) IL(.04, .5, .38, .5, .08) IL(.08, .68, .38, .68, .08) Col(a) IP({ { .44, .22 }, { .9, .5 }, { .44, .78 } }) end
GLYPH.ghost = function(a) IC(.5, .42, .3) IP({ { .2, .42 }, { .8, .42 }, { .8, .82 }, { .2, .82 } }) Col(a) IC(.4, .42, .07) IC(.6, .42, .07) IC(.3, .86, .07) IC(.5, .86, .07) IC(.7, .86, .07) end
GLYPH.jump = function(a) Col(a) IP({ { .5, .1 }, { .84, .46 }, { .16, .46 } }) Col(ICON_INK) IP({ { .38, .44 }, { .62, .44 }, { .62, .74 }, { .38, .74 } }) IL(.2, .88, .8, .88, .08) end
GLYPH.glitch = function(a) IP({ { .14, .2 }, { .7, .2 }, { .7, .34 }, { .14, .34 } }) Col(a) IP({ { .3, .4 }, { .88, .4 }, { .88, .54 }, { .3, .54 } }) Col(ICON_RED) IP({ { .1, .6 }, { .6, .6 }, { .6, .72 }, { .1, .72 } }) Col(ICON_INK) IP({ { .4, .76 }, { .8, .76 }, { .8, .86 }, { .4, .86 } }) end

-- слова в имени способности -> иконка (первая буква в шаблонах опущена: имена бывают с заглавной)
-- ru / en / pt корни: первый совпавший побеждает
local ICON_WORDS = {
	{ "удар|golpe|faca", "claw" }, { "бег|correr|run", "run" }, { "sprint", "run" }, { "онарик|lanterna|flashlight|FLASHLIGHT", "torch" }, { "лезть|escalar|ladder", "ladder" },
	{ "холокац|эфир|wave", "wave" }, { "утьё|eye", "eye" }, { "смех|golpe|riso|voice", "voice" }, { "голос|voz|voice", "voice" }, { "блок|bloqueio|shield", "shield" },
	{ "озрожд|ressurrei|heart", "heart" }, { "дыхан|respir|breath|catch", "heart" }, { "итуал|ritual|ring", "ring" }, { "удач|sorte|coin", "coin" }, { "оружи|arma|gun", "gun" }, { "HELL|hell|burst", "burst" }, { "астяжк|fio|wire", "wire" },
	{ "BOOM|mina|mine", "mine" }, { "ерезаряж|reload", "reload" }, { "лектрошок|taser|bolt", "bolt" }, { "камер|câmera|camera", "camera" }, { "карточк|camera", "camera" },
	{ "портал|portal|portal", "portal" }, { "картонк|papelão|box", "box" }, { "хватк|agarrar|garra|hand", "hand" }, { "нести|carregar|hand", "hand" }, { "телевиз|tv", "tv" }, { "forma|маска|disfarce", "mask" },
	{ "облик|mask|mask", "mask" }, { "тишин|silêncio|mute", "mute" }, { "рывок|investida|dash", "dash" }, { "ловушк|armadilha|mine", "mine" }, { "невидим|invisib|espectral|ghost", "ghost" }, { "прыжок|salto|jump", "jump" },
	{ "сбой|falha|glitch|estática|static", "glitch" },
}
function HS2_AbilIconKey(a)
	if istable(a) and isstring(a.icon) and GLYPH[a.icon] then return a.icon end
	local s = string.lower(istable(a) and ((a.name or "") .. " " .. (a.name_en or "") .. " " .. (a.name_pt or "")) or tostring(a or ""))
	for _, w in ipairs(ICON_WORDS) do
		for word in string.gmatch(w[1], "[^|]+") do
			if string.find(s, string.lower(word), 1, true) then return w[2] end
		end
	end
	return "star"
end

function HS2_AbilIcon(key, x, y, s, seed, grey)
	local g = GLYPH[key] or GLYPH.star
	IS, IX, IY, ISEED = s, x, y, seed or 1
	draw.NoTexture()
	local fill = grey and GREY_PAPER or ICON_PAPER
	local acc = grey and GREY_ACC or ICON_ACC
	surface.SetDrawColor(40, 90, 210, grey and 90 or 200)
	surface.DrawPoly(HS2_HandPoly(x + 2, y + 2, s, s, 600 + (seed or 1), 1))
	surface.SetDrawColor(ICON_INK.r, ICON_INK.g, ICON_INK.b, 255)
	surface.DrawPoly(HS2_HandPoly(x - 1, y - 1, s + 2, s + 2, 610 + (seed or 1), 1))
	surface.SetDrawColor(fill.r, fill.g, fill.b, 255)
	surface.DrawPoly(HS2_HandPoly(x + 1, y + 1, s - 2, s - 2, 620 + (seed or 1), 1))
	-- поле глифа чуть внутри рамки
	IS, IX, IY = s * 0.8, x + s * 0.1, y + s * 0.1
	surface.SetDrawColor(ICON_INK.r, ICON_INK.g, ICON_INK.b, grey and 150 or 255)
	-- Slots have stable seeds. Keep at most 64 complete draw lists, preserving
	-- subpixel coordinates, the original colour changes and polygon order.
	local slot = math.floor(ISEED) % 64
	local entry = glyphCache[slot]
	if not entry or entry.g ~= g or entry.seed ~= ISEED or entry.acc ~= acc
		or entry.x ~= IX or entry.y ~= IY or entry.size ~= IS then
		commands = {}
		g(acc)
		entry = { g = g, seed = ISEED, acc = acc, x = IX, y = IY, size = IS, list = commands }
		glyphCache[slot], commands = entry, nil
	end
	for _, op in ipairs(entry.list) do
		if op.r then surface.SetDrawColor(op.r, op.g, op.b, op.a or 255)
		else surface.DrawPoly(op) end
	end
	if grey then
		surface.SetDrawColor(fill.r, fill.g, fill.b, 110)
		surface.DrawRect(x + 1, y + 1, s - 2, s - 2)
	end
end

local cv = CreateClientConVar("hs2_cl_abilhud", "1", true, false, "Survivor ability list on the HUD")
local PAPER, SHADOW, INK = Color(236, 226, 204), Color(40, 90, 210), Color(34, 26, 22)

local cache = { key = nil, rows = {}, w = 0 }
local ICON_W = 24 -- r19: место под иконку 18 px слева от строки
local nextCheck = 0
local activeInk, pendingInk = Color(42, 105, 75), Color(128, 77, 42)
hook.Add("HS2_ClientCharacterFXReset", "HS2_AbilityHUD", function()
	cache.key, cache.rows, nextCheck = nil, {}, 0
end)

local function CharacterFor(ply, role)
	local id = ply:GetNWString("HS2_CharID", "")
	local char = HS2_FindCharacter(id)
	if char and char.role == role then return char end

	local name = ply:GetNWString("HS2_CharName", "")
	for _, candidate in pairs(HS2_CHARACTERS or {}) do
		if candidate.name == name and candidate.role == role then return candidate end
	end
end

function HS2_AbilityCardActive(ply)
	if not cv:GetBool() or not HS2_WH_RoundActive() or not HS2_WH_IsLiveSurvivor(ply) then return false end
	if not (HS2_KitOf and HS2_KitOf(ply)) then return false end
	local char = CharacterFor(ply, "survivor")
	return char ~= nil and istable(char.abilities) and #char.abilities > 0
end

local function Rebuild(me)
	local name = me:GetNWString("HS2_CharName", "")
	local lang = HS2_LangOf()
	local role = me:Team() == TEAM_HS_KILLER and "killer" or "survivor"
	local char = CharacterFor(me, role)
	local rows, slots, icons = {}, {}, {}
	for _, a in ipairs(char and istable(char.abilities) and char.abilities or {}) do
		rows[#rows + 1] = (HS2_AbilityText(a))
		slots[#rows] = istable(a) and a.slot or nil
		icons[#rows] = HS2_AbilIconKey(a)
	end
	surface.SetFont("HS2_ScoreSmall")
	local w = 0
	local extra = surface.GetTextSize("  [" .. HS2_TR("использовано", "cd 0:00") .. "]")
	for i, r in ipairs(rows) do w = math.max(w, ICON_W + surface.GetTextSize(r) + (slots[i] and extra or 0)) end
	cache.key, cache.rows, cache.slots, cache.icons, cache.w = me:GetNWString("HS2_CharID", "") .. name .. role .. lang, rows, slots, icons, w
end

hook.Add("HUDPaint", "HS2_AbilityHUD", function()
	if not cv:GetBool() or HS2_Intro then return end
	if GetConVarString("hs2_hud_skin") == "forsaken" then return end
	local me = LocalPlayer()
	if not HS2_WH_RoundActive() or not HS2_WH_IsLiveSurvivor(me) then return end
	if me:GetNWString("HS2_CharID", "") == "survivor_nightguard"
		and me:GetNWFloat("HS2_NGWatchUntil", 0) > CurTime() then return end
	local tm = me:Team()
	if tm ~= TEAM_HS_KILLER and (tm ~= TEAM_HS_SURVIVOR or not (HS2_KitOf and HS2_KitOf(me))) then return end
	local now = RealTime()
	if now > nextCheck then
		nextCheck = now + 0.25
		Rebuild(me)
	end
	local rows = cache.rows
	if #rows == 0 then return end
	local lh, pad = 22, 10
	-- r18: ряд зарядов набора (Luck: монетки 0/6)
	local kit = HS2_KitOf and HS2_KitOf(me)
	local pips = {}
	if kit and kit.HudPips then
		local a, b, c = kit.HudPips(me)
		if istable(a) then pips = a elseif a then pips = { { a, b, c } } end
	end
	local survivorCard = tm == TEAM_HS_SURVIVOR and HS2_AbilityCardActive(me)
	local healthHeader = survivorCard and 44 or 0
	local w, h = math.max(cache.w + pad * 2, survivorCard and 210 or 0),
		healthHeader + (#rows + #pips) * lh + pad * 2 - 4
	surface.SetFont("HS2_ScoreSmall")
	-- r19: состояния считаем заранее — длинная подсказка («нет выживших рядом») расширяет плашку, а не вылезает
	local sts = {}
	for i, r in ipairs(rows) do
		local slot = cache.slots and cache.slots[i]
		if slot and HS2_KitState then
			local st, k = HS2_KitState(me, slot)
			local usesMax = HS2_KitUsesMax and HS2_KitUsesMax(me, slot)
			if usesMax then st = st .. " " .. HS2_KitUsesLeft(me, slot) .. "/" .. usesMax end
			if me:GetNWString("HS2_CharID", "") == "survivor_default" and slot == 2 and HS2_RunnerHealInfo then
				local active, healed, maxHeal, result = HS2_RunnerHealInfo(me)
				if active then st = "+" .. healed .. "/" .. maxHeal .. " HP"
				elseif result then st = "+" .. healed .. " HP" end
			end
			sts[i] = { "  [" .. st .. "]", k == 2 and activeInk or (k == 3 and pendingInk or INK) }
			w = math.max(w, pad * 2 + ICON_W + surface.GetTextSize(r) + surface.GetTextSize(sts[i][1]))
		end
	end
	local lw = 0
	for _, p in ipairs(pips) do lw = math.max(lw, surface.GetTextSize((p[3] or "") .. " 0/0")) end
	for _, p in ipairs(pips) do w = math.max(w, pad * 2 + math.max(lw + 10, 80) + (tonumber(p[2]) or 0) * 18) end
	w = math.min(w, math.max(180, ScrW() - 28))
	local x = 14
	local y = survivorCard and (ScrH() - h - 18) or math.floor(ScrH() * 0.42 - h / 2)

	surface.SetAlphaMultiplier(1)
	surface.SetDrawColor(SHADOW.r, SHADOW.g, SHADOW.b, 220)
	surface.DrawPoly(HS2_HandPoly(x + 3, y + 3, w, h, 917, 2))
	surface.SetDrawColor(PAPER.r, PAPER.g, PAPER.b, 255)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, 918, 2))
	if survivorCard then
		local hp = math.max(0, me:Health())
		local maxHP = math.max(1, me:GetMaxHealth())
		local barX, barY = x + pad, y + pad + 25
		local barW = w - pad * 2
		draw.SimpleText(HS2_TR("ЗДОРОВЬЕ", "HEALTH"), "HS2_ScoreSmall", barX, y + pad + 7, INK, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(hp .. " / " .. maxHP, "HS2_ScoreSmall", x + w - pad, y + pad + 7, INK, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(INK.r, INK.g, INK.b, 230)
		surface.DrawRect(barX, barY, barW, 8)
		surface.SetDrawColor(112, 174, 143, 255)
		surface.DrawRect(barX + 1, barY + 1, (barW - 2) * math.Clamp(hp / maxHP, 0, 1), 6)
	end
	local listTop = y + pad + healthHeader
	for i, r in ipairs(rows) do
		local ty = listTop + (i - 1) * lh + lh / 2 - 2
		local s = sts[i]
		HS2_AbilIcon(cache.icons and cache.icons[i] or "star", x + pad, math.floor(ty - 9), 18, i * 3, false)
		surface.SetFont("HS2_ScoreSmall")
		local statusW = s and surface.GetTextSize(s[1]) or 0
		local shown = HS2_FitText and HS2_FitText(r, "HS2_ScoreSmall", w - pad * 2 - ICON_W - statusW, "…") or r
		local tw = draw.SimpleText(shown, "HS2_ScoreSmall", x + pad + ICON_W, ty, INK, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if s then
			draw.SimpleText(s[1], "HS2_ScoreSmall", x + pad + ICON_W + tw, ty, s[2], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
	for j, p in ipairs(pips) do
		local pm = math.max(0, tonumber(p[2]) or 0)
		local pc = math.Clamp(tonumber(p[1]) or 0, 0, pm)
		local ty = listTop + (#rows + j - 1) * lh + lh / 2 - 2
		local labelW = math.max(80, w - pad * 2 - pm * 18 - 10)
		local label = HS2_FitText and HS2_FitText((p[3] or "") .. " " .. pc .. "/" .. pm, "HS2_ScoreSmall", labelW, "…") or ((p[3] or "") .. " " .. pc .. "/" .. pm)
		draw.SimpleText(label, "HS2_ScoreSmall", x + pad, ty, INK, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local px = x + pad + math.max(lw + 10, 80)
		draw.NoTexture()
		for i = 1, pm do
			local cx = px + (i - 1) * 18
			surface.SetDrawColor(INK.r, INK.g, INK.b, 220)
			surface.DrawPoly(HS2_HandPoly(cx - 1, ty - 7, 14, 14, 930 + i + j * 20, 1))
			if i <= pc then
				surface.SetDrawColor(232, 184, 52, 255)
			else
				surface.SetDrawColor(PAPER.r - 30, PAPER.g - 30, PAPER.b - 30, 255)
			end
			surface.DrawPoly(HS2_HandPoly(cx + 1, ty - 5, 10, 10, 940 + i + j * 20, 1))
		end
	end
	surface.SetAlphaMultiplier(1)
end)
