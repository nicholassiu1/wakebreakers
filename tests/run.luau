-- lune run tests/run.luau : checks the parts of the game that can run without Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local env = {
	Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Instance = roblox.Instance,
	Enum = roblox.Enum, typeof = (require("@lune/roblox") :: any) and typeof,
}
local function load(path)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local passed = 0
local function check(name, ok)
	assert(ok, "FAILED: " .. name)
	passed += 1
end

-- every script compiles
for _, dir in { "src/shared", "src/server", "src/client" } do
	for _, file in fs.readDir(dir) do
		luau.compile(fs.readFile(dir .. "/" .. file))
		passed += 1
	end
end

local Config = load("src/shared/Config.luau")
local Characters = load("src/shared/Characters.luau")
local Costume = load("src/shared/Costume.luau")
local M = load("src/shared/ShipMath.luau")

-- roster
check("16 characters", #Characters.List == 16)
local perFaction = {}
local combat = fs.readFile("src/server/Combat.luau")
for _, c in Characters.List do
	perFaction[c.faction] = (perFaction[c.faction] or 0) + 1
	check(c.id .. " has a look", Costume.Looks[c.id] ~= nil)
	check(c.id .. " has two abilities", #c.abilities == 2)
	for _, a in c.abilities do
		check(c.id .. " ability kind " .. a.kind, combat:find("function kinds." .. a.kind, 1, true) ~= nil)
		check(c.id .. " cooldown", a.cd > 0)
	end
	check(c.id .. " costume builds", #Costume.dummy(c.id):GetDescendants() > 20)
end
for _, f in Characters.Factions do
	check(f.id .. " has four", perFaction[f.id] == 4)
end

-- sailing
local cfg = Config.Ship
local s = { x = 0, z = 0, heading = 0, speed = 0 }
for _ = 1, 600 do M.step(s, 1, 0, false, 40, cfg, 1 / 60) end
check("sails forward (-Z)", s.z < -200 and math.abs(s.x) < 0.01 and math.abs(s.speed - 40) < 0.01)
for _ = 1, 60 do M.step(s, 1, 1, false, 40, cfg, 1 / 60) end
check("steering right goes to +X", s.x > 1)
for _ = 1, 600 do M.step(s, 1, 0, true, 40, cfg, 1 / 60) end
check("anchor stops the ship", s.speed == 0)
local x, z, hit = M.pushOut(10, 0, 27, { { x = 0, z = 0, r = 70 } })
check("islands push ships out", hit ~= nil and math.abs(x - 97) < 1e-3 and z == 0)

-- cannons
local cf = roblox.CFrame.new()
check("starboard shot stays starboard", M.clampAim(cf, 1, roblox.Vector3.new(-1, 0, 0)).X > 0)
check("port shot stays port", M.clampAim(cf, -1, roblox.Vector3.new(1, 0, 0)).X < 0)
local a = M.clampAim(cf, 1, roblox.Vector3.new(1, 0.1, 0.2).Unit)
check("aim inside the arc is unchanged", (a - roblox.Vector3.new(1, 0.1, 0.2).Unit).Magnitude < 1e-3)
check("bad aim rejected", M.cleanDirection(roblox.Vector3.new(0 / 0, 0, 0)) == nil and M.cleanDirection("x") == nil)

-- map: islands fit in the sea, do not overlap, and berths clear the outpost
for i, p in Config.Islands do
	check(p.name .. " in bounds", math.abs(p.x) + p.r + 60 < Config.WORLD_HALF and math.abs(p.z) + p.r + 60 < Config.WORLD_HALF)
	for j = i + 1, #Config.Islands do
		local q = Config.Islands[j]
		check(p.name .. " / " .. q.name .. " channel", math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2) > p.r + q.r + 120)
	end
end
local post = Config.Islands[1]
check("berths are clear", post.r + 62 > post.r + 30 + cfg.RADIUS)
print(passed .. " checks passed")
