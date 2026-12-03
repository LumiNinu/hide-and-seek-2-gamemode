--[[ HS2 NetGuard — защита сетевых сообщений от спама (ТОЛЬКО СЕРВЕР)

	HS2.NetReceive(name, rate, burst, fn)
		Регистрирует сообщение (util.AddNetworkString) и вешает приёмник с лимитом.
		rate  — сколько сообщений в секунду в среднем,
		burst — сколько можно прислать подряд (запас под быстрые клики в меню).
		Лишнее молча отбрасывается, нарушитель пишется в консоль сервера.

	HS2.NetAllow(ply, name, rate, burst) -> bool
		Та же проверка, если её нужно вызвать вручную внутри своего приёмника.

	Общий лимит на ВСЕ входящие сообщения игрока (включая аддоны):
		hs2_net_global_limit 200  — сообщений в секунду, 0 = выключить
		hs2_net_kick 0            — 1 = кикать за явный флуд, 0 = только лог

	Подключается в init.lua ДО include("shared.lua"), чтобы модули hs2_*.lua
	могли вызывать HS2.NetReceive при загрузке. Клиенту файл не отправляется.
]]

if not SERVER then return end

HS2 = HS2 or {}

local SysTime = SysTime
local IsValid = IsValid
local math_min = math.min
local string_format = string.format

local cvGlobal = CreateConVar("hs2_net_global_limit", "200", FCVAR_ARCHIVE, "HS2: max incoming net messages per second per player (0 = off)", 0, 5000)
local cvKick = CreateConVar("hs2_net_kick", "0", FCVAR_ARCHIVE, "HS2: kick players for net flood (0 = log only)", 0, 1)

local KICK_DROPS = 300   -- столько отброшено за окно -> явный флуд
local STRIKE_WINDOW = 10 -- сек
local LOG_EVERY = 5      -- сек между записями в лог про одного игрока

local C_TAG = Color(255, 90, 90)
local C_TXT = Color(230, 230, 230)

local buckets = {}       -- [ply][name] = { токены, время }
local globalBuckets = {} -- [ply] = { токены, время }
local strikes = {}       -- [ply] = { отброшено, начало окна, последний лог }

-- token bucket: токены копятся со скоростью rate, но не больше burst
local function Take(b, rate, burst, now)
	local tokens = math_min(burst, b[1] + (now - b[2]) * rate)
	b[2] = now

	if tokens < 1 then
		b[1] = tokens
		return false
	end

	b[1] = tokens - 1
	return true
end

local function Strike(ply, name, now)
	local s = strikes[ply]

	if not s then
		s = { 0, now, 0 }
		strikes[ply] = s
	elseif now - s[2] > STRIKE_WINDOW then
		s[1], s[2] = 0, now
	end

	s[1] = s[1] + 1

	if now - s[3] >= LOG_EVERY then
		s[3] = now
		MsgC(C_TAG, "[HS2 NetGuard] ", C_TXT, string_format("%s (%s) flood: %s, dropped %d in %ds\n", ply:Nick(), ply:SteamID(), name, s[1], STRIKE_WINDOW))
	end

	if s[1] >= KICK_DROPS and cvKick:GetBool() and not ply.HS2_NetKicked then
		ply.HS2_NetKicked = true
		ply:Kick("[HS2] Net flood")
	end
end

function HS2.NetAllow(ply, name, rate, burst)
	if not IsValid(ply) then return false end

	local now = SysTime()
	local list = buckets[ply]

	if not list then
		list = {}
		buckets[ply] = list
	end

	local b = list[name]

	if not b then
		b = { burst, now }
		list[name] = b
	end

	if Take(b, rate, burst, now) then return true end

	Strike(ply, name, now)
	return false
end

function HS2.NetReceive(name, rate, burst, fn)
	util.AddNetworkString(name)

	net.Receive(name, function(len, ply)
		if not HS2.NetAllow(ply, name, rate, burst) then return end
		fn(len, ply)
	end)
end

-- общий лимит; оригинал сохраняем один раз, чтобы автообновление Lua не обернуло его дважды
HS2.NetBaseIncoming = HS2.NetBaseIncoming or net.Incoming
local baseIncoming = HS2.NetBaseIncoming

function net.Incoming(len, ply)
	local limit = cvGlobal:GetFloat()

	if limit > 0 and IsValid(ply) then
		local now = SysTime()
		local g = globalBuckets[ply]

		if not g then
			g = { limit * 2, now }
			globalBuckets[ply] = g
		end

		if not Take(g, limit, limit * 2, now) then
			Strike(ply, "*", now)
			return
		end
	end

	return baseIncoming(len, ply)
end

hook.Add("PlayerDisconnected", "HS2_NetGuardCleanup", function(ply)
	buckets[ply] = nil
	globalBuckets[ply] = nil
	strikes[ply] = nil
end)
