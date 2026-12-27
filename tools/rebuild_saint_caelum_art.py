#!/usr/bin/env python3
"""Rebuild Saint-Caelum art from the existing painterly Aquarius sprites."""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CHAR = ROOT / "assets" / "art" / "aquarius" / "characters"
BLD = ROOT / "assets" / "art" / "aquarius" / "buildings"
PROP = ROOT / "assets" / "art" / "aquarius" / "props"


def read_png(path: Path) -> tuple[int, int, list[list[tuple[int, int, int, int]]]]:
    data = path.read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    pos = 8
    width = height = 0
    raw = b""
    while pos < len(data):
        length = int.from_bytes(data[pos : pos + 4], "big")
        tag = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if tag == b"IHDR":
            width, height, bit, color, *_ = struct.unpack(">IIBBBBB", chunk)
            if bit != 8 or color not in (2, 6):
                raise RuntimeError(f"unsupported png {path}")
            bpp = 4 if color == 6 else 3
        elif tag == b"IDAT":
            raw += chunk
        elif tag == b"IEND":
            break
    decoded = zlib.decompress(raw)
    stride = width * bpp
    rows = []
    prev = bytearray(stride)
    i = 0
    for _y in range(height):
        filt = decoded[i]
        i += 1
        row = bytearray(decoded[i : i + stride])
        i += stride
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
            raise RuntimeError(f"bad filter {filt}")
        pixels = []
        for x in range(width):
            if bpp == 4:
                pixels.append(tuple(row[x * 4 : x * 4 + 4]))
            else:
                r, g, b = row[x * 3 : x * 3 + 3]
                pixels.append((r, g, b, 255))
        rows.append(pixels)
        prev = row
    return width, height, rows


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
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def is_outline(px) -> bool:
    return px[3] > 20 and px[0] < 46 and px[1] < 42 and px[2] < 42


def is_skin(px) -> bool:
    r, g, b, a = px
    if a < 20:
        return False
    if r < 107 or g < 66 or b < 41:
        return False
    if r <= g or g <= b:
        return False
    if r - b < 26:
        return False
    return r < 250


def shift(px, target: tuple[int, int, int]) -> tuple[int, int, int, int]:
    lum = px[0] * 0.35 + px[1] * 0.45 + px[2] * 0.20
    scale = max(0.35, min(1.35, lum / 115.0))
    return (
        max(0, min(255, int(target[0] * scale))),
        max(0, min(255, int(target[1] * scale))),
        max(0, min(255, int(target[2] * scale))),
        px[3],
    )


def recolor(src: Path, dest: Path, hair: tuple[int, int, int], cloth: tuple[int, int, int], scar: bool = False) -> None:
    w, h, rows = read_png(src)
    cut = int(h * 0.42)
    out = []
    for y, row in enumerate(rows):
        next_row = []
        for x, px in enumerate(row):
            if px[3] < 20 or is_outline(px) or is_skin(px):
                next_row.append(px)
                continue
            target = hair if y <= cut else cloth
            next_row.append(shift(px, target))
        out.append(next_row)
    if scar:
        for y in range(int(h * 0.28), int(h * 0.38)):
            for x in range(int(w * 0.58), int(w * 0.72)):
                if out[y][x][3] > 20 and is_skin(out[y][x]):
                    out[y][x] = (160, 88, 72, 255)
    write_png(dest, out)


def blank(w: int, h: int):
    return [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]


def put(img, x, y, color) -> None:
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        img[y][x] = color


def fill_poly(img, points, color) -> None:
    ys = [p[1] for p in points]
    for y in range(min(ys), max(ys) + 1):
        xs = []
        for i, (x1, y1) in enumerate(points):
            x2, y2 = points[(i + 1) % len(points)]
            if y1 == y2:
                continue
            if (y1 <= y < y2) or (y2 <= y < y1):
                t = (y - y1) / float(y2 - y1)
                xs.append(int(round(x1 + (x2 - x1) * t)))
        if len(xs) >= 2:
            for x in range(min(xs), max(xs) + 1):
                put(img, x, y, color)


def outline(img) -> None:
    h, w = len(img), len(img[0])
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
            img[y][x] = (0x1D, 0x17, 0x15, 255)


def iso_building(kind: str):
    w, h = 220, 260
    img = blank(w, h)
    stone = (0x8C, 0x84, 0x74, 255)
    stone_d = (0x64, 0x5C, 0x50, 255)
    stone_l = (0xB0, 0xA8, 0x96, 255)
    wood = (0x6A, 0x42, 0x28, 255)
    wood_l = (0x8E, 0x5A, 0x32, 255)
    roof = (0x4A, 0x3A, 0x2C, 255) if kind == "chapel" else (0x5A, 0x3A, 0x24, 255)
    roof_l = (0x6A, 0x52, 0x38, 255)
    # iso block
    fill_poly(img, [(110, 70), (196, 112), (110, 154), (24, 112)], roof_l)
    fill_poly(img, [(24, 112), (110, 154), (110, 230), (24, 188)], stone)
    fill_poly(img, [(110, 154), (196, 112), (196, 188), (110, 230)], stone_d)
    fill_poly(img, [(110, 48), (196, 96), (196, 112), (110, 70)], roof)
    fill_poly(img, [(24, 96), (110, 48), (110, 70), (24, 112)], roof)
    # timber band
    fill_poly(img, [(24, 140), (110, 182), (110, 190), (24, 148)], wood)
    fill_poly(img, [(110, 182), (196, 140), (196, 148), (110, 190)], wood_l)
    # door
    fill_poly(img, [(96, 188), (124, 174), (124, 222), (96, 230)], wood)
    # windows
    fill_poly(img, [(48, 150), (70, 140), (70, 164), (48, 174)], (0x6A, 0x8A, 0x9A, 255))
    fill_poly(img, [(150, 140), (172, 150), (172, 174), (150, 164)], (0x4A, 0x6A, 0x7A, 255))
    if kind == "chapel":
        fill_poly(img, [(104, 18), (116, 18), (116, 52), (104, 52)], wood)
        fill_poly(img, [(100, 28), (120, 28), (120, 42), (100, 42)], (0xC6, 0xA1, 0x5A, 255))
        put(img, 110, 44, (0x7A, 0x5A, 0x28, 255))
    outline(img)
    return img


def simple_prop(kind: str):
    if kind == "smoke":
        img = blank(40, 56)
        for y in range(6, 50):
            width = 5 + (y % 6)
            for x in range(20 - width, 21 + width):
                put(img, x, y, (0x7A, 0x76, 0x70, 150 if y % 2 == 0 else 110))
        return img
    if kind == "bench":
        img = blank(52, 28)
        for y in range(10, 16):
            for x in range(4, 48):
                put(img, x, y, (0x6A, 0x42, 0x28, 255))
        for y in range(16, 26):
            put(img, 10, y, (0x3E, 0x24, 0x16, 255))
            put(img, 40, y - 2, (0x3E, 0x24, 0x16, 255))
        outline(img)
        return img
    if kind == "shroud":
        img = blank(34, 20)
        for y in range(6, 16):
            for x in range(4, 30):
                put(img, x, y, (0x6A, 0x62, 0x58, 255))
        outline(img)
        return img
    if kind == "dummy":
        img = blank(28, 52)
        for y in range(4, 48):
            put(img, 13, y, (0x3E, 0x24, 0x16, 255))
            put(img, 14, y, (0x3E, 0x24, 0x16, 255))
        for y in range(10, 28):
            for x in range(6, 22):
                put(img, x, y, (0xC8, 0xB8, 0x96, 255))
        outline(img)
        return img
    if kind == "firewood":
        img = blank(40, 22)
        for y in range(8, 16):
            for x in range(4, 36):
                put(img, x, y, (0x6A, 0x42, 0x28, 255))
        outline(img)
        return img
    img = blank(18, 18)
    for y in range(3, 15):
        for x in range(3, 15):
            put(img, x, y, (0x7A, 0x5A, 0x28, 255))
    for y in range(6, 12):
        for x in range(6, 12):
            put(img, x, y, (0xC6, 0xA1, 0x5A, 255))
    outline(img)
    return img


def main() -> None:
    recolor(CHAR / "cupbearer_front.png", CHAR / "aldric_front.png", (0xC8, 0xC4, 0xBC), (0x6A, 0x4A, 0x32))
    recolor(CHAR / "guard_front.png", CHAR / "garret_front.png", (0x8A, 0x84, 0x7A), (0x2A, 0x34, 0x4A), True)
    recolor(CHAR / "villager_front.png", CHAR / "cinderella_front.png", (0x8A, 0x3A, 0x22), (0x3A, 0x6A, 0x62))
    recolor(CHAR / "villager_front.png", CHAR / "cinderella_child_front.png", (0x8A, 0x3A, 0x22), (0x3A, 0x6A, 0x62))
    recolor(CHAR / "villager_front.png", CHAR / "milo_front.png", (0x6A, 0x42, 0x28), (0xC8, 0xB8, 0x96))
    recolor(CHAR / "villager_front.png", CHAR / "tessa_front.png", (0x3A, 0x28, 0x1C), (0xA0, 0x58, 0x62))
    recolor(CHAR / "cupbearer_front.png", CHAR / "shrine_keeper_front.png", (0xC8, 0xC4, 0xBC), (0xC8, 0xB8, 0x96))
    write_png(BLD / "saint_caelum_chapel_large.png", iso_building("chapel"))
    write_png(BLD / "saint_caelum_dormitory_large.png", iso_building("dorm"))
    write_png(PROP / "parish_smoke.png", simple_prop("smoke"))
    write_png(PROP / "parish_bench_overturned.png", simple_prop("bench"))
    write_png(PROP / "parish_shroud.png", simple_prop("shroud"))
    write_png(PROP / "parish_dummy.png", simple_prop("dummy"))
    write_png(PROP / "parish_firewood.png", simple_prop("firewood"))
    write_png(PROP / "parish_medallion.png", simple_prop("medallion"))
    print("rebuilt saint-caelum art")


if __name__ == "__main__":
    main()
