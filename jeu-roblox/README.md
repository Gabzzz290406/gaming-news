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
1. Chaque joueur reçoit une **parcelle** avec un **enclos** (6 parcelles par serveur : mets **Max Players à 6** dans Game Settings).
2. Des **créatures sauvages** se promènent dans les zones, à droite des parcelles. Approche-toi et maintiens **E** pour les capturer. Plus elles sont rares, plus c'est long, et les rares s'enfuient parfois quand tu arrives (elles se calment au bout de quelques secondes).
3. Une créature capturée va dans ton enclos et rapporte de l'**argent chaque seconde**. Maintiens **F** sur une de tes créatures pour la revendre (30 secondes de son gain).
4. Le bouton **Améliorations** (à gauche) sert à débloquer la zone suivante, agrandir l'enclos et améliorer le filet (capture plus rapide). On peut aussi débloquer une zone devant sa porte.

| Zone | Prix | Gardien |
|---|---|---|
| Prairie Douce | gratuite | |
| Forêt Lumineuse | 1 500 $ | |
| Lagon Profond | 12 000 $ | Houlegrand (Mer) |
| Vallée de Braise | 60 000 $ | Fournaise (Volcan) |
| Pics Gelés | 250 000 $ | Givrecorne (Glace) |
| Plaines Orageuses | 1 M $ | Tonnebouc (Foudre) |
| Hautes Brises | 4 M $ | Tourbillon (Air) |
| Cimes Étoilées | 15 M $ | Lumirion (Cieux) |
| Faille Prismatique | 60 M $ | Iridor (Prisme) |

La liste des créatures de chaque zone est dans `src/shared/Config/Zones.luau`.

| Rareté | Gain | Temps de capture | Chance de fuite |
|---|---|---|---|
| Commun | 1 $/s | 1 s | jamais |
| Rare | 6 $/s | 2 s | 30 % |
| Épique | 30 $/s | 3 s | 50 % |
| Légendaire | 150 $/s | 4,5 s | 65 % (annoncée au serveur) |
| Mythique | 800 $/s | 6 s | 80 % (annoncée au serveur) |
| Gardien | 4 000 $/s | 9 s | 85 % (un par zone, annoncé au serveur) |

## Où changer les réglages
- `src/shared/Config/Creatures.luau` : les créatures (nom, rareté, couleurs, forme, morceaux).
- `src/shared/Config/Zones.luau` : les zones, leur prix et les créatures qui y vivent.
- `src/shared/Config/Rarities.luau` : gains, temps de capture, chances d'apparition et de fuite.
- `src/shared/Config/Economy.luau` : argent de départ, places d'enclos, filets, revente.

## Systèmes
| Fichier | Rôle |
|---|---|
| `server/Services/DataService` | Sauvegarde (argent, créatures, améliorations), essais répétés, sauvegarde auto |
| `server/Services/WorldService` | Construit la carte (parcelles, zones, portes, décor) et attribue les parcelles |
| `server/Services/EnclosureService` | Affiche les créatures de l'enclos, verse l'argent chaque seconde, revente |
| `server/Services/WildService` | Apparition, promenade, fuite et capture des créatures sauvages |
| `server/Services/UpgradeService` | Achats : zones, places d'enclos, filets (tout est vérifié par le serveur) |
| `shared/CreatureModel` | Fabrique le modèle 3D de chaque créature avec des pièces Roblox |
| `client/Controllers/HudController` | Argent, gain par seconde, enclos, messages |
| `client/Controllers/ShopController` | Panneau Améliorations |
| `client/Controllers/WorldController` | Portes traversables, temps de capture selon le filet |
