#!/usr/bin/env python3
"""Author Milestone 2 zones. Roads follow the screen axes so one key walks them.

Screen north/south is the (1, 1) avenue. Screen east/west is the (1, -1) cross.
The game loads the JSON this script writes.
"""

from __future__ import annotations

import json
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ZONES = ROOT / "data" / "zones"
BLOCKED = set("#TBLCFD")
NEIGHBOURS = [
    (-1, -1), (0, -1), (1, -1),
    (-1, 0), (1, 0),
    (-1, 1), (0, 1), (1, 1),
]
TILES = {
    "#": "wall", "T": "timber", "B": "boiler", "L": "lamp", "C": "crate",
    "F": "fire", "D": "dummy", ".": "stone", ",": "dirt", "v": "vent", "^": "dais",
}


def blank(w, h, fill="."):
    return [[fill for _ in range(w)] for _ in range(h)]


def border(grid):
    h, w = len(grid), len(grid[0])
    for x in range(w):
        grid[0][x] = "#"
        grid[h - 1][x] = "#"
    for y in range(h):
        grid[y][0] = "#"
        grid[y][w - 1] = "#"


def building(grid, x0, y0, x1, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            grid[y][x] = "T"
    if x1 - x0 >= 2 and y1 - y0 >= 2:
        for y in range(y0 + 1, y1):
            for x in range(x0 + 1, x1):
                grid[y][x] = "."


def in_bounds(grid, x, y):
    return 0 <= y < len(grid) and 0 <= x < len(grid[0])


def walkable(grid, x, y):
    return in_bounds(grid, x, y) and grid[y][x] not in BLOCKED


def reachable(grid, start):
    seen = set()
    queue = deque([start])
    while queue:
        x, y = queue.popleft()
        if (x, y) in seen or not walkable(grid, x, y):
            continue
        seen.add((x, y))
        for dx, dy in NEIGHBOURS:
            queue.append((x + dx, y + dy))
    return seen


def carve_line(grid, x, y, dx, dy, steps):
    h, w = len(grid), len(grid[0])
    for _ in range(steps):
        if 0 < x < w - 1 and 0 < y < h - 1 and grid[y][x] in ".T":
            grid[y][x] = ","
        x += dx
        y += dy


def punch_sealed(grid, start):
    for _ in range(12):
        area = reachable(grid, start)
        opened = False
        h, w = len(grid), len(grid[0])
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if grid[y][x] != "." or (x, y) in area:
                    continue
                for dx, dy in NEIGHBOURS:
                    nx, ny = x + dx, y + dy
                    if not in_bounds(grid, nx, ny) or grid[ny][nx] != "T":
                        continue
                    for ex, ey in NEIGHBOURS:
                        tx, ty = nx + ex, ny + ey
                        if (tx, ty) in area:
                            grid[ny][nx] = "."
                            opened = True
                            break
                    if opened:
                        break
                if opened:
                    break
            if opened:
                break
        if not opened:
            return
    raise SystemExit("sealed rooms remained")


def must(grid, start, points, label):
    area = reachable(grid, start)
    missing = [p for p in points if p not in area]
    if missing:
        print("\n".join("".join(row) for row in grid))
        raise SystemExit(f"{label} cannot reach {missing}")


def put(grid, x, y, ch):
    if grid[y][x] == ".":
        grid[y][x] = ch
        return True
    return False


def shell(zone_id, name, kind, w, h, density, stealth, hooks, stub=False, cluster=None, ring=None):
    doc = {
        "$schema": "schemas/zone.schema.json",
        "id": zone_id,
        "display_name": name,
        "phase": 1,
        "kind": kind,
        "year_sc": 1017,
        "size": {"w": w, "h": h},
        "tile_size": {"w": 32, "h": 16},
        "tileset_id": "tilesets/valley",
        "density": density,
        "day_night": True,
        "stealth_enabled": stealth,
        "blocked": ["#", "T", "B", "L", "C", "F", "D"],
        "elevation": {"^": 1},
        "tiles": TILES,
        "lit": ["L", "B", "F"],
        "hooks": hooks,
        "stub": stub,
        "exits": [],
        "markers": [],
        "patrols": [],
        "entries": {},
        "rows": [],
        "spawn": {"x": 1, "y": 1},
    }
    if cluster:
        doc["cluster_id"] = cluster
        doc["ring"] = ring
    return doc


def emit(doc, grid):
    doc["rows"] = ["".join(row) for row in grid]
    path = ZONES / f"{doc['id']}.json"
    path.write_text(json.dumps(doc, indent=2) + "\n", encoding="utf-8")
    print("wrote", doc["id"])


def courtyard():
    g = blank(32, 32)
    border(g)
    building(g, 8, 2, 18, 7)     # north hall, Director
    building(g, 8, 16, 14, 22)   # foreground timber, smith wing
    building(g, 20, 12, 27, 18)  # east lodge
    carve_line(g, 1, 1, 1, 1, 30)
    carve_line(g, 2, 26, 1, -1, 24)  # cross through (14, 14): 14+14=28, start (2, 26)
    g[0][0] = ","
    g[31][31] = ","
    punch_sealed(g, (14, 14))
    put(g, 12, 4, ".")  # keep the director tile open if a prop would land later
    for cell, ch in [
        ((12, 12), "L"), ((16, 12), "L"), ((12, 16), "L"), ((17, 15), "B"),
        ((18, 15), "v"), ((16, 16), "F"), ((11, 13), "C"), ((15, 13), "^"),
        ((13, 15), "^"), ((22, 14), "L"), ((10, 18), "B"), ((11, 18), "v"),
        ((26, 29), "T"), ((29, 26), "T"), ((6, 6), "L"),
    ]:
        put(g, cell[0], cell[1], ch)
    doc = shell(
        "academy_courtyard", "Stargazer Academy Courtyard", "hub", 32, 32, "D0", True,
        ["noticeboard", "director"],
    )
    doc["spawn"] = {"x": 14, "y": 14}
    doc["entries"] = {"from_yard": {"x": 2, "y": 2}, "from_overworld": {"x": 29, "y": 29}}
    doc["exits"] = [
        {"id": "to_yard", "x": 0, "y": 0, "to": "zone:academy_yard", "entry": "from_court"},
        {"id": "to_road", "x": 31, "y": 31, "to": "overworld:node_academy"},
    ]
    doc["markers"] = [
        {
            "id": "director", "kind": "npc", "unit_id": "npc_alphere_ouranos",
            "x": 12, "y": 4, "title": "Alphere Ouranos",
            "body": "The Academy holds the valley in 1017. Train in the yard. Rest in the dorm. The gate road leads to the hamlet.",
        },
        {
            "id": "notice", "kind": "notice", "x": 11, "y": 14,
            "title": "Noticeboard",
            "body": "Atlas Rotfather Cluster is spoken of up north. No-Church Tepes keeps its own seat. Green-mana Cultists are only a rumor. Year 1017.",
        },
    ]
    doc["patrols"] = [{
        "id": "gate_guard", "name": "Gate Guard", "encounter_id": "enc_gate_watch",
        "path": [{"x": 20, "y": 20}, {"x": 26, "y": 26}],
    }]
    goals = [(12, 4), (11, 14), (2, 2), (29, 29), (0, 0), (31, 31), (20, 20), (26, 26)]
    must(g, (14, 14), goals, "courtyard")
    emit(doc, g)


def yard():
    g = blank(32, 32)
    border(g)
    building(g, 11, 3, 17, 9)    # library
    building(g, 3, 12, 9, 18)    # infirmary
    building(g, 18, 22, 26, 28)  # dorm
    carve_line(g, 1, 1, 1, 1, 30)
    g[31][31] = ","
    punch_sealed(g, (8, 8))
    put(g, 7, 8, "D")
    for cell, ch in [
        ((6, 6), "L"), ((10, 6), "L"), ((5, 10), "B"), ((6, 10), "v"),
        ((9, 7), "^"), ((6, 9), "^"), ((13, 5), "C"), ((15, 6), "C"),
        ((5, 14), "C"), ((6, 16), "L"), ((20, 24), "C"), ((24, 26), "C"),
        ((22, 24), "L"), ((21, 26), "F"),
    ]:
        put(g, cell[0], cell[1], ch)
    doc = shell(
        "academy_yard", "Training Yard", "hub", 32, 32, "D0", False,
        ["training_dummy", "library", "infirmary", "dorm"],
    )
    doc["spawn"] = {"x": 8, "y": 9}
    doc["entries"] = {"from_court": {"x": 29, "y": 29}}
    doc["exits"] = [
        {"id": "to_court", "x": 31, "y": 31, "to": "zone:academy_courtyard", "entry": "from_yard"},
    ]
    doc["markers"] = [
        {
            "id": "target_dummy", "kind": "dummy", "x": 7, "y": 8, "hp": 80,
            "power": "defence", "tier": "novice", "mana_level": 1, "stream_pct": 0,
            "can_rps": True,
            "stats": {"str": 2, "con": 4, "dex": 2, "int": 1, "luk": 1},
            "title": "Target Dummy",
            "body": "Strike with the attack key while adjacent. Reset clears Strain and stands the dummy back up.",
        },
        {
            "id": "library", "kind": "notice", "x": 13, "y": 6,
            "title": "Library",
            "body": "Methods and the first manuals are shelved here. The yard dummy is for practice only.",
        },
        {
            "id": "infirmary", "kind": "notice", "x": 5, "y": 15,
            "title": "Infirmary",
            "body": "Cuts and bruises are bound here. Mana Rot is named at the hamlet shrine.",
        },
        {
            "id": "dorm_rest", "kind": "service", "service": "rest", "place": "hub",
            "x": 22, "y": 25, "title": "Academy Dorm",
            "body": "Rest clears Strain and Shattered Circuits and refills HP. Mild Rot lifts. Stacked Rot needs the shrine.",
        },
    ]
    goals = [(8, 9), (13, 6), (5, 15), (22, 25), (29, 29), (31, 31), (8, 8)]
    must(g, (8, 9), goals, "yard")
    # Dummy itself is blocked; a neighbour must be the spawn.
    if max(abs(8 - 7), abs(9 - 8)) != 1:
        raise SystemExit("spawn is not adjacent to the dummy")
    emit(doc, g)


def crossroads():
    g = blank(24, 24)
    border(g)
    building(g, 3, 8, 8, 14)     # inn
    building(g, 14, 3, 20, 8)    # merchant
    building(g, 4, 16, 10, 21)   # shrine
    building(g, 15, 14, 21, 20)  # apothecary
    carve_line(g, 1, 1, 1, 1, 22)
    carve_line(g, 2, 20, 1, -1, 18)  # through (11, 11): sum 22
    g[23][23] = ","
    punch_sealed(g, (11, 11))
    for cell, ch in [
        ((9, 10), "L"), ((12, 9), "L"), ((10, 13), "L"), ((13, 12), "L"),
        ((9, 12), "B"), ((10, 12), "v"), ((14, 10), "C"), ((16, 12), "F"),
        ((8, 8), "L"),
    ]:
        put(g, cell[0], cell[1], ch)
    doc = shell(
        "crossroads", "Riverside Hamlet", "hub", 24, 24, "D0", True,
        ["inn", "merchant", "shrine", "apothecary", "bounty"],
    )
    doc["spawn"] = {"x": 11, "y": 11}
    doc["entries"] = {"from_overworld": {"x": 21, "y": 21}}
    doc["exits"] = [
        {"id": "to_road", "x": 23, "y": 23, "to": "overworld:node_crossroads"},
    ]
    doc["markers"] = [
        {
            "id": "inn", "kind": "service", "service": "rest", "place": "hub",
            "x": 5, "y": 11, "title": "Hamlet Inn",
            "body": "Rest clears Strain and Shattered Circuits and refills HP. Mild Rot lifts. Stacked Rot needs the shrine.",
        },
        {
            "id": "merchant", "kind": "service", "service": "merchant", "cost": 8,
            "x": 17, "y": 5, "title": "Valley Merchant",
            "body": "A road pack for the valley. Gold is the only coin.",
        },
        {
            "id": "bounty", "kind": "service", "service": "bounty",
            "x": 12, "y": 10, "title": "Bounty Board",
            "body": "Ford bandits are posted. The bridge fight is not joined yet.",
        },
        {
            "id": "shrine", "kind": "service", "service": "shrine", "place": "shrine",
            "x": 6, "y": 18, "title": "Church Shrine",
            "body": "A minor Church shrine. Mana Rot can be lifted here. A stacked Rot does not yield to an ordinary bed.",
        },
        {
            "id": "apothecary", "kind": "service", "service": "apothecary",
            "item_id": "item_crossroads_tonic", "cost": 12,
            "x": 17, "y": 16, "title": "Clan Apothecary",
            "body": "Crossroads resistance tonic. Cluster resistance +1 while it lasts.",
        },
    ]
    doc["patrols"] = [{
        "id": "hamlet_watch", "name": "Hamlet Watch", "encounter_id": "enc_hamlet_watch",
        "path": [{"x": 16, "y": 16}, {"x": 20, "y": 20}],
    }]
    goals = [(5, 11), (17, 5), (12, 10), (6, 18), (17, 16), (21, 21), (23, 23), (16, 16), (20, 20)]
    must(g, (11, 11), goals, "crossroads")
    emit(doc, g)


def stub(zone_id, name, kind, w, h, density, node, title, body, hooks, cluster=None, ring=None, motes=False):
    g = blank(w, h, "." if motes else ",")
    border(g)
    carve_line(g, 1, 1, 1, 1, w - 2)
    g[h - 1][w - 1] = "," if not motes else "."
    mid = w // 2
    put(g, 3, 4, "T")
    put(g, w - 4, 3, "L")
    put(g, 4, h - 5, "B")
    put(g, 5, h - 5, "v")
    put(g, mid, mid - 3, "F")
    if motes:
        put(g, 6, 8, "L")
        put(g, w - 6, 7, "L")
        put(g, 8, h - 8, "L")
    doc = shell(zone_id, name, kind, w, h, density, True, hooks, True, cluster, ring)
    doc["spawn"] = {"x": mid, "y": mid}
    doc["entries"] = {"from_overworld": {"x": w - 3, "y": h - 3}}
    doc["exits"] = [
        {"id": "to_road", "x": w - 1, "y": h - 1, "to": f"overworld:{node}"},
    ]
    note_y = mid - 2
    if g[note_y][mid] in ".,":
        pass
    else:
        note_y = mid
    doc["markers"] = [{
        "id": "stub_note",
        "kind": "note" if motes else "stub",
        "x": mid,
        "y": note_y,
        "title": title,
        "body": body,
        "greet": True,
    }]
    goals = [(mid, mid), (w - 3, h - 3), (w - 1, h - 1), (mid, note_y)]
    must(g, (mid, mid), goals, zone_id)
    emit(doc, g)


def main():
    courtyard()
    yard()
    crossroads()
    stub(
        "whispering_ford", "Whispering Ford", "tactical_arena", 20, 20, "D0",
        "node_ford", "Whispering Ford",
        "The bridge is quiet. The fight is not joined yet.",
        ["bandit_bridge"],
    )
    stub(
        "ley_ruins", "Sunken Ley-Ruins", "exploration", 28, 28, "D0",
        "node_ruins", "Sunken Ley-Ruins",
        "The shrine and the manual wait. No duel is joined yet.",
        ["stream_shrine", "first_manual"],
    )
    stub(
        "verdant_5a_outer", "Verdant Outer Perimeter", "cluster_ring", 24, 24, "D1",
        "node_verdant", "Scout Note",
        "Density D1. Resistance counts CON and level and a tonic. Safe when Resistance meets Density.",
        ["scout_note.density_intro"],
        "cluster_verdant", "outer", True,
    )


if __name__ == "__main__":
    main()
