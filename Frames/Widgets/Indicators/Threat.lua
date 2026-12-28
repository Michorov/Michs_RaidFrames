local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Indicators = addon.Frames.Widgets.Indicators or {}
addon.Frames.Widgets.Indicators.Threat = addon.Frames.Widgets.Indicators.Threat or {}

local Threat = addon.Frames.Widgets.Indicators.Threat
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })
local eventsRegistered = nil

local UNIT_EVENTS = {
	"UNIT_THREAT_SITUATION_UPDATE",
}

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local indicators = widgets.indicators or {}
	local threat = indicators.threat or {}
	local border = (settings and settings.border) or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler
	local borderSizeUI = scaler:ToUI(1)

	local result = {
		enabled = threat.enabled == true,
		borderSizeUI = borderSizeUI,
		insetUI = (border.thicknessPx or 1) > 0 and borderSizeUI or 0,
	}

	settingsCache[settings] = result
	return result
end

local function UpdateEvents()
	local profile = addon.Database:GetProfile()
	local partyThreat = profile.party.widgets.indicators.threat
	local raidThreat = addon.FrameRegistry:ResolveRaidSettings(profile).widgets.indicators.threat
	local shouldRegister = partyThreat.enabled == true or raidThreat.enabled == true

	if eventsRegistered == shouldRegister then
		return
	end

	eventsRegistered = shouldRegister

	for _, event in ipairs(UNIT_EVENTS) do
		if shouldRegister then
			addon.EventHandler:RegisterTrackedUnitEvent(event, Threat)
		else
			addon.EventHandler:UnregisterTrackedUnitEvent(event, Threat)
		end
	end
end

local function ApplyThreatColor(container, threatStatus)
	local r, g, b = 1, 0, 0

	if GetThreatStatusColor then
		local threatR, threatG, threatB = GetThreatStatusColor(threatStatus)
		if threatR ~= nil and threatG ~= nil and threatB ~= nil then
			r, g, b = threatR, threatG, threatB
		end
	end

	container.top:SetColorTexture(r, g, b, 1)
	container.bottom:SetColorTexture(r, g, b, 1)
	container.left:SetColorTexture(r, g, b, 1)
	container.right:SetColorTexture(r, g, b, 1)
end

function Threat:Ensure(frame)
	local container = frame.threat

	if container then
		return
	end

	if frame.frameType == "boss" then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetAllPoints(frame)
	container:SetFrameLevel(23)

	container.top = container:CreateTexture(nil, "OVERLAY", nil, 0)
	container.bottom = container:CreateTexture(nil, "OVERLAY", nil, 0)
	container.left = container:CreateTexture(nil, "OVERLAY", nil, 0)
	container.right = container:CreateTexture(nil, "OVERLAY", nil, 0)

	for _, texture in ipairs({ container.top, container.bottom, container.left, container.right }) do
		if texture.SetSnapToPixelGrid then
			texture:SetSnapToPixelGrid(true)
		end
		if texture.SetTexelSnappingBias then
			texture:SetTexelSnappingBias(0)
		end
	end

	container:Hide()

	frame.threat = container
end

function Threat:UpdateSettings(frame, settings)
	local container = frame.threat

	if not container then
		return
	end

	local cachedSettings = UpdateSettingsCache(frame, settings)

	if frame.dataProvider == addon.Frames.DataProvider.Live then
		UpdateEvents()
	end

	if not cachedSettings.enabled then
		container:Hide()
		return
	end

	local inset = cachedSettings.insetUI

	container.left:ClearAllPoints()
	container.left:SetPoint("TOPLEFT", container, "TOPLEFT", inset, -inset)
	container.left:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", inset, inset)
	container.left:SetWidth(cachedSettings.borderSizeUI)

	container.right:ClearAllPoints()
	container.right:SetPoint("TOPRIGHT", container, "TOPRIGHT", -inset, -inset)
	container.right:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -inset, inset)
	container.right:SetWidth(cachedSettings.borderSizeUI)

	container.top:ClearAllPoints()
	container.top:SetPoint("TOPLEFT", container.left, "TOPRIGHT", 0, 0)
	container.top:SetPoint("TOPRIGHT", container.right, "TOPLEFT", 0, 0)
	container.top:SetHeight(cachedSettings.borderSizeUI)

	container.bottom:ClearAllPoints()
	container.bottom:SetPoint("BOTTOMLEFT", container.left, "BOTTOMRIGHT", 0, 0)
	container.bottom:SetPoint("BOTTOMRIGHT", container.right, "BOTTOMLEFT", 0, 0)
	container.bottom:SetHeight(cachedSettings.borderSizeUI)
end

function Threat:UpdateState(frame, settings)
	local container = frame.threat

	if not container then
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.threat ~= true then
		container:Hide()
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)

	if not cachedSettings.enabled then
		container:Hide()
		return
	end

	local threatStatus = frame.dataProvider:GetThreatStatus(frame)
	if type(threatStatus) ~= "number" or threatStatus <= 0 then
		container:Hide()
		return
	end

	ApplyThreatColor(container, threatStatus)
	container:Show()
end

function Threat:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "threatSettingsChanged",
		stateReason = "threatStateChanged",
	})
end
