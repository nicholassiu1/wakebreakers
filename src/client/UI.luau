-- Small helpers so the screens read as layout, not boilerplate.
local UI = {}
local rgb = Color3.fromRGB
UI.ink = rgb(16, 30, 42)
UI.panel = rgb(24, 46, 60)
UI.line = rgb(70, 112, 122)
UI.paper = rgb(248, 236, 208)
UI.dim = rgb(164, 186, 188)
UI.coral = rgb(244, 106, 78)
UI.gold = rgb(250, 200, 92)
UI.sea = rgb(74, 206, 196)
UI.title = Enum.Font.FredokaOne
UI.body = Enum.Font.GothamMedium

function UI.new(class: string, props, parent: Instance?): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, val in props do
		o[k] = val
	end
	o.Parent = parent
	return o
end

function UI.frame(props, parent)
	props.BackgroundColor3 = props.BackgroundColor3 or UI.panel
	return UI.new("Frame", props, parent)
end

function UI.round(o, px, stroke: Color3?)
	UI.new("UICorner", { CornerRadius = UDim.new(0, px) }, o)
	if stroke then
		return UI.new("UIStroke", { Color = stroke, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	end
	return nil
end

function UI.text(text, size, props, parent)
	props.Text = text
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or UI.body
	props.TextColor3 = props.TextColor3 or UI.paper
	props.TextScaled = true
	props.TextWrapped = true
	local l = UI.new(props.Class or "TextLabel", (function()
		props.Class = nil
		return props
	end)(), parent)
	UI.new("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 8 }, l)
	return l
end

function UI.button(text, size, props, parent)
	props.Class = "TextButton"
	props.BackgroundTransparency = 0
	props.BackgroundColor3 = props.BackgroundColor3 or UI.coral
	props.Font = props.Font or UI.title
	props.AutoButtonColor = true
	local b = UI.text(text, size, props, parent)
	UI.round(b, 10)
	return b
end

return UI
