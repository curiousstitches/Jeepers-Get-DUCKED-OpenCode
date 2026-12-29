--!nocheck
-- src/shared/DuckCatalog.lua
-- Builds the full duck list and egg tables from GameConfig.
-- Pure Luau: no Roblox globals. Server and client both require this module.

local GameConfig
if script then
	GameConfig = require(script.Parent.GameConfig)
else
	-- Standalone Luau (tools/check_config.luau) has no Roblox `script` global.
	GameConfig = require("./GameConfig")
end

local DuckCatalog = {}

local Rarities = GameConfig.Rarities
local RarityOrder = GameConfig.RarityOrder

DuckCatalog.All = {}
DuckCatalog.ById = {}
DuckCatalog.ByRarity = {}
DuckCatalog.CountByRarity = {}

for _, rarityName in ipairs(RarityOrder) do
	DuckCatalog.ByRarity[rarityName] = {}
	DuckCatalog.CountByRarity[rarityName] = 0
end

local function addDuck(def)
	assert(DuckCatalog.ById[def.id] == nil, "Duplicate duck id: " .. tostring(def.id))
	DuckCatalog.ById[def.id] = def
	DuckCatalog.All[#DuckCatalog.All + 1] = def
	table.insert(DuckCatalog.ByRarity[def.rarity], def)
	DuckCatalog.CountByRarity[def.rarity] += 1
	return def
end

-- Regular ducks: 20 families x 12 colorways x 4 finishes = 960.
for _, family in ipairs(GameConfig.DuckFamilies) do
	for _, colorway in ipairs(GameConfig.Colorways) do
		for _, finish in ipairs(GameConfig.Finishes) do
			local tier = math.clamp(colorway.tier + finish.bonus, 1, #RarityOrder - 1)
			local rarityName = RarityOrder[tier]
			local rarity = Rarities[rarityName]
			local colorPart = colorway.name
			local finishPart = ""
			if finish.id ~= "classic" then
				finishPart = " " .. finish.name
			end
			local name = colorPart .. finishPart .. " " .. family.name
			addDuck({
				id = "d_" .. family.id .. "_" .. colorway.id .. "_" .. finish.id,
				order = #DuckCatalog.All + 1,
				name = name,
				rarity = rarityName,
				tier = rarity.tier,
				rarityColor = rarity.color,
				power = rarity.power,
				coinBonus = rarity.coinBonus,
				scale = rarity.scale,
				familyId = family.id,
				familyName = family.name,
				accessory = family.accessory,
				accentHex = family.accent,
				colorId = colorway.id,
				colorName = colorway.name,
				colorHex = colorway.hex,
				rainbow = colorway.rainbow == true,
				finishId = finish.id,
				finishName = finish.name,
				material = finish.material,
				reflectance = finish.reflectance,
				isHuge = false,
			})
		end
	end
end

-- Huge ducks: last 12 families x 5 Huge colorways = 60.
local hugeRarity = Rarities.Huge
for familyIndex = GameConfig.HugeFamilyStart, #GameConfig.DuckFamilies do
	local family = GameConfig.DuckFamilies[familyIndex]
	for _, colorway in ipairs(GameConfig.HugeColorways) do
		addDuck({
			id = "h_" .. family.id .. "_" .. colorway.id,
			order = #DuckCatalog.All + 1,
			name = "Huge " .. colorway.name .. " " .. family.name,
			rarity = "Huge",
			tier = hugeRarity.tier,
			rarityColor = hugeRarity.color,
			power = hugeRarity.power,
			coinBonus = hugeRarity.coinBonus,
			scale = hugeRarity.scale,
			familyId = family.id,
			familyName = family.name,
			accessory = family.accessory,
			accentHex = family.accent,
			colorId = colorway.id,
			colorName = colorway.name,
			colorHex = colorway.hex,
			rainbow = false,
			finishId = "huge",
			finishName = "Huge",
			material = "Neon",
			reflectance = 0.12,
			isHuge = true,
		})
	end
end

DuckCatalog.TotalCount = #DuckCatalog.All

-- Pick a duck from a rarity tier by 1-based index. Used to build paid egg pools.
function DuckCatalog.pickDuck(rarityName, index)
	local list = DuckCatalog.ByRarity[rarityName]
	assert(list, "Unknown rarity: " .. tostring(rarityName))
	local duck = list[index]
	assert(duck, ("No duck %s[%d] in catalog"):format(tostring(rarityName), tonumber(index) or -1))
	return duck
end

-- Build full egg tables.
DuckCatalog.Eggs = {}
DuckCatalog.EggById = {}

for _, blueprint in ipairs(GameConfig.EggBlueprints) do
	local egg = {
		id = blueprint.id,
		name = blueprint.name,
		mapId = blueprint.mapId,
		costType = blueprint.costType,
		cost = blueprint.cost,
		price = blueprint.price,
		productKey = blueprint.productKey,
		pool = blueprint.pool,
		blurb = blueprint.blurb,
		weightKey = blueprint.weightKey,
	}
	if blueprint.pool == "curated" then
		egg.outcomes = {}
		for _, pick in ipairs(blueprint.picks) do
			for _, tierIndex in ipairs(pick.indices) do
				local duck = DuckCatalog.pickDuck(pick.rarity, tierIndex)
				egg.outcomes[#egg.outcomes + 1] = {
					duckId = duck.id,
					percent = pick.percent,
				}
			end
		end
	else
		egg.weights = GameConfig.EggWeights[blueprint.weightKey]
		assert(egg.weights, "Missing egg weights for " .. tostring(blueprint.weightKey))
	end
	DuckCatalog.Eggs[#DuckCatalog.Eggs + 1] = egg
	DuckCatalog.EggById[egg.id] = egg
end

-- Weighted rarity odds for a free (pool = "all") egg.
-- Returns { { rarity, percent, perDuckPercent, count }, ... } in rarity order.
function DuckCatalog.rarityOdds(egg)
	local result = {}
	if egg.pool ~= "all" or not egg.weights then
		return result
	end
	local total = 0
	for _, rarityName in ipairs(RarityOrder) do
		total += egg.weights[rarityName] or 0
	end
	if total <= 0 then
		return result
	end
	for _, rarityName in ipairs(RarityOrder) do
		local weight = egg.weights[rarityName] or 0
		local count = #DuckCatalog.ByRarity[rarityName]
		if weight > 0 and count > 0 then
			local percent = weight / total * 100
			result[#result + 1] = {
				rarity = rarityName,
				percent = percent,
				perDuckPercent = percent / count,
				count = count,
			}
		end
	end
	return result
end

-- Return the full listed outcome list for any egg.
-- Curated (Robux) eggs return duckId + percent rows that sum to 100.
-- Free eggs return rarity rows with the chance of each duck in that tier.
function DuckCatalog.oddsRows(egg)
	local rows = {}
	if egg.pool == "curated" then
		for _, outcome in ipairs(egg.outcomes or {}) do
			local duck = DuckCatalog.ById[outcome.duckId]
			rows[#rows + 1] = {
				kind = "duck",
				duckId = outcome.duckId,
				name = duck and duck.name or outcome.duckId,
				rarity = duck and duck.rarity or "Common",
				percent = outcome.percent,
			}
		end
	else
		for _, row in ipairs(DuckCatalog.rarityOdds(egg)) do
			rows[#rows + 1] = {
				kind = "rarity",
				rarity = row.rarity,
				percent = row.percent,
				perDuckPercent = row.perDuckPercent,
				count = row.count,
			}
		end
	end
	return rows
end

-- Roll one duck from an egg. rng needs NextNumber(0, 1) or NextNumber(0, total).
function DuckCatalog.roll(egg, rng)
	if egg.pool == "curated" then
		local total = 0
		for _, outcome in ipairs(egg.outcomes or {}) do
			total += outcome.percent
		end
		local roll = rng:NextNumber(0, total)
		local acc = 0
		for _, outcome in ipairs(egg.outcomes or {}) do
			acc += outcome.percent
			if roll <= acc then
				return DuckCatalog.ById[outcome.duckId]
			end
		end
		return DuckCatalog.ById[egg.outcomes[#egg.outcomes].duckId]
	end

	local total = 0
	for _, rarityName in ipairs(RarityOrder) do
		total += egg.weights[rarityName] or 0
	end
	local roll = rng:NextNumber(0, total)
	local acc = 0
	local chosenRarity = RarityOrder[1]
	for _, rarityName in ipairs(RarityOrder) do
		acc += egg.weights[rarityName] or 0
		if roll <= acc then
			chosenRarity = rarityName
			break
		end
	end
	local list = DuckCatalog.ByRarity[chosenRarity]
	assert(list and #list > 0, "No ducks in rarity " .. tostring(chosenRarity))
	return list[rng:NextInteger(1, #list)]
end

-- Rarity order lookup: higher tier = better.
function DuckCatalog.compare(a, b)
	if a.tier ~= b.tier then
		return a.tier > b.tier
	end
	if a.coinBonus ~= b.coinBonus then
		return a.coinBonus > b.coinBonus
	end
	if a.power ~= b.power then
		return a.power > b.power
	end
	return a.order < b.order
end

return DuckCatalog
