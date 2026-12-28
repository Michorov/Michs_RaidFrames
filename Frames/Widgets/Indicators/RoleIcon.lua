local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.Widgets = addon.Frames.Widgets or {}
addon.Frames.Widgets.Indicators = addon.Frames.Widgets.Indicators or {}
addon.Frames.Widgets.Indicators.RoleIcon = addon.Frames.Widgets.Indicators.RoleIcon or {}

local RoleIcon = addon.Frames.Widgets.Indicators.RoleIcon
local liveScaler = addon.PixelPerfectLiveScaler
local previewScaler = addon.PixelPerfectPreviewScaler

local settingsCache = setmetatable({}, { __mode = "k" })
local eventsRegistered = nil

local EVENTS = {
	"PLAYER_ROLES_ASSIGNED",
}

local function UpdateSettingsCache(frame, settings)
	local widgets = (settings and settings.widgets) or {}
	local indicators = widgets.indicators or {}
	local roleIcon = indicators.roleIcon or {}
	local scaler = frame.frameType == "preview" and previewScaler or liveScaler

	local result = {
		enabled = roleIcon.enabled == true,
		showTank = roleIcon.showTank ~= false,
		showHealer = roleIcon.showHealer ~= false,
		showDps = roleIcon.showDps ~= false,
		anchor = roleIcon.anchor or "TOPLEFT",
		sizeUI = scaler:ToUI(roleIcon.size or 16),
		offsetXUI = scaler:ToUI(roleIcon.offsetX or 0),
		offsetYUI = scaler:ToUI(roleIcon.offsetY or 0),
	}

	settingsCache[settings] = result
	return result
end

local function UpdateEvents()
	local profile = addon.Database:GetProfile()
	local partyRoleIcon = profile.party.widgets.indicators.roleIcon
	local raidRoleIcon = addon.FrameRegistry:ResolveRaidSettings(profile).widgets.indicators.roleIcon
	local shouldRegister = partyRoleIcon.enabled == true or raidRoleIcon.enabled == true

	if eventsRegistered == shouldRegister then
		return
	end

	eventsRegistered = shouldRegister

	for _, event in ipairs(EVENTS) do
		if shouldRegister then
			addon.EventHandler:RegisterTrackedEvent(event, RoleIcon)
		else
			addon.EventHandler:UnregisterTrackedEvent(event, RoleIcon)
		end
	end
end

local function ApplyRoleAtlas(texture, role)
	if role == "TANK" then
		texture:SetAtlas("groupfinder-icon-role-large-tank")
	elseif role == "HEALER" then
		texture:SetAtlas("groupfinder-icon-role-large-heal")
	elseif role == "DAMAGER" then
		texture:SetAtlas("groupfinder-icon-role-large-dps")
	else
		return false
	end

	return true
end

local function IsRoleEnabled(cachedSettings, role)
	if role == "TANK" then
		return cachedSettings.showTank
	end

	if role == "HEALER" then
		return cachedSettings.showHealer
	end

	if role == "DAMAGER" then
		return cachedSettings.showDps
	end

	return false
end

function RoleIcon:Ensure(frame)
	local container = frame.roleIcon

	if container then
		return
	end

	if frame.frameType == "boss" then
		return
	end

	container = CreateFrame("Frame", nil, frame)
	container:SetFrameLevel(32)
	container.texture = container:CreateTexture(nil, "OVERLAY")
	container.texture:SetAllPoints(container)
	container:Hide()

	frame.roleIcon = container
end

function RoleIcon:UpdateSettings(frame, settings)
	local container = frame.roleIcon

	if not container then
		return
	end

	local cachedSettings = UpdateSettingsCache(frame, settings)

	if frame.dataProvider == addon.Frames.DataProvider.Live then
		UpdateEvents()
	end

	if not cachedSettings.enabled then
		container:Hide()
		return
	end

	container:ClearAllPoints()
	container:SetPoint(
		cachedSettings.anchor,
		frame,
		cachedSettings.anchor,
		cachedSettings.offsetXUI,
		cachedSettings.offsetYUI
	)
	container:SetSize(cachedSettings.sizeUI, cachedSettings.sizeUI)
end

function RoleIcon:UpdateState(frame, settings)
	local container = frame.roleIcon

	if not container then
		return
	end

	if frame.previewWidgetVisibility and frame.previewWidgetVisibility.roleIcon ~= true then
		container:Hide()
		return
	end

	local cachedSettings = settingsCache[settings] or UpdateSettingsCache(frame, settings)

	if not cachedSettings.enabled then
		container:Hide()
		return
	end

	local provider = frame.dataProvider
	if not provider or type(provider.GetRole) ~= "function" then
		container:Hide()
		return
	end

	local role = provider:GetRole(frame)
	if role ~= "TANK" and role ~= "HEALER" and role ~= "DAMAGER" then
		container:Hide()
		return
	end

	if frame.frameType ~= "preview" and not IsRoleEnabled(cachedSettings, role) then
		container:Hide()
		return
	end

	container.texture:SetTexCoord(0, 1, 0, 1)
	ApplyRoleAtlas(container.texture, role)
	container:Show()
end

function RoleIcon:Init()
	addon.Modules:Register({
		module = self,
		settingsReason = "roleIconSettingsChanged",
		stateReason = "roleIconStateChanged",
	})

	liveScaler:RegisterForUpdate(function()
		addon.UpdateScheduler:Notify("roleIconSettingsChanged")
	end)
end
