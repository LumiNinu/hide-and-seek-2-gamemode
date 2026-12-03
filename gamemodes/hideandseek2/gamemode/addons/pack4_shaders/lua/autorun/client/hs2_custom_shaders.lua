local root = "addons/pack4_shaders/lua/postprocess/"
local files = file.Find(root .. "merc_*.lua", "LUA")
table.sort(files)

for _, name in ipairs(files) do
	include(root .. name)
end
