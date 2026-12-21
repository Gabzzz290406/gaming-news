# Instructions pour Claude

Ce dépôt contient deux choses : un site web (fichiers à la racine) et le jeu Roblox dans `jeu-roblox/`. Le travail actuel porte sur le jeu. On parle français avec gabin.

## Avant de travailler sur le jeu
1. Lis `jeu-roblox/docs/JOURNAL.md` : ce qui a été décidé et livré, et `jeu-roblox/docs/CHECKLIST.md` : ce qu'il reste à faire.
2. Lis `jeu-roblox/graphify-out/GRAPH_REPORT.md` : la carte du code (modules, fonctions centrales, liens).
3. Pour une question précise sur le code, utilise le graphe plutôt que de tout relire :
   `graphify query "comment marche la capture" --graph jeu-roblox/graphify-out/graph.json`

## Règle de gabin : toutes les idées vont dans la checklist
Chaque idée (de gabin ou de Claude, même pas encore décidée) est ajoutée dans `jeu-roblox/docs/CHECKLIST.md`, dans la bonne catégorie ou dans « Idées en vrac », puis le graphe est mis à jour (`graphify update jeu-roblox`). Rien ne doit rester seulement dans une conversation.

## Après chaque changement du jeu
1. Ajoute une entrée en haut de `jeu-roblox/docs/JOURNAL.md` (date, ce qui a changé, décisions de gabin) et coche ce qui est fait dans `jeu-roblox/docs/CHECKLIST.md`.
2. Mets le graphe à jour : `pip install graphifyy` si besoin, puis `graphify update jeu-roblox`.
   Sur `main`, le workflow `.github/workflows/graphify.yml` le fait tout seul.
3. Vérifie le code : `stylua --check src` et `selene src` dans `jeu-roblox/`.
