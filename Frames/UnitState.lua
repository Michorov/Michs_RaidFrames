local _, addon = ...

addon.Frames = addon.Frames or {}
addon.Frames.UnitState = {}

local UnitState = addon.Frames.UnitState
local UnitHealth = UnitHealth
local unitStates = {}
local updatedStates = {}

function UnitState:Clear()
	for i = #updatedStates, 1, -1 do
		updatedStates[i].currentHealthUpdated = false
		updatedStates[i] = nil
	end
end

function UnitState:GetCurrentHealth(unit)
	local state = unitStates[unit]
	if not state then
		state = {}
		unitStates[unit] = state
	end

	if not state.currentHealthUpdated then
		state.currentHealth = UnitHealth(unit)
		state.currentHealthUpdated = true
		updatedStates[#updatedStates + 1] = state
	end

	return state.currentHealth
end
