--[[
	MapBuilder : construit le décor entièrement par code (sol, arbres morts, rochers, caisses,
	lampadaires, camp avec tentes et feu, voiture abandonnée, tombes, ambiance post-apocalyptique).

	Avantages : dépôt Git 100 % texte, décor reproductible (graine fixe)
	et aucun asset à créer à la main pendant la phase prototype.
	La vraie carte (forêt, bases, grottes...) viendra plus tard.
]]

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local MapBuilder = {}

local function addPart(parent, props)
	local part = Instance.new(props.ClassName or "Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		if key ~= "ClassName" then
			part[key] = value
		end
	end
	part.Parent = parent
	return part
end

-- Cylindre posé à plat (axe vertical) : size = (diamètre, hauteur)
local function addDisc(parent, props)
	local diameter, height = props.diameter, props.height
	local position = props.position
	props.diameter, props.height, props.position = nil, nil, nil
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(height, diameter, diameter)
	props.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	return addPart(parent, props)
end

local function randomOffset(rng, minRadius, maxRadius)
	local angle = rng:NextNumber(0, math.pi * 2)
	local radius = rng:NextNumber(minRadius, maxRadius)
	return Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end

---------------------------------------------------------------------
-- Éléments du décor
---------------------------------------------------------------------

-- Arbre mort : tronc évasé à la base, branches tordues avec des brindilles au bout
local function addDeadTree(parent, rng, position)
	local height = rng:NextNumber(12, 20)
	local trunkColor = Color3.fromRGB(rng:NextInteger(44, 56), rng:NextInteger(40, 46), rng:NextInteger(36, 42))
	addPart(parent, {
		Name = "Trunk",
		Size = Vector3.new(2.2, height, 2.2),
		CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, rng:NextNumber(-0.06, 0.06)),
		Color = trunkColor,
		Material = Enum.Material.Wood,
	})
	addPart(parent, {
		Name = "TrunkBase",
		Size = Vector3.new(3.4, 2.4, 3.4),
		Position = position + Vector3.new(0, 1.2, 0),
		Color = trunkColor,
		Material = Enum.Material.Wood,
	})
	for _ = 1, rng:NextInteger(3, 5) do
		local length = rng:NextNumber(5, 9)
		local y = rng:NextNumber(height * 0.45, height * 0.95)
		local base = CFrame.new(position + Vector3.new(0, y, 0))
			* CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.6, 1.1))
		addPart(parent, {
			Name = "Branch",
			Size = Vector3.new(0.8, length, 0.8),
			CFrame = base * CFrame.new(0, length / 2 - 0.5, 0),
			Color = trunkColor,
			Material = Enum.Material.Wood,
		})
		for _ = 1, 2 do
			local twig = rng:NextNumber(2.5, 4)
			addPart(parent, {
				Name = "Twig",
				Size = Vector3.new(0.4, twig, 0.4),
				CFrame = base * CFrame.new(0, length * rng:NextNumber(0.6, 1) - 0.5, 0)
					* CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-1, 1)) * CFrame.new(0, twig / 2, 0),
				Color = trunkColor,
				Material = Enum.Material.Wood,
			})
		end
	end
end

-- Buisson mort : quelques branches fines en éventail
local function addDeadBush(parent, rng, position)
	local color = Color3.fromRGB(rng:NextInteger(38, 48), rng:NextInteger(36, 42), rng:NextInteger(32, 38))
	for _ = 1, rng:NextInteger(5, 8) do
		local length = rng:NextNumber(2, 3.6)
		addPart(parent, {
			Name = "BushTwig",
			Size = Vector3.new(0.18, length, 0.18),
			CFrame = CFrame.new(position) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.2, 0.9))
				* CFrame.new(0, length / 2, 0),
			Color = color,
			Material = Enum.Material.Wood,
			CanCollide = false,
		})
	end
end

-- Tronc couché
local function addFallenLog(parent, rng, position)
	local length = rng:NextNumber(6, 10)
	addPart(parent, {
		Name = "FallenLog",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, 1.6, 1.6),
		CFrame = CFrame.new(position + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
		Color = Color3.fromRGB(46, 40, 36),
		Material = Enum.Material.Wood,
	})
end

-- Morceau de clôture cassée : poteaux, deux lisses, planches manquantes ou penchées
local function addFence(parent, rng, cframe)
	local wood = Color3.fromRGB(70, 64, 56)
	for i = -2, 2 do
		addPart(parent, {
			Name = "FencePost",
			Size = Vector3.new(0.5, 3.6, 0.5),
			CFrame = cframe * CFrame.new(i * 3, 1.8, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.1, 0.1)),
			Color = wood, Material = Enum.Material.Wood,
		})
	end
	for _, y in { 1.2, 2.6 } do
		if rng:NextNumber() > 0.25 then
			addPart(parent, {
				Name = "FenceRail",
				Size = Vector3.new(12, 0.35, 0.25),
				CFrame = cframe * CFrame.new(rng:NextNumber(-1, 1), y, 0.3) * CFrame.Angles(0, 0, rng:NextNumber(-0.12, 0.12)),
				Color = wood, Material = Enum.Material.WoodPlanks,
			})
		end
	end
end

local function addLampPost(parent, position, lights, broken)
	local facing = CFrame.new(position) * CFrame.Angles(0, math.atan2(position.X, position.Z), 0)
	addPart(parent, {
		Name = "LampPost",
		Size = Vector3.new(0.7, 11, 0.7),
		Position = position + Vector3.new(0, 5.5, 0),
		Color = Color3.fromRGB(34, 34, 38),
		Material = Enum.Material.Metal,
	})
	-- bras tourné vers le centre du camp, avec la lampe au bout
	addPart(parent, {
		Name = "LampArm",
		Size = Vector3.new(0.5, 0.5, 3.2),
		CFrame = facing * CFrame.new(0, 11.2, -1.4),
		Color = Color3.fromRGB(34, 34, 38),
		Material = Enum.Material.Metal,
	})
	addPart(parent, {
		Name = "LampShade",
		Size = Vector3.new(2.2, 0.5, 2.2),
		CFrame = facing * CFrame.new(0, 11.6, -3),
		Color = Color3.fromRGB(28, 28, 32),
		Material = Enum.Material.Metal,
	})
	local bulb = addPart(parent, {
		Name = "LampBulb",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.9, 0.9, 0.9),
		CFrame = facing * CFrame.new(0, 11, -3),
		Color = Color3.fromRGB(255, 196, 120),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Range = 38
	light.Brightness = 0.85
	light.Color = Color3.fromRGB(255, 190, 110)
	light.Parent = bulb
	table.insert(lights, { light = light, bulb = bulb, base = 0.85, broken = broken })
end

local function addCampfire(parent, position, lights)
	-- cercle de pierres
	for i = 0, 11 do
		local angle = i / 12 * math.pi * 2
		addPart(parent, {
			Name = "FireStone",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.2, 0.8, 1.0),
			CFrame = CFrame.new(position + Vector3.new(math.cos(angle) * 2.4, 0.3, math.sin(angle) * 2.4))
				* CFrame.Angles(0, angle, 0),
			Color = Color3.fromRGB(70, 70, 74),
			Material = Enum.Material.Slate,
		})
	end
	-- braises au sol
	addDisc(parent, {
		Name = "Embers", diameter = 2.8, height = 0.1,
		position = position + Vector3.new(0, 0.12, 0),
		Color = Color3.fromRGB(190, 70, 25), Material = Enum.Material.Neon, CanCollide = false,
	})
	-- bûches calcinées appuyées les unes contre les autres
	for i = 0, 4 do
		addPart(parent, {
			Name = "Log",
			Size = Vector3.new(0.7, 0.7, 3.6),
			CFrame = CFrame.new(position) * CFrame.Angles(0, i / 5 * math.pi * 2, 0)
				* CFrame.new(0, 1.1, -0.9) * CFrame.Angles(math.rad(-40), 0, 0),
			Color = Color3.fromRGB(30, 24, 20),
			Material = Enum.Material.Wood,
			CanCollide = false,
		})
	end
	local flame = addPart(parent, {
		Name = "FirePoint",
		Size = Vector3.new(1, 1, 1),
		Position = position + Vector3.new(0, 1.0, 0),
		Transparency = 1,
		CanCollide = false,
	})
	local fire = Instance.new("Fire")
	fire.Size = 6
	fire.Heat = 8
	fire.Color = Color3.fromRGB(255, 150, 60)
	fire.SecondaryColor = Color3.fromRGB(200, 50, 20)
	fire.Parent = flame
	local light = Instance.new("PointLight")
	light.Range = 30
	light.Brightness = 1.1
	light.Color = Color3.fromRGB(255, 188, 130)
	light.Shadows = true
	light.Parent = flame
	table.insert(lights, { light = light, base = 1.1, fire = true })

	-- petites braises rondes qui montent
	local embers = Instance.new("ParticleEmitter")
	embers.Texture = "rbxasset://textures/particles/smoke_main.dds"
	embers.Rate = 9
	embers.Lifetime = NumberRange.new(1.5, 3)
	embers.Speed = NumberRange.new(3, 6)
	embers.SpreadAngle = Vector2.new(30, 30)
	embers.Acceleration = Vector3.new(0.8, 1.5, 0.3)
	embers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0.04) })
	embers.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 80, 30))
	embers.LightEmission = 1
	embers.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	embers.Parent = flame

	-- fumée sombre qui monte et se dissipe
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate = 5
	smoke.Lifetime = NumberRange.new(4, 6)
	smoke.Speed = NumberRange.new(2.5, 4)
	smoke.SpreadAngle = Vector2.new(12, 12)
	smoke.RotSpeed = NumberRange.new(-20, 20)
	smoke.Acceleration = Vector3.new(1, 0.5, 0.4)
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 6) })
	smoke.Color = ColorSequence.new(Color3.fromRGB(70, 70, 76))
	smoke.LightInfluence = 0.6
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Parent = flame
end

-- Baril en métal : corps, deux cerclages et un couvercle
local function addBarrel(parent, position, color)
	local ring = Color3.new(color.R * 0.6, color.G * 0.6, color.B * 0.6)
	addDisc(parent, {
		Name = "Barrel", diameter = 2.6, height = 3.4,
		position = position + Vector3.new(0, 1.7, 0),
		Color = color, Material = Enum.Material.Metal,
	})
	for _, y in { 0.7, 2.7 } do
		addDisc(parent, {
			Name = "BarrelRing", diameter = 2.72, height = 0.22,
			position = position + Vector3.new(0, y, 0),
			Color = ring, Material = Enum.Material.Metal, CanCollide = false,
		})
	end
	addDisc(parent, {
		Name = "BarrelLid", diameter = 2.3, height = 0.1,
		position = position + Vector3.new(0, 3.42, 0),
		Color = ring, Material = Enum.Material.Metal, CanCollide = false,
	})
end

local function addBurningBarrel(parent, position, lights)
	addDisc(parent, {
		Name = "Barrel",
		diameter = 2.6, height = 3.4,
		position = position + Vector3.new(0, 1.7, 0),
		Color = Color3.fromRGB(34, 36, 40),
		Material = Enum.Material.Metal,
	})
	for _, y in { 0.7, 2.7 } do
		addDisc(parent, {
			Name = "BarrelRing", diameter = 2.72, height = 0.22,
			position = position + Vector3.new(0, y, 0),
			Color = Color3.fromRGB(24, 25, 28), Material = Enum.Material.Metal, CanCollide = false,
		})
	end
	addDisc(parent, {
		Name = "BarrelCoals", diameter = 2.2, height = 0.1,
		position = position + Vector3.new(0, 3.38, 0),
		Color = Color3.fromRGB(200, 70, 25), Material = Enum.Material.Neon, CanCollide = false,
	})
	local flame = addPart(parent, {
		Name = "BarrelFire",
		Size = Vector3.new(1, 1, 1),
		Position = position + Vector3.new(0, 3.8, 0),
		Transparency = 1,
		CanCollide = false,
	})
	local fire = Instance.new("Fire")
	fire.Size = 4
	fire.Heat = 6
	fire.Color = Color3.fromRGB(255, 150, 60)
	fire.SecondaryColor = Color3.fromRGB(200, 50, 20)
	fire.Parent = flame
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Brightness = 0.9
	light.Color = Color3.fromRGB(255, 188, 130)
	light.Parent = flame
	table.insert(lights, { light = light, base = 0.9, fire = true })
end

-- Tente en A : deux pans de toile, un fond et une façade triangulaire
local function addTent(parent, cframe)
	local halfWidth, height, length = 2.4, 3.2, 6.5
	local slope = math.sqrt(halfWidth ^ 2 + height ^ 2)
	local angle = math.asin(halfWidth / slope)
	local canvas = { Color3.fromRGB(74, 80, 62), Color3.fromRGB(66, 72, 56) }
	for index, side in { -1, 1 } do
		addPart(parent, {
			Name = "TentSide",
			Size = Vector3.new(0.15, slope + 0.1, length),
			CFrame = cframe * CFrame.new(side * halfWidth / 2, height / 2, 0) * CFrame.Angles(0, 0, side * angle),
			Color = canvas[index],
			Material = Enum.Material.Fabric,
		})
	end
	for _, z in { -length / 2, length / 2 } do
		for _, side in { -1, 1 } do
			addPart(parent, {
				Name = "TentEnd",
				ClassName = "WedgePart",
				Size = Vector3.new(0.15, height, halfWidth),
				CFrame = cframe * CFrame.new(side * halfWidth / 2, height / 2, z)
					* CFrame.Angles(0, side > 0 and math.rad(-90) or math.rad(90), 0),
				Color = Color3.fromRGB(46, 50, 40),
				Material = Enum.Material.Fabric,
			})
		end
	end
	addPart(parent, {
		Name = "TentFloor",
		Size = Vector3.new(halfWidth * 2, 0.15, length),
		CFrame = cframe * CFrame.new(0, 0.08, 0),
		Color = Color3.fromRGB(40, 38, 34),
		Material = Enum.Material.Fabric,
	})
end

local function addWreck(parent, cframe)
	local rust = Color3.fromRGB(64, 48, 42)
	addPart(parent, {
		Name = "CarBody", Size = Vector3.new(7.5, 1.8, 3.6),
		CFrame = cframe * CFrame.new(0, 1.7, 0), Color = rust, Material = Enum.Material.Metal,
	})
	addPart(parent, {
		Name = "CarCabin", Size = Vector3.new(3.8, 1.5, 3.2),
		CFrame = cframe * CFrame.new(-0.5, 3.3, 0), Color = Color3.fromRGB(62, 44, 38), Material = Enum.Material.Metal,
	})
	addPart(parent, {
		Name = "CarGlass", Size = Vector3.new(3.9, 1.1, 3.3),
		CFrame = cframe * CFrame.new(-0.5, 3.4, 0), Color = Color3.fromRGB(30, 38, 44),
		Material = Enum.Material.Glass, Transparency = 0.5,
	})
	for _, x in { -2.5, 2.5 } do
		for _, z in { -1.9, 1.9 } do
			addPart(parent, {
				Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 2, 2),
				CFrame = cframe * CFrame.new(x, 1, z) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(22, 22, 24), Material = Enum.Material.Rubber,
			})
		end
	end
end

local function addGrave(parent, rng, position)
	local yaw = rng:NextNumber(-0.4, 0.4)
	addPart(parent, {
		Name = "Gravestone",
		Size = Vector3.new(1.8, 2.8, 0.5),
		CFrame = CFrame.new(position + Vector3.new(0, 1.3, 0)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), yaw, rng:NextNumber(-0.12, 0.12)),
		Color = Color3.fromRGB(100, 102, 108),
		Material = Enum.Material.Slate,
	})
	addPart(parent, {
		Name = "GraveMound",
		Size = Vector3.new(1.6, 0.4, 3.2),
		CFrame = CFrame.new(position + Vector3.new(0, 0.2, 2)) * CFrame.Angles(0, yaw, 0),
		Color = Color3.fromRGB(56, 44, 36),
		Material = Enum.Material.Ground,
	})
end

local function addSandbags(parent, rng, cframe)
	for row = 0, 2 do
		for i = -2 + row, 2 - row do
			addPart(parent, {
				Name = "Sandbag",
				Size = Vector3.new(2.4, 0.9, 1.3),
				CFrame = cframe * CFrame.new(i * 2.2, 0.5 + row * 0.9, 0) * CFrame.Angles(0, rng:NextNumber(-0.12, 0.12), 0),
				Color = Color3.fromRGB(66, 62, 50),
				Material = Enum.Material.Fabric,
			})
		end
	end
end

-- Caisse en bois avec deux lattes plus sombres
local function addCrate(parent, rng, position)
	local yaw = rng:NextNumber(0, math.pi)
	local cframe = CFrame.new(position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, yaw, 0)
	addPart(parent, {
		Name = "Crate", Size = Vector3.new(3, 3, 3), CFrame = cframe,
		Color = Color3.fromRGB(78, 68, 54), Material = Enum.Material.WoodPlanks,
	})
	for _, y in { -1.1, 1.1 } do
		addPart(parent, {
			Name = "CrateSlat", Size = Vector3.new(3.1, 0.35, 3.1), CFrame = cframe * CFrame.new(0, y, 0),
			Color = Color3.fromRGB(44, 38, 32), Material = Enum.Material.Wood, CanCollide = false,
		})
	end
end

---------------------------------------------------------------------
-- Ambiance : lumière, ciel, brouillard, étoiles, cendres
---------------------------------------------------------------------

-- Remplace les effets d'éclairage existants du même type (le modèle Baseplate en contient déjà)
local function replaceEffect(className, name, props)
	for _, child in Lighting:GetChildren() do
		if child:IsA(className) then
			child:Destroy()
		end
	end
	local effect = Instance.new(className)
	effect.Name = name
	for key, value in props do
		effect[key] = value
	end
	effect.Parent = Lighting
	return effect
end

local function buildAtmosphere()
	Lighting.ClockTime = 23.2
	Lighting.Brightness = 1
	Lighting.Ambient = Color3.fromRGB(52, 58, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(72, 80, 110)
	Lighting.ColorShift_Top = Color3.fromRGB(90, 110, 170)
	Lighting.ExposureCompensation = 0.1
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	Lighting.FogColor = Color3.fromRGB(20, 25, 36)
	Lighting.FogStart = 70
	Lighting.FogEnd = 420

	replaceEffect("Atmosphere", "PostApoAtmosphere", {
		Density = 0.36,
		Offset = 0.2,
		Color = Color3.fromRGB(70, 80, 108),
		Decay = Color3.fromRGB(30, 34, 52),
		Glare = 0,
		Haze = 1.8,
	})
	replaceEffect("ColorCorrectionEffect", "PostApoColor", {
		Contrast = 0.14,
		Saturation = -0.18,
		Brightness = 0,
		TintColor = Color3.fromRGB(226, 232, 255),
	})
	replaceEffect("BloomEffect", "PostApoBloom", { Intensity = 0.45, Size = 24, Threshold = 1.6 })
	for _, className in { "DepthOfFieldEffect", "SunRaysEffect" } do
		for _, child in Lighting:GetChildren() do
			if child:IsA(className) then
				child:Destroy()
			end
		end
	end

	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then
		sky = Instance.new("Sky")
		sky.Parent = Lighting
	end
	sky.StarCount = 3500
	sky.CelestialBodiesShown = true
	sky.MoonAngularSize = 14
end

-- Les lumières vacillent : feux irréguliers, un lampadaire presque cassé
local function startFlicker(lights)
	task.spawn(function()
		local rng = Random.new()
		while true do
			task.wait(0.09)
			for _, entry in lights do
				if entry.fire then
					entry.light.Brightness = entry.base * rng:NextNumber(0.8, 1.15)
				elseif entry.broken then
					local on = rng:NextNumber() > 0.35
					entry.light.Brightness = on and entry.base or entry.base * 0.15
					entry.bulb.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
				end
			end
		end
	end)
end

local function addAsh(parent, center, groundY)
	local volume = addPart(parent, {
		Name = "AshCloud",
		Size = Vector3.new(140, 1, 140),
		Position = center + Vector3.new(0, groundY + 38, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	local ash = Instance.new("ParticleEmitter")
	ash.Rate = 16
	ash.Lifetime = NumberRange.new(5, 7) -- assez court pour disparaître avant d'arriver à hauteur de caméra
	ash.Speed = NumberRange.new(0.5, 1.5)
	ash.EmissionDirection = Enum.NormalId.Bottom
	ash.SpreadAngle = Vector2.new(40, 40)
	ash.Acceleration = Vector3.new(1, -0.8, 0.4)
	ash.Texture = "rbxasset://textures/particles/smoke_main.dds" -- grain doux plutôt qu'une étoile
	ash.Size = NumberSequence.new(0.35)
	ash.LightInfluence = 0.3
	ash.Color = ColorSequence.new(Color3.fromRGB(170, 170, 175))
	ash.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.75),
		NumberSequenceKeypoint.new(0.85, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	ash.Parent = volume
end

---------------------------------------------------------------------

function MapBuilder.build()
	local rng = Random.new(2026)
	local center = Config.Map.Center
	local groundY = Config.Map.GroundY
	local lights = {}

	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = Workspace

	-- Sol : on réutilise la Baseplate si elle existe, sinon on en crée une.
	local ground = Workspace:FindFirstChild("Baseplate")
	if ground and ground:IsA("BasePart") then
		local texture = ground:FindFirstChildOfClass("Texture")
		if texture then
			texture:Destroy()
		end
	else
		ground = addPart(Workspace, {
			Name = "Baseplate",
			Size = Vector3.new(1024, 2, 1024),
			Position = Vector3.new(0, groundY - 1, 0),
			Locked = true,
		})
	end
	ground.Anchored = true
	ground.Material = Enum.Material.Grass
	ground.Color = Color3.fromRGB(48, 56, 42) -- herbe sèche, froide la nuit

	-- Point d'apparition des joueurs
	if not Workspace:FindFirstChildOfClass("SpawnLocation") then
		local spawn = Instance.new("SpawnLocation")
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Size = Vector3.new(12, 1, 12)
		spawn.Position = center + Vector3.new(0, groundY + 0.5, 0)
		spawn.Parent = Workspace
	end
	local spawnPoint = Workspace:FindFirstChildOfClass("SpawnLocation")
	spawnPoint.Material = Enum.Material.Concrete
	spawnPoint.Color = Color3.fromRGB(62, 64, 68)
	for _, decal in spawnPoint:GetChildren() do
		if decal:IsA("Decal") then
			decal:Destroy()
		end
	end

	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = map

	-- Terre battue autour du camp + taches de boue et de goudron dans la zone de combat
	addDisc(decor, {
		Name = "CampGround", diameter = 70, height = 0.2,
		position = center + Vector3.new(0, groundY + 0.1, 0),
		Color = Color3.fromRGB(46, 42, 38), Material = Enum.Material.Ground, CanCollide = false,
	})
	for i = 1, 14 do
		local kind = i % 3
		addDisc(decor, {
			Name = "GroundPatch",
			diameter = rng:NextNumber(6, 14), height = 0.15,
			position = center + randomOffset(rng, 25, 75) + Vector3.new(0, groundY + 0.08 + i * 0.002, 0),
			Color = kind == 0 and Color3.fromRGB(46, 42, 38) or (kind == 1 and Color3.fromRGB(68, 68, 70) or Color3.fromRGB(36, 38, 42)),
			Material = kind == 0 and Enum.Material.Mud or (kind == 1 and Enum.Material.Pebble or Enum.Material.Asphalt),
			CanCollide = false,
		})
	end

	-- Arbres : en dehors du cercle d'apparition des zombies (ils ne gênent pas l'IA)
	local ringStart = Config.Waves.SpawnRadius + 15
	for _ = 1, 45 do
		addDeadTree(decor, rng, center + randomOffset(rng, ringStart, ringStart + 70) + Vector3.new(0, groundY, 0))
	end
	for _ = 1, 40 do
		addDeadBush(decor, rng, center + randomOffset(rng, 14, ringStart + 60) + Vector3.new(0, groundY, 0))
	end
	for _ = 1, 5 do
		addFallenLog(decor, rng, center + randomOffset(rng, 30, 80) + Vector3.new(0, groundY, 0))
	end
	for _ = 1, 4 do
		local at = center + randomOffset(rng, 40, 62) + Vector3.new(0, groundY, 0)
		addFence(decor, rng, CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0))
	end

	-- Rochers, caisses, tombes, tonneaux : petits obstacles dans la zone de combat
	for _ = 1, 10 do
		local size = rng:NextNumber(3, 5)
		addPart(decor, {
			Name = "Rock",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(size, size * 0.8, size),
			Position = center + randomOffset(rng, 22, 60) + Vector3.new(0, groundY + size * 0.25, 0),
			Color = Color3.fromRGB(70, 72, 78),
			Material = Enum.Material.Slate,
		})
	end
	for _ = 1, 8 do
		addCrate(decor, rng, center + randomOffset(rng, 15, 45) + Vector3.new(0, groundY, 0))
	end
	for _ = 1, 9 do
		addGrave(decor, rng, center + randomOffset(rng, 32, 66) + Vector3.new(0, groundY, 0))
	end
	local barrelColors = { Color3.fromRGB(44, 58, 62), Color3.fromRGB(62, 42, 34), Color3.fromRGB(52, 54, 58) }
	for i = 1, 6 do
		addBarrel(decor, center + randomOffset(rng, 18, 55) + Vector3.new(0, groundY, 0), barrelColors[i % 3 + 1])
	end
	for _ = 1, 7 do
		local at = center + randomOffset(rng, 17, 20) + Vector3.new(0, groundY, 0)
		addSandbags(decor, rng, CFrame.new(at) * CFrame.Angles(0, math.atan2(at.X, at.Z) + math.pi / 2, 0))
	end
	addWreck(decor, CFrame.new(center + Vector3.new(-34, groundY, -30)) * CFrame.Angles(0, math.rad(35), math.rad(3)))

	-- Camp : lampadaires, feu, tentes, tonneau en feu
	for i = 0, 3 do
		local angle = math.rad(45 + i * 90)
		addLampPost(decor, center + Vector3.new(math.cos(angle) * 20, groundY, math.sin(angle) * 20), lights, i == 2)
	end
	addCampfire(decor, center + Vector3.new(8, groundY, 8), lights)
	addBurningBarrel(decor, center + Vector3.new(-9, groundY, 9), lights)
	addTent(decor, CFrame.new(center + Vector3.new(-12, groundY, -9)) * CFrame.Angles(0, math.rad(20), 0))
	addTent(decor, CFrame.new(center + Vector3.new(14, groundY, -10)) * CFrame.Angles(0, math.rad(-25), 0))

	buildAtmosphere()
	addAsh(decor, center, groundY)
	startFlicker(lights)
end

return MapBuilder
