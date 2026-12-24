-- Pure sailing maths: no Instances, so tests/run.luau can check it outside Studio.
local ShipMath = {}

export type Hull = { x: number, z: number, heading: number, speed: number }

-- heading 0 faces -Z, and rises counter-clockwise (same as CFrame.Angles(0, heading, 0))
function ShipMath.forward(heading: number): (number, number)
	return -math.sin(heading), -math.cos(heading)
end

-- 0.85 sailing into the wind, 1.15 with it behind you
function ShipMath.windFactor(heading: number, windHeading: number): number
	return 1 + 0.15 * math.cos(heading - windHeading)
end

function ShipMath.step(s: Hull, sail: number, rudder: number, anchored: boolean, topSpeed: number, cfg, dt: number)
	local target = if anchored then 0 else topSpeed * sail
	local rate = if anchored then cfg.BRAKE else cfg.ACCEL
	local gap = target - s.speed
	s.speed += math.sign(gap) * math.min(math.abs(gap), rate * dt)
	-- a stopped ship can still creep round, so nobody gets stuck against a beach
	local grip = if anchored then 0 else math.clamp(s.speed / cfg.MAX_SPEED, 0.3, 1)
	s.heading -= rudder * cfg.TURN_RATE * grip * dt
	local fx, fz = ShipMath.forward(s.heading)
	s.x += fx * s.speed * dt
	s.z += fz * s.speed * dt
end

-- Push a circle out of the others. Returns new x, z and the obstacle hit (or nil).
function ShipMath.pushOut(x: number, z: number, radius: number, circles: { any })
	local hit = nil
	for _, c in circles do
		local dx, dz = x - c.x, z - c.z
		local min = radius + c.r
		local d = math.sqrt(dx * dx + dz * dz)
		if d < min then
			if d < 1e-3 then
				dx, dz, d = 1, 0, 1
			end
			x, z = c.x + dx / d * min, c.z + dz / d * min
			hit = c
		end
	end
	return x, z, hit
end

-- Keep a cannon shot inside its firing arc. side is 1 (starboard) or -1 (port).
function ShipMath.clampAim(shipCF: CFrame, side: number, dir: Vector3): Vector3
	local l = shipCF:VectorToObjectSpace(dir)
	local yaw = math.clamp(math.atan2(l.Z, l.X * side), -0.7, 0.7)
	local pitch = math.clamp(math.atan2(l.Y, math.sqrt(l.X * l.X + l.Z * l.Z)), -0.2, 0.6)
	local flat = math.cos(pitch)
	return shipCF:VectorToWorldSpace(Vector3.new(math.cos(yaw) * flat * side, math.sin(pitch), math.sin(yaw) * flat))
end

-- Reject NaN, infinity and near-zero vectors sent by clients.
function ShipMath.cleanDirection(v: any): Vector3?
	if typeof(v) ~= "Vector3" then
		return nil
	end
	local m = v.Magnitude
	if m ~= m or m < 0.01 or m > 1e5 then
		return nil
	end
	return v / m
end

return ShipMath
