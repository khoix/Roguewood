# Agent task handoff — ASTRA-GUTTER, the whole-ball gutter rule

## Assignment
- **Objective:** the first port from Astra's branch (`astra53/roguewood`, plan: Astra branch review and merge plan, 2026-12-21). Astra's branch carried a request, not code: call a gutter only once the entire ball has passed the effective lane edge, in every mode (Leagues, puzzles, and later Around The World and Endless Tour).
- **Owner:** Claude. Reviewer: the repository owner, by PR.
- **State:** DONE.
- **Branch:** `claude/roguewood-wave20`, after W20-8 (PR #166) and Pattern Recognition.
- **Paths:** src/simulation/knockdown_tracker.gd (`ball_radius`, `_past_line`, both `_track_ball` and `_track_half`), src/simulation/lane_world.gd (`ball_radius()` from the ball's named collision shape, passed to the tracker); tests: simulation_test (the line on both sides: just inside, exactly on, just beyond; a ball on the lip that meets the corner pin; Narrow Lane on and past its edge), mechanics_c14 and mechanics_c43 (their synthetic gutter balls moved past the new line), physics_test `_whole_ball` (real throws); docs/decisions/002-throw-lab-physics.md, docs/CONTRACTS.md (E04 records).

## The rule
- Before any pin contact, a ball (or a split half) is out once `absf(x) > gutter_edge + ball_radius`, its own collision radius (0.108 m for every ball today). Equal still touches the line. On a standard lane: 0.63505 m from the centre, was 0.52705 m.
- Pinfall stays valid when the ball meets a pin before it crosses. A pin falling into the gutter counts as before; the ball's path decides the call.
- Unchanged: the physical lane, the launch limits, Bumper Guard (rebounds when the centre reaches the edge, before the line), the Narrow Lane rail, blasts that a gutter ball keeps, every gutter-triggered effect.
- **Narrow Lane (owner, 2026-12-21: "Keep Narrow Lane as today"):** its edge two boards in keeps the centre rule. A whole ball past it would be 0.581 m out, beyond the real edge, so Narrow Lane would no longer bite; physics_test's Narrow Lane checks fail that way.

## Evidence
- Astra's reproduction in real throws (physics_test `_whole_ball`): House Ball, straight, 70%, from −0.40 at −1° the ball rides the left lip and topples the 7 pin; from +0.40 at +1°, the 10 pin. With the centre rule both were gutter balls with the pin voided (`voided [7]`, `voided [10]`); now each counts (`fallen [7]`, `fallen [10]`, no gutter). The same check fails with the old line restored (mutation caught). A ball steered into the channel (+0.40 at +2°) is still a gutter ball with nothing credited.
- The physics digest is unchanged (75d1a3c0…): no digest throw comes near either line. Every Last Man Standing line (the ten spots) still leaves its pin and holds its recorded nudge count. The twenty patterns arrive with Pattern Recognition; physics_test replays them once this rests on that PR.
- Passed locally: `qa.py unit`, `physics`, `integration`, `slice`, and journeys J02, J03C13 (Narrow Lane), J03C43 (blasts, gutter blasts, split halves), J03C45 (Shrapnel Coat) and JPUZZLE.

## Limitations
- Around The World and Endless Tour are not on main yet (B2, B3); their ports re-run Astra's target 8 corner-pin case and JWORLD under this rule.
- The 198-shot sweep in Astra's note was Astra's, local and not repeated here; the two named shots are.
