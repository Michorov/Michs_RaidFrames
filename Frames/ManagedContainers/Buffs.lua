local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.ManagedContainers = addon.Frames.ManagedContainers or {}
addon.Frames.ManagedContainers.Buffs = addon.Frames.ManagedContainers.Buffs or {}

local Buffs = addon.Frames.ManagedContainers.Buffs
local liveScaler = addon.PixelPerfectLiveScaler
local AuraButtons = addon.Frames.ManagedContainers.AuraButtons

local settingsCache = setmetatable({}, { __mode = "k" })

local function GetEnabledBuffSpellIDs(buffs)
	local customAuraValues = buffs.customAuraValues or {}
	local classAuras = customAuraValues[addon.Utilities:GetPlayerClassFileName() or ""] or {}
	local specID = addon.Utilities:GetPlayerSpecID()
	local specAuras = classAuras[specID] or classAuras[-1] or {}
	local spellIDs = {}

	for _, entry in pairs(specAuras) do
		if entry.enabled == true then
			for _, spellID in ipairs(entry.spellIDs) do
				spellIDs[spellID] = true
			end
		end
	end

	return spellIDs
end

local function UpdateSettingsCache(settings)
	local widgets = (settings and settings.widgets) or {}
	local icons = widgets.icons or {}
	local buffs = icons.buffs or {}

	local borderSizeUI = liveScaler:ToUI(buffs.borderSizePx ~= 0 and 1 or 0)
	local iconSizeUI = liveScaler:ToUI(buffs.iconSize or 20)
	local spacingUI = liveScaler:ToUI(buffs.spacing or -1)
	local maxIcons = math.max(1, buffs.maxIcons or 6)
	local iconsPerRow = math.max(1, buffs.iconsPerRow or 3)
	local visibleColumns = math.min(maxIcons, iconsPerRow)

	local result = {
		enabled = buffs.enabled ~= false,
		anchor = buffs.anchor or "BOTTOMRIGHT",
		offsetXUI = liveScaler:ToUI(buffs.offsetX or -2),
		offsetYUI = liveScaler:ToUI(buffs.offsetY or 2),
		maxIcons = maxIcons,
		iconSizeUI = iconSizeUI,
		rowWidthUI = (iconSizeUI * visibleColumns) + (spacingUI * (visibleColumns - 1)) + 0.001,
		spacingUI = spacingUI,
		showStacks = buffs.showStacks ~= false,
		stacksFontSizeUI = liveScaler:ToUI(buffs.stacksFontSize or 10),
		showCooldown = buffs.showCooldown == true,
		cooldownFontSizeUI = liveScaler:ToUI(buffs.cooldownFontSize or 10),
		showTooltips = buffs.showTooltips == true,
		borderSizeUI = borderSizeUI,
		countOffsetUI = borderSizeUI > 0 and borderSizeUI - liveScaler:ToUI(2) or 0,
		includeSpellIDs = GetEnabledBuffSpellIDs(buffs),
	}

	settingsCache[settings] = result
	return result
end

local function UpdateContainerSettings(frame, cachedSettings)
	local container = frame.managedContainers.buffs

	local anchor = cachedSettings.anchor

	container:ClearAllPoints()
	container:SetPoint(
		anchor,
		frame,
		anchor,
		cachedSettings.offsetXUI,
		cachedSettings.offsetYUI
	)

	container:SetFlowLayoutAnchorPoint(anchor)
	container:SetFlowLayoutMaximumLineSize(cachedSettings.rowWidthUI)

	if anchor == "TOPLEFT" then
		container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Down)
	end

	if anchor == "TOPRIGHT" then
		container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left, AnchorUtil.FlowDirection.Down)
	end

	if anchor == "BOTTOMRIGHT" then
		container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left, AnchorUtil.FlowDirection.Up)
	end

	if anchor == "BOTTOMLEFT" then
		container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
	end
end

local function UpdateAuraGroupSettings(frame, cachedSettings)
	local container = frame.managedContainers.buffs

	local maxFrameCount = cachedSettings.enabled and cachedSettings.maxIcons or 0

	container:SetAuraGroupMaxFrameCount("buffs", maxFrameCount)
	container:SetAuraGroupLayout("buffs", {
		elementSpacing = cachedSettings.spacingUI,
		lineSpacing = cachedSettings.spacingUI,
	})
end

local function UpdateButtonsSettings(frame, cachedSettings)
	local container = frame.managedContainers.buffs

	for button in pairs(container.auraButtons or {}) do
		AuraButtons:ApplySettings(button, cachedSettings)
	end
end

function Buffs:Ensure(frame, settings)
	if frame.frameType == "preview" then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(settings)

	if frame.managedContainers.buffs then
		return
	end

	local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
	container:SetFrameLevel(55)
	container.cachedSettings = cachedSettings
	frame.managedContainers.buffs = container

	UpdateContainerSettings(frame, cachedSettings)

	container:AddAuraGroup("buffs", "HELPFUL|PLAYER", {
		maxFrameCount = 0,
		candidateFilters = {
			includeSpellIDs = cachedSettings.includeSpellIDs,
		},
		sortMethod = AuraContainerSortMethod.Default,
		sortDirection = AuraContainerSortDirection.Normal,
		initializeFrame = function(button)
			AuraButtons:Initialize(button, container)
			AuraButtons:ApplySettings(button, container.cachedSettings)
		end,
	})
end

function Buffs:UpdateSettings(frame, settings)
	local managedContainers = frame.managedContainers
	local container = managedContainers and managedContainers.buffs

	if not container then
		return
	end

	local cachedSettings = UpdateSettingsCache(settings)
	container.cachedSettings = cachedSettings

	UpdateButtonsSettings(frame, cachedSettings)
	UpdateContainerSettings(frame, cachedSettings)
	UpdateAuraGroupSettings(frame, cachedSettings)
end

function Buffs:UpdateFilters(frame, settings)
	local cachedSettings = UpdateSettingsCache(settings)

	if frame.frameType == "preview" then
		return
	end

	local container = frame.managedContainers.buffs
	local auraUnit = addon.Utilities:GetManagedAuraUnit(frame.unit)

	if auraUnit == "vehicle" then
		container:SetAuraGroupCandidateFilters("buffs", {})
	else
		container:SetAuraGroupCandidateFilters("buffs", {
			includeSpellIDs = cachedSettings.includeSpellIDs,
		})
	end
end

function Buffs:UpdateState(frame, settings)
	local managedContainers = frame.managedContainers
	local container = managedContainers and managedContainers.buffs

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

function Buffs:SetUnit(frame, settings)
	if frame.frameType == "preview" then
		return
	end

	local container = frame.managedContainers.buffs

	local auraUnit = addon.Utilities:GetManagedAuraUnit(frame.unit)
	if container.SetAuraGroupFilter then
		container:SetAuraGroupFilter("buffs", auraUnit == "vehicle" and "HELPFUL" or "HELPFUL|PLAYER")
	end

	if auraUnit == "vehicle" then
		container:SetAuraGroupCandidateFilters("buffs", {})
	else
		local cachedSettings = settings and (settingsCache[settings] or UpdateSettingsCache(settings))

		container:SetAuraGroupCandidateFilters("buffs", {
			includeSpellIDs = cachedSettings and cachedSettings.includeSpellIDs or {},
		})
	end

	container:SetUnit(auraUnit or "none")
	container:UpdateAllAuras()
	self:UpdateState(frame, settings)
end

function Buffs:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "buffAurasSettingsChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("buffAurasSettingsChanged")
	end)
end
