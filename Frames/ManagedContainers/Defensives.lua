local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.ManagedContainers = addon.Frames.ManagedContainers or {}
addon.Frames.ManagedContainers.Defensives = addon.Frames.ManagedContainers.Defensives or {}

local Defensives = addon.Frames.ManagedContainers.Defensives
local liveScaler = addon.PixelPerfectLiveScaler
local AuraButtons = addon.Frames.ManagedContainers.AuraButtons

local settingsCache = setmetatable({}, { __mode = "k" })

local function UpdateSettingsCache(settings)
	local widgets = (settings and settings.widgets) or {}
	local icons = widgets.icons or {}
	local bigDefensive = icons.bigDefensive or {}

	local borderSizeUI = liveScaler:ToUI(bigDefensive.borderSizePx ~= 0 and 1 or 0)
	local iconSizeUI = liveScaler:ToUI(bigDefensive.iconSize or 32)
	local maxIcons = math.max(1, bigDefensive.maxIcons or 1)

	local result = {
		anchor = bigDefensive.anchor or "CENTER",
		relativeAnchor = bigDefensive.relativeAnchor or "CENTER",
		offsetXUI = liveScaler:ToUI(bigDefensive.offsetX or 0),
		offsetYUI = liveScaler:ToUI(bigDefensive.offsetY or 0),
		maxIcons = maxIcons,
		iconSizeUI = iconSizeUI,
		rowWidthUI = iconSizeUI * maxIcons + 0.001,
		borderSizeUI = borderSizeUI,
		countOffsetUI = borderSizeUI > 0 and borderSizeUI - liveScaler:ToUI(2) or 0,
		showStacks = bigDefensive.showStacks ~= false,
		stacksFontSizeUI = liveScaler:ToUI(bigDefensive.stacksFontSize or 16),
		showCooldown = bigDefensive.showCooldown == true,
		cooldownFontSizeUI = liveScaler:ToUI(bigDefensive.cooldownFontSize or 10),
		showTooltips = false,
	}

	settingsCache[settings] = result
	return result
end

local function UpdateContainerSettings(frame, cachedSettings)
	local container = frame.managedContainers.defensives

	container:ClearAllPoints()
	container:SetPoint(
		cachedSettings.anchor,
		frame,
		cachedSettings.relativeAnchor,
		cachedSettings.offsetXUI,
		cachedSettings.offsetYUI
	)

	container:SetFlowLayoutAnchorPoint(cachedSettings.anchor)
	container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
	container:SetFlowLayoutMaximumLineSize(cachedSettings.rowWidthUI)
end

local function UpdateAuraGroupSettings(frame, cachedSettings)
	local container = frame.managedContainers.defensives

	container:SetAuraGroupMaxFrameCount("defensives", cachedSettings.maxIcons)
end

local function UpdateButtonsSettings(frame, cachedSettings)
	local container = frame.managedContainers.defensives

	for button in pairs(container.auraButtons or {}) do
		AuraButtons:ApplySettings(button, cachedSettings)
	end
end

function Defensives:Ensure(frame, settings)
	if frame.frameType == "preview" then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(settings)

	if frame.managedContainers.defensives then
		return
	end

	local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
	container:SetFrameLevel(50)

	container.cachedSettings = cachedSettings
	frame.managedContainers.defensives = container
	UpdateContainerSettings(frame, cachedSettings)

	container:AddAuraGroup("defensives", "HELPFUL|BIG_DEFENSIVE", {
		maxFrameCount = 0,
		sortMethod = AuraContainerSortMethod.Default,
		sortDirection = AuraContainerSortDirection.Normal,
		initializeFrame = function(button)
			AuraButtons:Initialize(button, container)
			AuraButtons:ApplySettings(button, container.cachedSettings)
		end,
	})
end

function Defensives:UpdateSettings(frame, settings)
	local managedContainers = frame.managedContainers
	local container = managedContainers and managedContainers.defensives

	if not container then
		return
	end

	local cachedSettings = UpdateSettingsCache(settings)
	container.cachedSettings = cachedSettings

	UpdateButtonsSettings(frame, cachedSettings)
	UpdateContainerSettings(frame, cachedSettings)
	UpdateAuraGroupSettings(frame, cachedSettings)
	self:UpdateState(frame, settings)
end

function Defensives:UpdateState(frame, settings)
	local managedContainers = frame.managedContainers
	local container = managedContainers and managedContainers.defensives

	if not container then
		return
	end

	local unit = frame.unit
	local shouldShow = addon.Utilities:IsManagedAuraUnitVisible(unit)

	if container.isShown ~= shouldShow then
		container.isShown = shouldShow
		container:SetShown(shouldShow)
	end
end

function Defensives:SetUnit(frame, settings)
	if frame.frameType == "preview" then
		return
	end

	local container = frame.managedContainers.defensives

	container:SetUnit(addon.Utilities:GetManagedAuraUnit(frame.unit) or "none")
	container:UpdateAllAuras()
	self:UpdateState(frame, settings)
end

function Defensives:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "bigDefensiveAurasSettingsChanged",
		stateReason = "unitVisibilityChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("bigDefensiveAurasSettingsChanged")
	end)
end
