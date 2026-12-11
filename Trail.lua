local ADDON, ns = ...

-- A breadcrumb trail: small dots where you have been lately, on the world map and the minimap, older ones
-- fainter. Off unless switched on. Mundi's own textures on frames of its own (no map pins).
local B = {}
ns:RegisterModule("trail", B)

local SPACING = 15      -- yards between two dots
local KEEP = 300        -- dots kept (per character)
local DOT_PX = { map = 6, minimap = 4 }
local COLOR = { 1, 0.85, 0.3 }

local function db() return ns.db.worldmap end

local function Points()
	ns.char.trail = ns.char.trail or {}
	return ns.char.trail
end

-- points[i] = { cont, x, y }, oldest first
function B:Sample()
	local x, y, _, instance = UnitPosition("player")
	if not x or ns.IsSecret(x) or ns.IsSecret(instance) or UnitOnTaxi("player") then return end
	local points = Points()
	local last = points[#points]
	if last and last[1] == instance and (last[2] - x) ^ 2 + (last[3] - y) ^ 2 < SPACING * SPACING then return end
	points[#points + 1] = { instance, math.floor(x + 0.5), math.floor(y + 0.5) }
	while #points > KEEP do table.remove(points, 1) end
	self.changed = true
end

local function Dot(list, i, parent, px)
	local t = list[i]
	if not t then
		t = parent:CreateTexture(nil, "ARTWORK")
		t:SetTexture(ns.ROUND_MASK)
		t:SetVertexColor(COLOR[1], COLOR[2], COLOR[3])
		list[i] = t
	end
	t:SetSize(px, px)
	return t
end

---------------------------------------------------------------------------
-- World map
---------------------------------------------------------------------------
function B:CreateMap()
	local canvas = WorldMapFrame.ScrollContainer.Child
	local holder = CreateFrame("Frame", nil, canvas)
	holder:SetAllPoints(canvas)
	holder:SetClipsChildren(true)
	holder:EnableMouse(false)
	local T = ns.transports
	holder:SetFrameLevel(((T and T.holder) or canvas):GetFrameLevel() + 1)
	holder.dots = {}
	local elapsed = 0
	holder:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		local scale = WorldMapFrame.ScrollContainer:GetCanvasScale()
		if (scale and scale ~= holder.scale) or (B.changed and elapsed > 1) then
			elapsed = 0
			B:DrawMap()
		end
	end)
	holder:Hide()
	self.map = holder
end

function B:DrawMap()
	local holder = self.map
	if not holder then return end
	local T = ns.transports
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	local used = 0
	if db().trail and T and T.Project and info and (info.mapType == T.CONTINENT or info.mapType == T.ZONE) then
		self.changed = false
		local scale = WorldMapFrame.ScrollContainer:GetCanvasScale() or 1
		holder.scale = scale
		local width, height = holder:GetSize()
		local px = DOT_PX.map / math.max(scale, 0.01)
		local points = Points()
		for i, p in ipairs(points) do
			local u, v = T.Project(mapID, info.mapType, p[1], p[2], p[3])
			if u and u >= 0 and u <= 1 and v >= 0 and v <= 1 then
				used = used + 1
				local t = Dot(holder.dots, used, holder, px)
				t:SetAlpha(0.25 + 0.65 * i / #points)
				t:ClearAllPoints()
				t:SetPoint("CENTER", holder, "TOPLEFT", u * width, -v * height)
				t:Show()
			end
		end
	end
	for i = used + 1, #holder.dots do holder.dots[i]:Hide() end
	holder:SetShown(used > 0)
end

---------------------------------------------------------------------------
-- Minimap
---------------------------------------------------------------------------
function B:CreateMinimap()
	local holder = CreateFrame("Frame", nil, Minimap)
	holder:SetAllPoints(Minimap)
	holder:SetFrameLevel(Minimap:GetFrameLevel() + 4)
	holder:EnableMouse(false)
	holder.dots = {}
	local elapsed = 0
	holder:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed < 0.1 then return end
		elapsed = 0
		B:Sample()
		B:DrawMinimap()
	end)
	holder:Hide()
	self.mini = holder
end

function B:DrawMinimap()
	local holder = self.mini
	local MS = ns.minimapShips
	local x, y, _, instance = UnitPosition("player")
	local used = 0
	if x and not ns.IsSecret(x) and not ns.IsSecret(instance) and MS and MS.Offset then
		local half = Minimap:GetWidth() / 2 - DOT_PX.minimap
		local scale = (Minimap:GetWidth() / 2) / MS.ViewRadius()
		local points = Points()
		for i, p in ipairs(points) do
			if p[1] == instance then
				local dx, dy = MS.Offset(x, y, p[2], p[3], scale)
				local inside
				if ns.IsRound() then inside = dx * dx + dy * dy < half * half
				else inside = math.abs(dx) < half and math.abs(dy) < half end
				if inside then
					used = used + 1
					local t = Dot(holder.dots, used, holder, DOT_PX.minimap)
					t:SetAlpha(0.25 + 0.65 * i / #points)
					t:ClearAllPoints()
					t:SetPoint("CENTER", holder, "CENTER", dx, dy)
					t:Show()
				end
			end
		end
	end
	for i = used + 1, #holder.dots do holder.dots[i]:Hide() end
end

---------------------------------------------------------------------------
function B:SetupMap()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer and map.ScrollContainer.Child) then return end
	self.hooked = true
	self:CreateMap()
	if map.OnMapChanged then hooksecurefunc(map, "OnMapChanged", function() B:DrawMap() end) end
	map:HookScript("OnShow", function() B:DrawMap() end)
	map.ScrollContainer.Child:HookScript("OnSizeChanged", function() B:DrawMap() end)
	self:Apply()
end

function B:Init()
	if Minimap then self:CreateMinimap() end
	if WorldMapFrame then
		self:SetupMap()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				B:SetupMap()
			end
		end)
	end
	self:Apply()
end

function B:Apply()
	if self.mini then self.mini:SetShown(db().trail) end
	if self.map then
		if db().trail and WorldMapFrame:IsShown() then self:DrawMap() else self.map:Hide() end
	end
end

