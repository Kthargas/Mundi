local ADDON, ns = ...

-- Arrows where you can walk from one zone into the next, on the zone maps, pointing out of the zone and
-- naming where you get to. The game has no table of these, so Mundi learns them as you travel: walking,
-- riding or swimming over a zone border saves that spot (for all your characters). Only what you have
-- really crossed is shown, nothing guessed.
-- Mundi's own frames on Blizzard's canvas, like the docks: no map pins, Blizzard's map code is never called.
local X = {}
ns:RegisterModule("crossings", X)
local L = ns.L

local ZONE = 3          -- Enum.UIMapType
local TICK = 0.5        -- seconds between position checks
local STEP = 10         -- yards per check: faster is no walk (a ship, a portal, a hearthstone, ...)
local MERGE = 80        -- yards: crossings of the same two zones this close are one
local ARROW_PX = 26

local function db() return ns.db.worldmap end

-- the zone a map belongs to (a city's or cave's map counts as its zone's)
local function ZoneOf(mapID)
	local guard = 0
	while mapID and guard < 8 do
		local info = C_Map.GetMapInfo(mapID)
		if not info then return end
		if info.mapType == ZONE then return mapID end
		if info.mapType < ZONE then return end
		mapID = info.parentMapID
		guard = guard + 1
	end
end

X.ZoneOf = ZoneOf   -- shared with Planner.lua

local function Store()
	ns.root.crossings = ns.root.crossings or {}
	return ns.root.crossings
end

-- crossings[i] = { cont, x, y, a, b } (a < b: the two zones)
function X:Learn(cont, x, y, a, b)
	if a > b then a, b = b, a end
	local list = Store()
	for _, c in ipairs(list) do
		if c[1] == cont and c[4] == a and c[5] == b and (c[2] - x) ^ 2 + (c[3] - y) ^ 2 < MERGE * MERGE then
			return
		end
	end
	list[#list + 1] = { cont, math.floor(x * 10 + 0.5) / 10, math.floor(y * 10 + 0.5) / 10, a, b }
	if WorldMapFrame and WorldMapFrame:IsShown() then self:Build() end
end

local last   -- { zone, x, y, instance }

function X:Check()
	local zone = ZoneOf(C_Map.GetBestMapForUnit("player"))
	local x, y, _, instance = UnitPosition("player")
	if not (zone and x) or ns.IsSecret(x) or ns.IsSecret(instance) or UnitOnTaxi("player") then
		last = nil
		return
	end
	local before = last
	last = { zone, x, y, instance }
	if not before or before[1] == zone or before[4] ~= instance then return end
	if (x - before[2]) ^ 2 + (y - before[3]) ^ 2 > STEP * STEP then return end
	self:Learn(instance, (x + before[2]) / 2, (y + before[3]) / 2, before[1], zone)
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
function X:Create()
	local canvas = WorldMapFrame.ScrollContainer.Child
	local holder = CreateFrame("Frame", nil, canvas)
	holder:SetAllPoints(canvas)
	holder:SetClipsChildren(true)
	holder:EnableMouse(false)
	local T = ns.transports
	holder:SetFrameLevel(((T and T.holder) or canvas):GetFrameLevel() + 4)
	holder.arrows = {}
	holder:SetScript("OnUpdate", function()
		local scale = WorldMapFrame.ScrollContainer:GetCanvasScale()
		if scale and scale ~= holder.scale then X:Place() end
	end)
	holder:Hide()
	self.holder = holder
end

local function ZoneName(mapID)
	local info = C_Map.GetMapInfo(mapID)
	return info and info.name and not ns.IsSecret(info.name) and info.name or "?"
end

local function ArrowEnter(f)
	GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
	local V = ns.levels
	local lo, hi
	if V and V.GetLevels then lo, hi = V:GetLevels(f.to, ZoneName(f.to)) end
	if lo then
		local r, g, b = V.LevelColor(lo, hi)
		GameTooltip:AddDoubleLine(L.CROSSING_TO:format(ZoneName(f.to)), lo == hi and tostring(lo) or ("%d-%d"):format(lo, hi),
			1, 0.82, 0, r, g, b)
	else
		GameTooltip:AddLine(L.CROSSING_TO:format(ZoneName(f.to)), 1, 0.82, 0)
	end
	GameTooltip:Show()
end

local function Arrow(i)
	local holder = X.holder
	local f = holder.arrows[i]
	if not f then
		f = CreateFrame("Frame", nil, holder)
		f:SetSize(ARROW_PX, ARROW_PX)
		f.tex = f:CreateTexture(nil, "ARTWORK")
		f.tex:SetAllPoints()
		f.tex:SetTexture("Interface\\Minimap\\MinimapArrow")
		f.tex:SetVertexColor(1, 0.9, 0.4)
		f.label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		f.label:SetShadowColor(0, 0, 0, 1)
		f.label:SetShadowOffset(1, -1)
		f:EnableMouse(true)
		if f.SetMouseClickEnabled then f:SetMouseClickEnabled(false) end
		f:SetScript("OnEnter", ArrowEnter)
		f:SetScript("OnLeave", GameTooltip_Hide)
		holder.arrows[i] = f
	end
	return f
end

function X:Build()
	local holder = self.holder
	if not holder then return end
	for _, f in ipairs(holder.arrows) do f:Hide() end
	holder.count = 0
	local T = ns.transports
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	if not (db().crossings and ns.root and ns.root.crossings and T and T.Project and info and info.mapType == ZONE) then
		holder:Hide()
		return
	end
	local count = 0
	for _, c in ipairs(ns.root.crossings) do
		local to = (c[4] == mapID and c[5]) or (c[5] == mapID and c[4])
		local u, v
		if to then u, v = T.Project(mapID, ZONE, c[1], c[2], c[3]) end
		if u and u >= -0.02 and u <= 1.02 and v >= -0.02 and v <= 1.02 then
			count = count + 1
			local f = Arrow(count)
			f.to, f.x, f.y = to, math.min(math.max(u, 0.01), 0.99), math.min(math.max(v, 0.01), 0.99)
			-- out of the zone: away from the zone's middle (the map's aspect counted in)
			local w, h = holder:GetSize()
			local dx, dy = (u - 0.5) * w, (v - 0.5) * h
			local angle = math.atan2(-dx, -dy)   -- 0 = up; the texture points up
			f.tex:SetRotation(angle)
			f.label:SetText(ZoneName(to))
			f.label:ClearAllPoints()
			-- the name on the side of the arrow facing into the zone
			if math.abs(dx) * h > math.abs(dy) * w then
				f.label:SetPoint(dx > 0 and "RIGHT" or "LEFT", f, dx > 0 and "LEFT" or "RIGHT", dx > 0 and -2 or 2, 0)
			else
				f.label:SetPoint(dy > 0 and "BOTTOM" or "TOP", f, dy > 0 and "TOP" or "BOTTOM", 0, dy > 0 and 2 or -2)
			end
			f:Show()
		end
	end
	holder.count = count
	if count == 0 then
		holder:Hide()
		return
	end
	holder:Show()
	self:Place()
end

function X:Place()
	local holder = self.holder
	local canvasScale = WorldMapFrame.ScrollContainer:GetCanvasScale() or 1
	holder.scale = canvasScale
	local width, height = holder:GetSize()
	local s = 1 / math.max(canvasScale, 0.01)
	for i = 1, holder.count or 0 do
		local f = holder.arrows[i]
		f:SetScale(s)
		f:ClearAllPoints()
		f:SetPoint("CENTER", holder, "TOPLEFT", f.x * width / s, -f.y * height / s)
	end
end

-- crossings of a zone, for the travel planner: { { to, cont, x, y }, ... }
function X:Of(mapID)
	local out = {}
	for _, c in ipairs((ns.root and ns.root.crossings) or {}) do
		local to = (c[4] == mapID and c[5]) or (c[5] == mapID and c[4])
		if to then out[#out + 1] = { to, c[1], c[2], c[3] } end
	end
	return out
end

---------------------------------------------------------------------------
function X:Setup()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer and map.ScrollContainer.Child) then return end
	self.hooked = true
	self:Create()
	if map.OnMapChanged then
		hooksecurefunc(map, "OnMapChanged", function() X:Build() end)
	end
	map:HookScript("OnShow", function() X:Build() end)
	map.ScrollContainer.Child:HookScript("OnSizeChanged", function()
		if X.holder:IsShown() then X:Build() end
	end)
	self:Apply()
end

function X:Init()
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				X:Setup()
			end
		end)
	end
	-- learning runs even with the arrows off, so they are there once switched on
	C_Timer.NewTicker(TICK, function()
		local ok, err = pcall(X.Check, X)
		if not ok then last = nil; if ns.debug then geterrorhandler()(err) end end
	end)
end

function X:Apply()
	if not self.hooked then return end
	if WorldMapFrame:IsShown() then self:Build() else self.holder:Hide() end
end
