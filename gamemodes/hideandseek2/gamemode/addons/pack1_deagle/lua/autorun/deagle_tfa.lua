AddCSLuaFile()

if SERVER then
	game.AddAmmoType({ name = "ammo_udeagle1_tfa" })
end
local overrides = "scripts/vehicles/thanezdeagle.txt"
if file.Exists(overrides, "GAME") and file.Size(overrides, "GAME") ~= 0 then
	sound.AddSoundOverrides(overrides)
end