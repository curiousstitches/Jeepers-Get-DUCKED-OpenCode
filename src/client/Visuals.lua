--!nocheck
-- src/client/Visuals.lua
-- Builds ducks and jeeps from Roblox parts. No meshes or uploads are needed.
-- Every part is anchored and non-colliding, so the rig is moved with PivotTo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)

local Visuals = {}

local function color(hexValue)
	local r, g, b = Util.hex(hexValue)
	return Color3.fromRGB(r, g, b)
end

local function shade(c, factor)
	return Color3.new(math.clamp(c.R * factor, 0, 1), math.clamp(c.G * factor, 0, 1), math.clamp(c.B * factor, 0, 1))
end

local function makePart(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		if key ~= "Parent" then
			p[key] = value
		end
	end
	p.Parent = parent
	return p
end

-- Build a duck model around a hidden root part at (0, 0, 0).
-- Parts face -Z (Roblox forward). Use model:PivotTo(cframe) to place it.
function Visuals.buildDuck(def, opts)
	opts = opts or {}
	local baseScale = def.scale or 1
	if opts.inJeep then
		baseScale *= 0.86
	end
	if opts.scaleMul then
		baseScale *= opts.scaleMul
	end

	local t = opts.time or os.clock()
	local bodyColor
	if def.rainbow then
		bodyColor = Color3.fromHSV((t * 0.13 + (def.order or 0) * 0.017) % 1, 0.72, 1)
	else
		bodyColor = color(def.colorHex)
	end
	if def.finishId == "golden" then
		bodyColor = Color3.new(0.86 + bodyColor.R * 0.12, 0.64 + bodyColor.G * 0.24, 0.12 + bodyColor.B * 0.16)
	end

	local accent = color(def.accentHex or 0xFF8A2B)
	local dark = Color3.fromRGB(20, 32, 46)
	local beakColor = Color3.fromRGB(255, 138, 43)
	local MATERIALS = {
		SmoothPlastic = Enum.Material.SmoothPlastic,
		Metal = Enum.Material.Metal,
		Neon = Enum.Material.Neon,
	}
	local material = MATERIALS[def.material] or Enum.Material.SmoothPlastic
	local reflectance = def.reflectance or 0

	local model = Instance.new("Model")
	model.Name = def.id or "Duck"

	local root = makePart(model, {
		Name = "Root",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.2, 0.2, 0.2),
		Transparency = 1,
	})
	model.PrimaryPart = root

	local function add(name, size, pos, partColor, partMaterial, shape, partReflectance, orientation, transparency)
		return makePart(model, {
			Name = name,
			Size = size,
			Position = pos,
			Color = partColor,
			Material = partMaterial or material,
			Shape = shape,
			Reflectance = partReflectance or 0,
			Orientation = orientation or Vector3.new(0, 0, 0),
			Transparency = transparency or 0,
		})
	end

	-- Body, tail, head, beak and eyes.
	add("Body", Vector3.new(1.5, 1.15, 1.95), Vector3.new(0, 0.78, 0), bodyColor, material, Enum.PartType.Ball, reflectance)
	add("Tail", Vector3.new(0.55, 0.36, 0.65), Vector3.new(0, 0.98, 0.95), shade(bodyColor, 0.9), material, nil, reflectance, Vector3.new(-30, 0, 0))
	add("Head", Vector3.new(1.08, 1.05, 1.05), Vector3.new(0, 1.55, -0.58), bodyColor, material, Enum.PartType.Ball, reflectance)
	add("Beak", Vector3.new(0.62, 0.2, 0.64), Vector3.new(0, 1.44, -1.24), beakColor, Enum.Material.SmoothPlastic, nil, 0, Vector3.new(8, 0, 0))
	for _, side in ipairs({ -1, 1 }) do
		add("Eye", Vector3.new(0.16, 0.16, 0.16), Vector3.new(side * 0.32, 1.68, -0.92), dark, Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0.2)
		add("EyeGlint", Vector3.new(0.06, 0.06, 0.06), Vector3.new(side * 0.32 + 0.035, 1.73, -0.99), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0)
		add("Wing", Vector3.new(0.16, 0.5, 0.85), Vector3.new(side * 0.72, 0.86, 0.12), shade(bodyColor, 0.84), material, Enum.PartType.Ball, reflectance)
	end

	-- Family accessory.
	local accessory = def.accessory or "none"
	if accessory == "cap" then
		add("CapCrown", Vector3.new(0.82, 0.34, 0.82), Vector3.new(0, 2.16, -0.55), accent, Enum.Material.SmoothPlastic)
		add("CapBrim", Vector3.new(0.96, 0.1, 0.56), Vector3.new(0, 1.99, -1.02), accent, Enum.Material.SmoothPlastic)
	elseif accessory == "helmet" then
		add("Helmet", Vector3.new(1.22, 0.9, 1.08), Vector3.new(0, 1.93, -0.35), accent, Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0.1)
		add("HelmetBrim", Vector3.new(1.08, 0.12, 0.52), Vector3.new(0, 1.78, -0.98), shade(accent, 0.8), Enum.Material.SmoothPlastic)
	elseif accessory == "crown" then
		local gold = Color3.fromRGB(255, 200, 61)
		add("CrownBase", Vector3.new(0.8, 0.22, 0.8), Vector3.new(0, 2.2, -0.58), gold, Enum.Material.Metal, nil, 0.35)
		for _, x in ipairs({ -0.27, 0, 0.27 }) do
			add("CrownSpike", Vector3.new(0.15, x == 0 and 0.4 or 0.3, 0.15), Vector3.new(x, x == 0 and 2.48 or 2.42, -0.58), gold, Enum.Material.Metal, nil, 0.35)
		end
	elseif accessory == "visor" then
		add("Visor", Vector3.new(1.06, 0.22, 0.18), Vector3.new(0, 1.7, -0.99), accent, Enum.Material.Neon, nil, 0, Vector3.new(0, 0, 0), 0.05)
	elseif accessory == "antenna" then
		add("AntennaStem", Vector3.new(0.08, 0.85, 0.08), Vector3.new(0.25, 2.5, -0.58), shade(accent, 0.75), Enum.Material.Metal)
		add("AntennaTip", Vector3.new(0.26, 0.26, 0.26), Vector3.new(0.25, 2.98, -0.58), accent, Enum.Material.Neon, Enum.PartType.Ball)
	elseif accessory == "propeller" then
		add("PropellerStem", Vector3.new(0.12, 0.34, 0.12), Vector3.new(0, 2.28, -0.58), accent, Enum.Material.Metal)
		add("PropellerBladeA", Vector3.new(1.1, 0.07, 0.2), Vector3.new(0, 2.49, -0.58), accent, Enum.Material.Neon, nil, 0, Vector3.new(0, 32, 0))
		add("PropellerBladeB", Vector3.new(1.1, 0.07, 0.2), Vector3.new(0, 2.49, -0.58), accent, Enum.Material.Neon, nil, 0, Vector3.new(0, -32, 0))
		add("PropellerHub", Vector3.new(0.24, 0.22, 0.24), Vector3.new(0, 2.5, -0.58), Color3.fromRGB(246, 251, 255), Enum.Material.Metal, Enum.PartType.Ball)
	elseif accessory == "scarf" then
		add("ScarfWrap", Vector3.new(1.14, 0.22, 1.06), Vector3.new(0, 1.17, -0.42), accent, Enum.Material.SmoothPlastic)
		add("ScarfTail", Vector3.new(0.3, 0.72, 0.16), Vector3.new(0.5, 0.86, -0.12), accent, Enum.Material.SmoothPlastic, nil, 0, Vector3.new(0, 0, -18))
	elseif accessory == "goggles" then
		add("GoggleBand", Vector3.new(1.1, 0.16, 0.22), Vector3.new(0, 1.72, -0.86), dark, Enum.Material.SmoothPlastic)
		for _, side in ipairs({ -1, 1 }) do
			add("GoggleLens", Vector3.new(0.4, 0.34, 0.22), Vector3.new(side * 0.31, 1.72, -0.99), accent, Enum.Material.Neon, Enum.PartType.Ball, 0, Vector3.new(0, 0, 0), 0.05)
		end
	end

	if baseScale ~= 1 then
		model:ScaleTo(baseScale)
	end
	return model
end

-- Build a jeep model around a hidden root at ground level (0, 0, 0).
-- The lead duck sits at about (0, 1.15, 0.2) in the jeep's local space.
function Visuals.buildJeep(def, opts)
	opts = opts or {}
	local scale = opts.scale or 1
	local bodyColor = color(def.colorHex)
	local accent = color(def.accentHex)
	local dark = Color3.fromRGB(28, 32, 40)
	local isGolden = def.id == "golden_jeep"
	local bodyMaterial = isGolden and Enum.Material.Metal or Enum.Material.SmoothPlastic
	local bodyReflectance = isGolden and 0.35 or 0.05

	local model = Instance.new("Model")
	model.Name = def.id or "Jeep"
	local root = makePart(model, {
		Name = "Root",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.3, 0.3, 0.3),
		Transparency = 1,
	})
	model.PrimaryPart = root

	local function add(name, size, pos, partColor, material, shape, reflectance, orientation, transparency)
		return makePart(model, {
			Name = name,
			Size = size,
			Position = pos,
			Color = partColor,
			Material = material or Enum.Material.SmoothPlastic,
			Shape = shape,
			Reflectance = reflectance or 0,
			Orientation = orientation or Vector3.new(0, 0, 0),
			Transparency = transparency or 0,
		})
	end

	-- Body and hood.
	add("Body", Vector3.new(1.85, 0.55, 3.0), Vector3.new(0, 0.82, 0), bodyColor, bodyMaterial, nil, bodyReflectance)
	add("Hood", Vector3.new(1.7, 0.22, 1.0), Vector3.new(0, 1.15, -1.0), bodyColor, bodyMaterial, nil, bodyReflectance)
	add("HoodStripe", Vector3.new(1.74, 0.05, 0.34), Vector3.new(0, 1.28, -1.05), accent, Enum.Material.Neon)
	add("Backrest", Vector3.new(1.6, 0.6, 0.35), Vector3.new(0, 1.3, 0.95), dark, Enum.Material.SmoothPlastic)
	add("Seat", Vector3.new(1.45, 0.2, 1.1), Vector3.new(0, 1.12, 0.18), dark, Enum.Material.SmoothPlastic)
	add("SideLeft", Vector3.new(0.18, 0.45, 1.75), Vector3.new(-0.86, 1.2, 0.2), bodyColor, bodyMaterial, nil, bodyReflectance)
	add("SideRight", Vector3.new(0.18, 0.45, 1.75), Vector3.new(0.86, 1.2, 0.2), bodyColor, bodyMaterial, nil, bodyReflectance)
	for _, side in ipairs({ -1, 1 }) do
		add("SideStripe", Vector3.new(0.04, 0.2, 2.3), Vector3.new(side * 0.94, 0.86, 0), accent, Enum.Material.Neon)
	end

	-- Bumpers, wheels and rims.
	add("BumperFront", Vector3.new(2.0, 0.28, 0.35), Vector3.new(0, 0.62, -1.65), dark, Enum.Material.SmoothPlastic)
	add("BumperBack", Vector3.new(2.0, 0.28, 0.35), Vector3.new(0, 0.62, 1.65), dark, Enum.Material.SmoothPlastic)
	for _, x in ipairs({ -0.95, 0.95 }) do
		for _, z in ipairs({ -1.0, 1.0 }) do
			add("Wheel", Vector3.new(0.4, 0.86, 0.86), Vector3.new(x, 0.43, z), dark, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			add("Rim", Vector3.new(0.44, 0.4, 0.4), Vector3.new(x, 0.43, z), accent, Enum.Material.Metal, Enum.PartType.Cylinder, 0.3)
		end
	end

	-- Windshield and roll bar.
	add("Windshield", Vector3.new(1.55, 0.62, 0.1), Vector3.new(0, 1.62, -0.64), Color3.fromRGB(160, 220, 255), Enum.Material.Glass, nil, 0.15, Vector3.new(-18, 0, 0), 0.3)
	add("RollBarLeft", Vector3.new(0.12, 0.8, 0.12), Vector3.new(-0.8, 1.55, 0.86), dark, Enum.Material.Metal)
	add("RollBarRight", Vector3.new(0.12, 0.8, 0.12), Vector3.new(0.8, 1.55, 0.86), dark, Enum.Material.Metal)
	add("RollBarTop", Vector3.new(1.72, 0.12, 0.12), Vector3.new(0, 1.97, 0.86), dark, Enum.Material.Metal)

	-- Headlights and spare tire.
	for _, side in ipairs({ -1, 1 }) do
		add("Headlight", Vector3.new(0.3, 0.3, 0.3), Vector3.new(side * 0.6, 0.95, -1.5), Color3.fromRGB(255, 243, 176), Enum.Material.Neon, Enum.PartType.Ball)
	end
	add("SpareTire", Vector3.new(0.3, 0.8, 0.8), Vector3.new(0, 1.1, 1.72), dark, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)

	if def.id == "neon_roadster" then
		add("Underglow", Vector3.new(1.9, 0.08, 3.1), Vector3.new(0, 0.2, 0), accent, Enum.Material.Neon, nil, 0, Vector3.new(0, 0, 0), 0.2)
	elseif def.id == "champion_jeep" then
		add("CrownOrnament", Vector3.new(0.5, 0.28, 0.5), Vector3.new(0, 1.45, -1.05), Color3.fromRGB(255, 246, 194), Enum.Material.Metal, nil, 0.4)
	end

	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	return model
end

-- Put a built model inside a ViewportFrame and aim a camera at it.
function Visuals.frameInViewport(viewport, model, yawDegrees)
	if viewport:FindFirstChildOfClass("WorldModel") then
		viewport:FindFirstChildOfClass("WorldModel"):Destroy()
	end
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	model.Parent = world

	local yaw = math.rad(yawDegrees or -20)
	model:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, yaw, 0))

	local center = Vector3.new(0, 1.2, 0)
	local maxDim = 3
	local ok, bboxCF, bboxSize = pcall(function()
		return model:GetBoundingBox()
	end)
	if ok then
		center = bboxCF.Position
		maxDim = math.max(bboxSize.X, bboxSize.Y, bboxSize.Z)
	end

	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	camera.CFrame = CFrame.lookAt(
		center + Vector3.new(maxDim * 0.85, maxDim * 0.42, -maxDim * 1.75),
		center
	)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Ambient = Color3.fromRGB(190, 198, 210)
	viewport.LightColor = Color3.fromRGB(255, 252, 244)
	viewport.LightDirection = Vector3.new(-1, -2, -1)
end

return Visuals
