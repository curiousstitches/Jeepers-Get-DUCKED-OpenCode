--!nocheck
-- src/server/RaceService.lua
-- Solo races against three computer rivals. Four race types share one engine:
-- classic, short sprint, long rally and jeep-only. The server runs the race,
-- checks boost taps, picks the placement, pays coins + tokens and records times.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Goals = require(Shared.Goals)
local Util = require(Shared.Util)
local Profiles = require(script.Parent.Profiles)
local Stats = require(script.Parent.Stats)
local EventService = require(script.Parent.EventService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")
local RaceUpdate = Remotes.event("RaceUpdate")

local RaceService = {}
local active = {}
local rng = Random.new()

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

local function buildRacers(player, race)
	local racers = {
		{
			name = player.DisplayName,
			progress = race.playerProgress,
			isPlayer = true,
		},
	}
	for _, bot in ipairs(race.bots) do
		racers[#racers + 1] = {
			name = bot.name,
			progress = math.min(bot.progress, race.distance),
			isPlayer = false,
		}
	end
	return racers
end

local function cleanup(player, race)
	if active[player] == race then
		active[player] = nil
	end
	if player and player.Parent then
		player:SetAttribute("Racing", false)
	end
end

local function runRace(player, race)
	local cfg = GameConfig.Race
	local typeDef = race.typeDef
	task.wait(cfg.countdown)

	if race.cancelled or not player.Parent or active[player] ~= race then
		cleanup(player, race)
		return
	end

	local startTime = os.clock()
	local lastTick = startTime
	local lastSend = 0
	local placement = nil
	local didFinish = false

	while true do
		if race.cancelled or not player.Parent or active[player] ~= race then
			cleanup(player, race)
			return
		end

		local now = os.clock()
		local dt = math.clamp(now - lastTick, 0.01, 0.25)
		lastTick = now
		local elapsed = now - startTime

		if not race.playerDone then
			race.playerProgress += cfg.baseSpeed * race.playerSpeedMult * dt
			if race.playerProgress >= race.distance then
				race.playerDone = true
			end
		end

		local botsFinished = 0
		for _, bot in ipairs(race.bots) do
			if not bot.finished then
				bot.progress += cfg.baseSpeed * bot.speedMult * dt
				if now >= bot.nextSurge then
					bot.progress += cfg.botSurgeAmount
					bot.nextSurge = now + rng:NextNumber(cfg.botSurgeMin, cfg.botSurgeMax)
				end
				if bot.progress >= race.distance then
					bot.progress = race.distance
					bot.finished = true
				end
			end
			if bot.finished then
				botsFinished += 1
			end
		end

		if race.playerDone then
			placement = botsFinished + 1
			didFinish = true
			break
		end

		if elapsed >= race.durationLimit then
			placement = 1
			for _, bot in ipairs(race.bots) do
				if bot.finished or bot.progress > race.playerProgress then
					placement += 1
				end
			end
			break
		end

		if now - lastSend >= cfg.updateInterval then
			lastSend = now
			RaceUpdate:FireClient(player, {
				phase = "running",
				raceId = race.raceId,
				mapId = race.map.id,
				raceTypeId = typeDef.id,
				raceTypeName = typeDef.name,
				distance = race.distance,
				timeLeft = math.max(0, race.durationLimit - elapsed),
				racers = buildRacers(player, race),
			})
		end

		task.wait(0.1)
	end

	if race.cancelled or not player.Parent or active[player] ~= race then
		cleanup(player, race)
		return
	end

	placement = math.clamp(placement or 4, 1, 4)
	local profile = Profiles.Get(player)
	if not profile then
		cleanup(player, race)
		return
	end
	local stats = Profiles.GetStats(player)
	if not stats then
		cleanup(player, race)
		return
	end

	local finishSeconds = math.min(os.clock() - startTime, race.durationLimit)
	local timeMs = math.max(1, math.floor(finishSeconds * 1000 + 0.5))

	-- Race rewards: map first prize x race type prize x placement share.
	-- World events can multiply the prize or the coins further.
	local prizeMult = (typeDef.prizeMult or 1) * EventService.GetRaceMult()
	local share = cfg.placementCoinShare[placement] or 0.25
	local baseCoins = math.floor(race.map.raceFirstPrize * prizeMult * share)
	local coins = math.max(1, math.floor(Stats.coinGain(baseCoins, stats) * EventService.GetCoinMult()))
	local tokens = race.tokensByPlace[placement] or 1
	if placement == 1 then
		tokens += stats.raceTokenBonus or 0
	end
	-- Token Magnet pass: +50% race tokens, rounded down, at least 1.
	local tokenMult = stats.tokenMult or 1
	if tokenMult ~= 1 then
		tokens = math.max(1, math.floor(tokens * tokenMult + 0.0001))
	end

	profile.coins += coins
	profile.raceTokens += tokens
	profile.stats.racesRun = (profile.stats.racesRun or 0) + 1
	profile.stats.coinsEarned = (profile.stats.coinsEarned or 0) + coins
	Goals.addQuestProgress(profile, "races", 1)
	Goals.addQuestProgress(profile, "coinsEarned", coins)
	if placement == 1 then
		profile.wins += 1
		Goals.addQuestProgress(profile, "raceWins", 1)
	end

	if didFinish then
		LeaderboardService.Submit(player, race.map.id, typeDef.id, timeMs)
	end

	active[player] = nil
	player:SetAttribute("Racing", false)
	player:SetAttribute("RaceReadyAt", os.time() + GameConfig.RaceCooldownSeconds)
	Profiles.PushStats(player)

	local racers = buildRacers(player, race)
	racers[1].progress = race.distance
	RaceUpdate:FireClient(player, {
		phase = "finished",
		raceId = race.raceId,
		mapId = race.map.id,
		mapName = race.map.name,
		raceTypeId = typeDef.id,
		raceTypeName = typeDef.name,
		distance = race.distance,
		placement = placement,
		coins = coins,
		tokens = tokens,
		racers = racers,
		finishTime = finishSeconds,
		timeMs = timeMs,
		didFinish = didFinish,
		eventBoost = EventService.GetRaceMult() > 1,
	})
	task.spawn(Profiles.Save, player)
end

function RaceService.IsRacing(player)
	return active[player] ~= nil
end

function RaceService.StartRace(player, raceTypeId)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	if type(raceTypeId) ~= "string" then
		raceTypeId = "classic"
	end
	local typeDef = GameConfig.RaceTypes[raceTypeId]
	if not typeDef then
		notice(player, "That race type does not exist.", "warn")
		return
	end
	if active[player] then
		notice(player, "You are already in a race.", "warn")
		return
	end

	local readyAt = tonumber(player:GetAttribute("RaceReadyAt")) or 0
	if os.time() < readyAt then
		notice(player, ("Race cooldown: %d seconds left."):format(readyAt - os.time()), "warn")
		return
	end

	local map = GameConfig.Maps[profile.currentMap]
	if not map then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		notice(player, "Wait for your duck to land, then start the race.", "warn")
		return
	end

	local stats = Profiles.GetStats(player)
	if not stats then
		return
	end
	if typeDef.requiresJeep and not stats.equippedJeep then
		notice(player, typeDef.name .. " needs an equipped jeep. Pick a jeep in the Garage first.", "warn")
		return
	end

	local cfg = GameConfig.Race
	local now = os.clock()
	local raceId = tostring(player.UserId) .. "_" .. tostring(math.floor(now * 1000))
	local bots = {}
	for index = 1, 3 do
		bots[index] = {
			name = cfg.botNames[index] or ("Rival " .. index),
			progress = 0,
			speedMult = map.botSpeed + (typeDef.botSpeedAdd or 0) + rng:NextNumber(-0.04, 0.04),
			nextSurge = now + cfg.countdown + rng:NextNumber(1.5, 3.0),
			finished = false,
		}
	end

	local race = {
		raceId = raceId,
		map = map,
		cfg = cfg,
		typeDef = typeDef,
		distance = typeDef.distance,
		boostAmount = typeDef.boostAmount,
		durationLimit = typeDef.durationLimit,
		tokensByPlace = typeDef.tokensByPlace,
		bots = bots,
		playerProgress = 0,
		-- Race Pro pass adds its own race-only speed bonus on top of walk speed.
		playerSpeedMult = stats.speedMult * (1 + (stats.raceSpeedBonus or 0)),
		nextBoostAt = 0,
		startedAt = now + cfg.countdown,
		playerDone = false,
		cancelled = false,
	}

	active[player] = race
	player:SetAttribute("Racing", true)
	RaceUpdate:FireClient(player, {
		phase = "countdown",
		raceId = raceId,
		mapId = map.id,
		mapName = map.name,
		raceTypeId = typeDef.id,
		raceTypeName = typeDef.name,
		distance = race.distance,
		countdown = cfg.countdown,
		timeLeft = race.durationLimit,
		racers = buildRacers(player, race),
	})
	task.spawn(runRace, player, race)
end

function RaceService.Boost(player)
	local race = active[player]
	if not race or race.cancelled then
		return
	end
	local now = os.clock()
	if now < race.startedAt then
		return
	end
	if race.playerDone then
		return
	end
	if now < race.nextBoostAt then
		return
	end
	race.nextBoostAt = now + race.cfg.boostCooldown
	race.playerProgress += race.boostAmount
end

function RaceService.OnPrompt(prompt, player)
	local raceTypeId = prompt:GetAttribute("RaceType")
	if type(raceTypeId) ~= "string" then
		raceTypeId = "classic"
	end
	RaceService.StartRace(player, raceTypeId)
end

function RaceService.Start()
	Players.PlayerRemoving:Connect(function(player)
		local race = active[player]
		if race then
			race.cancelled = true
			active[player] = nil
		end
	end)
end

return RaceService
