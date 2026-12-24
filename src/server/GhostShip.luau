-- "The Unlit": a crewless ship that hunts players on the open sea.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Ships = require(script.Parent.Ships)

local GhostShip = {}
local ship, nextSpawn = nil, os.clock() + 60
local rgb = Color3.fromRGB
local wander = Vector3.new(400, 0, 400)

local function angleTo(st, x, z)
	local want = math.atan2(-(x - st.x), -(z - st.z))
	return (want - st.heading + math.pi) % (2 * math.pi) - math.pi
end

function GhostShip.think()
	local now = os.clock()
	if ship and not ship.alive then
		ship, nextSpawn = nil, now + 150
	end
	if not ship then
		if now > nextSpawn then
			local a = math.random() * 2 * math.pi
			ship = Ships.spawn("Unlit", {
				name = "The Unlit", hull = rgb(36, 48, 54), sail = rgb(66, 96, 98), trim = rgb(28, 34, 40),
				glow = rgb(110, 255, 214), deck = rgb(70, 78, 78),
			}, { x = math.cos(a) * 1000, z = math.sin(a) * 1000, heading = a })
			ship.anchored = false
			ship.topSpeed = 24
		end
		return
	end
	local st = ship.state
	local prey, best = nil, 420
	for _, s in Ships.list do
		if s ~= ship and s.alive then
			local d = math.sqrt((s.state.x - st.x) ^ 2 + (s.state.z - st.z) ^ 2)
			local home = math.sqrt(s.state.x ^ 2 + s.state.z ^ 2)
			if d < best and home > Config.SAFE_RADIUS + 60 then
				prey, best = s, d
			end
		end
	end
	ship.throttle = 1
	local turn
	if prey then
		turn = angleTo(st, prey.state.x, prey.state.z)
		if best < 150 then -- close enough: swing broadside and fire
			local side = if turn < 0 then 1 else -1 -- prey to starboard when turn is negative
			turn += side * math.pi / 2
			local from = ship.root.Position
			local lead = prey.root.Position + prey.root.AssemblyLinearVelocity * (best / Config.Ship.CANNON_SPEED)
			local aim = (lead - from).Unit + Vector3.new((math.random() - 0.5) * 0.12, best * 0.0009 + math.random() * 0.03, (math.random() - 0.5) * 0.12)
			if ship.root.CFrame.RightVector:Dot(aim) * side > 0.75 then
				local gun = if side == 1 then math.random(3, 4) else math.random(1, 2)
				if math.random() < 0.12 then
					Ships.shoot(ship, gun, aim, nil)
				end
			end
		end
	else
		if (wander - Vector3.new(st.x, 0, st.z)).Magnitude < 120 then
			local a = math.random() * 2 * math.pi
			wander = Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(350, 950)
		end
		turn = angleTo(st, wander.X, wander.Z)
	end
	ship.rudder = math.clamp(-turn * 1.5, -1, 1)
end

return GhostShip
