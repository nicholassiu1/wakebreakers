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
local marks = {} -- [model] = { { mult, untilTime } }: extra damage taken
local guards = {} -- [model] = { ends, ab, ctx }
local stunSafe = {} -- [model] = time the next stun may land
local fighters = {} -- [player] = combo and passive state, see fighter()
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

local function stunned(model)
	return (model:GetAttribute("StunnedUntil") or 0) > workspace:GetServerTimeNow()
end

local function fighter(player)
	local f = fighters[player]
	if not f then
		f = { combo = 0, lastSwing = -1e9, lastCast = -1e9, evadeAt = 0, momentum = 0, momentumAt = -1e9, count = 0, debts = {} }
		fighters[player] = f
	end
	return f
end

local function passiveOf(player, kind)
	local def = player and Characters.ById[player:GetAttribute("Character") or ""]
	return if def and def.passive.kind == kind then def.passive else nil
end

local function charge(player, amount)
	player:SetAttribute("Ult", math.min(100, (player:GetAttribute("Ult") or 0) + amount))
end

local function refund(player, slot, seconds)
	local cds, ready = cooldowns[player], player:GetAttribute("Ready" .. slot)
	if cds and cds[slot] and ready then
		cds[slot] -= seconds
		player:SetAttribute("Ready" .. slot, ready - seconds)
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

-- passives ------------------------------------------------------------------------
-- Damage multiplier and flat bonus for the attacker. Only moves from a kit have src.slot; cannons do not.
local function outgoing(src, target)
	local player, mult, bonus = src.player, 1, 0
	if not player or not src.slot then
		return mult, bonus
	end
	local f, now = fighter(player), os.clock()
	local hum, root = Util.living(src.model)
	local p = passiveOf(player, "afterburn")
	if p and src.slot == 0 and now - f.lastCast < p.duration then
		mult *= p.mult
	end
	p = passiveOf(player, "grit")
	if p and hum and hum.Health < hum.MaxHealth * p.below then
		mult *= p.mult
	end
	p = passiveOf(player, "distance")
	if p and root and (root.Position - target.root.Position).Magnitude >= p.min then
		mult *= p.mult
	end
	p = passiveOf(player, "brittle")
	if p and (stunned(target.model) or strongest(speeds, target.model) < 1) then
		mult *= p.mult
	end
	p = passiveOf(player, "momentum")
	if p then
		f.momentum = if now - f.momentumAt < p.window then math.min(p.max, f.momentum + 1) else 0
		f.momentumAt = now
		mult *= 1 + p.step * f.momentum
	end
	p = passiveOf(player, "debt")
	if p then
		local owed = f.debts[target.model]
		if owed and now > owed.ends then
			owed = nil
		end
		if src.slot == 0 then
			f.debts[target.model] = { n = math.min(p.max, (if owed then owed.n else 0) + 1), ends = now + p.window }
		elseif owed then
			bonus += p.each * owed.n
			f.debts[target.model] = nil
		end
	end
	return mult, bonus
end

-- Damage multiplier for the person being hit.
local function incoming(victim, target, from)
	if not victim then
		return 1
	end
	local mult = 1
	local p = passiveOf(victim, "front")
	local toward = from - target.root.Position
	if p and toward.Magnitude > 0.1 and toward.Unit:Dot(target.root.CFrame.LookVector) > 0.3 then
		mult *= p.mult
	end
	p = passiveOf(victim, "still")
	if p and target.hum.MoveDirection.Magnitude < 0.1 then
		mult *= p.mult
	end
	for _, mate in Players:GetPlayers() do
		p = passiveOf(mate, "aura")
		if p and mate:GetAttribute("Crew") == victim:GetAttribute("Crew") then
			local _, root = Util.living(mate.Character)
			if root and (root.Position - target.root.Position).Magnitude <= p.radius then
				mult *= p.mult
				break -- two of them do not stack
			end
		end
	end
	return mult
end

-- What happens after a kit move lands.
local function landed(src, target)
	local player = src.player
	local f = fighter(player)
	src.landed = (src.landed or 0) + 1
	if src.slot > 0 then
		local p = passiveOf(player, "chain")
		if p and src.landed == 1 then
			for slot = 1, 2 do
				if slot ~= src.slot then
					refund(player, slot, p.refund)
				end
			end
		end
		p = passiveOf(player, "proof")
		src.struck = src.struck or {}
		if p and not src.struck[target.model] then
			src.struck[target.model] = true
			src.people = (src.people or 0) + 1
			if src.people == p.hits then
				refund(player, 1, p.refund)
				refund(player, 2, p.refund)
			end
		end
	end
	-- these two hit again without src.slot, so they cannot set themselves off
	local plain = { crew = src.crew, player = player, model = src.model }
	local p = passiveOf(player, "static")
	if p then
		f.count += 1
		if f.count % p.every == 0 then
			for _, t in foes(src.crew, target.root.Position, p.radius) do
				if t.model ~= target.model then
					Combat.effect("nova", { pos = t.root.Position, radius = 4, color = src.color })
					Combat.hit(plain, t, { damage = p.damage }, target.root.Position)
					break
				end
			end
		end
	end
	p = passiveOf(player, "bleed")
	if p and src.slot == 0 then
		task.spawn(function()
			for _ = 1, p.ticks do
				task.wait(1)
				if target.hum.Health <= 0 or not target.root.Parent then
					return
				end
				Combat.hit(plain, target, { damage = p.damage }, target.root.Position)
			end
		end)
	end
end

-- True when a guard or a passive makes the hit miss.
local function avoided(src, target, victim)
	local g = guards[target.model]
	if g then
		guards[target.model] = nil
		if os.clock() < g.ends then
			local ctx, reply = g.ctx, g.ab.reply
			local _, enemyRoot = Util.living(src.model)
			if g.ab.behind and enemyRoot and (enemyRoot.Position - ctx.root.Position).Magnitude < 60 then
				Combat.effect("nova", { pos = ctx.root.Position, radius = 5, color = ctx.color })
				ctx.model:PivotTo(enemyRoot.CFrame * CFrame.new(0, 0.5, 4))
			end
			Combat.effect("nova", { pos = ctx.root.Position, radius = reply.radius, color = ctx.color })
			for _, t in foes(ctx.src.crew, ctx.root.Position, reply.radius) do
				Combat.hit(ctx.src, t, reply, ctx.root.Position)
			end
			return true
		end
	end
	local p = passiveOf(victim, "evade")
	if p and os.clock() >= fighter(victim).evadeAt then
		fighter(victim).evadeAt = os.clock() + p.every
		Combat.effect("buff", { model = target.model, duration = 0.5, color = Characters.ById[victim:GetAttribute("Character")].color })
		return true
	end
	return false
end

-- src: { crew, player?, model?, slot?, color? }
-- fx: move fields (damage, knock, pull, gather, stun, slow, mark). `from` is where the hit came from.
function Combat.hit(src, target, fx, from)
	local victim = Players:GetPlayerFromCharacter(target.model)
	if victim and src.player then
		if target.root.Position.Magnitude < Config.SAFE_RADIUS then
			return false
		end
	end
	if fx.damage and fx.damage > 0 then
		local low = strongest(armors, target.model)
		if low == 0 or avoided(src, target, victim) then -- armor 0: attacks pass through
			return false
		end
		local _, marked = strongest(marks, target.model)
		local mult, bonus = outgoing(src, target)
		local amount = (fx.damage * mult + bonus) * low * marked * incoming(victim, target, from)
		if src.player then
			target.model:SetAttribute("LastHit", src.player.UserId)
			if src.slot and src.slot ~= 3 then
				charge(src.player, amount * Config.Combat.ULT_DEALT)
			end
		end
		if victim then
			charge(victim, amount * Config.Combat.ULT_TAKEN)
		end
		target.hum:TakeDamage(amount)
		Combat.effect("number", { pos = target.root.Position, amount = math.max(1, math.floor(amount + 0.5)) })
		if src.player and src.slot then
			landed(src, target)
		end
	end
	local boots = passiveOf(victim, "grounded")
	local push_ = if boots then boots.mult else 1
	local away = target.root.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	local gap = away.Magnitude
	away = if gap > 0.1 then away.Unit else Vector3.zAxis
	if fx.knock then
		shove(target.model, target.root, (away * fx.knock + Vector3.new(0, fx.knock * 0.35, 0)) * push_)
	elseif fx.gather then -- toward the middle of the attack
		if gap > 3 then
			shove(target.model, target.root, (away * -math.min(fx.gather, gap * 4) + Vector3.new(0, 12, 0)) * push_)
		end
	elseif fx.pull and src.model then -- toward the attacker
		local _, r = Util.living(src.model)
		if r then
			local d = r.Position - target.root.Position
			if d.Magnitude > 6 then
				shove(target.model, target.root, (d.Unit * fx.pull + Vector3.new(0, 22, 0)) * push_)
			end
		end
	end
	if fx.stun and os.clock() >= (stunSafe[target.model] or 0) then
		stunSafe[target.model] = os.clock() + fx.stun + Config.Combat.STUN_IMMUNITY
		push(speeds, target.model, 0, fx.stun)
		target.model:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + fx.stun)
	end
	if fx.slow then
		push(speeds, target.model, fx.slow, 2.5)
	end
	if fx.mark then
		push(marks, target.model, fx.mark, 4)
	end
	Combat.refreshSpeed(target.model)
	return true
end

-- projectiles --------------------------------------------------------------------
-- tally: hits per target, shared by every shot of one cast, so a fan cannot land in full on one person
function Combat.shoot(src, origin, velocity, fx, color, ownShip, tally)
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
	table.insert(shots, { id = shotId, src = src, p = origin, vel = velocity, g = fx.gravity or 0, fx = fx, params = params, color = color, tally = tally, nextSteer = 0, dies = os.clock() + (fx.life or 1.6) })
	Combat.effect("projectile", { id = shotId, pos = origin, vel = velocity, gravity = fx.gravity or 0, size = fx.size or 1, color = color, life = fx.life or 1.6, look = fx.look })
end

local function explode(shot, pos, hitPart, isWater)
	local fx = shot.fx
	Combat.effect("impact", { id = shot.id, pos = pos, radius = fx.blast or 3, color = shot.color, water = isWater, element = fx.element or shot.src.element })
	for _, t in foes(shot.src.crew, pos, (fx.blast or 3) + 1.5) do
		local hits = shot.tally and shot.tally[t.model] or 0
		if not shot.tally or hits < fx.maxHits then
			if shot.tally then
				shot.tally[t.model] = hits + 1
			end
			Combat.hit(shot.src, t, fx, pos)
		end
	end
	local ship = Ships.fromPart(hitPart)
	if ship and ship.crew ~= shot.src.crew and fx.hull then
		Ships.damage(ship, fx.hull)
	end
end

-- Turn a homing shot toward the closest enemy ahead of it.
local function steer(s)
	local best, bestD = nil, 60
	for _, t in foes(s.src.crew, s.p, bestD) do
		local d = (t.root.Position - s.p).Magnitude
		if d < bestD then
			best, bestD = t, d
		end
	end
	if best and bestD > 0.5 then
		local speed = s.vel.Magnitude
		local want = s.vel.Unit:Lerp((best.root.Position - s.p).Unit, math.min(1, s.fx.homing * 0.1))
		if want.Magnitude > 0.05 then
			s.vel = want.Unit * speed
			Combat.effect("steer", { id = s.id, pos = s.p, vel = s.vel })
		end
	end
end

local function stepShots(dt)
	for i = #shots, 1, -1 do
		local s = shots[i]
		if s.fx.homing and os.clock() >= s.nextSteer then
			s.nextSteer = os.clock() + 0.1
			steer(s)
		end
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
	Combat.effect("slash", { model = ctx.model, dir = ctx.flat, range = ab.range, angle = ab.angle, color = ctx.color, heavy = ab.damage >= 15, element = ab.element or ctx.element })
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
	local tally = if ab.maxHits then {} else nil
	for i = 1, count do
		local d = (look * CFrame.Angles(0, (i - (count + 1) / 2) * -spread, 0)).LookVector
		if ab.gravity then
			d = (d + Vector3.new(0, 0.18, 0)).Unit
		end
		Combat.shoot(ctx.src, look.Position + d * 2.5, d * ab.speed, ab, ctx.color, Ships.of(ctx.src.crew), tally)
	end
end

function kinds.nova(ctx, ab)
	local pos = ctx.root.Position + ctx.flat * (ab.ahead or 0)
	Combat.effect("nova", { pos = pos, radius = ab.radius, color = ctx.color, element = ab.element or ctx.element })
	for _, t in foes(ctx.src.crew, pos, ab.radius) do
		if Combat.hit(ctx.src, t, ab, pos) and ab.leech then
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
	if ab.follow then -- moves with the caster
		local z = { src = ctx.src, ab = ab, pos = ctx.root.Position, ends = os.clock() + ab.duration, nextTick = 0, follow = ctx.root }
		table.insert(zones, z)
		Combat.effect("zone", { pos = z.pos, radius = ab.radius, duration = ab.duration, color = ctx.color, attach = ctx.root, offset = Vector3.new(0, -2.6, 0) })
		return
	end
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

-- The next hit within `duration` misses and sets off `reply`.
function kinds.guard(ctx, ab)
	guards[ctx.model] = { ends = os.clock() + ab.duration, ab = ab, ctx = ctx }
	Combat.effect("buff", { model = ctx.model, duration = ab.duration, color = ctx.color })
end

-- Stronger regular attacks for a while.
function kinds.empower(ctx, ab)
	fighter(ctx.player).empower = { ends = os.clock() + ab.duration, mult = ab.mult, reach = ab.reach }
	push(speeds, ctx.model, ab.speed or 1, ab.duration)
	Combat.refreshSpeed(ctx.model)
	Combat.effect("buff", { model = ctx.model, duration = ab.duration, color = ctx.color })
end

-- Being knocked out or stunned interrupts a wind-up or the rest of a sequence.
local function interrupted(ctx)
	return not ctx.root.Parent or ctx.hum.Health <= 0 or stunned(ctx.model)
end

function kinds.sequence(ctx, ab)
	task.spawn(function()
		for _, step in ab.steps do
			if step.after then
				task.wait(step.after)
			end
			if interrupted(ctx) then
				return
			end
			kinds[step.kind](ctx, step)
		end
	end)
end

local function perform(ctx, ab)
	if ab.windup then
		Combat.effect("buff", { model = ctx.model, duration = ab.windup, color = ctx.color })
		task.delay(ab.windup, function()
			if not interrupted(ctx) then
				kinds[ab.kind](ctx, ab)
			end
		end)
	else
		kinds[ab.kind](ctx, ab)
	end
end

-- Regular attacks: three hits, then the finisher.
local function swing(ctx, def, f, cds, now)
	local tuning = Config.Combat
	if now - f.lastSwing > tuning.COMBO_RESET then
		f.combo = 0
	end
	f.combo += 1
	f.lastSwing = now
	local last = f.combo == 4
	local move = if last then def.finisher else def.basic
	cds[0] = now + (if last then tuning.FINISHER_GAP else tuning.HIT_GAP)
	Combat.effect("swing", { model = ctx.model, id = def.id, move = f.combo })
	if last then
		f.combo = 0
	end
	ctx.player:SetAttribute("Combo", f.combo)
	local boost = f.empower
	if boost and now < boost.ends then
		move = table.clone(move)
		move.damage *= boost.mult
		if move.range then
			move.range *= boost.reach
		end
	end
	perform(ctx, move)
end

-- slot 0 is the regular attack, 1 and 2 are abilities, 3 is the ultimate
function Combat.use(player, slot, rawDir)
	local def = Characters.ById[player:GetAttribute("Character") or ""]
	local dir = ShipMath.cleanDirection(rawDir)
	local model = player.Character
	local hum, root = Util.living(model)
	if not def or not dir or not hum or (slot ~= 0 and slot ~= 1 and slot ~= 2 and slot ~= 3) then
		return
	end
	if player:GetAttribute("Station") or model:GetAttribute("Carrying") then
		return
	end
	if stunned(model) then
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
		player = player, model = model, hum = hum, root = root, dir = dir, flat = flat, color = def.color, element = def.element,
		src = { crew = player:GetAttribute("Crew"), player = player, model = model, slot = slot, color = def.color, element = def.element },
	}
	local f = fighter(player)
	if slot == 0 then
		swing(ctx, def, f, cds, now)
		return
	end
	local ab
	if slot == 3 then
		if (player:GetAttribute("Ult") or 0) < 100 then
			return
		end
		player:SetAttribute("Ult", 0)
		ab = def.ultimate
	else
		ab = def.abilities[slot]
		cds[slot] = now + ab.cd
		player:SetAttribute("Ready" .. slot, workspace:GetServerTimeNow() + ab.cd)
	end
	f.lastCast = now
	Combat.effect("swing", { model = model, id = def.id, move = slot + 4 })
	local p = passiveOf(player, "flutter")
	if p then
		push(speeds, model, p.speed, p.duration)
		Combat.refreshSpeed(model)
	end
	perform(ctx, ab)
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
			if z.follow then
				if not z.follow.Parent then
					table.remove(zones, i)
					continue
				end
				z.pos = z.follow.Position
			elseif z.ship and z.ship.root.Parent then
				z.pos = z.ship.root.CFrame:PointToWorldSpace(z.offset)
			end
			for _, t in foes(z.src.crew, z.pos, z.ab.radius) do
				Combat.hit(z.src, t, { damage = z.ab.damage, slow = z.ab.slow, mark = z.ab.mark, gather = z.ab.gather }, z.pos)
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
	for _, tbl in { armors, marks, guards, stunSafe } do
		for model in tbl do
			if not model.Parent then
				tbl[model] = nil
			end
		end
	end
	for player, f in fighters do
		for model in f.debts do
			if not model.Parent then
				f.debts[model] = nil
			end
		end
		local grit = passiveOf(player, "grit")
		local hum = grit and Util.living(player.Character)
		if hum and hum.Health < hum.MaxHealth * grit.below then
			push(speeds, player.Character, grit.speed, 0.5)
			Combat.refreshSpeed(player.Character)
		end
	end
end

function Combat.forget(player)
	cooldowns[player] = nil
	fighters[player] = nil
	for _, name in { "Ready1", "Ready2", "Ult", "Combo" } do
		player:SetAttribute(name, nil)
	end
end

return Combat
