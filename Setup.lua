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

local SIZES = {
	{ 160, L.SIZE_SMALL, "Interface\\Icons\\INV_Misc_Gem_Pearl_04" },
	{ 198, L.SIZE_MEDIUM, "Interface\\Icons\\INV_Misc_Gem_Pearl_05" },
	{ 250, L.SIZE_LARGE, "Interface\\Icons\\INV_Misc_Gem_Pearl_06" },
}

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
	local sizes = {}
	for _, s in ipairs(SIZES) do
		sizes[#sizes + 1] = { label = s[2], desc = L.PIXELS_SIZE:format(s[1]), icon = s[3],
			get = function() return ns.db.map.size == s[1] end,
			click = function()
				if InCombatLockdown() then ns.Print(L.NOT_IN_COMBAT) return end
				ns.db.map.size = s[1]
				Changed()
			end }
	end
	return {
		{ title = L.WELCOME_STYLE, text = L.WELCOME_STYLE_TEXT, items = Group("style") },
		{ title = L.WELCOME_SIZE, text = L.WELCOME_SIZE_TEXT, items = sizes },
		{ title = L.WELCOME_INFO, text = L.WELCOME_INFO_TEXT, items = Group("info") },
		{ title = L.WELCOME_FINISH, text = L.WELCOME_FINISH_TEXT, items = {
			{ label = L.WELCOME_COLLECTOR, desc = L.WELCOME_COLLECTOR_TT, icon = ns.ICON,
				get = function() return ns.db.collector.enabled end,
				click = function()
					ns.db.collector.enabled = not ns.db.collector.enabled
					Changed()
				end },
			{ label = L.HEADER_FADE, desc = L.WELCOME_FADE_TT, icon = "Interface\\Icons\\Spell_Nature_Invisibilty",
				get = function() return ns.db.map.headerFade end,
				click = function()
					ns.db.map.headerFade = not ns.db.map.headerFade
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
