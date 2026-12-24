-- The Drowned: hooded lantern-wraiths that guard the islands.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Costume = require(RS.Shared.Costume)
local Util = require(script.Parent.Util)
local World = require(script.Parent.World)
local Combat = require(script.Parent.Combat)
local cfg = Config.Enemy

local Enemies = { onKilled = nil :: any } -- set by Main: (player)
local active = {}
local camps = {}
local v, rgb = Vector3.new, Color3.fromRGB

function Enemies.model()
	local m = Instance.new("Model")
	m.Name = "Drowned"
	local root = Util.part(m, v(2, 2, 1), CFrame.new(), rgb(255, 255, 255), Enum.Material.SmoothPlastic)
	root.Name = "HumanoidRootPart"
	root.Transparency = 1
	m.PrimaryPart = root
	local function add(shape, size, cf, color, mat, name)
		local p = Costume.makePart(shape, size, color, mat)
		p.Name = name or "Cloth"
		p.CFrame = cf
		p.CanCollide = false
		p.Massless = true
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, p
		w.Parent = p
		return p
	end
	local F, N = Enum.Material.Fabric, Enum.Material.Neon
	local robe, glow = rgb(40, 66, 74), rgb(110, 255, 214)
	add("Egg", v(1.8, 1.9, 1.8), CFrame.new(0, 1.7, 0.1), robe, F, "Head")
	add("Egg", v(1.2, 1.3, 0.6), CFrame.new(0, 1.6, -0.66), rgb(10, 18, 24))
	add("Egg", v(0.25, 0.35, 0.2), CFrame.new(-0.28, 1.65, -0.95), glow, N)
	add("Egg", v(0.25, 0.35, 0.2), CFrame.new(0.28, 1.65, -0.95), glow, N)
	add("Block", v(2, 1.7, 1.2), CFrame.new(0, 0.2, 0), robe, F)
	for i = -2, 2 do -- ragged hem
		add("Wedge", v(0.5, 2.4, 1), CFrame.new(i * 0.42, -1.7 - (i % 2) * 0.3, 0) * CFrame.Angles(math.pi, 0, 0), robe:Lerp(rgb(80, 120, 120), (i % 2) * 0.4), F)
	end
	for _, s in { -1, 1 } do
		add("Block", v(0.6, 0.6, 2), CFrame.new(1.2 * s, 0.5, -0.8) * CFrame.Angles(math.rad(-10), 0, 0), robe, F)
	end
	add("Block", v(0.12, 1, 0.12), CFrame.new(-1.2, 0.1, -1.7), rgb(90, 80, 60), Enum.Material.Metal)
	local lamp = add("Egg", v(0.9, 1.1, 0.9), CFrame.new(-1.2, -0.7, -1.7), glow, N)
	local light = Instance.new("PointLight")
	light.Color, light.Range = glow, 12
	light.Parent = lamp
	add("Wedge", v(0.16, 0.6, 2.8), CFrame.new(1.2, 0.8, -2.9), rgb(120, 140, 130), Enum.Material.CorrodedMetal)
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.HipHeight = 2.4
	hum.MaxHealth, hum.Health = cfg.health, cfg.health
	hum.WalkSpeed = cfg.speed
	hum.DisplayName = "Drowned"
	hum.Parent = m
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CollisionGroup = "Crew"
		end
	end
	return m, hum, root
end

function Enemies.spawn(pos: Vector3, camp: any?)
	local m, hum, root = Enemies.model()
	m:SetAttribute("BaseSpeed", cfg.speed)
	m:PivotTo(CFrame.new(pos + v(0, 5, 0)))
	m.Parent = Combat.enemies
	root:SetNetworkOwner(nil)
	local e = { model = m, hum = hum, root = root, home = pos, nextHit = 0 }
	table.insert(active, e)
	if camp then
		camp.alive += 1
	end
	hum.Died:Once(function()
		table.remove(active, table.find(active, e))
		if camp then
			camp.alive -= 1
			camp.emptyAt = os.clock()
		end
		local killer = Players:GetPlayerByUserId(m:GetAttribute("LastHit") or 0)
		if killer then
			Enemies.onKilled(killer)
		end
		Combat.effect("nova", { pos = root.Position, radius = 6, color = rgb(110, 255, 214) })
		task.wait(0.15)
		m:Destroy()
	end)
	return e
end

function Enemies.start()
	for _, island in Config.Islands do
		if island.kind ~= "outpost" then
			table.insert(camps, { island = island, alive = 0, emptyAt = -1e9 })
		end
	end
end

function Enemies.think()
	local now = os.clock()
	for _, c in camps do
		if c.alive == 0 and now - c.emptyAt > cfg.respawn then
			for _ = 1, cfg.campSize do
				Enemies.spawn(World.spot(c.island, 0.25, 0.65), c)
			end
		end
	end
	for _, e in table.clone(active) do
		if e.root.Position.Y < -20 then
			e.hum.Health = 0
			continue
		end
		local best, bestD = nil, cfg.sight
		for _, p in Players:GetPlayers() do
			local hum, root = Util.living(p.Character)
			if hum then
				local d = (root.Position - e.root.Position).Magnitude
				if d < bestD then
					best, bestD = { model = p.Character, hum = hum, root = root }, d
				end
			end
		end
		local stunned = (e.model:GetAttribute("StunnedUntil") or 0) > workspace:GetServerTimeNow()
		if best and (e.root.Position - e.home).Magnitude < 90 then
			e.hum:MoveTo(best.root.Position)
			if bestD < cfg.reach and now > e.nextHit and not stunned then
				e.nextHit = now + cfg.cooldown
				Combat.effect("slash", { model = e.model, dir = e.root.CFrame.LookVector, range = cfg.reach, angle = 90, color = rgb(110, 255, 214) })
				Combat.hit({ faction = "Drowned" }, best, { damage = cfg.damage }, e.root.Position)
			end
		elseif (e.root.Position - e.home).Magnitude > 8 then
			e.hum:MoveTo(e.home)
		end
	end
end

return Enemies
