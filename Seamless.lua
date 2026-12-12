local ADDON, ns = ...

-- Seamless map (test): the world map as one map you zoom through.
-- * On the world and continent maps every zone's own painted areas are drawn at their place, in the
--   zone map's resolution, so zooming into a continent shows the zones as sharp as their own maps.
--   The pieces fade in with the zoom; the continent's own art stays below them.
-- * The world and continent maps zoom further in (up to the size of their smallest zone).
-- * Zooming in until a zone fills the view opens that zone's map, at the same view. Zooming out of a
--   zone at its widest zoom opens the continent at the same view; out of a continent, the world.
-- * A click on a zone opens it at the view you are looking at (Blizzard's click when you are zoomed out).
-- * Dragging a zone map past its edge opens the continent at the same view, and the drag goes on there;
--   let go where another zone fills the view and that zone opens.
-- The pictures are the game's own (the pieces Blizzard shows once an area is explored, listed in
-- Data/MapReveal.lua). Drawn on a frame of Mundi's own on the map canvas, below every pin.
-- Taint: opening another map from addon code taints the world map, as with the cave maps. Until a
-- reload, shift-clicking a map pin may show Blizzard's "blocked" message.

local S = {}
ns:RegisterModule("seamless", S)

local WORLD, CONTINENT, ZONE = 1, 2, 3   -- Enum.UIMapType
local STEP = 1.5          -- each extra zoom step is 1.5 times closer
local MAX_RATIO = 14      -- how far a world or continent map zooms in at most (times its widest zoom)
local FADE_FROM, FADE_TO = 1.25, 2.5    -- the zone pieces fade in between these zooms (times the widest)
local DIM = 0.45
local EPS = 0.001

local function db() return ns.db.worldmap end
local function Enabled() return db().seamless end

local function MapType(mapID)
	local info = mapID and C_Map.GetMapInfo(mapID)
	return info and info.mapType, info
end

local function IsParentType(t) return t == WORLD or t == CONTINENT end

---------------------------------------------------------------------------
-- The zones' pieces on the world and continent maps
---------------------------------------------------------------------------

function S:Draw()
	if not self.frame then return end
	local f = self.frame
	local used = 0
	local mapID = WorldMapFrame:GetMapID()
	local mapType = MapType(mapID)
	local R = ns.worldreveal
	if Enabled() and IsParentType(mapType) and R and R.Tiles and not IsInInstance() then
		local w, h = f:GetSize()
		local dim = db().fog == "DIM"
		for _, child in ipairs(C_Map.GetMapChildrenInfo(mapID, ZONE, true) or {}) do
			local zone = child.mapID
			local art = C_Map.GetMapArtID(zone)
			local pieces = art and ns.MAP_REVEAL[art]
			local layers = pieces and C_Map.GetMapArtLayers(zone)
			local layer = layers and layers[1]
			local left, right, top, bottom = C_Map.GetMapRectOnMap(zone, mapID)
			if layer and left and right > left and bottom > top and w and w > 0 then
				local explored
				if dim then
					explored = {}
					for _, info in ipairs(C_MapExplorationInfo.GetExploredMapTextures(zone) or {}) do
						explored[("%d:%d:%d:%d"):format(info.textureWidth, info.textureHeight, info.offsetX,
							info.offsetY)] = true
					end
				end
				local sx = (right - left) * w / layer.layerWidth
				local sy = (bottom - top) * h / layer.layerHeight
				local x0, y0 = left * w, top * h
				for key, files in pairs(pieces) do
					local shade = (explored and not explored[key]) and DIM or 1
					for _, tile in ipairs(R.Tiles(key, files)) do
						used = used + 1
						local t = self.textures[used]
						if not t then
							t = f:CreateTexture(nil, "ARTWORK")
							self.textures[used] = t
						end
						t:SetTexture(tile.id)
						t:SetTexCoord(0, tile.right, 0, tile.bottom)
						t:SetSize(tile.w * sx, tile.h * sy)
						t:ClearAllPoints()
						t:SetPoint("TOPLEFT", f, "TOPLEFT", x0 + tile.x * sx, -(y0 + tile.y * sy))
						t:SetVertexColor(shade, shade, shade)
						t:Show()
					end
				end
			end
		end
	end
	for i = used + 1, #self.textures do self.textures[i]:Hide() end
	self.count = used
	self.alpha = -1
end

-- Strength of the pieces at the current zoom.
function S:UpdateAlpha()
	local goal = 0
	local sc = WorldMapFrame.ScrollContainer
	if self.count and self.count > 0 and sc.GetCanvasScale then
		local cur, low = sc:GetCanvasScale(), sc:GetScaleForMinZoom()
		if cur and low and low > 0 then
			local z = cur / low
			local p = math.max(0, math.min(1, (z - FADE_FROM) / (FADE_TO - FADE_FROM)))
			goal = p * p * (3 - 2 * p)
		end
	end
	if math.abs(goal - (self.alpha or 0)) < 0.005 then return end
	self.alpha = goal
	self.frame:SetAlpha(goal)
	self.frame:SetShown(goal > 0.01)
end

---------------------------------------------------------------------------
-- Closer zoom on the world and continent maps
---------------------------------------------------------------------------

function S:ExtendZoom(sc)
	if not Enabled() or IsInInstance() then return end
	if not IsParentType(MapType(sc.mapID)) then return end
	local levels = sc.zoomLevels
	local first, last = levels and levels[1], levels and levels[#levels]
	if not (first and last and first.scale and last.scale) then return end
	local goal = first.scale * MAX_RATIO
	if last.scale >= goal then return end
	local list = {}
	for i, level in ipairs(levels) do list[i] = level end
	local scale = last.scale
	while scale < goal do
		scale = math.min(goal, scale * STEP)
		list[#list + 1] = { scale = scale, layerIndex = last.layerIndex }
	end
	sc.zoomLevels = list
end

---------------------------------------------------------------------------
-- Zooming from map to map
---------------------------------------------------------------------------

-- The part of the open map that is on screen, in the map's own coordinates (0 to 1).
local function ViewRect(sc)
	local cw, ch = sc.Child:GetSize()
	local scale = sc:GetCanvasScale()
	if not (cw and cw > 0 and ch and ch > 0 and scale and scale > 0) then return end
	local left = sc:GetHorizontalScroll() / cw
	local top = sc:GetVerticalScroll() / ch
	return left, left + (sc:GetWidth() / scale) / cw, top, top + (sc:GetHeight() / scale) / ch
end

-- Opens mapID showing the area left..right, top..bottom of it (its own coordinates); zoomOut steps
-- out once more from there.
function S:Open(mapID, left, right, top, bottom, zoomOut)
	local map = WorldMapFrame
	local sc = map.ScrollContainer
	self.switching = true
	map:SetMapID(mapID)
	self.switching = nil
	if map:GetMapID() ~= mapID then return end
	local cw = sc.Child:GetWidth()
	local width = right - left
	if cw and cw > 0 and width > 0 and sc.InstantPanAndZoom then
		local scale = sc:GetWidth() / (cw * width)
		if zoomOut then scale = scale / STEP end
		scale = math.max(sc:GetScaleForMinZoom(), math.min(sc:GetScaleForMaxZoom(), scale))
		sc:InstantPanAndZoom(scale, (left + right) / 2, (top + bottom) / 2, true)
	end
	self.prev = sc:GetCanvasScale()
end

-- The zone (or continent) under the cursor on a world or continent map, with its place on it.
local function ChildAtCursor(mapID, sc)
	local x, y = sc:GetNormalizedCursorPosition()
	if not x then return end
	local info = C_Map.GetMapInfoAtPosition(mapID, x, y)
	if not (info and info.mapID ~= mapID and (info.mapType == ZONE or info.mapType == CONTINENT)) then return end
	local left, right, top, bottom = C_Map.GetMapRectOnMap(info.mapID, mapID)
	if not (left and right > left and bottom > top) then return end
	return info.mapID, left, right, top, bottom
end

-- From the parent's view to the child's coordinates.
local function ToChild(vl, vr, vt, vb, left, right, top, bottom)
	local w, h = right - left, bottom - top
	return (vl - left) / w, (vr - left) / w, (vt - top) / h, (vb - top) / h
end

function S:OnWheel(delta)
	if not Enabled() or self.switching or IsInInstance() then return end
	local map = WorldMapFrame
	local sc = map.ScrollContainer
	if not (sc.HasZoomLevels and sc:HasZoomLevels() and sc.InstantPanAndZoom) then return end
	local mapID = map:GetMapID()
	local mapType, info = MapType(mapID)
	local cur, low = sc:GetCanvasScale(), sc:GetScaleForMinZoom()
	local prev = self.prev
	self.prev = cur

	if delta > 0 and IsParentType(mapType) then
		-- zoomed in far enough that a zone fills the view: open it
		local child, left, right, top, bottom = ChildAtCursor(mapID, sc)
		local vl, vr, vt, vb = ViewRect(sc)
		if child and vl and ((vr - vl) <= (right - left) * 1.02 or (vb - vt) <= (bottom - top) * 1.02) then
			local cl, cr, ct, cb = ToChild(vl, vr, vt, vb, left, right, top, bottom)
			self:Open(child, cl, cr, ct, cb)
		end
	elseif delta < 0 and (mapType == ZONE or mapType == CONTINENT) and info.parentMapID and info.parentMapID > 0 then
		-- at the widest zoom already before this step: open the map around it
		if not (prev and prev <= low + EPS and cur <= low + EPS) then return end
		local parent = info.parentMapID
		local parentType = MapType(parent)
		if not IsParentType(parentType) then return end
		local left, right, top, bottom = C_Map.GetMapRectOnMap(mapID, parent)
		local vl, vr, vt, vb = ViewRect(sc)
		if not (left and right > left and vl) then return end
		local w, h = right - left, bottom - top
		self:Open(parent, left + vl * w, left + vr * w, top + vt * h, top + vb * h, true)
	end
end

-- A click on a zone while zoomed in opens it at the view you are looking at.
function S:OnClick(button)
	if button ~= "LeftButton" or not Enabled() or IsInInstance() then return false end
	local map = WorldMapFrame
	local sc = map.ScrollContainer
	local mapID = map:GetMapID()
	if not IsParentType(MapType(mapID)) then return false end
	if sc:GetCanvasScale() <= sc:GetScaleForMinZoom() + EPS then return false end   -- Blizzard's own click
	local child, left, right, top, bottom = ChildAtCursor(mapID, sc)
	local vl, vr, vt, vb = ViewRect(sc)
	if not (child and vl) then return false end
	local cl, cr, ct, cb = ToChild(vl, vr, vt, vb, left, right, top, bottom)
	-- the child's whole map when the view is wider than it
	if cr - cl > 1 or cb - ct > 1 then cl, cr, ct, cb = 0, 1, 0, 1 end
	self:Open(child, cl, cr, ct, cb)
	return true
end

-- Dragging past a zone map's edge: the continent takes over at the same view.
local DRAG_PX = 40
function S:UpdateDrag()
	local map = WorldMapFrame
	local sc = map.ScrollContainer
	local button = sc.mouseButtonInfo and sc.mouseButtonInfo.LeftButton
	if not (button and button.down and button.startX) then return end
	if self.switching or self.dragged or not Enabled() or IsInInstance() then return end
	local mapID = map:GetMapID()
	local mapType, info = MapType(mapID)
	if mapType ~= ZONE or not (info.parentMapID and info.parentMapID > 0) then return end
	local parent = info.parentMapID
	if not IsParentType(MapType(parent)) then return end
	local cx, cy = sc:GetCursorPosition()
	local dx, dy = cx - button.startX, cy - button.startY
	local vl, vr, vt, vb = ViewRect(sc)
	if not vl then return end
	local e = 0.002
	-- the cursor pulls the map one way, the view would have to go past the edge on the other side
	local out = (dx > DRAG_PX and vl <= e) or (dx < -DRAG_PX and vr >= 1 - e)
		or (dy > DRAG_PX and vb >= 1 - e) or (dy < -DRAG_PX and vt <= e)
	if not out then return end
	local left, right, top, bottom = C_Map.GetMapRectOnMap(mapID, parent)
	if not (left and right > left and bottom > top) then return end
	local w, h = right - left, bottom - top
	self.dragged = true
	self:Open(parent, left + vl * w, left + vr * w, top + vt * h, top + vb * h)
end

-- Let go after such a drag: the zone that fills the view opens.
function S:OnMouseUp(button)
	if button ~= "LeftButton" or not self.dragged then return end
	self.dragged = nil
	if not Enabled() or IsInInstance() then return end
	local map = WorldMapFrame
	local sc = map.ScrollContainer
	local mapID = map:GetMapID()
	if not IsParentType(MapType(mapID)) then return end
	local vl, vr, vt, vb = ViewRect(sc)
	if not vl then return end
	local info = C_Map.GetMapInfoAtPosition(mapID, (vl + vr) / 2, (vt + vb) / 2)
	if not (info and info.mapID ~= mapID and info.mapType == ZONE) then return end
	local left, right, top, bottom = C_Map.GetMapRectOnMap(info.mapID, mapID)
	if not (left and right > left and bottom > top) then return end
	if (vr - vl) <= (right - left) * 1.02 or (vb - vt) <= (bottom - top) * 1.02 then
		local cl, cr, ct, cb = ToChild(vl, vr, vt, vb, left, right, top, bottom)
		self:Open(info.mapID, cl, cr, ct, cb)
	end
end

---------------------------------------------------------------------------

function S:Setup()
	local map = WorldMapFrame
	if self.ready or not (map and map.GetCanvas and map.ScrollContainer and ns.MAP_REVEAL and C_Map.GetMapArtID
		and C_Map.GetMapInfoAtPosition and C_MapExplorationInfo) then
		return
	end
	local canvas = map:GetCanvas()
	local f = CreateFrame("Frame", nil, canvas)
	f:SetAllPoints(canvas)
	f:EnableMouse(false)
	f:Hide()
	self.frame = f
	self.textures = {}
	self.alpha = 0

	-- above the painted map, below every pin
	local level
	local manager = map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
	if manager and manager.GetValidFrameLevel then
		local ok, value = pcall(manager.GetValidFrameLevel, manager, "PIN_FRAME_LEVEL_MAP_EXPLORATION")
		if ok and type(value) == "number" then level = value end
	end
	f:SetFrameLevel(level or canvas:GetFrameLevel() + 2)

	local sc = map.ScrollContainer
	if sc.CreateZoomLevels then
		hooksecurefunc(sc, "CreateZoomLevels", function(container) S:ExtendZoom(container) end)
	end
	if map.OnMapChanged then
		hooksecurefunc(map, "OnMapChanged", function()
			S:Draw()
			if not S.switching then
				S.prev = nil
				C_Timer.After(0, function() S.prev = sc:GetCanvasScale() end)
			end
		end)
	end
	sc:HookScript("OnMouseWheel", function(_, delta) S:OnWheel(delta) end)
	sc:HookScript("OnMouseUp", function(_, button) S:OnMouseUp(button) end)
	if map.AddCanvasClickHandler then
		map:AddCanvasClickHandler(function(_, button) return S:OnClick(button) end, 100)
	end
	canvas:HookScript("OnSizeChanged", function() S:Draw() end)
	map:HookScript("OnShow", function()
		S:Draw()
		S.prev = nil
		C_Timer.After(0, function() S.prev = sc:GetCanvasScale() end)
	end)
	local events = CreateFrame("Frame")
	events:RegisterEvent("MAP_EXPLORATION_UPDATED")
	events:SetScript("OnEvent", function() if map:IsShown() then S:Draw() end end)

	local driver = CreateFrame("Frame", nil, map)
	driver:SetScript("OnUpdate", function()
		S:UpdateAlpha()
		S:UpdateDrag()
	end)
	driver:SetScript("OnHide", function() S.dragged = nil end)
	self.ready = true
end

function S:Init()
	if WorldMapFrame then return self:Setup() end
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:SetScript("OnEvent", function(frame, _, name)
		if name == "Blizzard_WorldMap" then
			frame:UnregisterEvent("ADDON_LOADED")
			S:Setup()
		end
	end)
end

function S:Apply()
	if not self.ready then return end
	-- the extra zoom steps are made when a map opens; add them now for a world or continent map that is open
	local sc = WorldMapFrame.ScrollContainer
	if Enabled() and WorldMapFrame:IsShown() and sc.zoomLevels then self:ExtendZoom(sc) end
	self:Draw()
end
