local ADDON, ns = ...

-- A Mundi button on the world map's edge: a menu to switch Mundi's map features on and off right there.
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
ns.AddMapToggle({ key = "crossings", label = function() return L.WM_CROSSINGS end, order = 21 })
ns.AddMapToggle({ key = "trail", label = function() return L.WM_TRAIL end, order = 40 })
ns.AddMapToggle({ key = "zoneTooltip", label = function() return L.WM_ZONE_TOOLTIP end, order = 31 })
ns.AddMapToggle({ key = "levelMap", label = function() return L.WM_LEVEL_MAP end, order = 30 })
ns.AddMapToggle({ key = "seamless", label = function() return L.WM_SEAMLESS end, order = 59 })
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
	btn:SetScript("OnMouseDown", function(self) self.icon:SetPoint("CENTER", 1, -1) end)
	btn:SetScript("OnMouseUp", function(self) self.icon:SetPoint("CENTER", 0, 0) end)
	btn:SetScript("OnClick", function(self, button)
		GameTooltip:Hide()
		if button == "RightButton" then Mundi_OpenOptions() else B:OpenMenu(self) end
	end)
	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("Mundi", 1, 0.82, 0)
		GameTooltip:AddLine(L.MAP_BUTTON_TT, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", GameTooltip_Hide)
	self.button = btn
	self:Place()
end

-- Top right inside the map, left of Blizzard's own buttons there (tracking filter, ...).
function B:Place()
	local btn, map = self.button, WorldMapFrame
	local sc = map.ScrollContainer
	btn:ClearAllPoints()
	local right, top = sc:GetRight(), sc:GetTop()
	local anchor
	if right and top then
		for _, f in ipairs(map.overlayFrames or {}) do
			if f.IsShown and f:IsShown() and f.GetLeft then
				local l, r, t = f:GetLeft(), f:GetRight(), f:GetTop()
				if l and r and t and right - r < 60 and top - t < 40 and (not anchor or l < anchor:GetLeft()) then
					anchor = f
				end
			end
		end
	end
	if anchor then
		btn:SetPoint("RIGHT", anchor, "LEFT", -2, 0)
	else
		btn:SetPoint("TOPRIGHT", sc, "TOPRIGHT", -6, -6)
	end
end

function B:Setup()
	local map = WorldMapFrame
	if self.hooked or not (map and map.ScrollContainer) then return end
	self.hooked = true
	self:Create()
	map:HookScript("OnShow", function() B:Apply() end)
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
	if db().mapButton and WorldMapFrame:IsShown() then self:Place() end
end
