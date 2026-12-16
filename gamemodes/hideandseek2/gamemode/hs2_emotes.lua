--[[ HS2 ЭМОЦИИ (колесо, по умолчанию G) + ТРЕТЬЕ ЛИЦО (как в DBD/Forsaken)
     Эмоции из ActMod и базы анимаций «Base Anim-AM4» — теперь встроены в режим (Pack 3).
     Старые встроенные жесты удалены из каталога. Интерфейс эмоций гейммода остаётся своим;
     колесо ActMod в режим не интегрируется. Оставлен лишь функционал анимаций (последовательности
     amod_fortnite_* из Base Anim-AM4). Ресурсы анимаций относятся к Pack 3 content.
     Поля: am4 = эмоция из AM4, seq = имя анимации, dur = длина цикла (сек), loop = повторять до отмены/лимита,
     loopStart = секунда начала повтора (по умолчанию 0), loopEnd = конец повтора (по умолчанию конец seq).
     snd0 = музыка-вступление, snd = музыка (повторяется вместе с анимацией).
     WASD отменяет парные эмоции. Одиночные можно проигрывать на ходу.
     Покупка — O-меню → «Эмоции», до 8 штук в колесе. В раунде эмоции доступны живым игрокам вне формы пилла;
     сервер проверяет ограничения и запрещает эмоции в погоне.
     r19: звук был, а анимации нет. Причина: последовательности amod_* появляются у модели игрока только если
     у клиента подменён m_anm.mdl (база AM4 смонтирована ДО загрузки моделей). Если база не подключена у клиента
     (или смонтирована позже) — LookupSequence = -1, и CalcMainActivity молча ничего не делал. Теперь клиент
     сам проигрывает эмоцию на скрытом «аниматоре» (models/player/ani_am4/add_fortnite/anim_m|f_01–05.mdl —
     там эти анимации лежат напрямую) и рисует поверх него копию модели игрока через bonemerge.
     Модели-аниматоры и музыка входят в Pack 3 content и раздаются загрузчиком режима. ]]

HS2_EMOTE_SLOTS = 8
local PAIR_RANGE, PAIR_HEIGHT = 108, 24

-- id -> имя (ru/en), жест ACT или поза seq, цена по умолчанию (цены меняются в P-меню)
HS2_EMOTES = {
	{ am4 = true, id = "hello", ru = "Привет, друг!", en = "Hello Friend", es = "Hola, colega", pt = "Olá, Amigo", seq = "amod_fortnite_happywave", dur = 3.0, price = 350, snd = "actmod/i_act/am4/fortnite/emote_happywave_l.mp3" },
	{ am4 = true, id = "bowdeep", ru = "Низкий поклон", en = "Standing Bow", es = "Reverencia respetuosa", pt = "Saudação de Pé", seq = "amod_fortnite_ebony", dur = 4.0, price = 350, snd = "actmod/i_act/am4/fortnite/emot_ebony_start.mp3" },
	{ am4 = true, id = "regal", ru = "Королевское приветствие", en = "Regal Wave", es = "Saludo real", pt = "Aceno Royale", seq = "amod_fortnite_regalwave", dur = 6.33, price = 638, snd = "actmod/i_act/am4/fortnite/emote_regalwave.mp3" },
	{ am4 = true, id = "clues", ru = "Поиск улик", en = "Search for Clues", es = "Busca pistas", pt = "Procurar Pistas", seq = "amod_fortnite_baskisle", dur = 8.67, price = 733, loop = true, loopCycle = 0.115384615384615, loopRepeatTime = 7.7, snd0 = "actmod/i_act/am4/fortnite/emote_baskisle_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_baskisle_2.mp3" , actSoundFirst = 16.36667, actSoundRepeat = 15.40, actSoundStartDelay = 0.015, actSoundExtraDelay = 0.96667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "statue", ru = "Статуя", en = "Statuesque", es = "Escultural", pt = "Estátua!", seq = "amod_fortnite_statuepose", dur = 10.0, price = 829, loop = true, loopCycle = 0.206666666666666, loopRepeatTime = 7.93333, snd0 = "actmod/i_act/am4/fortnite/emote_statuepose_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_statuepose_2.mp3" , actSoundFirst = 39.05, actSoundRepeat = 37.05, actSoundStartDelay = 0.001, actSoundExtraDelay = 2, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "takel", ru = "Признание поражения", en = "Take The L", es = "Acepta la derrota", pt = "Aceite a Derrota", seq = "amod_fortnite_danceloser", dur = 0.8, price = 829, loop = true, snd = "actmod/i_act/am4/fortnite/emotes_takethel01.mp3" , actSoundFirst = 12.625, actSoundRepeat = 12.625, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "dab", ru = "Бесконечный дэб", en = "Infinite Dab", es = "Dab infinito", pt = "Dab Infinito", seq = "amod_fortnite_infinidab", dur = 1.83, price = 829, loop = true, loopCycle = 0.418181818181818, loopRepeatTime = 1.06667, snd0 = "actmod/i_act/am4/fortnite/emote_infinidab_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_infinidab_2.mp3" , actSoundFirst = 16.22667, actSoundRepeat = 15.46, actSoundStartDelay = 0.3, actSoundExtraDelay = 0.76667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "liar", ru = "Liar", en = "Liar", es = "Liar", pt = "Mentiroso", seq = "amod_fortnite_flamingpants", dur = 9.47, price = 925, loop = true, loopCycle = 0.112676056338028, loopRepeatTime = 8.4, snd0 = "actmod/i_act/am4/fortnite/emote_flamingpants_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_flamingpants_2.mp3" , actSoundFirst = 34.66667, actSoundRepeat = 33.6, actSoundStartDelay = 0.05, actSoundExtraDelay = 1.06667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "sorry", ru = "I Lied, I'm Sorry", en = "I Lied, I'm Sorry", es = "I Lied, I'm Sorry", pt = "I Lied, I'm Sorry", seq = "amod_fortnite_walkupapology", dur = 8.2, price = 925, loop = true, loopCycle = 0.085365853658536, loopRepeatTime = 7.5, snd0 = "actmod/i_act/am4/fortnite/emote_walkupapology_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_walkupapology_2.mp3" , actSoundFirst = 30.7, actSoundRepeat = 30, actSoundStartDelay = 0.15, actSoundExtraDelay = 0.7, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "violin", ru = "Скрипка", en = "Tiniest Violin", es = "El violín más pequeño del mundo", pt = "Chola Mais", seq = "amod_fortnite_tinytremors", dur = 13.37, price = 925, loop = true, loopCycle = 0.13715710723192, loopRepeatTime = 11.53333, snd0 = "actmod/i_act/am4/fortnite/emote_tinytremor_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_tinytremor_2.mp3" , actSoundFirst = 24.90, actSoundRepeat = 23.27, actSoundStartDelay = 0, actSoundExtraDelay = 1.63, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "look", ru = "Стильные движения", en = "The Look", es = "Estilazo", pt = "No Balanço", seq = "amod_fortnite_textile", dur = 8.0, price = 925, loop = true, snd = "actmod/i_act/am4/fortnite/emote_textile.mp3" , actSoundFirst = 24, actSoundRepeat = 24, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "sneeze", ru = "Smeeze", en = "Smeeze", es = "Smeeze", pt = "Ritmo do Ombrinho", seq = "amod_fortnite_dontsneeze", dur = 6.87, price = 1021, loop = true, loopCycle = 0.3398058252427184, loopRepeatTime = 4.53333, snd0 = "actmod/i_act/am4/fortnite/emote_dontsneeze_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_dontsneeze_2.mp3" , actSoundFirst = 11.28999, actSoundRepeat = 9.06666, actSoundStartDelay = 0, actSoundExtraDelay = 2.22333, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "paws", ru = "Цап-царап", en = "Paws & Claws", es = "Patas y garras", pt = "Patas e Garras", seq = "amod_fortnite_paws", dur = 4.43, price = 1021, loop = true, snd = "actmod/i_act/am4/fortnite/emote_paws.mp3" , actSoundFirst = 60.5, actSoundRepeat = 60.5, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "crab", ru = "Танец краба", en = "Crabby", es = "Cangrejo", pt = "Caranguejito", seq = "amod_fortnite_crabdance", dur = 7.6, price = 1021, loop = true, snd = "actmod/i_act/am4/fortnite/emote_crabdance_01.mp3" , actSoundFirst = 30.4, actSoundRepeat = 30.4, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "rawr", ru = "Ар-р-р!", en = "Rawr", es = "Rawr", pt = "Grr", seq = "amod_fortnite_trex", dur = 12.73, price = 1200, loop = true, snd = "actmod/i_act/am4/fortnite/emote_dino_complete.mp3" },
	{ am4 = true, id = "roar", ru = "Roar", en = "Roar", es = "Roar", pt = "Rugido", seq = "amod_fortnite_fatcats", dur = 11.33, price = 1500, loop = true, loopCycle = 0.0617647058823529, loopRepeatTime = 10.63333, snd0 = "actmod/i_act/am4/fortnite/emote_fatcats_1.ogg", snd = "actmod/i_act/am4/fortnite/emote_fatcats_2.ogg" , actSoundFirst = 21.96666, actSoundRepeat = 21.26666, actSoundStartDelay = 0.06, actSoundExtraDelay = 0.7, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "reanimated", ru = "Некротанец", en = "Reanimated", es = "Reanimado", pt = "Reanimado", seq = "amod_fortnite_technozombie", dur = 4.8, price = 1700, loop = true, snd = "actmod/i_act/am4/fortnite/emote_tzfounders_01.mp3" , actSoundFirst = 9.6, actSoundRepeat = 9.6, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "skeleton", ru = "Весёлый скелет", en = "Fright Funk", es = "Tembleque terrorífico", pt = "Balançando o Esqueleto", seq = "amod_fortnite_skeletondance", dur = 7.97, price = 1800, loop = true, loopCycle = 0.0627615062761506, loopRepeatTime = 7.46667, snd0 = "actmod/i_act/am4/fortnite/emote_skeleton_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_skeleton_2.mp3" , actSoundFirst = 30.36667, actSoundRepeat = 29.86667, actSoundStartDelay = 0.01, actSoundExtraDelay = 0.5, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "wednesday", ru = "Танец Уэнздей", en = "Wednesday's Dance", es = "Baile de Miércoles", pt = "Dança da Wandinha", seq = "amod_fortnite_polkaskate", dur = 7.4, price = 1900, loop = true, loopCycle = 0.090090090090090, loopRepeatTime = 6.73333, snd0 = "actmod/i_act/am4/fortnite/emote_polkaskate_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_polkaskate_2.mp3" , actSoundFirst = 20.86669, actSoundRepeat = 20.19999, actSoundStartDelay = 0.31, actSoundExtraDelay = 0.66667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "nocure", ru = "No Cure", en = "No Cure", es = "No hay cura", pt = "Sem Cura", seq = "amod_fortnite_medicinal", dur = 8.67, price = 1600, loop = true, loopCycle = 0.0498084291187739, loopRepeatTime = 8.26667, snd0 = "actmod/i_act/am4/fortnite/emote_medicinal_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_medicinal_2.mp3" , actSoundFirst = 8.7, actSoundRepeat = 8.19, actSoundStartDelay = 0.05, actSoundExtraDelay = 0.43333, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "mask", ru = "Снимаем маски", en = "Mask Off", es = "Mask Off", pt = "Sem Máscara", seq = "amod_fortnite_reveal", dur = 13.57, price = 2200, loop = true, loopCycle = 0.0565110565110565, loopRepeatTime = 12.8, snd0 = "actmod/i_act/am4/fortnite/emote_reveal_1.mp3", snd = "actmod/i_act/am4/fortnite/emote_reveal_2.mp3" , actSoundFirst = 7.1, actSoundRepeat = 6.4, actSoundStartDelay = 0, actSoundExtraDelay = 0.7, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "overdrive", ru = "Перезагрузка", en = "Overdrive", es = "Sobrecarga", pt = "Sobrecarregado", seq = "amod_fortnite_coolrobot", dur = 15.0, price = 2500, loop = true, loopRepeatTime = 15, snd = "actmod/i_act/am4/fortnite/emote_coolrobot01.mp3" , actSoundFirst = 60, actSoundRepeat = 60, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "slide", ru = "Само изящество", en = "Smooth Slide", es = "Deslizamiento delicado", pt = "Gingado Suave", seq = "amod_fortnite_stumble", dur = 5.43, price = 1212, loop = true, loopRepeatTime = 5.43333, snd = "actmod/i_act/am4/fortnite/emote_stumble01.ogg" , actSoundFirst = 10.86666, actSoundRepeat = 10.86666, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "potato", ru = "Mashed Potato", en = "Mashed Potato", es = "Puré de patata", pt = "Direto dos Anos 60", seq = "amod_fortnite_mashedpotato", dur = 7.5, price = 1212, loop = true, snd = "actmod/i_act/am4/fortnite/mashed_potato.mp3" , actSoundFirst = 60, actSoundRepeat = 60, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "hype", ru = "Хайп", en = "Hype", es = "Subidón", pt = "Hip-hop", seq = "amod_fortnite_shoot", dur = 3.53, price = 1117, loop = true, snd = "actmod/i_act/am4/fortnite/emotes_shoot_v7.mp3" , actSoundFirst = 13.43, actSoundRepeat = 13.43, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "oldschool", ru = "Классика", en = "Old School", es = "Vieja escuela", pt = "Velha Guarda", seq = "amod_fortnite_ogrunningman", dur = 3.87, price = 1117, loop = true, snd = "actmod/i_act/am4/fortnite/emote_ogrunningman_01.mp3" , actSoundFirst = 31.19, actSoundRepeat = 31.19, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "swing", ru = "Электро-свинг", en = "Electro Swing", es = "Electro swing", pt = "Gingado Eletrizante", seq = "amod_fortnite_electroswing", dur = 8.0, price = 1308, loop = true, snd = "actmod/i_act/am4/fortnite/emotes_electroswing.mp3" , actSoundFirst = 16, actSoundRepeat = 16, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "macarena", ru = "Макарена", en = "The Macarena", es = "La Macarena", pt = "Macarena", seq = "amod_fortnite_macaroons", dur = 9.3, price = 1500, loop = true, snd = "actmod/i_act/am4/fortnite/emote_macaroon.mp3" , actSoundFirst = 18.6, actSoundRepeat = 18.6, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "artgiant", ru = "Toosie Slide", en = "Toosie Slide", es = "Toosie Slide", pt = "Toosie Slide", seq = "amod_fortnite_artgiant", dur = 8.0, price = 1500, loop = true, snd = "actmod/i_act/am4/fortnite/Emote_Art_Giant01.mp3" , actSoundFirst = 35.2, actSoundRepeat = 35.2, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "coronation", ru = "Firework", en = "Firework", es = "Firework", pt = "Fogos de Artifício", seq = "amod_fortnite_coronation", dur = 8.0, price = 1800, loop = true, loopCycle = 0.114503816793893, loopRepeatTime = 7.73333, snd0 = "actmod/i_act/am4/fortnite/Emote_Coronation_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_Coronation_2.mp3" , actSoundFirst = 16.45, actSoundRepeat = 15.45, actSoundStartDelay = 0.02, actSoundExtraDelay = 1.0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "gracious", ru = "Humble", en = "HUMBLE", es = "Humble", pt = "Humildade", seq = "amod_fortnite_gracious", dur = 8.0, price = 1600, loop = true, loopCycle = 0.067961165048543, loopRepeatTime = 6.4, snd0 = "actmod/i_act/am4/fortnite/Emote_Gracious_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_Gracious_2.mp3" , actSoundFirst = 13.26667, actSoundRepeat = 12.8, actSoundStartDelay = 0.01, actSoundExtraDelay = 0.46667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "deflated", ru = "Pump up the Jam", en = "Pump up the Jam", es = "Pump up the Jam", pt = "Eletrohit", seq = "amod_fortnite_deflated", dur = 8.0, price = 1400, loop = true, snd = "actmod/i_act/am4/fortnite/Emote_Deflated_01.mp3" , actSoundFirst = 15.26667, actSoundRepeat = 15.26667, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "lowrider", ru = "Гангста-стиль", en = "Nuthin But A G Thang", es = "Nuthin' But A \"G\" Thang", pt = "Nuthin' But A \"G\" Thang", seq = "amod_fortnite_lowrider", dur = 8.0, price = 1300, loop = true, loopCycle = 0.0617283950617284, loopRepeatTime = 10.13333, snd0 = "actmod/i_act/am4/fortnite/Emote_LowRider_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_LowRider_2.mp3" , actSoundFirst = 20.93333, actSoundRepeat = 20.26666, actSoundStartDelay = 0, actSoundExtraDelay = 0.66667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "bygone", ru = "Take On Me", en = "Take On Me", es = "Take On Me", pt = "Take On Me", seq = "amod_fortnite_bygone", dur = 8.0, price = 1200, loop = true, loopCycle = 0.044692737430167, loopRepeatTime = 11.4, snd0 = "actmod/i_act/am4/fortnite/Emote_Bygone_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_Bygone_2.mp3" , actSoundFirst = 11.93333, actSoundRepeat = 11.4, actSoundStartDelay = 0, actSoundExtraDelay = 0.53333, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "telenovela", ru = "Havana", en = "Havana", es = "Havana", pt = "Havana", seq = "amod_fortnite_telenovela", dur = 8.0, price = 1100, loop = true, loopCycle = 0.06164383561643, loopRepeatTime = 9.13333, snd0 = "actmod/i_act/am4/fortnite/Emote_Telenovela_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_Telenovela_2.mp3" , actSoundFirst = 19.26, actSoundRepeat = 18.66, actSoundStartDelay = 0, actSoundExtraDelay = 0.6, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "funktime", ru = "Фанк-тайм", en = "Funky Time", pt = "Funky Time", es = "Hora funky", seq = "amod_fortnite_funktime", dur = 8.0, price = 900, loop = true, snd = "actmod/i_act/am4/fortnite/Emote_Funktime01.mp3" },
	{ am4 = true, id = "dancediscot3", ru = "Дискомания", en = "Disco Fever", es = "Fiebre de disco", pt = "Embalos da Discoteca", seq = "amod_fortnite_dancediscot3", dur = 8.0, price = 850, loop = true, loopCycle = 0.02230483271375, loopRepeatTime = 8.76667, snd = "actmod/i_act/am4/fortnite/Emote_Disco.mp3" , actSoundFirst = 8.54, actSoundRepeat = 8.54, actSoundStartDelay = 0.4, actSoundExtraDelay = 0, actSoundRepeatDelay = 0.4 },
	{ am4 = true, id = "dancepump", ru = "Памп-данс", en = "Pump Dance", pt = "Pump Dance", es = "Pump Dance", seq = "amod_fortnite_dancepump", dur = 8.0, price = 800, loop = true, loopFirstTime = 3.3583325, snd = "actmod/i_act/am4/fortnite/Emotes_PumpDance.mp3" , actSoundFirst = 13.66333, actSoundRepeat = 13.43333, actSoundStartDelay = 0.23, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "teenspirit", ru = "Song 2", en = "Song 2", es = "Song 2", pt = "Song 2", seq = "amod_fortnite_teenspirit", dur = 8.0, price = 550, loop = true, loopCycle = 0.059322033898305, loopRepeatTime = 7.4, snd0 = "actmod/i_act/am4/fortnite/Emote_TeenSpirit_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_TeenSpirit_2.mp3" , actSoundFirst = 18.87667, actSoundRepeat = 18.41, actSoundStartDelay = 0.03, actSoundExtraDelay = 0.46667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "salute", ru = "Воинское приветствие", en = "Salute", es = "¡Firmes!", pt = "Prestar Continência", seq = "amod_fortnite_salute", dur = 8.0, price = 450, loop = true, snd = "actmod/i_act/am4/fortnite/emote_salute_01.mp3" },
	{ am4 = true, id = "happyskipping", ru = "Вприпрыжку", en = "Tra La La", es = "Tralalá", pt = "Tra La La", seq = "amod_fortnite_happyskipping", dur = 8.0, price = 450, loop = true, snd = "actmod/i_act/am4/fortnite/Emote_HappySkipping01.mp3" , actSoundFirst = 19.724, actSoundRepeat = 19.724, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "caffeine", ru = "Кофейный оптимизм", en = "Caffeinated", es = "Cafeína", pt = "Café Concentrado", seq = "amod_fortnite_caffeine", dur = 8.0, price = 500, loop = true, loopCycle = 0.061224489795918, loopRepeatTime = 9.2, snd0 = "actmod/i_act/am4/fortnite/Emote_Caffeine_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_Caffeine_2.mp3" , actSoundFirst = 18.97, actSoundRepeat = 18.40, actSoundStartDelay = 0, actSoundExtraDelay = 0.57, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "highlife", ru = "Sucker", en = "Sucker", es = "Sucker", pt = "Sucker", seq = "amod_fortnite_highlife", dur = 8.0, price = 1300, loop = true, loopCycle = 0.11063829787234, loopRepeatTime = 6.96667, snd0 = "actmod/i_act/am4/fortnite/Emote_HighLife_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_HighLife_2.mp3" , actSoundFirst = 28.73335, actSoundRepeat = 27.86668, actSoundStartDelay = 0.01, actSoundExtraDelay = 0.86667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "lottalove", ru = "Maps", en = "Maps", es = "Maps", pt = "Maps", seq = "amod_fortnite_lottalove", dur = 8.0, price = 1000, loop = true, loopCycle = 0.0342052313883, loopRepeatTime = 16, snd0 = "actmod/i_act/am4/fortnite/Emote_LottaLove_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_LottaLove_2.mp3" , actSoundFirst = 32.56667, actSoundRepeat = 32, actSoundStartDelay = 0.1, actSoundExtraDelay = 0.56667, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "outburst", ru = "Всплеск эмоций", en = "Lo-fi Headbang", es = "Pasito Lo-Fi", pt = "Bate-cabeça Suave", seq = "amod_fortnite_outburst", dur = 8.0, price = 700, loop = true, loopCycle = 0.24596774578094, loopRepeatTime = 6.23333, snd0 = "actmod/i_act/am4/fortnite/Emote_Outburst_Music_1.mp3", snd = "actmod/i_act/am4/fortnite/Emote_Outburst_Music_2.mp3" , actSoundFirst = 8.26666, actSoundRepeat = 6.23333, actSoundStartDelay = 0, actSoundExtraDelay = 2.03333, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "jaywalk", ru = "Не смотри по сторонам", en = "Jaywalking", es = "Cruzar sin mirar", pt = "Passo da Passarela", seq = "amod_fortnite_jaywalk", dur = 8.0, price = 600, loop = true, snd = "actmod/i_act/am4/fortnite/Emote_Jaywalking_01.mp3" , actSoundFirst = 42.66, actSoundRepeat = 42.66, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "pompous", ru = "Хвастливая походка", en = "Swagger Strut", es = "Aires de grandeza", pt = "Caminhar Marrento", seq = "amod_fortnite_pompous", dur = 8.0, price = 600, loop = true, loopCycle = 0.428571428571428, loopRepeatTime = 0.8, snd = "actmod/i_act/am4/fortnite/Emote_Pompous_01.mp3" , actSoundFirst = 17.67, actSoundRepeat = 17.07, actSoundStartDelay = 0.6, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "lineage", ru = "Делай как я", en = "Dancery", es = "Bailoteo", pt = "Danceteria", seq = "amod_fortnite_lineage", dur = 8.0, price = 800, loop = true, snd = "actmod/i_act/am4/fortnite/Emote_Lineage.mp3" },
	{ am4 = true, id = "tangle", ru = "Перед глазами", en = "Dreamy Keys", es = "Ritmo de ensueño", pt = "Ode Onírica", seq = "amod_fortnite_tangle", dur = 8.3, price = 1400, loop = true, loopCycle = 0.08602150529623, loopRepeatTime = 8.3, snd0 = "actmod/i_act/am4/fortnite/Emote_Tangle_Music_Intro.mp3", snd = "actmod/i_act/am4/fortnite/Emote_Tangle_Music_Loop.mp3" , actSoundFirst = 34, actSoundRepeat = 33.2, actSoundStartDelay = 0.03, actSoundExtraDelay = 0.8, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "asteroid", ru = "Космические движения", en = "Deep Explorer", es = "Exploración estelar", pt = "Exploração das Profundezas", seq = "amod_fortnite_asteroid", dur = 12.8, price = 1600, loop = true, loopCycle = 0.03274559, loopRepeatTime = 12.8, snd0 = "actmod/i_act/am4/fortnite/Emote_Asteroid_I.mp3", snd = "actmod/i_act/am4/fortnite/Emote_Asteroid_L.mp3" , actSoundFirst = 13.23333, actSoundRepeat = 12.8, actSoundStartDelay = 0.05, actSoundExtraDelay = 0.45, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "highfive", ru = "Дай пять", en = "High Five", es = "Dame esos cinco", pt = "Toca Aqui", seq = "amod_fortnite_hi_five_1", dur = 2.0, price = 900, pair = {wait = "highfive_wait", host = "highfive_s1", guest = "highfive_s2", spacing = 64}, snd = "actmod/i_act/am4/fortnite/Emote_High_Five_2.mp3" },
	{ am4 = true, id = "highfive_wait", seq = "amod_fortnite_hi_five_1", dur = 2.0, hidden = true, wait = true, pairPhase = "wait" },
	{ am4 = true, id = "highfive_s1", seq = "amod_fortnite_hi_five_2", dur = 2.0, hidden = true, pairPhase = "host", snd = "actmod/i_act/am4/fortnite/Emote_High_Five_2.mp3" },
	{ am4 = true, id = "highfive_s2", seq = "amod_fortnite_hi_five_2", dur = 2.0, hidden = true, pairPhase = "guest" },
	{ am4 = true, id = "koreaneagle", ru = "Полёт орла", en = "Eagle", es = "Águila", pt = "Águia", seq = "amod_fortnite_koreaneagle", dur = 4.1, price = 1200, loop = true, loopFirstTime = 4.1, snd = "actmod/i_act/am4/fortnite/Emotes_KoreanEagle.ogg" , actSoundFirst = 18.64, actSoundRepeat = 18.64, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "bhangra", ru = "Танец урожая", en = "Bhangra Boogie", es = "Bhangra Boogie", pt = "Dança Bhangra", seq = "amod_fortnite_bhangra", dur = 10.864, price = 1700, loop = true, loopFirstTime = 10.864, snd = "actmod/i_act/am4/fortnite/Emote_Bhangra01.ogg" , actSoundFirst = 54.32, actSoundRepeat = 54.32, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "lazerdance", ru = "Пистолеты", en = "Lazer Blast", es = "Subidón de Lazer", pt = "Explosão Lazer", seq = "amod_fortnite_lazerdance", dur = 6.2, price = 1500, loop = true, loopFirstTime = 6.2, snd = "actmod/i_act/am4/fortnite/Emote_Lasagna.ogg" , actSoundFirst = 16.55, actSoundRepeat = 16.55, actSoundStartDelay = 0, actSoundExtraDelay = 0, actSoundRepeatDelay = 0 },
	{ am4 = true, id = "soar", ru = "Свободный полёт", en = "Soar Above", es = "A volar", pt = "Sobrevoe seus Inimigos", seq = "amod_fortnite_soar", dur = 12.0, price = 1900, loop = true, loopCycle = 0.0476190476190476, loopRepeatTime = 12, snd0 = "actmod/i_act/am4/fortnite/Emote_Soar_1.ogg", snd = "actmod/i_act/am4/fortnite/Emote_Soar_2.ogg" , actSoundFirst = 24.58, actSoundRepeat = 24, actSoundStartDelay = 0, actSoundExtraDelay = 0.58, actSoundRepeatDelay = 0 },

	-- Stock Garry's Mod act names and activities.
	{ id = "gmod_cheer", ru = "Ликование", en = "Cheer", pt = "Comemorar", es = "Celebrar", act = ACT_GMOD_TAUNT_CHEER, price = 0 },
	{ id = "gmod_laugh", ru = "Смех", en = "Laugh", pt = "Rir", es = "Reír", act = ACT_GMOD_TAUNT_LAUGH, price = 0 },
	{ id = "gmod_muscle", ru = "Показать мускулы", en = "Muscle", pt = "Mostrar os músculos", es = "Mostrar los músculos", act = ACT_GMOD_TAUNT_MUSCLE, price = 0 },
	{ id = "gmod_zombie", ru = "Зомби", en = "Zombie", pt = "Zumbi", es = "Zombi", act = ACT_GMOD_GESTURE_TAUNT_ZOMBIE, price = 0 },
	{ id = "gmod_dance", ru = "Танец", en = "Dance", pt = "Dança", es = "Baile", act = ACT_GMOD_TAUNT_DANCE, price = 0 },
	{ id = "gmod_robot", ru = "Робот", en = "Robot", pt = "Robô", es = "Robot", act = ACT_GMOD_TAUNT_ROBOT, price = 0 },
	{ id = "gmod_agree", ru = "Согласие", en = "Agree", pt = "Concordar", es = "Asentir", act = ACT_GMOD_GESTURE_AGREE, price = 0 },
	{ id = "gmod_disagree", ru = "Несогласие", en = "Disagree", pt = "Discordar", es = "Discrepar", act = ACT_GMOD_GESTURE_DISAGREE, price = 0 },
}

HS2_EMOTE_BY_ID = {}
do
	local list = {}
	for _, e in ipairs(HS2_EMOTES) do
		if e.act or e.seq then
			HS2_EMOTE_BY_ID[e.id] = e
			if not e.hidden then
				list[#list + 1] = e
				e.order = #list
			end
		end
	end
	HS2_EMOTES = list
end

HS2_EMOTE_DEFAULT_WHEEL = { "hello", "bowdeep" }

function HS2_EmoteName(e, ply)
	if not e then return "" end
	local lang = CLIENT and HS2_LangOf and HS2_LangOf(LocalPlayer()) or "ru"
	if IsValid(ply) then lang = HS2_LangOf and HS2_LangOf(ply) or lang end
	if lang == "en" then return e.en or e.id end
	if lang == "es" then return e.es or (HS2_ES_Lookup and HS2_ES_Lookup(e.en or "")) or e.en or e.id end
	if lang == "pt" then return e.pt or (HS2_PT_Lookup and HS2_PT_Lookup(e.en or "")) or e.en or e.id end
	return e.ru or e.en or e.id
end

function HS2_IsEmoting(ply)
	return IsValid(ply) and ply:GetNWString("HS2_Emote", "") ~= ""
end

function HS2_IsPairEmoting(ply)
	local e = HS2_EMOTE_BY_ID[ply:GetNWString("HS2_Emote", "")]
	return e and e.pairPhase ~= nil or false
end

local function PairPose(ply, e)
	local value = ply:GetNWString("HS2_EmotePairPose", "")
	if value ~= ply.HS2_EmotePoseValue then
		local id, started, ends, yaw = string.match(value, "^(%S+) (%S+) (%S+) (%S+)$")
		ply.HS2_EmotePoseValue = value
		ply.HS2_EmotePose = id and {id = id, started = tonumber(started), ends = tonumber(ends), yaw = tonumber(yaw)} or nil
	end
	local pose = ply.HS2_EmotePose
	if pose and pose.id == e.id then return pose end
end

local function EmoteTiming(ply, e)
	if e.pairPhase then
		local pose = PairPose(ply, e)
		if pose and CurTime() >= pose.started and CurTime() < pose.ends then return pose.started, pose.ends - pose.started end
		return
	end
	local started = ply:GetNWFloat("HS2_EmoteT", 0)
	if started > 0 then return started end
end

local function PairSettling(ply)
	local e = HS2_EMOTE_BY_ID[ply:GetNWString("HS2_Emote", "")]
	if not e or e.pairPhase ~= "guest" then return false end
	local pose = PairPose(ply, e)
	return pose and CurTime() < pose.started + 0.05 or false
end

if CLIENT then
	function HS2_EmoteFacingYaw(ply)
		local e = HS2_EMOTE_BY_ID[ply:GetNWString("HS2_Emote", "")]
		local pose = e and e.pairPhase and PairPose(ply, e)
		if pose then return pose.yaw end
		if HS2_CamLockActive and HS2_CamLockActive(ply) then return ply:EyeAngles().y end
		local velocity = ply:GetVelocity()
		local target = velocity:Length2D() > 10 and velocity:Angle().y or ply:EyeAngles().y
		if ply.HS2_EmFacingFrame == FrameNumber() then return ply.HS2_EmFacingYaw end
		local dt = math.Clamp(FrameTime(), 0, 0.05)
		local yaw = ply.HS2_EmFacingYaw or target
		ply.HS2_EmFacingYaw = math.NormalizeAngle(yaw + math.AngleDifference(target, yaw) * (1 - math.exp(-12 * dt)))
		ply.HS2_EmFacingFrame = FrameNumber()
		return ply.HS2_EmFacingYaw
	end
end

function HS2_EmoteMoveBlocked(ply)
	if not HS2_IsEmoting(ply) or not ply:Alive() then return true end
	if HS2_IsStunned and HS2_IsStunned(ply) then return true end
	if ply:GetNWFloat("HS2_RootUntil", 0) > CurTime() then return true end
	if (HS2.RoundLockUntil or 0) > CurTime() or GetGlobalFloat("HS2_LockUntil", 0) > CurTime() then return true end
	if (ply.HS2_PillShoveUntil or 0) > CurTime() then return true end
	if ply:InVehicle() or ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() >= 2 or (not ply:OnGround() and not PairSettling(ply)) then return true end
	local pill = HS2.GetPillEnt and HS2.GetPillEnt(ply) or ply.pk_pill_ent
	if IsValid(pill) then return true end
	if HS2_CanClimb and HS2_CanClimb(ply) then return true end
	if ply:GetNW2Bool("HK.Shape", false) or IsValid(ply:GetNW2Entity("HK.ActionWeapon")) then return true end
	if HalloweenKnifeAction and HalloweenKnifeAction(ply) then return true end
	return false
end

local function EmoteSeq(ply, e)
	if e.seq then return ply:LookupSequence(e.seq) end
	return ply:SelectWeightedSequence(e.act)
end

-- поза (seq): своя основная анимация; жесты (act) играются в слоте поверх стойки
hook.Add("CalcMainActivity", "HS2_EmoteSeq", function(ply)
	local id = ply:GetNWString("HS2_Emote", "")
	if id == "" or not ply:Alive() then return end
	local e = HS2_EMOTE_BY_ID[id]
	if not e or not e.seq then return end
	if e.pairPhase and not EmoteTiming(ply, e) then return end
	local s = ply:LookupSequence(e.seq)
	if s < 0 then return end
	return ACT_MP_STAND_IDLE, s
end)

-- Общий расчёт кадра для нативной анимации и скрытого AM4-аниматора.
-- loopStart/loopEnd — секунды исходной последовательности, не длина музыки.
local function HS2_EmoteCycleAt(e, elapsed, len)
	elapsed = math.max(0, elapsed)
	if e.wait then return math.min(e.waitCycle or 0.98, elapsed / len) end
	if not e.loop then return math.min(elapsed / len, 0.999) end
	-- Original ActMod timing: first reset after Time1 (or sequence length),
	-- subsequent resets after Time2, jumping to the normalized Cycle.
	-- Explicit manual loopStart/loopEnd take precedence.
	if e.loopStart == nil and e.loopEnd == nil and (e.loopCycle or e.loopFirstTime or e.loopRepeatTime) then
		local cycle = math.Clamp(tonumber(e.loopCycle) or 0, 0, 0.999)
		local firstTime = math.max(0.001, tonumber(e.loopFirstTime) or len)
		local repeatTime = math.max(0.001, tonumber(e.loopRepeatTime) or firstTime)
		if elapsed < firstTime then return math.min(elapsed / firstTime, 0.999) end
		return math.min(cycle + (1 - cycle) * ((elapsed - firstTime) % repeatTime) / repeatTime, 0.999)
	end
	local first = tonumber(e.loopStart) or 0
	local last = tonumber(e.loopEnd) or len
	-- Некорректный диапазон: сохраняем обычное зацикливание.
	if first < 0 or first >= len or last <= first or last > len then
		return (elapsed / len) % 1
	end
	if elapsed >= last then
		elapsed = first + (elapsed - last) % (last - first)
	end
	return elapsed / len
end

-- AM4: ведём кадр сами по времени старта (loop — по кругу, иначе держим последний кадр)
hook.Add("UpdateAnimation", "HS2_EmoteCycle", function(ply)
	local id = ply:GetNWString("HS2_Emote", "")
	if id == "" or not ply:Alive() then return end
	local e = HS2_EMOTE_BY_ID[id]
	if not e or not e.am4 then return end
	local s = ply:LookupSequence(e.seq)
	if s < 0 then return end
	local startedAt, duration = EmoteTiming(ply, e)
	if not startedAt then return end
	local len = math.max(0.1, (not e.wait and duration) or ply:SequenceDuration(s))
	local elapsed = math.max(0, CurTime() - startedAt)
	ply:SetCycle(HS2_EmoteCycleAt(e, elapsed, len))
end)

if SERVER then
	util.AddNetworkString("HS2_EmotePlay")
	util.AddNetworkString("HS2_EmoteJoin")
	util.AddNetworkString("HS2_EmoteSlot")
	util.AddNetworkString("HS2_CamLockNative")

	local function CV(n, d) return HS2_CVN(n, d) end

	local NATIVE_SHIFTLOCK_FORMS = { PIll_bon_ds = true, PIll_bon_ds_withered = true, PIll_redrawnBendy_ah = true }
	net.Receive("HS2_CamLockNative", function(_, ply)
		if not IsValid(ply) or not ply:Alive() or ply:IsBot() or (ply.HS2_CamLockNativeNext or 0) > CurTime() then return end
		local pill = HS2_PillOf and HS2_PillOf(ply) or nil
		if not IsValid(pill) or not NATIVE_SHIFTLOCK_FORMS[pill:GetPillForm()] then return end
		ply.HS2_CamLockNativeNext = CurTime() + 0.15
		pill:SetNWBool("Shiftlock", not pill:GetNWBool("Shiftlock", false))
	end)

	local function Say(ply, text)
		net.Start("HS2_ShopResult")
		net.WriteBool(false)
		net.WriteString(text)
		net.Send(ply)
	end

	function HS2.EmoteOwned(p, id)
		if not HS2_EMOTE_BY_ID[id] then return false end
		if HS2_ItemPrice(id) <= 0 then return true end
		return istable(p.emotes) and p.emotes[id] == true
	end

	-- слот колеса (1..8) -> id или "" (купленность перепроверяется: цену могли поднять — купленное остаётся)
	function HS2.WheelSlot(p, i)
		local id = istable(p.wheel) and p.wheel[i] or nil
		if not isstring(id) or id == "" then return "" end
		if not HS2_EMOTE_BY_ID[id] or HS2_EMOTE_BY_ID[id].hidden or not HS2.EmoteOwned(p, id) then return "" end
		return id
	end

	-- выживший в погоне: какой-то киллер «держит» его (или киллер в радиусе r4, если музыка погони выключена)
	local function SurvInChase(s)
		for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
			if istable(k.HS2_ChaseOnK) and k.HS2_ChaseOnK[s] then return true end
		end
		if CV("hs2_chase_enabled", 1) ~= 0 then return false end
		local r4 = CV("hs2_chase_radius4", 600)
		local zMax = CV("hs2_chase_z", 200)
		local pos = s:GetPos()
		for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
			if k:Alive() then
				local d = k:GetPos() - pos
				if math.abs(d.z) <= zMax and d.x * d.x + d.y * d.y <= r4 * r4 then return true end
			end
		end
		return false
	end

	-- можно ли сейчас танцевать: nil или ключ причины
	function HS2.EmoteBlock(ply)
		if CV("hs2_emotes_enabled", 1) == 0 then return "off" end
		if not ply:Alive() or ply:Team() == TEAM_SPECTATOR then return "dead" end
		if IsValid(HS2.GetPillEnt(ply)) then return "killer" end
		if ply:InVehicle() or ply:GetMoveType() == MOVETYPE_NOCLIP then return "move" end
		if HS2_IsStunned and HS2_IsStunned(ply) then return "move" end
		if ply:GetNWFloat("HS2_RootUntil", 0) > CurTime() or (not ply:OnGround() and not PairSettling(ply)) then return "move" end
		if ply:GetNW2Bool("HK.Shape", false) or IsValid(ply:GetNW2Entity("HK.ActionWeapon")) then return "move" end
		if HalloweenKnifeAction and HalloweenKnifeAction(ply) then return "move" end

		if HS2.GetState() == HS2.State.ACTIVE then
			if CV("hs2_emote_round", 1) == 0
				or (ply:Team() ~= TEAM_HS_SURVIVOR and ply:Team() ~= TEAM_HS_KILLER) then return "round" end
			if ply:Team() == TEAM_HS_SURVIVOR and CV("hs2_emote_chase_block", 1) ~= 0 and SurvInChase(ply) then return "chase" end
		elseif CV("hs2_emote_lobby", 1) == 0 then
			return "lobby"
		end

		return nil
	end

	local BLOCK_TXT = {
		off = { "Эмоции выключены на сервере", "Emotes are disabled on the server" },
		dead = { "Эмоции — только живым", "Emotes are for the living only" },
		killer = { "Эмоции недоступны в форме пилла", "Emotes are unavailable in pill form" },
		move = { "Сейчас нельзя", "Not right now" },
		round = { "В раунде эмоции выключены", "Emotes are off during the round" },
		chase = { "Нельзя танцевать в погоне!", "No dancing during a chase!" },
		lobby = { "В лобби эмоции выключены", "Emotes are off in the lobby" },
		air = { "Встань на землю", "Stand on the ground" },
	}

	local EMOTE_SESSIONS = {}
	local function LeaveEmoteSession(ply)
		local id = ply:GetNWString("HS2_Emote", "")
		local session = EMOTE_SESSIONS[id]
		if not session then return end
		session.members[ply] = nil
		if not next(session.members) then EMOTE_SESSIONS[id] = nil end
	end

	local function ClearEmote(ply)
		LeaveEmoteSession(ply)
		ply.HS2_EmoteWaiting, ply.HS2_EmoteWaitPos, ply.HS2_EmotePair, ply.HS2_EmoteEnd = nil, nil, nil, nil
		ply:SetNWString("HS2_Emote", "")
		ply:SetNWString("HS2_EmotePairPose", "")
		ply:SetNWFloat("HS2_EmoteT", 0)
	end

	function HS2.EmoteStop(ply)
		if not IsValid(ply) then return end
		local pair = ply.HS2_EmotePair
		if not pair and not HS2_IsEmoting(ply) then return end
		if pair then
			local partner = pair.host == ply and pair.guest or pair.host
			if IsValid(partner) and partner.HS2_EmotePair == pair then ClearEmote(partner) end
		end
		ClearEmote(ply)
	end

	local function ClipLength(ply, e)
		local sequence = EmoteSeq(ply, e)
		if sequence and sequence >= 0 then return math.max(0.1, ply:SequenceDuration(sequence)) end
		-- AM4 sequences may be mounted only on clients. The catalogue supplies their fallback durations.
		if e.am4 then return e.dur end
	end

	local function Publish(ply, e, started, ends, yaw)
		ply.HS2_EmoteEnd = ends
		ply.HS2_EmoteTeam = ply:Team()
		ply.HS2_EmoteState = HS2.GetState()
		if e.pairPhase then
			ply:SetNWString("HS2_EmotePairPose", string.format("%s %.6f %.6f %.3f", e.id, started, ends, yaw))
		end
		ply:SetNWFloat("HS2_EmoteT", started)
		ply:SetNWString("HS2_Emote", e.id)
	end

	local function Start(ply, e)
		local one = ClipLength(ply, e)
		if not one then return false end

		HS2.EmoteStop(ply)
		local now = CurTime()
		local maxT = CV("hs2_emote_max_time", 30)
		local len = e.loop and (maxT > 0 and maxT or 1e9) or math.max(0.5, one)
		if maxT > 0 then len = math.min(len, maxT) end
		local session = EMOTE_SESSIONS[e.id]
		if not session or session.endAt <= now or session.state ~= HS2.GetState() then
			session = {startedAt = now, endAt = now + len, state = HS2.GetState(), members = {}}
			EMOTE_SESSIONS[e.id] = session
		end
		Publish(ply, e, session.startedAt, session.endAt)
		session.members[ply] = true
		return true
	end

	local function PairReady(ply)
		return IsValid(ply) and ply:IsPlayer() and not ply.HS2_EmotePair and ply:GetObserverMode() == OBS_MODE_NONE
			and ply:GetMoveType() == MOVETYPE_WALK and ply:WaterLevel() < 2 and not ply:Crouching()
			and not HS2.EmoteBlock(ply)
			and (HS2.RoundLockUntil or 0) <= CurTime() and GetGlobalFloat("HS2_LockUntil", 0) <= CurTime()
			and ply:GetVelocity():Length2DSqr() <= 24 * 24
	end

	local function PairCandidate(guest, host, e)
		if guest == host or not PairReady(host) or host.HS2_EmoteWaiting ~= e.id
			or host:GetNWString("HS2_Emote", "") ~= e.pair.wait or (host.HS2_EmoteEnd or 0) <= CurTime()
			or host:Team() ~= guest:Team() or host:Team() ~= host.HS2_EmoteTeam or HS2.GetState() ~= host.HS2_EmoteState then return end
		local delta = host:GetPos() - guest:GetPos()
		local distance = delta:LengthSqr()
		if distance > PAIR_RANGE * PAIR_RANGE or math.abs(delta.z) > PAIR_HEIGHT then return end
		local trace = util.TraceLine({start = guest:EyePos(), endpos = host:EyePos(), filter = {guest, host}, mask = MASK_SOLID})
		if not trace.Hit then return distance end
	end

	local function PairSpot(guest, host, spacing)
		local hostPos = host:GetPos()
		local direction = guest:GetPos() - hostPos
		direction.z = 0
		if direction:Length2DSqr() < 1 then return end
		local yaw = direction:Angle().y
		local target = hostPos + direction:GetNormalized() * spacing
		local down = util.TraceLine({start = target + Vector(0, 0, PAIR_HEIGHT), endpos = target - Vector(0, 0, PAIR_HEIGHT),
			filter = {host, guest}, mask = MASK_PLAYERSOLID})
		if not down.Hit or down.StartSolid or down.HitNormal.z < 0.7 then return end
		target = down.HitPos
		local mins, maxs = guest:GetHull()
		local lift = Vector(0, 0, 1)
		local trace = util.TraceHull({start = guest:GetPos() + lift, endpos = target + lift, mins = mins, maxs = maxs,
			filter = guest, mask = MASK_PLAYERSOLID, collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT})
		if trace.Hit or trace.StartSolid or trace.AllSolid then return end
		return target, yaw
	end

	local function TryJoinPair(guest, e, host)
		if not PairReady(guest) or not PairCandidate(guest, host, e) then return false end
		local first, second = HS2_EMOTE_BY_ID[e.pair.host], HS2_EMOTE_BY_ID[e.pair.guest]
		if not first or not second then return false end
		local firstLength, secondLength = ClipLength(host, first), ClipLength(guest, second)
		if not firstLength or not secondLength then return false end
		local target, yaw = PairSpot(guest, host, e.pair.spacing)
		if not target then return false end

		HS2.EmoteStop(guest)
		HS2.EmoteStop(host)
		local start = CurTime() + 0.18
		local length = math.max(0.5, firstLength, secondLength)
		local maxT = CV("hs2_emote_max_time", 30)
		if maxT > 0 then length = math.min(length, maxT) end
		local pair = {host = host, guest = guest, hostPos = host:GetPos(), guestPos = target}
		host.HS2_EmotePair, guest.HS2_EmotePair = pair, pair
		guest:SetPos(target)
		Publish(host, first, start, start + length, yaw)
		Publish(guest, second, start, start + length, math.NormalizeAngle(yaw + 180))
		return true
	end

	local function StartPairWait(ply, e)
		local wait = HS2_EMOTE_BY_ID[e.pair.wait]
		if not wait or not ClipLength(ply, wait) then return false end
		HS2.EmoteStop(ply)
		ply.HS2_EmoteWaiting = e.id
		ply.HS2_EmoteWaitPos = ply:GetPos()
		local now = CurTime()
		Publish(ply, wait, now, now + 15, ply:EyeAngles().y)
		return true
	end

	local function RequestAllowed(ply)
		if not IsValid(ply) or (ply.HS2_EmoteNet or 0) > CurTime() then return false end
		ply.HS2_EmoteNet = CurTime() + 0.25
		return true
	end

	net.Receive("HS2_EmoteJoin", function(_, ply)
		if not RequestAllowed(ply) then return end
		local host = net.ReadEntity()
		if not IsValid(host) or not host:IsPlayer() then return end
		local e = HS2_EMOTE_BY_ID[host.HS2_EmoteWaiting or ""]
		if not e or not e.pair or not TryJoinPair(ply, e, host) then
			Say(ply, HS2_TR(ply, "Не удалось присоединиться к эмоции", "Couldn't join the emote"))
		end
	end)

	net.Receive("HS2_EmotePlay", function(len, ply)
		if len > 256 or not RequestAllowed(ply) then return end
		local id = net.ReadString()
		if id == "" then HS2.EmoteStop(ply) return end

		local e = HS2_EMOTE_BY_ID[id]
		if not e or e.hidden then return end
		if not HS2.EmoteOwned(HS2.GetProfile(ply), id) then Say(ply, HS2_TR(ply, "Эмоция не куплена", "Emote not owned")) return end

		local why = HS2.EmoteBlock(ply)
		if why then local bt = BLOCK_TXT[why] or BLOCK_TXT.move Say(ply, HS2_TR(ply, bt[1], bt[2])) return end

		if e.pair then
			if not PairReady(ply) then Say(ply, HS2_TR(ply, "Остановись, чтобы начать парную эмоцию", "Stand still to start a paired emote")) return end
			if ply.HS2_EmoteWaiting == id then return end
			local candidates = {}
			for _, other in ipairs(player.GetAll()) do
				local dist = PairCandidate(ply, other, e)
				if dist then candidates[#candidates + 1] = {player = other, distance = dist} end
			end
			table.sort(candidates, function(a, b) return a.distance < b.distance end)
			for _, candidate in ipairs(candidates) do
				if TryJoinPair(ply, e, candidate.player) then return end
			end
			if #candidates > 0 then
				Say(ply, HS2_TR(ply, "Нужно свободное место рядом с игроком", "Find a clear spot near the player"))
				return
			end
			if StartPairWait(ply, e) then return end
		elseif Start(ply, e) then return end
		Say(ply, HS2_TR(ply, "Эта модель не умеет такую эмоцию", "This model can't do that emote"))
	end)

	-- слот колеса: ставим купленную эмоцию (или "" = очистить); дубль из других слотов убираем
	HS2.NetReceive("HS2_EmoteSlot", 4, 8, function(len, ply)
		local slot = net.ReadUInt(4)
		local id = net.ReadString()
		if slot < 1 or slot > HS2_EMOTE_SLOTS then return end

		local p = HS2.GetProfile(ply)
		p.wheel = istable(p.wheel) and p.wheel or {}
		local oldWheel = table.Copy(p.wheel)

		if id ~= "" then
			if not HS2_EMOTE_BY_ID[id] or HS2_EMOTE_BY_ID[id].hidden or not HS2.EmoteOwned(p, id) then return end
			for i = 1, HS2_EMOTE_SLOTS do
				if p.wheel[i] == id then p.wheel[i] = "" end
			end
		end

		p.wheel[slot] = id
		if not HS2.SaveProfile(ply) then
			p.wheel = oldWheel
			net.Start("HS2_ShopResult")
			net.WriteBool(false)
			net.WriteString(HS2_T(ply, "profile_save_failed"))
			net.Send(ply)
			return
		end
		if HS2.SendCharMenu then HS2.SendCharMenu(ply) end
	end)

	local pairCancelKeys = {
		[IN_FORWARD] = true, [IN_BACK] = true, [IN_MOVELEFT] = true, [IN_MOVERIGHT] = true,
		[IN_ATTACK] = true, [IN_ATTACK2] = true, [IN_RELOAD] = true, [IN_USE] = true,
	}
	hook.Add("KeyPress", "HS2_EmoteCancel", function(ply, key)
		if HS2_IsEmoting(ply) and (key == IN_JUMP or key == IN_DUCK or (pairCancelKeys[key] and HS2_IsPairEmoting(ply))) then
			HS2.EmoteStop(ply)
		end
	end)

	hook.Add("EntityTakeDamage", "HS2_EmoteCancel", function(ent, dmg)
		if ent:IsPlayer() and CV("hs2_emote_damage_cancel", 1) ~= 0 then HS2.EmoteStop(ent) end
	end)

	hook.Add("PlayerDeath", "HS2_EmoteCancel", HS2.EmoteStop)
	hook.Add("PlayerSpawn", "HS2_EmoteCancel", HS2.EmoteStop)
	hook.Add("PlayerDisconnected", "HS2_EmoteCancel", HS2.EmoteStop)
	hook.Add("OnPlayerChangedTeam", "HS2_EmoteCancel", HS2.EmoteStop)
	hook.Add("PlayerSwitchWeapon", "HS2_EmoteCancel", function(ply)
		if HS2_IsPairEmoting(ply) then HS2.EmoteStop(ply) end
	end)

	timer.Create("HS2_EmoteTick", 0.2, 0, function()
		local now = CurTime()
		for _, ply in ipairs(player.GetAll()) do
			if HS2_IsEmoting(ply) then
				local pair = ply.HS2_EmotePair
				local anchor = ply.HS2_EmoteWaitPos
				local lost = false
				if pair then
					local partner = pair.host == ply and pair.guest or pair.host
					anchor = pair.host == ply and pair.hostPos or pair.guestPos
					lost = not IsValid(partner) or partner.HS2_EmotePair ~= pair
				end
				if lost or (anchor and (ply:GetPos():DistToSqr(anchor) > 12 * 12 or HS2_EmoteMoveBlocked(ply)))
					or (ply.HS2_EmoteEnd or 0) <= now or ply:Team() ~= ply.HS2_EmoteTeam
					or HS2.GetState() ~= ply.HS2_EmoteState or HS2.EmoteBlock(ply) then
					HS2.EmoteStop(ply)
				end
			end
		end
	end)
end

if not CLIENT then return end

local function L(ru, en, pt)
	if pt then return HS2_TR(ru, en, pt) end
	return HS2_TR(ru, en)
end

local cvMusic = CreateClientConVar("hs2_cl_emote_music", "1", true, false, "Emote music (AM4 emotes)")

--[[ музыка эмоции: ОДИН управляемый канал на игрока (sound.PlayFile), а не EmitSound.
     Почему так: EmitSound с mp3 нельзя гарантированно остановить и перезапустить —
     старый экземпляр продолжал звучать, новый накладывался сверху, отсюда «писк»,
     громкость и звук, который не заканчивался после отмены эмоции.
     Длины треков — из hs2_emote_sndlen.lua (посчитаны по самим файлам, а не по длине жеста).
     Чужие эмоции играются 2D-каналом с затуханием по расстоянию (все mp3 стерео,
     а 3D в GMod требует моно). ]]--
local LEN = HS2_EMOTE_SND_LEN or {}

local function EmVolume()
	return math.Clamp(GetConVarNumber("hs2_vol_master") * GetConVarNumber("hs2_vol_emotes"), 0, 1)
end

local Preview = {}
HS2.EmotePreview = Preview
local audition

function Preview.Active(owner, e)
	return audition and audition.owner == owner and audition.emote == e or false
end

function Preview.Stop(owner)
	local current = audition
	if not current or (owner and current.owner ~= owner) then return end
	audition = nil
	if IsValid(current.channel) then current.channel:Stop() end
end

local function PreviewNext(current)
	if audition ~= current then return end
	current.index = current.index + 1
	local path = current.tracks[current.index]
	if not path then Preview.Stop(current.owner) return end
	current.channel = nil
	sound.PlayFile("sound/" .. path, "noplay", function(channel)
		if audition ~= current or not IsValid(current.owner) or not current.owner:IsVisible() or gui.IsGameUIVisible() then
			if IsValid(channel) then channel:Stop() end
			if audition == current then Preview.Stop(current.owner) end
			return
		end
		if not IsValid(channel) then PreviewNext(current) return end
		current.channel = channel
		current.volume = EmVolume() * 0.55
		channel:SetVolume(current.volume)
		channel:Play()
	end)
end

function Preview.Toggle(owner, e)
	local wasPlaying = Preview.Active(owner, e)
	Preview.Stop()
	if wasPlaying or not (e and (e.snd or e.snd0)) or not IsValid(owner) then return end
	local tracks = {}
	for _, path in ipairs({e.snd0 or e.snd, e.snd0 and e.snd}) do
		if path and path ~= tracks[1] and HS2.Content.FileStatus("sound/" .. path) == "present" then
			tracks[#tracks + 1] = path
		end
	end
	if #tracks == 0 then return end
	audition = {owner = owner, emote = e, tracks = tracks, index = 0}
	PreviewNext(audition)
end

hook.Add("Think", "HS2_EmoteAudioPreview", function()
	local current = audition
	if not current then return end
	if not IsValid(current.owner) or not current.owner:IsVisible() or gui.IsGameUIVisible() then
		Preview.Stop()
		return
	end
	local channel = current.channel
	if not channel then return end
	if not IsValid(channel) or channel:GetState() == GMOD_CHANNEL_STOPPED then
		if IsValid(channel) then channel:Stop() end
		PreviewNext(current)
		return
	end
	local volume = EmVolume() * 0.55
	if volume ~= current.volume then current.volume = volume channel:SetVolume(volume) end
end)

hook.Add("ShutDown", "HS2_EmoteAudioPreview", function() Preview.Stop() end)

local function SndLen(path)
	local rec = LEN[path]
	if rec and rec[1] and rec[1] > 0 then return rec[1] end
	local d = SoundDuration(path)
	if d and d > 0 then return d end
	return nil
end

-- ActMod: Start and StartExtra are independent channels; Repeat restarts only main.
local function ActMusicClear(p)
	local slots = p.HS2_ActMusic
	p.HS2_ActMusic = nil
	if not slots then return end
	for _, st in pairs(slots) do
		if st.ch and st.ch:IsValid() then st.ch:Stop() end
	end
end

local function ActMusicSlot(p, slot, path, at, now, vol)
	local slots = p.HS2_ActMusic or {}
	p.HS2_ActMusic = slots
	local old = slots[slot]
	if not path then return end
	if old and old.at == at and old.path == path then
		old.vol = vol
		if old.ch and old.ch:IsValid() then old.ch:SetVolume(vol) end
		return
	end
	if old and old.ch and old.ch:IsValid() then old.ch:Stop() end
	local st = {at = at, path = path, vol = vol}
	slots[slot] = st
	local len = SndLen(path)
	if len and now - at >= len then return end
	-- Open once per scheduled event. Seek using callback time, not request time.
	sound.PlayFile("sound/" .. path, "noplay noblock", function(ch)
		if not ch or not ch:IsValid() then return end
		if not IsValid(p) or p.HS2_ActMusic ~= slots or slots[slot] ~= st then
			ch:Stop() return
		end
		local offset = math.max(0, CurTime() - at)
		local actual = ch.GetLength and ch:GetLength() or len
		if actual and actual > 0 and offset >= actual then ch:Stop() return end
		if ch.SetTime then pcall(ch.SetTime, ch, offset) end
		ch:SetVolume(st.vol)
		ch:Play()
		st.ch = ch
	end)
end

local function ActMusicTick(p, e, now, startedAt, vol)
	local elapsed = now - startedAt
	local first = e.actSoundFirst
	local period = math.max(0.01, e.actSoundRepeat or first)
	local startDelay = e.actSoundStartDelay or 0
	local extraDelay = e.actSoundExtraDelay or 0
	local repeatDelay = e.actSoundRepeatDelay or 0
	if e.snd0 and elapsed >= startDelay then
		ActMusicSlot(p, "intro", e.snd0, startedAt + startDelay, now, vol)
	end
	local at = e.snd0 and extraDelay or startDelay
	if elapsed >= first + repeatDelay then
		at = first + repeatDelay + math.floor((elapsed - first - repeatDelay) / period) * period
	end
	if elapsed >= at then ActMusicSlot(p, "main", e.snd, startedAt + at, now, vol) end
end

local function MusicStop(p, fade)
	ActMusicClear(p)
	p.HS2_EmGen = (p.HS2_EmGen or 0) + 1 -- инвалидируем незавершённые PlayFile-колбэки
	local ch = p.HS2_EmChan
	local pre = p.HS2_EmPreChan
	p.HS2_EmChan, p.HS2_EmPath, p.HS2_EmEnd, p.HS2_EmVol = nil, nil, nil, nil
	p.HS2_EmPreChan, p.HS2_EmPrePath, p.HS2_EmPrePending = nil, nil, nil
	p.HS2_EmPlayed, p.HS2_EmRetry, p.HS2_EmLoop = nil, 0, nil
	if ch and ch.IsValid and ch:IsValid() then
		if fade then ch:SetVolume(0) end
		ch:Stop()
	end
	if pre and pre.IsValid and pre:IsValid() then pre:Stop() end
	-- добить хвосты старых версий (EmitSound), если они ещё висят
	if p.HS2_EmSnd then p:StopSound(p.HS2_EmSnd) end
	p.HS2_EmSnd, p.HS2_EmSndNext = nil, nil
end

local function ClearPreload(p)
	local pre = p.HS2_EmPreChan
	p.HS2_EmPreChan, p.HS2_EmPrePath, p.HS2_EmPrePending = nil, nil, nil
	if pre and pre.IsValid and pre:IsValid() then pre:Stop() end
end

local function PreloadMusic(p, path, vol, loop)
	if not path then return end
	if p.HS2_EmPrePath == path and (p.HS2_EmPrePending or (p.HS2_EmPreChan and p.HS2_EmPreChan:IsValid())) then return end
	ClearPreload(p)
	local gen = p.HS2_EmGen or 0
	p.HS2_EmPrePath, p.HS2_EmPrePending = path, true
	sound.PlayFile("sound/" .. path, "noplay noblock", function(ch)
		if not ch or not ch.IsValid or not ch:IsValid() then
			if p.HS2_EmPrePath == path then p.HS2_EmPrePending = false end
			return
		end
		if not IsValid(p) or (p.HS2_EmGen or 0) ~= gen or p.HS2_EmPrePath ~= path
			or p:GetNWString("HS2_Emote", "") == "" then
			ch:Stop()
			return
		end
		ch:SetVolume(0)
		if loop and ch.EnableLooping then pcall(ch.EnableLooping, ch, true) end
		p.HS2_EmPreChan, p.HS2_EmPrePending = ch, false
	end)
end

local function PromotePreload(p, path, vol, loop, offset, trackStart, length)
	local ch = p.HS2_EmPreChan
	if p.HS2_EmPrePath ~= path or not ch or not ch.IsValid or not ch:IsValid() then return false end
	local prev = p.HS2_EmChan
	p.HS2_EmPreChan, p.HS2_EmPrePath, p.HS2_EmPrePending = nil, nil, nil
	if prev and prev.IsValid and prev:IsValid() then prev:SetVolume(0) prev:Stop() end
	if ch.SetTime then pcall(ch.SetTime, ch, offset or 0) end
	ch:SetVolume(vol)
	if loop and ch.EnableLooping then pcall(ch.EnableLooping, ch, true) end
	ch:Play()
	p.HS2_EmChan, p.HS2_EmPath, p.HS2_EmLoop = ch, path, loop or false
	p.HS2_EmEnd = loop and 1e9 or (trackStart or CurTime()) + length
	p.HS2_EmRetry = 0
	return true
end

local function StartMusic(p, path, vol, loop, offset, trackStart)
	local prev = p.HS2_EmChan
	if prev and prev.IsValid and prev:IsValid() then prev:SetVolume(0) prev:Stop() end
	ClearPreload(p)
	local gen = (p.HS2_EmGen or 0) + 1
	local length = SndLen(path) or 8
	local seek = math.Clamp(offset or 0, 0, math.max(0, length - 0.01))
	p.HS2_EmGen = gen
	p.HS2_EmChan, p.HS2_EmPath, p.HS2_EmVol, p.HS2_EmLoop = nil, path, vol, loop or false
	-- End ставим ДО PlayFile: файл открывается асинхронно, и без этого следующий кадр
	-- снова позвал бы StartMusic, плодя каналы
	p.HS2_EmEnd = loop and 1e9 or (trackStart or CurTime()) + length
	p.HS2_EmPending = true
	-- sound.PlayFile ищет от корня GMod, поэтому нужен префикс sound/
	sound.PlayFile("sound/" .. path, "noplay noblock", function(ch)
		if not ch or not ch.IsValid or not ch:IsValid() then
			p.HS2_EmRetry = (p.HS2_EmRetry or 0) + 1
			return
		end
		-- пока файл открывался, эмоцию могли отменить или сменить: канал не оставляем висеть
		if not IsValid(p) or (p.HS2_EmGen or 0) ~= gen or p.HS2_EmPath ~= path
			or p:GetNWString("HS2_Emote", "") == "" then
			ch:Stop()
			return
		end
		if not loop and (trackStart or CurTime()) + length <= CurTime() then
			ch:Stop()
			p.HS2_EmChan, p.HS2_EmPending = nil, nil
			return
		end
		if ch.SetTime then pcall(ch.SetTime, ch, seek) end
		ch:SetVolume(p.HS2_EmVol or vol)
		if loop and ch.EnableLooping then pcall(ch.EnableLooping, ch, true) end -- BASS лупит без щелчка на стыке
		ch:Play()
		p.HS2_EmChan = ch
		p.HS2_EmPending = false
		p.HS2_EmEnd = loop and 1e9 or (trackStart or CurTime()) + length
	end)
end

local function MusicTick(p, e, now)
	if p.HS2_EmSndNext == false then return end
	if not cvMusic:GetBool() or HS2_CVN("hs2_emote_music", 1) == 0 then
		MusicStop(p)
		p.HS2_EmSndNext = false
		return
	end

	local me = LocalPlayer()
	local mine = (p == me)
	if (p.HS2_EmRetry or 0) > 6 then return end -- файл не грузится: не спамим попытками

	local vol = (mine and 0.55 or 0.48) * EmVolume()
	if not mine then
		local dist = me:GetPos():Distance(p:GetPos())
		vol = vol * math.pow(math.Clamp(1 - dist / 1100, 0, 1), 1.5)
	end
	p.HS2_EmVol = vol

	local ch = p.HS2_EmChan
	if ch and ch.IsValid and ch:IsValid() and ch:GetState() ~= GMOD_CHANNEL_STOPPED then
		ch:SetVolume(vol)
	end
	if vol <= 0.002 then
		if p.HS2_ActMusic then
			for _, st in pairs(p.HS2_ActMusic) do
				st.vol = 0
				if st.ch and st.ch:IsValid() then st.ch:SetVolume(0) end
			end
		end
		return
	end

	local startedAt = EmoteTiming(p, e)
	if not startedAt then return end
	local elapsed = math.max(0, now - startedAt)
	if e.loop and e.actSoundFirst then
		ActMusicTick(p, e, now, startedAt, vol)
		return
	end
	local introLen = e.snd0 and SndLen(e.snd0) or 0
	local want, loop, offset, trackStart
	if introLen > 0 and elapsed < introLen then
		want, offset, trackStart = e.snd0, elapsed, startedAt
	elseif e.snd then
		local trackLen = SndLen(e.snd) or 8
		local trackElapsed = math.max(0, elapsed - introLen)
		if e.loop then
			want, loop, offset = e.snd, true, trackElapsed % trackLen
		elseif trackElapsed < trackLen then
			want, offset, trackStart = e.snd, trackElapsed, startedAt + introLen
		end
	end
	if not want then return end

	-- трек ещё играет — не трогаем (никаких рестартов посреди слова)
	if p.HS2_EmPath == want and (p.HS2_EmEnd or 0) > now then
		if want == e.snd0 and e.snd then PreloadMusic(p, e.snd, vol, e.loop) end
		return
	end
	-- луп отдан BASS: не перезапускаем, пока канал жив
	if loop and p.HS2_EmLoop and p.HS2_EmPath == want then return end
	if PromotePreload(p, want, vol, loop, offset, trackStart, SndLen(want) or 8) then return end

	StartMusic(p, want, vol, loop, offset, trackStart)
	if want == e.snd0 and e.snd then PreloadMusic(p, e.snd, vol, e.loop) end
end

--[[ АНИМАЦИЯ ЖЕСТОВ НА ВСЕХ КЛИЕНТАХ: старт по смене NW, повтор для loop ]]
hook.Add("Think", "HS2_EmoteAnim", function()
	local now = CurTime()
	for _, p in ipairs(player.GetAll()) do
		local id = p:GetNWString("HS2_Emote", "")
		local e = p:Alive() and HS2_EMOTE_BY_ID[id]
		local startedAt = e and EmoteTiming(p, e)
		local key = startedAt and (id .. ":" .. startedAt) or nil

		-- ключ МУЗЫКИ — отдельное поле: HS2_EmKey принадлежит отрисовке аниматора
		-- (там ключ с моделью: "id:t:model"), и раньше эти два владельца затирали друга,
		-- из-за чего музыка считала эмоцию сменившейся ~раз в секунду и перезапускала трек.
		if key ~= p.HS2_EmSKey then
			if p.HS2_EmGest then p:AnimResetGestureSlot(GESTURE_SLOT_VCD) end
			MusicStop(p)
			p.HS2_EmSKey, p.HS2_EmNext, p.HS2_EmGest = key, nil, nil
		end

		if key and e.am4 and (e.snd or e.snd0) then MusicTick(p, e, now) end
		if key and e.act and (p.HS2_EmNext == nil or (e.loop and now >= p.HS2_EmNext)) then
			p:AnimRestartGesture(GESTURE_SLOT_VCD, e.act, true)
			local s = p:SelectWeightedSequence(e.act)
			p.HS2_EmNext = now + math.max(0.5, (s and s >= 0) and p:SequenceDuration(s) or 2) - 0.05
			p.HS2_EmGest = true
		end
	end
end)

--[[ ТРЕТЬЕ ЛИЦО ]]
local cvTP = CreateClientConVar("hs2_tp_enabled", "0", true, false, "Third person (survivors/lobby)")
local cvDist = CreateClientConVar("hs2_tp_dist", "85", true, false, "Third person: camera distance", 30, 200)
local cvSide = CreateClientConVar("hs2_tp_side", "22", true, false, "Third person: shoulder offset", 0, 60)
local cvUp = CreateClientConVar("hs2_tp_up", "6", true, false, "Third person: camera height", -20, 40)
local cvSmooth = CreateClientConVar("hs2_tp_smooth", "12", true, false, "Third person: follow smoothing (0 = rigid)", 0, 30)
local cvShoulder = CreateClientConVar("hs2_tp_shoulder", "1", true, false, "Third person: 1 = right shoulder, -1 = left")
local cvPillShoulder = CreateClientConVar("hs2_tp_pill_side", "1", true, false, "Shoulder offset for pill third person")

local TP = { frac = 1, dist = nil, side = nil, pivot = nil, active = false }
HS2_TP = TP

local CAM_LOCK = { locked = false, wasActive = false, keyDown = false }
HS2_CamLock = CAM_LOCK

function HS2_ThirdPersonActive(ply)
	if not IsValid(ply) or not ply:Alive() or ply:IsBot() or ply:InVehicle() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	local pillTP = GetConVar("pk_pill_cl_thirdperson")
	return TP.active or ply:ShouldDrawLocalPlayer() or (HS2_TP_On and HS2_TP_On())
		or (HS2_InPill and HS2_InPill() and pillTP and pillTP:GetBool()) or false
end

local NATIVE_SHIFTLOCK_FORMS = {
	PIll_bon_ds = true,
	PIll_bon_ds_withered = true,
	PIll_redrawnBendy_ah = true,
}

function HS2_NativeShiftlockPill(ply)
	local pill = HS2_PillOf and HS2_PillOf(ply) or nil
	if not IsValid(pill) or not NATIVE_SHIFTLOCK_FORMS[pill:GetPillForm()] then return nil end
	return pill
end

function HS2_CamLockActive(ply)
	if not IsValid(ply) or ply ~= LocalPlayer() then return false end
	return CAM_LOCK.locked and HS2_ThirdPersonActive(ply) and not ply:IsBot() and not HS2_NativeShiftlockPill(ply)
end

function HS2_CamLockFacingYaw(ply)
	if not HS2_CamLockActive(ply) then return nil end
	return ply:EyeAngles().y
end

local function ToggleCameraLock()
	local ply = LocalPlayer()
	if not HS2_ThirdPersonActive(ply) then CAM_LOCK.locked = false return end
	CAM_LOCK.locked = not CAM_LOCK.locked
end

hook.Add("CreateMove", "HS2_CameraLock", function(cmd)
	local ply = LocalPlayer()
	local active = HS2_ThirdPersonActive(ply)
	local native = HS2_NativeShiftlockPill(ply)
	local key = HS2_KeyFor(ply, "hs2_key_cam_lock")
	local down = key > 0 and input.IsKeyDown(key)
	if down and not CAM_LOCK.keyDown and active and not gui.IsGameUIVisible() and not gui.IsConsoleVisible()
		and not IsValid(vgui.GetKeyboardFocus()) then
		local weapon = ply:GetActiveWeapon()
		local shapeConflict = (input.IsKeyDown(KEY_LALT) or input.IsKeyDown(KEY_RALT))
			and IsValid(weapon) and weapon:GetClass() == "weapon_halloween_knife"
			and HalloweenKnifeShapeKeyCode and HalloweenKnifeShapeKeyCode() == key
		if not shapeConflict then
			if native then
				CAM_LOCK.locked = not native:GetNWBool("Shiftlock", false)
				CAM_LOCK.nativePendingUntil = RealTime() + 0.5
				net.Start("HS2_CamLockNative")
				net.SendToServer()
			else
				ToggleCameraLock()
			end
		end
	end
	CAM_LOCK.keyDown = down
	if not active then
		CAM_LOCK.locked, CAM_LOCK.wasActive = false, false
		return
	end
	if not CAM_LOCK.wasActive then CAM_LOCK.wasActive = true end
	if native then
		if RealTime() >= (CAM_LOCK.nativePendingUntil or 0) then CAM_LOCK.locked = native:GetNWBool("Shiftlock", false) end
		return
	end
	if not CAM_LOCK.locked then return end
	local view = cmd:GetViewAngles()
	ply:SetAngles(Angle(0, view.y, 0))
end)

hook.Add("PrePlayerDraw", "HS2_CamLockFacing", function(ply)
	if ply ~= LocalPlayer() or HS2_IsPairEmoting(ply) then return end
	if HS2_CamLockActive(ply) then
		ply.HS2_CamLockFacing = true
		ply:SetRenderAngles(Angle(0, HS2_CamLockFacingYaw(ply), 0))
	elseif ply.HS2_CamLockFacing then
		FindMetaTable("Entity").SetRenderAngles(ply, nil)
		ply.HS2_CamLockFacing = nil
	end
end)

hook.Add("PostPlayerDraw", "HS2_CamLockFacingClear", function(ply)
	if not ply.HS2_CamLockFacing then return end
	FindMetaTable("Entity").SetRenderAngles(ply, nil)
	ply.HS2_CamLockFacing = nil
end)

local camLockPuppet
local function ApplyCamLockPillFacing()
	camLockPuppet = nil
	local ply = LocalPlayer()
	if not HS2_CamLockActive(ply) then return end
	local pill = HS2_PillOf and HS2_PillOf(ply) or nil
	local puppet = IsValid(pill) and pill.GetPuppet and pill:GetPuppet() or nil
	if IsValid(puppet) then
		camLockPuppet = puppet
		puppet:SetRenderAngles(Angle(0, HS2_CamLockFacingYaw(ply), 0))
	end
end

local function ClearCamLockPillFacing()
	if IsValid(camLockPuppet) then camLockPuppet:SetRenderAngles(nil) end
	camLockPuppet = nil
end

hook.Add("PreDrawOpaqueRenderables", "HS2_CamLockPillFacing", ApplyCamLockPillFacing)
hook.Add("PostDrawOpaqueRenderables", "HS2_CamLockPillFacingClear", ClearCamLockPillFacing)
hook.Add("PreDrawTranslucentRenderables", "HS2_CamLockPillFacing", ApplyCamLockPillFacing)
hook.Add("PostDrawTranslucentRenderables", "HS2_CamLockPillFacingClear", ClearCamLockPillFacing)

hook.Remove("PostDrawHUD", "HS2_CameraLockHint")
hook.Add("PostDrawHUD", "HS2_CameraLockHintV2", function()
	local ply = LocalPlayer()
	if not HS2_ThirdPersonActive(ply) or ply:IsBot() then return end
	local drawHud = GetConVar("cl_drawhud")
	if (drawHud and not drawHud:GetBool()) or (HS2_HUDHidden and HS2_HUDHidden()) then return end
	if gui.IsGameUIVisible() or gui.IsConsoleVisible() or (HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()) then return end
	local key = HS2_KeyName and HS2_KeyName(HS2_KeyFor(ply, "hs2_key_cam_lock")) or "Q"
	local text = CAM_LOCK.locked and HS2_TR("Камера: замок · %s — снять", "Camera: locked · %s — unlock", "Câmera: travada · %s — destravar")
		or HS2_TR("Камера: свободно · %s — замок", "Camera: free · %s — lock", "Câmera: livre · %s — travar")
	local weapon = ply:GetActiveWeapon()
	if IsValid(weapon) and weapon:GetClass() == "weapon_halloween_knife"
		and HalloweenKnifeShapeKeyCode and HalloweenKnifeShapeKeyCode() == HS2_KeyFor(ply, "hs2_key_cam_lock") then
		text = text .. " · Alt+" .. key .. " — Shape"
	end
	local alpha = 190
	draw.SimpleTextOutlined(string.format(text, key), "HS2_ScoreSmall", ScrW() * 0.5, ScrH() - 36,
		Color(235, 235, 235, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, alpha))
end)

-- сервер разрешает третье лицо: 0 нет, 1 только вне раунда, 2 и выжившим в раунде
local function TPAllowed(ply)
	local mode = HS2_CVN("hs2_tp_allow", 2)
	if mode <= 0 then return false end
	if GetGlobalInt("HS2_State", 0) == 1 then
		return mode >= 2 and ply:Team() == TEAM_HS_SURVIVOR
	end
	return true
end

function HS2_TP_On()
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return false end
	if HS2_IsEmoting(ply) then return true end
	if HS2_InPill and HS2_InPill() then return false end
	if ply:Team() == TEAM_HS_KILLER then return false end
	return cvTP:GetBool() and TPAllowed(ply)
end

concommand.Add("hs2_tp", function()
	local ply = LocalPlayer()
	if IsValid(ply) and ply:GetNWString("HS2_CharID", "") == "Michael_Myers" then
		RunConsoleCommand("hs2_myers_view")
		return
	end
	if HS2_InPill and HS2_InPill() then
		local cv = GetConVar("pk_pill_cl_thirdperson")
		if cv then RunConsoleCommand("pk_pill_cl_thirdperson", cv:GetBool() and "0" or "1") end
		return
	end
	RunConsoleCommand("hs2_tp_enabled", cvTP:GetBool() and "0" or "1")
end)

concommand.Add("hs2_tp_swap", function()
	RunConsoleCommand("hs2_tp_shoulder", cvShoulder:GetFloat() >= 0 and "-1" or "1")
end)

local function CamFilter(e)
	if e:IsPlayer() or e:IsNPC() or e:IsRagdoll() then return false end
	local c = e:GetClass()
	if c == "pill_puppet" or c == "pill_ent_costume" or c == "pill_ent_phys" then return false end
	return true
end

local HULL = Vector(6, 6, 6)

local function Trace(a, b)
	local t = util.TraceHull({ start = a, endpos = b, mins = -HULL, maxs = HULL, filter = CamFilter, mask = MASK_SOLID })
	if t.StartSolid then t = util.TraceLine({ start = a, endpos = b, filter = CamFilter, mask = MASK_SOLID }) end
	return t
end

local function TPView(ply, origin, angles, fov)
	local dt = FrameTime()
	local emoting = HS2_IsEmoting(ply)

	local ang = angles
	local maxDist = HS2_CVN("hs2_tp_max_dist", 140)
	local dist = math.Clamp(cvDist:GetFloat(), 30, math.max(30, maxDist))
	if emoting then dist = math.max(dist, 110) end
	dist = math.min(dist, math.max(30, maxDist + 40))
	TP.dist = TP.dist and Lerp(math.Clamp(dt * 8, 0, 1), TP.dist, dist) or dist
	dist = TP.dist

	local side = cvSide:GetFloat() * (cvShoulder:GetFloat() >= 0 and 1 or -1)
	if emoting then side = side * 0.25 end
	TP.side = TP.side and Lerp(math.Clamp(dt * 10, 0, 1), TP.side, side) or side

	-- плавное следование: опора догоняет голову, но не отстаёт больше 20 юнитов
	local k = cvSmooth:GetFloat()
	if not TP.pivot or k <= 0 then
		TP.pivot = Vector(origin)
	else
		TP.pivot = LerpVector(1 - math.exp(-k * dt), TP.pivot, origin)
		local lag = TP.pivot - origin
		if lag:LengthSqr() > 400 then TP.pivot = origin + lag:GetNormalized() * 20 end
	end

	-- от головы к плечу, затем назад: стены и потолок камера не проходит
	local shoulder = TP.pivot + ang:Right() * TP.side + ang:Up() * cvUp:GetFloat()
	local t1 = Trace(origin, shoulder)
	local sp = t1.Hit and (t1.HitPos + (origin - t1.HitPos):GetNormalized() * 2) or shoulder
	local back = sp - ang:Forward() * dist
	local t2 = Trace(sp, back)
	local frac = math.Clamp(t2.Fraction, 0, 1)
	if frac < TP.frac then TP.frac = frac else TP.frac = Lerp(math.Clamp(dt * 6, 0, 1), TP.frac, frac) end

	return { origin = sp - ang:Forward() * dist * TP.frac, angles = ang, fov = fov, drawviewer = true }
end

-- GM:CalcView (а не хук): паки пиллов снимают чужие хуки CalcView, а в пилле камеру ведёт пак
function GM:CalcView(ply, origin, angles, fov, znear, zfar)
	TP.active = false
	if ply == LocalPlayer() and GetViewEntity() == ply and not ply:InVehicle() and HS2_TP_On() then
		TP.active = true
		return HS2_ApplyCameraMotion(ply, TPView(ply, origin, angles, fov))
	end
	TP.pivot = nil
	TP.frac = 1
	TP.dist = nil
	local view = self.BaseClass.CalcView(self, ply, origin, angles, fov, znear, zfar)
	if ply == LocalPlayer() and ply:Alive() and ply:Team() == TEAM_HS_SURVIVOR and GetViewEntity() == ply then
		view = view or { origin = origin, angles = angles, fov = fov }
		return HS2_ApplyCameraMotion(ply, view)
	end
	return view
end

hook.Add("ShouldDrawLocalPlayer", "HS2_TPDraw", function(ply)
	if TP.active and HS2_TP_On() then return true end
end)

-- плечо для камеры пиллов (вызывает обёртка камеры в hs2_pilltweaks.lua)
function HS2_TPPillOffset(view, ply)
	if not cvPillShoulder:GetBool() then return view.origin end
	local ang = isangle(view.angles) and view.angles or ply:EyeAngles()
	local side = cvSide:GetFloat() * 0.6 * (cvShoulder:GetFloat() >= 0 and 1 or -1)
	TP.pillSide = TP.pillSide and Lerp(math.Clamp(FrameTime() * 10, 0, 1), TP.pillSide, side) or side
	return view.origin + ang:Right() * TP.pillSide
end

--[[ КОЛЕСО ЭМОЦИЙ ]]
local W = { open = false }
HS2_EmoteWheel = W

local function MyWheel()
	local d = HS2_CharData
	local out = {}
	for i = 1, HS2_EMOTE_SLOTS do
		local id = d and istable(d.wheel) and d.wheel[i] or ""
		out[i] = HS2_EMOTE_BY_ID[id or ""] and id or ""
	end
	return out
end

local function WheelClose()
	if W.panel then Preview.Stop(W.panel) end
	if IsValid(W.panel) then W.panel:Remove() end
	if W.open then W.closedAt = RealTime() end
	W.open, W.panel = false, nil
end
W.Close = WheelClose

local function PlayEmote(id)
	net.Start("HS2_EmotePlay")
	net.WriteString(id or "")
	net.SendToServer()
end
HS2_PlayEmote = PlayEmote

local function PairTarget(ply)
	if not IsValid(ply) then return end
	local target = ply:GetEyeTrace().Entity
	if not IsValid(target) or target == ply or not target:IsPlayer() or not target:Alive() or target:Team() ~= ply:Team() then return end
	local e = HS2_EMOTE_BY_ID[target:GetNWString("HS2_Emote", "")]
	if not e or not e.wait or not EmoteTiming(target, e) then return end
	local delta = target:GetPos() - ply:GetPos()
	if delta:LengthSqr() <= PAIR_RANGE * PAIR_RANGE and math.abs(delta.z) <= PAIR_HEIGHT then return target end
end

hook.Add("HUDPaint", "HS2_PairedEmoteHint", function()
	local me = LocalPlayer()
	if W.open or not IsValid(me) or not me:Alive() or gui.IsGameUIVisible() or HS2_CVN("hs2_emotes_enabled", 1) == 0 then return end
	local e = HS2_EMOTE_BY_ID[me:GetNWString("HS2_Emote", "")]
	local text
	if e and e.wait and EmoteTiming(me, e) then
		text = L("Ожидание партнёра", "Waiting for a partner")
	elseif not HS2_IsEmoting(me) and PairTarget(me) then
		local binding = HS2_KeyFor(me, "hs2_key_emote")
		local key = binding > 0 and input.GetKeyName(binding)
		if not key then return end
		text = string.upper(key) .. " · " .. L("Присоединиться к эмоции", "Join emote")
	end
	if text then
		draw.SimpleTextOutlined(text, "HS2_HUDSmall", ScrW() / 2, ScrH() * 0.61,
			color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
	end
end)

local function WheelOpen()
	WheelClose()
	if HS2_CharMenuRequest then HS2_CharMenuRequest() end
	W.open = true
	W.t0 = RealTime()
	W.hover = nil
	W.keys = {}
	W.gUp = false

	local p = vgui.Create("EditablePanel")
	p:SetSize(ScrW(), ScrH())
	p:SetPos(0, 0)
	p:MakePopup()
	p:SetKeyboardInputEnabled(false)
	W.panel = p
	p.OnRemove = function(s) Preview.Stop(s) end
	input.SetCursorPos(ScrW() / 2, ScrH() / 2)

	local grow = {}

	p.Think = function(s)
		-- прыжок / Esc закрывают, цифры 1..8 сразу играют слот
		if input.IsKeyDown(KEY_ESCAPE) or gui.IsGameUIVisible() then WheelClose() return end
		local jump = input.LookupBinding("+jump")
		local jk = jump and input.GetKeyCode(jump) or KEY_SPACE
		if jk and jk > 0 and input.IsButtonDown(jk) then WheelClose() return end
		-- повторное нажатие клавиши колеса (на случай, если нажатие не дошло до PlayerButtonDown)
		local ek = HS2_KeyFor(LocalPlayer(), "hs2_key_emote")
		local g = ek > 0 and input.IsButtonDown(ek)
		if g and W.gUp then WheelClose() return end
		if not g then W.gUp = true end
		for i = 1, HS2_EMOTE_SLOTS do
			local down = input.IsKeyDown(KEY_1 + i - 1)
			if down and not W.keys[i] then
				local id = MyWheel()[i]
				if id ~= "" then PlayEmote(id) WheelClose() return end
			end
			W.keys[i] = down
		end
		if not LocalPlayer():Alive() then WheelClose() end
	end

	p.OnMousePressed = function(s, code)
		if code == MOUSE_RIGHT then
			local id = W.hover and MyWheel()[W.hover]
			local e = id and HS2_EMOTE_BY_ID[id]
			if e and (e.snd or e.snd0) then Preview.Toggle(s, e) end
			return
		end
		if code == MOUSE_LEFT and W.hover then
			local id = MyWheel()[W.hover]
			if id ~= "" then
				if HS2_PlayUISound then HS2_PlayUISound("click") end
				PlayEmote(id)
			end
		elseif code == MOUSE_LEFT then
			local target = PairTarget(LocalPlayer())
			if IsValid(target) then
				net.Start("HS2_EmoteJoin")
				net.WriteEntity(target)
				net.SendToServer()
			end
		end
		WheelClose()
	end

	p.Paint = function(s, w, h)
		local a = math.Clamp((RealTime() - W.t0) / 0.15, 0, 1)
		surface.SetDrawColor(0, 0, 0, 120 * a)
		surface.DrawRect(0, 0, w, h)

		local cx, cy = w / 2, h / 2
		local R = math.floor(math.min(w, h) * 0.24)
		local mx, my = gui.MousePos()
		local dx, dy = mx - cx, my - cy
		local hov = nil
		if dx * dx + dy * dy > 60 * 60 then
			local deg = (math.deg(math.atan2(dy, dx)) + 90 + 22.5) % 360
			hov = math.floor(deg / 45) + 1
		end
		if hov ~= W.hover then
			Preview.Stop(s)
			if hov and HS2_PlayUISound then HS2_PlayUISound("hover") end
		end
		W.hover = hov

		local wheel = MyWheel()
		local A = 255 * a

		-- центр: подсказка
		HS2_PastelPlate(cx - 92, cy - 40, 184, 80, HS2_PASTEL.paper, A, 61)
		local e = hov and HS2_EMOTE_BY_ID[wheel[hov]]
		local join = not hov and IsValid(PairTarget(LocalPlayer()))
		local title = join and L("Присоединиться", "Join emote") or e and HS2_EmoteName(e) or L("Эмоции", "Emotes")
		local hint = L("G/Пробел — выход", "G/Space close")
		if join then hint = L("ЛКМ — исполнить вдвоём", "LMB to join")
		elseif e and (e.snd or e.snd0) then
			hint = Preview.Active(s, e) and L("ПКМ — остановить", "RMB to stop") or L("ЛКМ — играть · ПКМ — звук", "LMB play · RMB preview")
		elseif e then hint = L("ЛКМ — играть", "LMB to play") end
		draw.SimpleText(title, "HS2_HUDSmall", cx, cy - 10, Color(22, 18, 30, A), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(hint, "HS2_ScoreSmall", cx, cy + 16, Color(22, 18, 30, A * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		for i = 1, HS2_EMOTE_SLOTS do
			grow[i] = Lerp(math.Clamp(FrameTime() * 14, 0, 1), grow[i] or 0, i == hov and 1 or 0)
			local ang = math.rad((i - 1) * 45 - 90)
			local px, py = cx + math.cos(ang) * R, cy + math.sin(ang) * R
			local pw, ph = 150 + 22 * grow[i], 64 + 10 * grow[i]
			local id = wheel[i]
			local em = HS2_EMOTE_BY_ID[id]
			local col = em and (i == hov and HS2_PASTEL.butter or HS2_PASTEL.lilac) or HS2_PASTEL.paper
			HS2_PastelPlate(px - pw / 2, py - ph / 2, pw, ph, col, em and A or A * 0.55, 70 + i)
			draw.SimpleText(tostring(i), "HS2_ScoreSmall", px - pw / 2 + 10, py - ph / 2 + 6, Color(22, 18, 30, A * 0.7))
			draw.SimpleText(em and HS2_EmoteName(em) or L("пусто", "empty"), "HS2_HUDSmall", px, py + 2, Color(22, 18, 30, em and A or A * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		draw.SimpleTextOutlined(L("Эмоции: O-меню → иконка «Эмоции»", "Emotes: O menu → Emotes icon"),
			"HS2_ScoreSmall", cx, cy + R + 70, Color(235, 235, 235, A), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, A))
	end
end

hook.Add("PlayerButtonDown", "HS2_EmoteKeys", function(ply, btn)
	if gui.IsConsoleVisible() or gui.IsGameUIVisible() then return end
	if IsValid(vgui.GetKeyboardFocus()) then return end
	if not IsFirstTimePredicted() then return end

	if HS2_KeyHit(ply, btn, "hs2_key_emote") then
		if not HS2_BtnOnce("emote", 0.2) then return end
		if W.open then WheelClose() return end
		if RealTime() - (W.closedAt or 0) < 0.3 then return end
		-- во время танца G только отменяет
		if HS2_IsEmoting(ply) then PlayEmote("") return end
		if not ply:Alive() or (HS2_InPill and HS2_InPill()) then return end
		if HS2_CVN("hs2_emotes_enabled", 1) == 0 then return end
		WheelOpen()
	elseif HS2_KeyHit(ply, btn, "hs2_key_tp") then
		if not HS2_BtnOnce("tp", 0.25) then return end
		RunConsoleCommand("hs2_tp")
	elseif HS2_KeyHit(ply, btn, "hs2_key_tp_swap") then
		if not HS2_BtnOnce("tpswap", 0.2) then return end
		if TP.active or (HS2_InPill and HS2_InPill()) then RunConsoleCommand("hs2_tp_swap") end
	end
end)

hook.Add("OnSpawnMenuOpen", "HS2_EmoteWheelClose", WheelClose)

--[[ r19: КЛИЕНТСКИЙ АНИМАТОР ЭМОЦИЙ AM4 (не зависит от подмены m_anm.mdl) ]]
if CLIENT then
	local ANIM_DIR = "models/player/ani_am4/add_fortnite/"
	local IN05 = { amod_fortnite_fatcats = true, amod_fortnite_coolrobot = true, amod_fortnite_stumble = true,
		amod_fortnite_koreaneagle = true, amod_fortnite_bhangra = true, amod_fortnite_dreamfeet = true,
		amod_fortnite_lazerdance = true, amod_fortnite_soar = true, amod_fortnite_armybunny = true, amod_fortnite_barrelroll = true }
	local FEMALE = { "female", "alyx", "mossman", "chell", "/f_", "_f." }
	local sources = {m = {}, f = {}}
	local function OpenAnimator(path, sequence)
		if HS2.Content.FileStatus(path) ~= "present" then return end
		local animator = ClientsideModel(path, RENDERGROUP_OPAQUE)
		if not IsValid(animator) then return end
		local id = animator:LookupSequence(sequence)
		if id and id >= 0 then return animator, id end
		for i = 0, animator:GetSequenceCount() - 1 do
			if string.lower(animator:GetSequenceName(i) or "") == sequence then return animator, i end
		end
		animator:Remove()
	end

	local function OpenSequence(ply, sequence)
		local model = string.lower(ply:GetModel() or "")
		local sex = "m"
		for _, key in ipairs(FEMALE) do
			if string.find(model, key, 1, true) then sex = "f" break end
		end
		local cache = sources[sex]
		local cached = cache[sequence]
		if isstring(cached) then
			local animator, id = OpenAnimator(cached, sequence)
			if animator then return animator, id end
		elseif cached and RealTime() < cached then return end

		local preferred = IN05[sequence] and 5 or 4
		for _, gender in ipairs({sex, sex == "m" and "f" or "m"}) do
			for _, number in ipairs({preferred, preferred == 4 and 5 or 4, 3, 2, 1}) do
				local path = string.format("%sanim_%s_%02d.mdl", ANIM_DIR, gender, number)
				if path ~= cached then
					local animator, id = OpenAnimator(path, sequence)
					if animator then cache[sequence] = path return animator, id end
				end
			end
		end
		cache[sequence] = RealTime() + 10
	end

	local function Clear(ply)
		if IsValid(ply.HS2_EmC) then ply.HS2_EmC:Remove() end
		if IsValid(ply.HS2_EmA) then ply.HS2_EmA:Remove() end
		ply.HS2_EmC, ply.HS2_EmA, ply.HS2_EmKey, ply.HS2_EmDrawing = nil, nil, nil, nil
	end

	local function ClearFacing(ply)
		if not ply.HS2_EmFacingOwned then return end
		FindMetaTable("Entity").SetRenderAngles(ply, nil)
		ply.HS2_EmFacingOwned = nil
	end

	local function Build(ply, e, key)
		local a, seq = OpenSequence(ply, e.seq)
		if not IsValid(a) then
			if not ply.HS2_EmMissingLogged then
				ply.HS2_EmMissingLogged = true
				print("[HS2] AM4: не найдена последовательность " .. e.seq .. " в " .. ANIM_DIR)
			end
			return
		end
		a:SetNoDraw(true)
		a:ResetSequence(seq)
		a:SetPlaybackRate(0)
		a.HS2_Len = math.max(0.1, a:SequenceDuration(seq))
		local c = ClientsideModel(ply:GetModel(), RENDERGROUP_OPAQUE)
		if not IsValid(c) then a:Remove() return end
		c:SetNoDraw(true)
		c:SetParent(a)
		c:SetLocalPos(vector_origin)
		c:SetLocalAngles(angle_zero)
		c:AddEffects(EF_BONEMERGE)
		c:SetSkin(ply:GetSkin())
		for _, bg in ipairs(ply:GetBodyGroups() or {}) do c:SetBodygroup(bg.id, ply:GetBodygroup(bg.id)) end
		c:SetMaterial(ply:GetMaterial())
		c.GetPlayerColor = function() return IsValid(ply) and ply:GetPlayerColor() or Vector(1, 1, 1) end
		ply.HS2_EmA, ply.HS2_EmC, ply.HS2_EmKey = a, c, key
	end

	hook.Add("PrePlayerDraw", "HS2_EmoteAnimator", function(ply)
		local id = ply:GetNWString("HS2_Emote", "")
		local e = HS2_EMOTE_BY_ID[id]
		local t0, duration
		if e then t0, duration = EmoteTiming(ply, e) end
		if not t0 or not ply:Alive() then
			ClearFacing(ply)
			ply.HS2_EmFacingYaw, ply.HS2_EmFacingFrame = nil, nil
			if ply.HS2_EmKey then Clear(ply) end
			return
		end
		local yaw = HS2_EmoteFacingYaw(ply)
		ply:SetRenderAngles(Angle(0, yaw, 0))
		ply.HS2_EmFacingOwned = true
		if not e.am4 then return end
		local nativeSeq = ply:LookupSequence(e.seq)
		if nativeSeq and nativeSeq >= 0 then
			if ply.HS2_EmKey then Clear(ply) end
			return
		end
		local key = id .. ":" .. t0 .. ":" .. (ply:GetModel() or "")
		if ply.HS2_EmKey ~= key then
			if ply.HS2_EmKey then Clear(ply) end
			if ply.HS2_EmRequested ~= key or (ply.HS2_EmRetryAt or 0) <= RealTime() then
				ply.HS2_EmRequested = key
				ply.HS2_EmRetryAt = RealTime() + 1
				Build(ply, e, key)
			end
		end
		local a, c = ply.HS2_EmA, ply.HS2_EmC
		if not IsValid(a) or not IsValid(c) then return end -- аниматора нет: старый путь (CalcMainActivity)
		a:SetPos(ply:GetPos())
		a:SetAngles(Angle(0, yaw, 0))
		local sc = ply:GetModelScale()
		if a:GetModelScale() ~= sc then a:SetModelScale(sc, 0) end
		a:SetCycle(HS2_EmoteCycleAt(e, CurTime() - t0, (not e.wait and duration) or a.HS2_Len))
		a:InvalidateBoneCache()
		a:SetupBones()
		c:InvalidateBoneCache()
		c:SetupBones()
		c:SetColor(ply:GetColor())
		c:SetRenderMode(ply:GetRenderMode())
		if ply:GetColor().a < 255 then render.SetBlend(ply:GetColor().a / 255) end
		c:DrawModel()
		render.SetBlend(1)
		ply.HS2_EmDrawing = true
		if HS2_KitDrawFor then HS2_KitDrawFor(ply) end
		ply.HS2_EmDrawing = nil
		ClearFacing(ply)
		return true
	end)

	hook.Add("PostPlayerDraw", "HS2_EmoteAnimatorFacing", ClearFacing)

	hook.Add("EntityRemoved", "HS2_EmoteAnimator", function(ent)
		if not ent:IsPlayer() then return end
		MusicStop(ent) -- канал 2D живёт вне энтити: без этого трек доигрывал после выхода
		if ent.HS2_EmKey then Clear(ent) end
	end)

	-- чистка: эмоция кончилась, а игрок не рисовался (вне PVS)
	timer.Create("HS2_EmoteAnimatorGC", 1, 0, function()
		for _, p in ipairs(player.GetAll()) do
			if p.HS2_EmKey or p.HS2_EmFacingOwned then
				local e = HS2_EMOTE_BY_ID[p:GetNWString("HS2_Emote", "")]
				if not e or not p:Alive() or not EmoteTiming(p, e) then Clear(p) ClearFacing(p) end
			end
		end
	end)
end
