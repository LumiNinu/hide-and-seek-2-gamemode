--[[ ПЕРСОНАЖИ РЕЖИМА (shared: читают сервер, меню персонажей, интро раунда и HUD способностей)

ФОРМАТ СПОСОБНОСТИ (одна строка = одна способность, порядок = порядок показа):
    { name="1 - эхолокация", desc="На 7 секунд просвечивает выживших. кд 15 секунд.",
      name_en="1 - echolocate", desc_en="Highlights survivors for 7 sec. Cooldown 15 sec.", bind="hs2_key_pill_1" },
  name / desc        — по-русски; name_en / desc_en — по-английски (нет _en -> показывается русское).
                       Язык выбирает игрок конваром hs2_language (ru / en / pt / es).
  "1 - ..."          — в начале имени клавиша и « - », дальше название.
  bind = "конвар"    — необязательно: клавиша способности из вкладки «Бинды» (hs2_key_pill_1/2/3/e/r/t/slash).
                       Если указан, в меню / интро / HUD вместо «1» подставится клавиша, которую игрок назначил сам.
  ЛКМ-удар и лазание (climb) меню добавляет само — их сюда писать не нужно.
  Можно и просто строкой: abilities = { "ПКМ - что-то делает" }.

ПОЛЯ ПЕРСОНАЖА:
  pill = "..."  всегда В КАВЫЧКАХ и БЕЗ пробелов по краям.
                Тип пилла: спавн-меню -> Pills -> ПКМ -> Copy Type to Clipboard.
  desc / desc_en = описание персонажа (плавно печатается в превью).
  climb = true            -> киллер лезет вверх по стене, пока зажата ПКМ и стена прямо перед ним
                             (для пиллов, которые сами не умеют лазать; скорость = hs2_pill_climb_speed)
  climb = { speed = 150 } -> то же, но со своей скоростью (юниты/сек)
  нет climb / false       -> не лазает (общий выключатель: hs2_pill_climb в P-меню)
  icon = путь картинки в materials (например "hs2/icons/bon"), "" = заглушка-буква.

СТОРОННИЕ PILL PACK — регистрируй через lua/hs2_pillpacks, см. PILL_PACKS_RU.md.
ПРИМЕР ПОЛЕЙ ВСТРОЕННОГО ПЕРСОНАЖА:
    killer_bon = {
        id = "killer_bon",
        role = "killer",
        name = "Bon",
        name_es = "Bon",
        model = "models/props_c17/doll01.mdl",
        pill = "bon",
        climb = false,
        price = 500,
        desc = "Твой текст описания персонажа.",
        abilities = {
            { name="1 - способность", desc="Что делает. кд 10 секунд.", name_en="1 - ability", desc_en="What it does. Cooldown 10 sec.", bind="hs2_key_pill_1" },
        }
    },
]]

HS2_CHARACTERS = {
    survivor_default = {
        id = "survivor_default",
        role = "survivor",
        name = "Runner",
        name_en = "Runner",
        name_pt = "Corredor",
        name_es = "Corredor",
        model = "models/player/barney.mdl",
        price = 0,
        desc = "Универсальный бегун с тремя способностями: отбивание, восстановление и адреналин. Подходит для погони, помощи союзникам и побега из ловушки.",
        desc_en = "An all-round runner with three abilities: Shove, Catch Breath and Adrenaline. Built for chases, helping allies and escaping traps.",
        desc_pt = "Um corredor versátil com três habilidades: Empurrão, Segundo Fôlego e Adrenalina. Feito para perseguições, ajudar aliados e escapar de armadilhas.",
        desc_es = "Un corredor versátil con tres habilidades: Empujón, Respiro y Adrenalina. Hecho para persecuciones, ayudar a aliados y escapar de trampas.",
        icon = "", -- сюда: "hs2/icons/survival"
        abilities = {
            { slot=1, name="1 - отбивание", desc="Отбрасывает ближайшего киллера перед тобой, включая физических пиллов. Без урона; замедляет до 55% скорости на 1.5 сек и запрещает бег. Дистанция 110 юнитов, КД 40 сек. После использования 2.5 секунды ты неуязвим для урона и захватов киллеров. Если киллера рядом нет, способность всё равно сработает.", name_en="1 - shove", desc_en="Pushes the nearest killer in front of you, including physics pills. No damage; slows to 55% speed for 1.5 sec and blocks sprinting. Range 110 units, 40 sec cooldown. For 2.5 sec after use you are immune to killer damage and grabs. The ability still activates when no killer is nearby.", name_pt="1 - empurrão", desc_pt="Empurra o assassino mais próximo à sua frente, incluindo pílulas físicas. Sem dano; reduz a velocidade para 55% por 1,5 s e bloqueia a corrida. Alcance de 110 unidades, recarga de 40 s. Por 2,5 s após o uso, você fica imune a dano e agarrões dos assassinos. A habilidade ainda ativa quando não há assassino por perto.", name_es="1 - empujón", desc_es="Empuja al asesino más cercano delante de ti, incluidas las píldoras físicas. Sin daño; reduce la velocidad al 55% durante 1,5 s y bloquea el sprint. Alcance de 110 unidades, recarga de 40 s. Durante 2,5 s tras el uso eres inmune al daño y a los agarres de los asesinos. La habilidad se activa aunque no haya ningún asesino cerca.", bind="hs2_key_pill_1" },
            { slot=2, name="2 - второе дыхание", desc="В течение 3 секунд восстанавливаешь до 45 HP, пока скорость ограничена 8 км/ч. Бег отменяет восстановление; уже накопленное лечение сохраняется. Урон тоже прерывает лечение. Доступно в LMS, 3 раза за раунд.", name_en="2 - catch breath", desc_en="For 3 seconds, recover up to 45 HP while movement is capped at 8 km/h. Sprinting cancels the effect and keeps all healing already accumulated. Damage also interrupts it. Available in LMS, 3 times per round.", name_pt="2 - segundo fôlego", desc_pt="Por 3 segundos, recupera até 45 PV enquanto a velocidade fica limitada a 8 km/h. Correr cancela o efeito e mantém toda a cura já acumulada. Dano também interrompe. Disponível no LMS, 3 vezes por rodada.", name_es="2 - respiro", desc_es="Durante 3 segundos recuperas hasta 45 PS mientras la velocidad se limita a 8 km/h. Correr cancela el efecto y conserva toda la curación acumulada. El daño también lo interrumpe. Disponible en LMS, 3 veces por ronda.", bind="hs2_key_pill_2" },
            { slot=3, name="3 - адреналин", desc="На 3.5 сек скорость падает до 10 км/ч, пока Runner вводит адреналин. Затем на {hs2_runner_adrenaline_time} сек включает ускорение: бег {hs2_runner_adrenaline_run_kmh} км/ч, ходьба {hs2_runner_adrenaline_walk_kmh} км/ч. Отпускание Shift переключает на шаг; после эффекта возвращается скорость режима. Без ограничения зарядов, КД {hs2_runner_adrenaline_cd} сек.", name_en="3 - adrenaline", desc_en="For 3.5 sec speed drops to 10 km/h while Runner injects adrenaline. Then grants a {hs2_runner_adrenaline_time} sec boost: sprint {hs2_runner_adrenaline_run_kmh} km/h, walk {hs2_runner_adrenaline_walk_kmh} km/h. Releasing Shift switches to walking; mode speeds return after the effect. No charge limit, {hs2_runner_adrenaline_cd} sec cooldown.", name_pt="3 - adrenalina", desc_pt="Por 3,5 s a velocidade cai para 10 km/h enquanto Runner aplica adrenalina. Depois acelera por {hs2_runner_adrenaline_time} s: corrida a {hs2_runner_adrenaline_run_kmh} km/h, caminhada a {hs2_runner_adrenaline_walk_kmh} km/h. Soltar Shift troca para caminhada; a velocidade do modo volta depois. Sem limite de cargas, recarga de {hs2_runner_adrenaline_cd} s.", name_es="3 - adrenalina", desc_es="Durante 3,5 s la velocidad baja a 10 km/h mientras Runner se inyecta adrenalina. Después acelera durante {hs2_runner_adrenaline_time} s: carrera a {hs2_runner_adrenaline_run_kmh} km/h y caminata a {hs2_runner_adrenaline_walk_kmh} km/h. Soltar Shift cambia a caminar; la velocidad del modo vuelve después. Sin límite de cargas, recarga de {hs2_runner_adrenaline_cd} s.", bind="hs2_key_pill_3" },
        }
    },
    -- умения, звуки, нимб и крылья — hs2_angel.lua (набор персонажа, шаблон hs2_charkit.lua);
    -- slot = номер умения набора: HUD дописывает к строке «кд / готово / использовано»
    survivor_angel = {
        id = "survivor_angel",
        role = "survivor",
        name = "The Angel",
        name_en = "The Angel",
        name_pt = "O Anjo",
        name_es = "El Ángel",
        model = "models/player/alyx.mdl",
        price = 1500,
        desc = "Защитник, спустившийся с небес, чтобы помочь пережить ещё один бой. Клавиши 1, 2, 3 — умения (оружие ими не переключается).",
        desc_en = "A guardian who came down from heaven to help you live through one more fight. Keys 1, 2, 3 are abilities (they don't switch weapons).",
        desc_pt = "Um guardião que desceu dos céus para ajudar você a sobreviver a mais uma luta. As teclas 1, 2 e 3 são habilidades (não trocam de arma).",
        desc_es = "Un guardián que descendió del cielo para ayudarte a sobrevivir a una lucha más. Las teclas 1, 2 y 3 son habilidades (no cambian de arma).",
        icon = "",
        abilities = {
            { slot=1, name="1 - ангельский блок", desc="На {hs2_angel_block_window} сек принимаешь на себя удар киллера по союзнику в радиусе {hs2_angel_radius} юнитов. Цель не получает урона. Ты погибаешь и возвращаешься на ритуале; без ритуала погибаешь насовсем. КД {hs2_angel_block_cd/60} мин.", name_en="1 - guardian block", desc_en="For {hs2_angel_block_window} sec, you absorb a killer's hit on an ally within {hs2_angel_radius} units. The ally takes no damage. You die and return on your ritual; without one, you die for good. Cooldown {hs2_angel_block_cd/60} min.", name_pt="1 - bloqueio do anjo", desc_pt="Por {hs2_angel_block_window} s, você intercepta um golpe do assassino contra um aliado a até {hs2_angel_radius} unidades. O aliado não sofre dano. Você morre e retorna no ritual; sem ritual, morre para sempre. Recarga: {hs2_angel_block_cd/60} min.", name_es="1 - bloqueo del ángel", desc_es="Durante {hs2_angel_block_window} s, interceptas el golpe del asesino contra un aliado a un máximo de {hs2_angel_radius} unidades. El aliado no recibe daño. Mueres y regresas en tu ritual; sin uno, mueres para siempre. Recarga: {hs2_angel_block_cd/60} min.", bind="hs2_key_pill_1" },
            { slot=2, name="2 - второе дыхание", desc="Возвращает одного погибшего союзника рядом с тобой. Раз за раунд, доступно через {hs2_angel_revive_cd/60} мин после старта. После использования блок снова уходит на полный КД.", name_en="2 - second chance", desc_en="Revives one dead ally near you. Once per round, unlocks {hs2_angel_revive_cd/60} min after round start. Guardian Block then restarts its full cooldown.", name_pt="2 - segunda chance", desc_pt="Revive um aliado morto por perto. Uma vez por rodada, disponível {hs2_angel_revive_cd/60} min após o início. Depois de usar, o Bloqueio do Anjo volta a entrar em recarga completa.", name_es="2 - segunda oportunidad", desc_es="Revive a un aliado muerto cerca de ti. Una vez por ronda, disponible {hs2_angel_revive_cd/60} min después del inicio. Después, el Bloqueo del Ángel vuelve a iniciar su recarga completa.", bind="hs2_key_pill_2" },
            { slot=3, name="3 - ритуал возвращения", desc="Создаёт под тобой светящийся круг. После блока ты воскресаешь на нём, а круг исчезает. Раз за раунд.", name_en="3 - return ritual", desc_en="Creates a glowing circle under you. After Guardian Block you revive on it and the circle burns out. Once per round.", name_pt="3 - ritual de retorno", desc_pt="Cria um círculo brilhante sob seus pés. Após o Bloqueio do Anjo, você revive nele e o círculo desaparece. Uma vez por rodada.", name_es="3 - ritual de retorno", desc_es="Crea un círculo brillante bajo tus pies. Tras el Bloqueo del Ángel, revives sobre él y el círculo se extingue. Una vez por ronda.", bind="hs2_key_pill_3" },
        }
    },
    survivor_luck = {
        id = "survivor_luck",
        role = "survivor",
        name = "Luck",
        name_en = "Luck",
        name_pt = "Sorte",
        name_es = "Suerte",
        model = "models/player/group01/male_07.mdl",
        price = 1500,
        desc = "Ты удачливый парень, но где-то тебе всё-таки не повезло... Монетка копит заряды удачи (до 3), а тратишь ты их на умения 2 и 3. Клавиши 1, 2, 3 — умения (оружие ими не переключается).",
        desc_en = "You're a lucky guy, but somewhere along the way your luck still ran out... The coin builds up luck charges (up to 3) that you spend on abilities 2 and 3. Keys 1, 2, 3 are abilities (they don't switch weapons).",
        desc_pt = "Você é um cara de sorte, mas em algum momento ela acabou... A moeda acumula cargas de sorte (até 3), que você gasta nas habilidades 2 e 3. As teclas 1, 2 e 3 são habilidades (não trocam de arma).",
        desc_es = "Eres un tipo con suerte, pero en algún momento se te acabó... La moneda acumula cargas de suerte (hasta 3) que gastas en las habilidades 2 y 3. Las teclas 1, 2 y 3 son habilidades (no cambian de arma).",
        icon = "",
        abilities = {
            { slot=1, name="1 - монетка удачи", desc="Подбрасывает монетку. С шансом {hs2_luck_coin_chance}% даёт один заряд, максимум три. Если не повезло — ничего не происходит. КД {hs2_luck_coin_cd} сек.", name_en="1 - lucky coin", desc_en="Flips a coin. A {hs2_luck_coin_chance}% chance grants one charge, up to three. Otherwise nothing happens. Cooldown {hs2_luck_coin_cd} sec.", name_pt="1 - moeda da sorte", desc_pt="Gira a moeda. Com {hs2_luck_coin_chance}% de chance, concede uma carga, até três. Se não der sorte, nada acontece. Recarga: {hs2_luck_coin_cd} s.", name_es="1 - moneda de suerte", desc_es="Lanza la moneda. Con un {hs2_luck_coin_chance}% de probabilidad, obtienes una carga, hasta tres. Si no hay suerte, no ocurre nada. Recarga: {hs2_luck_coin_cd} s.", bind="hs2_key_pill_1" },
            { slot=2, name="2 - удачный выстрел", desc="Тратит {hs2_luck_gun_cost} заряда и через {hs2_luck_gun_delay} сек стреляет на {hs2_luck_gun_range} юнитов. Попадание может оглушить киллера на 3/5/7 сек с шансом {hs2_luck_stun3_chance}%/{hs2_luck_stun5_chance}%/{hs2_luck_stun7_chance}%. Убить киллера нельзя. КД {hs2_luck_gun_cd} сек.", name_en="2 - lucky shot", desc_en="Costs {hs2_luck_gun_cost} charges and fires after {hs2_luck_gun_delay} sec at up to {hs2_luck_gun_range} units. A hit may stun for 3/5/7 sec with {hs2_luck_stun3_chance}%/{hs2_luck_stun5_chance}%/{hs2_luck_stun7_chance}% chance. Cannot kill. Cooldown {hs2_luck_gun_cd} sec.", name_pt="2 - tiro da sorte", desc_pt="Custo: {hs2_luck_gun_cost} cargas. Dispara após {hs2_luck_gun_delay} s a até {hs2_luck_gun_range} unidades. Um acerto pode atordoar o assassino por 3/5/7 s com {hs2_luck_stun3_chance}%/{hs2_luck_stun5_chance}%/{hs2_luck_stun7_chance}% de chance. Não pode matar. Recarga: {hs2_luck_gun_cd} s.", name_es="2 - tiro de suerte", desc_es="Costo: {hs2_luck_gun_cost} cargas. Dispara después de {hs2_luck_gun_delay} s a una distancia de hasta {hs2_luck_gun_range} unidades. Un impacto puede aturdir al asesino durante 3/5/7 s con una probabilidad de {hs2_luck_stun3_chance}%/{hs2_luck_stun5_chance}%/{hs2_luck_stun7_chance}%. No puede matar. Recarga: {hs2_luck_gun_cd} s.", bind="hs2_key_pill_2" },
            { slot=3, name="3 - полный газ", desc="Тратит все три заряда. С шансом {hs2_luck_hellyea_chance}% ты {hs2_luck_hellyea_time} сек бежишь {hs2_luck_hellyea_kmh_min}–{hs2_luck_hellyea_kmh_max} км/ч, а ходишь на 20 км/ч медленнее. Иначе ничего не происходит.", name_en="3 - full send", desc_en="Spends all three charges. With a {hs2_luck_hellyea_chance}% chance you run at {hs2_luck_hellyea_kmh_min}–{hs2_luck_hellyea_kmh_max} km/h for {hs2_luck_hellyea_time} sec and walk 20 km/h slower. Otherwise nothing happens.", name_pt="3 - pé no acelerador", desc_pt="Gasta as três cargas. Com {hs2_luck_hellyea_chance}% de chance, você corre a {hs2_luck_hellyea_kmh_min}–{hs2_luck_hellyea_kmh_max} km/h por {hs2_luck_hellyea_time} s e caminha 20 km/h mais devagar. Caso contrário, nada acontece.", name_es="3 - a toda velocidad", desc_es="Gasta las tres cargas. Con un {hs2_luck_hellyea_chance}% de probabilidad, corres a {hs2_luck_hellyea_kmh_min}–{hs2_luck_hellyea_kmh_max} km/h durante {hs2_luck_hellyea_time} s y caminas 20 km/h más lento. Si no, no ocurre nada.", bind="hs2_key_pill_3" },
        }
    },
    survivor_trapper = {
        id = "survivor_trapper",
        role = "survivor",
        name = "Trapper",
        name_en = "Trapper",
        name_pt = "Armadilheiro",
        name_es = "Trampero",
        model = "models/player/group03/male_04.mdl",
        price = 1500,
        desc = "Я разбираюсь в данном деле, ловушки — мои друзья :) Откат растяжки — {hs2_trap_wire_cd} сек, мины — {hs2_trap_mine_cd} сек. После способности 3 все умения уходят в общий откат {hs2_trap_recall_cd} сек. Растяжку ставь только стоя.",
        desc_en = "I know my way around this business, traps and mines are my friends :) Wire cooldown is {hs2_trap_wire_cd} sec, mine cooldown is {hs2_trap_mine_cd} sec. After ability 3, all abilities share a {hs2_trap_recall_cd} sec cooldown. Stand still to place a wire.",
        desc_pt = "Sei o que estou fazendo: armadilhas e minas são minhas amigas :) Recarga do fio: {hs2_trap_wire_cd} s; da mina: {hs2_trap_mine_cd} s. Após a habilidade 3, todas as habilidades entram em recarga compartilhada de {hs2_trap_recall_cd} s. Instale o fio sem se mover.",
        desc_es = "Sé de lo que hablo: las trampas y las minas son mis amigas :) La recarga del cable es {hs2_trap_wire_cd} s y la de la mina, {hs2_trap_mine_cd} s. Después de la habilidad 3, todas las habilidades comparten una recarga de {hs2_trap_recall_cd} s. Coloca el cable sin moverte.",
        icon = "",
        abilities = {
            { slot=1, name="1 - растяжка", desc="Два нажатия ставят концы растяжки длиной до {hs2_trap_wire_len} юнитов. До {hs2_trap_wire_max} штук, только стоя и без стен между концами. Задевший киллер {hs2_trap_wire_time} сек ограничен {hs2_trap_wire_kmh} км/ч; растяжка рвётся. КД {hs2_trap_wire_cd} сек.", name_en="1 - tripwire", desc_en="Two presses place a wire up to {hs2_trap_wire_len} units long. Up to {hs2_trap_wire_max}, placed while standing and not through walls. A killer who crosses it is capped at {hs2_trap_wire_kmh} km/h for {hs2_trap_wire_time} sec; the wire snaps. Cooldown {hs2_trap_wire_cd} sec.", name_pt="1 - armadilha de fio", desc_pt="Pressione duas vezes para posicionar as pontas de um fio de até {hs2_trap_wire_len} unidades. Até {hs2_trap_wire_max}, sem se mover e sem paredes entre as pontas. O assassino que tocar no fio fica limitado a {hs2_trap_wire_kmh} km/h por {hs2_trap_wire_time} s; o fio se rompe. Recarga: {hs2_trap_wire_cd} s.", name_es="1 - trampa de cable", desc_es="Dos pulsaciones colocan los extremos de un cable de hasta {hs2_trap_wire_len} unidades. Hasta {hs2_trap_wire_max}, sin moverte y sin paredes entre los extremos. El asesino que lo pise queda limitado a {hs2_trap_wire_kmh} km/h durante {hs2_trap_wire_time} s; el cable se rompe. Recarga: {hs2_trap_wire_cd} s.", bind="hs2_key_pill_1" },
            { slot=2, name="2 - мина", desc="Бросает мину, через 1.5 сек она готова. До {hs2_trap_mine_max} штук. В радиусе {hs2_trap_mine_radius} юнитов киллер получает размытие и поворот камеры на {hs2_trap_mine_blur} сек. С шансом {hs2_trap_boost_chance}% после этого он ускоряется до {hs2_trap_boost_kmh} км/ч на {hs2_trap_boost_time} сек. Стены и закрытые двери защищают от взрыва. КД {hs2_trap_mine_cd} сек.", name_en="2 - proximity mine", desc_en="Throws a mine that arms after 1.5 sec. Up to {hs2_trap_mine_max}. Within {hs2_trap_mine_radius} units the killer is blurred and turned for {hs2_trap_mine_blur} sec. A {hs2_trap_boost_chance}% chance then boosts them to {hs2_trap_boost_kmh} km/h for {hs2_trap_boost_time} sec. Walls and closed doors provide cover. Cooldown {hs2_trap_mine_cd} sec.", name_pt="2 - mina", desc_pt="Arremessa uma mina que fica pronta após 1,5 s. Até {hs2_trap_mine_max}. A até {hs2_trap_mine_radius} unidades, o assassino fica com a visão turva e a câmera invertida por {hs2_trap_mine_blur} s. Com {hs2_trap_boost_chance}% de chance, depois ele acelera até {hs2_trap_boost_kmh} km/h por {hs2_trap_boost_time} s. Paredes e portas fechadas protegem. Recarga: {hs2_trap_mine_cd} s.", name_es="2 - mina de proximidad", desc_es="Lanza una mina que se activa tras 1,5 s. Hasta {hs2_trap_mine_max}. A un máximo de {hs2_trap_mine_radius} unidades, el asesino sufre visión borrosa y cámara invertida durante {hs2_trap_mine_blur} s. Con un {hs2_trap_boost_chance}% de probabilidad, luego acelera hasta {hs2_trap_boost_kmh} km/h durante {hs2_trap_boost_time} s. Las paredes y puertas cerradas protegen. Recarga: {hs2_trap_mine_cd} s.", bind="hs2_key_pill_2" },
            { slot=3, name="3 - отзыв ловушек", desc="Снимает все ловушки. Растяжки исчезают, мины взрываются и применяют слабые эффекты в радиусе {hs2_trap_recall_radius} юнитов. После этого все умения уходят на КД {hs2_trap_recall_cd} сек.", name_en="3 - trap recall", desc_en="Removes all traps. Wires vanish and mines pop with weakened effects within {hs2_trap_recall_radius} units. All abilities then share a {hs2_trap_recall_cd} sec cooldown.", name_pt="3 - recolher armadilhas", desc_pt="Remove todas as armadilhas. Os fios desaparecem; as minas explodem e aplicam efeitos fracos em um raio de {hs2_trap_recall_radius} unidades. Depois, todas as habilidades entram em recarga de {hs2_trap_recall_cd} s.", name_es="3 - retirar trampas", desc_es="Retira todas las trampas. Los cables desaparecen y las minas estallan con efectos reducidos dentro de un radio de {hs2_trap_recall_radius} unidades. Después, todas las habilidades entran en una recarga de {hs2_trap_recall_cd} s.", bind="hs2_key_pill_3" },
        }
    },
    survivor_nightguard = {
        id = "survivor_nightguard",
        role = "survivor",
        name = "Night-Guard",
        name_en = "Night-Guard",
        name_pt = "Guarda Noturno",
        name_es = "Guardia Nocturno",
        model = "models/player/police_fem.mdl",
        price = 1500,
        desc = "Это что за движение на камерах?! Охранник с шокером, камерами и фонарём. Клавиши 1, 2, 3 — умения (оружие ими не переключается).",
        desc_en = "What's that movement on the cameras?! A security guard with a taser, cameras and a flashlight. Keys 1, 2, 3 are abilities (they don't switch weapons).",
        desc_pt = "O que será esse movimento nas câmeras?! Um guarda com taser, câmeras e lanterna. As teclas 1, 2 e 3 são habilidades (não trocam de arma).",
        desc_es = "¿Qué será ese movimiento en las cámaras?! Un guardia de seguridad con táser, cámaras y linterna. Las teclas 1, 2 y 3 son habilidades (no cambian de arma).",
        icon = "",
        abilities = {
            { slot=1, name="1 - шокер", desc="Нажми, чтобы поднять шокер и начать зарядку. Нажми снова, чтобы выстрелить. Дальность {hs2_ng_taser_range} юнитов, три ступени заряда. Попадание оглушает и связывает киллера проводом на {hs2_ng_tether_time} сек; сильные ступени добавляют размытие и путаницу управления. Shift — отмена. Первое использование через {hs2_ng_taser_unlock} сек, КД {hs2_ng_taser_cd} сек.", name_en="1 - taser", desc_en="Press to raise and charge the taser. Press again to fire. Range {hs2_ng_taser_range} units with three charge levels. A hit stuns and tethers the killer for {hs2_ng_tether_time} sec; higher levels add blur and confusion. Shift cancels. First use {hs2_ng_taser_unlock} sec after start, cooldown {hs2_ng_taser_cd} sec.", name_pt="1 - taser", desc_pt="Pressione para levantar e carregar o taser. Pressione novamente para disparar. Alcance de {hs2_ng_taser_range} unidades, três níveis de carga. Um acerto atordoa e prende o assassino com um cabo por {hs2_ng_tether_time} s; níveis mais altos causam visão turva e confundem os controles. Shift cancela. Primeiro uso {hs2_ng_taser_unlock} s após o início, recarga de {hs2_ng_taser_cd} s.", name_es="1 - táser", desc_es="Pulsa para levantar el táser y cargarlo. Pulsa de nuevo para disparar. Alcance de {hs2_ng_taser_range} unidades y tres niveles de carga. Un impacto aturde y sujeta al asesino con un cable durante {hs2_ng_tether_time} s; los niveles altos añaden visión borrosa y confusión de controles. Shift cancela. Primer uso {hs2_ng_taser_unlock} s después del inicio, recarga de {hs2_ng_taser_cd} s.", bind="hs2_key_pill_1" },
            { slot=2, name="2 - камеры", desc="Удерживай для установки камеры на стену или пол, до {hs2_ng_cam_count} штук. Нажми для монитора: Q/E — выбор камеры, мышь — обзор, 2 — выход. Удерживай R на киллере {hs2_ng_cam_mark_hold} сек, чтобы раскрыть его всем на 5 сек. Пока смотришь, ты не двигаешься.", name_en="2 - security cameras", desc_en="Hold to place a camera on a wall or floor, up to {hs2_ng_cam_count}. Press for the monitor: Q/E switch, mouse looks, 2 exits. Hold R on a killer for {hs2_ng_cam_mark_hold} sec to reveal them for 5 sec. You stand still while watching.", name_pt="2 - câmeras", desc_pt="Segure para instalar uma câmera na parede ou no chão, até {hs2_ng_cam_count}. Pressione para abrir o monitor: Q/E selecionam a câmera, o mouse controla a visão e 2 sai. Segure R sobre um assassino por {hs2_ng_cam_mark_hold} s para revelá-lo a todos por 5 s. Você fica parado enquanto assiste.", name_es="2 - cámaras de seguridad", desc_es="Mantén pulsado para colocar una cámara en una pared o en el suelo, hasta {hs2_ng_cam_count}. Pulsa para abrir el monitor: Q/E cambian de cámara, el ratón controla la vista y 2 sale. Mantén R sobre un asesino durante {hs2_ng_cam_mark_hold} s para revelarlo a todos durante 5 s. No te mueves mientras miras.", bind="hs2_key_pill_2" },
            { slot=3, name="3 - вспышка фонаря", desc="Ослепляет киллеров в луче: конус {hs2_ng_flash_cone}°, дальность {hs2_ng_flash_range} юнитов, без стены между вами. Ослепление {hs2_ng_flash_blind} сек. КД {hs2_ng_flash_cd} сек.", name_en="3 - flashlight burst", desc_en="Blinds killers in a {hs2_ng_flash_cone}° cone up to {hs2_ng_flash_range} units away without a wall between you. Blind lasts {hs2_ng_flash_blind} sec. Cooldown {hs2_ng_flash_cd} sec.", name_pt="3 - clarão da lanterna", desc_pt="Cega os assassinos no feixe: cone de {hs2_ng_flash_cone}°, alcance de {hs2_ng_flash_range} unidades, sem paredes entre vocês. A cegueira dura {hs2_ng_flash_blind} s. Recarga: {hs2_ng_flash_cd} s.", name_es="3 - destello de linterna", desc_es="Ciega a los asesinos en el cono de {hs2_ng_flash_cone}° y hasta {hs2_ng_flash_range} unidades, sin paredes entre tú y ellos. La ceguera dura {hs2_ng_flash_blind} s. Recarga: {hs2_ng_flash_cd} s.", bind="hs2_key_pill_3" },
        }
    },
    killer_pumpkin_rabbit = {
        id = "Pumpkin_Rabbit",
        role = "killer",
        name = "Pumpkin Rabbit",
        name_en = "Pumpkin Rabbit",
        name_pt = "Coelho Abóbora",
        name_es = "Conejo Calabaza",
        model = "models/birdlecandles/pumpkinrabbit.mdl",
        pill = "pill_pumpkinrabbitmod",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 1500,
        desc = "Говорят, от него уж очень дурно пахнет.",
        desc_en = "Rumour has it he smells awful.",
        desc_pt = "Dizem que ele tem um cheiro horrível.",
        desc_es = "Dicen que huele fatal.",
        abilities = {
            { name="ПКМ - чутьё добычи", desc="Подсвечивает всех живых выживших на 8 сек. Первые 3 сек движение сильно замедлено. КД 45 сек.", name_en="RMB - prey sense", desc_en="Reveal all living survivors for 8 sec. Movement is slowed during the first 3 sec. Cooldown 45 sec.", name_pt="BD - sentido de presa", desc_pt="Revela todos os sobreviventes vivos por 8 s. O movimento fica mais lento nos primeiros 3 s. Recarga de 45 s.", name_es="CD - sentido de presa", desc_es="Revela a todos los supervivientes vivos durante 8 s. El movimiento se ralentiza durante los primeros 3 s. Recarga de 45 s." },
            { name="R - жуткий смех", desc="Проигрывает смех, который слышат игроки поблизости.", name_en="R - creepy laugh", desc_en="Plays a laugh heard by nearby players.", name_pt="R - risada sinistra", desc_pt="Reproduz uma risada que os jogadores próximos podem ouvir.", name_es="R - risa siniestra", desc_es="Reproduce una risa que pueden oír los jugadores cercanos.", bind="hs2_key_pill_r" },
        }
    },
    killer_nosey = {
        id = "Nosey",
        role = "killer",
        name = "Nosey",
        name_en = "Nosey",
        name_pt = "Nosey",
        name_es = "Nosey",
        model = "models/gentoi/walterfiles/nosey.mdl",
        pill = "pill_gentoi_nosey",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 1000,
        desc = "Тихий мерзавец, зато пугать умеет.",
        desc_en = "A quiet little bastard who knows how to scare you.",
        desc_pt = "Um desgraçado quieto que sabe dar um susto.",
        desc_es = "Un cabrón silencioso que sabe dar un buen susto.",
        abilities = {
            { name="1 - эхолокация", desc="Подсвечивает живых выживших сквозь стены на 7 сек. КД 21 сек.", name_en="1 - echolocation", desc_en="Highlights living survivors through walls for 7 sec. Cooldown 21 sec.", name_pt="1 - ecolocalização", desc_pt="Destaca os sobreviventes vivos através das paredes por 7 s. Recarga: 21 s.", name_es="1 - ecolocalización", desc_es="Resalta a los supervivientes vivos a través de las paredes durante 7 s. Recarga: 21 s.", bind="hs2_key_pill_1" },
        }
    },
    killer_bendy_redrawn = {
        id = "Bendy_RedRawn",
        role = "killer",
        name = "Bendy RedRawn",
        name_en = "Bendy RedRawn",
        name_pt = "Bendy RedRawn",
        name_es = "Bendy RedRawn",
        model = "models/gentoi/anologhorror/redrawn_bendy.mdl",
        pill = "PIll_redrawnBendy_ah",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 3500,
        desc = "Чернильный нечистый. И какой!",
        desc_en = "An inky menace. And what a menace!",
        desc_pt = "Uma ameaça de tinta. E que ameaça!",
        desc_es = "Una amenaza de tinta. ¡Y menuda amenaza!",
        abilities = {
            { name="1 - чернильный портал", desc="Ставит портал на стену. До 10 порталов, не ближе 300 юнитов друг к другу. КД 7 сек.", name_en="1 - ink portal", desc_en="Places a portal on a wall. Up to 10, at least 300 units apart. Cooldown 7 sec.", name_pt="1 - portal de tinta", desc_pt="Coloca um portal na parede. Até 10, a pelo menos 300 unidades de distância. Recarga: 7 s.", name_es="1 - portal de tinta", desc_es="Coloca un portal en una pared. Hasta 10, separados por al menos 300 unidades. Recarga: 7 s.", bind="hs2_key_pill_1" },
            { name="E - переход", desc="Рядом с порталом уходит в чернила и выходит из другого своего портала.", name_en="E - portal travel", desc_en="Near a portal, dive into the ink and emerge from another portal.", name_pt="E - viagem entre portais", desc_pt="Perto de um portal, mergulha na tinta e sai de outro portal seu.", name_es="E - viaje entre portales", desc_es="Cerca de un portal, te sumerges en la tinta y sales de otro de tus portales.", bind="hs2_key_pill_e" },
            { name="2 - картонный двойник", desc="Ставит картонного Бенди, до 3 штук. Наступивший выживший застревает и замедляется на {hs2_bendy_slow_time} сек. КД 7 сек.", name_en="2 - cardboard decoy", desc_en="Places a cardboard Bendy, up to 3. A survivor who steps on it is stuck and slowed for {hs2_bendy_slow_time} sec. Cooldown 7 sec.", name_pt="2 - dublê de papelão", desc_pt="Coloca um Bendy de papelão, até 3. O sobrevivente que pisar nele fica preso e lento por {hs2_bendy_slow_time} s. Recarga: 7 s.", name_es="2 - señuelo de cartón", desc_es="Coloca un Bendy de cartón, hasta 3. El superviviente que lo pise queda atrapado y ralentizado durante {hs2_bendy_slow_time} s. Recarga: 7 s.", bind="hs2_key_pill_2" },
            { name="3 - чернильная хватка", desc="Притягивает выживших перед собой. Базовая дальность зоны {hs2_bendy_pull_range} юнитов, КД 10 сек.", name_en="3 - ink grasp", desc_en="Pull survivors in front of you. Base reach {hs2_bendy_pull_range} units, cooldown 10 sec.", name_pt="3 - garras de tinta", desc_pt="Puxa sobreviventes à sua frente. Alcance base de {hs2_bendy_pull_range} unidades, recarga de 10 s.", name_es="3 - agarre de tinta", desc_es="Atrae a los supervivientes que tienes delante. Alcance base de {hs2_bendy_pull_range} unidades, recarga de 10 s.", bind="hs2_key_pill_3" },
            { name="R - фиксация камеры", desc="Включает или выключает фиксацию камеры за плечом.", name_en="R - shift lock", desc_en="Toggles the over-the-shoulder camera lock.", name_pt="R - trava da câmera", desc_pt="Ativa ou desativa a fixação da câmera sobre o ombro.", name_es="R - bloqueo de cámara", desc_es="Alterna la cámara fija sobre el hombro.", bind="hs2_key_pill_r" },
        }
    },
    killer_locust = {
        id = "The_Locust",
        role = "killer",
        name = "Locust",
        name_en = "Locust",
        name_pt = "Locust",
        name_es = "Locust",
        model = "models/gentoi/anologhorror/locust.mdl",
        pill = "PIll_locust_ah",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 2500,
        desc = "Locust из аналогового хоррора ставит телевизоры и перемещается через помехи. Выжившие рядом с телевизором подсвечиваются.",
        desc_en = "Locust from analog horror plants TVs and travels through the static. Survivors near a TV are highlighted.",
        desc_pt = "Locust, do terror analógico, instala televisores e viaja pela estática. Sobreviventes perto de uma TV ficam destacados.",
        desc_es = "Locust, del terror analógico, coloca televisores y viaja a través de la estática. Los supervivientes cerca de un televisor quedan resaltados.",
        abilities = {
            { name="1 - телевизор", desc="Ставит телевизор, до 7 штук. Выжившие в 350 юнитах от него подсвечиваются на 5 сек. КД 5 сек.", name_en="1 - static trap", desc_en="Places a TV, up to 7. Survivors within 350 units are highlighted for 5 sec. Cooldown 5 sec.", name_pt="1 - armadilha estática", desc_pt="Coloca uma TV, até 7. Sobreviventes a uma distância de até 350 unidades são destacados por 5 s. Recarga: 5 s.", name_es="1 - trampa de estática", desc_es="Coloca un televisor, hasta 7. Los supervivientes a 350 unidades o menos quedan resaltados durante 5 s. Recarga: 5 s.", bind="hs2_key_pill_1" },
            { name="2 - переход по эфиру", desc="Уходит в помехи и выходит из любого своего телевизора. Нужен хотя бы один телевизор. КД 30 сек.", name_en="2 - static travel", desc_en="Goes into the static and emerges from any of your TVs. Requires at least one TV. Cooldown 30 sec.", name_pt="2 - viagem estática", desc_pt="Entra na estática e sai de qualquer uma das suas TVs. É preciso ter pelo menos uma TV. Recarga: 30 s.", name_es="2 - viaje estático", desc_es="Entra en la estática y sale de cualquiera de tus televisores. Necesitas al menos un televisor. Recarga: 30 s.", bind="hs2_key_pill_2" },
        }
    },
    killer_rachel = {
        id = "The_Witch_Sheep",
        role = "killer",
        name = "The witch Sheep",
        name_ru = "The Witch Sheep",
        name_en = "The Witch Sheep",
        name_pt = "A Ovelha Bruxa",
        name_es = "La Oveja Bruja",
        model = "models/gentoi/anologhorror/rachel.mdl",
        pill = "PIll_rachel_ah",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 1500,
        desc = "Вонючая овца пахнет кроличьими яйцами. Фу!",
        desc_en = "A stinky sheep that smells like the rabbit's eggs. Ew!",
        desc_pt = "Uma ovelha fedida com cheiro dos ovos do coelho. Eca!",
        desc_es = "Una oveja apestosa que huele a los huevos del conejo. ¡Puaj!",
        abilities = {
            { name="ПКМ - овечье чутьё", desc="Видит выживших сквозь стены 10 сек. КД 45 сек.", name_en="RMB - sheep sense", desc_en="Sees survivors through walls for 10 sec. Cooldown 45 sec.", name_pt="BD - faro de ovelha", desc_pt="Vê sobreviventes através das paredes por 10 s. Recarga: 45 s.", name_es="CD - olfato de oveja", desc_es="Ve a los supervivientes a través de las paredes durante 10 s. Recarga: 45 s." },
        }
    },
    killer_bon_withered = {
        id = "The_Withered_Bon",
        role = "killer",
        name = "The Withered Bon",
        name_en = "The Withered Bon",
        name_pt = "Bon Ressequido",
        name_es = "Bon Marchito",
        model = "models/gentoi/walterfiles/witheredbon.mdl",
        pill = "PIll_bon_ds_withered",
        climb = true, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 2000,
        desc = "Искажённый Bon. 1 — форма сущности, V — тело-щит, R — камера, T — голос.",
        desc_en = "A distorted Bon. 1 is Entity Form, V is Body Shield, R is the camera, and T plays a voice line.",
        desc_pt = "Um Bon distorcido. 1 é Forma de Entidade, V é Escudo de Corpo, R é a câmera e T reproduz uma fala.",
        desc_es = "Un Bon distorsionado. 1 es Forma de Entidad, V es Escudo Corporal, R es la cámara y T reproduce una línea de voz.",
        abilities = {
            { name="1 - форма сущности", desc="На 20 сек оставляет тело и бродит сущностью. Касание выжившего возвращает тебя, подсвечивает жертву и делает шаги тихими. Повторное нажатие возвращает раньше. КД 25 сек, без касания — 15 сек.", name_en="1 - entity form", desc_en="Leave your body and roam as an entity for 20 sec. Touching a survivor returns you, highlights them and silences your steps. Press again to return early. Cooldown 25 sec, or 15 without a touch.", name_pt="1 - forma de entidade", desc_pt="Por 20 s, deixa o corpo e vagueia como entidade. Tocar um sobrevivente faz você voltar, destaca a vítima e silencia seus passos. Pressione novamente para voltar antes. Recarga: 25 s; sem tocar em ninguém, 15 s.", name_es="1 - forma de entidad", desc_es="Durante 20 s, abandonas tu cuerpo y vagas como una entidad. Tocar a un superviviente te hace volver, lo resalta y silencia tus pasos. Pulsa de nuevo para volver antes. Recarga: 25 s, o 15 s si no tocas a nadie.", bind="hs2_key_pill_1" },
            { name="V - тело-щит", desc="Нажми, чтобы поднять труп рядом и нести его без удержания кнопки. Пока несёшь тело, обычное оглушение и шокер не действуют; Траппер и Ангел — исключения. После 2–3 попаданий щит падает. Повторный V бросает труп и запускает КД 12 сек; рядом с выжившим ты ещё и 2 сек не можешь бежать.", name_en="V - body shield", desc_en="Press to lift a nearby body and carry it without holding the key. The body blocks normal stun and taser, except Trapper and Angel. It drops after 2–3 hits. Press V again to drop it and start a 12 sec cooldown; near survivors you also cannot sprint for 2 sec.", name_pt="V - escudo de corpo", desc_pt="Pressione para levantar um corpo próximo e carregá-lo sem segurar a tecla. O corpo bloqueia o atordoamento normal e o taser, exceto quando usados pelo Armadilheiro ou pelo Anjo. Ele cai após 2–3 acertos. Pressione V novamente para soltá-lo e iniciar uma recarga de 12 s; perto de sobreviventes, você também não pode correr por 2 s.", name_es="V - escudo corporal", desc_es="Pulsa para levantar un cuerpo cercano y llevarlo sin mantener la tecla. El cuerpo bloquea el aturdimiento normal y el táser, salvo los del Trampero y el Ángel. Cae tras 2–3 impactos. Pulsa V de nuevo para soltarlo e iniciar una recarga de 12 s; cerca de supervivientes tampoco puedes correr durante 2 s.", bind="hs2_key_pill_pickup" },
            { name="R - камера Бона", desc="Включает или выключает фиксацию камеры за плечом.", name_en="R - Bon camera", desc_en="Toggles the over-the-shoulder camera lock.", name_pt="R - câmera do Bon", desc_pt="Ativa ou desativa a fixação da câmera sobre o ombro.", name_es="R - cámara de Bon", desc_es="Activa o desactiva la cámara fija sobre el hombro.", bind="hs2_key_pill_r" },
            { name="T - голос Бона", desc="Проигрывает случайную фразу Бона.", name_en="T - Bon voice", desc_en="Plays a random Bon voice line.", name_pt="T - voz do Bon", desc_pt="Reproduz uma fala aleatória do Bon.", name_es="T - voz de Bon", desc_es="Reproduce una línea de voz aleatoria de Bon.", bind="hs2_key_pill_t" },
        }
    },
    killer_aka_manto = {
        id = "The_Aka_Manto",
        role = "killer",
        name = "The Aka Manto",
        name_ru = "Aka Manto",
        name_en = "Aka Manto",
        name_pt = "Aka Manto",
        name_es = "Aka Manto",
        model = "models/astolfo_alter/chillasarts/akamanto/aka_mantov3.mdl",
        pill = "pill_pakamanto",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 2000,
        desc = "Цок-цок-цок. Прыг-скок. Теперь меня не видно!",
        desc_en = "Clack, clack, clack. Hop, hop. Now you can't see me!",
        desc_pt = "Toc, toc, toc. Pulo daqui e dali. Agora você não me vê!",
        desc_es = "Toc, toc, toc. Un salto, otro salto. ¡Ahora no me ves!",
        abilities = {
            { name="ПКМ - бесшумная охота", desc="На 20 сек становишься почти невидимым и тихим, скорость около 50 км/ч. Повторное ПКМ заканчивает раньше. КД 30 сек.", name_en="RMB - silent stalk", desc_en="Become nearly invisible and silent for 20 sec at about 50 km/h. Press RMB again to end early. Cooldown 30 sec.", name_pt="BD - caça silenciosa", desc_pt="Por 20 s, você fica quase invisível e silencioso, a cerca de 50 km/h. Pressione BD novamente para encerrar antes. Recarga: 30 s.", name_es="CD - acecho silencioso", desc_es="Durante 20 s, te vuelves casi invisible y silencioso, a unos 50 km/h. Pulsa CD de nuevo para terminar antes. Recarga: 30 s." },
        }
    },
    killer_Ao_Oni = {
        id = "Ao_Oni",
        role = "killer",
        name = "The Ao Oni",
        name_ru = "Ao Oni",
        name_en = "Ao Oni",
        name_pt = "O Ao Oni",
        name_es = "El Ao Oni",
        model = "models/noodles/pillarchase2/aooni.mdl",
        pill = "pill_onimod",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 3500,
        desc = "0_0 - -_-",
        desc_en = "0_0 - -_-",
        desc_pt = "0_0 - -_-",
        desc_es = "0_0 - -_-",
        abilities = {
            { name="ПКМ - зрение Они", desc="Замирает на 4 сек, затем видит выживших сквозь стены 4.5 сек. КД 45 сек.", name_en="RMB - Oni vision", desc_en="Stand still for 4 sec, then see survivors through walls for 4.5 sec. Cooldown 45 sec.", name_pt="BD - visão de Oni", desc_pt="Fica imóvel por 4 s e depois vê sobreviventes através das paredes por 4,5 s. Recarga: 45 s.", name_es="CD - visión de Oni", desc_es="Se queda inmóvil durante 4 s y luego ve a los supervivientes a través de las paredes durante 4,5 s. Recarga: 45 s." },
            { name="R - облик выжившего", desc="Копирует облик живого выжившего. Нажми ещё раз, чтобы вернуться в свою форму. Ты замираешь на {hs2_oni_exit_root} сек и оглушаешь выживших в пределах {hs2_oni_exit_radius} юнитов на {hs2_oni_exit_stun} сек. КД 15 сек.", name_en="R - survivor disguise", desc_en="Copy a living survivor's appearance. Press again to return to your own form. You stand still for {hs2_oni_exit_root} sec and stun survivors within {hs2_oni_exit_radius} units for {hs2_oni_exit_stun} sec. Cooldown 15 sec.", name_pt="R - disfarce de sobrevivente", desc_pt="Copia a aparência de um sobrevivente vivo. Pressione novamente para voltar à sua forma. Você fica imóvel por {hs2_oni_exit_root} s e atordoa sobreviventes em um raio de {hs2_oni_exit_radius} unidades por {hs2_oni_exit_stun} s. Recarga: 15 s.", name_es="R - disfraz de superviviente", desc_es="Copias la apariencia de un superviviente vivo. Pulsa de nuevo para volver a tu forma. Te quedas inmóvil {hs2_oni_exit_root} s y aturdes a los supervivientes en un radio de {hs2_oni_exit_radius} unidades durante {hs2_oni_exit_stun} s. Recarga: 15 s.", bind="hs2_key_pill_r" },
        }
	},
    killer_Sonic_EXE = {
        id = "Sonic_EXE",
        role = "killer",
        name = "EXE",
        name_en = "EXE",
        name_pt = "EXE",
        name_es = "EXE",
        model = "models/meyou/meyouva/exe.mdl",
        pill = "pill_exemod",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 3500,
        desc = "Ёжик. Крутой ёжик.",
        desc_en = "A hedgehog. A cool hedgehog.",
        desc_pt = "Um ouriço. Um ouriço maneiro.",
        desc_es = "Un erizo. Un erizo molón.",
        abilities = {
            { name="ПКМ - рывок EXE", desc="1.7 сек рвёшься вперёд около 50 км/ч и хватаешь выжившего на пути. КД 17 сек.", name_en="RMB - EXE dash", desc_en="Dash forward at about 50 km/h for 1.7 sec and grab a survivor in the way. Cooldown 17 sec.", name_pt="BD - arrancada EXE", desc_pt="Por 1,7 s, você avança a cerca de 50 km/h e agarra um sobrevivente no caminho. Recarga: 17 s.", name_es="CD - embestida EXE", desc_es="Durante 1,7 s, te lanzas hacia delante a unos 50 km/h y agarras a un superviviente en el camino. Recarga: 17 s." },
            { name="R - шипастая могила", desc="Ставит ловушку на 3 мин. Задевший её выживший застревает на 2 сек и получает урон, а EXE ускоряется.", name_en="R - thorny grave", desc_en="Places a trap for 3 min. A survivor who triggers it is stuck for 2 sec and takes damage, while EXE gains speed.", name_pt="R - túmulo espinhoso", desc_pt="Coloca uma armadilha por 3 min. O sobrevivente que a acionar fica preso por 2 s, sofre dano e o EXE ganha velocidade.", name_es="R - tumba de espinas", desc_es="Coloca una trampa durante 3 min. El superviviente que la active queda atrapado durante 2 s, recibe daño y EXE gana velocidad.", bind="hs2_key_pill_r" },
            { name="Пульс добычи", passive=true, desc="Каждые {hs2_exe_wh_interval} сек видит выживших сквозь стены {hs2_exe_wh_time} сек.", name_en="Prey pulse", desc_en="Every {hs2_exe_wh_interval} sec, see survivors through walls for {hs2_exe_wh_time} sec.", name_pt="Pulso de presas", desc_pt="A cada {hs2_exe_wh_interval} s, vê sobreviventes através das paredes por {hs2_exe_wh_time} s.", name_es="Pulso de presas", desc_es="Cada {hs2_exe_wh_interval} s, ves a los supervivientes a través de las paredes durante {hs2_exe_wh_time} s." },
        }
	},
    killer_EYX = {
        id = "Sonic_EYX",
        role = "killer",
        name = "EYX",
        name_en = "EYX",
        name_pt = "EYX",
        name_es = "EYX",
        model = "models/pheonix/pheonixfinch/eyxnew.mdl",
        pill = "pill_EYXmod",
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 3000,
        desc = "Ёжик. Большой ёжик.",
        desc_en = "A hedgehog. A big hedgehog.",
        desc_pt = "Um ouriço. Um ouriço grande.",
        desc_es = "Un erizo. Un erizo grande.",
        abilities = {
            { name="ПКМ - призрак", desc="Становишься невидимым и быстрым. Повторное ПКМ возвращает тебя со скримером по выжившим перед собой. КД 20 сек.", name_en="RMB - ghost mode", desc_en="Turn invisible and fast. Press RMB again to return with a jumpscare at survivors in front. Cooldown 20 sec.", name_pt="BD - modo fantasma", desc_pt="Você fica invisível e rápido. Pressionar BD novamente faz você voltar com um susto para os sobreviventes à sua frente. Recarga: 20 s.", name_es="CD - modo fantasma", desc_es="Te vuelves invisible y rápido. Pulsar CD de nuevo te hace regresar con un susto para los supervivientes que tienes delante. Recarga: 20 s." },
            { name="Пробел - теневой прыжок", desc="После замаха прыгаешь вперёд. Каждый задетый выживший получает {hs2_eyx_leap_damage} урона один раз за прыжок. Стены и закрытые двери защищают. Радиус {hs2_eyx_leap_radius} юнитов, КД 20 сек.", name_en="Space - shadow leap", desc_en="After a wind-up, leap forward. Each survivor takes {hs2_eyx_leap_damage} damage once per leap. Walls and closed doors provide cover. Radius {hs2_eyx_leap_radius} units, cooldown 20 sec.", name_pt="Espaço - salto sombrio", desc_pt="Após a preparação, salte para a frente. Cada sobrevivente recebe {hs2_eyx_leap_damage} de dano uma vez por salto. Paredes e portas fechadas protegem. Raio de {hs2_eyx_leap_radius} unidades, recarga de 20 s.", name_es="Espacio - salto sombrío", desc_es="Tras prepararte, saltas hacia delante. Cada superviviente recibe {hs2_eyx_leap_damage} de daño una vez por salto. Las paredes y puertas cerradas protegen. Radio de {hs2_eyx_leap_radius} unidades, recarga de 20 s." },
        }
	},
    killer_ignited_bonnie = {
        id = "Ignited_Bonnie",
        role = "killer",
        name = "Ignited Bonnie",
        name_en = "Ignited Bonnie",
        name_pt = "Bonnie em Chamas",
        name_es = "Bonnie Ardiente",
        model = "models/gentoi/anologhorror/ignitedbonnie.mdl",
        pill = "pill_gentoi_ignitedbonnie",
        climb = false,
        price = 2500,
        desc = "Обгоревший кролик из подвала. Если глаза мигают, он рядом.",
        desc_en = "A burnt rabbit from the basement. If his eyes flicker, he's close.",
        desc_pt = "Um coelho queimado que veio do porão. Se os olhos dele piscarem, ele está perto.",
        desc_es = "Un conejo quemado que salió del sótano. Si le parpadean los ojos, está cerca.",
        abilities = {
            { name="R - огненный рывок", desc="Бежит {hs2_bonnie_rush_kmh} км/ч {hs2_bonnie_rush_time} сек. КД {hs2_bonnie_rush_cd} сек.", name_en="R - blazing rush", desc_en="Run at {hs2_bonnie_rush_kmh} km/h for {hs2_bonnie_rush_time} sec. Cooldown {hs2_bonnie_rush_cd} sec.", name_pt="R - arrancada de fogo", desc_pt="Corre a {hs2_bonnie_rush_kmh} km/h por {hs2_bonnie_rush_time} s. Recarga: {hs2_bonnie_rush_cd} s.", name_es="R - embestida ardiente", desc_es="Corres a {hs2_bonnie_rush_kmh} km/h durante {hs2_bonnie_rush_time} s. Recarga: {hs2_bonnie_rush_cd} s.", bind="hs2_key_pill_r" },
            { name="Пробел - сбой", desc="Проигрывает глитч-звук, который слышат игроки поблизости. КД 4 сек.", name_en="Space - glitch sound", desc_en="Plays a glitch sound heard by nearby players. Cooldown 4 sec.", name_pt="Espaço - som de falha", desc_pt="Reproduz um som de falha que os jogadores próximos podem ouvir. Recarga: 4 s.", name_es="Espacio - sonido glitch", desc_es="Reproduce un sonido de fallo que pueden oír los jugadores cercanos. Recarga: 4 s." },
        }
    },
    killer_herobrine = {
        id = "Herobrine",
        role = "killer",
        name = "Herobrine",
        name_en = "Herobrine",
        name_pt = "Herobrine",
        name_es = "Herobrine",
        model = "models/redimated/herobrine.mdl",
        pill = "rpp_herobrine",
        climb = false,
        price = 3000,
        desc = "Тень в тумане. ПКМ — спектральное зрение, R — туманный плащ, пассивно видит контуры игроков.",
        desc_en = "A shadow in the fog. RMB is Spectral Sight, R is Fog Cloak, and player outlines are visible passively.",
        desc_pt = "Uma sombra na neblina. BD é Visão Espectral, R é Manto de Névoa e os contornos dos jogadores aparecem passivamente.",
        desc_es = "Una sombra en la niebla. CD es Visión Espectral, R es Capa de Niebla y los contornos de los jugadores se ven de forma pasiva.",
        icon = "",
        abilities = {
            { name="ПКМ - спектральное зрение", desc="Останавливает тебя и подсвечивает всех живых выживших. По умолчанию действует 5,5 сек, КД 46 сек.", name_en="RMB - spectral sight", desc_en="Root yourself and reveal all living survivors. Default duration 5.5 sec, cooldown 46 sec.", name_pt="BD - visão espectral", desc_pt="Você fica imóvel e revela todos os sobreviventes vivos. Por padrão, dura 5,5 s e recarrega em 46 s.", name_es="CD - visión espectral", desc_es="Te quedas inmóvil y revelas a todos los supervivientes vivos. Dura 5,5 s y se recarga en 46 s por defecto." },
            { name="R - туманный плащ", desc="Даёт невидимость и полёт к выжившим. Клавиша 1 работает так же. КД задаётся настройками пилла.", name_en="R - fog cloak", desc_en="Grants invisibility and flight toward survivors. Key 1 works too. Cooldown comes from pill settings.", name_pt="R - manto de névoa", desc_pt="Concede invisibilidade e voo em direção aos sobreviventes. A tecla 1 também funciona. A recarga vem das configurações do pill.", name_es="R - capa de niebla", desc_es="Otorga invisibilidad y vuelo hacia los supervivientes. La tecla 1 también funciona. La recarga depende de los ajustes del pill.", bind="hs2_key_pill_r" },
            { name="Туманные глаза", passive=true, desc="Пассивно показывает контуры игроков в тумане.", name_en="Fog eyes", desc_en="Passively outlines players in the fog.", name_pt="Olhos da névoa", desc_pt="Mostra passivamente os contornos dos jogadores na neblina.", name_es="Ojos de niebla", desc_es="Muestra de forma pasiva los contornos de los jugadores en la niebla." },
        }
    },
    killer_indoraptor = {
        id = "Indoraptor",
        role = "killer",
        name = "Indoraptor",
        name_en = "Indoraptor",
        name_pt = "Indoraptor",
        name_es = "Indoraptor",
        model = "models/indoraptor/indoraptor.mdl",
        pill = "pill_indo",
        climb = false,
        price = 3500,
        desc = "Хищник из тени. ЛКМ — удар, R — эхо рыка, 3 — тепловое зрение.",
        desc_en = "A predator from the shadows. LMB attacks, R echoes a roar, and 3 toggles thermal vision.",
        desc_pt = "Um predador das sombras. BE ataca, R ecoa um rugido e 3 alterna a visão térmica.",
        desc_es = "Un depredador de las sombras. CI ataca, R hace eco con un rugido y 3 activa o desactiva la visión térmica.",
        icon = "",
        abilities = {
            { name="ЛКМ - разрывающий удар", desc="Захватывает ближайшего выжившего в радиусе атаки.", name_en="LMB - rending attack", desc_en="Grabs the nearest survivor within attack range.", name_pt="BE - golpe dilacerante", desc_pt="Agarra o sobrevivente mais próximo dentro do alcance do ataque.", name_es="CI - ataque desgarrador", desc_es="Agarra al superviviente más cercano dentro del alcance del ataque." },
            { name="R - эхо рыка", slot=2, desc="Рык на 5 сек раскрывает живых выживших в пределах 3500 юнитов на момент рыка. КД 30 сек.", name_en="R - echoing roar", desc_en="The roar reveals living survivors within 3500 units for 5 seconds. Cooldown 30 seconds.", name_pt="R - eco de rugido", desc_pt="O rugido revela os sobreviventes vivos a até 3500 unidades por 5 s. Recarga de 30 s.", name_es="R - eco de rugido", desc_es="El rugido revela a los supervivientes vivos a menos de 3500 unidades durante 5 s. Recarga de 30 s.", bind="hs2_key_pill_r" },
            { name="3 - тепловое зрение", desc="Включает тепловое зрение. Повторное нажатие выключает его.", name_en="3 - thermal vision", desc_en="Toggles thermal vision on or off.", name_pt="3 - visão térmica", desc_pt="Ativa a visão térmica. Pressione novamente para desativar.", name_es="3 - visión térmica", desc_es="Activa la visión térmica. Pulsa de nuevo para desactivarla.", bind="hs2_key_pill_3" },
        }
    },
    killer_default = {
        id = "killer_default",
        role = "killer",
        name = "Bon The Rabbit",
        name_ru = "Bon the Rabbit",
        name_en = "Bon the Rabbit",
        name_pt = "Bon, o Coelho",
        name_es = "Bon el Conejo",
        model = "models/gentoi/walterfiles/bon.mdl", -- запасная модель, если базы пиллов нет
        pill = "pill_bonmod", -- тип пилла из аддона, ВСЕГДА в кавычках
        climb = false, -- сам пилл не лазает: ползание по стене на зажатой ПКМ
        price = 0,
        desc = "Кролик из «Walten Files». R — голос. Кровавый след после убийства и активный Кровавый нюх раскрывают ближайшего выжившего; оба используют общий откат.",
        desc_en = "The rabbit from Walten Files. R plays a voice line. Blood Echo after a kill and the active Blood Scent reveal the nearest survivor and share a cooldown.",
        desc_pt = "O coelho de Walten Files. R toca uma fala. O Eco de Sangue após uma morte e o Faro Sangrento ativo revelam o sobrevivente mais próximo e compartilham uma recarga.",
        desc_es = "El conejo de Walten Files. R reproduce una línea de voz. Eco de Sangre tras una muerte y Olfato de Sangre activo revelan al superviviente más cercano y comparten una recarga.",
        icon = "", -- сюда: "hs2/icons/bon"
        abilities = {
            { name="R - голос кролика", desc="Проигрывает случайную фразу Бона. Без урона и КД.", name_en="R - rabbit voice", desc_en="Plays a random Bon voice line. No damage or cooldown.", name_pt="R - voz do coelho", desc_pt="Reproduz uma fala aleatória do Bon. Sem dano ou recarga.", name_es="R - voz del conejo", desc_es="Reproduce una línea de voz aleatoria de Bon. Sin daño ni recarga.", bind="hs2_key_pill_r" },
            { slot=2, name="2 - кровавый нюх", desc="Раскрывает ближайшего выжившего в радиусе 1200 юнитов на 3 сек. Два заряда за раунд, КД 40 сек. В Double Trouble один заряд и КД 55 сек, в LMS недоступно. Общий откат с Кровавым следом.", name_en="2 - blood scent", desc_en="Reveals the nearest survivor within 1200 units for 3 sec. Two charges per round, 40 sec cooldown. Double Trouble: one charge and 55 sec cooldown; unavailable in LMS. Shares cooldown with Blood Echo.", name_pt="2 - faro sangrento", desc_pt="Revela o sobrevivente mais próximo em até 1200 unidades por 3 s. Duas cargas por rodada, recarga de 40 s. Double Trouble: uma carga e recarga de 55 s; indisponível no LMS. Recarga compartilhada com Eco de Sangue.", name_es="2 - olfato de sangre", desc_es="Revela al superviviente más cercano dentro de 1200 unidades durante 3 s. Dos cargas por ronda, recarga de 40 s. Double Trouble: una carga y recarga de 55 s; no disponible en LMS. Comparte recarga con Eco de Sangre.", bind="hs2_key_pill_2" },
            { name="Кровавый след", passive=true, desc="После убийства один ближайший выживший в радиусе 1800 юнитов подсвечивается на 2 сек. Внутренний КД 30 сек.", name_en="Blood Echo", desc_en="After a kill, the nearest survivor within 1800 units is highlighted for 2 sec. Internal 30 sec cooldown.", name_pt="Eco de Sangue", desc_pt="Após matar um sobrevivente, o sobrevivente mais próximo, dentro de um raio de 1800 unidades, é destacado por 2 s. Recarga interna de 30 s.", name_es="Eco de Sangre", desc_es="Tras matar a un superviviente, el superviviente más cercano dentro de un radio de 1800 unidades queda resaltado durante 2 s. Recarga interna de 30 s." },
        }
    },
    killer_michael_myers = {
        id = "Michael_Myers",
        role = "killer",
        name = "Michael Myers",
        name_en = "Michael Myers",
        name_pt = "Michael Myers",
        name_es = "Michael Myers",
        model = "models/player/myers_classic/myers_classic.mdl",
        noPill = true, -- SWEP-киллер: нож и все системы выдаёт набор (addons/pack5_michael_myers), костюм-пилл не нужен
        climb = false,
        price = 1000,
        candyCost = true,
        eventOnly = true,
        desc = "Тень Хэллоуина. Покупается за 1000 конфет во время ивента. F — хватка, R — меню оружия, СКМ — чутьё убийцы, E у объекта — казнь, Z/X/C — способности.",
        desc_en = "Halloween's shadow. Costs 1000 candy during the event. F — grab, R — weapon menu, MMB — Killer Sense, E near a prop — execution, Z/X/C — abilities.",
        desc_pt = "A sombra do Halloween. Custa 1000 doces durante o evento. F — agarrar, R — menu de armas, Scroll — Sentido do Assassino, E perto de um objeto — execução, Z/X/C — habilidades.",
        desc_es = "La sombra de Halloween. Cuesta 1000 caramelos durante el evento. F — agarrar, R — menú de armas, Rueda — Sentido del Asesino, E cerca de un objeto — ejecución, Z/X/C — habilidades.",
        icon = "",
        abilities = {
            { name="F - хватка", desc="Схватывает выжившего рядом. Повторное F отпускает его и открывает казни.", name_en="F - grab", desc_en="Grab a nearby survivor. Press F again to release them and unlock executions.", name_pt="F - agarrar", desc_pt="Agarra um sobrevivente próximo. Pressione F novamente para soltá-lo e liberar as execuções.", name_es="F - agarrar", desc_es="Agarra a un superviviente cercano. Pulsa F de nuevo para soltarlo y desbloquear las ejecuciones." },
            { name="R - оружие", desc="Открывает выбор ножа, топора, топорика, кирки или вил. Повторное R закрывает меню.", name_en="R - weapon menu", desc_en="Open the knife, hatchet, axe, pickaxe or pitchfork menu. Press R again to close it.", name_pt="R - menu de armas", desc_pt="Abre o menu com faca, machadinha, machado, picareta ou forcado. Pressione R novamente para fechar.", name_es="R - menú de armas", desc_es="Abre el menú de cuchillo, hacha pequeña, hacha, pico u horquilla. Pulsa R de nuevo para cerrarlo." },
            { name="ЛКМ / ПКМ - удары", desc="ЛКМ — быстрый удар, ПКМ — сильный. У топорика и вил удержание ПКМ прицеливается, отпускание бросает оружие.", name_en="LMB / RMB - attacks", desc_en="LMB is a quick attack, RMB a heavy attack. Hold RMB with the hatchet or pitchfork to aim; release to throw.", name_pt="BE / BD - ataques", desc_pt="BE é um ataque rápido; BD, um ataque forte. Com a machadinha ou o forcado, segure BD para mirar e solte para arremessar.", name_es="CI / CD - ataques", desc_es="CI es un ataque rápido y CD uno fuerte. Con el hacha pequeña o la horquilla, mantén CD para apuntar y suelta para lanzar." },
            { name="ПКМ с жертвой - казни", desc="Открывает меню казней: оружие, руки, Bloodthirst и финишёры. Всего 68 вариантов.", name_en="RMB with victim - executions", desc_en="Open the execution menu: weapons, bare hands, Bloodthirst and finishers. 68 total.", name_pt="BD + vítima - executar", desc_pt="Abre o menu de execuções: armas, mãos vazias, Bloodthirst e finalizadores. São 68 variantes no total.", name_es="CD + víctima - ejecutar", desc_es="Abre el menú de ejecuciones: armas, manos vacías, Bloodthirst y finalizadores. Hay 68 variantes en total." },
            { name="E - казнь у объекта", desc="Рядом с подходящим объектом и со схваченной жертвой запускает особую казнь. Вокруг объекта должно быть свободно.", name_en="E - environmental execution", desc_en="Near a valid object with a grabbed victim, perform a special execution. Leave space around the object.", name_pt="E - execução em objeto", desc_pt="Perto de um objeto válido e com uma vítima agarrada, realiza uma execução especial. Deixe espaço livre ao redor do objeto.", name_es="E - ejecución en objeto", desc_es="Cerca de un objeto válido y con una víctima agarrada, realizas una ejecución especial. Deja espacio libre alrededor del objeto." },
            { name="СКМ - чутьё убийцы", desc="Показывает цели сквозь стены. Q включает форму Призрака, пробел в ней — рывок.", name_en="MMB - Killer Sense", desc_en="Reveal targets through walls. Q enters Shape; Space dashes while in it.", name_pt="Scroll - sentido letal", desc_pt="Revela alvos através das paredes. Q entra na forma de Fantasma; Espaço dá um impulso nessa forma.", name_es="Rueda - sentido asesino", desc_es="Revela objetivos a través de las paredes. Q activa la forma de Fantasma; Espacio da un impulso mientras la usas." },
            { name="Z - импульс обнаружения", desc="Раскрывает подходящих живых игроков на карте на 8 сек. КД 30 сек.", name_en="Z - detection pulse", desc_en="Reveal eligible living players across the map for 8 sec. Cooldown 30 sec.", name_pt="Z - pulso de detecção", desc_pt="Revela jogadores vivos elegíveis no mapa por 8 s. Recarga: 30 s.", name_es="Z - pulso de detección", desc_es="Revela a los jugadores vivos válidos de todo el mapa durante 8 s. Recarga: 30 s." },
            { name="X - разлом реальности", desc="Короткий разлом оглушает цель рядом на 1.5 сек. КД 40 сек.", name_en="X - reality tear", desc_en="A short reality tear stuns a nearby target for 1.5 sec. Cooldown 40 sec.", name_pt="X - fenda da realidade", desc_pt="Uma fenda curta da realidade atordoa um alvo próximo por 1,5 s. Recarga: 40 s.", name_es="X - grieta de realidad", desc_es="Una breve grieta de la realidad aturde a un objetivo cercano durante 1,5 s. Recarga: 40 s." },
            { name="C - затмение", desc="Перекрывает обзор выжившим в радиусе 650 юнитов на 12 сек. КД 45 сек.", name_en="C - blackout", desc_en="Black out survivors within 650 units for 12 sec. Cooldown 45 sec.", name_pt="C - apagão", desc_pt="Bloqueia a visão dos sobreviventes num raio de 650 unidades por 12 s. Recarga: 45 s.", name_es="C - apagón", desc_es="Deja a oscuras a los supervivientes dentro de un radio de 650 unidades durante 12 s. Recarga: 45 s." },
        }
    }
}


-- r18: живые числа в описаниях — {hs2_cvar} -> текущее значение, {hs2_cvar/60} -> в минутах,
-- {hs2_cvar*100} -> в процентах (если квара нет — остаётся как было)
local function FmtNum(v)
	if math.abs(v - math.Round(v)) < 0.05 then return tostring(math.Round(v)) end
	return string.format("%.1f", v)
end

local LuckChanceNames = { "hs2_luck_stun3_chance", "hs2_luck_stun5_chance", "hs2_luck_stun7_chance" }
local LuckChanceIndex = {}
for i, key in ipairs(LuckChanceNames) do LuckChanceIndex[key] = i end

function HS2_LuckStunOdds()
	local odds, remaining = {}, 100
	local defaults = { 50, 40, 10 }
	for i, key in ipairs(LuckChanceNames) do
		local cv = GetConVar(key)
		odds[i] = math.Clamp(cv and cv:GetFloat() or defaults[i], 0, remaining)
		remaining = remaining - odds[i]
	end
	return odds
end

function HS2_LiveText(str)
	if not isstring(str) or not string.find(str, "{", 1, true) then return str end
	local luckOdds
	return (string.gsub(str, "{([%w_]+)([/%*]?)(%d*)}", function(name, op, num)
		local v
		local oddsIndex = LuckChanceIndex[name]
		if oddsIndex then
			luckOdds = luckOdds or HS2_LuckStunOdds()
			v = luckOdds[oddsIndex]
		else
			local cv = GetConVar(name)
			if not cv then return nil end
			v = cv:GetFloat()
		end
		local k = tonumber(num)
		if op == "/" and k and k ~= 0 then v = v / k elseif op == "*" and k then v = v * k end
		return FmtNum(v)
	end))
end

-- текст способности на языке игрока: name, desc. bind -> «1 - ...» превращается в «<клавиша игрока> - ...»
function HS2_AbilityText(a, ply)
	if isstring(a) then return a, "" end
	if not istable(a) then return "?", "" end
	local name = HS2_TR(a.name or "?", a.name_en or a.name or "?", a.name_pt, a.name_es)
	local desc = HS2_TR(a.desc or "", a.desc_en or a.desc or "", a.desc_pt, a.desc_es)
	desc = HS2_LiveText(desc)
	if CLIENT and a.bind and HS2_KeyFor and HS2_KeyName then
		local key = HS2_KeyName(HS2_KeyFor(LocalPlayer(), a.bind))
		local rest = string.match(name, "^[^%s]+%s+[-—]%s+(.+)$")
		if rest and key ~= "—" then name = key .. " - " .. rest end
	end
	return name, desc
end
