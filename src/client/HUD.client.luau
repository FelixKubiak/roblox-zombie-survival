--[[
	HUD : interface du joueur, construite par code (style post-apo sombre, voir Theme).
	Elle ne fait que LIRE l'état répliqué par le serveur :
	  - attributs de ReplicatedStorage : Phase, Wave, ZombiesLeft, PhaseEndsAt, WavesCleared, BestWaves
	  - attributs de chaque Player : State, Kills, DownEndsAt, ReviveProgress
	Elle ne décide jamais de rien : aucune triche possible côté interface.
	Les effets (flash rouge quand on est touché, sons) sont purement visuels et locaux.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Theme = require(ReplicatedStorage:WaitForChild("Theme"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local create, label, panel = Theme.create, Theme.label, Theme.panel

local STATE_TEXT = { Alive = "en vie", Down = "À TERRE", Dead = "mort" }
local STATE_COLOR = {
	Alive = Theme.Good,
	Down = Theme.Warn,
	Dead = Theme.Bad,
}

local gui = create("ScreenGui", { Name = "HUD", ResetOnSpawn = false }, playerGui)

---------------------------------------------------------------------
-- Effets plein écran : flash rouge quand on est touché, bord rouge quand la vie est basse
---------------------------------------------------------------------

local hurtFlash = create("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(190, 20, 20),
	BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
}, gui)
local lowHealth = create("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(120, 0, 0),
	BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
}, gui)

---------------------------------------------------------------------
-- Haut : vague + information
---------------------------------------------------------------------

local waveCard = panel({
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(380, 70),
}, gui)
local waveLabel = label({
	Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 40), TextSize = 34, Text = "",
	Font = Theme.TitleFont,
}, waveCard)
local infoLabel = label({
	Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 24), TextSize = 18, Text = "",
	TextColor3 = Theme.Muted,
}, waveCard)

---------------------------------------------------------------------
-- Haut gauche : équipe
---------------------------------------------------------------------

local teamPanel = panel({
	Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(280, 0), AutomaticSize = Enum.AutomaticSize.Y,
}, gui)
create("UIPadding", {
	PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
}, teamPanel)
create("UIListLayout", { Padding = UDim.new(0, 3) }, teamPanel)
label({
	Size = UDim2.new(1, 0, 0, 20), TextSize = 16, Text = "ÉQUIPE", Font = Theme.TitleFont,
	TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Left,
}, teamPanel)
local teamLabels = {}

---------------------------------------------------------------------
-- Bas gauche : barre de vie (avec une traînée qui montre les dégâts qu'on vient de prendre)
---------------------------------------------------------------------

local healthCard = panel({
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -20), Size = UDim2.fromOffset(340, 62),
}, gui)
label({
	Position = UDim2.fromOffset(14, 4), Size = UDim2.fromOffset(60, 20), TextSize = 16, Text = "VIE",
	Font = Theme.TitleFont, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Left,
}, healthCard)
local healthText = label({
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(160, 26),
	TextSize = 22, Text = "", Font = Theme.TitleFont, TextXAlignment = Enum.TextXAlignment.Right,
}, healthCard)
local healthBack = create("Frame", {
	Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 20), BackgroundColor3 = Color3.fromRGB(10, 10, 12),
	BorderSizePixel = 0,
}, healthCard)
create("UICorner", { CornerRadius = UDim.new(0, 5) }, healthBack)
local healthTrail = create("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(240, 240, 240), BackgroundTransparency = 0.35, BorderSizePixel = 0,
}, healthBack)
create("UICorner", { CornerRadius = UDim.new(0, 5) }, healthTrail)
local healthFill = create("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Good, BorderSizePixel = 0,
}, healthBack)
create("UICorner", { CornerRadius = UDim.new(0, 5) }, healthFill)
create("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)),
}, healthFill)

---------------------------------------------------------------------
-- Annonce de vague (grand texte qui s'efface)
---------------------------------------------------------------------

local announce = label({
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3),
	Size = UDim2.fromOffset(700, 100), TextSize = 80, Text = "", TextTransparency = 1, TextStrokeTransparency = 1,
	Font = Theme.TitleFont, TextColor3 = Theme.Accent,
}, gui)

---------------------------------------------------------------------
-- Joueur à terre, joueur mort, défaite d'équipe
---------------------------------------------------------------------

local downOverlay = create("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(110, 0, 0),
	BackgroundTransparency = 0.6, BorderSizePixel = 0, Visible = false,
}, gui)
local downTitle = label({
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4),
	Size = UDim2.fromOffset(800, 80), TextSize = 64, Text = "À TERRE", Font = Theme.TitleFont, TextColor3 = Theme.Bad,
}, downOverlay)
local downText = label({
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(800, 60), TextSize = 22, Text = "",
}, downOverlay)
local reviveBack = panel({
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromOffset(380, 20),
}, downOverlay)
local reviveFill = create("Frame", {
	Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(90, 210, 255), BorderSizePixel = 0,
}, reviveBack)
create("UICorner", { CornerRadius = UDim.new(0, 8) }, reviveFill)

local deadBanner = panel({
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(560, 46), Visible = false,
}, gui)
label({
	Size = UDim2.fromScale(1, 1), TextSize = 20, Text = "Vous êtes mort. La partie continue sans vous…",
	TextColor3 = Theme.Bad,
}, deadBanner)

local gameOver = create("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false,
}, gui)
local gameOverCard = panel({
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 300),
}, gameOver)
label({
	Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 60), TextSize = 50, Text = "ÉQUIPE ÉLIMINÉE",
	Font = Theme.TitleFont, TextColor3 = Theme.Bad,
}, gameOverCard)
local gameOverText = label({
	Position = UDim2.fromOffset(0, 90), Size = UDim2.new(1, 0, 0, 190), TextSize = 24, Text = "",
}, gameOverCard)

---------------------------------------------------------------------

local function showAnnounce(text)
	announce.Text = text
	announce.TextSize = 110
	announce.TextTransparency = 0
	announce.TextStrokeTransparency = 0.3
	TweenService:Create(announce, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { TextSize = 80 }):Play()
	task.delay(1.2, function()
		TweenService:Create(announce, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
	end)
end

ReplicatedStorage:GetAttributeChangedSignal("Wave"):Connect(function()
	local wave = ReplicatedStorage:GetAttribute("Wave") or 0
	if wave > 0 then
		showAnnounce("VAGUE " .. wave)
		Sfx.play("WaveStart")
	end
end)
ReplicatedStorage:GetAttributeChangedSignal("WavesCleared"):Connect(function()
	if (ReplicatedStorage:GetAttribute("WavesCleared") or 0) > 0 then
		Sfx.play("WaveClear")
	end
end)

local function refreshTeam()
	for other, row in teamLabels do
		if not other.Parent then
			row:Destroy()
			teamLabels[other] = nil
		end
	end
	for _, other in Players:GetPlayers() do
		local row = teamLabels[other]
		if not row then
			row = label({
				Size = UDim2.new(1, 0, 0, 24), TextSize = 17,
				TextXAlignment = Enum.TextXAlignment.Left, Text = "",
			}, teamPanel)
			teamLabels[other] = row
		end
		local state = other:GetAttribute("State") or "Dead"
		row.Text = string.format("● %s  —  %s  —  %d kills", other.DisplayName, STATE_TEXT[state] or state, other:GetAttribute("Kills") or 0)
		row.TextColor3 = STATE_COLOR[state] or Theme.Text
	end
end

local lastHealth
local trailRatio = 1

local function refreshHealth(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.MaxHealth > 0 then
		local health = humanoid.Health
		local ratio = math.clamp(health / humanoid.MaxHealth, 0, 1)

		-- Touché : flash rouge + bruit (seulement quand la vie baisse)
		if lastHealth and health < lastHealth - 0.5 and health > 0 then
			hurtFlash.BackgroundTransparency = 0.55
			TweenService:Create(hurtFlash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			Sfx.play("PlayerHurt")
		end
		lastHealth = health

		trailRatio = math.max(ratio, trailRatio - dt * 0.4)
		healthFill.Size = UDim2.fromScale(ratio, 1)
		healthTrail.Size = UDim2.fromScale(trailRatio, 1)
		healthFill.BackgroundColor3 = Color3.fromRGB(220 * (1 - ratio) + 50, 190 * ratio + 30, 60)
		healthText.Text = string.format("%d / %d", math.ceil(health), humanoid.MaxHealth)

		-- Vie basse : le bord de l'écran pulse en rouge
		if ratio < 0.3 and ratio > 0 then
			lowHealth.BackgroundTransparency = 0.82 + math.sin(os.clock() * 6) * 0.08
		else
			lowHealth.BackgroundTransparency = 1
		end
	else
		lastHealth = nil
		trailRatio = 0
		healthFill.Size = UDim2.fromScale(0, 1)
		healthTrail.Size = UDim2.fromScale(0, 1)
		healthText.Text = ""
		lowHealth.BackgroundTransparency = 1
	end
end

local lastTeamRefresh = 0

RunService.Heartbeat:Connect(function(dt)
	local now = Workspace:GetServerTimeNow()
	local phase = ReplicatedStorage:GetAttribute("Phase") or "Lobby"
	local wave = ReplicatedStorage:GetAttribute("Wave") or 0
	local endsAt = ReplicatedStorage:GetAttribute("PhaseEndsAt") or 0
	local state = player:GetAttribute("State") or "Dead"

	-- Vague + information
	if phase == "Wave" then
		waveLabel.Text = "VAGUE " .. wave
		waveLabel.TextColor3 = Theme.Text
		infoLabel.Text = "Zombies restants : " .. (ReplicatedStorage:GetAttribute("ZombiesLeft") or 0)
	elseif phase == "Intermission" then
		if wave == 0 then
			-- Tout début de partie : aucun texte, la vague 1 arrive d'elle-même
			waveLabel.Text = ""
			infoLabel.Text = ""
		else
			waveLabel.Text = "VAGUE " .. wave .. " TERMINÉE"
			waveLabel.TextColor3 = Theme.Good
			infoLabel.Text = string.format("Prochaine vague dans %d s", math.max(0, math.ceil(endsAt - now)))
		end
	elseif phase == "GameOver" then
		waveLabel.Text = ""
		infoLabel.Text = ""
	else
		waveLabel.Text = ""
		infoLabel.Text = "En attente de joueurs…"
	end
	waveCard.Visible = waveLabel.Text ~= "" or infoLabel.Text ~= ""

	-- À terre
	downOverlay.Visible = (state == "Down") and phase ~= "GameOver"
	if downOverlay.Visible then
		local remaining = math.max(0, math.ceil((player:GetAttribute("DownEndsAt") or now) - now))
		downText.Text = string.format("Un coéquipier doit rester près de vous — saignement : %d s", remaining)
		reviveFill.Size = UDim2.fromScale(player:GetAttribute("ReviveProgress") or 0, 1)
	end

	deadBanner.Visible = (state == "Dead") and phase ~= "GameOver" and phase ~= "Lobby"

	-- Défaite d'équipe
	gameOver.Visible = (phase == "GameOver")
	if gameOver.Visible then
		gameOverText.Text = string.format(
			"Vagues survécues : %d\nRecord de la session : %d\n\nNouvelle partie dans %d s",
			ReplicatedStorage:GetAttribute("WavesCleared") or 0,
			ReplicatedStorage:GetAttribute("BestWaves") or 0,
			math.max(0, math.ceil(endsAt - now))
		)
	end

	refreshHealth(dt)
	if os.clock() - lastTeamRefresh > 0.3 then
		lastTeamRefresh = os.clock()
		refreshTeam()
	end
end)
