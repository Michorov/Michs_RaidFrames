local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Icons = addon.Frames.Widgets.Icons or {}
addon.Frames.Widgets.Icons.CustomBuffs = addon.Frames.Widgets.Icons.CustomBuffs or {}

local CustomBuffs = addon.Frames.Widgets.Icons.CustomBuffs
local previewScaler = addon.PixelPerfectPreviewScaler

local function BuildSettings(settings)
	local classFileName = addon.Utilities:GetPlayerClassFileName()
	local specID = addon.Utilities:GetPlayerSpecID()
	local section = (settings and settings.widgets and settings.widgets.icons and settings.widgets.icons.customBuffs)
		or {}
	local classAuras = section[classFileName] or {}
	local specAuras = classAuras[specID] or classAuras[-1] or {}

	local borderSizeUI = previewScaler:ToUI(1)
	local countOffsetUI = borderSizeUI - previewScaler:ToUI(2)
	local iconSettings = {}
	local entryIDsBySpellID = {}
	for entryID, iconData in pairs(specAuras) do
		if iconData.enabled then
			local icon = iconData or {}
			local color = icon.colorTextureColor or {}
			for _, spellID in ipairs(icon.spellIDs) do
				entryIDsBySpellID[spellID] = entryID
			end
			iconSettings[entryID] = {
				anchor = icon.anchor or "CENTER",
				offsetXUI = previewScaler:ToUI(icon.offsetX or 0),
				offsetYUI = previewScaler:ToUI(icon.offsetY or 0),
				iconSizeUI = previewScaler:ToUI(icon.iconSize or 16),
				borderSizeUI = borderSizeUI,
				countOffsetUI = countOffsetUI,
				showStacks = icon.showStacks == true,
				stacksFontSizeUI = previewScaler:ToUI(icon.stacksFontSize or 10),
				showCooldown = icon.showCooldown == true,
				cooldownFontSizeUI = previewScaler:ToUI(icon.cooldownFontSize or 10),
				colorTexture = icon.colorTexture == true,
				colorTextureColor = {
					r = color.r or 1,
					g = color.g or 1,
					b = color.b or 1,
					a = color.a or 1,
				},
			}
		end
	end

	return {
		iconSettings = iconSettings,
		entryIDsBySpellID = entryIDsBySpellID,
	}
end

function CustomBuffs:Ensure(frame)
	if frame.frameType ~= "preview" then
		return
	end

	if not frame.customBuffsFrame then
		local container = CreateFrame("Frame", nil, frame)
		container:SetAllPoints(frame)
		container:SetFrameLevel(60)
		frame.customBuffsFrame = container
	end

	if not frame.customBuffs then
		frame.customBuffs = {}
	end

	local classFileName = addon.Utilities:GetPlayerClassFileName()
	local defaultAuraValues = addon.Database:GetCustomAuraDefaults() or {}
	local classDefaults = defaultAuraValues[classFileName] or {}

	for _, specDefaults in pairs(classDefaults) do
		for entryID, defaultEntry in pairs(specDefaults) do
			if defaultEntry.enabled ~= false and not frame.customBuffs[entryID] then
				frame.customBuffs[entryID] = addon.Frames.Managers.IconManager:CreateIcon(frame.customBuffsFrame, 1)
			end
		end
	end
end

function CustomBuffs:UpdateSettings(frame, settings)
	local customBuffs = frame.customBuffs

	if not customBuffs then
		return
	end

	for _, icon in pairs(customBuffs) do
		icon:Hide()
	end
	if not frame.previewWidgetVisibility.customBuffs then
		return
	end

	local cachedSettings = BuildSettings(settings)

	for entryID, iconSettings in pairs(cachedSettings.iconSettings) do
		local icon = customBuffs[entryID]
		if not icon then
			icon = addon.Frames.Managers.IconManager:CreateIcon(frame.customBuffsFrame, 1)
			customBuffs[entryID] = icon
			icon:Hide()
		end

		addon.Frames.Managers.IconManager:ApplyIconSizeSettings(icon, iconSettings)
		icon:ClearAllPoints()
		icon:SetPoint(
			iconSettings.anchor,
			frame.customBuffsFrame,
			iconSettings.anchor,
			iconSettings.offsetXUI,
			iconSettings.offsetYUI
		)
		addon.Frames.Managers.IconManager:ApplyBorderSettings(icon, iconSettings)
		addon.Frames.Managers.IconManager:ApplyCountSettings(icon, iconSettings)
		addon.Frames.Managers.IconManager:ApplyCooldownSettings(icon, iconSettings)
	end

	local provider = frame.dataProvider
	local auras = provider:GetUnitAuras(frame, "helpfulPlayer")
	for _, aura in pairs(auras) do
		local entryID = cachedSettings.entryIDsBySpellID[aura.spellId]
		local iconSettings = cachedSettings.iconSettings[entryID]
		if iconSettings then
			local icon = customBuffs[entryID]
			if icon and (aura.icon or iconSettings.colorTexture) then
				local hasExpiration = provider:DoesAuraHaveExpirationTime(frame, aura)
				local stackText = provider:GetAuraApplicationDisplayCount(frame, aura, 2, 99)

				if iconSettings.colorTexture then
					addon.Frames.Managers.IconManager:ApplyColorTexture(icon, iconSettings.colorTextureColor)
				else
					addon.Frames.Managers.IconManager:ApplyTexture(icon, aura.icon)
				end

				addon.Frames.Managers.IconManager:ApplyIconState(icon, {
					countText = stackText,
					durationObject = provider:GetAuraDuration(frame, aura),
					hasExpiration = hasExpiration,
				})
			end
		end
	end
end

function CustomBuffs:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "updatePreviewIcons",
	})
end
