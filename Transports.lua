local ADDON, ns = ...

-- Boats, zeppelins and airships on the world map:
-- * an icon on every dock, its tooltip names where the ships from there go,
-- * the way each one sails as a line in its faction's colour (dashed where it crosses the open sea
--   between two maps), and where a way leaves the map a note says where it goes on to.
-- Hovering a dock lights up its routes. Everything is Mundi's own textures and frames on Blizzard's
-- canvas: Blizzard's map code is never called and no map pins are used, so the map stays untainted.
-- Data: Data/Transports.lua (from OpenMap's tables of the game).
local T = {}
ns:RegisterModule("transports", T)
local L = ns.L

local WORLD, CONTINENT, ZONE = 1, 2, 3   -- Enum.UIMapType
-- the map of each continent (Zephras Isle is a continent of its own with a single map)
local CONTINENT_MAP = { [0] = 1415, [1] = 1414, [2991] = 2521 }

local COLORS = {
	A = { 0.30, 0.55, 1.00 },
	H = { 0.95, 0.22, 0.16 },
	N = { 1.00, 0.82, 0.10 },
}
local LINE_PX, SHADOW_PX = 2.5, 2      -- line width on screen, and the dark edge on each side
local ALPHA, ALPHA_SEA, ALPHA_DIM, ALPHA_LIT = 0.8, 0.55, 0.2, 1
local ICON_PX = { [WORLD] = 18, [CONTINENT] = 20, [ZONE] = 24 }
local ARC_STEPS = 24

-- Blizzard's own art for the icons; the first one the client has
local LOOK = {
	boat = { atlases = { "Ships_CargoShip-Map" }, texture = "Interface\\Icons\\INV_Misc_Spyglass_02" },
	zeppelin = { atlases = { "vehicle-air-horde" }, texture = "Interface\\Vehicles\\SeatIndicator\\Vehicle-HordeZeppelin" },
	airship = { atlases = { "vehicle-air-alliance", "vehicle-air-horde" },
		texture = "Interface\\Vehicles\\SeatIndicator\\Vehicle-HordeZeppelin" },
}

local function db() return ns.db.worldmap end

local function HasAtlas(name)
	return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function SetLook(tex, kind)
	local look = LOOK[kind] or LOOK.boat
	for _, atlas in ipairs(look.atlases) do
		if HasAtlas(atlas) then
			tex:SetAtlas(atlas)
			return
		end
	end
	tex:SetTexture(look.texture)
end

---------------------------------------------------------------------------
-- World yards to map positions
---------------------------------------------------------------------------
-- A map's corners in world yards and its continent. The vector is (world X, world Y): X runs north,
-- Y west, so the map's x follows world Y and its y follows world X.
local corners = {}

local function Corners(mapID)
	local c = corners[mapID]
	if c ~= nil then return c or nil end
	c = false
	if C_Map.GetWorldPosFromMapPos and CreateVector2D then
		local ok0, cont0, p0 = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0, 0))
		local ok1, cont1, p1 = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(1, 1))
		if ok0 and ok1 and p0 and p1 and cont0 and cont0 == cont1 and not ns.IsSecret(cont0) then
			local x0, y0 = p0:GetXY()
			local x1, y1 = p1:GetXY()
			if x0 and y0 and x1 and y1 and not ns.IsSecret(x0) and x1 ~= x0 and y1 ~= y0 then
				c = { cont = cont0, x0 = x0, y0 = y0, x1 = x1, y1 = y1 }
			end
		end
	end
	corners[mapID] = c
	return c or nil
end

-- Where a continent's map lies on a world map (left, right, top, bottom).
local rects = {}

local function RectOn(mapID, onMapID)
	local key = mapID .. ":" .. onMapID
	local r = rects[key]
	if r ~= nil then return r or nil end
	r = false
	if C_Map.GetMapRectOnMap then
		local ok, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, mapID, onMapID)
		if ok and left and right and top and bottom and right > left and bottom > top then
			r = { left, right, top, bottom }
		end
	end
	rects[key] = r
	return r or nil
end

-- Position of a world point on a map (0..1, can lie outside), or nil when the map doesn't show that
-- continent. A world map goes through the continent's own map.
local function Project(mapID, mapType, cont, wx, wy)
	if mapType == WORLD then
		local contMap = CONTINENT_MAP[cont]
		local r = contMap and contMap ~= mapID and RectOn(contMap, mapID)
		if not r then return end
		local u, v = Project(contMap, CONTINENT, cont, wx, wy)
		if not u then return end
		return r[1] + u * (r[2] - r[1]), r[3] + v * (r[4] - r[3])
	end
	local c = Corners(mapID)
	if not c or c.cont ~= cont then return end
	return (wy - c.y0) / (c.y1 - c.y0), (wx - c.x0) / (c.x1 - c.x0)
end

---------------------------------------------------------------------------
-- Names
---------------------------------------------------------------------------
local names = {}

-- A dock's name: Mundi's own for the well-known harbours, otherwise the zone it lies in, from the game
-- (so in the player's language).
local function DockName(i)
	if names[i] then return names[i] end
	local d = ns.TRANSPORTS.docks[i]
	local name
	if d.name then
		name = (GetLocale() == "deDE" and d.name[2]) or d.name[1]
	else
		local contMap = CONTINENT_MAP[d[3]]
		if contMap then
			local info = C_Map.GetMapInfo(contMap)
			if info and info.mapType == CONTINENT then
				local u, v = Project(contMap, CONTINENT, d[3], d[4], d[5])
				local at = u and C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(contMap, u, v)
				if at and at.name and not ns.IsSecret(at.name) then name = at.name end
			elseif info and info.name and not ns.IsSecret(info.name) then
				name = info.name
			end
		end
	end
	names[i] = name or "?"
	return names[i]
end

-- The middle of a continent on the map shown.
local function ContinentMiddle(mapID, mapType, cont, ox, oy)
	local c = CONTINENT_MAP[cont] and Corners(CONTINENT_MAP[cont])
	if not c then return ox, oy end
	local x, y = Project(mapID, mapType, cont, (c.x0 + c.x1) / 2, (c.y0 + c.y1) / 2)
	if not x then return ox, oy end
	return x, y
end

local function ContinentName(cont)
	local info = CONTINENT_MAP[cont] and C_Map.GetMapInfo(CONTINENT_MAP[cont])
	return info and info.name
end

local KIND_TEXT = { boat = "TR_BOAT", zeppelin = "TR_ZEPPELIN", airship = "TR_AIRSHIP" }

---------------------------------------------------------------------------
-- Which docks and routes show
---------------------------------------------------------------------------
local function FactionShown(faction)
	if faction == "N" or db().transportFaction == "ALL" then return true end
	local mine = UnitFactionGroup("player")
	return (faction == "A" and mine == "Alliance") or (faction == "H" and mine == "Horde")
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
function T:Create()
	local canvas = WorldMapFrame.ScrollContainer.Child
	local holder = CreateFrame("Frame", nil, canvas)
	holder:SetAllPoints(canvas)
	holder:SetClipsChildren(true)
	holder:EnableMouse(false)
	-- above the painted map, its explored areas and the minimap detail, below Blizzard's map pins
	local level = canvas:GetFrameLevel() + 3
	local manager = WorldMapFrame.GetPinFrameLevelsManager and WorldMapFrame:GetPinFrameLevelsManager()
	if manager and manager.GetValidFrameLevel then
		local ok, value = pcall(manager.GetValidFrameLevel, manager, "PIN_FRAME_LEVEL_MAP_EXPLORATION")
		if ok and type(value) == "number" then level = value + 3 end
	end
	holder:SetFrameLevel(level)
	holder.lines, holder.lineCount = {}, 0
	holder.icons, holder.notes = {}, {}
	holder:SetScript("OnUpdate", function()
		local scale = WorldMapFrame.ScrollContainer:GetCanvasScale()
		if scale and scale ~= holder.scale then T:Place() end
	end)
	holder:Hide()
	self.holder = holder
end

-- A line from a to b (canvas fractions) with a dark edge under it.
local function AddLine(route, x1, y1, x2, y2, sea)
	local holder = T.holder
	holder.lineCount = holder.lineCount + 1
	local pair = holder.lines[holder.lineCount]
	if not pair then
		pair = {
			shadow = holder:CreateLine(nil, "BACKGROUND"),
			line = holder:CreateLine(nil, "ARTWORK"),
		}
		pair.shadow:SetColorTexture(0, 0, 0, 0.6)
		holder.lines[holder.lineCount] = pair
	end
	pair.route, pair.sea = route, sea
	pair.x1, pair.y1, pair.x2, pair.y2 = x1, y1, x2, y2
	local c = COLORS[route.faction] or COLORS.N
	pair.line:SetColorTexture(c[1], c[2], c[3], 1)
	pair.line:Show()
	pair.shadow:Show()
end

-- Where a way leaves the map for another continent: no text on the map (too busy), only a hover spot at the
-- line's end whose tooltip names the continent.
local function NoteEnter(f)
	if not f.label or f.label == "" then return end
	GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
	GameTooltip:AddLine(f.label, 1, 0.82, 0)
	GameTooltip:Show()
end

local function Note(i)
	local holder = T.holder
	local f = holder.notes[i]
	if not f then
		f = CreateFrame("Frame", nil, holder)
		f:SetSize(18, 18)
		f:SetFrameLevel(holder:GetFrameLevel() + 2)
		-- the tooltip on mouseover, but clicks go on to the map below
		f:EnableMouse(true)
		if f.SetMouseClickEnabled then f:SetMouseClickEnabled(false) end
		f:SetScript("OnEnter", NoteEnter)
		f:SetScript("OnLeave", GameTooltip_Hide)
		holder.notes[i] = f
	end
	return f
end

local IconUpdate

local function IconEnter(icon)
	local d = ns.TRANSPORTS.docks[icon.dock]
	GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
	GameTooltip:AddLine(DockName(icon.dock), 1, 0.82, 0)
	local kind = L[KIND_TEXT[d[1]]] or ""
	local timed = ns.ships and ns.ships.AddDockLines and ns.ships:AddDockLines(icon.dock)
	if not timed then
		for _, to in ipairs(d.to) do
			GameTooltip:AddLine(L.TR_TO:format(kind, DockName(to)), 1, 1, 1)
		end
	end
	if d[2] == "A" then
		GameTooltip:AddLine(FACTION_ALLIANCE or "Alliance", 0.5, 0.5, 0.5)
	elseif d[2] == "H" then
		GameTooltip:AddLine(FACTION_HORDE or "Horde", 0.5, 0.5, 0.5)
	end
	GameTooltip:Show()
	icon:SetScript("OnUpdate", IconUpdate)
	T.lit = icon.dock
	T:Tint()
end

-- The departure times count down while the tooltip is open.
function IconUpdate(icon, elapsed)
	icon.tick = (icon.tick or 0) + elapsed
	if icon.tick < 0.5 then return end
	icon.tick = 0
	if GameTooltip:IsOwned(icon) and ns.ships and ns.ships.AddDockLines then IconEnter(icon) end
end

local function IconLeave(icon)
	icon:SetScript("OnUpdate", nil)
	GameTooltip:Hide()
	T.lit = nil
	T:Tint()
end

local function Icon(i)
	local holder = T.holder
	local f = holder.icons[i]
	if not f then
		f = CreateFrame("Frame", nil, holder)
		f:SetFrameLevel(holder:GetFrameLevel() + 4)
		f.tex = f:CreateTexture(nil, "ARTWORK")
		f.tex:SetAllPoints()
		f.glow = f:CreateTexture(nil, "BACKGROUND")
		f.glow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
		f.glow:SetBlendMode("ADD")
		f.glow:SetPoint("TOPLEFT", -4, 4)
		f.glow:SetPoint("BOTTOMRIGHT", 4, -4)
		f.glow:Hide()
		-- the tooltip on mouseover, but clicks go on to the map below
		f:EnableMouse(true)
		if f.SetMouseClickEnabled then f:SetMouseClickEnabled(false) end
		f:SetScript("OnEnter", IconEnter)
		f:SetScript("OnLeave", IconLeave)
		holder.icons[i] = f
	end
	return f
end

---------------------------------------------------------------------------
-- Build for the map on show
---------------------------------------------------------------------------
-- The arc over the open sea between two pieces of a way, bowed away from (ox, oy), like the routes on the
-- loading screens: away from the continent when both ends are on it, else away from the middle of the map.
local function SeaArc(route, ax, ay, bx, by, ox, oy)
	local dx, dy = bx - ax, by - ay
	local len = math.sqrt(dx * dx + dy * dy)
	if len <= 0 then return end
	local nx, ny = -dy / len, dx / len
	local mx, my = (ax + bx) / 2, (ay + by) / 2
	if (mx - ox) * nx + (my - oy) * ny < 0 then nx, ny = -nx, -ny end
	local cx, cy = mx + nx * 0.15 * len, my + ny * 0.15 * len
	local px, py = ax, ay
	for k = 1, ARC_STEPS do
		local t = k / ARC_STEPS
		local x = (1 - t) ^ 2 * ax + 2 * (1 - t) * t * cx + t * t * bx
		local y = (1 - t) ^ 2 * ay + 2 * (1 - t) * t * cy + t * t * by
		if k % 2 == 1 then AddLine(route, px, py, x, y, true) end   -- dashed
		px, py = x, y
	end
end

function T:Build()
	local holder = self.holder
	if not holder then return end
	holder.lineCount = 0
	for _, pair in ipairs(holder.lines) do
		pair.line:Hide()
		pair.shadow:Hide()
	end
	for _, f in ipairs(holder.icons) do f:Hide() end
	for _, f in ipairs(holder.notes) do f:Hide() end
	self.lit = nil

	local data = ns.TRANSPORTS
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	local mapType = info and info.mapType
	if not (data and db().transports and (mapType == WORLD or mapType == CONTINENT or mapType == ZONE)) then
		holder:Hide()
		return
	end

	-- routes
	local notes = 0
	self.routes = {}
	if db().transportRoutes then
		for _, r in ipairs(data.routes) do
			if FactionShown(r[2]) then
				local route = { faction = r[2], docks = {} }
				for _, d in ipairs(r[3]) do route.docks[d] = true end
				self.routes[#self.routes + 1] = route
				local prevEnd, prevCont   -- last point of the piece before: { x, y } or false (not on this map)
				for _, piece in ipairs(r[4]) do
					local cont, pts = piece[1], piece[2]
					local first, last
					local px, py
					for k = 1, #pts - 1, 2 do
						local x, y = Project(mapID, mapType, cont, pts[k], pts[k + 1])
						if x then
							if px then AddLine(route, px, py, x, y) end
							px, py = x, y
							first = first or { x, y }
							last = { x, y }
						else
							px, py = nil, nil
						end
					end
					if prevEnd ~= nil then
						if prevEnd and first then
							local ox, oy = 0.5, 0.5
							if cont == prevCont then ox, oy = ContinentMiddle(mapID, mapType, cont, ox, oy) end
							SeaArc(route, prevEnd[1], prevEnd[2], first[1], first[2], ox, oy)
						elseif prevEnd and not first and cont ~= prevCont then
							-- the way leaves this map for another continent
							notes = notes + 1
							local f = Note(notes)
							f.x, f.y, f.cont = prevEnd[1], prevEnd[2], cont
						elseif first and not prevEnd and cont ~= prevCont then
							-- the way comes in from another continent
							notes = notes + 1
							local f = Note(notes)
							f.x, f.y, f.cont = first[1], first[2], prevCont
						end
					end
					prevEnd, prevCont = last or false, cont
				end
			end
		end
	end
	for i = 1, notes do
		local f = holder.notes[i]
		local name = ContinentName(f.cont)
		f.label = name and L.TR_ONWARD:format(name) or ""
		f:Show()
	end
	holder.noteCount = notes

	-- docks
	local icons = 0
	for i, d in ipairs(data.docks) do
		if FactionShown(d[2]) then
			local x, y = Project(mapID, mapType, d[3], d[4], d[5])
			if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
				icons = icons + 1
				local f = Icon(icons)
				f.dock, f.x, f.y = i, x, y
				SetLook(f.tex, d[1])
				f:SetSize(ICON_PX[mapType], ICON_PX[mapType])
				f.glow:Hide()
				f:Show()
			end
		end
	end
	holder.iconCount = icons

	holder:SetShown(holder.lineCount > 0 or icons > 0)
	self:Tint()
	self:Place()
end

-- Line colours: the routes of the hovered dock light up, the others step back.
function T:Tint()
	local holder = self.holder
	if not holder then return end
	for i = 1, holder.lineCount do
		local pair = holder.lines[i]
		local alpha = ALPHA
		if self.lit then
			alpha = pair.route.docks[self.lit] and ALPHA_LIT or ALPHA_DIM
		elseif pair.sea then
			alpha = ALPHA_SEA
		end
		pair.line:SetAlpha(alpha)
		pair.shadow:SetAlpha(alpha)
	end
	for i = 1, holder.iconCount or 0 do
		local f = holder.icons[i]
		f.glow:SetShown(f.dock == self.lit)
	end
end

-- Positions and sizes, so lines, icons and notes keep their size on screen at every zoom.
function T:Place()
	local holder = self.holder
	local canvasScale = WorldMapFrame.ScrollContainer:GetCanvasScale() or 1
	holder.scale = canvasScale
	local width, height = holder:GetSize()
	local s = 1 / math.max(canvasScale, 0.01)
	for i = 1, holder.lineCount do
		local pair = holder.lines[i]
		for _, l in ipairs({ pair.shadow, pair.line }) do
			l:ClearAllPoints()
			l:SetStartPoint("TOPLEFT", holder, pair.x1 * width, -pair.y1 * height)
			l:SetEndPoint("TOPLEFT", holder, pair.x2 * width, -pair.y2 * height)
		end
		pair.line:SetThickness(LINE_PX * s)
		pair.shadow:SetThickness((LINE_PX + 2 * SHADOW_PX) * s)
	end
	for _, list in ipairs({ { holder.icons, holder.iconCount }, { holder.notes, holder.noteCount } }) do
		for i = 1, list[2] or 0 do
			local f = list[1][i]
			f:SetScale(s)
			f:ClearAllPoints()
			f:SetPoint("CENTER", holder, "TOPLEFT", f.x * width / s, -f.y * height / s)
		end
	end
end

-- shared with Ships.lua
T.Project, T.DockName, T.SetLook, T.FactionShown, T.KIND_TEXT = Project, DockName, SetLook, FactionShown, KIND_TEXT
T.IconEnter, T.IconLeave = IconEnter, IconLeave
T.COLORS, T.WORLD, T.CONTINENT, T.ZONE = COLORS, WORLD, CONTINENT, ZONE

---------------------------------------------------------------------------
function T:Setup()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer and map.ScrollContainer.Child and ns.TRANSPORTS) then return end
	self.hooked = true
	self:Create()
	if map.OnMapChanged then
		hooksecurefunc(map, "OnMapChanged", function() T:Build() end)
	end
	map:HookScript("OnShow", function() T:Build() end)
	map.ScrollContainer.Child:HookScript("OnSizeChanged", function()
		if T.holder:IsShown() then T:Place() end
	end)
	self:Apply()
end

function T:Init()
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				T:Setup()
			end
		end)
	end
end

function T:Apply()
	if not self.hooked then return end
	if WorldMapFrame:IsShown() then self:Build() else self.holder:Hide() end
end
