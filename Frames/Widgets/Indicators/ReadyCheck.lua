local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Indicators = addon.Frames.Widgets.Indicators or {}
addon.Frames.Widgets.Indicators.ReadyCheck = addon.Frames.Widgets.Indicators.ReadyCheck or {}

local ReadyCheck = addon.Frames.Widgets.Indicators.ReadyCheck
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })
local eventsRegistered = nil

local EVENTS = {
	"READY_CHECK",
	"READY_CHECK_FINISHED",
}

local UNIT_EVENTS = {
	"READY_CHECK_CONFIRM",
}

local READY_CHECK_HOLD = 5

local hideTimer = nil

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local indicators = widgets.indicators or {}
	local readyCheck = indicators.readyCheck or {}
	local textures = readyCheck.textures or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler

	local result = {
		enabled = readyCheck.enabled ~= false,
		sizeUI = scaler:ToUI(readyCheck.size or 24),
		anchor = readyCheck.anchor or "CENTER",
		offsetXUI = scaler:ToUI(readyCheck.offsetX or 0),
		offsetYUI = scaler:ToUI(readyCheck.offsetY or 0),
		readyTexture = textures.ready or "Interface\\RaidFrame\\ReadyCheck-Ready",
		notReadyTexture = textures.notReady or "Interface\\RaidFrame\\ReadyCheck-NotReady",
		waitingTexture = textures.waiting or "Interface\\RaidFrame\\ReadyCheck-Waiting",
	}

	settingsCache[settings] = result
	return result
end

local function UpdateEvents()
	local profile = addon.Database:GetProfile()
	local partyReadyCheck = profile.party.widgets.indicators.readyCheck
	local raidReadyCheck = addon.FrameRegistry:ResolveRaidSettings(profile).widgets.indicators.readyCheck
	local shouldRegister = partyReadyCheck.enabled ~= false or raidReadyCheck.enabled ~= false

	if eventsRegistered == shouldRegister then
		return
	end

	eventsRegistered = shouldRegister

	for _, event in ipairs(EVENTS) do
		if shouldRegister then
			addon.EventHandler:RegisterTrackedEvent(event, ReadyCheck)
		else
			addon.EventHandler:UnregisterTrackedEvent(event, ReadyCheck)
		end
	end

	for _, event in ipairs(UNIT_EVENTS) do
		if shouldRegister then
			addon.EventHandler:RegisterTrackedUnitEvent(event, ReadyCheck)
		else
			addon.EventHandler:UnregisterTrackedUnitEvent(event, ReadyCheck)
		end
	end
end

function ReadyCheck:Ensure(frame)
	local container = frame.readyCheck

	if container then
		return
	end

	if frame.frameType == "boss" then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetFrameLevel(75)
	container.texture = container:CreateTexture(nil, "ARTWORK")
	container.texture:SetAllPoints(container)
	container.texture:SetTexture("Interface\\RaidFrame\\ReadyCheck-Waiting")
	container.texture:SetTexCoord(0, 1, 0, 1)
	container:Hide()

	frame.readyCheck = container
end

function ReadyCheck:UpdateSettings(frame, settings)
	local container = frame.readyCheck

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
	container:SetAlpha(1)
end

function ReadyCheck:UpdateState(frame, settings)
	local container = frame.readyCheck

	if not container then
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.readyCheck ~= true then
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

	local status = provider:GetReadyCheckStatus(frame)
	if not status then
		if hideTimer then
			container:Show()
		else
			container:Hide()
		end
		return
	end

	if status == "ready" then
		container.texture:SetTexture(cachedSettings.readyTexture)
	elseif status == "notready" then
		container.texture:SetTexture(cachedSettings.notReadyTexture)
	elseif status == "waiting" then
		container.texture:SetTexture(cachedSettings.waitingTexture)
	else
		container:Hide()
		return
	end

	container:Show()
end

function ReadyCheck:StartHold()
	if hideTimer then
		hideTimer:Cancel()
	end

	hideTimer = C_Timer.NewTimer(READY_CHECK_HOLD, function()
		hideTimer = nil
		addon.UpdateScheduler:Notify("readyCheckStateChanged")
	end)
end

function ReadyCheck:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "readyCheckSettingsChanged",
		stateReason = "readyCheckStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("readyCheckSettingsChanged")
	end)
end
