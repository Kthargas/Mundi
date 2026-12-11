local ADDON, ns = ...

-- Boats, zeppelins and airships live on the world map, and their departure times in the tooltips.
--
-- The game doesn't tell addons where a ship is. But every ship sails the same round trip again and again,
-- so one moment in its trip is enough to know where it is at any time: Data/Ships.lua has each trip second
-- by second, and the clock for each one comes from
-- * a ride: a passenger passing one of the trip's trigger points at a ship's speed sets its clock, or
-- * other players: NauticusClassic (and its Forever fork) share their clocks over the addon channel
--   "NauticSync". Mundi asks there for the ships it doesn't know yet and takes the best answer. It only
--   asks: its own rides stay with you, so a mistake can never spread to other players' addons.
-- The clocks are saved per realm. Drawn like the docks: Mundi's own frames on Blizzard's canvas, no pins.
-- How the clocks are kept and shared follows NauticusClassic (MIT License, see Data/Ships.lua).
local S = {}
ns:RegisterModule("ships", S)
local L = ns.L

local PREFIX = "NauticSync"     -- NauticusClassic's; must match to hear its players
local CMD_KNOWN, DATA_VERSION = "KWN4", 4
local TICK = 0.8                -- seconds between two looks at the player's position (as Nauticus: speeds below are per tick)
local RIDE_SPEED = 17           -- yards per tick: faster than any mount, so the player is aboard
local TRIGGER_RANGE = 20        -- yards from a trigger point
local ASK_EVERY = 600           -- seconds between two questions for ships still unknown
local ICON_PX = 18

local function db() return ns.db.worldmap end

---------------------------------------------------------------------------
-- The trips
---------------------------------------------------------------------------
local routes = {}               -- [id] = { kind, faction, rtt, t = {}, c = {}, x = {}, y = {}, hide = {}, docks, triggers }
local byZone = {}               -- [uiMapID] = { id, ... }
local byDock = {}               -- [dock] = { { id, stop }, ... }

local function Load()
	for id, r in pairs(ns.SHIP_ROUTES or {}) do
		local route = { id = id, kind = r.kind, faction = r.faction, rtt = r.rtt, docks = r.docks, triggers = r.triggers,
			t = {}, c = {}, x = {}, y = {}, hide = {} }
		local p = r.points
		for k = 1, #p - 4, 5 do
			local n = #route.t + 1
			route.t[n], route.c[n], route.x[n], route.y[n], route.hide[n] = p[k], p[k + 1], p[k + 2], p[k + 3], p[k + 4] == 1
		end
		route.t[#route.t] = r.rtt   -- the last point closes the round trip
		routes[id] = route
		for _, mapID in ipairs(r.zones or {}) do
			byZone[mapID] = byZone[mapID] or {}
			tinsert(byZone[mapID], id)
		end
		for stop, d in ipairs(r.docks) do
			byDock[d[1]] = byDock[d[1]] or {}
			tinsert(byDock[d[1]], { id, stop })
		end
	end
end

---------------------------------------------------------------------------
-- Clocks: when (GetTime) each trip last started, saved per realm
---------------------------------------------------------------------------
local function Store()
	local root = ns.root
	root.ships = root.ships or {}
	local store = root.ships
	store.realms = store.realms or {}
	local realm = GetRealmName() or "?"
	store.realms[realm] = store.realms[realm] or {}
	return store, store.realms[realm]
end

-- seconds since the trip's start (any number of trips ago), boots, swaps; or nil
function S:Known(id)
	local _, clocks = Store()
	local k = clocks[id]
	if k and k.since then return GetTime() - k.since, k.boots or 0, k.swaps or 0 end
end

function S:SetKnown(id, age, boots, swaps)
	local store, clocks = Store()
	clocks[id] = { since = GetTime() - age, boots = boots, swaps = swaps, synced = time() }
	store.uptime, store.timestamp = GetTime(), time()
end

-- GetTime() counts from the computer's start. After a restart of the computer every saved start moves by
-- the jump between the two clocks (Nauticus calls these restarts "boots").
function S:CheckReboot()
	local store = Store()
	local now, wall = GetTime(), time()
	if store.uptime and store.timestamp then
		local drift = (wall - now) - (store.timestamp - store.uptime)
		if math.abs(drift) > 180 then
			for _, clocks in pairs(store.realms) do
				for id, k in pairs(clocks) do
					if k.since then
						k.since = k.since - drift
						k.boots = (k.boots or 0) + 1
						if now - k.since < 0 then clocks[id] = nil end
					end
				end
			end
		end
	end
	store.uptime, store.timestamp = now, wall
end

-- seconds into the current round trip, or nil
function S:Cycle(id)
	local age = self:Known(id)
	local route = routes[id]
	if not age or not route then return end
	return math.fmod(age, route.rtt)
end

-- where the ship is at that second of its trip: continent, x, y, hidden (crossing between maps)
local function At(route, cycle)
	local t = route.t
	if cycle <= t[1] then return route.c[1], route.x[1], route.y[1], false end
	local lo, hi = 1, #t
	while hi - lo > 1 do
		local mid = math.floor((lo + hi) / 2)
		if t[mid] <= cycle then lo = mid else hi = mid end
	end
	if route.hide[hi] or route.c[lo] ~= route.c[hi] then return nil, nil, nil, true end
	local f = (cycle - t[lo]) / math.max(t[hi] - t[lo], 0.001)
	return route.c[hi], route.x[lo] + (route.x[hi] - route.x[lo]) * f, route.y[lo] + (route.y[hi] - route.y[lo]) * f, false
end

-- seconds until `when` (a second of the trip) comes round again
local function Until(route, cycle, when)
	return math.fmod(when - cycle + route.rtt, route.rtt)
end

-- the stop the ship is at (docked), or the next one it comes to, with the seconds until it leaves / arrives
local function State(route, cycle)
	for stop, d in ipairs(route.docks) do
		if cycle >= d[2] and cycle < d[3] then return stop, true, d[3] - cycle end
	end
	local best, bestWait
	for stop, d in ipairs(route.docks) do
		local wait = Until(route, cycle, d[2])
		if not bestWait or wait < bestWait then best, bestWait = stop, wait end
	end
	return best, false, bestWait
end

local function Clock(seconds)
	seconds = math.max(0, math.floor(seconds + 0.5))
	return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

local function NextDock(route, stop)
	local d = route.docks[stop % #route.docks + 1]
	return d and d[1]
end

---------------------------------------------------------------------------
-- Tooltips
---------------------------------------------------------------------------
-- Lines for a dock's tooltip (Transports.lua): every ship from there with its departure time.
-- Returns true when it added them (then the dock's tooltip leaves out its own list).
function S:AddDockLines(dock)
	if not db().ships then return end
	local list = byDock[dock]
	if not list then return end
	local T = ns.transports
	for _, entry in ipairs(list) do
		local route, stop = routes[entry[1]], entry[2]
		local kind = L[T.KIND_TEXT[route.kind]] or ""
		local to = NextDock(route, stop)
		GameTooltip:AddLine(L.TR_TO:format(kind, to and T.DockName(to) or "?"), 1, 1, 1)
		local cycle = self:Cycle(route.id)
		if not cycle then
			-- without a clock only what never changes: how often it goes and how long the crossing takes
			local d, nextStop = route.docks[stop], route.docks[stop % #route.docks + 1]
			local crossing = nextStop and Until(route, d[3], nextStop[2])
			GameTooltip:AddLine("   " .. L.SHIP_EVERY:format(Clock(route.rtt), Clock(crossing or 0)), 0.6, 0.6, 0.6)
		else
			local d = route.docks[stop]
			if cycle >= d[2] and cycle < d[3] then
				GameTooltip:AddLine("   " .. L.SHIP_DOCKED:format(Clock(d[3] - cycle)), 0.2, 1, 0.2)
			else
				GameTooltip:AddLine("   " .. L.SHIP_ARRIVES:format(Clock(Until(route, cycle, d[2])), Clock(Until(route, cycle, d[3]))),
					1, 0.82, 0)
			end
		end
	end
	return true
end

local function ShipEnter(icon)
	local route = routes[icon.id]
	local cycle = route and S:Cycle(route.id)
	if not cycle then return end
	local T = ns.transports
	GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
	GameTooltip:AddLine(L[T.KIND_TEXT[route.kind]] or "", 1, 0.82, 0)
	local stop, docked, wait = State(route, cycle)
	local dock = route.docks[stop][1]
	if docked then
		GameTooltip:AddLine(L.SHIP_AT:format(T.DockName(dock)), 1, 1, 1)
		local to = NextDock(route, stop)
		GameTooltip:AddLine(L.SHIP_LEAVES:format(to and T.DockName(to) or "?", Clock(wait)), 0.2, 1, 0.2)
	else
		GameTooltip:AddLine(L.SHIP_BOUND:format(T.DockName(dock), Clock(wait)), 1, 1, 1)
	end
	GameTooltip:Show()
	icon.tick = 0
	icon:SetScript("OnUpdate", function(self, elapsed)
		self.tick = self.tick + elapsed
		if self.tick >= 0.5 then ShipEnter(self) end
	end)
end

local function ShipLeave(icon)
	icon:SetScript("OnUpdate", nil)
	GameTooltip:Hide()
end

-- shared with MinimapShips.lua
S.routes, S.At, S.State, S.Until, S.Clock, S.NextDock = routes, At, State, Until, Clock, NextDock
S.ShipEnter, S.ShipLeave = ShipEnter, ShipLeave

---------------------------------------------------------------------------
-- On the world map
---------------------------------------------------------------------------
function S:CreateFrames()
	local canvas = WorldMapFrame.ScrollContainer.Child
	local holder = CreateFrame("Frame", nil, canvas)
	holder:SetAllPoints(canvas)
	holder:SetClipsChildren(true)
	holder:EnableMouse(false)
	local T = ns.transports
	holder:SetFrameLevel(((T and T.holder) or canvas):GetFrameLevel() + 6)
	holder.icons = {}
	local elapsed = 0
	holder:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed < 0.1 then return end
		elapsed = 0
		S:Draw()
	end)
	holder:Hide()
	self.holder = holder
end

local function Icon(i)
	local holder = S.holder
	local f = holder.icons[i]
	if not f then
		f = CreateFrame("Frame", nil, holder)
		f:SetSize(ICON_PX, ICON_PX)
		f.back = f:CreateTexture(nil, "BACKGROUND")
		f.back:SetPoint("TOPLEFT", -3, 3)
		f.back:SetPoint("BOTTOMRIGHT", 3, -3)
		f.back:SetTexture(ns.ROUND_MASK)
		f.tex = f:CreateTexture(nil, "ARTWORK")
		f.tex:SetAllPoints()
		f:EnableMouse(true)
		if f.SetMouseClickEnabled then f:SetMouseClickEnabled(false) end
		f:SetScript("OnEnter", ShipEnter)
		f:SetScript("OnLeave", ShipLeave)
		holder.icons[i] = f
	end
	return f
end

function S:Draw()
	local holder = self.holder
	if not holder then return end
	local T = ns.transports
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	local mapType = info and info.mapType
	local count = 0
	if db().ships and T and T.Project and (mapType == T.WORLD or mapType == T.CONTINENT or mapType == T.ZONE) then
		local width, height = holder:GetSize()
		local scale = 1 / math.max(WorldMapFrame.ScrollContainer:GetCanvasScale() or 1, 0.01)
		for id, route in pairs(routes) do
			local cycle = T.FactionShown(route.faction) and self:Cycle(id)
			if cycle then
				local cont, x, y = At(route, cycle)
				local u, v
				if cont then u, v = T.Project(mapID, mapType, cont, x, y) end
				if u and u >= 0 and u <= 1 and v >= 0 and v <= 1 then
					count = count + 1
					local f = Icon(count)
					if f.id ~= id then
						f.id = id
						T.SetLook(f.tex, route.kind)
						local c = T.COLORS[route.faction] or T.COLORS.N
						f.back:SetVertexColor(c[1], c[2], c[3], 0.75)
					end
					f:SetScale(scale)
					f:ClearAllPoints()
					f:SetPoint("CENTER", holder, "TOPLEFT", u * width / scale, -v * height / scale)
					f:Show()
				end
			end
		end
	end
	for i = count + 1, #holder.icons do
		local f = holder.icons[i]
		if f:IsShown() then
			if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
			f:Hide()
		end
	end
	holder:SetShown(db().ships and WorldMapFrame:IsShown() or false)
end

---------------------------------------------------------------------------
-- Rides: set the clock while aboard
---------------------------------------------------------------------------
local lastX, lastY, lastTrigger

local function InDungeon()
	local _, kind = GetInstanceInfo()
	return kind == "party" or kind == "raid"
end

function S:CheckRide()
	if InDungeon() then lastX = nil return end
	local mapID = C_Map.GetBestMapForUnit("player")
	local list = mapID and byZone[mapID]
	if not list then lastX = nil return end
	local x, y, _, instance = UnitPosition("player")
	if not x or ns.IsSecret(x) or ns.IsSecret(instance) then lastX = nil return end
	local oldX, oldY = lastX, lastY
	lastX, lastY = x, y
	if not oldX or (lastTrigger and GetTime() - lastTrigger < 30) then return end
	local moved = math.sqrt((x - oldX) ^ 2 + (y - oldY) ^ 2)
	if moved < RIDE_SPEED or IsSwimming() or UnitOnTaxi("player") then return end
	for _, id in ipairs(list) do
		local route = routes[id]
		for _, i in ipairs(route.triggers) do
			if i > 1 and route.c[i] == instance and route.c[i - 1] == instance then
				local near = math.sqrt((x - route.x[i]) ^ 2 + (y - route.y[i]) ^ 2)
				if near < TRIGGER_RANGE then
					-- how far along the way from the point before to this one the player is
					local whole = math.sqrt((route.x[i] - route.x[i - 1]) ^ 2 + (route.y[i] - route.y[i - 1]) ^ 2)
					local part = math.sqrt((x - route.x[i - 1]) ^ 2 + (y - route.y[i - 1]) ^ 2)
					local dt = route.t[i] - route.t[i - 1]
					local cycle = route.t[i] - dt + dt * (whole > 0 and part / whole or 1)
					self:SetKnown(id, cycle, 0, 0)
					lastTrigger = GetTime()
					return
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Other players' clocks (NauticusClassic's protocol, read and ask only)
---------------------------------------------------------------------------
-- Numbers travel in base 88+ with these digits (the control bytes are fine in addon messages).
local DIGITS = "0123456789ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz!\"#$&'()*+-./;<=>?@[\\]^_`{}~"
	.. "\001\002\003\004\005\006\007\008\011\012"
	.. "\014\015\016\017\018\019\020\021\022\023\024\025\026\027\028\029\030\031\127"
local BASE = #DIGITS
local digitOf, digitChar = {}, {}
for i = 1, BASE do
	digitOf[DIGITS:byte(i)] = i - 1
	digitChar[i - 1] = DIGITS:sub(i, i)
end

local function Encode(n)
	local s = ""
	repeat
		local r = n % BASE
		s = s .. digitChar[r]
		n = (n - r) / BASE
	until n == 0
	return s
end

local function Decode(s)
	if type(s) ~= "string" or #s == 0 or #s > 8 then return end
	local n, mult = 0, 1
	for i = 1, #s do
		local d = digitOf[s:byte(i)]
		if not d then return end
		n = n + d * mult
		mult = mult * BASE
	end
	return n
end

-- the check value Nauticus puts after the list (by Mikk, wowwiki StringHash)
local function Hash(text)
	local counter = 1
	local len = #text
	for i = 1, len, 3 do
		counter = (counter * 8161) % 4294967279 +
			(text:byte(i) * 16776193) +
			((text:byte(i + 1) or (len - i + 256)) * 8372226) +
			((text:byte(i + 2) or (len - i + 256)) * 3932164)
	end
	return counter % 4294967291
end

local function Lag()
	local _, _, lag = GetNetStats()
	return (lag or 0) / 1000
end

-- Is their clock better than ours? Fewer computer restarts, then fewer hands it went through, then
-- (same hands) younger. As NauticusClassic's IsBetter, the "take theirs" half.
function S:IsBetter(id, age, boots, swaps)
	local ourAge, ourBoots, ourSwaps = self:Known(id)
	if not ourAge then return true end
	if age < 0 then return false end
	if boots ~= ourBoots then return boots < ourBoots end
	local swapDiff = ourSwaps - swaps
	if swapDiff > 0 then return true end
	if swapDiff ~= 0 then return false end
	return math.floor((ourAge - age) / routes[id].rtt + 0.5) > 0
end

function S:OnKnown(list)
	local lag = Lag()
	for _, entry in ipairs({ strsplit(",", list) }) do
		local fields = { strsplit(":", entry) }
		local id = Decode(fields[1])
		local since = fields[2] and fields[2] ~= "" and Decode(fields[2])
		if id and routes[id] and since and since <= 3.2e10 then
			local swaps = (fields[3] == nil or fields[3] == "") and 1 or Decode(fields[3])
			local boots = (fields[4] == nil or fields[4] == "") and 0 or Decode(fields[4])
			if swaps and boots and swaps <= 10000 and boots <= 10000 then
				local age = since / 1000 + lag
				swaps = swaps + 1
				if self:IsBetter(id, age, boots, swaps) then self:SetKnown(id, age, boots, swaps) end
			end
		end
	end
end

function S:OnAddonMessage(prefix, message, channel, sender)
	if ns.IsSecret(prefix) or ns.IsSecret(message) or ns.IsSecret(sender) then return end
	if type(prefix) ~= "string" or prefix:lower() ~= PREFIX:lower() then return end
	if not (channel == "PARTY" or channel == "RAID" or channel == "GUILD" or channel == "YELL") then return end
	if type(sender) == "string" and Ambiguate(sender, "none") == UnitName("player") then return end
	if type(message) ~= "string" or #message >= 254 then return end
	local cmd, version, list = strsplit(" ", message)
	if cmd == CMD_KNOWN and tonumber(version) == DATA_VERSION and list then
		self:OnKnown(list)
	end
end

-- Ask for the ships we don't know: a list of them without a clock. Nauticus players answer with theirs.
-- `all`: ask for every ship (once after login, to hear a better clock than our own).
function S:Ask(all)
	if not (db().ships and db().shipSync) or InDungeon() then return end
	if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
	local ids = {}
	for id in pairs(routes) do
		if all or not self:Known(id) then ids[#ids + 1] = id end
	end
	if #ids == 0 then return end
	table.sort(ids)
	local parts = {}
	for i, id in ipairs(ids) do parts[i] = Encode(id) end
	local list = table.concat(parts, ",")
	local message = CMD_KNOWN .. " " .. DATA_VERSION .. " " .. list .. " " .. Encode(Hash(list))
	local channels = { "YELL" }
	if IsInGuild() then tinsert(channels, "GUILD") end
	if IsInRaid() then tinsert(channels, "RAID") elseif IsInGroup() then tinsert(channels, "PARTY") end
	for _, channel in ipairs(channels) do
		pcall(C_ChatInfo.SendAddonMessage, PREFIX, message, channel)
	end
	self.asked = GetTime()
end

---------------------------------------------------------------------------
function S:Init()
	if not ns.SHIP_ROUTES then return end
	Load()
	self:CheckReboot()
	if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	end
	local events = CreateFrame("Frame")
	events:RegisterEvent("CHAT_MSG_ADDON")
	events:SetScript("OnEvent", function(_, _, ...)
		local ok, err = pcall(S.OnAddonMessage, S, ...)
		if not ok then geterrorhandler()(err) end
	end)
	C_Timer.NewTicker(TICK, function()
		if db().ships then
			local ok, err = pcall(S.CheckRide, S)
			if not ok then geterrorhandler()(err) end
		end
	end)
	C_Timer.After(15, function() S:Ask(true) end)
	C_Timer.NewTicker(60, function()
		if not S.asked or GetTime() - S.asked >= ASK_EVERY then S:Ask(false) end
	end)
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				S:Setup()
			end
		end)
	end
end

function S:Setup()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer and map.ScrollContainer.Child) then return end
	self.hooked = true
	self:CreateFrames()
	map:HookScript("OnShow", function() S:Draw() end)
	if map.OnMapChanged then
		hooksecurefunc(map, "OnMapChanged", function() S:Draw() end)
	end
	self:Apply()
end

function S:Apply()
	if not self.hooked then return end
	if WorldMapFrame:IsShown() then self:Draw() else self.holder:Hide() end
end
