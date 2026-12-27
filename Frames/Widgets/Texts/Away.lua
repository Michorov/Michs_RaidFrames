local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Texts = addon.Frames.Widgets.Texts or {}
addon.Frames.Widgets.Texts.Away = addon.Frames.Widgets.Texts.Away or {}

local Away = addon.Frames.Widgets.Texts.Away
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })
local afkStartedAtByUnit = {}
local awayTicker

local function GetCurrentTime()
	if GetServerTime then
		return GetServerTime()
	end

	return math.floor(GetTime())
end

local function FormatDuration(label, elapsed)
	elapsed = math.max(0, elapsed or 0)
	local minutes = math.floor(elapsed / 60)
	local seconds = elapsed % 60

	return ("%s - %d:%02d"):format(label or "Away", minutes, seconds)
end

local function FormatStartedAt(label, startedAt)
	return FormatDuration(label, GetCurrentTime() - startedAt)
end

local function StopTickerIfIdle()
	if awayTicker and next(afkStartedAtByUnit) == nil then
		awayTicker:Cancel()
		awayTicker = nil
	end
end

local function EnsureTicker()
	if awayTicker then
		return
	end

	awayTicker = C_Timer.NewTicker(1, function()
		for unit in pairs(afkStartedAtByUnit) do
			addon.UpdateScheduler:Notify("awayStateChanged", unit)
		end
	end)
end

local function TrackAfkStart(unit)
	if not afkStartedAtByUnit[unit] then
		afkStartedAtByUnit[unit] = GetCurrentTime()
	end

	EnsureTicker()

	return afkStartedAtByUnit[unit]
end

local function ClearAfkStart(unit)
	if type(unit) ~= "string" or unit == "" then
		return
	end

	afkStartedAtByUnit[unit] = nil
	StopTickerIfIdle()
end

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local texts = widgets.texts or {}
	local away = texts.away or {}
	local position = away.position or {}
	local color = away.color or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler

	local result = {
		enabled = away.enabled ~= false,
		anchor = away.anchor or "CENTER",
		positionX = scaler:ToUI(position.x),
		positionY = scaler:ToUI(position.y or -18),
		font = addon.Styles.Fonts:Resolve(away.lsmFont),
		fontSize = scaler:ToUI(away.size or 10),
		outline = addon.Utilities:NormalizeFontOutline(away.outline),
		color = {
			r = color.r or 1,
			g = color.g or 1,
			b = color.b or 1,
			a = color.a or 1,
		},
	}

	settingsCache[settings] = result
	return result
end

function Away:Ensure(frame)
	local container = frame.widgets.texts.away

	if container then
		return
	end

	if frame.frameType == "boss" then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetAllPoints(frame)
	container:SetFrameLevel(32)
	container.text = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	container.text:Hide()

	frame.widgets.texts.away = container
end

function Away:UpdateSettings(frame, settings)
	local container = frame.widgets.texts.away

	if not container then
		return
	end

	local cachedSettings = UpdateSettingsCache(frame, settings)
	local text = container.text

	text:ClearAllPoints()
	text:SetPoint(
		cachedSettings.anchor,
		container,
		cachedSettings.anchor,
		cachedSettings.positionX,
		cachedSettings.positionY
	)

	text:SetFont(cachedSettings.font, cachedSettings.fontSize, cachedSettings.outline)
	text:SetShadowColor(0, 0, 0, 0.9)
	text:SetShadowOffset(1, -1)

	text:SetTextColor(
		cachedSettings.color.r,
		cachedSettings.color.g,
		cachedSettings.color.b,
		cachedSettings.color.a
	)
end

function Away:UpdateState(frame, settings)
	local container = frame.widgets.texts.away

	if not container then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)
	local text = container.text
	local unit = frame.unit

	if container.trackedUnit and container.trackedUnit ~= unit then
		ClearAfkStart(container.trackedUnit)
		container.trackedUnit = nil
	end

	if not cachedSettings.enabled then
		ClearAfkStart(unit)
		container.trackedUnit = nil
		text:Hide()
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.away ~= true then
		text:Hide()
		return
	end

	local label, elapsed = frame.dataProvider:GetAwayStatus(frame)

	if not label then
		ClearAfkStart(unit)
		container.trackedUnit = nil
		text:Hide()
		return
	end

	if type(elapsed) == "number" then
		ClearAfkStart(unit)
		container.trackedUnit = nil
		text:SetText(FormatDuration(label, elapsed))
		text:Show()
		return
	end

	if type(unit) ~= "string" or unit == "" then
		text:Hide()
		return
	end

	container.trackedUnit = unit
	text:SetText(FormatStartedAt(label, TrackAfkStart(unit)))
	text:Show()
end

function Away:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "awayTextSettingsChanged",
		stateReason = "awayStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("awayTextSettingsChanged")
	end)
end
