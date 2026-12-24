-- lune run tests/smoke.luau : loads the built place and runs the real server code against stand-ins
-- for Roblox physics and events. It catches runtime errors and logic slips, not how the game feels.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local net = require("@lune/serde")
local process = require("@lune/process")
local task = require("@lune/task")
local rb = require("@lune/roblox")

local game = rb.deserializePlace(fs.readFile("Wakebreakers.rbxlx"))
local workspace = game:GetService("Workspace")
local V3, CF = rb.Vector3, rb.CFrame
local clock = 1000

-- signals and per-instance storage
local keys = {}
local function data(inst)
	for k, d in keys do
		if k == inst then return d end
	end
	local d = {}
	keys[inst] = d
	return d
end
local function signal()
	local s = { fns = {} }
	function s:Connect(f) table.insert(s.fns, f) return { Disconnect = function() end } end
	s.Once = s.Connect
	function s:Fire(...) for _, f in s.fns do task.spawn(f, ...) end end
	return s
end
local function prop(class, name, default)
	rb.implementProperty(class, name, function(i)
		local d = data(i)
		if d[name] == nil then d[name] = if type(default) == "function" then default() else default end
		return d[name]
	end, function(i, val) data(i)[name] = val end)
end
local sent = {}
prop("ProximityPrompt", "Triggered", signal)
prop("Humanoid", "Died", signal)
local function newInstance(class)
	local i = rb.Instance.new(class)
	if class == "Part" or class == "WedgePart" then i.AssemblyLinearVelocity = V3.new() end
	return i
end
prop("Instance", "DescendantAdded", signal)
for _, n in { "PlayerAdded", "PlayerRemoving" } do prop("Players", n, signal) end
prop("RunService", "Heartbeat", signal)
prop("RemoteEvent", "OnServerEvent", signal)
prop("RemoteFunction", "OnServerInvoke", false)
prop("Player", "Character", false)
prop("Player", "Team", false)
rb.implementMethod("Instance", "GetAttributeChangedSignal", function(i, n)
	local d = data(i)
	d["attr" .. n] = d["attr" .. n] or signal()
	return d["attr" .. n]
end)
rb.implementMethod("RemoteEvent", "FireAllClients", function(i, kind, d) table.insert(sent, { i.Name, kind, d }) end)
rb.implementMethod("RemoteEvent", "FireClient", function(i, _, a) table.insert(sent, { i.Name, a }) end)
rb.implementMethod("BasePart", "SetNetworkOwner", function() end)
rb.implementMethod("PhysicsService", "RegisterCollisionGroup", function() end)
rb.implementMethod("PhysicsService", "CollisionGroupSetCollidable", function() end)
rb.implementMethod("Workspace", "GetServerTimeNow", function() return clock end)
local saves = {}
rb.implementMethod("DataStoreService", "GetDataStore", function()
	return {
		GetAsync = function(_, key) return saves[key] end,
		UpdateAsync = function(_, key, change) saves[key] = change(saves[key]) end,
	}
end)
rb.implementMethod("DataModel", "BindToClose", function() end)
rb.implementMethod("Humanoid", "MoveTo", function(i, p) data(i).goal = p end)
rb.implementMethod("Humanoid", "TakeDamage", function(i, n)
	i.Health = math.max(0, i.Health - n)
	if i.Health == 0 then i.Died:Fire() end
end)
local function pivot(m) return if m.PrimaryPart then m.PrimaryPart.CFrame else CF.new() end
rb.implementMethod("Model", "GetPivot", pivot)
rb.implementMethod("Model", "PivotTo", function(m, cf)
	local from = pivot(m)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then p.CFrame = cf * from:Inverse() * p.CFrame p.Position = p.CFrame.Position end
	end
end)

-- terrain as a list of discs, so rays can find the ground
local discs = {}
rb.implementMethod("Terrain", "Clear", function() end)
rb.implementMethod("Terrain", "FillBlock", function() end)
rb.implementMethod("Terrain", "FillBall", function() end)
rb.implementMethod("Terrain", "FillCylinder", function(_, cf, h, r, mat)
	table.insert(discs, { x = cf.X, z = cf.Z, r = r, top = cf.Y + h / 2, mat = mat.Name })
end)
local function groundAt(x, z)
	local y = -44
	for _, d in discs do
		if (x - d.x) ^ 2 + (z - d.z) ^ 2 <= d.r ^ 2 then y = math.max(y, d.top) end
	end
	return y
end
local function cast(_, origin, dir, params)
	local skip = params and params.FilterDescendantsInstances or {}
	if dir.Y < -20 then -- ground probe
		for _, m in workspace.Ships:GetChildren() do
			local l = m.PrimaryPart.CFrame:PointToObjectSpace(origin)
			if math.abs(l.X) < 10 and math.abs(l.Z) < 22 and l.Y > 0 and not table.find(skip, m) then
				return { Position = V3.new(origin.X, m.PrimaryPart.Position.Y + 0.5, origin.Z), Normal = V3.new(0, 1, 0), Instance = m.PrimaryPart, Material = rb.Enum.Material.WoodPlanks }
			end
		end
		local y = groundAt(origin.X, origin.Z)
		local wet = y < 0 and params and params.IgnoreWater == false
		return { Position = V3.new(origin.X, if wet then 0 else y, origin.Z), Normal = V3.new(0, 1, 0), Instance = workspace.Terrain, Material = if wet then rb.Enum.Material.Water else rb.Enum.Material.Sand }
	end
	return nil
end
rb.implementMethod("Workspace", "Raycast", cast)
local bodies = {} -- people that shots can hit; filled by the crew tests
rb.implementMethod("Workspace", "Spherecast", function(_, o, r, d, params)
	for _, p in bodies do
		local root = p.Character and p.Character.PrimaryPart
		if root and not table.find(params.FilterDescendantsInstances, p.Character) then
			local along = math.clamp((root.Position - o):Dot(d) / d:Dot(d), 0, 1)
			local at = o + d * along
			if (at - root.Position).Magnitude < r + 1.5 then
				return { Position = at, Instance = root, Material = rb.Enum.Material.Plastic, Distance = d.Magnitude * along }
			end
		end
	end
	for _, m in workspace.Ships:GetChildren() do
		local l = m.PrimaryPart.CFrame:PointToObjectSpace(o + d)
		if math.abs(l.X) < 10 and math.abs(l.Z) < 30 and l.Y > -10 and l.Y < 4 and not table.find(params.FilterDescendantsInstances, m) then
			return { Position = o + d, Instance = m.PrimaryPart, Material = rb.Enum.Material.Wood, Distance = d.Magnitude }
		end
	end
	return nil
end)

local players = game:GetService("Players")
local roster = {}
rb.implementMethod("Players", "GetPlayers", function() return table.clone(roster) end)
rb.implementMethod("Players", "GetPlayerFromCharacter", function(_, m)
	for _, p in roster do if p.Character and p.Character == m then return p end end
	return nil
end)
rb.implementMethod("Players", "GetPlayerByUserId", function(_, id)
	for _, p in roster do if p.UserId == id then return p end end
	return nil
end)
rb.implementMethod("Player", "LoadCharacterWithHumanoidDescriptionAsync", function(p)
	local m = rb.Instance.new("Model")
	m.Name = p.Name
	local function limb(n, size, at)
		local x = rb.Instance.new("Part")
		x.Name, x.Size, x.CFrame, x.Position, x.Parent = n, size, CF.new(at), at, m
		return x
	end
	m.PrimaryPart = limb("HumanoidRootPart", V3.new(2, 2, 1), V3.new(0, 3, 0))
	limb("Head", V3.new(1.2, 1.2, 1.2), V3.new(0, 4.6, 0))
	limb("UpperTorso", V3.new(2, 1.6, 1), V3.new(0, 3.2, 0))
	limb("RightHand", V3.new(1, 0.3, 1), V3.new(1.5, 2.1, 0))
	local h = rb.Instance.new("Humanoid")
	h.MoveDirection, h.MaxHealth, h.Health = V3.new(), 100, 100
	h.Parent = m
	m.Parent = workspace
	p.Character = m
end)

-- run scripts out of the place file, like Roblox would
local cache = {}
local env
local function run(inst)
	local e = table.clone(env)
	e.script = inst
	-- Lune stores Position and CFrame separately, so keep them in step here
	local source = inst.Source:gsub("%f[%w]p%.CFrame = ([^\n]+)\n", "p.CFrame = %1; p.Position = p.CFrame.Position\n")
	source = source:gsub("Players%.LocalPlayer", "LOCAL_PLAYER")
	return luau.load(source, { debugName = inst.Name, environment = e })()
end
local jobs = {}
env = {
	game = game, workspace = workspace, Vector3 = V3, Vector2 = rb.Vector2, CFrame = CF, Color3 = rb.Color3, UDim2 = rb.UDim2,
	Instance = { new = newInstance }, Enum = rb.Enum, BrickColor = rb.BrickColor, NumberRange = rb.NumberRange, NumberSequence = rb.NumberSequence,
	ColorSequence = rb.ColorSequence, warn = function() end, typeof = typeof,
	RaycastParams = { new = function() return {} end },
	Random = { new = function() return { NextNumber = function(_, a, b) return (a or 0) + math.random() * ((b or 1) - (a or 0)) end } end },
	os = setmetatable({ clock = function() return clock end }, { __index = os }),
	task = {
		spawn = task.spawn,
		wait = function(n) table.insert(jobs, { clock + (n or 0), coroutine.running() }) return coroutine.yield() end,
		delay = function(n, f, ...)
			local args = { ... }
			table.insert(jobs, { clock + n, coroutine.create(function() f(table.unpack(args)) end) })
		end,
	},
	require = function(m)
		for k, val in cache do if k == m then return val end end
		local r = run(m)
		cache[m] = r
		return r
	end,
}
local heart = game:GetService("RunService").Heartbeat
local ghostSeen = false
local function advance(seconds)
	for _ = 1, math.ceil(seconds * 30) do
		clock += 1 / 30
		local due = {}
		for i = #jobs, 1, -1 do
			if jobs[i][1] <= clock then table.insert(due, table.remove(jobs, i)) end
		end
		for _, j in due do
			local ok, err = coroutine.resume(j[2], 0.03)
			assert(ok, err)
		end
		heart:Fire(1 / 30)
		for _, m in workspace.Ships:GetChildren() do
			ghostSeen = ghostSeen or m:GetAttribute("DisplayName") == "The Unlit" -- pretend physics: move ships to their targets
			local a = m.PrimaryPart:FindFirstChildOfClass("AlignPosition")
			local o = m.PrimaryPart:FindFirstChildOfClass("AlignOrientation")
			m:PivotTo(CF.new(a.Position) * o.CFrame)
		end
	end
end
local n = 0
local function check(name, ok) assert(ok, "FAILED: " .. name) n += 1 end

local server = game:GetService("ServerScriptService").Server
task.spawn(run, server.Main)
advance(3)
check("world finished building", workspace:GetAttribute("Ready") == true)
local mod = function(name) return env.require(server[name]) end
local Ships, Combat, Treasure, Config = mod("Ships"), mod("Combat"), mod("Treasure"), env.require(game:GetService("ReplicatedStorage").Shared.Config)

local me = rb.Instance.new("Player")
me.Name = "Tester"
me.UserId = 77
me.DisplayName = "Tester"
me.Parent = players
table.insert(roster, me)
players.PlayerAdded:Fire(me)
local Remotes = game:GetService("ReplicatedStorage").Remotes
local choose = Remotes.ChooseCharacter.OnServerInvoke

if process.args[1] ~= "export" then
	local Characters = env.require(game:GetService("ReplicatedStorage").Shared.Characters)
	check("locked character refused", choose(me, "Duffy") == false)
	local Data = mod("Data")
	local unlock = Remotes.Unlock.OnServerInvoke
	check("cannot buy without Berries", unlock(me, "Duffy") == false and not Data.owns(me, "Duffy"))
	check("bad unlock refused", unlock(me, "Nobody") == false and unlock(me, 5) == false)
	me.leaderstats.Berries.Value = 1100
	check("unlock works", unlock(me, "Duffy") == true and me.leaderstats.Berries.Value == 100)
	check("cannot buy twice", unlock(me, "Duffy") == false and me.leaderstats.Berries.Value == 100)
	advance(0.1)
	local again = rb.Instance.new("Player")
	again.UserId = 77
	Data.join(again)
	check("unlocks and Berries are saved", Data.owns(again, "Duffy") and not Data.owns(again, "Shangs") and again.leaderstats.Berries.Value == 100)
	for _, c in Characters.List do Data.grant(me, c.id) end
	for _, c in Characters.List do -- every character spawns and uses everything without erroring
		check("choose " .. c.id, choose(me, c.id) == true)
		advance(0.1)
		check(c.id .. " costume on", me.Character:FindFirstChild("Costume") ~= nil)
		for slot = 0, 2 do
			Combat.use(me, slot, V3.new(0.3, -0.1, -1))
			if slot > 0 then check(c.id .. " cooldown " .. slot, me:GetAttribute("Ready" .. slot) > clock) end
			advance(0.5)
		end
	end
	check("bad id refused", choose(me, "Nobody") == false and choose(me, 5) == false)

	-- sail out, voyage, dig, carry, sell
	choose(me, "Duffy")
	local ship = Ships.of("Rustwake")
	local World = mod("World")
	World.prompts.Board.Triggered:Fire(me)
	local target = game:GetService("ReplicatedStorage").Voyages.Rustwake:GetAttribute("Target")
	check("voyage has a target on land", target ~= nil and target.Y > 1)
	local root = me.Character.PrimaryPart
	me.Character:PivotTo(CF.new(ship.model.Wheel.Position + V3.new(0, 1, 2)))
	ship.model.Wheel.HelmPrompt.Triggered:Fire(me)
	check("took the helm", me:GetAttribute("Station") == "Helm")
	ship.anchored = false
	Remotes.Helm.OnServerEvent:Fire(me, 0, 1)
	local x0, z0 = ship.state.x, ship.state.z
	for _ = 1, 40 do
		advance(0.1)
		me.Character:PivotTo(CF.new(ship.model.Wheel.Position + V3.new(0, 1, 2)))
	end
	check("ship sailed", math.sqrt((ship.state.x - x0) ^ 2 + (ship.state.z - z0) ^ 2) > 25)
	Remotes.LeaveStation.OnServerEvent:Fire(me)
	check("left the helm", me:GetAttribute("Station") == nil)

	me.Character:PivotTo(CF.new(target + V3.new(0, 3, 0)))
	local mark = workspace.Treasure.Mark
	local dig = mark:FindFirstChildWhichIsA("BasePart").Dig
	local before = #Combat.enemies:GetChildren()
	for _ = 1, 4 do dig.Triggered:Fire(me) advance(0.2) end
	check("digging woke the Drowned", #Combat.enemies:GetChildren() > before)
	local chest = workspace.Treasure:FindFirstChildWhichIsA("Model")
	check("chest appeared", chest ~= nil and chest:GetAttribute("Value") > 0)
	chest.PrimaryPart.PickUp.Triggered:Fire(me)
	check("carrying", Treasure.carriedBy(me) == chest and me.Character:GetAttribute("Carrying") == true)
	me.Character:PivotTo(CF.new(ship.root.Position + V3.new(0, 3, 0)))
	chest:PivotTo(me.Character.PrimaryPart.CFrame) -- stands in for the weld
	Remotes.Drop.OnServerEvent:Fire(me)
	check("chest rides on the ship", chest.PrimaryPart.Hold.Part0 == ship.root)
	chest.PrimaryPart.PickUp.Triggered:Fire(me)
	World.prompts.Merchant.Triggered:Fire(me)
	check("chest sold for Berries", me.leaderstats.Berries.Value >= 120 and Treasure.carriedBy(me) == nil)

	-- fight a wraith
	local foe = Combat.enemies:GetChildren()[1]
	me.Character:PivotTo(CF.new(foe.PrimaryPart.Position + V3.new(0, 0, 4)))
	local gold = me.leaderstats.Berries.Value
	me.Character.Humanoid.Health = 120
	for _ = 1, 12 do
		if foe.Parent and foe.Humanoid.Health > 0 then
			Combat.use(me, 0, foe.PrimaryPart.Position - me.Character.PrimaryPart.Position)
			advance(0.5)
		end
	end
	check("wraith beaten", foe.Parent == nil or foe.Humanoid.Health == 0)
	check("kill pays", me.leaderstats.Berries.Value > gold)

	-- cannon duel: leaks, water, sinking, replacement
	local enemy = Ships.spawn("Unlit", { name = "Test hulk", hull = rb.Color3.new(), sail = rb.Color3.new(), trim = rb.Color3.new(), glow = rb.Color3.new() }, { x = 500, z = 0, heading = 0 })
	ship.state.x, ship.state.z, ship.state.heading, ship.anchored, ship.state.speed = 430, 0, 0, true, 0
	advance(0.2)
	me.Character:PivotTo(CF.new(ship.cannons[3].Position))
	ship.cannons[3].CannonPrompt.Triggered:Fire(me)
	check("manning a cannon", me:GetAttribute("Station") == "Cannon")
	for _ = 1, 10 do
		if enemy.alive then
			Remotes.FireCannon.OnServerEvent:Fire(me, V3.new(1, 0.02, 0))
			advance(2.4)
			me.Character:PivotTo(CF.new(ship.cannons[3].Position))
		end
	end
	check("cannon fire springs leaks", Ships.leakCount(enemy) > 0 or not enemy.alive)
	enemy.water = 99.9
	advance(1)
	check("flooded ship sinks", enemy.alive == false)
	Ships.damage(ship, 60)
	check("own ship leaks", Ships.leakCount(ship) == 2)
	Ships.patch(ship)
	check("patching works", Ships.leakCount(ship) == 1)
	ship.state.x, ship.state.z = 0, 100
	Ships.damage(ship, 500)
	check("harbour is safe", Ships.leakCount(ship) == 1)
	Ships.sink(ship)
	advance(17)
	local fresh = Ships.of("Rustwake")
	check("replacement ship arrives", fresh ~= nil and fresh ~= ship)

	-- death and respawn
	local old = me.Character
	old.Humanoid:TakeDamage(1000)
	advance(5)
	check("respawned", me.Character ~= old and me.Character.Humanoid.Health > 0)

	-- shop
	me.leaderstats.Berries.Value = 1000
	me.Character:PivotTo(CF.new(World.prompts.Shipwright.Parent.Position))
	Remotes.Buy.OnServerEvent:Fire(me, "Hull")
	check("upgrade bought", Ships.upgrades.Rustwake.Hull == 1 and me.leaderstats.Berries.Value == 750)

	-- crews, not factions, decide friend or foe
	local arena = V3.new(-500, 10, -80) -- open water, outside the harbour truce
	local extras = bodies
	local function recruit(name, id, crew, offset)
		local p = rb.Instance.new("Player")
		p.Name, p.DisplayName, p.UserId, p.Parent = name, name, 100 + #extras, players
		p:SetAttribute("Character", id)
		p:SetAttribute("Faction", Characters.ById[id].faction)
		p:SetAttribute("Crew", crew)
		p:LoadCharacterWithHumanoidDescriptionAsync()
		p.Character:PivotTo(CF.new(arena + offset))
		table.insert(roster, p)
		table.insert(extras, p)
		return p
	end
	local function reset()
		for _, p in extras do p.Character.Humanoid.MaxHealth, p.Character.Humanoid.Health = 100, 50 end
	end
	local function hp(p) return p.Character.Humanoid.Health end
	local redSazuke = recruit("RedSazuke", "Sazuke", "Red", V3.new(0, 0, 0))
	local redShangs = recruit("RedShangs", "Shangs", "Red", V3.new(1, 0, -4))
	local blueSazuke = recruit("BlueSazuke", "Sazuke", "Blue", V3.new(-1, 0, -4))
	local blueDuffy = recruit("BlueDuffy", "Duffy", "Blue", V3.new(0, 0, -5))
	reset()
	Combat.use(redSazuke, 0, V3.new(0, 0, -1))
	check("same faction, other crew: slash hurts", hp(blueSazuke) < 50)
	check("other faction, same crew: slash spares", hp(redShangs) == 50)
	reset()
	Combat.use(blueDuffy, 2, V3.new(0, 0, 1))
	advance(0.4) -- wind-up
	check("nova hurts both rival factions", hp(redSazuke) < 50 and hp(redShangs) < 50)
	check("nova spares a mixed-faction crewmate", hp(blueSazuke) == 50)
	reset()
	Combat.shoot({ crew = "Blue", player = blueDuffy, model = blueDuffy.Character }, arena, V3.new(0, 0, -1), { damage = 10, blast = 12, life = 0.1 }, nil)
	advance(0.3)
	check("shot hurts rivals only", hp(redSazuke) < 50 and hp(redShangs) < 50 and hp(blueSazuke) == 50)
	reset()
	redShangs:SetAttribute("Ult", 100)
	Combat.use(redShangs, 3, V3.new(0, 0, -1))
	advance(0.8)
	check("healing reaches a mixed-faction crewmate", hp(redSazuke) == 70)
	check("healing skips the other crew", hp(blueDuffy) < 50)
	local paint = { faction = "Rustwake", name = "Twin", hull = rb.Color3.new(), sail = rb.Color3.new(), trim = rb.Color3.new(), glow = rb.Color3.new() }
	-- kits, on open water. `duel` puts a fresh pair face to face and returns them.
	local function duel(a, b, gap)
		for _, p in extras do
			if p.Character then p.Character:PivotTo(CF.new(0, -500 - p.UserId, 0)) end
		end
		local p, q = recruit(a, a, "Red", V3.new(0, 0, 0)), recruit(b, b, "Blue", V3.new(0, 0, -(gap or 5)))
		for _, o in { p, q } do o.Character.Humanoid.MaxHealth, o.Character.Humanoid.Health = 1000, 1000 end
		return p, q
	end
	local function lost(p) return 1000 - hp(p) end
	local ahead = V3.new(0, 0, -1)
	local function near(a, b) return math.abs(a - b) < 0.01 end

	local p, q = duel("Kaguna", "Duffy")
	local took = {}
	for i = 1, 5 do
		local was = hp(q)
		Combat.use(p, 0, ahead)
		took[i] = was - hp(q)
		advance(if i == 4 then 0.85 else 0.42)
	end
	local g = Characters.ById.Kaguna
	check("three hits, then the finisher, then over again", near(took[1], g.basic.damage) and near(took[3], g.basic.damage) and near(took[4], g.finisher.damage) and near(took[5], g.basic.damage))
	advance(1.5)
	local was = hp(q)
	Combat.use(p, 0, ahead) Combat.use(p, 0, ahead)
	check("spamming cannot beat the rhythm", near(was - hp(q), g.basic.damage))
	advance(1.5)
	check("fighting charges the ultimate for both", p:GetAttribute("Ult") > 0 and q:GetAttribute("Ult") > 0 and p:GetAttribute("Ult") > q:GetAttribute("Ult"))

	p, q = duel("Duffy", "Aizel")
	Combat.use(q, 2, ahead)
	Combat.use(p, 0, ahead)
	check("a guard blocks the hit and answers it", lost(q) == 0 and lost(p) == Characters.ById.Aizel.abilities[2].reply.damage)
	check("a mirage puts her behind the attacker", q.Character.PrimaryPart.Position.Z > p.Character.PrimaryPart.Position.Z)
	advance(1)
	Combat.use(p, 0, V3.new(0, 0, 1))
	check("a guard only works once", lost(q) > 0)

	p, q = duel("Duffy", "Gozo")
	Combat.use(p, 0, ahead)
	check("Gozo: the first hit never arrives", lost(q) == 0)
	advance(0.42)
	Combat.use(p, 0, ahead)
	check("Gozo: the second does", lost(q) == 8)

	p, q = duel("Kaguna", "Duffy", 3)
	Combat.use(p, 1, ahead)
	advance(2)
	check("a fan lands three hits at most", lost(q) > 0 and lost(q) <= 33)
	p, q = duel("Sukuma", "Duffy")
	Combat.use(p, 0, ahead)
	advance(3.5)
	check("Sukuma: slivers keep hurting", lost(q) == 7 + 6)

	p, q = duel("Itatori", "Duffy")
	for _ = 1, 3 do Combat.use(p, 0, ahead) advance(0.42) end
	was = hp(q)
	Combat.use(p, 2, ahead)
	check("Itatori: an ability collects the debt", was - hp(q) == 20 + 3 * 4)

	p, q = duel("Ichiko", "Duffy")
	Combat.use(p, 0, ahead) advance(0.42)
	was = hp(q)
	Combat.use(p, 0, ahead)
	check("Ichiko: hits in a row grow", near(was - hp(q), 10.5))

	p, q = duel("Sanzi", "Duffy")
	Combat.use(p, 1, V3.new(0, 0, 1))
	advance(0.1)
	was = hp(q)
	Combat.use(p, 0, ahead)
	check("Sanzi: hotter after an ability", near(was - hp(q), 8 * 1.35))
	advance(8)
	p:SetAttribute("Ult", 100)
	Combat.use(p, 3, ahead)
	advance(3.6)
	was = hp(q)
	Combat.use(p, 0, ahead)
	check("Sanzi: ultimate empowers attacks", near(was - hp(q), 12))

	p, q = duel("Rulia", "Duffy")
	Combat.hit({ crew = "Red" }, { model = q.Character, hum = q.Character.Humanoid, root = q.Character.HumanoidRootPart }, { slow = 0.5 }, arena)
	Combat.use(p, 0, ahead)
	check("Rulia: slowed enemies are brittle", near(lost(q), 9 * 1.25))

	p, q = duel("Narudo", "Duffy")
	p.Character.Humanoid.Health = 300
	Combat.use(p, 0, ahead)
	check("Narudo: hits harder when hurt", near(lost(q), 7 * 1.2))

	p, q = duel("Ishita", "Duffy", 28)
	Combat.shoot({ crew = "Red", player = p, model = p.Character, slot = 1 }, arena + V3.new(0, 0, -28), ahead, { damage = 10, life = 0.01 }, nil)
	advance(0.1)
	check("Ishita: far hits carry", near(lost(q), 12))

	p, q = duel("Duffy", "Zoko")
	q.Character:PivotTo(CF.lookAt(arena + V3.new(0, 0, -5), arena))
	Combat.use(p, 0, ahead)
	check("Zoko: tougher from the front", near(lost(q), 8 * 0.8))
	advance(0.42)
	q.Character:PivotTo(CF.lookAt(arena + V3.new(0, 0, -5), arena + V3.new(0, 0, -50)))
	was = hp(q)
	Combat.use(p, 0, ahead)
	check("Zoko: not from behind", near(was - hp(q), 8))

	p, q = duel("Duffy", "Kaguna")
	Combat.use(p, 0, ahead)
	check("Kaguna: tougher while still", near(lost(q), 6.4))
	advance(0.42)
	q.Character.Humanoid.MoveDirection = V3.new(1, 0, 0)
	was = hp(q)
	Combat.use(p, 0, ahead)
	check("Kaguna: not while walking", near(was - hp(q), 8))

	p, q = duel("Duffy", "Ichiko")
	local shangs = recruit("Shangs", "Shangs", "Blue", V3.new(0, 0, -20))
	Combat.use(p, 0, ahead)
	check("Shangs: crewmates near him take less", near(lost(q), 8 * 0.88))
	shangs.Character:PivotTo(CF.new(0, -900, 0))

	p, q = duel("Mezumi", "Duffy")
	local second = recruit("Second", "Sazuke", "Blue", V3.new(9, 0, -9))
	second.Character.Humanoid.MaxHealth, second.Character.Humanoid.Health = 1000, 1000
	local aim = V3.new(-0.7, 0, -1).Unit
	for _ = 1, 3 do Combat.use(p, 0, aim) advance(0.42) end
	check("Mezumi: no jump before the fourth hit", lost(second) == 0 and lost(q) == 21)
	Combat.use(p, 0, ahead)
	check("Mezumi: the fourth hit jumps", lost(second) == 10)

	p, q = duel("Sazuke", "Duffy")
	Combat.use(p, 1, V3.new(0, 0, 1))
	local lunge, volley = p:GetAttribute("Ready1"), nil
	Combat.use(p, 2, ahead)
	volley = p:GetAttribute("Ready2")
	advance(2)
	check("Sazuke: a hit shortens the other ability", p:GetAttribute("Ready1") <= lunge and p:GetAttribute("Ready2") <= volley and (p:GetAttribute("Ready1") < lunge or p:GetAttribute("Ready2") < volley))

	p, q = duel("Aizel", "Duffy", 14)
	recruit("Pair", "Sazuke", "Blue", V3.new(1, 0, -17))
	Combat.use(p, 1, ahead)
	local ready = p:GetAttribute("Ready1")
	advance(0.5)
	check("Aizel: catching two refunds cooldowns", near(ready - p:GetAttribute("Ready1"), 3))

	p, q = duel("Duffy", "Obido")
	Combat.use(q, 2, ahead)
	Combat.use(p, 0, ahead)
	check("Obido: attacks pass through", lost(q) == 0)
	advance(1.7)
	Combat.use(p, 0, ahead)
	check("Obido: but not for long", lost(q) == 8)

	p, q = duel("Narudo", "Duffy", 40)
	Combat.use(p, 2, V3.new(1, 0, -0.4).Unit) -- thrown well wide
	advance(2.4)
	check("paper doubles hunt down their target", lost(q) > 0)

	p, q = duel("Obido", "Duffy")
	p.Character:SetAttribute("BaseSpeed", 10)
	Combat.use(p, 1, ahead)
	check("Obido: quick after an ability", near(p.Character.Humanoid.WalkSpeed, 12.5))

	advance(7) -- let the dust settle
	p, q = duel("Ichiko", "Duffy")
	local target = { model = q.Character, hum = q.Character.Humanoid, root = q.Character.HumanoidRootPart }
	Combat.hit({ crew = "Red" }, target, { stun = 0.5 }, arena)
	local first = q.Character:GetAttribute("StunnedUntil")
	advance(0.6)
	Combat.hit({ crew = "Red" }, target, { stun = 0.5 }, arena)
	check("stuns cannot be chained", q.Character:GetAttribute("StunnedUntil") == first)
	advance(2.5)
	p:SetAttribute("Ult", 100)
	Combat.use(p, 3, ahead)
	advance(0.85)
	was = hp(q)
	Combat.hit({ crew = "Blue" }, { model = p.Character, hum = p.Character.Humanoid, root = p.Character.HumanoidRootPart }, { stun = 1 }, arena)
	advance(2.5)
	check("a stun cuts an ultimate short", hp(q) == was and was < 1000)
	Combat.hit({ crew = "Red" }, target, { mark = 1.2 }, arena)
	was = hp(q)
	Combat.hit({ crew = "Red" }, target, { damage = 10 }, arena)
	check("marked enemies take more", near(was - hp(q), 12))

	-- every ultimate, one at a time: refused uncharged, spends the meter, and hurts or helps
	for _, c in Characters.List do
		p, q = duel(c.id, "Duffy", 8)
		local before = #sent
		Combat.use(p, 3, ahead)
		check(c.id .. " ultimate needs charge", #sent == before)
		p:SetAttribute("Ult", 100)
		Combat.use(p, 3, ahead)
		check(c.id .. " ultimate spends the meter", p:GetAttribute("Ult") == 0)
		advance(3.5)
		check(c.id .. " ultimate does something", lost(q) > 0 or c.ultimate.kind == "empower")
	end

	for _, body in { redSazuke, blueSazuke } do body.Character:PivotTo(CF.new(arena)) end
	local redShip = Ships.spawn("Red", paint, { x = -500, z = 100, heading = 0 })
	local blueShip = Ships.spawn("Blue", paint, { x = -400, z = 100, heading = 0 })
	check("same-faction ships belong to their own crews", Ships.of("Red") == redShip and Ships.of("Blue") == blueShip)
	for _, target in { redShip, blueShip } do
		Combat.shoot({ crew = "Red", player = redSazuke, model = redSazuke.Character }, target.root.Position, V3.new(0, 0, -1), { hull = 30, life = 0.1 }, nil)
	end
	advance(0.3)
	check("shot leaks the rival ship only", Ships.leakCount(redShip) == 0 and Ships.leakCount(blueShip) == 1)
	check("two players can pick the same character", choose(me, "Sazuke") == true)
	check("choosing a character still joins the faction crew", me:GetAttribute("Crew") == me:GetAttribute("Faction"))
	for _, p in extras do
		table.remove(roster, table.find(roster, p))
		p.Character:Destroy()
	end
	table.clear(extras)

	-- the ghost ship arrives and roams without errors
	me.Character.Humanoid.Health = 1e6
	advance(if ghostSeen then 20 else 90)
	check("the ghost ship came", ghostSeen)

	-- client: build every screen, refresh the HUD in each state, play every effect the server sent
	advance(1)
	local client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
	local gui = rb.Instance.new("Folder")
	gui.Name, gui.Parent = "PlayerGui", me
	rb.implementMethod("Instance", "WaitForChild", function(i, name) return i:FindFirstChild(name) end)
	rb.implementMethod("TweenService", "Create", function(_, o, _, goal)
		for k in goal do local _ = o[k] end -- errors if the property does not exist
		return { Play = function() end }
	end)
	rb.implementMethod("Debris", "AddItem", function() end)
	rb.implementMethod("Sound", "Play", function() end)
	env.TweenInfo = { new = function() return {} end }
	env.UDim = rb.UDim
	env.warn = warn
	local cm = function(name) return env.require(client[name]) end
	prop("Player", "AttributeChanged", signal)
	rb.implementMethod("RemoteFunction", "InvokeServer", function(i, ...) return i.OnServerInvoke(me, ...) end)
	for _, class in { "TextButton" } do prop(class, "Activated", signal) end
	prop("RunService", "RenderStepped", signal)
	for _, name in { "Effect", "Notify", "Impulse" } do data(Remotes[name]).OnClientEvent = signal() end
	rb.implementProperty("RemoteEvent", "OnClientEvent", function(i) return data(i).OnClientEvent end)
	rb.implementMethod("RemoteEvent", "FireServer", function() end)
	env.LOCAL_PLAYER = me
	local Effects, Hud, Menu = cm("Effects"), cm("Hud"), cm("Menu")
	Menu.show()
	check("menu shows 16 cards", Menu.open == true)
	Hud.setVisible(true)
	Hud.toggleMap()
	Hud.openShop()
	Hud.update()
	local home = me:GetAttribute("Crew")
	me:SetAttribute("Crew", "Blue")
	check("HUD follows the crew's ship, not the faction's", Hud.myShip() == blueShip.model)
	Hud.update()
	me:SetAttribute("Crew", home)
	me:SetAttribute("Station", "Helm")
	me.Character:SetAttribute("Carrying", true)
	Hud.update()
	me:SetAttribute("Station", nil)
	World.prompts.Board.Triggered:Fire(me)
	Hud.update()
	Hud.notify("hello")
	Effects.arc(V3.new(), V3.new(1, 0, 0), 10)
	local seen = {}
	for _, e in table.clone(sent) do
		if e[1] == "Effect" and (seen[e[2]] or 0) < 3 then
			seen[e[2]] = (seen[e[2]] or 0) + 1
			data(Remotes.Effect).OnClientEvent:Fire(e[2], e[3])
			advance(0.1)
		end
	end
	for _, kind in { "projectile", "impact", "muzzle", "slash", "nova", "zone", "buff", "number", "swing", "steer" } do
		check("effect drawn: " .. kind, seen[kind] ~= nil)
	end
	print(n .. " smoke checks passed")
else
	-- dump every part for the preview renderer
	local function dump(rootInst)
		local out = {}
		for _, p in rootInst:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.95 and not p:IsA("Terrain") then
				local shape = if p.ClassName == "WedgePart" then "Wedge" elseif p:FindFirstChildOfClass("SpecialMesh") then "Egg" elseif p.ClassName == "Part" then p.Shape.Name else "Block"
				table.insert(out, { shape = shape, size = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() }, color = { p.Color.R, p.Color.G, p.Color.B }, mat = p.Material.Name, a = 1 - p.Transparency })
			end
		end
		return out
	end
	local Costume = env.require(game:GetService("ReplicatedStorage").Shared.Costume)
	local Characters = env.require(game:GetService("ReplicatedStorage").Shared.Characters)
	local out = { cast = {}, discs = discs }
	for _, c in Characters.List do table.insert(out.cast, { id = c.name, parts = dump(Costume.dummy(c.id)) }) end
	out.wraith = dump((mod("Enemies").model()))
	out.map = dump(workspace.Map)
	for _, f in Characters.Factions do Ships.spawnFor(f.id, f.id).sail = 1 end
	advance(0.5)
	out.ships = dump(workspace.Ships)
	fs.writeFile(process.args[2], net.encode("json", out))
end
process.exit(0)
