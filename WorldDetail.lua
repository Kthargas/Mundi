local ADDON, ns = ...

-- Minimap detail on the world map: zooming into a zone map, the game's minimap pictures of that area
-- fade in over the painted map (paths, trees, buildings), the closer the stronger. The tiles are the
-- game's own minimap files; which file belongs to which spot comes from Data/MinimapTiles.lua.
-- Drawn on a frame of Mundi's own on the map canvas: no pins, no map calls, nothing Blizzard's map
-- code runs through.

local D = {}
ns:RegisterModule("worlddetail", D)

local TILE = 1600 / 3     -- yards per minimap tile
local MAX_TILES = 160     -- a zone needs about 50
local ZONE = 3            -- Enum.UIMapType.Zone

local function db() return ns.db.worldmap end

function D:Init()
	if WorldMapFrame then return self:Setup() end
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:SetScript("OnEvent", function(frame, _, name)
		if name == "Blizzard_WorldMap" then
			frame:UnregisterEvent("ADDON_LOADED")
			D:Setup()
		end
	end)
end

function D:Setup()
	if not (WorldMapFrame and WorldMapFrame.GetCanvas and ns.MINIMAP_TILES and C_Map.GetWorldPosFromMapPos
		and CreateVector2D) then
		return
	end
	local canvas = WorldMapFrame:GetCanvas()
	local f = CreateFrame("Frame", nil, canvas)
	f:SetAllPoints(canvas)
	f:SetClipsChildren(true)
	f:EnableMouse(false)
	f:Hide()
	self.frame = f
	self.tiles = {}
	self.alpha = 0

	-- above the painted map and its explored areas, below every pin
	local level
	local manager = WorldMapFrame.GetPinFrameLevelsManager and WorldMapFrame:GetPinFrameLevelsManager()
	if manager and manager.GetValidFrameLevel then
		local ok, value = pcall(manager.GetValidFrameLevel, manager, "PIN_FRAME_LEVEL_MAP_EXPLORATION")
		if ok and type(value) == "number" then level = value + 1 end
	end
	f:SetFrameLevel(level or canvas:GetFrameLevel() + 3)

	hooksecurefunc(WorldMapFrame, "OnMapChanged", function() D:Rebuild() end)
	canvas:HookScript("OnSizeChanged", function() D:Rebuild() end)

	-- follows the zoom while the map is open (the driver is a child of the map, so it stops with it)
	local driver = CreateFrame("Frame", nil, WorldMapFrame)
	driver:SetScript("OnUpdate", function() D:UpdateAlpha() end)
	driver:SetScript("OnShow", function() D:Rebuild() end)
	self.ready = true
end

-- How far the map is zoomed in: 0 = whole zone, 1 = closest
local function ZoomFraction()
	local sc = WorldMapFrame.ScrollContainer
	if not (sc and sc.GetCanvasScale and sc.GetScaleForMinZoom and sc.GetScaleForMaxZoom) then return 0 end
	local cur, low, high = sc:GetCanvasScale(), sc:GetScaleForMinZoom(), sc:GetScaleForMaxZoom()
	if not (cur and low and high) or high <= low then return 0 end
	return math.max(0, math.min(1, (cur - low) / (high - low)))
end

function D:UpdateAlpha()
	local o = db()
	local goal = 0
	if o.detail and self.count and self.count > 0 then
		local from = o.detailFrom or 0.25
		local z = ZoomFraction()
		if z > from then
			local p = (z - from) / math.max(0.01, 1 - from)
			goal = (o.detailAlpha or 0.75) * p * p * (3 - 2 * p)   -- smooth start and end
		end
	end
	if math.abs(goal - self.alpha) < 0.005 then return end
	self.alpha = goal
	self.frame:SetAlpha(goal)
	self.frame:SetShown(goal > 0.01)
end

-- Lays out the minimap tiles of the zone map that is open.
function D:Rebuild()
	if not self.ready then return end
	for _, t in ipairs(self.tiles) do t:Hide() end
	self.count = 0
	if not db().detail then return end
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	if not (info and info.mapType == ZONE) then return end
	-- the zone's corners in world yards (x runs north, y west) and the continent it is on
	local cont, nw = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 0))
	local _, se = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(1, 1))
	local list = cont and ns.MINIMAP_TILES[cont]
	if not (list and nw and se) then return end
	local north, west = nw:GetXY()
	local south, east = se:GetXY()
	if north <= south or west <= east then return end
	local w, h = self.frame:GetSize()
	if not w or w <= 0 then return end
	local function U(yards) return (west - yards) / (west - east) * w end
	local function V(yards) return (north - yards) / (north - south) * h end

	local tx0, tx1 = math.floor(32 - west / TILE), math.floor(32 - east / TILE)
	local ty0, ty1 = math.floor(32 - north / TILE), math.floor(32 - south / TILE)
	local n = 0
	for tx = tx0, tx1 do
		for ty = ty0, ty1 do
			local file = list[tx * 64 + ty]
			if file and n < MAX_TILES then
				n = n + 1
				local t = self.tiles[n]
				if not t then
					t = self.frame:CreateTexture(nil, "ARTWORK")
					self.tiles[n] = t
				end
				t:SetTexture(file)
				-- the tile's north-west corner and its size on the canvas
				local left, top = U((32 - tx) * TILE), V((32 - ty) * TILE)
				local right, bottom = U((31 - tx) * TILE), V((31 - ty) * TILE)
				t:ClearAllPoints()
				t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", left, -top)
				t:SetSize(right - left, bottom - top)
				t:Show()
			end
		end
	end
	self.count = n
	self.alpha = -1   -- set again on the next frame
end

function D:Apply()
	if not self.ready then return end
	self:Rebuild()
end
