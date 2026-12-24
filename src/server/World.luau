-- Builds the sea, the islands and the outpost when the server starts.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Characters = require(RS.Shared.Characters)
local Util = require(script.Parent.Util)

local World = { circles = {}, berths = {}, spawns = {}, prompts = {} }
local terrain = workspace.Terrain
local rng = Random.new(4127)
local rgb = Color3.fromRGB
local WOOD, DARKWOOD, STONE = rgb(146, 104, 68), rgb(92, 62, 44), rgb(140, 138, 146)

local folder = Instance.new("Folder")
folder.Name = "Map"
folder.Parent = workspace

local onlyLand = RaycastParams.new()
onlyLand.FilterType = Enum.RaycastFilterType.Include
onlyLand.FilterDescendantsInstances = { terrain }
onlyLand.IgnoreWater = true

function World.ground(x, z): Vector3
	local hit = workspace:Raycast(Vector3.new(x, 180, z), Vector3.new(0, -260, 0), onlyLand)
	return if hit then hit.Position else Vector3.new(x, 0, z)
end

-- A dry, fairly flat place on an island.
function World.spot(island, minFrac, maxFrac): Vector3
	local best = World.ground(island.x, island.z)
	for _ = 1, 25 do
		local a, d = rng:NextNumber(0, 2 * math.pi), island.r * rng:NextNumber(minFrac, maxFrac)
		local x, z = island.x + math.cos(a) * d, island.z + math.sin(a) * d
		local hit = workspace:Raycast(Vector3.new(x, 180, z), Vector3.new(0, -260, 0), onlyLand)
		if hit and hit.Position.Y > 2 and hit.Normal.Y > 0.8 then
			return hit.Position
		end
	end
	return best
end

local function disc(x, z, r, top, mat)
	local h = top + Config.OCEAN_DEPTH
	terrain:FillCylinder(CFrame.new(x, top - h / 2, z), h, r, mat)
end

local function sea()
	local tile = 240
	local half = Config.WORLD_HALF
	for x = -half, half - tile, tile do
		for z = -half, half - tile, tile do
			terrain:FillBlock(
				CFrame.new(x + tile / 2, -Config.OCEAN_DEPTH / 2, z + tile / 2),
				Vector3.new(tile, Config.OCEAN_DEPTH, tile),
				Enum.Material.Water
			)
		end
		task.wait()
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local bed = Util.part(folder, Vector3.new(half, 4, half), CFrame.new(sx * half / 2, -Config.OCEAN_DEPTH - 2, sz * half / 2), rgb(196, 178, 134), Enum.Material.Sand)
			bed.Name = "Seabed"
		end
		-- painted water out to the horizon, past where ships can sail
		for i = -1, 1 do
			local far = half + 1000
			for _, cf in { CFrame.new(sx * far, -1.5, i * 2000), CFrame.new(i * 2000, -1.5, sx * far) } do
				Util.part(folder, Vector3.new(2000, 2, 2000), cf, rgb(24, 104, 122), Enum.Material.SmoothPlastic).Name = "Horizon"
			end
		end
	end
end

local function palm(pos, height)
	local cf = CFrame.new(pos - Vector3.new(0, 1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	for _ = 1, 5 do
		local seg = height / 5
		cf *= CFrame.Angles(math.rad(6), 0, 0)
		Util.part(folder, Vector3.new(1.5, seg + 0.4, 1.5), cf * CFrame.new(0, seg / 2, 0), rgb(134, 100, 70), Enum.Material.Wood)
		cf *= CFrame.new(0, seg, 0)
	end
	for i = 1, 7 do
		local leaf = cf * CFrame.Angles(0, i * 0.9, 0) * CFrame.Angles(math.rad(-22), 0, 0)
		local l = Util.part(folder, Vector3.new(2.4, 0.3, 9), leaf * CFrame.new(0, 0, -4.4), rgb(82, 160 + i * 5, 84), Enum.Material.Grass)
		l.CanCollide = false
	end
end

local function rock(pos, s)
	Util.part(folder, Vector3.new(s, s * 0.8, s * 1.1), CFrame.new(pos) * CFrame.Angles(rng:NextNumber(), rng:NextNumber(0, 6), rng:NextNumber()), STONE, Enum.Material.Slate)
end

local function moth(pos, h)
	Util.part(folder, Vector3.new(3, h, 3), CFrame.new(pos + Vector3.new(0, h / 2 - 1, 0)), rgb(96, 82, 98), Enum.Material.Wood)
	for i = 1, 4 do
		local off = Vector3.new(rng:NextNumber(-4, 4), h + rng:NextNumber(-2, 3), rng:NextNumber(-4, 4))
		local b = Util.part(folder, Vector3.one * rng:NextNumber(8, 12), CFrame.new(pos + off), rgb(150 + i * 12, 110, 190), Enum.Material.Grass, "Ball")
		b.CanCollide = false
	end
	local glow = Util.part(folder, Vector3.one, CFrame.new(pos + Vector3.new(2.5, 5, 0)), rgb(220, 190, 255), Enum.Material.Neon, "Ball")
	local light = Instance.new("PointLight")
	light.Color, light.Range = glow.Color, 22
	light.Parent = glow
end

local landmarks = {}
function landmarks.arch(o)
	for i = 0, 10 do
		local a = math.pi * i / 10
		local p = o + Vector3.new(math.cos(a) * 24, math.sin(a) * 30 - 2, 0)
		Util.part(folder, Vector3.new(11, 11, 12), CFrame.new(p) * CFrame.Angles(0, i * 0.2, a), rgb(170, 160, 150), Enum.Material.Rock)
	end
end
function landmarks.bell(o)
	for _, s in { -1, 1 } do
		Util.part(folder, Vector3.new(4, 38, 4), CFrame.new(o + Vector3.new(14 * s, 18, 0)), DARKWOOD, Enum.Material.Wood)
	end
	Util.part(folder, Vector3.new(38, 4, 5), CFrame.new(o + Vector3.new(0, 38, 0)), DARKWOOD, Enum.Material.Wood)
	for i, d in { { 9, 4, 34 }, { 13, 6, 29 }, { 16, 6, 23 }, { 20, 3, 18.5 } } do
		Util.part(folder, Vector3.new(d[2], d[1], d[1]), CFrame.new(o + Vector3.new(0, d[3], 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(110 + i * 8, 160, 130), Enum.Material.CorrodedMetal, "Cylinder")
	end
end
function landmarks.tower(o)
	local cf = CFrame.new(o - Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(13))
	for i = 0, 5 do
		local d = 20 - i * 1.6
		Util.part(folder, Vector3.new(9, d, d), cf * CFrame.new(0, 4.5 + i * 9, 0) * CFrame.Angles(0, 0, math.pi / 2), if i % 2 == 0 then rgb(226, 214, 196) else rgb(196, 78, 66), Enum.Material.Brick, "Cylinder")
	end
	local lamp = Util.part(folder, Vector3.one * 8, cf * CFrame.new(0, 60, 0), rgb(255, 210, 120), Enum.Material.Neon, "Ball")
	local light = Instance.new("PointLight")
	light.Range, light.Color, light.Brightness = 60, lamp.Color, 3
	light.Parent = lamp
end
function landmarks.wreck(o)
	local cf = CFrame.new(o + Vector3.new(0, 5, 0)) * CFrame.Angles(0.15, 0.7, 0.45)
	Util.part(folder, Vector3.new(14, 2, 50), cf, rgb(120, 82, 58))
	for i = -5, 5 do
		for _, s in { -1, 1 } do
			if rng:NextNumber() > 0.2 then
				Util.part(folder, Vector3.new(1.5, 14, 2), cf * CFrame.new(8 * s, 5, i * 4.6) * CFrame.Angles(0, 0, -0.3 * s), if i % 3 == 0 then rgb(96, 156, 130) else DARKWOOD, Enum.Material.Wood)
			end
		end
	end
	Util.part(folder, Vector3.new(2.5, 40, 2.5), cf * CFrame.new(0, 16, 4) * CFrame.Angles(0.3, 0, 0), DARKWOOD, Enum.Material.Wood)
end
function landmarks.grove(o)
	for i = 1, 14 do
		local a = i * 2.4
		local d = 10 + i * 3.2
		moth(World.ground(o.X + math.cos(a) * d, o.Z + math.sin(a) * d), rng:NextNumber(16, 26))
	end
end
function landmarks.teeth(o)
	for i = 1, 9 do
		local a = i / 9 * 2 * math.pi
		local h = rng:NextNumber(20, 40)
		local p = World.ground(o.X + math.cos(a) * 40, o.Z + math.sin(a) * 40)
		Util.part(folder, Vector3.new(8, h, 9), CFrame.lookAt(p, Vector3.new(o.X, p.Y, o.Z)) * CFrame.Angles(math.rad(-14), 0, 0) * CFrame.new(0, h / 2 - 3, 0), rgb(232, 226, 210), Enum.Material.Limestone, "Wedge")
	end
end

local function stall(cf, color)
	Util.part(folder, Vector3.new(12, 3.4, 3), cf * CFrame.new(0, 1.7, 0), WOOD)
	for _, x in { -5.6, 5.6 } do
		for _, z in { -1, 6 } do
			Util.part(folder, Vector3.new(0.7, 10, 0.7), cf * CFrame.new(x, 5, z), DARKWOOD, Enum.Material.Wood)
		end
	end
	for i = 0, 5 do
		Util.part(folder, Vector3.new(2.3, 0.4, 10), cf * CFrame.new(-5.75 + i * 2.3, 10.4, 2.5) * CFrame.Angles(math.rad(-9), 0, 0), if i % 2 == 0 then color else rgb(246, 234, 208), Enum.Material.Fabric)
	end
end

local function outpost(island)
	local base = Vector3.new(island.x, 6, island.z)
	-- plaza and tall lantern in the middle
	Util.part(folder, Vector3.new(1, 58, 58), CFrame.new(base + Vector3.new(0, 0, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(176, 160, 142), Enum.Material.Cobblestone, "Cylinder")
	Util.part(folder, Vector3.new(4, 30, 4), CFrame.new(base + Vector3.new(0, 15, 0)), DARKWOOD, Enum.Material.Wood)
	local lamp = Util.part(folder, Vector3.new(8, 10, 8), CFrame.new(base + Vector3.new(0, 34, 0)), rgb(255, 196, 110), Enum.Material.Neon)
	Util.part(folder, Vector3.new(12, 1.5, 12), CFrame.new(base + Vector3.new(0, 39.7, 0)), rgb(150, 60, 48))
	Util.part(folder, Vector3.new(10, 1.2, 10), CFrame.new(base + Vector3.new(0, 28.5, 0)), rgb(150, 60, 48))
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = lamp.Color, 60, 2
	light.Parent = lamp

	-- the four services, facing the plaza
	local function service(angle, text, promptName, action, color)
		local dir = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local at = base + dir * 36
		local cf = CFrame.lookAt(at, base)
		stall(cf, color)
		local counter = Util.part(folder, Vector3.new(3, 1.4, 1.6), cf * CFrame.new(0, 4.1, 0), color, Enum.Material.SmoothPlastic)
		counter.Name = promptName
		Util.sign(counter, text, 9)
		World.prompts[promptName] = Util.prompt(counter, promptName, action, text, if promptName == "Merchant" then 0.4 else 0)
	end
	service(0, "Voyage Board", "Board", "Take a voyage", rgb(70, 130, 160))
	service(math.pi / 2, "Chest Merchant", "Merchant", "Sell chest", rgb(206, 150, 50))
	service(-math.pi / 2, "Shipwright", "Shipwright", "Upgrade ship", rgb(176, 78, 58))
	service(math.pi, "Harbour Recruiter", "Recruiter", "See characters", rgb(120, 92, 170))

	-- one pier and one berth per crew
	for i, f in Characters.Factions do
		local a = math.rad(45 + 90 * (i - 1))
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local from, to = 60, island.r + 50
		local mid = base + dir * ((from + to) / 2)
		local cf = CFrame.lookAt(mid, mid + dir)
		Util.part(folder, Vector3.new(9, 1, to - from), cf, WOOD)
		for d = from + 6, to, 14 do
			for _, s in { -4.8, 4.8 } do
				local post = base + dir * d
				Util.part(folder, Vector3.new(1.4, 26, 1.4), CFrame.lookAt(post, post + dir) * CFrame.new(s, -10, 0), DARKWOOD, Enum.Material.Wood)
			end
		end
		for _, s in { -5, 5 } do
			local flag = Util.part(folder, Vector3.new(0.3, 7, 4), cf * CFrame.new(s, 9, (to - from) / 2 - 3), f.color, Enum.Material.Fabric)
			Util.part(folder, Vector3.new(0.6, 14, 0.6), flag.CFrame * CFrame.new(0, -3, 2), DARKWOOD, Enum.Material.Wood)
			if s > 0 then
				Util.sign(flag, f.name, 6, f.color)
			end
		end
		local berth = base + dir * (island.r + 62)
		-- moored side-on, so the gangway meets the end of the pier
		World.berths[f.id] = { x = berth.X, z = berth.Z, heading = a + math.pi / 2 }
		local s = base + dir * (from + 14) + Vector3.new(0, 4, 0)
		World.spawns[f.id] = CFrame.lookAt(s, s + dir)
	end
end

function World.build()
	terrain:Clear()
	sea()
	for _, island in Config.Islands do
		local x, z, r = island.x, island.z, island.r
		disc(x, z, r + 14, -4, Enum.Material.Sand)
		disc(x, z, r + 7, -1, Enum.Material.Sand)
		disc(x, z, r, 2, Enum.Material.Sand)
		disc(x, z, r * 0.88, 4, Enum.Material.Sand)
		disc(x, z, r * 0.76, 6, Enum.Material.Grass)
		if island.kind ~= "outpost" then
			for _ = 1, 4 do
				local a, d = rng:NextNumber(0, 6.28), r * rng:NextNumber(0.35, 0.55)
				terrain:FillBall(Vector3.new(x + math.cos(a) * d, 2, z + math.sin(a) * d), rng:NextNumber(11, 17), Enum.Material.Grass)
			end
		end
		table.insert(World.circles, { x = x, z = z, r = if island.kind == "outpost" then r + 30 else r + 4, name = island.name })
	end
	task.wait()
	for _, island in Config.Islands do
		if island.kind == "outpost" then
			outpost(island)
			for i = 1, 14 do -- palms round the edge, clear of the piers and stalls
				local a = i / 14 * 2 * math.pi + 0.1
				if math.abs(math.sin(2 * a)) < 0.85 then
					palm(World.ground(island.x + math.sin(a) * 74, island.z + math.cos(a) * 74), 20)
				end
			end
		else
			landmarks[island.kind](World.ground(island.x, island.z))
			for _ = 1, 8 do
				palm(World.spot(island, 0.62, 0.9), rng:NextNumber(16, 26))
			end
			for _ = 1, 7 do
				rock(World.spot(island, 0.3, 0.95), rng:NextNumber(3, 7))
			end
		end
	end
end

return World
