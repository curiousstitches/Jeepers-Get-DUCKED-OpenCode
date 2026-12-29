--!nocheck
-- tools/check_config.luau
-- Run with standalone Luau from the project root:
--   luau tools/check_config.luau
-- It checks catalog counts, IDs, prices, map links and egg odds sums.

local GameConfig = require("../src/shared/GameConfig")
local DuckCatalog = require("../src/shared/DuckCatalog")

local failures = {}
local checks = 0

local function check(condition, message)
	checks += 1
	if not condition then
		failures[#failures + 1] = message
		print("FAIL: " .. message)
	end
end

local function approx(a, b, epsilon)
	return math.abs(a - b) <= (epsilon or 1e-6)
end

local function sortedKeys(map)
	local keys = {}
	for key in pairs(map) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	return keys
end

-- Catalog ------------------------------------------------------------------
print("Catalog: " .. DuckCatalog.TotalCount .. " ducks")
check(DuckCatalog.TotalCount == 1020, "Catalog must have 1020 ducks, got " .. DuckCatalog.TotalCount)
local expectedCounts = { Common = 80, Uncommon = 160, Rare = 200, Epic = 220, Legendary = 160, Mythic = 140, Huge = 60 }
for _, rarityName in ipairs(GameConfig.RarityOrder) do
	local count = DuckCatalog.CountByRarity[rarityName]
	check(count == expectedCounts[rarityName], ("Rarity %s count is %d, expected %d"):format(rarityName, count, expectedCounts[rarityName] or -1))
end
local seenOrders = {}
for _, duck in ipairs(DuckCatalog.All) do
	check(duck.order >= 1 and duck.order <= DuckCatalog.TotalCount, "Bad order for " .. duck.id)
	check(seenOrders[duck.order] == nil, "Duplicate order for " .. duck.id)
	seenOrders[duck.order] = true
	check(DuckCatalog.ById[duck.id] == duck, "Lookup failed for " .. duck.id)
	check(duck.power > 0 and duck.coinBonus > 0 and duck.scale > 0, "Bad stats for " .. duck.id)
	check(duck.rarityColor ~= nil, "Missing rarity color for " .. duck.id)
end
check(DuckCatalog.ById[GameConfig.StarterDuckId] ~= nil, "Starter duck id is missing: " .. GameConfig.StarterDuckId)

-- Maps ---------------------------------------------------------------------
local lastOrder = 0
local mapCenters = {}
local lastUnlock = -1
for _, mapId in ipairs(GameConfig.MapOrder) do
	local map = GameConfig.Maps[mapId]
	check(map ~= nil, "MapOrder points to missing map: " .. tostring(mapId))
	if map then
		check(map.id == mapId, "Map id mismatch for " .. mapId)
		check(map.order > lastOrder, "Map order must increase for " .. mapId)
		lastOrder = map.order
		check(map.unlockCost >= lastUnlock, "Unlock cost must not drop at " .. mapId)
		lastUnlock = map.unlockCost
		local egg = DuckCatalog.EggById[map.eggId]
		check(egg ~= nil, "Map egg missing for " .. mapId)
		check(egg and egg.mapId == mapId, "Map egg mapId mismatch for " .. mapId)
		check(egg and egg.costType == "coins", "Map egg must cost coins: " .. mapId)
		check(map.raceFirstPrize > 0, "Race prize missing for " .. mapId)
		local b = map.breakable
		check(b.hp > 0 and b.minCoins > 0 and b.maxCoins >= b.minCoins and b.count > 0 and b.respawn > 0, "Bad breakable config for " .. mapId)
		local key = tostring(map.center.x) .. "," .. tostring(map.center.z)
		check(mapCenters[key] == nil, "Duplicate map center at " .. key)
		mapCenters[key] = true
	end
end
check(#GameConfig.MapOrder == 5, "Expected 5 maps")

-- Jeeps --------------------------------------------------------------------
local jeepIds = {}
for _, jeepId in ipairs(GameConfig.JeepOrder) do
	local jeep = GameConfig.Jeeps[jeepId]
	check(jeep ~= nil, "JeepOrder points to missing jeep: " .. tostring(jeepId))
	if jeep then
		check(jeepIds[jeep.id] == nil, "Duplicate jeep id " .. jeep.id)
		jeepIds[jeep.id] = true
		check(jeep.id == jeepId, "Jeep id mismatch " .. jeepId)
		check(jeep.speedBonus > 0 and jeep.coinBonus > 0, "Bad jeep bonuses " .. jeepId)
		if jeep.unlock == "pass" then
			check(GameConfig.Passes[jeep.passKey] ~= nil, "Jeep pass key missing: " .. tostring(jeep.passKey))
		elseif jeep.unlock == "coins" or jeep.unlock == "tokens" then
			check(jeep.cost > 0, "Jeep cost must be positive: " .. jeepId)
		end
	end
end
check(GameConfig.Jeeps.rust_bucket ~= nil, "Starter jeep rust_bucket is missing")

-- Upgrades and rebirth -----------------------------------------------------
for _, upgradeId in ipairs(GameConfig.UpgradeOrder) do
	local up = GameConfig.Upgrades[upgradeId]
	check(up ~= nil, "Missing upgrade " .. tostring(upgradeId))
	if up then
		check(up.maxLevel > 0 and up.perLevel > 0 and up.baseCost > 0 and up.growth > 1, "Bad upgrade config " .. upgradeId)
	end
end
check(GameConfig.Rebirth.baseCost > 0 and GameConfig.Rebirth.costGrowth > 1 and GameConfig.Rebirth.coinBonusPerLevel > 0, "Bad rebirth config")

-- Milestones ---------------------------------------------------------------
local lastCount = 0
for _, milestone in ipairs(GameConfig.IndexMilestones) do
	check(milestone.count > lastCount, "Index milestones must increase")
	check(milestone.coins > 0, "Index milestone coins must be positive")
	lastCount = milestone.count
end
check(lastCount == DuckCatalog.TotalCount, "Last index milestone must equal catalog size")

-- Eggs ---------------------------------------------------------------------
local paidEggsWithProduct = {}
local function sum(values)
	local total = 0
	for _, value in ipairs(values) do
		total += value
	end
	return total
end

for _, egg in ipairs(DuckCatalog.Eggs) do
	if egg.pool == "all" then
		local weights = egg.weights
		check(weights ~= nil, "Missing weights for " .. egg.id)
		local total = 0
		for _, rarityName in ipairs(GameConfig.RarityOrder) do
			local w = weights[rarityName]
			check(type(w) == "number" and w > 0, ("Egg %s needs positive weight for %s"):format(egg.id, rarityName))
			total += w or 0
		end
		check(approx(total, 1000, 1e-9), ("Egg %s weights sum to %s, expected 1000"):format(egg.id, tostring(total)))
		local odds = DuckCatalog.rarityOdds(egg)
		check(#odds == #GameConfig.RarityOrder, "Egg " .. egg.id .. " rarity odds list is incomplete")
		check(approx(sum((function()
			local list = {}
			for _, row in ipairs(odds) do
				list[#list + 1] = row.percent
			end
			return list
		end)()), 100, 1e-6), "Egg " .. egg.id .. " rarity odds must sum to 100")
		if egg.costType == "coins" or egg.costType == "tokens" then
			check(egg.cost > 0, "Egg " .. egg.id .. " needs a positive cost")
		end
	elseif egg.pool == "curated" then
		check(egg.costType == "robux", "Curated egg must cost Robux: " .. egg.id)
		check(egg.price > 0, "Paid egg needs a price: " .. egg.id)
		check(type(egg.outcomes) == "table" and #egg.outcomes > 0, "Paid egg needs outcomes: " .. egg.id)
		local total = 0
		local seen = {}
		for _, outcome in ipairs(egg.outcomes) do
			check(DuckCatalog.ById[outcome.duckId] ~= nil, "Paid egg outcome missing duck: " .. tostring(outcome.duckId))
			check(outcome.percent > 0, "Paid egg outcome percent must be positive: " .. egg.id)
			check(seen[outcome.duckId] == nil, "Duplicate paid egg outcome " .. tostring(outcome.duckId))
			seen[outcome.duckId] = true
			total += outcome.percent
		end
		check(approx(total, 100, 1e-9), ("Paid egg %s odds sum to %s, expected 100"):format(egg.id, tostring(total)))
		local product = GameConfig.Products[egg.productKey]
		check(product ~= nil, "Paid egg product missing: " .. tostring(egg.productKey))
		check(product and product.kind == "paidEgg" and product.eggId == egg.id, "Product/egg link mismatch for " .. egg.id)
		check(product and product.price == egg.price, "Product/egg price mismatch for " .. egg.id)
		paidEggsWithProduct[egg.id] = true
	end
end
for productKey, product in pairs(GameConfig.Products) do
	check(GameConfig.ProductOrder[#GameConfig.ProductOrder] ~= nil, "Product order missing")
	if product.kind == "coins" then
		check(product.amount > 0 and product.price > 0, "Bad coin product " .. productKey)
	elseif product.kind == "paidEgg" then
		check(paidEggsWithProduct[product.eggId] == true, "Paid egg product points to a non-paid egg: " .. productKey)
		check(product.fallbackCoins > 0, "Paid egg product needs fallback coins: " .. productKey)
	end
end
for _, productKey in ipairs(GameConfig.ProductOrder) do
	check(GameConfig.Products[productKey] ~= nil, "ProductOrder points to missing product: " .. tostring(productKey))
end

-- Passes -------------------------------------------------------------------
local Perks = GameConfig.PassPerks
check(type(Perks) == "table", "PassPerks table is missing")
Perks = Perks or {}
for _, key in ipairs({ "vipCoinMult", "doubleCoinsMult", "speedBonus", "backpackSlots", "critChanceBonus", "comboWindowBonus", "comboMaxBonus", "luckyBlockDuckChanceBonus", "luckyBlockCoinMultBonus", "upgradeDiscount", "maxUpgradeDiscount", "raceSpeedBonus", "tokenMult", "goalCoinMult", "goldenDuckCoinMult" }) do
	check(type(Perks[key]) == "number", "PassPerks needs a number: " .. key)
end
check((Perks.vipCoinMult or 0) > 1, "VIP coin multiplier must be above 1")
check((Perks.doubleCoinsMult or 0) > 1, "Double Coins multiplier must be above 1")
check((Perks.speedBonus or 0) > 0 and (Perks.speedBonus or 0) < 1, "Bad speed pass bonus")
check((Perks.backpackSlots or 0) >= 1 and (Perks.backpackSlots or 0) == math.floor(Perks.backpackSlots or 0), "Bad backpack slot bonus")
check((Perks.critChanceBonus or 0) > 0 and (Perks.critChanceBonus or 0) < 1, "Bad crit pass bonus")
check((Perks.critChanceBonus or 0) + GameConfig.Breakables.critChance <= 1, "Crit pass can push crit chance past 100%")
check((Perks.comboWindowBonus or 0) > 0 and (Perks.comboMaxBonus or 0) >= 1, "Bad combo pass bonus")
check((Perks.luckyBlockDuckChanceBonus or 0) > 0 and (Perks.luckyBlockDuckChanceBonus or 0) < 1, "Bad Lucky Block duck bonus")
check((Perks.luckyBlockCoinMultBonus or 0) >= 0, "Bad Lucky Block coin bonus")
check((Perks.upgradeDiscount or 0) > 0 and (Perks.upgradeDiscount or 0) <= 0.5, "Bad upgrade pass discount")
check((Perks.maxUpgradeDiscount or 0) >= (Perks.upgradeDiscount or 0) and (Perks.maxUpgradeDiscount or 0) <= 0.9, "Bad max upgrade discount")
check((Perks.maxUpgradeDiscount or 0) >= (GameConfig.RebirthTiers[#GameConfig.RebirthTiers].upgradeDiscount or 0), "Max upgrade discount must cover the top rebirth tier")
check((Perks.raceSpeedBonus or 0) > 0 and (Perks.raceSpeedBonus or 0) < 1, "Bad race speed pass bonus")
check((Perks.tokenMult or 0) > 1, "Bad token pass multiplier")
check((Perks.goalCoinMult or 0) > 1, "Bad goal coin pass multiplier")
check((Perks.goldenDuckCoinMult or 0) > 1, "Bad Golden Duck pass multiplier")

local requiredPerkPasses = { "vip", "double_coins", "auto_hatch", "golden_jeep", "speed", "big_backpack", "crit_luck", "combo_master", "lucky_block", "upgrade_saver", "race_pro", "token_magnet", "quest_bonus", "golden_touch" }
for _, passKey in ipairs(requiredPerkPasses) do
	check(GameConfig.Passes[passKey] ~= nil, "Perk pass missing: " .. passKey)
	check(GameConfig.Passes[passKey] == nil or GameConfig.Passes[passKey].redeem ~= true, "Perk pass must not be a redeem pass: " .. passKey)
end

local passNames = {}
local passKeySet = {}
local redeemCount = 0
for _, passKey in ipairs(GameConfig.PassOrder) do
	check(passKeySet[passKey] == nil, "Duplicate pass in PassOrder: " .. tostring(passKey))
	passKeySet[passKey] = true
	local pass = GameConfig.Passes[passKey]
	check(pass ~= nil, "PassOrder points to missing pass: " .. tostring(passKey))
	if pass then
		check(pass.key == passKey, "Pass key mismatch: " .. tostring(passKey))
		check(type(pass.name) == "string" and pass.name ~= "", "Pass needs a name: " .. passKey)
		check(passNames[pass.name] == nil, "Duplicate pass name: " .. tostring(pass.name))
		passNames[pass.name] = true
		check(type(pass.blurb) == "string" and #pass.blurb > 0, "Pass needs a blurb: " .. passKey)
		check(pass.price > 0, "Pass price must be positive: " .. passKey)
		check(pass.id == 0 or pass.id > 0, "Pass id must be 0 or positive: " .. passKey)
		if pass.redeem == true then
			redeemCount += 1
			check(type(pass.reward) == "table", "Redeem pass needs a reward: " .. passKey)
			local reward = pass.reward
			if type(reward) == "table" then
				local coins = reward.coins or 0
				local tokens = reward.tokens or 0
				check(coins >= 0 and tokens >= 0, "Negative redeem reward: " .. passKey)
				local duckList = reward.ducks or {}
				check(type(duckList) == "table", "Redeem ducks must be a list: " .. passKey)
				check((#duckList >= 1) or coins > 0 or tokens > 0, "Redeem pass gives nothing: " .. passKey)
				for _, duckId in ipairs(duckList) do
					check(type(duckId) == "string" and DuckCatalog.ById[duckId] ~= nil, "Redeem pet is not in the catalog: " .. tostring(duckId))
				end
				check(reward.eggName == nil or (type(reward.eggName) == "string" and #reward.eggName > 0), "Bad redeem eggName: " .. passKey)
			end
		else
			check(pass.reward == nil, "Perk pass must not have a reward: " .. passKey)
		end
	end
end
for passKey in pairs(GameConfig.Passes) do
	check(passKeySet[passKey] == true, "Pass is missing from PassOrder: " .. tostring(passKey))
end
check(#GameConfig.PassOrder == 20, "Expected 20 game passes")
check(redeemCount >= 4, "Expected at least 4 redeem passes")
check(redeemCount < #GameConfig.PassOrder, "Need at least one permanent perk pass")
check(#GameConfig.ProductOrder == 7, "Expected 7 developer products")

-- Rebirth tiers ------------------------------------------------------------
local RebirthTiers = GameConfig.RebirthTiers
check(type(RebirthTiers) == "table" and #RebirthTiers >= 4, "Need at least 4 rebirth tiers")
local lastMinRebirths = -1
local tierNames = {}
local lastTierCoinBonus = -1
for index, tier in ipairs(RebirthTiers) do
	check(tier.name ~= nil and tier.name ~= "", "Rebirth tier needs a name")
	check(tierNames[tier.name] == nil, "Duplicate rebirth tier name: " .. tostring(tier.name))
	tierNames[tier.name] = true
	local minR = tier.minRebirths or -1
	if index == 1 then
		check(minR == 0, "First rebirth tier must start at 0 rebirths")
	else
		check(minR > lastMinRebirths, "Rebirth tiers must have increasing minRebirths")
	end
	lastMinRebirths = minR
	check((tier.coinBonus or 0) >= 0 and (tier.hitBonus or 0) >= 0 and (tier.critBonus or 0) >= 0, "Negative tier bonus at " .. tier.name)
	check((tier.speedBonus or 0) >= 0 and (tier.tokenBonus or 0) >= 0 and (tier.luckyBonus or 0) >= 0, "Negative tier bonus at " .. tier.name)
	check((tier.upgradeDiscount or 0) >= 0 and (tier.upgradeDiscount or 0) <= 0.9, "Bad upgrade discount at " .. tier.name)
	check((tier.goldenBonus or 1) >= 1, "Golden bonus must be at least 1 at " .. tier.name)
	check((tier.coinBonus or 0) >= lastTierCoinBonus, "Tier coin bonus should not drop at " .. tier.name)
	lastTierCoinBonus = tier.coinBonus or 0
	local starts = tier.startUpgrades or {}
	for _, upgradeId in ipairs(GameConfig.UpgradeOrder) do
		local level = starts[upgradeId] or 0
		check(level >= 0 and level <= GameConfig.Upgrades[upgradeId].maxLevel, "Start upgrade out of range at " .. tier.name)
	end
end
check(lastMinRebirths == GameConfig.Rebirth.maxLevel, "Last rebirth tier minRebirths must equal Rebirth.maxLevel")
check(GameConfig.RebirthTiers[#GameConfig.RebirthTiers].minRebirths == 25, "Expected top rebirth tier at 25")

-- Breakable kinds and mixes --------------------------------------------------
local Breakables = GameConfig.Breakables
check(Breakables.critChance > 0 and Breakables.critChance < 1, "Bad crit chance")
check(Breakables.critPower > 1, "Crit power should be above 1")
check(Breakables.comboWindow > 0 and Breakables.comboStep > 0 and Breakables.comboMax >= 2, "Bad combo config")
check(Breakables.luckyBlockDuckChance > 0 and Breakables.luckyBlockDuckChance < 1, "Bad lucky block duck chance")
check(Breakables.luckyBlockCoinMult >= 1, "Bad lucky block coin multiplier")
for kindId, kind in pairs(GameConfig.BreakableKinds) do
	check(kind.id == kindId, "Breakable kind id mismatch: " .. tostring(kindId))
	check(kind.hpMult > 0 and kind.coinMult > 0, "Bad breakable kind multipliers: " .. tostring(kindId))
end
check(GameConfig.BreakableKinds.normal ~= nil and GameConfig.BreakableKinds.strong ~= nil and GameConfig.BreakableKinds.lucky ~= nil, "Missing breakable kinds")
for mapId, map in pairs(GameConfig.Maps) do
	local mix = (mapId == "cosmic_pond") and GameConfig.BreakableMixes.cosmic or GameConfig.BreakableMixes.default
	check(type(mix) == "table" and #mix == map.breakable.count, "Breakable mix size must equal map count for " .. mapId)
	for _, kindId in ipairs(mix) do
		check(GameConfig.BreakableKinds[kindId] ~= nil, "Mix uses unknown breakable kind: " .. tostring(kindId))
	end
end

-- Race types ----------------------------------------------------------------
check(GameConfig.RaceLeaderboardSize >= 3 and GameConfig.RaceLeaderboardSize <= 20, "Bad race leaderboard size")
local raceTypeNames = {}
for _, typeId in ipairs(GameConfig.RaceTypeOrder) do
	local raceType = GameConfig.RaceTypes[typeId]
	check(raceType ~= nil, "RaceTypeOrder points to missing type: " .. tostring(typeId))
	if raceType then
		check(raceType.id == typeId, "Race type id mismatch: " .. typeId)
		check(type(raceType.name) == "string" and raceType.name ~= "", "Race type needs a name: " .. typeId)
		check(raceTypeNames[raceType.name] == nil, "Duplicate race type name: " .. raceType.name)
		raceTypeNames[raceType.name] = true
		check(raceType.distance > 0 and raceType.prizeMult > 0 and raceType.durationLimit > 0, "Bad race type tuning: " .. typeId)
		check(type(raceType.tokensByPlace) == "table" and #raceType.tokensByPlace == 4, "Race type needs 4 token rewards: " .. typeId)
		for place = 1, 4 do
			check((raceType.tokensByPlace[place] or 0) >= 0, "Negative race tokens for " .. typeId)
		end
		check(type(raceType.requiresJeep) == "boolean", "requiresJeep must be boolean: " .. typeId)
		check(raceType.boostAmount > 0 and raceType.boostAmount <= 2, "Bad boost amount: " .. typeId)
		for _, mapId in ipairs(GameConfig.MapOrder) do
			check(GameConfig.Maps[mapId].botSpeed + (raceType.botSpeedAdd or 0) > 0.3, "Bots would be too slow for " .. typeId .. " on " .. mapId)
		end
	end
end
check(#GameConfig.RaceTypeOrder == 4, "Expected 4 race types")
check(GameConfig.RaceTypes.classic ~= nil and GameConfig.RaceTypes.classic.prizeMult == 1, "Classic race type must exist with prizeMult 1")
check(GameConfig.RaceTypes.sprint ~= nil and GameConfig.RaceTypes.rally ~= nil and GameConfig.RaceTypes.jeep_only ~= nil, "Missing a required race type")
check(GameConfig.RaceTypes.sprint.distance < GameConfig.RaceTypes.classic.distance, "Sprint must be shorter than classic")
check(GameConfig.RaceTypes.rally.distance > GameConfig.RaceTypes.classic.distance, "Rally must be longer than classic")
check(GameConfig.RaceTypes.jeep_only.requiresJeep == true, "Jeep-only race must require a jeep")

-- World events --------------------------------------------------------------
local Events = GameConfig.Events
check(Events.firstDelay >= 0 and Events.gap >= 0, "Bad event timer")
check(type(Events.order) == "table" and #Events.order >= 3, "Need at least 3 world events")
local seenEvents = {}
for _, eventId in ipairs(Events.order) do
	check(seenEvents[eventId] == nil, "Duplicate event in order: " .. tostring(eventId))
	seenEvents[eventId] = true
	local def = Events.types[eventId]
	check(def ~= nil, "Event order points to missing type: " .. tostring(eventId))
	if def then
		check(def.id == eventId, "Event id mismatch: " .. tostring(eventId))
		check(def.name ~= nil and def.name ~= "" and def.short ~= nil and def.chat ~= nil, "Event needs name, short text and chat text: " .. tostring(eventId))
		check(def.duration > 0, "Event duration must be positive: " .. tostring(eventId))
		check(def.color ~= nil, "Event needs a color: " .. tostring(eventId))
		if def.coinMult then
			check(def.coinMult > 1, "Coin rush multiplier must be above 1")
		end
		if def.racePrizeMult then
			check(def.racePrizeMult > 1, "Race rush multiplier must be above 1")
		end
	end
end
check(Events.types.golden_duck ~= nil and Events.types.coin_rush ~= nil and Events.types.jeep_rush ~= nil, "Missing a required world event")
check(Events.types.coin_rush.coinMult == 2, "Coin Rush should double coins")
check(Events.types.jeep_rush.racePrizeMult and Events.types.jeep_rush.racePrizeMult > 1, "Jeep Rush should boost race prizes")
check(GameConfig.EggBatchSizes[1] == 3 and GameConfig.EggBatchSizes[2] == 10, "Egg batch sizes should be 3 and 10")
check(Events.goldenDuck.offset.x ~= nil and Events.goldenDuck.offset.z ~= nil, "Golden duck offset missing")
for _, mapId in ipairs(GameConfig.MapOrder) do
	check((Events.goldenDuck.hpByMap[mapId] or 0) > 0, "Golden duck HP missing for " .. mapId)
	check((Events.goldenDuck.coinsByMap[mapId] or 0) > 0, "Golden duck coins missing for " .. mapId)
end

-- Daily rewards, quests, achievements ---------------------------------------
check(#GameConfig.DailyRewards.days == 7, "Daily rewards need 7 days")
for index, day in ipairs(GameConfig.DailyRewards.days) do
	check(day.coins > 0 and day.tokens >= 0, "Bad daily reward day " .. index)
end
check(GameConfig.DailyRewards.days[7].coins > GameConfig.DailyRewards.days[1].coins, "Day 7 daily reward should beat day 1")
local questIds = {}
local questStats = {}
local distinctQuestStats = 0
for _, quest in ipairs(GameConfig.QuestPool) do
	check(quest.id ~= nil and quest.id ~= "", "Quest needs an id")
	check(questIds[quest.id] == nil, "Duplicate quest id: " .. tostring(quest.id))
	questIds[quest.id] = true
	check(quest.target > 0 and quest.coins > 0 and quest.tokens >= 0, "Bad quest rewards or target: " .. tostring(quest.id))
	check(string.find(quest.text, "%%d") ~= nil, "Quest text needs %d: " .. tostring(quest.id))
	if not questStats[quest.stat] then
		questStats[quest.stat] = true
		distinctQuestStats += 1
	end
end
check(GameConfig.QuestDailyCount == 3, "Daily quest count should be 3")
check(distinctQuestStats >= GameConfig.QuestDailyCount, "Quest pool needs at least 3 different stats")
local achievementIds = {}
for _, achievement in ipairs(GameConfig.Achievements) do
	check(achievement.id ~= nil and achievementIds[achievement.id] == nil, "Duplicate or missing achievement id: " .. tostring(achievement.id))
	achievementIds[achievement.id] = true
	check(achievement.name ~= nil and achievement.desc ~= nil, "Achievement needs name and desc: " .. tostring(achievement.id))
	check(achievement.target > 0 and achievement.coins > 0 and achievement.tokens >= 0, "Bad achievement target or reward: " .. tostring(achievement.id))
	local validStats = { ducksHatched = true, breakablesBroken = true, maxCombo = true, crits = true, luckyBroken = true, goldenDucks = true, racesRun = true, raceWins = true, indexCount = true, rebirths = true }
	check(validStats[achievement.stat] == true, "Achievement uses unknown stat: " .. tostring(achievement.stat))
end
check(#GameConfig.Achievements >= 10, "Need at least 10 achievements")

-- Settings ------------------------------------------------------------------
local DefaultSettings = GameConfig.DefaultSettings
check(type(DefaultSettings) == "table", "DefaultSettings missing")
for _, key in ipairs({ "musicVolume", "soundVolume", "cameraMode", "cameraShake", "boostMode", "reducedEffects" }) do
	check(DefaultSettings[key] ~= nil, "DefaultSettings missing key: " .. key)
end
check(DefaultSettings.musicVolume >= 0 and DefaultSettings.musicVolume <= 1, "Bad default music volume")
check(DefaultSettings.soundVolume >= 0 and DefaultSettings.soundVolume <= 1, "Bad default sound volume")
check(GameConfig.CameraModes[DefaultSettings.cameraMode] ~= nil, "Default camera mode missing")
check(DefaultSettings.boostMode == "Tap" or DefaultSettings.boostMode == "Hold", "Bad default boost mode")
for modeName, mode in pairs(GameConfig.CameraModes) do
	check(mode.name == modeName, "Camera mode name mismatch: " .. tostring(modeName))
	check(mode.fov >= 40 and mode.fov <= 110, "Bad camera FOV for " .. tostring(modeName))
end
check(GameConfig.CameraModes.Close ~= nil and GameConfig.CameraModes.Normal ~= nil and GameConfig.CameraModes.Wide ~= nil, "Camera modes Close, Normal and Wide are required")

-- Formulas and goals smoke test ---------------------------------------------
local Formulas = require("../src/shared/Formulas")
local Goals = require("../src/shared/Goals")
local firstRebirthCost = Formulas.rebirthCost(0)
check(firstRebirthCost == GameConfig.Rebirth.baseCost, "First rebirth should cost baseCost")
check(Formulas.canRebirth(GameConfig.Rebirth.maxLevel - 1) == true and Formulas.canRebirth(GameConfig.Rebirth.maxLevel) == false, "canRebirth wrong at max level")
for rebirths = 1, GameConfig.Rebirth.maxLevel do
	check(Formulas.rebirthCost(rebirths) > Formulas.rebirthCost(rebirths - 1), "Rebirth cost must always increase")
end
local tier0 = Formulas.rebirthTier(0)
local tier1 = Formulas.rebirthTier(1)
local tierTop = Formulas.rebirthTier(GameConfig.Rebirth.maxLevel)
check(tier0.minRebirths == 0 and tier1.minRebirths == 1, "Formulas.rebirthTier picked the wrong tier")
check(tierTop.minRebirths == GameConfig.Rebirth.maxLevel, "Top tier lookup failed at max level")
check(Formulas.rebirthCoinBonus(3) > Formulas.rebirthBonus(3), "Tier coin bonus must add to the per-rebirth bonus")
local plainCost = Formulas.upgradeCost("power", 4, 0)
local offCost = Formulas.upgradeCost("power", 4, 0.10)
check(offCost < plainCost, "Upgrade discount must lower the cost")
check(offCost == math.floor(plainCost * 0.9) or math.abs(offCost - plainCost * 0.9) <= 1, "Upgrade discount is not 10%")

local function testProfile()
	return {
		version = GameConfig.ProfileVersion,
		coins = 0, rebirths = 0, raceTokens = 0, wins = 0,
		inventory = {}, index = {}, equipped = {},
		stats = { breakablesBroken = 0, ducksHatched = 0, racesRun = 0, crits = 0, luckyBroken = 0, goldenDucks = 0, maxCombo = 0, coinsEarned = 0 },
		daily = { lastClaim = "", streak = 0 },
		quests = { day = "", list = {}, claimed = {} },
		achievements = { claimed = {} },
	}
end
local dayOne = 1798500000 - (1798500000 % 86400) -- fixed UTC midnight for repeatable tests
local prof = testProfile()
local daily = Goals.dailyStatus(prof, dayOne)
check(daily.canClaim == true and daily.dayIndex == 1 and daily.nextStreak == 1, "First daily reward should be day 1")
local claimed = Goals.claimDaily(prof, dayOne)
check(claimed ~= nil and claimed.dayIndex == 1 and claimed.streak == 1, "Daily claim failed")
check(Goals.claimDaily(prof, dayOne) == nil, "Daily must not claim twice in one day")
check(Goals.dailyStatus(prof, dayOne + 3600).canClaim == false, "Daily should stay claimed the same UTC day")
local nextDay = Goals.dailyStatus(prof, dayOne + 86400)
check(nextDay.canClaim == true and nextDay.nextStreak == 2 and nextDay.dayIndex == 2, "Daily streak should go to day 2")
check(Goals.dailyStatus(prof, dayOne + 2 * 86400 + 60).nextStreak == 1, "A missed day must reset the streak")
prof.daily.streak = 7
prof.daily.lastClaim = Goals.yesterdayKey(dayOne)
check(Goals.dailyStatus(prof, dayOne).dayIndex == 1, "Daily rewards should cycle after day 7")

local q1 = Goals.ensureQuests(prof, 12345, dayOne)
local q2 = Goals.ensureQuests(prof, 12345, dayOne)
local stateA = Goals.questState(prof, 12345, dayOne)
local stateB = Goals.questState(prof, 12345, dayOne)
check(#stateA == GameConfig.QuestDailyCount, "Daily quest count mismatch")
check(q1 == q2 and stateA[1].id == stateB[1].id, "Daily quests must be stable within a day")
local statSet = {}
for _, quest in ipairs(stateA) do
	check(statSet[quest.stat] == nil, "Daily quests should use different stats")
	statSet[quest.stat] = true
end
local otherProfile = testProfile()
local otherState = Goals.questState(otherProfile, 54321, dayOne)
check(otherState[1].id ~= nil, "Quests must build for another user too")
local firstQuest = stateA[1]
local progressStat = firstQuest.stat
if progressStat == "maxCombo" then
	Goals.addQuestProgress(prof, progressStat, firstQuest.target, "max")
else
	Goals.addQuestProgress(prof, progressStat, firstQuest.target)
end
local afterProgress = Goals.questState(prof, 12345, dayOne)
check(afterProgress[1].progress == firstQuest.target and afterProgress[1].complete == true, "Quest progress did not complete the quest")
local questReward = Goals.claimQuest(prof, firstQuest.id, 12345, dayOne)
check(questReward ~= nil and questReward.quest.id == firstQuest.id, "Quest claim failed")
check(Goals.claimQuest(prof, firstQuest.id, 12345, dayOne) == nil, "Quest must not be claimed twice")
local nextDayState = Goals.questState(prof, 12345, dayOne + 86400)
check(nextDayState[1].progress == 0 and nextDayState[1].claimed == false, "Quests must reset on the next UTC day")

prof.stats.ducksHatched = 1
local ach = Goals.achievementState(prof)
local firstAch = nil
for _, entry in ipairs(ach) do
	if entry.id == "first_hatch" then
		firstAch = entry
	end
end
check(firstAch ~= nil and firstAch.unlocked == true and firstAch.claimed == false, "Achievement should unlock at its target")
local achDef = Goals.claimAchievement(prof, "first_hatch")
check(achDef ~= nil and achDef.id == "first_hatch", "Achievement claim failed")
check(Goals.claimAchievement(prof, "first_hatch") == nil, "Achievement must not be claimed twice")
check(Goals.claimAchievement(prof, "golden_1") == nil, "Locked achievement must not be claimable")

-- Roll smoke test ----------------------------------------------------------
local seed = 987654321
local function nextNumber(minimum, maximum)
	seed = (seed * 1103515245 + 12345) % 2147483648
	return minimum + (seed / 2147483648) * (maximum - minimum)
end
local rng = {
	NextNumber = function(self, a, b)
		return nextNumber(a or 0, b or 1)
	end,
	NextInteger = function(self, a, b)
		return math.floor(nextNumber(a, b + 1 - 1e-9))
	end,
}
for _, egg in ipairs(DuckCatalog.Eggs) do
	local hits = {}
	for _ = 1, 1000 do
		local duck = DuckCatalog.roll(egg, rng)
		check(duck ~= nil and DuckCatalog.ById[duck.id] == duck, "Roll failed for " .. egg.id)
		hits[duck.id] = true
	end
	if egg.pool == "curated" then
		local allowed = {}
		for _, outcome in ipairs(egg.outcomes) do
			allowed[outcome.duckId] = true
		end
		for duckId in pairs(hits) do
			check(allowed[duckId] == true, "Curated egg rolled an unlisted duck: " .. duckId)
		end
	end
end

print(("Checks run: %d"):format(checks))
if #failures > 0 then
	print(("FAILED: %d problem(s)"):format(#failures))
	error("Config check failed", 0)
else
	print("PASS: config and catalog are consistent")
end
