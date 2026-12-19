#!/usr/bin/env python3
"""Locked 70/30 v3.6 world art. Ground is 2-tone with no outlines; figures and props keep a 1px #1D1715 outline."""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"

OUT = (0x1D, 0x17, 0x15, 255)
CLEAR = (0, 0, 0, 0)

# Manifest-adjacent valley palette.
STONE_L = (0x8A, 0x85, 0x7C, 255)
STONE_M = (0x7D, 0x82, 0x87, 255)
STONE_D = (0x5C, 0x60, 0x66, 255)
FLAG_L = (0x9A, 0x96, 0x8C, 255)
FLAG_D = (0x6E, 0x72, 0x76, 255)
DIRT_L = (0xC9, 0xAD, 0x7F, 255)
DIRT_D = (0xA8, 0x88, 0x5C, 255)
GRASS_L = (0x5F, 0x7A, 0x3E, 255)
GRASS_D = (0x4D, 0x6B, 0x2B, 255)
MOSS_L = (0x4E, 0x7A, 0x48, 255)
MOSS_D = (0x2F, 0x5A, 0x34, 255)
WATER_L = (0x4A, 0x7A, 0x8A, 255)
WATER_D = (0x2C, 0x54, 0x64, 255)
FORD_L = (0x8A, 0x9A, 0x8C, 255)
FORD_D = (0x5A, 0x6A, 0x62, 255)
RUIN_L = (0x7A, 0x78, 0x70, 255)
RUIN_D = (0x4E, 0x4C, 0x48, 255)
YARD_L = (0xB8, 0xA0, 0x78, 255)
YARD_D = (0x8E, 0x78, 0x54, 255)
WOOD_D = (0x46, 0x2A, 0x1C, 255)
WOOD_L = (0x82, 0x52, 0x30, 255)
WOOD_M = (0x64, 0x3C, 0x24, 255)
BRASS_D = (0x7A, 0x5A, 0x28, 255)
BRASS = (0xC6, 0xA1, 0x5A, 255)
BRASS_L = (0xF0, 0xD4, 0x8A, 255)
COPPER_D = (0x8C, 0x53, 0x27, 255)
COPPER_L = (0xC8, 0x8A, 0x3B, 255)
CYAN = (0x3E, 0xC8, 0xE0, 255)
CYAN_D = (0x14, 0x6E, 0x82, 255)
HOOD_D = (0x24, 0x38, 0x68, 255)
HOOD_L = (0x4E, 0x70, 0xBA, 255)
SKIN = (0xE0, 0xC0, 0xA0, 255)
SKIN_D = (0x96, 0x6C, 0x4E, 255)
LEG_D = (0x24, 0x1E, 0x1A, 255)
LEG_L = (0x48, 0x3C, 0x32, 255)
STEEL = (0xC6, 0xCA, 0xD2, 255)
STEEL_D = (0x6A, 0x70, 0x7A, 255)
GUN_D = (0x3A, 0x3F, 0x47, 255)
GUN_L = (0x5A, 0x62, 0x6E, 255)
RED_D = (0x7A, 0x28, 0x28, 255)
RED_L = (0xB5, 0x33, 0x2A, 255)
GOLD_D = (0x8A, 0x6A, 0x28, 255)
GOLD_L = (0xD4, 0xA6, 0x4A, 255)
GREEN_D = (0x2A, 0x5A, 0x2C, 255)
GREEN_L = (0x3E, 0x8E, 0x41, 255)
PURPLE_D = (0x3A, 0x28, 0x58, 255)
PURPLE_L = (0x6A, 0x4A, 0x8A, 255)
CREAM = (0xE8, 0xE2, 0xD0, 255)
CREAM_D = (0xB8, 0xAE, 0x96, 255)
AMBER = (0xFF, 0x8C, 0x24, 255)
WHITE = (0xF4, 0xF0, 0xE4, 255)


def blank(w: int, h: int):
    return [[CLEAR for _ in range(w)] for _ in range(h)]


def put(img, x: int, y: int, color) -> None:
    if 0 <= y < len(img) and 0 <= x < len(img[0]) and color[3]:
        img[y][x] = color


def get(img, x: int, y: int):
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        return img[y][x]
    return CLEAR


def rect(x: int, y: int, w: int, h: int) -> set:
    return {(xx, yy) for yy in range(y, y + h) for xx in range(x, x + w)}


def blit(dest, src, ox: int, oy: int) -> None:
    for y, row in enumerate(src):
        for x, color in enumerate(row):
            if color[3]:
                put(dest, ox + x, oy + y, color)


def mirror(img):
    return [list(reversed(row)) for row in img]


def outline_union(img, union: set) -> None:
    for x, y in union:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if (nx, ny) not in union:
                put(img, nx, ny, OUT)


def paint(parts: list, w=32, h=32):
    union: set = set()
    for mask, _color in parts:
        union |= mask
    img = blank(w, h)
    outline_union(img, union)
    for mask, color in parts:
        for x, y in mask:
            put(img, x, y, color)
    return img


def split(mask: set, dark, light):
    if not mask:
        return []
    xs = [p[0] for p in mask]
    ys = [p[1] for p in mask]
    # Top-left light, bottom-right dark.
    cut = (min(xs) + max(xs) + min(ys) + max(ys)) / 2
    dark_set = {p for p in mask if p[0] + p[1] >= cut}
    light_set = mask - dark_set
    return [(dark_set, dark), (light_set, light)]


def diamond_mask(w: int, h: int) -> set:
    cx = (w - 1) / 2
    cy = (h - 1) / 2
    inside = set()
    for y in range(h):
        for x in range(w):
            if abs(x - cx) / (w / 2) + abs(y - cy) / (h / 2) <= 1.001:
                inside.add((x, y))
    return inside


def ground(hi, lo, speck=None, cracks=None, w=32, h=16):
    img = blank(w, h)
    inside = diamond_mask(w, h)
    cx = (w - 1) / 2
    cy = (h - 1) / 2
    for x, y in inside:
        lit = (x - cx) + (y - cy) * 1.6 < 0
        put(img, x, y, hi if lit else lo)
    if speck:
        for x, y, color in speck:
            if (x, y) in inside:
                put(img, x, y, color)
    if cracks:
        for x, y in cracks:
            if (x, y) in inside:
                put(img, x, y, cracks[0] if isinstance(cracks, dict) else RUIN_D)
    return img


def flagstone():
    img = ground(FLAG_L, FLAG_D, speck=[(10, 5, STONE_M), (20, 9, STONE_D), (14, 11, STONE_M)])
    inside = diamond_mask(32, 16)
    for x, y in ((8, 7), (9, 8), (16, 4), (17, 5), (22, 8), (15, 10)):
        if (x, y) in inside:
            put(img, x, y, STONE_D)
    return img


def cobble():
    img = ground(STONE_L, STONE_D, speck=[(12, 6, FLAG_L), (19, 8, FLAG_D), (15, 10, STONE_M)])
    return img


def dirt():
    return ground(DIRT_L, DIRT_D, speck=[(11, 6, DIRT_D), (18, 9, (0xB8, 0x98, 0x68, 255)), (14, 11, DIRT_L)])


def grass():
    return ground(GRASS_L, GRASS_D, speck=[(10, 5, GRASS_D), (17, 8, (0x6E, 0x8A, 0x48, 255)), (21, 10, GRASS_L), (13, 11, GRASS_D)])


def forest():
    return ground(MOSS_L, MOSS_D, speck=[(9, 6, GRASS_D), (16, 4, MOSS_L), (20, 9, GREEN_D), (12, 11, MOSS_L)])


def yard():
    return ground(YARD_L, YARD_D, speck=[(12, 7, DIRT_D), (18, 9, YARD_L)])


def ruin():
    img = ground(RUIN_L, RUIN_D, speck=[(11, 6, STONE_D), (19, 9, RUIN_L)])
    inside = diamond_mask(32, 16)
    for x, y in ((10, 8), (11, 8), (12, 9), (18, 5), (19, 6), (16, 11)):
        if (x, y) in inside:
            put(img, x, y, (0x3A, 0x38, 0x36, 255))
    put(img, 15, 7, CYAN_D)
    return img


def water():
    img = ground(WATER_L, WATER_D, speck=[(12, 6, (0x6A, 0x9A, 0xA8, 255)), (18, 9, WATER_L), (14, 11, WATER_D)])
    return img


def ford():
    img = ground(FORD_L, FORD_D, speck=[(11, 7, WATER_L), (20, 8, FORD_L), (15, 10, WATER_D)])
    return img


def dais():
    img = ground((0x8A, 0x78, 0x58, 255), (0x5C, 0x4E, 0x38, 255))
    for x, y in ((8, 4), (23, 4), (15, 2), (15, 12), (16, 8)):
        put(img, x, y, BRASS_L)
    return img


def vent():
    img = ground(STONE_L, STONE_D)
    for x in range(11, 21):
        put(img, x, 6, GUN_D)
        put(img, x, 9, GUN_D)
        put(img, x, 7, BRASS if x % 2 == 0 else BRASS_D)
    put(img, 15, 8, CYAN)
    put(img, 16, 8, CYAN)
    return img


def raised():
    img = blank(32, 24)
    blit(img, flagstone(), 0, 0)
    for y in range(16, 23):
        inset = (y - 16) * 2
        for x in range(inset, 32 - inset):
            edge = x in (inset, 31 - inset) or y == 22
            put(img, x, y, OUT if edge else (STONE_D if x > 16 else STONE_L))
    return img


def select():
    img = blank(32, 16)
    inside = diamond_mask(32, 16)
    for x, y in inside:
        edge = any((x + dx, y + dy) not in inside for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if edge:
            img[y][x] = (255, 255, 255, 255)
    return img


def shadow():
    img = blank(16, 8)
    for y in range(8):
        for x in range(16):
            if abs(x - 7.5) / 8 + abs(y - 3.5) / 4 <= 1:
                img[y][x] = (0x1D, 0x17, 0x15, 180)
    return img


def iso_block(top_l, top_d, left, right, h=32):
    """2:1 cube. Top diamond, then 16px faces down to the tile foot."""
    img = blank(32, h)
    top = diamond_mask(32, 16)
    for x, y in top:
        put(img, x, y, top_l if (x + y * 2) < 30 else top_d)
    # Faces: left from (0,8)->(16,16), right from (31,8)->(16,16), drop 15px.
    for drop in range(1, 16):
        y = 8 + drop
        # left face
        for x in range(0, 16):
            # parallelogram: top edge y = 8 + x/2, bottom = that + 15
            top_y = 8 + (x // 2)
            if top_y < y <= top_y + 15 and y < h:
                put(img, x, y, left)
        for x in range(16, 32):
            top_y = 8 + ((31 - x) // 2)
            if top_y < y <= top_y + 15 and y < h:
                put(img, x, y, right)
    # Outlines
    for x, y in top:
        if any((x + dx, y + dy) not in top for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            put(img, x, y, OUT)
    for drop in range(0, 16):
        put(img, 0, 8 + drop, OUT)
        put(img, 31, 8 + drop, OUT)
        put(img, 16, 16 + drop, OUT)
        if 16 + drop < h:
            # bottom rim
            left_x = drop
            right_x = 31 - drop
            if drop < 16:
                put(img, min(15, drop), 23 + (drop // 2) if drop < 16 else 31, OUT)
    for x in range(0, 17):
        put(img, x, min(h - 1, 23 + (x // 2)), OUT)
    for x in range(16, 32):
        put(img, x, min(h - 1, 23 + ((31 - x) // 2)), OUT)
    return img


def wall_stone():
    return iso_block(STONE_L, STONE_D, STONE_D, STONE_M)


def wall_timber():
    img = iso_block(WOOD_L, WOOD_D, WOOD_D, WOOD_M)
    for y in range(12, 30, 3):
        for x in range(2, 30):
            if get(img, x, y)[3] and get(img, x, y) != OUT:
                put(img, x, y, WOOD_D)
    return img


def wall_ruin():
    img = iso_block(RUIN_L, RUIN_D, RUIN_D, STONE_D)
    put(img, 12, 8, CYAN_D)
    put(img, 18, 22, (0x3A, 0x38, 0x36, 255))
    return img


def wall_palisade():
    parts = []
    for i, x in enumerate((5, 10, 15, 20, 25)):
        top = 4 + (i % 2)
        parts += split(rect(x, top, 4, 26), WOOD_D, WOOD_L)
        parts.append(({(x + 1, top), (x + 2, top + 1)}, WOOD_L))
    parts += split(rect(5, 16, 24, 3), WOOD_D, WOOD_M)
    parts += split(rect(5, 24, 24, 2), WOOD_D, WOOD_M)
    return paint(parts)


def pillar(wood: bool):
    dark = WOOD_D if wood else STONE_D
    light = WOOD_L if wood else STONE_L
    parts = split(rect(12, 8, 8, 22), dark, light)
    parts += split(rect(10, 4, 12, 5), dark, light)
    parts += split(rect(10, 28, 12, 3), dark, light)
    if not wood:
        parts.append(({(15, 14), (16, 14), (15, 15)}, CYAN_D))
    return paint(parts)


def ruin_pillar():
    parts = split(rect(12, 10, 8, 20), RUIN_D, RUIN_L)
    parts += split(rect(10, 6, 12, 5), RUIN_D, STONE_L)
    parts.append(({(14, 16), (15, 17), (16, 16)}, CYAN))
    parts.append((rect(13, 28, 6, 2), RUIN_D))
    return paint(parts)


def boiler():
    body = rect(9, 11, 14, 17)
    band = rect(8, 17, 16, 3)
    glass = rect(14, 13, 4, 4)
    pipe = rect(20, 6, 3, 8)
    cap = rect(12, 7, 8, 5)
    parts = split(body, COPPER_D, COPPER_L)
    parts += split(band, BRASS_D, BRASS)
    parts.append((glass, CYAN))
    parts += split(pipe, BRASS_D, BRASS_L)
    parts += split(cap, GUN_D, GUN_L)
    parts.append(({(15, 8), (16, 8)}, AMBER))
    return paint(parts)


def lamp():
    post = rect(14, 14, 4, 17)
    head = rect(10, 5, 12, 9)
    glow = rect(12, 7, 8, 5)
    cap = rect(12, 3, 8, 3)
    parts = split(post, BRASS_D, BRASS)
    parts += split(head, BRASS_D, BRASS_L)
    parts.append((glow, CYAN))
    parts += split(cap, BRASS_D, BRASS)
    parts.append(({(15, 8), (16, 8), (15, 9)}, WHITE))
    return paint(parts)


def crate():
    parts = split(rect(8, 14, 16, 15), WOOD_D, WOOD_L)
    parts.append((rect(8, 20, 16, 2), WOOD_D))
    parts.append((rect(15, 14, 2, 15), WOOD_M))
    parts.append(({(10, 16), (21, 16), (10, 26), (21, 26)}, BRASS))
    return paint(parts)


def monolith():
    parts = split(rect(11, 4, 10, 26), RUIN_D, STONE_L)
    parts += split(rect(9, 26, 14, 4), STONE_D, STONE_M)
    parts.append((rect(14, 10, 4, 10), CYAN_D))
    parts.append(({(15, 12), (16, 12), (15, 13), (16, 14)}, CYAN))
    return paint(parts)


def fissure():
    img = wall_ruin()
    for y in range(10, 28):
        put(img, 15, y, (0x12, 0x10, 0x14, 255))
        put(img, 16, y, (0x12, 0x10, 0x14, 255))
        if y % 3 == 0:
            put(img, 14, y, CYAN_D)
    return img


def tree():
    parts = split(rect(14, 20, 4, 11), WOOD_D, WOOD_L)
    canopy = set()
    for y in range(3, 22):
        # Round canopy: wide in the middle, taper at crown and skirt.
        t = (y - 3) / 18.0
        half = int(round(3 + 7 * (1 - (2 * t - 1) ** 2)))
        for x in range(16 - half, 16 + half):
            canopy.add((x, y))
    parts += split(canopy, GREEN_D, GRASS_L)
    parts.append(({(12, 8), (13, 8), (14, 9), (11, 10)}, GRASS_L))
    return paint(parts)


def stamp(rows: list[str], palette: dict, ox=0, oy=0, w=32, h=32):
    img = blank(w, h)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == "." or ch == " ":
                continue
            put(img, ox + x, oy + y, palette.get(ch, OUT))
    return img


def outline_sprite(img):
    h = len(img)
    w = len(img[0])
    solid = {(x, y) for y in range(h) for x in range(w) if img[y][x][3] and img[y][x] != OUT}
    out = [row[:] for row in img]
    for x, y in solid:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if (nx, ny) not in solid and get(out, nx, ny)[3] == 0:
                put(out, nx, ny, OUT)
    return out


# Compact 32x32 figures. Feet sit on row 30. '.' is empty.
PAL_PC = {
    "o": OUT, "h": HOOD_D, "H": HOOD_L, "s": SKIN, "S": SKIN_D,
    "b": HOOD_D, "B": HOOD_L, "r": BRASS, "R": BRASS_L, "l": LEG_D,
    "L": LEG_L, "w": STEEL, "W": STEEL_D, "c": CYAN, "g": GUN_L,
}
PAL_GUARD = {
    "o": OUT, "h": GUN_D, "H": GUN_L, "s": SKIN, "S": SKIN_D,
    "b": GUN_D, "B": GUN_L, "r": BRASS, "R": BRASS_L, "l": LEG_D,
    "L": LEG_L, "w": STEEL, "W": STEEL_D, "c": CYAN, "g": STEEL,
}
PAL_RED = {**PAL_GUARD, "h": RED_D, "H": RED_L, "b": RED_D, "B": RED_L}
PAL_GOLD = {**PAL_GUARD, "h": GOLD_D, "H": GOLD_L, "b": GOLD_D, "B": GOLD_L}
PAL_GREEN = {**PAL_GUARD, "h": GREEN_D, "H": GREEN_L, "b": GREEN_D, "B": GREEN_L}
PAL_MAGE = {
    "o": OUT, "h": PURPLE_D, "H": PURPLE_L, "s": SKIN, "S": SKIN_D,
    "b": PURPLE_D, "B": PURPLE_L, "r": BRASS, "R": CYAN, "l": LEG_D,
    "L": LEG_L, "w": WOOD_L, "W": WOOD_D, "c": CYAN, "g": BRASS,
}
PAL_NPC_CREAM = {**PAL_PC, "h": CREAM_D, "H": CREAM, "b": CREAM_D, "B": CREAM, "r": BRASS}
PAL_NPC_WOOD = {**PAL_PC, "h": WOOD_D, "H": WOOD_L, "b": WOOD_D, "B": WOOD_L}
PAL_NPC_TEAL = {**PAL_PC, "h": CYAN_D, "H": CYAN, "b": (0x2A, 0x4A, 0x58, 255), "B": (0x4A, 0x7A, 0x88, 255)}
PAL_NPC_GOLD = {**PAL_PC, "h": GOLD_D, "H": GOLD_L, "b": GOLD_D, "B": GOLD_L}


def figure_front(step: bool, back: bool, staff: bool = False, shield: bool = False):
    """Lean 24px figure, feet on row 30, light from the top-left."""
    hood = rect(12, 6, 9, 8)
    peak = rect(14, 5, 5, 2)
    face = rect(15, 11, 5, 4)
    torso = rect(12, 15, 9, 8)
    cloak = rect(11, 16, 11, 7)
    pauldron = rect(11, 15, 4, 3)
    arm_l = rect(10, 16, 2, 6)
    arm_r = rect(21, 16, 2, 6)
    leg_l = rect(13, 23, 3, 6 if step else 7)
    leg_r = rect(18, 24 if step else 23, 3, 6 if step else 7)
    boot_l = rect(13, 29, 3, 2)
    boot_r = rect(18, 29, 3, 2)
    parts = []
    parts += split(cloak, HOOD_D, HOOD_L)
    parts += split(torso, HOOD_D, HOOD_L)
    parts += split(hood, HOOD_D, HOOD_L)
    parts += split(peak, HOOD_D, HOOD_L)
    parts += split(pauldron, BRASS_D, BRASS_L)
    parts += split(arm_l, HOOD_D, HOOD_L)
    parts += split(arm_r, HOOD_D, HOOD_L)
    if not back:
        parts.append((face, SKIN))
        parts.append(({(17, 12)}, OUT))
        parts.append(({(16, 13), (18, 13)}, SKIN_D))
    else:
        parts += split(rect(13, 11, 7, 4), HOOD_D, HOOD_L)
    parts += split(leg_l, LEG_D, LEG_L)
    parts += split(leg_r, LEG_D, LEG_L)
    parts += split(boot_l, LEG_D, LEG_L)
    parts += split(boot_r, LEG_D, LEG_L)
    img = paint(parts)
    if not back and not staff:
        for y in range(16, 28):
            put(img, 23, y, STEEL if y < 26 else BRASS)
            put(img, 24, y, STEEL_D if y < 26 else BRASS_D)
        put(img, 23, 15, BRASS_L)
    if staff:
        for y in range(8, 30):
            put(img, 23, y, WOOD_L)
            put(img, 24, y, WOOD_D)
        put(img, 23, 7, CYAN)
        put(img, 24, 7, CYAN)
        put(img, 22, 7, CYAN_D)
        put(img, 25, 7, CYAN_D)
        put(img, 23, 6, WHITE)
    if shield:
        for y in range(16, 25):
            put(img, 7, y, OUT)
            put(img, 8, y, BRASS_L if y < 20 else BRASS)
            put(img, 9, y, BRASS)
            put(img, 10, y, BRASS_D)
            put(img, 11, y, OUT)
        put(img, 8, 16, OUT)
        put(img, 9, 16, OUT)
        put(img, 10, 16, OUT)
        put(img, 9, 20, CYAN_D)
    return img


def recolor(img, palette_from, palette_to):
    mapping = {}
    for key, color in palette_from.items():
        mapping[color] = palette_to.get(key, color)
    out = blank(len(img[0]), len(img))
    for y, row in enumerate(img):
        for x, color in enumerate(row):
            out[y][x] = mapping.get(color, color)
    return out


def beast(wide=False, alpha=False):
    w, h = (48, 48) if alpha else (32, 32)
    ox = 6 if alpha else 0
    oy = 10 if alpha else 0
    body = rect(8 + ox, 16 + oy, 16 if not alpha else 22, 8 if not alpha else 10)
    chest = rect(18 + ox, 14 + oy, 8 if not alpha else 10, 7 if not alpha else 9)
    head = rect(22 + ox, 12 + oy, 7 if not alpha else 9, 6 if not alpha else 8)
    snout = rect(28 + ox, 15 + oy, 3 if not alpha else 4, 3)
    ear = rect(23 + ox, 9 + oy, 3, 4)
    legs = (
        rect(10 + ox, 23 + oy, 3, 7)
        | rect(15 + ox, 24 + oy, 3, 6)
        | rect(20 + ox, 23 + oy, 3, 7)
        | rect(25 + ox, 24 + oy, 3, 6)
    )
    tail = rect(4 + ox, 16 + oy, 5, 3)
    dark = MOSS_D if not alpha else (0x1E, 0x3A, 0x28, 255)
    light = GREEN_L if not alpha else (0x3E, 0x8E, 0x51, 255)
    parts = []
    parts += split(tail, dark, light)
    parts += split(body, dark, light)
    parts += split(chest, dark, light)
    parts += split(head, dark, light)
    parts += split(snout, dark, light)
    parts += split(ear, dark, light)
    parts += split(legs, LEG_D, LEG_L)
    img = paint(parts, w, h)
    put(img, 26 + ox, 14 + oy, CYAN)
    put(img, 16 + ox, 18 + oy, BRASS)
    if alpha:
        put(img, 18 + ox, 19 + oy, CYAN)
        put(img, 19 + ox, 19 + oy, CYAN)
        put(img, 18 + ox, 20 + oy, CYAN_D)
    return img


def construct():
    parts = split(rect(10, 12, 12, 16), STONE_D, STONE_L)
    parts += split(rect(12, 6, 8, 7), STONE_D, RUIN_L)
    parts += split(rect(8, 16, 3, 8), STONE_D, STONE_M)
    parts += split(rect(21, 16, 3, 8), STONE_D, STONE_M)
    parts.append((rect(14, 16, 4, 4), CYAN))
    parts.append(({(15, 8), (16, 8)}, CYAN_D))
    return paint(parts)


def dummy():
    parts = split(rect(14, 10, 4, 18), WOOD_D, WOOD_L)
    parts += split(rect(10, 12, 12, 4), WOOD_D, WOOD_L)
    parts += split(rect(12, 6, 8, 6), WOOD_D, WOOD_M)
    parts.append((rect(11, 27, 10, 3), WOOD_D))
    parts.append(({(15, 8), (16, 8)}, OUT))
    return paint(parts)


def mantis():
    parts = split(rect(12, 16, 10, 10), GREEN_D, GREEN_L)
    parts += split(rect(18, 10, 8, 7), GREEN_D, MOSS_L)
    parts += split(rect(8, 14, 6, 3), GREEN_D, GREEN_L)
    parts += split(rect(20, 14, 8, 2), STEEL_D, STEEL)
    parts += split(rect(13, 25, 2, 5), LEG_D, LEG_L)
    parts += split(rect(19, 25, 2, 5), LEG_D, LEG_L)
    img = paint(parts)
    put(img, 23, 12, CYAN)
    return img


def stag():
    parts = split(rect(10, 16, 14, 9), WOOD_D, (0x8A, 0x6A, 0x3A, 255))
    parts += split(rect(20, 12, 7, 6), WOOD_D, WOOD_L)
    parts += split(rect(12, 24, 2, 6), LEG_D, LEG_L)
    parts += split(rect(20, 24, 2, 6), LEG_D, LEG_L)
    parts.append(({(22, 8), (23, 7), (24, 8), (25, 6), (21, 9)}, CREAM_D))
    img = paint(parts)
    put(img, 24, 14, CYAN)
    return img


def plant_sprite(kind: str, fill, fill_d):
    img = blank(32, 32)
    parts = []
    if kind == "moss":
        parts += split(rect(10, 22, 12, 6), fill_d, fill)
        parts.append(({(12, 21), (16, 20), (20, 21)}, fill))
    elif kind == "sage":
        parts += split(rect(15, 16, 2, 12), GREEN_D, GREEN_L)
        parts += split(rect(10, 14, 12, 6), fill_d, fill)
        parts.append((rect(13, 12, 6, 3), fill))
    elif kind == "root":
        parts += split(rect(14, 18, 4, 10), WOOD_D, fill)
        parts += split(rect(11, 14, 10, 6), fill_d, fill)
    elif kind == "reed":
        parts += split(rect(12, 10, 2, 18), fill_d, fill)
        parts += split(rect(16, 8, 2, 20), fill_d, fill)
        parts += split(rect(20, 12, 2, 16), fill_d, fill)
    elif kind == "lily":
        parts += split(rect(10, 20, 12, 6), WATER_D, WATER_L)
        parts += split(rect(13, 16, 6, 5), fill_d, fill)
        parts.append(({(15, 17), (16, 17)}, WHITE))
    elif kind == "fern":
        parts += split(rect(15, 16, 2, 12), fill_d, fill)
        parts += split(rect(9, 14, 14, 4), fill_d, fill)
        parts += split(rect(11, 11, 10, 3), fill_d, fill)
    elif kind == "fungus":
        parts += split(rect(14, 18, 4, 10), CREAM_D, CREAM)
        parts += split(rect(10, 12, 12, 7), fill_d, fill)
        parts.append(({(14, 14), (17, 15)}, AMBER))
    elif kind == "vine":
        parts += split(rect(15, 10, 2, 18), fill_d, fill)
        parts += split(rect(11, 12, 10, 3), fill_d, fill)
        parts.append(({(12, 16), (19, 18), (13, 21)}, PURPLE_L))
        parts.append(({(16, 14)}, CYAN))
    elif kind == "leaf":
        parts += split(rect(15, 16, 2, 12), GREEN_D, GREEN_L)
        parts += split(rect(10, 12, 12, 8), fill_d, fill)
    elif kind == "orchid":
        parts += split(rect(15, 16, 2, 12), GREEN_D, GREEN_L)
        parts += split(rect(11, 10, 10, 8), fill_d, fill)
        parts.append(({(15, 13), (16, 13)}, GOLD_L))
    elif kind == "bloom":
        parts += split(rect(15, 18, 2, 10), GREEN_D, GREEN_L)
        parts += split(rect(11, 10, 10, 9), fill_d, fill)
        parts.append(({(15, 13), (16, 14)}, WHITE))
    elif kind == "shroom":
        parts += split(rect(14, 18, 4, 10), CREAM_D, fill)
        parts += split(rect(10, 12, 12, 7), fill_d, fill)
    else:
        parts += split(rect(14, 16, 4, 12), fill_d, fill)
    return paint(parts)


def sheet_from(frames):
    img = blank(128, 64)
    for i, frame in enumerate(frames):
        blit(img, frame, (i % 4) * 32, (i // 4) * 32)
    return img


def pc_sheet():
    se = figure_front(False, False)
    sw = mirror(se)
    nw = figure_front(False, True)
    ne = mirror(nw)
    se_w = figure_front(True, False)
    sw_w = mirror(se_w)
    nw_w = figure_front(True, True)
    ne_w = mirror(nw_w)
    return sheet_from([se, sw, nw, ne, se_w, sw_w, nw_w, ne_w])


def tinted_figure(pal, staff=False, shield=False):
    base = figure_front(False, False, staff=staff, shield=shield)
    return recolor(base, PAL_PC, pal)


def node_icon(kind: str):
    if kind == "academy":
        return wall_stone()
    if kind == "hamlet":
        return boiler()
    if kind == "ford":
        img = blank(32, 32)
        blit(img, water(), 0, 12)
        blit(img, pillar(True), 0, 0)
        return img
    if kind == "ruins":
        return ruin_pillar()
    return monolith()


def png(path: Path, img) -> None:
    h = len(img)
    w = len(img[0])
    raw = b"".join(b"\x00" + b"".join(bytes(px) for px in row) for row in img)

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def scale(img, n: int):
    h = len(img)
    w = len(img[0])
    out = blank(w * n, h * n)
    for y in range(h):
        for x in range(w):
            for dy in range(n):
                for dx in range(n):
                    out[y * n + dy][x * n + dx] = img[y][x]
    return out


def contact(images, cols=8, cell=32, pad=2):
    rows = (len(images) + cols - 1) // cols
    sheet = blank(cols * (cell + pad) + pad, rows * (cell + pad) + pad)
    for i, img in enumerate(images):
        blit(sheet, img, pad + (i % cols) * (cell + pad), pad + (i // cols) * (cell + pad) + max(0, cell - len(img)))
    return sheet


def main() -> None:
    tiles = ART / "tilesets"
    chars = ART / "characters"
    props = ART / "props"
    mobs = ART / "mobs"
    over = ART / "overworld"
    png(tiles / "tile_stone.png", flagstone())
    png(tiles / "tile_dirt.png", dirt())
    png(tiles / "tile_grass.png", grass())
    png(tiles / "tile_forest.png", forest())
    png(tiles / "tile_yard.png", yard())
    png(tiles / "tile_cobble.png", cobble())
    png(tiles / "tile_ruin.png", ruin())
    png(tiles / "tile_water.png", water())
    png(tiles / "tile_ford.png", ford())
    png(tiles / "tile_vent.png", vent())
    png(tiles / "tile_dais.png", dais())
    png(tiles / "tile_raised.png", raised())
    png(tiles / "tile_wall.png", wall_stone())
    png(tiles / "tile_wall_timber.png", wall_timber())
    png(tiles / "tile_wall_ruin.png", wall_ruin())
    png(tiles / "tile_wall_palisade.png", wall_palisade())
    png(tiles / "prop_timber.png", pillar(True))
    png(tiles / "prop_pillar.png", ruin_pillar())
    png(tiles / "prop_boiler.png", boiler())
    png(tiles / "prop_lamp.png", lamp())
    png(tiles / "prop_crate.png", crate())
    png(tiles / "prop_monolith.png", monolith())
    png(tiles / "prop_fissure.png", fissure())
    png(tiles / "prop_tree.png", tree())
    png(tiles / "tile_select.png", select())
    png(tiles / "shadow.png", shadow())
    png(chars / "pc_hood.png", pc_sheet())
    png(ART / "portraits" / "pc_hood.png", figure_front(False, False))
    png(chars / "npc_greeter.png", tinted_figure(PAL_NPC_CREAM))
    png(chars / "npc_dorm.png", tinted_figure(PAL_NPC_WOOD))
    png(chars / "npc_yard.png", tinted_figure(PAL_PC, shield=True))
    png(chars / "npc_vendor.png", tinted_figure(PAL_NPC_GOLD))
    png(chars / "npc_innkeeper.png", tinted_figure(PAL_NPC_WOOD))
    png(chars / "npc_shrine.png", tinted_figure(PAL_NPC_CREAM, staff=True))
    png(mobs / "bandit_strength.png", tinted_figure(PAL_RED))
    png(mobs / "bandit_defence.png", tinted_figure(PAL_GOLD, shield=True))
    png(mobs / "bandit_speed.png", tinted_figure(PAL_GREEN))
    png(mobs / "mage.png", tinted_figure(PAL_MAGE, staff=True))
    png(mobs / "guard.png", tinted_figure(PAL_GUARD, shield=True))
    png(mobs / "construct.png", construct())
    png(mobs / "dummy.png", dummy())
    png(mobs / "beast.png", beast())
    png(mobs / "alpha.png", beast(alpha=True))
    png(mobs / "mantis.png", mantis())
    png(mobs / "stag.png", stag())
    plants = {
        "plant_dewcap_moss.png": ("moss", (0x6E, 0x8F, 0x62, 255), (0x3E, 0x5A, 0x38, 255)),
        "plant_scholars_sage.png": ("sage", (0x8A, 0x9A, 0x55, 255), (0x4A, 0x5A, 0x2A, 255)),
        "plant_hearthroot.png": ("root", (0x7A, 0x9A, 0x4A, 255), (0x4A, 0x5A, 0x28, 255)),
        "plant_ferrymans_reed.png": ("reed", (0x6A, 0x8F, 0x72, 255), (0x3A, 0x5A, 0x42, 255)),
        "plant_riverglass_lily.png": ("lily", (0x7E, 0xB6, 0xC9, 255), (0x3A, 0x6A, 0x7A, 255)),
        "plant_bitter_ash_fern.png": ("fern", (0x5C, 0x6B, 0x3A, 255), (0x34, 0x3E, 0x22, 255)),
        "plant_lantern_fungus.png": ("fungus", (0xD4, 0xA0, 0x4A, 255), (0x8A, 0x5A, 0x28, 255)),
        "plant_runevine.png": ("vine", (0x7A, 0x6B, 0xB5, 255), (0x3A, 0x32, 0x68, 255)),
        "plant_verdant_breathleaf.png": ("leaf", (0x3E, 0x8E, 0x41, 255), (0x24, 0x5A, 0x28, 255)),
        "plant_mantis_thorn_orchid.png": ("orchid", (0xC4, 0x5B, 0x7A, 255), (0x6A, 0x2A, 0x3A, 255)),
        "plant_heartbloom.png": ("bloom", (0xD4, 0x6A, 0x6A, 255), (0x7A, 0x2A, 0x2A, 255)),
        "plant_clotshade_mushroom.png": ("shroom", (0x5C, 0x4A, 0x6A, 255), (0x32, 0x28, 0x3A, 255)),
    }
    for name, (kind, fill, dark) in plants.items():
        png(props / name, plant_sprite(kind, fill, dark))
    png(over / "node_academy.png", node_icon("academy"))
    png(over / "node_hamlet.png", node_icon("hamlet"))
    png(over / "node_ford.png", node_icon("ford"))
    png(over / "node_ruins.png", node_icon("ruins"))
    png(over / "node_verdant.png", node_icon("verdant"))
    preview = Path("/tmp/m8_art_preview")
    png(preview / "pc_x4.png", scale(pc_sheet(), 4))
    png(preview / "tiles_x4.png", scale(contact([
        flagstone(), dirt(), grass(), forest(), yard(), cobble(), ruin(), water(), ford(), vent(), dais(),
    ], cols=6, cell=32), 4))
    png(preview / "props_x4.png", scale(contact([
        wall_stone(), wall_timber(), wall_ruin(), wall_palisade(), pillar(True), ruin_pillar(),
        boiler(), lamp(), crate(), monolith(), tree(), dummy(),
    ], cols=6, cell=32), 4))
    png(preview / "cast_x4.png", scale(contact([
        figure_front(False, False), tinted_figure(PAL_NPC_CREAM), tinted_figure(PAL_RED),
        tinted_figure(PAL_GOLD, shield=True), tinted_figure(PAL_MAGE, staff=True),
        tinted_figure(PAL_GUARD, shield=True), construct(), beast(), mantis(), stag(),
    ], cols=5, cell=32), 4))
    print("world art written")


if __name__ == "__main__":
    main()
