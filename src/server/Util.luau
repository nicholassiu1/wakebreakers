local Util = {}

function Util.part(parent, size, cf, color, mat, shape)
	local p = if shape == "Wedge" then Instance.new("WedgePart") else Instance.new("Part")
	if shape == "Cylinder" then
		(p :: Part).Shape = Enum.PartType.Cylinder
	elseif shape == "Ball" then
		(p :: Part).Shape = Enum.PartType.Ball
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.WoodPlanks
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function Util.prompt(parent, name, action, object, hold, callback)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = hold
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p.Parent = parent
	if callback then
		p.Triggered:Connect(callback)
	end
	return p
end

function Util.sign(parent, text, offsetY, color)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromScale(12, 2)
	b.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	b.MaxDistance = 160
	b.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color or Color3.fromRGB(255, 240, 210)
	l.TextStrokeTransparency = 0.4
	l.Text = text
	l.Parent = b
	b.Parent = parent
	return b
end

-- Living humanoid + root for a model, or nil.
function Util.living(model)
	if not model then
		return nil
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return hum, root
	end
	return nil
end

return Util
