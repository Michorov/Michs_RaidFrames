local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Texts = addon.Frames.Widgets.Texts or {}
addon.Frames.Widgets.Texts.Name = addon.Frames.Widgets.Texts.Name or {}

local Name = addon.Frames.Widgets.Texts.Name
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local texts = widgets.texts or {}
	local name = texts.name or {}
	local position = name.position or {}
	local color = name.color or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler
	local profile = addon.Database:GetProfile()
	local core = (profile and profile.core) or {}
	local font = name.lsmFont

	if font == -1 then
		font = core.lsmFont
	end

	local result = {
		anchor = name.anchor or "TOPLEFT",
		positionX = scaler:ToUI(position.x or 2),
		positionY = scaler:ToUI(position.y or -2),
		classColor = name.classColor == true,
		color = {
			r = color.r or 1,
			g = color.g or 1,
			b = color.b or 1,
			a = color.a or 1,
		},
		font = addon.Styles.Fonts:Resolve(font),
		fontSize = scaler:ToUI(name.size or 12),
		outline = addon.Utilities:NormalizeFontOutline(name.outline),
		truncate = name.truncate == true,
		maxLength = name.maxLength or 12,
	}

	settingsCache[settings] = result
	return result
end

local function ApplyNameColor(text, frame, cachedSettings)
	local color = cachedSettings.color

	if not cachedSettings.classColor then
		text:SetTextColor(color.r, color.g, color.b, color.a)
		return
	end

	local classToken

	if frame.frameType == "preview" then
		classToken = select(2, UnitClass("player"))
	else
		local unit = frame.unit
		if frame.frameType == "boss" and unit and UnitExists(unit) then
			local reaction = UnitReaction("player", unit)
			local reactionColor = reaction and FACTION_BAR_COLORS[reaction]
			if reactionColor then
				text:SetTextColor(reactionColor.r, reactionColor.g, reactionColor.b, reactionColor.a or color.a)
				return
			end
		elseif unit and UnitExists(unit) then
			classToken = select(2, UnitClass(unit))
		end
	end

	local classColor = classToken and C_ClassColor.GetClassColor(classToken)
	if classColor then
		text:SetTextColor(classColor:GetRGBA())
	else
		text:SetTextColor(color.r, color.g, color.b, color.a)
	end
end

local function StopRetry(container)
	if container.retryTicker then
		container.retryTicker:Cancel()
	end

	container.retryTicker = nil
end

local function CanRetryName(frame)
	local unit = frame.unit
	if not unit then
		return false
	end

	-- Boss frames keep their unit token even after the NPC disappears.
	if frame.frameType == "boss" then
		return UnitExists(unit)
	end

	return frame:IsVisible()
end

local function StartRetry(frame, container)
	if not CanRetryName(frame) then
		StopRetry(container)
		return
	end

	if container.retryTicker then
		return
	end

	container.retryTicker = C_Timer.NewTicker(0.25, function()
		if frame.widgets.texts.name ~= container or not CanRetryName(frame) then
			StopRetry(container)
			return
		end

		addon.UpdateScheduler:Notify("nameStateChanged", frame.unit)
	end)
end

function Name:Ensure(frame)
	local container = frame.widgets.texts.name

	if container then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetAllPoints(frame)
	container:SetFrameLevel(30)
	container.text = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

	frame.widgets.texts.name = container
end

function Name:UpdateSettings(frame, settings)
	local container = frame.widgets.texts.name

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
	ApplyNameColor(text, frame, cachedSettings)
end

function Name:UpdateState(frame, settings)
	local container = frame.widgets.texts.name

	if not container then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)
	local text = container.text

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.name ~= true then
		text:SetText("")
		StopRetry(container)
		container:Hide()
		return
	end

	local rosterKey = frame.RosterKey
	local rawName = frame.dataProvider:GetName(frame)
	local isSecretName = issecretvalue and issecretvalue(rawName)
	local isValidName = false

	if not isSecretName then
		isValidName = type(rawName) == "string" and rawName ~= "" and rawName ~= UNKNOWNOBJECT
	end

	local displayName

	if isSecretName then
		displayName = rawName
		StopRetry(container)
	elseif isValidName then
		displayName = rawName

		if cachedSettings.truncate then
			local maxLength = cachedSettings.maxLength
			if maxLength > 0 and #displayName > maxLength then
				displayName = displayName:sub(1, maxLength):gsub("%s+$", "") .. ".."
			end
		end

		container.cachedRosterKey = rosterKey
		container.cachedName = displayName

		StopRetry(container)
	else
		displayName = ""
		if rosterKey and container.cachedRosterKey == rosterKey and container.cachedName then
			displayName = container.cachedName
		end

		StartRetry(frame, container)
	end

	text:SetText(displayName)
	ApplyNameColor(text, frame, cachedSettings)
	container:Show()
end

function Name:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "nameSettingsChanged",
		stateReason = "nameStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("nameSettingsChanged")
	end)
end
