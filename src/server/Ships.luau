-- Ship building, sailing, leaks, cannons and sinking. All of it runs on the server.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local ShipMath = require(RS.Shared.ShipMath)
local Characters = require(RS.Shared.Characters)
local Util = require(script.Parent.Util)
local World = require(script.Parent.World)
local cfg = Config.Ship

local Ships = {
	list = {} :: { any },
	upgrades = {}, -- [crew id] = { Hull = n, Sails = n, Cannons = n }
	onCannon = nil :: any, -- set by Main: (ship, origin, direction, player?)
	onSunk = nil :: any, -- set by Main: (ship)
}
local folder = Instance.new("Folder")
folder.Name = "Ships"
folder.Parent = workspace
Ships.folder = folder

local rgb = Color3.fromRGB
local v = Vector3.new
local counter = 0

local CANNONS = {
	{ side = -1, z = -16 }, { side = -1, z = -9 }, { side = 1, z = -16 }, { side = 1, z = -9 },
}
local LEAK_SPOTS = { v(-6, 0.55, -18), v(6, 0.55, -18), v(-6, 0.55, -5), v(4, 0.55, 1), v(-6, 0.55, 8), v(0, 0.55, 9) }

function Ships.build(look)
	local model = Instance.new("Model")
	local root = Util.part(model, v(20, 1, 44), CFrame.new(), look.deck or rgb(182, 136, 90))
	root.Name = "Deck"
	model.PrimaryPart = root
	local dark = look.hull:Lerp(rgb(0, 0, 0), 0.35)
	local function add(size, cf, color, mat, shape)
		return Util.part(model, size, cf, color, mat, shape)
	end
	-- hull
	add(v(19, 10, 44), CFrame.new(0, -5.5, 0), look.hull)
	add(v(20.4, 1.2, 44), CFrame.new(0, -1.6, 0), look.trim, Enum.Material.Wood)
	add(v(19.4, 1, 44), CFrame.new(0, -6, 0), dark, Enum.Material.Wood)
	for _, s in { -1, 1 } do
		local turn = CFrame.Angles(0, 0, math.rad(-90 * s))
		add(v(10, 9.5, 14), CFrame.new(4.75 * s, -5.5, -29) * turn, look.hull, nil, "Wedge")
		add(v(1, 10, 14), CFrame.new(5 * s, 0, -29) * turn, look.deck or rgb(182, 136, 90), nil, "Wedge")
		add(v(1.2, 10.2, 14.4), CFrame.new(5.1 * s, -1.6, -29.2) * turn, look.trim, Enum.Material.Wood, "Wedge")
		-- bow rail
		local bow = CFrame.lookAt(v(10 * s, 1.8, -22), v(0, 1.8, -36))
		add(v(0.6, 0.6, 17.4), bow * CFrame.new(0, 0, -8.6), dark, Enum.Material.Wood)
		-- side rails with a gap at the gangway (z -4..2)
		add(v(0.7, 2, 18), CFrame.new(9.6 * s, 1.5, -13), dark)
		add(v(0.7, 2, 10), CFrame.new(9.6 * s, 1.5, 7), dark)
		add(v(0.7, 2.4, 12), CFrame.new(9.6 * s, 6.2, 18), dark)
		-- ladder up from the water
		local truss = Instance.new("TrussPart")
		truss.Size = v(2, 12, 2)
		truss.CFrame = CFrame.new(11 * s, -5.5, -1)
		truss.Color = dark
		truss.Anchored = true
		truss.Parent = model
	end
	add(v(1, 1, 16), CFrame.new(0, 3, -40) * CFrame.Angles(math.rad(18), 0, 0), dark, Enum.Material.Wood)
	-- quarterdeck, ramp, stern
	add(v(20, 4.5, 12), CFrame.new(0, 2.75, 18), look.hull)
	add(v(20.2, 0.4, 12.2), CFrame.new(0, 4.9, 18), look.deck or rgb(182, 136, 90))
	add(v(5, 4.5, 8), CFrame.new(6, 2.75, 8), look.deck or rgb(182, 136, 90), nil, "Wedge")
	add(v(20, 2.4, 0.7), CFrame.new(0, 6.2, 23.7), dark)
	add(v(18, 9, 1), CFrame.new(0, -0.5, 24.2), dark)
	for _, x in { -5, 0, 5 } do
		add(v(3, 3, 0.4), CFrame.new(x, 0.6, 24.8), look.glow, Enum.Material.Neon)
	end
	-- mast and sails
	add(v(46, 1.8, 1.8), CFrame.new(0, 21, -6) * CFrame.Angles(0, 0, math.pi / 2), dark, Enum.Material.Wood, "Cylinder")
	add(v(28, 1.1, 1.1), CFrame.new(0, 38, -6), dark, Enum.Material.Wood)
	add(v(24, 1.1, 1.1), CFrame.new(0, 12.5, -6), dark, Enum.Material.Wood)
	local sails = {}
	for i = 1, 5 do
		local t = (i - 0.5) / 5
		local bulge = math.sin(t * math.pi) * 4
		local tilt = math.cos(t * math.pi) * 38
		local s = add(v(27 - math.abs(i - 1) * 0.7, 5.8, 0.35), CFrame.new(0, 37.5 - t * 25, -7 - bulge) * CFrame.Angles(math.rad(tilt), 0, 0), if i == 3 then look.trim else look.sail, Enum.Material.Fabric)
		s.Name = "Sail"
		s.CanCollide = false
		s.CanQuery = false
		sails[i] = s
	end
	local roll = add(v(25, 1.6, 1.6), CFrame.new(0, 37, -7), look.sail, Enum.Material.Fabric)
	roll.CanCollide = false
	add(v(7, 1, 7), CFrame.new(0, 40, -6), dark)
	add(v(0.2, 3.5, 6), CFrame.new(0, 45, -2.6), look.trim, Enum.Material.Fabric)
	-- lanterns
	for _, x in { -8, 8 } do
		add(v(0.5, 5, 0.5), CFrame.new(x, 9, 23.5), dark, Enum.Material.Wood)
		local l = add(v(1.6, 2, 1.6), CFrame.new(x, 12, 23.5), look.glow, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Range = look.glow, 26
		light.Parent = l
	end
	-- helm, barrel, capstan, cannons
	add(v(1, 3, 1), CFrame.new(0, 6.5, 15), dark, Enum.Material.Wood)
	local wheel = add(v(0.4, 3.6, 3.6), CFrame.new(0, 8, 15.6) * CFrame.Angles(0, math.pi / 2, 0), look.trim, Enum.Material.Wood, "Cylinder")
	wheel.Name = "Wheel"
	for i = 0, 3 do
		add(v(0.35, 5, 0.35), CFrame.new(0, 8, 15.6) * CFrame.Angles(0, 0, i * math.pi / 4), dark, Enum.Material.Wood)
	end
	local barrel = add(v(3, 2.4, 2.4), CFrame.new(-7.5, 2, 5) * CFrame.Angles(0, 0, math.pi / 2), rgb(96, 130, 150), Enum.Material.Wood, "Cylinder")
	barrel.Name = "Barrel"
	local capstan = add(v(2.4, 2.4, 2.4), CFrame.new(0, 1.7, -22) * CFrame.Angles(0, 0, math.pi / 2), rgb(120, 126, 134), Enum.Material.Metal, "Cylinder")
	capstan.Name = "Capstan"
	local cannons = {}
	for i, c in CANNONS do
		add(v(3, 1.4, 2.4), CFrame.new(7 * c.side, 1.2, c.z), dark, Enum.Material.Wood)
		local gun = add(v(6, 1.5, 1.5), CFrame.new(8.6 * c.side, 3.1, c.z) * CFrame.Angles(0, 0, math.rad(6 * c.side)), rgb(60, 60, 68), Enum.Material.Metal, "Cylinder")
		gun.Name = "Cannon" .. i
		cannons[i] = gun
	end
	return model, sails, cannons
end

local function setSailVisual(ship)
	local shown = math.floor(ship.sail * 5 + 0.5)
	if shown ~= ship.shown then
		ship.shown = shown
		for i, s in ship.sails do
			s.Transparency = if i <= shown then 0 else 1
		end
	end
end

-- look.faction only says whose colours the ship flies; crewId says who owns it.
function Ships.spawn(crewId: string, look, at)
	counter += 1
	local model, sails, cannons = Ships.build(look)
	model.Name = crewId .. counter
	local root = model.PrimaryPart :: BasePart
	model:PivotTo(CFrame.new(at.x, cfg.REST_Y, at.z) * CFrame.Angles(0, at.heading, 0))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Ship"
			if p ~= root then
				p.Massless = true
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = root, p
				w.Parent = p
			end
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local pos = Instance.new("AlignPosition")
	pos.Mode = Enum.PositionAlignmentMode.OneAttachment
	pos.Attachment0 = att
	pos.MaxForce = math.huge
	pos.MaxVelocity = math.huge
	pos.Responsiveness = 45
	pos.Position = root.Position
	pos.Parent = root
	local rot = Instance.new("AlignOrientation")
	rot.Mode = Enum.OrientationAlignmentMode.OneAttachment
	rot.Attachment0 = att
	rot.MaxTorque = math.huge
	rot.MaxAngularVelocity = math.huge
	rot.Responsiveness = 45
	rot.CFrame = root.CFrame.Rotation
	rot.Parent = root

	local ship = {
		model = model, root = root, sails = sails, cannons = cannons, pos = pos, rot = rot,
		crew = crewId, faction = look.faction, state = { x = at.x, z = at.z, heading = at.heading, speed = 0 },
		sail = 0, rudder = 0, throttle = 0, anchored = true, water = 0, leaks = {}, damageBank = 0,
		alive = true, helmsman = nil :: Player?, gunners = {}, reload = {}, bumped = 0, shown = -1, name = look.name,
	}
	setSailVisual(ship)
	model:SetAttribute("Crew", crewId)
	model:SetAttribute("Faction", look.faction)
	model:SetAttribute("DisplayName", look.name)
	model.Parent = folder
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	root:SetNetworkOwner(nil)
	table.insert(Ships.list, ship)

	-- crew stations
	local function near(player)
		return ship.alive and Util.living(player.Character) and not player:GetAttribute("Station")
	end
	Util.prompt(model:FindFirstChild("Wheel"), "HelmPrompt", "Take the helm", look.name, 0, function(player)
		if near(player) and not ship.helmsman then
			ship.helmsman = player
			Ships.setStation(player, "Helm", ship, 0)
		end
	end)
	Util.prompt(model:FindFirstChild("Capstan"), "AnchorPrompt", "Raise / drop anchor", "Capstan", 0.6, function(player)
		if near(player) then
			ship.anchored = not ship.anchored
		end
	end)
	Util.prompt(model:FindFirstChild("Barrel"), "BailPrompt", "Bail water", "Bucket", 0.8, function(player)
		if near(player) then
			ship.water = math.max(0, ship.water - cfg.BAIL_AMOUNT)
		end
	end)
	for i, gun in cannons do
		Util.prompt(gun, "CannonPrompt", "Man the cannon", "Cannon", 0, function(player)
			if near(player) and not ship.gunners[i] then
				ship.gunners[i] = player
				Ships.setStation(player, "Cannon", ship, i)
			end
		end)
	end
	return ship
end

function Ships.spawnFor(crewId: string, factionId: string)
	local f = Characters.FactionById[factionId]
	Ships.upgrades[crewId] = Ships.upgrades[crewId] or { Hull = 0, Sails = 0, Cannons = 0 }
	return Ships.spawn(crewId, { faction = f.id, name = f.name, hull = f.hull, sail = f.sail, trim = f.color, glow = rgb(255, 206, 120) }, World.berths[crewId])
end

function Ships.of(crewId)
	for _, s in Ships.list do
		if s.crew == crewId and s.alive then
			return s
		end
	end
	return nil
end

function Ships.fromPart(part: Instance?)
	local model = part and part:FindFirstAncestorOfClass("Model")
	if model and model.Parent == folder then
		for _, s in Ships.list do
			if s.model == model then
				return s
			end
		end
	end
	return nil
end

-- The ship whose deck this position is over, if any.
function Ships.at(p: Vector3)
	for _, s in Ships.list do
		if s.alive then
			local l = s.root.CFrame:PointToObjectSpace(p)
			if math.abs(l.X) < 12 and l.Z > -38 and l.Z < 26 and l.Y > -2 and l.Y < 50 then
				return s
			end
		end
	end
	return nil
end

-- stations ---------------------------------------------------------------------
function Ships.setStation(player, kind, ship, index)
	player:SetAttribute("StationShip", ship.model.Name)
	player:SetAttribute("StationIndex", index)
	player:SetAttribute("Station", kind)
end

function Ships.leaveStation(player)
	player:SetAttribute("Station", nil)
	for _, s in Ships.list do
		if s.helmsman == player then
			s.helmsman, s.rudder, s.throttle = nil, 0, 0
		end
		for i, g in s.gunners do
			if g == player then
				s.gunners[i] = nil
			end
		end
	end
end

function Ships.steer(player, steer, throttle)
	if typeof(steer) ~= "number" or typeof(throttle) ~= "number" or steer ~= steer or throttle ~= throttle then
		return
	end
	for _, s in Ships.list do
		if s.helmsman == player then
			s.rudder, s.throttle = math.clamp(steer, -1, 1), math.clamp(throttle, -1, 1)
		end
	end
end

function Ships.shoot(ship, index, dir, player)
	local now = os.clock()
	if not ship.alive or now < (ship.reload[index] or 0) then
		return
	end
	ship.reload[index] = now + cfg.CANNON_COOLDOWN
	local c = CANNONS[index]
	local aim = ShipMath.clampAim(ship.root.CFrame, c.side, dir)
	Ships.onCannon(ship, ship.cannons[index].Position + aim * 4.5, aim, player)
end

function Ships.fireCannon(player, rawDir)
	local dir = ShipMath.cleanDirection(rawDir)
	if not dir then
		return
	end
	for _, s in Ships.list do
		for i, g in s.gunners do
			if g == player then
				Ships.shoot(s, i, dir, player)
			end
		end
	end
end

-- damage -----------------------------------------------------------------------
function Ships.damage(ship, amount: number)
	if not ship.alive or amount <= 0 then
		return
	end
	if v(ship.state.x, 0, ship.state.z).Magnitude < Config.SAFE_RADIUS then
		return -- harbour truce
	end
	local up = Ships.upgrades[ship.crew]
	ship.damageBank += amount * (1 - 0.18 * (if up then up.Hull else 0))
	while ship.damageBank >= cfg.DAMAGE_PER_LEAK do
		ship.damageBank -= cfg.DAMAGE_PER_LEAK
		local free = {}
		for i in LEAK_SPOTS do
			if not ship.leaks[i] then
				table.insert(free, i)
			end
		end
		if #free == 0 then
			ship.water += 6
			continue
		end
		local i = free[math.random(#free)]
		local hole = Util.part(ship.model, v(3.2, 0.25, 3.2), ship.root.CFrame * CFrame.new(LEAK_SPOTS[i]) * CFrame.Angles(0, i, 0), rgb(26, 34, 44), Enum.Material.Slate)
		hole.CollisionGroup = "Ship"
		hole.CanCollide = false
		hole.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = ship.root, hole
		w.Parent = hole
		hole.Anchored = false
		local spray = Instance.new("ParticleEmitter")
		spray.Color = ColorSequence.new(rgb(170, 230, 245))
		spray.Rate, spray.Lifetime, spray.Speed = 40, NumberRange.new(0.5, 0.8), NumberRange.new(12, 18)
		spray.SpreadAngle, spray.Acceleration = Vector2.new(14, 14), v(0, -45, 0)
		spray.Size = NumberSequence.new(0.6, 0.1)
		spray.Parent = hole
		ship.leaks[i] = hole
		Util.prompt(hole, "PatchPrompt", "Patch leak", "Hull", 1.8, function()
			Ships.patch(ship, i)
		end)
	end
end

function Ships.patch(ship, index: number?)
	local i = index or next(ship.leaks)
	if i and ship.leaks[i] then
		ship.leaks[i]:Destroy()
		ship.leaks[i] = nil
	end
end

function Ships.leakCount(ship)
	local n = 0
	for _ in ship.leaks do
		n += 1
	end
	return n
end

function Ships.sink(ship)
	if not ship.alive then
		return
	end
	ship.alive = false
	ship.sinkStart = os.clock()
	for _, player in Players:GetPlayers() do
		if ship.helmsman == player or table.find({ ship.gunners[1], ship.gunners[2], ship.gunners[3], ship.gunners[4] }, player) then
			Ships.leaveStation(player)
		end
	end
	for _, d in ship.model:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			d.Enabled = false
		end
	end
	Ships.onSunk(ship)
	task.delay(8, function()
		table.remove(Ships.list, table.find(Ships.list, ship))
		ship.model:Destroy()
	end)
end

-- simulation -------------------------------------------------------------------
function Ships.step(dt: number)
	local t = os.clock()
	local wind = workspace:GetAttribute("Wind") or 0
	for _, s in Ships.list do
		local st = s.state
		if s.alive then
			local up = Ships.upgrades[s.crew]
			s.sail = math.clamp(s.sail + s.throttle * dt * 0.6, 0, 1)
			local top = cfg.MAX_SPEED * (1 + 0.1 * (if up then up.Sails else 0)) * ShipMath.windFactor(st.heading, wind) * (1 - s.water / 250)
			ShipMath.step(st, s.sail, s.rudder, s.anchored, s.topSpeed or top, cfg, dt)

			local circles = table.clone(World.circles)
			for _, o in Ships.list do
				if o ~= s and o.alive then
					table.insert(circles, { x = o.state.x, z = o.state.z, r = 12, ship = o })
				end
			end
			local x, z, hit = ShipMath.pushOut(st.x, st.z, cfg.RADIUS, circles)
			local lim = Config.WORLD_HALF - 60
			st.x, st.z = math.clamp(x, -lim, lim), math.clamp(z, -lim, lim)
			if hit and st.speed > 16 and t > s.bumped then
				s.bumped = t + 2
				Ships.damage(s, st.speed * 0.8)
				st.speed *= 0.25
			elseif hit then
				st.speed = math.min(st.speed, 6)
			end

			s.water = math.max(0, s.water + Ships.leakCount(s) * cfg.LEAK_RATE * dt)
			if s.water >= 100 then
				Ships.sink(s)
			end
			if s.helmsman then
				local _, hrp = Util.living(s.helmsman.Character)
				if not hrp or (hrp.Position - s.model.Wheel.Position).Magnitude > 14 then
					Ships.leaveStation(s.helmsman)
				end
			end
			for i, g in s.gunners do
				local _, hrp = Util.living(g.Character)
				if not hrp or (hrp.Position - s.cannons[i].Position).Magnitude > 14 then
					Ships.leaveStation(g)
				end
			end
		else
			st.speed *= 1 - dt
		end
		setSailVisual(s)
		local sunk = if s.alive then 0 else (t - s.sinkStart) * 5
		local y = cfg.REST_Y - s.water / 100 * 3 - sunk + math.sin(t * 0.9 + st.x * 0.01) * 0.45
		s.pos.Position = v(st.x, y, st.z)
		s.rot.CFrame = CFrame.Angles(0, st.heading, 0)
			* CFrame.Angles(math.sin(t * 0.7) * 0.015 + sunk * 0.012, 0, math.sin(t * 0.55) * 0.02 + s.rudder * st.speed * 0.0013)
	end
end

-- values the HUD reads (a few times a second is plenty)
function Ships.publish()
	for _, s in Ships.list do
		local m = s.model
		m:SetAttribute("Water", math.floor(math.min(100, s.water)))
		m:SetAttribute("Leaks", Ships.leakCount(s))
		m:SetAttribute("Sail", math.floor(s.sail * 100))
		m:SetAttribute("Anchored", s.anchored)
		m:SetAttribute("Speed", math.floor(s.state.speed))
	end
end

return Ships
