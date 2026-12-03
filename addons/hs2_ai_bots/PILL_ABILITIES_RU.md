# V29 — первый проход по исходникам способностей

База: 1262c9e, gamemodes/hideandseek2/gamemode/addons и characters.lua, hs2_binds.lua, hs2_killercd.lua, hs2_pilltweaks.lua.
Изменения только в standalone AI. Не устанавливать флаги раскрытия, не подменять cooldown, не имитировать клиентские net-сообщения.

- Pumpkin_Rabbit: выбранный в characters.lua pill_pumpkinrabbitmod из tewg_collection/autorun/include/toyboxmod.lua использует m2CD (45 с) и PRwallhaksmod на целях. Старый адаптер проверял PRwallhaks/_lastWallUse от pill_PRtoybox из pumpkin_rabbit/autorun/include/pr.lua. Исправлен вызов/подтверждение и источник ауры.
- The_Aka_Manto: akamanto/autorun/include/akamanto.lua запрещает M1 в тишине и 2 с после раннего выхода. При видимом противнике близко к дистанции удара прекращать тишину штатным ПКМ, если до естественного окончания ещё больше 2,2 с. Учитывать нативные блокировки и 30-секундный cooldown.
- The_Withered_Bon: withered_bon/autorun/include/pill_thetuckingbon_withered.lua содержит ActivateKeybind_noodles_bon, отдельный ожидаемый AI hook не найден. Normal Bon hook в bon/autorun/include/pill_thetuckingbon.lua фильтрует форму. Вызов только фактического callback через HS2_RunPillInput, без создания своих ragdoll/флагов. Щит — V, true form — 1. Учитывать возврат к телу и настоящие outline_witheredbon_gentoi / _distance (клиент использует IgnoreZ). Проверить переноску и возврат на карте.
- Ignited_Bonnie: подтверждение активации по BonnieRushdown_Gentoi_Duration; не запускать повторно при активном рывке.
- Sonic_EXE: подтверждение dash по exeDashCD. Sonic_EYX: подтверждение входа в невидимость по isInvisible; отмена остаётся штатной.
- Nosey: подтверждать изменение окна скана, не считать отправку кнопки успехом.
- Bon: HS2_WH_BON читать по id персонажа, не по предполагаемому полю formTable.
- Locust: выбор места TV на перекрёстке или большой NAV-зоне, не в узком проходе; подтверждение создания по числу TV. Домен/телепорт не автоматизированы: pack использует клиентский выбор/Locust_teleport.
- Herobrine: уважать нативную блокировку удара; spectral sight уже реализован. Fog cloak переключает MOVETYPE_NOCLIP и NotSolid, а allowed() требует WALK/LADDER. Не включать автоматически до отдельного безопасного контроллера полёта/выхода.
- Indoraptor: roar уже подтверждается cooldown, соответствует 5-секундному halo. Thermal vision — визуальный эффект, не даёт нового WH в AI. Не добавлять wall vision по флагу TV_ON.
- Bendy, Ao Oni, Michael Myers и survivor kits: существующие адаптеры сохранены; не заявлять завершённый аудит всех способностей. Bendy portal travel, Locust domain и Herobrine flight требуют отдельной реализации.

Проверка: GMod с соответствующими персонажами, hs2_ai_visual 1, наблюдение за native effect confirmed / pack did not activate, сравнение со штатным HUD и cooldown, тест при stun/lock/LMS. Статические проверки не подтверждают работу в игре.

Дополнение: Bendy (bendy/autorun/include/pill_redrawnbattleisland.lua) — учитывать redrawn_abilityprvention, DisablePlayerMovement_gentoi_redrawn_stun и EnterPortal_redrawn; подтверждать начало grasp/cutout по Ability3/2_cooldown и создание портала по PortalCount. Cutout создаётся позже анимацией. Поисковые способности и тихое размещение объектов не прерывают активный проход/прыжок/аварийный выход; выбор портала для телепорта пока не реализован.

## V30 — специальные способности
Locust и Bendy: общий штатный серверный выход вынесен из net.Receive; игроки продолжают использовать меню, боты выбирают собственный TV/портал через проверенные серверные функции. Выход проверяется на свободный корпус и пол; повторная проверка перед появлением, при исчезновении цели предусмотрено завершение домена/портала. Выбор только по наблюдению, действительной ауре или памяти, выигрыш расстояния >=350 units. Locust расходует выбранный TV как в клиенте; Bendy требует вход в радиусе 160. Для обоих изменены файлы самого режима, обновлять вместе с аддоном.
Myers: штатный ToggleSense, Stalk до 4 с при видимой цели, форма с нативным ToggleShape и Reality на выходе. Herobrine: штатный R, отдельный контроллер FLY/NOCLIP до allowed(), короткий проверенный участок с опорой и выход через реальный R. Пока намеренно не планирует полёт сквозь стены/между этажами; это безопасное сближение, не полноценный 3D-поиск. Ao Oni: не атаковать в маскировке, подходить шагом, выходить в реальном радиусе способности. Тесты в GMod обязательны, в особенности прерывание раунда, смена персонажа и динамические препятствия.

V30.1: hs2_ai_special_abilities 0 отключает новые телепорты и вход в режим FLY/NOCLIP; уже активный режим старается штатно завершиться. Телепорты повторно проверяют раунд и блокировки; Bendy проверяет подход к входу. Для полёта проверяется полный стоячий hull, без искусственного прохода сквозь стену. Runtime ошибок специального контроллера защищён xpcall. Тест в GMod не выполнен.
