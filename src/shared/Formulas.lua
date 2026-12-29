--!nocheck
-- src/shared/Formulas.lua
-- Pure cost and gain formulas shared by server, client and config checks.

local GameConfig
if script then
	GameConfig = require(script.Parent.GameConfig)
else
	GameConfig = require("./GameConfig")
end

local Formulas = {}

-- Cost to buy the next level of a coin upgrade. discount is a fraction (0.10 = 10% off).
function Formulas.upgradeCost(upgradeId, currentLevel, discount)
	local def = GameConfig.Upgrades[upgradeId]
	if not def then
		return math.huge
	end
	local level = math.clamp(tonumber(currentLevel) or 0, 0, def.maxLevel)
	local off = math.clamp(tonumber(discount) or 0, 0, 0.9)
	return math.floor(def.baseCost * (def.growth ^ level) * (1 - off))
end

-- Cost in coins to rebirth from the current rebirth count.
function Formulas.rebirthCost(rebirths)
	local level = math.clamp(math.floor(tonumber(rebirths) or 0), 0, GameConfig.Rebirth.maxLevel)
	return math.floor(GameConfig.Rebirth.baseCost * (GameConfig.Rebirth.costGrowth ^ level))
end

function Formulas.canRebirth(rebirths)
	return (tonumber(rebirths) or 0) < GameConfig.Rebirth.maxLevel
end

-- Bonus fraction for a rebirth count alone (0.25 = +25% per rebirth).
function Formulas.rebirthBonus(rebirths)
	return (tonumber(rebirths) or 0) * GameConfig.Rebirth.coinBonusPerLevel
end

-- Return the rebirth tier table and its 1-based index for a rebirth count.
-- Tiers are ordered by minRebirths and hold total bonuses, not added bonuses.
function Formulas.rebirthTier(rebirths)
	local count = math.max(0, math.floor(tonumber(rebirths) or 0))
	local tiers = GameConfig.RebirthTiers
	local chosen = tiers[1]
	local chosenIndex = 1
	for index, tier in ipairs(tiers) do
		if count >= tier.minRebirths then
			chosen = tier
			chosenIndex = index
		end
	end
	return chosen, chosenIndex
end

-- All coin bonus from rebirths: the flat per-rebirth bonus plus the tier bonus.
function Formulas.rebirthCoinBonus(rebirths)
	local tier = Formulas.rebirthTier(rebirths)
	return Formulas.rebirthBonus(rebirths) + (tier.coinBonus or 0)
end

-- Base coin gain after multipliers. Must match Stats.coinGain on the server.
function Formulas.coinGain(baseAmount, coinMult)
	return math.max(1, math.floor(baseAmount * (coinMult or 1)))
end

return Formulas
