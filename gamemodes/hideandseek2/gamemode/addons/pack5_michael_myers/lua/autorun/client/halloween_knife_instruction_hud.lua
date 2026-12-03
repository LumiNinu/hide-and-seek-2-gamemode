local duration = CreateClientConVar("mm_weapon_hint_duration", "5", true, false,
	"Seconds to keep the weapon menu hint after first opening", 0, 15)
local used = cookie.GetString("myers_weapon_menu_used", "0") == "1"
local dismissAt
local function fonts()
	local scale = math.Clamp(ScrH() / 1080, 0.7, 1.6)
	surface.CreateFont("MyersInstructionTitle", {font = "Roboto Condensed", size = math.Round(18 * scale), weight = 700})
	surface.CreateFont("MyersInstructionSmall", {font = "Roboto Condensed", size = math.Round(14 * scale), weight = 400})
end
fonts()
hook.Add("OnScreenSizeChanged", "myers/hud/instruction-fonts", fonts)
hook.Add("myers/arsenal/menu-opened", "myers/hud/weapon-menu-used", function()
	if used then return end
	used = true
	dismissAt = CurTime() + duration:GetFloat()
	cookie.Set("myers_weapon_menu_used", "1")
end)
hook.Add("HUDPaint", "myers/hud/weapon-menu-hint", function()
	if used and (not dismissAt or CurTime() >= dismissAt) then return end
	local player = LocalPlayer()
	local weapon = IsValid(player) and player:GetActiveWeapon()
	if not IsValid(weapon) or weapon:GetClass() ~= "weapon_halloween_knife" or not player:Alive() then return end
	if player:GetNW2Int("HK.Phase", 0) ~= 0 or gui.IsGameUIVisible() then return end
	if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible() then return end
	local scale = math.Clamp(ScrH() / 1080, 0.7, 1.6)
	local binding = GetConVar("halloween_knife_weapon_menu_key")
	local key = string.upper(input.GetKeyName(binding and binding:GetInt() or KEY_R) or "UNBOUND")
	local text = key .. " — CHANGE WEAPON"
	surface.SetFont("MyersInstructionTitle")
	local width = surface.GetTextSize(text) + 72 * scale
	local x, y = ScrW() * 0.025, ScrH() * 0.80
	draw.RoundedBox(4, x, y, width, 40 * scale, Color(14, 12, 12, 215))
	surface.SetDrawColor(170, 35, 28, 255)
	surface.DrawRect(x, y, 3 * scale, 40 * scale)
	-- A blade and handle keep this icon independent of font glyphs and extra textures.
	surface.SetDrawColor(210, 208, 200, 255)
	draw.NoTexture()
	surface.DrawPoly({
		{x = x + 15 * scale, y = y + 27 * scale},
		{x = x + 37 * scale, y = y + 11 * scale},
		{x = x + 31 * scale, y = y + 24 * scale},
	})
	surface.SetDrawColor(105, 98, 91, 255)
	surface.DrawRect(x + 13 * scale, y + 27 * scale, 10 * scale, 4 * scale)
	draw.SimpleText(text, "MyersInstructionTitle", x + 51 * scale, y + 20 * scale,
		Color(232, 229, 220), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end)
