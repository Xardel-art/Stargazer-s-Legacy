#!/usr/bin/env python3
"""Fill Whispering Ford, Ley-Ruins, and Verdant 5A/5B. Air section 7.5 sizes."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ZONES = ROOT / "data" / "zones"


def blank(w: int, h: int, fill: str = ",") -> list[list[str]]:
    rows = [[fill for _ in range(w)] for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if x == 0 or y == 0 or x == w - 1 or y == h - 1:
                rows[y][x] = "#"
    return rows


def put(rows: list[list[str]], x: int, y: int, glyph: str) -> None:
    rows[y][x] = glyph


def dump(zone_id: str, rows: list[list[str]], **extra) -> None:
    path = ZONES / f"{zone_id}.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    data["rows"] = ["".join(row) for row in rows]
    data["stub"] = False
    data.update(extra)
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def ford() -> None:
    rows = blank(20, 20, ",")
    for y in range(7, 13):
        for x in range(1, 19):
            rows[y][x] = "W"
        for x in range(8, 12):
            rows[y][x] = "^"
        rows[y][7] = "T"
        rows[y][12] = "T"
    dump(
        "whispering_ford",
        rows,
        spawn={"x": 4, "y": 16},
        entries={"from_overworld": {"x": 3, "y": 16}},
        exits=[{"id": "to_road", "x": 18, "y": 18, "to": "overworld:node_ford"}],
        triggers=[{"id": "bridge", "x": 9, "y": 13, "encounter_id": "enc_ford_bandit_bridge"}],
        markers=[
            {
                "id": "bridge_note",
                "kind": "note",
                "x": 5,
                "y": 15,
                "title": "Bandit Bridge",
                "body": "Three Powers meet on the span. Strength beats Defence. Defence beats Speed. Speed beats Strength.",
            }
        ],
        patrols=[
            {
                "id": "bandit_str",
                "encounter_id": "enc_ford_bandit_bridge",
                "path": [{"x": 9, "y": 8}, {"x": 9, "y": 9}],
            },
            {
                "id": "bandit_def",
                "encounter_id": "enc_ford_bandit_bridge",
                "path": [{"x": 10, "y": 9}, {"x": 10, "y": 10}],
            },
            {
                "id": "bandit_spd",
                "encounter_id": "enc_ford_bandit_bridge",
                "path": [{"x": 9, "y": 10}, {"x": 10, "y": 11}],
            },
        ],
        tiles={
            "#": "wall",
            "T": "timber",
            "W": "water",
            ".": "stone",
            ",": "dirt",
            "^": "dais",
            "v": "vent",
            "L": "lamp",
        },
        blocked=["#", "T", "W"],
        elevation={"^": 1},
        lit=["L"],
    )


def ruins() -> None:
    rows = blank(28, 28, ".")
    for x, y in [(8, 10), (9, 9), (18, 10), (17, 9), (12, 8), (15, 8)]:
        put(rows, x, y, "P")
    for x in range(12, 17):
        put(rows, x, 4, "^")
    put(rows, 6, 18, "L")
    put(rows, 22, 18, "L")
    dump(
        "ley_ruins",
        rows,
        spawn={"x": 14, "y": 24},
        entries={"from_overworld": {"x": 14, "y": 23}},
        exits=[{"id": "to_road", "x": 26, "y": 26, "to": "overworld:node_ruins"}],
        triggers=[{"id": "court", "x": 14, "y": 18, "encounter_id": "enc_ley_ruins"}],
        markers=[
            {
                "id": "stream_shrine",
                "kind": "service",
                "service": "stream",
                "x": 14,
                "y": 5,
                "title": "Stream Shrine",
                "body": "A Stream trial. Meditate to raise Stream. A wall at 9 percent needs the trial.",
            },
            {
                "id": "method_manual",
                "kind": "pickup",
                "item_id": "item_method_manual",
                "x": 16,
                "y": 5,
                "title": "Method Manual",
                "body": "The first Method manual. Take it with E.",
            },
            {
                "id": "cover_note",
                "kind": "note",
                "x": 14,
                "y": 20,
                "title": "Cover",
                "body": "Pillars block a mage line. Interrupt a windup and the cast reverses.",
            },
        ],
        patrols=[
            {
                "id": "mage_west",
                "encounter_id": "enc_ley_ruins",
                "path": [{"x": 8, "y": 6}, {"x": 8, "y": 7}],
            },
            {
                "id": "guard",
                "encounter_id": "enc_ley_ruins",
                "path": [{"x": 14, "y": 12}, {"x": 15, "y": 12}],
            },
        ],
        tiles={
            "#": "wall",
            "P": "pillar",
            "L": "lamp",
            ".": "stone",
            ",": "dirt",
            "^": "dais",
            "T": "timber",
        },
        blocked=["#", "P", "T", "L"],
        elevation={"^": 1},
        lit=["L"],
    )


def outer() -> None:
    rows = blank(24, 24, ",")
    for x, y in [(3, 4), (5, 8), (20, 6), (18, 14), (7, 18), (4, 12)]:
        put(rows, x, y, "T")
    for x, y in [(10, 10), (11, 11), (15, 15)]:
        put(rows, x, y, "m")
    put(rows, 4, 3, "L")
    dump(
        "verdant_5a_outer",
        rows,
        spawn={"x": 20, "y": 20},
        entries={
            "from_overworld": {"x": 21, "y": 20},
            "from_5b": {"x": 5, "y": 2},
        },
        exits=[
            {"id": "to_road", "x": 22, "y": 22, "to": "overworld:node_verdant"},
            {"id": "to_heart", "x": 4, "y": 2, "to": "zone:verdant_5b_heart", "entry": "from_5a"},
        ],
        triggers=[{"id": "stalk", "x": 16, "y": 10, "encounter_id": "enc_verdant_outer"}],
        markers=[
            {
                "id": "scout_note",
                "kind": "note",
                "x": 12,
                "y": 14,
                "title": "Scout Note",
                "body": "Density D1. Resistance counts CON over 4 plus level over 10. A tonic or adaptation adds one. Safe when Resistance meets Density.",
            },
            {
                "id": "starter_herb",
                "kind": "pickup",
                "item_id": "item_field_herb",
                "x": 8,
                "y": 16,
                "title": "Field Herb",
                "body": "A starter herb. Take it with E.",
            },
        ],
        patrols=[
            {
                "id": "stalker",
                "encounter_id": "enc_verdant_outer",
                "path": [{"x": 16, "y": 8}, {"x": 17, "y": 8}],
            }
        ],
        tiles={
            "#": "wall",
            "T": "timber",
            "L": "lamp",
            ",": "dirt",
            ".": "stone",
            "m": "mote",
            "^": "dais",
        },
        blocked=["#", "T"],
        elevation={},
        lit=["L"],
        hooks=["scout_note.density_intro", "extract_gate"],
    )


def heart() -> None:
    rows = blank(28, 28, ",")
    for x, y in [(4, 8), (8, 4), (22, 8), (20, 22), (6, 20), (24, 14)]:
        put(rows, x, y, "T")
    put(rows, 6, 6, "X")
    for x in range(13, 16):
        for y in range(13, 16):
            put(rows, x, y, "^")
    put(rows, 14, 10, "m")
    put(rows, 18, 12, "L")
    dump(
        "verdant_5b_heart",
        rows,
        spawn={"x": 24, "y": 24},
        entries={"from_5a": {"x": 25, "y": 24}},
        exits=[{"id": "to_outer", "x": 26, "y": 24, "to": "zone:verdant_5a_outer", "entry": "from_5b"}],
        triggers=[
            {"id": "pack", "x": 12, "y": 20, "encounter_id": "enc_verdant_heart"},
            {"id": "alpha", "x": 14, "y": 17, "encounter_id": "enc_verdant_alpha"},
        ],
        markers=[
            {
                "id": "monolith",
                "kind": "service",
                "service": "monolith",
                "x": 14,
                "y": 14,
                "title": "Verdant Monolith",
                "body": "The Active Monolith. The Lv 9 Hard Wall breaks here after the Alpha falls.",
            },
            {
                "id": "sealed_fissure",
                "kind": "fissure",
                "x": 7,
                "y": 6,
                "title": "Sealed Fissure",
                "body": "Sealed D3 fissure. Lv 14 and above. It will not open.",
            },
            {
                "id": "rare_herb",
                "kind": "pickup",
                "item_id": "item_rare_herb",
                "x": 20,
                "y": 18,
                "title": "Rare Herb",
                "body": "A rare heart herb. Take it with E.",
            },
        ],
        patrols=[
            {
                "id": "alpha",
                "encounter_id": "enc_verdant_alpha",
                "path": [{"x": 14, "y": 16}, {"x": 15, "y": 16}],
            },
            {
                "id": "heart_beast",
                "encounter_id": "enc_verdant_heart",
                "path": [{"x": 10, "y": 20}, {"x": 11, "y": 20}],
            },
        ],
        tiles={
            "#": "wall",
            "T": "timber",
            "X": "fissure",
            "L": "lamp",
            ",": "dirt",
            ".": "stone",
            "m": "mote",
            "^": "dais",
        },
        blocked=["#", "T", "X"],
        elevation={"^": 1},
        lit=["L"],
        hooks=["monolith", "sealed_d3"],
    )


if __name__ == "__main__":
    ford()
    ruins()
    outer()
    heart()
    print("combat maps written")
