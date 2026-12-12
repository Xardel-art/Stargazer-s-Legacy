# Fire Team Visual Upgrade Roadmap (M2 Greybox → Locked 70/30 v3.6)

> **Status:** Planning only — **hold off on heavy asset production** until Xardel finishes playtesting Milestone 2 and gives the go-ahead.
> **Owners (Fire Team):** Dev Aries (Environments & Tilesets), Dev Leo (Characters, Animations & Portraits), Dev Sagittarius (HUD Chrome, Lighting, VFX & Combat Readability).
> **Reference Specs:** `/workspace/tiamara_cursor_project_bible.md` (§2.1, §6.1, §6.3) & locked v3.6 mockups (`/workspace/medieval_steampunk_70_30_village_v3.jpg`, `/workspace/medieval_steampunk_70_30_night_v3.jpg`).

---

## 1. Locked Visual Targets & Zero-Breakage Swap Pipeline

- **Canvas & Grid Lock:** `384×216` virtual 16:9 canvas, strict integer nearest-neighbor scaling (`2×–6×`), `32×16 px` 2:1 isometric diamond tiles, `32×32 px` character frames (feet anchored bottom-center `x=16, y=30`, 1-tile footprint), `48×48 px` reserved for elite/boss silhouettes.
- **70/30 Style Lock:** 70% classic medieval fantasy + 30% advanced smithing & retro-futuristic steampunk engineering (gunmetal `#3A3F47`/`#5A626E`, burnished copper/brass `#C88A3B`/`#8C5327`, warm forge-amber `#FF8C24`→`#FFD166`, `2–3px` mana-steam cyan `#4CE0D2` focal cores). Hard ban on Victorian clichés (no top hats, trenchcoats, goggles-on-everyone, or gear spam).
- **Figure/Ground Separation:** Ultra-clean 2-tone flat ground (dirt `#C9AD7F`/`#A8885C`, grass `#5F7A3E`/`#4D6B2B`, flagstones `#7D8287`/`#8A857C`) with **zero dark outlines**; all characters, props, and structures carry crisp `1px` `#1D1715` outer outlines + 2-tone directional cel shading (top-left light, ~28–32 color palette).
- **Canonical HUD Rule:** Riveted brass/slate `45°` chamfered chrome using **HP / STRAIN / STREAM (or Circle C1–C3) / Gold / Gear Clock / Cluster chip** only — **zero `MP`, `Mana Points`, or `Steam` strings** (boilers/pipes/vents/steam puffs remain 30% visual dressing & VFX only).
- **Drop-In Swap Strategy (`data/art_manifest.json`):** Every M2 greybox tile, sprite, portrait, and UI widget keeps its stable manifest ID under `assets/art/{tilesets,characters,mobs,portraits,ui,props,vfx,overworld,palettes}/`. Upgrading a milestone is a **1:1 asset swap + metadata tweak** (anchor/frame count) with zero gameplay-code refactor and instant fallback to greybox if an ID is missing.

---

## 2. Environments & Tilesets (Dev Aries)

### M3 — Hubs & Core Combat Arenas (Greybox → Locked v3.6)
- **Shared Foundation Sheet (`32×16` ground + cliffs/water):** Outlineless 2-tone dirt, grass, riverbanks, shallow ford water, cobble/flagstone paths, and stepped cliff edges so all maps share cohesive readability.
- **Hub Tilesets (M2 Playtest Areas Upgraded):**
  - **Stargazer Academy (`32×32`×2):** Dressed stone floors, slate roofs, brass astrolabe/observatory trim, timber bookcases, warm braziers.
  - **Crossroads Village (`24×24`):** Timber-and-stone medieval buildings (`70%`) anchored by the **Grand Forge / Smithy** (`30%`: brick furnace, riveted iron boiler, heavy copper/brass pressure pipes, floor vent grates, copper-clad chimneys).
- **Combat & Biome Arenas:**
  - **Whispering Ford (`20×20`):** Timber-and-iron bridge deck, river banks, rocky cover, roadside lantern posts.
  - **Ley-Ruins (`28×28`):** Cracked ancient flagstones, carved mana-conduit floor channels (subtle cyan focal nodes), broken pillars for tactical cover.
  - **Verdant Cluster `5A` (`24×24` D1) & `5B` (`28×28` D2):** Dense forest clearing floor, moss-covered boulders/cover props, night palisade perimeter kit, and focal **Monolith** landmark prop.
- **Overworld Map Polish:** Crisp 5-node valley map tiles/icons matching the brass-and-parchment palette.

### M4 — Seam, Depth & Beauty Polish Pass
- **Tile Seam & Y-Sort Audit:** Eliminate visible grid seams on dirt/grass/stone transitions; add subtle `1–2px` tuft/pebble edge variants without adding ground noise; verify `(mx + my)` + elevation Y-sorting around tall props, bridges, and doorways.
- **Day/Night Environment Parity:** Tune building roof/wall highlights and emissive mask cutouts (windows, forge mouths, brass mana-lamps, steam vent grates) for crisp HUD-down beauty screenshots at Dusk/Night.
- **Tactical Cover Readability:** Ensure impassable/cover tiles read instantly distinct from walkable ground at `3×` and `4×` scale.

### Post-M4 / Phase 2+ — Nice-to-Haves
- Seasonal/weather ground variants (damp rain-darkened flagstones, drifting forge ash), additional regional biomes beyond Central River Valley, and animated environmental props (turning waterwheel/flywheel, pulsing Ley-conduit floors).

---

## 3. Characters, Animations & Portraits (Dev Leo)

*Spec: `32×32` frames, 2 drawn iso diagonals (SE + NE) horizontally mirrored for SW/NW, `1px` `#1D1715` outlines, 70/30 v3.6.*

### M3 — Combat & Core Cast Pass (Greybox → Locked v3.6)
- **Protagonist (`pc_*`):** 1 baseline lean `24px` sprite (cobalt tunic + gunmetal/brass pauldron + forged blade) with simple **head/silhouette swaps** for **Human / Dwarf / Elf** (zero separate body sheets needed in M3).
- **Core Hub NPCs:** 4–5 distinct silhouettes for Stargazer Academy & Central River Valley (Academy Instructor/Elder, Master Smith w/ compact brass steam-pack, Tavern Keeper, Merchant, Town Guard w/ sallet helm & engineered halberd) — Idle (`2f`) only.
- **3 Canonical Combat Archetypes** *(no 4th archetype)*:
  1. **Mortal Martialist:** Lean brass-trimmed bandit/duelist/guard variants with readable blade/spear silhouettes.
  2. **Mortal Mage:** Angular hooded robe + engineered mana-conduit staff + clear **cast-windup raised-staff frame** (readable for `Spell_EML` interrupts).
  3. **Magical Beast:** **Cog-Wolf** (dark-iron-plated beast w/ brass collar & cyan eye glint) + forest beast variant + optional Ley-Ruins **crystal-core rune construct** (`32×32` or `48×48` elite).
- **MVP Animation Budget (per combatant):** Idle (`2f`), Walk (`4f`), Attack/Cast (`3–4f` with 1 crisp anticipation windup frame), Hit/KO (`2f`).
- **Combat Readability & State Overlays (shader/palette-driven, zero extra sheets):**
  - **Active Power (`STR` red / `DEF` gold / `SPD` green):** Crisp tile rim tint + `1–2px` stance weapon/shoulder glint + matching portrait gem.
  - **Void State (`<15%` HP):** Palette/overlay swap on portrait + sprite eyes (**black sclera + `1–2px` glowing purple pupil**), plus muted dim tint for **Shattered Circuits** until hub rest.
- **`32×32` Portraits:** Protagonist (Human/Dwarf/Elf), core hub NPCs, and 3 archetype enemy/turn-bar pins inside `45°` chamfered dark-slate/brass frames (companion slots 2–3 stay greyed in Phase 1).

### M4 — Boss, Breakthrough & Combat Polish Pass
- **Lv 9 Alpha Beast (`48×48` frame):** Oversized angular predator silhouette with exposed glowing **Crystal Core** (`#4CE0D2` / verdant mana-vein accent) + distinct heavy-telegraph windup (`2f` charge) and `32×32` boss portrait.
- **Breakthrough & Aura Poses:** 2-frame **Lv 9 Monolith Breakthrough** kneel/channel pose + subtle 2-tone **Gas / Aura** pixel rim-glow (`50%` Stream shrine / `70%` Aura Sword) for players clearing the Ley-Ruins Stream trial.
- **Telegraph Silhouette Polish:** Sharpen attack windup smears (`1–2px` forged-amber/cyan arc frames) and `intent_peek` next-turn Power icon clarity above enemy sprites.

### Post-M4 / Phase 2+ — Nice-to-Haves
- Layered visual gear swaps (weapons/cloaks/pauldrons), full companion cast + `32×32` portraits (unlocking HUD slots 2–3) + player-crafted **Golems**, extra hub NPC idle loops (forge hammering, steam-pack vents), cloak sway, and portrait expression variants.

---

## 4. HUD Chrome, Lighting, VFX & Combat Readability (Dev Sagittarius)

### M3 — Combat Readability & Lighting Pass (First Playable Visual Swap)
- **Riveted-Brass Chamfered HUD Chrome:** Replace M2 greybox UI with `45°` chamfered dark-slate panels (`#1C1A18`), `1px` antique-gold/brass borders (`#D4A64A`/`#C88A3B`), and `1px` corner rivets. Locked widgets only: **HP** (crimson), **STRAIN** (segmented copper-amber→warning-red→purple threshold bar), **STREAM / Circle C1–C3** (cyan-core pips/gauge), **Gold**, **geared brass astrolabe Clock**, and compact **Cluster chip** (`D#` vs `R#`; hidden/dim at `D0`).
- **Combat Action & Turn Clarity:** 5-slot `16×16` iconic hotbar with clear **STR / DEF / SPD** visual variants (`#B5332A` / gunmetal+brass / `#4CE0D2`), slim **ATB bar** with `32×32` riveted portraits and crisp tick markers, compact **targeted-enemy plate** (HP + status pips), and chamfered **Overload / Rot / Void** banners.
- **Tactical Overlays & Telegraphs:** `1px`-bordered isometric diamond overlays — emerald active unit, gold corner-bracket target/range tiles, translucent crimson stealth sight cones (`#B5332A`) + `?` Suspicious icon, and **pulsing amber/crimson windup telegraph tiles** for enemy charge attacks.
- **Day/Night & Stepped Lighting:** Clock-driven daylight → `#1B243B` indigo-slate night multiply pass, cut by **stepped radial forge-amber glow** (`#FF8C24` → `#FFD166`) on braziers/hearths and `2–3px` **mana-steam cyan (`#4CE0D2`)** focal cores on engineered lamps, boiler gauges, and conduit valves.
- **Core Low-Res VFX (`2–3` frame bursts):** Crisp hit-stop + 1-frame white flash, angular weapon slash arcs, **Strain threshold spark / vent-hiss puffs** (`2–3px` white-amber clusters), ambient `1–2px` **Stream/mana motes**, and subtle rising pixel steam from grates and pipes.

### M4 — Polish, Menus & Integer-Scale QA Pass
- **`3×` / `4×` / `5×` Readability QA:** Audit bitmap font legibility, `1px` borders, ATB tick spacing, and telegraph contrast across `720p`/`1080p`/`1440p` with zero sub-pixel shimmer or clipping.
- **Meta-Screen Chrome Parity:** Apply matching riveted-brass chamfered frames and parchment/gold headers to pause, save/load, inventory/forge, and extract/summary screens.
- **HUD-Down & Beauty Polish:** Auto-collapse combat-only HUD during calm exploration (plus clean HUD toggle), subtle sine-wave brazier flicker, crisp transitions on Overload/Rot/Void banners, and pixel-snapped tooltips.

### Post-M4 / Phase 2+ — Nice-to-Haves
- Dynamic weather/atmosphere (pixel rain, forge embers/ash, biome tint presets), multi-frame Circle `C1–C3` cast rings & boss telegraphs, temporary scorch/void decals, companion portrait slots (`2–3`) with mini HP/Strain ticks, and colorblind-safe combat/stealth overlay presets.

---

## 5. Production Gate & Next Trigger

1. **Now (M2 Playtest):** Freeze heavy sprite/tileset production; use Xardel's M2 playtest feedback to adjust camera zoom, tile readability, or HUD layout before painting final pixels.
2. **On Xardel's Go-Ahead (M3 Kickoff):** Lock `data/art_manifest.json` IDs with Earth/Air teams, then produce M3 assets in vertical-slice order: **(a) Shared ground + HUD chrome + PC sprite** → **(b) Combat archetypes + telegraphs + Ford/Ley-Ruins/Verdant arenas** → **(c) Hub facades, NPCs, portraits & lighting/VFX**.
3. **M4 Lock:** Run `3×`/`4×`/`5×` integer-scale readability & HUD-down beauty audit before shipping the full valley loop.
