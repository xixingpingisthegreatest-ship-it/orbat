# ORBAT

> **ORBAT** — short for *order of battle*, the roster of forces you call in. Former codename: Dead Ground (retired; an existing Steam game uses that name).

A modern-military isometric real-time strategy game in **Godot 4 (GDScript)**: command platoons, capture territory to fund call-ins from home staging, and break a rival P5 power with cover, suppression, morale, and combined arms.

**Status:** Grey-box slice in progress — soldier sprite pipeline + base squad AI are playable.

- **Scoping brief (web):** https://xixingpingisthegreatest-ship-it.github.io/orbat/
- **Scoping brief (markdown):** [docs/scoping-brief.md](docs/scoping-brief.md)
- **Sprite pipeline + squad AI notes:** [docs/dev/sprite-pipeline.md](docs/dev/sprite-pipeline.md)

![ORBAT grey-box slice](docs/dev/demo_screenshot.png)

## Run the grey-box slice

Requires **Godot 4.8+** (here: `/Users/182946/Applications/Godot.app/Contents/MacOS/Godot`).

```bash
godot --path .          # opens scenes/demo.tscn
```

- **LMB** select / drag box-select (Shift adds) · **RMB** formation move
- **A** + **LMB** attack-move · **S** stop/hold · **C** call in a rifle squad (50 req)
- **Arrow keys** pan · **wheel** zoom · **Space** focus selection · **Esc** cancel/clear

Squads run the **base squad AI** (`scripts/sim/squad.gd`): formation pathing,
auto-engage, cover seeking, suppression/pin, morale/rout to the nearest held
zone (rally only when safe; cut-off units disperse) and the capture channel.
The OPFOR is run by a simple commander (calls in squads, assigns attack-moves).

## Sprite pipeline

1. **Blender prep** — `tools/blender/prep_soldier.py` merges `russian_soldier.glb`
   with Mixamo FBX clips from `RTS_Game/Animations(Unfinished)` and a procedural
   walk cycle into `assets/units/soldier/soldier.glb` (`idle`, `walk`, `fire`,
   `hit`, `death`, `reload`).
2. **Godot baker** — `tools/sprite_bake/bake_soldier.gd` renders that GLB from a
   fixed isometric camera (orthographic, 30° elevation, 45° azimuth) at 8 facings
   into `assets/units/soldier/sprites/<clip>.png` + `soldier_sprites.json`
   (rows = facings, columns = frames).

```bash
/Users/182946/Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender/prep_soldier.py
godot --path . --resolution 320x240 --script res://tools/sprite_bake/bake_soldier.gd
```

## Tests

```bash
godot --headless --path . --script res://tests/sim_tests.gd    # simulation (50 checks)
godot --headless --path . --script res://tests/demo_smoke.gd   # demo glue (15 checks)
```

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
project.godot            Godot 4 project (main scene: scenes/demo.tscn)
scenes/demo.tscn         Playable grey-box slice
scripts/demo.gd          Input, camera, selection, formation orders, view sync
scripts/sim/             Headless-safe simulation: GridMapSim, Zone, Squad (AI), SimWorld
scripts/view/            MapView, MapOverlay, SquadView, SoldierSprites, Hud
tools/blender/prep_soldier.py       Model + Mixamo FBX clips + walk → soldier.glb
tools/sprite_bake/bake_soldier.gd   GLB → 8-facing sprite sheets + manifest
assets/units/soldier/    soldier.glb, sprites/ (6 clips), soldier_sprites.json
tests/                   sim_tests.gd (headless), demo_smoke.gd (headless),
                         demo_screenshot.gd (windowed screenshot)
docs/
  index.html             GitHub Pages site (the scoping brief)
  scoping-brief.md       Source-of-truth scoping brief
  dev/sprite-pipeline.md Pipeline + squad AI notes
```
