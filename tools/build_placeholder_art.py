#!/usr/bin/env python3
"""Placeholder 70/30 pixel art for the Milestone 1 dummy room. Nearest-neighbour, no blur."""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = (0x1D, 0x17, 0x15, 255)
STONE_D = (0x3A, 0x3E, 0x48, 255)
STONE_L = (0x6C, 0x72, 0x80, 255)
DIRT_D = (0x4A, 0x34, 0x24, 255)
DIRT_L = (0x7A, 0x56, 0x3A, 255)
WOOD_D = (0x46, 0x2A, 0x1C, 255)
WOOD_L = (0x82, 0x52, 0x30, 255)
BRASS_D = (0x7A, 0x5A, 0x28, 255)
BRASS_L = (0xD6, 0xAA, 0x5A, 255)
CYAN = (0x3E, 0xC8, 0xE0, 255)
CYAN_D = (0x14, 0x6E, 0x82, 255)
HOOD_D = (0x24, 0x38, 0x68, 255)
HOOD_L = (0x4E, 0x70, 0xBA, 255)
SKIN = (0xE0, 0xC0, 0xA0, 255)
SKIN_D = (0x96, 0x6C, 0x4E, 255)
LEG_D = (0x24, 0x1E, 0x1A, 255)
LEG_L = (0x48, 0x3C, 0x32, 255)
STEEL = (0xC6, 0xCA, 0xD2, 255)


def blank(w: int, h: int):
    return [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]


def put(img, x: int, y: int, color) -> None:
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        img[y][x] = color


def rect(x: int, y: int, w: int, h: int) -> set:
    return {(xx, yy) for yy in range(y, y + h) for xx in range(x, x + w)}


def blit(dest, src, ox: int, oy: int) -> None:
    for y, row in enumerate(src):
        for x, color in enumerate(row):
            if color[3]:
                put(dest, ox + x, oy + y, color)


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
    mid = (min(y for _, y in mask) + max(y for _, y in mask)) / 2
    return [( {p for p in mask if p[1] >= mid}, dark), ( {p for p in mask if p[1] < mid}, light)]


def mirror(img):
    return [list(reversed(row)) for row in img]


def figure(step: bool, back: bool):
    cloak = rect(11, 16, 12, 8)
    torso = rect(12, 15, 9, 8)
    hood = rect(13, 8, 8, 8)
    canister = rect(8, 13, 5, 9)
    glass = rect(9, 15, 2, 4)
    leg_l = rect(13, 24, 3, 7 if not step else 6)
    leg_r = rect(18, 25 if step else 24, 3, 6 if step else 7)
    sword = rect(22, 16, 2, 11)
    parts = []
    parts += split(cloak, HOOD_D, HOOD_L)
    parts += split(canister, BRASS_D, BRASS_L)
    parts.append((glass, CYAN))
    parts += split(torso, HOOD_D, HOOD_L)
    parts += split(hood, HOOD_D, HOOD_L)
    if not back:
        parts.append((rect(17, 12, 3, 3), SKIN))
        parts.append((rect(18, 13, 1, 1), OUT))
    parts += split(leg_l, LEG_D, LEG_L)
    parts += split(leg_r, LEG_D, LEG_L)
    if not back:
        parts.append((sword, STEEL))
    return paint(parts)


def diamond(w: int, h: int, hi, lo):
    img = blank(w, h)
    cx = (w - 1) / 2
    cy = (h - 1) / 2
    inside = set()
    for y in range(h):
        for x in range(w):
            if abs(x - cx) / (w / 2) + abs(y - cy) / (h / 2) <= 1.001:
                inside.add((x, y))
    for x, y in inside:
        edge = any((x + dx, y + dy) not in inside for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        put(img, x, y, OUT if edge else (hi if y <= cy else lo))
    return img


def raised():
    img = blank(32, 24)
    blit(img, diamond(32, 16, STONE_L, STONE_D), 0, 0)
    for y in range(16, 23):
        inset = (y - 16) * 2
        for x in range(inset, 32 - inset):
            put(img, x, y, OUT if x in (inset, 31 - inset) or y == 22 else (STONE_D if x > 16 else STONE_L))
    return img


def pillar(wood: bool):
    dark = WOOD_D if wood else STONE_D
    light = WOOD_L if wood else STONE_L
    parts = split(rect(11, 8, 10, 23), dark, light)
    parts += split(rect(9, 4, 14, 5), dark, light)
    return paint(parts)


def boiler():
    body = rect(10, 10, 12, 18)
    band = rect(9, 16, 14, 3)
    glass = rect(14, 12, 4, 5)
    pipe = rect(12, 6, 3, 5)
    parts = split(body, (0x8A, 0x4E, 0x32, 255), (0xC4, 0x7A, 0x46, 255))
    parts += split(band, BRASS_D, BRASS_L)
    parts.append((glass, CYAN))
    parts += split(pipe, BRASS_D, BRASS_L)
    return paint(parts)


def lamp():
    post = rect(14, 12, 4, 19)
    head = rect(10, 4, 12, 9)
    glow = rect(12, 6, 8, 5)
    parts = split(post, BRASS_D, BRASS_L)
    parts += split(head, BRASS_D, BRASS_L)
    parts.append((glow, CYAN))
    return paint(parts)


def crate():
    return paint(split(rect(8, 14, 16, 14), WOOD_D, WOOD_L) + [(rect(8, 20, 16, 2), WOOD_D)])


def dais():
    img = diamond(32, 16, (0x8A, 0x78, 0x58, 255), (0x5C, 0x4E, 0x38, 255))
    for x, y in ((8, 4), (23, 4), (15, 2), (15, 12)):
        put(img, x, y, BRASS_L)
    return img


def vent():
    img = diamond(32, 16, STONE_L, STONE_D)
    for x in range(10, 22):
        put(img, x, 6, OUT)
        put(img, x, 9, OUT)
    return img


def select():
    img = blank(32, 16)
    full = diamond(32, 16, (255, 255, 255, 255), (255, 255, 255, 255))
    for y, row in enumerate(full):
        for x, color in enumerate(row):
            if color == OUT:
                img[y][x] = (255, 255, 255, 255)
    return img


def shadow():
    img = blank(16, 8)
    for y in range(8):
        for x in range(16):
            if abs(x - 7.5) / 8 + abs(y - 3.5) / 4 <= 1:
                img[y][x] = (0x1D, 0x17, 0x15, 180)
    return img


def sheet():
    frames = [
        figure(False, False),
        mirror(figure(False, False)),
        figure(False, True),
        mirror(figure(False, True)),
        figure(True, False),
        mirror(figure(True, False)),
        figure(True, True),
        mirror(figure(True, True)),
    ]
    img = blank(128, 64)
    for i, frame in enumerate(frames):
        blit(img, frame, (i % 4) * 32, (i // 4) * 32)
    return img


def png(path: Path, img) -> None:
    h = len(img)
    w = len(img[0])
    raw = b"".join(b"\x00" + b"".join(bytes(px) for px in row) for row in img)

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main() -> None:
    tiles = ROOT / "assets" / "art" / "tilesets"
    png(tiles / "tile_stone.png", diamond(32, 16, STONE_L, STONE_D))
    png(tiles / "tile_dirt.png", diamond(32, 16, DIRT_L, DIRT_D))
    png(tiles / "tile_vent.png", vent())
    png(tiles / "tile_dais.png", dais())
    png(tiles / "tile_raised.png", raised())
    png(tiles / "tile_wall.png", pillar(False))
    png(tiles / "prop_timber.png", pillar(True))
    png(tiles / "prop_boiler.png", boiler())
    png(tiles / "prop_lamp.png", lamp())
    png(tiles / "prop_crate.png", crate())
    png(tiles / "tile_select.png", select())
    png(tiles / "shadow.png", shadow())
    png(ROOT / "assets" / "art" / "characters" / "pc_hood.png", sheet())
    png(ROOT / "assets" / "art" / "portraits" / "pc_hood.png", figure(False, False))
    icon = paint(split(rect(6, 6, 20, 20), BRASS_D, BRASS_L) + [(rect(12, 12, 8, 8), CYAN)])
    png(ROOT / "assets" / "art" / "ui" / "icon.png", icon)
    preview = blank(128 * 4, 64 * 4)
    src = sheet()
    for y in range(64):
        for x in range(128):
            for dy in range(4):
                for dx in range(4):
                    preview[y * 4 + dy][x * 4 + dx] = src[y][x]
    png(Path("/tmp/pc_hood_x4.png"), preview)
    print("art written")


if __name__ == "__main__":
    main()
