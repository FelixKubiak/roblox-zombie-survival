# Tests

Je teste les systèmes importants (vagues, mort d'équipe, multijoueur) au fur et à mesure, pas à la fin du projet

## 1. Tests automatiques

Fichier : `src/server/Tests/PlayerStateTests.luau`. Pour les lancer, dans la barre de commandes de Studio (mode édition) :

```lua
require(game.ServerScriptService.Tests.PlayerStateTests)()
```

Le test utilise de faux joueurs et un temps simulé (`PlayerState.step(dt, now)`). 
On peut donc tester la logique d'équipe sans lancer plusieurs clients et sans attendre 25 secondes

| Cas testé | Résultat attendu |
|---|---|
| Deux joueurs démarrent | Les deux sont en vie |
| Dégâts non létaux (30) | Reste en vie avec 70 PV |
| Dégâts létaux (500) | À terre avec 1 PV, pas mort |
| Joueur à terre | Plus « en vie », mais toujours « actif » |
| Dégâts supplémentaires à terre | Ignorés |
| Coéquipier à 4 studs pendant 4 s | Joueur relevé avec 50 PV |
| Coéquipier à 60 studs | Reste à terre |
| 25 s sans aide | Mort (0 PV) |
| Joueur mort + coéquipier à côté | Pas de réanimation |
| Vague 1 en solo | 4 zombies |
| Vague 6 contre vague 5 | Plus de zombies |
| Même vague à 4 joueurs contre 1 | Plus de zombies |
| 0 joueur | Jamais zéro zombie |
| Vague 1 à 3 joueurs, puis à 4 joueurs | 9 zombies, puis 11 (valeurs mesurées en jeu) |

Cas limites ajoutés le 27 novembre :

| Cas testé | Résultat attendu |
|---|---|
| Deux joueurs à terre en même temps | Plus personne en vie (défaite d'équipe), mais tous deux toujours « actifs » |
| Deux joueurs à terre côte à côte | Aucun ne relève l'autre ; sans aide, les deux meurent |
| Le dernier joueur en vie quitte la partie pendant que son coéquipier est à terre | Plus personne en vie, le joueur parti n'a plus d'état, le coéquipier ne peut pas être relevé par lui et finit par mourir |
| Dégâts sur un joueur déjà parti | Ignorés, sans erreur |
| Le sauveteur tombe pendant une réanimation | La réanimation n'aboutit pas et la progression retombe à zéro |
| Joueurs à terre | Ne sont plus des cibles pour les zombies |

Dernier résultat (27 novembre) : **38 réussis, 0 échoué.**

## 2. Tests en jeu (solo)

Faits dans Studio avec une vraie partie :

- Le joueur reçoit le pistolet et les zombies viennent vers lui
- Un tir valide fait des dégâts et le kill est compté au bon joueur
- Quand la vague est finie, la pause démarre puis la vague suivante
- Mort du joueur : écran de défaite, puis nouvelle partie (vague 1, kills à zéro, arme redonnée)
- Un joueur à terre ne peut plus tirer, le serveur refuse le tir

## 3. Tests multijoueur

Tests faits dans Studio avec 1 serveur et 2 à 5 clients (*Test → Serveur et clients*, puis *Ajouter des clients*) :

- [x] Les deux clients voient la même vague, le même nombre de zombies et le même état des joueurs
- [x] Joueur à terre avec un coéquipier proche : relevé en 2,9 s, avec 50 PV
- [x] Joueur à terre sans aide : mort après 25,3 s, il ne revient pas, la partie continue pour l'autre
- [x] Dernier joueur debout à terre : défaite chez tous (0,1 s après), puis nouvelle partie propre (100 PV, pistolet, 0 kill)
- [x] Un joueur quitte en cours de partie : l'autre continue normalement
- [ ] Un joueur quitte à terre puis revient : il ne doit pas réapparaître avant la fin de la partie (code relu, mais pas testable seul dans Studio : chaque client ajouté reçoit un nouveau compte, à tester avec un ami)
- [x] Parties à 3 et 4 joueurs (12 novembre) : tous en vie au départ, état de l'équipe visible dans l'interface, 9 zombies à la vague 1 avec 3 joueurs et 11 avec 4 (4 en solo), défaite d'équipe puis nouvelle partie avec les 4 joueurs
- [x] Un 5ᵉ joueur est refusé (12 novembre) : il est ajouté puis retiré aussitôt, les 4 autres restent en vie et la partie continue
- [ ] Test avec des joueurs distants (latence réelle) : pas fait, à faire avec un ami

## 4. Réglage de la difficulté (19 et 20 novembre)

Pour mesurer la difficulté, j'ai fait jouer plusieurs parties solo à un joueur automatique (« bot ») : il reste sur place, tire à la cadence du pistolet, touche 75 % de ses tirs dont 15 % à la tête, et passe par le vrai canal de tir du jeu. C'est un joueur plutôt faible (il ne se déplace pas) : un joueur humain fera mieux.

| Réglage testé | Vagues terminées | Mort |
|---|---|---|
| Valeurs d'origine | 4 (2 parties sur 2) | vague 5 |
| Zombies moins forts (vie par vague 12 → 10, dégâts 8 → 6) | 4 | vague 5 |
| Arrivée plus étalée (1,3 s entre zombies au lieu de 0,7 s, accélération 0,2 au lieu de 0,35 par vague) | 6 (2 parties sur 2) | vague 7 |

- Baisser la vie ou les dégâts ne change rien : ce qui fait mourir, c'est l'arrivée des zombies en paquet, plus vite qu'on ne peut les tuer
- J'ai gardé le troisième réglage (`SpawnInterval = 1.3`, `SpeedPerWave = 0.2`) : un joueur qui ne bouge pas arrive à la vague 7, et la difficulté augmente toujours à chaque vague
- Pas encore mesuré : la difficulté à plusieurs joueurs (`TeamScaling`), qui demande de vrais joueurs

## 5. Prochaines étapes

- Tester `GameManager` (défaite, reconnexion) avec de faux joueurs : le départ du dernier joueur est testé au niveau de `PlayerState`, mais pas encore la partie complète
- Test de charge : 25 zombies actifs et mesure de la fréquence d'images
- Un fichier de tests par nouveau module (inventaire, économie, base)
