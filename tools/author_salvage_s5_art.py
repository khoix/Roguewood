#!/usr/bin/env python3
"""AV-S5 (Claude, 2026-12-06; owner reassigned it from Codex): Salvage's eight mastery
items and three goal ribbons, from the owner's Google Nano Banana Pro generations.

The raw outputs are kept intact (lossless WebP, pixel-identical to the PNGs Google
returned; SHA256 of each PNG in docs/art/ASSET-LEDGER.md) in assets/items/salvage/sources/,
which Godot ignores. This tool makes everything the game loads from them:

- assets/items/salvage/source.AV-S5.png: a 4 x 2 atlas of 512-pixel cells, in the order of
  IDS. Each piece: the flat magenta background keyed to alpha, magenta spill taken out of
  the edge, cut out by its connected shape (so neighbours and Google's corner mark drop),
  centred with a margin and scaled with premultiplied alpha.
- Rebuild's blueprint: the generation drew 12 pins (rows 1, 2, 4, 5) and an edit still
  drew 1, 4, 5. The tool erases that drawing from the paper and draws a ten-pin rack
  (1, 2, 3, 4) in the sheet's own line colour and one-art-pixel lines, nearer pins
  covering those behind. Scroll, clip, rulers and notes stay as generated.
- assets/clubhouse/ribbon.{mixed_metal,full_kit,rust_proof}.png (the Clubhouse loads
  ribbon.<goal>): Mixed Metal and Rust Proof from the ribbon sheet, Full Kit the single
  ribbon from its own sheet (the first sheet's was doubled and on a stand).
- icon/card/reduced_motion/rarity_treatment resources and the Alloy Pin's in-play material
  (alloy.gdshader), and those slots in content/catalogue.json (no other byte changes).

    python3 tools/author_salvage_s5_art.py      # needs numpy, Pillow and scipy
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
SALVAGE = ROOT / "assets/items/salvage"
SOURCES = SALVAGE / "sources"
CLUBHOUSE = ROOT / "assets/clubhouse"
IDS = ["pin.alloy", "charm.mixed_bag", "pin_mod.shared", "consumable.rebuild",
       "charm.full_kit", "charm.mended", "charm.rust_proof", "charm.scrap_pile"]
CELL = 512
MARGIN = 0.08  # of the piece's longer side, on each side of it
# Each piece's bounds in its raw sheet (x0, y0, x1, y1), in reading order; the piece is
# the largest connected shape inside them.
ITEM_BOXES = [(110, 44, 402, 820), (563, 84, 1194, 784), (1262, 135, 1769, 697), (1827, 111, 2491, 745),
              (36, 889, 752, 1582), (816, 955, 1396, 1525), (1485, 884, 1788, 1575), (1849, 964, 2493, 1522)]
RIBBONS = {  # goal -> (sheet, bounds)
    "mixed_metal": ("AV-S5-ribbons.webp", (19, 174, 679, 1677)),
    "full_kit": ("AV-S5-full-kit-ribbon.webp", (1190, 172, 1684, 1274)),
    "rust_proof": ("AV-S5-ribbons.webp", (1370, 174, 2033, 1677)),
}
RIBBON_SIZE = 768
RIBBON_MARGIN = 0.02  # tall with long tails: as little margin as possible so the rosette reads


def keyed(source):
    """RGBA float array: magenta (#FF00FF) to alpha, its spill taken out of the colour."""
    image = source if isinstance(source, Image.Image) else Image.open(source)
    a = np.asarray(image.convert("RGB")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    magenta = np.clip((np.minimum(r, b) - g) / 255.0, 0, 1)
    alpha = np.clip(1 - (magenta - 0.35) / 0.35, 0, 1)
    excess = np.clip(np.minimum(r, b) - g, 0, None)
    return np.dstack([r - excess, g, b - excess, alpha * 255])


def piece(rgba, box, closing=6):
    """The largest connected shape inside box, everything else transparent."""
    x0, y0, x1, y1 = box
    part = rgba[y0:y1, x0:x1].copy()
    solid = part[..., 3] > 128
    labels, count = ndimage.label(ndimage.binary_closing(solid, iterations=closing))
    sizes = ndimage.sum(solid, labels, range(1, count + 1))
    keep = labels == (int(np.argmax(sizes)) + 1)
    keep = ndimage.binary_dilation(keep, iterations=2)  # keep the soft edge
    part[..., 3] = np.where(keep, part[..., 3], 0)
    return Image.fromarray(part.astype(np.uint8), "RGBA")


def framed(im, side, margin=MARGIN):
    """Centred on a transparent square with a margin, scaled to side (premultiplied)."""
    big = int(max(im.size) * (1 + 2 * margin))
    square = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    square.paste(im, ((big - im.width) // 2, (big - im.height) // 2))
    return square.convert("RGBa").resize((side, side), Image.LANCZOS).convert("RGBA")


def pin_profile(y):
    """Half-width, in art pixels, of a pin 17 wide and 44 tall at row y."""
    if y < 10:
        return math.sqrt(max(0.0, 25 - (y + 0.5 - 5) ** 2)) * 0.95
    points = [(10, 2.8), (17, 2.6), (22, 4.6), (30, 7.6), (36, 7.8), (41, 6.6), (44, 5.2)]
    for (ya, a), (yb, b) in zip(points, points[1:]):
        if y < yb:
            return a + (b - a) * (y + 0.5 - ya) / (yb - ya)
    return 5.2


def ten_pin_blueprint(rgb, x0, y0):
    """Redraw Rebuild's drawing (the area at x0, y0 of 392 x 396) as a 1-2-3-4 rack."""
    w, h, px = 392, 396, 4  # px: one art pixel, in image pixels
    line_colour = np.array([169, 200, 210], float)
    area = rgb[y0:y0 + h, x0:x0 + w]
    lines = (area[..., 1] > 150) & (area[..., 2] > 160)
    for _ in range(2):  # with their anti-aliased edge
        lines = lines | np.roll(lines, 1, 0) | np.roll(lines, -1, 0) | np.roll(lines, 1, 1) | np.roll(lines, -1, 1)
    weight = (~lines).astype(float)

    def box_sum(a, k=15):
        c = np.cumsum(np.cumsum(np.pad(a, ((k + 1, k), (k + 1, k)), mode="edge"), 0), 1)
        return c[2 * k + 1:, 2 * k + 1:] - c[:-2 * k - 1, 2 * k + 1:] - c[2 * k + 1:, :-2 * k - 1] + c[:-2 * k - 1, :-2 * k - 1]
    paper = np.dstack([box_sum(area[..., i] * weight) for i in range(3)]) / np.maximum(box_sum(weight), 1e-6)[..., None]
    area = np.where(lines[..., None], paper, area)
    pw, ph = 17, 44
    shape = np.array([[abs(x + 0.5 - pw / 2) <= pin_profile(y) for x in range(pw)] for y in range(ph)])
    inner = shape & np.roll(shape, 1, 0) & np.roll(shape, -1, 0) & np.roll(shape, 1, 1) & np.roll(shape, -1, 1)
    inner[0, :] = inner[-1, :] = False
    outline = shape & ~inner
    for y in (12, 14):  # the neck's two bands
        outline[y] |= shape[y]
    ink = np.zeros((h // px, w // px), bool)
    rows, dx, dy = [1, 2, 3, 4], 23, 16
    front_bottom = h // px - 2
    for i, count in enumerate(rows):  # back row first; a nearer pin covers what is behind it
        top = front_bottom - ph - (len(rows) - 1 - i) * dy
        for k in range(count):
            left = int(round(ink.shape[1] / 2 + (k - (count - 1) / 2) * dx - pw / 2))
            spot = (slice(top, top + ph), slice(left, left + pw))
            ink[spot] = (ink[spot] & ~shape) | outline
    big = np.kron(ink, np.ones((px, px), bool))
    area[:big.shape[0], :big.shape[1]][big] = line_colour
    rgb[y0:y0 + h, x0:x0 + w] = area


def write(path, text):
    path.write_text(text)
    return "res://" + path.relative_to(ROOT).as_posix()


def main():
    items_rgb = np.asarray(Image.open(SOURCES / "AV-S5-items.webp").convert("RGB")).astype(float).copy()
    ten_pin_blueprint(items_rgb, 1794 + 184, 75 + 168)
    sheet = keyed(Image.fromarray(items_rgb.astype(np.uint8), "RGB"))
    atlas = Image.new("RGBA", (4 * CELL, 2 * CELL), (0, 0, 0, 0))
    for index, box in enumerate(ITEM_BOXES):
        atlas.paste(framed(piece(sheet, box), CELL), ((index % 4) * CELL, (index // 4) * CELL))
    atlas.save(SALVAGE / "source.AV-S5.png", optimize=True)
    for goal, (name, box) in RIBBONS.items():
        framed(piece(keyed(SOURCES / name), box, closing=1), RIBBON_SIZE, RIBBON_MARGIN).save(CLUBHOUSE / f"ribbon.{goal}.png", optimize=True)

    catalogue_path = ROOT / "content/catalogue.json"
    text = catalogue_path.read_text()
    data = json.loads(text)
    rarity = (SALVAGE / "rarity_treatment.charm.tin_tally.tres").read_text()  # Salvage's frame
    for index, item_id in enumerate(IDS):
        item = next(i for i in data["items"] if i["id"] == item_id)
        x, y = (index % 4) * CELL, (index // 4) * CELL
        for slot in ("icon", "card", "reduced_motion"):  # reduced motion: the still card
            item["assets"][slot] = write(SALVAGE / f"{slot}.{item_id}.tres", f'''[gd_resource type="AtlasTexture" load_steps=2 format=3]
[ext_resource type="Texture2D" path="res://assets/items/salvage/source.AV-S5.png" id="1"]
[resource]
atlas = ExtResource("1")
region = Rect2({x}, {y}, {CELL}, {CELL})
filter_clip = true
''')
        item["assets"]["rarity_treatment"] = write(SALVAGE / f"rarity_treatment.{item_id}.tres", rarity)
        if item_id == "pin.alloy":
            item["assets"]["in_play"] = write(SALVAGE / "in_play.pin.alloy.tres", '''[gd_resource type="ShaderMaterial" load_steps=2 format=3]
[ext_resource type="Shader" path="res://assets/items/salvage/alloy.gdshader" id="1"]
[resource]
shader = ExtResource("1")
''')
    for item_id in IDS:  # replace only these asset objects
        item = next(i for i in data["items"] if i["id"] == item_id)
        start = text.index('      "assets": {', text.index('      "id": "' + item_id + '"'))
        end = text.index("\n      }", start) + len("\n      }")
        text = text[:start] + '      "assets": ' + json.dumps(item["assets"], indent=2).replace("\n", "\n      ") + text[end:]
    catalogue_path.write_text(text)


if __name__ == "__main__":
    main()
