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
	if frame.healAbsorbText then
		return
	end

	if frame.frameType == "boss" then
		return
	end

	local healAbsorbTextFrame = CreateFrame("Frame", nil, frame)
	healAbsorbTextFrame:SetAllPoints(frame)
	healAbsorbTextFrame:SetFrameLevel(100)
	healAbsorbTextFrame.text = healAbsorbTextFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

	frame.healAbsorbText = healAbsorbTextFrame
end

function HealAbsorbs:UpdateSettings(frame, settings)
	if frame.frameType == "boss" then
		return
	end

	local cachedSettings = UpdateSettingsCache(frame, settings)
	local text = frame.healAbsorbText.text

	text:ClearAllPoints()
	text:SetPoint(
		cachedSettings.anchor,
		frame.healAbsorbText,
		cachedSettings.anchor,
		cachedSettings.positionX,
		cachedSettings.positionY
	)

	text:SetFont(cachedSettings.font, cachedSettings.fontSize, cachedSettings.outline)
	text:SetShadowColor(0, 0, 0, 0.9)
	text:SetShadowOffset(1, -1)

	local color = cachedSettings.color
	text:SetTextColor(color.r, color.g, color.b, color.a)
end

function HealAbsorbs:UpdateState(frame, settings)
	if frame.frameType == "boss" then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)
	local text = frame.healAbsorbText.text
	local previewVisibility = frame.previewWidgetVisibility

	if not cachedSettings.enabled or (previewVisibility and previewVisibility.healAbsorbsText ~= true) then
		text:SetText("")
		return
	end

	local _, totalHealAbsorbValue = frame.dataProvider:GetHealAbsorbs(frame)
	totalHealAbsorbValue = totalHealAbsorbValue or 0

	text:SetText(C_StringUtil.TruncateWhenZero(totalHealAbsorbValue))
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
