-- In-game screen: health, abilities, ship status, voyage, map, shop, messages.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Config = require(RS.Shared.Config)
local Characters = require(RS.Shared.Characters)
local UI = require(script.Parent.UI)

local Hud = { onAbility = nil :: any, onSwitch = nil :: any }
local player = Players.LocalPlayer
local Remotes = RS.Remotes
local U, O = UDim2.fromScale, UDim2.fromOffset
local LEFT = Enum.TextXAlignment.Left
local gui = UI.new("ScreenGui", { Name = "Hud", ResetOnSpawn = false, Enabled = false }, player:WaitForChild("PlayerGui"))

local function bar(parent, props, color)
	local back = UI.frame(props, parent)
	back.BackgroundColor3 = UI.ink
	UI.round(back, 8)
	local fill = UI.frame({ Size = U(1, 1), BackgroundColor3 = color }, back)
	UI.round(fill, 8)
	return back, fill
end

-- bottom centre: health and abilities
local dock = UI.frame({ Size = O(536, 104), Position = UDim2.new(0.5, 0, 1, -12), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 }, gui)
local hpBack, hpFill = bar(dock, { Size = UDim2.new(1, 0, 0, 24), Position = O(0, 80) }, UI.coral)
local hpText = UI.text("", 16, { Size = U(1, 1), Font = UI.title, ZIndex = 3 }, hpBack)
local slots = {}
for i = 0, 3 do
	local b = UI.new("TextButton", { Text = "", Size = O(128, 70), Position = O(i * 136, 0), BackgroundColor3 = UI.panel, ClipsDescendants = true }, dock)
	local stroke = UI.round(b, 12, UI.line)
	local shade = UI.frame({ Size = U(1, 0), Position = U(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = UI.ink, BackgroundTransparency = 0.3, ZIndex = 2 }, b)
	UI.text(({ [0] = "CLICK", "Q", "R", "F" })[i], 13, { Size = O(60, 18), Position = O(8, 5), TextColor3 = UI.dim, TextXAlignment = LEFT, ZIndex = 3 }, b)
	local label = UI.text("Attack", 17, { Size = UDim2.new(1, -12, 0, 38), Position = O(6, 26), Font = UI.title, ZIndex = 3 }, b)
	slots[i] = { stroke = stroke, shade = shade, label = label }
	b.Activated:Connect(function()
		Hud.onAbility(i)
	end)
end

-- top left: Berries and crew
local purse = UI.frame({ Size = O(220, 58), Position = O(12, 12), BackgroundTransparency = 0.15 }, gui)
UI.round(purse, 12)
local goldText = UI.text("0 Berries", 24, { Size = UDim2.new(1, -20, 0, 28), Position = O(12, 4), Font = UI.title, TextColor3 = UI.gold, TextXAlignment = LEFT }, purse)
local crewText = UI.text("", 14, { Size = UDim2.new(1, -20, 0, 18), Position = O(12, 34), TextColor3 = UI.dim, TextXAlignment = LEFT }, purse)

-- left: ship panel
local shipBox = UI.frame({ Size = O(220, 142), Position = UDim2.new(0, 12, 0, 80), BackgroundTransparency = 0.15 }, gui)
UI.round(shipBox, 12)
local shipName = UI.text("", 17, { Size = UDim2.new(1, -24, 0, 22), Position = O(12, 8), Font = UI.title, TextXAlignment = LEFT }, shipBox)
local waterText = UI.text("", 14, { Size = UDim2.new(1, -24, 0, 18), Position = O(12, 34), TextXAlignment = LEFT }, shipBox)
local _, waterFill = bar(shipBox, { Size = UDim2.new(1, -24, 0, 12), Position = O(12, 54) }, UI.sea)
local sailText = UI.text("", 14, { Size = UDim2.new(1, -24, 0, 18), Position = O(12, 74), TextXAlignment = LEFT }, shipBox)
local _, sailFill = bar(shipBox, { Size = UDim2.new(1, -24, 0, 12), Position = O(12, 94) }, UI.paper)
local windText = UI.text("", 14, { Size = UDim2.new(1, -24, 0, 18), Position = O(12, 114), TextColor3 = UI.dim, TextXAlignment = LEFT }, shipBox)

-- small buttons under it
local function small(text, y, callback)
	local b = UI.button(text, 15, { Size = O(106, 34), Position = O(12 + (y % 2) * 114, 230 + (y // 2) * 40), BackgroundColor3 = UI.panel }, gui)
	b.Activated:Connect(callback)
	return b
end
local map: any
small("Map (M)", 0, function()
	Hud.toggleMap()
end)
small("Recall ship", 1, function()
	Remotes.Recall:FireServer()
end)
small("Switch", 2, function()
	Hud.onSwitch()
end)
local dropButton = small("Drop (G)", 3, function()
	Remotes.Drop:FireServer()
end)

-- top centre: objective and messages
local goal = UI.text("", 20, { Size = O(460, 30), Position = UDim2.new(0.5, 0, 0, 12), AnchorPoint = Vector2.new(0.5, 0), Font = UI.title, TextStrokeTransparency = 0.5 }, gui)
local toast = UI.text("", 19, { Size = O(480, 44), Position = UDim2.new(0.5, 0, 0, 50), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, BackgroundColor3 = UI.ink, TextTransparency = 1 }, gui)
UI.round(toast, 12)
local toastId = 0
function Hud.notify(text)
	toastId += 1
	local mine = toastId
	toast.Text = text
	toast.TextTransparency, toast.BackgroundTransparency = 0, 0.15
	task.delay(4, function()
		if mine == toastId then
			TweenService:Create(toast, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
	end)
end
Remotes.Notify.OnClientEvent:Connect(Hud.notify)

local station = UI.text("", 19, { Size = O(520, 30), Position = UDim2.new(0.5, 0, 1, -150), AnchorPoint = Vector2.new(0.5, 0), Font = UI.title, TextStrokeTransparency = 0.4 }, gui)
local leave = UI.button("Leave (X)", 17, { Size = O(120, 36), Position = UDim2.new(0.5, 0, 1, -194), AnchorPoint = Vector2.new(0.5, 0), Visible = false }, gui)
leave.Activated:Connect(function()
	Remotes.LeaveStation:FireServer()
end)

-- map ----------------------------------------------------------------------------
map = UI.frame({ Size = O(460, 460), Position = U(0.5, 0.48), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(222, 204, 164), Visible = false }, gui)
UI.round(map, 14, Color3.fromRGB(120, 84, 56))
local function toMap(x, z)
	return U(0.5 + x / (2 * Config.WORLD_HALF), 0.5 + z / (2 * Config.WORLD_HALF))
end
local function dot(size, color, z)
	local d = UI.frame({ Size = O(size, size), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, ZIndex = z }, map)
	UI.new("UICorner", { CornerRadius = UDim.new(1, 0) }, d)
	return d
end
local brown = Color3.fromRGB(74, 48, 36)
for _, i in Config.Islands do
	local d = dot(i.r * 0.46, if i.kind == "outpost" then UI.coral else Color3.fromRGB(134, 146, 92), 2)
	d.Position = toMap(i.x, i.z)
	UI.text(i.name, 14, { Size = O(110, 18), Position = toMap(i.x, i.z) + O(0, 20), AnchorPoint = Vector2.new(0.5, 0), TextColor3 = brown, Font = UI.title, ZIndex = 3 }, map)
end
local cross = UI.text("X", 30, { Size = O(30, 30), AnchorPoint = Vector2.new(0.5, 0.5), Font = UI.title, TextColor3 = Color3.fromRGB(196, 40, 40), ZIndex = 5, Visible = false }, map)
local shipDots = {}
local me = UI.text("▲", 22, { Size = O(22, 22), AnchorPoint = Vector2.new(0.5, 0.5), TextColor3 = brown, ZIndex = 6 }, map)
function Hud.toggleMap()
	map.Visible = not map.Visible
end

-- shipwright -----------------------------------------------------------------------
local shop = UI.frame({ Size = O(430, 300), Position = U(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), Visible = false }, gui)
UI.round(shop, 16, UI.line)
UI.text("Shipwright", 28, { Size = O(300, 36), Position = O(20, 12), Font = UI.title, TextXAlignment = LEFT }, shop)
UI.button("X", 18, { Size = O(34, 34), Position = O(382, 12), BackgroundColor3 = UI.ink }, shop).Activated:Connect(function()
	shop.Visible = false
end)
local buyButtons = {}
for i, key in { "Hull", "Sails", "Cannons" } do
	local up = Config.Upgrades[key]
	local y = 62 + (i - 1) * 76
	UI.text(up.name, 19, { Size = O(230, 24), Position = O(20, y + 6), Font = UI.title, TextXAlignment = LEFT }, shop)
	UI.text(up.desc, 14, { Size = O(230, 20), Position = O(20, y + 32), TextColor3 = UI.dim, TextXAlignment = LEFT }, shop)
	local b = UI.button("", 17, { Size = O(140, 48), Position = O(270, y + 6) }, shop)
	b.Activated:Connect(function()
		Remotes.Buy:FireServer(key)
	end)
	buyButtons[key] = b
end
function Hud.openShop()
	shop.Visible = true
end

-- floating markers -------------------------------------------------------------------
local function marker(text, color)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = true, false, false, 1
	p.Size = Vector3.one
	p.Parent = workspace
	local b = UI.new("BillboardGui", { Size = O(170, 26), AlwaysOnTop = true, Enabled = false }, p)
	local l = UI.text(text, 16, { Size = U(1, 1), Font = UI.title, TextColor3 = color, TextStrokeTransparency = 0.3 }, b)
	return function(pos: Vector3?, label: string?)
		b.Enabled = pos ~= nil
		if pos then
			p.Position = pos
			l.Text = label
		end
	end
end
local markTarget, markShip, markHome = marker("", UI.gold), marker("", UI.sea), marker("", UI.coral)

function Hud.myShip()
	for _, m in workspace.Ships:GetChildren() do
		if m:GetAttribute("Crew") == player:GetAttribute("Crew") and m.PrimaryPart then
			return m
		end
	end
	return nil
end

function Hud.setVisible(on)
	gui.Enabled = on
end

function Hud.update()
	local def = Characters.ById[player:GetAttribute("Character") or ""]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not def or not hum or not root then
		return
	end
	hpFill.Size = U(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
	hpText.Text = math.ceil(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
	for i = 1, 2 do
		local ab, s = def.abilities[i], slots[i]
		local left = math.max(0, (player:GetAttribute("Ready" .. i) or 0) - workspace:GetServerTimeNow())
		s.shade.Size = U(1, math.clamp(left / ab.cd, 0, 1))
		s.label.Text = if left > 0 then ab.name .. "  " .. math.ceil(left) else ab.name
		s.stroke.Color = if left > 0 then UI.line else def.color
	end
	local combo = player:GetAttribute("Combo") or 0
	slots[0].label.Text = if combo == 3 then def.finisher.name else def.basic.name .. " " .. combo + 1
	slots[0].stroke.Color = if combo == 3 then UI.gold else def.color
	local ult = player:GetAttribute("Ult") or 0
	slots[3].shade.Size = U(1, 1 - ult / 100)
	slots[3].label.Text = if ult >= 100 then def.ultimate.name else def.ultimate.name .. "  " .. math.floor(ult) .. "%"
	slots[3].stroke.Color = if ult >= 100 then UI.gold else UI.line
	local stats = player:FindFirstChild("leaderstats")
	goldText.Text = (if stats and stats:FindFirstChild("Berries") then stats.Berries.Value else 0) .. " Berries"
	crewText.Text = def.name .. ", " .. Characters.FactionById[def.faction].name
	dropButton.Visible = char:GetAttribute("Carrying") == true

	local ship = Hud.myShip()
	shipBox.Visible = ship ~= nil
	if ship then
		local water, leaks, sail = ship:GetAttribute("Water") or 0, ship:GetAttribute("Leaks") or 0, ship:GetAttribute("Sail") or 0
		shipName.Text = ship:GetAttribute("DisplayName") or ""
		waterText.Text = "Water " .. water .. "%   " .. (if leaks > 0 then leaks .. " leaks!" else "No leaks")
		waterText.TextColor3 = if leaks > 0 or water > 40 then UI.coral else UI.paper
		waterFill.Size = U(water / 100, 1)
		sailText.Text = if ship:GetAttribute("Anchored") then "Anchor is down" else "Sail " .. sail .. "%   Speed " .. (ship:GetAttribute("Speed") or 0)
		sailFill.Size = U(sail / 100, 1)
		local look = ship.PrimaryPart.CFrame.LookVector
		local w = workspace:GetAttribute("Wind") or 0
		local d = look:Dot(Vector3.new(-math.sin(w), 0, -math.cos(w)))
		windText.Text = if d > 0.4 then "Wind behind you" elseif d < -0.4 then "Sailing into the wind" else "Wind across the deck"
	end
	local shipPos = ship and ship.PrimaryPart.Position
	markShip(if shipPos and (shipPos - root.Position).Magnitude > 60 then shipPos + Vector3.new(0, 48, 0) else nil, "Your ship")

	local voyage = RS.Voyages:FindFirstChild(player:GetAttribute("Crew") or "")
	local target = voyage and voyage:GetAttribute("Target")
	local home = root.Position.Magnitude
	markHome(if home > 250 then Vector3.new(0, 60, 0) else nil, "Lanternfall  " .. math.floor(home))
	if char:GetAttribute("Carrying") then
		goal.Text = if home < Config.SAFE_RADIUS then "Sell it to the Chest Merchant" else "Get the chest aboard and sail to Lanternfall"
	elseif target then
		goal.Text = "Dig on " .. voyage:GetAttribute("Island") .. "  (" .. (voyage:GetAttribute("Digs") or 0) .. "/4)"
	else
		goal.Text = "Take a voyage from the board at Lanternfall"
	end
	markTarget(target and target + Vector3.new(0, 14, 0), target and "X  " .. math.floor((target - root.Position).Magnitude))

	if map.Visible then
		cross.Visible = target ~= nil
		if target then
			cross.Position = toMap(target.X, target.Z)
		end
		me.Position = toMap(root.Position.X, root.Position.Z)
		me.Rotation = math.deg(math.atan2(root.CFrame.LookVector.X, -root.CFrame.LookVector.Z))
		for m, d in shipDots do
			if not m.Parent then
				d:Destroy()
				shipDots[m] = nil
			end
		end
		for _, m in workspace.Ships:GetChildren() do
			if m.PrimaryPart then
				local f = Characters.FactionById[m:GetAttribute("Faction") or ""]
				shipDots[m] = shipDots[m] or dot(12, if f then f.color else Color3.fromRGB(40, 160, 140), 4)
				shipDots[m].Position = toMap(m.PrimaryPart.Position.X, m.PrimaryPart.Position.Z)
			end
		end
	end

	if shop.Visible then
		for key, b in buyButtons do
			local up = Config.Upgrades[key]
			local level = voyage and voyage:GetAttribute(key) or 0
			b.Text = if level >= up.max then "Maxed" else "Lv " .. level + 1 .. ": " .. up.cost * (level + 1) .. " B"
		end
	end

	local st = player:GetAttribute("Station")
	leave.Visible = st ~= nil
	station.Text = if st == "Helm" then "A / D steer    W / S raise or lower sail" elseif st == "Cannon" then "Aim with the camera, click to fire" else ""
end

return Hud
