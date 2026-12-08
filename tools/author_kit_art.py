#!/usr/bin/env python3
"""KIT-ART (Claude, 2026-12-07; owner's play notes): the Neon Kit's and the Tournament
Kit's identity art, from the owner's Google Nano Banana Pro generations
(docs/art/briefs/KIT-ART-prompts.md).

The raw outputs are kept intact (lossless WebP, pixel-identical to the PNGs Google
returned; SHA256 of each in docs/art/ASSET-LEDGER.md) in assets/items/kits/sources/,
which Godot ignores. This tool makes everything the game loads from them:

- assets/items/kits/kit.{neon,tournament}.png: the flat magenta background keyed to
  alpha, magenta spill taken out of the edge, the kit cut out by its connected shape
  (Google's corner mark drops), centred with a margin and scaled with premultiplied
  alpha to 1024 pixels. The Neon generation drew two bags; the left one is used (the
  House bag's family: handle, card pocket, pin charm).
- The Neon bag's pink neon trim is close to the backdrop's magenta, which the general
  key (tools/author_salvage_s5_art.py) takes out with it. Its key is by distance to the
  backdrop's own colour, and the soft edge is unmixed from the backdrop.
- icon/card/reduced_motion AtlasTextures of it, and the League's card frame as the
  rarity treatment (Neon's frame; the House frame for the Tournament Kit, a House prize),
  written into content/catalogue.json (those asset slots and the artwork flag only).

KIT-2 (W18-6, owner's loadouts 2026-12-08; docs/art/briefs/KIT-2-NANO-prompts.md) adds
the Royal and Court Kits (image K1, two kits split at x 1400), the Afterglow and
Scrapyard Kits (K2, split at 1376) and the revised Salvage Kit (K3). All are keyed by
distance to the backdrop, as the Neon Kit is (Afterglow's violet and pink trim). The
Salvage Kit keeps its slot files in assets/items/salvage/, repointed to the new art.

    python3 tools/author_kit_art.py      # needs numpy, Pillow and scipy
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

from author_salvage_s5_art import framed, keyed, piece, write

ROOT = Path(__file__).resolve().parents[1]
KITS = ROOT / "assets/items/kits"
SOURCES = KITS / "sources"
SIDE = 1024
KIT_ART = {  # id -> (raw sheet, bounds of the piece, rarity treatment, close key)
    "kit.neon": ("KIT-ART-neon.webp", (0, 0, 1540, 1184), "res://assets/items/neon/rarity_treatment.ball.glow.tres", True),
    "kit.tournament": ("KIT-ART-tournament.webp", (0, 0, 2048, 2048), "res://assets/items/kits/house-frame.tres", False),
    # KIT-2 (W18-6)
    "kit.royal": ("KIT-2-K1.webp", (0, 0, 1400, 1536), "res://assets/items/royal/rarity_treatment.pin.page.tres", True),
    "kit.court": ("KIT-2-K1.webp", (1400, 0, 2752, 1536), "res://assets/items/royal/rarity_treatment.pin.page.tres", True),
    "kit.afterglow": ("KIT-2-K2.webp", (0, 0, 1376, 1536), "res://assets/items/neon/rarity_treatment.ball.glow.tres", True),
    "kit.scrapyard": ("KIT-2-K2.webp", (1376, 0, 2752, 1536), "res://assets/items/salvage/rarity_treatment.kit.salvage.tres", True),
    "kit.salvage": ("KIT-2-K3.webp", (0, 0, 2048, 2048), "res://assets/items/salvage/rarity_treatment.kit.salvage.tres", True),
}
SLOT_DIR = {"kit.salvage": ROOT / "assets/items/salvage"}  # existing slot files, repointed
BACKDROP = np.array([252.0, 0.0, 251.0])  # the generations' flat magenta, as sampled


def close_keyed(path):
    """RGBA float array keyed by distance to the backdrop's colour, so pink and violet
    that are not the backdrop stay; a soft edge is unmixed from it."""
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(float)
    distance = np.sqrt(((rgb - BACKDROP) ** 2).sum(axis=2))
    alpha = np.clip((distance - 18.0) / 50.0, 0, 1)
    safe = np.maximum(alpha, 1e-3)[..., None]
    colour = np.clip((rgb - (1 - alpha[..., None]) * BACKDROP) / safe, 0, 255)
    return np.dstack([colour, alpha * 255])


def main():
    catalogue_path = ROOT / "content/catalogue.json"
    text = catalogue_path.read_text()
    data = json.loads(text)
    for item_id, (sheet, box, frame, close) in KIT_ART.items():
        name = item_id.split(".")[1]
        rgba = close_keyed(SOURCES / sheet) if close else keyed(SOURCES / sheet)
        framed(piece(rgba, box, closing=3), SIDE, 0.04).save(KITS / f"kit.{name}.png", optimize=True)
        item = next(i for i in data["items"] if i["id"] == item_id)
        for slot in ("icon", "card", "reduced_motion"):  # reduced motion: the still card
            item["assets"][slot] = write(SLOT_DIR.get(item_id, KITS) / f"{slot}.{item_id}.tres", f'''[gd_resource type="AtlasTexture" load_steps=2 format=3]
[ext_resource type="Texture2D" path="res://assets/items/kits/kit.{name}.png" id="1"]
[resource]
atlas = ExtResource("1")
region = Rect2(0, 0, {SIDE}, {SIDE})
filter_clip = true
''')
        item["assets"]["rarity_treatment"] = frame
        start = text.index('      "assets": {', text.index('      "id": "' + item_id + '"'))
        end = text.index("\n      }", start) + len("\n      }")
        text = text[:start] + '      "assets": ' + json.dumps(item["assets"], indent=2).replace("\n", "\n      ") + text[end:]
        start = text.index('      "id": "' + item_id + '"')
        flags = text.index('"artwork": ', start)
        text = text[:flags] + '"artwork": true' + text[flags + len('"artwork": false' if text.startswith('"artwork": false', flags) else '"artwork": true'):]
    catalogue_path.write_text(text)


if __name__ == "__main__":
    main()
