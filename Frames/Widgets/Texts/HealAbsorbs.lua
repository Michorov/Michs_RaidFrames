local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Texts = addon.Frames.Widgets.Texts or {}
addon.Frames.Widgets.Texts.HealAbsorbs = addon.Frames.Widgets.Texts.HealAbsorbs or {}

local HealAbsorbs = addon.Frames.Widgets.Texts.HealAbsorbs

local settingsCache = setmetatable({}, { __mode = "k" })

local visibilityCurve
if select(4, GetBuildInfo()) >= 120200 then
	visibilityCurve = C_CurveUtil.CreateColorCurve()
	visibilityCurve:SetType(Enum.LuaCurveType.Step)
	visibilityCurve:AddPoint(0, CreateColor(1, 1, 1, 0))
	visibilityCurve:AddPoint(1, CreateColor(1, 1, 1, 1))
end

local function UpdateSettingsCache(settings)
	settingsCache[settings] = nil
	local widgets = (settings and settings.widgets) or {}
	local texts = widgets.texts or {}
	local healAbsorbs = texts.healAbsorbs or {}
	local position = healAbsorbs.position or {}
	local color = healAbsorbs.color or {}

	local result = {
		enabled = healAbsorbs.enabled == true,
		abbreviate = healAbsorbs.abbreviate ~= false,
		anchor = healAbsorbs.anchor or "CENTER",
		positionX = addon.Utilities:ToPixels(position.x or 0),
		positionY = addon.Utilities:ToPixels(position.y or 0),
		font = addon.Styles.Fonts:Resolve(healAbsorbs.lsmFont),
		size = healAbsorbs.size or 10,
		outline = addon.Utilities:NormalizeFontOutline(healAbsorbs.outline, "OUTLINE"),
		color = {
			r = color.r or 1,
			g = color.g or 1,
			b = color.b or 1,
			a = color.a or 1,
		},
	}

	settingsCache[settings] = result
end

function HealAbsorbs:Ensure(frame)
	if frame.frameType == "boss" then
		return
	end

	if not frame.healAbsorbText then
		local healAbsorbTextFrame = CreateFrame("Frame", nil, frame)
		healAbsorbTextFrame:SetAllPoints(frame)
		healAbsorbTextFrame:SetFrameLevel(100)
		healAbsorbTextFrame.text = healAbsorbTextFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		healAbsorbTextFrame.text:Hide()

		frame.healAbsorbText = healAbsorbTextFrame
	end
end

function HealAbsorbs:UpdateSettings(frame, settings)
	if frame.frameType == "boss" then
		return
	end

	UpdateSettingsCache(settings)
	local cachedSettings = settingsCache[settings]
	local text = frame.healAbsorbText.text

	local scaledPositionX = frame.dataProvider:Scale(frame, cachedSettings.positionX)
	local scaledPositionY = frame.dataProvider:Scale(frame, cachedSettings.positionY)
	local scaledFontSize = frame.dataProvider:ScaleFont(frame, cachedSettings.size)

	text:ClearAllPoints()
	text:SetPoint(
		cachedSettings.anchor,
		frame.healAbsorbText,
		cachedSettings.anchor,
		addon.Utilities:ToUI(scaledPositionX),
		addon.Utilities:ToUI(scaledPositionY)
	)

	text:SetFont(cachedSettings.font, scaledFontSize, cachedSettings.outline)
	text:SetShadowColor(0, 0, 0, 0.9)
	text:SetShadowOffset(1, -1)

	local c = cachedSettings.color
	text:SetTextColor(c.r, c.g, c.b, c.a)
end

function HealAbsorbs:UpdateState(frame, settings)
	if frame.frameType == "boss" then
		return
	end

	if not settingsCache[settings] then
		UpdateSettingsCache(settings)
	end
	local cachedSettings = settingsCache[settings]

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.healAbsorbsText ~= true then
		frame.healAbsorbText.text:Hide()
		return
	end

	if not cachedSettings.enabled then
		frame.healAbsorbText.text:Hide()
		return
	end

	local _, totalHealAbsorbValue = frame.dataProvider:GetHealAbsorbs(frame)
	totalHealAbsorbValue = totalHealAbsorbValue or 0

	local displayText = cachedSettings.abbreviate and AbbreviateNumbers(totalHealAbsorbValue) or tostring(totalHealAbsorbValue)
	local alpha = totalHealAbsorbValue
	if visibilityCurve then
		local color = visibilityCurve:Evaluate(totalHealAbsorbValue)
		alpha = select(4, color:GetRGBA())
	end

	frame.healAbsorbText.text:SetText(displayText)
	frame.healAbsorbText.text:SetAlpha(alpha)
	frame.healAbsorbText.text:Show()
end

function HealAbsorbs:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "healAbsorbsTextSettingsChanged",
		stateReason = "healAbsorbsStateChanged",
	})
end
