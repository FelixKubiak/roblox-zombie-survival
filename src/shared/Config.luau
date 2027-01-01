--[[
	Config : toutes les valeurs d'équilibrage du jeu au même endroit.
	Module partagé serveur + client (ReplicatedStorage) : aucune valeur secrète ici.
]]

local Config = {
	Team = {
		MaxPlayers = 4,
	},

	Map = {
		Center = Vector3.new(0, 0, 0),
		GroundY = 0, -- hauteur du sol (dessus de la Baseplate)
	},

	Player = {
		MaxHealth = 100,
		DownDuration = 25, -- secondes avant la mort définitive quand on est à terre
		ReviveTime = 3, -- secondes de présence d'un coéquipier nécessaires pour relever
		ReviveRange = 8, -- distance (studs) à laquelle un coéquipier peut relever
		ReviveHealthFraction = 0.5, -- vie rendue après la réanimation
	},

	-- Ordre d'affichage dans la boutique
	ItemOrder = { "Pistol", "SMG", "Shotgun", "Rifle", "Medkit", "Vest" },

	-- Objets achetables. Kind : "Weapon" (arme), "Consumable" (se consomme), "Armor" (protection).
	-- Les armes sont des Tools : on change d'arme avec les touches 1, 2, 3...
	Items = {
		Pistol = {
			Name = "Pistolet", Kind = "Weapon", Price = 0, Starter = true,
			Damage = 25, HeadshotMultiplier = 2, Range = 250, Cooldown = 0.25, Pellets = 1, Spread = 0,
			Info = "Arme de départ, précise et fiable",
		},
		SMG = {
			Name = "Pistolet-mitrailleur", Kind = "Weapon", Price = 120,
			Damage = 14, HeadshotMultiplier = 2, Range = 180, Cooldown = 0.1, Pellets = 1, Spread = 0.02,
			Info = "Tire très vite, dégâts faibles par balle",
		},
		Shotgun = {
			Name = "Fusil à pompe", Kind = "Weapon", Price = 150,
			Damage = 12, HeadshotMultiplier = 1.5, Range = 60, Cooldown = 0.9, Pellets = 8, Spread = 0.09,
			Info = "8 plombs, très fort de près",
		},
		Rifle = {
			Name = "Fusil de précision", Kind = "Weapon", Price = 200,
			Damage = 90, HeadshotMultiplier = 2.5, Range = 400, Cooldown = 1.1, Pellets = 1, Spread = 0,
			Info = "Un tir lent mais puissant, portée longue",
		},
		Medkit = {
			Name = "Trousse de soins", Kind = "Consumable", Price = 40, MaxStack = 3, Heal = 50,
			Info = "Rend 50 PV (touche H ou bouton Utiliser)",
		},
		Vest = {
			Name = "Gilet pare-balles", Kind = "Armor", Price = 100, Protection = 0.3,
			Info = "Réduit de 30 % les dégâts reçus",
		},
	},

	Inventory = {
		BaseCapacity = 5, -- emplacements au départ (une arme ou un gilet = 1 emplacement, une pile de soins = 1)
	},

	Economy = {
		StartMoney = 0,
		KillReward = 10, -- argent pour le joueur qui achève un zombie
		WaveReward = 20, -- argent pour chaque joueur en vie quand une vague est terminée...
		WaveRewardPerWave = 5, -- ...plus ce bonus par numéro de vague
		RequestCooldown = 0.2, -- secondes mini entre deux demandes d'achat d'un même joueur
	},

	-- Ressources de l'équipe (stock commun). Chance de gagner `amount` (min, max) par zombie tué.
	Resources = {
		Order = { "Wood", "Metal", "Parts", "Rare" },
		Wood = { Name = "Bois", Chance = 0.35, Min = 1, Max = 2 },
		Metal = { Name = "Métal", Chance = 0.25, Min = 1, Max = 2 },
		Parts = { Name = "Composants", Chance = 0.12, Min = 1, Max = 1 },
		Rare = { Name = "Cristal", Chance = 0.03, Min = 1, Max = 1 },
	},

	-- Améliorations de base : achetées par un joueur (argent) avec le stock commun (ressources).
	-- Chaque niveau : Money, puis les ressources nécessaires.
	Base = {
		Center = Vector3.new(0, 0, 0),
		HealRadius = 25, -- distance autour du centre où le poste de soins soigne
		Upgrades = {
			MedPost = {
				Name = "Poste de soins",
				Info = "Soigne les joueurs en vie près du feu de camp",
				HealPerSecond = { 2, 4, 6 },
				Levels = {
					{ Money = 100, Wood = 5 },
					{ Money = 200, Wood = 10, Metal = 5 },
					{ Money = 350, Metal = 10, Parts = 5 },
				},
			},
			Workshop = {
				Name = "Atelier",
				Info = "+10 % de dégâts des armes par niveau",
				DamageBonusPerLevel = 0.1,
				Levels = {
					{ Money = 120, Metal = 5 },
					{ Money = 200, Metal = 10, Parts = 3 },
					{ Money = 350, Metal = 15, Parts = 8, Rare = 1 },
				},
			},
			Storage = {
				Name = "Stockage",
				Info = "+1 emplacement d'inventaire par niveau",
				SlotsPerLevel = 1,
				Levels = {
					{ Money = 80, Wood = 8 },
					{ Money = 150, Wood = 12, Metal = 4 },
					{ Money = 250, Wood = 15, Metal = 8, Parts = 4 },
				},
			},
		},
		Order = { "MedPost", "Workshop", "Storage" }, -- ordre d'affichage
	},

	Zombie = {
		BaseHealth = 60,
		HealthPerWave = 12,
		BaseSpeed = 10,
		SpeedPerWave = 0.2, -- accélération par vague (0,35 avant le test du 21/11)
		MaxSpeed = 14,
		Damage = 8,
		AttackRange = 5,
		AttackCooldown = 1.5,
		AITick = 0.2, -- période de mise à jour de l'IA (secondes)
	},

	Waves = {
		FirstWaveDelay = 6,
		Intermission = 10,
		BaseCount = 4, -- zombies de la vague 1 en solo
		CountPerWave = 2, -- zombies supplémentaires par vague
		TeamScaling = 0.6, -- +60 % de zombies par joueur supplémentaire
		MaxAlive = 25, -- plafond de zombies simultanés (performances)
		SpawnInterval = 1.3, -- secondes entre deux zombies (0,7 avant le test du 21/11 : ils arrivaient en paquet)
		SpawnRadius = 80,
	},

	GameOver = {
		ResultDuration = 10, -- durée de l'écran de défaite avant la nouvelle partie
	},
}

return Config
