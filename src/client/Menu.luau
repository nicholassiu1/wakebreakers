-- Character select: four crews across the left, the chosen sailor on the right.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Characters = require(RS.Shared.Characters)
local Config = require(RS.Shared.Config)
local Costume = require(RS.Shared.Costume)
local UI = require(script.Parent.UI)

local Menu = { open = false }
local player = Players.LocalPlayer
local gui = UI.new("ScreenGui", { Name = "Menu", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 10, Enabled = false }, player:WaitForChild("PlayerGui"))
local cards = {}
local selected = Characters.List[1].id
local U = UDim2.fromScale

local function viewport(id, props, parent, distance)
	local vp = UI.new("ViewportFrame", props, parent)
	vp.Ambient = Color3.fromRGB(170, 160, 180)
	vp.LightColor = Color3.fromRGB(255, 240, 220)
	vp.LightDirection = Vector3.new(-1, -1.2, 1)
	local model = Costume.dummy(id)
	model.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(3.4, 4.4, -distance), Vector3.new(0, if distance > 10 then 3.2 else 4.2, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp, model
end

UI.frame({ Size = U(1, 1), BackgroundColor3 = UI.ink, BackgroundTransparency = 0.25 }, gui)
UI.text("WAKEBREAKERS", 54, { Size = U(0.6, 0.08), Position = U(0.03, 0.035), Font = UI.title, TextXAlignment = Enum.TextXAlignment.Left }, gui)
UI.text("Pick a crew. Find the X. Get the chest home before someone else does.", 18, { Size = U(0.6, 0.035), Position = U(0.03, 0.115), TextColor3 = UI.dim, TextXAlignment = Enum.TextXAlignment.Left }, gui)

local detail = UI.frame({ Size = U(0.3, 0.88), Position = U(0.675, 0.06) }, gui)
UI.round(detail, 16, UI.line)
local bigView: any, bigModel: any = nil, nil
local nameText = UI.text("", 34, { Size = U(0.9, 0.055), Position = U(0.05, 0.275), Font = UI.title }, detail)
local titleText = UI.text("", 18, { Size = U(0.9, 0.04), Position = U(0.05, 0.328), TextColor3 = UI.gold }, detail)
local statText = UI.text("", 16, { Size = U(0.9, 0.03), Position = U(0.05, 0.368), TextColor3 = UI.dim }, detail)
local abilityText = {}
for i = 1, 5 do
	local box = UI.frame({ Size = U(0.9, 0.087), Position = U(0.05, 0.405 + (i - 1) * 0.093), BackgroundColor3 = UI.ink }, detail)
	UI.round(box, 10)
	abilityText[i] = {
		UI.text("", 19, { Size = U(0.92, 0.36), Position = U(0.04, 0.08), Font = UI.title, TextXAlignment = Enum.TextXAlignment.Left }, box),
		UI.text("", 15, { Size = U(0.92, 0.46), Position = U(0.04, 0.46), TextColor3 = UI.dim, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, box),
	}
end
local go = UI.button("Set sail", 26, { Size = U(0.9, 0.085), Position = U(0.05, 0.875) }, detail)
local purse = UI.text("", 22, { Size = U(0.25, 0.05), Position = U(0.42, 0.05), Font = UI.title, TextColor3 = UI.gold, TextXAlignment = Enum.TextXAlignment.Right }, gui)
local errorText = UI.text("", 15, { Size = U(0.9, 0.03), Position = U(0.05, 0.962), TextColor3 = UI.gold }, detail)

-- What this character still costs us; 0 when it is ours.
local function price(def)
	return if player:GetAttribute("Owns_" .. def.id) then 0 else Config.Unlocks[def.tier]
end

local function berries()
	local stats = player:FindFirstChild("leaderstats")
	local b = stats and stats:FindFirstChild("Berries")
	return if b then b.Value else 0
end

local function goText()
	local cost = price(Characters.ById[selected])
	return if cost > 0 then "Unlock for " .. cost .. " Berries" else "Set sail"
end

local function refresh()
	local def = Characters.ById[selected]
	nameText.Text = def.name
	titleText.Text = def.title .. "  /  " .. Characters.FactionById[def.faction].name
	statText.Text = def.health .. " health   " .. def.speed .. " speed   " .. def.basic.damage .. " attack"
	go.Text = goText()
	purse.Text = berries() .. " Berries"
	local q, r = def.abilities[1], def.abilities[2]
	for i, row in {
		{ "Passive  " .. def.passive.name, def.passive.desc },
		{ "Click  " .. def.basic.name, "Three hits, then the finisher: " .. def.finisher.name .. "." },
		{ "Q  " .. q.name .. "  (" .. q.cd .. "s)", q.desc },
		{ "R  " .. r.name .. "  (" .. r.cd .. "s)", r.desc },
		{ "F  " .. def.ultimate.name .. "  (ultimate)", def.ultimate.desc },
	} do
		abilityText[i][1].Text, abilityText[i][2].Text = row[1], row[2]
		abilityText[i][1].TextColor3 = def.color
	end
	if bigView then
		bigView:Destroy()
	end
	bigView, bigModel = viewport(selected, { Size = U(1, 0.27), BackgroundTransparency = 1 }, detail, 15)
	for id, c in cards do
		c.stroke.Color = if id == selected then UI.gold else UI.line
		local cost = price(Characters.ById[id])
		c.label.Text = if cost > 0 then cost .. " Berries" else Characters.ById[id].name
		c.label.TextColor3 = if cost > 0 then UI.gold else UI.paper
		c.view.ImageTransparency = if cost > 0 then 0.5 else 0
	end
end

for i, f in Characters.Factions do
	local col = UI.frame({ Size = U(0.15, 0.77), Position = U(0.03 + (i - 1) * 0.16, 0.17), BackgroundTransparency = 0.1 }, gui)
	UI.round(col, 14)
	local band = UI.frame({ Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = f.color }, col)
	UI.round(band, 14)
	UI.text(f.name, 21, { Size = U(0.9, 0.055), Position = U(0.05, 0.02), Font = UI.title, TextColor3 = f.color }, col)
	UI.text(f.tag, 14, { Size = U(0.9, 0.03), Position = U(0.05, 0.075), TextColor3 = UI.dim }, col)
	local n = 0
	for _, def in Characters.List do
		if def.faction == f.id then
			local b = UI.new("TextButton", { Text = "", Size = U(0.88, 0.205), Position = U(0.06, 0.118 + n * 0.22), BackgroundColor3 = UI.ink, AutoButtonColor = true }, col)
			local stroke = UI.round(b, 10, UI.line)
			local vp = viewport(def.id, { Size = U(1, 0.78), BackgroundTransparency = 1 }, b, 9)
			local label = UI.text(def.name, 16, { Size = U(0.94, 0.2), Position = U(0.03, 0.78), Font = UI.title }, b)
			cards[def.id] = { stroke = stroke, label = label, view = vp }
			b.Activated:Connect(function()
				selected = def.id
				errorText.Text = ""
				refresh()
			end)
			n += 1
		end
	end
end

function Menu.show()
	Menu.open = true
	gui.Enabled = true
	refresh()
end

player.AttributeChanged:Connect(function(name)
	if Menu.open and name:sub(1, 5) == "Owns_" then -- a save loaded, or we just bought someone
		refresh()
	end
end)

go.Activated:Connect(function()
	if price(Characters.ById[selected]) > 0 then
		local ok, bought, why = pcall(function()
			return RS.Remotes.Unlock:InvokeServer(selected)
		end)
		errorText.Text = if not ok then "Could not reach the server" elseif bought then "Unlocked!" else why or ""
		refresh()
		return
	end
	go.Text = "Boarding..."
	local ok, success, why = pcall(function()
		return RS.Remotes.ChooseCharacter:InvokeServer(selected)
	end)
	go.Text = goText()
	if ok and success then
		Menu.open = false
		gui.Enabled = false
	else
		errorText.Text = if ok then why or "" else "Could not reach the server"
		refresh()
	end
end)

UI.new("TextButton", { Text = "X", Font = UI.title, TextSize = 22, TextColor3 = UI.paper, BackgroundColor3 = UI.ink, Size = UDim2.fromOffset(38, 38), Position = UDim2.new(1, -44, 0, 6) }, detail).Activated:Connect(function()
	if player.Character then
		Menu.open = false
		gui.Enabled = false
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if Menu.open and bigModel then
		bigModel:PivotTo(bigModel:GetPivot() * CFrame.Angles(0, dt * 0.6, 0))
	end
end)

return Menu
