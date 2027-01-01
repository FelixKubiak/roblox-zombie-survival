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

### Économie, inventaire, boutique et base (décembre)

Fichier : `src/server/Tests/EconomyTests.luau`. Lancement :

```lua
require(game.ServerScriptService.Tests.EconomyTests)()
```

Il utilise de faux joueurs et un faux stock commun, donc il ne touche pas à la vraie partie. Il vérifie surtout que le serveur **refuse** les demandes invalides.

| Cas testé | Résultat attendu |
|---|---|
| Argent : montant négatif, décimal, NaN, infini ou texte | Refusé, argent inchangé |
| Dépenser plus que ce qu'on a, ou un montant négatif | Refusé (pas de création d'argent) |
| Ressource inconnue, quantité négative | Refusée |
| Paiement avec assez d'argent mais pas assez de bois | Refusé, rien n'est débité |
| Tirage des ressources sur un zombie | Toutes ou aucune, selon le tirage |
| Prime de vague | Même montant pour chaque joueur |
| Inventaire : objet inconnu, identifiant qui n'est pas du texte | Refusé |
| Deux fois la même arme, 4ᵉ trousse de soins, inventaire plein | Refusé |
| Gilet | Protection 0,3, remise à 0 s'il est retiré |
| Achat sans argent, inventaire plein, joueur à terre | Refusé, argent non débité |
| Achat valide | Objet reçu, argent débité |
| Trousse de soins à pleine vie / blessé | Pas gaspillée / soigne sans dépasser la vie max |
| Deux demandes d'achat trop rapprochées | La deuxième est ignorée |
| Amélioration sans ressources, au-delà du niveau 3, inconnue | Refusée, rien n'est débité |
| Atelier, stockage, poste de soins | Dégâts, emplacements et soin du bon niveau |
| Poste de soins | Soigne près de la base, pas loin, pas un joueur à terre |
| Gilet et dégâts | 50 % de protection : 20 dégâts font 10 PV |
| Partie type : 8 kills et 2 vagues | Argent total correct, achat du pistolet-mitrailleur possible |

Dernier résultat (20 décembre) : **98 réussis, 0 échoué.** Les 38 tests précédents passent toujours.

## 2. Tests en jeu (solo)

Faits dans Studio avec une vraie partie :

- Le joueur reçoit le pistolet et les zombies viennent vers lui
- Un tir valide fait des dégâts et le kill est compté au bon joueur
- Quand la vague est finie, la pause démarre puis la vague suivante
- Mort du joueur : écran de défaite, puis nouvelle partie (vague 1, kills à zéro, arme redonnée)
- Un joueur à terre ne peut plus tirer, le serveur refuse le tir

Partie de décembre (20 décembre, solo, avec les vrais canaux réseau du client) :

- 4 kills à la vague 1 : 4 × 10 $ + prime de vague 25 $ = 65 $, et des ressources dans le stock commun
- Achat refusé sans assez d'argent (message « Pas assez d'argent ou de ressources »), achat accepté ensuite et argent débité
- Demandes invalides (nombre, table, objet inconnu, amélioration inconnue) : refusées avec un message, rien ne change
- Achats du pistolet-mitrailleur, du fusil à pompe, du gilet et du fusil de précision : les armes arrivent dans la barre d'objets, la dernière achetée est équipée, protection à 0,3 avec le gilet
- Inventaire plein (5/5) : achat refusé sans débiter ; après l'amélioration du stockage (niveau 1), la 6ᵉ place permet l'achat
- Améliorations de base : argent et ressources débités (stock de bois 40 → 27, métal 40 → 35, comme prévu)
- Atelier niveau 1 : un tir de pistolet-mitrailleur fait 15,4 dégâts (14 × 1,1)
- Trousse de soins utilisée sur un joueur blessé : consommée ; à pleine vie : refusée
- Défaite puis nouvelle partie : argent à 0, inventaire = pistolet seul, armes retirées, protection 0, base niveau 0, ressources à 0
- Interface (côté client) : panneau argent / ressources / inventaire et boutique créés, aucune erreur dans la console

Le 21/12, après le travail sur le style (décor, zombies, armes, interface, sons), les 38 et 98 vérifications passent toujours. Le rendu a été contrôlé par captures d'écran en jeu : décor de nuit, zombies, arme en main, HUD, boutique.

Pas vérifié : si les sons sont bien audibles (seulement vérifié qu'ils se chargent), l'équilibrage des prix sur plusieurs parties, et les performances avec beaucoup de zombies et d'effets.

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

- Regarder l'interface de la boutique (touche B) avec une capture d'écran et l'ajuster si besoin
- Les deux tests restants du mois de novembre, avec un ami (revenir après être tombé, joueurs distants)
- Mesurer le prix des objets et des améliorations sur plusieurs parties (équilibrage)
- Tester `GameManager` (défaite, reconnexion) avec de faux joueurs : le départ du dernier joueur est testé au niveau de `PlayerState`, mais pas encore la partie complète
- Test de charge : 25 zombies actifs et mesure de la fréquence d'images
- Un fichier de tests par nouveau module (inventaire, économie, base)
