--[[ HS2: интеграция Michael Myers (Pack 5) в режим.
     Аддон — самостоятельный SWEP-киллер (не пилл-пак): игрок держит weapon_halloween_knife,
     все системы (комбо, хватка, казни, Shape, охота) работают от самого оружия.
     Здесь: набор персонажа (выдача ножа в раунде) и раздача контента, которого нет в списках аддона.
     Регистрация папочного SWEP — в hs2_addons.lua (от корня режима; include здесь не дотянется вниз).
     Персонаж: characters.lua killer_michael_myers (noPill = true — костюм-пилл не нужен). ]]

-- набор: нож — единственное оружие киллера в раунде; клавиши 1-6 не листают оружие
local function RegisterMyersKit()
	if not HS2_RegisterKit then return false end
	HS2_RegisterKit("Michael_Myers", {
		team = TEAM_HS_KILLER,
		takeSlots = true,
		OnRound = function(ply)
			ply:StripWeapons()
			ply:Give("weapon_halloween_knife")
			ply:SelectWeapon("weapon_halloween_knife")
			ply:SetNW2Bool("HK.VictimVoices", false)
			ply:SetNW2Bool("HS2_MyersAllowJump", true)
		end,
		OnRoundEnd = function()
			for _, ply in ipairs(player.GetAll()) do
				if IsValid(ply) and ply:HasWeapon("weapon_halloween_knife") then
					ply:StripWeapon("weapon_halloween_knife")
				end
			end
		end,
	})
	return true
end

-- r43: регистрируем сразу, если функция режима уже есть, и обязательно в InitPostEntity.
-- Раньше набор существовал только после InitPostEntity: первый раунд мог пройти без него.
if RegisterMyersKit() then return end
hook.Add("InitPostEntity", "HS2_MyersKit", function()
	RegisterMyersKit()
end)

-- контент, которого нет в resource-списках аддона: шаги собираются по типу поверхности
-- динамически, три звука казней — по событию; модели Shape тоже не перечислены
if SERVER then
	local files = file.Find("sound/halloween/footsteps/*", "GAME")
	for _, f in ipairs(files or {}) do
		resource.AddFile("sound/halloween/footsteps/" .. f)
	end
	local extra = {
		"sound/halloween/executions/fireplace_bodyfall_1.wav",
		"sound/halloween/executions/hatchet_gore_1.wav",
		"sound/halloween/executions/impale_2_grab_throw_1.wav",
		"models/player/halloween_shape/shape_ghost.mdl",
		"models/player/halloween_shape/shape_ghost_hands.mdl",
	}
	for _, f in ipairs(extra) do
		if file.Exists(f, "GAME") then resource.AddFile(f) end
	end
end