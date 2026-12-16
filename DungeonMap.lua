local ADDON, ns = ...

-- The dungeon's map on the world map: opening the map inside a classic dungeon or raid shows Blizzard's
-- own map of it (the same pictures as the dungeon atlas, Data/DungeonAtlas.lua), floor by floor, with its
-- bosses numbered. Going to another map with the map's own buttons shows that map again; the Mundi
-- button's menu brings the dungeon back.
-- Mundi's own frame laid over the map's scroll frame: no pins, no data providers, no map calls.
-- The game gives addons no position inside instances, so there is no player arrow on it.
local M = {}
ns:RegisterModule("dungeonMap", M)
local L = ns.L

local PIC_W, PIC_H = 1002, 668   -- the picture in its 1024 x 768 of tiles

local function db() return ns.db.worldmap end

-- the atlas entry of the instance you are in, or nil
local function Current()
	if not (IsInInstance and GetInstanceInfo) then return end
	local inside, kind = IsInInstance()
	if not inside or (kind ~= "party" and kind ~= "raid") then return end
	local instanceID = select(8, GetInstanceInfo())
	local atlas = instanceID and ns.DUNGEON_ATLAS and ns.DUNGEON_ATLAS[instanceID]
	if atlas and atlas.floors and #atlas.floors > 0 then return atlas, instanceID end
end

function M:Available()
	return self.frame ~= nil and db().dungeonMap and Current() ~= nil
end

function M:IsShown()
	return self.frame and self.frame:IsShown()
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------
local function Pin(i)
	local pic = M.frame.pic
	local p = pic.pins[i]
	if not p then
		p = CreateFrame("Frame", nil, pic)
		p:SetSize(22, 22)
		p.back = p:CreateTexture(nil, "BACKGROUND")
		p.back:SetAllPoints()
		p.back:SetTexture(ns.ROUND_MASK)
		p.back:SetVertexColor(0.55, 0.05, 0.05, 0.9)
		p.num = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		p.num:SetPoint("CENTER", 0, 0)
		p:EnableMouse(true)
		p:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(self.boss, 1, 0.82, 0)
			GameTooltip:Show()
		end)
		p:SetScript("OnLeave", GameTooltip_Hide)
		pic.pins[i] = p
	end
	return p
end

local function Button(parent, text)
	local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
	if not ok then b = CreateFrame("Button", nil, parent) end
	b:SetSize(24, 22)
	b:SetText(text)
	return b
end

function M:Create()
	local map = WorldMapFrame
	local sc = map.ScrollContainer
	local f = CreateFrame("Frame", nil, sc)
	f:SetAllPoints(sc)
	f:SetClipsChildren(true)
	-- over the map and its pins; the map's own buttons and the Mundi button stay above (see Level)
	f:EnableMouse(true)          -- clicks don't reach the map below
	f:EnableMouseWheel(true)     -- nor does the wheel (no zooming of the hidden map)
	f:SetScript("OnMouseWheel", function() end)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0, 0, 0, 1)
	f:Hide()

	local pic = CreateFrame("Frame", nil, f)
	pic:SetClipsChildren(true)
	pic.tiles = {}
	for i = 1, 12 do pic.tiles[i] = pic:CreateTexture(nil, "ARTWORK") end
	pic.pins = {}
	f.pic = pic

	-- the instance and floor, bottom left; floors and "world map" bottom right
	f.name = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	f.name:SetPoint("BOTTOMLEFT", 12, 34)
	f.floor = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.floor:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 0, -4)
	f.bosses = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.bosses:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
	f.bosses:SetJustifyH("LEFT")
	f.bosses:SetJustifyV("TOP")

	f.world = Button(f, L.DMAP_WORLD)
	f.world:SetWidth(math.max(90, (f.world:GetFontString() and f.world:GetFontString():GetStringWidth() or 70) + 24))
	f.world:SetPoint("BOTTOMRIGHT", -40, 10)
	f.world:SetScript("OnClick", function() M:Hide() end)
	f.next = Button(f, ">")
	f.next:SetPoint("RIGHT", f.world, "LEFT", -12, 0)
	f.prev = Button(f, "<")
	f.prev:SetPoint("RIGHT", f.next, "LEFT", -4, 0)
	f.prev:SetScript("OnClick", function() M:SetFloor(M.floorIndex - 1) end)
	f.next:SetScript("OnClick", function() M:SetFloor(M.floorIndex + 1) end)

	f:SetScript("OnSizeChanged", function() M:Layout() end)
	self.frame = f
end

-- over everything on the canvas, under the buttons in the map's corner (the Mundi button among them)
function M:Level()
	local f, sc = self.frame, WorldMapFrame.ScrollContainer
	local level = sc.Child:GetFrameLevel() + 1000
	local B = ns.mapButton
	local lowest
	for _, c in ipairs(B and B.column or {}) do
		local l = c.frame.GetFrameLevel and c.frame:GetFrameLevel()
		if l and (not lowest or l < lowest) then lowest = l end
	end
	if lowest and lowest - 1 > sc.Child:GetFrameLevel() + 50 then level = math.min(level, lowest - 1) end
	f:SetFrameLevel(level)
	if B and B.button and B.button:GetFrameLevel() <= level + 10 then B.button:SetFrameLevel(level + 20) end
	local S = ns.search
	if S and S.box and S.box:GetFrameLevel() <= level + 10 then S.box:SetFrameLevel(level + 20) end
end

-- the picture as large as fits, its 3:2 kept, in the middle
function M:Layout()
	local f = self.frame
	local w, h = f:GetSize()
	if not (w and h) or w <= 0 or h <= 0 then return end
	local scale = math.min(w / PIC_W, (h - 30) / PIC_H)
	local pic = f.pic
	pic:SetSize(PIC_W * scale, PIC_H * scale)
	pic:ClearAllPoints()
	pic:SetPoint("CENTER", f, "CENTER", 0, 10)
	for i, t in ipairs(pic.tiles) do
		t:SetSize(256 * scale, 256 * scale)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", pic, "TOPLEFT", ((i - 1) % 4) * 256 * scale, -math.floor((i - 1) / 4) * 256 * scale)
	end
	self.scale = scale
	if self.atlas then self:SetFloor(self.floorIndex or 1) end
end

-- which floor to open on: the one named like the sub-zone you stand in (English names), else the last seen
local function GuessFloor(atlas, instanceID)
	local here = { GetSubZoneText and GetSubZoneText() or "", GetMinimapZoneText and GetMinimapZoneText() or "" }
	for i, floor in ipairs(atlas.floors) do
		for _, text in ipairs(here) do
			if text ~= "" and not ns.IsSecret(text) and (floor.name == text or floor.wing == text) then return i end
		end
	end
	local last = ns.char and ns.char.dungeonFloor and ns.char.dungeonFloor[instanceID]
	return last or 1
end

function M:SetFloor(index)
	local f, atlas = self.frame, self.atlas
	if not atlas then return end
	local pic, scale = f.pic, self.scale or 1
	for _, p in ipairs(pic.pins) do p:Hide() end
	local count = #atlas.floors
	index = math.max(1, math.min(index, count))
	self.floorIndex = index
	if ns.char and self.instanceID then
		ns.char.dungeonFloor = ns.char.dungeonFloor or {}
		ns.char.dungeonFloor[self.instanceID] = index
	end
	local floor = atlas.floors[index]
	for i, t in ipairs(pic.tiles) do
		t:SetTexture(floor.tiles[i])
		t:Show()
	end
	f.prev:SetShown(count > 1)
	f.next:SetShown(count > 1)
	f.prev:SetEnabled(index > 1)
	f.next:SetEnabled(index < count)
	local name = floor.name or ""
	f.floor:SetText(count > 1 and ("%s (%d/%d)"):format(name, index, count) or name)
	local names, pins = {}, 0
	for n, b in ipairs(atlas.bosses or {}) do
		local here = b[2] == index
		names[#names + 1] = (here and "|cffffd100%d|r  %s" or "|cff888888%d  %s|r"):format(n, b[1])
		if here then
			pins = pins + 1
			local p = Pin(pins)
			p.boss = b[1]
			p.num:SetText(n)
			p:ClearAllPoints()
			p:SetPoint("CENTER", pic, "TOPLEFT", b[3] * PIC_W * scale, -b[4] * PIC_H * scale)
			p:Show()
		end
	end
	f.bosses:SetText(#names > 0 and (L.ATLAS_BOSSES .. "\n" .. table.concat(names, "\n")) or "")
end

function M:Show()
	local atlas, instanceID = Current()
	if not (atlas and self.frame and db().dungeonMap) then return self:Hide() end
	local f = self.frame
	local fresh = self.instanceID ~= instanceID
	self.atlas, self.instanceID = atlas, instanceID
	f.name:SetText(GetRealZoneText and GetRealZoneText() or (GetInstanceInfo()))
	self.shownOn = WorldMapFrame:GetMapID()
	self:Level()
	f:Show()
	self:Layout()
	self:SetFloor(fresh and GuessFloor(atlas, instanceID) or self.floorIndex or GuessFloor(atlas, instanceID))
end

function M:Hide()
	if self.frame then self.frame:Hide() end
	self.shownOn = nil
end

function M:Toggle()
	if self:IsShown() then self:Hide() else self:Show() end
end

---------------------------------------------------------------------------
function M:Setup()
	local map = WorldMapFrame
	if self.frame or not (map and map.ScrollContainer and map.ScrollContainer.Child) then return end
	self:Create()
	-- on opening the map: the dungeon, once the map has picked what it shows
	map:HookScript("OnShow", function()
		if C_Timer and C_Timer.After then
			C_Timer.After(0, function() if map:IsShown() then M:Show() end end)
		else
			M:Show()
		end
	end)
	map:HookScript("OnHide", function() M:Hide() end)
	-- another map chosen on the map itself: show that one
	if map.OnMapChanged then
		hooksecurefunc(map, "OnMapChanged", function()
			if M:IsShown() and M.shownOn and map:GetMapID() ~= M.shownOn then M:Hide() end
		end)
	end
end

function M:Init()
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				M:Setup()
			end
		end)
	end
	-- leaving the dungeon with the map open
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:SetScript("OnEvent", function()
		if M:IsShown() and not Current() then M:Hide() end
	end)
end

function M:Apply()
	if not self.frame then return end
	if not db().dungeonMap then
		self:Hide()
	elseif WorldMapFrame:IsShown() and not self:IsShown() and Current() and self.wasOff then
		self:Show()
	end
	self.wasOff = not db().dungeonMap
end
