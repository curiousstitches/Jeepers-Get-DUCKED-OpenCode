--!nocheck
-- src/server/BreakableService.lua
-- Spawns themed breakables on every map and pays coins when a player breaks one.
-- Supports normal, strong and lucky blocks, combos, critical hits and Lucky Block duck drops.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local Util = require(Shared.Util)
local Goals = require(Shared.Goals)
local Profiles = require(script.Parent.Profiles)
local Stats = require(script.Parent.Stats)
local EggService = require(script.Parent.EggService)
local EventService = require(script.Parent.EventService)
local Remotes = require(script.Parent.Remotes)

local Fx = Remotes.event("Fx")
local Notice = Remotes.event("Notice")
local HatchResult = Remotes.event("HatchResult")

local BreakableService = {}
local rng = Random.new()
local nodes = {}
local lastHitAt = {}

local function color(hexValue)
	local r, g, b = Util.hex(hexValue)
	return Color3.fromRGB(r, g, b)
end

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

-- Same formula the map layout uses to keep breakables away from the stands.
local function spawnPosition(map, index)
	local count = math.max(1, map.breakable.count)
	local angle = ((index - 1) / count) * math.pi * 2 + 0.35 + (map.order - 1) * 0.17
	local radius = (index % 2 == 1) and 24 or 43
	local center = map.center
	return Vector3.new(center.x + math.cos(angle) * radius, center.y, center.z + math.sin(angle) * radius)
end

local function kindFor(map, index)
	local mix = (map.id == "cosmic_pond") and GameConfig.BreakableMixes.cosmic or GameConfig.BreakableMixes.default
	local kindId = mix[((index - 1) % #mix) + 1] or "normal"
	local kindDef = GameConfig.BreakableKinds[kindId] or GameConfig.BreakableKinds.normal
	return kindId, kindDef
end

-- Merge the map's base breakable stats with the kind (normal, strong, lucky).
local function resolveCfg(map, index)
	local base = map.breakable
	local kindId, kindDef = kindFor(map, index)
	local label
	if kindDef.label then
		label = kindDef.label
	elseif kindDef.name == "Strong" then
		label = "Strong " .. base.label
	else
		label = base.label
	end
	return kindId, {
		hp = math.max(1, math.floor(base.hp * (kindDef.hpMult or 1))),
		minCoins = math.max(1, math.floor(base.minCoins * (kindDef.coinMult or 1))),
		maxCoins = math.max(1, math.floor(base.maxCoins * (kindDef.coinMult or 1))),
		respawn = base.respawn,
		shape = kindDef.shape or base.shape,
		label = label,
		color = kindDef.color or base.color,
		accent = kindDef.accent or base.accent,
		sizeMult = kindDef.sizeMult or 1,
	}
end

local function updateNodeLabels(node)
	local ratio = math.clamp(node.hp / node.maxHp, 0, 1)
	node.hpLabel.Text = string.format("%d / %d", math.max(0, math.ceil(node.hp)), node.maxHp)
	node.barFill.Size = UDim2.new(ratio, 0, 1, 0)
end

local function setNodeVisible(node, visible)
	node.basePart.Transparency = visible and 0 or 1
	node.topPart.Transparency = visible and 0 or 1
	node.prompt.Enabled = visible
	node.billboard.Enabled = visible
end

local function createNode(map, index, key, folder)
	local kindId, cfg = resolveCfg(map, index)
	local basePos = spawnPosition(map, index)
	local isBall = cfg.shape == "Ball"
	local scale = cfg.sizeMult or 1
	local baseSize = (isBall and Vector3.new(4.8, 4.4, 4.8) or Vector3.new(4.6, 4.0, 4.6)) * scale
	local baseY = basePos.Y + (isBall and 2.3 or 2.1) * scale

	local model = Instance.new("Model")
	model.Name = string.format("%s_Breakable_%d_%s", map.id, index, kindId)

	local basePart = Instance.new("Part")
	basePart.Name = "Base"
	basePart.Anchored = true
	basePart.CanCollide = false
	basePart.CanTouch = false
	basePart.Size = baseSize
	basePart.Position = basePos + Vector3.new(0, baseY - basePos.Y, 0)
	basePart.Color = color(cfg.color)
	basePart.Material = (kindId == "strong") and Enum.Material.Metal or Enum.Material.SmoothPlastic
	basePart.TopSurface = Enum.SurfaceType.Smooth
	basePart.BottomSurface = Enum.SurfaceType.Smooth
	if isBall then
		basePart.Shape = Enum.PartType.Ball
	end
	basePart.Parent = model

	local topPart = Instance.new("Part")
	topPart.Name = "Top"
	topPart.Anchored = true
	topPart.CanCollide = false
	topPart.CanTouch = false
	topPart.Color = color(cfg.accent)
	topPart.Material = Enum.Material.SmoothPlastic
	topPart.TopSurface = Enum.SurfaceType.Smooth
	topPart.BottomSurface = Enum.SurfaceType.Smooth
	if isBall then
		topPart.Shape = Enum.PartType.Ball
		topPart.Size = Vector3.new(2.2, 1.9, 2.2) * scale
		topPart.Position = basePart.Position + Vector3.new(0, 1.5 * scale, 0)
	else
		topPart.Size = Vector3.new(baseSize.X + 0.2, 0.5, baseSize.Z + 0.2)
		topPart.Position = basePart.Position + Vector3.new(0, baseSize.Y / 2 + 0.15, 0)
	end
	topPart.Parent = model

	local bb = Instance.new("BillboardGui")
	bb.Name = "HealthBar"
	bb.Size = UDim2.fromOffset(170, 48)
	bb.StudsOffset = Vector3.new(0, (baseSize.Y / 2) + (isBall and 1.4 or 2.6), 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 75
	bb.Parent = basePart

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Label"
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 18)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 15
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.fromRGB(246, 251, 255)
	nameLabel.TextStrokeTransparency = 0.35
	nameLabel.TextStrokeColor3 = Color3.fromRGB(10, 20, 35)
	nameLabel.Text = cfg.label
	nameLabel.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Name = "BarBackground"
	barBg.Position = UDim2.new(0, 6, 0, 22)
	barBg.Size = UDim2.new(1, -12, 0, 16)
	barBg.BackgroundColor3 = Color3.fromRGB(12, 24, 38)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 8)
	bgCorner.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.Name = "Fill"
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = color(cfg.accent)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 8)
	fillCorner.Parent = barFill

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Name = "HP"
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
	prompt.ActionText = "Break"
	prompt.ObjectText = cfg.label
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("PromptKind", "Breakable")
	prompt:SetAttribute("BreakKey", key)
	prompt.Parent = basePart

	model.PrimaryPart = basePart
	model.Parent = folder

	local node = {
		key = key,
		mapId = map.id,
		index = index,
		kind = kindId,
		cfg = cfg,
		model = model,
		basePart = basePart,
		topPart = topPart,
		prompt = prompt,
		billboard = bb,
		hpLabel = hpLabel,
		barFill = barFill,
		hp = cfg.hp,
		maxHp = cfg.hp,
		alive = true,
	}
	updateNodeLabels(node)
	return node
end

local function resetNode(node)
	node.hp = node.maxHp
	node.alive = true
	updateNodeLabels(node)
	setNodeVisible(node, true)
end

local function scheduleRespawn(node)
	task.delay(node.cfg.respawn, function()
		if nodes[node.key] == node then
			resetNode(node)
		end
	end)
end

function BreakableService.Start()
	local existing = Workspace:FindFirstChild("Breakables")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Breakables"
	folder.Parent = Workspace
	nodes = {}

	for _, mapId in ipairs(GameConfig.MapOrder) do
		local map = GameConfig.Maps[mapId]
		if map then
			for index = 1, map.breakable.count do
				local key = mapId .. ":" .. tostring(index)
				local node = createNode(map, index, key, folder)
				nodes[key] = node
			end
		end
	end
end

function BreakableService.OnPrompt(prompt, player)
	local key = prompt:GetAttribute("BreakKey")
	if type(key) ~= "string" then
		return
	end
	local node = nodes[key]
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
	if profile.currentMap ~= node.mapId then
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
	if (root.Position - node.basePart.Position).Magnitude > 15 then
		return
	end

	local stats = Profiles.GetStats(player)
	if not stats then
		return
	end

	-- Critical hits: base chance plus rebirth tier bonus.
	local crit = rng:NextNumber() < (stats.critChance or 0)
	local critPower = stats.critMult or GameConfig.Breakables.critPower
	local damage = stats.hitPower * (crit and critPower or 1)
	node.hp -= damage
	if crit then
		profile.stats.crits = (profile.stats.crits or 0) + 1
		Goals.addQuestProgress(profile, "crits", 1)
	end
	if node.hp > 0 then
		updateNodeLabels(node)
		Fx:FireClient(player, {
			kind = crit and "Crit" or "Hit",
			position = node.basePart.Position,
			mapId = node.mapId,
			damage = damage,
		})
		if crit then
			Profiles.PushStats(player)
		end
		return
	end

	-- Broken!
	node.alive = false
	node.hp = 0
	updateNodeLabels(node)
	setNodeVisible(node, false)
	local breakPosition = node.basePart.Position

	-- Combo: each break inside the window raises the coin bonus, up to comboMax.
	local comboWindow = stats.comboWindow or GameConfig.Breakables.comboWindow
	local comboStep = stats.comboStep or GameConfig.Breakables.comboStep
	local comboMax = stats.comboMax or GameConfig.Breakables.comboMax
	local combo = 0
	if profile._comboUntil and now < profile._comboUntil then
		combo = profile._combo or 0
	end
	combo = math.min(combo + 1, comboMax)
	profile._combo = combo
	profile._comboUntil = now + comboWindow
	profile.stats.maxCombo = math.max(profile.stats.maxCombo or 0, combo)
	Goals.addQuestProgress(profile, "maxCombo", combo, "max")
	local comboMult = 1 + (combo - 1) * comboStep

	profile.stats.breakablesBroken = (profile.stats.breakablesBroken or 0) + 1
	Goals.addQuestProgress(profile, "breakables", 1)

	local nodeKind = node.kind
	local luckyDuck = nil
	if nodeKind == "lucky" then
		profile.stats.luckyBroken = (profile.stats.luckyBroken or 0) + 1
		Goals.addQuestProgress(profile, "luckyBroken", 1)
		if rng:NextNumber() < (stats.luckyDuckChance or 0) then
			luckyDuck = EggService.GrantLuckyDuck(player, node.mapId)
		end
	end

	local gain = 0
	if luckyDuck then
		-- The duck is the prize. No coins for this break.
		gain = 0
	else
		local baseCoins = rng:NextInteger(node.cfg.minCoins, node.cfg.maxCoins)
		if nodeKind == "lucky" then
			baseCoins = math.floor(baseCoins * (stats.luckyBlockCoinMult or GameConfig.Breakables.luckyBlockCoinMult))
		end
		local raw = Stats.coinGain(baseCoins, stats) * comboMult * EventService.GetCoinMult()
		gain = math.max(1, math.floor(raw + 0.0001))
		profile.coins += gain
		profile.stats.coinsEarned = (profile.stats.coinsEarned or 0) + gain
		Goals.addQuestProgress(profile, "coinsEarned", gain)
	end

	Profiles.PushStats(player)
	if luckyDuck then
		Profiles.PushCollection(player)
		HatchResult:FireClient(player, {
			duckId = luckyDuck.duckId,
			isNew = luckyDuck.isNew,
			count = luckyDuck.count,
			eggId = nil,
			eggName = "Lucky Block",
			source = "lucky",
			silent = false,
			paid = false,
		})
		notice(player, "Lucky Block duck! You found " .. (luckyDuck.isNew and "a NEW duck!" or "another duck!"), "good")
	end

	Fx:FireClient(player, {
		kind = "Break",
		position = breakPosition,
		mapId = node.mapId,
		amount = gain,
		accentHex = node.cfg.accent,
		combo = combo,
		crit = crit,
		critKill = crit,
		breakKind = nodeKind,
		luckyDuck = luckyDuck ~= nil,
	})
	scheduleRespawn(node)
end

return BreakableService
