-- Voyages, digging, carrying chests and selling them.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Characters = require(RS.Shared.Characters)
local Util = require(script.Parent.Util)
local World = require(script.Parent.World)
local Ships = require(script.Parent.Ships)
local Combat = require(script.Parent.Combat)
local Enemies = require(script.Parent.Enemies)
local Remotes = RS.Remotes

local Treasure = { onSold = nil :: any } -- set by Main: (player, value, name)
local voyages = {} -- [crew id] = { island, mark, digs }
local v, rgb = Vector3.new, Color3.fromRGB
local folder = Instance.new("Folder")
folder.Name = "Treasure"
folder.Parent = workspace
local info = Instance.new("Folder") -- clients read each crew's voyage from here
info.Name = "Voyages"
info.Parent = RS
for _, f in Characters.Factions do -- crew ids are faction ids in this mode
	local c = Instance.new("Configuration")
	c.Name = f.id
	c.Parent = info
end

local DIGS = 4

local function pickTier()
	local total = 0
	for _, c in Config.Chests do
		total += c.weight
	end
	local r = math.random() * total
	for _, c in Config.Chests do
		r -= c.weight
		if r <= 0 then
			return c
		end
	end
	return Config.Chests[1]
end

function Treasure.chestModel(tier)
	local m = Instance.new("Model")
	m.Name = tier.name
	local box = Util.part(m, v(3.2, 1.8, 2.2), CFrame.new(), tier.color)
	m.PrimaryPart = box
	Util.part(m, v(3.2, 2.2, 2.2), CFrame.new(0, 0.9, 0), tier.color, Enum.Material.Wood, "Cylinder")
	for _, x in { -1.3, 0, 1.3 } do
		Util.part(m, v(0.35, 2.4, 2.4), CFrame.new(x, 0.9, 0), tier.trim, Enum.Material.Metal, "Cylinder")
		Util.part(m, v(0.35, 1.8, 2.36), CFrame.new(x, 0, 0), tier.trim, Enum.Material.Metal)
	end
	Util.part(m, v(0.7, 0.8, 0.3), CFrame.new(0, 0.7, -1.25), tier.trim, Enum.Material.Neon)
	for _, p in m:GetChildren() do
		local part = p :: BasePart
		part.CanCollide = false
		part.Massless = true
		if part ~= box then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = box, part
			w.Parent = part
			part.Anchored = false
		end
	end
	return m, box
end

local function release(chest) -- cut whatever is holding the chest
	local old = chest.PrimaryPart:FindFirstChild("Hold")
	if old then
		old:Destroy()
	end
end

-- Rest a chest on the ground, a deck, or the water.
function Treasure.place(chest, pos: Vector3)
	release(chest)
	local box = chest.PrimaryPart
	local params = RaycastParams.new()
	local skip: { Instance } = { folder, Combat.enemies }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	params.IgnoreWater = false
	local hit = workspace:Raycast(pos + v(0, 2, 0), v(0, -80, 0), params)
	local at = if hit then hit.Position else v(pos.X, 0, pos.Z)
	box.Anchored = true
	chest:PivotTo(CFrame.new(at + v(0, 0.9, 0)))
	local ship = hit and Ships.fromPart(hit.Instance)
	if ship and ship.alive then
		chest:PivotTo(ship.root.CFrame.Rotation + at + ship.root.CFrame.UpVector * 0.9)
		local w = Instance.new("WeldConstraint")
		w.Name = "Hold"
		w.Part0, w.Part1 = ship.root, box
		w.Parent = box
		box.Anchored = false
	end
	chest.Parent = folder
	chest:SetAttribute("Held", false)
	box.PickUp.Enabled = true
end

function Treasure.carriedBy(player)
	for _, c in folder:GetChildren() do
		if c:GetAttribute("Holder") == player.UserId and c:GetAttribute("Held") then
			return c
		end
	end
	return nil
end

local function pickUp(player, chest)
	local hum, root = Util.living(player.Character)
	if not hum or chest:GetAttribute("Held") or Treasure.carriedBy(player) or player:GetAttribute("Station") then
		return
	end
	release(chest)
	local box = chest.PrimaryPart
	chest:SetAttribute("Held", true)
	chest:SetAttribute("Holder", player.UserId)
	box.PickUp.Enabled = false
	box.Anchored = false
	local w = Instance.new("Weld")
	w.Name = "Hold"
	w.Part0, w.Part1 = root, box
	w.C0 = CFrame.new(0, 0.2, -2.3)
	w.Parent = box
	player.Character:SetAttribute("Carrying", true)
	Combat.refreshSpeed(player.Character)
end

function Treasure.drop(player)
	local chest = Treasure.carriedBy(player)
	if chest then
		Treasure.place(chest, chest.PrimaryPart.Position)
	end
	if player.Character then
		player.Character:SetAttribute("Carrying", nil)
		Combat.refreshSpeed(player.Character)
	end
end

function Treasure.spawnChest(pos, tier: any?)
	tier = tier or pickTier()
	local chest, box = Treasure.chestModel(tier)
	chest:SetAttribute("Value", tier.value)
	chest.Parent = folder
	Util.sign(box, tier.name, 3.5, tier.trim).MaxDistance = 60
	Util.prompt(box, "PickUp", "Carry", tier.name, 0.3, function(player)
		pickUp(player, chest)
	end)
	Treasure.place(chest, pos)
	return chest
end

-- Chests on a sinking ship float free. Runs before the ship model is destroyed.
function Treasure.rescueFrom(ship)
	for _, chest in folder:GetChildren() do
		if chest:IsA("Model") and chest.PrimaryPart then
			local hold = chest.PrimaryPart:FindFirstChild("Hold")
			if hold and hold:IsA("WeldConstraint") and hold.Part0 == ship.root then
				local p = chest.PrimaryPart.Position
				release(chest)
				chest.PrimaryPart.Anchored = true
				chest:PivotTo(CFrame.new(p.X, 0.6, p.Z))
			end
		end
	end
end

function Treasure.sell(player)
	local chest = Treasure.carriedBy(player)
	if not chest then
		Remotes.Notify:FireClient(player, "Bring me a chest and we'll talk.")
		return
	end
	local value, name = chest:GetAttribute("Value"), chest.Name
	chest:Destroy()
	player.Character:SetAttribute("Carrying", nil)
	Combat.refreshSpeed(player.Character)
	Treasure.onSold(player, value, name)
end

-- voyages ------------------------------------------------------------------------
local function publish(id)
	local c, voyage = info:FindFirstChild(id), voyages[id]
	c:SetAttribute("Island", voyage and voyage.island.name)
	c:SetAttribute("Target", voyage and voyage.pos)
	c:SetAttribute("Digs", voyage and voyage.digs)
end

function Treasure.startVoyage(player)
	local id = player:GetAttribute("Crew")
	if not id then
		return
	end
	if voyages[id] then
		Remotes.Notify:FireClient(player, "Your crew already has a map: " .. voyages[id].island.name)
		return
	end
	local choices = {}
	for _, i in Config.Islands do
		if i.kind ~= "outpost" then
			table.insert(choices, i)
		end
	end
	local island = choices[math.random(#choices)]
	local pos = World.spot(island, 0.3, 0.7)
	local f = Characters.FactionById[player:GetAttribute("Faction")]
	local mark = Instance.new("Model")
	mark.Name = "Mark"
	local base = Util.part(mark, v(7, 0.3, 1.5), CFrame.new(pos + v(0, 0.2, 0)) * CFrame.Angles(0, math.pi / 4, 0), f.color, Enum.Material.Neon)
	Util.part(mark, v(7, 0.3, 1.5), CFrame.new(pos + v(0, 0.2, 0)) * CFrame.Angles(0, -math.pi / 4, 0), f.color, Enum.Material.Neon)
	for _, p in mark:GetChildren() do
		(p :: BasePart).CanCollide = false
	end
	mark.Parent = folder
	local voyage = { island = island, pos = pos, mark = mark, digs = 0 }
	voyages[id] = voyage
	Util.prompt(base, "Dig", "Dig", f.name .. " treasure", 0.9, function(digger)
		if voyages[id] ~= voyage or not Util.living(digger.Character) then
			return
		end
		voyage.digs += 1
		Combat.effect("swing", { model = digger.Character, heavy = true })
		Combat.effect("impact", { id = 0, pos = pos, radius = 5, color = rgb(214, 190, 140) })
		if voyage.digs == 2 then
			for i = 1, 3 do
				local a = i * 2.1
				Enemies.spawn(World.ground(pos.X + math.cos(a) * 14, pos.Z + math.sin(a) * 14))
			end
			Remotes.Notify:FireClient(digger, "The Drowned heard your shovel!")
		end
		if voyage.digs >= DIGS then
			mark:Destroy()
			voyages[id] = nil
			local chest = Treasure.spawnChest(pos)
			Treasure.tell(id, chest.Name .. " unearthed! Get it back to Lanternfall.")
		end
		publish(id)
	end)
	publish(id)
	Treasure.tell(id, "New voyage: dig on " .. island.name .. ". Press M for the map.")
end

function Treasure.tell(crewId, text)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Crew") == crewId then
			Remotes.Notify:FireClient(p, text)
		end
	end
end

return Treasure
