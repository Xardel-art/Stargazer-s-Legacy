#!/usr/bin/env python3
"""L3 parish props, fallen figures, and chore markers for the Saint-Caelum prologue."""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_saint_caelum_art import (  # noqa: E402
    APRON,
    AUBURN,
    AUBURN_L,
    BLACK,
    BROWN,
    BROWN_D,
    CHAR,
    CLEAR,
    CREAM,
    GREY,
    GREY_D,
    NAVY,
    NAVY_L,
    OUT,
    PROP,
    ROSE,
    SCAR,
    SKIN,
    SKIN_D,
    TEAL,
    WHITE,
    WOOD_D,
    WOOD_L,
    WOOD_M,
    blank,
    fill,
    outline_opaque,
    put,
    write_png,
)

BRASS = (0xC6, 0xA1, 0x5A, 255)
BRASS_D = (0x7A, 0x5A, 0x28, 255)
STONE = (0x8C, 0x88, 0x7E, 255)
STONE_D = (0x64, 0x62, 0x5C, 255)
WATER = (0x3A, 0x6A, 0x82, 255)
HERB = (0x3E, 0x6A, 0x32, 255)
HERB_L = (0x6A, 0x8A, 0x3A, 255)
CLOTH = (0x5A, 0x52, 0x48, 255)
CLOTH_D = (0x3A, 0x34, 0x2E, 255)
BLOOD = (0x6A, 0x28, 0x24, 255)


def fallen(kind: str) -> list[list[tuple[int, int, int, int]]]:
    """L3 figure lying on the chapel or courtyard stones, matching parish palettes."""
    pal = {
        "aldric": {"hair": GREY, "hair_d": GREY_D, "cloth": BROWN, "cloth_d": BROWN_D, "trim": CREAM},
        "garret": {"hair": GREY_D, "hair_d": BLACK, "cloth": NAVY, "cloth_d": NAVY_L, "trim": BRASS},
        "milo": {"hair": BROWN, "hair_d": BROWN_D, "cloth": CREAM, "cloth_d": BROWN, "trim": TEAL},
        "tessa": {"hair": BROWN_D, "hair_d": BROWN, "cloth": ROSE, "cloth_d": BROWN, "trim": CREAM},
        "parish": {"hair": BROWN, "hair_d": BROWN_D, "cloth": CLOTH, "cloth_d": CLOTH_D, "trim": CREAM},
    }[kind]
    w, h = 58, 28
    img = blank(w, h)
    # cloak / body along the ground
    fill(img, 16, 10, 46, 22, pal["cloth"])
    fill(img, 16, 18, 46, 22, pal["cloth_d"])
    fill(img, 20, 12, 28, 15, pal["trim"])
    if kind == "aldric":
        fill(img, 30, 12, 34, 20, CREAM)
    if kind == "garret":
        fill(img, 40, 11, 48, 16, BRASS_D)
        fill(img, 42, 12, 47, 15, BRASS)
    # head
    fill(img, 6, 8, 18, 20, SKIN)
    fill(img, 6, 6, 18, 12, pal["hair"])
    fill(img, 5, 8, 8, 16, pal["hair_d"])
    put(img, 12, 13, OUT)
    put(img, 12, 14, SKIN_D)
    if kind == "aldric":
        fill(img, 8, 16, 16, 19, GREY)
    if kind == "garret":
        put(img, 14, 14, SCAR)
        put(img, 15, 15, SCAR)
    # arm and boots
    fill(img, 22, 8, 30, 11, pal["cloth"])
    fill(img, 30, 8, 33, 11, SKIN)
    fill(img, 44, 16, 52, 22, BROWN_D)
    fill(img, 50, 18, 56, 23, BLACK)
    fill(img, 18, 22, 46, 24, BLOOD)
    outline_opaque(img)
    return img


def shroud_l3() -> list[list[tuple[int, int, int, int]]]:
    """Covered parish dead: linen wrap over an L3 body, not a blank white blob."""
    img = fallen("parish")
    fill(img, 8, 8, 50, 22, CREAM)
    fill(img, 10, 10, 48, 14, WHITE)
    fill(img, 12, 18, 46, 22, CLOTH)
    fill(img, 6, 12, 14, 20, CREAM)
    outline_opaque(img)
    return img


def slate() -> list[list[tuple[int, int, int, int]]]:
    img = blank(18, 14)
    fill(img, 2, 2, 15, 11, STONE)
    fill(img, 3, 3, 14, 10, STONE_D)
    fill(img, 5, 5, 12, 6, CREAM)
    fill(img, 5, 8, 10, 8, CREAM)
    outline_opaque(img)
    return img


def loaf() -> list[list[tuple[int, int, int, int]]]:
    img = blank(20, 14)
    fill(img, 3, 5, 16, 11, WOOD_L)
    fill(img, 4, 4, 15, 8, (0xD8, 0xB0, 0x62, 255))
    fill(img, 6, 5, 13, 6, CREAM)
    outline_opaque(img)
    return img


def bucket() -> list[list[tuple[int, int, int, int]]]:
    img = blank(18, 20)
    fill(img, 4, 6, 13, 17, WOOD_M)
    fill(img, 5, 7, 12, 10, WATER)
    fill(img, 3, 5, 14, 7, WOOD_D)
    fill(img, 8, 2, 9, 6, WOOD_D)
    outline_opaque(img)
    return img


def herbs() -> list[list[tuple[int, int, int, int]]]:
    img = blank(22, 16)
    fill(img, 4, 10, 17, 14, WOOD_D)
    fill(img, 6, 4, 8, 11, HERB)
    fill(img, 10, 3, 12, 11, HERB_L)
    fill(img, 14, 5, 16, 11, HERB)
    outline_opaque(img)
    return img


def hymnal() -> list[list[tuple[int, int, int, int]]]:
    img = blank(18, 16)
    fill(img, 3, 8, 14, 13, BROWN)
    fill(img, 4, 5, 15, 10, BROWN_D)
    fill(img, 5, 3, 16, 8, CREAM)
    outline_opaque(img)
    return img


def well() -> list[list[tuple[int, int, int, int]]]:
    img = blank(28, 24)
    fill(img, 4, 10, 23, 20, STONE)
    fill(img, 6, 12, 21, 18, WATER)
    fill(img, 3, 8, 24, 11, STONE_D)
    fill(img, 12, 2, 15, 10, WOOD_M)
    outline_opaque(img)
    return img


def trough() -> list[list[tuple[int, int, int, int]]]:
    img = blank(30, 16)
    fill(img, 2, 6, 27, 13, WOOD_M)
    fill(img, 4, 7, 25, 11, WATER)
    outline_opaque(img)
    return img


def dummy() -> list[list[tuple[int, int, int, int]]]:
    img = blank(28, 52)
    fill(img, 12, 28, 16, 50, WOOD_D)
    fill(img, 6, 46, 22, 50, WOOD_M)
    fill(img, 8, 10, 20, 30, CREAM)
    fill(img, 10, 14, 18, 18, BROWN)
    fill(img, 4, 16, 8, 20, CREAM)
    fill(img, 20, 16, 24, 20, CREAM)
    fill(img, 11, 4, 17, 12, CREAM)
    put(img, 12, 8, WOOD_D)
    put(img, 16, 8, WOOD_D)
    outline_opaque(img)
    return img


def willow_beam() -> list[list[tuple[int, int, int, int]]]:
    img = blank(36, 18)
    fill(img, 2, 8, 34, 14, WOOD_M)
    fill(img, 4, 6, 32, 10, WOOD_L)
    fill(img, 10, 7, 12, 12, WOOD_D)
    fill(img, 18, 7, 20, 12, WOOD_D)
    outline_opaque(img)
    return img


def rune_stone() -> list[list[tuple[int, int, int, int]]]:
    img = blank(16, 18)
    fill(img, 3, 4, 12, 15, STONE)
    fill(img, 6, 7, 9, 12, BRASS)
    outline_opaque(img)
    return img


def main() -> None:
    write_png(CHAR / "aldric_fallen.png", fallen("aldric"))
    write_png(CHAR / "garret_fallen.png", fallen("garret"))
    write_png(CHAR / "milo_fallen.png", fallen("milo"))
    write_png(CHAR / "tessa_fallen.png", fallen("tessa"))
    write_png(PROP / "parish_shroud.png", shroud_l3())
    write_png(PROP / "parish_slate.png", slate())
    write_png(PROP / "parish_loaf.png", loaf())
    write_png(PROP / "parish_bucket.png", bucket())
    write_png(PROP / "parish_herbs.png", herbs())
    write_png(PROP / "parish_hymnal.png", hymnal())
    write_png(PROP / "parish_well.png", well())
    write_png(PROP / "parish_trough.png", trough())
    write_png(PROP / "parish_rune.png", rune_stone())
    write_png(PROP / "parish_dummy.png", dummy())
    write_png(PROP / "parish_willow_beam.png", willow_beam())
    print("wrote prologue props")


if __name__ == "__main__":
    main()
