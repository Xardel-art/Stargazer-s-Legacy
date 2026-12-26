#!/usr/bin/env python3
"""Seamless Aquarius terrain, decals, and canal-curb pieces.

These textures are sampled in world/tile space by AquariusTerrain. They stay
low-contrast so characters, props, and the combat grid remain readable.
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "art" / "aquarius" / "terrain"


def write_png(path: Path, img) -> None:
    height = len(img)
    width = len(img[0])
    raw = b"".join(b"\x00" + b"".join(bytes(px) for px in row) for row in img)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def blank(w, h, color=(0, 0, 0, 0)):
    return [[color for _ in range(w)] for _ in range(h)]


def hash2(x, y, salt):
    return (x * 374761393 + y * 668265263 + salt * 1274126177) & 0xFFFFFFFF


def fade(t):
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def value_noise(x, y, period, salt):
    x0 = int(math.floor(x)) % period
    y0 = int(math.floor(y)) % period
    x1 = (x0 + 1) % period
    y1 = (y0 + 1) % period
    tx = fade(x - math.floor(x))
    ty = fade(y - math.floor(y))
    def v(ix, iy):
        return (hash2(ix, iy, salt) & 1023) / 1023.0
    return lerp(lerp(v(x0, y0), v(x1, y0), tx), lerp(v(x0, y1), v(x1, y1), tx), ty)


def fbm(x, y, period, salt, octaves=4):
    total = 0.0
    amp = 0.5
    freq = 1.0
    norm = 0.0
    for i in range(octaves):
        total += value_noise(x * freq, y * freq, max(2, int(period * freq)), salt + i * 19) * amp
        norm += amp
        amp *= 0.5
        freq *= 2.0
    return total / norm


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def toroidal_fbm(px, py, size, salt, octaves=4):
    total = 0.0
    amp = 0.5
    freq = 1.0
    norm = 0.0
    for i in range(octaves):
        period = max(2, int(4 * freq))
        total += value_noise(px / size * period, py / size * period, period, salt + i * 19) * amp
        norm += amp
        amp *= 0.5
        freq *= 2.0
    return total / norm


def grass_tex(size=64):
    img = blank(size, size)
    dark = (0x4A, 0x62, 0x2C, 255)
    mid = (0x5C, 0x76, 0x36, 255)
    light = (0x6E, 0x86, 0x42, 255)
    moss = (0x52, 0x6C, 0x34, 255)
    for y in range(size):
        for x in range(size):
            n = toroidal_fbm(x, y, size, 11)
            n2 = toroidal_fbm(x, y, size, 23, 3)
            tone = mix(dark, light, n)
            tone = mix(tone, mid, 0.35)
            if n2 > 0.62:
                tone = mix(tone, moss, 0.28)
            img[y][x] = tone
    return img


def dirt_tex(size=64):
    img = blank(size, size)
    dark = (0x8A, 0x68, 0x3E, 255)
    mid = (0xA8, 0x84, 0x52, 255)
    light = (0xC0, 0x9C, 0x66, 255)
    for y in range(size):
        for x in range(size):
            n = toroidal_fbm(x, y, size, 31)
            n2 = toroidal_fbm(x, y, size, 41, 3)
            tone = mix(dark, light, n)
            tone = mix(tone, mid, 0.4)
            if n2 < 0.32:
                tone = mix(tone, dark, 0.22)
            img[y][x] = tone
    return img


def flagstone_tex(size=64):
    img = blank(size, size)
    base = (0xA8, 0x96, 0x74, 255)
    mortar = (0x8E, 0x7E, 0x60, 255)
    stones = [
        (0xB2, 0xA0, 0x7C, 255),
        (0xA6, 0x94, 0x72, 255),
        (0xB8, 0xA6, 0x82, 255),
        (0x9E, 0x8C, 0x6A, 255),
    ]
    for y in range(size):
        for x in range(size):
            n = toroidal_fbm(x, y, size, 50)
            img[y][x] = mix(base, stones[int(n * 3.99) % 4], 0.35)
    # Soft irregular slabs. Mortar stays close in value so the plaza reads calm.
    seams = [
        [(0, 18), (14, 16), (28, 19), (44, 15), (63, 18)],
        [(0, 40), (18, 38), (34, 42), (50, 37), (63, 41)],
        [(16, 0), (18, 16), (15, 38), (17, 63)],
        [(42, 0), (40, 18), (44, 40), (41, 63)],
    ]
    for seam in seams:
        for i in range(len(seam) - 1):
            x0, y0 = seam[i]
            x1, y1 = seam[i + 1]
            steps = max(abs(x1 - x0), abs(y1 - y0), 1)
            for s in range(steps + 1):
                x = int(round(x0 + (x1 - x0) * s / steps)) % size
                y = int(round(y0 + (y1 - y0) * s / steps)) % size
                img[y][x] = mix(img[y][x], mortar, 0.45)
    return img


def silt_tex(size=64):
    img = blank(size, size)
    wet = (0x5A, 0x4C, 0x32, 255)
    mud = (0x6A, 0x58, 0x38, 255)
    moss = (0x4A, 0x62, 0x34, 255)
    damp = (0x4E, 0x58, 0x40, 255)
    for y in range(size):
        for x in range(size):
            n = toroidal_fbm(x, y, size, 61)
            n2 = toroidal_fbm(x, y, size, 71, 3)
            tone = mix(wet, mud, n)
            if n2 > 0.58:
                tone = mix(tone, moss, 0.4)
            elif n2 < 0.34:
                tone = mix(tone, damp, 0.3)
            img[y][x] = tone
    return img


def water_tex(size=64):
    img = blank(size, size)
    deep = (0x1E, 0x5A, 0x58, 255)
    mid = (0x2A, 0x6C, 0x66, 255)
    light = (0x3E, 0x82, 0x76, 255)
    for y in range(size):
        for x in range(size):
            n = fbm(x / 12.0, y / 7.0, 8, 81)
            wave = 0.5 + 0.5 * math.sin((x * 0.35 + y * 0.18) + n * 4.0)
            tone = mix(deep, light, n * 0.65 + wave * 0.2)
            img[y][x] = mix(tone, mid, 0.35)
    return img


def plank_tex(size=64):
    img = blank(size, size)
    dark = (0x5A, 0x3C, 0x22, 255)
    mid = (0x74, 0x50, 0x2C, 255)
    light = (0x8A, 0x62, 0x36, 255)
    gap = (0x3A, 0x26, 0x14, 255)
    for y in range(size):
        board = y // 8
        for x in range(size):
            if y % 8 == 0:
                img[y][x] = gap
                continue
            n = fbm(x / 10.0, board * 1.7, 8, 90 + board)
            tone = mix(dark, light, n)
            if y % 8 == 1:
                tone = mix(tone, light, 0.25)
            img[y][x] = mix(tone, mid, 0.3)
    return img


def curb_tex(size=64):
    img = blank(size, size)
    mortar = (0x5A, 0x4E, 0x3C, 255)
    stones = [
        (0x9C, 0x86, 0x62, 255),
        (0x8A, 0x76, 0x54, 255),
        (0xA8, 0x90, 0x6A, 255),
        (0x7E, 0x6C, 0x4C, 255),
    ]
    for y in range(size):
        for x in range(size):
            img[y][x] = mortar
    for row in range(3):
        y0 = row * 22
        shift = 12 if row % 2 else 0
        for col in range(3):
            x0 = (col * 24 + shift) % size
            tone = stones[(row + col) % 4]
            hi = mix(tone, (0xC8, 0xB4, 0x86, 255), 0.22)
            lo = mix(tone, mortar, 0.28)
            for y in range(y0 + 1, min(size, y0 + 21)):
                for x in range(x0 + 1, x0 + 23):
                    px = x % size
                    py = y % size
                    img[py][px] = hi if y <= y0 + 2 else (lo if y >= y0 + 18 else tone)
    return img


def put(img, x, y, color):
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        img[y][x] = color


def tuft_decal():
    img = blank(16, 12)
    dark = (0x3A, 0x4E, 0x22, 255)
    mid = (0x5A, 0x74, 0x34, 255)
    light = (0x7A, 0x92, 0x44, 255)
    for x, h in ((3, 6), (6, 9), (9, 7), (12, 5)):
        for i in range(h):
            put(img, x, 10 - i, mid if i < h - 2 else light)
            put(img, x - 1, 10 - i, dark)
            put(img, x + 1, 11 - i, mid)
    return img


def clover_decal():
    img = blank(14, 10)
    leaf = (0x5C, 0x7C, 0x34, 255)
    bloom = (0xD0, 0xC0, 0x78, 255)
    for x, y in ((4, 6), (7, 5), (10, 6), (6, 7), (8, 7)):
        put(img, x, y, leaf)
        put(img, x + 1, y, leaf)
        put(img, x, y - 1, leaf)
    put(img, 7, 3, bloom)
    put(img, 8, 3, bloom)
    return img


def pebble_decal():
    img = blank(18, 10)
    stones = [
        (3, 6, (0xA8, 0x92, 0x68, 255), (0x6E, 0x5C, 0x40, 255)),
        (8, 5, (0xB4, 0x9C, 0x72, 255), (0x74, 0x60, 0x44, 255)),
        (13, 6, (0x9A, 0x84, 0x5C, 255), (0x64, 0x52, 0x38, 255)),
        (6, 7, (0x8E, 0x7A, 0x54, 255), (0x5A, 0x4A, 0x32, 255)),
    ]
    for x, y, hi, lo in stones:
        put(img, x, y, hi)
        put(img, x + 1, y, lo)
        put(img, x, y + 1, lo)
        put(img, x + 1, y + 1, lo)
        put(img, x + 2, y, lo)
    return img


def leaf_decal():
    img = blank(12, 8)
    cols = [(0x6A, 0x7A, 0x32, 255), (0x8A, 0x78, 0x38, 255), (0x5A, 0x68, 0x2C, 255)]
    for i, (x, y) in enumerate(((2, 4), (6, 3), (8, 5), (4, 5))):
        put(img, x, y, cols[i % 3])
        put(img, x + 1, y, cols[(i + 1) % 3])
        put(img, x, y + 1, cols[(i + 2) % 3])
    return img


def crack_decal():
    img = blank(20, 10)
    crack = (0x6A, 0x5A, 0x42, 255)
    for x, y in ((2, 5), (4, 5), (6, 4), (8, 4), (10, 5), (12, 6), (14, 6), (16, 5)):
        put(img, x, y, crack)
        put(img, x, y + 1, (0x7A, 0x68, 0x4C, 255))
    return img


def puddle_decal(w, h, salt):
    img = blank(w, h)
    deep = (0x3A, 0x52, 0x4E, 150)
    mid = (0x4A, 0x62, 0x5A, 130)
    rim = (0x6A, 0x68, 0x4C, 90)
    sky = (0xB4, 0xC0, 0xB4, 110)
    cx = w * 0.48
    cy = h * 0.55
    for y in range(h):
        for x in range(w):
            nx = (x - cx) / (w * 0.40)
            ny = (y - cy) / (h * 0.36)
            wobble = 0.22 * math.sin(x * 0.27 + salt) + 0.16 * math.cos(y * 0.51 + salt * 0.7)
            lobe = 0.18 * math.sin((x + y) * 0.19 + salt)
            d = nx * nx * (1.0 + 0.25 * math.sin(salt)) + ny * ny + wobble + lobe
            if d > 1.08:
                continue
            if d > 0.80:
                img[y][x] = rim
            elif d > 0.34:
                img[y][x] = mid
            else:
                img[y][x] = deep
    put(img, int(cx - 4), int(cy - 2), sky)
    put(img, int(cx - 3), int(cy - 2), sky)
    put(img, int(cx + 3), int(cy), (0x86, 0x9C, 0x90, 120))
    return img


def curb_lip(flip=False):
    img = blank(64, 32)
    mortar = (0x5A, 0x4E, 0x3C, 255)
    stones = [
        (0x9C, 0x86, 0x62, 255),
        (0x8A, 0x76, 0x54, 255),
        (0xA8, 0x90, 0x6A, 255),
    ]
    for i in range(64):
        y0 = 10 + (i // 2 if not flip else (63 - i) // 2)
        tone = stones[(i // 8) % 3]
        hi = mix(tone, (0xC8, 0xB4, 0x86, 255), 0.22)
        for t in range(5):
            y = y0 + t
            if 0 <= y < 28:
                img[y][i] = hi if t < 2 else (mortar if t > 3 else tone)
        if y0 + 5 < 28:
            img[y0 + 5][i] = (0x2E, 0x3C, 0x38, 140)
    return img


def main() -> None:
    textures = {
        "grass.png": grass_tex(),
        "dirt.png": dirt_tex(),
        "flagstone.png": flagstone_tex(),
        "silt.png": silt_tex(),
        "water.png": water_tex(),
        "planks.png": plank_tex(),
        "curb.png": curb_tex(),
        "decal_tuft.png": tuft_decal(),
        "decal_clover.png": clover_decal(),
        "decal_pebbles.png": pebble_decal(),
        "decal_leaves.png": leaf_decal(),
        "decal_crack.png": crack_decal(),
        "decal_puddle.png": puddle_decal(56, 28, 3),
        "decal_puddle_b.png": puddle_decal(72, 32, 9),
        "decal_puddle_c.png": puddle_decal(44, 22, 15),
        "curb_lip_se.png": curb_lip(False),
        "curb_lip_sw.png": curb_lip(True),
    }
    for name, img in textures.items():
        write_png(OUT / name, img)
        print("wrote", name)


if __name__ == "__main__":
    main()
