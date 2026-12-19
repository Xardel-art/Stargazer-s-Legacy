#!/usr/bin/env python3
"""768x432 fidelity art: 64x32 tiles, 64x80 figures, full building facades.

Hero's Adventure screenshots are a density reference only. This draws original
70/30 medieval art with smithing and engineering trim.
"""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"

OUT = (0x1D, 0x17, 0x15, 255)
CLEAR = (0, 0, 0, 0)
STONE_L = (0xC4, 0xBC, 0xAC, 255)
STONE_M = (0x96, 0x90, 0x84, 255)
STONE_D = (0x68, 0x64, 0x5C, 255)
GROUT = (0x52, 0x50, 0x4A, 255)
DIRT_L = (0xD8, 0xB8, 0x84, 255)
DIRT_M = (0xB8, 0x94, 0x60, 255)
DIRT_D = (0x8E, 0x6C, 0x42, 255)
GRASS_L = (0x86, 0xA4, 0x52, 255)
GRASS_M = (0x5E, 0x7C, 0x3A, 255)
GRASS_D = (0x3E, 0x5C, 0x28, 255)
WATER_L = (0x74, 0xA8, 0xB4, 255)
WATER_M = (0x3C, 0x72, 0x82, 255)
WATER_D = (0x28, 0x50, 0x60, 255)
WOOD_D = (0x3A, 0x22, 0x14, 255)
WOOD_M = (0x6A, 0x40, 0x24, 255)
WOOD_L = (0x9A, 0x64, 0x36, 255)
PLASTER = (0xD2, 0xC2, 0x9C, 255)
PLASTER_D = (0xA8, 0x94, 0x70, 255)
SLATE_L = (0x6A, 0x74, 0x84, 255)
SLATE_M = (0x48, 0x52, 0x60, 255)
SLATE_D = (0x2C, 0x32, 0x3C, 255)
BRASS = (0xC6, 0xA1, 0x5A, 255)
BRASS_L = (0xF0, 0xD4, 0x8A, 255)
BRASS_D = (0x7A, 0x5A, 0x28, 255)
COPPER = (0xC8, 0x8A, 0x3B, 255)
COPPER_D = (0x8C, 0x53, 0x27, 255)
CYAN = (0x3E, 0xC8, 0xE0, 255)
CYAN_D = (0x14, 0x6E, 0x82, 255)
HOOD_D = (0x24, 0x38, 0x68, 255)
HOOD_L = (0x4E, 0x70, 0xBA, 255)
SKIN = (0xE8, 0xC4, 0xA4, 255)
SKIN_D = (0xB0, 0x7C, 0x58, 255)
HAIR = (0x3A, 0x28, 0x1C, 255)
HAIR_L = (0x6E, 0x4C, 0x30, 255)
LEG = (0x2C, 0x24, 0x1E, 255)
LEG_L = (0x4E, 0x40, 0x34, 255)
STEEL = (0xD4, 0xD8, 0xE0, 255)
STEEL_D = (0x6A, 0x70, 0x7A, 255)
CREAM = (0xEE, 0xE6, 0xD2, 255)
CREAM_D = (0xC0, 0xB4, 0x98, 255)
RED = (0xB5, 0x33, 0x2A, 255)
RED_D = (0x7A, 0x28, 0x28, 255)
GOLD = (0xD4, 0xA6, 0x4A, 255)
GOLD_D = (0x8A, 0x6A, 0x28, 255)
GREEN = (0x3E, 0x8E, 0x41, 255)
GREEN_D = (0x2A, 0x5A, 0x2C, 255)
PURPLE = (0x6A, 0x4A, 0x8A, 255)
PURPLE_D = (0x3A, 0x28, 0x58, 255)
GUN = (0x5A, 0x62, 0x6E, 255)
GUN_D = (0x3A, 0x3F, 0x47, 255)
WHITE = (0xF4, 0xF0, 0xE4, 255)
BLOOD = (0xA0, 0x28, 0x28, 255)
BANDAGE = (0xE4, 0xD8, 0xC0, 255)
AMBER = (0xFF, 0x8C, 0x24, 255)


def blank(w, h):
    return [[CLEAR for _ in range(w)] for _ in range(h)]


def put(img, x, y, color):
    if 0 <= y < len(img) and 0 <= x < len(img[0]) and color[3]:
        img[y][x] = color


def get(img, x, y):
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        return img[y][x]
    return CLEAR


def diamond(w, h):
    cx = (w - 1) / 2
    cy = (h - 1) / 2
    inside = set()
    for y in range(h):
        for x in range(w):
            if abs(x - cx) / (w / 2) + abs(y - cy) / (h / 2) <= 1.001:
                inside.add((x, y))
    return inside


def hash2(x, y, salt):
    return (x * 374761393 + y * 668265263 + salt * 1274126177) & 0xFFFFFFFF


def outline(img):
    solid = {(x, y) for y, row in enumerate(img) for x, c in enumerate(row) if c[3] and c != OUT}
    for x, y in list(solid):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if get(img, x + dx, y + dy)[3] == 0:
                put(img, x + dx, y + dy, OUT)


def fill_diamond(img, color):
    inside = diamond(len(img[0]), len(img))
    for x, y in inside:
        put(img, x, y, color)
    return inside


def rim(inside):
    return {(x, y) for x, y in inside if any((x + dx, y + dy) not in inside for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))}


def flagstone(variant=0, edge=False):
    img = blank(64, 32)
    inside = fill_diamond(img, STONE_M)
    edge_px = rim(inside)
    slabs = [
        [(8, 6, 20, 10), (30, 5, 22, 10), (10, 17, 18, 9), (30, 16, 22, 10)],
        [(6, 7, 16, 9), (24, 5, 18, 11), (44, 8, 14, 9), (12, 17, 20, 9), (34, 17, 18, 9)],
        [(10, 5, 24, 9), (36, 6, 18, 10), (8, 16, 16, 10), (26, 16, 26, 10)],
    ][variant % 3]
    tones = [STONE_L, STONE_M, STONE_D, (0xAE, 0xA6, 0x96, 255)]
    for i, (x, y, w, h) in enumerate(slabs):
        tone = tones[(i + variant) % 4]
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if (xx, yy) not in inside or (xx, yy) in edge_px:
                    continue
                if xx in (x, x + w - 1) or yy == y + h - 1:
                    put(img, xx, yy, GROUT)
                elif yy == y or xx == x + 1:
                    put(img, xx, yy, STONE_L)
                else:
                    put(img, xx, yy, tone)
    for x, y in ((18, 12), (40, 14), (28, 20)):
        if (x + variant, y) in inside:
            put(img, x + variant, y, STONE_D)
    if edge:
        for x, y in ((12, 10), (22, 18), (34, 8), (46, 16), (28, 22)):
            if (x, y) in inside:
                put(img, x, y, GRASS_D)
                put(img, x, y - 1, GRASS_L)
                put(img, x + 1, y, GRASS_M)
                put(img, x - 1, y - 2, GRASS_L)
    return img


def cobble(variant=0, edge=False):
    img = blank(64, 32)
    inside = fill_diamond(img, GROUT)
    edge_px = rim(inside)
    tones = [STONE_L, STONE_M, (0xAE, 0xA6, 0x96, 255)]
    for row in range(6):
        for col in range(8):
            x = 4 + col * 7 + ((row + variant) % 2) * 3
            y = 2 + row * 5
            tone = tones[(col + row + variant) % 3]
            for yy in range(y, y + 4):
                for xx in range(x, x + 6):
                    if (xx, yy) in inside and (xx, yy) not in edge_px:
                        put(img, xx, yy, tone if yy < y + 3 else STONE_D)
            if (x + 1, y) in inside:
                put(img, x + 1, y, STONE_L)
    if edge:
        for x, y in ((14, 12), (28, 18), (40, 10), (48, 16)):
            if (x, y) in inside:
                put(img, x, y, GRASS_D)
                put(img, x, y - 1, GRASS_L)
    return img


def dirt(variant=0):
    img = blank(64, 32)
    inside = fill_diamond(img, DIRT_M)
    edge_px = rim(inside)
    for x, y in inside:
        if (x, y) in edge_px:
            continue
        n = hash2(x // 2, y // 2, 9 + variant) % 8
        if n == 0:
            put(img, x, y, DIRT_L)
        elif n == 1:
            put(img, x, y, DIRT_D)
    for i, (x, y) in enumerate(((16, 12), (28, 18), (40, 10), (22, 20), (46, 16))):
        px = x + (variant + i) % 3
        if (px, y) in inside:
            put(img, px, y, DIRT_D)
            put(img, px + 1, y, STONE_M)
            put(img, px + 2, y, STONE_L)
    return img


def grass(variant=0):
    img = blank(64, 32)
    inside = fill_diamond(img, GRASS_M)
    edge_px = rim(inside)
    for x, y in inside:
        if (x, y) in edge_px:
            continue
        n = hash2(x // 3, y // 2, 4 + variant) % 7
        if n == 0:
            put(img, x, y, GRASS_L)
        elif n == 1:
            put(img, x, y, GRASS_D)
    tufts = [(12, 12), (20, 8), (28, 16), (36, 10), (44, 18), (18, 20), (32, 22), (48, 14)]
    for i, (x, y) in enumerate(tufts):
        tx = x + ((variant + i) % 3) - 1
        if (tx, y) not in inside:
            continue
        put(img, tx, y, GRASS_D)
        put(img, tx, y - 1, GRASS_L)
        put(img, tx, y - 2, GRASS_L)
        put(img, tx - 1, y - 1, GRASS_M)
        put(img, tx + 1, y - 1, GRASS_D)
        put(img, tx + 1, y - 3, GRASS_L)
    return img


def forest(variant=0):
    img = grass(variant + 1)
    inside = diamond(64, 32)
    for x, y in ((16, 14), (30, 10), (42, 18), (24, 20)):
        if (x, y) in inside:
            put(img, x, y, (0x62, 0x8A, 0x52, 255))
            put(img, x + 1, y + 1, GRASS_D)
    return img


def water(variant=0):
    img = blank(64, 32)
    inside = fill_diamond(img, WATER_M)
    edge_px = rim(inside)
    for x, y in inside:
        if (x, y) in edge_px:
            continue
        wave = (x + y * 2 + variant * 3) % 8
        if wave == 0:
            put(img, x, y, WATER_L)
        elif wave == 4:
            put(img, x, y, WATER_D)
    for x, y in ((18, 10), (30, 14), (42, 12), (24, 20)):
        if (x + variant % 2, y) in inside:
            put(img, x, y, WHITE)
            put(img, x + 1, y, WATER_L)
    return img


def ruin(variant=0):
    img = flagstone(variant)
    for x, y in ((20, 14), (21, 14), (36, 12), (28, 20)):
        put(img, x, y, STONE_D)
    if variant % 2 == 0:
        put(img, 30, 14, CYAN)
        put(img, 31, 14, CYAN_D)
    return img


def yard(variant=0, edge=False):
    img = dirt(variant)
    for x, y in ((14, 12), (30, 16), (42, 10)):
        put(img, x, y, DIRT_L)
    if edge:
        put(img, 18, 10, GRASS_L)
        put(img, 40, 18, GRASS_D)
    return img


def ford(variant=0):
    img = dirt(variant)
    for x, y in ((20, 14), (32, 16), (40, 12)):
        put(img, x, y, WATER_M)
        put(img, x + 1, y, WATER_L)
        put(img, x, y + 1, WATER_D)
    return img


def select():
    img = blank(64, 32)
    inside = diamond(64, 32)
    for x, y in rim(inside):
        img[y][x] = (255, 255, 255, 255)
    return img


def shadow():
    img = blank(64, 32)
    for y in range(32):
        for x in range(64):
            if abs(x - 31.5) / 32 + abs(y - 15.5) / 16 <= 1:
                img[y][x] = (0x1D, 0x17, 0x15, 150)
    return img


def wall(kind):
    img = blank(64, 96)
    top = diamond(64, 32)
    for x, y in top:
        if kind == "timber":
            put(img, x, y + 2, WOOD_L if (x // 6) % 2 == 0 else WOOD_M)
        elif kind == "ruin":
            put(img, x, y + 2, STONE_L if (x + y) % 5 else STONE_D)
        else:
            put(img, x, y + 2, STONE_L if (x // 8 + y) % 2 == 0 else STONE_M)
    for drop in range(1, 56):
        for x in range(0, 32):
            y = 18 + x // 2 + drop
            if y >= 95:
                continue
            if kind == "timber":
                color = WOOD_D if x % 6 == 0 else WOOD_M
                if x % 6 == 3:
                    color = WOOD_L
            else:
                color = STONE_D if ((x // 8) + (drop // 8)) % 2 == 0 else STONE_M
                if drop % 8 == 0 or x % 8 == 0:
                    color = GROUT
                elif drop % 8 == 1:
                    color = STONE_L
            put(img, x, y, color)
        for x in range(32, 64):
            y = 18 + (63 - x) // 2 + drop
            if y >= 95:
                continue
            if kind == "timber":
                color = WOOD_L if x % 6 else WOOD_M
            else:
                color = STONE_L if ((x // 8) + (drop // 8)) % 2 == 0 else STONE_M
                if drop % 8 == 0 or x % 8 == 0:
                    color = GROUT
            put(img, x, y, color)
    if kind == "stone":
        put(img, 44, 36, BRASS)
        put(img, 45, 36, BRASS_L)
    if kind == "ruin":
        put(img, 20, 16, CYAN)
        put(img, 40, 48, GRASS_D)
    for x, y in rim(top):
        put(img, x, y + 2, OUT)
    for drop in range(0, 56):
        put(img, 0, 18 + drop, OUT)
        put(img, 63, 18 + drop, OUT)
        put(img, 31, 34 + drop, OUT)
        put(img, 32, 34 + drop, OUT)
    return img


def palisade():
    img = blank(64, 96)
    for i, x in enumerate((6, 16, 26, 36, 46)):
        top = 8 + (i % 2) * 2
        for y in range(top, 90):
            for xx in range(x, x + 8):
                put(img, xx, y, WOOD_L if xx < x + 4 else WOOD_M)
            put(img, x, y, WOOD_D)
        put(img, x + 3, top, WOOD_L)
    for y in (36, 62):
        for x in range(6, 56):
            put(img, x, y, WOOD_D)
            put(img, x, y + 1, WOOD_M)
            put(img, x, y + 2, WOOD_L)
    put(img, 20, 37, BRASS)
    outline(img)
    return img


def building(kind):
    img = blank(128, 144)
    stone = kind in ("forge", "shrine")
    # walls
    for y in range(52, 78):
        half = 16 + (y - 52)
        for x in range(64 - half, 64 + half):
            if 10 <= x <= 117:
                put(img, x, y, PLASTER_D if x < 64 else PLASTER)
    for drop in range(0, 52):
        for x in range(10, 64):
            y = 52 + (x - 10) // 2 + drop
            if y >= 140:
                continue
            if stone:
                color = STONE_D if ((x // 6) + (drop // 8)) % 2 == 0 else STONE_M
                if drop % 8 == 0:
                    color = GROUT
            else:
                color = PLASTER_D if x % 10 == 0 else PLASTER
                if x % 10 == 0:
                    color = WOOD_M
            put(img, x, y, color)
        for x in range(64, 118):
            y = 52 + (117 - x) // 2 + drop
            if y >= 140:
                continue
            if stone:
                color = STONE_L if ((x // 6) + (drop // 8)) % 2 == 0 else STONE_M
                if drop % 8 == 0:
                    color = GROUT
            else:
                color = PLASTER if x % 10 else WOOD_L
            put(img, x, y, color)
    # roof
    for y in range(8, 54):
        half = 10 + (y - 8)
        for x in range(64 - half, 64 + half):
            row = (y - 8) // 3
            tile = (x + row) // 5
            color = SLATE_L if (tile + row) % 2 == 0 else SLATE_M
            if (y - 8) % 3 == 0:
                color = SLATE_D
            if x >= 64 and color == SLATE_L:
                color = SLATE_M
            put(img, x, y, color)
    # chimney
    for y in range(2, 24):
        for x in range(86, 96):
            put(img, x, y, COPPER if kind == "forge" else STONE_L)
    put(img, 90, 1, WHITE)
    put(img, 91, 0, (0xC8, 0xC4, 0xBC, 255))
    if kind == "forge":
        put(img, 90, 3, AMBER)
    # door
    for y in range(88, 128):
        for x in range(74, 92):
            put(img, x, y, WOOD_M if y % 4 else WOOD_D)
    put(img, 88, 106, BRASS_L)
    put(img, 87, 106, BRASS)
    # windows
    for y in range(70, 86):
        for x in range(28, 46):
            put(img, x, y, CYAN_D if kind in ("academy", "shrine") else AMBER)
            if x in (28, 45) or y in (70, 85):
                put(img, x, y, WOOD_D)
        for x in range(96, 112):
            put(img, x, y, CYAN if kind in ("academy", "shrine") else AMBER)
            if x in (96, 111) or y in (70, 85):
                put(img, x, y, WOOD_M)
    put(img, 34, 74, WHITE)
    put(img, 102, 74, WHITE)
    # brass eave
    for x in range(18, 110):
        put(img, x, 52, BRASS_D if x < 64 else BRASS)
    for y in range(8, 52):
        put(img, 63, y, BRASS_D)
        put(img, 64, y, BRASS)
    if kind == "shop":
        for x in range(70, 100):
            put(img, x, 84, BRASS if x % 2 == 0 else RED)
    if kind == "forge":
        for y in range(96, 116):
            put(img, 78, y, AMBER)
            put(img, 79, y, COPPER)
    outline(img)
    return img


def tree():
    img = blank(64, 96)
    for y in range(62, 94):
        for x in range(28, 36):
            put(img, x, y, WOOD_D if x < 32 else WOOD_L)
        put(img, 30, y, WOOD_M)
    tiers = ((8, 28, 12), (24, 48, 18), (42, 68, 24))
    for top, bot, half in tiers:
        for y in range(top, bot):
            t = (y - top) / max(1, bot - top - 1)
            width = int(6 + (half - 6) * t)
            for x in range(32 - width, 32 + width):
                put(img, x, y, GREEN_D if x < 32 else GRASS_L)
    for x, y in ((22, 20), (36, 28), (18, 40), (42, 46), (28, 34), (38, 52)):
        put(img, x, y, GRASS_L)
        put(img, x + 1, y + 1, GRASS_D)
    outline(img)
    return img


def prop_box(kind):
    if kind == "lamp":
        img = blank(64, 80)
        for y in range(28, 74):
            for x in range(28, 36):
                put(img, x, y, BRASS if x < 32 else BRASS_D)
        for y in range(8, 30):
            for x in range(18, 46):
                put(img, x, y, BRASS_D if x < 32 else BRASS)
        for y in range(12, 26):
            for x in range(24, 40):
                put(img, x, y, CYAN_D)
        put(img, 30, 16, WHITE)
        put(img, 32, 18, CYAN)
        for y in (14, 18, 22):
            put(img, 24, y, BRASS)
            put(img, 39, y, BRASS_D)
        outline(img)
        return img
    if kind == "boiler":
        img = blank(64, 72)
        for y in range(22, 58):
            for x in range(14, 50):
                if ((x - 32) / 18) ** 2 + ((y - 40) / 18) ** 2 <= 1:
                    put(img, x, y, COPPER_D if x + y > 72 else COPPER)
        for x in range(16, 48):
            put(img, x, 38, BRASS)
            put(img, x, 39, BRASS_L)
        for y in range(28, 38):
            for x in range(26, 38):
                put(img, x, y, CYAN_D)
        put(img, 30, 30, WHITE)
        for y in range(6, 24):
            put(img, 42, y, BRASS)
            put(img, 43, y, BRASS_L)
        put(img, 30, 8, AMBER)
        outline(img)
        return img
    if kind == "crate":
        img = blank(64, 56)
        for y in range(16, 50):
            for x in range(12, 52):
                put(img, x, y, WOOD_D if x < 32 else WOOD_L)
                if x % 6 == 0:
                    put(img, x, y, WOOD_M)
        for x in range(12, 52):
            put(img, x, 24, BRASS)
            put(img, x, 42, BRASS_D)
        outline(img)
        return img
    if kind == "pillar":
        img = blank(64, 80)
        for y in range(16, 68):
            for x in range(24, 40):
                put(img, x, y, STONE_D if x < 32 else STONE_L)
        for y in range(10, 18):
            for x in range(20, 44):
                put(img, x, y, STONE_L)
        for y in range(66, 74):
            for x in range(20, 44):
                put(img, x, y, STONE_M)
        put(img, 31, 36, CYAN)
        put(img, 32, 37, CYAN_D)
        outline(img)
        return img
    if kind == "monolith":
        img = blank(64, 88)
        for y in range(8, 72):
            for x in range(20, 44):
                put(img, x, y, STONE_D if x < 32 else STONE_L)
        for y in range(70, 82):
            for x in range(16, 48):
                put(img, x, y, STONE_M)
        for y in range(22, 52):
            put(img, 30, y, CYAN_D)
            put(img, 31, y, CYAN)
            put(img, 32, y, CYAN)
        put(img, 31, 28, WHITE)
        outline(img)
        return img
    # timber post
    img = blank(64, 72)
    for y in range(12, 66):
        for x in range(26, 38):
            put(img, x, y, WOOD_D if x < 32 else WOOD_L)
    outline(img)
    return img


LOOKS = {
    "pc": {"cloth": HOOD_L, "cloth_d": HOOD_D, "hood": True, "weapon": "", "armour": "medium_light"},
    "greeter": {"cloth": CREAM, "cloth_d": CREAM_D, "hair": WHITE, "hair_d": CREAM_D, "weapon": "staff", "beard": True},
    "dorm": {"cloth": WOOD_L, "cloth_d": WOOD_D, "weapon": ""},
    "yard": {"cloth": HOOD_L, "cloth_d": HOOD_D, "weapon": "sword", "shield": "shield", "armour": "medium"},
    "vendor": {"cloth": GOLD, "cloth_d": GOLD_D, "weapon": "", "pack": True},
    "innkeeper": {"cloth": CREAM_D, "cloth_d": WOOD_D, "weapon": "", "apron": True},
    "shrine": {"cloth": CREAM, "cloth_d": CREAM_D, "hood": True, "weapon": "staff"},
    "bandit_strength": {"cloth": RED, "cloth_d": RED_D, "hood": True, "weapon": "sword"},
    "bandit_defence": {"cloth": GOLD, "cloth_d": GOLD_D, "helm": True, "weapon": "sword", "shield": "shield", "armour": "medium"},
    "bandit_speed": {"cloth": GREEN, "cloth_d": GREEN_D, "weapon": "spear"},
    "mage": {"cloth": PURPLE, "cloth_d": PURPLE_D, "hood": True, "weapon": "staff"},
    "guard": {"cloth": GUN, "cloth_d": GUN_D, "helm": True, "weapon": "sword", "shield": "shield", "armour": "medium"},
}


def person(look, step=False, back=False, wound=0):
    img = blank(64, 80)
    cloth = look["cloth"]
    cloth_d = look["cloth_d"]
    # legs and boots
    leg_shift = 3 if step else 0
    for y in range(54, 72):
        for x in range(22, 30):
            put(img, x, y, LEG if x < 26 else LEG_L)
        for x in range(34, 42):
            put(img, x + leg_shift, y + (2 if step else 0), LEG if x < 38 else LEG_L)
    for x in range(20, 31):
        put(img, x, 72, OUT)
        put(img, x, 73, LEG)
        put(img, x, 74, LEG_L)
    for x in range(33, 44):
        put(img, x + leg_shift, 74 if step else 73, LEG)
    # torso and cloak
    for y in range(32, 56):
        width = 12 + (y - 32) // 4
        for x in range(32 - width, 32 + width):
            put(img, x, y, cloth_d if x < 32 else cloth)
    # belt
    for x in range(20, 44):
        put(img, x, 50, WOOD_D)
        put(img, x, 51, WOOD_M)
    put(img, 31, 50, BRASS_L)
    put(img, 32, 50, BRASS)
    # arms
    for y in range(34, 52):
        for x in range(16, 22):
            put(img, x, y, cloth_d)
        for x in range(42, 48):
            put(img, x, y, cloth)
    put(img, 18, 52, SKIN)
    put(img, 45, 52, SKIN)
    # head
    for y in range(12, 32):
        for x in range(22, 42):
            if ((x - 32) / 10) ** 2 + ((y - 22) / 10) ** 2 <= 1.05:
                put(img, x, y, SKIN if not back else look.get("hair", HAIR))
    if look.get("hood") or look.get("helm"):
        tone = cloth if look.get("hood") else GUN
        dark = cloth_d if look.get("hood") else GUN_D
        for y in range(8, 30):
            for x in range(20, 44):
                if ((x - 32) / 12) ** 2 + ((y - 18) / 11) ** 2 <= 1.0:
                    if back or y < 18 or x < 24 or x > 39:
                        put(img, x, y, dark if x < 32 else tone)
        if look.get("helm"):
            for x in range(24, 40):
                put(img, x, 20, GUN_D)
            put(img, 32, 12, STEEL)
    else:
        hair = look.get("hair", HAIR)
        hair_d = look.get("hair_d", HAIR)
        for y in range(8, 20):
            for x in range(22, 42):
                if ((x - 32) / 11) ** 2 + ((y - 14) / 8) ** 2 <= 1.0:
                    put(img, x, y, hair_d if x < 32 else hair)
        put(img, 24, 16, hair)
        put(img, 39, 15, hair)
    if not back:
        put(img, 27, 22, OUT)
        put(img, 28, 22, OUT)
        put(img, 35, 22, OUT)
        put(img, 36, 22, OUT)
        put(img, 28, 21, WHITE)
        put(img, 36, 21, WHITE)
        put(img, 31, 25, SKIN_D)
        put(img, 32, 26, SKIN_D)
        put(img, 30, 28, SKIN_D)
        put(img, 33, 28, SKIN_D)
        if look.get("beard"):
            for x, y in ((26, 28), (28, 30), (32, 31), (36, 30), (38, 28)):
                put(img, x, y, look.get("hair", WHITE))
    # clothing folds and armour
    put(img, 26, 38, cloth)
    put(img, 27, 40, cloth)
    put(img, 36, 42, cloth_d)
    if look.get("armour") in ("medium", "medium_light", "heavy", "light"):
        for y in range(34, 50):
            for x in range(22, 42):
                put(img, x, y, STEEL_D if x < 32 else STEEL)
        for x in range(22, 42):
            put(img, x, 34, BRASS_D)
            put(img, x, 49, BRASS)
        put(img, 31, 40, BRASS_L)
        put(img, 32, 41, BRASS)
    if look.get("apron") and not back:
        for y in range(40, 50):
            for x in range(26, 38):
                put(img, x, y, CREAM if x < 32 else CREAM_D)
    # weapon
    weapon = look.get("weapon", "")
    _draw_weapon(img, weapon)
    if look.get("shield", "none") not in ("", "none"):
        _draw_shield(img)
    if look.get("pack"):
        for y in range(34, 48):
            for x in range(12, 20):
                put(img, x, y, WOOD_D if x < 16 else WOOD_L)
    if wound >= 1:
        put(img, 36, 24, BLOOD)
        put(img, 37, 25, BLOOD)
        put(img, 38, 24, RED)
    if wound >= 2:
        for x in range(24, 34):
            put(img, x, 44, BANDAGE)
            put(img, x, 45, CREAM_D)
        put(img, 40, 36, BLOOD)
        put(img, 41, 37, BLOOD)
        put(img, 28, 60, BLOOD)
    outline(img)
    return img


def mirror(img):
    return [list(reversed(row)) for row in img]


def blit(dest, src, ox, oy):
    for y, row in enumerate(src):
        for x, color in enumerate(row):
            if color[3]:
                put(dest, ox + x, oy + y, color)


def pc_sheet():
    look = LOOKS["pc"]
    se = person(look)
    sw = mirror(se)
    nw = person(look, back=True)
    ne = mirror(nw)
    frames = [se, sw, nw, ne, person(look, True), mirror(person(look, True)), person(look, True, True), mirror(person(look, True, True))]
    img = blank(256, 160)
    for i, frame in enumerate(frames):
        blit(img, frame, (i % 4) * 64, (i // 4) * 80)
    return img


def beast(alpha=False):
    w = 96 if alpha else 64
    h = 96 if alpha else 80
    img = blank(w, h)
    ox = 16 if alpha else 0
    oy = 16 if alpha else 8
    for y in range(28 + oy, 52 + oy):
        for x in range(12 + ox, 44 + ox):
            if ((x - 28 - ox) / 16) ** 2 + ((y - 40 - oy) / 10) ** 2 <= 1:
                put(img, x, y, GREEN_D if x < 28 + ox else GREEN)
    for y in range(18 + oy, 34 + oy):
        for x in range(36 + ox, 54 + ox):
            if ((x - 44 - ox) / 9) ** 2 + ((y - 26 - oy) / 8) ** 2 <= 1:
                put(img, x, y, GREEN)
    for x in range(16 + ox, 42 + ox, 8):
        for y in range(50 + oy, 64 + oy):
            put(img, x, y, LEG)
            put(img, x + 1, y, LEG_L)
    put(img, 48 + ox, 24 + oy, CYAN)
    put(img, 47 + ox, 24 + oy, OUT)
    if alpha:
        put(img, 30 + ox, 40 + oy, CYAN)
        put(img, 31 + ox, 40 + oy, WHITE)
    outline(img)
    return img


def plant(kind, fill, dark):
    img = blank(64, 64)
    for y in range(36, 60):
        put(img, 31, y, GREEN_D)
        put(img, 32, y, GREEN)
    if kind in ("moss",):
        for y in range(44, 58):
            for x in range(16, 48):
                if ((x - 32) / 16) ** 2 + ((y - 52) / 6) ** 2 <= 1:
                    put(img, x, y, dark if x < 32 else fill)
    else:
        for y in range(16, 40):
            for x in range(16, 48):
                if ((x - 32) / 14) ** 2 + ((y - 28) / 10) ** 2 <= 1:
                    put(img, x, y, dark if x + y > 60 else fill)
        put(img, 30, 24, WHITE)
        put(img, 34, 26, GRASS_L)
    outline(img)
    return img


def png(path, img):
    h = len(img)
    w = len(img[0])
    raw = b"".join(b"\x00" + b"".join(bytes(px) for px in row) for row in img)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def variants(folder, stem, maker):
    png(folder / f"{stem}.png", maker(0))
    png(folder / f"{stem}_b.png", maker(1))
    png(folder / f"{stem}_c.png", maker(2))


def scale_fit(img, w=64, h=64):
    out = blank(w, h)
    for y in range(h):
        for x in range(w):
            out[y][x] = img[int(y * len(img) / h)][int(x * len(img[0]) / w)]
    return out


def main():
    tiles = ART / "tilesets"
    variants(tiles, "tile_stone", flagstone)
    variants(tiles, "tile_dirt", dirt)
    variants(tiles, "tile_grass", grass)
    variants(tiles, "tile_forest", forest)
    variants(tiles, "tile_yard", lambda v: yard(v))
    variants(tiles, "tile_cobble", cobble)
    variants(tiles, "tile_ruin", ruin)
    variants(tiles, "tile_water", water)
    variants(tiles, "tile_ford", ford)
    png(tiles / "tile_stone_edge.png", flagstone(1, True))
    png(tiles / "tile_cobble_edge.png", cobble(1, True))
    png(tiles / "tile_yard_edge.png", yard(1, True))
    png(tiles / "tile_wall.png", wall("stone"))
    png(tiles / "tile_wall_timber.png", wall("timber"))
    png(tiles / "tile_wall_ruin.png", wall("ruin"))
    png(tiles / "tile_wall_palisade.png", palisade())
    png(tiles / "tile_select.png", select())
    png(tiles / "shadow.png", shadow())
    png(tiles / "tile_dais.png", flagstone(1))
    png(tiles / "tile_vent.png", cobble(0))
    png(tiles / "tile_raised.png", flagstone(0))
    png(tiles / "prop_tree.png", tree())
    png(tiles / "prop_lamp.png", prop_box("lamp"))
    png(tiles / "prop_boiler.png", prop_box("boiler"))
    png(tiles / "prop_crate.png", prop_box("crate"))
    png(tiles / "prop_pillar.png", prop_box("pillar"))
    png(tiles / "prop_timber.png", prop_box("timber"))
    png(tiles / "prop_monolith.png", prop_box("monolith"))
    png(tiles / "prop_fissure.png", wall("ruin"))
    for kind in ("academy", "inn", "shop", "shrine", "forge"):
        png(tiles / f"building_{kind}.png", building(kind))
    png(ART / "characters" / "pc_hood.png", pc_sheet())
    png(ART / "portraits" / "pc_hood.png", person(LOOKS["pc"]))
    for role in ("greeter", "dorm", "yard", "vendor", "innkeeper", "shrine"):
        png(ART / "characters" / f"npc_{role}.png", person(LOOKS[role]))
    for role in ("bandit_strength", "bandit_defence", "bandit_speed", "mage", "guard"):
        png(ART / "mobs" / f"{role}.png", person(LOOKS[role]))
    png(ART / "mobs" / "beast.png", beast())
    png(ART / "mobs" / "alpha.png", beast(True))
    png(ART / "mobs" / "construct.png", prop_box("pillar"))
    png(ART / "mobs" / "dummy.png", prop_box("timber"))
    png(ART / "mobs" / "mantis.png", beast())
    png(ART / "mobs" / "stag.png", beast())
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
        png(ART / "props" / name, plant(kind, fill, dark))
    png(ART / "overworld" / "node_academy.png", scale_fit(building("academy")))
    png(ART / "overworld" / "node_hamlet.png", scale_fit(building("forge")))
    png(ART / "overworld" / "node_ford.png", scale_fit(prop_box("timber")))
    png(ART / "overworld" / "node_ruins.png", scale_fit(prop_box("pillar")))
    png(ART / "overworld" / "node_verdant.png", scale_fit(prop_box("monolith")))
    png(ART / "characters" / "gear_sword.png", gear_overlay("sword"))
    png(ART / "characters" / "gear_dagger.png", gear_overlay("dagger"))
    png(ART / "characters" / "gear_spear.png", gear_overlay("spear"))
    png(ART / "characters" / "gear_staff.png", gear_overlay("staff"))
    png(ART / "characters" / "gear_shield.png", gear_overlay("shield"))
    png(ART / "characters" / "wound_cut.png", wound_overlay(1))
    png(ART / "characters" / "wound_bad.png", wound_overlay(2))
    print("fidelity art written")


def _draw_weapon(img, weapon):
    if weapon == "sword":
        for y in range(16, 60):
            for x in range(49, 53):
                put(img, x, y, STEEL if x < 51 else STEEL_D)
        for x in range(46, 56):
            put(img, x, 46, BRASS_L if x < 51 else BRASS)
            put(img, x, 47, BRASS)
        for y in range(48, 56):
            put(img, 50, y, WOOD_D)
            put(img, 51, y, WOOD_M)
        put(img, 50, 14, WHITE)
        put(img, 51, 15, STEEL)
    elif weapon == "dagger":
        for y in range(34, 56):
            for x in range(49, 53):
                put(img, x, y, STEEL if x < 51 else STEEL_D)
        for x in range(47, 55):
            put(img, x, 48, BRASS)
        put(img, 50, 32, WHITE)
    elif weapon == "spear":
        for y in range(8, 74):
            put(img, 49, y, WOOD_L)
            put(img, 50, y, WOOD_M)
            put(img, 51, y, WOOD_D)
        for y in range(2, 10):
            put(img, 49, y, STEEL)
            put(img, 50, y, WHITE)
            put(img, 51, y, STEEL_D)
    elif weapon == "staff":
        for y in range(6, 74):
            put(img, 49, y, WOOD_L)
            put(img, 50, y, WOOD_M)
            put(img, 51, y, WOOD_D)
        for y in range(2, 8):
            for x in range(47, 54):
                put(img, x, y, CYAN if x < 51 else CYAN_D)
        put(img, 50, 3, WHITE)


def _draw_shield(img):
    for y in range(32, 60):
        for x in range(2, 20):
            put(img, x, y, BRASS if y < 46 else BRASS_D)
    for y in range(32, 60):
        put(img, 2, y, BRASS_L)
        put(img, 19, y, WOOD_D)
    for x in range(2, 20):
        put(img, x, 32, BRASS_L)
        put(img, x, 59, WOOD_D)
    put(img, 10, 44, CYAN)
    put(img, 11, 44, CYAN_D)
    put(img, 10, 43, BRASS_L)


def gear_overlay(kind):
    img = blank(64, 80)
    if kind == "shield":
        _draw_shield(img)
    else:
        _draw_weapon(img, kind)
    outline(img)
    return img


def wound_overlay(level):
    img = blank(64, 80)
    # Cheek cut and a short blood trail, sized to read on the 64x80 figure.
    for x, y in ((34, 22), (35, 23), (36, 24), (37, 25), (38, 26), (36, 23), (37, 24)):
        put(img, x, y, BLOOD)
    put(img, 35, 22, RED)
    put(img, 38, 27, RED_D)
    put(img, 37, 28, BLOOD)
    if level >= 2:
        for y in range(42, 48):
            for x in range(22, 40):
                put(img, x, y, BANDAGE if y < 46 else CREAM_D)
        put(img, 24, 44, RED)
        put(img, 36, 45, RED_D)
        for x, y in ((40, 34), (41, 36), (42, 38), (28, 58), (29, 60), (30, 62)):
            put(img, x, y, BLOOD)
        put(img, 41, 35, RED)
    outline(img)
    return img


if __name__ == "__main__":
    main()
