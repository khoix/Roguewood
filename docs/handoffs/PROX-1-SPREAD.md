# Agent task handoff — Spread's placement on the rack map (PROX-1 step 3)

## Assignment
- **Objective:** Wave 15, PROX-1 step 3 (docs/ideas/PROX-1.md, the owner's decision 3, 2026-11-23): "When the player attaches Spread to a pin, they also choose which neighbouring pin it spreads to. The choice is part of placing it, on the rack map, and it stays until the modification is moved or replaced. The link stays with the spot if that pin is replaced or moved."
- **Owner:** Claude. Reviewer: the repository owner, by PR.
- **State:** DONE for the mechanism. Salvage's batch writes the real Spread (`pin_mod.spread`, E17-L03b); until then a test copy stands in. Not tried on a phone.
- **Branch:** `claude/roguewood-build`.
- **Paths:** src/rules/run_inventory.gd; src/presentation/throw_lab.gd; src/presentation/shop_panel.gd; tests/shop_journey.gd (J05); tests/mechanics_c21_test.gd.

## What it does
- **The pick:** fitting a modification with `reach: "chosen_neighbour"` to a rack pin opens the placement map again.
  - Prompt: "<Spread> on the 5-pin: pick the neighbour it reaches".
  - Only that pin's neighbours can be picked, and the host pin stays bright.
  - A pick previews the modification's badge on that neighbour and reads "<Spread> reaches the 6-pin / It works on the 5-pin and this one". Confirm reads "Reach".
- **The link** (`RunInventory.mod_links`: spot → neighbour, saved as `mod_links`, additive):
  - It belongs to the spot, so it stays when the pin there is replaced or moved.
  - It reaches the scoring loadout (`pin_mod_links`, E18-C21) only while that spot's modification reaches.
  - `link_mod` refuses a spot that is not a neighbour.
- **Cancel:** Spread works on its own pin alone, and the message says so. The next shop asks again. It also asks if a Spread sits on a spot with no link, for example after a move.
- **Shown on the rack:** the shop's rack line reads "5 Wood+Spread→6".
- **On a reserve pin:** no pick (a reserve has no neighbours). On the rack it uses its spot's link, or the next shop asks.

## Checks
- **J05 (shop journey), `_spread_link`, headless and rendered:**
  - the sheet lists exactly the host's neighbours;
  - the prompt, the preview and the link via Confirm;
  - the loadout's `pin_mod_links`, the saved run and the rack line;
  - Cancel leaves it alone and is found for the next shop.
  - Capture `spread_link.png`.
- **mechanics_c21 `_inventory`:** choices, refusals, the loadout, the save round trip, a new pin keeps the spot's link, no Spread means no link, and a run without links saves no field.
- **Batch, local (2026-11-30), all PASS:** unit, J05 (headless and rendered), JTUT, JAVC04B, J11, J22L01.

## Limits
- There is no button to re-pick at will. The pick happens when fitting, and again at the next shop when a Spread has no neighbour.
- A visual link on the 3D rack or the frame review waits for Spread's art (AV-S).
