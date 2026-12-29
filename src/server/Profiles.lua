--!nocheck
-- src/server/Profiles.lua
-- Save data, game pass checks, state messages and shared profile helpers.
-- Uses DataStore when it is available. Falls back to memory-only play when the
-- place is unpublished or API access is off.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DuckCatalog = require(Shared.DuckCatalog)
local Goals = require(Shared.Goals)
local Stats = require(script.Parent.Stats)
local Remotes = require(script.Parent.Remotes)

local StateEvent = Remotes.event("State")
local CollectionEvent = Remotes.event("Collection")

local Profiles = {}

local JOB_ID = HttpService:GenerateGUID(false)
local LOCK_TTL = 90
local AUTOSAVE_SECONDS = 120
local PROFILE_PREFIX = "u_"
local LOCK_PREFIX = "lock_"

local store = nil
local storeOk = false
local memoryMode = false

do
	local ok, result = pcall(function()
		local s = DataStoreService:GetDataStore(GameConfig.DataStoreName)
		s:GetAsync("__probe__")
		return s
	end)
	if ok and result then
		store = result
		storeOk = true
	else
		memoryMode = true
		warn("[Profiles] DataStore is not available. Running in MEMORY mode: progress will not save. Publish the place and turn on API access to save.")
	end
end

local profiles = {}        -- [player] = profile
local savable = {}         -- [player] = true when this session may write to DataStore
local passCache = {}       -- [player] = { [passKey] = bool } (real Robux ownership only)
local passRefreshAt = {}  -- [player] = os.clock() of the last Roblox pass check
local policyCache = {}     -- [player] = bool (paid random eggs allowed)
local leaving = {}         -- [player] = true once PlayerRemoving fired

local function defaultProfile()
	local profile = {
		version = GameConfig.ProfileVersion,
		coins = GameConfig.StarterBonusCoins,
		rebirths = 0,
		raceTokens = 0,
		wins = 0,
		inventory = {},
		index = {},
		equipped = {},
		equippedJeep = "rust_bucket",
		ownedJeeps = { rust_bucket = true },
		unlockedMaps = { pond_park = true },
		currentMap = "pond_park",
		upgrades = { power = 0, coin = 0, speed = 0 },
		autoHatch = false,
		claimedMilestones = {},
		processedReceipts = {},
		stats = {
			breakablesBroken = 0,
			ducksHatched = 0,
			racesRun = 0,
			crits = 0,
			luckyBroken = 0,
			goldenDucks = 0,
			maxCombo = 0,
			coinsEarned = 0,
			starterGiven = true,
		},
		daily = { lastClaim = "", streak = 0 },
		quests = { day = "", list = {}, claimed = {} },
		achievements = { claimed = {} },
		settings = {
			musicVolume = GameConfig.DefaultSettings.musicVolume,
			soundVolume = GameConfig.DefaultSettings.soundVolume,
			cameraMode = GameConfig.DefaultSettings.cameraMode,
			cameraShake = GameConfig.DefaultSettings.cameraShake,
			boostMode = GameConfig.DefaultSettings.boostMode,
			reducedEffects = GameConfig.DefaultSettings.reducedEffects,
		},
		devPasses = {},
		redeemedPasses = {},
		createdAt = os.time(),
		lastSavedAt = 0,
	}
	if DuckCatalog.ById[GameConfig.StarterDuckId] then
		profile.inventory[GameConfig.StarterDuckId] = 1
		profile.index[GameConfig.StarterDuckId] = true
		profile.equipped = { GameConfig.StarterDuckId }
	end
	return profile
end

local function normalize(profile)
	local base = defaultProfile()
	for key, value in pairs(base) do
		if profile[key] == nil then
			profile[key] = value
		end
	end
	for _, subKey in ipairs({ "inventory", "index", "ownedJeeps", "unlockedMaps", "upgrades", "claimedMilestones", "processedReceipts", "stats", "devPasses", "redeemedPasses", "daily", "quests", "achievements", "settings" }) do
		if type(profile[subKey]) ~= "table" then
			profile[subKey] = base[subKey]
		end
	end
	if type(profile.equipped) ~= "table" then
		profile.equipped = {}
	end
	-- Daily, quests and achievements tables can come from older saves.
	if type(profile.daily.lastClaim) ~= "string" then
		profile.daily.lastClaim = ""
	end
	profile.daily.streak = math.max(0, math.floor(tonumber(profile.daily.streak) or 0))
	if type(profile.quests.day) ~= "string" then
		profile.quests.day = ""
	end
	if type(profile.quests.list) ~= "table" then
		profile.quests.list = {}
	end
	if type(profile.quests.claimed) ~= "table" then
		profile.quests.claimed = {}
	end
	if type(profile.achievements.claimed) ~= "table" then
		profile.achievements.claimed = {}
	end
	for _, statKey in ipairs({ "breakablesBroken", "ducksHatched", "racesRun", "crits", "luckyBroken", "goldenDucks", "maxCombo", "coinsEarned" }) do
		profile.stats[statKey] = math.max(0, math.floor(tonumber(profile.stats[statKey]) or 0))
	end
	-- Settings: fill missing keys and reject bad values from old or edited saves.
	for key, value in pairs(GameConfig.DefaultSettings) do
		if profile.settings[key] == nil then
			profile.settings[key] = value
		end
	end
	local function unitValue(value, fallback)
		if type(value) ~= "number" then
			return fallback
		end
		return math.clamp(value, 0, 1)
	end
	profile.settings.musicVolume = unitValue(profile.settings.musicVolume, GameConfig.DefaultSettings.musicVolume)
	profile.settings.soundVolume = unitValue(profile.settings.soundVolume, GameConfig.DefaultSettings.soundVolume)
	if type(profile.settings.cameraMode) ~= "string" or not GameConfig.CameraModes[profile.settings.cameraMode] then
		profile.settings.cameraMode = GameConfig.DefaultSettings.cameraMode
	end
	if type(profile.settings.cameraShake) ~= "boolean" then
		profile.settings.cameraShake = GameConfig.DefaultSettings.cameraShake
	end
	if type(profile.settings.reducedEffects) ~= "boolean" then
		profile.settings.reducedEffects = GameConfig.DefaultSettings.reducedEffects
	end
	if profile.settings.boostMode ~= "Tap" and profile.settings.boostMode ~= "Hold" then
		profile.settings.boostMode = GameConfig.DefaultSettings.boostMode
	end
	-- Combo fields are short-lived session data, never loaded from a save.
	profile._combo = nil
	profile._comboUntil = nil
	profile.coins = math.max(0, tonumber(profile.coins) or 0)
	profile.rebirths = math.max(0, math.floor(tonumber(profile.rebirths) or 0))
	profile.raceTokens = math.max(0, math.floor(tonumber(profile.raceTokens) or 0))
	profile.wins = math.max(0, math.floor(tonumber(profile.wins) or 0))
	profile.unlockedMaps.pond_park = true
	if not GameConfig.Maps[profile.currentMap] then
		profile.currentMap = "pond_park"
	end
	if not profile.ownedMaps then
		for mapId in pairs(profile.unlockedMaps) do
			if not GameConfig.Maps[mapId] then
				profile.unlockedMaps[mapId] = nil
			end
		end
	end
	for upgradeId, upgrade in pairs(GameConfig.Upgrades) do
		local level = math.floor(tonumber(profile.upgrades[upgradeId]) or 0)
		profile.upgrades[upgradeId] = math.clamp(level, 0, upgrade.maxLevel)
	end
	profile.ownedJeeps.rust_bucket = true
	if profile.equippedJeep and not GameConfig.Jeeps[profile.equippedJeep] then
		profile.equippedJeep = nil
	end
	if profile.autoHatch == nil then
		profile.autoHatch = false
	end
	profile.version = GameConfig.ProfileVersion
	return profile
end

local function retry(fn, tries)
	tries = tries or 4
	local lastErr
	for attempt = 1, tries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		if attempt < tries then
			task.wait(0.5 * (2 ^ (attempt - 1)))
		end
	end
	return false, lastErr
end

local function profileKey(userId)
	return PROFILE_PREFIX .. tostring(userId)
end

local function lockKey(userId)
	return LOCK_PREFIX .. tostring(userId)
end

local function acquireLock(userId)
	if not storeOk then
		return false
	end
	for _ = 1, 6 do
		local ok, result = pcall(function()
			return store:UpdateAsync(lockKey(userId), function(old)
				if old and old.jobId and old.jobId ~= "" and old.jobId ~= JOB_ID and (os.time() - (old.time or 0)) < LOCK_TTL then
					return old
				end
				return { jobId = JOB_ID, time = os.time() }
			end)
		end)
		if ok and type(result) == "table" and result.jobId == JOB_ID then
			return true
		end
		task.wait(2)
	end
	return false
end

local function touchLock(userId)
	if not storeOk then
		return
	end
	pcall(function()
		store:UpdateAsync(lockKey(userId), function(old)
			if old and old.jobId == JOB_ID then
				return { jobId = JOB_ID, time = os.time() }
			end
			return old
		end)
	end)
end

local function releaseLock(userId)
	if not storeOk then
		return
	end
	pcall(function()
		store:UpdateAsync(lockKey(userId), function(old)
			if old and old.jobId == JOB_ID then
				return { jobId = "", time = 0 }
			end
			return old
		end)
	end)
end

local function loadProfile(player)
	-- Memory fallback when DataStore is off or this load cannot be trusted.
	if not storeOk then
		return defaultProfile(), false, true
	end

	local locked = acquireLock(player.UserId)
	if not locked then
		warn("[Profiles] Could not lock the save for " .. player.Name .. ". Playing in memory mode for this session.")
		return defaultProfile(), false, true
	end

	local key = profileKey(player.UserId)
	local ok, data = retry(function()
		return store:GetAsync(key)
	end)
	if not ok then
		warn("[Profiles] Could not load the save for " .. player.Name .. ". Playing in memory mode for this session.")
		releaseLock(player.UserId)
		return defaultProfile(), false, true
	end
	if type(data) == "table" then
		return normalize(data), true, false
	end
	return defaultProfile(), true, true
end

local function passesFor(player)
	local result = {}
	local owned = passCache[player] or {}
	local profile = profiles[player]
	for passKey in pairs(GameConfig.Passes) do
		result[passKey] = owned[passKey] == true
		if GameConfig.DEV_MODE and profile and profile.devPasses and profile.devPasses[passKey] == true then
			result[passKey] = true
		end
	end
	return result
end

local function policyAllowed(player)
	if GameConfig.DEV_MODE then
		return true
	end
	return policyCache[player] == true
end

function Profiles.WaitFor(player, timeoutSeconds)
	local deadline = os.clock() + (timeoutSeconds or 20)
	while not profiles[player] and os.clock() < deadline do
		task.wait(0.05)
	end
	return profiles[player]
end

function Profiles.Get(player)
	return profiles[player]
end

function Profiles.GetPasses(player)
	return passesFor(player)
end

function Profiles.GetStats(player)
	local profile = profiles[player]
	if not profile then
		return nil
	end
	return Stats.compute(profile, passesFor(player))
end

function Profiles.IsSavable(player)
	return savable[player] == true
end

-- Spend coins. Returns true only when the player can pay the full amount.
function Profiles.TrySpendCoins(player, amount)
	local profile = profiles[player]
	if not profile then
		return false
	end
	local cost = math.floor(tonumber(amount) or -1)
	if cost < 0 or profile.coins < cost then
		return false
	end
	profile.coins -= cost
	return true
end

function Profiles.PaidEggsAllowed(player)
	return policyAllowed(player)
end

-- Ask Roblox which passes this player owns. There are 20 passes, so a normal call
-- is skipped when the last check was under 30 seconds ago. Pass force = true on join,
-- after a purchase prompt and when the player opens the Shop.
local PASS_REFRESH_SECONDS = 30

function Profiles.RefreshPasses(player, force)
	if not profiles[player] then
		return {}
	end
	local now = os.clock()
	if not force and passRefreshAt[player] and (now - passRefreshAt[player]) < PASS_REFRESH_SECONDS then
		return passesFor(player)
	end
	local owned = {}
	for passKey, pass in pairs(GameConfig.Passes) do
		if pass.id and pass.id > 0 and not GameConfig.DEV_MODE then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			owned[passKey] = ok and owns == true
		else
			owned[passKey] = false
		end
	end
	passRefreshAt[player] = now
	passCache[player] = owned
	return passesFor(player)
end

function Profiles.RefreshPolicy(player)
	if not profiles[player] then
		return false
	end
	if GameConfig.DEV_MODE then
		policyCache[player] = true
		return true
	end
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	policyCache[player] = ok and type(info) == "table" and info.ArePaidRandomItemsRestricted == false
	return policyCache[player]
end

-- Build and send the small stats snapshot. Safe to call often.
function Profiles.PushStats(player)
	local profile = profiles[player]
	if not profile then
		return nil
	end
	local passes = passesFor(player)
	local stats = Stats.compute(profile, passes)
	local now = os.time()
	local daily = Goals.dailyStatus(profile, now)
	local quests = Goals.questState(profile, player.UserId, now)
	local achievements = Goals.achievementState(profile)

	-- Keep saved selections valid when slots or passes change.
	profile.equipped = stats.equipped
	profile.equippedJeep = stats.equippedJeep
	profile.autoHatch = stats.autoHatch

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = stats.walkSpeed
	end

	-- Public attributes let every client draw the right pets and jeep.
	player:SetAttribute("PublicEquipped", table.concat(stats.equipped, ","))
	player:SetAttribute("PublicJeep", stats.equippedJeep or "")
	player:SetAttribute("PublicRebirths", profile.rebirths)
	player:SetAttribute("PublicVip", passes.vip == true)

	local indexCount = 0
	for _ in pairs(profile.index) do
		indexCount += 1
	end

	local unlockedCopy = {}
	for mapId in pairs(profile.unlockedMaps) do
		unlockedCopy[mapId] = true
	end
	local claimedCopy = {}
	for milestone, claimed in pairs(profile.claimedMilestones) do
		claimedCopy[tostring(milestone)] = claimed == true
	end
	local upgradesCopy = {}
	for upgradeId in pairs(GameConfig.Upgrades) do
		upgradesCopy[upgradeId] = profile.upgrades[upgradeId] or 0
	end
	local passCopy = {}
	local redeemedCopy = {}
	for passKey in pairs(GameConfig.Passes) do
		passCopy[passKey] = passes[passKey] == true
		redeemedCopy[passKey] = profile.redeemedPasses[passKey] == true
	end
	local ownedJeepsCopy = {}
	for jeepId, owned in pairs(profile.ownedJeeps) do
		ownedJeepsCopy[jeepId] = owned == true
	end
	local settingsCopy = {}
	for key, value in pairs(profile.settings) do
		settingsCopy[key] = value
	end
	local combo = 0
	local comboRemaining = 0
	if profile._comboUntil and os.clock() < profile._comboUntil then
		combo = profile._combo or 0
		comboRemaining = profile._comboUntil - os.clock()
	end

	StateEvent:FireClient(player, {
		coins = profile.coins,
		rebirths = profile.rebirths,
		raceTokens = profile.raceTokens,
		wins = profile.wins,
		equipped = stats.equipped,
		equippedJeep = stats.equippedJeep,
		petSlots = stats.petSlots,
		hitPower = stats.hitPower,
		coinMult = stats.coinMult,
		speedMult = stats.speedMult,
		walkSpeed = stats.walkSpeed,
		autoHatch = stats.autoHatch,
		settings = settingsCopy,
		daily = daily,
		quests = quests,
		achievements = achievements,
		combo = combo,
		comboRemaining = comboRemaining,
		hitMult = stats.hitMult,
		critChance = stats.critChance,
		critMult = stats.critMult,
		luckyDuckChance = stats.luckyDuckChance,
		luckyBlockCoinMult = stats.luckyBlockCoinMult,
		upgradeDiscount = stats.upgradeDiscount,
		tokenBonus = stats.raceTokenBonus,
		goldenBonus = stats.goldenBonus,
		tierName = stats.rebirthTierName,
		tierIndex = stats.rebirthTierIndex,
		upgrades = upgradesCopy,
		unlockedMaps = unlockedCopy,
		ownedJeeps = ownedJeepsCopy,
		mapId = profile.currentMap,
		indexCount = indexCount,
		claimedMilestones = claimedCopy,
		passes = passCopy,
		redeemedPasses = redeemedCopy,
		paidEggsAllowed = policyAllowed(player),
		devMode = GameConfig.DEV_MODE,
		raceReadyAt = tonumber(player:GetAttribute("RaceReadyAt")) or 0,
		savable = savable[player] == true,
	})
	return stats
end

function Profiles.PushCollection(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local inventoryCopy = {}
	for duckId, count in pairs(profile.inventory) do
		inventoryCopy[duckId] = count
	end
	local indexCopy = {}
	for duckId in pairs(profile.index) do
		indexCopy[duckId] = true
	end
	CollectionEvent:FireClient(player, {
		inventory = inventoryCopy,
		index = indexCopy,
	})
end

function Profiles.PushAll(player)
	Profiles.PushStats(player)
	Profiles.PushCollection(player)
end

function Profiles.Save(player)
	local profile = profiles[player]
	if not profile or not savable[player] or not storeOk then
		return false
	end
	profile.lastSavedAt = os.time()
	local ok = retry(function()
		store:UpdateAsync(profileKey(player.UserId), function()
			return profile
		end)
	end, 3)
	if ok then
		touchLock(player.UserId)
	end
	return ok == true
end

local function cleanupPlayer(player)
	leaving[player] = true
	local deadline = os.clock() + 30
	while not profiles[player] and os.clock() < deadline do
		task.wait(0.1)
	end
	local profile = profiles[player]
	if not profile then
		return
	end
	if savable[player] then
		Profiles.Save(player)
		releaseLock(player.UserId)
	end
	profiles[player] = nil
	savable[player] = nil
	passCache[player] = nil
	passRefreshAt[player] = nil
	policyCache[player] = nil
	leaving[player] = nil
end

local function handlePlayerAdded(player)
	task.spawn(function()
		if profiles[player] then
			return
		end
		local profile, canSave, isNew = loadProfile(player)
		if leaving[player] or not player:IsDescendantOf(Players) then
			-- Player left while the save was loading. Do not keep a lock.
			if canSave then
				releaseLock(player.UserId)
			end
			leaving[player] = nil
			return
		end
		profiles[player] = profile
		savable[player] = canSave
		passCache[player] = {}
		Profiles.RefreshPasses(player, true)
		Profiles.RefreshPolicy(player)
		Profiles.PushAll(player)
		if isNew and canSave then
			task.spawn(Profiles.Save, player)
		end
	end)
end

function Profiles.Start()
	Players.PlayerAdded:Connect(handlePlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		task.spawn(cleanupPlayer, player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		handlePlayerAdded(player)
	end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for _, player in ipairs(Players:GetPlayers()) do
				if profiles[player] then
					task.spawn(function()
						Profiles.Save(player)
						if profiles[player] then
							-- Pass ownership is refreshed on join, after a purchase and when
							-- the Shop opens, so the autosave only refreshes the policy check.
							Profiles.RefreshPolicy(player)
							Profiles.PushStats(player)
						end
					end)
				end
			end
		end
	end)

	game:BindToClose(function()
		if RunService:IsStudio() then
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(function()
				if profiles[player] then
					Profiles.Save(player)
				end
			end)
		end
		task.wait(3)
	end)
end

return Profiles
