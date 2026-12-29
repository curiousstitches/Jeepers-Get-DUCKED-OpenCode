--!nocheck
-- src/server/JeepService.lua
-- Buying and equipping jeeps. A jeep attaches to the lead duck for a boost.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Util = require(Shared.Util)
local Profiles = require(script.Parent.Profiles)
local Stats = require(script.Parent.Stats)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")

local JeepService = {}

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

function JeepService.Buy(player, jeepId)
	local profile = Profiles.Get(player)
	if not profile or type(jeepId) ~= "string" then
		return
	end
	local jeep = GameConfig.Jeeps[jeepId]
	if not jeep then
		return
	end
	if profile.ownedJeeps[jeepId] and jeep.unlock ~= "pass" then
		notice(player, "You already own the " .. jeep.name .. ".", "info")
		return
	end
	if jeep.unlock == "pass" then
		notice(player, "The " .. jeep.name .. " comes with a game pass. Open the Shop to get it.", "info")
		return
	end
	if jeep.unlock == "tokens" then
		if profile.raceTokens < jeep.cost then
			notice(player, ("You need %d race tokens for the %s. You have %d."):format(jeep.cost, jeep.name, profile.raceTokens), "warn")
			return
		end
		profile.raceTokens -= jeep.cost
	elseif jeep.unlock == "coins" then
		if not Profiles.TrySpendCoins(player, jeep.cost) then
			notice(player, ("Not enough coins. The %s costs %s coins."):format(jeep.name, Util.fmt(jeep.cost)), "warn")
			return
		end
	else
		return
	end
	profile.ownedJeeps[jeepId] = true
	profile.equippedJeep = jeepId
	Profiles.PushStats(player)
	notice(player, ("Unlocked and equipped the %s!"):format(jeep.name), "good")
end

function JeepService.Equip(player, jeepId)
	local profile = Profiles.Get(player)
	if not profile or type(jeepId) ~= "string" then
		return
	end
	local jeep = GameConfig.Jeeps[jeepId]
	if not jeep then
		return
	end
	local passes = Profiles.GetPasses(player)
	if not Stats.isJeepUnlocked(profile, passes, jeepId) then
		if jeep.unlock == "pass" then
			notice(player, "The " .. jeep.name .. " needs the " .. tostring(GameConfig.Passes[jeep.passKey] and GameConfig.Passes[jeep.passKey].name or "pass") .. ".", "warn")
		else
			notice(player, "Unlock the " .. jeep.name .. " first.", "warn")
		end
		return
	end
	profile.equippedJeep = jeepId
	Profiles.PushStats(player)
end

function JeepService.Unequip(player)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	profile.equippedJeep = nil
	Profiles.PushStats(player)
end

return JeepService
