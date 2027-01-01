local _, addon = ...

addon.Frames = addon.Frames or {}
local Frames = addon.Frames
local liveScaler = addon.PixelPerfectLiveScaler

local ARENA_RAID_MAX_UNITS = 3

function Frames:GetLayoutSpacing(settings)
	settings = settings or {}
	local spacing = settings.spacing or {}
	local border = settings.border or {}

	local borderSizeUI = border.thicknessPx > 0 and liveScaler:ToUI(1) or 0
	local spacingXUI = spacing.x < 1 and -borderSizeUI or liveScaler:ToUI(spacing.x)
	local spacingYUI = spacing.y < 1 and -borderSizeUI or liveScaler:ToUI(spacing.y)

	return spacingXUI, spacingYUI
end

local function GetLayoutSettings(settings, defaultWidth, defaultHeight, defaultDirection)
	settings = settings or {}

	local position = settings.position or {}
	local size = settings.size or {}
	local spacingXUI, spacingYUI = Frames:GetLayoutSpacing(settings)

	local direction = settings.direction or defaultDirection
	local isHorizontal = (direction == "HORIZONTAL")

	return {
		direction = direction,
		isHorizontal = isHorizontal,
		enabled = settings.groups or {},
		reverse = settings.reverse == true,
		positionX = addon.Utilities:ToPixels(position.x or 0),
		positionY = addon.Utilities:ToPixels(position.y or 0),
		frameWidthPx = addon.Utilities:ToPixels(size.width or defaultWidth),
		frameHeightPx = addon.Utilities:ToPixels(size.height or defaultHeight),
		spacingXUI = spacingXUI,
		spacingYUI = spacingYUI,
	}
end

local function UpdateTestRaidLayout(group, settings)
	local layout = GetLayoutSettings(settings, 112, 56, "HORIZONTAL")

	local enabled = layout.enabled
	local direction = layout.direction
	local reverse = layout.reverse

	local positionX = layout.positionX
	local positionY = layout.positionY
	local frameWidthPx = layout.frameWidthPx
	local frameHeightPx = layout.frameHeightPx
	local spacingXPx = addon.Utilities:ToPixels(layout.spacingXUI)
	local spacingYPx = addon.Utilities:ToPixels(layout.spacingYUI)
	local showGroupLabel = settings.showGroupLabel == true

	local slotMap = {}
	local frameIndex = 1

	for subgroup = 1, 8 do
		slotMap[subgroup] = {}
		for slot = 1, 5 do
			slotMap[subgroup][slot] = group.frames[frameIndex]
			frameIndex = frameIndex + 1
		end
	end

	local orderedGroups = {}
	for subgroup = 1, 8 do
		local isEnabled = enabled[subgroup]
		if isEnabled == nil then
			isEnabled = true
		end

		if isEnabled then
			table.insert(orderedGroups, subgroup)
		end
	end

	if reverse then
		local i, j = 1, #orderedGroups
		while i < j do
			orderedGroups[i], orderedGroups[j] = orderedGroups[j], orderedGroups[i]
			i = i + 1
			j = j - 1
		end
	end

	if #orderedGroups == 0 then
		local scaledOnePx = addon.Utilities:ScaleEven(1)

		group.container:ClearAllPoints()
		group.container:SetPoint(
			"CENTER",
			UIParent,
			"CENTER",
			addon.Utilities:ToUI(positionX),
			addon.Utilities:ToUI(positionY)
		)
		group.container:SetSize(addon.Utilities:ToUI(scaledOnePx), addon.Utilities:ToUI(scaledOnePx))

		for _, frame in ipairs(group.frames) do
			if frame then
				frame:Hide()
			end
		end

		for _, text in ipairs(group.container.groupTexts) do
			text:Hide()
		end

		return
	end

	local enabledSet = {}
	for _, subgroup in ipairs(orderedGroups) do
		enabledSet[subgroup] = true
	end

	for subgroup = 1, 8 do
		local isGroupEnabled = enabledSet[subgroup] == true
		for slot = 1, 5 do
			local frame = slotMap[subgroup][slot]
			if frame then
				if isGroupEnabled then
					frame:Show()
				else
					frame:Hide()
				end
			end
		end
	end

	local isVertical = (direction == "VERTICAL")
	local groupCount = #orderedGroups

	local totalCols = isVertical and 5 or groupCount
	local totalRows = isVertical and groupCount or 5

	local scaledFrameWidthPx = addon.Utilities:ScaleEven(frameWidthPx)
	local scaledFrameHeightPx = addon.Utilities:ScaleEven(frameHeightPx)
	local groupTextOffsetPx = addon.Utilities:Scale(addon.Utilities:ToPixels(4))

	local scaledContainerWidthPx = (totalCols * scaledFrameWidthPx) + ((totalCols - 1) * spacingXPx)
	local scaledContainerHeightPx = (totalRows * scaledFrameHeightPx) + ((totalRows - 1) * spacingYPx)

	if (scaledContainerWidthPx % 2) ~= 0 then
		scaledContainerWidthPx = scaledContainerWidthPx + 1
	end
	if (scaledContainerHeightPx % 2) ~= 0 then
		scaledContainerHeightPx = scaledContainerHeightPx + 1
	end

	group.container:ClearAllPoints()
	group.container:SetPoint(
		"CENTER",
		UIParent,
		"CENTER",
		addon.Utilities:ToUI(positionX),
		addon.Utilities:ToUI(positionY)
	)
	group.container:SetSize(addon.Utilities:ToUI(scaledContainerWidthPx), addon.Utilities:ToUI(scaledContainerHeightPx))

	for groupPos, subgroup in ipairs(orderedGroups) do
		local groupText = group.container.groupTexts[subgroup]

		for slot = 1, 5 do
			local frame = slotMap[subgroup][slot]
			if frame then
				local colIndex
				local rowIndex

				if isVertical then
					colIndex = slot - 1
					rowIndex = groupPos - 1
				else
					colIndex = groupPos - 1
					rowIndex = slot - 1
				end

				local offsetXPx = colIndex * (scaledFrameWidthPx + spacingXPx)
				local offsetYPx = rowIndex * (scaledFrameHeightPx + spacingYPx)

				frame:ClearAllPoints()
				frame:SetPoint(
					"TOPLEFT",
					group.container,
					"TOPLEFT",
					addon.Utilities:ToUI(offsetXPx),
					-addon.Utilities:ToUI(offsetYPx)
				)
				frame:SetSize(addon.Utilities:ToUI(scaledFrameWidthPx), addon.Utilities:ToUI(scaledFrameHeightPx))
				frame:Show()
			end
		end

		local anchorFrame = slotMap[subgroup][1]
		groupText:ClearAllPoints()

		if isVertical then
			groupText:SetPoint("RIGHT", anchorFrame, "LEFT", addon.Utilities:ToUI(-groupTextOffsetPx), 0)
		else
			groupText:SetPoint("BOTTOM", anchorFrame, "TOP", 0, addon.Utilities:ToUI(groupTextOffsetPx))
		end

		groupText:SetShown(showGroupLabel)
	end

	for subgroup = 1, 8 do
		if not enabledSet[subgroup] then
			group.container.groupTexts[subgroup]:Hide()
		end
	end
end

function Frames:UpdatePreviewFrameLayout(frame, settings)
	local size = (settings and settings.size) or {}
	local widthPx = addon.Utilities:ToPixels(size.width)
	local heightPx = addon.Utilities:ToPixels(size.height)

	if (widthPx % 2) ~= 0 then
		widthPx = widthPx + 1
	end

	if (heightPx % 2) ~= 0 then
		heightPx = heightPx + 1
	end

	frame:SetSize(addon.Utilities:ToUI(widthPx), addon.Utilities:ToUI(heightPx))

	return widthPx, heightPx
end

local function UpdateRaidHeaderLayoutArena(group, partySettings)
	for i = 2, 8 do
		local header = group.containers[i]
		if header then
			header:Hide()
		end
	end

	local header = group.containers[1]
	if not header then
		return
	end

	local layout = GetLayoutSettings(partySettings, 128, 64, "VERTICAL")

	local frameWidth = addon.Utilities:ToUI(addon.Utilities:ScaleEven(layout.frameWidthPx))
	local frameHeight = addon.Utilities:ToUI(addon.Utilities:ScaleEven(layout.frameHeightPx))
	local spacingY = layout.spacingYUI
	local posX = addon.Utilities:ToUI(layout.positionX)
	local posY = addon.Utilities:ToUI(layout.positionY)

	header:SetAttribute("frameWidth", frameWidth)
	header:SetAttribute("frameHeight", frameHeight)
	header:SetAttribute("point", "TOP")
	header:SetAttribute("xOffset", 0)
	header:SetAttribute("yOffset", -spacingY)
	header:SetAttribute("columnAnchorPoint", "TOPLEFT")

	for i = 1, 5 do
		local child = header:GetAttribute("child" .. i)
		if child then
			child:ClearAllPoints()
		end
	end
	header:SetAttribute("unitsPerColumn", 5)

	for i = 1, 5 do
		local child = header:GetAttribute("child" .. i)
		if child then
			child:SetSize(frameWidth, frameHeight)
		end
	end

	local totalHeight = (ARENA_RAID_MAX_UNITS * frameHeight) + ((ARENA_RAID_MAX_UNITS - 1) * spacingY)
	header:ClearAllPoints()
	header:SetPoint("TOP", UIParent, "CENTER", posX, posY + totalHeight / 2)
	header:Show()
end

local function UpdateRaidHeaderLayout(group, settings)
	local _, instanceType = IsInInstance()
	if instanceType == "arena" then
		local profile = addon.Database:GetProfile()
		return UpdateRaidHeaderLayoutArena(group, profile.party or {})
	end

	local layout = GetLayoutSettings(settings, 112, 56, "HORIZONTAL")

	local frameWidthPx = addon.Utilities:ScaleEven(layout.frameWidthPx)
	local frameHeightPx = addon.Utilities:ScaleEven(layout.frameHeightPx)
	local spacingXPx = addon.Utilities:ToPixels(layout.spacingXUI)
	local spacingYPx = addon.Utilities:ToPixels(layout.spacingYUI)
	local positionXPx = layout.positionX
	local positionYPx = layout.positionY
	local isVertical = not layout.isHorizontal
	local groupTextOffsetPx = addon.Utilities:Scale(addon.Utilities:ToPixels(4))

	local enabled = layout.enabled
	local reverse = layout.reverse

	local orderedGroups = {}
	for subgroup = 1, 8 do
		if enabled[subgroup] then
			table.insert(orderedGroups, subgroup)
		end
	end

	if reverse then
		local i, j = 1, #orderedGroups
		while i < j do
			orderedGroups[i], orderedGroups[j] = orderedGroups[j], orderedGroups[i]
			i = i + 1
			j = j - 1
		end
	end

	local groupCount = #orderedGroups

	local totalWidthPx = isVertical and ((5 * frameWidthPx) + (4 * spacingXPx))
		or (groupCount * frameWidthPx + math.max(0, groupCount - 1) * spacingXPx)

	local totalHeightPx = isVertical and (groupCount * frameHeightPx + math.max(0, groupCount - 1) * spacingYPx)
		or ((5 * frameHeightPx) + (4 * spacingYPx))

	if totalWidthPx % 2 ~= 0 then
		totalWidthPx = totalWidthPx + 1
	end
	if totalHeightPx % 2 ~= 0 then
		totalHeightPx = totalHeightPx + 1
	end

	local originXPx = positionXPx - totalWidthPx / 2
	local originYPx = positionYPx + totalHeightPx / 2

	local groupPos = 0
	for _, subgroup in ipairs(orderedGroups) do
		local header = group.containers[subgroup]
		if header then
			header:SetAttribute("frameWidth", addon.Utilities:ToUI(frameWidthPx))
			header:SetAttribute("frameHeight", addon.Utilities:ToUI(frameHeightPx))
			if isVertical then
				header:SetAttribute("point", "LEFT")
				header:SetAttribute("xOffset", layout.spacingXUI)
				header:SetAttribute("yOffset", 0)
				header:SetAttribute("columnAnchorPoint", "TOPLEFT")
			else
				header:SetAttribute("point", "TOP")
				header:SetAttribute("xOffset", 0)
				header:SetAttribute("yOffset", -layout.spacingYUI)
				header:SetAttribute("columnAnchorPoint", "TOPLEFT")
			end

			for i = 1, 5 do
				local child = header:GetAttribute("child" .. i)
				if child then
					child:ClearAllPoints()
				end
			end
			header:SetAttribute("unitsPerColumn", 5)

			for i = 1, 5 do
				local child = header:GetAttribute("child" .. i)
				if child then
					child:SetSize(addon.Utilities:ToUI(frameWidthPx), addon.Utilities:ToUI(frameHeightPx))
				end
			end

			header:ClearAllPoints()
			if isVertical then
				header:SetPoint(
					"TOPLEFT",
					UIParent,
					"CENTER",
					addon.Utilities:ToUI(originXPx),
					addon.Utilities:ToUI(originYPx - groupPos * (frameHeightPx + spacingYPx))
				)
				header.groupText:ClearAllPoints()
				header.groupText:SetPoint("RIGHT", header, "LEFT", addon.Utilities:ToUI(-groupTextOffsetPx), 0)
			else
				header:SetPoint(
					"TOP",
					UIParent,
					"CENTER",
					addon.Utilities:ToUI(originXPx + groupPos * (frameWidthPx + spacingXPx) + frameWidthPx / 2),
					addon.Utilities:ToUI(originYPx)
				)
				header.groupText:ClearAllPoints()
				header.groupText:SetPoint("BOTTOM", header, "TOP", 0, addon.Utilities:ToUI(groupTextOffsetPx))
			end

			groupPos = groupPos + 1
		end
	end
end

local function UpdateTestPartyLayout(group, settings)
	local layout = GetLayoutSettings(settings, 128, 64, "VERTICAL")
	local isHorizontal = layout.isHorizontal

	local frameWidth = addon.Utilities:ScaleEven(layout.frameWidthPx)
	local frameHeight = addon.Utilities:ScaleEven(layout.frameHeightPx)
	local spacingX = addon.Utilities:ToPixels(layout.spacingXUI)
	local spacingY = addon.Utilities:ToPixels(layout.spacingYUI)
	local positionX = layout.positionX
	local positionY = layout.positionY
	local frameCount = #group.frames

	local containerWidth = isHorizontal and (frameCount * frameWidth + (frameCount - 1) * spacingX) or frameWidth
	local containerHeight = isHorizontal and frameHeight or (frameCount * frameHeight + (frameCount - 1) * spacingY)

	if (containerWidth % 2) ~= 0 then
		containerWidth = containerWidth + 1
	end
	if (containerHeight % 2) ~= 0 then
		containerHeight = containerHeight + 1
	end

	group.container:ClearAllPoints()
	group.container:SetPoint(
		"CENTER",
		UIParent,
		"CENTER",
		addon.Utilities:ToUI(positionX),
		addon.Utilities:ToUI(positionY)
	)
	group.container:SetSize(addon.Utilities:ToUI(containerWidth), addon.Utilities:ToUI(containerHeight))

	for i, frame in ipairs(group.frames) do
		local offsetX = isHorizontal and (i - 1) * (frameWidth + spacingX) or 0
		local offsetY = isHorizontal and 0 or (i - 1) * (frameHeight + spacingY)

		frame:ClearAllPoints()
		frame:SetPoint(
			"TOPLEFT",
			group.container,
			"TOPLEFT",
			addon.Utilities:ToUI(offsetX),
			-addon.Utilities:ToUI(offsetY)
		)
		frame:SetSize(addon.Utilities:ToUI(frameWidth), addon.Utilities:ToUI(frameHeight))
	end
end

local function UpdateBossUnitGroupLayout(group, settings)
	settings = settings or {}

	local defaultWidth = group.settingsType == "party" and 128 or 112
	local defaultHeight = group.settingsType == "party" and 64 or 56
	local defaultDirection = group.settingsType == "party" and "VERTICAL" or "HORIZONTAL"
	local layout = GetLayoutSettings(settings, defaultWidth, defaultHeight, defaultDirection)
	local npcPosition = settings.npcPosition or {}
	local npcDirection = settings.npcDirection or defaultDirection
	local isHorizontal = npcDirection == "HORIZONTAL"

	local frameWidth = addon.Utilities:ScaleEven(layout.frameWidthPx)
	local frameHeight = addon.Utilities:ScaleEven(layout.frameHeightPx)
	local spacingX = addon.Utilities:ToPixels(layout.spacingXUI)
	local spacingY = addon.Utilities:ToPixels(layout.spacingYUI)
	local positionX = addon.Utilities:ToPixels(npcPosition.x or 0)
	local positionY = addon.Utilities:ToPixels(npcPosition.y or 0)
	local frameCount = #group.frames

	local containerWidth = isHorizontal and (frameCount * frameWidth + (frameCount - 1) * spacingX) or frameWidth
	local containerHeight = isHorizontal and frameHeight or (frameCount * frameHeight + (frameCount - 1) * spacingY)

	if (containerWidth % 2) ~= 0 then
		containerWidth = containerWidth + 1
	end
	if (containerHeight % 2) ~= 0 then
		containerHeight = containerHeight + 1
	end

	group.container:ClearAllPoints()
	group.container:SetPoint(
		"CENTER",
		UIParent,
		"CENTER",
		addon.Utilities:ToUI(positionX),
		addon.Utilities:ToUI(positionY)
	)
	group.container:SetSize(addon.Utilities:ToUI(containerWidth), addon.Utilities:ToUI(containerHeight))

	if group.container.dragOverlay and group.container.dragOverlay.statusText then
		local statusText = settings.npcEnabled == false and addon.L["Disabled"] or ""
		group.container.dragOverlay.statusText:SetText(statusText)
	end

	for i, frame in ipairs(group.frames) do
		local offsetX = isHorizontal and (i - 1) * (frameWidth + spacingX) or 0
		local offsetY = isHorizontal and 0 or (i - 1) * (frameHeight + spacingY)

		frame:ClearAllPoints()
		frame:SetPoint(
			"TOPLEFT",
			group.container,
			"TOPLEFT",
			addon.Utilities:ToUI(offsetX),
			-addon.Utilities:ToUI(offsetY)
		)
		frame:SetSize(addon.Utilities:ToUI(frameWidth), addon.Utilities:ToUI(frameHeight))
	end
end

local function UpdatePartyHeaderLayout(group, settings)
	local header = group.container
	local layout = GetLayoutSettings(settings, 128, 64, "VERTICAL")

	local frameWidthPx = addon.Utilities:ScaleEven(layout.frameWidthPx)
	local frameHeightPx = addon.Utilities:ScaleEven(layout.frameHeightPx)
	local spacingXPx = addon.Utilities:ToPixels(layout.spacingXUI)
	local spacingYPx = addon.Utilities:ToPixels(layout.spacingYUI)
	local positionXPx = layout.positionX
	local positionYPx = layout.positionY
	local isHorizontal = layout.isHorizontal

	if isHorizontal then
		header:SetAttribute("point", "LEFT")
		header:SetAttribute("xOffset", layout.spacingXUI)
		header:SetAttribute("yOffset", 0)
		header:SetAttribute("columnSpacing", layout.spacingXUI)
		header:SetAttribute("columnAnchorPoint", "LEFT")
	else
		header:SetAttribute("point", "TOP")
		header:SetAttribute("xOffset", 0)
		header:SetAttribute("yOffset", -layout.spacingYUI)
	end

	header:SetAttribute("frameWidth", addon.Utilities:ToUI(frameWidthPx))
	header:SetAttribute("frameHeight", addon.Utilities:ToUI(frameHeightPx))

	for i = 1, 5 do
		local child = header:GetAttribute("child" .. i)
		if child then
			child:ClearAllPoints()
		end
	end

	header:SetAttribute("unitsPerColumn", isHorizontal and 1 or 5)

	for i = 1, 5 do
		local child = header:GetAttribute("child" .. i)
		if child then
			child:SetSize(addon.Utilities:ToUI(frameWidthPx), addon.Utilities:ToUI(frameHeightPx))
		end
	end

	if isHorizontal then
		local totalWidthPx = (5 * frameWidthPx) + (4 * spacingXPx)
		header:ClearAllPoints()
		header:SetPoint(
			"LEFT",
			UIParent,
			"CENTER",
			addon.Utilities:ToUI(positionXPx - totalWidthPx / 2),
			addon.Utilities:ToUI(positionYPx)
		)
	else
		local totalHeightPx = (5 * frameHeightPx) + (4 * spacingYPx)
		header:ClearAllPoints()
		header:SetPoint(
			"TOP",
			UIParent,
			"CENTER",
			addon.Utilities:ToUI(positionXPx),
			addon.Utilities:ToUI(positionYPx + totalHeightPx / 2)
		)
	end
end

function Frames:UpdateLayout(group, settings)
	if group.isBossGroup then
		UpdateBossUnitGroupLayout(group, settings)
		return
	end

	if group.settingsType == "party" then
		if group.isTestGroup then
			UpdateTestPartyLayout(group, settings)
		else
			UpdatePartyHeaderLayout(group, settings)
		end
	else
		if group.isTestGroup then
			UpdateTestRaidLayout(group, settings)
		else
			UpdateRaidHeaderLayout(group, settings)
		end
	end
end
