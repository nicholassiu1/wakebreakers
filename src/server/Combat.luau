-- Runs every attack. Clients only ask; the server checks cooldowns and decides who is hit.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Characters = require(RS.Shared.Characters)
local ShipMath = require(RS.Shared.ShipMath)
local Util = require(script.Parent.Util)
local Ships = require(script.Parent.Ships)
local Remotes = RS.Remotes

local Combat = {}
local cooldowns = {} -- [player] = { [slot] = time ready }
local speeds = {} -- [model] = { { mult, untilTime } }
local armors = {} -- [model] = { { mult, untilTime } }
local shots = {}
local zones = {}
local shotId = 0

local enemies = Instance.new("Folder")
enemies.Name = "Enemies"
enemies.Parent = workspace
Combat.enemies = enemies

-- helpers ----------------------------------------------------------------------
-- Friend or foe is decided by crew, never by faction: a crew can mix factions.
local function crewOf(model)
	local p = Players:GetPlayerFromCharacter(model)
	return if p then p:GetAttribute("Crew") else "Drowned"
end

local function push(tbl, model, mult, duration)
	tbl[model] = tbl[model] or {}
	table.insert(tbl[model], { mult, os.clock() + duration })
end

local function strongest(tbl, model) -- lowest and highest multipliers still running
	local list, low, high = tbl[model], 1, 1
	if list then
		local now = os.clock()
		for i = #list, 1, -1 do
			if list[i][2] < now then
				table.remove(list, i)
			else
				low, high = math.min(low, list[i][1]), math.max(high, list[i][1])
			end
		end
		if #list == 0 then
			tbl[model] = nil
		end
	end
	return low, high
end

function Combat.refreshSpeed(model)
	local hum = Util.living(model)
	local base = model:GetAttribute("BaseSpeed")
	if not hum or not base then
		return
	end
	local low, high = strongest(speeds, model)
	local s = base * low * high
	local player = Players:GetPlayerFromCharacter(model)
	if player and player:GetAttribute("Station") then
		s = 0
	elseif model:GetAttribute("Carrying") then
		s *= 0.7
	end
	hum.WalkSpeed = s
end

function Combat.effect(kind, data)
	Remotes.Effect:FireAllClients(kind, data)
end

local function shove(model, root, velocity)
	local player = Players:GetPlayerFromCharacter(model)
	if player then
		Remotes.Impulse:FireClient(player, velocity)
	else
		root.AssemblyLinearVelocity = velocity
	end
end

-- Everyone alive who is not in `crew`, within radius of a point.
local function foes(crew, pos, radius)
	local out = {}
	local function try(model)
		local hum, root = Util.living(model)
		if hum and crewOf(model) ~= crew and (root.Position - pos).Magnitude <= radius then
			table.insert(out, { model = model, hum = hum, root = root })
		end
	end
	for _, p in Players:GetPlayers() do
		try(p.Character)
	end
	for _, m in enemies:GetChildren() do
		try(m)
	end
	return out
end

local function allies(crew, pos, radius)
	local out = {}
	for _, p in Players:GetPlayers() do
		local hum, root = Util.living(p.Character)
		if hum and p:GetAttribute("Crew") == crew and (root.Position - pos).Magnitude <= radius then
			table.insert(out, { model = p.Character, hum = hum, root = root })
		end
	end
	return out
end

-- src: { crew, player?, model? }   fx: ability fields (damage, knock, pull, stun, slow)
function Combat.hit(src, target, fx, from)
	local victim = Players:GetPlayerFromCharacter(target.model)
	if victim and src.player then
		if target.root.Position.Magnitude < Config.SAFE_RADIUS then
			return false
		end
	end
	if fx.damage and fx.damage > 0 then
		local low = strongest(armors, target.model)
		local amount = fx.damage * low
		if src.player then
			target.model:SetAttribute("LastHit", src.player.UserId)
		end
		target.hum:TakeDamage(amount)
		Combat.effect("number", { pos = target.root.Position, amount = math.max(1, math.floor(amount + 0.5)) })
	end
	local away = target.root.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis
	if fx.knock then
		shove(target.model, target.root, away * fx.knock + Vector3.new(0, fx.knock * 0.35, 0))
	elseif fx.pull and src.model then
		local _, r = Util.living(src.model)
		if r then
			local d = r.Position - target.root.Position
			if d.Magnitude > 6 then
				shove(target.model, target.root, d.Unit * fx.pull + Vector3.new(0, 22, 0))
			end
		end
	end
	if fx.stun then
		push(speeds, target.model, 0, fx.stun)
		target.model:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + fx.stun)
	end
	if fx.slow then
		push(speeds, target.model, fx.slow, 2.5)
	end
	Combat.refreshSpeed(target.model)
	return true
end

-- projectiles --------------------------------------------------------------------
function Combat.shoot(src, origin, velocity, fx, color, ownShip)
	shotId += 1
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	if src.model then
		table.insert(skip, src.model)
	end
	for _, p in Players:GetPlayers() do -- shots pass through crewmates
		if p.Character and p:GetAttribute("Crew") == src.crew then
			table.insert(skip, p.Character)
		end
	end
	if ownShip then
		table.insert(skip, ownShip.model)
	end
	params.FilterDescendantsInstances = skip
	params.IgnoreWater = false
	table.insert(shots, { id = shotId, src = src, p = origin, vel = velocity, g = fx.gravity or 0, fx = fx, params = params, color = color, dies = os.clock() + (fx.life or 1.6) })
	Combat.effect("projectile", { id = shotId, pos = origin, vel = velocity, gravity = fx.gravity or 0, size = fx.size or 1, color = color, life = fx.life or 1.6 })
end

local function explode(shot, pos, hitPart, isWater)
	local fx = shot.fx
	Combat.effect("impact", { id = shot.id, pos = pos, radius = fx.blast or 3, color = shot.color, water = isWater })
	for _, t in foes(shot.src.crew, pos, (fx.blast or 3) + 1.5) do
		Combat.hit(shot.src, t, fx, pos)
	end
	local ship = Ships.fromPart(hitPart)
	if ship and ship.crew ~= shot.src.crew and fx.hull then
		Ships.damage(ship, fx.hull)
	end
end

local function stepShots(dt)
	for i = #shots, 1, -1 do
		local s = shots[i]
		local move = s.vel * dt
		local radius = math.clamp((s.fx.size or 1) * 0.6, 0.6, 1.6)
		local hit = workspace:Spherecast(s.p, radius, move, s.params)
		if hit then
			table.remove(shots, i)
			explode(s, hit.Position, hit.Instance, hit.Material == Enum.Material.Water)
		elseif os.clock() > s.dies then
			table.remove(shots, i)
			explode(s, s.p, nil, false)
		else
			s.p += move
			s.vel -= Vector3.new(0, s.g * dt, 0)
		end
	end
end

-- ability kinds ------------------------------------------------------------------
local kinds = {}

function kinds.slash(ctx, ab)
	Combat.effect("slash", { model = ctx.model, dir = ctx.flat, range = ab.range, angle = ab.angle, color = ctx.color })
	local cosHalf = math.cos(math.rad(ab.angle / 2))
	for _, t in foes(ctx.src.crew, ctx.root.Position, ab.range) do
		local d = t.root.Position - ctx.root.Position
		local flat = Vector3.new(d.X, 0, d.Z)
		if flat.Magnitude < 3 or flat.Unit:Dot(ctx.flat) >= cosHalf then
			Combat.hit(ctx.src, t, ab, ctx.root.Position)
		end
	end
end

function kinds.projectile(ctx, ab)
	local count, spread = ab.count or 1, ab.spread or 0
	local look = CFrame.lookAlong(ctx.root.Position + Vector3.new(0, 1, 0), ctx.dir)
	for i = 1, count do
		local d = (look * CFrame.Angles(0, (i - (count + 1) / 2) * -spread, 0)).LookVector
		if ab.gravity then
			d = (d + Vector3.new(0, 0.18, 0)).Unit
		end
		Combat.shoot(ctx.src, look.Position + d * 2.5, d * ab.speed, ab, ctx.color, Ships.of(ctx.src.crew))
	end
end

function kinds.nova(ctx, ab)
	Combat.effect("nova", { pos = ctx.root.Position, radius = ab.radius, color = ctx.color })
	for _, t in foes(ctx.src.crew, ctx.root.Position, ab.radius) do
		if Combat.hit(ctx.src, t, ab, ctx.root.Position) and ab.leech then
			ctx.hum.Health = math.min(ctx.hum.MaxHealth, ctx.hum.Health + ab.leech)
		end
	end
end

function kinds.dash(ctx, ab)
	Remotes.Impulse:FireClient(ctx.player, ctx.flat * ab.power + Vector3.new(0, ab.up or 12, 0))
	Combat.effect("buff", { model = ctx.model, duration = 0.4, color = ctx.color })
	task.spawn(function()
		local done = {}
		for _ = 1, 8 do
			if not ctx.root.Parent then
				return
			end
			for _, t in foes(ctx.src.crew, ctx.root.Position, ab.radius) do
				if not done[t.model] then
					done[t.model] = true
					Combat.hit(ctx.src, t, ab, ctx.root.Position)
				end
			end
			task.wait(0.05)
		end
	end)
end

function kinds.blink(ctx, ab)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { ctx.model, enemies }
	local from = ctx.root.Position
	local hit = workspace:Spherecast(from + Vector3.new(0, 1, 0), 1, ctx.flat * ab.distance, params)
	local dist = if hit then math.max(0, hit.Distance - 2) else ab.distance
	Combat.effect("nova", { pos = from, radius = 5, color = ctx.color })
	ctx.model:PivotTo(CFrame.lookAlong(from + ctx.flat * dist + Vector3.new(0, 1, 0), ctx.flat))
	Combat.effect("nova", { pos = from + ctx.flat * dist, radius = ab.radius, color = ctx.color })
	for _, t in foes(ctx.src.crew, from + ctx.flat * dist, ab.radius) do
		Combat.hit(ctx.src, t, ab, from)
	end
end

function kinds.zone(ctx, ab)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { ctx.model, enemies }
	params.IgnoreWater = false
	local at = ctx.root.Position
	if ab.reach then
		local hit = workspace:Raycast(at, ctx.dir * ab.reach, params)
		at = if hit then hit.Position + hit.Normal else at + ctx.dir * ab.reach
	end
	local down = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), params)
	local pos = if down then down.Position else at
	-- a zone cast on a deck sails along with the ship
	local ship = down and Ships.fromPart(down.Instance)
	local z = { src = ctx.src, ab = ab, pos = pos, ends = os.clock() + ab.duration, nextTick = 0, ship = ship, offset = nil :: Vector3? }
	if ship then
		z.offset = ship.root.CFrame:PointToObjectSpace(pos)
	end
	table.insert(zones, z)
	Combat.effect("zone", { pos = pos, radius = ab.radius, duration = ab.duration, color = ctx.color, attach = ship and ship.root, offset = z.offset })
end

function kinds.buff(ctx, ab)
	local group = if ab.radius then allies(ctx.src.crew, ctx.root.Position, ab.radius) else { ctx }
	for _, a in group do
		push(speeds, a.model, ab.speed or 1, ab.duration)
		push(armors, a.model, ab.armor or 1, ab.duration)
		Combat.refreshSpeed(a.model)
		Combat.effect("buff", { model = a.model, duration = ab.duration, color = ctx.color })
		if ab.regen then
			task.spawn(function()
				for _ = 1, ab.duration do
					task.wait(1)
					if a.hum.Health > 0 then
						a.hum.Health = math.min(a.hum.MaxHealth, a.hum.Health + ab.regen)
					end
				end
			end)
		end
	end
end

function kinds.repair(ctx, ab)
	Combat.effect("nova", { pos = ctx.root.Position, radius = ab.radius, color = ctx.color })
	for _, a in allies(ctx.src.crew, ctx.root.Position, ab.radius) do
		a.hum.Health = math.min(a.hum.MaxHealth, a.hum.Health + ab.heal)
	end
	local ship = Ships.at(ctx.root.Position)
	if ship then
		for _ = 1, ab.leaks do
			Ships.patch(ship)
		end
		ship.water = math.max(0, ship.water - ab.water)
	end
end

function Combat.use(player, slot, rawDir)
	local def = Characters.ById[player:GetAttribute("Character") or ""]
	local dir = ShipMath.cleanDirection(rawDir)
	local model = player.Character
	local hum, root = Util.living(model)
	if not def or not dir or not hum or (slot ~= 0 and slot ~= 1 and slot ~= 2) then
		return
	end
	if player:GetAttribute("Station") or model:GetAttribute("Carrying") then
		return
	end
	if (model:GetAttribute("StunnedUntil") or 0) > workspace:GetServerTimeNow() then
		return
	end
	local now = os.clock()
	local cds = cooldowns[player] or {}
	cooldowns[player] = cds
	if now < (cds[slot] or 0) then
		return
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else root.CFrame.LookVector
	local ctx = {
		player = player, model = model, hum = hum, root = root, dir = dir, flat = flat, color = def.color,
		src = { crew = player:GetAttribute("Crew"), player = player, model = model },
	}
	Combat.effect("swing", { model = model, heavy = slot > 0 })
	if slot == 0 then
		cds[0] = now + 0.42
		kinds.slash(ctx, def.basic)
	else
		local ab = def.abilities[slot]
		cds[slot] = now + ab.cd
		player:SetAttribute("Ready" .. slot, workspace:GetServerTimeNow() + ab.cd)
		kinds[ab.kind](ctx, ab)
	end
end

function Combat.step(dt)
	stepShots(dt)
	local now = os.clock()
	for i = #zones, 1, -1 do
		local z = zones[i]
		if now > z.ends then
			table.remove(zones, i)
		elseif now >= z.nextTick then
			z.nextTick = now + 1
			if z.ship and z.ship.root.Parent then
				z.pos = z.ship.root.CFrame:PointToWorldSpace(z.offset)
			end
			for _, t in foes(z.src.crew, z.pos, z.ab.radius) do
				Combat.hit(z.src, t, { damage = z.ab.damage, slow = z.ab.slow }, z.pos)
			end
			if z.ab.heal then
				for _, a in allies(z.src.crew, z.pos, z.ab.radius) do
					a.hum.Health = math.min(a.hum.MaxHealth, a.hum.Health + z.ab.heal)
				end
			end
		end
	end
end

-- called a few times a second so slows and stuns wear off
function Combat.tickStatuses()
	for model in speeds do
		if model.Parent then
			Combat.refreshSpeed(model)
		else
			speeds[model] = nil
		end
	end
	for model in armors do
		if not model.Parent then
			armors[model] = nil
		end
	end
end

function Combat.forget(player)
	cooldowns[player] = nil
end

return Combat
