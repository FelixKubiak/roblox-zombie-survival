--[[
	ShopClient : argent, ressources, inventaire et boutique (touche B), construits par code.
	Comme le HUD, il ne fait que LIRE l'état répliqué par le serveur :
	  - attributs du Player : Money, Inventory
	  - attributs de ReplicatedStorage : Res_<ressource> (stock commun), Base_<amélioration> (niveaux)
	et il envoie seulement des identifiants (texte) au serveur, qui vérifie tout (voir Shop).
	Un bouton grisé n'est qu'une aide visuelle : le serveur refuse de toute façon un achat invalide.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemUtil = require(ReplicatedStorage:WaitForChild("ItemUtil"))
local Theme = require(ReplicatedStorage:WaitForChild("Theme"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyRemote = remotes:WaitForChild("BuyItem")
local useRemote = remotes:WaitForChild("UseItem")
local upgradeRemote = remotes:WaitForChild("UpgradeBase")
local noticeRemote = remotes:WaitForChild("Notice")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GOLD = Theme.Gold
local OK_COLOR = Color3.fromRGB(58, 122, 68)
local OFF_COLOR = Color3.fromRGB(58, 58, 66)
local LACK_TEXT = Theme.Bad

local create, label, button = Theme.create, Theme.label, Theme.button

local gui = create("ScreenGui", { Name = "ShopHUD", ResetOnSpawn = false, DisplayOrder = 5 }, playerGui) -- au-dessus du HUD

---------------------------------------------------------------------
-- Panneau permanent (haut droite) : argent, ressources, inventaire
---------------------------------------------------------------------

local infoPanel = Theme.panel({
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 16),
	Size = UDim2.fromOffset(250, 0), AutomaticSize = Enum.AutomaticSize.Y,
}, gui)
create("UIPadding", {
	PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
}, infoPanel)
create("UIListLayout", { Padding = UDim.new(0, 2), HorizontalAlignment = Enum.HorizontalAlignment.Right }, infoPanel)

local moneyLabel = label({
	Size = UDim2.new(1, 0, 0, 34), TextSize = 30, TextColor3 = GOLD, Font = Theme.TitleFont,
	TextXAlignment = Enum.TextXAlignment.Right,
}, infoPanel)
local resourceLabels = {}
for _, id in Config.Resources.Order do
	resourceLabels[id] = label({
		Size = UDim2.new(1, 0, 0, 20), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right,
	}, infoPanel)
end
local slotsLabel = label({ Size = UDim2.new(1, 0, 0, 20), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right }, infoPanel)
local hintLabel = label({
	Size = UDim2.new(1, 0, 0, 20), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right,
	Text = "[B] Boutique   [H] Trousse de soins", TextColor3 = Color3.fromRGB(200, 200, 200),
}, infoPanel)

-- Message du serveur (ex. « Inventaire plein »)
local noticeLabel = label({
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70),
	Size = UDim2.fromOffset(600, 32), TextSize = 22, Text = "", TextTransparency = 1, TextStrokeTransparency = 1,
	TextColor3 = Color3.fromRGB(255, 170, 120),
}, gui)

local function showNotice(text)
	noticeLabel.Text = text
	noticeLabel.TextTransparency = 0
	noticeLabel.TextStrokeTransparency = 0.5
	TweenService:Create(noticeLabel, TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
end
noticeRemote.OnClientEvent:Connect(function(text)
	showNotice(text)
	Sfx.play("Deny")
end)

---------------------------------------------------------------------
-- Boutique (touche B)
---------------------------------------------------------------------

local panel = Theme.panel({
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(640, 520), BackgroundTransparency = 0.05, Visible = false, Active = true,
}, gui)
label({
	Size = UDim2.new(1, -60, 0, 40), Position = UDim2.fromOffset(16, 6), TextSize = 32, Font = Theme.TitleFont,
	Text = "BOUTIQUE ET BASE", TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local closeButton = button({
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(36, 30),
	Text = "X", TextSize = 18, BackgroundColor3 = Color3.fromRGB(150, 60, 60),
}, panel)

local list = create("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 52), Size = UDim2.new(1, -24, 1, -64), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)
create("UIListLayout", { Padding = UDim.new(0, 6) }, list)

local function sectionTitle(text)
	label({
		Size = UDim2.new(1, 0, 0, 30), TextSize = 22, Text = text, TextColor3 = GOLD, Font = Theme.TitleFont,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, list)
end

local function makeRow()
	local row = create("Frame", {
		Size = UDim2.new(1, -8, 0, 62), BackgroundColor3 = Theme.PanelLight, BorderSizePixel = 0,
	}, list)
	create("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
	create("UIStroke", { Color = Theme.Stroke, Thickness = 1, Transparency = 0.6 }, row)
	return row
end

local itemRows = {} -- [itemId] = { name, cost, buy, use }
sectionTitle("Équipement")
for _, id in Config.ItemOrder do
	local item = Config.Items[id]
	local row = makeRow()
	local name = label({
		Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -250, 0, 24), TextSize = 18,
		Text = item.Name, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	label({
		Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -250, 0, 30), TextSize = 13,
		Text = item.Info, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
		TextColor3 = Color3.fromRGB(190, 190, 190), TextYAlignment = Enum.TextYAlignment.Top,
	}, row)
	local cost = label({
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -130, 0, 4), Size = UDim2.fromOffset(100, 24),
		TextSize = 18, TextColor3 = GOLD, Text = item.Price .. " $", TextXAlignment = Enum.TextXAlignment.Right,
	}, row)
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(110, 40),
		TextSize = 16, Text = "Acheter", BackgroundColor3 = OK_COLOR,
	}, row)
	buy.Activated:Connect(function()
		buyRemote:FireServer(id)
	end)
	local use
	if item.Kind == "Consumable" then
		use = button({
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -130, 0, 32), Size = UDim2.fromOffset(100, 24),
			TextSize = 14, Text = "Utiliser", BackgroundColor3 = Color3.fromRGB(60, 110, 170),
		}, row)
		use.Activated:Connect(function()
			useRemote:FireServer(id)
		end)
	end
	itemRows[id] = { name = name, cost = cost, buy = buy, use = use }
end

local upgradeRows = {} -- [upgradeId] = { name, info, cost, buy }
sectionTitle("Améliorations de la base (argent du joueur + ressources de l'équipe)")
for _, id in Config.Base.Order do
	local def = Config.Base.Upgrades[id]
	local row = makeRow()
	local name = label({
		Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -150, 0, 24), TextSize = 18,
		Text = def.Name, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	label({
		Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -150, 0, 16), TextSize = 13,
		Text = def.Info, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(190, 190, 190),
	}, row)
	local cost = label({
		Position = UDim2.fromOffset(10, 44), Size = UDim2.new(1, -150, 0, 16), TextSize = 13,
		Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD,
	}, row)
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(110, 40),
		TextSize = 16, Text = "Améliorer", BackgroundColor3 = OK_COLOR,
	}, row)
	buy.Activated:Connect(function()
		upgradeRemote:FireServer(id)
	end)
	upgradeRows[id] = { name = name, cost = cost, buy = buy }
end

local function setEnabled(btn, enabled)
	btn.BackgroundColor3 = enabled and OK_COLOR or OFF_COLOR
	btn.TextTransparency = enabled and 0 or 0.4
end

local function togglePanel(visible)
	if visible == nil then
		visible = not panel.Visible
	end
	panel.Visible = visible
	Sfx.play("Click")
end
closeButton.Activated:Connect(function()
	togglePanel(false)
end)

local openButton = button({
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -20), Size = UDim2.fromOffset(150, 36),
	TextSize = 16, Text = "Boutique [B]", BackgroundColor3 = Color3.fromRGB(50, 50, 65),
}, gui)
openButton.Activated:Connect(function()
	togglePanel()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.B then
		togglePanel()
	elseif input.KeyCode == Enum.KeyCode.H then
		useRemote:FireServer("Medkit")
	end
end)

---------------------------------------------------------------------
-- Mise à jour de l'affichage (lecture des attributs répliqués)
---------------------------------------------------------------------

local function getResource(id)
	return ReplicatedStorage:GetAttribute("Res_" .. id) or 0
end

local function canAfford(money, cost)
	if cost.Money and cost.Money > money then
		return false
	end
	for _, id in Config.Resources.Order do
		if cost[id] and cost[id] > getResource(id) then
			return false
		end
	end
	return true
end

local function refresh()
	local money = player:GetAttribute("Money") or 0
	local inventory = ItemUtil.parse(player:GetAttribute("Inventory"))
	local capacity = Config.Inventory.BaseCapacity
		+ (ReplicatedStorage:GetAttribute("Base_Storage") or 0) * Config.Base.Upgrades.Storage.SlotsPerLevel

	moneyLabel.Text = money .. " $"
	for _, id in Config.Resources.Order do
		resourceLabels[id].Text = string.format("%s : %d", Config.Resources[id].Name, getResource(id))
	end
	slotsLabel.Text = string.format("Inventaire : %d / %d", #inventory, capacity)

	if not panel.Visible then
		return
	end

	for id, row in itemRows do
		local item = Config.Items[id]
		local entry = ItemUtil.find(inventory, id)
		local count = entry and entry.count or 0
		local full = (item.Kind == "Consumable") and count >= item.MaxStack
		local owned = (item.Kind ~= "Consumable") and count > 0
		local enough = money >= item.Price

		if owned then
			row.buy.Text = "Possédé"
		elseif full then
			row.buy.Text = "Maximum"
		elseif item.Kind == "Consumable" then
			row.buy.Text = string.format("Acheter (%d/%d)", count, item.MaxStack)
		else
			row.buy.Text = "Acheter"
		end
		setEnabled(row.buy, not owned and not full and enough)
		row.cost.TextColor3 = enough and GOLD or LACK_TEXT
		if row.use then
			row.use.Text = string.format("Utiliser (%d)", count)
			setEnabled(row.use, count > 0)
		end
	end

	for id, row in upgradeRows do
		local def = Config.Base.Upgrades[id]
		local level = ReplicatedStorage:GetAttribute("Base_" .. id) or 0
		local nextCost = def.Levels[level + 1]
		row.name.Text = string.format("%s — niveau %d / %d", def.Name, level, #def.Levels)
		if nextCost then
			row.cost.Text = "Prochain niveau : " .. ItemUtil.costText(Config, nextCost)
			local affordable = canAfford(money, nextCost)
			row.cost.TextColor3 = affordable and GOLD or LACK_TEXT
			row.buy.Text = "Améliorer"
			setEnabled(row.buy, affordable)
		else
			row.cost.Text = "Niveau maximum atteint"
			row.cost.TextColor3 = Color3.fromRGB(150, 220, 150)
			row.buy.Text = "Maximum"
			setEnabled(row.buy, false)
		end
	end
end

-- Sons : achat réussi, soin utilisé, amélioration de la base (on compare avec l'état précédent)
local function countOf(list, id)
	local entry = ItemUtil.find(list, id)
	return entry and entry.count or 0
end
local previousInventory = ItemUtil.parse(player:GetAttribute("Inventory"))
player:GetAttributeChangedSignal("Inventory"):Connect(function()
	local current = ItemUtil.parse(player:GetAttribute("Inventory"))
	for id, item in Config.Items do
		local before, after = countOf(previousInventory, id), countOf(current, id)
		if after > before and not item.Starter then
			Sfx.play("Buy")
		elseif item.Kind == "Consumable" and after == before - 1 then
			Sfx.play("Heal")
		end
	end
	previousInventory = current
end)
for _, id in Config.Base.Order do
	ReplicatedStorage:GetAttributeChangedSignal("Base_" .. id):Connect(function()
		if (ReplicatedStorage:GetAttribute("Base_" .. id) or 0) > 0 then
			Sfx.play("Upgrade")
		end
	end)
end

local lastRefresh = 0
RunService.Heartbeat:Connect(function()
	if os.clock() - lastRefresh > 0.15 then
		lastRefresh = os.clock()
		refresh()
	end
end)
