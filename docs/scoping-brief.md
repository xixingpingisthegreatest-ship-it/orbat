# Dead Ground — Scoping Brief

**Status:** Draft v3 (round-3 scoping answers folded in)
**Working title:** Dead Ground *(placeholder — run a trademark/domain/Steam check before public use)*
**Engine:** Godot 4.x, GDScript
**Mode for v1:** Single-player skirmish vs. AI
**Closest reference:** WARNO / Steel Division (Eugen Systems)
**Team model:** You write the code; the assistant handles architecture, plans, tests, and reviews.

---

## 1. One-line pitch

A WARNO / Steel Division-flavoured modern-military RTS on an isometric 2D battlefield, played at platoon scale: hold territory to fund call-ins from your home staging zone, and beat a contrasting real-world army with cover, suppression, morale, and combined arms.

## 2. Design pillars (locked)

| Pillar | Decision |
|---|---|
| **Setting** | Modern military, present day / near future. Two **real countries with real kit** and contrasting doctrines face off in the grey-box. No sci-fi. |
| **Factions** | **Doctrine split, not tech split.** One faction is armour / combined-arms heavy; the other leans on infantry, ambush, and artillery. |
| **Feel reference** | WARNO / Steel Division: realistic weapons, ranges, and line of sight matter; territory funds the army; firefights are **lethal and quick**; combined arms wins. |
| **Fantasy** | Field commander, not base manager. You never build a base; you win ground and call in forces. |
| **Economy** | Territory control. Capture zones generate income over time. **Capturing is a channel** that breaks if the unit moves or takes fire. |
| **Reinforcement** | Income is spent on **call-ins** delivered at your **home staging zone only** — the single delivery point. Reinforcements then march to the front. |
| **Call-in access** | **Everything is available from the start**, income-limited. No tech tree, no phases, no battlegroups/decks. |
| **Army ceiling** | **No population cap** — income alone limits army size. ~100–150 units per side is the stress-test target, not a rule. |
| **Control** | Formation / platoon orders. Box-select, order groups in formation; units handle engagement, cover, and retreat on their own. |
| **Time control** | **Real-time only** — no pause-and-issue orders, no game-speed toggles. |
| **Combat depth** | Cover, suppression, morale, and a manual capture channel. Position and cohesion matter more than raw DPS. |
| **Casualties** | Squads lose members and firepower as HP falls. Vehicles are mobility-killed (immobile, still firing) or destroyed outright. |
| **Rout** | A broken unit auto-retreats to the nearest held zone; it **rallies only when that zone is safe** (uncontested). With no reachable held zone it disperses and is lost. |
| **Roster ambition** | **6–8 types per side** eventually: infantry variants, light vehicles / technicals, IFV + MBT, mortars / artillery, recon drones (recon only). No helicopters, no air support, no anti-air. Grey-box: **3 asymmetric types per faction**. |
| **Scale** | ~100–150 units alive per side at peak (~300 total entities) as a performance target. |
| **Map** | **Large** isometric map (~128×128+ tiles), flat with 2–3 **height tiers** (plateaus, cliffs, ramps). Higher tiers get **more vision and longer, more accurate effective range**; cliffs block line of sight except along ramps. |
| **Look** | 2D isometric. **A rough art pass comes early** — simple sprites and tiles during the grey-box, not bare tokens; final art is pre-rendered / hand-made sprites. |
| **Info** | Fog of war. Scouting and vision matter. |
| **Multiplayer** | Out of scope for now. |
| **After the grey-box** | #1 priority is an **in-engine map editor**, then more maps & roster (content breadth). |
| **Platforms** | This Mac + Windows/Linux desktop. Mouse and keyboard. |
| **Pace** | Slow burn, no deadline. Each stage is a clean stopping point. |

### Resolved in round 3

- Faction identity: **doctrine split** (armour/combined-arms vs. infantry/ambush/artillery).
- Faction flavour: **real countries and kit** — countries TBC.
- Grey-box rosters: **asymmetric archetypes**, 3 types per faction.
- Air: **recon drones only**; no helicopters or air support.
- Delivery: **home staging only** (no neutral reinforcement zones).
- Capture: **channel** that breaks if the unit moves or takes fire.
- Rout: cut-off units **disperse**; rally **only when the zone is safe**.
- Victory: **ticket bleed from zone majority**.
- Call-in access: **everything from the start**, income-limited.
- Army ceiling: **no population cap**.
- Map: **large (~128×128+)**.
- Look: **rough art pass early**.
- Lethality: **WARNO-like — lethal and quick**.
- Platforms: **Mac + Windows/Linux desktop**.
- Working model: **you code, assistant assists**.
- Pace: **slow burn, no deadline**.
- Map pipeline: **in-engine map editor** after the grey-box.

## 3. Core match loop

1. **Open** — each side starts at its home staging zone with a small force — enough to scout and take one zone, not enough to hold everything.
2. **Expand** — move formations onto neutral capture zones (village, crossroads, fuel depot, hill, bridge). A unit must stay in the zone and out of fire to fill the capture bar (**channel**); moving or taking fire breaks it. Uncontested ownership flips the zone.
3. **Earn** — each held capture zone generates requisition per second (plus a small base trickle so a losing side is never fully locked out).
4. **Spend** — call in any unit on the roster from minute one; income is the only limit. Reinforcements arrive at **home staging** and march to the front.
5. **Fight** — formations take cover automatically, suppress and get suppressed, and lose members and morale under fire, flanking, and encirclement. Pinned units can't advance; broken units auto-rout to the nearest held zone, rally only once it is safe, and disperse if cut off.
6. **Win** — ticket bleed tied to zone control: holding more zones than the enemy drains their tickets faster; first side to zero loses. Target match length 15–25 minutes.

## 4. Grey-box prototype: definition of done

**Success test:** you can play a full match and want a rematch, and you can see clearly what to tune or cut next. It does **not** require every system to be finished or polished.

### In scope
1. **Map (one)** — large isometric grid, ~128×128+ tiles, flat with 2–3 height tiers connected by ramps. Tile types: open ground, road (speed bonus), forest (slow + cover), buildings (cover, blocked), water/cliff (blocked edge). 5–7 capture zones (3–5 neutral), plus a **home staging zone per side** — the only reinforcement point.
2. **Units (rough art, asymmetric rosters)** — **two real-world factions with real kit, three asymmetric types each = six unit types**; concrete countries and line-up TBC (see §9). Working proposal for the doctrine split:
   - **Combined-arms / armour faction:** mechanised rifle squad, IFV, MBT.
   - **Infantry / ambush / artillery faction:** light infantry squad (ATGM ambush), light vehicle / technical, mortar or towed artillery *(or an older MBT in place of one)*.
   - Squads are one simulated entity with a member count (strength): loses members and firepower as HP falls. Vehicles are mobility-killed or destroyed. Each type is data-driven so new types are data, not code.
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
   - Morale: drops from casualties, suppression, flanking, and being outnumbered → at threshold the unit **routs**: auto-retreat to the nearest reachable held zone, uncontrollable until it rallies **only when that zone is safe (uncontested)**. If no held zone is reachable, it disperses/is lost.
   - Casualties: squads lose members and firepower as strength falls; vehicles roll for **mobility kill** (immobile but still firing) vs. **destroyed**.
   - Height: higher tiers get more vision, longer effective weapon range, and an accuracy bonus against lower targets; cliffs block LOS except along ramps.
6. **Economy, capture & call-ins**
   - Capture zones: ownership, capture progress, income tick.
   - **Capture channel:** a unit in a zone channels capture; moving or taking fire breaks the channel (interrupted progress decays — proposed). Any unit can channel (proposed).
   - **Call-ins deliver only to home staging**; called units arrive in formation and march to the front.
   - Call-in panel: all unit types available from the start, with cost and delivery time. No pop cap, no tech tree, no phases, no battlegroups.
   - Income tuned so equilibrium army size sits around the 100–150/side performance target.
7. **Fog of war**
   - Grid visibility per team: unexplored / explored-not-visible / visible.
   - Per-unit vision ranges; higher tiers see farther; forest blocks or shortens vision.
   - Enemies outside vision are hidden and not targetable; last-known-position ghost markers are a stretch goal.
8. **AI opponent (skirmish)**
   - Utility scoring over zones every few seconds: which zones to capture, which to defend, where to mass for an attack.
   - Spends income by priority list (reinforce under-strength platoons, grab undefended zones, build an attack group, push).
   - Uses the same order API and rules as the player (no economic cheating).
9. **HUD**
   - Top bar: income, requisition, tickets (no population — there is no cap).
   - Zone-control strip showing who holds what.
   - Call-in panel with unit types, costs, and delivery timers.
   - Minimap with zones and unit dots; click to jump camera.
   - Selection info + health, morale, suppression, and squad strength state bars.
   - Win/lose overlay with restart.
10. **Win/lose** — ticket bleed from zone majority; restart without relaunching.
11. **Rough art pass** — replace bare tokens with simple sprites and tiles early (units, terrain, zones) so readability and feel can be judged.

### Explicitly out of scope for grey-box
Base building, tech trees / upgrades / battlegroups, campaign / story, multiplayer, save / load, audio polish, final art / animation, extra maps, helicopters / air support, anti-air, recon drones (in vision, not grey-box), fortifications / engineers, logistics / supply, population cap, in-engine map editor (first post-grey-box item), difficulty settings, tutorial, persistence.

## 5. Technical architecture notes (Godot 4, GDScript)

- **Rendering:** Fixed isometric camera (orthographic 2D, no rotation). Terrain as `TileMapLayer`s (or a custom-drawn layer) per height tier; units as lightweight `Node2D`s or one custom `CanvasItem` drawing tokens/sprites in batched passes — no physics bodies per unit. Y-sort units and tile layers; keep collision/selection in data.
- **Authoritative data grid:** plain arrays for blocked, terrain cost, cover level, height level, zone id, capture channel state, and visibility. Visual tilemaps mirror this grid; gameplay never queries tilemap internals.
- **Map format:** a single serializable map format (terrain layers, height tiers, ramps, zones, staging points, props) that the game loads at runtime and that the future **in-engine map editor** writes. Design it for the editor from day 1.
- **Simulation tick:** decouple from render. Run unit AI / orders / combat / economy at a fixed rate (e.g. 20 Hz); interpolate positions for render. Makes tests headless and keeps behaviour stable under load.
- **Pathfinding:** grid Dijkstra **flow field** per group order (goal = destination tile + formation slots), 8-directional with corner rules, ramp edges as level transitions. Local steering: separation + simple avoidance; no physics engine. On a 128×128 grid a flow field is ~16k cells — fine at group-order frequency.
- **Unit definitions:** Godot `Resource` files (faction, stats, weapon blocks, armor type, speed, vision, squad strength, call-in cost, visuals) so new unit types are data, not code. Faction rosters are asymmetric lists of resources.
- **State machine per unit:** Idle, Moving, AttackMove, AttackTarget, Capturing, Pinned, Routing, Rallying, Dead (with sub-behaviours for cover-seeking and target selection). Tracks squad strength (member count) and vehicle mobility state.
- **Capture channel:** per-zone channel state owned by the capturing unit; breaks on movement or damage → progress decays; zone ownership flips when the bar completes.
- **AI:** utility scores per zone (value × threat × distance × need); re-evaluate every 2–5 s; produces the same move/attack/call-in commands as the player. AI-vs-AI headless runs are the main balancing and regression harness; must handle two asymmetric rosters.
- **Fog of war:** per-team visibility grid updated by dirty cells from vision sources; rendered as a separate overlay layer/shader, never by hiding nodes one by one.
- **Performance budget:** target ~300 entities at 20 Hz logic, stress-tested to 150+/side. With no pop cap, watch entity growth; profile early on the large map.

## 6. Suggested build order (each stage playable)

| Stage | Deliverable | Proves |
|---|---|---|
| **0. Skeleton** | Large grid map (~128×128+, 2–3 tiers), tile layers, camera pan/zoom, map format + loader, debug overlay | Tile/grid foundation, iso rendering, map format for the future editor |
| **1. Movement** | Placeholder units, box-select, formation move, flow-field pathing, control groups, bridge stress test | The core order loop; pathing on tiers/ramps at scale |
| **2. Economy** | Capture zones + channel capture, income, home-staging call-ins, call-in panel (all units from start), ticket bleed, win/lose | The macro/territory loop; no pop cap |
| **3. Combat** | Range/auto-target, cover, suppression, morale/rout (safe-zone rally, cut-off dispersal), squad member loss, vehicle mobility kills, lethal quick TTK; two asymmetric factions × 3 types with rough-art sprites | The combat depth; tune by headless sims |
| **4. Information** | Fog of war, minimap, alerts | The scouting/contest layer |
| **5. Opponent** | Skirmish AI (both rosters), AI-vs-AI headless harness, 150/side stress run on the large map, perf pass | Actually playable game vs. AI |
| **6. Polish** | HUD completeness, feedback, rough art pass across units/tiles/UI, restart, bug pass, definition-of-done review | Grey-box "done" |

**Fun gate (end of stage 3, before stage 4):** run a full match loop against a crude scripted opponent and ask the success questions — *do I want a rematch? can I see what to tune or cut next?* If not, iterate on movement/economy/combat before spending time on fog of war, full AI, or polish. This is the earliest honest signal on whether the core is worth continuing.

**After the grey-box:** (1) in-engine map editor; (2) more maps and roster; (3) real 2D art pipeline and audio.

## 7. Key risks & mitigations

- **Grey-box is overloaded** (formations + cover/suppression/morale + capture channel + fog + skirmish AI + two asymmetric factions all at once). → Staged plan; combat depth starts damage-only and switches on in stage 3; AI starts as scripted zone pushes before utility scoring; the fun gate caps how far the build runs before a check.
- **Two asymmetric factions multiply the work.** → Six different unit types with different playstyles; keep both to three types until the fun gate; data-driven resources; balance with headless AI-vs-AI sims.
- **Long marches from home staging on a large map.** → Home-only delivery + ~128×128+ tiles means reinforcements can walk a long way; mitigate with road networks, generous vehicle speeds, staging zones placed toward the action, and tuning; revisit if the fun gate says it drags.
- **No population cap.** → Army size floats with the economy and can blow past the 150/side perf budget or turn into a swarm; tune income equilibrium, stress test up to 150–200/side, and watch entity counts in AI-vs-AI runs.
- **Capture channel standoffs.** → Units under fire can't capture, which can stall pushes; suppression, artillery, and flanking are the intended breakers; decay (not reset) on interruption; watch during tuning.
- **Crowding / pathing on ramps and chokepoints** at 128×128 scale. → Flow fields + formation spacing + separation steering; dedicated bridge/ramp stress map early.
- **Height tiers vs. 2D sprites.** → Simple rule: higher tiers see farther and shoot farther/more accurately; cliffs block line of sight except along ramps. Tier boundaries visually explicit.
- **2D art cost & the early rough art pass.** → Rough art is in the grey-box to test readability; build the 3D→sprite-sheet pipeline before real content production; reuse silhouettes and animation sets.
- **Real-time only + lethal, quick firefights.** → Punishing; clear feedback (state icons, hit/death feedback, audio cues later) and formation orders/auto-rout must carry the cognitive load.
- **Real-world countries and kit.** → Use real country and equipment names, but avoid manufacturer logos/trade dress, don't imply endorsement, and keep a trademark check on the title.
- **GDScript performance at scale + large map.** → Entity data in arrays/objects, single draw pass, fixed 20 Hz tick, headless AI-vs-AI benchmarking from stage 1.
- **Scope creep.** → This document is the contract; anything not in §4 goes to a "post-prototype" list.

## 8. Assumptions made during scoping (confirm or correct)

1. **Capture-point income is in the grey-box**; a small base income trickle keeps a losing side from being locked out.
2. **Two real-world countries and their real kit** (which ones TBC), doctrine split: one armour/combined-arms heavy, one infantry/ambush/artillery heavy.
3. **Grey-box rosters are asymmetric:** three types per faction, six total. Working proposal: combined-arms side = mechanised rifle squad, IFV, MBT; infantry side = light infantry squad (ATGM ambush), light vehicle/technical, mortar or towed artillery (or an older MBT instead of one).
4. **Win condition = ticket bleed tied to zone majority**; target match length 15–25 minutes.
5. **Squads are one entity with a member count** (firepower scales); **vehicles are mobility-killed or destroyed**.
6. **The AI plays by the same rules** as the player (same economy, same order API, both rosters).
7. **One prototype map:** ~128×128+ tiles, 2–3 height tiers, 5–7 capture zones (3–5 neutral), a home staging zone per side — the only call-in delivery point.
8. **Capture is a channel:** any unit can channel (proposed); moving or taking fire breaks it; interrupted progress decays rather than resets (proposed).
9. **Rout = auto-retreat to the nearest reachable held zone; rallies only when that zone is safe/uncontested**; no reachable zone → unit disperses and is lost.
10. **No population cap** — income alone limits army size; 150/side is the stress-test target, not a rule.
11. **Everything is available from the start** — no tech trees, phases, battlegroups, or unlocks.
12. **Real-time only; firefights are lethal and quick** (WARNO-like).
13. **Rough art pass is part of the grey-box** — basic sprites and tiles early, final art later.
14. **Platforms: Mac + Windows/Linux desktop**, mouse and keyboard.
15. **You write the code; the assistant handles architecture, plans, tests, and reviews.**
16. **Slow burn, no deadline.**
17. **After the grey-box: in-engine map editor first**, then more maps and roster.

## 9. Open questions (follow-ups)

1. **Which two countries (and what era)?** e.g. US vs Russia (2020s), NATO vs Russia, US vs China, Ukraine vs Russia, something else. This fixes the real kit, names, and roster options.
2. **Concrete grey-box line-ups:** confirm the three types per faction under the doctrine split (see §8.3 proposal).
3. **Map editor timing:** build the in-engine map editor inside the grey-box (e.g. alongside stage 4–5) or straight after the fun gate?
4. **Rough art source:** should the early rough sprites be procedural/vector placeholders generated by the assistant, AI-generated iso sprites, or your own art?
5. **Capture channel details:** can any unit capture or infantry only? On interruption does progress decay or reset? Does a capturing unit still shoot at enemies in range?
6. **End goal:** hobby project, free itch.io demo, or commercial Steam release? Affects art/audio budget and how careful the naming and real-kit usage need to be.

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
