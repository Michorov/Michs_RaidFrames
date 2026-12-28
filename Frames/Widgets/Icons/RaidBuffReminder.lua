local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Icons = addon.Frames.Widgets.Icons or {}
addon.Frames.Widgets.Icons.RaidBuffReminder = addon.Frames.Widgets.Icons.RaidBuffReminder or {}

local RaidBuffReminder = addon.Frames.Widgets.Icons.RaidBuffReminder
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })

local function UpdateSettingsCache(settings)
	local widgets = (settings and settings.widgets) or {}
	local icons = widgets.icons or {}
	local raidBuffReminder = icons.raidBuffReminder or {}

	local borderColor = raidBuffReminder.borderColor or {}
	local borderSizeUI = previewScaler:ToUI(raidBuffReminder.borderSizePx ~= 0 and 1 or 0)

	local result = {
		enabled = raidBuffReminder.enabled ~= false,
		showInCombat = raidBuffReminder.showInCombat == true,
		anchor = raidBuffReminder.anchor or "CENTER",
		offsetXUI = previewScaler:ToUI(raidBuffReminder.offsetX or 0),
		offsetYUI = previewScaler:ToUI(raidBuffReminder.offsetY or 0),
		iconSizeUI = previewScaler:ToUI(raidBuffReminder.iconSize or 32),
		borderSizeUI = borderSizeUI,
		borderColor = {
			r = borderColor.r or 1,
			g = borderColor.g or 0,
			b = borderColor.b or 0,
			a = borderColor.a or 1,
		},
	}

	settingsCache[settings] = result
	return result
end

function RaidBuffReminder:Ensure(frame)
	if frame.frameType ~= "preview" then
		return
	end

	if frame.raidBuffReminderContainer then
		frame.raidBuffReminderIcon:Hide()
		return
	end

	local container = addon.Frames.Managers.IconManager:CreateContainer(frame, "raidBuffReminderContainer", 39)
	local icon = addon.Frames.Managers.IconManager:CreateIcon(container, 1)
	frame.raidBuffReminderContainer = container
	frame.raidBuffReminderIcon = icon
	icon:Hide()
end

function RaidBuffReminder:UpdateSettings(frame, settings)
	local icon = frame.raidBuffReminderIcon

	if not icon then
		return
	end

	local cachedSettings = UpdateSettingsCache(settings)

	addon.Frames.Managers.IconManager:ApplyIconSizeSettings(icon, cachedSettings)
	addon.Frames.Managers.IconManager:ApplyBorderSettings(icon, cachedSettings)
	addon.Frames.Managers.IconManager:ApplyBorderColor(icon, cachedSettings.borderColor)

	icon:ClearAllPoints()
	icon:SetPoint(
		cachedSettings.anchor,
		frame,
		cachedSettings.anchor,
		cachedSettings.offsetXUI,
		cachedSettings.offsetYUI
	)
end

function RaidBuffReminder:UpdateState(frame, settings)
	local icon = frame.raidBuffReminderIcon

	if not icon then
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(settings)

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.raidBuffReminder ~= true then
		icon:Hide()
		return
	end

	if not cachedSettings.enabled then
		icon:Hide()
		return
	end

	if not cachedSettings.showInCombat and InCombatLockdown() then
		icon:Hide()
		return
	end

	local unit = frame.unit
	local provider = frame.dataProvider
	local isTestProvider = provider == addon.Frames.DataProvider.Test
	local classBuffSpellIds, blessingOfTheBronzeSpellIds = provider:GetRaidBuffReminderSpellIds(frame)

	if not classBuffSpellIds and not blessingOfTheBronzeSpellIds then
		icon:Hide()
		return
	end

	if not isTestProvider and (not unit or not UnitExists(unit) or not UnitIsVisible(unit)) then
		icon:Hide()
		return
	end

	if not isTestProvider and (UnitIsDeadOrGhost(unit) or not UnitIsConnected(unit)) then
		icon:Hide()
		return
	end

	if not isTestProvider and not UnitIsPlayer(unit) then
		icon:Hide()
		return
	end

	local auras = provider:GetUnitAuras(frame, "helpful")

	if blessingOfTheBronzeSpellIds then
		local hasBlessingOfTheBronze = false
		for _, aura in pairs(auras) do
			local auraSpellId = aura.spellId
			if auraSpellId and not issecretvalue(auraSpellId) then
				for _, bronzeSpellId in ipairs(blessingOfTheBronzeSpellIds) do
					if auraSpellId == bronzeSpellId then
						hasBlessingOfTheBronze = true
						break
					end
				end
			end
			if hasBlessingOfTheBronze then
				break
			end
		end

		if not hasBlessingOfTheBronze then
			addon.Frames.Managers.IconManager:ApplyIconState(icon, {
				texture = C_Spell.GetSpellTexture(blessingOfTheBronzeSpellIds[1]),
			})
		else
			icon:Hide()
		end
	else
		local hasBuff = false
		for _, aura in pairs(auras) do
			local auraSpellId = aura.spellId
			if auraSpellId and not issecretvalue(auraSpellId) then
				for _, spellId in ipairs(classBuffSpellIds) do
					if auraSpellId == spellId then
						hasBuff = true
						break
					end
				end
			end
			if hasBuff then
				break
			end
		end

		if not hasBuff then
			addon.Frames.Managers.IconManager:ApplyIconState(icon, {
				texture = C_Spell.GetSpellTexture(classBuffSpellIds[1]),
			})
		else
			icon:Hide()
		end
	end
end

function RaidBuffReminder:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "raidBuffReminderSettingsChanged",
		stateReason = "aurasStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("raidBuffReminderSettingsChanged")
	end)
end
