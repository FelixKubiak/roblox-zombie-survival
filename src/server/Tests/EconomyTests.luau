--[[
	EconomyTests : tests automatiques de l'argent, des ressources, de l'inventaire,
	de la boutique et des améliorations de base (décembre).

	Ils vérifient surtout que le serveur REFUSE les demandes invalides (montants négatifs ou
	décimaux, objets inconnus, inventaire plein, argent insuffisant...) : cahier des charges, section 11.
	Les joueurs sont simulés (faux joueurs) et le stock commun est un faux stock, donc rien du vrai jeu
	n'est modifié.

	Lancer depuis la barre de commandes de Studio :
		require(game.ServerScriptService.Tests.EconomyTests)()
]]

local Workspace = game:GetService("Workspace")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ServerScriptService:WaitForChild("Modules")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemUtil = require(ReplicatedStorage:WaitForChild("ItemUtil"))
local PlayerState = require(Modules.PlayerState)
local ZombieRig = require(Modules.ZombieRig)
local Economy = require(Modules.Economy)
local Inventory = require(Modules.Inventory)
local Base = require(Modules.Base)
local Shop = require(Modules.Shop)
local WaveManager = require(Modules.WaveManager)

-- Faux objet qui stocke des attributs (joueur, ou stock commun de l'équipe)
local function mockStore()
	local attributes = {}
	local store = {}
	function store:SetAttribute(key, value)
		attributes[key] = value
	end
	function store:GetAttribute(key)
		return attributes[key]
	end
	return store
end

-- Faux joueur sans personnage (suffit pour l'argent et l'inventaire)
local function mockPlayer(name)
	local player = mockStore()
	player.Name = name
	player.UserId = math.random(1, 1e9)
	return player
end

-- Faux joueur avec personnage, enregistré dans PlayerState (en vie)
local function mockAlivePlayer(name, position)
	local player = mockPlayer(name)
	local character = ZombieRig.build() -- on réutilise le rig comme personnage de test
	character.Name = name
	character:PivotTo(CFrame.new(position))
	character.Parent = Workspace
	player.Character = character
	PlayerState.register(player)
	PlayerState.spawned(player, character)
	return player
end

local function dismiss(player)
	PlayerState.unregister(player)
	if player.Character then
		player.Character:Destroy()
	end
end

return function()
	local passed, failed = 0, 0
	local report = {}

	local function check(name, condition)
		if condition then
			passed += 1
			table.insert(report, "PASS  " .. name)
		else
			failed += 1
			table.insert(report, "FAIL  " .. name)
		end
	end

	-- Stock commun simulé et état de joueur simulé : on remet tout en place à la fin
	local team = mockStore()
	Economy.setTeamStore(team)
	local originalAllowed = Shop.isAllowedState
	local originalNow = Shop.now
	Shop.isAllowedState = function()
		return true
	end

	---------------------------------------------------------------
	-- 1. Argent
	---------------------------------------------------------------
	local ann = mockPlayer("TestAnn")
	check("argent de départ = 0", Economy.getMoney(ann) == 0)
	check("ajouter 50 : accepté", Economy.addMoney(ann, 50) == true and Economy.getMoney(ann) == 50)
	check("ajouter un montant négatif : refusé", Economy.addMoney(ann, -20) == false and Economy.getMoney(ann) == 50)
	check("ajouter un décimal : refusé", Economy.addMoney(ann, 1.5) == false and Economy.getMoney(ann) == 50)
	check("ajouter NaN : refusé", Economy.addMoney(ann, 0 / 0) == false and Economy.getMoney(ann) == 50)
	check("ajouter l'infini : refusé", Economy.addMoney(ann, math.huge) == false and Economy.getMoney(ann) == 50)
	check("ajouter du texte : refusé", Economy.addMoney(ann, "100") == false and Economy.getMoney(ann) == 50)
	check("dépenser plus que ce qu'on a : refusé", Economy.spend(ann, 51) == false and Economy.getMoney(ann) == 50)
	check("dépenser un montant négatif : refusé (pas de création d'argent)", Economy.spend(ann, -100) == false and Economy.getMoney(ann) == 50)
	check("dépenser exactement tout : accepté", Economy.spend(ann, 50) == true and Economy.getMoney(ann) == 0)

	---------------------------------------------------------------
	-- 2. Ressources (stock commun)
	---------------------------------------------------------------
	check("stock de bois au départ = 0", Economy.getResource("Wood") == 0)
	check("ajouter 4 bois : accepté", Economy.addResource("Wood", 4) == true and Economy.getResource("Wood") == 4)
	check("ressource inconnue : refusée", Economy.addResource("Gold", 5) == false and Economy.getResource("Gold") == 0)
	check("ressource « Order » (pas une vraie ressource) : refusée", Economy.addResource("Order", 1) == false)
	check("quantité négative : refusée", Economy.addResource("Wood", -2) == false and Economy.getResource("Wood") == 4)

	---------------------------------------------------------------
	-- 3. Paiement « tout ou rien »
	---------------------------------------------------------------
	Economy.addMoney(ann, 100)
	check("coût avec assez d'argent mais pas assez de bois : refusé", Economy.canPay(ann, { Money = 50, Wood = 5 }) == false)
	check("paiement refusé : rien n'est débité", Economy.pay(ann, { Money = 50, Wood = 5 }) == false
		and Economy.getMoney(ann) == 100 and Economy.getResource("Wood") == 4)
	Economy.addResource("Wood", 1)
	check("paiement accepté : argent ET bois débités", Economy.pay(ann, { Money = 50, Wood = 5 }) == true
		and Economy.getMoney(ann) == 50 and Economy.getResource("Wood") == 0)
	check("coût inconnu : refusé", Economy.canPay(ann, { Gold = 1 }) == false)
	check("coût qui n'est pas une table : refusé", Economy.canPay(ann, 10) == false)
	check("coût négatif : refusé", Economy.canPay(ann, { Money = -5 }) == false)

	---------------------------------------------------------------
	-- 4. Gains : ressources tirées sur les zombies, primes
	---------------------------------------------------------------
	local drops = Economy.rollDrops(function()
		return 0
	end)
	check("tirage au plus chanceux : toutes les ressources tombent", drops.Wood and drops.Metal and drops.Parts and drops.Rare)
	check("tirage au plus chanceux : quantité = minimum", drops.Wood == Config.Resources.Wood.Min)
	local noDrops = Economy.rollDrops(function()
		return 0.999
	end)
	check("tirage au moins chanceux : aucune ressource", next(noDrops) == nil)

	Economy.resetTeam()
	Economy.resetPlayer(ann)
	Economy.rewardKill(ann, function()
		return 0.999
	end)
	check("un kill rapporte KillReward d'argent", Economy.getMoney(ann) == Config.Economy.KillReward)
	Economy.rewardKill(nil, function()
		return 0
	end)
	check("kill sans tueur (parti) : pas d'erreur, ressources quand même pour l'équipe", Economy.getResource("Wood") >= 1)
	local ben = mockPlayer("TestBen")
	Economy.resetPlayer(ann)
	Economy.rewardWave(3, { ann, ben })
	local expectedWave = Config.Economy.WaveReward + Config.Economy.WaveRewardPerWave * 3
	check("prime de vague : même montant pour chaque joueur", Economy.getMoney(ann) == expectedWave and Economy.getMoney(ben) == expectedWave)
	Economy.resetPlayer(ann)
	Economy.resetTeam()
	check("nouvelle partie : argent remis à zéro", Economy.getMoney(ann) == Config.Economy.StartMoney)
	check("nouvelle partie : stock commun remis à zéro", Economy.getResource("Wood") == 0 and Economy.getResource("Rare") == 0)

	---------------------------------------------------------------
	-- 5. Inventaire
	---------------------------------------------------------------
	local cat = mockPlayer("TestCat")
	local changes = 0
	Inventory.onChanged(function(who)
		if who == cat then
			changes += 1
		end
	end)
	Inventory.reset(cat)
	check("inventaire de départ : le pistolet seulement", Inventory.has(cat, "Pistol") and Inventory.usedSlots(cat) == 1)
	check("capacité de départ = BaseCapacity", Inventory.getCapacity() == Config.Inventory.BaseCapacity)
	check("objet inconnu : refusé", select(2, Inventory.canAdd(cat, "Bazooka")) == "inconnu")
	check("identifiant qui n'est pas du texte : refusé", select(2, Inventory.canAdd(cat, 123)) == "inconnu"
		and select(2, Inventory.canAdd(cat, nil)) == "inconnu" and select(2, Inventory.canAdd(cat, {})) == "inconnu")
	check("ajouter le fusil à pompe : accepté", Inventory.add(cat, "Shotgun") == true and Inventory.has(cat, "Shotgun"))
	check("deuxième fusil à pompe : refusé (déjà possédé)", select(2, Inventory.add(cat, "Shotgun")) == "deja")
	check("le changement d'inventaire est signalé", changes >= 2)

	Inventory.add(cat, "Medkit")
	Inventory.add(cat, "Medkit")
	Inventory.add(cat, "Medkit")
	check("3 trousses de soins : une seule pile, un seul emplacement", Inventory.count(cat, "Medkit") == 3 and Inventory.usedSlots(cat) == 3)
	check("4ᵉ trousse : refusée (maximum de la pile)", select(2, Inventory.add(cat, "Medkit")) == "max")
	Inventory.add(cat, "SMG")
	Inventory.add(cat, "Rifle")
	check("inventaire rempli : tous les emplacements sont utilisés", Inventory.usedSlots(cat) == Config.Inventory.BaseCapacity)
	check("inventaire plein : le gilet est refusé", select(2, Inventory.add(cat, "Vest")) == "plein")
	check("retirer une trousse : la pile diminue", Inventory.remove(cat, "Medkit") == true and Inventory.count(cat, "Medkit") == 2)
	check("retirer un objet qu'on n'a pas : refusé", Inventory.remove(cat, "Vest") == false)
	check("retirer une quantité négative : refusé", Inventory.remove(cat, "Medkit", -5) == false and Inventory.count(cat, "Medkit") == 2)
	check("retirer plus que la pile : refusé", Inventory.remove(cat, "Medkit", 9) == false and Inventory.count(cat, "Medkit") == 2)
	Inventory.remove(cat, "Medkit", 2)
	check("pile vide : l'emplacement est libéré", Inventory.usedSlots(cat) == Config.Inventory.BaseCapacity - 1)
	check("pas de gilet : protection = 0", cat:GetAttribute("Protection") == 0)
	Inventory.add(cat, "Vest")
	check("avec le gilet : protection du gilet", cat:GetAttribute("Protection") == Config.Items.Vest.Protection)
	Inventory.remove(cat, "Vest")
	check("gilet retiré : protection = 0", cat:GetAttribute("Protection") == 0)
	Inventory.reset(cat)
	check("nouvelle partie : l'inventaire revient au pistolet seul", Inventory.usedSlots(cat) == 1 and not Inventory.has(cat, "Shotgun"))
	check("lecture/écriture du texte d'inventaire", ItemUtil.serialize(ItemUtil.parse("Pistol:1,Medkit:2")) == "Pistol:1,Medkit:2"
		and #ItemUtil.parse("n'importe quoi,,:") == 0 and #ItemUtil.parse(nil) == 0)

	---------------------------------------------------------------
	-- 6. Boutique : achats contrôlés par le serveur
	---------------------------------------------------------------
	local dan = mockPlayer("TestDan")
	Economy.resetPlayer(dan)
	Inventory.reset(dan)
	check("achat sans argent : refusé", select(2, Shop.buy(dan, "Shotgun")) == "fonds"
		and not Inventory.has(dan, "Shotgun") and Economy.getMoney(dan) == 0)
	Economy.addMoney(dan, 200)
	check("achat avec assez d'argent : accepté, argent débité", Shop.buy(dan, "Shotgun") == true
		and Inventory.has(dan, "Shotgun") and Economy.getMoney(dan) == 200 - Config.Items.Shotgun.Price)
	local moneyBefore = Economy.getMoney(dan)
	check("acheter deux fois la même arme : refusé, rien débité", select(2, Shop.buy(dan, "Shotgun")) == "deja"
		and Economy.getMoney(dan) == moneyBefore)
	check("acheter le pistolet de départ : refusé, rien débité", select(2, Shop.buy(dan, "Pistol")) == "deja"
		and Economy.getMoney(dan) == moneyBefore)
	check("objet inexistant : refusé", select(2, Shop.buy(dan, "Bazooka")) == "inconnu" and Economy.getMoney(dan) == moneyBefore)
	check("identifiant invalide (nombre, vide, table) : refusé", select(2, Shop.buy(dan, 42)) == "argument"
		and select(2, Shop.buy(dan, nil)) == "argument" and select(2, Shop.buy(dan, {})) == "argument")

	Economy.addMoney(dan, 1000)
	Shop.buy(dan, "SMG")
	Shop.buy(dan, "Rifle")
	Shop.buy(dan, "Medkit")
	local fullMoney = Economy.getMoney(dan)
	check("inventaire plein : l'achat est refusé", select(2, Shop.buy(dan, "Vest")) == "plein")
	check("inventaire plein : l'argent n'est PAS débité", Economy.getMoney(dan) == fullMoney)

	Shop.isAllowedState = function()
		return false
	end
	check("joueur à terre ou mort : achat refusé", select(2, Shop.buy(dan, "Medkit")) == "etat" and Economy.getMoney(dan) == fullMoney)
	check("joueur à terre ou mort : amélioration refusée", select(2, Shop.upgrade(dan, "MedPost")) == "etat")
	Shop.isAllowedState = function()
		return true
	end

	-- Utiliser une trousse de soins
	local eve = mockAlivePlayer("TestEve", Vector3.new(0, 3, 0))
	Economy.resetPlayer(eve)
	Inventory.reset(eve)
	local eveHumanoid = eve.Character:FindFirstChildOfClass("Humanoid")
	check("utiliser une trousse qu'on n'a pas : refusé", select(2, Shop.use(eve, "Medkit")) == "absent")
	Economy.addMoney(eve, 100)
	Shop.buy(eve, "Medkit")
	check("pleine vie : la trousse n'est pas gaspillée", select(2, Shop.use(eve, "Medkit")) == "pleine_vie" and Inventory.count(eve, "Medkit") == 1)
	eveHumanoid.Health = 40
	check("blessé : la trousse soigne et est consommée", Shop.use(eve, "Medkit") == true
		and eveHumanoid.Health == 40 + Config.Items.Medkit.Heal and Inventory.count(eve, "Medkit") == 0)
	eveHumanoid.Health = 10
	Shop.buy(eve, "Medkit")
	Shop.use(eve, "Medkit")
	check("le soin ne dépasse jamais la vie maximum", eveHumanoid.Health <= eveHumanoid.MaxHealth)
	check("utiliser une arme comme objet : refusé", select(2, Shop.use(eve, "Pistol")) == "inconnu")

	-- Anti-spam
	local clock = 100
	Shop.now = function()
		return clock
	end
	local fay = mockPlayer("TestFay")
	Economy.resetPlayer(fay)
	Inventory.reset(fay)
	Economy.addMoney(fay, 500)
	check("première demande acceptée", Shop.request(fay, "buy", "SMG") == true)
	check("demande immédiate : ignorée (anti-spam)", select(2, Shop.request(fay, "buy", "Medkit")) == "trop_vite")
	local gil = mockPlayer("TestGil")
	Economy.resetPlayer(gil)
	Inventory.reset(gil)
	check("l'anti-spam d'un joueur ne bloque pas les autres", select(2, Shop.request(gil, "buy", "SMG")) ~= "trop_vite")
	clock += Config.Economy.RequestCooldown + 0.01
	check("après le délai : demande acceptée", Shop.request(fay, "buy", "Medkit") == true)
	clock += 1
	check("action inconnue : refusée", select(2, Shop.request(fay, "donner_argent", 999)) == "argument")
	check("aucun argent n'a été créé par la demande inconnue", Economy.getMoney(fay) == 500 - Config.Items.SMG.Price - Config.Items.Medkit.Price)
	Shop.now = originalNow

	---------------------------------------------------------------
	-- 7. Améliorations de base
	---------------------------------------------------------------
	Base.reset()
	Economy.resetTeam()
	local gus = mockPlayer("TestGus")
	Economy.resetPlayer(gus)
	Economy.addMoney(gus, 2000)
	check("niveaux de base à zéro", Base.getLevel("MedPost") == 0 and Base.getLevel("Workshop") == 0 and Base.getLevel("Storage") == 0)
	check("sans amélioration : dégâts x1, +0 emplacement, 0 soin", Base.getDamageMultiplier() == 1
		and Base.getExtraSlots() == 0 and Base.getHealPerSecond() == 0)
	check("amélioration sans ressources : refusée", select(2, Base.upgrade(gus, "MedPost")) == "fonds")
	check("refus : ni argent ni niveau modifiés", Economy.getMoney(gus) == 2000 and Base.getLevel("MedPost") == 0)
	check("amélioration inconnue : refusée", select(2, Base.upgrade(gus, "Casino")) == "inconnu"
		and select(2, Base.upgrade(gus, nil)) == "inconnu" and select(2, Base.upgrade(gus, 5)) == "inconnu")

	Economy.addResource("Wood", 60)
	Economy.addResource("Metal", 50)
	Economy.addResource("Parts", 50)
	Economy.addResource("Rare", 5)
	check("niveau 1 du poste de soins : accepté", Base.upgrade(gus, "MedPost") == true and Base.getLevel("MedPost") == 1)
	local level1 = Config.Base.Upgrades.MedPost.Levels[1]
	check("niveau 1 : l'argent du joueur et le bois de l'équipe sont débités",
		Economy.getMoney(gus) == 2000 - level1.Money and Economy.getResource("Wood") == 60 - level1.Wood)
	check("soin du niveau 1", Base.getHealPerSecond() == Config.Base.Upgrades.MedPost.HealPerSecond[1])
	Base.upgrade(gus, "MedPost")
	Base.upgrade(gus, "MedPost")
	local moneyAtMax = Economy.getMoney(gus)
	check("niveau 3 atteint", Base.getLevel("MedPost") == 3)
	check("au-delà du niveau maximum : refusé, rien débité", select(2, Base.upgrade(gus, "MedPost")) == "max"
		and Base.getLevel("MedPost") == 3 and Economy.getMoney(gus) == moneyAtMax)
	Base.upgrade(gus, "Workshop")
	Base.upgrade(gus, "Workshop")
	check("atelier niveau 2 : dégâts x1,2", math.abs(Base.getDamageMultiplier() - 1.2) < 1e-9)
	Inventory.reset(cat)
	Inventory.add(cat, "Shotgun")
	Inventory.add(cat, "SMG")
	Inventory.add(cat, "Rifle")
	Inventory.add(cat, "Medkit")
	check("avant le stockage : inventaire plein, le gilet est refusé", select(2, Inventory.canAdd(cat, "Vest")) == "plein")
	Base.upgrade(gus, "Storage")
	Base.upgrade(gus, "Storage")
	Base.upgrade(gus, "Storage")
	check("stockage niveau 3 : +3 emplacements", Base.getExtraSlots() == 3
		and Inventory.getCapacity() == Config.Inventory.BaseCapacity + 3)
	check("avec le stockage : le gilet est maintenant accepté", Inventory.canAdd(cat, "Vest") == true)
	check("coûts lisibles pour l'interface", ItemUtil.costText(Config, { Money = 100, Wood = 5 }) == "100 $, 5 Bois")

	-- Poste de soins : soigne près de la base, pas ailleurs, pas les joueurs à terre
	Base.reset()
	local near = mockAlivePlayer("TestNear", Config.Base.Center + Vector3.new(5, 3, 0))
	local far = mockAlivePlayer("TestFar", Config.Base.Center + Vector3.new(Config.Base.HealRadius + 60, 3, 0))
	local nearHumanoid = near.Character:FindFirstChildOfClass("Humanoid")
	local farHumanoid = far.Character:FindFirstChildOfClass("Humanoid")
	nearHumanoid.Health = 50
	farHumanoid.Health = 50
	check("sans poste de soins : personne n'est soigné", Base.healTick(1) == 0 and nearHumanoid.Health == 50)
	Economy.getTeamStore():SetAttribute("Base_MedPost", 2)
	Base.healTick(1)
	check("poste de soins niveau 2 : le joueur proche gagne 4 PV en 1 s", nearHumanoid.Health == 54)
	check("poste de soins : le joueur éloigné n'est pas soigné", farHumanoid.Health == 50)
	nearHumanoid.Health = 99
	Base.healTick(1)
	check("le soin ne dépasse pas la vie maximum", nearHumanoid.Health == nearHumanoid.MaxHealth)
	PlayerState.damage(near, 500)
	local downHealth = nearHumanoid.Health
	Base.healTick(1)
	check("joueur à terre : pas soigné par la base", PlayerState.getState(near) == PlayerState.DOWN and nearHumanoid.Health == downHealth)
	dismiss(near)
	dismiss(far)

	---------------------------------------------------------------
	-- 8. Gilet pare-balles (dégâts réduits)
	---------------------------------------------------------------
	local hal = mockAlivePlayer("TestHal", Vector3.new(0, 3, 40))
	local halHumanoid = hal.Character:FindFirstChildOfClass("Humanoid")
	PlayerState.damage(hal, 20)
	check("sans gilet : 20 dégâts = -20 PV", halHumanoid.Health == 80)
	hal:SetAttribute("Protection", 0.5)
	PlayerState.damage(hal, 20)
	check("avec 50 % de protection : 20 dégâts = -10 PV", halHumanoid.Health == 70)
	dismiss(hal)

	---------------------------------------------------------------
	-- 9. Une partie type : argent et ressources gagnés, puis achats
	---------------------------------------------------------------
	Economy.resetTeam()
	Base.reset()
	local ivy = mockPlayer("TestIvy")
	Economy.resetPlayer(ivy)
	Inventory.reset(ivy)
	for _ = 1, 8 do
		Economy.rewardKill(ivy, function()
			return 0
		end)
	end
	Economy.rewardWave(1, { ivy })
	Economy.rewardWave(2, { ivy })
	local expected = 8 * Config.Economy.KillReward + (Config.Economy.WaveReward + Config.Economy.WaveRewardPerWave)
		+ (Config.Economy.WaveReward + 2 * Config.Economy.WaveRewardPerWave)
	check("8 kills et 2 vagues rapportent le bon total", Economy.getMoney(ivy) == expected)
	check("les kills ont rempli le stock commun de l'équipe", Economy.getResource("Wood") == 8 * Config.Resources.Wood.Min)
	check("assez d'argent pour le pistolet-mitrailleur après 2 vagues", Shop.buy(ivy, "SMG") == true)
	local medPostCost = Config.Base.Upgrades.MedPost.Levels[1]
	local affordable = Economy.getMoney(ivy) >= medPostCost.Money and Economy.getResource("Wood") >= medPostCost.Wood
	check("poste de soins niveau 1 : accepté seulement s'il reste assez d'argent", Base.upgrade(ivy, "MedPost") == affordable)

	check("la prime de vague est branchée sur WaveManager", type(WaveManager.onWaveCleared) == "function")

	-- Nettoyage
	Economy.setTeamStore(nil)
	Shop.isAllowedState = originalAllowed
	Shop.now = originalNow
	dismiss(eve)

	table.insert(report, "")
	table.insert(report, string.format("%d réussis, %d échoués", passed, failed))
	local text = table.concat(report, "\n")
	print(text)
	return text
end
