local ADDON, ns = ...
local L = ns.L

-- Presets (Actions page and welcome window), the welcome window itself and the addons that also
-- change the minimap.

------------------------------------------------------------------------
-- Presets: each one only touches what it is about.
------------------------------------------------------------------------
ns.PRESETS = {
	{ key = "classic", group = "style", label = L.PRESET_CLASSIC, desc = L.PRESET_CLASSIC_TT,
		icon = "Interface\\Icons\\INV_Misc_Map02",
		apply = function(db)
			local m = db.map
			m.border, m.borderScale, m.borderOffset, m.zoomButtons, m.headerFade = "DIALOG", 0.8, 0, "HOVER", false
			db.header.background = true
		end },
	{ key = "minimal", group = "style", label = L.PRESET_MINIMAL, desc = L.PRESET_MINIMAL_TT,
		icon = "Interface\\Icons\\INV_Misc_Map_01",
		apply = function(db)
			local m = db.map
			m.border, m.borderOffset, m.zoomButtons, m.headerFade = "NONE", 0, "NEVER", true
			db.header.background = false
		end },
	{ key = "metal", group = "style", label = L.PRESET_METAL, desc = L.PRESET_METAL_TT,
		icon = "Interface\\Icons\\INV_Misc_Gear_02",
		apply = function(db)
			local m = db.map
			m.border, m.borderScale, m.borderOffset, m.zoomButtons, m.headerFade = "METAL", 0.8, 0, "HOVER", false
			db.header.background = true
		end },
	{ key = "leveling", group = "info", label = L.PRESET_LEVELING, desc = L.PRESET_LEVELING_TT,
		icon = "Interface\\Icons\\INV_Misc_Book_09",
		apply = function(db)
			local h = db.header
			h.infoLeft, h.infoCenter, h.infoRight = "XP", "ZONE", "CLOCK"
		end },
	{ key = "endgame", group = "info", label = L.PRESET_ENDGAME, desc = L.PRESET_ENDGAME_TT,
		icon = "Interface\\Icons\\INV_Misc_Coin_02",
		apply = function(db)
			local h = db.header
			h.infoLeft, h.infoCenter, h.infoRight = "MONEY", "ZONE", "DURABILITY"
		end },
	{ key = "plain", group = "info", label = L.PRESET_PLAIN, desc = L.PRESET_PLAIN_TT,
		icon = "Interface\\Icons\\INV_Misc_PocketWatch_02",
		apply = function(db)
			local h = db.header
			h.infoLeft, h.infoCenter, h.infoRight = "ZONE", "NONE", "CLOCK"
		end },
}

local SIZES = { 160, 180, 198, 220, 250, 300 }
local SIZE_NAMES = { [160] = L.SIZE_SMALL, [198] = L.SIZE_MEDIUM, [250] = L.SIZE_LARGE }

local function Find(key)
	for _, p in ipairs(ns.PRESETS) do
		if p.key == key then return p end
	end
end

local function Changed()
	ns:ApplyAll()
	if ns.options and ns.options.Refresh then ns.options:Refresh() end
end

function ns.ApplyPreset(key)
	local p = Find(key)
	if not p then return end
	if InCombatLockdown() then ns.Print(L.NOT_IN_COMBAT) return end
	p.apply(ns.db)
	ns.db.presets = type(ns.db.presets) == "table" and ns.db.presets or {}
	ns.db.presets[p.group] = key
	Changed()
	ns.Print(L.PRESET_APPLIED:format(p.label))
end

------------------------------------------------------------------------
-- Addons that also change the minimap: a note in chat (once). Button collectors: Mundi's own collector
-- steps aside once.
------------------------------------------------------------------------
ns.CONFLICTS = {
	{ id = "minimap", warn = true, addons = { "SexyMap", "BasicMinimap", "ElvUI" } },
	{ id = "collector", label = L.CONFLICT_COLLECTOR, addons = { "MinimapButtonButton", "MBB", "MinimapButtonFrame" },
		settings = { { "collector", "enabled" } } },
}

------------------------------------------------------------------------
-- Welcome window (Kit)
------------------------------------------------------------------------
-- While a header page is open the header stays visible, even when it fades out until mouseover.
local function ShowHeader(on)
	ns.headerPreview = on or nil
	if ns.extras and ns.extras.fader then ns.extras:UpdateFader() end
end

local function Locked()
	if InCombatLockdown() then ns.Print(L.NOT_IN_COMBAT) return true end
end

-- A setting chosen from a list: section.field = key
local function ListItem(label, icon, values, section, field, set)
	return { label = label, icon = icon, values = values,
		value = function() return ns.db[section][field] end,
		set = function(key)
			if Locked() then return end
			if set then set(key) else ns.db[section][field] = key end
			Changed()
		end }
end

local function Toggle(label, desc, icon, section, field)
	return { label = label, desc = desc, icon = icon,
		get = function() return ns.db[section][field] end,
		click = function()
			if Locked() then return end
			ns.db[section][field] = not ns.db[section][field]
			Changed()
		end }
end

function ns.WelcomePages()
	local function Group(group)
		local items = {}
		for _, p in ipairs(ns.PRESETS) do
			if p.group == group then
				items[#items + 1] = { label = p.label, desc = p.desc, icon = p.icon,
					get = function() return type(ns.db.presets) == "table" and ns.db.presets[group] == p.key end,
					click = function() ns.ApplyPreset(p.key) end }
			end
		end
		return items
	end
	local map = ns.map
	local sizes, borders, fields, infos = {}, {}, { { "NONE", L.FIELD_EMPTY } }, {}
	for _, px in ipairs(SIZES) do
		sizes[#sizes + 1] = { px, SIZE_NAMES[px] and ("%s (%d px)"):format(SIZE_NAMES[px], px) or ("%d px"):format(px) }
	end
	for _, style in ipairs(map and map.GetAvailableBorders and map:GetAvailableBorders() or {}) do
		borders[#borders + 1] = { style.key, style.label }
	end
	for _, key in ipairs(map and map.DOCKABLE or {}) do fields[#fields + 1] = { key, L["EL_" .. key:upper()] } end
	for _, info in ipairs(map and map.INFO or {}) do infos[#infos + 1] = { info.key, info.label } end
	local function Field(side)
		return function(key)
			if ns.layout and ns.layout.SetField then
				ns.layout:SetField(side, key)
			else
				ns.db.header[side == "LEFT" and "left" or "right"] = key
			end
		end
	end
	return {
		{ title = L.WELCOME_STYLE, text = L.WELCOME_STYLE_TEXT, items = Group("style"), preview = ShowHeader },
		{ title = L.WELCOME_MAP, text = L.WELCOME_MAP_TEXT, items = {
			ListItem(L.SHAPE, "Interface\\Icons\\INV_Misc_Map_01", {
				{ "SQUARE", L.SHAPE_SQUARE }, { "ROUND", L.SHAPE_ROUND } }, "map", "shape"),
			ListItem(L.SIZE, "Interface\\Icons\\INV_Misc_Gem_Pearl_05", sizes, "map", "size"),
			ListItem(L.BORDER, "Interface\\Icons\\INV_Misc_Gear_02", borders, "map", "border"),
			ListItem(L.ZOOM_BUTTONS, "Interface\\Icons\\INV_Misc_Spyglass_02", {
				{ "HOVER", L.ZOOM_HOVER }, { "ALWAYS", L.ZOOM_ALWAYS }, { "NEVER", L.ZOOM_NEVER } }, "map", "zoomButtons"),
			Toggle(L.OVERLAY, L.WELCOME_OVERLAY_TT, "Interface\\Icons\\INV_Misc_Map02", "overlay", "enabled"),
		} },
		{ title = L.WELCOME_INFO, text = L.WELCOME_INFO_TEXT, items = Group("info"), preview = ShowHeader },
		{ title = L.WELCOME_HEADER, text = L.WELCOME_HEADER_TEXT, compact = true, preview = ShowHeader, items = {
			ListItem(L.HEADER_POS, "Interface\\Icons\\INV_Misc_Map_01", {
				{ "ABOVE", L.HEADER_ABOVE }, { "BELOW", L.HEADER_BELOW } }, "map", "headerPos"),
			ListItem(L.FIELD_LEFT, "Interface\\Icons\\INV_Misc_Spyglass_03", fields, "header", "left", Field("LEFT")),
			ListItem(L.FIELD_RIGHT, "Interface\\Icons\\INV_Misc_Spyglass_03", fields, "header", "right", Field("RIGHT")),
			ListItem(L.INFO_LEFT, "Interface\\Icons\\INV_Misc_Note_01", infos, "header", "infoLeft"),
			ListItem(L.INFO_CENTER, "Interface\\Icons\\INV_Misc_Note_01", infos, "header", "infoCenter"),
			ListItem(L.INFO_RIGHT, "Interface\\Icons\\INV_Misc_Note_01", infos, "header", "infoRight"),
			Toggle(L.HEADER_BG, nil, "Interface\\Icons\\INV_Fabric_Linen_01", "header", "background"),
			Toggle(L.HEADER_FULL, nil, "Interface\\Icons\\INV_Misc_Map02", "map", "headerFull"),
			Toggle(L.HEADER_FADE, nil, "Interface\\Icons\\Spell_Nature_Invisibilty", "map", "headerFade"),
		} },
		{ title = L.WELCOME_FINISH, text = L.WELCOME_FINISH_TEXT, items = {
			{ label = L.WELCOME_COLLECTOR, desc = L.WELCOME_COLLECTOR_TT, icon = ns.ICON,
				get = function() return ns.db.collector.enabled end,
				click = function()
					ns.db.collector.enabled = not ns.db.collector.enabled
					Changed()
				end },
			{ label = L.LAYOUT_EDIT, desc = L.WELCOME_LAYOUT_TT, icon = "Interface\\Icons\\INV_Misc_Wrench_01",
				click = function()
					if ns.Kit.welcome then ns.Kit.welcome:Hide() end
					if ns.layout then ns.layout:Start() end
				end },
		} },
	}
end
