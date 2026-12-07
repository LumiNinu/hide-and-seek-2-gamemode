--[[ HS2: список изменений (RU/EN/PT/ES). Окно показывается один раз на новую версию (cookie),
     вкладка «Что нового» в O-меню, консоль: hs2_changelog. Новые версии добавлять В НАЧАЛО. ]]

HS2_CHANGELOG = {
	{
		ver = "r21",
		theme = "halloween",
		name = { ru = "Единое обновление", en = "Consolidated Update", pt = "Atualização unificada", es = "Actualización unificada" },
		sub = {
			ru = "Стабильность, персонажи, интерфейс и музыка собраны в один понятный список.",
			en = "Stability, characters, interface and music are now collected in one clear list.",
			pt = "Estabilidade, personagens, interface e música reunidos em uma lista clara.",
			es = "Estabilidad, personajes, interfaz y música reunidos en una lista clara.",
		},
		sections = {
			{
				id = "r21_stability",
				icon = "icon16/database.png",
				ru = "Загрузка и раунды",
				en = "Loading and rounds",
				pt = "Carregamento e rodadas",
				es = "Carga y rondas",
				items = {
					{ ru = "ИСПРАВЛЕНО — Базы TFA загружаются в правильном порядке, без ложных ошибок наследования оружия.", en = "FIXED — TFA bases load in dependency order without false weapon inheritance errors.", pt = "CORRIGIDO — As bases TFA carregam na ordem correta, sem erros falsos de herança de armas.", es = "CORREGIDO — Las bases TFA cargan en el orden correcto, sin falsos errores de herencia de armas." },
					{ ru = "ИСПРАВЛЕНО — Загрузчик аддонов и камеры скримеров больше не конфликтуют и не оставляют частично загруженные модули.", en = "FIXED — Addon loading and jumpscare cameras no longer conflict or leave partially loaded modules.", pt = "CORRIGIDO — O carregador de addons e as câmeras de susto não conflitam nem deixam módulos pela metade.", es = "CORREGIDO — El cargador de addons y las cámaras de susto no entran en conflicto ni dejan módulos incompletos." },
					{ ru = "ИСПРАВЛЕНО — Double Trouble, награды за убийства и защита игроков проходят единые серверные проверки.", en = "FIXED — Double Trouble, kill rewards and player protection now use consistent server checks.", pt = "CORRIGIDO — Double Trouble, recompensas por mortes e proteção de jogadores usam verificações consistentes no servidor.", es = "CORREGIDO — Double Trouble, las recompensas por muertes y la protección de jugadores usan comprobaciones uniformes del servidor." },
					{ ru = "ИСПРАВЛЕНО — Живые участники раунда определяются одинаково для атак, способностей и заданий.", en = "FIXED — Living round participants are validated the same way for attacks, abilities and tasks.", pt = "CORRIGIDO — Participantes vivos da rodada são validados da mesma forma para ataques, habilidades e tarefas.", es = "CORREGIDO — Los participantes vivos de la ronda se validan igual para ataques, habilidades y tareas." },
					{ ru = "ИСПРАВЛЕНО — После раунда восстановление пилла больше не возвращает 250000 HP при лимите 100: все живые игроки стабильно получают 100/100.", en = "FIXED — Pill restoration no longer brings back 250000 HP with a 100 limit after a round; every living player reliably returns to 100/100.", pt = "CORRIGIDO — Restaurar pills não traz mais 250000 PV com limite 100 após a rodada; todos os jogadores vivos voltam a 100/100.", es = "CORREGIDO — Restaurar píldoras ya no devuelve 250000 PS con límite 100 tras la ronda; todos los jugadores vivos vuelven a 100/100." },
					{ ru = "ИСПРАВЛЕНО — Ошибка загрузки профиля больше не обрывает LoadProfile даже при сбое серверного лога; сохранение повреждённого профиля остаётся заблокированным.", en = "FIXED — Profile logging failures no longer abort LoadProfile; saving an unreadable profile remains blocked.", pt = "CORRIGIDO — Falhas no log não interrompem mais o LoadProfile; salvar um perfil ilegível continua bloqueado.", es = "CORREGIDO — Un fallo de registro ya no interrumpe LoadProfile; guardar un perfil ilegible sigue bloqueado." },
				},
			},
			{
				id = "r21_killers",
				icon = "icon16/user.png",
				ru = "Киллеры",
				en = "Killers",
				pt = "Assassinos",
				es = "Asesinos",
				items = {
					{ ru = "ИСПРАВЛЕНО — Runner и Bon получают серверные способности сразу; шаги и атаки снова работают у пиллов.", en = "FIXED — Runner and Bon receive server abilities immediately; pill footsteps and attacks work again.", pt = "CORRIGIDO — Runner e Bon recebem habilidades do servidor imediatamente; passos e ataques dos pills voltaram a funcionar.", es = "CORREGIDO — Runner y Bon reciben habilidades del servidor de inmediato; los pasos y ataques de las píldoras vuelven a funcionar." },
					{ ru = "ИСПРАВЛЕНО — Майкл получил больший радиус и толщину удара, более быстрые замахи; Withered Bon снова использует родные шаги из событий модели.", en = "FIXED — Michael has a wider, thicker strike and faster swings; Withered Bon uses its native model-event footsteps again.", pt = "CORRIGIDO — Michael recebeu maior alcance e espessura do golpe, ataques mais rápidos; Withered Bon voltou aos passos nativos dos eventos do modelo.", es = "CORREGIDO — Michael recibió mayor alcance y grosor del golpe, ataques más rápidos; Withered Bon vuelve a usar los pasos nativos de los eventos del modelo." },
					{ ru = "ИЗМЕНЕНО — Майкл теперь догоняет выживших на скорости 34 км/ч; ходьба 10 км/ч и бег имеют отдельные анимации, темп и шаги.", en = "CHANGED — Michael now pursues at 34 km/h; 10 km/h walking and running use separate animations, cadence and footsteps.", pt = "ALTERADO — Michael agora persegue a 34 km/h; caminhada a 10 km/h e corrida têm animações, ritmo e passos separados.", es = "CAMBIADO — Michael ahora persigue a 34 km/h; caminar a 10 km/h y correr tienen animaciones, cadencia y pasos separados." },
					{ ru = "ИСПРАВЛЕНО — Q теперь настоящий shift-lock: камера остаётся под мышью, а персонаж поворачивается вместе с ней. Работает у выживших, киллеров и эмоций; родные R-lock пиллы получают то же состояние через Q. Боты исключены, подсказка постоянная и ниже. Форма Майкла остаётся на Alt+Q.", en = "FIXED — Q is now a true shift-lock: the camera stays under the mouse and the character rotates with it. It works for survivors, killers and emotes; native R-lock pills receive the same state through Q. Bots are excluded, and the hint is permanent and lower. Michael Shape remains on Alt+Q.", pt = "CORRIGIDO — Q agora é um shift-lock real: a câmera segue o mouse e o personagem gira junto com ela. Funciona para sobreviventes, assassinos e emotes; pills com R-lock nativo recebem o mesmo estado pelo Q. Bots ficam de fora, e a dica é permanente e mais baixa. A Forma do Michael continua em Alt+Q.", es = "CORREGIDO — Q ahora es un verdadero shift-lock: la cámara sigue al ratón y el personaje gira con ella. Funciona para supervivientes, asesinos y emotes; las píldoras con R-lock nativo reciben el mismo estado con Q. Los bots quedan excluidos y la pista es permanente y está más abajo. La Forma de Michael sigue en Alt+Q." },
					{ ru = "ИСПРАВЛЕНО — Herobrine в движении разворачивается по вектору бега, а в покое — по взгляду, без постоянного доворота куклы за мышью.", en = "FIXED — Herobrine faces his movement direction while moving and the camera while stationary, instead of constantly snapping to mouse look.", pt = "CORRIGIDO — Herobrine olha na direção do movimento ao andar e para a câmera quando parado, sem seguir o mouse o tempo todo.", es = "CORREGIDO — Herobrine mira hacia el movimiento al desplazarse y hacia la cámara al detenerse, sin girar constantemente tras el ratón." },
					{ ru = "ИСПРАВЛЕНО — Объёмы атак и способностей показываются у киллеров и выживших, следуют за их движением и поворотом и остаются на 1 секунду после попадания.", en = "FIXED — Attack and ability volumes now appear for killers and survivors, follow their movement and rotation, and stay for one second after a hit.", pt = "CORRIGIDO — Os volumes de ataques e habilidades aparecem para assassinos e sobreviventes, seguem seu movimento e rotação e permanecem por 1 segundo após o acerto.", es = "CORREGIDO — Los volúmenes de ataques y habilidades se muestran para asesinos y supervivientes, siguen su movimiento y rotación y permanecen 1 segundo tras el impacto." },
					{ ru = "ИСПРАВЛЕНО — Атакующие способности паков срабатывают через исходные функции; утилиты не блокируются, а ловушки и рывки сохраняют собственные отложенные проверки.", en = "FIXED — Offensive pack abilities trigger through their original functions; utilities stay unblocked, while traps and dashes keep their native delayed scans.", pt = "CORRIGIDO — Habilidades ofensivas dos packs usam suas funções originais; utilidades continuam livres e armadilhas e investidas mantêm as verificações atrasadas nativas.", es = "CORREGIDO — Las habilidades ofensivas de los packs usan sus funciones originales; las utilidades no se bloquean y las trampas y embestidas conservan sus comprobaciones retardadas nativas." },
					{ ru = "ИСПРАВЛЕНО — Indoraptor снова играет шаги из событий модели; Ao Oni синхронизирует шаги с анимацией без быстрого таймера.", en = "FIXED — Indoraptor plays footsteps from model events again; Ao Oni syncs footsteps to animation without the fast timer.", pt = "CORRIGIDO — Indoraptor volta a tocar passos dos eventos do modelo; Ao Oni sincroniza os passos com a animação sem o temporizador rápido.", es = "CORREGIDO — Indoraptor vuelve a reproducir pasos desde los eventos del modelo; Ao Oni sincroniza los pasos con la animación sin el temporizador rápido." },
					{ ru = "ИСПРАВЛЕНО — Красный свет Ignited Bonnie теперь сужающийся направленный конус из глаз, который повторяет поворот головы.", en = "FIXED — Ignited Bonnie now casts a tapered red cone from his eyes that follows the real head direction.", pt = "CORRIGIDO — A luz vermelha de Ignited Bonnie agora é um cone direcional que sai dos olhos e segue a orientação real da cabeça.", es = "CORREGIDO — La luz roja de Ignited Bonnie ahora es un cono direccional desde los ojos que sigue la orientación real de la cabeza." },
					{ ru = "ИСПРАВЛЕНО — Herobrine бьёт почти мгновенно; M1-хитбоксы всех киллеров учитывают все границы, гарантированно бьют исходную и входящие цели, запускают kill-анимацию и убивают только после её завершения.", en = "FIXED — Herobrine strikes almost instantly; every killer's M1 hitbox now covers all boundaries, guarantees hits on initial and entering targets, starts the killer animation, and kills only after it finishes.", pt = "CORRIGIDO — Herobrine ataca quase instantaneamente; os hitboxes M1 de todos os assassinos agora cobrem todas as bordas, garantem acertos em alvos iniciais e novos, iniciam a animação de morte e matam somente ao fim dela.", es = "CORREGIDO — Herobrine golpea casi al instante; los hitboxes M1 de todos los asesinos ahora cubren todos los límites, garantizan golpes a objetivos iniciales y nuevos, inician la animación de muerte y matan solo al terminar." },
					{ ru = "ИСПРАВЛЕНО — Herobrine корректно включает невидимость, получает урон, использует shift-lock и больше не выдаёт ошибку инициализации.", en = "FIXED — Herobrine cloaks correctly, takes damage, uses shift-lock and no longer throws an initializer error.", pt = "CORRIGIDO — Herobrine fica invisível corretamente, recebe dano, usa shift-lock e não dá mais erro de inicialização.", es = "CORREGIDO — Herobrine se vuelve invisible correctamente, recibe daño, usa shift-lock y ya no da error de inicialización." },
					{ ru = "ИСПРАВЛЕНО — Ignited Bonnie быстрее завершает убийство, а его глаза постоянно светятся и периодически мерцают.", en = "FIXED — Ignited Bonnie finishes kills faster, and his eyes stay lit with an electrical flicker.", pt = "CORRIGIDO — Ignited Bonnie conclui mortes mais rápido e seus olhos ficam acesos com falhas elétricas.", es = "CORREGIDO — Ignited Bonnie completa las muertes más rápido y sus ojos permanecen encendidos con parpadeos eléctricos." },
					{ ru = "ИСПРАВЛЕНО — У Indoraptor убран бесполезный след, а кольцо R показывает реальный 30-секундный откат рыка.", en = "FIXED — Indoraptor's unused stalk is removed, and the R ring shows the real 30-second roar cooldown.", pt = "CORRIGIDO — O rastro inútil do Indoraptor foi removido e o anel R mostra a recarga real de 30 s do rugido.", es = "CORREGIDO — Se eliminó el rastro inútil de Indoraptor y el anillo R muestra la recarga real de 30 s del rugido." },
					{ ru = "ИСПРАВЛЕНО — Ao Oni получает задержку после облика, Withered Bon возвращает родную позу и ориентацию трупа при переноске, а его камера третьего лица отодвинута на 15%; Locust больше не кричит в простое.", en = "FIXED — Ao Oni has a post-disguise lockout, Withered Bon restores the native carried-corpse pose and orientation, and his third-person camera is 15% farther; Locust no longer screams while idle.", pt = "CORRIGIDO — Ao Oni tem bloqueio após disfarce, Withered Bon volta à pose e orientação nativas do corpo carregado, e sua câmera em terceira pessoa fica 15% mais longe; Locust não grita mais parado.", es = "CORREGIDO — Ao Oni tiene bloqueo tras el disfraz, Withered Bon recupera la pose y orientación nativas del cuerpo transportado, y su cámara en tercera persona está un 15% más lejos; Locust ya no grita en reposo." },
					{ ru = "ИСПРАВЛЕНО — EYX теперь выходит из невидимости на ПКМ даже без цели в конусе; красный экран и chase-подавление снимаются вместе с состоянием.", en = "FIXED — EYX now exits invisibility with RMB even without a target in the cone; the red overlay and chase suppression clear with the state.", pt = "CORRIGIDO — EYX agora sai da invisibilidade com o botão direito mesmo sem alvo no cone; a tela vermelha e a supressão de chase terminam com o estado.", es = "CORREGIDO — EYX ahora sale de la invisibilidad con clic derecho incluso sin objetivo en el cono; la pantalla roja y la supresión de chase terminan con el estado." },
					{ ru = "ИСПРАВЛЕНО — Withered Bon восстановлен до родных скоростей, темпа анимаций, true-form прибавок и event-driven шагов без fallback-таймера.", en = "FIXED — Withered Bon is restored to native speeds, animation timing, true-form additions and event-driven footsteps without a fallback timer.", pt = "CORRIGIDO — Withered Bon voltou às velocidades, ritmo de animação, adições true-form e passos por eventos sem temporizador alternativo.", es = "CORREGIDO — Withered Bon recupera velocidades, ritmo de animación, añadidos true-form y pasos por eventos sin temporizador alternativo." },
				},
			},
			{
				id = "r21_survivors",
				icon = "icon16/controller.png",
				ru = "Выжившие и интерфейс",
				en = "Survivors and interface",
				pt = "Sobreviventes e interface",
				es = "Supervivientes e interfaz",
				items = {
					{ ru = "ИСПРАВЛЕНО — Терминалы заданий открывают окно, модели выживших обновлены, а лишние секунды убраны из панели.", en = "FIXED — Task terminals open their window, survivor models are updated, and extra seconds are removed from the panel.", pt = "CORRIGIDO — Terminais de tarefas abrem a janela, modelos de sobreviventes foram atualizados e os segundos extras saíram do painel.", es = "CORREGIDO — Los terminales de tareas abren su ventana, los modelos de supervivientes se actualizaron y se quitaron los segundos extra del panel." },
					{ ru = "ИЗМЕНЕНО — Выживший входит в задание через 0,5 секунды после нажатия; движение, урон и выход из зоны по-прежнему отменяют вход.", en = "CHANGED — Survivors enter tasks 0.5 seconds after pressing; movement, damage and leaving the area still cancel entry.", pt = "ALTERADO — Sobreviventes entram nas tarefas 0,5 segundo após pressionar; movimento, dano e sair da área ainda cancelam a entrada.", es = "CAMBIADO — Los supervivientes entran en las tareas 0,5 segundos después de pulsar; el movimiento, el daño y salir del área siguen cancelando la entrada." },
					{ ru = "ИЗМЕНЕНО — Во время эмоций скорость всегда 10 км/ч; камера свободно вращается в движении, модель смотрит по движению, а в покое персонаж плавно следует за камерой.", en = "CHANGED — Emotes always move at 10 km/h; the camera rotates freely while moving, the model faces movement, and when stopped the character smoothly follows the camera.", pt = "ALTERADO — Emotes sempre se movem a 10 km/h; a câmera gira livremente em movimento, o modelo olha na direção do movimento e, parado, o personagem segue suavemente a câmera.", es = "CAMBIADO — Los emotes siempre se mueven a 10 km/h; la cámara gira libremente al moverse, el modelo mira hacia el movimiento y, al detenerse, el personaje sigue suavemente a la cámara." },
					{ ru = "ИЗМЕНЕНО — Хитбокс Runner зависит от положения и разворота тела; Angel использует область. Night-Guard и Trapper не показывают лишние хитбоксы.", en = "CHANGED — Runner's hitbox follows body position and facing; Angel uses an area. Night-Guard and Trapper no longer show unnecessary hitboxes.", pt = "ALTERADO — A hitbox do Runner segue a posição e orientação do corpo; Angel usa uma área. Night-Guard e Trapper não mostram hitboxes desnecessárias.", es = "CAMBIADO — La hitbox de Runner sigue la posición y orientación del cuerpo; Angel usa un área. Night-Guard y Trapper ya no muestran hitboxes innecesarias." },
					{ ru = "ДОБАВЛЕНО — Команда !traps подсвечивает мины и растяжки сквозь стены для всех выживших; таймер ауры корректно отображается в списке эффектов.", en = "ADDED — !traps reveals mines and tripwires through walls for all survivors; the aura timer now appears correctly in the effects list.", pt = "ADICIONADO — !traps revela minas e armadilhas de fio através das paredes para todos os sobreviventes; o temporizador da aura aparece corretamente na lista de efeitos.", es = "AÑADIDO — !traps revela minas y cables trampa a través de las paredes para todos los supervivientes; el temporizador del aura aparece correctamente en la lista de efectos." },
					{ ru = "ИСПРАВЛЕНО — Эмоция и музыка ждут корректное время старта и начинаются с нулевого кадра, без показа конца и повторного запуска. Основной трек предзагружается во время вступления, поэтому барабаны переходят в музыку без тишины. Одинаковые эмоции синхронизируются; парный «Пять!» ждёт второго игрока.", en = "FIXED — Emote animation and music wait for a valid start time and begin at frame zero without showing the end or restarting. The main track preloads during the intro, so drums transition into music without silence. Matching emotes stay synchronized; High Five waits for a second player.", pt = "CORRIGIDO — A emoção e a música aguardam o tempo de início válido e começam no quadro zero, sem mostrar o fim nem reiniciar. A faixa principal é pré-carregada durante a introdução, então os tambores passam para a música sem silêncio. Emotes iguais continuam sincronizados; o Cinco Alto espera o segundo jogador.", es = "CORREGIDO — La emoción y la música esperan un tiempo de inicio válido y comienzan en el cuadro cero, sin mostrar el final ni reiniciarse. La pista principal se precarga durante la introducción, por lo que los tambores pasan a la música sin silencio. Los emotes iguales siguen sincronizados; el Choca Esos Cinco espera al segundo jugador." },
					{ ru = "ИСПРАВЛЕНО — Runner 3 срабатывает даже на переназначенную клавишу слота и не переключает оружие.", en = "FIXED — Runner ability 3 works on a remapped slot key and no longer switches weapons.", pt = "CORRIGIDO — A habilidade 3 do Runner funciona mesmo com uma tecla de slot remapeada e não troca de arma.", es = "CORREGIDO — La habilidad 3 de Runner funciona incluso con una tecla de ranura reasignada y no cambia de arma." },
					{ ru = "ИЗМЕНЕНО — Адреналин Runner срабатывает через 3.5 сек; на подготовку скорость падает до 10 км/ч. Заряды не ограничены, способность работает и в воздухе. Бег, ходьба, длительность, расход стамины и кулдаун настраиваются в P-menu. Базовые скорости Runner — ходьба 14 км/ч и бег 37 км/ч; Luck сохраняет связь 41–45 → 21–25 км/ч.", en = "CHANGED — Runner Adrenaline activates after 3.5 sec and drops to 10 km/h during the windup. It has no charge limit and works in the air. Sprint, walk, duration, stamina cost and cooldown are configurable in the P-menu. Runner's base speeds are 14 km/h walk and 37 km/h sprint; Luck keeps the 41–45 → 21–25 km/h pairing.", pt = "ALTERADO — A Adrenalina do Runner ativa após 3,5 s e reduz para 10 km/h durante a preparação. Não tem limite de cargas e funciona no ar. Corrida, caminhada, duração, custo de vigor e recarga são configuráveis no menu P. As velocidades base do Runner são 14 km/h caminhando e 37 km/h correndo; Luck mantém 41–45 → 21–25 km/h.", es = "CAMBIADO — La Adrenalina de Runner se activa tras 3,5 s y baja a 10 km/h durante la preparación. No tiene límite de cargas y funciona en el aire. Carrera, caminata, duración, coste de resistencia y recarga se configuran en el menú P. Las velocidades base de Runner son 14 km/h al caminar y 37 km/h al correr; Luck mantiene 41–45 → 21–25 km/h." },
					{ ru = "ДОБАВЛЕНО — Третьеличные анимации всех выживших: Runner отталкивает, лечится, пьёт и бросает газировку; Luck подбрасывает монету, стреляет и использует ускорение; Night-Guard ставит камеру; Angel возрождает и блокирует; Trapper ставит растяжку, бросает мину и снимает ловушки.", en = "ADDED — Third-person animations for every survivor: Runner shoves, heals, drinks and tosses a soda; Luck flips a coin, shoots and boosts; Night-Guard places cameras; Angel revives and blocks; Trapper places tripwires, throws mines and recalls traps.", pt = "ADICIONADO — Animações em terceira pessoa para todos os sobreviventes: Runner empurra, cura, bebe e joga uma lata; Luck gira uma moeda, atira e acelera; Night-Guard coloca câmeras; Angel revive e bloqueia; Trapper coloca arame, joga minas e recolhe armadilhas.", es = "AÑADIDO — Animaciones en tercera persona para todos los supervivientes: Runner empuja, se cura, bebe y lanza una lata; Luck lanza una moneda, dispara y acelera; Night-Guard coloca cámaras; Angel revive y bloquea; Trapper coloca cables, lanza minas y recoge trampas." },
					{ ru = "ИЗМЕНЕНО — Молния стамины визуально уменьшается в длину и высоту по мере расхода, а не просто обрезается заполнением.", en = "CHANGED — The stamina lightning now shrinks in length and height as stamina is spent instead of only clipping its fill.", pt = "ALTERADO — O raio de vigor agora diminui em comprimento e altura conforme o gasto, em vez de apenas cortar o preenchimento.", es = "CAMBIADO — El rayo de resistencia ahora se encoge en largo y alto a medida que se gasta, en vez de solo recortar el relleno." },
					{ ru = "ДОБАВЛЕНО — В P-меню добавлены настройки отталкивания Runner: откат, дальность и размер хитбокса, вертикальный допуск, сила толчка и замедление.", en = "ADDED — P-menu now exposes Runner shove cooldown, range and hitbox size, vertical tolerance, push force and slow settings.", pt = "ADICIONADO — O menu P ganhou ajustes do empurrão do Runner: recarga, alcance e tamanho da hitbox, tolerância vertical, força e lentidão.", es = "AÑADIDO — El menú P añade ajustes del empujón de Runner: recarga, alcance y tamaño de hitbox, tolerancia vertical, fuerza y ralentización." },
					{ ru = "ИСПРАВЛЕНО — Прыжок больше не запускает первую способность Runner из-за совпадения KEY_1 и IN_JUMP.", en = "FIXED — Jumping no longer triggers Runner's first ability because KEY_1 and IN_JUMP share a numeric value.", pt = "CORRIGIDO — Pular não ativa mais a primeira habilidade do Runner porque KEY_1 e IN_JUMP têm o mesmo valor numérico.", es = "CORREGIDO — Saltar ya no activa la primera habilidad de Runner porque KEY_1 e IN_JUMP comparten valor numérico." },
					{ ru = "ДОБАВЛЕНО — В O-меню появились отдельные настройки объёмов атак и собственного хитбокса игрока; они локальные и не влияют на других.", en = "ADDED — O-menu now has separate local settings for attack volumes and your own player hitbox; they do not affect other players.", pt = "ADICIONADO — O menu O agora tem configurações locais separadas para volumes de ataque e sua própria hitbox; elas não afetam outros jogadores.", es = "AÑADIDO — El menú O ahora tiene ajustes locales separados para los volúmenes de ataque y tu propia hitbox; no afectan a otros jugadores." },
					{ ru = "ИСПРАВЛЕНО — Ники союзников плавно появляются до 500 юнитов, а эффекты WH и невидимости собраны в один аккуратный список.", en = "FIXED — Ally names fade in up to 500 units, and WH/cloak effects share one clean list.", pt = "CORRIGIDO — Nomes de aliados aparecem suavemente até 500 unidades e efeitos WH/invisibilidade ficam em uma lista limpa.", es = "CORREGIDO — Los nombres de aliados aparecen suavemente hasta 500 unidades y los efectos WH/invisibilidad comparten una lista limpia." },
					{ ru = "ИСПРАВЛЕНО — Камеры Night-Guard снова показывают подсказку и прогресс метки; у защиты есть 10-секундный откат.", en = "FIXED — Night-Guard cameras show the mark hint and progress again; defense has a 10-second cooldown.", pt = "CORRIGIDO — As câmeras Night-Guard voltaram a mostrar dica e progresso da marca; a defesa tem recarga de 10 s.", es = "CORREGIDO — Las cámaras Night-Guard vuelven a mostrar la pista y el progreso de la marca; la defensa tiene una recarga de 10 s." },
					{ ru = "ИСПРАВЛЕНО — Чат, ростер, кольца способностей и HTML-тема главного меню приведены к единому стилю Forsaken.", en = "FIXED — Chat, roster, ability rings and the HTML main-menu theme now share the Forsaken style.", pt = "CORRIGIDO — Chat, lista de jogadores, anéis de habilidades e o tema HTML do menu principal seguem o estilo Forsaken.", es = "CORREGIDO — El chat, la lista, los anillos de habilidades y el tema HTML del menú principal comparten el estilo Forsaken." },
				},
			},
			{
				id = "r21_music",
				icon = "icon16/music.png",
				ru = "Музыка и погоня",
				en = "Music and chase",
				pt = "Música e perseguição",
				es = "Música y persecución",
				items = {
					{ ru = "ДОБАВЛЕНО — Трек Herobrine нарезан на четыре части, Indoraptor получил свой chase и placeholder-слои.", en = "ADDED — Herobrine's track is split into four parts; Indoraptor has its own chase and placeholder layers.", pt = "ADICIONADO — A faixa de Herobrine foi dividida em quatro partes; Indoraptor ganhou chase próprio e camadas provisórias.", es = "AÑADIDO — La pista de Herobrine se dividió en cuatro partes; Indoraptor tiene persecución propia y capas provisionales." },
					{ ru = "ИСПРАВЛЕНО — Chase и layers полностью выключаются для невидимых, скрытых в портале или телевизоре, а также для Ao Oni в человеческом облике.", en = "FIXED — Chase and layers stop for invisible killers, portal/TV concealment and Ao Oni in human form.", pt = "CORRIGIDO — Chase e camadas param para assassinos invisíveis, escondidos em portal/TV e Ao Oni em forma humana.", es = "CORREGIDO — La persecución y las capas se detienen para asesinos invisibles, ocultos en portal/TV y Ao Oni en forma humana." },
					{ ru = "ДОБАВЛЕНО — LMS Hydroboi длиной 1:50 без текста получил сонарную тему и синхронные эффекты.", en = "ADDED — The 1:50 lyric-free Hydroboi LMS track has a sonar theme and synchronized effects.", pt = "ADICIONADO — A faixa LMS Hydroboi de 1:50, sem letra, ganhou tema sonar e efeitos sincronizados.", es = "AÑADIDO — La pista LMS Hydroboi de 1:50, sin letra, tiene tema de sonar y efectos sincronizados." },
				},
			},
			{
				id = "r21_event",
				icon = "icon16/emoticon_evilgrin.png",
				ru = "Ивент и контент",
				en = "Event and content",
				pt = "Evento e conteúdo",
				es = "Evento y contenido",
				items = {
					{ ru = "ИЗМЕНЕНО — Тыквы дают конфеты, небольшие бонусы и пакости; Майкл и набор эмоций снова доступны.", en = "CHANGED — Pumpkins grant candy, small treats and tricks; Michael and the emote set are available again.", pt = "ALTERADO — Abóboras dão doces, pequenos bônus e travessuras; Michael e o conjunto de emotes voltaram.", es = "CAMBIADO — Las calabazas dan dulces, pequeños beneficios y travesuras; Michael y el conjunto de emotes vuelven a estar disponibles." },
					{ ru = "ИСПРАВЛЕНО — ESC-меню, мут игроков, автотема главного меню и настройки ивента работают без старых конфликтов.", en = "FIXED — ESC menu, player mute, automatic main-menu theme and event settings work without old conflicts.", pt = "CORRIGIDO — Menu ESC, silenciar jogadores, tema automático do menu e configurações do evento funcionam sem conflitos antigos.", es = "CORREGIDO — El menú ESC, silenciar jugadores, el tema automático del menú y los ajustes del evento funcionan sin conflictos antiguos." },
				},
			},
		},
	},

	{
		ver = "r20",
		theme = "halloween",
		name = { ru = "Хэллоуин: Тыквенная ночь", en = "Halloween: Pumpkin Night" },
		sub = { ru = "Хэллоуинский ивент!", en = "Halloween Event is here!" },
		sections = {
			{
				id = "hw",
				icon = "icon16/emoticon_evilgrin.png",
				ru = "Хэллоуин",
				en = "Halloween",
				items = {
					{
						ru = "ДОБАВЛЕНО — На карте появляются светящиеся тыквы. Игрок подбирает тыкву и получает конфеты и монеты. Неподобранная тыква исчезает и появляется в другом месте.",
						en = "ADDED — Glowing pumpkins appear on the map. Walk through one to collect candy and coins. An uncollected pumpkin disappears and reappears elsewhere.",
					},
					{
						ru = "ИЗМЕНЕНО — Тыквы могут подбирать все участники раунда, кроме наблюдателей и AFK-игроков. Одновременно на карте находится не больше 12 тыкв.",
						en = "CHANGED — Pumpkins can be collected by all round participants except spectators and AFK players. No more than 12 pumpkins exist at once.",
					},
					{
						ru = "ИЗМЕНЕНО — Хэллоуин можно полностью выключить в настройках. Тыквы не появляются, конфеты не начисляются, старые накопления и покупки сохраняются.",
						en = "CHANGED — Halloween can be fully disabled in settings. Pumpkins do not appear, candy is not granted, and previous candy and purchases remain.",
					},
				},
			},
			{
				id = "lms",
				icon = "icon16/music.png",
				ru = "Последний выживший",
				en = "Last Survivor",
				items = {
					{
						ru = "ДОБАВЛЕНО — В напряжённые моменты края экрана темнеют и пульсируют, сверху падает пепел; на сильных участках появляются лучи, свечение и искры.",
						en = "ADDED — In tense moments the screen edges darken and pulse while ash falls; strong parts get light rays, glow and sparks.",
					},
					{
						ru = "ИЗМЕНЕНО — Эффекты стали слабее и меньше мешают игре; их можно отключить в настройках.",
						en = "CHANGED — Effects are weaker and less intrusive; they can be disabled in settings.",
					},
					{
						ru = "ИСПРАВЛЕНО — В Double Trouble LMS теперь начинается с 2 киллеров и выживших (финальная зачистка: 2 киллера + 3 выживших); участники постоянно подсвечиваются (киллеры через пилл-паков, выжившие контуром).",
						en = "FIXED — In Double Trouble the final LMS now starts with 2 killers and survivors alive (final cleanup: 2 killers + 3 survivors); participants are constantly highlighted (killers via pill packs, survivors via outline).",
					},
				},
			},
			{
				id = "kill",
				icon = "icon16/user_red.png",
				ru = "Киллеры и способности",
				en = "Killers and abilities",
				items = {
					{
						ru = "ДОБАВЛЕНО — Панели способностей киллеров из аддонов получили единый вид.",
						en = "ADDED — Add-on killer ability panels now share a consistent style.",
					},
					{
						ru = "ДОБАВЛЕНО — После взрыва мины киллер подсвечивается, пока действует эффект.",
						en = "ADDED — After a mine explodes, the killer is highlighted while the effect lasts.",
					},
					{
						ru = "ИЗМЕНЕНО — Ауры стали заметнее.",
						en = "CHANGED — Auras are easier to see.",
					},
					{
						ru = "ИСПРАВЛЕНО — В режиме двух киллеров способности не задевают второго киллера, и киллеры не наносят урон друг другу.",
						en = "FIXED — In double-killer mode, abilities no longer affect the second killer, and killers cannot damage each other.",
					},
					{
						ru = "ИСПРАВЛЕНО — У ловушек и временных объектов киллеров больше нет лишних дубликатов.",
						en = "FIXED — Killer traps and temporary objects no longer create unnecessary duplicates.",
					},
					{
						ru = "ИЗМЕНЕНО — Убийства больше не добавляют раунду время; награды выживших выдаются отдельно.(ТОЛЬКО В DOUBLE TROUBLE)",
						en = "CHANGED — Kills no longer add time to the round; survivor rewards are granted separately.(ONLY IN DOUBLE TROUBLE)",
					},
					{
						ru = "ДОБАВЛЕНО — Улучшен вид от первого лица у киллеров. (WIP)",
						en = "ADDED — Killer first-person view is improved. (WIP)",
					},
				},
			},
			{
				id = "surv",
				icon = "icon16/user_green.png",
				ru = "Выжившие",
				en = "Survivors",
				items = {
					{
						ru = "ИСПРАВЛЕНО — Камеры, ночное видение и метки работают стабильнее.",
						en = "FIXED — Cameras, night vision and markers work more reliably.",
					},
				},
			},
			{
				id = "round",
				icon = "icon16/group.png",
				ru = "Раунд и игроки",
				en = "Round and players",
				items = {
					{
						ru = "ДОБАВЛЕНО — Режим AFK: команда !afk, кнопка в ESC меню или консольная команда (hs2_afk). Возврат тем же способом.",
						en = "ADDED — AFK mode: !afk, button in ESC menu or console command(hs2_afk). Toggle again to return.",
					},
					{
						ru = "ИЗМЕНЕНО — Задания появляются дальше от спавнов выживших и киллеров.",
						en = "CHANGED — Tasks spawn farther from survivor and killer spawn points.",
					},
					{
						ru = "ИЗМЕНЕНО — Задания больше не отнимают время раунда. (ТОЛЬКО В DOUBLE TROUBLE)",
						en = "CHANGED — Tasks no longer subtract time from the round. (ONLY IN DOUBLE TROUBLE)",
					},
					{
						ru = "ИЗМЕНЕНО — Тела после раунда автоматически убираются.",
						en = "CHANGED — Bodies are automatically cleaned up after the round.",
					},
					{
						ru = "ИЗМЕНЕНО — Голосовой чат и рация не могут быть включены одновременно.",
						en = "CHANGED — Voice chat and radio cannot be active at the same time.",
					},
				},
			},
			{
				id = "ui",
				icon = "icon16/application_view_tile.png",
				ru = "Интерфейс",
				en = "Interface",
				items = {
					{
						ru = "ДОБАВЛЕНО — В P-меню добавлена настройка дальности установки чернильного порта Bendy Redrawn (hs2_bendy_portal_range, 0 — без лимита).",
						en = "ADDED — P - menu: Bendy Redrawn ink portal placement range setting added (hs2_bendy_portal_range, 0 = no limit).",
					},
					{
						ru = "ИЗМЕНЕНО — P - меню: поиск, описания, фильтр изменённых параметров и быстрый сброс.",
						en = "CHANGED — P - menu: search, descriptions, changed-only filter and quick reset.",
					},
					{
						ru = "ИЗМЕНЕНО — Уведомления и панели стали компактнее и единообразнее.",
						en = "CHANGED — Notifications and panels are more compact and consistent.",
					},
					{
						ru = "ИСПРАВЛЕНО — Поля ввода больше не мешают управлению при наборе текста.",
						en = "FIXED — Text fields no longer interfere with movement while typing.",
					},
					{
						ru = "ИСПРАВЛЕНО — Заставка раунда отображает модели корректнее.(WIP)",
						en = "FIXED — Round intro displays models more correctly.(WIP)",
					},
				},
			},
			{
				id = "fix",
				icon = "icon16/wrench.png",
				ru = "Стабильность",
				en = "Stability",
				items = {
					{
						ru = "ИСПРАВЛЕНО — Исправлены зависания после обновления файлов режима.(ONLY FOR DEV)",
						en = "FIXED — Fixed freezes after gamemode file updates.(ONLY FOR DEV)",
					},
					{
						ru = "ИСПРАВЛЕНО — Статистика, уровни и профили сохраняются надёжнее.",
						en = "FIXED — Stats, levels and profiles save more reliably.",
					},
				},
			},
			{
				id = "packs",
				icon = "icon16/film.png",
				ru = "Паки 3 и 4",
				en = "Packs 3 and 4",
				items = {
					{
						ru = "ДОБАВЛЕНО — Встроены AM4-эмоции с собственным колесом HS2 на G; громкость музыки настраивается отдельно. ActMod HUD, меню и его G-бинд не запускаются.",
						en = "ADDED — AM4 emotes use the HS2 wheel on G with a separate music-volume setting. ActMod's HUD, menu and G binding are not loaded.",
					},
					{
						ru = "ДОБАВЛЕНО — Загружены wOS Animation Extension, DynaBase, Legacy Extensions и VManip с раздачей файлов клиентам.",
						en = "ADDED — wOS Animation Extension, DynaBase, Legacy Extensions and VManip are loaded and their files are sent to clients.",
					},
					{
						ru = "ДОБАВЛЕНО — Подключены Herobrine и Indoraptor. Регистрация Pack 4 ограничена этими двумя формами; Scorpios Rex и Indominus Rex не добавляются.",
						en = "ADDED — Herobrine and Indoraptor are integrated. Pack 4 registration is limited to these two forms; Scorpios Rex and Indominus Rex are not added.",
					},
					{
						ru = "ИЗМЕНЕНО — Термозрение Indoraptor переключается клавишей 3, R запускает эхо рыка. Атаки и подсветка нацечены только на выживших.",
						en = "CHANGED — Indoraptor thermal vision toggles on 3, and R triggers Echoing Roar. Attacks and highlighting target survivors only.",
					},
					{
						ru = "ДОБАВЛЕНО — Подарок за ожидание хэллоуинского обновления: 100 монет и 50 конфет один раз на профиль.",
						en = "ADDED — Halloween update thank-you gift: 100 coins and 50 candy, once per profile.",
					},
				},
			},
		},
	},
	{
		ver = "r20",
		name = { ru = "Внешность и настройки", en = "Appearance and Settings" },
		ru = {
			"ДОБАВЛЕНО — В меню модели можно выбирать скин и детали внешности с предпросмотром; изменения видят другие игроки.",
			"ДОБАВЛЕНО — Аксессуары классов можно скрывать, масштабировать и смещать.",
			"ИСПРАВЛЕНО — Настройки сохраняются, применяются и сбрасываются без ошибок.",
			"ИЗМЕНЕНО — Движение, присед и расход стамины стали предсказуемее.",
			"ИЗМЕНЕНО — Размеры пиллов и взаимодействие с дверями настроены под баланс.",
			"ДОБАВЛЕНО — Камеры наблюдения: ночное видение, отметка киллера и индикатор прогресса.",
			"ИЗМЕНЕНО — Списки игроков и заданий стали компактнее.",
			"ИЗМЕНЕНО — Эффекты последнего выжившего получили больше музыкальных акцентов.",
			"ИЗМЕНЕНО — Эмоции используют собственное колесо; эмоции можно отключить на сервере.",
			"ДОБАВЛЕНО — Администратор может заморозить игрока физганом (ПКМ) и разморозить его касанием/ЛКМ.",
			"ИСПРАВЛЕНО — Модели и звуки Desert Eagle и Taser раздаются вместе с режимом и используются способностями Luck и Night-Guard.",
			"ДОБАВЛЕНО — Ресурсы моделей, материалов и звуков Pillar Chase включены в загрузку; Nextbot Lua не запускается без DrGBase.",
		},
		en = {
			"ADDED — The model menu now lets you choose skin and appearance options with a preview; other players see the result.",
			"ADDED — Class accessories can be hidden, resized and repositioned.",
			"FIXED — Settings save, apply and reset correctly.",
			"CHANGED — Movement, crouch and stamina drain are more predictable.",
			"CHANGED — Pill sizes and door interaction are tuned for balance.",
			"ADDED — Cameras now have night vision, killer marking and progress feedback.",
			"CHANGED — Player and task lists are more compact.",
			"CHANGED — Last-survivor effects got more music-driven accents.",
			"CHANGED — Emotes use their own wheel and can be disabled on the server.",
			"ADDED — Admins can freeze a player with physgun secondary fire and unfreeze them by touching/primary fire.",
			"FIXED — Desert Eagle and Taser models and sounds are shipped with the gamemode and used by Luck and Night-Guard abilities.",
			"ADDED — Pillar Chase models, materials and sounds are included in downloads; Nextbot Lua is not run without DrGBase.",
		},
	},
	{
		ver = "r19",
		name = { ru = "Правки классов и интерфейса", en = "Class and Interface Fixes" },
		ru = {
			"ИСПРАВЛЕНО — Выбор выжившего больше не меняет модель игрока; добавляется только аксессуар класса.",
			"ИСПРАВЛЕНО — Аксессуары корректно размещаются на разных моделях.",
			"ИСПРАВЛЕНО — Эмоции снова проигрывают анимацию, а не только звук.",
			"ИЗМЕНЕНО — Классы и их способности сбалансированы.",
			"ДОБАВЛЕНО — Выжившие получают монеты за отметку киллера, попадания и помощь; лимит награды настраивается.",
			"ИСПРАВЛЕНО — Блок, ловушки, перенос тел и размеры персонажей работают корректнее.",
			"ДОБАВЛЕНО — Новые иконки способностей.",
			"ИСПРАВЛЕНО — Меню персонажей и панели заданий больше не перекрываются.",
		},
		en = {
			"FIXED — Choosing a survivor no longer changes the player model; only the class accessory is added.",
			"FIXED — Accessories are placed correctly on different models.",
			"FIXED — Emotes play their animation again, not just the sound.",
			"CHANGED — Classes and abilities are better balanced.",
			"ADDED — Survivors earn coins for marking the killer, landing hits and helping; reward cap is configurable.",
			"FIXED — Blocks, traps, body carrying and character sizes work more correctly.",
			"ADDED — New ability icons.",
			"FIXED — Character menus and task panels no longer overlap.",
		},
	},
	{
		ver = "r18",
		name = { ru = "Новые выжившие", en = "New Survivors" },
		ru = {
			"ДОБАВЛЕНО — Выживший Luck: заряды удачи, пистолет и ускорение.",
			"ДОБАВЛЕНО — Выживший Trapper: растяжки, мины и снятие ловушек.",
			"ДОБАВЛЕНО — Выживший Night-Guard: шокер, камеры и вспышка.",
			"ИСПРАВЛЕНО — Клавиши способностей не переключают оружие.",
			"ИЗМЕНЕНО — Описания способностей показывают актуальные значения.",
			"ИСПРАВЛЕНО — Два The Angel больше не конфликтуют.",
			"ИЗМЕНЕНО — Заряды и ловушки отображаются компактнее.",
		},
		en = {
			"ADDED — Survivor Luck: luck charges, pistol and speed boost.",
			"ADDED — Survivor Trapper: tripwires, mines and trap removal.",
			"ADDED — Survivor Night-Guard: taser, cameras and flash.",
			"FIXED — Ability keys no longer switch weapons.",
			"CHANGED — Ability descriptions show current values.",
			"FIXED — Two Angels no longer conflict.",
			"CHANGED — Charges and traps are displayed more compactly.",
		},
	},
	{
		ver = "r17",
		name = { ru = "Новые эмоции и персонажи", en = "New Emotes and Characters" },
		ru = {
			"ДОБАВЛЕНО — Новый киллер: Ignited Bonnie.",
			"ДОБАВЛЕНО — Выживший The Angel: блок, воскрешение и ритуал.",
			"ДОБАВЛЕНО — Новые эмоции и анимации.",
			"ИЗМЕНЕНО — Описания способностей киллеров стали понятнее; список способностей можно отключить.",
			"ИСПРАВЛЕНО — Withered Bon: смена формы работает стабильнее.",
			"ДОБАВЛЕНО — Звуки интерфейса.",
		},
		en = {
			"ADDED — New killer: Ignited Bonnie.",
			"ADDED — Survivor The Angel: block, revive and ritual.",
			"ADDED — New emotes and animations.",
			"CHANGED — Killer ability descriptions are clearer; ability list can be disabled.",
			"FIXED — Withered Bon form switching is more stable.",
			"ADDED — Interface sounds.",
		},
	},
	{
		ver = "r16",
		name = { ru = "Настройки и интерфейс", en = "Settings and Interface" },
		ru = {
			"ИЗМЕНЕНО — Стамина: восстановление и дыхание стали понятнее.",
			"ИЗМЕНЕНО — Задания появляются только во время раунда и получили подсветку.",
			"ДОБАВЛЕНО — Выбор модели и меню персонажа работают в лобби.",
			"ИЗМЕНЕНО — Интерфейс получил новый стиль и иконки.",
			"ИСПРАВЛЕНО — Рация, скорость киллера и список игроков.",
			"ДОБАВЛЕНО — Можно задавать собственные настройки по умолчанию.",
			"ДОБАВЛЕНО — Кнопка перезагрузки пилла, если модель загрузилась неправильно.",
			"ИЗМЕНЕНО — Пиллы крупнее; голос слышен с учётом дистанции, рация на отдельную клавишу.",
		},
		en = {
			"CHANGED — Stamina recovery and breathing are clearer.",
			"CHANGED — Tasks appear only during the round and now glow.",
			"ADDED — Model selection and character menu work in the lobby.",
			"CHANGED — Interface got a new style and icons.",
			"FIXED — Radio, killer speed and player list.",
			"ADDED — You can set your own default settings.",
			"ADDED — Reload pill button for cases where the model loaded wrongly.",
			"CHANGED — Pills are larger; voice uses distance, radio uses its own key.",
		},
	},
	{
		ver = "r15",
		name = { ru = "Задания и итоги раунда", en = "Tasks and Round Results" },
		ru = {
			"ИЗМЕНЕНО — Задания получили новый вид и более удобное управление.",
			"ИЗМЕНЕНО — Задания размещаются по карте и внутри помещений.",
			"ДОБАВЛЕНО — Победа, частичная победа и поражение с наградами.",
			"ДОБАВЛЕНО — Заставка раунда и экраны результатов.",
			"ИЗМЕНЕНО — Движение стало более резким и одинаковым для всех.",
			"ИСПРАВЛЕНО — Удары киллера учитывают задержку соединения.",
			"ИЗМЕНЕНО — Меню и настройки стали компактнее.",
			"ДОБАВЛЕНО — Double Trouble и голосовые функции.",
		},
		en = {
			"CHANGED — Tasks got a new look and simpler controls.",
			"CHANGED — Tasks are placed around the map and indoors.",
			"ADDED — Win, partial win and loss outcomes with rewards.",
			"ADDED — Round intro and result screens.",
			"CHANGED — Movement is crisper and consistent for everyone.",
			"FIXED — Killer hits account for connection delay.",
			"CHANGED — Menus and settings are more compact.",
			"ADDED — Double Trouble and voice features.",
		},
	},
}

local function IsRU()
	local lp = LocalPlayer()
	return IsValid(lp) and lp:GetInfo("hs2_language") == "ru"
end

-- наполняет панель списком версий (используется вкладкой O-меню и окном)
-- обновления подписываем названиями; внутренний номер ver нужен только для «уже видел» (cookie)
function HS2_ChangelogName(v)
	if not istable(v) then return "" end
	local n = v.name
	if istable(n) then
		local lang = HS2_TR and HS2_TR("ru", "en", "pt", "es") or "ru"
		if lang == "en" then return n.en or n.ru or n.pt or v.ver or "" end
		if lang == "pt" then return n.pt or (HS2_PT_Lookup and HS2_PT_Lookup(n.en or n.ru or "")) or n.en or n.ru or v.ver or "" end
		if lang == "es" then return n.es or (HS2_ES_Lookup and HS2_ES_Lookup(n.en or n.ru or "")) or n.en or n.ru or v.ver or "" end
		return n.ru or n.en or n.pt or v.ver or ""
	end
	if isstring(n) and n ~= "" then return n end
	return v.ver or ""
end

-- r21: у обновлений с разделами (sections) плоские списки ru/en/pt собираются сами — для старого кода
for _, v in ipairs(HS2_CHANGELOG) do
	if istable(v.sections) and not v.ru then
		v.ru, v.en, v.pt, v.es = {}, {}, {}, {}
		for _, s in ipairs(v.sections) do
			for _, it in ipairs(s.items or {}) do
				v.ru[#v.ru + 1] = it.ru or it.en or it.pt or ""
				v.en[#v.en + 1] = it.en or it.ru or it.pt or ""
				v.pt[#v.pt + 1] = it.pt or (HS2_PT_Lookup and HS2_PT_Lookup(it.en or it.ru or "")) or it.en or it.ru or ""
				v.es[#v.es + 1] = it.es or (HS2_ES_Lookup and HS2_ES_Lookup(it.en or it.ru or "")) or it.en or it.ru or ""
			end
		end
	end
end

--[[ r21: меню «Что нового» в стиле Forsaken. Слева карточки обновлений (свежее сверху, с меткой «НОВОЕ»),
	справа выбранное обновление: шапка (название, номер, дата, главная тема), ниже разделы с пунктами.
	Метка пункта берётся из начала строки («ГОТОВО — …» = Новое), жирный заголовок — текст до первого двоеточия. ]]
local CLC = {
	bg = Color(12, 17, 32, 252),
	side = Color(16, 22, 40, 255),
	card = Color(22, 30, 52, 255),
	cardHov = Color(32, 42, 70, 255),
	cardSel = Color(38, 52, 88, 255),
	row = Color(20, 28, 48, 235),
	head = Color(14, 20, 38, 245),
	blue = Color(120, 200, 255),
	orange = Color(255, 146, 46),
	text = Color(232, 236, 246),
	body = Color(186, 194, 214),
	dim = Color(130, 138, 160),
	line = Color(60, 78, 118, 200),
	sbBg = Color(10, 16, 30, 180),
	btn = Color(30, 38, 60, 245),
	btnHov = Color(52, 66, 100, 250),
}
local function Tag(r, g, b, ru, en, pt, es) return { col = Color(r, g, b), bg = Color(r, g, b, 38), ru = ru, en = en, pt = pt, es = es } end
local TAGS = {
	new = Tag(92, 214, 128, "НОВОЕ", "NEW", "NOVO", "NUEVO"),
	chg = Tag(120, 200, 255, "ИЗМЕНЕНО", "CHANGED", "ALTERADO", "CAMBIADO"),
	fix = Tag(255, 196, 70, "ИСПРАВЛЕНО", "FIXED", "CORRIGIDO", "CORREGIDO"),
	del = Tag(232, 88, 88, "УБРАНО", "REMOVED", "REMOVIDO", "ELIMINADO"),
	misc = Tag(160, 168, 190, "ИЗМЕНЕНИЕ", "UPDATE", "ATUALIZAÇÃO", "ACTUALIZACIÓN"),
}
local TAG_WORDS = {
	["ГОТОВО"] = "new", ["НОВОЕ"] = "new", ["ДОБАВЛЕНО"] = "new", DONE = "new", NEW = "new", ADDED = "new",
	["ИЗМЕНЕНО"] = "chg", CHANGED = "chg",
	["ИСПРАВЛЕНО"] = "fix", FIXED = "fix",
	["УБРАНО"] = "del", REMOVED = "del",
	["NOVO"] = "new", ["ADICIONADO"] = "new", ["ALTERADO"] = "chg", ["CORRIGIDO"] = "fix", ["REMOVIDO"] = "del",
	["AÑADIDO"] = "new", ["CAMBIADO"] = "chg", ["CORREGIDO"] = "fix", ["ELIMINADO"] = "del",
}
local GRAD = Material("vgui/gradient-l")

local fontsDone = false
local function CLFonts()
	if fontsDone then return end
	fontsDone = true
	local fam = isstring(HS2_FontFamily) and HS2_FontFamily or "Roboto"
	surface.CreateFont("HS2_CL_Big", { font = fam, size = 34, weight = 900, extended = true })
	surface.CreateFont("HS2_CL_Sub", { font = fam, size = 17, weight = 600, extended = true })
	surface.CreateFont("HS2_CL_Card", { font = fam, size = 18, weight = 800, extended = true })
	surface.CreateFont("HS2_CL_CardS", { font = fam, size = 14, weight = 600, extended = true })
	surface.CreateFont("HS2_CL_Sec", { font = fam, size = 20, weight = 800, extended = true })
	surface.CreateFont("HS2_CL_Head", { font = fam, size = 17, weight = 800, extended = true })
	surface.CreateFont("HS2_CL_Body", { font = fam, size = 16, weight = 500, extended = true })
	surface.CreateFont("HS2_CL_Tag", { font = fam, size = 12, weight = 900, extended = true })
end

local function Lang()
	if HS2_TR then return HS2_TR("ru", "en", "pt", "es") end
	return IsRU() and "ru" or "en"
end

local function Pick(tab, lang)
	if not istable(tab) then return nil end
	if lang == "pt" then return tab.pt or (HS2_PT_Lookup and HS2_PT_Lookup(tab.en or tab.ru or "")) or tab.en or tab.ru end
	if lang == "es" then return tab.es or (HS2_ES_Lookup and HS2_ES_Lookup(tab.en or tab.ru or "")) or tab.en or tab.ru end
	return tab[lang] or tab.en or tab.ru
end

local CL_LABELS = {
	ru = { updates = "ОБНОВЛЕНИЯ", badge = "НОВОЕ", update = "Обновление", changes = "изм." },
	en = { updates = "UPDATES", badge = "NEW", update = "Update", changes = "changes" },
	pt = { updates = "ATUALIZAÇÕES", badge = "NOVO", update = "Atualização", changes = "alterações" },
	es = { updates = "ACTUALIZACIONES", badge = "NUEVO", update = "Actualización", changes = "cambios" },
}

do
	local current, previous = HS2_CHANGELOG[1], HS2_CHANGELOG[2]
	if current and previous and current.ver == "r20" and previous.ver == "r20" and istable(previous.ru) then
		local items = {}
		for i, ru in ipairs(previous.ru) do
			items[#items + 1] = { ru = ru, en = previous.en and previous.en[i], pt = previous.pt and previous.pt[i] }
		end
		current.sections[#current.sections + 1] = {
			id = "appearance",
			icon = "icon16/cog.png",
			ru = previous.name and previous.name.ru or "Предыдущие изменения r20",
			en = previous.name and previous.name.en or "Earlier r20 changes",
			pt = previous.name and previous.name.pt or "Mudanças anteriores r20",
			items = items,
		}
		table.remove(HS2_CHANGELOG, 2)
	end
end

local function Sections(v)
	if istable(v.sections) then return v.sections end
	local items, ru, en, pt, es = {}, v.ru or {}, v.en or {}, v.pt or {}, v.es or {}
	for i = 1, math.max(#ru, #en, #pt, #es) do items[i] = { ru = ru[i], en = en[i], pt = pt[i], es = es[i] } end
	return { { ru = "Изменения", en = "Changes", pt = "Alterações", es = "Cambios", icon = "icon16/page_white_text.png", items = items } }
end

local function CountItems(v)
	local n = 0
	for _, s in ipairs(Sections(v)) do n = n + #(s.items or {}) end
	return n
end

local function Wrap(text, font, maxW)
	surface.SetFont(font)
	local lines, cur = {}, ""
	for word in string.gmatch(text, "%S+") do
		local try = (cur == "") and word or (cur .. " " .. word)
		if cur == "" or surface.GetTextSize(try) <= maxW then
			cur = try
		else
			lines[#lines + 1] = cur
			cur = word
		end
	end
	if cur ~= "" then lines[#lines + 1] = cur end
	return lines
end

local function Ellipsis(text, font, maxW)
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW or not (utf8 and utf8.codes) then return text end
	local out = ""
	for _, cp in utf8.codes(text) do
		local try = out .. utf8.char(cp)
		if surface.GetTextSize(try .. "…") > maxW then break end
		out = try
	end
	return out .. "…"
end

local function ParseItem(text)
	local word, rest = string.match(text, "^(%S+) — (.+)$")
	local kind = word and TAG_WORDS[word]
	if not kind then kind, rest = "misc", text end
	local a, b = string.match(rest, "^(.-):%s+(.+)$")
	if a and #a > 0 and #a <= 150 then return kind, a, b end
	return kind, nil, rest
end

local function StyleScroll(sp)
	local bar = sp.GetVBar and sp:GetVBar()
	if not IsValid(bar) then return end
	bar:SetWide(8)
	if bar.SetHideButtons then bar:SetHideButtons(true) end
	bar.Paint = function(_, w, h) draw.RoundedBox(4, 0, 0, w, h, CLC.sbBg) end
	if IsValid(bar.btnGrip) then bar.btnGrip.Paint = function(_, w, h) draw.RoundedBox(4, 0, 0, w, h, CLC.line) end end
end

local function AddRow(scroll, text, lang, colW)
	local kind, headTxt, body = ParseItem(text)
	local tag = TAGS[kind] or TAGS.misc
	local tagTxt = Pick(tag, lang)
	surface.SetFont("HS2_CL_Tag")
	local chipW = surface.GetTextSize(tagTxt) + 14
	local textX = 12 + colW + 12
	local row = scroll:Add("DPanel")
	row:Dock(TOP)
	row:DockMargin(0, 0, 8, 6)
	row:SetTall(40)
	row.lw, row.hl, row.bl = -1, {}, {}
	row.PerformLayout = function(s, w, h)
		if s.lw == w then return end
		s.lw = w
		local maxW = math.max(80, w - textX - 14)
		s.hl = headTxt and Wrap(headTxt, "HS2_CL_Head", maxW) or {}
		s.bl = body and Wrap(body, "HS2_CL_Body", maxW) or {}
		local hh = 20 + #s.hl * 20 + #s.bl * 19
		if #s.hl > 0 and #s.bl > 0 then hh = hh + 3 end
		hh = math.max(hh, 38)
		if h ~= hh then
			s:SetTall(hh)
			if IsValid(scroll) then scroll:InvalidateLayout() end
		end
	end
	row.Paint = function(s, w, h)
		draw.RoundedBox(8, 0, 0, w, h, CLC.row)
		surface.SetDrawColor(tag.col)
		surface.DrawRect(0, 8, 3, h - 16)
		draw.RoundedBox(5, 12, 10, chipW, 18, tag.bg)
		draw.SimpleText(tagTxt, "HS2_CL_Tag", 12 + chipW / 2, 19, tag.col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		local y = 9
		for _, l in ipairs(s.hl) do
			draw.SimpleText(l, "HS2_CL_Head", textX, y, CLC.text)
			y = y + 20
		end
		if #s.hl > 0 then y = y + 3 end
		for _, l in ipairs(s.bl) do
			draw.SimpleText(l, "HS2_CL_Body", textX, y, CLC.body)
			y = y + 19
		end
	end
	return row
end

local function FillRight(right, v, lang)
	right:Clear()
	if not istable(v) then return end
	local accent = (v.theme == "halloween") and CLC.orange or CLC.blue
	local sub = Pick(v.sub, lang)
	local labels = CL_LABELS[lang] or CL_LABELS.en
	local name = HS2_ChangelogName(v)
	local meta = labels.update .. " " .. tostring(v.ver or "") .. (v.date and ("  ·  " .. v.date) or "") .. "  ·  " .. CountItems(v) .. " " .. labels.changes

	local head = vgui.Create("DPanel", right)
	head:Dock(TOP)
	head:SetTall(96)
	head:DockMargin(0, 0, 0, 8)
	head.Paint = function(_, w, h)
		draw.RoundedBox(10, 0, 0, w, h, CLC.head)
		surface.SetMaterial(GRAD)
		surface.SetDrawColor(accent.r, accent.g, accent.b, 60)
		surface.DrawTexturedRect(0, 0, math.floor(w * 0.75), h)
		surface.SetDrawColor(accent)
		surface.DrawRect(0, h - 3, w, 3)
		-- если название и подзаголовок не влезают в одну строку — подзаголовок уходит на вторую
		surface.SetFont("HS2_CL_Big")
		local nw = surface.GetTextSize(name)
		surface.SetFont("HS2_CL_Sub")
		local sw = sub and surface.GetTextSize(sub) or 0
		if sub and (nw + sw + 70) <= w then
			draw.SimpleText(name, "HS2_CL_Big", 20, 34, CLC.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(sub, "HS2_CL_Sub", w - 20, 34, accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			draw.SimpleText(meta, "HS2_CL_Sub", 21, 72, CLC.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText(Ellipsis(name, "HS2_CL_Big", w - 40), "HS2_CL_Big", 20, 28, CLC.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if sub then
				draw.SimpleText(Ellipsis(sub, "HS2_CL_Sub", w - 40), "HS2_CL_Sub", 21, 56, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
			draw.SimpleText(meta, "HS2_CL_Sub", 21, 80, CLC.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local scroll = vgui.Create("DScrollPanel", right)
	scroll:Dock(FILL)
	StyleScroll(scroll)
	surface.SetFont("HS2_CL_Tag")
	local colW = 0
	for _, t in pairs(TAGS) do colW = math.max(colW, surface.GetTextSize(Pick(t, lang))) end
	colW = colW + 14
	for _, s in ipairs(Sections(v)) do
		local items = s.items or {}
		if #items > 0 then
			local title = Pick(s, lang) or ""
			local mat = isstring(s.icon) and Material(s.icon) or nil
			local tcol = (s.id == "hw") and CLC.orange or CLC.text
			local count = tostring(#items)
			local sh = scroll:Add("DPanel")
			sh:Dock(TOP)
			sh:SetTall(34)
			sh:DockMargin(0, 6, 8, 6)
			sh.Paint = function(_, w, h)
				local x = 4
				if mat and not mat:IsError() then
					surface.SetMaterial(mat)
					surface.SetDrawColor(255, 255, 255)
					surface.DrawTexturedRect(x, h / 2 - 8, 16, 16)
					x = x + 24
				end
				draw.SimpleText(title, "HS2_CL_Sec", x, h / 2, tcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				surface.SetFont("HS2_CL_Sec")
				local tw = surface.GetTextSize(title)
				draw.SimpleText(count, "HS2_CL_CardS", x + tw + 10, h / 2 + 1, CLC.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				surface.SetDrawColor(CLC.line)
				surface.DrawRect(0, h - 1, w, 1)
			end
			for _, it in ipairs(items) do
				AddRow(scroll, Pick(it, lang) or "", lang, colW)
			end
		end
	end
end

local function BuildLeft(left, lang, onPick)
	local list = vgui.Create("DScrollPanel", left)
	list:Dock(FILL)
	StyleScroll(list)
	local cards = {}
	local function Select(i)
		for j, c in ipairs(cards) do c.hs2Sel = (j == i) end
		onPick(HS2_CHANGELOG[i])
	end
	local labels = CL_LABELS[lang] or CL_LABELS.en
	local badge = labels.badge
	for i, v in ipairs(HS2_CHANGELOG) do
		local first = i == 1
		local accent = (v.theme == "halloween") and CLC.orange or CLC.blue
		local name = HS2_ChangelogName(v)
		local sub = first and Pick(v.sub, lang) or nil
		local meta = tostring(v.ver or "") .. "  ·  " .. CountItems(v) .. " " .. labels.changes
		local c = list:Add("DButton")
		c:SetText("")
		c:Dock(TOP)
		c:DockMargin(0, 0, 6, 6)
		c:SetTall(sub and 78 or 58)
		c.Paint = function(b, w, h)
			draw.RoundedBox(8, 0, 0, w, h, b.hs2Sel and CLC.cardSel or (b:IsHovered() and CLC.cardHov or CLC.card))
			if b.hs2Sel then
				surface.SetDrawColor(accent)
				surface.DrawRect(0, 8, 3, h - 16)
			end
			draw.SimpleText(Ellipsis(name, "HS2_CL_Card", w - 26), "HS2_CL_Card", 14, 9, CLC.text)
			if sub then draw.SimpleText(Ellipsis(sub, "HS2_CL_CardS", w - 26), "HS2_CL_CardS", 14, 33, accent) end
			draw.SimpleText(meta, "HS2_CL_CardS", 14, h - 9, CLC.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			if first then
				surface.SetFont("HS2_CL_Tag")
				local bw = surface.GetTextSize(badge) + 14
				draw.RoundedBox(5, w - bw - 10, h - 27, bw, 18, accent)
				draw.SimpleText(badge, "HS2_CL_Tag", w - 10 - bw / 2, h - 18, CLC.bg, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
		c.DoClick = function() Select(i) end
		cards[i] = c
	end
	return Select
end

function HS2_BuildChangelog(parent)
	CLFonts()
	local lang = Lang()
	local labels = CL_LABELS[lang] or CL_LABELS.en
	local root = vgui.Create("DPanel", parent)
	root:Dock(FILL)
	root:SetPaintBackground(false)
	local left = vgui.Create("DPanel", root)
	left:Dock(LEFT)
	left:SetWide(250)
	left:DockMargin(0, 0, 12, 0)
	left:DockPadding(8, 40, 2, 8)
	left.Paint = function(_, w, h)
		draw.RoundedBox(10, 0, 0, w, h, CLC.side)
		draw.SimpleText(labels.updates, "HS2_CL_Head", 14, 20, CLC.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	local right = vgui.Create("DPanel", root)
	right:Dock(FILL)
	right:SetPaintBackground(false)
	root.PerformLayout = function(s, w)
		local lw = math.Clamp(math.floor(w * 0.3), 190, 280)
		if left:GetWide() ~= lw then
			left:SetWide(lw)
			s:InvalidateLayout()
		end
	end
	local Select = BuildLeft(left, lang, function(v) FillRight(right, v, lang) end)
	Select(1)
	return root
end

function HS2_OpenChangelog(onClose)
	if IsValid(HS2_ChangelogFrame) then HS2_ChangelogFrame:Remove() end
	-- закрываем O-меню, пока открыт ченджлог
	local menuFrame = HS2_MenuFrame
	if IsValid(menuFrame) then menuFrame:Remove() end
	HS2_MenuFrame = nil
	local top = HS2_CHANGELOG[1]
	if top then cookie.Set("hs2_changelog_seen", top.ver) end
	CLFonts()
	local lang = Lang()
	local accent = (top and top.theme == "halloween") and CLC.orange or CLC.blue
	local title = HS2_T and HS2_T("changelog_title") or (lang == "ru" and "Что нового" or (lang == "pt" and "O que há de novo" or (lang == "es" and "Novedades" or "What's new")))
	local okText = HS2_T and HS2_T("changelog_ok") or "OK"

	local fw, fh = math.min(1040, ScrW() - 40), math.min(680, ScrH() - 40)
	local f = vgui.Create("DFrame")
	HS2_ChangelogFrame = f
	f:SetSize(fw, fh)
	f:Center()
	f:SetTitle("")
	f:ShowCloseButton(false)
	f:SetDraggable(true)
	f:DockPadding(16, 62, 16, 66)
	f.Paint = function(_, w, h)
		draw.RoundedBox(12, 0, 0, w, h, CLC.bg)
		surface.SetMaterial(GRAD)
		surface.SetDrawColor(accent.r, accent.g, accent.b, 40)
		surface.DrawTexturedRect(0, 0, math.floor(w * 0.6), 56)
		surface.SetDrawColor(accent.r, accent.g, accent.b, 160)
		surface.DrawRect(16, 55, w - 32, 2)
		draw.SimpleText(title, "HS2_CL_Big", 24, 30, CLC.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local x = vgui.Create("DButton", f)
	x:SetSize(46, 36)
	x:SetPos(fw - 62, 10)
	if HS2_DrawCloseBtn then
		x:SetText("")
		x.Paint = HS2_DrawCloseBtn
	else
		x:SetText("X")
	end
	x.DoClick = function()
		f:Close()
		if onClose then onClose() end
	end

	local ok = vgui.Create("DButton", f)
	ok:SetText("")
	ok:SetSize(180, 40)
	ok:SetPos((fw - 180) / 2, fh - 54)
	ok.Paint = function(b, w, h)
		draw.RoundedBox(8, 0, 0, w, h, b:IsHovered() and CLC.btnHov or CLC.btn)
		surface.SetDrawColor(accent)
		surface.DrawRect(10, h - 3, w - 20, 2)
		draw.SimpleText(okText, "HS2_CL_Head", w / 2, h / 2 - 1, CLC.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	ok.DoClick = function()
		f:Close()
		if onClose then onClose() end
	end

	-- при закрытии любым способом (крестик / Alt+F4 / OK) возвращаем O-меню
	f.OnClose = function()
		if onClose then onClose() end
	end

	HS2_BuildChangelog(f)
	f:MakePopup()
	if HS2_UIFrameSounds then HS2_UIFrameSounds(f) end
end

concommand.Add("hs2_changelog", function() HS2_OpenChangelog() end)

-- один раз на новую версию, после захода на сервер
-- r16: не поверх заставки и не посреди раунда у живого участника (окно забирает мышь) —
-- ждём лобби/конца раунда/наблюдения, проверка раз в 2 с
local function CanShowNow()
	local me = LocalPlayer()
	if not IsValid(me) then return false end
	if HS2_Intro and CurTime() - HS2_Intro.start < (HS2_Intro.dur or 4.5) + 1 then return false end
	if GetGlobalFloat("HS2_LockUntil", 0) > CurTime() then return false end
	if gui.IsGameUIVisible() then return false end
	if GetGlobalInt("HS2_State", 0) == 1 and me:Alive() and (me:Team() == TEAM_HS_SURVIVOR or me:Team() == TEAM_HS_KILLER) then return false end
	return true
end

hook.Add("InitPostEntity", "HS2_ChangelogOnce", function()
	local top = HS2_CHANGELOG[1]
	if not top or cookie.GetString("hs2_changelog_seen", "") == top.ver then return end
	timer.Create("HS2_ChangelogOnce", 2, 0, function()
		if CurTime() < 8 or not CanShowNow() then return end
		timer.Remove("HS2_ChangelogOnce")
		if cookie.GetString("hs2_changelog_seen", "") ~= top.ver then HS2_OpenChangelog() end
	end)
end)
