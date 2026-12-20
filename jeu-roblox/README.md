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

## Déjà en place
- **DataService** : sauvegarde de l'argent du joueur, avec plusieurs essais si Roblox ne répond pas, sauvegarde automatique toutes les 2 minutes et à la fermeture du serveur.
- **HudController** : affiche l'argent en haut de l'écran.
