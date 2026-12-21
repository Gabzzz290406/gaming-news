# Graph Report - jeu-roblox  (2026-12-21)

## Corpus Check
- 34 files · ~40,894 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: .toml 3, (none) 2)

## Summary
- 320 nodes · 534 edges · 16 communities (12 shown, 4 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 19 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6bc7e24c`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- DataService.luau
- WorldService.luau
- module_lagon.py
- EggService.luau
- dragon_eclair.py
- dragon_lunaire.py
- creatures_communs.py
- Jeu Roblox de farm
- kit_textures.py
- WorldController.luau
- Journal du projet
- Checklist du jeu
- dragon_v2.py

## God Nodes (most connected - your core abstractions)
1. `caillouc()` - 13 edges
2. `gloupi()` - 13 edges
3. `mousselin()` - 12 edges
4. `petalou()` - 12 edges
5. `StyleKit.part()` - 9 edges
6. `aura()` - 9 edges
7. `skin()` - 8 edges
8. `sparkles()` - 8 edges
9. `sphere()` - 8 edges
10. `link()` - 7 edges

## Surprising Connections (you probably didn't know these)
- `WorldService:IsSafe()` --calls--> `flat()`  [INFERRED]
  src/server/Services/WorldService.luau → src/server/Services/MonsterService.luau
- `WorldService:ZoneAt()` --calls--> `flat()`  [INFERRED]
  src/server/Services/WorldService.luau → src/server/Services/MonsterService.luau
- `spawnEgg()` --calls--> `EggModel.AddLabel()`  [INFERRED]
  src/server/Services/EggService.luau → src/shared/EggModel.luau
- `spawnEgg()` --calls--> `EggModel.Build()`  [INFERRED]
  src/server/Services/EggService.luau → src/shared/EggModel.luau
- `DataService:Sync()` --calls--> `Config.IncomeOf()`  [INFERRED]
  src/server/Services/DataService.luau → src/shared/Config/init.luau

## Import Cycles
- None detected.

## Communities (16 total, 4 thin omitted)

### Community 0 - "DataService.luau"
Cohesion: 0.33
Nodes (6): DataService:Start(), defaultData(), load(), reconcile(), save(), withRetries()

### Community 1 - "WorldService.luau"
Cohesion: 0.11
Nodes (31): flat(), assignPlot(), borderCliffs(), buildEnclosure(), buildVillage(), buildVillageGround(), buildZones(), lift() (+23 more)

### Community 2 - "module_lagon.py"
Cohesion: 0.09
Nodes (17): bevel(), box(), cliff_cluster(), cylinder(), link(), mix_out(), sector(), sock() (+9 more)

### Community 3 - "EggService.luau"
Cohesion: 0.05
Nodes (26): corner(), ShopController:Start(), DataService:Sync(), capacity(), EggService:UpdateSpeed(), pickCreature(), remove(), spawnEgg() (+18 more)

### Community 4 - "dragon_eclair.py"
Cohesion: 0.12
Nodes (17): aura_mat(), bolt(), cone(), cyclic(), empty(), fcurves_of(), flat(), key_wave() (+9 more)

### Community 5 - "dragon_lunaire.py"
Cohesion: 0.12
Nodes (18): aura_mat(), bolt(), cone(), cyclic(), empty(), fcurves_of(), flat(), key_wave() (+10 more)

### Community 6 - "creatures_communs.py"
Cohesion: 0.12
Nodes (27): aura(), aura_mat(), caillouc(), cone(), cyclic(), empty(), eyes(), flat() (+19 more)

### Community 7 - "Jeu Roblox de farm"
Cohesion: 0.25
Nodes (7): Comment on joue, Installer les outils (une seule fois), Jeu Roblox de farm, Organisation, Où changer les réglages, Systèmes, Travailler

### Community 8 - "kit_textures.py"
Cohesion: 0.16
Nodes (5): _mix_out(), _sock(), srgb(), studs_material(), _test_scene()

### Community 13 - "Journal du projet"
Cohesion: 0.10
Nodes (20): 2026-12-20 : Première version jouable (PR #1), 2026-12-21 : Checklist du jeu, 2026-12-21 : Dragon bleu des éclairs dans Blender (demande de gabin, à valider), 2026-12-21 : Dragon lunaire en texture studs (demande de gabin), 2026-12-21 : Dragon lunaire, notre version (demande de gabin, à valider), 2026-12-21 : Dragon v2 « Nocturne », style massif en studs (demande de gabin, à valider), 2026-12-21 : Grande carte, œufs et monstres (testé dans Studio), 2026-12-21 : Graphe du projet (graphify) (+12 more)

### Community 14 - "Checklist du jeu"
Cohesion: 0.11
Nodes (16): 10. Technique et sécurité, 11. Outils sur le PC de gabin, 12. Sortie, 13. Idées en vrac (pas encore classées), 14. Mutations à fabriquer (idée de gabin), 15. Bonnes idées des meilleurs jeux de farm Roblox (recherche du 2026-12-21), 1. Boucle de jeu principale, 2. Créatures (+8 more)

### Community 15 - "dragon_v2.py"
Cohesion: 0.21
Nodes (8): bake(), ellipsoid(), empty(), horn(), link(), mesh_obj(), skin_object(), torus()

## Knowledge Gaps
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Journal du projet` connect `Journal du projet` to `Checklist du jeu`?**
  _High betweenness centrality (0.010) - this node is a cross-community bridge._
- **Should `WorldService.luau` be split into smaller, more focused modules?**
  _Cohesion score 0.10668563300142248 - nodes in this community are weakly interconnected._
- **Should `module_lagon.py` be split into smaller, more focused modules?**
  _Cohesion score 0.08907563025210084 - nodes in this community are weakly interconnected._
- **Should `EggService.luau` be split into smaller, more focused modules?**
  _Cohesion score 0.05084745762711865 - nodes in this community are weakly interconnected._
- **Should `dragon_eclair.py` be split into smaller, more focused modules?**
  _Cohesion score 0.12 - nodes in this community are weakly interconnected._
- **Should `dragon_lunaire.py` be split into smaller, more focused modules?**
  _Cohesion score 0.11692307692307692 - nodes in this community are weakly interconnected._
- **Should `creatures_communs.py` be split into smaller, more focused modules?**
  _Cohesion score 0.11627906976744186 - nodes in this community are weakly interconnected._