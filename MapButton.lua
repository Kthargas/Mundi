local ADDON, ns = ...

-- A Mundi button on the world map, top left with the other addons' buttons: a menu to switch Mundi's map
-- features on and off right there, the search, the planner and the dungeon atlas.
-- Mundi's own button on top of the map's border (like the resize grip), so Blizzard's map code isn't touched.
-- Other files add their switches with ns.AddMapToggle.
local B = {}
ns:RegisterModule("mapButton", B)
local L = ns.L

local function db() return ns.db.worldmap end

-- { key = field in ns.db.worldmap, label, order }; a list of choices instead of on/off: choices = { { value, label }, ... }
local toggles = {}

function ns.AddMapToggle(entry)
	toggles[#toggles + 1] = entry
	table.sort(toggles, function(a, b) return (a.order or 50) < (b.order or 50) end)
end

ns.AddMapToggle({ key = "transports", label = function() return L.WM_TRANSPORTS end, order = 10 })
ns.AddMapToggle({ key = "transportRoutes", label = function() return L.WM_TRANSPORT_ROUTES end, order = 11 })
ns.AddMapToggle({ key = "ships", label = function() return L.WM_SHIPS end, order = 12 })
ns.AddMapToggle({ key = "minimapShips", label = function() return L.WM_MINIMAP_SHIPS end, order = 13 })
ns.AddMapToggle({ key = "dungeons", label = function() return L.WM_DUNGEONS end, order = 20 })
ns.AddMapToggle({ key = "dungeonMap", label = function() return L.WM_DUNGEON_MAP end, order = 22 })
ns.AddMapToggle({ key = "crossings", label = function() return L.WM_CROSSINGS end, order = 21 })
ns.AddMapToggle({ key = "trail", label = function() return L.WM_TRAIL end, order = 40 })
ns.AddMapToggle({ key = "zoneTooltip", label = function() return L.WM_ZONE_TOOLTIP end, order = 31 })
ns.AddMapToggle({ key = "levelMap", label = function() return L.WM_LEVEL_MAP end, order = 30 })
ns.AddMapToggle({ key = "detail", label = function() return L.WM_DETAIL end, order = 60 })
ns.AddMapToggle({ key = "fog", label = function() return L.WM_FOG end, order = 61, choices = {
	{ "BLIZZARD", function() return L.WM_FOG_ON end },
	{ "SHOW", function() return L.WM_FOG_OFF end },
	{ "DIM", function() return L.WM_FOG_DIM end },
} })

local function Set(key, value)
	db()[key] = value
	ns:ApplyAll()
end

local function Text(label) return type(label) == "function" and label() or label end

function B:OpenMenu(owner)
	if not (MenuUtil and MenuUtil.CreateContextMenu) then
		Mundi_OpenOptions()
		return
	end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(L.TITLE)
		for _, t in ipairs(toggles) do
			if db()[t.key] ~= nil then
				if t.choices then
					local sub = root:CreateButton(Text(t.label))
					for _, c in ipairs(t.choices) do
						sub:CreateRadio(Text(c[2]), function() return db()[t.key] == c[1] end, function() Set(t.key, c[1]) end)
					end
				else
					root:CreateCheckbox(Text(t.label), function() return db()[t.key] end,
						function() Set(t.key, not db()[t.key]) end)
				end
			end
		end
		root:CreateDivider()
		local S = ns.search
		if S and S.box and db().mapSearch then root:CreateButton(L.SEARCH_MENU, function() S:Open() end) end
		local M = ns.dungeonMap
		if M and M:Available() then
			root:CreateButton(M:IsShown() and L.DMAP_HIDE or L.DMAP_SHOW, function() M:Toggle() end)
		end
		local P = ns.planner
		local goal = P and P.hooked and P:CanPlan()
		if goal then root:CreateButton(L.PLAN_HERE_MENU, function() P:Plan(goal) end) end
		if P and P.goal then root:CreateButton(L.PLAN_CLEAR, function() P:Clear() end) end
		if ns.atlas then root:CreateButton(L.ATLAS_TITLE, function() ns.atlas:Toggle() end) end
		root:CreateButton(L.MAP_BUTTON_OPTIONS, function() Mundi_OpenOptions() end)
	end)
end

function B:Create()
	local map = WorldMapFrame
	local border = map.BorderFrame or map
	local btn = CreateFrame("Button", nil, border)
	btn:SetSize(28, 28)
	btn:SetFrameStrata(border:GetFrameStrata())
	btn:SetFrameLevel(border:GetFrameLevel() + 700)
	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local background = btn:CreateTexture(nil, "BACKGROUND")
	btn.background = background
	background:SetSize(22, 22)
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	background:SetPoint("CENTER")
	local icon = btn:CreateTexture(nil, "ARTWORK")
	icon:SetSize(18, 18)
	icon:SetPoint("CENTER")
	icon:SetTexture(ns.ICON)
	btn.icon = icon
	local ring = btn:CreateTexture(nil, "OVERLAY")
	ring:SetSize(46, 46)
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	ring:SetPoint("TOPLEFT")
	btn.ring = ring
	btn:SetScript("OnMouseDown", function(self) self.icon:SetPoint("CENTER", 1, -1) end)
	btn:SetScript("OnMouseUp", function(self) self.icon:SetPoint("CENTER", 0, 0) end)
	btn:SetScript("OnClick", function(self, button)
		GameTooltip:Hide()
		if button == "RightButton" then Mundi_OpenOptions() else B:OpenMenu(self) end
	end)
	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Mundi", 1, 0.82, 0)
		GameTooltip:AddLine(L.MAP_BUTTON_TT, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", GameTooltip_Hide)
	self.button = btn
	self:Place()
end

-- Top left inside the map, in the column of buttons other addons (and the game) put there; below the
-- last of them. Only their positions are read, Mundi's button is anchored to the map's own scroll frame.
local function Candidates(sc, own)
	local list, seen = {}, {}
	local scale = sc:GetEffectiveScale()
	local left, top, height = sc:GetLeft(), sc:GetTop(), sc:GetHeight()
	if not (left and top and height) then return list end
	local function Look(f)
		if not f or seen[f] or f == own or f == sc.Child then return end
		seen[f] = true
		if (f.IsForbidden and f:IsForbidden()) or not (f.IsShown and f:IsShown() and f.GetLeft) then return end
		if f.IsObjectType and not f:IsObjectType("Button") and not f:IsMouseEnabled() then return end
		local fl, ft = f:GetLeft(), f:GetTop()
		local w, h = f:GetSize()
		if not (fl and ft and w and h) then return end
		local k = f:GetEffectiveScale() / scale
		fl, ft, w, h = fl * k, ft * k, w * k, h * k
		if w >= 14 and w <= 48 and h >= 14 and h <= 48 and fl - left >= -4 and fl - left <= 60
			and top - ft >= -4 and top - ft <= height * 0.7 then
			list[#list + 1] = { frame = f, x = fl - left + w / 2, top = top - ft, bottom = top - ft + h, w = w }
		end
	end
	local map = WorldMapFrame
	for _, f in ipairs(map.overlayFrames or {}) do Look(f) end
	for _, parent in ipairs({ map, map.BorderFrame, sc }) do
		if parent and parent.GetChildren then
			for _, f in ipairs({ parent:GetChildren() }) do Look(f) end
		end
	end
	return list
end

-- the column: the buttons under the topmost one, one below the other
local function Column(sc, own)
	local list = Candidates(sc, own)
	table.sort(list, function(a, b) return a.top < b.top end)
	local first = list[1]
	if not first then return end
	local column, last = { first }, first
	for i = 2, #list do
		local c = list[i]
		if math.abs(c.x - first.x) <= 10 and c.top >= last.bottom - 6 and c.top - last.bottom <= 30 then
			column[#column + 1] = c
			last = c
		end
	end
	return column
end

local function SetButtonSize(btn, size)
	btn:SetSize(size, size)
	local k = size / 28
	btn.background:SetSize(22 * k, 22 * k)
	btn.icon:SetSize(18 * k, 18 * k)
	btn.ring:SetSize(46 * k, 46 * k)
end

function B:Place()
	local btn, map = self.button, WorldMapFrame
	local sc = map.ScrollContainer
	btn:ClearAllPoints()
	local column = Column(sc, btn)
	if column then
		local first, last = column[1], column[#column]
		local gap = 4
		if #column > 1 then gap = math.max(0, (last.top - first.top) / (#column - 1) - first.w) end
		local size = math.max(24, math.min(36, last.w))
		SetButtonSize(btn, size)
		btn:SetPoint("TOP", sc, "TOPLEFT", last.x, -(last.bottom + gap))
		self.column = column
	else
		SetButtonSize(btn, 28)
		btn:SetPoint("TOPLEFT", sc, "TOPLEFT", 8, -8)
		self.column = nil
	end
end

-- Other addons make their buttons late or move them: place again a moment after the map opens.
function B:PlaceSoon()
	if not (C_Timer and C_Timer.After) then return self:Place() end
	self:Place()
	C_Timer.After(0.2, function() if B.button:IsShown() then B:Place() end end)
	C_Timer.After(1, function() if B.button:IsShown() then B:Place() end end)
end

function B:Setup()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer) then return end
	self.hooked = true
	self:Create()
	map:HookScript("OnShow", function() B:Apply() end)
	map.ScrollContainer:HookScript("OnSizeChanged", function()
		if B.button:IsShown() then B:Place() end
	end)
	self:Apply()
end

function B:Init()
	if WorldMapFrame then
		self:Setup()
	else
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(frame, _, name)
			if name == "Blizzard_WorldMap" then
				frame:UnregisterEvent("ADDON_LOADED")
				B:Setup()
			end
		end)
	end
end

function B:Apply()
	if not self.button then return end
	self.button:SetShown(db().mapButton)
	if db().mapButton and WorldMapFrame:IsShown() then self:PlaceSoon() end
end
