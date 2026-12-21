# Graph Report - jeu-roblox  (2026-12-21)

## Corpus Check
- 27 files · ~25,310 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: .toml 3, (none) 2)

## Summary
- 170 nodes · 243 edges · 15 communities (10 shown, 5 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 19 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f94445bd`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- EnclosureService.luau
- WorldService.luau
- style_test.py
- EggService.luau
- StyleKit.luau
- DataService.luau
- replicatedstorage_shared_remotes
- Jeu Roblox de farm
- MonsterService.luau
- WorldController.luau
- Journal du projet
- Checklist du jeu

## God Nodes (most connected - your core abstractions)
1. `StyleKit.part()` - 9 edges
2. `buildZones()` - 7 edges
3. `flat()` - 6 edges
4. `zoneGround()` - 6 edges
5. `WorldService:Init()` - 6 edges
6. `StyleKit.pick()` - 6 edges
7. `spawnEgg()` - 5 edges
8. `StyleKit.disc()` - 5 edges
9. `StyleKit.slabPlaza()` - 5 edges
10. `StyleKit.cliffCluster()` - 5 edges

## Surprising Connections (you probably didn't know these)
- `weight()` --calls--> `Config.WeightOf()`  [INFERRED]
  src/server/Services/EggService.luau → src/shared/Config/init.luau
- `spawnEgg()` --calls--> `EggModel.AddLabel()`  [INFERRED]
  src/server/Services/EggService.luau → src/shared/EggModel.luau
- `spawnEgg()` --calls--> `EggModel.Build()`  [INFERRED]
  src/server/Services/EggService.luau → src/shared/EggModel.luau
- `WorldService:IsSafe()` --calls--> `flat()`  [INFERRED]
  src/server/Services/WorldService.luau → src/server/Services/MonsterService.luau
- `WorldService:ZoneAt()` --calls--> `flat()`  [INFERRED]
  src/server/Services/WorldService.luau → src/server/Services/MonsterService.luau

## Import Cycles
- None detected.

## Communities (15 total, 5 thin omitted)

### Community 0 - "EnclosureService.luau"
Cohesion: 0.10
Nodes (12): DataService:Sync(), EnclosureService:Sell(), EnclosureService:SellPrice(), EnclosureService:Start(), formatSeconds(), hatchReady(), buy(), UpgradeService:BuyBag() (+4 more)

### Community 1 - "WorldService.luau"
Cohesion: 0.16
Nodes (16): flat(), assignPlot(), borderCliffs(), buildEnclosure(), buildVillage(), buildVillageGround(), buildZones(), lift() (+8 more)

### Community 2 - "style_test.py"
Cohesion: 0.14
Nodes (6): bevel(), box(), cliff_cluster(), mat(), sector(), srgb()

### Community 3 - "EggService.luau"
Cohesion: 0.19
Nodes (9): capacity(), EggService:UpdateSpeed(), pickCreature(), remove(), spawnEgg(), tryPick(), weight(), EggModel.AddLabel() (+1 more)

### Community 4 - "StyleKit.luau"
Cohesion: 0.28
Nodes (15): zoneGround(), cliffBlock(), rgb(), StyleKit.cliffCluster(), StyleKit.cliffRing(), StyleKit.cloud(), StyleKit.crystal(), StyleKit.disc() (+7 more)

### Community 5 - "DataService.luau"
Cohesion: 0.33
Nodes (6): DataService:Start(), defaultData(), load(), reconcile(), save(), withRetries()

### Community 7 - "Jeu Roblox de farm"
Cohesion: 0.25
Nodes (7): Comment on joue, Installer les outils (une seule fois), Jeu Roblox de farm, Organisation, Où changer les réglages, Systèmes, Travailler

### Community 8 - "MonsterService.luau"
Cohesion: 0.32
Nodes (3): build(), oval(), piece()

### Community 13 - "Journal du projet"
Cohesion: 0.13
Nodes (13): 2026-12-20 : Première version jouable (PR #1), 2026-12-21 : Checklist du jeu, 2026-12-21 : Grande carte, œufs et monstres (testé dans Studio), 2026-12-21 : Graphe du projet (graphify), 2026-12-21 : Houlegrand, légendaire des océans, 2026-12-21 : Houlegrand refait (v2), 2026-12-21 : Idées des meilleurs jeux de farm, 2026-12-21 : Outils installés sur le PC de gabin (+5 more)

### Community 14 - "Checklist du jeu"
Cohesion: 0.12
Nodes (16): 10. Technique et sécurité, 11. Outils sur le PC de gabin, 12. Sortie, 13. Idées en vrac (pas encore classées), 14. Mutations à fabriquer (idée de gabin), 15. Bonnes idées des meilleurs jeux de farm Roblox (recherche du 2026-12-21), 1. Boucle de jeu principale, 2. Créatures (+8 more)

## Knowledge Gaps
- **5 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `zoneGround()` connect `StyleKit.luau` to `WorldService.luau`?**
  _High betweenness centrality (0.048) - this node is a cross-community bridge._
- **Should `EnclosureService.luau` be split into smaller, more focused modules?**
  _Cohesion score 0.09538461538461539 - nodes in this community are weakly interconnected._
- **Why does `Checklist du jeu` connect `Checklist du jeu` to `Journal du projet`?**
  _High betweenness centrality (0.023) - this node is a cross-community bridge._
- **Should `style_test.py` be split into smaller, more focused modules?**
  _Cohesion score 0.1437908496732026 - nodes in this community are weakly interconnected._
- **Why does `buildEnclosure()` connect `WorldService.luau` to `StyleKit.luau`?**
  _High betweenness centrality (0.020) - this node is a cross-community bridge._
- **Should `Journal du projet` be split into smaller, more focused modules?**
  _Cohesion score 0.13333333333333333 - nodes in this community are weakly interconnected._
- **Should `Checklist du jeu` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._