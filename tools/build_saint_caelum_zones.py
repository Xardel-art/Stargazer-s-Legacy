#!/usr/bin/env python3
"""Write Parish of Saint-Caelum zone JSON."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ZONES = ROOT / "data" / "zones"


def dump(name: str, doc: dict) -> None:
    path = ZONES / f"{name}.json"
    path.write_text(json.dumps(doc, indent=2) + "\n", encoding="utf-8")


def parish() -> None:
    w = h = 24
    rows = []
    for y in range(h):
        chars = []
        for x in range(w):
            edge = x == 0 or y == 0 or x == w - 1 or y == h - 1
            if y == h - 1 and x in (11, 12):
                chars.append("d")
            elif x == w - 1 and y in (11, 12):
                chars.append("d")
            elif edge:
                chars.append("I" if (x + y) % 2 == 0 else "T")
            elif x <= 2 and 8 <= y <= 16:
                chars.append("~")
            elif 10 <= x <= 13 and y >= 16:
                chars.append("d")
            elif 8 <= x <= 15 and 10 <= y <= 16:
                chars.append(".")
            elif 16 <= x <= 22 and 10 <= y <= 12:
                chars.append("d")
            elif 16 <= x <= 20 and 13 <= y <= 17:
                chars.append("d")
            elif 10 <= x <= 16 and y == 16:
                chars.append("d")
            elif 5 <= x <= 8 and 15 <= y <= 18:
                chars.append(",")
            else:
                chars.append(",")
        rows.append("".join(chars))
    dump(
        "saint_caelum",
        {
            "$schema": "schemas/zone.schema.json",
            "id": "saint_caelum",
            "display_name": "Parish of Saint-Caelum",
            "phase": 1,
            "kind": "hub",
            "year_sc": 1017,
            "size": {"w": 24, "h": 24},
            "tile_size": {"w": 64, "h": 32},
            "tileset_id": "tilesets/aquarius",
            "density": "D0",
            "day_night": True,
            "stealth_enabled": False,
            "exits": [
                {"id": "south_situla", "x": 11, "y": 23, "to": "zone:situla"},
                {"id": "south_situla_b", "x": 12, "y": 23, "to": "zone:situla"},
                {"id": "east_woods", "x": 23, "y": 11, "to": "zone:saint_caelum_woods"},
                {"id": "east_woods_b", "x": 23, "y": 12, "to": "zone:saint_caelum_woods"},
            ],
            "rows": rows,
            "spawn": {"x": 12, "y": 14},
            "blocked": ["T", "I", "~"],
            "elevation": {},
            "tiles": {
                "T": "timber",
                "I": "willow",
                "~": "water",
                ".": "cobble",
                ",": "grass",
                "d": "dirt",
            },
        },
    )


def interior(zone_id: str, name: str, rows: list[str]) -> None:
    dump(
        zone_id,
        {
            "$schema": "schemas/zone.schema.json",
            "id": zone_id,
            "display_name": name,
            "phase": 1,
            "kind": "hub",
            "year_sc": 1017,
            "size": {"w": 7, "h": 7},
            "tile_size": {"w": 64, "h": 32},
            "tileset_id": "tilesets/aquarius",
            "density": "D0",
            "day_night": True,
            "stealth_enabled": False,
            "exits": [{"id": "interior_exit", "x": 3, "y": 6, "to": "interior:exit"}],
            "rows": rows,
            "spawn": {"x": 3, "y": 5},
            "blocked": ["#", "F", "Q", "J", "Y", "S", "B"],
            "elevation": {},
            "tiles": {
                "#": "interior_wall",
                ".": "wood",
                "F": "hearth",
                "Q": "table",
                "J": "bed",
                "Y": "workbench",
                "S": "shelf",
                "B": "barrels",
                "X": "exit_rug",
                "H": "wood",
            },
        },
    )


def woods() -> None:
    w = h = 20
    rows = []
    for y in range(h):
        chars = []
        for x in range(w):
            if x == 0 and y in (9, 10):
                chars.append("d")
            elif x == 0 or y == 0 or x == w - 1 or y == h - 1:
                chars.append("I")
            elif 3 <= x <= 16 and 8 <= y <= 12:
                chars.append("d")
            elif 6 <= x <= 11 and y == 13:
                chars.append("d")
            else:
                chars.append(",")
        rows.append("".join(chars))
    dump(
        "saint_caelum_woods",
        {
            "$schema": "schemas/zone.schema.json",
            "id": "saint_caelum_woods",
            "display_name": "Willow-Weald Edge",
            "phase": 1,
            "kind": "exploration",
            "year_sc": 1017,
            "size": {"w": 20, "h": 20},
            "tile_size": {"w": 64, "h": 32},
            "tileset_id": "tilesets/aquarius",
            "density": "D0",
            "day_night": True,
            "stealth_enabled": False,
            "exits": [
                {"id": "west_parish", "x": 0, "y": 9, "to": "zone:saint_caelum"},
                {"id": "west_parish_b", "x": 0, "y": 10, "to": "zone:saint_caelum"},
            ],
            "rows": rows,
            "spawn": {"x": 2, "y": 10},
            "blocked": ["T", "I"],
            "elevation": {},
            "tiles": {"T": "timber", "I": "willow", ",": "grass", "d": "dirt"},
        },
    )


def main() -> None:
    parish()
    interior(
        "saint_caelum_chapel",
        "Saint-Caelum Chapel",
        ["#######", "#F...S#", "#B.Q..#", "#.....#", "#..H..#", "#.....#", "#..X..#"],
    )
    interior(
        "saint_caelum_dormitory",
        "Saint-Caelum Dormitory",
        ["#######", "#J...J#", "#.....#", "#..Q..#", "#J...J#", "#.....#", "#..X..#"],
    )
    woods()
    print("wrote saint-caelum zones")


if __name__ == "__main__":
    main()
