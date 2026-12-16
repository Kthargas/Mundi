local ADDON, ns = ...

-- Dungeon and raid entrances on the world map: an icon at each entrance with its level range under it,
-- coloured like quest difficulty for your level. The tooltip lists every instance (or wing) there.
-- Mundi's own frames on Blizzard's canvas, like the docks: no map pins, Blizzard's map code is never called.
-- Data: Data/Dungeons.lua (from OpenMap's tables of the game).
local D = {}
ns:RegisterModule("dungeons", D)
local L = ns.L

local ICON_PX = { 14, 20, 24 }   -- world, continent, zone map
local LOOK = {
	dungeon = { atlases = { "Dungeon", "worldquest-icon-dungeon" }, texture = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01" },
	raid = { atlases = { "Raid", "worldquest-icon-raid" }, texture = "Interface\\Icons\\INV_Misc_Head_Dragon_01" },
}

local function db() return ns.db.worldmap end

local function SetLook(tex, kind)
	local look = LOOK[kind]
	for _, atlas in ipairs(look.atlases) do
		if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
			tex:SetAtlas(atlas)
			tex:SetTexCoord(0, 1, 0, 1)
			return
		end
	end
	tex:SetTexture(look.texture)
	tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

---------------------------------------------------------------------------
-- Names and levels
---------------------------------------------------------------------------
local shared   -- instance IDs with more than one entry (wings): the game's name wouldn't say which wing
local names = {}

-- inst = { instanceID, minLevel, maxLevel, raid, nameEN, nameDE }
function D.Name(inst)
	if names[inst] then return names[inst] end
	if not shared then
		local count = {}
		for _, g in ipairs(ns.DUNGEONS) do
			for _, i in ipairs(g) do count[i[1]] = (count[i[1]] or 0) + 1 end
		end
		shared = {}
		for id, n in pairs(count) do shared[id] = n > 1 end
	end
	local locale = GetLocale()
	local name
	if locale == "deDE" and inst[6] then
		name = inst[6]
	elseif locale ~= "enUS" and locale ~= "enGB" and not shared[inst[1]] and GetRealZoneText then
		local ok, real = pcall(GetRealZoneText, inst[1])
		if ok and type(real) == "string" and not ns.IsSecret(real) and real ~= "" then name = real end
	end
	names[inst] = name or inst[5]
	return names[inst]
end

-- level range over all instances of an entrance
local function Range(group)
	local lo, hi
	for _, inst in ipairs(group) do
		lo = math.min(lo or inst[2], inst[2])
		hi = math.max(hi or inst[3], inst[3])
	end
	return lo, hi
end

local function HasRaid(group)
	for _, inst in ipairs(group) do
		if inst[4] then return true end
	end
	return false
end

local function Levels() return ns.levels end

local function LevelColor(lo, hi)
	local V = Levels()
	if V and V.LevelColor then return V.LevelColor(lo, hi) end
	return 1, 0.82, 0
end

local function RangeText(lo, hi)
	if lo == hi then return tostring(lo) end
	return ("%d-%d"):format(lo, hi)
end

-- An entrance in world yards: given, or from its spot on a zone map (nil when the game can't say).
local spots = {}

-- the entry { instanceID, minLevel, maxLevel, ... } of an instance, or nil
local byID
function D.Instance(instanceID)
	if not byID then
		byID = {}
		for _, group in ipairs(ns.DUNGEONS or {}) do
			for _, inst in ipairs(group) do byID[inst[1]] = byID[inst[1]] or inst end
		end
	end
	return byID[instanceID]
end

function D.WorldSpot(group)
	if group.cont then return group.cont, group.x, group.y end
	local s = spots[group]
	if s == nil then
		s = false
		if C_Map.GetWorldPosFromMapPos and CreateVector2D then
			local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, group.map, CreateVector2D(group.x, group.y))
			if ok and cont and pos and not ns.IsSecret(cont) then
				local x, y = pos:GetXY()
				if x and not ns.IsSecret(x) then s = { cont, x, y } end
			end
		end
		spots[group] = s
	end
	if s then return s[1], s[2], s[3] end
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
function D:Create()
	local canvas = WorldMapFrame.ScrollContainer.Child
	local holder = CreateFrame("Frame", nil, canvas)
	holder:SetAllPoints(canvas)
	holder:SetClipsChildren(true)
	holder:EnableMouse(false)
	local T = ns.transports
	holder:SetFrameLevel(((T and T.holder) or canvas):GetFrameLevel() + 5)
	holder.icons = {}
	holder:SetScript("OnUpdate", function()
		local scale = WorldMapFrame.ScrollContainer:GetCanvasScale()
		if scale and scale ~= holder.scale then D:Place() end
	end)
	holder:Hide()
	self.holder = holder
end

local function IconEnter(icon)
	GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
	for _, inst in ipairs(icon.group) do
		local r, g, b = LevelColor(inst[2], inst[3])
		local name = D.Name(inst)
		if inst[4] then name = name .. " " .. L.DUNGEON_RAID end
		GameTooltip:AddDoubleLine(name, RangeText(inst[2], inst[3]), 1, 0.82, 0, r, g, b)
	end
	if D.onClickHint then GameTooltip:AddLine(D.onClickHint, 0.6, 0.6, 0.6) end
	GameTooltip:Show()
end

local function IconLeave()
	GameTooltip:Hide()
end

local function IconClick(icon)
	if D.OnIconClick then D.OnIconClick(icon.group) end
end

local function Icon(i)
	local holder = D.holder
	local f = holder.icons[i]
	if not f then
		f = CreateFrame("Button", nil, holder)
		f:SetFrameLevel(holder:GetFrameLevel() + 2)
		f.tex = f:CreateTexture(nil, "ARTWORK")
		f.tex:SetAllPoints()
		f.label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		f.label:SetPoint("TOP", f, "BOTTOM", 0, -1)
		f.label:SetShadowColor(0, 0, 0, 1)
		f.label:SetShadowOffset(1, -1)
		f:SetScript("OnEnter", IconEnter)
		f:SetScript("OnLeave", IconLeave)
		f:SetScript("OnClick", IconClick)
		holder.icons[i] = f
	end
	-- clicks go on to the map below, unless something (the dungeon atlas) wants them
	f:EnableMouse(true)
	if f.SetMouseClickEnabled then f:SetMouseClickEnabled(D.OnIconClick ~= nil) end
	return f
end

function D:Build()
	local holder = self.holder
	if not holder then return end
	for _, f in ipairs(holder.icons) do f:Hide() end
	holder.count = 0
	local T = ns.transports
	local mapID = WorldMapFrame:GetMapID()
	local info = mapID and C_Map.GetMapInfo(mapID)
	local mapType = info and info.mapType
	if not (ns.DUNGEONS and db().dungeons and T and T.Project
		and (mapType == T.WORLD or mapType == T.CONTINENT or mapType == T.ZONE)) then
		holder:Hide()
		return
	end
	local count = 0
	for _, group in ipairs(ns.DUNGEONS) do
		local u, v
		if group.map == mapID then
			u, v = group.x, group.y
		else
			local cont, x, y = D.WorldSpot(group)
			if cont then u, v = T.Project(mapID, mapType, cont, x, y) end
		end
		if u and u >= 0 and u <= 1 and v >= 0 and v <= 1 then
			count = count + 1
			local f = Icon(count)
			f.group, f.x, f.y = group, u, v
			local px = ICON_PX[mapType] or 20
			f:SetSize(px, px)
			SetLook(f.tex, HasRaid(group) and "raid" or "dungeon")
			local lo, hi = Range(group)
			f.label:SetText(RangeText(lo, hi))
			f.label:SetTextColor(LevelColor(lo, hi))
			f.label:SetShown(mapType ~= T.WORLD)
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

-- keep the icons their size on screen at every zoom
function D:Place()
	local holder = self.holder
	local canvasScale = WorldMapFrame.ScrollContainer:GetCanvasScale() or 1
	holder.scale = canvasScale
	local width, height = holder:GetSize()
	local s = 1 / math.max(canvasScale, 0.01)
	for i = 1, holder.count or 0 do
		local f = holder.icons[i]
		f:SetScale(s)
		f:ClearAllPoints()
		f:SetPoint("CENTER", holder, "TOPLEFT", f.x * width / s, -f.y * height / s)
	end
end

---------------------------------------------------------------------------
function D:Setup()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer and map.ScrollContainer.Child and ns.DUNGEONS) then return end
	self.hooked = true
	self:Create()
	if map.OnMapChanged then
		hooksecurefunc(map, "OnMapChanged", function() D:Build() end)
	end
	map:HookScript("OnShow", function() D:Build() end)
	map.ScrollContainer.Child:HookScript("OnSizeChanged", function()
		if D.holder:IsShown() then D:Place() end
	end)
	self:Apply()
end

function D:Init()
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				D:Setup()
			end
		end)
	end
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LEVEL_UP")
	f:SetScript("OnEvent", function()
		if D.holder and WorldMapFrame:IsShown() then D:Build() end
	end)
end

function D:Apply()
	if not self.hooked then return end
	if WorldMapFrame:IsShown() then self:Build() else self.holder:Hide() end
end
