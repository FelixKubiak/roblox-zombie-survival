--[[
	ItemUtil : petites fonctions partagées serveur + client (ReplicatedStorage)
	pour lire l'inventaire d'un joueur et afficher un coût.

	L'inventaire est stocké dans l'attribut "Inventory" du Player, sous forme de texte :
	"Pistol:1,Medkit:2" (identifiant:quantité). Le serveur l'écrit, le client le lit.
]]

local ItemUtil = {}

function ItemUtil.parse(text)
	local list = {}
	if type(text) ~= "string" then
		return list
	end
	for entry in string.gmatch(text, "[^,]+") do
		local id, count = string.match(entry, "^(%w+):(%d+)$")
		if id then
			table.insert(list, { id = id, count = tonumber(count) })
		end
	end
	return list
end

function ItemUtil.serialize(list)
	local parts = {}
	for _, entry in list do
		table.insert(parts, entry.id .. ":" .. entry.count)
	end
	return table.concat(parts, ",")
end

-- Retourne l'entrée { id, count } et sa position, ou nil.
function ItemUtil.find(list, id)
	for index, entry in list do
		if entry.id == id then
			return entry, index
		end
	end
	return nil
end

-- Texte lisible d'un coût : "100 $, 5 Bois"
function ItemUtil.costText(config, cost)
	local parts = {}
	if cost.Money then
		table.insert(parts, cost.Money .. " $")
	end
	for _, resourceId in config.Resources.Order do
		local amount = cost[resourceId]
		if amount then
			table.insert(parts, amount .. " " .. config.Resources[resourceId].Name)
		end
	end
	return table.concat(parts, ", ")
end

return ItemUtil
