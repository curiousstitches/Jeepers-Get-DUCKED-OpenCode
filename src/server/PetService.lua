--!nocheck
-- src/server/PetService.lua
-- Equip and unequip ducks. The server checks ownership and slot limits.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local DuckCatalog = require(Shared.DuckCatalog)
local Profiles = require(script.Parent.Profiles)
local Remotes = require(script.Parent.Remotes)

local Notice = Remotes.event("Notice")

local PetService = {}

local function notice(player, text, tone)
	Notice:FireClient(player, { text = text, tone = tone or "info" })
end

local function countEquipped(profile, duckId)
	local total = 0
	for _, id in ipairs(profile.equipped) do
		if id == duckId then
			total += 1
		end
	end
	return total
end

function PetService.Equip(player, duckId)
	local profile = Profiles.Get(player)
	if not profile or type(duckId) ~= "string" then
		return
	end
	if not DuckCatalog.ById[duckId] then
		return
	end
	local owned = profile.inventory[duckId] or 0
	if owned <= 0 then
		notice(player, "You do not own that duck.", "warn")
		return
	end
	local stats = Profiles.GetStats(player)
	if not stats then
		return
	end
	if #profile.equipped >= stats.petSlots then
		notice(player, "All duck slots are full. Unequip a duck or get VIP for +2 slots.", "warn")
		return
	end
	if countEquipped(profile, duckId) >= owned then
		notice(player, "Every copy of that duck is already equipped.", "warn")
		return
	end
	profile.equipped[#profile.equipped + 1] = duckId
	Profiles.PushStats(player)
end

function PetService.Unequip(player, duckId)
	local profile = Profiles.Get(player)
	if not profile or type(duckId) ~= "string" then
		return
	end
	for index = #profile.equipped, 1, -1 do
		if profile.equipped[index] == duckId then
			table.remove(profile.equipped, index)
			Profiles.PushStats(player)
			return
		end
	end
end

function PetService.EquipBest(player)
	local profile = Profiles.Get(player)
	if not profile then
		return
	end
	local stats = Profiles.GetStats(player)
	if not stats then
		return
	end

	local ownedIds = {}
	for duckId, count in pairs(profile.inventory) do
		if count > 0 and DuckCatalog.ById[duckId] then
			ownedIds[#ownedIds + 1] = duckId
		end
	end
	table.sort(ownedIds, function(a, b)
		return DuckCatalog.compare(DuckCatalog.ById[a], DuckCatalog.ById[b])
	end)

	local newEquipped = {}
	for _, duckId in ipairs(ownedIds) do
		local copies = math.min(profile.inventory[duckId] or 0, stats.petSlots - #newEquipped)
		for _ = 1, copies do
			if #newEquipped >= stats.petSlots then
				break
			end
			newEquipped[#newEquipped + 1] = duckId
		end
		if #newEquipped >= stats.petSlots then
			break
		end
	end
	profile.equipped = newEquipped
	Profiles.PushStats(player)
	if #newEquipped == 0 then
		notice(player, "Hatch an egg to get your first duck.", "info")
	else
		notice(player, "Equipped your best ducks.", "good")
	end
end

return PetService
