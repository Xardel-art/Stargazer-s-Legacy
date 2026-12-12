# Stargazer's Legacy

*Stargazer's Legacy* is a *Hero's Adventure: Road to Passion*-inspired **2:1 isometric** ATB-grid tactical RPG set on **Tiamara** in year **1017 SC** (Academy Year 1, Eastern Continent). The player creates a mortal (Human, Dwarf, or Elf) at **Stargazer Academy**, walks the **5-node Central River Valley**, learns Earth's combat, enters the **Verdant Mana Cluster**, defeats the **Lv 9 Alpha Beast**, and breaks the **Lv 9 Hard Wall** at the Active Verdant Monolith.

**Aesthetic:** 70% classic medieval fantasy / 30% advanced smithing and steampunk *craft* (Fire 70/30 v3.6). The 30% is material culture — brass, rivets, boilers, cyan mana-glass — not a second setting and not a Steam resource.

Locked pillars, in one line each:

- **Fire:** native `384×216`, integer nearest-neighbour scale, `32×16` 2:1 iso tiles, `32×32` sprites.
- **Earth:** five attributes, Effective Mana Level, Three Powers RPS, Mana Strain 0–100 (no MP pool).
- **Air:** parchment overworld plus handmade isometric zones; Phase 1 is the valley and the Verdant 2-map Cluster.

## Documents

| Path | What it is |
|---|---|
| [docs/PROJECT_BIBLE.md](docs/PROJECT_BIBLE.md) | Compiled Phase 1 Project Bible. Canonical for implementation. |
| [.cursorrules](.cursorrules) | Cursor rules starter, copied from Bible §7. |
| [docs/specs/earth_team_gameplay_spec.md](docs/specs/earth_team_gameplay_spec.md) | Earth combat, formulas, and Phase 1 vs Phase 2+ scope. |
| [docs/specs/air_team_level_design_spec.md](docs/specs/air_team_level_design_spec.md) | Canonical Air world and level-design spec (v2). |
| [docs/lore/tiamara_power_system.md](docs/lore/tiamara_power_system.md) | Power-system lore. |
| [docs/lore/tiamara_timeline_factions.md](docs/lore/tiamara_timeline_factions.md) | Timeline and factions, Sections 1–2 only. Present year 1017 SC. |
| [docs/lore/tiamara_mana_clusters.md](docs/lore/tiamara_mana_clusters.md) | Mana Cluster lore profile. |
| [docs/art/medieval_steampunk_70_30_village_v3.jpg](docs/art/medieval_steampunk_70_30_village_v3.jpg) | Locked village mockup (`1536×864`, exact `4×`). Exploration authority. |
| [docs/art/medieval_steampunk_70_30_night_v3.jpg](docs/art/medieval_steampunk_70_30_night_v3.jpg) | Locked night mockup (`1280×720`). Presentation export only. |

Directories: [docs/specs/](docs/specs/), [docs/lore/](docs/lore/), [docs/art/](docs/art/).

## Phase 1 MVP milestones

Dependency order is M1 → M4. A later milestone does not start its integration work until the earlier milestone's handoff interfaces exist.

1. **M1 — Foundation / Scaffolding.** Repo tree, schemas, `balance.json` (including the §2.5 cluster table), `.cursorrules`, and this Bible. A `384×216` integer-scaled iso dummy room and walker boot. Reduced HUD reads **HP / STRAIN / STREAM / gold / clock**. `tools/validate_data.py` passes on fixture JSON. Formula tests prove `K=6` → `+6 EML = 2.0×` and RPS applied once.
2. **M2 — Hubs, Overworld, Clock, Stealth.** Academy (`32×32` × 2) and Crossroads `24×24` are walkable, with collision, Y-sort, day/night clock, reduced exploration HUD, and rest/shop/shrine hooks. The 5-node overworld advances hours. Stealth states: Unaware → Suspicious (`?`) → Alert.
3. **M3 — Combat, Strain, Clusters, Full HUD.** ATB grid combat on Whispering Ford and Ley-Ruins. Full combat HUD bindings. Strain → Overload → Rot and Void State. Verdant `5A` / `5B` with the Density/Resistance chip; the Alpha and Monolith hook are playable.
4. **M4 — Integration, Balance & Playable Build Lock.** Full valley loop, Lv 9 Breakthrough, save/load, pause, win/lose/extract, contract tests, balance pass against `K=6` / `RPS_SHIFT=6` / the §2.5 Strain table, and a one-command playable export.

**M4 exit:** a new character is created, walks the Academy and Crossroads in the 70/30 v3.6 language, travels the 5-node valley, fights all three Earth archetypes, uses Three Powers plus Strain and the Density/Resistance chip, breaks the Lv 9 Hard Wall at the Verdant Monolith, saves, loads, and quits. Earth's v0.1 envelope (through Lv 19 / Stream 79%) exists behind that content.

## Run it

Runtime is **Godot 4.4+ / GDScript**. The window letterboxes a `384×216` framebuffer at an integer nearest-neighbour scale from `2×` to `6×` (a `1280×720` window uses `3×`).

```bash
python3 tools/validate_data.py
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
godot --path .
```

The boot scene is the Academy courtyard. Walk with WASD, the arrow keys, the gamepad d-pad, or click a tile. Roads follow the screen axes, so one key stays on a road. `E` talks, rests, buys, or resets the Training Yard dummy. Beside the dummy, `1` strikes, `Q` or `2` cycles Strength / Defence / Speed, and `3` toggles Weapon Art stance. Powers do not change walk speed. `1`–`5` are the hotbar; each slot shows its key and a short label, and the cursor (or the key you just pressed) opens a tooltip. `Esc` or Start opens the pause menu (Resume, Settings, Exit) in every hub and on the overworld. `Esc` or B goes back one level, and from the pause root it resumes. Settings writes `user://settings.cfg`: Audio buses, integer scale `2×`–`6×` plus fullscreen and vsync, walk pace / tooltip toggle / HUD scale, and rebindable keys. The Cluster chip stays hidden in `D0` hubs and on the valley roads.

A gate opens the next hub or the 5-node parchment. The token walks only along a drawn road. Fast travel is off, and each road spends the hours in `data/overworld/graph.json`. Patrolling guards use a 90 degree cone. Brush the rear radius to see `?`. Standing in the cone raises Alert and a stub encounter banner.
