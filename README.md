# Roblox Zombie Survival

Jeu de survie coopérative sur Roblox (1 à 4 joueurs) : l'équipe affronte des vagues de zombies sans limite prédéfinie, jusqu'à la mort de tous les joueurs

Projet personnel — **Roblox Studio** + **Luau**, synchronisé avec **Rojo**.

> **État actuel : V1 en cours (décembre 2026).** Le prototype V0 d'octobre (vagues, à terre / réanimation, défaite d'équipe) a été réglé en novembre, puis complété en décembre par l'argent, les ressources, l'inventaire, la boutique et les améliorations de base. Voir [docs/PLANNING.md](docs/PLANNING.md)

## Ce que fait le jeu

- **4 armes** : pistolet (départ), pistolet-mitrailleur, fusil à pompe, fusil de précision. Les tirs sont validés par le serveur.
- **Argent, ressources, inventaire, boutique** (touche **B**) : chaque zombie tué rapporte de l'argent au joueur et parfois une ressource (bois, métal, composants, cristal) au stock commun de l'équipe ; chaque vague terminée donne une prime. On achète des armes, des trousses de soins (touche **H**) et un gilet. L'inventaire a une capacité limitée. Tout est vérifié par le serveur.
- **Base** : 3 améliorations à plusieurs niveaux (poste de soins, atelier, stockage), payées avec de l'argent et les ressources de l'équipe.
- **Vagues de zombies** sans fin : plus de zombies, plus de vie et plus de vitesse à chaque vague, et plus de zombies quand l'équipe est plus grande.
- **Multijoueur (1 à 4)** : tous les joueurs voient les mêmes zombies et la même vague.
  - À 0 PV, un joueur est **à terre** : un coéquipier proche peut le relever, sinon il meurt au bout de 25 s.
  - Un joueur mort ne réapparaît pas avant la fin de la partie (même s'il se reconnecte).
  - **Défaite d'équipe** quand plus personne n'est en vie, puis nouvelle partie de zéro.
- **Interface** : vie, vague, zombies restants, état de l'équipe, écran « à terre » et écran de défaite, dans un style sombre commun (`Theme`).
- **Ambiance post-apocalyptique de nuit** : arbres morts, lampadaires qui clignotent, feu de camp, tentes, épave de voiture, tombes, sacs de sable, brouillard, étoiles. Tout est généré par code.
- **Zombies** : peau, vêtements et yeux lumineux différents d'un zombie à l'autre, marche animée, corps qui disparaît en fondu.
- **Armes et effets** : armes en plusieurs pièces, flash et lumière au tir, sang et étincelles à l'impact.
- **Sons** : tirs, impacts, grognements, début et fin de vague, achats (sons Roblox déjà fournis).

## Lancer le jeu

Prérequis : [Roblox Studio](https://create.roblox.com/) et [Rojo](https://rojo.space/). 
Ouvrir le dossier dans VS Code, accepter l'extension recommandée **Rojo**, puis menu *Rojo → Install Rojo now* et *Install Roblox Studio Plugin*.

1. Cloner le dépôt :
   ```
   git clone https://github.com/FelixKubiak/roblox-zombie-survival.git
   cd roblox-zombie-survival
   ```
2. Dans Roblox Studio, créer un nouveau lieu **Baseplate**.
3. Lancer le serveur Rojo (menu Rojo de VS Code → `default.project.json`, ou `rojo serve` en ligne de commande), puis dans Studio : *Plugins → Rojo → Connect*.
4. Appuyer sur **F5** (Test → Jouer). Pour tester à plusieurs : *Test → Clients and Servers*, choisir 2 à 4 joueurs.

Contrôles : **ZQSD / flèches** pour se déplacer, **clic gauche** pour tirer (maintenir pour tir continu), **1, 2, 3…** pour changer d'arme, **B** pour la boutique, **H** pour une trousse de soins.

Le décor n'apparaît qu'en jeu (F5), pas dans l'éditeur : il est créé par `MapBuilder` au lancement.

## Structure du dépôt

```
default.project.json            Rojo : dossiers -> services Roblox
src/
  shared/Config.luau            Toutes les valeurs d'équilibrage (ReplicatedStorage)
  shared/ItemUtil.luau          Lecture de l'inventaire et des coûts (serveur + client)
  shared/Theme.luau             Couleurs, polices et petits outils d'interface
  shared/Sfx.luau               Liste des sons et fonction pour les jouer
  server/                       ServerScriptService
    Main.server.luau            Point d'entrée : démarre les modules
    Modules/
      GameManager.luau          Cycle de partie : défaite d'équipe, nouvelle partie
      WaveManager.luau          Enchaînement des vagues
      ZombieService.luau        Création et IA des zombies
      ZombieRig.luau            Modèle de zombie généré par code
      WeaponService.luau        Armes + validation des tirs
      Economy.luau              Argent (joueur) et ressources (équipe)
      Inventory.luau            Inventaire à capacité limitée
      Shop.luau                 Achats, objets, améliorations (vérifiés par le serveur)
      Base.luau                 Poste de soins, atelier, stockage
      PlayerState.luau          Vivant / à terre / mort, réanimation
      MapBuilder.luau           Décor généré par code
    Tests/
      PlayerStateTests.luau     Tests de l'état des joueurs et des vagues
      EconomyTests.luau         Tests de l'argent, de l'inventaire, de la boutique et de la base
  client/                       StarterPlayerScripts
    WeaponClient.client.luau    Clic souris -> demande de tir
    HUD.client.luau             Interface (lecture seule de l'état serveur)
    ZombieAnimator.client.luau  Marche des zombies (animation faite côté client)
    ShopClient.client.luau      Argent, ressources, inventaire et boutique
docs/
  ARCHITECTURE.md               Choix d'architecture et leurs raisons
  TESTS.md                      Stratégie et plan de tests
  PLANNING.md                   Planning, répartition code / assets, temps passé
```

## Documentation

- [Architecture et choix techniques](docs/ARCHITECTURE.md)
- [Tests](docs/TESTS.md)
- [Planning, temps passé et écarts](docs/PLANNING.md)

## Tests

Dans la barre de commandes de Roblox Studio :

```lua
require(game.ServerScriptService.Tests.PlayerStateTests)()
require(game.ServerScriptService.Tests.EconomyTests)()
```



