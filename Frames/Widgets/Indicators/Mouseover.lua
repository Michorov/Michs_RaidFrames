local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Indicators = addon.Frames.Widgets.Indicators or {}
addon.Frames.Widgets.Indicators.Mouseover = addon.Frames.Widgets.Indicators.Mouseover or {}

local Mouseover = addon.Frames.Widgets.Indicators.Mouseover
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local indicators = widgets.indicators or {}
	local mouseover = indicators.mouseover or {}
	local border = (settings and settings.border) or {}
	local color = mouseover.color or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler
	local borderSizeUI = scaler:ToUI(1)

	local result = {
		enabled = mouseover.enabled == true,
		color = { r = color.r or 227 / 255, g = color.g or 220 / 255, b = color.b or 195 / 255, a = color.a or 1 },
		borderSizeUI = borderSizeUI,
		insetUI = (border.thicknessPx or 1) > 0 and borderSizeUI or 0,
	}

	settingsCache[settings] = result
	return result
end

function Mouseover:Ensure(frame)
	local container = frame.mouseover

	if container then
		return
	end

	if frame.frameType == "boss" then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetAllPoints(frame)
	container:SetFrameLevel(24)
	container:EnableMouse(false)

	container.top = container:CreateTexture(nil, "OVERLAY", nil, 0)
	container.bottom = container:CreateTexture(nil, "OVERLAY", nil, 0)
	container.left = container:CreateTexture(nil, "OVERLAY", nil, 0)
	container.right = container:CreateTexture(nil, "OVERLAY", nil, 0)

	for _, texture in ipairs({ container.top, container.bottom, container.left, container.right }) do
		if texture.SetSnapToPixelGrid then
			texture:SetSnapToPixelGrid(true)
		end
		if texture.SetTexelSnappingBias then
			texture:SetTexelSnappingBias(0)
		end
	end

	container:Hide()
	frame.mouseover = container

	if frame.frameType ~= "preview" then
		local function RequestUpdate()
			addon.UpdateScheduler:Notify("mouseoverStateChanged", frame.unit)
		end

		frame:HookScript("OnEnter", RequestUpdate)
		frame:HookScript("OnLeave", RequestUpdate)
		frame:HookScript("OnShow", RequestUpdate)
		frame:HookScript("OnHide", function()
			container:Hide()
		end)
		container:SetScript("OnUpdate", function()
			if not frame:IsMouseOver() then
				RequestUpdate()
			end
		end)
	end
end

function Mouseover:UpdateSettings(frame, settings)
	local container = frame.mouseover

	if not container then
		return
	end

	local cachedSettings = UpdateSettingsCache(frame, settings)

	if not cachedSettings.enabled then
		container:Hide()
		return
	end

	local inset = cachedSettings.insetUI

	container.left:ClearAllPoints()
	container.left:SetPoint("TOPLEFT", container, "TOPLEFT", inset, -inset)
	container.left:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", inset, inset)
	container.left:SetWidth(cachedSettings.borderSizeUI)

	container.right:ClearAllPoints()
	container.right:SetPoint("TOPRIGHT", container, "TOPRIGHT", -inset, -inset)
	container.right:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -inset, inset)
	container.right:SetWidth(cachedSettings.borderSizeUI)

	container.top:ClearAllPoints()
	container.top:SetPoint("TOPLEFT", container.left, "TOPRIGHT", 0, 0)
	container.top:SetPoint("TOPRIGHT", container.right, "TOPLEFT", 0, 0)
	container.top:SetHeight(cachedSettings.borderSizeUI)

	container.bottom:ClearAllPoints()
	container.bottom:SetPoint("BOTTOMLEFT", container.left, "BOTTOMRIGHT", 0, 0)
	container.bottom:SetPoint("BOTTOMRIGHT", container.right, "BOTTOMLEFT", 0, 0)
	container.bottom:SetHeight(cachedSettings.borderSizeUI)

	local color = cachedSettings.color
	for _, texture in ipairs({ container.top, container.bottom, container.left, container.right }) do
		texture:SetColorTexture(color.r, color.g, color.b, color.a)
	end

	self:UpdateState(frame, settings)
end

function Mouseover:UpdateState(frame, settings)
	local container = frame.mouseover

	if not container then
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.mouseover ~= true then
		container:Hide()
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)

	if not cachedSettings.enabled then
		container:Hide()
		return
	end

	container:SetShown(frame.frameType == "preview" or (frame:IsVisible() and frame:IsMouseOver()))
end

function Mouseover:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "mouseoverSettingsChanged",
		stateReason = "mouseoverStateChanged",
	})
end
