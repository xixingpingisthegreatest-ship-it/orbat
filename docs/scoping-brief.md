# ORBAT — Scoping Brief

**Status:** Draft v5 (title and model licensing settled)
**Title:** **ORBAT** — "order of battle", the roster of forces you call in. *(Former codename: Dead Ground, retired — an existing Steam game uses it. Run a formal trademark/domain check on ORBAT before the store page.)*
**Engine:** Godot 4.x, GDScript
**Mode for v1:** Single-player skirmish vs. AI
**Closest reference:** WARNO / Steel Division (Eugen Systems)
**Team model:** You write the code; the assistant handles architecture, plans, tests, and reviews. Slow burn, no deadline.
**End goal:** Paid itch.io demo, then Steam launch (hopefully).
**Asset library:** `/Users/182946/Downloads/RTS_Game` — owner confirms all models are licensed (see §11).

---

## 1. One-line pitch

A WARNO / Steel Division-flavoured modern-military RTS on an isometric 2D battlefield, played at platoon scale: hold territory to fund call-ins from your home staging zone, and beat a rival P5 power with cover, suppression, morale, combined arms, and a full modern roster.

## 2. Design pillars (locked)

| Pillar | Decision |
|---|---|
| **Setting** | Modern military, present day / near future. Real countries with real kit. |
| **Factions (long-term)** | All **five UN P5 powers — US, UK, France, Russia, China** — each with its own real-kit roster; **extra countries later**. The grey-box fields **two** of the P5 (pair TBC; US vs Russia proposed). |
| **Factions (doctrine)** | Doctrine split, not tech split: one side armour / combined-arms heavy, the other infantry / ambush / artillery heavy (how the P5 map onto doctrines TBC). |
| **Feel reference** | WARNO / Steel Division: realistic weapons, ranges, and line of sight; territory funds the army; firefights are **lethal and quick**; combined arms wins. |
| **Fantasy** | Field commander, not base manager. You never build a base; you win ground and call in forces. |
| **Economy** | Territory control. Capture zones generate income. **Capture is a channel** — any unit can channel; moving or taking fire breaks it; progress decays; capturing units can still shoot. |
| **Reinforcement** | Income is spent on **call-ins** delivered at your **home staging zone only** — the single delivery point. Reinforcements then march to the front. |
| **Call-in access** | **Everything is available from the start**, income-limited. No tech tree, no phases, no battlegroups. |
| **Army ceiling** | **No population cap** — income alone limits army size. ~100–150 units per side is the stress-test target, not a rule. |
| **Control** | Formation / platoon orders. Box-select, order groups in formation; units handle engagement, cover, and retreat on their own. |
| **Time control** | **Real-time only** — no pause-and-issue orders, no game-speed toggles. |
| **Combat depth** | Cover, suppression, morale, and the capture channel. Position and cohesion matter more than raw DPS. |
| **Casualties** | Squads lose members and firepower as HP falls. Vehicles are mobility-killed (immobile, still firing) or destroyed outright. |
| **Rout** | A broken unit auto-retreats to the nearest held zone; it rallies only when that zone is **safe** (uncontested). With no reachable held zone it disperses and is lost. |
| **Grey-box roster** | **Full roster in the grey-box**: **6–8 types per faction** (12–16 unit types total), not 3. Core three per side first (line squad, IFV/APC, MBT equivalents); then infantry variants (ATGM team, recon/sniper team), light vehicles / technicals, mortars / artillery (indirect fire), and recon drones. No helicopters, air support, or anti-air. |
| **Long-term roster** | 6–8 types per country × five P5 countries = 30–40 types, plus extra countries later. Built from your 3D model library through the 3D→2D sprite pipeline. |
| **Scale** | ~100–150 units alive per side at peak (~300 total entities) as a performance target. |
| **Map** | **Large** isometric map (~128×128+ tiles), flat with 2–3 **height tiers** (plateaus, cliffs, ramps). Higher tiers get more vision and longer, more accurate effective range; cliffs block line of sight except along ramps. |
| **Map editor** | **In-engine map editor right after the fun gate** (inside the grey-box). |
| **Look** | 2D isometric sprites **baked from your 3D model library** (hundreds of models) via a 3D→2D sprite pipeline. **Rough baked sprites land early** in the grey-box; final art is polished later. |
| **Info** | Fog of war. Scouting and vision matter; recon drones are mobile vision. |
| **Multiplayer** | Out of scope for now. |
| **Platforms** | This Mac + Windows/Linux desktop. Mouse and keyboard. |
| **Title** | **ORBAT** — order of battle. Replaces the retired "Dead Ground" codename (existing Steam game). |
| **Commercial** | **End goal: paid itch.io demo, then Steam launch (hopefully).** Model licences confirmed by the owner; CC-BY models need a credits file, and WARNO-named / Mixamo items need a second look (§11). |

### Resolved in round 4

- Countries: **all P5** (US, UK, France, Russia, China) across the full game, extra countries later; grey-box uses two of them (pair TBC).
- Grey-box roster: **full 6–8 types per side** (not just the core three).
- Map editor: **right after the fun gate**.
- Art: sprites are **baked from your 3D model library**.
- Capture channel: **any unit channels; progress decays; capturing units can still shoot** — confirmed.
- End goal: **paid itch.io demo → Steam**.

### Resolved in round 5

- **Title: ORBAT** (order of battle). "Dead Ground" retired.
- **Models: licensed.** Library inspected at `/Users/182946/Downloads/RTS_Game` — 220 GLB + 50 FBX + 21 ZIP packs; 128-model Sketchfab subset in `phase3/` is CC-BY-4.0 with a manifest; owner confirms everything is licensed. Attribution and a couple of source checks noted in §11.

## 3. Core match loop

1. **Open** — each side starts at its home staging zone with a small force — enough to scout and take one zone, not enough to hold everything.
2. **Expand** — move formations onto neutral capture zones (village, crossroads, fuel depot, hill, bridge). A unit must stay in the zone and out of fire to fill the capture bar (**channel**); moving or taking fire breaks it. Uncontested ownership flips the zone.
3. **Earn** — each held capture zone generates requisition per second (plus a small base trickle so a losing side is never fully locked out).
4. **Spend** — call in any unit on the full roster from minute one; income is the only limit. Reinforcements arrive at **home staging** and march to the front.
5. **Fight** — formations take cover automatically, suppress and get suppressed, and lose members and morale under fire, flanking, and encirclement. Pinned units can't advance; broken units auto-rout to the nearest held zone, rally only once it is safe, and disperse if cut off. Recon drones extend vision; mortars and artillery break capture standoffs with indirect fire.
6. **Win** — ticket bleed tied to zone control: holding more zones than the enemy drains their tickets faster; first side to zero loses. Target match length 15–25 minutes.

## 4. Grey-box prototype: definition of done

**Success test:** you can play a full match and want a rematch, and you can see clearly what to tune or cut next. It does **not** require every system to be finished or polished.

> **Scope warning:** the grey-box now includes a **full 6–8-type roster per faction**, **indirect fire and drones**, **an in-engine map editor**, **baked rough art**, and **AI for the full roster**. The fun gate after stage 3 (core three types per side, before editor/fog/full roster) is what keeps this from becoming an endless build without a playable check.

### In scope
1. **Map (one hand-built) + map editor** — large isometric grid, ~128×128+ tiles, flat with 2–3 height tiers connected by ramps. Tile types: open ground, road (speed bonus), forest (slow + cover), buildings (cover, blocked), water/cliff (blocked edge). 5–7 capture zones (3–5 neutral), plus a **home staging zone per side** — the only reinforcement point. **In-engine map editor**: paint terrain and height tiers, ramps, cover/props, capture zones and staging points; save/load the game's map format; validate connectivity.
2. **Units (full roster, 6–8 types per faction; two factions = 12–16 types)** — data-driven resources with real-kit names and rough baked sprites.
   - **Core three per faction (needed for the fun gate at stage 3):** line rifle squad, IFV/APC equivalent, MBT equivalent.
   - **Full-roster additions per faction:** second infantry variant (ATGM / anti-tank team), third infantry variant (recon / sniper team), light vehicle / technical, mortar or towed artillery (indirect fire), recon drone. *(Exact counts per faction — 6, 7, or 8 — TBC.)*
   - Squads are one simulated entity with a member count (strength): lose members and firepower as HP falls. Vehicles are mobility-killed or destroyed.
   - **Recon drone:** flying, vision-only unit; extends vision over terrain and units; no weapons; no anti-air in the grey-box.
   - **Mortars / artillery (indirect fire):** target a ground point or zone, shell flight time, scatter, area damage and suppression; breaks capture channels and pinned standoffs. Spotting rules to be tuned (proposed: can fire without LOS at reduced accuracy; accurate with a friendly unit spotting).
3. **Orders & control**
   - Box select, shift add, click/box select single unit.
   - Right-click move → group moves in formation (slot assignment around facing, spacing, no stacking).
   - Attack-move, attack target, stop, hold.
   - Control groups 1–9, double-tap to center camera.
   - Units auto-acquire targets in range, auto-engage, auto-seek nearby cover; a broken unit auto-routs to the nearest held zone and cannot be ordered until it rallies there **and the zone is safe**.
4. **Movement & pathing**
   - Grid flow-field pathfinding shared across a group order; height tiers via ramp edges.
   - Local avoidance / separation so formations don't stack.
   - Terrain cost modifiers (road faster, forest slower, vehicles restricted); map scale ~128×128+ per flow field.
5. **Combat**
   - Weapons: range, damage, armor type, rate of fire, accuracy, suppression value. **Lethal and quick**: well-placed fire kills in seconds; cover and suppression decide who gets the first shot.
   - Cover: per-tile cover values (none / half / full) with facing-aware protection; units in cover take reduced damage and suppression.
   - Suppression: incoming fire builds a meter → reduced accuracy and speed → pinned (can't advance, must stay in cover) → recovers when fire stops.
   - Morale: drops from casualties, suppression, flanking, and being outnumbered → at threshold the unit **routs**: auto-retreat to the nearest reachable held zone, uncontrollable until it rallies **only when that zone is safe (uncontested)**. If no held zone is reachable, it disperses and is lost.
   - Casualties: squads lose members and firepower as strength falls; vehicles roll for **mobility kill** (immobile but still firing) vs. **destroyed**.
   - Height: higher tiers get more vision, longer effective weapon range, and an accuracy bonus against lower targets; cliffs block LOS except along ramps.
   - Indirect fire: mortars/artillery fire missions with flight time, scatter, area damage and suppression; effective against cover, capture channels, and clustered formations.
   - Drones: vision-only UAV with a large vision radius; affected by nothing in the grey-box (no AA); hidden from the enemy unless in their vision.
6. **Economy, capture & call-ins**
   - Capture zones: ownership, capture progress, income tick.
   - **Capture channel:** any unit can channel; moving or taking fire breaks it; progress decays when interrupted; capturing units can still shoot. *(Decided.)*
   - **Call-ins deliver only to home staging**; called units arrive in formation and march to the front.
   - Call-in panel: the whole roster available from the start, with cost and delivery time. No pop cap, no tech tree, no phases, no battlegroups.
   - Income tuned so equilibrium army size sits around the 100–150/side performance target.
7. **Fog of war**
   - Grid visibility per team: unexplored / explored-not-visible / visible.
   - Per-unit vision ranges; higher tiers see farther; forest blocks or shortens vision; recon drones add a large mobile vision radius.
   - Enemies outside vision are hidden and not targetable; last-known-position ghost markers are a stretch goal.
8. **AI opponent (skirmish)**
   - Utility scoring over zones every few seconds: which zones to capture, which to defend, where to mass for an attack.
   - Spends income by priority list (reinforce under-strength platoons, grab undefended zones, build an attack group, push); uses all unit types in its roster (drones for vision, artillery to break channels).
   - Uses the same order API and rules as the player (no economic cheating).
9. **HUD**
   - Top bar: income, requisition, tickets (no population — there is no cap).
   - Zone-control strip showing who holds what.
   - Call-in panel with the full roster, costs, and delivery timers.
   - Minimap with zones and unit dots; click to jump camera.
   - Selection info + health, morale, suppression, and squad strength state bars.
   - Win/lose overlay with restart.
10. **Win/lose** — ticket bleed from zone majority; restart without relaunching.
11. **Rough art pass** — early sprites baked from the **RTS_Game 3D model library** (220 GLB + 128 CC-BY Sketchfab models) replace bare tokens: units, terrain, zones. Rough, not final. Includes a repeatable bake pipeline (3D models → spritesheets) so more units can follow.
12. **In-engine map editor (after the fun gate)** — see item 1.

### Explicitly out of scope for grey-box
Base building, tech trees / phases / battlegroups, campaign / story, multiplayer, save / load, audio polish, final art / animation, extra countries beyond the grey-box pair, extra maps beyond the prototype (the editor can make them, but the grey-box ships one), helicopters / air support, anti-air, fortifications / engineers, logistics / supply, population cap, difficulty settings, tutorial, persistence, store/publishing integration, title/branding finalisation.

## 5. Technical architecture notes (Godot 4, GDScript)

- **Rendering:** Fixed isometric camera (orthographic 2D, no rotation). Terrain as `TileMapLayer`s (or a custom-drawn layer) per height tier; units as lightweight `Node2D`s or one custom `CanvasItem` drawing baked sprites/tokens in batched passes — no physics bodies per unit. Y-sort units and tile layers; keep collision/selection in data.
- **Sprite pipeline (3D→2D):** render 3D models from the **RTS_Game library** from the fixed iso angle into 8-direction (TBC) sprite sheets/atlases with animation clips mapped to the unit state machine (idle, move, attack, death; plus deploy/fire for artillery, hover for drones). Rough passes use the same pipeline at lower fidelity. The existing `3d-to-2d` baker in this account is the starting point. **Owner confirms the library is licensed**; the CC-BY Sketchfab subset needs a credits file generated from `phase3/manifest.csv`, and the 17 WARNO-named models + Mixamo animations deserve a second look (§11).
- **Authoritative data grid:** plain arrays for blocked, terrain cost, cover level, height level, zone id, capture-channel state, and visibility. Visual tilemaps mirror this grid; gameplay never queries tilemap internals.
- **Map format:** one serializable map format (terrain layers, height tiers, ramps, zones, staging points, props) that the runtime loader reads and the **in-engine map editor** writes. Design it for the editor from day 1 (stage 0); the editor itself arrives right after the fun gate.
- **Simulation tick:** decouple from render. Run unit AI / orders / combat / economy at a fixed rate (e.g. 20 Hz); interpolate positions for render. Makes tests headless and keeps behaviour stable under load.
- **Pathfinding:** grid Dijkstra **flow field** per group order (goal = destination tile + formation slots), 8-directional with corner rules, ramp edges as level transitions. Local steering: separation + simple avoidance; no physics engine. On a 128×128+ grid a flow field is 16k+ cells — fine at group-order frequency.
- **Unit definitions:** Godot `Resource` files (faction, role, stats, weapon blocks, armor type, speed, vision, squad strength, call-in cost, sprite atlas, animation set). Faction rosters are asymmetric lists of resources.
- **State machine per unit:** Idle, Moving, AttackMove, AttackTarget, Capturing, Pinned, Routing, Rallying, Dead (with sub-behaviours for cover-seeking and target selection). Tracks squad strength (member count) and vehicle mobility state. Artillery adds a firing-mission state; drones use a simple patrol/hover state.
- **Indirect fire:** target cell → flight timer → impact with scatter; resolves area damage + suppression on units in radius and interacts with the capture channel. Spotting/LOS rules live in one shared function so AI and player use the same rules.
- **Capture channel:** per-zone channel state owned by the capturing unit(s); breaks on movement or damage → progress decays; zone ownership flips when the bar completes.
- **AI:** utility scores per zone (value × threat × distance × need); re-evaluate every 2–5 s; produces the same move/attack/call-in/fire-mission commands as the player. AI-vs-AI headless runs are the main balancing and regression harness for the full roster.
- **Fog of war:** per-team visibility grid updated by dirty cells from vision sources (units + drones); rendered as a separate overlay layer/shader, never by hiding nodes one by one.
- **Performance budget:** target ~300 entities at 20 Hz logic, stress-tested to 150+/side. With no pop cap, watch entity growth; sprite atlases and draw batches become the main cost with hundred-model rosters.

## 6. Suggested build order (each stage playable)

| Stage | Deliverable | Proves |
|---|---|---|
| **0. Skeleton** | Large grid map (~128×128+, 2–3 tiers), tile layers, camera pan/zoom, map format + loader, debug overlay | Foundation; map format the editor will write |
| **1. Movement** | Placeholder units, box-select, formation move, flow-field pathing, control groups, bridge stress test | The core order loop |
| **2. Economy** | Capture zones + channel capture, income, home-staging call-ins (core units from start, no pop cap), call-in panel, ticket bleed, win/lose | The macro/territory loop |
| **3. Combat core** | Three core types per faction (6 types): range/auto-target, cover, suppression, morale/rout (safe-zone rally, cut-off dispersal), squad member loss, vehicle mobility kills, lethal quick TTK; first rough sprites baked from 3D models | The combat depth |
| **★ FUN GATE** | Full loop vs. a crude scripted opponent — *do I want a rematch? can I see what to tune or cut next?* | **Go / iterate before building more** |
| **4. Map editor** | In-engine editor: terrain + height tiers, ramps, cover/props, capture zones, staging points, save/load the map format, basic validation; produces a second playable map | Maps become cheap to iterate |
| **5. Information** | Fog of war, minimap, alerts, last-known-position markers (stretch) | The scouting layer; prerequisite for drones |
| **6. Full roster** | Remaining 3–5 types per faction: ATGM team, recon/sniper team, light vehicle / technical, mortars/artillery (indirect fire), recon drones (vision); rough sprites for all | Full 6–8 types per side; combined arms |
| **7. Opponent** | Skirmish AI for the full roster (drones + artillery), AI-vs-AI headless harness, 150/side stress run on the large map, perf pass | Playable game vs. AI |
| **8. Polish** | Complete HUD, feedback, rough art pass across all units/tiles, restart, bug pass, definition-of-done review | Grey-box "done" |

**Fun gate (end of stage 3, before the editor, fog of war, or full roster):** play a full match loop against a crude scripted opponent and ask the success questions. If the answer is no, iterate on movement/economy/combat before spending time on the map editor, fog of war, or the remaining roster. This is the earliest honest signal on whether the core is worth continuing.

**After the grey-box:** paid itch.io demo → Steam; finish the remaining P5 countries (US, UK, France, Russia, China), more maps via the editor, polish final art from the 3D library and audio, tutorial, and clear the game title before any store page goes up.

## 7. Key risks & mitigations

- **The grey-box is now a lot bigger** (full 12–16-type roster + indirect fire + drones + map editor + all systems + rough art + AI). → Fun gate on the core three types per side before anything else; editor timeboxed to paint/place/save/load; roster units added one at a time after the gate; AI starts scripted.
- **Five-country long-term roster explosion** (5 × 6–8 = 30–40 types, plus extras). → Shared role templates per country with data-driven stats and real-kit names; the 3D model library + bake pipeline is the content unlock; extra countries only after P5. **Coverage gap:** the library is strong for US/UK/European and Russian kit (phase3 splits roles into "AC" and "CC" sets) but has **no obvious Chinese models** — China will need new kit or a later slot.
- **Title & attribution compliance for ORBAT.** → ORBAT looked open in a spot-check (no Steam game of that name; an unrelated military-model shop uses orbat.eu), but do a formal trademark + domain search before any store page. The 128-model Sketchfab subset is **CC-BY-4.0**: generate a credits file from `phase3/manifest.csv` (author + link required).
- **Model sources beyond the CC-BY set.** → Owner confirms the library is licensed, but it also contains 17 WARNO-named models and 344 Mixamo animation files (plus ZIP packs of mixed origin). Re-verify those sources' commercial terms, keep receipts/manifests on file, and swap anything unclear before the paid release.
- **3D→2D sprite pipeline.** → Decide facing count and animation set early; consistent iso camera angle and lighting rig across all models; rough bakes early; watch atlas memory and draw batches with a 12–16-type roster.
- **Long marches from home staging on a large map.** → Home-only delivery + ~128×128+ tiles means reinforcements can walk a long way; mitigate with road networks, generous vehicle speeds, staging zones placed toward the action, and tuning; revisit if the fun gate says it drags.
- **No population cap.** → Army size floats with the economy and can blow past the 150/side perf budget or turn into a swarm; tune income equilibrium, stress test up to 150–200/side.
- **Capture channel standoffs.** → Units under fire can't capture, which can stall pushes; suppression, artillery, and flanking are the intended breakers; decay (not reset) on interruption; watch during tuning.
- **Indirect fire and drones balancing.** → Artillery without AA/air needs fire-control limits (flight time, scatter, ammo/cooldown); drones are free vision until they're not; tune with headless AI-vs-AI runs.
- **Crowding / pathing on ramps and chokepoints** at 128×128+ scale. → Flow fields + formation spacing + separation steering; dedicated bridge/ramp stress map early.
- **Height tiers vs. 2D sprites.** → Simple rule: higher tiers see farther and shoot farther/more accurately; cliffs block line of sight except along ramps. Tier boundaries visually explicit.
- **Real-time only + lethal, quick firefights.** → Punishing; clear feedback (state icons, hit/death feedback, audio cues later) and formation orders/auto-rout must carry the cognitive load.
- **Real-world countries and kit on a paid store.** → Real country and equipment names are fine to use, but avoid manufacturer logos/trade dress, don't imply endorsement, and get legal/trademark review before launch.
- **GDScript performance at scale + large map + full roster.** → Entity data in arrays/objects, single draw pass, fixed 20 Hz tick, headless AI-vs-AI benchmarking from stage 1.
- **Scope creep.** → This document is the contract; anything not in §4 goes to a "post-prototype" list.

## 8. Assumptions made during scoping (confirm or correct)

1. **Capture income + a small base trickle**; capture is a channel: any unit channels, moving or taking fire breaks it, progress decays, capturing units can still shoot. *(Decided.)*
2. **Long-term factions: all five P5 powers** (US, UK, France, Russia, China) with real kit; **extra countries later**. **Grey-box fields two of them** (pair TBC; US vs Russia proposed).
3. **Doctrine split stands:** one side armour / combined-arms heavy, the other infantry / ambush / artillery heavy; how each P5 country maps to a doctrine is TBC.
4. **Grey-box roster = full 6–8 types per faction** (12–16 types total): core three per side first (line squad, IFV/APC, MBT equivalents), then infantry variants (ATGM team, recon/sniper team), light vehicle / technical, mortar/artillery (indirect fire), recon drone.
5. **Win condition = ticket bleed tied to zone majority**; target match length 15–25 minutes.
6. **Squads are one entity with a member count** (firepower scales); **vehicles are mobility-killed or destroyed**.
7. **The AI plays by the same rules** as the player — same economy, same order API, full roster.
8. **One hand-built prototype map** (~128×128+, 2–3 height tiers, 5–7 capture zones, home staging per side = the only delivery point). **The in-engine map editor arrives right after the fun gate.**
9. **Rout = auto-retreat to the nearest reachable held zone; rallies only when that zone is safe/uncontested**; no reachable zone → unit disperses and is lost.
10. **No population cap** — income alone limits army size; 150/side is the stress-test target, not a rule.
11. **Everything is available from the start** — no tech trees, phases, battlegroups, or unlocks.
12. **Real-time only; firefights are lethal and quick** (WARNO-like).
13. **Art = 2D sprites baked from the 3D model library at `/Users/182946/Downloads/RTS_Game`** (220 GLB + 128 CC-BY Sketchfab models) via a 3D→2D pipeline; rough baked sprites early in the grey-box. **Owner confirms the library is licensed**; the CC-BY subset needs a credits file, and WARNO-named / Mixamo items need a second look (§11).
14. **Platforms: this Mac + Windows/Linux desktop**, mouse and keyboard.
15. **You write the code; the assistant handles architecture, plans, tests, and reviews.** Slow burn, no deadline.
16. **End goal: paid itch.io demo, then Steam launch.** Title is **ORBAT** (order of battle); the former "Dead Ground" codename is retired. Formal trademark/domain check before the store page.
17. **After the grey-box:** more maps via the editor, the other P5 countries, extra countries later, final art + audio, tutorial, store launch.

## 9. Open questions (follow-ups)

1. **Which two P5 countries are in the grey-box first?** US vs Russia (proposed), or another pair? Are the other three P5 purely post-grey-box?
2. **Doctrine map for the P5:** which country embodies which doctrine (e.g. US/UK/France = Western combined arms, Russia = artillery/infantry heavy, China = mass/rocket forces), or five distinct doctrines?
3. **Full roster per faction:** confirm 8 types per side (line squad, ATGM team, recon/sniper team, light vehicle, IFV, MBT, mortar/artillery, recon drone) or trim to 6–7; and what each faction's exact line-up is.
4. **Sprite bake target:** how many facings and which clips (proposed: 8 facings; idle, move, fire/attack, death)?
5. **Map editor scope (right after the fun gate):** minimal (paint terrain/tiers/ramps, zones, staging, save/load) or full-featured (props, cover painting, preview, multi-map management)?
6. **Indirect fire and drones:** artillery fires without LOS at reduced accuracy and accurately with a spotter; drones are untargetable vision-only. OK?
7. **China kit gap:** the library has no obvious Chinese models. Source Chinese kit later (China stays post-grey-box), swap China for a covered country, or hold China until models exist?

## 10. Title: ORBAT

**ORBAT** — short for *order of battle*, the roster of forces you call in — is the title. It replaces the retired codename *Dead Ground*, which could not be used commercially because an existing Steam game (app 778410, DIG Games, 2018) and several itch projects already use it.

A spot-check found **no Steam game called ORBAT** (an unrelated military-model e-shop uses `orbat.eu`). Before any store page: run a formal trademark search (UKIPO / USPTO / EUIPO) and check the key domains / store handles. Spare names if ORBAT ever fails a check: **Key Terrain** (looked open), while **Salient** (taken on Steam, app 5671660) and **Firebreak** (crowded by Remedy's *FBC: Firebreak*) are not good fallbacks.

## 11. Asset library notes — `/Users/182946/Downloads/RTS_Game`

Inspected at the start of scoping. About **3.3 GB, ~645 files**. Owner confirms the models are licensed.

| What | Count / detail |
|---|---|
| GLB models | **220** (top-level 113 files + `phase3/` 128 + a few packs) |
| FBX models | 50 |
| ZIP packs | 21 (HIMARS, Patriot, JLTV, HEMTT, fuel tanker, terrain, …) |
| Animation files | **344** Mixamo-named `.lua` tween files in `Anim/` (plus an unfinished set) |
| `phase3/` | **128 Sketchfab models, all CC-BY-4.0**, in `kits/` (36), `vehicles/` (40), `mapkits/` (52). `manifest.csv` records author, licence, URL, UID, sha256; `validate_phase3.py` → 128/128 valid GLB. |
| Kit coverage | Strong for **US / UK / Europe** (M1A2 Abrams, M3A3 Bradley, M1126 Stryker, M-ATV, CAESAR, PzH 2000, Challenger 3, Leopard 2A7/2A8 …) and **Russia** (T-90M, BMP-2, BTR-82, BRDM-2, Kornet, Ka-52, Mi-8 …), plus recon quadcopters, drones (Anafi, Lancet, Warmate), air-defence (Patriot, Centurion C-RAM, Stormer HVM), helis/air (Apache, F-35B, Ka-52), infantry characters, weapons, buildings, roads, trees, sandbags. |
| Gaps | **No obvious Chinese kit** (P5 member). Several aircraft/helicopters/air-defence models are outside the current no-air scope. |

**Licensing bookkeeping**
- `phase3/` is **CC-BY-4.0** → when used, credit the author and link the Sketchfab page. `manifest.csv` already has everything needed to generate a `CREDITS` file.
- Top-level includes **17 WARNO-named models** (e.g. `m1a2…`, `t-90s_mbt__russian_army_warno_mod.glb`, `m142_himars__us_army_warno_mod.glb`) and **Mixamo-named animations**. Owner confirms everything is licensed; still worth re-checking those specific sources for commercial terms before the paid release, and keeping the manifest/receipts on record.
- Consider a `docs/assets/` manifest copied into the repo (not the models) so the credits file can be generated later.
