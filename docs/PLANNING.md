# Planning, répartition du temps et suivi

## Répartition du temps : code d'abord, assets ensuite

Le projet est un projet de **licence informatique** : la priorité est la programmation (IA, réseau, synchronisation, économie, architecture). Les modèles, sons et animations sont nécessaires pour un jeu fini, mais ne doivent pas grignoter le temps de gameplay.

Répartition visée sur l'année :

| Activité | Part du temps visée |
|---|---|
| Programmation des systèmes (vagues, IA, réseau, économie, base, classes) | ~70 % |
| Tests, documentation, rapports | ~15 % |
| Création / intégration d'assets (modèles, sons, animations) | ~15 % |

### Principe : générer ou récupérer plutôt que créer à la main

| Type d'asset | Stratégie |
|---|---|
| Personnages / zombies | Modèles R6 générés par code (déjà fait pour la V0) ; variantes par couleur, taille et accessoires simples |
| Décor | Pièces Roblox assemblées par code ; vraie carte construite avec des éléments simples (blocs, terrain Roblox) |
| Sons | Sons libres de droits de la bibliothèque Roblox (Creator Store), ou sons simples du commerce libres de droits |
| Animations | Animations par défaut de Roblox ; quelques mouvements par code avec `TweenService` |
| Interface | Construite par code (déjà fait pour le HUD de la V0) |
| Boss, armes | Assemblage de pièces simples + effets (particules, couleurs) pour les distinguer |

Les assets « créés pour le projet » du cahier des charges sont donc remplacés par des assets **générés par code ou assemblés à partir de ressources libres**, et créés à la main seulement si le temps le permet (mars). Ce choix est détaillé dans [ARCHITECTURE.md](ARCHITECTURE.md).

## Journal de bord

Je n'ai pas noté mes heures au jour le jour. Ce journal est donc **reconstitué** : les jours sont ceux où j'ai travaillé sur le projet (octobre : mercredi, jeudi et vendredi depuis le 9 octobre ; novembre : les 5, 6, 12, 13, 19, 20 et 27) et les durées sont des **estimations** (environ 4 h par jour). À partir de décembre, je note le temps réel à chaque séance.

| Date | Travail | Temps (estimé) |
|---|---|---|
| Ven 09/10 | Relecture du cahier des charges, choix de ce que doit faire la V0 (un personnage, une arme, des vagues, du multi de base), début du suivi du temps | 3 h |
| Mer 14/10 | Prise en main de Roblox Studio et de Luau : scripts serveur et client, notions de client / serveur, premiers essais | 4 h |
| Jeu 15/10 | Conception de l'architecture : le serveur décide, le client affiche ; découpage en modules ; choix de générer décor et zombies par code | 4 h |
| Ven 16/10 | Préparation du projet : dossier `src/`, fichier de réglages `Config`, premiers essais de décor | 4 h |
| Mer 21/10 | Réflexion sur la coopération : états du joueur (en vie, à terre, mort), réanimation, règle de défaite d'équipe | 4 h |
| Jeu 22/10 | Zombies : modèle fait par code, poursuite du joueur le plus proche, attaque | 4 h |
| Ven 23/10 | Pistolet : le client envoie le point visé, le serveur vérifie le tir et applique les dégâts | 4 h |
| Mer 28/10 | Installation des outils : Rojo (synchronisation avec Studio), Git et dépôt GitHub, `.gitignore` | 4 h |
| Jeu 29/10 | Mise en place du code dans le dépôt : états du joueur, zombies, pistolet, vagues, boucle de partie, interface, 19 tests automatiques, README et documentation | 4 h |
| Ven 30/10 | Test multijoueur à 2 clients, nouvelles captures d'écran, rédaction du rapport n°1 | 4 h |
| Jeu 05/11 | Relecture du code des vagues et de la mort d'équipe, préparation des tests à plusieurs joueurs | 4 h |
| Ven 06/11 | Parties d'essai : les zombies paraissent jaunes, liste des points à corriger | 4 h |
| Jeu 12/11 | Tests à 3 et 4 joueurs, refus du 5ᵉ joueur, éclairage adouci, mise à jour de `TESTS.md` | 4 h |
| Ven 13/11 | Préparation du joueur automatique (« bot ») pour mesurer la difficulté | 4 h |
| Jeu 19/11 | Parties de test avec le bot, mesures avec les valeurs d'origine | 4 h |
| Ven 20/11 | Réglage de la difficulté (`SpawnInterval`, `SpeedPerWave`), mesures notées dans `TESTS.md` | 4 h |
| Ven 27/11 | 19 nouveaux tests automatiques (cas limites : deux joueurs à terre, dernier joueur qui part, sauveteur qui tombe), 38 tests au total, mise à jour des documents, rapport n°2 | 4 h |

Total estimé : 17 jours, environ 67 h (octobre : 10 jours, 39 h ; novembre : 7 jours, 28 h).


### Décembre : inventaire, achats, ressources et premières améliorations de base

Objectif du mois : une progression complète pendant une session (argent et ressources gagnés, achats, base améliorée, tout remis à zéro à la fin).

Fait : argent et ressources, inventaire à capacité limitée, boutique, 4 armes, trousse de soins et gilet, 3 améliorations de base à 3 niveaux, interface (touche B), 98 vérifications automatiques (toutes réussies, comme les 38 précédentes) et une partie de test en solo.

Pas fait : les deux tests multijoueur de novembre avec un ami, l'équilibrage des prix sur plusieurs parties, et les barricades et défenses (elles demandent la vraie carte).

Style visuel (21/12) : décor post-apocalyptique de nuit, zombies variés, armes détaillées, effets (flash, sang, étincelles), sons, interface refaite. Aucun changement de gameplay.

Jours et durées de décembre : à compléter.
