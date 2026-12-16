-- Файлы режима и ранее скачанные аддоны могут быть видны по разным путям LUA.
local relative = "addons/pack4_shaders/lua/postprocess/"
local root = (GM and GM.FolderName or "hideandseek2") .. "/gamemode/" .. relative
local files = file.Find(root .. "merc_*.lua", "LUA") or {}
if #files == 0 then
	root = relative
	files = file.Find(root .. "merc_*.lua", "LUA") or {}
end
table.sort(files)

-- У Indoraptor есть штатный запасной вариант без функций DrawMerc*.
local content = HS2.Content
content.shaders = {}
if #files == 0 then content.shaders.loader = "UNAVAILABLE scripts" end
for _, name in ipairs(files) do
	local effect = string.StripExtension(name)
	local icon = effect == "merc_shadericonmaker"
	local material = icon and "merc_iconshadermaker" or effect
	local vmt = "materials/effects/shaders/" .. material .. ".vmt"
	local vcs = "shaders/fxc/" .. effect .. "_ps20b.vcs"
	if content.FileStatus(vmt) ~= "present" then
		content.shaders[effect] = "UNAVAILABLE " .. vmt
	elseif not icon and content.FileStatus(vcs) ~= "present" then
		content.shaders[effect] = "UNAVAILABLE " .. vcs
	else
		local ok, err = pcall(include, root .. name)
		content.shaders[effect] = ok and "loaded" or ("UNAVAILABLE " .. tostring(err))
	end
end
