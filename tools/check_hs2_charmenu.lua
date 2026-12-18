-- Lua 5.1, from the repository root. Runs the actual client script with a
-- minimal VGUI substitute. No network, GMod installation or player data needed.
local function noop() end
local function yes() return true end
local function isTable(t) return type(t) == "table" end
local function hasValue(t, v)
	for _, x in ipairs(t) do if x == v then return true end end
	return false
end

local function panel()
	local p = { rows = {}, btnGrip = {} }
	function p:Clear() self.rows = {} end
	function p:Remove() self.removed = true end
	function p:GetVBar() return panel() end
	function p:GetWide() return 320 end
	function p:GetTall() return 24 end
	function p:Add(class)
		local row = panel()
		if class == "DButton" then self.rows[#self.rows + 1] = row end
		return row
	end
	return setmetatable(p, { __index = function(_, k)
		if k:match("^Set") or k:match("^Dock") or k == "Center" or k == "ShowCloseButton" or k == "MakePopup" then return noop end
	end })
end

local packet, receives, halloween = nil, {}, false
local env = {
	CLIENT = true, SERVER = false, HS2_DEFAULTS = {}, HS2_EMOTE_SLOTS = 8,
	HS2 = {EmotePreview = { Active = noop, Stop = noop }},
	HS2_CHARACTERS = {
		Michael_Myers = { name = "Michael Myers", role = "killer", eventOnly = true, candyCost = true, price = 1000, model = "myers" },
		normal = { name = "Normal", role = "killer", model = "normal" },
		survivor_default = { name = "Runner", role = "survivor", model = "runner" },
	},
	HS2_EMOTES = {{ id = "hello" }}, HS2_EMOTE_BY_ID = {hello = { id = "hello" }},
	HS2_HalloweenOn = function() return halloween end,
	HS2_CVN = function(_, def) return def end, HS2_CharName = function(c) return c.name end,
	HS2_EmoteName = function(e) return e.id end, HS2_PreviewSetup = noop,
	LocalPlayer = function() return { GetModel = function() return "player" end } end,
	IsValid = function(p) return isTable(p) and not p.removed end,
	ScrW = function() return 1280 end, ScrH = function() return 720 end,
	CreateConVar = noop, GetConVar = noop, istable = isTable, Color = function() return {} end,
	bit = {bor = noop}, vgui = {Create = panel}, util = {IsValidModel = yes},
	surface = {CreateFont = noop, SetFont = noop, GetTextSize = function(s) return #s * 8, 18 end},
	net = {Receive = function(k, f) receives[k] = f end, Start = noop, SendToServer = noop, ReadTable = function() return packet end},
	hook = {Add = noop}, concommand = {Add = noop},
	math = setmetatable({Clamp = function(x, lo, hi) return math.max(lo, math.min(hi, x)) end}, {__index = math}),
	table = setmetatable({HasValue = hasValue}, {__index = table}),
}
setmetatable(env, {__index = _G})
local file = "gamemodes/hideandseek2/gamemode/hs2_charmenu.lua"
local loadMenu = assert(loadfile(file))
setfenv(loadMenu, env)
loadMenu()
local cm = env.HS2_CharMenu
local function open(tab, count)
	env.HS2_OpenCharMenu(tab)
	assert(#cm.list.rows == count, tab .. " before data")
	receives.HS2_CharMenuData()
	assert(#cm.list.rows == count, tab .. " after data")
end

-- The client opens the menu before the server replies. With Halloween off
-- the unowned character must be hidden in both the roster and the shop.
open("killer", 1)
open("shop", 3)
packet = {owned = {}, emotes = {}, wheel = {}}
open("killer", 1)
open("survivor", 1)
open("emote", 1)
open("shop", 3)
halloween = true
open("shop", 4)
open("killer", 2)
halloween = false
packet.owned.Michael_Myers = true
open("killer", 2)
cm.list.rows[2].DoClick()
assert(cm.sel.killer == "Michael_Myers")
open("shop", 3)
packet.owned.normal, packet.owned.survivor_default, packet.emotes.hello = true, true, true
receives.HS2_CharMenuData()
assert(#cm.list.rows == 0 and not cm.sel.shop)
assert(rawget(env, "Owned") == nil)
print("HS2 character menu OK")

-- Initial sync should send once whether the client request or the server
-- fallback fires first. Explicit requests after the cooldown must still work.
local callbacks, timers, messages, now = {}, {}, 0, 0
local function runDelayed()
	local f = table.remove(timers, 1)
	assert(f)
	f()
end
env.hook.Add = function(_, id, f) callbacks[id] = f end
env.timer = {Simple = function(_, f) timers[#timers + 1] = f end}
env.net.SendToServer = function() messages = messages + 1 end
env.HS2_CharData = nil
loadMenu()
callbacks.HS2_CharMenuPrefetch()
runDelayed()
assert(messages == 1)
callbacks.HS2_CharMenuPrefetch()
receives.HS2_CharMenuData()
runDelayed()
assert(messages == 1)

env.SERVER, env.CLIENT = true, false
env.util.AddNetworkString = noop
env.CurTime = function() return now end
env.HS2.GetProfile = function() return {owned={}, equipped={}, chars={}} end
env.HS2.WheelSlot, env.HS2.EmoteOwned = noop, noop
env.net.WriteTable = noop
env.net.Send = function() messages = messages + 1 end
loadMenu()
messages = 0
local p = {IsBot = function() return false end}
callbacks.HS2_CharMenuData({IsBot = yes})
assert(#timers == 0)
callbacks.HS2_CharMenuData(p)
receives.HS2_CharMenuReq(0, p)
receives.HS2_CharMenuReq(0, p)
now = 4
runDelayed()
assert(messages == 1)
receives.HS2_CharMenuReq(0, p)
assert(messages == 2)
callbacks.HS2_CharMenuData({IsBot = p.IsBot})
runDelayed()
assert(messages == 3)
print("HS2 menu sync OK")
