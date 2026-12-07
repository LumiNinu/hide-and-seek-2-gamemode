--[[ HS2 БИНДЫ: все клавиши режима — клиентские конвары hs2_key_* (код KEY_*/MOUSE_*, 0 = не назначено).
     Обработчики читают их «вживую». Настройка — O-меню → «Бинды».
     Способности пиллов: паки ждут жёстких KEY_1/KEY_R/…; их хуки PlayerButtonDown/Up обёрнуты
     и получают «логическую» клавишу по бинду игрока (сервер читает бинд через userinfo). ]]

-- ctx: где клавиша действует (для предупреждений о конфликтах)
--   all — везде; play — живой игрок; surv — выживший; pill — в пилле киллера; editor — редактор спавнов
HS2_BINDS = {
	{ cv = "hs2_key_menu", def = KEY_O, ctx = "all", group = 1, ru = "Меню режима", en = "Gamemode menu", pt = "Menu do modo", es = "Menú del modo" },
	{ cv = "hs2_key_admin", def = KEY_P, ctx = "all", group = 1, admin = true, ru = "Админ-меню", en = "Admin menu", pt = "Menu admin", es = "Menú de administración" },
	{ cv = "hs2_key_qmenu", def = KEY_F1, ctx = "all", group = 1, admin = true, ru = "Спавн-меню", en = "Spawn menu", pt = "Menu de spawn", es = "Menú de creación" },

	{ cv = "hs2_key_emote", def = KEY_G, ctx = "play", group = 2, ru = "Колесо эмоций / отмена танца", en = "Emote wheel / stop emote", pt = "Roda de gestos / parar gesto", es = "Rueda de gestos / detener gesto" },
	{ cv = "hs2_key_tp", def = KEY_B, ctx = "play", group = 2, ru = "Третье лицо / вид Майкла", en = "Third person / Michael view", pt = "Terceira pessoa / vista do Michael", es = "Tercera persona / vista de Michael" },
	{ cv = "hs2_key_cam_lock", def = KEY_Q, ctx = "play", group = 2, ru = "Замок камеры (третье лицо)", en = "Camera lock (third person)", pt = "Trava da câmera (terceira pessoa)", es = "Bloqueo de cámara (tercera persona)" },
	{ cv = "hs2_key_tp_swap", def = MOUSE_MIDDLE, ctx = "play", group = 2, ru = "Сменить плечо камеры", en = "Swap camera shoulder", pt = "Trocar ombro da câmera", es = "Cambiar el hombro de la cámara" },

	{ cv = "hs2_key_voice", def = KEY_N, ctx = "all", group = 3, ru = "Голосовой чат", en = "Voice chat", pt = "Chat de voz", es = "Chat de voz" },
	{ cv = "hs2_key_radio", def = KEY_H, ctx = "play", group = 3, ru = "Рация (только своя команда)", en = "Team radio", pt = "Rádio de equipe", es = "Radio de equipo" },
	{ cv = "hs2_key_flash", def = KEY_F, ctx = "play", group = 3, server = true, ru = "Фонарик / ночное зрение; в камерах Night-Guard — переключение видения", en = "Flashlight / night vision; toggles Night-Guard camera vision", pt = "Lanterna / visão noturna; alterna visão da câmera do Night-Guard", es = "Linterna / visión nocturna. En las cámaras de Night-Guard, alterna la visión nocturna" },

	{ cv = "hs2_key_pill_1", def = KEY_1, ctx = "pill", group = 4, pill = true, ru = "Способность [1]", en = "Ability [1]", pt = "Habilidade [1]", es = "Habilidad [1]" },
	{ cv = "hs2_key_pill_2", def = KEY_2, ctx = "pill", group = 4, pill = true, ru = "Способность [2]", en = "Ability [2]", pt = "Habilidade [2]", es = "Habilidad [2]" },
	{ cv = "hs2_key_pill_3", def = KEY_3, ctx = "pill", group = 4, pill = true, ru = "Способность [3]", en = "Ability [3]", pt = "Habilidade [3]", es = "Habilidad [3]" },
	{ cv = "hs2_key_pill_pickup", def = KEY_V, ctx = "pill", group = 4, pill = true, ru = "Withered Bon: нести тело", en = "Withered Bon: carry body", pt = "Withered Bon: carregar corpo", es = "Withered Bon — cargar el cuerpo" },
	{ cv = "hs2_key_pill_e", def = KEY_E, ctx = "pill", group = 4, pill = true, ru = "Способность [E]", en = "Ability [E]", pt = "Habilidade [E]", es = "Habilidad [E]" },
	{ cv = "hs2_key_pill_r", def = KEY_R, ctx = "pill", group = 4, pill = true, ru = "Способность [R]", en = "Ability [R]", pt = "Habilidade [R]", es = "Habilidad [R]" },
	{ cv = "hs2_key_pill_t", def = KEY_T, ctx = "pill", group = 4, pill = true, ru = "Способность [T]", en = "Ability [T]", pt = "Habilidade [T]", es = "Habilidad [T]" },

	{ cv = "hs2_key_ed_place", def = KEY_E, ctx = "editor", group = 5, admin = true, ru = "Редактор: поставить точку", en = "Editor: place point", pt = "Editor: colocar ponto", es = "Editor — colocar un punto" },
	{ cv = "hs2_key_ed_remove", def = KEY_R, ctx = "editor", group = 5, admin = true, ru = "Редактор: убрать точку", en = "Editor: remove point", pt = "Editor: remover ponto", es = "Editor — eliminar un punto" },
}

-- что делает бинд (вторая строка во вкладке «Бинды»)
local DESC = {
	hs2_key_menu = { "Профиль, игроки, персонажи, магазин, настройки", "Profile, players, characters, shop, settings", "Perfil, jogadores, personagens, loja, configurações", "Perfil, jugadores, personajes, tienda y ajustes" },
	hs2_key_admin = { "Настройки сервера, раунды, деньги (только админ)", "Server settings, rounds, money (admins only)", "Configurações do servidor, rodadas, dinheiro (apenas admins)", "Ajustes del servidor, rondas y dinero (solo administradores)" },
	hs2_key_qmenu = { "Спавн пропов и инструментов (только админ)", "Props and tools spawn menu (admins only)", "Menu de spawn de props e ferramentas (apenas admins)", "Menú de objetos y herramientas (solo administradores)" },
	hs2_key_emote = { "Открыть колесо танцев; ещё раз — прекратить танец", "Open the dance wheel; press again to stop", "Abre a roda de gestos. Pressione novamente para parar.", "Abre la rueda de gestos. Vuelve a pulsar para detener el gesto." },
	hs2_key_tp = { "Переключить третье лицо; у Майкла — первое/третье лицо", "Toggle third person; for Michael, switch first/third person", "Alternar terceira pessoa; para Michael, alternar primeira/terceira pessoa", "Alterna la tercera persona. Con Michael, alterna entre primera y tercera persona." },
	hs2_key_cam_lock = { "Связать камеру и разворот персонажа (shift-lock); работает только в третьем лице", "Lock camera and character facing together (shift-lock); third person only", "Travar câmera e orientação do personagem juntas (shift-lock); somente em terceira pessoa", "Vincula la cámara y la orientación del personaje en tercera persona." },
	hs2_key_tp_swap = { "Перекинуть камеру на другое плечо", "Move the camera to the other shoulder", "Mover a câmera para o outro ombro", "Cambia la cámara al otro hombro." },
	hs2_key_voice = { "Включить/выключить микрофон (держать — если в настройках выключено «переключение»)", "Toggle the mic (hold to talk if toggle mode is off in settings)", "Ativar/desativar microfone (segurar para falar se alternância estiver desligada)", "Activa o desactiva el micrófono. Si la alternancia está desactivada, mantén pulsado para hablar." },
	hs2_key_radio = { "Говорить по рации: слышит только твоя команда, с помехами (держать/переключать — как голос)", "Talk on the radio: only your team hears you, with static (hold/toggle like voice)", "Falar pelo rádio: só sua equipe ouve, com estática (segurar/alternar como voz)", "La radio solo se oye en tu equipo e incluye ruido de estática. Funciona como el chat de voz." },
	hs2_key_flash = { "Выжившему — фонарик, киллеру — ночное зрение; в мониторе Night-Guard — переключение ночного видения камер", "Survivor flashlight, killer night vision; toggles camera night vision in the Night-Guard monitor", "Sobrevivente — lanterna, assassino — visão noturna; no monitor Night-Guard — alternar visão noturna da câmera", "Linterna para el superviviente y visión nocturna para el asesino. En el monitor de Night-Guard, alterna la visión nocturna." },
	hs2_key_pill_pickup = { "Нажать: поднять/отпустить тело Бона.", "Press: pick up/drop Bon's body.", "Pressione: pegar/soltar o corpo de Bon.", "Recoge o suelta el cuerpo de Bon." },
	hs2_key_ed_place = { "Поставить точку спавна там, куда смотришь", "Place a spawn point where you look", "Colocar ponto de spawn onde você olhar", "Coloca un punto de aparición donde miras." },
	hs2_key_ed_remove = { "Убрать ближайшую точку спавна", "Remove the nearest spawn point", "Remover o ponto de spawn mais próximo", "Elimina el punto de aparición más cercano." },
}
for _, b in ipairs(HS2_BINDS) do
	local d = DESC[b.cv]
	if d then
		b.desc_ru, b.desc_en, b.desc_pt, b.desc_es = d[1], d[2], d[3], d[4]
	elseif b.pill then
		local k = string.match(b.ru, "%[(.-)%]") or "?"
		b.desc_ru = "Умение киллера в слоте [" .. k .. "] — см. карточку персонажа"
		b.desc_en = "Killer ability in slot [" .. k .. "], see the character card"
		b.desc_pt = "Habilidade do assassino no espaço [" .. k .. "]. Veja a ficha do personagem."
		b.desc_es = "Habilidad del asesino en la ranura [" .. k .. "]. Consulta la ficha del personaje."
	end
end

HS2_BIND_GROUPS = {
	{ ru = "Меню", en = "Menus", pt = "Menus", es = "Menús" },
	{ ru = "Эмоции и камера", en = "Emotes & camera", pt = "Emotes e câmera", es = "Gestos y cámara" },
	{ ru = "Раунд", en = "Round", pt = "Rodada", es = "Ronda" },
	{ ru = "Способности пилла (киллер)", en = "Pill abilities (killer)", pt = "Habilidades da pílula (assassino)", es = "Habilidades del disfraz (asesino)" },
	{ ru = "Редактор спавнов (админ)", en = "Spawn editor (admin)", pt = "Editor de spawn (admin)", es = "Editor de puntos de aparición (administración)" },
}

-- какие контексты пересекаются (одна клавиша в двух пересекающихся = конфликт)
local CTX = {
	all = { surv = true, kill = true, editor = true },
	play = { surv = true, kill = true },
	surv = { surv = true },
	pill = { kill = true },
	editor = { editor = true },
}

HS2_BIND_BY_CV = {}
for _, b in ipairs(HS2_BINDS) do HS2_BIND_BY_CV[b.cv] = b end

if CLIENT then
	for _, b in ipairs(HS2_BINDS) do
		CreateClientConVar(b.cv, tostring(b.def), true, b.server or b.pill or false, "HS2 key: " .. b.en)
	end
end

-- текущая клавиша бинда (клиент — свой конвар, сервер — userinfo игрока)
-- персональные переопределения клавиш: только этому персонажу и только если игрок не менял бинд сам
HS2_CHAR_KEY_OVERRIDE = {
	Michael_Myers = { hs2_key_flash = KEY_V }, -- F у него занята хваткой пака
}

function HS2_KeyFor(ply, cv)
	local b = HS2_BIND_BY_CV[cv]
	local def = b and b.def or 0
	local key
	if CLIENT then
		local c = GetConVar(cv)
		key = c and c:GetInt() or def
	else
		key = math.floor(ply:GetInfoNum(cv, def))
	end
	if key == def and HS2_CHAR_KEY_OVERRIDE then
		local who = CLIENT and LocalPlayer() or ply
		if IsValid(who) then
			local map = HS2_CHAR_KEY_OVERRIDE[who:GetNWString("HS2_CharID", "")]
			if map and map[cv] then return map[cv] end
		end
	end
	return key
end

-- нажата ли клавиша бинда (0 = не назначено; во время захвата клавиши в меню — ничего не срабатывает)
function HS2_KeyHit(ply, btn, cv)
	if CLIENT and HS2_BindCapturing then return false end
	-- «липкие руки» из тыквы: способности временно не работают
	if IsValid(ply) and ply.HS2_NoAbilityUntil and CurTime() < ply.HS2_NoAbilityUntil then return false end
	local k = HS2_KeyFor(ply, cv)
	return k > 0 and k == btn
end

--[[ ПЕРЕНАЗНАЧЕНИЕ КЛАВИШ СПОСОБНОСТЕЙ ПИЛЛОВ ]]
local PILL = {}
for _, b in ipairs(HS2_BINDS) do if b.pill then PILL[#PILL + 1] = b end end

--[[ r20: у части паков способность висит на жёсткой клавише, которую карточка не обещает.
     Переадресация: логическая клавиша HS2 -> клавиша, которую слушает пак.
     Так «1» у Herobrine делает то же, что его R (пак умеет только R). ]]
HS2_PILL_KEYMAP = HS2_PILL_KEYMAP or {
	Herobrine = { [KEY_1] = KEY_R },
}

-- физическая клавиша -> логическая для кода пака; 0 = съесть (логическую клавишу перенесли)
function HS2_PillKey(ply, btn)
	for _, b in ipairs(PILL) do
		if HS2_KeyFor(ply, b.cv) == btn then return b.def end
	end
	-- раньше здесь возвращался 0 (клавиша «съедалась»), если бинд переназначен.
	-- Из-за этого старые клавиши 1/2/3 переставали доходить до паков: жмёшь — ноль реакции.
	return btn
end

local PILL_HOOKS = {
	PlayerButtonDown = { "pk_pill_keypressed", "ActivateKeybind_noodles_bon", "ActivateKeybind_redrawn_gentoi_pills_noodles", "DetectUseKey_locst", "DetectUseKey_Nosey",
		"ActivateKeybind_ignited_gentoi_pills", "ActivateKeybind_HERObrine_pills_noodles", "Indoraptor_PillHotkeys",
		-- r25: хуки, которые раньше не оборачивались вовсе — их клавиши нельзя было ни переназначить, ни «съесть»
		"HorrifyingHybrids_PillHotkeys", "Indominus_PillHotkey1", "Indominus_PillHotkey3", "Scorpios_PillHotkey1" },
	PlayerButtonUp = { "pk_pill_keyreleased", "deactivateKeybind_noodles_bon" },
	KeyPress = { "pk_pill_keypress", "MissCircles_Dance_KeyPress" },
}

-- r20: помимо списка выше оборачиваем ВСЕ чужие PlayerButtonDown/Up: имя хука не говорит,
-- умеет ли пак переназначать клавиши, а раньше из-за этого у половины киллеров способности
-- висели на жёсткой клавише. Свои (HS2_*) и уже обёрнутые не трогаем.
local WRAP_ALL_SKIP = {
	PlayerButtonDown = { ["HalloweenKnife.FGrab"] = true },
}
local function SkipDynamicName(ev, n)
	if not isstring(n) or string.sub(n, 1, 4) == "HS2_" then return true end
	if HS2_BindCapturing and ev == "PlayerButtonDown" then return true end
	local s = WRAP_ALL_SKIP[ev]
	return s ~= nil and s[n] == true
end

-- глобальная: переживает автообновление файла (иначе клавиши пиллов оборачивались повторно)
HS2_BindsWrapped = HS2_BindsWrapped or setmetatable({}, { __mode = "k" })
local wrapped = HS2_BindsWrapped

local function WrapPillHooks()
	local ht = hook.GetTable()
	for ev, names in pairs(PILL_HOOKS) do
		local t = ht[ev]
		if t then
			-- список известных имён + все остальные чужие хуки этого события
			local seen = {}
			local function One(n)
				if seen[n] then return end
				seen[n] = true
				local orig = t[n]
				if isfunction(orig) and not wrapped[orig] then
					local fn = function(ply, btn)
						if not IsValid(ply) or not ply:IsPlayer() then return end
						if CLIENT then
							if HS2_BindCapturing or not IsFirstTimePredicted() or gui.IsConsoleVisible() or gui.IsGameUIVisible() or IsValid(vgui.GetKeyboardFocus()) then return end
						end
						local pill = HS2_PillOf and HS2_PillOf(ply) or nil
						if not IsValid(pill) then return orig(ply, btn) end
						-- KeyPress carries IN_* flags. PlayerButtonDown carries BUTTON_CODE values.
						local command = ev == "KeyPress"
						if ev ~= "PlayerButtonUp" and HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(ply, command and btn or nil) then return end
						-- «липкие руки» из тыквы; release нельзя проглатывать
						if ev == "PlayerButtonDown" and ply.HS2_NoAbilityUntil and CurTime() < ply.HS2_NoAbilityUntil then return end
						if ev == "PlayerButtonDown" and pill.animFreeze then return end
						if ev == "KeyPress" and n == "pk_pill_keypress" and pill:GetPillForm() == "pill_indo" and btn == IN_RELOAD then return end
						if SERVER and ev == "PlayerButtonDown" and n == "pk_pill_keypressed" and pill:GetPillForm() == "pill_indo"
							and btn == HS2_KeyFor(ply, "hs2_key_pill_r") and pill.formTable and isfunction(pill.formTable.reload) then
							pill.formTable.reload(ply, pill)
							return true
						end
						local k = command and btn or HS2_PillKey(ply, btn)
						if n == "Indoraptor_PillHotkeys" then
							if btn == HS2_KeyFor(ply, "hs2_key_pill_3") then
								k = KEY_N
							elseif btn == KEY_N then
								return
							end
						end
						if k == 0 then return end
						if not command and HS2_PILL_KEYMAP then
							local cm = HS2_PILL_KEYMAP[ply:GetNWString("HS2_CharID", "")]
							if cm and cm[k] then k = cm[k] end
						end
						-- запоминаем нажатие слота: HUD считает перезарядку от него
						if ev == "PlayerButtonDown" and HS2_KillerCdPress then
							local slot = (k == KEY_1 and 1) or (k == KEY_2 and 2) or (k == KEY_3 and 3)
							if slot then HS2_KillerCdPress(ply, slot) end
						end
						if SERVER and HS2_RunPillInput then
							return HS2_RunPillInput(ply, pill, k, function() return orig(ply, k) end, ev)
						end
						return orig(ply, k)
					end
					wrapped[fn] = true
					hook.Add(ev, n, fn)
				end
			end
			for _, n in ipairs(names) do One(n) end
			if (ev == "PlayerButtonDown" or ev == "PlayerButtonUp")
				and (not HS2_CVN or HS2_CVN("hs2_pill_wrap_all", 1) ~= 0) then
				for n in pairs(t) do
					if not SkipDynamicName(ev, n) then One(n) end
				end
			end
		end
	end
end

hook.Add("InitPostEntity", "HS2_PillKeyWrap", WrapPillHooks)
timer.Create("HS2_PillKeyWrap", 5, 0, WrapPillHooks)

if not CLIENT then return end

local function L(ru, en, pt, es)
	return HS2_TR(ru, en, pt, es)
end

local MOUSE_NAMES = {
	[MOUSE_LEFT] = { "ЛКМ", "LMB", "M1", "Clic izq." }, [MOUSE_RIGHT] = { "ПКМ", "RMB", "M2", "Clic der." }, [MOUSE_MIDDLE] = { "СКМ", "MMB", "M3", "Clic central" },
	[MOUSE_4] = { "Мышь 4", "Mouse 4", "Mouse 4", "Botón 4" }, [MOUSE_5] = { "Мышь 5", "Mouse 5", "Mouse 5", "Botón 5" },
}

function HS2_KeyName(code)
	code = tonumber(code) or 0
	if code <= 0 then return "—" end
	local m = MOUSE_NAMES[code]
	if m then return L(m[1], m[2], m[3], m[4]) end
	local n = input.GetKeyName(code)
	return n and string.upper(n) or ("#" .. code)
end

local function Visible(b) return not b.admin or LocalPlayer():IsAdmin() end

-- палитра O-меню: тёмно-синие рваные плашки, голубой обод, синяя тень
local NAVY2, NAVYHI, NAVYDN = Color(29, 25, 53), Color(44, 38, 78), Color(64, 56, 118)
local ICE, ICE_DIM, STEEL = Color(196, 233, 242), Color(196, 233, 242, 165), Color(108, 143, 182)
local WARN_HARD, WARN_SOFT = Color(255, 140, 160), Color(240, 205, 120)

local function NavyPlate(x, y, w, h, fill, seed, rim)
	draw.NoTexture()
	surface.SetDrawColor(40, 90, 210, 200)
	surface.DrawPoly(HS2_HandPoly(x + 3, y + 4, w, h, seed, 2))
	surface.SetDrawColor(rim or STEEL)
	surface.DrawPoly(HS2_HandPoly(x, y, w, h, seed, 2))
	surface.SetDrawColor(fill)
	surface.DrawPoly(HS2_HandPoly(x + 3, y + 3, w - 6, h - 6, seed + 1, 1))
end

-- движковые бинды, которые наша клавиша перекроет «вдвойне»
local ENGINE_IMPORTANT = {
	["+forward"] = true, ["+back"] = true, ["+moveleft"] = true, ["+moveright"] = true, ["+jump"] = true,
	["+duck"] = true, ["+attack"] = true, ["+attack2"] = true, ["+use"] = true, ["+reload"] = true,
	["+speed"] = true, ["+walk"] = true, ["+voicerecord"] = true, ["+showscores"] = true,
	["messagemode"] = true, ["messagemode2"] = true, ["toggleconsole"] = true, ["cancelselect"] = true,
}

-- предупреждения для бинда: другие наши бинды на той же клавише + важный бинд GMod
function HS2_BindWarnings(b)
	local k = HS2_KeyFor(LocalPlayer(), b.cv)
	if k <= 0 then return nil end
	local out = {}
	for _, o in ipairs(HS2_BINDS) do
		if o ~= b and Visible(o) and HS2_KeyFor(LocalPlayer(), o.cv) == k then
			local shared = false
			for c in pairs(CTX[b.ctx] or {}) do
				if CTX[o.ctx] and CTX[o.ctx][c] then shared = true break end
			end
			if shared then out[#out + 1] = L(o.ru, o.en) end
		end
	end
	local eng = input.LookupKeyBinding(k)
	local txt
	if #out > 0 then txt = L("Конфликт: ", "Conflict: ") .. table.concat(out, ", ") end
	if isstring(eng) and ENGINE_IMPORTANT[string.lower(eng)] then
		txt = (txt and (txt .. "  ·  ") or "") .. L("в GMod на ней: ", "GMod bind: ") .. eng
	end
	return txt, #out > 0
end

-- кнопка-биндер: клик — ждём клавишу (Esc — отмена), ПКМ — снять бинд
local function Binder(parent, b)
	local btn = vgui.Create("DButton", parent)
	btn:SetText("")
	btn.g = 0
	btn.OnCursorEntered = function() if HS2_PlayUISound then HS2_PlayUISound("hover") end end

	btn.Paint = function(s, w, h)
		s.g = Lerp(math.Clamp(FrameTime() * 14, 0, 1), s.g, (s:IsHovered() or s.trap) and 1 or 0)
		local col = s.trap and HS2_PASTEL.butter or (s:IsDown() and NAVYDN or (s:IsHovered() and NAVYHI or NAVY2))
		local grow = 4 * s.g
		NavyPlate(6 - grow, 6 - grow / 2, w - 14 + grow * 2, h - 14 + grow, col, 300 + #b.cv, s:IsHovered() and ICE or STEEL)
		local txt = s.trap and L("нажми клавишу…", "press a key…") or HS2_KeyName(HS2_KeyFor(LocalPlayer(), b.cv))
		draw.SimpleText(txt, "HS2_CM_Mid", w / 2 - 1, h / 2 - 2, s.trap and HS2_PASTEL.ink or ICE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	btn.DoClick = function(s)
		if HS2_PlayUISound then HS2_PlayUISound("click") end
		s.trap = true
		HS2_BindCapturing = true
		input.StartKeyTrapping()
		-- страховка: вкладку закрыли/сменили посреди захвата
		timer.Create("HS2_BindCaptureTO", 8, 1, function()
			if IsValid(s) then s.trap = false end
			HS2_BindCapturing = false
		end)
	end

	btn.DoRightClick = function(s)
		if s.trap then return end
		if HS2_PlayUISound then HS2_PlayUISound("click") end
		RunConsoleCommand(b.cv, "0")
	end

	btn.Think = function(s)
		if not s.trap then return end
		local code = input.CheckKeyTrapping()
		if not code and input.IsKeyTrapping() then return end
		s.trap = false
		timer.Simple(0.15, function() HS2_BindCapturing = false end)
		if code and code > 0 and code ~= KEY_ESCAPE and code ~= MOUSE_WHEEL_UP and code ~= MOUSE_WHEEL_DOWN then
			RunConsoleCommand(b.cv, tostring(code))
			if HS2_PlayUISound then HS2_PlayUISound("equip") end
		end
	end

	btn.OnRemove = function(s)
		if s.trap then HS2_BindCapturing = false end
	end

	return btn
end

local function SmallBtn(parent, text, col, onClick)
	local btn = vgui.Create("DButton", parent)
	btn:SetText("")
	btn.g = 0
	btn.OnCursorEntered = function() if HS2_PlayUISound then HS2_PlayUISound("hover") end end
	btn.Paint = function(s, w, h)
		s.g = Lerp(math.Clamp(FrameTime() * 14, 0, 1), s.g, s:IsHovered() and 1 or 0)
		local grow = 3 * s.g
		local t = isfunction(text) and text() or text
		NavyPlate(6 - grow, 6 - grow / 2, w - 14 + grow * 2, h - 14 + grow, s:IsDown() and NAVYDN or (s:IsHovered() and NAVYHI or NAVY2), 500 + #t, s:IsHovered() and ICE or STEEL)
		draw.SimpleText(t, "HS2_CM_Small", w / 2 - 1, h / 2 - 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	btn.DoClick = function(s)
		if HS2_PlayUISound then HS2_PlayUISound("click") end
		onClick(s)
	end
	return btn
end

-- вкладка «Бинды» O-меню
function HS2_BuildBindsTab(parent)
	local scroll = vgui.Create("DScrollPanel", parent)
	scroll:Dock(FILL)
	scroll:DockMargin(6, 6, 6, 6)
	-- скин O-меню (StripBG) не трогает вкладку: рисуем всё сами
	scroll.hs2KeepPaint = true
	scroll.Paint = function() end
	local vb = scroll:GetVBar()
	vb:SetWide(8)
	vb:SetHideButtons(true)
	vb.Paint = function() end
	vb.btnGrip.Paint = function(s, w, h) draw.RoundedBox(3, 1, 0, w - 2, h, STEEL) end

	-- шапка: подсказка + «сбросить всё» (второй клик подтверждает)
	local head = vgui.Create("Panel", scroll)
	head:Dock(TOP)
	head:SetTall(70)
	head:DockMargin(0, 0, 0, 6)
	head.Paint = function(s, w, h)
		NavyPlate(8, 8, w - 250, h - 18, NAVY2, 811)
		draw.SimpleText(L("Клик — назначить, Esc — отмена, ПКМ — снять", "Click to bind, Esc cancels, RMB clears"),
			"HS2_CM_Mid", 24, h / 2 - 2, ICE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local confirmUntil = 0
	local resetAll = SmallBtn(head, function()
		return RealTime() < confirmUntil and L("Точно? Ещё раз", "Sure? Click again") or L("Сбросить всё", "Reset all")
	end, WARN_HARD, function()
		if RealTime() >= confirmUntil then confirmUntil = RealTime() + 3 return end
		confirmUntil = 0
		for _, b in ipairs(HS2_BINDS) do RunConsoleCommand(b.cv, tostring(b.def)) end
		if HS2_PlayUISound then HS2_PlayUISound("equip") end
	end)
	resetAll:Dock(RIGHT)
	resetAll:SetWide(230)

	for gi, g in ipairs(HS2_BIND_GROUPS) do
		local any = false
		for _, b in ipairs(HS2_BINDS) do if b.group == gi and Visible(b) then any = true break end end

		if any then
			local gh = vgui.Create("Panel", scroll)
			gh:Dock(TOP)
			gh:SetTall(40)
			gh:DockMargin(0, 8, 0, 0)
			gh.Paint = function(s, w, h)
				HS2_PastelChip(L(g.ru, g.en, g.pt, g.es), "HS2_CM_Mid", 12, 4, ICE, 255, 0, 900 + gi)
			end

			for _, b in ipairs(HS2_BINDS) do
				if b.group == gi and Visible(b) then
					local row = vgui.Create("Panel", scroll)
					row:Dock(TOP)
					row:SetTall(b.desc_ru and 84 or 62)
					row:DockMargin(0, 2, 0, 0)
					row.Paint = function(s, w, h)
						local warn, hard = HS2_BindWarnings(b)
						NavyPlate(8, 5, w - 330, h - 14, NAVY2, 600 + #b.cv, warn and (hard and WARN_HARD or WARN_SOFT) or STEEL)
						local desc = b.desc_ru and L(b.desc_ru, b.desc_en, b.desc_pt, b.desc_es)
						local ny = desc and 22 or (warn and 18 or h / 2 - 3)
						draw.SimpleText(L(b.ru, b.en, b.pt, b.es), "HS2_CM_Mid", 22, ny, ICE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
						if desc then draw.SimpleText(desc, "HS2_CM_Small", 22, 44, ICE_DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
						if warn then
							draw.SimpleText(warn, "HS2_CM_Small", 22, desc and 62 or 40, hard and WARN_HARD or WARN_SOFT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
						end
					end

					local def = SmallBtn(row, L("сброс", "reset"), ICE, function()
						RunConsoleCommand(b.cv, tostring(b.def))
					end)
					def:Dock(RIGHT)
					def:SetWide(100)
					def:SetTooltip(L("По умолчанию: ", "Default: ") .. HS2_KeyName(b.def))

					local bind = Binder(row, b)
					bind:Dock(RIGHT)
					bind:SetWide(210)
				end
			end
		end
	end

	local note = vgui.Create("DLabel", scroll)
	note:Dock(TOP)
	note:DockMargin(14, 12, 14, 10)
	note:SetFont("HS2_CM_Small")
	note:SetTextColor(ICE_DIM)
	note:SetWrap(true)
	note:SetAutoStretchVertical(true)
	note:SetText(L("Движение, прыжок, атаки (ЛКМ/ПКМ), присед и чат — это обычные бинды GMod (Настройки → Клавиатура). "
		.. "Цифры 1–8 в колесе эмоций выбирают слот; в колесе выход — G или клавиша прыжка.",
		"Movement, jump, attacks (LMB/RMB), crouch and chat are regular GMod binds (Options → Keyboard). "
		.. "Numbers 1–8 pick a wheel slot; the wheel closes with G or your jump key.",
		"Movimento, salto, ataques, agachamento e chat usam os atalhos do GMod (Opções → Teclado). Pressione 1–8 para escolher um gesto. G ou a tecla de pulo fecha a roda.",
		"El movimiento, el salto, los ataques, agacharse y el chat usan los controles de GMod (Opciones → Teclado). Pulsa 1–8 para elegir un gesto. G o la tecla de salto cierra la rueda."))

	return scroll
end
