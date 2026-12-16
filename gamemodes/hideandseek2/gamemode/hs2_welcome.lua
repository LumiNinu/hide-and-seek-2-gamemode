--[[ HS2 ЭКРАН ПРИ ВХОДЕ В ИГРУ (титульный экран вместо стандартного вида GMod).
     Показывается один раз при входе в лобби: силуэт киллера, музыка, кнопки, советы.
     Всё оформление и тексты — в hs2_welcome_config.lua (правится без программиста).
     Выключить у себя: O-меню → настройки → «Экран при входе» (hs2_cl_welcome).
     Открыть вручную: консоль hs2_welcome. Закрыть: Esc / «Играть» / начало раунда. ]]

if SERVER then return end

local CFG = HS2_WELCOME_CFG or {}
local function C(t, def) return istable(t) and Color(t[1] or def.r, t[2] or def.g, t[3] or def.b) or def end
local BG = C(CFG.bg, Color(16, 12, 26))
local AC = C(CFG.accent, Color(240, 200, 70))
local AC2 = C(CFG.accent2, Color(110, 70, 190))
local PAPER = C(CFG.paper, Color(236, 226, 204))
local INK = Color(14, 12, 18)
local SHADOW = Color(40, 90, 210)

local cv = CreateClientConVar("hs2_cl_welcome", "1", true, false, "HS2: show the welcome title screen on join")

local W = { open = false, closing = false, t0 = 0, tipIdx = 1, tipT = 0, confirm = false }
HS2_Welcome = W

local function L(t) if not istable(t) then return tostring(t or "") end return HS2_TR(t.ru or t.en or "", t.en or t.ru or "", t.pt, t.es) end
local function Ease(x) x = math.Clamp(x, 0, 1) return 1 - (1 - x) ^ 3 end
local function Alpha()
	local t = (RealTime() - W.t0) / 0.35
	return W.closing and (1 - Ease(t)) or Ease(t)
end

local function Fonts()
	local fam = (HS2_FONT_CFG and HS2_FONT_CFG.family) or "HS2 Pangolin"
	local sh = ScrH()
	surface.CreateFont("HS2_WC_Title", { font = fam, size = math.Clamp(math.floor(sh * 0.082), 38, 118), weight = 800, extended = true })
	surface.CreateFont("HS2_WC_Tag", { font = fam, size = math.Clamp(math.floor(sh * 0.028), 16, 38), weight = 700, extended = true })
	surface.CreateFont("HS2_WC_Btn", { font = fam, size = math.Clamp(math.floor(sh * 0.025), 15, 32), weight = 700, extended = true })
	surface.CreateFont("HS2_WC_Small", { font = fam, size = math.Clamp(math.floor(sh * 0.019), 12, 25), weight = 700, extended = true })
	surface.CreateFont("HS2_WC_Ghost", { font = fam, size = math.Clamp(math.floor(sh * 0.27), 100, 340), weight = 900, extended = true })
end
Fonts()

local function Typed(text, t0, t)
	local n = math.floor(math.max(0, t - t0) * 26)
	if n <= 0 then return nil end
	local len = utf8.len(text) or #text
	if n >= len then return text end
	return string.sub(text, 1, (utf8.offset(text, n + 1) or (#text + 1)) - 1)
end

local function Vignette(w, h, a)
	for i = 0, 7 do
		local k = (8 - i) / 8
		local bw, bh = w * 0.025 * (i + 1), h * 0.03 * (i + 1)
		surface.SetDrawColor(0, 0, 0, 30 * k * a)
		surface.DrawRect(0, 0, bw, h)
		surface.DrawRect(w - bw, 0, bw, h)
		surface.DrawRect(0, 0, w, bh)
		surface.DrawRect(0, h - bh, w, bh)
	end
end

-- габариты модели по хитбоксам (как в заставке раунда) — чтобы любой киллер был одного роста
local function ModelBox(ent)
	if ent.InvalidateBoneCache then ent:InvalidateBoneCache() end
	ent:SetupBones()
	local mn, mx = Vector(math.huge, math.huge, math.huge), Vector(-math.huge, -math.huge, -math.huge)
	local n = 0
	local function Add(p)
		n = n + 1
		mn.x, mn.y, mn.z = math.min(mn.x, p.x), math.min(mn.y, p.y), math.min(mn.z, p.z)
		mx.x, mx.y, mx.z = math.max(mx.x, p.x), math.max(mx.y, p.y), math.max(mx.z, p.z)
	end
	local set = (ent.GetHitboxSet and ent:GetHitboxSet()) or 0
	local cnt = (ent.GetHitBoxCount and ent:GetHitBoxCount(set)) or 0
	for i = 0, cnt - 1 do
		local bone = ent:GetHitBoxBone(i, set)
		local bmn, bmx = ent:GetHitBoxBounds(i, set)
		local m = bone and ent:GetBoneMatrix(bone)
		if m and bmn and bmx then
			local pos, ang = m:GetTranslation(), m:GetAngles()
			for c = 0, 7 do
				Add(LocalToWorld(Vector(c % 2 == 0 and bmn.x or bmx.x, math.floor(c / 2) % 2 == 0 and bmn.y or bmx.y, c < 4 and bmn.z or bmx.z), ang * 0, pos, ang))
			end
		end
	end
	if n < 8 then
		for b = 0, (ent:GetBoneCount() or 0) - 1 do
			local m = ent:GetBoneMatrix(b)
			if m then Add(m:GetTranslation()) end
		end
	end
	if mx.z - mn.z < 4 then return ent:GetRenderBounds() end
	return mn, mx
end

local function MakeModel()
	local mdl = CFG.model
	if not isstring(mdl) or mdl == "" or not util.IsValidModel(mdl) then return nil end
	local side = CFG.modelSide == -1 and -1 or 1
	local mp = vgui.Create("DModelPanel")
	mp:SetPaintedManually(true)
	mp:SetMouseInputEnabled(false)
	mp:SetSize(math.floor(ScrW() * 0.5), ScrH())
	mp:SetPos(side > 0 and ScrW() - mp:GetWide() or 0, 0)
	mp:SetModel(mdl)
	local ent = mp.Entity
	if IsValid(ent) then
		ent:SetModelScale(1, 0)
		if HS2_PreviewIdle then HS2_PreviewIdle(ent) end
		local mn, mx = ModelBox(ent)
		local fit = math.max(mx.z - mn.z, (mx.y - mn.y) * 0.85, (mx.x - mn.x) * 0.5, 12)
		local sc = math.Clamp(160 / fit, 0.02, 60)
		ent:SetModelScale(sc, 0)
		ent:SetupBones()
		mp.hs2Ctr = ((mn + mx) * 0.5 + Vector(0, 0, (mx.z - mn.z) * 0.12)) * sc
		mp:SetAmbientLight(Color(AC.r * 0.12, AC.g * 0.12, AC.b * 0.12))
		mp:SetDirectionalLight(BOX_FRONT, Color(70, 78, 96))
		mp:SetDirectionalLight(BOX_TOP, AC)
		mp:SetDirectionalLight(side > 0 and BOX_LEFT or BOX_RIGHT, Color(math.min(255, AC.r * 1.3), math.min(255, AC.g * 1.3), math.min(255, AC.b * 1.3)))
		mp:SetDirectionalLight(BOX_BACK, AC2)
	end
	mp:SetFOV(30)
	mp.LayoutEntity = function(s, e)
		local t = RealTime() - W.t0
		local ctr = s.hs2Ctr or Vector(0, 0, 40)
		s:SetLookAt(ctr)
		s:SetCamPos(ctr + Vector(160 * (2.1 - 0.35 * Ease(t / 3)), 40 * -side, 8 + math.sin(t * 0.5) * 3))
		e:SetAngles(Angle(0, 8 * side + math.sin(t * 0.3) * 2, 0))
		s:RunAnimation()
	end
	mp.PreDrawModel = function()
		local k = 0.3 + 0.1 * Ease((RealTime() - W.t0) / 1.2)
		render.SetColorModulation(k + AC.r / 255 * 0.1, k + AC.g / 255 * 0.1, k + AC.b / 255 * 0.1)
	end
	mp.PostDrawModel = function() render.SetColorModulation(1, 1, 1) end
	return mp
end

local function StopMusic(fade)
	local ch = W.ch
	W.ch = nil
	if not IsValid(ch) then return end
	if fade then
		local v0 = ch:GetVolume()
		local t0 = RealTime()
		timer.Create("HS2_WelcomeFade", 0.03, 20, function()
			if not IsValid(ch) then timer.Remove("HS2_WelcomeFade") return end
			local k = (RealTime() - t0) / 0.6
			if k >= 1 then ch:Stop() timer.Remove("HS2_WelcomeFade") return end
			ch:SetVolume(v0 * (1 - k))
		end)
	else
		ch:Stop()
	end
end

-- музыка приветствия живёт только пока открыт сам экран: закрыли экран, начался раунд,
-- или панель исчезла — звук гаснет. В лобби/раунде/наблюдателях она не остаётся.
hook.Add("Think", "HS2_WelcomeMusicGate", function()
	if not IsValid(W.ch) then return end
	if not W.open or not IsValid(W.frame) then StopMusic(true) return end
	if GetGlobalInt("HS2_State", 0) == 1 then StopMusic(true) end
end)

local function Close(instant)
	if not W.open then return end
	StopMusic(not instant)
	if instant or not IsValid(W.frame) then
		if IsValid(W.frame) then W.frame:Remove() end
		if IsValid(W.mp) then W.mp:Remove() end
		W.open, W.closing, W.frame, W.mp = false, false, nil, nil
		return
	end
	W.closing = true
	W.t0 = RealTime()
	if IsValid(W.frame) then W.frame:SetMouseInputEnabled(false) end
	timer.Create("HS2_WelcomeClose", 0.35, 1, function() Close(true) end)
end
W.Close = Close

local function DoAction(id)
	if id == "play" then Close() return end
	if id == "players" then
		if W.ShowPlayers then W.ShowPlayers(true) end
		return
	end
	Close(true)
	if id == "afk" then
		RunConsoleCommand("hs2_afk")
		return
	elseif id == "menu" then
		if HS2_OpenMenu then HS2_OpenMenu() end
		return
	elseif id == "gmodmenu" then
		-- стандартное меню GMod (то же, что открывается из движка)
		gui.ActivateGameUI()
		RunConsoleCommand("gamemenucommand", "OpenGameMenu")
		return
	end
	if id == "chars" and HS2_OpenCharMenu then HS2_OpenCharMenu("killer")
	elseif id == "shop" and HS2_OpenCharMenu then HS2_OpenCharMenu("shop")
	elseif id == "emotes" and HS2_OpenCharMenu then HS2_OpenCharMenu("emote")
	elseif id == "settings" and HS2_OpenMenu then HS2_OpenMenu("settings")
	elseif id == "news" and HS2_OpenChangelog then HS2_OpenChangelog() end
end

local function Open(withMusic)
	if W.open or not CFG.enabled then return end
	-- музыка играет всегда, пока открыт этот экран (главное меню GMod теперь без музыки)
	W.music = true
	W.open, W.closing, W.confirm = true, false, false
	W.view = "menu"
	if not W.music then StopMusic(true) end
	W.t0 = RealTime()
	W.tipIdx, W.tipT = 1, RealTime()

	local f = vgui.Create("EditablePanel")
	f:SetSize(ScrW(), ScrH())
	f:SetPos(0, 0)
	f:MakePopup()
	f:SetKeyboardInputEnabled(true)
	W.frame = f
	W.buttons = {}

	-- клавиатура: Enter/Space — играть, Esc — закрыть, 1..6 — кнопки по порядку
	f.OnKeyCodePressed = function(s, key)
		if key == KEY_ENTER or key == KEY_SPACE then
			if HS2_PlayUISound then HS2_PlayUISound("click") end
			DoAction("play")
			return
		end
		if key == KEY_ESCAPE then
			Close()
			return
		end
		for n = 1, 9 do
			local k = KEY_1 + (n - 1)
			if key == k then
				local btn = W.buttons[n]
				if IsValid(btn) and btn.DoClick then
					if HS2_PlayUISound then HS2_PlayUISound("click") end
					btn:DoClick()
				end
				return
			end
		end
	end
	if HS2_UIFrameSounds then HS2_UIFrameSounds(f) end

	f.Paint = function(s, w, h)
		local a = Alpha()
		local t = RealTime() - W.t0
		local side = CFG.modelSide == -1 and -1 or 1
		draw.NoTexture()
		surface.SetDrawColor(BG.r, BG.g, BG.b, 255 * a)
		surface.DrawRect(0, 0, w, h)

		-- огромное призрачное имя медленно едет на фоне
		surface.SetFont("HS2_WC_Ghost")
		local gt = HS2_Upper and HS2_Upper(CFG.title or "HIDE AND SEEK 2") or (CFG.title or "HIDE AND SEEK 2")
		local gw = surface.GetTextSize(gt)
		local gx = (side > 0 and w * 0.92 - t * 18 or w * 0.08 + t * 18) - gw / 2
		draw.SimpleText(gt, "HS2_WC_Ghost", gx, h * 0.5, Color(AC.r, AC.g, AC.b, 13 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		-- рваные полосы-разрезы
		for i = 1, 3 do
			local yy = h * (i == 1 and 0.24 or i == 2 and 0.66 or 0.14)
			local hh = h * (i == 1 and 0.14 or i == 2 and 0.045 or 0.02)
			local off = (1 - Ease((t - 0.12 * i) / 0.5)) * w * 1.1
			local c = i == 3 and AC or AC2
			surface.SetDrawColor(c.r * 0.5, c.g * 0.5, c.b * 0.5, (i == 1 and 110 or 85) * a)
			surface.DrawPoly(HS2_HandPoly(side > 0 and -off or off, yy, w, hh, 700 + i, 6))
		end

		-- свечение за силуэтом
		local mcx = side > 0 and w * 0.74 or w * 0.26
		for i = 1, 6 do
			surface.SetDrawColor(AC.r, AC.g, AC.b, 8 * a)
			local pts = {}
			for j = 0, 31 do
				local ang = j / 32 * math.pi * 2
				pts[#pts + 1] = { x = mcx + math.cos(ang) * h * (0.07 + i * 0.035), y = h * 0.5 + math.sin(ang) * h * (0.12 + i * 0.055) }
			end
			surface.DrawPoly(pts)
		end

		if IsValid(W.mp) then
			W.mp:SetAlpha(255 * a)
			W.mp:PaintManual()
		end

		-- пыль
		for i = 1, 40 do
			local px = ((i * 0.618) % 1) * w + math.sin(t * 1.1 + i) * 12
			local py = (((i * 0.377) % 1) - t * 0.03 * (1 + (i % 3) * 0.3)) % 1 * h
			local fl = 0.5 + 0.5 * math.sin(t * 7 + i * 2.4)
			local c = i % 4 == 0 and AC or PAPER
			surface.SetDrawColor(c.r, c.g, c.b, 60 * fl * a)
			surface.DrawRect(px, py, 2 + (i % 3), 2 + (i % 3))
		end

		-- плёночные полосы + виньетка
		surface.SetDrawColor(0, 0, 0, 30 * a)
		for y = (math.floor(CurTime() * 60) % 6), h, 6 do surface.DrawRect(0, y, w, 2) end
		Vignette(w, h, a)

		-- заголовок и сводка — только в режиме меню: в списке игроков они не нужны
		-- lx нужен и ниже (плашка совета), поэтому живёт на уровне Paint, а не внутри if
		local lx = side > 0 and w * 0.07 or w * 0.55
		if W.view ~= "players" then
			-- левая колонка: плашка-бейдж, заголовок, фраза
			local ty = h * 0.30
			local badge = L(CFG.badge)
			if badge ~= "" then
				HS2_PastelChip(badge, "HS2_WC_Small", lx, ty - h * 0.075, AC2, 235 * a, 0, 711)
			end

			-- сводка: сколько людей на сервере и сколько у тебя конфет/денег
			if IsValid(LocalPlayer()) then
				local info = string.format("%s %d   ·   %s %d   ·   %s %d",
					L({ ru = "Игроков", en = "Players", pt = "Jogadores", es = "Jugadores" }), #player.GetAll(),
					L({ ru = "Конфеты", en = "Candy", pt = "Doces", es = "Dulces" }), LocalPlayer():GetNWInt("HS2_Candy", 0),
					L({ ru = "Деньги", en = "Money", pt = "Dinheiro", es = "Dinero" }), LocalPlayer():GetNWInt("HS2_Money", 0))
				draw.SimpleText(info, "HS2_WC_Small", lx, ty - h * 0.125, Color(PAPER.r, PAPER.g, PAPER.b, 130 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
			local title = CFG.title or "HIDE AND SEEK 2"
			surface.SetFont("HS2_WC_Title")
			local tw, th = surface.GetTextSize(title)
			local k = Ease((t - 0.2) / 0.35)
			local sc = Lerp(k, 1.5, 1)
			local m = Matrix()
			m:Translate(Vector(lx + tw / 2, ty, 0))
			m:Scale(Vector(sc, sc, 1))
			m:Translate(Vector(-(lx + tw / 2), -ty, 0))
			cam.PushModelMatrix(m, true)
			HS2_PastelPlate(lx - 20, ty - th / 2 - 10, tw + 40, th + 20, AC, 255 * k * a, 712)
			draw.SimpleText(title, "HS2_WC_Title", lx, ty, Color(INK.r, INK.g, INK.b, 255 * k * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			cam.PopModelMatrix()

			local tag = Typed(L(CFG.tagline), 0.7, t)
			if tag then
				draw.SimpleTextOutlined(tag, "HS2_WC_Tag", lx + 2, ty + th / 2 + 26, Color(PAPER.r, PAPER.g, PAPER.b, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, Color(SHADOW.r, SHADOW.g, SHADOW.b, 200 * a))
			end
		end

		-- низ: совет (меняется сам), музыка и подсказка пропуска
		local tips = CFG.tips or {}
		if #tips > 0 then
			local tip = L(tips[W.tipIdx])
			local fade = math.Clamp((RealTime() - W.tipT) / 0.4, 0, 1)
			HS2_PastelChip(tip, "HS2_WC_Small", lx, h - 34, AC2, 220 * fade * a, 0, 713)
		end
		local mus = CFG.music and string.match(CFG.music, "[^/]+$") or ""
		draw.SimpleText("♪ " .. mus .. "     ·     " .. L({ ru = "Esc — пропустить", en = "Esc — skip", pt = "Esc — pular", es = "Esc — omitir" }), "HS2_WC_Small", w - 24, h - 20, Color(PAPER.r, PAPER.g, PAPER.b, 150 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText(GetHostName(), "HS2_WC_Small", w - 24, 22, Color(PAPER.r, PAPER.g, PAPER.b, 120 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	-- модель-силуэт
	W.mp = MakeModel()
	if IsValid(W.mp) then W.mp:SetParent(f) end

	-- кнопки
	local side = CFG.modelSide == -1 and -1 or 1
	local lx = side > 0 and ScrW() * 0.07 or ScrW() * 0.55
	local by = ScrH() * 0.30 + ScrH() * 0.115
	-- кнопок может быть много (уже 10): подгоняем шаг, чтобы блок не залезал на подсказку снизу
	local nBtn = #(CFG.buttons or {})
	local avail = ScrH() * 0.80 - by
	local step = math.min(58, math.max(36, avail / math.max(1, nBtn)))
	local bh = math.max(32, math.floor(step - 8))
	local bw = math.min(340, ScrW() * 0.3)
	for i, b in ipairs(CFG.buttons or {}) do
		local btn = vgui.Create("DButton", f)
		btn:SetText("")
		btn:SetPos(lx, by + (i - 1) * step)
		btn:SetSize(bw, bh)
		btn.hs2Off, btn.hs2I = 0, i
		W.buttons[i] = btn
		btn.OnCursorEntered = function() if HS2_PlayUISound then HS2_PlayUISound("hover") end end
		btn.Paint = function(s, w, h)
			local a = 255 * Alpha()
			local hov = s:IsHovered()
			s.hs2Off = Lerp(FrameTime() * 14, s.hs2Off, hov and 12 or 0)
			local o = math.floor(s.hs2Off)
			local fill = hov and Color(236, 220, 176) or Color(214, 196, 156)
			draw.NoTexture()
			surface.SetDrawColor(SHADOW.r, SHADOW.g, SHADOW.b, a * 0.9)
			surface.DrawPoly(HS2_HandPoly(4 + o + 5, 9, w - 20, h - 12, 720 + i, 2))
			surface.SetDrawColor(INK.r, INK.g, INK.b, a)
			surface.DrawPoly(HS2_HandPoly(4 + o - 3, 1, w - 20 + 6, h - 12 + 6, 820 + i, 2))
			surface.SetDrawColor(fill.r, fill.g, fill.b, a)
			surface.DrawPoly(HS2_HandPoly(4 + o, 4, w - 20, h - 12, 720 + i, 2))
			local ac = i == 1 and AC or AC2
			surface.SetDrawColor(ac.r, ac.g, ac.b, a)
			surface.DrawRect(10 + o, 10, 8, h - 24)
			local label = s.hs2Label
			if not label then
				if b.id == "afk" and HS2_IsAFK and HS2_IsAFK(LocalPlayer()) then
					label = L({ ru = "Вернуться из AFK", en = "Back from AFK", pt = "Voltar do AFK", es = "Volver del AFK" })
				else
					label = L(b)
				end
			end
			draw.SimpleText(label, "HS2_WC_Btn", 30 + o, h / 2 - 4, Color(INK.r, INK.g, INK.b, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			-- номерок для клавиатуры: 1..6
			draw.SimpleText(tostring(i), "HS2_WC_Small", w - 22 + o, h / 2 - 4, Color(INK.r, INK.g, INK.b, 140 * (a / 255)), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
		btn.DoClick = function(s)
			if HS2_PlayUISound then HS2_PlayUISound("click") end
			if b.id == "disconnect" then
				if not W.confirm then
					W.confirm = true
					s.hs2Label = L({ ru = "Точно выйти? Нажми ещё раз", en = "Really leave? Click again", pt = "Sair mesmo? Clique de novo", es = "¿Salir de verdad? Haz clic otra vez" })
					timer.Create("HS2_WelcomeConfirm", 3, 1, function()
						W.confirm = false
						if IsValid(s) then s.hs2Label = nil end
					end)
					return
				end
				RunConsoleCommand("disconnect")
				return
			end
			DoAction(b.id)
		end
	end

	--[[ ПАНЕЛЬ ИГРОКОВ: громкость голоса и мут по каждому — не выходя из меню.
	     Открывается кнопкой «Игроки»: кнопки слева прячутся, вместо них список.
	     Громкость — Player:SetVoiceVolumeScale (штатное API, GMod с 2021), мут — Player:SetMuted. ]]
	W.view = W.view or "menu"
	W.rowOf = {}

	local panelW = math.min(520, ScrW() * 0.4)
	local list = vgui.Create("DScrollPanel", f)
	local listY = math.floor(ScrH() * 0.17)
	list:SetPos(lx - 6, listY + 54)
	list:SetSize(panelW, math.max(220, ScrH() - listY - 54 - 150))
	list:SetVisible(false)
	list.Paint = function(s, w, h)
		draw.RoundedBox(10, 0, 0, w, h, Color(BG.r, BG.g, BG.b, 225 * Alpha()))
	end
	W.playersList = list

	local back = vgui.Create("DButton", f)
	back:SetText("")
	back:SetPos(lx - 6, listY)
	back:SetSize(120, 40)
	back:SetVisible(false)
	back.Paint = function(s, w, h)
		local a = 255 * Alpha()
		draw.NoTexture()
		surface.SetDrawColor(INK.r, INK.g, INK.b, a)
		surface.DrawPoly(HS2_HandPoly(4, 1, w - 12, h - 8, 781, 2))
		surface.SetDrawColor(214, 196, 156, a)
		surface.DrawPoly(HS2_HandPoly(7, 4, w - 18, h - 14, 782, 2))
		draw.SimpleText("← " .. L({ ru = "Назад", en = "Back", pt = "Voltar", es = "Atrás" }), "HS2_WC_Btn", 16, h / 2 - 4, Color(INK.r, INK.g, INK.b, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	back.DoClick = function()
		if HS2_PlayUISound then HS2_PlayUISound("click") end
		W.view = "menu"
		W.playersList:SetVisible(false)
		back:SetVisible(false)
		for _, b in ipairs(W.buttons or {}) do if IsValid(b) then b:SetVisible(true) end end
	end
	W.playersBack = back

	-- смена вида меню <-> игроки
	function W.ShowPlayers(on)
		W.view = on and "players" or "menu"
		W.playersList:SetVisible(on)
		back:SetVisible(on)
		for _, b in ipairs(W.buttons or {}) do if IsValid(b) then b:SetVisible(not on) end end
		if on then
			-- просим у сервера актуальные мьюты (ответ придёт в HS2_ModMuteSync)
			if IsValid(LocalPlayer()) and LocalPlayer():IsAdmin() then hook.Run("HS2_PlayersPanelOpen") end
			if W.RebuildPlayers then W.RebuildPlayers() end
		end
	end

	-- панель перерисовывается по ответу сервера, но только если она открыта
	function HS2.RebuildPlayersUI()
		if W.open and W.view == "players" and W.RebuildPlayers then W.RebuildPlayers() end
	end

	local function VoiceScale(p)
		return HS2.GetVoicePref and HS2.GetVoicePref(p).vol or 1
	end

	local function VoiceMuted(p)
		return HS2.GetVoicePref and HS2.GetVoicePref(p).mute or false
	end

	-- переключение серверного мута (только супер-админ). Ответ придёт в HS2_ModMute
	function W.RunModMute(p, kind, on)
		if not IsValid(p) then return end
		net.Start("HS2_ModMute")
		net.WriteEntity(p)
		net.WriteString(kind)
		net.WriteBool(on)
		net.SendToServer()
	end

	---- кнопка с рамкой и подписью: переиспользуется для −, + и админских переключателей
	local function SmallBtn(parent, x, y, w, h, label, onClick, activeColor)
		local b = vgui.Create("DButton", parent)
		b:SetText("")
		b:SetPos(x, y)
		b:SetSize(w, h)
		b.DoClick = onClick
		b.Paint = function(s, bw, bh)
			local bg = activeColor and Color(activeColor.r, activeColor.g, activeColor.b, 240) or Color(60, 52, 96, 240)
			draw.RoundedBox(4, 0, 0, bw, bh, bg)
			draw.SimpleText(label, "HS2_WC_Btn", bw / 2, bh / 2 - 6, PAPER, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		return b
	end

	function W.RebuildPlayers()
		local canvas = list:GetCanvas()
		canvas:Clear()
		local w = list:GetWide() - 20
		local y = 6
		local me = LocalPlayer()
		local isAdmin = IsValid(me) and me:IsSuperAdmin()

		-- админ видит кнопки модерации, обычный игрок — только громкость и мут
		local adminW = isAdmin and 112 or 0
		local ctrlRight = w - 12 - adminW

		-- себя мутить и крутить себе громкость нельзя, поэтому сразу исключаем
		local targets = {}
		for _, p in ipairs(player.GetAll()) do
			if p ~= me then targets[#targets + 1] = p end
		end

		for _, p in ipairs(targets) do
			local row = vgui.Create("DPanel", canvas)
			row:SetPos(4, y)
			row:SetSize(w, 40)
			row.Paint = function(s, rw, rh)
				draw.RoundedBox(6, 0, 0, rw, rh, Color(INK.r, INK.g, INK.b, 200))
			end

			local nm = vgui.Create("DLabel", row)
			nm:SetPos(10, 0)
			nm:SetSize(math.max(90, ctrlRight - 232), 40)
			nm:SetFont("HS2_WC_Small")
			nm:SetTextColor(PAPER)
			nm:SetText(p:Nick())

			-- − громкость
			SmallBtn(row, ctrlRight - 220, 6, 28, 28, "−", function()
				if HS2.SetVoiceVolume then HS2.SetVoiceVolume(p, VoiceScale(p) - 0.1) end
				if W.RebuildPlayers then W.RebuildPlayers() end
			end)

			local val = vgui.Create("DLabel", row)
			val:SetPos(ctrlRight - 188, 0)
			val:SetSize(60, 40)
			val:SetFont("HS2_WC_Small")
			val:SetTextColor(PAPER)
			val:SetText(math.floor(VoiceScale(p) * 100 + 0.5) .. "%")

			-- + громкость: раньше эта кнопка рисовала минус, потому что брала чужой Paint
			SmallBtn(row, ctrlRight - 124, 6, 28, 28, "+", function()
				if HS2.SetVoiceVolume then HS2.SetVoiceVolume(p, VoiceScale(p) + 0.1) end
				if W.RebuildPlayers then W.RebuildPlayers() end
			end)

			-- мут только этого игрока
			local muted = VoiceMuted(p)
			SmallBtn(row, ctrlRight - 88, 6, 84, 28,
				muted and L({ ru = "Размутить", en = "Unmute", pt = "Reativar", es = "Quitar" })
				      or L({ ru = "Мут", en = "Mute", pt = "Mudo", es = "Silenciar" }),
				function()
					if HS2.ToggleVoiceMute then HS2.ToggleVoiceMute(p) end
					if W.RebuildPlayers then W.RebuildPlayers() end
				end,
				muted and Color(120, 40, 40) or nil)

			-- супер-админ: полный мут для всех — отдельно чат и голос
			if isAdmin then
				local mm = HS2.ModMuteState and HS2.ModMuteState(p) or { chat = false, voice = false }
				SmallBtn(row, w - 108, 6, 46, 28, "ЧАТ", function()
					W.RunModMute(p, "chat", not mm.chat)
				end, mm.chat and Color(150, 40, 40) or nil)
				SmallBtn(row, w - 58, 6, 46, 28, "ГОЛ", function()
					W.RunModMute(p, "voice", not mm.voice)
				end, mm.voice and Color(150, 40, 40) or nil)
			end

			y = y + 46
		end

		if #targets == 0 then
			local empty = vgui.Create("DLabel", canvas)
			empty:SetPos(10, 12)
			empty:SetSize(w - 20, 30)
			empty:SetFont("HS2_WC_Small")
			empty:SetTextColor(PAPER)
			empty:SetText(L({ ru = "Других игроков нет", en = "No other players", pt = "Sem outros jogadores", es = "No hay otros jugadores" }))
			y = 50
		end

		canvas:SetTall(y + 4)
	end

	-- музыка меню (сезонная: Хэллоуин / обычная)
	local mus = CFG.music
	if istable(CFG.musicBySeason) then
		-- сезон берём у самого режима (O-меню → Хэллоуин), а дата — только запасной вариант
		local isHallow
		if HS2_HalloweenOn then
			isHallow = HS2_HalloweenOn() and true or false
		else
			local now = os.date("*t")
			local day = now.month * 100 + now.day
			isHallow = day >= 1001 and day <= 1130
		end
		mus = (isHallow and CFG.musicBySeason.halloween) or CFG.musicBySeason.normal or mus
	end
	mus = HS2.Content.WelcomeMusic(mus) or HS2.Content.WelcomeMusic(CFG.music)
	if W.music and mus then
		sound.PlayFile("sound/" .. mus, "noplay", function(ch)
			if not IsValid(ch) then return end
			if not W.open or W.closing or W.frame ~= f or not IsValid(f) or GetGlobalInt("HS2_State", 0) == 1 then ch:Stop() return end
			ch:EnableLooping(true)
			ch:SetVolume(0)
			ch:Play()
			W.ch = ch
		end)
	end

	f.Think = function()
		if W.closing then return end
		-- громкость музыки плавно к цели
		if IsValid(W.ch) then
			local target = (tonumber(CFG.musicVolume) or 0.5) * (HS2_Vol and HS2_Vol("ambient") or 1)
			W.ch:SetVolume(math.Approach(W.ch:GetVolume(), target, FrameTime() * 0.4))
		end
		-- смена советов
		local tips = CFG.tips or {}
		if #tips > 0 and RealTime() - W.tipT > (tonumber(CFG.tipInterval) or 7) then
			W.tipIdx = W.tipIdx % #tips + 1
			W.tipT = RealTime()
		end
		-- уходим только если открылось другое меню или пошла заставка раунда.
		-- Состояние раунда больше не закрывает экран: Esc должен открывать меню и в раунде.
		if HS2_Intro
			or IsValid(HS2_MenuFrame) or (HS2_CharMenu and IsValid(HS2_CharMenu.frame))
			or (IsValid(g_SpawnMenu) and g_SpawnMenu:IsVisible()) then
			Close()
		end
	end
end
W.Open = Open

hook.Add("OnScreenSizeChanged", "HS2_WelcomeFonts", function()
	Fonts()
	if W.open then Close(true) Open(W.music) end
end)

-- вход в игру: один раз за сессию, только в лобби
local shown = false
hook.Add("InitPostEntity", "HS2_WelcomeShow", function()
	timer.Create("HS2_WelcomeJoin", 1.2, 1, function()
		if shown or not cv:GetBool() or not CFG.enabled then return end
		if GetGlobalInt("HS2_State", 0) ~= 0 or HS2_Intro then return end
		shown = true
		Open(true)
	end)
end)

concommand.Add("hs2_welcome", function() Open(true) end)