--!nocheck
-- src/shared/Util.lua
-- Small pure helpers used by server, client and config checks.

local Util = {}

function Util.clamp(value, minimum, maximum)
	if value < minimum then
		return minimum
	elseif value > maximum then
		return maximum
	end
	return value
end

function Util.round(value, places)
	local mult = 10 ^ (places or 0)
	return math.floor(value * mult + 0.5) / mult
end

function Util.deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = Util.deepCopy(item)
	end
	return copy
end

function Util.sum(list)
	local total = 0
	for _, value in ipairs(list) do
		total += value
	end
	return total
end

-- 1234 -> "1,234"; keeps integers readable in HUD labels.
function Util.comma(value)
	local text = tostring(math.floor(value + 0.5))
	local sign = ""
	if text:sub(1, 1) == "-" then
		sign = "-"
		text = text:sub(2)
	end
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return sign .. formatted
end

-- Short number for big coin values: 1,250 -> "1.25K", 2500000 -> "2.5M".
function Util.fmt(value)
	local n = tonumber(value) or 0
	local negative = n < 0
	n = math.abs(n)
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
	local index = 1
	while n >= 1000 and index < #suffixes do
		n /= 1000
		index += 1
	end
	local text
	if index == 1 then
		text = tostring(math.floor(n + 0.5))
	elseif n >= 100 then
		text = string.format("%.0f", n)
	elseif n >= 10 then
		text = string.format("%.1f", n)
	else
		text = string.format("%.2f", n)
	end
	text = text:gsub("%.?0+$", "")
	if text == "" then
		text = "0"
	end
	return (negative and "-" or "") .. text .. suffixes[index]
end

-- 12.5 -> "12.5%", 12 -> "12%", 0.005 -> "0.005%".
function Util.pct(value, maxPlaces)
	local n = tonumber(value) or 0
	local places = maxPlaces or 3
	local factor = 10 ^ places
	local rounded = math.floor(n * factor + 0.5) / factor
	local text = string.format("%." .. tostring(places) .. "f", rounded)
	text = text:gsub("0+$", ""):gsub("%.$", "")
	if text == "" or text == "-" then
		text = "0"
	end
	return text .. "%"
end

function Util.timeText(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function Util.hex(hexValue)
	local r = math.floor(hexValue / 65536) % 256
	local g = math.floor(hexValue / 256) % 256
	local b = hexValue % 256
	return r, g, b
end

return Util
