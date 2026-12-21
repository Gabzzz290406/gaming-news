# Jeu Roblox de farm

Nouveau jeu de farm avec nos propres créatures originales. Le code est en Luau et se synchronise avec Roblox Studio grâce à Rojo.

## Installer les outils (une seule fois)
1. Installe [Rokit](https://github.com/rojo-rbx/rokit) (gestionnaire d'outils Roblox).
2. Dans ce dossier `jeu-roblox`, lance `rokit install`. Ça installe Rojo, Selene et StyLua aux versions de `rokit.toml`.
3. Dans Roblox Studio, installe le plugin Rojo : `rojo plugin install`.

## Travailler
1. Lance `rojo serve` dans ce dossier.
2. Dans Studio, ouvre le plugin Rojo et clique sur **Connect**. Le code de `src/` apparaît dans le jeu et se met à jour à chaque sauvegarde.
3. Pour tester la sauvegarde en Studio : **Game Settings > Security > Enable Studio Access to API Services**.

Pour vérifier le code avant de l'envoyer :
- `selene src` cherche les erreurs.
- `stylua src` met le code en forme (`stylua --check src` vérifie seulement).

Ces deux vérifications tournent aussi toutes seules sur GitHub à chaque PR.

## Organisation
| Dossier | Dans Roblox | Rôle |
|---|---|---|
| `src/shared/` | ReplicatedStorage > Shared | Config et code partagé (serveur et client) |
| `src/shared/Config/` | | Réglages du jeu, un module par système |
| `src/shared/Remotes.luau` | | Création et accès aux RemoteEvents |
| `src/server/` | ServerScriptService > Server | Logique du jeu, côté serveur |
| `src/server/Services/` | | Un module par système (sauvegarde, parcelles, créatures...) |
| `src/client/` | StarterPlayerScripts > Client | Interface et effets, côté joueur |
| `src/client/Controllers/` | | Un module par écran ou fonction (HUD, boutique...) |

Un service a deux fonctions facultatives : `Init()` (préparer, appelé pour tous les services d'abord) puis `Start()` (démarrer). Un contrôleur client a `Start()`. Pour ajouter un système, il suffit de créer un nouveau fichier dans `Services/` ou `Controllers/` : il est chargé tout seul.

## Comment on joue
1. Chaque joueur reçoit une **parcelle** avec un **enclos** au **village**, au centre du continent (6 parcelles par serveur : mets **Max Players à 6** dans Game Settings). Le village est une zone sûre.
2. Des **œufs** apparaissent dans les 9 zones autour du village. Approche-toi et maintiens **E** pour les ramasser. Ils vont dans ton **sac**. Chaque œuf a un poids, alors plus tu en portes, plus tu ralentis.
3. Chaque zone a son **monstre**, de plus en plus dangereux. S'il t'attrape, tu perds une partie de ton sac et tu retournes au village. Il ne peut entrer ni au village ni dans les **abris** (feux de camp).
4. Ramène tes œufs à ta parcelle : ils sont posés dans l'enclos et **éclosent**. La créature reste une surprise jusque-là. Elle rapporte ensuite de l'**argent chaque seconde**. Maintiens **F** sur une créature pour la revendre (30 secondes de son gain).
5. Le bouton **Améliorations** (à gauche) sert à agrandir l'enclos, prendre un plus grand sac et de meilleures bottes.

| Zone | Où | Monstre | Gardien |
|---|---|---|---|
| Prairie Douce | au sud du village | Grignoc (lent) | |
| Forêt Lumineuse | à l'ouest | Ombrefeuille | |
| Lagon Profond | sur la côte est | Mâchemarée ×2 | Houlegrand (Mer) |
| Vallée de Braise | au volcan | Cendragor ×2 | Fournaise (Volcan) |
| Pics Gelés | dans les montagnes | Givrecroc ×2 | Givrecorne (Glace) |
| Plaines Orageuses | sur un plateau | Foudrogue ×2 | Tonnebouc (Foudre) |
| Hautes Brises | sur une île volante | Rafaleur ×2 | Tourbillon (Air) |
| Cimes Étoilées | sur une île volante, plus haute | Nébulos ×2 | Lumirion (Cieux) |
| Faille Prismatique | dans un cratère | Fractaal ×3 (le plus rapide) | Iridor (Prisme) |

On rejoint les îles volantes grâce aux courants ascendants posés au sol. La liste des créatures de chaque zone est dans `src/shared/Config/Zones.luau`.

| Rareté | Gain | Ramasser | Poids | Éclosion |
|---|---|---|---|---|
| Commun | 1 $/s | 0,5 s | 1 | 5 s |
| Rare | 6 $/s | 1 s | 1,5 | 12 s |
| Épique | 30 $/s | 1,5 s | 2 | 25 s |
| Légendaire | 150 $/s | 2,5 s | 3 | 45 s (annoncé au serveur) |
| Mythique | 800 $/s | 3,5 s | 4 | 1 min 30 (annoncé) |
| Gardien | 4 000 $/s | 5 s | 6 | 3 min (un par zone, annoncé) |

## Où changer les réglages
- `src/shared/Config/Creatures.luau` : les créatures (nom, rareté, couleurs, forme, morceaux).
- `src/shared/Config/Zones.luau` : les zones (place, taille, décor), leur monstre et les créatures de leurs œufs.
- `src/shared/Config/Rarities.luau` : gains, temps pour ramasser, chances d'apparition, poids, temps d'éclosion.
- `src/shared/Config/Economy.luau` : argent de départ, places d'enclos, sacs, bottes, ralentissement, revente.

## Systèmes
| Fichier | Rôle |
|---|---|
| `server/Services/DataService` | Sauvegarde (argent, créatures, améliorations), essais répétés, sauvegarde auto |
| `server/Services/WorldService` | Construit le continent (terrain, village, parcelles, zones, décor, abris, courants ascendants) et attribue les parcelles |
| `server/Services/EnclosureService` | Affiche les créatures et les œufs de l'enclos, éclosion, argent chaque seconde, revente |
| `server/Services/EggService` | Œufs dans les zones, ramassage, sac, poids et vitesse, dépôt à la parcelle |
| `server/Services/MonsterService` | Un monstre par zone : patrouille, poursuite, capture du joueur |
| `server/Services/UpgradeService` | Achats : places d'enclos, sacs, bottes (tout est vérifié par le serveur) |
| `shared/CreatureModel` | Fabrique le modèle 3D de chaque créature avec des pièces Roblox |
| `client/Controllers/HudController` | Argent, gain par seconde, enclos, sac, zone actuelle, alerte de poursuite, messages |
| `client/Controllers/ShopController` | Panneau Améliorations |
| `client/Controllers/WorldController` | Cache les invites de revente des autres joueurs |
| `shared/EggModel` | Modèle des œufs (couleur selon la rareté) |
