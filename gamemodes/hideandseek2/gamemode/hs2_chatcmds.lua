--[[ HS2 r11: админ-команды в чате через «!» (только админы, конвар hs2_chat_cmds)
     + панель-подсказка справа от чата (встроенный Custom Chat)
     r12: чат и подсказка в стиле режима — полупрозрачное «стекло» с блюром, рваные края, синяя тень ]]

HS2_CHAT_CMDS = {
	{ cmd = "respawn", args = { "<ник>", "<name>", "<nome>" }, desc = "возродить игрока", en = "revive a player", pt = "revivir um jogador", alias = { "revive", "рес" } },
	{ cmd = "respawnall", args = "", desc = "возродить всех мёртвых", en = "revive all dead", pt = "revivir todos os mortos", alias = { "reviveall" } },
	{ cmd = "start", args = "", desc = "начать раунд", en = "start the round", pt = "iniciar a rodada" },
	{ cmd = "stop", args = "", desc = "остановить раунд", en = "stop the round", pt = "parar a rodada" },
	{ cmd = "killer", args = { "[ник]", "[name]", "[nome]" }, desc = "киллер (сейчас или в след. раунде); без ника — сброс", en = "killer (now or next round); no name — clear", pt = "assassino (agora ou próxima rodada); sem nome — limpar" },
	{ cmd = "goto", args = { "<ник>", "<name>", "<nome>" }, desc = "телепорт к игроку", en = "teleport to a player", pt = "teleportar para um jogador", alias = { "tp" } },
	{ cmd = "bring", args = { "<ник>", "<name>", "<nome>" }, desc = "притянуть игрока к себе", en = "bring a player to you", pt = "trazer um jogador para você" },
	{ cmd = "slay", args = { "<ник>", "<name>", "<nome>" }, desc = "убить игрока", en = "slay a player", pt = "matar um jogador" },
	{ cmd = "freeze", args = { "<ник>", "<name>", "<nome>" }, desc = "заморозить игрока (физган)", en = "freeze a player (physgun)", pt = "congelar um jogador (physgun)", alias = { "frez", "заморозить" } },
	{ cmd = "unfreeze", args = { "<ник>", "<name>", "<nome>" }, desc = "разморозить игрока", en = "unfreeze a player", pt = "descongelar um jogador", alias = { "unfrez", "разморозить" } },
	{ cmd = "candy", args = { "[ник] [+/-кол-во]", "[name] [+/-amount]", "[nome] [+/-quantidade]" }, desc = "выдать/забрать конфеты (без числа — проверить)", en = "give/take candy (no number — check)", pt = "dar/tirar doce (sem número — verificar)" },
	{ cmd = "event", args = { "[on|off|id]", "[on|off|id]", "[on|off|id]" }, desc = "включить/выключить ивент или показать активный", en = "toggle event or show active", pt = "ativar/desativar evento ou mostrar ativo" },
	{ cmd = "help", args = "", desc = "список команд", en = "list commands", pt = "lista de comandos", alias = { "помощь" } },
}

-- переведённая строка аргументов (args = {ru, en, pt} или "")
local function ArgsStr(c, ply)
	if not c.args or c.args == "" then return "" end
	if istable(c.args) then
		return HS2_TR(ply, c.args[1], c.args[2], c.args[3])
	end
	return tostring(c.args)
end

local function Lookup(word)
	word = string.lower(word or "")
	for _, c in ipairs(HS2_CHAT_CMDS) do
		if c.cmd == word then return c end
		for _, a in ipairs(c.alias or {}) do if a == word then return c end end
	end
end

local function Enabled()
	local cv = GetConVar("hs2_chat_cmds")
	return not cv or cv:GetBool()
end

if SERVER then
	local function Say(ply, text)
		if IsValid(ply) then ply:ChatPrint("[HS2] " .. text) else print("[HS2] " .. text) end
	end

	local function Target(ply, name)
		local t = HS2.FindPlayer and HS2.FindPlayer(name or "")
		if not IsValid(t) then Say(ply, HS2_TR(ply, "Игрок не найден: ", "Player not found: ", "Jogador não encontrado: ") .. tostring(name)) end
		return t
	end

	local RUN = {}

	RUN.respawn = function(ply, rest)
		if rest == "" then Say(ply, HS2_TR(ply, "Укажи ник: !respawn <ник>", "Name needed: !respawn <name>", "Nome necessário: !respawn <nome>")) return end
		HS2.RevivePlayer(ply, rest)
	end

	RUN.respawnall = function(ply)
		local n = 0
		for _, p in ipairs(player.GetAll()) do
			if not p:Alive() or p:GetObserverMode() ~= OBS_MODE_NONE or p.HS2_Dead then
				HS2.ReviveTarget(ply, p, true)
				n = n + 1
			end
		end
		Say(ply, HS2_TR(ply, "Возрождено: ", "Revived: ", "Revivido: ") .. n)
	end

	RUN.start = function() HS2.StartRound() end
	RUN.stop = function() HS2.StopRound() end
	RUN.killer = function(ply, rest) HS2.ForceKiller(ply, rest) end

	RUN["goto"] = function(ply, rest)
		local t = Target(ply, rest)
		if not IsValid(t) or not IsValid(ply) then return end
		ply:SetPos(t:GetPos() - t:GetForward() * 48 + Vector(0, 0, 4))
		Say(ply, HS2_TR(ply, "Телепорт к ", "Teleported to ", "Teleportado para ") .. t:Nick())
	end

	RUN.bring = function(ply, rest)
		local t = Target(ply, rest)
		if not IsValid(t) or not IsValid(ply) then return end
		t:SetPos(ply:GetPos() + ply:GetForward() * 48 + Vector(0, 0, 4))
		Say(ply, t:Nick() .. HS2_TR(ply, " притянут", " brought", " trazido"))
	end

	RUN.slay = function(ply, rest)
		local t = Target(ply, rest)
		if not IsValid(t) then return end
		if t:Alive() then
			t.HS2_AllowKill = true -- единственный обход запрета убийства киллера в DT
			t:Kill()
			t.HS2_AllowKill = nil
		end
		Say(ply, t:Nick() .. HS2_TR(ply, " убит", " slain", " morto"))
	end

	RUN.freeze = function(ply, rest)
		if rest == "" then Say(ply, HS2_TR(ply, "Укажи ник: !freeze <ник>", "Name needed: !freeze <name>", "Nome necessário: !freeze <nome>")) return end
		local t = Target(ply, rest)
		if not IsValid(t) then return end
		if HS2.FreezePlayer then HS2.FreezePlayer(t, true) end
		Say(ply, t:Nick() .. HS2_TR(ply, " заморожен", " frozen", " congelado"))
	end

	RUN.unfreeze = function(ply, rest)
		if rest == "" then Say(ply, HS2_TR(ply, "Укажи ник: !unfreeze <ник>", "Name needed: !unfreeze <name>", "Nome necessário: !unfreeze <nome>")) return end
		local t = Target(ply, rest)
		if not IsValid(t) then return end
		if HS2.FreezePlayer then HS2.FreezePlayer(t, false) end
		Say(ply, t:Nick() .. HS2_TR(ply, " разморожен", " unfrozen", " descongelado"))
	end

	RUN.candy = function(ply, rest)
		local name, amt = string.match(rest or "", "^(%S+)%s*([%+%-]?%d+)$")
		if not name then
			if rest == "" then
				-- показать баланс админа
				local p = HS2.GetProfile(ply)
				Say(ply, HS2_TR(ply, "Конфет у вас: ", "Your candy: ", "Seus doces: ") .. (p.candy or 0))
			else
				-- посмотреть баланс игрока
				local t = Target(ply, rest)
				if not IsValid(t) then return end
				local p = HS2.GetProfile(t)
				Say(ply, t:Nick() .. ": " .. (p.candy or 0) .. HS2_TR(ply, " конфет", " candy", " doces"))
			end
			return
		end
		local t = Target(ply, name)
		if not IsValid(t) then return end
		local total = HS2.AddCandy(t, tonumber(amt) or 0)
		Say(ply, t:Nick() .. " → " .. (total or 0) .. HS2_TR(ply, " конфет", " candy", " doces"))
	end

	RUN.event = function(ply, rest)
		rest = string.lower(string.Trim(rest or ""))
		local cv = GetConVar("hs2_halloween")
		if rest == "on" or rest == "1" then
			if cv then cv:SetBool(true) end
			Say(ply, HS2_TR(ply, "Ивент «Тыквенная ночь» включён", "Pumpkin Night event enabled", "Evento Noite das Abóboras ativado"))
		elseif rest == "off" or rest == "0" then
			if cv then cv:SetBool(false) end
			Say(ply, HS2_TR(ply, "Ивент «Тыквенная ночь» выключен", "Pumpkin Night event disabled", "Evento Noite das Abóboras desativado"))
		else
			local on = HS2_HalloweenOn and HS2_HalloweenOn()
			Say(ply, HS2_TR(ply, "Активный ивент: ", "Active event: ", "Evento ativo: ") .. (on
				and HS2_TR(ply, "Тыквенная ночь", "Pumpkin Night", "Noite das Abóboras")
				or HS2_TR(ply, "нет", "none", "nenhum")))
		end
	end

	RUN.help = function(ply)
		for _, c in ipairs(HS2_CHAT_CMDS) do
			local a = ArgsStr(c, ply)
			Say(ply, "!" .. c.cmd .. (a ~= "" and (" " .. a) or "") .. " — " .. HS2_TR(ply, c.desc, c.en or c.desc, c.pt or c.en or c.desc))
		end
	end

	hook.Add("PlayerSay", "HS2_ChatCmds", function(ply, text)
		if not Enabled() or string.sub(text, 1, 1) ~= "!" then return end
		local word, rest = string.match(string.sub(text, 2), "^(%S+)%s*(.-)%s*$")
		local c = Lookup(word)
		if not c then return end
		if not ply:IsAdmin() then Say(ply, HS2_TR(ply, "Команда только для админов", "Admins only", "Apenas admins")) return "" end
		local ok, err = pcall(RUN[c.cmd], ply, rest or "")
		if not ok then ErrorNoHalt("[HS2] !" .. c.cmd .. ": " .. tostring(err) .. "\n") end
		return ""
	end)
end

if CLIENT then
	local BLUR = Material("pp/blurscreen")

	-- «стекло»: синяя тень, чернильный обод, блюр только внутри рваного контура (stencil),
	-- сверху полупрозрачная тёмно-синяя заливка. sx, sy — экранный сдвиг (для Paint панели)
	function HS2_GlassPlate(x, y, w, h, alpha, seed, blur, sx, sy, fill)
		alpha = (alpha or 255) / 255
		seed = seed or 1
		sx, sy = sx or 0, sy or 0
		fill = fill or Color(20, 13, 33, 150)
		draw.NoTexture()
		surface.SetDrawColor(40, 90, 210, 150 * alpha)
		surface.DrawPoly(HS2_HandPoly(x + 5, y + 5, w, h, seed, 3))
		surface.SetDrawColor(5, 1, 7, 215 * alpha)
		surface.DrawPoly(HS2_HandPoly(x - 2, y - 2, w + 4, h + 4, seed + 77, 3))
		local poly = HS2_HandPoly(x, y, w, h, seed, 2)

		render.ClearStencil()
		render.SetStencilEnable(true)
		render.SetStencilWriteMask(255)
		render.SetStencilTestMask(255)
		render.SetStencilReferenceValue(1)
		render.SetStencilCompareFunction(STENCIL_ALWAYS)
		render.SetStencilPassOperation(STENCIL_REPLACE)
		render.SetStencilFailOperation(STENCIL_KEEP)
		render.SetStencilZFailOperation(STENCIL_KEEP)
		surface.SetDrawColor(0, 0, 0, 1)
		surface.DrawPoly(poly)
		render.SetStencilCompareFunction(STENCIL_EQUAL)
		render.SetStencilPassOperation(STENCIL_KEEP)

		blur = blur or 4
		if blur > 0 then
			surface.SetMaterial(BLUR)
			surface.SetDrawColor(255, 255, 255, 255 * alpha)
			for i = 1, 3 do
				BLUR:SetFloat("$blur", blur * i / 3)
				BLUR:Recompute()
				render.UpdateScreenEffectTexture()
				surface.DrawTexturedRect(-sx, -sy, ScrW(), ScrH())
			end
		end
		draw.NoTexture()
		surface.SetDrawColor(fill.r, fill.g, fill.b, (fill.a or 150) * alpha)
		surface.DrawPoly(poly)
		render.SetStencilEnable(false)
	end

	-- встроенный Custom Chat: тема по умолчанию = стиль режима, рамка-«стекло», поле ввода с рваным краем.
	-- Работает поверх и встроенной копии, и аддона из Workshop (ничего в самом аддоне не правим)
	local CHAT_THEME = {
		description = "Hide and Seek 2: полупрозрачный, с блюром",
		font = (HS2_FONT_CFG and HS2_FONT_CFG.family) or "HS2 Pangolin", font_shadow = true, animate = true, avatars = true,
		blur = 4, corner_radius = 0, padding = 10,
		bg_r = 20, bg_g = 13, bg_b = 33, bg_a = 130,
		input_r = 236, input_g = 226, input_b = 204, input_a = 255,
		input_bg_r = 14, input_bg_g = 12, input_bg_b = 18, input_bg_a = 150,
		scroll_bar_r = 40, scroll_bar_g = 90, scroll_bar_b = 210, scroll_bar_a = 200,
		scroll_bg_r = 29, scroll_bg_g = 25, scroll_bg_b = 53, scroll_bg_a = 160,
		highlight_r = 40, highlight_g = 90, highlight_b = 210, highlight_a = 255,
	}
	local chatPatched = false

	local function StyleChat()
		if not CustomChat or not CustomChat.Theme then return end
		if not chatPatched then
			local PANEL = vgui.GetControlTable("CustomChat_Frame")
			if not PANEL then return end
			chatPatched = true
			local def = CustomChat.Theme.GetDefaultTheme
			CustomChat.Theme.GetDefaultTheme = function()
				local t = def()
				for k, v in pairs(CHAT_THEME) do t[k] = v end
				return t
			end
			PANEL.Paint = function(s, w, h)
				if not s.isChatOpen then return end
				local sx, sy = s:LocalToScreen(0, 0)
				HS2_GlassPlate(3, 3, w - 10, h - 10, 255, 1301, s.backgroundBlur or 4, sx, sy, s.backgroundColor)
			end
			local fam = (HS2_FONT_CFG and HS2_FONT_CFG.family) or "HS2 Pangolin"
			surface.CreateFont("CustomChatEntry", { font = fam, extended = true, size = math.max(16, math.floor(ScrH() * 0.022)), weight = 600 })
			HS2_ChatFontMade = true
		end

		local f = CustomChat.frame
		if not IsValid(f) then return end

		-- r43: флаги ставим ТОЛЬКО после удачной попытки. Раньше hs2Styled = true
		-- выставлялся до вставки @font-face: если HTML-документ ещё не был готов,
		-- шрифт не появлялся до перезахода (в игре — «со второго раунда»).
		if not f.hs2FontInjected and IsValid(f.history) and f.history.QueueJavascript then
			local ff = "@font-face{font-family:'HS2 Pangolin';src:url('asset://garrysmod/resource/fonts/HS2Pangolin-Regular.ttf')}"
			f.history:QueueJavascript("var hs2ff=document.createElement('style');hs2ff.textContent=\"" .. ff .. "\";document.head.appendChild(hs2ff);")
			f.hs2FontInjected = true
		end

		local cfg = CustomChat.Config
		if not f.hs2ThemeApplied and (not cfg or (cfg.themeId or "default") == "default") then
			f:LoadThemeData(CustomChat.Theme.GetDefaultTheme())
			f.hs2ThemeApplied = true
		end
		if IsValid(f.entryDock) then
			f.entryDock.Paint = function(s, w, h)
				local c = s._backgroundColor or Color(14, 12, 18, 150)
				draw.NoTexture()
				surface.SetDrawColor(5, 1, 7, 200)
				surface.DrawPoly(HS2_HandPoly(0, 0, w, h, 1311, 2))
				surface.SetDrawColor(c.r, c.g, c.b, math.max(c.a or 150, 120))
				surface.DrawPoly(HS2_HandPoly(2, 2, w - 4, h - 4, 1312, 2))
				if not s._calculatedFontHeight then
					surface.SetFont("CustomChatEntry")
					local _, textH = surface.GetTextSize("A")
					s._calculatedFontHeight = textH
				end
			end
		end
	end

	hook.Add("InitPostEntity", "HS2_ChatStyle", StyleChat)
	hook.Add("StartChat", "HS2_ChatStyle", function() StyleChat() end)
	-- окно чата создаётся лениво и пересоздаётся при смене разрешения -> подхватываем новое
	timer.Create("HS2_ChatStyle", 2, 0, StyleChat)

	-- старт раунда: окно чата могло пересоздаться (ClearEverything), поэтому
	-- переинициализируем шрифт и повторяем вставку в новый HTML-документ
	hook.Add("HS2_ClientRoundStart", "HS2_ChatStyleReset", function()
		HS2_ChatFontMade = nil
		local f = CustomChat and CustomChat.frame
		if IsValid(f) then
			f.hs2FontInjected = nil
			f.hs2ThemeApplied = nil
		end
		StyleChat()
	end)

	local typed, open = "", false

	hook.Add("StartChat", "HS2_ChatHints", function() open = true typed = "" end)
	hook.Add("FinishChat", "HS2_ChatHints", function() open = false typed = "" end)
	hook.Add("ChatTextChanged", "HS2_ChatHints", function(t) typed = t or "" end)

	-- Tab дописывает первую подходящую команду
	hook.Add("OnChatTab", "HS2_ChatHints", function(t)
		if string.sub(t or "", 1, 1) ~= "!" or string.find(t, " ", 1, true) then return end
		local w = string.lower(string.sub(t, 2))
		for _, c in ipairs(HS2_CHAT_CMDS) do
			if string.sub(c.cmd, 1, #w) == w then return "!" .. c.cmd .. " " end
		end
	end)

	hook.Add("HUDPaint", "HS2_ChatHints", function()
		if not open or string.sub(typed, 1, 1) ~= "!" or not Enabled() then return end
		local lp = LocalPlayer()
		if not IsValid(lp) or not lp:IsAdmin() then return end

		local w0 = string.lower(string.match(string.sub(typed, 2), "^(%S*)") or "")
		local rows = {}
		for _, c in ipairs(HS2_CHAT_CMDS) do
			local hit = string.sub(c.cmd, 1, #w0) == w0
			for _, a in ipairs(c.alias or {}) do if string.sub(a, 1, #w0) == w0 then hit = true end end
			if hit then rows[#rows + 1] = c end
		end
		if #rows == 0 then return end

		local font = HS2_UI and HS2_UI.fontSmall or "DermaDefault"
		surface.SetFont(font)
		local _, lh = surface.GetTextSize("Ag")
		lh = lh + 4
		local maxw = 0
		for _, c in ipairs(rows) do
			local a = surface.GetTextSize("!" .. c.cmd .. " " .. ArgsStr(c))
			local b = surface.GetTextSize(HS2_TR(c.desc, c.en, c.pt))
			maxw = math.max(maxw, a + 16 + b)
		end

		local cx, cy = chat.GetChatBoxPos()
		local cw = chat.GetChatBoxSize()
		local w, h = maxw + 32, #rows * lh + 44
		local x = math.min(cx + cw + 14, ScrW() - w - 10)
		local y = cy

		HS2_GlassPlate(x, y, w, h, 255, 88, 4)
		local paper, dim = Color(236, 226, 204), Color(170, 160, 190)
		draw.SimpleTextOutlined(HS2_TR("Команды админа  ·  Tab — дописать", "Admin commands  ·  Tab — complete", "Comandos de admin  ·  Tab — completar"), font, x + 14, y + 8, Color(240, 200, 70), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, Color(5, 1, 7, 200))
		surface.SetDrawColor(40, 90, 210, 200)
		surface.DrawRect(x + 14, y + 10 + lh, w - 28, 2)
		for i, c in ipairs(rows) do
			local ty = y + 14 + i * lh
			local a = ArgsStr(c)
			local head = "!" .. c.cmd .. (a ~= "" and (" " .. a) or "")
			local hw = surface.GetTextSize(head)
			draw.SimpleTextOutlined(head, font, x + 14, ty, paper, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, Color(5, 1, 7, 180))
			draw.SimpleText(HS2_TR(c.desc, c.en, c.pt), font, x + 30 + hw, ty, dim)
		end
	end)
end
