--[[
	Main : point d'entrée serveur. Ne contient aucune logique de jeu,
	elle ne fait que démarrer les modules dans le bon ordre.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = script.Parent:WaitForChild("Modules")
local MapBuilder = require(Modules.MapBuilder)
local PlayerState = require(Modules.PlayerState)
local ZombieService = require(Modules.ZombieService)
local WeaponService = require(Modules.WeaponService)
local WaveManager = require(Modules.WaveManager)
local GameManager = require(Modules.GameManager)
local Economy = require(Modules.Economy)
local Base = require(Modules.Base)
local Shop = require(Modules.Shop)

-- Les personnages sont créés par GameManager (pas d'apparition automatique) :
-- c'est ce qui permet qu'un joueur mort ne réapparaisse pas.
Players.CharacterAutoLoads = false

-- Canaux réseau client -> serveur : « je tire vers ce point », « j'achète / j'utilise tel objet »,
-- « j'améliore telle installation ». Le client n'envoie qu'un identifiant (texte), le serveur vérifie tout.
-- Canal serveur -> client : un court message (ex. « Inventaire plein »).
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local fireWeapon = Instance.new("RemoteEvent")
fireWeapon.Name = "FireWeapon"
fireWeapon.Parent = remotes

local function makeRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end
local buyItem = makeRemote("BuyItem")
local useItem = makeRemote("UseItem")
local upgradeBase = makeRemote("UpgradeBase")
local notice = makeRemote("Notice")

MapBuilder.build()
ZombieService.start()
PlayerState.start()
WeaponService.start(fireWeapon)
WaveManager.init()
Base.start()
Shop.start(buyItem, useItem, upgradeBase, notice)

-- Créditer les kills au joueur qui a achevé le zombie : kill + argent pour lui, ressources pour l'équipe
ZombieService.onKilled(function(attacker)
	if attacker and attacker.Parent then
		attacker:SetAttribute("Kills", (attacker:GetAttribute("Kills") or 0) + 1)
		Economy.rewardKill(attacker)
	else
		Economy.rewardKill(nil) -- le tueur est parti : l'équipe garde quand même les ressources
	end
end)

-- Prime de fin de vague pour chaque joueur encore en vie
WaveManager.onWaveCleared(function(wave)
	local alive = {}
	for _, target in PlayerState.getAliveTargets() do
		table.insert(alive, target.player)
	end
	Economy.rewardWave(wave, alive)
end)

GameManager.init()
