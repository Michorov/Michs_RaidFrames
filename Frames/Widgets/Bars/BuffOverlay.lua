local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Bars = addon.Frames.Widgets.Bars or {}
addon.Frames.Widgets.Bars.BuffOverlay = addon.Frames.Widgets.Bars.BuffOverlay or {}

local BuffOverlay = addon.Frames.Widgets.Bars.BuffOverlay

function BuffOverlay:Ensure(frame)
	local overlay = frame.buffOverlays and frame.buffOverlays.overlay1

	if overlay then
		return
	end

	if frame.frameType ~= "preview" then
		return
	end

	frame.buffOverlays = frame.buffOverlays or {}

	overlay = CreateFrame("Frame", nil, frame)
	overlay:SetFrameLevel(5)
	overlay:Hide()

	overlay.texture = overlay:CreateTexture(nil, "ARTWORK")
	overlay.texture:SetAllPoints(overlay)
	overlay.texture:SetColorTexture(1, 1, 1, 1)

	frame.buffOverlays.overlay1 = overlay
end

function BuffOverlay:UpdateSettings(frame, settings)
	local overlays = frame.buffOverlays

	if not overlays then
		return
	end

	local healthTexture = frame.healthBar:GetStatusBarTexture()
	for _, overlay in pairs(overlays) do
		overlay:ClearAllPoints()
		overlay:SetAllPoints(healthTexture)
	end

	local bars = settings.widgets and settings.widgets.bars
	local configs = bars and bars.buffOverlays
	local specID = addon.Utilities:GetPlayerSpecID()
	for key, overlay in pairs(overlays) do
		local config = configs and configs[key]
		local spec = config and config.bySpec and config.bySpec[specID]
		local color = frame.previewWidgetVisibility.buffOverlay and spec and spec.enabled and spec.color
		if color then
			overlay.texture:SetColorTexture(color.r or 1, color.g or 1, color.b or 1, 1)
			overlay:Show()
		else
			overlay:Hide()
		end
	end
end

function BuffOverlay:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "updatePreviewIcons",
	})
end
