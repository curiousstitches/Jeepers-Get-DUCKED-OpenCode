--!nocheck
-- src/server/Stats.lua
-- Turns a saved profile + owned passes into the numbers the game uses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DuckCatalog = require(Shared.DuckCatalog)
local Formulas = require(Shared.Formulas)

local Stats = {}

function Stats.isJeepUnlocked(profile, passes, jeepId)
	local jeep = GameConfig.Jeeps[jeepId]
	if not jeep then
		return false
	end
	if jeep.unlock == "starter" then
		return true
	end
	if jeep.unlock == "pass" then
		return passes ~= nil and passes[jeep.passKey] == true
	end
	return profile.ownedJeeps ~= nil and profile.ownedJeeps[jeepId] == true
end

function Stats.compute(profile, passes)
	passes = passes or {}
	local perks = GameConfig.PassPerks

	local petSlots = GameConfig.BasePetSlots
	if passes.vip then
		petSlots += GameConfig.VipPetSlots
	end
	if passes.big_backpack then
		petSlots += perks.backpackSlots
	end

	-- Pick the first valid equips up to the slot limit. Never count more copies
	-- than the player owns.
	local effectiveEquipped = {}
	local usedCopies = {}
	local petPower = 0
	local petCoinBonus = 0
	for _, duckId in ipairs(profile.equipped or {}) do
		if #effectiveEquipped >= petSlots then
			break
		end
		local def = DuckCatalog.ById[duckId]
		local owned = (profile.inventory and profile.inventory[duckId]) or 0
		local alreadyUsed = usedCopies[duckId] or 0
		if def and alreadyUsed < owned then
			usedCopies[duckId] = alreadyUsed + 1
			effectiveEquipped[#effectiveEquipped + 1] = duckId
			petPower += def.power
			petCoinBonus += def.coinBonus
		end
	end

	local upgrades = profile.upgrades or {}
	local upPower = (upgrades.power or 0) * GameConfig.Upgrades.power.perLevel
	local upCoin = (upgrades.coin or 0) * GameConfig.Upgrades.coin.perLevel
	local upSpeed = (upgrades.speed or 0) * GameConfig.Upgrades.speed.perLevel

	local jeepDef = nil
	if profile.equippedJeep and Stats.isJeepUnlocked(profile, passes, profile.equippedJeep) then
		jeepDef = GameConfig.Jeeps[profile.equippedJeep]
	end
	local jeepSpeed = jeepDef and jeepDef.speedBonus or 0
	local jeepCoin = jeepDef and jeepDef.coinBonus or 0

	local rebirths = profile.rebirths or 0
	local tier, tierIndex = Formulas.rebirthTier(rebirths)
	local rebirthBonus = Formulas.rebirthBonus(rebirths) + (tier.coinBonus or 0)
	local tierHit = tier.hitBonus or 0
	local tierCrit = tier.critBonus or 0
	local tierSpeed = tier.speedBonus or 0
	local speedPass = passes.speed and perks.speedBonus or 0
	local speedMult = 1 + upSpeed + jeepSpeed + speedPass + tierSpeed

	local coinBonusAdded = upCoin + petCoinBonus + jeepCoin + rebirthBonus
	local coinMult = 1 + coinBonusAdded
	if passes.double_coins then
		coinMult *= perks.doubleCoinsMult
	end
	if passes.vip then
		coinMult *= perks.vipCoinMult
	end

	local hitMult = 1 + tierHit
	local hitPower = (GameConfig.BaseBreakPower + upPower + petPower) * hitMult
	local walkSpeed = math.clamp(GameConfig.BaseWalkSpeed * speedMult, 12, GameConfig.MaxWalkSpeed)
	local critBonus = passes.crit_luck and perks.critChanceBonus or 0
	local critChance = math.clamp(GameConfig.Breakables.critChance + tierCrit + critBonus, 0, 1)
	local luckyBonus = passes.lucky_block and perks.luckyBlockDuckChanceBonus or 0
	local luckyDuckChance = math.clamp(GameConfig.Breakables.luckyBlockDuckChance + (tier.luckyBonus or 0) + luckyBonus, 0, 0.9)
	local luckyBlockCoinMult = GameConfig.Breakables.luckyBlockCoinMult + (passes.lucky_block and perks.luckyBlockCoinMultBonus or 0)
	local upgradeDiscount = math.min(perks.maxUpgradeDiscount, (tier.upgradeDiscount or 0) + (passes.upgrade_saver and perks.upgradeDiscount or 0))
	local goldenBonus = (tier.goldenBonus or 1) * (passes.golden_touch and perks.goldenDuckCoinMult or 1)
	local comboWindow = GameConfig.Breakables.comboWindow + (passes.combo_master and perks.comboWindowBonus or 0)
	local comboMax = GameConfig.Breakables.comboMax + (passes.combo_master and perks.comboMaxBonus or 0)

	return {
		petSlots = petSlots,
		equipped = effectiveEquipped,
		equippedJeep = jeepDef and jeepDef.id or nil,
		hitPower = hitPower,
		hitMult = hitMult,
		petPower = petPower,
		petCoinBonus = petCoinBonus,
		jeepSpeedBonus = jeepSpeed,
		jeepCoinBonus = jeepCoin,
		upgradeCoinBonus = upCoin,
		upgradeSpeedBonus = upSpeed,
		rebirthCoinBonus = rebirthBonus,
		coinBonusAdded = coinBonusAdded,
		coinMult = coinMult,
		speedMult = speedMult,
		walkSpeed = walkSpeed,
		critChance = critChance,
		critMult = GameConfig.Breakables.critPower,
		luckyDuckChance = luckyDuckChance,
		luckyBlockCoinMult = luckyBlockCoinMult,
		upgradeDiscount = upgradeDiscount,
		raceTokenBonus = tier.tokenBonus or 0,
		goldenBonus = goldenBonus,
		rebirthTierName = tier.name,
		rebirthTierIndex = tierIndex,
		comboWindow = comboWindow,
		comboStep = GameConfig.Breakables.comboStep,
		comboMax = comboMax,
		raceSpeedBonus = passes.race_pro and perks.raceSpeedBonus or 0,
		tokenMult = passes.token_magnet and perks.tokenMult or 1,
		goalCoinMult = passes.quest_bonus and perks.goalCoinMult or 1,
		autoHatch = profile.autoHatch == true and passes.auto_hatch == true,
	}
end

-- Coins from breakables, races and index rewards use this. Coin packs do not.
function Stats.coinGain(baseAmount, stats)
	return math.max(1, math.floor(baseAmount * (stats.coinMult or 1)))
end

return Stats
