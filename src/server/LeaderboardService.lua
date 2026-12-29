--!nocheck
-- src/server/LeaderboardService.lua
-- Fastest race times for each map and race type. One best time per player.
-- Uses a DataStore when it is available and falls back to session memory.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)

local LeaderboardService = {}

local store = nil
local storeOk = false
local cache = {}   -- [key] = ranked list
local loaded = {}  -- [key] = true once a DataStore read was tried

do
	local ok, result = pcall(function()
		local s = DataStoreService:GetDataStore(GameConfig.RaceLeaderboardStore)
		s:GetAsync("__probe__")
		return s
	end)
	if ok and result then
		store = result
		storeOk = true
	else
		warn("[Leaderboard] Race time DataStore is not available. Race boards use session memory only.")
	end
end

local function keyFor(mapId, typeId)
	return tostring(mapId) .. "_" .. tostring(typeId)
end

local function cleanList(list)
	local out = {}
	if type(list) ~= "table" then
		return out
	end
	for _, entry in ipairs(list) do
		if type(entry) == "table" and type(entry.timeMs) == "number" and entry.timeMs > 0 and entry.name ~= nil then
			out[#out + 1] = {
				userId = math.floor(tonumber(entry.userId) or 0),
				name = tostring(entry.name),
				timeMs = math.floor(entry.timeMs),
				at = math.floor(tonumber(entry.at) or 0),
			}
		end
	end
	return out
end

-- Sort fastest first, keep one entry per player, trim to the configured size.
local function rank(list)
	table.sort(list, function(a, b)
		if a.timeMs == b.timeMs then
			return (a.at or 0) < (b.at or 0)
		end
		return a.timeMs < b.timeMs
	end)
	local seen = {}
	local out = {}
	for _, entry in ipairs(list) do
		local id = entry.userId or 0
		if id == 0 or not seen[id] then
			seen[id] = true
			out[#out + 1] = entry
			if #out >= GameConfig.RaceLeaderboardSize then
				break
			end
		end
	end
	return out
end

-- Read one board from the DataStore the first time it is needed.
function LeaderboardService.Load(mapId, typeId)
	local key = keyFor(mapId, typeId)
	if loaded[key] then
		return cache[key] or {}
	end
	if not storeOk then
		loaded[key] = true
		cache[key] = cache[key] or {}
		return cache[key]
	end
	local ok, data = pcall(function()
		return store:GetAsync(key)
	end)
	if ok then
		local list = cleanList(data)
		-- Keep entries that were submitted while the read was in flight.
		for _, entry in ipairs(cache[key] or {}) do
			list[#list + 1] = entry
		end
		cache[key] = rank(list)
		loaded[key] = true
	end
	return cache[key] or {}
end

local function saveEntry(key, entry)
	if not storeOk then
		return
	end
	pcall(function()
		local ok, result = pcall(function()
			return store:UpdateAsync(key, function(old)
				local list = cleanList(old)
				list[#list + 1] = entry
				return rank(list)
			end)
		end)
		if ok and type(result) == "table" then
			local merged = cleanList(result)
			for _, newer in ipairs(cache[key] or {}) do
				merged[#merged + 1] = newer
			end
			cache[key] = rank(merged)
		end
	end)
end

-- Add a finished race time. Only call when the player really reached the finish.
function LeaderboardService.Submit(player, mapId, typeId, timeMs)
	if not player or not GameConfig.Maps[mapId] or not GameConfig.RaceTypes[typeId] then
		return
	end
	local ms = math.floor(tonumber(timeMs) or 0)
	if ms < 200 or ms > 600000 then
		return
	end
	local key = keyFor(mapId, typeId)
	local base = LeaderboardService.Load(mapId, typeId)
	local list = {}
	for _, entry in ipairs(base) do
		list[#list + 1] = entry
	end
	local entry = {
		userId = player.UserId,
		name = tostring(player.DisplayName),
		timeMs = ms,
		at = os.time(),
	}
	list[#list + 1] = entry
	cache[key] = rank(list)
	loaded[key] = true
	task.spawn(saveEntry, key, entry)
end

-- All boards for one map: { [typeId] = { { userId, name, timeMs }, ... } }
function LeaderboardService.GetMap(mapId)
	local boards = {}
	for _, typeId in ipairs(GameConfig.RaceTypeOrder) do
		local list = LeaderboardService.Load(mapId, typeId)
		local copy = {}
		for index, entry in ipairs(list) do
			copy[index] = { userId = entry.userId, name = entry.name, timeMs = entry.timeMs }
		end
		boards[typeId] = copy
	end
	return boards
end

function LeaderboardService.Start()
	task.spawn(function()
		for _, mapId in ipairs(GameConfig.MapOrder) do
			for _, typeId in ipairs(GameConfig.RaceTypeOrder) do
				LeaderboardService.Load(mapId, typeId)
			end
		end
	end)
end

return LeaderboardService
