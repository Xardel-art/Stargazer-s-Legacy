#!/usr/bin/env python3
"""Generate the 40x40 Situla exterior and six 7x7 interiors."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ZONES = ROOT / "data" / "zones"

W = 40
H = 40


def blank() -> list[list[str]]:
    grid = [["x" for _ in range(W)] for _ in range(H)]
    for y in range(1, H - 1):
        for x in range(1, W - 1):
            grid[y][x] = ","
    return grid


def fill(grid, x0, y0, x1, y1, ch: str) -> None:
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= x < W and 0 <= y < H:
                grid[y][x] = ch


def put(grid, x: int, y: int, ch: str) -> None:
    grid[y][x] = ch


def build_exterior() -> list[str]:
    g = blank()

    # North Canal Road and archway.
    fill(g, 17, 0, 20, 4, ".")
    put(g, 16, 3, "T")
    put(g, 21, 3, "T")

    # East Reed-Flats road.
    fill(g, 24, 11, 38, 13, ".")
    fill(g, 38, 12, 38, 14, ".")
    fill(g, 39, 12, 39, 14, ".")

    # Village square.
    fill(g, 13, 11, 24, 17, ".")
    put(g, 18, 14, "W")
    put(g, 19, 14, "W")
    put(g, 18, 15, "W")
    put(g, 19, 15, "W")
    put(g, 23, 16, "C")

    # North-south spine through the square and main bridge.
    fill(g, 17, 4, 20, 18, ".")
    fill(g, 17, 23, 20, 29, ".")

    # Building aprons and yards.
    fill(g, 8, 9, 14, 10, ".")  # elder
    fill(g, 22, 10, 29, 11, ".")  # sluicewright yard
    fill(g, 6, 17, 12, 18, ".")  # tea house
    fill(g, 25, 18, 28, 18, ".")  # mill apron
    fill(g, 10, 29, 16, 30, ".")  # herbalist cobble apron
    fill(g, 29, 23, 34, 28, "=")  # ferry dock
    fill(g, 29, 28, 31, 28, "=")

    # Canal, curbs, bridges, millrace, ferry basin.
    fill(g, 1, 18, 38, 18, "d")
    fill(g, 1, 23, 38, 23, "d")
    fill(g, 0, 19, 39, 22, "~")
    fill(g, 17, 19, 20, 22, "=")
    fill(g, 32, 19, 33, 22, "=")
    fill(g, 29, 21, 34, 24, "~")
    fill(g, 29, 23, 34, 27, "=")
    fill(g, 29, 18, 31, 19, "~")  # millrace
    fill(g, 26, 18, 28, 18, ".")
    fill(g, 17, 18, 20, 18, ".")
    fill(g, 32, 18, 33, 18, ".")
    fill(g, 17, 23, 20, 23, ".")
    fill(g, 32, 23, 33, 23, "=")

    # South lanes.
    fill(g, 12, 24, 13, 35, "d")
    fill(g, 15, 30, 16, 35, "d")
    fill(g, 24, 24, 28, 29, "d")

    # Vegetable and herb patch, shifted south so the hut exits onto cobble.
    fill(g, 10, 31, 16, 34, "d")
    put(g, 10, 31, "C")

    # Timber Wolf meadow and boulders.
    fill(g, 2, 30, 11, 38, ",")
    fill(g, 12, 34, 16, 35, "d")
    put(g, 5, 32, "R")
    put(g, 9, 36, "R")

    # Lived-in micro props.
    put(g, 7, 7, "C")  # clothesline / firewood
    put(g, 31, 25, "C")  # dock baskets

    # Trees.
    for x, y in [(3, 3), (6, 2), (31, 3), (35, 5), (3, 10), (2, 16), (20, 35), (26, 35)]:
        put(g, x, y, "T")
    for x, y in [(2, 23), (6, 23), (35, 26), (36, 29), (2, 29), (1, 36), (11, 37)]:
        put(g, x, y, "I")

    # Restore roads after tree stamps if needed.
    fill(g, 17, 0, 20, 2, ".")
    fill(g, 38, 12, 39, 14, ".")
    for y in range(H):
        if g[y][0] != "I":
            g[y][0] = "x"
        if y < 12 or y > 14:
            g[y][39] = "x"
    for x in range(W):
        g[39][x] = "x"
        if x < 17 or x > 20:
            g[0][x] = "x"

    # Wellhead sits on the square after road stamps.
    put(g, 18, 14, "W")
    put(g, 19, 14, "W")
    put(g, 18, 15, "W")
    put(g, 19, 15, "W")
    put(g, 23, 16, "C")

    # Work-window home glyphs. Schedules skip these and draw live NPCs.
    put(g, 26, 11, "S")  # Master Bren
    put(g, 17, 15, "U")  # Sister Mera
    put(g, 31, 24, "D")  # Oren
    put(g, 21, 14, "E")  # Elder Thal
    put(g, 25, 18, "V")  # Tovin
    put(g, 19, 16, "V")  # Sela
    put(g, 22, 11, "V")  # Doran
    put(g, 32, 25, "V")  # Kale
    put(g, 14, 13, "V")  # Veyra
    put(g, 22, 16, "V")  # Orlo
    put(g, 15, 15, "V")  # Pip
    # Halda and Marta work indoors.

    return ["".join(row) for row in g]


def interior(zone_id: str, name: str, rows: list[str], floor: str) -> dict:
    tiles = {
        "#": "interior_wall",
        ".": floor,
        "F": "hearth",
        "Q": "table",
        "J": "bed",
        "Y": "workbench",
        "S": "shelf",
        "B": "barrels",
        "X": "exit_rug",
        "V": floor,
        "P": floor,
    }
    return {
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
        "tiles": tiles,
    }


def write_json(path: Path, doc: dict) -> None:
    path.write_text(json.dumps(doc, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    rows = build_exterior()
    assert all(len(row) == 40 for row in rows) and len(rows) == 40
    situla = {
        "$schema": "schemas/zone.schema.json",
        "id": "situla",
        "display_name": "Situla",
        "phase": 1,
        "kind": "hub",
        "year_sc": 1017,
        "size": {"w": 40, "h": 40},
        "tile_size": {"w": 64, "h": 32},
        "tileset_id": "tilesets/aquarius",
        "density": "D0",
        "day_night": True,
        "stealth_enabled": False,
        "exits": [
            {"id": "north_canal_road", "x": 18, "y": 0, "to": "zone:canal_road"},
            {"id": "north_canal_road_b", "x": 19, "y": 0, "to": "zone:canal_road"},
            {"id": "east_reed_flats", "x": 39, "y": 13, "to": "zone:reed_flats"},
        ],
        "rows": rows,
        "spawn": {"x": 18, "y": 16},
        "blocked": ["x", "T", "B", "W", "C", "~", "I", "R"],
        "elevation": {},
        "tiles": {
            "#": "wall",
            "x": "grass",
            "T": "timber",
            "B": "grass",
            "H": "cobble",
            "W": "well",
            "C": "crate",
            "R": "crate",
            "L": "lamp",
            "~": "water",
            "=": "planks",
            ".": "cobble",
            ",": "grass",
            "S": "cobble",
            "U": "cobble",
            "D": "planks",
            "E": "cobble",
            "V": "cobble",
            "N": "cobble",
            "d": "dirt",
            "I": "willow",
        },
    }
    write_json(ZONES / "situla.json", situla)

    interiors = [
        interior(
            "situla_elder_cottage",
            "Elder Thal's Cottage",
            ["#######", "#F...S#", "#BJ.Q.#", "#.....#", "#.....#", "#.....#", "#..X..#"],
            "wood",
        ),
        interior(
            "situla_sluicewright_shop",
            "Sluicewright Workshop",
            ["#######", "#J...S#", "#B..Q.#", "#Y....#", "#.....#", "#.....#", "#..X..#"],
            "stone",
        ),
        interior(
            "situla_mill_interior",
            "Situla Canal Mill",
            ["#######", "#B.Y.S#", "#.....#", "#.....#", "#Q..V.#", "#B....#", "#..X..#"],
            "stone",
        ),
        interior(
            "situla_tea_hearth",
            "The Brass Pitcher",
            ["#######", "#F...S#", "#.....#", "#Q...Q#", "#.....#", "#B...V#", "#..X..#"],
            "wood",
        ),
        interior(
            "situla_herbalist_hut",
            "Cupbearer Herbalist Hut",
            ["#######", "#S...S#", "#BJ.Y.#", "#.....#", "#....J#", "#.....#", "#..X..#"],
            "wood",
        ),
        interior(
            "situla_reedborn_shed",
            "Reedborn Boathouse",
            ["#######", "#S..Y.#", "#BJ...#", "#..Q..#", "#B....#", "#.....#", "#..X..#"],
            "wood",
        ),
    ]
    for doc in interiors:
        write_json(ZONES / f"{doc['id']}.json", doc)

    for leftover in ("situla_cottage_interior.json",):
        path = ZONES / leftover
        if path.exists():
            path.unlink()

    print("wrote situla 40x40 and 6 interiors")
    for i, row in enumerate(rows):
        print(f"{i:02d} {row}")


if __name__ == "__main__":
    main()
