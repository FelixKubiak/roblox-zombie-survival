--[[
	Base : améliorations de la base de l'équipe (niveaux communs à tous les joueurs).

	  MedPost  (poste de soins) : soigne les joueurs en vie près du centre de la base
	  Workshop (atelier)        : augmente les dégâts de toutes les armes
	  Storage  (stockage)       : ajoute des emplacements d'inventaire

	Un joueur paie l'argent, le stock commun paie les ressources (voir Economy.pay).
	Les niveaux sont dans des attributs "Base_<nom>" de ReplicatedStorage (lisibles par le client).
	Pour la V1 les installations n'ont pas encore de modèle 3D ni de points de construction :
	c'est prévu avec la vraie carte (cahier des charges, section 12).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Economy = require(script.Parent.Economy)
local PlayerState = require(script.Parent.PlayerState)

local Base = {}

local function definition(id)
	return type(id) == "string" and Config.Base.Upgrades[id] or nil
end

function Base.getLevel(id)
	if not definition(id) then
		return 0
	end
	return Economy.getTeamStore():GetAttribute("Base_" .. id) or 0
end

function Base.getMaxLevel(id)
	local def = definition(id)
	return def and #def.Levels or 0
end

-- Coût du prochain niveau, ou nil si l'amélioration est au maximum (ou inconnue).
function Base.getNextCost(id)
	local def = definition(id)
	if not def then
		return nil
	end
	return def.Levels[Base.getLevel(id) + 1]
end

function Base.getDamageMultiplier()
	return 1 + Base.getLevel("Workshop") * Config.Base.Upgrades.Workshop.DamageBonusPerLevel
end

function Base.getExtraSlots()
	return Base.getLevel("Storage") * Config.Base.Upgrades.Storage.SlotsPerLevel
end

function Base.getHealPerSecond()
	local level = Base.getLevel("MedPost")
	if level <= 0 then
		return 0
	end
	return Config.Base.Upgrades.MedPost.HealPerSecond[level]
end

-- Achète le niveau suivant. Retourne true, ou false et la raison du refus.
function Base.upgrade(player, id)
	if not definition(id) then
		return false, "inconnu"
	end
	local cost = Base.getNextCost(id)
	if not cost then
		return false, "max"
	end
	if not Economy.pay(player, cost) then
		return false, "fonds"
	end
	Economy.getTeamStore():SetAttribute("Base_" .. id, Base.getLevel(id) + 1)
	return true
end

function Base.reset()
	for id in Config.Base.Upgrades do
		Economy.getTeamStore():SetAttribute("Base_" .. id, 0)
	end
end

-- Soigne les joueurs en vie dans le rayon de la base. Retourne le nombre de joueurs soignés.
function Base.healTick(dt)
	local perSecond = Base.getHealPerSecond()
	if perSecond <= 0 then
		return 0
	end
	local healed = 0
	for _, target in PlayerState.getAliveTargets() do
		if (target.root.Position - Config.Base.Center).Magnitude <= Config.Base.HealRadius then
			local humanoid = target.player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health < humanoid.MaxHealth then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + perSecond * dt)
				healed += 1
			end
		end
	end
	return healed
end

function Base.start()
	Base.reset()
	task.spawn(function()
		while true do
			local dt = task.wait(1)
			Base.healTick(dt)
		end
	end)
end

return Base
