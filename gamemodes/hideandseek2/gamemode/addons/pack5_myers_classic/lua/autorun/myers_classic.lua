if SERVER then AddCSLuaFile() end
local name = "Michael Myers - Classic (Halloween)"
local model = "models/player/myers_classic/myers_classic.mdl"
player_manager.AddValidModel(name, model)
player_manager.AddValidHands(name, "models/player/myers_classic/myers_classic_hands.mdl", 0, "00000000")
list.Set("PlayerOptionsModel", name, model)
