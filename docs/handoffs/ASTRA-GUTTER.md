# Claude follow-up · Whole-ball gutter detection

**Open for Claude on resume.** Please address this in shared bowling physics across Leagues, Endless Tour and puzzles. This handoff records the owner's proposed change. The current build still uses the center rule.

## Requested behavior

Before first pin contact, call a gutter only once the entire ball has passed the effective lane edge. For a spherical ball in lane coordinates, use `absf(ball.x) > gutter_edge + ball_radius`. Equality still counts as touching the line. On a standard lane the House Ball threshold moves from 0.52705 m to 0.63505 m from center. Use the actual collision radius for each ball or split half.

Keep pinfall valid if the ball contacts a pin before fully crossing. Preserve existing penalties for a true gutter and existing exceptions for special effects. A pin falling into a gutter counts normally. The ball's path determines the call.

## Reproduce on Astra 2f44d25

Use a fresh wooden rack, House Ball, straight spin and 70% power. In Assist, throw from −0.40 at −1° for pin 7 or +0.40 at +1° for pin 10. Both currently topple the corner pin and restore it in House League and Around The World. At target 8, taking 7 then 10 should leave nine after the first throw, show “Knock down 1 more”, then leave eight and advance to 9. Test the reverse order too. The ±0.30 lines at the same angles already count.

In a local sweep of 198 corner shots, 42 visible falls were voided. In 36 of those, the lane still exerted an impulse at pin contact. The rendered lane and collider aligned. First pin motion and registered contact occurred on the same tick for all 42. These are controlled reproductions. The player's original throw log was unavailable.

## Implementation and verification

- Review both `_track_ball` and `_track_half` in [KnockdownTracker](../../src/simulation/knockdown_tracker.gd) and the radius and edge inputs from [LaneWorld](../../src/simulation/lane_world.gd). Keep the physical lane width, launch limits and bumper placement separate from the scoring threshold.
- Test both sides just inside, exactly at and just beyond the new threshold, plus a full crossing after pin contact. Cover Narrow Lane, Bumper Guard, split balls and gutter-triggered effects. Check that ordinary gutter balls still trip the rule before the pit.
- Verify the credited pins, voided positions, second rack and score agree. Run unit, physics, integration and the affected journeys including J02 and JWORLD. Document the change to the center rule in [ADR 002](../decisions/002-throw-lab-physics.md) and [the contracts](../CONTRACTS.md).
