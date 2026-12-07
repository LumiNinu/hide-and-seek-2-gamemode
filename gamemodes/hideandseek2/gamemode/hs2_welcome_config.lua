--[[ ===== НАСТРОЙКИ ЭКРАНА ПРИ ВХОДЕ В ИГРУ (hs2_welcome.lua) =====
     Этот файл можно править самому, без программиста: тексты, цвета, музыка, модель,
     кнопки и советы. После правки — перезапусти карту (или перезайди на сервер).

     ЦВЕТА: { красное, зелёное, синее } — каждое число 0..255.
     ТЕКСТЫ: ru = русский, en = английский, pt = бразильский португальский, es = испанский.
     МУЗЫКА: путь от папки sound/ (например "hs2/music/ambient/ambient_loop.mp3").
             Свой файл положи в content/sound/... и пропиши путь здесь; режим раздаёт его сам,
             если файл лежит в content/sound/hs2/ (иначе добавь resource.AddFile в init.lua).
     МОДЕЛЬ: путь от папки models/ — силуэт справа. Любая модель киллера из паков режима.
     КНОПКИ: id — что делает кнопка (список ниже), ru/en/pt/es — надпись.
             Порядок кнопок = порядок в списке; можно убирать и добавлять строки.
       id = "play"       — закрыть экран и играть
       id = "chars"      — окно персонажей (киллеры)
       id = "shop"       — магазин
       id = "emotes"     — эмоции
       id = "settings"   — настройки режима
       id = "news"       — что нового (список изменений)
       id = "disconnect" — выйти с сервера (с подтверждением)
     СОВЕТЫ: строки внизу экрана, меняются сами каждые tipInterval секунд.
     ВЫКЛЮЧИТЬ ЭКРАНСОВСЕМ: enabled = false (или игрок у себя: O-меню → настройки → «Экран при входе»). ]]

HS2_WELCOME_CFG = {
	enabled = true,

	-- музыка приветствия (зациклена); громкость 0..1 умножается на громкость эмбиента игрока.
	-- Подходящий сезонный трек: hs2_menu/halloween.ogg (Darkest Child) или hs2_menu/normal.ogg.
	music = "hs2_menu/ghost-story.ogg",
	musicVolume = 0.5,
	musicBySeason = { halloween = "hs2_menu/ghost-story.ogg", normal = "hs2_menu/gloom.ogg" },

	-- силуэт справа: модель и сторона (1 = справа, -1 = слева)
	model = "models/gentoi/walterfiles/bon.mdl",
	modelSide = 1,

	-- палитра экрана (в стиле режима: бумага, чернила, жёлтый и фиолетовый акценты)
	bg = { 16, 12, 26 },          -- фон (тёмные чернила)
	accent = { 240, 200, 70 },    -- главный акцент (жёлтый): полоски кнопок, свечение
	accent2 = { 110, 70, 190 },   -- второй акцент (фиолетовый): полосы фона, советы
	paper = { 236, 226, 204 },    -- цвет заголовка и текста на плашках

	-- маленькая плашка над заголовком (ивент/версия — что угодно)
	badge = { ru = "ТЫКВЕННАЯ НОЧЬ", en = "PUMPKIN NIGHT", pt = "NOITE DAS ABÓBORAS", es = "NOCHE DE CALABAZAS" },

	-- заголовок и фраза под ним (печатаются посимвольно)
	title = "HIDE AND SEEK 2",
	tagline = {
		ru = "Прячься. Беги. Выживи до последнего.",
		en = "Hide. Run. Survive to the end.",
		pt = "Esconda-se. Corra. Sobreviva até o fim.",
		es = "Escóndete. Corre. Sobrevive hasta el final.",
	},

	-- кнопки слева (порядок = порядок показа)
	buttons = {
		{ id = "play",       ru = "Играть",            en = "Play",             pt = "Jogar",          es = "Jugar" },
		{ id = "chars",      ru = "Персонажи",         en = "Characters",       pt = "Personagens",    es = "Personajes" },
		{ id = "shop",       ru = "Магазин",           en = "Shop",             pt = "Loja",           es = "Tienda" },
		{ id = "settings",   ru = "Настройки",         en = "Settings",         pt = "Configurações",  es = "Ajustes" },
		{ id = "players",    ru = "Игроки",          en = "Players",        pt = "Jogadores",      es = "Jugadores" },
		{ id = "afk",        ru = "Отойти (AFK)",    en = "Go AFK",          pt = "Ficar AFK",       es = "Estar AFK" },
		{ id = "news",       ru = "Что нового",        en = "What's new",       pt = "Novidades",      es = "Novedades" },
		{ id = "menu",       ru = "Меню режима",     en = "Mode menu",       pt = "Menu do modo",    es = "Menú del modo" },
		{ id = "gmodmenu",    ru = "Меню GMod",      en = "GMod menu",      pt = "Menu do GMod",    es = "Menú de GMod" },
		{ id = "disconnect", ru = "Выйти",             en = "Disconnect",       pt = "Sair",           es = "Salir" },
	},

	-- советы внизу экрана (меняются сами)
	tips = {
		{ ru = "ЛКМ по киллеру — отметить его для всей команды.", en = "LMB on the killer marks them for the whole team.", pt = "M1 no assassino marca ele para toda a equipe.", es = "Clic izq. en el asesino lo marca para todo el equipo." },
		{ ru = "Стамина кончается — прячься, пока восстанавливаешь дыхание.", en = "Stamina runs out — hide while you catch your breath.", pt = "O fôlego acaba — esconda-se para recuperar.", es = "La resistencia se agota — escóndete para recuperarla." },
		{ ru = "Последний выживший включает LMS — свою музыку и шанс на победу.", en = "The last survivor triggers LMS — its own music and a chance to win.", pt = "O último sobrevivente ativa o LMS — música própria e chance de vencer.", es = "El último superviviente activa LMS — música propia y la oportunidad de ganar." },
		{ ru = "Тыквы дают конфеты — за них покупается Майкл Майерс во время ивента.", en = "Pumpkins give candy — spend it on Michael Myers during the event.", pt = "Abóboras dão doces — troque por Michael Myers durante o evento.", es = "Las calabazas dan dulces — canjéalos por Michael Myers en el evento." },
		{ ru = "Клавиши способностей меняются в O-меню → Бинды.", en = "Ability keys can be changed in O-menu → Binds.", pt = "As teclas de habilidades mudam no menu O → Teclas.", es = "Las teclas de habilidades se cambian en el menú O → Teclas." },
		{ ru = "Двери выбиваются с разбега — не стой перед киллером.", en = "Doors break at a run — don't stand still in front of the killer.", pt = "Portas quebram em disparada — não pare na frente do assassino.", es = "Las puertas se rompen al correr — no te quedes frente al asesino." },
		{ ru = "Команда !traps подсвечивает мины и растяжки сквозь стены.", en = "Use !traps to reveal mines and tripwires through walls.", pt = "Use !traps para revelar minas e armadilhas de fio através das paredes.", es = "Usa !traps para revelar minas y cables trampa a través de las paredes." },
	},
	tipInterval = 7, -- секунд между советами
}