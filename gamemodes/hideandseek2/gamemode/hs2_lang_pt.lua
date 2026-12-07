--[[ HS2 LANGUAGE PT-BR (português do Brasil). Override qualquer chave em custom_text.lua ]]
-- Carregado de shared.lua imediatamente após HS2_T.

HS2 = HS2 or {}
HS2_LANG = HS2_LANG or {}
HS2_LANG.en, HS2_LANG.ru, HS2_LANG.pt = HS2_LANG.en or {}, HS2_LANG.ru or {}, HS2_LANG.pt or {}
HS2_CUSTOM = HS2_CUSTOM or { en = {}, ru = {}, pt = {} }
HS2_CUSTOM.pt = HS2_CUSTOM.pt or {}

if CLIENT and not GetConVar("hs2_language") then
	CreateClientConVar("hs2_language", "ru", true, true)
end

HS2_LANG_LIST = { "ru", "en", "pt", "es" }

local function Norm(s)
	return (string.gsub(string.Trim(tostring(s or "")), "%s+", " "))
end

function HS2_LangNorm(l)
	l = Norm(l):lower():gsub("_", "-")
	local base = l:match("^(%a%a)%-") or l
	if base == "ru" or base == "uk" or base == "be" or l == "russian" or l == "ukrainian" then return "ru" end
	if base == "pt" or l == "br" or l == "brazilian" or l == "portuguese" then return "pt" end
	if base == "es" or l == "spanish" then return "es" end
	if base == "en" or l == "english" then return "en" end
end

function HS2_LangOf(ply)
	if CLIENT then return HS2_LangNorm(GetConVarString("hs2_language")) or "en" end
	if not isstring(ply) and IsValid(ply) and ply:IsPlayer() then
		return HS2_LangNorm(ply:GetInfo("hs2_language")) or "en"
	end
	return "en"
end

function HS2_IsRU(ply) return HS2_LangOf(ply) == "ru" end
function HS2_IsEN(ply) return HS2_LangOf(ply) == "en" end
function HS2_IsPT(ply) return HS2_LangOf(ply) == "pt" end
function HS2_IsES(ply) return HS2_LangOf(ply) == "es" end

-- Coleção de strings PT (pré-traduzidas via HS2_PT_INLINE e padrões)
HS2_PT_INLINE, HS2_PT_PATTERNS, HS2_PT_MISSED = HS2_PT_INLINE or {}, HS2_PT_PATTERNS or {}, HS2_PT_MISSED or {}
local PT_INDEX, PT_CACHE, PT_CACHE_N, PT_MISS_N = {}, {}, 0, 0

function HS2_PT_Reindex()
	PT_INDEX, PT_CACHE, PT_CACHE_N = {}, {}, 0
	for k, v in pairs(HS2_PT_INLINE) do PT_INDEX[Norm(k)] = v end
end

function HS2_PT_MarkMissing(s)
	if PT_MISS_N > 2000 or HS2_PT_MISSED[s] then return end
	HS2_PT_MISSED[s] = true; PT_MISS_N = PT_MISS_N + 1
end

local function Pad(src, out)
	if string.sub(src, 1, 1) == " " and string.sub(out, 1, 1) ~= " " then out = " " .. out end
	if string.sub(src, -1) == " " and string.sub(out, -1) ~= " " then out = out .. " " end
	return out
end

function HS2_PT_Lookup(s)
	if not isstring(s) or s == "" then return nil end
	local c = PT_CACHE[s]; if c ~= nil then return c or nil end
	local out = HS2_PT_INLINE[s] or PT_INDEX[Norm(s)]
	if out then out = Pad(s, out) end
	if not out then
		for _, p in ipairs(HS2_PT_PATTERNS) do
			local a, b = string.match(s, p[1])
			if a then
				local ok, res = pcall(string.format, p[2], a, b)
				if ok then out = Pad(s, res) break end
			end
		end
	end
	if not out then HS2_PT_MarkMissing(s) end
	if PT_CACHE_N > 500 then PT_CACHE, PT_CACHE_N = {}, 0 end
	PT_CACHE[s] = out or false; PT_CACHE_N = PT_CACHE_N + 1
	return out
end

local function Fmt(s, ...)
	if select("#", ...) == 0 then return s end
	local ok, out = pcall(string.format, s, ...); return ok and out or s
end

-- HS2_T com suporte a PT: HS2_T("chave", ...) ou HS2_T(ply, "chave", ...)
function HS2_T(a, ...)
	local ply, key
	if isstring(a) then key = a else ply, key = a, ... end
	if not isstring(key) then return "" end
	local lang = HS2_LangOf(ply)
	local L, custom = HS2_LANG[lang] or HS2_LANG.en, HS2_CUSTOM[lang]
	local s = (custom and custom[key]) or L[key] or HS2_LANG.en[key] or HS2_LANG.ru[key]
	if not s then
		local k2 = Norm(key)
		s = (custom and custom[k2]) or L[k2] or HS2_LANG.en[k2] or HS2_LANG.ru[k2] or k2
		if lang == "pt" then HS2_PT_MarkMissing("key: " .. k2) end
	end
	if isstring(a) then return Fmt(s, ...) end
	return Fmt(s, select(2, ...))
end

-- HS2_TR com suporte a PT: HS2_TR(ru, en, pt) ou HS2_TR(ply, ru, en, pt)
function HS2_TR(a, b, c, d, e)
	local ply, ru, en, pt, es
	if isstring(a) then ru, en, pt, es = a, b, c, d else ply, ru, en, pt, es = a, b, c, d, e end
	local lang = HS2_LangOf(ply)
	-- compatibilidade: HS2_TR("ru","en") retorna código do idioma
	if ru == "ru" and en == "en" and pt == nil then return lang end
	if lang == "ru" then return ru or en or "" end
	if lang == "es" then
		if isstring(es) and es ~= "" then return es end
		return (HS2_ES_Lookup and HS2_ES_Lookup(en)) or (HS2_ES_Lookup and HS2_ES_Lookup(ru)) or en or ru or ""
	end
	if lang ~= "pt" then return en or ru or "" end
	if isstring(pt) and pt ~= "" then return pt end
	return HS2_PT_Lookup(en) or HS2_PT_Lookup(ru) or en or ru or ""
end

-- Nome do personagem no idioma do jogador
function HS2_CharDesc(char, ply)
	if not istable(char) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return char.desc_pt or HS2_PT_Lookup(char.desc_en or "") or char.desc_en or char.desc or ""
	end
	if lang == "es" then return char.desc_es or (HS2_ES_Lookup and HS2_ES_Lookup(char.desc_en or "")) or char.desc_en or char.desc or "" end
	if lang == "en" then return char.desc_en or char.desc or "" end
	return char.desc or char.desc_en or ""
end

-- Obter nome do item de emoção
local function HS2_EmoteNamePT(e, ply)
	if not e then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return e.pt or HS2_PT_Lookup(e.en or "") or e.en or e.id or ""
	end
	if lang == "en" then return e.en or e.id or "" end
	return e.ru or e.id or ""
end

-- Obter nome do personagem (wrapper para uso em hs2_charmenu e outros)
local function HS2_CharNamePT(char, ply)
	if not istable(char) then return "?" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return char.name_pt or char.name_en or char.name or (char.id and string.gsub(char.id, "_", " ")) or "?"
	end
	if lang == "en" then return char.name_en or char.name or (char.id and string.gsub(char.id, "_", " ")) or "?" end
	return char.name or char.name_en or (char.id and string.gsub(char.id, "_", " ")) or "?"
end

-- Obter nome da habilidade (usado em hs2_abilityhud e hs2_charmenu)
local function HS2_AbilityNamePT(ability, ply)
	if not istable(ability) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return ability.name_pt or HS2_PT_Lookup(ability.name_en or "") or ability.name_en or ability.name or ""
	end
	if lang == "en" then return ability.name_en or ability.name or "" end
	return ability.name or ability.name_en or ""
end

-- Obter descrição da habilidade
local function HS2_AbilityDescPT(ability, ply)
	if not istable(ability) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return ability.desc_pt or HS2_PT_Lookup(ability.desc_en or "") or ability.desc_en or ability.desc or ""
	end
	if lang == "en" then return ability.desc_en or ability.desc or "" end
	return ability.desc or ability.desc_en or ""
end

-- Obter nome do item do menu (personagem/emoção)
local function HS2_ItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item do menu
local function HS2_ItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do tipo de habilidade para o HUD
local function HS2_AbilityTypeNamePT(typeName, ply)
	if not isstring(typeName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(typeName) or typeName
	end
	return typeName
end

-- Obter descrição de tipo de habilidade para o HUD
local function HS2_AbilityTypeDescPT(typeName, ply)
	if not isstring(typeName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(typeName .. "_desc") or HS2_PT_Lookup(typeName) or typeName
	end
	return typeName
end

-- Obter nome da tarefa
local function HS2_TaskNamePT(taskName, ply)
	if not isstring(taskName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(taskName) or taskName
	end
	return taskName
end

-- Obter descrição da tarefa
local function HS2_TaskDescPT(taskName, ply)
	if not isstring(taskName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(taskName .. "_desc") or HS2_PT_Lookup(taskName) or taskName
	end
	return taskName
end

-- Obter nome da recompensa
local function HS2_RewardNamePT(rewardName, ply)
	if not isstring(rewardName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(rewardName) or rewardName
	end
	return rewardName
end

-- Obter descrição da recompensa
local function HS2_RewardDescPT(rewardName, ply)
	if not isstring(rewardName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(rewardName .. "_desc") or HS2_PT_Lookup(rewardName) or rewardName
	end
	return rewardName
end

-- Obter nome do status
local function HS2_StatusNamePT(statusName, ply)
	if not isstring(statusName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(statusName) or statusName
	end
	return statusName
end

-- Obter descrição do status
local function HS2_StatusDescPT(statusName, ply)
	if not isstring(statusName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(statusName .. "_desc") or HS2_PT_Lookup(statusName) or statusName
	end
	return statusName
end

-- Obter nome do prêmio
local function HS2_PrizeNamePT(prizeName, ply)
	if not isstring(prizeName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(prizeName) or prizeName
	end
	return prizeName
end

-- Obter descrição do prêmio
local function HS2_PrizeDescPT(prizeName, ply)
	if not isstring(prizeName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(prizeName .. "_desc") or HS2_PT_Lookup(prizeName) or prizeName
	end
	return prizeName
end

-- Obter nome da moeda
local function HS2_CurrencyNamePT(currencyName, ply)
	if not isstring(currencyName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(currencyName) or currencyName
	end
	return currencyName
end

-- Obter descrição da moeda
local function HS2_CurrencyDescPT(currencyName, ply)
	if not isstring(currencyName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(currencyName .. "_desc") or HS2_PT_Lookup(currencyName) or currencyName
	end
	return currencyName
end

-- Obter nome do item de loja
local function HS2_ShopItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de loja
local function HS2_ShopItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome da habilidade de pílula
local function HS2_PillAbilityNamePT(ability, ply)
	if not istable(ability) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return ability.name_pt or HS2_PT_Lookup(ability.name_en or "") or ability.name_en or ability.name or ""
	end
	if lang == "en" then return ability.name_en or ability.name or "" end
	return ability.name or ability.name_en or ""
end

-- Obter descrição da habilidade de pílula
local function HS2_PillAbilityDescPT(ability, ply)
	if not istable(ability) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return ability.desc_pt or HS2_PT_Lookup(ability.desc_en or "") or ability.desc_en or ability.desc or ""
	end
	if lang == "en" then return ability.desc_en or ability.desc or "" end
	return ability.desc or ability.desc_en or ""
end

-- Obter nome do efeito
local function HS2_EffectNamePT(effectName, ply)
	if not isstring(effectName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(effectName) or effectName
	end
	return effectName
end

-- Obter descrição do efeito
local function HS2_EffectDescPT(effectName, ply)
	if not isstring(effectName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(effectName .. "_desc") or HS2_PT_Lookup(effectName) or effectName
	end
	return effectName
end

-- Obter nome do tema
local function HS2_ThemeNamePT(themeName, ply)
	if not isstring(themeName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(themeName) or themeName
	end
	return themeName
end

-- Obter descrição do tema
local function HS2_ThemeDescPT(themeName, ply)
	if not isstring(themeName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(themeName .. "_desc") or HS2_PT_Lookup(themeName) or themeName
	end
	return themeName
end

-- Obter nome do modo de jogo
local function HS2_GameModeNamePT(modeName, ply)
	if not isstring(modeName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(modeName) or modeName
	end
	return modeName
end

-- Obter descrição do modo de jogo
local function HS2_GameModeDescPT(modeName, ply)
	if not isstring(modeName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(modeName .. "_desc") or HS2_PT_Lookup(modeName) or modeName
	end
	return modeName
end

-- Obter nome da equipe
local function HS2_TeamNamePT(teamName, ply)
	if not isstring(teamName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(teamName) or teamName
	end
	return teamName
end

-- Obter descrição da equipe
local function HS2_TeamDescPT(teamName, ply)
	if not isstring(teamName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(teamName .. "_desc") or HS2_PT_Lookup(teamName) or teamName
	end
	return teamName
end

-- Obter nome do papel
local function HS2_RoleNamePT(roleName, ply)
	if not isstring(roleName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(roleName) or roleName
	end
	return roleName
end

-- Obter descrição do papel
local function HS2_RoleDescPT(roleName, ply)
	if not isstring(roleName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(roleName .. "_desc") or HS2_PT_Lookup(roleName) or roleName
	end
	return roleName
end

-- Obter nome do status do jogador
local function HS2_PlayerStatusNamePT(statusName, ply)
	if not isstring(statusName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(statusName) or statusName
	end
	return statusName
end

-- Obter descrição do status do jogador
local function HS2_PlayerStatusDescPT(statusName, ply)
	if not isstring(statusName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(statusName .. "_desc") or HS2_PT_Lookup(statusName) or statusName
	end
	return statusName
end

-- Obter nome do comando
local function HS2_CommandNamePT(commandName, ply)
	if not isstring(commandName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(commandName) or commandName
	end
	return commandName
end

-- Obter descrição do comando
local function HS2_CommandDescPT(commandName, ply)
	if not isstring(commandName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(commandName .. "_desc") or HS2_PT_Lookup(commandName) or commandName
	end
	return commandName
end

-- Obter nome da configuração
local function HS2_SettingNamePT(settingName, ply)
	if not isstring(settingName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(settingName) or settingName
	end
	return settingName
end

-- Obter descrição da configuração
local function HS2_SettingDescPT(settingName, ply)
	if not isstring(settingName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(settingName .. "_desc") or HS2_PT_Lookup(settingName) or settingName
	end
	return settingName
end

-- Obter nome da opção
local function HS2_OptionNamePT(optionName, ply)
	if not isstring(optionName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(optionName) or optionName
	end
	return optionName
end

-- Obter descrição da opção
local function HS2_OptionDescPT(optionName, ply)
	if not isstring(optionName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(optionName .. "_desc") or HS2_PT_Lookup(optionName) or optionName
	end
	return optionName
end

-- Obter nome da categoria
local function HS2_CategoryNamePT(categoryName, ply)
	if not isstring(categoryName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(categoryName) or categoryName
	end
	return categoryName
end

-- Obter descrição da categoria
local function HS2_CategoryDescPT(categoryName, ply)
	if not isstring(categoryName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(categoryName .. "_desc") or HS2_PT_Lookup(categoryName) or categoryName
	end
	return categoryName
end

-- Obter nome da aba/tab
local function HS2_TabNamePT(tabName, ply)
	if not isstring(tabName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(tabName) or tabName
	end
	return tabName
end

-- Obter descrição da aba/tab
local function HS2_TabDescPT(tabName, ply)
	if not isstring(tabName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(tabName .. "_desc") or HS2_PT_Lookup(tabName) or tabName
	end
	return tabName
end

-- Obter nome do botão
local function HS2_ButtonNamePT(buttonName, ply)
	if not isstring(buttonName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(buttonName) or buttonName
	end
	return buttonName
end

-- Obter descrição do botão
local function HS2_ButtonDescPT(buttonName, ply)
	if not isstring(buttonName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(buttonName .. "_desc") or HS2_PT_Lookup(buttonName) or buttonName
	end
	return buttonName
end

-- Obter nome da mensagem
local function HS2_MessageNamePT(messageName, ply)
	if not isstring(messageName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(messageName) or messageName
	end
	return messageName
end

-- Obter descrição da mensagem
local function HS2_MessageDescPT(messageName, ply)
	if not isstring(messageName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(messageName .. "_desc") or HS2_PT_Lookup(messageName) or messageName
	end
	return messageName
end

-- Obter nome do aviso
local function HS2_WarningNamePT(warningName, ply)
	if not isstring(warningName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(warningName) or warningName
	end
	return warningName
end

-- Obter descrição do aviso
local function HS2_WarningDescPT(warningName, ply)
	if not isstring(warningName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(warningName .. "_desc") or HS2_PT_Lookup(warningName) or warningName
	end
	return warningName
end

-- Obter nome da dica
local function HS2_TipNamePT(tipName, ply)
	if not isstring(tipName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(tipName) or tipName
	end
	return tipName
end

-- Obter descrição da dica
local function HS2_TipDescPT(tipName, ply)
	if not isstring(tipName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(tipName .. "_desc") or HS2_PT_Lookup(tipName) or tipName
	end
	return tipName
end

-- Obter nome do alerta
local function HS2_AlertNamePT(alertName, ply)
	if not isstring(alertName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(alertName) or alertName
	end
	return alertName
end

-- Obter descrição do alerta
local function HS2_AlertDescPT(alertName, ply)
	if not isstring(alertName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(alertName .. "_desc") or HS2_PT_Lookup(alertName) or alertName
	end
	return alertName
end

-- Obter nome da notificação
local function HS2_NotificationNamePT(notificationName, ply)
	if not isstring(notificationName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(notificationName) or notificationName
	end
	return notificationName
end

-- Obter descrição da notificação
local function HS2_NotificationDescPT(notificationName, ply)
	if not isstring(notificationName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(notificationName .. "_desc") or HS2_PT_Lookup(notificationName) or notificationName
	end
	return notificationName
end

-- Obter nome do erro
local function HS2_ErrorNamePT(errorName, ply)
	if not isstring(errorName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(errorName) or errorName
	end
	return errorName
end

-- Obter descrição do erro
local function HS2_ErrorDescPT(errorName, ply)
	if not isstring(errorName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(errorName .. "_desc") or HS2_PT_Lookup(errorName) or errorName
	end
	return errorName
end

-- Obter nome do sucesso
local function HS2_SuccessNamePT(successName, ply)
	if not isstring(successName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(successName) or successName
	end
	return successName
end

-- Obter descrição do sucesso
local function HS2_SuccessDescPT(successName, ply)
	if not isstring(successName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(successName .. "_desc") or HS2_PT_Lookup(successName) or successName
	end
	return successName
end

-- Obter nome do aviso de sistema
local function HS2_SystemAlertNamePT(alertName, ply)
	if not isstring(alertName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(alertName) or alertName
	end
	return alertName
end

-- Obter descrição do aviso de sistema
local function HS2_SystemAlertDescPT(alertName, ply)
	if not isstring(alertName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(alertName .. "_desc") or HS2_PT_Lookup(alertName) or alertName
	end
	return alertName
end

-- Obter nome do sistema
local function HS2_SystemNamePT(systemName, ply)
	if not isstring(systemName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(systemName) or systemName
	end
	return systemName
end

-- Obter descrição do sistema
local function HS2_SystemDescPT(systemName, ply)
	if not isstring(systemName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(systemName .. "_desc") or HS2_PT_Lookup(systemName) or systemName
	end
	return systemName
end

-- Obter nome do módulo
local function HS2_ModuleNamePT(moduleName, ply)
	if not isstring(moduleName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(moduleName) or moduleName
	end
	return moduleName
end

-- Obter descrição do módulo
local function HS2_ModuleDescPT(moduleName, ply)
	if not isstring(moduleName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(moduleName .. "_desc") or HS2_PT_Lookup(moduleName) or moduleName
	end
	return moduleName
end

-- Obter nome do componente
local function HS2_ComponentNamePT(componentName, ply)
	if not isstring(componentName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(componentName) or componentName
	end
	return componentName
end

-- Obter descrição do componente
local function HS2_ComponentDescPT(componentName, ply)
	if not isstring(componentName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(componentName .. "_desc") or HS2_PT_Lookup(componentName) or componentName
	end
	return componentName
end

-- Obter nome do recurso
local function HS2_ResourceNamePT(resourceName, ply)
	if not isstring(resourceName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(resourceName) or resourceName
	end
	return resourceName
end

-- Obter descrição do recurso
local function HS2_ResourceDescPT(resourceName, ply)
	if not isstring(resourceName) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return HS2_PT_Lookup(resourceName .. "_desc") or HS2_PT_Lookup(resourceName) or resourceName
	end
	return resourceName
end

-- Obter nome do item de inventário
local function HS2_InventoryItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de inventário
local function HS2_InventoryItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de equipamento
local function HS2_GearItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de equipamento
local function HS2_GearItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade
local function HS2_AbilityItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade
local function HS2_AbilityItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de pílula
local function HS2_PillItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de pílula
local function HS2_PillItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de cosmético
local function HS2_CosmeticItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de cosmético
local function HS2_CosmeticItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de tarefa
local function HS2_TaskItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de tarefa
local function HS2_TaskItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de recompensa
local function HS2_RewardItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de recompensa
local function HS2_RewardItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de loja
local function HS2_ShopItemNamePT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de loja
local function HS2_ShopItemDescPT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de personagem
local function HS2_CharacterItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de personagem
local function HS2_CharacterItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de emoção
local function HS2_EmoteItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de emoção
local function HS2_EmoteItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de skin
local function HS2_SkinItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de skin
local function HS2_SkinItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de pílula de personagem
local function HS2_PillCharacterItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de pílula de personagem
local function HS2_PillCharacterItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de personagem
local function HS2_CharacterAbilityItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de personagem
local function HS2_CharacterAbilityItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de pílula
local function HS2_PillAbilityItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de pílula
local function HS2_PillAbilityItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de cosmético
local function HS2_CosmeticAbilityItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de cosmético
local function HS2_CosmeticAbilityItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de tarefa
local function HS2_TaskAbilityItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de tarefa
local function HS2_TaskAbilityItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de recompensa
local function HS2_RewardAbilityItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de recompensa
local function HS2_RewardAbilityItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de loja
local function HS2_ShopAbilityItemNamePT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de loja
local function HS2_ShopAbilityItemDescPT(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de personagem
local function HS2_CharacterAbilityItemNamePT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de personagem
local function HS2_CharacterAbilityItemDescPT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de pílula
local function HS2_PillAbilityItemNamePT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de pílula
local function HS2_PillAbilityItemDescPT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de cosmético
local function HS2_CosmeticAbilityItemNamePT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de cosmético
local function HS2_CosmeticAbilityItemDescPT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de tarefa
local function HS2_TaskAbilityItemNamePT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de tarefa
local function HS2_TaskAbilityItemDescPT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de recompensa
local function HS2_RewardAbilityItemNamePT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de recompensa
local function HS2_RewardAbilityItemDescPT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

-- Obter nome do item de habilidade de loja
local function HS2_ShopAbilityItemNamePT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.name_pt or item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or ""
	end
	if lang == "en" then return item.name_en or item.name or (item.id and string.gsub(item.id, "_", " ")) or "" end
	return item.name or item.name_en or (item.id and string.gsub(item.id, "_", " ")) or ""
end

-- Obter descrição do item de habilidade de loja
local function HS2_ShopAbilityItemDescPT2(item, ply)
	if not istable(item) then return "" end
	local lang = HS2_LangOf(ply)
	if lang == "pt" then
		return item.desc_pt or HS2_PT_Lookup(item.desc_en or "") or item.desc_en or item.desc or ""
	end
	if lang == "en" then return item.desc_en or item.desc or "" end
	return item.desc or item.desc_en or ""
end

if CLIENT then
	local TEAM_NAMES = {
		ru = { "Ожидание", "Выживший", "Киллер" },
		en = { "Waiting", "Survivor", "Killer" },
		pt = { "Aguardando", "Sobrevivente", "Assassino" },
		es = { "Esperando", "Superviviente", "Asesino" },
	}
	local function ApplyTeamNames()
		local t = TEAM_NAMES[HS2_LangOf()] or TEAM_NAMES.en
		team.SetUp(TEAM_HS_WAITING, t[1], Color(180,180,180), false)
		team.SetUp(TEAM_HS_SURVIVOR, t[2], Color(80,180,80), false)
		team.SetUp(TEAM_HS_KILLER, t[3], Color(220,60,60), false)
	end
	hook.Add("InitPostEntity", "HS2_PT_TeamNames", ApplyTeamNames)
	cvars.AddChangeCallback("hs2_language", function() timer.Simple(0, ApplyTeamNames) end, "HS2_PT_TeamNames")

	concommand.Add("hs2_pt_missing", function()
		local lines = {}
		for s in pairs(HS2_PT_MISSED) do lines[#lines+1] = s end
		table.sort(lines)
		file.Write("hs2_pt_missing.txt", table.concat(lines, "\n"))
		print("[HS2] PT: " .. #lines .. " строк без перевода -> data/hs2_pt_missing.txt")
	end)
end

--[[ ===== таблицы, которые обязаны существовать (иначе nil-индекс в cl_init/hs2_changelog) ===== ]]
HS2_ADMIN_PT   = HS2_ADMIN_PT   or {}
HS2_TIP_PT     = HS2_TIP_PT     or {}

for k, v in pairs({

    ["hs2_round_intro_time"] = "Duração da introdução no início da rodada (s). Durante esse tempo, todos ficam parados e cada um pode pular com Espaço/clique esquerdo. 0 = sem introdução. Recomendado: 4.5",
    ["hs2_intro_style"] = "Ativado — todos veem simultaneamente a cena do assassino: silhueta do modelo nas cores dele, nome, frase e som. Desativado — apenas um texto simples. Recomendado: ativado",
    ["hs2_end_partial"] = "Como em Forsaken: quando o tempo acaba e ainda há pelo menos o número necessário de sobreviventes vivos, há vitória dos sobreviventes; com menos, vitória parcial (introdução própria e ambos os lados recebem recompensa pela vitória parcial); se todos morreram, vitória do assassino. Desativado — apenas vitória ou derrota. Recomendado: ativado",
    ["hs2_end_win_survivors"] = "Quantos sobreviventes precisam sobreviver até o fim para que a vitória seja completa. Se no início da rodada houver menos sobreviventes, todos os presentes bastam. Recomendado: 2",
    ["hs2_reward_win_money"] = "Quantas moedas cada vencedor recebe (sobreviventes na vitória dos sobreviventes ou assassino na vitória do assassino). Recomendado: 50",
    ["hs2_reward_partial_money"] = "Moedas para todos os participantes da rodada (sobreviventes e assassinos) na vitória parcial. Recomendado: 25",
    ["hs2_reward_lose_money"] = "Moedas de consolação para o lado perdedor, para que a rodada não seja em vão. Recomendado: 15",
    ["hs2_kill_grace"] = "O tempo da rodada ou LMS acabou e a pílula já começou a animação de assassinato — a rodada espera ela terminar, mas não mais que este número de segundos. Se a vítima morreu e não restaram sobreviventes, vitória do assassino; caso contrário, vitória dos sobreviventes. 0 = desativado. Recomendado: 25",
    ["hs2_task_type_order"] = "Novo tipo: 9 blocos com números embaralhados; pressione 1→9 na ordem. Um erro embaralha os blocos novamente. Aparece em pontos aleatórios e em pontos manuais sem tipo. Pontos manuais com este tipo (tecla 8 no editor) funcionam sempre. Recomendado: ativado",
    ["hs2_task_type_switches"] = "Novo tipo: 5 alavancas e 5 lâmpadas; ajuste as alavancas para corresponderem às lâmpadas acesas, 3 painéis seguidos. Aparece em pontos aleatórios e em pontos manuais sem tipo (tecla 9 no editor para colocar manualmente). Recomendado: ativado",
    ["hs2_task_mode"] = "0 — apenas pontos colocados manualmente (editor). 1 — primeiro os pontos manuais; os que faltarem para atingir a quantidade necessária são colocados aleatoriamente. 2 — apenas pontos aleatórios (os manuais são preservados, mas não usados). Os pontos aleatórios vêm do navmesh do mapa; sem ele, são verificados com a hitbox do jogador a partir dos pontos de spawn: apenas locais alcançáveis no chão, não em texturas ou na água. A cada rodada, a disposição é refeita. Recomendado: 1",
    ["hs2_task_count"] = "Quantas tarefas haverá na rodada nos modos 1 e 2. Recomendado: 5",
    ["hs2_task_spawn_dist"] = "As tarefas não aparecem mais perto dos spawns de sobreviventes e assassinos que esta distância — não podem ser pegas diretamente no spawn, e o assassino não precisa ficar vigiando a saída. Se em um mapa pequeno não houver pontos suficientes, o limite é reduzido automaticamente. 0 = sem limite. Recomendado: 1000",
    ["hs2_stamina_survivor"] = "Estamina máxima do sobrevivente. Recomendado: 100",
    ["hs2_stamina_killer"] = "Estamina máxima do assassino e das pílulas. Recomendado: 110",
    ["hs2_sprint_drain"] = "Quanta estamina o sobrevivente gasta por segundo ao correr. Aceita decimais (por exemplo, 9.5). De 0.25 a 75. Recomendado: 10",
    ["hs2_sprint_drain_killer"] = "Quanta estamina o assassino gasta por segundo ao correr. Aceita decimais (por exemplo, 9.5). De 0.25 a 75. Recomendado: 9.5",
    ["hs2_stamina_regen"] = "Quanta estamina o sobrevivente recupera por segundo. Recomendado: 20",
    ["hs2_stamina_regen_killer"] = "Recuperação de estamina do assassino por segundo. Recomendado: 21",
    ["hs2_regen_delay"] = "Pausa em segundos após correr antes de começar a recuperação. Recomendado: 1",
    ["hs2_exhaust_time"] = "Quantos segundos dura o descanso após esgotar toda a estamina: ela não se recupera, a barra pisca e se ouve a respiração (pelo mesmo tempo). 0 = sem descanso. Recomendado: 2",
    ["hs2_stamina_drain_kmh"] = "Segurar Shift sempre gasta estamina ao se mover. Sem Shift, ela só é gasta se a velocidade horizontal não for menor que este número (aceleração, armadilhas, impulsos). Recomendado: 45",
    ["hs2_stamina_proximity"] = "Ativado — correr gasta estamina do assassino apenas quando há um sobrevivente vivo por perto (raio e altura abaixo); longe de todos, ela se recupera. Recomendado: ativado",
    ["hs2_stamina_proximity_surv"] = "Ativado — correr gasta estamina do sobrevivente apenas quando há um assassino por perto. Recomendado: desativado",
    ["hs2_proximity_radius"] = "Quão perto (horizontalmente) o adversário precisa estar para que correr gaste estamina. Recomendado: 1000",
    ["hs2_proximity_z"] = "Um adversário em outro andar (acima/abaixo desta diferença) não é considerado «próximo». Recomendado: 120",
    ["hs2_chase_decay"] = "Quantos segundos as camadas da perseguição continuam tocando depois que o assassino se afasta além dos raios. Recomendado: 3",
    ["hs2_chase_wall_hold"] = "Quantos segundos o tema da perseguição não é interrompido quando o assassino se esconde atrás de uma parede. Recomendado: 6",
    ["hs2_chase_z"] = "Quão acima ou abaixo (unidades) um sobrevivente ainda ouve a perseguição: mais longe na vertical (outro andar), a música não toca. O início da perseguição no raio mais próximo exige linha de visão direta, e as paredes só deixam de ser consideradas quando o sobrevivente está a mais de 900 unidades. Recomendado: 160",
    ["hs2_lms_wh_interval"] = "Período do WH em LMS e Double Trouble. Contado desde a ativação: o assassino vê por 5 s e descansa por 5 s; o sobrevivente vê por 3 s e descansa por 7 s com período de 10 s. Recomendado: 10",
    ["hs2_lms_win_money"] = "Quantas moedas o vencedor de LMS recebe: o último sobrevivente, se sobreviveu, ou o assassino, se o matou. Recomendado: 150",
    ["hs2_lms_win_malice"] = "Quanta maldade o vencedor de LMS recebe. Aceita decimais. Recomendado: 2.5",
    ["hs2_lms_themes"] = "Ativado — a placa de LMS tem fonte, cores, aparição e efeito próprios para cada faixa. Desativado — a mesma placa para todos. Recomendado: ativado",
    ["hs2_lms_plate_random"] = "Ativado — para cada LMS, o servidor escolhe uma das 7 variações da arte (laranja, vermelha, turquesa, verde, magenta, azul ou branco original), sem repetir a anterior; todos os jogadores e espectadores veem a mesma. Desativado — sempre branco original. Recomendado: ativado",
    ["hs2_lms_intro_dim"] = "Quanto a tela escurece sob a arte «Last man standing», o título LMS e a placa «assassino VS sobrevivente» (0 = sem escurecimento, 1 = preto). Recomendado: 0.7",
    ["hs2_lms_intro_dim_time"] = "Quantos segundos o escurecimento permanece no início do LMS (entrada e saída suaves). Recomendado: 1.5",
    ["hs2_lms_intro_time"] = "Quantos segundos a placa inicial de LMS aparece. Recomendado: 3.2",
    ["hs2_lms_plate_scale"] = "Escala da arte e das placas informativas de LMS. Menor abre mais campo de visão. Recomendado: 0.78",
    ["hs2_pill_crouch_kmh"] = "Substituição comum da velocidade agachada para todas as pílulas. 0 = usar a velocidade da função. Recomendado: 0",
    ["hs2_pill_crouchrun_kmh"] = "Substituição comum da velocidade de corrida agachada para todas as pílulas. 0 = usar a velocidade da função. Recomendado: 0",
    ["hs2_move_jump_cooldown"] = "Pausa mínima entre saltos bem-sucedidos para impedir conservar velocidade infinitamente saltando. Recomendado: 0.12",
    ["hs2_move_slide_decel"] = "Quão rápido a velocidade cai ao novo valor ao agachar, soltar Shift ou acabar a estamina. Saltar e agachar no ar não reduzem a velocidade; após aterrissar agachado, ela diminui suavemente com esta força, em vez de parar de repente. Maior = mais brusco. Recomendado: 900",
    ["hs2_move_ground_accel"] = "Com qual aceleração o jogador ganha velocidade, para e muda de direção no chão. Maior = movimento mais responsivo, sem «gelo» e inércia. 0 = como no motor (viscoso). Recomendado: 2500",
    ["hs2_move_air_cap"] = "Com strafes no ar, não é possível acelerar acima da velocidade de corrida × este número (proteção contra bunny hop). A velocidade com que você saltou nunca é perdida. Recomendado: 1.15",
    ["hs2_camera_motion"] = "Balanço suave e pequena inclinação da câmera conforme a velocidade e a direção do movimento. 0 = desativado; não altera a velocidade dos jogadores. Recomendado: 0.7",
    ["hs2_killer_speed_kmh"] = "Velocidade de corrida de todos os assassinos: sem pílula e em todas as pílulas do modo (characters.lua). 38.5 km/h = 421 unidades/s. A caminhada de todos os assassinos está na linha acima (recomendado: 7). Recomendado: 38.5",
    ["hs2_door_bust_kmh"] = "A porta só é arrombada se você correr contra ela a pelo menos esta velocidade (e o sobrevivente estiver com Shift). Mais devagar — a porta apenas abre. Recomendado: 20",
    ["hs2_pill_door_bust"] = "Ativado — pílulas podem arrombar portas; dano a props e NPCs continua bloqueado. Desativado — pílulas não podem arrombar portas.",
    ["hs2_pill_climb"] = "Assassinos com a flag climb em characters.lua sobem pela parede enquanto o botão direito do mouse está pressionado e a parede está à frente. Também funciona em pílulas que não sobem sozinhas. Recomendado: ativado",
    ["hs2_pill_min_height"] = "Modelos de pílulas abaixo desta altura são ampliados até ela (no máximo 4 vezes), para que o assassino não fique minúsculo. Formas que já encolhem sozinhas (forma de Ao Oni) não mudam. Jogador em pé ≈ 72. 0 = desativado. Recomendado: 84",
    ["hs2_pill_scale_mult"] = "Multiplicador comum de tamanho de todos os modelos de assassinos (apenas aparência; não altera a hitbox). 1 = como no original. Recomendado: 1.25",
    ["hs2_pill_climb_speed"] = "Velocidade de subida pela parede, unidades/s (se o personagem não tiver climb = { speed = ... } próprio). Recomendado: 120",
    ["hs2_kl_crawlrun_mult"] = "Multiplicador da velocidade de subida pela parede com Shift. Não afeta a velocidade de corrida agachada. Recomendado: 1",
    ["hs2_pill_m1_cd"] = "Pausa entre golpes com o botão esquerdo para todas as pílulas do modo. O tempo restante aparece na parte inferior da tela. Recomendado: 1",
    ["hs2_pill_melee_range"] = "Quão longe à frente do assassino (unidades, a partir da borda da hitbox) o golpe funciona — caixa de ataque como em Forsaken; não acerta atrás ou dos lados. Recomendado: 95",
    ["hs2_pill_melee_width"] = "Largura da caixa de ataque, em unidades. Recomendado: 70",
    ["hs2_pill_melee_height"] = "Altura da caixa de ataque, em unidades. Recomendado: 90",
    ["hs2_attack_hitbox_time"] = "Tempo no servidor da zona ativa do golpe e da exibição residual da hitbox. Altera o acerto real e a visualização imediatamente, sem editar o código. Recomendado: 1",
    ["hs2_pill_cam_collide"] = "Ativado — a câmera em terceira pessoa colide com paredes e teto e não mostra o que há atrás deles. Recomendado: ativado",
    ["hs2_exe_wh_interval"] = "Sonic.EXE, sozinho e sem botão, vê sobreviventes vivos através das paredes com este intervalo em segundos (contorno vermelho, como uma aura). Recomendado: 19",
    ["hs2_exe_wh_time"] = "Quantos segundos a iluminação do Sonic.EXE dura. Pumpkin Rabbit ilumina com o botão direito (recarga de 45 s, 8 s de iluminação). Recomendado: 3",
    ["hs2_exe_wh_radius"] = "Além desta distância (unidades), Sonic.EXE não vê os sobreviventes. Recomendado: 8000",
    ["hs2_exe_boost_chase_kmh"] = "Se uma armadilha for acionada enquanto Sonic.EXE está perseguindo, a aceleração dele não ultrapassa este valor. Fora da perseguição — aceleração normal. Todos veem o efeito da armadilha. Recomendado: 40",
    ["hs2_bendy_cards_max"] = "Quantas cartas-armadilha de Bendy podem estar ativas ao mesmo tempo. Recomendado: 3",
    ["hs2_bendy_slow_time"] = "Quantos segundos o sobrevivente capturado fica lento; durante todo esse tempo, todos veem seu destaque. Recomendado: 10",
    ["hs2_bendy_card_immune"] = "Depois que o sobrevivente é libertado, as cartas não o pegam por este número de segundos. Recomendado: 8",
    ["hs2_bendy_pull_range"] = "Alcance do volume frontal de atração, em unidades. Só puxa para a frente, com linha de visão direta e para um espaço livre. Recomendado: 400",
    ["hs2_bendy_pull_width"] = "Largura do volume frontal de atração, em unidades. Recomendado: 180",
    ["hs2_bendy_pull_height"] = "Altura do volume frontal de atração, em unidades. Recomendado: 120",
    ["hs2_bendy_portal_range"] = "Raio de colocação do portal de tinta (primeira habilidade de Bendy Redrawn), em unidades. 0 = sem limite. Recomendado: 1500",
    ["hs2_eyx_leap_radius"] = "Raio de dano de EYX durante o salto, em unidades. Recomendado: 80",
    ["hs2_oni_exit_root"] = "Quantos segundos Ao Oni fica impossibilitado de se mover após sair da forma. Recomendado: 1",
    ["hs2_oni_exit_stun"] = "Os sobreviventes perto de Ao Oni no momento em que ele sai da forma não podem se mover por este número de segundos. Recomendado: 0.5",
    ["hs2_oni_exit_radius"] = "Raio do atordoamento ao sair da forma, em unidades. Recomendado: 150",
    ["hs2_bonnie_rush_kmh"] = "Velocidade de corrida de Bonnie durante o impulso Rushdown (corrida normal do assassino — 38.5). Recomendado: 55",
    ["hs2_bonnie_rush_time"] = "Quantos segundos dura o impulso. 0 = habilidade desativada. Recomendado: 3",
    ["hs2_bonnie_rush_cd"] = "Recarga do impulso após terminar. Recomendado: 25",
    ["hs2_lms_default_duration"] = "Duração fixa da LMS. Com a opção musical, vale para faixas sem duração declarada.",
    ["hs2_double_trouble_force"] = "Ativado — sempre dois assassinos por rodada se houver pelo menos 3 jogadores no servidor, ignorando o limite acima. Assassinos não ferem uns aos outros; em LMS, ambos os assassinos e o último sobrevivente sempre se veem. Recomendado: desativado",
    ["hs2_chat_cmds"] = "Ativado — admins escrevem no chat !respawn <nick>, !respawnall, !start, !stop, !killer <nick>, !goto, !bring, !slay, !help. Uma dica aparece à direita do chat, e Tab completa o comando. Jogadores comuns não têm acesso aos comandos. Recomendado: ativado",
    ["hs2_addons_fastdl"] = "Modelos, texturas e sons dos addons integrados ao modo (pílulas etc.) são adicionados aos downloads (resource.AddFile). É necessário sv_downloadurl; caso contrário, o download é lento. Entra em vigor após trocar de mapa. Recomendado: ativado",
    ["hs2_addons_workshop_dl"] = "Ao entrar, o jogador baixa automaticamente o conteúdo dos addons integrados do Steam Workshop — sem assinatura e rapidamente. O Lua ainda vem do modo. Entra em vigor após trocar de mapa. Recomendado: ativado",
    ["hs2_vc_team_radio"] = "Ativado — ao pressionar a tecla de rádio (H, alterável em «Teclas»), apenas a equipe viva do jogador o ouve, a qualquer distância, com interferências e cliques. A voz normal (N) continua espacial por proximidade. Recomendado: ativado",
    ["hs2_vc_radio"] = "Ativado — no início e no fim de cada frase de voz, quem ouve o falante escuta um clique curto de rádio. Recomendado: desativado",
    ["hs2_alive_banner"] = "Ativado — no cartão do jogador à esquerda, abaixo do contador «Sobreviventes», aparece a lista de sobreviventes vivos com avatares; um morto fica vermelho e riscado. Desativado — apenas o contador. Recomendado: ativado",
    ["hs2_killfeed"] = "Linhas padrão «quem matou quem» no canto superior direito. Desativado — não há linhas; em vez delas, um banner «aos vivos». Recomendado: desativado",
    ["hs2_voice_panel"] = "Ativado — à direita aparecem placas de quem fala: avatar, apelido e volume da voz, no estilo do HUD do modo. Só são visíveis as pessoas que você ouve agora (os vivos não veem os mortos). Desativado — nenhuma placa (o painel padrão do GMod continua oculto). Recomendado: ativado",
    ["hs2_voice_radius"] = "Além desta distância (unidades), a voz não é ouvida. Recomendado: 2000",
    ["hs2_vc_3d_dist"] = "Até esta distância, a voz é espacial — dá para ouvir se falam à esquerda ou à direita. Depois, o som fica plano e diminui suavemente até o raio de voz. Recomendado: 800",
    ["hs2_vc_far_vol"] = "Volume da voz imediatamente após a zona 3D (0..1); depois diminui suavemente até o silêncio no raio de voz. Recomendado: 0.4",
    ["hs2_vc_spec_3d"] = "Ativado — espectadores ouvem os vivos de forma espacial, a partir do ponto da câmera (de quem estão observando). Desativado — som plano",
    ["hs2_vc_mute"] = "Quanto uma parede abafa a voz (1 = não abafa). Recomendado: 0.35",
    ["hs2_vc_water"] = "Quanto a voz de quem fala debaixo d'água é abafada. Recomendado: 0.5",
    ["hs2_halloween"] = "Interruptor principal do evento. Ativado — durante toda a rodada, abóboras brilhantes aparecem pelo mapa; qualquer jogador da rodada que passar por uma recebe doces e moedas. Desativado — nenhuma abóbora (as existentes desaparecem imediatamente), doces não são dados nem exibidos. Compras e moedas permanecem, e os doces acumulados não são apagados. Desative após o Halloween",
    ["hs2_halloween_max"] = "Nunca há mais abóboras no mapa que este número, mantendo a carga baixa. Recomendado: 12",
    ["hs2_halloween_interval"] = "Com que frequência uma nova abóbora aparece enquanto há menos que o máximo. O limite total aparece logo no início da rodada. Recomendado: 15",
    ["hs2_halloween_life"] = "Uma abóbora intocada se apaga e aparece em outro lugar. 0 = nunca se apaga. Recomendado: 120",
    ["hs2_halloween_candy"] = "Os doces ficam salvos no perfil do jogador para a loja do evento. Recomendado: 1",
    ["hs2_halloween_money"] = "As moedas são creditadas diretamente ao jogador. Recomendado: 2",
    ["hs2_halloween_mindist"] = "As abóboras não aparecem bem ao lado de jogadores vivos; é preciso procurá-las. Recomendado: 500",
    ["hs2_flash_enabled"] = "Lanterna própria com animação das mãos em vez da padrão. Apenas sobreviventes vivos durante a rodada. Projeta sombras e não atravessa paredes",
    ["hs2_flash_distance"] = "Alcance do feixe, em unidades. Recomendado: 900",
    ["hs2_flash_fov"] = "Ângulo do cone de luz em graus. Recomendado: 55",
    ["hs2_flash_brightness"] = "Brilho da luz da lanterna. Recomendado: 1.5",
    ["hs2_flash_others_max"] = "Quantas lanternas de outros jogadores são desenhadas como luz completa com sombras (primeiro as que iluminam você, depois as mais próximas em quadro). O motor permite no máximo 8 dessas fontes, incluindo a sua. Recomendado: 4",
    ["hs2_flash_fallback"] = "Ativado — lanternas acima do limite acima iluminam com uma mancha suave no ponto atingido pelo feixe (sem sombras, baixo custo), então com 9+ jogadores todas ficam visíveis. Pode atravessar levemente paredes finas. Recomendado: ativado",
    ["hs2_nv_range"] = "Raio em que a visão noturna do assassino ilumina o ambiente, em unidades. Recomendado: 1400",
    ["sv_bboxrealism"] = "Reduz a largura em pé e agachado dos jogadores comuns. Pílulas assassinas mantêm suas próprias hitboxes.",
    ["hs2_runner_shove_cd"] = "Pausa entre empurrões. Recomendado: 40",
    ["hs2_runner_shove_range"] = "Quão longe à frente do Runner o assassino pode estar. Recomendado: 110",
    ["hs2_runner_shove_width"] = "Largura total da hitbox de empurrão. Recomendado: 110",
    ["hs2_runner_shove_height"] = "Altura da hitbox de empurrão. Recomendado: 72",
    ["hs2_runner_shove_vertical"] = "Diferença máxima de altura entre o Runner e o assassino. Recomendado: 72",
    ["hs2_runner_shove_force"] = "Velocidade com que o assassino é arremessado para longe do Runner. Recomendado: 520",
    ["hs2_runner_shove_slow_time"] = "Duração da proibição de corrida e da desaceleração após o empurrão. Recomendado: 1.5",
    ["hs2_runner_shove_slow_mult"] = "Multiplicador de velocidade do assassino durante a desaceleração. Recomendado: 0.55",
    ["hs2_runner_shove_dot"] = "Produto escalar (dot) mínimo entre a direção do corpo do Runner e o alvo: 1 — exatamente à frente, 0 — hemisfério, -1 — ao redor. Recomendado: 0.15",
    ["hs2_runner_adrenaline_cd"] = "Pausa entre ativações de adrenalina. Recomendado: 35",
    ["hs2_runner_adrenaline_run_kmh"] = "Velocidade de corrida com Shift durante a adrenalina. Recomendado: 47",
    ["hs2_runner_adrenaline_walk_kmh"] = "Velocidade de caminhada sem Shift durante a adrenalina. Recomendado: 24",
    ["hs2_runner_adrenaline_time"] = "Duração da aceleração após ativar. Recomendado: 8",
    ["hs2_angel_radius"] = "Um golpe do assassino em um sobrevivente mais perto que esta distância (unidades) do anjo com bloqueio ativo é transferido integralmente para o anjo. Recomendado: 150",
    ["hs2_angel_block_window"] = "Quantos segundos após pressionar 1 o anjo intercepta o golpe. Se não interceptar, o bloqueio ainda entra em recarga. Recomendado: 6",
    ["hs2_angel_block_cd"] = "Quanto tempo esperar após o bloqueio ser acionado. Reviver também reinicia essa recarga. Recomendado: 55",
    ["hs2_angel_block_cd_start"] = "Quantos segundos após o início da rodada o bloqueio fica indisponível. É uma recarga separada, sem relação com a recarga após o uso. Recomendado: 55",
    ["hs2_angel_revive_cd_after"] = "Recarga de reviver após a ressurreição ser usada. 0 = uma vez por rodada e sem recarga. Recomendado: 0",
    ["hs2_angel_revive_cd"] = "Quantos segundos após o início da rodada o anjo desbloqueia a ressurreição (uma vez por rodada). Recomendado: 240",
    ["hs2_angel_respawn_delay"] = "Pausa entre o bloqueio e o aparecimento do anjo no ritual. Recomendado: 2",
    ["hs2_angel_lms"] = "Desativado — quando resta apenas o último sobrevivente, bloqueio e ressurreição do anjo não funcionam (o ritual funciona). Recomendado: desativado",
    ["hs2_angel_res_volume"] = "O som da ressurreição é ouvido em todo o mapa; este é seu volume (0-1). Cada jogador também pode reduzi-lo em hs2_cl_angel_res_volume. Recomendado: 0.35",
    ["hs2_luck_coin_chance"] = "Chance de a moeda (1) dar +1 carga de sorte (máx. 3). Recomendado: 50",
    ["hs2_luck_coin_cd"] = "Recarga da habilidade 1 (moeda). Recomendado: 1.5",
    ["hs2_luck_gun_delay"] = "Quantos segundos Luck mira (e fica lento) antes de atirar. Recomendado: 1.5",
    ["hs2_luck_gun_slow"] = "Multiplicador de velocidade de Luck enquanto mira (0.4 = 40% do normal). Recomendado: 0.4",
    ["hs2_luck_gun_range"] = "Alcance do tiro em unidades (acerta o jogador-assassino e a pílula dele). Recomendado: 1500",
    ["hs2_luck_gun_cd"] = "Recarga curta após o tiro (as cargas são gastas mesmo assim). Recomendado: 5",
    ["hs2_luck_gun_cost"] = "Quantas cargas de sorte (de 3) a pistola gasta. HELL YEA sempre gasta as 3. Recomendado: 2",
    ["hs2_luck_stun3_chance"] = "Chance ao acertar. As chances de 3/5/7 s são somadas; o restante não tem efeito. Recomendado: 30",
    ["hs2_luck_stun5_chance"] = "Chance ao acertar (somada com 3 e 7 s, não pode passar de 100). Recomendado: 20",
    ["hs2_luck_stun7_chance"] = "Chance ao acertar (somada com 3 e 5 s, não pode passar de 100). Recomendado: 10",
    ["hs2_luck_hellyea_chance"] = "Chance de a habilidade 3 (que gasta as 3 cargas) conceder aceleração. Recomendado: 50",
    ["hs2_luck_hellyea_time"] = "Quantos segundos a aceleração dura. Recomendado: 3",
    ["hs2_luck_hellyea_kmh_min"] = "Limite inferior da velocidade aleatória. Recomendado: 40",
    ["hs2_luck_hellyea_kmh_max"] = "Limite superior da velocidade aleatória. Recomendado: 45",
    ["hs2_luck_hellyea_cd"] = "Recarga curta após a habilidade 3. Recomendado: 3",
    ["hs2_luck_lms"] = "Desativado — quando resta apenas o último sobrevivente, só as moedas funcionam. Recomendado: ativado",
    ["hs2_trap_wire_cd"] = "Recarga após terminar de colocar a estira; colocar a primeira ponta não inicia a recarga. Recomendado: 15",
    ["hs2_trap_mine_cd"] = "Recarga após arremessar a mina. Recomendado: 15",
    ["hs2_trap_recall_cd"] = "Após a habilidade 3, todas as habilidades entram em recarga comum. Recomendado: 25",
    ["hs2_trap_reach"] = "Quão longe de si você pode colocar a ponta da estira. Recomendado: 200",
    ["hs2_trap_wire_len"] = "Maior distância entre as pontas A e B (não pode atravessar paredes). Recomendado: 300",
    ["hs2_trap_wire_max"] = "Quantas estiras podem estar ativas ao mesmo tempo. Recomendado: 3",
    ["hs2_trap_wire_kmh"] = "O assassino que tocar a estira não corre mais rápido que isso. Recomendado: 30",
    ["hs2_trap_wire_time"] = "Quantos segundos a desaceleração dura. Recomendado: 3",
    ["hs2_trap_mine_max"] = "Quantas minas podem estar ativas ao mesmo tempo. Recomendado: 2",
    ["hs2_trap_mine_radius"] = "A mina dispara quando o assassino está mais perto que isso. Recomendado: 150",
    ["hs2_trap_mine_blur"] = "Quantos segundos a tela do assassino fica borrada. Recomendado: 3",
    ["hs2_trap_mine_turn"] = "Quão suavemente a câmera do assassino é girada (0 = não girar). Recomendado: 120",
    ["hs2_trap_boost_chance"] = "Após o desfoque, o assassino recebe um impulso — compensação justa pela desorientação. Recomendado: 100",
    ["hs2_trap_boost_kmh"] = "Velocidade do impulso do assassino após a mina. Recomendado: 45",
    ["hs2_trap_boost_time"] = "Quantos segundos o impulso dura. Recomendado: 2",
    ["hs2_trap_recall_radius"] = "Assassinos mais perto que isso da mina ao recolher as armadilhas recebem um efeito enfraquecido. Recomendado: 250",
    ["hs2_trap_recall_mul"] = "Multiplicador do desfoque/giro/impulso do estalo ao recolher (0 = sem efeito). Recomendado: 0.35",
    ["hs2_trap_lms"] = "Desativado — quando resta apenas o último sobrevivente, novas armadilhas não são colocadas (as existentes funcionam). Recomendado: ativado",
    ["hs2_ng_taser_unlock"] = "O primeiro tiro com o taser só fica disponível este número de segundos após o início da rodada. Recomendado: 25",
    ["hs2_ng_taser_cd"] = "Recarga após o tiro (acertando ou não). Cancelar a mira dá uma pausa de 1 s. Recomendado: 35",
    ["hs2_ng_taser_range"] = "Quão longe o dardo voa (mostrado em metros na mira). Recomendado: 700",
    ["hs2_ng_taser_aim_time"] = "Quantos segundos o taser fica levantado antes de baixar automaticamente. O tiro ocorre ao pressionar 1 novamente; não dispara automaticamente. Recomendado: 20",
    ["hs2_ng_taser_cone"] = "Com que precisão é preciso mirar: o assassino dentro deste ângulo (e sem parede de por meio) é capturado. Recomendado: 6",
    ["hs2_ng_taser_stun"] = "Atordoamento ao disparar na primeira etapa de carga automática. Recomendado: 1.5",
    ["hs2_ng_taser_s1"] = "Atraso até a primeira etapa de carga automática. Valor padrão atual: 2.5 s",
    ["hs2_ng_taser_s2"] = "Tempo de carga automática até a segunda etapa. Valor padrão atual: 8 s",
    ["hs2_ng_taser_s3"] = "Tempo de carga automática até a terceira etapa. Valor padrão atual: 16 s",
    ["hs2_ng_taser_stun2"] = "Atordoamento ao disparar na segunda etapa; a tela do assassino também fica borrada. Recomendado: 5",
    ["hs2_ng_taser_stun3"] = "Atordoamento ao disparar na terceira etapa. Recomendado: 5",
    ["hs2_ng_taser_blur3"] = "3ª etapa: por quantos segundos a tela do assassino fica borrada (e as direções para frente e para trás ficam trocadas até o fio terminar). Recomendado: 2",
    ["hs2_ng_tether_time"] = "Quantos segundos após o acerto o assassino e o guarda ficam ligados por um fio (não menos que o atordoamento + 1). Rompe-se se se afastarem mais de 1.5× o alcance do taser. Recomendado: 8",
    ["hs2_ng_tether_killer_kmh"] = "Após o acerto, o assassino (depois do atordoamento) não anda mais rápido que isso enquanto o fio durar. Recomendado: 4",
    ["hs2_ng_tether_guard_kmh"] = "Enquanto o fio prende o assassino, o guarda também não anda mais rápido que isso. Recomendado: 7",
    ["hs2_ng_tether_s1_guard_kmh"] = "Velocidade máxima do personagem deste lado enquanto o fio do Night-Guard o mantém preso nesta etapa.",
    ["hs2_ng_tether_s1_killer_kmh"] = "Velocidade máxima do personagem deste lado enquanto o fio do Night-Guard o mantém preso nesta etapa.",
    ["hs2_ng_tether_s2_guard_kmh"] = "Velocidade máxima do personagem deste lado enquanto o fio do Night-Guard o mantém preso nesta etapa.",
    ["hs2_ng_tether_s2_killer_kmh"] = "Velocidade máxima do personagem deste lado enquanto o fio do Night-Guard o mantém preso nesta etapa.",
    ["hs2_ng_tether_s3_guard_kmh"] = "Velocidade máxima do personagem deste lado enquanto o fio do Night-Guard o mantém preso nesta etapa.",
    ["hs2_ng_tether_s3_killer_kmh"] = "Velocidade máxima do personagem deste lado enquanto o fio do Night-Guard o mantém preso nesta etapa.",
    ["hs2_ng_taser_aim_slow"] = "Quanto mais lento o guarda fica enquanto mantém o taser levantado. Recomendado: 0.6",
    ["hs2_ng_cam_count"] = "O guarda coloca as câmeras (segure 2 olhando para uma parede/teto). Acima deste número, uma nova substitui a mais antiga. Recomendado: 4",
    ["hs2_ng_cam_reach"] = "Quão longe de si (na direção do olhar) é possível colocar uma câmera. Recomendado: 250",
    ["hs2_ng_cam_time"] = "Reserva de tempo das câmeras: sair antes preserva o restante; ao acabar, recarrega e cria uma nova reserva. Recomendado: 20",
    ["hs2_ng_cam_cd"] = "Recarga quando a reserva de tempo das câmeras acaba (sair antes não elimina a recarga). Recomendado: 120",
    ["hs2_ng_cam_uses"] = "Quantas vezes por rodada é fornecida uma reserva completa de tempo das câmeras. Recomendado: 3",
    ["hs2_ng_cam_mark_range"] = "A que distância da câmera é possível manter o alvo na mira para iluminá-lo. Recomendado: 1800",
    ["hs2_ng_cam_mark_pitch"] = "Tolerância angular para cima/baixo ao iluminar pela câmera. Recomendado: 36",
    ["hs2_ng_cam_mark_yaw"] = "Tolerância angular para esquerda/direita ao iluminar pela câmera. Recomendado: 76",
    ["hs2_ng_cam_mark_cone"] = "Ângulo mínimo permitido entre a direção da câmera e o alvo para iluminá-lo. Recomendado: 4",
    ["hs2_ng_cam_mark_hold"] = "Por quantos segundos é preciso manter o alvo estável no quadro para ativar a iluminação. Recomendado: 2.5",
    ["hs2_reward_mark"] = "Quantas moedas o sobrevivente recebe quando sua câmera Night-Guard detecta um assassino. O mesmo assassino só conta no máximo uma vez a cada hs2_reward_mark_cd segundos. Recomendado: 15",
    ["hs2_reward_mark_cd"] = "Pausa antes de uma nova recompensa pelo mesmo assassino (evita farm com a câmera). Recomendado: 20",
    ["hs2_reward_hit"] = "Pistola de Luck com atordoamento, acerto do taser, mina disparada, ofuscamento com a lanterna. Recomendado: 25",
    ["hs2_reward_help"] = "Bloqueio do anjo salvou um sobrevivente de um golpe ou ressuscitou um morto. Recomendado: 40",
    ["hs2_reward_cap"] = "Quantas moedas no total um jogador pode receber por marcações, acertos e ajuda em uma rodada. Tarefas e vitórias não contam no limite. 0 = sem limite. Recomendado: 150",
    ["hs2_task_model_size"] = "Os modelos de tarefas (painéis/quadros) são reduzidos para não bloquearem passagens. 0 = tamanho original. Recomendado: 48",
    ["hs2_ng_flash_blind"] = "Quantos segundos a tela do assassino fica cinza-escura (sem clarão branco). Recomendado: 3",
    ["hs2_ng_flash_cd"] = "Recarga do clarão da lanterna. Recomendado: 30",
    ["hs2_ng_flash_range"] = "Quão longe o clarão alcança. Recomendado: 600",
    ["hs2_ng_flash_cone"] = "Largura do feixe: o assassino dentro deste ângulo e sem parede entre vocês fica cego. Recomendado: 25",
    ["hs2_ng_lms"] = "Desativado — quando resta apenas o último sobrevivente, só a lanterna funciona. Recomendado: ativado",
    ["hs2_emotes_enabled"] = "Roda de emotes (G, alterável no menu O → «Teclas») e compra de emotes no menu O → ícone «Emotes». Desativado — não é possível iniciar emotes (os comprados permanecem); use se as animações ou modelos AM4 não funcionarem corretamente. Recomendado: ativado",
    ["hs2_emote_lobby"] = "Permite dançar na espera e após o fim da rodada. Recomendado: ativado",
    ["hs2_emote_round"] = "Durante a rodada, emotes ficam disponíveis para jogadores vivos de ambas as equipes fora da forma de pílula. Recomendado: ativado",
    ["hs2_emote_chase_block"] = "Se o assassino estiver perseguindo um sobrevivente, não é possível iniciar um emote, e um emote já iniciado é interrompido. Recomendado: ativado",
    ["hs2_emote_damage_cancel"] = "Qualquer dano recebido interrompe o emote imediatamente. Recomendado: ativado",
    ["hs2_emote_max_time"] = "Duração máxima de um emote em loop (dança etc.). 0 = até o jogador cancelar. Gestos (acenar, fazer um sinal com a cabeça) ocorrem uma vez. Recomendado: 30",
    ["hs2_emote_music"] = "Danças AM4 tocam sua própria música a partir do jogador (todos por perto ouvem, inclusive o assassino). Cada jogador pode desativá-la nas configurações. Recomendado: ativado",
    ["hs2_cl_emotes_actmod"] = "Animações ActMod e Base Anim-AM4 já estão integradas ao modo (Pack 3). Desativado — não é possível iniciar emotes (os comprados permanecem). Use se as animações não funcionarem corretamente. Recomendado: ativado",
    ["hs2_tp_allow"] = "0 — 3ª pessoa desativada para todos (exceto emotes — durante a dança, a câmera ainda se afasta). 1 — apenas fora da rodada. 2 — também para sobreviventes vivos durante a rodada. Não é permitida para assassinos. Recomendado: 2",
    ["hs2_tp_max_dist"] = "O jogador escolhe a distância no menu O, mas não além deste número (unidades). Recomendado: 140",
    ["hs2_price_killer_bon"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_survivor_angel"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_survivor_luck"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_survivor_trapper"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_survivor_nightguard"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_pumpkin_rabbit"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_nosey"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_bendy_redrawn"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_locust"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_rachel"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_bon_withered"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_aka_manto"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_ao_oni"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_sonic_exe"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_eyx"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_ignited_bonnie"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_herobrine"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_killer_indoraptor"] = "Quantas moedas custa o personagem no menu O (abas «Personagens» e «Loja»). 0 — gratuito (recebido pelo botão). O personagem já comprado permanece com o jogador; ao banir a pílula, o preço atual é devolvido",
    ["hs2_price_hello"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_bowdeep"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_regal"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_clues"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_statue"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_takel"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_dab"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_liar"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_sorry"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_violin"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_look"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_sneeze"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_paws"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_crab"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_rawr"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_roar"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_reanimated"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_skeleton"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_wednesday"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_nocure"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_mask"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_overdrive"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_slide"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_potato"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_hype"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_oldschool"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_swing"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_macarena"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_artgiant"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_coronation"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_gracious"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_deflated"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_lowrider"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_bygone"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_telenovela"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_funktime"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_dancediscot3"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_dancepump"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_teenspirit"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_salute"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_happyskipping"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_caffeine"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_highlife"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_lottalove"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_outburst"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_jaywalk"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_pompous"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_lineage"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_tangle"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_asteroid"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_highfive"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_koreaneagle"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_bhangra"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_lazerdance"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
    ["hs2_price_soar"] = "Quantas moedas custa o emote no menu O → ícone «Emotes». 0 — disponível gratuitamente para todos",
}) do HS2_TIP_PT[k] = v end
HS2_TIP_EN     = HS2_TIP_EN     or {}

for k, v in pairs({

    ["hs2_round_intro_time"] = "Duration of the round-start intro (sec). Everyone stays still during it, and each player can skip it with Space/left click. 0 = no intro. Recommended: 4.5",
    ["hs2_intro_style"] = "On — everyone sees the Killer intro scene at the same time: the model silhouette in his colors, name, phrase and sound. Off — plain text only. Recommended: on",
    ["hs2_end_partial"] = "Like in Forsaken: when time runs out, if at least the required number of survivors remain alive, the survivors win; with fewer, it is a partial victory (its own intro, and both sides receive the partial-victory reward); if everyone dies, the Killer wins. Off — only win or loss. Recommended: on",
    ["hs2_end_win_survivors"] = "How many survivors must remain alive until the end for a full victory. If fewer survivors are present at round start, all of them are enough. Recommended: 2",
    ["hs2_reward_win_money"] = "How many coins each winner receives (survivors on a survivor win, or the Killer on a Killer win). Recommended: 50",
    ["hs2_reward_partial_money"] = "Coins for all round participants (survivors and Killers) on a partial victory. Recommended: 25",
    ["hs2_reward_lose_money"] = "Consolation coins for the losing side so the round is not a waste. Recommended: 15",
    ["hs2_kill_grace"] = "The round or LMS time has run out and the pill has already started the kill animation — the round waits for it to finish, but no longer than this many seconds. If the victim died and no survivors remain, the Killer wins; otherwise, the survivors win. 0 = off. Recommended: 25",
    ["hs2_task_type_order"] = "New type: 9 tiles with shuffled numbers; press 1→9 in order. A mistake reshuffles the tiles. Appears at random points and at manual points with no type. Manual points of this type (key 8 in the editor) always work. Recommended: on",
    ["hs2_task_type_switches"] = "New type: 5 levers and 5 lights; set the levers to match the lit lights, 3 panels in a row. Appears at random points and at manual points with no type (key 9 in the editor to place it manually). Recommended: on",
    ["hs2_task_mode"] = "0 — only manually placed points (editor). 1 — manual points first; any missing up to the required number are placed randomly. 2 — only random points (manual ones are kept but not used). Random points come from the map navmesh; without it, they are checked with the player hitbox from spawn points: only reachable places on the floor, not inside textures or water. Placement is regenerated every round. Recommended: 1",
    ["hs2_task_count"] = "How many tasks there will be in the round in modes 1 and 2. Recommended: 5",
    ["hs2_task_spawn_dist"] = "Tasks do not spawn closer than this distance to survivor and Killer spawns — they cannot be picked up right at spawn, and the Killer has no reason to camp the exit. If a small map lacks enough suitable points, the threshold is reduced automatically. 0 = no limit. Recommended: 1000",
    ["hs2_stamina_survivor"] = "Maximum survivor stamina. Recommended: 100",
    ["hs2_stamina_killer"] = "Maximum Killer and pill stamina. Recommended: 110",
    ["hs2_sprint_drain"] = "How much stamina a survivor uses per second while running. Decimals are allowed (e.g. 9.5). From 0.25 to 75. Recommended: 10",
    ["hs2_sprint_drain_killer"] = "How much stamina the Killer uses per second while running. Decimals are allowed (e.g. 9.5). From 0.25 to 75. Recommended: 9.5",
    ["hs2_stamina_regen"] = "How much stamina a survivor recovers per second. Recommended: 20",
    ["hs2_stamina_regen_killer"] = "Killer stamina recovery per second. Recommended: 21",
    ["hs2_regen_delay"] = "Pause in seconds after running before recovery begins. Recommended: 1",
    ["hs2_exhaust_time"] = "How many seconds the rest lasts after stamina is fully depleted: it does not recover, the bar flashes, and breathing is heard (for exactly the same duration). 0 = no rest. Recommended: 2",
    ["hs2_stamina_drain_kmh"] = "Holding Shift while moving always uses stamina. Without Shift, it is used only if horizontal speed is at least this value (acceleration, traps, boosts). Recommended: 45",
    ["hs2_stamina_proximity"] = "On — the Killer's running uses stamina only when a living survivor is nearby (radius and height below); away from everyone, it recovers. Recommended: on",
    ["hs2_stamina_proximity_surv"] = "On — a survivor's running uses stamina only when a Killer is nearby. Recommended: off",
    ["hs2_proximity_radius"] = "How close (horizontally) an opponent must be for running to use stamina. Recommended: 1000",
    ["hs2_proximity_z"] = "An opponent on another floor (above/below this difference) is not considered nearby. Recommended: 120",
    ["hs2_chase_decay"] = "How many seconds the chase layers keep playing after the Killer moves beyond the radii. Recommended: 3",
    ["hs2_chase_wall_hold"] = "How many seconds the chase theme does not cut out when the Killer is hidden behind a wall. Recommended: 6",
    ["hs2_chase_z"] = "How far above or below (units) a survivor can still hear the chase: farther vertically (another floor), the chase music does not play. Starting a chase within the closest radius requires direct line of sight, and walls stop being considered only when the survivor is farther than 900 units away. Recommended: 160",
    ["hs2_lms_wh_interval"] = "WH period in LMS and Double Trouble. Counted from activation: the Killer sees for 5 s and rests for 5 s; the survivor sees for 3 s and rests for 7 s with a 10 s period. Recommended: 10",
    ["hs2_lms_win_money"] = "How many coins the LMS winner receives: the last survivor if they survived, or the Killer if they killed them. Recommended: 150",
    ["hs2_lms_win_malice"] = "How much Malice the LMS winner receives. Decimals are allowed. Recommended: 2.5",
    ["hs2_lms_themes"] = "On — the LMS title card has its own font, colors, entrance and effect for each track. Off — the same title card for all. Recommended: on",
    ["hs2_lms_plate_random"] = "On — for each LMS, the server picks one of 7 art variants (orange, red, turquoise, green, magenta, blue or original white) without repeating the previous one; all players and spectators see the same one. Off — always original white. Recommended: on",
    ["hs2_lms_intro_dim"] = "How much the screen darkens beneath the 'Last man standing' art, the LMS title and the 'Killer VS Survivor' card (0 = no dimming, 1 = black). Recommended: 0.7",
    ["hs2_lms_intro_dim_time"] = "How many seconds the dimming lasts at the start of LMS (smooth fade in and out). Recommended: 1.5",
    ["hs2_lms_intro_time"] = "How many seconds the LMS start card is shown. Recommended: 3.2",
    ["hs2_lms_plate_scale"] = "Scale of the LMS art and info cards. Lower opens up more view. Recommended: 0.78",
    ["hs2_pill_crouch_kmh"] = "Shared crouch-speed override for all pills. 0 = use the role's speed. Recommended: 0",
    ["hs2_pill_crouchrun_kmh"] = "Shared crouch-run speed override for all pills. 0 = use the role's speed. Recommended: 0",
    ["hs2_move_jump_cooldown"] = "Minimum pause between successful jumps so speed cannot be preserved indefinitely by bunny hopping. Recommended: 0.12",
    ["hs2_move_slide_decel"] = "How quickly speed drops to the new value when crouching, releasing Shift or running out of stamina. Jumping and crouching in mid-air do not reduce speed at all; after landing crouched, speed fades smoothly at this rate instead of stopping instantly. Higher = sharper. Recommended: 900",
    ["hs2_move_ground_accel"] = "The acceleration at which a player gains speed, stops and turns on the ground. Higher = more responsive movement, without ice-like sliding or inertia. 0 = engine default (viscous). Recommended: 2500",
    ["hs2_move_air_cap"] = "Air strafing cannot accelerate above running speed × this value (bunny-hop protection). The speed you had when jumping is never lost. Recommended: 1.15",
    ["hs2_camera_motion"] = "Gentle camera sway and slight tilt based on movement speed and direction. 0 = off; does not change player speeds. Recommended: 0.7",
    ["hs2_killer_speed_kmh"] = "Running speed of all Killers: without a pill and in all pills in the mode (characters.lua). 38.5 km/h = 421 units/s. All Killers' walking speed is in the row above (recommended: 7). Recommended: 38.5",
    ["hs2_door_bust_kmh"] = "A door is busted only if you run at it at least this fast (and the survivor is holding Shift). Slower — the door simply opens. Recommended: 20",
    ["hs2_pill_door_bust"] = "On — pills can bust doors; damage to props and NPCs remains blocked. Off — pills cannot bust doors.",
    ["hs2_pill_climb"] = "Killers with the climb flag in characters.lua climb up a wall while the right mouse button is held and the wall is directly ahead. Also works for pills that cannot climb on their own. Recommended: on",
    ["hs2_pill_min_height"] = "Pill models shorter than this are scaled up to it (at most 4×) so the Killer is not tiny. Forms that shrink themselves (Ao Oni form) are unchanged. Standing player ≈ 72. 0 = off. Recommended: 84",
    ["hs2_pill_scale_mult"] = "Shared size multiplier for all Killer models (appearance only; does not change the hitbox). 1 = original. Recommended: 1.25",
    ["hs2_pill_climb_speed"] = "Wall-climb speed in units/sec (unless the character has its own climb = { speed = ... }). Recommended: 120",
    ["hs2_kl_crawlrun_mult"] = "Multiplier for wall-climb speed while holding Shift. Does not affect crouch-run speed. Recommended: 1",
    ["hs2_pill_m1_cd"] = "Pause between left-click attacks for all pills in the mode. Remaining time is shown at the bottom of the screen. Recommended: 1",
    ["hs2_pill_melee_range"] = "How far in front of the Killer (units, from the hitbox edge) the attack reaches — a box-shaped hitbox like in Forsaken; does not hit behind or to the sides. Recommended: 95",
    ["hs2_pill_melee_width"] = "Width of the attack box, in units. Recommended: 70",
    ["hs2_pill_melee_height"] = "Height of the attack box, in units. Recommended: 90",
    ["hs2_attack_hitbox_time"] = "Server-side duration of the active attack zone and residual hitbox display. Changes the actual hit and visualization immediately, without code edits. Recommended: 1",
    ["hs2_pill_cam_collide"] = "On — the third-person camera collides with walls and ceilings and does not show what is behind them. Recommended: on",
    ["hs2_exe_wh_interval"] = "Sonic.EXE passively sees living survivors through walls at this interval, in seconds, without pressing a button (red outline, like an aura). Recommended: 19",
    ["hs2_exe_wh_time"] = "How many seconds Sonic.EXE's highlight lasts. Pumpkin Rabbit highlights with the right mouse button (45 s cooldown, 8 s highlight). Recommended: 3",
    ["hs2_exe_wh_radius"] = "Beyond this distance (units), Sonic.EXE cannot see survivors. Recommended: 8000",
    ["hs2_exe_boost_chase_kmh"] = "If a trap triggers while Sonic.EXE is chasing, its boost does not exceed this value. Outside a chase — normal boost. Everyone sees the trap effect. Recommended: 40",
    ["hs2_bendy_cards_max"] = "How many Bendy cardboard traps can be active at once. Recommended: 3",
    ["hs2_bendy_slow_time"] = "How many seconds the caught survivor is slowed; everyone sees their highlight for the entire duration. Recommended: 10",
    ["hs2_bendy_card_immune"] = "After a survivor is freed, cardboard traps cannot catch them for this many seconds. Recommended: 8",
    ["hs2_bendy_pull_range"] = "Range of the frontal pull volume, in units. Pulls only forward, with direct line of sight and into a free space. Recommended: 400",
    ["hs2_bendy_pull_width"] = "Width of the frontal pull volume, in units. Recommended: 180",
    ["hs2_bendy_pull_height"] = "Height of the frontal pull volume, in units. Recommended: 120",
    ["hs2_bendy_portal_range"] = "Placement radius for the ink portal (Bendy Redrawn's first ability), in units. 0 = no limit. Recommended: 1500",
    ["hs2_eyx_leap_radius"] = "EYX damage radius during a jump, in units. Recommended: 80",
    ["hs2_oni_exit_root"] = "How many seconds Ao Oni cannot move after leaving its form. Recommended: 1",
    ["hs2_oni_exit_stun"] = "Survivors near Ao Oni when it leaves its form cannot move for this many seconds. Recommended: 0.5",
    ["hs2_oni_exit_radius"] = "Stun radius when leaving the form, in units. Recommended: 150",
    ["hs2_bonnie_rush_kmh"] = "Bonnie's running speed during the Rushdown dash (normal Killer running speed — 38.5). Recommended: 55",
    ["hs2_bonnie_rush_time"] = "How many seconds the dash lasts. 0 = ability disabled. Recommended: 3",
    ["hs2_bonnie_rush_cd"] = "Rushdown cooldown after it ends. Recommended: 25",
    ["hs2_lms_default_duration"] = "Fixed LMS duration. With track timing enabled, it is used for tracks without a declared duration.",
    ["hs2_double_trouble_force"] = "On — two Killers every round if there are at least 3 players on the server, ignoring the threshold above. Killers do not hurt each other; in LMS, both Killers and the last survivor always see each other. Recommended: off",
    ["hs2_chat_cmds"] = "On — admins type !respawn <nick>, !respawnall, !start, !stop, !killer <nick>, !goto, !bring, !slay, !help in chat. A hint appears to the right of chat, and Tab completes the command. Regular players cannot use the commands. Recommended: on",
    ["hs2_addons_fastdl"] = "Models, textures and sounds from addons built into the mode (pills, etc.) are added to downloads (resource.AddFile). sv_downloadurl is required; otherwise downloading is slow. Takes effect after a map change. Recommended: on",
    ["hs2_addons_workshop_dl"] = "On join, the player automatically downloads content from addons built into the mode from Steam Workshop — without a subscription and quickly. Lua still comes from the mode. Takes effect after a map change. Recommended: on",
    ["hs2_vc_team_radio"] = "On — when the radio key is pressed (H, changeable in Binds), only the player's living team hears them, at any distance, with static and clicks. Normal voice (N) remains proximity-based 3D. Recommended: on",
    ["hs2_vc_radio"] = "On — listeners hear a short radio click at the start and end of each voice phrase (only those who can hear the speaker). Recommended: off",
    ["hs2_alive_banner"] = "On — in the player card on the left, below the Survivors counter, is a list of living survivors with avatars; a dead player fades to red and is crossed out. Off — counter only. Recommended: on",
    ["hs2_killfeed"] = "Standard GMod 'who killed whom' lines in the top right. Off — no lines; an 'alive' banner appears instead. Recommended: off",
    ["hs2_voice_panel"] = "On — speaker cards appear on the right: avatar, nickname and voice volume, in the mode's HUD style. Only people you can currently hear are shown (the living cannot see the dead). Off — no cards at all (the standard GMod panel remains hidden). Recommended: on",
    ["hs2_voice_radius"] = "Beyond this distance (units), voice cannot be heard at all. Recommended: 2000",
    ["hs2_vc_3d_dist"] = "Up to this distance, voice is 3D — you can hear whether someone is speaking on the left or right. Beyond it, the sound is flat and fades smoothly to the voice radius. Recommended: 800",
    ["hs2_vc_far_vol"] = "Voice volume immediately beyond the 3D zone (0..1), then smoothly down to silence at the voice radius. Recommended: 0.4",
    ["hs2_vc_spec_3d"] = "On — spectators hear the living in 3D, from the camera position (of the player they are watching). Off — flat sound",
    ["hs2_vc_mute"] = "Voice volume multiplier through a wall (1 = no muffling). Recommended: 0.35",
    ["hs2_vc_water"] = "Voice volume multiplier for a speaker underwater. Recommended: 0.5",
    ["hs2_halloween"] = "Master switch for the event. On — glowing pumpkins appear around the map throughout the round; any player in the round who walks through one receives candy and coins. Off — no pumpkins at all (existing ones vanish immediately), and candy is neither given nor displayed. Purchases and coins remain, and saved candy is not deleted. Turn it off after Halloween",
    ["hs2_halloween_max"] = "Never more pumpkins than this on the map, keeping the load low. Recommended: 12",
    ["hs2_halloween_interval"] = "How often a new pumpkin appears while there are fewer than the maximum. The full limit appears right at round start. Recommended: 15",
    ["hs2_halloween_life"] = "An untouched pumpkin fades and appears elsewhere. 0 = never fades. Recommended: 120",
    ["hs2_halloween_candy"] = "Candy is saved in the player profile for the event shop. Recommended: 1",
    ["hs2_halloween_money"] = "Coins are credited directly to the player. Recommended: 2",
    ["hs2_halloween_mindist"] = "Pumpkins do not spawn right next to living players — they have to be found. Recommended: 500",
    ["hs2_flash_enabled"] = "Custom flashlight with hand animations instead of the standard one. Living survivors only, during a round. Casts shadows and does not shine through walls",
    ["hs2_flash_distance"] = "How far the beam reaches, in units. Recommended: 900",
    ["hs2_flash_fov"] = "Angle of the light cone in degrees. Recommended: 55",
    ["hs2_flash_brightness"] = "Flashlight brightness. Recommended: 1.5",
    ["hs2_flash_others_max"] = "How many other players' flashlights are rendered as full shadow-casting lights (first those shining on you, then the nearest in view). The engine allows at most 8 of these light sources including your own. Recommended: 4",
    ["hs2_flash_fallback"] = "On — flashlights above the limit cast a soft patch of light where the beam hits (no shadows, low cost), so with 9+ players all are visible. May shine slightly through thin walls. Recommended: on",
    ["hs2_nv_range"] = "Radius within which the Killer's night vision illuminates the surroundings, in units. Recommended: 1400",
    ["sv_bboxrealism"] = "Reduces standing and crouching width for regular players. Killer pills keep their own hitboxes.",
    ["hs2_runner_shove_cd"] = "Pause between shoves. Recommended: 40",
    ["hs2_runner_shove_range"] = "How far in front of the Runner the Killer can be. Recommended: 110",
    ["hs2_runner_shove_width"] = "Total width of the shove hitbox. Recommended: 110",
    ["hs2_runner_shove_height"] = "Height of the shove hitbox. Recommended: 72",
    ["hs2_runner_shove_vertical"] = "Maximum height difference between the Runner and the Killer. Recommended: 72",
    ["hs2_runner_shove_force"] = "Speed at which the Killer is pushed away from the Runner. Recommended: 520",
    ["hs2_runner_shove_slow_time"] = "Duration of the sprint lockout and slowdown after a shove. Recommended: 1.5",
    ["hs2_runner_shove_slow_mult"] = "Killer speed multiplier during the slowdown. Recommended: 0.55",
    ["hs2_runner_shove_dot"] = "Minimum dot product between the Runner's body direction and the target: 1 = directly ahead, 0 = hemisphere, -1 = all around. Recommended: 0.15",
    ["hs2_runner_adrenaline_cd"] = "Pause between adrenaline activations. Recommended: 35",
    ["hs2_runner_adrenaline_run_kmh"] = "Running speed with Shift held during adrenaline. Recommended: 47",
    ["hs2_runner_adrenaline_walk_kmh"] = "Walking speed without Shift during adrenaline. Recommended: 24",
    ["hs2_runner_adrenaline_time"] = "Duration of the speed boost after activation. Recommended: 8",
    ["hs2_angel_radius"] = "A Killer's hit on a survivor closer than this distance (units) to an Angel with an active block is redirected entirely to the Angel. Recommended: 150",
    ["hs2_angel_block_window"] = "How many seconds after pressing 1 the Angel can intercept a hit. If it does not intercept one, the block still goes on cooldown. Recommended: 6",
    ["hs2_angel_block_cd"] = "How long to wait after a block triggers. Reviving also restarts this cooldown. Recommended: 55",
    ["hs2_angel_block_cd_start"] = "How many seconds from round start the block is unavailable. This is a separate cooldown, unrelated to the post-use cooldown. Recommended: 55",
    ["hs2_angel_revive_cd_after"] = "Revive cooldown after it has been used. 0 = once per round with no cooldown. Recommended: 0",
    ["hs2_angel_revive_cd"] = "How many seconds from round start until the Angel unlocks revive (once per round). Recommended: 240",
    ["hs2_angel_respawn_delay"] = "Pause between the block and the Angel appearing at its ritual. Recommended: 2",
    ["hs2_angel_lms"] = "Off — when only the last survivor remains, the Angel's block and revive do not work (the ritual still works). Recommended: off",
    ["hs2_angel_res_volume"] = "The revive sound is heard across the whole map; this is its volume (0-1). Each player can also lower it locally with hs2_cl_angel_res_volume. Recommended: 0.35",
    ["hs2_luck_coin_chance"] = "Chance that the coin (1) grants +1 luck charge (max. 3). Recommended: 50",
    ["hs2_luck_coin_cd"] = "Cooldown for ability 1 (coin). Recommended: 1.5",
    ["hs2_luck_gun_delay"] = "How many seconds Luck aims (and moves slowly) before firing. Recommended: 1.5",
    ["hs2_luck_gun_slow"] = "Luck's speed multiplier while aiming (0.4 = 40% of normal). Recommended: 0.4",
    ["hs2_luck_gun_range"] = "Shot range in units (hits the Killer player and their pill). Recommended: 1500",
    ["hs2_luck_gun_cd"] = "Short cooldown after firing (charges are spent anyway). Recommended: 5",
    ["hs2_luck_gun_cost"] = "How many luck charges (out of 3) the pistol spends. HELL YEA always spends all 3. Recommended: 2",
    ["hs2_luck_stun3_chance"] = "Chance on hit. The 3/5/7 sec chances are added together; the remainder has no effect. Recommended: 30",
    ["hs2_luck_stun5_chance"] = "Chance on hit (combined with 3 and 7 sec, cannot exceed 100). Recommended: 20",
    ["hs2_luck_stun7_chance"] = "Chance on hit (combined with 3 and 5 sec, cannot exceed 100). Recommended: 10",
    ["hs2_luck_hellyea_chance"] = "Chance that ability 3 (spends all 3 charges) grants a speed boost. Recommended: 50",
    ["hs2_luck_hellyea_time"] = "How many seconds the speed boost lasts. Recommended: 3",
    ["hs2_luck_hellyea_kmh_min"] = "Lower bound of the random speed. Recommended: 40",
    ["hs2_luck_hellyea_kmh_max"] = "Upper bound of the random speed. Recommended: 45",
    ["hs2_luck_hellyea_cd"] = "Short cooldown after ability 3. Recommended: 3",
    ["hs2_luck_lms"] = "Off — when only the last survivor remains, only coins work. Recommended: on",
    ["hs2_trap_wire_cd"] = "Cooldown after finishing placing the tripwire; placing the first end does not start the cooldown. Recommended: 15",
    ["hs2_trap_mine_cd"] = "Cooldown after throwing a mine. Recommended: 15",
    ["hs2_trap_recall_cd"] = "After ability 3, all abilities go on a shared cooldown. Recommended: 25",
    ["hs2_trap_reach"] = "How far from yourself you can place the end of a tripwire. Recommended: 200",
    ["hs2_trap_wire_len"] = "Maximum distance between ends A and B (cannot pass through walls). Recommended: 300",
    ["hs2_trap_wire_max"] = "How many tripwires can be active at once. Recommended: 3",
    ["hs2_trap_wire_kmh"] = "A Killer who touches a tripwire cannot run faster than this. Recommended: 30",
    ["hs2_trap_wire_time"] = "How many seconds the slowdown lasts. Recommended: 3",
    ["hs2_trap_mine_max"] = "How many mines can be active at once. Recommended: 2",
    ["hs2_trap_mine_radius"] = "The mine triggers when the Killer is closer than this. Recommended: 150",
    ["hs2_trap_mine_blur"] = "How many seconds the Killer's screen is blurred. Recommended: 3",
    ["hs2_trap_mine_turn"] = "How smoothly the mine turns the Killer's camera (0 = no turning). Recommended: 120",
    ["hs2_trap_boost_chance"] = "After the blur, the Killer gets a dash — fair compensation for the disorientation. Recommended: 100",
    ["hs2_trap_boost_kmh"] = "Killer dash speed after a mine. Recommended: 45",
    ["hs2_trap_boost_time"] = "How many seconds the dash lasts. Recommended: 2",
    ["hs2_trap_recall_radius"] = "Killers closer than this to the mine when traps are recalled receive a weakened effect. Recommended: 250",
    ["hs2_trap_recall_mul"] = "Multiplier for the blur/turn/dash caused by the pop when recalling (0 = no effect). Recommended: 0.35",
    ["hs2_trap_lms"] = "Off — when only the last survivor remains, new traps cannot be placed (existing ones still work). Recommended: on",
    ["hs2_ng_taser_unlock"] = "The first taser shot is available only this many seconds after round start. Recommended: 25",
    ["hs2_ng_taser_cd"] = "Cooldown after firing (hit or miss). Canceling aim gives a 1 s pause. Recommended: 35",
    ["hs2_ng_taser_range"] = "How far the dart flies (shown in meters on the crosshair). Recommended: 700",
    ["hs2_ng_taser_aim_time"] = "How many seconds the taser stays raised before automatically lowering. Fire by pressing 1 again; it does not fire automatically. Recommended: 20",
    ["hs2_ng_taser_cone"] = "How accurately you must aim: a Killer inside this angle (with no wall between you) is captured. Recommended: 6",
    ["hs2_ng_taser_stun"] = "Stun duration when firing at the first auto-charge stage. Recommended: 1.5",
    ["hs2_ng_taser_s1"] = "Delay before the first auto-charge stage. Current default: 2.5 sec",
    ["hs2_ng_taser_s2"] = "Auto-charge time to the second stage. Current default: 8 sec",
    ["hs2_ng_taser_s3"] = "Auto-charge time to the third stage. Current default: 16 sec",
    ["hs2_ng_taser_stun2"] = "Stun duration when firing at the second stage; the Killer's screen is also blurred. Recommended: 5",
    ["hs2_ng_taser_stun3"] = "Stun duration when firing at the third stage. Recommended: 5",
    ["hs2_ng_taser_blur3"] = "3rd stage: how many seconds the Killer's screen is blurred (and forward/backward are reversed until the tether ends). Recommended: 2",
    ["hs2_ng_tether_time"] = "How many seconds after a hit the Killer and guard are linked by a tether (at least stun duration + 1). It breaks if they move farther than 1.5× the taser range apart. Recommended: 8",
    ["hs2_ng_tether_killer_kmh"] = "After a hit, the Killer (after the stun) cannot move faster than this while the tether holds. Recommended: 4",
    ["hs2_ng_tether_guard_kmh"] = "While the tether holds the Killer, the guard cannot move faster than this either. Recommended: 7",
    ["hs2_ng_tether_s1_guard_kmh"] = "Speed cap for this side while Night-Guard's tether holds at this stage.",
    ["hs2_ng_tether_s1_killer_kmh"] = "Speed cap for this side while Night-Guard's tether holds at this stage.",
    ["hs2_ng_tether_s2_guard_kmh"] = "Speed cap for this side while Night-Guard's tether holds at this stage.",
    ["hs2_ng_tether_s2_killer_kmh"] = "Speed cap for this side while Night-Guard's tether holds at this stage.",
    ["hs2_ng_tether_s3_guard_kmh"] = "Speed cap for this side while Night-Guard's tether holds at this stage.",
    ["hs2_ng_tether_s3_killer_kmh"] = "Speed cap for this side while Night-Guard's tether holds at this stage.",
    ["hs2_ng_taser_aim_slow"] = "Guard speed multiplier while holding the taser raised. Recommended: 0.6",
    ["hs2_ng_cam_count"] = "The guard places cameras by holding 2 while looking at a wall/ceiling. Above this number, a new camera replaces the oldest. Recommended: 4",
    ["hs2_ng_cam_reach"] = "How far from yourself (in the direction you are looking) you can place a camera. Recommended: 250",
    ["hs2_ng_cam_time"] = "Camera time reserve: leaving early saves the remainder; when it runs out, the camera recharges and a new reserve is granted. Recommended: 20",
    ["hs2_ng_cam_cd"] = "Cooldown when the camera time reserve runs out (leaving early does not trigger it). Recommended: 120",
    ["hs2_ng_cam_uses"] = "How many times per round a full reserve of camera time is granted. Recommended: 3",
    ["hs2_ng_cam_mark_range"] = "How far from the camera you can keep a target in your sights to mark it. Recommended: 1800",
    ["hs2_ng_cam_mark_pitch"] = "Up/down angular tolerance for marking through a camera. Recommended: 36",
    ["hs2_ng_cam_mark_yaw"] = "Left/right angular tolerance for marking through a camera. Recommended: 76",
    ["hs2_ng_cam_mark_cone"] = "Minimum allowed angle between the camera direction and the target for marking. Recommended: 4",
    ["hs2_ng_cam_mark_hold"] = "How many seconds you must keep the target steady in frame to trigger the mark. Recommended: 2.5",
    ["hs2_reward_mark"] = "How many coins a survivor receives when their Night-Guard camera spots a Killer. The same Killer counts at most once every hs2_reward_mark_cd seconds. Recommended: 15",
    ["hs2_reward_mark_cd"] = "Pause before another reward for the same Killer (prevents camera farming). Recommended: 20",
    ["hs2_reward_hit"] = "Luck's pistol stun, a taser hit, a mine triggering, or a flashlight blind. Recommended: 25",
    ["hs2_reward_help"] = "The Angel's block saved a survivor from a hit, or revived a dead player. Recommended: 40",
    ["hs2_reward_cap"] = "Total coins a player can receive per round from marks, hits and assists. Tasks and wins do not count toward the cap. 0 = no limit. Recommended: 150",
    ["hs2_task_model_size"] = "Task models (panels/control boxes) are scaled down so they do not block passages. 0 = original size. Recommended: 48",
    ["hs2_ng_flash_blind"] = "How many seconds the Killer's screen is dark gray (without a white flash). Recommended: 3",
    ["hs2_ng_flash_cd"] = "Cooldown for the flashlight flash. Recommended: 30",
    ["hs2_ng_flash_range"] = "How far the flash reaches. Recommended: 600",
    ["hs2_ng_flash_cone"] = "Beam width: a Killer inside this angle with no wall between you is blinded. Recommended: 25",
    ["hs2_ng_lms"] = "Off — when only the last survivor remains, only the flashlight works. Recommended: on",
    ["hs2_emotes_enabled"] = "Emote wheel (G, changeable in O-menu → Binds) and emote purchases in O-menu → Emotes icon. Off — emotes cannot be started (purchased ones are kept); use this if AM4 animations or models are not working correctly. Recommended: on",
    ["hs2_emote_lobby"] = "Whether dancing is allowed while waiting and after the round ends. Recommended: on",
    ["hs2_emote_round"] = "During a round, emotes are available to living players on both teams while not in pill form. Recommended: on",
    ["hs2_emote_chase_block"] = "If the Killer is chasing a survivor, an emote cannot be started, and one already in progress is interrupted. Recommended: on",
    ["hs2_emote_damage_cancel"] = "Any damage taken immediately interrupts the emote. Recommended: on",
    ["hs2_emote_max_time"] = "Maximum duration of a looping emote (dance, etc.). 0 = until the player cancels it. Gestures (waving, nodding) play once. Recommended: 30",
    ["hs2_emote_music"] = "AM4 dances play their own music from the player (everyone nearby hears it, including the Killer). Each player can disable it in their own settings. Recommended: on",
    ["hs2_cl_emotes_actmod"] = "ActMod animations and Base Anim-AM4 are already built into the mode (Pack 3). Off — emotes cannot be started (purchased ones are kept). Use this if the animations are not working correctly. Recommended: on",
    ["hs2_tp_allow"] = "0 — 3rd person disabled for everyone (except emotes — the camera still moves back during dances). 1 — only outside a round. 2 — also for living survivors during a round. Not allowed for Killers. Recommended: 2",
    ["hs2_tp_max_dist"] = "The player chooses the distance in the O-menu, but no farther than this value (units). Recommended: 140",
    ["hs2_price_killer_bon"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_survivor_angel"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_survivor_luck"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_survivor_trapper"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_survivor_nightguard"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_pumpkin_rabbit"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_nosey"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_bendy_redrawn"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_locust"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_rachel"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_bon_withered"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_aka_manto"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_ao_oni"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_sonic_exe"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_eyx"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_ignited_bonnie"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_herobrine"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_killer_indoraptor"] = "How many coins the character costs in the O-menu (Characters and Shop tabs). 0 = free (granted via the button). Characters already purchased stay with the player; banning a pill refunds its current price",
    ["hs2_price_hello"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_bowdeep"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_regal"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_clues"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_statue"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_takel"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_dab"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_liar"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_sorry"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_violin"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_look"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_sneeze"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_paws"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_crab"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_rawr"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_roar"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_reanimated"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_skeleton"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_wednesday"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_nocure"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_mask"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_overdrive"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_slide"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_potato"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_hype"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_oldschool"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_swing"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_macarena"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_artgiant"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_coronation"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_gracious"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_deflated"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_lowrider"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_bygone"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_telenovela"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_funktime"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_dancediscot3"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_dancepump"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_teenspirit"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_salute"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_happyskipping"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_caffeine"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_highlife"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_lottalove"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_outburst"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_jaywalk"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_pompous"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_lineage"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_tangle"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_asteroid"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_highfive"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_koreaneagle"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_bhangra"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_lazerdance"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",
    ["hs2_price_soar"] = "How many coins the emote costs in the O-menu → Emotes icon. 0 = available to everyone for free",

}) do HS2_TIP_EN[k] = v end
for k, v in pairs({

	["= текущее"] = "= atual",
	["3-е лицо: 0 нельзя / 1 вне раунда / 2 и в раунде"] = "3ª pessoa: 0 desativado / 1 fora do round / 2 também no round",
	["3-е лицо: макс. дистанция камеры"] = "3ª pessoa: distância máx. da câmera",
	["Аддоны: закачка из Workshop при входе"] = "Addons: baixar do Workshop ao entrar",
	["Аддоны: раздача контента через FastDL"] = "Addons: distribuir conteúdo via FastDL",
	["Админ-команды в чате через «!»"] = "Comandos de admin no chat com «!»",
	["Ангел: блок и возрождение в LMS"] = "Anjo: bloqueio e ressurreição no LMS",
	["Ангел: возрождение ПОСЛЕ использования, сек"] = "Anjo: recarga da ressurreição APÓS uso, s",
	["Ангел: возрождение С НАЧАЛА раунда, сек"] = "Anjo: recarga da ressurreição DESDE o início, s",
	["Ангел: громкость возрождения на карту"] = "Anjo: volume da ressurreição no mapa",
	["Ангел: окно блока, сек"] = "Anjo: janela do bloqueio, s",
	["Ангел: откат блока ПОСЛЕ использования, сек"] = "Anjo: recarga do bloqueio APÓS uso, s",
	["Ангел: откат блока С НАЧАЛА раунда, сек"] = "Anjo: recarga do bloqueio DESDE o início, s",
	["Ангел: подъём на ритуале через, сек"] = "Anjo: aparecimento no ritual após, s",
	["Ангел: радиус блока"] = "Anjo: raio do bloqueio",
	["Анти-Bhop: пауза между прыжками, сек"] = "Anti-Bhop: pausa entre saltos, s",
	["Ао Они"] = "Ao Oni",
	["Ао Они: оглушение выживших, сек"] = "Ao Oni: atordoamento dos sobreviventes, s",
	["Ао Они: радиус оглушения"] = "Ao Oni: raio do atordoamento",
	["Ао Они: стоит после выхода из облика, сек"] = "Ao Oni: imobilizado após sair da forma, s",
	["Близость: радиус (юниты)"] = "Proximidade: raio (un.)",
	["Близость: разница по высоте (юниты)"] = "Proximidade: diferença de altura (un.)",
	["Выбивание дверей от скорости, км/ч"] = "Arrombar portas a partir de, km/h",
	["Выживший тратит только рядом с киллером"] = "Sobrevivente gasta só perto do assassino",
	["Выживших для полной победы"] = "Sobreviventes para vitória completa",
	["Голос: громкость за зоной 3D"] = "Voz: volume além da zona 3D",
	["Голос: дистанция объёмного звука (3D)"] = "Voz: distância do som 3D",
	["Голос: наблюдатели слышат живых в 3D"] = "Voz: espectadores ouvem vivos em 3D",
	["Голос: плашка «кто говорит» справа"] = "Voz: placa «quem fala» à direita",
	["Голос: рация команды (клавиша H)"] = "Voz: rádio da equipe (tecla H)",
	["Голос: щелчок рации"] = "Voz: clique de rádio",
	["Да"] = "Sim",
	["Движение (WASD) отменяет эмоцию"] = "Movimento (WASD) cancela o emote",
	["Двойной киллер всегда (от 3 игроков)"] = "Sempre dois assassinos (3+ jogadores)",
	["Динамика камеры"] = "Dinâmica da câmera",
	["Забыть свои умолчания (вернуть из shared.lua)"] = "Esquecer padrões personalizados (usar shared.lua)",
	["Задание «Рубильники»"] = "Tarefa «Interruptores»",
	["Задание «Цифры по порядку»"] = "Tarefa «Números em ordem»",
	["Заданий в раунде"] = "Tarefas por round",
	["Задания: не ближе к спавнам, юнитов"] = "Tarefas: distância mín. dos spawns, un.",
	["Задания: размер модели, юнитов"] = "Tarefas: tamanho do modelo, un.",
	["Запасная длина LMS, сек"] = "Duração reserva do LMS, s",
	["Запрет эмоций во время погони"] = "Bloquear emotes durante a perseguição",
	["Заставка под киллера (как в Forsaken)"] = "Introdução do assassino (estilo Forsaken)",
	["Ивент Хэллоуина включён"] = "Evento de Halloween ativado",
	["Камера 3-го лица"] = "Câmera de 3ª pessoa",
	["Камера пилла не заходит в стены"] = "Câmera da pílula não atravessa paredes",
	["Киллер тратит только рядом с выжившим"] = "Assassino gasta só perto de um sobrevivente",
	["Киллер: бег км/ч"] = "Assassino: corrida km/h",
	["Киллер: присед км/ч"] = "Assassino: agachado km/h",
	["Киллер: присед-бег км/ч"] = "Assassino: agachado+sprint km/h",
	["Киллер: ходьба км/ч"] = "Assassino: caminhada km/h",
	["Килфид GMod справа сверху"] = "Killfeed do GMod no canto superior direito",
	["Конфет за тыкву"] = "Doces por abóbora",
	["ЛКМ: высота зоны удара"] = "M1: altura da zona de golpe",
	["ЛКМ: глубина зоны удара"] = "M1: profundidade da zona de golpe",
	["ЛКМ: перезарядка, сек"] = "M1: recarga, s",
	["ЛКМ: ширина зоны удара"] = "M1: largura da zona de golpe",
	["Макс. высота стоячего хитбокса пилла"] = "Altura máx. da hitbox em pé da pílula",
	["Макс. длина танца, сек"] = "Duração máx. da dança, s",
	["Макс. ширина стоячего хитбокса пилла"] = "Largura máx. da hitbox em pé da pílula",
	["Мин. рост модели пилла, ед."] = "Altura mín. do modelo da pílula, un.",
	["Монет за тыкву"] = "Moedas por abóbora",
	["Музыка погони держится после потери, сек"] = "Música da perseguição dura após perder, s",
	["Музыка у эмоций"] = "Música dos emotes",
	["Награда: победа, монет"] = "Recompensa: vitória, moedas",
	["Награда: частичная победа, монет"] = "Recompensa: vitória parcial, moedas",
	["Награды: лимит за раунд, монет"] = "Recompensas: limite por round, moedas",
	["Награды: отметка киллера, монет"] = "Recompensas: marcar assassino, moedas",
	["Награды: повтор отметки того же киллера, сек"] = "Recompensas: repetir marcação do mesmo assassino, s",
	["Награды: помощь союзнику, монет"] = "Recompensas: ajudar um aliado, moedas",
	["Награды: попадание по киллеру, монет"] = "Recompensas: acertar o assassino, moedas",
	["Не ближе к игрокам, юниты"] = "Distância mín. dos jogadores, un.",
	["Нет"] = "Não",
	["Новая тыква каждые, сек"] = "Nova abóbora a cada, s",
	["Отсрочка для убийства на последних секундах, сек"] = "Margem para abate nos últimos segundos, s",
	["Пиллы выбивают двери"] = "Pílulas arrombam portas",
	["Пиллы: присед км/ч (0 = роль)"] = "Pílulas: agachado km/h (0 = função)",
	["Пиллы: присед-бег км/ч (0 = роль)"] = "Pílulas: agachado+sprint km/h (0 = função)",
	["Плавное замедление на земле, ед/с²"] = "Desaceleração suave no chão, un/s²",
	["ПНВ киллера"] = "Visão noturna do assassino",
	["ПНВ: дальность"] = "Visão noturna: alcance",
	["Ползание по стенам (climb)"] = "Escalar paredes (climb)",
	["Предел разгона в воздухе, × бег"] = "Limite de aceleração no ar, × corrida",
	["Радиус звука двери"] = "Raio do som da porta",
	["Размер моделей пиллов, ×"] = "Tamanho dos modelos das pílulas, ×",
	["Расстановка заданий (0 / 1 / 2)"] = "Posicionamento das tarefas (0 / 1 / 2)",
	["Сброс"] = "Resetar",
	["Сбросить ВСЕ настройки к умолчаниям"] = "Redefinir TODAS as configurações aos padrões",
	["Сбросить выносливость к рекомендуемым значениям"] = "Redefinir estamina aos valores recomendados",
	["Сделать ВСЕ текущие значения умолчаниями"] = "Definir TODOS os valores atuais como padrão",
	["Сила прыжка пилла"] = "Força do salto da pílula",
	["Скорость ползания"] = "Velocidade de escalada",
	["Список выживших в карточке слева"] = "Lista de sobreviventes no cartão esquerdo",
	["Тема погони за стеной держится, сек"] = "Tema da perseguição atrás da parede dura, s",
	["Трата без Shift от скорости, км/ч"] = "Gasto sem Shift a partir de, km/h",
	["Три исхода раунда (частичная победа)"] = "Três resultados de round (vitória parcial)",
	["Тыкв на карте одновременно"] = "Abóboras simultâneas no mapa",
	["Тыква гаснет через, сек"] = "Abóbora apaga após, s",
	["Удар ЛКМ и камера"] = "Golpe M1 e câmera",
	["Урон отменяет эмоцию"] = "Dano cancela o emote",
	["Ускорение подъёма по стене с Shift, ×"] = "Aceleração da subida com Shift, ×",
	["Установить ровно"] = "Definir exatamente",
	["Утешительная награда, монет"] = "Recompensa de consolação, moedas",
	["Фонарик выживших (F)"] = "Lanterna dos sobreviventes (F)",
	["Фонарик выживших на F"] = "Lanterna dos sobreviventes em F",
	["Фонарик: дальность луча"] = "Lanterna: alcance do feixe",
	["Фонарик: остальные — мягким светом"] = "Lanterna: as demais com luz suave",
	["Фонарик: сколько чужих с тенями"] = "Lanterna: quantas outras com sombras",
	["Фонарик: ширина луча"] = "Lanterna: largura do feixe",
	["Фонарик: яркость"] = "Lanterna: brilho",
	["Хэллоуин: ивент «Тыквенная ночь»"] = "Halloween: evento «Noite da Abóbora»",
	["Цены: киллеры и выжившие"] = "Preços: assassinos e sobreviventes",
	["Цены: эмоции"] = "Preços: emotes",
	["Чёткость движения (разгон на земле), ед/с²"] = "Resposta do movimento (aceleração no chão), un/s²",
	["Эмоции (колесо на G)"] = "Emotes (roda em G)",
	["Эмоции включены"] = "Emotes ativados",
	["Эмоции вне раунда (лобби)"] = "Emotes fora do round (lobby)",
	["Эмоции живым выжившим в раунде"] = "Emotes para sobreviventes vivos no round",
	["Эмоции ActMod — своя коллекция встроена в режим (Pack 3)"] = "Emotes ActMod — coleção própria integrada no modo (Pack 3)",
	["Bendy Redrawn: дальность установки порта"] = "Bendy Redrawn: alcance de colocação do portal",
	["Bendy: высота притягивания"] = "Bendy: altura da atração",
	["Bendy: дальность притягивания"] = "Bendy: alcance da atração",
	["Bendy: защита после картонки, сек"] = "Bendy: proteção após cartão, s",
	["Bendy: картонка держит, сек"] = "Bendy: cartão retém, s",
	["Bendy: картонок одновременно"] = "Bendy: cartões simultâneos",
	["Bendy: ширина притягивания"] = "Bendy: largura da atração",
	["EYX: радиус урона в прыжке"] = "EYX: raio de dano no salto",
	["Ignited Bonnie: длительность Rushdown, сек"] = "Ignited Bonnie: duração do Rushdown, s",
	["Ignited Bonnie: перезарядка Rushdown, сек"] = "Ignited Bonnie: recarga do Rushdown, s",
	["Ignited Bonnie: скорость Rushdown, км/ч"] = "Ignited Bonnie: velocidade do Rushdown, km/h",
	["LMS: длительность затемнения, сек"] = "LMS: duração do escurecimento, s",
	["LMS: длительность плашки, сек"] = "LMS: duração da placa, s",
	["LMS: затемнение под плашкой"] = "LMS: escurecimento sob a placa",
	["LMS: злоба победителям"] = "LMS: maldade aos vencedores",
	["LMS: монеты победителям"] = "LMS: moedas aos vencedores",
	["LMS: размер плашки, ×"] = "LMS: tamanho da placa, ×",
	["LMS: своё оформление под каждый трек"] = "LMS: visual próprio por faixa",
	["LMS: случайный цвет арта «Last man standing»"] = "LMS: cor aleatória da arte «Last man standing»",
	["Luck (выживший)"] = "Luck (sobrevivente)",
	["Luck: дальность пистолета"] = "Luck: alcance da pistola",
	["Luck: длительность HELL YEA"] = "Luck: duração do HELL YEA, s",
	["Luck: задержка выстрела, сек"] = "Luck: atraso do disparo, s",
	["Luck: откат монетки, сек"] = "Luck: recarga da moeda, s",
	["Luck: откат пистолета, сек"] = "Luck: recarga da pistola, s",
	["Luck: откат HELL YEA, сек"] = "Luck: recarga do HELL YEA, s",
	["Luck: пистолет и HELL YEA в LMS"] = "Luck: pistola e HELL YEA no LMS",
	["Luck: скорость при прицеливании"] = "Luck: velocidade ao mirar",
	["Luck: цена пистолета, зарядов"] = "Luck: custo da pistola, cargas",
	["Luck: шанс монетки, %"] = "Luck: chance da moeda, %",
	["Luck: шанс оглушить на 3 сек"] = "Luck: chance de atordoar por 3 s",
	["Luck: шанс оглушить на 5 сек"] = "Luck: chance de atordoar por 5 s",
	["Luck: шанс оглушить на 7 сек"] = "Luck: chance de atordoar por 7 s",
	["Luck: шанс HELL YEA, %"] = "Luck: chance de HELL YEA, %",
	["Luck: HELL YEA до, км/ч"] = "Luck: HELL YEA até, km/h",
	["Luck: HELL YEA от, км/ч"] = "Luck: HELL YEA de, km/h",
	["Night-Guard (выживший)"] = "Night-Guard (sobrevivente)",
	["Night-Guard: время прицела, сек"] = "Night-Guard: tempo de mira, s",
	["Night-Guard: дальность засветки через камеру"] = "Night-Guard: alcance da marcação via câmera",
	["Night-Guard: дальность установки камеры"] = "Night-Guard: alcance de colocação da câmera",
	["Night-Guard: дальность фонаря"] = "Night-Guard: alcance da lanterna",
	["Night-Guard: дальность шокера"] = "Night-Guard: alcance do taser",
	["Night-Guard: допуск по вертикали, °"] = "Night-Guard: tolerância vertical, °",
	["Night-Guard: допуск по горизонтали, °"] = "Night-Guard: tolerância horizontal, °",
	["Night-Guard: запасов камер за раунд"] = "Night-Guard: reservas de câmera por round",
	["Night-Guard: заряд 1-й ступени, сек"] = "Night-Guard: carga da 1ª etapa, s",
	["Night-Guard: заряд 2-й ступени, сек"] = "Night-Guard: carga da 2ª etapa, s",
	["Night-Guard: заряд 3-й ступени, сек"] = "Night-Guard: carga da 3ª etapa, s",
	["Night-Guard: киллер на проводе, км/ч"] = "Night-Guard: assassino no cabo, km/h",
	["Night-Guard: конус засветки, °"] = "Night-Guard: cone de marcação, °",
	["Night-Guard: конус захвата, °"] = "Night-Guard: cone de captura, °",
	["Night-Guard: конус фонаря, °"] = "Night-Guard: cone da lanterna, °",
	["Night-Guard: макс. камер"] = "Night-Guard: máx. de câmeras",
	["Night-Guard: ночное видение камер"] = "Night-Guard: visão noturna das câmeras",
	["Night-Guard: оглушение 1-й ступени, сек"] = "Night-Guard: atordoamento da 1ª etapa, s",
	["Night-Guard: оглушение 2-й ступени, сек"] = "Night-Guard: atordoamento da 2ª etapa, s",
	["Night-Guard: оглушение 3-й ступени, сек"] = "Night-Guard: atordoamento da 3ª etapa, s",
	["Night-Guard: ослепление, сек"] = "Night-Guard: ofuscamento, s",
	["Night-Guard: откат фонаря, сек"] = "Night-Guard: recarga da lanterna, s",
	["Night-Guard: откат шокера, сек"] = "Night-Guard: recarga do taser, s",
	["Night-Guard: охранник на проводе, км/ч"] = "Night-Guard: guarda no cabo, km/h",
	["Night-Guard: перезарядка камер, сек"] = "Night-Guard: recarga das câmeras, s",
	["Night-Guard: провод держит, сек"] = "Night-Guard: cabo mantém, s",
	["Night-Guard: размытие 3-й ступени, сек"] = "Night-Guard: desfoque da 3ª etapa, s",
	["Night-Guard: своя скорость при прицеле (×)"] = "Night-Guard: velocidade própria ao mirar (×)",
	["Night-Guard: сеанс камер, сек"] = "Night-Guard: sessão das câmeras, s",
	["Night-Guard: скорость на проводе по ступеням"] = "Night-Guard: velocidade no cabo por etapa",
	["Night-Guard: удержание цели для засветки, сек"] = "Night-Guard: manter o alvo para marcar, s",
	["Night-Guard: шокер и камеры в LMS"] = "Night-Guard: taser e câmeras no LMS",
	["Night-Guard: шокер после начала раунда, сек"] = "Night-Guard: taser desbloqueia após o início, s",
	["Runner: адреналин — бег, км/ч"] = "Runner: adrenalina — corrida, km/h",
	["Runner: адреналин — длительность, сек"] = "Runner: adrenalina — duração, s",
	["Runner: адреналин — кулдаун, сек"] = "Runner: adrenalina — recarga, s",
	["Runner: адреналин — ходьба, км/ч"] = "Runner: adrenalina — caminhada, km/h",
	["Runner: вертикальный допуск, юниты"] = "Runner: tolerância vertical, un.",
	["Runner: высота зоны, юниты"] = "Runner: altura da zona, un.",
	["Runner: дальность зоны, юниты"] = "Runner: alcance da zona, un.",
	["Runner: замедление, сек"] = "Runner: desaceleração, s",
	["Runner: множитель скорости"] = "Runner: multiplicador de velocidade",
	["Runner: откат отталкивания, сек"] = "Runner: recarga do empurrão, s",
	["Runner: сила толчка, юнитов/сек"] = "Runner: força do empurrão, un/s",
	["Runner: точность направления"] = "Runner: precisão de direção",
	["Runner: ширина зоны, юниты"] = "Runner: largura da zona, un.",
	["Sonic.EXE: длительность подсветки"] = "Sonic.EXE: duração do destaque",
	["Sonic.EXE: подсветка раз в N сек"] = "Sonic.EXE: destaque a cada N s",
	["Sonic.EXE: радиус подсветки"] = "Sonic.EXE: raio do destaque",
	["Sonic.EXE: ускорение после ловушки в погоне, км/ч"] = "Sonic.EXE: aceleração após armadilha na perseguição, km/h",
	["The Angel (выживший)"] = "The Angel (sobrevivente)",
	["Trapper (выживший)"] = "Trapper (sobrevivente)",
	["Trapper: дальность установки"] = "Trapper: alcance de instalação",
	["Trapper: длительность рывка, сек"] = "Trapper: duração do impulso, s",
	["Trapper: замедление растяжкой, сек"] = "Trapper: desaceleração pelo arame, s",
	["Trapper: ловушки в LMS"] = "Trapper: armadilhas no LMS",
	["Trapper: макс. длина растяжки"] = "Trapper: comprimento máx. do arame",
	["Trapper: мин одновременно"] = "Trapper: minas simultâneas",
	["Trapper: откат мины, сек"] = "Trapper: recarga da mina, s",
	["Trapper: откат после снятия ловушек, сек"] = "Trapper: recarga após recolher armadilhas, s",
	["Trapper: откат растяжки, сек"] = "Trapper: recarga do arame, s",
	["Trapper: поворот камеры, градусы"] = "Trapper: rotação da câmera, graus",
	["Trapper: радиус мины"] = "Trapper: raio da mina",
	["Trapper: радиус хлопка при снятии"] = "Trapper: raio do estalo ao recolher",
	["Trapper: размытие от мины, сек"] = "Trapper: desfoque da mina, s",
	["Trapper: растяжек одновременно"] = "Trapper: arames simultâneos",
	["Trapper: сила эффекта при снятии"] = "Trapper: intensidade do efeito ao recolher",
	["Trapper: скорость после растяжки, км/ч"] = "Trapper: velocidade após o arame, km/h",
	["Trapper: скорость рывка киллера"] = "Trapper: velocidade do impulso do assassino",
	["Trapper: шанс ускорения киллера, %"] = "Trapper: chance de acelerar o assassino, %",
}) do HS2_ADMIN_PT[k] = v end

HS2_CL_PT      = HS2_CL_PT      or {}
HS2_CL_PT_META = HS2_CL_PT_META or {}
HS2_CL_PT_SEC  = HS2_CL_PT_SEC  or {}

--[[ ===== словарь интерфейса (ключ = английский текст из кода) ===== ]]
HS2_PT_INLINE = HS2_PT_INLINE or {}
for k, v in pairs({
	["Killer"] = "Assassino", ["Survivor"] = "Sobrevivente",
	["Killers"] = "Assassinos", ["Survivors"] = "Sobreviventes",
	["Emotes"] = "Emotes", ["Shop"] = "Loja",
	["Abilities"] = "Habilidades", ["Stats"] = "Atributos",
	["level "] = "nível ", ["empty"] = "vazio", ["Empty"] = "Vazio",
	["Banned"] = "Banido", ["banned"] = "banido", ["owned"] = "adquirido",
	["equipped"] = "equipado", ["Equipped"] = "Equipado", ["Equip"] = "Equipar",
	["in wheel"] = "na roda", ["Remove from wheel"] = "Tirar da roda",
	["Not enough coins"] = "Moedas insuficientes",
	["Not enough candy"] = "Doces insuficientes",
	["Everything is owned!"] = "Você já tem tudo!",
	["Bought: "] = "Comprado: ", ["drag to rotate"] = "arraste para girar",
	["%d coins"] = "%d moedas", ["killer"] = "assassino", ["survivor"] = "sobrevivente",
	["Coins: %d · Malice: %d"] = "Moedas: %d   ·   Maldade: %d",
	["Wheel is full — click a slot on the right"] = "A roda está cheia — clique em um slot à direita para trocar",
	["Emote wheel (G)"] = "Roda de emotes (G)",
	["LMB on a slot — put the selected emote, RMB — clear."] = "M1 no slot coloca o emote; M2 limpa o slot.",
	["Loops until cancelled (Space or G)"] = "Dança: continua até cancelar (Espaço ou G)",
	["Gesture: plays once"] = "Gesto: toca uma vez",
	["Survivor classes are coming later."] = "As classes de sobrevivente chegam depois.",
	["The round killer is whoever has the most malice; you play the one equipped here."] =
		"O assassino da rodada é quem tem mais maldade; você joga com o que equipar aqui.",
	["Run"] = "Corrida", ["Walk"] = "Caminhada", ["km/h"] = "km/h",
	["Stamina"] = "Fôlego", ["Sprint drain"] = "Gasto ao correr", ["/s"] = "/s", ["Regen"] = "Regeneração",
	["LMB — hit"] = "M1 — golpe",
	["Hits a survivor in front. Cooldown %s s"] = "Acerta um sobrevivente à frente. Recarga de %s s",
	["RMB at a wall — climb"] = "M2 na parede — escalar",
	["Climbs while RMB is held"] = "Sobe enquanto M2 estiver pressionado",
	["Shift — sprint"] = "Shift — correr", ["Uses stamina"] = "Consome fôlego",
	["F — flashlight"] = "F — lanterna", ["Casts shadows"] = "Ilumina e projeta sombras",
	["No data"] = "Sem dados", ["Auto"] = "Auto", ["Yes"] = "Sim", ["No"] = "Não",
	["Reset"] = "Restaurar", ["= current"] = "= atual", ["default "] = "padrão ",
	["Cancel"] = "Cancelar", ["Ban"] = "Banir", ["Pill ban"] = "Banir pill",
	["Find pill: name or type…"] = "Buscar pill: nome ou tipo…",
	["Loading pills…"] = "Carregando pills…",
	["Gamemode character pills"] = "Pills dos personagens do modo",
	["HEALTH"] = "VIDA", ["active"] = "ativo", ["used"] = "usado", ["ready"] = "pronto",
	["cd %d:%02d"] = "cd %d:%02d", ["HIT!"] = "ACERTOU!", ["miss"] = "errou",
	["marked a killer"] = "marcou um assassino", ["hit a killer"] = "acertou um assassino",
	["helped an ally"] = "ajudou um aliado",
	["Already used this round"] = "Já usado nesta rodada",
	["max"] = "máx.", ["off in LMS"] = "não no LMS", ["no traps"] = "sem armadilhas",
	["Wires"] = "Fios", ["Mines"] = "Minas", ["Luck"] = "Sorte",
	["no survivors nearby"] = "nenhum sobrevivente por perto",
	["Nobody to revive"] = "Ninguém para reviver", ["Revive whom?"] = "Reviver quem?",
	["Stand on the ground"] = "Fique no chão",
	["PAUSE"] = "PAUSA", ["Resume"] = "Continuar", ["Menu"] = "Menu",
	["Game settings"] = "Configurações do jogo", ["Players / server"] = "Jogadores / servidor",
	["Go AFK"] = "Sair (AFK)", ["Back from AFK"] = "Voltar do AFK",
	["Disconnect"] = "Desconectar", ["Players"] = "Jogadores", ["Server"] = "Servidor",
	["Waiting"] = "Aguardando", ["SERVER"] = "SERVIDOR",
	["Mode: "] = "Modo: ", ["Map: "] = "Mapa: ", ["Players: "] = "Jogadores: ",
	["Your ping: "] = "Seu ping: ", [" ms"] = " ms",
	[" (you)"] = " (você)", [" · dead"] = " · morto", [" · muted"] = " · silenciado",
	["Round: LMS"] = "Rodada: LMS", ["Round over"] = "Rodada encerrada",
	["Round in progress — "] = "Rodada em andamento — ",
	["Lobby — waiting for players"] = "Lobby — aguardando jogadores",
	["Shift+Esc — default menu"] = "Shift+Esc — menu padrão",
	["Really disconnect? Click again"] = "Quer mesmo desconectar? Clique de novo",
	["PLAYERS ("] = "JOGADORES (",
	[") — LMB: mute/unmute, RMB: profile"] = ")  — M1: silenciar/reativar, M2: perfil",
	["LOBBY"] = "LOBBY", ["ROUND"] = "RODADA", ["END"] = "FIM", ["SPECTATOR"] = "ESPECTADOR",
	["HP "] = "HP ", [" km/h"] = " km/h", ["CHASE "] = "PERSEGUIÇÃO ",
	["Team radio"] = "Rádio da equipe", ["Mic on"] = "Microfone ligado", ["WH "] = "WH ",
	["Emotes are disabled on the server"] = "Emotes desativados no servidor",
	["Emotes are for the living only"] = "Emotes só para vivos",
	["Emotes are unavailable in pill form"] = "Emotes indisponíveis na forma pill",
	["Not right now"] = "Agora não",
	["Emotes are off during the round"] = "Emotes desativados durante a rodada",
	["No dancing during a chase!"] = "Não dance durante uma perseguição!",
	["Emotes are off in the lobby"] = "Emotes desativados no lobby",
	["Emote not owned"] = "Emote não adquirido",
	["This model can't do that emote"] = "Este modelo não faz esse emote",
	["LMB play · G/Space close"] = "M1 jogar · G/Espaço fechar",
	["Emotes: O menu → Emotes icon"] = "Emotes: menu O → ícone Emotes",
	["empty"] = "vazio",
	["%d candy"] = "%d doces", ["Event is off"] = "Evento desativado",
}) do HS2_PT_INLINE[k] = v end

for k, v in pairs({
	["Hello Friend"] = "Olá, amigo",
	["Standing Bow"] = "Reverência em pé",
	["Regal Wave"] = "Aceno majestoso",
	["Search for Clues"] = "Procurando pistas",
	["Statuesque"] = "Pose de estátua",
	["Take the L"] = "Take the L",
	["Infinite Dab"] = "Dab infinito",
	["Liar"] = "Mentiroso",
	["I Lied, I'm Sorry"] = "Menti, desculpa",
	["Tiniest Violin"] = "Violino minúsculo",
	["The Look"] = "O olhar",
	["Smeeze"] = "Smeeze",
	["Paws & Claws"] = "Patas e garras",
	["Crabby"] = "Caranguejo",
	["Rawr"] = "Rawr",
	["Roar"] = "Rugido",
	["Reanimated"] = "Reanimado",
	["Fright Funk"] = "Funk assustador",
	["Wednesday's Dance"] = "Dança de Wednesday",
	["No Cure"] = "Sem cura",
	["Mask Off"] = "Mask Off",
	["Overdrive"] = "Sobrecarga",
	["Smooth Slide"] = "Deslize suave",
	["Mashed Potato"] = "Mashed Potato",
	["Hype"] = "Hype",
	["Old School"] = "À moda antiga",
	["Electro Swing"] = "Electro Swing",
	["The Macarena"] = "The Macarena",
	["Toosie Slide"] = "Toosie Slide",
	["Firework"] = "Firework",
	["Humble"] = "Humble",
	["Pump Up the Jam"] = "Pump Up the Jam",
	["Lowrider"] = "Lowrider",
	["Take On Me"] = "Take On Me",
	["Havana"] = "Havana",
	["Funky Time"] = "Hora funky",
	["Disco Fever"] = "Febre de disco",
	["Pump Dance"] = "Dança pump",
	["British Drive"] = "Impulso britânico",
	["Salute"] = "Saudação",
	["Happy Skipping"] = "Pulos de alegria",
	["Caffeine Rush"] = "Overdose de cafeína",
	["High Life"] = "Vida de luxo",
	["Lots of Love"] = "Muito amor",
	["Lo-fi Headbang"] = "Headbang lo-fi",
	["Jaywalk"] = "Atravessar fora da faixa",
	["Swagger Strut"] = "Andar descolado",
	["Dancer"] = "Dançarino",
	["Dreamy Keys"] = "Teclas dos sonhos",
	["Deep Explorer"] = "Explorador das profundezas",
	["High Five"] = "Bate aqui!",
	["Eagle"] = "Águia",
	["Bhangra Boogie"] = "Bhangra Boogie",
	["Laser Blast"] = "Rajada de laser",
	["Soar Above"] = "Voar alto",
}) do HS2_PT_INLINE[k] = v end

for k, v in pairs({

	["Killer Sense"] = "Sentido do Assassino",
	["Ability slot 1"] = "Espaço de habilidade 1",
	["Ability slot 2"] = "Espaço de habilidade 2",
	["Ability slot 3"] = "Espaço de habilidade 3",
	["Detection Pulse"] = "Pulso de Detecção",
	["Reality Tear"] = "Fenda da Realidade",
	["Blackout"] = "Apagão",
	["No data"] = "Sem dados",
	["Same language as Garry's Mod (gmod_language)"] = "Mesmo idioma do Garry's Mod (gmod_language)",
	["Camera distance"] = "Distância da câmera",
	["Shoulder offset"] = "Deslocamento do ombro",
	["Camera height"] = "Altura da câmera",
	["Follow speed"] = "Velocidade de acompanhamento",
	["Over-the-shoulder camera in pills"] = "Câmera sobre o ombro em pílulas",
	["All gamemode keys (menus, emotes, third person, flashlight, pill abilities) are in the Binds tab."] = "Todas as teclas do modo (menus, emotes, terceira pessoa, lanterna, habilidades de pílula) estão na aba Teclas.",
	["Set exactly"] = "Definir exatamente",
	["Reset stamina to recommended values"] = "Restaurar o fôlego aos valores recomendados",
	["Halloween: “Pumpkin Night” event"] = "Halloween: evento “Noite da Abóbora”",
	["Halloween event on"] = "Evento de Halloween ativado",
	["Master switch for the event. On: glowing pumpkins appear around the map all round long; any player in the round who walks through one gets candy and coins. Off: no pumpkins at all (existing ones vanish at once), candy is neither given nor shown. Purchases and coins stay, saved candy is not deleted. Turn it off after Halloween"] = "Interruptor principal do evento. Ativado: abóboras brilhantes aparecem pelo mapa durante toda a rodada; qualquer jogador da rodada que passe por uma recebe doces e moedas. Desativado: nenhuma abóbora (as existentes desaparecem na hora), doces não são dados nem exibidos. As compras e as moedas permanecem, os doces salvos não são apagados. Desative após o Halloween",
	["Pumpkins on the map at once"] = "Abóboras no mapa ao mesmo tempo",
	["Never more pumpkins than this on the map, so the load stays low. Recommended 12"] = "O mapa nunca tem mais abóboras que este número, mantendo a carga baixa. Recomendado: 12",
	["New pumpkin every, sec"] = "Nova abóbora a cada, s",
	["How often a new pumpkin appears while there are fewer than the maximum. The full limit appears right at round start. Recommended 15"] = "Com que frequência uma nova abóbora aparece enquanto há menos que o máximo. O limite total aparece logo no início da rodada. Recomendado: 15",
	["Pumpkin fades after, sec"] = "Abóbora some após, s",
	["An untouched pumpkin fades and appears elsewhere. 0 = never. Recommended 120"] = "Uma abóbora não coletada desaparece e surge em outro lugar. 0 = nunca. Recomendado: 120",
	["Candy per pumpkin"] = "Doces por abóbora",
	["Candy is saved in the player profile for the event shop. Recommended 1"] = "Os doces ficam salvos no perfil do jogador para a loja do evento. Recomendado: 1",
	["Coins per pumpkin"] = "Moedas por abóbora",
	["Coins go straight to the player. Recommended 2"] = "As moedas vão direto para o jogador. Recomendado: 2",
	["Min distance to players, units"] = "Distância mínima dos jogadores, unidades",
	["Pumpkins don't spawn right next to alive players, they have to be found. Recommended 500"] = "As abóboras não surgem logo ao lado de jogadores vivos, é preciso encontrá-las. Recomendado: 500",
	["Night-Guard: tether speeds by stage"] = "Night-Guard: velocidades do cabo por estágio",
	["guard"] = "guarda",
	["killer"] = "assassino",
	["Speed cap for this side while Night-Guard's tether holds at this stage."] = "Limite de velocidade deste lado enquanto o cabo da Night-Guard o mantém preso neste estágio.",
	["Yes"] = "Sim",
	["No"] = "Não",
	["Reset ALL settings to defaults"] = "Restaurar TODAS as configurações para o padrão",
	["Reset all settings to defaults?"] = "Restaurar todas as configurações para o padrão?",
	["Make ALL current values the defaults"] = "Definir TODOS os valores atuais como padrão",
	["Save all current values as defaults?"] = "Salvar todos os valores atuais como padrão?",
	["Forget custom defaults (use shared.lua)"] = "Apagar os padrões personalizados (usar shared.lua)",
	["Forget all custom defaults?"] = "Apagar todos os padrões personalizados?",
	["Reset"] = "Restaurar",
	["= current"] = "= atual",
	["default "] = "padrão ",
	["Survivors"] = "Sobreviventes",
	["Killers"] = "Assassinos",
	["Models can be changed in the lobby only"] = "Os modelos só podem ser alterados no lobby",
	["Customize model and effects"] = "Personalizar modelo e efeitos",
	["Cosmetics (admin)"] = "Cosméticos (admin)",
	["cd 0:00"] = "rec 0:00",
	["HEALTH"] = "VIDA",
	["no survivors nearby"] = "nenhum sobrevivente por perto",
	["active"] = "ativo",
	["used"] = "usado",
	["cd %d:%02d"] = "rec %d:%02d",
	["ready"] = "pronto",
	["HIT!"] = "ACERTOU!",
	["miss"] = "errou",
	["Blood Echo"] = "Eco de Sangue",
	["Blood Scent"] = "Faro Sangrento",
	["Adrenaline: speed boost in 3.5 sec"] = "Adrenalina: aumento de velocidade em 3.5 s",
	["Catch Breath: +"] = "Segundo Fôlego: +",
	["Admin commands  ·  Tab — complete"] = "Comandos de admin  ·  Tab — completar",
	["Camera: locked · %s — unlock"] = "Câmera: travada · %s — destravar",
	["Camera: free · %s — lock"] = "Câmera: livre · %s — travar",
	["V — night vision · F — grab"] = "V — visão noturna · F — agarrar",
	["max"] = "máx.",
	["off in LMS"] = "desativado em LMS",
	["need 3/3"] = "necessário 3/3",
	["Luck"] = "Sorte",
	["LUCKY! +1 luck"] = "DEU SORTE! +1 de sorte",
	["UNLUCKY"] = "SEM SORTE",
	["HIT... NO EFFECT"] = "ACERTOU... SEM EFEITO",
	["MISS"] = "ERROU",
	["used up"] = "esgotado",
	["hold 2 to place"] = "segure 2 para colocar",
	["Cams %d · %ds"] = "Câmeras %d · %ds",
	["MARKING..."] = "MARCANDO...",
	["KILLER"] = "ASSASSINO",
	["YOU"] = "VOCÊ",
	["%d m / max %d m"] = "%d m / máx. %d m",
	["Press 1 to raise and charge · press 1 again to fire · Shift to cancel"] = "Pressione 1 para levantar e carregar · pressione 1 novamente para disparar · Shift para cancelar",
	["CHARGING... press 1 to fire"] = "CARREGANDO... pressione 1 para disparar",
	["Stage %d — press 1 to fire"] = "Estágio %d — pressione 1 para disparar",
	["YOU HAVE BEEN SPOTTED · "] = "VOCÊ FOI AVISTADO · ",
	["KILLER EXPOSED · "] = "ASSASSINO EXPOSTO · ",
	[" sec"] = " s",
	["Wire holds: %.1f s"] = "O cabo segura: %.1f s",
	["Default killer pill cannot be banned:\nwithout it the killer cannot catch survivors."] = "A pílula padrão do assassino não pode ser proibida:\nsem ela, o assassino não consegue capturar sobreviventes.",
	["Find pill: name or type…"] = "Procurar pílula: nome ou tipo…",
	["Filter list by character/pill name or type"] = "Filtrar lista pelo nome do personagem/pílula ou tipo",
	["Loading pills…"] = "Carregando lista de pílulas…",
	["Ban \"%s\" (%s)?\nAll owners get back %s coins, they lose the character."] = "Banir \"%s\" (%s)?\nTodos os proprietários recebem %s moedas de volta e perdem o personagem.",
	["Pill ban"] = "Proibição de pílula",
	["Ban"] = "Banir",
	["Cancel"] = "Cancelar",
	[" coins"] = " moedas",
	["Gamemode character pills"] = "Pílulas de personagens do modo",
	["No pills: no character in characters.lua has a pill"] = "Nenhuma pílula: nenhum personagem em characters.lua tem pílula",
	["LMB: cooldown %.1f s"] = "M1: recarga %.1f s",
	["Whose form to take?"] = "De quem assumir a forma?",
	["● Easy"] = "● Fácil",
	["▲ Hard"] = "▲ Difícil",
	["◆ Medium"] = "◆ Médio",
	["place end B"] = "coloque a ponta B",
	["no traps"] = "sem armadilhas",
	["Wires"] = "Fios",
	["Mines"] = "Minas",
	["Tripwire: aim at end B and press 1 (max "] = "Estira: mire na ponta B e pressione 1 (máx. ",
	["Mine! Everyone can see you · "] = "Mina! Todos podem ver você · ",
	["LOBBY"] = "SALA",
	["ROUND"] = "RODADA",
	["END"] = "FIM",
	["SPECTATOR"] = "ESPECTADOR",
	["round"] = "rodada",
	["Stunned"] = "Atordoado",
	["Rooted"] = "Imobilizado",
	["Exhausted"] = "Exausto",
	["Blinded"] = "Cego",
	["Inverted"] = "Invertido",
	["Blurred"] = "Desfocado",
	["Dizzy"] = "Mareado",
	["Exposed"] = "Exposto",
	["Tethered"] = "Preso ao cabo",
	["Bendy mark"] = "Marca do Bendy",
	["Cannot sprint"] = "Não pode correr",
	["Body shield"] = "Escudo corporal",
	["Speed boost"] = "Aumento de velocidade",
	["Speed modifier"] = "Modificador de velocidade",
	["Speed cap"] = "Limite de velocidade",
	["Night watch"] = "Vigília noturna",
	["Trap aura"] = "Aura de armadilhas",
	["Mine! Everyone can see you"] = "Mina! Todos podem ver você",
	["Terminal link"] = "Ligação ao terminal",
	["WH in "] = "WH em ",
	["Cloak"] = "Invisibilidade",
	["more"] = "mais",
	["Hello"] = "Olá",
	["Loading model settings. Open the editor again in a moment."] = "Carregando as configurações do modelo. Abra o editor novamente em instantes.",
	["Model and effect customization"] = "Personalização de modelo e efeitos",
	["Skin"] = "Aparência",
	["This model has no configurable bodygroups."] = "Este modelo não tem bodygroups configuráveis.",
	["Select a valid model from the list first."] = "Selecione primeiro um modelo válido na lista.",
	["Model"] = "Modelo",
	["Show on character"] = "Mostrar no personagem",
	["Scale"] = "Escala",
	["Horizontal offset"] = "Deslocamento horizontal",
	["Vertical offset"] = "Deslocamento vertical",
	["Depth offset"] = "Deslocamento em profundidade",
	["Effects"] = "Efeitos",
	["Save customization"] = "Salvar personalização",
	["Customization is only available in the lobby."] = "A personalização só está disponível no lobby.",
	["Team radio"] = "Rádio da equipe",
	["Mic on"] = "Microfone ligado",
}) do HS2_PT_INLINE[k] = v end

for k, v in pairs({

	["Frozen: "] = "Congelado: ",
	["Unfrozen: "] = "Descongelado: ",
	["An admin froze you with the physgun."] = "Um administrador congelou você com o physgun.",
	["An admin unfroze you with the physgun."] = "Um administrador descongelou você com o physgun.",
	["Wait a couple of seconds"] = "Aguarde alguns segundos",
	["Welcome back: you will join from the next round"] = "Bem-vindo de volta: você entrará na próxima rodada",
	["%s is AFK and won't take part in rounds"] = "%s está em AFK e não participará das rodadas",
	["%s is back from AFK"] = "%s voltou do AFK",
	["Selected model or appearance data is invalid."] = "Os dados do modelo ou da aparência selecionados são inválidos.",
	["Appearance saved."] = "Aparência salva.",
	["Turn the team radio off first — voice and radio can't be on together"] = "Desligue a rádio da equipe primeiro — voz e rádio não podem ficar ativos ao mesmo tempo",
	["Turn the mic off first — voice and radio can't be on together"] = "Desligue o microfone primeiro — voz e rádio não podem ficar ativos ao mesmo tempo",
}) do HS2_PT_INLINE[k] = v end

for _, p in ipairs({
	{ "^Not ready: (%d+) s$", "Ainda não está pronto: %s s" },
	{ "^Pill reload available in (%d+) s$", "Recarga da pill disponível em %s s" },
	{ "^cd (%d+:%d+)$", "cd %s" },
	{ "^need (%d+)$", "precisa de %s" },
	{ "^You need (%d+) luck charges$", "Você precisa de %s cargas de sorte" },
	{ "^Stunned for (%d+) s!$", "Atordoou por %s s!" },
	{ "^STUNNED: (%d+) s$", "ATORDOADO: %s s" },
}) do HS2_PT_PATTERNS[#HS2_PT_PATTERNS + 1] = p end

for _, p in ipairs({

	{ "^Echoing Roar cooldown: (%d+) s$", "Recarga de Eco de Rugido: %s s" },
	{ "^Tether: stage (%d+), guard, km/h$", "Cabo: etapa %s, guarda, km/h" },
	{ "^Tether: stage (%d+), killer, km/h$", "Cabo: etapa %s, assassino, km/h" },
	{ "^Adrenaline: sprint (%d+) km/h, walk (%d+) km/h$", "Adrenalina: corrida %s km/h, caminhada %s km/h" },
	{ "^(.*) revived (.*)$", "%s reviveu %s" },
}) do HS2_PT_PATTERNS[#HS2_PT_PATTERNS + 1] = p end

for k, v in pairs({

	["Halloween: Pumpkin Night"] = "Halloween: Noite das Abóboras",
	["Halloween Event is here!"] = "O evento de Halloween chegou!",
	["Halloween"] = "Halloween",
	["ADDED — Glowing pumpkins appear on the map. Walk through one to collect candy and coins. An uncollected pumpkin disappears and reappears elsewhere."] = "ADICIONADO — Abóboras brilhantes aparecem no mapa. Passe por uma para coletar doces e moedas. Uma abóbora não coletada desaparece e reaparece em outro lugar.",
	["CHANGED — Pumpkins can be collected by all round participants except spectators and AFK players. No more than 12 pumpkins exist at once."] = "ALTERADO — Todos os participantes da rodada, exceto espectadores e jogadores AFK, podem coletar abóboras. Não há mais de 12 abóboras ao mesmo tempo.",
	["CHANGED — Halloween can be fully disabled in settings. Pumpkins do not appear, candy is not granted, and previous candy and purchases remain."] = "ALTERADO — O Halloween pode ser desativado por completo nas configurações. As abóboras não aparecem, doces não são concedidos e os doces e compras anteriores são mantidos.",
	["Last Survivor"] = "Último Sobrevivente",
	["ADDED — In tense moments the screen edges darken and pulse while ash falls; strong parts get light rays, glow and sparks."] = "ADICIONADO — Em momentos tensos, as bordas da tela escurecem e pulsam enquanto cinzas caem; nas partes intensas aparecem raios de luz, brilho e faíscas.",
	["CHANGED — Effects are weaker and less intrusive; they can be disabled in settings."] = "ALTERADO — Os efeitos estão mais suaves e atrapalham menos; podem ser desativados nas configurações.",
	["FIXED — In Double Trouble the final LMS now starts with 2 killers and survivors alive (final cleanup: 2 killers + 3 survivors); participants are constantly highlighted (killers via pill packs, survivors via outline)."] = "CORRIGIDO — No Double Trouble, o LMS final agora começa com 2 assassinos e sobreviventes vivos (limpeza final: 2 assassinos + 3 sobreviventes); os participantes estão sempre destacados (assassinos por packs de pills, sobreviventes por contorno).",
	["Killers and abilities"] = "Assassinos e habilidades",
	["ADDED — Add-on killer ability panels now share a consistent style."] = "ADICIONADO — Os painéis de habilidades dos assassinos de addons agora têm um estilo consistente.",
	["ADDED — After a mine explodes, the killer is highlighted while the effect lasts."] = "ADICIONADO — Após a explosão de uma mina, o assassino fica destacado enquanto o efeito durar.",
	["CHANGED — Auras are easier to see."] = "ALTERADO — As auras estão mais fáceis de ver.",
	["FIXED — In double-killer mode, abilities no longer affect the second killer, and killers cannot damage each other."] = "CORRIGIDO — No modo de dois assassinos, as habilidades não afetam mais o segundo assassino e os assassinos não podem causar dano um ao outro.",
	["FIXED — Killer traps and temporary objects no longer create unnecessary duplicates."] = "CORRIGIDO — Armadilhas e objetos temporários dos assassinos não criam mais duplicatas desnecessárias.",
	["CHANGED — Kills no longer add time to the round; survivor rewards are granted separately.(ONLY IN DOUBLE TROUBLE)"] = "ALTERADO — Abates não adicionam mais tempo à rodada; recompensas de sobreviventes são concedidas separadamente.(SOMENTE EM DOUBLE TROUBLE)",
	["ADDED — Killer first-person view is improved. (WIP)"] = "ADICIONADO — A visão em primeira pessoa dos assassinos foi melhorada. (WIP)",
	["Survivors"] = "Sobreviventes",
	["FIXED — Cameras, night vision and markers work more reliably."] = "CORRIGIDO — Câmeras, visão noturna e marcadores funcionam com mais confiabilidade.",
	["Round and players"] = "Rodada e jogadores",
	["ADDED — AFK mode: !afk, button in ESC menu or console command(hs2_afk). Toggle again to return."] = "ADICIONADO — Modo AFK: !afk, botão no menu ESC ou comando de console(hs2_afk). Ative novamente para voltar.",
	["CHANGED — Tasks spawn farther from survivor and killer spawn points."] = "ALTERADO — As tarefas aparecem mais longe dos pontos de nascimento de sobreviventes e assassinos.",
	["CHANGED — Tasks no longer subtract time from the round. (ONLY IN DOUBLE TROUBLE)"] = "ALTERADO — As tarefas não subtraem mais tempo da rodada. (SOMENTE EM DOUBLE TROUBLE)",
	["CHANGED — Bodies are automatically cleaned up after the round."] = "ALTERADO — Os corpos são removidos automaticamente após a rodada.",
	["CHANGED — Voice chat and radio cannot be active at the same time."] = "ALTERADO — O chat de voz e o rádio não podem estar ativos ao mesmo tempo.",
	["Interface"] = "Interface",
	["ADDED — P - menu: Bendy Redrawn ink portal placement range setting added (hs2_bendy_portal_range, 0 = no limit)."] = "ADICIONADO — P - menu: configuração de alcance de posicionamento do portal de tinta do Bendy Redrawn adicionada (hs2_bendy_portal_range, 0 = sem limite).",
	["CHANGED — P - menu: search, descriptions, changed-only filter and quick reset."] = "ALTERADO — P - menu: busca, descrições, filtro de parâmetros alterados e redefinição rápida.",
	["CHANGED — Notifications and panels are more compact and consistent."] = "ALTERADO — As notificações e os painéis estão mais compactos e consistentes.",
	["FIXED — Text fields no longer interfere with movement while typing."] = "CORRIGIDO — Os campos de texto não interferem mais no movimento enquanto você digita.",
	["FIXED — Round intro displays models more correctly.(WIP)"] = "CORRIGIDO — A introdução da rodada exibe os modelos com mais precisão.(WIP)",
	["Stability"] = "Estabilidade",
	["FIXED — Fixed freezes after gamemode file updates.(ONLY FOR DEV)"] = "CORRIGIDO — Corrigidos travamentos após atualizações de arquivos do modo de jogo.(SOMENTE PARA DESENVOLVEDORES)",
	["FIXED — Stats, levels and profiles save more reliably."] = "CORRIGIDO — Estatísticas, níveis e perfis são salvos com mais confiabilidade.",
	["Packs 3 and 4"] = "Packs 3 e 4",
	["ADDED — AM4 emotes use the HS2 wheel on G with a separate music-volume setting. ActMod's HUD, menu and G binding are not loaded."] = "ADICIONADO — Os emotes AM4 usam a roda HS2 em G com um ajuste separado de volume da música. O HUD, o menu e o atalho G do ActMod não são carregados.",
	["ADDED — wOS Animation Extension, DynaBase, Legacy Extensions and VManip are loaded and their files are sent to clients."] = "ADICIONADO — wOS Animation Extension, DynaBase, Legacy Extensions e VManip são carregados e seus arquivos são enviados aos clientes.",
	["ADDED — Herobrine and Indoraptor are integrated. Pack 4 registration is limited to these two forms; Scorpios Rex and Indominus Rex are not added."] = "ADICIONADO — Herobrine e Indoraptor foram integrados. O registro do Pack 4 está limitado a essas duas formas; Scorpios Rex e Indominus Rex não são adicionados.",
	["CHANGED — Indoraptor thermal vision toggles on 3, and R triggers Echoing Roar. Attacks and highlighting target survivors only."] = "ALTERADO — A visão térmica do Indoraptor alterna com 3, e R ativa Echoing Roar. Ataques e destaque atingem apenas sobreviventes.",
	["ADDED — Halloween update thank-you gift: 100 coins and 50 candy, once per profile."] = "ADICIONADO — Presente de agradecimento pela atualização de Halloween: 100 moedas e 50 doces, uma vez por perfil.",
	["Earlier r20 changes"] = "Mudanças anteriores r20",
	["Appearance and Settings"] = "Aparência e configurações",
	["ADDED — The model menu now lets you choose skin and appearance options with a preview; other players see the result."] = "ADICIONADO — O menu de modelos agora permite escolher pele e opções de aparência com prévia; os outros jogadores veem o resultado.",
	["ADDED — Class accessories can be hidden, resized and repositioned."] = "ADICIONADO — Os acessórios de classe podem ser ocultados, redimensionados e reposicionados.",
	["FIXED — Settings save, apply and reset correctly."] = "CORRIGIDO — As configurações são salvas, aplicadas e redefinidas corretamente.",
	["CHANGED — Movement, crouch and stamina drain are more predictable."] = "ALTERADO — Movimento, agachamento e consumo de estamina estão mais previsíveis.",
	["CHANGED — Pill sizes and door interaction are tuned for balance."] = "ALTERADO — O tamanho das pills e a interação com portas foram ajustados para o equilíbrio.",
	["ADDED — Cameras now have night vision, killer marking and progress feedback."] = "ADICIONADO — As câmeras agora têm visão noturna, marcação de assassinos e indicação de progresso.",
	["CHANGED — Player and task lists are more compact."] = "ALTERADO — As listas de jogadores e tarefas estão mais compactas.",
	["CHANGED — Last-survivor effects got more music-driven accents."] = "ALTERADO — Os efeitos de último sobrevivente ganharam mais acentos musicais.",
	["CHANGED — Emotes use their own wheel and can be disabled on the server."] = "ALTERADO — Os emotes usam a própria roda e podem ser desativados no servidor.",
	["ADDED — Admins can freeze a player with physgun secondary fire and unfreeze them by touching/primary fire."] = "ADICIONADO — Administradores podem congelar um jogador com o clique secundário da physgun e descongelá-lo ao tocá-lo ou usar o clique primário.",
	["FIXED — Desert Eagle and Taser models and sounds are shipped with the gamemode and used by Luck and Night-Guard abilities."] = "CORRIGIDO — Os modelos e sons de Desert Eagle e Taser são distribuídos com o modo de jogo e usados pelas habilidades de Luck e Night-Guard.",
	["ADDED — Pillar Chase models, materials and sounds are included in downloads; Nextbot Lua is not run without DrGBase."] = "ADICIONADO — Modelos, materiais e sons de Pillar Chase estão incluídos nos downloads; o Lua de Nextbot não é executado sem DrGBase.",
	["Class and Interface Fixes"] = "Correções de classes e interface",
	["FIXED — Choosing a survivor no longer changes the player model; only the class accessory is added."] = "CORRIGIDO — Escolher um sobrevivente não altera mais o modelo do jogador; apenas o acessório de classe é adicionado.",
	["FIXED — Accessories are placed correctly on different models."] = "CORRIGIDO — Os acessórios são posicionados corretamente em diferentes modelos.",
	["FIXED — Emotes play their animation again, not just the sound."] = "CORRIGIDO — Os emotes voltam a reproduzir a animação, não apenas o som.",
	["CHANGED — Classes and abilities are better balanced."] = "ALTERADO — Classes e habilidades estão mais equilibradas.",
	["ADDED — Survivors earn coins for marking the killer, landing hits and helping; reward cap is configurable."] = "ADICIONADO — Sobreviventes ganham moedas por marcar o assassino, acertar golpes e ajudar; o limite de recompensa é configurável.",
	["FIXED — Blocks, traps, body carrying and character sizes work more correctly."] = "CORRIGIDO — Bloqueios, armadilhas, transporte de corpos e tamanhos de personagens funcionam corretamente.",
	["ADDED — New ability icons."] = "ADICIONADO — Novos ícones de habilidades.",
	["FIXED — Character menus and task panels no longer overlap."] = "CORRIGIDO — Os menus de personagens e os painéis de tarefas não se sobrepõem mais.",
	["New Survivors"] = "Novos sobreviventes",
	["ADDED — Survivor Luck: luck charges, pistol and speed boost."] = "ADICIONADO — Sobrevivente Luck: cargas de sorte, pistola e aumento de velocidade.",
	["ADDED — Survivor Trapper: tripwires, mines and trap removal."] = "ADICIONADO — Sobrevivente Trapper: armadilhas de fio, minas e remoção de armadilhas.",
	["ADDED — Survivor Night-Guard: taser, cameras and flash."] = "ADICIONADO — Sobrevivente Night-Guard: taser, câmeras e flash.",
	["FIXED — Ability keys no longer switch weapons."] = "CORRIGIDO — As teclas de habilidades não trocam mais de arma.",
	["CHANGED — Ability descriptions show current values."] = "ALTERADO — As descrições das habilidades mostram os valores atuais.",
	["FIXED — Two Angels no longer conflict."] = "CORRIGIDO — Dois Angels não entram mais em conflito.",
	["CHANGED — Charges and traps are displayed more compactly."] = "ALTERADO — Cargas e armadilhas são exibidas de forma mais compacta.",
	["New Emotes and Characters"] = "Novos emotes e personagens",
	["ADDED — New killer: Ignited Bonnie."] = "ADICIONADO — Novo assassino: Ignited Bonnie.",
	["ADDED — Survivor The Angel: block, revive and ritual."] = "ADICIONADO — Sobrevivente The Angel: bloqueio, ressurreição e ritual.",
	["ADDED — New emotes and animations."] = "ADICIONADO — Novos emotes e animações.",
	["CHANGED — Killer ability descriptions are clearer; ability list can be disabled."] = "ALTERADO — As descrições das habilidades dos assassinos estão mais claras; a lista de habilidades pode ser desativada.",
	["FIXED — Withered Bon form switching is more stable."] = "CORRIGIDO — A troca de forma do Withered Bon está mais estável.",
	["ADDED — Interface sounds."] = "ADICIONADO — Sons de interface.",
	["Settings and Interface"] = "Configurações e interface",
	["CHANGED — Stamina recovery and breathing are clearer."] = "ALTERADO — A recuperação de estamina e a respiração estão mais claras.",
	["CHANGED — Tasks appear only during the round and now glow."] = "ALTERADO — As tarefas aparecem apenas durante a rodada e agora brilham.",
	["ADDED — Model selection and character menu work in the lobby."] = "ADICIONADO — A seleção de modelos e o menu de personagens funcionam no lobby.",
	["CHANGED — Interface got a new style and icons."] = "ALTERADO — A interface ganhou um novo estilo e ícones.",
	["FIXED — Radio, killer speed and player list."] = "CORRIGIDO — Rádio, velocidade dos assassinos e lista de jogadores.",
	["ADDED — You can set your own default settings."] = "ADICIONADO — Agora você pode definir suas próprias configurações padrão.",
	["ADDED — Reload pill button for cases where the model loaded wrongly."] = "ADICIONADO — Botão para recarregar o pill nos casos em que o modelo carregou incorretamente.",
	["CHANGED — Pills are larger; voice uses distance, radio uses its own key."] = "ALTERADO — Os pills estão maiores; a voz considera a distância e o rádio usa uma tecla própria.",
	["Tasks and Round Results"] = "Tarefas e resultados da rodada",
	["CHANGED — Tasks got a new look and simpler controls."] = "ALTERADO — As tarefas ganharam um novo visual e controles mais simples.",
	["CHANGED — Tasks are placed around the map and indoors."] = "ALTERADO — As tarefas são distribuídas pelo mapa e em ambientes internos.",
	["ADDED — Win, partial win and loss outcomes with rewards."] = "ADICIONADO — Resultados de vitória, vitória parcial e derrota com recompensas.",
	["ADDED — Round intro and result screens."] = "ADICIONADO — Introdução da rodada e telas de resultados.",
	["CHANGED — Movement is crisper and consistent for everyone."] = "ALTERADO — O movimento está mais ágil e consistente para todos.",
	["FIXED — Killer hits account for connection delay."] = "CORRIGIDO — Os golpes dos assassinos consideram a latência da conexão.",
	["CHANGED — Menus and settings are more compact."] = "ALTERADO — Os menus e as configurações estão mais compactos.",
	["ADDED — Double Trouble and voice features."] = "ADICIONADO — Double Trouble e recursos de voz.",
}) do HS2_PT_INLINE[k] = v end

-- Text used by the HS2 HUD, round screens, menus and notifications.
for key, value in pairs({
	[" · also on:"] = " · também em:",
	["%s revived %s"] = "%s reviveu %s",
	[")  — LMB: mute/unmute, RMB: profile"] = ") — Clique esquerdo: silenciar ou reativar. Clique direito: perfil",
	["+ another killer: "] = "+ outro assassino: ",
	["...not this time"] = "…desta vez, não",
	["A killer hit your tripwire!"] = "Um assassino acionou sua armadilha de fio!",
	["Active"] = "Ativa",
	["Blinded!"] = "Alvo ofuscado!",
	["Block unavailable: no survivors nearby"] = "Bloqueio indisponível. Não há sobreviventes por perto.",
	["Bon's shield absorbed the taser"] = "O escudo de Bon absorveu o choque",
	["Cameras are disabled during LMS"] = "As câmeras ficam desativadas durante o LMS",
	["Can't place a camera here (get closer to a wall/ceiling)"] = "Não dá para instalar a câmera aqui. Aproxime-se de uma parede ou do teto.",
	["changed"] = "alterados",
	["Changed only"] = "Só alterados",
	["Clear search"] = "Limpar busca",
	["Click to bind, Esc cancels, RMB clears"] = "Clique para atribuir. Esc cancela e o clique direito limpa a tecla.",
	["Conflict: "] = "Conflito: ",
	["Couldn't join the emote"] = "Não foi possível participar do gesto",
	["Default: "] = "Padrão: ",
	["Descriptions"] = "Descrições",
	["DOUBLE TROUBLE"] = "AMEAÇA DUPLA",
	["Double Trouble caught everyone"] = "A dupla de assassinos capturou todos",
	["End A set — now place end B"] = "Ponta A colocada. Agora coloque a ponta B.",
	["Find a clear spot near the player"] = "Procure um espaço livre perto do jogador",
	["Found on this tab: "] = "Encontrados nesta aba: ",
	["G/Space close"] = "G ou Espaço para fechar",
	["GMod bind: "] = "Tecla no GMod: ",
	["Goal: find and catch the survivors (%d)"] = "Encontre e capture os sobreviventes (%d)",
	["Hide and stay unseen — survive until the timer ends"] = "Esconda-se e evite ser visto até o tempo acabar",
	["Hit... but no luck"] = "Acertou… mas faltou sorte",
	["Join emote"] = "Participar do gesto",
	["KILLER WINS"] = "O ASSASSINO VENCEU",
	["Killer: "] = "Assassino: ",
	["KILLERS WIN"] = "OS ASSASSINOS VENCERAM",
	["Killers: "] = "Assassinos: ",
	["LMB play · RMB preview"] = "Clique esquerdo — usar · Clique direito — ouvir",
	["LMB to join"] = "Clique esquerdo para participar",
	["LMB to play"] = "Clique esquerdo para usar",
	["Loops until cancelled or timed out"] = "Repete até você cancelar ou o tempo acabar",
	["Missed!"] = "Errou!",
	["Missed..."] = "Errou…",
	["Nobody caught"] = "Você não atingiu ninguém",
	["Nobody made it out"] = "Ninguém escapou",
	["Not everyone made it — rewards are shared"] = "Nem todos sobreviveram. A recompensa foi dividida.",
	["Nothing found on this tab"] = "Nenhum resultado nesta aba",
	["One against all — and still standing"] = "Um contra todos e ainda de pé",
	["PARTIAL VICTORY"] = "VITÓRIA PARCIAL",
	["partner: "] = "parceiro: ",
	["played by: "] = "jogado por: ",
	["Plays once"] = "É reproduzido uma vez",
	["press a key…"] = "pressione uma tecla…",
	["Preview sound"] = "Ouvir o som",
	["reset"] = "restaurar",
	["Reset all"] = "Restaurar tudo",
	["reset to default  ·  hover a setting for a hint"] = "Restaure o valor padrão. Passe o cursor sobre o ajuste para ver a descrição.",
	["Reset to default: "] = "Restaurar valor padrão: ",
	["RMB to stop"] = "Clique direito para parar",
	["s"] = "s",
	["Screen "] = "Tela ",
	["Search all tabs: name, description or convar"] = "Buscar em todas as abas por nome, descrição ou convar",
	["Settings are still loading. Retry after initialization."] = "Os ajustes ainda estão carregando. Tente de novo depois do carregamento.",
	["Show only settings that differ from the default (on all tabs)"] = "Mostra apenas os ajustes que diferem do padrão em todas as abas",
	["Show the description right under each setting (otherwise only on hover)"] = "Mostra a descrição abaixo de cada ajuste. Se desativado, ela aparece ao passar o cursor.",
	["Stand still to start a paired emote"] = "Fique parado para iniciar um gesto em dupla",
	["Stop preview"] = "Parar a prévia",
	["Sure? Click again"] = "Tem certeza? Clique novamente",
	["SURVIVE"] = "SOBREVIVA",
	["Survived: "] = "Sobreviveram: ",
	["SURVIVORS WIN"] = "OS SOBREVIVENTES VENCERAM",
	["Survivors: %d     ·     space / LMB — skip"] = "Sobreviventes: %d     ·     Espaço ou clique esquerdo para pular",
	["Taser not charged yet"] = "O taser ainda não carregou",
	["THE LAST ONE FELL"] = "O ÚLTIMO CAIU",
	["THE LAST ONE SURVIVED!"] = "O ÚLTIMO SOBREVIVEU!",
	["The number on the right — how many settings on the tab differ from defaults; while searching — how many were found."] = "O número à direita indica quantos ajustes diferem do padrão ou, durante uma busca, quantos foram encontrados.",
	["The ritual is bringing you back"] = "O ritual está trazendo você de volta",
	["The target blocked the stun"] = "O alvo bloqueou o atordoamento",
	["THERE ARE TWO OF YOU — DOUBLE TROUBLE"] = "VOCÊS SÃO DOIS — AMEAÇA DUPLA",
	["Time ran out — the survivors held on"] = "O tempo acabou e os sobreviventes resistiram",
	["Traps revealed"] = "Armadilhas reveladas",
	["Tripwire! You are slowed"] = "Armadilha de fio! Você ficou mais lento.",
	["Waiting for a partner"] = "Aguardando um parceiro",
	["WH"] = "VISÃO",
	["Winners: "] = "Venceram: ",
	["YOU ARE A SURVIVOR"] = "VOCÊ É SOBREVIVENTE",
	["YOU ARE AFK"] = "VOCÊ ESTÁ AFK",
	["You are spectating and won't take part in rounds. To return: type !afk or Esc → \"Back from AFK\""] = "Você está como espectador e não participa das rodadas. Para voltar, digite !afk ou pressione Esc e selecione «Voltar do AFK».",
	["YOU ARE THE KILLER"] = "VOCÊ É O ASSASSINO",
	["Your mine went off!"] = "Sua mina explodiu!",
	["Your partner looks at you and selects Join emote in their wheel."] = "Seu parceiro deve olhar para você e escolher «Participar do gesto» na roda.",
}) do HS2_PT_INLINE[key] = value end

if HS2_PT_Reindex then HS2_PT_Reindex() end

-- Preenche HS2_LANG.pt por chave a partir do inline EN->PT, para HS2_T também mostrar PT
for k, v in pairs(HS2_LANG.en or {}) do
	if not HS2_LANG.pt[k] then
		local t = HS2_PT_INLINE[v] or PT_INDEX[Norm(v)]
		if t then HS2_LANG.pt[k] = t end
	end
end

print("[HS2] hs2_lang_pt.lua carregado")