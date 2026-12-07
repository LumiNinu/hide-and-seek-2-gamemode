--[[ ===== HS2 PILL BAN: запрет пилл паков из P-меню (вкладка «Запрет пилл паков») =====
     * Список запретов хранится на сервере в sv.db (таблица hs2_pill_bans) и переживает рестарт.
     * Менять может только суперадмин, всё проверяется на сервере.
     * Запрет действует сразу: рассылается всем клиентам, пилл нельзя купить/выбрать/применить
       (обёртка над pk_pills.apply ловит и режим, и спавн-меню, и морфган/ворлд-энтити),
       киллер в запрещённом пилле переключается на киллера по умолчанию, остальные выходят из пилла.
     * Возврат: каждый, у кого куплен персонаж с этим пиллом (в сети или нет), получает ПОЛНУЮ цену,
       персонаж у него удаляется (повторный запрет ничего не вернёт). Офлайн-игрокам деньги
       сразу пишутся в сохранение, сообщение показывается при следующем входе.
     * Снятие запрета персонажей не возвращает и деньги не забирает — купить можно заново.
     * Пилл киллера по умолчанию запретить нельзя: без пилла киллер не может ловить выживших. ]]

HS2 = HS2 or {}
HS2_PillBans = HS2_PillBans or {}

function HS2.IsPillBanned(pill)
	return isstring(pill) and HS2_PillBans[pill] == true
end

-- персонаж из магазина недоступен, если запрещён его пилл
function HS2.IsCharBanned(charID)
	local c = HS2_CHARACTERS and HS2_CHARACTERS[charID]
	return c ~= nil and HS2.IsPillBanned(c.pill)
end

-- пилл киллера по умолчанию — запасной вариант для всех, его не запрещаем
function HS2.IsPillBanLocked(pill)
	local def = HS2_CHARACTERS and HS2_CHARACTERS[HS2.CHAR_KILLER or "killer_default"]
	return def ~= nil and def.pill == pill
end

if SERVER then
	util.AddNetworkString("HS2_PillBans")
	util.AddNetworkString("HS2_PillBanReq")
	util.AddNetworkString("HS2_PillBanList")
	util.AddNetworkString("HS2_PillBanSet")

	sql.Query("CREATE TABLE IF NOT EXISTS hs2_pill_bans (pill TEXT PRIMARY KEY)")
	-- сообщения о возврате для тех, кто был не в сети (деньги уже начислены в hs2_players)
	sql.Query("CREATE TABLE IF NOT EXISTS hs2_pill_refunds (steamid TEXT, name TEXT, pill TEXT, amount INTEGER)")

	do
		local rows=HS2.SQLQuery("SELECT pill FROM hs2_pill_bans","load pill bans")

		if istable(rows) then
			for _, r in ipairs(rows) do
				if not HS2.IsPillBanLocked(r.pill) then
					HS2_PillBans[r.pill] = true
				end
			end
		end
	end

	local function SendBans(target)
		local list = {}

		for pill in pairs(HS2_PillBans) do
			table.insert(list, pill)
		end

		net.Start("HS2_PillBans")
		net.WriteUInt(#list, 12)

		for _, pill in ipairs(list) do
			net.WriteString(pill)
		end

		if target then net.Send(target) else net.Broadcast() end
	end

	-- персонажи магазина с этим пиллом (только платные — бесплатным нечего возвращать)
	local function ShopCharsFor(pill)
		local out = {}

		for id, c in pairs(HS2_CHARACTERS or {}) do
			if c.pill == pill and (tonumber(c.price) or 0) > 0 then
				out[id] = c
			end
		end

		return out
	end

	-- снять с профиля купленных персонажей с пиллом; вернуть список { name, amount }
	local function RefundLoadout(owned, equipped, chars)
		local got = {}

		for id, c in pairs(chars) do
			if owned[id] then
				owned[id] = nil
				table.insert(got, { name = c.name or id, amount = HS2_ItemPrice(id) })
			end

			if equipped and equipped.killer == id then
				equipped.killer = HS2.CHAR_KILLER
			end
		end

		return got
	end

	-- Stage cached and offline profiles, ban and notices in one transaction.
	-- Publish neither coins nor a ban until the database commits.
	local function RefundAll(pill)
		if HS2.RecordBlocked.bot_profiles or next(HS2.PendingLoads) then HS2.SQLError("pill ban","unloaded profiles; retry after recovery"); return nil end
		local chars=ShopCharsFor(pill)
		local stats={players=0,coins=0,offline=0}
		local online,cached,staged={}, {}, {}
		local bots=table.Copy(HS2.BotProfiles or {})
		local botChanged=false
		if next(chars) then
			for _,ply in ipairs(player.GetAll()) do
				local key=HS2.ProfileKey(ply)
				local profile=HS2.GetProfile(ply)
				if not key or profile.HS2_LoadFailed then
					HS2.SQLError("pill ban","wait until all online profiles are loaded")
					return nil
				end
				online[key]=ply
			end
			for sid,profile in pairs(HS2.Profiles or {}) do
				if profile.HS2_LoadFailed then return nil end
				cached[profile.HS2_DBKey or sid]=true
				local copy=table.Copy(profile)
				local before=copy.equipped.killer
				local got=RefundLoadout(copy.owned,copy.equipped,chars)
				if #got>0 or before~=copy.equipped.killer then
					for _,g in ipairs(got) do copy.money=copy.money+g.amount end
					staged[#staged+1]={sid=sid,profile=copy,got=got,ply=online[sid]}
				end
			end
			-- Copy bots after GetProfile has initialized all connected bots.
			bots=table.Copy(HS2.BotProfiles or {})
			for sid,profile in pairs(bots) do
				local before=profile.equipped.killer
				local got=RefundLoadout(profile.owned,profile.equipped,chars)
				if #got>0 or before~=profile.equipped.killer then
					for _,g in ipairs(got) do profile.money=profile.money+g.amount end
					staged[#staged+1]={sid=sid,profile=profile,got=got,ply=online[sid],bot=true}
					botChanged=true
				end
			end
		end
		local function notice(sid,g)
			return HS2.SQLWrite("INSERT INTO hs2_pill_refunds (steamid,name,pill,amount) VALUES ("..sql.SQLStr(sid)..", "..sql.SQLStr(g.name)..", "..sql.SQLStr(pill)..", "..g.amount..")","refund notice")
		end
		local function count(got,offline)
			if #got==0 then return end
			stats.players=stats.players+1
			if offline then stats.offline=stats.offline+1 end
			for _,g in ipairs(got) do stats.coins=stats.coins+g.amount end
		end
		local ok=HS2.SQLAtomic("pill ban refund",function()
			if not HS2.SQLWrite("INSERT OR REPLACE INTO hs2_pill_bans (pill) VALUES ("..sql.SQLStr(pill)..")","pill ban") then return false end
			if not next(chars) then return true end
			for _,entry in ipairs(staged) do
				if not entry.bot then
					if not HS2.WriteProfileByKey(entry.sid,entry.profile) then return false end
					if not IsValid(entry.ply) then
						for _,g in ipairs(entry.got) do if not notice(entry.sid,g) then return false end end
					end
				end
				count(entry.got,not IsValid(entry.ply))
			end
			if botChanged then
				local json=HS2.SQLJSON(bots,"bot refunds")
				if not json or not HS2.SQLWrite("INSERT OR REPLACE INTO hs2_records (key,value) VALUES ('bot_profiles',"..sql.SQLStr(json)..")","bot refunds") then return false end
			end
			local rows=HS2.SQLQuery("SELECT steamid,money,loadout FROM hs2_players","refund scan")
			if rows==false then return false end
			for _,r in ipairs(rows or {}) do
				if not cached[r.steamid] then
					local raw=r.loadout
					local loadout=util.JSONToTable(raw or "")
					if raw and raw~="" and raw~="NULL" and not istable(loadout) then
						return HS2.SQLError("refund scan","invalid loadout for "..r.steamid)
					end
					if istable(loadout) and istable(loadout.owned) then
						local equipped=istable(loadout.equipped) and loadout.equipped or nil
						local before=equipped and equipped.killer
						local got=RefundLoadout(loadout.owned,equipped,chars)
						if #got>0 or (equipped and before~=equipped.killer) then
							local money=math.floor(tonumber(r.money) or 0)
							for _,g in ipairs(got) do
								money=money+g.amount
								if not notice(r.steamid,g) then return false end
							end
							local json=HS2.SQLJSON(loadout,"offline refund")
							if not json or not HS2.SQLWrite("UPDATE hs2_players SET money = "..money..", loadout = "..sql.SQLStr(json).." WHERE steamid = "..sql.SQLStr(r.steamid),"offline refund") then return false end
							count(got,true)
						end
					end
				end
			end
			return true
		end)
		if not ok then return nil end
		if botChanged then HS2.BotProfiles=bots; HS2.RecordRetry.bot_profiles=nil end
		for _,entry in ipairs(staged) do
			if not entry.bot then
				HS2.Profiles[entry.sid]=entry.profile
				HS2.ProfileRetry[entry.sid]=nil
				if not IsValid(entry.ply) then HS2.Profiles[entry.sid]=nil end
			end
			if IsValid(entry.ply) then
				HS2.SyncNW(entry.ply)
				for _,g in ipairs(entry.got) do entry.ply:ChatPrint("[HS2] "..HS2_T(entry.ply,"msg_pill_refund",pill,g.amount,g.name)) end
			end
		end
		return stats
	end

	-- вытащить игрока из запрещённого пилла, не ломая раунд
	local function Eject(ply)
		if (ply.HS2_PillBanEjectAt or 0) > CurTime() then return end
		ply.HS2_PillBanEjectAt = CurTime() + 3

		if HS2.GetState() == HS2.State.ACTIVE and ply:Alive() and ply:Team() == TEAM_HS_KILLER then
			-- тихий SetKiller: без телепорта, пилл берётся заново через GetKillerPillType (уже разрешённый)
			local stam = ply.HS2_Stamina

			HS2.SetKiller(ply, true)

			if stam then
				ply.HS2_Stamina = math.min(stam, ply.HS2_MaxStamina or stam)
				ply:SetNWFloat("HS2_Stamina", ply.HS2_Stamina)
			end

			ply:ChatPrint("[HS2] " .. HS2_T(ply, "msg_pill_killer_swapped"))
		else
			HS2.RestorePill(ply)
			ply:ChatPrint("[HS2] " .. HS2_T(ply, "msg_pill_banned_use"))
		end
	end

	-- форма пилла, в котором игрок реально сидит (HS2.GetPillEnt отсекает висячий мэппинг)
	local function MappedForm(ply)
		local ent = HS2.GetPillEnt(ply)

		if not IsValid(ent) then return nil end
		if isfunction(ent.GetPillForm) then return ent:GetPillForm() end

		return ent.formTable and ent.formTable.name or nil
	end

	local function EjectBanned()
		for _, ply in ipairs(player.GetAll()) do
			if HS2.IsPillBanned(MappedForm(ply)) then
				Eject(ply)
			end
		end
	end

	-- только пиллы, которые реально использует режим (pill у персонажей в characters.lua);
	-- остальные зарегистрированные пиллы в списке не показываются и через сеть не меняются
	local function Catalog()
		local list, seen = {}, {}

		local function Add(pill, name, group, price, shop)
			if not isstring(pill) or pill == "" then return end

			local e = seen[pill]

			if e then
				-- один пилл у нескольких персонажей магазина: имена через запятую, цена — сумма
				if shop then
					e.price = e.price + price
					e.name = e.name .. ", " .. name
				end

				return
			end

			e = { pill = pill, name = name or pill, group = group, price = price or 0, shop = shop == true, locked = HS2.IsPillBanLocked(pill) }
			seen[pill] = e
			table.insert(list, e)
		end

		for id, c in pairs(HS2_CHARACTERS or {}) do
			if c.pill then
				Add(c.pill, c.name, "shop", HS2_ItemPrice(id), true)
			end
		end

		table.sort(list, function(a, b)
			if a.shop ~= b.shop then return a.shop end
			if a.group ~= b.group then return tostring(a.group) < tostring(b.group) end
			return tostring(a.name) < tostring(b.name)
		end)

		return list, seen
	end

	local function KnownPill(pill)
		local _, seen = Catalog()

		return seen[pill] ~= nil
	end

	function HS2.SetPillBan(admin, pill, on)
		if HS2.IsPillBanLocked(pill) then
			HS2.NotifyAdmin(admin, "msg_pill_ban_locked", pill)
			return
		end

		if on == HS2.IsPillBanned(pill) then return end

		local st
		if on then
			st=RefundAll(pill)
			if not st then HS2.SQLNotify(admin); return end
			HS2_PillBans[pill]=true
		else
			if not HS2.SQLAtomic("remove pill ban",function()
				return HS2.SQLWrite("DELETE FROM hs2_pill_bans WHERE pill = "..sql.SQLStr(pill),"remove pill ban")
			end) then HS2.SQLNotify(admin); return end
			HS2_PillBans[pill]=nil
		end
		SendBans()
		if on then
			EjectBanned()
			HS2.NotifyAdmin(admin, "msg_pill_ban_on", pill, st.players, st.coins, st.offline)
		else
			HS2.NotifyAdmin(admin, "msg_pill_ban_off", pill)
		end
	end

	HS2.NetReceive("HS2_PillBanReq", 1, 3, function(len, ply)
		if not IsValid(ply) or not ply:IsSuperAdmin() then return end

		local list = Catalog()

		net.Start("HS2_PillBanList")
		net.WriteTable(list)
		net.Send(ply)
	end)

	net.Receive("HS2_PillBanSet", function(len, ply)
		if not IsValid(ply) or not ply:IsSuperAdmin() then return end
		if (ply.HS2_PillBanNext or 0) > CurTime() then return end

		ply.HS2_PillBanNext = CurTime() + 0.25

		local pill = net.ReadString()
		local on = net.ReadBool()

		if pill == "" or #pill > 128 or not KnownPill(pill) then return end

		HS2.SetPillBan(ply, pill, on)
	end)

	-- обёртка над pk_pills.apply: внутри модуля apply ищется через таблицу pk_pills,
	-- поэтому сюда попадают и pk_pill_apply (спавн-меню), и форс на спавне, и морфган, и режим
	-- Свои обёртки apply за всё время работы сервера (таблица глобальная — переживает автообновление).
	-- Раньше после сохранения файлов Patch() принимал прошлую обёртку за «оригинал» apply: обёртка вызывала
	-- саму себя по кругу, и игра намертво зависала на первой выдаче пилла (старт раунда).
	HS2_PillBanWrappers = HS2_PillBanWrappers or setmetatable({}, { __mode = "k" })

	local function IsOurWrapper(fn)
		if not isfunction(fn) then return false end
		if HS2_PillBanWrappers[fn] then return true end
		-- обёртка из версии файла до исправления (в таблицу не попадала): узнаём по файлу, где она объявлена
		local info = debug.getinfo(fn, "S")
		return info ~= nil and isstring(info.short_src) and string.find(info.short_src, "hs2_pillban", 1, true) ~= nil
	end

	function HS2_PillBanApply(ply, name, ...)
		if HS2.IsPillBanned(name) then
			if IsValid(ply) and ply:IsPlayer() then
				ply:ChatPrint("[HS2] " .. HS2_T(ply, "msg_pill_banned_use"))
			end

			return
		end

		local orig = HS2_PillBanOrigApply
		if not isfunction(orig) or IsOurWrapper(orig) then
			-- исходный apply потерян (только на сервере, где уже было зависание): не зацикливаемся
			ErrorNoHalt("[HS2] Выдача пиллов: исходная функция потеряна — перезапустите карту (changelevel)\n")
			return
		end

		return orig(ply, name, ...)
	end

	HS2_PillBanWrappers[HS2_PillBanApply] = true

	local function Patch()
		if not (pk_pills and isfunction(pk_pills.apply)) then return end
		if pk_pills.apply == HS2_PillBanApply then return end

		-- в apply уже наша прошлая обёртка: оригинал не перезаписываем (он запомнен раньше)
		if not IsOurWrapper(pk_pills.apply) then
			HS2_PillBanOrigApply = pk_pills.apply
		end
		pk_pills.apply = HS2_PillBanApply
	end

	hook.Add("InitPostEntity", "HS2_PillBanPatch", Patch)
	timer.Create("HS2_PillBanPatch", 10, 0, Patch)
	Patch()

	-- страховка: пилл, применённый в обход apply, всё равно снимается
	timer.Create("HS2_PillBanSweep", 2, 0, function()
		if next(HS2_PillBans) then EjectBanned() end
	end)

	hook.Add("PlayerInitialSpawn", "HS2_PillBanJoin", function(ply)
		timer.Simple(1, function()
			if IsValid(ply) then SendBans(ply) end
		end)

		-- возвраты, начисленные пока игрок был не в сети: показываем, когда чат уже виден
		timer.Simple(6, function()
			if not IsValid(ply) then return end

			local sid = sql.SQLStr(ply:SteamID64() or "")
			local rows = sql.Query("SELECT name, pill, amount FROM hs2_pill_refunds WHERE steamid = " .. sid)

			if not istable(rows) then return end

			for _, r in ipairs(rows) do
				ply:ChatPrint("[HS2] " .. HS2_T(ply, "msg_pill_refund", r.pill, r.amount, r.name))
			end

			sql.Query("DELETE FROM hs2_pill_refunds WHERE steamid = " .. sid)
		end)
	end)
end

if CLIENT then
	HS2_PillBanRows = HS2_PillBanRows or {}

	net.Receive("HS2_PillBans", function()
		local set = {}

		for _ = 1, net.ReadUInt(12) do
			set[net.ReadString()] = true
		end

		HS2_PillBans = set

		for pill, box in pairs(HS2_PillBanRows) do
			if IsValid(box) then box:SetChecked(set[pill] == true) else HS2_PillBanRows[pill] = nil end
		end

		-- открытое меню (O) перестраивает списки персонажей/магазина
		if IsValid(HS2_MenuFrame) then
			net.Start("HS2_MenuRequest")
			net.SendToServer()
		end

		-- окно персонажей/магазина/эмоций (hs2_charmenu.lua)
		if HS2_CharMenu and IsValid(HS2_CharMenu.frame) and HS2_CharMenuRequest then HS2_CharMenuRequest() end
	end)

	-- вкладка P-меню; оформление как у «Настроек сервера»
	function HS2_BuildPillBanTab(scroll)
		local TIP_SHOP = HS2_TR(
			"Запретить пилл: персонажа с ним нельзя купить, выбрать и использовать.\n"
			.. "Всем, кто его купил, сразу вернётся полная цена (%s монет) — и тем, кто сейчас не в сети.\n"
			.. "Персонаж у них пропадёт. Киллер в этом пилле прямо в раунде станет киллером по умолчанию.\n"
			.. "Снятие запрета персонажа не возвращает и деньги не забирает.",
			"Ban this pill to prevent players from buying, selecting or using its character.\n"
			.. "All owners immediately get the full price back (%s coins), including offline players.\n"
			.. "Owners lose the character. Any killer using it switches to the default killer during the round.\n"
			.. "Lifting the ban keeps the refund and does not restore the character.",
			"Proíba esta pílula para impedir que os jogadores comprem, selecionem ou usem o personagem.\n"
			.. "Todos os donos recebem o preço integral de volta (%s moedas), mesmo que estejam offline.\n"
			.. "Os donos perdem o personagem. Quem estiver usando esta pílula muda para o assassino padrão durante a rodada.\n"
			.. "Suspender a proibição mantém o reembolso e não devolve o personagem.",
			"Prohíbe esta píldora para impedir que se compre, elija o use su personaje.\n"
			.. "Todos sus propietarios reciben de inmediato el precio íntegro (%s monedas), incluso si están desconectados.\n"
			.. "Los propietarios pierden el personaje. Si un asesino lo está usando, pasa al asesino predeterminado durante la ronda.\n"
			.. "Al levantar la prohibición, se conserva el reembolso y el personaje sigue sin estar disponible para su anterior dueño.")
		local TIP_PACK = HS2_TR(
			"Запретить пилл: его нельзя применить ни через режим, ни через спавн-меню.\n"
			.. "Кто сейчас в этом пилле — выйдет из него. Пилла нет в магазине, возвращать нечего.",
			"Prohibits this pill in the mode and in the spawn menu.\n"
			.. "Anyone using it will leave it. This pill is unavailable in the shop, so there is no refund.",
			"Proíbe esta pílula no modo e no menu de criação.\n"
			.. "Quem estiver usando esta pílula sai dela. Como ela não está na loja, não há reembolso.",
			"Prohíbe esta píldora en el modo y en el menú de creación.\n"
			.. "Quien la esté usando sale de ella. Como la píldora no está en la tienda, no hay reembolso.")
		local TIP_LOCKED = HS2_TR(
			"Пилл киллера по умолчанию запретить нельзя:\nбез него киллер не сможет ловить выживших.",
			"The default killer pill cannot be banned.\nThe killer needs it to catch survivors.",
			"A pílula do assassino padrão não pode ser proibida.\nO assassino precisa dela para capturar sobreviventes.",
			"La píldora del asesino predeterminado no se puede prohibir.\nEl asesino la necesita para atrapar a los supervivientes.")

		HS2_PillBanRows = {}

		local head = vgui.Create("DPanel", scroll)
		head:Dock(TOP)
		head:DockMargin(6, 6, 6, 3)
		head:SetTall(34)
		head.Paint = function(self, w, h)
			surface.SetDrawColor(45, 45, 52, 255)
			surface.DrawRect(0, 0, w, h)
		end

		local find = vgui.Create("DTextEntry", head)
		find:Dock(FILL)
		find:DockMargin(8, 5, 8, 5)
		find:SetPlaceholderText(HS2_TR("Поиск пилла: имя или тип…", "Find pill: name or type…", "Procurar pílula: nome ou tipo…"))
		find:SetTooltip(HS2_TR("Фильтр списка по имени персонажа/пилла или его типу",
			"Filter list by character/pill name or type",
			"Filtrar lista pelo nome do personagem/pílula ou tipo"))
		HS2_MakeEntryTypable(find)

		local wait = vgui.Create("DLabel", scroll)
		wait:Dock(TOP)
		wait:DockMargin(8, 12, 8, 2)
		wait:SetText(HS2_TR("Загрузка списка пиллов…", "Loading pills…", "Carregando lista de pílulas…"))
		wait:SetFont("HS2_ScoreSmall")
		wait:SetTextColor(Color(160, 160, 160))

		local rows = {}

		local function Group(label)
			local g = vgui.Create("DLabel", scroll)
			g:Dock(TOP)
			g:DockMargin(8, 12, 8, 2)
			g:SetText(label)
			g:SetFont(HS2_UI.fontSmall)
			g:SetTextColor(Color(255, 255, 255))
			g:SetTall(24)
			g.Paint = function(self, w, h)
				surface.SetDrawColor(120, 200, 255, 60)
				surface.DrawRect(0, h - 1, w, 1)
			end
			return g
		end

		local function Send(pill, on)
			net.Start("HS2_PillBanSet")
			net.WriteString(pill)
			net.WriteBool(on)
			net.SendToServer()
		end

		local function Row(e)
			local row = vgui.Create("DPanel", scroll)
			row:Dock(TOP)
			row:DockMargin(6, 3, 6, 3)
			row:SetTall(30)
			row.Paint = function(self, w, h)
				local banned = HS2.IsPillBanned(e.pill)
				surface.SetDrawColor(banned and 62 or 45, 45, banned and 48 or 52, 255)
				surface.DrawRect(0, 0, w, h)
			end

			local box = vgui.Create("DCheckBox", row)
			box:Dock(RIGHT)
			box:DockMargin(0, 5, 8, 5)
			box:SetSize(20, 20)
			box:SetChecked(HS2.IsPillBanned(e.pill))
			box:SetEnabled(not e.locked)
			box.Paint = function(self, w, h)
				draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 26, 255))
				surface.SetDrawColor(90, 90, 100, 255)
				surface.DrawOutlinedRect(0, 0, w, h, 1)

				if self:GetChecked() then
					draw.RoundedBox(3, 4, 4, w - 8, h - 8, Color(230, 90, 90))
				elseif e.locked then
					draw.RoundedBox(3, 4, 4, w - 8, h - 8, Color(70, 70, 80))
				end
			end

			-- галочка ставится только ответом сервера (HS2_PillBans), не локально
			box.OnChange = function(self, v)
				self:SetChecked(not v)
				HS2_PlayUISound("click")

				if v and e.shop and e.price > 0 then
					Derma_Query(string.format(HS2_TR(
							"Запретить «%s» (%s)?\nВсем владельцам вернётся %s монет, персонаж у них пропадёт.",
							"Ban \"%s\" (%s)?\nAll owners get back %s coins, they lose the character.",
							"Proibir «%s» (%s)?\nOs donos perdem o personagem e recebem %s moedas de volta.",
							"¿Prohibir «%s» (%s)?\nLos propietarios pierden el personaje y reciben %s monedas."
						), e.name, e.pill, e.price),
						HS2_TR("Запрет пилла", "Pill ban", "Proibição de pílula"),
						HS2_TR("Запретить", "Ban", "Proibir"), function() Send(e.pill, true) end,
						HS2_TR("Отмена", "Cancel", "Cancelar"))
				else
					Send(e.pill, v)
				end
			end

			local text = e.name .. "   ·   " .. e.pill
			if e.shop and e.price > 0 then text = text .. "   ·   " .. e.price .. HS2_TR(" монет", " coins", " moedas") end

			local lbl = vgui.Create("DLabel", row)
			lbl:Dock(FILL)
			lbl:DockMargin(8, 0, 4, 0)
			lbl:SetText(text)
			lbl:SetFont("HS2_ScoreSmall")
			lbl:SetTextColor(e.locked and Color(150, 150, 150) or Color(235, 235, 235))

			local tip = e.locked and TIP_LOCKED or (e.shop and string.format(TIP_SHOP, e.price) or TIP_PACK)
			row:SetTooltip(tip)
			for _, c in ipairs(row:GetChildren()) do c:SetTooltip(tip) end

			HS2_PillBanRows[e.pill] = box
			row.hs2_find = string.lower(e.name .. " " .. e.pill)

			return row
		end

		function find:OnChange()
			local q = string.lower(string.Trim(self:GetValue() or ""))

			for _, r in ipairs(rows) do
				if IsValid(r) then r:SetVisible(q == "" or (r.hs2_find and string.find(r.hs2_find, q, 1, true)) ~= nil) end
			end

			scroll:InvalidateLayout()
		end

		net.Receive("HS2_PillBanList", function()
			local list = net.ReadTable() or {}

			if not IsValid(scroll) then return end
			if IsValid(wait) then wait:Remove() end

			local group = nil

			for _, e in ipairs(list) do
				local g = HS2_TR("Пиллы персонажей режима", "Gamemode character pills", "Pílulas de personagens do modo")

				if g ~= group then
					group = g
					Group(g)
				end

				table.insert(rows, Row(e))
			end

			if #list == 0 then
				Group(HS2_TR("Пиллы не найдены: ни у одного персонажа в characters.lua нет pill", "No pills: no character in characters.lua has a pill", "Nenhuma pílula: nenhum personagem em characters.lua tem pill"))
			end
		end)

		net.Start("HS2_PillBanReq")
		net.SendToServer()
	end
end
