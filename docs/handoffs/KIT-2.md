# Agent task handoff — KIT-2 (kits with their own Leagues' items, and title kits for Neon and Salvage)

## Assignment
- **Objective:** Wave 18, W18-6 (Claude):
  - rework the Neon, Salvage, Royal and Court Kits so that each carries its own League's items;
  - add a title kit for Neon and for Salvage;
  - re-run Royal's balance with the new Royal Kit and revisit Mult Cap;
  - prompt and integrate the kit art.
- **Owner decisions (2026-12-08), each chosen from Claude's probes:**
  - Mult Cap 25.
  - Court Kit: "Throne + Coffers".
  - Salvage Kit "with a Chain Pin".
  - Title kits accepted, with a Chain Pin added to the Scrapyard Kit at $6.
- **Owner:** Claude. **Reviewer:** the repository owner, by PR.
- **State:** loadouts, rules, tests and balance done; **the kit art is waiting for the owner's Nano images** (docs/art/briefs/KIT-2-NANO-prompts.md).
- **Branch:** `claude/roguewood-build` (PR #110).

## The kits
| Kit | Unlock | Pins | Balls | $ |
|---|---|---|---|---|
| Neon Kit | initial | Prism at 7 and 10, Wood elsewhere | 2 Glow, 2 Hook, 2 Spare | 6 |
| Afterglow Kit (new) | `gate.neon_champion` | Tempo at 1 | 2 Laser, 2 Oilskin | 10 |
| Salvage Kit | initial | Chain at 5, Patched at 7 and 10 | 2 Hammer, 2 Hook, 2 Spare | 6 |
| Scrapyard Kit (new) | `gate.salvage_champion` | Polished at 1 to 3, Chain at 5 | 2 Rebuilt, 2 Hammer | 6 |
| Royal Kit | initial | Page at 2 and 3 | 2 Scepter, 2 Hook, 2 Hammer | 5 |
| Court Kit | `gate.royal_champion` | Throne at 1, Coffer at 7 and 10 | 2 Regent, 2 Scepter | 10 |

- **Starting kits** use their League's initial items only. Salvage has no initial ball of its own, so it keeps shared balls.
- **Title kits** also use items its rivals unlock: a champion has beaten them all. `league_spec_test`'s `_title_kit` enforces this.
- **The House and Tournament Kits** are unchanged.
- **Mult Cap is 25** (`RivalRules.MULT_CAP`). It was 20 as written, then 30 with E22-L04's interim kit. The rule texts, Lord Tally's introductions and signature, and the C29 to C33 tests say 25.
- **Catalogue:** `kit.afterglow` and `kit.scrapyard` are new kit entries, so the binder now holds 172 items (53 Locked, 119 Available). Every kit's drawback line and its batch trigger text describe its new contents.

## Probes (60 fixed-seed runs per profile; a scratch copy of slice_strategies with a kit override)
**Starting kits:**

| Variant | Accurate title | Accurate, no buying, D2 | Average title | Average D3 |
|---|---|---|---|---|
| Neon, as it was | 30% | 7% | 10% | 65% |
| **Neon: Prisms at 7 and 10, $6** | 23% | 0% | 10% | 53% |
| Salvage, as it was | 27% | 0% | 12% | 60% |
| Salvage: Iron at 1, Patched at 7 and 10, $6 | 32% | 0% | 5% | 59% |
| **Salvage: Chain at 5, Patched at 7 and 10, $6** | 28% | 7% | 5% | 55% |
| Royal Kit, cap 30 | 27% | 7% | 7% | 47% |
| **Royal Kit, cap 25** | 20% | 7% | 2% | 50% |
| Royal Kit, cap 20 | 5% (below the 6% floor) | 7% | 0% | 57% |

**Title kits** (accurate player who holds the title):

| Kit | Accurate title | Accurate, no buying, D2 |
|---|---|---|
| Tournament Kit (reference) | 22% | 10% |
| Court Kit as it was, cap 25 | 22% | 77% |
| **Court Kit (Throne + Coffers), cap 25** | 18% | 43% |
| **Afterglow Kit** | 30% | 10% |
| Scrapyard, no Chain, $10 | 25–37% | 0% |
| Scrapyard with Chain, $10 | 45–50% | 10% |
| **Scrapyard with Chain, $6** | 32% | 10% |

**The simulation is not exactly repeatable.** The same kit gave 25% and 37% in two runs, and 45%, 48% and 52% for Neon novice D1 in three runs. With 60 runs, sampling noise alone is about ±6 points. This is an E24a tooling finding: the budgets can flip near their bounds.

## Validation evidence
| Command | Outcome |
|---|---|
| `qa.py unit` | PASS. league_spec_test checks each League's kit contents. `_title_kit` checks a title kit's gate and requires its items to be initial or unlocked by the League's rivals. league_neon_test, league_salvage_test and league_royal_test check the exact loadouts. C29 checks Mult Cap 25 (140 × 25 = 3500; 1040 × 25; 70 × 25 = 1750). C31 to C33 follow `RivalRules.MULT_CAP`. Binder counts are 172 (53/119), with kit counts +2. **Mutation:** a mastery item (Alloy Pin) placed in the Scrapyard Kit fails two checks. |
| `qa.py content` | PASS. |
| `qa.py balance` | PASS, 24 of 24. Accurate titles: House 20%, Neon 23%, Salvage 38%, Royal 15%. Royal: no-buy D2 7%, average title 7%, D3 67%, novice D1 63%. **Neon novice D1 = 45%, exactly the floor** (56% at E24a). Three reruns gave 48% and 52%, against 57% for the old kit. The Prism Pins pay only on a curve, which novices throw less. |
| J22L02, J22L03, J22L04 | PASS. Each starts with its new kit. Neon and Salvage list their title kit, locked and naming its title ("Afterglow Kit · win the Neon League title"). Royal's value rack still beats the Division 7 boss at Mult Cap 25. |
| J22L01, J10, J11, J11ART, J03C29, J03C31, J03C32, J03C33 | PASS. |
| Kit art: `unit`, `content`, J22L04ART (plain and rendered), JAVS4B, J11ART | PASS, 6 of 6. The `kit2_kits_game_sizes` capture was viewed: all six kits are clean at card and icon size in their Leagues' frames. |

**CI #780 (9bd8bd3) failed JAVN4R rendered: "native paid sound consumable.steady_hand" (and charm.metronome).** It also failed 5 of 5 standalone runs locally. The Neon Kit's two Prism Pins pay on J03C18's curved strike. With the Wood Pin and the Comet Ball, they filled the four sound voices. Every item cue has priority 3, so the paid sounds of Steady Hand and Metronome were dropped. Fix (src/presentation/ability_director.gd): a rack pin's scoring ("fallen") cue plays at a priority of at most 2, so the ball, consumable and charm the player chose can take its voice. After the fix, JAVN4R rendered passed 4 of 4 standalone runs. JAVN4, JAVN5 and JAVN5R (rendered), J12 rendered, J12V08, JAVC03A, J03C18 and `unit` pass, so the four-voice limit still holds.

## Hand-off
- **Kit art (done, 2026-12-08):** the owner's Nano images K1 to K3 (docs/art/briefs/KIT-2-NANO-prompts.md) are cut by `tools/author_kit_art.py` into the Royal, Court, Afterglow, Scrapyard and Salvage Kits' art. The slots are wired and the art flags are on. The source is recorded in docs/art/ASSET-LEDGER.md ("W18-6, KIT-2"). J22L04ART captures the six kits at game sizes.
- **To KIT-1:** the six kits above, plus House and Tournament, for the pairing check.

## Limitations
- **Neon novices sit at their D1 floor.** If a later run falls below it, the remedies are one Prism Pin instead of two, or $7.
- **The title kits are not budgeted by E24a.** They were compared with the Tournament Kit only.
- **A title kit opening after a real title is shown only for the Court Kit** (J22L04). Neon's and Salvage's title kits use the same path, but the run is not repeated for them.
- **Not tried on a phone.**
