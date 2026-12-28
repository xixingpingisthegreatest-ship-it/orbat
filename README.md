# Dead Ground (internal codename)

> **Codename only:** *Dead Ground* is already a Steam game (app 778410) and itch projects use the name, so it can't be the commercial title. Keep it as the internal codename until a cleared name replaces it; see the brief for candidates.

A modern-military isometric real-time strategy game in **Godot 4 (GDScript)**: command platoons, capture territory to fund reinforcements, and break the enemy with cover, suppression, morale, and combined arms.

**Status:** Scoping (brief draft v4) — grey-box prototype next.

- **Scoping brief (web):** https://xixingpingisthegreatest-ship-it.github.io/dead-ground/
- **Scoping brief (markdown):** [docs/scoping-brief.md](docs/scoping-brief.md)

## At a glance

| | |
|---|---|
| Setting | Modern military, real countries and kit — all five P5 powers (US, UK, France, Russia, China), extra countries later |
| Factions | Asymmetric doctrine split; grey-box fields two P5 countries |
| Roster | Full 6–8 unit types per side in the grey-box (12–16 types); 5–8 per country long-term |
| Scale | ~100–150 units per side target; no population cap — income is the only limit |
| Control | Formation / platoon orders, real-time only |
| Economy | Capture zones (channel capture) → income → call-ins from home staging only |
| Combat | Cover, suppression, morale, rout, indirect fire, recon drones — lethal and quick firefights |
| Battlespace | 2D isometric, ~128×128+ maps, height tiers and ramps |
| Art | 2D sprites baked from the 3D model library via a 3D→2D pipeline |
| Info | Fog of war, minimap, control groups |
| Opponent | Single-player skirmish AI (no multiplayer for now) |
| After the fun gate | In-engine map editor, then the rest of the roster, AI, and polish |
| End goal | Paid itch.io demo, then Steam launch |

## Repo layout

```
docs/
  index.html           GitHub Pages site (the scoping brief)
  scoping-brief.md     Source-of-truth scoping brief
```

The Godot project will live at the repository root once stage 0 begins.
