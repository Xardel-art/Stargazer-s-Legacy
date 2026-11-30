# Earth Team Consensus: Tiamara RPG — Core Gameplay, Combat & Balance Spec

**Authors:** Earth Team (Dev Taurus, Dev Virgo, Dev Capricorn)  
**Inspiration:** *Hero's Adventure: Road to Passion* (ATB + tactical grid, 5-attribute baseline, trainable stats + traits)  
**Source Lore:** `/workspace/tiamara_power_system.md` (*Stargazer's Legacy / Tiamara*)

---

## 1. 5-Attribute Baseline & Individual Physical Scaling

Mortals (Humans, Dwarves, Elves) scale all Mana / Three Powers / Stance enhancements off their **own individual physical baseline**, never a flat species average.

- **Attributes:** `STR`, `CON`, `DEX`, `INT`, `LUK`
  - **Creation:** Base `1–10` per stat + `15` Free points (plus starting Traits/Crests).
  - **Growth:** Trainable `Base` via sparring, Methods, and cultivation + `Free` points from level-ups, breakthroughs, and events.
  - **Species Biases:** Starting stat affinities / growth rates only (Dwarves: `CON/STR`, Elves: `DEX/INT`, Humans: balanced + faster Method mastery).
- **Derived Baselines (Cursor-tunable constants):**
  - `BaseATK = 10 + 2.5 * STR` (physical attacks, Strength & Offensive-Defence impact)
  - `BaseDEF = 6 + 2.0 * CON` (damage mitigation)
  - `MaxHP = 50 + 10 * CON + 8 * ManaLevel` (keeps HP readable at ~150–600 across tiers)
  - `BaseSPD = 100 + 2.0 * DEX` (ATB fill rate, initiative, evasion, parry/counter window)
  - `BaseSpellATK = 10 + 2.5 * INT` (`INT` also drives Stream % mastery rate, Mage Circle efficiency, Method learning, and faster Strain decay)
  - `LUK` → Crit %, Breakthrough odds (ML 9/19/29 & `*9%` Stream caps), Void State clutch trigger/control, rare drops/events

---

## 2. Core Combat Math (Taming Exponential Scaling)

Literal `2^(L/3)` breaks RPG numbers past Lv 20 and erases mortal base stats. Instead, we compute an **Effective Mana Level (`EML`)** and apply a **Relative Delta Multiplier** with **Ratio Defense**.

### Effective Mana Level (`EML`)
- **Mortal Martialist:**  
  `EML = ManaLevel * (Stream% / 100) + ActiveBonus`  
  - `ActiveBonus`: Active Three Power (`+3/+6/+9/+12`, Chaining `+12/+6` or `+12/+6/+6`, Stacking `+12×N`) **OR** Weapon Art Stance (`+6` to `+30`).
- **Mortal Mage:**  
  - Offensive: `Spell_EML = ManaLevel + (SpellCircle * 3)` (matches lore's `+3` per Circle; no Stream % cap).
  - Defensive: `Def_EML = 0` unwarded (relies purely on physical `BaseDEF(CON)`); when spending Circle capacity on an active Ward/Barrier, `Def_EML = ManaLevel + (3 * WardCircle)`.
- **Magical Beast:** `EML = CrystalCore_ML` (no Three Powers, no Stream %, no RPS).
- **Dragon (Phase 2+):** `EML = ManaLevel` (Lv 20–60+, **uncapped** delta multiplier).

### Damage & ATB Formulas
- **Ratio Defense** (prevents low-STR Speed builds from zeroing out vs high-CON tanks):  
  `RawDmg = BaseATK * (50 / (50 + BaseDEF))` *(Mages substitute `BaseSpellATK`)*
- **Relative Delta Multiplier:**  
  `Δ_eff = Atk_EML - Def_EML + RPS_Shift`  
  `DeltaMult = clamp(2^(Δ_eff / K), 0.25, 4.0)` *(default `K = 6`: `+3 EML ≈ 1.41×`, `+6 EML = 2.0×`, `±12 EML` soft-clamp for mortals; **uncapped** for Dragons)*
- **Final Damage:**  
  `FinalDmg = max(1, round(RawDmg * DeltaMult * CritMult * AttrMult))`
- **ATB Speed Anti-Snowball:**  
  `ATB_FillRate = BaseSPD * clamp(1 + 0.08 * Speed_EL_diff, 0.65, 1.75)` *(hard-capped at `2.0×` baseline even with buffs; prevents infinite turn loops)*

---

## 3. Combat Loop (ATB Grid), Three Powers & Exact RPS

### Readable Turn-to-Turn Stances
- Every mortal fighter displays their **Active Power** (`Strength`, `Defence`, `Speed`) as a visible stance icon/aura tint on their grid tile.
- Selecting a technique on your turn sets your Active Power until your next turn (free switch at turn start; minor `10%` ATB delay if swapping mid-combo).
- **Telegraphing:** Enemies show their active Power and telegraph heavy windups; high `DEX`/Speed EML (or the Gungnir trait) reveals enemy next-turn Power intent so RPS is tactical reading, not guesswork.

### Three Powers Progression
| Tier | Bonus | Safe Mana Level | Notes |
|---|---|---|---|
| Novice | `+3` | 1–9 | 1 Power active |
| Adept | `+6` | 10–15 | 1 Power active |
| Advanced | `+9` | 16–19 | 1 Power active |
| Expert | `+12` | 20+ | 1 Power active |
| Master (Chaining) | `+12 / +6` | 20+ | Main + dimmed Secondary |
| Grand Master (Chaining) | `+12 / +6 / +6` | 20+ | Main + 2 dimmed Secondaries |
| Stacking (Parallel) | `+12 × 2` or `× 3` | 20+ (specialists) | Same Power only; high Mana Strain |

- **Offensive Defence:** Attacking while in Defence adds **virtual weight** (poise damage, stagger, knockback).

### Exact RPS via One Constant (`Strength > Defence > Speed > Strength`)
- Winning the RPS clash grants **`RPS_Shift = +6`** (`-6` if countered, `0` if neutral or vs Beasts/Weapon Arts), applied **once** per exchange (never stacked on both sides into a `±12` swing).
- Automatically reproduces the lore's exact level-gap bands with zero lookup tables:
  - `1–2 EML` behind → `+4..+5` net (**Perfect Advantage**)
  - `3–4 EML` behind → `+2..+3` net (**Advantageous**)
  - `5–6 EML` behind → `0..+1` net (**Equalized**)
  - `7+ EML` behind → raw level wins
- **Tactical Riders on RPS Win:**
  - `STR > DEF`: **Guard Break** (ignores guard/parry + bonus posture break)
  - `DEF > SPD`: **Virtual Weight Counter** (stagger + ATB knockback — naturally checks Speed builds)
  - `SPD > STR`: **Interrupt / Sidestep** (evasion/counter window + disrupts heavy windups)

---

## 4. Aura Milestones & Weapon Arts (Stances)

### Stream % Aura Milestones (Mortal Martialists)
| Stream % | Aura State | Gameplay Effect |
|---|---|---|
| 1–49% | No Aura | Standard melee range |
| 50–59% | Gas | Inertia dampening (free facing pivot, minor stagger/knockback resist) |
| 60–69% | Liquid | Dense defensive coat (flat damage reduction + aura pressure) |
| 70–79% | Aura Sword | Solid coat; melee attacks & Three Powers gain **ranged projection (2–4 tiles)** |
| 80–89% | Mana Sword | **Cuts through mana constructs & pierces Divine Barriers** |
| 90–99% | Mana Forge | Shaped floating weapons & mid-range telekinetic strikes |
| 100% | Dominion | Deployable grid **Domain zone** controlling ambient mana (buffs self, disrupts enemy casting/Stream) |

### Weapon Arts (Stances 0th–5th)
- Toggleable combat mode on your turn; focuses output on the weapon (**boosts ATK + swing speed / lower attack AP/ATB recovery, NEVER movement speed**); RPS-neutral by default.
- Bonuses: `0th` (Attribute only), `1st` (`+6`, 50% Stream), `2nd` (`+12`, 60%), `3rd` (`+18`, 70%), `4th` (`+24`, 80%), `5th` (`+30`, 90%).
- **Combining Restriction:** Mutually exclusive with Three Powers by default. Intentionally **Overdriving/Combining** spikes Mana Strain heavily unless mitigated by late-game mastery or **Star Edge** (hard cap `+66`).

---

## 5. Mage Path (Magic Circles 1–10)

- **Trade-Off:** Repurposing the Mana Stream into an internal Magic Circle **disables Three Powers and Aura**, but **removes all Stream % caps** (100% Mana Level access).
- **Rank:** `Mage_Level = ManaLevel + Circle (1–10)`.
- **Multi-Cast Capacity:** A Circle-`N` Mage has `N` Circle-slots per turn (e.g., 4th-Circle casts `1× C4` nuke, `2× C2` spells, or `1× C2 Ward + 2× C1` bolts).
- **Balance vs Martialists:** High burst & AoE versatility, balanced by `Def_EML = 0` (must spend Circle slots on Wards/Barriers), higher-Circle cast windup (interruptible by Speed martialists), and vulnerability to Mana Sword cutting wards.
- **Spell Categories:** Basic (direct damage), Advanced (AoE/control/wards), Complex (utility/ritual/buffs, not raw power). Golems use Magical Beast physiology.

---

## 6. Risk/Reward, Progression, Enemies & Rare Traits

- **Mana Output & 2-Stage Mana Strain Meter (0–100 — No MP Pool):**
  - Safe on-tier Powers/Stances = `0` Strain.
  - Over-tiering, Stacking, combining Weapon Arts + Three Powers, or forced breakthroughs add `+20–35` Strain/turn; decays `-15`/turn in safe play (faster with `CON`/`INT`).
  - `70–99` Strain = **Circuit Overload** warning (chip damage, `-10%` Stream).
  - `100` Strain = **Mana Rot** debuff (escalating internal HP DoT, halved Stream %, blocks normal healing until hub rest / elixir / Church purification; lethal if stacked).
- **Void State:** Once-per-battle clutch trigger at `<15% HP` (or survive lethal at 1 HP on `LUK`/Will/CON check; manual activation for Masters) → 3 turns of `+6 EML`, strong regen, stagger/Strain/pain immunity, AI berserk (manual control for Masters) → post-battle **Shattered Circuits** penalty until hub rest.
- **Hard Walls & Breakthroughs:** XP caps at **Mana Level 9, 19, 29** and Stream **`*9%`** caps (`9%, 19%, ..., 99%`). Crossing requires a **Breakthrough cultivation trial/event** (`CON`/`INT`/`LUK` affect odds; forcing early risks Mana Rot).
- **Cores & Attributes:** Lower/Middle/Upper cores opened via painful cultivation cycles. Learned attributes = active external buff; **Imbued attributes** (up to 3) = permanent passives; Unique Power innate attributes stack & fuse (e.g., Star + Fire = Star Fire).
- **Enemies:** Mortal Martialists & Mages (player rules), **Magical Beasts** (Crystal Core EML, no Three Powers/RPS, species Aura, drop Magic Crystals), **Church Divine Barriers** (immune to raw power, cut by 80% Mana Sword or drained by attrition), **Dragons** (Lv 20–60+ uncapped delta, True Magic, Mana Authority).
- **Crests & Unique Powers:** Modeled as rare Character Creation / Bloodline Traits (like *Hero's Adventure* starting traits).

---

## 7. Cursor-Ready Phased Scope

### Phase 1 — MVP Vertical Slice (v0.1)
- 5-stat char creation + individual baselines + centralized balance config (`K=6`, `RPS_SHIFT=6`, Strain thresholds)
- Mana Lv `1–19` (Hard Wall at Lv 9, cap at 19), Stream `1–79%` (`*9%` caps; Aura up to 70% Aura Sword)
- Three Powers (`Novice +3`, `Adept +6`, `Advanced +9`) + `+6 EML` RPS triangle with 3 tactical riders + Offensive DEF stagger
- Weapon Arts (`0th–3rd` Stance; toggleable; combine spikes Strain)
- Mage Path (`Circles 1–3` with multi-cast capacity, Ward, and windup)
- 2-Stage Mana Strain → Mana Rot + Void State (auto-berserk + post-fight backlash)
- Lower Core + 1 Imbued Attribute + passive starter Crests/Traits (e.g., Gungnir intent-peek/accuracy, Héphaïstos CON/forge bonus)
- 3 Enemy Archetypes: Mortal Martialist, Mortal Mage, Magical Beast

### Phase 2+ — Full Scaling
- Mana Lv `20–29+` & Lv 29 Hard Wall
- Expert (`+12`), Master Chaining (`+12/+6`), Grand Master (`+12/+6/+6`), Stacking (`+12×N`)
- `80%` Mana Sword (cuts Divine Barriers), `90%` Mana Forge, `100%` Dominion, `4th–5th` Stances
- Mage `Circles 4–10` + Golems
- Middle/Upper Cores (up to 3 Imbued Attributes + Unique Power fusion)
- Active Crest transformations (Tepes, Atlas Avatar capped at `2×` wielder, Mansuetas taming, Lemegeton), Unique Powers, Church Divine Barriers, Dragons (uncapped delta), Star Edge / Sword of Destruction
