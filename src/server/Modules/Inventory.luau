--[[
	Inventaire d'un joueur : capacité limitée, tout est contrôlé par le serveur.

	Stocké dans l'attribut "Inventory" du Player (texte "Pistol:1,Medkit:2", voir ItemUtil).
	  - une arme ou un gilet : un seul exemplaire, 1 emplacement ;
	  - une trousse de soins : se cumule jusqu'à MaxStack, dans 1 seul emplacement.
	Capacité = Config.Inventory.BaseCapacity + emplacements du Stockage de la base.

	L'attribut "Protection" (réduction des dégâts) est recalculé à chaque changement :
	PlayerState.damage le lit.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemUtil = require(ReplicatedStorage:WaitForChild("ItemUtil"))
local Base = require(script.Parent.Base)

local Inventory = {}

local listeners = {}

-- callback(player) appelé après chaque changement (sert à donner / retirer les armes en jeu)
function Inventory.onChanged(callback)
	table.insert(listeners, callback)
end

local function save(player, list)
	player:SetAttribute("Inventory", ItemUtil.serialize(list))

	local protection = 0
	for _, entry in list do
		local item = Config.Items[entry.id]
		if item and item.Kind == "Armor" then
			protection = math.max(protection, item.Protection)
		end
	end
	player:SetAttribute("Protection", protection)

	for _, callback in listeners do
		callback(player)
	end
end

function Inventory.getList(player)
	return ItemUtil.parse(player:GetAttribute("Inventory"))
end

function Inventory.count(player, id)
	local entry = ItemUtil.find(Inventory.getList(player), id)
	return entry and entry.count or 0
end

function Inventory.has(player, id)
	return Inventory.count(player, id) > 0
end

function Inventory.getCapacity()
	return Config.Inventory.BaseCapacity + Base.getExtraSlots()
end

function Inventory.usedSlots(player)
	return #Inventory.getList(player)
end

-- Retourne true, ou false et la raison : "inconnu", "deja", "max", "plein".
function Inventory.canAdd(player, id)
	local item = type(id) == "string" and Config.Items[id] or nil
	if not item then
		return false, "inconnu"
	end
	local list = Inventory.getList(player)
	local entry = ItemUtil.find(list, id)
	if item.Kind == "Consumable" then
		if entry then
			if entry.count >= item.MaxStack then
				return false, "max"
			end
			return true
		end
	elseif entry then
		return false, "deja"
	end
	if #list >= Inventory.getCapacity() then
		return false, "plein"
	end
	return true
end

function Inventory.add(player, id)
	local ok, reason = Inventory.canAdd(player, id)
	if not ok then
		return false, reason
	end
	local list = Inventory.getList(player)
	local entry = ItemUtil.find(list, id)
	if entry then
		entry.count += 1
	else
		table.insert(list, { id = id, count = 1 })
	end
	save(player, list)
	return true
end

function Inventory.remove(player, id, amount)
	amount = amount or 1
	local list = Inventory.getList(player)
	local entry, index = ItemUtil.find(list, id)
	if not entry or type(amount) ~= "number" or amount < 1 or entry.count < amount then
		return false
	end
	entry.count -= amount
	if entry.count <= 0 then
		table.remove(list, index)
	end
	save(player, list)
	return true
end

-- Nouvelle partie : l'inventaire revient aux objets de départ (cahier des charges, section 6).
function Inventory.reset(player)
	local list = {}
	for _, id in Config.ItemOrder do
		if Config.Items[id].Starter then
			table.insert(list, { id = id, count = 1 })
		end
	end
	save(player, list)
end

return Inventory
