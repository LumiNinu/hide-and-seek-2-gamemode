GM = GM or {}
GM.Name = "Hide and Seek 2"
GM.Author = "Custom"
GM.Description = "Hide and Seek 2"
GM.TeamBased = false

TEAM_HS_WAITING = 100
TEAM_HS_SURVIVOR = 101
TEAM_HS_KILLER = 102

HS2 = HS2 or {}
include("hs2_am4_dynabase.lua")
HS2.State = HS2.State or { WAITING = 0, ACTIVE = 1, ENDED = 2 }

-- Track configs historically used content/sound/hs2/... or music/...
-- GMod mounts an addon's sound directory at sound/, not under its name.
-- Both realms use the same search order for playback and downloads.
function HS2.MusicPaths(value)
	if not isstring(value) or value=="" then return {} end
	local name=value:gsub("\\","/"):gsub("^/+","")
	local relative=name:gsub("^content/sound/hs2/",""):gsub("^sound/hs2/",""):gsub("^hs2/","")
	local stem,ext=relative:match("^(.*)%.([%w]+)$")
	local names={relative}
	if not ext or ext:lower()=="mp3" or ext:lower()=="ogg" or ext:lower()=="wav" then
		stem=stem or relative
		for _,suffix in ipairs({".mp3",".ogg",".wav"}) do
			if stem..suffix~=relative then names[#names+1]=stem..suffix end
		end
	end
	local paths,seen={},{}
	local gm="gamemodes/"..engine.ActiveGamemode().."/"
	local function add(path)
		if not seen[path] then seen[path]=true; paths[#paths+1]=path end
	end
	for _,n in ipairs(names) do
		add("sound/hs2/"..n)
		add(gm.."content/sound/hs2/"..n)
		add(gm..n)
	end
	-- Compatibility for nonstandard legacy paths without inventing a
	-- second sound/hs2 prefix for a fully qualified sound path.
	if name:StartWith("sound/") then add(name)
	elseif name:StartWith("content/") then add(gm..name) end
	return paths
end
function HS2.ResolveMusicPath(value)
	for _,path in ipairs(HS2.MusicPaths(value)) do
		if file.Exists(path,"GAME") and file.Size(path,"GAME") ~= 0 then return path end
	end
	return nil
end

function HS2_KillerAbilityBlocked(ply, key)
	if not IsValid(ply) or not ply:IsPlayer() or ply:Team() ~= TEAM_HS_KILLER then return false end
	local now = CurTime()
	if math.max(HS2.RoundLockUntil or 0, GetGlobalFloat("HS2_LockUntil", 0)) > now then return true end
	if key == IN_ATTACK then return false end
	if ply:GetNWFloat("HS2_IntroStunAbilityUntil", 0) > now then return true end
	if ply:GetNWFloat("HS2_NGTetherAbilityUntil", 0) > now then return true end
	if HS2_IsStunned and HS2_IsStunned(ply) then return true end
	return false
end

HS2_CUSTOM = HS2_CUSTOM or { en = {}, ru = {}, pt = {} }

-- Конвары создаются НА ОБЕИХ сторонах: сервер держит значение и реплицирует,
-- клиент имеет локальную копию для чтения в HUD/меню (иначе GetConVar = nil на dedicated).
-- ВСЕ стандартные значения выносливости/спринта — в одном месте.
-- Выносливость тратится, пока зажат Shift (с движением) или скорость не ниже hs2_stamina_drain_kmh (45 км/ч), и
-- (hs2_stamina_proximity) киллер рядом с выжившим (hs2_proximity_radius / hs2_proximity_z); иначе восстанавливается.
-- число шагов каждого задания (сервер и HUD берут отсюда)
HS2_TUNE_TOL = 28 -- «Частота»: допуск (из 1000), общий для сервера и клиента
-- HS2_TASK_STEPS = шагов В ОДНОМ раунде; HS2_TASK_ROUNDS = сколько раундов (нет записи = 1).
-- Полное задание = steps × rounds. Провода: 6 проводов + дёрнуть шнур = 7 шагов на раунд.
HS2_TASK_STEPS = {
	code = 3,   -- ввод 5-значного кода, 3 раза
	calib = 5,  -- «Стрелки»: 5 попаданий за раунд, 3 раунда, скорость растёт
	tune = 3,   -- «Частота»: совместить волну + кнопка «захват сигнала»
	wires = 7,  -- «Провода»: 6 проводов + шнур, 3 раунда
	order = 9,  -- «Цифры по порядку»: 9 плиток 1..9, 2 раунда
	switches = 3, -- «Рубильники»: 3 схемы + кнопка подтверждения каждой
}
HS2_TASK_ROUNDS = {
	calib = 3,
	wires = 3,
	order = 2,
}

HS2_DEFAULTS = {
	hs2_intermission_enabled = "0",
	hs2_intermission_time = "60",
	hs2_intermission_min_players = "2",
	hs2_intermission_count_bots = "1",
	-- Хэллоуин «Тыквенная ночь» (hs2_halloween.lua)
	hs2_halloween = "1", -- r25: главный выключатель ивента (0 — ни тыкв, ни конфет; купленное остаётся)
	hs2_halloween_max = "12", -- тыкв на карте одновременно
	hs2_halloween_interval = "15", -- новая тыква раз в N секунд
	hs2_halloween_life = "120", -- невзятая тыква гаснет через N секунд (0 — никогда)
	hs2_halloween_candy = "1", -- конфет за тыкву
	hs2_halloween_money = "2", -- монет за тыкву
	hs2_halloween_mindist = "500", -- не ближе к живым игрокам (юниты)
	hs2_emotes_enabled = "1",         -- эмоции (колесо на G)
	hs2_emote_lobby = "1",            -- эмоции вне раунда
	hs2_emote_round = "1",            -- эмоции живым выжившим в раунде
	hs2_emote_chase_block = "1",      -- нельзя во время погони
	hs2_emote_damage_cancel = "1",    -- урон отменяет эмоцию
	hs2_emote_max_time = "30",        -- макс. длина танца, сек (0 = пока не отменят)
	hs2_emote_music = "1",            -- музыка у эмоций AM4 (слышат все рядом)
	hs2_am4_workshop = "0",           -- ActMod/AM4 больше не качаются из Workshop (встроены в режим Pack 3)
	hs2_angel_radius = "300",         -- The Angel: радиус блока (юниты) — удар по выжившему ближе этого уходит на ангела
	hs2_angel_block_window = "3",     -- The Angel: сколько секунд после нажатия 1 ангел ловит удар
	hs2_angel_block_cd = "55",       -- The Angel: откат блока ПОСЛЕ использования, сек
	hs2_angel_block_cd_start = "55", -- The Angel: откат блока С НАЧАЛА раунда, сек
	hs2_angel_revive_cd_after = "0", -- The Angel: откат возрождения ПОСЛЕ использования, сек (0 = нет)
	hs2_angel_revive_cd = "120",      -- The Angel: возрождение доступно через столько секунд от начала раунда (раз за раунд)
	hs2_angel_respawn_delay = "2",    -- The Angel: через сколько секунд после блока ангел встаёт на ритуале
	hs2_angel_lms = "0",              -- The Angel: 1 — блок и возрождение работают и в LMS
	hs2_angel_res_volume = "0.15",    -- The Angel: громкость звука возрождения на всю карту (0-1)
	hs2_luck_coin_chance = "50", -- Luck: шанс монетки дать +1 заряд, %
	hs2_luck_coin_cd = "2.0", -- Luck: откат монетки, сек
	hs2_luck_gun_delay = "1.5", -- Luck: задержка выстрела после нажатия 2, сек
	hs2_luck_gun_slow = "0.4", -- Luck: множитель скорости пока целится (0.4 = 40%)
	hs2_luck_gun_range = "1500", -- Luck: дальность пистолета, юниты
	hs2_luck_gun_cd = "55", -- Luck: откат пистолета, сек
	hs2_luck_gun_cost = "3", -- Luck: сколько зарядов удачи стоит пистолет (из 3)
	hs2_luck_stun3_chance = "50", -- Luck: шанс оглушения на 3 сек, %
	hs2_luck_stun5_chance = "40", -- Luck: шанс оглушения на 5 сек, %
	hs2_luck_stun7_chance = "10", -- Luck: шанс оглушения на 7 сек, %
	hs2_luck_hellyea_chance = "50", -- Luck: шанс HELL YEA, %
	hs2_luck_hellyea_time = "2.5", -- Luck: длительность HELL YEA, сек
	hs2_luck_hellyea_kmh_min = "41", -- Luck: HELL YEA мин. скорость, км/ч
	hs2_luck_hellyea_kmh_max = "45", -- Luck: HELL YEA макс. скорость, км/ч
	hs2_luck_hellyea_cd = "55", -- Luck: откат HELL YEA, сек
	hs2_luck_lms = "1", -- Luck: 1 — пистолет и HELL YEA работают в LMS
	hs2_runner_shove_cd = "40", -- Runner: откат отталкивания, сек
	hs2_runner_shove_range = "110", -- Runner: дальность отталкивания, юниты
	hs2_runner_shove_width = "110", -- Runner: ширина зоны отталкивания, юниты
	hs2_runner_shove_height = "72", -- Runner: высота зоны отталкивания, юниты
	hs2_runner_shove_vertical = "72", -- Runner: вертикальный допуск отталкивания, юниты
	hs2_runner_shove_force = "520", -- Runner: сила толчка, юнитов/сек
	hs2_runner_shove_slow_time = "1.5", -- Runner: длительность замедления киллера, сек
	hs2_runner_shove_slow_mult = "0.55", -- Runner: множитель скорости киллера после толчка
	hs2_runner_shove_dot = "0.15", -- Runner: минимальный dot направления тела и цели
	hs2_runner_adrenaline_run_kmh = "47", -- Runner: скорость бега во время адреналина
	hs2_runner_adrenaline_walk_kmh = "24", -- Runner: скорость ходьбы во время адреналина
	hs2_runner_adrenaline_time = "8", -- Runner: длительность адреналина, сек
	hs2_runner_adrenaline_cd = "35", -- Runner: кулдаун адреналина, сек
	hs2_trap_wire_cd = "15", -- Trapper: откат растяжки, сек
	hs2_trap_mine_cd = "20", -- Trapper: откат мины, сек
	hs2_trap_recall_cd = "25", -- Trapper: общий откат после снятия ловушек, сек
	hs2_trap_reach = "100", -- Trapper: дальность установки растяжки, юниты
	hs2_trap_wire_len = "300", -- Trapper: макс. длина растяжки, юниты
	hs2_trap_wire_max = "3", -- Trapper: растяжек одновременно
	hs2_trap_wire_kmh = "33", -- Trapper: скорость киллера после растяжки, км/ч
	hs2_trap_wire_time = "3", -- Trapper: замедление растяжкой, сек
	hs2_trap_mine_max = "2", -- Trapper: мин одновременно
	hs2_trap_mine_radius = "200", -- Trapper: радиус срабатывания мины, юниты
	hs2_trap_mine_blur = "3", -- Trapper: размытие от мины, сек
	hs2_trap_mine_turn = "120", -- Trapper: поворот камеры от мины, градусы
	hs2_trap_boost_chance = "30", -- Trapper: шанс ускорения киллера после мины, %
	hs2_trap_boost_kmh = "40", -- Trapper: скорость рывка киллера, км/ч
	hs2_trap_boost_time = "2", -- Trapper: длительность рывка киллера, сек
	hs2_trap_recall_radius = "350", -- Trapper: радиус хлопка мин при «Перезаряжаюсь!», юниты
	hs2_trap_recall_mul = "0.35", -- Trapper: сила эффекта при снятии (0.35 = 35%)
	hs2_trap_lms = "1", -- Trapper: 1 — новые ловушки ставятся и в LMS
	hs2_trap_aura_time = "8", -- Общий WH-ауру ловушек для выживших, сек
	hs2_trap_aura_cd = "30", -- Откат общего WH-ауру ловушек, сек
	hs2_ng_taser_unlock = "35", -- Night-Guard: шокер доступен через N сек после начала раунда
	hs2_ng_taser_cd = "30", -- Night-Guard: откат шокера после выстрела, сек
	hs2_ng_taser_range = "1300", -- Night-Guard: дальность шокера, юниты
	hs2_ng_taser_aim_time = "30", -- Night-Guard: сколько держится режим прицела, сек
	hs2_ng_taser_cone = "12", -- Night-Guard: конус захвата шокера, градусы
	hs2_ng_taser_stun = "1.5", -- Night-Guard: оглушение шокером 1-й ступени, сек
	hs2_ng_taser_s1 = "2.5", -- Night-Guard: удержание ЛКМ до 1-й ступени, сек
	hs2_ng_taser_s2 = "8", -- Night-Guard: удержание ЛКМ до 2-й ступени, сек
	hs2_ng_taser_s3 = "16", -- Night-Guard: удержание ЛКМ до 3-й ступени, сек
	hs2_ng_taser_stun2 = "1.5", -- Night-Guard: оглушение 2-й ступени, сек (+ размытие до конца провода)
	hs2_ng_taser_stun3 = "1.5", -- Night-Guard: оглушение 3-й ступени, сек
	hs2_ng_taser_blur3 = "2", -- Night-Guard: размытие 3-й ступени, сек
	hs2_ng_taser_walk1 = "14", -- Night-Guard: скорость ходьбы на 1-й ступени шокера
	hs2_ng_taser_walk2 = "12", -- Night-Guard: скорость ходьбы на 2-й ступени шокера
	hs2_ng_taser_walk3 = "10", -- Night-Guard: скорость ходьбы на 3-й ступени шокера
	hs2_ng_taser_cancel_cd = "5", -- Night-Guard: перезарядка отмены шокера
	hs2_ng_tether_time = "6", -- Night-Guard: сколько держит провод после попадания, сек
	hs2_ng_tether_killer_kmh = "4", -- Night-Guard: скорость киллера на проводе, км/ч (базовая)
	hs2_ng_tether_guard_kmh = "7", -- Night-Guard: скорость охранника на проводе, км/ч (базовая)
	hs2_ng_tether_s1_guard_kmh = "14", -- Night-Guard: скорость охранника на проводе, стадия 1, км/ч
	hs2_ng_tether_s1_killer_kmh = "10", -- Night-Guard: скорость киллера на проводе, стадия 1, км/ч
	hs2_ng_tether_s2_guard_kmh = "10", -- Night-Guard: скорость охранника на проводе, стадия 2, км/ч
	hs2_ng_tether_s2_killer_kmh = "7", -- Night-Guard: скорость киллера на проводе, стадия 2, км/ч
	hs2_ng_tether_s3_guard_kmh = "7", -- Night-Guard: скорость охранника на проводе, стадия 3, км/ч
	hs2_ng_tether_s3_killer_kmh = "4", -- Night-Guard: скорость киллера на проводе, стадия 3, км/ч
	hs2_ng_taser_aim_slow = "0.6", -- Night-Guard: множитель своей скорости в режиме прицела
	hs2_ng_cam_count = "5", -- Night-Guard: сколько камер охранник может поставить сам
	hs2_ng_cam_reach = "250", -- Night-Guard: дальность установки камеры, юниты
	hs2_ng_cam_time = "30", -- Night-Guard: запас времени камер, сек (ранний выход сохраняет остаток)
	hs2_ng_cam_cd = "60", -- Night-Guard: перезарядка камер после сеанса, сек
	hs2_ng_cam_uses = "3", -- Night-Guard: запасов времени камер за раунд
	hs2_ng_cam_mark_range = "1800", -- Night-Guard: дальность засветки киллера через камеру, юниты
	hs2_ng_cam_mark_pitch = "55", -- Night-Guard: допуск по вертикали для засветки через камеру, градусы
	hs2_ng_cam_mark_yaw = "88", -- Night-Guard: допуск по горизонтали для засветки через камеру, градусы
	hs2_ng_cam_mark_cone = "12", -- Night-Guard: конус засветки через камеру, градусы
	hs2_ng_cam_mark_hold = "2.5", -- Night-Guard: время удержания цели для засветки, сек
	hs2_reward_mark = "15", -- Награда выжившему за отметку киллера (камера Night-Guard), монет
	hs2_reward_mark_cd = "20", -- Повтор награды за отметку того же киллера не раньше, сек
	hs2_reward_hit = "100", -- Награда за попадание по киллеру (пистолет, шокер, мина, фонарь), монет
	hs2_reward_help = "250", -- Награда за помощь (блок ангела спас, возрождение), монет
	hs2_reward_cap = "666", -- Максимум монет за такие награды на игрока за раунд (0 — без лимита)
	hs2_task_model_size = "48", -- Модели заданий: самая большая сторона не больше стольких юнитов (0 — исходный размер)
	hs2_ng_flash_blind = "3", -- Night-Guard: ослепление фонарём, сек
	hs2_ng_flash_cd = "25", -- Night-Guard: откат фонаря, сек
	hs2_ng_flash_range = "800", -- Night-Guard: дальность фонаря, юниты
	hs2_ng_flash_cone = "25", -- Night-Guard: конус фонаря, градусы
	hs2_ng_lms = "1", -- Night-Guard: 1 — шокер и камеры работают и в LMS
	hs2_tp_allow = "2",               -- 3-е лицо: 0 нельзя, 1 вне раунда, 2 и выжившим в раунде
	hs2_tp_max_dist = "140",          -- макс. дистанция камеры 3-го лица
	hs2_stamina_enabled = "1",		  -- включение системы выносливости
	hs2_stamina_survivor = "100",     -- запас выжившего
	hs2_stamina_killer = "110",       -- запас киллера (и пиллов)
	hs2_sprint_drain = "10",          -- трата выжившего в сек при беге (дроби можно, 0.25..75)
	hs2_sprint_drain_killer = "9.75",  -- трата киллера в сек при беге (0.25..75)
	hs2_stamina_regen = "21",         -- восстановление выжившего в сек
	hs2_stamina_regen_killer = "21",  -- восстановление киллера в сек
	hs2_regen_delay = "0.5",            -- пауза после бега перед восстановлением, сек
	hs2_exhaust_time = "2",           -- r16: отдых после полного расхода (полоска мигает, звук дыхания), сек
	hs2_stamina_drain_kmh = "45",     -- без Shift трата идёт с этой скорости и выше, км/ч
	hs2_stamina_proximity = "1",      -- киллер тратит выносливость только рядом с выжившим
	hs2_stamina_proximity_surv = "0", -- выживший тратит только рядом с киллером
	hs2_proximity_radius = "1400",    -- «рядом»: радиус по горизонтали, юниты
	hs2_proximity_z = "150",          -- «рядом»: макс. разница по высоте, юниты
}

-- Остальные новые настройки (фонарик, голос). Значения по умолчанию — ТОЛЬКО здесь.
HS2_DEFAULTS_GEAR = {
	hs2_flash_enabled = "1",          -- фонарик выживших на F
	hs2_flash_distance = "1100",       -- дальность луча, юниты
	hs2_flash_fov = "55",             -- ширина луча, градусы
	hs2_flash_brightness = "1.5",     -- яркость
	hs2_flash_others_max = "6",       -- сколько чужих фонариков рисуется настоящим светом с тенями (ближайшие/в кадре)
	hs2_flash_fallback = "1",         -- остальные чужие фонари: мягкое пятно света в точке луча (1) или ничего (0)
	hs2_nv_range = "1400",            -- ПНВ киллера: радиус подсветки, юниты
	hs2_door_bust_kmh = "20",         -- двери выбиваются только на скорости от N км/ч
	hs2_exe_boost_chase_kmh = "40",   -- Sonic.EXE: ускорение после ловушки во время погони не выше N км/ч
	hs2_bendy_cards_max = "3",        -- Bendy: максимум картонок одновременно
	hs2_bendy_slow_time = "8",       -- Bendy: сколько секунд картонка держит и замедляет выжившего
	hs2_bendy_card_immune = "8",      -- Bendy: после освобождения выжившего та же ловушка не цепляет N сек
	hs2_bendy_pull_range = "400",     -- Bendy: дальность притягивания, юниты
	hs2_bendy_pull_width = "180",     -- Bendy: ширина фронтального объёма притягивания, юниты
	hs2_bendy_pull_height = "120",    -- Bendy: высота фронтального объёма притягивания, юниты
	hs2_bendy_portal_range = "1500",  -- Bendy Redrawn: дальность установки чернильного порта, юниты (0 = без лимита)
	hs2_eyx_leap_damage = "50",       -- EYX: урон по одной цели за теневой прыжок
	hs2_eyx_leap_radius = "80",       -- EYX: радиус урона во время прыжка, юниты
	hs2_pill_m1_damage = "30",         -- обычный удар пилла; добивание при HP <= урону
	hs2_pill_m1_cd = "1.5",             -- пиллы: перезарядка ЛКМ, сек
	hs2_pill_melee_range = "60",      -- пиллы: глубина зоны удара перед киллером, юниты
	hs2_pill_melee_width = "70",      -- пиллы: ширина зоны удара, юниты
	hs2_pill_melee_height = "100",     -- пиллы: высота зоны удара, юниты
	hs2_pill_cam_collide = "0",       -- камера пилла не заходит в стены
	hs2_camera_motion = "0.7",        -- мягкая динамика камеры при движении
	hs2_oni_exit_root = "1.5",          -- Ао Они: после выхода из облика стоит на месте N сек
	hs2_oni_exit_stun = "0.5",        -- Ао Они: выжившие рядом при выходе оглушены N сек
	hs2_oni_exit_radius = "250",      -- Ао Они: радиус оглушения при выходе, юниты
	hs2_bonnie_rush_kmh = "55",       -- Ignited Bonnie: скорость бега во время Rushdown, км/ч
	hs2_bonnie_rush_time = "2.5",       -- Ignited Bonnie: длительность Rushdown, сек (0 = умение выключено)
	hs2_bonnie_rush_cd = "35",        -- Ignited Bonnie: перезарядка Rushdown, сек
	hs2_chat_cmds = "1",              -- админ-команды в чате через «!»
	hs2_voice_radius = "1500",        -- дальше этого голос не слышен совсем
	hs2_vc_3d_dist = "800",           -- до этой дистанции голос объёмный (3D, слева/справа)
	hs2_vc_far_vol = "0.2",           -- громкость голоса сразу за зоной 3D (дальше плавно до 0 к радиусу)
	hs2_vc_spec_3d = "1",             -- наблюдатели слышат живых в 3D (1) или плоско (0)
	hs2_pill_door_bust = "1",         -- пиллы могут выбивать двери; прочие объекты остаются защищены
	hs2_pill_hull_max_width = "48",   -- максимальная ширина стоячего hull пилла (юниты)
	hs2_pill_hull_max_height = "88",  -- максимальная высота стоячего hull пилла (юниты)
	hs2_ng_cam_nightvision = "1",    -- ночное видение камеры Night-Guard
	hs2_exe_wh_interval = "20",       -- Sonic.EXE: раз в N сек подсвечивает живых выживших
	hs2_exe_wh_time = "3",            -- Sonic.EXE: сколько секунд держится подсветка
	hs2_exe_wh_radius = "10000",       -- Sonic.EXE: радиус подсветки, юниты
	hs2_lms_intro_dim = "0.7",        -- затемнение экрана под плашкой LMS (0..1)
	hs2_lms_intro_dim_time = "1.5",   -- сколько секунд держится затемнение (вход/выход плавные)
	hs2_lms_themes = "1",             -- своё оформление плашки LMS под каждый трек (шрифт, цвет, эффект)
	hs2_voice_panel = "0",            -- старая плашка «кто говорит» справа выключена (свой HUD рисует пользователь)
	hs2_killfeed = "0",               -- стандартный килфид GMod справа сверху (0 = выключен)
	hs2_alive_banner = "1",           -- баннер «в живых» слева под карточкой игрока
	hs2_intro_style = "1",            -- заставка раунда: 1 = под киллера (как в Forsaken), 0 = простая надпись
	hs2_lms_plate_random = "1",       -- случайный вариант арта «Last man standing» на каждый LMS (lms_start_1..6)
	hs2_lms_win_money = "350",        -- монет победителям LMS (последний выживший или киллер)
	hs2_lms_win_malice = "2.5",       -- злобы победителям LMS
	hs2_kill_grace = "25",            -- время вышло, а пилл уже убивает: ждать конца анимации до N сек (0 = выкл)
	hs2_task_mode = "2",              -- задания: 0 = только ручные точки, 1 = ручные + случайные до нужного числа, 2 = только случайные
	hs2_task_count = "10",             -- сколько заданий в раунде (режимы 1 и 2)
	hs2_task_spawn_dist = "1000",     -- задания не ближе стольких юнитов к спавнам выживших и киллеров (0 = без ограничения)
	hs2_addons_fastdl = "1",          -- раздавать контент встроенных аддонов через resource.AddFile (FastDL)
	hs2_addons_workshop_dl = "1",     -- игроки качают контент встроенных аддонов из Workshop при входе (без подписки)
}

do
	local flags = bit.bor(FCVAR_REPLICATED, SERVER and FCVAR_ARCHIVE or 0)
	local D = HS2_DEFAULTS
	local G = HS2_DEFAULTS_GEAR
	-- Хэллоуин: создаём здесь, чтобы конвары уже были при любом обходе HS2_DEFAULTS
	for _, n in ipairs({ "hs2_halloween", "hs2_halloween_max", "hs2_halloween_interval", "hs2_halloween_life",
		"hs2_halloween_candy", "hs2_halloween_money", "hs2_halloween_mindist" }) do
		if D[n] ~= nil and not GetConVar(n) then CreateConVar(n, D[n], flags, "HS2 Halloween setting (see hs2_halloween.lua)") end
	end

	CreateConVar("hs2_round_time", "605", flags, "Round time in seconds")
	CreateConVar("hs2_intermission_enabled", D.hs2_intermission_enabled, flags, "Automatically start rounds after lobby countdown", 0, 1)
	CreateConVar("hs2_intermission_time", D.hs2_intermission_time, flags, "Lobby countdown seconds", 0, 600)
	CreateConVar("hs2_intermission_min_players", D.hs2_intermission_min_players, flags, "Minimum eligible players for automatic start", 2, 128)
	CreateConVar("hs2_intermission_count_bots", D.hs2_intermission_count_bots, flags, "Include bots in automatic start threshold", 0, 1)
	CreateConVar("hs2_stamina_survivor", D.hs2_stamina_survivor, flags, "Survivor max stamina")
	CreateConVar("hs2_stamina_killer", D.hs2_stamina_killer, flags, "Killer max stamina")
	CreateConVar("hs2_sprint_drain", D.hs2_sprint_drain, flags, "Survivor stamina drain per second while sprinting (0.25-75)", 0.25, 75)
	CreateConVar("hs2_stamina_regen", D.hs2_stamina_regen, flags, "Stamina regen per second while not sprinting")
	CreateConVar("hs2_regen_delay", D.hs2_regen_delay, flags, "Seconds after sprint before regen starts")
	CreateConVar("hs2_exhaust_time", D.hs2_exhaust_time, flags, "Seconds of exhaustion after stamina hits 0 (no regen, bar blinks)", 0, 10)
	CreateConVar("hs2_exhaust_slow", "0.6", flags, "Speed multiplier when stamina is empty")
	CreateConVar("hs2_exhaust_stop", "1", flags, "Fully stop killer at 0 stamina (1) or slow (0)")
	CreateConVar("hs2_stamina_enabled", D.hs2_stamina_enabled, flags, "Enable stamina system")
	CreateConVar("hs2_killer_model", "models/props_c17/doll01.mdl", flags, "Killer placeholder model")
	CreateConVar("hs2_lms_enabled", "1", flags, "Enable Last Man Standing")
	-- r34: подсветка в LMS (в т.ч. Double Trouble) — период и длительности одним местом
	CreateConVar("hs2_lms_wh_interval", "10", flags, "LMS: seconds between highlight pulses")
	CreateConVar("hs2_lms_wh_pulse_killer", "5", flags, "LMS: pulse duration for killers")
	CreateConVar("hs2_lms_wh_pulse_surv", "3", flags, "LMS: pulse duration for the survivor")
	CreateConVar("hs2_lms_music_volume", "0.8", flags, "Default LMS music volume")
	CreateConVar("hs2_lms_default_duration", "100", flags, "LMS duration in seconds", 20, 600)
	CreateConVar("hs2_lms_use_track_duration", "0", flags, "Use the server-declared track duration for LMS", 0, 1)
	CreateConVar("hs2_lms_show_lyrics", "1", flags, "Show lyrics")
	CreateConVar("hs2_lms_visual_effects", "1", flags, "Show visual effects")
	CreateConVar("hs2_lms_mode", "1", flags, "LMS track pick: 1 = character priority, 0 = random")
	CreateConVar("hs2_chase_enabled", "1", flags, "Enable chase music system")
	CreateConVar("hs2_chase_hysteresis", "300", flags, "Extra distance chase holds after entering radius1 (anti-flicker)")
	CreateConVar("hs2_chase_ambient", "1", flags, "Enable map ambient music")
	CreateConVar("hs2_chase_layers_killer", "0", flags, "Killer hears chase layers (0 = killer silent on layers)")
	CreateConVar("hs2_double_trouble_enabled", "1", flags, "Enable auto double killer")
	CreateConVar("hs2_double_trouble_min_players", "6", flags, "Players needed for double killer")
	CreateConVar("hs2_double_trouble_force", "0", flags, "Always 2 killers (needs at least 3 players)", 0, 1)
	CreateConVar("hs2_end_partial", "1", flags, "Time up with too few survivors alive = partial victory (both sides get the partial reward)", 0, 1)
	CreateConVar("hs2_end_win_survivors", "2", flags, "Survivors that must be alive at time up for a full survivor win", 1, 32)
	CreateConVar("hs2_reward_win_money", "50", flags, "Coins for the winning side (+50 XP)", 0, 100000)
	CreateConVar("hs2_reward_partial_money", "25", flags, "Coins for both sides on a partial victory (+25 XP)", 0, 100000)
	CreateConVar("hs2_reward_lose_money", "15", flags, "Consolation coins for the losing side", 0, 100000)
	CreateConVar("hs2_spawnmenu_in_round", "0", flags, "Allow non-admins spawn menu during round")
	CreateConVar("hs2_voice_radius", G.hs2_voice_radius, flags, "Max distance at which voice is heard at all")
	CreateConVar("hs2_vc_3d_dist", G.hs2_vc_3d_dist, flags, "Voice is positional 3D up to this distance, then flat with smooth fade")
	CreateConVar("hs2_vc_far_vol", G.hs2_vc_far_vol, flags, "Voice volume right after the 3D zone (fades to 0 at hs2_voice_radius)")
	CreateConVar("hs2_vc_spec_3d", G.hs2_vc_spec_3d, flags, "Spectators hear living players in 3D (1) or flat (0)")
	CreateConVar("hs2_stamina_drain_kmh", D.hs2_stamina_drain_kmh, flags, "Stamina drains while Shift is held or horizontal speed is at/above this (km/h)", 0, 200)
	CreateConVar("hs2_stamina_proximity", D.hs2_stamina_proximity, flags, "Killer stamina drains only near a survivor", 0, 1)
	CreateConVar("hs2_stamina_proximity_surv", D.hs2_stamina_proximity_surv, flags, "Survivor stamina drains only near the killer", 0, 1)
	CreateConVar("hs2_proximity_radius", D.hs2_proximity_radius, flags, "Stamina proximity: horizontal radius (units)", 50, 10000)
	CreateConVar("hs2_proximity_z", D.hs2_proximity_z, flags, "Stamina proximity: max height difference (units)", 10, 5000)
	CreateConVar("hs2_flash_enabled", G.hs2_flash_enabled, flags, "Survivor flashlight on F")
	CreateConVar("hs2_flash_distance", G.hs2_flash_distance, flags, "Flashlight beam distance (units)")
	CreateConVar("hs2_flash_fov", G.hs2_flash_fov, flags, "Flashlight beam width (degrees)")
	CreateConVar("hs2_flash_brightness", G.hs2_flash_brightness, flags, "Flashlight brightness")
	CreateConVar("hs2_flash_others_max", G.hs2_flash_others_max, flags, "Max other players' flashlights rendered as shadowed lights (nearest / in view)", 0, 7)
	CreateConVar("hs2_eyx_leap_damage", G.hs2_eyx_leap_damage, flags, "EYX leap damage per target", 1, 100)
	CreateConVar("hs2_pill_m1_damage",G.hs2_pill_m1_damage,flags,"Pill M1 damage and lethal finisher threshold",1,200)
	-- остальные настройки HS2_DEFAULTS_GEAR без особого описания: одной строкой
	for _, n in ipairs({ "hs2_flash_fallback", "hs2_nv_range", "hs2_door_bust_kmh", "hs2_exe_boost_chase_kmh",
		"hs2_bendy_cards_max", "hs2_bendy_slow_time", "hs2_bendy_card_immune", "hs2_bendy_pull_range", "hs2_bendy_pull_width", "hs2_bendy_pull_height", "hs2_bendy_portal_range", "hs2_eyx_leap_radius",
		"hs2_pill_m1_cd", "hs2_pill_melee_range", "hs2_pill_melee_width", "hs2_pill_melee_height",
		"hs2_pill_cam_collide", "hs2_oni_exit_root", "hs2_oni_exit_stun", "hs2_oni_exit_radius",
		"hs2_bonnie_rush_kmh", "hs2_bonnie_rush_time", "hs2_bonnie_rush_cd", "hs2_chat_cmds" }) do
		CreateConVar(n, G[n], flags, "HS2 setting (see shared.lua HS2_DEFAULTS_GEAR)")
	end
	CreateConVar("hs2_pill_door_bust", G.hs2_pill_door_bust, flags, "Allow killer pills to bust doors (props and NPCs remain protected)")
	CreateConVar("hs2_ng_cam_nightvision", G.hs2_ng_cam_nightvision, flags, "Enable Night-Guard camera night vision", 0, 1)
	CreateConVar("hs2_task_spawn_dist", G.hs2_task_spawn_dist, flags, "Tasks: min distance (units) from survivor/killer spawns (0 = off)", 0, 5000)
	CreateConVar("hs2_exe_wh_interval", G.hs2_exe_wh_interval, flags, "Sonic.EXE highlights living survivors every N seconds")
	CreateConVar("hs2_exe_wh_time", G.hs2_exe_wh_time, flags, "Sonic.EXE highlight duration (seconds)")
	CreateConVar("hs2_exe_wh_radius", G.hs2_exe_wh_radius, flags, "Legacy Sonic.EXE radius (retained for saved configs; global WH no longer uses a radius)")
	CreateConVar("hs2_lms_intro_dim", G.hs2_lms_intro_dim, flags, "Screen darkening under the LMS start plate (0-1)")
	CreateConVar("hs2_lms_intro_dim_time", G.hs2_lms_intro_dim_time, flags, "Seconds the LMS start darkening lasts")
	CreateConVar("hs2_lms_intro_time", "3.2", flags, "LMS start plate duration, s", 1.2, 8)
	CreateConVar("hs2_lms_plate_scale", "0.78", flags, "LMS start plate scale", 0.5, 1)
	CreateConVar("hs2_lms_themes", G.hs2_lms_themes, flags, "Per-track LMS plate styling (font, colours, effect)")
	CreateConVar("hs2_voice_panel", G.hs2_voice_panel, flags, "Show HS2 voice panel (who is talking) on the right", 0, 1)
	CreateConVar("hs2_killfeed", G.hs2_killfeed, flags, "Show default GMod killfeed (top right)", 0, 1)
	CreateConVar("hs2_alive_banner", G.hs2_alive_banner, flags, "Show alive survivors banner on the left", 0, 1)
	CreateConVar("hs2_intro_style", G.hs2_intro_style, flags, "Round intro: 1 = per-killer cinematic, 0 = simple text", 0, 1)
	CreateConVar("hs2_lms_plate_random", G.hs2_lms_plate_random, flags, "Random Last man standing art variant on each LMS start (server picks, everyone sees the same)", 0, 1)
	CreateConVar("hs2_lms_win_money", G.hs2_lms_win_money, flags, "Coins for the LMS winners", 0, 100000)
	CreateConVar("hs2_lms_win_malice", G.hs2_lms_win_malice, flags, "Malice for the LMS winners", 0, 1000)
	CreateConVar("hs2_kill_grace", G.hs2_kill_grace, flags, "If time runs out during a pill kill animation, wait up to N seconds for it (0 = off)", 0, 60)
	CreateConVar("hs2_task_mode", G.hs2_task_mode, flags, "Tasks: 0 = manual points only, 1 = manual + random fill, 2 = random only", 0, 2)
	CreateConVar("hs2_task_count", G.hs2_task_count, flags, "Tasks per round in modes 1 and 2", 1, 20)
	CreateConVar("hs2_addons_fastdl", G.hs2_addons_fastdl, flags, "resource.AddFile the content of embedded Workshop addons (FastDL)")
	CreateConVar("hs2_addons_workshop_dl", G.hs2_addons_workshop_dl, flags, "resource.AddWorkshop the embedded addons (clients download without subscribing)")
	CreateConVar("hs2_vc_enable", "1", flags, "1 = proximity voice, 0 = global voice")
	CreateConVar("hs2_vc_radio", "0", flags, "1 = radio click at the start and end of every voice transmission", 0, 1)
	CreateConVar("hs2_vc_team_radio", "1", flags, "1 = team radio key (hs2_key_radio): only your team hears you, with static", 0, 1)
	CreateConVar("hs2_vc_mute", "0.35", flags, "Volume multiplier when speaker is behind a wall (0-1)")
	CreateConVar("hs2_vc_water", "0.5", flags, "Volume multiplier when speaker is underwater (0-1)")
	CreateConVar("hs2_killer_speed_kmh", "38.5", flags, "Killer run speed in km/h for every killer and pill (38.5 = 421 u/s)")
	CreateConVar("hs2_killer_boost_kmh", "50", flags, "Speed-ability speed in km/h")
	CreateConVar("hs2_killer_boost_time", "2.5", flags, "Speed-ability duration in seconds")
	CreateConVar("hs2_door_bust", "1", flags, "Enable door busting")
	CreateConVar("hs2_door_bust_glass", "1", flags, "Enable busting glass/windows")
	CreateConVar("hs2_sv_walk_kmh", "14", flags, "Survivor walk km/h")
	CreateConVar("hs2_sv_run_kmh", "37", flags, "Survivor sprint km/h")
	CreateConVar("hs2_myers_pursuit_kmh", "34", flags, "Michael Myers pursuit speed; his locomotion animation keeps its own readable cadence", 10, 60)
	CreateConVar("hs2_sv_crouch_kmh", "5", flags, "Survivor crouch km/h")
	CreateConVar("hs2_sv_crouchrun_kmh", "7", flags, "Survivor crouch+sprint km/h")
	CreateConVar("hs2_kl_walk_kmh", "7", flags, "Killer walk km/h (every killer and pill)")
	CreateConVar("hs2_kl_crouch_kmh", "5", flags, "Killer crouch km/h")
	CreateConVar("hs2_kl_crouchrun_kmh", "12", flags, "Killer crouch+sprint km/h")
	CreateConVar("hs2_pill_crouch_kmh", "0", flags, "Pill crouch km/h override (0 = role default)", 0, 40)
	CreateConVar("hs2_pill_crouchrun_kmh", "0", flags, "Pill crouch+sprint km/h override (0 = role default)", 0, 60)
	CreateConVar("hs2_kl_crawlrun_mult", "1", flags, "Killer wall-climb sprint multiplier (RMB+SHIFT)", 1, 3)
	CreateConVar("hs2_pill_hull_max_width", G.hs2_pill_hull_max_width, flags, "Maximum standing player hull width for costume pills", 32, 96)
	CreateConVar("hs2_pill_hull_max_height", G.hs2_pill_hull_max_height, flags, "Maximum standing player hull height for costume pills", 72, 128)
	CreateConVar("hs2_move_ground_accel", "2300", flags, "Ground acceleration/braking toward the wanted speed, units/s^2 (crisp start, stop, turn; 0 = engine default)", 0, 20000)
	CreateConVar("hs2_camera_motion", G.hs2_camera_motion, flags, "Camera movement intensity while moving; 0 disables it", 0, 1.5)
	CreateConVar("hs2_move_slide_decel", "900", flags, "Ground slow-down to a lower speed (crouch, Shift released), units/s^2: no instant speed drop", 50, 5000)
	CreateConVar("hs2_move_air_cap", "1", flags, "Air strafing can not raise speed above run speed x this (jumps never lose speed)", 1, 3)
	CreateConVar("hs2_move_jump_cooldown", "0.12", flags, "Minimum delay between jumps, seconds (reduces bunny hopping)", 0, 1)
	CreateConVar("hs2_chase_radius1", "1300", flags, "Chase phase1 radius (far)")
	CreateConVar("hs2_chase_radius2", "1000", flags, "Chase phase2 radius (closer)")
	CreateConVar("hs2_chase_radius3", "850", flags, "Chase phase3 radius (quite close)")
	CreateConVar("hs2_chase_radius4", "600", flags, "Chase phase4 radius (chase theme)")
	CreateConVar("hs2_chase_decay", "3", flags, "Seconds chase music persists after loss")
	CreateConVar("hs2_chase_wall_hold", "6", flags, "Seconds chase theme persists after LOS loss")
	CreateConVar("hs2_chase_z", "160", flags, "Chase: vertical audibility, max height difference (units) to the killer")
	CreateConVar("hs2_task_hold", "0.5", flags, "Seconds to establish a task terminal link", 0.1, 0.5)
	CreateConVar("hs2_task_time", "30", flags, "Seconds removed when survivor completes task")
	CreateConVar("hs2_task_money", "100", flags, "Money reward per task")
	CreateConVar("hs2_task_malice", "0.5", flags, "Malice reward per task")
	CreateConVar("hs2_tasks_enabled", "1", flags, "Enable task points")
	CreateConVar("hs2_task_type_order", "1", flags, "Task type 'numbers in order' can appear on random/untyped points", 0, 1)
	CreateConVar("hs2_task_type_switches", "1", flags, "Task type 'switches' can appear on random/untyped points", 0, 1)
	CreateConVar("hs2_kill_time", "30", flags, "Seconds added when killer kills")
	CreateConVar("hs2_sprint_drain_killer", D.hs2_sprint_drain_killer, flags, "Killer stamina drain per second while sprinting near a survivor (0.25-75)", 0.25, 75)
	CreateConVar("hs2_stamina_regen_killer", D.hs2_stamina_regen_killer, flags, "Killer stamina regen per second")
	CreateConVar("hs2_door_sound_radius", "900", flags, "Door bust sound radius in units")
	CreateConVar("hs2_unstick_enabled", "1", flags, "Allow Ctrl unstuck when stuck in wall")
	CreateConVar("hs2_round_intro_time", "4.5", flags, "Round intro cutscene seconds (players locked)")
	CreateConVar("hs2_pill_jump_power", "200", flags, "Pill jump impulse for killer pills (same as survivors, units/sec)")
	CreateConVar("hs2_pill_climb", "1", flags, "Wall climb on RMB for listed pills")
	CreateConVar("hs2_pill_climb_speed", "120", flags, "Wall climb speed (units/sec)")
	CreateConVar("hs2_pill_min_height", "84", flags, "Pill models shorter than this (units) are scaled up, max x4 (0 = off; intentionally tiny forms like the Ao Oni disguise are kept)", 0, 200)
	CreateConVar("hs2_pill_scale_mult", "1.25", flags, "Extra size multiplier for every killer pill model (1 = as is)", 0.5, 2.5)
	CreateConVar("hs2_emotes_enabled", D.hs2_emotes_enabled, flags, "Emotes (wheel on G)")
	CreateConVar("hs2_emote_lobby", D.hs2_emote_lobby, flags, "Emotes outside a round")
	CreateConVar("hs2_emote_round", D.hs2_emote_round, flags, "Emotes for alive survivors in a round")
	CreateConVar("hs2_emote_chase_block", D.hs2_emote_chase_block, flags, "No emotes while chased")
	CreateConVar("hs2_emote_damage_cancel", D.hs2_emote_damage_cancel, flags, "Damage cancels an emote")
	CreateConVar("hs2_emote_max_time", D.hs2_emote_max_time, flags, "Max looped emote length, s (0 = until cancelled)", 0, 600)
	CreateConVar("hs2_emote_music", D.hs2_emote_music, flags, "Music for AM4 emotes")
	CreateConVar("hs2_am4_workshop", D.hs2_am4_workshop, flags, "Clients download ActMod, Base Anim-AM4 and the emote pack from Workshop")
	CreateConVar("hs2_angel_radius", D.hs2_angel_radius, flags, "The Angel: block radius (units)", 50, 600)
	CreateConVar("hs2_angel_block_window", D.hs2_angel_block_window, flags, "The Angel: block window after pressing 1, s", 1, 30)
	CreateConVar("hs2_angel_block_cd", D.hs2_angel_block_cd, flags, "The Angel: block cooldown after use, s", 0, 900)
	CreateConVar("hs2_angel_block_cd_start", D.hs2_angel_block_cd_start, flags, "The Angel: block cooldown from round start, s", 0, 900)
	CreateConVar("hs2_angel_revive_cd_after", D.hs2_angel_revive_cd_after, flags, "The Angel: revive cooldown after use, s", 0, 1800)
	CreateConVar("hs2_angel_revive_cd", D.hs2_angel_revive_cd, flags, "The Angel: revive unlocks this many seconds after round start (once per round)", 0, 1800)
	CreateConVar("hs2_angel_respawn_delay", D.hs2_angel_respawn_delay, flags, "The Angel: seconds before respawning on the ritual after a block", 0, 10)
	CreateConVar("hs2_angel_lms", D.hs2_angel_lms, flags, "The Angel: block and revive also work during LMS")
	CreateConVar("hs2_angel_res_volume", D.hs2_angel_res_volume, flags, "The Angel: map-wide resurrection sound volume (0-1)", 0, 1)
	CreateConVar("hs2_luck_coin_chance", D.hs2_luck_coin_chance, flags, "Luck: coin flip win chance, %", 0, 100)
	CreateConVar("hs2_luck_coin_cd", D.hs2_luck_coin_cd, flags, "Luck: coin flip cooldown, s", 0, 120)
	CreateConVar("hs2_luck_gun_delay", D.hs2_luck_gun_delay, flags, "Luck: gun fire delay, s", 0.1, 5)
	CreateConVar("hs2_luck_gun_slow", D.hs2_luck_gun_slow, flags, "Luck: speed multiplier while aiming", 0.05, 1)
	CreateConVar("hs2_luck_gun_range", D.hs2_luck_gun_range, flags, "Luck: gun range, units", 200, 5000)
	CreateConVar("hs2_luck_gun_cd", D.hs2_luck_gun_cd, flags, "Luck: gun cooldown, s", 0, 120)
	CreateConVar("hs2_luck_gun_cost", D.hs2_luck_gun_cost, flags, "Luck: gun cost in luck charges (of 3)", 1, 3)
	CreateConVar("hs2_luck_stun3_chance", D.hs2_luck_stun3_chance, flags, "Luck: 3 s stun chance, %", 0, 100)
	CreateConVar("hs2_luck_stun5_chance", D.hs2_luck_stun5_chance, flags, "Luck: 5 s stun chance, %", 0, 100)
	CreateConVar("hs2_luck_stun7_chance", D.hs2_luck_stun7_chance, flags, "Luck: 7 s stun chance, %", 0, 100)
	CreateConVar("hs2_luck_hellyea_chance", D.hs2_luck_hellyea_chance, flags, "Luck: HELL YEA chance, %", 0, 100)
	CreateConVar("hs2_luck_hellyea_time", D.hs2_luck_hellyea_time, flags, "Luck: HELL YEA duration, s", 0.5, 10)
	CreateConVar("hs2_luck_hellyea_kmh_min", D.hs2_luck_hellyea_kmh_min, flags, "Luck: HELL YEA min speed, km/h", 10, 80)
	CreateConVar("hs2_luck_hellyea_kmh_max", D.hs2_luck_hellyea_kmh_max, flags, "Luck: HELL YEA max speed, km/h", 10, 80)
	CreateConVar("hs2_luck_hellyea_cd", D.hs2_luck_hellyea_cd, flags, "Luck: HELL YEA cooldown, s", 0, 120)
	CreateConVar("hs2_luck_lms", D.hs2_luck_lms, flags, "Luck: gun and HELL YEA also work during LMS")
	CreateConVar("hs2_runner_shove_cd", D.hs2_runner_shove_cd, flags, "Runner: shove cooldown, s", 0, 120)
	CreateConVar("hs2_runner_shove_range", D.hs2_runner_shove_range, flags, "Runner: shove range, units", 30, 300)
	CreateConVar("hs2_runner_shove_width", D.hs2_runner_shove_width, flags, "Runner: shove width, units", 20, 300)
	CreateConVar("hs2_runner_shove_height", D.hs2_runner_shove_height, flags, "Runner: shove height, units", 20, 300)
	CreateConVar("hs2_runner_shove_vertical", D.hs2_runner_shove_vertical, flags, "Runner: shove vertical tolerance, units", 0, 300)
	CreateConVar("hs2_runner_shove_force", D.hs2_runner_shove_force, flags, "Runner: shove force, units/sec", 100, 1500)
	CreateConVar("hs2_runner_shove_slow_time", D.hs2_runner_shove_slow_time, flags, "Runner: killer slow duration after shove, s", 0, 10)
	CreateConVar("hs2_runner_shove_slow_mult", D.hs2_runner_shove_slow_mult, flags, "Runner: killer speed multiplier after shove", 0.1, 1)
	CreateConVar("hs2_runner_shove_dot", D.hs2_runner_shove_dot, flags, "Runner: minimum body-direction dot for shove target", -1, 1)
	CreateConVar("hs2_runner_adrenaline_run_kmh", D.hs2_runner_adrenaline_run_kmh, flags, "Runner: adrenaline sprint speed, km/h", 10, 80)
	CreateConVar("hs2_runner_adrenaline_walk_kmh", D.hs2_runner_adrenaline_walk_kmh, flags, "Runner: adrenaline walk speed, km/h", 0, 80)
	CreateConVar("hs2_runner_adrenaline_time", D.hs2_runner_adrenaline_time, flags, "Runner: adrenaline duration, s", 0.5, 30)
	CreateConVar("hs2_runner_adrenaline_cd", D.hs2_runner_adrenaline_cd, flags, "Runner: adrenaline cooldown, s", 0, 180)
	CreateConVar("hs2_trap_wire_cd", D.hs2_trap_wire_cd, flags, "Trapper: tripwire cooldown, s", 0, 120)
	CreateConVar("hs2_trap_mine_cd", D.hs2_trap_mine_cd, flags, "Trapper: mine cooldown, s", 0, 120)
	CreateConVar("hs2_trap_recall_cd", D.hs2_trap_recall_cd, flags, "Trapper: shared cooldown after recall, s", 0, 180)
	CreateConVar("hs2_trap_reach", D.hs2_trap_reach, flags, "Trapper: wire placement reach, units", 50, 600)
	CreateConVar("hs2_trap_wire_len", D.hs2_trap_wire_len, flags, "Trapper: max wire length, units", 50, 1500)
	CreateConVar("hs2_trap_wire_max", D.hs2_trap_wire_max, flags, "Trapper: max wires at once", 1, 10)
	CreateConVar("hs2_trap_wire_kmh", D.hs2_trap_wire_kmh, flags, "Trapper: killer speed cap after a wire, km/h", 5, 60)
	CreateConVar("hs2_trap_wire_time", D.hs2_trap_wire_time, flags, "Trapper: wire slow duration, s", 0.5, 15)
	CreateConVar("hs2_trap_mine_max", D.hs2_trap_mine_max, flags, "Trapper: max mines at once", 1, 6)
	CreateConVar("hs2_trap_mine_radius", D.hs2_trap_mine_radius, flags, "Trapper: mine trigger radius, units", 50, 500)
	CreateConVar("hs2_trap_mine_blur", D.hs2_trap_mine_blur, flags, "Trapper: mine blur duration, s", 0.5, 10)
	CreateConVar("hs2_trap_mine_turn", D.hs2_trap_mine_turn, flags, "Trapper: mine view turn, degrees", 0, 360)
	CreateConVar("hs2_trap_boost_chance", D.hs2_trap_boost_chance, flags, "Trapper: killer boost chance after a mine, %", 0, 100)
	CreateConVar("hs2_trap_boost_kmh", D.hs2_trap_boost_kmh, flags, "Trapper: killer boost speed, km/h", 10, 80)
	CreateConVar("hs2_trap_boost_time", D.hs2_trap_boost_time, flags, "Trapper: killer boost duration, s", 0.5, 10)
	CreateConVar("hs2_trap_recall_radius", D.hs2_trap_recall_radius, flags, "Trapper: recall pop radius, units", 50, 800)
	CreateConVar("hs2_trap_recall_mul", D.hs2_trap_recall_mul, flags, "Trapper: recall effect multiplier", 0, 1)
	CreateConVar("hs2_trap_lms", D.hs2_trap_lms, flags, "Trapper: new traps can be placed during LMS")
	CreateConVar("hs2_trap_aura_time", D.hs2_trap_aura_time, flags, "Survivor trap wallhack aura duration, s", 1, 30)
	CreateConVar("hs2_trap_aura_cd", D.hs2_trap_aura_cd, flags, "Survivor trap wallhack aura cooldown, s", 0, 120)
	CreateConVar("hs2_ng_taser_unlock", D.hs2_ng_taser_unlock, flags, "Night-Guard: taser unlocks N s after round start", 0, 300)
	CreateConVar("hs2_ng_taser_cd", D.hs2_ng_taser_cd, flags, "Night-Guard: taser cooldown after a shot, s", 0, 300)
	CreateConVar("hs2_ng_taser_range", D.hs2_ng_taser_range, flags, "Night-Guard: taser range, units", 100, 3000)
	CreateConVar("hs2_ng_taser_aim_time", D.hs2_ng_taser_aim_time, flags, "Night-Guard: aim mode duration, s", 1, 60)
	CreateConVar("hs2_ng_taser_cone", D.hs2_ng_taser_cone, flags, "Night-Guard: taser lock-on cone, degrees", 1, 30)
	CreateConVar("hs2_ng_taser_stun", D.hs2_ng_taser_stun, flags, "Night-Guard: taser stage 1 stun, s", 0, 10)
	CreateConVar("hs2_ng_taser_s1", D.hs2_ng_taser_s1, flags, "Night-Guard: LMB hold for stage 1, s", 0.05, 60)
	CreateConVar("hs2_ng_taser_s2", D.hs2_ng_taser_s2, flags, "Night-Guard: LMB hold for stage 2, s", 0.2, 60)
	CreateConVar("hs2_ng_taser_s3", D.hs2_ng_taser_s3, flags, "Night-Guard: LMB hold for stage 3, s", 0.3, 60)
	CreateConVar("hs2_ng_taser_stun2", D.hs2_ng_taser_stun2, flags, "Night-Guard: stage 2 stun, s", 0, 15)
	CreateConVar("hs2_ng_taser_stun3", D.hs2_ng_taser_stun3, flags, "Night-Guard: stage 3 stun, s", 0, 15)
	CreateConVar("hs2_ng_taser_blur3", D.hs2_ng_taser_blur3, flags, "Night-Guard: stage 3 blur, s", 0, 10)
	CreateConVar("hs2_ng_tether_time", D.hs2_ng_tether_time, flags, "Night-Guard: tether duration after a hit, s", 1, 30)
	CreateConVar("hs2_ng_tether_killer_kmh", D.hs2_ng_tether_killer_kmh, flags, "Night-Guard: killer speed cap while tethered, km/h", 1, 40)
	CreateConVar("hs2_ng_tether_guard_kmh", D.hs2_ng_tether_guard_kmh, flags, "Night-Guard: guard speed cap while tethered, km/h", 2, 40)
	CreateConVar("hs2_ng_taser_aim_slow", D.hs2_ng_taser_aim_slow, flags, "Night-Guard: own speed multiplier while aiming", 0.05, 1)
	CreateConVar("hs2_ng_cam_count", D.hs2_ng_cam_count, flags, "Night-Guard: max cameras the guard can place", 1, 8)
	CreateConVar("hs2_ng_cam_reach", D.hs2_ng_cam_reach, flags, "Night-Guard: camera placement reach, units", 50, 800)
	CreateConVar("hs2_ng_cam_time", D.hs2_ng_cam_time, flags, "Night-Guard: camera session length, s", 3, 60)
	CreateConVar("hs2_ng_cam_cd", D.hs2_ng_cam_cd, flags, "Night-Guard: camera recharge after a session, s", 0, 600)
	CreateConVar("hs2_ng_cam_uses", D.hs2_ng_cam_uses, flags, "Night-Guard: camera sessions per round", 1, 10)
	CreateConVar("hs2_ng_cam_mark_range", D.hs2_ng_cam_mark_range, flags, "Night-Guard: camera mark scan range, units", 200, 5000)
	CreateConVar("hs2_ng_cam_mark_pitch", D.hs2_ng_cam_mark_pitch, flags, "Night-Guard: camera mark pitch tolerance, degrees", 10, 90)
	CreateConVar("hs2_ng_cam_mark_yaw", D.hs2_ng_cam_mark_yaw, flags, "Night-Guard: camera mark yaw tolerance, degrees", 10, 180)
	CreateConVar("hs2_ng_cam_mark_cone", D.hs2_ng_cam_mark_cone, flags, "Night-Guard: camera mark cone, degrees", 1, 30)
	CreateConVar("hs2_ng_cam_mark_hold", D.hs2_ng_cam_mark_hold, flags, "Night-Guard: camera mark hold time, s", 0.5, 15)
	CreateConVar("hs2_reward_mark", D.hs2_reward_mark, flags, "Survivor reward for marking a killer (Night-Guard camera), money", 0, 500)
	CreateConVar("hs2_reward_mark_cd", D.hs2_reward_mark_cd, flags, "Min seconds before marking the same killer pays again", 0, 300)
	CreateConVar("hs2_reward_hit", D.hs2_reward_hit, flags, "Survivor reward for hitting a killer (gun, taser, mine, flashlight), money", 0, 500)
	CreateConVar("hs2_reward_help", D.hs2_reward_help, flags, "Survivor reward for helping (Angel block save, revive), money", 0, 500)
	CreateConVar("hs2_reward_cap", D.hs2_reward_cap, flags, "Per-player per-round cap for these rewards (0 = no cap)", 0, 5000)
	CreateConVar("hs2_task_model_size", D.hs2_task_model_size, flags, "Task models are scaled down so their largest side fits this many units (0 = original size)", 0, 160)
	CreateConVar("hs2_ng_flash_blind", D.hs2_ng_flash_blind, flags, "Night-Guard: flashlight blind, s", 0.5, 10)
	CreateConVar("hs2_ng_flash_cd", D.hs2_ng_flash_cd, flags, "Night-Guard: flashlight cooldown, s", 0, 300)
	CreateConVar("hs2_ng_flash_range", D.hs2_ng_flash_range, flags, "Night-Guard: flashlight range, units", 100, 2000)
	CreateConVar("hs2_ng_flash_cone", D.hs2_ng_flash_cone, flags, "Night-Guard: flashlight cone, degrees", 5, 60)
	CreateConVar("hs2_ng_lms", D.hs2_ng_lms, flags, "Night-Guard: taser and cameras work during LMS")
	CreateConVar("hs2_tp_allow", D.hs2_tp_allow, flags, "Third person: 0 off, 1 outside round, 2 also survivors in round", 0, 2)
	CreateConVar("hs2_tp_max_dist", D.hs2_tp_max_dist, flags, "Third person max camera distance", 40, 300)
	CreateConVar("hs2_ng_taser_walk1", D.hs2_ng_taser_walk1, flags, "Night-Guard: movement speed while charging the taser at stage 1, km/h", 0, 40)
	CreateConVar("hs2_ng_taser_walk2", D.hs2_ng_taser_walk2, flags, "Night-Guard: movement speed while charging the taser at stage 2, km/h", 0, 40)
	CreateConVar("hs2_ng_taser_walk3", D.hs2_ng_taser_walk3, flags, "Night-Guard: movement speed while charging the taser at stage 3, km/h", 0, 40)
	CreateConVar("hs2_ng_taser_cancel_cd", D.hs2_ng_taser_cancel_cd, flags, "Night-Guard: cooldown after cancelling taser aim, seconds", 0, 300)
	CreateConVar("hs2_ng_tether_s1_guard_kmh", D.hs2_ng_tether_s1_guard_kmh, flags, "Night-Guard: stage 1 guard speed while tethered, km/h", 0, 40)
	CreateConVar("hs2_ng_tether_s1_killer_kmh", D.hs2_ng_tether_s1_killer_kmh, flags, "Night-Guard: stage 1 killer speed while tethered, km/h", 0, 40)
	CreateConVar("hs2_ng_tether_s2_guard_kmh", D.hs2_ng_tether_s2_guard_kmh, flags, "Night-Guard: stage 2 guard speed while tethered, km/h", 0, 40)
	CreateConVar("hs2_ng_tether_s2_killer_kmh", D.hs2_ng_tether_s2_killer_kmh, flags, "Night-Guard: stage 2 killer speed while tethered, km/h", 0, 40)
	CreateConVar("hs2_ng_tether_s3_guard_kmh", D.hs2_ng_tether_s3_guard_kmh, flags, "Night-Guard: stage 3 guard speed while tethered, km/h", 0, 40)
	CreateConVar("hs2_ng_tether_s3_killer_kmh", D.hs2_ng_tether_s3_killer_kmh, flags, "Night-Guard: stage 3 killer speed while tethered, km/h", 0, 40)
	if SERVER then
	if file.Exists("hideandseek2/gamemode/hud_skins/default.lua", "LUA") then
		AddCSLuaFile("hud_skins/default.lua")
	end

	if file.Exists("hideandseek2/gamemode/hud_skins/myhud.lua", "LUA") then
		AddCSLuaFile("hud_skins/myhud.lua")
	end
	if file.Exists("hideandseek2/gamemode/hud_skins/forsaken.lua", "LUA") then
		AddCSLuaFile("hud_skins/forsaken.lua")
	end
		AddCSLuaFile("language.lua")
		AddCSLuaFile("hs2_lang_pt.lua")
		AddCSLuaFile("hs2_lang_es.lua")
		AddCSLuaFile("lms_tracks.lua")
		AddCSLuaFile("chase_tracks.lua")
		AddCSLuaFile("dependencies.lua")
		AddCSLuaFile("characters.lua")
		AddCSLuaFile("cl_pausemenu.lua")
		AddCSLuaFile("skins.lua")
		AddCSLuaFile("hs2_gear.lua")
		AddCSLuaFile("hs2_flashgesture.lua")
		AddCSLuaFile("addons/hs2_gcal/hs2_gcal_init.lua")
		AddCSLuaFile("hs2_voicemod.lua")
		AddCSLuaFile("hs2_pillfix.lua")
		AddCSLuaFile("hs2_pilltweaks.lua")
		AddCSLuaFile("hs2_chatcmds.lua")
		AddCSLuaFile("hs2_content.lua")
		AddCSLuaFile("hs2_binds.lua")
		AddCSLuaFile("hs2_charkit.lua")
		AddCSLuaFile("hs2_angel.lua")
		AddCSLuaFile("hs2_luck.lua")
		AddCSLuaFile("hs2_trapper.lua")
		AddCSLuaFile("hs2_nightguard.lua")
		AddCSLuaFile("hs2_am4_dynabase.lua")
		AddCSLuaFile("hs2_emotes.lua")
		AddCSLuaFile("hs2_emote_sndlen.lua")
		AddCSLuaFile("hs2_charmenu.lua")
		AddCSLuaFile("hs2_intro.lua")
		AddCSLuaFile("hs2_intro_scenes.lua")
	AddCSLuaFile("hs2_welcome_config.lua")
	AddCSLuaFile("hs2_welcome.lua")
		AddCSLuaFile("hs2_abilityhud.lua")
		AddCSLuaFile("hs2_movement.lua")
		AddCSLuaFile("hs2_preview.lua")
		AddCSLuaFile("hs2_addons.lua")
		AddCSLuaFile("hs2_pillpacks.lua")
		AddCSLuaFile("hs2_tasks_ui.lua")
		AddCSLuaFile("hs2_changelog.lua")
		AddCSLuaFile("hs2_killerhud.lua")
		AddCSLuaFile("hs2_qmenu_skin.lua")
		AddCSLuaFile("hs2_afk.lua")
		AddCSLuaFile("hs2_halloween.lua")
		AddCSLuaFile("hs2_pumpkin_fx.lua")
		AddCSLuaFile("hs2_killercd.lua")
		AddCSLuaFile("hs2_settings_ui.lua")
		AddCSLuaFile("hs2_pillban.lua")
		AddCSLuaFile("lms_moments.lua")
		AddCSLuaFile("hs2_lms_fx.lua")

		-- пути от lua/: раньше проверялось "fonts.lua" от корня -> файлы не отправлялись клиентам
		local gmdir = (GM and GM.FolderName or "hideandseek2") .. "/gamemode/"
		for _, f in ipairs({ "custom_text.lua", "fonts.lua", "fronts.lua" }) do
			if file.Exists(gmdir .. f, "LUA") then AddCSLuaFile(f) end
		end
	end
end

include("language.lua")
include("lms_tracks.lua")
include("chase_tracks.lua")
include("dependencies.lua")
include("characters.lua")
include("skins.lua")

do
	local gmdir = (GM and GM.FolderName or "hideandseek2") .. "/gamemode/"
	if file.Exists(gmdir .. "custom_text.lua", "LUA") then include("custom_text.lua") end
	if file.Exists(gmdir .. "fonts.lua", "LUA") then
		include("fonts.lua")
	elseif file.Exists(gmdir .. "fronts.lua", "LUA") then
		include("fronts.lua")
	end
end

-- r22 RU/EN/PT/ES: язык игрока (клиент — свой hs2_language, сервер — у переданного игрока)
HS2_LANG_LIST = { "ru", "en", "pt", "es" }

function HS2_LangNorm(lang)
	if lang == "en" or lang == "pt" or lang == "ru" or lang == "es" then return lang end
	return "ru"
end

function HS2_LangOf(ply)
	local info
	if IsValid(ply) and ply.GetInfo then
		info = ply:GetInfo("hs2_language")
	elseif CLIENT then
		local cv = GetConVar("hs2_language")
		info = cv and cv:GetString()
	end
	return HS2_LangNorm(info)
end

function HS2_IsEN(ply) return HS2_LangOf(ply) == "en" end
function HS2_IsRU(ply) return HS2_LangOf(ply) == "ru" end
function HS2_IsPT(ply) return HS2_LangOf(ply) == "pt" end
function HS2_IsES(ply) return HS2_LangOf(ply) == "es" end

-- текст на четырёх языках прямо в коде: HS2_TR("Привет", "Hello", "Olá", "Hola")
-- или HS2_TR(ply, "Привет", "Hello", "Olá", "Hola") для конкретного игрока на сервере
function HS2_TR(a, b, c, d, e)
	local ply, ru, en, pt, es
	if isentity(a) or (a and a.GetInfo and not isstring(a)) then
		ply, ru, en, pt, es = a, b, c, d, e
	else
		ply, ru, en, pt, es = nil, a, b, c, d
	end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then return pt or en or ru end
	if lang == "es" then return es or en or ru end
	if lang == "en" then return en or ru end
	return ru
end

function HS2_FindCharacter(id)
	if not isstring(id) or id == "" then return nil, id end
	local characters = HS2_CHARACTERS or {}
	if characters[id] then return characters[id], id end
	for key, char in pairs(characters) do
		if istable(char) and char.id == id then return char, key end
	end
	return nil, id
end

-- Отображаемое имя персонажа или предмета на языке игрока.
function HS2_CharName(char, ply)
	if not istable(char) then return "?" end
	local lang = HS2_LangOf and HS2_LangOf(ply) or "en"
	if lang == "es" then
		return char.name_es or char.name_en or char.name or (char.id and string.gsub(char.id, "_", " ")) or "?"
	end
	if lang == "pt" then
		return char.name_pt or char.name_en or char.name or (char.id and string.gsub(char.id, "_", " ")) or "?"
	end
	if lang == "en" then
		return char.name_en or char.name or (char.id and string.gsub(char.id, "_", " ")) or "?"
	end
	return char.name_ru or char.name or char.name_en or "?"
end

-- ВЕРХНИЙ РЕГИСТР с кириллицей (string.upper меняет только латиницу)
function HS2_Upper(str)
	str = tostring(str or "")
	local out = {}
	for _, cp in utf8.codes(str) do
		if cp >= 0x430 and cp <= 0x44F then
			cp = cp - 0x20
		elseif cp == 0x451 then
			cp = 0x401
		elseif cp >= 97 and cp <= 122 then
			cp = cp - 32
		elseif cp >= 0xE0 and cp <= 0xFE and cp ~= 0xF7 then
			cp = cp - 0x20
		elseif cp == 0xFF then
			cp = 0x178
		elseif cp == 0x153 then
			cp = 0x152
		elseif cp == 0x161 then
			cp = 0x160
		elseif cp == 0x17E then
			cp = 0x17D
		end
		out[#out + 1] = utf8.char(cp)
	end
	return table.concat(out)
end

function HS2_UTF8Truncate(str, maxChars, suffix)
	str = tostring(str or "")
	maxChars = math.max(0, math.floor(tonumber(maxChars) or 0))
	suffix = tostring(suffix or "")
	local len = utf8.len(str) or #str
	if len <= maxChars then return str end
	if maxChars == 0 then return "" end
	local suffixLen = utf8.len(suffix) or #suffix
	local keep = math.max(0, maxChars - suffixLen)
	return utf8.sub(str, 1, keep) .. suffix
end

function HS2_FitText(str, font, maxWidth, suffix)
	str = tostring(str or "")
	maxWidth = math.max(0, tonumber(maxWidth) or 0)
	suffix = tostring(suffix or "…")
	if not CLIENT then return HS2_UTF8Truncate(str, 24, suffix) end
	surface.SetFont(font or "DermaDefault")
	if surface.GetTextSize(str) <= maxWidth then return str end
	local suffixW = surface.GetTextSize(suffix)
	if suffixW > maxWidth then return "" end
	local lo, hi, best = 0, utf8.len(str) or #str, ""
	while lo <= hi do
		local mid = math.floor((lo + hi) / 2)
		local candidate = utf8.sub(str, 1, mid) .. suffix
		if surface.GetTextSize(candidate) <= maxWidth then
			best = candidate
			lo = mid + 1
		else
			hi = mid - 1
		end
	end
	return best
end

function HS2_T(a, b, ...)
	local ply, key, args

	if isstring(a) then
		ply = nil
		key = a
		args = { b, ... }
	else
		ply = a
		key = b
		args = { ... }
	end

	if not isstring(key) then return "" end

	local lang = "en"
	local info = nil

	if IsValid(ply) and ply.GetInfo then
		info = ply:GetInfo("hs2_language")
	elseif CLIENT and IsValid(LocalPlayer()) then
		info = LocalPlayer():GetInfo("hs2_language")
	end

	if info and info ~= "" then
		lang = info
	end

	HS2_LANG = HS2_LANG or { en = {}, ru = {} }

	local custom = HS2_CUSTOM and HS2_CUSTOM[lang] or nil
	local tbl = HS2_LANG[lang] or HS2_LANG.en or {}
	local str = (custom and custom[key]) or tbl[key] or (HS2_LANG.en and HS2_LANG.en[key]) or key

	if #args > 0 then
		local ok, res = pcall(string.format, str, unpack(args))

		if ok then
			return res
		end
	end

	return str
end

-- pt-BR: словари и pt-версии HS2_T / HS2_TR (после language.lua и custom_text.lua)
include("hs2_lang_pt.lua")
include("hs2_lang_es.lua")

-- км/ч -> юниты/с (1 юнит = 0.09144 км/ч при 1 сек)
function HS2_KmhToU(kmh)
	return kmh / 0.09144
end

local function HS2_KmhCV(name, def)
	local cv = GetConVar(name)
	return HS2_KmhToU(cv and cv:GetFloat() or def)
end

-- единые скорости киллеров (все пиллы режима берут их отсюда)
function HS2_KRunU() return HS2_KmhCV("hs2_killer_speed_kmh", 38.5) end
function HS2_KWalkU() return HS2_KmhCV("hs2_kl_walk_kmh", 7) end
function HS2_SWalkU() return HS2_KmhCV("hs2_sv_walk_kmh", 14) end
function HS2_SRunU() return HS2_KmhCV("hs2_sv_run_kmh", 37) end
function HS2_MyersPursuitU() return HS2_KmhCV("hs2_myers_pursuit_kmh", 34) end

team.SetUp(TEAM_HS_WAITING, "Waiting", Color(180, 180, 180), false)
team.SetUp(TEAM_HS_SURVIVOR, "Survivor", Color(80, 180, 80), false)
team.SetUp(TEAM_HS_KILLER, "Killer", Color(220, 60, 60), false)

HS2_UI = HS2_UI or {}
-- звуки интерфейса: Kenney «Interface Sounds» / «UI Audio» (CC0), лежат в content/sound/hs2/ui (FastDL)
HS2_UI.sounds = {
	click = "hs2/ui/click.wav",
	hover = "hs2/ui/hover.wav",
	equip = "hs2/ui/equip.wav",
	buy = "hs2/ui/buy.wav",
	error = "hs2/ui/error.wav",
	open = "hs2/ui/open.wav",
	close = "hs2/ui/close.wav",
	tab = "hs2/ui/tab.wav",
	toggle = "hs2/ui/toggle.wav",
}

include("hs2_content.lua")
-- запрет пилл паков из P-меню: бан-лист, возвраты, блок применения
include("hs2_pillban.lua")
-- аддоны коллекции Workshop, встроенные в режим (пиллы и т.д.): до pillfix/pillban
include("addons/hs2_gcal/hs2_gcal_init.lua")
local installedPillBase = pk_pills
include("hs2_addons.lua")
include("hs2_pillpacks.lua")(installedPillBase)
-- фонарик выживших (F) + руки hs2_hands: после team.SetUp и конваров
include("hs2_gear.lua")
-- личные громкость/мут игроков + серверная модерация чата и голоса (супер-админ)
include("hs2_voicemod.lua")
-- пиллы трогают только живых выживших (поверх Pill Pack, аддон не правим)
include("hs2_pillfix.lua")
-- скорости/присед/ЛКМ/камера/оглушение пиллов режима (общие правки поверх паков)
include("hs2_pilltweaks.lua")
-- админ-команды в чате через «!» + подсказка справа от чата
include("hs2_chatcmds.lua")
-- бинды клавиш, эмоции (колесо) + камера 3-го лица, затем меню персонажей/магазин (вкладки O-меню)
include("hs2_binds.lua")
-- наборы персонажей (свои умения/звуки/предметы): общий шаблон, затем персонажи
include("hs2_charkit.lua")
include("hs2_angel.lua")
include("hs2_luck.lua")
include("hs2_trapper.lua")
include("hs2_nightguard.lua")
include("hs2_emote_sndlen.lua")
include("hs2_emotes.lua")
include("hs2_charmenu.lua")
-- заставка начала раунда под каждого киллера (только клиент)
include("hs2_intro.lua")
-- титульный экран при входе в игру: конфиг (правится вручную) + сам экран (только клиент)
include("hs2_welcome_config.lua")
include("hs2_welcome.lua")
include("hs2_abilityhud.lua")
include("hs2_movement.lua")
include("hs2_preview.lua")
-- режим AFK (наблюдатель, не участвует в раундах) и Хэллоуин (светящиеся тыквы во время раунда)
include("hs2_afk.lua")
include("hs2_halloween.lua")
include("hs2_pumpkin_fx.lua")
include("hs2_killercd.lua")
include("hs2_settings_ui.lua")

--[[ ПОЛЗАНИЕ ПО СТЕНАМ (общая часть: сервер + предсказание на клиенте)
     Скорость берётся из флага climb персонажа (characters.lua), сервер кладёт её в NW
     "HS2_ClimbSpeed" при выдаче киллера; 0 = персонаж не лазает.
     Пока зажата ПКМ и прямо по курсу стена — игрок (костюм-пилл или киллер без пилла)
     поднимается вверх. phys-пиллы двигает сервер в HS2_PillDrive (init.lua). ]]
function HS2_ClimbWall(ply, org, filter)
	local aim = ply:GetAimVector()
	aim.z = 0
	if aim:LengthSqr() < 0.001 then return false end
	aim:Normalize()

	local tr = util.TraceHull({
		start = org,
		endpos = org + aim * 32,
		mins = Vector(-8, -8, -8),
		maxs = Vector(8, 8, 8),
		filter = filter
	})

	return tr.Hit and math.abs(tr.HitNormal.z) < 0.5
end

function HS2_CanClimb(ply)
	if HS2_IsEmoting and HS2_IsEmoting(ply) then return false end
	return ply:GetNWFloat("HS2_ClimbSpeed", 0) > 0 and ply:KeyDown(IN_ATTACK2) and ply:Team() == TEAM_HS_KILLER
		and GetGlobalInt("HS2_State", 0) == 1 and GetConVar("hs2_pill_climb"):GetBool()
end

hook.Add("Move", "HS2_ClimbMove", function(ply, mv)
	if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
	if not ply:Alive() or not HS2_CanClimb(ply) then return end

	local pill = ply.pk_pill_ent
	if IsValid(pill) and pill.formTable and pill.formTable.type == "phys" then return end

	if HS2_ClimbWall(ply, mv:GetOrigin() + Vector(0, 0, 10), { ply, pill }) then
		local vel = mv:GetVelocity()
		local climbSpeed = ply:GetNWFloat("HS2_ClimbSpeed", 0)
		if ply:KeyDown(IN_DUCK) and ply:KeyDown(IN_SPEED) then
			local multiplier = GetConVar("hs2_kl_crawlrun_mult")
			climbSpeed = climbSpeed * (multiplier and multiplier:GetFloat() or 1.5)
		end

		if ply:IsOnGround() then ply:SetGroundEntity(NULL) end
		mv:SetVelocity(Vector(vel.x * 0.35, vel.y * 0.35, climbSpeed))
	end
end)

--[[ Масштаб пилла = родной modelScale пака. Без принудительной унификации роста/потолка:
     каждый пак задаёт свой размер (мелкие формы вроде облика Ао Они 0.4 сохраняются).
     nil = движок использует масштаб по умолчанию. ]]
function HS2_PillScale(ent, puppet)
	local ft = ent.formTable
	return ft and tonumber(ft.modelScale) or nil
end

function HS2_PillModelHeight(puppet)
	if not IsValid(puppet) or not isfunction(puppet.GetModelBounds) then return nil end
	local mins, maxs = puppet:GetModelBounds()
	if not isvector(mins) or not isvector(maxs) then return nil end
	local scale = 1
	if isfunction(puppet.GetModelScale) then scale = tonumber(puppet:GetModelScale()) or 1 end
	if scale <= 0 then scale = 1 end
	return math.max(maxs.z, maxs.z - mins.z) * scale
end

function HS2_PillHullSize(hull, modelHeight)
	hull = isvector(hull) and hull or Vector(32, 32, 72)
	local widthMax = math.max(32, HS2_CVN("hs2_pill_hull_max_width", 48))
	local heightMax = math.max(72, HS2_CVN("hs2_pill_hull_max_height", 88))
	local height = math.max(hull.z, tonumber(modelHeight) or 0)
	return Vector(math.min(math.max(hull.x, 1), widthMax), math.min(math.max(hull.y, 1), widthMax), math.min(math.max(height, 1), heightMax))
end

function HS2_SetPillPlayerHull(ply, hull)
	if not IsValid(ply) then return end
	local size = HS2_PillHullSize(hull)
	local half = Vector(size.x / 2, size.y / 2, 0)
	ply:SetHull(-half, Vector(half.x, half.y, size.z))
	ply:SetHullDuck(Vector(-16, -16, 0), Vector(16, 16, 36))
	ply.HS2_PillHullKey = nil
end

function HS2_UpdatePillPlayerHull(ply, pill)
	if not IsValid(ply) or not IsValid(pill) or not istable(pill.formTable) then return end
	local puppet = isfunction(pill.GetPuppet) and pill:GetPuppet() or nil
	local hull = HS2_PillHullSize(pill.formTable.hull, HS2_PillModelHeight(puppet))
	local key = string.format("%.2f:%.2f:%.2f", hull.x, hull.y, hull.z)
	if ply.HS2_PillHullKey == key then return end
	HS2_SetPillPlayerHull(ply, hull)
	ply.HS2_PillHullKey = key
end

local function HS2_RefreshPillPlayerHulls()
	for _, ply in ipairs(player.GetAll()) do
		local pill = HS2.GetPillEnt(ply)
		if IsValid(pill) and pill:GetClass() == "pill_ent_costume" then HS2_UpdatePillPlayerHull(ply, pill) end
	end
end

cvars.AddChangeCallback("hs2_pill_hull_max_width", HS2_RefreshPillPlayerHulls, "HS2_PillHullWidthChanged")
cvars.AddChangeCallback("hs2_pill_hull_max_height", HS2_RefreshPillPlayerHulls, "HS2_PillHullHeightChanged")

function HS2_SetStandardPillDuckHull(ply)
	if not IsValid(ply) then return end
	ply:SetHullDuck(Vector(-16, -16, 0), Vector(16, 16, 36))
end

-- =====================================================================
-- r47: клиентские блоки режима (перенесены из cl_init.lua).
-- Держим их ЗДЕСЬ, потому что GMod не видит новые .lua-файлы в папке режима.
-- =====================================================================
if CLIENT then

-- ---- hs2_boot.lua ----------------------------------------
-- =====================================================================
-- Стартовые хелперы клиента (вынесено из cl_init.lua, r45)
-- =====================================================================
-- страховка: таблица анимации HUD существует всегда, даже если ниже она объявлена иначе
HS2_HA = HS2_HA or { e = 1, top = 0, bottom = 0, left = 0, right = 0, alpha = 255 }
A = HS2_HA

HS2 = HS2 or {}

function HS2.GetPillEnt(ply)
	if type(pk_pills) ~= "table" or not isfunction(pk_pills.getMappedEnt) then return NULL end
	return pk_pills.getMappedEnt(ply) or NULL
end

HS2_HUDSkins = {}

-- fonts.lua / custom_text.lua уже подключены из shared.lua (правильные пути)

--[[ ===== РУЧНОЙ СТИЛЬ HUD: рваные края, плоские цвета, синяя тень (всё рисуется кодом) ===== ]]
HS2_HAND = {
	shadow = Color(40, 90, 210),
	ink = Color(16, 16, 20),
	paper = Color(232, 214, 170),
	gold = Color(240, 200, 80),
	red = Color(225, 70, 60),
}

local HS2_HandCache, HS2_HandCount = {}, 0
local HS2_HandShadows = setmetatable({}, { __mode = "k" })

local function HS2_HandNoise(i, seed)
	return (math.sin(i * 12.9898 + seed * 78.233) * 43758.5453) % 1
end

-- многоугольник с «рваными» краями (веер от центра -> корректно для DrawPoly)
function HS2_HandPoly(x, y, w, h, seed, jag)
	jag = jag or 2
	seed = seed or 1
	local key = math.floor(x) .. ":" .. math.floor(y) .. ":" .. math.floor(w) .. ":" .. math.floor(h) .. ":" .. seed .. ":" .. jag
	local c = HS2_HandCache[key]
	if c then return c end

	local pts = { { x = x + w / 2, y = y + h / 2 } }
	local i = 0
	local function J() i = i + 1 return (HS2_HandNoise(i, seed) - 0.5) * 2 * jag end
	local step = 12

	for px = 0, w, step do table.insert(pts, { x = x + px, y = y + J() }) end
	for py = step, h, step do table.insert(pts, { x = x + w + J(), y = y + py }) end
	for px = w - step, 0, -step do table.insert(pts, { x = x + px, y = y + h + J() }) end
	for py = h - step, step, -step do table.insert(pts, { x = x + J(), y = y + py }) end
	table.insert(pts, { x = pts[2].x, y = pts[2].y })

	if HS2_HandCount > 400 then HS2_HandCache, HS2_HandCount = {}, 0 end
	HS2_HandCount = HS2_HandCount + 1
	HS2_HandCache[key] = pts
	return pts
end

-- HandPlate always uses the same shadow offset. Do not retain evicted polygons.
local function HS2_HandShadow(pts)
	local shadow = HS2_HandShadows[pts]
	if shadow then return shadow end
	shadow = {}
	for k, v in ipairs(pts) do shadow[k] = { x = v.x + 3, y = v.y + 3 } end
	HS2_HandShadows[pts] = shadow
	return shadow
end

-- плашка: синяя тень со сдвигом + плоская заливка, без градиентов
HS2_ArtCache = HS2_ArtCache or {}

-- PNG из materials/hs2/hud (nil, если файла нет -> рисуем кодом)
-- r50: прогреваем арт LMS заранее — первый кадр плашки иначе подгружал PNG и давал рывок
hook.Add("InitPostEntity", "HS2_WarmLMSArt", function()
	timer.Simple(2, function()
		if not HS2_ArtMat then return end
		HS2_ArtMat("lms_start")
		for i = 1, 6 do HS2_ArtMat("lms_start_" .. i) end
	end)
end)

function HS2_ArtMat(name)
	local c = HS2_ArtCache[name]
	if c ~= nil then return c or nil end
	local m = Material("hs2/hud/" .. name .. ".png", "smooth noclamp")
	if not m or m:IsError() then m = false end
	HS2_ArtCache[name] = m
	return m or nil
end

-- плашка в стиле иконок icon_*.png: фиолетовая заливка, тёмный рваный обод, без градиентов
function HS2_IconPlate(x, y, w, h, active, seed)
	local rim = HS2_HandPoly(x, y, w, h, seed or 1, 3)
	local fill = HS2_HandPoly(x + 4, y + 4, w - 8, h - 8, (seed or 1) + 50, 1)
	draw.NoTexture()
	surface.SetDrawColor(18, 14, 30, 235)
	surface.DrawPoly(rim)
	if active then
		surface.SetDrawColor(78, 58, 150, 255)
	else
		surface.SetDrawColor(52, 40, 100, 255)
	end
	surface.DrawPoly(fill)
end

HS2_PASTEL = {
	mint = Color(172, 222, 192), pink = Color(238, 184, 194), lilac = Color(194, 178, 232),
	sky = Color(172, 208, 238), butter = Color(242, 226, 162), paper = Color(214, 196, 156),
	ink = Color(22, 18, 30),
}

-- r16: игровой HUD снова бежевый (как до r15): синяя тень, чёрный «чернильный» обод, плоская пастельная заливка
HS2_UI_TEXT = Color(196, 233, 242)
function HS2_PastelPlate(x, y, w, h, col, alpha, seed)
	alpha = alpha or 255
	seed = seed or 1
	draw.NoTexture()
	surface.SetDrawColor(40, 90, 210, alpha * 0.9)
	surface.DrawPoly(HS2_HandPoly(x + 4, y + 4, w, h, seed, 2))
	surface.SetDrawColor(22, 18, 30, alpha)
	surface.DrawPoly(HS2_HandPoly(x - 2, y - 2, w + 4, h + 4, seed + 77, 2))
	surface.SetDrawColor(col.r, col.g, col.b, alpha)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, seed, 2))
end

-- цветная плашка (кнопки/плитки, где цвет — это смысл): синяя тень, чернильный обод, плоская заливка
function HS2_SolidPlate(x, y, w, h, col, alpha, seed)
	alpha = alpha or 255
	seed = seed or 1
	draw.NoTexture()
	surface.SetDrawColor(40, 90, 210, alpha * 0.9)
	surface.DrawPoly(HS2_HandPoly(x + 4, y + 4, w, h, seed, 2))
	surface.SetDrawColor(20, 13, 33, alpha)
	surface.DrawPoly(HS2_HandPoly(x - 2, y - 2, w + 4, h + 4, seed + 77, 2))
	surface.SetDrawColor(col.r, col.g, col.b, alpha)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, seed, 2))
end

-- плашка-чип под текст; align: 0 = слева, 1 = по центру, 2 = справа от x
function HS2_PastelChip(text, font, x, y, col, alpha, align, seed)
	surface.SetFont(font)
	local tw, th = surface.GetTextSize(text)
	local w, h = tw + 22, th + 8
	local px = x
	if align == 1 then px = x - w / 2 elseif align == 2 then px = x - w end
	HS2_PastelPlate(px, y, w, h, col, alpha, seed or 3)
	draw.SimpleText(text, font, px + 11, y + h / 2, Color(22, 18, 30, alpha or 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	return w, h
end

-- палитра арт-HUD художника (timer.png / money_right_up.png): серо-бежевая бумага, чёрные «смазанные» края
HS2_ART = {
	paper = Color(181, 167, 141), paperLo = Color(161, 151, 139), rim = Color(5, 1, 7),
	ink = Color(30, 22, 20), gold = Color(245, 199, 26),
	-- палитра o_menu.png: тёмно-синий фон, голубые акценты
	navy = Color(20, 13, 33), navy2 = Color(29, 25, 53), navyHi = Color(44, 38, 78),
	ice = Color(196, 233, 242), steel = Color(108, 143, 182),
}

-- плашка арт-HUD (r16: снова бежевая бумага с чёрным рваным ободом; fill — своя заливка для окон O-меню)
function HS2_ArtPlate(x, y, w, h, alpha, seed, fill)
	alpha = alpha or 255
	seed = seed or 1
	local navy = fill ~= nil
	fill = fill or HS2_ART.paper
	draw.NoTexture()
	if navy then
		surface.SetDrawColor(40, 90, 210, alpha * 0.85)
		surface.DrawPoly(HS2_HandPoly(x + 4, y + 4, w, h, seed + 45, 2))
		surface.SetDrawColor(108, 143, 182, alpha)
	else
		surface.SetDrawColor(5, 1, 7, alpha * 0.85)
	end
	surface.DrawPoly(HS2_HandPoly(x - 3, y - 3, w + 6, h + 6, seed + 90, 3))
	surface.SetDrawColor(fill.r, fill.g, fill.b, alpha)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, seed, 2))
end

-- чип под текст в стиле арт-HUD; align: 0 слева, 1 центр, 2 справа; accent = цветная метка слева
function HS2_ArtChip(text, font, x, y, align, seed, accent, alpha)
	alpha = alpha or 255
	surface.SetFont(font)
	local tw, th = surface.GetTextSize(text)
	local pad = accent and 30 or 24
	local w, h = tw + pad, th + 8
	local px = x
	if align == 1 then px = x - w / 2 elseif align == 2 then px = x - w end
	HS2_ArtPlate(px, y, w, h, alpha, seed or 5)
	local tx = px + 12
	if accent then
		draw.RoundedBox(3, px + 10, y + h / 2 - 4, 8, 8, Color(5, 1, 7, alpha))
		draw.RoundedBox(2, px + 11, y + h / 2 - 3, 6, 6, Color(accent.r, accent.g, accent.b, alpha))
		tx = px + 22
	end
	draw.SimpleText(text, font, tx, y + h / 2, Color(30, 22, 20, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	return w, h
end

-- кнопка закрытия из арта пользователя: обычное / нажатое состояние, лёгкая подсветка при наведении
function HS2_DrawCloseBtn(b, w, h)
	local pressed = b:IsDown()
	local m = HS2_ArtMat(pressed and "omenu_close_pressed" or "omenu_close") or HS2_ArtMat("omenu_close")
	-- родные пропорции 90x70
	local dw, dh = w, w * 70 / 90
	if dh > h then dh = h dw = h * 90 / 70 end
	local x, y = (w - dw) / 2, (h - dh) / 2
	if m then
		surface.SetMaterial(m)
		local c = (b:IsHovered() and not pressed) and 255 or 235
		surface.SetDrawColor(c, c, c, 255)
		surface.DrawTexturedRect(x, y, dw, dh)
		if b:IsHovered() and not pressed then
			surface.SetDrawColor(170, 220, 255, 40)
			surface.DrawTexturedRect(x, y, dw, dh)
		end
	else
		HS2_IconPlate(x, y, dw, dh, b:IsHovered(), 61)
		local sz = dh * 0.46
		HS2_HandCross(x + (dw - sz) / 2, y + (dh - sz) / 2, sz, Color(255, 255, 255), 255)
	end
end

function HS2_HandPlate(x, y, w, h, col, alpha, seed)
	alpha = alpha or 255
	local pts = HS2_HandPoly(x, y, w, h, seed or 1, 2)
	draw.NoTexture()
	surface.SetDrawColor(HS2_HAND.shadow.r, HS2_HAND.shadow.g, HS2_HAND.shadow.b, alpha * 0.9)
	surface.DrawPoly(HS2_HandShadow(pts))
	surface.SetDrawColor(col.r, col.g, col.b, alpha)
	surface.DrawPoly(pts)
end

-- крестик закрытия
function HS2_HandCross(x, y, s, col, alpha)
	local function Bar(dx, dy, flip)
		local t = s * 0.14
		local pts
		if flip then
			pts = { { x = x + dx + s - t, y = y + dy }, { x = x + dx + s, y = y + dy + t }, { x = x + dx + t, y = y + dy + s }, { x = x + dx, y = y + dy + s - t } }
		else
			pts = { { x = x + dx, y = y + dy + t }, { x = x + dx + t, y = y + dy }, { x = x + dx + s, y = y + dy + s - t }, { x = x + dx + s - t, y = y + dy + s } }
		end
		surface.DrawPoly(pts)
	end
	draw.NoTexture()
	surface.SetDrawColor(HS2_HAND.shadow.r, HS2_HAND.shadow.g, HS2_HAND.shadow.b, (alpha or 255) * 0.9)
	Bar(2, 2, false) Bar(2, 2, true)
	surface.SetDrawColor(col.r, col.g, col.b, alpha or 255)
	Bar(0, 0, false) Bar(0, 0, true)
end

-- пунктирное кольцо стамины вокруг прицела
function HS2_HandStaminaRing(frac, alpha)
	frac = math.Clamp(frac or 0, 0, 1)
	alpha = alpha or 220
	local cx, cy = ScrW() / 2, ScrH() / 2
	local r, n = 22, 28
	local col = frac > 0.6 and Color(150, 220, 120) or (frac > 0.3 and HS2_HAND.gold or HS2_HAND.red)
	for i = 0, n - 1 do
		local a = -math.pi / 2 + (i / n) * math.pi * 2
		local px = math.floor(cx + math.cos(a) * r)
		local py = math.floor(cy + math.sin(a) * r)
		local on = (i + 0.5) / n <= frac
		surface.SetDrawColor(HS2_HAND.shadow.r, HS2_HAND.shadow.g, HS2_HAND.shadow.b, on and alpha * 0.8 or alpha * 0.25)
		surface.DrawRect(px - 1 + 1, py - 1 + 1, 3, 3)
		if on then
			surface.SetDrawColor(col.r, col.g, col.b, alpha)
		else
			surface.SetDrawColor(30, 30, 36, alpha * 0.45)
		end
		surface.DrawRect(px - 1, py - 1, 3, 3)
	end
end

function HS2_RegisterHUDSkin(id, skin)
	HS2_HUDSkins[id] = skin
end

CreateClientConVar("hs2_hud_skin", "forsaken", true, false)

--[[ r30: локальные предпочтения в cookie. Переживают вайп SQL-базы и переезд на другой
     сервер: список бесплатных персонажей и выбранный киллер. Платных так не открыть —
     сервер принимает из cookie только бесплатных. ]]
local function HS2_SendLocalPrefs()
	local owned = {}
	for id in string.gmatch(cookie.GetString("hs2_local_owned", ""), "[^,]+") do owned[id] = true end
	net.Start("HS2_LocalPrefs")
	net.WriteTable(owned)
	net.WriteString(cookie.GetString("hs2_local_killer", ""))
	net.SendToServer()
end

hook.Add("InitPostEntity", "HS2_LocalPrefsSend", function()
	timer.Simple(2, HS2_SendLocalPrefs)
end)

net.Receive("HS2_LocalPrefsAck", function()
	local list = net.ReadTable()
	local killer = net.ReadString()
	if istable(list) and #list > 0 then
		cookie.Set("hs2_local_owned", table.concat(list, ","))
	end
	if killer ~= "" then cookie.Set("hs2_local_killer", killer) end
end)

-- r28: смена состояния (конец раунда/старт) — самый частый момент, когда «всплывает» чужая музыка
if file.Exists("hideandseek2/gamemode/hud_skins/default.lua", "LUA") then
	include("hud_skins/default.lua")
end

if file.Exists("hideandseek2/gamemode/hud_skins/myhud.lua", "LUA") then
	include("hud_skins/myhud.lua")
end
if file.Exists("hideandseek2/gamemode/hud_skins/forsaken.lua", "LUA") then
	include("hud_skins/forsaken.lua")
end

HS2_UI.fontLarge = "HS2_HUDLarge"
HS2_UI.fontSmall = "HS2_HUDSmall"

HS2_FontFamily = (HS2_FONT_CFG and HS2_FONT_CFG.family) or "HS2 Pangolin"

if HS2_FONT_CFG and HS2_FONT_CFG.ttf and HS2_FONT_CFG.ttf ~= "" then
	local ttfPath = "gamemodes/hideandseek2/gamemode/fonts/" .. HS2_FONT_CFG.ttf

	if file.Exists(ttfPath, "GAME") then
		HS2_FontFamily = ttfPath
	end
end

HS2_FW = (HS2_FONT_CFG and HS2_FONT_CFG.weight) or 700
local HS2_FL = (HS2_FONT_CFG and HS2_FONT_CFG.large) or 28
local HS2_FS = (HS2_FONT_CFG and HS2_FONT_CFG.small) or 20
HS2_FC = (HS2_FONT_CFG and HS2_FONT_CFG.score) or 14

HS2_FONT_FAMILY = HS2_FontFamily
surface.CreateFont(HS2_UI.fontLarge, { extended = true, font = HS2_FontFamily, size = HS2_FL, weight = HS2_FW })
surface.CreateFont(HS2_UI.fontSmall, { extended = true, font = HS2_FontFamily, size = HS2_FS, weight = HS2_FW })
surface.CreateFont("HS2_ScoreSmall", { extended = true, font = HS2_FontFamily, size = HS2_FC, weight = HS2_FW })
-- мелкие подсказки (раньше системный DermaDefault без нашего шрифта)
surface.CreateFont("HS2_Tiny", { extended = true, font = HS2_FontFamily, size = math.max(HS2_FC + 2, 15), weight = 600 })

HS2_UI.menuBG = HS2_UI.menuBG or Color(35, 35, 40)
HS2_UI.menuText = HS2_UI.menuText or Color(235, 235, 235)
HS2_UI.moneyColor = HS2_UI.moneyColor or Color(255, 215, 0)
HS2_UI.levelColor = HS2_UI.levelColor or Color(120, 255, 120)
HS2_UI.xpColor = HS2_UI.xpColor or Color(120, 200, 255)
HS2_UI.staminaBar = HS2_UI.staminaBar or Color(80, 180, 255)
HS2_UI.hudText = HS2_UI.hudText or Color(255, 255, 255)

--[[ CLIENT CONVARS ]]

CreateClientConVar( "hs2_bust_viewpunch", "1", true, false)
CreateClientConVar( "hs2_cl_chase", "1", true, false)
CreateClientConVar( "hs2_cl_ambient", "1", true, false)
CreateClientConVar( "hs2_cl_lyrics", "1", true, false)
CreateClientConVar( "hs2_cl_lmsfx", "1", true, false)
-- r16: английские подписи P-меню (подсказки остаются на русском)
HS2_ADMIN_EN = {
	["3-е лицо: 0 нельзя / 1 вне раунда / 2 и в раунде"] = "3rd person: 0 off / 1 outside round / 2 also in round",
	["3-е лицо: макс. дистанция камеры"] = "3rd person: max camera distance",
	["Bendy: дальность притягивания"] = "Bendy: pull range",
	["Bendy: защита после картонки, сек"] = "Bendy: protection after cardboard, s",
	["Bendy: картонка держит, сек"] = "Bendy: cardboard hold, s",
	["Bendy: картонок одновременно"] = "Bendy: cardboards at once",
	["LMS: длительность затемнения, сек"] = "LMS: dim duration, s",
	["LMS: затемнение под плашкой"] = "LMS: dim under banner",
	["LMS: злоба победителям"] = "LMS: malice for winners",
	["LMS: монеты победителям"] = "LMS: coins for winners",
	["LMS: своё оформление под каждый трек"] = "LMS: own style per track",
	["LMS: случайный цвет арта «Last man standing»"] = "LMS: random \"Last man standing\" art colour",
	["Sonic.EXE: длительность подсветки"] = "Sonic.EXE: highlight duration",
	["Sonic.EXE: подсветка раз в N сек"] = "Sonic.EXE: highlight every N s",
	["Sonic.EXE: радиус подсветки"] = "Sonic.EXE: highlight radius",
	["Sonic.EXE: ускорение после ловушки в погоне, км/ч"] = "Sonic.EXE: trap boost in chase, km/h",
	["Аддоны: закачка из Workshop при входе"] = "Addons: Workshop download on join",
	["Аддоны: раздача контента через FastDL"] = "Addons: serve content via FastDL",
	["Админ-команды в чате через «!»"] = "Admin chat commands with \"!\"",
	["Ао Они"] = "Ao Oni",
	["Ао Они: оглушение выживших, сек"] = "Ao Oni: survivor stun, s",
	["Ао Они: радиус оглушения"] = "Ao Oni: stun radius",
	["Ао Они: стоит после выхода из облика, сек"] = "Ao Oni: root after leaving form, s",
	["Близость: радиус (юниты)"] = "Proximity: radius (units)",
	["Близость: разница по высоте (юниты)"] = "Proximity: height difference (units)",
	["Выбивание дверей от скорости, км/ч"] = "Door bust speed, km/h",
	["Выживший тратит только рядом с киллером"] = "Survivor drains only near the killer",
	["Выживших для полной победы"] = "Survivors for a full win",
	["Голос: громкость за зоной 3D"] = "Voice: volume beyond 3D zone",
	["Голос: дистанция объёмного звука (3D)"] = "Voice: 3D sound distance",
	["Голос: наблюдатели слышат живых в 3D"] = "Voice: spectators hear the living in 3D",
	["Голос: плашка «кто говорит» справа"] = "Voice: \"who's talking\" plates on the right",
	["Голос: щелчок рации"] = "Voice: radio click",
	["Голос: рация команды (клавиша H)"] = "Voice: team radio (H key)",
	["Движение (WASD) отменяет эмоцию"] = "Movement (WASD) cancels emote",
	["Двойной киллер всегда (от 3 игроков)"] = "Always two killers (3+ players)",
	["Задание «Рубильники»"] = "\"Switches\" task",
	["Задание «Цифры по порядку»"] = "\"Numbers in order\" task",
	["Заданий в раунде"] = "Tasks per round",
	["Запасная длина LMS, сек"] = "Fallback LMS length, s",
	["Запрет эмоций во время погони"] = "No emotes during a chase",
	["Заставка под киллера (как в Forsaken)"] = "Killer intro (Forsaken-style)",
	["Камера 3-го лица"] = "Third-person camera",
	["Камера пилла не заходит в стены"] = "Pill camera doesn't clip walls",
	["Киллер тратит только рядом с выжившим"] = "Killer drains only near a survivor",
	["Киллер: бег км/ч"] = "Killer: run km/h",
	["Киллер: присед км/ч"] = "Killer: crouch km/h",
	["Киллер: присед-бег км/ч"] = "Killer: crouch-run km/h",
	["Киллер: ходьба км/ч"] = "Killer: walk km/h",
	["Килфид GMod справа сверху"] = "GMod killfeed top right",
	["ЛКМ: высота зоны удара"] = "LMB: hit zone height",
	["ЛКМ: глубина зоны удара"] = "LMB: hit zone depth",
	["ЛКМ: перезарядка, сек"] = "LMB: cooldown, s",
	["ЛКМ: ширина зоны удара"] = "LMB: hit zone width",
	["Макс. длина танца, сек"] = "Max dance length, s",
	["Мин. рост модели пилла, ед."] = "Min pill model height, u",
	["Размер моделей пиллов, ×"] = "Pill model size, ×",
	["Музыка погони держится после потери, сек"] = "Chase music holds after losing, s",
	["Награда: победа, монет"] = "Reward: win, coins",
	["Награда: частичная победа, монет"] = "Reward: partial win, coins",
	["Отсрочка для убийства на последних секундах, сек"] = "Grace for a last-second kill, s",
	["ПНВ киллера"] = "Killer night vision",
	["ПНВ: дальность"] = "Night vision: range",
	["Пиллы выбивают двери"] = "Pills can bust doors",
	["Макс. ширина стоячего хитбокса пилла"] = "Max. standing pill hull width",
	["Макс. высота стоячего хитбокса пилла"] = "Max. standing pill hull height",
	["Night-Guard: ночное видение камер"] = "Night-Guard: camera night vision",
	["Динамика камеры"] = "Camera motion",
	["Плавное замедление на земле, ед/с²"] = "Smooth ground slowdown, u/s²",
	["Ползание по стенам (climb)"] = "Wall climbing (climb)",
	["Предел разгона в воздухе, × бег"] = "Air speed cap, × run",
	["Радиус звука двери"] = "Door sound radius",
	["Расстановка заданий (0 / 1 / 2)"] = "Task placement (0 / 1 / 2)",
	["Сила прыжка пилла"] = "Pill jump power",
	["Скорость ползания"] = "Climb speed",
	["Список выживших в карточке слева"] = "Survivor list in the left card",
	["Тема погони за стеной держится, сек"] = "Chase theme behind a wall holds, s",
	["Трата без Shift от скорости, км/ч"] = "Drain without Shift from speed, km/h",
	["Три исхода раунда (частичная победа)"] = "Three round outcomes (partial win)",
	["Удар ЛКМ и камера"] = "LMB hit and camera",
	["Урон отменяет эмоцию"] = "Damage cancels emote",
	["Утешительная награда, монет"] = "Consolation reward, coins",
	["Фонарик выживших (F)"] = "Survivor flashlight (F)",
	["Фонарик выживших на F"] = "Survivor flashlight on F",
	["Фонарик: дальность луча"] = "Flashlight: beam range",
	["Фонарик: остальные — мягким светом"] = "Flashlight: others as soft light",
	["Фонарик: сколько чужих с тенями"] = "Flashlight: others with shadows",
	["Фонарик: ширина луча"] = "Flashlight: beam width",
	["Фонарик: яркость"] = "Flashlight: brightness",
	["Цены: киллеры и выжившие"] = "Prices: killers and survivors",
	["Цены: эмоции"] = "Prices: emotes",
	["Чёткость движения (разгон на земле), ед/с²"] = "Movement crispness (ground accel), u/s²",
	["Эмоции (колесо на G)"] = "Emotes (wheel on G)",
	["Эмоции включены"] = "Emotes enabled",
	["Эмоции вне раунда (лобби)"] = "Emotes outside round (lobby)",
	["Эмоции живым выжившим в раунде"] = "Emotes for living survivors in round",
}

for k, v in pairs({
	["= текущее"] = "= current",
	["Ангел: блок и возрождение в LMS"] = "Angel: block and revive in LMS",
	["Ангел: возрождение ПОСЛЕ использования, сек"] = "Angel: revive cooldown after use, s",
	["Ангел: возрождение С НАЧАЛА раунда, сек"] = "Angel: revive cooldown from round start, s",
	["Ангел: громкость возрождения на карту"] = "Angel: map-wide revive volume",
	["Ангел: окно блока, сек"] = "Angel: block window, s",
	["Ангел: откат блока ПОСЛЕ использования, сек"] = "Angel: block cooldown after use, s",
	["Ангел: откат блока С НАЧАЛА раунда, сек"] = "Angel: block cooldown from round start, s",
	["Ангел: подъём на ритуале через, сек"] = "Angel: ritual respawn delay, s",
	["Ангел: радиус блока"] = "Angel: block radius",
	["Анти-Bhop: пауза между прыжками, сек"] = "Anti-Bhop: pause between jumps, s",
	["Да"] = "Yes",
	["Забыть свои умолчания (вернуть из shared.lua)"] = "Forget custom defaults (use shared.lua)",
	["Задания: не ближе к спавнам, юнитов"] = "Tasks: min distance from spawns, units",
	["Задания: размер модели, юнитов"] = "Tasks: model size, units",
	["Ивент Хэллоуина включён"] = "Halloween event on",
	["Конфет за тыкву"] = "Candy per pumpkin",
	["Монет за тыкву"] = "Coins per pumpkin",
	["Музыка у эмоций"] = "Emote music",
	["Награды: лимит за раунд, монет"] = "Rewards: per-round limit, coins",
	["Награды: отметка киллера, монет"] = "Rewards: mark killer, coins",
	["Награды: повтор отметки того же киллера, сек"] = "Rewards: re-mark same killer, s",
	["Награды: помощь союзнику, монет"] = "Rewards: ally assist, coins",
	["Награды: попадание по киллеру, монет"] = "Rewards: hit killer, coins",
	["Не ближе к игрокам, юниты"] = "Min distance to players, units",
	["Нет"] = "No",
	["Новая тыква каждые, сек"] = "New pumpkin every, s",
	["Пиллы: присед км/ч (0 = роль)"] = "Pills: crouch km/h (0 = role)",
	["Пиллы: присед-бег км/ч (0 = роль)"] = "Pills: crouch-run km/h (0 = role)",
	["Сброс"] = "Reset",
	["Сбросить ВСЕ настройки к умолчаниям"] = "Reset ALL settings to defaults",
	["Сбросить выносливость к рекомендуемым значениям"] = "Reset stamina to recommended values",
	["Сделать ВСЕ текущие значения умолчаниями"] = "Make ALL current values the defaults",
	["Тыкв на карте одновременно"] = "Pumpkins on the map at once",
	["Тыква гаснет через, сек"] = "Pumpkin fades after, s",
	["Ускорение подъёма по стене с Shift, ×"] = "Climb acceleration with Shift, ×",
	["Установить ровно"] = "Set exactly",
	["Хэллоуин: ивент «Тыквенная ночь»"] = "Halloween: \"Pumpkin Night\" event",
	["Эмоции ActMod — своя коллекция встроена в режим (Pack 3)"] = "ActMod emotes — built-in collection (Pack 3)",
	["Bendy Redrawn: дальность установки порта"] = "Bendy Redrawn: portal placement range",
	["Bendy: высота притягивания"] = "Bendy: pull height",
	["Bendy: ширина притягивания"] = "Bendy: pull width",
	["EYX: радиус урона в прыжке"] = "EYX: leap damage radius",
	["Ignited Bonnie: длительность Rushdown, сек"] = "Ignited Bonnie: Rushdown duration, s",
	["Ignited Bonnie: перезарядка Rushdown, сек"] = "Ignited Bonnie: Rushdown cooldown, s",
	["Ignited Bonnie: скорость Rushdown, км/ч"] = "Ignited Bonnie: Rushdown speed, km/h",
	["LMS: длительность плашки, сек"] = "LMS: banner duration, s",
	["LMS: размер плашки, ×"] = "LMS: banner scale, ×",
	["Luck (выживший)"] = "Luck (survivor)",
	["Luck: дальность пистолета"] = "Luck: pistol range",
	["Luck: длительность HELL YEA"] = "Luck: HELL YEA duration, s",
	["Luck: задержка выстрела, сек"] = "Luck: shot delay, s",
	["Luck: откат монетки, сек"] = "Luck: coin cooldown, s",
	["Luck: откат пистолета, сек"] = "Luck: pistol cooldown, s",
	["Luck: откат HELL YEA, сек"] = "Luck: HELL YEA cooldown, s",
	["Luck: пистолет и HELL YEA в LMS"] = "Luck: pistol and HELL YEA in LMS",
	["Luck: скорость при прицеливании"] = "Luck: aiming speed",
	["Luck: цена пистолета, зарядов"] = "Luck: pistol cost, charges",
	["Luck: шанс монетки, %"] = "Luck: coin chance, %",
	["Luck: шанс оглушить на 3 сек"] = "Luck: 3 s stun chance",
	["Luck: шанс оглушить на 5 сек"] = "Luck: 5 s stun chance",
	["Luck: шанс оглушить на 7 сек"] = "Luck: 7 s stun chance",
	["Luck: шанс HELL YEA, %"] = "Luck: HELL YEA chance, %",
	["Luck: HELL YEA до, км/ч"] = "Luck: HELL YEA max speed, km/h",
	["Luck: HELL YEA от, км/ч"] = "Luck: HELL YEA min speed, km/h",
	["Night-Guard (выживший)"] = "Night-Guard (survivor)",
	["Night-Guard: время прицела, сек"] = "Night-Guard: taser aim time, s",
	["Night-Guard: дальность засветки через камеру"] = "Night-Guard: camera mark range",
	["Night-Guard: дальность установки камеры"] = "Night-Guard: camera placement range",
	["Night-Guard: дальность фонаря"] = "Night-Guard: flashlight range",
	["Night-Guard: дальность шокера"] = "Night-Guard: taser range",
	["Night-Guard: допуск по вертикали, °"] = "Night-Guard: vertical tolerance, °",
	["Night-Guard: допуск по горизонтали, °"] = "Night-Guard: horizontal tolerance, °",
	["Night-Guard: запасов камер за раунд"] = "Night-Guard: camera sessions per round",
	["Night-Guard: заряд 1-й ступени, сек"] = "Night-Guard: stage 1 charge, s",
	["Night-Guard: заряд 2-й ступени, сек"] = "Night-Guard: stage 2 charge, s",
	["Night-Guard: заряд 3-й ступени, сек"] = "Night-Guard: stage 3 charge, s",
	["Night-Guard: киллер на проводе, км/ч"] = "Night-Guard: killer on tether, km/h",
	["Night-Guard: конус засветки, °"] = "Night-Guard: mark cone, °",
	["Night-Guard: конус захвата, °"] = "Night-Guard: lock-on cone, °",
	["Night-Guard: конус фонаря, °"] = "Night-Guard: flashlight cone, °",
	["Night-Guard: макс. камер"] = "Night-Guard: max cameras",
	["Night-Guard: оглушение 1-й ступени, сек"] = "Night-Guard: stage 1 stun, s",
	["Night-Guard: оглушение 2-й ступени, сек"] = "Night-Guard: stage 2 stun, s",
	["Night-Guard: оглушение 3-й ступени, сек"] = "Night-Guard: stage 3 stun, s",
	["Night-Guard: ослепление, сек"] = "Night-Guard: blindness, s",
	["Night-Guard: откат фонаря, сек"] = "Night-Guard: flashlight cooldown, s",
	["Night-Guard: откат шокера, сек"] = "Night-Guard: taser cooldown, s",
	["Night-Guard: охранник на проводе, км/ч"] = "Night-Guard: guard on tether, km/h",
	["Night-Guard: перезарядка камер, сек"] = "Night-Guard: camera cooldown, s",
	["Night-Guard: провод держит, сек"] = "Night-Guard: tether duration, s",
	["Night-Guard: размытие 3-й ступени, сек"] = "Night-Guard: stage 3 blur, s",
	["Night-Guard: своя скорость при прицеле (×)"] = "Night-Guard: aiming speed multiplier (×)",
	["Night-Guard: сеанс камер, сек"] = "Night-Guard: camera session, s",
	["Night-Guard: скорость на проводе по ступеням"] = "Night-Guard: tether speeds by stage",
	["Night-Guard: удержание цели для засветки, сек"] = "Night-Guard: hold target to mark, s",
	["Night-Guard: шокер и камеры в LMS"] = "Night-Guard: taser and cameras in LMS",
	["Night-Guard: шокер после начала раунда, сек"] = "Night-Guard: taser unlock after round start, s",
	["Runner: адреналин — бег, км/ч"] = "Runner: adrenaline — run, km/h",
	["Runner: адреналин — длительность, сек"] = "Runner: adrenaline — duration, s",
	["Runner: адреналин — кулдаун, сек"] = "Runner: adrenaline — cooldown, s",
	["Runner: адреналин — ходьба, км/ч"] = "Runner: adrenaline — walk, km/h",
	["Runner: вертикальный допуск, юниты"] = "Runner: vertical tolerance, units",
	["Runner: высота зоны, юниты"] = "Runner: zone height, units",
	["Runner: дальность зоны, юниты"] = "Runner: zone range, units",
	["Runner: замедление, сек"] = "Runner: slowdown, s",
	["Runner: множитель скорости"] = "Runner: speed multiplier",
	["Runner: откат отталкивания, сек"] = "Runner: shove cooldown, s",
	["Runner: сила толчка, юнитов/сек"] = "Runner: shove force, units/s",
	["Runner: точность направления"] = "Runner: direction accuracy",
	["Runner: ширина зоны, юниты"] = "Runner: zone width, units",
	["The Angel (выживший)"] = "The Angel (survivor)",
	["Trapper (выживший)"] = "Trapper (survivor)",
	["Trapper: дальность установки"] = "Trapper: placement range",
	["Trapper: длительность рывка, сек"] = "Trapper: dash duration, s",
	["Trapper: замедление растяжкой, сек"] = "Trapper: tripwire slowdown, s",
	["Trapper: ловушки в LMS"] = "Trapper: traps in LMS",
	["Trapper: макс. длина растяжки"] = "Trapper: max tripwire length",
	["Trapper: мин одновременно"] = "Trapper: mines at once",
	["Trapper: откат мины, сек"] = "Trapper: mine cooldown, s",
	["Trapper: откат после снятия ловушек, сек"] = "Trapper: cooldown after recalling traps, s",
	["Trapper: откат растяжки, сек"] = "Trapper: tripwire cooldown, s",
	["Trapper: поворот камеры, градусы"] = "Trapper: camera turn, degrees",
	["Trapper: радиус мины"] = "Trapper: mine radius",
	["Trapper: радиус хлопка при снятии"] = "Trapper: recall burst radius",
	["Trapper: размытие от мины, сек"] = "Trapper: mine blur, s",
	["Trapper: растяжек одновременно"] = "Trapper: tripwires at once",
	["Trapper: сила эффекта при снятии"] = "Trapper: recall effect strength",
	["Trapper: скорость после растяжки, км/ч"] = "Trapper: speed after tripwire, km/h",
	["Trapper: скорость рывка киллера"] = "Trapper: killer dash speed",
	["Trapper: шанс ускорения киллера, %"] = "Trapper: killer boost chance, %",
}) do HS2_ADMIN_EN[k] = v end

-- ---- hs2_nv_tasks.lua ----------------------------------------
-- =====================================================================
-- Ночное зрение, подсветка заданий, служебные отрисовки
-- Вынесено из cl_init.lua (r45): файл перерос лимит GMod на отправку клиенту.
-- =====================================================================
hook.Add("RenderScreenspaceEffects", "HS2_NightVision", function()
	if HS2_NVAmt <= 0 or not HS2_NVAllowed() then return end

	local c, k = HS2_NV_CFG, HS2_NVAmt * HS2_NVStrength()
	if k <= 0 then return end
	local t = HS2_NVTab
	t["$pp_colour_addr"] = c.addR * k
	t["$pp_colour_addg"] = c.addG * k
	t["$pp_colour_addb"] = c.addB * k
	t["$pp_colour_brightness"] = c.bright * k
	t["$pp_colour_contrast"] = 1 + (c.contrast - 1) * k
	t["$pp_colour_colour"] = 1 + (c.sat - 1) * k
	t["$pp_colour_mulr"] = c.mulR * k
	t["$pp_colour_mulg"] = c.mulG * k
	t["$pp_colour_mulb"] = c.mulB * k
	DrawColorModify(t)
end)

local HS2_NVGradU = Material("vgui/gradient-u")
local HS2_NVGradD = Material("vgui/gradient-d")
local HS2_NVGradL = Material("vgui/gradient-l")
local HS2_NVGradR = Material("vgui/gradient-r")

hook.Add("HUDPaint", "HS2_NVOverlay", function()
	if HS2_NVAmt <= 0 or not HS2_NVAllowed() then return end

	local k = HS2_NVAmt * HS2_NVStrength()
	if k <= 0 then return end
	local w, h = ScrW(), ScrH()

	-- виньетка: мягкое холодное затемнение краёв (тон синей тени)
	local va = math.Clamp(GetConVarNumber("hs2_nv_vignette"), 0, 1) * k * 200
	if va > 0 then
		surface.SetDrawColor(14, 22, 40, va)
		local ew, eh = w * 0.22, h * 0.26
		surface.SetMaterial(HS2_NVGradD) surface.DrawTexturedRect(0, 0, w, eh)
		surface.SetMaterial(HS2_NVGradU) surface.DrawTexturedRect(0, h - eh, w, eh)
		surface.SetMaterial(HS2_NVGradR) surface.DrawTexturedRect(0, 0, ew, h)
		surface.SetMaterial(HS2_NVGradL) surface.DrawTexturedRect(w - ew, 0, ew, h)
	end

	-- лёгкое зерно, обновляется ~20 раз/сек (без мерцания)
	local g = math.Clamp(GetConVarNumber("hs2_nv_grain"), 0, 1) * k
	if g > 0 then
		math.randomseed(math.floor(RealTime() * 20))
		surface.SetDrawColor(220, 235, 240, 22 * g)
		for i = 1, math.floor(260 * g) do
			surface.DrawRect(math.random(0, w), math.random(0, h), 2, 2)
		end
		math.randomseed(os.time())
	end
end)

--[[ FOOTSTEPS ]]

function GM:PlayerFootstep(ply, pos, foot, snd, volume, rf)
	if not IsValid(ply) then return end
	if ply:Team() ~= TEAM_HS_KILLER then return end

	if type(pk_pills) == "table" and isfunction(pk_pills.getMappedEnt) then
		if IsValid(pk_pills.getMappedEnt(ply)) then
			return true
		end
	end
end

--[[ CHASE MUSIC (client) ]]

HS2_ChaseState = { phase = 0, charID = "", channels = {}, vols = { 0, 0, 0, 0 }, on = {}, wanted = {}, token = 0, charLoaded = "", chaseWarned = false }
HS2_AmbientChannel = nil
HS2_AmbientVol = 0

-- Report each missing/broken asset at most once per minute, even when
-- chase targets switch repeatedly. Include BASS's actual error if present.
local musicWarnings={}
function HS2.WarnMusic(path,detail)
	local key=tostring(path)
	local now=RealTime()
	if (musicWarnings[key] or -1)>now then return end
	musicWarnings[key]=now+60
	print("[HS2] Music missing or broken: "..key.." ("..tostring(detail or "not mounted")..")")
end

-- глобальная: её же зовёт старт LMS
function HS2_ChaseStopLayers()
	local st = HS2_ChaseState

	st.token = (st.token or 0) + 1

	for _, ch in pairs(st.channels) do
		if IsValid(ch) then
			ch:Stop()
		end
	end

	st.channels = {}
	st.vols = { 0, 0, 0, 0 }
	st.on = {}
	st.wanted = {}
	st.loading = {}
	st.chaseWait = nil
	st.charLoaded = ""
	st.chaseWarned = false
end

-- слой грузится на паузе; Think запускает его С НАЧАЛА в момент, когда он становится нужен
local function HS2_ChaseLoadFile(i,f)
	local st=HS2_ChaseState
	st.loading=st.loading or {}
	if st.loading[i] or IsValid(st.channels[i]) then return end
	local path=HS2.ResolveMusicPath(f)
	if not path then HS2.WarnMusic(f,"not mounted; expected "..tostring(HS2.MusicPaths(f)[1])); return end
	local token=st.token or 0
	st.loading[i]=true
	sound.PlayFile(path,"noplay",function(ch,err,errName)
		if (HS2_ChaseState.token or 0)~=token then
			if IsValid(ch) then ch:Stop() end
			return
		end
		st.loading[i]=nil
		if not IsValid(ch) then HS2.WarnMusic(path,errName or err); return end
		ch:EnableLooping(true)
		ch:SetVolume(0)
		st.channels[i]=ch
		st.on[i]=false
		st.wanted[i]=false
	end)
end

local function HS2_ChaseStartLayers(charID)
	local cfg = HS2_CHASE_TRACKS[charID]

	if not cfg or not istable(cfg.layers) then return end

	HS2_ChaseStopLayers()

	HS2_ChaseState.charLoaded = charID

	for i, f in ipairs(cfg.layers) do
		HS2_ChaseLoadFile(i, f)
	end

	if cfg.chase and cfg.chase ~= "" then
		HS2_ChaseLoadFile(4, cfg.chase)
	end
end

net.Receive("HS2_Chase", function()
	local phase = net.ReadUInt(3)
	local charID = net.ReadString()

	-- r22: аддоны могут запретить погоню (например, Night-Guard смотрит камеры)
	if hook.Run("HS2_ChaseShouldStart") == false then
		phase = 0
	end

	HS2_ChaseState.phase = phase
	HS2_ChaseState.charID = charID

	if charID == "" then
		HS2_ChaseStopLayers()
	elseif charID ~= HS2_ChaseState.charLoaded then
		HS2_ChaseStartLayers(charID)
	end
end)

hook.Add("Think", "HS2_ChaseAudio", function()
	-- при активном LMS погоня глушится мгновенно, без фейда и без ожидания нета
	if GetGlobalBool("HS2_LMS", false) then
		if HS2_ChaseState.phase ~= 0 or next(HS2_ChaseState.channels) ~= nil then
			HS2_ChaseStopLayers()
		end

		return
	end

	-- r22: аддоны могут запретить погоню (например, Night-Guard смотрит камеры)
	if hook.Run("HS2_ChaseShouldStart") == false then
		if HS2_ChaseState.phase ~= 0 or next(HS2_ChaseState.channels) ~= nil then
			HS2_ChaseStopLayers()
			HS2_ChaseState.phase = 0
		end

		return
	end

	local st = HS2_ChaseState
	local cfg = st.charID ~= "" and HS2_CHASE_TRACKS and HS2_CHASE_TRACKS[st.charID] or nil

	if not cfg then return end

	local rate = (cfg.volume or 0.85) / math.max(0.1, cfg.fade or 1.2)

	local isKiller = IsValid(LocalPlayer()) and LocalPlayer():Team() == TEAM_HS_KILLER
	local layersOn = not isKiller or GetConVarNumber("hs2_chase_layers_killer") == 1

	for i = 1, 4 do
		local ch = st.channels[i]

		if IsValid(ch) then
			local gate = (i == 4 and GetConVarNumber("hs2_cl_chase") == 1) or (i < 4 and layersOn)
			local target = (st.phase == i and gate) and ((cfg.volume or 0.85) * HS2_Vol("chase")) or 0
			local wanted = target > 0

			-- слой стал нужен (первый вход или повторный) -> всегда с начала трека, с плавным входом
			if wanted and not st.wanted[i] then
				ch:SetTime(0)
				st.vols[i] = 0
				ch:SetVolume(0)

				if not st.on[i] then
					ch:Play()
					st.on[i] = true
				end
			end

			st.wanted[i] = wanted
			st.vols[i] = math.Approach(st.vols[i], target, FrameTime() * rate)
			ch:SetVolume(st.vols[i])

			-- затих и не нужен -> пауза (не крутится в фоне, чтобы при входе начать с нуля)
			if not wanted and st.on[i] and st.vols[i] <= 0.001 then
				ch:Pause()
				st.on[i] = false
			end
		end
	end

	--[[ r21: sound.PlayFile грузит файл асинхронно, поэтому канал 4 появляется чуть позже
	     смены фазы. Раньше предупреждение срабатывало в тот же тик и пугало зря.
	     Теперь ждём 3 секунды, потом один раз пробуем перезагрузить и только затем пишем. ]]
	if st.phase == 4 and not st.channels[4] then
		st.chaseWait = st.chaseWait or RealTime()
		if RealTime() - st.chaseWait > 3 and not st.chaseWarned then
			st.chaseWarned = true

			local cfg = HS2_CHASE_TRACKS and HS2_CHASE_TRACKS[HS2_ChaseState.charID]
			if cfg and isstring(cfg.chase) and cfg.chase ~= "" then
				HS2_ChaseLoadFile(4, cfg.chase)
			end

		end
	else
		st.chaseWait = nil
		st.chaseWarned = false
	end
end)

--[[ AMBIENT (общий для всех): трек и момент старта задаёт сервер
     (GlobalString HS2_AmbTrack, GlobalFloat HS2_AmbStart), клиент играет с той же позиции ]]

HS2_AmbientFile = ""
HS2_AmbientToken = 0
HS2_AmbientNextSync = 0

local function HS2_AmbientStop()
	HS2_AmbientToken = HS2_AmbientToken + 1

	if HS2_AmbientChannel and IsValid(HS2_AmbientChannel) then
		HS2_AmbientChannel:Stop()
	end

	HS2_AmbientChannel = nil
	HS2_AmbientVol = 0
	HS2_AmbientFile = ""
end

-- где должен быть трек сейчас по серверным часам
local function HS2_AmbientExpected(ch)
	local len = ch:GetLength()

	if not len or len <= 0 then return 0 end

	return math.max(0, CurTime() - GetGlobalFloat("HS2_AmbStart", CurTime())) % len
end

local function HS2_AmbientStart(f)
	HS2_AmbientStop()
	HS2_AmbientFile = f

	local token = HS2_AmbientToken
	local path=HS2.ResolveMusicPath(f)
	if not path then HS2.WarnMusic(f,"not mounted"); return end

	sound.PlayFile(path, "noplay", function(ch, err, errName)
		if token ~= HS2_AmbientToken then
			if ch then ch:Stop() end
			return
		end

		if not IsValid(ch) then HS2.WarnMusic(path,errName or err); return end

		ch:EnableLooping(true)
		ch:SetVolume(0)
		ch:SetTime(HS2_AmbientExpected(ch))
		ch:Play()

		HS2_AmbientChannel = ch
		HS2_AmbientVol = 0
		HS2_AmbientNextSync = RealTime() + 5
	end)
end

hook.Add("Think", "HS2_AmbientAudio", function()
	local amb = HS2_CHASE_TRACKS and HS2_CHASE_TRACKS.ambient
	local track = GetGlobalString("HS2_AmbTrack", "")

	if GetConVarNumber("hs2_cl_ambient") ~= 1 or not amb or track == "" or HS2_LMS_Info or GetGlobalBool("HS2_LMS", false) then
		if HS2_AmbientFile ~= "" then
			HS2_AmbientStop()
		end

		return
	end

	if HS2_AmbientFile ~= track then
		HS2_AmbientStart(track)
		return
	end

	local ch = HS2_AmbientChannel

	if not ch or not IsValid(ch) then return end

	-- раз в 5 сек подтягиваем позицию к серверной, если уехала больше чем на полсекунды
	if RealTime() >= HS2_AmbientNextSync then
		HS2_AmbientNextSync = RealTime() + 5

		local len = ch:GetLength()
		local want = HS2_AmbientExpected(ch)
		local diff = math.abs(ch:GetTime() - want)

		if len and len > 0 then diff = math.min(diff, len - diff) end

		if diff > 0.5 then
			ch:SetTime(want)
		end
	end

	local chaseActive = (HS2_ChaseState and HS2_ChaseState.phase or 0) > 0
	local target = chaseActive and 0 or ((amb.volume or 0.2) * HS2_Vol("ambient"))

	HS2_AmbientVol = math.Approach(HS2_AmbientVol or 0, target, FrameTime() * ((amb.volume or 0.2) / 1.5))
	ch:SetVolume(HS2_AmbientVol)
end)

--[[ DEPENDENCIES NOTICE ]]

timer.Simple(6, function()
	if not isfunction(HS2_MissingDeps) then return end

	local missing = HS2_MissingDeps()

	if not istable(missing) or #missing == 0 then return end

	local frame = vgui.Create("DFrame")
	frame:SetSize(430, 40 + #missing * 46 + 10)
	frame:Center()
	frame:SetTitle(HS2_T("dep_title"))
	frame:SetDraggable(true)
	frame:ShowCloseButton(true)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	HS2_UIFrameSounds(frame)

	frame.Paint = function(self, w, h)
		surface.SetDrawColor(28, 28, 34, 255)
		surface.DrawRect(0, 0, w, h)
	end

	local y = 34

	for _, dep in ipairs(missing) do
		local label = vgui.Create("DLabel", frame)
		label:SetPos(10, y)
		label:SetSize(290, 40)
		label:SetFont("HS2_Tiny")
		label:SetTextColor(Color(235, 235, 235))
		label:SetText(tostring(dep.name or "?") .. "  (" .. tostring(dep.kind or "?") .. ")")

		local btn = vgui.Create("DButton", frame)
		btn:SetPos(310, y)
		btn:SetSize(110, 40)
		btn:SetText(HS2_T("dep_open"))

		btn.DoClick = function()
			if dep.url and dep.url ~= "" then
				gui.OpenURL(dep.url)
			end
		end

		y = y + 46
	end
end)

--[[ TASK POINTS (client) ]]

HS2_TaskPoints = {}
HS2_TaskModels = {}

HS2_TASK_TYPE_COLORS = {
	code = Color(220, 190, 40),
	calib = Color(170, 80, 220),
	tune = Color(80, 140, 255),
	wires = Color(255, 140, 40),
	order = Color(90, 200, 150),
	switches = Color(230, 90, 120)
}

-- r16: модели заданий — пульты/щитки/терминалы из базовой HL2 (есть у всех). front — поворот (град),
-- чтобы «лицо» модели смотрело на открытую сторону; конусов больше нет
local HS2_TASK_MODELS = {
	code = { mdl = "models/props_combine/breenconsole.mdl", front = 0 },
	calib = { mdl = "models/props_lab/reciever_cart.mdl", front = 0 },
	tune = { mdl = "models/props_lab/servers.mdl", front = 0 },
	wires = { mdl = "models/props_c17/substation_circuitbreaker01a.mdl", front = 0 },
	order = { mdl = "models/props_c17/consolebox01a.mdl", front = 0 },
	switches = { mdl = "models/props_c17/substation_circuitbreaker01a.mdl", front = 0 },
}
local HS2_TASK_FALLBACK = { mdl = "models/props_lab/reciever_cart.mdl", front = 0 }
for _, v in pairs(HS2_TASK_MODELS) do util.PrecacheModel(v.mdl) end
util.PrecacheModel(HS2_TASK_FALLBACK.mdl)

-- Pack 1: оружейные модели TFA (Luck — Desert Eagle, Night-Guard — Taser) и их fallback-варианты.
-- Без precache клиент может не загрузить модель при первом Draw (ClientsideModel), weapon не привязывается
-- к анимациям/отдаче — добавляем явно, рядом с прекатом моделей заданий.
for _, m in ipairs({
	"models/weapons/w_thanezdeagle1.mdl", -- Luck: Desert Eagle (TFA)
	"models/weapons/w_pistol.mdl",         -- fallback: пистолет HL2
	"models/weapons/v_thanezdeagle2.mdl", -- Luck: видимый выстрел, DE
	"models/weapons/c_pistol.mdl",        -- fallback: видимый выстрел, пистолет HL2
	"models/realistic_police/taser/w_taser.mdl", -- Night-Guard: Taser (TFA)
	"models/realistic_police/taser/c_taser.mdl", -- Night-Guard: видимый выстрел, Taser
}) do util.PrecacheModel(m) end

-- задания видны только в раунде (и админу в редакторе точек)
function HS2_TasksVisible()
	return GetGlobalInt("HS2_State", 0) == 1 or HS2_EditorOn == true
end

-- самая открытая сторона: 8 горизонтальных трасс на высоте 40, берём самую длинную
local function OpenYaw(pos)
	local best, bestD = 0, -1
	for i = 0, 7 do
		local yaw = i * 45
		local dir = Angle(0, yaw, 0):Forward()
		local tr = util.TraceLine({ start = pos + Vector(0, 0, 40), endpos = pos + Vector(0, 0, 40) + dir * 300, mask = MASK_SOLID_BRUSHONLY })
		local d = tr.Fraction
		if d > bestD + 0.01 then best, bestD = yaw, d end
	end
	return best
end

-- r19 (i): компактные задания — масштаб по габаритам модели (GetModelBounds), только уменьшение
local function TaskModelScale(m)
	local lim = HS2_CVN("hs2_task_model_size", 48)
	if lim <= 0 then return 1 end
	local mn, mx = m:GetModelBounds()
	if not mn then return 1 end
	local d = mx - mn
	local big = math.max(d.x, d.y, d.z)
	if big <= 1 then return 1 end
	return math.Clamp(lim / big, 0.2, 1)
end

local function PlaceTaskModel(m, pos, front, sc)
	sc = sc or 1
	-- стоит на полу: трасса вниз только по миру, низ модели (OBBMins) на точке удара
	local tr = util.TraceLine({ start = pos + Vector(0, 0, 24), endpos = pos - Vector(0, 0, 256), mask = MASK_SOLID_BRUSHONLY })
	if tr.Hit then pos = tr.HitPos end
	local yaw = OpenYaw(pos)
	local ang = Angle(0, yaw + (front or 0), 0)
	local mn, mx = m:GetModelBounds()
	if not mn then mn, mx = m:OBBMins(), m:OBBMaxs() end
	mn, mx = mn * sc, mx * sc
	local r = math.max(math.abs(mn.x), math.abs(mn.y), mx.x, mx.y) * 0.9
	local hmin, hmax = Vector(-r, -r, 2), Vector(r, r, math.max(8, mx.z - mn.z - 2))
	-- стена за спиной ближе 64 ед.? ставим вплотную к ней (если модель туда влезает)
	local back = util.TraceLine({ start = pos + Vector(0, 0, 40), endpos = pos + Vector(0, 0, 40) - Angle(0, yaw, 0):Forward() * 64, mask = MASK_SOLID_BRUSHONLY })
	if back.Hit and math.abs(back.HitNormal.z) < 0.3 then
		local cand = Vector(back.HitPos.x, back.HitPos.y, pos.z) + Angle(0, yaw, 0):Forward() * (r + 2)
		local h = util.TraceHull({ start = cand, endpos = cand, mins = hmin, maxs = hmax, mask = MASK_SOLID_BRUSHONLY })
		if not h.StartSolid and cand:Distance(pos) < 56 then pos = cand end
	end
	-- в стене? отодвигаем к открытой стороне (не дальше 40 ед., чтобы точка задания осталась рядом)
	local dir = Angle(0, yaw, 0):Forward()
	for step = 0, 5 do
		local p = pos + dir * (step * 8)
		local h = util.TraceHull({ start = p, endpos = p, mins = hmin, maxs = hmax, mask = MASK_SOLID_BRUSHONLY })
		if not h.StartSolid then pos = p break end
	end
	pos = pos - Vector(0, 0, mn.z - 0.5) -- чуть утоплена, без зазора под моделью
	m:SetPos(pos)
	m:SetAngles(ang)
end

function HS2_RebuildTaskModels()
	for _, m in pairs(HS2_TaskModels) do
		if IsValid(m) then m:Remove() end
	end
	HS2_TaskModels = {}
	if not HS2_TasksVisible() then return end

	for _, t in ipairs(HS2_TaskPoints or {}) do
		local def = HS2_TASK_MODELS[t.type or ""] or HS2_TASK_FALLBACK
		if not file.Exists(def.mdl, "GAME") then def = HS2_TASK_FALLBACK end
		local m = ClientsideModel(def.mdl)
		if IsValid(m) then
			local sc = TaskModelScale(m)
			if sc < 1 then m:SetModelScale(sc, 0) end
			PlaceTaskModel(m, Vector(t.pos[1] or 0, t.pos[2] or 0, t.pos[3] or 0), def.front, sc)
			if t.done then
				m:SetColor(Color(80, 200, 80))
			elseif t.type and HS2_TASK_TYPE_COLORS[t.type] then
				local c = HS2_TASK_TYPE_COLORS[t.type]
				m:SetColor(Color((c.r + 255) / 2, (c.g + 255) / 2, (c.b + 255) / 2))
			end
			m:Spawn()
			m.hs2Task = t
			table.insert(HS2_TaskModels, m)
		end
	end
end

-- ---- hs2_ui_panels.lua ----------------------------------------
-- =====================================================================
-- Панели интерфейса: список игроков, редактор внешности
-- Вынесено из cl_init.lua (r45): файл перерос лимит GMod на отправку клиенту.
-- =====================================================================
hook.Add("HUDPaint", "HS2_PlayersPanel", function()
	if GetConVarString("hs2_hud_skin") == "forsaken" then
		if HS2_HideAvatars then HS2_HideAvatars() end
		return
	end
	if GetGlobalInt("HS2_State", 0) ~= 1 then
		if next(HS2_AB.av) or #HS2_AB.order > 0 then HS2_ABClear() end -- r19: и строки прошлого раунда тоже
		if IsValid(HS2_TopAv) then HS2_TopAv:SetVisible(false) end
		return
	end
	if HS2_HUDHidden() then HS2_HideAvatars() return end

	HS2_UpdateHUDAnim()

	local me = LocalPlayer()
	if not IsValid(me) then return end

	local now = RealTime()
	local list = HS2_CVN("hs2_alive_banner", 1) ~= 0
	if list then
		HS2_ABUpdate(now)
	elseif next(HS2_AB.av) then
		HS2_ABClear()
	end

	local killers, aliveS = {}, 0
	for _, pl in player.Iterator() do
		if pl:Alive() then
			if pl:Team() == TEAM_HS_KILLER then
				killers[#killers + 1] = pl:Nick()
			elseif pl:Team() == TEAM_HS_SURVIVOR and not HS2_IsSpectatorCl(pl) then
				aliveS = aliveS + 1
			end
		end
	end

 	local O, R = HS2_AB.order, HS2_AB.rows
 	local A = HS2_HA
 	local fa = A.alpha / 255
	local x, y, w = 14 + A.left, 14, 250
	local rosterCount = #HS2_AB.order
	local rh = rosterCount > 12 and 16 or (rosterCount > 8 and 18 or 21)
	local gap, listY = 2, 94
	local maxRows = math.max(3, math.floor((ScrH() * 0.55 - y - listY) / (rh + gap)))
	local nRows = list and math.min(#O, maxRows) + ((#O > maxRows) and 1 or 0) or 0
	local h = listY - 6 + (nRows > 0 and (nRows * (rh + gap) + 6) or 0)

	-- r16: карточка снова бежевая «бумага» арт-HUD: синяя тень, чёрный рваный обод
	draw.NoTexture()
	surface.SetDrawColor(28, 50, 110, 150 * fa)
	surface.DrawPoly(HS2_HandPoly(x + 5, y + 5, w, h, 731, 4))
	surface.SetDrawColor(5, 1, 7, 235 * fa)
	surface.DrawPoly(HS2_HandPoly(x - 3, y - 3, w + 6, h + 6, 732, 4))
	surface.SetDrawColor(181, 167, 141, 245 * fa)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, 733, 3))
	surface.SetDrawColor(120, 106, 88, 200 * fa)
	surface.DrawPoly(HS2_HandPoly(x + 56, y + 6, w - 66, 3, 734, 1))
	surface.DrawPoly(HS2_HandPoly(x + 10, y + 61, w - 20, 3, 735, 1))

	-- аватар в рваной рамке
	if not IsValid(HS2_TopAv) then
		HS2_TopAv = vgui.Create("AvatarImage")
		HS2_TopAv:SetSize(36, 36)
		HS2_TopAv:SetPaintedManually(true)
		HS2_TopAv:SetPlayer(me, 64)
	end
	HS2_TopAv:SetVisible(true)
	surface.SetDrawColor(5, 1, 7, 255 * fa)
	surface.DrawPoly(HS2_HandPoly(x + 6, y + 8, 44, 44, 736, 2))
	HS2_TopAv:SetSize(36, 36)
	HS2_TopAv:SetPos(x + 10, y + 12)
	HS2_TopAv:SetAlpha(210 * fa)
	HS2_TopAv:PaintManual()
	-- r19: после PaintManual аватара (и текста) у surface остаётся чужая текстура — DrawPoly плашек ниже
	-- красился аватаркой/глифами шрифта (баг цвета карточки). Сбрасываем перед каждым рисованием полигонов.
	draw.NoTexture()
	-- лёгкая «дымка» поверх аватара: приглушает, таинственнее
	surface.SetDrawColor(181, 167, 141, 50 * fa)
	surface.DrawRect(x + 10, y + 12, 36, 36)

	local paper = Color(30, 22, 20, 240 * fa)
	local dim = Color(78, 64, 56, 230 * fa)
	local tx, tw = x + 56, w - 66


	local t = me:Team()
	local role = (not me:Alive()) and HS2_T("ov_role_dead") or (t == TEAM_HS_KILLER and HS2_T("ov_role_kill") or HS2_T("ov_role_surv"))
	local character = HS2_FindCharacter(me:GetNWString("HS2_CharID", ""))
	local char = character and HS2_CharName(character) or me:GetNWString("HS2_CharName", "")

	draw.SimpleText(HS2_FitText(me:Nick(), HS2_UI.fontSmall, tw), HS2_UI.fontSmall, tx, y + 17, paper, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(HS2_FitText(role .. (char ~= "" and (" · " .. char) or ""), "HS2_ScoreSmall", tw), "HS2_ScoreSmall", tx, y + 34, dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	local kt = HS2_T("ov_kill", #killers) .. (#killers > 0 and (" (" .. table.concat(killers, ", ") .. ")") or "")
	draw.SimpleText(HS2_FitText(kt, "HS2_ScoreSmall", tw), "HS2_ScoreSmall", tx, y + 51, Color(150, 34, 40, 235 * fa), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	-- плашка «Выживших: N»: синяя тень, чернильный обод, мятная заливка, тёмный текст
	local st = HS2_T("ov_surv", aliveS)
	surface.SetFont("HS2_ScoreSmall")
	local sw = surface.GetTextSize(st) + 20
	draw.NoTexture()
	surface.SetDrawColor(40, 90, 210, 170 * fa)
	surface.DrawPoly(HS2_HandPoly(x + 10, y + 68, sw + 2, 24, 741, 2))
	surface.SetDrawColor(5, 1, 7, 235 * fa)
	surface.DrawPoly(HS2_HandPoly(x + 7, y + 66, sw + 4, 26, 742, 3))
	local mint = HS2_PASTEL.mint
	surface.SetDrawColor(mint.r, mint.g, mint.b, 245 * fa)
	surface.DrawPoly(HS2_HandPoly(x + 9, y + 68, sw, 22, 743, 2))
	draw.SimpleText(st, "HS2_ScoreSmall", x + 17, y + 79, Color(22, 18, 30, 245 * fa), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local used = {}
	if nRows > 0 then
		local rx, rw = x + 10, w - 20
		local yy = y + listY
		for i, p in ipairs(O) do
			if i > maxRows then
				draw.SimpleText("+" .. (#O - maxRows), "HS2_ScoreSmall", rx + 8, yy + rh / 2, paper, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				break
			end
			local r = R[p]
			local k = r.dead and (1 - 0.45 * math.Clamp((now - r.dead) / 0.6, 0, 1)) or 1
			local ra = fa * k
			local seed = 750 + i * 3
			local avatarSize = math.min(16, rh - 2)
			draw.NoTexture()
			surface.SetDrawColor(5, 1, 7, 200 * ra)
			surface.DrawPoly(HS2_HandPoly(rx - 1, yy - 1, rw + 2, rh + 2, seed + 1, 2))
			if r.dead then surface.SetDrawColor(214, 150, 140, 245 * ra) else surface.SetDrawColor(206, 194, 166, 245 * ra) end
			surface.DrawPoly(HS2_HandPoly(rx, yy, rw, rh, seed + 2, 2))

			local av = HS2_AB.av[p]
			if IsValid(p) and not IsValid(av) then
				av = vgui.Create("AvatarImage")
				av:SetSize(avatarSize, avatarSize)
				av:SetPaintedManually(true)
				av:SetPlayer(p, 32)
				HS2_AB.av[p] = av
			end
			if IsValid(av) then
				used[p] = true
				av:SetVisible(true)
				av:SetSize(avatarSize, avatarSize)
				av:SetPos(rx + 4, yy + (rh - avatarSize) / 2)
				av:SetAlpha(220 * ra)
				av:PaintManual()
			end

			local nick = HS2_FitText(r.nick or "?", "HS2_ScoreSmall", rw - avatarSize - 22)
			local col = r.dead and Color(120, 24, 28, 240 * ra) or Color(30, 22, 20, 240 * ra)
			draw.SimpleText(nick, "HS2_ScoreSmall", rx + 10 + avatarSize + 4, yy + rh / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if r.dead then
				local nw = surface.GetTextSize(nick)
				draw.NoTexture()
				surface.SetDrawColor(120, 24, 28, 240 * ra)
				surface.DrawRect(rx + 8 + avatarSize, yy + rh / 2, (nw + 4) * math.Clamp((now - r.dead) / 0.3, 0, 1), 2)
			end
			yy = yy + rh + gap
		end
	end
	for p, av in pairs(HS2_AB.av) do
		if not used[p] and IsValid(av) then av:SetVisible(false) end
	end
end)

hook.Add("HUDPaint", "HS2_TaskMarkers", function()
	if GetGlobalInt("HS2_State", 0) ~= 1 then return end
	if HS2_HUDHidden() then return end

	HS2_UpdateHUDAnim()
 	
	local A = HS2_HA
 	local me = LocalPlayer()

	if not IsValid(me) then return end

	local myPos = me:GetPos()
	local nearest = nil
	local nd = 1e9

	for _, t in ipairs(HS2_TaskPoints or {}) do
		local pos = Vector(t.pos[1] or 0, t.pos[2] or 0, t.pos[3] or 0)
		local d = myPos:Distance(pos)

		if not t.done and d < nd then
			nd = d
			nearest = t
		end
	end

	if GetGlobalInt("HS2_State", 0) ~= 1 or not nearest or nd > 80 or not me:Alive() or me:Team() ~= TEAM_HS_SURVIVOR then return end
	if IsValid(HS2_TaskUI) then return end

	-- плашка в палитре O-меню, ширина по тексту
	local txt = HS2_T("task_hint_" .. (nearest.type or "code"))
	surface.SetFont(HS2_UI.fontSmall)
	local tw = surface.GetTextSize(txt)
	local w, h = tw + 40, 40
	local x = ScrW() / 2 - w / 2
	local y = ScrH() - 140 + A.bottom
	HS2_ArtPlate(x, y, w, h, A.alpha, 77)
	draw.SimpleText(txt, HS2_UI.fontSmall, x + w / 2, y + h / 2, Color(30, 22, 20, A.alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

--[[ MODEL BROWSER (single, no queue, locks from RestrictedList) ]]

HS2_ModelFrame = nil
HS2_ModelGrid = nil
HS2_ModelSearch = nil
HS2_ModelPreview = nil
HS2_ModelNameLabel = nil
HS2_ModelSelected = nil

HS2_RestrictedModels = HS2_RestrictedModels or {}
HS2_CosmeticsCatalog = HS2_CosmeticsCatalog or {}

local HS2_LockMat = Material("icon16/lock.png")

-- Единственный источник замков: сервер шлёт ПОЛНЫЙ список забаненных моделей.
net.Receive("HS2_RestrictedList", function()
	local list = net.ReadTable() or {}

	HS2_RestrictedModels = {}

	for _, m in ipairs(list) do
		HS2_RestrictedModels[m] = true
	end

	if IsValid(HS2_ModelGrid) then
		HS2_RebuildModelGrid()
	end
end)

local function HS2_ModelCatalog()
	local out = {}
	local seen = {}

	local function Add(name, model)
		if not model or model == "" or seen[model] then return end

		seen[model] = true

		table.insert(out, { name = tostring(name or model), model = model })
	end

	if player_manager and player_manager.AllValidModels then
		for name, model in pairs(player_manager.AllValidModels()) do
			Add(name, model)
		end
	end

	for _, c in ipairs(HS2_COSMETICS or {}) do
		Add(c.name, c.model)
	end

	for _, c in ipairs(HS2_CosmeticsCatalog or {}) do
		Add(c.name, c.model)
	end

	for _, skin in pairs(HS2_SKINS or {}) do
		Add(HS2_CharName(skin), skin.model)
	end

	table.sort(out, function(a, b)
		return string.lower(a.name or "") < string.lower(b.name or "")
	end)

	return out
end

function HS2_ApplyModelPreviewAppearance(model, settings)
	if not IsValid(HS2_ModelPreview) or not IsValid(HS2_ModelPreview.Entity) then return end
	if HS2_ModelPreview.Entity:GetModel() ~= model then return end
	settings = istable(settings) and settings or {}

	local ent = HS2_ModelPreview.Entity
	local skinCount = math.max(ent:SkinCount() or 1, 1)
	ent:SetSkin(math.Clamp(math.floor(tonumber(settings.skin) or 0), 0, skinCount - 1))

	local bodygroups = settings.bodygroups or {}
	for _, group in ipairs(ent:GetBodyGroups() or {}) do
		local value = tonumber(bodygroups[group.id] or bodygroups[tostring(group.id)]) or 0
		ent:SetBodygroup(group.id, math.Clamp(math.floor(value), 0, math.max((group.num or 1) - 1, 0)))
	end
end

local function HS2_AppearanceSlider(parent, label, min, max, decimals, initial, changed)
	local slider = vgui.Create("DNumSlider", parent)
	slider:Dock(TOP)
	slider:DockMargin(8, 2, 12, 2)
	slider:SetTall(34)
	slider:SetText(label)
	slider:SetMinMax(min, max)
	slider:SetDecimals(decimals)
	slider:SetValue(initial)
	slider.OnValueChanged = function(_, value)
		changed(decimals == 0 and math.floor(value + 0.5) or math.Round(value, decimals))
	end
	return slider
end

local function HS2_StoreAppearanceField(target, field)
	return function(value) target[field] = value end
end

local function HS2_StoreAppearanceVisibility(target)
	return function(_, value) target.visible = value end
end

local function HS2_StoreBodygroup(bodygroups, groupID)
	return function(value)
		bodygroups[groupID] = value
		if IsValid(HS2_ModelPreview) and IsValid(HS2_ModelPreview.Entity) then
			HS2_ModelPreview.Entity:SetBodygroup(groupID, value)
		end
	end
end

function HS2_OpenAppearanceEditor()
	local model = HS2_ModelSelected
	if not model then return end
	if HS2_ModelAppearanceModel ~= model then
		HS2_RequestCosmetics(model)
		HS2_ShowToast(HS2_TR("Загружаю параметры модели. Откройте настройки ещё раз через секунду.", "Loading model settings. Open the editor again in a moment."), 0, 3)
		return
	end
	if IsValid(HS2_AppearanceEditor) then HS2_AppearanceEditor:Remove() end

	local frame = vgui.Create("DFrame")
	frame:SetSize(560, math.min(ScrH() - 80, 720))
	frame:Center()
	frame:SetTitle(HS2_TR("Настройка модели и эффектов", "Model and effect customization"))
	frame:SetSizable(true)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(true)
	HS2_UIFrameSounds(frame)
	HS2_SetUI_Frame(frame)
	frame.OnClose = function() HS2_AppearanceEditor = nil end
	HS2_AppearanceEditor = frame

	local appearance = HS2_ModelAppearanceSettings or {}
	local modelSettings = appearance.modelSettings or {}
	local bodygroups = table.Copy(modelSettings.bodygroups or {})
	local effects = {}
	for _, id in ipairs({ "survivor_luck", "survivor_nightguard", "survivor_trapper", "survivor_angel" }) do
		local saved = appearance.effects and appearance.effects[id] or {}
		effects[id] = {
			visible = saved.visible ~= false,
			scale = math.Clamp(tonumber(saved.scale) or 1, 0.5, 2),
			x = math.Clamp(tonumber(saved.x) or 0, -12, 12),
			y = math.Clamp(tonumber(saved.y) or 0, -12, 12),
			z = math.Clamp(tonumber(saved.z) or 0, -12, 12),
		}
	end
	local skin = math.max(math.floor(tonumber(modelSettings.skin) or 0), 0)

	local sheet = vgui.Create("DPropertySheet", frame)
	sheet:Dock(FILL)
	sheet:DockMargin(8, 8, 8, 50)

	local modelPage = vgui.Create("DScrollPanel", sheet)
	modelPage:Dock(FILL)
	local entity = IsValid(HS2_ModelPreview) and HS2_ModelPreview.Entity or nil
	if IsValid(entity) and entity:GetModel() == model then
		local skinCount = math.max(entity:SkinCount() or 1, 1)
		HS2_AppearanceSlider(modelPage, HS2_TR("Скин", "Skin"), 0, skinCount - 1, 0, skin, function(value)
			skin = value
			if IsValid(HS2_ModelPreview) and IsValid(HS2_ModelPreview.Entity) then
				HS2_ModelPreview.Entity:SetSkin(value)
			end
		end)

		local groups = entity:GetBodyGroups() or {}
		if #groups == 0 then
			local label = vgui.Create("DLabel", modelPage)
			label:Dock(TOP)
			label:DockMargin(10, 12, 10, 4)
			label:SetTall(34)
			label:SetWrap(true)
			label:SetTextColor(color_white)
			label:SetText(HS2_TR("У этой модели нет настраиваемых bodygroups.", "This model has no configurable bodygroups."))
		end
		for _, group in ipairs(groups) do
			local groupID, maximum = group.id, math.max((group.num or 1) - 1, 0)
			local value = tonumber(bodygroups[groupID] or bodygroups[tostring(groupID)]) or 0
			HS2_AppearanceSlider(modelPage, tostring(group.name or ("Bodygroup " .. groupID)), 0, maximum, 0, value,
				HS2_StoreBodygroup(bodygroups, groupID))
		end
	else
		local label = vgui.Create("DLabel", modelPage)
		label:Dock(TOP)
		label:SetTall(40)
		label:SetTextColor(color_white)
		label:SetText(HS2_TR("Сначала выберите корректную модель из списка.", "Select a valid model from the list first."))
	end
	sheet:AddSheet(HS2_TR("Модель", "Model"), modelPage)

	local effectsPage = vgui.Create("DScrollPanel", sheet)
	effectsPage:Dock(FILL)
	local kitNames = {
		survivor_luck = "Luck",
		survivor_nightguard = "Night-guard",
		survivor_trapper = "Trapper",
		survivor_angel = "Angel",
	}
	for _, id in ipairs({ "survivor_luck", "survivor_nightguard", "survivor_trapper", "survivor_angel" }) do
		local settings = effects[id]
		local title = vgui.Create("DLabel", effectsPage)
		title:Dock(TOP)
		title:DockMargin(8, 8, 8, 0)
		title:SetTall(24)
		title:SetFont("DermaDefaultBold")
		title:SetTextColor(Color(120, 200, 255))
		title:SetText(kitNames[id])

		local visible = vgui.Create("DCheckBoxLabel", effectsPage)
		visible:Dock(TOP)
		visible:DockMargin(10, 2, 8, 0)
		visible:SetTall(24)
		visible:SetText(HS2_TR("Показывать на персонаже", "Show on character"))
		visible:SetTextColor(color_white)
		visible:SetValue(settings.visible and 1 or 0)
		visible.OnChange = HS2_StoreAppearanceVisibility(settings)

		for _, item in ipairs({
			{ "scale", HS2_TR("Размер", "Scale"), 0.5, 2, 1 },
			{ "x", HS2_TR("Смещение вправо/влево", "Horizontal offset"), -12, 12, 1 },
			{ "y", HS2_TR("Смещение вверх/вниз", "Vertical offset"), -12, 12, 1 },
			{ "z", HS2_TR("Смещение вперёд/назад", "Depth offset"), -12, 12, 1 },
		}) do
			HS2_AppearanceSlider(effectsPage, item[2], item[3], item[4], item[5], settings[item[1]],
				HS2_StoreAppearanceField(settings, item[1]))
		end
	end
	sheet:AddSheet(HS2_TR("Эффекты", "Effects"), effectsPage)

	local save = vgui.Create("DButton", frame)
	save:Dock(BOTTOM)
	save:DockMargin(10, 0, 10, 10)
	save:SetTall(34)
	save:SetText(HS2_TR("Сохранить настройки", "Save customization"))
	save.DoClick = function()
		if GetGlobalInt("HS2_State", 0) ~= 0 then
			HS2_ShowToast(HS2_TR("Настройки доступны только в лобби.", "Customization is only available in the lobby."), 2, 3)
			return
		end
		net.Start("HS2_SaveAppearance")
		net.WriteString(model)
		net.WriteTable({ skin = skin, bodygroups = bodygroups, effects = effects })
		net.SendToServer()
	end
end

function HS2_AddModelIcon(entry, restricted)
	if not IsValid(HS2_ModelGrid) then return end

	local icon = HS2_ModelGrid:Add("SpawnIcon")
	icon:SetSize(64, 64)
	icon:SetModel(entry.model)
	icon:SetTooltip(entry.name)
	icon.hs2_model = entry.model
	icon.hs2_name = entry.name
	icon.hs2_restricted = restricted
	icon:SetAlpha(restricted and 110 or 255)

	icon.PaintOver = function(self, w, h)
		if self.hs2_restricted then
			surface.SetDrawColor(30, 30, 34, 170)
			surface.DrawRect(0, 0, w, h)

			surface.SetMaterial(HS2_LockMat)
			surface.SetDrawColor(255, 255, 255, 220)
			surface.DrawTexturedRect(w / 2 - 8, h / 2 - 8, 16, 16)
		end

		if HS2_ModelSelected == self.hs2_model then
			surface.SetDrawColor(120, 200, 255, 255)
			surface.DrawOutlinedRect(1, 1, w - 2, h - 2, 2)
		end
	end

	icon.DoClick = function(self)
		HS2_PlayUISound("click")

		HS2_ModelSelected = self.hs2_model

		if IsValid(HS2_ModelPreview) then
			HS2_PreviewSetup(HS2_ModelPreview, self.hs2_model, { yaw = 25, drag = true })
		end

		if IsValid(HS2_ModelNameLabel) then
			HS2_ModelNameLabel:SetText(self.hs2_name)
		end
		HS2_RequestCosmetics(self.hs2_model)
	end

	icon.OpenMenu = function(self)
		if not LocalPlayer():IsSuperAdmin() then return end

		local menu = DermaMenu()

		if self.hs2_restricted then
			menu:AddOption(HS2_T("models_unban"), function()
				HS2_AdminSend("restrict", self.hs2_model, "off")
			end)
		else
			menu:AddOption(HS2_T("models_ban"), function()
				HS2_AdminSend("restrict", self.hs2_model, "on")
			end)
		end

		menu:Open()
	end
end

function HS2_RebuildModelGrid()
	if not IsValid(HS2_ModelGrid) or not IsValid(HS2_ModelSearch) then return end

	HS2_ModelGrid:Clear()

	local filter = string.lower(HS2_ModelSearch:GetValue() or "")
	local isSuper = LocalPlayer():IsSuperAdmin()

	for _, entry in ipairs(HS2_ModelCatalog()) do
		local restricted = HS2_RestrictedModels[entry.model] == true

		local passFilter = filter == ""
			or string.find(string.lower(entry.name or ""), filter, 1, true) ~= nil
			or string.find(string.lower(entry.model or ""), filter, 1, true) ~= nil

		if (not restricted or isSuper) and passFilter then
			HS2_AddModelIcon(entry, restricted)
		end
	end
end

-- ---- hs2_lms_ui.lua ----------------------------------------
-- =====================================================================
-- LMS: плашка трека, строки песни, голосовые плашки, диагностика
-- Вынесено из cl_init.lua (r45): файл перерос лимит GMod на отправку клиенту.
-- =====================================================================
timer.Create("HS2_VoiceVolume", 0.2, 0, function()
	local listener = LocalPlayer()

	if not IsValid(listener) then return end

	for _, talker in ipairs(player.GetAll()) do
		if IsValid(talker) and talker ~= listener and not talker:IsMuted() then
			HS2_UpdateVoiceVolume(listener, talker)
		end
	end
end)

--[[ ПЛАШКА «КТО ГОВОРИТ» (справа, вместо стандартной панели GMod).
     Арт художника materials/hs2/hud/voice_plate.png (372x144, фон прозрачный): слева квадрат
     в чёрной рамке под аватар, справа полоса под ник, внизу рваная полоска — чёрточки громкости.
     Плашки складываются стопкой снизу вверх, появляются и гаснут плавно.
     Показываем только тех, кого слышно: сервер не шлёт голос, если нельзя (PlayerCanHearPlayersVoice),
     а клиентская громкость 0 (наблюдатель для живого, за радиусом) — тоже прячет плашку. ]]
local VP_W, VP_H = 372, 144
local VP_AVATAR = { x = 49, y = 43, s = 56 }       -- в координатах арта (бежевое окно в рамке)
local VP_NAME = { x = 136, y = 72, r = 350 }
local VP_METER = { x = 157, y = 116, r = 298, h = 13, n = 16 }
local VP_STEP = 0.86                                 -- шаг стопки в долях высоты (рваные края чуть заходят друг на друга)
local VP_MAX = 6
local VP_INK = Color(34, 26, 20)
local VP_DEAD_INK = Color(96, 88, 80)

local HS2_VP = {}
local HS2_VPMat
local HS2_VPFontH

-- r40: плашку вернули — она рисовалась нашим артом, но была выключена жёстким false
local HS2_VPConVar = CreateClientConVar("hs2_cl_voicepanel", "1", true, false,
	"HS2: рисовать свою плашку «кто говорит» (0 = стандартная панель GMod)")

local function HS2_VPEnabled()
	return HS2_VPConVar:GetBool()
end

local function HS2_VPScale()
	return math.Clamp(ScrH() * 0.30, 190, 340) / VP_W
end

local function HS2_VPFont(s)
	local h = math.max(12, math.floor(30 * s + 0.5))

	if HS2_VPFontH ~= h then
		HS2_VPFontH = h
		surface.CreateFont("HS2_VoiceName", {
			font = (HS2_FONT_CFG and HS2_FONT_CFG.family) or "HS2 Pangolin",
			size = h, weight = 700, extended = true, antialias = true
		})
	end

	return "HS2_VoiceName"
end

local function HS2_VPFit(text, font, maxW)
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW then return text end

	local chars = {}
	for _, c in utf8.codes(text) do chars[#chars + 1] = utf8.char(c) end

	while #chars > 1 do
		chars[#chars] = nil
		local t = table.concat(chars) .. "…"
		if surface.GetTextSize(t) <= maxW then return t end
	end

	return "…"
end

local function HS2_VPDrop(ply)
	local e = HS2_VP[ply]
	if e and IsValid(e.av) then e.av:Remove() end
	HS2_VP[ply] = nil
end

hook.Add("PlayerStartVoice", "HS2_VoiceVolStart", function(talker)
	local listener = LocalPlayer()

	if IsValid(listener) and IsValid(talker) and not talker:IsMuted() then
		HS2_UpdateVoiceVolume(listener, talker)
	end

	if IsValid(talker) and HS2_VPEnabled() then
		local e = HS2_VP[talker]

		if not e then
			e = { a = 0, vol = 0, seed = talker:EntIndex() * 7.31 }
			HS2_VP[talker] = e
		end

		e.talking = true
		e.since = e.since or RealTime()

		if not IsValid(e.av) then
			e.av = vgui.Create("AvatarImage")
			e.av:SetPaintedManually(true)
			e.av:SetPlayer(talker, 64)
		end
	end

	-- true = не создавать стандартную плашку войса GMod
	return true
end)

hook.Add("HUDPaint", "HS2_VoicePanel", function()
	if not HS2_VPEnabled() then
		for ply in pairs(HS2_VP) do HS2_VPDrop(ply) end
		return
	end

	if not next(HS2_VP) then return end

	HS2_VPMat = HS2_VPMat or Material("hs2/hud/voice_plate.png", "smooth noclamp")

	local me = LocalPlayer()
	local ft = FrameTime()
	local list = {}

	for ply, e in pairs(HS2_VP) do
		if not IsValid(ply) then
			HS2_VPDrop(ply)
		else
			-- слышно ли его сейчас (свою плашку показываем всегда, пока говоришь)
			local audible = ply == me or (not ply:IsMuted() and ply:GetVoiceVolumeScale() > 0.02)
			local want = (e.talking and audible) and 1 or 0

			e.a = math.Approach(e.a, want, ft * (want > e.a and 6 or 2.5))
			e.vol = Lerp(math.min(ft * 14, 1), e.vol, e.talking and ply:VoiceVolume() or 0)

			if e.a <= 0 and not e.talking then
				HS2_VPDrop(ply)
			elseif e.a > 0 then
				list[#list + 1] = { ply = ply, e = e }
			end
		end
	end

	table.sort(list, function(x, y) return (x.e.since or 0) < (y.e.since or 0) end)

	local s = HS2_VPScale()
	local w, h = VP_W * s, VP_H * s
	local font = HS2_VPFont(s)
	local x0 = ScrW() - w - 10 * s
	local yBottom = ScrH() * 0.80

	for i = 1, math.min(#list, VP_MAX) do
		local ply, e = list[i].ply, list[i].e
		local a = e.a
		local slide = (1 - a) * (1 - a) * 60 * s
		local x = x0 + slide
		local y = yBottom - h - (i - 1) * h * VP_STEP

		surface.SetMaterial(HS2_VPMat)
		surface.SetDrawColor(255, 255, 255, 255 * a)
		surface.DrawTexturedRect(x, y, w, h)

		-- аватар в окне арта (рамка нарисована художником)
		local ax, ay, as = x + VP_AVATAR.x * s, y + VP_AVATAR.y * s, VP_AVATAR.s * s

		if IsValid(e.av) then
			e.av:SetPos(ax, ay)
			e.av:SetSize(as, as)
			e.av:SetAlpha(255 * a)
			e.av:PaintManual()
		end

		-- ник: мёртвые/наблюдатели — выцветшим
		local ink = HS2_IsSpectatorCl(ply) and VP_DEAD_INK or VP_INK
		local name = HS2_VPFit(ply:Nick(), font, (VP_NAME.r - VP_NAME.x) * s)
		draw.SimpleText(name, font, x + VP_NAME.x * s, y + VP_NAME.y * s, ColorAlpha(ink, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		-- громкость: чёрточки разной высоты, «живые» по уровню голоса
		local mx, mr = x + VP_METER.x * s, x + VP_METER.r * s
		local my, mh = y + VP_METER.y * s, VP_METER.h * s
		local n = VP_METER.n
		local gap = (mr - mx) / n
		local lit = e.vol * n * 1.6

		for k = 0, n - 1 do
			local jit = 0.55 + 0.45 * math.abs(math.sin(e.seed + k * 2.17))
			local th = mh * jit
			local on = k < lit
			surface.SetDrawColor(VP_INK.r, VP_INK.g, VP_INK.b, (on and 235 or 55) * a)
			surface.DrawRect(mx + k * gap, my + (mh - th) * 0.5, math.max(2, gap * 0.45), th)
		end
	end
end)

hook.Add("HUDShouldDraw", "HS2_HideVoiceHUD", function(name)
	if name == "CHudVoiceStatus" or name == "CHudVoiceSelfStatus" then return false end
end)

timer.Create("HS2_HideVoicePanels", 1, 0, function()
	if IsValid(g_VoicePanelList) and g_VoicePanelList:IsVisible() then
		g_VoicePanelList:SetVisible(false)
	end
end)

hook.Add("PlayerEndVoice", "HS2_VoiceVolEnd", function(ply)
	if IsValid(ply) then
		ply:SetVoiceVolumeScale(1)
	end

	local e = HS2_VP[ply]
	if e then
		e.talking = false
	end
end)

--[[ ГОЛОС ПО КЛАВИШЕ (бинд hs2_key_voice, по умолчанию N): hs2_vc_toggle 1 — нажал/нажал ещё раз,
     0 — держать. Индикатор справа внизу. Рация (hs2_vc_radio): щелчок в начале и конце чужой и своей речи. ]]
local VC = { on = false, fade = 0 }

local RC = { on = false }
local function MicApply()
	local on = VC.on or RC.on
	if VC.mic == on then return end
	VC.mic = on
	if not on then VC.offAt = RealTime() end
	if permissions and isfunction(permissions.EnableVoiceChat) then
		permissions.EnableVoiceChat(on)
	else
		RunConsoleCommand(on and "+voicerecord" or "-voicerecord")
	end
end

-- r24: обычный голос и рация не включаются одновременно: пока активно одно — второе не включится
-- (звук ошибки и короткая подсказка на экране)
VC.Deny = function(ru, en)
	VC.denyText = HS2_TR(ru, en)
	VC.denyUntil = RealTime() + 2.2
	HS2_PlayUISound("error")
end
-- микрофон включён стандартной клавишей движка (+voicerecord), а не клавишами голоса/рации
VC.EngineLive = function()
	local me = LocalPlayer()
	if VC.mic or not IsValid(me) or not me:IsSpeaking() then return false end
	return RealTime() - (VC.offAt or 0) > 0.8
end

local function VCSet(on)
	if VC.on == on then return end
	if on and RC.on then
		VC.Deny("Сначала выключи рацию — голос и рация не работают вместе", "Turn the team radio off first — voice and radio can't be on together")
		return
	end
	VC.on = on
	MicApply()
	HS2_PlayUISound("click")
end

-- r16: рация команды (бинд hs2_key_radio, по умолчанию H): флаг уходит на сервер раньше, чем включается микрофон
local function RCSet(on)
	if RC.on == on then return end
	if on and (HS2_CVN("hs2_vc_team_radio", 1) == 0 or HS2_IsSpectatorCl(LocalPlayer())) then return end
	if on and (VC.on or VC.EngineLive()) then
		VC.Deny("Сначала выключи микрофон — голос и рация не работают вместе", "Turn the mic off first — voice and radio can't be on together")
		return
	end
	RC.on = on
	net.Start("HS2_Radio") net.WriteBool(on) net.SendToServer()
	if on then
		timer.Simple(0.08, function() if RC.on then MicApply() end end)
	else
		MicApply()
	end
end
hook.Add("PlayerButtonDown", "HS2_RadioKey", function(ply, btn)
	if not IsFirstTimePredicted() or ply ~= LocalPlayer() then return end
	if gui.IsConsoleVisible() or gui.IsGameUIVisible() or IsValid(vgui.GetKeyboardFocus()) then return end
	if not HS2_KeyHit(ply, btn, "hs2_key_radio") then return end
	if GetConVarNumber("hs2_vc_toggle") ~= 0 then RCSet(not RC.on) else RCSet(true) end
end)
hook.Add("PlayerButtonUp", "HS2_RadioKey", function(ply, btn)
	if not IsFirstTimePredicted() or ply ~= LocalPlayer() then return end
	if GetConVarNumber("hs2_vc_toggle") == 0 and HS2_KeyHit(ply, btn, "hs2_key_radio") then RCSet(false) end
end)
-- r24: стандартная клавиша голоса движка (+voicerecord) не включается поверх рации или голоса по клавише
hook.Add("PlayerBindPress", "HS2_VoiceRadioExclusive", function(ply, bind, pressed)
	if not pressed or not isstring(bind) or not string.find(bind, "voicerecord", 1, true) then return end
	if RC.on then
		VC.Deny("Сначала выключи рацию — голос и рация не работают вместе", "Turn the team radio off first — voice and radio can't be on together")
		return true
	end
	if VC.on then return true end
end)

hook.Add("HUDPaint", "HS2_VoiceDenyHint", function()
	local left = (VC.denyUntil or 0) - RealTime()
	if left <= 0 or not VC.denyText then return end
	local a = math.Clamp(left / 0.35, 0, 1)
	surface.SetFont("HS2_ScoreSmall")
	local tw, th = surface.GetTextSize(VC.denyText)
	local w, h = tw + 30, th + 14
	local x, y = math.floor((ScrW() - w) / 2), math.floor(ScrH() * 0.72)
	draw.RoundedBox(8, x, y, w, h, Color(22, 12, 18, 230 * a))
	draw.RoundedBoxEx(8, x, y, 4, h, Color(232, 88, 88, 255 * a), true, false, true, false)
	draw.SimpleText(VC.denyText, "HS2_ScoreSmall", x + 17, y + h / 2, Color(255, 226, 226, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end)

-- умер/стал наблюдателем — рация гаснет
timer.Create("HS2_RadioGuard", 0.5, 0, function()
	local me = LocalPlayer()
	if RC.on and IsValid(me) and HS2_IsSpectatorCl(me) then RCSet(false) end
end)

-- помехи: пока кто-то из своих (или ты сам) в эфире рации — тихое шипение с потрескиванием
local staticSnd
timer.Create("HS2_RadioStatic", 0.25, 0, function()
	local me = LocalPlayer()
	if not IsValid(me) then return end
	local live = RC.on and me:IsSpeaking()
	if not live and not HS2_IsSpectatorCl(me) then
		for _, p in ipairs(player.GetAll()) do
			if p ~= me and p:IsSpeaking() and p:GetNWBool("HS2_Radio", false) and p:Team() == me:Team() and not p:IsMuted() then live = true break end
		end
	end
	if live then
		if not staticSnd then staticSnd = CreateSound(me, "hs2/fx/radio_static.wav") end
		if not staticSnd:IsPlaying() then staticSnd:PlayEx(0.22 * HS2_Vol("fx"), 100) end
	elseif staticSnd and staticSnd:IsPlaying() then
		staticSnd:FadeOut(0.2)
	end
end)

hook.Add("PlayerButtonDown", "HS2_VoiceKey", function(ply, btn)
	if not IsFirstTimePredicted() or ply ~= LocalPlayer() then return end
	if gui.IsConsoleVisible() or gui.IsGameUIVisible() or IsValid(vgui.GetKeyboardFocus()) then return end
	if not HS2_KeyHit(ply, btn, "hs2_key_voice") then return end
	if GetConVarNumber("hs2_vc_toggle") ~= 0 then VCSet(not VC.on) else VCSet(true) end
end)

hook.Add("PlayerButtonUp", "HS2_VoiceKey", function(ply, btn)
	if not IsFirstTimePredicted() or ply ~= LocalPlayer() then return end
	if GetConVarNumber("hs2_vc_toggle") == 0 and HS2_KeyHit(ply, btn, "hs2_key_voice") then VCSet(false) end
end)

local function VCRadio(ply, on)
	if not IsValid(ply) then return end
	-- рация команды щёлкает всегда (и у себя), обычный голос — только с hs2_vc_radio
	local team = ply:GetNWBool("HS2_Radio", false) or (ply == LocalPlayer() and RC.on)
	if not team and HS2_CVN("hs2_vc_radio", 0) == 0 then return end
	local me = LocalPlayer()
	if ply ~= me and (ply:IsMuted() or ply:GetVoiceVolumeScale() <= 0.02) then return end
	me:EmitSound(on and "hs2/fx/radio_on.wav" or "hs2/fx/radio_off.wav", 0, 100, 0.55 * HS2_Vol("fx"), CHAN_STATIC)
end
hook.Add("PlayerStartVoice", "HS2_VoiceRadio", function(ply) timer.Simple(0, function() VCRadio(ply, true) end) end)
hook.Add("PlayerEndVoice", "HS2_VoiceRadio", function(ply) VCRadio(ply, false) end)

hook.Add("HUDPaint", "HS2_VoiceIndicator", function()
	local me = LocalPlayer()
	local live = VC.on or RC.on or (IsValid(me) and me:IsSpeaking())
	VC.fade = math.Approach(VC.fade, live and 1 or 0, FrameTime() * 5)
	if VC.fade <= 0 then return end
	local key = input.GetKeyName(HS2_KeyFor(me, RC.on and "hs2_key_radio" or "hs2_key_voice")) or "?"
	local text = (RC.on and HS2_TR("Рация команды", "Team radio") or HS2_TR("Микрофон вкл", "Mic on")) .. "  [" .. string.upper(key) .. "]"
	surface.SetFont("HS2_ScoreSmall")
	local tw, th = surface.GetTextSize(text)
	local w, h = tw + 54, th + 16
	local x, y = ScrW() - w - 18, ScrH() * 0.80 + 10
	local a = 255 * VC.fade
	HS2_ArtPlate(x, y, w, h, a, 77)
	-- значок: пульсирующая точка «в эфире»
	local pulse = 0.6 + 0.4 * math.abs(math.sin(RealTime() * 4))
	draw.RoundedBox(6, x + 14, y + h * 0.5 - 6, 12, 12, Color(255, 70, 70, a * pulse))
	draw.SimpleText(text, "HS2_ScoreSmall", x + 36, y + h * 0.5, ColorAlpha(HS2_ART.ink, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end)


--[[ Диагностика WH: клиентская консоль -> hs2_wh_status ]]
concommand.Add("hs2_wh_status", function()
	if HS2_WH then
		print("[HS2] WH active: target=" .. tostring(HS2_WH.ent) .. " left=" .. string.format("%.1f", math.max(0, (HS2_WH.endTime or 0) - CurTime())) .. "s")
	else
		print("[HS2] WH not set (packet not received or expired)")
	end

	print("[HS2] state=" .. GetGlobalInt("HS2_State", 0) .. " lms=" .. tostring(GetGlobalBool("HS2_LMS", false)))
end)

-- собственное меню паузы (Esc)
include("cl_pausemenu.lua")

--[[ ===== LMS ИНТРО =====
     Порядок слоёв (снизу вверх): затемнение экрана ~70% (1–2 с) -> искры -> арт «Last man standing»
     -> плашка с названием LMS -> плашка «киллер VS выживший». Затемнение никогда не ложится поверх плашек.
     Палитра снята с арта: чернильно-чёрный, тёмно-красный, «бумажный» белый, рваные края, синяя тень.
     Пока плашка на экране, стамина (полоса и кольцо у прицела) скрыта и потом плавно возвращается. ]]

-- палитра по умолчанию (арт «Last man standing»); у трека может быть своя — theme в lms_tracks.lua
local LMS_DEF = {
	ink = Color(14, 10, 12), accent = Color(122, 16, 22), hi = Color(168, 28, 34), paper = Color(236, 228, 214),
	fx = "sparks", enter = "slide", bpm = 0
}
local LMS_SHADOW = HS2_HAND.shadow

local LMS_FONT_SPEC = {
	track = { 0.026, 16, 32, 700 }, trackS = { 0.020, 13, 24, 700 },
	vs = { 0.034, 20, 40, 800 }, vsS = { 0.025, 15, 28, 800 }
}
local LMS_FONT_DEF = { track = "HS2_LMSTrack", trackS = "HS2_LMSTrackS", vs = "HS2_LMSVs", vsS = "HS2_LMSVsS" }
local HS2_LMSThemeFonts = {}

local function HS2_LMSFonts()
	local sh = ScrH()
	for kind, name in pairs(LMS_FONT_DEF) do
		local sp = LMS_FONT_SPEC[kind]
		surface.CreateFont(name, { font = HS2_FontFamily, size = math.Clamp(math.floor(sh * sp[1]), sp[2], sp[3]), weight = sp[4], extended = true })
	end
	HS2_LMSThemeFonts = {}
end
HS2_LMSFonts()
hook.Add("OnScreenSizeChanged", "HS2_LMSFonts", HS2_LMSFonts)

-- шрифт темы трека (создаётся при первом показе; extended = кириллица)
local function HS2_LMSFont(th, kind)
	local fam = th.font
	if not fam then return LMS_FONT_DEF[kind] end

	local key = fam .. "|" .. kind
	local name = HS2_LMSThemeFonts[key]
	if name then return name end

	local sp = LMS_FONT_SPEC[kind]
	name = "HS2_LMSTh_" .. util.CRC(key)
	surface.CreateFont(name, { font = fam, size = math.Clamp(math.floor(ScrH() * sp[1]), sp[2], sp[3]), weight = sp[4], extended = true })
	HS2_LMSThemeFonts[key] = name
	return name
end

local function HS2_ThemeColor(t, def)
	if istable(t) and tonumber(t[1]) then return Color(t[1], t[2] or 0, t[3] or 0) end
	return def
end

-- тема текущего LMS: theme трека (если hs2_lms_themes = 1) поверх палитры по умолчанию
local themeKey, themeCached = nil, nil

-- сброс кэша темы (зовётся на старте раунда и при смене трека)
function HS2_LMSResetTheme()
	themeKey, themeCached = nil, nil
end

hook.Add("HS2_ClientRoundStart", "HS2_LMSThemeReset", function()
	if HS2_LMSResetTheme then HS2_LMSResetTheme() end
end)

--[[ r44: ДИАГНОСТИКА ПОЗДНЕГО СТАРТА.
     Печатает в консоль, что именно взвелось к моменту старта раунда. Нужна, чтобы
     сравнивать первый и второй раунд: если в первом видно chat=false или kit=false,
     а во втором true — причина «со второго раунда» подтверждена. ]]
HS2_DiagRound = 0

local function HS2_DiagLine(where)
	HS2_DiagRound = HS2_DiagRound + 1
	local me = LocalPlayer()
	local cid = IsValid(me) and me:GetNWString("HS2_CharID", "") or "?"
	local kit = (HS2_KitOf and IsValid(me) and HS2_KitOf(me)) and "yes" or "no"
	local chatFrame = CustomChat and CustomChat.frame
	local chatFont = (IsValid(chatFrame) and chatFrame.hs2FontInjected) and "yes" or "no"
	local chatTheme = (IsValid(chatFrame) and chatFrame.hs2ThemeApplied) and "yes" or "no"
	local chatPatched = CustomChat and CustomChat.Theme and "yes" or "no"
	local model = IsValid(me) and tostring(me:GetModel()) or "?"
	local pill = (HS2_PillOf and IsValid(me) and IsValid(HS2_PillOf(me))) and "yes" or "no"

	print(string.format(
		"[HS2 diag] %s #%d state=%d char=%s kit=%s pill=%s model=%s chatPanel=%s chatFont=%s chatTheme=%s",
		where, HS2_DiagRound, GetGlobalInt("HS2_State", 0), cid, kit, pill, model,
		chatPatched, chatFont, chatTheme))
end

hook.Add("HS2_ClientRoundStart", "HS2_DiagRoundStart", function()
	timer.Simple(1.5, function() HS2_DiagLine("round") end)
end)

-- строка при загрузке: с ней видно, что уже готово ДО первого раунда
hook.Add("InitPostEntity", "HS2_DiagLoad", function()
	timer.Simple(3, function() HS2_DiagLine("load") end)
end)

--[[ r44: ОПОЗНАНИЕ ЛУЧА. Если в игре виден луч/столб и непонятно, чей он — встань под него
     и введи hs2_what. Команда перечислит ближайшие сущности и материалы-спрайты вокруг:
     по classname сразу видно, из карты это (env_beam/env_laser/point_spotlight) или из аддона. ]]
concommand.Add("hs2_what", function()
	local me = LocalPlayer()
	if not IsValid(me) then return end
	local eye = me:GetPos()

	print("[HS2 what] ближайшие сущности в радиусе 3000:")
	local list = {}
	for _, e in ipairs(ents.GetAll()) do
		if IsValid(e) and e ~= me then
			local d = eye:DistToSqr(e:GetPos())
			if d < 3000 * 3000 then
				local cls = e:GetClass() or "?"
				-- интересуют только «светящиеся» классы и всё, что похоже на луч/спрайт
				if string.find(cls, "beam", 1, true) or string.find(cls, "laser", 1, true)
					or string.find(cls, "light", 1, true) or string.find(cls, "sprite", 1, true)
					or string.find(cls, "particle", 1, true) or string.find(cls, "effect", 1, true)
					or string.find(cls, "trail", 1, true) or string.find(cls, "rope", 1, true) then
					list[#list + 1] = { d = d, cls = cls, mdl = e:GetModel() or "" }
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	if #list == 0 then
		print("  ничего похожего рядом нет — значит луч рисуется через render.* в аддоне или взят из партикла")
	end
	for i = 1, math.min(#list, 12) do
		local it = list[i]
		print(string.format("  %-32s %6d u  %s", it.cls, math.sqrt(it.d), it.mdl))
	end

	-- сколько мировых отрисовщиков навешено: если луч рисуется вручную, он живёт в одном из них
	local t = hook.GetTable().PostDrawTranslucentRenderables or {}
	local m = 0
	local names = {}
	for id in pairs(t) do
		m = m + 1
		names[#names + 1] = tostring(id)
	end
	print("[HS2 what] хуков PostDrawTranslucentRenderables:", m)
	for i = 1, math.min(#names, 20) do print("  " .. names[i]) end
end)

concommand.Add("hs2_diag", function()
	HS2_DiagLine("manual")
	-- сколько всего HUDPaint-хуков навешено: если в первом раунде меньше, чем во втором,
	-- значит паки ещё не успели зарегистрировать свои панели
	local t = hook.GetTable().HUDPaint or {}
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	print("[HS2 diag] HUDPaint hooks:", n)
end)


function HS2_LMSTheme()
	local track = HS2_LMS_Info and HS2_LMS_Info.track
	local name = GetGlobalString("HS2_LMS_Track", "")
	local on = HS2_ClNum("hs2_lms_themes", 1) ~= 0
	local key = tostring(track) .. name .. (on and "1" or "0")
	if key == themeKey then return themeCached end

	if not (track and track.theme) and name ~= "" then
		for _, tr in ipairs(HS2_LMS_TRACKS or {}) do
			if tr.name == name then track = tr break end
		end
	end

	local s = on and track and istable(track.theme) and track.theme or {}
	themeCached = {
		ink = HS2_ThemeColor(s.ink, LMS_DEF.ink),
		accent = HS2_ThemeColor(s.accent, LMS_DEF.accent),
		hi = HS2_ThemeColor(s.hi, LMS_DEF.hi),
		paper = HS2_ThemeColor(s.paper, LMS_DEF.paper),
		fx = isstring(s.fx) and s.fx or LMS_DEF.fx,
		textFx = isstring(s.textFx) and s.textFx or nil,
		enter = isstring(s.enter) and s.enter or LMS_DEF.enter,
		bpm = math.Clamp(tonumber(s.bpm) or 0, 0, 300),
		font = (isstring(s.font) and s.font ~= "") and s.font or nil,
		lyric = istable(s.lyric) and s.lyric or nil
	}
	themeKey = key
	return themeCached
end

-- 1 на сильную долю, плавно к 0 до следующей (по времени музыки)
local function HS2_LMSBeat(th)
	if th.bpm <= 0 then return 0 end
	local t0 = HS2_LMS_Info and HS2_LMS_Info.startTime or 0
	return math.pow(1 - ((CurTime() - t0) * th.bpm / 60) % 1, 3)
end

-- детерминированный «шум» 0..1 (math.random не трогаем — общий генератор игры)
local function HS2_Hash(n)
	return (math.sin(n * 12.9898) * 43758.5453) % 1
end

-- рваная плашка: синяя тень со сдвигом, обод, плоская заливка; grow — пульс обода в такт
local function HS2_LMSPlate(x, y, w, h, fill, rim, alpha, seed, grow)
	local g = 3 + (grow or 0) * 3
	draw.NoTexture()
	surface.SetDrawColor(LMS_SHADOW.r, LMS_SHADOW.g, LMS_SHADOW.b, alpha * 0.85)
	surface.DrawPoly(HS2_HandPoly(x + 5, y + 5, w, h, seed, 3))
	surface.SetDrawColor(rim.r, rim.g, rim.b, alpha)
	surface.DrawPoly(HS2_HandPoly(x - g, y - g, w + g * 2, h + g * 2, seed + 77, 3))
	surface.SetDrawColor(fill.r, fill.g, fill.b, alpha)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, seed, 2))
end

-- текст влезает в ширину: сперва крупный шрифт, потом мелкий, потом обрезка с «…»
local function HS2_LMSFit(text, fonts, maxW)
	for _, f in ipairs(fonts) do
		surface.SetFont(f)
		if surface.GetTextSize(text) <= maxW then return text, f end
	end
	local f = fonts[#fonts]
	surface.SetFont(f)
	local n = utf8.len(text) or #text
	while n > 4 do
		n = n - 1
		local cut = string.sub(text, 1, (utf8.offset(text, n + 1) or (#text + 1)) - 1) .. "…"
		if surface.GetTextSize(cut) <= maxW then return cut, f end
	end
	return text, f
end

-- первые n символов UTF-8
local function HS2_Utf8Head(text, n)
	local len = utf8.len(text) or #text
	if n >= len then return text end
	return string.sub(text, 1, (utf8.offset(text, n + 1) or (#text + 1)) - 1)
end

-- безопасная разбивка на «буквы»: не падает даже на битой UTF-8 (имена mp3 бывают в cp1251)
local function HS2_Chars(text)
	text = tostring(text or "")
	local out, i, n = {}, 1, #text
	while i <= n do
		local b = string.byte(text, i) or 0
		local len = 1
		if b >= 0xF0 then len = 4
		elseif b >= 0xE0 then len = 3
		elseif b >= 0xC0 then len = 2 end
		if i + len - 1 > n then len = 1 end
		out[#out + 1] = string.sub(text, i, i + len - 1)
		i = i + len
	end
	return out
end

-- текст плашки: свой почерк движения у каждой темы (theme.textFx), тень + основная заливка
local function HS2_LMSText(text, font, x, y, col, alpha, th, t)
	text = tostring(text or "")
	if text == "" then return end
	local tf = th and th.textFx or (th and th.fx == "glitch" and "chroma" or nil)
	local ox, oy = 0, 0
	if tf == "chroma" and t and HS2_Hash(math.floor(t * 15)) > 0.55 then
		local o = 2 + HS2_Hash(math.floor(t * 15) + 7) * 3
		draw.SimpleText(text, font, x - o, y, Color(th.hi.r, th.hi.g, th.hi.b, alpha * 0.7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(text, font, x + o, y, Color(th.accent.r, th.accent.g, th.accent.b, alpha * 0.7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	elseif tf == "float" and t then
		oy = math.sin(t * 2.1) * 3
	elseif tf == "shake" and t then
		local s = math.floor(t * 14)
		ox = (HS2_Hash(s) - 0.5) * 5
		oy = (HS2_Hash(s + 31) - 0.5) * 3
	elseif tf == "neon" and th then
		draw.SimpleText(text, font, x - 1, y, Color(th.hi.r, th.hi.g, th.hi.b, alpha * 0.45), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(text, font, x + 1, y + 1, Color(th.hi.r, th.hi.g, th.hi.b, alpha * 0.45), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	elseif tf == "burn" and t then
		alpha = alpha * (0.8 + 0.2 * HS2_Hash(math.floor(t * 11)))
		draw.SimpleText(text, font, x, y - 2, Color(th.hi.r, th.hi.g, th.hi.b, alpha * 0.5), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	elseif tf == "wave" and t then
		-- волна по буквам: разбивка байт-безопасная, utf8.offset больше не используется
		surface.SetFont(font)
		local cx = x - surface.GetTextSize(text) / 2
		for i, ch in ipairs(HS2_Chars(text)) do
			local cy = y + math.sin(t * 3.2 + i * 0.55) * 3
			draw.SimpleText(ch, font, cx + 2, cy + 2, Color(LMS_SHADOW.r, LMS_SHADOW.g, LMS_SHADOW.b, alpha * 0.8), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(ch, font, cx, cy, Color(col.r, col.g, col.b, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			cx = cx + surface.GetTextSize(ch)
		end
		return
	elseif tf == "bounce" and t then
		oy = -math.abs(math.sin(t * 4.2)) * 4
	elseif tf == "slice" and t then
		local s = math.floor(t * 9)
		if HS2_Hash(s) > 0.6 then
			local o = 4 + HS2_Hash(s + 3) * 6
			draw.SimpleText(text, font, x - o, y, Color(th.paper.r, th.paper.g, th.paper.b, alpha * 0.35), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			ox = o * 0.6
		end
	elseif tf == "flicker" and t then
		alpha = alpha * (0.55 + 0.45 * HS2_Hash(math.floor(t * 20)))
	elseif tf == "jitter" and t then
		local s = math.floor(t * 24)
		ox = (HS2_Hash(s + 5) - 0.5) * 3
		oy = (HS2_Hash(s + 57) - 0.5) * 3
	elseif tf == "sway" and t then
		ox = math.sin(t * 1.6) * 4
	elseif tf == "pulse" and th then
		alpha = alpha * (0.78 + 0.22 * HS2_LMSBeat(th))
	elseif tf == "haunt" and t then
		alpha = alpha * (0.7 + 0.3 * (0.5 + 0.5 * math.sin(t * 1.8)))
		local drift = (t * 8) % 26
		draw.SimpleText(text, font, x, y - 4 - drift, Color(th.hi.r, th.hi.g, th.hi.b, alpha * 0.25 * (1 - drift / 26)), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	draw.SimpleText(text, font, x + ox + 2, y + oy + 2, Color(LMS_SHADOW.r, LMS_SHADOW.g, LMS_SHADOW.b, alpha * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(text, font, x + ox, y + oy, Color(col.r, col.g, col.b, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

--[[ фоновые эффекты под артом, по одному на тему (плоско, без текстур) ]]
local LMS_FX = {}

LMS_FX.sparks = function(t, a, sw, sh, th)
	local cols = { th.hi, th.paper, th.accent, th.paper }
	for i = 1, 10 do
		local k = (t * 0.6 + i * 0.13) % 1
		local px = sw / 2 + math.cos(i * 1.7) * (200 + 260 * k)
		local py = sh * 0.37 + math.sin(i * 2.3) * (60 + 140 * k)
		local c = cols[i % 4 + 1]
		draw.RoundedBox(2, px, py, 6, 6, Color(c.r, c.g, c.b, a * (1 - k) * 0.8))
	end
end

-- лазерная сетка: тонкие горизонтальные лучи и редкие вертикальные штрихи (только на плашке)
LMS_FX.lazer = function(t, a, sw, sh, th)
	local step = math.floor(t * 10)
	for i = 1, 6 do
		local y = sh * (0.22 + 0.11 * i) + math.sin(t * 2.6 + i) * 6
		surface.SetDrawColor(th.accent.r, th.accent.g, th.accent.b, a * 0.30)
		surface.DrawRect(0, y, sw, 2)
	end
	for i = 1, 8 do
		local x = HS2_Hash(step * 13 + i) * sw
		surface.SetDrawColor(th.hi.r, th.hi.g, th.hi.b, a * 0.22)
		surface.DrawRect(x, sh * 0.2, 2, sh * 0.6)
	end
end

LMS_FX.embers = function(t, a, sw, sh, th)
	for i = 1, 22 do
		local k = (t * 0.35 + HS2_Hash(i) ) % 1
		local px = HS2_Hash(i + 40) * sw + math.sin(t * 1.4 + i) * 24
		local py = sh * (1 - k * 0.9)
		local s = 3 + HS2_Hash(i + 80) * 4
		local c = i % 3 == 0 and th.paper or (i % 2 == 0 and th.hi or th.accent)
		draw.RoundedBox(2, px, py, s, s, Color(c.r, c.g, c.b, a * (1 - k) * 0.9))
	end
end

LMS_FX.glitch = function(t, a, sw, sh, th)
	local step = math.floor(t * 12)
	for i = 1, 8 do
		local r = HS2_Hash(step * 31 + i)
		if r > 0.35 then
			local y = HS2_Hash(step * 17 + i * 3) * sh
			local h = 2 + HS2_Hash(step + i * 5) * 12
			local x = (HS2_Hash(step * 7 + i) - 0.5) * sw * 0.3
			local c = i % 2 == 0 and th.hi or th.accent
			surface.SetDrawColor(c.r, c.g, c.b, a * 0.35)
			surface.DrawRect(x, y, sw, h)
		end
	end
	LMS_FX.sparks(t, a * 0.6, sw, sh, th)
end

LMS_FX.scan = function(t, a, sw, sh, th)
	local y0, y1 = sh * 0.12, sh * 0.78
	surface.SetDrawColor(th.ink.r, th.ink.g, th.ink.b, a * 0.18)
	for y = y0, y1, 4 do surface.DrawRect(0, y, sw, 1) end
	local by = y0 + ((t * 0.5) % 1) * (y1 - y0)
	surface.SetDrawColor(th.hi.r, th.hi.g, th.hi.b, a * 0.25)
	surface.DrawRect(0, by, sw, 3)
	surface.SetDrawColor(th.accent.r, th.accent.g, th.accent.b, a * 0.12)
	surface.DrawRect(0, by - 18, sw, 18)
end

LMS_FX.rain = function(t, a, sw, sh, th)
	for i = 1, 46 do
		local k = (t * 1.6 + HS2_Hash(i)) % 1
		local x = HS2_Hash(i + 11) * (sw + 200) - 100 - k * 80
		local y = -40 + k * (sh + 80)
		local c = i % 4 == 0 and th.paper or th.hi
		surface.SetDrawColor(c.r, c.g, c.b, a * 0.45)
		surface.DrawLine(x, y, x - 10, y + 26)
	end
end

LMS_FX.petals = function(t, a, sw, sh, th)
	draw.NoTexture()
	for i = 1, 18 do
		local k = (t * 0.22 + HS2_Hash(i)) % 1
		local x = HS2_Hash(i + 23) * sw + math.sin(t * 1.1 + i * 2) * 50
		local y = -20 + k * (sh + 40)
		local c = i % 3 == 0 and th.paper or th.hi
		surface.SetDrawColor(c.r, c.g, c.b, a * 0.75 * math.min(1, (1 - k) * 3))
		surface.DrawTexturedRectRotated(x, y, 9, 5, t * 90 + i * 40)
	end
end

LMS_FX.stars = function(t, a, sw, sh, th)
	for i = 1, 34 do
		local tw = 0.5 + 0.5 * math.sin(t * (2 + HS2_Hash(i) * 3) + i)
		local x, y = HS2_Hash(i + 3) * sw, HS2_Hash(i + 61) * sh * 0.8
		local s = 2 + math.floor(HS2_Hash(i + 9) * 3)
		local c = i % 5 == 0 and th.hi or th.paper
		draw.RoundedBox(1, x, y, s, s, Color(c.r, c.g, c.b, a * tw))
	end
end

LMS_FX.halftone = function(t, a, sw, sh, th)
	local cols, rows = 16, 9
	local cw, rh = sw / cols, sh * 0.8 / rows
	for cx = 0, cols - 1 do
		for ry = 0, rows - 1 do
			local d = 0.5 + 0.5 * math.sin(t * 3 - (cx + ry) * 0.5)
			local s = 3 + d * 9
			draw.RoundedBox(s / 2, cx * cw + cw / 2 - s / 2, sh * 0.08 + ry * rh + rh / 2 - s / 2, s, s, Color(th.accent.r, th.accent.g, th.accent.b, a * 0.28))
		end
	end
end

LMS_FX.rays = function(t, a, sw, sh, th)
	draw.NoTexture()
	local cx, cy, r = sw / 2, sh * 0.34, math.max(sw, sh)
	for i = 0, 11 do
		local ang = math.rad(i * 30 + t * 12)
		local w = math.rad(6)
		surface.SetDrawColor(th.hi.r, th.hi.g, th.hi.b, a * (i % 2 == 0 and 0.16 or 0.08))
		surface.DrawPoly({
			{ x = cx, y = cy },
			{ x = cx + math.cos(ang - w) * r, y = cy + math.sin(ang - w) * r },
			{ x = cx + math.cos(ang + w) * r, y = cy + math.sin(ang + w) * r }
		})
	end
end

LMS_FX.pulse = function(t, a, sw, sh, th, beat)
	local cx, cy = sw / 2, sh * 0.34
	for i = 0, 2 do
		local k = ((t * 0.7) + i / 3) % 1
		local c = i == 0 and th.hi or th.accent
		surface.DrawCircle(cx, cy, 80 + k * sw * 0.45, c.r, c.g, c.b, a * (1 - k) * (0.4 + 0.6 * beat))
	end
end

-- сердечки (CLOSE TO ME): всплывают снизу, покачиваясь
LMS_FX.hearts = function(t, a, sw, sh, th)
	draw.NoTexture()
	for i = 1, 12 do
		local k = (t * 0.3 + HS2_Hash(i)) % 1
		local x = HS2_Hash(i + 17) * sw + math.sin(t * 1.3 + i * 2) * 30
		local y = sh + 20 - k * (sh + 60)
		local s = 10 + HS2_Hash(i + 41) * 12
		local c = i % 2 == 0 and th.hi or th.accent
		surface.SetDrawColor(c.r, c.g, c.b, a * 0.7 * math.min(1, (1 - k) * 3))
		local pts = { { 0, 0.42 }, { -0.45, 0.02 }, { -0.42, -0.3 }, { -0.16, -0.38 }, { 0, -0.16 }, { 0.16, -0.38 }, { 0.42, -0.3 }, { 0.45, 0.02 } }
		for j, p in ipairs(pts) do pts[j] = { x = x + p[1] * s, y = y + p[2] * s } end
		surface.DrawPoly(pts)
	end
end

-- эквалайзер (TURBO KILLER): столбики пляшут снизу экрана
LMS_FX.bars = function(t, a, sw, sh, th, beat)
	local n = 26
	local bw = sw / n
	local step = math.floor(t * 9)
	for i = 0, n - 1 do
		local h = (0.15 + HS2_Hash(step * 13 + i) * 0.75) * sh * 0.22 * (1 + 0.5 * beat)
		local c = i % 3 == 0 and th.hi or th.accent
		surface.SetDrawColor(c.r, c.g, c.b, a * 0.35)
		surface.DrawRect(i * bw + 2, sh - h, bw - 4, h)
	end
end

-- кровь (Berserk): тёмные потёки стекают сверху
LMS_FX.blood = function(t, a, sw, sh, th)
	for i = 1, 14 do
		local k = (t * 0.22 + HS2_Hash(i + 7)) % 1
		local x = HS2_Hash(i + 29) * sw
		local len = k * sh * 0.45
		local w = 3 + HS2_Hash(i + 53) * 4
		surface.SetDrawColor(th.accent.r, th.accent.g, th.accent.b, a * 0.55)
		surface.DrawRect(x, 0, w, len)
		draw.RoundedBox(w / 2, x - 1, len - w / 2, w + 2, w + 2, Color(th.accent.r, th.accent.g, th.accent.b, a * 0.55))
	end
end

-- кометы (Break Free): косые streaks летят через экран
LMS_FX.comets = function(t, a, sw, sh, th)
	for i = 1, 10 do
		local k = (t * 0.55 + HS2_Hash(i + 3)) % 1
		local x = -120 + k * (sw + 240)
		local y = HS2_Hash(i + 67) * sh * 0.7 + k * 90
		local c = i % 2 == 0 and th.hi or th.paper
		surface.SetDrawColor(c.r, c.g, c.b, a * (1 - k) * 0.7)
		surface.DrawLine(x - 70, y - 26, x, y)
		draw.RoundedBox(2, x - 2, y - 2, 5, 5, Color(c.r, c.g, c.b, a * (1 - k) * 0.9))
	end
end

-- помехи ТВ (CORRUPTED REFLECTION): один анимированный draw-call вместо 60 прямоугольников
local LMS_STATIC_MAT = Material("effects/tvscreen_noise002a")
LMS_FX.static = function(t, a, sw, sh, th)
	local step = math.floor(t * 24)
	local ox, oy = (step * 0.037) % 1, (step * 0.061) % 1
	surface.SetMaterial(LMS_STATIC_MAT)
	surface.SetDrawColor(th.accent.r, th.accent.g, th.accent.b, a * 0.20)
	surface.DrawTexturedRectUV(0, 0, sw, sh, ox, oy, 1 + ox, 1 + oy)
	if HS2_Hash(step) > 0.7 then
		local y = HS2_Hash(step + 5) * sh
		surface.SetDrawColor(th.paper.r, th.paper.g, th.paper.b, a * 0.3)
		surface.DrawRect(0, y, sw, 2)
	end
end

-- матрица (CREATION OF HATRED): падающие колонки символов
LMS_FX.matrix = function(t, a, sw, sh, th)
	local glyphs = { "0", "1", "А", "В", "Г", "Д", "Ж", "З", "И", "К", "Л", "М", "Н", "П", "Р", "С", "Т", "Ф", "Х", "Ц", "Ч", "Ш", "Э", "Я" }
	local n = 18
	local cw = sw / n
	for i = 0, n - 1 do
		local speed = 0.35 + HS2_Hash(i + 13) * 0.5
		local k = (t * speed + HS2_Hash(i + 71)) % 1
		local head = k * (sh + 160) - 80
		local x = i * cw + cw / 2
		for j = 0, 6 do
			local y = head - j * 22
			if y > -20 and y < sh + 20 then
				local g = glyphs[math.floor(HS2_Hash(i * 37 + j * 7 + math.floor(t * 6)) * #glyphs) + 1]
				local al = j == 0 and 0.8 or (0.5 - j * 0.07)
				draw.SimpleText(g, "HS2_ScoreSmall", x, y, Color(th.hi.r, th.hi.g, th.hi.b, a * al), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
	end
end

-- клинки (MADE TO HATE YOU): резкие диагональные росчерки
LMS_FX.blades = function(t, a, sw, sh, th)
	local step = math.floor(t * 3)
	local f = (t * 3) % 1
	for i = 1, 3 do
		if HS2_Hash(step * 17 + i) > 0.35 then
			local x = HS2_Hash(step * 31 + i * 5) * sw
			local y = HS2_Hash(step * 11 + i * 9) * sh * 0.8
			local dx, dy = 120 + HS2_Hash(i) * 160, 60 + HS2_Hash(i + 2) * 90
			local al = a * (1 - f) * 0.7
			local c = i % 2 == 0 and th.paper or th.hi
			surface.SetDrawColor(c.r, c.g, c.b, al)
			surface.DrawLine(x - dx / 2, y - dy / 2, x + dx / 2, y + dy / 2)
			surface.SetDrawColor(c.r, c.g, c.b, al * 0.5)
			surface.DrawLine(x - dx / 2 + 3, y - dy / 2 + 2, x + dx / 2 + 3, y + dy / 2 + 2)
		end
	end
end

-- hex-сетка (MECHANICAL INFERNO): соты дышат по волне
LMS_FX.hex = function(t, a, sw, sh, th)
	draw.NoTexture()
	local r = 30
	local dx, dy = r * 1.8, r * 1.55
	for row = 0, 5 do
		for col = 0, 9 do
			local cx = col * dx + (row % 2) * dx / 2
			local cy = row * dy + sh * 0.06
			local al = 0.08 + 0.1 * (0.5 + 0.5 * math.sin(t * 2.2 - col * 0.6 - row * 0.8))
			surface.SetDrawColor(th.accent.r, th.accent.g, th.accent.b, a * al)
			local pts = {}
			for k = 0, 5 do
				local ang = math.rad(60 * k + 30)
				pts[k + 1] = { x = cx + math.cos(ang) * r, y = cy + math.sin(ang) * r }
			end
			surface.DrawPoly(pts)
		end
	end
end

-- пузыри (ONE BOUNCE): контурные круги всплывают
LMS_FX.bubbles = function(t, a, sw, sh, th)
	for i = 1, 16 do
		local k = (t * 0.4 + HS2_Hash(i + 19)) % 1
		local x = HS2_Hash(i + 47) * sw + math.sin(t * 2 + i) * 18
		local y = sh + 20 - k * (sh + 60)
		local r = 6 + HS2_Hash(i + 83) * 14
		local c = i % 2 == 0 and th.hi or th.paper
		surface.DrawCircle(x, y, r, c.r, c.g, c.b, a * (1 - k) * 0.6)
	end
end

-- спираль (PERPETUITY): закрученные вокруг центра точки
LMS_FX.spiral = function(t, a, sw, sh, th)
	local cx, cy = sw / 2, sh * 0.34
	for i = 1, 42 do
		local ang = i * 0.34 + t * 1.6
		local r = i * 9
		local x, y = cx + math.cos(ang) * r, cy + math.sin(ang) * r * 0.62
		local c = i % 2 == 0 and th.hi or th.accent
		local s = 2 + (i % 3)
		draw.RoundedBox(1, x, y, s, s, Color(c.r, c.g, c.b, a * 0.55 * (1 - i / 48)))
	end
end

-- тыквы (Pumpkin Rabbit): падают, покачиваясь
LMS_FX.pumpkins = function(t, a, sw, sh, th)
	for i = 1, 10 do
		local k = (t * 0.25 + HS2_Hash(i + 23)) % 1
		local x = HS2_Hash(i + 59) * sw + math.sin(t * 1.2 + i * 1.7) * 26
		local y = -30 + k * (sh + 60)
		local s = 16 + HS2_Hash(i + 91) * 14
		local al = a * 0.8 * math.min(1, (1 - k) * 3)
		draw.RoundedBox(s / 3, x - s / 2, y - s / 2, s, s * 0.85, Color(th.accent.r, th.accent.g, th.accent.b, al))
		surface.SetDrawColor(th.ink.r, th.ink.g, th.ink.b, al)
		surface.DrawRect(x - 2, y - s / 2 - 5, 4, 6)
		surface.DrawRect(x - s * 0.22, y - s * 0.12, 4, 4)
		surface.DrawRect(x + s * 0.22 - 4, y - s * 0.12, 4, 4)
	end
end

-- светлячки (Through Patches of Violet): блуждающие огоньки с ореолом
LMS_FX.fireflies = function(t, a, sw, sh, th)
	for i = 1, 16 do
		local x = HS2_Hash(i + 31) * sw + math.sin(t * (0.5 + HS2_Hash(i)) + i * 2.4) * 70
		local y = HS2_Hash(i + 73) * sh * 0.85 + math.cos(t * (0.4 + HS2_Hash(i + 5)) + i) * 45
		local tw = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(t * (2 + HS2_Hash(i + 9) * 3) + i * 3))
		local c = i % 3 == 0 and th.hi or th.paper
		draw.RoundedBox(6, x - 6, y - 6, 12, 12, Color(c.r, c.g, c.b, a * tw * 0.18))
		draw.RoundedBox(2, x - 2, y - 2, 4, 4, Color(c.r, c.g, c.b, a * tw * 0.9))
	end
end

-- аврора (An Enigmatic Encounter): волнистые полосы света сверху
LMS_FX.aurora = function(t, a, sw, sh, th)
	draw.NoTexture()
	local cols = { th.hi, th.accent, th.paper }
	for band = 1, 3 do
		local c = cols[band]
		surface.SetDrawColor(c.r, c.g, c.b, a * (0.14 - band * 0.03))
		local pts = {}
		local n = 24
		for j = 0, n do
			local x = j / n * sw
			local y = sh * 0.1 + band * 46 + math.sin(x * 0.006 + t * (0.7 + band * 0.2) + band * 2) * 34
			pts[#pts + 1] = { x = x, y = y }
		end
		for j = n, 0, -1 do
			local x = j / n * sw
			local y = sh * 0.1 + band * 46 + math.sin(x * 0.006 + t * (0.7 + band * 0.2) + band * 2) * 34 + 50
			pts[#pts + 1] = { x = x, y = y }
		end
		surface.DrawPoly(pts)
	end
end

-- призрачные дымки (HIRAETH): медленные горизонтальные тени с хвостом
LMS_FX.wisps = function(t, a, sw, sh, th)
	draw.NoTexture()
	for i = 1, 9 do
		local speed = 0.05 + HS2_Hash(i + 13) * 0.06
		local k = (t * speed + HS2_Hash(i + 41)) % 1
		local x = -160 + k * (sw + 320)
		local y = HS2_Hash(i + 77) * sh * 0.85 + math.sin(t * 0.6 + i * 2.1) * 26
		local w = 90 + HS2_Hash(i + 5) * 120
		local h = 14 + HS2_Hash(i + 9) * 18
		local c = i % 3 == 0 and th.hi or (i % 2 == 0 and th.paper or th.accent)
		local al = a * 0.16 * math.sin(k * math.pi)
		surface.SetDrawColor(c.r, c.g, c.b, al)
		surface.DrawPoly({
			{ x = x - w, y = y },
			{ x = x - w * 0.3, y = y - h },
			{ x = x + w * 0.4, y = y - h * 0.6 },
			{ x = x + w, y = y },
			{ x = x + w * 0.3, y = y + h },
			{ x = x - w * 0.4, y = y + h * 0.6 },
		})
		draw.RoundedBox(h / 2, x - h / 2, y - h / 2, h, h, Color(c.r, c.g, c.b, al * 1.6))
	end
end

-- сонарные кольца (Hydroboi): Expanding rings and a rotating sweep.
LMS_FX.sonar = function(t, a, sw, sh, th)
	draw.NoTexture()
	local cx, cy = sw * 0.72, sh * 0.42
	local radius = math.min(sw, sh) * 0.48
	for i = 1, 5 do
		local k = (t * 0.22 + i * 0.2) % 1
		local r = 24 + k * radius
		local c = i % 2 == 0 and th.hi or th.accent
		surface.SetDrawColor(c.r, c.g, c.b, a * (1 - k) * 0.32)
		local pts = {}
		for j = 0, 32 do
			local ang = j / 32 * math.pi * 2
			pts[#pts + 1] = { x = cx + math.cos(ang) * r, y = cy + math.sin(ang) * r }
		end
		surface.DrawPoly(pts)
	end
	local ang = (t * 0.45 % 1) * math.pi * 2
	surface.SetDrawColor(th.hi.r, th.hi.g, th.hi.b, a * 0.08)
	surface.DrawPoly({
		{ x = cx, y = cy },
		{ x = cx + math.cos(ang) * radius, y = cy + math.sin(ang) * radius },
		{ x = cx + math.cos(ang + 0.16) * radius, y = cy + math.sin(ang + 0.16) * radius },
	})
	local scanY = sh * (0.16 + 0.68 * (t * 0.12 % 1))
	surface.SetDrawColor(th.accent.r, th.accent.g, th.accent.b, a * 0.12)
	surface.DrawRect(cx - radius, scanY, radius * 2, 1)
end

local HS2_LMSIntro = nil
local HS2_LMSIntroEndAt = 0

local function HS2_LMSIntroDuration()
	return math.Clamp(GetConVarNumber("hs2_lms_intro_time", 3.2), 1.2, 8)
end

-- 0..1: множитель прозрачности стамины (0 = скрыта плашкой LMS)
function HS2_StamHUDAlpha()
	if HS2_LMSIntro then
		local t0 = tonumber(HS2_LMSIntro.t) or RealTime()
		local dur = tonumber(HS2_LMSIntro.dur) or HS2_LMSIntroDuration()
		return 1 - math.Clamp((RealTime() - t0) / dur, 0, 1)
	end
	return math.Clamp((RealTime() - HS2_LMSIntroEndAt) / 0.8, 0, 1)
end

do
	local wasLMS = false

	hook.Add("Think", "HS2_LMSIntroWatch", function()
		local on = GetGlobalBool("HS2_LMS", false)
		if on and not wasLMS then
			HS2_LMSIntro = { t = RealTime(), dur = HS2_LMSIntroDuration() }
			surface.PlaySound("buttons/combine_button_locked.wav")
			-- предпрогрев шрифтов темы и лирики ДО первого кадра заставки, чтобы старт LMS не фризил
			local th = HS2_LMSTheme()
			for kind in pairs(LMS_FONT_SPEC) do pcall(HS2_LMSFont, th, kind) end
			local track = HS2_LMS_Info and HS2_LMS_Info.track
			local fam = (track and track.lyric_font and track.lyric_font ~= "") and track.lyric_font or th.font or HS2_FontFamily or "Arial"
			if LYRIC_UNREADABLE[fam] then fam = "Verdana" end
			for _, s in ipairs({ 40, 44, 48 }) do pcall(HS2_GetLyricFont, fam, s) end
		end
		wasLMS = on
	end)

	local function E(t) return 1 - math.pow(1 - math.Clamp(t, 0, 1), 3) end
	-- с перелётом (для «drop»)
	local function EBack(t)
		t = math.Clamp(t, 0, 1)
		local c = 1.9
		return 1 + (c + 1) * math.pow(t - 1, 3) + c * math.pow(t - 1, 2)
	end

	hook.Add("HUDPaint", "HS2_LMSIntro", function()
		local intro = HS2_LMSIntro
		if not intro then return end
		local t = RealTime() - (tonumber(intro.t) or RealTime())
		local dur = tonumber(intro.dur) or HS2_LMSIntroDuration()
		if t > dur then
			HS2_LMSIntro = nil
			HS2_LMSIntroEndAt = RealTime()
			return
		end

		local th = HS2_LMSTheme()
		local beat = HS2_LMSBeat(th)
		local sw, sh = ScrW(), ScrH()
		local plateScale = math.Clamp(HS2_ClNum("hs2_lms_plate_scale", 0.78), 0.5, 1)
		local fade = 1 - math.Clamp((t - (dur - 0.6)) / 0.6, 0, 1)
		local a = 255 * fade

		-- 1) затемнение ПОД всем остальным: быстрый вход, удержание, плавный выход
		local dimMax = math.Clamp(HS2_ClNum("hs2_lms_intro_dim", 0.7), 0, 1)
		local dimTime = math.max(HS2_ClNum("hs2_lms_intro_dim_time", 1.5), 0.3)
		local dimK = math.min(math.Clamp(t / 0.25, 0, 1), 1 - math.Clamp((t - (dimTime - 0.5)) / 0.5, 0, 1))
		if dimK > 0 and dimMax > 0 then
			surface.SetDrawColor(0, 0, 0, 255 * dimMax * dimK)
			surface.DrawRect(0, 0, sw, sh)
		end

		local shake = 0
		if t > 0.45 and t < 0.9 then shake = math.sin(t * 90) * 7 * (0.9 - t) / 0.45 end

		-- 2) фоновый эффект темы (под артом)
		local fx = LMS_FX[th.fx] or LMS_FX.sparks
		if isfunction(fx) then fx(t, a, sw, sh, th, beat) end

		-- 3) арт художника (myhud); нет файла -> плашка с текстом в той же палитре
		local y = HS2_MyHUD_LMSTitle and HS2_MyHUD_LMSTitle(t, a, shake)
		if y then
			y = y - 18
		else
			local w1, h1 = math.min(sw * 0.5, 560) * plateScale, 74
			local x1 = -w1 + (sw / 2 - w1 / 2 + w1) * E((t - 0.1) / 0.4) + shake
			local y1 = sh * 0.30
			HS2_LMSPlate(x1, y1, w1, h1, th.ink, th.accent, a, 501, beat)
			HS2_LMSText("LAST MAN STANDING", HS2_UI.fontLarge, x1 + w1 / 2, y1 + h1 / 2, th.paper, a, th, t)
			y = y1 + h1 + 16
		end

		-- 4) название LMS (трек): появление по теме (slide / drop / zoom / type)
		local track = GetGlobalString("HS2_LMS_Track", "")
		if track ~= "" then
			local maxW = math.min(sw * 0.62, 760) * plateScale
			local txt, font = HS2_LMSFit(track, { HS2_LMSFont(th, "track"), HS2_LMSFont(th, "trackS") }, maxW - 40)
			surface.SetFont(font)
			local tw, th2 = surface.GetTextSize(txt)
			local w, h = tw + 44, th2 + 14
			local k = E((t - 0.25) / 0.35)
			local x = sw / 2 - w / 2 + shake * 0.5
			local py = y - 24 * (1 - k)
			local alphaK = k

			if th.enter == "drop" then
				py = y - 140 * (1 - EBack((t - 0.25) / 0.45))
				alphaK = math.Clamp((t - 0.25) / 0.15, 0, 1)
			elseif th.enter == "zoom" then
				local zw = w * (0.3 + 0.7 * k)
				x = sw / 2 - zw / 2 + shake * 0.5
				w = zw
				py = y
			elseif th.enter == "type" then
				py = y
				alphaK = math.Clamp((t - 0.2) / 0.1, 0, 1)
				local len = utf8.len(txt) or #txt
				txt = HS2_Utf8Head(txt, math.floor(len * math.Clamp((t - 0.3) / 0.7, 0, 1)))
				if math.floor(t * 4) % 2 == 0 and t < 1.3 then txt = txt .. "_" end
			elseif th.enter == "rise" then
				py = y + 90 * (1 - E((t - 0.25) / 0.4))
				alphaK = k
			end

			HS2_LMSPlate(x, py, w, h, th.ink, th.accent, a * alphaK, 511, beat)
			-- «нота»-метка слева
			draw.RoundedBox(2, x + 12, py + h / 2 - 4, 8, 8, Color(th.hi.r, th.hi.g, th.hi.b, a * alphaK))
			if w > 60 then
				HS2_LMSText(txt, font, x + w / 2 + 6, py + h / 2, th.paper, a * alphaK, th, t)
			end
			y = py + h + 16
		end

		-- 5) «киллер VS выживший»: половины выезжают с краёв, по центру рваный значок VS
		local killer = GetGlobalString("HS2_LMS_Killer", "")
		local surv = GetGlobalString("HS2_LMS_Player", "")
		if killer == "" then killer = "?" end
		if surv == "" then surv = "?" end

		local fVs, fVsS = HS2_LMSFont(th, "vs"), HS2_LMSFont(th, "vsS")
		local half = math.min(sw * 0.24, 320) * plateScale
		local kTxt, kFont = HS2_LMSFit(killer, { fVs, fVsS }, half - 36)
		local sTxt, sFont = HS2_LMSFit(surv, { fVs, fVsS }, half - 36)
		surface.SetFont(fVs)
		local _, vh = surface.GetTextSize("VS")
		local h = vh + 18
		local badge = h + 18
		local gap = badge / 2 - 6

		local kx = sw / 2 - gap - half - (sw / 2) * (1 - E((t - 0.4) / 0.4)) + shake
		local sx = sw / 2 + gap + (sw / 2) * (1 - E((t - 0.4) / 0.4)) - shake
		HS2_LMSPlate(kx, y, half, h, th.accent, th.ink, a, 521)
		HS2_LMSText(kTxt, kFont, kx + half / 2, y + h / 2, th.paper, a, th, t)
		HS2_LMSPlate(sx, y, half, h, th.paper, th.ink, a, 522)
		draw.SimpleText(sTxt, sFont, sx + half / 2, y + h / 2, Color(th.ink.r, th.ink.g, th.ink.b, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- значок VS «впечатывается» после выезда половин и пульсирует в такт
		local vk = E((t - 0.7) / 0.2)
		if vk > 0 then
			local bs = badge * (1.6 - 0.6 * vk) * (1 + 0.08 * beat)
			local bx, by = sw / 2 - bs / 2, y + h / 2 - bs / 2
			HS2_LMSPlate(bx, by, bs, bs, th.ink, th.hi, a * vk, 531, beat)
			HS2_LMSText("VS", fVs, sw / 2, y + h / 2, th.paper, a * vk, th, t)
		end
	end)
end

--[[ эффекты трека по времени (effects в lms_tracks.lua), выключатель hs2_lms_visual_effects.
     Опоздавшим (зашёл посреди LMS) старые эффекты не проигрываются. ]]
hook.Add("Think", "HS2_LMSTrackFX", function()
	local info = HS2_LMS_Info
	if not info or not info.track then return end
	if HS2_ClNum("hs2_lms_visual_effects", 1) == 0 then return end

	-- r23: эффекты трека + моменты песни (lms_moments.lua) — один общий список на трек
	local list = info.fx
	if not list then
		list = HS2_LMSBuildFX and HS2_LMSBuildFX(info) or (istable(info.track.effects) and info.track.effects or {})
		info.fx = list
	end

	local el = CurTime() - (info.startTime or CurTime())

	for i, eff in ipairs(list) do
		local at = istable(eff) and tonumber(eff.time) or nil

		if at and not HS2_FiredEffects[i] and el >= at then
			HS2_FiredEffects[i] = true
			if el - at < 1 then HS2_TriggerEffect(eff) end
		end
	end
end)

-- окна заданий (после шрифтов и хелперов арта)
include("hs2_tasks_ui.lua")
include("hs2_changelog.lua")
include("hs2_killerhud.lua")
include("hs2_qmenu_skin.lua")

-- r23: моменты песни LMS (напряжение / героика / финал + надписи по роли) — hs2_lms_fx.lua
HS2_LMSIntroLen = HS2_LMSIntroDuration()
include("lms_moments.lua")

timer.Simple(0, function()
	local hooks = hook.GetTable()
	local checks = {
		{ "hs2_boot", function() return isfunction(HS2.GetPillEnt) end },
		{ "hs2_nv_tasks", function() return istable(hooks.RenderScreenspaceEffects) and isfunction(hooks.RenderScreenspaceEffects.HS2_NightVision) end },
		{ "hs2_ui_panels", function() return isfunction(HS2_RebuildModelGrid) and istable(hooks.HUDPaint) and isfunction(hooks.HUDPaint.HS2_PlayersPanel) end },
		{ "hs2_lms_ui", function() return isfunction(HS2_LMSTheme) and istable(hooks.HUDPaint) and isfunction(hooks.HUDPaint.HS2_VoicePanel) end },
	}
	for _, check in ipairs(checks) do
		if not check[2]() then
			ErrorNoHalt("[HS2] ВНИМАНИЕ: клиентский блок " .. check[1] .. " не зарегистрировался\n")
		end
	end
end)

--[[ r22: НАДПИСИ РАУНДА (HS2_Toast). Появляются сразу и стопкой (до 4) на бумажной плашке HUD;
     одинаковая строка не дублируется, а получает счётчик ×2. Рисуются поверх заставки (DrawOverlay),
     поэтому больше не «доходят» через несколько секунд. hs2_cl_toast_chat 1 — копия в чат. ]]
do
	local cvChat = CreateClientConVar("hs2_cl_toast_chat", "0", true, false, "HS2: copy round messages to chat (1) or not (0)")
	surface.CreateFont("HS2_ToastBig", { extended = true, font = HS2_FontFamily, size = math.max(HS2_FC + 9, 23), weight = HS2_FW })
	surface.CreateFont("HS2_ToastSmall", { extended = true, font = HS2_FontFamily, size = math.max(HS2_FC + 4, 18), weight = HS2_FW })

	local TS = { list = {}, seed = 0 }
	-- цвет текста и полоски времени: 0 — обычное, 1 — важное (раунд), 2 — предупреждение, 3 — хорошее
	TS.txt = { [0] = Color(30, 22, 20), [1] = Color(30, 22, 20), [2] = Color(150, 28, 24), [3] = Color(24, 110, 52) }
	TS.bar = { [0] = Color(108, 143, 182), [1] = Color(245, 199, 26), [2] = Color(200, 40, 30), [3] = Color(40, 160, 70) }

	function HS2_ShowToast(text, kind, dur)
		if not isstring(text) or text == "" then return end
		kind = kind or 0
		local now = RealTime()
		local len = (dur and dur > 0) and dur or (kind == 1 and 5 or 3.6)
		for _, t in ipairs(TS.list) do
			if t.text == text and now < t.die then
				t.count = t.count + 1
				t.die = now + t.len
				t.bump = now
				return
			end
		end
		TS.seed = TS.seed % 7 + 1
		table.insert(TS.list, { text = text, kind = kind, born = now, die = now + len, len = len, count = 1, seed = 40 + TS.seed, bump = 0 })
		while #TS.list > 4 do table.remove(TS.list, 1) end
		if kind == 1 then MsgN("[HS2] " .. text) end
		if cvChat:GetBool() then chat.AddText(Color(245, 199, 26), "[HS2] ", Color(236, 226, 204), text) end
	end

	net.Receive("HS2_Toast", function()
		local text = net.ReadString()
		local kind = net.ReadUInt(2)
		local dur = net.ReadFloat()
		HS2_ShowToast(text, kind, dur)
	end)

	hook.Add("DrawOverlay", "HS2_ToastDraw", function()
		local list = TS.list
		if #list == 0 or gui.IsGameUIVisible() then return end
		local now = RealTime()
		for i = #list, 1, -1 do
			if now >= list[i].die then table.remove(list, i) end
		end
		local W, H = ScrW(), ScrH()
		local y = math.floor(H * 0.17)
		for _, t in ipairs(list) do
			local age, left = now - t.born, t.die - now
			local a = math.Clamp(age / 0.15, 0, 1) * math.Clamp(left / 0.4, 0, 1)
			local font = t.kind == 1 and "HS2_ToastBig" or "HS2_ToastSmall"
			local txt = t.count > 1 and (t.text .. "  ×" .. t.count) or t.text
			surface.SetFont(font)
			local tw, th = surface.GetTextSize(txt)
			local pw, ph = math.floor(tw + 44), math.floor(th + 16)
			local x = math.floor(W / 2 - pw / 2)
			local pop = (t.bump > 0 and now - t.bump < 0.2) and 2 or 0
			if HS2_ArtPlate then
				HS2_ArtPlate(x, y, pw, ph, 235 * a, t.seed)
			else
				draw.RoundedBox(6, x, y, pw, ph, Color(181, 167, 141, 235 * a))
			end
			local bc = TS.bar[t.kind] or TS.bar[0]
			draw.NoTexture()
			surface.SetDrawColor(bc.r, bc.g, bc.b, 230 * a)
			surface.DrawRect(x + 12, y + ph - 6, math.floor((pw - 24) * math.Clamp(left / t.len, 0, 1)), 3)
			local tc = TS.txt[t.kind] or TS.txt[0]
			draw.SimpleText(txt, font, W / 2, y + ph / 2 - 1 - pop, Color(tc.r, tc.g, tc.b, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			y = y + ph + 6
		end
	end)
end

-- r24: после раунда сервер убирает все тела (hs2_corpse_cleanup) — здесь гасим и клиентские ragdoll'ы
net.Receive("HS2_ClearCorpses", function()
	game.RemoveRagdolls()
end)

end
