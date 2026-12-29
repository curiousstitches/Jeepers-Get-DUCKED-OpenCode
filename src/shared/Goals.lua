--!nocheck
-- src/shared/Goals.lua
-- Pure logic for daily rewards, daily quests and achievements.
-- Used by server handlers, Profiles snapshots and offline checks. No Roblox globals.

local GameConfig
local Util
if script then
	GameConfig = require(script.Parent.GameConfig)
	Util = require(script.Parent.Util)
else
	GameConfig = require("./GameConfig")
	Util = require("./Util")
end

local Goals = {}

local MAX_STREAK_DAYS = #GameConfig.DailyRewards.days

local questById = {}
for _, quest in ipairs(GameConfig.QuestPool) do
	questById[quest.id] = quest
end

local achievementById = {}
for _, achievement in ipairs(GameConfig.Achievements) do
	achievementById[achievement.id] = achievement
end

function Goals.dateKey(now)
	return os.date("!%Y-%m-%d", now or os.time())
end

function Goals.yesterdayKey(now)
	return os.date("!%Y-%m-%d", (now or os.time()) - 86400)
end

-- Round a number to a UTC day number. Used for deterministic daily picks.
local function dayNumber(now)
	return math.floor((now or os.time()) / 86400)
end

local function lcg(seed)
	local state = math.floor(math.abs(seed)) % 2147483647
	if state <= 0 then
		state = state + 2147483646
	end
	return function()
		state = (state * 1103515245 + 12345) % 2147483648
		return state
	end
end

-- ============================================================================
-- Daily login rewards
-- ============================================================================

-- Status for the HUD and Goals tab. Never changes the profile.
function Goals.dailyStatus(profile, now)
	now = now or os.time()
	local daily = profile.daily or {}
	local lastClaim = type(daily.lastClaim) == "string" and daily.lastClaim or ""
	local streak = math.max(0, math.floor(tonumber(daily.streak) or 0))
	local today = Goals.dateKey(now)
	local yesterday = Goals.yesterdayKey(now)
	local canClaim = lastClaim ~= today

	local shownStreak, dayIndex
	if canClaim then
		local nextStreak
		if lastClaim ~= "" and lastClaim == yesterday then
			nextStreak = streak + 1
		else
			nextStreak = 1
		end
		shownStreak = nextStreak
		dayIndex = ((nextStreak - 1) % MAX_STREAK_DAYS) + 1
	else
		shownStreak = math.max(1, streak)
		dayIndex = ((shownStreak - 1) % MAX_STREAK_DAYS) + 1
	end
	local reward = GameConfig.DailyRewards.days[dayIndex]
	return {
		canClaim = canClaim,
		streak = streak,
		nextStreak = shownStreak,
		dayIndex = dayIndex,
		coins = reward and reward.coins or 0,
		tokens = reward and reward.tokens or 0,
		lastClaim = lastClaim,
	}
end

-- Claim today's reward. Returns { coins, tokens, dayIndex, streak } or nil.
function Goals.claimDaily(profile, now)
	now = now or os.time()
	profile.daily = profile.daily or {}
	local status = Goals.dailyStatus(profile, now)
	if not status.canClaim then
		return nil
	end
	profile.daily.lastClaim = Goals.dateKey(now)
	profile.daily.streak = status.nextStreak
	return {
		coins = status.coins,
		tokens = status.tokens,
		dayIndex = status.dayIndex,
		streak = status.nextStreak,
	}
end

-- ============================================================================
-- Daily quests
-- ============================================================================

-- Build (or keep) today's quest list. Picks QuestDailyCount quests with
-- different stats, deterministic per user and UTC day.
function Goals.ensureQuests(profile, userId, now)
	now = now or os.time()
	if type(profile.quests) ~= "table" then
		profile.quests = {}
	end
	local quests = profile.quests
	local today = Goals.dateKey(now)
	if quests.day == today and type(quests.list) == "table" and #quests.list > 0 then
		if type(quests.claimed) ~= "table" then
			quests.claimed = {}
		end
		return quests
	end

	local pool = GameConfig.QuestPool
	local indices = {}
	for index = 1, #pool do
		indices[index] = index
	end
	local rand = lcg((tonumber(userId) or 1) * 7919 + dayNumber(now) * 104729)
	for index = #indices, 2, -1 do
		local swap = (rand() % index) + 1
		indices[index], indices[swap] = indices[swap], indices[index]
	end

	local list = {}
	local usedStats = {}
	for _, poolIndex in ipairs(indices) do
		local quest = pool[poolIndex]
		if not usedStats[quest.stat] then
			usedStats[quest.stat] = true
			list[#list + 1] = { id = quest.id, progress = 0 }
			if #list >= GameConfig.QuestDailyCount then
				break
			end
		end
	end

	quests.day = today
	quests.list = list
	quests.claimed = {}
	return quests
end

local function questText(def)
	local ok, result = pcall(function()
		return (string.gsub(def.text, "%%d", Util.comma(def.target)))
	end)
	if ok then
		return result
	end
	return def.text
end

-- Enriched list for the UI and server claim checks.
function Goals.questState(profile, userId, now)
	local quests = Goals.ensureQuests(profile, userId, now)
	local result = {}
	for _, entry in ipairs(quests.list) do
		local def = questById[entry.id]
		if def then
			local progress = math.clamp(math.floor(tonumber(entry.progress) or 0), 0, def.target)
			result[#result + 1] = {
				id = def.id,
				text = questText(def),
				stat = def.stat,
				target = def.target,
				progress = progress,
				coins = def.coins,
				tokens = def.tokens,
				complete = progress >= def.target,
				claimed = quests.claimed[def.id] == true,
			}
		end
	end
	return result
end

-- Add progress to every matching quest for today. mode "max" keeps the best value.
function Goals.addQuestProgress(profile, stat, amount, mode)
	if type(profile.quests) ~= "table" or type(profile.quests.list) ~= "table" then
		return
	end
	local quests = profile.quests
	local claimed = quests.claimed or {}
	amount = tonumber(amount) or 0
	for _, entry in ipairs(quests.list) do
		local def = questById[entry.id]
		if def and def.stat == stat and not claimed[entry.id] then
			if mode == "max" then
				entry.progress = math.max(math.floor(tonumber(entry.progress) or 0), math.floor(amount))
			else
				entry.progress = math.min(def.target, math.floor(tonumber(entry.progress) or 0) + amount)
			end
		end
	end
end

-- Claim a finished daily quest. Returns the quest def (with coins, tokens) or nil.
function Goals.claimQuest(profile, questId, userId, now)
	if type(questId) ~= "string" then
		return nil
	end
	local quests = Goals.ensureQuests(profile, userId, now)
	local def = questById[questId]
	if not def or quests.claimed[questId] then
		return nil
	end
	for index, entry in ipairs(quests.list) do
		if entry.id == questId then
			local progress = math.floor(tonumber(entry.progress) or 0)
			if progress >= def.target then
				quests.claimed[questId] = true
				return { quest = def, entryIndex = index }
			end
			return nil
		end
	end
	return nil
end

-- ============================================================================
-- Achievements
-- ============================================================================

function Goals.statValue(profile, stat)
	local stats = profile.stats or {}
	if stat == "indexCount" then
		local count = 0
		for _ in pairs(profile.index or {}) do
			count += 1
		end
		return count
	elseif stat == "raceWins" then
		return math.floor(tonumber(profile.wins) or 0)
	elseif stat == "rebirths" then
		return math.max(0, math.floor(tonumber(profile.rebirths) or 0))
	end
	return math.floor(tonumber(stats[stat]) or 0)
end

function Goals.achievementState(profile)
	local claimed = (profile.achievements and profile.achievements.claimed) or {}
	local result = {}
	for _, def in ipairs(GameConfig.Achievements) do
		local value = Goals.statValue(profile, def.stat)
		local unlocked = value >= def.target
		result[#result + 1] = {
			id = def.id,
			name = def.name,
			desc = def.desc,
			stat = def.stat,
			target = def.target,
			value = value,
			coins = def.coins,
			tokens = def.tokens,
			unlocked = unlocked,
			claimed = claimed[def.id] == true,
		}
	end
	return result
end

-- Claim an unlocked achievement. Returns the achievement def or nil.
function Goals.claimAchievement(profile, achievementId)
	if type(achievementId) ~= "string" then
		return nil
	end
	local def = achievementById[achievementId]
	if not def then
		return nil
	end
	if type(profile.achievements) ~= "table" then
		profile.achievements = { claimed = {} }
	end
	if type(profile.achievements.claimed) ~= "table" then
		profile.achievements.claimed = {}
	end
	if profile.achievements.claimed[achievementId] then
		return nil
	end
	if Goals.statValue(profile, def.stat) < def.target then
		return nil
	end
	profile.achievements.claimed[achievementId] = true
	return def
end

-- Small helper so callers can show the first pending daily claim without a loop.
function Goals.isQuestStat(stat)
	for _, quest in ipairs(GameConfig.QuestPool) do
		if quest.stat == stat then
			return true
		end
	end
	return false
end

return Goals
