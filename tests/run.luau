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
local effects = fs.readFile("src/client/Effects.luau")
local Poses = load("src/shared/Poses.luau")
local joints = { RS = true, LS = true, RH = true, LH = true, W = true }
local function describe(x)
	if type(x) ~= "table" then return tostring(x) end
	local keys, out = {}, {}
	for k in x do table.insert(keys, k) end
	table.sort(keys, function(p, q) return tostring(p) < tostring(q) end)
	for _, k in keys do table.insert(out, tostring(k) .. "=" .. describe(x[k])) end
	return "{" .. table.concat(out, ",") .. "}"
end
local seenPose, seenPassive, seenName, tiers = {}, {}, {}, {}
for _, c in Characters.List do
	perFaction[c.faction] = (perFaction[c.faction] or 0) + 1
	tiers[c.faction .. c.tier] = (tiers[c.faction .. c.tier] or 0) + 1
	check(c.id .. " has a look", Costume.Looks[c.id] ~= nil)
	check(c.id .. " costume builds", #Costume.dummy(c.id):GetDescendants() > 20)
	check(c.id .. " element is drawn", c.element ~= nil and effects:find("\n\t" .. c.element .. " = function", 1, true) ~= nil)
	check(c.id .. " has a price", Config.Unlocks[c.tier] ~= nil)
	-- the kit: passive, regular attack, finisher, two abilities, ultimate
	check(c.id .. " has two abilities", #c.abilities == 2)
	local function move(m, label)
		check(c.id .. " " .. label .. " kind " .. m.kind, combat:find("function kinds." .. m.kind, 1, true) ~= nil)
		if m.kind == "projectile" and (m.count or 1) > 1 then
			check(c.id .. " " .. label .. " fan is capped", m.maxHits ~= nil or m.count == 2)
		end
		for i, step in m.steps or {} do move(step, label .. " step " .. i) end
	end
	for label, m in { basic = c.basic, finisher = c.finisher, Q = c.abilities[1], R = c.abilities[2], ultimate = c.ultimate } do
		move(m, label)
		check(m.name .. " is used once", not seenName[m.name])
		seenName[m.name] = true
	end
	for _, a in c.abilities do check(c.id .. " cooldown", a.cd > 0 and #a.desc > 0) end
	check(c.id .. " finisher hits harder", c.finisher.damage * (c.finisher.maxHits or 1) > c.basic.damage)
	check(c.id .. " ultimate has a wind-up", c.ultimate.windup >= 0.5 and #c.ultimate.desc > 0)
	check(c.id .. " passive is its own", not seenPassive[c.passive.kind])
	seenPassive[c.passive.kind] = true
	check(c.id .. " passive runs", combat:find('"' .. c.passive.kind .. '")', 1, true) ~= nil)
	-- body motion: seven moves, none shared with any other character
	check(c.id .. " has seven poses", #Poses[c.id] == 7)
	for i, frames in Poses[c.id] do
		local total = 0
		for _, frame in frames do
			total += frame[1]
			for key in frame do check(c.id .. " joint " .. key, key == 1 or joints[key]) end
		end
		check(c.id .. " swing " .. i .. " fits its gap", i > 4 or total <= (if i == 4 then Config.Combat.FINISHER_GAP else Config.Combat.HIT_GAP))
		local shape = describe(frames)
		check(c.id .. " pose " .. i .. " is unique", not seenPose[shape])
		seenPose[shape] = true
	end
end
for _, f in Characters.Factions do
	check(f.id .. " has four", perFaction[f.id] == 4)
	for tier = 1, 4 do check(f.id .. " has one tier " .. tier, tiers[f.id .. tier] == 1) end
end

check("tier 1 is free and prices rise", Config.Unlocks[1] == 0 and Config.Unlocks[2] < Config.Unlocks[3] and Config.Unlocks[3] < Config.Unlocks[4])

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
