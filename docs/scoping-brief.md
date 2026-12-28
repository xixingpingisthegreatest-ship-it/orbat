# Dead Ground — Scoping Brief

**Status:** Draft v1 (post-discovery)
**Working title:** Dead Ground *(placeholder — run a trademark/domain/Steam check before public use)*
**Engine:** Godot 4.x, GDScript
**Mode for v1:** Single-player skirmish vs. AI

---

## 1. One-line pitch

A modern-military real-time strategy game on an isometric 2D battlefield where you command platoons rather than individual soldiers: capture ground to fund reinforcements, keep your formations alive under fire, and break the enemy's will before they break yours.

## 2. Design pillars (locked)

| Pillar | Decision |
|---|---|
| **Setting** | Modern military. Present-day / near-future conventional forces. Infantry squads, IFVs/APCs, MBTs, recon, mortars/artillery. No sci-fi. |
| **Fantasy** | Field commander, not base manager. You never build a base; you win ground and call in forces. |
| **Economy** | Territory control. Capture zones generate income over time. |
| **Reinforcement** | Income is spent on **call-ins** — units arrive with a delay and a cost, at held locations. |
| **Control** | Formation / platoon orders. Box-select, order groups in formation; units handle engagement, cover, and retreat on their own. |
| **Combat depth** | Cover, suppression, morale. Position and cohesion matter more than raw DPS. |
| **Scale** | ~100–150 units alive per side at peak (~300 total entities). |
| **Battlespace** | Flat 2D grid with **height tiers** (plateaus, cliffs, ramps) connected by ramps. |
| **Look** | 2D isometric sprites, pre-rendered/hand-made (final art); geometric placeholder tokens in grey-box. |
| **Info** | Fog of war. Scouting and vision matter. |
| **Multiplayer** | Out of scope for now. |

## 3. Core match loop

1. **Open** — each side starts with a home staging zone and a small force (e.g. recon element + one rifle platoon).
2. **Expand** — move formations to neutral capture zones (village, crossroads, fuel depot, hill, bridge). Holding a zone fills a capture bar; uncontested ownership flips it.
3. **Earn** — each held zone generates requisition per second (plus a small base trickle so a losing player is never fully locked out).
4. **Spend** — call in new units from a menu at held reinforcement points. Call-ins cost income and take time to arrive; losing the map makes reinforcements slower and farther away.
5. **Fight** — formations take cover automatically, suppress and get suppressed, and lose morale under casualties and flanking. Pinned units can't advance; broken units fall back.
6. **Win** — ticket bleed tied to zone control: holding more zones than the enemy drains their tickets faster; first side to zero loses. Target match length 15–25 minutes.

## 4. Grey-box prototype: definition of done

### In scope
1. **Map (one)** — tile/grid isometric map, flat with 2–3 height tiers connected by ramps. Tile types: open ground, road (speed bonus), forest (slow + cover + blocks vehicle movement or slows it), building blocks (cover, blocked), water (blocked), cliffs (blocked edge), 5–7 capture zones (3–5 neutral).
2. **Units (placeholder tokens)** — 3 types proposed:
   - **Rifle squad** — one simulated entity, with a few cosmetic member sprites. Takes cover, suppresses poorly, dies to suppression + flanking.
   - **IFV/APC** — fast, suppresses infantry well, weak to tanks.
   - **MBT** — heavy armor, strong vs. vehicles and structures, vulnerable in close terrain (forest/village) to infantry AT.
   - Squad = **one entity** (not 5–6 simulated soldiers). Keeps 100–150 entities per side meaningful.
3. **Orders & control**
   - Box select, shift add, click/box select single unit.
   - Right-click move → group moves in formation (slot assignment around facing, spacing, no stacking).
   - Attack-move, attack target, stop, hold.
   - Control groups 1–9, double-tap to center camera.
   - Units auto-acquire targets in range, auto-engage, auto-seek nearby cover, auto-fall back when broken.
4. **Movement & pathing**
   - Grid flow-field pathfinding shared across a group order; height tiers via ramp edges.
   - Local avoidance / separation so formations don't stack.
   - Terrain cost modifiers (road faster, forest slower, vehicles restricted).
5. **Combat**
   - Weapons: range, damage, armor type, rate of fire, accuracy, suppression value.
   - Cover: per-tile cover values (none / half / full) with facing-aware protection; units in cover take reduced damage and suppression.
   - Suppression: incoming fire builds a meter → reduced accuracy and speed → pinned (can't advance, must stay in cover) → recovers when fire stops.
   - Morale: drops from casualties, suppression, flanking, and being outnumbered → at threshold unit routs/falls back to nearest held point or rallies near allied units.
6. **Economy & call-ins**
   - Zone ownership, capture progress, income tick.
   - Call-in panel: unit types with cost, build/delivery time, population cost.
   - Delivery point = held reinforcement zone / home staging; units appear in formation.
   - Population cap so 100–150/side is a hard ceiling.
7. **Fog of war**
   - Grid visibility per team: unexplored / explored-not-visible / visible.
   - Per-unit vision ranges; higher tiers see farther; forest blocks or shortens vision.
   - Enemies outside vision are hidden and not targetable; last-known-position ghost markers are a stretch goal.
8. **AI opponent (skirmish)**
   - Utility scoring over zones every few seconds: which zones to capture, which to defend, where to mass for an attack.
   - Spends income by priority list (reinforce under-strength platoons, grab undefended zones, build an attack group, push).
   - Uses the same order API and rules as the player (no economic cheating).
9. **HUD**
   - Top bar: income, requisition, population, tickets.
   - Zone-control strip showing who holds what.
   - Call-in panel with costs, cooldown/delivery timers.
   - Minimap with zones and unit dots; click to jump camera.
   - Selection info + health/morale/suppression state bars.
   - Win/lose overlay with restart.
10. **Win/lose** — ticket bleed; restart without relaunching.

### Explicitly out of scope for grey-box
Base building, tech trees/upgrades, campaign/story, multiplayer, save/load, audio polish, final art/animation, air or naval layer, multiple maps, difficulty settings, tutorial, persistence.

## 5. Technical architecture notes (Godot 4, GDScript)

- **Rendering:** Fixed isometric camera (orthographic 2D, no rotation). Terrain as `TileMapLayer`s (or a custom-drawn layer) per height tier; **units as lightweight `Node2D` tokens or a custom `CanvasItem` that draws all tokens in batched passes** — avoid hundreds of physics bodies and per-unit heavy nodes. Y-sort units and tile layers; keep collision/selection in data, not in the physics server.
- **Authoritative data grid:** plain arrays for blocked, terrain cost, cover level, height level, zone id, and visibility. Visual tilemaps mirror this grid; gameplay never queries tilemap internals.
- **Simulation tick:** decouple from render. Run unit AI / orders / combat / economy at a fixed rate (e.g. 20 Hz); interpolate positions for render. Makes tests headless and keeps behaviour stable under load.
- **Pathfinding:** grid Dijkstra **flow field** per group order (goal = destination tile + formation slots), 8-directional with corner rules, ramp edges as level transitions. Local steering: separation + simple avoidance; no physics engine. A movement request reuses one flow field for the whole platoon.
- **Unit definitions:** Godot `Resource` files (stats, weapon blocks, armor type, speed, vision, call-in cost, token visuals) so new unit types are data, not code.
- **State machine per unit:** Idle, Moving, AttackMove, AttackTarget, Pinned, Retreating, Dead (with sub-behaviours for cover-seeking and target selection).
- **AI:** utility scores per zone (value × threat × distance × need); re-evaluate every 2–5 s; produces the same move/attack/call-in commands as the player. AI-vs-AI headless runs are the main balancing and regression harness.
- **Fog of war:** per-team visibility grid updated by dirty cells from vision sources; rendered as a separate overlay layer/shader, never by hiding nodes one by one.
- **Performance budget:** 300 entities total at 20 Hz logic → comfortable in GDScript if node count and per-tick allocations stay low. Profile with a built-in stress test (spawn 150/side on a bridge map) from the first week.

## 6. Suggested build order (each stage playable)

| Stage | Deliverable | Proves |
|---|---|---|
| **0. Skeleton** | Grid map, layers, camera pan/zoom, terrain data, debug overlay | Tile/grid foundation, iso rendering |
| **1. Movement** | Placeholder units, box-select, formation move, flow-field pathing, control groups | The core order loop; pathing on tiers/ramps |
| **2. Economy** | Capture zones, income, call-in panel, delivery, pop cap, win/lose tickets | The macro/territory loop |
| **3. Combat** | Range/auto-target, cover, suppression, morale; 3 unit types with counters | The combat depth; tune by headless sims |
| **4. Information** | Fog of war, minimap, alerts | The scouting/contest layer |
| **5. Opponent** | Skirmish AI, stress test at 150/side, perf pass | Actually playable game vs. AI |
| **6. Polish** | HUD completeness, feedback, restart, bug pass | Grey-box "done" |

## 7. Key risks & mitigations

- **Grey-box is overloaded** (formations + cover/suppression/morale + fog + skirmish AI all at once). → Staged plan above; combat depth values start near zero (damage-only) and get switched on in stage 3; AI can begin as "scripted waves taking nearest zone" before utility AI.
- **Crowding / pathing on ramps and chokepoints.** → Flow fields + formation spacing + separation steering; dedicated bridge/ramp stress map early.
- **Height tiers vs. 2D sprites.** → Simple LOS rule (higher tier sees farther; cliffs block except along ramps); tier boundaries visually explicit; don't allow units to shoot across cliffs without LOS.
- **2D pre-rendered art cost (later).** → Not a grey-box concern; plan a 3D→sprite-sheet render pipeline before real art begins.
- **GDScript performance at scale.** → Keep entity data in arrays/objects, single drawing pass for tokens, fixed 20 Hz tick, headless AI-vs-AI benchmarking from stage 1.
- **Scope creep.** → This document is the contract; anything not in §4 goes to a "post-prototype" list.

## 8. Assumptions made during scoping (confirm or correct)

1. **Capture-point income is in the grey-box** — territory control was chosen as the economy; income feeds call-ins.
2. **At least 2–3 combat unit types** are needed for suppression/cover to matter: Rifle squad, IFV/APC, MBT proposed.
3. **Win condition = ticket bleed tied to zone control**; target match length 15–25 minutes.
4. **A squad is one simulated entity** with cosmetic member sprites, not 5–6 simulated soldiers.
5. **AI plays by the same rules** as the player (same economy, same order API).
6. **One prototype map** with 5–7 capture zones and 2–3 height tiers.
7. **No timeline assumed yet** — build order is by stage, not by date.

## 9. Open questions before implementation

1. **Roster:** 3 types (rifle squad, IFV, MBT) for the grey-box, or add a mortar/artillery piece to make suppression and cover gameplay richer?
2. **Win condition:** ticket bleed tied to zone majority (proposed) vs. hold-all-zones timer?
3. **Grey-box visual language:** pure geometric tokens with NATO-style unit symbols, or simple silhouette sprites?
4. **Cadence:** what's your realistic build cadence (e.g. a few evenings per week)? Affects how finely the build order should be sliced.
5. **Working title:** ~~keep `ISO_RTS` for now, or name the project?~~ Decided: **Dead Ground** (working title, see §10).

## 10. Working title

**Dead Ground** — terrain a defender can't see or shoot into. Chosen as the working title for the repo, page, and project; it names the fog-of-war, height-tier, and cover pillars in one phrase. Run a trademark, domain, and Steam/Itch check before it goes on a store page. *Holdfast* and *Kestrel* are already used by other RTS repos in this account and were left out.

### Remaining candidates (if Dead Ground doesn't clear a check)
| Name | Meaning | Why it fits |
|---|---|---|
| **Salient** | A bulge pushed into enemy lines | One sharp word for what winning looks like on the map: territory projecting into contested space. Rare in game titles. |
| **Key Terrain** | Doctrinal term for ground that must be held | Literally names the capture-point economy and the game's thesis. |

### Doctrine / jargon
| Name | Meaning | Why it fits |
|---|---|---|
| **ORBAT** | Order of Battle — the roster of forces you call in | Five letters, techy and logo-friendly; reads like a command system. |
| **Firebreak** | A gap cut to stop fire from spreading | A zone you hold so the enemy's push dies there. Pairs with an amber-on-charcoal palette. |
| **Overmatch** | The combined-arms advantage created at one point | Aggressive and familiar to military readers; captures the moment a formation breaks. |

### Plain & punchy
| Name | Meaning | Why it fits |
|---|---|---|
| **Ground Taken** | — | Sounds like a war memoir; clean statement of the territory loop. |
| **Contested** | — | One word for every zone on the map; common word, harder to own in search. |
| **Line of Control** | Contested de-facto border | Signals territory control immediately, but long, and the acronym collides with "line of code". |

**Decision:** *Dead Ground* — adopted as the working title.
