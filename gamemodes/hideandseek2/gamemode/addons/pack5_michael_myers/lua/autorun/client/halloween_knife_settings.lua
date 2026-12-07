-- Settings layout. Author: crei.k
local function L(ru, en, pt, es)
    return HS2_TR and HS2_TR(ru, en, pt, es) or en
end
local controls={
    {{"Выбор оружия", "Weapon selection menu", "Menu de armas", "Menú de armas"},"halloween_knife_weapon_menu_key"},
    {{"Схватить / отпустить", "Grab / release", "Agarrar / soltar", "Agarrar / soltar"},"halloween_knife_grab_key"},
    {{"Войти в форму Призрака / выйти", "Enter / leave Shape", "Entrar / sair da forma de Fantasma", "Entrar / salir de la forma de Fantasma"},"halloween_knife_shape_key"},
    {{"Чутьё убийцы / слежка", "Killer Sense / Stalk", "Sentido do assassino / espreita", "Sentido del asesino / acecho"},"halloween_knife_sense_key"},
    {{"Способность в ячейке 1", "Ability slot 1", "Habilidade no espaço 1", "Habilidad en la ranura 1"},"halloween_knife_ability1_key"},
    {{"Способность в ячейке 2", "Ability slot 2", "Habilidade no espaço 2", "Habilidad en la ranura 2"},"halloween_knife_ability2_key"},
    {{"Способность в ячейке 3", "Ability slot 3", "Habilidade no espaço 3", "Habilidad en la ranura 3"},"halloween_knife_ability3_key"}
}
local function heading(panel,title,description)
    local banner=vgui.Create("DPanel",panel)
    banner:SetTall(48)
    function banner:Paint(w,h)
        draw.RoundedBox(5,0,0,w,h,Color(27,28,32))
        surface.SetDrawColor(150,39,36);surface.DrawRect(0,0,3,h)
        draw.SimpleText(title,"DermaDefaultBold",13,16,color_white,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
        draw.SimpleText(L("ХЭЛЛОУИНСКИЙ НОЖ", "HALLOWEEN KNIFE", "FACA DE HALLOWEEN", "CUCHILLO DE HALLOWEEN"),"DermaDefault",13,33,Color(174,166,155),TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
    end
    panel:AddItem(banner)
    if description then panel:Help(description)end
end
local function binding(panel,entry)
    panel:Help(L(unpack(entry[1])))
    local binder=vgui.Create("DBinder",panel)
    binder:SetTall(30);binder:SetValue(GetConVar(entry[2]):GetInt())
    function binder:OnChange(value)
        local conflict=value<1 or value>255
        for _,other in ipairs(controls)do
            if other~=entry and GetConVar(other[2]):GetInt()==value then conflict=true end
        end
        if entry[2]~="halloween_knife_grab_key" then
            conflict=conflict or value==MOUSE_LEFT or value==MOUSE_RIGHT or value==KEY_SPACE or value==KEY_LSHIFT or (value>=KEY_1 and value<=KEY_4)
        end
        if conflict then
            self:SetValue(GetConVar(entry[2]):GetInt())
            notification.AddLegacy(L("Эта клавиша занята другим действием.", "This button is already used by another knife action.", "Esta tecla já é usada por outra ação da faca.", "Esta tecla ya se usa para otra acción del cuchillo."),NOTIFY_ERROR,4)
            return
        end
        RunConsoleCommand(entry[2],tostring(value))
    end
    panel:AddItem(binder)
end
hook.Add("PopulateToolMenu","HalloweenKnife.CategorizedSettings",function()
    local function page(id,title,build)
        spawnmenu.AddToolMenuOption("Options",L("Хэллоуинский нож", "Halloween Knife", "Faca de Halloween", "Cuchillo de Halloween"),id,title,"","",build)
    end
    page("HalloweenKnifeControls",L("1. Управление", "1. Controls", "1. Controles", "1. Controles"),function(panel)
        heading(panel,L("УПРАВЛЕНИЕ", "CONTROLS", "CONTROLES", "CONTROLES"),L("Щёлкни по кнопке, затем нажми нужную клавишу. Подсказки HUD показывают твои назначения.", "Click a button, then press your preferred key. HUD prompts follow your bindings.", "Clique no botão e pressione a tecla desejada. O HUD mostra a tecla atribuída.", "Haz clic en el botón y pulsa la tecla que prefieras. Las indicaciones del HUD muestran tu configuración."))
        for _,entry in ipairs(controls)do binding(panel,entry)end
        panel:Help(L("Если форма Призрака назначена на Q, удерживай Q для меню спавна. Alt+Q переключает форму. Короткое Q фиксирует камеру от третьего лица.", "When Shape uses Q: hold Q opens the spawn menu; Alt+Q toggles Shape. Q alone locks the third-person camera.", "Se a forma de Fantasma estiver no Q, segure Q para abrir o menu de criação. Alt+Q alterna a forma. Um toque em Q trava a câmera em terceira pessoa.", "Si asignas la forma de Fantasma a Q, mantén Q para abrir el menú de creación. Alt+Q alterna la forma. Pulsa Q brevemente para fijar la cámara en tercera persona."))
        panel:Help(L("Хватка: ЛКМ наносит удар. Для казни удерживай ПКМ и введи комбинацию из 1–4. Жертва чередует A и D, чтобы вырваться.", "Grab: LMB to Stab. Hold RMB and enter a 1-4 sequence to execute. Victims alternate A / D to escape.", "Agarrão: clique esquerdo para golpear. Para executar, segure o botão direito e digite uma sequência com as teclas 1–4. A vítima alterna A e D para escapar.", "Agarre: clic izquierdo para apuñalar. Para ejecutar, mantén el botón derecho e introduce una secuencia con las teclas 1–4. La víctima alterna A y D para escapar."))
    end)
    page("HalloweenKnifeAbilities",L("2. Способности", "2. Abilities", "2. Habilidades", "2. Habilidades"),function(panel)
        heading(panel,L("НАБОР СПОСОБНОСТЕЙ", "ABILITY LOADOUT", "CONJUNTO DE HABILIDADES", "CONFIGURACIÓN DE HABILIDADES"),L("Выбери способность для каждой из трёх ячеек.", "Choose which ability each of your three slots activates.", "Escolha a habilidade de cada um dos três espaços.", "Elige la habilidad de cada una de las tres ranuras."))
        for i=1,3 do
            local slot=i;local cv="halloween_knife_ability_slot"..slot
            panel:Help(string.format(L("Ячейка %d — %s", "Slot %d — %s", "Espaço %d — %s", "Ranura %d — %s"), slot, HalloweenKnifeHuntKeyName("ability"..slot)))
            local combo=vgui.Create("DComboBox",panel);combo:SetTall(30)
            local hunt = HalloweenKnifeHunt
            local selected = hunt.Abilities[GetConVar(cv):GetInt()]
            local empty = L("Нет", "None", "Nenhuma", "Ninguna")
            combo:SetValue(selected and hunt.AbilityName(selected) or empty)
            combo:AddChoice(empty,0)
            for id,ability in ipairs(hunt.Abilities)do combo:AddChoice(hunt.AbilityName(ability),id)end
            function combo:OnSelect(_,_,value)RunConsoleCommand(cv,tostring(value))end
            panel:AddItem(combo)
        end
        panel:Help(L("Пассивная «Слежка I» раскрывает цели в пределах 600 юнитов на 2 секунды. Значок появляется после завершения ступени.", "Passive Stalk I: 2 seconds of visibility within 600 units. Its icon appears only once the stage is complete.", "Espreita I passiva revela alvos a até 600 unidades por 2 segundos. O ícone aparece após concluir o nível.", "Acecho I pasivo revela objetivos a 600 unidades o menos durante 2 segundos. El icono aparece al completar la fase."))
        panel:Help(L("Импульс обнаружения раскрывает подходящих живых игроков на карте на 8 секунд.", "Detection Pulse reveals eligible living players across the map for 8 seconds.", "Pulso de detecção revela jogadores vivos elegíveis no mapa por 8 segundos.", "Pulso de detección revela a los jugadores vivos válidos de todo el mapa durante 8 segundos."))
        panel:Help(L("Разлом реальности быстро переключает форму Призрака. Выход из формы оглушает видимые цели рядом. Затмение затемняет обзор жертв поблизости.", "Reality Tear switches Shape in an emergency and stuns nearby visible targets when leaving Shape. Blackout darkens the vision of nearby victims.", "Fenda da realidade alterna a forma de Fantasma de emergência. Sair dela atordoa alvos visíveis próximos. Apagão escurece a visão das vítimas próximas.", "Grieta de realidad alterna la forma de Fantasma en una emergencia. Al salir, aturde a los objetivos visibles cercanos. Apagón oscurece la vista de las víctimas cercanas."))
        panel:Help(L("Повторяющиеся способности отключаются. Пустая ячейка сохраняет обычное действие GMod. Перестановка способностей сохраняет их перезарядки.", "Duplicate abilities are disabled. Empty slots keep your normal GMod binding. Changing slots does not reset cooldowns.", "Habilidades duplicadas são desativadas. Espaços vazios mantêm a função normal da tecla no GMod. Trocar os espaços preserva as recargas.", "Las habilidades duplicadas se desactivan. Las ranuras vacías conservan el control normal de GMod. Cambiar las ranuras conserva las recargas."))
        panel:Help(L("Цель рядом или наблюдатель, смотрящий на тебя, может заблокировать смену формы Призрака. Дистанции задаёт сервер. Стены закрывают обзор.", "Nearby targets or observers looking at you may block Shape transitions. The server sets these distances. Walls block line of sight.", "Alvos próximos ou observadores olhando na sua direção podem impedir a mudança de forma. O servidor define as distâncias. Paredes bloqueiam a visão.", "Un objetivo cercano o un observador que te mire puede impedir el cambio de forma. El servidor define las distancias. Las paredes bloquean la visión."))
    end)
    page("HalloweenKnifeDisplay",L("3. HUD и постановочные сцены", "3. HUD & Cinematics", "3. HUD e cenas", "3. HUD y cinemáticas"),function(panel)
        heading(panel,L("HUD И ПОСТАНОВОЧНЫЕ СЦЕНЫ", "HUD & CINEMATICS", "HUD E CENAS", "HUD Y CINEMÁTICAS"),L("Настрой читаемость HUD и сделай чистый кадр во время казни.", "Adjust readability and keep executions clear for screenshots.", "Ajuste a legibilidade do HUD e deixe a tela livre para capturas durante as execuções.", "Ajusta la legibilidad del HUD y despeja la pantalla para capturas durante las ejecuciones."))
        panel:CheckBox(L("Следы крови в реальном времени (Viper)", "Realtime blood trails (Viper)", "Rastros de sangue em tempo real (Viper)", "Rastros de sangre en tiempo real (Viper)"),"halloween_knife_trailing_enabled")
        panel:NumSlider(L("Интенсивность крови (0 — выкл.)", "Blood effect intensity (0 = off)", "Intensidade do efeito de sangue (0 = desativado)", "Intensidad del efecto de sangre (0 = desactivado)"),"halloween_knife_blood",0,1.5,2)
        panel:NumSlider(L("Размер HUD", "HUD size", "Tamanho do HUD", "Tamaño del HUD"),"halloween_knife_hud_scale",.7,1.3,2)
        panel:CheckBox(L("Скрыть HUD во время казней", "Hide HUD during executions", "Ocultar HUD durante execuções", "Ocultar el HUD durante las ejecuciones"),"halloween_knife_hide_execution_hud")
        panel:CheckBox(L("Показывать предупреждение «ЗА ТОБОЙ СЛЕДЯТ»", "Show YOU ARE BEING STALKED warning", "Mostrar aviso ESTÃO ESPIANDO VOCÊ", "Mostrar el aviso TE ESTÁN ACECHANDO"),"halloween_knife_stalk_warning")
        panel:Help(L("HUD вернётся после казни. Меню Q остаётся доступным.", "HUD returns when the execution ends. This setting leaves the Q menu available.", "O HUD volta após a execução. O menu Q continua disponível.", "El HUD vuelve al terminar la ejecución. El menú Q sigue disponible."))
        panel:Help(L("Кольцо формы Призрака показывает восстановление. Синие полосы рывка пополняются по отдельности, пока форма активна.", "The Shape ring shows recovery. Blue dash bars refill individually while you are in Shape.", "O círculo da forma de Fantasma mostra a recuperação. As barras azuis de arrancada se recarregam individualmente enquanto a forma está ativa.", "El anillo de la forma de Fantasma muestra la recuperación. Las barras azules de embestida se recargan por separado mientras la forma está activa."))
    end)
    page("HalloweenKnifeKnockdown",L("5. Оглушение и сбивание Майкла", "5. Myers stun / knockdown", "5. Atordoar e derrubar Myers", "5. Aturdir y derribar a Myers"),function(panel)
        heading(panel,L("ОГЛУШЕНИЕ И СБИВАНИЕ МАЙКЛА", "MYERS STUN / KNOCKDOWN", "ATORDOAR E DERRUBAR MYERS", "ATURDIR Y DERRIBAR A MYERS"),L("Настройки сервера доступны хосту и администраторам. Анимации падения и подъёма проигрываются целиком.", "Server settings: host/admin only. Original fall and get-up animations play in full.", "Configurações do servidor para o anfitrião e administradores. As animações de queda e recuperação são reproduzidas por inteiro.", "Ajustes del servidor para el anfitrión y administradores. Las animaciones de caída y recuperación se reproducen por completo."))
        local check=panel:CheckBox(L("Разрешить пошатывание и сбивание с ног", "Enable stagger and knockdown", "Ativar desequilíbrio e queda", "Activar tambaleo y derribo"),"")
        local enabled=GetConVar("halloween_knife_knockdown_enabled")
        check:SetValue(enabled and enabled:GetBool() and 1 or 0)
        function check:OnChange(value)RunConsoleCommand("halloween_knife_set_knockdown","enabled",value and "1" or "0")end
        for _,row in ipairs({{L("Урон для сбивания с ног", "Damage needed for knockdown", "Dano necessário para derrubar", "Daño necesario para derribar"),"threshold",1,2000,45},{L("Минимальное время восстановления (сек.)", "Minimum recovery time (seconds)", "Tempo mínimo de recuperação (segundos)", "Tiempo mínimo de recuperación (segundos)"),"duration",1,15,4}})do
            local key=row[2];local slider=panel:NumSlider(row[1],"",row[3],row[4],0)
            local cv=GetConVar("halloween_knife_knockdown_"..key);slider:SetValue(cv and cv:GetFloat() or row[5])
            function slider:OnValueChanged(value)RunConsoleCommand("halloween_knife_set_knockdown",key,tostring(value))end
        end
        panel:Help(L("Чтобы восстановиться после падения, нажми ПРОБЕЛ 20 раз. На 80% удерживай клавишу хватки 1 секунду, глядя на отмеченную цель, для казни с земли. На 100% Майкл поднимется. Падение длится 3,17 с, подъём — 7 с. Сильные удары прерывают хватку. Казни и форма Призрака защищены.", "Tap SPACE 20 times to recover while downed. At 80%, hold your grab key for 1 second on the marked target for a downed execution. At 100%, Myers gets up. Fall: 3.17 s; get up: 7 s. Strong hits interrupt grabs; executions and Shape stay protected.", "Pressione ESPAÇO 20 vezes para se recuperar após cair. A 80%, segure a tecla de agarrar por 1 segundo olhando para o alvo marcado para executar do chão. A 100%, Myers se levanta. Queda de 3,17 s e recuperação de 7 s. Golpes fortes interrompem agarrões. Execuções e a forma de Fantasma permanecem protegidas.", "Pulsa ESPACIO 20 veces para recuperarte tras el derribo. Al 80 %, mantén pulsada la tecla de agarre 1 segundo mientras miras al objetivo marcado para ejecutar desde el suelo. Al 100 %, Myers se levanta. La caída dura 3,17 s y levantarse lleva 7 s. Los golpes fuertes interrumpen los agarres. Las ejecuciones y la forma de Fantasma están protegidas."))
    end)
    page("HalloweenKnifeAudio",L("4. Звук", "4. Audio", "4. Áudio", "4. Sonido"),function(panel)
        heading(panel,L("ЗВУК", "AUDIO", "ÁUDIO", "SONIDO"),L("Громкость способностей и реплик жертв настраивается отдельно.", "Set ability volume and victim dialogue separately.", "Ajuste separadamente o volume das habilidades e das falas das vítimas.", "Ajusta por separado el volumen de las habilidades y de las voces de las víctimas."))
        panel:NumSlider(L("Громкость звуков охоты", "Hunt sound volume", "Volume dos sons de caça", "Volumen de los sonidos de caza"),"halloween_knife_hunt_volume",0,1,2)
        panel:NumSlider(L("Музыка погони / казни", "Chase / execution music", "Música de perseguição / execução", "Música de persecución / ejecución"),"halloween_knife_music_volume",0,1,2)
        panel:NumSlider(L("Сердцебиение после падения", "Downed heartbeat", "Batimento cardíaco ao cair", "Latido del corazón tras el derribo"),"halloween_knife_heartbeat_volume",0,1,2)
        panel:CheckBox(L("Голоса жертв при хватках и казнях", "Victim voices during grabs and executions", "Vozes das vítimas durante agarrões e execuções", "Voces de las víctimas durante agarres y ejecuciones"),"halloween_knife_victim_voices")
        panel:Help(L("Отключение голосов убирает мольбы, звуки удушья и реплики при казни. Удары и эффекты способностей слышны.", "Disabling voices mutes pleas, choking and execution voices. Knife impacts and ability effects remain audible.", "Desativar as vozes silencia súplicas, engasgos e falas nas execuções. Golpes de faca e efeitos de habilidades continuam audíveis.", "Desactivar las voces silencia súplicas, ahogos y voces de ejecución. Los impactos del cuchillo y los efectos de las habilidades siguen oyéndose."))
    end)
end)
