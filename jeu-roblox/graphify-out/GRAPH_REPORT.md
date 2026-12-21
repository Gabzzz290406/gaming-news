# Graph Report - jeu-roblox  (2026-12-21)

## Corpus Check
- 23 files · ~16,499 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: .toml 3, (none) 1)

## Summary
- 123 nodes · 169 edges · 15 communities (9 shown, 6 thin omitted)
- Extraction: 91% EXTRACTED · 9% INFERRED · 0% AMBIGUOUS · INFERRED: 16 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `7ca41798`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- replicatedstorage_shared_config
- UpgradeService.luau
- WildService.luau
- DataService.luau
- Jeu Roblox de farm
- init.luau
- CreatureModel.luau
- Remotes.event
- Journal du projet
- Checklist du jeu

## God Nodes (most connected - your core abstractions)
1. `spawnWild()` - 8 edges
2. `CreatureModel.Build()` - 6 edges
3. `Remotes.event()` - 6 edges
4. `buy()` - 5 edges
5. `step()` - 5 edges
6. `ShopController:Start()` - 4 edges
7. `adjustPrompt()` - 4 edges
8. `Attributes.number()` - 4 edges
9. `tryCapture()` - 4 edges
10. `WildService:Start()` - 4 edges

## Surprising Connections (you probably didn't know these)
- `spawnWild()` --calls--> `CreatureModel.AddLabel()`  [INFERRED]
  jeu-roblox/src/server/Services/WildService.luau → jeu-roblox/src/shared/CreatureModel.luau
- `ShopController:Start()` --calls--> `Remotes.event()`  [INFERRED]
  jeu-roblox/src/client/Controllers/ShopController.luau → jeu-roblox/src/shared/Remotes.luau
- `adjustPrompt()` --calls--> `Config.CaptureTimeOf()`  [INFERRED]
  jeu-roblox/src/client/Controllers/WorldController.luau → jeu-roblox/src/shared/Config/init.luau
- `spawnWild()` --calls--> `CreatureModel.Build()`  [INFERRED]
  jeu-roblox/src/server/Services/WildService.luau → jeu-roblox/src/shared/CreatureModel.luau
- `EnclosureService:Init()` --calls--> `Remotes.event()`  [INFERRED]
  jeu-roblox/src/server/Services/EnclosureService.luau → jeu-roblox/src/shared/Remotes.luau

## Import Cycles
- None detected.

## Communities (15 total, 6 thin omitted)

### Community 0 - "replicatedstorage_shared_config"
Cohesion: 0.17
Nodes (6): corner(), ShopController:Start(), adjustPrompt(), updateGates(), WorldController:Start(), Attributes.number()

### Community 1 - "UpgradeService.luau"
Cohesion: 0.20
Nodes (6): EnclosureService:Sell(), buy(), UpgradeService:BuyNet(), UpgradeService:BuySlot(), UpgradeService:UnlockZone(), Config.FormatMoney()

### Community 2 - "WildService.luau"
Cohesion: 0.29
Nodes (11): clampToZone(), countIn(), nearestPlayer(), pickCreature(), randomPoint(), remove(), spawnWild(), step() (+3 more)

### Community 3 - "DataService.luau"
Cohesion: 0.33
Nodes (6): DataService:Start(), defaultData(), load(), reconcile(), save(), withRetries()

### Community 4 - "Jeu Roblox de farm"
Cohesion: 0.25
Nodes (7): Comment on joue, Installer les outils (une seule fois), Jeu Roblox de farm, Organisation, Où changer les réglages, Systèmes, Travailler

### Community 6 - "CreatureModel.luau"
Cohesion: 0.30
Nodes (9): addEyes(), at(), bodySize(), CreatureModel.AddLabel(), CreatureModel.BodyHeight(), CreatureModel.Build(), newPart(), oval() (+1 more)

### Community 7 - "Remotes.event"
Cohesion: 0.40
Nodes (5): EnclosureService:Init(), UpgradeService:Init(), WildService:Init(), getFolder(), Remotes.event()

### Community 13 - "Journal du projet"
Cohesion: 0.18
Nodes (9): 2026-12-20 : Première version jouable (PR #1), 2026-12-21 : Checklist du jeu, 2026-12-21 : Graphe du projet (graphify), 2026-12-21 : Houlegrand, légendaire des océans, 2026-12-21 : Houlegrand refait (v2), 2026-12-21 : Idées des meilleurs jeux de farm, 2026-12-21 : Un gardien légendaire par zone, Idées (+1 more)

### Community 14 - "Checklist du jeu"
Cohesion: 0.12
Nodes (16): 10. Technique et sécurité, 11. Outils sur le PC de gabin, 12. Sortie, 13. Idées en vrac (pas encore classées), 14. Mutations à fabriquer (idée de gabin), 15. Bonnes idées des meilleurs jeux de farm Roblox (recherche du 2026-12-21), 1. Boucle de jeu principale, 2. Créatures (+8 more)

## Knowledge Gaps
- **6 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Config.CaptureTimeOf()` connect `WildService.luau` to `replicatedstorage_shared_config`, `init.luau`?**
  _High betweenness centrality (0.046) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `spawnWild()` (e.g. with `Config.CaptureTimeOf()` and `CreatureModel.AddLabel()`) actually correct?**
  _`spawnWild()` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Should `Checklist du jeu` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._
- **Why does `spawnWild()` connect `WildService.luau` to `CreatureModel.luau`?**
  _High betweenness centrality (0.041) - this node is a cross-community bridge._
- **Why does `Checklist du jeu` connect `Checklist du jeu` to `Journal du projet`?**
  _High betweenness centrality (0.037) - this node is a cross-community bridge._