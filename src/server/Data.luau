-- Saves Berries and unlocked characters. If a save cannot be loaded we never write over it.
-- The save keeps its old field name, so gold earned before the rename carries over as Berries.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Characters = require(RS.Shared.Characters)
local Config = require(RS.Shared.Config)
local DataStoreService = game:GetService("DataStoreService")
local Data = {}
local loaded = {}
local store
pcall(function()
	store = DataStoreService:GetDataStore("WakebreakersV1")
end)

function Data.join(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local gold = Instance.new("IntValue")
	gold.Name = "Berries"
	gold.Parent = stats
	stats.Parent = player
	local ok, saved = pcall(function()
		return store:GetAsync("p" .. player.UserId)
	end)
	if ok then
		loaded[player] = true
		if type(saved) == "table" then
			gold.Value += saved.gold or 0
			for id in (if type(saved.owned) == "table" then saved.owned else {}) do
				Data.grant(player, id)
			end
		end
	else
		warn("Berries and unlocks will not be saved this session: " .. tostring(saved))
	end
end

function Data.gold(player)
	local stats = player:FindFirstChild("leaderstats")
	return stats and stats:FindFirstChild("Berries")
end

function Data.add(player, amount)
	local g = Data.gold(player)
	if g then
		g.Value += amount
	end
end

-- Unlocks live in attributes, so the player's own screens can read them.
function Data.owns(player, id)
	local def = Characters.ById[id]
	return def ~= nil and (Config.Unlocks[def.tier] == 0 or player:GetAttribute("Owns_" .. id) == true)
end

function Data.grant(player, id)
	if type(id) == "string" and Characters.ById[id] then
		player:SetAttribute("Owns_" .. id, true)
	end
end

function Data.buy(player, id)
	local def = type(id) == "string" and Characters.ById[id]
	local g = Data.gold(player)
	if not def or not g then
		return false, "Unknown character"
	end
	if Data.owns(player, id) then
		return false, "You already have " .. def.name
	end
	local price = Config.Unlocks[def.tier]
	if g.Value < price then
		return false, "You need " .. price - g.Value .. " more Berries"
	end
	g.Value -= price
	Data.grant(player, id)
	return true
end

function Data.save(player)
	local g = Data.gold(player)
	if loaded[player] and g then
		local value, owned = g.Value, {}
		for _, def in Characters.List do
			if player:GetAttribute("Owns_" .. def.id) then
				owned[def.id] = true
			end
		end
		pcall(function()
			store:UpdateAsync("p" .. player.UserId, function(old)
				old = if type(old) == "table" then old else {}
				old.gold = value
				old.owned = owned
				return old
			end)
		end)
	end
end

function Data.leave(player)
	Data.save(player)
	loaded[player] = nil
end

task.spawn(function()
	while task.wait(120) do
		for _, p in Players:GetPlayers() do
			Data.save(p)
		end
	end
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		task.spawn(Data.save, p)
	end
	task.wait(2)
end)

return Data
