local ADDON, ns = ...
local L = ns.L

-- Extras on top of the Blizzard minimap: instance info, auto zoom out, fading header, combat opacity
-- and mouse button actions.

local E = {}
ns:RegisterModule("extras", E)

local function OverlayLevel()
	local border = ns.map and ns.map.border
	return (border and border:GetFrameLevel() or Minimap:GetFrameLevel()) + 4
end

---------------------------------------------------------------------------
-- Instance info (Forever has no Blizzard difficulty banner on the minimap)
---------------------------------------------------------------------------

function E:CreateInstanceInfo()
	local f = CreateFrame("Frame", nil, Minimap)
	f:SetSize(60, 28)
	f:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 6, -5)
	f:EnableMouse(true)
	local size = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	size:SetPoint("TOPLEFT")
	local diff = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	diff:SetPoint("TOPLEFT", size, "BOTTOMLEFT", 0, -1)
	f.size, f.diff = size, diff
	f:SetScript("OnEnter", function(self)
		local name, _, _, difficultyName, maxPlayers = GetInstanceInfo()
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
		GameTooltip_SetTitle(GameTooltip, name)
		if difficultyName and difficultyName ~= "" then GameTooltip:AddLine(difficultyName, 1, 1, 1) end
		if maxPlayers and maxPlayers > 0 then
			GameTooltip:AddLine(L.MAX_PLAYERS:format(maxPlayers), 1, 1, 1)
		end
		E:AddLockouts(GameTooltip)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)
	f:Hide()
	self.instance = f
end

-- Saved instances (lockouts): name, difficulty, bosses killed and time to reset.
function E:AddLockouts(tt)
	if not (GetNumSavedInstances and GetSavedInstanceInfo) then return end
	local lines = {}
	for i = 1, GetNumSavedInstances() do
		local name, _, reset, _, locked, extended, _, _, _, difficultyName, numEncounters, encounterProgress = GetSavedInstanceInfo(i)
		if name and (locked or extended) then
			local left = difficultyName and difficultyName ~= "" and ("%s (%s)"):format(name, difficultyName) or name
			local right = ""
			if numEncounters and numEncounters > 0 then right = ("%d/%d"):format(encounterProgress or 0, numEncounters) end
			if reset and reset > 0 and SecondsToTime then
				right = (right ~= "" and right .. "  " or "") .. SecondsToTime(reset, true)
			end
			lines[#lines + 1] = { left, right }
		end
	end
	tt:AddLine(" ")
	tt:AddLine(L.LOCKOUTS, NORMAL_FONT_COLOR:GetRGB())
	if #lines == 0 then
		tt:AddLine(L.NO_LOCKOUTS, 0.6, 0.6, 0.6)
	end
	for _, line in ipairs(lines) do
		tt:AddDoubleLine(line[1], line[2], 1, 1, 1, 1, 1, 1)
	end
end

function E:UpdateInstanceInfo()
	local f = self.instance
	if not f then return end
	local inInstance, kind = IsInInstance()
	if not ns.db.map.showInstance or not inInstance or (kind ~= "party" and kind ~= "raid") then
		f:Hide()
		return
	end
	local _, _, difficultyID, difficultyName, maxPlayers = GetInstanceInfo()
	f.size:SetText(maxPlayers and maxPlayers > 0 and tostring(maxPlayers) or "")
	local short = difficultyName or ""
	local isHeroic, isMythic = false, false
	if difficultyID and GetDifficultyInfo then
		local _, _, heroic, _, displayHeroic, displayMythic = GetDifficultyInfo(difficultyID)
		isHeroic = heroic or displayHeroic
		isMythic = displayMythic
	end
	if isMythic then
		short = L.DIFF_MYTHIC
		f.size:SetTextColor(0.78, 0.38, 1)
	elseif isHeroic then
		short = L.DIFF_HEROIC
		f.size:SetTextColor(1, 0.5, 0.25)
	else
		f.size:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
	end
	f.diff:SetText(short)
	f:SetFrameLevel(OverlayLevel())
	f:Show()
end

---------------------------------------------------------------------------
-- Auto zoom out
---------------------------------------------------------------------------

function E:OnZoomChanged()
	if self.zoomTimer then
		self.zoomTimer:Cancel()
		self.zoomTimer = nil
	end
	local delay = ns.db.map.autoZoom or 0
	if delay <= 0 or Minimap:GetZoom() == 0 then return end
	self.zoomTimer = C_Timer.NewTimer(delay, function()
		self.zoomTimer = nil
		if Minimap:GetZoom() > 0 then
			-- the automatic zoom out is not your choice for this zone
			self.ignoreZoomUntil = GetTime() + 0.5
			Minimap:SetZoom(0)
			if Minimap.ZoomOut then Minimap.ZoomOut:Disable() end
			if Minimap.ZoomIn then Minimap.ZoomIn:Enable() end
		end
	end)
end

---------------------------------------------------------------------------
-- Zoom per zone: the zoom you last used in a zone comes back when you return there (indoors and
-- outdoors separately, the game has its own zoom levels for each).
---------------------------------------------------------------------------

local function ZoneKey()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	if not map or ns.IsSecret(map) then return nil end
	return map .. (IsIndoors() and "i" or "o")
end

-- Called on zone changes and zoom changes: a new place gets its saved zoom, a zoom change in the
-- same place is saved.
function E:CheckZoneZoom(zoomed)
	if not ns.db.map.zoneZoom then return end
	local key = ZoneKey()
	if not key then return end
	local zones = type(ns.db.zoneZoom) == "table" and ns.db.zoneZoom or {}
	ns.db.zoneZoom = zones
	if key ~= self.zoneKey then
		self.zoneKey = key
		local saved = zones[key]
		if saved and saved ~= Minimap:GetZoom() and saved < Minimap:GetZoomLevels() then
			self.ignoreZoomUntil = GetTime() + 0.5
			Minimap:SetZoom(saved)
			if Minimap.ZoomIn then Minimap.ZoomIn:SetEnabled(saved < Minimap:GetZoomLevels() - 1) end
			if Minimap.ZoomOut then Minimap.ZoomOut:SetEnabled(saved > 0) end
		end
	elseif zoomed and GetTime() > (self.ignoreZoomUntil or 0) then
		zones[key] = Minimap:GetZoom()
	end
end

---------------------------------------------------------------------------
-- Header fade and combat opacity
---------------------------------------------------------------------------

local function HeaderFrames()
	local cluster = MinimapCluster
	-- Elements switched off in the layout editor stay invisible.
	local function Shown(key, frame)
		if ns.layout and ns.db.layout and ns.layout:IsHidden(key) then return false end
		return frame or false
	end
	return {
		cluster.ZoneTextButton,
		Shown("tracking", cluster.Tracking),
		-- A clock that is not one of the header's text fields stays invisible.
		(not ns.map or ns.map.clockUsed ~= false) and _G.TimeManagerClockButton or false,
		Shown("calendar", _G.GameTimeFrame),
		_G.AddonCompartmentFrame,
		cluster.InstanceDifficulty,
	}
end

function E:CreateFader()
	local f = CreateFrame("Frame")
	local alpha, elapsed = 1, 0
	f:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed < 0.05 then return end
		local step = elapsed * 4
		elapsed = 0
		local over = MinimapCluster:IsMouseOver() or Minimap:IsMouseOver()
			or (ns.collector and ns.collector:IsWindowMouseOver())
		local target = over and 1 or 0
		if alpha == target then return end
		if alpha < target then
			alpha = math.min(target, alpha + step)
		else
			alpha = math.max(target, alpha - step)
		end
		for _, frame in ipairs(HeaderFrames()) do
			if frame then frame:SetAlpha(alpha) end
		end
	end)
	f.Reset = function()
		alpha = 1
		for _, frame in ipairs(HeaderFrames()) do
			if frame then frame:SetAlpha(1) end
		end
	end
	f:Hide()
	self.fader = f
end

function E:UpdateFader()
	-- ns.headerPreview: a page of the welcome window shows the header
	if ns.db.map.headerFade and not ns.headerPreview then
		self.fader:Show()
	else
		self.fader:Hide()
		self.fader.Reset()
	end
end

function E:UpdateCombatAlpha(inCombat)
	if inCombat == nil then inCombat = InCombatLockdown() or UnitAffectingCombat("player") end
	MinimapCluster:SetAlpha(inCombat and ns.db.map.combatAlpha or 1)
end

---------------------------------------------------------------------------
-- Mouse buttons on the map
---------------------------------------------------------------------------

E.ACTIONS = {
	{ key = "PING", label = L.ACTION_PING },
	{ key = "TRACKING", label = L.ACTION_TRACKING },
	{ key = "CALENDAR", label = L.ACTION_CALENDAR },
	{ key = "COLLECTOR", label = L.ACTION_COLLECTOR },
	{ key = "OPTIONS", label = L.ACTION_OPTIONS },
	{ key = "LAYOUT", label = L.ACTION_LAYOUT },
	{ key = "NONE", label = L.ACTION_NONE },
}

function E:RunAction(action)
	if action == "TRACKING" then
		-- The tracking ("search") menu of the header button, the same menu a click on that button opens.
		local tracking = MinimapCluster.Tracking and MinimapCluster.Tracking.Button
		if tracking and tracking.OpenMenu then
			if tracking.IsMenuOpen and tracking:IsMenuOpen() then
				tracking:CloseMenu()
			else
				tracking:OpenMenu()
			end
			return true
		end
	elseif action == "CALENDAR" then
		if ToggleCalendar then
			ToggleCalendar()
			return true
		end
	elseif action == "OPTIONS" then
		ns.OpenOptions()
		return true
	elseif action == "LAYOUT" then
		if ns.layout then
			ns.layout:Toggle()
			return true
		end
	elseif action == "COLLECTOR" then
		if ns.collector then
			ns.collector:Toggle()
			return true
		end
	elseif action == "NONE" then
		return true
	end
	return false
end

function E:HookClicks()
	-- Only hook, never replace Blizzard's handler: a replaced script would run the ping from addon code.
	-- Blizzard pings on every mouse button; the chosen action runs in addition.
	Minimap:HookScript("OnMouseUp", function(_, button)
		local action
		if button == "RightButton" then
			action = ns.db.map.rightClick
		elseif button == "MiddleButton" then
			action = ns.db.map.middleClick
		end
		if action and action ~= "PING" then
			E:RunAction(action)
		end
	end)
end

---------------------------------------------------------------------------

function E:Init()
	self:CreateInstanceInfo()
	self:CreateFader()
	self:HookClicks()

	local f = CreateFrame("Frame")
	f:RegisterEvent("MINIMAP_UPDATE_ZOOM")
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	f:RegisterEvent("PLAYER_DIFFICULTY_CHANGED")
	f:RegisterEvent("PLAYER_REGEN_DISABLED")
	f:RegisterEvent("PLAYER_REGEN_ENABLED")
	f:RegisterEvent("ZONE_CHANGED_INDOORS")
	f:RegisterEvent("ZONE_CHANGED")
	f:SetScript("OnEvent", function(_, event, ...)
		if event == "MINIMAP_UPDATE_ZOOM" then
			E:CheckZoneZoom(true)
			E:OnZoomChanged()
		elseif event == "ZONE_CHANGED_INDOORS" or event == "ZONE_CHANGED" then
			E:CheckZoneZoom(false)
		elseif event == "PLAYER_REGEN_DISABLED" then
			E:UpdateCombatAlpha(true)
		elseif event == "PLAYER_REGEN_ENABLED" then
			E:UpdateCombatAlpha(false)
		else
			E:UpdateInstanceInfo()
			-- the map of the new zone is known a moment later
			C_Timer.After(0.5, function() E:CheckZoneZoom(false) end)
		end
	end)

	-- No MINIMAP_PING listener: in this client the ping callback is reserved for Blizzard code, and
	-- registering it from an addon is a forbidden action (the "blocked from an action" popup).

	EventRegistry:RegisterCallback("Mundi.LayoutChanged", function() E:UpdateInstanceInfo() end, E)
	self.ready = true
end

function E:Apply()
	if not self.ready then return end
	self:UpdateInstanceInfo()
	self:UpdateFader()
	self:UpdateCombatAlpha()
	self:OnZoomChanged()
end
