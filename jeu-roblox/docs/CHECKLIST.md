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
- [x] 19 créatures originales, 6 raretés (Commun → Mythique, plus Gardien)
- [x] Modèles en pièces Roblox, générés par le code
- [x] Houlegrand v2 (formes lisses)
- [x] Idée de gabin : un gardien légendaire par zone élémentaire (rareté « Gardien »)
- [x] Gardiens ajoutés au jeu avec des modèles **provisoires** en pièces : Houlegrand (Mer), Fournaise (Volcan), Givrecorne (Glace), Tonnebouc (Foudre), Tourbillon (Air), Lumirion (Cieux), Iridor (Prisme)
- [ ] **P1** Modèle 3D Blender de Houlegrand (Mer)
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
- [x] Portes qui s'ouvrent seulement pour le joueur qui a payé
- [x] Décor simple généré (arbres, rochers)
- [ ] **P1** Vrai décor par zone (ambiance, couleurs, sons, lumière)
- [x] Zone océan pour Houlegrand (Lagon Profond)
- [ ] **P1** Vraie eau dans le Lagon Profond et créatures aquatiques en plus
- [ ] **P1** Décor propre à chaque zone élémentaire (lave, neige, orage, nuages, cristaux)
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
- [ ] Blender + Blender MCP
- [ ] Roblox Studio MCP
- [ ] Rokit, Rojo, Selene, StyLua + plugin Rojo dans Studio
- [ ] Copie du projet sur le PC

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

## 13. Idées en vrac (pas encore classées)
- [ ] Idée de gabin : échelle de rareté complète et lisible. Proposition : ajouter « Peu commun » entre Commun et Rare, et « Secret » entre Mythique et Gardien, avec une couleur et un effet visuel par palier (contour, aura, particules), affichés partout (étiquette, index, annonces)
- [ ] Vraie créature « géant des océans » en modèle 3D Blender (suite de Houlegrand)
- [ ] Rendu d'aperçus 3D des créatures hors de Studio pour valider les modèles avant de jouer (déjà possible côté Claude)
