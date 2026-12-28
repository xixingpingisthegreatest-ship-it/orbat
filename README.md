# ORBAT

> **ORBAT** — short for *order of battle*, the roster of forces you call in. Former codename: Dead Ground (retired; an existing Steam game uses that name).

A modern-military isometric real-time strategy game in **Godot 4 (GDScript)**: command platoons, capture territory to fund call-ins from home staging, and break a rival P5 power with cover, suppression, morale, and combined arms.

**Status:** Scoping (brief draft v5) — grey-box prototype next.

- **Scoping brief (web):** https://xixingpingisthegreatest-ship-it.github.io/orbat/
- **Scoping brief (markdown):** [docs/scoping-brief.md](docs/scoping-brief.md)

## At a glance

| | |
|---|---|
| Title | **ORBAT** — order of battle (run a formal trademark/domain check before the store page) |
| Setting | Modern military, real countries and kit — all five P5 powers (US, UK, France, Russia, China), extra countries later |
| Factions | Asymmetric doctrine split; grey-box fields two P5 countries |
| Roster | Full 6–8 unit types per side in the grey-box (12–16 types); 5–8 per country long-term |
| Scale | ~100–150 units per side target; no population cap — income is the only limit |
| Control | Formation / platoon orders, real-time only |
| Economy | Capture zones (channel capture) → income → call-ins from home staging only |
| Combat | Cover, suppression, morale, rout, indirect fire, recon drones — lethal and quick firefights |
| Battlespace | 2D isometric, ~128×128+ maps, height tiers and ramps |
| Art | 2D sprites baked from the 3D model library in `/Users/182946/Downloads/RTS_Game` (220 GLB + 128 CC-BY Sketchfab models) via a 3D→2D pipeline |
| Info | Fog of war, minimap, control groups |
| Opponent | Single-player skirmish AI (no multiplayer for now) |
| After the fun gate | In-engine map editor, then the rest of the roster, fog of war, AI, and polish |
| End goal | Paid itch.io demo, then Steam launch |

## Model library & licensing

The 3D model library lives outside this repo at `/Users/182946/Downloads/RTS_Game` (~3.3 GB, ~645 files: 220 GLB, 50 FBX, 21 ZIP packs, 344 Mixamo-named animation files).

- Owner confirms everything is licensed for use.
- `phase3/` holds 128 Sketchfab models under **CC-BY-4.0** — a copy of the manifest is kept at [docs/assets/phase3-manifest.csv](docs/assets/phase3-manifest.csv) (author, licence, URL and hash per model) so a credits file can be generated later.
- Top-level includes 17 WARNO-named models and Mixamo-named animations — worth a second look at their commercial terms before the paid release.

## Repo layout

```
docs/
  index.html           GitHub Pages site (the scoping brief)
  scoping-brief.md     Source-of-truth scoping brief
```

The Godot project will live at the repository root once stage 0 begins.
