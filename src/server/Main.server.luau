local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")

local Config = require(RS.Shared.Config)
local Characters = require(RS.Shared.Characters)
local Costume = require(RS.Shared.Costume)
local Util = require(script.Parent.Util)
local World = require(script.Parent.World)
local Ships = require(script.Parent.Ships)
local Combat = require(script.Parent.Combat)
local Enemies = require(script.Parent.Enemies)
local Treasure = require(script.Parent.Treasure)
local GhostShip = require(script.Parent.GhostShip)
local Data = require(script.Parent.Data)
local Remotes = RS.Remotes

-- Ships only collide with people. Beaches and other hulls are handled by ShipMath.pushOut.
PhysicsService:RegisterCollisionGroup("Ship")
PhysicsService:RegisterCollisionGroup("Crew")
PhysicsService:CollisionGroupSetCollidable("Ship", "Default", false)
PhysicsService:CollisionGroupSetCollidable("Ship", "Ship", false)

for _, f in Characters.Factions do
	local t = Instance.new("Team")
	t.Name = f.name
	t.TeamColor = BrickColor.new(f.brick)
	t.AutoAssignable = false
	t.Parent = Teams
end

-- wiring between modules -----------------------------------------------------------
Ships.onCannon = function(ship, origin, dir, player)
	local c = Config.Ship
	local up = Ships.upgrades[ship.crew]
	local boost = 1 + 0.2 * (if up then up.Cannons else 0)
	Combat.effect("muzzle", { pos = origin, dir = dir })
	Combat.shoot(
		{ crew = ship.crew, player = player, model = player and player.Character },
		origin,
		dir * c.CANNON_SPEED + ship.root.AssemblyLinearVelocity,
		{ damage = c.CANNON_SPLASH, hull = c.CANNON_DAMAGE * boost, blast = c.CANNON_BLAST, gravity = c.CANNON_GRAVITY, knock = 45, size = 1.5, life = 6 },
		Color3.fromRGB(50, 50, 58),
		ship
	)
end

local function crewActive(id)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Crew") == id then
			return true
		end
	end
	return false
end

Ships.onSunk = function(ship)
	task.delay(5, Treasure.rescueFrom, ship)
	if ship.crew == "Unlit" then
		local p = Vector3.new(ship.state.x, 0, ship.state.z)
		task.delay(7, function()
			for i = 1, 2 do
				Treasure.spawnChest(p + Vector3.new(i * 10 - 15, 0, 0), Config.Chests[math.random(2, 3)])
			end
		end)
		Remotes.Notify:FireAllClients("The Unlit has gone under. Its chests are floating free!")
		return
	end
	Treasure.tell(ship.crew, "Your ship is lost! A new one will be ready at your pier.")
	task.delay(Config.Ship.RESPAWN, function()
		if crewActive(ship.crew) and not Ships.of(ship.crew) then
			Ships.spawnFor(ship.crew, ship.faction)
		end
	end)
end

Enemies.onKilled = function(player)
	Data.add(player, Config.Enemy.reward)
end

Treasure.onSold = function(player, value, name)
	-- the whole crew gets paid in full, so nobody fights over who carries the chest
	local id = player:GetAttribute("Crew")
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Crew") == id then
			Data.add(p, value)
		end
	end
	Treasure.tell(id, name .. " sold! +" .. value .. " Berries for everyone in the crew.")
end

-- spawning ---------------------------------------------------------------------------
local ready = false
local spawning = {}

local function spawnPlayer(player, onShip)
	local id = player:GetAttribute("Character")
	local def = Characters.ById[id or ""]
	if not def or spawning[player] then
		return
	end
	spawning[player] = true
	local ok, err = pcall(function()
		player:LoadCharacterWithHumanoidDescriptionAsync(Costume.description(id))
	end)
	spawning[player] = nil
	local model = player.Character
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not ok or not hum then
		warn("Could not spawn " .. player.Name .. ": " .. tostring(err))
		return
	end
	local face = model:FindFirstChild("face", true)
	if face and face:IsA("Decal") then
		face.Transparency = 1
	end
	local function group(p)
		if p:IsA("BasePart") then
			p.CollisionGroup = "Crew"
		end
	end
	model.DescendantAdded:Connect(group)
	for _, p in model:GetDescendants() do
		group(p)
	end
	Costume.apply(model, id)
	hum.UseJumpPower = false
	hum.JumpHeight = 8.5
	hum.MaxHealth = def.health
	hum.Health = def.health
	hum.DisplayName = def.name
	model:SetAttribute("BaseSpeed", def.speed)
	Combat.refreshSpeed(model)

	local crew = player:GetAttribute("Crew")
	local ship = Ships.of(crew)
	if onShip and ship then
		model:PivotTo(ship.root.CFrame * CFrame.new(math.random(-3, 3), 4, 2))
	else
		model:PivotTo(World.spawns[crew])
	end
	hum.Died:Once(function()
		Ships.leaveStation(player)
		Treasure.drop(player)
		task.wait(Config.RESPAWN_TIME)
		if player.Parent and player.Character == model then
			spawnPlayer(player, true)
		end
	end)
end

Remotes.ChooseCharacter.OnServerInvoke = function(player, id)
	local def = type(id) == "string" and Characters.ById[id]
	if not def then
		return false, "Unknown character"
	end
	if not ready then
		return false, "The tide is still coming in. Try again in a moment."
	end
	if spawning[player] then
		return false, "Already spawning"
	end
	if not Data.owns(player, id) then
		return false, "Unlock " .. def.name .. " first"
	end
	local _, root = Util.living(player.Character)
	if root and root.Position.Magnitude > Config.SAFE_RADIUS then
		return false, "You can only switch at Lanternfall"
	end
	Ships.leaveStation(player)
	Treasure.drop(player)
	player:SetAttribute("Character", id)
	player:SetAttribute("Faction", def.faction)
	player:SetAttribute("Crew", def.faction) -- one crew per faction in this mode
	Combat.forget(player) -- a new character starts with fresh cooldowns and an empty ultimate
	player.Team = Teams:FindFirstChild(Characters.FactionById[def.faction].name)
	local crew = player:GetAttribute("Crew")
	if not Ships.of(crew) then
		Ships.spawnFor(crew, def.faction)
	end
	spawnPlayer(player, false)
	return true
end

Remotes.Unlock.OnServerInvoke = function(player, id)
	local _, root = Util.living(player.Character)
	if root and root.Position.Magnitude > Config.SAFE_RADIUS then
		return false, "You can only unlock characters at Lanternfall"
	end
	local ok, why = Data.buy(player, id)
	if ok then
		task.spawn(Data.save, player)
	end
	return ok, why
end

-- requests from clients ----------------------------------------------------------------
Remotes.UseAbility.OnServerEvent:Connect(Combat.use)
Remotes.FireCannon.OnServerEvent:Connect(Ships.fireCannon)
Remotes.Helm.OnServerEvent:Connect(Ships.steer)
Remotes.LeaveStation.OnServerEvent:Connect(Ships.leaveStation)
Remotes.Drop.OnServerEvent:Connect(Treasure.drop)

local recallReady = {}
Remotes.Recall.OnServerEvent:Connect(function(player)
	local ship = Ships.of(player:GetAttribute("Crew"))
	local hum, root = Util.living(player.Character)
	if not hum or not ship then
		return
	end
	if player.Character:GetAttribute("Carrying") then
		Remotes.Notify:FireClient(player, "You can't recall while carrying a chest.")
	elseif os.clock() < (recallReady[player] or 0) then
		Remotes.Notify:FireClient(player, "Recall ready in " .. math.ceil(recallReady[player] - os.clock()) .. "s")
	else
		recallReady[player] = os.clock() + 30
		Ships.leaveStation(player)
		root.AssemblyLinearVelocity = Vector3.zero
		player.Character:PivotTo(ship.root.CFrame * CFrame.new(0, 4, 2))
	end
end)

Remotes.Buy.OnServerEvent:Connect(function(player, key)
	local up = type(key) == "string" and Config.Upgrades[key]
	local id = player:GetAttribute("Crew")
	local levels = id and Ships.upgrades[id]
	local _, root = Util.living(player.Character)
	local gold = Data.gold(player)
	if not up or not levels or not root or not gold then
		return
	end
	if (root.Position - World.prompts.Shipwright.Parent.Position).Magnitude > 25 then
		return
	end
	local cost = up.cost * (levels[key] + 1)
	if levels[key] >= up.max then
		Remotes.Notify:FireClient(player, up.name .. " is already maxed out.")
	elseif gold.Value < cost then
		Remotes.Notify:FireClient(player, "You need " .. cost - gold.Value .. " more Berries.")
	else
		gold.Value -= cost
		levels[key] += 1
		RS.Voyages[id]:SetAttribute(key, levels[key])
		Treasure.tell(id, player.DisplayName .. " bought " .. up.name .. " level " .. levels[key])
	end
end)

-- players ---------------------------------------------------------------------------------
local function join(player)
	player:GetAttributeChangedSignal("Station"):Connect(function()
		if player.Character then
			Combat.refreshSpeed(player.Character)
		end
	end)
	Data.join(player)
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
Players.PlayerRemoving:Connect(function(player)
	Ships.leaveStation(player)
	Treasure.drop(player)
	Combat.forget(player)
	recallReady[player] = nil
	Data.leave(player)
end)

-- start --------------------------------------------------------------------------------------
workspace:SetAttribute("Wind", 0.6)
World.build()
World.prompts.Board.Triggered:Connect(Treasure.startVoyage)
World.prompts.Merchant.Triggered:Connect(Treasure.sell)
Enemies.start()
ready = true
workspace:SetAttribute("Ready", true)

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	Ships.step(dt)
	Combat.step(dt)
end)
task.spawn(function()
	while true do
		task.wait(0.2)
		Enemies.think()
		GhostShip.think()
		Combat.tickStatuses()
		Ships.publish()
	end
end)
task.spawn(function()
	while task.wait(75) do
		workspace:SetAttribute("Wind", workspace:GetAttribute("Wind") + (math.random() - 0.5) * 2)
	end
end)
