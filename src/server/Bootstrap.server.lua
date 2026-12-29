--!nocheck
-- src/server/Bootstrap.server.lua
-- Boots every server system in a safe order and routes client requests.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Util = require(Shared.Util)

local Remotes = require(script.Parent.Remotes)
local Profiles = require(script.Parent.Profiles)
local MapService = require(script.Parent.MapService)
local BreakableService = require(script.Parent.BreakableService)
local RaceService = require(script.Parent.RaceService)
local PetService = require(script.Parent.PetService)
local JeepService = require(script.Parent.JeepService)
local EggService = require(script.Parent.EggService)
local IndexService = require(script.Parent.IndexService)
local ProgressionService = require(script.Parent.ProgressionService)
local ShopService = require(script.Parent.ShopService)
local AutoHatchService = require(script.Parent.AutoHatchService)
local GoalsService = require(script.Parent.GoalsService)
local SettingsService = require(script.Parent.SettingsService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local EventService = require(script.Parent.EventService)

-- 1) Create every remote before any player can join.
local Request = Remotes.event("Request")
for _, name in ipairs({ "State", "Collection", "Notice", "HatchResult", "HatchBatch", "Fx", "RaceUpdate", "WorldEvent", "RaceBoard" }) do
	Remotes.event(name)
end
local RaceBoard = Remotes.event("RaceBoard")
local Notice = Remotes.event("Notice")

-- 2) Remove Studio template parts. The maps are built by code.
pcall(function()
	for _, name in ipairs({ "Baseplate", "SpawnLocation" }) do
		local existing = Workspace:FindFirstChild(name)
		if existing then
			existing:Destroy()
		end
	end
end)

-- 3) A bright, friendly look.
pcall(function()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(120, 128, 142)
	Lighting.OutdoorAmbient = Color3.fromRGB(158, 168, 184)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.35
end)

-- 4) Start data and build the world.
Profiles.Start()
MapService.BuildAll()
MapService.Start()
BreakableService.Start()
RaceService.Start()
EventService.Start()
LeaderboardService.Start()
ShopService.Start()
AutoHatchService.Start()

-- 5) Client request routing.
local function sendNotice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

local function toggleAutoHatch(player)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	local passes = Profiles.GetPasses(player)
	if not passes.auto_hatch then
		sendNotice(player, "Auto-Hatch needs the Auto-Hatch game pass.", "warn")
		return
	end
	profile.autoHatch = not profile.autoHatch
	Profiles.PushStats(player)
	sendNotice(player, profile.autoHatch and "Auto-Hatch is ON." or "Auto-Hatch is OFF.", "good")
end

local handlers = {
	Hello = function(player)
		task.spawn(function()
			local profile = Profiles.WaitFor(player)
			if profile then
				Profiles.RefreshPasses(player, true)
				Profiles.RefreshPolicy(player)
				Profiles.PushAll(player)
				EventService.SendState(player)
			end
		end)
	end,
	HatchEgg = function(player, args)
		if type(args.eggId) == "string" then
			EggService.Hatch(player, args.eggId, { source = "request" })
		end
	end,
	HatchBatch = function(player, args)
		EggService.HatchBatch(player, args.eggId, args.count)
	end,
	EquipDuck = function(player, args)
		PetService.Equip(player, args.duckId)
	end,
	UnequipDuck = function(player, args)
		PetService.Unequip(player, args.duckId)
	end,
	EquipBest = function(player)
		PetService.EquipBest(player)
	end,
	BuyJeep = function(player, args)
		JeepService.Buy(player, args.jeepId)
	end,
	EquipJeep = function(player, args)
		JeepService.Equip(player, args.jeepId)
	end,
	UnequipJeep = function(player)
		JeepService.Unequip(player)
	end,
	UnlockMap = function(player, args)
		MapService.UnlockMap(player, args.mapId)
	end,
	TravelMap = function(player, args)
		MapService.TravelMap(player, args.mapId)
	end,
	BuyUpgrade = function(player, args)
		ProgressionService.BuyUpgrade(player, args.upgradeId)
	end,
	Rebirth = function(player)
		ProgressionService.Rebirth(player)
	end,
	ClaimIndex = function(player, args)
		IndexService.Claim(player, args.count)
	end,
	RaceStart = function(player, args)
		RaceService.StartRace(player, args.type)
	end,
	RaceBoost = function(player)
		RaceService.Boost(player)
	end,
	RaceBoard = function(player, args)
		local mapId = args.mapId
		if type(mapId) ~= "string" or not GameConfig.Maps[mapId] then
			return
		end
		RaceBoard:FireClient(player, { mapId = mapId, boards = LeaderboardService.GetMap(mapId) })
	end,
	ClaimDaily = function(player)
		GoalsService.ClaimDaily(player)
	end,
	ClaimQuest = function(player, args)
		GoalsService.ClaimQuest(player, args.questId)
	end,
	ClaimAchievement = function(player, args)
		GoalsService.ClaimAchievement(player, args.achievementId)
	end,
	UpdateSetting = function(player, args)
		SettingsService.Update(player, args.key, args.value)
	end,
	ToggleAutoHatch = function(player)
		toggleAutoHatch(player)
	end,
	TestPurchase = function(player, args)
		ShopService.DevPurchase(player, args.key)
	end,
	RedeemPass = function(player, args)
		ShopService.RedeemPass(player, args.key)
	end,
	RefreshPasses = function(player)
		if Profiles.Get(player) then
			Profiles.RefreshPasses(player, true)
			Profiles.PushStats(player)
		end
	end,
}

local lastRequestAt = {}

Request.OnServerEvent:Connect(function(player, action, args)
	if type(action) ~= "string" then
		return
	end
	local handler = handlers[action]
	if not handler then
		return
	end

	local now = os.clock()
	local last = lastRequestAt[player] or 0
	if now - last < 0.03 then
		return
	end
	lastRequestAt[player] = now

	if type(args) ~= "table" then
		args = {}
	end
	local ok, err = pcall(handler, player, args)
	if not ok then
		warn(("[Request] %s failed for %s: %s"):format(action, player.Name, tostring(err)))
		if GameConfig.DEV_MODE then
			sendNotice(player, "Server test error: " .. tostring(err), "error")
		else
			sendNotice(player, "Something went wrong. Please try again.", "error")
		end
	end
end)

-- 6) World prompts: egg stands, breakables and race boards.
ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	local kind = prompt:GetAttribute("PromptKind")
	if kind == "Egg" then
		EggService.OnPrompt(prompt, player)
	elseif kind == "Breakable" then
		BreakableService.OnPrompt(prompt, player)
	elseif kind == "Race" then
		RaceService.OnPrompt(prompt, player)
	elseif kind == "GoldenDuck" then
		local mapId = prompt:GetAttribute("GoldenMap")
		if type(mapId) == "string" then
			EventService.HitGolden(player, mapId)
		end
	end
end)

print(("[%s] server online | %d maps | %d breakables"):format(
	GameConfig.GameName,
	#GameConfig.MapOrder,
	(function()
		local total = 0
		for _, mapId in ipairs(GameConfig.MapOrder) do
			total += GameConfig.Maps[mapId].breakable.count
		end
		return total
	end)()
))
