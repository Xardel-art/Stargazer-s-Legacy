#!/usr/bin/env python3
"""Validate data/**/*.json and tests/fixtures/**/*.json against JSON Schema 2020-12.

Also enforces Milestone 1 locks: no mp/steam resource keys, the cluster table,
camera constants, zone sizes, year 1017, and canonical spelling outside the deny-list.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

from jsonschema import Draft202012Validator

ROOT = Path(__file__).resolve().parents[1]
KEY_DENY = {"mp", "steam", "mana_points", "mana_point"}


def load(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def walk_keys(value, path: str, errors: list[str]) -> None:
    if isinstance(value, dict):
        for key, child in value.items():
            if str(key).lower() in KEY_DENY:
                errors.append(f"{path} key '{key}'")
            walk_keys(child, f"{path}.{key}", errors)
    elif isinstance(value, list):
        for index, child in enumerate(value):
            walk_keys(child, f"{path}[{index}]", errors)


def walk_strings(value, path: str, forbidden: list[str], errors: list[str]) -> None:
    if isinstance(value, dict):
        for key, child in value.items():
            if key in ("forbiddenTerms", "forbidden_labels"):
                continue
            walk_strings(child, f"{path}.{key}", forbidden, errors)
    elif isinstance(value, list):
        for index, child in enumerate(value):
            walk_strings(child, f"{path}[{index}]", forbidden, errors)
    elif isinstance(value, str):
        for term in forbidden:
            if term and term in value:
                errors.append(f"{path} contains denied term {term!r}")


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


def main() -> int:
    errors: list[str] = []
    files = sorted((ROOT / "data").rglob("*.json"))
    files += sorted((ROOT / "tests" / "fixtures").rglob("*.json"))
    lore = load(ROOT / "data" / "constants" / "lore_strings.json")
    forbidden = list(lore["forbiddenTerms"])
    balance = load(ROOT / "data" / "balance.json")
    combat = balance["combat"]
    cluster = balance["cluster"]
    if combat["K"] != 6 or combat["rps_shift"] != 6 or combat["weapon_art_move_bonus"] != 0:
        errors.append("combat locks")
    if combat["rps_wins"] != {"strength": "defence", "defence": "speed", "speed": "strength"}:
        errors.append("rps order")
    if cluster["earth_cosign"] != "pending":
        errors.append("earth_cosign")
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
    for path in files:
        instance = load(path)
        walk_keys(instance, str(path.relative_to(ROOT)), errors)
        walk_strings(instance, str(path.relative_to(ROOT)), forbidden, errors)
        ref = instance.get("$schema")
        if not ref:
            errors.append(f"{path} missing $schema")
            continue
        schema_path = ROOT / ref
        schema = load(schema_path)
        validator = Draft202012Validator(schema)
        for problem in sorted(validator.iter_errors(instance), key=lambda item: list(item.path)):
            errors.append(f"{path.relative_to(ROOT)}: {problem.message}")
        if path.parent.name == "zones" or path.name.startswith("dummy") or "zones" in path.parts:
            if "kind" in instance and "size" in instance:
                check_zone(instance, errors)
        text = json.dumps(instance)
        if "lightness" in text and "forbiddenTerms" not in text and "disabledTechniques" not in text:
            errors.append(f"{path} mentions lightness outside the deny list")
    hud_src = (ROOT / "src" / "ui" / "hud.gd").read_text(encoding="utf-8")
    for banned in ("\"MP\"", "\"Mana Points\"", "\"Steam\""):
        if banned in hud_src:
            errors.append(f"hud.gd draws {banned}")
    for path in sorted((ROOT / "src").rglob("*.gd")):
        for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if "forbidden_labels" in line or "KEY_DENY" in line:
                continue
            for banned in ("\"MP\"", "\"Mana Points\"", "\"Steam\""):
                if banned in line:
                    errors.append(f"{path.relative_to(ROOT)}:{lineno} draws {banned}")
    if errors:
        print(f"validate_data: {len(errors)} error(s)")
        for error in errors:
            print(" -", error)
        return 1
    print(f"validate_data: ok ({len(files)} files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
