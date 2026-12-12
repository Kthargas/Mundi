local ADDON, ns = ...

-- A tooltip for the zone under the cursor on a continent map: its level range, how much of it you have
-- explored (the areas still missing light up on the map), its fishing skill next to yours, and the
-- dungeons in it. Mundi's own tooltip and textures; Blizzard's map and its GameTooltip are left alone.
-- Fishing: Data/Fishing.lua.
local Z = {}
ns:RegisterModule("zoneinfo", Z)
local L = ns.L

local CONTINENT = 2   -- Enum.UIMapType
local GLOW = { 1, 0.85, 0.3, 0.55 }

local function db() return ns.db.worldmap end

---------------------------------------------------------------------------
-- Fishing
---------------------------------------------------------------------------
local FISHING_SPELL = 7620

local function FishingName()
	if C_Spell and C_Spell.GetSpellName then
		local ok, name = pcall(C_Spell.GetSpellName, FISHING_SPELL)
		if ok and name then return name end
	end
	if GetSpellInfo then return (GetSpellInfo(FISHING_SPELL)) end
end

-- your Fishing skill (with lures and gear), or nil without Fishing
function Z.FishingSkill()
	if GetProfessions and GetProfessionInfo then
		local _, _, _, fishing = GetProfessions()
		if fishing then
			local _, _, rank, _, _, _, _, modifier = GetProfessionInfo(fishing)
			if rank and not ns.IsSecret(rank) then return rank + (tonumber(modifier) or 0) end
		end
	end
	if GetNumSkillLines and GetSkillLineInfo then
		local name = FishingName()
		for i = 1, GetNumSkillLines() do
			local skill, header, _, rank, _, modifier = GetSkillLineInfo(i)
			if not header and skill and (skill == name or skill == "Fishing" or skill == "Angeln") then
				if rank and not ns.IsSecret(rank) then return rank + (modifier or 0) end
			end
		end
	end
end

-- The skill at which every cast in the zone lands (base + 95), or nil.
-- A cast lands with (skill - base + 5)% chance: below base - 4 nothing bites.
function Z.FishingNeed(mapID)
	local base = ns.FISHING and ns.FISHING[mapID]
	if base then return base + 95, math.max(1, base - 4) end
end

---------------------------------------------------------------------------
-- Dungeons in a zone
---------------------------------------------------------------------------
local inZone   -- [continent map][zone] = { group, ... }

local function DungeonsIn(contMap, zoneID)
	local D, T = ns.dungeons, ns.transports
	if not (ns.DUNGEONS and D and T and T.Project) then return {} end
	inZone = inZone or {}
	local byZone = inZone[contMap]
	if not byZone then
		byZone = {}
		for _, group in ipairs(ns.DUNGEONS) do
			local zone = group.map
			if not zone then
				local cont, x, y = D.WorldSpot(group)
				local u, v
				if cont then u, v = T.Project(contMap, CONTINENT, cont, x, y) end
				local at = u and u >= 0 and u <= 1 and v >= 0 and v <= 1 and C_Map.GetMapInfoAtPosition(contMap, u, v)
				zone = at and at.mapID
			end
			if zone then
				byZone[zone] = byZone[zone] or {}
				table.insert(byZone[zone], group)
			end
		end
		inZone[contMap] = byZone
	end
	return byZone[zoneID] or {}
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
function Z:Create()
	local tip = CreateFrame("GameTooltip", "MundiZoneTooltip", UIParent, "GameTooltipTemplate")
	tip:SetFrameStrata("TOOLTIP")
	self.tip = tip

	-- the missing areas of the zone under the cursor, lit up on the continent map
	local canvas = WorldMapFrame.ScrollContainer.Child
	local glow = CreateFrame("Frame", nil, canvas)
	glow:SetAllPoints(canvas)
	glow:EnableMouse(false)
	local level = canvas:GetFrameLevel() + 2
	local manager = WorldMapFrame.GetPinFrameLevelsManager and WorldMapFrame:GetPinFrameLevelsManager()
	if manager and manager.GetValidFrameLevel then
		local ok, value = pcall(manager.GetValidFrameLevel, manager, "PIN_FRAME_LEVEL_MAP_EXPLORATION")
		if ok and type(value) == "number" then level = value + 1 end
	end
	glow:SetFrameLevel(level)
	glow.textures = {}
	glow:Hide()
	self.glow = glow

	local driver = CreateFrame("Frame", nil, WorldMapFrame)
	local elapsed = 0
	driver:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed >= 0.1 then
			elapsed = 0
			Z:Update()
		elseif Z.zone then
			Z:Follow()   -- the tooltip follows the cursor every frame, the zone is looked up ten times a second
		end
	end)
	driver:SetScript("OnHide", function() Z:Clear() end)
end

function Z:Clear()
	if self.tip then self.tip:Hide() end
	if self.glow then self.glow:Hide() end
	self.zone = nil
end

function Z:Glow(contMap, zoneID, missing)
	local glow = self.glow
	local used = 0
	local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(zoneID)
	local layer = layers and layers[1]
	local left, right, top, bottom = C_Map.GetMapRectOnMap(zoneID, contMap)
	local R = ns.worldreveal
	if layer and left and right > left and bottom > top and R and R.Tiles then
		local w, h = glow:GetSize()
		local sx = (right - left) * w / layer.layerWidth
		local sy = (bottom - top) * h / layer.layerHeight
		local x0, y0 = left * w, top * h
		for key, files in pairs(missing) do
			for _, tile in ipairs(R.Tiles(key, files)) do
				used = used + 1
				local t = glow.textures[used]
				if not t then
					t = glow:CreateTexture(nil, "ARTWORK")
					t:SetBlendMode("ADD")
					glow.textures[used] = t
				end
				t:SetTexture(tile.id)
				t:SetTexCoord(0, tile.right, 0, tile.bottom)
				t:SetSize(tile.w * sx, tile.h * sy)
				t:ClearAllPoints()
				t:SetPoint("TOPLEFT", glow, "TOPLEFT", x0 + tile.x * sx, -(y0 + tile.y * sy))
				t:SetVertexColor(GLOW[1], GLOW[2], GLOW[3], GLOW[4])
				t:Show()
			end
		end
	end
	for i = used + 1, #glow.textures do glow.textures[i]:Hide() end
	glow:SetShown(used > 0)
end

local function Colored(text, r, g, b)
	return ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, text)
end

function Z:Fill(contMap, zone)
	local tip = self.tip
	tip:SetOwner(WorldMapFrame, "ANCHOR_NONE")
	local V = ns.levels
	local lo, hi
	if V and V.GetLevels then lo, hi = V:GetLevels(zone.mapID, zone.name) end
	if lo then
		local r, g, b = V.LevelColor(lo, hi)
		tip:AddDoubleLine(zone.name, lo == hi and tostring(lo) or ("%d-%d"):format(lo, hi), 1, 0.82, 0, r, g, b)
	else
		tip:AddLine(zone.name, 1, 0.82, 0)
	end

	local R = ns.worldreveal
	local done, total, missing
	if R and R.Exploration then done, total, missing = R.Exploration(zone.mapID) end
	if done then
		local full = done == total
		tip:AddDoubleLine(L.ZONE_EXPLORED, L.ZONE_EXPLORED_COUNT:format(done, total), 1, 1, 1,
			full and 0.25 or 1, full and 1 or 0.82, full and 0.25 or 0)
		if not full then tip:AddLine(L.ZONE_EXPLORED_GLOW, 0.6, 0.6, 0.6, true) end
	end

	local need, least = self.FishingNeed(zone.mapID)
	if need then
		local mine = self.FishingSkill()
		local right = tostring(need)
		if mine then
			local r, g, b = 0.25, 1, 0.25
			if mine < least then
				r, g, b = 1, 0.1, 0.1
			elseif mine < need then
				r, g, b = 1, 0.5, 0.25
			end
			right = right .. " " .. Colored(L.ZONE_FISHING_YOU:format(mine), r, g, b)
		end
		tip:AddDoubleLine(L.ZONE_FISHING, right, 1, 1, 1, 1, 1, 1)
	end

	local D = ns.dungeons
	if db().dungeons ~= false and D then
		for _, group in ipairs(DungeonsIn(contMap, zone.mapID)) do
			for _, inst in ipairs(group) do
				local r, g, b = 1, 0.82, 0
				if V and V.LevelColor then r, g, b = V.LevelColor(inst[2], inst[3]) end
				local name = D.Name(inst)
				if inst[4] then name = name .. " " .. L.DUNGEON_RAID end
				tip:AddDoubleLine(name, inst[2] == inst[3] and tostring(inst[2]) or ("%d-%d"):format(inst[2], inst[3]),
					0.8, 0.8, 0.8, r, g, b)
			end
		end
	end
	tip:Show()
	if missing and done < total then self:Glow(contMap, zone.mapID, missing) else self.glow:Hide() end
end

function Z:Update()
	local map = WorldMapFrame
	local mapID = map:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	local zone
	if db().zoneTooltip and info and info.mapType == CONTINENT and map.ScrollContainer:IsMouseOver()
		and not (GameTooltip:IsShown() and GameTooltip:GetOwner() ~= UIParent) then
		local x, y = map.ScrollContainer:GetNormalizedCursorPosition()
		local at = x and C_Map.GetMapInfoAtPosition(mapID, x, y)
		if at and at.mapID ~= mapID and at.name and not ns.IsSecret(at.name) then zone = at end
	end
	if not zone then
		self:Clear()
		return
	end
	if self.zone ~= zone.mapID then
		self.zone = zone.mapID
		self:Fill(mapID, zone)
	end
	self:Follow()
end

-- next to the cursor
function Z:Follow()
	local scale = UIParent:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	self.tip:ClearAllPoints()
	self.tip:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", cx / scale + 24, cy / scale + 8)
end

---------------------------------------------------------------------------
function Z:Setup()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer and map.ScrollContainer.Child) then return end
	self.hooked = true
	self:Create()
	if map.OnMapChanged then hooksecurefunc(map, "OnMapChanged", function() Z:Clear() end) end
	local events = CreateFrame("Frame")
	events:RegisterEvent("MAP_EXPLORATION_UPDATED")
	events:RegisterEvent("SKILL_LINES_CHANGED")
	events:RegisterEvent("PLAYER_LEVEL_UP")
	events:SetScript("OnEvent", function() Z.zone = nil end)
end

function Z:Init()
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				Z:Setup()
			end
		end)
	end
end

function Z:Apply()
	if self.hooked and not db().zoneTooltip then self:Clear() end
end
