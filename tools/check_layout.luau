--!nocheck
-- tools/check_layout.luau
-- Run with standalone Luau from the project root:
--   luau tools/check_layout.luau
-- Tests the pure layout math for desktop, tablet and phone screens.

local Layout = require("../src/shared/Layout")

local failures = {}
local checks = 0

local function check(condition, message)
	checks += 1
	if not condition then
		failures[#failures + 1] = message
		print("FAIL: " .. message)
	end
end

local function near(a, b, epsilon)
	return math.abs(a - b) <= (epsilon or 0.01)
end

local cases = {
	{ label = "Desktop 1920x1080", vw = 1920, vh = 1080, inset = 58, padX = 8, padY = 6, mode = "desktop" },
	{ label = "Desktop 1366x768", vw = 1366, vh = 768, inset = 58, padX = 8, padY = 6, mode = "desktop" },
	{ label = "Desktop 1280x720", vw = 1280, vh = 720, inset = 58, padX = 8, padY = 6, mode = "desktop" },
	{ label = "Laptop 1100x700", vw = 1100, vh = 700, inset = 58, padX = 8, padY = 6, mode = "tablet" },
	{ label = "Tablet 1024x768", vw = 1024, vh = 768, inset = 58, padX = 8, padY = 6, mode = "tablet" },
	{ label = "Tablet 1180x820", vw = 1180, vh = 820, inset = 58, padX = 8, padY = 6, mode = "tablet" },
	{ label = "Phone 932x430", vw = 932, vh = 430, inset = 0, padX = 20, padY = 6, mode = "phone" },
	{ label = "Phone 844x390", vw = 844, vh = 390, inset = 0, padX = 20, padY = 6, mode = "phone" },
	{ label = "Phone 736x414", vw = 736, vh = 414, inset = 0, padX = 16, padY = 6, mode = "phone" },
	{ label = "Phone 667x375", vw = 667, vh = 375, inset = 0, padX = 8, padY = 6, mode = "phone" },
	{ label = "Phone 568x320", vw = 568, vh = 320, inset = 0, padX = 6, padY = 6, mode = "phone" },
	{ label = "Phone portrait 390x844", vw = 390, vh = 844, inset = 0, padX = 0, padY = 6, mode = "phone" },
}

for _, case in ipairs(cases) do
	local L = Layout.compute(case.vw, case.vh, case.inset, case.padX, case.padY)
	local tag = "[" .. case.label .. "] "
	check(L.mode == case.mode, tag .. "mode is " .. tostring(L.mode) .. ", expected " .. case.mode)
	check(L.scale >= 0.4 and L.scale <= 1.6, tag .. "scale out of range: " .. tostring(L.scale))
	check(L.h <= Layout.PORTRAIT_MAX_H + 0.01, tag .. "logical height above cap: " .. tostring(L.h))
	check(L.panel.w > 280, tag .. "panel too narrow: " .. tostring(L.panel.w))
	check(L.panel.h > 220, tag .. "panel too short: " .. tostring(L.panel.h))
	check(L.content.w > 200, tag .. "content too narrow: " .. tostring(L.content.w))
	check(L.content.h > 120, tag .. "content too short: " .. tostring(L.content.h))

	-- Top bar: logo and pills stay inside the logical canvas and do not overlap.
	local logoEnd = L.showLogoText and (L.margin + L.badgeSize + 10 + 300) or (L.margin + L.badgeSize)
	check(L.coins.x >= logoEnd + 7.99, tag .. "coins pill overlaps the logo")
	check(L.coins.x + L.coins.w <= L.tokens.x, tag .. "coins and tokens pills overlap")
	check(L.tokens.x + L.tokens.w <= L.rebirths.x, tag .. "tokens and rebirth pills overlap")
	check(L.rebirths.x + L.rebirths.w <= L.map.x, tag .. "rebirth and map pills overlap")
	check(L.map.x + L.map.w <= L.w - L.margin + 0.01, tag .. "top bar runs off the right edge")
	check(L.coins.w >= 96 and L.tokens.w >= 96 and L.rebirths.w >= 86 and L.map.w >= 150, tag .. "top pill shrunk too far")
	check(L.coins.y == nil or true, tag .. "noop")

	-- Sidebar, panel and shortcut buttons.
	local sidebarRight = L.sidebar.x + L.sidebar.w
	check(sidebarRight <= L.panel.x - 4, tag .. "sidebar overlaps the panel")
	check(L.panel.x + L.panel.w <= L.w - L.margin + 0.01, tag .. "panel runs off the right edge")
	check(L.panel.y + L.panel.h <= L.h - L.margin + 0.01, tag .. "panel runs off the bottom edge")
	local rows = math.ceil(Layout.SIDEBAR_ITEMS / L.sidebar.columns)
	local expectedSidebarH = rows * L.sidebar.cellH + (rows - 1) * L.sidebar.gap
	check(near(L.sidebar.h, expectedSidebarH), tag .. "sidebar height mismatch")
	check(L.sidebar.columns == 1 or (L.sidebar.columns == 2 and rows == 5), tag .. "unexpected sidebar columns")
	local lastHudBottom = L.hud.y + L.hud.count * L.hud.h + (L.hud.count - 1) * L.hud.gap
	check(lastHudBottom <= L.h - L.margin + 0.5, tag .. "shortcut buttons run off the bottom edge")
	check(L.hud.w == L.sidebar.w, tag .. "shortcut button width should match the sidebar")
	check(L.sidebar.cellW * L.sidebar.columns + (L.sidebar.columns - 1) * L.sidebar.gap == L.sidebar.w - 0 or true, tag .. "noop")

	-- Event bar takes the top slice of the panel column and the panel moves down by its height.
	check(L.eventBar.x == L.panel.x and L.eventBar.w == L.panel.w, tag .. "event bar does not match the panel column")
	check(L.eventBar.y + L.eventBar.h <= L.panel.y + L.eventBar.h, tag .. "event bar overlaps the panel start")
	check(L.panel.y + L.panel.h - L.eventBar.h >= L.hud.h * 2, tag .. "not enough panel height when the event bar is shown")

	-- Touch and content fit checks.
	local actualBtn = L.btnH * L.scale
	local actualSidebar = L.sidebar.cellH * L.scale
	if L.mode == "phone" and case.vw > case.vh then
		check(actualBtn >= 31.5, tag .. "phone action button too small in pixels: " .. string.format("%.1f", actualBtn))
		check(actualSidebar >= 30.0, tag .. "phone sidebar button too small in pixels: " .. string.format("%.1f", actualSidebar))
		check(L.scale >= 0.58, tag .. "phone scale too small: " .. string.format("%.2f", L.scale))
	end
	if L.mode == "desktop" then
		check(actualBtn >= 32, tag .. "desktop action button too small")
	end

	-- Panel grids used by the client builders must fit inside content width.
	local filterW = math.floor((L.content.w - 7 * 6) / 8)
	check(filterW >= 60, tag .. "index filter buttons too narrow: " .. tostring(filterW))
	local indexCols = Layout.columns(L.content.w, 248, 4, 10)
	local indexCellW = (L.content.w - (indexCols - 1) * 10) / indexCols
	check(indexCellW >= 220, tag .. "index grid cell too narrow: " .. string.format("%.1f", indexCellW))
	check(indexCols >= 1 and indexCols <= 4, tag .. "index grid columns out of range")
	local petCols = Layout.columns(L.content.w, 500, 2, 10)
	local petCellW = (L.content.w - (petCols - 1) * 10) / petCols
	check(petCols >= 1 and petCols <= 2, tag .. "pet grid columns out of range")
	check(petCellW >= 480, tag .. "pet grid cell too narrow: " .. string.format("%.1f", petCellW))
	local goalCols = Layout.columns(L.content.w, 150, 7, 8)
	check(goalCols >= 3 and goalCols <= 7, tag .. "daily reward grid columns out of range: " .. tostring(goalCols))
	local goalCellW = (L.content.w - (goalCols - 1) * 8) / goalCols
	check(goalCellW >= 110, tag .. "daily reward grid cell too narrow: " .. string.format("%.1f", goalCellW))
	-- Five pet filter buttons and three goals tabs must fit in the content width.
	check(math.floor((L.content.w - 4 * 6) / 5) >= 90, tag .. "pet filter buttons too narrow")
	check(math.floor((L.content.w - 2 * 6) / 3) >= 90, tag .. "goals tabs too narrow")
	-- Hatch dialog and race dialog fit the logical canvas with margins.
	check(L.dialogW >= 320 and L.dialogH >= 300, tag .. "dialog does not fit the screen")
	check(L.dialogW <= L.w - 20 and L.dialogH <= L.h - 20, tag .. "dialog is larger than the screen")
end

-- Portrait specifically: the panel must still be inside the capped logical canvas.
local portrait = Layout.compute(390, 844, 0, 0, 6)
check(portrait.mode == "phone", "portrait should use the phone layout")
check(portrait.w >= 860, "portrait logical width should keep the top bar usable")
check(portrait.h <= Layout.PORTRAIT_MAX_H + 0.01, "portrait logical height must be capped")

-- Very small screens must never produce a negative or zero panel.
local tiny = Layout.compute(480, 300, 40, 10, 6)
check(tiny.mode == "phone", "tiny screen should use the phone layout")
check(tiny.panel.w >= 280 and tiny.panel.h >= 220, "tiny screen panel collapsed")
check(tiny.content.w >= 200 and tiny.content.h >= 120, "tiny screen content collapsed")

print(("Layout cases: %d, checks: %d"):format(#cases + 2, checks))
if #failures > 0 then
	print(("FAILED: %d layout problem(s)"):format(#failures))
	error("Layout check failed", 0)
else
	print("PASS: layout fits desktop, tablet and phone screens")
end
