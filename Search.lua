local ADDON, ns = ...

-- A search field on the world map: "Search" in the Mundi button's menu folds it out to the right of the
-- button; it folds back in once it is empty and you click elsewhere. Zones, dungeons and raids, harbours, and
-- "fishing" (the zones whose fish bite for your skill). Matches light up on the map you are looking at and
-- are listed under the field with where they are; the map itself is never switched.
-- Mundi's own frames; Blizzard's map code is never called.
local F = {}
ns:RegisterModule("search", F)
local L = ns.L

local WORLD, CONTINENT, ZONE = 1, 2, 3
local CONTINENTS = { 1415, 1414, 2521 }
local MAX_LIST = 8
local GLOW_PX = 46
local BOX_W = 170
local OPEN_TIME = 0.15

local function db() return ns.db.worldmap end

local function Lower(s) return (s or ""):lower() end

local function MapName(mapID)
	local info = mapID and C_Map.GetMapInfo(mapID)
	return info and info.name and not ns.IsSecret(info.name) and info.name or nil
end

---------------------------------------------------------------------------
-- What can be found: { name, where, kind, zone = uiMapID } or { ..., cont, x, y } (a world point)
---------------------------------------------------------------------------
local places

local function ZoneAt(cont, x, y)
	local T = ns.transports
	for _, contMap in ipairs(CONTINENTS) do
		local u, v = T.Project(contMap, CONTINENT, cont, x, y)
		if u and u >= 0 and u <= 1 and v >= 0 and v <= 1 then
			local at = C_Map.GetMapInfoAtPosition(contMap, u, v)
			if at and at.mapID ~= contMap then return at.name end
			return MapName(contMap)
		end
	end
end

F.ZoneAt = ZoneAt   -- shared with Atlas.lua

local function Places()
	if places then return places end
	places = {}
	local T, D = ns.transports, ns.dungeons
	local seen = {}
	for _, contMap in ipairs(CONTINENTS) do
		local contName = MapName(contMap)
		for _, child in ipairs(C_Map.GetMapChildrenInfo(contMap, ZONE) or {}) do
			if not seen[child.mapID] and child.name and not ns.IsSecret(child.name) then
				seen[child.mapID] = true
				places[#places + 1] = { name = child.name, where = contName, kind = "zone", zone = child.mapID }
			end
		end
	end
	if ns.DUNGEONS and D and T then
		for _, group in ipairs(ns.DUNGEONS) do
			local cont, x, y = D.WorldSpot(group)
			for _, inst in ipairs(group) do
				local p = { name = D.Name(inst), kind = inst[4] and "raid" or "dungeon", cont = cont, x = x, y = y,
					onMap = group.map, mx = group.x, my = group.y }
				p.where = (cont and ZoneAt(cont, x, y)) or MapName(group.map)
				p.extra = inst[2] == inst[3] and tostring(inst[2]) or ("%d-%d"):format(inst[2], inst[3])
				places[#places + 1] = p
			end
		end
	end
	if ns.TRANSPORTS and T then
		for i, d in ipairs(ns.TRANSPORTS.docks) do
			places[#places + 1] = { name = T.DockName(i), kind = "dock", cont = d[3], x = d[4], y = d[5],
				where = L[T.KIND_TEXT[d[1]]], tag = Lower(L[T.KIND_TEXT[d[1]]] .. " " .. L.SEARCH_HARBOUR) }
		end
	end
	return places
end

function F:Find(text)
	local query = Lower(text):gsub("^%s+", ""):gsub("%s+$", "")
	local found = {}
	if #query < 2 then return found end
	-- "fishing": the zones where your fish bite (all fishing zones without the skill)
	local Z = ns.zoneinfo
	if Z and ns.FISHING and Lower(L.ZONE_FISHING):find(query, 1, true) == 1 then
		local mine = Z.FishingSkill()
		for _, p in ipairs(Places()) do
			local need, least
			if p.zone then need, least = Z.FishingNeed(p.zone) end
			if need and (not mine or mine >= least) then
				found[#found + 1] = { name = p.name, where = p.where, kind = "fishing", zone = p.zone, extra = tostring(need), need = need }
			end
		end
		table.sort(found, function(a, b) return a.need < b.need end)
		return found
	end
	for _, p in ipairs(Places()) do
		if Lower(p.name):find(query, 1, true) or (p.tag and p.tag:find(query, 1, true)) then
			found[#found + 1] = p
		end
	end
	return found
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
function F:Create(button)
	local ok, box = pcall(CreateFrame, "EditBox", nil, button:GetParent(), "SearchBoxTemplate")
	if not ok or not box then
		box = CreateFrame("EditBox", nil, button:GetParent(), "InputBoxTemplate")
	end
	box:SetSize(BOX_W, 20)
	box:SetFrameLevel(button:GetFrameLevel())
	box:SetAutoFocus(false)
	box:SetPoint("LEFT", button, "RIGHT", 6, 0)
	if box.Instructions then box.Instructions:SetText(L.SEARCH_HINT) end
	box:HookScript("OnTextChanged", function(self) F:Update(self:GetText()) end)
	box:HookScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
		F:Close()
	end)
	box:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:HookScript("OnEditFocusLost", function(self)
		if self:GetText() == "" then F:Close() end
	end)
	-- folding out: grows from the button to the right
	box:HookScript("OnUpdate", function(self, elapsed)
		if not self.opening then return end
		self.opening = self.opening + elapsed
		local p = math.min(1, self.opening / OPEN_TIME)
		self:SetWidth(math.max(1, BOX_W * p))
		self:SetAlpha(p)
		if p >= 1 then self.opening = nil end
	end)
	box:Hide()
	box:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:AddLine(L.SEARCH_HINT, 1, 0.82, 0)
		GameTooltip:AddLine(L.SEARCH_TT, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	box:HookScript("OnLeave", GameTooltip_Hide)
	self.box = box

	-- the list under the field
	local made, list = pcall(CreateFrame, "Frame", nil, box, "TooltipBorderedFrameTemplate")
	if not made or not list then
		list = CreateFrame("Frame", nil, box)
		local bg = list:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0, 0, 0, 0.8)
	end
	list:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -8, -2)
	list:SetFrameLevel(box:GetFrameLevel() + 5)
	list.rows = {}
	list:Hide()
	self.list = list

	-- glows on the map
	local canvas = WorldMapFrame.ScrollContainer.Child
	local holder = CreateFrame("Frame", nil, canvas)
	holder:SetAllPoints(canvas)
	holder:SetClipsChildren(true)
	holder:EnableMouse(false)
	local T = ns.transports
	holder:SetFrameLevel(((T and T.holder) or canvas):GetFrameLevel() + 20)
	holder.glows = {}
	local anim = holder:CreateAnimationGroup()
	local fade = anim:CreateAnimation("Alpha")
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0.35)
	fade:SetDuration(0.7)
	anim:SetLooping("BOUNCE")
	anim:Play()
	holder:SetScript("OnUpdate", function()
		local scale = WorldMapFrame.ScrollContainer:GetCanvasScale()
		if scale and scale ~= holder.scale then F:Draw() end
	end)
	holder:Hide()
	self.holder = holder
end

local function Row(i)
	local list = F.list
	local row = list.rows[i]
	if not row then
		row = list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row:SetJustifyH("LEFT")
		row:SetPoint("TOPLEFT", list, "TOPLEFT", 10, -8 - (i - 1) * 14)
		list.rows[i] = row
	end
	return row
end

local KIND_COLOR = { zone = "ffd100", dungeon = "40c0ff", raid = "ff8040", dock = "ffffff", fishing = "60ff60" }

function F:Update(text)
	self.found = self:Find(text or "")
	local list, width = self.list, 0
	local shown = math.min(#self.found, MAX_LIST)
	for i = 1, shown do
		local p = self.found[i]
		local row = Row(i)
		local line = ("|cff%s%s|r"):format(KIND_COLOR[p.kind] or "ffffff", p.name)
		if p.extra then line = line .. " |cffaaaaaa(" .. p.extra .. ")|r" end
		if p.where then line = line .. " |cff888888- " .. p.where .. "|r" end
		row:SetText(line)
		row:Show()
		width = math.max(width, row:GetStringWidth())
	end
	if #self.found > MAX_LIST then
		shown = shown + 1
		local row = Row(shown)
		row:SetText(("|cff888888" .. L.SEARCH_MORE .. "|r"):format(#self.found - MAX_LIST))
		row:Show()
		width = math.max(width, row:GetStringWidth())
	end
	for i = shown + 1, #list.rows do list.rows[i]:Hide() end
	if shown > 0 then
		list:SetSize(width + 20, shown * 14 + 14)
		list:Show()
	elseif #(text or "") >= 2 then
		local row = Row(1)
		row:SetText("|cff888888" .. L.SEARCH_NONE .. "|r")
		row:Show()
		list:SetSize(row:GetStringWidth() + 20, 28)
		list:Show()
	else
		list:Hide()
	end
	self:Draw()
end

-- where a find lies on the map shown (0..1), or nil
local function Spot(p, mapID, mapType)
	local T = ns.transports
	if p.zone then
		if mapID == p.zone then return end
		if mapType == CONTINENT then
			local V = ns.levels
			local spot = V and V.ZoneSpot and V.ZoneSpot(mapID, p.zone)
			if spot then return spot[1], spot[2] end
		end
		local left, right, top, bottom = C_Map.GetMapRectOnMap(p.zone, mapID)
		if left and right > left and (right - left) < 1 then return (left + right) / 2, (top + bottom) / 2 end
		return
	end
	if p.onMap == mapID then return p.mx, p.my end
	if p.cont and T then return T.Project(mapID, mapType, p.cont, p.x, p.y) end
end

function F:Draw()
	local holder = self.holder
	if not holder then return end
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	local mapType = info and info.mapType
	local used = 0
	if self.found and mapType and mapType <= ZONE and mapType >= WORLD then
		local canvasScale = WorldMapFrame.ScrollContainer:GetCanvasScale() or 1
		holder.scale = canvasScale
		local width, height = holder:GetSize()
		local px = GLOW_PX / math.max(canvasScale, 0.01)
		for _, p in ipairs(self.found) do
			local u, v = Spot(p, mapID, mapType)
			if u and u >= 0 and u <= 1 and v >= 0 and v <= 1 then
				used = used + 1
				local t = holder.glows[used]
				if not t then
					t = holder:CreateTexture(nil, "OVERLAY")
					t:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
					t:SetBlendMode("ADD")
					holder.glows[used] = t
				end
				local c = KIND_COLOR[p.kind] or "ffffff"
				t:SetVertexColor(tonumber(c:sub(1, 2), 16) / 255, tonumber(c:sub(3, 4), 16) / 255, tonumber(c:sub(5, 6), 16) / 255)
				t:SetSize(px, px)
				t:ClearAllPoints()
				t:SetPoint("CENTER", holder, "TOPLEFT", u * width, -v * height)
				t:Show()
			end
		end
	end
	for i = used + 1, #holder.glows do holder.glows[i]:Hide() end
	holder:SetShown(used > 0)
end

---------------------------------------------------------------------------
function F:Setup()
	local B = ns.mapButton
	if self.box or not (B and B.button) then return end
	self:Create(B.button)
	local map = WorldMapFrame
	if map.OnMapChanged then hooksecurefunc(map, "OnMapChanged", function() F:Draw() end) end
	map:HookScript("OnHide", function()
		F.box:ClearFocus()
		if F.box:GetText() == "" then F:Close() end
	end)
	map.ScrollContainer.Child:HookScript("OnSizeChanged", function() F:Draw() end)
	self:Apply()
end

function F:Init()
	-- after the Mundi button exists (MapButton.lua makes it when the map loads)
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				F:Setup()
			end
		end)
	end
	local events = CreateFrame("Frame")
	events:RegisterEvent("SKILL_LINES_CHANGED")
	events:SetScript("OnEvent", function()
		if F.box and F.box:GetText() ~= "" then F:Update(F.box:GetText()) end
	end)
end

-- from the Mundi button's menu
function F:Open()
	local box = self.box
	if not box or not (db().mapSearch and db().mapButton) then return end
	if not box:IsShown() then
		box:SetWidth(1)
		box:SetAlpha(0)
		box.opening = 0
		box:Show()
	end
	box:SetFocus()
end

function F:Close()
	local box = self.box
	if not box then return end
	box.opening = nil
	box:Hide()
	if box:GetText() ~= "" then box:SetText("") end
	self.found = nil
	self.list:Hide()
	self:Draw()
end

function F:Apply()
	if not self.box then return end
	if not (db().mapSearch and db().mapButton) then self:Close() end
end
