local ADDON, ns = ...

-- Unexplored areas on the world map: Blizzard's way (hidden until you have been there), shown, or shown
-- darkened. Mundi draws the missing pieces itself on a frame of its own on the map canvas, the same
-- pictures Blizzard shows once an area is explored (Data/MapReveal.lua lists them per zone art).
-- Blizzard's exploration pins are not touched.

local R = {}
ns:RegisterModule("worldreveal", R)

local TILE = 256
local DIM = 0.45   -- brightness of darkened areas

local function db() return ns.db.worldmap end

-- The textures of one piece ("w:h:x:y" = files): Blizzard's layout, 256 pixel textures row by row; the last
-- row and column use only part of a smaller power-of-two file. Positions and sizes in the art layer's pixels.
local tiles = {}

function R.Tiles(key, files)
	local list = tiles[key .. files]
	if list then return list end
	list = {}
	local pw, ph, ox, oy = key:match("^(%d+):(%d+):(%d+):(%d+)$")
	pw, ph, ox, oy = tonumber(pw), tonumber(ph), tonumber(ox), tonumber(oy)
	local ids = {}
	for id in files:gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
	local across, down = math.ceil(pw / TILE), math.ceil(ph / TILE)
	for row = 1, down do
		local pxH, fileH = TILE, TILE
		if row == down then
			pxH = ph % TILE
			if pxH == 0 then pxH = TILE end
			fileH = 16
			while fileH < pxH do fileH = fileH * 2 end
		end
		for col = 1, across do
			local pxW, fileW = TILE, TILE
			if col == across then
				pxW = pw % TILE
				if pxW == 0 then pxW = TILE end
				fileW = 16
				while fileW < pxW do fileW = fileW * 2 end
			end
			local id = ids[(row - 1) * across + col]
			if id then
				list[#list + 1] = { id = id, x = ox + TILE * (col - 1), y = oy + TILE * (row - 1), w = pxW, h = pxH,
					right = pxW / fileW, bottom = pxH / fileH }
			end
		end
	end
	tiles[key .. files] = list
	return list
end

-- Explored and all pieces of a zone, or nil when Mundi has no pieces for its art.
function R.Exploration(mapID)
	local art = C_Map.GetMapArtID and C_Map.GetMapArtID(mapID)
	local pieces = art and ns.MAP_REVEAL and ns.MAP_REVEAL[art]
	if not pieces or not (C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures) then return end
	local explored = {}
	for _, info in ipairs(C_MapExplorationInfo.GetExploredMapTextures(mapID) or {}) do
		explored[("%d:%d:%d:%d"):format(info.textureWidth, info.textureHeight, info.offsetX, info.offsetY)] = true
	end
	local done, total, missing = 0, 0, {}
	for key, files in pairs(pieces) do
		total = total + 1
		if explored[key] then done = done + 1 else missing[key] = files end
	end
	if total == 0 then return end
	return done, total, missing
end

function R:Init()
	if WorldMapFrame then return self:Setup() end
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:SetScript("OnEvent", function(frame, _, name)
		if name == "Blizzard_WorldMap" then
			frame:UnregisterEvent("ADDON_LOADED")
			R:Setup()
		end
	end)
end

function R:Setup()
	if not (WorldMapFrame and WorldMapFrame.GetCanvas and ns.MAP_REVEAL and C_Map.GetMapArtID
		and C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures) then
		return
	end
	local canvas = WorldMapFrame:GetCanvas()
	local f = CreateFrame("Frame", nil, canvas)
	f:SetAllPoints(canvas)
	f:EnableMouse(false)
	self.frame = f
	self.textures = {}

	-- on the level of the explored areas (the pieces never overlap them), above the painted map
	local level
	local manager = WorldMapFrame.GetPinFrameLevelsManager and WorldMapFrame:GetPinFrameLevelsManager()
	if manager and manager.GetValidFrameLevel then
		local ok, value = pcall(manager.GetValidFrameLevel, manager, "PIN_FRAME_LEVEL_MAP_EXPLORATION")
		if ok and type(value) == "number" then level = value end
	end
	f:SetFrameLevel(level or canvas:GetFrameLevel() + 2)

	hooksecurefunc(WorldMapFrame, "OnMapChanged", function() R:Refresh() end)
	canvas:HookScript("OnSizeChanged", function() R:Refresh() end)
	WorldMapFrame:HookScript("OnShow", function() R:Refresh() end)
	local events = CreateFrame("Frame")
	events:RegisterEvent("MAP_EXPLORATION_UPDATED")
	events:SetScript("OnEvent", function() R:Refresh() end)
	self.ready = true
end

function R:Refresh()
	if not self.ready then return end
	local used = 0
	local mode = db().fog or "BLIZZARD"
	local mapID = WorldMapFrame:GetMapID()
	local art = mode ~= "BLIZZARD" and mapID and C_Map.GetMapArtID(mapID)
	local pieces = art and ns.MAP_REVEAL[art]
	local layers = pieces and C_Map.GetMapArtLayers(mapID)
	local layer = layers and layers[1]
	if layer and WorldMapFrame:IsShown() then
		-- what is explored already is Blizzard's to draw
		local explored = {}
		for _, info in ipairs(C_MapExplorationInfo.GetExploredMapTextures(mapID) or {}) do
			explored[("%d:%d:%d:%d"):format(info.textureWidth, info.textureHeight, info.offsetX, info.offsetY)] = true
		end
		local w, h = self.frame:GetSize()
		local sx, sy = w / layer.layerWidth, h / layer.layerHeight
		local shade = mode == "DIM" and DIM or 1
		for key, files in pairs(pieces) do
			if not explored[key] then
				for _, tile in ipairs(R.Tiles(key, files)) do
					used = used + 1
					local t = self.textures[used]
					if not t then
						t = self.frame:CreateTexture(nil, "ARTWORK")
						self.textures[used] = t
					end
					t:SetTexture(tile.id)
					t:SetTexCoord(0, tile.right, 0, tile.bottom)
					t:SetSize(tile.w * sx, tile.h * sy)
					t:ClearAllPoints()
					t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", tile.x * sx, -tile.y * sy)
					t:SetVertexColor(shade, shade, shade)
					t:Show()
				end
			end
		end
	end
	for i = used + 1, #self.textures do self.textures[i]:Hide() end
end

function R:Apply()
	self:Refresh()
end
