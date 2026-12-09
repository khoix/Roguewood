# Agent task handoff — FIRST-STRUCK, "fell first" is the first pin struck

## Assignment
- **Objective** (owner's play note, 2026-12-09): a pocket strike against the Herald was halved by Court Order as "pin 3 fell first, not the head pin, so the Value is halved (245 → 122.50)". The owner: "This says the head pin didn't fall first, but it definitely did."
- **Owner:** Claude. **State:** DONE (W18-8c).
- **Paths:** src/simulation/knockdown_tracker.gd, src/rules/frame_builder.gd, content/schemas/knockdown_log.schema.json; tests/mechanics_c29_test.gd, simulation_test.gd, royal_c29_journey.gd.

## Cause
The first pin down was the knockdown tracker's first credit: the first pin to tip past 45° (or leave the deck). In a pocket hit the ball meets the head pin first, but it is driven straight back and tips after the 3-pin the ball meets a moment later, so the rule named pin 3.

## What changed
- **The knockdown log keeps each pin's first contact** (`struck`, the tick the ball or a disturbed pin first touched it; optional in the schema, absent for an uncaused fall).
- **`FrameBuilder.first_fallen` is the pin struck first among those knocked down.** A tie, or a log saved before this change, keeps the knockdown order. A pin the ball meets first but that stays up does not count.
- It is the one test behind Court Order, Spearhead (`first_fallen: "self"`), the head-pin conditions (DC-R1's rack spot 1, the Scepter Ball, Coronation) and any item naming the pin that fell first, so they all agree with what the player sees.

## Validation evidence
| Command | Outcome |
|---|---|
| A probe of 48 Jolt rolls on House Oil (start, spin, power varied) | The head pin was first in 20 rolls under the old test, 31 under the new; 21 rolls changed, among them pocket strikes read as "pin 3" (the play note's case). |
| `qa.py unit` | New: a pocket strike where pin 3 tips first but the head pin was struck first reads as the head pin; struck together, the knockdown order decides; a log without first contacts keeps the knockdown order; the tracker records `struck` for contact falls and none for an uncaused fall. **Mutation:** first_fallen by knockdown order fails unit. |
| J03C29 (+rendered) | Its "pin 2 first" throw ([0.05, 0.0, 0.7]) was itself this case: it meets the head pin first and now strikes. The off-head line is [-0.1, -0.25, 0.7] (measured on the Crowned Lane: pin 2 struck first, 8 down), halved and named; the head-pin strike is not. |
| J03C30–C33, J22L04, J22L04ART, JAVR4A–D, physics, J02, J03C17 | PASS |
| `qa.py balance`, `qa.py slice` | PASS (24 of 24 budgets): Court Order is met more often now, within the budgets. |

## Limitations
- Not tried on a phone.
