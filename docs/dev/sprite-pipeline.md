# Soldier sprite pipeline & base squad AI

First playable grey-box slice of **ORBAT**: a Blender→Godot sprite pipeline that
turns the soldier animations into 2D isometric sprite sheets, and a demo scene
that uses those sprites to drive squads through the base squad AI.

## Run it

```bash
# From the repo root, with Godot 4.8+ (macOS: /Users/182946/Applications/Godot.app/Contents/MacOS/Godot)
godot --path .            # opens scenes/demo.tscn — the playable slice
```

The `.godot/` import cache is rebuilt automatically on first run (`godot --headless --path . --import`).

### Controls

| Input | Action |
|---|---|
| LMB | select a BLUFOR squad (nearest to cursor) |
| LMB drag | box-select BLUFOR squads |
| Shift + LMB | add / toggle a squad in the selection |
| RMB | move selected squads in formation to the cursor |
| A, then LMB | attack-move selected squads (RMB or Esc cancels) |
| S | stop / hold selected squads |
| C | call in a rifle squad at home staging (50 requisition) |
| Arrow keys | pan camera |
| Mouse wheel | zoom |
| Space | centre camera on the first selected squad |
| Esc | cancel attack-move / clear selection |

## What is in the slice

- **Map**: 36×24 tile isometric grid with roads (speed), forest (slow + half
  cover), buildings (block LOS), water, crates and sandbags (cover).
  Six zones: BLUFOR/OPFOR home staging (not capturable) + CROSSROADS, VILLAGE,
  HILL, DEPOT (capturable, paying income).
- **Economy**: base trickle 1/s + income from held zones; call-ins cost 50 and
  arrive at home staging only. No population cap, no tech tree.
- **Base squad AI** (`scripts/sim/squad.gd`) — one entity per squad with a
  member count (6):
  - formation move along grid paths (AStarGrid2D), attack-move stops to engage;
  - autonomous target acquisition + fire (range 8 cells, LOS, cover- and
    suppression-modified accuracy/damage);
  - cover preference: a stationary squad caught in the open moves to the
    nearest cover tile (preferring cover inside its capture zone);
  - **suppression** builds under fire → pinned at 100% (cannot advance), clears
    below 50%;
  - **morale** drops from hits, casualties, and heavy suppression → at 0 the
    squad **routs** to the nearest reachable held zone, rallies only once that
    zone is safe (no enemies near zone / squad), recovers to 55% morale;
  - a broken squad with no reachable held zone **disperses** (cut off);
  - **capture channel**: any unit stationary in a capturable zone it does not
    own channels; moving or taking fire breaks the channel; progress decays
    (does not reset); capturing units can still shoot;
  - **spotted** when under fire (under_fire_timer), suppresses, etc.
- **OPFOR commander** (`scripts/sim/sim_world.gd`): every 3 s spends income on
  call-ins (up to 6 squads) and gives idle squads attack-move orders to
  uncaptured zones, spreading assignments by distance + crowding.
- **View**: MapView (static iso terrain, retained draw), MapOverlay (zones,
  channel bars, order pings), SquadView (baked soldier sprites + team diamond +
  selection ring), Hud (team economy, objectives, selection bars, events,
  controls, drag box).

`SimWorld`/`Squad`/`GridMapSim`/`Zone` are plain `RefCounted` classes with no
node dependencies, so the tests run headless.

## The sprite pipeline

The RTS_Game library has no literal `soldier.glb`, and the Mixamo FBX clips in
`Animations(Unfinished)` are animation-only (49-bone Mixamo skeleton, no mesh).
The cleanest rigged soldier that accepts them is `russian_soldier.glb` (Mixamo
rig, 8.7 MB). The pipeline has two stages:

### 1. Assemble the animated soldier — Blender headless (`tools/blender/prep_soldier.py`)

```bash
/Users/182946/Applications/Blender.app/Contents/MacOS/Blender \
  --background --python tools/blender/prep_soldier.py
```

- imports `russian_soldier.glb` (default `--model`);
- imports Mixamo FBX clips from `RTS_Game/Animations(Unfinished)` (default
  `--anims`), remaps their curves onto the soldier's bones by stripping the
  `_NN` suffix (`mixamorig:Hips_01` ← `mixamorig:Hips`), and trims/renames them;
- generates a procedural **walk** cycle on the rig (`idle`, `walk`, `fire`,
  `hit`, `death`, `reload`);
- exports `assets/units/soldier/soldier.glb` (9.2 MB, 6 animations, ~1–7 s each).

| clip | source | length |
|---|---|---|
| `idle` | `Firing Rifle (1).fbx` frames 1–7 (aim stance, subtle loop) | 0.2 s |
| `walk` | procedural cycle (thigh/knee/arm swing + hip bob) | 1.0 s |
| `fire` | `Firing Rifle (1).fbx` | 1.2 s |
| `hit` | `Hit Reaction.fbx` | 1.87 s |
| `death` | `Prone Death.fbx` | 1.9 s |
| `reload` | `Reload.fbx` | 6.9 s |

The model is unarmed (hands in rifle grip, no weapon mesh). A rifle prop (e.g.
`RTS_Game/phase3/kits/ak74m.glb`) could be parented to the right-hand bone in
the prep script later.

### 2. Bake 2D isometric sprites — Godot (`tools/sprite_bake/bake_soldier.gd`)

```bash
godot --path . --resolution 320x240 --script res://tools/sprite_bake/bake_soldier.gd
```

Needs a GPU/rendering context (the baker renders a transparent `SubViewport`
with its own `World3D`), so it opens a small window briefly. It cannot run
with `--headless`.

- Parallel (orthographic) camera at **30° elevation, 45° azimuth**, ortho size
  2.6 m, looking at (0, 0.92, 0); two directional lights + ambient; transparent
  background, 4× MSAA. Output cell **128×128**.
- 8 facings: model rotated `i * 45°` about +Y; facing 0 faces the camera
  (screen-down / south). In game: `facing = round(atan2(dir.x - dir.y, dir.x + dir.y) / (PI/4)) mod 8`
  where `dir` is the grid-space facing vector.
- Each clip is sampled into a fixed number of columns:
  `idle 6 · walk 8 · fire 8 · hit 6 · death 8 · reload 8`, with playback fps in
  the manifest. Clips loop or hold their last frame.
- Writes one sheet per clip to `assets/units/soldier/sprites/<clip>.png`:
  **rows = facings (8), columns = frames**; cell (col, row) = frame `col` of
  facing `row`. `soldier_sprites.json` holds cell size, pivot, facings, clip
  frame counts / fps / loop flags and sheet paths.

Runtime (`scripts/view/soldier_sprites.gd`, `scripts/view/squad_view.gd`):
`Sprite2D` with `hframes = frames`, `vframes = 8`, `frame = facing * frames + col`,
offset set so the feet pivot (manifest `pivot`) sits on the squad's ground
point. Members are cosmetic; the number visible equals squad strength.

To re-bake a single clip, edit the `CLIPS` table in `bake_soldier.gd` (frame
count / fps / loop). To add a new unit, run the prep + bake steps with a new
output folder and swap the `META_PATH` in a per-unit sprite loader.

## Tests

```bash
godot --headless --path . --script res://tests/sim_tests.gd       # 50 sim checks
godot --headless --path . --script res://tests/demo_smoke.gd      # 15 demo-glue checks
godot --path . --resolution 1440x900 --script res://tests/demo_screenshot.gd -- /tmp/orbat_demo.png
```

`sim_tests.gd` covers: formation pathing (with wall/LOS), capture channel flip
→ income, interrupted channel decay, fire breaking the channel, auto-engage +
suppression decay, cover mitigation, pin/unpin, rout → safe-zone rally, blocked
rally while enemies are at the zone, cut-off dispersal, call-in rules, and the
OPFOR commander.

## Repo layout (new files)

```
project.godot
scenes/demo.tscn
scripts/demo.gd                  glue: map/world build, input, camera, selection, orders
scripts/sim/grid_map.gd          GridMapSim — tiles, cover, AStarGrid2D, LOS
scripts/sim/zone.gd              Zone — ownership + signed capture channel
scripts/sim/squad.gd             Squad — base squad AI / state machine
scripts/sim/sim_world.gd         SimWorld — income, channels, call-ins, OPFOR commander
scripts/view/soldier_sprites.gd  sheet/manifest loader
scripts/view/squad_view.gd       squad sprite layer (baked sprites + ring)
scripts/view/map_view.gd         iso terrain (retained draw)
scripts/view/map_overlay.gd      zones, channel bars, order markers
scripts/view/hud.gd              HUD
tools/blender/prep_soldier.py    model + clips + procedural walk → soldier.glb
tools/sprite_bake/bake_soldier.gd  GLB → 8-facing sprite sheets + manifest
assets/units/soldier/            soldier.glb + sprites/ + extracted textures
tests/sim_tests.gd, tests/demo_smoke.gd, tests/demo_screenshot.gd
```
