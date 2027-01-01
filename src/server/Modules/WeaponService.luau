--[[
	WeaponService : armes des joueurs, avec validation côté serveur.

	Les armes que le joueur possède viennent de son inventaire (voir Inventory) :
	chaque arme possédée est un Tool dont l'attribut "ItemId" donne son identifiant dans Config.Items.

	Le client envoie seulement « je vise ce point ». Le serveur vérifie tout :
	le joueur est vivant, il possède vraiment l'arme équipée, la cadence est respectée,
	puis il fait lui-même le raycast et applique les dégâts (avec le bonus de l'Atelier).
	Un client modifié ne peut donc ni tirer plus vite, ni infliger plus de dégâts,
	ni utiliser une arme qu'il n'a pas achetée.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local PlayerState = require(script.Parent.PlayerState)
local ZombieService = require(script.Parent.ZombieService)
local Inventory = require(script.Parent.Inventory)
local Base = require(script.Parent.Base)

local WeaponService = {}

local lastShot = {} -- [player] = os.clock() du dernier tir accepté
local effectsFolder

-- Apparence des armes : une pièce principale (Handle, tenue en main) + des pièces collées dessus.
-- Les décalages sont donnés par rapport au Handle ; le canon pointe vers -Z.
local LOOKS = {
	Pistol = {
		handle = { size = Vector3.new(0.28, 0.4, 1.1), color = Color3.fromRGB(40, 40, 46), material = Enum.Material.Metal },
		parts = {
			{ "Grip", Vector3.new(0.26, 0.7, 0.34), Vector3.new(0, -0.5, 0.35), Color3.fromRGB(32, 28, 26), Enum.Material.Plastic },
			{ "Barrel", Vector3.new(0.14, 0.14, 0.3), Vector3.new(0, 0.02, -0.65), Color3.fromRGB(24, 24, 28), Enum.Material.Metal },
			{ "Sight", Vector3.new(0.06, 0.1, 0.06), Vector3.new(0, 0.24, -0.4), Color3.fromRGB(200, 200, 200), Enum.Material.Metal },
		},
		muzzle = Vector3.new(0, 0.02, -0.85),
		sound = "ShotPistol",
	},
	SMG = {
		handle = { size = Vector3.new(0.32, 0.45, 1.5), color = Color3.fromRGB(52, 54, 74), material = Enum.Material.Metal },
		parts = {
			{ "Magazine", Vector3.new(0.2, 0.9, 0.28), Vector3.new(0, -0.65, -0.1), Color3.fromRGB(30, 30, 34), Enum.Material.Metal },
			{ "Grip", Vector3.new(0.26, 0.6, 0.3), Vector3.new(0, -0.5, 0.5), Color3.fromRGB(30, 28, 28), Enum.Material.Plastic },
			{ "Stock", Vector3.new(0.24, 0.3, 0.8), Vector3.new(0, -0.05, 1.1), Color3.fromRGB(36, 36, 42), Enum.Material.Metal },
			{ "Barrel", Vector3.new(0.16, 0.16, 0.7), Vector3.new(0, 0.05, -1.0), Color3.fromRGB(24, 24, 28), Enum.Material.Metal },
		},
		muzzle = Vector3.new(0, 0.05, -1.4),
		sound = "ShotSmg",
	},
	Shotgun = {
		handle = { size = Vector3.new(0.34, 0.4, 1.8), color = Color3.fromRGB(112, 72, 42), material = Enum.Material.Wood },
		parts = {
			{ "Barrel", Vector3.new(0.22, 0.22, 2.2), Vector3.new(0, 0.15, -1.8), Color3.fromRGB(40, 40, 44), Enum.Material.Metal },
			{ "Pump", Vector3.new(0.4, 0.3, 0.8), Vector3.new(0, -0.05, -0.9), Color3.fromRGB(80, 52, 32), Enum.Material.Wood },
			{ "Stock", Vector3.new(0.3, 0.6, 1.1), Vector3.new(0, -0.1, 1.45), Color3.fromRGB(100, 64, 38), Enum.Material.Wood },
		},
		muzzle = Vector3.new(0, 0.15, -2.95),
		sound = "ShotShotgun",
	},
	Rifle = {
		handle = { size = Vector3.new(0.3, 0.4, 2.0), color = Color3.fromRGB(62, 84, 60), material = Enum.Material.Metal },
		parts = {
			{ "Barrel", Vector3.new(0.14, 0.14, 1.8), Vector3.new(0, 0.05, -1.9), Color3.fromRGB(28, 28, 32), Enum.Material.Metal },
			{ "Scope", Vector3.new(0.22, 0.22, 0.9), Vector3.new(0, 0.38, -0.2), Color3.fromRGB(26, 26, 30), Enum.Material.Metal },
			{ "Lens", Vector3.new(0.18, 0.18, 0.04), Vector3.new(0, 0.38, -0.66), Color3.fromRGB(90, 180, 255), Enum.Material.Neon },
			{ "Stock", Vector3.new(0.28, 0.7, 1.3), Vector3.new(0, -0.15, 1.55), Color3.fromRGB(70, 60, 48), Enum.Material.Wood },
			{ "Magazine", Vector3.new(0.22, 0.6, 0.35), Vector3.new(0, -0.5, 0.1), Color3.fromRGB(30, 30, 34), Enum.Material.Metal },
		},
		muzzle = Vector3.new(0, 0.05, -2.85),
		sound = "ShotRifle",
	},
}

local function makeTool(id)
	local item = Config.Items[id]
	local look = LOOKS[id] or LOOKS.Pistol

	local tool = Instance.new("Tool")
	tool.Name = item.Name
	tool:SetAttribute("ItemId", id)
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = item.Info
	tool.Grip = CFrame.new(0, -0.2, 0.5)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = look.handle.size
	handle.Color = look.handle.color
	handle.Material = look.handle.material
	handle.CanCollide = false
	handle.Parent = tool

	-- Pièces décoratives collées au Handle (ne bloquent ni les tirs ni le joueur)
	for _, def in look.parts do
		local part = Instance.new("Part")
		part.Name = def[1]
		part.Size = def[2]
		part.Color = def[4]
		part.Material = def[5]
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = handle.CFrame * CFrame.new(def[3])
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = part
		weld.Parent = part
		part.Parent = tool
	end

	-- Bouche du canon : flash lumineux et étincelles, déclenchés à chaque tir
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = look.muzzle
	muzzle.Parent = handle
	local flash = Instance.new("ParticleEmitter")
	flash.Name = "Flash"
	flash.Enabled = false
	flash.Rate = 0
	flash.Lifetime = NumberRange.new(0.05, 0.09)
	flash.Speed = NumberRange.new(0, 2)
	flash.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0.2) })
	flash.Color = ColorSequence.new(Color3.fromRGB(255, 230, 150), Color3.fromRGB(255, 120, 40))
	flash.LightEmission = 1
	flash.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	flash.Parent = muzzle
	local light = Instance.new("PointLight")
	light.Name = "FlashLight"
	light.Enabled = false
	light.Brightness = 3
	light.Range = 16
	light.Color = Color3.fromRGB(255, 190, 100)
	light.Parent = muzzle
	return tool
end

-- Met les Tools du joueur en accord avec les armes de son inventaire :
-- donne celles qui manquent (et équipe la dernière reçue), retire les autres.
function WeaponService.sync(player)
	if typeof(player) ~= "Instance" then
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not backpack or not humanoid then
		return
	end

	local owned = {}
	for _, id in Config.ItemOrder do
		if Config.Items[id].Kind == "Weapon" and Inventory.has(player, id) then
			owned[id] = true
		end
	end

	local present = {}
	for _, container in { backpack, character } do
		for _, child in container:GetChildren() do
			local id = child:IsA("Tool") and child:GetAttribute("ItemId")
			if id then
				if owned[id] and not present[id] then
					present[id] = true
				else
					child:Destroy()
				end
			end
		end
	end

	local newest
	for _, id in Config.ItemOrder do
		if owned[id] and not present[id] then
			newest = makeTool(id)
			newest.Parent = backpack
		end
	end
	if newest then
		humanoid:EquipTool(newest)
	end
end

local function drawTracer(from, to)
	local length = (to - from).Magnitude
	local tracer = Instance.new("Part")
	tracer.Name = "Tracer"
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Color3.fromRGB(255, 214, 120)
	tracer.Size = Vector3.new(0.09, 0.09, length)
	tracer.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	tracer.Parent = effectsFolder
	Debris:AddItem(tracer, 0.05)
end

-- Éclat bref à la bouche du canon
local function muzzleFlash(handle)
	local muzzle = handle:FindFirstChild("Muzzle")
	if not muzzle then
		return
	end
	muzzle.Flash:Emit(2)
	local light = muzzle.FlashLight
	light.Enabled = true
	task.delay(0.05, function()
		if light.Parent then
			light.Enabled = false
		end
	end)
end

-- Petit nuage de particules à un point d'impact (invisible, supprimé après)
local function burst(position, normal, kind)
	local anchor = Instance.new("Part")
	anchor.Name = "Impact"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.lookAt(position, position + normal)
	anchor.Parent = effectsFolder

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds" -- point rond et doux (pas d'étoile)
	emitter.Parent = anchor
	if kind == "blood" then
		-- gouttes sombres qui retombent + petit nuage de brume rouge
		emitter.Color = ColorSequence.new(Color3.fromRGB(120, 8, 8), Color3.fromRGB(70, 4, 4))
		emitter.Lifetime = NumberRange.new(0.4, 0.8)
		emitter.Speed = NumberRange.new(7, 16)
		emitter.SpreadAngle = Vector2.new(50, 50)
		emitter.Acceleration = Vector3.new(0, -50, 0)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.08) })
		emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.7) })
		emitter:Emit(12)
		local mist = Instance.new("ParticleEmitter")
		mist.Enabled = false
		mist.Rate = 0
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.EmissionDirection = Enum.NormalId.Front
		mist.Color = ColorSequence.new(Color3.fromRGB(110, 10, 10))
		mist.Lifetime = NumberRange.new(0.3, 0.5)
		mist.Speed = NumberRange.new(1, 3)
		mist.SpreadAngle = Vector2.new(40, 40)
		mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
		mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		mist.Parent = anchor
		mist:Emit(3)
	else
		-- étincelles fines et rapides
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 220, 140), Color3.fromRGB(255, 120, 40))
		emitter.LightEmission = 1
		emitter.Lifetime = NumberRange.new(0.15, 0.3)
		emitter.Speed = NumberRange.new(10, 22)
		emitter.SpreadAngle = Vector2.new(45, 45)
		emitter.Acceleration = Vector3.new(0, -30, 0)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0) })
		emitter:Emit(6)
	end
	Debris:AddItem(anchor, 1.2)
end

-- Traite une demande de tir. Retourne true si le tir a été accepté,
-- sinon false et la raison du refus (utile pour les tests et le débogage).
function WeaponService.fire(player, aimPoint)
	-- 1. Valider ce que le client a envoyé (jamais lui faire confiance)
	if typeof(aimPoint) ~= "Vector3" or not (aimPoint.Magnitude < 1e6) then
		return false, "argument"
	end

	-- 2. Valider l'état du joueur
	if PlayerState.getState(player) ~= PlayerState.ALIVE then
		return false, "etat=" .. tostring(PlayerState.getState(player))
	end
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local head = character and character:FindFirstChild("Head")
	local itemId = tool and tool:GetAttribute("ItemId")
	local item = type(itemId) == "string" and Config.Items[itemId] or nil
	if not item or item.Kind ~= "Weapon" or not head then
		return false, "outil/tete"
	end
	if not Inventory.has(player, itemId) then
		return false, "arme non possedee"
	end

	-- 3. Cadence de tir (légère tolérance pour la latence réseau)
	local now = os.clock()
	local last = lastShot[player]
	if last and now - last < item.Cooldown * 0.9 then
		return false, "cadence"
	end
	lastShot[player] = now

	-- 4. Raycast côté serveur ; les coéquipiers ne bloquent pas les balles
	local origin = head.Position
	local offset = aimPoint - origin
	if offset.Magnitude < 0.5 then
		return false, "trop proche"
	end

	local ignore = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore

	local handle = tool:FindFirstChild("Handle")
	local muzzleAttachment = handle and handle:FindFirstChild("Muzzle")
	local muzzle = muzzleAttachment and muzzleAttachment.WorldPosition or (handle and handle.Position or origin)
	local damage = item.Damage * Base.getDamageMultiplier()

	-- Effets du tir (voir aussi ZombieService pour la mort des zombies)
	if handle then
		muzzleFlash(handle)
		Sfx.play((LOOKS[itemId] or LOOKS.Pistol).sound, handle)
	end

	-- 5. Un ou plusieurs projectiles (fusil à pompe : plusieurs plombs légèrement dispersés)
	local hitSoundPlayed = false
	for _ = 1, item.Pellets do
		local direction = offset.Unit
		if item.Spread > 0 then
			direction = (direction + Vector3.new(
				(math.random() - 0.5) * 2 * item.Spread,
				(math.random() - 0.5) * 2 * item.Spread,
				(math.random() - 0.5) * 2 * item.Spread
			)).Unit
		end

		local result = Workspace:Raycast(origin, direction * item.Range, params)
		drawTracer(muzzle, result and result.Position or (origin + direction * item.Range))

		if result then
			local model = result.Instance:FindFirstAncestorOfClass("Model")
			if model and ZombieService.isZombie(model) then
				local multiplier = result.Instance.Name == "Head" and item.HeadshotMultiplier or 1
				ZombieService.damage(model, damage * multiplier, player)
				burst(result.Position, result.Normal, "blood")
				if not hitSoundPlayed then
					hitSoundPlayed = true -- un seul bruit d'impact par tir, même pour 8 plombs
					Sfx.play("ZombieHit", result.Instance)
				end
			else
				burst(result.Position, result.Normal, "sparks")
			end
		end
	end
	return true
end

function WeaponService.forget(player)
	lastShot[player] = nil
end

function WeaponService.start(fireRemote)
	effectsFolder = Instance.new("Folder")
	effectsFolder.Name = "Effects"
	effectsFolder.Parent = Workspace

	fireRemote.OnServerEvent:Connect(function(player, aimPoint)
		WeaponService.fire(player, aimPoint)
	end)

	-- Un achat ou une nouvelle partie change l'inventaire : on met les armes à jour
	Inventory.onChanged(WeaponService.sync)
end

return WeaponService
