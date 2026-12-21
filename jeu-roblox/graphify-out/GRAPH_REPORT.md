# Graph Report - jeu-roblox  (2026-12-21)

## Corpus Check
- 21 files · ~10,024 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: .toml 3, (none) 1)

## Summary
- 98 nodes · 142 edges · 14 communities (8 shown, 6 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 15 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c1fe9911`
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

## God Nodes (most connected - your core abstractions)
1. `spawnWild()` - 8 edges
2. `CreatureModel.Build()` - 6 edges
3. `Remotes.event()` - 6 edges
4. `buy()` - 5 edges
5. `step()` - 5 edges
6. `addEyes()` - 4 edges
7. `ShopController:Start()` - 4 edges
8. `adjustPrompt()` - 4 edges
9. `Attributes.number()` - 4 edges
10. `tryCapture()` - 4 edges

## Surprising Connections (you probably didn't know these)
- `spawnWild()` --calls--> `CreatureModel.AddLabel()`  [INFERRED]
  jeu-roblox/src/server/Services/WildService.luau → jeu-roblox/src/shared/CreatureModel.luau
- `spawnWild()` --calls--> `CreatureModel.Build()`  [INFERRED]
  jeu-roblox/src/server/Services/WildService.luau → jeu-roblox/src/shared/CreatureModel.luau
- `ShopController:Start()` --calls--> `Remotes.event()`  [INFERRED]
  jeu-roblox/src/client/Controllers/ShopController.luau → jeu-roblox/src/shared/Remotes.luau
- `adjustPrompt()` --calls--> `Config.CaptureTimeOf()`  [INFERRED]
  jeu-roblox/src/client/Controllers/WorldController.luau → jeu-roblox/src/shared/Config/init.luau
- `EnclosureService:Init()` --calls--> `Remotes.event()`  [INFERRED]
  jeu-roblox/src/server/Services/EnclosureService.luau → jeu-roblox/src/shared/Remotes.luau

## Import Cycles
- None detected.

## Communities (14 total, 6 thin omitted)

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
Cohesion: 0.50
Nodes (7): addEyes(), at(), bodySize(), CreatureModel.AddLabel(), CreatureModel.BodyHeight(), CreatureModel.Build(), newPart()

### Community 7 - "Remotes.event"
Cohesion: 0.40
Nodes (5): EnclosureService:Init(), UpgradeService:Init(), WildService:Init(), getFolder(), Remotes.event()

### Community 13 - "Journal du projet"
Cohesion: 0.33
Nodes (5): 2026-12-20 : Première version jouable (PR #1), 2026-12-21 : Graphe du projet (graphify), 2026-12-21 : Houlegrand, légendaire des océans, Idées pas encore faites, Journal du projet

## Knowledge Gaps
- **6 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Config.CaptureTimeOf()` connect `WildService.luau` to `replicatedstorage_shared_config`, `init.luau`?**
  _High betweenness centrality (0.068) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `spawnWild()` (e.g. with `Config.CaptureTimeOf()` and `CreatureModel.AddLabel()`) actually correct?**
  _`spawnWild()` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Why does `spawnWild()` connect `WildService.luau` to `CreatureModel.luau`?**
  _High betweenness centrality (0.057) - this node is a cross-community bridge._
- **Are the 4 inferred relationships involving `Remotes.event()` (e.g. with `ShopController:Start()` and `EnclosureService:Init()`) actually correct?**
  _`Remotes.event()` has 4 INFERRED edges - model-reasoned connections that need verification._
- **Why does `Remotes.event()` connect `Remotes.event` to `replicatedstorage_shared_config`?**
  _High betweenness centrality (0.041) - this node is a cross-community bridge._