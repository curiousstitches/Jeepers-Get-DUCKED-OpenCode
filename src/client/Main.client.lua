--!nocheck
-- src/client/Main.client.lua
-- Client entry: builds the whole interface, pet rigs, shop, races and effects.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local DuckCatalog = require(Shared.DuckCatalog)
local Formulas = require(Shared.Formulas)
local Util = require(Shared.Util)
local AssetIds = require(Shared.AssetIds)
local Layout = require(Shared.Layout)
local Theme = require(script.Parent.Theme)
local Visuals = require(script.Parent.Visuals)
local T = Theme.C

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = Remotes:WaitForChild("Request")
local StateEvent = Remotes:WaitForChild("State")
local CollectionEvent = Remotes:WaitForChild("Collection")
local NoticeEvent = Remotes:WaitForChild("Notice")
local HatchResultEvent = Remotes:WaitForChild("HatchResult")
local FxEvent = Remotes:WaitForChild("Fx")
local RaceUpdateEvent = Remotes:WaitForChild("RaceUpdate")
local HatchBatchEvent = Remotes:WaitForChild("HatchBatch")
local WorldEventEvent = Remotes:WaitForChild("WorldEvent")
local RaceBoardEvent = Remotes:WaitForChild("RaceBoard")

-- ============================================================================
-- Shared client state
-- ============================================================================
local state = nil
local collection = { inventory = {}, index = {} }
local activePanel = nil
local shopTab = "coins"
local indexFilter = "All"
local pages = { pets = 1, index = 1 }
local raceCooldownLabel = nil
local raceRefreshToken = 0
local toastOrder = 0
local hatchQueue = {}
local hatchShowing = false
local raceView = {
	active = false,
	phase = "",
	data = nil,
	markers = {},
	targets = {},
	racerKey = nil,
	countdownEndsAt = 0,
	prevPhase = "",
	distance = 100,
}
local rankLabels = { "1st", "2nd", "3rd", "4th" }

-- Responsive layout and player settings.
local UI = nil
local raceLaneSpacing = 72
local raceLaneHeight = 64
local localSettings = {}
for key, value in pairs(GameConfig.DefaultSettings) do
	localSettings[key] = value
end
local eventData = nil
local comboExpiresAt = 0
local goalsTab = "daily"
local raceTypeSelected = "classic"
local raceBoards = {}
local raceBoardMap = nil
local raceBoardRequestAt = 0
local petFilter = { rarity = "All", family = "All", finish = "All", sort = "best" }
local boostHeld = false
local musicSound = nil
local eventBanner, eventNameLabel, eventBlurbLabel, eventTickerLabel = nil, nil, nil, nil
local comboChip, comboChipLabel = nil, nil
local dailyButton, quickBestButton = nil, nil

-- Forward declarations for functions used by UI callbacks and builders.
local openPanel, closePanel, rebuildPanel
local showToast, showOddsModal, showConfirmModal, showPickerModal, scheduleRaceRefresh
local applyLayout, refreshMusic, applyLocalSettings

local function playSound(name)
	local id = AssetIds.Sounds and AssetIds.Sounds[name]
	if type(id) == "string" and id ~= "" then
		local volume = 0.45 * (localSettings.soundVolume or 0.8)
		if volume <= 0 then
			return
		end
		local sound = Instance.new("Sound")
		sound.Name = "JGD_" .. name
		sound.SoundId = id
		sound.Volume = volume
		sound.Parent = SoundService
		sound:Play()
		task.delay(8, function()
			if sound.Parent then
				sound:Destroy()
			end
		end)
	end
end

local function sendRequest(action, args, silent)
	if not state then
		return
	end
	if not silent then
		playSound("Click")
	end
	Request:FireServer(action, args or {})
end

local function pctSmart(value)
	if value >= 0.01 then
		return Util.pct(value, 2)
	elseif value >= 0.0001 then
		return Util.pct(value, 5)
	end
	return Util.pct(value, 7)
end

-- Summarize a paid egg's odds by rarity for the card line: "Rare 60% | Epic 20% ..."
local function eggOddsSummary(egg)
	local totals = {}
	local order = {}
	for _, outcome in ipairs(egg.outcomes or {}) do
		local duck = DuckCatalog.ById[outcome.duckId]
		if duck then
			if totals[duck.rarity] == nil then
				totals[duck.rarity] = 0
				order[#order + 1] = duck.rarity
			end
			totals[duck.rarity] += outcome.percent
		end
	end
	table.sort(order, function(a, b)
		return GameConfig.Rarities[a].tier < GameConfig.Rarities[b].tier
	end)
	local parts = {}
	for _, rarityName in ipairs(order) do
		parts[#parts + 1] = rarityName .. " " .. Util.pct(totals[rarityName], 2)
	end
	return table.concat(parts, " | ")
end

local function hugeChance(egg)
	local chance = 0
	for _, row in ipairs(DuckCatalog.rarityOdds(egg)) do
		if row.rarity == "Huge" then
			chance = row.percent
		end
	end
	return chance
end

local function setButtonStyle(btn, text, enabled, primaryHex)
	btn.Text = text
	btn.BackgroundColor3 = Theme.color(enabled and (primaryHex or T.accent) or T.disabledBg)
	btn.TextColor3 = Theme.color(enabled and T.dark or T.disabledText)
	btn.AutoButtonColor = enabled == true
end

-- ============================================================================
-- Root UI
-- ============================================================================
local gui = Theme.new("ScreenGui", {
	Name = "JGD_UI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 5,
}, playerGui)
-- Keep everything inside phone notches and the Roblox top bar when supported.
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)

local root = Theme.new("Frame", {
	Name = "Root",
	Size = UDim2.fromOffset(1280, 720),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	BackgroundTransparency = 1,
}, gui)

local uiScale = Theme.new("UIScale", { Scale = 1 }, root)

-- Logo.
local starterDef = DuckCatalog.ById[GameConfig.StarterDuckId] or DuckCatalog.All[1]
local logoBadge = Theme.duckBadge(root, starterDef, 46)
logoBadge.Position = UDim2.fromOffset(16, 10)
logoBadge.Size = UDim2.fromOffset(46, 46)
local logoTitle = Theme.label(root, "JEEPERS GET DUCKED", {
	Position = UDim2.fromOffset(76, 12),
	Size = UDim2.fromOffset(300, 28),
	Font = Enum.Font.GothamBlack,
	TextSize = 24,
	TextColor3 = Theme.color(T.accent),
	TextScaled = false,
})
local logoSub = Theme.label(root, "HATCH. SMASH. RACE.", {
	Position = UDim2.fromOffset(78, 39),
	Size = UDim2.fromOffset(260, 16),
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	TextColor3 = Theme.color(T.muted),
})

local function makePill(x, width, iconLetter, iconHex, startingText)
	local frame = Theme.new("Frame", {
		Position = UDim2.fromOffset(x, 16),
		Size = UDim2.fromOffset(width, 44),
		BackgroundColor3 = Theme.color(T.panel),
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
	}, root)
	Theme.corner(frame, 22)
	Theme.stroke(frame, T.stroke, 1, 0.35)
	local icon = Theme.new("Frame", {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = Theme.color(iconHex),
		BorderSizePixel = 0,
	}, frame)
	Theme.corner(icon, 999)
	Theme.label(icon, iconLetter, {
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.GothamBlack,
		TextSize = 13,
		TextColor3 = Theme.color(T.dark),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local label = Theme.label(frame, startingText, {
		Position = UDim2.fromOffset(44, 6),
		Size = UDim2.new(1, -52, 0, 32),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	return label, frame
end

local coinValue, coinPill = makePill(372, 188, "C", T.accent, "0 coins")
local tokenValue, tokenPill = makePill(572, 188, "R", T.mint, "0 tokens")
local rebirthValue, rebirthPill = makePill(772, 156, "P", 0xB58CFF, "Rebirth 0")

local mapChip = Theme.new("Frame", {
	Position = UDim2.fromOffset(940, 14),
	Size = UDim2.fromOffset(320, 48),
	BackgroundColor3 = Theme.color(T.panel),
	BackgroundTransparency = 0.05,
	BorderSizePixel = 0,
}, root)
Theme.corner(mapChip, 14)
Theme.stroke(mapChip, T.stroke, 1, 0.35)
local mapNameLabel = Theme.label(mapChip, "Pond Park", {
	Position = UDim2.fromOffset(14, 3),
	Size = UDim2.new(1, -28, 0, 22),
	Font = Enum.Font.GothamBlack,
	TextSize = 16,
	TextColor3 = Theme.color(T.accent),
	TextXAlignment = Enum.TextXAlignment.Right,
})
local mapStatsLabel = Theme.label(mapChip, "Hit 7  |  Coins x1.27  |  Speed +5%", {
	Position = UDim2.fromOffset(14, 24),
	Size = UDim2.new(1, -28, 0, 18),
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = Theme.color(T.muted),
	TextXAlignment = Enum.TextXAlignment.Right,
})

-- Sidebar.
local SIDEBAR = {
	{ name = "shop", label = "Shop", hex = T.accent },
	{ name = "eggs", label = "Eggs", hex = T.orange },
	{ name = "race", label = "Race", hex = T.accent2 },
	{ name = "pets", label = "Pets", hex = T.mint },
	{ name = "index", label = "Index", hex = 0xB58CFF },
	{ name = "maps", label = "Maps", hex = 0x62D98A },
	{ name = "upgrades", label = "Upgrades", hex = 0xFFB347 },
	{ name = "garage", label = "Garage", hex = 0x4CA8FF },
	{ name = "goals", label = "Goals", hex = 0xFFC13B },
	{ name = "settings", label = "Settings", hex = 0x9FB6CC },
}
local sidebar = Theme.new("Frame", {
	Position = UDim2.fromOffset(16, 68),
	Size = UDim2.fromOffset(160, 425),
	BackgroundTransparency = 1,
}, root)
local sidebarLayout = Theme.new("UIGridLayout", {
	CellSize = UDim2.fromOffset(160, 38),
	CellPadding = UDim2.fromOffset(5, 5),
	FillDirection = Enum.FillDirection.Horizontal,
	MaxColumns = 1,
	SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Left,
	VerticalAlignment = Enum.VerticalAlignment.Top,
}, sidebar)
local sidebarButtons = {}

for index, item in ipairs(SIDEBAR) do
	local button = Theme.new("TextButton", {
		Size = UDim2.fromOffset(160, 38),
		LayoutOrder = index,
		BackgroundColor3 = Theme.color(T.panel),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = true,
	}, sidebar)
	Theme.corner(button, 12)
	Theme.stroke(button, T.stroke, 1, 0.4)
	local bar = Theme.new("Frame", {
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.fromOffset(5, 18),
		BackgroundColor3 = Theme.color(item.hex),
		BorderSizePixel = 0,
	}, button)
	Theme.corner(bar, 3)
	local label = Theme.label(button, item.label, {
		Position = UDim2.fromOffset(22, 0),
		Size = UDim2.new(1, -28, 1, 0),
		Font = Enum.Font.GothamBold,
		TextSize = 17,
	})
	sidebarButtons[item.name] = { button = button, label = label, bar = bar, item = item }
	button.Activated:Connect(function()
		if activePanel == item.name then
			closePanel()
		else
			openPanel(item.name)
		end
	end)
end

-- Shortcut buttons under the sidebar: Auto-Hatch, Equip Best, Daily reward.
local function makeHudShortcut(text, onClick)
	local btn = Theme.new("TextButton", {
		Position = UDim2.fromOffset(16, 500),
		Size = UDim2.fromOffset(160, 40),
		BackgroundColor3 = Theme.color(T.panel2),
		Text = text,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Theme.color(T.text),
		BorderSizePixel = 0,
	}, root)
	Theme.corner(btn, 10)
	Theme.stroke(btn, T.stroke, 1, 0.4)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = btn
	btn.Activated:Connect(onClick)
	return btn
end

local autoHatchButton = makeHudShortcut("AUTO-HATCH: OFF", function()
	sendRequest("ToggleAutoHatch")
end)
autoHatchButton.Visible = false
quickBestButton = makeHudShortcut("EQUIP BEST", function()
	sendRequest("EquipBest")
end)
quickBestButton.BackgroundColor3 = Theme.color(T.mint)
quickBestButton.TextColor3 = Theme.color(T.dark)
dailyButton = makeHudShortcut("CLAIM DAILY!", function()
	goalsTab = "daily"
	openPanel("goals")
end)
dailyButton.BackgroundColor3 = Theme.color(T.accent)
dailyButton.TextColor3 = Theme.color(T.dark)
dailyButton.Visible = false

-- Main panel frame. applyLayout sets the final size and position.
local panelFrame = Theme.new("Frame", {
	Name = "Panel",
	Position = UDim2.fromOffset(196, 92),
	Size = UDim2.fromOffset(1064, 600),
	BackgroundColor3 = Theme.color(T.panel),
	BackgroundTransparency = 0.02,
	BorderSizePixel = 0,
	Visible = false,
}, root)
Theme.corner(panelFrame, 20)
Theme.stroke(panelFrame, T.stroke, 1.5, 0.25)
local panelTitle = Theme.label(panelFrame, "", {
	Position = UDim2.fromOffset(22, 10),
	Size = UDim2.new(1, -90, 0, 32),
	Font = Enum.Font.GothamBlack,
	TextSize = 26,
	TextColor3 = Theme.color(T.text),
})
local panelSubtitle = Theme.label(panelFrame, "", {
	Position = UDim2.fromOffset(24, 42),
	Size = UDim2.new(1, -90, 0, 20),
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = Theme.color(T.muted),
	TextTruncate = Enum.TextTruncate.AtEnd,
})
local panelClose = Theme.miniButton(panelFrame, "X", T.coral, T.dark, 36, 34, true, function()
	closePanel()
end)
panelClose.AnchorPoint = Vector2.new(1, 0)
panelClose.Position = UDim2.new(1, -14, 0, 14)
local panelContent = Theme.new("Frame", {
	Position = UDim2.fromOffset(16, 66),
	Size = UDim2.fromOffset(1032, 518),
	BackgroundTransparency = 1,
}, panelFrame)

-- Toasts (top right). applyLayout places this under the top bar.
local toastContainer = Theme.new("Frame", {
	Position = UDim2.fromOffset(934, 74),
	Size = UDim2.fromOffset(326, 520),
	BackgroundTransparency = 1,
}, root)
local toastLayout = Theme.new("UIListLayout", {
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Top,
}, toastContainer)

-- Race overlay (built now, shown by server race updates).
local raceOverlay = Theme.new("Frame", {
	Name = "RaceOverlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.color(0x050D16),
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Visible = false,
}, root)
local raceDialog = Theme.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(980, 560),
	BackgroundColor3 = Theme.color(T.panel),
	BorderSizePixel = 0,
}, raceOverlay)
raceDialog.Name = "RaceDialog"
Theme.corner(raceDialog, 24)
Theme.stroke(raceDialog, T.accent2, 2.5, 0.1)
local raceTitleLabel = Theme.label(raceDialog, "Duck Race", {
	Position = UDim2.fromOffset(24, 14),
	Size = UDim2.new(1, -48, 0, 34),
	Font = Enum.Font.GothamBlack,
	TextSize = 26,
	TextColor3 = Theme.color(T.accent),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local raceSubtitleLabel = Theme.label(raceDialog, "Get ready...", {
	Position = UDim2.fromOffset(24, 50),
	Size = UDim2.new(1, -48, 0, 24),
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = Theme.color(T.text),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local raceTrackFrame = Theme.new("Frame", {
	Position = UDim2.fromOffset(24, 88),
	Size = UDim2.new(1, -48, 0, 300),
	BackgroundTransparency = 1,
}, raceDialog)
local raceBigLabel = Theme.label(raceDialog, "", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -80),
	Size = UDim2.new(1, -48, 0, 34),
	Font = Enum.Font.GothamBlack,
	TextSize = 24,
	TextColor3 = Theme.color(T.accent),
	TextXAlignment = Enum.TextXAlignment.Center,
})

local function makeBigButton(parent, text)
	local btn = Theme.new("TextButton", {
		Size = UDim2.fromOffset(320, 56),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		BackgroundColor3 = Theme.color(T.disabledBg),
		Text = text,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = Theme.color(T.disabledText),
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, parent)
	Theme.corner(btn, 16)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = btn
	return btn
end

local raceBoostButton = makeBigButton(raceDialog, "GET READY")
local holdNextAt = 0
raceBoostButton.Activated:Connect(function()
	if raceView.phase == "running" and localSettings.boostMode ~= "Hold" then
		Request:FireServer("RaceBoost", {})
	end
end)
raceBoostButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		boostHeld = true
	end
end)
raceBoostButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		boostHeld = false
	end
end)
local raceCloseButton = makeBigButton(raceDialog, "CLOSE")
raceCloseButton.Size = UDim2.fromOffset(240, 52)
raceCloseButton.Visible = false
raceCloseButton.Activated:Connect(function()
	raceOverlay.Visible = false
	raceView.phase = ""
	raceView.active = false
	raceView.data = nil
	boostHeld = false
	raceBoardMap = nil
	raceBoardRequestAt = 0
	raceBoards = {}
	playSound("Click")
	if activePanel == "race" then
		rebuildPanel()
	end
end)

-- Music (add an owned audio ID in AssetIds.Sounds.Music to hear it).
musicSound = Instance.new("Sound")
musicSound.Name = "JGD_Music"
musicSound.Looping = true
musicSound.Volume = 0
local musicId = AssetIds.Sounds and AssetIds.Sounds.Music
if type(musicId) == "string" and musicId ~= "" then
	musicSound.SoundId = musicId
	musicSound.Parent = SoundService
	musicSound.Volume = 0.38 * (localSettings.musicVolume or 0.5)
	musicSound:Play()
end
refreshMusic = function()
	if musicSound and musicSound.SoundId ~= "" then
		musicSound.Volume = 0.38 * (localSettings.musicVolume or 0.5)
		if musicSound.Volume > 0 and not musicSound.IsPlaying then
			musicSound:Play()
		end
	end
end

-- Timed world event banner (top of the panel column; shown only during an event).
eventBanner = Theme.new("Frame", {
	Name = "EventBanner",
	Position = UDim2.fromOffset(196, 68),
	Size = UDim2.fromOffset(1064, 34),
	BackgroundColor3 = Theme.color(T.panel2),
	BorderSizePixel = 0,
	Visible = false,
}, root)
Theme.corner(eventBanner, 10)
local eventBannerStroke = Theme.stroke(eventBanner, T.accent, 1.5, 0.2)
eventNameLabel = Theme.label(eventBanner, "EVENT", {
	Position = UDim2.fromOffset(12, 0),
	Size = UDim2.new(1, -190, 1, 0),
	Font = Enum.Font.GothamBlack,
	TextSize = 15,
	TextColor3 = Theme.color(T.accent),
	TextTruncate = Enum.TextTruncate.AtEnd,
})
eventBlurbLabel = Theme.label(eventBanner, "", {
	Position = UDim2.fromOffset(190, 0),
	Size = UDim2.new(1, -300, 1, 0),
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextColor3 = Theme.color(T.text),
	TextTruncate = Enum.TextTruncate.AtEnd,
})
eventTickerLabel = Theme.label(eventBanner, "0:00", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 2),
	Size = UDim2.fromOffset(96, 30),
	Font = Enum.Font.GothamBlack,
	TextSize = 18,
	TextColor3 = Theme.color(T.accent),
	TextXAlignment = Enum.TextXAlignment.Right,
})
-- Suppress the unused-variable warning for the banner stroke; kept for styling.
eventBannerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

-- Combo chip: shows the current break combo and its coin bonus.
comboChip = Theme.new("Frame", {
	Name = "ComboChip",
	Position = UDim2.fromOffset(530, 646),
	Size = UDim2.fromOffset(220, 46),
	BackgroundColor3 = Theme.color(T.panel),
	BorderSizePixel = 0,
	Visible = false,
}, root)
Theme.corner(comboChip, 14)
Theme.stroke(comboChip, T.orange, 2, 0.1)
comboChipLabel = Theme.label(comboChip, "COMBO x2  +4%", {
	Position = UDim2.fromOffset(8, 0),
	Size = UDim2.new(1, -16, 1, 0),
	Font = Enum.Font.GothamBlack,
	TextSize = 17,
	TextColor3 = Theme.color(T.orange),
	TextXAlignment = Enum.TextXAlignment.Center,
})

-- Loading overlay. It must be created after the HUD so it covers everything.
local loadingOverlay = Theme.new("Frame", {
	Name = "Loading",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.color(T.bg),
	BorderSizePixel = 0,
	Visible = true,
}, root)
Theme.label(loadingOverlay, "JEEPERS GET DUCKED", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.44),
	Size = UDim2.new(1, 0, 0, 54),
	Font = Enum.Font.GothamBlack,
	TextSize = 42,
	TextColor3 = Theme.color(T.accent),
	TextXAlignment = Enum.TextXAlignment.Center,
})
Theme.label(loadingOverlay, "Waking the ducks...", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.53),
	Size = UDim2.new(1, 0, 0, 26),
	Font = Enum.Font.Gotham,
	TextSize = 18,
	TextColor3 = Theme.color(T.muted),
	TextXAlignment = Enum.TextXAlignment.Center,
})

-- ============================================================================
-- Core UI helpers
-- ============================================================================
function showToast(text, tone)
	if not toastContainer or not text or text == "" then
		return
	end
	local toneHex = T.info
	if tone == "good" then
		toneHex = T.good
	elseif tone == "warn" then
		toneHex = T.warn
	elseif tone == "error" then
		toneHex = T.error
	end

	toastOrder += 1
	local toast = Theme.new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = toastOrder,
		BackgroundColor3 = Theme.color(T.panel),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
	}, toastContainer)
	Theme.corner(toast, 10)
	Theme.stroke(toast, toneHex, 1.5, 0.25)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = toast
	Theme.label(toast, tostring(text), {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextWrapped = true,
		TextColor3 = Theme.color(T.text),
	})

	local frames = {}
	for _, child in ipairs(toastContainer:GetChildren()) do
		if child:IsA("Frame") then
			frames[#frames + 1] = child
		end
	end
	table.sort(frames, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #frames > 6 do
		local old = table.remove(frames, 1)
		if old then
			old:Destroy()
		end
	end

	task.delay(4.5, function()
		if toast.Parent then
			toast:Destroy()
		end
	end)
end

local function updateHud()
	if not state then
		return
	end
	coinValue.Text = Util.fmt(state.coins) .. " coins"
	tokenValue.Text = tostring(state.raceTokens) .. " tokens"
	rebirthValue.Text = "Rebirth " .. tostring(state.rebirths)
	local map = GameConfig.Maps[state.mapId] or GameConfig.Maps.pond_park
	mapNameLabel.Text = map.name
	mapStatsLabel.Text = string.format(
		"Hit %d  |  Coins x%s  |  Speed +%s",
		math.floor(state.hitPower or 0),
		Util.fmt(state.coinMult or 1),
		Util.pct(((state.speedMult or 1) - 1) * 100, 1)
	)
	autoHatchButton.Visible = state.passes.auto_hatch == true
	if state.passes.auto_hatch then
		autoHatchButton.Text = state.autoHatch and "AUTO-HATCH: ON" or "AUTO-HATCH: OFF"
		autoHatchButton.BackgroundColor3 = Theme.color(state.autoHatch and T.accent or T.panel2)
		autoHatchButton.TextColor3 = Theme.color(state.autoHatch and T.dark or T.text)
	end
	local daily = state.daily
	dailyButton.Visible = daily ~= nil and daily.canClaim == true
	if daily and daily.canClaim then
		dailyButton.Text = ("DAILY: DAY %d!"):format(daily.dayIndex or 1)
	end
	if state.combo and state.combo >= 2 and (state.comboRemaining or 0) > 0 then
		comboExpiresAt = os.clock() + (state.comboRemaining or 0)
		comboChipLabel.Text = ("COMBO x%d  +%d%%"):format(state.combo, math.floor((state.combo - 1) * GameConfig.Breakables.comboStep * 100 + 0.5))
		comboChip.Visible = true
	else
		comboExpiresAt = 0
		comboChip.Visible = false
	end
end

local function updateSidebar()
	for name, entry in pairs(sidebarButtons) do
		local active = activePanel == name
		entry.button.BackgroundColor3 = Theme.color(active and T.accent or T.panel)
		entry.label.TextColor3 = Theme.color(active and T.dark or T.text)
		entry.bar.BackgroundColor3 = Theme.color(active and T.dark or entry.item.hex)
	end
end

function closePanel()
	activePanel = nil
	raceRefreshToken += 1
	raceCooldownLabel = nil
	panelFrame.Visible = false
	panelContent:ClearAllChildren()
	updateSidebar()
end

local PANEL_BUILDERS = {}

function rebuildPanel()
	if not activePanel or not state then
		return
	end
	panelContent:ClearAllChildren()
	raceCooldownLabel = nil
	local builder = PANEL_BUILDERS[activePanel]
	if not builder then
		return
	end
	local ok, err = pcall(builder)
	if not ok then
		warn("[UI] Panel '" .. tostring(activePanel) .. "' failed: " .. tostring(err))
		panelContent:ClearAllChildren()
		Theme.label(panelContent, "This panel hit an error. Close it and try again.\n" .. tostring(err), {
			Size = UDim2.new(1, 0, 1, 0),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextWrapped = true,
			TextColor3 = Theme.color(T.error),
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
end

function openPanel(name)
	activePanel = name
	panelFrame.Visible = true
	raceRefreshToken += 1
	playSound("Click")
	if name == "shop" then
		-- Check pass ownership again so the Shop shows new passes and redeem buttons.
		sendRequest("RefreshPasses", {}, true)
	end
	updateSidebar()
	rebuildPanel()
end

function scheduleRaceRefresh()
	raceRefreshToken += 1
	local token = raceRefreshToken
	task.spawn(function()
		while token == raceRefreshToken and activePanel == "race" and state and (state.raceReadyAt or 0) > os.time() do
			if raceCooldownLabel and raceCooldownLabel.Parent then
				raceCooldownLabel.Text = ("Next race ready in %ds"):format(math.max(0, (state.raceReadyAt or 0) - os.time()))
			end
			task.wait(0.25)
		end
		if token == raceRefreshToken and activePanel == "race" then
			rebuildPanel()
		end
	end)
end

local function writeCard(card, title, blurb, extra, rightPad, titleColor)
	local pad = (rightPad or 170) + 16
	Theme.label(card, title or "", {
		Position = UDim2.fromOffset(16, 9),
		Size = UDim2.new(1, -pad, 0, 24),
		Font = Enum.Font.GothamBlack,
		TextSize = 17,
		TextColor3 = Theme.color(titleColor or T.text),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	Theme.label(card, blurb or "", {
		Position = UDim2.fromOffset(16, 35),
		Size = UDim2.new(1, -pad, 0, 20),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = Theme.color(T.muted),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	if extra then
		Theme.label(card, extra, {
			Position = UDim2.fromOffset(16, 58),
			Size = UDim2.new(1, -pad, 0, 18),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = Theme.color(T.accent2),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end
end

local function cardAction(card, text, bgHex, enabled, width, onClick, xOffset)
	local btn = Theme.miniButton(card, text, bgHex, T.dark, width or 132, (UI and UI.btnH) or 36, enabled, onClick)
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.Position = UDim2.new(1, xOffset or -14, 0.5, 0)
	return btn
end

-- ============================================================================
-- Panel builders
-- ============================================================================

-- Shop ----------------------------------------------------------------------
PANEL_BUILDERS.shop = function()
	panelTitle.Text = "Shop"
	if state.devMode then
		panelSubtitle.Text = "TEST MODE is ON: buttons give items for free. Turn DEV_MODE off in GameConfig before you publish."
	else
		panelSubtitle.Text = "Coin packs and eggs use Robux. Game passes unlock forever for this account."
	end

	local tabs = {
		{ key = "coins", label = "Coin Packs" },
		{ key = "eggs", label = "Paid Eggs" },
		{ key = "passes", label = "Game Passes" },
	}
	for index, tab in ipairs(tabs) do
		local active = shopTab == tab.key
		local btn = Theme.miniButton(panelContent, tab.label, active and T.accent or T.panel2, active and T.dark or T.text, 176, 34, true, function()
			shopTab = tab.key
			rebuildPanel()
		end)
		btn.AnchorPoint = Vector2.new(0, 0)
		btn.Position = UDim2.fromOffset((index - 1) * 184, 0)
	end

	local scroll = Theme.scroll(panelContent)
	scroll.Position = UDim2.fromOffset(0, 46)
	scroll.Size = UDim2.new(1, 0, 1, -46)
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local function buyProduct(product)
		if state.devMode then
			sendRequest("TestPurchase", { key = product.key })
		elseif product.id and product.id > 0 then
			playSound("Click")
			MarketplaceService:PromptProductPurchase(player, product.id)
		else
			showToast("This product is not set up yet. Add its Robux product ID in GameConfig.", "warn")
		end
	end

	if shopTab == "coins" or shopTab == "eggs" then
		local wantEgg = shopTab == "eggs"
		for _, productKey in ipairs(GameConfig.ProductOrder) do
			local product = GameConfig.Products[productKey]
			local isEgg = product.kind == "paidEgg"
			if (wantEgg and isEgg) or ((not wantEgg) and product.kind == "coins") then
				if isEgg and not state.paidEggsAllowed then
					continue
				end
				local card = Theme.card(scroll, nextOrder(), 96)
				local buyWidth = 132
				local rightPad = 170
				local extra
				if isEgg then
					buyWidth = 126
					rightPad = 268
					local egg = DuckCatalog.EggById[product.eggId]
					extra = egg and ("Odds: " .. eggOddsSummary(egg)) or "Open odds before you buy."
					if egg then
						local oddsBtn = Theme.miniButton(card, "ODDS", T.panel3, T.text, 78, 34, true, function()
							showOddsModal(egg)
						end)
						oddsBtn.AnchorPoint = Vector2.new(1, 0.5)
						oddsBtn.Position = UDim2.new(1, -(14 + buyWidth + 8), 0.5, 0)
					end
				else
					extra = "Fixed amount. Coin boosts and passes never change coin packs."
				end
				writeCard(card, product.name, product.blurb, extra, rightPad)

				local enabled = state.devMode or (product.id and product.id > 0)
				local label
				if state.devMode then
					label = "TEST BUY"
				elseif product.id and product.id > 0 then
					label = "R$ " .. tostring(product.price)
				else
					label = "NOT SET UP"
				end
				cardAction(card, label, T.accent, enabled, buyWidth, function()
					buyProduct(product)
				end)
			end
		end
		if wantEgg and not state.paidEggsAllowed then
			local card = Theme.card(scroll, nextOrder(), 92)
			writeCard(card, "Paid random eggs are not available", "Roblox blocks paid random items for some accounts and regions. Coin eggs and Race Eggs still work.", nil, 20)
		end
	end

	if shopTab == "passes" then
		local redeemed = state.redeemedPasses or {}
		for _, passKey in ipairs(GameConfig.PassOrder) do
			local pass = GameConfig.Passes[passKey]
			local owned = state.passes[passKey] == true
			local isRedeem = pass.redeem == true
			local claimed = redeemed[passKey] == true
			local card = Theme.card(scroll, nextOrder(), 96)
			local statusText
			if isRedeem then
				if claimed then
					statusText = "Redeemed. This reward is already claimed."
				elseif owned then
					statusText = "Owned! Tap REDEEM to claim your one-time reward."
				else
					statusText = "One-time reward. Buy it, then tap REDEEM."
				end
			elseif owned then
				statusText = state.devMode and "Active on your account now. (TEST)" or "Active on your account now."
			else
				statusText = "Permanent unlock for this game."
			end
			writeCard(card, pass.name, pass.blurb, statusText, 162, owned and T.good or T.text)
			if isRedeem and owned and not claimed then
				cardAction(card, "REDEEM", T.good, true, 132, function()
					sendRequest("RedeemPass", { key = passKey })
				end)
			elseif owned then
				Theme.label(card, claimed and "REDEEMED" or (state.devMode and "OWNED (TEST)" or "OWNED"), {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -16, 0.5, 0),
					Size = UDim2.fromOffset(132, 36),
					Font = Enum.Font.GothamBlack,
					TextSize = 15,
					TextColor3 = Theme.color(T.good),
					TextXAlignment = Enum.TextXAlignment.Center,
				})
			else
				local enabled = state.devMode or (pass.id and pass.id > 0)
				local label
				if state.devMode then
					label = "TEST BUY"
				elseif pass.id and pass.id > 0 then
					label = "R$ " .. tostring(pass.price)
				else
					label = "NOT SET UP"
				end
				cardAction(card, label, T.accent, enabled, 132, function()
					if state.devMode then
						sendRequest("TestPurchase", { key = pass.key })
					elseif pass.id and pass.id > 0 then
						playSound("Click")
						MarketplaceService:PromptGamePassPurchase(player, pass.id)
					else
						showToast("This pass is not set up yet. Add its game pass ID in GameConfig.", "warn")
					end
				end)
			end
		end
	end
end

-- Eggs ----------------------------------------------------------------------
PANEL_BUILDERS.eggs = function()
	panelTitle.Text = "Eggs"
	panelSubtitle.Text = "Hatch at the stand or here. Coin eggs only open on their own map. All eggs show their odds."

	local scroll = Theme.scroll(panelContent)
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local function placeButton(card, text, bgHex, fgHex, width, xOffset, enabled, onClick)
		local btn = Theme.miniButton(card, text, bgHex, fgHex, width, 34, enabled, onClick)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, xOffset, 0.5, 0)
		return btn
	end

	local function addOddsButton(card, egg, xOffset)
		return placeButton(card, "ODDS", T.panel3, T.text, 72, xOffset or -148, true, function()
			showOddsModal(egg)
		end)
	end

	-- Hatch 1, 3 or 10 eggs. Buttons sit on the right side of the card.
	local function addBatchButtons(card, egg, balance)
		local function canPay(amount)
			return balance >= amount
		end
		placeButton(card, "x10", T.panel2, T.text, 64, -14, canPay(egg.cost * 10), function()
			sendRequest("HatchBatch", { eggId = egg.id, count = 10 })
		end)
		placeButton(card, "x3", T.panel2, T.text, 60, -82, canPay(egg.cost * 3), function()
			sendRequest("HatchBatch", { eggId = egg.id, count = 3 })
		end)
		local one = canPay(egg.cost)
		local placed = placeButton(card, one and "HATCH" or ("NEED " .. Util.fmt(egg.cost)), one and T.accent or T.panel3, one and T.dark or T.disabledText, 92, -146, one, function()
			sendRequest("HatchEgg", { eggId = egg.id })
		end)
		local odds = placeButton(card, "ODDS", T.panel3, T.text, 72, -246, true, function()
			showOddsModal(egg)
		end)
		return placed, odds
	end

	for _, mapId in ipairs(GameConfig.MapOrder) do
		local map = GameConfig.Maps[mapId]
		local egg = DuckCatalog.EggById[map.eggId]
		local isCurrent = state.mapId == mapId
		local unlocked = state.unlockedMaps[mapId] == true
		local card = Theme.card(scroll, nextOrder(), 96)
		local extra = string.format("Huge chance: %s  |  Tap ODDS for every tier.", pctSmart(hugeChance(egg)))
		if isCurrent then
			writeCard(card, egg.name .. "  -  " .. Util.fmt(egg.cost) .. " coins", egg.blurb, extra, 334, T.accent)
			addBatchButtons(card, egg, state.coins or 0)
		else
			writeCard(card, egg.name .. "  -  " .. Util.fmt(egg.cost) .. " coins", egg.blurb, extra, 268, T.text)
			addOddsButton(card, egg, -148)
			if unlocked then
				cardAction(card, "GO TO MAP", T.accent2, true, 126, function()
					sendRequest("TravelMap", { mapId = mapId })
				end)
			else
				cardAction(card, "LOCKED", T.panel3, false, 126, nil)
			end
		end
	end

	local raceEgg = DuckCatalog.EggById["race_egg"]
	if raceEgg then
		local card = Theme.card(scroll, nextOrder(), 96)
		local extra = string.format("Huge chance: %s  |  Earn tokens in any race.", pctSmart(hugeChance(raceEgg)))
		writeCard(card, "Race Egg  -  " .. tostring(raceEgg.cost) .. " race tokens", raceEgg.blurb, extra, 334)
		addBatchButtons(card, raceEgg, state.raceTokens or 0)
	end
end

-- Race panel ----------------------------------------------------------------
PANEL_BUILDERS.race = function()
	local map = GameConfig.Maps[state.mapId] or GameConfig.Maps.pond_park
	panelTitle.Text = "Races"
	panelSubtitle.Text = "Four race types on every map. No entry fee. Each type has its own board and top-times list."
	local contentW = (UI and UI.content.w) or 1032
	local tabGap = 6
	local tabW = math.max(90, math.floor((contentW - tabGap * 3) / 4))
	local tabH = (UI and UI.tallBtnH) or 34
	if type(raceTypeSelected) ~= "string" or not GameConfig.RaceTypes[raceTypeSelected] then
		raceTypeSelected = "classic"
	end
	for index, typeId in ipairs(GameConfig.RaceTypeOrder) do
		local t = GameConfig.RaceTypes[typeId]
		local active = typeId == raceTypeSelected
		local btn = Theme.miniButton(panelContent, t.name, active and T.accent or T.panel2, active and T.dark or T.text, tabW, tabH, true, function()
			if raceTypeSelected ~= typeId then
				raceTypeSelected = typeId
				rebuildPanel()
			end
		end)
		btn.AnchorPoint = Vector2.new(0, 0)
		btn.Position = UDim2.fromOffset((index - 1) * (tabW + tabGap), 0)
	end

	-- Ask the server for this map's times once, then again only after a race finishes.
	if raceBoardMap ~= state.mapId or os.clock() - raceBoardRequestAt > 5 then
		raceBoardRequestAt = os.clock()
		Request:FireServer("RaceBoard", { mapId = state.mapId })
	end

	local typeDef = GameConfig.RaceTypes[raceTypeSelected]
	local scroll = Theme.scroll(panelContent)
	scroll.Position = UDim2.fromOffset(0, tabH + 8)
	scroll.Size = UDim2.new(1, 0, 1, -(tabH + 8))
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local racing = raceView.active == true
	local cooldownLeft = math.max(0, (state.raceReadyAt or 0) - os.time())
	local jeepMissing = typeDef.requiresJeep and state.equippedJeep == nil
	local canStart = cooldownLeft <= 0 and not racing and not jeepMissing
	local eventMult = (eventData and eventData.active and eventData.racePrizeMult) or 1
	local prize = math.floor(map.raceFirstPrize * typeDef.prizeMult)
	local eventNote = (eventMult > 1) and ("  |  JEEP RUSH x" .. tostring(eventMult) .. "!") or ""

	local infoCard = Theme.card(scroll, nextOrder(), 104)
	local statusText
	if racing then
		statusText = "Finish the current race first."
	elseif cooldownLeft > 0 then
		statusText = ("Next race ready in %ds"):format(cooldownLeft)
	elseif jeepMissing then
		statusText = "Equip a jeep in the Garage to enter this race."
	else
		statusText = "Ready! Length " .. tostring(typeDef.distance) .. " units. No entry fee."
	end
	writeCard(
		infoCard,
		string.format("%s  -  %s", typeDef.name, map.name),
		typeDef.blurb,
		statusText .. "  |  First prize " .. Util.fmt(prize) .. " coins" .. eventNote,
		206,
		T.accent
	)
	raceCooldownLabel = nil
	local startLabel
	if racing then
		startLabel = "RACING"
	elseif cooldownLeft > 0 then
		startLabel = "WAIT " .. tostring(cooldownLeft) .. "s"
	elseif jeepMissing then
		startLabel = "NEED JEEP"
	else
		startLabel = "START RACE"
	end
	cardAction(infoCard, startLabel, T.accent, canStart, 190, function()
		if canStart then
		sendRequest("RaceStart", { type = raceTypeSelected })
		end
	end)
	if cooldownLeft > 0 and not racing then
		scheduleRaceRefresh()
	end

	-- Rewards for this race type and map.
	local rewardsCard = Theme.card(scroll, nextOrder(), 156)
	Theme.label(rewardsCard, string.format("REWARDS FOR %s (before coin boosts)", string.upper(typeDef.name)), {
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 0, 22),
		Font = Enum.Font.GothamBlack,
		TextSize = 14,
		TextColor3 = Theme.color(T.accent),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for place = 1, 4 do
		local rowY = 34 + (place - 1) * 29
		local baseCoins = math.floor(prize * (GameConfig.Race.placementCoinShare[place] or 0.25))
		local tokens = typeDef.tokensByPlace[place] or 1
		if place == 1 and (state.tokenBonus or 0) > 0 then
			tokens += state.tokenBonus
		end
		Theme.label(rewardsCard, (rankLabels[place] or tostring(place)) .. " place", {
			Position = UDim2.fromOffset(16, rowY),
			Size = UDim2.fromOffset(110, 28),
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextColor3 = Theme.color(place == 1 and T.accent or T.text),
		})
		Theme.label(rewardsCard, string.format("%s coins  +  %d race token%s", Util.fmt(baseCoins), tokens, tokens == 1 and "" or "s"), {
			Position = UDim2.fromOffset(132, rowY),
			Size = UDim2.new(1, -148, 0, 28),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = Theme.color(T.muted),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end

	-- Top times for this map and race type.
	local boardCard = Theme.card(scroll, nextOrder(), 216)
	Theme.label(boardCard, string.format("TOP TIMES  -  %s  -  %s", string.upper(typeDef.name), map.name), {
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 0, 22),
		Font = Enum.Font.GothamBlack,
		TextSize = 14,
		TextColor3 = Theme.color(T.accent),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local entries = (raceBoardMap == state.mapId and raceBoards[raceTypeSelected]) or {}
	if #entries == 0 then
		Theme.label(boardCard, "No finished times yet for this race type. Be the first on the board!", {
			Position = UDim2.fromOffset(16, 42),
			Size = UDim2.new(1, -32, 0, 28),
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextColor3 = Theme.color(T.muted),
		})
	else
		for index = 1, math.min(GameConfig.RaceLeaderboardSize, #entries) do
			local entry = entries[index]
			local rowY = 38 + (index - 1) * 32
			local isYou = entry.userId == player.UserId
			local rowColor = isYou and T.accent or T.text
			Theme.label(boardCard, "#" .. tostring(index), {
				Position = UDim2.fromOffset(16, rowY),
				Size = UDim2.fromOffset(40, 26),
				Font = Enum.Font.GothamBlack,
				TextSize = 15,
				TextColor3 = Theme.color(T.accent2),
			})
			Theme.label(boardCard, tostring(entry.name) .. (isYou and " (YOU)" or ""), {
				Position = UDim2.fromOffset(60, rowY),
				Size = UDim2.new(1, -190, 0, 26),
				Font = Enum.Font.GothamBold,
				TextSize = 15,
				TextColor3 = Theme.color(rowColor),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Theme.label(boardCard, string.format("%.2fs", (tonumber(entry.timeMs) or 0) / 1000), {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -16, 0, rowY),
				Size = UDim2.fromOffset(110, 26),
				Font = Enum.Font.GothamBlack,
				TextSize = 15,
				TextColor3 = Theme.color(rowColor),
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		end
	end
end

-- Maps panel ----------------------------------------------------------------
PANEL_BUILDERS.maps = function()
	panelTitle.Text = "Maps"
	panelSubtitle.Text = "Unlock the next map for tougher breakables, better egg odds and bigger race prizes."

	local scroll = Theme.scroll(panelContent)
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	for index, mapId in ipairs(GameConfig.MapOrder) do
		local map = GameConfig.Maps[mapId]
		local egg = DuckCatalog.EggById[map.eggId]
		local unlocked = state.unlockedMaps[mapId] == true
		local current = state.mapId == mapId
		local card = Theme.card(scroll, index, 102)
		local extra = string.format(
			"Breakables pay %s-%s  |  Egg %s  |  Race 1st %s  |  %s",
			Util.fmt(map.breakable.minCoins),
			Util.fmt(map.breakable.maxCoins),
			Util.fmt(egg.cost),
			Util.fmt(map.raceFirstPrize),
			unlocked and "UNLOCKED" or ("Unlock " .. Util.fmt(map.unlockCost) .. " coins")
		)
		writeCard(card, string.format("Map %d  -  %s", map.order, map.name), map.blurb, extra, 192, current and T.accent or T.text)

		if current then
			cardAction(card, "YOU ARE HERE", T.good, false, 168, nil)
		elseif unlocked then
			cardAction(card, "TRAVEL", T.accent2, true, 168, function()
				sendRequest("TravelMap", { mapId = mapId })
			end)
		else
			local previousId = GameConfig.MapOrder[map.order - 1]
			local previousUnlocked = previousId == nil or state.unlockedMaps[previousId] == true
			local canBuy = previousUnlocked and state.coins >= map.unlockCost
			local label
			if not previousUnlocked then
				label = "LOCKED"
			elseif state.coins >= map.unlockCost then
				label = "UNLOCK " .. Util.fmt(map.unlockCost)
			else
				label = "NEED " .. Util.fmt(map.unlockCost)
			end
			cardAction(card, label, T.accent, canBuy, 168, function()
				sendRequest("UnlockMap", { mapId = mapId })
			end)
		end
	end
end

-- Upgrades and Rebirth panel -----------------------------------------------
PANEL_BUILDERS.upgrades = function()
	panelTitle.Text = "Upgrades & Rebirth"
	panelSubtitle.Text = string.format(
		"Hit power %d  |  Coins x%s  |  Speed +%s  |  Rebirth %d  |  Tier %d: %s  |  Upgrade discount %s",
		math.floor(state.hitPower or 0),
		Util.fmt(state.coinMult or 1),
		Util.pct(((state.speedMult or 1) - 1) * 100, 1),
		state.rebirths or 0,
		state.tierIndex or 1,
		tostring(state.tierName or (GameConfig.RebirthTiers[1] and GameConfig.RebirthTiers[1].name) or ""),
		Util.pct((state.upgradeDiscount or 0) * 100, 0)
	)

	local scroll = Theme.scroll(panelContent)
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	local order = 0
	order += 1
	local tierIndex = state.tierIndex or 1
	local currentTier = GameConfig.RebirthTiers[tierIndex] or GameConfig.RebirthTiers[1]
	local nextTier = nil
	for _, tier in ipairs(GameConfig.RebirthTiers) do
		if tier.minRebirths > (state.rebirths or 0) then
			nextTier = tier
			break
		end
	end
	local tierCard = Theme.card(scroll, order, 96)
	writeCard(
		tierCard,
		string.format("Rebirth Tier %d: %s", tierIndex, tostring(state.tierName or currentTier.name)),
		tostring(currentTier.blurb or "Your rebirth tier bonuses are active."),
		nextTier and string.format("Next: %s at %d rebirths", nextTier.name, nextTier.minRebirths) or "Top rebirth tier reached!",
		20,
		T.accent
	)
	for _, upgradeId in ipairs(GameConfig.UpgradeOrder) do
		order += 1
		local def = GameConfig.Upgrades[upgradeId]
		local level = state.upgrades[upgradeId] or 0
		local maxed = level >= def.maxLevel
		local cost = Formulas.upgradeCost(upgradeId, level, state.upgradeDiscount or 0)
		local nowText
		if upgradeId == "power" then
			nowText = string.format("+%d hit power", level * def.perLevel)
		elseif upgradeId == "coin" then
			nowText = "+" .. Util.pct(level * def.perLevel * 100, 0) .. " coins"
		else
			nowText = "+" .. Util.pct(level * def.perLevel * 100, 0) .. " speed"
		end
		local card = Theme.card(scroll, order, 96)
		writeCard(
			card,
			string.format("%s  -  Level %d / %d", def.name, level, def.maxLevel),
			def.perLevelText .. " per level.",
			maxed and ("MAX LEVEL  |  Now: " .. nowText) or string.format("Next level: %s coins  |  Now: %s", Util.fmt(cost), nowText),
			172,
			maxed and T.good or T.text
		)
		local canBuy = not maxed and state.coins >= cost
		local label
		if maxed then
			label = "MAXED"
		elseif state.coins >= cost then
			label = "UPGRADE"
		else
			label = "NEED " .. Util.fmt(cost)
		end
		cardAction(card, label, T.accent, canBuy, 144, function()
			sendRequest("BuyUpgrade", { upgradeId = upgradeId })
		end)
	end

	order += 1
	local canRebirthLevel = Formulas.canRebirth(state.rebirths or 0)
	local cost = Formulas.rebirthCost(state.rebirths or 0)
	local bonusNow = math.floor(Formulas.rebirthCoinBonus(state.rebirths or 0) * 100 + 0.5)
	local bonusNext = math.floor(Formulas.rebirthCoinBonus((state.rebirths or 0) + 1) * 100 + 0.5)
	local nextRebirths = (state.rebirths or 0) + 1
	local currentTierDef, currentTierIndex = Formulas.rebirthTier(state.rebirths or 0)
	local nextTierDef, nextTierIndex = Formulas.rebirthTier(nextRebirths)
	local tierNote = (nextTierIndex > currentTierIndex) and ("Unlocks tier " .. nextTierDef.name .. "! ") or ("Tier: " .. currentTierDef.name .. ". ")
	local racing = raceView.active == true
	local card = Theme.card(scroll, order, 160)
	writeCard(
		card,
		"Rebirth " .. tostring(state.rebirths or 0),
		tierNote .. string.format("Now: +%d%% coins. After rebirth: +%d%% coins.", bonusNow, bonusNext),
		(not canRebirthLevel) and "MAX REBIRTH REACHED" or ("Cost: " .. Util.fmt(cost) .. " coins"),
		214,
		T.accent
	)
	Theme.label(card, "Resets coins, upgrades and map unlocks. Keeps ducks, jeeps, index and race tokens.", {
		Position = UDim2.fromOffset(16, 82),
		Size = UDim2.new(1, -230, 0, 20),
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Theme.color(T.muted),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local canRebirth = canRebirthLevel and state.coins >= cost and not racing
	local label
	if not canRebirthLevel then
		label = "MAXED"
	elseif racing then
		label = "RACING"
	elseif state.coins >= cost then
		label = "REBIRTH"
	else
		label = "NEED " .. Util.fmt(cost)
	end
	local rebirthButton = cardAction(card, label, T.accent, canRebirth, 190, function()
		showConfirmModal(
			"Rebirth " .. tostring(nextRebirths) .. "?",
			string.format("This resets your coins, upgrade levels (new tier starter upgrades apply) and map unlocks. After it you get +%d%% coins and stay in Pond Park. Ducks, jeeps, index, race tokens and wins stay with you.", bonusNext),
			function()
				sendRequest("Rebirth")
			end
		)
	end)
	rebirthButton.Size = UDim2.fromOffset(190, 46)
end

-- Garage panel --------------------------------------------------------------
PANEL_BUILDERS.garage = function()
	panelTitle.Text = "Garage"
	panelSubtitle.Text = "Attach one jeep to your lead duck. It follows you and adds speed and coin boost. One jeep at a time."

	local scroll = Theme.scroll(panelContent)
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	for index, jeepId in ipairs(GameConfig.JeepOrder) do
		local jeep = GameConfig.Jeeps[jeepId]
		local passOwned = jeep.unlock ~= "pass" or state.passes[jeep.passKey] == true
		local owned = jeep.unlock == "starter" or (jeep.unlock == "pass" and passOwned) or state.ownedJeeps[jeepId] == true
		local equipped = state.equippedJeep == jeepId
		local card = Theme.card(scroll, index, 96)
		local extra = string.format("+%s speed  |  +%s coins", Util.pct(jeep.speedBonus * 100, 0), Util.pct(jeep.coinBonus * 100, 0))
		if equipped then
			extra = extra .. "  |  Equipped now"
		end
		writeCard(card, jeep.name, jeep.blurb, extra, equipped and 272 or 190, equipped and T.good or T.text)

		if equipped then
			cardAction(card, "EQUIPPED", T.good, false, 126, nil)
			local remove = Theme.miniButton(card, "REMOVE", T.panel3, T.text, 100, 36, true, function()
				sendRequest("UnequipJeep")
			end)
			remove.AnchorPoint = Vector2.new(1, 0.5)
			remove.Position = UDim2.new(1, -148, 0.5, 0)
		elseif owned then
			cardAction(card, "EQUIP", T.accent, true, 140, function()
				sendRequest("EquipJeep", { jeepId = jeepId })
			end)
		elseif jeep.unlock == "pass" then
			cardAction(card, "GET PASS", T.accent, true, 140, function()
				shopTab = "passes"
				openPanel("shop")
			end)
		elseif jeep.unlock == "tokens" then
			local canBuy = state.raceTokens >= jeep.cost
			cardAction(card, canBuy and ("BUY " .. tostring(jeep.cost) .. " TOKENS") or ("NEED " .. tostring(jeep.cost) .. " TOKENS"), T.accent, canBuy, 160, function()
				sendRequest("BuyJeep", { jeepId = jeepId })
			end)
		else
			local canBuy = state.coins >= jeep.cost
			cardAction(card, canBuy and ("BUY " .. Util.fmt(jeep.cost)) or ("NEED " .. Util.fmt(jeep.cost)), T.accent, canBuy, 150, function()
				sendRequest("BuyJeep", { jeepId = jeepId })
			end)
		end
	end
end

-- Pets panel ----------------------------------------------------------------
PANEL_BUILDERS.pets = function()
	panelTitle.Text = "Pets"
	panelSubtitle.Text = string.format(
		"Equipped %d / %d  |  Hit power %d  |  Coins x%s",
		#state.equipped,
		state.petSlots,
		math.floor(state.hitPower or 0),
		Util.fmt(state.coinMult or 1)
	)

	local contentW = (UI and UI.content.w) or 1032
	local btnH = (UI and UI.btnH) or 36
	local btnGap = 6
	-- Build filter lists once from the catalog.
	if not petFilter._families then
		local seen, list = {}, {}
		for _, def in ipairs(DuckCatalog.All) do
			if not seen[def.familyName] then
				seen[def.familyName] = true
				list[#list + 1] = def.familyName
			end
		end
		table.sort(list)
		petFilter._families = { "All" }
		for _, name in ipairs(list) do
			petFilter._families[#petFilter._families + 1] = name
		end
	end
	if not petFilter._finishes then
		local seen, list = {}, {}
		for _, def in ipairs(DuckCatalog.All) do
			if not seen[def.finishName] then
				seen[def.finishName] = true
				list[#list + 1] = def.finishName
			end
		end
		table.sort(list)
		petFilter._finishes = { "All" }
		for _, name in ipairs(list) do
			petFilter._finishes[#petFilter._finishes + 1] = name
		end
	end
	local rarityOptions = { "All" }
	for _, rarityName in ipairs(GameConfig.RarityOrder) do
		rarityOptions[#rarityOptions + 1] = rarityName
	end
	local sortOptions = { "best", "rarity", "name", "count" }
	if not table.find(sortOptions, petFilter.sort) then
		petFilter.sort = "best"
	end
	local topButtons = {
		{
			text = "EQUIP BEST",
			bg = T.accent,
			fg = T.dark,
			onClick = function()
				sendRequest("EquipBest")
			end,
		},
		{
			text = "SORT: " .. string.upper(petFilter.sort),
			bg = T.panel2,
			fg = T.text,
			onClick = function()
				local index = table.find(sortOptions, petFilter.sort) or 1
				petFilter.sort = sortOptions[(index % #sortOptions) + 1]
				pages.pets = 1
				rebuildPanel()
			end,
		},
		{
			text = petFilter.rarity == "All" and "RARITY: ALL" or ("RARITY: " .. string.upper(petFilter.rarity)),
			bg = petFilter.rarity == "All" and T.panel2 or T.accent2,
			fg = petFilter.rarity == "All" and T.text or T.dark,
			onClick = function()
				showPickerModal("Filter by rarity", rarityOptions, petFilter.rarity, function(value)
					petFilter.rarity = value
					pages.pets = 1
					rebuildPanel()
				end)
			end,
		},
		{
			text = petFilter.family == "All" and "FAMILY: ALL" or ("FAMILY: " .. petFilter.family),
			bg = petFilter.family == "All" and T.panel2 or T.accent2,
			fg = petFilter.family == "All" and T.text or T.dark,
			onClick = function()
				showPickerModal("Filter by family", petFilter._families, petFilter.family, function(value)
					petFilter.family = value
					pages.pets = 1
					rebuildPanel()
				end)
			end,
		},
		{
			text = petFilter.finish == "All" and "FINISH: ALL" or ("FINISH: " .. string.upper(petFilter.finish)),
			bg = petFilter.finish == "All" and T.panel2 or T.accent2,
			fg = petFilter.finish == "All" and T.text or T.dark,
			onClick = function()
				showPickerModal("Filter by finish", petFilter._finishes, petFilter.finish, function(value)
					petFilter.finish = value
					pages.pets = 1
					rebuildPanel()
				end)
			end,
		},
	}
	local topBtnW = math.floor((contentW - btnGap * (#topButtons - 1)) / #topButtons)
	for index, spec in ipairs(topButtons) do
		local btn = Theme.miniButton(panelContent, spec.text, spec.bg, spec.fg, topBtnW, btnH, true, spec.onClick)
		btn.Position = UDim2.fromOffset((index - 1) * (topBtnW + btnGap), 0)
		btn.TextTruncate = Enum.TextTruncate.AtEnd
	end

	local scroll = Theme.scroll(panelContent)
	scroll.Position = UDim2.fromOffset(0, btnH + 10)
	scroll.Size = UDim2.new(1, 0, 1, -(btnH + 10 + 42))
	local gridCols = Layout.columns(contentW, 500, 2, 10)
	local cellW = math.floor((contentW - (gridCols - 1) * 10) / gridCols)
	Theme.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(cellW, 100),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	local ownedAll = {}
	local owned = {}
	for duckId, count in pairs(collection.inventory) do
		local def = DuckCatalog.ById[duckId]
		if def and count > 0 then
			ownedAll[#ownedAll + 1] = { def = def, count = count }
			local passes = (petFilter.rarity == "All" or def.rarity == petFilter.rarity)
				and (petFilter.family == "All" or def.familyName == petFilter.family)
				and (petFilter.finish == "All" or def.finishName == petFilter.finish)
			if passes then
				owned[#owned + 1] = { def = def, count = count }
			end
		end
	end
	table.sort(owned, function(a, b)
		if petFilter.sort == "rarity" then
			if a.def.tier ~= b.def.tier then
				return a.def.tier > b.def.tier
			end
			return DuckCatalog.compare(a.def, b.def)
		elseif petFilter.sort == "name" then
			return a.def.name < b.def.name
		elseif petFilter.sort == "count" then
			if a.count ~= b.count then
				return a.count > b.count
			end
			return DuckCatalog.compare(a.def, b.def)
		end
		return DuckCatalog.compare(a.def, b.def)
	end)

	local filterNote = string.format("Showing %d of %d ducks", #owned, #ownedAll)
	if petFilter.rarity ~= "All" or petFilter.family ~= "All" or petFilter.finish ~= "All" then
		filterNote ..= ". Filters are on."
	end
	Theme.label(panelContent, filterNote .. "  Same duck can be equipped more than once if you own copies.", {
		Position = UDim2.fromOffset(0, btnH + 4),
		Size = UDim2.new(1, 0, 0, 18),
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Theme.color(T.muted),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local pageSize = gridCols * 4
	local totalPages = math.max(1, math.ceil(#owned / pageSize))
	pages.pets = math.clamp(pages.pets, 1, totalPages)
	local startIndex = (pages.pets - 1) * pageSize + 1

	local equippedCounts = {}
	for _, duckId in ipairs(state.equipped) do
		equippedCounts[duckId] = (equippedCounts[duckId] or 0) + 1
	end

	if #owned == 0 then
		Theme.label(scroll, #ownedAll == 0 and "No ducks yet. Open the Eggs menu and hatch your first one." or "No ducks match these filters. Change RARITY, FAMILY or FINISH above.", {
			Size = UDim2.new(1, 0, 0, 60),
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextColor3 = Theme.color(T.muted),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	else
		for slot = 0, pageSize - 1 do
			local entry = owned[startIndex + slot]
			if not entry then
				break
			end
			local def = entry.def
			local card = Theme.new("Frame", {
				Size = UDim2.fromOffset(cellW, 100),
				LayoutOrder = slot + 1,
				BackgroundColor3 = Theme.color(T.panel2),
				BorderSizePixel = 0,
			}, scroll)
			Theme.corner(card, 12)
			Theme.stroke(card, def.rarityColor, 1.5, 0.35)

			local badge = Theme.duckBadge(card, def, 60)
			badge.Position = UDim2.fromOffset(10, 20)

			Theme.label(card, def.name, {
				Position = UDim2.fromOffset(80, 7),
				Size = UDim2.new(1, -212, 0, 32),
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				TextWrapped = true,
				TextColor3 = Theme.color(T.text),
				TextYAlignment = Enum.TextYAlignment.Top,
			})
			Theme.label(card, def.rarity, {
				Position = UDim2.fromOffset(80, 40),
				Size = UDim2.new(1, -212, 0, 16),
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextColor3 = Theme.color(def.rarityColor),
			})
			Theme.label(card, string.format("+%d power  |  +%s coins", def.power, Util.pct(def.coinBonus * 100, 0)), {
				Position = UDim2.fromOffset(80, 56),
				Size = UDim2.new(1, -212, 0, 16),
				Font = Enum.Font.Gotham,
				TextSize = 12,
				TextColor3 = Theme.color(T.muted),
			})
			local equippedCopies = equippedCounts[def.id] or 0
			Theme.label(card, string.format("Owned x%d  |  Equipped %d", entry.count, equippedCopies), {
				Position = UDim2.fromOffset(80, 72),
				Size = UDim2.new(1, -212, 0, 16),
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextColor3 = Theme.color(T.accent2),
			})

			local canEquip = equippedCopies < entry.count and #state.equipped < state.petSlots
			local equipLabel
			if equippedCopies >= entry.count then
				equipLabel = "ALL EQUIPPED"
			elseif #state.equipped >= state.petSlots then
				equipLabel = "SLOTS FULL"
			else
				equipLabel = "EQUIP"
			end
			local smallH = (UI and UI.btnSmallH) or 28
			local equipY = (smallH > 28) and 6 or 22
			local equipBtn = Theme.miniButton(card, equipLabel, T.accent, T.dark, 112, smallH, canEquip, function()
				sendRequest("EquipDuck", { duckId = def.id })
			end)
			equipBtn.AnchorPoint = Vector2.new(1, 0)
			equipBtn.Position = UDim2.new(1, -10, 0, equipY)

			local unequipBtn = Theme.miniButton(card, "UNEQUIP", T.panel3, T.text, 112, smallH, equippedCopies > 0, function()
				sendRequest("UnequipDuck", { duckId = def.id })
			end)
			unequipBtn.AnchorPoint = Vector2.new(1, 0)
			unequipBtn.Position = UDim2.new(1, -10, 0, equipY + smallH + 6)
		end
	end

	local pager = Theme.pager(panelContent, pages.pets, totalPages, function()
		pages.pets -= 1
		rebuildPanel()
	end, function()
		pages.pets += 1
		rebuildPanel()
	end)
	pager.Position = UDim2.new(0, 0, 1, -36)
end

-- Index panel ---------------------------------------------------------------
PANEL_BUILDERS.index = function()
	panelTitle.Text = "Duck Index"
	panelSubtitle.Text = "Discover all 1,020 ducks. Each discovery stays in your index, even after a rebirth."
	local contentW = (UI and UI.content.w) or 1032
	local mCols = Layout.columns(contentW, 160, 6, 6)
	local mGap = 6
	local mW = math.floor((contentW - (mCols - 1) * mGap) / mCols)
	local mRows = math.ceil(#GameConfig.IndexMilestones / mCols)
	local filterY = 42 + mRows * 68 + 6

	local discovered = 0
	for _ in pairs(collection.index) do
		discovered += 1
	end
	local total = DuckCatalog.TotalCount

	Theme.label(panelContent, string.format("Discovered %d / %d", discovered, total), {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(250, 32),
		Font = Enum.Font.GothamBlack,
		TextSize = 18,
		TextColor3 = Theme.color(T.text),
	})
	local barBg = Theme.new("Frame", {
		Position = UDim2.fromOffset(270, 9),
		Size = UDim2.new(1, -352, 0, 16),
		BackgroundColor3 = Theme.color(0x0E2236),
		BorderSizePixel = 0,
	}, panelContent)
	Theme.corner(barBg, 8)
	local barFill = Theme.new("Frame", {
		Size = UDim2.new(math.clamp(discovered / total, 0, 1), 0, 1, 0),
		BackgroundColor3 = Theme.color(T.accent),
		BorderSizePixel = 0,
	}, barBg)
	Theme.corner(barFill, 8)
	Theme.label(panelContent, Util.pct(discovered / total * 100, 1), {
		Position = UDim2.new(1, -72, 0, 0),
		Size = UDim2.fromOffset(72, 32),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Theme.color(T.accent),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	for index, milestone in ipairs(GameConfig.IndexMilestones) do
		local reached = discovered >= milestone.count
		local claimed = state.claimedMilestones[tostring(milestone.count)] == true
		local card = Theme.new("Frame", {
			Position = UDim2.fromOffset(((index - 1) % mCols) * (mW + mGap), 42 + math.floor((index - 1) / mCols) * 68),
			Size = UDim2.fromOffset(mW, 62),
			BackgroundColor3 = Theme.color(T.panel2),
			BorderSizePixel = 0,
		}, panelContent)
		Theme.corner(card, 12)
		Theme.stroke(card, claimed and T.good or (reached and T.accent or T.stroke), 1.2, reached and 0.15 or 0.45)
		Theme.label(card, tostring(milestone.count) .. " ducks", {
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.fromOffset(92, 20),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Theme.label(card, "+" .. Util.fmt(milestone.coins) .. " coins", {
			Position = UDim2.fromOffset(10, 27),
			Size = UDim2.fromOffset(92, 18),
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextColor3 = Theme.color(T.muted),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local btn = Theme.miniButton(card, claimed and "DONE" or (reached and "CLAIM" or "LOCKED"), T.accent, T.dark, 56, 28, reached and not claimed, function()
			sendRequest("ClaimIndex", { count = milestone.count })
		end)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, -6, 0.5, 0)
	end

	local filters = { "All", table.unpack(GameConfig.RarityOrder) }
	local fGap = 6
	local fW = math.min(96, math.floor((contentW - fGap * (#filters - 1)) / #filters))
	for index, filterName in ipairs(filters) do
		local active = indexFilter == filterName
		local btn = Theme.miniButton(panelContent, filterName, active and T.accent or T.panel2, active and T.dark or T.text, fW, 32, true, function()
			indexFilter = filterName
			pages.index = 1
			rebuildPanel()
		end)
		btn.AnchorPoint = Vector2.new(0, 0)
		btn.Position = UDim2.fromOffset((index - 1) * (fW + fGap), filterY)
	end

	local list
	if indexFilter == "All" then
		list = DuckCatalog.All
	else
		list = DuckCatalog.ByRarity[indexFilter] or {}
	end

	local scroll = Theme.scroll(panelContent)
	scroll.Position = UDim2.fromOffset(0, filterY + 42)
	scroll.Size = UDim2.new(1, 0, 1, -(filterY + 82))
	local gridCols = Layout.columns(contentW, 248, 4, 10)
	local cellW = math.floor((contentW - (gridCols - 1) * 10) / gridCols)
	Theme.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(cellW, 90),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	local pageSize = gridCols * 4
	local totalPages = math.max(1, math.ceil(#list / pageSize))
	pages.index = math.clamp(pages.index, 1, totalPages)
	local startIndex = (pages.index - 1) * pageSize + 1

	for slot = 0, pageSize - 1 do
		local def = list[startIndex + slot]
		if not def then
			break
		end
		local found = collection.index[def.id] == true
		local card = Theme.new("Frame", {
			Size = UDim2.fromOffset(cellW, 90),
			LayoutOrder = slot + 1,
			BackgroundColor3 = Theme.color(found and T.panel2 or T.panel),
			BorderSizePixel = 0,
		}, scroll)
		Theme.corner(card, 12)
		Theme.stroke(card, def.rarityColor, 1.2, found and 0.25 or 0.65)

		local badge = Theme.duckBadge(card, found and def or nil, 48)
		badge.Position = UDim2.fromOffset(10, 21)

		if found then
			Theme.label(card, def.name, {
				Position = UDim2.fromOffset(66, 7),
				Size = UDim2.new(1, -74, 0, 34),
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextWrapped = true,
				TextColor3 = Theme.color(T.text),
				TextYAlignment = Enum.TextYAlignment.Top,
			})
			Theme.label(card, def.rarity, {
				Position = UDim2.fromOffset(66, 42),
				Size = UDim2.new(1, -74, 0, 16),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = Theme.color(def.rarityColor),
			})
			Theme.label(card, string.format("Owned x%d  |  +%d power", collection.inventory[def.id] or 0, def.power), {
				Position = UDim2.fromOffset(66, 59),
				Size = UDim2.new(1, -74, 0, 16),
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextColor3 = Theme.color(T.muted),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		else
			Theme.label(card, "?", {
				Position = UDim2.fromOffset(66, 10),
				Size = UDim2.new(1, -74, 0, 28),
				Font = Enum.Font.GothamBlack,
				TextSize = 20,
				TextColor3 = Theme.color(0x8FA8C0),
			})
			Theme.label(card, def.rarity, {
				Position = UDim2.fromOffset(66, 42),
				Size = UDim2.new(1, -74, 0, 16),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = Theme.color(def.rarityColor),
			})
			Theme.label(card, "Not found yet", {
				Position = UDim2.fromOffset(66, 59),
				Size = UDim2.new(1, -74, 0, 16),
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextColor3 = Theme.color(T.muted),
			})
		end
	end

	local pager = Theme.pager(panelContent, pages.index, totalPages, function()
		pages.index -= 1
		pages.index = math.max(1, pages.index)
		rebuildPanel()
	end, function()
		pages.index += 1
		rebuildPanel()
	end)
	pager.Position = UDim2.new(0, 0, 1, -36)
end

-- Goals panel (daily, quests, achievements) ---------------------------------
PANEL_BUILDERS.goals = function()
	panelTitle.Text = "Goals"
	panelSubtitle.Text = "Daily rewards, daily quests and lifetime achievements. Rewards pay coins and race tokens."
	local contentW = (UI and UI.content.w) or 1032
	local tabs = {
		{ id = "daily", label = "DAILY REWARD" },
		{ id = "quests", label = "DAILY QUESTS" },
		{ id = "achievements", label = "ACHIEVEMENTS" },
	}
	local tabH = (UI and UI.tallBtnH) or 34
	local tabGap = 6
	local tabW = math.floor((contentW - tabGap * (#tabs - 1)) / #tabs)
	for index, tab in ipairs(tabs) do
		local active = goalsTab == tab.id
		local btn = Theme.miniButton(panelContent, tab.label, active and T.accent or T.panel2, active and T.dark or T.text, tabW, tabH, true, function()
			if goalsTab ~= tab.id then
				goalsTab = tab.id
				rebuildPanel()
			end
		end)
		btn.Position = UDim2.fromOffset((index - 1) * (tabW + tabGap), 0)
	end

	local scroll = Theme.scroll(panelContent)
	scroll.Position = UDim2.fromOffset(0, tabH + 10)
	scroll.Size = UDim2.new(1, 0, 1, -(tabH + 10))
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	if goalsTab == "daily" then
		local daily = state.daily or {}
		local days = GameConfig.DailyRewards.days
		local canClaim = daily.canClaim == true
		local dayIndex = math.clamp(tonumber(daily.dayIndex) or 1, 1, #days)
		local reward = days[dayIndex] or days[1]
		local streak = tonumber(daily.streak) or 0
		local head = Theme.card(scroll, nextOrder(), 92)
		local headline
		if canClaim then
			headline = string.format("Day %d reward is ready: +%s coins and +%d race tokens!", dayIndex, Util.fmt(reward.coins or 0), reward.tokens or 0)
		else
			local nextDay = days[(dayIndex % #days) + 1] or days[1]
			headline = string.format("Claimed today! Come back tomorrow for Day %d: +%s coins and +%d tokens.", ((dayIndex % #days) + 1), Util.fmt(nextDay.coins or 0), nextDay.tokens or 0)
		end
		writeCard(head, string.format("Login streak: %d day%s", streak, streak == 1 and "" or "s"), headline, "The streak counts up each UTC day you claim. Miss a day and it resets to Day 1.", 210, T.accent)
		cardAction(head, canClaim and "CLAIM" or "CLAIMED", canClaim and T.accent or T.good, canClaim, 180, function()
			sendRequest("ClaimDaily")
		end)

		local gridCard = Theme.card(scroll, nextOrder(), 190)
		Theme.label(gridCard, "7-DAY REWARD LOOP", {
			Position = UDim2.fromOffset(16, 8),
			Size = UDim2.new(1, -32, 0, 22),
			Font = Enum.Font.GothamBlack,
			TextSize = 14,
			TextColor3 = Theme.color(T.accent),
		})
		local cellGap = 8
		local cellW = math.floor((contentW - 32 - cellGap * (#days - 1)) / #days)
		for index, day in ipairs(days) do
			local isCurrent = index == dayIndex
			local isPast = index < dayIndex or (index == dayIndex and not canClaim and false)
			local cell = Theme.new("Frame", {
				Position = UDim2.fromOffset(16 + (index - 1) * (cellW + cellGap), 38),
				Size = UDim2.fromOffset(cellW, 136),
				BackgroundColor3 = Theme.color(isCurrent and T.panel3 or T.panel2),
				BorderSizePixel = 0,
			}, gridCard)
			Theme.corner(cell, 12)
			Theme.stroke(cell, isCurrent and T.accent or T.stroke, isCurrent and 2 or 1, isCurrent and 0.1 or 0.45)
			local dim = isPast and 0.55 or 1
			Theme.label(cell, "DAY " .. tostring(index), {
				Position = UDim2.fromOffset(4, 8),
				Size = UDim2.new(1, -8, 0, 20),
				Font = Enum.Font.GothamBlack,
				TextSize = 13,
				TextColor3 = Theme.color(isCurrent and T.accent or T.muted),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			Theme.label(cell, Util.fmt(day.coins or 0), {
				Position = UDim2.fromOffset(4, 36),
				Size = UDim2.new(1, -8, 0, 22),
				Font = Enum.Font.GothamBlack,
				TextSize = 15,
				TextColor3 = Theme.color(T.text),
				TextTransparency = 1 - dim,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			Theme.label(cell, "coins", {
				Position = UDim2.fromOffset(4, 58),
				Size = UDim2.new(1, -8, 0, 18),
				Font = Enum.Font.Gotham,
				TextSize = 12,
				TextColor3 = Theme.color(T.muted),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			local tokenText = (day.tokens or 0) > 0 and ("+" .. tostring(day.tokens) .. " tokens") or "no tokens"
			Theme.label(cell, tokenText, {
				Position = UDim2.fromOffset(4, 86),
				Size = UDim2.new(1, -8, 0, 18),
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextColor3 = Theme.color((day.tokens or 0) > 0 and T.mint or T.muted),
				TextTransparency = 1 - dim,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			local tagText = isCurrent and (canClaim and "TODAY" or "CLAIMED") or (isPast and "PAST" or "")
			if tagText ~= "" then
				Theme.label(cell, tagText, {
					Position = UDim2.fromOffset(4, 110),
					Size = UDim2.new(1, -8, 0, 18),
					Font = Enum.Font.GothamBlack,
					TextSize = 11,
					TextColor3 = Theme.color(isCurrent and (canClaim and T.accent or T.good) or T.muted),
					TextXAlignment = Enum.TextXAlignment.Center,
				})
			end
		end
	elseif goalsTab == "quests" then
		local note = Theme.label(scroll, "Three quests each UTC day. Progress counts automatically. Claim before the day resets!", {
			Size = UDim2.new(1, 0, 0, 22),
			LayoutOrder = nextOrder(),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = Theme.color(T.muted),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		note.TextXAlignment = Enum.TextXAlignment.Left
		for _, quest in ipairs(state.quests or {}) do
			local target = math.max(1, tonumber(quest.target) or 1)
			local progress = math.clamp(tonumber(quest.progress) or 0, 0, target)
			local complete = quest.complete == true
			local claimed = quest.claimed == true
			local card = Theme.card(scroll, nextOrder(), 106)
			writeCard(
				card,
				tostring(quest.text or quest.id),
				string.format("Progress: %d / %d", progress, target),
				string.format("Reward: %s coins + %d race token%s", Util.fmt(quest.coins or 0), quest.tokens or 0, (quest.tokens or 0) == 1 and "" or "s"),
				206,
				(complete or claimed) and T.good or T.text
			)
			local barBg = Theme.new("Frame", {
				Position = UDim2.fromOffset(16, 84),
				Size = UDim2.new(1, -238, 0, 10),
				BackgroundColor3 = Theme.color(0x0E2236),
				BorderSizePixel = 0,
			}, card)
			Theme.corner(barBg, 5)
			local barFill = Theme.new("Frame", {
				Size = UDim2.new(complete and 1 or (progress / target), 0, 1, 0),
				BackgroundColor3 = Theme.color(complete and T.good or T.accent),
				BorderSizePixel = 0,
			}, barBg)
			Theme.corner(barFill, 5)
			local label = claimed and "CLAIMED" or (complete and "CLAIM" or "IN PROGRESS")
			cardAction(card, label, claimed and T.good or T.accent, complete and not claimed, 180, function()
				sendRequest("ClaimQuest", { questId = quest.id })
			end)
		end
	else
		local unlockedCount, claimedCount = 0, 0
		for _, ach in ipairs(state.achievements or {}) do
			if ach.unlocked then
				unlockedCount += 1
			end
			if ach.claimed then
				claimedCount += 1
			end
		end
		local note = Theme.label(scroll, string.format("Achievements unlocked: %d  |  Claimed: %d  |  %d total", unlockedCount, claimedCount, #(state.achievements or {})), {
			Size = UDim2.new(1, 0, 0, 22),
			LayoutOrder = nextOrder(),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = Theme.color(T.muted),
		})
		note.TextXAlignment = Enum.TextXAlignment.Left
		for _, ach in ipairs(state.achievements or {}) do
			local target = math.max(1, tonumber(ach.target) or 1)
			local value = math.min(tonumber(ach.value) or 0, target)
			local unlocked = ach.unlocked == true
			local claimed = ach.claimed == true
			local card = Theme.card(scroll, nextOrder(), 96)
			local prefix = claimed and "[DONE] " or (unlocked and "[READY] " or "")
			writeCard(
				card,
				prefix .. tostring(ach.name or ach.id),
				tostring(ach.desc or ""),
				string.format("Progress: %d / %d  |  Reward: %s coins + %d tokens", value, target, Util.fmt(ach.coins or 0), ach.tokens or 0),
				200,
				(claimed or unlocked) and T.good or T.text
			)
			local label = claimed and "CLAIMED" or (unlocked and "CLAIM" or "LOCKED")
			cardAction(card, label, claimed and T.good or T.accent, unlocked and not claimed, 170, function()
				sendRequest("ClaimAchievement", { achievementId = ach.id })
			end)
		end
	end
end

-- Settings panel -------------------------------------------------------------
PANEL_BUILDERS.settings = function()
	panelTitle.Text = "Settings"
	panelSubtitle.Text = "Changes save to your profile and apply right away."
	local scroll = Theme.scroll(panelContent)
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local rowH = (UI and UI.btnH) or 36
	local function applySetting(key, value)
		localSettings[key] = value
		if state then
			state.settings = state.settings or {}
			state.settings[key] = value
		end
		applyLocalSettings()
		sendRequest("UpdateSetting", { key = key, value = value })
	end

	local function addVolumeRow(labelText, key, blurbText)
		local card = Theme.card(scroll, nextOrder(), 78)
		local steps = math.floor((tonumber(localSettings[key]) or 0.5) * 10 + 0.5)
		writeCard(card, string.format("%s  -  %d%%", labelText, steps * 10), blurbText, nil, 224, T.text)
		local down = Theme.miniButton(card, "-10%", T.panel3, T.text, 90, rowH, steps > 0, function()
			local current = math.floor((tonumber(localSettings[key]) or 0) * 10 + 0.5)
			applySetting(key, math.max(0, current - 1) / 10)
			rebuildPanel()
		end)
		down.AnchorPoint = Vector2.new(1, 0.5)
		down.Position = UDim2.new(1, -116, 0.5, 0)
		local up = Theme.miniButton(card, "+10%", T.accent, T.dark, 90, rowH, steps < 10, function()
			local current = math.floor((tonumber(localSettings[key]) or 0) * 10 + 0.5)
			applySetting(key, math.min(10, current + 1) / 10)
			rebuildPanel()
		end)
		up.AnchorPoint = Vector2.new(1, 0.5)
		up.Position = UDim2.new(1, -14, 0.5, 0)
	end
	addVolumeRow("MUSIC VOLUME", "musicVolume", "Background music. Needs a music ID in AssetIds (see SETUP.md).")
	addVolumeRow("SOUND VOLUME", "soundVolume", "Hatch, coin, crit and race sounds.")

	local function addCycleRow(labelText, key, options, blurbText)
		local card = Theme.card(scroll, nextOrder(), 78)
		local current = tostring(localSettings[key] or options[1])
		local index = table.find(options, current) or 1
		writeCard(card, labelText .. "  -  " .. current, blurbText, nil, 190, T.text)
		local btn = Theme.miniButton(card, "CHANGE", T.accent, T.dark, 150, rowH, true, function()
			applySetting(key, options[(index % #options) + 1])
			rebuildPanel()
		end)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, -14, 0.5, 0)
	end
	addCycleRow("CAMERA VIEW", "cameraMode", { "Close", "Normal", "Wide" }, "Field of view. Close is zoomed in, Wide shows more of the map.")
	addCycleRow("BOOST CONTROL", "boostMode", { "Tap", "Hold" }, "Tap: one boost per tap. Hold: boosts while you hold the button.")

	local function addToggleRow(labelText, key, blurbText)
		local card = Theme.card(scroll, nextOrder(), 78)
		local on = localSettings[key] == true
		writeCard(card, labelText .. "  -  " .. (on and "ON" or "OFF"), blurbText, nil, 190, on and T.good or T.text)
		local btn = Theme.miniButton(card, on and "TURN OFF" or "TURN ON", on and T.panel3 or T.accent, on and T.text or T.dark, 150, rowH, true, function()
			applySetting(key, not on)
			rebuildPanel()
		end)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, -14, 0.5, 0)
	end
	addToggleRow("CAMERA SHAKE", "cameraShake", "Small camera shake on critical hits.")
	addToggleRow("REDUCED EFFECTS", "reducedEffects", "Turns off particle bursts and camera shake. Good for slower phones.")

	local resetCard = Theme.card(scroll, nextOrder(), 78)
	writeCard(resetCard, "RESET SETTINGS", "Put music, sound, camera and control options back to the defaults.", nil, 190, T.text)
	local reset = Theme.miniButton(resetCard, "RESET", T.panel3, T.text, 150, rowH, true, function()
		task.spawn(function()
			for key, value in pairs(GameConfig.DefaultSettings) do
				if localSettings[key] ~= value then
					applySetting(key, value)
					task.wait(0.06)
				end
			end
			rebuildPanel()
		end)
	end)
	reset.AnchorPoint = Vector2.new(1, 0.5)
	reset.Position = UDim2.new(1, -14, 0.5, 0)
end

-- ============================================================================
-- Modals: odds and confirm
-- ============================================================================
showOddsModal = function(egg)
	if not egg then
		return
	end
	local old = root:FindFirstChild("OddsModal")
	if old then
		old:Destroy()
	end
	local modal = Theme.new("Frame", {
		Name = "OddsModal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.color(0x050D16),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, root)
	local dialog = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(660, 560),
		BackgroundColor3 = Theme.color(T.panel),
		BorderSizePixel = 0,
	}, modal)
	Theme.corner(dialog, 20)
	Theme.stroke(dialog, T.stroke, 2, 0.2)

	Theme.label(dialog, egg.name .. "  -  Odds", {
		Position = UDim2.fromOffset(24, 16),
		Size = UDim2.new(1, -90, 0, 32),
		Font = Enum.Font.GothamBlack,
		TextSize = 24,
		TextColor3 = Theme.color(T.accent),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local closeTop = Theme.miniButton(dialog, "X", T.coral, T.dark, 36, 34, true, function()
		modal:Destroy()
	end)
	closeTop.AnchorPoint = Vector2.new(1, 0)
	closeTop.Position = UDim2.new(1, -16, 0, 14)

	local note
	if egg.pool == "curated" then
		note = "Exact chance for each listed duck in this paid egg. The chances add up to 100%."
	else
		note = "Chance by rarity. Every duck in a rarity tier has the same chance. Odds are rounded."
	end
	Theme.label(dialog, note, {
		Position = UDim2.fromOffset(24, 50),
		Size = UDim2.new(1, -48, 0, 20),
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Theme.color(T.muted),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local scroll = Theme.scroll(dialog)
	scroll.Position = UDim2.fromOffset(24, 80)
	scroll.Size = UDim2.new(1, -48, 1, -144)
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)

	local rows = DuckCatalog.oddsRows(egg)
	local order = 0
	for _, row in ipairs(rows) do
		order += 1
		local rarityDef = GameConfig.Rarities[row.rarity]
		local rarityHex = rarityDef and rarityDef.color or T.muted
		local rowFrame = Theme.new("Frame", {
			Size = UDim2.new(1, -10, 0, 44),
			LayoutOrder = order,
			BackgroundColor3 = Theme.color(T.panel2),
			BorderSizePixel = 0,
		}, scroll)
		Theme.corner(rowFrame, 10)
		local swatch = Theme.new("Frame", {
			Position = UDim2.fromOffset(10, 14),
			Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = Theme.color(rarityHex),
			BorderSizePixel = 0,
		}, rowFrame)
		Theme.corner(swatch, 999)

		if row.kind == "duck" then
			Theme.label(rowFrame, row.name, {
				Position = UDim2.fromOffset(36, 4),
				Size = UDim2.new(1, -200, 0, 20),
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Theme.label(rowFrame, row.rarity, {
				Position = UDim2.fromOffset(36, 22),
				Size = UDim2.new(1, -200, 0, 16),
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextColor3 = Theme.color(rarityHex),
			})
			Theme.label(rowFrame, Util.pct(row.percent, 2), {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(130, 30),
				Font = Enum.Font.GothamBlack,
				TextSize = 16,
				TextColor3 = Theme.color(T.accent),
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		else
			Theme.label(rowFrame, row.rarity, {
				Position = UDim2.fromOffset(36, 4),
				Size = UDim2.new(1, -200, 0, 20),
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				TextColor3 = Theme.color(rarityHex),
			})
			Theme.label(rowFrame, string.format("%d ducks, each %s", row.count, pctSmart(row.perDuckPercent)), {
				Position = UDim2.fromOffset(36, 22),
				Size = UDim2.new(1, -200, 0, 16),
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextColor3 = Theme.color(T.muted),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Theme.label(rowFrame, pctSmart(row.percent), {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(130, 30),
				Font = Enum.Font.GothamBlack,
				TextSize = 16,
				TextColor3 = Theme.color(T.accent),
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		end
	end

	local closeBottom = Theme.miniButton(dialog, "CLOSE", T.accent, T.dark, 160, 40, true, function()
		modal:Destroy()
	end)
	closeBottom.AnchorPoint = Vector2.new(0.5, 1)
	closeBottom.Position = UDim2.new(0.5, 0, 1, -16)
end

showConfirmModal = function(title, message, onYes)
	local old = root:FindFirstChild("ConfirmModal")
	if old then
		old:Destroy()
	end
	local modal = Theme.new("Frame", {
		Name = "ConfirmModal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.color(0x050D16),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, root)
	local dialog = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(500, 250),
		BackgroundColor3 = Theme.color(T.panel),
		BorderSizePixel = 0,
	}, modal)
	Theme.corner(dialog, 20)
	Theme.stroke(dialog, T.accent, 2, 0.2)
	Theme.label(dialog, title, {
		Position = UDim2.fromOffset(24, 18),
		Size = UDim2.new(1, -48, 0, 32),
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		TextColor3 = Theme.color(T.accent),
	})
	Theme.label(dialog, message, {
		Position = UDim2.fromOffset(24, 58),
		Size = UDim2.new(1, -48, 0, 100),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextWrapped = true,
		TextColor3 = Theme.color(T.text),
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local no = Theme.miniButton(dialog, "CANCEL", T.panel3, T.text, 190, 42, true, function()
		modal:Destroy()
	end)
	no.AnchorPoint = Vector2.new(0, 1)
	no.Position = UDim2.new(0, 24, 1, -18)
	local yes = Theme.miniButton(dialog, "YES, DO IT", T.accent, T.dark, 190, 42, true, function()
		modal:Destroy()
		onYes()
	end)
	yes.AnchorPoint = Vector2.new(1, 1)
	yes.Position = UDim2.new(1, -24, 1, -18)
end

-- ============================================================================
-- Picker modal (filter lists and other option pickers)
-- ============================================================================
showPickerModal = function(title, options, current, onPick)
	local old = root:FindFirstChild("PickerModal")
	if old then
		old:Destroy()
	end
	local modal = Theme.new("Frame", {
		Name = "PickerModal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.color(0x050D16),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, root)
	local dialogW = math.min(460, ((UI and UI.w) or 1280) - 24)
	local dialogH = math.min(520, ((UI and UI.h) or 720) - 24)
	local dialog = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(dialogW, dialogH),
		BackgroundColor3 = Theme.color(T.panel),
		BorderSizePixel = 0,
	}, modal)
	Theme.corner(dialog, 20)
	Theme.stroke(dialog, T.accent2, 2, 0.2)
	Theme.label(dialog, title, {
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.new(1, -80, 0, 30),
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextColor3 = Theme.color(T.accent),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local close = Theme.miniButton(dialog, "X", T.coral, T.dark, 40, 34, true, function()
		modal:Destroy()
	end)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 10)
	local scroll = Theme.scroll(dialog)
	scroll.Position = UDim2.fromOffset(14, 52)
	scroll.Size = UDim2.new(1, -28, 1, -66)
	Theme.new("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)
	local rowH = math.max(40, (UI and UI.btnH) or 36)
	for index, option in ipairs(options) do
		local active = option == current
		local btn = Theme.miniButton(scroll, (active and "> " or "") .. tostring(option), active and T.accent or T.panel2, active and T.dark or T.text, dialogW - 56, rowH, true, function()
			modal:Destroy()
			playSound("Click")
			onPick(option)
		end)
		btn.LayoutOrder = index
		btn.TextTruncate = Enum.TextTruncate.AtEnd
	end
end

-- ============================================================================
-- Hatch reveal
-- ============================================================================
local showNextHatch
local function showBatchHatch(data)
	if hatchShowing then
		return
	end
	hatchShowing = true
	local results = data.results or {}
	local count = #results
	local cols = math.min(5, math.max(1, count))
	local rows = math.max(1, math.ceil(count / cols))
	local cardW, gap = 116, 8
	local maxDialogH = ((UI and UI.h) or 720) - 12
	local cardH = 148
	if 152 + rows * (cardH + gap) + 86 > maxDialogH then
		cardH = 112
	end
	local gridW = cols * cardW + (cols - 1) * gap
	local dialogW = math.clamp(gridW + 48, 360, 700)
	local dialogH = math.min(152 + rows * (cardH + gap) + 86, maxDialogH)
	local overlay = Theme.new("Frame", {
		Name = "HatchBatchOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.color(0x050D16),
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
	}, root)
	local dialog = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(dialogW, dialogH),
		BackgroundColor3 = Theme.color(T.panel),
		BorderSizePixel = 0,
	}, overlay)
	Theme.corner(dialog, 24)
	Theme.stroke(dialog, T.accent, 3, 0.05)
	Theme.label(dialog, string.format("HATCHED %d EGGS!", count), {
		Position = UDim2.fromOffset(20, 12),
		Size = UDim2.new(1, -40, 0, 28),
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		TextColor3 = Theme.color(T.accent),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Theme.label(dialog, (data.eggName or "Egg") .. string.format("   |   Paid %s %s", Util.fmt(data.cost or 0), data.currency == "tokens" and "race tokens" or "coins"), {
		Position = UDim2.fromOffset(20, 40),
		Size = UDim2.new(1, -40, 0, 20),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = Theme.color(T.muted),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local grid = Theme.new("Frame", {
		Position = UDim2.fromOffset(math.floor((dialogW - gridW) / 2), 70),
		Size = UDim2.fromOffset(gridW, rows * (cardH + gap)),
		BackgroundTransparency = 1,
	}, dialog)
	local badgeSize = (cardH >= 140) and 54 or 42
	local badgeY = (cardH >= 140) and 10 or 4
	local nameY = badgeY + badgeSize + 4
	for index, result in ipairs(results) do
		local def = DuckCatalog.ById[result.duckId]
		if def then
			local col = (index - 1) % cols
			local row = math.floor((index - 1) / cols)
			local card = Theme.new("Frame", {
				Position = UDim2.fromOffset(col * (cardW + gap), row * (cardH + gap)),
				Size = UDim2.fromOffset(cardW, cardH),
				BackgroundColor3 = Theme.color(T.panel2),
				BorderSizePixel = 0,
			}, grid)
			Theme.corner(card, 12)
			Theme.stroke(card, def.rarityColor, 1.6, 0.25)
			local badge = Theme.duckBadge(card, def, badgeSize)
			badge.Position = UDim2.fromOffset(math.floor((cardW - badgeSize) / 2), badgeY)
			if result.isNew then
				Theme.label(card, "NEW!", {
					Position = UDim2.fromOffset(6, 4),
					Size = UDim2.fromOffset(40, 16),
					Font = Enum.Font.GothamBlack,
					TextSize = 11,
					TextColor3 = Theme.color(T.accent),
					TextXAlignment = Enum.TextXAlignment.Left,
				})
			end
			Theme.label(card, def.name, {
				Position = UDim2.fromOffset(4, nameY),
				Size = UDim2.new(1, -8, 0, math.max(18, cardH - 42 - nameY)),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextWrapped = true,
				TextColor3 = Theme.color(T.text),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
			Theme.label(card, result.isNew and "NEW" or ("Owned " .. tostring(result.count or 1)), {
				Position = UDim2.fromOffset(4, cardH - 22),
				Size = UDim2.new(1, -8, 0, 16),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = Theme.color(result.isNew and T.accent or T.muted),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end
	end
	local nice = Theme.miniButton(dialog, "NICE!", T.accent, T.dark, 230, 52, true, function()
		overlay:Destroy()
		hatchShowing = false
		playSound("Click")
		showNextHatch()
	end)
	nice.AnchorPoint = Vector2.new(0.5, 1)
	nice.Position = UDim2.new(0.5, 0, 1, -18)
	playSound("Hatch")
end

function showNextHatch()
	if hatchShowing then
		return
	end
	local data = table.remove(hatchQueue, 1)
	if not data then
		return
	end
	if data.kind == "batch" then
		showBatchHatch(data)
		return
	end
	local def = DuckCatalog.ById[data.duckId]
	if not def then
		showNextHatch()
		return
	end
	local egg = DuckCatalog.EggById[data.eggId]
	hatchShowing = true

	local overlay = Theme.new("Frame", {
		Name = "HatchOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.color(0x050D16),
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
	}, root)
	local rarityHex = def.rarityColor
	local dialog = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(540, 600),
		BackgroundColor3 = Theme.color(T.panel),
		BorderSizePixel = 0,
	}, overlay)
	Theme.corner(dialog, 24)
	Theme.stroke(dialog, rarityHex, 3, 0.05)

	Theme.label(dialog, data.isNew and "NEW DUCK!" or "NICE HATCH!", {
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.new(1, -40, 0, 26),
		Font = Enum.Font.GothamBlack,
		TextSize = 18,
		TextColor3 = Theme.color(data.isNew and T.accent or T.muted),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local vp = Theme.new("ViewportFrame", {
		Position = UDim2.fromOffset(70, 46),
		Size = UDim2.fromOffset(400, 280),
		BackgroundColor3 = Theme.color(0x0B1A2A),
		BorderSizePixel = 0,
	}, dialog)
	Theme.corner(vp, 18)
	Theme.stroke(vp, rarityHex, 1.5, 0.3)
	local ok = pcall(function()
		local model = Visuals.buildDuck(def, { time = os.clock() })
		Visuals.frameInViewport(vp, model, -24)
	end)
	if not ok then
		vp:Destroy()
		local fallback = Theme.duckBadge(dialog, def, 190)
		fallback.Position = UDim2.fromOffset(175, 90)
	end

	Theme.label(dialog, def.name, {
		Position = UDim2.fromOffset(20, 336),
		Size = UDim2.new(1, -40, 0, 56),
		Font = Enum.Font.GothamBlack,
		TextSize = 23,
		TextWrapped = true,
		TextColor3 = Theme.color(T.text),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Theme.label(dialog, def.rarity .. (def.isHuge and "  |  HUGE" or ""), {
		Position = UDim2.fromOffset(20, 392),
		Size = UDim2.new(1, -40, 0, 22),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Theme.color(rarityHex),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Theme.label(dialog, string.format("Hit power +%d   |   Coins +%s", def.power, Util.pct(def.coinBonus * 100, 0)), {
		Position = UDim2.fromOffset(20, 418),
		Size = UDim2.new(1, -40, 0, 22),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = Theme.color(T.muted),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local sourceText = "Hatched from " .. (egg and egg.name or "an egg")
	if data.source == "robux" then
		sourceText = "Hatched from your paid egg"
	elseif data.source == "test" then
		sourceText = "TEST hatch from " .. (egg and egg.name or "an egg")
	elseif data.source == "lucky" then
		sourceText = "Found in a Lucky Block!"
	elseif data.source == "pass" then
		sourceText = "Redeemed from your " .. tostring(data.eggName or "Game Pass")
	end
	Theme.label(dialog, sourceText .. string.format("   |   Owned x%d", data.count or 1), {
		Position = UDim2.fromOffset(20, 444),
		Size = UDim2.new(1, -40, 0, 20),
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Theme.color(T.accent2),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local nice = Theme.miniButton(dialog, "NICE!", T.accent, T.dark, 230, 52, true, function()
		overlay:Destroy()
		hatchShowing = false
		playSound("Click")
		showNextHatch()
	end)
	nice.AnchorPoint = Vector2.new(0.5, 1)
	nice.Position = UDim2.new(0.5, 0, 1, -18)
	playSound("Hatch")
end

-- ============================================================================
-- Race view helpers
-- ============================================================================
local function ensureRaceLanes(data)
	local names = {}
	for index, racer in ipairs(data.racers or {}) do
		names[index] = tostring(racer.name) .. (racer.isPlayer and "*" or "")
	end
	local key = tostring(data.raceId) .. "|" .. table.concat(names, "|")
	if raceView.racerKey == key then
		return
	end
	raceView.racerKey = key
	raceView.markers = {}
	raceTrackFrame:ClearAllChildren()

	local leadDef = nil
	if state and state.equipped and state.equipped[1] then
		leadDef = DuckCatalog.ById[state.equipped[1]]
	end
	local botColors = { 0xFF8A2B, 0x6FE3B1, 0xB58CFF, 0xFF6B6B }

	for index, racer in ipairs(data.racers or {}) do
		local lane = Theme.new("Frame", {
			Position = UDim2.fromOffset(0, (index - 1) * raceLaneSpacing),
			Size = UDim2.new(1, 0, 0, raceLaneHeight),
			BackgroundColor3 = Theme.color(T.panel2),
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		}, raceTrackFrame)
		Theme.corner(lane, 12)
		Theme.label(lane, racer.name, {
			Position = UDim2.fromOffset(12, 6),
			Size = UDim2.fromOffset(168, 24),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = Theme.color(racer.isPlayer and T.accent or T.text),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Theme.label(lane, racer.isPlayer and "YOU" or "RIVAL", {
			Position = UDim2.fromOffset(12, 32),
			Size = UDim2.fromOffset(168, 16),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = Theme.color(racer.isPlayer and T.accent2 or T.muted),
		})
		local track = Theme.new("Frame", {
			Position = UDim2.fromOffset(190, math.max(4, math.floor((raceLaneHeight - 28) / 2))),
			Size = UDim2.new(1, -214, 0, 28),
			BackgroundColor3 = Theme.color(0x0E2236),
			BorderSizePixel = 0,
		}, lane)
		Theme.corner(track, 14)
		local marker = Theme.new("Frame", {
			Size = UDim2.fromOffset(42, 42),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			BackgroundTransparency = 1,
		}, track)
		if racer.isPlayer then
			Theme.duckBadge(marker, leadDef, 42)
		else
			local dot = Theme.new("Frame", {
				Position = UDim2.fromOffset(5, 5),
				Size = UDim2.fromOffset(32, 32),
				BackgroundColor3 = Theme.color(botColors[((index - 2) % #botColors) + 1]),
				BorderSizePixel = 0,
			}, marker)
			Theme.corner(dot, 999)
			Theme.label(dot, string.sub(tostring(racer.name), 1, 1), {
				Size = UDim2.fromScale(1, 1),
				Font = Enum.Font.GothamBlack,
				TextSize = 15,
				TextColor3 = Theme.color(T.dark),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end
		raceView.markers[index] = { marker = marker, target = 0, current = 0 }
	end
end

local function updateRaceOverlay(data)
	if type(data) ~= "table" or type(data.racers) ~= "table" then
		return
	end
	raceView.data = data
	local previousPhase = raceView.phase
	raceView.phase = data.phase
	ensureRaceLanes(data)

	local map = GameConfig.Maps[data.mapId]
	local raceTypeDef = GameConfig.RaceTypes[data.raceTypeId] or GameConfig.RaceTypes.classic
	raceTitleLabel.Text = ((map and map.name) or data.mapName or "Duck") .. "  -  " .. tostring(data.raceTypeName or raceTypeDef.name)
	raceView.distance = math.max(1, tonumber(data.distance) or raceTypeDef.distance or GameConfig.Race.distance)

	if data.phase == "countdown" then
		raceView.active = true
		raceView.countdownEndsAt = os.clock() + (data.countdown or 2.5)
		for _, marker in ipairs(raceView.markers) do
			marker.target = 0
			marker.current = 0
			marker.marker.Position = UDim2.new(0, 0, 0.5, 0)
		end
		raceSubtitleLabel.Text = "Get ready..."
		raceBigLabel.Text = tostring(math.ceil(data.countdown or 2.5))
		raceBoostButton.Visible = true
		setButtonStyle(raceBoostButton, "GET READY", false)
		raceCloseButton.Visible = false
		raceOverlay.Visible = true
		playSound("RaceCountdown")
	elseif data.phase == "running" then
		raceView.active = true
		for index, racer in ipairs(data.racers) do
			if raceView.markers[index] then
				raceView.markers[index].target = racer.progress or 0
			end
		end
		raceSubtitleLabel.Text = string.format("Tap QUACK BOOST!   Time left: %ds", math.max(0, math.ceil(data.timeLeft or 0)))
		raceBigLabel.Text = "Tap, tap, tap to boost your duck!"
		raceBoostButton.Visible = true
		setButtonStyle(raceBoostButton, "QUACK BOOST!", true)
		raceCloseButton.Visible = false
		raceOverlay.Visible = true
		if previousPhase == "countdown" then
			playSound("RaceGo")
		end
	elseif data.phase == "finished" then
		raceView.active = false
		raceView.countdownEndsAt = 0
		boostHeld = false
		raceBoardMap = nil
		for index, racer in ipairs(data.racers) do
			if raceView.markers[index] then
				raceView.markers[index].target = racer.progress or 0
			end
		end
		local placement = math.clamp(tonumber(data.placement) or 4, 1, 4)
		local tokenCount = data.tokens or 0
		raceSubtitleLabel.Text = string.format(
			"%s place  -  +%s coins and +%d race token%s",
			rankLabels[placement] or "4th",
			Util.fmt(data.coins or 0),
			tokenCount,
			tokenCount == 1 and "" or "s"
		)
		local resultHead = placement == 1 and "YOU WON!" or "Nice race!"
		if data.didFinish and data.timeMs then
			resultHead ..= string.format("  Time %.2fs.", data.timeMs / 1000)
		end
		if data.didFinish then
			resultHead ..= " Board time saved - check TOP TIMES!"
		else
			resultHead ..= " First place counts as a race win."
		end
		raceBigLabel.Text = resultHead
		raceBoostButton.Visible = false
		raceCloseButton.Visible = true
		raceOverlay.Visible = true
		playSound(placement == 1 and "RaceWin" or "Click")
	end
end

-- ============================================================================
-- Effects
-- ============================================================================
local function spawnBurst(position, hexColor, count)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(0.45, 0.45, 0.45)
		p.Material = Enum.Material.Neon
		p.Color = Theme.color(hexColor or T.accent)
		p.Position = position + Vector3.new((math.random() - 0.5) * 3, (math.random() - 0.5) * 2, (math.random() - 0.5) * 3)
		p.Parent = Workspace
		local targetPosition = p.Position + Vector3.new((math.random() - 0.5) * 7, math.random(2, 5), (math.random() - 0.5) * 7)
		local tween = TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = targetPosition,
			Transparency = 1,
			Size = Vector3.new(0.1, 0.1, 0.1),
		})
		tween:Play()
		tween.Completed:Connect(function()
			p:Destroy()
		end)
	end
end

local function floatText(position, text, hexColor, distance)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = position
	anchor.Parent = Workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 50)
	bb.AlwaysOnTop = true
	bb.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Theme.color(hexColor or T.accent)
	label.TextStrokeTransparency = 0.25
	label.TextStrokeColor3 = Color3.fromRGB(10, 20, 35)
	label.Text = text
	label.Parent = bb
	TweenService:Create(anchor, TweenInfo.new(0.95, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = position + Vector3.new(0, distance or 5, 0),
	}):Play()
	local fade = TweenService:Create(label, TweenInfo.new(0.95, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	fade:Play()
	fade.Completed:Connect(function()
		anchor:Destroy()
	end)
end

-- ============================================================================
-- Responsive layout and player settings
-- ============================================================================
local shakeEndsAt = 0
local shakePower = 0
local function addCameraShake(power)
	if localSettings.reducedEffects or not localSettings.cameraShake then
		return
	end
	shakeEndsAt = os.clock() + 0.25
	shakePower = power or 0.6
end

function applyLocalSettings()
	local camera = Workspace.CurrentCamera
	if camera then
		local mode = GameConfig.CameraModes[localSettings.cameraMode] or GameConfig.CameraModes.Normal
		if camera.FieldOfView ~= mode.fov then
			camera.FieldOfView = mode.fov
		end
	end
	if refreshMusic then
		refreshMusic()
	end
end

local function updateEventBanner()
	if eventData and eventData.active then
		eventBanner.Visible = true
		local def = GameConfig.Events.types[eventData.id]
		local hex = (def and def.color) or eventData.color or T.accent
		eventNameLabel.Text = "EVENT: " .. tostring(eventData.short or eventData.name or "Event")
		eventNameLabel.TextColor3 = Theme.color(hex)
		eventBlurbLabel.Text = tostring(eventData.blurb or "")
		for _, child in ipairs(eventBanner:GetChildren()) do
			if child:IsA("UIStroke") then
				child.Color = Theme.color(hex)
			end
		end
		local remaining = math.max(0, math.floor((eventData.endsAt or os.time()) - os.time()))
		eventTickerLabel.Text = Util.timeText(remaining)
		eventTickerLabel.TextColor3 = Theme.color(hex)
	else
		eventBanner.Visible = false
	end
end

applyLayout = function()
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local inset = 0
	pcall(function()
		local guiInset = GuiService:GetGuiInset()
		inset = guiInset.Y or 0
	end)
	local padX = (viewport.X < 900) and 12 or 8
	local L = Layout.compute(viewport.X, viewport.Y, inset, padX, 6)
	UI = L
	root.Size = UDim2.fromOffset(L.w, L.h)
	uiScale.Scale = L.scale
	Theme.minTouchHeight = (L.mode == "phone") and 40 or nil

	-- Logo and top pills.
	logoBadge.Position = UDim2.fromOffset(L.margin, L.topY)
	logoBadge.Size = UDim2.fromOffset(L.badgeSize, L.badgeSize)
	logoTitle.Visible = L.showLogoText
	logoSub.Visible = L.showLogoText
	logoTitle.Position = UDim2.fromOffset(L.margin + L.badgeSize + 10, L.topY + 2)
	logoSub.Position = UDim2.fromOffset(L.margin + L.badgeSize + 12, L.topY + 29)
	coinPill.Position = UDim2.fromOffset(L.coins.x, L.topY)
	coinPill.Size = UDim2.fromOffset(L.coins.w, L.pillH)
	tokenPill.Position = UDim2.fromOffset(L.tokens.x, L.topY)
	tokenPill.Size = UDim2.fromOffset(L.tokens.w, L.pillH)
	rebirthPill.Position = UDim2.fromOffset(L.rebirths.x, L.topY)
	rebirthPill.Size = UDim2.fromOffset(L.rebirths.w, L.pillH)
	mapChip.Position = UDim2.fromOffset(L.map.x, L.map.y)
	mapChip.Size = UDim2.fromOffset(L.map.w, L.map.h)

	-- Sidebar and shortcut buttons.
	sidebar.Position = UDim2.fromOffset(L.sidebar.x, L.sidebar.y)
	sidebar.Size = UDim2.fromOffset(L.sidebar.w, L.sidebar.h)
	sidebarLayout.CellSize = UDim2.fromOffset(L.sidebar.cellW, L.sidebar.cellH)
	sidebarLayout.CellPadding = UDim2.fromOffset(L.sidebar.gap, L.sidebar.gap)
	sidebarLayout.MaxColumns = L.sidebar.columns
	local compact = L.sidebar.columns > 1
	for _, entry in pairs(sidebarButtons) do
		entry.bar.Visible = not compact
		entry.label.TextSize = compact and 15 or 17
		entry.label.Position = compact and UDim2.fromOffset(0, 0) or UDim2.fromOffset(22, 0)
		entry.label.Size = compact and UDim2.new(1, 0, 1, 0) or UDim2.new(1, -28, 1, 0)
		entry.label.TextXAlignment = compact and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
	end
	for index, btn in ipairs({ autoHatchButton, quickBestButton, dailyButton }) do
		btn.Position = UDim2.fromOffset(L.sidebar.x, L.hud.y + (index - 1) * (L.hud.h + L.hud.gap))
		btn.Size = UDim2.fromOffset(L.hud.w, L.hud.h)
	end

	-- Event banner takes the top slice of the panel column when an event is on.
	local reserve = (eventData and eventData.active) and (L.eventBar.h + 4) or 0
	eventBanner.Position = UDim2.fromOffset(L.eventBar.x, L.eventBar.y)
	eventBanner.Size = UDim2.fromOffset(L.eventBar.w, L.eventBar.h)
	local nameW = math.min(230, math.floor(L.eventBar.w * 0.3))
	eventNameLabel.Size = UDim2.new(0, nameW, 1, 0)
	eventBlurbLabel.Position = UDim2.fromOffset(nameW + 4, 0)
	eventBlurbLabel.Size = UDim2.new(1, -(nameW + 4) - 110, 1, 0)
	eventTickerLabel.Position = UDim2.new(1, -12, 0, 2)
	eventTickerLabel.Size = UDim2.fromOffset(96, L.eventBar.h - 4)

	-- Panel and its content.
	panelFrame.Position = UDim2.fromOffset(L.panel.x, L.panel.y + reserve)
	panelFrame.Size = UDim2.fromOffset(L.panel.w, L.panel.h - reserve)
	panelContent.Position = UDim2.fromOffset(L.content.x, L.content.y)
	panelContent.Size = UDim2.fromOffset(L.content.w, L.content.h)

	-- Toasts under the top bar on the right.
	toastContainer.Position = UDim2.fromOffset(L.w - L.margin - L.toastW, L.topY + L.pillH + 10)
	toastContainer.Size = UDim2.fromOffset(L.toastW, L.h - (L.topY + L.pillH + 10) - L.margin)

	-- Race overlay dialog and track.
	local dialogW = math.min(980, L.w - 24)
	local dialogH = math.min(560, L.h - 24)
	raceDialog.Size = UDim2.fromOffset(dialogW, dialogH)
	local trackH = math.max(170, math.min(320, dialogH - 176))
	raceTrackFrame.Size = UDim2.new(1, -48, 0, trackH)
	raceLaneSpacing = math.floor(trackH / 4)
	raceLaneHeight = math.max(40, raceLaneSpacing - 8)

	-- Combo chip above the bottom edge, centred.
	comboChip.Position = UDim2.fromOffset(math.floor(L.w / 2) - 110, L.h - 76)
	comboChip.Size = UDim2.fromOffset(220, 46)

	loadingOverlay.Size = UDim2.fromScale(1, 1)
	updateEventBanner()
	if state and activePanel then
		rebuildPanel()
	end
end

local layoutQueued = false
local function queueApplyLayout()
	if layoutQueued then
		return
	end
	layoutQueued = true
	task.defer(function()
		layoutQueued = false
		applyLayout()
	end)
end

task.spawn(function()
	while not Workspace.CurrentCamera do
		task.wait(0.1)
	end
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(queueApplyLayout)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		local cam = Workspace.CurrentCamera
		if cam then
			cam:GetPropertyChangedSignal("ViewportSize"):Connect(queueApplyLayout)
			applyLocalSettings()
		end
	end)
end)

applyLayout()
applyLocalSettings()

-- ============================================================================
-- Network events
-- ============================================================================
StateEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	state = payload
	local incoming = payload.settings
	if type(incoming) == "table" then
		local changed = false
		for key in pairs(GameConfig.DefaultSettings) do
			local value = incoming[key]
			if value ~= nil and localSettings[key] ~= value then
				localSettings[key] = value
				changed = true
			end
		end
		if changed then
			applyLocalSettings()
		end
	end
	loadingOverlay.Visible = false
	updateHud()
	if activePanel then
		rebuildPanel()
	end
end)

CollectionEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	collection = {
		inventory = payload.inventory or {},
		index = payload.index or {},
	}
	if activePanel then
		rebuildPanel()
	end
end)

NoticeEvent.OnClientEvent:Connect(function(data)
	if type(data) == "table" then
		showToast(data.text, data.tone)
	end
end)

HatchResultEvent.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" or not data.duckId then
		return
	end
	if data.silent then
		local def = DuckCatalog.ById[data.duckId]
		if def then
			showToast((data.isNew and "NEW! " or "") .. def.name .. " (" .. def.rarity .. ")", def.tier >= 5 and "good" or "info")
		end
		return
	end
	hatchQueue[#hatchQueue + 1] = data
	showNextHatch()
end)

HatchBatchEvent.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" or type(data.results) ~= "table" then
		return
	end
	hatchQueue[#hatchQueue + 1] = {
		kind = "batch",
		eggId = data.eggId,
		eggName = data.eggName,
		results = data.results,
		cost = data.cost,
		currency = data.currency,
		count = data.count,
	}
	showNextHatch()
end)

WorldEventEvent.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then
		return
	end
	if data.active then
		eventData = data
		showToast(tostring(data.name or "Event") .. "! " .. tostring(data.blurb or ""), "good")
		playSound("RaceGo")
		updateEventBanner()
		applyLayout()
	else
		if eventData and eventData.active then
			showToast("The event has ended. Watch chat for the next one!", "info")
		end
		eventData = nil
		updateEventBanner()
		applyLayout()
	end
end)

RaceBoardEvent.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" or type(data.boards) ~= "table" then
		return
	end
	if state and data.mapId ~= state.mapId then
		return
	end
	raceBoards = data.boards
	raceBoardMap = data.mapId
	raceBoardRequestAt = os.clock()
	if activePanel == "race" then
		rebuildPanel()
	end
end)

FxEvent.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then
		return
	end
	local reduced = localSettings.reducedEffects == true
	if data.kind == "Hit" then
		if not reduced then
			spawnBurst(data.position, 0xFFE27A, 3)
		end
	elseif data.kind == "Crit" then
		if not reduced then
			spawnBurst(data.position, 0xFFF27A, 14)
		end
		floatText(data.position + Vector3.new(0, 2.2, 0), "CRIT!", 0xFFF27A, 6)
		addCameraShake(1.0)
		playSound("Break")
	elseif data.kind == "Break" then
		if not reduced then
			spawnBurst(data.position, data.accentHex or T.accent, data.breakKind == "strong" and 16 or 10)
		end
		if data.luckyDuck then
			floatText(data.position + Vector3.new(0, 1.5, 0), "LUCKY DUCK!", 0x6FE3B1, 6)
			playSound("Hatch")
		else
			floatText(data.position + Vector3.new(0, 1.5, 0), "+" .. Util.fmt(data.amount or 0), data.golden and 0xFFD23F or T.accent, 5)
			playSound("Coin")
		end
		if data.crit or data.critKill then
			floatText(data.position + Vector3.new(0, 2.4, 0), data.critKill and "CRIT HIT!" or "CRIT!", 0xFFF27A, 6)
			addCameraShake(0.8)
		end
		playSound("Break")
	end
end)

RaceUpdateEvent.OnClientEvent:Connect(function(data)
	updateRaceOverlay(data)
end)

-- Ask for a fresh snapshot after listeners are ready. This covers the case where
-- the server finished loading before this script connected.
Request:FireServer("Hello", {})
task.delay(3, function()
	if not state then
		Request:FireServer("Hello", {})
	end
end)

-- ============================================================================
-- Pet and jeep followers
-- ============================================================================
local rigFolder = Workspace:FindFirstChild("LocalPets")
if not rigFolder then
	rigFolder = Instance.new("Folder")
	rigFolder.Name = "LocalPets"
	rigFolder.Parent = Workspace
end
local rigs = {}

local function destroyRig(userId)
	local rig = rigs[userId]
	if rig then
		if rig.folder then
			rig.folder:Destroy()
		end
		rigs[userId] = nil
	end
end

local function rebuildRig(plr)
	destroyRig(plr.UserId)
	local equippedStr = tostring(plr:GetAttribute("PublicEquipped") or "")
	local jeepId = tostring(plr:GetAttribute("PublicJeep") or "")
	local ids = {}
	for id in string.gmatch(equippedStr, "([^,]+)") do
		ids[#ids + 1] = id
	end
	if #ids == 0 then
		return
	end

	local folder = Instance.new("Folder")
	folder.Name = "Rig_" .. tostring(plr.UserId)
	folder.Parent = rigFolder
	local rig = {
		player = plr,
		folder = folder,
		ducks = {},
		jeep = nil,
		jeepCurrent = nil,
	}
	local jeepDef = jeepId ~= "" and GameConfig.Jeeps[jeepId] or nil
	if jeepDef then
		local jeepModel = Visuals.buildJeep(jeepDef)
		jeepModel.Parent = folder
		rig.jeep = jeepModel
	end
	for index, id in ipairs(ids) do
		local def = DuckCatalog.ById[id]
		if def then
			local inJeep = index == 1 and jeepDef ~= nil
			local model = Visuals.buildDuck(def, { inJeep = inJeep })
			model.Parent = folder
			rig.ducks[#rig.ducks + 1] = {
				model = model,
				current = nil,
				inJeep = inJeep,
			}
		end
	end
	rigs[plr.UserId] = rig
end

local function watchRigPlayer(plr)
	plr:GetAttributeChangedSignal("PublicEquipped"):Connect(function()
		rebuildRig(plr)
	end)
	plr:GetAttributeChangedSignal("PublicJeep"):Connect(function()
		rebuildRig(plr)
	end)
	rebuildRig(plr)
end

for _, plr in ipairs(Players:GetPlayers()) do
	watchRigPlayer(plr)
end
Players.PlayerAdded:Connect(watchRigPlayer)
Players.PlayerRemoving:Connect(function(plr)
	destroyRig(plr.UserId)
end)

local function groundHeightAt(position)
	local bestMap = nil
	local bestDist = math.huge
	local bestDx, bestDz = 0, 0
	for _, mapId in ipairs(GameConfig.MapOrder) do
		local map = GameConfig.Maps[mapId]
		local c = map.center
		local dx = position.X - c.x
		local dz = position.Z - c.z
		local dist = dx * dx + dz * dz
		if dist < bestDist then
			bestDist = dist
			bestMap = map
			bestDx = dx
			bestDz = dz
		end
	end
	if bestMap then
		if math.abs(bestDx) <= 14 and math.abs(bestDz) <= 13 then
			return bestMap.center.y + 0.4
		end
		return bestMap.center.y + 0.02
	end
	return 0.05
end

local JEEP_SLOTS = {
	{ x = 2.3, z = -3.6 },
	{ x = -2.3, z = -3.6 },
	{ x = 2.5, z = -5.8 },
	{ x = -2.5, z = -5.8 },
}
local NO_JEEP_SLOTS = {
	{ x = -2.0, z = -3.9 },
	{ x = 2.0, z = -3.9 },
	{ x = -2.3, z = -5.8 },
	{ x = 2.3, z = -5.8 },
	{ x = 0, z = -6.8 },
}

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local smooth = 1 - math.exp(-7 * math.min(dt, 0.1))

	for userId, rig in pairs(rigs) do
		local plr = rig.player
		local character = plr and plr.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if rootPart and rootPart.Parent then
			local position = rootPart.Position
			local look = rootPart.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude < 0.05 then
				flat = Vector3.new(0, 0, -1)
			end
			local groundY = groundHeightAt(position)
			local basePosition = Vector3.new(position.X, groundY + 0.03, position.Z)
			local baseCF = CFrame.lookAt(basePosition, basePosition + flat)

			local jeepCF = nil
			if rig.jeep then
				local target = baseCF * CFrame.new(0, 0.02, -4.6)
				rig.jeepCurrent = rig.jeepCurrent and rig.jeepCurrent:Lerp(target, smooth) or target
				rig.jeep:PivotTo(rig.jeepCurrent)
				jeepCF = rig.jeepCurrent
			end

			local slots = rig.jeep and JEEP_SLOTS or NO_JEEP_SLOTS
			local slotIndex = 0
			for index, duck in ipairs(rig.ducks) do
				local targetCF
				if duck.inJeep and jeepCF then
					targetCF = jeepCF * CFrame.new(0, 1.16, 0.18)
				else
					slotIndex += 1
					local slot = slots[math.min(slotIndex, #slots)] or slots[#slots]
					local bob = math.sin(t * 3.2 + index * 1.7 + (userId % 7)) * 0.12
					targetCF = baseCF * CFrame.new(slot.x, 0.28 + bob, slot.z)
				end
				duck.current = duck.current and duck.current:Lerp(targetCF, smooth) or targetCF
				duck.model:PivotTo(duck.current)
			end
		end
	end
end)

-- Combo chip, event ticker, hold-to-boost, camera shake and race markers.
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if comboChip and comboChip.Visible and comboExpiresAt > 0 then
		local left = comboExpiresAt - now
		if left <= 0 then
			comboChip.Visible = false
		else
			comboChipLabel.Text = string.format("COMBO x%d  %.1fs", (state and state.combo) or 0, left)
		end
	end
	if eventData and eventData.active then
		local remaining = math.max(0, math.floor((eventData.endsAt or os.time()) - os.time()))
		eventTickerLabel.Text = Util.timeText(remaining)
	end
	if localSettings.boostMode == "Hold" and boostHeld and raceView.phase == "running" and now >= holdNextAt then
		holdNextAt = now + 0.12
		Request:FireServer("RaceBoost", {})
	end
	if now < shakeEndsAt then
		local cam = Workspace.CurrentCamera
		if cam then
			local k = (shakeEndsAt - now) / 0.25
			cam.CFrame = cam.CFrame * CFrame.Angles((math.random() - 0.5) * 0.05 * shakePower * k, (math.random() - 0.5) * 0.05 * shakePower * k, (math.random() - 0.5) * 0.03 * shakePower * k)
		end
	end
	if raceView.phase == "countdown" and raceView.countdownEndsAt > 0 and raceOverlay.Visible then
		raceBigLabel.Text = tostring(math.max(1, math.ceil(raceView.countdownEndsAt - now)))
	end
	if #raceView.markers == 0 then
		return
	end
	local smooth = 1 - math.exp(-14 * math.min(dt, 0.1))
	local raceDistance = math.max(1, tonumber(raceView.distance) or GameConfig.Race.distance)
	for _, marker in ipairs(raceView.markers) do
		marker.current += (marker.target - marker.current) * smooth
		marker.marker.Position = UDim2.new(marker.current / raceDistance, 0, 0.5, 0)
	end
end)
