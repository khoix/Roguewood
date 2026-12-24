# Agent task handoff: CHA-CHING, a cash register on every purchase

## Assignment
- **Objective** (owner, 2026-12-24): "Is there supposed to be a special sound on purchase? Like a cash register cha-ching? If not, we need one."
- **Owner:** Claude. **State:** DONE.
- **Paths:** src/presentation/throw_lab.gd (`_ring_register`), assets/audio/shop_purchase.wav, tools/author_shop_sounds.py.

## What was there
Only the Buy button's tap (UI-12). A few shop upgrades also play their item's own sound when bought; no design note asked for a purchase sound.

## What the player hears
- **Cha-ching (0.75 s)** once for each completed purchase: every kind of offer, after its place is chosen, and a Pattern Shop cast, which is paid for too. It is the same in every League.
- **Quiet:** opening an offer, Back, Cancel, a refused purchase, a reroll and a sale.
- It is a sound effect: the Sound Effects slider and Mute govern it. Ability Effects does not. An upgrade's own sound still plays with it.

## The owner's note on the first version
"The cha-ching needs to be slightly shorter with less treble and more bass." (2026-12-24): 0.95 s became 0.75 s, the bell came down from 2093/2637 Hz to 1568/1976 Hz, the coins and drawer noise softened, and the drawer lands with a thump at 130 Hz. The owner heard a preview: "That's perfect. Ready to commit."

## Validation evidence
| Check | Result |
|---|---|
| J05 | PASS, seen failing first: rings once on Buy and after a placement; silent on Back, Cancel, reroll, refusal and Mute |
| J03C46 | PASS, seen failing first: a Pattern Shop cast rings |
| `unit` | PASS, seen failing first: the file's length and peak |
| `content`, J06, J03C07, J03C25, J03C27, JAVN4, JAVFO3C, JAVS4UN, JAVS4UM | PASS: the shop and the upgrades' own sounds |

**Not tested:** in play on a phone. The owner approved the sound from a preview file.
