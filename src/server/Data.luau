-- Gold saving. If a save cannot be loaded we never write over it.
local Players = game:GetService("Players")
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
	gold.Name = "Gold"
	gold.Parent = stats
	stats.Parent = player
	local ok, saved = pcall(function()
		return store:GetAsync("p" .. player.UserId)
	end)
	if ok then
		loaded[player] = true
		gold.Value += if type(saved) == "table" then saved.gold or 0 else 0
	else
		warn("Gold will not be saved this session: " .. tostring(saved))
	end
end

function Data.gold(player)
	local stats = player:FindFirstChild("leaderstats")
	return stats and stats:FindFirstChild("Gold")
end

function Data.add(player, amount)
	local g = Data.gold(player)
	if g then
		g.Value += amount
	end
end

function Data.save(player)
	local g = Data.gold(player)
	if loaded[player] and g then
		local value = g.Value
		pcall(function()
			store:UpdateAsync("p" .. player.UserId, function(old)
				old = if type(old) == "table" then old else {}
				old.gold = value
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
