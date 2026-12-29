--!nocheck
-- src/server/EventService.lua
-- Timed world events: Golden Duck, Coin Rush and Jeep Rally Rush.
-- One event runs at a time on a server timer. Starts and ends are announced in
-- chat and sent to the HUD through the WorldEvent remote.

local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Util = require(Shared.Util)
local Goals = require(Shared.Goals)
local Profiles = require(script.Parent.Profiles)
local Stats = require(script.Parent.Stats)
local Remotes = require(script.Parent.Remotes)

local WorldEvent = Remotes.event("WorldEvent")
local Fx = Remotes.event("Fx")
local Notice = Remotes.event("Notice")

local EventService = {}
local rng = Random.new()
local lastHitAt = {}
local active = { id = nil, def = nil, startedAt = 0, endsAt = 0 }
local nodes = {} -- [mapId] = golden duck node
local folder = nil

local function color(hexValue)
	local r, g, b = Util.hex(hexValue)
	return Color3.fromRGB(r, g, b)
end

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

-- System message in the Roblox chat. Silently skipped if chat is not ready.
local function chat(text)
	pcall(function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		if not channels then
			local ok, value = pcall(function()
				return TextChatService.TextChannels
			end)
			channels = ok and value or nil
		end
		if not channels then
			return
		end
		local channel = channels:FindFirstChild(GameConfig.Events.announceChannel)
		if not channel then
			for _, child in ipairs(channels:GetChildren()) do
				if child:IsA("TextChannel") then
					channel = child
					break
				end
			end
		end
		if channel and channel:IsA("TextChannel") then
			channel:DisplaySystemMessage("[EVENT] " .. text)
		end
	end)
end

local function addPart(model, name, size, position, hex, material, shape, orientation)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Size = size
	p.Position = position
	p.Color = color(hex)
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	if orientation then
		p.Orientation = orientation
	end
	p.Parent = model
	return p
end

local function updateGoldenLabels(node)
	local ratio = math.clamp(node.hp / node.maxHp, 0, 1)
	node.hpLabel.Text = string.format("%d / %d", math.max(0, math.ceil(node.hp)), node.maxHp)
	node.barFill.Size = UDim2.new(ratio, 0, 1, 0)
end

local GOLD = 0xFFD23F

local function buildGoldenDuck(map, mapId)
	local cfg = GameConfig.Events.goldenDuck
	local center = map.center
	local offset = cfg.offset
	local basePos = Vector3.new(center.x + offset.x, center.y, center.z + offset.z)
	local hp = cfg.hpByMap[mapId] or 100

	local model = Instance.new("Model")
	model.Name = "GoldenDuck_" .. mapId

	addPart(model, "Body", Vector3.new(5.2, 4.6, 5.2), basePos + Vector3.new(0, 2.6, 0), GOLD, Enum.Material.Metal, Enum.PartType.Ball)
	local head = addPart(model, "Head", Vector3.new(3.4, 3.4, 3.4), basePos + Vector3.new(0, 4.7, 0.9), GOLD, Enum.Material.Metal, Enum.PartType.Ball)
	addPart(model, "Beak", Vector3.new(1.5, 0.55, 1.1), basePos + Vector3.new(0, 4.45, 2.9), 0xFF8A2B, Enum.Material.SmoothPlastic)
	addPart(model, "WingL", Vector3.new(1.1, 1.9, 2.6), basePos + Vector3.new(-2.5, 2.9, -0.1), 0xFFE27A, Enum.Material.Metal, nil, Vector3.new(0, 0, 14))
	addPart(model, "WingR", Vector3.new(1.1, 1.9, 2.6), basePos + Vector3.new(2.5, 2.9, -0.1), 0xFFE27A, Enum.Material.Metal, nil, Vector3.new(0, 0, -14))
	addPart(model, "EyeL", Vector3.new(0.42, 0.42, 0.42), basePos + Vector3.new(-0.65, 5.0, 2.42), 0x13202E, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	addPart(model, "EyeR", Vector3.new(0.42, 0.42, 0.42), basePos + Vector3.new(0.65, 5.0, 2.42), 0x13202E, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	for index = -1, 1 do
		addPart(model, "Crown" .. tostring(index + 2), Vector3.new(0.55, 1.25, 0.55), basePos + Vector3.new(index * 0.85, 6.8, 0.6), index == 0 and 0xFFF6C2 or GOLD, Enum.Material.Neon)
	end
	addPart(model, "Pedestal", Vector3.new(8, 0.4, 8), basePos + Vector3.new(0, 0.2, 0), 0xFFE27A, Enum.Material.Neon)

	local basePart = head
	basePart.CanCollide = false

	local bb = Instance.new("BillboardGui")
	bb.Name = "GoldenDuckBar"
	bb.Size = UDim2.fromOffset(220, 62)
	bb.StudsOffset = Vector3.new(0, 2.8, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 150
	bb.Parent = basePart

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 22)
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 226, 122)
	title.TextStrokeTransparency = 0.25
	title.TextStrokeColor3 = Color3.fromRGB(10, 20, 35)
	title.Text = "GOLDEN DUCK"
	title.Parent = bb

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.new(0, 0, 0, 22)
	sub.Size = UDim2.new(1, 0, 0, 16)
	sub.Font = Enum.Font.GothamBold
	sub.TextSize = 12
	sub.TextColor3 = Color3.fromRGB(246, 251, 255)
	sub.TextStrokeTransparency = 0.35
	sub.TextStrokeColor3 = Color3.fromRGB(10, 20, 35)
	sub.Text = "Break for " .. Util.fmt(cfg.coinsByMap[mapId] or 0) .. " coins!"
	sub.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Position = UDim2.new(0, 8, 0, 40)
	barBg.Size = UDim2.new(1, -16, 0, 16)
	barBg.BackgroundColor3 = Color3.fromRGB(12, 24, 38)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 8)
	bgCorner.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.Name = "Fill"
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(255, 210, 63)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 8)
	fillCorner.Parent = barFill

	local hpLabel = Instance.new("TextLabel")
	hpLabel.BackgroundTransparency = 1
	hpLabel.Size = UDim2.fromScale(1, 1)
	hpLabel.Font = Enum.Font.GothamBold
	hpLabel.TextScaled = true
	hpLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpLabel.TextStrokeTransparency = 0.25
	hpLabel.TextStrokeColor3 = Color3.fromRGB(10, 20, 35)
	hpLabel.ZIndex = 3
	hpLabel.Parent = barBg

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Break Golden Duck"
	prompt.ObjectText = "Golden Duck - " .. map.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("PromptKind", "GoldenDuck")
	prompt:SetAttribute("GoldenMap", mapId)
	prompt.Parent = basePart

	model.PrimaryPart = basePart
	model.Parent = folder

	local node = {
		mapId = mapId,
		model = model,
		basePart = basePart,
		prompt = prompt,
		billboard = bb,
		hpLabel = hpLabel,
		barFill = barFill,
		hp = hp,
		maxHp = hp,
		alive = true,
	}
	updateGoldenLabels(node)
	return node
end

local function clearGoldenNodes()
	for mapId, node in pairs(nodes) do
		if node.model and node.model.Parent then
			node.model:Destroy()
		end
		nodes[mapId] = nil
	end
end

local function spawnGoldenDucks()
	clearGoldenNodes()
	if not folder or not folder.Parent then
		folder = Workspace:FindFirstChild("WorldEvents")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "WorldEvents"
			folder.Parent = Workspace
		end
	end
	for _, mapId in ipairs(GameConfig.MapOrder) do
		local map = GameConfig.Maps[mapId]
		if map then
			nodes[mapId] = buildGoldenDuck(map, mapId)
		end
	end
end

local function payload()
	if not active.def then
		return { active = false }
	end
	local def = active.def
	return {
		active = true,
		id = def.id,
		name = def.name,
		short = def.short,
		blurb = def.blurb,
		color = def.color,
		startedAt = active.startedAt,
		endsAt = active.endsAt,
		duration = def.duration,
		coinMult = def.coinMult or 1,
		racePrizeMult = def.racePrizeMult or 1,
	}
end

local function broadcast()
	local data = payload()
	for _, player in ipairs(Players:GetPlayers()) do
		WorldEvent:FireClient(player, data)
	end
end

function EventService.SendState(player)
	WorldEvent:FireClient(player, payload())
end

function EventService.GetCoinMult()
	if active.def and active.def.coinMult then
		return active.def.coinMult
	end
	return 1
end

function EventService.GetRaceMult()
	if active.def and active.def.racePrizeMult then
		return active.def.racePrizeMult
	end
	return 1
end

function EventService.GetActiveId()
	return active.id
end

-- Break a Golden Duck. The server checks the event, map, distance and cooldown.
function EventService.HitGolden(player, mapId)
	if active.id ~= "golden_duck" or type(mapId) ~= "string" then
		return
	end
	local node = nodes[mapId]
	if not node or not node.alive then
		return
	end
	if player:GetAttribute("Racing") == true then
		return
	end
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	if profile.currentMap ~= mapId then
		return
	end

	local now = os.clock()
	local last = lastHitAt[player] or 0
	if now - last < 0.22 then
		return
	end
	lastHitAt[player] = now

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if (root.Position - node.basePart.Position).Magnitude > 16 then
		return
	end

	local stats = Profiles.GetStats(player)
	if not stats then
		return
	end

	local crit = rng:NextNumber() < (stats.critChance or 0)
	local damage = stats.hitPower * (crit and (stats.critMult or GameConfig.Breakables.critPower) or 1)
	local hitPosition = node.basePart.Position
	node.hp -= damage
	if node.hp > 0 then
		updateGoldenLabels(node)
		Fx:FireClient(player, { kind = crit and "Crit" or "Hit", position = hitPosition, mapId = mapId })
		if crit then
			profile.stats.crits = (profile.stats.crits or 0) + 1
			Goals.addQuestProgress(profile, "crits", 1)
			Profiles.PushStats(player)
		end
		return
	end

	-- Broken! The Golden Duck vanishes for the rest of this event.
	node.alive = false
	node.hp = 0
	updateGoldenLabels(node)
	if node.model and node.model.Parent then
		node.model:Destroy()
	end
	nodes[mapId] = nil

	local baseCoins = GameConfig.Events.goldenDuck.coinsByMap[mapId] or 1000
	local gain = math.max(1, math.floor(Stats.coinGain(baseCoins, stats) * (stats.goldenBonus or 1)))
	profile.coins += gain
	profile.stats.goldenDucks = (profile.stats.goldenDucks or 0) + 1
	Goals.addQuestProgress(profile, "goldenDucks", 1)
	Profiles.PushStats(player)

	local mapName = GameConfig.Maps[mapId] and GameConfig.Maps[mapId].name or mapId
	Fx:FireClient(player, {
		kind = "Break",
		position = hitPosition,
		mapId = mapId,
		amount = gain,
		accentHex = GOLD,
		golden = true,
		crit = crit,
	})
	notice(player, ("You broke the Golden Duck on %s! +%s coins!"):format(mapName, Util.fmt(gain)), "good")
	chat(("%s broke the Golden Duck on %s and won %s coins!"):format(player.DisplayName, mapName, Util.fmt(gain)))
	task.spawn(Profiles.Save, player)
end

local function startEvent(eventId)
	local def = GameConfig.Events.types[eventId]
	if not def then
		return
	end
	active.id = eventId
	active.def = def
	active.startedAt = os.time()
	active.endsAt = active.startedAt + def.duration
	if eventId == "golden_duck" then
		spawnGoldenDucks()
	end
	broadcast()
	chat(def.chat)
end

local function stopEvent()
	if not active.id then
		return
	end
	clearGoldenNodes()
	active.id = nil
	active.def = nil
	active.startedAt = 0
	active.endsAt = 0
	broadcast()
end

function EventService.Start()
	local existing = Workspace:FindFirstChild("WorldEvents")
	if existing then
		existing:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "WorldEvents"
	folder.Parent = Workspace

	task.spawn(function()
		local cfg = GameConfig.Events
		task.wait(cfg.firstDelay)
		local order = cfg.order
		local index = rng:NextInteger(1, #order)
		while true do
			if #Players:GetPlayers() > 0 then
				local eventId = order[((index - 1) % #order) + 1]
				index += 1
				local def = cfg.types[eventId]
				if def then
					startEvent(eventId)
					task.wait(def.duration)
					stopEvent()
				end
			end
			task.wait(cfg.gap)
		end
	end)
end

return EventService
