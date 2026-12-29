--!nocheck
-- src/server/IndexService.lua
-- Collection index milestone rewards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Util = require(Shared.Util)
local Profiles = require(script.Parent.Profiles)
local Stats = require(script.Parent.Stats)
local EventService = require(script.Parent.EventService)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")

local IndexService = {}

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

local function countIndex(profile)
	local total = 0
	for _ in pairs(profile.index) do
		total += 1
	end
	return total
end

function IndexService.Claim(player, milestoneCount)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	local wanted = tonumber(milestoneCount)
	if not wanted then
		return
	end
	wanted = math.floor(wanted)

	local milestone = nil
	for _, entry in ipairs(GameConfig.IndexMilestones) do
		if entry.count == wanted then
			milestone = entry
			break
		end
	end
	if not milestone then
		return
	end
	local key = tostring(milestone.count)
	if profile.claimedMilestones[key] then
		notice(player, "You already claimed that index reward.", "info")
		return
	end
	local discovered = countIndex(profile)
	if discovered < milestone.count then
		notice(player, ("Discover %d ducks to claim this reward. You have %d."):format(milestone.count, discovered), "warn")
		return
	end
	local stats = Profiles.GetStats(player)
	if not stats then
		return
	end
	local gain = math.max(1, math.floor(Stats.coinGain(milestone.coins, stats) * EventService.GetCoinMult()))
	profile.claimedMilestones[key] = true
	profile.coins += gain
	Profiles.PushStats(player)
	notice(player, ("Index reward claimed: +%s coins!"):format(Util.fmt(gain)), "good")
end

return IndexService
