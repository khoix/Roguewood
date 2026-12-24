# Agent task handoff: CHA-CHING, a cash register on every purchase

## Assignment
- **Objective** (owner, 2026-12-24): "Is there supposed to be a special sound on purchase? Like a cash register cha-ching? If not, we need one."
- **Owner:** Claude. **State:** DONE.
- **Paths:** src/presentation/throw_lab.gd (`_ring_register`), assets/audio/shop_purchase.wav, tools/author_shop_sounds.py.

## What was there
Only the Buy button's tap (UI-12). A few shop upgrades also play their item's own sound when bought; no design note asked for a purchase sound.

## What the player hears
- **Cha-ching (0.95 s)** once for each completed purchase: every kind of offer, after its place is chosen, and a Pattern Shop cast, which is paid for too. It is the same in every League.
- **Quiet:** opening an offer, Back, Cancel, a refused purchase, a reroll and a sale.
- It is a sound effect: the Sound Effects slider and Mute govern it. Ability Effects does not. An upgrade's own sound still plays with it.

## Validation evidence
| Check | Result |
|---|---|
| J05 | PASS, seen failing first: rings once on Buy and after a placement; silent on Back, Cancel, reroll, refusal and Mute |
| J03C46 | PASS, seen failing first: a Pattern Shop cast rings |
| `unit` | PASS, seen failing first: the file's length and peak |
| `content`, J06, J03C07, J03C25, J03C27, JAVN4, JAVFO3C, JAVS4UN, JAVS4UM | PASS: the shop and the upgrades' own sounds |

**Not tested:** by ear, or on a phone. Claude checked the waveform and spectrum only.
