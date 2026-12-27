local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Texts = addon.Frames.Widgets.Texts or {}
addon.Frames.Widgets.Texts.StatusText = addon.Frames.Widgets.Texts.StatusText or {}

local StatusText = addon.Frames.Widgets.Texts.StatusText
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local texts = widgets.texts or {}
	local statusText = texts.statusText or {}
	local position = statusText.position or {}
	local color = statusText.color or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler

	local result = {
		anchor = statusText.anchor or "CENTER",
		positionX = scaler:ToUI(position.x),
		positionY = scaler:ToUI(position.y),
		font = addon.Styles.Fonts:Resolve(statusText.lsmFont),
		fontSize = scaler:ToUI(statusText.size or 16),
		outline = addon.Utilities:NormalizeFontOutline(statusText.outline),
		color = {
			r = color.r or 0.55,
			g = color.g or 0.55,
			b = color.b or 0.55,
			a = color.a or 1,
		},
	}

	settingsCache[settings] = result
end

function StatusText:Ensure(frame)
	if frame.frameType == "boss" then
		return
	end

	if not frame.statusText then
		local statusFrame = CreateFrame("Frame", nil, frame)
		statusFrame:SetAllPoints(frame)
		statusFrame:SetFrameLevel(31)

		local text = statusFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		text:SetShadowColor(0, 0, 0, 0.9)
		text:SetShadowOffset(1, -1)
		text:Hide()

		statusFrame.text = text
		frame.statusText = statusFrame
	end
end

function StatusText:UpdateSettings(frame, settings)
	if frame.frameType == "boss" then
		return
	end

	UpdateSettingsCache(frame, settings)
	local cachedSettings = settingsCache[settings]
	local text = frame.statusText.text

	text:ClearAllPoints()
	text:SetPoint(
		cachedSettings.anchor,
		frame.statusText,
		cachedSettings.anchor,
		cachedSettings.positionX,
		cachedSettings.positionY
	)

	text:SetFont(cachedSettings.font, cachedSettings.fontSize, cachedSettings.outline)
	text:SetTextColor(cachedSettings.color.r, cachedSettings.color.g, cachedSettings.color.b, cachedSettings.color.a)
end

function StatusText:UpdateState(frame)
	if frame.frameType == "boss" then
		return
	end

	local text = frame.statusText.text

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.statusText ~= true then
		text:Hide()
		return
	end

	local statusText = frame.dataProvider:GetStatusText(frame)
	if statusText then
		text:SetText(statusText)
		text:Show()
	else
		text:Hide()
	end
end

function StatusText:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "statusTextSettingsChanged",
		stateReason = "statusStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("statusTextSettingsChanged")
	end)
end
