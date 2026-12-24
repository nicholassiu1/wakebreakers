-- Draws what the server says happened. Nothing here affects gameplay.
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Poses = require(RS.Shared.Poses)
local UI = require(script.Parent.UI)

local Effects = {}
local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = workspace
local v = Vector3.new
local shots = {}

local function part(shape, size, cf, color, transparency)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Transparency = transparency or 0
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = folder
	return p
end

local function tween(o, seconds, goal, style: Enum.EasingStyle?)
	TweenService:Create(o, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function sound(pos, id, volume, pitch)
	local p = part(Enum.PartType.Ball, v(0.1, 0.1, 0.1), CFrame.new(pos), Color3.new(), 1)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.RollOffMaxDistance = 220
	s.Parent = p
	s:Play()
	Debris:AddItem(p, 3)
end

local function ring(pos, radius, color, seconds)
	local r = part(Enum.PartType.Cylinder, v(0.4, 2, 2), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), color, 0.3)
	tween(r, seconds, { Size = v(0.2, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(r, seconds)
end

local function burst(pos, color, count, speed, size)
	for _ = 1, count do
		local d = v(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit
		local b = part(Enum.PartType.Block, Vector3.one * size, CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), color)
		tween(b, 0.5, { CFrame = CFrame.new(pos + d * speed) * CFrame.Angles(math.random() * 6, 0, math.random() * 6), Size = Vector3.one * 0.05 })
		Debris:AddItem(b, 0.5)
	end
end

-- Elements: what flies off a hit, on top of its basic shape.
local rgb = Color3.fromRGB
local function spikes(pos, radius, color, mat) -- shards that stand up out of the deck
	for i = 1, 8 do
		local a = i / 8 * 2 * math.pi + math.random() * 0.4
		local at = CFrame.new(pos + v(math.cos(a), 0, math.sin(a)) * radius * (0.35 + math.random() * 0.5) - v(0, 3, 0))
		local p = part(Enum.PartType.Block, v(0.9, 0.2, 0.9), at * CFrame.Angles(math.random() * 0.6 - 0.3, a, math.random() * 0.6 - 0.3), color, 0.15)
		p.Material = mat
		tween(p, 0.15, { Size = v(0.9, 3 + math.random() * 3, 0.9) }, Enum.EasingStyle.Back)
		task.delay(0.5, tween, p, 0.4, { Transparency = 1 })
		Debris:AddItem(p, 0.95)
	end
end
local function bolts(pos, radius, color)
	for _ = 1, 4 do
		local at = pos + v(math.random() - 0.5, 0, math.random() - 0.5) * radius * 1.4 + v(0, 12, 0)
		for _ = 1, 4 do
			local to = at + v(math.random() * 4 - 2, -3.7, math.random() * 4 - 2)
			local p = part(Enum.PartType.Block, v(0.3, 0.3, (to - at).Magnitude), CFrame.lookAt((at + to) / 2, to), color)
			tween(p, 0.25, { Transparency = 1, Size = v(0.05, 0.05, p.Size.Z) })
			Debris:AddItem(p, 0.25)
			at = to
		end
	end
end
local function rise(pos, radius, a, b) -- flames and smoke
	for i = 1, 10 do
		local at = pos + v(math.random() - 0.5, -0.2, math.random() - 0.5) * radius * 1.3
		local p = part(Enum.PartType.Ball, Vector3.one * (0.8 + math.random()), CFrame.new(at), if i % 2 == 0 then a else b, 0.2)
		tween(p, 0.6, { CFrame = CFrame.new(at + v(0, 4 + math.random() * 4, 0)), Size = Vector3.one * 0.1, Transparency = 1 })
		Debris:AddItem(p, 0.6)
	end
end
local function lines(pos, radius, color, thick) -- crossed cuts
	for _ = 1, 4 do
		local cf = CFrame.new(pos) * CFrame.Angles(math.random() * 1.2 - 0.6, math.random() * 6, 0)
		local p = part(Enum.PartType.Block, v(thick, thick, 1), cf, color)
		tween(p, 0.12, { Size = v(thick, thick, radius * 1.7) })
		task.delay(0.12, tween, p, 0.25, { Transparency = 1, Size = v(0.02, 0.02, radius * 1.9) })
		Debris:AddItem(p, 0.4)
	end
end
local function spiral(pos, radius, color, inward) -- motes that wind in or out
	for i = 1, 12 do
		local a = i / 12 * 2 * math.pi
		local far, near = CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, radius * 0.9), CFrame.new(pos) * CFrame.Angles(0, a + 1.6, 0) * CFrame.new(0, 0, 0.5)
		local p = part(Enum.PartType.Block, v(0.35, 0.35, 1.6), if inward then far else near, color, 0.1)
		tween(p, 0.45, { CFrame = if inward then near else far, Transparency = 0.9 })
		Debris:AddItem(p, 0.45)
	end
end
local DARK = rgb(24, 16, 40)
local ELEMENTS = {
	fire = function(pos, r) rise(pos, r, rgb(255, 120, 40), rgb(255, 220, 120)) end,
	ice = function(pos, r) spikes(pos, r, rgb(190, 236, 255), Enum.Material.Glass) end,
	lightning = function(pos, r) bolts(pos, r, rgb(180, 220, 255)) end,
	storm = function(pos, r) bolts(pos, r * 0.7, rgb(170, 160, 255)) rise(pos, r, rgb(70, 72, 110), rgb(110, 116, 170)) end,
	shadow = function(pos, r) rise(pos, r, DARK, rgb(120, 100, 220)) end,
	wind = function(pos, r, c) spiral(pos, r, rgb(255, 246, 226)) spiral(pos + v(0, 1, 0), r * 0.6, c) end,
	coffin = function(pos, r) -- four dark walls close in
		for i = 0, 3 do
			local turn = CFrame.new(pos + v(0, 3, 0)) * CFrame.Angles(0, i * math.pi / 2, 0)
			local p = part(Enum.PartType.Block, v(r * 1.3, 12, 0.5), turn * CFrame.new(0, 0, r * 1.4), DARK, 0.6)
			tween(p, 0.3, { CFrame = turn * CFrame.new(0, 0, r * 0.65), Transparency = 0.05 })
			task.delay(0.35, tween, p, 0.3, { Transparency = 1 })
			Debris:AddItem(p, 0.7)
		end
	end,
	void = function(pos, r, c) spiral(pos, r, DARK, true) spiral(pos + v(0, 1, 0), r, c, true) end,
	moon = function(pos, r) spikes(pos, r, rgb(232, 228, 214), Enum.Material.Slate) end,
	space = function(pos, r) spiral(pos, r, rgb(110, 150, 255), true) spiral(pos + v(0, 1, 0), r, rgb(255, 90, 110)) end,
	cut = function(pos, r, c) lines(pos, r, rgb(255, 255, 255), 0.12) lines(pos, r, c, 0.25) end,
	blade = function(pos, r, c) lines(pos, r, c, 0.2) end,
	light = function(pos, r, c) lines(pos, r * 0.8, rgb(235, 246, 255), 0.15) burst(pos, c, 6, r, 0.4) end,
	mirage = function(pos, r, c) rise(pos, r, c, rgb(255, 250, 230)) lines(pos, r, c, 0.1) end,
	impact = function(pos, r, c) ring(pos, r * 0.7, rgb(255, 255, 255), 0.25) ring(pos + v(0, 1, 0), r, c, 0.4) end,
	spring = function(pos, r, c) for i = 0, 2 do ring(pos + v(0, i, 0), r * (1 - i * 0.25), c, 0.3 + i * 0.08) end end,
	will = function(pos, r, c) ring(pos, r * 1.2, DARK, 0.5) ring(pos + v(0, 1, 0), r, c, 0.7) bolts(pos, r, rgb(190, 40, 50)) end,
}
local function element(name, pos, radius, color)
	if ELEMENTS[name] then
		ELEMENTS[name](pos, radius, color)
	end
end

-- shots fly pointing forward, so -Z is the way they travel
local SHOTS = {
	arrow = v(0.4, 0.4, 5), crescent = v(3, 0.25, 0.9), fist = v(1.1, 1.1, 1.5), hound = v(0.9, 1, 2.2), double = v(1.1, 2.4, 0.5),
}
local play = {}

function play.projectile(d)
	local shape = SHOTS[d.look]
	local p = part(if shape then Enum.PartType.Block else Enum.PartType.Ball, (shape or Vector3.one * 1.3) * d.size, CFrame.new(d.pos), d.color)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = v(0, d.size * 0.5, 0), v(0, -d.size * 0.5, 0)
	a0.Parent, a1.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = 0.25
	t.Color = ColorSequence.new(d.color)
	t.Transparency = NumberSequence.new(0.2, 1)
	t.LightEmission = 0.6
	t.FaceCamera = true
	t.Parent = p
	shots[d.id] = { part = p, pos = d.pos, vel = d.vel, g = d.gravity, dies = os.clock() + d.life }
end

function play.impact(d)
	local s = shots[d.id]
	if s then
		s.part:Destroy()
		shots[d.id] = nil
	end
	if d.water then
		local splash = part(Enum.PartType.Cylinder, v(1, 4, 4), CFrame.new(d.pos) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(210, 245, 250), 0.3)
		tween(splash, 0.6, { Size = v(16, 1, 1), CFrame = splash.CFrame + v(0, 7, 0), Transparency = 1 })
		Debris:AddItem(splash, 0.6)
		sound(d.pos, "rbxasset://sounds/impact_water.mp3", 0.5, 1)
	else
		sound(d.pos, "rbxasset://sounds/collide.wav", 0.6, 0.7)
	end
	ring(d.pos + v(0, 0.3, 0), d.radius, d.color, 0.4)
	burst(d.pos, d.color, 8, d.radius * 1.2, 0.8)
	element(d.element, d.pos, d.radius, d.color)
end

function play.muzzle(d)
	burst(d.pos + d.dir * 2, Color3.fromRGB(255, 200, 120), 8, 7, 1.2)
	sound(d.pos, "rbxasset://sounds/collide.wav", 1, 0.45)
end

function play.slash(d)
	local root = d.model and d.model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local n = 9
	for i = 1, n do
		local a = math.rad((i - (n + 1) / 2) / n * d.angle)
		local cf = CFrame.lookAlong(root.Position, d.dir) * CFrame.Angles(0, -a, 0)
		task.delay(i * 0.012, function()
			local p = part(Enum.PartType.Block, v(d.range * math.rad(d.angle) / n * 1.1, if d.heavy then 0.5 else 0.15, d.range * 0.35), cf * CFrame.new(0, 0.3, -d.range * 0.7), d.color, 0.15)
			tween(p, 0.22, { Transparency = 1, Size = v(p.Size.X, 0.05, 0.2), CFrame = cf * CFrame.new(0, 0.3, -d.range) })
			Debris:AddItem(p, 0.25)
		end)
	end
	if d.heavy then
		element(d.element, root.Position + d.dir * d.range * 0.6, d.range * 0.4, d.color)
	end
	sound(root.Position, "rbxasset://sounds/swordslash.wav", if d.heavy then 0.6 else 0.4, (if d.heavy then 0.65 else 0.9) + math.random() * 0.25)
end

function play.nova(d)
	ring(d.pos - v(0, 2, 0), d.radius, d.color, 0.5)
	local b = part(Enum.PartType.Ball, Vector3.one * 2, CFrame.new(d.pos), d.color, 0.5)
	tween(b, 0.4, { Size = Vector3.one * d.radius * 1.6, Transparency = 1 })
	Debris:AddItem(b, 0.4)
	burst(d.pos, d.color, 10, d.radius, 0.7)
	element(d.element, d.pos, d.radius, d.color)
end

function play.zone(d)
	local disc = part(Enum.PartType.Cylinder, v(0.3, 1, 1), CFrame.new(d.pos + v(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2), d.color, 0.65)
	tween(disc, 0.35, { Size = v(0.3, d.radius * 2, d.radius * 2) })
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(d.color)
	e.LightEmission = 0.7
	e.Rate, e.Lifetime, e.Speed = 50, NumberRange.new(0.8, 1.5), NumberRange.new(3, 6)
	e.Size = NumberSequence.new(0.5, 0)
	e.EmissionDirection = Enum.NormalId.Right
	e.Parent = disc
	if d.attach then
		task.spawn(function()
			while disc.Parent and d.attach.Parent do
				disc.CFrame = d.attach.CFrame * CFrame.new(d.offset + v(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				RunService.Heartbeat:Wait()
			end
		end)
	end
	task.delay(d.duration, function()
		e.Enabled = false
		tween(disc, 0.5, { Transparency = 1 })
		Debris:AddItem(disc, 1.5)
	end)
end

function play.buff(d)
	if d.model and d.model.Parent then
		local h = Instance.new("Highlight")
		h.FillColor, h.OutlineColor = d.color, d.color
		h.FillTransparency, h.OutlineTransparency = 0.75, 0.2
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = d.model
		Debris:AddItem(h, d.duration)
	end
end

function play.number(d)
	local p = part(Enum.PartType.Ball, v(0.1, 0.1, 0.1), CFrame.new(d.pos + v(math.random() * 2 - 1, 3, 0)), Color3.new(), 1)
	local b = UI.new("BillboardGui", { Size = UDim2.fromOffset(80, 34), AlwaysOnTop = true, MaxDistance = 150 }, p)
	local l = UI.text(tostring(d.amount), 28, { Size = UDim2.fromScale(1, 1), Font = UI.title, TextColor3 = UI.gold, TextStrokeTransparency = 0.2 }, b)
	tween(p, 0.8, { CFrame = p.CFrame + v(0, 4, 0) })
	tween(l, 0.8, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quint)
	Debris:AddItem(p, 0.8)
end

function play.steer(d) -- a homing shot changed course
	local s = shots[d.id]
	if s then
		s.pos, s.vel = d.pos, d.vel
	end
end

-- Body motion: turns the joints through the frames in shared/Poses.luau, then back to rest.
local JOINTS = { -- R15 name, R6 name, side on R6 (its limb joints turn about a different axis)
	RS = { "RightShoulder", "Right Shoulder", 1 }, LS = { "LeftShoulder", "Left Shoulder", -1 },
	RH = { "RightHip", "Right Hip", 1 }, LH = { "LeftHip", "Left Hip", -1 }, W = { "Waist" },
}
local bodies = setmetatable({}, { __mode = "k" }) -- [model] = { joints, turn }

local function bodyOf(model)
	if bodies[model] then
		return bodies[model]
	end
	local body = { joints = {}, turn = 0 }
	for key, info in JOINTS do
		local j = model:FindFirstChild(info[1], true)
		local r6 = false
		if not j and info[2] then
			j, r6 = model:FindFirstChild(info[2], true), true
		end
		if j and j:IsA("Motor6D") then
			body.joints[key] = { joint = j, rest = j.C0, side = r6 and info[3] or nil }
		end
	end
	if next(body.joints) then
		bodies[model] = body
	end
	return body
end

local function posed(key, j, angle)
	if not angle then
		return j.rest
	end
	local a = if type(angle) == "table" then angle elseif key == "W" then { 0, angle, 0 } else { angle, 0, 0 }
	if j.side then
		return j.rest * CFrame.Angles(0, 0, math.rad(a[1]) * j.side)
	end
	return j.rest * CFrame.Angles(0, math.rad(a[2]), 0) * CFrame.Angles(math.rad(a[1]), 0, 0) * CFrame.Angles(0, 0, math.rad(a[3]))
end

function play.swing(d)
	local frames = d.model and d.model.Parent and Poses[d.id] and Poses[d.id][d.move]
	if not frames then
		return
	end
	local body = bodyOf(d.model)
	body.turn += 1 -- a newer move takes over from an older one
	local mine = body.turn
	for i, frame in frames do
		for key, j in body.joints do
			tween(j.joint, frame[1], { C0 = posed(key, j, frame[key]) }, if i == 1 then Enum.EasingStyle.Quad else Enum.EasingStyle.Back)
		end
		task.wait(frame[1])
		if body.turn ~= mine or not d.model.Parent then
			return
		end
	end
	for _, j in body.joints do
		tween(j.joint, 0.14, { C0 = j.rest })
	end
end

RS.Remotes.Effect.OnClientEvent:Connect(function(kind, data)
	if play[kind] then
		play[kind](data)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	for id, s in shots do
		s.pos += s.vel * dt
		s.vel -= v(0, s.g * dt, 0)
		s.part.CFrame = if s.vel.Magnitude > 0.1 then CFrame.lookAlong(s.pos, s.vel) else CFrame.new(s.pos)
		if os.clock() > s.dies + 0.3 then
			s.part:Destroy()
			shots[id] = nil
		end
	end
end)

-- dotted arc shown while aiming a cannon
local dots = {}
for i = 1, 16 do
	dots[i] = part(Enum.PartType.Ball, Vector3.one * (1.1 - i * 0.04), CFrame.new(0, -200, 0), Color3.fromRGB(255, 240, 200), 0.25)
end
function Effects.arc(origin: Vector3?, velocity: Vector3?, gravity: number?)
	for i, dot in dots do
		if origin and velocity and gravity then
			local t = i * 0.11
			dot.CFrame = CFrame.new(origin + velocity * t - v(0, 0.5 * gravity * t * t, 0))
		else
			dot.CFrame = CFrame.new(0, -200, 0)
		end
	end
end

return Effects
