local ADDON, ns = ...

-- The dungeon atlas: a window of Mundi's own with Blizzard's map of each classic dungeon and raid, floor by
-- floor, its bosses numbered on it, and a list of all instances with their level ranges.
-- Opens with Shift-click on a dungeon entrance on the world map (a plain click shows the dungeon's map on
-- the world map itself, DungeonMap.lua), from the Mundi button's menu or /mundi atlas.
-- Data: Data/DungeonAtlas.lua (maps and bosses) and Data/Dungeons.lua (entrances and levels).
local A = {}
ns:RegisterModule("atlas", A)
local L = ns.L

local PIC_W, PIC_H = 1002, 668     -- the picture in its 1024 x 768 of tiles
local SCALE = 0.72
local LIST_W = 220
local ROW_H = 18

local function Range(inst)
	return inst[2] == inst[3] and tostring(inst[2]) or ("%d-%d"):format(inst[2], inst[3])
end

-- every instance (and wing) once, in the order of the entrances
local entries
local function Entries()
	if entries then return entries end
	entries = {}
	for _, group in ipairs(ns.DUNGEONS or {}) do
		for _, inst in ipairs(group) do entries[#entries + 1] = { inst = inst, group = group } end
	end
	local D = ns.dungeons
	table.sort(entries, function(a, b)
		if a.inst[2] ~= b.inst[2] then return a.inst[2] < b.inst[2] end
		return D.Name(a.inst) < D.Name(b.inst)
	end)
	return entries
end

-- the floor a wing opens on: its own (by the wing's name), else the first
local function FirstFloor(atlas, inst)
	local wing = inst[5]
	local suffix = wing:match(" %- (.+)$")
	for i, floor in ipairs(atlas.floors) do
		if floor.wing == wing or (suffix and floor.name == suffix) then return i end
	end
	return 1
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local function Button(parent, text, w)
	local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
	if not ok then b = CreateFrame("Button", nil, parent) end
	b:SetSize(w or 24, 22)
	b:SetText(text)
	return b
end

function A:Create()
	local pw, ph = PIC_W * SCALE, PIC_H * SCALE
	local ok, f = pcall(CreateFrame, "Frame", "MundiAtlasFrame", UIParent, "BasicFrameTemplateWithInset")
	if not ok then
		f = CreateFrame("Frame", "MundiAtlasFrame", UIParent)
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0.05, 0.05, 0.05, 0.95)
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 2, 2)
	end
	f:SetSize(LIST_W + pw + 36, ph + 110)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")   -- over the world map
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	local title = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	if not f.TitleText then title:SetPoint("TOP", 0, -6) end
	title:SetText(L.ATLAS_TITLE)

	-- the list of instances
	local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 10, -30)
	scroll:SetSize(LIST_W - 26, ph + 70)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(LIST_W - 26, 1)
	scroll:SetScrollChild(content)
	f.rows = {}
	for i, e in ipairs(Entries()) do
		local row = CreateFrame("Button", nil, content)
		row:SetSize(LIST_W - 26, ROW_H)
		row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
		row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		row.sel = row:CreateTexture(nil, "BACKGROUND")
		row.sel:SetAllPoints()
		row.sel:SetColorTexture(1, 0.82, 0, 0.18)
		row.sel:Hide()
		row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.text:SetPoint("LEFT", 4, 0)
		row.text:SetPoint("RIGHT", -36, 0)
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		row.level = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.level:SetPoint("RIGHT", -4, 0)
		row.entry = e
		row:SetScript("OnClick", function(self) A:Show(self.entry.inst) end)
		f.rows[i] = row
	end
	content:SetHeight(#f.rows * ROW_H)

	-- the map
	local pic = CreateFrame("Frame", nil, f)
	pic:SetSize(pw, ph)
	pic:SetPoint("TOPLEFT", LIST_W, -58)
	pic:SetClipsChildren(true)
	pic.tiles = {}
	for i = 1, 12 do
		local t = pic:CreateTexture(nil, "ARTWORK")
		t:SetSize(256 * SCALE, 256 * SCALE)
		t:SetPoint("TOPLEFT", ((i - 1) % 4) * 256 * SCALE, -math.floor((i - 1) / 4) * 256 * SCALE)
		pic.tiles[i] = t
	end
	pic.none = pic:CreateFontString(nil, "OVERLAY", "GameFontDisableLarge")
	pic.none:SetPoint("CENTER")
	pic.none:SetText(L.ATLAS_NO_MAP)
	pic.pins = {}
	f.pic = pic

	f.name = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	f.name:SetPoint("TOPLEFT", pic, "TOPLEFT", 0, 24)
	f.info = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.info:SetPoint("LEFT", f.name, "RIGHT", 10, -1)

	f.prev = Button(f, "<")
	f.next = Button(f, ">")
	f.next:SetPoint("BOTTOMRIGHT", pic, "TOPRIGHT", 0, 4)
	f.floor = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.floor:SetPoint("RIGHT", f.next, "LEFT", -8, 0)
	f.prev:SetPoint("RIGHT", f.floor, "LEFT", -8, 0)
	f.prev:SetScript("OnClick", function() A:SetFloor(A.floorIndex - 1) end)
	f.next:SetScript("OnClick", function() A:SetFloor(A.floorIndex + 1) end)

	f.bosses = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.bosses:SetPoint("TOPLEFT", pic, "BOTTOMLEFT", 0, -8)
	f.bosses:SetPoint("TOPRIGHT", pic, "BOTTOMRIGHT", 0, -8)
	f.bosses:SetJustifyH("LEFT")
	f.bosses:SetJustifyV("TOP")
	self.frame = f
end

local function Pin(i)
	local pic = A.frame.pic
	local p = pic.pins[i]
	if not p then
		p = CreateFrame("Frame", nil, pic)
		p:SetSize(20, 20)
		p.back = p:CreateTexture(nil, "BACKGROUND")
		p.back:SetAllPoints()
		p.back:SetTexture(ns.ROUND_MASK)
		p.back:SetVertexColor(0.55, 0.05, 0.05, 0.9)
		p.num = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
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

function A:SetFloor(index)
	local f, atlas = self.frame, self.atlas
	local pic = f.pic
	for _, p in ipairs(pic.pins) do p:Hide() end
	if not atlas then
		for _, t in ipairs(pic.tiles) do t:Hide() end
		pic.none:Show()
		f.prev:Hide()
		f.next:Hide()
		f.floor:SetText("")
		f.bosses:SetText("")
		return
	end
	local count = #atlas.floors
	index = math.max(1, math.min(index, count))
	self.floorIndex = index
	local floor = atlas.floors[index]
	for i, t in ipairs(pic.tiles) do
		t:SetTexture(floor.tiles[i])
		t:Show()
	end
	pic.none:Hide()
	f.prev:SetShown(count > 1)
	f.next:SetShown(count > 1)
	f.prev:SetEnabled(index > 1)
	f.next:SetEnabled(index < count)
	local name = floor.name or ""
	f.floor:SetText(count > 1 and ("%s (%d/%d)"):format(name, index, count) or name)
	-- the bosses: numbered floor by floor, pins on this floor
	local names, pins = {}, 0
	for n, b in ipairs(atlas.bosses) do
		local here = b[2] == index
		names[#names + 1] = (here and "|cffffd100%d|r %s" or "|cff888888%d %s|r"):format(n, b[1])
		if here then
			pins = pins + 1
			local p = Pin(pins)
			p.boss = b[1]
			p.num:SetText(n)
			p:ClearAllPoints()
			p:SetPoint("CENTER", pic, "TOPLEFT", b[3] * PIC_W * SCALE, -b[4] * PIC_H * SCALE)
			p:Show()
		end
	end
	f.bosses:SetText(#names > 0 and (L.ATLAS_BOSSES .. " " .. table.concat(names, ",  ")) or "")
end

function A:Show(inst)
	if not self.frame then self:Create() end
	local f = self.frame
	local D = ns.dungeons
	inst = inst or (self.inst) or Entries()[1].inst
	self.inst = inst
	self.atlas = ns.DUNGEON_ATLAS and ns.DUNGEON_ATLAS[inst[1]]
	f.name:SetText(D.Name(inst))
	local where
	for _, e in ipairs(Entries()) do
		if e.inst == inst then
			local cont, x, y = D.WorldSpot(e.group)
			local S = ns.search
			if cont and S and S.ZoneAt then where = S.ZoneAt(cont, x, y) end
		end
	end
	local V = ns.levels
	local r, g, b = 1, 1, 1
	if V and V.LevelColor then r, g, b = V.LevelColor(inst[2], inst[3]) end
	local info = ("|cff%02x%02x%02x%s %s|r"):format(r * 255, g * 255, b * 255, L.ATLAS_LEVEL, Range(inst))
	if inst[4] then info = info .. "  " .. L.DUNGEON_RAID end
	if where then info = info .. "  |cffaaaaaa" .. where .. "|r" end
	f.info:SetText(info)
	for _, row in ipairs(f.rows) do
		local e = row.entry
		row.text:SetText(D.Name(e.inst))
		row.level:SetText(Range(e.inst))
		local lr, lg, lb = 1, 1, 1
		if V and V.LevelColor then lr, lg, lb = V.LevelColor(e.inst[2], e.inst[3]) end
		row.level:SetTextColor(lr, lg, lb)
		if e.inst[4] then row.text:SetTextColor(1, 0.6, 0.35) else row.text:SetTextColor(1, 1, 1) end
		row.sel:SetShown(e.inst == inst)
	end
	self:SetFloor(self.atlas and FirstFloor(self.atlas, inst) or 1)
	f:Show()
end

function A:Toggle(inst)
	if self.frame and self.frame:IsShown() and (not inst or inst == self.inst) then
		self.frame:Hide()
	else
		self:Show(inst)
	end
end

function A:Init()
	local D = ns.dungeons
	if D then
		-- a click on an entrance opens its first instance (the one clicked, for an entrance of one)
		-- on the world map itself (Mundi's dungeon map), Shift-click or no map of it: this window
		D.OnIconClick = function(group)
			local M = ns.dungeonMap
			if IsShiftKeyDown() or not (M and M:ShowInstance(group[1], group)) then A:Show(group[1]) end
		end
		D.onClickHint = L.ATLAS_CLICK
	end
end

function A:Apply() end
