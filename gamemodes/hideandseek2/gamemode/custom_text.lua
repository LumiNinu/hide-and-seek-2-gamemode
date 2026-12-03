--[[ CUSTOM TEXT OVERRIDES
Переопредели любой текст режима здесь, не трогая language.lua.
Ключи - те же, что в HS2_LANG. Примеры:
HS2_CUSTOM.ru.msg_round_started = "Раунд начался! Киллер: %s"
HS2_CUSTOM.en.hud_tasks = "Tasks: %s/%s"
]]

-- es добавлен: без него переопределить испанский текст было нельзя
HS2_CUSTOM = HS2_CUSTOM or { en = {}, ru = {}, pt = {}, es = {} }
HS2_CUSTOM.es = HS2_CUSTOM.es or {}