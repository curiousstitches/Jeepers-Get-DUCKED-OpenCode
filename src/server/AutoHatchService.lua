--!nocheck
-- src/server/AutoHatchService.lua
-- Opens the current map egg every few seconds for players with the Auto-Hatch pass.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DuckCatalog = require(Shared.DuckCatalog)
local Profiles = require(script.Parent.Profiles)
local EggService = require(script.Parent.EggService)

local AutoHatchService = {}

function AutoHatchService.Start()
	task.spawn(function()
		local nextHatchAt = {}
		while true do
			task.wait(1)
			for _, player in ipairs(Players:GetPlayers()) do
				local profile = Profiles.Get(player)
				if profile and profile.autoHatch then
					local passes = Profiles.GetPasses(player)
					if passes.auto_hatch then
						local map = GameConfig.Maps[profile.currentMap]
						local egg = map and DuckCatalog.EggById[map.eggId]
						if egg and profile.coins >= egg.cost then
							local now = os.clock()
							nextHatchAt[player] = nextHatchAt[player] or 0
							if now >= nextHatchAt[player] then
								nextHatchAt[player] = now + GameConfig.AutoHatchInterval
								local ok, err = pcall(EggService.Hatch, player, egg.id, {
									source = "auto",
									silent = true,
									skipRateLimit = true,
								})
								if not ok then
									warn("[AutoHatch] Hatch failed: " .. tostring(err))
								end
							end
						end
					end
				end
			end
		end
	end)
end

return AutoHatchService
