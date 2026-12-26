#!/usr/bin/env python3
"""Write Situla NPC schedules remapped onto the 40x40 village."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def block(window, start, end, zone, tile, facing, activity, key, hidden=False, bed=None, waypoints=None, variants=None, speed_note=None):
    row = {
        "window_id": window,
        "start_min": start,
        "end_min": end,
        "zone_id": zone,
        "target_tile": list(tile),
        "facing": facing,
        "activity_tag": activity,
        "dialogue_override_key": key,
        "shop_open": False,
        "sleep_hidden": hidden,
        "bed_tile": list(bed) if bed else None,
    }
    if waypoints:
        row["waypoints"] = [list(p) for p in waypoints]
    if variants:
        row["variants"] = variants
    return row


def npc(npc_id, role, name, zone, tile, blocks, speed=None, spawn_if=None):
    row = {
        "npc_id": npc_id,
        "role": role,
        "display_name": name,
        "home_glyph": {"zone_id": zone, "tile": list(tile)},
        "blocks": blocks,
    }
    if speed is not None:
        row["speed_tiles_per_second"] = speed
    if spawn_if:
        row["spawn_if"] = spawn_if
    return row


WINDOWS = {
    "morning": (360, 540),
    "work": (540, 1020),
    "evening_social": (1020, 1260),
    "night_sleep": (1260, 360),
}


def four(morning, work, evening, night):
    out = []
    for window, payload in (
        ("morning", morning),
        ("work", work),
        ("evening_social", evening),
        ("night_sleep", night),
    ):
        start, end = WINDOWS[window]
        out.append(block(window, start, end, *payload))
    return out


def main() -> None:
    npcs = [
        npc(
            "npc_situla_bren",
            "sluicewright",
            "Master Bren",
            "situla",
            (26, 11),
            four(
                ("situla_sluicewright_shop", (2, 2), "sw", "waking", "bren_morning", False, (2, 1), None, None),
                ("situla", (26, 11), "se", "working", None, False, None, None, None),
                ("situla_tea_hearth", (4, 4), "sw", "socializing", "bren_evening", False, None, [(25, 11), (18, 16), (9, 18)], None),
                ("situla_sluicewright_shop", (2, 4), "ne", "sleeping", "bren_sleep", True, (2, 1), [(25, 11)], None),
            ),
            1.35,
        ),
        npc(
            "npc_situla_mera",
            "cupbearer",
            "Sister Mera",
            "situla",
            (17, 15),
            four(
                ("situla_herbalist_hut", (2, 3), "sw", "waking", "mera_morning", False, (2, 2), None, None),
                ("situla", (17, 15), "sw", "working", None, False, None, [(12, 30), (17, 23)], None),
                (
                    "situla_tea_hearth",
                    (2, 4),
                    "se",
                    "socializing",
                    "mera_evening",
                    False,
                    None,
                    [(17, 16), (12, 18), (9, 18)],
                    [
                        {
                            "world_key": "aquarius_resolution",
                            "equals": "seal_high_cisterns",
                            "zone_id": "situla",
                            "target_tile": [14, 17],
                            "facing": "sw",
                            "activity_tag": "working",
                            "dialogue_override_key": "mera_evening_tents",
                        }
                    ],
                ),
                ("situla_herbalist_hut", (3, 3), "nw", "sleeping", "mera_sleep", True, (2, 2), [(12, 30)], None),
            ),
            1.3,
        ),
        npc(
            "npc_situla_oren",
            "reedborn",
            "Oren of the Reeds",
            "situla",
            (31, 24),
            four(
                ("situla_reedborn_shed", (3, 4), "sw", "fishing", "oren_morning", False, (2, 2), None, None),
                ("situla", (31, 24), "nw", "working", None, False, None, None, None),
                ("situla_tea_hearth", (5, 4), "sw", "socializing", "oren_evening", False, None, [(30, 28), (32, 23), (20, 23), (18, 18), (9, 18)], None),
                ("situla_reedborn_shed", (4, 2), "ne", "sleeping", "oren_sleep", True, (2, 2), [(30, 28)], None),
            ),
            1.4,
        ),
        npc(
            "npc_situla_thal",
            "cisternkin",
            "Elder Thal",
            "situla",
            (21, 14),
            four(
                ("situla", (17, 4), "sw", "waking", "thal_morning", False, None, [(11, 10), (17, 8)], None),
                ("situla", (21, 14), "sw", "working", None, False, None, [(18, 8)], None),
                ("situla_elder_cottage", (4, 3), "nw", "socializing", "thal_evening", False, (2, 2), [(18, 12), (11, 10)], None),
                ("situla_elder_cottage", (3, 3), "nw", "sleeping", "thal_sleep", True, (2, 2), [(11, 10)], None),
            ),
            1.25,
        ),
        npc(
            "npc_situla_halda",
            "villager",
            "Halda Greymill",
            "situla_mill_interior",
            (4, 4),
            four(
                ("situla_mill_interior", (3, 3), "se", "waking", "halda_morning", False, (2, 2), None, None),
                ("situla_mill_interior", (4, 4), "se", "working", "halda_work", False, None, None, None),
                ("situla", (21, 16), "sw", "socializing", "halda_evening", False, None, [(26, 18), (20, 18)], None),
                ("situla_mill_interior", (2, 2), "ne", "sleeping", "halda_sleep", True, None, [(26, 18)], None),
            ),
            1.28,
        ),
        npc(
            "npc_situla_tovin",
            "villager",
            "Tovin Copperknob",
            "situla",
            (25, 18),
            four(
                ("situla", (18, 18), "se", "working", "tovin_morning", False, None, [(25, 11)], None),
                ("situla", (25, 18), "sw", "working", "tovin_work", False, None, None, None),
                ("situla", (19, 23), "ne", "working", "tovin_evening", False, None, [(27, 18), (20, 20)], None),
                ("situla_sluicewright_shop", (4, 4), "nw", "sleeping", "tovin_sleep", True, None, [(25, 11)], None),
            ),
            1.5,
        ),
        npc(
            "npc_situla_marta",
            "villager",
            "Marta Hearthkettle",
            "situla_tea_hearth",
            (5, 5),
            four(
                ("situla", (16, 16), "ne", "waking", "marta_morning", False, None, [(9, 18), (14, 17)], None),
                ("situla_tea_hearth", (5, 5), "sw", "working", "marta_work", False, None, None, None),
                ("situla", (15, 13), "se", "socializing", "marta_evening", False, None, [(9, 18)], None),
                ("situla_tea_hearth", (4, 2), "nw", "sleeping", "marta_sleep", True, None, [(9, 18)], None),
            ),
            1.22,
        ),
        npc(
            "npc_situla_sela",
            "villager",
            "Sela Marshwhisper",
            "situla",
            (19, 16),
            four(
                ("situla", (5, 24), "se", "working", "sela_morning", False, None, [(8, 23)], None),
                ("situla", (19, 16), "sw", "working", "sela_work", False, None, [(17, 23)], None),
                ("situla", (7, 24), "sw", "socializing", "sela_evening", False, None, [(12, 23)], None),
                ("situla_reedborn_shed", (4, 4), "nw", "sleeping", "sela_sleep", True, (2, 2), [(30, 28)], None),
            ),
            1.32,
        ),
        npc(
            "npc_situla_doran",
            "villager",
            "Doran Brassanvil",
            "situla",
            (22, 11),
            four(
                ("situla", (27, 11), "sw", "working", "doran_morning", False, None, [(25, 11)], None),
                ("situla", (22, 11), "se", "working", "doran_work", False, None, None, None),
                ("situla", (11, 17), "sw", "socializing", "doran_evening", False, None, [(22, 12), (16, 16)], None),
                ("situla_sluicewright_shop", (5, 3), "ne", "sleeping", "doran_sleep", True, (2, 1), [(25, 11)], None),
            ),
            1.26,
        ),
        npc(
            "npc_situla_kale",
            "villager",
            "Kale Polewater",
            "situla",
            (32, 25),
            four(
                ("situla", (33, 26), "sw", "fishing", "kale_morning", False, None, None, None),
                ("situla", (32, 25), "nw", "working", "kale_work", False, None, None, None),
                ("situla", (34, 27), "sw", "fishing", "kale_evening", False, None, None, None),
                ("situla_reedborn_shed", (3, 4), "se", "sleeping", "kale_sleep", True, (2, 2), [(30, 28)], None),
            ),
            1.38,
        ),
        npc(
            "npc_situla_veyra",
            "villager",
            "Veyra Lockguard",
            "situla",
            (14, 13),
            four(
                ("situla", (18, 4), "sw", "patrolling", "veyra_morning", False, None, [(16, 8)], None),
                ("situla", (14, 13), "se", "patrolling", "veyra_work", False, None, None, None),
                ("situla", (18, 23), "ne", "patrolling", "veyra_evening", False, None, [(18, 18)], None),
                ("situla", (19, 4), "sw", "patrolling", "veyra_night", False, None, [(18, 8)], None),
            ),
            1.45,
        ),
        npc(
            "npc_situla_orlo",
            "villager",
            "Orlo Pinchcup",
            "situla",
            (22, 16),
            four(
                ("situla", (22, 15), "sw", "shopping", "orlo_morning", False, None, None, None),
                ("situla", (22, 16), "sw", "shopping", "orlo_work", False, None, None, None),
                ("situla", (30, 26), "nw", "shopping", "orlo_evening", False, None, [(24, 18), (32, 23)], None),
                ("situla_elder_cottage", (4, 4), "nw", "sleeping", "orlo_sleep", True, None, [(11, 10)], None),
            ),
            1.42,
        ),
        npc(
            "npc_situla_pip",
            "villager",
            "Pip Mudboots",
            "situla",
            (15, 15),
            four(
                ("situla", (17, 18), "se", "waking", "pip_morning", False, None, [(16, 16)], None),
                ("situla", (15, 15), "ne", "working", "pip_work", False, None, [(16, 16)], None),
                ("situla", (31, 27), "sw", "socializing", "pip_evening", False, None, [(20, 23), (32, 23)], None),
                ("situla_elder_cottage", (2, 4), "se", "sleeping", "pip_sleep", True, None, [(11, 10)], None),
            ),
            1.55,
        ),
        npc(
            "npc_situla_cistern_warden",
            "cisternkin",
            "Cistern-Kin Warden",
            "situla",
            (15, 16),
            four(
                ("situla", (15, 16), "sw", "patrolling", None, False, None, None, None),
                ("situla", (15, 16), "sw", "patrolling", None, False, None, None, None),
                ("situla", (16, 13), "sw", "patrolling", None, False, None, None, None),
                ("situla", (15, 16), "sw", "patrolling", None, False, None, None, None),
            ),
            1.33,
            {"world_key": "aquarius_resolution", "equals": "seal_high_cisterns"},
        ),
    ]

    for npc_row in npcs:
        if npc_row["npc_id"] != "npc_situla_orlo":
            continue
        for blk in npc_row["blocks"]:
            if blk["window_id"] in ("morning", "work", "evening_social"):
                blk["shop_open"] = True
            else:
                blk["shop_open"] = False
                blk["closed_line_key"] = "shop_closed_generic"

    # Warden work tile collides with Mera evening variant (15,16). Keep warden work at (14,16).
    npcs[-1]["home_glyph"]["tile"] = [14, 16]
    for blk in npcs[-1]["blocks"]:
        if blk["window_id"] in ("morning", "work", "night_sleep"):
            blk["target_tile"] = [14, 16]

    doc = {
        "$schema": "schemas/schedules.schema.json",
        "id": "npc_schedules",
        "windows": [
            {"window_id": "morning", "start_min": 360, "end_min": 540},
            {"window_id": "work", "start_min": 540, "end_min": 1020},
            {"window_id": "evening_social", "start_min": 1020, "end_min": 1260},
            {"window_id": "night_sleep", "start_min": 1260, "end_min": 360},
        ],
        "defaults": {
            "npc_tiles_per_second": 1.4,
            "door_fade_seconds": 0.25,
            "snap_jump_minutes": 15,
            "stuck_repath_seconds": 1.5,
            "stuck_snap_seconds": 3.0,
            "yield_seconds": 0.25,
        },
        "zones": {
            "situla": {
                "forbidden_rects": [
                    {
                        "id": "situla_wolf_corner",
                        "x": 2,
                        "y": 30,
                        "w": 10,
                        "h": 9,
                        "buffer": 2,
                        "unless_flag": "situla_wolf_cleared",
                    }
                ],
                "no_idle_tiles": [
                    [11, 9], [11, 10], [25, 10], [25, 11], [27, 18], [26, 18],
                    [9, 17], [9, 18], [12, 29], [12, 30], [29, 28], [30, 28],
                    [18, 0], [19, 0], [39, 13],
                ],
                "portals": [
                    {"building_id": "situla_elder_cottage", "exterior_zone": "situla", "door_tile": [11, 9], "exterior_approach": [11, 10], "interior_zone": "situla_elder_cottage", "interior_entry": [3, 5], "interior_exit": [3, 6]},
                    {"building_id": "situla_sluicewright_shop", "exterior_zone": "situla", "door_tile": [25, 10], "exterior_approach": [25, 11], "interior_zone": "situla_sluicewright_shop", "interior_entry": [3, 5], "interior_exit": [3, 6]},
                    {"building_id": "situla_mill", "exterior_zone": "situla", "door_tile": [27, 18], "exterior_approach": [26, 18], "interior_zone": "situla_mill_interior", "interior_entry": [3, 5], "interior_exit": [3, 6]},
                    {"building_id": "situla_tea_hearth", "exterior_zone": "situla", "door_tile": [9, 17], "exterior_approach": [9, 18], "interior_zone": "situla_tea_hearth", "interior_entry": [3, 5], "interior_exit": [3, 6]},
                    {"building_id": "situla_herbalist_hut", "exterior_zone": "situla", "door_tile": [12, 29], "exterior_approach": [12, 30], "interior_zone": "situla_herbalist_hut", "interior_entry": [3, 5], "interior_exit": [3, 6]},
                    {"building_id": "situla_reedborn_shed", "exterior_zone": "situla", "door_tile": [29, 28], "exterior_approach": [30, 28], "interior_zone": "situla_reedborn_shed", "interior_entry": [3, 5], "interior_exit": [3, 6]},
                ],
                "npcs": npcs,
            }
        },
    }
    path = ROOT / "data" / "schedules.json"
    path.write_text(json.dumps(doc, indent=2) + "\n", encoding="utf-8")
    print("wrote", path, "npcs", len(npcs))


if __name__ == "__main__":
    main()
