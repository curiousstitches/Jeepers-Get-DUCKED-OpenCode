--!nocheck
-- src/server/GoalsService.lua
-- Daily login rewards, daily quests and achievement claims.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Goals = require(Shared.Goals)
local Util = require(Shared.Util)
local Profiles = require(script.Parent.Profiles)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")

local GoalsService = {}

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

-- Pay a goal reward. The Goal Getter pass raises coin rewards by 50%.
-- Returns the coins and tokens actually granted so the notice shows true values.
local function grant(player, coins, tokens)
	local profile = Profiles.Get(player)
	if not profile then
		return 0, 0
	end
	local stats = Profiles.GetStats(player)
	local mult = stats and stats.goalCoinMult or 1
	local givenCoins = math.max(0, math.floor((coins or 0) * mult + 0.0001))
	local givenTokens = math.max(0, math.floor(tokens or 0))
	profile.coins += givenCoins
	profile.raceTokens += givenTokens
	return givenCoins, givenTokens
end

function GoalsService.ClaimDaily(player)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	local reward = Goals.claimDaily(profile, os.time())
	if not reward then
		notice(player, "Today's daily reward is already claimed. Come back tomorrow!", "info")
		return
	end
	local givenCoins, givenTokens = grant(player, reward.coins, reward.tokens)
	Profiles.PushStats(player)
	local tokenText = givenTokens > 0 and (" and +" .. tostring(givenTokens) .. " race token" .. (givenTokens == 1 and "" or "s")) or ""
	notice(player, ("Daily day %d claimed: +%s coins%s! Streak: %d day%s."):format(
		reward.dayIndex,
		Util.fmt(givenCoins),
		tokenText,
		reward.streak,
		reward.streak == 1 and "" or "s"
	), "good")
	task.spawn(Profiles.Save, player)
end

function GoalsService.ClaimQuest(player, questId)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	local reward = Goals.claimQuest(profile, questId, player.UserId, os.time())
	if not reward then
		notice(player, "That quest is not finished yet, or it is already claimed.", "warn")
		return
	end
	local quest = reward.quest
	local givenCoins, givenTokens = grant(player, quest.coins, quest.tokens)
	Profiles.PushStats(player)
	notice(player, ("Quest complete: +%s coins and +%d race tokens!"):format(Util.fmt(givenCoins), givenTokens), "good")
	task.spawn(Profiles.Save, player)
end

function GoalsService.ClaimAchievement(player, achievementId)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	local def = Goals.claimAchievement(profile, achievementId)
	if not def then
		notice(player, "That achievement is locked or already claimed.", "warn")
		return
	end
	local givenCoins, givenTokens = grant(player, def.coins, def.tokens)
	Profiles.PushStats(player)
	notice(player, ("Achievement claimed: %s! +%s coins and +%d race tokens."):format(def.name, Util.fmt(givenCoins), givenTokens), "good")
	task.spawn(Profiles.Save, player)
end

return GoalsService
