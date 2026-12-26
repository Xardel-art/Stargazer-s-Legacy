#!/usr/bin/env python3
"""Lived-in 64x32 Aquarius ground variants.

Starts from the existing painterly cobble, grass, dirt, and plank tiles and
stamps subtle wear, moss, pebbles, ruts, and rainwater so the 70/30 palette
stays intact. Ground stays outline-free and readable under sprites.
"""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TILES = ROOT / "assets" / "art" / "aquarius" / "tiles"

MOSS_L = (0x6E, 0x8A, 0x3B, 255)
MOSS_M = (0x51, 0x66, 0x2C, 255)
MOSS_D = (0x3A, 0x46, 0x1E, 255)
GRASS_L = (0x96, 0xA8, 0x46, 255)
GRASS_M = (0x60, 0x78, 0x34, 255)
DIRT_L = (0xB0, 0x96, 0x6E, 255)
DIRT_M = (0x92, 0x78, 0x54, 255)
DIRT_D = (0x5C, 0x42, 0x28, 255)
DIRT_P = (0x4A, 0x34, 0x1E, 255)
STONE_L = (0xC9, 0xA2, 0x6D, 255)
STONE_M = (0xA8, 0x92, 0x60, 255)
STONE_D = (0x71, 0x5D, 0x3E, 255)
PEBBLE = (0x84, 0x70, 0x46, 255)
CRACK = (0x4F, 0x41, 0x28, 255)
PUDDLE_D = (0x3A, 0x5A, 0x58, 255)
PUDDLE_M = (0x4E, 0x72, 0x6C, 255)
PUDDLE_L = (0x7A, 0x96, 0x8C, 255)
SKY = (0xC4, 0xD0, 0xC8, 255)
CLOVER = (0x6A, 0x8C, 0x3A, 255)
BLOOM = (0xD8, 0xC8, 0x78, 255)
BLOOM_D = (0xB0, 0x78, 0x58, 255)
MUD = (0x5A, 0x48, 0x30, 255)
WET = (0x4A, 0x3C, 0x28, 255)


def read_png(path: Path):
    data = path.read_bytes()
    pos = 8
    ident = b""
    width = height = 0
    while pos < len(data):
        size = struct.unpack(">I", data[pos : pos + 4])[0]
        tag = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + size]
        pos += 12 + size
        if tag == b"IHDR":
            width, height = struct.unpack(">II", chunk[:8])
        elif tag == b"IDAT":
            ident += chunk
        elif tag == b"IEND":
            break
    raw = zlib.decompress(ident)
    bpp = 4
    stride = width * bpp
    rows = []
    cursor = 0
    prev = bytearray(stride)
    for _y in range(height):
        filt = raw[cursor]
        cursor += 1
        row = bytearray(raw[cursor : cursor + stride])
        cursor += stride
        if filt == 1:
            for x in range(stride):
                left = row[x - bpp] if x >= bpp else 0
                row[x] = (row[x] + left) & 255
        elif filt == 2:
            for x in range(stride):
                row[x] = (row[x] + prev[x]) & 255
        elif filt == 3:
            for x in range(stride):
                left = row[x - bpp] if x >= bpp else 0
                row[x] = (row[x] + ((left + prev[x]) // 2)) & 255
        elif filt == 4:
            for x in range(stride):
                a = row[x - bpp] if x >= bpp else 0
                b = prev[x]
                c = prev[x - bpp] if x >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                row[x] = (row[x] + pr) & 255
        elif filt != 0:
            raise ValueError(f"unsupported PNG filter {filt} in {path}")
        rows.append(row)
        prev = row
    img = []
    for row in rows:
        img.append([tuple(row[x * 4 : x * 4 + 4]) for x in range(width)])
    return img


def write_png(path: Path, img) -> None:
    height = len(img)
    width = len(img[0])
    raw = b"".join(b"\x00" + b"".join(bytes(px) for px in row) for row in img)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def clone(img):
    return [row[:] for row in img]


def inside(img, x, y) -> bool:
    return 0 <= y < len(img) and 0 <= x < len(img[0]) and img[y][x][3] > 0


def put(img, x, y, color) -> None:
    if inside(img, x, y):
        img[y][x] = color


def mix(a, b, t: float):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def hash2(x: int, y: int, salt: int) -> int:
    return (x * 374761393 + y * 668265263 + salt * 1274126177) & 0xFFFFFFFF


def tint_all(img, color, amount: float):
    out = clone(img)
    for y, row in enumerate(out):
        for x, px in enumerate(row):
            if px[3]:
                out[y][x] = mix(px, color, amount)
    return out


def stamp_disc(img, cx, cy, rx, ry, color, amount=0.55):
    for y in range(cy - ry - 1, cy + ry + 2):
        for x in range(cx - rx - 1, cx + rx + 2):
            if not inside(img, x, y):
                continue
            nx = (x - cx) / max(rx, 1)
            ny = (y - cy) / max(ry, 1)
            if nx * nx + ny * ny <= 1.05:
                img[y][x] = mix(img[y][x], color, amount)


def stamp_pebble(img, x, y, light=STONE_L, mid=STONE_M, dark=STONE_D):
    put(img, x, y, mid)
    put(img, x + 1, y, dark)
    put(img, x + 2, y, dark)
    put(img, x, y - 1, light)
    put(img, x + 1, y - 1, mid)
    put(img, x - 1, y, mid)
    put(img, x, y + 1, dark)


def stamp_tuft(img, x, y, light=GRASS_L, mid=GRASS_M, dark=MOSS_D):
    put(img, x, y, dark)
    put(img, x, y - 1, mid)
    put(img, x, y - 2, light)
    put(img, x - 1, y - 1, mid)
    put(img, x + 1, y - 1, dark)


def stamp_crack(img, points):
    for i, (x, y) in enumerate(points):
        put(img, x, y, CRACK)
        put(img, x, y + 1, STONE_D)
        if i % 2 == 0:
            put(img, x + 1, y, STONE_D)


def stamp_puddle(img, cx, cy, rx, ry, muddy=False):
    deep = MUD if muddy else PUDDLE_D
    mid = WET if muddy else PUDDLE_M
    rim = DIRT_D if muddy else PUDDLE_L
    for y in range(cy - ry - 1, cy + ry + 2):
        for x in range(cx - rx - 1, cx + rx + 2):
            if not inside(img, x, y):
                continue
            nx = (x - cx) / max(rx, 1)
            ny = (y - cy) / max(ry, 1)
            d = nx * nx + ny * ny
            if d > 1.08:
                continue
            if d > 0.78:
                img[y][x] = mix(img[y][x], rim, 0.55)
            elif d > 0.28:
                img[y][x] = mix(img[y][x], mid, 0.74)
            else:
                img[y][x] = mix(img[y][x], deep, 0.82)
    put(img, cx - 1, cy - 1, SKY)
    put(img, cx, cy - 1, PUDDLE_L)
    put(img, cx + 1, cy, PUDDLE_L)


def cobble_worn(base, variant=0):
    img = tint_all(base, STONE_L, 0.10 + 0.03 * variant)
    stamp_disc(img, 30 + variant, 16, 10, 5, STONE_L, 0.22)
    stamp_disc(img, 22, 18 - variant, 6, 3, STONE_M, 0.16)
    for x, y in ((18, 14), (36, 17), (28, 20), (40, 13)):
        put(img, x + variant, y, STONE_L)
    return img


def cobble_cracked(base, variant=0):
    img = clone(base)
    stamp_crack(img, [(16 + variant, 12), (18 + variant, 13), (20 + variant, 14), (21 + variant, 16), (23 + variant, 17)])
    stamp_crack(img, [(34, 15 + variant), (36, 16 + variant), (38, 16 + variant), (40, 18 + variant)])
    stamp_disc(img, 26, 18, 3, 2, STONE_D, 0.18)
    return img


def cobble_moss(base, variant=0):
    img = clone(base)
    spots = [(14, 18), (20, 21), (28, 12), (36, 20), (44, 15), (24, 16), (40, 18)]
    for i, (x, y) in enumerate(spots):
        px = x + ((variant + i) % 3) - 1
        py = y + ((variant + i) % 2)
        if not inside(img, px, py):
            continue
        put(img, px, py, MOSS_M)
        put(img, px + 1, py, MOSS_D)
        put(img, px, py - 1, MOSS_L)
        put(img, px + 1, py - 1, MOSS_M)
        put(img, px - 1, py, MOSS_D)
        if i % 2 == 0:
            put(img, px + 2, py, MOSS_D)
            put(img, px, py + 1, MOSS_M)
    return img


def cobble_pebbles(base, variant=0):
    img = clone(base)
    for i, (x, y) in enumerate(((16, 14), (24, 19), (33, 12), (41, 17), (29, 21), (20, 16))):
        stamp_pebble(img, x + ((variant + i) % 3) - 1, y + (i % 2))
    return img


def cobble_puddle(base, variant=0):
    img = clone(base)
    stamp_puddle(img, 28 + variant, 17, 8, 4, muddy=False)
    stamp_pebble(img, 18, 15)
    put(img, 40, 18, MOSS_D)
    return img


def grass_shift(base, variant=0):
    img = clone(base)
    tone = GRASS_L if variant % 2 == 0 else MOSS_M
    return tint_all(img, tone, 0.06 + 0.02 * variant)


def grass_dirt(base, variant=0):
    img = clone(base)
    stamp_disc(img, 26 + variant, 16, 13, 6, DIRT_M, 0.68)
    stamp_disc(img, 38, 18 - variant, 8, 4, DIRT_L, 0.55)
    stamp_disc(img, 20, 19, 5, 3, DIRT_D, 0.28)
    stamp_tuft(img, 14, 17)
    stamp_tuft(img, 46, 14)
    return img


def grass_clover(base, variant=0):
    img = clone(base)
    spots = [(18, 14), (26, 18), (34, 13), (42, 17), (22, 20), (38, 19)]
    for i, (x, y) in enumerate(spots):
        px = x + ((variant + i) % 3) - 1
        put(img, px, y, CLOVER)
        put(img, px + 1, y, MOSS_M)
        put(img, px - 1, y, GRASS_M)
        put(img, px, y - 1, GRASS_L)
        put(img, px + 1, y - 1, CLOVER)
        if i % 2 == variant % 2:
            put(img, px, y - 2, BLOOM if i % 3 else BLOOM_D)
            put(img, px + 1, y - 2, BLOOM_D if i % 3 else BLOOM)
    return img


def grass_rocks(base, variant=0):
    img = clone(base)
    stamp_pebble(img, 20 + variant, 16, STONE_L, STONE_M, STONE_D)
    stamp_pebble(img, 21 + variant, 17, STONE_M, STONE_D, CRACK)
    stamp_pebble(img, 34, 18 - variant)
    stamp_pebble(img, 35, 19 - variant, STONE_L, PEBBLE, STONE_D)
    stamp_pebble(img, 42, 14 + variant, PEBBLE, STONE_D, CRACK)
    put(img, 28, 20, PEBBLE)
    put(img, 29, 20, STONE_D)
    put(img, 30, 20, STONE_M)
    return img


def grass_moss(base, variant=0):
    img = clone(base)
    stamp_pebble(img, 22, 17 + variant, MOSS_L, STONE_M, STONE_D)
    stamp_pebble(img, 36 + variant, 15, MOSS_M, STONE_D, CRACK)
    for x, y in ((20, 18), (24, 16), (34, 16), (38, 15), (30, 19)):
        put(img, x + variant, y, MOSS_M)
        put(img, x + variant, y - 1, MOSS_L)
    return img


def grass_mud(base, variant=0):
    img = tint_all(base, MUD, 0.18)
    stamp_disc(img, 24, 18, 10, 5, MUD, 0.52)
    stamp_puddle(img, 34 + variant, 16, 7, 3, muddy=True)
    stamp_tuft(img, 16, 15, MOSS_L, MOSS_M, MOSS_D)
    stamp_pebble(img, 20, 19, MOSS_L, STONE_M, STONE_D)
    return img


def dirt_shift(base, variant=0):
    img = clone(base)
    tone = DIRT_L if variant % 2 == 0 else DIRT_D
    return tint_all(img, tone, 0.07)


def dirt_ruts(base, variant=0):
    img = clone(base)
    for y in range(8, 25):
        wobble = ((y + variant) // 3) % 2
        for dx in (0, 1, 2):
            put(img, 23 + wobble + dx, y, DIRT_D if dx != 1 else DIRT_P)
            put(img, 35 - wobble + dx, y, DIRT_P if dx != 1 else DIRT_D)
        if y % 3 == 0:
            put(img, 24 + wobble, y, DIRT_M)
            put(img, 36 - wobble, y, DIRT_D)
    stamp_pebble(img, 18, 14 + variant)
    stamp_pebble(img, 44, 18)
    return img


def dirt_path(base, variant=0):
    img = clone(base)
    stamp_disc(img, 32, 16, 12, 5, DIRT_L, 0.28)
    stamp_disc(img, 28 + variant, 17, 7, 3, DIRT_M, 0.18)
    for x, y in ((20, 15), (40, 18), (30, 20)):
        put(img, x, y, DIRT_D)
    return img


def dirt_gravel(base, variant=0):
    img = clone(base)
    for i, (x, y) in enumerate(((16, 13), (22, 18), (28, 12), (34, 19), (40, 15), (46, 17), (26, 21), (38, 11))):
        stamp_pebble(img, x + ((variant + i) % 2), y, STONE_L, PEBBLE, STONE_D)
    return img


def dirt_tufts(base, variant=0):
    img = clone(base)
    for x, y in ((12, 16), (14, 20), (48, 15), (46, 19), (18, 12), (42, 21), (16, 18), (44, 13)):
        stamp_tuft(img, x + variant % 2, y)
        stamp_tuft(img, x + 2, y + 1)
    stamp_disc(img, 32, 16, 8, 4, DIRT_L, 0.16)
    return img


def dirt_puddle(base, variant=0):
    img = clone(base)
    stamp_puddle(img, 30 + variant, 17, 7, 3, muddy=True)
    stamp_tuft(img, 18, 15)
    stamp_pebble(img, 42, 18)
    return img


def plank_worn(base, variant=0):
    img = tint_all(base, (0x8A, 0x64, 0x38, 255), 0.08)
    stamp_disc(img, 30, 16 + variant, 10, 4, (0x7A, 0x56, 0x30, 255), 0.18)
    put(img, 22, 15, CRACK)
    put(img, 23, 16, CRACK)
    put(img, 38, 17, STONE_D)
    return img


def plank_wet(base, variant=0):
    img = clone(base)
    stamp_puddle(img, 28 + variant, 16, 7, 3, muddy=False)
    put(img, 18, 18, MOSS_D)
    put(img, 19, 18, MOSS_M)
    return img


def main() -> None:
    cobble = read_png(TILES / "tile_cobble.png")
    cobble_v2 = read_png(TILES / "tile_cobble_v2.png")
    grass = read_png(TILES / "tile_grass.png")
    grass_v2 = read_png(TILES / "tile_grass_v2.png")
    dirt = read_png(TILES / "tile_dirt.png")
    dirt_v2 = read_png(TILES / "tile_dirt_v2.png")
    planks = read_png(TILES / "tile_planks.png")

    outputs = {
        "tile_cobble_v3.png": cobble_worn(cobble, 0),
        "tile_cobble_v4.png": cobble_pebbles(cobble_v2, 1),
        "tile_cobble_worn.png": cobble_worn(cobble_v2, 1),
        "tile_cobble_cracked.png": cobble_cracked(cobble, 0),
        "tile_cobble_moss.png": cobble_moss(cobble_v2, 0),
        "tile_cobble_pebbles.png": cobble_pebbles(cobble, 0),
        "tile_cobble_puddle.png": cobble_puddle(cobble, 0),
        "tile_cobble_puddle_v2.png": cobble_puddle(cobble_v2, 1),
        "tile_grass_v3.png": grass_shift(grass, 0),
        "tile_grass_v4.png": grass_shift(grass_v2, 1),
        "tile_grass_dirt.png": grass_dirt(grass, 0),
        "tile_grass_clover.png": grass_clover(grass_v2, 0),
        "tile_grass_rocks.png": grass_rocks(grass, 1),
        "tile_grass_moss.png": grass_moss(grass_v2, 0),
        "tile_grass_mud.png": grass_mud(grass, 0),
        "tile_dirt_v3.png": dirt_shift(dirt, 0),
        "tile_dirt_v4.png": dirt_shift(dirt_v2, 1),
        "tile_dirt_ruts.png": dirt_ruts(dirt, 0),
        "tile_dirt_path.png": dirt_path(dirt_v2, 0),
        "tile_dirt_gravel.png": dirt_gravel(dirt, 1),
        "tile_dirt_tufts.png": dirt_tufts(dirt_v2, 0),
        "tile_dirt_puddle.png": dirt_puddle(dirt, 0),
        "tile_planks_worn.png": plank_worn(planks, 0),
        "tile_planks_wet.png": plank_wet(planks, 1),
    }
    for name, img in outputs.items():
        write_png(TILES / name, img)
        print("wrote", name)


if __name__ == "__main__":
    main()
