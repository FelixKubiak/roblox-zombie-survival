--[[
	Shop : achats, objets et améliorations de base demandés par les joueurs.

	Le client envoie seulement un identifiant (texte). Le serveur vérifie tout :
	  - le joueur est en vie (pas à terre, pas mort) ;
	  - l'identifiant existe dans Config ;
	  - le joueur a assez d'argent / le stock commun a assez de ressources ;
	  - l'inventaire a de la place.
	Chaque achat est « tout ou rien » : en cas de refus, rien n'est débité.
	Les demandes trop rapprochées sont ignorées (anti-spam).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local PlayerState = require(script.Parent.PlayerState)
local Economy = require(script.Parent.Economy)
local Inventory = require(script.Parent.Inventory)
local Base = require(script.Parent.Base)

local Shop = {}

local REASONS = {
	inconnu = "Objet inconnu",
	deja = "Vous l'avez déjà",
	max = "Maximum atteint",
	plein = "Inventaire plein",
	fonds = "Pas assez d'argent ou de ressources",
	etat = "Impossible dans votre état",
	trop_vite = "Trop de demandes",
	pleine_vie = "Vous êtes déjà en pleine forme",
	absent = "Vous n'en avez pas",
	argument = "Demande invalide",
}

function Shop.reasonText(reason)
	return REASONS[reason] or "Refusé"
end

-- Remplaçables dans les tests
Shop.isAllowedState = function(player)
	return PlayerState.getState(player) == PlayerState.ALIVE
end
Shop.now = os.clock

local lastRequest = {} -- [player] = heure de la dernière demande

local function getHumanoid(player)
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

function Shop.buy(player, itemId)
	if type(itemId) ~= "string" then
		return false, "argument"
	end
	if not Shop.isAllowedState(player) then
		return false, "etat"
	end
	local item = Config.Items[itemId]
	if not item then
		return false, "inconnu"
	end
	-- On vérifie la place AVANT de débiter
	local canAdd, reason = Inventory.canAdd(player, itemId)
	if not canAdd then
		return false, reason
	end
	if not Economy.spend(player, item.Price) then
		return false, "fonds"
	end
	Inventory.add(player, itemId)
	return true
end

function Shop.use(player, itemId)
	if type(itemId) ~= "string" then
		return false, "argument"
	end
	if not Shop.isAllowedState(player) then
		return false, "etat"
	end
	local item = Config.Items[itemId]
	if not item or item.Kind ~= "Consumable" then
		return false, "inconnu"
	end
	if not Inventory.has(player, itemId) then
		return false, "absent"
	end
	local humanoid = getHumanoid(player)
	if not humanoid then
		return false, "etat"
	end
	if humanoid.Health >= humanoid.MaxHealth then
		return false, "pleine_vie"
	end
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + item.Heal)
	Inventory.remove(player, itemId)
	return true
end

function Shop.upgrade(player, upgradeId)
	if type(upgradeId) ~= "string" then
		return false, "argument"
	end
	if not Shop.isAllowedState(player) then
		return false, "etat"
	end
	return Base.upgrade(player, upgradeId)
end

local handlers = {
	buy = Shop.buy,
	use = Shop.use,
	upgrade = Shop.upgrade,
}

-- Point d'entrée des demandes venant des clients (anti-spam puis action).
function Shop.request(player, action, argument)
	local handler = handlers[action]
	if not handler then
		return false, "argument"
	end
	local now = Shop.now()
	local last = lastRequest[player]
	if last and now - last < Config.Economy.RequestCooldown then
		return false, "trop_vite"
	end
	lastRequest[player] = now
	return handler(player, argument)
end

function Shop.forget(player)
	lastRequest[player] = nil
end

-- Branche les RemoteEvents. `notify(player, text)` envoie un message au joueur.
function Shop.start(buyRemote, useRemote, upgradeRemote, notice)
	local function connect(remote, action)
		remote.OnServerEvent:Connect(function(player, argument)
			local ok, reason = Shop.request(player, action, argument)
			if not ok and reason ~= "trop_vite" then
				notice:FireClient(player, Shop.reasonText(reason))
			end
		end)
	end
	connect(buyRemote, "buy")
	connect(useRemote, "use")
	connect(upgradeRemote, "upgrade")
end

return Shop
