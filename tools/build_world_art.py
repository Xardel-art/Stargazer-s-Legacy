#!/usr/bin/env python3
"""Village-density 70/30 world art at the locked 32px canvas.

Ground stays outline-free and reads as slabs, cobbles, dirt, and grass tufts.
Figures fill the 32x32 cell with a 1px #1D1715 outline, 2-tone shade, and highlights.
"""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"

OUT = (0x1D, 0x17, 0x15, 255)
CLEAR = (0, 0, 0, 0)

STONE_L = (0xB0, 0xAA, 0x9C, 255)
STONE_M = (0x8C, 0x88, 0x7E, 255)
STONE_D = (0x64, 0x62, 0x5C, 255)
GROUT = (0x5A, 0x58, 0x52, 255)
FLAG_L = (0xC0, 0xB8, 0xA8, 255)
FLAG_M = (0x9A, 0x94, 0x86, 255)
FLAG_D = (0x74, 0x70, 0x68, 255)
DIRT_L = (0xD2, 0xB4, 0x82, 255)
DIRT_M = (0xB8, 0x96, 0x64, 255)
DIRT_D = (0x96, 0x74, 0x48, 255)
DIRT_P = (0x7A, 0x5A, 0x36, 255)
GRASS_L = (0x7A, 0x96, 0x4C, 255)
GRASS_M = (0x5E, 0x7A, 0x3A, 255)
GRASS_D = (0x46, 0x62, 0x2A, 255)
GRASS_T = (0x34, 0x4C, 0x1E, 255)
MOSS_L = (0x62, 0x8A, 0x52, 255)
MOSS_D = (0x2E, 0x56, 0x32, 255)
WATER_L = (0x6A, 0x9A, 0xA8, 255)
WATER_M = (0x3E, 0x70, 0x80, 255)
WATER_D = (0x2A, 0x52, 0x62, 255)
FORD_L = (0x8E, 0x9C, 0x8A, 255)
FORD_D = (0x5A, 0x6A, 0x5E, 255)
RUIN_L = (0x96, 0x90, 0x84, 255)
RUIN_D = (0x52, 0x4E, 0x48, 255)
YARD_L = (0xC8, 0xAE, 0x82, 255)
YARD_D = (0x8A, 0x72, 0x4C, 255)
WOOD_D = (0x3E, 0x24, 0x16, 255)
WOOD_L = (0x8E, 0x5A, 0x32, 255)
WOOD_M = (0x64, 0x3C, 0x22, 255)
PLASTER = (0xC8, 0xB8, 0x96, 255)
PLASTER_D = (0x9A, 0x88, 0x68, 255)
SLATE_L = (0x62, 0x6C, 0x7C, 255)
SLATE_M = (0x46, 0x50, 0x5E, 255)
SLATE_D = (0x2C, 0x32, 0x3C, 255)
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
HAIR = (0x3A, 0x28, 0x1C, 255)
HAIR_L = (0x6A, 0x4A, 0x30, 255)
LEG_D = (0x24, 0x1E, 0x1A, 255)
LEG_L = (0x48, 0x3C, 0x32, 255)
STEEL = (0xD0, 0xD4, 0xDC, 255)
STEEL_D = (0x6A, 0x70, 0x7A, 255)
GUN_D = (0x3A, 0x3F, 0x47, 255)
GUN_L = (0x6A, 0x72, 0x7E, 255)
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
BELT = (0x3A, 0x28, 0x18, 255)
SMOKE = (0xC8, 0xC4, 0xBC, 255)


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


def diamond_mask(w: int, h: int) -> set:
    cx = (w - 1) / 2
    cy = (h - 1) / 2
    inside = set()
    for y in range(h):
        for x in range(w):
            if abs(x - cx) / (w / 2) + abs(y - cy) / (h / 2) <= 1.001:
                inside.add((x, y))
    return inside


def hash2(x: int, y: int, salt: int) -> int:
    return (x * 374761393 + y * 668265263 + salt * 1274126177) & 0xFFFFFFFF


def paint(parts: list, w=32, h=32):
    union: set = set()
    for mask, _color in parts:
        union |= mask
    img = blank(w, h)
    for x, y in union:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in union:
                put(img, x + dx, y + dy, OUT)
    for mask, color in parts:
        for x, y in mask:
            put(img, x, y, color)
    return img


def split(mask: set, dark, light):
    if not mask:
        return []
    xs = [p[0] for p in mask]
    ys = [p[1] for p in mask]
    cut = (min(xs) + max(xs) + min(ys) + max(ys)) / 2
    dark_set = {p for p in mask if p[0] + p[1] >= cut}
    return [(dark_set, dark), (mask - dark_set, light)]


def fill_diamond(img, color) -> set:
    inside = diamond_mask(32, 16)
    for x, y in inside:
        put(img, x, y, color)
    return inside


def stamp(img, rows, palette, ox=0, oy=0) -> None:
    for y, row in enumerate(rows):
        if len(row) != 32 and len(img[0]) == 32:
            raise ValueError("sprite row %d is %d wide" % (y, len(row)))
        for x, ch in enumerate(row):
            if ch != "." and ch in palette:
                put(img, ox + x, oy + y, palette[ch])


def outline_opaque(img) -> None:
    solid = {(x, y) for y, row in enumerate(img) for x, color in enumerate(row) if color[3] and color != OUT}
    for x, y in list(solid):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if get(img, nx, ny)[3] == 0:
                put(img, nx, ny, OUT)


def edge_pixels(inside: set) -> set:
    return {
        (x, y)
        for x, y in inside
        if any((x + dx, y + dy) not in inside for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    }


def flagstone(variant: int = 0, edge: bool = False):
    img = blank(32, 16)
    inside = fill_diamond(img, FLAG_M)
    rim = edge_pixels(inside)
    layouts = [
        [(4, 3, 10, 5), (15, 2, 11, 5), (6, 8, 9, 5), (16, 8, 10, 5)],
        [(5, 2, 8, 5), (14, 3, 12, 4), (4, 8, 11, 5), (16, 8, 11, 5)],
        [(6, 3, 12, 4), (19, 4, 8, 5), (5, 8, 8, 5), (14, 8, 12, 5)],
    ]
    tones = [FLAG_L, FLAG_M, FLAG_D, STONE_L]
    for i, (x, y, w, h) in enumerate(layouts[variant % 3]):
        tone = tones[(i + variant) % len(tones)]
        shade = FLAG_D if tone != FLAG_D else STONE_D
        hi = FLAG_L if tone != FLAG_L else WHITE
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if (xx, yy) not in inside or (xx, yy) in rim:
                    continue
                if xx == x or yy == y + h - 1 or xx == x + w - 1:
                    put(img, xx, yy, GROUT)
                elif yy == y or xx == x + 1:
                    put(img, xx, yy, hi)
                elif yy >= y + h - 2:
                    put(img, xx, yy, shade)
                else:
                    put(img, xx, yy, tone)
    cracks = [(12, 6), (13, 7), (18, 9), (10, 10)]
    for x, y in cracks:
        px = x + variant
        if (px, y) in inside and (px, y) not in rim:
            put(img, px, y, STONE_D)
    if edge:
        for x, y in ((7, 5), (11, 9), (16, 4), (20, 8), (14, 11)):
            if (x, y) in inside:
                put(img, x, y, GRASS_D)
                if (x, y - 1) in inside:
                    put(img, x, y - 1, GRASS_L)
                if (x + 1, y) in inside:
                    put(img, x + 1, y, GRASS_M)
    return img


def cobble(variant: int = 0, edge: bool = False):
    img = blank(32, 16)
    inside = fill_diamond(img, GROUT)
    rim = edge_pixels(inside)
    tones = [STONE_L, STONE_M, FLAG_M, FLAG_L]
    for row in range(5):
        for col in range(6):
            x = 3 + col * 5 + ((row + variant) % 2) * 2
            y = 1 + row * 3
            tone = tones[(col + row + variant) % len(tones)]
            for yy in range(y, y + 2):
                for xx in range(x, x + 4):
                    if (xx, yy) in inside and (xx, yy) not in rim:
                        put(img, xx, yy, tone if yy == y else STONE_D if tone != STONE_D else FLAG_D)
            if (x + 1, y) in inside and (x + 1, y) not in rim:
                put(img, x + 1, y, FLAG_L)
    if edge:
        for x, y in ((8, 6), (14, 9), (19, 5), (12, 11)):
            if (x, y) in inside:
                put(img, x, y, GRASS_D)
                if (x, y - 1) in inside:
                    put(img, x, y - 1, GRASS_L)
    return img


def dirt(variant: int = 0):
    img = blank(32, 16)
    inside = fill_diamond(img, DIRT_M)
    rim = edge_pixels(inside)
    patches = [
        (8, 5, DIRT_L), (9, 5, DIRT_L), (10, 6, DIRT_L),
        (17, 8, DIRT_D), (18, 8, DIRT_D), (18, 9, DIRT_D),
        (13, 10, DIRT_P), (21, 6, DIRT_D), (11, 8, DIRT_L),
    ]
    for x, y, color in patches:
        px = x + (variant % 3) - 1
        if (px, y) in inside and (px, y) not in rim:
            put(img, px, y, color)
    pebbles = [(9, 7), (16, 5), (20, 9), (14, 11), (18, 4)]
    for i, (x, y) in enumerate(pebbles):
        px = x + ((variant + i) % 3) - 1
        if (px, y) in inside and (px, y) not in rim:
            put(img, px, y, DIRT_P)
            if (px + 1, y) in inside and (px + 1, y) not in rim:
                put(img, px + 1, y, STONE_M)
    for x in range(11, 21):
        if (x, 8) in inside and (x, 8) not in rim and (x + variant) % 3 != 0:
            put(img, x, 8, DIRT_D)
    return img


def grass(variant: int = 0):
    img = blank(32, 16)
    inside = fill_diamond(img, GRASS_M)
    rim = edge_pixels(inside)
    patches = [(9, 6, GRASS_D), (10, 6, GRASS_D), (18, 8, GRASS_L), (19, 8, GRASS_L), (14, 10, GRASS_D)]
    for x, y, color in patches:
        px = x + (variant % 2)
        if (px, y) in inside and (px, y) not in rim:
            put(img, px, y, color)
    tufts = [(8, 7), (12, 5), (16, 8), (20, 6), (11, 10), (18, 10), (14, 4)]
    for i, (x, y) in enumerate(tufts):
        tx = x + ((variant + i) % 3) - 1
        if (tx, y) not in inside or (tx, y) in rim:
            continue
        put(img, tx, y, GRASS_T)
        if (tx, y - 1) in inside:
            put(img, tx, y - 1, GRASS_L)
        if (tx - 1, y - 1) in inside:
            put(img, tx - 1, y - 1, GRASS_D)
        if (tx + 1, y) in inside:
            put(img, tx + 1, y, GRASS_D)
        if variant == 1 and (tx + 1, y - 2) in inside:
            put(img, tx + 1, y - 2, GRASS_L)
    if variant == 2:
        for x, y in ((15, 7), (16, 7)):
            if (x, y) in inside:
                put(img, x, y, DIRT_M)
    return img


def forest(variant: int = 0):
    img = grass(variant + 1)
    inside = diamond_mask(32, 16)
    rim = edge_pixels(inside)
    for x, y in ((10, 7), (16, 5), (19, 9), (13, 10)):
        px = x + variant % 2
        if (px, y) in inside and (px, y) not in rim:
            put(img, px, y, MOSS_L)
            if (px, y + 1) in inside:
                put(img, px, y + 1, MOSS_D)
            if (px + 1, y) in inside:
                put(img, px + 1, y, GRASS_T)
    return img


def yard(variant: int = 0, edge: bool = False):
    img = dirt(variant)
    inside = diamond_mask(32, 16)
    rim = edge_pixels(inside)
    for x, y in ((8, 6), (15, 8), (20, 5), (12, 10)):
        px = x + variant % 2
        if (px, y) in inside and (px, y) not in rim:
            put(img, px, y, YARD_L)
            if (px + 1, y) in inside:
                put(img, px + 1, y, YARD_D)
    if edge:
        for x, y in ((9, 5), (16, 9), (21, 7)):
            if (x, y) in inside:
                put(img, x, y, GRASS_D)
                if (x, y - 1) in inside:
                    put(img, x, y - 1, GRASS_L)
    return img


def ruin(variant: int = 0):
    img = flagstone(variant)
    inside = diamond_mask(32, 16)
    rim = edge_pixels(inside)
    for x, y in ((10, 8), (11, 8), (12, 9), (18, 5), (19, 6), (16, 11)):
        if (x, y) in inside and (x, y) not in rim:
            put(img, x, y, RUIN_D)
    if variant % 2 == 0 and (15, 7) in inside:
        put(img, 15, 7, CYAN_D)
        put(img, 16, 7, CYAN)
    if variant == 1:
        put(img, 13, 6, MOSS_D)
        put(img, 14, 6, MOSS_L)
    return img


def water(variant: int = 0):
    img = blank(32, 16)
    inside = fill_diamond(img, WATER_M)
    rim = edge_pixels(inside)
    for y in range(3, 13):
        for x in range(6, 26):
            if (x, y) not in inside or (x, y) in rim:
                continue
            wave = (x + y * 2 + variant * 3) % 7
            if wave == 0:
                put(img, x, y, WATER_L)
            elif wave == 4:
                put(img, x, y, WATER_D)
    for x, y in ((10, 5), (16, 7), (21, 6), (13, 10)):
        px = x + variant % 2
        if (px, y) in inside and (px, y) not in rim:
            put(img, px, y, WHITE)
            if (px + 1, y) in inside:
                put(img, px + 1, y, WATER_L)
    return img


def ford(variant: int = 0):
    img = dirt(variant)
    inside = diamond_mask(32, 16)
    rim = edge_pixels(inside)
    for x, y in ((10, 7), (15, 8), (20, 6), (13, 10)):
        if (x, y) in inside and (x, y) not in rim:
            put(img, x, y, WATER_M)
            if (x + 1, y) in inside:
                put(img, x + 1, y, FORD_L)
            if (x, y + 1) in inside:
                put(img, x, y + 1, WATER_D)
    for x, y in ((9, 5), (18, 9), (14, 4)):
        if (x, y) in inside and (x, y) not in rim:
            put(img, x, y, FORD_D)
            if (x + 1, y) in inside:
                put(img, x + 1, y, STONE_M)
    return img


def dais():
    img = flagstone(1)
    for x, y in ((8, 4), (23, 4), (15, 2), (15, 12), (16, 8), (12, 8), (19, 8)):
        put(img, x, y, BRASS_L)
        put(img, x, y + 1, BRASS)
    put(img, 16, 7, CYAN)
    return img


def vent():
    img = cobble(0)
    for x in range(10, 22):
        put(img, x, 6, GUN_D)
        put(img, x, 9, GUN_D)
        put(img, x, 7, BRASS if x % 2 == 0 else BRASS_D)
        put(img, x, 8, GUN_L if x % 2 else STONE_D)
    put(img, 15, 8, CYAN)
    put(img, 16, 8, CYAN)
    put(img, 11, 7, BRASS_L)
    return img


def raised():
    img = blank(32, 24)
    blit(img, flagstone(0), 0, 0)
    for y in range(16, 23):
        inset = (y - 16) * 2
        for x in range(inset, 32 - inset):
            edge = x in (inset, 31 - inset) or y == 22
            put(img, x, y, OUT if edge else (STONE_D if x > 16 else STONE_L))
            if not edge and y % 2 == 0:
                put(img, x, y, GROUT)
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


def iso_wall(kind: str):
    """32x48 wall with a capped top, stone courses or timber planks, and a rim."""
    img = blank(32, 48)
    top = diamond_mask(32, 16)
    for x, y in top:
        if kind == "timber":
            put(img, x, y + 1, WOOD_L if (x // 3 + y) % 2 == 0 else WOOD_M)
        elif kind == "ruin":
            put(img, x, y + 1, RUIN_L if (x + y * 2) % 5 else RUIN_D)
        else:
            put(img, x, y + 1, STONE_L if (x // 4 + y) % 2 == 0 else STONE_M)
            if (x + y) % 7 == 0:
                put(img, x, y + 1, FLAG_L)
    height = 28
    for drop in range(1, height + 1):
        for x in range(0, 16):
            y = 9 + (x // 2) + drop
            if y >= 47:
                continue
            if kind == "timber":
                color = WOOD_D if x % 4 == 0 else WOOD_M
                if drop % 8 == 0:
                    color = WOOD_D
                if x % 4 == 2:
                    color = WOOD_L if drop % 8 else WOOD_M
            elif kind == "ruin":
                color = RUIN_D if ((x // 3) + (drop // 4)) % 2 == 0 else STONE_D
                if drop % 4 == 0:
                    color = RUIN_D
            else:
                block = ((x // 4) + (drop // 5)) % 2
                color = STONE_D if block == 0 else STONE_M
                if drop % 5 == 0 or x % 4 == 0:
                    color = GROUT
                elif drop % 5 == 1 and block == 1:
                    color = STONE_L
            put(img, x, y, color)
        for x in range(16, 32):
            y = 9 + ((31 - x) // 2) + drop
            if y >= 47:
                continue
            if kind == "timber":
                color = WOOD_L if x % 4 else WOOD_M
                if drop % 8 == 0:
                    color = WOOD_D
                if x % 4 == 2:
                    color = WOOD_L
            elif kind == "ruin":
                color = RUIN_L if ((x // 3) + (drop // 4)) % 2 == 0 else RUIN_D
                if drop % 4 == 0:
                    color = STONE_D
            else:
                block = ((x // 4) + (drop // 5)) % 2
                color = STONE_L if block == 0 else STONE_M
                if drop % 5 == 0 or x % 4 == 0:
                    color = GROUT
                elif drop % 5 == 1 and block == 0:
                    color = FLAG_L
            put(img, x, y, color)
    if kind == "ruin":
        put(img, 10, 7, CYAN_D)
        put(img, 11, 7, CYAN)
        put(img, 21, 22, RUIN_D)
        put(img, 8, 28, MOSS_D)
        put(img, 24, 26, MOSS_L)
        put(img, 6, 18, RUIN_D)
    if kind == "stone":
        put(img, 20, 16, BRASS_D)
        put(img, 21, 16, BRASS)
        put(img, 7, 24, STONE_L)
        put(img, 23, 28, STONE_D)
    if kind == "timber":
        put(img, 20, 18, BRASS_D)
        put(img, 8, 22, WOOD_L)
    for x, y in top:
        if any((x + dx, y + dy) not in top for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            put(img, x, y + 1, OUT)
    for drop in range(0, height + 1):
        put(img, 0, 9 + drop, OUT)
        put(img, 31, 9 + drop, OUT)
        put(img, 15, 17 + drop, OUT)
        put(img, 16, 17 + drop, OUT)
    for x in range(0, 17):
        put(img, x, min(47, 37 + (x // 2)), OUT)
    for x in range(16, 32):
        put(img, x, min(47, 37 + ((31 - x) // 2)), OUT)
    return img


def wall_palisade():
    img = blank(32, 48)
    parts = []
    for i, x in enumerate((3, 8, 13, 18, 23)):
        top = 4 + (i % 2)
        parts += split(rect(x, top, 4, 40), WOOD_D, WOOD_L)
        parts.append(({(x + 1, top), (x + 2, top + 1)}, WOOD_L))
        parts.append(({(x + 1, top + 8), (x + 2, top + 16), (x + 1, top + 24), (x + 2, top + 32)}, WOOD_D))
        parts.append(({(x + 1, top + 4)}, WOOD_M))
    parts += split(rect(3, 18, 26, 3), WOOD_D, WOOD_M)
    parts += split(rect(3, 32, 26, 3), WOOD_D, WOOD_M)
    parts.append(({(5, 19), (15, 19), (25, 19)}, BRASS_D))
    parts.append(({(6, 33), (16, 33)}, BRASS))
    return paint(parts, 32, 48)


def pillar(wood: bool):
    dark = WOOD_D if wood else STONE_D
    light = WOOD_L if wood else STONE_L
    mid = WOOD_M if wood else STONE_M
    parts = split(rect(12, 8, 8, 20), dark, light)
    parts += split(rect(10, 4, 12, 5), dark, light)
    parts += split(rect(10, 27, 12, 4), dark, mid)
    img = paint(parts)
    for y in range(10, 26, 2):
        put(img, 14, y, dark)
        put(img, 17, y, light)
        put(img, 15, y, mid)
    put(img, 11, 5, light)
    put(img, 20, 6, dark)
    if not wood:
        put(img, 15, 14, CYAN_D)
        put(img, 16, 14, CYAN)
        put(img, 16, 15, WHITE)
    else:
        put(img, 15, 12, WOOD_D)
        put(img, 16, 18, BRASS_D)
    return img


def ruin_pillar():
    parts = split(rect(12, 9, 8, 19), RUIN_D, RUIN_L)
    parts += split(rect(10, 5, 12, 5), RUIN_D, STONE_L)
    parts += split(rect(10, 27, 12, 4), STONE_D, STONE_M)
    img = paint(parts)
    for y in range(11, 26, 3):
        put(img, 14, y, RUIN_D)
        put(img, 17, y, RUIN_L)
    put(img, 15, 16, CYAN)
    put(img, 16, 17, CYAN_D)
    put(img, 13, 12, STONE_L)
    put(img, 18, 20, RUIN_D)
    put(img, 11, 8, MOSS_L)
    put(img, 19, 28, MOSS_D)
    return img


def boiler():
    body = set()
    for y in range(12, 28):
        for x in range(8, 24):
            if ((x - 15.5) / 8) ** 2 + ((y - 20) / 8) ** 2 <= 1.05:
                body.add((x, y))
    band = rect(8, 18, 16, 3)
    glass = rect(13, 14, 6, 5)
    pipe = rect(21, 5, 3, 10)
    cap = rect(11, 8, 10, 5)
    chimney = rect(14, 3, 4, 6)
    legs = rect(10, 27, 3, 4) | rect(19, 27, 3, 4)
    parts = split(body, COPPER_D, COPPER_L)
    parts += split(band, BRASS_D, BRASS)
    parts.append((glass, CYAN_D))
    parts += split(pipe, BRASS_D, BRASS_L)
    parts += split(cap, GUN_D, GUN_L)
    parts += split(chimney, GUN_D, GUN_L)
    parts += split(legs, GUN_D, GUN_L)
    img = paint(parts)
    put(img, 15, 15, WHITE)
    put(img, 16, 16, CYAN)
    put(img, 9, 19, BRASS_L)
    put(img, 22, 19, BRASS_D)
    put(img, 15, 4, AMBER)
    put(img, 16, 3, WHITE)
    put(img, 17, 2, SMOKE)
    for x, y in ((11, 16), (20, 16), (11, 23), (20, 23)):
        put(img, x, y, BRASS)
    put(img, 15, 21, COPPER_L)
    put(img, 16, 24, AMBER)
    return img


def lamp():
    post = rect(14, 16, 4, 14)
    arm = rect(10, 14, 12, 2)
    head = rect(9, 5, 14, 10)
    glow = rect(12, 7, 8, 6)
    cap = rect(11, 3, 10, 3)
    base = rect(12, 29, 8, 2)
    parts = split(post, BRASS_D, BRASS)
    parts += split(arm, BRASS_D, BRASS)
    parts += split(head, BRASS_D, BRASS_L)
    parts.append((glow, CYAN_D))
    parts += split(cap, BRASS_D, BRASS)
    parts += split(base, GUN_D, GUN_L)
    img = paint(parts)
    put(img, 15, 8, WHITE)
    put(img, 16, 9, CYAN)
    put(img, 14, 10, CYAN)
    put(img, 10, 6, BRASS_L)
    put(img, 21, 12, BRASS_D)
    for y in (7, 9, 11):
        put(img, 12, y, BRASS_D)
        put(img, 19, y, BRASS)
    put(img, 15, 20, BRASS_L)
    put(img, 16, 24, BRASS_D)
    return img


def crate():
    img = blank(32, 32)
    # Lid
    for y in range(11, 16):
        inset = 15 - y
        for x in range(7 + inset, 25 - inset):
            put(img, x, y, WOOD_L if x < 16 else WOOD_M)
    # Body
    for y in range(16, 28):
        for x in range(7, 25):
            color = WOOD_D if x < 16 else WOOD_L
            if x % 3 == 0:
                color = WOOD_M
            if y in (16, 21, 27):
                color = WOOD_D
            put(img, x, y, color)
    for x in range(7, 25):
        put(img, x, 18, BRASS_D if x < 16 else BRASS)
        put(img, x, 25, BRASS_D if x < 16 else BRASS)
    for y in range(16, 28):
        put(img, 15, y, WOOD_D)
        put(img, 16, y, WOOD_M)
    put(img, 10, 20, WOOD_L)
    put(img, 20, 23, WOOD_D)
    put(img, 12, 18, BRASS_L)
    put(img, 21, 25, BRASS)
    outline_opaque(img)
    return img


def monolith():
    img = blank(32, 40)
    parts = split(rect(10, 4, 12, 28), RUIN_D, STONE_L)
    parts += split(rect(8, 30, 16, 5), STONE_D, STONE_M)
    parts.append((rect(14, 10, 4, 14), CYAN_D))
    img = paint(parts, 32, 40)
    put(img, 15, 12, CYAN)
    put(img, 16, 13, CYAN)
    put(img, 15, 15, WHITE)
    put(img, 16, 18, CYAN)
    put(img, 12, 7, STONE_L)
    put(img, 19, 22, RUIN_D)
    put(img, 11, 18, GROUT)
    put(img, 13, 26, MOSS_D)
    put(img, 18, 28, MOSS_L)
    put(img, 20, 9, STONE_M)
    put(img, 14, 8, FLAG_L)
    return img


def fissure():
    img = iso_wall("ruin")
    for y in range(12, 42):
        put(img, 15, y, (0x12, 0x10, 0x14, 255))
        put(img, 16, y, (0x12, 0x10, 0x14, 255))
        if y % 3 == 0:
            put(img, 14, y, CYAN_D)
            put(img, 17, y, CYAN)
        if y % 5 == 0:
            put(img, 13, y, RUIN_D)
    return img


def tree():
    img = blank(32, 48)
    parts = split(rect(14, 30, 4, 16), WOOD_D, WOOD_L)
    canopy = set()
    tiers = ((6, 14, 7), (14, 24, 10), (22, 34, 12))
    for top, bot, half in tiers:
        for y in range(top, bot):
            t = (y - top) / max(1, bot - top - 1)
            width = int(round(3 + (half - 3) * t))
            for x in range(16 - width, 16 + width):
                canopy.add((x, y))
    parts += split(canopy, GREEN_D, GRASS_L)
    img = paint(parts, 32, 48)
    for x, y in ((12, 12), (18, 16), (11, 22), (20, 24), (14, 18), (17, 26), (15, 10)):
        put(img, x, y, GRASS_L)
        put(img, x + 1, y + 1, GRASS_D)
        put(img, x, y + 1, MOSS_L)
    put(img, 15, 32, WOOD_D)
    put(img, 16, 36, WOOD_L)
    put(img, 15, 40, WOOD_M)
    put(img, 13, 34, WOOD_D)
    return img


def building(kind: str):
    """48x56 isometric hall. Bottom sits on the wall tile; collision stays on that tile."""
    img = blank(48, 56)
    stone = kind in ("forge", "shrine")
    wall_d = STONE_D if stone else WOOD_D
    wall_l = STONE_L if stone else PLASTER
    wall_m = STONE_M if stone else PLASTER_D
    timber = WOOD_M
    # Fill the eave so the roof sits on the walls with no open gap.
    for y in range(22, 32):
        half = 8 + (y - 22)
        for x in range(24 - half, 24 + half):
            if 4 <= x <= 43:
                put(img, x, y, wall_m if x < 24 else wall_l)
    # Left and right wall faces
    for drop in range(0, 24):
        for x in range(4, 24):
            y = 22 + (x - 4) // 2 + drop
            if y >= 54:
                continue
            if stone:
                color = wall_d if ((x // 3) + (drop // 4)) % 2 == 0 else wall_m
                if drop % 4 == 0 or x % 3 == 0:
                    color = GROUT
            else:
                color = wall_m if x % 5 == 0 else wall_l
                if x % 5 == 0:
                    color = timber
            put(img, x, y, color)
        for x in range(24, 44):
            y = 22 + (43 - x) // 2 + drop
            if y >= 54:
                continue
            if stone:
                color = wall_l if ((x // 3) + (drop // 4)) % 2 == 0 else wall_m
                if drop % 4 == 0 or x % 3 == 0:
                    color = GROUT
            else:
                color = PLASTER if x % 5 else WOOD_L
                if x % 5 == 0:
                    color = WOOD_M
            put(img, x, y, color)
    # Foundation
    for x in range(6, 43):
        y = 50 + abs(x - 24) // 4
        if y < 55:
            put(img, x, y, STONE_D if x < 24 else STONE_M)
    # Slate roof tiles, not a checkerboard
    for y in range(3, 23):
        half = 5 + (y - 3)
        for x in range(24 - half, 24 + half):
            row = (y - 3) // 2
            tile = (x + row) // 3
            color = SLATE_L if (tile + row) % 2 == 0 else SLATE_M
            if (y - 3) % 2 == 0:
                color = SLATE_D
            if x >= 24:
                color = SLATE_D if color == SLATE_L else SLATE_M
            put(img, x, y, color)
    # Chimney and smoke
    for y in range(1, 12):
        for x in range(32, 37):
            put(img, x, y, COPPER_L if kind == "forge" else STONE_L)
            if x in (32, 36):
                put(img, x, y, STONE_D if kind != "forge" else COPPER_D)
    put(img, 34, 0, SMOKE)
    put(img, 35, 0, WHITE)
    put(img, 33, 1, SMOKE)
    if kind == "forge":
        put(img, 34, 2, AMBER)
        put(img, 35, 3, AMBER)
    # Door and windows
    for y in range(34, 50):
        for x in range(28, 35):
            put(img, x, y, WOOD_M if y % 3 else WOOD_D)
    put(img, 33, 41, BRASS_L)
    put(img, 32, 41, BRASS)
    for y in range(28, 35):
        for x in range(11, 18):
            put(img, x, y, CYAN_D if kind in ("academy", "shrine") else AMBER)
            if x in (11, 17) or y in (28, 34):
                put(img, x, y, WOOD_D)
        for x in range(36, 43):
            put(img, x, y, CYAN if kind in ("academy", "shrine") else AMBER)
            if x in (36, 42) or y in (28, 34):
                put(img, x, y, WOOD_M)
    put(img, 14, 30, WHITE)
    put(img, 39, 30, WHITE)
    put(img, 14, 31, CYAN if kind in ("academy", "shrine") else BRASS_L)
    if kind == "forge":
        for y in range(36, 46):
            put(img, 30, y, AMBER)
            put(img, 31, y, COPPER_L)
        put(img, 20, 40, BRASS)
        put(img, 21, 40, BRASS_L)
    if kind == "inn":
        put(img, 26, 32, BRASS)
        put(img, 27, 32, BRASS_L)
        put(img, 28, 32, BRASS)
    if kind == "shop":
        for x in range(26, 36):
            put(img, x, 33, BRASS if x % 2 == 0 else RED_L)
    if kind == "shrine":
        put(img, 23, 26, CYAN)
        put(img, 24, 26, WHITE)
        put(img, 24, 27, CYAN_D)
    # Brass eave and ridge
    for x in range(8, 40):
        put(img, x, 22, BRASS_D if x < 24 else BRASS)
    for y in range(3, 22):
        put(img, 23, y, BRASS_D)
        put(img, 24, y, BRASS)
    solid = {(x, y) for y in range(56) for x in range(48) if img[y][x][3]}
    for x, y in list(solid):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in solid:
                put(img, x + dx, y + dy, OUT)
    return img


def oval(cx, cy, rx, ry) -> set:
    pts = set()
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if rx and ry and ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.05:
                pts.add((x, y))
    return pts


# Front-facing figure. Hood/hair, face, cloak, belt, boots, and a held tool.
FRONT = [
    "................................",
    "................................",
    "............hhhhhh..............",
    "...........hHHHHHHh.............",
    "..........hHHHHHHHHh............",
    "..........hHHSSSSHHh............",
    "..........hHSEsESHhh............",
    "..........hHSSSSSSHh............",
    "...........hsSSSSsh.............",
    "..........cCCCCCCCCCc...........",
    ".........cCCCCCCCCCCCc..........",
    "........cCCcCCCCCCCCcC..........",
    "........cCCcCCcCCcCCcC..........",
    "........cCCcCCCCCCCCcC..........",
    ".........cCCCCCCCCCCCc..........",
    ".........bBBBBBBBBBBBb..........",
    ".........bBBBBkkBBBBBb..........",
    ".........lLLLL..LLLLl...........",
    ".........lLLLL..LLLLl...........",
    ".........lLLLL..LLLLl...........",
    ".........lLLLL..LLLLl...........",
    ".........kKKKK..KKKKk...........",
    ".........kKKKK..KKKKk...........",
    "..........kkkk..kkkk............",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
]

BACK = [
    "................................",
    "................................",
    "............hhhhhh..............",
    "...........hHHHHHHh.............",
    "..........hHHHHHHHHh............",
    "..........hHHHHHHHHh............",
    "..........hHHHHHHHHh............",
    "..........hHHHHHHHHh............",
    "...........hHHHHHHh.............",
    "..........cCCCCCCCCCc...........",
    ".........cCCCCCCCCCCCc..........",
    "........cCCcCCCCCCCCcC..........",
    "........cCCcCCCCCCCCcC..........",
    "........cCCcCCCCCCCCcC..........",
    ".........cCCCCCCCCCCCc..........",
    ".........bBBBBBBBBBBBb..........",
    ".........bBBBBBBBBBBBb..........",
    ".........lLLLL..LLLLl...........",
    ".........lLLLL..LLLLl...........",
    ".........lLLLL..LLLLl...........",
    ".........lLLLL..LLLLl...........",
    ".........kKKKK..KKKKk...........",
    ".........kKKKK..KKKKk...........",
    "..........kkkk..kkkk............",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
]


def _palette(look: dict) -> dict:
    cloth_d = look["cloth_d"]
    cloth_l = look["cloth_l"]
    hair_d = look.get("hair_d", HAIR)
    hair_l = look.get("hair_l", HAIR_L)
    if look.get("hood"):
        head_d, head_l = cloth_d, cloth_l
    elif look.get("helm"):
        head_d, head_l = GUN_D, GUN_L
    else:
        head_d, head_l = hair_d, hair_l
    return {
        "h": head_d,
        "H": head_l,
        "S": SKIN,
        "s": SKIN_D,
        "E": OUT,
        "c": cloth_d,
        "C": cloth_l,
        "b": BELT,
        "B": BELT,
        "k": LEG_D,
        "K": LEG_L,
        "l": LEG_D,
        "L": LEG_L,
    }


def person(look: dict, step: bool = False, back: bool = False):
    img = blank(32, 32)
    rows = [row for row in (BACK if back else FRONT)]
    if step:
        rows[19] = ".........lLLLL...LLLl..........."
        rows[20] = ".........lLLLL....LLl..........."
        rows[21] = ".........kKKKK....KKk..........."
        rows[22] = ".........kKKKK.....kk..........."
    stamp(img, rows, _palette(look))
    if look.get("helm") and not back:
        for x in range(12, 20):
            put(img, x, 8, GUN_D)
        put(img, 13, 6, GUN_L)
        put(img, 16, 5, STEEL)
    if look.get("beard") and not back:
        for x, y in ((13, 8), (14, 9), (15, 9), (16, 9), (17, 8), (15, 10)):
            put(img, x, y, look.get("hair_l", WHITE))
    if not back:
        put(img, 15, 8, SKIN_D)
        put(img, 8, 14, SKIN)
        put(img, 23, 14, SKIN)
        put(img, 15, 16, BRASS_L)
        put(img, 12, 12, look["cloth_l"])
        put(img, 18, 13, look["cloth_d"])
    else:
        put(img, 8, 14, look["cloth_d"])
        put(img, 23, 14, look["cloth_l"])
    weapon = look.get("weapon", "")
    if weapon == "sword":
        for y in range(9, 24):
            put(img, 25, y, STEEL if y < 22 else BRASS)
            put(img, 26, y, STEEL_D if y < 22 else BRASS_D)
        put(img, 24, 12, BRASS_L)
        put(img, 27, 12, BRASS)
        put(img, 25, 8, WHITE)
        put(img, 26, 9, STEEL)
    elif weapon == "staff":
        for y in range(3, 28):
            put(img, 25, y, WOOD_L)
            put(img, 26, y, WOOD_D)
        put(img, 25, 2, CYAN)
        put(img, 26, 2, CYAN)
        put(img, 24, 2, CYAN_D)
        put(img, 27, 2, WHITE)
        put(img, 25, 1, WHITE)
    elif weapon == "spear":
        for y in range(5, 28):
            put(img, 25, y, WOOD_L)
            put(img, 26, y, WOOD_D)
        put(img, 25, 3, STEEL)
        put(img, 25, 4, STEEL_D)
        put(img, 26, 4, STEEL)
        put(img, 24, 4, STEEL)
    if look.get("shield"):
        for y in range(11, 22):
            put(img, 4, y, OUT)
            put(img, 5, y, BRASS_L if y < 15 else BRASS)
            put(img, 6, y, BRASS if y < 16 else BRASS_D)
            put(img, 7, y, BRASS_D)
            put(img, 8, y, OUT)
        put(img, 6, 16, CYAN_D)
        put(img, 6, 15, BRASS_L)
    if look.get("pack"):
        for y in range(11, 18):
            put(img, 5, y, WOOD_D)
            put(img, 6, y, WOOD_L)
            put(img, 7, y, WOOD_M)
        put(img, 6, 12, BRASS)
    if look.get("apron") and not back:
        for y in range(12, 16):
            for x in range(13, 19):
                put(img, x, y, CREAM if x < 16 else CREAM_D)
    outline_opaque(img)
    return img


LOOKS = {
    "pc": {"cloth_d": HOOD_D, "cloth_l": HOOD_L, "hood": True, "weapon": "sword"},
    "greeter": {"cloth_d": CREAM_D, "cloth_l": CREAM, "hair_d": CREAM_D, "hair_l": WHITE, "weapon": "staff", "beard": True},
    "dorm": {"cloth_d": WOOD_D, "cloth_l": WOOD_L, "weapon": ""},
    "yard": {"cloth_d": HOOD_D, "cloth_l": HOOD_L, "weapon": "sword", "shield": True},
    "vendor": {"cloth_d": GOLD_D, "cloth_l": GOLD_L, "weapon": "", "pack": True},
    "innkeeper": {"cloth_d": WOOD_D, "cloth_l": CREAM_D, "weapon": "", "apron": True},
    "shrine": {"cloth_d": CREAM_D, "cloth_l": CREAM, "hood": True, "weapon": "staff"},
    "bandit_strength": {"cloth_d": RED_D, "cloth_l": RED_L, "hood": True, "weapon": "sword"},
    "bandit_defence": {"cloth_d": GOLD_D, "cloth_l": GOLD_L, "helm": True, "weapon": "sword", "shield": True},
    "bandit_speed": {"cloth_d": GREEN_D, "cloth_l": GREEN_L, "weapon": "spear"},
    "mage": {"cloth_d": PURPLE_D, "cloth_l": PURPLE_L, "hood": True, "weapon": "staff"},
    "guard": {"cloth_d": GUN_D, "cloth_l": GUN_L, "helm": True, "weapon": "sword", "shield": True},
}


def pc_sheet():
    look = LOOKS["pc"]
    se = person(look, False, False)
    sw = mirror(se)
    nw = person(look, False, True)
    ne = mirror(nw)
    se_w = person(look, True, False)
    sw_w = mirror(se_w)
    nw_w = person(look, True, True)
    ne_w = mirror(nw_w)
    img = blank(128, 64)
    for i, frame in enumerate([se, sw, nw, ne, se_w, sw_w, nw_w, ne_w]):
        blit(img, frame, (i % 4) * 32, (i // 4) * 32)
    return img


def beast(alpha=False):
    w, h = (48, 48) if alpha else (32, 32)
    ox = 6 if alpha else 0
    oy = 10 if alpha else 0
    body = oval(16 + ox, 22 + oy, 10 if not alpha else 14, 6 if not alpha else 8)
    head = oval(24 + ox, 16 + oy, 5 if not alpha else 7, 4 if not alpha else 6)
    snout = rect(28 + ox, 16 + oy, 4 if not alpha else 6, 3)
    ear = rect(22 + ox, 11 + oy, 3, 4)
    legs = rect(10 + ox, 26 + oy, 3, 5) | rect(16 + ox, 27 + oy, 3, 4) | rect(21 + ox, 26 + oy, 3, 5) | rect(26 + ox, 27 + oy, 3, 4)
    tail = oval(7 + ox, 20 + oy, 4, 2)
    dark = MOSS_D if not alpha else (0x1E, 0x3A, 0x28, 255)
    light = GREEN_L if not alpha else (0x3E, 0x8E, 0x51, 255)
    parts = []
    parts += split(tail, dark, light)
    parts += split(body, dark, light)
    parts += split(head, dark, light)
    parts += split(snout, dark, light)
    parts += split(ear, dark, light)
    parts += split(legs, LEG_D, LEG_L)
    img = paint(parts, w, h)
    put(img, 26 + ox, 15 + oy, CYAN)
    put(img, 25 + ox, 15 + oy, OUT)
    put(img, 16 + ox, 20 + oy, BRASS)
    put(img, 14 + ox, 21 + oy, light)
    put(img, 18 + ox, 19 + oy, dark)
    put(img, 12 + ox, 23 + oy, light)
    put(img, 27 + ox, 17 + oy, SKIN_D)
    if alpha:
        put(img, 18 + ox, 22 + oy, CYAN)
        put(img, 19 + ox, 22 + oy, CYAN)
        put(img, 18 + ox, 23 + oy, WHITE)
        put(img, 22 + ox, 12 + oy, BRASS)
    return img


def construct():
    parts = split(rect(9, 12, 14, 16), STONE_D, STONE_L)
    parts += split(rect(11, 5, 10, 8), STONE_D, RUIN_L)
    parts += split(rect(6, 16, 4, 10), STONE_D, STONE_M)
    parts += split(rect(22, 16, 4, 10), STONE_D, STONE_M)
    parts.append((rect(13, 16, 6, 5), CYAN_D))
    img = paint(parts)
    put(img, 15, 17, CYAN)
    put(img, 16, 18, WHITE)
    put(img, 14, 8, CYAN_D)
    put(img, 17, 8, CYAN)
    put(img, 12, 22, GROUT)
    put(img, 19, 24, STONE_L)
    put(img, 11, 14, STONE_L)
    put(img, 20, 20, STONE_D)
    put(img, 15, 26, BRASS_D)
    return img


def dummy():
    parts = split(rect(14, 10, 4, 18), WOOD_D, WOOD_L)
    parts += split(rect(8, 13, 16, 4), WOOD_D, WOOD_L)
    parts += split(rect(11, 5, 10, 7), WOOD_D, WOOD_M)
    parts.append((rect(10, 27, 12, 3), WOOD_D))
    img = paint(parts)
    put(img, 14, 8, OUT)
    put(img, 17, 8, OUT)
    put(img, 15, 10, WOOD_L)
    put(img, 9, 14, BRASS)
    put(img, 22, 14, BRASS)
    put(img, 15, 16, WOOD_D)
    put(img, 16, 20, WOOD_L)
    put(img, 12, 14, WOOD_M)
    return img


def mantis():
    parts = split(oval(16, 20, 7, 6), GREEN_D, GREEN_L)
    parts += split(oval(22, 13, 5, 4), GREEN_D, MOSS_L)
    parts += split(rect(7, 16, 8, 3), GREEN_D, GREEN_L)
    parts += split(rect(22, 15, 8, 2), STEEL_D, STEEL)
    parts += split(rect(12, 25, 2, 6), LEG_D, LEG_L)
    parts += split(rect(19, 25, 2, 6), LEG_D, LEG_L)
    img = paint(parts)
    put(img, 24, 12, CYAN)
    put(img, 23, 12, OUT)
    put(img, 26, 15, STEEL)
    put(img, 14, 18, GREEN_L)
    put(img, 18, 21, GREEN_D)
    put(img, 8, 16, STEEL_D)
    return img


def stag():
    parts = split(oval(16, 20, 9, 6), WOOD_D, (0x8A, 0x6A, 0x3A, 255))
    parts += split(oval(23, 14, 5, 4), WOOD_D, WOOD_L)
    parts += split(rect(11, 25, 2, 6), LEG_D, LEG_L)
    parts += split(rect(20, 25, 2, 6), LEG_D, LEG_L)
    img = paint(parts)
    for x, y in ((22, 8), (23, 7), (24, 8), (25, 6), (21, 9), (26, 8), (20, 7), (27, 7)):
        put(img, x, y, CREAM_D)
        put(img, x, y - 1, OUT)
    put(img, 25, 14, CYAN)
    put(img, 14, 18, WOOD_L)
    put(img, 17, 21, WOOD_D)
    put(img, 24, 16, SKIN_D)
    return img


def plant_sprite(kind: str, fill, fill_d):
    parts = []
    if kind == "moss":
        parts += split(oval(16, 26, 9, 4), fill_d, fill)
        parts.append(({(12, 24), (16, 23), (20, 24), (14, 25), (18, 25)}, fill))
        parts.append(({(15, 23), (18, 24), (13, 25)}, GRASS_L))
    elif kind == "sage":
        parts += split(rect(15, 16, 2, 14), GREEN_D, GREEN_L)
        parts += split(oval(16, 16, 7, 4), fill_d, fill)
        parts += split(oval(16, 12, 5, 3), fill_d, fill)
        parts.append(({(12, 15), (19, 14), (16, 11)}, GRASS_L))
        parts.append(({(14, 17), (18, 16)}, fill))
    elif kind == "root":
        parts += split(rect(14, 18, 4, 12), WOOD_D, fill)
        parts += split(oval(16, 15, 7, 4), fill_d, fill)
        parts.append(({(12, 22), (19, 24), (13, 20)}, WOOD_M))
        parts.append(({(15, 14), (17, 13)}, GRASS_L))
    elif kind == "reed":
        parts += split(rect(10, 8, 2, 22), fill_d, fill)
        parts += split(rect(15, 5, 2, 25), fill_d, fill)
        parts += split(rect(20, 9, 2, 21), fill_d, fill)
        parts.append(({(10, 8), (15, 5), (20, 9)}, GRASS_L))
        parts.append(({(11, 12), (16, 10), (21, 14)}, fill))
    elif kind == "lily":
        parts += split(oval(16, 24, 9, 4), WATER_D, WATER_L)
        parts += split(oval(16, 20, 6, 3), fill_d, fill)
        parts.append(({(15, 19), (16, 19), (17, 20)}, WHITE))
        parts.append(({(12, 21), (19, 21)}, fill))
    elif kind == "fern":
        parts += split(rect(15, 16, 2, 14), fill_d, fill)
        parts += split(oval(16, 15, 9, 3), fill_d, fill)
        parts += split(oval(16, 11, 6, 3), fill_d, fill)
        parts.append(({(9, 15), (22, 14), (12, 11), (19, 12)}, fill))
        parts.append(({(16, 10)}, GRASS_L))
    elif kind == "fungus":
        parts += split(rect(14, 18, 4, 12), CREAM_D, CREAM)
        parts += split(oval(16, 14, 8, 5), fill_d, fill)
        parts.append(({(13, 13), (17, 14), (19, 13)}, AMBER))
        parts.append(({(15, 12)}, WHITE))
        parts.append(({(16, 22)}, CREAM))
    elif kind == "vine":
        parts += split(rect(15, 7, 2, 23), fill_d, fill)
        parts += split(oval(16, 11, 7, 3), fill_d, fill)
        parts.append(({(11, 15), (20, 17), (12, 21), (19, 22)}, PURPLE_L))
        parts.append(({(16, 13)}, CYAN))
        parts.append(({(14, 9)}, fill))
    elif kind == "leaf":
        parts += split(rect(15, 16, 2, 14), GREEN_D, GREEN_L)
        parts += split(oval(16, 14, 8, 5), fill_d, fill)
        parts.append(({(12, 13), (19, 12), (16, 11)}, GRASS_L))
        parts.append(({(14, 16), (18, 15)}, fill))
    elif kind == "orchid":
        parts += split(rect(15, 16, 2, 14), GREEN_D, GREEN_L)
        parts += split(oval(16, 12, 7, 5), fill_d, fill)
        parts.append(({(15, 11), (16, 11)}, GOLD_L))
        parts.append(({(11, 13), (20, 14), (16, 9)}, fill))
    elif kind == "bloom":
        parts += split(rect(15, 18, 2, 12), GREEN_D, GREEN_L)
        parts += split(oval(16, 12, 7, 5), fill_d, fill)
        parts.append(({(15, 11), (16, 12)}, WHITE))
        parts.append(({(12, 13), (19, 13), (16, 9)}, fill))
        parts.append(({(14, 15)}, fill_d))
    elif kind == "shroom":
        parts += split(rect(14, 18, 4, 12), CREAM_D, fill)
        parts += split(oval(16, 14, 8, 5), fill_d, fill)
        parts.append(({(12, 13), (18, 14), (16, 12)}, fill))
        parts.append(({(15, 13)}, WHITE))
    else:
        parts += split(rect(14, 16, 4, 12), fill_d, fill)
    return paint(parts)


def node_icon(kind: str):
    if kind == "academy":
        return building("academy")
    if kind == "hamlet":
        return building("forge")
    if kind == "ford":
        img = blank(32, 32)
        blit(img, water(0), 0, 12)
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


def mosaic(tile_fn, cols=6, rows=4):
    img = blank(cols * 32, rows * 16 + 16)
    for row in range(rows):
        for col in range(cols):
            blit(img, tile_fn((col + row) % 3), col * 32 + (16 if row % 2 else 0), row * 8)
    return img


def contact(images, cols=8, cell=48, pad=2):
    rows = (len(images) + cols - 1) // cols
    sheet = blank(cols * (cell + pad) + pad, rows * (cell + pad) + pad)
    for i, src in enumerate(images):
        blit(sheet, src, pad + (i % cols) * (cell + pad), pad + (i // cols) * (cell + pad) + max(0, cell - len(src)))
    return sheet


def write_variants(folder: Path, stem: str, maker) -> None:
    png(folder / f"{stem}.png", maker(0))
    png(folder / f"{stem}_b.png", maker(1))
    png(folder / f"{stem}_c.png", maker(2))


def main() -> None:
    tiles = ART / "tilesets"
    chars = ART / "characters"
    props = ART / "props"
    mobs = ART / "mobs"
    over = ART / "overworld"
    write_variants(tiles, "tile_stone", flagstone)
    write_variants(tiles, "tile_dirt", dirt)
    write_variants(tiles, "tile_grass", grass)
    write_variants(tiles, "tile_forest", forest)
    write_variants(tiles, "tile_yard", lambda v: yard(v))
    write_variants(tiles, "tile_cobble", cobble)
    write_variants(tiles, "tile_ruin", ruin)
    write_variants(tiles, "tile_water", water)
    write_variants(tiles, "tile_ford", ford)
    png(tiles / "tile_stone_edge.png", flagstone(1, edge=True))
    png(tiles / "tile_cobble_edge.png", cobble(1, edge=True))
    png(tiles / "tile_yard_edge.png", yard(1, edge=True))
    png(tiles / "tile_vent.png", vent())
    png(tiles / "tile_dais.png", dais())
    png(tiles / "tile_raised.png", raised())
    png(tiles / "tile_wall.png", iso_wall("stone"))
    png(tiles / "tile_wall_timber.png", iso_wall("timber"))
    png(tiles / "tile_wall_ruin.png", iso_wall("ruin"))
    png(tiles / "tile_wall_palisade.png", wall_palisade())
    png(tiles / "prop_timber.png", pillar(True))
    png(tiles / "prop_pillar.png", ruin_pillar())
    png(tiles / "prop_boiler.png", boiler())
    png(tiles / "prop_lamp.png", lamp())
    png(tiles / "prop_crate.png", crate())
    png(tiles / "prop_monolith.png", monolith())
    png(tiles / "prop_fissure.png", fissure())
    png(tiles / "prop_tree.png", tree())
    png(tiles / "building_academy.png", building("academy"))
    png(tiles / "building_inn.png", building("inn"))
    png(tiles / "building_shop.png", building("shop"))
    png(tiles / "building_shrine.png", building("shrine"))
    png(tiles / "building_forge.png", building("forge"))
    png(tiles / "tile_select.png", select())
    png(tiles / "shadow.png", shadow())
    png(chars / "pc_hood.png", pc_sheet())
    png(ART / "portraits" / "pc_hood.png", person(LOOKS["pc"]))
    for role in ("greeter", "dorm", "yard", "vendor", "innkeeper", "shrine"):
        png(chars / f"npc_{role}.png", person(LOOKS[role]))
    png(mobs / "bandit_strength.png", person(LOOKS["bandit_strength"]))
    png(mobs / "bandit_defence.png", person(LOOKS["bandit_defence"]))
    png(mobs / "bandit_speed.png", person(LOOKS["bandit_speed"]))
    png(mobs / "mage.png", person(LOOKS["mage"]))
    png(mobs / "guard.png", person(LOOKS["guard"]))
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
    png(over / "node_academy.png", scale_fit(building("academy")))
    png(over / "node_hamlet.png", scale_fit(building("forge")))
    png(over / "node_ford.png", node_icon("ford"))
    png(over / "node_ruins.png", node_icon("ruins"))
    png(over / "node_verdant.png", scale_fit(monolith()))
    preview = Path("/tmp/m8_detail_preview")
    png(preview / "pc_x4.png", scale(pc_sheet(), 4))
    png(preview / "ground_x4.png", scale(mosaic(flagstone), 4))
    png(preview / "grass_x4.png", scale(mosaic(grass), 4))
    png(preview / "cobble_x4.png", scale(mosaic(cobble), 4))
    png(preview / "cast_x4.png", scale(contact([
        person(LOOKS["pc"]), person(LOOKS["greeter"]), person(LOOKS["bandit_strength"]),
        person(LOOKS["bandit_defence"]), person(LOOKS["mage"]), person(LOOKS["guard"]),
        construct(), beast(), mantis(), stag(),
    ], cols=5, cell=32), 4))
    png(preview / "build_x4.png", scale(contact([
        iso_wall("stone"), iso_wall("timber"), building("academy"), building("forge"),
        boiler(), lamp(), crate(), tree(), monolith(),
    ], cols=5, cell=56), 4))
    print("detailed world art written")


def scale_fit(img):
    """Overworld icons stay 32x32; buildings are drawn down by nearest sample."""
    src_h = len(img)
    src_w = len(img[0])
    out = blank(32, 32)
    for y in range(32):
        for x in range(32):
            sx = int(x * src_w / 32)
            sy = int(y * src_h / 32)
            out[y][x] = img[sy][sx]
    return out


if __name__ == "__main__":
    main()
