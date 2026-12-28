local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Indicators = addon.Frames.Widgets.Indicators or {}
addon.Frames.Widgets.Indicators.RaidMarker = addon.Frames.Widgets.Indicators.RaidMarker or {}

local RaidMarker = addon.Frames.Widgets.Indicators.RaidMarker
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })
local eventsRegistered = nil

local EVENTS = {
	"RAID_TARGET_UPDATE",
}

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local indicators = widgets.indicators or {}
	local raidMarker = indicators.raidMarker or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler

	local result = {
		enabled = raidMarker.enabled == true,
		anchor = raidMarker.anchor or "TOP",
		sizeUI = scaler:ToUI(raidMarker.size or 18),
		offsetXUI = scaler:ToUI(raidMarker.offsetX or 0),
		offsetYUI = scaler:ToUI(raidMarker.offsetY or 0),
	}

	settingsCache[settings] = result
	return result
end

local function UpdateEvents()
	local profile = addon.Database:GetProfile()
	local partyRaidMarker = profile.party.widgets.indicators.raidMarker
	local raidRaidMarker = addon.FrameRegistry:ResolveRaidSettings(profile).widgets.indicators.raidMarker
	local shouldRegister = partyRaidMarker.enabled == true or raidRaidMarker.enabled == true

	if eventsRegistered == shouldRegister then
		return
	end

	eventsRegistered = shouldRegister

	for _, event in ipairs(EVENTS) do
		if shouldRegister then
			addon.EventHandler:RegisterTrackedEvent(event, RaidMarker)
		else
			addon.EventHandler:UnregisterTrackedEvent(event, RaidMarker)
		end
	end
end

function RaidMarker:Ensure(frame)
	local container = frame.raidMarker

	if container then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetFrameLevel(35)
	container.texture = container:CreateTexture(nil, "OVERLAY")
	container.texture:SetAllPoints(container)
	container.texture:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
	container:Hide()

	frame.raidMarker = container
end

function RaidMarker:UpdateSettings(frame, settings)
	local container = frame.raidMarker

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

	container:ClearAllPoints()
	container:SetPoint(
		cachedSettings.anchor,
		frame,
		cachedSettings.anchor,
		cachedSettings.offsetXUI,
		cachedSettings.offsetYUI
	)
	container:SetSize(cachedSettings.sizeUI, cachedSettings.sizeUI)
end

function RaidMarker:UpdateState(frame, settings)
	local container = frame.raidMarker

	if not container then
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.raidMarker ~= true then
		container:Hide()
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)

	if not cachedSettings.enabled then
		container:Hide()
		return
	end

	local provider = frame.dataProvider
	if not provider then
		container:Hide()
		return
	end

	local raidTargetIndex = provider:GetRaidTargetIndex(frame)
	if not raidTargetIndex or not container.texture.SetSpriteSheetCell then
		container:Hide()
		return
	end

	container.texture:SetSpriteSheetCell(raidTargetIndex, 4, 4, 64, 64)
	container:Show()
end

function RaidMarker:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "raidMarkerSettingsChanged",
		stateReason = "raidMarkerStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("raidMarkerSettingsChanged")
	end)
end
