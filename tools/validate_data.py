#!/usr/bin/env python3
"""Validate data JSON, refs, the phase gate, and the lore denylist."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

try:
    from jsonschema import Draft202012Validator
except ImportError:
    print("validate_data: jsonschema is required. Install it with: pip install -r tools/requirements.txt")
    sys.exit(1)

ROOT = Path(__file__).resolve().parents[1]
KEY_DENY = {"mp", "steam", "mana_points", "mana_point"}
SKIP_STRING_KEYS = {
    "forbiddenTerms",
    "forbidden_labels",
    "forbidden_ui_terms",
    "profile_only_names",
    "profile_only_terms",
    "disabledTechniques",
    "lemegeton_pattern",
    "lemegeton_allowed_exact",
}
ITEM_KEYS = {
    "id", "display_name", "short_name", "phase", "icon_id", "slot", "stack", "grade", "clan",
    "usable_in", "magic_tool", "effects", "stack_rule", "expires", "cooldown", "toxicity",
    "tolerance_group", "acquisition", "tags", "weapon_class",
}
EFFECT_KEYS = {
    "type", "bonus", "duration_turns", "duration_minutes", "biome_tags", "delta", "frac", "status",
    "add", "method_id", "weapon_art_id", "max_stance_scripted", "learned_attribute",
}
ACQ_KEYS = {"kind", "shop_ids", "price_gold", "stock_per_day", "drop_hooks", "sell_gold"}
HOOK_KEYS = {"source_type", "source_id", "weight"}
SHOP_KEYS = {"id", "display_name", "zone_id", "stock", "buys_slots", "sell_mult"}
DERIVED_KEYS = {"resistance", "eml", "mage_level", "spell_eml", "capacity", "base_atk", "base_def", "base_spd", "base_spell_atk"}
YEAR_KEYS = {"year", "year_sc", "yearPresent", "start_year", "present_year_sc"}


def load(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def rel(path: Path) -> str:
    return str(path.relative_to(ROOT)).replace("\\", "/")


def walk_keys(value, path: str, errors: list[str]) -> None:
    if isinstance(value, dict):
        for key, child in value.items():
            if str(key).lower() in KEY_DENY:
                errors.append(f"{path} key '{key}'")
            if str(key) in DERIVED_KEYS and path.endswith("save_v2_min.json"):
                errors.append(f"{path} derived key '{key}'")
            walk_keys(child, f"{path}.{key}", errors)
    elif isinstance(value, list):
        for index, child in enumerate(value):
            walk_keys(child, f"{path}[{index}]", errors)


def word_hit(text: str, word: str) -> bool:
    start = 0
    while True:
        at = text.find(word, start)
        if at < 0:
            return False
        before = text[at - 1] if at else ""
        after = text[at + len(word)] if at + len(word) < len(text) else ""
        if not _word_char(before) and not _word_char(after):
            return True
        start = at + 1


def _word_char(ch: str) -> bool:
    return bool(ch) and (ch.isalnum() or ch == "_")


def mask_phrases(text: str, phrases: list[str]) -> str:
    masked = text
    for phrase in phrases:
        if phrase:
            masked = masked.replace(phrase, " " * len(phrase))
    return masked


def walk_lore(value, path: str, names: list[str], terms: list[str], pattern, allowed: set[str], errors: list[str], skip_names: bool, phrases: list[str]) -> None:
    if isinstance(value, dict):
        for key, child in value.items():
            if str(key) in YEAR_KEYS and isinstance(child, int) and child > 1017:
                errors.append(f"{path} year {child}")
            if str(key) in SKIP_STRING_KEYS:
                continue
            walk_lore(child, f"{path}.{key}", names, terms, pattern, allowed, errors, skip_names, phrases)
    elif isinstance(value, list):
        for index, child in enumerate(value):
            walk_lore(child, f"{path}[{index}]", names, terms, pattern, allowed, errors, skip_names, phrases)
    elif isinstance(value, str):
        masked = mask_phrases(value, phrases)
        if not skip_names:
            for name in names:
                if word_hit(masked, name):
                    errors.append(f"{path} names {name!r}")
            for term in terms:
                if term in masked:
                    errors.append(f"{path} term {term!r}")
        for match in pattern.finditer(value):
            if match.group(0) not in allowed:
                errors.append(f"{path} spelling {match.group(0)!r}")
    elif isinstance(value, int) and path.split(".")[-1] in YEAR_KEYS and value > 1017:
        errors.append(f"{path} year {value}")


def check_zone(zone: dict, errors: list[str]) -> None:
    kind = zone["kind"]
    w = zone["size"]["w"]
    h = zone["size"]["h"]
    if kind == "hub" and (w > 40 or h > 40 or w < 1 or h < 1):
        errors.append(f"{zone['id']} hub size {w}x{h}")
    elif kind == "tactical_arena" and not (16 <= w <= 24 and 16 <= h <= 24):
        errors.append(f"{zone['id']} arena size {w}x{h}")
    elif kind in ("exploration", "cluster_ring", "dungeon") and not (20 <= w <= 36 and 20 <= h <= 36):
        errors.append(f"{zone['id']} exploration size {w}x{h}")
    if zone.get("phase") == 1 and zone.get("year_sc") != 1017:
        errors.append(f"{zone['id']} year {zone.get('year_sc')}")
    if "verdant" in zone["id"] and (w, h) == (32, 32):
        errors.append(f"{zone['id']} uses the superseded 32x32 Verdant")
    rows = zone.get("rows")
    if rows is not None:
        if len(rows) != h or any(len(row) != w for row in rows):
            errors.append(f"{zone['id']} rows do not match size")
    if zone["id"].startswith("verdant_"):
        if zone.get("engineered_lamps") is not False:
            errors.append(f"{zone['id']} engineered lamps")
        blob = "\n".join(rows or [])
        if "L" in blob or "B" in blob:
            errors.append(f"{zone['id']} has an engineered lamp or boiler tile")


def collect_ids(value, found: list[tuple[str, str]], path: str) -> None:
    if isinstance(value, dict):
        if "id" in value and isinstance(value["id"], str):
            found.append((value["id"], path))
        for key, child in value.items():
            if key == "id":
                continue
            collect_ids(child, found, f"{path}.{key}")
    elif isinstance(value, list):
        for index, child in enumerate(value):
            collect_ids(child, found, f"{path}[{index}]")


def index_by_id(folder: Path) -> dict[str, dict]:
    found = {}
    if not folder.exists():
        return found
    for path in folder.rglob("*.json"):
        doc = load(path)
        if "id" in doc:
            found[doc["id"]] = doc
    return found


def unknown_keys(doc: dict, allowed: set[str], path: str, errors: list[str]) -> None:
    for key in doc:
        if key not in allowed:
            errors.append(f"{path} unknown key {key}")


def main() -> int:
    errors: list[str] = []
    files = sorted((ROOT / "data").rglob("*.json"))
    files += sorted((ROOT / "tests" / "fixtures").rglob("*.json"))
    denylist = load(ROOT / "data" / "lore_denylist.json")
    names = list(denylist["profile_only_names"])
    terms = list(denylist["profile_only_terms"]) + list(denylist["forbidden_ui_terms"])
    pattern = re.compile(denylist["spelling"]["lemegeton_pattern"])
    allowed = set(denylist["spelling"]["lemegeton_allowed_exact"])
    phrases = list(denylist.get("allowed_phrases", []))
    balance = load(ROOT / "data" / "balance.json")
    combat = balance["combat"]
    cluster = balance["cluster"]
    if combat["K"] != 6 or combat["rps_shift"] != 6 or combat["weapon_art_move_bonus"] != 0:
        errors.append("combat locks")
    if combat["rps_wins"] != {"strength": "defence", "defence": "speed", "speed": "strength"}:
        errors.append("rps order")
    if cluster["earth_cosign"] != "signed_2026-12-12":
        errors.append("earth_cosign")
    if cluster["exploration_tick_seconds"] != 6:
        errors.append("exploration tick")
    if cluster["exploration_strain_cap"] != 75:
        errors.append("exploration cap")
    if balance["id"] != "balance_v2":
        errors.append("balance id")
    if balance["economy"]["starting_gold"] != 50:
        errors.append("starting gold")
    if combat["weapon_swap_in_combat_enabled"] is not False:
        errors.append("weapon swap")
    if cluster["density_rank"] != {"D0": 0, "D1": 1, "D2": 2, "D3": 3, "D4": 4}:
        errors.append("density rank")
    if cluster["strain_per_turn_by_delta"] != {"0": 0, "1": 8, "2": 20, "3": 35}:
        errors.append("strain table")
    if cluster["decay_while_pressured_or_worse"] is not False:
        errors.append("decay flag")
    if cluster["resistance"]["con_div"] != 4 or cluster["resistance"]["mana_level_div"] != 10:
        errors.append("resistance divisors")
    camera = balance["camera"]
    if [camera["virtual_width"], camera["virtual_height"], camera["tile_width"], camera["tile_height"]] != [384, 216, 32, 16]:
        errors.append("camera constants")
    if camera["allowed_integer_scales"] != [2, 3, 4, 5, 6]:
        errors.append("scales")
    verdant = load(ROOT / "data" / "clusters" / "verdant.json")
    sizes = {(ring["id"], ring["size"]["w"], ring["size"]["h"], ring["density"]) for ring in verdant["rings"]}
    if sizes != {("outer", 24, 24, "D1"), ("heart", 28, 28, "D2")}:
        errors.append("verdant rings")
    if any(ring["id"] == "inner" for ring in verdant["rings"]):
        errors.append("verdant must not include an inner ring")
    ids: dict[str, str] = {}
    for path in files:
        instance = load(path)
        walk_keys(instance, rel(path), errors)
        exempt = rel(path) == "data/optional/xardel_flags.json"
        deny_file = rel(path) == "data/lore_denylist.json"
        walk_lore(instance, rel(path), names, terms, pattern, allowed, errors, exempt or deny_file, phrases)
        if isinstance(instance.get("id"), str):
            doc_id = instance["id"]
            where = rel(path)
            if doc_id in ids and ids[doc_id] != where:
                errors.append(f"duplicate id {doc_id} at {where} and {ids[doc_id]}")
            ids[doc_id] = where
        ref = instance.get("$schema")
        if not ref:
            errors.append(f"{path} missing $schema")
            continue
        schema_path = ROOT / ref
        schema = load(schema_path)
        validator = Draft202012Validator(schema)
        for problem in sorted(validator.iter_errors(instance), key=lambda item: list(item.path)):
            errors.append(f"{rel(path)}: {problem.message}")
        if "kind" in instance and "size" in instance:
            check_zone(instance, errors)
        text = json.dumps(instance)
        if rel(path) not in ("data/phase1_whitelist.json", "data/lore_denylist.json", "data/constants/lore_strings.json"):
            if "lightness" in text and "forbiddenTerms" not in text and "disabledTechniques" not in text:
                errors.append(f"{path} mentions lightness outside the deny list")
    catalog = load(ROOT / "data" / "items.json")
    item_ids = {}
    for item in catalog["items"]:
        unknown_keys(item, ITEM_KEYS, item["id"], errors)
        for effect in item.get("effects", []):
            unknown_keys(effect, EFFECT_KEYS, item["id"], errors)
        if "acquisition" in item:
            unknown_keys(item["acquisition"], ACQ_KEYS, item["id"], errors)
            for hook in item["acquisition"].get("drop_hooks", []):
                unknown_keys(hook, HOOK_KEYS, item["id"], errors)
        item_ids[item["id"]] = item
        if len(item["display_name"]) > 24:
            errors.append(f"{item['id']} display_name length")
        if "short_name" in item and len(item["short_name"]) > 16:
            errors.append(f"{item['id']} short_name length")
    for shop in catalog["shops"]:
        unknown_keys(shop, SHOP_KEYS, shop["id"], errors)
        for stock_id in shop["stock"]:
            if stock_id not in item_ids:
                errors.append(f"{shop['id']} missing item {stock_id}")
    abilities = index_by_id(ROOT / "data" / "abilities")
    traits = index_by_id(ROOT / "data" / "traits")
    zones = index_by_id(ROOT / "data" / "zones")
    loot = index_by_id(ROOT / "data" / "loot")
    chests = {row["id"]: row for row in load(ROOT / "data" / "chests.json")["chests"]}
    whitelist = load(ROOT / "data" / "phase1_whitelist.json")
    inn = set(whitelist["IN"]["items"])
    for item_id in inn:
        if item_id not in item_ids:
            errors.append(f"whitelist item missing {item_id}")
    for method_id in whitelist["IN"]["methods"] + whitelist["IN"]["methods_data_only_not_obtainable"]:
        if method_id not in abilities:
            errors.append(f"whitelist method missing {method_id}")
    if "wa_forge_god" not in abilities:
        errors.append("forge god missing")
    for trait_id in whitelist["IN"]["heritage_traits"]:
        if trait_id not in traits:
            errors.append(f"trait missing {trait_id}")
    out_items = set(whitelist["OUT"]["items"])
    for shop in catalog["shops"]:
        for stock_id in shop["stock"]:
            if stock_id not in inn or stock_id in out_items:
                errors.append(f"shop stocks {stock_id}")
    for item in catalog["items"]:
        for effect in item.get("effects", []):
            if effect.get("type") == "force_void_state":
                errors.append(f"{item['id']} force void")
            if effect.get("type") == "teach_method" and effect["method_id"] not in abilities:
                errors.append(f"method ref {effect['method_id']}")
            if effect.get("type") == "teach_weapon_art" and effect["weapon_art_id"] not in abilities:
                errors.append(f"art ref {effect['weapon_art_id']}")
        for hook in item.get("acquisition", {}).get("drop_hooks", []):
            if hook["source_type"] == "loot_table" and hook["source_id"] not in loot:
                errors.append(f"loot ref {hook['source_id']}")
            if hook["source_type"] == "chest" and hook["source_id"] not in chests:
                errors.append(f"chest ref {hook['source_id']}")
    for path in (ROOT / "data").rglob("*.json"):
        doc = load(path)
        if doc.get("phase") == 1 and doc.get("id") in out_items:
            errors.append(f"phase 1 contains {doc['id']}")
        mana = doc.get("mana") if isinstance(doc.get("mana"), dict) else {}
        if doc.get("phase", 1) == 1 and isinstance(mana.get("circle"), int) and mana["circle"] > 3:
            errors.append(f"{doc.get('id')} circle")
        if doc.get("phase", 1) == 1 and isinstance(mana.get("stream_pct"), int) and mana["stream_pct"] > 79:
            errors.append(f"{doc.get('id')} stream")
        tier = (doc.get("combat") or {}).get("power_tier") if isinstance(doc.get("combat"), dict) else None
        if tier in ("expert", "master", "grandmaster"):
            errors.append(f"{doc.get('id')} tier {tier}")
        loot_id = doc.get("loot_table_id") or (doc.get("rewards") or {}).get("loot_table_id") if isinstance(doc.get("rewards"), dict) else doc.get("loot_table_id")
        if isinstance(doc.get("rewards"), dict) and "loot_table_id" in doc["rewards"]:
            if doc["rewards"]["loot_table_id"] not in loot:
                errors.append(f"encounter loot {doc['rewards']['loot_table_id']}")
        if isinstance(loot_id, str) and loot_id not in loot and "loot_table_id" in doc:
            errors.append(f"unit loot {loot_id}")
        if isinstance(doc.get("zone_id"), str) and doc["zone_id"] not in zones and path.parent.name == "encounters":
            errors.append(f"encounter zone {doc['zone_id']}")
    presets = load(ROOT / "data" / "creation_presets.json")
    for preset in presets["presets"]:
        weapon = preset.get("weapon")
        if weapon and weapon not in inn:
            errors.append(f"preset weapon {weapon}")
        method = preset.get("method")
        if method and method not in abilities:
            errors.append(f"preset method {method}")
        if preset["heritage_trait"] not in traits:
            errors.append(f"preset trait {preset['heritage_trait']}")
    graph = load(ROOT / "data" / "overworld" / "graph.json")
    ford = [edge for edge in graph["edges"] if edge["from"] == "node_ford" and edge["to"] == "node_ruins"]
    if len(ford) != 1 or ford[0].get("hours") != 4 or ford[0].get("unlock_flag") != "ford_cleared":
        errors.append("ford ruins edge")
    if ford and ford[0].get("max_ambush_per_traversal") != 1:
        errors.append("ambush cap")
    academy = [edge for edge in graph["edges"] if {edge["from"], edge["to"]} == {"node_academy", "node_crossroads"}]
    if not academy or academy[0].get("ambush_chance_later") != 0:
        errors.append("academy ambush")
    flags = load(ROOT / "data" / "optional" / "xardel_flags.json")
    if flags["flags"]["preset_uri_enabled"] is not True:
        errors.append("optional preset flag")
    if flags["flags"]["cameo_henry_sinal_enabled"] is not True:
        errors.append("cameo flag")
    if flags["flags"]["imbued_attribute_policy"] != "auto":
        errors.append("imbue policy")
    if flags["preset_uri"].get("grants_unique_power") is not False:
        errors.append("unique power flag")
    for base in (ROOT / "src", ROOT / "ui"):
        if not base.exists():
            continue
        for path in base.rglob("*"):
            if path.suffix not in {".gd", ".tscn", ".json"}:
                continue
            text = mask_phrases(path.read_text(encoding="utf-8"), phrases)
            for name in names:
                if word_hit(text, name):
                    errors.append(f"{rel(path)} names {name!r}")
            for term in terms:
                if word_hit(text, term) or (len(term) > 3 and term in text and term != "MP"):
                    if term == "MP" and not word_hit(text, "MP"):
                        continue
                    if term in ("MP", "Mana Points", "Steam", "Lightness Technique") and term in text:
                        errors.append(f"{rel(path)} term {term!r}")
                    elif term not in ("MP", "Mana Points", "Steam", "Lightness Technique") and term in text:
                        errors.append(f"{rel(path)} term {term!r}")
            for match in pattern.finditer(text):
                if match.group(0) not in allowed:
                    errors.append(f"{rel(path)} spelling {match.group(0)!r}")
    for path in (ROOT / "src" / "ui").rglob("*.gd"):
        if "Defense" in path.read_text(encoding="utf-8"):
            errors.append(f"{rel(path)} uses Defense")
    hud_src = (ROOT / "src" / "ui" / "hud.gd").read_text(encoding="utf-8")
    for banned in ('"MP"', '"Mana Points"', '"Steam"', '"STRAIN"', '"STREAM"'):
        if banned in hud_src:
            errors.append(f"hud.gd draws {banned}")
    ui_src = (ROOT / "data" / "strings" / "en.json").read_text(encoding="utf-8")
    if '"MANA"' not in ui_src:
        errors.append("MANA label missing")
    if errors:
        print(f"validate_data: {len(errors)} error(s)")
        for error in errors:
            print(" -", error)
        return 1
    print(f"validate_data: ok ({len(files)} files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
