# Architecture

## Le principe
Dans Roblox, un joueur peut modifier son propre client pour tricher, mais pas le serveur. Donc tout ce qui compte (dégâts, vie, vagues, zombies, défaite) est calculé sur le serveur. Le client envoie juste ce que veut faire le joueur (« je tire vers ce point ») et affiche ce que le serveur lui renvoie. Comme il n'y a qu'une seule version de la partie, tous les joueurs voient les mêmes zombies et la même vague

```
Client                                 Serveur
WeaponClient --FireWeapon(point)-->    WeaponService (vérifie le tir, fait les dégâts)
ShopClient --BuyItem(id)---------->    Shop (vérifie, débite, donne l'objet)
HUD, ShopClient <-- attributs ----     PlayerState / WaveManager / GameManager / Economy
```

## Les modules

| Module | Rôle |
|---|---|
| `Config` | Toutes les valeurs de réglage (dégâts, durées, nombre de zombies) |
| `PlayerState` | État d'un joueur : en vie, à terre, mort |
| `ZombieService` / `ZombieRig` | Les zombies et leur IA, modèle généré par code |
| `WeaponService` | Les armes et la vérification des tirs |
| `Economy` | L'argent de chaque joueur et les ressources de l'équipe |
| `Inventory` | L'inventaire d'un joueur (capacité limitée) |
| `Shop` | Achats, utilisation d'objets, améliorations (tout vérifié par le serveur) |
| `Base` | Les 3 améliorations de la base : poste de soins, atelier, stockage |
| `WaveManager` | Les vagues et la difficulté |
| `GameManager` | Début de partie, défaite, nouvelle partie |
| `MapBuilder` | Le décor et l'ambiance de nuit |
| `Theme` / `Sfx` | Style de l'interface et sons, partagés entre les scripts |
| `Main` | Démarre tout dans l'ordre |

Les systèmes de décembre (économie, inventaire, boutique, base) sont chacun un module de plus : les anciens modules ont à peine changé

Le style visuel (21/12) ne change rien au gameplay : le serveur crée les effets (flash, sang, sons de tir), mais la marche des zombies est animée côté client (`ZombieAnimator`), car c'est seulement de l'affichage

## Mes choix

- **Un seul fichier de réglages.** Pour équilibrer le jeu en avril, je n'aurai pas à fouiller dans le code
- **Le joueur tombe avant de mourir.** À 0 PV il est « à terre » 25 secondes, et un coéquipier à moins de 8 mètres peut le relever en 3 secondes. Ça rend le coop utile. L'état est partagé via des attributs du joueur, que Roblox copie tout seul chez tout le monde
- **Défaite quand plus personne n'est debout.** Si tout le monde est à terre, personne ne peut relever personne
- **Pas de réapparition automatique.** Sinon Roblox ferait revenir un joueur mort, même s'il se reconnecte. Je garde son identifiant pour la durée de la partie
- **Tirs vérifiés par le serveur.** Il contrôle que le joueur est debout, qu'il a son arme et que la cadence est respectée, puis il fait lui-même le calcul du tir
- **Une seule boucle pour tous les zombies**, toutes les 0,2 s, plutôt qu'un script par zombie. Ils appartiennent au serveur, donc tout le monde les voit au même endroit
- **25 zombies maximum à la fois**, pour garder le jeu fluide
- **Un « jeton » pour arrêter les vagues.** Quand l'équipe est éliminée, la boucle des vagues s'arrête proprement et ne fait pas apparaître de zombies dans la partie suivante
- **Décor et zombies faits par code.** Pas d'assets à créer, et le dépôt reste du texte lisible.(voir [PLANNING.md](PLANNING.md))
- **Les achats suivent la même règle.** Le client envoie seulement un identifiant (« Shotgun »). Le serveur vérifie que le joueur est en vie, que l'objet existe, qu'il y a assez d'argent et de la place, puis débite. Un achat refusé ne débite rien, les montants négatifs ou décimaux sont refusés et les demandes trop rapprochées sont ignorées
- **L'argent est par joueur, les ressources sont communes.** L'argent sert aux équipements personnels, les ressources (bois, métal, composants, cristal) sont dans un stock commun et servent à la base, comme dans le cahier des charges. Un joueur paie l'argent d'une amélioration, le stock commun paie les ressources
- **Tout est stocké dans des attributs.** `Money` et `Inventory` sur le joueur, `Res_Wood`, `Res_Metal`… et `Base_MedPost`…  sur ReplicatedStorage : le client les lit tout seul, et ne peut rien écrire (une valeur changée côté client ne remonte pas au serveur)
- **Tout repart de zéro à chaque partie.** Argent, ressources, inventaires et améliorations (cahier des charges, section 6)
- **Rojo.** Le code est dans des fichiers `.luau` suivis par Git, pas enfermé dans le fichier Studio

## Limites actuelles
- Les zombies foncent tout droit, sans chercher leur chemin
- Le record de vagues n'est gardé que tant que le serveur tourne
- Un seul type de zombie, 4 armes sur les 6 à 8 visées, pas de munitions
- La base n'a pas encore de modèle 3D ni d'emplacements : on l'améliore depuis la boutique (touche B). Barricades et défenses viendront avec la vraie carte
- Les ressources viennent seulement des zombies tués (pas encore de ressources à ramasser sur la carte)
- Pas de sons ni d'animations
