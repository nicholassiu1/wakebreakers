local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Config = require(RS.Shared.Config)
local ShipMath = require(RS.Shared.ShipMath)
local Effects = require(script.Parent.Effects)
local Menu = require(script.Parent.Menu)
local Hud = require(script.Parent.Hud)
local Remotes = RS.Remotes
local player = Players.LocalPlayer

local function rootPart(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- aiming ---------------------------------------------------------------------------
local function aimDirection(from: Vector3): Vector3
	local cam = workspace.CurrentCamera
	local ray
	if UserInputService.MouseEnabled then
		local m = UserInputService:GetMouseLocation()
		ray = cam:ViewportPointToRay(m.X, m.Y)
	else
		ray = Ray.new(cam.CFrame.Position, cam.CFrame.LookVector)
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character :: any, workspace:FindFirstChild("Effects") :: any }
	params.IgnoreWater = false
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	local point = if hit then hit.Position else ray.Origin + ray.Direction * 600
	local d = point - from
	return if d.Magnitude > 1 then d.Unit else cam.CFrame.LookVector
end

local function cannonAim()
	local ship = workspace.Ships:FindFirstChild(player:GetAttribute("StationShip") or "")
	local gun = ship and ship:FindFirstChild("Cannon" .. (player:GetAttribute("StationIndex") or 0))
	if not gun then
		return nil
	end
	local deck = ship.PrimaryPart
	local side = if deck.CFrame:PointToObjectSpace(gun.Position).X > 0 then 1 else -1
	local look = workspace.CurrentCamera.CFrame.LookVector + Vector3.new(0, 0.2, 0)
	return ShipMath.clampAim(deck.CFrame, side, look), gun, deck
end

local function act(slot)
	local root = rootPart()
	if not root or Menu.open then
		return
	end
	local st = player:GetAttribute("Station")
	if st == "Cannon" then
		if slot == 0 then
			local dir = cannonAim()
			if dir then
				Remotes.FireCannon:FireServer(dir)
			end
		end
	elseif not st then
		local dir = aimDirection(root.Position)
		if slot == 3 and (player:GetAttribute("Ult") or 0) < 100 then
			return
		end
		if slot == 0 or (player:GetAttribute("Ready" .. slot) or 0) <= workspace:GetServerTimeNow() then
			local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
			if hum and hum.FloorMaterial ~= Enum.Material.Air then -- turn to face the attack
				local flat = Vector3.new(dir.X, 0, dir.Z)
				if flat.Magnitude > 0.1 then
					root.CFrame = CFrame.lookAlong(root.Position, flat)
				end
			end
			Remotes.UseAbility:FireServer(slot, dir)
		end
	end
end
Hud.onAbility = act
Hud.onSwitch = Menu.show

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or Menu.open then
		return
	end
	local k = input.KeyCode
	if input.UserInputType == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		act(0)
	elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonL1 then
		act(1)
	elseif k == Enum.KeyCode.R or k == Enum.KeyCode.ButtonR1 then
		act(2)
	elseif k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonL2 then
		act(3)
	elseif k == Enum.KeyCode.G or k == Enum.KeyCode.ButtonB then
		if player:GetAttribute("Station") then
			Remotes.LeaveStation:FireServer()
		else
			Remotes.Drop:FireServer()
		end
	elseif k == Enum.KeyCode.X then
		Remotes.LeaveStation:FireServer()
	elseif k == Enum.KeyCode.M or k == Enum.KeyCode.DPadUp then
		Hud.toggleMap()
	end
end)
UserInputService.JumpRequest:Connect(function()
	if player:GetAttribute("Station") then
		Remotes.LeaveStation:FireServer()
	end
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "Shipwright" then
		Hud.openShop()
	elseif prompt.Name == "Recruiter" then
		Menu.show()
	end
end)

-- knockback and dashes: we own our character's physics, so the push happens here -------
Remotes.Impulse.OnClientEvent:Connect(function(velocity: Vector3)
	local root = rootPart()
	if not root then
		return
	end
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	root.AssemblyLinearVelocity = velocity
	local stop = os.clock() + 0.22
	while os.clock() < stop and root.Parent do
		root.AssemblyLinearVelocity = flat + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
		RunService.Heartbeat:Wait()
	end
end)

-- helm input: same movement keys, stick or thumbstick as walking -------------------------
local controls: any
task.spawn(function()
	local ok, result = pcall(function()
		return (require :: any)(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
	controls = ok and result or nil
end)
local function moveInput(): (number, number)
	if controls then
		local m = controls:GetMoveVector()
		return m.X, -m.Z
	end
	local function down(k)
		return if UserInputService:IsKeyDown(k) then 1 else 0
	end
	return down(Enum.KeyCode.D) - down(Enum.KeyCode.A), down(Enum.KeyCode.W) - down(Enum.KeyCode.S)
end

local lastSent, lastSteer, lastThrottle = 0, 0, 0
RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if Menu.open and not player.Character then
		local a = os.clock() * 0.05
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 210, 70, math.cos(a) * 210), Vector3.new(0, 18, 0))
	elseif cam.CameraType == Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Custom
	end
	Hud.setVisible(not Menu.open and player.Character ~= nil)
	Hud.update()

	local st = player:GetAttribute("Station")
	player.CameraMaxZoomDistance = if st == "Helm" then 90 else 45
	if st == "Helm" then
		local steer, throttle = moveInput()
		local now = os.clock()
		if (steer ~= lastSteer or throttle ~= lastThrottle) and now - lastSent > 0.05 then
			lastSent, lastSteer, lastThrottle = now, steer, throttle
			Remotes.Helm:FireServer(steer, throttle)
		end
	else
		lastSteer, lastThrottle = 0, 0
	end
	if st == "Cannon" then
		local dir, gun, deck = cannonAim()
		if dir then
			Effects.arc(gun.Position + dir * 4.5, dir * Config.Ship.CANNON_SPEED + deck.AssemblyLinearVelocity, Config.Ship.CANNON_GRAVITY)
		end
	else
		Effects.arc()
	end
end)

if not workspace:GetAttribute("Ready") then
	workspace:GetAttributeChangedSignal("Ready"):Wait()
end
Menu.show()
