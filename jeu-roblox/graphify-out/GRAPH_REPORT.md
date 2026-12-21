# Graph Report - jeu-roblox  (2026-12-21)

## Corpus Check
- 29 files · ~30,547 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: .toml 3, (none) 2)

## Summary
- 234 nodes · 392 edges · 15 communities (11 shown, 4 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 19 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `9058ccc3`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- EnclosureService.luau
- WorldService.luau
- module_lagon.py
- EggService.luau
- StyleKit.luau
- DataService.luau
- creatures_communs.py
- Jeu Roblox de farm
- MonsterService.luau
- WorldController.luau
- Journal du projet
- Checklist du jeu

## God Nodes (most connected - your core abstractions)
1. `gloupi()` - 13 edges
2. `caillouc()` - 13 edges
3. `mousselin()` - 12 edges
4. `petalou()` - 12 edges
5. `aura()` - 9 edges
6. `StyleKit.part()` - 9 edges
7. `skin()` - 8 edges
8. `sphere()` - 8 edges
9. `sparkles()` - 8 edges
10. `obj_from_bm()` - 7 edges

## Surprising Connections (you probably didn't know these)
- `buy()` --calls--> `Config.FormatMoney()`  [INFERRED]
  src/server/Services/UpgradeService.luau → src/shared/Config/init.luau
- `WorldService:IsSafe()` --calls--> `flat()`  [INFERRED]
  src/server/Services/WorldService.luau → src/server/Services/MonsterService.luau
- `WorldService:ZoneAt()` --calls--> `flat()`  [INFERRED]
  src/server/Services/WorldService.luau → src/server/Services/MonsterService.luau
- `zoneGround()` --calls--> `flat()`  [INFERRED]
  src/server/Services/WorldService.luau → src/server/Services/MonsterService.luau
- `borderCliffs()` --calls--> `StyleKit.cliffCluster()`  [INFERRED]
  src/server/Services/WorldService.luau → src/server/World/StyleKit.luau

## Import Cycles
- None detected.

## Communities (15 total, 4 thin omitted)

### Community 0 - "EnclosureService.luau"
Cohesion: 0.12
Nodes (8): DataService:Sync(), EnclosureService:Sell(), EnclosureService:SellPrice(), EnclosureService:Start(), formatSeconds(), hatchReady(), Config.FormatMoney(), Config.IncomeOf()

### Community 1 - "WorldService.luau"
Cohesion: 0.16
Nodes (15): flat(), assignPlot(), borderCliffs(), buildVillage(), buildVillageGround(), buildZones(), lift(), sendHome() (+7 more)

### Community 2 - "module_lagon.py"
Cohesion: 0.09
Nodes (17): bevel(), box(), cliff_cluster(), cylinder(), link(), mix_out(), sector(), sock() (+9 more)

### Community 3 - "EggService.luau"
Cohesion: 0.10
Nodes (15): corner(), ShopController:Start(), capacity(), EggService:UpdateSpeed(), pickCreature(), remove(), spawnEgg(), tryPick() (+7 more)

### Community 4 - "StyleKit.luau"
Cohesion: 0.26
Nodes (16): buildEnclosure(), zoneGround(), cliffBlock(), rgb(), StyleKit.cliffCluster(), StyleKit.cliffRing(), StyleKit.cloud(), StyleKit.crystal() (+8 more)

### Community 5 - "DataService.luau"
Cohesion: 0.33
Nodes (6): DataService:Start(), defaultData(), load(), reconcile(), save(), withRetries()

### Community 6 - "creatures_communs.py"
Cohesion: 0.12
Nodes (27): aura(), aura_mat(), caillouc(), cone(), cyclic(), empty(), eyes(), flat() (+19 more)

### Community 7 - "Jeu Roblox de farm"
Cohesion: 0.25
Nodes (7): Comment on joue, Installer les outils (une seule fois), Jeu Roblox de farm, Organisation, Où changer les réglages, Systèmes, Travailler

### Community 8 - "MonsterService.luau"
Cohesion: 0.32
Nodes (3): build(), oval(), piece()

### Community 13 - "Journal du projet"
Cohesion: 0.12
Nodes (15): 2026-12-20 : Première version jouable (PR #1), 2026-12-21 : Checklist du jeu, 2026-12-21 : Grande carte, œufs et monstres (testé dans Studio), 2026-12-21 : Graphe du projet (graphify), 2026-12-21 : Houlegrand, légendaire des océans, 2026-12-21 : Houlegrand refait (v2), 2026-12-21 : Idées des meilleurs jeux de farm, 2026-12-21 : Les 4 créatures communes dans Blender (à valider par gabin) (+7 more)

### Community 14 - "Checklist du jeu"
Cohesion: 0.12
Nodes (16): 10. Technique et sécurité, 11. Outils sur le PC de gabin, 12. Sortie, 13. Idées en vrac (pas encore classées), 14. Mutations à fabriquer (idée de gabin), 15. Bonnes idées des meilleurs jeux de farm Roblox (recherche du 2026-12-21), 1. Boucle de jeu principale, 2. Créatures (+8 more)

## Knowledge Gaps
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `zoneGround()` connect `StyleKit.luau` to `WorldService.luau`?**
  _High betweenness centrality (0.025) - this node is a cross-community bridge._
- **Should `EnclosureService.luau` be split into smaller, more focused modules?**
  _Cohesion score 0.11578947368421053 - nodes in this community are weakly interconnected._
- **Why does `Checklist du jeu` connect `Checklist du jeu` to `Journal du projet`?**
  _High betweenness centrality (0.013) - this node is a cross-community bridge._
- **Should `module_lagon.py` be split into smaller, more focused modules?**
  _Cohesion score 0.08558558558558559 - nodes in this community are weakly interconnected._
- **Should `EggService.luau` be split into smaller, more focused modules?**
  _Cohesion score 0.0989247311827957 - nodes in this community are weakly interconnected._
- **Should `creatures_communs.py` be split into smaller, more focused modules?**
  _Cohesion score 0.11627906976744186 - nodes in this community are weakly interconnected._
- **Should `Journal du projet` be split into smaller, more focused modules?**
  _Cohesion score 0.11764705882352941 - nodes in this community are weakly interconnected._