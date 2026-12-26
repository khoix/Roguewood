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

W19-13 (AV-SP2, G8; docs/art/briefs/SPECTRAL-NANO-pack2-prompts.md, images 13 and 14)
adds the Spectral Kit (a carpetbag) and the Séance Kit (a spirit cabinet), Nano's, kept
in assets/items/kits/sources/SPECTRAL-NANO-*.webp. Nano drew the cabinet on a wooden
floor; `floor_cut` takes the floor out (it is flooded in from the image's sides and
foot through its brown boards, their shadows and its top edge's blend with the backdrop,
stopped by the pieces' near-black outlines and their own colours).

W20-15 (AV-FO2, G8; docs/art/briefs/FOUNDRY-NANO-pack2-prompts.md, image 15) adds the
Foundry Kit (a casting flask) and the Forge Kit (a portable forge), Nano's, side by side in
assets/items/kits/sources/FOUNDRY-NANO-kits.webp, with the pieces Nano mixed up set right by
Claude from the game's own item art (recorded in the brief). Their outlines are dark and the
Tempered Pins violet, so only the edges next to the backdrop are unmixed (the item sheets' key).

KIT-NA (W21-16, G8; docs/art/briefs/NATURE-NANO-kits-prompts.md, images 15 and 16) adds the
Meadow Kit (a gardener's trug) and the Grove Kit (a chest in an oak stump), Nano's, one image
each; the Grove Kit's two balls are the game's own item art, set in by Claude.

    python3 tools/author_kit_art.py      # needs numpy, Pillow and scipy
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

import author_royal_art as royal
from author_salvage_s5_art import framed, keyed, piece, write

ROOT = Path(__file__).resolve().parents[1]
KITS = ROOT / "assets/items/kits"
SOURCES = KITS / "sources"
SIDE = 1024
KIT_ART = {  # id -> (raw sheet, bounds of the piece, rarity treatment, close key: True, False or "edges")
    "kit.neon": ("KIT-ART-neon.webp", (0, 0, 1540, 1184), "res://assets/items/neon/rarity_treatment.ball.glow.tres", True),
    "kit.tournament": ("KIT-ART-tournament.webp", (0, 0, 2048, 2048), "res://assets/items/kits/house-frame.tres", False),
    # KIT-2 (W18-6)
    "kit.royal": ("KIT-2-K1.webp", (0, 0, 1400, 1536), "res://assets/items/royal/rarity_treatment.pin.page.tres", True),
    "kit.court": ("KIT-2-K1.webp", (1400, 0, 2752, 1536), "res://assets/items/royal/rarity_treatment.pin.page.tres", True),
    "kit.afterglow": ("KIT-2-K2.webp", (0, 0, 1376, 1536), "res://assets/items/neon/rarity_treatment.ball.glow.tres", True),
    "kit.scrapyard": ("KIT-2-K2.webp", (1376, 0, 2752, 1536), "res://assets/items/salvage/rarity_treatment.kit.salvage.tres", True),
    "kit.salvage": ("KIT-2-K3.webp", (0, 0, 2048, 2048), "res://assets/items/salvage/rarity_treatment.kit.salvage.tres", True),
    # W19-13 (AV-SP2, G8): Spectral's two kits, in Spectral's card frame
    "kit.spectral": ("SPECTRAL-NANO-kit_spectral.webp", (0, 0, 2048, 2048), "res://assets/items/spectral/rarity_treatment.ball.revenant.tres", True),
    "kit.seance": ("SPECTRAL-NANO-kit_seance.webp", (0, 0, 2048, 2048), "res://assets/items/spectral/rarity_treatment.ball.revenant.tres", True),
    # W20-15 (AV-FO2, G8): Foundry's two kits (one image), in Foundry's card frame
    "kit.foundry": ("FOUNDRY-NANO-kits.webp", (0, 0, 1376, 1536), "res://assets/items/foundry/rarity_treatment.pin.tempered.tres", "edges"),
    "kit.forge": ("FOUNDRY-NANO-kits.webp", (1376, 0, 2752, 1536), "res://assets/items/foundry/rarity_treatment.pin.tempered.tres", "edges"),
    # W21-16 (G8): Nature's two kits, in Nature's card frame
    "kit.meadow": ("NATURE-NANO-kit_meadow.webp", (0, 0, 2048, 2048), "res://assets/items/nature/rarity_treatment.pin.orchard.tres", "edges"),
    "kit.grove": ("NATURE-NANO-kit_grove.webp", (0, 0, 2048, 2048), "res://assets/items/nature/rarity_treatment.pin.orchard.tres", "edges"),
}
FLOORS = {"kit.seance": 1534}  # the first row of a floor Nano drew under the kit (its blended top edge)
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


def floor_cut(rgba, top):
    """The wooden floor below row `top` made transparent: flooded from the sides and the
    foot through brown (boards, seams, cast shadows), never through a near-black outline
    or a piece's own colours."""
    from scipy import ndimage
    r, g, b = rgba[..., 0], rgba[..., 1], rgba[..., 2]
    brown = (r > b + 15) & (r >= g) & (r + g + b > 100)
    brown[:top] = False
    edge = (r + g + b > 100) & (g < 60)  # the floor's top edge, blended with the backdrop
    edge[:top] = False
    edge[top + 2:] = False
    brown |= edge
    seeds = np.zeros_like(brown)
    seeds[top:, :4] = True
    seeds[top:, -4:] = True
    seeds[-4:, :] = True
    labels, _ = ndimage.label(brown)
    floor = np.isin(labels, np.unique(labels[seeds & brown]))
    out = rgba.copy()
    out[..., 3] = np.where(floor, 0, out[..., 3])
    return out


def main():
    catalogue_path = ROOT / "content/catalogue.json"
    text = catalogue_path.read_text()
    data = json.loads(text)
    for item_id, (sheet, box, frame, close) in KIT_ART.items():
        name = item_id.split(".")[1]
        if close == "edges":
            rgba = royal.key(np.asarray(Image.open(SOURCES / sheet).convert("RGB")).astype(np.float32), local=True)
        else:
            rgba = close_keyed(SOURCES / sheet) if close else keyed(SOURCES / sheet)
        if item_id in FLOORS:
            rgba = floor_cut(rgba, FLOORS[item_id])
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
