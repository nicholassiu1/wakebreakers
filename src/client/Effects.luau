-- Draws what the server says happened. Nothing here affects gameplay.
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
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

local play = {}

function play.projectile(d)
	local p = part(Enum.PartType.Ball, Vector3.one * d.size * 1.3, CFrame.new(d.pos), d.color)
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
			local p = part(Enum.PartType.Block, v(d.range * math.rad(d.angle) / n * 1.1, 0.15, d.range * 0.35), cf * CFrame.new(0, 0.3, -d.range * 0.7), d.color, 0.15)
			tween(p, 0.22, { Transparency = 1, Size = v(p.Size.X, 0.05, 0.2), CFrame = cf * CFrame.new(0, 0.3, -d.range) })
			Debris:AddItem(p, 0.25)
		end)
	end
	sound(root.Position, "rbxasset://sounds/swordslash.wav", 0.4, 0.9 + math.random() * 0.25)
end

function play.nova(d)
	ring(d.pos - v(0, 2, 0), d.radius, d.color, 0.5)
	local b = part(Enum.PartType.Ball, Vector3.one * 2, CFrame.new(d.pos), d.color, 0.5)
	tween(b, 0.4, { Size = Vector3.one * d.radius * 1.6, Transparency = 1 })
	Debris:AddItem(b, 0.4)
	burst(d.pos, d.color, 10, d.radius, 0.7)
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

-- Weapon swing by turning the shoulder joint, so no uploaded animation is needed.
local swinging = {}
function play.swing(d)
	local model = d.model
	if not model or swinging[model] then
		return
	end
	local joint = model:FindFirstChild("RightShoulder", true) or model:FindFirstChild("Right Shoulder", true)
	if not joint or not joint:IsA("Motor6D") then
		return
	end
	swinging[model] = true
	local base = joint.C0
	local r6 = joint.Name == "Right Shoulder"
	local function pose(deg)
		return base * (if r6 then CFrame.Angles(0, 0, math.rad(deg)) else CFrame.Angles(math.rad(deg), 0, 0))
	end
	tween(joint, 0.08, { C0 = pose(if d.heavy then 160 else 120) })
	task.wait(0.08)
	tween(joint, 0.1, { C0 = pose(25) }, Enum.EasingStyle.Back)
	task.wait(0.16)
	tween(joint, 0.12, { C0 = base })
	task.wait(0.12)
	joint.C0 = base
	swinging[model] = nil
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
		s.part.CFrame = CFrame.new(s.pos)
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
