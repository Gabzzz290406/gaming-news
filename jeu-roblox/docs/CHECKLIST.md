# Checklist du jeu

Tout ce que le jeu doit contenir pour être un vrai jeu de farm de créatures. `[x]` = fait, `[ ]` = à faire.
Priorité : **P1** avant la première sortie publique, **P2** juste après, **P3** plus tard.
À mettre à jour à chaque PR, avec le [journal](JOURNAL.md). **Toute nouvelle idée est ajoutée ici**, même si elle n'est pas encore décidée.

## 1. Boucle de jeu principale
- [x] Parcelle par joueur avec enclos (6 parcelles par serveur)
- [x] Créatures sauvages qui apparaissent et se promènent dans les zones
- [x] Capture en maintenant E, temps selon la rareté, vérifiée par le serveur
- [x] Créatures rares qui s'enfuient parfois
- [x] Argent gagné chaque seconde par les créatures de l'enclos
- [x] Revente d'une créature (F)
- [ ] **P1** Revenus hors ligne (plafonnés, ex. 2 h max, plus avec un pass)
- [ ] **P1** Ranger des créatures dans un sac quand l'enclos est plein (au lieu de devoir revendre)
- [ ] **P2** Créatures qui suivent le joueur (compagnon actif)
- [ ] **P2** Nourrir / soigner les créatures pour un bonus temporaire
- [ ] **P3** Créatures qui évoluent avec le temps (bébé → adulte → forme ultime)

## 2. Créatures
- [x] 24 créatures originales, 6 raretés (Commun → Mythique, plus Gardien)
- [x] Lot 1 des créatures de zone (feu vert de gabin, 2026-12-22) : Perlouche (Lagon), Scorillon (Volcan), Flocouette (Glace), Voltaupe (Foudre), Plumousse (Air), en pièces Roblox
- [ ] **P1** Lot 1 : tester dans Studio et valider noms et looks (gabin)
- [ ] Idée Claude : même chose pour les Cimes Étoilées et la Faille Prismatique, qui n'ont pas encore de petite créature à elles
- [ ] Idée Claude : que le tirage d'un gardien ait une chance fixe, pour qu'ajouter des créatures à une zone ne le rende pas plus rare
- [x] Modèles en pièces Roblox, générés par le code
- [x] Houlegrand v2 (formes lisses)
- [x] Idée de gabin : un gardien légendaire par zone élémentaire (rareté « Gardien »)
- [x] Gardiens ajoutés au jeu avec des modèles **provisoires** en pièces : Houlegrand (Mer), Fournaise (Volcan), Givrecorne (Glace), Tonnebouc (Foudre), Tourbillon (Air), Lumirion (Cieux), Iridor (Prisme)
- [ ] **P1** Méthode Blender proposée (pour chaque créature) :
  1. Fiche validée par gabin : silhouette, couleurs, taille, détails
  2. Modèle dans Blender piloté par Claude (formes lisses, peu de triangles pour Roblox)
  3. Couleurs et textures (peintes puis « bakées » en une texture)
  4. Squelette + animations : attente, marche, fuite, éclosion, joie
  5. Rendus d'aperçu envoyés à gabin, corrections jusqu'à validation
  6. Export FBX, import dans Studio (MeshPart + os + animations), test en jeu
  7. Les rendus Blender servent aussi d'icônes pour l'index et la boutique
- [ ] **P1** Modèle 3D Blender de Houlegrand (Mer), premier essai de la méthode
- [ ] **P1** Modèle 3D Blender de Fournaise (Volcan)
- [ ] **P1** Modèle 3D Blender de Givrecorne (Glace)
- [ ] **P1** Modèle 3D Blender de Tonnebouc (Foudre)
- [ ] **P1** Modèle 3D Blender de Tourbillon (Air)
- [ ] **P1** Modèle 3D Blender de Lumirion (Cieux)
- [ ] **P1** Modèle 3D Blender d'Iridor (Prisme)
- [ ] **P1** Animations des gardiens (déplacement, attente, capture) faites dans Blender
- [ ] **P1** Importer les modèles et animations dans Studio et remplacer les versions provisoires
- [ ] **P2** Gardiens pour la Prairie Douce et la Forêt Lumineuse ?
- [ ] **P2** Combat ou défi spécial pour capturer un gardien (au lieu d'un simple E)
- [ ] **P2** Iridor qui change de couleur en continu (arc-en-ciel animé)
- [ ] **P1** Passer les 12 premières créatures au style lisse de Houlegrand v2
- [ ] **P1** Atteindre ~40 créatures (au moins 5 par zone, 9 zones)
- [ ] **P1** Animations : marche, saut, idle, réaction à la capture
- [ ] **P2** Variantes rares (couleur dorée, arc-en-ciel, géante) qui multiplient le gain
- [ ] **P2** Vrais modèles 3D faits dans Blender pour les légendaires et mythiques
- [ ] **P2** Fusion : combiner des créatures pour en obtenir une plus rare
- [ ] **P3** Créatures d'événement (saisons, fêtes)

## 3. Monde et zones
- [x] 9 zones à débloquer dans l'ordre : Prairie Douce, Forêt Lumineuse, Lagon Profond (mer), Vallée de Braise (volcan), Pics Gelés (glace), Plaines Orageuses (foudre), Hautes Brises (air), Cimes Étoilées (cieux), Faille Prismatique (prisme)
- [x] ~~Portes qui s'ouvrent seulement pour le joueur qui a payé~~ (supprimées le 2026-12-21)
- [x] **P1** **Décision de gabin** : plus de portes à débloquer. Toutes les zones sont ouvertes, mais **un monstre nous poursuit**, de plus en plus dangereux selon la zone. Proposition de fonctionnement :
  - Un monstre par zone (créature originale, à dessiner dans Blender plus tard), qui rôde, repère le joueur et le poursuit
  - Plus la zone est loin, plus il est rapide, voit de loin, est nombreux et reste longtemps en chasse
  - Les œufs ramassés vont dans un **sac** ; ils ne sont en sécurité qu'une fois ramenés à l'enclos
  - **Idée de gabin** : on peut porter plusieurs œufs à la fois, mais chacun alourdit le joueur et fait baisser sa vitesse (plus on en porte, plus le monstre a de chances de nous rattraper). **Décidé** : le jeu passe aux œufs. On ramasse des œufs dans les zones, ils éclosent en créatures une fois ramenés à l'enclos (remplace la capture au filet dans le code actuel).
  - Si le monstre t'attrape : retour au village et tu perds tout ou partie du sac (risque contre récompense)
  - Zones sûres : le village et des abris (feux de camp, huttes) où le monstre ne rentre pas
  - L'argent sert à s'équiper pour survivre plus loin : bottes de vitesse, répulsif, lanterne, bouclier, sac plus grand, filet plus rapide
  - Le monstre réagit au bruit ou à la lumière (s'accroupir, se cacher dans les buissons)
  - Remplace les portes dans le code actuel (WorldService, UpgradeService, WorldController)
- [x] Décor simple généré (arbres, rochers)
- [ ] **P1** Vrai décor par zone (ambiance, couleurs, sons, lumière)
- [x] **P1** Idée de gabin : la carte est **une grande terre** (un continent) au lieu d'une ligne de zones. Proposition de disposition :
  - Village central avec les parcelles des joueurs
  - Prairie Douce et Forêt Lumineuse autour du village (début du jeu)
  - Lagon Profond sur la côte, Vallée de Braise au pied d'un volcan, Pics Gelés dans les montagnes
  - Plaines Orageuses sur un plateau, Hautes Brises et Cimes Étoilées sur des îles flottantes au-dessus du continent
  - Faille Prismatique dans un grand cratère au centre ou au bout du monde (zone finale)
  - Frontières naturelles entre les zones (rivières, falaises, ponts) au lieu de murs ; pas de portes, c'est le monstre qui rend chaque zone dangereuse
- [x] **P1** Chemins et repères visibles de loin (volcan, montagne, îles) pour se repérer *(chemins de terre depuis le village, panneaux, volcan et montagnes ; à embellir)*
- [ ] **P2** Carte du monde à l'écran et téléportation vers les zones débloquées
- [x] **P2** Terrain Roblox (Terrain) sculpté plutôt que des blocs : relief, eau, herbe *(première version générée par le code)*
- [x] Zone océan pour Houlegrand (Lagon Profond)
- [ ] **P1** Vraie eau dans le Lagon Profond et créatures aquatiques en plus
- [x] **P1** Décor propre à chaque zone élémentaire (lave, neige, orage, nuages, cristaux) *(première version : lave, neige, cristaux, palmiers, nuages, paratonnerres)*
- [ ] **P2** Cycle jour / nuit (certaines créatures sortent la nuit, comme Brindelune)
- [ ] **P2** Météo (pluie, orage, neige) qui fait apparaître des créatures spéciales
- [ ] **P3** Zones secrètes cachées

## 4. Progression et économie
- [x] Améliorations : zone suivante, places d'enclos (6 → 30), 5 filets
- [ ] **P1** Équilibrage des prix et des gains (courbe de progression testée)
- [ ] **P1** Rebirth (recommencer avec un bonus permanent)
- [ ] **P2** Deuxième monnaie (gemmes) pour les objets rares
- [ ] **P2** Améliorations du joueur : vitesse de course, zone de détection
- [ ] **P2** Objets consommables : appât, potion de chance, filet en or
- [ ] **P3** Décorations de parcelle avec bonus

## 5. Collection et objectifs
- [ ] **P1** Index (encyclopédie) des créatures trouvées, avec récompenses
- [ ] **P1** Quêtes quotidiennes
- [ ] **P2** Succès et titres
- [ ] **P2** Récompense de connexion quotidienne
- [ ] **P3** Passe de saison

## 6. Multijoueur et social
- [x] Annonces au serveur pour les captures légendaires et mythiques
- [ ] **P1** Classements (argent, captures, créatures rares)
- [ ] **P2** Échanges de créatures entre joueurs (sécurisés)
- [ ] **P2** Visiter la parcelle des autres
- [ ] **P3** Événements de serveur (créature boss que tout le monde capture ensemble)

## 7. Interface et confort
- [x] HUD : argent, gain par seconde, enclos, filet
- [x] Panneau Améliorations
- [x] Messages à l'écran (captures, erreurs, achats)
- [ ] **P1** Tutoriel pour les nouveaux joueurs
- [ ] **P1** Interface adaptée au téléphone et à la tablette
- [ ] **P1** Inventaire / sac des créatures
- [ ] **P2** Paramètres (son, musique, qualité)
- [ ] **P2** Interface plus belle (icônes, animations, thème)

## 8. Son et effets
- [ ] **P1** Musique par zone
- [ ] **P1** Sons : capture, argent, achat, erreur, fuite
- [ ] **P2** Effets de particules (capture, rareté, déblocage de zone)

## 9. Monétisation (Robux)
- [ ] **P2** Game Passes : VIP (x2 argent), enclos plus grand, revenus hors ligne plus longs
- [ ] **P2** Produits : potions de chance, argent, capture instantanée
- [ ] **P2** Codes promo
- [ ] **P3** Bonus de groupe Roblox

## 10. Technique et sécurité
- [x] Structure Rojo + Luau, services et contrôleurs chargés automatiquement
- [x] Sauvegarde DataStore avec essais répétés et sauvegarde automatique
- [x] Tous les achats et captures vérifiés par le serveur
- [x] Vérification automatique du code sur GitHub (StyLua, Selene, Rojo)
- [x] Graphe du projet (graphify) et journal mis à jour automatiquement
- [ ] **P1** Tester le jeu dans Roblox Studio (jamais fait pour l'instant)
- [ ] **P1** Protéger les sauvegardes contre la perte (verrou de session, ex. ProfileStore)
- [ ] **P1** Anti-triche : limiter le spam des RemoteEvents
- [ ] **P2** Panneau admin (donner de l'argent, faire apparaître une créature)
- [ ] **P2** Tests automatiques des systèmes
- [ ] **P2** Performances : limiter les créatures animées loin des joueurs

## 11. Outils sur le PC de gabin
- [x] Blender 5.3 + Blender MCP (addon activé dans Blender, branché à Claude et VS Code)
- [x] Roblox Studio MCP branché à Claude (reste à cocher « Enable Studio as MCP server » dans l'Assistant de Studio)
- [x] Rokit, Rojo 7.8.1, Selene, StyLua + plugin Rojo dans Studio
- [x] Copie du projet sur le PC : C:\Users\gabin\Documents\gaming-news (branche claude/project-thread-hi2720)

## 12. Sortie
- [ ] **P1** Nom définitif du jeu
- [ ] **P1** Icône et miniatures
- [ ] **P1** Description de la page du jeu
- [ ] **P2** Bêta avec quelques joueurs, puis équilibrage
- [ ] **P2** Publication publique

## 14. Mutations à fabriquer (idée de gabin)
Contrairement aux autres jeux, les mutations ne tombent pas au hasard : on les **fabrique** avec des ressources qu'on **farme**.
- [ ] **P1** Ressources par zone (« essences ») à récolter : fleurs de la Prairie, sève de la Forêt, perles du Lagon, pierres de lave, éclats de givre, étincelles d'orage, plumes de vent, poussière d'étoile, fragments de prisme
- [ ] **P1** Points de récolte dans chaque zone (plantes, rochers, cristaux) qui repoussent avec le temps ; les créatures capturées donnent aussi un peu d'essence
- [ ] **P1** Atelier de mutation sur la parcelle : on choisit une créature + une recette, la fabrication prend du temps
- [ ] **P1** Mutations élémentaires : Givrée, Ardente, Orageuse, Abyssale, Venteuse, Céleste, Prismatique (bonus de gain + look : couleur, aura, particules)
- [ ] **P2** Combinaisons : deux mutations sur une créature donnent une mutation supérieure (ex. Givrée + Ardente = Vapeur)
- [ ] **P2** Livre de recettes : les recettes se découvrent en essayant, puis restent notées
- [ ] **P2** Cœurs de gardien : ressource rare obtenue grâce aux gardiens, nécessaire pour les meilleures mutations
- [ ] **P2** Améliorer l'atelier (fabrication plus rapide, plusieurs à la fois)
- [ ] **P3** Mutations d'événement (saisons, météo)

## 15. Bonnes idées des meilleurs jeux de farm Roblox (recherche du 2026-12-21)
Mécaniques qui font le succès de Grow a Garden, Bee Swarm Simulator, Pet Simulator 99 et Adopt Me, adaptées à notre jeu (on reprend les idées, jamais le contenu).

**Boucle et progression**
- [ ] **P1** Pouvoir atteindre la zone suivante en une ou deux sessions (courbe de prix calibrée), puis un premier rebirth dès la première session longue *(Pet Sim)*
- [ ] **P1** Revenus hors ligne plus faibles que le jeu actif (ex. 50 %), plafonnés, pour que revenir reste intéressant *(Pet Sim 99)*
- [ ] **P1** Créatures de l'enclos qui récoltent toutes seules les essences proches (auto-récolte) *(Pet Sim 99, Bee Swarm)*
- [ ] **P2** Rebirth « faille » : recommencer pour un multiplicateur permanent, présenté comme un investissement *(Pet Sim 99)*
- [ ] **P2** Difficulté qui suit la puissance du joueur (créatures plus fuyantes, zones plus dures) *(Bee Swarm)*
- [ ] **P2** Boucles sur plusieurs durées : minute (capture), heure (fabrication de mutation), jour (quêtes), semaine (événement)

**Créatures et collection**
- [ ] **P1** Emplacements vides visibles dans l'index : l'envie de compléter la collection *(effet de collection incomplète)*
- [ ] **P1** Variantes « Dorée » / « Arc-en-ciel » fabriquées en combinant plusieurs exemplaires de la même créature *(Adopt Me : Neon / Mega Neon)*
- [ ] **P2** Créatures qui grandissent avec le temps passé dans l'enclos (bébé → adulte), avec bonus *(Adopt Me)*
- [ ] **P2** Variantes « surdouées » très rares à la capture avec un bonus caché *(Bee Swarm : gifted)*
- [ ] **P2** Rotation des créatures : certaines ne sont disponibles que pendant un temps, puis deviennent rares et précieuses à l'échange *(Adopt Me)*
- [ ] **P2** Compagnon : une créature favorite qui suit le joueur et l'aide (bonus de vitesse, de capture) *(pets compagnons)*
- [ ] **P3** Objet de fin de jeu à statistiques aléatoires qu'on peut relancer (ex. amulette de dresseur) *(Bee Swarm)*

**Météo et événements**
- [ ] **P1** Météo par zone (pluie, orage, neige, aurore) qui fait apparaître des créatures spéciales et booste certaines mutations *(Grow a Garden)*
- [ ] **P1** Événements limités dans le temps avec créatures et mutations exclusives (Halloween, Noël, été) *(Grow a Garden, Bee Swarm)*
- [ ] **P2** Défis chronométrés qui se rechargent (ex. une fois par heure) *(Bee Swarm)*
- [ ] **P2** Événements annoncés à l'avance dans un calendrier, sans punir ceux qui ratent un jour

**Social**
- [ ] **P1** Inviter des amis et s'offrir des objets *(Grow a Garden)*
- [ ] **P2** Échanges sécurisés de créatures (avec confirmation des deux côtés)
- [ ] **P2** Afficher la réussite des autres : annonces, classements, parcelles visitables *(preuve sociale)*

**Confort et ressenti**
- [ ] **P1** Chiffres flottants qui grossissent avec la valeur gagnée, animations courtes et douces
- [ ] **P1** Sons courts et lumineux de récolte, son plus aigu pour les raretés
- [ ] **P1** Belle animation de capture (et de fabrication de mutation)
- [ ] **P1** Téléportation en un bouton entre la parcelle, l'atelier et les zones *(Grow a Garden)*
- [ ] **P1** Démarrage sans friction : on joue dans les 30 premières secondes *(Murder Mystery 2)*
- [ ] **P1** Fonctionner sur téléphones peu puissants

**Monétisation honnête**
- [ ] **P2** Jouable entièrement sans Robux, pas de mur payant *(Grow a Garden)*
- [ ] **P2** Game Passes, boosts temporaires, serveurs VIP, passe d'événement
- [ ] **P3** Présence de l'équipe sur Discord et YouTube (annonces de mises à jour)

## 13. Idées en vrac (pas encore classées)
- [x] Décision de gabin (2026-12-21) : style low-poly pastel (dalles lavande, falaises en blocs, eau turquoise plate), validé dans Blender puis fait dans Roblox
- [x] Décision de gabin (2026-12-21) : map fermée par une ceinture de falaises
- [ ] Prochaine étape (gabin) : modéliser les animaux dans Blender
  - [x] v1 des 4 communs (Mousselin, Gloupi, Pétalou, Caillouc) : modèles, textures mouchetées, auras, étincelles, animations de déplacement (à valider par gabin)
  - [x] v1 du dragon bleu des éclairs (idée de gabin) : vol, éclairs, metaballs (à valider ; rareté et zone à décider, sans doute Plaines Orageuses)
  - [x] Dragon lunaire original (idée de gabin, inspirée d'une image d'un autre jeu, sans le copier) : corps bleu nuit étoilé, cornes en croissant, crinière d'énergie, anneaux dorés, aura, vol (à valider)
  - [ ] Idée de gabin (2026-12-21) : notre propre « skill » de création de créatures, sans IA ni site externe : une bibliothèque Blender (textures prédéfinies choisies par gabin, pièces de corps réutilisables, auras, animations marche/saut/vol) + une fiche par créature + un skill Claude qui suit la procédure. Proposé, en attente de son feu vert
    - [x] Texture choisie n°1 (exemple de gabin) : « mur à carreaux » : petits carrés en relief léger avec une petite encoche sombre dans chacun, deux tons orange et brun, lignes de joint fines (réf. project-files/references/texture-mur-carreaux.png) : refaite (image + matériau Blender + StyleKit.studs)
    - [x] Studs intégrés à la maquette Blender (module Lagon), à valider par gabin
    - [x] Dragon lunaire passé en studs (à valider)
    - [x] Dragon v2 « Nocturne » : nouvelle méthode (squelette Skin), massif et détaillé, en studs (à valider ; ensuite : vol, et même méthode pour les autres monstres)
    - [ ] DÉCISION de gabin (2026-12-21) : les monstres auront « un peu » cette texture studs aussi (carreaux plus petits et plus discrets sur les corps arrondis). À appliquer aux 4 communs et aux dragons quand il dit « vas-y »
    - [x] Vraies textures Roblox Studio (studs.dds + relief Plastic) branchées dans le kit Blender (demande de gabin)
    - [ ] 5 créatures de zone en textures Roblox : script `blender/creatures_zones.py` écrit, à lancer sur le PC de bureau de gabin puis à valider
    - [ ] Retouches proposées par Claude (à décider) : éclaircir Scorillon, remonter les disques des yeux de Flocouette, ajouter un sourire à Perlouche
    - [ ] Côté Roblox : avec les vrais studs, on peut utiliser directement les surfaces/matériaux Roblox au lieu d'importer notre image (à décider)
    - [ ] Importer studs_overlay.png dans Roblox (gabin, Studio) et coller l'id dans StyleKit.STUDS_TEXTURE ; décider où l'utiliser (falaises, dalles, enclos ?)
  - [ ] Pipeline IA choisi par gabin (2026-12-21) : image concept (FLUX) de notre créature, puis modèle 3D texturé (Hunyuan3D-2.1), puis aura et vol dans Blender. Concepts du dragon lunaire faits ; il faut un jeton Hugging Face gratuit pour la 3D (quota anonyme épuisé). Clé d'essai Rodin de l'addon : vide
  - [ ] Avis de gabin (2026-12-21) : dragon v1 « pas de belle qualité ». Idée : passer par un générateur 3D par IA (Meshy, Tripo, Rodin, déjà reliés à l'addon Blender ; ou Roblox Cube dans Studio ; ou Hunyuan3D gratuit), puis retouche, rig et animation dans Blender
  - [ ] Ensuite : les rares, épiques, légendaires, mythiques, puis les 7 gardiens et les 9 monstres
  - [ ] Passage dans Roblox : export FBX des modèles + animations, auras en ParticleEmitter / PointLight
- [ ] Module Blender « Lagon » v1 (dalles mouchetées, bassin, falaises) : à valider par gabin, puis intégrer dans Roblox (export des textures en images ou des modèles)
- [ ] Idée : remplacer plus tard les pièces du décor par de vrais modèles Blender importés (falaises, dalles, arbres) pour encore plus de détails
- [ ] Idée : mieux ajuster les dalles de la place (formes en trapèze, sans trous triangulaires)
- [ ] Idée : ajouter du relief et des petits détails entre les zones (le sol entre elles est encore plat et vide)
- [ ] À faire après le premier test (2026-12-21) : modèle Blender des 9 monstres (Grignoc, Ombrefeuille, Mâchemarée, Cendragor, Givrecroc, Foudrogue, Rafaleur, Nébulos, Fractaal), sons de poursuite, animation d'éclosion
- [ ] Idée Claude : montagnes et plateau plus naturels (Terrain sculpté à la main dans Studio ou heightmap)
- [ ] Idée Claude : flèche ou boussole vers sa parcelle quand le sac est plein
- [ ] Idée (question de gabin, 2026-12-21) : style « voxel / pixel art » comme certains jeux de farm : sol en cases avec petites textures pixel (16×16 / 32×32) faites dans Blender ou MagicaVoxel, ambiance sombre avec lumières colorées, Neon et Bloom
- [ ] Idée de gabin : échelle de rareté complète et lisible. Proposition : ajouter « Peu commun » entre Commun et Rare, et « Secret » entre Mythique et Gardien, avec une couleur et un effet visuel par palier (contour, aura, particules), affichés partout (étiquette, index, annonces)
- [ ] Vraie créature « géant des océans » en modèle 3D Blender (suite de Houlegrand)
- [ ] Rendu d'aperçus 3D des créatures hors de Studio pour valider les modèles avant de jouer (déjà possible côté Claude)
