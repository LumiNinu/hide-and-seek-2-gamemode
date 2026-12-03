if SERVER then
	AddCSLuaFile("whynot_classic/face.lua")
	AddCSLuaFile("whynot_classic/appearance.lua")
	AddCSLuaFile("whynot_classic/blur.lua")
	AddCSLuaFile("whynot_classic/face_stencil.lua")
else
	include("whynot_classic/face.lua")
	include("whynot_classic/appearance.lua")
	include("whynot_classic/blur.lua")
end

