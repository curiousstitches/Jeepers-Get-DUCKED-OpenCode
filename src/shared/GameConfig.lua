--!nocheck
-- src/shared/GameConfig.lua
-- One place for all game balance, prices and Roblox IDs.
-- This file has no Roblox globals, so it can be checked outside Studio.

local GameConfig = {}

GameConfig.GameName = "Jeepers Get Ducked"
GameConfig.Tagline = "Hatch. Smash. Race. Rule the pond."
GameConfig.ProfileVersion = 3
GameConfig.DataStoreName = "JeepersGetDucked_Profiles_v1"

-- Set this to false before you publish. When true, shop buttons give test items
-- for free so the game can be tested in Studio without real Robux.
GameConfig.DEV_MODE = true

-- Core numbers.
GameConfig.BaseWalkSpeed = 16
GameConfig.MaxWalkSpeed = 48
GameConfig.BaseBreakPower = 5
GameConfig.BasePetSlots = 3
GameConfig.VipPetSlots = 2
GameConfig.AutoHatchInterval = 5
GameConfig.RaceCooldownSeconds = 20
GameConfig.StarterEggCoins = 0
GameConfig.StarterBonusCoins = 100
GameConfig.StarterDuckId = "d_pond_sunny_classic"

-- Rarity ladder. power = hit power per duck, coinBonus = added coin fraction.
-- scale = 3D model size. All eggs use a weight table that sums to 1000.
GameConfig.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Huge" }

GameConfig.Rarities = {
	Common = { name = "Common", tier = 1, color = 0xB9C6D2, power = 2, coinBonus = 0.02, scale = 1.00 },
	Uncommon = { name = "Uncommon", tier = 2, color = 0x62D98A, power = 4, coinBonus = 0.05, scale = 1.05 },
	Rare = { name = "Rare", tier = 3, color = 0x4CA8FF, power = 8, coinBonus = 0.12, scale = 1.10 },
	Epic = { name = "Epic", tier = 4, color = 0xB77CFF, power = 18, coinBonus = 0.30, scale = 1.18 },
	Legendary = { name = "Legendary", tier = 5, color = 0xFFC13B, power = 40, coinBonus = 0.75, scale = 1.28 },
	Mythic = { name = "Mythic", tier = 6, color = 0xFF5C7A, power = 90, coinBonus = 1.80, scale = 1.40 },
	Huge = { name = "Huge", tier = 7, color = 0xFFF07A, power = 300, coinBonus = 6.00, scale = 2.05 },
}

-- Duck families. accessory is drawn by the 3D duck builder on the client.
GameConfig.DuckFamilies = {
	{ id = "pond", name = "Pond Quacker", accessory = "none", accent = 0xFF8A2B },
	{ id = "puddle", name = "Puddle Paddler", accessory = "cap", accent = 0x39A7E8 },
	{ id = "muddy", name = "Muddy Mallard", accessory = "helmet", accent = 0x8B5A2B },
	{ id = "bubble", name = "Bubble Buddy", accessory = "goggles", accent = 0x65D9FF },
	{ id = "sunny", name = "Sunny Sailor", accessory = "cap", accent = 0xFFD23F },
	{ id = "trail", name = "Trail Trotter", accessory = "scarf", accent = 0xFF6B4A },
	{ id = "jeep", name = "Jeep Jockey", accessory = "helmet", accent = 0x5F8F3E },
	{ id = "rally", name = "Rally Runner", accessory = "visor", accent = 0xFF3D7F },
	{ id = "turbo", name = "Turbo Teal", accessory = "propeller", accent = 0x2BD9C9 },
	{ id = "nitro", name = "Nitro Nibbles", accessory = "antenna", accent = 0xFF572B },
	{ id = "drift", name = "Drift Dabbler", accessory = "visor", accent = 0x9B6BFF },
	{ id = "splash", name = "Splash Scout", accessory = "goggles", accent = 0x2E9BFF },
	{ id = "pebble", name = "Pebble Waddler", accessory = "helmet", accent = 0x9AA7B2 },
	{ id = "bumper", name = "Bumper Buddy", accessory = "cap", accent = 0xF2B134 },
	{ id = "piston", name = "Piston Paddler", accessory = "antenna", accent = 0xC0C7CF },
	{ id = "neon", name = "Neon Nester", accessory = "visor", accent = 0xFF58E1 },
	{ id = "lunar", name = "Lunar Lapper", accessory = "antenna", accent = 0xCFD8FF },
	{ id = "comet", name = "Comet Cruiser", accessory = "propeller", accent = 0x7FE7FF },
	{ id = "cosmic", name = "Cosmic Quacker", accessory = "crown", accent = 0xC08BFF },
	{ id = "star", name = "Star Sprinter", accessory = "crown", accent = 0xFFE36E },
}

-- 12 colorways. tier + finish bonus decides the rarity of each regular duck.
GameConfig.Colorways = {
	{ id = "sunny", name = "Sunny", hex = 0xFFD23F, tier = 1 },
	{ id = "bubblegum", name = "Bubblegum", hex = 0xFF8FC7, tier = 1 },
	{ id = "lagoon", name = "Lagoon", hex = 0x37A6E8, tier = 1 },
	{ id = "mint", name = "Mint", hex = 0x72E0B0, tier = 1 },
	{ id = "trail", name = "Trail", hex = 0xFF8A2B, tier = 2 },
	{ id = "lilac", name = "Lilac", hex = 0xB58CFF, tier = 2 },
	{ id = "cherry", name = "Cherry", hex = 0xFF5A5A, tier = 2 },
	{ id = "cloud", name = "Cloud", hex = 0xF2F6FA, tier = 2 },
	{ id = "midnight", name = "Midnight", hex = 0x34458F, tier = 3 },
	{ id = "mud", name = "Mud", hex = 0x9B6A3E, tier = 3 },
	{ id = "silver", name = "Silver", hex = 0xCFD6DE, tier = 4 },
	{ id = "rainbow", name = "Rainbow", hex = 0xFF7BD5, tier = 5, rainbow = true },
}

-- 4 finishes. bonus is added to the colorway tier to pick a rarity.
GameConfig.Finishes = {
	{ id = "classic", name = "Classic", bonus = 0, material = "SmoothPlastic", reflectance = 0.0 },
	{ id = "chrome", name = "Chrome", bonus = 1, material = "Metal", reflectance = 0.55 },
	{ id = "neon", name = "Neon", bonus = 2, material = "Neon", reflectance = 0.0 },
	{ id = "golden", name = "Golden", bonus = 3, material = "Metal", reflectance = 0.25 },
}

-- The last 12 families also appear as Huge ducks in 5 special colorways.
GameConfig.HugeFamilyStart = 9
GameConfig.HugeColorways = {
	{ id = "sunset", name = "Sunset", hex = 0xFFB347 },
	{ id = "galaxy", name = "Galaxy", hex = 0x5478FF },
	{ id = "lava", name = "Lava", hex = 0xFF5A2B },
	{ id = "mintdream", name = "Mint Dream", hex = 0x7FE8C0 },
	{ id = "royal", name = "Royal", hex = 0x8E5CFF },
}

-- Map order. All maps are zones in one place.
GameConfig.MapOrder = { "pond_park", "bubble_bay", "mud_rally", "neon_speedway", "cosmic_pond" }

GameConfig.Maps = {
	pond_park = {
		id = "pond_park", order = 1, name = "Pond Park",
		tagline = "Where every quacker starts.",
		blurb = "Sunny grass, a lily pond and easy crates.",
		unlockCost = 0, center = { x = 0, y = 0, z = 0 },
		eggId = "pond_egg", raceFirstPrize = 150, botSpeed = 0.90,
		platformHalf = 55,
		breakable = { hp = 24, minCoins = 10, maxCoins = 20, count = 12, respawn = 4, shape = "Crate", label = "Picnic Crate", color = 0xC98B4B, accent = 0xFFD23F },
		theme = { base = 0x63C76A, base2 = 0x4CAF5A, water = 0x3FB7F0, accent = 0xFFD23F, prop = 0x8B5A2B },
	},
	bubble_bay = {
		id = "bubble_bay", order = 2, name = "Bubble Bay",
		tagline = "Sudsy sand and big bubbles.",
		blurb = "Warm sand, bath bubbles and stronger sandcastles.",
		unlockCost = 2500, center = { x = 0, y = 0, z = 700 },
		eggId = "bubble_egg", raceFirstPrize = 600, botSpeed = 0.98,
		platformHalf = 55,
		breakable = { hp = 80, minCoins = 45, maxCoins = 80, count = 12, respawn = 4, shape = "Block", label = "Sandcastle", color = 0xE9CF8B, accent = 0x39A7E8 },
		theme = { base = 0xF2D48B, base2 = 0xE5C477, water = 0x35B5F2, accent = 0xFF8FC7, prop = 0xFFFFFF },
	},
	mud_rally = {
		id = "mud_rally", order = 3, name = "Mud Rally",
		tagline = "Tires, ruts and mud boulders.",
		blurb = "A messy rally track with heavy mud boulders.",
		unlockCost = 20000, center = { x = 0, y = 0, z = 1400 },
		eggId = "mud_egg", raceFirstPrize = 3000, botSpeed = 1.06,
		platformHalf = 55,
		breakable = { hp = 240, minCoins = 220, maxCoins = 380, count = 12, respawn = 5, shape = "Ball", label = "Mud Boulder", color = 0x7A5233, accent = 0x3A2A1D },
		theme = { base = 0x8B5E3C, base2 = 0x6F472C, water = 0x6E8B3D, accent = 0xFF8A2B, prop = 0x2A2A2A },
	},
	neon_speedway = {
		id = "neon_speedway", order = 4, name = "Neon Speedway",
		tagline = "A night race under neon lights.",
		blurb = "A glowing track with bright energy crates.",
		unlockCost = 150000, center = { x = 0, y = 0, z = 2100 },
		eggId = "neon_egg", raceFirstPrize = 14000, botSpeed = 1.14,
		platformHalf = 55,
		breakable = { hp = 700, minCoins = 1000, maxCoins = 1700, count = 12, respawn = 5, shape = "Block", label = "Neon Crate", color = 0x232C52, accent = 0xFF3DCE },
		theme = { base = 0x1B2140, base2 = 0x2A3260, water = 0x39F0FF, accent = 0xFF3DCE, prop = 0x3A4A9A },
	},
	cosmic_pond = {
		id = "cosmic_pond", order = 5, name = "Cosmic Pond",
		tagline = "The last pond before the stars.",
		blurb = "Purple moon rock, stardust and the best egg odds.",
		unlockCost = 1200000, center = { x = 0, y = 0, z = 2800 },
		eggId = "cosmic_egg", raceFirstPrize = 80000, botSpeed = 1.22,
		platformHalf = 55,
		breakable = { hp = 1800, minCoins = 5500, maxCoins = 9000, count = 10, respawn = 6, shape = "Ball", label = "Moon Rock", color = 0x5B4B8A, accent = 0x7FE7FF },
		theme = { base = 0x3B2C63, base2 = 0x2A1F4A, water = 0x7FE7FF, accent = 0xFFE36E, prop = 0x8E7CC3 },
	},
}

-- Map eggs use these rarity weights. Each table must sum to 1000.
GameConfig.EggWeights = {
	pond = { Common = 640, Uncommon = 270, Rare = 75, Epic = 13, Legendary = 1.8, Mythic = 0.19, Huge = 0.01 },
	bubble = { Common = 560, Uncommon = 300, Rare = 110, Epic = 25, Legendary = 4, Mythic = 0.9, Huge = 0.1 },
	mud = { Common = 450, Uncommon = 320, Rare = 170, Epic = 50, Legendary = 8, Mythic = 1.8, Huge = 0.2 },
	neon = { Common = 300, Uncommon = 300, Rare = 260, Epic = 110, Legendary = 25, Mythic = 4.5, Huge = 0.5 },
	cosmic = { Common = 120, Uncommon = 240, Rare = 330, Epic = 220, Legendary = 65, Mythic = 24, Huge = 1 },
	race = { Common = 180, Uncommon = 280, Rare = 320, Epic = 170, Legendary = 45, Mythic = 4.5, Huge = 0.5 },
}

-- Batch sizes for the quick hatch buttons (coin and token eggs only).
GameConfig.EggBatchSizes = { 3, 10 }

-- Egg blueprints. DuckCatalog turns these into full egg tables with outcomes.
GameConfig.EggBlueprints = {
	{ id = "pond_egg", name = "Pond Egg", mapId = "pond_park", costType = "coins", cost = 250, weightKey = "pond", pool = "all", blurb = "A sunny starter egg with a tiny chance for a Huge duck." },
	{ id = "bubble_egg", name = "Bubble Egg", mapId = "bubble_bay", costType = "coins", cost = 1000, weightKey = "bubble", pool = "all", blurb = "Better odds for Rare and Epic ducks." },
	{ id = "mud_egg", name = "Mud Egg", mapId = "mud_rally", costType = "coins", cost = 5000, weightKey = "mud", pool = "all", blurb = "Muddy luck. Good odds for Epic and Legendary ducks." },
	{ id = "neon_egg", name = "Neon Egg", mapId = "neon_speedway", costType = "coins", cost = 25000, weightKey = "neon", pool = "all", blurb = "Bright odds for Legendary and Mythic ducks." },
	{ id = "cosmic_egg", name = "Cosmic Egg", mapId = "cosmic_pond", costType = "coins", cost = 150000, weightKey = "cosmic", pool = "all", blurb = "The best coin egg odds in the game." },
	{ id = "race_egg", name = "Race Egg", mapId = nil, costType = "tokens", cost = 5, weightKey = "race", pool = "all", blurb = "Spend race tokens on a strong egg pool." },
	{ id = "lucky_egg", name = "Lucky Egg", costType = "robux", price = 49, productKey = "egg_lucky", pool = "curated", blurb = "One of 8 listed ducks. Rare or better.",
		picks = {
			{ rarity = "Rare", indices = { 3, 27, 51, 75 }, percent = 15 },
			{ rarity = "Epic", indices = { 2, 45 }, percent = 10 },
			{ rarity = "Legendary", indices = { 4, 28 }, percent = 10 },
		} },
	{ id = "epic_egg", name = "Epic Egg", costType = "robux", price = 199, productKey = "egg_epic", pool = "curated", blurb = "One of 6 listed ducks. Epic or better.",
		picks = {
			{ rarity = "Epic", indices = { 5, 60 }, percent = 20 },
			{ rarity = "Legendary", indices = { 8, 50 }, percent = 20 },
			{ rarity = "Mythic", indices = { 3, 70 }, percent = 10 },
		} },
	{ id = "huge_egg", name = "Huge Egg", costType = "robux", price = 799, productKey = "egg_huge", pool = "curated", blurb = "One of 4 listed Huge ducks. 25% each.",
		picks = {
			{ rarity = "Huge", indices = { 1, 15, 30, 45 }, percent = 25 },
		} },
}

-- Jeeps. speedBonus and coinBonus are fractions added to the player's totals.
GameConfig.JeepOrder = { "rust_bucket", "beach_cruiser", "mud_monster", "rally_racer", "neon_roadster", "cosmic_crawler", "champion_jeep", "golden_jeep" }

GameConfig.Jeeps = {
	rust_bucket = { id = "rust_bucket", order = 1, name = "Rust Bucket", unlock = "starter", cost = 0, currency = "coins", speedBonus = 0.05, coinBonus = 0.05, color = 0x8A9A5B, accent = 0x5C4A32, blurb = "A trusty starter jeep. It squeaks, but it moves." },
	beach_cruiser = { id = "beach_cruiser", order = 2, name = "Beach Cruiser", unlock = "coins", cost = 5000, currency = "coins", speedBonus = 0.10, coinBonus = 0.10, color = 0x39C6E8, accent = 0xFFE27A, blurb = "Sunny, smooth and ready for the boardwalk." },
	mud_monster = { id = "mud_monster", order = 3, name = "Mud Monster", unlock = "coins", cost = 35000, currency = "coins", speedBonus = 0.15, coinBonus = 0.15, color = 0x8B5A2B, accent = 0x2B2B2B, blurb = "Big tires. Bigger splashes." },
	rally_racer = { id = "rally_racer", order = 4, name = "Rally Racer", unlock = "coins", cost = 200000, currency = "coins", speedBonus = 0.20, coinBonus = 0.20, color = 0xFF5A3C, accent = 0xFFFFFF, blurb = "A striped track star with a loud horn." },
	neon_roadster = { id = "neon_roadster", order = 5, name = "Neon Roadster", unlock = "coins", cost = 1000000, currency = "coins", speedBonus = 0.25, coinBonus = 0.25, color = 0x6A3DF5, accent = 0x39F0FF, blurb = "Glows in the dark. Goes very fast." },
	cosmic_crawler = { id = "cosmic_crawler", order = 6, name = "Cosmic Crawler", unlock = "coins", cost = 5000000, currency = "coins", speedBonus = 0.30, coinBonus = 0.30, color = 0x4B3B8F, accent = 0xFFE36E, blurb = "A moon buggy built for the final pond." },
	champion_jeep = { id = "champion_jeep", order = 7, name = "Champion Jeep", unlock = "tokens", cost = 40, currency = "tokens", speedBonus = 0.35, coinBonus = 0.25, color = 0xFFC13B, accent = 0x1B2140, blurb = "Win races. Save 40 race tokens. Claim the crown." },
	golden_jeep = { id = "golden_jeep", order = 8, name = "Golden Jeep", unlock = "pass", passKey = "golden_jeep", cost = 0, currency = "robux", speedBonus = 0.30, coinBonus = 0.20, color = 0xFFD23F, accent = 0xFFF6C2, blurb = "Exclusive pass jeep. Shiny, speedy and golden." },
}

-- Coin upgrades. Cost for the next level = floor(baseCost * growth ^ currentLevel).
GameConfig.UpgradeOrder = { "power", "coin", "speed" }

GameConfig.Upgrades = {
	power = { id = "power", name = "Big Quack", stat = "Hit power", perLevel = 2, maxLevel = 15, baseCost = 150, growth = 1.6, perLevelText = "+2 hit power" },
	coin = { id = "coin", name = "Coin Jar", stat = "Coin bonus", perLevel = 0.05, maxLevel = 15, baseCost = 200, growth = 1.65, perLevelText = "+5% coins" },
	speed = { id = "speed", name = "Webbed Feet", stat = "Walk speed", perLevel = 0.02, maxLevel = 10, baseCost = 300, growth = 1.75, perLevelText = "+2% walk speed" },
}

-- Rebirth. Cost = floor(baseCost * costGrowth ^ rebirths), capped at maxLevel.
-- RebirthTiers list total bonuses at each tier. A higher tier replaces the last,
-- bonuses do not stack. maxLevel must match the top tier's minRebirths.
GameConfig.Rebirth = {
	baseCost = 100000,
	costGrowth = 1.6,
	coinBonusPerLevel = 0.25,
	maxLevel = 25,
}

GameConfig.RebirthTiers = {
	{ minRebirths = 0, name = "Fresh Waddler", blurb = "Every legend starts in Pond Park.", coinBonus = 0, hitBonus = 0, critBonus = 0, speedBonus = 0, tokenBonus = 0, luckyBonus = 0, upgradeDiscount = 0, goldenBonus = 1, startUpgrades = { power = 0, coin = 0, speed = 0 } },
	{ minRebirths = 1, name = "Quack Cadet", blurb = "+10% hit power.", coinBonus = 0, hitBonus = 0.10, critBonus = 0, speedBonus = 0, tokenBonus = 0, luckyBonus = 0, upgradeDiscount = 0, goldenBonus = 1, startUpgrades = { power = 0, coin = 0, speed = 0 } },
	{ minRebirths = 3, name = "Pond Pro", blurb = "+15% coins and +2% crit chance.", coinBonus = 0.15, hitBonus = 0.10, critBonus = 0.02, speedBonus = 0, tokenBonus = 0, luckyBonus = 0, upgradeDiscount = 0, goldenBonus = 1, startUpgrades = { power = 0, coin = 0, speed = 0 } },
	{ minRebirths = 6, name = "Crate Crusher", blurb = "+25% hit power, +5% Lucky Block duck chance and 10% cheaper upgrades.", coinBonus = 0.15, hitBonus = 0.25, critBonus = 0.02, speedBonus = 0, tokenBonus = 0, luckyBonus = 0.05, upgradeDiscount = 0.10, goldenBonus = 1, startUpgrades = { power = 1, coin = 1, speed = 0 } },
	{ minRebirths = 10, name = "Duck Baron", blurb = "+40% coins, +1 race token for 1st place, and start upgrades at 2/2/1.", coinBonus = 0.40, hitBonus = 0.25, critBonus = 0.02, speedBonus = 0, tokenBonus = 1, luckyBonus = 0.05, upgradeDiscount = 0.10, goldenBonus = 1, startUpgrades = { power = 2, coin = 2, speed = 1 } },
	{ minRebirths = 15, name = "Jeep Legend", blurb = "+10% speed, +5% crit chance and 20% cheaper upgrades.", coinBonus = 0.40, hitBonus = 0.25, critBonus = 0.05, speedBonus = 0.10, tokenBonus = 1, luckyBonus = 0.05, upgradeDiscount = 0.20, goldenBonus = 1, startUpgrades = { power = 2, coin = 2, speed = 1 } },
	{ minRebirths = 20, name = "Pond Champion", blurb = "+90% coins, +10% Lucky Block luck, x2 Golden Duck coins and start upgrades 4/4/2.", coinBonus = 0.90, hitBonus = 0.25, critBonus = 0.05, speedBonus = 0.10, tokenBonus = 1, luckyBonus = 0.10, upgradeDiscount = 0.20, goldenBonus = 2, startUpgrades = { power = 4, coin = 4, speed = 2 } },
	{ minRebirths = 25, name = "Cosmic Ruler", blurb = "+50% hit power, +140% coins, +2 race tokens for 1st place, 30% cheaper upgrades and start upgrades 6/6/3.", coinBonus = 1.40, hitBonus = 0.50, critBonus = 0.05, speedBonus = 0.10, tokenBonus = 2, luckyBonus = 0.10, upgradeDiscount = 0.30, goldenBonus = 2, startUpgrades = { power = 6, coin = 6, speed = 3 } },
}

-- Breakable tricks: combos, crits and Lucky Blocks.
GameConfig.Breakables = {
	critChance = 0.08,
	critPower = 2.5,
	comboWindow = 6,
	comboStep = 0.04,
	comboMax = 10,
	luckyBlockDuckChance = 0.10,
	luckyBlockCoinMult = 3.0,
}

-- Breakable kinds. normal uses the map's breakable look, strong is tougher and
-- pays more, lucky can drop coins or a duck from the map egg pool.
GameConfig.BreakableKinds = {
	normal = { id = "normal", name = "Normal", hpMult = 1, coinMult = 1 },
	strong = { id = "strong", name = "Strong", hpMult = 2.2, coinMult = 2.5, sizeMult = 1.12 },
	lucky = { id = "lucky", name = "Lucky Block", hpMult = 0.8, coinMult = 1, shape = "Block", color = 0x2BD9C9, accent = 0xFFD23F, label = "Lucky Block" },
}

-- Pattern of breakable kinds per map, repeated in order over the map's count.
GameConfig.BreakableMixes = {
	default = { "normal", "normal", "strong", "normal", "lucky", "normal", "strong", "normal", "normal", "lucky", "strong", "normal" },
	cosmic = { "normal", "strong", "lucky", "normal", "normal", "strong", "normal", "lucky", "normal", "normal" },
}

-- Index milestones. Count is the number of unique ducks discovered.
GameConfig.IndexMilestones = {
	{ count = 25, coins = 2500 },
	{ count = 100, coins = 15000 },
	{ count = 250, coins = 60000 },
	{ count = 500, coins = 250000 },
	{ count = 750, coins = 1000000 },
	{ count = 1020, coins = 5000000 },
}

-- Race types. Each map has one board per type. Distance is in progress units
-- (baseSpeed moves that many units per second). prizeMult multiplies the map's
-- raceFirstPrize before the placement share. jeep_only needs an equipped jeep.
GameConfig.RaceLeaderboardSize = 5
GameConfig.RaceLeaderboardStore = "JeepersGetDucked_RaceTimes_v1"
GameConfig.RaceTypeOrder = { "classic", "sprint", "rally", "jeep_only" }
GameConfig.RaceTypes = {
	classic = { id = "classic", name = "Duck Dash", blurb = "The classic race. A fair run for any duck team.", distance = 100, prizeMult = 1.0, tokensByPlace = { 3, 2, 1, 1 }, durationLimit = 45, botSpeedAdd = 0.0, boostAmount = 0.6, requiresJeep = false, color = 0xFFD23F },
	sprint = { id = "sprint", name = "Pond Sprint", blurb = "Short, fast and snappy. First to 60 wins.", distance = 60, prizeMult = 0.55, tokensByPlace = { 2, 1, 1, 1 }, durationLimit = 28, botSpeedAdd = 0.02, boostAmount = 0.5, requiresJeep = false, color = 0x6FE3B1 },
	rally = { id = "rally", name = "Long Rally", blurb = "A long test of taps and nerve. Bigger prize.", distance = 180, prizeMult = 2.2, tokensByPlace = { 4, 3, 2, 1 }, durationLimit = 75, botSpeedAdd = -0.03, boostAmount = 0.7, requiresJeep = false, color = 0x39A7E8 },
	jeep_only = { id = "jeep_only", name = "Jeep Rally", blurb = "Jeep only! Equip a jeep, then race for a big prize.", distance = 110, prizeMult = 1.7, tokensByPlace = { 4, 3, 2, 1 }, durationLimit = 48, botSpeedAdd = 0.06, boostAmount = 0.65, requiresJeep = true, color = 0xFF8A2B },
}

-- Race tuning. Placement arrays are ordered 1st, 2nd, 3rd, 4th.
GameConfig.Race = {
	distance = 100,
	baseSpeed = 3.0,
	boostAmount = 0.6,
	boostCooldown = 0.5,
	countdown = 2.5,
	durationLimit = 45,
	updateInterval = 0.12,
	placementCoinShare = { 1.0, 0.60, 0.40, 0.25 },
	tokensByPlace = { 3, 2, 1, 1 },
	botSurgeMin = 2.2,
	botSurgeMax = 3.8,
	botSurgeAmount = 0.4,
	botNames = { "Quack Norris", "Duck Rogers", "Fender Bender" },
}

-- Timed world events. One runs at a time on a server timer. The first event
-- starts after firstDelay seconds, then each event lasts its own duration and
-- a gap follows. Golden Ducks spawn on every map and pay coinsByMap when broken.
GameConfig.Events = {
	firstDelay = 90,
	gap = 150,
	order = { "golden_duck", "coin_rush", "jeep_rush" },
	announceChannel = "RBXGeneral",
	goldenDuck = {
		offset = { x = 17, z = -16 },
		hpByMap = { pond_park = 60, bubble_bay = 220, mud_rally = 700, neon_speedway = 2200, cosmic_pond = 6000 },
		coinsByMap = { pond_park = 3000, bubble_bay = 12000, mud_rally = 60000, neon_speedway = 300000, cosmic_pond = 1500000 },
	},
	types = {
		golden_duck = { id = "golden_duck", name = "Golden Duck Alert", short = "GOLDEN DUCK", blurb = "A Golden Duck is hiding on every map. Break it for a huge coin bonus!", duration = 120, color = 0xFFD23F, chat = "A Golden Duck has appeared on every map! Find it and break it for a big coin bonus." },
		coin_rush = { id = "coin_rush", name = "Coin Rush", short = "COIN RUSH x2", blurb = "All coins from breakables, races and index rewards are doubled!", duration = 90, color = 0x3DD68C, coinMult = 2, chat = "COIN RUSH! All coins are doubled for 90 seconds!" },
		jeep_rush = { id = "jeep_rush", name = "Jeep Rally Rush", short = "JEEP RUSH x3", blurb = "Race prizes are tripled while Jeep Rush is on!", duration = 120, color = 0x39A7E8, racePrizeMult = 3, chat = "JEEP RUSH! Race prizes are tripled for 120 seconds!" },
	},
}

-- Daily login rewards. The streak keeps counting up and the reward cycles
-- through these 7 days. A missed UTC day resets the streak to day 1.
GameConfig.DailyRewards = {
	days = {
		{ coins = 500, tokens = 0 },
		{ coins = 1000, tokens = 0 },
		{ coins = 2000, tokens = 1 },
		{ coins = 3500, tokens = 1 },
		{ coins = 5500, tokens = 2 },
		{ coins = 8000, tokens = 2 },
		{ coins = 12000, tokens = 5 },
	},
}

-- Daily quests: QuestDailyCount are picked from this pool each UTC day.
-- stat is a profile counter, and "max" style stats (maxCombo) keep the best.
GameConfig.QuestDailyCount = 3
GameConfig.QuestPool = {
	{ id = "break_25", stat = "breakables", target = 25, coins = 1200, tokens = 1, text = "Break %d breakables" },
	{ id = "break_50", stat = "breakables", target = 50, coins = 2500, tokens = 2, text = "Break %d breakables" },
	{ id = "hatch_5", stat = "hatches", target = 5, coins = 1000, tokens = 1, text = "Hatch %d eggs" },
	{ id = "hatch_12", stat = "hatches", target = 12, coins = 2800, tokens = 2, text = "Hatch %d eggs" },
	{ id = "win_1", stat = "raceWins", target = 1, coins = 1500, tokens = 2, text = "Win %d race" },
	{ id = "win_2", stat = "raceWins", target = 2, coins = 3500, tokens = 3, text = "Win %d races" },
	{ id = "race_3", stat = "races", target = 3, coins = 900, tokens = 1, text = "Finish %d races" },
	{ id = "combo_5", stat = "maxCombo", target = 5, coins = 1200, tokens = 1, text = "Reach a %d break combo" },
	{ id = "crit_10", stat = "crits", target = 10, coins = 800, tokens = 1, text = "Land %d critical hits" },
	{ id = "lucky_2", stat = "luckyBroken", target = 2, coins = 1600, tokens = 2, text = "Break %d Lucky Blocks" },
	{ id = "earn_5000", stat = "coinsEarned", target = 5000, coins = 1500, tokens = 1, text = "Earn %d coins from breaks and races" },
	{ id = "golden_1", stat = "goldenDucks", target = 1, coins = 3000, tokens = 3, text = "Break %d Golden Duck" },
}

-- Permanent achievements. stat uses the same counters as quests plus indexCount,
-- raceWins and rebirths. Value targets are lifetime bests.
GameConfig.Achievements = {
	{ id = "first_hatch", name = "First Quack", desc = "Hatch your first egg", stat = "ducksHatched", target = 1, coins = 500, tokens = 0 },
	{ id = "break_100", name = "Crate Crusher", desc = "Break 100 breakables", stat = "breakablesBroken", target = 100, coins = 2500, tokens = 1 },
	{ id = "break_1000", name = "Break Master", desc = "Break 1,000 breakables", stat = "breakablesBroken", target = 1000, coins = 15000, tokens = 5 },
	{ id = "combo_10", name = "Combo King", desc = "Reach a 10 break combo", stat = "maxCombo", target = 10, coins = 3000, tokens = 2 },
	{ id = "crit_100", name = "Critical Thinker", desc = "Land 100 critical hits", stat = "crits", target = 100, coins = 3000, tokens = 1 },
	{ id = "lucky_25", name = "Lucky Finder", desc = "Break 25 Lucky Blocks", stat = "luckyBroken", target = 25, coins = 5000, tokens = 3 },
	{ id = "golden_1", name = "Gold Rush", desc = "Break a Golden Duck", stat = "goldenDucks", target = 1, coins = 5000, tokens = 3 },
	{ id = "hatch_100", name = "Egg Enthusiast", desc = "Hatch 100 eggs", stat = "ducksHatched", target = 100, coins = 6000, tokens = 2 },
	{ id = "race_10", name = "Road Racer", desc = "Finish 10 races", stat = "racesRun", target = 10, coins = 3000, tokens = 2 },
	{ id = "win_10", name = "Winner Winner", desc = "Win 10 races", stat = "raceWins", target = 10, coins = 8000, tokens = 5 },
	{ id = "collect_250", name = "Collector", desc = "Discover 250 ducks", stat = "indexCount", target = 250, coins = 10000, tokens = 3 },
	{ id = "collect_1020", name = "Pond Legend", desc = "Discover all 1,020 ducks", stat = "indexCount", target = 1020, coins = 100000, tokens = 25 },
	{ id = "rebirth_1", name = "New Cycle", desc = "Rebirth once", stat = "rebirths", target = 1, coins = 5000, tokens = 2 },
	{ id = "rebirth_10", name = "Cycle Master", desc = "Reach 10 rebirths", stat = "rebirths", target = 10, coins = 50000, tokens = 10 },
}

-- Player settings. Stored in the profile and synced with the server.
GameConfig.DefaultSettings = {
	musicVolume = 0.5,
	soundVolume = 0.8,
	cameraMode = "Normal",
	cameraShake = true,
	boostMode = "Tap",
	reducedEffects = false,
}

GameConfig.CameraModes = {
	Close = { name = "Close", fov = 62 },
	Normal = { name = "Normal", fov = 70 },
	Wide = { name = "Wide", fov = 82 },
}

-- Game pass tuning. Stats.lua adds these bonuses when the pass is owned.
-- All pass rewards are fixed and listed in the Shop. No pass gives a random item.
GameConfig.PassPerks = {
	vipCoinMult = 1.25,
	doubleCoinsMult = 2,
	speedBonus = 0.20,
	backpackSlots = 3,
	critChanceBonus = 0.07,
	comboWindowBonus = 3,
	comboMaxBonus = 5,
	luckyBlockDuckChanceBonus = 0.05,
	luckyBlockCoinMultBonus = 1.0,
	upgradeDiscount = 0.15,
	maxUpgradeDiscount = 0.50,
	raceSpeedBonus = 0.20,
	tokenMult = 1.5,
	goalCoinMult = 1.5,
	goldenDuckCoinMult = 2,
}

-- Game passes. Create each pass in the Roblox Creator Hub, then paste its ID
-- into the id field below. Price is only for display; the real price is set in Roblox.
-- Passes with redeem = true give a one-time reward. The reward is fixed and listed:
-- coins, race tokens and pets from the duck catalog. The player claims it once in the
-- Shop with the REDEEM button. Perk passes have no reward table and work at once.
GameConfig.PassOrder = {
	"vip", "double_coins", "speed", "crit_luck", "combo_master", "lucky_block",
	"big_backpack", "upgrade_saver", "race_pro", "token_magnet", "quest_bonus",
	"golden_touch", "auto_hatch", "golden_jeep",
	"starter_pack", "coin_vault", "pet_legendary", "pet_mythic", "pet_huge", "egg_party",
}

GameConfig.Passes = {
	-- Permanent perk passes.
	vip = { key = "vip", name = "VIP Duck Pass", price = 399, id = 0, blurb = "+25% coins, +2 duck slots and a VIP tag." },
	double_coins = { key = "double_coins", name = "Double Coins", price = 249, id = 0, blurb = "x2 coins from breakables, races and index rewards." },
	speed = { key = "speed", name = "Speedy Duck", price = 99, id = 0, blurb = "+20% walk speed. Stacks with your jeep." },
	crit_luck = { key = "crit_luck", name = "Lucky Quack", price = 199, id = 0, blurb = "+7% critical hit chance on breaks and Golden Ducks." },
	combo_master = { key = "combo_master", name = "Combo Quacker", price = 179, id = 0, blurb = "+3 s combo window and +5 max combo." },
	lucky_block = { key = "lucky_block", name = "Lucky Block Fan", price = 199, id = 0, blurb = "Lucky Blocks: +5% duck chance and x1.5 coins." },
	big_backpack = { key = "big_backpack", name = "Big Backpack", price = 249, id = 0, blurb = "+3 duck slots. Stacks with VIP." },
	upgrade_saver = { key = "upgrade_saver", name = "Handy Duck", price = 249, id = 0, blurb = "Upgrades cost 15% less. Stacks with rebirth tiers (max 50% off)." },
	race_pro = { key = "race_pro", name = "Race Pro", price = 249, id = 0, blurb = "+20% race speed in every race type." },
	token_magnet = { key = "token_magnet", name = "Token Magnet", price = 149, id = 0, blurb = "+50% race tokens from every race you finish (at least 1)." },
	quest_bonus = { key = "quest_bonus", name = "Goal Getter", price = 149, id = 0, blurb = "+50% coins from daily rewards, quests and achievements." },
	golden_touch = { key = "golden_touch", name = "Golden Touch", price = 199, id = 0, blurb = "x2 coins from Golden Ducks. Stacks with your rebirth tier." },
	auto_hatch = { key = "auto_hatch", name = "Auto-Hatch", price = 149, id = 0, blurb = "Opens the current map egg every 5 seconds when you can pay." },
	golden_jeep = { key = "golden_jeep", name = "Golden Jeep", price = 299, id = 0, blurb = "Exclusive Golden Jeep: +30% speed and +20% coins." },
	-- One-time redeemable passes. Buy the pass, then tap REDEEM in the Shop.
	starter_pack = { key = "starter_pack", name = "Quack Starter Pack", price = 99, id = 0, redeem = true, blurb = "5,000 coins, 5 race tokens and Midnight Pond Quacker (Rare pet).", reward = { coins = 5000, tokens = 5, ducks = { "d_pond_midnight_classic" }, eggName = "Starter Egg" } },
	coin_vault = { key = "coin_vault", name = "Coin Vault Pass", price = 599, id = 0, redeem = true, blurb = "50,000 coins.", reward = { coins = 50000 } },
	pet_legendary = { key = "pet_legendary", name = "Legendary Pet Pass", price = 199, id = 0, redeem = true, blurb = "Rainbow Star Sprinter (Legendary pet).", reward = { ducks = { "d_star_rainbow_classic" }, eggName = "Legendary Pet Egg" } },
	pet_mythic = { key = "pet_mythic", name = "Mythic Pet Pass", price = 399, id = 0, redeem = true, blurb = "Rainbow Golden Cosmic Quacker (Mythic pet).", reward = { ducks = { "d_cosmic_rainbow_golden" }, eggName = "Mythic Pet Egg" } },
	pet_huge = { key = "pet_huge", name = "Huge Pet Pass", price = 799, id = 0, redeem = true, blurb = "Huge Galaxy Cosmic Quacker (Huge pet).", reward = { ducks = { "h_cosmic_galaxy" }, eggName = "Huge Pet Egg" } },
	egg_party = { key = "egg_party", name = "Egg Party Pass", price = 349, id = 0, redeem = true, blurb = "3 Legendary pets: Rainbow Pond Quacker, Rainbow Star Sprinter, Rainbow Cosmic Quacker.", reward = { ducks = { "d_pond_rainbow_classic", "d_star_rainbow_classic", "d_cosmic_rainbow_classic" }, eggName = "Golden Egg" } },
}

-- Developer products. Create each product in the Roblox Creator Hub, then paste
-- its ID into the id field below. Coin pack amounts are fixed and never multiplied.
GameConfig.ProductOrder = { "coins_1000", "coins_5000", "coins_25000", "coins_100000", "egg_lucky", "egg_epic", "egg_huge" }

GameConfig.Products = {
	coins_1000 = { key = "coins_1000", name = "Pocket of Coins", price = 25, id = 0, kind = "coins", amount = 1000, blurb = "+1,000 coins" },
	coins_5000 = { key = "coins_5000", name = "Bucket of Coins", price = 99, id = 0, kind = "coins", amount = 5000, blurb = "+5,000 coins" },
	coins_25000 = { key = "coins_25000", name = "Truck of Coins", price = 399, id = 0, kind = "coins", amount = 25000, blurb = "+25,000 coins" },
	coins_100000 = { key = "coins_100000", name = "Mountain of Coins", price = 1299, id = 0, kind = "coins", amount = 100000, blurb = "+100,000 coins" },
	egg_lucky = { key = "egg_lucky", name = "Lucky Egg", price = 49, id = 0, kind = "paidEgg", eggId = "lucky_egg", fallbackCoins = 1500, blurb = "One of 8 listed ducks. Rare or better." },
	egg_epic = { key = "egg_epic", name = "Epic Egg", price = 199, id = 0, kind = "paidEgg", eggId = "epic_egg", fallbackCoins = 6000, blurb = "One of 6 listed ducks. Epic or better." },
	egg_huge = { key = "egg_huge", name = "Huge Egg", price = 799, id = 0, kind = "paidEgg", eggId = "huge_egg", fallbackCoins = 25000, blurb = "One of 4 listed Huge ducks. 25% each." },
}

return GameConfig
