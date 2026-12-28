local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Indicators = addon.Frames.Widgets.Indicators or {}
addon.Frames.Widgets.Indicators.PendingSummon = addon.Frames.Widgets.Indicators.PendingSummon or {}

local PendingSummon = addon.Frames.Widgets.Indicators.PendingSummon
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })
local eventsRegistered = nil

local UNIT_EVENTS = {
	"INCOMING_SUMMON_CHANGED",
}

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local indicators = widgets.indicators or {}
	local pendingSummon = indicators.pendingSummon or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler
	local size = pendingSummon.size or 36
	local statusSizeUI = scaler:ToUI(math.max(1, size * 0.45))

	local result = {
		enabled = pendingSummon.enabled ~= false,
		sizeUI = scaler:ToUI(size),
		statusSizeUI = statusSizeUI,
		statusInsetUI = statusSizeUI * 0.15,
		alpha = pendingSummon.alpha or 1,
		anchor = pendingSummon.anchor or "CENTER",
		relativeAnchor = pendingSummon.relativeAnchor or "CENTER",
		offsetXUI = scaler:ToUI(pendingSummon.offsetX or 0),
		offsetYUI = scaler:ToUI(pendingSummon.offsetY or 0),
		texture = pendingSummon.texture or "Interface\\RaidFrame\\Raid-Icon-SummonPending",
		pendingTexture = pendingSummon.pendingTexture or "Interface\\RaidFrame\\ReadyCheck-Waiting",
		acceptedTexture = pendingSummon.acceptedTexture or "Interface\\RaidFrame\\ReadyCheck-Ready",
		declinedTexture = pendingSummon.declinedTexture or "Interface\\RaidFrame\\ReadyCheck-NotReady",
	}

	settingsCache[settings] = result
	return result
end

local function UpdateEvents()
	local profile = addon.Database:GetProfile()
	local partyPendingSummon = profile.party.widgets.indicators.pendingSummon
	local raidPendingSummon = addon.FrameRegistry:ResolveRaidSettings(profile).widgets.indicators.pendingSummon
	local shouldRegister = partyPendingSummon.enabled ~= false or raidPendingSummon.enabled ~= false

	if eventsRegistered == shouldRegister then
		return
	end

	eventsRegistered = shouldRegister

	for _, event in ipairs(UNIT_EVENTS) do
		if shouldRegister then
			addon.EventHandler:RegisterTrackedUnitEvent(event, PendingSummon)
		else
			addon.EventHandler:UnregisterTrackedUnitEvent(event, PendingSummon)
		end
	end
end

function PendingSummon:Ensure(frame)
	local container = frame.pendingSummon

	if container then
		return
	end

	if frame.frameType == "boss" then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetFrameLevel(70)

	container.icon = container:CreateTexture(nil, "ARTWORK")
	container.icon:SetAllPoints(container)
	container.icon:SetTexture("Interface\\RaidFrame\\Raid-Icon-SummonPending")
	container.icon:SetTexCoord(0, 1, 0, 1)

	container.statusIcon = container:CreateTexture(nil, "OVERLAY")
	container.statusIcon:SetTexture("Interface\\RaidFrame\\ReadyCheck-Waiting")
	container.statusIcon:SetTexCoord(0, 1, 0, 1)
	container.statusIcon:Hide()

	container:Hide()

	frame.pendingSummon = container
end

function PendingSummon:UpdateSettings(frame, settings)
	local container = frame.pendingSummon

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
	container:SetAlpha(cachedSettings.alpha)
	container.icon:SetTexture(cachedSettings.texture)

	container.statusIcon:ClearAllPoints()
	container.statusIcon:SetPoint(
		"BOTTOMRIGHT",
		container,
		"BOTTOMRIGHT",
		-cachedSettings.statusInsetUI,
		cachedSettings.statusInsetUI
	)
	container.statusIcon:SetSize(cachedSettings.statusSizeUI, cachedSettings.statusSizeUI)
end

function PendingSummon:UpdateState(frame, settings)
	local container = frame.pendingSummon

	if not container then
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.pendingSummon ~= true then
		container:Hide()
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)

	if not cachedSettings.enabled then
		container:Hide()
		return
	end

	local provider = frame.dataProvider
	if not provider or type(provider.GetIncomingSummonStatus) ~= "function" then
		container:Hide()
		return
	end

	local status = provider:GetIncomingSummonStatus(frame)
	if not status then
		container:Hide()
		return
	end

	container.icon:SetTexture(cachedSettings.texture)
	container:Show()

	if status == "accepted" then
		container.statusIcon:SetTexture(cachedSettings.acceptedTexture)
		container.statusIcon:Show()
	elseif status == "declined" then
		container.statusIcon:SetTexture(cachedSettings.declinedTexture)
		container.statusIcon:Show()
	elseif status == "pending" then
		container.statusIcon:SetTexture(cachedSettings.pendingTexture)
		container.statusIcon:Show()
	else
		container.statusIcon:Hide()
	end
end

function PendingSummon:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "pendingSummonSettingsChanged",
		stateReason = "pendingSummonStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("pendingSummonSettingsChanged")
	end)
end
