local ADDON, ns = ...

-- Compass letters N, E, S, W at the minimap's edge (in German N, O, S, W). With a rotating round minimap
-- they turn with you. Mundi's own font strings on a frame of its own over the minimap.
local C = {}
ns:RegisterModule("compass", C)
local L = ns.L

local INSET = 9   -- pixels in from the edge

local function db() return ns.db.map end

function C:Create()
	local f = CreateFrame("Frame", nil, Minimap)
	f:SetAllPoints(Minimap)
	f:SetFrameLevel(Minimap:GetFrameLevel() + 6)
	f:EnableMouse(false)
	f.letters = {}
	for i, text in ipairs({ L.COMPASS_N, L.COMPASS_E, L.COMPASS_S, L.COMPASS_W }) do
		local s = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		local font, size = s:GetFont()
		if font then s:SetFont(font, size, "OUTLINE") end
		s:SetText(text)
		if i == 1 then s:SetTextColor(1, 0.3, 0.2) else s:SetTextColor(1, 0.9, 0.6) end
		f.letters[i] = s
	end
	f:SetScript("OnUpdate", function() C:Place() end)
	self.frame = f
end

function C:Place()
	local f = self.frame
	local facing = 0
	if ns.IsRound() and GetCVarBool and GetCVarBool("rotateMinimap") and GetPlayerFacing then
		facing = GetPlayerFacing() or 0
		if ns.IsSecret(facing) then facing = 0 end
	end
	-- Mundi's coordinates inside the map sit where N or S would: that letter moves in past them
	local coords = GetCVarBool and GetCVarBool("minimapShowPlayerCoords") and db().coordsPos
	if facing == self.facing and Minimap:GetWidth() == self.width and coords == self.coords then return end
	self.facing, self.width, self.coords = facing, Minimap:GetWidth(), coords
	local half = Minimap:GetWidth() / 2 - INSET
	for i, s in ipairs(f.letters) do
		-- north up at 0, clockwise; facing counts the other way: turned west, north is to your right
		local angle = (i - 1) * math.pi / 2 + facing
		local dx, dy = math.sin(angle), math.cos(angle)
		if not ns.IsRound() then
			-- out to the square's edge
			local m = math.max(math.abs(dx), math.abs(dy))
			dx, dy = dx / m, dy / m
		end
		local r = half
		if facing == 0 and ((i == 1 and coords == "TOP") or (i == 3 and coords == "INSIDE")) then r = half - 14 end
		s:ClearAllPoints()
		s:SetPoint("CENTER", f, "CENTER", dx * r, dy * r)
	end
end

function C:Init()
	if not Minimap then return end
	self:Create()
	self:Apply()
end

function C:Apply()
	if not self.frame then return end
	self.facing = nil
	self.frame:SetShown(db().compass)
end
