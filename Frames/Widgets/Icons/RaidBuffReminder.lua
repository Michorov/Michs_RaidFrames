local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Icons = addon.Frames.Widgets.Icons or {}
addon.Frames.Widgets.Icons.RaidBuffReminder = addon.Frames.Widgets.Icons.RaidBuffReminder or {}

local RaidBuffReminder = addon.Frames.Widgets.Icons.RaidBuffReminder
local previewScaler = addon.PixelPerfectPreviewScaler

local function BuildSettings(settings)
	local widgets = (settings and settings.widgets) or {}
	local icons = widgets.icons or {}
	local raidBuffReminder = icons.raidBuffReminder or {}

	local borderColor = raidBuffReminder.borderColor or {}
	local borderSizeUI = previewScaler:ToUI(raidBuffReminder.borderSizePx ~= 0 and 1 or 0)

	return {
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

	local cachedSettings = BuildSettings(settings)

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

	local provider = frame.dataProvider
	local classBuffs, blessingOfTheBronze = provider:GetRaidBuffReminderSpellIds(frame)
	local spellIds = blessingOfTheBronze or classBuffs
	if not spellIds or not spellIds[1] then
		icon:Hide()
		return
	end

	for _, aura in pairs(provider:GetUnitAuras(frame, "helpful")) do
		for _, spellId in ipairs(spellIds) do
			if aura.spellId == spellId then
				icon:Hide()
				return
			end
		end
	end

	addon.Frames.Managers.IconManager:ApplyIconState(icon, {
		texture = C_Spell.GetSpellTexture(spellIds[1]),
	})
end

function RaidBuffReminder:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "updatePreviewIcons",
	})
end
