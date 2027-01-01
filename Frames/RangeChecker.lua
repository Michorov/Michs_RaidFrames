local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.RangeChecker = addon.Frames.RangeChecker or {}

local RangeChecker = addon.Frames.RangeChecker

local cachedOutOfRangeAlpha = 0.5

local UnitExists = UnitExists
local UnitIsUnit = UnitIsUnit
local UnitInRange = UnitInRange
local IsInGroup = IsInGroup
local IsInRaid = IsInRaid

function RangeChecker:UpdateSettings()
	local profile = addon.Database:GetProfile()
	local alpha = profile and profile.core and profile.core.outOfRangeAlpha

	cachedOutOfRangeAlpha = type(alpha) == "number" and math.min(math.max(alpha, 0), 1) or 0.5
end

function RangeChecker:UpdateState(frame)
	if not frame then
		return
	end

	local unit = frame.unit
	if not UnitExists(unit) then
		return
	end

	local outOfRangeAlpha = cachedOutOfRangeAlpha
	local inGroupContext = IsInGroup() or IsInRaid()

	local inRange
	if UnitIsUnit(unit, "player") or not inGroupContext then
		inRange = true
	else
		inRange = UnitInRange(unit)
		if inRange == nil then
			inRange = true
		end
	end

	if frame.SetAlphaFromBoolean then
		frame:SetAlphaFromBoolean(inRange, 1, outOfRangeAlpha)
		return
	end

	if type(inRange) == "boolean" then
		frame:SetAlpha(inRange and 1 or outOfRangeAlpha)
	else
		frame:SetAlpha(1)
	end
end
