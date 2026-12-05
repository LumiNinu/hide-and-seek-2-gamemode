--[[ HS2 THE ANGEL (r17) — выживший-защитник. Набор персонажа (шаблон — hs2_charkit.lua).
     Клавиши 1/2/3 (бинды hs2_key_pill_1/2/3) полностью заняты умениями, оружие ими не листается.
       1 — БЛОК: на hs2_angel_block_window сек ангел «принимает удар». Первый удар/убийство киллера по
           любому выжившему в радиусе hs2_angel_radius (по себе — только если стоит ритуал) целиком
           уходит на ангела: цель не получает ничего. Ангел «умирает»: есть ритуал — через
           hs2_angel_respawn_delay сек воскресает на нём (ритуал сгорает), нет — умирает по-настоящему.
           Откат hs2_angel_block_cd (он же первый откат от начала раунда).
       2 — ВОЗРОЖДЕНИЕ: меню мёртвых выживших, выбранный встаёт рядом с ангелом. Раз за раунд,
           доступно через hs2_angel_revive_cd сек от начала раунда; после него блок уходит на полный откат.
       3 — РИТУАЛ: круг света под ногами, раз за раунд, на нём ангел воскресает после блока.
     LMS: при hs2_angel_lms 0 блок и возрождение в LMS не работают (ритуал — да).
     Звуки: content/sound/hs2/angel (CC0, см. README_RU). Отличие: нимб и крылья (рисует клиент). ]]

HS2 = HS2 or {}

local ID = "survivor_angel"
local SND = {
	place = "hs2/angel/ritual_place.ogg",
	loop = "hs2/angel/ritual_loop.ogg",
	block = "hs2/angel/block.ogg",
	res = "hs2/angel/resurrect.ogg",
}

local function CV(n, d) return HS2_CVN and HS2_CVN(n, d) or d end
local KIT
local function IsAngel(p) return IsValid(p) and p:IsPlayer() and KIT ~= nil and HS2_KitOf(p) == KIT end
local function InLMS() return GetGlobalBool("HS2_LMS", false) and CV("hs2_angel_lms", 0) == 0 end

KIT = {
	team = TEAM_HS_SURVIVOR,
	takeSlots = true,
	sounds = SND,
	slots = {
		-- r52: с начала раунда свой откат, после использования — свой
		[1] = { bind = "hs2_key_pill_1", cd0 = function() return CV("hs2_angel_block_cd_start", 55) end, uses = -1, hitbox = function(p) return {origin=p:GetPos(),radius=CV("hs2_angel_radius",150)} end },
		[2] = { bind = "hs2_key_pill_2", cd0 = function() return CV("hs2_angel_revive_cd", 240) end, uses = 1, hitbox = false },
		[3] = { bind = "hs2_key_pill_3", cd0 = 0, uses = 1, hitbox = false },
	},
	Use = {},
	Press = {},
	State = {},
}

-- r19 (p): блок работает, только если рядом (hs2_angel_radius) есть другой живой выживший.
-- Общая проверка: клиент — серая кнопка и подсказка, сервер — отказ в KIT.Use[1].
local function NearbySurv(a)
	if not IsValid(a) then return false end
	local r = CV("hs2_angel_radius", 150)
	local ap = a:GetPos()
	for _, v in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
		if v ~= a and v:Alive() and v:GetObserverMode() == OBS_MODE_NONE and not v:GetNWBool("HS2_AngelLimbo", false)
			and (SERVER or not v:IsDormant()) and v:GetPos():DistToSqr(ap) <= r * r then
			return true
		end
	end
	return false
end

KIT.State[1] = function(a)
	if a:GetNWFloat("HS2_KitAct1", 0) > CurTime() or HS2_KitCDLeft(a, 1) > 0 then return end
	if not NearbySurv(a) then return HS2_TR("нет выживших рядом", "no survivors nearby") end
end

if SERVER then
	util.AddNetworkString("HS2_AngelFX")

	local function FX(kind, pos, ent)
		net.Start("HS2_AngelFX")
		net.WriteUInt(kind, 3)
		net.WriteVector(pos)
		net.WriteEntity(IsValid(ent) and ent or NULL)
		net.Broadcast()
	end

	local function HasRitual(a) return a:GetNWBool("HS2_AngelRitOn", false) end

	local function ClearAngel(a)
		a.HS2_AngelGuard = 0
		a:SetNWBool("HS2_AngelRitOn", false)
		a:SetNWBool("HS2_AngelLimbo", false)
	end

	-- снять с жертвы следы скримера/захвата пилла (заморозка, невидимость, чужая камера)
	local function Restore(v)
		if not IsValid(v) then return end
		v:Freeze(false)
		v:RemoveFlags(FL_FROZEN)
		if IsValid(v:GetParent()) then v:SetParent(NULL) end
		if v:GetMoveType() ~= MOVETYPE_WALK then v:SetMoveType(MOVETYPE_WALK) end
		if not v:GetNWBool("HS2_AngelLimbo", false) then v:SetNoDraw(false) end
		v:SetViewEntity(v)
	end

	-- ангел, который прикрывает жертву v (или nil)
	local function GuardFor(v)
		local now, r = CurTime(), CV("hs2_angel_radius", 150)
		if InLMS() or v.HS2_AngelNoGuard then return nil end
		for _, a in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
			if (a.HS2_AngelGuard or 0) > now and a:Alive() and IsAngel(a) and not a:GetNWBool("HS2_AngelLimbo", false)
				and (a ~= v or HasRitual(a)) and a:GetPos():DistToSqr(v:GetPos()) <= r * r then
				return a
			end
		end
	end

	local function KillerOf(att, inf)
		for _, e in ipairs({ att, inf }) do
			if IsValid(e) then
				if e:IsPlayer() and e:Team() == TEAM_HS_KILLER then return e end
				if isfunction(e.GetPillUser) then
					local u = e:GetPillUser()
					if IsValid(u) and u:Team() == TEAM_HS_KILLER then return u end
				end
				local p = e:GetParent()
				if IsValid(p) and isfunction(p.GetPillUser) then
					local u = p:GetPillUser()
					if IsValid(u) and u:Team() == TEAM_HS_KILLER then return u end
				end
			end
		end
	end

	local function NearestKiller(pos, maxd)
		local best, bd = nil, maxd * maxd
		for _, k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
			if k:Alive() then
				local d = k:GetPos():DistToSqr(pos)
				if d <= bd then best, bd = k, d end
			end
		end
		return best
	end

	local function Resurrect(a)
		if not IsValid(a) or not a:Alive() or HS2.GetState() ~= HS2.State.ACTIVE then
			if IsValid(a) then ClearAngel(a) end
			return
		end
		local pos = a:GetNWVector("HS2_AngelRit", a:GetPos())
		a:SetNWBool("HS2_AngelRitOn", false)
		a:SetNWBool("HS2_AngelLimbo", false)
		a:SetPos(pos + Vector(0, 0, 4))
		a:SetVelocity(-a:GetVelocity())
		a:SetNotSolid(false)
		a:SetNoDraw(false)
		Restore(a)
		a:SetHealth(a:GetMaxHealth())
		a.HS2_KitGodUntil = CurTime() + 2
		FX(2, pos, a)
	end

	-- удар/убийство по v перехвачено ангелом a
	local function Block(a, v, killer)
		if v ~= a and HS2_KitReward then HS2_KitReward(a, "help", "blk" .. v:EntIndex(), "блок спас " .. v:Nick(), "block saved " .. v:Nick()) end
		a.HS2_AngelGuard = 0
		HS2_KitSetActive(a, 1, 0)
		v.HS2_KitGodUntil = math.max(v.HS2_KitGodUntil or 0, CurTime() + 1.5)
		sound.Play(SND.block, v:GetPos() + Vector(0, 0, 40), 85, 100, 1)
		FX(1, v:GetPos(), v)
		timer.Simple(0, function() if v ~= a then Restore(v) end end)

		if HasRitual(a) then
			-- «смерть» без настоящей смерти: исчезает, через паузу встаёт на ритуале
			a.HS2_KitGodUntil = CurTime() + CV("hs2_angel_respawn_delay", 2) + 2
			a:SetNWBool("HS2_AngelLimbo", true)
			FX(3, a:GetPos(), a)
			timer.Simple(0, function()
				if not IsValid(a) then return end
				Restore(a)
				a:SetNoDraw(true)
				a:SetNotSolid(true)
				a:Freeze(true)
			end)
			timer.Simple(math.max(0.1, CV("hs2_angel_respawn_delay", 2)), function() Resurrect(a) end)
			return
		end

		-- ритуала нет: ангел погибает вместо цели (килл засчитывается киллеру)
		timer.Simple(0, function()
			if not IsValid(a) or not a:Alive() then return end
			local d = DamageInfo()
			d:SetDamage(a:Health() + 1000)
			d:SetDamageType(DMG_DIRECT)
			d:SetAttacker(IsValid(killer) and killer or game.GetWorld())
			d:SetInflictor(IsValid(killer) and killer or game.GetWorld())
			-- r18: этот смертельный удар не может «поймать» второй ангел рядом (раньше ангелы ловили друг друга)
			a.HS2_AngelNoGuard = true
			a:TakeDamageInfo(d)
			a.HS2_AngelNoGuard = nil
			if a:Alive() and FindMetaTable("Player").HS2_OrigKill then FindMetaTable("Player").HS2_OrigKill(a) end
		end)
	end

	-- удар киллера (урон)
	hook.Add("EntityTakeDamage", "HS2_AngelBlock", function(v, dmg)
		if not v:IsPlayer() or v:Team() ~= TEAM_HS_SURVIVOR or not v:Alive() then return end
		if HS2.GetState() ~= HS2.State.ACTIVE or dmg:GetDamage() <= 0 then return end
		local killer = KillerOf(dmg:GetAttacker(), dmg:GetInflictor())
		if not killer then return end
		local a = GuardFor(v)
		if not a then return end
		Block(a, v, killer)
		return true
	end)

	-- убийство скримером: паки зовут Player:Kill() напрямую (hs2_pillfix.lua -> hook HS2_PreKill)
	hook.Add("HS2_PreKill", "HS2_AngelBlock", function(v)
		if v:Team() ~= TEAM_HS_SURVIVOR or not v:Alive() then return end
		local killer = NearestKiller(v:GetPos(), 400)
		if not killer then return end
		local a = GuardFor(v)
		if not a then return end
		Block(a, v, killer)
		return true
	end)

	KIT.Use[1] = function(a)
		if a:GetNWBool("HS2_AngelLimbo", false) then return false end
		if InLMS() then return false, "В LMS блок не работает", "Block is disabled during LMS" end
		if not NearbySurv(a) then return false, "Нет выживших рядом — блок недоступен", "No survivors nearby — block unavailable" end
		local w = CV("hs2_angel_block_window", 6)
		a.HS2_AngelGuard = CurTime() + w
		HS2_KitAction(a, 5, 0.9)
		HS2_KitSetActive(a, 1, w)
		a:EmitSound(SND.block, 60, 135, 0.35)
		return true, CV("hs2_angel_block_cd", 120)
	end

	-- свободное место рядом с ангелом
	local function SpotNear(a, who)
		local base = a:GetPos()
		local mins, maxs = who:GetHull()
		local yaw = a:EyeAngles().y
		for _, off in ipairs({ 0, 90, -90, 180, 45, -45, 135, -135 }) do
			local dir = Angle(0, yaw + off, 0):Forward()
			local p = base + dir * 48 + Vector(0, 0, 4)
			local tr = util.TraceHull({ start = p, endpos = p, mins = mins, maxs = maxs, mask = MASK_PLAYERSOLID, filter = { a, who } })
			local los = util.TraceLine({ start = base + Vector(0, 0, 36), endpos = p + Vector(0, 0, 36), mask = MASK_PLAYERSOLID_BRUSHONLY })
			if not tr.Hit and not los.Hit then return p end
		end
		return base + Vector(0, 0, 4)
	end

	KIT.Use[2] = function(a, t)
		if a:GetNWBool("HS2_AngelLimbo", false) then return false end
		if InLMS() then return false, "В LMS возрождение не работает", "Revive is disabled during LMS" end
		if not IsValid(t) or not t:IsPlayer() or t == a or (t:Alive() and t:GetObserverMode() == OBS_MODE_NONE) or not t.HS2_Dead or t.HS2_LateJoin
			or t.HS2_LastTeam ~= TEAM_HS_SURVIVOR or t:Team() ~= TEAM_HS_SURVIVOR then
			return false, "Этого игрока нельзя возродить", "This player can't be revived"
		end
		t.HS2_Dead = false
		t:UnSpectate()
		t:Spawn()
		if not t:Alive() or t:Team() ~= TEAM_HS_SURVIVOR or t:GetObserverMode() ~= OBS_MODE_NONE then
			t.HS2_Dead = true
			return false, "Не удалось возродить", "Revive failed"
		end
		local p = SpotNear(a, t)
		t:SetPos(p)
		t:SetEyeAngles(Angle(0, a:EyeAngles().y, 0))
		-- хуки спавна могли сдвинуть игрока на точку карты: ставим ещё раз на следующем тике
		timer.Simple(0, function() if IsValid(t) and t:Alive() then t:SetPos(p) end end)
		t.HS2_KitGodUntil = CurTime() + 3
		HS2_KitAction(a, 10, 1.1)
		FX(2, p, t)
		-- остальные умения (кроме ритуала) — на полный откат заново
		a.HS2_AngelGuard = 0
		HS2_KitSetActive(a, 1, 0)
		HS2_KitSetCD(a, 1, CV("hs2_angel_block_cd", 120))
		-- r52: у возрождения свой откат после использования (0 — просто «раз за раунд»)
		local revAfter = CV("hs2_angel_revive_cd_after", 0)
		if revAfter > 0 then HS2_KitSetCD(a, 2, revAfter) end
		if HS2_KitReward then HS2_KitReward(a, "help", "rev" .. t:EntIndex(), "возродил(а) " .. t:Nick(), "revived " .. t:Nick()) end
		for _, pl in ipairs(player.GetAll()) do
			pl:PrintMessage(HUD_PRINTTALK, "[HS2] " .. string.format(HS2_TR(pl, "%s возродил(а) %s", "%s revived %s"), a:Nick(), t:Nick()))
		end
		return true
	end

	KIT.Use[3] = function(a)
		if a:GetNWBool("HS2_AngelLimbo", false) then return false end
		if not a:IsOnGround() then return false, "Встань на землю", "Stand on the ground" end
		local pos = a:GetPos()
		a:SetNWVector("HS2_AngelRit", pos)
		a:SetNWBool("HS2_AngelRitOn", true)
		HS2_KitAction(a, 2, 0.8)
		sound.Play(SND.place, pos + Vector(0, 0, 10), 80, 100, 1)
		FX(4, pos, a)
		return true
	end

	KIT.OnRound = function(a) ClearAngel(a) end
	KIT.OnRoundEnd = function()
		for _, p in ipairs(player.GetAll()) do
			if p:GetNWBool("HS2_AngelLimbo", false) then
				p:SetNotSolid(false)
				p:Freeze(false)
				p:SetNoDraw(false)
			end
			ClearAngel(p)
		end
	end

	-- погиб по-настоящему: ритуал и блок пропадают
	hook.Add("PlayerDeath", "HS2_AngelDeath", function(v)
		if not IsValid(v) or not v:IsPlayer() then return end
		if v:GetNWBool("HS2_AngelRitOn", false) or (v.HS2_AngelGuard or 0) > 0 then
			ClearAngel(v)
			HS2_KitSetActive(v, 1, 0)
		end
	end)

	HS2_RegisterKit(ID, KIT)
	return
end

--[[ КЛИЕНТ ]]
local cvRes = CreateClientConVar("hs2_cl_angel_res_volume", "1", true, false, "The Angel: map-wide resurrection sound volume (0-1)")
local glow = Material("sprites/light_glow02_add")
local GOLD, WHITE, SHADOW = Color(255, 220, 120), Color(250, 250, 255), Color(40, 90, 210)

local function L(ru, en) return HS2_TR(ru, en) end
local function FxVol() return HS2_Vol and HS2_Vol("fx") or 1 end

-- r19 (p): рядом никого — кнопка серая, нажатие только подсказывает (сервер проверяет сам)
KIT.Press[1] = function(me)
	local g = KIT.State[1](me)
	if isstring(g) and not InLMS() then
		surface.PlaySound("buttons/button10.wav")
		chat.AddText(Color(255, 200, 120), "[HS2] ", color_white, L("Блок недоступен: нет выживших рядом", "Block unavailable: no survivors nearby"))
		return
	end
	HS2_KitSend(1)
end

-- меню возрождения: мёртвые выжившие
local pick
KIT.Press[2] = function(me)
	if HS2_KitUsesLeft(me, 2) == 0 or HS2_KitCDLeft(me, 2) > 0 then HS2_KitSend(2) return end
	local dead = {}
	for _, p in ipairs(player.GetAll()) do
		if p ~= me and (not p:Alive() or p:GetObserverMode() ~= OBS_MODE_NONE) and p:Team() == TEAM_HS_SURVIVOR then dead[#dead + 1] = p end
	end
	if #dead == 0 then
		HS2_ShowToast(L("Некого возрождать", "Nobody to revive"), 2, 3)
		return
	end
	if IsValid(pick) then pick:Remove() end
	local rowH, W = 40, 340
	local H = 64 + #dead * (rowH + 6)
	local f = vgui.Create("DFrame")
	pick = f
	f:SetTitle("")
	f:ShowCloseButton(false)
	f:SetSize(W, H)
	f:Center()
	f:MakePopup()
	f:SetKeyboardInputEnabled(false)
	if HS2_UIFrameSounds then HS2_UIFrameSounds(f) end
	f.Paint = function(s, w, h)
		if HS2_HandPlate then HS2_HandPlate(4, 4, w - 10, h - 10, Color(236, 226, 204), 240, 4401) end
		draw.SimpleText(L("Кого возродить?", "Revive whom?"), HS2_UI and HS2_UI.fontSmall or "DermaLarge", w / 2, 26, Color(34, 26, 22), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	local x = vgui.Create("DButton", f)
	x:SetText("")
	x:SetSize(24, 24)
	x:SetPos(W - 36, 12)
	x.Paint = function(s, w, h) if HS2_HandCross then HS2_HandCross(4, 4, 16, s:IsHovered() and GOLD or Color(34, 26, 22)) end end
	x.DoClick = function() f:Remove() end
	for i, p in ipairs(dead) do
		local b = vgui.Create("DButton", f)
		b:SetText("")
		b:SetSize(W - 40, rowH)
		b:SetPos(18, 48 + (i - 1) * (rowH + 6))
		b.Paint = function(s, w, h)
			if HS2_HandPlate then HS2_HandPlate(0, 0, w - 4, h - 4, s:IsHovered() and GOLD or WHITE, 255, 4410 + i) end
			draw.SimpleText(IsValid(p) and p:Nick() or "?", "HS2_ScoreSmall", 12, h / 2 - 2, Color(34, 26, 22), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		b.DoClick = function()
			if HS2_PlayUISound then HS2_PlayUISound("click") end
			HS2_KitSend(2, p)
			f:Remove()
		end
	end
	f.Think = function(s)
		if not me:Alive() or input.IsKeyDown(KEY_ESCAPE) then s:Remove() end
	end
end

-- нимб и крылья (плоские, в стиле HUD)
local function Ring(cx, cy, r, th, col)
	surface.SetDrawColor(col)
	local n = 20
	for i = 0, n - 1 do
		local a1, a2 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
		local c1, s1, c2, s2 = math.cos(a1), math.sin(a1), math.cos(a2), math.sin(a2)
		surface.DrawPoly({
			{ x = cx + c1 * (r + th), y = cy + s1 * (r + th) },
			{ x = cx + c2 * (r + th), y = cy + s2 * (r + th) },
			{ x = cx + c2 * r, y = cy + s2 * r },
			{ x = cx + c1 * r, y = cy + s1 * r },
		})
	end
end

local function Feather(bx, by, ang, len, wid, col)
	local dx, dy = math.cos(ang), math.sin(ang)
	local px, py = -dy, dx
	local mx, my = bx + dx * len * 0.45, by + dy * len * 0.45
	surface.SetDrawColor(col)
	surface.DrawPoly({
		{ x = bx, y = by },
		{ x = mx + px * wid, y = my + py * wid },
		{ x = bx + dx * len, y = by + dy * len },
		{ x = mx - px * wid, y = my - py * wid },
	})
end

local function Wing(side, flap)
	-- side 1 = правое, -1 = левое; 2D: x вбок, y вниз
	for i = 0, 5 do
		local a = math.rad(-150 + i * 22 + flap * 6)
		if side < 0 then a = math.pi - a end
		local len = 70 - i * 6
		Feather(side * 6 + 3, 3, a, len, 9, Color(SHADOW.r, SHADOW.g, SHADOW.b, 110))
		Feather(side * 6, 0, a, len, 9, Color(250, 250, 255, 215))
	end
end

KIT.Draw = function(ply)
	-- r19: нимб и крылья по костям/хитбоксам самой модели (HS2_AccFrame) — не врезаются в любые модели
	local f = HS2_AccFrameFor(ply, ID)
	if not f then return end
	local t, sc = CurTime(), f.s
	local hp = f.head + f.headUp * (4 + math.sin(t * 2) * 0.8) * sc

	-- нимб: кольцо в плоскости, перпендикулярной оси головы + свечение
	render.SetMaterial(glow)
	render.DrawSprite(hp, 26 * sc, 26 * sc, Color(255, 225, 140, 120))
	render.CullMode(MATERIAL_CULLMODE_NONE)
	cam.Start3D2D(hp, f.fwd:AngleEx(f.headUp), 0.25 * sc)
		draw.NoTexture()
		Ring(0, 0, 22, 6, GOLD)
	cam.End3D2D()

	-- крылья за спиной: от поверхности спины, чуть отступив
	local ang = HS2_AccPlane(f, f.fwd)
	ang:RotateAroundAxis(ang:Right(), 12)
	local flap = math.sin(t * 2.4)
	cam.Start3D2D(f.back - f.fwd * 1.5 * sc + f.up * 4 * sc, ang, 0.32 * sc)
		draw.NoTexture()
		Wing(1, flap)
		Wing(-1, flap)
	cam.End3D2D()
	render.CullMode(MATERIAL_CULLMODE_CCW)
end

-- ритуальный круг: свет, кольца, руны и тихий эмбиент на месте
local loops = {}
local reviveAudio = {}
local audioEpoch = 0

local function StopLoop(ply)
	local state = loops[ply]
	if state and IsValid(state.channel) then state.channel:Stop() end
	loops[ply] = nil
end

local function ClearAngelScene()
	audioEpoch = audioEpoch + 1
	for ply in pairs(loops) do StopLoop(ply) end
	for channel in pairs(reviveAudio) do if IsValid(channel) then channel:Stop() end end
	reviveAudio = {}
end

local function RitualVisible(ply)
	return HS2_WH_RoundActive() and IsValid(ply) and HS2_KitOf(ply) == KIT
		and ply:GetNWBool("HS2_AngelRitOn", false)
end

hook.Add("PostDrawTranslucentRenderables", "HS2_AngelRitual", function(depth, sky)
	if depth or sky or not HS2_WH_RoundActive() then return end
	local t = CurTime()
	local eye = EyePos()
	for _, p in ipairs(player.GetAll()) do
		if RitualVisible(p) then
			local pos = p:GetNWVector("HS2_AngelRit", vector_origin)
			if pos:DistToSqr(eye) < 2500 * 2500 then
				render.SetMaterial(glow)
				render.DrawSprite(pos + Vector(0, 0, 6), 120, 50, Color(255, 225, 150, 70 + math.sin(t * 3) * 25))
				cam.Start3D2D(pos + Vector(0, 0, 1.5), Angle(0, t * 12 % 360, 0), 0.5)
					draw.NoTexture()
					Ring(0, 0, 70, 4, Color(255, 225, 140, 200))
					Ring(0, 0, 52, 2, Color(255, 245, 210, 160))
					for i = 0, 5 do
						local a = i / 6 * math.pi * 2
						local x, y = math.cos(a) * 61, math.sin(a) * 61
						surface.SetDrawColor(255, 240, 190, 220)
						surface.DrawPoly({ { x = x, y = y - 6 }, { x = x + 5, y = y + 4 }, { x = x - 5, y = y + 4 } })
					end
				cam.End3D2D()
				local dl = DynamicLight(p:EntIndex() + 4096)
				if dl then
					dl.pos = pos + Vector(0, 0, 20)
					dl.r, dl.g, dl.b = 255, 220, 150
					dl.brightness = 1.5
					dl.size = 180 + math.sin(t * 3) * 20
					dl.decay = 500
					dl.dietime = t + 0.2
				end
			end
		end
	end
end)

timer.Create("HS2_AngelLoops", 0.5, 0, function()
	for ply in pairs(loops) do if not RitualVisible(ply) then StopLoop(ply) end end
	for channel in pairs(reviveAudio) do
		if not IsValid(channel) or channel:GetState() == GMOD_CHANNEL_STOPPED then reviveAudio[channel] = nil end
	end
	if not HS2_WH_RoundActive() then return end
	for _, ply in ipairs(player.GetAll()) do
		if RitualVisible(ply) then
			local state = loops[ply]
			if state and IsValid(state.channel) then
				state.channel:SetVolume(0.8 * FxVol())
			elseif not state then
				state = {}
				loops[ply] = state
				sound.PlayFile("sound/" .. SND.loop, "3d noblock noplay", function(ch)
					if not IsValid(ch) then
						if loops[ply] == state then loops[ply] = nil end
						return
					end
					if loops[ply] ~= state or not RitualVisible(ply) then ch:Stop() return end
					state.channel = ch
					ch:SetPos(ply:GetNWVector("HS2_AngelRit", vector_origin))
					ch:Set3DFadeDistance(150, 1000)
					ch:EnableLooping(true)
					ch:SetVolume(0.8 * FxVol())
					ch:Play()
				end)
			end
		end
	end
end)

local function Burst(pos, n, col, up)
	local em = ParticleEmitter(pos)
	if not em then return end
	for _ = 1, n do
		local pt = em:Add("sprites/light_glow02_add", pos + VectorRand() * 12 + Vector(0, 0, math.random(10, 60)))
		if pt then
			pt:SetVelocity(VectorRand() * 60 + Vector(0, 0, up))
			pt:SetDieTime(math.Rand(0.8, 1.6))
			pt:SetStartAlpha(220)
			pt:SetEndAlpha(0)
			pt:SetStartSize(math.Rand(4, 9))
			pt:SetEndSize(0)
			pt:SetColor(col.r, col.g, col.b)
			pt:SetGravity(Vector(0, 0, up * 0.3))
			pt:SetAirResistance(40)
		end
	end
	em:Finish()
end

local flash, limboBlend = 0, 0
hook.Add("HS2_ClientCharacterFXReset", "HS2_AngelScene", function(ply, roundEnded)
	if roundEnded then ClearAngelScene() end
	if not ply:Alive() or roundEnded then flash, limboBlend = 0, 0 end
end)
hook.Add("ShutDown", "HS2_AngelScene", ClearAngelScene)

net.Receive("HS2_AngelFX", function()
	local kind = net.ReadUInt(3)
	local pos = net.ReadVector()
	local ent = net.ReadEntity()
	if not HS2_WH_RoundActive() then return end
	if kind == 1 then -- блок
		Burst(pos, 26, WHITE, 40)
	elseif kind == 2 then -- возрождение: тихо на всю карту
		Burst(pos, 40, GOLD, 90)
		if ent == LocalPlayer() then flash = CurTime() + 1.2 end
		local epoch = audioEpoch
		sound.PlayFile("sound/" .. SND.res, "noblock noplay", function(ch)
			if not IsValid(ch) then return end
			if audioEpoch ~= epoch or not HS2_WH_RoundActive() then ch:Stop() return end
			reviveAudio[ch] = true
			ch:SetVolume(math.Clamp(HS2_CVN("hs2_angel_res_volume", 0.35) * cvRes:GetFloat() * FxVol(), 0, 1))
			ch:Play()
		end)
	elseif kind == 3 then -- ангел растворился
		Burst(pos, 30, GOLD, 60)
	elseif kind == 4 then -- ритуал поставлен
		Burst(pos, 20, GOLD, 30)
	end
end)

-- ангел «между жизнью и смертью»: белый экран; после возрождения — вспышка
hook.Add("HUDPaint", "HS2_AngelLimbo", function()
	local me = LocalPlayer()
	if not IsValid(me) then return end
	if not HS2_WH_RoundActive() then return end
	local inLimbo = me:GetNWBool("HS2_AngelLimbo", false)
	limboBlend = Lerp(1 - math.exp(-FrameTime() * 9), limboBlend, inLimbo and 1 or 0)
	local burst = HS2_WH_IsLiveSurvivor(me) and math.Clamp((flash - CurTime()) / 1.2, 0, 1) ^ 1.8 or 0
	local a = math.max(145 * limboBlend, 165 * burst)
	if a > 1 then
		surface.SetDrawColor(255, 246, 215, a)
		surface.DrawRect(0, 0, ScrW(), ScrH())
	end
	if inLimbo then
		draw.SimpleTextOutlined(HS2_TR("Ритуал возвращает тебя", "The ritual is bringing you back"),
			"HS2_ScoreSmall", ScrW() / 2, ScrH() * 0.64, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(63, 48, 25))
	end
end)

HS2_RegisterKit(ID, KIT)
