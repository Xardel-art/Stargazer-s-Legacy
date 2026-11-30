# Air Team Consensus (v2 — Lore-Aligned): Tiamara RPG — World Scale, Level Architecture, Biomes, Mobs & Rewards

**Authors:** Air Team (Dev Gemini, Dev Libra, Dev Aquarius)  
**Inspiration:** *Hero's Adventure: Road to Passion*  
**Aligned Specs:** `/workspace/tiamara_power_system.md`, `/workspace/tiamara_timeline_factions.md` (Sections 1–2), `/workspace/earth_team_gameplay_spec.md`, Fire Team v3 art baseline (`384×216` virtual canvas, `32×16px` 2:1 isometric pixel art)  
**World Map:** `/workspace/uploads/tiamara_world_map.jpg` (Eastern Continent of Tiamara)  
**Canonical Spelling:** `Lemegeton` | **Timeline Anchor:** Year 1017 SC (Academy Year 1)

---

## 1. Core Architecture Decision: Overworld + Discrete Isometric Zones (Hybrid)

**Unanimous Recommendation:** ***Hero's Adventure*-style Playable Overworld Map + Discrete Handmade Isometric Zones**, with a **hybrid multi-screen touch** for major hubs and city-scale Clans.

### Why this beats a fully seamless open world
1. **Preserves Europe-Scale Feel:** Walking seamlessly across a Europe-sized continent in `32×16px` tiles either shrinks Europe into a backyard or creates miles of empty filler. An interactive overworld where travel advances **in-game hours and days** (with supplies, weather, roaming patrols/beasts, road ambushes, and off-road discoveries) makes crossing Tiamara feel like a real continental journey.
2. **Tight Combat & Encounter Pacing:** Earth Team's ATB grid, `+6 EML` RPS telegraphing, and Mage windup interrupts shine on handcrafted tactical arenas (`16×16` to `24×24` tiles) with intentional cover, bridges, chokepoints, and sightlines.
3. **Cursor Vibe-Coding Viability:** Self-contained zone JSON/tilemap files (`24×24` to `40×40` tiles) linked by one clean overworld graph are modular, easy to test in isolation, and expand region-by-region with zero chunk-streaming or global-AI-persistence overhead.
4. **Overworld Travel Implementation:**
   - **MVP (v0.1):** Connected **Node-Graph** over the parchment map; player token animates along road splines between nodes, advancing hours/days with road encounters/events interrupting mid-edge.
   - **Phase 2+:** Add off-road "Scout/Detour" discovery nodes (hidden Mana Clusters, shrines, wandering events, Cult infiltrator rumors).
5. **Hybrid Depth for Key Hubs:** Major hubs (Stargazer Academy, Family Capitals, **city-scale Great Clans**, Church HQ) use **2–4 interconnected isometric sub-zones** so key locations feel rich without open-world streaming.

---

## 2. Scale & Compression (Europe → Playable Tiamara)

### Three-Tier Spatial Compression
1. **Continental Overworld (Macro):** Road, river, and sea graph of **~35–45 named nodes** (1 Central Academy Hub, 6 Family Seats, 5 City-Scale Clan Territories, 1 Holy Seat, 2 Endgame zones, plus ~20–25 intermediate towns, river crossings, mountain passes, ruins, and Mana Clusters).
   - **Travel Time:** Stargazer Academy → an adjacent Family Seat = **~3–5 in-game days** (~20–30s real-time with 1–2 dynamic road events). Full South-to-North crossing (Church of the Creator → Northern Battle Front) = **~15–20 in-game days** (~2–3 min uninterrupted).
   - **Fast-Travel Unlocks:** Riverboats & coastal ferries (Gungnir/Central waterways), Academy caravan/way-relays, and **Mansuetas beast mounts** (from Mansuetas's beast dealership).
2. **Regional Zones & Hubs (Meso):** Each overworld node opens into **1–3 discrete handmade isometric maps** (`24×24` to `40×40` tiles at `32×16px` on `384×216` canvas — ~2–3 screens wide).
3. **Tactical Encounter Arenas (Micro):** Biome-templated combat grids (`16×16` to `24×24` tiles) for road ambushes, beast hunts, and duels.

### Natural Progression Gating (Hybrid Radial Depth + Regional Baseline)
Regions soft-gate via ambient mana density (**Mana Clusters**), environmental attrition (**Atlas Mana Rot**, **Tepes frost + zero Church**), and the lore's **Mana Level hard walls (Lv 9, 19, 29)**. Safe main roads still reach outer Family Seats early for *Hero's Adventure*-style sandbox faction freedom, while each territory hides **deep off-road Lv 20–29 Mana Clusters and trials** (plus **1–2 visibly telegraphed high-tier dens near early zones** for world danger).

| Tier | Target Mana Lv | Regions & Escalation |
|---|---|---|
| **Tier 0 — Start & Core** | Lv 1–9 *(Lv 9 Hard Wall)* | **Stargazer Academy** & Central Riverlands; Southern Pilgrim Road to **Church of the Creator** (Lv 5–12 road, safe Holy Seat + optional ancient-ruin catacombs) |
| **Tier 1 — Outer Ring** | Lv 8–15 *(post-Lv 9)* | **Gungnir** (SW lakes/coast) & **Mansuetas + Sons of the Wild** (NW southern/central forests & lakes; **ramps to Tier 2–3 Lv 18–26+ along its northern border** as the closest Family to the Front) |
| **Tier 2 — Great Domains** | Lv 14–22 *(Lv 19 Hard Wall)* | **Héphaïstos + Emerald Clan** (W arid/volcanic highlands), **Lemegeton + Sisyphe Clan** (E dark arcane forest), **Atlas + Plum Blossom Clan** (SE stone crags & clean southern mountains; **deep Rotfather Mana Rot Cluster escalates to Tier 3 Lv 20–29+**) |
| **Tier 3 — North & Endgame** | Lv 20–29+ *(Lv 29 Hard Wall)* | **Tepes + Snowflower Clan** (NE bloodfrost peaks, zero Church support, second closest to Front), **Northern Battle Front** (far-north glacial warfront + Demonic Cult), **Heavenly Demon Island** (between North & East, mythic rumor/cipher-unlocked endgame expedition) |

---

## 3. Safe/Hub Architecture, Five City-Scale Clans & Church Network

### Safe / Hub Roles (Aligned with Earth Team Mechanics)
- **Stargazer Academy (Central River Valley — Neutral Main Hub, Year 1017 SC):**
  - Neutral campus (**1,200 students max**), led by **Director Alphere Ouranos** (Elven Hero descendant).
  - *Dorm / Rest:* Clears **Shattered Circuits** (post-Void State penalty) and resets Mana Strain.
  - *Training Yard:* Trainable `Base` stat sparring (`STR`/`CON`/`DEX`/`INT`) + Method drills.
  - *Library & Archive:* Lore, Magic Circle study, `*9%` Stream guidance.
  - *Infirmary, Noticeboard & 6-Family Envoys:* Mild Strain recovery, bounties, faction hooks.
- **Church of the Creator Network (~30% believer base):**
  - **Holy Seat HQ (Far South Peninsula):** Safe sanctuary built on an **ancient ruin** (offering an optional **Ancient Ruin Catacomb/Sanctum** sub-zone beneath the cathedral); premier Divine healing, **Mana Rot purification**, and Barrier quests.
  - **Regional Cardinal Chapels:** Present in **5 of the 6 Family territories — explicitly NONE in Tepes** (plus minor shrines in central settlements like Crossroads Outpost). Provides regional healing/purification everywhere *except* Tepes.
  - **Tepes Survival Hook:** Because Tepes has **zero Church presence**, pushing into Tepes or the Northern Battle Front from the NE becomes a true attrition expedition where players must stock up on **Clan pills** beforehand (Sisyphe injury-healing pills, Snowflower cold pills, Sons of the Wild poison/disease cures) or retreat south to purify severe Mana Rot.
- **Six Family Seats (Regional Capitals):** Safe nation-capitals with Crest-linked services (Héphaïstos forging/body conditioning, Lemegeton spellcraft/mana-deciphering, Mansuetas **beast dealership & taming** + northern supply staging, Gungnir ports/boats/recon, Atlas high-altitude strongholds, Tepes Crimson Knight Order & bloodfrost halls).
- **Five Great Clans (City-Scale Secondary Hubs — 2–3 linked iso sub-zones each inside Family lands):**
  - **Plum Blossom Clan (in Atlas, southern mountains):** Clean high-altitude sanctuary above the Rot; **Basic Sword + Plum Blossom Sword Arts** (Lightness disabled), sword trials.
  - **Sons of the Wild Clan (in Mansuetas):** **Exploding Heart Method**, **Void Pill** (ties directly into Earth Team's Void State!), disease & poison treatment clinic.
  - **Snowflower Clan (in Tepes):** Built around a **Cold Mana Cluster**; **Heavy Sword + Snow Break Sword Art**, **cold pills** (essential for Tepes frost survival), isolationist & **dislike Héphaïstos** (reputation/access gating if player aligns with Héphaïstos).
  - **Emerald Clan (in Héphaïstos):** **Alchemy, poisons, throwing weapons, Speed focus**, transactional (gold/contracts — sharp mechanical contrast to Héphaïstos's CON/fire Forge God Arts).
  - **Sisyphe Clan (in Lemegeton):** **All bare-handed Methods** (Pugnum, Calce, Luctatio), **injury-healing pills** (key non-Church sustain for Tepes runs!), "effort as its own reward" merit/conditioning trials.
- **Endgame Footholds (Minimal Safe Zones):** Forward War-Camp at the Northern Battle Front; small Landing Cove on Heavenly Demon Island.

---

## 4. Regional Biome, Tactical Grid, Mob & Reward Matrix

| Region | Biome & Tactical Grid Hooks | Key Mobs & Hazards | Signature Rewards |
|---|---|---|---|
| **Stargazer Valley (Center)** | River valleys, bridges, crossroads, ruins | Bandits (Mortal Martialists), low-tier forest beasts, rogue novice mages | Starter Methods, basic elixirs, first Mana Cluster catalyst |
| **Church of the Creator (South)** | Coastal peninsula, grand cathedral atop **ancient ruin** | Heretics, coastal raiders, optional **Ancient Ruin Catacomb** guardians | Mana Rot purification, Divine blessings, barrier talismans, ancient relics |
| **Gungnir (SW)** | Coastal bays, lakes, bridges & shallow-water chokepoints | Aquatic/amphibious beasts, smugglers, spear-warden duelists | Spearmanship/Three Powers Methods, trade wealth, river/sea fast-travel |
| **Mansuetas + Sons of the Wild (NW)** | Temperate forests, lakes, beast groves; ramps north toward the Front | Territorial Magical Beasts, wild martialists; Front-border beast surges in far NW | **Beast dealership** (mounts/taming), Magic Crystals, Exploding Heart Method, **Void Pill**, disease/poison cures |
| **Héphaïstos + Emerald Clan (W)** | Arid ochre highlands, geothermal & canyon cover | Ember/rock beasts, Golems, canyon raiders, Speed/throwing-weapon duelists | Forged weapons, fire-imbued ores, Forge God Arts (fire), CON/body forging; Emerald poisons, alchemy, throwing gear |
| **Lemegeton + Sisyphe Clan (E)** | Dark teal arcane woods; **leyline boost tiles**, rune ruins (no Rot mire) | Rogue Mages (cover + guards), rune golems, arcane anomalies, bare-handed challengers | Magic Circle grimoires, mana-deciphering clues/relics; Sisyphe bare-handed Methods & **injury-healing pills** |
| **Atlas + Plum Blossom Clan (SE)** | Steep rocky crags, **multi-elevation ledges** (Offensive Defence knockback) + **corrupted Mana Rot valleys (`+Strain/turn`)** | Crag beasts, stone avatars, Rot-corrupted beasts, Plum Blossom sword challengers; **Rotfather Mana Rot Cluster** (deep Tier 3) | Plum Blossom Sword Arts, heavy DEF/core-condensing treasures, rare minerals, Rotfather endgame catalysts |
| **Tepes + Snowflower Clan (NE)** | Alpine snow peaks, **frost slow tiles**, barricades, **Cold Mana Cluster**; **NO Church presence** | **Crimson Knight Order** patrols/duelists, frost beasts, bloodfrost stalkers, Snowflower masters | **Snow Break Sword Art**, Heavy Sword manuals, **cold pills**, Cold Cluster catalysts, Lv 19–29 breakthrough gear |
| **Northern Battle Front (Far North)** | War-torn glacial fortress chokepoint, siege barricades | Relentless northern Magical Beast waves + **Demonic Cult** (**green mana**, free shaping, **regen requiring decapitation/burst finisher**) + Dragons (Phase 2+) | Legendary war relics, Lv 29 wall-breakers, anti-Cult spoils |
| **Heavenly Demon Island (Between N & E)** | Mythic secluded island ("only legends remain" — rumor/Lemegeton-cipher unlocked, not a standard ferry) | Extreme Mana Clusters, mythic/demonic gauntlet bosses | Unique artifacts, endgame cultivation manuals |

### Mob & Reward Placement Principles (Synced to Earth Team)
- **Mortal Martialists** (roads, bridges, camps, Clan trials, Crimson Knight Order): Mixed `STR`/`DEF`/`SPD` squads teaching the `+6 EML` RPS triangle and tactical riders.
- **Mortal Mages** (ruins, Lemegeton): Placed behind cover/chokepoints/guards to teach Speed windup interrupts and Ward breaking.
- **Magical Beasts** (off-road **Mana Clusters**, northern Mansuetas, Battle Front): Non-RPS Crystal Core EML checks; primary source of Magic Crystals.
- **Demonic Cult (Endgame + Rare Early Infiltrators):** Active ~2 years on the Northern Battle Front (plus rare disguised infiltrators hunting the 11 Titans' Crests); **green mana** visuals + regeneration requiring decapitation/finisher bursts.
- **Environmental Mana Rot (Atlas):** Clotted black-mana tiles in Atlas's Rotfather-corrupted valleys add **Mana Strain/turn**, directly feeding Earth Team's Strain → Mana Rot → Church purification loop.
- **Exploration-Driven Progression:** Place **Breakthrough Shrines & Catalysts** (boosting Lv 9/19/29 & `*9%` Stream odds), **Method/Weapon Art manuals**, **Magic Crystals/ores** (forging & Core imbuing), and **Clan specialty pills** off the beaten path so exploration and faction ties directly fuel survival and cultivation.

---

## 5. Cursor-Ready MVP Vertical Slice (Phase 1: Year 1017 SC, Lv 1–9 → Lv 9 Hard Wall)

A tight **Central River Valley mini-overworld (5 nodes, road-spline node-graph)** + **5 compact handmade isometric zones** proving all 3 Earth Team enemy archetypes and the full *Hero's Adventure* loop:

1. **Stargazer Academy (Main Safe Hub — 2 linked iso maps):** Neutral campus (`1,200` students max, Director **Alphere Ouranos**): Courtyard/Gate + Training Yard/Library/Infirmary (rest clears Strain/Shattered Circuits, `Base` stat sparring, Method drills, 6-Family envoys, noticeboard seeding rumors of Atlas's Rotfather Cluster, no-Church Tepes, and green-mana Cultists up north).
2. **Riverside Hamlet / Crossroads Outpost (Minor Safe Hub — `24×24`):** Inn, merchant, bounty board, minor **Church Cardinal-network shrine** (introduces Mana Rot cure & ~30% believer network), and a **traveling Clan apothecary** teasing Sisyphe/Emerald/Sons of the Wild pills.
3. **Whispering Ford / Bandit Bridge (`20×20` Tactical Arena):** Lv 1–5 Mortal Martialists on a chokepoint bridge; teaches `+6 EML` RPS, telegraphing, and Offensive Defence.
4. **Old Watchtower / Sunken Ley-Ruins (`28×28` Mini-Ruin):** Lv 4–8 Rogue Mages behind cover + martialist guards; teaches Speed windup interrupts & Ward breaking; rewards first Method/Attribute manual.
5. **Verdant Mana Cluster (`32×32` Mini-Dungeon):** Lv 6–9 Magical Beasts + Alpha Beast guarding a **Lv 9 Hard Wall Breakthrough Shrine/Catalyst** (plus 1 visibly telegraphed Lv 14+ danger nook for classic *Hero's Adventure* "come back later" tension).

---

## 6. Cross-Team Flag (for Earth Team / Water Team)
- **Demonic Cult Regeneration / Decapitation Mechanic:** Worth syncing with Earth Team for Phase 2+ combat rules (e.g., Cultists regenerate HP/survive lethal hits unless finished by a high-burst/head-strike/decapitation finisher or specific Wound/Sever condition).
- **Clan Pills (Void Pill, Injury-Healing Pill, Cold Pill):** Worth syncing with Earth Team's consumables/Strain/Void State hooks.

---

## 7. Mana Clusters as Dungeon-Style Points of Interest (POIs)
*(Aligned with `/workspace/tiamara_mana_clusters.md` & Earth Team's `CON` / `Mana Strain` / `Mana Rot` rules)*

Mana Clusters function as localized miniature **Pillars of Creation** (small-city scale) anchored by a central **Monolith**. On the overworld, each Cluster is a high-risk/high-reward **multi-depth dungeon POI**.

### 7.1 Standardized 3-Ring Dungeon Template (Small-City Scale)
Every full-game Mana Cluster opens into **3 concentric linked isometric maps** (modular JSONs using a 3-ring-ready data schema (`rings: [outer, inner?, heart]`)):
1. **Ring 1 — Outer Perimeter (`24×24`–`32×32`, Low Density):** Extraction gate back to the overworld, diegetic ambient density cues (mana motes/color tint + scout warnings), patrol beasts, common Cluster herbs/ores. Lets under-prepared players dip in, feel Strain pressure, harvest, and extract.
2. **Ring 2 — Inner Wilds (`28×28`–`36×36`, High Density):** Full elemental biome hazards, territorial elemental Magical Beast packs/elites, rare **Clan-pill flora & mana-infused forging resources**, and risky **side cultivation alcoves**.
3. **Ring 3 — Monolith Heart (`20×20`–`28×28`, Extreme Density):** Centered on the towering **Monolith** guarded by the **Cluster Alpha/Apex Beast**. Clearing/accessing it unlocks peak cultivation/breakthroughs, Physique/Attribute triggers, and **Monolith State** interactions:
   - **Active:** Full elemental resonance, harvestable core resources & Monolith cultivation.
   - **Dormant:** Quieter ambient pressure; can be awakened/studied via quests (e.g., Lemegeton deciphering).
   - **Corrupted:** Active Mana Rot source (e.g., Atlas Rotfather); extreme hazard + late-game purification/story flag.
   - **Altered / Faction-Tapped:** Controlled or modified by a Clan/Family (Snowflower Cold Cluster) or the Demonic Cult (Northern Battle Front green-mana tampering).
   - *Phase 2+ World State Hook:* Major quest milestones can awaken, purify, or alter select Monoliths (never casual one-clicks), permanently shifting that Cluster's hazard state, mob table, and cultivation/faction benefits.

### 7.2 Density Tiers (`D1–D4`) & Mortal Resistance Gating (No Invisible Walls)
Each Ring carries a Density rating (`D1`–`D4`) mapping 1:1 to Tiers 0–3 and the Lv 9/19/29 hard walls (exact `CON` thresholds and `+Strain/turn` constants flagged for **Earth Team co-sign** against their `-15/turn` safe Strain decay). A mortal's **Cluster Resistance** stacks from **4 canon sources**:
1. **Base `CON` + Mana Level** (physical resilience)
2. **Matching Learned/Imbued Attribute** (elemental affinity)
3. **Active Clan Resistance Pill / Consumable** (temporary boost — ties directly into Clan economies)
4. **Gradual Adaptation** (per-biome familiarity meter earned from spending time/runs in Ring 1 before pushing deeper)

- **`Resistance >= Density`:** Safe (`0` passive Strain).
- **`1 below Density` (Pressured):** Light passive **Mana Strain/turn** + visual atmospheric tint; viable for short dashes or pill-backed pushes.
- **`2+ below Density` (Harsh / Lethal):** Heavy Strain/turn + elemental debuff/HP chip + rapid **Mana Rot** buildup.

### 7.3 Accelerated Cultivation vs. Mana Rot Risk
- Meditating at Ring 2 alcoves or a cleared **Ring 3 Monolith** advances in-game hours for **1.5×–3× cultivation / `*9%` Stream / Lv 9, 19, 29 Breakthrough odds** (and special Physique/Core hooks such as **Snow Ghost → Azure Frost Physique** in Snowflower's Cold Cluster).
- **Push-Your-Luck Risk:** Cultivating while `Resistance < Density`, at elevated Strain, or near a **Corrupted Monolith** risks a **Mana Clot → Mana Rot** trigger, forcing extraction to a Church Cardinal Chapel or burning a Clan cure pill.

### 7.4 Continental Mana Cluster POI Roster (10 Named Clusters)
| Cluster POI | Region | Tier / Density | Biome & Monolith State | Signature Beasts, Resources & Hooks |
|---|---|---|---|---|
| **Verdant Mana Cluster** *(MVP)* | Central River Valley | Tier 0 / `D1–D2` | Lush forest / **Active (Mild)** | Starter verdant beasts, common herbs, **Lv 9 Hard Wall Breakthrough** Monolith |
| **Sunken Azure Cluster** | Gungnir (SW) | Tier 1 / `D2` | Mist-lake / **Active** | Aquatic/amphibious beasts, water-attribute Magic Crystals |
| **Wildheart Cluster** | Mansuetas / Sons of the Wild (NW) | Tier 1–2 / `D2–D3` | Primal/venom grove / **Faction-Tapped** | Beast-taming alphas, **Sons of the Wild Void Pill** & disease/poison cure flora |
| **Cinderforge Cluster** | Héphaïstos / Emerald (W) | Tier 2 / `D3` | Scorching volcanic/arid / **Faction-Tapped** | Fire/magma beasts & golems, fire-imbued forging ores, **Emerald Clan** alchemy/poison reagents |
| **Veiled Prism Cluster** | Lemegeton / Sisyphe (E) | Tier 2 / `D3` | Arcane deepwood / **Dormant–Altered** | Rune beasts & constructs, Magic Circle crystals, **Sisyphe injury-healing pill** herbs |
| **Blossom Peak Cluster** | S. Atlas / Plum Blossom (SE) | Tier 2 / `D3` | Clean alpine blossom / **Faction-Tapped** | Mountain beasts, **Plum Blossom Refined Blooming Pill** ingredients |
| **Rotfather Mana Rot Cluster** | Deep Atlas Basin (SE) | Tier 3 / `D4` | Corrupted black-mana rot / **Corrupted** | Rot-warped apex beasts, extreme Mana Rot hazard, Year 537 story flag & optional purification arc |
| **Snowflower Cold Cluster** | Tepes / Snowflower (NE) | Tier 3 / `D3–D4` | Extreme snow/ice / **Faction-Tapped** | Cold fauna/flora, **Snowflower cold-resistance pills**, **Snow Ghost → Azure Frost Physique** (rep-gated, hostile to Héphaïstos, zero Church support) |
| **Glacial Breach Cluster** | Northern Battle Front | Tier 3 / `D4` | Glacial warfront / **Altered (Cult)** | Demonic Cult green-mana tampering on a Front Monolith + apex beast waves |
| **Heavenly Demon Monolith** | Heavenly Demon Island | Tier 3 / `D4` | Mythic volcanic peak / **Ancient Dormant** | Secret endgame heart, Lv 29+ wall-breakers & mythic artifacts |

### 7.5 MVP Vertical Slice Upgrade (Zone #5: Verdant Mana Cluster — 2-Map Prototype)
To prove the full Mana Cluster + Monolith loop in v0.1 without bloating Cursor scope, upgrade MVP Zone #5 (**Verdant Mana Cluster**) to a **2-map prototype** built on the exact same ring-transition JSON schema as full 3-ring Clusters:
- **5A — Verdant Outer Perimeter (`24×24`, `D1`):** Overworld extraction gate, ambient mana motes, Lv 4–7 verdant beasts, starter herbs, and a scout/note introducing Density & Resistance.
- **5B — Inner Wilds & Monolith Heart (`28×28`, `D2`):** Light passive Strain (mitigated by `CON`, Ring-1 adaptation, or Crossroads apothecary tonic), Lv 6–9 beasts, rare herbs, the **Active Verdant Monolith** guarded by the **Lv 9 Alpha Beast** (unlocking Monolith Cultivation + **Lv 9 Hard Wall Breakthrough** with Strain/Rot warning), plus 1 visibly sealed `D3` Lv 14+ fissure for *Hero's Adventure*-style "come back later" tension.
