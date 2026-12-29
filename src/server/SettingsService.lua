--!nocheck
-- src/server/SettingsService.lua
-- Validates and saves player settings (volumes, camera, controls, effects).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Profiles = require(script.Parent.Profiles)

local SettingsService = {}

local function isUnit(value)
	return type(value) == "number" and value == value and value >= 0 and value <= 1
end

-- Returns true when the key and value were accepted.
function SettingsService.Update(player, key, value)
	local profile = Profiles.Get(player)
	if not profile or type(key) ~= "string" then
		return false
	end
	local settings = profile.settings
	if type(settings) ~= "table" then
		return false
	end

	local accepted = false
	if key == "musicVolume" or key == "soundVolume" then
		if isUnit(value) then
			settings[key] = math.clamp(value, 0, 1)
			accepted = true
		end
	elseif key == "cameraMode" then
		if type(value) == "string" and GameConfig.CameraModes[value] then
			settings.cameraMode = value
			accepted = true
		end
	elseif key == "cameraShake" or key == "reducedEffects" then
		if type(value) == "boolean" then
			settings[key] = value
			accepted = true
		end
	elseif key == "boostMode" then
		if value == "Tap" or value == "Hold" then
			settings.boostMode = value
			accepted = true
		end
	end

	if accepted then
		Profiles.PushStats(player)
		task.spawn(Profiles.Save, player)
	end
	return accepted
end

return SettingsService
