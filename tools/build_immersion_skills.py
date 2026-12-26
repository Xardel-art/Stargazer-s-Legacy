#!/usr/bin/env python3
"""Write data/immersion_skills.json from the locked 16-skill catalog."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "immersion_skills.json"

PILLARS = [
    ("crafting_artisan", "Crafting & Artisan", [
        "smithing_brasscraft", "alchemy_pillcraft", "cooking_campcraft", "runecraft_inscription",
    ]),
    ("gathering_wilderness", "Gathering & Wilderness", [
        "mining_prospecting", "herbalism_foraging", "logging_fishing", "beast_taming_tracking",
    ]),
    ("social_streetwise", "Social & Streetwise", [
        "bartering_guildcraft", "appraisal_relic_lore", "stealth_larceny", "etiquette_performance",
    ]),
    ("scholarly_arcane", "Scholarly & Arcane", [
        "medicine_triage", "aura_tempering", "history_ancient_script", "tactics_cartography",
    ]),
]

# Situla starter masters plus a Sadalsuud regional master for every skill.
SKILLS = [
    {
        "id": "smithing_brasscraft",
        "name": "Smithing & Brasscraft",
        "short_name": "SMITHING",
        "pillar": "crafting_artisan",
        "summary": "Forge, temper, and upgrade arms, armour, and brass fittings.",
        "masters": [
            ("npc_situla_doran", "Doran Brassanvil", "situla", "starter"),
            ("npc_situla_bren", "Master Bren", "situla", "starter"),
            ("npc_sadalsuud_brann_hearth", "Brann Hearthcoil", "sadalsuud", "regional"),
        ],
        "actions": [("anvil_drill", "Work the village anvil", "guided"), ("temper_edge", "Temper a field edge", "field")],
        "stat": "atk",
        "level_amounts": [1, 1, 2, 2, 3],
        "level_labels": ["+1 ATK from honest fittings", "+1 ATK temper", "+2 ATK brass edge", "+2 ATK rivet set", "+3 ATK master temper"],
        "lore": ("npc_situla_thal", "situla", "item_academy_sword", 1),
        "legend_name": "Kael Hearth-Anvil",
        "legend_title": "Hearth-Anvil of the Delta",
        "legend_perk": ("legend_smith_atk", "+6 ATK and +4 DEF from legendary fittings", "atk", 6),
        "capability": ("masterwork_temper", "Masterwork Temper", "Once per rest, raise a weapon or armour piece as if two smith levels higher."),
    },
    {
        "id": "alchemy_pillcraft",
        "name": "Alchemy & Pillcraft",
        "short_name": "ALCHEMY",
        "pillar": "crafting_artisan",
        "summary": "Brew healing tonics, core elixirs, poisons, and stat pills.",
        "masters": [
            ("npc_situla_mera", "Sister Mera", "situla", "starter"),
            ("npc_sadalsuud_ysolde_still", "Ysolde Reedstill", "sadalsuud", "regional"),
        ],
        "actions": [("cup_brew", "Brew at the Cupbearer bench", "guided"), ("field_tonic", "Steep a field tonic", "field")],
        "stat": "heal",
        "level_amounts": [0.04, 0.06, 0.08, 0.10, 0.12],
        "level_labels": ["Tonics heal 4% more", "Tonics heal 6% more", "Tonics heal 8% more", "Tonics heal 10% more", "Tonics heal 12% more"],
        "lore": ("npc_situla_sela", "situla_herbalist_hut", "plant_dewcap_moss", 2),
        "legend_name": "Ysolde Reed-Still",
        "legend_title": "Reed-Still of the Low Canal",
        "legend_perk": ("legend_alchemy_heal", "Crafted draughts restore 25% more HP", "heal", 0.25),
        "capability": ("core_elixir", "Core Elixir", "Brew a mana-core elixir that restores reserve without a shop flask."),
    },
    {
        "id": "cooking_campcraft",
        "name": "Cooking & Campcraft",
        "short_name": "COOKING",
        "pillar": "crafting_artisan",
        "summary": "Prepare meals for buffs, camp recovery, and NPC gifts.",
        "masters": [
            ("npc_situla_marta", "Marta Hearthkettle", "situla", "starter"),
            ("npc_sadalsuud_brann_kettle", "Brann Kettleward", "sadalsuud", "regional"),
        ],
        "actions": [("hearth_pot", "Stir Marta's hearth pot", "guided"), ("camp_stew", "Cook a canal-camp stew", "field")],
        "stat": "rest_hp",
        "level_amounts": [4, 6, 8, 10, 12],
        "level_labels": ["Rest restores +4 HP", "Rest restores +6 HP", "Rest restores +8 HP", "Rest restores +10 HP", "Rest restores +12 HP"],
        "lore": ("npc_situla_thal", "situla_tea_hearth", "item_crossroads_tonic", 1),
        "legend_name": "Brann Camp-Kettle",
        "legend_title": "Camp-Kettle of the Reed Road",
        "legend_perk": ("legend_cook_rest", "Camp rest restores +28 HP and a meal buff", "rest_hp", 28),
        "capability": ("legend_feast", "Reed-Road Feast", "Cook a feast that gifts affinity and a lasting camp recovery buff."),
    },
    {
        "id": "runecraft_inscription",
        "name": "Runecraft & Inscription",
        "short_name": "RUNECRAFT",
        "pillar": "crafting_artisan",
        "summary": "Scribe talismans, gear inlays, and old rune scrolls with internal mana.",
        "masters": [
            ("npc_situla_tovin", "Tovin Copperknob", "situla", "starter"),
            ("npc_sadalsuud_sareth_ink", "Sareth Inkvein", "sadalsuud", "regional"),
        ],
        "actions": [("brass_inlay", "Inlay a brass lock-plate", "guided"), ("scribe_slip", "Scribe a practice rune slip", "field")],
        "stat": "rune",
        "level_amounts": [1, 1, 2, 2, 3],
        "level_labels": ["+1 RUNE", "+1 RUNE from clean strokes", "+2 RUNE inlay", "+2 RUNE from old slips", "+3 RUNE master inscription"],
        "lore": ("npc_situla_thal", "situla_elder_cottage", "item_academy_sword", 1),
        "legend_name": "Sareth Ink-Vein",
        "legend_title": "Ink-Vein of the First Locks",
        "legend_perk": ("legend_rune", "+6 RUNE from legendary inscription", "rune", 6),
        "capability": ("living_inlay", "Living Inlay", "Seat a talisman inlay that holds through a fight without a spare scroll."),
    },
    {
        "id": "mining_prospecting",
        "name": "Mining & Prospecting",
        "short_name": "MINING",
        "pillar": "gathering_wilderness",
        "summary": "Extract ore, coal, and brass-grade minerals; reveal hidden deposits.",
        "masters": [
            ("npc_situla_halda", "Halda Greymill", "situla", "starter"),
            ("npc_sadalsuud_orrik_lamp", "Orrik Deeplamp", "sadalsuud", "regional"),
        ],
        "actions": [("mill_tailings", "Sort mill tailings for ore", "guided"), ("bank_chip", "Chip a canal-bank seam", "field")],
        "stat": "gold_find",
        "level_amounts": [1, 2, 2, 3, 4],
        "level_labels": ["+1 gold from spare ore", "+2 gold from spare ore", "+2 gold and a clearer seam", "+3 gold from brass-grade chips", "+4 gold from a true vein"],
        "lore": ("npc_situla_bren", "situla_mill_interior", "item_academy_sword", 1),
        "legend_name": "Orrik Deep-Lamp",
        "legend_title": "Deep-Lamp of the Hidden Seam",
        "legend_perk": ("legend_mining", "+10 gold whenever a deposit yields", "gold_find", 10),
        "capability": ("reveal_deposit", "Reveal Deposit", "Read a hidden seam on the current map and mark it for later work."),
    },
    {
        "id": "herbalism_foraging",
        "name": "Herbalism & Foraging",
        "short_name": "HERBALISM",
        "pillar": "gathering_wilderness",
        "summary": "Identify and harvest medicinal plants, marsh-reeds, and rare reagents.",
        "masters": [
            ("npc_situla_sela", "Sela Marshwhisper", "situla", "starter"),
            ("npc_sadalsuud_liora_marsh", "Liora Marshcrown", "sadalsuud", "regional"),
        ],
        "actions": [("hut_sort", "Sort Sela's drying racks", "guided"), ("reed_cut", "Cut marsh-reeds by the flats", "field")],
        "stat": "gather_qty",
        "level_amounts": [0, 0, 1, 1, 1],
        "level_labels": ["Identify common marsh plants", "Safer harvest window", "+1 herb on a successful gather", "+1 herb and rarer finds", "+1 herb and named reagents"],
        "lore": ("npc_situla_mera", "situla", "plant_dewcap_moss", 2),
        "legend_name": "Liora Marsh-Crown",
        "legend_title": "Marsh-Crown of the Reed Flats",
        "legend_perk": ("legend_herb", "+2 herbs on every successful gather", "gather_qty", 2),
        "capability": ("rare_reagent", "Rare Reagent Cut", "Once per day, force a rare reagent from a known plant node."),
    },
    {
        "id": "logging_fishing",
        "name": "Logging & Fishing",
        "short_name": "FISHING",
        "pillar": "gathering_wilderness",
        "summary": "Gather timber and catch canal or river fish for cooking, bait, and trade.",
        "masters": [
            ("npc_situla_kale", "Kale Polewater", "situla", "starter"),
            ("npc_situla_oren", "Oren of the Reeds", "situla", "starter"),
            ("npc_sadalsuud_pell_tide", "Pell Tideaxe", "sadalsuud", "regional"),
        ],
        "actions": [("dock_line", "Work Kale's dock line", "guided"), ("reed_cast", "Cast from the ferry shallows", "field")],
        "stat": "sell",
        "level_amounts": [0.03, 0.04, 0.05, 0.06, 0.08],
        "level_labels": ["Fish and timber sell 3% higher", "Sell 4% higher", "Sell 5% higher", "Sell 6% higher", "Sell 8% higher"],
        "lore": ("npc_situla_oren", "situla", "item_crossroads_tonic", 1),
        "legend_name": "Pell Tide-Axe",
        "legend_title": "Tide-Axe of the Open Ferry",
        "legend_perk": ("legend_fish", "Catch and timber sales pay 18% more", "sell", 0.18),
        "capability": ("night_weir", "Night Weir", "Set a weir that yields a cooking fish even after dusk."),
    },
    {
        "id": "beast_taming_tracking",
        "name": "Beast Taming & Tracking",
        "short_name": "TRACKING",
        "pillar": "gathering_wilderness",
        "summary": "Read tracks, calm or bait wildlife, and train animal companions.",
        "masters": [
            ("npc_situla_pip", "Pip Mudboots", "situla", "starter"),
            ("npc_situla_oren", "Oren of the Reeds", "situla", "starter"),
            ("npc_sadalsuud_neme_track", "Neme Tracksilent", "sadalsuud", "regional"),
        ],
        "actions": [("print_read", "Read prints by the wolf corner", "guided"), ("bait_calm", "Bait and calm a reed animal", "field")],
        "stat": "track",
        "level_amounts": [1, 1, 1, 2, 2],
        "level_labels": ["Read fresh tracks", "Calm a skittish animal", "Bait holds longer", "Companion training opens", "Wildlife reads you as known"],
        "lore": ("npc_situla_veyra", "situla", "item_crossroads_tonic", 1),
        "legend_name": "Neme Track-Silent",
        "legend_title": "Track-Silent of the Timber Edge",
        "legend_perk": ("legend_track", "Wildlife notice range shrinks and bait never startles", "track", 3),
        "capability": ("bond_companion", "Bond Companion", "Keep one calmed animal as a travelling companion on valley roads."),
    },
    {
        "id": "bartering_guildcraft",
        "name": "Bartering & Guildcraft",
        "short_name": "BARTER",
        "pillar": "social_streetwise",
        "summary": "Win better buy and sell rates, bulk contracts, and hidden Guild stock.",
        "masters": [
            ("npc_situla_orlo", "Orlo Pinchcup", "situla", "starter"),
            ("npc_sadalsuud_dorr_scale", "Dorr Canalscale", "sadalsuud", "regional"),
        ],
        "actions": [("pinch_haggle", "Haggle Orlo's stall prices", "guided"), ("bulk_tally", "Tally a bulk canal contract", "field")],
        "stat": "buy",
        "level_amounts": [0.03, 0.04, 0.05, 0.07, 0.09],
        "level_labels": ["Buy prices 3% lower", "Buy 4% lower", "Buy 5% lower", "Buy 7% lower", "Buy 9% lower and Guild stock opens"],
        "lore": ("npc_situla_thal", "sadalsuud", "item_crossroads_tonic", 1),
        "legend_name": "Dorr Canal-Scale",
        "legend_title": "Canal-Scale of the Twelve Quays",
        "legend_perk": ("legend_barter", "Buy 15% cheaper and sell 15% higher", "buy", 0.15),
        "capability": ("guild_contract", "Guild Contract", "Open a hidden Guild stock line in Sadalsuud once per day."),
    },
    {
        "id": "appraisal_relic_lore",
        "name": "Appraisal & Relic Lore",
        "short_name": "APPRAISAL",
        "pillar": "social_streetwise",
        "summary": "Identify unknown loot, spot forgeries, and uncover hidden gear stats.",
        "masters": [
            ("npc_situla_orlo", "Orlo Pinchcup", "situla", "starter"),
            ("npc_sadalsuud_venn_glass", "Venn Glasseye", "sadalsuud", "regional"),
        ],
        "actions": [("stall_eye", "Appraise Orlo's oddments", "guided"), ("relic_glance", "Read a canal-found relic", "field")],
        "stat": "appraise",
        "level_amounts": [1, 1, 2, 2, 3],
        "level_labels": ["Spot crude forgeries", "Name common relics", "Uncover one hidden gear stat", "Read old maker marks", "Appraise sealed loot on sight"],
        "lore": ("npc_situla_thal", "situla_elder_cottage", "item_academy_sword", 1),
        "legend_name": "Venn Glass-Eye",
        "legend_title": "Glass-Eye of the Sealed Lots",
        "legend_perk": ("legend_appraise", "Unknown loot reveals every hidden stat", "appraise", 5),
        "capability": ("true_lot", "True Lot", "Appraise a sealed lot and refuse a forgery before gold changes hands."),
    },
    {
        "id": "stealth_larceny",
        "name": "Stealth & Larceny",
        "short_name": "STEALTH",
        "pillar": "social_streetwise",
        "summary": "Pick pockets, work locks, sneak, and keep night stashes.",
        "masters": [
            ("npc_situla_veyra", "Veyra Lockguard", "situla", "starter"),
            ("npc_sadalsuud_iri_latch", "Iri Nightlatch", "sadalsuud", "regional"),
        ],
        "actions": [("lock_drill", "Drill Veyra's practice lock", "guided"), ("night_stash", "Hide a night stash", "field")],
        "stat": "stealth",
        "level_amounts": [1, 1, 1, 2, 2],
        "level_labels": ["Watchers lose 1 tile of notice", "Locks yield more cleanly", "Night stashes stay hidden", "Notice range -2", "Sneak holds through lit edges"],
        "lore": ("npc_situla_orlo", "situla", "item_crossroads_tonic", 1),
        "legend_name": "Iri Night-Latch",
        "legend_title": "Night-Latch of the Quiet Quay",
        "legend_perk": ("legend_stealth", "Watchers lose 3 tiles of notice at night", "stealth", 3),
        "capability": ("silent_latch", "Silent Latch", "Open a practice or field lock without raising a Suspicious mark."),
    },
    {
        "id": "etiquette_performance",
        "name": "Etiquette & Performance",
        "short_name": "ETIQUETTE",
        "pillar": "social_streetwise",
        "summary": "Win over nobles, elders, and crowds; unlock dialogue, passage, and affinity.",
        "masters": [
            ("npc_situla_thal", "Elder Thal", "situla", "starter"),
            ("npc_sadalsuud_aurel_voice", "Aurel Passagevoice", "sadalsuud", "regional"),
        ],
        "actions": [("elder_form", "Practice Elder Thal's water-right forms", "guided"), ("square_tale", "Tell a square-side tale", "field")],
        "stat": "affinity",
        "level_amounts": [1, 1, 2, 2, 3],
        "level_labels": ["Elders hear you out", "Crowds warm faster", "+2 affinity from a proper greeting", "Passage talk opens sooner", "+3 affinity and treaty courtesy"],
        "lore": ("npc_sadalsuud_clerk", "sadalsuud", "item_crossroads_tonic", 1),
        "legend_name": "Aurel Passage-Voice",
        "legend_title": "Passage-Voice of the Twelve Seats",
        "legend_perk": ("legend_etiquette", "+6 affinity and treaty courtesy with elders", "affinity", 6),
        "capability": ("treaty_plea", "Treaty Plea", "Invoke passage courtesy to open a closed dialogue or gate talk."),
    },
    {
        "id": "medicine_triage",
        "name": "Medicine & Field Triage",
        "short_name": "MEDICINE",
        "pillar": "scholarly_arcane",
        "summary": "Treat wounds, bleed, and poison outside combat; heal sick NPCs.",
        "masters": [
            ("npc_situla_mera", "Sister Mera", "situla", "starter"),
            ("npc_sadalsuud_miri_thread", "Miri Fieldthread", "sadalsuud", "regional"),
        ],
        "actions": [("well_triage", "Triage at Sister Mera's well", "guided"), ("field_bind", "Bind a field wound", "field")],
        "stat": "field_heal",
        "level_amounts": [2, 3, 4, 5, 6],
        "level_labels": ["Field bind restores +2 HP", "+3 HP", "+4 HP", "+5 HP", "+6 HP and cleaner poison care"],
        "lore": ("npc_situla_sela", "situla_herbalist_hut", "plant_dewcap_moss", 2),
        "legend_name": "Miri Field-Thread",
        "legend_title": "Field-Thread of the Open Well",
        "legend_perk": ("legend_medicine", "Field triage restores +16 HP and clears bleed", "field_heal", 16),
        "capability": ("village_round", "Village Round", "Treat a sick villager and restore their day's work."),
    },
    {
        "id": "aura_tempering",
        "name": "Aura Tempering & Meditation",
        "short_name": "AURA",
        "pillar": "scholarly_arcane",
        "summary": "Recover the internal mana core faster, rest more cleanly, and grasp Methods.",
        "masters": [
            ("npc_situla_bren", "Master Bren", "situla", "starter"),
            ("npc_sadalsuud_quin_still", "Quin Corestill", "sadalsuud", "regional"),
        ],
        "actions": [("lock_breath", "Breathe with the mill wheel", "guided"), ("core_sit", "Sit a core meditation", "field")],
        "stat": "mana_regen",
        "level_amounts": [0.02, 0.03, 0.04, 0.05, 0.06],
        "level_labels": ["Mana regen +2%", "Mana regen +3%", "Mana regen +4%", "Mana regen +5%", "Mana regen +6% and cleaner rest"],
        "lore": ("npc_situla_thal", "situla_elder_cottage", "item_crossroads_tonic", 1),
        "legend_name": "Quin Core-Still",
        "legend_title": "Core-Still of the Quiet Lock",
        "legend_perk": ("legend_aura", "Mana regen +12% and Method study comes faster", "mana_regen", 0.12),
        "capability": ("core_stillness", "Core Stillness", "Once per day, meditate to refill a large share of the mana core."),
    },
    {
        "id": "history_ancient_script",
        "name": "History & Ancient Script",
        "short_name": "HISTORY",
        "pillar": "scholarly_arcane",
        "summary": "Decipher constellation myths, stone tablets, and old kingdom ledgers.",
        "masters": [
            ("npc_situla_thal", "Elder Thal", "situla", "starter"),
            ("npc_sadalsuud_helun_tablet", "Helun Tabletreader", "sadalsuud", "regional"),
        ],
        "actions": [("cottage_ledger", "Read Elder Thal's water ledgers", "guided"), ("tablet_rub", "Take a rubbing from old stone", "field")],
        "stat": "knowledge",
        "level_amounts": [1, 1, 1, 2, 2],
        "level_labels": ["+1 Knowledge", "+1 Knowledge from ledgers", "+1 Knowledge from tablets", "+2 Knowledge", "+2 Knowledge and old myth names"],
        "lore": ("npc_situla_thal", "situla_elder_cottage", "item_academy_sword", 1),
        "legend_name": "Helun Tablet-Reader",
        "legend_title": "Tablet-Reader of the First Delta",
        "legend_perk": ("legend_history", "+4 Knowledge and sealed ledgers open", "knowledge", 4),
        "capability": ("read_tablet", "Read Tablet", "Decipher a sealed stone or ledger that ordinary eyes skip."),
    },
    {
        "id": "tactics_cartography",
        "name": "Tactics & Cartography",
        "short_name": "TACTICS",
        "pillar": "scholarly_arcane",
        "summary": "Travel the overworld faster, spot ambushes early, and mark hidden POIs.",
        "masters": [
            ("npc_situla_veyra", "Veyra Lockguard", "situla", "starter"),
            ("npc_sadalsuud_joren_ford", "Joren Fordmap", "sadalsuud", "regional"),
        ],
        "actions": [("lock_watch", "Stand Veyra's lock watch", "guided"), ("path_sketch", "Sketch a canal path", "field")],
        "stat": "travel",
        "level_amounts": [0, 0, 1, 1, 1],
        "level_labels": ["Mark a local path", "Spot a noisy ambush sooner", "Travel 1 hour faster on known roads", "Hidden POIs sketch themselves", "Travel 1 hour faster and ambush odds fall"],
        "lore": ("npc_situla_oren", "reed_flats", "item_crossroads_tonic", 1),
        "legend_name": "Joren Ford-Map",
        "legend_title": "Ford-Map of the Five Crossings",
        "legend_perk": ("legend_tactics", "Known roads cost 2 fewer hours and ambushes show early", "travel", 2),
        "capability": ("war_sketch", "War Sketch", "Before a fight, mark one foe tile and gain a first-turn read."),
    },
]


def master_row(entry):
    npc_id, name, settlement, role = entry
    return {"npc_id": npc_id, "name": name, "settlement": settlement, "role": role}


def build_skill(raw: dict) -> dict:
    lore_npc, visit_zone, item_id, item_qty = raw["lore"]
    starter = next(m for m in raw["masters"] if m[3] == "starter")
    levels = []
    for i, amount in enumerate(raw["level_amounts"], start=1):
        levels.append({
            "level": i,
            "perk": {
                "id": f"{raw['id']}_lv{i}",
                "label": raw["level_labels"][i - 1],
                "stat": raw["stat"],
                "amount": amount,
            },
        })
    perk_id, perk_label, perk_stat, perk_amount = raw["legend_perk"]
    cap_id, cap_label, cap_summary = raw["capability"]
    return {
        "id": raw["id"],
        "name": raw["name"],
        "short_name": raw["short_name"],
        "pillar": raw["pillar"],
        "summary": raw["summary"],
        "masters": [master_row(m) for m in raw["masters"]],
        "practice_actions": [
            {"id": f"{raw['id']}_{aid}", "label": label, "kind": kind, "xp": 12 if kind == "guided" else 10}
            for aid, label, kind in raw["actions"]
        ],
        "levels": levels,
        "legend_quest": {
            "id": f"legend_{raw['id']}",
            "title": f"Steps of {raw['legend_name']}",
            "legend_name": raw["legend_name"],
            "legend_era": "before 2026 of the Tiamat calendar",
            "stages": [
                {
                    "id": "discover",
                    "name": "Discover the Legend",
                    "summary": f"Hear how {raw['legend_name']} kept this craft before 2026 of the Tiamat calendar.",
                    "requires": {
                        "min_level": 5,
                        "min_practice": 30,
                        "lore_npc_id": lore_npc,
                    },
                },
                {
                    "id": "walk",
                    "name": "Walk Their Steps",
                    "summary": f"Repeat the field work {raw['legend_name']} demanded, with tools and a visited mark.",
                    "requires": {
                        "min_level": 5,
                        "min_practice": 40,
                        "visit_zone": visit_zone,
                        "item_id": item_id,
                        "item_qty": item_qty,
                    },
                },
                {
                    "id": "trial",
                    "name": "The Legendary Trial",
                    "summary": f"Stand the culminating trial of {raw['legend_name']} before the village master.",
                    "requires": {
                        "min_level": 5,
                        "min_practice": 48,
                        "gold_min": 20,
                        "master_npc_id": starter[0],
                    },
                },
            ],
        },
        "legend": {
            "title": raw["legend_title"],
            "perk": {
                "id": perk_id,
                "label": perk_label,
                "stat": perk_stat,
                "amount": perk_amount,
            },
            "capability": {"id": cap_id, "label": cap_label, "summary": cap_summary},
            "mastery_boost": 8,
        },
    }


def main() -> None:
    skills = [build_skill(row) for row in SKILLS]
    doc = {
        "$schema": "schemas/immersion_skills.schema.json",
        "id": "immersion_skills",
        "phase": 1,
        "year_sc": 1017,
        "regular_max_level": 5,
        "xp_to_reach": [0, 0, 48, 120, 216, 360],
        "practice_xp": {"guided": 12, "field": 10, "legend_step": 0},
        "pillars": [{"id": pid, "name": name, "skill_ids": ids} for pid, name, ids in PILLARS],
        "skills": skills,
    }
    OUT.write_text(json.dumps(doc, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {OUT} ({len(skills)} skills)")


if __name__ == "__main__":
    main()
