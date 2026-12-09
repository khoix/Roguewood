# Agent task handoff — PIN-PICK, pins are chosen on the Pins view

## Assignment
- **Objective** (owner's play notes, 2026-12-09, on Royal Decree's list of ten pin buttons): "no feature should ever use this format of selecting a pin again unless explicitly requested. If a pin needs to be selected from the rack, use the pin view and modify it as needed." And: "the pin view shouldn't show pins not currently up in-game unless it makes sense for the mod/feature."
- **Owner:** Claude. **State:** DONE (W18-8a).
- **Paths:** src/presentation/pins_view.gd, throw_lab.gd, tactic_sheet.gd; tests/tactics_c06_journey.gd, royal_c32_journey.gd, salvage_c27_journey.gd, salvage_s4_refit_journey.gd.

## What changed
- **The Pins view asks questions** (`PinsView.open_pick(rack, reserves, question, allowed, hint, choose_text, source)`): the question is the title over the same rack map and reserves. Only the places in `allowed` can be tapped (the others are dimmed). A tap rings the pin and reads its rules; a named button answers (`picked`), and Cancel, the scrim or the cancel key closes it (`pick_cancelled`). A second question's first answer (`source`, the pin that moves) stays bright and ringed.
- **Every pin question uses it** (`ThrowLab._ask_pins`):
  - Royal Decree: the ten pins, then Double.
  - Nudge: the standing pins that can move, then the empty spots beside the chosen one, then Move Here.
  - Reserve Call: the reserves holding a pin, then the rack pin it stands in for, then Swap In.
  - Strip and Refit: the modified pins, then the pins without a modification, then Refit.
- **The list sheet keeps only confirmations** (Rule Waiver, Quick Fix, Second Audience); its Nudge diagram is gone.
- **Pins shown in play:** the pins down this roll are empty spots ("empty, its pin is down this roll") and cannot be chosen, in a question and in the hand's Pins view during aim. Strip and Refit shows the full rack, as its modification stays for the run; between frames and in the shop the full rack shows.
- The rules are recorded under "Standing user preferences" in docs/AI-HANDOFF.md.

## Validation evidence
| Command | Outcome |
|---|---|
| `qa.py batch` unit, J03C06 (+rendered), J03C26, J03C27, J03C32 (+rendered), JAVR4C, JUI53, JUI86, JAVS2, JAVS4, JAVS4TE/TK/TM, J05 | PASS |
| J03C32 | Royal Decree asks on the Pins view (no list sheet), offers the ten standing pins, reads pin 7 and readies Double; capture `c32_decree_pick`. |
| J03C06 | Reserve Call offers the reserve holding a pin, then the ten rack pins; on roll 2 the hand's Pins view and Nudge show the pins down as empty spots; Nudge offers exactly the movable pins, then exactly the adjacent empty spots, with the mover ringed; capture `c06_nudge_chooser`. |
| J03C27, JAVS4T* | Strip and Refit picks pin 8, then pin 1; Cancel on the second question keeps the run and the card. |
| Mutation | The hand's Pins view showing the full rack during aim fails J03C06 ("the hand's Pins view shows only the pins still up"). |

## Limitations
- Not tried on a phone.
