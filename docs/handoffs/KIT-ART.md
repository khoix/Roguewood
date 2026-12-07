# Agent task handoff — KIT-ART, the Neon Kit's and the Tournament Kit's art

## Assignment
- **Objective** (owner's play notes, 2026-12-07): "The artwork for the Neon Kit and Tournament Kit is needed. Output a Nano Banana prompt I can copy/paste to generate it." The owner generated the art from the prompts (docs/art/briefs/KIT-ART-prompts.md) and sent it the same day.
- **Owner:** Claude (art put in the game at the owner's hand-off, as with AV-S5). Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:** assets/items/kits/ (kit.{neon,tournament}.png, their icon/card/reduced_motion resources, sources/), tools/author_kit_art.py (new), content/catalogue.json (the two kits' asset slots and artwork flag), docs/art/ASSET-LEDGER.md.

## What changed
- **The Neon Kit:** a glossy black bag with cyan and pink neon piping holding the Hook, Glow and Spare Balls, with a card pocket and a pin charm. The generation drew two bags; the left one is used. It belongs to the House bag's family, and the right one was too wide for a square card.
  - Its pink trim is close to the magenta backdrop, so it is keyed by distance to the backdrop's own colour and its edge is unmixed. A faint pink glow stays at the edge.
- **The Tournament Kit:** a burgundy and brass case holding the Hook and Echo Balls, with gold coins and a prize envelope in the lid and a brass medallion and ribbon on the front. It uses the general magenta key.
- **Card frames:** both are wired as icon, card and reduced-motion art. The Neon Kit takes Neon's card frame; the Tournament Kit takes the House frame, as it is the House League's prize.
- **Flags:** artwork is on for both; effects and sound are not.

## Verification
- unit, content (the art and web-texture rules), integration, J04 and J22L01 (the Tournament Kit's League), J22L02 (the Neon Kit's League) and J11ART rendered (the Binder's delivered art shows): PASS.
- A render of the four kit cards side by side, House, Neon, Tournament and Salvage, inspected.
- **Not tested:** a real phone.
