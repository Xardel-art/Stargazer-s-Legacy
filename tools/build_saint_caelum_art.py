#!/usr/bin/env python3
"""Parish of Saint-Caelum L3 figures, chapel, and aftermath props."""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CHAR = ROOT / "assets" / "art" / "aquarius" / "characters"
BLD = ROOT / "assets" / "art" / "aquarius" / "buildings"
PROP = ROOT / "assets" / "art" / "aquarius" / "props"

OUT = (0x1D, 0x17, 0x15, 255)
CLEAR = (0, 0, 0, 0)
SKIN = (0xE0, 0xC0, 0xA0, 255)
SKIN_D = (0x96, 0x6C, 0x4E, 255)
WHITE = (0xE8, 0xE0, 0xD0, 255)
GREY = (0x8A, 0x84, 0x7A, 255)
GREY_D = (0x4A, 0x46, 0x40, 255)
BROWN = (0x6A, 0x42, 0x28, 255)
BROWN_D = (0x3E, 0x24, 0x16, 255)
CREAM = (0xD8, 0xC8, 0xA0, 255)
NAVY = (0x2A, 0x34, 0x4A, 255)
NAVY_L = (0x4A, 0x5A, 0x72, 255)
SCAR = (0xA0, 0x58, 0x48, 255)
AUBURN = (0x8A, 0x3A, 0x22, 255)
AUBURN_L = (0xC0, 0x6A, 0x3A, 255)
APRON = (0xC8, 0xB8, 0x96, 255)
TEAL = (0x3A, 0x6A, 0x62, 255)
ROSE = (0xA0, 0x58, 0x62, 255)
STONE_L = (0xB0, 0xAA, 0x9C, 255)
STONE_M = (0x8C, 0x88, 0x7E, 255)
STONE_D = (0x64, 0x62, 0x5C, 255)
WOOD_L = (0x8E, 0x5A, 0x32, 255)
WOOD_M = (0x64, 0x3C, 0x22, 255)
WOOD_D = (0x3E, 0x24, 0x16, 255)
SLATE = (0x46, 0x50, 0x5E, 255)
SLATE_D = (0x2C, 0x32, 0x3C, 255)
BRASS = (0xC6, 0xA1, 0x5A, 255)
BRASS_D = (0x7A, 0x5A, 0x28, 255)
SMOKE = (0x6A, 0x66, 0x62, 180)
SMOKE_L = (0x9A, 0x96, 0x90, 140)
CLOTH = (0x5A, 0x52, 0x48, 255)
BLACK = (0x2A, 0x24, 0x22, 255)


def write_png(path: Path, pixels: list[list[tuple[int, int, int, int]]]) -> None:
    height = len(pixels)
    width = len(pixels[0])
    raw = bytearray()
    for row in pixels:
        raw.append(0)
        for r, g, b, a in row:
            raw.extend((r, g, b, a))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def blank(w: int, h: int) -> list[list[tuple[int, int, int, int]]]:
    return [[CLEAR for _ in range(w)] for _ in range(h)]


def put(img, x: int, y: int, color) -> None:
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        img[y][x] = color


def fill(img, x0: int, y0: int, x1: int, y1: int, color) -> None:
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, color)


def outline_opaque(img) -> None:
    h = len(img)
    w = len(img[0])
    marks = []
    for y in range(h):
        for x in range(w):
            if img[y][x][3] < 20:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < w and 0 <= ny < h) or img[ny][nx][3] < 20:
                    marks.append((nx, ny))
    for x, y in marks:
        if 0 <= y < h and 0 <= x < w and img[y][x][3] < 20:
            img[y][x] = OUT


def figure(kind: str, child: bool = False) -> list[list[tuple[int, int, int, int]]]:
    w, h = (24, 44) if child else (33, 58)
    img = blank(w, h)
    cx = w // 2
    head_top = 4 if child else 5
    head_h = 14 if child else 18
    body_top = head_top + head_h - 1
    body_bot = h - 10
    pal = {
        "aldric": {"hair": GREY, "hair_d": GREY_D, "cloth": BROWN, "cloth_d": BROWN_D, "trim": CREAM},
        "garret": {"hair": GREY_D, "hair_d": BLACK, "cloth": NAVY, "cloth_d": NAVY_L, "trim": BRASS},
        "cinderella": {"hair": AUBURN, "hair_d": AUBURN_L, "cloth": TEAL, "cloth_d": BROWN, "trim": APRON},
        "milo": {"hair": BROWN, "hair_d": BROWN_D, "cloth": CREAM, "cloth_d": BROWN, "trim": TEAL},
        "tessa": {"hair": BROWN_D, "hair_d": BROWN, "cloth": ROSE, "cloth_d": BROWN, "trim": CREAM},
        "shrine": {"hair": GREY, "hair_d": GREY_D, "cloth": CREAM, "cloth_d": BRASS_D, "trim": BRASS},
    }[kind]
    # head
    fill(img, cx - 6, head_top, cx + 6, head_top + head_h, SKIN)
    fill(img, cx - 5, head_top + 2, cx + 5, head_top + 4, pal["hair"])
    fill(img, cx - 6, head_top, cx + 6, head_top + 3, pal["hair"])
    if kind == "cinderella":
        fill(img, cx - 7, head_top + 4, cx - 6, head_top + 12, pal["hair"])
        fill(img, cx + 6, head_top + 4, cx + 7, head_top + 12, pal["hair_d"])
    if kind == "aldric":
        fill(img, cx - 5, head_top + 10, cx + 5, head_top + 13, GREY)
    if kind == "garret":
        put(img, cx + 3, head_top + 8, SCAR)
        put(img, cx + 4, head_top + 9, SCAR)
        put(img, cx + 3, head_top + 10, SCAR)
    # eyes
    put(img, cx - 3, head_top + 8, OUT)
    put(img, cx + 3, head_top + 8, OUT)
    put(img, cx - 3, head_top + 9, SKIN_D)
    put(img, cx + 3, head_top + 9, SKIN_D)
    # body
    fill(img, cx - 7, body_top, cx + 7, body_bot, pal["cloth"])
    fill(img, cx - 7, body_top, cx - 5, body_bot, pal["cloth_d"])
    fill(img, cx - 3, body_top + 2, cx + 3, body_top + 4, pal["trim"])
    if kind == "cinderella":
        fill(img, cx - 5, body_top + 6, cx + 5, body_bot - 2, APRON)
    if kind == "garret":
        fill(img, cx + 6, body_top + 4, cx + 8, body_bot - 4, BRASS_D)
        fill(img, cx + 7, body_top + 6, cx + 8, body_bot - 8, BRASS)
    if kind == "aldric":
        fill(img, cx - 1, body_top + 6, cx + 1, body_bot - 2, CREAM)
    # arms
    fill(img, cx - 10, body_top + 2, cx - 8, body_top + 12, pal["cloth"])
    fill(img, cx + 8, body_top + 2, cx + 10, body_top + 12, pal["cloth"])
    fill(img, cx - 10, body_top + 12, cx - 8, body_top + 14, SKIN)
    fill(img, cx + 8, body_top + 12, cx + 10, body_top + 14, SKIN)
    # legs / boots
    fill(img, cx - 5, body_bot, cx - 2, h - 4, BROWN_D)
    fill(img, cx + 2, body_bot, cx + 5, h - 4, BROWN_D)
    fill(img, cx - 6, h - 4, cx - 1, h - 2, BLACK)
    fill(img, cx + 1, h - 4, cx + 6, h - 2, BLACK)
    outline_opaque(img)
    return img


def chapel() -> list[list[tuple[int, int, int, int]]]:
    w, h = 196, 248
    img = blank(w, h)
    # roof
    for y in range(18, 78):
        span = 18 + (y - 18)
        fill(img, 98 - span, y, 98 + span, y, SLATE if y % 3 else SLATE_D)
    fill(img, 90, 8, 106, 28, WOOD_M)
    fill(img, 94, 2, 102, 12, BRASS)
    fill(img, 96, 0, 100, 6, BRASS_D)
    # bell
    fill(img, 93, 14, 103, 24, BRASS)
    put(img, 98, 25, BRASS_D)
    # walls
    fill(img, 28, 76, 168, 230, STONE_M)
    for y in range(76, 230, 8):
        fill(img, 28, y, 168, y, STONE_D)
    for x in range(28, 168, 16):
        fill(img, x, 76, x, 230, STONE_D)
    fill(img, 28, 76, 40, 230, WOOD_M)
    fill(img, 156, 76, 168, 230, WOOD_M)
    fill(img, 28, 76, 168, 86, WOOD_L)
    # door and windows
    fill(img, 86, 168, 110, 230, WOOD_D)
    fill(img, 90, 174, 106, 226, WOOD_M)
    fill(img, 48, 108, 70, 140, NAVY)
    fill(img, 126, 108, 148, 140, NAVY)
    fill(img, 50, 110, 68, 138, (0x6A, 0x8A, 0x9A, 255))
    fill(img, 128, 110, 146, 138, (0x6A, 0x8A, 0x9A, 255))
    # timber braces
    fill(img, 40, 150, 156, 156, WOOD_D)
    outline_opaque(img)
    return img


def dormitory() -> list[list[tuple[int, int, int, int]]]:
    w, h = 168, 196
    img = blank(w, h)
    for y in range(16, 58):
        span = 12 + (y - 16)
        fill(img, 84 - span, y, 84 + span, y, WOOD_M if y % 2 == 0 else WOOD_D)
    fill(img, 22, 56, 146, 182, STONE_M)
    fill(img, 22, 56, 34, 182, WOOD_L)
    fill(img, 134, 56, 146, 182, WOOD_L)
    fill(img, 72, 128, 96, 182, WOOD_D)
    fill(img, 40, 78, 62, 104, (0x6A, 0x8A, 0x9A, 255))
    fill(img, 106, 78, 128, 104, (0x6A, 0x8A, 0x9A, 255))
    fill(img, 40, 112, 128, 118, WOOD_D)
    outline_opaque(img)
    return img


def smoke() -> list[list[tuple[int, int, int, int]]]:
    img = blank(48, 64)
    for y in range(8, 58):
        width = 6 + (y % 7)
        fill(img, 24 - width, y, 24 + width, y, SMOKE if y % 2 == 0 else SMOKE_L)
    return img


def bench() -> list[list[tuple[int, int, int, int]]]:
    img = blank(56, 28)
    fill(img, 4, 10, 50, 16, WOOD_M)
    fill(img, 8, 16, 12, 26, WOOD_D)
    fill(img, 42, 14, 48, 24, WOOD_D)
    fill(img, 18, 6, 36, 10, WOOD_L)
    outline_opaque(img)
    return img


def shroud() -> list[list[tuple[int, int, int, int]]]:
    img = blank(36, 22)
    fill(img, 4, 8, 32, 18, CLOTH)
    fill(img, 8, 4, 28, 10, GREY)
    fill(img, 6, 16, 30, 20, GREY_D)
    outline_opaque(img)
    return img


def dummy() -> list[list[tuple[int, int, int, int]]]:
    img = blank(28, 52)
    fill(img, 12, 4, 16, 48, WOOD_D)
    fill(img, 6, 10, 22, 28, CREAM)
    fill(img, 8, 14, 20, 18, BROWN)
    outline_opaque(img)
    return img


def firewood() -> list[list[tuple[int, int, int, int]]]:
    img = blank(40, 24)
    fill(img, 4, 10, 36, 16, WOOD_M)
    fill(img, 6, 6, 34, 12, WOOD_L)
    fill(img, 8, 14, 32, 20, WOOD_D)
    outline_opaque(img)
    return img


def medallion() -> list[list[tuple[int, int, int, int]]]:
    img = blank(20, 20)
    fill(img, 4, 4, 15, 15, BRASS_D)
    fill(img, 6, 6, 13, 13, BRASS)
    fill(img, 8, 5, 12, 9, CREAM)
    fill(img, 7, 10, 13, 12, BLACK)
    outline_opaque(img)
    return img


def main() -> None:
    write_png(CHAR / "aldric_front.png", figure("aldric"))
    write_png(CHAR / "garret_front.png", figure("garret"))
    write_png(CHAR / "cinderella_front.png", figure("cinderella"))
    write_png(CHAR / "cinderella_child_front.png", figure("cinderella", True))
    write_png(CHAR / "milo_front.png", figure("milo", True))
    write_png(CHAR / "tessa_front.png", figure("tessa", True))
    write_png(CHAR / "shrine_keeper_front.png", figure("shrine"))
    write_png(BLD / "saint_caelum_chapel_large.png", chapel())
    write_png(BLD / "saint_caelum_dormitory_large.png", dormitory())
    write_png(PROP / "parish_smoke.png", smoke())
    write_png(PROP / "parish_bench_overturned.png", bench())
    write_png(PROP / "parish_shroud.png", shroud())
    write_png(PROP / "parish_dummy.png", dummy())
    write_png(PROP / "parish_firewood.png", firewood())
    write_png(PROP / "parish_medallion.png", medallion())
    print("wrote saint-caelum art")


if __name__ == "__main__":
    main()
