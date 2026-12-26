# Agent task handoff — STAGES, every League's own lane side (owner, 2026-12-25)

## Assignment
- **Owner:** Claude, from the owner, about the Nature pictures: "The stage alongside the lane in the images looks a lot like all the other stages. Do all of the stage lanes look about the same with little various? If so, that needs to be corrected."
- **State:** DONE; the owner picked all four from pictures (2026-12-25 ET: "Yes, use them all"); PR #228, merged 2026-12-26. Not tried on a phone.
- **Paths:** `src/presentation/alley_sides.gd` (new), `src/presentation/alley_interior.gd`, `tests/lane_sides_test.gd` (new, in `qa.py unit`), `tests/backdrop_journey.gd` (JUIA8 `_own_sides`).

## What was wrong
Neon and Salvage had lane sides of their own. Royal, Spectral, Foundry and Nature wore the House's: its rail, lantern posts and planters, recoloured, in the House's order through the Divisions.

## What changed
Each of the four has its own edge, lights, floor and hangings, and in every Division the things from that Division's painted room (`assets/leagues/*/environment.gd`) stand along both shoulders.

| Room | Nature | Royal | Spectral | Foundry |
|---|---|---|---|---|
| Edge | logs, a creek, a fence or a hedge | velvet ropes | an iron fence | a pipe with red valves |
| Floor | the wood's floor | chequered marble or carpet | flagstones | iron setts, some hot |
| 1 | signposts | marble pillars | chairs under dust sheets | time clocks |
| 2 | ferns | treasure chests | piles of books | pattern shelves |
| 3 | rain buckets | velvet chairs | tarnished mirrors | cupola furnaces |
| 4 | mossy falls | easels | frozen palms | rollers |
| 5 | toadstools | banners | séance tables | slag heaps |
| 6 | hives | mirrors | organ pipes | boilers |
| 7 | apple trees | bookcases | stopped clocks | racks of glowing pins |
| 8 | frosted briar arches | crowns on cushions | bells | blast doors |
| Championship | the great oak's roots | golden thrones | ice crystals | crucibles and molten iron |

- **House, Neon and Salvage are unchanged:** their meshes and material settings hash the same as before in all 27 rooms.
- **How it is drawn:** boxes in the alley's own merged meshes, one draw per colour. `_box` can now be turned any way (`_slab`) and drawn at a scale (`_frame`). Pieces take a little light of their own colour (`Sides.LIFT`), because the lane's cool light left them dark.
- **To add a League:** an edge, a light, nine features, `floor_look` and `palette` in `alley_sides.gd`, and its name in `LEAGUES`. The unit test fails while two rooms, or two Leagues in one room, share a shape.

## Checks
- **`lane_sides_test` (unit):** in every League and room, no broken corner, nothing over the lane or its gutters, no part without a colour; the four Leagues' nine rooms and nine floors all differ; no two Leagues share a lane side; at most 14,000 triangles and 24 draws (most today: 11,976 triangles). 5 of 5 mutations caught.
- **JUIA8:** the 36 rooms have no collision and no face on a pin-deck wall's face (the flicker of UI-A8b), and their cost per frame is close to the House's: 39 to 44 ms against 33 in software drawing, on a busy machine.
- **J22L04ART to J22L07ART:** rendered, every room upright and sideways.
- Looked at by eye: all 36 rooms upright and sideways, and a ball rolling down four of them.
- Building a room takes 21 to 34 ms here, against 15 to 20 before; it happens once a match.

## For the owner
- The owner saw before-and-after pictures and every room before anything was committed, and picked "Yes, use them all" (2026-12-26).
