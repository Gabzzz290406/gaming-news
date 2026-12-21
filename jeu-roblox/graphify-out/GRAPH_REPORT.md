# Graph Report - jeu-roblox  (2026-12-21)

## Corpus Check
- 23 files · ~16,766 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: .toml 3, (none) 1)

## Summary
- 28 nodes · 27 edges · 3 communities (2 shown, 1 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `cc8496b6`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Journal du projet
- Checklist du jeu

## God Nodes (most connected - your core abstractions)

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Communities (3 total, 1 thin omitted)

### Community 13 - "Journal du projet"
Cohesion: 0.20
Nodes (10): 2026-12-20 : Première version jouable (PR #1), 2026-12-21 : Checklist du jeu, 2026-12-21 : Graphe du projet (graphify), 2026-12-21 : Houlegrand, légendaire des océans, 2026-12-21 : Houlegrand refait (v2), 2026-12-21 : Idées des meilleurs jeux de farm, 2026-12-21 : Un gardien légendaire par zone, 2026-12-21 : Un monstre poursuivant à la place des portes (+2 more)

### Community 14 - "Checklist du jeu"
Cohesion: 0.12
Nodes (16): 10. Technique et sécurité, 11. Outils sur le PC de gabin, 12. Sortie, 13. Idées en vrac (pas encore classées), 14. Mutations à fabriquer (idée de gabin), 15. Bonnes idées des meilleurs jeux de farm Roblox (recherche du 2026-12-21), 1. Boucle de jeu principale, 2. Créatures (+8 more)

## Knowledge Gaps
- **1 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Checklist du jeu` connect `Checklist du jeu` to `CHECKLIST.md`?**
  _High betweenness centrality (0.812) - this node is a cross-community bridge._
- **Should `Checklist du jeu` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._
- **Why does `Journal du projet` connect `Journal du projet` to `CHECKLIST.md`?**
  _High betweenness centrality (0.564) - this node is a cross-community bridge._