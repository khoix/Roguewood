# Nature League kits for Nano (W21-16)

The Meadow Kit and the Grove Kit, one image each (images 15 and 16, after pack 2's 11 to 14). They are the last pictures the Nature League needs.

**Why two images, not one sheet:** Foundry's two kits shared a sheet, and Nano put wrong balls and pins in both. Here each kit gets its own picture and a reference with only its own pieces.

## How to run each
- Google AI Studio, Nano Banana Pro (Gemini 3 Pro Image), resolution 2K, aspect ratio **1:1**.
- Attach the two references each image lists, **in that order**.
- Up to three tries each; send every version you'd consider, and say which you prefer.
- Either image can go first. Name the downloads kit_meadow.png and kit_grove.png.

| Kit | Holds | Starts with |
|---|---|---|
| Meadow Kit (the League's starting kit) | An Orchard Pin at 1, Clover Pins at 2 and 3, a Honeycomb Pin at 5 (Wood elsewhere); two Acorn, two Hook and two Hammer Balls | $6 |
| Grove Kit (Nature's title kit) | A Mushroom Pin at 1 (Wood elsewhere); two Heartwood and two Homing Balls | $6 |

## References
| File | What it is |
|---|---|
| ref-kits.png | Eight kits from the other Leagues: the style, view and scale |
| ref-meadow-items.png | Top row: Orchard Pin, Clover Pin, Honeycomb Pin. Bottom row: Acorn Ball, Hook Ball, Hammer Ball |
| ref-grove-items.png | Mushroom Pin, Heartwood Ball, Homing Ball |

---

## Image 15: the Meadow Kit → kit_meadow.png
Aspect ratio 1:1. Attach: ref-kits.png, ref-meadow-items.png

```
The first attached image shows eight equipment kits from Roguewood, a pixel-art bowling roguelike: cases, bags, a drawer, a cabinet and a forge, each drawn open with the balls and pins it holds. Match their art style exactly: hard-edged pixel art with visible square pixel steps on every outline and no smooth anti-aliasing, a dark outline, rich dimensional shading built from crisp square pixel clusters, the same three-quarter view from slightly above, lighting from the upper left, level of detail and scale. The second attached image shows the six pieces that go inside the new kit. Top row, left to right: the Orchard Pin (ivory, wound with an apple branch), the Clover Pin (ivory, with a big green four-leaf clover) and the Honeycomb Pin (its body made of golden honeycomb). Bottom row, left to right: the Acorn Ball (a giant acorn with a scaly cap), the Hook Ball (dark teal with a gold crescent) and the Hammer Ball (steel crossed by riveted copper bands). Copy these designs exactly, with the same colours and markings.

Make ONE new kit for a forest League: the MEADOW KIT, a gardener's trug. It is a wide, shallow, open basket of weathered grey-brown wooden slats with a single tall curved handle of bent wood across the middle, held by two iron nails at each end. The basket is packed to the brim with a thick square of living meadow turf: short bright green grass, a few tiny white daisies, dark soil showing at the edges.

Inside, standing upright in the grass at the back, are exactly FOUR pins in a row: a Clover Pin, the Orchard Pin, the Honeycomb Pin and a second Clover Pin. In front of them, half-sunk in the grass, are exactly THREE balls in a row: the Acorn Ball on the left, the Hook Ball in the middle and the Hammer Ball on the right. Every pin and every ball can be seen and told apart; the handle passes behind the pins and hides none of them. A small stack of gold coins sits in the front corner of the turf.

The kit must look clearly different from every kit in the first image. Draw only this one kit. It fills about 80% of the picture's height, centred, with clear empty space all around it; nothing touches the edges and nothing floats loose beside it. It stands on nothing: no floor, no grass around it, no shadow. Use no pink, purple, violet or magenta anywhere on it. Background: flat, solid pure magenta (#FF00FF) everywhere outside the kit, and in any gap you can see through, with no gradient, glow, vignette, loose leaves, insects, borders or dividers. No text, letters, numbers, labels or frames.
```

## Image 16: the Grove Kit → kit_grove.png
Aspect ratio 1:1. Attach: ref-kits.png, ref-grove-items.png

```
The first attached image shows eight equipment kits from Roguewood, a pixel-art bowling roguelike: cases, bags, a drawer, a cabinet and a forge, each drawn open with the balls and pins it holds. Match their art style exactly: hard-edged pixel art with visible square pixel steps on every outline and no smooth anti-aliasing, a dark outline, rich dimensional shading built from crisp square pixel clusters, the same three-quarter view from slightly above, lighting from the upper left, level of detail and scale. The second attached image shows the three pieces that go inside the new kit, left to right: the Mushroom Pin (an ivory pin wearing a red mushroom cap with cream spots, small mushrooms at its foot), the Heartwood Ball (polished red wood showing a pale round of tree rings, with one green leaf) and the Homing Ball (slate blue with a green band, two dark bars and a curved cream arrow). Copy these designs exactly, with the same colours and markings.

Make ONE new kit for a forest League, the champion's kit, grander than the others: the GROVE KIT, a chest made from a great old oak stump. The stump is short and wide, with thick ridged bark and four stout roots for feet, bound round its top and its base with two hoops of polished gold. A round door of oak, showing its tree rings and with a gold ring for a handle, stands wide open on the left. The hollow inside is lined with soft deep-green moss and lit a warm amber, painted as solid colour.

Inside the hollow, side by side on the moss, are exactly TWO balls: the Heartwood Ball on the left and the Homing Ball on the right, both large and fully in view. On the stump's flat top, which shows wide pale tree rings, stands exactly ONE Mushroom Pin in the middle, with a small wreath of golden autumn oak leaves lying round its foot and a short stack of gold coins to its right. A little ivy climbs one side of the bark.

The kit must look clearly different from every kit in the first image. Draw only this one kit. It fills about 80% of the picture's height, centred, with clear empty space all around it; nothing touches the edges and nothing floats loose beside it. It stands on nothing: no floor, no grass around it, no shadow. Use no pink, purple, violet or magenta anywhere on it. Background: flat, solid pure magenta (#FF00FF) everywhere outside the kit, and in any gap you can see through, with no gradient, glow, vignette, loose leaves, insects, borders or dividers. No text, letters, numbers, labels or frames.
```

---

## What Claude does with them
- Checks every pin and ball against the game's own art first; a small fault is fixed on the image, anything else gets a corrective prompt.
- Cuts them out with `tools/author_kit_art.py`, wires both kits' icon, card, frame and reduced-motion slots, and checks them on the League Board and in the Binder.
- Shows the owner both in the real game before anything is committed.

## Received and reviewed (2026-12-26)
One try of each, both used. Every piece was checked at full size against the game's own art.
- **Image 15, the Meadow Kit:** four pins and three balls as asked, each matching its item. The Hook and Hammer Balls are smoother than the rest because their own item art is. Used as received; the generator's corner mark drops in the cut.
- **Image 16, the Grove Kit:** the Mushroom Pin matches, seen from a little lower, with gills. The Heartwood and Homing Balls were drawn to other designs (the Homing Ball without its two dark bars, its arrow green), so Claude set the game's own art in their places, behind the moss.
- The owner saw both cut out and in the Binder, with the balls before and after: "Yes, use both".
