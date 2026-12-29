--!nocheck
-- src/server/EggService.lua
-- Egg hatching: costs, rolls, inventory, index, batch hatches and hatch messages.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DuckCatalog = require(Shared.DuckCatalog)
local Goals = require(Shared.Goals)
local Util = require(Shared.Util)
local Profiles = require(script.Parent.Profiles)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")
local HatchResult = Remotes.event("HatchResult")
local HatchBatch = Remotes.event("HatchBatch")

local EggService = {}
local rng = Random.new()
local lastHatchAt = {}

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

local function addDuck(profile, duck, statsBefore, countAsHatch)
	local isNew = profile.index[duck.id] ~= true
	profile.inventory[duck.id] = (profile.inventory[duck.id] or 0) + 1
	profile.index[duck.id] = true
	if countAsHatch ~= false then
		profile.stats.ducksHatched = (profile.stats.ducksHatched or 0) + 1
	end
	-- Fill an empty slot automatically so new players see their duck right away.
	if statsBefore and #profile.equipped < statsBefore.petSlots then
		profile.equipped[#profile.equipped + 1] = duck.id
	end
	return { duckId = duck.id, isNew = isNew, count = profile.inventory[duck.id] }
end

-- Hatch one egg. opts:
--   source: "request" | "prompt" | "auto" | "robux" | "test"
--   silent: true for auto-hatch (client shows a toast instead of the big reveal)
--   skipRateLimit: true for auto/paid hatches
--   free: true only for paid eggs (the Robux product path pays for them)
function EggService.Hatch(player, eggId, opts)
	opts = opts or {}
	local profile = Profiles.Get(player)
	if not profile then
		return nil
	end
	if type(eggId) ~= "string" then
		return nil
	end
	local egg = DuckCatalog.EggById[eggId]
	if not egg then
		return nil
	end
	if player:GetAttribute("Racing") == true then
		if not opts.silent then
			notice(player, "Finish your race before you hatch eggs.", "warn")
		end
		return nil
	end

	local now = os.clock()
	if not opts.skipRateLimit then
		local last = lastHatchAt[player] or 0
		if now - last < 0.35 then
			notice(player, "Slow down a little.", "warn")
			return nil
		end
		lastHatchAt[player] = now
	end

	if egg.costType == "robux" then
		if not opts.free then
			notice(player, "This egg needs Robux.", "warn")
			return nil
		end
		if not Profiles.PaidEggsAllowed(player) then
			notice(player, "Paid random eggs are not available for your account or region.", "warn")
			return nil
		end
	else
		if opts.free then
			return nil
		end
		local map = GameConfig.Maps[profile.currentMap]
		if egg.costType == "coins" then
			if not map or map.eggId ~= egg.id then
				notice(player, "Travel to " .. tostring(egg.name) .. "'s map to hatch it.", "warn")
				return nil
			end
			if not Profiles.TrySpendCoins(player, egg.cost) then
				notice(player, "Not enough coins. You need " .. tostring(egg.cost) .. ".", "warn")
				return nil
			end
		elseif egg.costType == "tokens" then
			if profile.raceTokens < egg.cost then
				notice(player, "Not enough race tokens. Win races to earn more.", "warn")
				return nil
			end
			profile.raceTokens -= egg.cost
		else
			return nil
		end
	end

	local statsBefore = Profiles.GetStats(player)
	local duck = DuckCatalog.roll(egg, rng)
	local added = addDuck(profile, duck, statsBefore, true)
	Goals.addQuestProgress(profile, "hatches", 1)

	local result = {
		duckId = added.duckId,
		isNew = added.isNew,
		count = added.count,
		eggId = egg.id,
		eggName = egg.name,
		source = opts.source or "request",
		silent = opts.silent == true,
		paid = egg.costType == "robux",
	}
	HatchResult:FireClient(player, result)
	Profiles.PushStats(player)
	Profiles.PushCollection(player)
	return result
end

-- Open 3 or 10 eggs of the current map egg (or the Race Egg) in one go.
-- Paid Robux eggs are always opened one at a time.
function EggService.HatchBatch(player, eggId, count)
	local profile = Profiles.Get(player)
	if not profile or type(eggId) ~= "string" then
		return nil
	end
	count = math.floor(tonumber(count) or 0)
	local allowedCount = false
	for _, size in ipairs(GameConfig.EggBatchSizes) do
		if size == count then
			allowedCount = true
			break
		end
	end
	if not allowedCount then
		return nil
	end
	local egg = DuckCatalog.EggById[eggId]
	if not egg then
		return nil
	end
	if egg.costType == "robux" then
		notice(player, "Paid eggs open one at a time.", "warn")
		return nil
	end
	if player:GetAttribute("Racing") == true then
		notice(player, "Finish your race before you hatch eggs.", "warn")
		return nil
	end

	local now = os.clock()
	local last = lastHatchAt[player] or 0
	if now - last < 0.5 then
		notice(player, "Slow down a little.", "warn")
		return nil
	end
	lastHatchAt[player] = now

	local totalCost = egg.cost * count
	if egg.costType == "coins" then
		local map = GameConfig.Maps[profile.currentMap]
		if not map or map.eggId ~= egg.id then
			notice(player, "Travel to " .. tostring(egg.name) .. "'s map to hatch it.", "warn")
			return nil
		end
		if not Profiles.TrySpendCoins(player, totalCost) then
			notice(player, ("Not enough coins. %d eggs cost %s coins."):format(count, Util.comma(totalCost)), "warn")
			return nil
		end
	elseif egg.costType == "tokens" then
		if profile.raceTokens < totalCost then
			notice(player, ("Not enough race tokens. %d eggs cost %d tokens."):format(count, totalCost), "warn")
			return nil
		end
		profile.raceTokens -= totalCost
	else
		return nil
	end

	local statsBefore = Profiles.GetStats(player)
	local results = {}
	for _ = 1, count do
		local duck = DuckCatalog.roll(egg, rng)
		results[#results + 1] = addDuck(profile, duck, statsBefore, true)
	end
	Goals.addQuestProgress(profile, "hatches", count)

	HatchBatch:FireClient(player, {
		eggId = egg.id,
		eggName = egg.name,
		results = results,
		cost = totalCost,
		currency = egg.costType,
		count = count,
	})
	Profiles.PushStats(player)
	Profiles.PushCollection(player)
	return results
end

-- Used by the Robux product path and test purchases. Never charges coins or tokens.
function EggService.GrantPaidEgg(player, eggId, source)
	local egg = DuckCatalog.EggById[eggId]
	if not egg or egg.costType ~= "robux" then
		return nil
	end
	if source == "robux" and not Profiles.PaidEggsAllowed(player) then
		return nil
	end
	return EggService.Hatch(player, eggId, {
		source = source or "robux",
		free = true,
		skipRateLimit = true,
		silent = false,
	})
end

-- Roll one duck from a map's egg pool without charging. Used by Lucky Blocks.
-- The caller sends the HatchResult, pushes stats/collection and saves.
function EggService.GrantLuckyDuck(player, mapId)
	local profile = Profiles.Get(player)
	if not profile then
		return nil
	end
	local map = GameConfig.Maps[mapId]
	if not map then
		return nil
	end
	local egg = DuckCatalog.EggById[map.eggId]
	if not egg or egg.pool ~= "all" then
		return nil
	end
	local statsBefore = Profiles.GetStats(player)
	local duck = DuckCatalog.roll(egg, rng)
	local added = addDuck(profile, duck, statsBefore, false)
	added.eggName = "Lucky Block"
	return added
end

-- Grant one fixed pet from a redeemable game pass. No cost, no random roll and no
-- hatch stat. The client gets a HatchResult so the pet shows in the reveal window.
function EggService.GrantPassDuck(player, duckId, eggName)
	local profile = Profiles.Get(player)
	if not profile then
		return nil
	end
	local duck = DuckCatalog.ById[duckId]
	if not duck then
		return nil
	end
	local statsBefore = Profiles.GetStats(player)
	local added = addDuck(profile, duck, statsBefore, false)
	HatchResult:FireClient(player, {
		duckId = added.duckId,
		isNew = added.isNew,
		count = added.count,
		eggId = nil,
		eggName = eggName or "Game Pass",
		source = "pass",
		silent = false,
		paid = false,
	})
	return added
end

function EggService.OnPrompt(prompt, player)
	local eggId = prompt:GetAttribute("EggId")
	if type(eggId) == "string" then
		EggService.Hatch(player, eggId, { source = "prompt" })
	end
end

return EggService
