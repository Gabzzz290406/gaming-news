# Journal du projet

Tout ce qui a été décidé et livré, du plus récent au plus ancien. À compléter à chaque PR : ce fichier est lu par graphify et sert de mémoire au projet.

## 2026-12-22 : Les 5 créatures de zone dans Blender, en textures Roblox (pas encore rendu)
- **Demande de gabin** : utiliser directement les textures de Roblox Studio dans Blender, sur son PC de bureau.
- `blender/creatures_zones.py` (collection `Creatures_Zones`) : lit les formes et couleurs dans `ZoneCreatureModels.luau`, donc Blender suit le jeu sans rien recopier. Plots de 0,3 (comme le dragon) sur les grandes pièces ; yeux, griffes, perle et lumières restent lisses. S'arrête avec un message si `.studio/roblox_textures/` manque, au lieu de prendre le dessin maison.
- Écrit sur un PC sans Blender : formes, positions et couleurs contrôlées, mais le script n'a jamais tourné dans Blender. À lancer sur le PC de bureau.

## 2026-12-22 : Cinq créatures de zone (à tester dans Studio)
- **Feu vert de gabin** pour un premier lot de 5 créatures originales, une par zone élémentaire. Noms provisoires.
- **Perlouche** (Rare, Lagon) : bébé tortue avec une perle. **Scorillon** (Rare, Volcan) : scarabée de lave refroidie. **Flocouette** (Rare, Glace) : chouette de neige. **Voltaupe** (Épique, Foudre) : taupe aux griffes électriques. **Plumousse** (Épique, Air) : nuage à plumes qui flotte.
- Silhouettes dans `src/shared/ZoneCreatureModels.luau` (20 à 30 pièces chacune), sur le même principe que les gardiens. Ajoutées aux œufs de leur zone.
- Comme elles partagent les tirages de la zone, les autres créatures y sortent un peu moins souvent. Le plus visible : Tourbillon passe d'environ 2,6 % à 1,6 % des œufs des Hautes Brises.
- Codé sur un PC sans Studio, Rojo, StyLua ni Selene : géométrie vérifiée par un aperçu 3D, pas encore essayée en jeu.

## 2026-12-21 : Vraies textures de Roblox Studio dans Blender (demande de gabin)
- **Demande de gabin** : se baser sur les textures de base de Roblox Studio et les adapter à Blender.
- Copiées depuis l'installation de Studio sur son PC vers `.studio/roblox_textures/` (hors GitHub, ce sont des fichiers de Roblox) : `studs.dds` (planche des surfaces : studs, inlets, soudures) et le matériau Plastic (couleur, relief). `.studio/convert_roblox_tex.py` en tire `studs_tile.png` (2 x 2 plots), `studs_normal.png` (relief, recalculé depuis le format compressé de Roblox) et `joints.png` (nos lignes de joint).
- `kit_textures.studs_material` les utilise automatiquement quand elles sont présentes (sinon notre dessin maison) : plots en « Overlay » sur la couleur comme Roblox teinte ses pièces, vrai relief des plots, joints. Piège : les images grises doivent être lues en Non-Color, sinon tout devient trop sombre.
- Module Lagon et dragon v2 refaits avec ces textures, rechargés dans le Blender de gabin.

## 2026-12-21 : Dragon v2 « Nocturne », style massif en studs (demande de gabin, à valider)
- **Avis de gabin** : le dragon lunaire « ne ressemble pas à un dragon du tout ». Il a montré un monstre d'un autre jeu comme exemple de niveau attendu (gros, détaillé, propre, en studs). On ne copie pas ce monstre : on garde l'esprit (silhouette massive, couleurs très contrastées, détails dorés).
- Nouvelle méthode, `blender/dragon_v2.py` (collection `Dragon_V2`) : un squelette de points avec une épaisseur par point, habillé par le modificateur Skin puis lissé. Ça donne une vraie silhouette de dragon : long cou, tête avec museau, gueule ouverte et mâchoire, poitrail, pattes avant et arrière, longue queue.
- Couleurs selon la position des faces : corps bleu nuit, ventre/poitrail et masque du museau clairs. Le tout en texture studs.
- Détails : yeux cyan en amande avec pupille fendue et sourcils fâchés, cornes dorées en arrière, cornes de joue, croissant de lune doré sur le front, dents et crocs, langue, narines, épines dorées sur le dos, fer de lance doré au bout de la queue, griffes blanches, bracelets d'or aux pattes, grandes ailes de chauve-souris (os + membrane festonnée).
- Petite animation de repos (respiration, ailes qui bougent). Pas encore de vol.

## 2026-12-21 : Dragon lunaire en texture studs (demande de gabin)
- **Décision de gabin** : nos monstres prennent aussi la texture studs. Premier essai sur le dragon lunaire : peau, ventre et ailes en petits carreaux studs (0,3 m, plus petits que sur les murs), couleurs éclaircies pour qu'il se lise la nuit. Cornes, crinière, anneaux et aura inchangés. `DRAGON_STUDS = False` pour revenir aux écailles étoilées.

## 2026-12-21 : Texture « studs » recréée (demande de gabin, à valider)
- **Demande de gabin** : reproduire le mur à carreaux qu'on voit dans beaucoup de jeux Roblox récents. D'après le DevForum, c'est la texture de la Baseplate avec la vieille texture « Studs » posée par-dessus en semi-transparence.
- On l'a refaite nous-mêmes : `tools/make_studs_texture.py` dessine `assets/textures/studs_overlay.png` (un carreau transparent : joints, plot carré au centre, reflet clair en haut et en bas, bords bleutés, ombre douce). La couleur vient de dessous, donc une seule image sert pour toutes les couleurs.
- Blender : `blender/kit_textures.py`, `studs_material(nom, couleur, tile)` (projection boîte, légère variation de teinte par carreau, petit relief). Lancé seul, il rend un mur test orange/brun.
- **Intégrée au module Lagon à la demande de gabin** : dalles, bordure, falaises, mousse et blocs passent en carreaux studs de leur couleur (`MODULE_STUDS = False` pour revenir aux points). Chargé dans son Blender.
- Roblox : `StyleKit.studs(part, tile)` pose la texture sur les 6 faces. Inactif tant que l'image n'est pas importée dans Roblox et son id collé dans `StyleKit.STUDS_TEXTURE`.

## 2026-12-21 : Dragon lunaire, notre version (demande de gabin, à valider)
- **Demande de gabin** : s'approcher le plus possible d'un dragon lunaire vu dans un autre jeu, avec une petite aura et une animation de vol. On ne copie pas la créature d'un autre jeu : on fait un dragon **original** dans le même esprit.
- `blender/dragon_lunaire.py` (collection `Dragon_Lunaire`, repris de `dragon_eclair.py`) : corps bleu nuit moucheté d'étoiles, ventre plus clair, cornes dorées courbées en croissant de lune, crinière d'énergie blanche qui ondule et crépite le long du cou et du dos, petit croissant de lune doré au bout de la queue, deux anneaux dorés avec perles lumineuses qui tournent autour de lui, aura fine sur les bords, lumière lunaire qui respire, étincelles. Ambiance de nuit pour les rendus.
- Premier essai trop éblouissant (crinière et aura cachaient le corps) : lueurs baissées, corps et ailes éclaircis, un anneau en moins.

## 2026-12-21 : Dragon bleu des éclairs dans Blender (demande de gabin, à valider)
- **Demande de gabin** : un dragon bleu avec des éclairs autour de lui et une animation de vol, avec les mêmes textures que le reste.
- `blender/dragon_eclair.py` (collection `Dragon_Eclair`) : peau bleue mouchetée faite en metaballs (corps, cou, tête et queue fusionnent sans coutures), ventre clair, yeux jaunes lumineux, cornes blanches, crête et pointe de queue dorées, grandes ailes à membrane, pattes repliées avec griffes.
- Neuf éclairs en zigzag qui clignotent autour de lui, une lumière bleue qui palpite, des étincelles et un halo au rendu.
- Vol en boucle : battements d'ailes (montée lente, descente forte), corps qui monte quand les ailes descendent, queue qui ondule en vague, grand cercle penché au-dessus de la place.
- Vidéo rendue image par image puis assemblée avec ffmpeg (l'export vidéo direct de Blender restait bloqué).

## 2026-12-21 : Les 4 créatures communes dans Blender (à valider par gabin)
- **Feu vert de gabin** : intégrer les animaux avec de beaux rendus, de belles animations de déplacement, de belles textures et des auras lumineuses.
- `blender/creatures_communs.py` (collection `Creatures_Communs`, posée sur la place du module Lagon) :
  - **Mousselin** : boule de mousse mouchetée avec trois feuilles, avance en petits rebonds écrasés. Aura verte.
  - **Gloupi** : goutte d'eau translucide avec un cœur lumineux et deux antennes brillantes, avance par grands sauts élastiques. Aura bleue.
  - **Pétalou** : fleur qui marche (visage jaune, 8 pétales roses, tige, bras-feuilles), jambes en balancier et tête qui se dandine. Aura rose.
  - **Caillouc** : caillou têtu avec sourcils froncés, tache de mousse et quatre pattes, se dandine. Aura dorée.
- Pour tous : grands yeux avec reflet, joues roses, aura (bulle lumineuse sur les bords, cercle de lumière au sol, petite lampe colorée), étincelles qui flottent, effet de halo (bloom) au rendu. Les animations bouclent sur 4 s et chaque créature tourne autour de la place.
- Rien n'est encore dans Roblox : gabin valide d'abord dans Blender.

## 2026-12-21 : Module Blender « Lagon » v1 (à valider par gabin)
- Claude est maintenant branché au Blender ouvert de gabin (addon MCP, port 9876). Il a fallu recopier l'addon depuis Blender lui-même : l'app Claude range AppData dans son propre dossier.
- **Demande de gabin** : des textures de qualité aux couleurs vives, avec les petits points visibles sur les plaques, et un module inspiré de son image (place en dalles, bassin turquoise, falaises herbues).
- `blender/module_lagon.py` : matériaux procéduraux mouchetés (deux couches de points clairs et sombres + taches douces, teinte qui varie un peu par dalle), place en anneaux (centre sombre, bord clair, bordure continue), eau turquoise avec vaguelettes, nénuphars et fleurs, blocs dans l'eau, falaises en terrasses avec mousse épaisse, fougères.
- Tout est dans la collection `Module_Lagon` de sa scène, refaite à chaque lancement. Rien n'est encore intégré dans Roblox : gabin valide d'abord dans Blender.
- **Règle de gabin** : attendre son ordre avant de commencer quoi que ce soit.

## 2026-12-21 : Style low-poly pastel et map fermée (testé dans Studio)
- **Décision de gabin** : le terrain réaliste ne lui plaît pas. Il a envoyé une image de référence : dalles de pierre lavande en cercles, falaises en blocs empilés avec de l'herbe dessus, eau turquoise plate, lumière douce. Il veut aussi une **map fermée**.
- Le style a d'abord été validé dans Blender (`blender/style_test.py`, rendu sans écran). gabin : « C'est génial, c'est un meilleur rendu ».
- Dans Roblox, la carte est refaite en pièces (plus de Terrain) avec `server/World/StyleKit` : palette pastel, place en dalles concentriques, falaises en blocs, arbres et fleurs en cubes, eau plate, nénuphars, cristaux.
- **Map fermée** : une cuvette d'herbe entourée de 3 rangées de falaises en terrasses (rayon 860), avec des murs invisibles derrière. Plus de mer à l'horizon.
- Le sol est dans un dossier `Ground` : les œufs et les monstres se posent dessus par rayon, et l'eau est ignorée.
- Testé dans Studio : la carte se construit (505 pièces de sol, ~4 500 de décor, 110 œufs, 17 monstres). La boucle complète marche toujours : ramasser, poursuite par Grignoc, dépôt, éclosion, +1 $/s.
- Prochaine étape annoncée par gabin : les animaux dans Blender.

## 2026-12-21 : Grande carte, œufs et monstres (testé dans Studio)
- **Carte** : un continent en terrain sculpté (mer, plages, collines). Village au centre avec 6 parcelles en cercle et une place (zone sûre). Les 9 zones sont autour : Prairie au sud, Forêt à l'ouest, Lagon sur la côte est avec de la vraie eau, Vallée de Braise avec un volcan, Pics Gelés en montagnes, Plaines Orageuses sur un plateau avec une rampe, Hautes Brises et Cimes Étoilées en îles volantes (on y monte par un courant ascendant), Faille Prismatique dans un cratère. Il y a des chemins depuis le village, des panneaux « Danger ★ » et 2 abris par zone.
- **Plus de portes** (décision de gabin) : toutes les zones sont ouvertes.
- **Œufs** (décision de gabin) : ils apparaissent dans les zones, se ramassent en maintenant E et vont dans le sac (3 à 18 places). Chaque œuf pèse selon sa rareté et ralentit le joueur. Une fois ramenés à la parcelle, ils sont posés dans l'enclos et éclosent après 5 s à 3 min selon la rareté. La créature reste une surprise.
- **Monstres** (décision de gabin) : un par zone, de Grignoc (lent) à Fractaal (très rapide, 3 dans la Faille). Ils repèrent, poursuivent, et s'ils t'attrapent, tu perds 30 % à 100 % de ton sac et tu retournes au village. Ils n'entrent ni au village ni dans les abris. Leurs modèles sont provisoires, en attendant Blender.
- Améliorations : l'enclos, le sac et les bottes (vitesse) remplacent les zones et le filet. La sauvegarde passe à `Farm_v2`.
- Testé dans Studio via Studio MCP : un œuf ramassé (vitesse 16 → 15,2), une poursuite par Grignoc puis la capture (œuf perdu, retour au village), un œuf posé qui éclot, et +1 $/s.

## 2026-12-21 : Outils installés sur le PC de gabin
- Blender 5.3, uv et l'addon MCP for Blender (activé) ; serveurs MCP « blender » et « Roblox_Studio » ajoutés à la config de l'app Claude.
- Rokit avec Rojo 7.8.1, Selene 0.33.0, StyLua 2.7.0 ; plugin Rojo réinstallé dans Studio.
- Projet cloné dans C:\Users\gabin\Documents\gaming-news. `stylua --check` et `rojo build` passent sur son PC.
- Ajout de `.gitattributes` (fins de ligne LF) : sous Windows, git convertissait en CRLF et StyLua échouait.

## 2026-12-21 : Un monstre poursuivant à la place des portes
- **Décision de gabin** : pas de portes à débloquer. Les zones sont ouvertes, mais un monstre poursuit le joueur, de plus en plus dangereux selon la zone.
- **Idée de gabin** : on peut porter plusieurs œufs, mais ils alourdissent et font baisser la vitesse.
- **Décision de gabin** : on ramasse des œufs (plus de capture au filet) ; ils éclosent en créatures à l'enclos.
- Proposition notée dans la checklist (section 3) : un monstre par zone, sac de créatures perdu si on se fait attraper, abris, équipement acheté avec l'argent. Rien n'est codé.

## 2026-12-21 : Idées des meilleurs jeux de farm
- gabin m'a demandé de relever les bonnes idées des jeux de farm les plus joués. Sources : analyses de Grow a Garden, Bee Swarm Simulator, Pet Simulator 99 et Adopt Me.
- Ajoutées dans la section 15 de la checklist (progression, collection, météo, social, confort, monétisation). Rien n'est codé.
- Aussi dans la checklist : mutations à fabriquer par le farm (section 14, idée de gabin) et échelle de rareté étendue (idée en vrac).

## 2026-12-21 : Un gardien légendaire par zone
- **Idée de gabin** : chaque zone a son animal légendaire, sur le modèle de Houlegrand : mer, volcan, cieux, foudre, air, glace, prismatique.
- Nouvelle rareté **Gardien** (4 000 $/s, 9 s de capture, très rare, fuit souvent, annoncée au serveur).
- 9 zones au lieu de 4 : Prairie Douce, Forêt Lumineuse, Lagon Profond (Houlegrand), Vallée de Braise (Fournaise), Pics Gelés (Givrecorne), Plaines Orageuses (Tonnebouc), Hautes Brises (Tourbillon), Cimes Étoilées (Lumirion), Faille Prismatique (Iridor).
- Gardiens, tous originaux : Fournaise (bison d'obsidienne à bosse-volcan), Givrecorne (mammouth de neige à défenses de cristal), Tonnebouc (bélier-nuage d'orage aux cornes de cuivre), Tourbillon (chat volant aux oreilles-voiles), Lumirion (lion ailé d'ivoire et d'or à auréole), Iridor (dragon de cristal aux ailes-vitraux).
- **Décision de gabin** : pas de modélisation des gardiens tant que Blender n'est pas installé ; le rendu et les animations seront faits dans Blender. Les silhouettes en pièces restent comme modèles provisoires pour pouvoir jouer.
- Silhouettes provisoires dans `src/shared/GuardianModels.luau`. Champs `Lift` (hauteur des pattes) et `Element` ajoutés aux créatures.

## 2026-12-21 : Checklist du jeu
- Règle de gabin : toutes les idées vont dans la checklist et dans le graphe. Ajoutée à `CLAUDE.md`.
- Décision de gabin : le jeu reste en 3D (question sur la 2D posée, écartée).
- gabin a demandé une checklist de tout ce que le jeu doit contenir : `docs/CHECKLIST.md`, 12 catégories, fait / à faire, priorités P1 à P3.
- Installations sur le PC de gabin reportées : PC perso éteint, PC pro refusé. À faire ce soir quand il l'allume.

## 2026-12-21 : Houlegrand refait (v2)
- gabin a trouvé la première version « pas ouf ». Refaite avec des ovales lisses au lieu de plaques carrées : tête arrondie avec museau et bouche, dos plus sombre, ventre nacré, yeux sur les côtés avec iris doré et paupière, queue en trois segments qui s'affinent, nageoire en croissant, ailes de raie en deux ovales avec points lumineux, crête de corail en tubes avec boutons.
- Le morceau `OceanGiant` dessine toute la silhouette ; `CustomEyes = true` désactive les yeux génériques.
- 61 pièces. Les aperçus utilisent maintenant des ombres douces pour se rapprocher de Studio.

## 2026-12-21 : Houlegrand, légendaire des océans
- gabin a demandé un modèle 3D à partir d'une image de Kyogre (Pokémon). On ne copie pas de créature existante : j'ai créé une créature originale inspirée de l'idée « géant des océans ».
- **Houlegrand** (Mythique, flotte) : baleine-raie turquoise, ventre nacré, grandes nageoires de raie bordées d'or, crête de corail rose, taches dorées lumineuses, queue en croissant. Apparaît dans les Cimes Étoilées.
- Nouveaux morceaux 3D réutilisables dans `CreatureModel` : MantaFins, Crest, Spots, Belly, CrescentTail.
- Correction : une pièce Ball de Roblox est toujours une sphère parfaite. Les formes ovales (corps allongés, ventres, queues, pétales) utilisent maintenant un bloc avec un maillage sphère, sinon elles s'affichaient rondes.
- Aperçus 3D rendus hors de Studio : le vrai code du modèle tourne dans Lune, puis le rendu se fait avec three.js.

## 2026-12-21 : Graphe du projet (graphify)
- Le graphe de connaissance du code et des docs est dans `jeu-roblox/graphify-out/` (`GRAPH_REPORT.md` à lire en premier, `graph.html` à ouvrir dans un navigateur).
- Il se met à jour tout seul sur GitHub à chaque modification de `jeu-roblox/` sur `main` (workflow `graphify.yml`), sans IA ni clé d'API.

## 2026-12-20 : Première version jouable (PR #1)
- **Décision de gabin** : nouveau jeu de zéro (on ne reprend pas l'ancien jeu d'œufs du dossier local).
- **Décision de gabin** : la boucle est « farmer et collecter des créatures qui rapportent de l'argent ».
- Livré :
  - Structure Rojo + Luau, services serveur et contrôleurs client chargés automatiquement, outils Rokit (Rojo, Selene, StyLua) et vérification GitHub.
  - 12 créatures originales (Mousselin, Gloupi, Pétalou, Caillouc, Brindelune, Fumerolle, Cornichou, Ventouffe, Braisille, Astrelame, Grondoc, Solenne), 5 raretés.
  - 4 zones à débloquer dans l'ordre : Prairie Douce, Forêt Lumineuse, Vallée de Braise, Cimes Étoilées.
  - Capture en maintenant E (temps vérifié par le serveur), fuite des créatures rares, enclos qui rapporte chaque seconde, revente avec F.
  - Améliorations : zones, places d'enclos (6 à 30), 5 filets.
  - Sauvegarde DataStore de toute la progression.
- Pas encore testé dans Roblox Studio.

## Idées
Toutes les idées sont dans [CHECKLIST.md](CHECKLIST.md) (règle de gabin, 2026-12-21).
