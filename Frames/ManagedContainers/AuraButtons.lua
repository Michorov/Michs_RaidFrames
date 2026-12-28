local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.ManagedContainers = addon.Frames.ManagedContainers or {}
addon.Frames.ManagedContainers.AuraButtons = addon.Frames.ManagedContainers.AuraButtons or {}

local AuraButtons = addon.Frames.ManagedContainers.AuraButtons

local function CreateBorderTexture(parent, fromPoint, toPoint)
	local texture = parent:CreateTexture(nil, "ARTWORK")
	texture:SetColorTexture(0, 0, 0, 1)
	texture:SetPoint(fromPoint, parent, fromPoint)
	texture:SetPoint(toPoint, parent, toPoint)

	return texture
end

function AuraButtons:ApplyTooltipSettings(button, cachedSettings)
	local enabled = cachedSettings.showTooltips == true

	if button.SetMouseClickEnabled then
		button:SetMouseClickEnabled(false)
	end

	if button.SetMouseMotionEnabled then
		button:SetMouseMotionEnabled(enabled == true)
	elseif button.EnableMouse then
		button:EnableMouse(enabled == true)
	end
end

function AuraButtons:Initialize(button, container)
	container.auraButtons = container.auraButtons or {}
	container.auraButtons[button] = true

	button:SetFrameLevel(container:GetFrameLevel())
	AuraButtons:ApplyTooltipSettings(button, { showTooltips = false })

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints(button)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.icon = icon
	button:SetIcon(icon)

	local buttonFrameLevel = button:GetFrameLevel()

	local border = CreateFrame("Frame", nil, button)
	border:SetAllPoints(button)
	border:SetFrameLevel(buttonFrameLevel + 2)
	border.edges = {
		top = CreateBorderTexture(border, "TOPLEFT", "TOPRIGHT"),
		bottom = CreateBorderTexture(border, "BOTTOMLEFT", "BOTTOMRIGHT"),
		left = CreateBorderTexture(border, "TOPLEFT", "BOTTOMLEFT"),
		right = CreateBorderTexture(border, "TOPRIGHT", "BOTTOMRIGHT"),
	}
	button.border = border

	local innerBorder = CreateFrame("Frame", nil, button)
	innerBorder:SetFrameLevel(buttonFrameLevel + 2)
	innerBorder.edges = {
		top = CreateBorderTexture(innerBorder, "TOPLEFT", "TOPRIGHT"),
		bottom = CreateBorderTexture(innerBorder, "BOTTOMLEFT", "BOTTOMRIGHT"),
		left = CreateBorderTexture(innerBorder, "TOPLEFT", "BOTTOMLEFT"),
		right = CreateBorderTexture(innerBorder, "TOPRIGHT", "BOTTOMRIGHT"),
	}
	for _, edge in pairs(innerBorder.edges) do
		edge:SetColorTexture(1, 1, 1, 0)
	end
	button.innerBorder = innerBorder

	local textLayer = CreateFrame("Frame", nil, button)
	textLayer:SetAllPoints(button)
	textLayer:SetFrameLevel(buttonFrameLevel + 3)
	button.textLayer = textLayer

	local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cooldown:SetAllPoints(button)
	cooldown:SetReverse(true)
	cooldown:SetFrameLevel(buttonFrameLevel + 1)

	for _, region in ipairs({ cooldown:GetRegions() }) do
		if region and region.GetObjectType and region:GetObjectType() == "FontString" then
			region:SetParent(textLayer)
			region:ClearAllPoints()
			region:SetPoint("CENTER", cooldown, "CENTER")
			break
		end
	end

	button.cooldown = cooldown
	button:SetDurationCooldown(cooldown)

	local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	count:SetTextColor(1, 1, 1, 1)
	count:SetParent(textLayer)
	count:SetDrawLayer("OVERLAY", 7)
	button.count = count
	button:SetApplicationCount(count, {})
end

local function ApplyIconInsets(button, borderSize)
	button.icon:ClearAllPoints()
	button.icon:SetPoint("TOPLEFT", button, "TOPLEFT", borderSize, -borderSize)
	button.icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -borderSize, borderSize)
end

function AuraButtons:ApplyIconSettings(button, cachedSettings)
	button:SetSize(cachedSettings.iconSizeUI, cachedSettings.iconSizeUI)
end

function AuraButtons:ApplyBorderSettings(button, cachedSettings)
	local borderSize = cachedSettings.borderSizeUI
	local border = button.border
	local edges = border.edges
	local innerBorder = button.innerBorder
	local innerEdges = innerBorder and innerBorder.edges

	ApplyIconInsets(button, borderSize)

	border:SetShown(borderSize > 0)
	edges.top:SetHeight(borderSize)
	edges.bottom:SetHeight(borderSize)
	edges.left:SetWidth(borderSize)
	edges.right:SetWidth(borderSize)

	if innerBorder and innerEdges then
		innerBorder:SetShown(borderSize > 0)
		innerBorder:ClearAllPoints()
		innerBorder:SetPoint("TOPLEFT", button, "TOPLEFT", borderSize, -borderSize)
		innerBorder:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -borderSize, borderSize)

		innerEdges.top:SetHeight(borderSize)
		innerEdges.bottom:SetHeight(borderSize)
		innerEdges.left:SetWidth(borderSize)
		innerEdges.right:SetWidth(borderSize)
	end

	if button.SetHitRectInsets then
		button:SetHitRectInsets(borderSize, borderSize, borderSize, borderSize)
	end
end

function AuraButtons:ApplyCooldownSettings(button, cachedSettings)
	button.cooldown:SetHideCountdownNumbers(not cachedSettings.showCooldown)

	if cachedSettings.showCooldown and button.cooldown.SetCountdownFont then
		local fontSize = cachedSettings.cooldownFontSizeUI
		local fontName = "MRF_CooldownFont_" .. tostring(fontSize)
		local cooldownFont = _G[fontName]
		if not cooldownFont then
			cooldownFont = CreateFont(fontName)
		end
		cooldownFont:SetFont(addon.Utilities:GetGameFontNormalPath(), fontSize, "OUTLINE")
		button.cooldown:SetCountdownFont(fontName)
	end
end

function AuraButtons:ApplyCountSettings(button, cachedSettings)
	button.count:SetFont(addon.Utilities:GetGameFontNormalPath(), cachedSettings.stacksFontSizeUI, "OUTLINE")
	button.count:ClearAllPoints()
	button.count:SetAlpha(cachedSettings.showStacks and 1 or 0)
	button.count:SetPoint(
		"BOTTOMRIGHT",
		button,
		"BOTTOMRIGHT",
		-cachedSettings.countOffsetUI,
		cachedSettings.countOffsetUI
	)
end

function AuraButtons:ApplySettings(button, cachedSettings)
	self:ApplyIconSettings(button, cachedSettings)
	self:ApplyBorderSettings(button, cachedSettings)
	self:ApplyCooldownSettings(button, cachedSettings)
	self:ApplyCountSettings(button, cachedSettings)
	self:ApplyTooltipSettings(button, cachedSettings)
end
