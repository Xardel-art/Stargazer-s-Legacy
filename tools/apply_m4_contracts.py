#!/usr/bin/env python3
"""Drop Milestone 4 contracts from docs/tiamara_m4_prep_pack.md into data/ and schemas/.

Idempotent. Xardel's three optional flags are written ON (preset, auto imbue, cameo).
"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PACK = ROOT / "docs" / "tiamara_m4_prep_pack.md"

TILES_CIVIL = {
    "#": "wall",
    "T": "timber",
    "P": "timber",
    "C": "crate",
    "L": "lamp",
    "B": "boiler",
    "N": "timber",
    "X": "wall",
    "A": "crate",
    ".": "stone",
    ",": "dirt",
    "^": "dais",
    "D": "stone",
    "K": "stone",
    "R": "dais",
    "G": "dirt",
    "M": "dais",
    "Y": "stone",
    "O": "dirt",
    "!": "stone",
    "I": "stone",
}
BLOCKED = ["#", "T", "P", "C", "L", "B", "N", "X", "A"]
TILES_WILD = {k: v for k, v in TILES_CIVIL.items() if k not in ("L", "B")}


def load(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def dump(path: Path, doc) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def json_blocks(text: str) -> list:
    blocks = []
    cursor = 0
    while True:
        start = text.find("```json", cursor)
        if start < 0:
            break
        start = text.find("\n", start) + 1
        end = text.find("```", start)
        blocks.append(json.loads(text[start:end]))
        cursor = end + 3
    return blocks


def deep_merge(base, overlay):
    for key, value in overlay.items():
        if isinstance(value, dict) and isinstance(base.get(key), dict):
            deep_merge(base[key], value)
        else:
            base[key] = value


def tighten(schema):
    if isinstance(schema, dict):
        if schema.get("type") == "object" and "properties" in schema and "additionalProperties" not in schema:
            schema["additionalProperties"] = False
        for value in schema.values():
            tighten(value)
    elif isinstance(schema, list):
        for value in schema:
            tighten(value)


def append_rules() -> None:
    rules = ROOT / ".cursorrules"
    text = rules.read_text(encoding="utf-8")
    if "## M4 DELTA" in text:
        return
    pack = PACK.read_text(encoding="utf-8")
    start = pack.find("## M4 DELTA")
    end = pack.find("```", start)
    delta = pack[start:end].strip() + "\n"
    rules.write_text(text.rstrip() + "\n\n" + delta, encoding="utf-8")


def blank_map(w: int, h: int, fill: str, specials: dict) -> list:
    grid = []
    for y in range(h):
        row = []
        for x in range(w):
            row.append("#" if x == 0 or y == 0 or x == w - 1 or y == h - 1 else fill)
        grid.append(row)
    for (x, y), ch in specials.items():
        if 0 <= x < w and 0 <= y < h:
            grid[y][x] = ch
    return ["".join(row) for row in grid]


def paint(rows: list, cells: list, ch: str) -> list:
    grid = [list(row) for row in rows]
    h = len(grid)
    w = len(grid[0]) if h else 0
    for x, y in cells:
        if 0 <= x < w and 0 <= y < h and grid[y][x] != "#":
            grid[y][x] = ch
    return ["".join(row) for row in grid]


def pillar_cells(w: int, h: int) -> list:
    xs = []
    x = 2
    step = 2
    while x < w - 2:
        xs.append(x)
        x += step
        step = 3 if step == 2 else 2
    ys = []
    y = 2
    step = 3
    while y < h - 2:
        ys.append(y)
        y += step
        step = 2 if step == 3 else 3
    cells = []
    for py in ys:
        for px in xs:
            if 16 <= py <= 20:
                continue
            if px >= 21 and py >= 20:
                continue
            cells.append((px, py))
    return cells


def ensure_map(zone: dict, fill: str, specials: dict, wild: bool) -> None:
    if zone.get("rows"):
        return
    w = int(zone["size"]["w"])
    h = int(zone["size"]["h"])
    marks = dict(specials)
    for exit_row in zone.get("exits", []):
        if "x" in exit_row and "y" in exit_row:
            marks.setdefault((int(exit_row["x"]), int(exit_row["y"])), "G" if wild else ".")
    zone["rows"] = blank_map(w, h, fill, marks)
    zone["tiles"] = TILES_WILD if wild else TILES_CIVIL
    zone["blocked"] = [ch for ch in BLOCKED if ch in zone["tiles"]]
    zone.setdefault("spawn", {"x": 4, "y": 4})
    zone.setdefault("elevation", {})


def ability(doc_id: str, name: str, kind: str, phase: int) -> dict:
    return {
        "$schema": "schemas/ability.schema.json",
        "id": doc_id,
        "display_name": name,
        "kind": kind,
        "phase": phase,
    }


def main() -> None:
    append_rules()
    blocks = json_blocks(PACK.read_text(encoding="utf-8"))
    if len(blocks) < 8:
        raise SystemExit(f"expected 8 json blocks, found {len(blocks)}")
    balance_overlay, items, save_schema, art_extra, whitelist, denylist, flags, presets = blocks[:8]
    delta = blocks[8] if len(blocks) > 8 else None
    if delta is None or "edges_add" not in delta:
        raise SystemExit("overworld delta block missing")

    balance = load(ROOT / "data" / "balance.json")
    deep_merge(balance, balance_overlay)
    balance["breakthrough_lv9"]["pity_per_fail"] = 0.05
    balance["hud"]["inventory_panel"] = {"x": 24, "y": 20, "w": 336, "h": 176}
    balance["hud"]["combat_drawer"] = {"w": 176, "h": 150}
    balance["hud"]["satchel_grid"] = {"cols": 8, "rows": 4, "cell": 16, "pitch": 20}
    balance["hud"]["quick_belt_slots"] = 3
    dump(ROOT / "data" / "balance.json", balance)

    items["$schema"] = "schemas/items_catalog.schema.json"
    dump(ROOT / "data" / "items.json", items)
    legacy = ROOT / "data" / "items" / "item_crossroads_tonic.json"
    if legacy.exists():
        legacy.unlink()

    tighten(save_schema)
    save_schema["properties"]["$schema"] = {"type": "string"}
    pc_props = save_schema["$defs"]["pc"]["properties"]
    pc_props["bonus_max_hp"] = {"type": "integer", "minimum": 0}
    bt = pc_props["breakthrough"]["properties"]
    bt["unspent_attribute_points"] = {"type": "integer", "minimum": 0}
    bt["unlocked_power_tier"] = {"type": "string"}
    dump(ROOT / "schemas" / "save_state.schema.json", save_schema)

    art = load(ROOT / "data" / "art_manifest.json")
    for key, value in art_extra.items():
        art[key] = value
    art["palette"]["power_strength"] = "#B5332A"
    art["palette"]["power_defence"] = "#D4A64A"
    art["palette"]["power_speed"] = "#3E8E41"
    dump(ROOT / "data" / "art_manifest.json", art)

    whitelist["$schema"] = "schemas/phase1_whitelist.schema.json"
    dump(ROOT / "data" / "phase1_whitelist.json", whitelist)
    denylist["$schema"] = "schemas/lore_denylist.schema.json"
    dump(ROOT / "data" / "lore_denylist.json", denylist)
    flags["$schema"] = "schemas/xardel_flags.schema.json"
    flags["flags"]["preset_uri_enabled"] = True
    flags["flags"]["cameo_henry_sinal_enabled"] = True
    flags["flags"]["imbued_attribute_policy"] = "auto"
    dump(ROOT / "data" / "optional" / "xardel_flags.json", flags)
    presets["$schema"] = "schemas/creation_presets.schema.json"
    dump(ROOT / "data" / "creation_presets.json", presets)

    graph = load(ROOT / "data" / "overworld" / "graph.json")
    for patch in delta["edges_patch"]:
        for edge in graph["edges"]:
            if edge["from"] == patch["from"] and edge["to"] == patch["to"]:
                edge.update(patch)
    for added in delta["edges_add"]:
        if not any(edge["from"] == added["from"] and edge["to"] == added["to"] for edge in graph["edges"]):
            graph["edges"].append(added)
    dump(ROOT / "data" / "overworld" / "graph.json", graph)

    zones = delta["zone_patches"]
    ley = load(ROOT / "data" / "zones" / "ley_ruins.json")
    ley.update({k: v for k, v in zones["ley_ruins"].items() if k != "size"})
    ley["size"] = {"w": 28, "h": 28}
    ley["lighting"] = "ley_ruins"
    ley["engineered_lamps"] = True
    ensure_map(ley, ".", {(4, 4): "."}, wild=False)
    ley["rows"] = paint(ley["rows"], pillar_cells(28, 28), "P")
    ley["rows"] = paint(ley["rows"], [(24, 24), (25, 24), (24, 25), (25, 25)], ".")
    ley["rows"] = paint(ley["rows"], [(24, 22)], "R")
    ley["rows"] = paint(ley["rows"], [(25, 22)], "C")
    ley["spawn"] = {"x": 4, "y": 4}
    ley["patrols"] = [
        {"unit_id": "mob_ley_mage_c1", "circle": 1},
        {"unit_id": "mob_ley_mage", "circle": 2},
    ]
    dump(ROOT / "data" / "zones" / "ley_ruins.json", ley)

    ford = load(ROOT / "data" / "zones" / "whispering_ford.json")
    ford.update(zones["whispering_ford"])
    ensure_map(ford, ",", {(10, 10): "!"}, wild=False)
    ford["spawn"] = {"x": 4, "y": 4}
    dump(ROOT / "data" / "zones" / "whispering_ford.json", ford)

    outer = load(ROOT / "data" / "zones" / "verdant_5a_outer.json")
    outer.update(zones["verdant_5a_outer"])
    outer["engineered_lamps"] = False
    ensure_map(outer, ",", {(6, 6): "N", (21, 4): "G"}, wild=True)
    outer["spawn"] = {"x": 4, "y": 4}
    dump(ROOT / "data" / "zones" / "verdant_5a_outer.json", outer)

    heart = load(ROOT / "data" / "zones" / "verdant_5b_heart.json")
    heart.update(zones["verdant_5b_heart"])
    heart["engineered_lamps"] = False
    ensure_map(
        heart,
        ",",
        {(10, 8): "M", (11, 8): "M", (10, 9): "M", (11, 9): "M", (8, 11): "A", (9, 11): "A", (8, 12): "A", (9, 12): "A", (18, 8): "X"},
        wild=True,
    )
    heart["spawn"] = {"x": 10, "y": 14}
    dump(ROOT / "data" / "zones" / "verdant_5b_heart.json", heart)

    for zone_name, marks in (
        ("academy_courtyard.json", {(8, 8): "D", (4, 28): "O"}),
        ("academy_yard.json", {(16, 16): "Y", (20, 16): "!"}),
        ("crossroads.json", {(6, 8): "K", (10, 8): "I", (14, 8): "R", (12, 20): "O"}),
    ):
        zone = load(ROOT / "data" / "zones" / zone_name)
        ensure_map(zone, ".", marks, wild=False)
        if zone_name == "academy_yard.json":
            zone["optional_npc_hook"] = "sparring_novice"
        if zone_name == "academy_courtyard.json":
            zone["services"] = ["academy_rest"]
        if zone_name == "crossroads.json":
            zone["services"] = ["hamlet_inn", "church_shrine", "shop_crossroads_apothecary"]
            zone["spawn"] = {"x": 8, "y": 12}
        dump(ROOT / "data" / "zones" / zone_name, zone)

    verdant = load(ROOT / "data" / "clusters" / "verdant.json")
    for anomaly in verdant.get("anomalies", []):
        if anomaly.get("id") == "sealed_d3_fissure":
            anomaly["enterable"] = False
            anomaly["tooltip"] = "Dense D3 Mana — Lv 14+\nrecommended (Phase 2)"
    verdant["alpha"]["footprint"] = [2, 2]
    dump(ROOT / "data" / "clusters" / "verdant.json", verdant)

    alpha = load(ROOT / "data" / "units" / "mobs" / "mob_verdant_alpha.json")
    alpha["footprint"] = {"w": 2, "h": 2}
    dump(ROOT / "data" / "units" / "mobs" / "mob_verdant_alpha.json", alpha)

    mage = load(ROOT / "data" / "units" / "pc_templates" / "example_mage_l9_c3.json")
    mage["mana"]["stream_pct"] = 5
    dump(ROOT / "data" / "units" / "pc_templates" / "example_mage_l9_c3.json", mage)

    c1 = load(ROOT / "data" / "units" / "mobs" / "mob_ley_mage.json")
    c1["id"] = "mob_ley_mage_c1"
    c1["display_name"] = "Ley Apprentice"
    c1["mana"]["level"] = 3
    c1["mana"]["circle"] = 1
    c1["mana"]["stream_pct"] = 5
    c1["combat"]["spellbook"] = ["spell_c1_bolt"]
    dump(ROOT / "data" / "units" / "mobs" / "mob_ley_mage_c1.json", c1)

    encounter = load(ROOT / "data" / "encounters" / "enc_ford_bandit_bridge.json")
    encounter["rewards"]["drops"] = ["item_ford_bandit_blade", "item_manual_heavy_sword"]
    encounter["on_clear_set_flag"] = "ford_cleared"
    dump(ROOT / "data" / "encounters" / "enc_ford_bandit_bridge.json", encounter)

    methods = [
        ("method_basic_sword", "Basic Sword", 1),
        ("method_pugnum", "Pugnum", 1),
        ("method_heavy_sword", "Heavy Sword", 1),
        ("method_swift_sword", "Swift Sword", 1),
        ("method_strong_sword", "Strong Sword", 1),
    ]
    for doc_id, name, phase in methods:
        dump(ROOT / "data" / "abilities" / "methods" / f"{doc_id}.json", ability(doc_id, name, "method", phase))
    arts = [
        ("wa_forge_god", "Forge God", 1),
        ("wa_plum_blossom", "Plum Blossom", 2),
        ("wa_snow_break", "Snow Break", 2),
        ("wa_heavenly_dragon", "Heavenly Dragon", 2),
        ("wa_stargazer_celestial", "Stargazer Celestial", 2),
    ]
    for doc_id, name, phase in arts:
        dump(ROOT / "data" / "abilities" / "weapon_arts" / f"{doc_id}.json", ability(doc_id, name, "weapon_art", phase))
    traits = [
        ("trait_far_sight", "Far Sight", "cone_and_thrown_range"),
        ("trait_forged_body", "Forged Body", "max_hp_and_defence"),
        ("trait_mana_reader", "Mana Reader", "intent_peek"),
        ("trait_wanderer", "Wanderer", "free_points"),
    ]
    for doc_id, name, effect in traits:
        dump(
            ROOT / "data" / "traits" / f"{doc_id}.json",
            {
                "$schema": "schemas/trait.schema.json",
                "id": doc_id,
                "display_name": name,
                "phase": 1,
                "passive": True,
                "effect": effect,
            },
        )
    dump(
        ROOT / "data" / "loot" / "loot_ford_martialist.json",
        {
            "$schema": "schemas/loot_table.schema.json",
            "id": "loot_ford_martialist",
            "phase": 1,
            "drops": [
                {"item_id": "item_ford_bandit_blade", "weight": 1},
                {"item_id": "item_manual_heavy_sword", "weight": 1},
            ],
        },
    )
    dump(
        ROOT / "data" / "chests.json",
        {
            "$schema": "schemas/chests.schema.json",
            "id": "chests_m4",
            "phase": 1,
            "chests": [
                {"id": "chest_ley_ruins_back_chamber", "zone_id": "ley_ruins", "item_id": "item_manual_forge_god"},
                {"id": "chest_verdant_5b_rare", "zone_id": "verdant_5b_heart", "item_id": "item_refined_blooming_pill"},
            ],
        },
    )
    dump(
        ROOT / "data" / "crests.json",
        {"$schema": "schemas/crests.schema.json", "id": "crests_phase2", "phase": 2, "crests": []},
    )

    lore = load(ROOT / "data" / "constants" / "lore_strings.json")
    lore["forbiddenTerms"] = ["MP", "Mana Points", "Steam", "Steam Power", "Lightness Technique"]
    lore["uiLines"] = [
        {"id": "tab_satchel", "text": "SATCHEL", "max_chars": 7},
        {"id": "tab_arms", "text": "ARMS", "max_chars": 4},
        {"id": "tab_path", "text": "PATH", "max_chars": 4},
        {"id": "tab_notes", "text": "FIELD NOTES", "max_chars": 11},
        {"id": "combat_badge", "text": "COMBAT — VIEW ONLY", "max_chars": 20},
        {"id": "customize", "text": "CUSTOMIZE", "max_chars": 9},
        {"id": "banner_reversal", "text": "MANA REVERSAL", "max_chars": 13},
        {"id": "wall_holds", "text": "The wall does not give.", "max_chars": 23},
        {"id": "attunement", "text": "Your Stream finds its wall.", "max_chars": 27},
        {"id": "view_only", "text": "VIEW ONLY", "max_chars": 9},
    ]
    dump(ROOT / "data" / "constants" / "lore_strings.json", lore)

    ui = load(ROOT / "data" / "strings" / "en.json")
    ui["menu"]["save"] = "Save"
    ui["menu"]["load"] = "Load"
    ui["menu"]["slot1"] = "Slot 1"
    ui["menu"]["slot2"] = "Slot 2"
    ui["menu"]["slot3"] = "Slot 3"
    ui["menu"]["flash"] = "Flash"
    ui["menu"]["notes"] = "Notes"
    dump(ROOT / "data" / "strings" / "en.json", ui)

    new_game = load(ROOT / "data" / "constants" / "new_game.json")
    new_game["$schema"] = "schemas/new_game.schema.json"
    dump(ROOT / "data" / "constants" / "new_game.json", new_game)

    fixtures = {
        "pc_stream_50": {"stream_pct": 50, "stance": 1, "path": "martialist"},
        "pc_stream_60": {"stream_pct": 60, "stance": 2, "path": "martialist"},
        "pc_stream_70": {"stream_pct": 70, "stance": 3, "path": "martialist"},
        "pc_mage_c3": {"stream_pct": 5, "circle": 3, "path": "mage", "mana_level": 9},
        "pc_forge_god_zeroth": {"stream_pct": 0, "stance": 0, "path": "martialist", "learned_attribute": "fire"},
        "pc_mid_cluster_tonic": {"strain": 45, "remaining_turns": 9, "remaining_minutes": 120},
        "pc_severe_rot": {"rot_tier": "severe", "strain": 70},
    }
    for doc_id, body in fixtures.items():
        body = {"id": doc_id, "export": False, **body}
        dump(ROOT / "tools" / "debug_fixtures" / f"{doc_id}.json", body)

    dump(ROOT / "tests" / "fixtures" / "save_v2_min.json", minimal_save())
    write_schemas()
    print("apply_m4_contracts: ok")


def minimal_save() -> dict:
    pc = {
        "instance_id": "pc_1",
        "species": "human",
        "stats": {"str": 7, "con": 6, "dex": 6, "int": 4, "luk": 5},
        "mana": {
            "level": 4,
            "xp": 0,
            "stream_pct": 5,
            "stream_xp": 0,
            "path": "martialist",
            "circle": 0,
            "lower_core_open": False,
            "imbued": [],
            "learned_attributes": [],
        },
        "hp": 100,
        "strain": 0,
        "strain_state": "safe",
        "rot": {"tier": "none"},
        "void": {"seen": False, "active": False, "turns_left": 0, "available": False},
        "shattered_circuits": False,
        "traits": ["trait_forged_body"],
        "crests": [],
        "methods": {"equipped_id": "method_basic_sword", "learned": [{"method_id": "method_basic_sword", "uses": 0, "pips": 0}]},
        "weapon_arts": {"equipped_id": None, "active_stance": None, "learned": []},
        "active_power": "strength",
        "active_effects": [],
        "cooldowns": {},
        "pill_state": {"toxicity": None, "tolerance": {}},
        "breakthrough": {
            "lv9_wall_broken": False,
            "attempts": 0,
            "pity_bonus": 0,
            "stream_shrine_attempts": 0,
            "stream_walls_broken_pct": [],
            "unspent_attribute_points": 0,
            "unlocked_power_tier": "novice",
        },
        "loadout": {"weapon": "item_academy_sword"},
        "hotbar": ["method_basic_sword", "power_cycle", "stance_0", "tech_guard", "item_crossroads_tonic"],
        "bonus_max_hp": 0,
    }
    return {
        "$schema": "schemas/save_state.schema.json",
        "version": 2,
        "slot": 0,
        "rng_seed": 1017,
        "calendar": {"year": 1017, "total_minutes": 600, "tod": "day"},
        "location": {
            "mode": "exploration",
            "overworld_node": "node_academy",
            "zone_id": "academy_courtyard",
            "cell": [4, 4],
            "facing": "se",
            "last_hub": "node_academy",
        },
        "explore_tick_accum_s": 0,
        "party": [pc],
        "gold": 50,
        "inventory": [{"item_id": "item_academy_sword", "qty": 1}],
        "belt": {"slots": [None, None, None], "selected": 0},
        "flags": {
            "taught_rps": False,
            "lv9_wall_broken": False,
            "alpha_cleared": False,
            "void_seen": False,
            "rot_seen": False,
            "ford_cleared": False,
            "stream_shrine_attuned": False,
            "tutorial_free_tonic_given": False,
            "rumors": [],
        },
        "adaptation": {"verdant": 0},
        "world": {
            "encounters_cleared": [],
            "respawn_at_total_minutes": {},
            "shop_stock": {"item_flowing_river_pill": 2},
            "cluster_time_s": {},
            "combat_wins_in_5a": 0,
        },
        "tutorial_seen": [],
        "cultivation": None,
        "combat": None,
    }


def write_schemas() -> None:
    dump(
        ROOT / "schemas" / "new_game.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "new_game.schema.json",
            "type": "object",
            "additionalProperties": True,
            "required": ["$schema", "version", "calendar", "gold", "party", "location"],
        },
    )
    dump(
        ROOT / "schemas" / "items_catalog.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "items_catalog.schema.json",
            "type": "object",
            "additionalProperties": False,
            "required": ["$schema", "id", "phase", "items", "shops"],
            "properties": {
                "$schema": {"type": "string"},
                "id": {"type": "string"},
                "phase": {"type": "integer"},
                "items": {"type": "array"},
                "shops": {"type": "array"},
            },
        },
    )
    dump(
        ROOT / "schemas" / "phase1_whitelist.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "phase1_whitelist.schema.json",
            "type": "object",
            "additionalProperties": False,
            "required": ["$schema", "id", "year_sc", "IN", "OUT"],
            "properties": {
                "$schema": {"type": "string"},
                "id": {"type": "string"},
                "year_sc": {"const": 1017},
                "IN": {"type": "object"},
                "OUT": {"type": "object"},
            },
        },
    )
    dump(
        ROOT / "schemas" / "lore_denylist.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "lore_denylist.schema.json",
            "type": "object",
            "additionalProperties": False,
            "required": ["$schema", "id", "profile_only_names", "spelling"],
            "properties": {
                "$schema": {"type": "string"},
                "id": {"type": "string"},
                "scan_paths": {"type": "array"},
                "docs_exempt": {"type": "boolean"},
                "exempt_files": {"type": "array"},
                "profile_only_names": {"type": "array"},
                "profile_only_terms": {"type": "array"},
                "forbidden_ui_terms": {"type": "array"},
                "forbidden_json_keys": {"type": "array"},
                "spelling": {"type": "object"},
                "timeline": {"type": "object"},
            },
        },
    )
    dump(
        ROOT / "schemas" / "xardel_flags.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "xardel_flags.schema.json",
            "type": "object",
            "additionalProperties": False,
            "required": ["$schema", "id", "flags", "preset_uri", "cameo_henry_sinal"],
            "properties": {
                "$schema": {"type": "string"},
                "id": {"type": "string"},
                "flags": {
                    "type": "object",
                    "additionalProperties": False,
                    "required": ["preset_uri_enabled", "cameo_henry_sinal_enabled", "imbued_attribute_policy"],
                    "properties": {
                        "preset_uri_enabled": {"type": "boolean"},
                        "cameo_henry_sinal_enabled": {"type": "boolean"},
                        "imbued_attribute_policy": {"enum": ["pick", "auto"]},
                    },
                },
                "preset_uri": {"type": "object"},
                "cameo_henry_sinal": {"type": "object"},
            },
        },
    )
    dump(
        ROOT / "schemas" / "creation_presets.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "creation_presets.schema.json",
            "type": "object",
            "additionalProperties": False,
            "required": ["$schema", "id", "presets", "customize"],
            "properties": {
                "$schema": {"type": "string"},
                "id": {"type": "string"},
                "presets": {"type": "array"},
                "customize": {"type": "object"},
            },
        },
    )
    dump(
        ROOT / "schemas" / "loot_table.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "loot_table.schema.json",
            "type": "object",
            "additionalProperties": False,
            "required": ["$schema", "id", "phase", "drops"],
            "properties": {
                "$schema": {"type": "string"},
                "id": {"type": "string"},
                "phase": {"type": "integer"},
                "drops": {"type": "array"},
            },
        },
    )
    dump(
        ROOT / "schemas" / "chests.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "chests.schema.json",
            "type": "object",
            "additionalProperties": False,
            "required": ["$schema", "id", "phase", "chests"],
            "properties": {
                "$schema": {"type": "string"},
                "id": {"type": "string"},
                "phase": {"type": "integer"},
                "chests": {"type": "array"},
            },
        },
    )
    dump(
        ROOT / "schemas" / "crests.schema.json",
        {
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "$id": "crests.schema.json",
            "type": "object",
            "additionalProperties": False,
            "required": ["$schema", "id", "phase", "crests"],
            "properties": {
                "$schema": {"type": "string"},
                "id": {"type": "string"},
                "phase": {"type": "integer"},
                "crests": {"type": "array", "maxItems": 0},
            },
        },
    )
    ability_schema = load(ROOT / "schemas" / "ability.schema.json")
    kinds = ability_schema["properties"]["kind"]["enum"]
    if "weapon_art" not in kinds:
        kinds.append("weapon_art")
    dump(ROOT / "schemas" / "ability.schema.json", ability_schema)
    balance_schema = load(ROOT / "schemas" / "balance.schema.json")
    for key in (
        "supersedes",
        "_provenance",
        "stealth",
        "circles",
        "stream",
        "breakthrough_lv9",
        "rot",
        "shattered_circuits",
        "economy",
        "xp",
        "road_events",
        "methods",
        "martial_mastery",
        "heritage_traits",
        "attributes",
        "pills",
        "phase_gates",
        "hud",
    ):
        balance_schema["properties"].setdefault(key, {"type": ["object", "string"]})
    dump(ROOT / "schemas" / "balance.schema.json", balance_schema)
    art_schema = load(ROOT / "schemas" / "art_manifest.schema.json")
    for key in (
        "version",
        "virtual_resolution",
        "tile_size",
        "integer_scales_allowed",
        "qa_scales",
        "rules",
        "lighting_presets",
        "assets",
        "vfx_events",
    ):
        art_schema["properties"].setdefault(key, {"type": ["object", "array", "string"]})
    dump(ROOT / "schemas" / "art_manifest.schema.json", art_schema)
    lore_schema = load(ROOT / "schemas" / "lore_strings.schema.json")
    lore_schema["properties"]["uiLines"] = {"type": "array"}
    dump(ROOT / "schemas" / "lore_strings.schema.json", lore_schema)
    zone_schema = load(ROOT / "schemas" / "zone.schema.json")
    for key in (
        "lighting",
        "engineered_lamps",
        "scout_note",
        "retreat_to",
        "retreat_density_immediate",
        "anomalies",
        "footprint_override",
        "cover_pillars_every_tiles",
        "enemy_mage_circle_max",
        "back_chamber",
        "reward",
        "on_clear_set_flag",
        "patrols",
        "optional_npc_hook",
        "services",
    ):
        zone_schema["properties"].setdefault(key, {"type": ["object", "array", "string", "boolean", "integer"]})
    dump(ROOT / "schemas" / "zone.schema.json", zone_schema)
    encounter_schema = load(ROOT / "schemas" / "encounter.schema.json")
    encounter_schema["properties"]["on_clear_set_flag"] = {"type": "string"}
    dump(ROOT / "schemas" / "encounter.schema.json", encounter_schema)


if __name__ == "__main__":
    main()
