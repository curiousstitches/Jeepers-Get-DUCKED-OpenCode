--!nocheck
-- src/server/ProgressionService.lua
-- Coin upgrades and rebirth with rebirth tiers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Formulas = require(Shared.Formulas)
local Util = require(Shared.Util)
local Profiles = require(script.Parent.Profiles)
local MapService = require(script.Parent.MapService)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")

local ProgressionService = {}

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

function ProgressionService.BuyUpgrade(player, upgradeId)
	local profile = Profiles.Get(player)
	if not profile or type(upgradeId) ~= "string" then
		return
	end
	local def = GameConfig.Upgrades[upgradeId]
	if not def then
		return
	end
	local level = profile.upgrades[upgradeId] or 0
	if level >= def.maxLevel then
		notice(player, def.name .. " is already at max level.", "info")
		return
	end
	-- Rebirth tiers can lower upgrade prices. The client shows the same price.
	local stats = Profiles.GetStats(player)
	local discount = stats and stats.upgradeDiscount or 0
	local cost = Formulas.upgradeCost(upgradeId, level, discount)
	if not Profiles.TrySpendCoins(player, cost) then
		notice(player, ("Not enough coins. %s level %d costs %s coins."):format(def.name, level + 1, Util.fmt(cost)), "warn")
		return
	end
	profile.upgrades[upgradeId] = level + 1
	Profiles.PushStats(player)
	notice(player, ("%s is now level %d (%s)."):format(def.name, level + 1, def.perLevelText), "good")
end

function ProgressionService.Rebirth(player)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	if player:GetAttribute("Racing") == true then
		notice(player, "Finish your race before you rebirth.", "warn")
		return
	end
	if not Formulas.canRebirth(profile.rebirths) then
		notice(player, "You reached the max rebirth level.", "info")
		return
	end
	local cost = Formulas.rebirthCost(profile.rebirths)
	if profile.coins < cost then
		notice(player, ("You need %s coins to rebirth. You have %s."):format(Util.fmt(cost), Util.fmt(profile.coins)), "warn")
		return
	end

	local oldTier = Formulas.rebirthTier(profile.rebirths)
	profile.rebirths += 1
	local newTier = Formulas.rebirthTier(profile.rebirths)

	profile.coins = 0
	profile.unlockedMaps = { pond_park = true }
	profile.currentMap = "pond_park"

	-- Higher tiers start you with some upgrade levels after the reset.
	local reset = { power = 0, coin = 0, speed = 0 }
	local starts = newTier.startUpgrades or {}
	for _, upgradeId in ipairs(GameConfig.UpgradeOrder) do
		local maxLevel = GameConfig.Upgrades[upgradeId].maxLevel
		reset[upgradeId] = math.clamp(math.floor(tonumber(starts[upgradeId]) or 0), 0, maxLevel)
	end
	profile.upgrades = reset

	MapService.Teleport(player, "pond_park")
	Profiles.PushStats(player)

	local bonus = math.floor(Formulas.rebirthCoinBonus(profile.rebirths) * 100 + 0.5)
	notice(player, ("Rebirth %d! Ducks, jeeps and index are safe. You now get +%d%% coins from rebirths."):format(profile.rebirths, bonus), "good")
	if newTier.name ~= oldTier.name then
		local startText = ""
		if (reset.power + reset.coin + reset.speed) > 0 then
			startText = (" You start with upgrades %d/%d/%d."):format(reset.power, reset.coin, reset.speed)
		end
		notice(player, ("New rebirth tier: %s! %s%s"):format(newTier.name, newTier.blurb or "", startText), "good")
	end
	task.spawn(Profiles.Save, player)
end

return ProgressionService
