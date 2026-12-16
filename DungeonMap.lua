local ADDON, ns = ...

-- The dungeon's map on the world map: opening the map inside a classic dungeon or raid, or clicking a
-- dungeon entrance on the map, shows Blizzard's own map of it (the same pictures as the dungeon atlas, Data/DungeonAtlas.lua), floor by floor, with its
-- bosses numbered. Going to another map with the map's own buttons shows that map again; the Mundi
-- button's menu brings the dungeon back.
-- Mundi's own frame laid over the map's scroll frame: no pins, no data providers, no map calls.
-- The game gives addons no position inside instances, so there is no player arrow on it.
local M = {}
ns:RegisterModule("dungeonMap", M)
local L = ns.L

local PIC_W, PIC_H = 1002, 668   -- the picture in its 1024 x 768 of tiles
local BAR_H = 34                  -- the bar along the bottom
local PAD = 10                    -- room around the picture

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

	-- everything written and clicked lies on a frame above the picture
	local over = CreateFrame("Frame", nil, f)
	over:SetAllPoints(f)
	f.over = over

	-- a bar along the bottom: instance, level, floor; floor arrows and "world map" on the right
	local bar = CreateFrame("Frame", nil, over)
	bar:SetPoint("BOTTOMLEFT", 0, 0)
	bar:SetPoint("BOTTOMRIGHT", 0, 0)
	bar:SetHeight(BAR_H)
	local barBg = bar:CreateTexture(nil, "BACKGROUND")
	barBg:SetAllPoints()
	barBg:SetColorTexture(0, 0, 0, 0.75)
	local line = bar:CreateTexture(nil, "BORDER")
	line:SetPoint("TOPLEFT")
	line:SetPoint("TOPRIGHT")
	line:SetHeight(1)
	line:SetColorTexture(0.8, 0.65, 0.3, 0.5)
	f.bar = bar
	f.name = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	f.name:SetPoint("LEFT", bar, "LEFT", 12, 0)
	f.info = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.info:SetPoint("LEFT", f.name, "RIGHT", 12, -1)

	f.world = Button(bar, L.DMAP_WORLD)
	f.world:SetWidth(math.max(90, (f.world:GetFontString() and f.world:GetFontString():GetStringWidth() or 70) + 24))
	f.world:SetPoint("RIGHT", bar, "RIGHT", -36, 0)
	f.world:SetScript("OnClick", function() M:Hide() end)
	f.next = Button(bar, ">")
	f.next:SetPoint("RIGHT", f.world, "LEFT", -16, 0)
	f.floor = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.floor:SetPoint("RIGHT", f.next, "LEFT", -8, 0)
	f.prev = Button(bar, "<")
	f.prev:SetPoint("RIGHT", f.floor, "LEFT", -8, 0)
	f.prev:SetScript("OnClick", function() M:SetFloor(M.floorIndex - 1) end)
	f.next:SetScript("OnClick", function() M:SetFloor(M.floorIndex + 1) end)

	-- the bosses, top left on the picture's empty parchment
	local legend = CreateFrame("Frame", nil, over)
	local legendBg = legend:CreateTexture(nil, "BACKGROUND")
	legendBg:SetAllPoints()
	legendBg:SetColorTexture(0, 0, 0, 0.55)
	legend.text = legend:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	legend.text:SetPoint("TOPLEFT", 8, -8)
	legend.text:SetJustifyH("LEFT")
	legend.text:SetJustifyV("TOP")
	legend.text:SetSpacing(3)
	legend:Hide()
	f.legend = legend

	-- an entrance with several instances (Scarlet Monastery's wings): one button each, top right
	f.wings = {}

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
	f.pic:SetFrameLevel(level + 1)
	f.over:SetFrameLevel(level + 8)
	if B and B.button and B.button:GetFrameLevel() <= level + 10 then B.button:SetFrameLevel(level + 20) end
	local S = ns.search
	if S and S.box and S.box:GetFrameLevel() <= level + 10 then S.box:SetFrameLevel(level + 20) end
end

-- the picture as large as fits, its 3:2 kept, in the room left by the bar, the buttons in the map's
-- top left corner and a margin
function M:Layout()
	local f = self.frame
	local w, h = f:GetSize()
	if not (w and h) or w <= 0 or h <= 0 then return end
	local left = PAD
	local B = ns.mapButton
	local column = B and B.column
	local last = column and column[#column]
	if last then left = math.max(left, last.x + last.w / 2 + 6) end
	if B and B.button and B.button:IsShown() then
		local bw = B.button:GetWidth()
		local bx = (B.button:GetLeft() or 0) - (f:GetLeft() or 0)
		left = math.max(left, bx + bw + 6)
	end
	local roomW, roomH = w - left - PAD, h - BAR_H - 2 * PAD
	local scale = math.max(0.1, math.min(roomW / PIC_W, roomH / PIC_H))
	local pic = f.pic
	pic:SetSize(PIC_W * scale, PIC_H * scale)
	pic:ClearAllPoints()
	pic:SetPoint("CENTER", f, "TOPLEFT", left + roomW / 2, -(PAD + roomH / 2))
	for i, t in ipairs(pic.tiles) do
		t:SetSize(256 * scale, 256 * scale)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", pic, "TOPLEFT", ((i - 1) % 4) * 256 * scale, -math.floor((i - 1) / 4) * 256 * scale)
	end
	f.legend:ClearAllPoints()
	f.legend:SetPoint("TOPLEFT", pic, "TOPLEFT", 28 * scale, -110 * scale)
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
	if ns.char and self.instanceID and not self.group then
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
	local legend = f.legend
	if #names > 0 then
		legend.text:SetText("|cffffd100" .. L.ATLAS_BOSSES .. "|r\n" .. table.concat(names, "\n"))
		legend:SetSize(legend.text:GetStringWidth() + 16, legend.text:GetStringHeight() + 16)
		legend:Show()
	else
		legend:Hide()
	end
end

-- the floor a wing opens on: its own (by the wing's name), else the first
local function WingFloor(atlas, inst)
	local wing = inst[5]
	local suffix = wing and wing:match(" %- (.+)$")
	for i, floor in ipairs(atlas.floors) do
		if wing and (floor.wing == wing or (suffix and floor.name == suffix)) then return i end
	end
	return 1
end

local function Range(inst)
	return inst[2] == inst[3] and tostring(inst[2]) or ("%d-%d"):format(inst[2], inst[3])
end

-- the instance's level range and kind, coloured for your level
local function Info(inst)
	if not inst then return "" end
	local V = ns.levels
	local r, g, b = 1, 1, 1
	if V and V.LevelColor then r, g, b = V.LevelColor(inst[2], inst[3]) end
	local info = ("|cff%02x%02x%02x%s %s|r"):format(r * 255, g * 255, b * 255, L.ATLAS_LEVEL, Range(inst))
	if inst[4] then info = info .. "  " .. L.DUNGEON_RAID end
	return info
end

local function WingButtons(group, current)
	local f = M.frame
	for _, b in ipairs(f.wings) do b:Hide() end
	if not group or #group < 2 then return end
	local D = ns.dungeons
	local prev
	for i, inst in ipairs(group) do
		local b = f.wings[i]
		if not b then
			b = Button(f.over, "")
			b:SetScript("OnClick", function(self) M:ShowInstance(self.inst, M.group) end)
			f.wings[i] = b
		end
		b.inst = inst
		b:SetText(D and D.Name(inst) or tostring(inst[1]))
		local text = b:GetFontString()
		b:SetWidth((text and text:GetStringWidth() or 80) + 24)
		b:ClearAllPoints()
		if prev then b:SetPoint("TOPRIGHT", prev, "BOTTOMRIGHT", 0, -2) else b:SetPoint("TOPRIGHT", f.pic, "TOPRIGHT", -12, -12) end
		b:SetEnabled(inst ~= current)
		b:Show()
		prev = b
	end
end

function M:Open(atlas, instanceID, title, inst, floorIndex, group)
	local f = self.frame
	self.atlas, self.instanceID, self.group = atlas, instanceID, group
	f.name:SetText(title or "")
	f.info:SetText(Info(inst))
	WingButtons(group, inst)
	self.shownOn = WorldMapFrame:GetMapID()
	self:Level()
	f:Show()
	self:Layout()
	self:SetFloor(floorIndex or 1)
end

-- inside an instance: the one you are in
function M:Show()
	local atlas, instanceID = Current()
	if not (atlas and self.frame and db().dungeonMap) then return self:Hide() end
	local fresh = self.instanceID ~= instanceID or self.group ~= nil
	local floorIndex = (not fresh and self.floorIndex) or GuessFloor(atlas, instanceID)
	local inst = ns.dungeons and ns.dungeons.Instance and ns.dungeons.Instance(instanceID)
	self:Open(atlas, instanceID, GetRealZoneText and GetRealZoneText() or (GetInstanceInfo()), inst, floorIndex)
end

-- a dungeon entrance clicked on the map: that instance (the entrance's others as buttons); false when the
-- game has no map of it
function M:ShowInstance(inst, group)
	local atlas = self.frame and inst and ns.DUNGEON_ATLAS and ns.DUNGEON_ATLAS[inst[1]]
	if not (atlas and atlas.floors and #atlas.floors > 0) then return false end
	local D = ns.dungeons
	self:Open(atlas, inst[1], D and D.Name(inst) or "", inst, WingFloor(atlas, inst), group)
	return true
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
