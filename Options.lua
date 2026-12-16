local ADDON, ns = ...
local L = ns.L

-- Options in Blizzard's own settings window (Esc > Options > AddOns > Mundi), built only from
-- the stock Settings controls so it looks and behaves like every other game option.

local O = { settings = {} }
ns.options = O

local function ListOptions(list)
	return function()
		local container = Settings.CreateControlTextContainer()
		for _, item in ipairs(list) do
			container:Add(item.key, item.label)
		end
		return container:GetData()
	end
end

function O:Proxy(category, section, field, varType, name)
	local variable = "MUNDI_" .. section:upper() .. "_" .. field:upper()
	local default = ns.DEFAULTS[section][field]
	local setting = Settings.RegisterProxySetting(category, variable, varType, name, default,
		function() return ns.db[section][field] end,
		function(value)
			ns.db[section][field] = value
			ns:ApplyAll()
		end)
	self.settings[#self.settings + 1] = setting
	return setting
end

function O:Checkbox(category, section, field, name, tooltip)
	local setting = self:Proxy(category, section, field, Settings.VarType.Boolean, name)
	return Settings.CreateCheckbox(category, setting, tooltip), setting
end

function O:Slider(category, section, field, name, tooltip, minValue, maxValue, step, formatter)
	local setting = self:Proxy(category, section, field, Settings.VarType.Number, name)
	local options = Settings.CreateSliderOptions(minValue, maxValue, step)
	options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatter or function(value)
		return tostring(math.floor(value + 0.5))
	end)
	return Settings.CreateSlider(category, setting, options, tooltip), setting
end

function O:Dropdown(category, section, field, name, tooltip, list)
	local setting = self:Proxy(category, section, field, Settings.VarType.String, name)
	return Settings.CreateDropdown(category, setting, ListOptions(list), tooltip), setting
end

local function CVarExists(name)
	if C_CVar and C_CVar.GetCVarInfo then
		return C_CVar.GetCVarInfo(name) ~= nil
	end
	return GetCVar(name) ~= nil
end

function O:CVarCheckbox(category, cvar, variable, name, tooltip)
	if not CVarExists(cvar) then return end
	local default = GetCVarDefault and GetCVarDefault(cvar) == "1" or false
	local setting = Settings.RegisterProxySetting(category, variable, Settings.VarType.Boolean, name, default,
		function() return GetCVarBool(cvar) end,
		function(value)
			SetCVar(cvar, value and "1" or "0")
		end)
	return Settings.CreateCheckbox(category, setting, tooltip), setting
end

local function Header(layout, text)
	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
end

local function DependsOn(child, parent, predicate)
	if child and parent and child.SetParentInitializer then
		child:SetParentInitializer(parent, predicate)
	end
end

local function Percent(value) return L.PERCENT:format(math.floor(value * 100 + 0.5)) end
local function Seconds(value)
	if value <= 0 then return L.OFF end
	return L.SECONDS:format(value)
end

-- One page per topic, the same way Fray is laid out: the main page and its subpages hold the settings,
-- the last subpage ("Actions") the buttons.
function O:Register()
	if not (Settings and Settings.RegisterVerticalLayoutCategory) then return end

	local category, layout = Settings.RegisterVerticalLayoutCategory(L.TITLE)
	self.category = category
	self:BuildMap(category, layout)

	local function Sub(name, build)
		local sub, subLayout = Settings.RegisterVerticalLayoutSubcategory(category, name)
		build(self, sub, subLayout)
	end
	Sub(L.SECTION_HEADER, O.BuildHeader)
	Sub(L.SECTION_COLLECTOR, O.BuildCollector)
	Sub(L.SECTION_WORLDMAP, O.BuildWorldMap)

	Settings.RegisterAddOnCategory(category)
	-- Taint: the settings list reuses its control frames for every category. A button control first
	-- shown for an addon page stays tainted, and when Blizzard later reuses it for the Discord button
	-- (Social), C_Discord.IsUserOAuthed() gets blocked. So the action buttons live on their own page,
	-- with frames that belong to Mundi alone.
	if Settings.RegisterCanvasLayoutSubcategory then
		self.actionsCategory = Settings.RegisterCanvasLayoutSubcategory(category, self:CreateActionsPanel(), L.SECTION_ACTIONS)
	end
end

function O:BuildMap(category, layout)
	Header(layout, L.SECTION_MAP)
	local shapeInit = self:Dropdown(category, "map", "shape", L.SHAPE, L.SHAPE_TT, {
		{ key = "SQUARE", label = L.SHAPE_SQUARE },
		{ key = "ROUND", label = L.SHAPE_ROUND },
	})
	local function Square() return ns.db.map.shape ~= "ROUND" end
	DependsOn(self:Slider(category, "map", "size", L.SIZE, L.SIZE_TT, 140, 400, 2), shapeInit, Square)
	local borders = {}
	for _, style in ipairs(ns.map:GetAvailableBorders()) do borders[#borders + 1] = { key = style.key, label = style.label } end
	local borderInit = self:Dropdown(category, "map", "border", L.BORDER, L.BORDER_TT, borders)
	DependsOn(borderInit, shapeInit, Square)
	local function HasArt() return ns.db.map.border ~= "NONE" and Square() end
	DependsOn(self:Slider(category, "map", "borderScale", L.BORDER_SCALE, L.BORDER_SCALE_TT, 0.4, 1.6, 0.05, Percent), borderInit, HasArt)
	DependsOn(self:Slider(category, "map", "borderOffset", L.BORDER_OFFSET, L.BORDER_OFFSET_TT, -10, 20, 1), borderInit, HasArt)
	self:Dropdown(category, "map", "zoomButtons", L.ZOOM_BUTTONS, L.ZOOM_BUTTONS_TT, {
		{ key = "HOVER", label = L.ZOOM_HOVER },
		{ key = "ALWAYS", label = L.ZOOM_ALWAYS },
		{ key = "NEVER", label = L.ZOOM_NEVER },
	})
	self:Slider(category, "map", "autoZoom", L.AUTOZOOM, L.AUTOZOOM_TT, 0, 60, 1, Seconds)
	self:Checkbox(category, "map", "zoneZoom", L.ZONE_ZOOM, L.ZONE_ZOOM_TT)
	self:Slider(category, "map", "combatAlpha", L.COMBAT_ALPHA, L.COMBAT_ALPHA_TT, 0.1, 1, 0.05, Percent)

	Header(layout, L.SECTION_DISPLAYS)
	local coordsInit = self:CVarCheckbox(category, "minimapShowPlayerCoords", "MUNDI_CVAR_COORDS", L.COORDS, L.COORDS_TT)
	DependsOn(self:Dropdown(category, "map", "coordsPos", L.COORDS_POS, nil, {
		{ key = "BELOW", label = L.COORDS_BELOW },
		{ key = "INSIDE", label = L.COORDS_INSIDE },
		{ key = "TOP", label = L.COORDS_TOP },
	}), coordsInit, function() return GetCVarBool("minimapShowPlayerCoords") end)
	self:Checkbox(category, "map", "showDiel", L.SHOW_DIEL, L.SHOW_DIEL_TT)
	self:Checkbox(category, "map", "showInstance", L.SHOW_INSTANCE, L.SHOW_INSTANCE_TT)
	self:Checkbox(category, "map", "compass", L.COMPASS, L.COMPASS_TT)

	Header(layout, L.SECTION_CLICKS)
	local actions = ns.extras and ns.extras.ACTIONS or {}
	self:Dropdown(category, "map", "rightClick", L.RIGHT_CLICK, nil, actions)
	self:Dropdown(category, "map", "middleClick", L.MIDDLE_CLICK, nil, actions)

	Header(layout, L.SECTION_PROFILE)
	self.settings[#self.settings + 1] = ns.Kit.ProfileSetting(category, "MUNDI_PROFILE")
	self.settings[#self.settings + 1] = ns.Kit.NewsSetting(category, "MUNDI_NEWS")
end

function O:BuildHeader(category, layout)
	Header(layout, L.SECTION_HEADER_POS)
	self:Dropdown(category, "map", "headerPos", L.HEADER_POS, L.HEADER_POS_TT, {
		{ key = "ABOVE", label = L.HEADER_ABOVE },
		{ key = "BELOW", label = L.HEADER_BELOW },
	})
	self:Slider(category, "map", "headerGap", L.HEADER_GAP, L.HEADER_GAP_TT, -10, 20, 1)
	self:Checkbox(category, "map", "headerFull", L.HEADER_FULL, L.HEADER_FULL_TT)
	self:Checkbox(category, "header", "background", L.HEADER_BG, L.HEADER_BG_TT)
	self:Checkbox(category, "map", "headerFade", L.HEADER_FADE, L.HEADER_FADE_TT)

	Header(layout, L.SECTION_HEADER_FIELDS)
	local fields = { { key = "NONE", label = L.FIELD_EMPTY } }
	for _, key in ipairs(ns.map.DOCKABLE) do fields[#fields + 1] = { key = key, label = L["EL_" .. key:upper()] } end
	self:Dropdown(category, "header", "left", L.FIELD_LEFT, L.FIELD_TT, fields)
	self:Dropdown(category, "header", "right", L.FIELD_RIGHT, L.FIELD_TT, fields)
	local infos = {}
	for _, info in ipairs(ns.map.INFO) do infos[#infos + 1] = { key = info.key, label = info.label } end
	self:Dropdown(category, "header", "infoLeft", L.INFO_LEFT, nil, infos)
	self:Dropdown(category, "header", "infoCenter", L.INFO_CENTER, nil, infos)
	self:Dropdown(category, "header", "infoRight", L.INFO_RIGHT, nil, infos)
	self:Checkbox(category, "map", "hideCompartment", L.HIDE_COMPARTMENT, L.HIDE_COMPARTMENT_TT)
end

function O:BuildCollector(category, layout)
	Header(layout, L.SECTION_COLLECTOR)
	local enableInit = self:Checkbox(category, "collector", "enabled", L.COLLECTOR_ENABLE, L.COLLECTOR_ENABLE_TT)
	local function Enabled() return ns.db.collector.enabled end
	local function Dep(init) DependsOn(init, enableInit, Enabled) return init end
	local icons = {}
	for _, info in ipairs(ns.collector.ICONS) do
		icons[#icons + 1] = { key = info.key, label = ("|T%s:16:16:0:0:64:64:5:59:5:59|t %s"):format(info.texture, info.label) }
	end
	Dep(self:Dropdown(category, "collector", "icon", L.COLLECTOR_ICON, nil, icons))
	Dep(self:Checkbox(category, "collector", "showCount", L.SHOW_COUNT, L.SHOW_COUNT_TT))

	Header(layout, L.SECTION_WINDOW)
	Dep(self:Dropdown(category, "collector", "style", L.WINDOW_STYLE, nil, {
		{ key = "PANEL", label = L.STYLE_PANEL },
		{ key = "COMPACT", label = L.STYLE_COMPACT },
	}))
	Dep(self:Slider(category, "collector", "scale", L.BUTTON_SCALE, nil, 0.6, 1.6, 0.05, Percent))
	Dep(self:Slider(category, "collector", "spacing", L.SPACING, nil, 0, 16, 1))
	Dep(self:Dropdown(category, "collector", "anchor", L.WINDOW_ANCHOR, nil, {
		{ key = "BUTTON", label = L.ANCHOR_BUTTON },
		{ key = "FREE", label = L.ANCHOR_FREE },
	}))
	Dep(self:Checkbox(category, "collector", "closeOnClick", L.CLOSE_ON_CLICK, L.CLOSE_ON_CLICK_TT))
	Dep(self:Slider(category, "collector", "autoHide", L.AUTO_HIDE, L.AUTO_HIDE_TT, 0, 10, 1, Seconds))
end

function O:BuildWorldMap(category, layout)
	Header(layout, L.SECTION_WORLDMAP)
	self:Checkbox(category, "worldmap", "coords", L.WM_COORDS, L.WM_COORDS_TT)
	self:Checkbox(category, "worldmap", "caves", L.WM_CAVES, L.WM_CAVES_TT)
	self:Dropdown(category, "worldmap", "fog", L.WM_FOG, L.WM_FOG_TT, {
		{ key = "BLIZZARD", label = L.WM_FOG_ON },
		{ key = "SHOW", label = L.WM_FOG_OFF },
		{ key = "DIM", label = L.WM_FOG_DIM },
	})
	local detailInit = self:Checkbox(category, "worldmap", "detail", L.WM_DETAIL, L.WM_DETAIL_TT)
	local function Detail() return ns.db.worldmap.detail end
	DependsOn(self:Slider(category, "worldmap", "detailFrom", L.WM_DETAIL_FROM, L.WM_DETAIL_FROM_TT, 0, 0.9, 0.05, Percent),
		detailInit, Detail)
	DependsOn(self:Slider(category, "worldmap", "detailAlpha", L.WM_DETAIL_ALPHA, nil, 0.2, 1, 0.05, Percent), detailInit, Detail)
	DependsOn(self:Slider(category, "worldmap", "extraZoom", L.WM_EXTRA_ZOOM, L.WM_EXTRA_ZOOM_TT, 0, 5, 1,
		function(value) return value == 0 and L.OFF or ("+%d"):format(value) end), detailInit, Detail)
	self:Checkbox(category, "worldmap", "levelHover", L.WM_LEVEL_HOVER, L.WM_LEVEL_HOVER_TT)
	self:Checkbox(category, "worldmap", "levelMap", L.WM_LEVEL_MAP, L.WM_LEVEL_MAP_TT)
	self:Checkbox(category, "worldmap", "dungeons", L.WM_DUNGEONS, L.WM_DUNGEONS_TT)
	self:Checkbox(category, "worldmap", "crossings", L.WM_CROSSINGS, L.WM_CROSSINGS_TT)
	self:Checkbox(category, "worldmap", "trail", L.WM_TRAIL, L.WM_TRAIL_TT)
	self:Checkbox(category, "worldmap", "zoneTooltip", L.WM_ZONE_TOOLTIP, L.WM_ZONE_TOOLTIP_TT)
	local transportInit = self:Checkbox(category, "worldmap", "transports", L.WM_TRANSPORTS, L.WM_TRANSPORTS_TT)
	local function Transports() return ns.db.worldmap.transports end
	DependsOn(self:Checkbox(category, "worldmap", "transportRoutes", L.WM_TRANSPORT_ROUTES, L.WM_TRANSPORT_ROUTES_TT),
		transportInit, Transports)
	DependsOn(self:Dropdown(category, "worldmap", "transportFaction", L.WM_TRANSPORT_FACTION, L.WM_TRANSPORT_FACTION_TT, {
		{ key = "MINE", label = L.WM_TRANSPORT_MINE },
		{ key = "ALL", label = L.WM_TRANSPORT_ALL },
	}), transportInit, Transports)
	local shipsInit = self:Checkbox(category, "worldmap", "ships", L.WM_SHIPS, L.WM_SHIPS_TT)
	DependsOn(self:Checkbox(category, "worldmap", "shipSync", L.WM_SHIP_SYNC, L.WM_SHIP_SYNC_TT),
		shipsInit, function() return ns.db.worldmap.ships end)
	self:Checkbox(category, "worldmap", "minimapShips", L.WM_MINIMAP_SHIPS, L.WM_MINIMAP_SHIPS_TT)
	DependsOn(self:Checkbox(category, "worldmap", "shipAlarm", L.WM_SHIP_ALARM, L.WM_SHIP_ALARM_TT),
		shipsInit, function() return ns.db.worldmap.ships end)
	local buttonInit = self:Checkbox(category, "worldmap", "mapButton", L.WM_MAP_BUTTON, L.WM_MAP_BUTTON_TT)
	DependsOn(self:Checkbox(category, "worldmap", "mapSearch", L.WM_SEARCH, L.WM_SEARCH_TT),
		buttonInit, function() return ns.db.worldmap.mapButton end)
	self:Checkbox(category, "worldmap", "dungeonMap", L.WM_DUNGEON_MAP, L.WM_DUNGEON_MAP_TT)
	self:CVarCheckbox(category, "mapFade", "MUNDI_CVAR_MAPFADE", L.WM_FADE, L.WM_FADE_TT)
end

-- Actions page: same look as Fray's (title, divider, sections with a label, a button and a note per row).
function O:CreateActionsPanel()
	local panel = CreateFrame("Frame")
	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
	title:SetPoint("TOPLEFT", 7, -22)
	title:SetText(L.SECTION_ACTIONS)
	local divider = panel:CreateTexture(nil, "ARTWORK")
	divider:SetAtlas("Options_HorizontalDivider", true)
	divider:SetPoint("TOP", 0, -50)

	-- the rows scroll below the title (more rows than fit into the settings window)
	local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, -60)
	scroll:SetPoint("BOTTOMRIGHT", -28, 4)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(560, 10)
	scroll:SetScrollChild(content)
	panel:SetScript("OnSizeChanged", function(_, w) content:SetWidth(math.max(400, (w or 0) - 30)) end)

	local y = -10
	local function Section(text)
		local fs = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
		fs:SetPoint("TOPLEFT", 7, y - 6)
		fs:SetText(text)
		y = y - 36
	end
	local function Row(label, buttonText, desc, onClick)
		local fs = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		fs:SetPoint("TOPLEFT", 37, y)
		fs:SetText(label)
		local button = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
		button:SetSize(200, 26)
		button:SetPoint("TOPLEFT", content, "TOPLEFT", 300, y + 6)
		button:SetText(buttonText)
		button:SetScript("OnClick", onClick)
		if desc then
			local d = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			d:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -6)
			-- fixed width (up to the button), so the text's real height is known at once and the next row
			-- starts below it, however many lines it wraps to
			d:SetWidth(300 - 37 - 12)
			d:SetJustifyH("LEFT")
			d:SetText(desc)
			local h = (fs:GetStringHeight() or 14) + 6 + (d:GetStringHeight() or 14)
			y = y - math.max(36, math.ceil(h) + 16)
		else
			y = y - 36
		end
		return button
	end

	Section(L.SECTION_MAP)
	Row(L.LAYOUT_EDIT, L.LAYOUT_EDIT_BTN, L.LAYOUT_EDIT_TT, function() ns.layout:Start() end)

	Section(L.SECTION_COLLECTOR)
	Row(L.MANAGE, L.MANAGE_BTN, L.MANAGE_TT, function() ns.collector:ShowManager() end)
	Row(L.SORT_RESET, L.SORT_RESET_BTN, L.SORT_RESET_TT, function() ns.collector:ResetOrder() end)

	Section(L.SECTION_PRESETS)
	for _, p in ipairs(ns.PRESETS) do
		Row(p.label, L.APPLY_BTN, p.desc, function() ns.ApplyPreset(p.key) end)
	end

	Section(L.SECTION_DATA)
	Row(ns.Kit.L.PROFILES, ns.Kit.L.MANAGE, ns.Kit.L.MANAGE_TT, function() ns.Kit.ShowManager() end)
	Row(ns.Kit.L.SETUP, L.OPEN_BTN, ns.Kit.L.SETUP_TT, function() ns.Kit.ShowWelcome() end)
	Row(L.RESET_ALL, L.RESET_ALL_BTN, L.RESET_ALL_TT, function() StaticPopup_Show("MUNDI_RESET") end)
	content:SetHeight(-y + 20)
	return panel
end

function O:Refresh()
	for _, setting in ipairs(self.settings) do
		if setting.NotifyUpdate then setting:NotifyUpdate() end
	end
end

function O:Open()
	if self.category and Settings.OpenToCategory then
		Settings.OpenToCategory(self.category:GetID())
	end
end

StaticPopupDialogs["MUNDI_RESET"] = {
	text = L.RESET_CONFIRM,
	button1 = YES,
	button2 = NO,
	OnAccept = function() ns:ResetSettings() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}
