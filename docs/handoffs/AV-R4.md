# Agent task handoff — AV-R4 (Royal items' effects and sounds)

## Assignment
- **Objective:** Wave 18, W18-8 (Claude, as W17-2 was for Salvage's mastery items): activations and sounds for Royal's 27 items and the kits, with Reduced Motion; `effects_audio` set where they land; journeys in the real game. Royal's music (done 2026-12-09) and the owner's phone check are the rest of W18-8.
- **Owner:** Claude. **Reviewer:** the repository owner, by PR.
- **State:** DONE (2026-12-09) for the effects and sounds. The owner's phone check of the Royal League remains (W18-8).
- **Branch:** `claude/roguewood-build`.

## What changed
- **`src/presentation/royal_events.gd` (new):** a read-only projection of the Royal items' paid resolver events, by effect index (the shared `owners` map) or Charm slot. Nothing rescored, no inventory read.
  - Multi-effect items cue their signature effect: the Throne Pin's head-spot 40, the Coffer Pin's purse, the Signet Pin's neighbours, Heirloom's +60 (drawn with its −2 Mult). Bookends and Coronation cue each effect that pays.
  - Royal Decree's score cue comes from the doubled event itself (`decreed_from`); the Page Pin's from the spot it copied (`copy_spot`).
  - Each cue carries its counted spots (`positions`) for the score rack's rings: head pin, back row, corners, cleared rows, the Page's copied spot, the Signet's neighbours, the decreed pin.
- **`src/presentation/ability_director.gd`:** Royal's cues replace the generic Charm and modification cues for these items. A claimed event drops its host's generic cue, as W17-2 did. Counted spots ring on the rack.
- **`src/presentation/royal_glyph.gd` (new):** the cues: the item's icon, a gold motif or short label inside the 64 px box, and the payment ("+35 VALUE", "×2 MULT", "+$3"). Still under Reduced Motion or flash.
- **`src/presentation/royal_shop.gd` (new):** Royal Warrant cues for each visit or reroll whose first offer it drew (the shop's selection log), naming the item; Treasury cues when its counted pins raised a settlement's interest (the ledger's interest entry and the settlement's own numbers), with the pins and dollars. One at a time; a restored shop or a new attempt sets its baseline first, so nothing replays.
- **`src/presentation/tactical_art.gd`:** Second Audience and Royal Decree pass their action to the played cue ("2ND ROLL", "PIN n"), and the hand's marker names them for the frame ("Royal Decree · pin 7's Value ×2 · THIS FRAME ONLY").
- **`tools/author_royal_audio.py` (new):** 27 original foley sounds from `tools/author_foley.py` (brass, glass, paper, wood, cloth, coin), the activation styles (`assets/items/royal/activation.*.tres`), the catalogue's `activation` and `sound` slots and `effects_audio` true. Manifest `assets/audio/royal_sources.json`; ASSET-LEDGER "W18-8".
- **Kits:** no activation or sound (a kit has no ability), as for every kit.

## Validation evidence
| Check | Result |
|---|---|
| `unit`, `content` | PASS |
| JAVR4A–D headless and rendered (new; on J03C30–C33's runs) | PASS. Every Royal cue on screen is checked against its event: Reduced Motion, the icon, a captioned payment, the rack rings, and each item's count (the Coffer's $5 steps, Rank and File's rows, Grace's pins, Regalia's materials, Royal Mint's $1–3, the Decree's doubling, the Signet's neighbours, the Page's copied neighbour, Bookends' paying end). Every cue plays its sound or was skipped. All 27 cue in the four runs. A skipped or muted replay is silent (JAVR4B). JAVR4C: the Warrant at every shop, again after the reroll; the Treasury at the shop where it raised the interest; Decree and Second Audience when played. |
| J03C30–C33, J22L04, J05, JAVS5E, JAVN4R | PASS |
| Mutation | Without the Decree's projection, JAVR4C fails ("consumable.royal_decree cued in the run"); with the Coffer cueing its flat +5, JAVR4B fails ("the Coffer Pin counts $5 steps"). |

- **Not verified here:** how the sounds and cues feel on a phone. That is the owner's phone check (W18-8).

CI: JAVR4A–D in "Royal items' effects and sounds (AV-R4)" (art shard).
