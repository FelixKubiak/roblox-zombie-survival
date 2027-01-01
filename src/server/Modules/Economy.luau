--[[
	Economy : argent (par joueur) et ressources (stock commun de l'équipe).

	  - L'argent est dans l'attribut "Money" de chaque Player.
	  - Les ressources sont dans des attributs "Res_Wood", "Res_Metal"... de ReplicatedStorage.
	  Le client les lit pour l'interface mais ne peut rien écrire : un attribut modifié
	  côté client ne se réplique pas vers le serveur.

	Toutes les fonctions refusent les montants invalides (négatifs, décimaux, texte, NaN) :
	c'est ce qui empêche de créer de l'argent avec une demande truquée (cahier des charges, section 11).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Economy = {}

local teamStore = ReplicatedStorage -- remplaçable dans les tests

function Economy.setTeamStore(store)
	teamStore = store or ReplicatedStorage
end

function Economy.getTeamStore()
	return teamStore
end

-- Un montant valide est un entier positif ou nul.
function Economy.isAmount(value)
	return type(value) == "number" and value == value and value >= 0 and value < 1e9 and value % 1 == 0
end

function Economy.isResource(id)
	return type(id) == "string" and table.find(Config.Resources.Order, id) ~= nil
end

---------------------------------------------------------------------
-- Argent (par joueur)
---------------------------------------------------------------------

function Economy.getMoney(player)
	return player:GetAttribute("Money") or 0
end

function Economy.addMoney(player, amount)
	if not Economy.isAmount(amount) then
		return false
	end
	player:SetAttribute("Money", Economy.getMoney(player) + amount)
	return true
end

function Economy.spend(player, amount)
	if not Economy.isAmount(amount) or amount > Economy.getMoney(player) then
		return false
	end
	player:SetAttribute("Money", Economy.getMoney(player) - amount)
	return true
end

function Economy.resetPlayer(player)
	player:SetAttribute("Money", Config.Economy.StartMoney)
end

---------------------------------------------------------------------
-- Ressources (stock commun)
---------------------------------------------------------------------

function Economy.getResource(id)
	if not Economy.isResource(id) then
		return 0
	end
	return teamStore:GetAttribute("Res_" .. id) or 0
end

function Economy.addResource(id, amount)
	if not Economy.isResource(id) or not Economy.isAmount(amount) then
		return false
	end
	teamStore:SetAttribute("Res_" .. id, Economy.getResource(id) + amount)
	return true
end

function Economy.resetTeam()
	for _, id in Config.Resources.Order do
		teamStore:SetAttribute("Res_" .. id, 0)
	end
end

---------------------------------------------------------------------
-- Paiement d'un coût { Money = n, Wood = n, ... }
-- Tout ou rien : si une seule partie manque, rien n'est débité.
---------------------------------------------------------------------

function Economy.canPay(player, cost)
	if type(cost) ~= "table" then
		return false
	end
	for key, amount in cost do
		if not Economy.isAmount(amount) then
			return false
		end
		if key == "Money" then
			if amount > Economy.getMoney(player) then
				return false
			end
		elseif Economy.isResource(key) then
			if amount > Economy.getResource(key) then
				return false
			end
		else
			return false -- type de coût inconnu
		end
	end
	return true
end

function Economy.pay(player, cost)
	if not Economy.canPay(player, cost) then
		return false
	end
	for key, amount in cost do
		if key == "Money" then
			player:SetAttribute("Money", Economy.getMoney(player) - amount)
		else
			teamStore:SetAttribute("Res_" .. key, Economy.getResource(key) - amount)
		end
	end
	return true
end

---------------------------------------------------------------------
-- Gains
---------------------------------------------------------------------

-- Tire les ressources gagnées sur un zombie. `random` est injectable pour les tests.
function Economy.rollDrops(random)
	random = random or math.random
	local drops = {}
	for _, id in Config.Resources.Order do
		local resource = Config.Resources[id]
		if random() < resource.Chance then
			local amount = resource.Min + math.floor(random() * (resource.Max - resource.Min + 1))
			drops[id] = math.min(resource.Max, amount)
		end
	end
	return drops
end

-- Zombie achevé par `player` : argent pour lui, ressources pour l'équipe.
function Economy.rewardKill(player, random)
	if player then
		Economy.addMoney(player, Config.Economy.KillReward)
	end
	local drops = Economy.rollDrops(random)
	for id, amount in drops do
		Economy.addResource(id, amount)
	end
	return drops
end

-- Vague terminée : chaque joueur de la liste reçoit la prime de vague.
function Economy.rewardWave(wave, players)
	local reward = Config.Economy.WaveReward + Config.Economy.WaveRewardPerWave * wave
	for _, player in players do
		Economy.addMoney(player, reward)
	end
	return reward
end

return Economy
