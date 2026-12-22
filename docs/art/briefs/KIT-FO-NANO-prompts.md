# KIT-FO kit art for Nano (Wave 20, W20-14)

The prompts for the Foundry League's two kit cards (W20-14, KIT-FO; gap G8). The art itself lands with W20-15 (AV-FO2). The loadouts are Claude's picks from the probes, the owner's to change (docs/handoffs/KIT-FO.md); if one changes, its line in the prompt changes with it before the image is run.

| Kit | Contents | Art |
|---|---|---|
| Foundry Kit (Foundry, initial) | Iron Pins at 7 and 10; two Wrecking, two Hammer and two Spark Balls; $6 | new (image F1) |
| Forge Kit (Foundry title) | Tempered Pins at 2 and 3; two Counterweights and two Wrecking Balls; $6 | new (image F1) |

**Run these after pack 2's items.** The Wrecking Ball has no art yet; W20-15 makes it. Its finished cutout goes into `ref-foundry-kit-items.png` and `ref-forge-kit-items.png`, which Claude sends with this brief then. Until it exists the kits cannot match it.

## How to run each
- Google AI Studio, Nano Banana Pro (Gemini 3 Pro Image), resolution 2K, at the aspect ratio the image names.
- Attach the references the image lists.
- Save with AI Studio's download button on a computer if you can (a PNG).
- Up to three tries each; send every version you'd consider, and say which you prefer.

## References
| File | What it is |
|---|---|
| ref-kits-all.png | The game's kits, left to right: the Tournament Kit (a burgundy case), the Neon Kit (a neon bag), the Scrapyard Kit (a riveted steel drawer), the Royal Kit (a walnut box), the Court Kit (a blue leather case), the Spectral Kit (a lilac bag) and the Séance Kit (a dark cabinet) |
| ref-foundry-kit-items.png | Iron Pin, Wrecking Ball, Hammer Ball, Spark Ball |
| ref-forge-kit-items.png | Tempered Pin, Counterweight, Wrecking Ball |

---

## Image F1: the Foundry Kit and the Forge Kit
Aspect ratio 16:9. Attach: ref-kits-all.png, ref-foundry-kit-items.png, ref-forge-kit-items.png

```
The first attached image shows seven "kits" from Roguewood, a pixel-art bowling roguelike: cases, bags, a drawer and a cabinet. Each kit is a container holding a League's bowling balls and pins. Match their art style exactly: hard-edged pixel art with visible square pixel steps on every outline and no smooth anti-aliasing, a dark outline, rich dimensional shading built from crisp pixel clusters, the same three-quarter view, lighting from the upper left, level of detail and scale. The second and third attached images show the pins and balls inside each new kit; copy their designs exactly.

Make ONE sheet with TWO new kits for an ironworks-themed League, side by side, the same size:
1. FOUNDRY KIT (left): an open-topped casting flask, the two-part moulding box a foundry pours metal into: soot-black cast iron with riveted corner straps, two stubby side handles and packed dark moulding sand inside. Three bowling balls sit half-sunk in the sand, from the second image: the dented iron Wrecking Ball with its chain lug in the middle and largest in view, the steel-and-copper Hammer Ball to its left, and the teal Spark Ball with its copper flashes to its right. Two Iron Pins (dark riveted iron pins with a copper collar) stand upright in the sand behind them, one at each end. Four gold coins lie on the rim. A faint orange glow lights the box's lower edge from within.
2. FORGE KIT (right), the champion's kit and grander than the left one: a squat portable forge on four short iron legs, built of dark firebrick banded in polished brass, its arched front open on a bed of white-hot coals. On its flat iron top, from the third image: two Tempered Pins (steel pins heat-tinted in bands of straw, purple and blue) standing side by side at the back, and two bowling balls in front of them: the grey steel Counterweight with its riveted belt and brass weight block, and the dented iron Wrecking Ball with its chain lug. A pair of blacksmith's tongs hangs from a hook on the forge's side, and a short stack of gold coins sits at one corner of the top.

The two kits must look clearly different from each other and from every kit in the first image. Each fills about 75% of its half's height, centred, with clear empty space around it; nothing touches the edges or the other kit. Background: flat, solid pure magenta (#FF00FF), with no shadow, gradient, floor or scenery. No text, letters, numbers or logos.
```

---

## What Claude does with them
- Removes the magenta, cuts each kit out, and checks it at full size and at the game's sizes (the League Board's kit card, the binder's tile).
- Wires each kit's icon, card and reduced-motion slots, sets its `artwork` flag, extends the art journey, and records the source as Nano in docs/art/ASSET-LEDGER.md.
- Shows the owner the kits in the real game before anything is committed.
