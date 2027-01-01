--[[
	Theme : couleurs, polices et petits outils de construction d'interface,
	partagés par le HUD et la boutique pour que tout ait le même style (post-apo sombre).
]]

local Theme = {}

Theme.Panel = Color3.fromRGB(22, 23, 29)
Theme.PanelLight = Color3.fromRGB(38, 40, 50)
Theme.Stroke = Color3.fromRGB(86, 88, 104)
Theme.Accent = Color3.fromRGB(214, 72, 50)
Theme.Gold = Color3.fromRGB(244, 196, 84)
Theme.Good = Color3.fromRGB(108, 200, 112)
Theme.Warn = Color3.fromRGB(240, 170, 60)
Theme.Bad = Color3.fromRGB(224, 76, 64)
Theme.Text = Color3.fromRGB(238, 238, 240)
Theme.Muted = Color3.fromRGB(160, 162, 174)

Theme.TitleFont = Enum.Font.Oswald
Theme.BodyFont = Enum.Font.GothamBold

function Theme.create(className, props, parent)
	local instance = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

-- Texte sur fond transparent, avec un léger contour pour rester lisible sur la scène
function Theme.label(props, parent)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Theme.BodyFont
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.TextStrokeTransparency = props.TextStrokeTransparency or 0.5
	return Theme.create("TextLabel", props, parent)
end

-- Cadre sombre arrondi avec un fin contour
function Theme.panel(props, parent)
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.Panel
	props.BackgroundTransparency = props.BackgroundTransparency or 0.15
	props.BorderSizePixel = 0
	local frame = Theme.create("Frame", props, parent)
	Theme.create("UICorner", { CornerRadius = UDim.new(0, 8) }, frame)
	Theme.create("UIStroke", { Color = Theme.Stroke, Thickness = 1.5, Transparency = 0.35 }, frame)
	return frame
end

function Theme.button(props, parent)
	props.Font = props.Font or Theme.BodyFont
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.BorderSizePixel = 0
	props.AutoButtonColor = true
	local button = Theme.create("TextButton", props, parent)
	Theme.create("UICorner", { CornerRadius = UDim.new(0, 6) }, button)
	return button
end

return Theme
