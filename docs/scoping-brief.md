# Dead Ground — Scoping Brief

**Status:** Draft v2 (round-2 scoping answers folded in)
**Working title:** Dead Ground *(placeholder — run a trademark/domain/Steam check before public use)*
**Engine:** Godot 4.x, GDScript
**Mode for v1:** Single-player skirmish vs. AI
**Closest reference:** WARNO / Steel Division (Eugen Systems)

---

## 1. One-line pitch

A WARNO / Steel Division-flavoured modern-military RTS on an isometric 2D battlefield, played at platoon scale: hold territory to fund call-ins at captured reinforcement zones, and beat a second, distinct faction with cover, suppression, morale, and combined arms.

## 2. Design pillars (locked)

| Pillar | Decision |
|---|---|
| **Setting** | Modern military, present day / near future. Two fully distinct factions face off in the grey-box. No sci-fi. |
| **Feel reference** | WARNO / Steel Division: realistic weapons, ranges, and line of sight matter; territory funds the army; firefights are lethal; combined arms wins. |
| **Fantasy** | Field commander, not base manager. You never build a base; you win ground and call in forces. |
| **Economy** | Territory control. Capture zones generate income over time. |
| **Reinforcement** | Income is spent on **call-ins** delivered to **dedicated reinforcement zones** (home staging plus captured depots / airfields). Cost + delay. |
| **Control** | Formation / platoon orders. Box-select, order groups in formation; units handle engagement, cover, and retreat on their own. |
| **Time control** | **Real-time only** — no pause-and-issue orders, no game-speed toggles. |
| **Combat depth** | Cover, suppression, morale. Position and cohesion matter more than raw DPS. |
| **Casualties** | Squads lose members and firepower as HP falls. Vehicles are mobility-killed (immobile, still firing) or destroyed outright. |
| **Rout** | A broken unit auto-retreats to the nearest held zone and **cannot be ordered until it rallies**. |
| **Roster ambition** | **6–8 types per side** eventually: infantry variants, light vehicles / technicals, IFV + MBT, mortars / artillery, helicopters / air support, recon drones / UAVs. Grey-box: 3 types per faction. |
| **Scale** | ~100–150 units alive per side at peak (~300 total entities). |
| **Battlespace** | Flat 2D grid with **height tiers** (plateaus, cliffs, ramps). Higher tiers get **more vision and longer, more accurate effective range**; cliffs block line of sight except along ramps. |
| **Look** | 2D isometric sprites, pre-rendered / hand-made (final art); geometric placeholder tokens in grey-box. |
| **Info** | Fog of war. Scouting and vision matter. |
| **Multiplayer** | Out of scope for now. |
| **After the grey-box** | #1 priority is **more maps & roster** (content breadth). |

### Resolved in round 2

- Feel reference: **WARNO / Steel Division**
- Grey-box factions: **two distinct factions**
- Full roster ambition: **6–8 types per side** — infantry variants, light vehicles/technicals, IFV + MBT, mortars/artillery, helicopters/air support, recon drones/UAVs. *Not* chosen: anti-air, fortifications/engineers, logistics/supply.
- Casualties: squads drop members; vehicles disable or are destroyed.
- Rout: auto-retreat to nearest held zone, uncontrollable until rallied.
- Height tiers: vision + range/accuracy bonus.
- Reinforcement delivery: dedicated reinforcement zones captured and held on the map.
- Time control: real-time only.
- Post-grey-box priority: more maps & roster.
- Grey-box success test: **fun enough to want a rematch** + **a clear path to the next step** (not "all systems finished" or a perf number).

## 3. Core match loop

1. **Open** — each side starts at a home staging zone (its guaranteed reinforcement zone) with a small force (e.g. recon element + one rifle platoon).
2. **Expand** — move formations to neutral capture zones (village, crossroads, fuel depot, hill, bridge). Holding a zone fills a capture bar; uncontested ownership flips it.
3. **Earn** — each held capture zone generates requisition per second (plus a small base trickle so a losing side is never fully locked out).
4. **Spend** — call in new units at held **reinforcement zones**: home staging always works, and 1–2 neutral reinforcement zones (depot / airfield) can be captured for forward delivery. Call-ins cost income and take time to arrive; lose a zone and that delivery point closes.
5. **Fight** — formations take cover automatically, suppress and get suppressed, and lose members and morale under casualties, flanking, and encirclement. Pinned units can't advance; broken units auto-rout to the nearest held zone and can't be ordered until they rally.
6. **Win** — ticket bleed tied to zone control: holding more zones than the enemy drains their tickets faster; first side to zero loses. Target match length 15–25 minutes.

## 4. Grey-box prototype: definition of done

**Success test:** you can play a full match and want a rematch, and you can see clearly what to tune or cut next. It does **not** require every system to be finished or polished.

### In scope
1. **Map (one)** — tile/grid isometric map, flat with 2–3 height tiers connected by ramps. Tile types: open ground, road (speed bonus), forest (slow + cover), buildings (cover, blocked), water/cliff (blocked edge). 5–7 capture zones (3–5 neutral), a home staging zone per side, and 1–2 neutral reinforcement zones *(proposed — see §9)*.
2. **Units (placeholder tokens)** — **two distinct factions × three archetypes = six unit types**:
   - **Rifle squad** — one simulated entity with a member count (strength); loses members and firepower as HP falls. Takes cover, suppresses poorly, dies to suppression + flanking.
   - **IFV/APC** — fast, suppresses infantry well, weak to tanks.
   - **MBT** — heavy armour, strong vs. vehicles, vulnerable in close terrain (forest / village) to infantry AT.
   - **Faction split (proposed):**
     - **Faction A — NATO-style:** professional squads, better optics/vision, accurate ATGMs, expensive.
     - **Faction B — OPFOR-style:** cheaper, more numerous squads, older armour / light vehicles, quantity over quality.
   - Squad = **one entity** (not 5–6 simulated soldiers). Keeps 100–150 entities per side meaningful.
3. **Orders & control**
   - Box select, shift add, click/box select single unit.
   - Right-click move → group moves in formation (slot assignment around facing, spacing, no stacking).
   - Attack-move, attack target, stop, hold.
   - Control groups 1–9, double-tap to center camera.
   - Units auto-acquire targets in range, auto-engage, auto-seek nearby cover; a broken unit auto-routs to the nearest held zone and cannot be ordered until rallied.
4. **Movement & pathing**
   - Grid flow-field pathfinding shared across a group order; height tiers via ramp edges.
   - Local avoidance / separation so formations don't stack.
   - Terrain cost modifiers (road faster, forest slower, vehicles restricted).
5. **Combat**
   - Weapons: range, damage, armor type, rate of fire, accuracy, suppression value.
   - Cover: per-tile cover values (none / half / full) with facing-aware protection; units in cover take reduced damage and suppression.
   - Suppression: incoming fire builds a meter → reduced accuracy and speed → pinned (can't advance, must stay in cover) → recovers when fire stops.
   - Morale: drops from casualties, suppression, flanking, and being outnumbered → at threshold the unit **routs**: auto-retreat to the nearest reachable held zone, uncontrollable until it rallies there. If no held zone is reachable, it disperses/is lost *(proposed)*.
   - Casualties: squads lose members and firepower as strength falls; vehicles roll for **mobility kill** (immobile but still firing) vs. **destroyed**.
   - Height: higher tiers get more vision, longer effective weapon range, and an accuracy bonus against lower targets; cliffs block LOS except along ramps.
6. **Economy & call-ins**
   - Capture zones: ownership, capture progress, income tick.
   - Reinforcement zones: home staging + capturable neutral depot/airfield zones; call-ins are delivered only at held reinforcement zones.
   - Call-in panel: unit types with cost, delivery time, population cost.
   - Delivered units arrive in formation at the chosen held reinforcement zone.
   - Population cap so 100–150/side is a hard ceiling.
7. **Fog of war**
   - Grid visibility per team: unexplored / explored-not-visible / visible.
   - Per-unit vision ranges; higher tiers see farther; forest blocks or shortens vision.
   - Enemies outside vision are hidden and not targetable; last-known-position ghost markers are a stretch goal.
8. **AI opponent (skirmish)**
   - Utility scoring over zones every few seconds: which zones to capture, which to defend, where to mass for an attack. Values reinforcement zones as well as income zones.
   - Spends income by priority list (reinforce under-strength platoons, grab undefended zones, build an attack group, push).
   - Uses the same order API and rules as the player (no economic cheating).
9. **HUD**
   - Top bar: income, requisition, population, tickets.
   - Zone-control strip showing who holds what (capture zones and reinforcement zones).
   - Call-in panel with costs, cooldown/delivery timers.
   - Minimap with zones and unit dots; click to jump camera.
   - Selection info + health, morale, suppression, and squad strength state bars.
   - Win/lose overlay with restart.
10. **Win/lose** — ticket bleed; restart without relaunching.

### Explicitly out of scope for grey-box
Base building, tech trees/upgrades, campaign/story, multiplayer, save/load, audio polish, final art/animation, multiple maps, anti-air, helicopters/air support, drones/UAVs, fortifications/engineers, logistics/supply, difficulty settings, tutorial, persistence.

## 5. Technical architecture notes (Godot 4, GDScript)

- **Rendering:** Fixed isometric camera (orthographic 2D, no rotation). Terrain as `TileMapLayer`s (or a custom-drawn layer) per height tier; **units as lightweight `Node2D` tokens or a custom `CanvasItem` that draws all tokens in batched passes** — avoid hundreds of physics bodies and per-unit heavy nodes. Y-sort units and tile layers; keep collision/selection in data, not in the physics server.
- **Authoritative data grid:** plain arrays for blocked, terrain cost, cover level, height level, zone id/type (income vs reinforcement), and visibility. Visual tilemaps mirror this grid; gameplay never queries tilemap internals.
- **Simulation tick:** decouple from render. Run unit AI / orders / combat / economy at a fixed rate (e.g. 20 Hz); interpolate positions for render. Makes tests headless and keeps behaviour stable under load.
- **Pathfinding:** grid Dijkstra **flow field** per group order (goal = destination tile + formation slots), 8-directional with corner rules, ramp edges as level transitions. Local steering: separation + simple avoidance; no physics engine. A movement request reuses one flow field for the whole platoon.
- **Unit definitions:** Godot `Resource` files (faction, stats, weapon blocks, armor type, speed, vision, squad strength, call-in cost, token visuals) so new unit types are data, not code. Both factions' rosters share one archetype template and diverge through stats/gear.
- **State machine per unit:** Idle, Moving, AttackMove, AttackTarget, Pinned, Routing, Rallying, Dead (with sub-behaviours for cover-seeking and target selection). Tracks squad strength (member count) and vehicle mobility state.
- **AI:** utility scores per zone (value × threat × distance × need); re-evaluate every 2–5 s; produces the same move/attack/call-in commands as the player. AI-vs-AI headless runs are the main balancing and regression harness.
- **Fog of war:** per-team visibility grid updated by dirty cells from vision sources; rendered as a separate overlay layer/shader, never by hiding nodes one by one.
- **Performance budget:** 300 entities total at 20 Hz logic → comfortable in GDScript if node count and per-tick allocations stay low. Profile with a built-in stress test (spawn 150/side on a bridge map) from the first week.

## 6. Suggested build order (each stage playable)

| Stage | Deliverable | Proves |
|---|---|---|
| **0. Skeleton** | Grid map, layers, camera pan/zoom, terrain data, debug overlay | Tile/grid foundation, iso rendering |
| **1. Movement** | Placeholder units, box-select, formation move, flow-field pathing, control groups | The core order loop; pathing on tiers/ramps |
| **2. Economy** | Capture zones, reinforcement zones, income, call-in panel, delivery, pop cap, win/lose tickets | The macro/territory loop |
| **3. Combat** | Range/auto-target, cover, suppression, morale/rout, squad member loss, vehicle mobility kills; three archetypes differentiated across two factions (six types) | The combat depth; tune by headless sims |
| **4. Information** | Fog of war, minimap, alerts | The scouting/contest layer |
| **5. Opponent** | Skirmish AI, stress test at 150/side, perf pass | Actually playable game vs. AI |
| **6. Polish** | HUD completeness, feedback, restart, bug pass | Grey-box "done" |

**Fun gate (end of stage 3, before stage 4):** run a full match loop against a crude scripted opponent and ask the success questions — *do I want a rematch? can I see what to tune or cut next?* If not, iterate on movement/economy/combat before spending time on fog of war, full AI, or polish. This is the earliest honest signal on whether the core is worth continuing.

## 7. Key risks & mitigations

- **Grey-box is overloaded** (formations + cover/suppression/morale + fog + skirmish AI + two factions all at once). → Staged plan above; combat depth values start near zero (damage-only) and get switched on in stage 3; the two factions start from the same three archetypes and diverge by stat block before unique mechanics; AI can begin as "scripted waves taking nearest zone" before utility AI.
- **Two distinct factions multiply the grey-box work.** → Six unit types instead of three; keep them as data resources on a shared archetype template, and use placeholder tokens so the extra cost is stats/balance, not art.
- **Air without air defence.** → Helicopters / air support and drones are in the full vision but anti-air was not picked. Decide early: add MANPADS/SPAAG to the 6–8 roster, or keep air as limited off-map support that cannot dominate.
- **Reinforcement-zone snowball.** → If the enemy holds your delivery zones the game can run away. Home staging always delivers; keep a small base income trickle; tune capture times and zone count so comebacks stay possible.
- **Crowding / pathing on ramps and chokepoints.** → Flow fields + formation spacing + separation steering; dedicated bridge/ramp stress map early.
- **Height tiers vs. 2D sprites.** → Simple rule: higher tiers see farther and shoot farther/more accurately; cliffs block line of sight except along ramps. Tier boundaries visually explicit.
- **Routing edge cases.** → Rout path is "nearest reachable held zone"; if none, unit disperses. Test routs through chokepoints and rallies at a crowded zone.
- **2D pre-rendered art cost.** → Now a near-term dependency because "more maps & roster" is the #1 post-grey-box step. Plan the 3D→sprite-sheet render pipeline and a map/unit data pipeline before real content production starts.
- **Real-time only with deep systems.** → No pause or speed controls means orders must be simple and units must behave well autonomously; watch cognitive load during the fun gate; formation orders and auto-rout are the pressure valve.
- **GDScript performance at scale.** → Keep entity data in arrays/objects, single drawing pass for tokens, fixed 20 Hz tick, headless AI-vs-AI benchmarking from stage 1.
- **Scope creep.** → This document is the contract; anything not in §4 goes to a "post-prototype" list.

## 8. Assumptions made during scoping (confirm or correct)

1. **Capture-point income is in the grey-box** — territory control was chosen as the economy; income feeds call-ins.
2. **Grey-box roster = two distinct factions × three archetypes (rifle squad, IFV/APC, MBT) = six unit types.** The NATO-style quality/optics vs. OPFOR-style quantity split is a proposal.
3. **Win condition = ticket bleed tied to zone control**; target match length 15–25 minutes.
4. **A squad is one simulated entity** with a member count (strength + firepower scaling), not 5–6 individually simulated soldiers; **vehicles are mobility-killed or destroyed**.
5. **AI plays by the same rules** as the player (same economy, same order API).
6. **One prototype map**: 5–7 capture zones, 2–3 height tiers, a home staging zone per side, plus 1–2 neutral reinforcement zones that act as forward call-in delivery points.
7. **Real-time only** — no pause-and-issue orders and no speed toggles.
8. **Rout = auto-retreat to the nearest reachable held zone, uncontrollable until rallied there.** With no reachable held zone, the unit disperses/is lost.
9. **After the grey-box, the #1 priority is more maps & roster**, which makes map tooling and the 3D→sprite-sheet pipeline prerequisites for content production.
10. **No timeline assumed yet** — build order is by stage, not by date.

## 9. Open questions before implementation

1. **Faction identity:** confirm the two-faction split — quality/optics NATO-style vs. cheap/numerous OPFOR-style — and that each gets 3 types (six total) in the grey-box?
2. **Air-defence gap:** helicopters/air support and recon drones are in the vision, but anti-air was not picked. Add MANPADS/SPAAG to the roster, or keep air as limited off-map support only?
3. **Reinforcement zones:** proposal is home staging always delivers + 1–2 neutral capturable reinforcement zones per map. Confirm count and whether reinforcement zones also generate income.
4. **Routing edge case:** what happens to a broken unit with no reachable held zone — disperse/lost (proposed), rout off-map and be re-callable, or surrender?
5. **Win condition:** ticket bleed tied to zone majority (proposed) vs. hold-all-zones timer?
6. **Grey-box visual language:** geometric tokens with NATO-style unit symbols (proposed) or simple silhouette sprites?
7. **Cadence:** what's your realistic build cadence (e.g. a few evenings per week)? Affects how finely the build order should be sliced.
8. ~~**Working title:**~~ Decided: **Dead Ground** (working title, see §10).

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
