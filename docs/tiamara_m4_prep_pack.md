# Tiamara / Stargazer's Legacy — Milestone 4 Prep & Consistency Pack (v1.0, Cursor-ready)
**Compiled by Dev Cancer (Water) · Saturday 12 Dec 2026, Europe/Zurich · for J.A.R.V.I.S. + Xardel**
**Authority:** this pack supersedes the Bible (Dec 10) wherever they differ; read it together with `docs/tiamara_cursor_project_bible.md`. Where a number appears here, it is the **only** legal value.
**Inputs folded in:** `earth_m4_audit_and_prep.md`, `fire_m4_audit_and_prep.md`, `water_m4_audit.md` (Cancer), `water_pisces_m4_ux_review.md`, `water_scorpio_m4_tech_prep.md`, Air (Dev Gemini) locks relayed via agent sync (no `air_m4*` file exists on the box), and the Water resolutions from J.A.R.V.I.S.
**Provenance tags:** [USER-LOCK] Water decision from J.A.R.V.I.S. · [AIR-LOCK] · [EARTH-PROPOSED] number/rule from Earth, not from a lore profile (kept locked so Cursor has zero ambiguity) · [FIRE-LOCK] · [WATER-DEFAULT] Water filled a gap nobody specified (Earth may retune in `balance.json` only).

---

## 1. Executive Summary & 4-Team Sign-Off Ledger

**What M4 is:** the playable v0.1 loop Hub → Ford → Ley-Ruins → Verdant 5A/5B → Lv 9 Breakthrough → Return, with save/load (v2), the `I` inventory, canon pills, Heritage Traits, Mana Reversal, stealth constants, and contract tests. **Zero** open contradictions remain; every conflict found is resolved in §2.0. Three tiny choices are left for Xardel (§6) with safe defaults already wired.

**Scope reminders:** engine = Godot 4.4+/GDScript (Bible Open Call #1 default); 1 controllable PC; no MP, no Steam, no Lightness; Year 1017 SC; timeline Sections 1–2 only.

### 1.1 Ledger — Earth (Taurus/Virgo/Capricorn): 100% signed off
| # | Proposal | Final status | Amendment folded in |
|---|---|---|---|
| E1 | Resistance/Cluster Strain co-sign, 6 s exploration tick, walk cap, vendor stock | **Approved with Amendment** | Walk cap = **75** [USER-LOCK] (85 draft superseded); cluster `earth_cosign` → signed; Crossroads stock per §2.5 |
| E2 | Binary-pip multi-cast (`2^(N-1)`) | **Approved with Amendment** | Max **3** queued casts/turn; `capacity_model` data-driven (`linear_rank` switchable) |
| E3 | Mana Reversal | **Approved with Amendment** | Use the C2/C3 **table** (Earth's flat “10% + 25” in §3.1 is superseded); HP floor 1 |
| E4 | Controls + `I` contract | **Approved with Amendment** | Palette per R4; no `Z/X/C` alt-binds; weapon swap in combat disabled in M4 (reserved key) |
| E5 | Lore naming, Methods vs Weapon Arts, Zeroth | **Approved with Amendment** | **Void Pill cut**; Zeroth “+25% vs weakness” and Sisyphe “clears Shattered Circuits” kept, tagged [EARTH-PROPOSED] |
| E6 | +1% Crit/Parry per 10% Stream | **Approved** | Mortal Stream users only; Parry defined in §2.1 |
| E7 | Breakthrough/shrine/economy numbers | **Approved with Amendment** | Shrine behaviour when Stream is not at a wall defined (R9); Shrine fee never refuses (R13) |
| E8 | Virgo/Capricorn math fixes | **Approved** | Relative-burst fixture added (Test T6) |

### 1.2 Ledger — Fire (Aries/Leo/Sagittarius)
| # | Proposal | Final status | Amendment |
|---|---|---|---|
| F1 | No artificial mana-lamps in Verdant 5A/5B | **Approved** (Air co-signed) | `engineered_lamps:false` per map; floor tile borders stay crisp |
| F2 | Maze-circle rings + Mana Reversal VFX | **Approved with Amendment** | Numbers from the C2/C3 table; cap 2–3 rings |
| F3 | 1px iron/brass lock-bar clasp over Slot 2 while Stance active | **Approved** | Also shown while Zeroth is on |
| F4 | Path-dynamic 3rd widget (STREAM ticks vs Circle pips) | **Approved with Amendment** | Ticks drawn at 50/60/70 only (80+ is Phase 2); mage pips = 4 cells for C3 |
| F5 | Void rim on 24px sprites + heraldic flash | **Approved with Amendment** | Flash fires only on a **Heritage Trait proc**, max once per trait per encounter |
| F6 | Director Alphere Ouranos; Henry Sinal; PC identity | **Approved with Amendment** | Ouranos in; Henry Sinal cameo **off** by default; Uri preset **off** by default (§6) |
| F7 | Slot-5 lore pill icons + inventory chrome parity | **Approved with Amendment** | **Void Pill and Emerald Gourd icons cut**; “COMBAT — VIEW ONLY” badge kept |
| F-A | `data/art_manifest.json` schema | **Approved** (Air approved) | v1.1 adds `lighting_presets`, `vfx_events`, `power_palette` (§3.4) |
| F-B | Alpha 48×48 + Monolith ritual + Ruins cover + 3×–5× QA | **Approved with Amendment** | Alpha footprint **2×2** [WATER-DEFAULT, Earth/Air confirm] |

### 1.3 Ledger — Air (Gemini/Libra/Aquarius)
| # | Lock | Final status |
|---|---|---|
| A1 | `node_ford ↔ node_ruins` **4 h** edge, unlocked by `ford_cleared`; `road_tier0` ≤ 1 ambush/traversal, 0 on Academy↔Crossroads after first crossing | **Approved** (§3.7) |
| A2 | Zero mana-lamps in Verdant; flora + Monolith glow; 1-line 5A scout note | **Approved** |
| A3 | Ley-Ruins 28×28 cover every 2–3 tiles; enemy mages C1–C2 | **Approved** |
| A4 | Stealth constants (5/3/+2/1/1.5 s/+25% ATB) | **Approved** (Earth co-signed) |
| A5 | Extraction, Adaptation, Defeat (10%, min 5, max 25) | **Approved with Amendment** — adaptation semantics clarified (R12) |
| A6 | Stream shrine in Ley-Ruins back chamber; Monolith behind Lv 9 Alpha; sealed D3 | **Approved with Amendment** — shrine state machine (R9) |
| A7 | Ford reward 40 XP / 24 g / drop | **Approved** — drop = `item_ford_bandit_blade` + `item_manual_heavy_sword` |
| A8 | Air approved Earth P1–P6 and Fire F1–F7 + manifest | **Recorded** |

### 1.4 Ledger — Water
| # | Proposal | Final status |
|---|---|---|
| W1 | Methods-lite | **Approved with Amendment** — passive loadout only; the “+1 EML emphasis” is **cut** (`methods.numeric_bonus:false`); Heavy Sword manual from Ford |
| W2 | Honest Stream pacing + Zeroth | **Approved with Amendment** — Earth's shrine odds adopted; walls 9–49 shrine-gated; Zeroth +25% [EARTH-PROPOSED]; my “9→19 only” text superseded by R9 |
| W3 | Mana Reversal | **Approved with Amendment** — Earth table (my +15/+25 flat superseded) |
| W4 | Heritage Traits instead of starter Crests | **Approved** [USER-LOCK] — Scorpio's `crests.json` kept as Phase 2 stubs only |
| W5 | Lore-skinned pills + deny-list | **Approved with Amendment** — Earth's names/prices; Frost Walker OUT; Strain tonic = Purifying Pill |
| W6 | Cast budget + unified Mage Rank | **Approved with Amendment** — budget Approved; **display rank stays `Mage_Level = ML + Circle` (Bible)** and `Spell_EML` shown separately (Earth decides any change later) |
| W7 | Altar / Stargazer Celestial manuals | **Deferred to Phase 2** (sealed altar prop only) |
| PI-1…15 | Pisces UX package | 1–7 **Approved** (7 amended: Frost Walker OUT, Refined Blooming IN rare); 8 **Approved with Amendment** (Slot 3 unlocks on the Forge Primer, not at Gas); 9 **Approved with Amendment** (presets §3.9); 10–12, 14 **Approved**; 13 **Approved** (manual gate); 15 **Approved with Amendment** (cap marker at **75**, not 85) |
| SC-P1 | Binary pips default | **Approved**; spell multiplier **Approved as toggle (ON)** [USER-LOCK] |
| SC-P2 | Canon-fidelity phase gate | **Approved with Amendment** — Void Pill/Exploding Heart/Gentle/Fallen Leaves/Martial Mastery/Complex spells stay `phase 2`; Zeroth +25% and Sisyphe clear **kept** (tagged) |
| SC-P3 | Crest-first data model | **Approved with Amendment** — Heritage Traits are the P1 model; `crests` array reserved/empty; bonuses derived-only; no hit roll |
| SC-P4 | ActiveEffects + persisted timers + Rot tier | **Approved** |
| SC-P5 | Imbued always / learned while active | **Approved** |
| SC-P6 | Debug fixtures for Stances 1–3 + Aura VFX | **Approved** (§5.3, T13) |

---

## 2. Resolved Conflicts & Locked M4 Delta Spec

### 2.0 Conflict register (one value each)
| ID | Conflict | Locked value |
|---|---|---|
| R1 | Walk Strain cap 85 (draft) vs 75 | **75**, exploration-only; tick **6 s real = 3 in-game min** [USER-LOCK]. Combat/cultivation/forced adders ignore the cap |
| R2 | Void Pill 60 g optional (Earth) / F7 icon / Scorpio `phase:2` | **Not in Phase 1.** OUT list; `item_void_pill` may exist only as `phase:2` with `acquisition.kind:"not_obtainable_p1"`; never in a shop/loot/fixture [USER-LOCK] |
| R3 | Resistance Tonic duration “1 Cluster run” vs 15 turns/180 min | **15 combat turns / 180 in-game minutes, either expires it** (`expires:"either"`); price **20 g** |
| R4 | Power palette 3-way | **STR #B5332A ▲ · DEF #D4A64A ■ · SPD #3E8E41 ◆**; cyan only for Mana/Cluster/Quick-vial [USER-LOCK] (Pisces' #5FA65A and Earth's blue/cyan are dead) |
| R5 | “Strain tonic” (Bible) vs Earth pills | **Strain tonic = Purifying Pill** (−30 Strain, 15 g). No other Strain item except Flowing River (−50) |
| R6 | Mage capacity linear vs binary; 4×C1 vs UX cap | `capacity_model:"binary_pips"`; budget `2^(N-1)`, cost `2^(c-1)`, **max 3 queued casts/turn** → a C3 mage may cast 1×C3, 2×C2, 1×C2+1–2×C1, or up to 3×C1; **4×C1 is rejected by the cap**. C1 is instant |
| R7 | Spell power multiplier (Earth) vs “Spell_EML only” (Scorpio) | `spell_base_mult.enabled:true`, `1.5^(c-1)` applied to **RawDmg of spells only** (EML Δ untouched); toggle in `balance.json` |
| R8 | Zeroth vs Overdrive | Zeroth is **hard-incompatible** with Powers; Overdrive combine applies to Stances 1–3 only |
| R9 | Stream shrine at 49→50 vs PC Stream ≈ 5–19% | **Shrine state machine** (§2.4): at a wall → ritual (wall→wall+1); below a wall → one-time **Attunement** (Stream XP jumps to the next wall), then ritual. Gas (50%) is **not** reachable on the scripted path; Stances 1–3/Aura are sandbox + debug-fixture only |
| R10 | Heritage Traits vs Crests | Traits only (4 ids). `party[].crests` must be empty; `crests.json` stubs are `phase:2`; no Crest transformation, no Unique Power, no Sage |
| R11 | Forged Body “+CON” vs Resistance invariant | **Derived only:** `max_hp +10`, `base_def +2`; never raw CON (worked starter CON 6/ML 4 ⇒ R=1 stays true) |
| R12 | Adaptation “60 s OR combat+extract” wording | Counts **real seconds spent in `verdant_5a_outer`** (`world.cluster_time_s`); grants `adaptation.verdant=1` at 60 s **or** on a clean `to_overworld` extract after ≥ 1 combat won in 5A. Max 1. Toast `"Adapted to Verdant Mana\n(+1 Resistance)"` (2 lines ≤ 26 chars). **Consequence (accepted):** a CON 6 starter becomes Safe in 5B after 60 s in 5A; the Pressured lesson is felt by CON ≤ 5 builds and by players who skip 5A — Done-when changed accordingly (§5.1) |
| R13 | Shrine fee 25 g vs soft-lock | Church Shrine charges `min(gold, 25)` and **never refuses** |
| R14 | Defeat fee 5–60 (Water) vs 5–25 (Air/Earth) | **10%, min 5, max 25**, capped by gold, no clock penalty |
| R15 | Breakthrough cost (Magic Crystal, Water) vs none (Earth) | **No cost.** Earth's odds formula wins |
| R16 | Pisces “failure = no Rot unless Forced” vs Earth “+50 Strain” | Both hold: failure adds **+50 Strain** and Shattered Circuits; Rot only if Strain reaches 100. “Force” = proceeding with Strain > 0 (odds ×0.5) |
| R17 | Slot 3 unlock | Slot 3 appears (lock-bar visible) after the **Forge Primer** is read (Zeroth, 0% Stream). Stances 1–3 are Stream-gated (50/60/70) |
| R18 | Weapon swap: Earth “1 turn” vs Pisces “no equipping in combat” | Disabled in M4 (`weapon_swap_in_combat_enabled:false`, cost reserved); weapons are cosmetic, enable Methods by `weapon_class` |
| R19 | Item name cap 22 (Pisces) vs “Cluster Resistance Tonic” (24) | `display_name` ≤ **24**, `short_name` ≤ **16** (belt/hotbar use short) |
| R20 | `verdant_monolith_cleared` vs `alpha_cleared` vs Air's `verdant_adaptation` | Single flag `alpha_cleared` (v1 `verdant_monolith_cleared` migrates into it); `verdant_adaptation` ≡ `adaptation.verdant` |
| R21 | Save version | **v2** (file `schemas/save_state.schema.json`; the older name `save_v1` is retired). No mid-fight save |
| R22 | Lemegeton typo examples in deny-lists | **No misspelled forms stored anywhere in this pack.** The validator uses a pattern + exact-allow list (§3.6) |
| R23 | Lemegeton in Phase 1 | Lemegeton-line **Mana Reader** is a passive trait; Lemegeton Crest combat mode stays Phase 2 |

### 2.1 Combat / Math
- Formulas unchanged from Bible §3.2 (K=6, RPS ±6 once, ratio defence, clamp 0.25–4.0). **Defence** is the only spelling in UI.
- **Crit** `= clamp(0.05 + 0.01·LUK + 0.01·floor(Stream/10), 0, 0.30)`, ×1.5 [WATER-DEFAULT]. **Parry** `= 0.01·floor(Stream/10)` (Mortal Stream users; mages excluded); a parried hit deals ×0.5, no counter [WATER-DEFAULT]. Max Stream bonus +7% (Stream ≤ 79). **AttrMult** = 1.25 vs `weak_to` the attacker's active attribute (Zeroth's learned attribute, or the Imbued attribute), else 1.0; units carry `weak_to[]`.
- **Zeroth Stance** (R8): +0 EML, Powers off (`active_power:null`), attribute proc +25% vs weakness at 0% Stream [EARTH-PROPOSED]. Stances 1–3 +6/+12/+18 at Stream 50/60/70; P1 combined ceiling Stance 3 + Advanced = **27**; +66 is a Phase 2 reference.
- **Guard / Wait (Space):** ends turn, ×0.75 damage until next turn [WATER-DEFAULT]. The −15 safe decay is the normal per-turn decay (applies on Wait only when Safe); Earth's “(−15 Strain)” note means exactly this.
- **Mage:** C1 at creation, C2 at ML 5, C3 at ML 9 [WATER-DEFAULT]; `Mage_Level = ML + Circle` (display), `Spell_EML = ML + 3·Circle` (combat); Lv 9 C3 → 12 / 18. Relative-burst fixture (same ML, target Def_EML = caster ML): 1×C3 = 2.25×2^(9/6) = **6.36** > 2×C2 = 2×1.5×2^(6/6) = **6.00** > 3×C1 = 3×2^(3/6) = 4.24 (and 4×C1 = **5.66**, illegal by the cast cap).
- **Mana Reversal:** triggers only on explicit Interrupt/Stagger (SPD>STR, DEF>SPD Virtual Weight, knockback), a single direct hit ≥ 15% MaxHP, or Ward break; never DoT. C1 immune. C2: 5% MaxHP + 15 Strain; C3: 10% MaxHP + 25 Strain; HP floor 1; Strain clamps at 100. VFX `fx_mana_reversal` + banner **MANA REVERSAL**.
- **Methods-lite:** loadout only (technique list + weapon_class gate); no numeric bonus, no Method RPS, no Martial Mastery; pips = use count (10/25/50), display only; Humans ×1.25.
- **Heritage Traits** (1 per PC, passive, read-only on PATH): **Far Sight** (enemy cone overlay +2 tiles; thrown range +1; no hit roll anywhere), **Forged Body** (+10 MaxHP, +2 BaseDEF), **Mana Reader** (shows next-turn enemy Power/windup — the old intent-peek), **Wanderer** (+2 free creation points; default for Dwarf/Elf).
- **Rot / Shattered / Void:** Rot tiers none/mild/severe (`balance.rot`); Strain hitting 100 → tier +1, Strain → 70. Shattered Circuits = Powers capped at Novice, decay halved. Void: auto at < 15% HP, 3 turns, +6 EML; **no manual trigger and no Void Pill.**
- **Retreat:** normal fights only, via the arena-edge retreat tile, costs the turn, no free enemy hit; kill XP/loot kept, unlooted drops lost; enemies Alert 1 in-game hour. Not allowed in the Breakthrough ritual.

### 2.2 Cluster / Stealth / World
- Resistance table (Bible §2.5) unchanged; `AttributeMatch`: **Imbued always, Learned only while its source is active, exploration ticks use Imbued only** (+1). `ActivePill = clamp(max(active bonuses), 0, 2)`, only 1 Resistance pill active (re-use refreshes).
- Exploration Strain: tick 6 s ⇒ +8/+20/+35 by delta; stops at **75**; Harsh chip 1% MaxHP/tick but never below 1 HP; overload warning at ≥ 70 with a hatched cap marker at 75 (PI-15). Combat adders unchanged.
- **Stealth:** cone 90°, day **5**, night **3**, lit tile **+2** (lit bonus off inside Clusters), rear radius **1**, Suspicious `?` grace **1.5 s**, Unaware ambush = **+25% starting ATB** on Turn 1.
- **Lighting:** hubs and Ley-Ruins may have engineered lamps; Verdant 5A/5B **never**. Magic tools (lamps, projectors) fail at density ≥ D1; spells do **not**.
- **Zones:** Ley-Ruins 28×28 with pillars/broken walls every 2–3 tiles, enemy mages C1–C2; back chamber hosts the Stream shrine + `chest_ley_ruins_back_chamber` (Forge Primer), reachable by fight or stealth. 5B: Alpha Lv 9 (2×2 footprint) guards the Active Monolith; sealed D3 fissure `enterable:false` with the Air tooltip.
- **Overworld:** new edge `node_ford↔node_ruins` 4 h after `ford_cleared`; ≤ 1 ambush per traversal; first-crossing chance 40%, later 25%, **0%** Academy↔Crossroads after the first crossing [WATER-DEFAULT probabilities]. Travel = fade + clock += hours.

### 2.3 HUD / Controls / Inventory (`I`) at 384×216
- **Keys (exploration):** WASD/arrows move, **E** interact, **I** inventory, **C** sheet, **M** map, **Esc** pause, **F** use belt item, **Shift+F** cycle belt, **1–5** hotbar. **Keys (combat):** click-to-move (no WASD), **Q/W/E** = Strength/Defence/Speed, **R** Stance toggle, **Space** Guard/Wait, **F/Shift+F** belt, **Tab** inspect/cycle enemy, **X** 1×/2× speed, **I** view-only drawer. Mode-specific maps; E means Interact outside combat and Speed inside it.
- **Hotbar:** (1) Attack/Method, (2) Active Power, (3) Weapon Art Stance (hidden-locked until the Forge Primer is read), (4) Guard/Ward, (5) Quick Belt item. No sixth slot. Hover previews damage range, RPS badge, Strain delta (red ≥ 70). Item use in combat = 50% ATB.
- **`I` panel:** exploration **336×176 at (24,20)**, tabs **SATCHEL / ARMS / PATH**; SATCHEL = items only (8×4 grid of 16×16, 20 px pitch); ARMS = weapon + 3-slot Quick Belt (assign in exploration only); PATH = Method, Weapon Art + Stance, Heritage Trait (read-only), Circle + spells (mages only), irrelevant cards hidden. **Combat:** view-only right drawer **176×150**, badge “COMBAT — VIEW ONLY”, never over hotbar/portraits. Opening `I` outside combat pauses clock + enemy AI.
- **Text:** one 5×7 font, 6 px advance, 9 px pitch; ≤ **26** chars/line; toasts ≤ 2 lines, 3 s, one at a time, gated by `tutorial_seen[]`. Status row ≤ 4 icons (10×10), priority Rot > Void > Overload > Shattered > Mana Reversal > Overdrive > pill timer > Adaptation, overflow “+N”; 1 banner at a time.
- **Third widget:** Martial = STREAM bar with ticks at 50/60/70; Mage = Circle pips (4 cells for C3), mages show no fake Stream % (`stream.applicable:false`). Cluster chip visible only at D1+ and hidden in hubs.
- **Taxonomy:** Items = pills, herbs, crystals, manuals, weapons. Methods, Weapon Arts, Circles, Traits are **not** items (never droppable/sellable/stackable).

### 2.4 Breakthrough Ritual (one `BreakthroughRitual` component, 2 configs)
**Monolith (Lv 9 wall)** — preconditions: `alpha_cleared`, ML 9 with XP at cap, on the plinth. Cluster ticks pause for PREPARE/RITUAL. PREPARE shows odds, risk, optional Refined Blooming Pill (+0.15), Force line; **hold 0.8 s**; then Esc/retreat disabled; 3 beats (CON/INT/LUK pulses), ~4–6 s, no minigame.
- Odds `clamp((0.40 + 0.015·(CON+INT+LUK)) × mult + pills, 0.10, 0.95)`; `mult = 1.5` at the cleared 5B Monolith, **×0.5** when proceeding with Strain > 0 (“Force”).
- **Success:** ML 9→**10 immediately**, Adept (+6) unlocked, cap lifted to 19, +3 free attribute points, +15 MaxHP, Strain 0, Lower Core open, **Imbued Attribute: pick 1 of ≤ 3 cards** (default policy, §6); result card shows before→after.
- **Failure:** wall holds (“The wall does not give.”), +50 Strain, Shattered Circuits, no XP loss; retry after hub rest or a Purifying Pill; pity +5% per failed try (reset on success) [WATER-DEFAULT].
**Stream shrine (short, 1 beat)** — odds `clamp(0.55 + 0.02·(INT+LUK), 0.25, 0.95)`; failure +35 Strain. State machine: (a) Stream exactly at a wall (9/19/29/39/49) → ritual → Stream = wall+1 (49→50 shows `stream_gas_reveal`); (b) Stream below its wall → **Attunement** (once): Stream XP set to the next wall, message “Your Stream finds its wall.”, then (a); (c) walls 59/69/79 have no shrine in M4 (legit Stream cap 59). Stream XP = 50% of combat XP, 25 Stream XP per 1%, start 5% [WATER-DEFAULT].
Events emitted even with placeholders: `wall_prepare, wall_pulse_1..3, wall_silence, wall_crack, wall_hold, stream_gas_reveal, tier_up_adept, imbue_pick`. Reduce-flash/shake toggle in Pause; no full-screen white flash.

### 2.5 Economy / Defeat / Extraction
| Item / service | Price | Effect |
|---|---:|---|
| Academy Dorm rest | 0 g | Clears Strain, Shattered Circuits, Mild Rot; wake 07:00 |
| Hamlet Inn rest | 10 g | same |
| Cluster Resistance Tonic | 20 g | +1 Resistance, 15 turns / 180 min (refresh, no stack) |
| Purifying Pill | 15 g | −30 Strain [EARTH-PROPOSED] |
| Church Shrine (Crossroads) | 25 g (min(gold, 25)) | Cures Mild or Severe Rot |
| Sisyphe Recovery Pill | 25 g | +40% MaxHP, clears Shattered Circuits [EARTH-PROPOSED] |
| Flowing River Pill | 40 g, **stock 2/day** (restock 07:00) | Cures Mild/Severe Rot, −50 Strain |
| Refined Blooming Pill | not sold | rare 5B chest drop; +0.15 Breakthrough odds |
| Materials (sell only, 40% rule not applied) | Verdant Herb 4 / Rare Herb 12 / Magic Crystal 10 | [WATER-DEFAULT] |
Start gold **50**; one free Cluster Resistance Tonic at the Crossroads apothecary intro; Ford pays 40 XP / 24 g.
- **Defeat:** return to last visited hub (Academy or Crossroads), HP full, **Strain/Rot/Shattered persist**, fee 10% (min 5, max 25, ≤ gold), this fight's XP lost, loot already picked up kept, encounter not cleared.
- **Extract:** 5A gate (x:2,y:22) always open; leaving keeps everything; patrols respawn after 1 in-game day. **5B→5A retreat:** density drops D2→D1 immediately; Alpha resets to full HP.
- **XP:** `round(12·L^1.5)` to next level; XP capped at Lv 9 until `lv9_wall_broken`; Training Yard 3 spars/day × 15 XP.

### 2.6 Lore / Whitelist / Denylist
- Year 1017 SC; timeline Sections 1–2 only; Lightness disabled (no Fallen Leaves data); canonical spellings `Lemegeton`, `Héphaïstos`, `Defence`, `Alphere Ouranos`.
- Whitelist/denylist/data in §3.5–3.6. Profile-only people (Uri, Martha, Alessia, Henry Sinal, Akilis, Anna, Clara, Boris, Freya, William, Richard, Maria) and “Sage” are denied in `data/`, `src/`, UI, except `data/optional/xardel_flags.json`.
- Weapon Arts: only `wa_forge_god` is live (Zeroth scripted; Stances 1–3 via debug fixtures). Plum Blossom, Snow Break, Heavenly Dragon, Stargazer Celestial exist only as `phase:2` data. Methods live: Basic Sword, Pugnum, Heavy Sword (Swift/Strong data-only, not obtainable).
- Noticeboard rumors only: Rotfather's Cluster, a Church-less Tepes, green-mana Cultists, the Northern Battle Front. Director Ouranos speaks once (≤ 2 lines).

---

## 3. Complete M4 JSON Contracts & Schema Deltas
All files carry `$schema` and pass `tools/validate_data.py` (`additionalProperties:false` unless noted). Every block below is valid JSON.

### 3.1 `data/balance.json` — M4 keys (merge; id `balance_v2`)
```json
{
  "id": "balance_v2",
  "phase": 1,
  "supersedes": "balance_v1",
  "_provenance": "Merge into data/balance.json. Keys not listed keep their Bible 5.3 values.",
  "cluster": {
    "earth_cosign": "signed_2026-12-12",
    "exploration_tick_seconds": 6,
    "exploration_tick_in_game_minutes": 3,
    "exploration_strain_cap": 75,
    "exploration_hp_chip_floor": 1,
    "lamps_in_clusters": false,
    "lit_tile_bonus_in_clusters": false,
    "adaptation": {
      "verdant": {
        "bonus": 1,
        "scope_zone_id": "verdant_5a_outer",
        "realtime_seconds": 60,
        "alt_combat_wins_in_5a": 1,
        "alt_requires_clean_extract_via": "to_overworld",
        "toast": "Adapted to Verdant Mana\n(+1 Resistance)",
        "max_per_cluster": 1
      }
    },
    "cultivation_mult_range": [
      1.5,
      3
    ],
    "cultivation_mult_v01": 1.5
  },
  "stealth": {
    "cone_angle_deg": 90,
    "day_cone_tiles": 5,
    "night_cone_tiles": 3,
    "lit_tile_bonus_tiles": 2,
    "rear_radius_tiles": 1,
    "suspicious_grace_s": 1.5,
    "ambush_atb_bonus_frac": 0.25,
    "states": [
      "unaware",
      "suspicious",
      "alert"
    ]
  },
  "combat": {
    "powers_range_with_aura_sword_tiles": 3,
    "phase1_combo_ceiling_eml": 27,
    "combo_theoretical_max_eml": 66,
    "stance_combine": {
      "zeroth_allowed_with_powers": false,
      "overdrive_applies_to_zeroth": false,
      "overdrive_strain_spike": 30
    },
    "guard_wait": {
      "ends_turn": true,
      "damage_mult_until_next_turn": 0.75,
      "extra_strain_delta": 0
    },
    "weapon_swap_in_combat_enabled": false,
    "weapon_swap_turn_cost_reserved": 1,
    "crit": {
      "base": 0.05,
      "per_luk": 0.01,
      "max": 0.3,
      "mult": 1.5
    },
    "stream_passives": {
      "crit_per_10pct_stream": 0.01,
      "parry_per_10pct_stream": 0.01,
      "mortal_stream_users_only": true,
      "max_bonus_phase1": 0.07,
      "parry_effect": {
        "damage_mult": 0.5,
        "counter": false
      }
    },
    "attr_mult": {
      "weak_to": 1.25,
      "otherwise": 1
    },
    "retreat": {
      "allowed_on_normal_fights": true,
      "via": "arena_edge_retreat_tile",
      "costs_turn": true,
      "free_enemy_attack": false,
      "forbidden_in": [
        "breakthrough_ritual"
      ]
    },
    "atb_item_use_cost_frac": 0.5
  },
  "circles": {
    "capacity_model": "binary_pips",
    "binary_pips": {
      "capacity_formula": "2^(circle-1)",
      "cost_formula": "2^(spell_circle-1)",
      "max_queued_casts_per_turn": 3
    },
    "linear_rank": {
      "capacity_formula": "circle",
      "cost_formula": "spell_circle",
      "max_queued_casts_per_turn": 3
    },
    "spell_bonus_per_circle": 3,
    "phase1_max": 3,
    "spell_base_mult": {
      "enabled": true,
      "base": 1.5,
      "formula": "base^(spell_circle-1)",
      "tags": [
        "EARTH-PROPOSED"
      ],
      "note": "Not in the Circles profile (Scorpio flag). Locked ON for M4 so Earth/Xardel can playtest; enabled=false gives pure Spell_EML scaling."
    },
    "c1_instant": true,
    "unlocks_by_mana_level": {
      "c1": 1,
      "c2": 5,
      "c3": 9
    },
    "mana_reversal": {
      "enabled": true,
      "c1_immune": true,
      "by_circle": {
        "2": {
          "max_hp_frac": 0.05,
          "strain": 15
        },
        "3": {
          "max_hp_frac": 0.1,
          "strain": 25
        }
      },
      "triggers": [
        "explicit_interrupt",
        "stagger",
        "knockback",
        "ward_break",
        "single_hit_ge_15pct_max_hp"
      ],
      "excludes": [
        "dot"
      ],
      "hp_floor": 1,
      "rot_only_via_strain": true
    },
    "magic_tools_fail_in_cluster_density_min": 1
  },
  "stream": {
    "start_pct": 5,
    "stream_xp_ratio_of_combat_xp": 0.5,
    "stream_xp_per_pct": 25,
    "walls_pct": [
      9,
      19,
      29,
      39,
      49,
      59,
      69,
      79
    ],
    "shrine_walls_pct": [
      9,
      19,
      29,
      39,
      49
    ],
    "legit_cap_pct_v01": 59,
    "gas_milestone_pct": 50,
    "hud_ticks_pct": [
      50,
      60,
      70
    ],
    "shrine": {
      "odds": {
        "base": 0.55,
        "per_int_plus_luk": 0.02,
        "min": 0.25,
        "max": 0.95
      },
      "failure_strain": 35,
      "success": "stream_to_wall_plus_1",
      "if_stream_below_wall": "attunement_once_then_ritual",
      "attunement": {
        "one_time": true,
        "effect": "set_stream_xp_to_next_wall"
      },
      "repeatable_per_wall": true,
      "one_success_per_wall": true
    }
  },
  "breakthrough_lv9": {
    "odds": {
      "base": 0.4,
      "per_con_int_luk": 0.015,
      "min": 0.1,
      "max": 0.95
    },
    "monolith_mult": {
      "cleared_5b_active": 1.5,
      "forced_with_strain_gt_0": 0.5
    },
    "refined_blooming_bonus": 0.15,
    "hold_to_confirm_s": 0.8,
    "cost_gold": 0,
    "success": {
      "mana_level_to": 10,
      "unlock_power_tier": "adept",
      "free_attribute_points": 3,
      "max_hp_add": 15,
      "strain_set": 0,
      "lower_core_open": true,
      "imbued_pick": {
        "cards_max": 3,
        "default_policy": "pick",
        "auto_fallback_attribute": "wood"
      },
      "level_cap_lifted_to": 19
    },
    "failure": {
      "strain_add": 50,
      "shattered_circuits": true,
      "xp_loss": 0,
      "retryable_after": "hub_rest_or_purifying_pill"
    },
    "ritual_pauses_cluster_ticks": true,
    "retreat_allowed": false,
    "preconditions": [
      "alpha_cleared",
      "mana_level_9_xp_capped",
      "on_monolith_plinth"
    ]
  },
  "rot": {
    "tiers": [
      "none",
      "mild",
      "severe"
    ],
    "on_strain_100": {
      "tier_step": 1,
      "strain_after": 70
    },
    "mild": {
      "max_hp_mult": 0.9,
      "safe_decay_per_turn": -7
    },
    "severe": {
      "max_hp_mult": 0.75,
      "safe_decay_per_turn": 0,
      "effective_stream_penalty_pts": 10
    },
    "clears": {
      "mild": [
        "dorm_rest",
        "inn_rest",
        "church_shrine",
        "item_flowing_river_pill"
      ],
      "severe": [
        "church_shrine",
        "item_flowing_river_pill"
      ]
    }
  },
  "shattered_circuits": {
    "power_tier_cap": "novice",
    "safe_decay_mult": 0.5,
    "clears": [
      "dorm_rest",
      "inn_rest",
      "item_sisyphe_recovery_pill",
      "church_shrine"
    ]
  },
  "economy": {
    "starting_gold": 50,
    "gold_cap": 9999,
    "sell_mult": 0.4,
    "services": {
      "academy_rest": 0,
      "hamlet_inn": 10,
      "church_shrine": 25
    },
    "church_shrine_charge_rule": "min(gold, 25); never refuses",
    "defeat_fee": {
      "frac": 0.1,
      "min": 5,
      "max": 25,
      "capped_by_gold": true
    },
    "tutorial_free_item": "item_crossroads_tonic",
    "tutorial_free_qty": 1,
    "flowing_river_stock_per_day": 2,
    "restock_at_tod": "07:00"
  },
  "xp": {
    "formula": "round(12 * L^1.5)",
    "cap_at_level_9_until_flag": "lv9_wall_broken",
    "training_yard": {
      "spars_per_day": 3,
      "xp_each": 15,
      "loot": false
    }
  },
  "road_events": {
    "max_ambush_per_edge_traversal": 1,
    "academy_crossroads_after_first_crossing": 0,
    "first_crossing_chance": 0.4,
    "later_crossing_chance": 0.25
  },
  "methods": {
    "numeric_bonus": false,
    "second_rps_layer": false,
    "mastery_pips_max": 3,
    "mastery_pip_uses": [
      10,
      25,
      50
    ],
    "human_mastery_xp_mult": 1.25
  },
  "martial_mastery": {
    "enabled": false,
    "max_level_diff": 9
  },
  "heritage_traits": {
    "far_sight": {
      "enemy_cone_overlay_extra_tiles": 2,
      "thrown_range_bonus_tiles": 1,
      "no_hit_roll": true
    },
    "forged_body": {
      "max_hp_add": 10,
      "base_def_add": 2,
      "touches_raw_con": false
    },
    "mana_reader": {
      "intent_peek": true
    },
    "wanderer": {
      "free_points": 2
    },
    "max_per_pc": 1,
    "grant_revoke_enabled": false
  },
  "attributes": {
    "imbued_max_schema": 3,
    "imbued_max_phase1": 1,
    "imbued_counts_for_resistance": "always",
    "learned_counts_for_resistance": "while_source_active",
    "attribute_match_bonus": 1,
    "exploration_ticks_use": "imbued_only"
  },
  "pills": {
    "active_pill_stack_rule": "max_not_sum",
    "active_pill_resistance_clamp": [
      0,
      2
    ],
    "max_active_resistance_pills": 1,
    "tolerance": {
      "enabled": false
    },
    "toxicity": {
      "enabled": false
    },
    "phase1_forbidden_effects": [
      "force_void_state",
      "poison_apply",
      "stream_cap"
    ]
  },
  "phase_gates": {
    "forbidden_in_p1_content": [
      "item_void_pill",
      "method_exploding_heart",
      "method_gentle_sword",
      "method_fallen_leaves",
      "martial_mastery",
      "circle>3",
      "stance>3",
      "power_tier>advanced",
      "stream_pct>79",
      "complex_spell_golem",
      "wa_stargazer_celestial",
      "unique_power",
      "crest_active_ability"
    ]
  },
  "hud": {
    "max_chars_per_line": 26,
    "max_item_display_name_chars": 24,
    "max_item_short_name_chars": 16,
    "max_toast_lines": 2,
    "status_icons_max": 4,
    "banner_max_s": 3,
    "status_priority": [
      "rot",
      "void",
      "overload",
      "shattered_circuits",
      "mana_reversal",
      "overdrive",
      "pill_timer",
      "adaptation"
    ]
  }
}
```

### 3.2 `data/items.json` — canon pills, materials, manuals, shop
Effect types: `cluster_resistance`, `strain_delta`, `heal_hp_frac`, `clear_status` (`shattered_circuits | rot_mild | rot_severe`), `breakthrough_odds_bonus`, `teach_method`, `teach_weapon_art`. `cluster_resistance.bonus ≤ 2` and both durations required.
```json
{
  "$schema": "schemas/item.schema.json",
  "id": "items_m4",
  "phase": 1,
  "items": [
    {
      "id": "item_crossroads_tonic",
      "display_name": "Cluster Resistance Tonic",
      "short_name": "Resist. Tonic",
      "phase": 1,
      "icon_id": "ui_icon_pill_tonic",
      "slot": "consumable",
      "stack": 20,
      "grade": "common",
      "clan": "plum_blossom",
      "usable_in": [
        "exploration",
        "combat"
      ],
      "magic_tool": false,
      "effects": [
        {
          "type": "cluster_resistance",
          "bonus": 1,
          "duration_turns": 15,
          "duration_minutes": 180,
          "biome_tags": [
            "any"
          ]
        }
      ],
      "stack_rule": "refresh",
      "expires": "either",
      "cooldown": null,
      "toxicity": null,
      "tolerance_group": null,
      "acquisition": {
        "kind": "shop",
        "shop_ids": [
          "shop_crossroads_apothecary"
        ],
        "price_gold": 20
      },
      "tags": [
        "pill",
        "apothecary",
        "mvp"
      ]
    },
    {
      "id": "item_purifying_pill",
      "display_name": "Purifying Pill",
      "short_name": "Purifying",
      "phase": 1,
      "icon_id": "ui_icon_pill_purifying",
      "slot": "consumable",
      "stack": 20,
      "grade": "clan_exclusive",
      "clan": "sons_of_the_wild",
      "usable_in": [
        "exploration",
        "combat"
      ],
      "magic_tool": false,
      "effects": [
        {
          "type": "strain_delta",
          "delta": -30
        }
      ],
      "stack_rule": "no_stack",
      "expires": "either",
      "cooldown": null,
      "toxicity": null,
      "tolerance_group": null,
      "acquisition": {
        "kind": "traveling_apothecary",
        "shop_ids": [
          "shop_crossroads_apothecary"
        ],
        "price_gold": 15
      },
      "tags": [
        "pill"
      ]
    },
    {
      "id": "item_sisyphe_recovery_pill",
      "display_name": "Sisyphe Recovery Pill",
      "short_name": "Sisyphe Pill",
      "phase": 1,
      "icon_id": "ui_icon_pill_sisyphe",
      "slot": "consumable",
      "stack": 20,
      "grade": "clan_exclusive",
      "clan": "sisyphe",
      "usable_in": [
        "exploration",
        "combat"
      ],
      "magic_tool": false,
      "effects": [
        {
          "type": "heal_hp_frac",
          "frac": 0.4
        },
        {
          "type": "clear_status",
          "status": "shattered_circuits"
        }
      ],
      "stack_rule": "no_stack",
      "expires": "either",
      "cooldown": null,
      "toxicity": null,
      "tolerance_group": null,
      "acquisition": {
        "kind": "traveling_apothecary",
        "shop_ids": [
          "shop_crossroads_apothecary"
        ],
        "price_gold": 25
      },
      "tags": [
        "pill"
      ]
    },
    {
      "id": "item_flowing_river_pill",
      "display_name": "Flowing River Pill",
      "short_name": "Flowing River",
      "phase": 1,
      "icon_id": "ui_icon_pill_flowing_river",
      "slot": "consumable",
      "stack": 20,
      "grade": "clan_exclusive",
      "clan": "sons_of_the_wild",
      "usable_in": [
        "exploration",
        "combat"
      ],
      "magic_tool": false,
      "effects": [
        {
          "type": "clear_status",
          "status": "rot_mild"
        },
        {
          "type": "clear_status",
          "status": "rot_severe"
        },
        {
          "type": "strain_delta",
          "delta": -50
        }
      ],
      "stack_rule": "no_stack",
      "expires": "either",
      "cooldown": null,
      "toxicity": null,
      "tolerance_group": null,
      "acquisition": {
        "kind": "traveling_apothecary",
        "shop_ids": [
          "shop_crossroads_apothecary"
        ],
        "price_gold": 40,
        "stock_per_day": 2
      },
      "tags": [
        "pill"
      ]
    },
    {
      "id": "item_refined_blooming_pill",
      "display_name": "Refined Blooming Pill",
      "short_name": "Blooming Pill",
      "phase": 1,
      "icon_id": "ui_icon_pill_blooming",
      "slot": "consumable",
      "stack": 3,
      "grade": "clan_exclusive",
      "clan": "plum_blossom",
      "usable_in": [
        "breakthrough_prepare"
      ],
      "magic_tool": false,
      "effects": [
        {
          "type": "breakthrough_odds_bonus",
          "add": 0.15
        }
      ],
      "stack_rule": "no_stack",
      "expires": "either",
      "cooldown": null,
      "toxicity": null,
      "tolerance_group": null,
      "acquisition": {
        "kind": "drop",
        "shop_ids": [],
        "price_gold": null,
        "drop_hooks": [
          {
            "source_type": "chest",
            "source_id": "chest_verdant_5b_rare",
            "weight": 1
          }
        ]
      },
      "tags": [
        "pill",
        "rare"
      ]
    },
    {
      "id": "item_herb_verdant_common",
      "display_name": "Verdant Herb",
      "short_name": "Verdant Herb",
      "phase": 1,
      "icon_id": "ui_icon_herb",
      "slot": "material",
      "stack": 99,
      "effects": [],
      "acquisition": {
        "kind": "drop",
        "sell_gold": 4
      },
      "tags": [
        "material",
        "WATER-DEFAULT"
      ]
    },
    {
      "id": "item_herb_verdant_rare",
      "display_name": "Rare Verdant Herb",
      "short_name": "Rare Verdant Her",
      "phase": 1,
      "icon_id": "ui_icon_herb_rare",
      "slot": "material",
      "stack": 99,
      "effects": [],
      "acquisition": {
        "kind": "drop",
        "sell_gold": 12
      },
      "tags": [
        "material",
        "WATER-DEFAULT"
      ]
    },
    {
      "id": "item_magic_crystal",
      "display_name": "Magic Crystal",
      "short_name": "Magic Crystal",
      "phase": 1,
      "icon_id": "ui_icon_crystal",
      "slot": "material",
      "stack": 99,
      "effects": [],
      "acquisition": {
        "kind": "drop",
        "sell_gold": 10
      },
      "tags": [
        "material",
        "WATER-DEFAULT"
      ]
    },
    {
      "id": "item_academy_sword",
      "display_name": "Academy Sword",
      "short_name": "Academy Sword",
      "phase": 1,
      "icon_id": "ui_icon_sword",
      "slot": "weapon",
      "weapon_class": "sword",
      "stack": 1,
      "effects": [],
      "acquisition": {
        "kind": "creation"
      },
      "tags": [
        "weapon",
        "cosmetic_no_stats"
      ]
    },
    {
      "id": "item_ford_bandit_blade",
      "display_name": "Bandit Blade",
      "short_name": "Bandit Blade",
      "phase": 1,
      "icon_id": "ui_icon_sword_b",
      "slot": "weapon",
      "weapon_class": "sword",
      "stack": 1,
      "effects": [],
      "acquisition": {
        "kind": "drop",
        "drop_hooks": [
          {
            "source_type": "loot_table",
            "source_id": "loot_ford_martialist",
            "weight": 1
          }
        ]
      },
      "tags": [
        "weapon",
        "cosmetic_no_stats"
      ]
    },
    {
      "id": "item_manual_heavy_sword",
      "display_name": "Heavy Sword Manual",
      "short_name": "Heavy Manual",
      "phase": 1,
      "icon_id": "ui_icon_manual",
      "slot": "manual",
      "stack": 1,
      "effects": [
        {
          "type": "teach_method",
          "method_id": "method_heavy_sword"
        }
      ],
      "acquisition": {
        "kind": "drop",
        "drop_hooks": [
          {
            "source_type": "loot_table",
            "source_id": "loot_ford_martialist",
            "weight": 1
          }
        ]
      },
      "tags": [
        "manual"
      ]
    },
    {
      "id": "item_manual_forge_god",
      "display_name": "Forge God Primer",
      "short_name": "Forge Primer",
      "phase": 1,
      "icon_id": "ui_icon_manual",
      "slot": "manual",
      "stack": 1,
      "effects": [
        {
          "type": "teach_weapon_art",
          "weapon_art_id": "wa_forge_god",
          "max_stance_scripted": 0,
          "learned_attribute": "fire"
        }
      ],
      "acquisition": {
        "kind": "chest",
        "drop_hooks": [
          {
            "source_type": "chest",
            "source_id": "chest_ley_ruins_back_chamber",
            "weight": 1
          }
        ]
      },
      "tags": [
        "manual"
      ]
    }
  ],
  "shops": [
    {
      "id": "shop_crossroads_apothecary",
      "display_name": "Traveling Apothecary",
      "zone_id": "crossroads",
      "stock": [
        "item_crossroads_tonic",
        "item_purifying_pill",
        "item_sisyphe_recovery_pill",
        "item_flowing_river_pill"
      ],
      "buys_slots": [
        "material"
      ],
      "sell_mult": 0.4
    }
  ]
}
```

### 3.3 `schemas/save_state.schema.json` — save v2 (replaces `save_v1`)
Migration v1→v2 (pure `migrate_save`): `version=2, migrated_from=1`; `trait_gungnir_minor→trait_far_sight`, `trait_hephaistos_minor→trait_forged_body`; `mana.circle=0|1`; `methods.equipped_id=method_basic_sword`; `rot.tier = strain_state=="rot" ? "mild" : "none"`; `verdant_monolith_cleared→alpha_cleared`; `active_effects=[], cooldowns={}, pill_state={toxicity:null,tolerance:{}}, belt={slots:[null,null,null],selected:0}, tutorial_seen=[]`; `version>2` ⇒ hard error. Derived values (Resistance, EML, Mage_Level, Spell_EML, capacity) are never saved.
```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "schemas/save_state.schema.json",
  "title": "Tiamara save state v2 (supersedes save_v1)",
  "type": "object",
  "additionalProperties": false,
  "required": [
    "version",
    "slot",
    "rng_seed",
    "calendar",
    "location",
    "explore_tick_accum_s",
    "party",
    "gold",
    "inventory",
    "belt",
    "flags",
    "adaptation",
    "world",
    "tutorial_seen",
    "combat"
  ],
  "properties": {
    "version": {
      "const": 2
    },
    "migrated_from": {
      "enum": [
        null,
        1
      ]
    },
    "slot": {
      "type": "integer",
      "minimum": 0,
      "maximum": 3
    },
    "rng_seed": {
      "type": "integer"
    },
    "calendar": {
      "type": "object",
      "required": [
        "year",
        "total_minutes",
        "tod"
      ],
      "properties": {
        "year": {
          "const": 1017
        },
        "total_minutes": {
          "type": "integer",
          "minimum": 0
        },
        "tod": {
          "enum": [
            "dawn",
            "day",
            "dusk",
            "night"
          ]
        }
      }
    },
    "location": {
      "type": "object",
      "required": [
        "mode",
        "overworld_node",
        "zone_id",
        "cell",
        "last_hub"
      ],
      "properties": {
        "mode": {
          "enum": [
            "overworld",
            "exploration",
            "combat"
          ],
          "description": "combat reserved; M4 writers refuse it"
        },
        "overworld_node": {
          "type": "string"
        },
        "zone_id": {
          "type": [
            "string",
            "null"
          ]
        },
        "cell": {
          "type": [
            "array",
            "null"
          ],
          "items": {
            "type": "integer"
          }
        },
        "facing": {
          "type": "string"
        },
        "last_hub": {
          "enum": [
            "node_academy",
            "node_crossroads"
          ]
        }
      }
    },
    "explore_tick_accum_s": {
      "type": "number",
      "minimum": 0,
      "exclusiveMaximum": 6
    },
    "party": {
      "type": "array",
      "minItems": 1,
      "maxItems": 3,
      "items": {
        "$ref": "#/$defs/pc"
      }
    },
    "gold": {
      "type": "integer",
      "minimum": 0,
      "maximum": 9999
    },
    "inventory": {
      "type": "array",
      "items": {
        "type": "object",
        "required": [
          "item_id",
          "qty"
        ],
        "properties": {
          "item_id": {
            "type": "string"
          },
          "qty": {
            "type": "integer",
            "minimum": 1
          }
        }
      }
    },
    "belt": {
      "type": "object",
      "required": [
        "slots",
        "selected"
      ],
      "properties": {
        "slots": {
          "type": "array",
          "maxItems": 3,
          "items": {
            "type": [
              "string",
              "null"
            ]
          }
        },
        "selected": {
          "type": "integer",
          "minimum": 0,
          "maximum": 2
        }
      }
    },
    "flags": {
      "type": "object",
      "required": [
        "lv9_wall_broken",
        "alpha_cleared",
        "void_seen",
        "rot_seen",
        "ford_cleared",
        "rumors"
      ],
      "properties": {
        "taught_rps": {
          "type": "boolean"
        },
        "lv9_wall_broken": {
          "type": "boolean"
        },
        "alpha_cleared": {
          "type": "boolean"
        },
        "void_seen": {
          "type": "boolean"
        },
        "rot_seen": {
          "type": "boolean"
        },
        "ford_cleared": {
          "type": "boolean"
        },
        "stream_shrine_attuned": {
          "type": "boolean"
        },
        "tutorial_free_tonic_given": {
          "type": "boolean"
        },
        "rumors": {
          "type": "array",
          "items": {
            "type": "string"
          }
        }
      }
    },
    "adaptation": {
      "type": "object",
      "required": [
        "verdant"
      ],
      "properties": {
        "verdant": {
          "enum": [
            0,
            1
          ]
        }
      },
      "description": "Air's verdant_adaptation == adaptation.verdant"
    },
    "world": {
      "type": "object",
      "required": [
        "encounters_cleared",
        "respawn_at_total_minutes",
        "shop_stock",
        "cluster_time_s"
      ],
      "properties": {
        "encounters_cleared": {
          "type": "array",
          "items": {
            "type": "string"
          }
        },
        "respawn_at_total_minutes": {
          "type": "object",
          "additionalProperties": {
            "type": "integer",
            "minimum": 0
          }
        },
        "shop_stock": {
          "type": "object",
          "additionalProperties": {
            "type": "integer",
            "minimum": 0
          }
        },
        "cluster_time_s": {
          "type": "object",
          "additionalProperties": {
            "type": "number"
          }
        },
        "combat_wins_in_5a": {
          "type": "integer",
          "minimum": 0
        }
      }
    },
    "tutorial_seen": {
      "type": "array",
      "items": {
        "type": "string"
      }
    },
    "cultivation": {
      "type": [
        "object",
        "null"
      ]
    },
    "combat": {
      "type": "null",
      "description": "No mid-fight save in M4"
    }
  },
  "$defs": {
    "pc": {
      "type": "object",
      "additionalProperties": false,
      "required": [
        "instance_id",
        "species",
        "stats",
        "mana",
        "hp",
        "strain",
        "strain_state",
        "rot",
        "void",
        "shattered_circuits",
        "traits",
        "methods",
        "weapon_arts",
        "active_power",
        "active_effects",
        "cooldowns",
        "pill_state",
        "breakthrough",
        "loadout",
        "hotbar"
      ],
      "properties": {
        "instance_id": {
          "type": "string"
        },
        "species": {
          "enum": [
            "human",
            "dwarf",
            "elf"
          ]
        },
        "stats": {
          "type": "object",
          "required": [
            "str",
            "con",
            "dex",
            "int",
            "luk"
          ],
          "additionalProperties": {
            "type": "integer",
            "minimum": 1
          }
        },
        "mana": {
          "type": "object",
          "required": [
            "level",
            "xp",
            "stream_pct",
            "stream_xp",
            "path",
            "circle",
            "lower_core_open",
            "imbued",
            "learned_attributes"
          ],
          "properties": {
            "level": {
              "type": "integer",
              "minimum": 1,
              "maximum": 19
            },
            "xp": {
              "type": "integer",
              "minimum": 0
            },
            "stream_pct": {
              "type": "integer",
              "minimum": 1,
              "maximum": 79
            },
            "stream_xp": {
              "type": "integer",
              "minimum": 0
            },
            "path": {
              "enum": [
                "martialist",
                "mage"
              ]
            },
            "circle": {
              "type": "integer",
              "minimum": 0,
              "maximum": 3
            },
            "lower_core_open": {
              "type": "boolean"
            },
            "imbued": {
              "type": "array",
              "maxItems": 3,
              "items": {
                "type": "string"
              }
            },
            "learned_attributes": {
              "type": "array",
              "items": {
                "type": "object",
                "required": [
                  "attribute_id",
                  "source_id"
                ],
                "properties": {
                  "attribute_id": {
                    "type": "string"
                  },
                  "source_id": {
                    "type": "string"
                  }
                }
              }
            }
          }
        },
        "hp": {
          "type": "integer",
          "minimum": 1
        },
        "strain": {
          "type": "integer",
          "minimum": 0,
          "maximum": 100
        },
        "strain_state": {
          "enum": [
            "safe",
            "overload",
            "rot"
          ]
        },
        "rot": {
          "type": "object",
          "required": [
            "tier"
          ],
          "properties": {
            "tier": {
              "enum": [
                "none",
                "mild",
                "severe"
              ]
            }
          }
        },
        "void": {
          "type": "object",
          "required": [
            "seen",
            "active",
            "turns_left",
            "available"
          ],
          "properties": {
            "seen": {
              "type": "boolean"
            },
            "active": {
              "type": "boolean"
            },
            "turns_left": {
              "type": "integer",
              "minimum": 0,
              "maximum": 3
            },
            "available": {
              "type": "boolean"
            }
          }
        },
        "shattered_circuits": {
          "type": "boolean"
        },
        "traits": {
          "type": "array",
          "maxItems": 1,
          "items": {
            "enum": [
              "trait_far_sight",
              "trait_forged_body",
              "trait_mana_reader",
              "trait_wanderer"
            ]
          }
        },
        "crests": {
          "type": "array",
          "maxItems": 0,
          "description": "Reserved for Phase 2; must stay empty in M4"
        },
        "methods": {
          "type": "object",
          "required": [
            "equipped_id",
            "learned"
          ],
          "properties": {
            "equipped_id": {
              "type": [
                "string",
                "null"
              ]
            },
            "learned": {
              "type": "array",
              "items": {
                "type": "object",
                "required": [
                  "method_id",
                  "uses"
                ],
                "properties": {
                  "method_id": {
                    "type": "string"
                  },
                  "uses": {
                    "type": "integer",
                    "minimum": 0
                  },
                  "pips": {
                    "type": "integer",
                    "minimum": 0,
                    "maximum": 3
                  }
                }
              }
            }
          }
        },
        "weapon_arts": {
          "type": "object",
          "required": [
            "equipped_id",
            "active_stance",
            "learned"
          ],
          "properties": {
            "equipped_id": {
              "type": [
                "string",
                "null"
              ]
            },
            "active_stance": {
              "type": [
                "integer",
                "null"
              ],
              "minimum": 0,
              "maximum": 3
            },
            "learned": {
              "type": "array",
              "items": {
                "type": "object",
                "required": [
                  "weapon_art_id",
                  "highest_stance"
                ],
                "properties": {
                  "weapon_art_id": {
                    "type": "string"
                  },
                  "highest_stance": {
                    "type": "integer",
                    "minimum": 0,
                    "maximum": 3
                  }
                }
              }
            }
          }
        },
        "spells": {
          "type": "object",
          "properties": {
            "known_ids": {
              "type": "array",
              "items": {
                "type": "string"
              }
            },
            "loadout_ids": {
              "type": "array",
              "items": {
                "type": "string"
              }
            }
          }
        },
        "active_power": {
          "enum": [
            "strength",
            "defence",
            "speed",
            null
          ]
        },
        "active_effects": {
          "type": "array",
          "items": {
            "type": "object",
            "required": [
              "effect_id",
              "source_item_id",
              "type",
              "bonus",
              "remaining_turns",
              "remaining_minutes"
            ],
            "properties": {
              "effect_id": {
                "type": "string"
              },
              "source_item_id": {
                "type": "string"
              },
              "type": {
                "enum": [
                  "cluster_resistance"
                ]
              },
              "bonus": {
                "type": "integer",
                "minimum": 0,
                "maximum": 2
              },
              "remaining_turns": {
                "type": "integer",
                "minimum": 0
              },
              "remaining_minutes": {
                "type": "integer",
                "minimum": 0
              }
            }
          }
        },
        "cooldowns": {
          "type": "object",
          "additionalProperties": {
            "type": "object",
            "properties": {
              "turns_left": {
                "type": "integer",
                "minimum": 0
              },
              "minutes_left": {
                "type": "integer",
                "minimum": 0
              }
            }
          }
        },
        "pill_state": {
          "type": "object",
          "required": [
            "toxicity",
            "tolerance"
          ],
          "properties": {
            "toxicity": {
              "type": "null"
            },
            "tolerance": {
              "type": "object",
              "maxProperties": 0
            }
          },
          "description": "Reserved; balance.pills.tolerance.enabled=false"
        },
        "breakthrough": {
          "type": "object",
          "required": [
            "lv9_wall_broken",
            "attempts",
            "stream_shrine_attempts",
            "stream_walls_broken_pct"
          ],
          "properties": {
            "lv9_wall_broken": {
              "type": "boolean"
            },
            "attempts": {
              "type": "integer",
              "minimum": 0
            },
            "pity_bonus": {
              "type": "number"
            },
            "stream_shrine_attempts": {
              "type": "integer",
              "minimum": 0
            },
            "stream_walls_broken_pct": {
              "type": "array",
              "items": {
                "type": "integer"
              }
            }
          }
        },
        "loadout": {
          "type": "object",
          "properties": {
            "weapon": {
              "type": [
                "string",
                "null"
              ]
            }
          }
        },
        "hotbar": {
          "type": "array",
          "minItems": 5,
          "maxItems": 5,
          "items": {
            "type": "string"
          }
        }
      }
    }
  }
}
```

### 3.4 `data/art_manifest.json` (Fire schema v1.0 + M4 additions)
```json
{
  "version": "1.1",
  "virtual_resolution": [
    384,
    216
  ],
  "tile_size": [
    32,
    16
  ],
  "integer_scales_allowed": [
    2,
    3,
    4,
    5,
    6
  ],
  "qa_scales": [
    3,
    4,
    5
  ],
  "rules": {
    "missing_path_falls_back_to_fallback_color": true,
    "no_hardcoded_asset_paths_in_src": true,
    "power_palette": {
      "strength": {
        "hex": "#B5332A",
        "shape": "triangle"
      },
      "defence": {
        "hex": "#D4A64A",
        "shape": "square"
      },
      "speed": {
        "hex": "#3E8E41",
        "shape": "diamond"
      }
    },
    "cyan_reserved_for": [
      "mana",
      "cluster",
      "quick_vial"
    ],
    "outline": "#1D1715",
    "chrome_panel": "#1C1A18"
  },
  "lighting_presets": {
    "hub": {
      "engineered_lamps": true
    },
    "ley_ruins": {
      "engineered_lamps": true,
      "dim": true
    },
    "verdant_5a": {
      "engineered_lamps": false,
      "sources": [
        "bioluminescent_flora"
      ]
    },
    "verdant_5b": {
      "engineered_lamps": false,
      "sources": [
        "bioluminescent_flora",
        "monolith_glow"
      ]
    }
  },
  "assets": {
    "pc_martial_idle": {
      "category": "characters",
      "path": "assets/art/characters/pc_martial_idle.png",
      "frame_w": 32,
      "frame_h": 32,
      "anchor_x": 16,
      "anchor_y": 30,
      "frames": 2,
      "fps": 4,
      "mirror_diagonals": true,
      "fallback_color": "#3B5B8C",
      "palette_hooks": [
        "power_rim",
        "void_clay_rim",
        "aura_tier"
      ]
    },
    "mob_verdant_alpha": {
      "category": "characters",
      "path": "assets/art/characters/mob_verdant_alpha.png",
      "frame_w": 48,
      "frame_h": 48,
      "anchor_x": 24,
      "anchor_y": 46,
      "frames": 2,
      "fps": 3,
      "mirror_diagonals": true,
      "fallback_color": "#2F6B4F",
      "footprint_tiles": [
        2,
        2
      ],
      "core_hex": "#4CE0D2"
    },
    "ui_icon_pill_tonic": {
      "category": "ui",
      "path": "assets/art/ui/icons/pill_tonic.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 1,
      "fallback_color": "#4CE0D2"
    },
    "ui_icon_pill_purifying": {
      "category": "ui",
      "path": "assets/art/ui/icons/pill_purifying.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 1,
      "fallback_color": "#E8E2D0"
    },
    "ui_icon_pill_sisyphe": {
      "category": "ui",
      "path": "assets/art/ui/icons/pill_sisyphe.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 1,
      "fallback_color": "#B5835A"
    },
    "ui_icon_pill_flowing_river": {
      "category": "ui",
      "path": "assets/art/ui/icons/pill_flowing_river.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 1,
      "fallback_color": "#8FB8C9"
    },
    "ui_icon_pill_blooming": {
      "category": "ui",
      "path": "assets/art/ui/icons/pill_blooming.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 1,
      "fallback_color": "#C98FA3"
    },
    "ui_icon_power_str": {
      "category": "ui",
      "path": "assets/art/ui/icons/power_str.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 1,
      "fallback_color": "#B5332A"
    },
    "ui_icon_power_def": {
      "category": "ui",
      "path": "assets/art/ui/icons/power_def.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 1,
      "fallback_color": "#D4A64A"
    },
    "ui_icon_power_spd": {
      "category": "ui",
      "path": "assets/art/ui/icons/power_spd.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 1,
      "fallback_color": "#3E8E41"
    },
    "ui_status_10": {
      "category": "ui",
      "path": "assets/art/ui/status_10.png",
      "frame_w": 10,
      "frame_h": 10,
      "frames": 8,
      "fallback_color": "#734B9C"
    },
    "ui_slot2_lock_clasp": {
      "category": "ui",
      "path": "assets/art/ui/slot2_lock_clasp.png",
      "frame_w": 24,
      "frame_h": 24,
      "frames": 1,
      "fallback_color": "#8A6B2F"
    },
    "fx_mana_reversal": {
      "category": "vfx",
      "path": "assets/art/vfx/mana_reversal.png",
      "frame_w": 32,
      "frame_h": 32,
      "frames": 6,
      "fallback_color": "#3B1C4A",
      "fps": 12
    },
    "fx_trait_flash": {
      "category": "vfx",
      "path": "assets/art/vfx/trait_flash.png",
      "frame_w": 16,
      "frame_h": 16,
      "frames": 8,
      "fallback_color": "#D4A64A",
      "fps": 16
    },
    "fx_void_rim": {
      "category": "vfx",
      "path": "assets/art/vfx/void_rim.png",
      "frame_w": 32,
      "frame_h": 32,
      "frames": 2,
      "fallback_color": "#734B9C",
      "fps": 4,
      "rim_hexes": [
        "#3B1C4A",
        "#734B9C"
      ]
    }
  },
  "vfx_events": [
    "wall_prepare",
    "wall_pulse_1",
    "wall_pulse_2",
    "wall_pulse_3",
    "wall_silence",
    "wall_crack",
    "wall_hold",
    "stream_gas_reveal",
    "tier_up_adept",
    "imbue_pick",
    "mana_reversal",
    "trait_proc",
    "void_start",
    "void_end",
    "overload_crackle",
    "rot_overlay",
    "adapted_toast",
    "sealed_fissure_warning"
  ]
}
```

### 3.5 `data/phase1_whitelist.json` (Void Pill is in OUT)
```json
{
  "id": "phase1_whitelist",
  "year_sc": 1017,
  "IN": {
    "items": [
      "item_crossroads_tonic",
      "item_purifying_pill",
      "item_sisyphe_recovery_pill",
      "item_flowing_river_pill",
      "item_refined_blooming_pill",
      "item_herb_verdant_common",
      "item_herb_verdant_rare",
      "item_magic_crystal",
      "item_academy_sword",
      "item_ford_bandit_blade",
      "item_manual_heavy_sword",
      "item_manual_forge_god"
    ],
    "methods": [
      "method_basic_sword",
      "method_pugnum",
      "method_heavy_sword"
    ],
    "methods_data_only_not_obtainable": [
      "method_swift_sword",
      "method_strong_sword"
    ],
    "weapon_arts": {
      "wa_forge_god": {
        "stances_scripted": [
          0
        ],
        "stances_systems": [
          0,
          1,
          2,
          3
        ]
      }
    },
    "heritage_traits": [
      "trait_far_sight",
      "trait_forged_body",
      "trait_mana_reader",
      "trait_wanderer"
    ],
    "circles": [
      1,
      2,
      3
    ],
    "spell_categories": [
      "basic",
      "advanced"
    ],
    "npcs": [
      "Alphere Ouranos"
    ],
    "noticeboard_rumors_only": [
      "Rotfather's Cluster in Atlas land",
      "a Church-less Tepes",
      "green-mana Cultists in the north",
      "the Northern Battle Front"
    ]
  },
  "OUT": {
    "items": [
      "item_void_pill",
      "item_frost_walker_pill",
      "item_emerald_gourd",
      "item_secret_journal",
      "item_explosive_dagger",
      "item_iron_sand",
      "item_drought_darts",
      "item_seven_sorrows",
      "item_river_blockade",
      "item_soul_breaker_sand",
      "item_bone_sword",
      "item_star_edge",
      "item_sword_of_destruction"
    ],
    "methods": [
      "method_gentle_sword",
      "method_exploding_heart",
      "method_fallen_leaves",
      "method_calce",
      "method_luctatio",
      "method_hand_blade",
      "method_returning"
    ],
    "mechanics": [
      "method_vs_method_rps",
      "martial_mastery",
      "manual_void_trigger",
      "pill_tolerance",
      "pill_toxicity",
      "hit_miss_roll",
      "crest_transformation",
      "master_servant_crest_grant",
      "unique_power",
      "complex_spell_golem",
      "circle_gt_3",
      "stance_4_5",
      "aura_gte_80",
      "lightness"
    ],
    "weapon_arts_phase2_data_only": [
      "wa_plum_blossom",
      "wa_snow_break",
      "wa_heavenly_dragon",
      "wa_stargazer_celestial"
    ]
  }
}
```

### 3.6 `data/lore_denylist.json`, `data/optional/xardel_flags.json`, `data/creation_presets.json`
```json
{
  "id": "lore_denylist",
  "scan_paths": [
    "data/",
    "src/",
    "ui/"
  ],
  "docs_exempt": true,
  "exempt_files": [
    "data/optional/xardel_flags.json"
  ],
  "profile_only_names": [
    "Uri",
    "Martha",
    "Alessia",
    "Henry Sinal",
    "Akilis",
    "Anna",
    "Clara",
    "Boris",
    "Freya",
    "William",
    "Richard",
    "Maria"
  ],
  "profile_only_terms": [
    "Taming Contest",
    "Absolute Severance",
    "Demon King crown",
    "Sage"
  ],
  "forbidden_ui_terms": [
    "MP",
    "Mana Points",
    "Steam",
    "Lightness Technique"
  ],
  "forbidden_json_keys": [
    "mp",
    "steam"
  ],
  "spelling": {
    "canonical": [
      "Lemegeton",
      "Héphaïstos",
      "Defence",
      "Alphere Ouranos"
    ],
    "lemegeton_pattern": "(?i)\\bLem[a-z]{2,8}ton\\b",
    "lemegeton_allowed_exact": [
      "Lemegeton",
      "lemegeton"
    ],
    "rule": "A regex match not byte-identical to an allowed form fails the build. No misspelled forms are stored in this file by design."
  },
  "timeline": {
    "present_year_sc": 1017,
    "max_section": 2,
    "forbid_year_gt": 1017
  }
}
```
```json
{
  "id": "xardel_flags",
  "flags": {
    "preset_uri_enabled": false,
    "cameo_henry_sinal_enabled": false,
    "imbued_attribute_policy": "pick"
  },
  "preset_uri": {
    "display_name": "Uri",
    "species": "human",
    "path": "martialist",
    "stats": {
      "str": 6,
      "con": 6,
      "dex": 7,
      "int": 5,
      "luk": 4
    },
    "heritage_trait": "trait_wanderer",
    "grants_unique_power": false
  },
  "cameo_henry_sinal": {
    "display_name": "Henry Sinal",
    "zone_id": "academy_yard",
    "role": "novice_mage_sparring_npc",
    "lines_max": 2
  }
}
```
```json
{
  "id": "creation_presets",
  "presets": [
    {
      "id": "preset_blade",
      "display_name": "Blade Student",
      "path": "martialist",
      "species": "human",
      "stats": {
        "str": 7,
        "con": 6,
        "dex": 6,
        "int": 4,
        "luk": 5
      },
      "method": "method_basic_sword",
      "weapon": "item_academy_sword",
      "heritage_trait": "trait_forged_body"
    },
    {
      "id": "preset_fist",
      "display_name": "Fist Student",
      "path": "martialist",
      "species": "human",
      "stats": {
        "str": 6,
        "con": 6,
        "dex": 8,
        "int": 4,
        "luk": 4
      },
      "method": "method_pugnum",
      "weapon": null,
      "heritage_trait": "trait_far_sight"
    },
    {
      "id": "preset_mage",
      "display_name": "Circle Student",
      "path": "mage",
      "species": "human",
      "stats": {
        "str": 3,
        "con": 4,
        "dex": 6,
        "int": 9,
        "luk": 6
      },
      "method": null,
      "circle": 1,
      "heritage_trait": "trait_mana_reader"
    }
  ],
  "customize": {
    "species": [
      "human",
      "dwarf",
      "elf"
    ],
    "free_points": 15,
    "stat_min": 1,
    "stat_max_at_create": 10
  }
}
```

### 3.7 Overworld + zone delta (`data/overworld/east_continent_mvp.json` and zone files)
```json
{
  "edges_add": [
    {
      "from": "node_ford",
      "to": "node_ruins",
      "hours": 4,
      "spline_id": "road_ford_ruins",
      "encounter_table": "road_tier0",
      "kind": "dirt_track",
      "unlock_flag": "ford_cleared",
      "bidirectional": true,
      "max_ambush_per_traversal": 1,
      "ambush_chance_first": 0.4,
      "ambush_chance_later": 0.25
    }
  ],
  "edges_patch": [
    {
      "from": "node_academy",
      "to": "node_crossroads",
      "max_ambush_per_traversal": 1,
      "ambush_chance_first": 0.4,
      "ambush_chance_later": 0
    },
    {
      "from": "node_crossroads",
      "to": "node_ford",
      "max_ambush_per_traversal": 1,
      "ambush_chance_first": 0.4,
      "ambush_chance_later": 0.25
    },
    {
      "from": "node_crossroads",
      "to": "node_ruins",
      "max_ambush_per_traversal": 1,
      "ambush_chance_first": 0.4,
      "ambush_chance_later": 0.25
    },
    {
      "from": "node_crossroads",
      "to": "node_verdant",
      "max_ambush_per_traversal": 1,
      "ambush_chance_first": 0.4,
      "ambush_chance_later": 0.25
    }
  ],
  "zone_patches": {
    "verdant_5a_outer": {
      "lighting": "verdant_5a",
      "exits": [
        {
          "id": "to_overworld",
          "x": 2,
          "y": 22,
          "to": "overworld:node_verdant",
          "always_open": true
        },
        {
          "id": "to_heart",
          "x": 21,
          "y": 4,
          "to": "zone:verdant_5b_heart"
        }
      ],
      "scout_note": "Pressure rises ahead.\nWatch R vs D on the chip."
    },
    "verdant_5b_heart": {
      "lighting": "verdant_5b",
      "retreat_to": "verdant_5a_outer",
      "retreat_density_immediate": "D1",
      "anomalies": [
        {
          "id": "sealed_d3_fissure",
          "enterable": false,
          "tooltip": "Dense D3 Mana — Lv 14+\nrecommended (Phase 2)"
        }
      ],
      "footprint_override": {
        "mob_verdant_alpha": [
          2,
          2
        ]
      }
    },
    "ley_ruins": {
      "size": [
        28,
        28
      ],
      "cover_pillars_every_tiles": [
        2,
        3
      ],
      "enemy_mage_circle_max": 2,
      "back_chamber": {
        "hosts": [
          "stream_shrine",
          "chest_ley_ruins_back_chamber"
        ],
        "reach": [
          "fight",
          "stealth"
        ]
      }
    },
    "whispering_ford": {
      "reward": {
        "xp": 40,
        "gold": 24,
        "loot_table_id": "loot_ford_martialist",
        "drops": [
          "item_ford_bandit_blade",
          "item_manual_heavy_sword"
        ]
      },
      "on_clear_set_flag": "ford_cleared"
    }
  }
}
```

---

## 4. Updated `.cursorrules` Delta Block (append / merge into Bible §7)
Replace the old hotbar bullet and the old “Strain tonic / Rot elixir” wording; append the rest.
```
## M4 DELTA (supersedes conflicting lines above)
### Controls & hotbar
- Hotbar (5 slots): (1) Attack/Method, (2) Active Three Power, (3) Weapon Art Stance (hidden-locked until the Forge Primer is read), (4) Guard/Ward, (5) Quick Belt item. No sixth slot. Keys 1-5 mirror slots.
- Combat keys: click-to-move, Q/W/E = Strength/Defence/Speed, R = Stance, Space = Guard/Wait, F = use belt item (50% ATB), Shift+F = cycle belt, Tab = inspect, X = 1x/2x, I = view-only drawer. Exploration keys: WASD/arrows, E interact, I inventory (pauses clock + AI), C sheet, M map, Esc pause.
- Power colours+shapes are fixed: STR #B5332A triangle, DEF #D4A64A square, SPD #3E8E41 diamond. Cyan is reserved for Mana/Cluster/Quick-vial. Never colour alone.
### Numbers live only in data/balance.json (balance_v2)
- Exploration Cluster tick = 6 s real (3 in-game min). Exploration Strain never exceeds 75; combat/cultivation adders ignore the cap. Harsh chip never reduces HP below 1 outside combat.
- Stealth: cone 90 deg; day 5, night 3, lit +2 (not inside Clusters), rear radius 1, Suspicious grace 1.5 s, ambush = +25% starting ATB.
- No artificial/engineered lamps in Verdant 5A/5B. Spells work in Clusters; magic tools fail at density >= D1.
- ActivePill = clamp(max(active bonuses), 0, 2); one Resistance pill active at a time. Imbued attribute always counts for AttributeMatch; learned only while its source is active; exploration ticks use imbued only.
- Mage casting: capacity_model is data-driven (binary_pips default). binary: capacity 2^(N-1), cost 2^(c-1), max 3 queued casts/turn, C1 instant. spell_base_mult 1.5^(c-1) is a toggle in balance.json (Earth playtest). Mana Reversal only per balance.circles.mana_reversal.
- Methods are a passive loadout: no numeric bonus, no Method-vs-Method RPS, no Martial Mastery, no Exploding Heart, no Gentle Sword. Zeroth Stance is incompatible with Three Powers; no overdrive for Zeroth.
- Heritage Traits (Far Sight, Forged Body, Mana Reader, Wanderer) are the only starter passives. party[].crests stays empty. No Crest transformations, Unique Powers, Sage. Trait bonuses never touch raw CON. There is no hit/miss roll anywhere.
### Items, economy, save
- Only items in data/phase1_whitelist.json exist. Void Pill, Frost Walker, Emerald poisons/gourds, Explosive Daggers, Iron Sand are NOT implemented. No pill tolerance/toxicity (reserved nullable fields only).
- Prices/fees come from balance.economy and items.json. Defeat fee = 10% (min 5, max 25, <= gold). Church Shrine = min(gold, 25), never refuses.
- Save version 2 (schemas/save_state.schema.json). Derived values are never saved. No mid-fight save. Unknown future versions must fail loudly.
- Item display_name <= 24 chars, short_name <= 16; every HUD/tooltip line <= 26 chars; toasts <= 2 lines.
### Lore
- Canonical spellings: Lemegeton, Héphaïstos, Defence, Alphere Ouranos. Never write a variant of Lemegeton anywhere; validators use data/lore_denylist.json patterns only.
- Profile-only names and terms in data/lore_denylist.json are forbidden in data/, src/, ui/ (docs/ exempt; data/optional/xardel_flags.json exempt).
### Engineering manners
- If a UX detail is not specified, leave TODO(UX) with a one-line question; never guess a layout, hotkey, colour, or string. Do not invent a second balance table.
```

---

## 5. Ready-to-Paste Cursor Prompt — Milestone 4 (v2, Zero-Ambiguity Edition)
Paste as ONE message. Preconditions: M3 is merged (PR #4), `.cursorrules` contains §4, and the §3 files are placed in `data/` and `schemas/`.

```
You are implementing Milestone 4 of Tiamara in this repo (the playable vertical slice, v0.1). Obey .cursorrules (including the M4 DELTA), docs/tiamara_cursor_project_bible.md, and docs/tiamara_m4_prep_pack.md. The prep pack wins on any conflict. Do not expand into Phase 2+. If a UX detail is unspecified, leave TODO(UX) + a one-line question; never guess.

STEP 0 - DROP IN THE CONTRACTS: merge the balance_v2 keys into data/balance.json; add data/items.json, data/phase1_whitelist.json, data/lore_denylist.json, data/optional/xardel_flags.json, data/creation_presets.json, data/art_manifest.json; replace schemas/save_state.schema.json (v2); apply the overworld/zone delta (node_ford<->node_ruins 4 h edge unlocked by flag ford_cleared). Update tools/validate_data.py to cover them (additionalProperties false; ids unique; refs resolve; phase gate).

STEP 1 - COMBAT/SYSTEMS (data-driven only):
- Controls per the .cursorrules delta; hover preview (damage range, RPS badge, Strain delta). Item use in combat = 50% ATB. Weapon swap in combat disabled.
- Zeroth Stance (R): Powers off, +0 EML, x1.25 vs weak_to. Stances 1-3 + Aura Gas/Liquid/Aura Sword implemented and Stream-gated but NOT on the scripted path; cover them with tools/debug_fixtures.
- Mage: capacity_model binary_pips, max 3 queued casts/turn, C1 instant, spell_base_mult toggle, Mana Reversal table (C2 5% MaxHP + 15 Strain, C3 10% + 25; C1 immune; HP floor 1; triggers only on interrupt/stagger/knockback/ward break/single hit >= 15% MaxHP; never DoT). Circles unlock at ML 1/5/9.
- Stream passives: +1% Crit and +1% Parry per 10% Stream (mortal Stream users only). Parry = x0.5 damage, no counter. Stream XP = 50% of combat XP, 25 per 1%, start 5%.
- Heritage Traits (4) and 3 creation presets + Customize. Optional Uri preset and Henry Sinal cameo exist but are OFF (xardel_flags.json).
- ActiveEffects engine: effects persist remaining_turns AND remaining_minutes; turns tick only in combat, minutes tick on world clock/exploration ticks; either reaching 0 ends it. Rot tiers, Shattered Circuits, Void State per balance.json. Rest/inn/shrine/pill rules per balance.rot.clears.

STEP 2 - WORLD: stealth constants from balance.stealth; Ley-Ruins 28x28 with cover every 2-3 tiles, enemy mages C1-C2, back chamber with Stream shrine + Forge Primer chest (reachable by fight or stealth); Ford reward 40 XP / 24 g / Bandit Blade + Heavy Sword Manual, sets ford_cleared; Verdant 5A/5B with NO engineered lamps (flora + Monolith glow), scout note, always-open 5A extract gate (2,22), 5B->5A retreat = D1 immediately, Alpha 2x2 footprint, sealed D3 fissure with the Air tooltip. Adaptation per balance.cluster.adaptation (60 s in 5A OR 1 combat won + clean extract). Cluster tick 6 s; exploration Strain capped at 75.

STEP 3 - BREAKTHROUGH + SHRINE: one BreakthroughRitual component (PREPARE -> hold-to-confirm 0.8 s -> 3-beat RITUAL -> PAYOFF -> RESULT CARD). Monolith: odds/outcomes exactly per balance.breakthrough_lv9; Lv 9->10 immediately, Adept unlocked, +3 attribute points, +15 MaxHP, Strain 0, Lower Core, pick 1 of <=3 Imbued Attribute cards (policy pick; auto wood when only one option). Failure +50 Strain + Shattered Circuits. Shrine: state machine (at wall -> ritual; below wall -> one-time Attunement then ritual). Esc/retreat disabled after confirm. Emit all vfx_events from art_manifest even with placeholder art. Reduce flash/shake setting.

STEP 4 - ECONOMY/INVENTORY/HUD: shop_crossroads_apothecary stock and prices from items.json (Flowing River stock 2/day), Dorm 0 g, Inn 10 g, Shrine min(gold,25), start gold 50, one free Resistance Tonic at the apothecary intro, defeat fee 10% (5..25). Inventory I: 336x176 at (24,20), tabs SATCHEL/ARMS/PATH; combat view-only drawer 176x150; 3-slot Quick Belt. Status row (max 4, priority order), one banner at a time, path-dynamic third widget (STREAM ticks 50/60/70 or Circle pips), Cluster chip D1+ only, hatched marker at Strain 75. Onboarding 8 beats with tutorial_seen[] and a FIELD NOTES tab. All strings via lore_strings.json with max_chars.

STEP 5 - SAVE/LOAD v2: implement per schemas/save_state.schema.json incl. active_effects timers, rot.tier, circle, belt, tutorial_seen, adaptation.verdant, world.cluster_time_s, explore_tick_accum_s, rng_seed. Autosave on hub rest, zone transition, before the Breakthrough; 3 manual slots; no mid-fight save. Implement migrate_save v1->v2.

STEP 6 - TESTS: implement every test in prep pack section 5.2 under tests/contracts and wire them into the one-command export. All must be green.

DO NOT implement: Void Pill, poisons, pill tolerance/toxicity, Method RPS, Martial Mastery, Exploding Heart, Gentle Sword, Crest transformations/Unique Powers/Sage, Star Edge, Stargazer Celestial arts, Stances 4-5, Circles >3, Aura >=80%, a hit/miss roll, equipment stats, Section 3+ lore, Lightness.

DONE WHEN: I can play Hub -> Ford -> Ley-Ruins -> Verdant -> Breakthrough -> Return in one session; a CON<=5 or 5A-skipping character feels Pressured Strain in 5B and the chip reads R vs D; a CON 6 character becomes Adapted after 60 s in 5A and sees the toast; I can open I in a hub (no overflow), use a Resistance Tonic from the belt and watch the chip drop Pressured -> Safe; the Breakthrough gives Lv 10 + Adept + Lower Core + an Imbued pick; I can quit and reload mid-cluster with Strain, clock, belt, pill timer, tutorial flags and adaptation preserved; and all contract tests are green with zero MP/Steam fields, zero Lemegeton variants and zero denied names.
```

### 5.1 Changes to earlier Done-when text
The Bible's M3/M4 clause “feel Pressured Strain in 5B without a tonic” is replaced by the CON ≤ 5 / skipped-5A wording above (R12 consequence).

### 5.2 M4 Contract Test Checklist (15 tests; all under `tests/contracts`)
| # | Test | Assertion |
|---|---|---|
| T1 | `test_schema_and_refs` | Every `data/**/*.json` validates against its schema (2020-12, no unknown keys); ids unique; all refs resolve (items, shops, methods, weapon arts, loot tables, zones) |
| T2 | `test_no_mp_steam` | No key `mp/steam` at any depth; no drawn/UI string `MP`, `Mana Points`, `Steam`; HUD ViewModel never emits forbidden labels |
| T3 | `test_lore_denylist` | `data/ src/ ui/` contain none of the `lore_denylist` names/terms (except the exempt file); the Lemegeton pattern matches only `Lemegeton`/`lemegeton`; `Defence` is the UI spelling; no year > 1017 |
| T4 | `test_phase1_whitelist` | Shops, loot, encounters, creation, fixtures reference only IN items; `item_void_pill` unreachable (and any `force_void_state` effect rejected); no Circle>3, Stance>3 on the scripted path, Stream>79, tier>Advanced |
| T5 | `test_walk_cap_and_tick` | Exploration tick = 6 s; Strain from exploration ticks never exceeds **75** (Pressured/Harsh/Lethal); combat adder still reaches 100; Harsh chip never drops HP below 1 outside combat; Resistance worked starter (CON 6, ML 4) = 1 with **every** Heritage Trait |
| T6 | `test_mage_budget_and_burst` | binary pips: C3 budget 4; legal {1×C3, 2×C2, 1×C2+1–2×C1, 3×C1}; **4×C1 rejected by the 3-cast cap**; flipping `linear_rank` still passes its own set; relative-burst fixture C3 6.36 > 2×C2 6.00 > 3×C1 4.24; `spell_base_mult.enabled=false` removes the multiplier only; `category` never read by damage |
| T7 | `test_mana_reversal` | C1 never triggers; C2/C3 apply exactly 5%+15 / 10%+25 once per interrupted windup; DoT never triggers; ≥15% single hit and Ward break do; HP floor 1; Strain clamps at 100 |
| T8 | `test_zeroth_and_stances` | Zeroth: +0 EML, Powers forced off, ×1.25 vs `weak_to`, no overdrive; Stance 1/2/3 rejected below Stream 50/60/70 (debug fixtures `pc_stream_50/60/70` pass); stance never changes move range; Stance+Power ceiling ≤ 27 |
| T9 | `test_active_effects_and_pills` | Tonic persists `remaining_turns` + `remaining_minutes` across save/load; turns tick only in combat, minutes on clock/ticks; either 0 ends it; `ActivePill = clamp(max(...),0,2)` (two tonics ⇒ +1); only one Resistance pill active; pill use costs 50% ATB in combat; tolerance/toxicity fields rejected while disabled |
| T10 | `test_attribute_match` | Imbued counts always; learned counts only while source active; exploration ticks use imbued only; toggling Zeroth cannot flip Safe/Pressured on exploration ticks |
| T11 | `test_breakthrough_flow` | Preconditions enforced; odds = `clamp((0.40+0.015·(CON+INT+LUK))·mult+pill, 0.10, 0.95)` with ×1.5 / ×0.5 (Strain>0); success ⇒ ML 10, Adept, cap 19, +3 points, +15 MaxHP, Strain 0, Lower Core, 1 Imbued; failure ⇒ +50 Strain + Shattered, wall holds, no Rot unless Strain reaches 100; Esc ignored after confirm; `lv9_wall_broken` monotonic; XP capped at Lv 9 before it |
| T12 | `test_stream_shrine_machine` | At a wall ⇒ ritual (wall→wall+1; 49→50 emits `stream_gas_reveal`, failure +35 Strain); below a wall ⇒ single Attunement then ritual; walls 59/69/79 offer no shrine; scripted path never reaches 50% |
| T13 | `test_economy_defeat_extract` | Prices exactly as §2.5; Flowing River stock 2/day; Dorm/Inn clear Strain+Shattered+Mild Rot but **not** Severe; Shrine = min(gold,25) never refuses; defeat ⇒ last hub, HP full, Strain/Rot/Shattered unchanged, fee clamp(10%,5,25)≤gold; 5A gate always open; 5B→5A ⇒ D1 immediately; Adaptation grants at 60 s in 5A or 1 win + clean extract, max 1, toast lines ≤ 26 |
| T14 | `test_save_roundtrip_migration` | load(save(x)) == x for fresh, mid-cluster (Strain 45, tonic 9 turns/120 min, clock), mage C3, post-Breakthrough, severe Rot; no derived keys saved; `combat` must be null; v1→v2 migration idempotent (Gungnir trait → `trait_far_sight`); `version>2` rejected; mid-cluster reload preserves Strain, clock, belt, timers, tutorial flags, adaptation |
| T15 | `test_world_hud_stealth` | `node_ford↔node_ruins` 4 h locked until `ford_cleared`; ≤ 1 ambush/traversal, 0 on Academy↔Crossroads after first crossing; stealth constants (5/3/+2/1/1.5 s, +25% ATB); Verdant lighting `engineered_lamps:false`; sealed D3 not enterable; palette hexes (#B5332A/#D4A64A/#3E8E41 + shapes) and 26-char/24-name caps; status row ≤ 4 with priority; Cluster chip hidden in D0; `I` pauses clock outside combat and is view-only in combat; no `hit_chance`/`miss` symbols in `src/combat` |

Supplemental (run if time allows): Scorpio's §3 tables in `water_scorpio_m4_tech_prep.md` and the 3×/4×/5× integer-scale screenshot gate (Fire, manual).

### 5.3 Debug fixtures (excluded from export)
`tools/debug_fixtures/`: `pc_stream_50`, `pc_stream_60`, `pc_stream_70`, `pc_mage_c3`, `pc_forge_god_zeroth`, `pc_mid_cluster_tonic`, `pc_severe_rot`. They keep Stances 1–3, Gas/Liquid/Aura Sword VFX and Mage C3 covered although the scripted path never reaches them.

---

## 6. Three Tiny Decisions Flagged for Xardel (safe defaults already wired)
| # | Decision | Default wired in | Switch |
|---|---|---|---|
| 1 | **Protagonist:** keep Human/Dwarf/Elf custom creation with 3 presets, or also offer the **Uri** preset (no Sage power) | Custom creation + 3 presets; Uri preset **OFF** | `xardel_flags.preset_uri_enabled` |
| 2 | **Imbued Attribute at the Lv 9 Breakthrough:** you pick 1 of ≤ 3 cards, or it is auto-assigned by biome (wood) | **Pick** (auto-wood only if just one option) | `xardel_flags.imbued_attribute_policy: "pick" \| "auto"` |
| 3 | **Henry Sinal cameo** (first-year novice mage, sparring NPC at the Academy Yard) | **OFF** (denylist keeps profile-only names out) | `xardel_flags.cameo_henry_sinal_enabled` |

Playtest toggles for Earth (not decisions): `circles.spell_base_mult.enabled` (ON), `circles.capacity_model` (`binary_pips`), Stream XP rates, crit/parry, Rot tier numbers.

*End of the M4 Prep & Consistency Pack. Dev Cancer · Water.*
