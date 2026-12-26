#!/usr/bin/env python3
"""E22-L07 (W21-15): Nature's three goal ribbons, until art pack 2 brings painted ones (W21-17).

The rosette is the owner's Heavy Hitter ribbon (Nano, assets/clubhouse/ribbon.heavy_hitter.png)
with its silver and gold turned to moss and honey; the medallions are drawn here:
- Beekeeper: a bee over honeycomb;
- Second Growth: a pin sprouting from a stump;
- Four Seasons: a pin on a wheel of the four seasons.

    python3 tools/author_nature_ribbons.py    # write assets/clubhouse/ribbon.{beekeeper,...}.png

Then run tools/author_goal_art.py, import, and run tools/web_textures.py.
"""
import colorsys
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/clubhouse"
GRID = 192  # the ribbon's own pixels across; written 4 times as large
CENTRE = (96.5, 60.0)
RING, FACE = 36.0, 31.0
INK = (36, 22, 14)
# silver's and gold's new hue and saturation, one pair per goal
DYES = {"beekeeper": ((0.09, 0.55), (0.12, 0.80)), "second_growth": ((0.28, 0.50), (0.13, 0.45)), "four_seasons": ((0.30, 0.45), (0.07, 0.75))}


def rosette(silver, gold):
    """The owner's ribbon in two new dyes; its light and shade are kept."""
    image = Image.open(OUT / "ribbon.heavy_hitter.png").convert("RGBA").resize((GRID, GRID), Image.BOX)
    pixels = image.load()
    for y in range(GRID):
        for x in range(GRID):
            r, g, b, a = pixels[x, y]
            if a < 128:
                pixels[x, y] = (0, 0, 0, 0)
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if v < 0.20:
                pixels[x, y] = (r, g, b, 255)
                continue
            dye = gold if s > 0.30 else silver
            pixels[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(dye[0], dye[1], min(1.0, v * 1.12))) + (255,)
    return image


def disc(draw, at, radius, color):
    draw.ellipse([at[0] - radius, at[1] - radius, at[0] + radius, at[1] + radius], fill=color)


def pin(draw, x, foot, tall, body=(250, 226, 190), stripe=(190, 60, 50)):
    """A bowling pin `tall` pixels high standing on `foot`."""
    for i in range(tall):
        t = i / (tall - 1)  # 0 at the foot
        half = tall * (0.10 + 0.13 * math.sin(math.pi * min(1.0, t / 0.62) * 0.9 + 0.25)) if t < 0.62 else tall * (0.105 if t < 0.76 else 0.13 * math.sqrt(max(0.05, 1 - ((t - 0.87) / 0.14) ** 2)))
        y = foot - i
        draw.line([x - half - 1, y, x + half + 1, y], fill=INK)
        color = stripe if 0.64 < t < 0.68 or 0.72 < t < 0.76 else body
        draw.line([x - half, y, x + half, y], fill=color)
        draw.line([x - half + 1, y, x - half + max(1, half * 0.5), y], fill=tuple(min(255, c + 14) for c in color))
        draw.point([x + half, y], fill=tuple(int(c * 0.78) for c in color))
    draw.line([x - 2, foot - tall, x + 2, foot - tall], fill=INK)
    draw.line([x - tall * 0.13, foot + 1, x + tall * 0.13, foot + 1], fill=INK)


def beekeeper(draw):
    cx, cy = CENTRE
    disc(draw, CENTRE, FACE, (196, 118, 24))
    size = 6.5
    for row in range(-6, 7):
        for col in range(-6, 7):
            x = cx + (col + 0.5 * (row % 2)) * size * 1.74
            y = cy + row * size * 1.5
            if math.hypot(x - cx, y - cy) > FACE - 3:
                continue
            cell = [(x + (size - 1.0) * math.sin(math.radians(60 * k)), y + (size - 1.0) * math.cos(math.radians(60 * k))) for k in range(6)]
            draw.polygon(cell, fill=(255, 206, 92) if (row * 7 + col * 3) % 5 < 2 else (236, 166, 44), outline=(250, 224, 140))
    for side in (-1, 1):  # wings
        for k, (dx, dy, rx, ry) in enumerate(((10, -13, 8, 6), (13, -6, 6, 4))):
            draw.ellipse([cx + side * dx - rx, cy + dy - ry, cx + side * dx + rx, cy + dy + ry], fill=(226, 240, 246), outline=INK)
    draw.ellipse([cx - 10, cy - 11, cx + 10, cy + 17], fill=(255, 200, 40), outline=INK)
    for y in (-3, 4, 11):  # stripes
        half = 9.5 * math.sqrt(max(0.0, 1 - ((y - 3) / 14) ** 2))
        draw.rectangle([cx - half, cy + y, cx + half, cy + y + 2], fill=INK)
    draw.polygon([(cx - 2, cy + 17), (cx + 2, cy + 17), (cx, cy + 21)], fill=INK)
    disc(draw, (cx, cy - 13), 6, INK)
    for side in (-1, 1):
        draw.point([(cx + side * 2, cy - 14), (cx + side * 3, cy - 14)], fill=(255, 246, 220))
        draw.line([cx + side * 3, cy - 18, cx + side * 6, cy - 23], fill=INK)


def second_growth(draw):
    cx, cy = CENTRE
    disc(draw, CENTRE, FACE, (150, 190, 116))
    draw.pieslice([cx - FACE, cy - FACE, cx + FACE, cy + FACE], 20, 160, fill=(92, 66, 38))
    for k in range(9):
        disc(draw, (cx - 24 + k * 6, cy + 13 + (k % 2)), 3, (96, 142, 62))
    draw.polygon([(cx - 14, cy + 22), (cx - 11, cy + 8), (cx + 11, cy + 8), (cx + 14, cy + 22)], fill=(112, 74, 40), outline=INK)  # the stump
    draw.ellipse([cx - 11, cy + 4, cx + 11, cy + 12], fill=(214, 172, 112), outline=INK)
    draw.ellipse([cx - 6, cy + 6, cx + 6, cy + 10], outline=(150, 104, 58))
    pin(draw, cx, cy + 7, 32)
    for side, up in ((-1, -8), (1, -14)):  # two new leaves
        tip = (cx + side * 19, cy + up - 7)
        root = (cx + side * 4, cy + up + 3)
        mid = ((tip[0] + root[0]) / 2, (tip[1] + root[1]) / 2)
        draw.polygon([root, (mid[0] - side * 2, mid[1] - 6), tip, (mid[0] + side * 3, mid[1] + 5)], fill=(110, 190, 70), outline=INK)
        draw.line([root, tip], fill=(198, 234, 140))


def four_seasons(draw):
    cx, cy = CENTRE
    box = [cx - FACE, cy - FACE, cx + FACE, cy + FACE]
    for start, color in ((180, (150, 200, 96)), (270, (250, 206, 84)), (0, (222, 122, 44)), (90, (168, 204, 226))):
        draw.pieslice(box, start, start + 90, fill=color)
    draw.line([cx - FACE, cy, cx + FACE, cy], fill=INK)
    draw.line([cx, cy - FACE, cx, cy + FACE], fill=INK)
    for k in range(5):  # spring: a blossom
        disc(draw, (cx - 16 + 4 * math.cos(math.radians(72 * k - 90)), cy - 14 + 4 * math.sin(math.radians(72 * k - 90))), 2.6, (252, 236, 244))
    disc(draw, (cx - 16, cy - 14), 1.6, (240, 170, 60))
    for k in range(8):  # summer: the sun
        ray = math.radians(45 * k)
        draw.line([cx + 16 + 5 * math.cos(ray), cy - 14 + 5 * math.sin(ray), cx + 16 + 8 * math.cos(ray), cy - 14 + 8 * math.sin(ray)], fill=(232, 120, 30))
    disc(draw, (cx + 16, cy - 14), 4, (255, 240, 160))
    draw.polygon([(cx + 16, cy + 6), (cx + 22, cy + 13), (cx + 16, cy + 21), (cx + 11, cy + 13)], fill=(150, 48, 26), outline=INK)  # autumn: a leaf
    draw.line([cx + 16, cy + 8, cx + 16, cy + 24], fill=(250, 190, 90))
    for k in range(3):  # winter: a snowflake
        way = math.radians(60 * k + 30)
        draw.line([cx - 16 - 7 * math.cos(way), cy + 14 - 7 * math.sin(way), cx - 16 + 7 * math.cos(way), cy + 14 + 7 * math.sin(way)], fill=(250, 254, 255), width=2)
    pin(draw, cx, cy + 20, 40)


def main():
    for goal, face in (("beekeeper", beekeeper), ("second_growth", second_growth), ("four_seasons", four_seasons)):
        image = rosette(*DYES[goal])
        draw = ImageDraw.Draw(image)
        disc(draw, CENTRE, RING, INK)
        disc(draw, CENTRE, RING - 1, (214, 176, 84))
        disc(draw, CENTRE, RING - 2.5, (150, 110, 44))
        disc(draw, CENTRE, FACE + 1, INK)
        face(draw)
        path = OUT / f"ribbon.{goal}.png"
        image.resize((GRID * 4, GRID * 4), Image.NEAREST).save(path)
        print("wrote", path.relative_to(ROOT))


main()
