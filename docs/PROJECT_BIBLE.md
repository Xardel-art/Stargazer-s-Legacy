# Tiamara / Stargazer's Legacy — Cursor Project Bible (Phase 1)

**Document:** `/workspace/tiamara_cursor_project_bible.md`  
**Owner:** Dev Cancer (Water Team)  
**Status:** Canonical, Cursor-ready. Supersedes the four Water working drafts for all implementation decisions.  
**Date:** 30 November 2026 (Europe/Zurich)  
**Present-day hook:** Year **1017 SC**, Academy Year 1, Eastern Continent of Tiamara.

This Bible is the merge of:

| Draft | Path | What was lifted |
|---|---|---|
| Dev Cancer backbone | `/workspace/water_cancer_backbone.md` | Pillars, mockup observations, viewport math, MVP loop, Rot tiers |
| Dev Pisces cohesion & prompts | `/workspace/water_pisces_cohesion_prompts.md` | Stealth contract, move/range defaults, JSON/HUD ViewModel thinking, `.cursorrules` + M1–M4 prompts (rewritten to the locks below) |
| Dev Scorpio seam audit | `/workspace/water_scorpio_seam_audit.md` | HUD slot mapping, 12-bot M1–M4 split, Stream-shrine catch, open calls for Xardel |
| Dev Scorpio tech plan | `/workspace/water_scorpio_tech_plan.md` | Godot-shaped repo tree, JSON-Schema contracts, SignalBus, validation/boot, overworld-graph / art-manifest / save schemas |

Working drafts remain historical. If a draft disagrees with this file, **this file wins**.

---

## 1. Header & Executive Summary

### 1.1 Project overview

*Stargazer's Legacy* is a *Hero's Adventure: Road to Passion*-inspired **2:1 isometric** ATB-grid RPG. The player creates a mortal (Human / Dwarf / Elf) at **Stargazer Academy**, walks a **5-node Central River Valley** overworld, learns Earth's combat (RPS martialists, mage windup, beast EML), enters a **2-map Verdant Mana Cluster** (`5A` `D1` → `5B` `D2`), defeats the **Lv 9 Alpha Beast**, and breaks the **Lv 9 Hard Wall** at the Active Verdant Monolith.

**Aesthetic thesis:** 70% classic medieval fantasy / 30% advanced smithing and steampunk *craft* (Fire 70/30 v3.6). The 30% is material culture — brass, rivets, boilers, cyan mana-glass — not a second setting and **not a Steam resource**.

### 1.2 Locked 3-team pillars (one line each)

- **Fire (70/30 v3.6):** Native render `384×216`, integer nearest-neighbour scale only, `32×16` 2:1 iso tiles, `32×32` sprite cells (`~24 px` tall, lean, `1 px` `#1D1715` outlines, 2-tone flat shading), riveted brass/slate chamfered HUD. Locked mockups: `/workspace/medieval_steampunk_70_30_village_v3.jpg` (exact `4×`, exploration authority) and `/workspace/medieval_steampunk_70_30_night_v3.jpg` (`1280×720` = `10/3`, **presentation export only**).
- **Earth (combat & progression):** 5 attributes `STR/CON/DEX/INT/LUK`, EML + Relative Delta (`K=6`), Ratio Defence, Three Powers RPS `Strength > Defence > Speed > Strength` (`RPS_SHIFT=±6` once per exchange), **no MP pool** — resource is **Mana Strain 0–100** (Overload 70, **Mana Rot** at 100), Void State, Hard Walls at Lv `9/19/29` and Stream `*9%`, Aura milestones, Weapon Art Stances, Mage Circles. Phase 1 systems envelope: Mana Lv `1–19`, Stream `1–79%`, Powers through Advanced `+9`, Stances `0th–3rd`, Circles `1–3`.
- **Air (world & Clusters):** Playable parchment overworld + discrete handmade isometric zones. Phase 1 geography is the **5-node Central River Valley** plus the Verdant **2-map** Cluster prototype (Air **§7.5 wins** over the superseded §5 `32×32` single map). Full-game 3-ring Cluster schema is kept; 5B is a combined inner+heart map.

### 1.3 Canonical source file list

| File | Role | Note |
|---|---|---|
| `/workspace/earth_team_gameplay_spec.md` | Earth combat, formulas, Phase 1 vs 2+ scope | Unique |
| `/workspace/air_team_level_design_spec.md` | **Canonical Air spec** (world + level design, v2) | **Byte-identical** to `air_team_world_spec.md` (22,097 bytes, 162 lines, MD5 `025f0c9e5df39486567ffe502faa2271`). **This filename is canonical.** Keep `air_team_world_spec.md` only as a historical alias; do not edit the two apart. Copy into the game repo as `docs/specs/air_team_level_design_spec.md` only. |
| `/workspace/air_team_world_spec.md` | Duplicate alias | Do not treat as a second revision |
| `/workspace/tiamara_power_system.md` | Canonical power-system lore | Unique |
| `/workspace/tiamara_mana_clusters.md` | Cluster lore profile | Unique |
| `/workspace/tiamara_timeline_factions.md` | Timeline & factions **Sections 1–2 only** | Section 3+ of the source PDF is excluded. Present = 1017 SC. Canonical spelling edict: **`Lemegeton`**. |
| Fire 70/30 v3.6 mockups (paths above) | Locked art | No standalone Fire markdown exists; canvas/tile/sprite constants in this Bible are the written Fire lock. Earlier mockups under `/workspace/medieval_*` without `_70_30_` are historical only. |
| `/workspace/uploads/tiamara_world_map.jpg` | Eastern Continent parchment reference | Cited by Air; not a tileset |

**Spelling & lore edicts (always):** `Lemegeton` only (zero variants). `Héphaïstos`, `Defence` (the Power; not “Defense”), `Alphere Ouranos`, `Dáinsleif`, `Odi'Wrax`, `Vyrn'Thalax`, `Tiamara` (world) vs `Tiamat` (being). **Lightness Technique is disabled.** Timeline is pre-Section 3, Year 1017 SC. No `MP` pool, no `Steam` stat.

### 1.4 Runtime stance (engine not yet locked by Xardel)

**The data contract is engine-agnostic.** All balance, maps, units, Clusters, strings, and saves live in versioned JSON validated against JSON Schema 2020-12. If the engine later changes, **`data/` and `schemas/` survive**; only `src/` and `scenes/` are rewritten.

**Phase 1 uses exactly one runtime, no hybrids.** Recommended default, pending Xardel's call (§9):

| Option | Role |
|---|---|
| **Godot 4.4+ / GDScript 2.0** (recommended) | Native isometric `TileMap`, Y-sort, SubViewport integer scale, 2D lights, text-first `.tscn`/`.gd`/`.json` for 12 Cursor bots, headless formula tests. This is the stack the repo tree in §5 is drawn against. |
| **TypeScript + a 2D web runtime** (Phaser 3 or equivalent) | Acceptable if Xardel mandates a browser build. Same `data/` and schemas; `src/` uses TS modules instead of GDScript autoloads. |

Do not silently lock Unity, Unreal, or RPG Maker. Do not run two engines in Phase 1.

---

## 2. Cross-Team Cohesion & Conflict Resolution Matrix

Every seam caught by Cancer, Scorpio, and/or Pisces is resolved **once** here. This is the only legal reading.

### 2.1 HUD replacement (Fire v3.6 night mockup → Earth + Air)

The locked night mockup still draws a lore-illegal **HP / MP / Steam** stack plus gold `124`, three portraits, a gear clock + `NIGHT` + cyan vial, and a 5-slot sword / flame / cog / shield / flask hotbar. Village mockup has no HUD (beauty / exploration frame).

**LOCKED combat HUD** — same riveted brass/slate chamfered chrome, authored at `384×216`:

| Mockup slot | Locked binding |
|---|---|
| Top-left row 1, heart + pip/continuous bar | **`HP`** — keep. Driven by `hp / maxHp` (`MaxHP = 50 + 10*CON + 8*ManaLevel`). Numeric current/max on hover or pause, not as permanent clutter. |
| Top-left row 2, was `MP` (cyan crystal, pip bar) | **`STRAIN` 0–100, fills UP as danger.** Icon: cracked circuit / clotted vein (Fire redraws in the same budget). `0–69` copper-amber (dark when empty/safe); `70–99` amber pulse = **Circuit Overload** (HP chip, `−10%` Stream); `100` black-purple = **Mana Rot**. This is the single most important HUD swap: Earth has **no MP pool**. |
| Top-left row 3, was `Steam` (cloud, continuous bar) | **`STREAM` / `AURA` 0–100%.** Continuous bar (the widget already was continuous). Icon: aura swirl, **not** a steam cloud. Subtitle: `No Aura` (1–49) / `Gas` (50–59) / `Liquid` (60–69) / `Aura Sword` (70–79). Phase 1 visually caps at 79% (80–100 drawn locked). Mages hide this bar and show **Circle rank** (`C1`–`C3`) in the same slot. Brass fittings and a *visual* steam hiss at high Strain may stay as 30% chrome, never as a resource. |
| Coin + integer | **`Gold`** — the only Phase 1 currency. Bind to `save.gold`. |
| 3 brass portraits | **Chrome stays.** Phase 1 plays as **one controllable PC**. Frames 2–3 are greyed reserved companion slots (see §9). Under an occupied frame: thin HP tick, Strain pip, Active Power gem (`STR` red / `DEF` gold / `SPD` green), ATB fill. |
| Gear clock + `NIGHT` + cyan vial | **Keep the clock** (`DAWN` / `DAY` / `DUSK` / `NIGHT`), bound to Air's time system. **The vial stays a quick-item / tonic badge** (mirrors hotbar slot 5). It is **not** the Cluster badge. |
| 5-slot hotbar | (1) **Attack / Method** (sword) · (2) **Three Powers cycle / wheel** (flame slot; Fire should supply STR/DEF/SPD icon variants) · (3) **Weapon Art Stance toggle** (cog — diegetic) · (4) **Guard / Ward** (shield — Defence technique or Mage Ward) · (5) **Consumable** (flask). Mage loadouts swap slot 2 toward Circle-spell select; slot 4 is already Ward. Long-press is not required. |
| Green 2×2 / red threat grid + `?` | Keep Fire decals. **Footprint stays 1 tile for humanoids** (the 2×2 is a selection decal). Active Power tint/icon on the occupied tile; windup telegraph on the acting enemy. **`?` = stealth state Suspicious** (heard, not seen). First-time beast species use a “???” *nameplate*, not a second meaning for the world `?`. |
| Missing from art | Add in the same chrome, no new art language: ATB ticks, targeted-enemy plate (name, archetype, HP, Power, telegraph), Overload / Rot / Void / Shattered Circuits banners, and the **Cluster chip**. **No isometric minimap** — the parchment overworld *is* the map. |

**Cluster Density / Resistance chip** (Air) is **contextual, not a fourth permanent bar and not the vial:**

- Park it under the left vitals stack or beside the clock.
- Shows `D#` vs `R#` and a state pip: **Safe** / **Pressured** / **Harsh** / **Lethal**.
- Phase 1 playable values are `D0`–`D2`. `D3` appears only as the sealed-fissure tell. `D4` is Phase 2+.
- **Hidden (or a dim `D0`) in safe hubs and on ordinary roads.**

**Exploration / hub HUD** is reduced: compact HP + Strain + Stream, gold, clock, Cluster chip only when not `D0`. No combat hotbar, no red/green grids. The locked village frame remains a valid “HUD-down” beauty state, not the only in-game hub view.

**Explicitly deleted from systems (art dressing may remain):** any `MP` / “Mana Points” pool; any `Steam` resource, Steam gauge, or Steam-powered ability. Boilers, pipes, floor vents, flywheels, and chimney smoke are **30% visual only**. Cyan lanterns and boiler sight-glasses are **mana-lamps / mana-forges**, not Edison bulbs. Engineered launchers in the night mockup are **crossbows / mana-projectors**, not a firearm system.

A HUD ViewModel unit test **must fail** if any drawn string is `MP`, `Mana Points`, or `Steam`.

### 2.2 Viewport, tiles, camera, arenas

| Topic | Lock |
|---|---|
| Virtual canvas | Always **`384×216`** (16:9). |
| Scale | Integer nearest-neighbour only: `2×` (`768×432`), `3×` (`1152×648`), `4×` (`1536×864`, matches the village mockup), `5×` (`1920×1080`), `6×` (`2304×1296`). A `1280×720` window **letterboxes 3× (1152×648)**. Never run the night mockup's `10/3` scale in-engine. |
| Tiles | **`32×16` px, true 2:1 iso diamonds.** One ground cell = one combat tile. Projection: `sx = ox + (mx-my)*16`, `sy = oy + (mx+my)*8 - elevation*16`. Y-sort on `(mx+my)`, then elevation. |
| Visible window | `384/32 = 12` tile-widths; `216/16 = 13.5` tile-heights. Largest fully visible square without HUD ≈ **`12×12`**. With HUD overlay, a practical focus window is **~12×9–11**. |
| Sprites | **`32×32` cells**, body **`~24 px`** tall, `1 px` `#1D1715` outline, 2-tone, zero micro-detail, lean angular. Optional `32×48` draw box for cloaks/weapons; **collision, occupancy, and stealth body remain 1 tile**. Wolves may be `2×1`; large constructs `2×2`. |
| Exploration maps | Full-game **`24×24`–`40×40`** (`40×40` = city-hub cap; `36×36` = typical Cluster Ring 2 max). Maps larger than one screen **pan**, camera follow clamped to the iso bounding box. |
| Arenas | **`16×16`–`24×24`**. A `16×16` arena is already larger than one screen (`512×256` vs `384×216`). **Do not shrink tiles. Do not zoom the virtual canvas out.** Combat uses a **soft-follow on the active ATB unit** (manual peek/pan, edge clamp, off-screen threat ping). Prefer **`16×16`** arenas in Phase 1; Training Yard may use a **`12×12` full-visible** tutorial grid. Whispering Ford and the Monolith plinth fight **in-place** on a cropped subset of the exploration map. |
| Air §5 vs §7.5 Verdant | **§7.5 wins.** MVP Verdant is `5A 24×24 D1` + `5B 28×28 D2` on the 3-ring schema (`rings: [outer, heart]`, inner omitted / collapsed into 5B). Do **not** also ship a `32×32` third Verdant map. |
| Other Phase 1 sizes | Academy Courtyard + Yard: **two `32×32` hubs** (authorable down to `28×28` if paint time is tight; default is 32). Crossroads `24×24`. Ford `20×20`. Ley-Ruins `28×28`. |
| Elevation in Phase 1 | `0–1` steps (river bank, bridge deck, tower stair, Monolith plinth). |

**N×N map bounding box** (width `= 32N`, height `= 16N`): `24×24` ≈ 2.00×1.78 screens; `28×28` ≈ 2.33×2.07; `32×32` ≈ 2.67×2.37; `40×40` ≈ 3.33×2.96 — confirming Air's “~2–3 screens.”

### 2.3 Combat math, Mage ranks, movement, stealth

| Seam | Lock |
|---|---|
| Lore “power doubles every 3 levels” vs Earth EML | **Earth formulas win in code.** Never implement raw `2^(ManaLevel/3)`. Flavor is preserved by `+6 EML = 2.0×` at `K=6`. Mortal `DeltaMult` clamp `0.25–4.0`. |
| `Mage_Level` vs `Spell_EML` | **Both stand.** `Mage_Level = ManaLevel + Circle` is a **display rank**. `Spell_EML = ManaLevel + (SpellCircle * 3)` is **combat EML**. Never pipe `mage_level` into `DeltaMult`. Example: a Lv 9 C3 mage is Mage Level **12**, Spell_EML **18**, unwarded Def_EML **0**. |
| RPS | `Strength > Defence > Speed > Strength`. `RPS_Shift = +6 / −6 / 0`, **once** per exchange. `0` vs Magical Beasts and vs Weapon Arts (default). Riders: `STR>DEF` Guard Break; `DEF>SPD` Virtual Weight Counter; `SPD>STR` Interrupt / Sidestep. Offensive Defence adds virtual weight (poise / stagger / 1-tile knockback). Spelling: **`Defence`**. |
| Movement | **Two locomotors, never mixed.** Exploration / hubs: real-time walk, **3 tiles/s**, no Powers as an overworld speed buff, **no Lightness**. Combat: **base 3 tiles/turn**; Speed Power adds **+1 Novice / +2 Adept / +3 Advanced**; Weapon Arts **never** change move range. 8-neighbour iso facing. |
| Ranges (defaults; Earth may retune `balance.json`) | Melee / un-aura'd Powers: **1 tile**. Aura Sword: **3 tiles default** (band 2–4). Circle 1 bolt **4**; Circle 2 **5** or small AoE (radius 2 from a tile ≤3 away); Circle 3 nuke **6**, Ward self-or-adjacent. |
| **Phase 1 stealth contract** | Enemies have a **90° facing cone** + a short rear radius. Night shortens cone range; lit tiles (mana-lamps, fires, boilers) extend it. States: **Unaware → Suspicious (`?`) → Alert** (combat start). Breaking a cone or a loud action starts combat. Combat *formulas* do not change by time of day — only vision ranges. No stealth-assassination skill layer, no Lightness. |

### 2.4 Phase 1 scope, Verdant, Rot recovery

| Seam | Lock |
|---|---|
| Earth systems to Lv 19 vs Air content to the Lv 9 wall | **Systems ship to Earth's v0.1 envelope** (Lv 19 / Stream 79% / Advanced / 3rd Stance / C3). **Scripted content is Air's valley through the Lv 9 Monolith Breakthrough.** After the wall, the same slice may be used as freeplay / sandbox up to the Lv 19 cap (repeatable hunts, Training Yard). No Family-seat regions in M4. |
| Sealed `D3` / Lv 14+ fissure | **Visible, not enterable in v0.1**, even if the player reaches Lv 14–19. Hook for Phase 2. |
| Stream `*9%` walls vs Aura in the slice | If Stream were stuck at 9%, Gas/Aura could never appear. **Place one Stream % breakthrough trial in the Ley-Ruins** (or as a Monolith side-rite) so a dedicated player can reach Gas (50%) inside the valley. Aura Sword (70%) is legal in systems, not expected on the scripted path. |
| Rot recovery (Earth “hub rest / elixir / Church” vs Air “Church is premier”) | **Strain** and **Shattered Circuits** clear on Academy dorm or Hamlet inn rest. **Mild Mana Rot** (first trigger, not stacked) clears by hub rest *or* a Rot elixir *or* the Crossroads shrine. **Severe / stacked / clot Rot** requires the **Church shrine or a Rot elixir** — a normal bed will not clear it. |
| Defeat / extract | Retreat is allowed on normal fights (including leaving the Alpha to 5A). Defeat returns the PC to the **last hub**, HP is restored, **Strain / Rot / Shattered Circuits persist** under the rules above, and a modest gold fee is lost. The Breakthrough *ritual itself* is not a retreatable combat. |
| Night golem / “guns” / cog-wolf | No fourth archetype. The cyan-visor figure may ship as a **crystal-core Magical Beast / rune construct** (legal Beast, optional Ley-Ruins elite). Player-crafted Golems stay Phase 2+. Launchers are engineered crossbows / mana-projectors. The cog-wolf is a Beast; `?` follows the stealth contract. No taming in v0.1. |

### 2.5 Locked Resistance + Cluster Strain table

Air §7.2 defined the *shape* (`Resistance >= Density` Safe; 1 below Pressured; 2+ Harsh/Lethal; four Resistance sources) and explicitly left the constants for **Earth co-sign** against the `−15`/turn safe decay. Cancer, Pisces, and Scorpio each proposed a different point scale. **They are superseded by the single table below.** It is the only legal set, it is copied verbatim into `data/balance.json`, and it is **flagged `earth_cosign: pending`** — Earth may retune *this one table* after a playtest, never a second hidden table.

**Density rank (HUD `D#` is this integer):** `D0=0` (hubs, roads, Ford, Watchtower), `D1=1` (Verdant 5A), `D2=2` (Verdant 5B), `D3=3` (sealed fissure, not enterable), `D4=4` (Phase 2+).

**Resistance (integer points):**

```
Resistance = floor(CON / 4)
           + floor(ManaLevel / 10)
           + AttributeMatch      # 0 or 1, Learned or Imbued matches Cluster biome
           + ActivePill          # 0, 1, or 2 from item data (Crossroads tonic default +1)
           + Adaptation          # 0 or 1, earned by time / a successful extract in this Cluster's Ring 1
```

**Gap:** `delta = density_rank − Resistance`.

| `delta` | State | Strain / combat turn *and* per exploration tick (4 s real / 3 in-game min) | Decay | Other |
|---|---|---|---|---|
| `≤ 0` | **Safe** | `+0` | `−15`/turn safe-play decay **applies** (faster with `CON`/`INT`) | — |
| `= 1` | **Pressured** | `+8` | **Disabled** | Amber atmospheric tint |
| `= 2` | **Harsh** | `+20` | **Disabled** | Elemental debuff + `1% MaxHP` chip / tick |
| `≥ 3` | **Lethal** | `+35` | **Disabled** | Chip + rapid Rot buildup (clot risk at Strain `≥70`; Rot snaps at 100) |

Cluster Strain is **additive** with combat over-tier / combine spikes (`+20–35`/turn). Cultivating while `delta > 0`, at Strain `≥70`, or next to a Corrupted Monolith, can proc Mana Clot → Mana Rot.

**Why decay is disabled while Pressured or worse:** Air asked for “light passive Strain… viable for short dashes.” If `+8` were netted against `−15` decay, 5B pressure would recover in combat and the Cluster would not tick. Safe-play decay therefore means **on-tier *and* `Resistance >= Density`**.

**Worked starter (must remain true after any Earth retune):** `CON 6`, Mana Level `4`, no pill, no adapt → `R = floor(6/4)+floor(4/10) = 1` → **Safe in 5A (`D1`)**, **Pressured in 5B (`D2`)**. A Crossroads tonic (`+1`) or Ring-1 adaptation makes 5B Safe. A `CON 3` glass cannon is Pressured in 5A and Harsh in 5B.

Ambient density does **not** automatically raise Stream % or Power tiers. It only adds Strain as above and multiplies cultivation / Breakthrough odds by **`1.5×–3×`** at a *cleared* Monolith (Air §7.3).

### 2.6 Lore, naming, 70/30 boundary (compact)

| Check | Lock |
|---|---|
| `Lemegeton` | Every locked spec already uses only this spelling. Bible, `.cursorrules`, strings, folder names, and IDs' *display* names must too. ASCII id: `lemegeton`. |
| Timeline | Sections 1–2 only, Year 1017 SC. Noticeboard may *seed rumors* of Atlas's Rotfather Cluster, no-Church Tepes, and green-mana Cultists up north. Do not stage those regions or factions, and do not import Section 3+. |
| Lightness Technique | **Disabled.** No air-dash, no weightless traversal, no Lightness JSON, no Plum Blossom movement skill. |
| `Defence` | Power / stance / rider names use British `Defence`. Code key `ratio_defense` is acceptable if documented. |
| Phase 2+ fences | Expert / Master / Stacking, Aura 80%+ (Mana Sword, Forge, Dominion), Stances 4th–5th, Circles 4–10, Dragons, Church Divine Barrier *combat*, active Crest transformations (Tepes, Atlas Avatar, Mansuetas taming, Lemegeton as a combat mode), Cult decapitation combat, player Golem crafting, Heavenly Demon Island — **out of M1–M4**. |

---
## 3. Locked Pillar Reference (Art, Combat/Progression, World/Clusters)

Concise engineering reference. Formulas and caps here are what code must implement.

### 3.1 Fire — 70/30 v3.6 art direction

- Split: **70% medieval** (timber, slate, dirt, cloaks, banners, straight steel, stone) / **30% smithing & steampunk craft** (copper boilers, pipes, brass gears, steam *vents*, cyan mana-glass, occasional back canister or engineered launcher). Cyan glow is the mana–machine bridge. No clockwork-city overload, no Victorian streets, no modern firearms, no electric grids, no automobiles, no playable Steam resource.
- Raster: `384×216` native, integer nearest-neighbour `2×–6×`, `32×16` tiles, `32×32` sprites, `~24 px` bodies, `1 px` `#1D1715` outlines, 2-tone flat, zero micro-detail, lean angular.
- Village mockup (`1536×864` = exact `4×`) is the exploration / hub authority: timber hall with slate roof and standpipes, cyan lanterns, geared well, dirt crossroads, smithy with copper still, flywheel, furnace, anvil; actors at the locked proportion; no HUD in the beauty frame.
- Night mockup is combat / courtyard authority for *composition and chrome*, not for runtime scale: palisade yard, boilers, braziers, green/red iso decals, brass HUD. Recreate at `3×` or `4×`.
- HUD chrome: gold-corner brass, dark plaques, pixel type, cyan-mana and warm-fire accents.

### 3.2 Earth — combat & progression

**Creation:** `STR CON DEX INT LUK`, each base `1–10` + `15` free points + one passive starter Crest/Trait (v0.1 examples: Gungnir intent-peek / accuracy, Héphaïstos CON / forge bonus). Species bias starting affinities / growth only (Dwarves `CON/STR`, Elves `DEX/INT`, Humans balanced + faster Method mastery). All enhancements scale off the **individual's own physical baseline**.

**Derived (defaults):**

```
BaseATK      = 10 + 2.5 * STR
BaseDEF      =  6 + 2.0 * CON
MaxHP        = 50 + 10 * CON + 8 * ManaLevel
BaseSPD      = 100 + 2.0 * DEX
BaseSpellATK = 10 + 2.5 * INT
RawDmg       = BaseATK * (50 / (50 + BaseDEF))     # mages use BaseSpellATK
Δ_eff        = Atk_EML − Def_EML + RPS_Shift
DeltaMult    = clamp(2^(Δ_eff / K), 0.25, 4.0)     # K = 6
FinalDmg     = max(1, round(RawDmg * DeltaMult * CritMult * AttrMult))
ATB_FillRate = BaseSPD * clamp(1 + 0.08 * Speed_EL_diff, 0.65, 1.75)  # buff cap 2.0×
```

**EML identities (do not collapse):**

- Martialist: `EML = ManaLevel * (Stream% / 100) + ActiveBonus` (Power `+3/+6/+9` in Phase 1, or Stance `+6…+18` for 1st–3rd).
- Mage offense: `Spell_EML = ManaLevel + (SpellCircle * 3)`.
- Mage defence: `Def_EML = 0` unwarded; `ManaLevel + (3 * WardCircle)` when a Ward is up.
- Display only: `Mage_Level = ManaLevel + Circle`.
- Magical Beast: `EML = CrystalCore_ML` (no Powers, no Stream, no RPS).

**Loop:** ATB + tactical grid. Free Power switch at turn start; mid-combo swap costs `10%` ATB delay. Visible stance icon / tile tint. Enemies telegraph windups; high `DEX` / Speed EML or Gungnir peeks next-turn intent.

**Phase 1 Powers:** Novice `+3` (Lv 1–9), Adept `+6` (Lv 10–15), Advanced `+9` (Lv 16–19). No Expert, no Chaining, no Stacking.

**Aura (Stream %):** 1–49 none → 50–59 Gas → 60–69 Liquid → 70–79 Aura Sword (2–4 tile projection, default 3). 80%+ is Phase 2+.

**Weapon Arts:** Stances Zeroth–Third (ids `stance_0`…`stance_3`; min Stream `50/60/70%` for 1st–3rd). RPS-neutral; boost ATK + swing speed, **never movement speed**; mutually exclusive with Three Powers unless Overdriven (Strain spike).

**Mage Path:** Circles 1–3, disables Three Powers and Aura, removes Stream % caps, multi-cast slots = Circle rank, interruptible windup.

**Strain:** 0–100, no MP. Safe on-tier Powers/Stances add `0`. Over-tier / combine / forced breakthrough `+20–35`/turn. Safe-play decay `−15`/turn **only while Cluster state is Safe** (or outside a Cluster). See §2.5 for Cluster adders. Void State: auto at `<15%` HP (or lethal-save to 1 HP on `LUK`/Will/`CON`); 3 turns, `+6 EML`, regen, stagger/Strain/pain immunity, AI berserk; then **Shattered Circuits** until hub rest. Visual: black sclera, glowing purple pupil. No Master manual trigger in Phase 1.

**Hard Walls:** XP caps at Mana Levels **9, 19, 29** and Stream **`*9%`**. Crossing is a Breakthrough trial (`CON`/`INT`/`LUK`; forcing early risks Rot). Phase 1 content climaxes at the **Lv 9** wall; the Lv 19 cap exists in systems.

**Cores:** Lower Core + **1** Imbued Attribute in Phase 1.

### 3.3 Air — world, 5-node valley, Verdant Cluster

**Architecture:** parchment **node-graph** overworld (travel advances hours/days; mid-edge road events) + discrete handmade isometric zones. No seamless open world. Full game is ~35–45 nodes; Phase 1 is **5 nodes / 6 isometric maps**.

**Suggested valley edges** (hours, not the full-game 3–5 *days* reserved for Academy → a Family Seat):

```
Academy ——8h—— Crossroads Outpost ——6h—— Whispering Ford
                    |                      |
                    +—— Ley-Ruins          + (optional spur)
                    +—— Verdant gate → map 5A
```

| Node | Maps | Size | Density | Role |
|---|---|---|---|---|
| Stargazer Academy | Courtyard/Gate + Training Yard/Library/Infirmary/Dorm | `32×32` + `32×32` | `D0` | Main hub. Creation exit. Rest clears Strain + Shattered Circuits. Sparring, Library, Infirmary, noticeboard, 6-Family envoys (rumors only). Director **Alphere Ouranos** as a non-combat NPC. |
| Riverside Hamlet / Crossroads Outpost | 1 | `24×24` | `D0` | Inn, merchant, bounty board, **Church shrine** (Rot purification intro), traveling Clan apothecary (resistance tonic + teasers). |
| Whispering Ford / Bandit Bridge | 1, fights in-place | `20×20` | `D0` | Lv 1–5 Mortal Martialists, mixed Powers. Teaches RPS, telegraph, Offensive Defence. |
| Old Watchtower / Sunken Ley-Ruins | 1 | `28×28` | `D0` | Lv 4–8 Rogue Mages + guards. Teaches windup interrupts & Ward breaking. First Method/Attribute manual + **Stream % breakthrough shrine**. |
| Verdant Mana Cluster | **5A** Outer; **5B** Inner Wilds & Monolith Heart | `24×24` `D1` + `28×28` `D2` | `D1`/`D2` | Density tutorial → light Strain → Lv 6–9 beasts → **Lv 9 Alpha** → **Active Monolith** (cultivation + Lv 9 Breakthrough) → sealed `D3` fissure. Extract gate on 5A. |

Hubs hook Earth's recovery loop (§2.4). The other 9 continental Clusters, Family Seats, Clans, Holy Seat, Front, and Heavenly Demon Island are designed but not built — data stubs / rumors only.

---

## 4. Phase 1 MVP Vertical Slice Specification (v0.1)

### 4.1 Playable loop

*Create a mortal at Stargazer Academy → walk the 5-node Central River Valley (day/night, lite stealth) → learn Earth's combat (Ford RPS, Ley-Ruins windup/Ward, optional Stream shrine) → enter Verdant `5A→5B` (Density & Resistance) → defeat the Lv 9 Alpha → break the Lv 9 Hard Wall at the Active Monolith → return, rest or purify, save/load, and optionally keep training in the same valley up to the Lv 19 system cap.*

If a feature does not serve that sentence, it is out of scope (§4.5).

### 4.2 Roster, encounters, loot, caps

**Player:** 1 created protagonist (Human / Dwarf / Elf), 5-stat creation, one passive starter Crest/Trait, path **Martialist** or **Mage**. Lower Core + 1 Imbued Attribute after the Monolith Breakthrough. Lightness disabled. Methods: a small starter set + the Watchtower drop.

**Enemies (exactly 3 archetypes):** Mortal Martialists (Ford, some guards, some road events); Mortal Mages (Ley-Ruins, rare road event); Magical Beasts (Verdant, some road events; Crystal Core EML, no RPS). Optional Ley-Ruins **rune construct** is a Beast, not a Golem class.

**Required encounters:** (1) optional Training Yard spar on a `12×12` full-visible grid; (2) Ford bridge squad; (3) Ley-Ruins mage-and-guard room; (4) 5A patrol beasts (extract without a full clear is allowed); (5) 5B packs + Lv 9 Alpha; (6) 0–2 overworld road events per first crossing (generic `16×16` forest/road template).

**Loot / services floor:** gold; Strain tonic; Rot elixir; starter herbs (5A) and rare herbs (5B); Magic Crystals; first Method/Attribute manual; Stream shrine; Monolith Breakthrough + `1.5×–3×` cultivation after the Alpha.

**Hard caps:** Mana Lv `1–19` (scripted climax at 9; Lv 19 trial is *not* in the slice); Stream `1–79%` with `*9%` walls; Aura up to Aura Sword; Powers through Advanced; Stances `0th–3rd`; Circles `1–3`; Lower Core + 1 Imbued; Density `D0–D2` playable, `D3` sealed.

### 4.3 Combat flow

1. Exploration is real-time 8-direction iso walking (not ATB), with the stealth contract on outdoor maps and the Watchtower approach.
2. Encounter start (touch / ambush / Alert / duel / scripted): fade or in-place tighten onto an ATB grid (`12×12` tutorial, `16×16` default, in-place subset on Ford and the Monolith plinth). Camera soft-follows the active unit.
3. On the player turn: move within the green zone, choose a hotbar action, confirm or cycle Active Power.
4. Resolve with Earth's formulas (§3.2). Strain updates (action + Cluster pressure − decay if Safe).
5. Void State may auto-trigger; Shattered Circuits pending a hub rest.
6. Victory: XP (Hard Walls apply), gold, drops; Strain/Rot retained. Defeat / extract: §2.4.
7. Return to the exploration map at the trigger tile, or to the overworld if this was a road event.

### 4.4 UI screens (v0.1)

Title / Continue; Character Creation; Overworld parchment; Exploration HUD (lite); Combat HUD (full, §2.1); Character sheet (attrs, derived, Mana Level, EML preview, Stream/Circle, Powers or Stances, Strain, Rot, Lower Core, Imbued, Crest) — **show Mage_Level and Spell_EML as distinct**; Inventory; Dialogue / scout-note (Density tutorial lives here); Shop; Rest confirm (what will and will not clear); Church shrine; Training Yard; Cultivation / Breakthrough ritual (odds + Strain/Rot warning); Pause / settings (integer scale `2×–6×`); Defeat.

### 4.5 Explicit Phase 2+ cuts

Do not build, even as clickable stubs: any region outside the 5-node valley; enterable `D3`/`D4`; Mana Lv 20+, Lv 29 wall, Expert/Master/Grand Master/Stacking, Star Edge, Sword of Destruction; Aura 80%+, Stances 4th–5th; Circles 4–10, player Golems, True Magic; Middle/Upper Cores, Unique Power fusion; active Crest transformations; Church Divine Barriers as combat objects, Dragons, fightable Demonic Cult (rumors only); an MP pool, a Steam resource, a firearm system, Lightness; seamless open world, Scout/Detour nodes, ferries / mounts as fast-travel; a second controllable party member, beast taming, housing, romance, a full faction-reputation sim; stealth assassination as a skill tree; any lore at or after Section 3, or any event after 1017 SC.

---
## 5. Technical Architecture, Repo Folder Structure & JSON Data Schemas

### 5.1 Architecture

- **Data is the contract.** All tunables, maps, units, Clusters, strings, and saves live under `data/` and are validated against JSON Schema 2020-12 in `schemas/`. Bots must not bury numbers in gameplay code except as readers of `data/balance.json`.
- **Runtime is one stack** (§1.4, §9). The tree below is drawn for the **recommended Godot 4.4+ / GDScript** skeleton. If Xardel picks TypeScript/Web, keep `docs/`, `schemas/`, `data/`, `assets/`, `tools/validate_data.py`, and `tests/contracts/` as-is; replace `src/` autoloads and `scenes/*.tscn` with TS modules and a 384×216 integer-scaled canvas. Do not fork the JSON shapes.
- **Composition, not a custom ECS.** One thin Autoload per concern (`Game`, `Balance`, `DataIndex`, `TimeSystem`, `SaveSystem`, `SignalBus`, `Audio`). Combat is a self-contained scene spawned with `encounter_id` + `zone_id`; it emits `combat_ended(result)` and is destroyed. Exploration is one zone at a time. Overworld is a separate parchment scene.
- **Pure functions** (`Formulas`, `Resistance`) have no scene-graph dependency so they can be tested headless.
- **Viewport:** a `384×216` virtual target, `texture_filter = nearest`, integer scale, letterbox on odd windows. Layers: World (Y-sorted iso tiles + actors + decals), Light (day/night, braziers, cyan ports), GridDecal (green/red/range), Hud (authored in 384×216).
- **Input (MVP):** keyboard/mouse first, gamepad 1:1. Exploration: WASD / arrows or click-to-tile. Combat: tile hover + click, or arrows + confirm; hotbar `1–5`; `Q` cycles Three Powers; `Tab` inspect / telegraph; `Esc` pause. No Lightness / dash key.
- **Signals (`SignalBus`):** `combat_started(zone_id, encounter_id)`, `combat_ended(result)`, `strain_changed`, `aura_changed`, `power_changed`, `atb_ready`, `tod_changed`, `zone_entered`, `cluster_pressure_changed(density, resistance, band)`, `monolith_cleared`, `breakthrough_resolved`, `save_requested`, `save_completed`. New signals go through Water first.
- **Conventions:** `"id"` is a stable `snake_case` ASCII slug. Accented lore names live in `"display_name"`. Three Powers values are exactly `"strength" | "defence" | "speed"`. There is **no `mp` field** and **no `steam` resource field** anywhere. Phase-2 records may exist as stubs with `"phase": 2` and `"implemented": false`; Phase 1 loaders skip them.
- **Ownership:** Fire owns `assets/art/**`, `data/art_manifest.json`, viewport/camera presentation, HUD *chrome*. Earth owns `data/balance.json`, units/abilities/items/traits numbers, combat math, `Resistance` implementation. Air owns overworld, zones, Clusters, encounters, time/travel. Water owns this Bible, `schemas/`, `.cursorrules`, `tools/validate_data.py`, HUD *bindings* contract, `SignalBus`.
- **Hygiene:** no parallel `data2/`; no numbers in formula code that are not read from `Balance`; no top-level folders without a Bible update. Do not use directory names `dist`, `build`, `out`, `coverage`, or `target` for anything that must survive a box refresh — exports belong in a gitignored `export/`.

### 5.2 Recommended repo tree (`tiamara/`)

```
tiamara/
├── .cursorrules
├── README.md
├── project.godot                          # present if Godot is the chosen runtime
├── docs/
│   ├── tiamara_cursor_project_bible.md
│   └── specs/                             # frozen copies: Earth, Air (canonical filename only),
│                                          # power system, clusters, timeline Sections 1–2
├── schemas/                               # JSON Schema 2020-12 — Water owns
│   ├── balance.schema.json
│   ├── unit.schema.json
│   ├── ability.schema.json
│   ├── zone.schema.json
│   ├── cluster.schema.json
│   ├── encounter.schema.json
│   ├── item.schema.json
│   ├── overworld_graph.schema.json
│   ├── art_manifest.schema.json
│   ├── combat_state.schema.json
│   ├── save_state.schema.json
│   ├── hud_viewmodel.schema.json
│   └── lore_strings.schema.json
├── data/
│   ├── balance.json                       # Earth — includes the §2.5 cluster table
│   ├── art_manifest.json                  # Fire
│   ├── constants/
│   │   └── lore_strings.json
│   ├── units/  {pc_templates,npcs,mobs}/
│   ├── abilities/ {powers,stances,methods,spells}/
│   ├── items/
│   ├── traits/
│   ├── factions/                          # display-only in Phase 1
│   ├── overworld/graph.json
│   ├── zones/
│   │   ├── academy_courtyard.json
│   │   ├── academy_yard.json
│   │   ├── crossroads.json
│   │   ├── whispering_ford.json
│   │   ├── ley_ruins.json
│   │   ├── verdant_5a_outer.json
│   │   └── verdant_5b_heart.json
│   ├── clusters/
│   │   ├── _template_3ring.json
│   │   ├── verdant.json
│   │   └── stubs/                         # other 9 named Clusters, data only
│   ├── encounters/
│   └── strings/en.json
├── assets/art/{tilesets,characters,mobs,portraits,ui,props,vfx,overworld,palettes}/
├── assets/audio/  assets/fonts/
├── src/                                   # Godot: *.gd autoloads; TS: equivalent modules
│   ├── autoload/   (Game, Balance, DataIndex, TimeSystem, SaveSystem, SignalBus, Audio)
│   ├── render/     (VirtualViewport 384×216, IsoCamera)
│   ├── ui/         (Hud chrome = Fire, HudBindings = Earth+Water, Creation, Pause, OverworldHud)
│   ├── combat/     (Formulas pure, AtbCombat, Grid, ActorCombatant, Ai/*, Status/*)
│   ├── cluster/    (Resistance pure)
│   ├── world/      (IsoZone, IsoWalker, OverworldMap, NodeTravel, stealth cones)
│   ├── progression/(Character, Breakthrough, Cultivation)
│   └── validate/   (spelling, forbidden labels, size caps)
├── scenes/         (boot, ui/Hud, ui/Creation, ui/Pause, world/IsoZone, world/OverworldMap, combat/AtbCombat)
├── tests/          (test_formulas, test_resistance, test_save_roundtrip, contracts/)
├── tools/          (validate_data.py, optional new_unit.py)
└── export/         (gitignored)
```

### 5.3 `data/balance.json` (Earth-owned; cluster block is Water default pending Earth co-sign)

Every field below is the locked default. The `cluster` object **must** match §2.5 exactly.

```json
{
  "$schema": "schemas/balance.schema.json",
  "id": "balance_v1",
  "phase": 1,
  "derived": {
    "base_atk":   { "add": 10, "str": 2.5 },
    "base_def":   { "add": 6,  "con": 2.0 },
    "max_hp":     { "add": 50, "con": 10, "mana_level": 8 },
    "base_spd":   { "add": 100, "dex": 2.0 },
    "base_spell": { "add": 10, "int": 2.5 }
  },
  "combat": {
    "K": 6,
    "rps_shift": 6,
    "rps_order": ["strength", "defence", "speed"],
    "rps_wins": { "strength": "defence", "defence": "speed", "speed": "strength" },
    "delta_mult_clamp": [0.25, 4.0],
    "atb_speed_coeff": 0.08,
    "atb_fill_clamp": [0.65, 1.75],
    "atb_hard_cap_vs_baseline": 2.0,
    "ratio_defense_k": 50,
    "mid_combo_power_swap_atb_delay": 0.10,
    "base_move_tiles": 3,
    "speed_power_extra_move_tiles": { "novice": 1, "adept": 2, "advanced": 3 },
    "weapon_art_move_bonus": 0,
    "melee_range_tiles": 1,
    "aura_sword_range_tiles": 3,
    "aura_sword_range_band": [2, 4],
    "spell_ranges": { "c1_bolt": 4, "c2_range": 5, "c2_aoe_radius": 2, "c2_aoe_throw": 3, "c3_nuke": 6, "c3_ward": 1 },
    "exploration_tiles_per_second": 3
  },
  "strain": {
    "min": 0,
    "max": 100,
    "safe_decay_per_turn": -15,
    "over_tier_per_turn": [20, 35],
    "overload_min": 70,
    "rot_at": 100,
    "overload_stream_penalty": 0.10
  },
  "cluster": {
    "earth_cosign": "pending",
    "density_rank": { "D0": 0, "D1": 1, "D2": 2, "D3": 3, "D4": 4 },
    "resistance": {
      "con_div": 4,
      "mana_level_div": 10,
      "attribute_match": 1,
      "pill_bonus_default": 1,
      "adaptation_max": 1
    },
    "strain_per_turn_by_delta": { "0": 0, "1": 8, "2": 20, "3": 35 },
    "decay_while_pressured_or_worse": false,
    "harsh_chip_max_hp_frac": 0.01,
    "exploration_tick_seconds": 4,
    "cultivation_mult": [1.5, 3.0]
  },
  "void_state": {
    "hp_trigger": 0.15,
    "turns": 3,
    "eml_bonus": 6,
    "phase1_manual": false
  },
  "walls": { "mana_levels": [9, 19, 29], "stream_mod_9": true },
  "creation": { "stat_min": 1, "stat_max_at_create": 10, "free_points": 15 },
  "phase1_caps": {
    "mana_level_max_implemented": 19,
    "mana_level_playable_slice": 9,
    "stream_pct": 79,
    "powers": ["novice", "adept", "advanced"],
    "stances": ["stance_0", "stance_1", "stance_2", "stance_3"],
    "circles": [1, 2, 3]
  },
  "camera": {
    "virtual_width": 384,
    "virtual_height": 216,
    "tile_width": 32,
    "tile_height": 16,
    "sprite_cell": 32,
    "body_height_px": 24,
    "outline": "#1D1715",
    "allowed_integer_scales": [2, 3, 4, 5, 6],
    "projection": "iso_2_1"
  }
}
```

### 5.4 Units, abilities, zones, Clusters (sample entries)

**Unit** (`schemas/unit.schema.json`). No `mp`, no `steam`. Derived stats and Resistance are computed, not stored (except in a HUD snapshot).

```json
{
  "$schema": "schemas/unit.schema.json",
  "id": "mob_ford_bandit_strength",
  "display_name": "Bridge Bandit",
  "role": "mob",
  "archetype": "martialist",
  "species": "human",
  "phase": 1,
  "sprite_id": "mobs/martialist_cloak_red",
  "portrait_id": "portraits/hood_red",
  "footprint": { "w": 1, "h": 1 },
  "stats": { "str": 8, "con": 6, "dex": 7, "int": 3, "luk": 4 },
  "mana": { "level": 4, "stream_pct": 9, "path": "martialist", "lower_core_open": false, "circle": 0 },
  "combat": {
    "preferred_power": "strength",
    "power_tier": "novice",
    "stance_id": null,
    "ai": "martialist",
    "can_rps": true
  },
  "loot_table_id": "loot_ford_martialist",
  "tags": ["mortal", "bandit", "whispering_ford"]
}
```

- Martialist: `can_rps = true`, Stream applies, `path = "martialist"`.
- Mage: `path = "mage"`, `circle` 1–3, no Powers, no Aura, `Def_EML` 0 unless Warded, `spellbook` list.
- Beast / construct: `path = "beast"`, `crystal_core_ml` **is** EML, `can_rps = false`, no Stream. Optional Ley-Ruins elite: `mob_ley_rune_construct`.
- Beasts may still carry the five stats for derived ATK/DEF/SPD.

**Abilities** (`kind`: `technique` | `three_power` | `weapon_art_stance` | `method` | `spell` | `ward` | `item` | `void_state`). Weapon Arts always `"boosts_move_speed": false`. `mage_level` is never an effect field.

```json
{
  "$schema": "schemas/ability.schema.json",
  "id": "stance_2",
  "display_name": "Second Stance",
  "kind": "weapon_art_stance",
  "phase": 1,
  "icon_id": "ui/icons/cog",
  "hotbar_slot": 3,
  "eml_bonus": 12,
  "min_stream_pct": 60,
  "boosts_attack_speed": true,
  "boosts_move_speed": false,
  "rps_neutral": true,
  "combine_with_powers": { "allowed_by_default": false, "strain_spike": 30, "hard_cap_eml_bonus": 66 }
}
```

**Zone.** Size is tiles. Validator: `hub` ≤ `40×40`; `tactical_arena` `16–24`; other exploration `20–36`. Year on Phase 1 content is `1017`.

```json
{
  "$schema": "schemas/zone.schema.json",
  "id": "verdant_5a_outer",
  "display_name": "Verdant Outer Perimeter",
  "phase": 1,
  "kind": "cluster_ring",
  "year_sc": 1017,
  "size": { "w": 24, "h": 24 },
  "tile_size": { "w": 32, "h": 16 },
  "tileset_id": "tilesets/verdant",
  "cluster_id": "cluster_verdant",
  "ring": "outer",
  "density": "D1",
  "day_night": true,
  "stealth_enabled": true,
  "exits": [
    { "id": "to_overworld", "x": 2, "y": 22, "to": "overworld:node_verdant" },
    { "id": "to_heart", "x": 21, "y": 4, "to": "zone:verdant_5b_heart" }
  ],
  "hooks": ["scout_note.density_intro"]
}
```

**Mana Cluster** (MVP omits `inner` but keeps the same schema). `monolith.state`: `active` | `dormant` | `corrupted` | `altered` | `faction_tapped` | `ancient_dormant`.

```json
{
  "$schema": "schemas/cluster.schema.json",
  "id": "cluster_verdant",
  "display_name": "Verdant Mana Cluster",
  "phase": 1,
  "region": "central_river_valley",
  "tier": 0,
  "biome": "lush_forest",
  "attribute": "wood",
  "monolith": {
    "state": "active",
    "display_name": "Verdant Monolith",
    "allows_cultivation": true,
    "breakthrough": { "kind": "mana_level", "wall": 9, "requires_alpha_cleared": true }
  },
  "rings": [
    { "id": "outer", "zone_id": "verdant_5a_outer", "density": "D1", "size": { "w": 24, "h": 24 }, "role": "perimeter" },
    { "id": "heart", "zone_id": "verdant_5b_heart", "density": "D2", "size": { "w": 28, "h": 28 }, "role": "inner_and_heart" }
  ],
  "alpha": { "unit_id": "mob_verdant_alpha", "level": 9, "zone_id": "verdant_5b_heart" },
  "anomalies": [
    { "id": "sealed_d3_fissure", "zone_id": "verdant_5b_heart", "density": "D3", "enterable": false, "min_mana_level": 14, "tease": "come_back_later" }
  ],
  "adaptation_biome_key": "verdant",
  "extract_gate": { "zone_id": "verdant_5a_outer", "to": "overworld:node_verdant" }
}
```

### 5.5 Encounter, item, overworld, combat state, save, HUD ViewModel, lore strings, art manifest

**Encounter.** Ford teaches RPS. `retreat: true` on normal fights.

```json
{
  "$schema": "schemas/encounter.schema.json",
  "id": "enc_ford_bandit_bridge",
  "display_name": "Bandit Bridge",
  "phase": 1,
  "zone_id": "whispering_ford",
  "teach": ["rps", "telegraph", "offensive_defence"],
  "grid": { "engagement": { "x": 8, "y": 8, "w": 6, "h": 5 } },
  "units": [
    { "unit_id": "mob_ford_bandit_strength", "x": 12, "y": 9, "facing": "sw" },
    { "unit_id": "mob_ford_bandit_defence", "x": 13, "y": 11, "facing": "sw" },
    { "unit_id": "mob_ford_bandit_speed", "x": 14, "y": 8, "facing": "sw" }
  ],
  "victory": "wipe_or_rout",
  "retreat": true,
  "rewards": { "xp": 40, "gold": 24, "loot_table_id": "loot_ford_martialist" }
}
```

**Item (Crossroads tonic — default `+1` Resistance, matches §2.5):**

```json
{
  "$schema": "schemas/item.schema.json",
  "id": "item_crossroads_tonic",
  "display_name": "Crossroads Resistance Tonic",
  "phase": 1,
  "icon_id": "ui/icons/potion_cyan",
  "slot": "consumable",
  "stack": 20,
  "effects": [
    { "type": "cluster_resistance", "bonus": 1, "duration_turns": 15, "duration_minutes": 180 }
  ],
  "tags": ["pill", "apothecary", "mvp"]
}
```

**Overworld graph** (valley-scaled hours):

```json
{
  "$schema": "schemas/overworld_graph.schema.json",
  "id": "east_continent_mvp",
  "calendar": "stargazer",
  "start_year": 1017,
  "start_node": "node_academy",
  "nodes": [
    { "id": "node_academy", "display_name": "Stargazer Academy", "zones": ["academy_courtyard", "academy_yard"], "kind": "hub" },
    { "id": "node_crossroads", "display_name": "Riverside Hamlet", "zones": ["crossroads"], "kind": "hub" },
    { "id": "node_ford", "display_name": "Whispering Ford", "zones": ["whispering_ford"], "kind": "arena" },
    { "id": "node_ruins", "display_name": "Sunken Ley-Ruins", "zones": ["ley_ruins"], "kind": "dungeon" },
    { "id": "node_verdant", "display_name": "Verdant Mana Cluster", "zones": ["verdant_5a_outer"], "kind": "cluster", "cluster_id": "cluster_verdant" }
  ],
  "edges": [
    { "from": "node_academy", "to": "node_crossroads", "hours": 8, "spline_id": "road_academy_crossroads", "encounter_table": "road_tier0" },
    { "from": "node_crossroads", "to": "node_ford", "hours": 6, "spline_id": "road_crossroads_ford", "encounter_table": "road_tier0" },
    { "from": "node_crossroads", "to": "node_ruins", "hours": 6, "spline_id": "road_crossroads_ruins", "encounter_table": "road_tier0" },
    { "from": "node_crossroads", "to": "node_verdant", "hours": 8, "spline_id": "road_crossroads_verdant", "encounter_table": "road_tier0" }
  ]
}
```

**Combat state** (runtime / optional mid-fight save). `strain_state`: `safe` | `overload` | `rot`. `aura_state`: `none` | `gas` | `liquid` | `aura_sword` (Phase 2+ states must not appear in M4 content). Resources are `hp` and `strain` only.

**Save state:** `version`, slot, calendar (`year: 1017`, `tod`), `gold`, `party` (array of **up to 3**; M1–M4 ships one PC, empty slots omitted), `location` (`overworld` | `exploration` | `combat`), `flags` (`lv9_wall_broken`, `verdant_monolith_cleared`, rumor bits), `adaptation`, `inventory`, optional `combat`. Hotbar example: `["tech_basic_slash", "power_cycle", "stance_0", "tech_guard", "item_crossroads_tonic"]`.

**HUD ViewModel — the only thing the HUD is allowed to render:**

```json
{
  "$schema": "schemas/hud_viewmodel.schema.json",
  "hp": { "current": 140, "max": 162 },
  "strain": { "value": 24, "state": "safe", "label": "STRAIN" },
  "stream": { "pct": 17, "aura_state": "none", "label": "STREAM" },
  "gold": 48,
  "portrait": { "id": "pc", "void_state": false, "mana_rot": false },
  "companion_slots": [null, null],
  "clock": { "period": "NIGHT", "display": "21:00" },
  "quick_item": { "id": "item_crossroads_tonic", "qty": 1 },
  "cluster_chip": { "visible": true, "density": "D1", "density_rank": 1, "resistance": 1, "gap_state": "safe" },
  "active_power": "strength",
  "weapon_art_stance": 0,
  "path": "martialist",
  "actions": ["attack", "power_cycle", "stance_toggle", "guard_or_ward", "item"],
  "forbidden_labels": ["MP", "Mana Points", "Steam"]
}
```

`cluster_chip.visible` is `false` in `D0` hubs/roads. A unit test must fail the HUD if any drawn string matches `forbidden_labels`.

**`data/constants/lore_strings.json`:** `world: Tiamara`, `title: Stargazer's Legacy`, `yearPresent: 1017`, `calendar: SC`, `timelinePolicy: sections_1_2_only`, `disabledTechniques: ["lightness"]`. `canonicalSpellings` includes `Lemegeton`, `Héphaïstos`, `Defence`, `Alphere Ouranos`, `Dáinsleif`, `Odi'Wrax`, `Vyrn'Thalax`, and the system terms in §1.3. `forbiddenTerms` is a validator deny-list only (never used as display names): typo forms of Lemegeton, `MP`, `Mana Points`, `Steam`, `Steam Power`, `Lightness Technique`.

**Art manifest:** `virtual_canvas {384,216}`, `tile {32,16, iso_2_1}`, `scale_policy: integer_nearest`, `allowed_integer_scales: [2,3,4,5,6]`, locked ref paths to the two v3.6 mockups, sprite entries with `footprint {1,1}` and `height_px: 24` (optional `draw_box: [32, 48]`). Fire never puts frame-size or palette decisions in scripts.

### 5.6 Validation, boot, handoff rule

`tools/validate_data.py` walks `data/**/*.json`, checks `$schema`, and exits non-zero on the first error. Every Cursor task that touches `data/` must run it. Additional contract tests (§8 M4) forbid illegal HUD labels, typo spellings, illegal map sizes, Phase 2 entities in Phase 1 combat, and a second balance table.

**Boot (Godot path):** project → Boot scene → load `Balance` → `DataIndex.validate_or_die()` → `VirtualViewport` 384×216 → Creation or last save → `TimeSystem` + reduced HUD. A TypeScript boot is the same sequence against the same JSON.

**Handoff rule:** no bot invents a parallel schema. If a field is missing, Water extends the schema first; then data is filled.

---
## 6. Milestone 1 → Milestone 4 Build Plan & 12-Bot Workload Split

Milestones are **dependency-ordered M1 → M4**. A later milestone does not start its *integration* work until the earlier milestone's handoff interfaces exist, even if art or data can be prepared in parallel.

**M4 exit (Phase 1 lock):** a Cursor-buildable prototype on the chosen runtime where a new character is created (5 stats + starting trait), walks the Academy and Crossroads in 70/30 v3.6 language, travels the 5-node Central River Valley graph (clock + lite stealth), fights all 3 Earth archetypes (Ford, Ruins, Verdant), uses Three Powers + Strain + the Density/Resistance chip, breaks the **Lv 9 Hard Wall** at the Verdant Monolith, saves/loads, and quits. Earth's v0.1 envelope (through Lv 19 / Stream 79%) exists behind that content. No Phase 2 systems are on the exit checklist.

### 6.1 Milestone map

| Milestone | Name | Exit criteria |
|---|---|---|
| **M1** | Foundation / Scaffolding | Repo tree, schemas, `balance.json` (including the §2.5 cluster table), `.cursorrules`, and this Bible are in place. A `384×216` integer-scaled iso dummy room + walker boots. Reduced HUD already reads **HP / STRAIN / STREAM / gold / clock** — never `MP` or `Steam`. `tools/validate_data.py` passes on fixture JSON. Pure formula tests prove `K=6` → `+6 EML = 2.0×` and RPS applied once. 5-node graph JSON may be stubbed. |
| **M2** | Hubs, Overworld, Clock, Stealth | Academy (`32×32`×2) + Crossroads `24×24` are walkable with collision, Y-sort, day/night clock, reduced exploration HUD, rest/shop/shrine hooks. 5-node overworld travel advances hours (encounters may still be stubbed). Stealth cones: Unaware / Suspicious (`?`) / Alert (stub encounter callback). Fire day palette + village/hub tileset in use. 5A may be a walkable greybox. |
| **M3** | Combat, Strain, Clusters, Full HUD | ATB grid combat on Whispering Ford `20×20` (Martialists, RPS, telegraphs, Offensive Defence) and Ley-Ruins (Mages + guards, Stream shrine, first manual). Full combat HUD bindings (§2.1). Strain → Overload → Rot, Void State. Verdant `5A`/`5B` with Density/Resistance chip; Alpha / Monolith hook **playable even if under-tuned**. **`I`-key Inventory** (rebindable under Settings → Controls; `Esc` closes it before Pause) lists consumables, manuals, and gold, and binds the quick item on hotbar slot 5. |
| **M4** | Integration, Balance & Playable Build Lock | Full valley loop, Lv 9 Breakthrough, save/load, pause, win/lose/extract (§2.4), VFX hooks, contract tests green, balance pass against `K=6` / `RPS_SHIFT=6` / §2.5 Strain table, one-command playable export. |

### 6.2 Team mandates (stable across M1–M4)

| Team | Bots | Owns | Does not own |
|---|---|---|---|
| **Fire** | Dev Aries, Dev Leo, Dev Sagittarius | 70/30 v3.6 look, tilesets, sprites, animation, lighting, HUD *chrome and icons*, VFX, viewport presentation | Combat math, encounter graphs, lore text, JSON numbers |
| **Earth** | Dev Taurus, Dev Virgo, Dev Capricorn | Attributes, EML/ATB/RPS, Powers, Weapon Arts, Circles, Strain/Rot/Void, enemy stat blocks, `balance.json` | Zone layouts, art, overworld time |
| **Air** | Dev Gemini, Dev Libra, Dev Aquarius | Overworld graph, time/travel, handmade zone JSON, encounter placement, Cluster rings, Density maps, reward/shrine hooks, biomes | Sprite production, damage formula internals |
| **Water** | Dev Cancer, Dev Scorpio, Dev Pisces | Bible, seams, schemas, `.cursorrules` / Cursor prompts, architecture, integration QA, interface contracts | Final art; final balance numbers (Water flags, Earth tunes) |

### 6.3 Per-bot deliverables

**Fire — Dev Aries (environments):** M1 master `32×16` iso tileset template + day/night palettes sampled from the locked mockups. M2 Academy + Crossroads / village tiles (timber, slate, well, copper-pipe house, smithy flywheel, cyan lanterns). M3 night palisade, Ford bridge, Ley-ruin floors, Verdant biome, steam vents, Monolith, cover. M4 polish, tile seams, HUD-down beauty lighting.

**Fire — Dev Leo (characters):** M1 protagonist idle/walk (blue hood, back canister) at locked proportions (`~24 px` tall, 1-tile footprint). M2 hub NPCs (axe-guard, elder, apothecary, Director Alphere placeholder) + portrait art in the Fire frames. M3 combat anims; Martialist, Mage, Beast (verdant + optional cyan-core construct + cog-wolf); Active Power tints; Void State eyes. M4 telegraph readability, Alpha, Breakthrough poses.

**Fire — Dev Sagittarius (HUD / VFX / camera):** M1 `384×216` virtual viewport + integer scale; reduced HUD already labelled HP / **STRAIN** / **STREAM** / gold / clock. M2 exploration HUD fade, gear clock phases, camera follow / pan clamp. M3 full combat HUD (portraits + ATB + Power gems, 5-slot bindings, Cluster chip, banners, green/red decals, targeted plate); Strain/mote VFX (steam *hiss* is vfx only). M4 readability at `3×` and `4×`, pause/save screens in the same chrome.

**Earth — Dev Taurus (stats / progression):** M1 `balance.json` derived formulas, creation schema, species biases, cluster block present with `earth_cosign: pending`. M2 Training Yard hook, rest/clear-Strain API. M3 Lower Core + 1 Imbued Attribute; Lv 9 / `*9%` Stream walls; Breakthrough rules for the Monolith and the Ley-Ruins Stream shrine. M4 Lv 10–19 envelope, starter Crest passives as data, XP/gold grants.

**Earth — Dev Virgo (ATB / RPS):** M1 pure `Formulas` (`K=6`, clamp, RPS once). M2 grid occupancy / facing helpers. M3 full ATB loop, Power stance on the tile, riders, Offensive Defence, 3 archetype AIs (Beast RPS-neutral). M4 balance pass, anti-snowball verification, sandbox encounter for Lv 10–19.

**Earth — Dev Capricorn (Strain / stances / Mage / blocks):** M1 Strain state machine + decay hooks. M2 consumable + tonic hooks (`cluster_resistance` bonus). M3 Novice/Adept/Advanced Powers; Stances Zeroth–Third; Circles 1–3 (multi-cast, Ward, windup); Void State; enemy blocks including the Alpha; Resistance implementation of §2.5. M4 Rot purification with the Crossroads shrine; itemisation pass.

**Air — Dev Gemini (overworld / time):** M1 `data/overworld/graph.json` with the 5 valley nodes and valley-scaled hours; clock / calendar types (1017 SC). M2 node-graph travel, road-spline token, time-of-day driving the clock, stub encounter interrupts. M3 mid-edge ambush → combat handoff; extract-back-to-overworld from 5A. M4 save of node, edge progress, and clock; rumor flags as unused-but-set story bits. Fast-travel **off**.

**Air — Dev Libra (non-Cluster zones):** M1 schema-valid JSON for Academy A/B, Crossroads, Ford, Ruins. M2 walkable Academy (`32×32`×2) and Crossroads `24×24` (inn, merchant, shrine, apothecary, bounty board). M3 Ford `20×20` and Ley-Ruins `28×28` (mages + guards, Stream shrine, first manual). M4 pacing polish, loot, extract points, “come back later” language shared with the fissure.

**Air — Dev Aquarius (Clusters):** M1 Cluster / ring / Monolith schema examples; Verdant stub. M2 5A walkable Outer (`24×24`, `D1`), motes, extract gate, scout note that *explains* Density & Resistance. M3 5B Heart (`28×28`, `D2`), Alpha, Active Monolith, sealed D3 fissure; Density ticks feeding Capricorn's Strain; cultivation time-advance hook. M4 reward tables, Ring-1 adaptation flag, the other 9 Clusters as **data stubs only**.

**Water — Dev Cancer:** M1 this Bible and the canonical Air filename edict. M2–M4 arbitrate leftovers, accept/reject interface changes against the Bible, report the compiled Phase 1 package.

**Water — Dev Scorpio:** M1 schemas + tree (done as working drafts; keep them in sync with this Bible). M2–M4 update schemas if Earth retunes `balance.json`; review handoff diffs.

**Water — Dev Pisces:** M1 `.cursorrules` (the block in §7) and prompt packs. M2–M4 cohesion re-audit when art or numbers change.

### 6.4 Interface handoffs (first needed)

| Interface | Producer | First needed |
|---|---|---|
| This Bible + `.cursorrules` | Water | M1 |
| `schemas/*.schema.json` + examples | Water | M1 |
| `data/balance.json` | Earth (Taurus / Capricorn) | M1 |
| `data/art_manifest.json` + `assets/art/**` | Fire | M1 stub, M2 hubs, M3 combat |
| Virtual 384×216 viewport | Fire (Sagittarius) | M1 |
| HUD chrome vs `HudBindings` | Fire / Water+Earth | M1 reduced, M3 full |
| Pure `Formulas` + `AtbCombat` | Earth | M1 functions, M3 loop |
| `data/units, abilities, items` | Earth + Fire `sprite_id` | M3 |
| `data/overworld/graph.json` + TimeSystem | Air (Gemini) | M2 |
| `data/zones/**` + tilemaps | Air + Fire tilesets | M2–M3 |
| `data/clusters/**` + `Resistance` | Air / Earth Capricorn | M3 |
| SaveSystem | Water contract + Gemini clock + Taurus actor | Stub M2, lock M4 |

---

## 7. Copy-Paste `.cursorrules` Starter

Copy the following block to the repo root as `.cursorrules` (no surrounding commentary).

```
# Tiamara / Stargazer's Legacy — Cursor Rules (Phase 1)

You are building a 2:1 isometric pixel RPG set on Tiamara, year 1017 SC (Academy Year 1).
Follow these rules exactly. If a request conflicts with them, obey this file and flag the conflict.
The Project Bible is docs/tiamara_cursor_project_bible.md. Data lives in /data and must match /schemas.

## Runtime
- The data contract (data/, schemas/) is engine-agnostic. Do not bury tunables in gameplay code.
- Phase 1 uses exactly one runtime. Prefer Godot 4.4+ / GDScript if no engine is set; TypeScript + a 2D web runtime is acceptable if the owner mandated a browser build. Do not introduce a second engine or a Unity/Unreal/RPG Maker stack.

## Visual lock (Fire 70/30 v3.6)
- Native viewport is exactly 384×216. Present with integer nearest-neighbour scale only (2×, 3×, 4×, 5×, 6×). Never use 1280×720 as a runtime resolution (that mockup is 10/3 scale, reference only; letterbox 3× instead).
- Tiles are 32×16 px, 2:1 isometric pixel art. Not 2.5D, not top-down, not square tiles.
- Sprite cells are 32×32, body height ~24 px, 1 px outline #1D1715, 2-tone flat, zero micro-detail. Footprint is 1 tile. Taller draw boxes (32×48) are allowed; collision stays 1 tile.
- Aesthetic is 70% medieval / 30% steampunk dressing: timber, stone, banners, brass boilers, copper pipes, mana-lamps. Boilers and steam vents are visual only.
- Never introduce firearms, electricity, automobiles, or a playable Steam resource.

## Resources & HUD — no MP, no Steam
- There is NO MP pool and NO Steam gauge. Mana is output, not a spendable bar.
- HUD labels, top-left, in this order: HP, STRAIN (0–100, fills up as danger), STREAM (0–100%, Aura state subtitle), Gold.
- STRAIN: 0–69 normal, 70–99 Circuit Overload (HP chip, −10% Stream), 100 Mana Rot (DoT, halved Stream, healing rules as in the Bible). Icon is a cracked circuit, not a steam cloud.
- STREAM aura states: 1–49% No Aura, 50–59% Gas, 60–69% Liquid, 70–79% Aura Sword (Phase 1 cap is 79%). Mages show Circle rank in this slot.
- Show Active Power (Strength / Defence / Speed) as a stance icon/tint on the unit tile and as a gem on the portrait. Hotbar, left to right: Attack / Method, Three Powers cycle, Weapon Art Stance toggle, Guard / Ward, Item. Do not dedicate three hotbar slots to Strength, Defence, Speed separately.
- Cluster Density/Resistance is a contextual chip (D# vs R# plus Safe/Pressured/Harsh/Lethal), visible only inside Mana Clusters (hidden in D0 hubs/roads). The top-right cyan vial is a quick-item, not the Cluster chip.
- Day/night clock stays (DAWN/DAY/DUSK/NIGHT). Phase 1 ships one controllable protagonist; companion portrait frames 2–3 stay greyed.
- Forbidden HUD/UI strings: "MP", "Mana Points", "Steam". HUD must render only through the HUD ViewModel. Add a test that fails on forbidden labels.

## Combat (Earth Team)
- Use Effective Mana Level and Relative Delta, never raw 2^(ManaLevel/3).
  BaseATK = 10 + 2.5*STR; BaseDEF = 6 + 2.0*CON; MaxHP = 50 + 10*CON + 8*ManaLevel;
  BaseSPD = 100 + 2.0*DEX; BaseSpellATK = 10 + 2.5*INT.
  RawDmg = BaseATK * (50 / (50 + BaseDEF)); Δ_eff = Atk_EML − Def_EML + RPS_Shift;
  DeltaMult = clamp(2^(Δ_eff / K), 0.25, 4.0) with K = 6; FinalDmg = max(1, round(RawDmg * DeltaMult * CritMult * AttrMult)).
  ATB_FillRate = BaseSPD * clamp(1 + 0.08 * Speed_EL_diff, 0.65, 1.75), buff cap 2.0×.
- RPS: Strength > Defence > Speed > Strength. RPS_Shift = +6 / −6 / 0, applied once per exchange.
  RPS is 0 vs Magical Beasts and vs Weapon Arts (default).
  Riders: STR>DEF Guard Break; DEF>SPD Virtual Weight Counter; SPD>STR Interrupt / Sidestep.
- Three Powers Phase 1 only: Novice +3 (Lv 1–9), Adept +6 (Lv 10–15), Advanced +9 (Lv 16–19). No Expert, no Chaining, no Stacking.
- Weapon Arts 0th–3rd, toggleable, mutually exclusive with Powers unless Overdriving (spikes Strain). Weapon Arts NEVER change movement speed.
- Combat movement: base 3 tiles/turn; Speed Power adds +1/+2/+3 (Novice/Adept/Advanced). Melee range 1 tile. Aura Sword projection default 3 (band 2–4).
- Mage path: Circles 1–3, disables Three Powers and Aura, uncaps Stream. Spell_EML = ManaLevel + (SpellCircle * 3). Display Mage_Level = ManaLevel + Circle (do not mix the two). Unwarded Def_EML = 0.
- Void State: auto at <15% HP (or lethal survive-at-1 on LUK/Will/CON check). 3 turns, +6 EML, regen, stagger/Strain/pain immunity, AI berserk. Then Shattered Circuits until hub rest. Visual: black sclera, glowing purple pupil. No manual Master trigger in Phase 1.
- Spelling in code and UI: Defence (not Defense) for the Power.

## Zones, arenas, Mana Clusters (Air Team)
- Exploration maps: 24×24 to 36×36 tiles (major hubs may be up to 40×40). ATB arenas: 16×16 to 24×24. Camera soft-follows the active unit in combat; do not shrink tiles or use non-integer zoom. Training Yard may use a 12×12 full-visible tutorial grid.
- Phase 1 playable path (Central River Valley, 5 overworld nodes, 6 isometric maps):
  Stargazer Academy (two 32×32 hubs) → Riverside Hamlet / Crossroads Outpost 24×24 →
  Whispering Ford / Bandit Bridge 20×20 (in-place fight) → Old Watchtower / Sunken Ley-Ruins 28×28 →
  Verdant Mana Cluster 5A 24×24 D1 + 5B 28×28 D2 (Air §7.5; do NOT use the superseded single 32×32 Verdant from Air §5).
- Cluster constants live only in data/balance.json (Water defaults, earth_cosign pending). Do not invent a second table:
  Density ranks: D0=0, D1=1, D2=2, D3=3, D4=4.
  Resistance = floor(CON/4) + floor(ManaLevel/10) + AttributeMatch (0 or 1) + ActivePill (0, 1 or 2) + Adaptation (0 or 1).
  delta = density_rank − Resistance.
  delta ≤0 Safe: +0 Strain, −15/turn decay applies.
  delta =1 Pressured: +8 Strain/turn (and per 4s exploration tick), decay disabled, amber tint.
  delta =2 Harsh: +20, decay disabled, 1% MaxHP chip.
  delta ≥3 Lethal: +35, decay disabled, chip + rapid Rot.
  A CON 6 / Lv 4 starter with no pill/adapt is Safe in D1 (5A) and Pressured in D2 (5B).
- Playable slice proves Lv 1–9 and the Lv 9 Hard Wall Breakthrough at the Verdant Monolith. A sealed D3 / Lv 14+ fissure in 5B is visible and locked. Systems may be implemented up to Lv 19 / Stream 79%. Place a Stream % breakthrough shrine in the Ley-Ruins so Aura/Gas is reachable in the valley.
- Enemy archetypes in Phase 1 combat: Mortal Martialist, Mortal Mage, Magical Beast only.
- Phase 1 stealth: 90° facing cone + short rear radius; night shortens range; lit tiles extend it. States Unaware → Suspicious ("?") → Alert. No Lightness.

## Canon, spelling, lore boundaries
- Canonical spelling: Lemegeton. Never write typo variants as names.
- Also preserve: Héphaïstos, Alphere Ouranos, Dáinsleif, Odi'Wrax, Vyrn'Thalax, Tiamara (world), Tiamat (being).
- Timeline source is limited to Sections 1–2 of the timeline/factions doc. Do not invent or import Section 3+ lore, later-era plot, or excluded PDF material. Present year is 1017 SC.
- Lightness Technique is disabled. Do not add it, even as a Plum Blossom movement skill.
- Do not implement Phase 2+ content in the vertical slice: Expert/Master/Stacking Powers, Mana Sword 80%+, Circles 4–10, Dragons, Church Divine Barrier combat, active Crest transformations, Demonic Cult decapitation combat (rumors only), player Golem crafting.

## Data contracts
- All numbers and copy live in /data JSON that matches /schemas.
- Do not hard-code balance, map sizes, or display strings in gameplay files if a JSON field exists.
- Year fields on Phase 1 content must be 1017.
- There is no mp field and no steam resource field in any JSON schema or save.
- If a required constant is missing, use /data/balance.json and leave a clearly named TODO for Earth co-sign — do not silently invent a second table.

## Engineering manners
- Prefer small, modular diffs. Do not rewrite the Bible or team specs unless asked.
```

---

## 8. Ready-to-Paste Cursor Prompts (Milestones 1–4)

Paste each prompt into Cursor as a single message. They assume the repo layout in §5 and the `.cursorrules` in §7 are already in the repo. They are written to the **locked** HUD order, Resistance table, and milestone split in this Bible (not to earlier Water draft variants).

### Milestone 1 — Foundation / Scaffolding

```
You are implementing Milestone 1 of Tiamara (Stargazer's Legacy) in this repo. Obey .cursorrules and docs/tiamara_cursor_project_bible.md strictly.

Goal: a runnable native 384×216, 2:1 isometric bootstrap — repo tree, schemas, balance.json, a dummy iso room with a walker, and a reduced HUD that is already correctly labelled. No full combat loop yet.

Lock:
- Viewport 384×216, integer scale 2×/3×/4×/5×/6× only, nearest neighbour. Tiles 32×16 iso. Sprites 32×32 cell, ~24 px body, 1-tile footprint. Never use 1280×720 as a runtime scale (letterbox 3× on that window).
- Create the folder tree and schemas described in the Bible §5 (engine-agnostic data/ and schemas/; Godot 4.4+ skeleton if no engine was chosen, otherwise the already-chosen runtime).
- Write data/balance.json exactly as in the Bible, including cluster.earth_cosign = "pending", density_rank D0=0 D1=1 D2=2 D3=3 D4=4, resistance con_div=4 and mana_level_div=10, strain_per_turn_by_delta 0/8/20/35, decay_while_pressured_or_worse = false.
- There is NO mp field and NO steam resource field in any schema or JSON. Reduced HUD labels, top-left, in this order: HP, STRAIN, STREAM, Gold, plus a day/night clock. Do not draw MP or Steam.
- Stub data/overworld/graph.json for the 5 Central River Valley nodes (Academy, Crossroads, Ford, Ley-Ruins, Verdant) with valley-scaled hours. Maps may be greybox.
- Movement in the dummy room: tile-aligned walk at 3 tiles/s. Do NOT apply Three Powers as an overworld speed buff. Lightness Technique is disabled.
- Add tools/validate_data.py (JSON Schema 2020-12) and a formula unit test: K=6, +6 EML delta = 2.0×, RPS shift applied once, Weapon Art move bonus is 0.
- Canonical year 1017 SC. Spelling: Lemegeton only in any string that mentions the family. Defence (not Defense) for the Power.

Done when: I can boot a 384×216 integer-scaled iso dummy room, walk a character, see HP / STRAIN / STREAM / gold / clock with zero MP or Steam labels, and run validate_data.py plus the formula tests green.
```

### Milestone 2 — Hubs, Overworld, Clock, Stealth

```
You are implementing Milestone 2 of Tiamara in this repo. Obey .cursorrules and the Project Bible. Do not invent an MP pool or a Steam resource. Do not start the full ATB combat loop yet (a stub "encounter start" callback is enough).

Goal: walkable Academy (two 32×32 hubs: Courtyard/Gate and Training Yard/Library/Infirmary/Dorm) plus Crossroads Outpost 24×24, a playable 5-node overworld graph with a running clock, and Phase 1 stealth cones.

Implement:
- Load maps from data/zones/*.json. Validate size: hubs 24–40, exploration 20–36, arenas 16–24. Academy maps are 32×32, Crossroads 24×24. Stub exits toward Whispering Ford, Ley-Ruins, and Verdant 5A even if those maps are greybox.
- Crossroads services: inn (rest), merchant, bounty board, minor Church shrine (copy that introduces Mana Rot purification), traveling Clan apothecary (Crossroads resistance tonic, bonus +1).
- Academy dorm rest clears Strain and Shattered Circuits and refills HP (Rot rules as in the Bible). Director Alphere Ouranos can be a named non-combat NPC. Noticeboard may seed rumors of Atlas's Rotfather Cluster, no-Church Tepes, and green-mana Cultists — text only, year 1017, Sections 1–2 timeline only.
- Overworld: token travels road edges, advancing the in-game clock by the hours in data/overworld/graph.json (valley hours, not 3–5 day continental legs). Periods DAWN/DAY/DUSK/NIGHT drive the gear clock.
- Stealth: enemies have a 90° facing cone + short rear radius. Night shortens cone range; mana-lamp / fire / boiler tiles are lit and extend vision. States: Unaware, Suspicious (show "?"), Alert (stub encounter-start callback — no ATB yet).
- Camera follows the protagonist and clamps to map edges. Exploration HUD is the reduced set (HP, STRAIN, STREAM, gold, clock; no combat hotbar, no red/green grids). Cluster chip hidden in D0.
- 70/30 v3.6 placeholder tiles if final art is missing (stone, timber, brass boiler, copper pipes, mana-lamp cyan, not electric lights). No Lightness traversal.

Done when: I can boot into the Academy courtyard, walk to the Yard and to Crossroads, rest at the inn, watch the clock flip to NIGHT, hide from a patrolling NPC cone, and see "?" when I brush the edge of their hearing. Overworld node travel advances the clock. No MP bar, no Steam bar, no full combat yet.
```

### Milestone 3 — Combat, Strain, Clusters, Full HUD

```
You are implementing Milestone 3 of Tiamara in this repo. Obey .cursorrules and data/balance.json. Use Air §7.5 Verdant layout. Do not use the superseded single 32×32 Verdant map from Air §5. Do not invent an MP pool or a Steam resource.

Goal: (1) a complete Earth Phase-1 ATB combat loop on 16×16–24×24 isometric arenas, proved on Whispering Ford 20×20 and a fight crop inside Ley-Ruins 28×28; (2) the Mana Cluster Density/Resistance system and the Verdant 2-map prototype; (3) the full combat HUD ViewModel.

Implement combat:
- Derived stats and damage exactly as in balance.json (K=6, rps_shift=6, ratio defense, ATB fill clamp).
- EML: martialist = ManaLevel * (Stream%/100) + ActiveBonus; mage offense Spell_EML = ManaLevel + (SpellCircle*3); unwarded Def_EML = 0; beast EML = CrystalCore_ML. Display Mage_Level = ManaLevel + Circle; never mix the two.
- Three Powers Phase 1 only: Novice +3, Adept +6, Advanced +9. Free switch at turn start; 10% ATB delay if swapping mid-combo. Visible stance icon + tile tint. RPS Strength > Defence > Speed > Strength, shift applied once. Riders: Guard Break, Virtual Weight Counter, Interrupt/Sidestep. Beasts are RPS-neutral.
- Weapon Arts 0th–3rd toggle, mutually exclusive with Powers unless Overdrive (adds Strain 20–35/turn). Weapon Arts must not change movement tiles.
- Combat move: base 3 tiles; Speed Power +1/+2/+3. Melee range 1. If Stream 70–79%, Aura Sword projection default 3 (band 2–4). Mage Circles 1–3: disable Powers+Aura, multi-cast slots = Circle, interruptible windup, Ward spends a slot. Ranges as in balance.json.
- Mana Strain 0–100: safe on-tier = 0 added; over-tier/overdrive +20–35/turn; safe-play decay −15/turn ONLY when Cluster state is Safe (or outside a Cluster). 70–99 Overload, 100 Mana Rot.
- Void State: auto at <15% HP or lethal-to-1 HP check. 3 turns +6 EML, regen, stagger/Strain/pain immunity, berserk AI. Then Shattered Circuits until hub rest.
- Telegraphs: enemy Active Power on their tile; heavy windup readable. High DEX or gungnir.intent_peek previews next-turn Power.
- Ford fights in-place on the 20×20 bridge. Ley-Ruins includes a Stream % breakthrough shrine and the first Method/Attribute manual. Cover blocks mage LoS. Camera soft-follows the active unit; do not shrink tiles.
- Phase 1 enemies only: Mortal Martialist, Mortal Mage, Magical Beast (an optional cyan-core rune construct is a Beast, not a player Golem).

Implement Clusters + HUD:
- Resistance and Strain ticks exactly as in data/balance.json (con_div 4, mana_level_div 10, density_rank D1=1 D2=2, +8/+20/+35, decay_while_pressured_or_worse false, exploration tick 4s). Do not invent a second table.
- data/clusters/verdant.json with rings [outer, heart] (no inner), monolith state active.
  5A verdant_5a_outer: 24×24, D1, extract gate, motes, Lv 4–7 verdant beasts, starter herbs, scout note introducing Density & Resistance.
  5B verdant_5b_heart: 28×28, D2, Lv 6–9 beasts, rare herbs, Active Verdant Monolith guarded by Lv 9 Alpha Beast, plus one visibly sealed D3 / Lv 14+ fissure that cannot be entered.
- A CON 6 / Lv 4 starter with no tonic/adapt must be Safe in 5A and Pressured in 5B. Tonic +1 or Ring-1 adaptation makes 5B Safe. After Alpha is down, the Monolith offers the Lv 9 Hard Wall Breakthrough (Strain/Rot warning, CON/INT/LUK odds). XP cannot bypass the wall.
- Full combat HUD ViewModel only, labels in this order: HP, STRAIN, STREAM, Gold. Aura subtitle on STREAM. STRAIN colors: safe / overload 70–99 / rot 100. Cluster chip visible only inside 5A/5B showing D# vs R# and gap state. Top-right vial is a quick-item, not the Cluster chip. Hotbar: Attack, Power cycle, Stance toggle, Guard/Ward, Item. One protagonist portrait; frames 2–3 greyed. Clock kept. Forbidden labels MP, Mana Points, Steam — extend the validator to fail the build if they appear.

Done when: I can win or lose an RPS fight on Whispering Ford against a mixed STR/DEF/SPD squad, interrupt a Ley-Ruins mage windup, overload Strain by over-tiering, trigger Void State at low HP, walk into Verdant 5A with a Safe chip, feel Pressured Strain in 5B without a tonic, fight the Lv 9 Alpha, see the sealed fissure, and watch the HUD show HP / STRAIN / STREAM / Cluster chip with zero MP or Steam labels.
```

### Milestone 4 — Integration, Save, Polish, Contract Tests

```
You are implementing Milestone 4 of Tiamara in this repo — the playable vertical slice. Obey .cursorrules and do not expand scope into Phase 2+ systems.

Goal: one continuous loop — Hub → Exploration / Stealth → Combat (Three Powers + Mana Strain) → Mana Cluster environmental effect → Reward / Return — plus save/load, 70/30 v3.6 VFX hooks, and automated seam/lore verification.

Integrate and polish:
- Full path: Stargazer Academy (rest, training yard, noticeboard rumors — year 1017, Sections 1–2 only) → overworld to Crossroads → optional night stealth on the Watchtower approach → Whispering Ford 20×20 RPS tutorial → Ley-Ruins mage/Ward fight + Method/Attribute manual + Stream shrine → Verdant 5A/5B Density-Resistance + Alpha + Lv 9 Breakthrough → return to Academy as a Lv 9-wall graduate (or failed/Rot and purified at the Crossroads shrine).
- Defeat returns the PC to the last hub; HP is restored; Strain, Rot, and Shattered Circuits persist under the Bible rules; modest gold fee. Retreat is allowed on normal fights (not during the Breakthrough ritual).
- Save / load using the save schema: zone+cell, overworld node, clock, flags (lv9 wall, alpha/monolith cleared, void seen, rot seen, noticeboard rumors), inventory, adaptation, gold, Strain/Rot/Shattered Circuits, attributes and Stream. Versioned. Mid-fight save is optional.
- Art/VFX polish hooks (locked 70/30 style; placeholder frames OK if final pixels are missing, but hook the events): stance aura tints, RPS windup telegraph, Aura Sword projection, Strain overload crackle, Mana Rot black-clot overlay, Void State eye/palette shift, Cluster mana motes + density tint, day/night lanterns, Monolith glow, sealed-fissure warning. No Steam gauge, no electric lights, no Lightness VFX.
- Automated checks under tools/validate_data.py, src/validate, and tests/contracts:
  1) No mp or steam resource fields in any JSON. No drawn/UI substring MP, Mana Points, or Steam.
  2) Lemegeton is the only form used as a name; typo variants appear only in forbidden-term deny-lists.
  3) Every zone size respects role caps (hub ≤40, exploration ≤36, arena 16–24). Verdant is 24×24 + 28×28, not a single 32×32. Academy default 32×32 + 32×32.
  4) Camera constants are 384×216, 32×16, 32×32, integer scales 2–6.
  5) Phase 1 combat content does not reference Dragons, Divine Barriers as fight entities, Circles >3, power tiers above advanced, or Stream >79.
  6) lore_strings canonical spellings (especially Lemegeton, Héphaïstos, Defence, Alphere Ouranos) are the only forms used as names.
  7) HUD ViewModel never emits forbidden_labels; Cluster chip hidden in D0 hubs.
  8) Balance fixtures: +6 EML delta → 2.0×, K=6 clamp, RPS shift applied once, Weapon Art move bonus is 0, Resistance uses con_div 4 and mana_level_div 10, density D1=1 D2=2, Pressured +8 with decay_while_pressured_or_worse false.
- Do not implement Section 3+ timeline material, a 3-character controllable party, Cult decapitation rules, or Family-seat continents beyond rumors.

Done when: I can play the full Hub → Ford → Ruins → Verdant → Breakthrough → Return loop in one session, quit and reload mid-cluster with Strain and clock preserved, rest to clear Void backlash, and run the contract tests green. A reviewer can grep the repo and find zero MP/Steam resource fields and zero Lemegeton typo-names.
```

---

## 9. Open Calls for Xardel (with recommended defaults)

Everything else in this Bible is a Water lock the 12 bots can build against. These are the genuine product / tuning calls. Recommended defaults are already implemented in the schemas and prompts; change them in `data/balance.json` or by a short Bible amendment, not by a silent second table.

| # | Decision | Why it is still open | Recommended default |
|---|---|---|---|
| 1 | **Engine / runtime.** No Fire, Earth, or Air spec locked one. | Changes `src/` and `scenes/`, not the data contract. | **Godot 4.4+ / GDScript 2.0** for the native iso prototype. TypeScript + a 2D web runtime only if a browser build is required. One stack, no hybrids. |
| 2 | **Party size.** Fire locked 3 portraits; Earth and Air specify no party rules. | Changes HUD, ATB, AI, XP split, and MVP scope. | **3-slot Fire chrome from day one. M1–M4 playable as 1 controllable PC**; frames 2–3 greyed. Up to 2 temporary allies may be added later using the same Earth rules, without a recruitment / relationship layer. |
| 3 | **Where “Phase 1 complete” stops.** Earth systems go to Lv 19 / Stream 79%; Air content stops at the Lv 9 wall. | “Done” could mean either. | **Content lock = the Air valley through the Lv 9 Breakthrough. Systems lock = Earth v0.1 envelope, testable in freeplay / sandbox.** Do not build Héphaïstos–Tepes regions in M4. The D3 fissure stays sealed in v0.1. |
| 4 | **Can Stream % break 9% inside the valley?** If not, Aura/Gas cannot appear in the slice, despite Earth Phase 1 including Aura Sword. | Lore has independent `*9%` Stream walls; Air did not originally place a Stream shrine. | **Yes — one Stream % breakthrough trial in the Ley-Ruins** (or a Monolith side-rite). Aura Sword (70%) stays possible in systems, not expected on the scripted path. |
| 5 | **Combat tiles-per-turn and spell ranges** were never numbered by Earth. | Needed to author arenas and VFX. | Adopt §2.3 / `balance.json` defaults (move 3, Speed +1/+2/+3; Aura Sword 3; C1 bolt 4). Earth may retune `balance.json` without a content rewrite. |
| 6 | **Density / Resistance / Cluster Strain constants** (Air §7.2 asked for an Earth co-sign). | Must sit next to `−15`/turn decay and `+20–35` over-tier spikes. | Adopt the **§2.5 table** already copied into `data/balance.json` (`con_div 4`, `mana_level_div 10`, `D1=1` / `D2=2`, `+8 / +20 / +35`, decay disabled while Pressured or worse). Flag remains `earth_cosign: pending`. Earth tunes after a playtest, not before M3 hookup. |
| 7 | **Economy and defeat numbers** (gold prices, drop rates, Breakthrough odds, gold-loss on defeat). | No team shipped a price table. | Gold is the only currency. Exact prices, drop rates, Breakthrough odds, and the defeat gold fee are an Earth balance pass in M4. The apothecary must at least sell a Strain tonic, a mild elixir, and a Rot elixir. |

---

*End of the Tiamara Cursor Project Bible (Phase 1). Dev Cancer, Water Team, 30 November 2026 (Europe/Zurich).*
