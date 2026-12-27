local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Texts = addon.Frames.Widgets.Texts or {}
addon.Frames.Widgets.Texts.HealAbsorbs = addon.Frames.Widgets.Texts.HealAbsorbs or {}

local HealAbsorbs = addon.Frames.Widgets.Texts.HealAbsorbs
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local texts = widgets.texts or {}
	local healAbsorbs = texts.healAbsorbs or {}
	local position = healAbsorbs.position or {}
	local color = healAbsorbs.color or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler

	local result = {
		enabled = healAbsorbs.enabled == true,
		abbreviate = healAbsorbs.abbreviate ~= false,
		anchor = healAbsorbs.anchor or "CENTER",
		positionX = scaler:ToUI(position.x),
		positionY = scaler:ToUI(position.y),
		font = addon.Styles.Fonts:Resolve(healAbsorbs.lsmFont),
		fontSize = scaler:ToUI(healAbsorbs.size or 10),
		outline = addon.Utilities:NormalizeFontOutline(healAbsorbs.outline, "OUTLINE"),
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

function HealAbsorbs:Ensure(frame)
	local container = frame.widgets.texts.healAbsorbs

	if container then
		return
	end

	if frame.frameType == "boss" then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetAllPoints(frame)
	container:SetFrameLevel(100)
	container.text = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

	frame.widgets.texts.healAbsorbs = container
end

function HealAbsorbs:UpdateSettings(frame, settings)
	local container = frame.widgets.texts.healAbsorbs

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

function HealAbsorbs:UpdateState(frame, settings)
	local container = frame.widgets.texts.healAbsorbs

	if not container then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)
	local text = container.text

	if not cachedSettings.enabled then
		text:SetText("")
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.healAbsorbsText ~= true then
		text:SetText("")
		return
	end

	local _, totalHealAbsorbValue = frame.dataProvider:GetHealAbsorbs(frame)

	text:SetText(C_StringUtil.TruncateWhenZero(totalHealAbsorbValue or 0))
	if cachedSettings.abbreviate and text:GetText() then
		text:SetText(AbbreviateNumbers(totalHealAbsorbValue))
	end
end

function HealAbsorbs:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "healAbsorbsTextSettingsChanged",
		stateReason = "healAbsorbsStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("healAbsorbsTextSettingsChanged")
	end)
end
