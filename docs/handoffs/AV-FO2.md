# Agent task handoff — AV-FO2 (Foundry's art pack 2)

## Assignment
- **Objective:** Wave 20, W20-15 (LEAGUE-CHECKLIST §10): art for Foundry's other 27 items with every slot, the three mastery ribbons, both kits' cards (G8), and the effects again with the final art (G9). Every piece reviewed at full size (G10).
- **Owner:** Claude (Nano's images by the owner). **Reviewer:** the repository owner, by PR.
- **State:** DONE (2026-12-23). The owner saw it in the real game before the commit ("Yes, use it", 2026-12-22 ET).
- **Branch:** `claude/roguewood-wave20`.

## What was done
- **Images 11 to 15** (docs/art/briefs/FOUNDRY-NANO-pack2-prompts.md): one try each, all used. Small faults were fixed on the images, with no corrective prompt; the brief's "Received and reviewed" lists each one, docs/art/ASSET-LEDGER.md (W20-15) the files.
- **Items:** `python3 tools/author_foundry_art.py --pack2` cuts the 27 into `source.foundry_items_2.png` and the ribbons into `assets/clubhouse/`, and writes every slot: icon, card, frame, reduced motion. `artwork` is true for all 36 Foundry items.
- **Kits:** `python3 tools/author_kit_art.py` cuts `kit.foundry` and `kit.forge`. They needed the "edges" key: the close key left a magenta hairline on dark iron.
- **On the lane, in code:** the Wrecking Ball (battered iron, dents, rust, its lug and chain), the Cannonball (soot black, a casting seam, an ember scorch), and Hot Iron's glowing brand on whichever ball carries it.
- **A fault from pack 1 fixed:** the Counterweight painted finger holes beside the ball's own.
- **Three card texts:** "Barely hooks (0.5×): And a pin…" and two like it now read ", and".

## Calls made
- **Kept as Nano drew them:** Quench's iron rod (not a pin), the Powder Keg's two hoops (not four), Heavy Hitter's three pins (not two). Each still says what it is.
- **The brand sits above the grip,** in the bowler's view, and once behind, so it streams past as the ball rolls. It does not flicker, so Reduced Motion needs nothing else.

## Validation evidence
| Check | Result |
|---|---|
| `import`, `unit`, `content`, `integration`, `physics` | PASS; physics digest `75d1a3c0…` unchanged. league_foundry_test asks for every slot of the 33 items cut here and in pack 1, each its own cell, the ribbons, the kits and the seven in-play looks; it failed 35 times before the art, clubhouse_test 3 times. |
| J22L06ART headless and rendered | PASS: the 27 items and both kits at the game's sizes, the ribbons, the three new lane looks. |
| JAVFO2B headless and rendered (new) | PASS: the Wrecking Ball, the Powder Room and both kits in the Binder, portrait and landscape. |
| JAVFO3A–D rendered (G9) | PASS with the real icons in every cue. |
| J22L06, J10, J11 | PASS |
| Mutations | Seven, all caught: a look worn by the wrong ball, two items on one cell, a kit showing the other, a missing ribbon, a look that moves, Hot Iron without its glow, and the brand never laid. |
| Web pack | index.pck 45.76 MB of the 50 MB soft limit (44.51 before; JW01 and JW02 pass). |

## Known limits
- **No phone test** of the new lane looks: the owner's check of the whole League (W20-18).
- **A kit's page in the Binder shows "–"** where an item's effect goes, for every kit in the game (not new). Its tradeoff line is there.
