# Kit art: the Neon Kit and the Tournament Kit (KIT-ART)

Owner's play notes, 2026-12-07: "The artwork for the Neon Kit and Tournament Kit is needed. Output a Nano Banana prompt I can copy/paste to generate it."

Two kits have no art yet (`content/items/*` artwork false, empty assets):
- **Neon Kit** (`kit.neon`, Neon League's starting kit): Hook Ball ×2, Glow Ball ×2, Spare Ball ×2; $6.
- **Tournament Kit** (`kit.tournament`, unlocked by winning the House League): Hook Ball ×2, Echo Ball ×2; $10 (fewer balls, more money).

How to run each:
- Google AI Studio, Nano Banana Pro (Gemini 3 Pro Image).
- Aspect ratio 1:1, resolution 2K.
- Save with AI Studio's download button on a computer if you can (a PNG).
- Up to three tries each; send every version you'd consider, and say which you prefer.

Attach to both: ref-1-kits.png (the House Kit bag and the Salvage Kit case). Then the kit's own balls: ref-2-neon-balls.png (Hook, Glow, Spare) for the Neon Kit; ref-3-tournament-balls.png (Hook, Echo) for the Tournament Kit.

Once in, Claude cuts each out and wires it as the kit's card, icon and rarity treatment (as `assets/items/salvage/*.kit.salvage.tres` does for the Salvage Kit).

---

## Image 1: the Neon Kit

Attach: ref-1-kits.png, ref-2-neon-balls.png

```
The first attached image shows two "kits" from Roguewood, a pixel-art bowling roguelike: a navy leather bowling bag (left) and a rusty scrapyard case (right). Each kit is a container holding the starting bowling balls of a League. Match their art style exactly: hard-edged pixel art with visible square pixel steps on every outline and no smooth anti-aliasing, a dark outline around the object, rich dimensional shading built from crisp pixel clusters, the same three-quarter view, lighting from the upper left, level of detail and scale.

Make ONE new kit, the NEON KIT, for a 1980s neon bowling alley League: a glossy black vinyl bowling bag with rounded ends, edged with glowing neon tube piping in hot magenta and electric cyan, chrome zips and buckles, and a small lightning-bolt chrome badge on the front. The bag is open at the top and holds three bowling balls side by side, copied from the second attached image: the dark teal Hook Ball with its gold crescent sweep, the translucent jade Glow Ball with its glowing swirl, and the dark teal Spare Ball with its cream stripe. A front pocket holds a short fan of playing cards with violet and teal backs. A small chrome bowling-pin charm hangs from one zip pull. Give the neon trim a soft glow that stays inside the outline.

One object only, centred, filling about 80% of the square. Bold, chunky silhouette that stays readable at 48 pixels. Flat solid magenta (#FF00FF) background with no shadow, gradient, floor or scenery. No text, letters, numbers or logos.
```

---

## Image 2: the Tournament Kit

Attach: ref-1-kits.png, ref-3-tournament-balls.png

```
The first attached image shows two "kits" from Roguewood, a pixel-art bowling roguelike: a navy leather bowling bag (left) and a rusty scrapyard case (right). Each kit is a container holding the starting bowling balls of a League. Match their art style exactly: hard-edged pixel art with visible square pixel steps on every outline and no smooth anti-aliasing, a dark outline around the object, rich dimensional shading built from crisp pixel clusters, the same three-quarter view, lighting from the upper left, level of detail and scale.

Make ONE new kit, the TOURNAMENT KIT, a champion's kit won by taking a League title: a premium hard-shell bowling case in deep burgundy leather with polished brass corners, brass clasps and a brass carry handle, its lid open. Inside, in fitted cream satin hollows, sit just TWO bowling balls, copied from the second attached image: the dark teal Hook Ball with its gold crescent sweep and the ivory Echo Ball with its teal and gold rings. Tucked in the lid: a small stack of gold coins tied with a ribbon and a folded prize envelope, showing this kit trades balls for money. On the front of the case, a round brass medallion with a tiny laurel wreath and a bowling pin (no letters). A short red and gold tournament ribbon hangs from the handle.

One object only, centred, filling about 80% of the square. Bold, chunky silhouette that stays readable at 48 pixels. Flat solid magenta (#FF00FF) background with no shadow, gradient, floor or scenery. No text, letters, numbers or logos.
```
