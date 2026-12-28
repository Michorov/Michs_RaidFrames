local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.ManagedContainers = addon.Frames.ManagedContainers or {}
addon.Frames.ManagedContainers.BuffOverlay = addon.Frames.ManagedContainers.BuffOverlay or {}

local BuffOverlay = addon.Frames.ManagedContainers.BuffOverlay

local settingsCache = setmetatable({}, { __mode = "k" })

local function UpdateSettingsCache(settings)
	settingsCache[settings] = nil

	local widgets = (settings and settings.widgets) or {}
	local bars = widgets.bars or {}
	local buffOverlays = bars.buffOverlays or {}
	local overlay = buffOverlays.overlay1 or {}
	local specID = addon.Utilities:GetPlayerSpecID()
	local specSettings = specID and overlay.bySpec and overlay.bySpec[specID] or nil
	local spellID = specSettings and specSettings.spellId or 0
	local color = specSettings and specSettings.color or {}

	local classDefaults = addon.Database:GetCustomAuraDefaults()[addon.Utilities:GetPlayerClassFileName() or ""] or {}
	local specDefaults = classDefaults[specID] or {}
	local entry = specDefaults[spellID]
	local enabled = specSettings and specSettings.enabled == true and spellID ~= 0 and entry ~= nil
	local includeSpellIDs = {}
	if enabled then
		for _, auraSpellID in ipairs(entry.spellIDs) do
			includeSpellIDs[auraSpellID] = true
		end
	end

	local result = {
		enabled = enabled,
		spellID = spellID,
		color = {
			r = color.r or 1,
			g = color.g or 1,
			b = color.b or 1,
		},
		includeSpellIDs = includeSpellIDs,
	}

	settingsCache[settings] = result
	return result
end

local function InitializeOverlayButton(button)
	button:EnableMouse(false)

	local overlayFrame = CreateFrame("Frame", nil, button)
	overlayFrame:SetAllPoints(button)
	button.overlayFrame = overlayFrame

	local texture = overlayFrame:CreateTexture(nil, "OVERLAY")
	texture:SetAllPoints(overlayFrame)
	texture:SetColorTexture(1, 1, 1, 1)
	button.overlayTexture = texture
end

local function UpdateOverlayButtonSettings(frame, cachedSettings)
	local container = frame.managedContainers.buffOverlay
	local slotButton = container.slotButton
	local healthTexture = frame.healthBar:GetStatusBarTexture()

	slotButton:ClearAllPoints()
	slotButton:SetPoint("TOPLEFT", healthTexture, "TOPLEFT", 0, 0)
	slotButton:SetPoint("BOTTOMRIGHT", healthTexture, "BOTTOMRIGHT", 0, 0)

	slotButton.overlayTexture:SetColorTexture(cachedSettings.color.r, cachedSettings.color.g, cachedSettings.color.b, 1)
end

local function UpdateFilters(frame, cachedSettings)
	local container = frame.managedContainers.buffOverlay

	container:SetAuraSlotCandidateFilters("BuffOverlay", {
		includeSpellIDs = cachedSettings.includeSpellIDs,
	})
end

function BuffOverlay:Ensure(frame, settings)
	if frame.frameType == "preview" then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(settings)

	if frame.managedContainers.buffOverlay then
		return
	end

	local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
	frame.managedContainers.buffOverlay = container

	container.slotButton = container:AddAuraSlot("BuffOverlay", "HELPFUL|PLAYER", {
		candidateFilters = {
			includeSpellIDs = cachedSettings.includeSpellIDs,
		},
		sortMethod = AuraContainerSortMethod.Default,
		sortDirection = AuraContainerSortDirection.Normal,
		initializeFrame = InitializeOverlayButton,
	})

	container.slotButton:SetFrameLevel(4)
	container.slotButton.overlayFrame:SetFrameLevel(5)

	UpdateOverlayButtonSettings(frame, cachedSettings)
end

function BuffOverlay:UpdateSettings(frame, settings)
	local managedContainers = frame.managedContainers
	local container = managedContainers and managedContainers.buffOverlay

	if not container then
		return
	end

	local cachedSettings = UpdateSettingsCache(settings)

	UpdateOverlayButtonSettings(frame, cachedSettings)
	UpdateFilters(frame, cachedSettings)
end

function BuffOverlay:UpdateState(frame, settings)
	local managedContainers = frame.managedContainers
	local container = managedContainers and managedContainers.buffOverlay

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

function BuffOverlay:SetUnit(frame, settings)
	if frame.frameType == "preview" then
		return
	end

	local container = frame.managedContainers.buffOverlay

	container:SetUnit(addon.Utilities:GetManagedAuraUnit(frame.unit) or "none")
	container:UpdateAllAuras()
	self:UpdateState(frame, settings)
end

function BuffOverlay:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "buffOverlaySettingsChanged",
	})
end
