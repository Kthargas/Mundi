local ADDON, ns = ...

-- Map overlay: when you zoom the minimap out, the zone map of the world map fades in on top of it,
-- so the far view shows roads, towns and names like the world map does. The art is the game's own
-- map art (C_Map), laid out around your position at the scale of the minimap; your arrow stays on top.
-- Outdoors only: in instances the client gives no position, and it is off while the minimap rotates.

local O = {}
ns:RegisterModule("overlay", O)

-- Yards from the centre to the edge per zoom step, for clients without C_Minimap.GetViewRadius
local RADIUS = {
	outdoor = { 233 + 1 / 3, 200, 166 + 2 / 3, 133 + 1 / 3, 100, 66 + 2 / 3 },
	indoor = { 150, 120, 90, 60, 40, 25 },
}
local FADE_SECS = 0.35

local function db() return ns.db.overlay end

local function ViewRadius()
	if C_Minimap and C_Minimap.GetViewRadius then
		local ok, r = pcall(C_Minimap.GetViewRadius)
		if ok and type(r) == "number" and not ns.IsSecret(r) and r > 0 then return r end
	end
	local list = IsIndoors() and RADIUS.indoor or RADIUS.outdoor
	return list[(Minimap:GetZoom() or 0) + 1] or list[1]
end

local function Wanted()
	local o = db()
	if not o.enabled then return false end
	if GetCVarBool and GetCVarBool("rotateMinimap") then return false end
	return (Minimap:GetZoom() or 0) < (o.levels or 2)
end

function O:Init()
	local f = CreateFrame("Frame", "MundiMapOverlay", Minimap)
	f:SetAllPoints(Minimap)
	f:SetClipsChildren(true)
	f:EnableMouse(false)
	f:SetAlpha(0)
	f:Hide()
	self.frame = f
	self.tiles = {}
	self.alpha = 0

	-- round map: the art is cut round like the map
	local mask = f:CreateMaskTexture()
	mask:SetTexture(ns.ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(f)
	self.mask = mask

	-- your own arrow above the art (Blizzard's is drawn by the map below it)
	local arrow = f:CreateTexture(nil, "OVERLAY", nil, 7)
	arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
	arrow:SetSize(32, 32)
	arrow:SetPoint("CENTER")
	self.arrow = arrow

	local driver = CreateFrame("Frame")
	local elapsed, check = 0, 0
	driver:SetScript("OnUpdate", function(_, dt)
		elapsed, check = elapsed + dt, check + dt
		-- while nothing shows, look twice a second whether it should
		if self.alpha == 0 and not self.target and check < 0.5 then return end
		check = 0
		self.target = Wanted() and self:Layout()
		local goal = self.target and (db().alpha or 0.7) or 0
		if self.alpha ~= goal then
			local step = math.min(elapsed, 0.05) / FADE_SECS * math.max(goal, self.alpha, 0.1)
			if self.alpha < goal then
				self.alpha = math.min(goal, self.alpha + step)
			else
				self.alpha = math.max(goal, self.alpha - step)
			end
			f:SetAlpha(self.alpha)
		end
		elapsed = 0
		f:SetShown(self.alpha > 0)
	end)
	self.driver = driver
	self.ready = true
end

-- Builds the textures of a map's art (first art layer).
function O:SetMap(mapID)
	self.mapID = mapID
	self.layer = nil
	for _, t in ipairs(self.tiles) do t:Hide() end
	local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(mapID)
	local layer = layers and layers[1]
	local textures = layer and C_Map.GetMapArtLayerTextures(mapID, 1)
	if not (layer and textures and #textures > 0) then return end
	local cols = math.ceil(layer.layerWidth / layer.tileWidth)
	for i, file in ipairs(textures) do
		local t = self.tiles[i]
		if not t then
			t = self.frame:CreateTexture(nil, "ARTWORK")
			self.tiles[i] = t
		end
		t:SetTexture(file, nil, nil, "TRILINEAR")
		t.col, t.row = (i - 1) % cols, math.floor((i - 1) / cols)
	end
	self.count = #textures
	self.layer = layer
	self:ApplyMask()
end

function O:ApplyMask()
	local round = ns.IsRound()
	for i, t in ipairs(self.tiles) do
		if round and not t.masked and i <= (self.count or 0) then
			t:AddMaskTexture(self.mask)
			t.masked = true
		elseif not round and t.masked then
			t:RemoveMaskTexture(self.mask)
			t.masked = nil
		end
	end
end

-- Size of a map in yards (cached per map)
local sizes = {}
function O:WorldSize(mapID)
	local known = sizes[mapID]
	if known then return known[1], known[2] end
	local w, h
	if C_Map.GetMapWorldSize then w, h = C_Map.GetMapWorldSize(mapID) end
	if not (w and w > 0 and h and h > 0) and C_Map.GetWorldPosFromMapPos and CreateVector2D then
		-- from the world positions of two corners (world x runs north-south, y east-west)
		local _, a = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 0))
		local _, b = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(1, 1))
		if a and b then
			local ax, ay = a:GetXY()
			local bx, by = b:GetXY()
			w, h = math.abs(ay - by), math.abs(ax - bx)
		end
	end
	if not (w and w > 0 and h and h > 0) then return nil end
	sizes[mapID] = { w, h }
	return w, h
end

-- Places the art around the player; false when there is nothing to show here.
function O:Layout()
	local mapID = C_Map.GetBestMapForUnit("player")
	if not mapID or ns.IsSecret(mapID) then return false end
	if mapID ~= self.mapID then self:SetMap(mapID) end
	local layer = self.layer
	if not layer then return false end
	local pos = C_Map.GetPlayerMapPosition(mapID, "player")
	if not pos then return false end
	local x, y = pos:GetXY()
	if not x or ns.IsSecret(x) or (x == 0 and y == 0) then return false end
	local worldW, worldH = self:WorldSize(mapID)
	if not worldW then return false end
	local size = self.frame:GetWidth()
	local perYard = size / (2 * ViewRadius())
	local artW, artH = worldW * perYard, worldH * perYard
	local sx, sy = artW / layer.layerWidth, artH / layer.layerHeight
	local w, h = layer.tileWidth * sx, layer.tileHeight * sy
	local left, top = size / 2 - x * artW, size / 2 - y * artH
	for i = 1, self.count do
		local t = self.tiles[i]
		local tx, ty = left + t.col * w, top + t.row * h
		if tx > size or ty > size or tx + w < 0 or ty + h < 0 then
			t:Hide()
		else
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", tx, -ty)
			t:SetSize(w, h)
			t:Show()
		end
	end
	local facing = GetPlayerFacing and GetPlayerFacing()
	if facing and not ns.IsSecret(facing) then
		self.arrow:SetRotation(facing)
		self.arrow:Show()
	else
		self.arrow:Hide()
	end
	return true
end

function O:Apply()
	if not self.ready then return end
	self.frame:SetFrameLevel(Minimap:GetFrameLevel() + 1)
	self:ApplyMask()
	self.target = nil
	if not db().enabled then
		self.alpha = 0
		self.frame:SetAlpha(0)
		self.frame:Hide()
	end
end
