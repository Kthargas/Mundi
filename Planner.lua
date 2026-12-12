local ADDON, ns = ...

-- The travel planner: the way from where you are to the zone the world map shows, on foot from zone to
-- zone and by boat, zeppelin or tram, drawn on the map and listed step by step with live departure times
-- (where Mundi knows the ship's clock). Start it from the Mundi button's menu on the map of the zone you
-- want to get to; the map itself is never switched.
-- On foot: the classic zone borders you can walk over, plus every crossing Mundi has learned (Crossings.lua).
-- By ship: the docks and routes of Data/Transports.lua, your faction's and the neutral ones.
-- By air: the flights of Data/Flights.lua between the flight masters this character has learned (read
-- each time you open a flight master's map). Flight times: the ones Sundry has measured, if it is
-- installed, otherwise from the flight's length.
-- Mundi's own lines and frames on Blizzard's map; Blizzard's map code is never called.
local P = {}
ns:RegisterModule("planner", P)
local L = ns.L

local WORLD, CONTINENT, ZONE = 1, 2, 3
local CONTINENT_MAP = { [0] = 1415, [1] = 1414, [2991] = 2521 }
local SPEED = 7          -- yards per second on foot / mounted, for weighing the ways only (never shown)
local SHIP_EXTRA = 60    -- seconds added to every ship, so a short walk beats a boat
local LINE_PX = 3
local COLORS = { walk = { 0.35, 1, 0.35 }, ship = { 0.3, 0.85, 1 }, tram = { 0.3, 0.85, 1 }, flight = { 1, 0.8, 0.2 } }
local FLIGHT_SPEED = 30   -- yards per second along a flight's path (classic flights, roughly)
local FLIGHT_EXTRA = 15   -- seconds added to every flight (getting on and off)

-- Zones you can walk between (classic Azeroth), both ways.
local WALK = {
	-- Eastern Kingdoms
	{ 1429, 1436 }, { 1429, 1431 }, { 1429, 1433 }, { 1429, 1453 }, { 1436, 1431 }, { 1431, 1434 },
	{ 1431, 1430 }, { 1431, 1433 }, { 1433, 1428 }, { 1430, 1435 }, { 1435, 1419 }, { 1428, 1427 },
	{ 1426, 1455 }, { 1426, 1432 }, { 1432, 1418 }, { 1432, 1437 }, { 1437, 1417 }, { 1417, 1424 },
	{ 1424, 1416 }, { 1424, 1421 }, { 1424, 1425 }, { 1421, 1420 }, { 1420, 1458 }, { 1420, 1422 },
	{ 1422, 1423 },
	-- Kalimdor
	{ 1411, 1454 }, { 1411, 1413 }, { 1413, 1412 }, { 1412, 1456 }, { 1413, 1440 }, { 1413, 1442 },
	{ 1413, 1445 }, { 1413, 1441 }, { 1442, 1440 }, { 1442, 1443 }, { 1440, 1439 }, { 1440, 1448 },
	{ 1440, 1447 }, { 1448, 1452 }, { 1448, 1450 }, { 1450, 1452 }, { 1443, 1444 }, { 1444, 1441 },
	{ 1441, 1446 }, { 1446, 1449 }, { 1449, 1451 }, { 1438, 1457 },
}
-- the Deeprun Tram: Stormwind City to Ironforge
local TRAMS = { { 1453, 1455, 120 } }

local function MapName(mapID)
	local info = mapID and C_Map.GetMapInfo(mapID)
	return info and info.name and not ns.IsSecret(info.name) and info.name or "?"
end

-- a zone's middle in world yards
local middles = {}
local function Middle(zone)
	local m = middles[zone]
	if m == nil then
		m = false
		if C_Map.GetWorldPosFromMapPos and CreateVector2D then
			local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, zone, CreateVector2D(0.5, 0.5))
			if ok and cont and pos and not ns.IsSecret(cont) then
				local x, y = pos:GetXY()
				m = { cont, x, y }
			end
		end
		middles[zone] = m
	end
	return m or nil
end

-- the zone a world point lies in
local function ZoneAt(cont, x, y)
	local T, contMap = ns.transports, CONTINENT_MAP[cont]
	if not (T and contMap) then return end
	local u, v = T.Project(contMap, CONTINENT, cont, x, y)
	if not u then return end
	local at = C_Map.GetMapInfoAtPosition(contMap, u, v)
	return at and at.mapID or contMap
end

local function Mine(faction)
	local mine = UnitFactionGroup("player")
	return faction == "N" or (faction == "A" and mine == "Alliance") or (faction == "H" and mine == "Horde")
end

---------------------------------------------------------------------------
-- Flights
---------------------------------------------------------------------------
-- what a flight master's map lists as learned (DISTANT ones are only flown through)
local LEARNED = { CURRENT = true, REACHABLE = true, UNREACHABLE = true }

local function Known() return ns.char and ns.char.flightsKnown end

-- At a flight master: the flight masters this character knows, by node ID, and their names in the
-- client's language.
function P:LearnFlights()
	if not (ns.char and NumTaxiNodes and TaxiNodeGetType and C_TaxiMap and C_TaxiMap.GetAllTaxiNodes
		and GetTaxiMapID) then
		return
	end
	local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, GetTaxiMapID())
	if not ok or type(list) ~= "table" then return end
	local known = ns.char.flightsKnown or {}
	ns.root.flightNames = ns.root.flightNames or {}
	for _, node in ipairs(list) do
		if node.slotIndex and node.nodeID then
			local kind = TaxiNodeGetType(node.slotIndex)
			if LEARNED[kind] then known[node.nodeID] = true end
			local name = node.name
			if type(name) == "string" and name ~= "" and not ns.IsSecret(name) then
				ns.root.flightNames[node.nodeID] = name
			end
		end
	end
	ns.char.flightsKnown = known
end

local function FlightName(id)
	local name = ns.root and ns.root.flightNames and ns.root.flightNames[id]
	if name then return name:match("^[^,]+") or name end
	return "?"
end

-- seconds of a direct flight: as Sundry measured it, or from its length
local function FlightTime(from, to, length)
	local times = type(SundryDB) == "table" and type(SundryDB.flightTimes) == "table" and SundryDB.flightTimes
	local t = times and tonumber(times[("n%d>n%d"):format(from, to)])
	return t or length / FLIGHT_SPEED, t ~= nil
end

local function MineFlight(factions)
	local mine = UnitFactionGroup("player")
	return factions == 3 or (factions == 1 and mine == "Alliance") or (factions == 2 and mine == "Horde")
end

---------------------------------------------------------------------------
-- The graph: zones, and the ways between them
---------------------------------------------------------------------------
-- the ship route with the same docks (for its timetable), or nil
local function ShipRoute(route)
	local S = ns.ships
	if not (S and S.routes) then return end
	for id, r in pairs(S.routes) do
		if #r.docks == #route[3] then
			local same = true
			for _, d in ipairs(r.docks) do
				local found = false
				for _, dock in ipairs(route[3]) do
					if dock == d[1] then found = true end
				end
				same = same and found
			end
			if same then return id, r end
		end
	end
end

function P:Graph()
	local edges = {}   -- [zone] = { { to, cost, kind, ... }, ... }
	local function Add(a, b, cost, step)
		edges[a] = edges[a] or {}
		step.to, step.cost = b, cost
		table.insert(edges[a], step)
	end
	local function Walk(a, b, crossing)
		local ma, mb = Middle(a), Middle(b)
		local cost = 300
		if ma and mb and ma[1] == mb[1] then cost = math.sqrt((ma[2] - mb[2]) ^ 2 + (ma[3] - mb[3]) ^ 2) / SPEED end
		Add(a, b, cost, { kind = "walk", crossing = crossing })
		Add(b, a, cost, { kind = "walk", crossing = crossing })
	end
	for _, w in ipairs(WALK) do Walk(w[1], w[2]) end
	for _, c in ipairs((ns.root and ns.root.crossings) or {}) do Walk(c[4], c[5], { c[1], c[2], c[3] }) end
	for _, t in ipairs(TRAMS) do
		Add(t[1], t[2], t[3], { kind = "tram" })
		Add(t[2], t[1], t[3], { kind = "tram" })
	end
	local known, flights = Known(), ns.FLIGHTS
	if known and flights then
		for _, hop in ipairs(flights.hops) do
			local a, b = flights.nodes[hop[1]], flights.nodes[hop[2]]
			if a and b and known[hop[1]] and known[hop[2]] and MineFlight(a[4]) and MineFlight(b[4]) then
				local za, zb = ZoneAt(a[1], a[2], a[3]), ZoneAt(b[1], b[2], b[3])
				if za and zb and za ~= zb then
					local t = FlightTime(hop[1], hop[2], hop[3])
					Add(za, zb, t + FLIGHT_EXTRA, { kind = "flight", from = hop[1], dest = hop[2], time = t })
				end
			end
		end
	end
	local docks = ns.TRANSPORTS and ns.TRANSPORTS.docks or {}
	for _, route in ipairs(ns.TRANSPORTS and ns.TRANSPORTS.routes or {}) do
		if Mine(route[2]) then
			local id, ship = ShipRoute(route)
			local list = route[3]
			for k, from in ipairs(list) do
				for j, to in ipairs(list) do
					if j ~= k then
						local a, b = docks[from], docks[to]
						local za, zb = ZoneAt(a[3], a[4], a[5]), ZoneAt(b[3], b[4], b[5])
						if za and zb then
							local cost = 300
							if ship then
								local S = ns.ships
								local stopA, stopB
								for s, d in ipairs(ship.docks) do
									if d[1] == from then stopA = s end
									if d[1] == to then stopB = s end
								end
								if stopA and stopB then
									cost = S.Until(ship, ship.docks[stopA][3], ship.docks[stopB][2]) + ship.rtt / 2
								end
							end
							Add(za, zb, cost + SHIP_EXTRA, { kind = "ship", ship = id, shipKind = route[1], from = from, dest = to })
						end
					end
				end
			end
		end
	end
	return edges
end

-- Dijkstra over the zones: the steps from start to goal, or nil
function P:Find(start, goal)
	local edges = self:Graph()
	local dist, prev, done = { [start] = 0 }, {}, {}
	while true do
		local best, bestDist
		for zone, d in pairs(dist) do
			if not done[zone] and (not bestDist or d < bestDist) then best, bestDist = zone, d end
		end
		if not best or best == goal then break end
		done[best] = true
		for _, e in ipairs(edges[best] or {}) do
			local d = bestDist + e.cost
			if not dist[e.to] or d < dist[e.to] then
				dist[e.to], prev[e.to] = d, { from = best, step = e }
			end
		end
	end
	if not dist[goal] then return end
	local steps, zone = {}, goal
	while zone ~= start do
		local p = prev[zone]
		table.insert(steps, 1, { from = p.from, to = zone, kind = p.step.kind, ship = p.step.ship,
			shipKind = p.step.shipKind, dock = p.step.from, dest = p.step.dest, crossing = p.step.crossing,
			time = p.step.time })
		zone = p.from
	end
	return steps
end

---------------------------------------------------------------------------
-- Planning
---------------------------------------------------------------------------
function P:Plan(goal)
	local X = ns.crossings
	local start = X and X.ZoneOf and X.ZoneOf(C_Map.GetBestMapForUnit("player"))
	self.goal = goal
	if not start then
		self.steps, self.error = nil, L.PLAN_NO_START
	elseif start == goal then
		self.steps, self.error = nil, L.PLAN_HERE
	else
		self.steps = self:Find(start, goal)
		self.error = not self.steps and L.PLAN_NONE or nil
	end
	self.start = start
	self:Draw()
	self:UpdatePanel()
end

function P:Clear()
	self.goal, self.steps, self.error = nil, nil, nil
	self:Draw()
	self:UpdatePanel()
end

-- the way as world points: { cont, x, y, kind of the leg that ends there }
function P:Points()
	local points = {}
	local x, y, _, instance = UnitPosition("player")
	if x and not ns.IsSecret(x) and not ns.IsSecret(instance) then points[1] = { instance, x, y, "walk" } end
	local docks = ns.TRANSPORTS and ns.TRANSPORTS.docks or {}
	for _, s in ipairs(self.steps or {}) do
		if s.kind == "flight" then
			local nodes = ns.FLIGHTS.nodes
			local a, b = nodes[s.dock], nodes[s.dest]
			points[#points + 1] = { a[1], a[2], a[3], "walk" }
			points[#points + 1] = { b[1], b[2], b[3], "flight" }
		elseif s.kind == "ship" then
			local a, b = docks[s.dock], docks[s.dest]
			points[#points + 1] = { a[3], a[4], a[5], "walk" }
			points[#points + 1] = { b[3], b[4], b[5], "ship" }
		elseif s.kind == "tram" then
			local a, b = Middle(s.from), Middle(s.to)
			if a then points[#points + 1] = { a[1], a[2], a[3], "walk" } end
			if b then points[#points + 1] = { b[1], b[2], b[3], "tram" } end
		elseif s.crossing then
			points[#points + 1] = { s.crossing[1], s.crossing[2], s.crossing[3], "walk" }
		end
	end
	local m = self.goal and Middle(self.goal)
	if m then points[#points + 1] = { m[1], m[2], m[3], "walk" } end
	return points
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
function P:Create()
	local canvas = WorldMapFrame.ScrollContainer.Child
	local holder = CreateFrame("Frame", nil, canvas)
	holder:SetAllPoints(canvas)
	holder:SetClipsChildren(true)
	holder:EnableMouse(false)
	local T = ns.transports
	holder:SetFrameLevel(((T and T.holder) or canvas):GetFrameLevel() + 2)
	holder.lines = {}
	holder:SetScript("OnUpdate", function()
		local scale = WorldMapFrame.ScrollContainer:GetCanvasScale()
		if scale and scale ~= holder.scale then P:Draw() end
	end)
	holder:Hide()
	self.holder = holder

	-- the steps, bottom left on the map
	local ok, panel = pcall(CreateFrame, "Frame", nil, WorldMapFrame.ScrollContainer, "TooltipBorderedFrameTemplate")
	if not ok or not panel then
		panel = CreateFrame("Frame", nil, WorldMapFrame.ScrollContainer)
		local bg = panel:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0, 0, 0, 0.8)
	end
	panel:SetPoint("BOTTOMLEFT", WorldMapFrame.ScrollContainer, "BOTTOMLEFT", 8, 8)
	panel:SetFrameLevel(holder:GetFrameLevel() + 600)
	panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	panel.title:SetPoint("TOPLEFT", 10, -9)
	panel.text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	panel.text:SetPoint("TOPLEFT", panel.title, "BOTTOMLEFT", 0, -6)
	panel.text:SetJustifyH("LEFT")
	panel.text:SetSpacing(3)
	local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	close:SetSize(22, 22)
	close:SetPoint("TOPRIGHT", 0, 0)
	close:SetScript("OnClick", function() P:Clear() end)
	local elapsed = 0
	panel:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed < 1 then return end
		elapsed = 0
		P:UpdatePanel()
	end)
	panel:Hide()
	self.panel = panel
end

local function Clock(seconds)
	local S = ns.ships
	return S and S.Clock and S.Clock(seconds) or tostring(math.floor(seconds))
end

-- when the ship of a step leaves its dock: seconds, or nil without a clock
local function Departs(step)
	local S = ns.ships
	local route = step.ship and S and S.routes and S.routes[step.ship]
	local cycle = route and S:Cycle(step.ship)
	if not cycle then return end
	for _, d in ipairs(route.docks) do
		if d[1] == step.dock then
			if cycle >= d[2] and cycle < d[3] then return d[3] - cycle, true end
			return S.Until(route, cycle, d[3]), false
		end
	end
end

function P:UpdatePanel()
	local panel = self.panel
	if not panel then return end
	if not self.goal then
		panel:Hide()
		return
	end
	panel.title:SetText(L.PLAN_TITLE:format(MapName(self.goal)))
	local lines = {}
	if self.error then
		lines[1] = "|cffff6060" .. self.error .. "|r"
	else
		local T = ns.transports
		local walk, fly, flyTime
		local function Flush()
			if walk then
				lines[#lines + 1] = L.PLAN_WALK:format(table.concat(walk, " > "))
				walk = nil
			end
			if fly then
				lines[#lines + 1] = L.PLAN_FLY:format(table.concat(fly, " > ")) .. " |cff60ff60"
					.. L.PLAN_FLY_TIME:format(Clock(flyTime)) .. "|r"
				fly, flyTime = nil, nil
			end
		end
		for _, s in ipairs(self.steps) do
			if s.kind == "walk" then
				if fly then Flush() end
				walk = walk or { MapName(s.from) }
				walk[#walk + 1] = MapName(s.to)
			elseif s.kind == "flight" then
				if walk then Flush() end
				fly = fly or { FlightName(s.dock) }
				fly[#fly + 1] = FlightName(s.dest)
				flyTime = (flyTime or 0) + (s.time or 0)
			else
				Flush()
				if s.kind == "tram" then
					lines[#lines + 1] = L.PLAN_TRAM:format(MapName(s.from), MapName(s.to))
				else
					local kind = L[T.KIND_TEXT[s.shipKind]] or ""
					local line = L.PLAN_SHIP:format(kind, T.DockName(s.dock), T.DockName(s.dest))
					local wait, docked = Departs(s)
					if wait then
						line = line .. " |cff60ff60" .. (docked and L.PLAN_DOCKED or L.PLAN_LEAVES):format(Clock(wait)) .. "|r"
					else
						line = line .. " |cff888888" .. L.PLAN_UNKNOWN .. "|r"
					end
					lines[#lines + 1] = line
				end
			end
		end
		Flush()
		for i, line in ipairs(lines) do lines[i] = ("|cffffd100%d.|r %s"):format(i, line) end
	end
	panel.text:SetText(table.concat(lines, "\n"))
	panel:SetSize(math.max(panel.title:GetStringWidth() + 40, panel.text:GetStringWidth() + 20),
		panel.title:GetStringHeight() + panel.text:GetStringHeight() + 26)
	panel:Show()
end

function P:Draw()
	local holder = self.holder
	if not holder then return end
	local used = 0
	local T = ns.transports
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	local mapType = info and info.mapType
	if self.steps and T and T.Project and mapType and mapType >= WORLD and mapType <= ZONE then
		local scale = WorldMapFrame.ScrollContainer:GetCanvasScale() or 1
		holder.scale = scale
		local width, height = holder:GetSize()
		local points = self:Points()
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			local u1, v1 = T.Project(mapID, mapType, a[1], a[2], a[3])
			local u2, v2 = T.Project(mapID, mapType, b[1], b[2], b[3])
			if u1 and u2 then
				used = used + 1
				local line = holder.lines[used]
				if not line then
					line = holder:CreateLine(nil, "ARTWORK")
					holder.lines[used] = line
				end
				local c = COLORS[b[4]] or COLORS.walk
				line:SetColorTexture(c[1], c[2], c[3], 0.9)
				line:SetThickness(LINE_PX / math.max(scale, 0.01))
				line:ClearAllPoints()
				line:SetStartPoint("TOPLEFT", holder, u1 * width, -v1 * height)
				line:SetEndPoint("TOPLEFT", holder, u2 * width, -v2 * height)
				line:Show()
			end
		end
	end
	for i = used + 1, #holder.lines do holder.lines[i]:Hide() end
	holder:SetShown(used > 0)
end

-- for the Mundi button's menu: plan to the zone shown, if it is one
function P:CanPlan()
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	return info and info.mapType == ZONE and mapID or nil
end

---------------------------------------------------------------------------
function P:Setup()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer and map.ScrollContainer.Child) then return end
	self.hooked = true
	self:Create()
	if map.OnMapChanged then hooksecurefunc(map, "OnMapChanged", function() P:Draw() end) end
	map:HookScript("OnShow", function() P:Draw() end)
	map.ScrollContainer.Child:HookScript("OnSizeChanged", function() P:Draw() end)
	-- as you travel, the way starts where you are
	local events = CreateFrame("Frame")
	events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	events:RegisterEvent("TAXIMAP_OPENED")
	events:SetScript("OnEvent", function(_, event)
		if event == "TAXIMAP_OPENED" then
			P:LearnFlights()
		elseif P.goal then
			P:Plan(P.goal)
		end
	end)
end

function P:Init()
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				P:Setup()
			end
		end)
	end
end

function P:Apply() end
