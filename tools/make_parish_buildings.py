#!/usr/bin/env python3
"""Build isometric parish buildings from the existing Situla cottage sprite."""

from __future__ import annotations

import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("rebuild", ROOT / "tools" / "rebuild_saint_caelum_art.py")
MOD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MOD)

SRC = ROOT / "assets" / "art" / "aquarius" / "buildings" / "situla_cottage_large.png"
OUT = ROOT / "assets" / "art" / "aquarius" / "buildings"


def tint(rows, roof_shift: tuple[int, int, int], stone_shift: tuple[int, int, int]):
    h = len(rows)
    out = []
    for y, row in enumerate(rows):
        next_row = []
        for px in row:
            if px[3] < 20:
                next_row.append(px)
                continue
            target = roof_shift if y < int(h * 0.42) else stone_shift
            next_row.append(MOD.shift(px, target) if not MOD.is_outline(px) else px)
        out.append(next_row)
    return out


def add_bell(rows):
    # Cottage canvas is tall; paint a small brass bell over the roof peak.
    h, w = len(rows), len(rows[0])
    cx = w // 2
    top = 8
    for y in range(top, top + 18):
        for x in range(cx - 6, cx + 7):
            if 0 <= y < h and 0 <= x < w:
                rows[y][x] = (0x1D, 0x17, 0x15, 255) if x in (cx - 6, cx + 6) or y in (top, top + 17) else (0xC6, 0xA1, 0x5A, 255)
    for y in range(top + 18, top + 24):
        rows[y][cx] = (0x7A, 0x5A, 0x28, 255)
    return rows


def main() -> None:
    _w, _h, cottage = MOD.read_png(SRC)
    chapel = add_bell(tint(cottage, (0x4A, 0x3A, 0x2C), (0x8C, 0x84, 0x74)))
    dorm = tint(cottage, (0x5A, 0x3A, 0x24), (0x7A, 0x62, 0x48))
    MOD.write_png(OUT / "saint_caelum_chapel_large.png", chapel)
    MOD.write_png(OUT / "saint_caelum_dormitory_large.png", dorm)
    print("wrote parish buildings from cottage")


if __name__ == "__main__":
    main()
