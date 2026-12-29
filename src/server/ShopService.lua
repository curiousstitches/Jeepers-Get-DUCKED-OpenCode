--!nocheck
-- src/server/ShopService.lua
-- Robux developer products, receipt handling and Studio test purchases.
-- Game pass ownership is checked in Profiles.RefreshPasses.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DuckCatalog = require(Shared.DuckCatalog)
local Util = require(Shared.Util)
local Profiles = require(script.Parent.Profiles)
local EggService = require(script.Parent.EggService)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")

local ShopService = {}
local productById = {}

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

-- Claim the one-time reward of a redeemable pass. The player must own the pass.
-- The reward is fixed in GameConfig.Passes[key].reward: coins, race tokens and pets.
-- A pass can be redeemed only once per profile (saved in profile.redeemedPasses).
function ShopService.RedeemPass(player, key)
	if type(key) ~= "string" then
		return
	end
	local pass = GameConfig.Passes[key]
	if not pass or pass.redeem ~= true then
		return
	end
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	local passes = Profiles.GetPasses(player)
	if passes[key] ~= true then
		notice(player, "Buy the " .. pass.name .. " first, then redeem its reward here.", "warn")
		return
	end
	if profile.redeemedPasses[key] == true then
		notice(player, "You already redeemed the " .. pass.name .. " reward.", "info")
		return
	end

	local reward = pass.reward or {}
	profile.redeemedPasses[key] = true
	local parts = {}
	local coins = math.max(0, math.floor(tonumber(reward.coins) or 0))
	local tokens = math.max(0, math.floor(tonumber(reward.tokens) or 0))
	if coins > 0 then
		profile.coins += coins
		parts[#parts + 1] = "+" .. Util.fmt(coins) .. " coins"
	end
	if tokens > 0 then
		profile.raceTokens += tokens
		parts[#parts + 1] = "+" .. tostring(tokens) .. " race token" .. (tokens == 1 and "" or "s")
	end
	for _, duckId in ipairs(reward.ducks or {}) do
		local duck = DuckCatalog.ById[duckId]
		if duck then
			local added = EggService.GrantPassDuck(player, duckId, reward.eggName or pass.name)
			if added then
				parts[#parts + 1] = duck.name .. " (" .. duck.rarity .. ")"
			end
		end
	end
	Profiles.PushStats(player)
	Profiles.PushCollection(player)
	notice(player, pass.name .. " redeemed: " .. table.concat(parts, ", ") .. "!", "good")
	task.spawn(Profiles.Save, player)
end

-- Grant one product. Returns true when the player got the item.
local function grantProduct(player, product, source)
	local profile = Profiles.Get(player)
	if not profile then
		return false
	end

	if product.kind == "coins" then
		profile.coins += product.amount
		Profiles.PushStats(player)
		return true
	end

	if product.kind == "paidEgg" then
		-- Roblox requires paid random items to be hidden from restricted users.
		-- If a purchase slip through anyway, give fixed coins instead of a random duck.
		if source ~= "test" and not Profiles.PaidEggsAllowed(player) then
			profile.coins += product.fallbackCoins
			Profiles.PushStats(player)
			notice(player, ("Paid random eggs are not available for you. You got %s coins instead."):format(Util.fmt(product.fallbackCoins)), "info")
			return true
		end
		local result = EggService.GrantPaidEgg(player, product.eggId, source or "robux")
		return result ~= nil
	end

	return false
end

function ShopService.Start()
	productById = {}
	for productKey, product in pairs(GameConfig.Products) do
		if product.id and product.id > 0 then
			productById[product.id] = product
			productById[tostring(product.id)] = product
		end
	end

	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local profile = Profiles.Get(player)
		if not profile then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local product = productById[receipt.ProductId]
		if not product then
			warn("[Shop] Unknown product id in receipt: " .. tostring(receipt.ProductId))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local receiptId = tostring(receipt.PurchaseId)
		if profile.processedReceipts[receiptId] then
			-- Already granted. Save again so a previous failed save cannot double-grant.
			if Profiles.Save(player) then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local granted = grantProduct(player, product, "robux")
		if not granted then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		profile.processedReceipts[receiptId] = true
		if Profiles.Save(player) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		-- The item is in memory and the receipt is marked. If Roblox retries,
		-- the branch above tries to save again without granting a second time.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _passId, wasPurchased)
		if not wasPurchased then
			return
		end
		task.spawn(function()
			if not Profiles.Get(player) then
				return
			end
			Profiles.RefreshPasses(player, true)
			Profiles.PushStats(player)
			notice(player, "Game pass unlocked! Your perk is active now.", "good")
		end)
	end)
end

-- Studio test purchases. Only works while GameConfig.DEV_MODE is true.
-- Passes bought here are stored in profile.devPasses and are ignored in live mode.
function ShopService.DevPurchase(player, key)
	if not GameConfig.DEV_MODE or type(key) ~= "string" then
		return
	end
	local profile = Profiles.Get(player)
	if not profile then
		return
	end

	local pass = GameConfig.Passes[key]
	if pass then
		profile.devPasses[key] = true
		Profiles.RefreshPasses(player)
		Profiles.PushStats(player)
		notice(player, "TEST MODE: " .. pass.name .. " unlocked.", "good")
		task.spawn(Profiles.Save, player)
		return
	end

	local product = GameConfig.Products[key]
	if product then
		local granted = grantProduct(player, product, "test")
		if granted then
			if product.kind == "coins" then
				notice(player, ("TEST MODE: +%s coins."):format(Util.fmt(product.amount)), "good")
			end
			task.spawn(Profiles.Save, player)
		end
	end
end

return ShopService
