local ADDON, ns = ...

-- Docks and ships on the minimap, and a reminder shortly before your ship leaves:
-- * the docks within the minimap's view, with the same tooltip as on the world map (departure times),
-- * the ships whose times are known (Ships.lua), where they are right now,
-- * standing at a dock, a sound and a note 30 seconds before a ship leaves from there.
-- Mundi's own frames on the minimap: a point lies at its distance in yards times the minimap's pixels per
-- yard (turned with the player on a rotating round minimap; the square one keeps north up).
local MS = {}
ns:RegisterModule("minimapShips", MS)
local L = ns.L

local DOCK_PX, SHIP_PX = 14, 14
local ALARM_BEFORE = 30         -- seconds before departure
local ALARM_RANGE = 60          -- yards from the dock

local function db() return ns.db.worldmap end

-- Half the minimap's width in yards.
local function ViewRadius()
	if C_Minimap and C_Minimap.GetViewRadius then
		local ok, r = pcall(C_Minimap.GetViewRadius)
		if ok and type(r) == "number" and r > 0 and not ns.IsSecret(r) then return r end
	end
	return 233 / (1 + Minimap:GetZoom() * 0.25)
end
MS.ViewRadius = ViewRadius

function MS:Create()
	local holder = CreateFrame("Frame", nil, Minimap)
	holder:SetAllPoints(Minimap)
	holder:SetFrameLevel(Minimap:GetFrameLevel() + 6)
	holder:EnableMouse(false)
	holder.docks, holder.ships = {}, {}
	local elapsed = 0
	holder:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed < 0.1 then return end
		elapsed = 0
		local ok, err = pcall(MS.Update, MS)
		if not ok then
			holder:Hide()
			geterrorhandler()(err)
		end
	end)
	self.holder = holder
end

local function Pin(list, i, size, enter, leave)
	local f = list[i]
	if not f then
		f = CreateFrame("Frame", nil, MS.holder)
		f:SetSize(size, size)
		f.back = f:CreateTexture(nil, "BACKGROUND")
		f.back:SetPoint("TOPLEFT", -2, 2)
		f.back:SetPoint("BOTTOMRIGHT", 2, -2)
		f.back:SetTexture(ns.ROUND_MASK)
		f.back:Hide()
		f.tex = f:CreateTexture(nil, "ARTWORK")
		f.tex:SetAllPoints()
		f:EnableMouse(true)
		if f.SetMouseClickEnabled then f:SetMouseClickEnabled(false) end
		f:SetScript("OnEnter", enter)
		f:SetScript("OnLeave", leave)
		list[i] = f
	end
	return f
end

-- How far a world point lies from the player on the minimap (pixels, right and up), turned with a rotating
-- round minimap (shared with Trail.lua).
function MS.Offset(px, py, x, y, scale)
	local dx, dy = -(y - py) * scale, (x - px) * scale     -- right = east (world Y falls), up = north
	if ns.IsRound() and GetCVarBool and GetCVarBool("rotateMinimap") and GetPlayerFacing then
		local facing = GetPlayerFacing()
		if facing and not ns.IsSecret(facing) then
			local c, s = math.cos(facing), math.sin(facing)
			dx, dy = dx * c + dy * s, -dx * s + dy * c
		end
	end
	return dx, dy
end

-- Places f at a world point relative to the player; points beyond the map sit on its edge, fainter.
local function Place(f, px, py, x, y, scale, half)
	local dx, dy = MS.Offset(px, py, x, y, scale)
	local edge = false
	if ns.IsRound() then
		local d = math.sqrt(dx * dx + dy * dy)
		if d > half then dx, dy, edge = dx * half / d, dy * half / d, true end
	else
		local m = math.max(math.abs(dx), math.abs(dy))
		if m > half then dx, dy, edge = dx * half / m, dy * half / m, true end
	end
	f:ClearAllPoints()
	f:SetPoint("CENTER", MS.holder, "CENTER", dx, dy)
	return edge
end

function MS:Update()
	local holder = self.holder
	local T, S = ns.transports, ns.ships
	local docks, ships = 0, 0
	local x, y, _, instance
	if (db().minimapShips or db().shipAlarm) and T and T.SetLook and ns.TRANSPORTS then
		x, y, _, instance = UnitPosition("player")
		if x and (ns.IsSecret(x) or ns.IsSecret(instance)) then x = nil end
	end
	if x and db().minimapShips then
		local half = Minimap:GetWidth() / 2
		local scale = half / ViewRadius()
		local reach = (half + 40) / scale     -- yards: whatever could show, edge included
		for i, d in ipairs(ns.TRANSPORTS.docks) do
			if d[3] == instance and T.FactionShown(d[2]) and math.abs(d[4] - x) < reach and math.abs(d[5] - y) < reach then
				docks = docks + 1
				local f = Pin(holder.docks, docks, DOCK_PX, T.IconEnter, T.IconLeave)
				if f.dock ~= i then
					f.dock = i
					T.SetLook(f.tex, d[1])
				end
				f:SetAlpha(Place(f, x, y, d[4], d[5], scale, half) and 0.6 or 1)
				f:Show()
			end
		end
		if db().ships and S and S.routes then
			for id, route in pairs(S.routes) do
				local cycle = T.FactionShown(route.faction) and S:Cycle(id)
				if cycle then
					local cont, sx, sy = S.At(route, cycle)
					if cont == instance and math.abs(sx - x) < reach and math.abs(sy - y) < reach then
						ships = ships + 1
						local f = Pin(holder.ships, ships, SHIP_PX, S.ShipEnter, S.ShipLeave)
						if f.id ~= id then
							f.id = id
							T.SetLook(f.tex, route.kind)
							local c = T.COLORS[route.faction] or T.COLORS.N
							f.back:SetVertexColor(c[1], c[2], c[3], 0.75)
							f.back:Show()
						end
						f:SetAlpha(Place(f, x, y, sx, sy, scale, half) and 0.6 or 1)
						f:Show()
					end
				end
			end
		end
	end
	if x then self:CheckAlarm(x, y, instance) end
	for list, count in pairs({ [holder.docks] = docks, [holder.ships] = ships }) do
		for i = count + 1, #list do
			local f = list[i]
			if f:IsShown() then
				if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
				f:Hide()
			end
		end
	end
end

---------------------------------------------------------------------------
-- Departure reminder
---------------------------------------------------------------------------
local warned = {}               -- [route id] = GetTime() of the last reminder

function MS:CheckAlarm(x, y, instance)
	local S, T = ns.ships, ns.transports
	if not (db().shipAlarm and db().ships and S and S.routes) then return end
	for id, route in pairs(S.routes) do
		local cycle = S:Cycle(id)
		if cycle then
			for stop, d in ipairs(route.docks) do
				local dock = ns.TRANSPORTS.docks[d[1]]
				if dock and dock[3] == instance and math.sqrt((dock[4] - x) ^ 2 + (dock[5] - y) ^ 2) < ALARM_RANGE then
					local left = S.Until(route, cycle, d[3])
					if left <= ALARM_BEFORE and left > ALARM_BEFORE - 2 and (not warned[id] or GetTime() - warned[id] > 60) then
						warned[id] = GetTime()
						local to = S.NextDock(route, stop)
						local text = L.SHIP_ALARM:format(L[T.KIND_TEXT[route.kind]] or "", to and T.DockName(to) or "?", ALARM_BEFORE)
						if RaidNotice_AddMessage and RaidWarningFrame then
							RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = 0.82, b = 0 })
						else
							ns.Print(text)
						end
						PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master")
					end
				end
			end
		end
	end
end

---------------------------------------------------------------------------
function MS:Init()
	if not Minimap then return end
	self:Create()
	self:Apply()
end

function MS:Apply()
	if not self.holder then return end
	-- the reminder needs the position too, so the frame runs while either is on
	self.holder:SetShown(db().minimapShips or db().shipAlarm)
end
