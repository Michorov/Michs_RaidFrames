local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.ManagedContainers = addon.Frames.ManagedContainers or {}
addon.Frames.ManagedContainers.Debuffs = addon.Frames.ManagedContainers.Debuffs or {}

local Debuffs = addon.Frames.ManagedContainers.Debuffs
local liveScaler = addon.PixelPerfectLiveScaler
local AuraButtons = addon.Frames.ManagedContainers.AuraButtons

local settingsCache = setmetatable({}, { __mode = "k" })

local DEBUFF_BLACKLIST = {
	[57723] = true, -- Exhaustion
	[57724] = true, -- Sated
	[80354] = true, -- Temporal Displacement
	[95809] = true, -- Hunter Pet Insanity
	[160455] = true, -- Hunter Pet Fatigued
	[264689] = true, -- Hunter Pet Fatigued
	[390435] = true, -- Exhaustion
	[308312] = true, -- Time Trial Practice
	[1254550] = true, -- Arcane Empowerment

	[26013] = true, -- BG Deserter
	[71041] = true, -- Dungeon Deserter
	[405692] = true, -- Deserter

	[427490] = true, -- Ride Along Available
	[447959] = true, -- Ride Along Active
	[447960] = true, -- Ride Along Inactive
}

local function UpdateSettingsCache(settings)
	local widgets = (settings and settings.widgets) or {}
	local icons = widgets.icons or {}
	local debuffs = icons.debuffs or {}

	local borderSizeUI = liveScaler:ToUI(debuffs.borderSizePx ~= 0 and 1 or 0)
	local iconSizeUI = liveScaler:ToUI(debuffs.iconSize or 20)
	local spacingUI = liveScaler:ToUI(debuffs.spacing or -1)
	local maxIcons = math.max(1, debuffs.maxIcons or 6)
	local iconsPerRow = math.max(1, debuffs.iconsPerRow or 3)
	local visibleColumns = math.min(maxIcons, iconsPerRow)

	local result = {
		enabled = debuffs.enabled ~= false,
		anchor = debuffs.anchor or "BOTTOMLEFT",
		offsetXUI = liveScaler:ToUI(debuffs.offsetX or 2),
		offsetYUI = liveScaler:ToUI(debuffs.offsetY or 2),
		maxIcons = maxIcons,
		iconSizeUI = iconSizeUI,
		rowWidthUI = (iconSizeUI * visibleColumns) + (spacingUI * (visibleColumns - 1)) + 0.001,
		spacingUI = spacingUI,
		showStacks = debuffs.showStacks ~= false,
		stacksFontSizeUI = liveScaler:ToUI(debuffs.stacksFontSize or 10),
		showCooldown = debuffs.showCooldown == true,
		cooldownFontSizeUI = liveScaler:ToUI(debuffs.cooldownFontSize or 10),
		showTooltips = debuffs.showTooltips == true,
		borderColorByDebuffType = debuffs.borderColorByDebuffType == true,
		borderSizeUI = borderSizeUI,
		countOffsetUI = borderSizeUI > 0 and borderSizeUI - liveScaler:ToUI(2) or 0,
		filterBlacklistedDebuffs = debuffs.filterBlacklistedDebuffs ~= false,
		filterPermanentDebuffs = debuffs.filterPermanentDebuffs ~= false,
	}

	settingsCache[settings] = result
	return result
end

local function BuildCandidateFilters(cachedSettings)
	local candidateFilters = {}

	if cachedSettings.filterBlacklistedDebuffs then
		local excludeSpellIDs = {}
		for spellID in pairs(DEBUFF_BLACKLIST) do
			excludeSpellIDs[spellID] = true
		end
		candidateFilters.excludeSpellIDs = excludeSpellIDs
	end

	if cachedSettings.filterPermanentDebuffs then
		candidateFilters.maxDuration = 100000
	end

	return candidateFilters
end

local function UpdateContainerSettings(frame, cachedSettings)
	local container = frame.managedContainers.debuffs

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
	local container = frame.managedContainers.debuffs

	local maxFrameCount = cachedSettings.enabled and cachedSettings.maxIcons or 0

	container:SetAuraGroupMaxFrameCount("debuffs", maxFrameCount)
	container:SetAuraGroupLayout("debuffs", {
		elementSpacing = cachedSettings.spacingUI,
		lineSpacing = cachedSettings.spacingUI,
	})
	container:SetAuraGroupCandidateFilters("debuffs", BuildCandidateFilters(cachedSettings))
	container:UpdateAllAuras()
end

local function UnregisterDebuffBorder(button)
	local edges = button.innerBorder.edges

	if button.debuffBorderTextureIndexes then
		for i = #button.debuffBorderTextureIndexes, 1, -1 do
			button:RemoveDispelTypeTexture(button.debuffBorderTextureIndexes[i])
		end
	end

	for _, edge in pairs(edges) do
		edge:SetColorTexture(1, 1, 1, 0)
	end

	button.debuffBorderTextureIndexes = nil
	button.debuffBorderRegistered = false
end

local function RegisterDebuffBorder(button)
	if button.debuffBorderRegistered then
		return
	end

	local edges = button.innerBorder.edges

	local options = {
		showWhenHarmful = true,
		showWithoutDispelType = true,
		style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
	}

	button.debuffBorderTextureIndexes = {}

	for _, edge in pairs(edges) do
		edge:SetColorTexture(1, 1, 1, 1)
		local index = button:AddDispelTypeTexture(edge, options)
		if index then
			table.insert(button.debuffBorderTextureIndexes, index)
		end
	end

	button.debuffBorderRegistered = true
end

local function ApplyDebuffSettings(button, cachedSettings)
	AuraButtons:ApplySettings(button, cachedSettings)
	if cachedSettings.borderColorByDebuffType then
		RegisterDebuffBorder(button)
	else
		UnregisterDebuffBorder(button)
	end
end

local function UpdateButtonsSettings(frame, cachedSettings)
	local container = frame.managedContainers.debuffs

	for button in pairs(container.auraButtons or {}) do
		ApplyDebuffSettings(button, cachedSettings)
	end
end

function Debuffs:Ensure(frame, settings)
	if frame.frameType == "preview" then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(settings)

	if frame.managedContainers.debuffs then
		return
	end

	local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
	container:SetFrameLevel(45)

	container.cachedSettings = cachedSettings
	frame.managedContainers.debuffs = container
	UpdateContainerSettings(frame, cachedSettings)

	container:AddAuraGroup("debuffs", "HARMFUL", {
		maxFrameCount = 0,
		candidateFilters = BuildCandidateFilters(cachedSettings),
		sortMethod = AuraContainerSortMethod.UnitFrameDebuff,
		sortDirection = AuraContainerSortDirection.Normal,
		initializeFrame = function(button)
			AuraButtons:Initialize(button, container)
			ApplyDebuffSettings(button, container.cachedSettings)
		end,
	})
end

function Debuffs:UpdateSettings(frame, settings)
	local managedContainers = frame.managedContainers
	local container = managedContainers and managedContainers.debuffs

	if not container then
		return
	end

	local cachedSettings = UpdateSettingsCache(settings)
	container.cachedSettings = cachedSettings

	UpdateButtonsSettings(frame, cachedSettings)
	UpdateContainerSettings(frame, cachedSettings)
	UpdateAuraGroupSettings(frame, cachedSettings)
end

function Debuffs:UpdateState(frame, settings)
	local managedContainers = frame.managedContainers
	local container = managedContainers and managedContainers.debuffs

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

function Debuffs:SetUnit(frame, settings)
	if frame.frameType == "preview" then
		return
	end

	local container = frame.managedContainers.debuffs

	container:SetUnit(addon.Utilities:GetManagedAuraUnit(frame.unit) or "none")
	container:UpdateAllAuras()
	self:UpdateState(frame, settings)
end

function Debuffs:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "debuffAurasSettingsChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("debuffAurasSettingsChanged")
	end)
end
