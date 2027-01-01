--[[
	Sfx : petits sons du jeu, partagés serveur + client.

	Tous les sons viennent des fichiers déjà fournis avec Roblox (rbxasset://sounds/...) :
	aucun asset à téléverser, rien à payer ni à faire valider. Un même fichier sert pour
	plusieurs effets en changeant la vitesse (le tir est un bruit d'explosion accéléré et coupé court).

	Sfx.play(nom, parent) : joue le son au niveau d'une pièce (son 3D) ;
	sans parent, le son est « de l'interface » (même volume partout, côté client).
]]

local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local BOOM = "rbxasset://sounds/impact_explosion_03.mp3"

local Sfx = {}

-- speed = vitesse de lecture (plus haut = plus aigu et plus court), cut = durée max en secondes
Sfx.LIST = {
	ShotPistol = { id = BOOM, volume = 0.5, speed = 2.4, cut = 0.35 },
	ShotSmg = { id = BOOM, volume = 0.38, speed = 3, cut = 0.25 },
	ShotShotgun = { id = BOOM, volume = 0.9, speed = 1.5, cut = 0.6 },
	ShotRifle = { id = BOOM, volume = 0.8, speed = 1.9, cut = 0.5 },
	ZombieHit = { id = "rbxasset://sounds/splat.wav", volume = 0.5, speed = 1.1 },
	ZombieDie = { id = "rbxasset://sounds/uuhhh.mp3", volume = 0.7, speed = 0.55 },
	ZombieGroan = { id = "rbxasset://sounds/uuhhh.mp3", volume = 0.35, speed = 0.4 },
	PlayerHurt = { id = "rbxasset://sounds/hit.wav", volume = 0.6, speed = 0.9 },
	WaveStart = { id = "rbxasset://sounds/bass.wav", volume = 0.8, speed = 0.8 },
	WaveClear = { id = "rbxasset://sounds/victory.wav", volume = 0.5, speed = 1 },
	Buy = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.5, speed = 1.3 },
	Upgrade = { id = "rbxasset://sounds/victory.wav", volume = 0.4, speed = 1.4 },
	Deny = { id = "rbxasset://sounds/switch.wav", volume = 0.6, speed = 0.7 },
	Heal = { id = "rbxasset://sounds/action_get_up.mp3", volume = 0.6, speed = 1.4 },
	Click = { id = "rbxasset://sounds/clickfast.wav", volume = 0.4, speed = 1 },
}

function Sfx.play(name, parent)
	local def = Sfx.LIST[name]
	if not def then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = def.id
	sound.Volume = def.volume
	sound.PlaybackSpeed = def.speed * (0.94 + math.random() * 0.12) -- un peu de variation
	sound.RollOffMaxDistance = 140
	sound.RollOffMinDistance = 12
	sound.Parent = parent or SoundService
	sound:Play()
	Debris:AddItem(sound, def.cut or 3)
	return sound
end

return Sfx
