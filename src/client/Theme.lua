--!nocheck
-- src/client/Theme.lua
-- Small UI building helpers and the color palette used by every panel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)

local Theme = {}

-- When set (for example 40 on phones), mini buttons are at least this tall.
Theme.minTouchHeight = nil

Theme.C = {
	bg = 0x0E1F30,
	panel = 0x14293D,
	panel2 = 0x1B3A55,
	panel3 = 0x24496A,
	stroke = 0x2F5F86,
	accent = 0xFFD23F,
	accent2 = 0x39A7E8,
	orange = 0xFF8A2B,
	mint = 0x6FE3B1,
	coral = 0xFF6B6B,
	text = 0xF6FBFF,
	muted = 0xA9BFD2,
	dark = 0x0F2233,
	good = 0x3DD68C,
	warn = 0xFFB347,
	error = 0xFF6B6B,
	info = 0x39A7E8,
	disabledBg = 0x22384D,
	disabledText = 0x6F8599,
}

function Theme.color(hexValue)
	local r, g, b = Util.hex(hexValue)
	return Color3.fromRGB(r, g, b)
end

function Theme.new(className, props, parent)
	local inst = Instance.new(className)
	for key, value in pairs(props or {}) do
		if key ~= "Parent" then
			inst[key] = value
		end
	end
	inst.Parent = parent
	return inst
end

function Theme.corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = inst
	return c
end

function Theme.stroke(inst, hexValue, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = Theme.color(hexValue or Theme.C.stroke)
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.35
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

function Theme.gradient(inst, hexA, hexB, rotation)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Theme.color(hexA), Theme.color(hexB))
	g.Rotation = rotation or 90
	g.Parent = inst
	return g
end

-- TextLabel with friendly defaults. Any prop can be overridden.
function Theme.label(parent, text, props)
	local merged = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Theme.color(Theme.C.text),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = text or "",
	}
	for key, value in pairs(props or {}) do
		merged[key] = value
	end
	return Theme.new("TextLabel", merged, parent)
end

function Theme.scroll(parent)
	local scroll = Theme.new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Theme.color(Theme.C.accent2),
		ScrollBarImageTransparency = 0.25,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	}, parent)
	return scroll
end

function Theme.card(parent, order, height)
	local card = Theme.new("Frame", {
		Size = UDim2.new(1, -14, 0, height),
		LayoutOrder = order or 1,
		BackgroundColor3 = Theme.color(Theme.C.panel2),
		BorderSizePixel = 0,
	}, parent)
	Theme.corner(card, 14)
	Theme.stroke(card, Theme.C.stroke, 1, 0.4)
	return card
end

function Theme.miniButton(parent, text, bgHex, fgHex, width, height, enabled, onClick)
	local buttonHeight = height or 30
	if Theme.minTouchHeight and buttonHeight < Theme.minTouchHeight then
		buttonHeight = Theme.minTouchHeight
	end
	local btn = Theme.new("TextButton", {
		Size = UDim2.fromOffset(width, buttonHeight),
		BackgroundColor3 = Theme.color(enabled and (bgHex or Theme.C.accent2) or Theme.C.disabledBg),
		Text = text,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Theme.color(enabled and (fgHex or Theme.C.dark) or Theme.C.disabledText),
		BorderSizePixel = 0,
		AutoButtonColor = enabled == true,
	}, parent)
	Theme.corner(btn, 8)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.PaddingTop = UDim.new(0, 3)
	padding.PaddingBottom = UDim.new(0, 3)
	padding.Parent = btn
	if enabled and onClick then
		btn.Activated:Connect(onClick)
	end
	return btn
end

-- Small 2D duck picture made from frames. Pass nil for a locked "?" badge.
function Theme.duckBadge(parent, duck, size)
	local badge = Theme.new("Frame", {
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	}, parent)

	local bodyHex
	if duck then
		bodyHex = duck.rainbow and 0xFF7BD5 or duck.colorHex
	else
		bodyHex = 0x31475E
	end
	local bodyColor = Theme.color(bodyHex)

	local body = Theme.new("Frame", {
		Size = UDim2.fromOffset(size * 0.62, size * 0.46),
		Position = UDim2.fromOffset(size * 0.10, size * 0.38),
		BackgroundColor3 = bodyColor,
		BorderSizePixel = 0,
	}, badge)
	Theme.corner(body, 999)

	local head = Theme.new("Frame", {
		Size = UDim2.fromOffset(size * 0.44, size * 0.44),
		Position = UDim2.fromOffset(size * 0.42, size * 0.12),
		BackgroundColor3 = bodyColor,
		BorderSizePixel = 0,
	}, badge)
	Theme.corner(head, 999)

	local beak = Theme.new("Frame", {
		Size = UDim2.fromOffset(size * 0.25, size * 0.13),
		Position = UDim2.fromOffset(size * 0.75, size * 0.30),
		BackgroundColor3 = duck and Theme.color(Theme.C.orange) or Theme.color(0x4E6680),
		BorderSizePixel = 0,
	}, badge)
	Theme.corner(beak, 5)

	local eye = Theme.new("Frame", {
		Size = UDim2.fromOffset(size * 0.075, size * 0.075),
		Position = UDim2.fromOffset(size * 0.66, size * 0.24),
		BackgroundColor3 = duck and Theme.color(0x13202E) or Theme.color(0x4E6680),
		BorderSizePixel = 0,
	}, badge)
	Theme.corner(eye, 999)

	if duck and duck.isHuge then
		for index = 0, 2 do
			Theme.new("Frame", {
				Size = UDim2.fromOffset(size * 0.07, size * 0.12),
				Position = UDim2.fromOffset(size * (0.50 + index * 0.08), size * 0.02),
				BackgroundColor3 = Theme.color(0xFFC83D),
				BorderSizePixel = 0,
			}, badge)
		end
	end

	if not duck then
		Theme.label(badge, "?", {
			Size = UDim2.fromScale(1, 1),
			Font = Enum.Font.GothamBlack,
			TextSize = math.max(12, math.floor(size * 0.5)),
			TextColor3 = Theme.color(0x8FA8C0),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTransparency = 0.1,
		})
	end
	return badge
end

-- Previous / page x of y / Next row. Caller positions the returned frame.
function Theme.pager(parent, page, totalPages, onPrev, onNext)
	local row = Theme.new("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
	}, parent)

	local prev = Theme.miniButton(row, "PREV", Theme.C.panel2, Theme.C.text, 100, 32, page > 1, onPrev)
	prev.AnchorPoint = Vector2.new(0, 0.5)
	prev.Position = UDim2.new(0, 0, 0.5, 0)

	Theme.label(row, string.format("Page %d / %d", page, totalPages), {
		Size = UDim2.new(1, 0, 0, 32),
		Position = UDim2.new(0, 0, 0.5, -16),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Theme.color(Theme.C.muted),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local nextBtn = Theme.miniButton(row, "NEXT", Theme.C.panel2, Theme.C.text, 100, 32, page < totalPages, onNext)
	nextBtn.AnchorPoint = Vector2.new(1, 0.5)
	nextBtn.Position = UDim2.new(1, 0, 0.5, 0)
	return row
end

return Theme
