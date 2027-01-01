--[[
	WeaponClient : transforme le clic de la souris en demande de tir.
	Le client n'envoie que la position visée ; c'est le serveur qui décide
	si le tir est valide et quels dégâts sont infligés (voir WeaponService).
	Il lit seulement la cadence de l'arme équipée (Config.Items) pour ne pas
	envoyer plus de demandes que nécessaire.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local fireRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("FireWeapon")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local firing = false

-- Retourne l'arme équipée (définition dans Config.Items) ou nil
local function getEquippedWeapon()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local item = tool and Config.Items[tool:GetAttribute("ItemId") or ""]
	if item and item.Kind == "Weapon" then
		return item
	end
	return nil
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseButton1 or firing then
		return
	end

	firing = true
	-- Tir continu tant que le bouton est maintenu
	while UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		and player:GetAttribute("State") == "Alive"
	do
		local weapon = getEquippedWeapon()
		if not weapon then
			break
		end
		fireRemote:FireServer(mouse.Hit.Position)
		task.wait(weapon.Cooldown)
	end
	firing = false
end)
