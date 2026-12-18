--[[ HS2 ХЭЛЛОУИН — «Тыквенная ночь».
     Во время раунда по карте появляются светящиеся тыквы: всё время раунда, но не больше hs2_halloween_max
     одновременно (новая — раз в hs2_halloween_interval сек, в начале раунда сразу половина).
     Выживший подбирает тыкву, просто пройдя через неё: конфеты (копятся в профиле — валюта ивент-магазина)
     и монеты. Тыква, которую долго не берут (hs2_halloween_life сек), гаснет и появляется в другом месте.
     После раунда все тыквы убираются.
     Где появляются: рядом с точками заданий и спавнами выживших/киллера этой карты (туда точно можно
     дойти), плюс по навмешу. Не ближе hs2_halloween_mindist к живым игрокам, не кучей, не в воде и не в стенах.
     Свечение: модель светится сама (без освещения карты) + ореол; настоящий свет — только у трёх ближайших
     к камере тыкв (дёшево даже на слабых ПК).
     Модель — арбуз из базовой Half-Life 2 (есть у всех), перекрашенный и сплюснутый в тыкву; лицо рисуется кодом.
     Настройки — в P-меню, вкладка «Прочее», группа «Хэллоуин».
     r25: hs2_halloween — главный выключатель ивента; сборка «без Хэллоуина» — EVENT_BUILD = false (ниже). ]]

local CLASS = "hs2_pumpkin"
local MODEL = "models/hs2/pumpkin.mdl"
local LIFT = 10 -- центр модели тыквы над полом: своя модель, лежит на земле
local PICK = 60 -- радиус подбора от центра игрока

-- настройки: умолчания — в HS2_DEFAULTS (shared.lua), меняются в P-меню
local cv = {}
do
	local flags = bit.bor(FCVAR_REPLICATED, SERVER and FCVAR_ARCHIVE or 0)
	local function CV(name, def, help)
		local d = (HS2_DEFAULTS and HS2_DEFAULTS[name]) or def
		return GetConVar(name) or CreateConVar(name, d, flags, help)
	end
	cv.on = CV("hs2_halloween", "1", "Halloween: glowing pumpkins during rounds (1 on, 0 off)")
	cv.max = CV("hs2_halloween_max", "12", "Halloween: max pumpkins on the map at once")
	cv.int = CV("hs2_halloween_interval", "15", "Halloween: seconds between new pumpkins while below max")
	cv.life = CV("hs2_halloween_life", "120", "Halloween: an untouched pumpkin moves after N seconds (0 never)")
	cv.candy = CV("hs2_halloween_candy", "1", "Halloween: candy per pumpkin")
	cv.money = CV("hs2_halloween_money", "2", "Halloween: coins per pumpkin")
	cv.dist = CV("hs2_halloween_mindist", "500", "Halloween: min distance from alive players to spawn a pumpkin")
end

-- r25: ГЛАВНЫЙ ВЫКЛЮЧАТЕЛЬ ИВЕНТА. hs2_halloween 0 (P-меню → «Прочее» → «Хэллоуин») выключает ивент целиком:
-- тыквы не появляются (уже стоящие пропадают за полсекунды), конфеты не начисляются и нигде не показываются.
-- Купленное и монеты остаются; накопленные конфеты не стираются — просто не видны, пока ивент выключен.
-- Сборка «без Хэллоуина» ставит EVENT_BUILD = false: ивент выключен намертво, группы настроек нет,
-- а hs2_halloween один раз сохраняется как 0 — после обычных обновлений ивент сам не вернётся.
-- Сборка с Хэллоуином: EVENT_BUILD=true; администратор может выключить ивент конваром hs2_halloween.
local EVENT_BUILD = true
HS2_HALLOWEEN_BUILD = EVENT_BUILD
function HS2_HalloweenOn()
	return EVENT_BUILD and cv.on:GetBool()
end

-- СУЩНОСТЬ ТЫКВЫ -------------------------------------------------------------
local ENT = {}
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "HS2 Pumpkin"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:Initialize()
	self:SetModel(MODEL)
	self:DrawShadow(true)

	if SERVER then
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_NONE)
		self:SetCollisionGroup(COLLISION_GROUP_WORLD)
		self.HS2_Born = CurTime()
		self:NextThink(CurTime() + 0.3)
	else
		HS2_PUMPKINS = HS2_PUMPKINS or {}
		HS2_PUMPKINS[self] = true

		-- размеры из модели: где рисовать лицо и черешок
		local mn, mx = self:GetModelBounds()
		local rx = (mn and mx) and math.max(math.abs(mn.x), math.abs(mx.x)) or 9
		local ry = (mn and mx) and math.max(math.abs(mn.y), math.abs(mx.y)) or 6
		local rz = (mn and mx) and math.max(math.abs(mn.z), math.abs(mx.z)) or 6
		self.HS2_R = math.Clamp(math.max(rx * 0.95, ry * 1.3), 4, 20)
		self.HS2_H = math.Clamp(rz * 0.9, 3, 16)

		self:SetRenderBounds(Vector(-48, -48, -24), Vector(48, 48, 48))
	end
end

if SERVER then
	function ENT:Think()
		local now = CurTime()
		local life = cv.life:GetFloat()
		if life > 0 and now - (self.HS2_Born or now) > life then
			self:Remove()
			return
		end

		local pos = self:GetPos()
		-- r22: забирать могут все живые игроки (выжившие и киллеры), кроме наблюдателей
		for _, ply in player.Iterator() do
			local tm, r = ply:Team(), PICK
			if tm == TEAM_HS_KILLER then
				local pill = HS2 and HS2.GetPillEnt and HS2.GetPillEnt(ply)
				if IsValid(pill) then r = PICK + math.min(pill:BoundingRadius() * 0.35, 60) end
			end
			if (tm == TEAM_HS_SURVIVOR or tm == TEAM_HS_KILLER) and ply:Alive()
				and ply:GetObserverMode() == OBS_MODE_NONE and not (HS2_IsAFK and HS2_IsAFK(ply))
				and ply:WorldSpaceCenter():DistToSqr(pos) <= r * r then
				HS2_PumpkinCollect(self, ply)
				return
			end
		end

		self:NextThink(now + 0.15)
		return true
	end
end

if CLIENT then
	local GLOW = Material("sprites/light_glow02_add")

	-- мягкое мерцание: живой огонь внутри тыквы
	local function Flicker(ent)
		local t = RealTime() * 3 + ent:EntIndex() * 1.7
		return 0.86 + math.sin(t) * 0.08 + math.sin(t * 2.9) * 0.06
	end
	function ENT:Draw()
		self.HS2_Yaw = self.HS2_Yaw or (self:EntIndex() * 47) % 360
		local pos = self:GetPos()
		local yaw = self.HS2_Yaw
		local fl = Flicker(self)
		self.HS2_DrawPos, self.HS2_Flicker = pos, fl

		self:SetRenderOrigin(pos)
		self:SetRenderAngles(Angle(0, yaw, 0))
		self:SetupBones()

		-- светится сама: свет карты выключен, сверху ярче, снизу темнее; цвет — оранжевый
		render.SuppressEngineLighting(true)
		render.SetColorModulation(1, 0.86 + 0.05 * fl, 0.66)
		render.ResetModelLighting(0.62 * fl, 0.62 * fl, 0.62 * fl)
		render.SetModelLighting(BOX_TOP, 1.1 * fl, 1.1 * fl, 1.1 * fl)
		render.SetModelLighting(BOX_FRONT, 0.95 * fl, 0.95 * fl, 0.95 * fl)
		render.SetModelLighting(BOX_BACK, 0.95 * fl, 0.95 * fl, 0.95 * fl)
		render.SetModelLighting(BOX_LEFT, 0.9 * fl, 0.9 * fl, 0.9 * fl)
		render.SetModelLighting(BOX_RIGHT, 0.9 * fl, 0.9 * fl, 0.9 * fl)
		render.SetModelLighting(BOX_BOTTOM, 0.45 * fl, 0.45 * fl, 0.45 * fl)
		self:DrawModel()
		render.SetColorModulation(1, 1, 1)
		render.SuppressEngineLighting(false)

		self:SetRenderOrigin()
		self:SetRenderAngles()

	end

	function ENT:DrawTranslucent()
		local pos = self.HS2_DrawPos or self:GetPos()
		local fl = self.HS2_Flicker or 1

		render.SetMaterial(GLOW)
		-- мягкое тепло вокруг тыквы и лужа света на полу
		render.DrawSprite(pos, 74 * fl, 74 * fl, Color(255, 128, 24, 120))
		render.DrawSprite(pos + Vector(0, 0, -6), 96 * fl, 56 * fl, Color(255, 150, 60, 60))
	end

	function ENT:OnRemove()
		if HS2_PUMPKINS then HS2_PUMPKINS[self] = nil end
	end
end

scripted_ents.Register(ENT, CLASS)

-- СЕРВЕР: подбор и появление --------------------------------------------------
if SERVER then
	util.AddNetworkString("HS2_PumpkinTaken")

	-- Администратор может выключить ивент конваром hs2_halloween; накопленные конфеты не стираются.

	local UP = Vector(0, 0, 1)
	local HULL_MIN, HULL_MAX = Vector(-14, -14, 0), Vector(14, 14, 30)

	local function RoundActive()
		return HS2 ~= nil and HS2.GetState ~= nil and HS2.State ~= nil and HS2.GetState() == HS2.State.ACTIVE
	end

	local function Pumpkins() return ents.FindByClass(CLASS) end

	local function RemoveAll()
		for _, e in ipairs(Pumpkins()) do e:Remove() end
	end

	function HS2_PumpkinCollect(ent, ply)
		if not IsValid(ent) or ent.HS2_Taken or not IsValid(ply) then return end
		if not HS2_HalloweenOn() then ent:Remove() return end -- r25: ивент выключен — ничего не начисляем
		ent.HS2_Taken = true

		local candy = math.max(0, math.floor(cv.candy:GetFloat()))
		local money = math.max(0, math.floor(cv.money:GetFloat()))

		-- Trick or Treat: эффект решается ДО начисления, потому что «пустышка» обнуляет награду
		local fxId = HS2_PumpkinFXRoll and HS2_PumpkinFXRoll(ply) or nil
		if fxId == "fake" or fxId == "empty" then candy, money = 0, 0 end
		local total = 0

		local p = HS2 and HS2.GetProfile and HS2.GetProfile(ply)
		if istable(p) then
			p.candy = math.max(0, math.floor(tonumber(p.candy) or 0)) + candy
			total = p.candy
			if money > 0 then p.money = (tonumber(p.money) or 0) + money end
			if HS2.SyncNW then HS2.SyncNW(ply) end
			if HS2.SaveProfile then HS2.SaveProfile(ply) end
		end
		ply:SetNWInt("HS2_Candy", total)

		local pos = ent:GetPos()
		local ed = EffectData()
		ed:SetOrigin(pos)
		ed:SetStart(Vector(255, 140, 25))
		util.Effect("balloon_pop", ed, true, true)
		sound.Play("garrysmod/balloon_pop_cute.wav", pos, 70, math.random(92, 112), 0.8)

		net.Start("HS2_PumpkinTaken")
		net.WriteUInt(math.min(candy, 255), 8)
		net.WriteUInt(math.min(money, 65535), 16)
		net.WriteUInt(math.min(total, 16777215), 24)
		net.Send(ply)

		if HS2_PumpkinFXApply then HS2_PumpkinFXApply(ply, fxId) end

		ent:Remove()
	end

	local function AnchorPos(t)
		if isvector(t) then return t end
		if istable(t) and isvector(t.pos) then return t.pos end
		if isentity(t) and IsValid(t) then return t:GetPos() end
	end

	-- опорные точки: задания и спавны выживших/киллера этой карты (туда точно можно дойти)
	local function Anchors()
		local out = {}
		local function Add(list)
			if not istable(list) then return end
			for _, t in ipairs(list) do
				local p = AnchorPos(t)
				if p then out[#out + 1] = p end
			end
		end
		Add(HS2.Tasks)
		Add(HS2.ManualTasks)
		local sp = istable(HS2.Spawns) and HS2.Spawns or {}
		Add(sp.survivor)
		Add(sp.killer)
		return out
	end

	local navAreas
	local function NavPoint()
		if not (navmesh and navmesh.IsLoaded and navmesh.IsLoaded()) then return nil end
		if not navAreas then
			navAreas = {}
			for _, a in ipairs(navmesh.GetAllNavAreas() or {}) do
				if IsValid(a) and not a:IsUnderwater() and a:GetSizeX() >= 40 and a:GetSizeY() >= 40 then
					navAreas[#navAreas + 1] = a
				end
			end
		end
		if #navAreas == 0 then return nil end
		local a = navAreas[math.random(#navAreas)]
		return IsValid(a) and a:GetRandomPoint() or nil
	end

	-- точка на полу: не небо, не крутой склон, не вода, и там помещается игрок
	local function Ground(p)
		local tr = util.TraceLine({ start = p + UP * 40, endpos = p - UP * 260, mask = MASK_PLAYERSOLID_BRUSHONLY })
		if not tr.Hit or tr.StartSolid or tr.HitSky or tr.HitNormal.z < 0.7 then return nil end
		local g = tr.HitPos + UP * 2
		if bit.band(util.PointContents(g + UP * 12), CONTENTS_WATER) ~= 0 then return nil end
		local hull = util.TraceHull({ start = g, endpos = g + UP * 4, mins = HULL_MIN, maxs = HULL_MAX, mask = MASK_PLAYERSOLID })
		if hull.StartSolid or hull.Hit then return nil end
		return g
	end

	-- случайная точка в прямой видимости от опорной (не за стеной и не за пределами карты)
	local function FromAnchor(a)
		local ang = math.Rand(0, math.pi * 2)
		local d = math.Rand(80, 450)
		local dir = Vector(math.cos(ang), math.sin(ang), 0)
		local from = a + UP * 30
		local tr = util.TraceLine({ start = from, endpos = from + dir * d, mask = MASK_PLAYERSOLID_BRUSHONLY })
		if tr.StartSolid then return nil end
		local dist = math.max(0, tr.Fraction * d - 28)
		return Ground(from + dir * dist - UP * 30)
	end

	local function FarEnough(p, minPly, existing)
		local mp2 = minPly * minPly
		for _, ply in ipairs(player.GetAll()) do
			if ply:Alive() and ply:GetObserverMode() == OBS_MODE_NONE and ply:GetPos():DistToSqr(p) < mp2 then return false end
		end
		for _, e in ipairs(existing) do
			if IsValid(e) and e:GetPos():DistToSqr(p) < 320 * 320 then return false end
		end
		return true
	end

	local function FindSpot()
		local anchors = Anchors()
		local existing = Pumpkins()
		local minPly = math.max(0, cv.dist:GetFloat())

		for attempt = 1, 24 do
			if attempt == 13 then minPly = minPly * 0.5 end -- тесная карта: ослабляем требование
			local p
			if #anchors > 0 and attempt % 4 ~= 0 then
				p = FromAnchor(anchors[math.random(#anchors)])
			else
				local np = NavPoint()
				p = np and Ground(np) or nil
				if not p and #anchors > 0 then p = FromAnchor(anchors[math.random(#anchors)]) end
			end
			if p and FarEnough(p, minPly, existing) then return p end
		end
	end

	local function SpawnOne()
		local p = FindSpot()
		if not p then return false end
		local e = ents.Create(CLASS)
		if not IsValid(e) then return false end
		e:SetPos(p + UP * LIFT)
		e:SetAngles(Angle(0, math.random(0, 359), 0))
		e:Spawn()
		return true
	end

	-- r22: лимит по умолчанию теперь 12; сохранённое старое значение 8 обновляем один раз
	timer.Simple(0, function()
		if file.Exists("hs2_r22_pumpkins.txt", "DATA") then return end
		file.Write("hs2_r22_pumpkins.txt", "1")
		if cv.max:GetString() == "8" then RunConsoleCommand("hs2_halloween_max", "12") end
	end)

	local lastActive, nextSpawn, burst = false, 0, 0

	timer.Create("HS2_PumpkinSpawner", 0.5, 0, function()
		local active = HS2_HalloweenOn() and RoundActive() -- r25: главный выключатель
		if not active then
			if lastActive then RemoveAll() end
			lastActive = false
			return
		end

		local now = CurTime()
		local max = math.max(0, math.floor(cv.max:GetFloat()))

		if not lastActive then
			lastActive = true
			RemoveAll()
			-- r22: в начале раунда сразу весь лимит (по умолчанию 12), дальше — как раньше
			local made, tries = 0, 0
			while made < max and tries < max * 4 do
				tries = tries + 1
				if SpawnOne() then made = made + 1 end
			end
			burst = 0
			nextSpawn = now + math.max(2, cv.int:GetFloat())
			return
		end

		if now < nextSpawn then return end

		if #Pumpkins() >= max then
			nextSpawn = now + 1
			return
		end

		local ok = SpawnOne()
		if burst > 0 then
			burst = burst - 1
			nextSpawn = now + 0.4
		else
			nextSpawn = now + (ok and math.max(2, cv.int:GetFloat()) or 3)
		end
	end)

	-- счётчик конфет для HUD/магазина сразу после входа
	hook.Add("PlayerInitialSpawn", "HS2_CandyNW", function(ply)
		timer.Simple(3, function()
			if not IsValid(ply) or not (HS2 and HS2.GetProfile) or not HS2_HalloweenOn() then return end
			local p = HS2.GetProfile(ply)
			ply:SetNWInt("HS2_Candy", math.floor(tonumber(istable(p) and p.candy) or 0))
		end)
	end)
end

-- КЛИЕНТ: свет и всплывающая надпись --------------------------------------------
if CLIENT then
	HS2_PUMPKINS = HS2_PUMPKINS or {}

	-- настоящий свет только у 3 ближайших тыкв (динамический свет дорогой)
	hook.Add("Think", "HS2_PumpkinLights", function()
		if not next(HS2_PUMPKINS) then return end
		local eye = EyePos()
		local first, second, third
		local d1, d2, d3 = 1600 * 1600, 1600 * 1600, 1600 * 1600
		for e in pairs(HS2_PUMPKINS) do
			if not IsValid(e) then
				HS2_PUMPKINS[e] = nil
			elseif not e:IsDormant() then
				local d = e:GetPos():DistToSqr(eye)
				if d < d1 then
					first, second, third = e, first, second
					d1, d2, d3 = d, d1, d2
				elseif d < d2 then
					second, third = e, second
					d2, d3 = d, d2
				elseif d < d3 then
					third, d3 = e, d
				end
			end
		end

		for i = 1, 3 do
			local e = select(i, first, second, third)
			if not e then break end
			local dl = DynamicLight(e:EntIndex() + 7400)
			if dl then
				dl.pos = e:GetPos() + Vector(0, 0, 10)
				dl.r, dl.g, dl.b = 255, 128, 28
				dl.brightness = 2
				dl.Decay = 800
				dl.Size = 230
				dl.DieTime = CurTime() + 0.3
			end
		end
	end)

	local toast
	net.Receive("HS2_PumpkinTaken", function()
		toast = { t = RealTime(), candy = net.ReadUInt(8), money = net.ReadUInt(16), total = net.ReadUInt(24) }
	end)

 -- русская плюрализация: 1 конфета / 2 конфеты / 5 конфет
function Plural(n, one, few, many)
 	n = math.abs(math.floor(tonumber(n) or 0))
 	local a, b = n % 10, n % 100
 	if a == 1 and b ~= 11 then return one end
 	if a >= 2 and a <= 4 and (b < 12 or b > 14) then return few end
 	return many
 end
 
 local function PluralPT(n) return n == 1 and "" or "s" end
 local function PluralEN(n) return n == 1 and "" or "s" end
 local function PluralES(n) return n == 1 and "" or "s" end


	hook.Add("HUDPaint", "HS2_PumpkinToast", function()
		if not toast then return end
		if not HS2_HalloweenOn() then toast = nil return end -- r25: ивент выключен
		local age = RealTime() - toast.t
		if age > 2.8 then toast = nil return end
		local a = math.Clamp(math.min(age / 0.15, (2.8 - age) / 0.6), 0, 1)

 	local lang = HS2_LangOf and HS2_LangOf() or "ru"
	
		local text
		if lang == "ru" then
			text = "+" .. toast.candy .. " " .. Plural(toast.candy, "конфета", "конфеты", "конфет") .. " · всего " .. toast.total
			if toast.money > 0 then text = text .. " · +" .. toast.money .. " " .. Plural(toast.money, "монета", "монеты", "монет") end
		elseif lang == "pt" then
			local pc = PluralPT(toast.candy)
			text = "+" .. toast.candy .. " doce" .. pc .. " · total " .. toast.total
			if toast.money > 0 then text = text .. " · +" .. toast.money .. " moeda" .. PluralPT(toast.money) end
		elseif lang == "es" then
			text = "+" .. toast.candy .. " dulce" .. PluralES(toast.candy) .. " · total " .. toast.total
			if toast.money > 0 then text = text .. " · +" .. toast.money .. " moneda" .. PluralES(toast.money) end
		else
			text = "+" .. toast.candy .. " candy" .. PluralEN(toast.candy) .. " · total " .. toast.total
			if toast.money > 0 then text = text .. " · +" .. toast.money .. " coin" .. PluralEN(toast.money) end
		end

		if HS2_ShowToast then HS2_ShowToast(text, 3, 2.8) end
		toast = nil
	end)
end
