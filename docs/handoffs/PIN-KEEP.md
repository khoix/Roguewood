# Agent task handoff — PIN-KEEP, a replaced pin is kept and plain Wood is not

## Assignment
- **Objective** (owner, 2026-12-22): "Bug: When you buy a pin and replace one, the replaced one doesn't go to reserve, it just disappears." Then: "Plain wood should never hold a reserve slot. They should just automatically fill empty slots. If a pin is in the reserve slot with none free, prompt the user on selling the reserved one to free up that slot. Wood pins also shouldn't sit in an inventory slot." and "Wooden pins should automatically feel empty rack slots, I mean."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:** src/rules/run_inventory.gd, shop.gd, tactics.gd; src/presentation/throw_lab.gd, shop_panel.gd; tests/economy_test.gd, shop_notes_journey.gd (JUI86), shop_journey.gd (J05), house_c10_journey.gd (J03C10); tools/qa.py (JUI86's captures); docs/CONTRACTS.md.

## Cause
A replaced pin went to an open reserve, but with both full it was sold. The first two pins bought sent two Wood Pins to the reserves, so from the third on a replaced pin was sold (a Ruby Pin for $2) while Wood worth $0 stayed. The notice said only "Bought Grower Pin." League and Endless shops share the rule.

## What changed
- **Plain Wood** makes way for a bought pin: it takes no reserve slot, has no Inventory tile and is not sold (so Scrap Dealer pays nothing for it). Runs saved with Wood in reserve are cleared when they open between matches, or when the match settles.
- **A rack pin moved to an empty reserve** (the Pins view) leaves a Wood Pin in its spot; that move was refused before.
- **Reserves full:** a pin bought or cast over any other rack pin asks "Reserves are full: Pick a pin to sell", on the placement sheet, before anything is paid. A reserve's pin, whose slot the replaced pin takes, or the replaced pin itself. Cancel goes back to the pin picker.
- **The notice** says what happened: "Bought Ruby Pin. Sold Iron Pin for $2; Grower Pin goes to Reserve 1."
- **A Wood Pin with a modification** is still kept in reserve, because the modification has value. It is cleared if it loses the modification there.
- **The placement sheet** grows when its text wraps, so Cancel and Confirm stay whole.

## Verification
- economy_test: placements, the sale of either pin, refusals, modified Wood, old plain Wood cleared.
- JUI86, headless and rendered: old Wood cleared on reload; the question in portrait and landscape; Cancel; the sale; the kept pin after a reload; a pin moved to an empty reserve. Captures ui86_give_up, ui86_give_up_landscape, ui86_kept.
- A scratch run of the Endless Tour's shop: four pins over one spot, the question at the fourth, both kept pins carried into the next leg.
- Also headless, PASS: unit, content, J04, J05, J03C06, J03C07, J03C10, J03C46, JTUT, JENDLESS, JUI53.
- **CI #1003** PASS on `a2b86cc` (before Foundry went live), the first five Leagues' budgets included. Foundry's budgets passed locally on a trial merge with W20-12.
- After merging main (`042445b`): unit, content, J05, J22L06, JENDLESS, JUI86, PASS.
- **Not tested:** a real phone.
