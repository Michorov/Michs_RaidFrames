local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Texts = addon.Frames.Widgets.Texts or {}
addon.Frames.Widgets.Texts.Health = addon.Frames.Widgets.Texts.Health or {}

local Health = addon.Frames.Widgets.Texts.Health
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local texts = widgets.texts or {}
	local healthText = texts.healthText or {}
	local position = healthText.position or {}
	local color = healthText.color or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler

	local result = {
		enabled = healthText.enabled == true,
		format = healthText.format or "abbreviated",
		anchor = healthText.anchor or "CENTER",
		classColor = healthText.classColor == true,
		positionX = scaler:ToUI(position.x),
		positionY = scaler:ToUI(position.y),
		font = addon.Styles.Fonts:Resolve(healthText.lsmFont),
		fontSize = scaler:ToUI(healthText.size or 16),
		outline = healthText.outline or "",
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

local function UpdateColor(text, frame, cachedSettings)
	local color = cachedSettings.color
	local r = color.r
	local g = color.g
	local b = color.b
	local a = color.a

	if cachedSettings.classColor then
		local unit = frame.frameType == "preview" and "player" or frame.unit
		local classToken = unit and UnitExists(unit) and select(2, UnitClass(unit))
		local classColor = classToken and C_ClassColor.GetClassColor(classToken)
		if classColor then
			r, g, b = classColor:GetRGB()
		end
	end

	text:SetTextColor(r, g, b, a)
end

function Health:Ensure(frame)
	local container = frame.widgets.texts.health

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

	frame.widgets.texts.health = container
end

function Health:UpdateSettings(frame, settings)
	local container = frame.widgets.texts.health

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

	self:UpdateState(frame, settings)
end

function Health:UpdateState(frame, settings)
	local container = frame.widgets.texts.health

	if not container then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)
	local text = container.text

	if not cachedSettings.enabled then
		text:Hide()
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.healthText ~= true then
		text:Hide()
		return
	end

	text:SetText(frame.dataProvider:GetFormattedHealth(frame, cachedSettings.format))
	UpdateColor(text, frame, cachedSettings)
	text:Show()
end

function Health:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "healthTextSettingsChanged",
		stateReason = "healthStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("healthTextSettingsChanged")
	end)
end
