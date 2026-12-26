#!/usr/bin/env python3
"""GOALS-CARDS (owner, 2026-12-24): the small pictures the Clubhouse's Goals page draws.

The page shows every goal's ribbon and every item a goal wins, about sixty pictures at
once. Their full-size sheets would take some 250 MB of GPU memory, so the page draws
small copies: the shipped art, trimmed to what it shows and scaled down. No pixels are
painted here.

    python3 tools/author_goal_art.py           # write assets/clubhouse/goals/*.png
    python3 tools/author_goal_art.py --check   # name anything missing or left over

After writing, import the project, set mipmaps/generate=true in the new .import files and
run tools/web_textures.py. A new goal needs all of it.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/clubhouse/goals"
RIBBON = (220, 300)
ITEM = (176, 176)


def wanted():
    """{output name: source}, for each goal's ribbon and the items its gates open."""
    registry = json.loads((ROOT / "content/career/unlocks.json").read_text(encoding="utf-8"))
    items = json.loads((ROOT / "content/catalogue.json").read_text(encoding="utf-8"))["items"]
    out = {}
    for goal in registry["objectives"]:
        tail = goal["id"].split(".")[1]
        out[f"ribbon.{tail}"] = f"assets/clubhouse/ribbon.{tail}.png"
        for item in items:
            # An item still waiting for its painted card shows the game's marked stand-in.
            if set(goal["gates"]) & set(item["unlock"].get("prerequisites", [])) and item["assets"]["card"]:
                out[f"card.{item['id']}"] = item["assets"]["card"].removeprefix("res://")
    return out


def picture(source):
    from PIL import Image

    path = ROOT / source
    if path.suffix == ".png":
        return Image.open(path).convert("RGBA")
    text = path.read_text(encoding="utf-8")
    image = Image.open(ROOT / re.search(r'path="res://([^"]+\.png)"', text).group(1)).convert("RGBA")
    region = re.search(r"^region = Rect2\(([^)]+)\)", text, re.M)
    if region:
        x, y, w, h = (round(float(n)) for n in region.group(1).split(","))
        image = image.crop((x, y, x + w, y + h))
    return image


def small(image, box):
    from PIL import Image

    # Trimmed to what is really there: a sheet's faint halo does not count.
    alpha = image.getchannel("A").point(lambda a: 255 if a > 24 else 0)
    image = image.crop(alpha.getbbox())
    image.thumbnail(box, Image.LANCZOS)
    return image


def main():
    names = wanted()
    if "--check" in sys.argv:
        have = {p.stem for p in OUT.glob("*.png")}
        wrong = [f"missing {n}" for n in sorted(names.keys() - have)] + [f"left over {n}" for n in sorted(have - names.keys())]
        print("\n".join(wrong) or f"PASS {len(names)} goal pictures")
        return 1 if wrong else 0
    OUT.mkdir(parents=True, exist_ok=True)
    for name, source in names.items():
        small(picture(source), RIBBON if name.startswith("ribbon.") else ITEM).save(OUT / f"{name}.png")
    print(f"Wrote {len(names)} pictures to {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
