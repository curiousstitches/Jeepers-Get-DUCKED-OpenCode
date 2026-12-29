--!nocheck
-- src/server/MapService.lua
-- Builds the five themed map zones and moves players between unlocked maps.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DuckCatalog = require(Shared.DuckCatalog)
local Util = require(Shared.Util)
local Profiles = require(script.Parent.Profiles)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")

local MapService = {}
local mapsFolder = nil
local spawns = {}
local mapRoots = {}

local MAP_MATERIALS = {
	pond_park = Enum.Material.Grass,
	bubble_bay = Enum.Material.Sand,
	mud_rally = Enum.Material.Ground,
	neon_speedway = Enum.Material.SmoothPlastic,
	cosmic_pond = Enum.Material.Slate,
}

local function color(hexValue)
	local r, g, b = Util.hex(hexValue)
	return Color3.fromRGB(r, g, b)
end

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	for key, value in pairs(props) do
		if key ~= "Parent" then
			p[key] = value
		end
	end
	p.Parent = parent
	return p
end

local function flatDisc(parent, position, thickness, diameter, discColor, material, transparency)
	return part(parent, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness, diameter, diameter),
		Orientation = Vector3.new(0, 0, 90),
		Position = position,
		Color = discColor,
		Material = material or Enum.Material.SmoothPlastic,
		Transparency = transparency or 0,
	})
end

local function addBillboard(parentPart, width, height, offsetY, title, subtitle, titleColor, subtitleColor)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sign"
	bb.Size = UDim2.fromOffset(width, height)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 140
	bb.Parent = parentPart

	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.new(1, 0, 0.58, 0)
	titleLabel.Font = Enum.Font.GothamBlack
	titleLabel.TextScaled = true
	titleLabel.TextColor3 = titleColor
	titleLabel.TextStrokeTransparency = 0.35
	titleLabel.TextStrokeColor3 = Color3.fromRGB(10, 20, 35)
	titleLabel.Text = title
	titleLabel.Parent = bb

	local subLabel = Instance.new("TextLabel")
	subLabel.BackgroundTransparency = 1
	subLabel.Position = UDim2.new(0, 0, 0.58, 0)
	subLabel.Size = UDim2.new(1, 0, 0.42, 0)
	subLabel.Font = Enum.Font.GothamBold
	subLabel.TextScaled = true
	subLabel.TextColor3 = subtitleColor or Color3.fromRGB(246, 251, 255)
	subLabel.TextStrokeTransparency = 0.35
	subLabel.TextStrokeColor3 = Color3.fromRGB(10, 20, 35)
	subLabel.Text = subtitle
	subLabel.Parent = bb
	return bb
end

local function makePrompt(parentPart, actionText, objectText, kind, attributes, distance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = distance or 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("PromptKind", kind)
	for key, value in pairs(attributes or {}) do
		prompt:SetAttribute(key, value)
	end
	prompt.Parent = parentPart
	return prompt
end

local function addTree(root, basePos, leafColor)
	part(root, {
		Name = "TreeTrunk",
		Size = Vector3.new(1.3, 5, 1.3),
		Position = basePos + Vector3.new(0, 2.5, 0),
		Color = Color3.fromRGB(122, 82, 51),
		Material = Enum.Material.Wood,
	})
	part(root, {
		Name = "TreeLeaves",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(5.4, 4.8, 5.4),
		Position = basePos + Vector3.new(0, 6, 0),
		Color = leafColor,
		Material = Enum.Material.Grass,
	})
	part(root, {
		Name = "TreeLeavesTop",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(3.6, 3.2, 3.6),
		Position = basePos + Vector3.new(1.2, 7.5, 0.4),
		Color = leafColor,
		Material = Enum.Material.Grass,
	})
end

local function addFlower(root, position, petalColor)
	part(root, {
		Name = "Flower",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.9, 0.5, 0.9),
		Position = position,
		Color = petalColor,
		Material = Enum.Material.SmoothPlastic,
	})
end

local function addUmbrella(root, basePos, canopyColor)
	part(root, {
		Name = "UmbrellaPole",
		Size = Vector3.new(0.5, 8, 0.5),
		Position = basePos + Vector3.new(0, 4, 0),
		Color = Color3.fromRGB(246, 251, 255),
		Material = Enum.Material.SmoothPlastic,
	})
	part(root, {
		Name = "UmbrellaTop",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(6.4, 1.5, 6.4),
		Position = basePos + Vector3.new(0, 8.2, 0),
		Color = canopyColor,
		Material = Enum.Material.SmoothPlastic,
	})
end

local function addTireStack(root, basePos, tireColor)
	for level = 0, 2 do
		flatDisc(root, basePos + Vector3.new(0, 0.4 + level * 0.8, 0), 0.8, 4.2, tireColor, Enum.Material.SmoothPlastic)
	end
end

local function buildMap(map)
	local root = Instance.new("Model")
	root.Name = "Map_" .. map.id
	root.Parent = mapsFolder
	mapRoots[map.id] = root

	local c = Vector3.new(map.center.x, map.center.y, map.center.z)
	local half = map.platformHalf
	local theme = map.theme
	local baseColor = color(theme.base)
	local base2Color = color(theme.base2)
	local accentColor = color(theme.accent)
	local waterColor = color(theme.water)
	local propColor = color(theme.prop)

	-- Ground platform and low border walls.
	part(root, {
		Name = "Platform",
		Size = Vector3.new(half * 2, 4, half * 2),
		Position = c + Vector3.new(0, -2, 0),
		Color = baseColor,
		Material = MAP_MATERIALS[map.id] or Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	part(root, {
		Name = "CenterPad",
		Size = Vector3.new(28, 0.4, 26),
		Position = c + Vector3.new(0, 0.2, 0),
		Color = base2Color,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	part(root, {
		Name = "WallNorth",
		Size = Vector3.new(half * 2, 3, 2),
		Position = c + Vector3.new(0, 1.5, half - 1),
		Color = accentColor,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	part(root, {
		Name = "WallSouth",
		Size = Vector3.new(half * 2, 3, 2),
		Position = c + Vector3.new(0, 1.5, -(half - 1)),
		Color = accentColor,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	part(root, {
		Name = "WallEast",
		Size = Vector3.new(2, 3, half * 2 - 4),
		Position = c + Vector3.new(half - 1, 1.5, 0),
		Color = accentColor,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	part(root, {
		Name = "WallWest",
		Size = Vector3.new(2, 3, half * 2 - 4),
		Position = c + Vector3.new(-(half - 1), 1.5, 0),
		Color = accentColor,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})

	-- Spawn point.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn_" .. map.id
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = c + Vector3.new(0, 0.9, 0)
	spawn.Color = accentColor
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.BottomSurface = Enum.SurfaceType.Smooth
	spawn.Neutral = true
	spawn.Enabled = true
	spawn.Duration = 0
	spawn.AllowTeamChangeOnTouch = false
	spawn.CanCollide = true
	spawn.Parent = root
	spawns[map.id] = spawn

	-- Egg stand.
	local egg = DuckCatalog.EggById[map.eggId]
	local eggPos = c + Vector3.new(0, 0, 34)
	part(root, {
		Name = "EggPedestal",
		Size = Vector3.new(8, 1, 8),
		Position = eggPos + Vector3.new(0, 0.5, 0),
		Color = accentColor,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	part(root, {
		Name = "EggNest",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(7.6, 1.2, 7.6),
		Position = eggPos + Vector3.new(0, 1.2, 0),
		Color = base2Color,
		Material = Enum.Material.SmoothPlastic,
	})
	local eggPart = part(root, {
		Name = "Egg_" .. egg.id,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(4.4, 5.4, 4.4),
		Position = eggPos + Vector3.new(0, 4.0, 0),
		Color = Color3.fromRGB(255, 246, 232),
		Material = Enum.Material.SmoothPlastic,
	})
	part(root, {
		Name = "EggBand",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(4.55, 1.4, 4.55),
		Position = eggPos + Vector3.new(0, 4.0, 0),
		Color = waterColor,
		Material = Enum.Material.Neon,
	})
	addBillboard(eggPart, 260, 90, 4.6, egg.name, string.format("%s coins  |  Hatch here", Util.comma(egg.cost)), Color3.fromRGB(255, 246, 232), accentColor)
	makePrompt(eggPart, "Hatch Egg", string.format("%s - %s coins", egg.name, Util.comma(egg.cost)), "Egg", { EggId = egg.id }, 12)

	-- Race boards: one board per race type, in a row behind the spawn pad.
	local racePos = c + Vector3.new(0, 0, -36)
	for typeIndex, raceTypeId in ipairs(GameConfig.RaceTypeOrder) do
		local raceType = GameConfig.RaceTypes[raceTypeId]
		if raceType then
			local offsetX = (typeIndex - 2.5) * 8.6
			local boardPos = racePos + Vector3.new(offsetX, 0, 0)
			local typeColor = color(raceType.color)
			part(root, {
				Name = "RacePostL_" .. raceTypeId,
				Size = Vector3.new(0.6, 6.4, 0.6),
				Position = boardPos + Vector3.new(-3.4, 3.2, 0),
				Color = Color3.fromRGB(240, 245, 250),
				Material = Enum.Material.Metal,
			})
			part(root, {
				Name = "RacePostR_" .. raceTypeId,
				Size = Vector3.new(0.6, 6.4, 0.6),
				Position = boardPos + Vector3.new(3.4, 3.2, 0),
				Color = Color3.fromRGB(240, 245, 250),
				Material = Enum.Material.Metal,
			})
			local boardPart = part(root, {
				Name = "RaceBoard_" .. raceTypeId,
				Size = Vector3.new(7.4, 4.0, 0.8),
				Position = boardPos + Vector3.new(0, 5.8, 0),
				Color = Color3.fromRGB(20, 38, 58),
				Material = Enum.Material.SmoothPlastic,
			})
			part(root, {
				Name = "RaceBoardTop_" .. raceTypeId,
				Size = Vector3.new(7.7, 0.4, 1.0),
				Position = boardPos + Vector3.new(0, 7.9, 0),
				Color = typeColor,
				Material = Enum.Material.Neon,
			})
			addBillboard(
				boardPart,
				220,
				84,
				0.2,
				raceType.name,
				string.format("%d units%s  |  Tap here", raceType.distance, raceType.requiresJeep and " | Jeep only" or ""),
				typeColor,
				Color3.fromRGB(246, 251, 255)
			)
			makePrompt(boardPart, "Start Race", map.name .. " - " .. raceType.name, "Race", { RaceType = raceType.id }, 11)
		end
	end

	-- Themed decoration.
	if map.id == "pond_park" then
		addTree(root, c + Vector3.new(-45, 0, 41), base2Color)
		addTree(root, c + Vector3.new(45, 0, 41), base2Color)
		addTree(root, c + Vector3.new(-45, 0, -41), base2Color)
		addTree(root, c + Vector3.new(45, 0, -41), base2Color)
		addTree(root, c + Vector3.new(-49, 0, 2), base2Color)
		addTree(root, c + Vector3.new(49, 0, 2), base2Color)
		flatDisc(root, c + Vector3.new(-27, 0.14, 15), 0.3, 21, waterColor, Enum.Material.Glass, 0.15)
		for _, pad in ipairs({ { -31, 12, 3.8 }, { -23, 18, 3.0 }, { -28, 8, 2.6 } }) do
			flatDisc(root, c + Vector3.new(pad[1], 0.34, pad[2]), 0.12, pad[3], Color3.fromRGB(76, 175, 90), Enum.Material.Grass, 0)
		end
		addFlower(root, c + Vector3.new(-31, 0.55, 12), Color3.fromRGB(255, 143, 199))
		addFlower(root, c + Vector3.new(-23, 0.55, 18), Color3.fromRGB(255, 210, 63))
		addFlower(root, c + Vector3.new(19, 0.35, 21), Color3.fromRGB(255, 143, 199))
		addFlower(root, c + Vector3.new(24, 0.35, 12), Color3.fromRGB(255, 255, 255))
	elseif map.id == "bubble_bay" then
		addUmbrella(root, c + Vector3.new(-41, 0, 32), accentColor)
		addUmbrella(root, c + Vector3.new(41, 0, 32), waterColor)
		addUmbrella(root, c + Vector3.new(-41, 0, -32), waterColor)
		addUmbrella(root, c + Vector3.new(41, 0, -32), accentColor)
		part(root, { Name = "TowelA", Size = Vector3.new(3.6, 0.18, 6.4), Position = c + Vector3.new(-34, 0.1, 37), Color = waterColor, Material = Enum.Material.SmoothPlastic })
		part(root, { Name = "TowelB", Size = Vector3.new(3.6, 0.18, 6.4), Position = c + Vector3.new(34, 0.1, -37), Color = accentColor, Material = Enum.Material.SmoothPlastic })
		for _, bubble in ipairs({
			{ -40, 8, 0, 5.0 },
			{ 40, 9, 3, 6.4 },
			{ -32, 6, -24, 3.6 },
			{ 34, 7, 22, 4.2 },
			{ 0, 13, 10, 3.2 },
		}) do
			part(root, {
				Name = "BigBubble",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(bubble[4], bubble[4], bubble[4]),
				Position = c + Vector3.new(bubble[1], bubble[2], bubble[3]),
				Color = waterColor,
				Material = Enum.Material.Glass,
				Transparency = 0.42,
			})
		end
		flatDisc(root, c + Vector3.new(-24, 0.12, 17), 0.25, 12, waterColor, Enum.Material.Glass, 0.3)
	elseif map.id == "mud_rally" then
		flatDisc(root, c + Vector3.new(-34, 0.14, 15), 0.25, 17, waterColor, Enum.Material.Ground, 0)
		flatDisc(root, c + Vector3.new(35, 0.14, -15), 0.25, 14, waterColor, Enum.Material.Ground, 0)
		for _, corner in ipairs({ { -44, 37 }, { 44, 37 }, { -44, -37 }, { 44, -37 } }) do
			addTireStack(root, c + Vector3.new(corner[1], 0, corner[2]), Color3.fromRGB(38, 38, 38))
		end
		for _, side in ipairs({ -1, 1 }) do
			local flagBase = c + Vector3.new(side * 47, 0, 1)
			part(root, { Name = "FlagPole", Size = Vector3.new(0.4, 7, 0.4), Position = flagBase + Vector3.new(0, 3.5, 0), Color = Color3.fromRGB(246, 251, 255), Material = Enum.Material.Metal })
			part(root, { Name = "Flag", Size = Vector3.new(2.8, 1.7, 0.25), Position = flagBase + Vector3.new(side * -1.5, 6.1, 0), Color = accentColor, Material = Enum.Material.SmoothPlastic })
		end
		part(root, { Name = "StartLineA", Size = Vector3.new(22, 0.12, 1.2), Position = c + Vector3.new(0, 0.08, 24), Color = Color3.fromRGB(246, 251, 255), Material = Enum.Material.SmoothPlastic })
		part(root, { Name = "StartLineB", Size = Vector3.new(22, 0.12, 1.2), Position = c + Vector3.new(0, 0.08, 20.5), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.SmoothPlastic })
	elseif map.id == "neon_speedway" then
		for _, corner in ipairs({ { -45, 42 }, { 45, 42 }, { -45, -42 }, { 45, -42 } }) do
			local p = c + Vector3.new(corner[1], 0, corner[2])
			part(root, { Name = "NeonPillar", Size = Vector3.new(2.2, 14, 2.2), Position = p + Vector3.new(0, 7, 0), Color = propColor, Material = Enum.Material.SmoothPlastic })
			part(root, { Name = "NeonCap", Size = Vector3.new(2.8, 1.2, 2.8), Position = p + Vector3.new(0, 14.4, 0), Color = accentColor, Material = Enum.Material.Neon })
			part(root, { Name = "NeonCapLow", Size = Vector3.new(2.6, 0.4, 2.6), Position = p + Vector3.new(0, 9.0, 0), Color = waterColor, Material = Enum.Material.Neon })
		end
		for _, side in ipairs({ -1, 1 }) do
			part(root, { Name = "NeonEdgeX", Size = Vector3.new(half * 2 - 6, 0.3, 0.5), Position = c + Vector3.new(0, 3.15, side * (half - 1)), Color = waterColor, Material = Enum.Material.Neon })
			part(root, { Name = "NeonEdgeZ", Size = Vector3.new(0.5, 0.3, half * 2 - 6), Position = c + Vector3.new(side * (half - 1), 3.15, 0), Color = accentColor, Material = Enum.Material.Neon })
		end
		for _, strip in ipairs({ { -20, 1.8 }, { 20, 1.8 }, { -20, -1.8 }, { 20, -1.8 } }) do
			part(root, { Name = "PadStripe", Size = Vector3.new(6, 0.06, 0.35), Position = c + Vector3.new(strip[1], 0.44, strip[2]), Color = accentColor, Material = Enum.Material.Neon })
		end
		flatDisc(root, c + Vector3.new(0, 0.44, 0), 0.08, 12, Color3.fromRGB(35, 44, 82), Enum.Material.SmoothPlastic, 0)
	elseif map.id == "cosmic_pond" then
		part(root, { Name = "PlanetA", Shape = Enum.PartType.Ball, Size = Vector3.new(7, 7, 7), Position = c + Vector3.new(-34, 13, 22), Color = propColor, Material = Enum.Material.SmoothPlastic })
		part(root, { Name = "PlanetB", Shape = Enum.PartType.Ball, Size = Vector3.new(9, 9, 9), Position = c + Vector3.new(35, 15, -20), Color = Color3.fromRGB(255, 143, 199), Material = Enum.Material.SmoothPlastic })
		part(root, { Name = "PlanetC", Shape = Enum.PartType.Ball, Size = Vector3.new(4.5, 4.5, 4.5), Position = c + Vector3.new(30, 11, 27), Color = waterColor, Material = Enum.Material.Neon })
		local stars = {
			{ -46, 6, 0, 1.2 }, { 46, 5, 0, 1.0 }, { -24, 10, -44, 1.1 }, { 24, 9, -44, 1.3 }, { 0, 18, 0, 1.5 },
			{ -10, 13, 46, 1.0 }, { 12, 12, 46, 1.2 }, { -40, 10, -28, 1.0 }, { 40, 8, 28, 1.1 }, { 6, 9, -47, 0.9 },
		}
		for index, star in ipairs(stars) do
			part(root, {
				Name = "Star",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(star[4], star[4], star[4]),
				Position = c + Vector3.new(star[1], star[2], star[3]),
				Color = (index % 2 == 0) and accentColor or waterColor,
				Material = Enum.Material.Neon,
			})
		end
		for _, corner in ipairs({ { -42, 42 }, { 42, 42 }, { -42, -42 }, { 42, -42 } }) do
			part(root, {
				Name = "Crystal",
				Size = Vector3.new(1.8, 7, 1.8),
				Position = c + Vector3.new(corner[1], 3.5, corner[2]),
				Orientation = Vector3.new(12, 20, 10),
				Color = propColor,
				Material = Enum.Material.Glass,
				Transparency = 0.15,
			})
		end
	end

	return root
end

function MapService.BuildAll()
	local existing = Workspace:FindFirstChild("Maps")
	if existing then
		existing:Destroy()
	end
	mapsFolder = Instance.new("Folder")
	mapsFolder.Name = "Maps"
	mapsFolder.Parent = Workspace
	for _, mapId in ipairs(GameConfig.MapOrder) do
		local map = GameConfig.Maps[mapId]
		if map then
			buildMap(map)
		end
	end
end

function MapService.Teleport(player, mapId)
	local spawn = spawns[mapId]
	if not spawn then
		return
	end
	player.RespawnLocation = spawn
	local character = player.Character
	if character then
		local targetPosition = spawn.Position + Vector3.new(0, 4.2, 0)
		character:PivotTo(CFrame.lookAt(targetPosition, targetPosition + Vector3.new(0, 0, 1)))
	end
end

local function onCharacterAdded(player, character)
	task.spawn(function()
		local profile = Profiles.WaitFor(player)
		if not profile then
			return
		end
		local spawn = spawns[profile.currentMap]
		if spawn then
			player.RespawnLocation = spawn
		end
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and spawn then
			local targetPosition = spawn.Position + Vector3.new(0, 4.2, 0)
			character:PivotTo(CFrame.lookAt(targetPosition, targetPosition + Vector3.new(0, 0, 1)))
		end
		local stats = Profiles.GetStats(player)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and stats then
			humanoid.WalkSpeed = stats.walkSpeed
		end
	end)
end

local function setupPlayer(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	task.spawn(function()
		local profile = Profiles.WaitFor(player)
		if not profile then
			return
		end
		local spawn = spawns[profile.currentMap]
		if spawn then
			player.RespawnLocation = spawn
		end
		MapService.Teleport(player, profile.currentMap)
	end)
end

function MapService.Start()
	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
end

function MapService.TravelMap(player, mapId)
	local profile = Profiles.Get(player)
	if not profile or type(mapId) ~= "string" then
		return
	end
	local map = GameConfig.Maps[mapId]
	if not map then
		return
	end
	if player:GetAttribute("Racing") == true then
		notice(player, "Finish your race before you travel.", "warn")
		return
	end
	if not profile.unlockedMaps[mapId] then
		notice(player, "Unlock " .. map.name .. " first.", "warn")
		return
	end
	profile.currentMap = mapId
	MapService.Teleport(player, mapId)
	Profiles.PushStats(player)
	notice(player, "Welcome to " .. map.name .. ".", "good")
end

function MapService.UnlockMap(player, mapId)
	local profile = Profiles.Get(player)
	if not profile or type(mapId) ~= "string" then
		return
	end
	local map = GameConfig.Maps[mapId]
	if not map then
		return
	end
	if player:GetAttribute("Racing") == true then
		notice(player, "Finish your race before you unlock a map.", "warn")
		return
	end
	if profile.unlockedMaps[mapId] then
		MapService.TravelMap(player, mapId)
		return
	end
	local previousId = GameConfig.MapOrder[map.order - 1]
	if previousId then
		local previousMap = GameConfig.Maps[previousId]
		if previousMap and not profile.unlockedMaps[previousId] then
			notice(player, "Unlock " .. previousMap.name .. " first.", "warn")
			return
		end
	end
	if not Profiles.TrySpendCoins(player, map.unlockCost) then
		notice(player, ("Not enough coins. %s costs %s coins. You have %s."):format(map.name, Util.fmt(map.unlockCost), Util.fmt(profile.coins)), "warn")
		return
	end
	profile.unlockedMaps[mapId] = true
	profile.currentMap = mapId
	MapService.Teleport(player, mapId)
	Profiles.PushStats(player)
	notice(player, ("Unlocked %s! New egg and races await."):format(map.name), "good")
end

return MapService
