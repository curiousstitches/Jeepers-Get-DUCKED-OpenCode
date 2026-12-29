--!nocheck
-- src/shared/Layout.lua
-- Pure layout math for desktop, tablet and phone screens.
-- The client scales one logical canvas to fit the usable screen area, then
-- places the top bar, sidebar, panel, event bar and touch targets from this table.
-- No Roblox globals, so tools/check_layout.luau can test it offline.

local Layout = {}

Layout.BASE_W = 1280
Layout.BASE_H = 720
Layout.SIDEBAR_ITEMS = 10
Layout.PORTRAIT_MAX_H = 900

-- How many equal columns of at least minCellW fit in contentW.
function Layout.columns(contentW, minCellW, maxCols, gap)
	gap = gap or 10
	local count = math.floor((contentW + gap) / (minCellW + gap))
	return math.clamp(count, 1, maxCols or 99)
end

-- vw, vh: full viewport in pixels.
-- insetTop: top bar / safe inset in pixels (GuiService:GetGuiInset().Y).
-- padX, padY: extra safe padding in pixels on each side.
function Layout.compute(vw, vh, insetTop, padX, padY)
	insetTop = math.max(0, tonumber(insetTop) or 0)
	padX = math.max(0, tonumber(padX) or 8)
	padY = math.max(0, tonumber(padY) or 6)

	local usableW = math.max(320, vw - padX * 2)
	local usableH = math.max(240, vh - insetTop - padY * 2)

	local mode
	if usableW >= 1200 and usableH >= 640 then
		mode = "desktop"
	elseif usableW >= 860 and usableH >= 560 then
		mode = "tablet"
	else
		mode = "phone"
	end

	local designH = 720
	if mode == "tablet" then
		designH = 660
	elseif mode == "phone" then
		designH = 500
	end
	local minW = 1180
	if mode == "tablet" then
		minW = 960
	elseif mode == "phone" then
		minW = 860
	end

	local scale = usableH / designH
	if usableW / scale < minW then
		scale = usableW / minW
	end
	scale = math.clamp(scale, 0.4, 1.6)

	local w = usableW / scale
	local h = usableH / scale
	if h > Layout.PORTRAIT_MAX_H then
		h = Layout.PORTRAIT_MAX_H
	end

	local margin = (mode == "phone") and 10 or 16
	local gap = (mode == "phone") and 6 or 8
	local pillH = (mode == "phone") and 40 or 44
	local topY = 10
	local badgeSize = (mode == "phone") and 40 or 46

	-- Top bar: logo badge on the left, four pills packed from the right.
	local showLogoText = w >= 1150
	local logoEnd = showLogoText and (margin + badgeSize + 10 + 300) or (margin + badgeSize)
	local mapW = (mode == "phone") and 250 or 320
	local rebirthW = (mode == "phone") and 112 or 156
	local tokenW = (mode == "phone") and 140 or 188
	local coinW = (mode == "phone") and 140 or 188

	local function pillsTotal()
		return coinW + tokenW + rebirthW + mapW + gap * 3
	end
	local startX = w - margin - pillsTotal()
	if startX < logoEnd + 8 then
		local squeeze = (logoEnd + 8) - startX
		local cut = math.min(squeeze, math.max(0, mapW - 150))
		mapW -= cut
		squeeze -= cut
		if squeeze > 0 and showLogoText then
			showLogoText = false
			logoEnd = margin + badgeSize
			squeeze = math.max(0, (logoEnd + 8) - (w - margin - pillsTotal()))
		end
		if squeeze > 0 then
			local share = math.ceil(squeeze / 3)
			coinW = math.max(96, coinW - share)
			tokenW = math.max(96, tokenW - share)
			rebirthW = math.max(86, rebirthW - share)
		end
	end
	local mapX = w - margin - mapW
	local rebirthX = mapX - gap - rebirthW
	local tokenX = rebirthX - gap - tokenW
	local coinX = tokenX - gap - coinW

	-- Sidebar: one column on desktop and tablet, two columns on phones.
	local columns = (mode == "phone") and 2 or 1
	local cellW = (mode == "phone") and 96 or 160
	local itemGap = (mode == "phone") and 6 or 5
	local cellH = (mode == "phone") and 50 or 38
	local rows = math.ceil(Layout.SIDEBAR_ITEMS / columns)
	local sbX = margin
	local sbY = topY + pillH + ((mode == "phone") and 10 or 14)
	local sbW = columns * cellW + (columns - 1) * itemGap
	local sbH = rows * cellH + (rows - 1) * itemGap

	-- Three shortcut buttons under the sidebar: Auto-Hatch, Equip Best, Daily.
	local hudBtnH = (mode == "phone") and 42 or 40
	local hudGap = 5
	local hudY = sbY + sbH + 8
	local maxHudY = h - margin - (hudBtnH * 3 + hudGap * 2)
	if hudY > maxHudY then
		hudY = maxHudY
	end

	-- Main panel and its content area.
	local panelX = sbX + sbW + ((mode == "phone") and 8 or 16)
	local panelY = sbY
	local panelW = math.max(280, w - panelX - margin)
	local panelH = math.max(220, h - panelY - margin)
	local eventBarH = 34
	local contentPad = (mode == "phone") and 12 or 16
	local contentY = 62
	local contentW = math.max(200, panelW - contentPad * 2)
	local contentH = math.max(120, panelH - contentY - 12)

	return {
		mode = mode,
		scale = scale,
		w = w,
		h = h,
		usableW = usableW,
		usableH = usableH,
		viewportW = vw,
		viewportH = vh,
		margin = margin,
		gap = gap,
		topY = topY,
		pillH = pillH,
		badgeSize = badgeSize,
		showLogoText = showLogoText,
		coins = { x = coinX, w = coinW },
		tokens = { x = tokenX, w = tokenW },
		rebirths = { x = rebirthX, w = rebirthW },
		map = { x = mapX, w = mapW, y = topY, h = pillH + 4 },
		sidebar = { x = sbX, y = sbY, w = sbW, h = sbH, columns = columns, cellW = cellW, cellH = cellH, gap = itemGap },
		hud = { y = hudY, h = hudBtnH, gap = hudGap, w = sbW, count = 3 },
		panel = { x = panelX, y = panelY, w = panelW, h = panelH },
		eventBar = { x = panelX, y = sbY, w = panelW, h = eventBarH },
		content = { x = contentPad, y = contentY, w = contentW, h = contentH },
		btnH = (mode == "phone") and 52 or 36,
		btnSmallH = (mode == "phone") and 40 or 28,
		tallBtnH = (mode == "phone") and 44 or 34,
		toastW = (mode == "phone") and 280 or 326,
		dialogW = math.min(560, w - 24),
		dialogH = math.min(560, h - 24),
	}
end

return Layout
