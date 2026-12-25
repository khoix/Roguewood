# Agent task handoff: CRASH-2, uses of freed objects (W21-19, first part)

## Assignment
- **Objective** (from W21-1's finding, docs/handoffs/CRASH-1.md): a script that uses an object already freed only prints an error in the test build, and can stop a released one. Search the game for such uses without waiting for the next crash.
- **Owner:** Claude. **State:** the search and its one fix are DONE. **W21-19 stays open:** the owner's crashes are not explained by this (one was in a seed run; this needs the tutorial). Crash Record still has to name them.
- **Paths:** `src/bootstrap/bootstrap.gd`, `src/platform/graphics.gd`, `tests/tutorial_journey.gd` (JTUT), `tests/perf8_test.gd`.

## Found and fixed
1. **COACH-CARD: the lane went dead, or the game ended, after the tutorial's Keep Practising.** The coach was freed, but its card stayed in `ThrowLab.chrome`, the controls a touch asks about. The next touch on an aiming lane asked the freed card.

   | Build | That touch, before | After the fix |
   |---|---|---|
   | Test | an error line; the game goes on | nothing |
   | Release, Linux | the process ends (3 of 3) | the ball is picked up (3 of 3) |
   | Release, Web (Chromium) | the engine traps at every touch on the lane; the picture still moves, nothing can be thrown | 21 touches, no trap |

   `Bootstrap._drop_coach` now takes the card out of the lane's list first; all three places that freed the coach use it. The menu's and Retry's buttons stay in the list too (the coach's list had left Retry's out).
2. **The Performance Log asked about a freed lane's view** ("Parameter viewport is null", at a long frame after a lane was gone). Harmless, but it would have stood in the Crash Record as the last error. `Graphics` keeps the view and checks it.

## How it was searched
- **By reading:** every `free` and `queue_free` in `src`, what else holds the thing freed, every `await`, timers, deferred calls and the browser's callbacks (`clip.gd`, `data_files.gd`).
- **By playing:** random taps, throws, exits, turns and pauses in the real game, up to a minute a run: 39 runs (27 in the test build, 12 in the release), all six Leagues, seed runs, Endless Tour legs, puzzles, the tutorial and practice; the awards came up in one run only. No crash. The last 14 also walked every script's variables for a freed object still held. Besides the two above it found four, each checked with `is_instance_valid` before use: `LaneWorld.aim_ball`, `Clubhouse._preview_from`, `CardInspector._origin`, `Bootstrap._tour_board`.
- **What is safe in a release build** (measured, Web and Linux): `if x`, `x != null` and `is_instance_valid(x)` are all false for a freed object. The danger is a use with none of them, above all in a list.

## Limits
- The random play never came upon COACH-CARD itself; reading did. So a clean run is weak evidence.
- The released game also logs "focus_entered is already connected" and its like, not seen in the test build. No crash followed; the source was not found (the engine's own popup code is a guess).
- Native play cannot reach what only a browser does, and nothing here was tried on a phone. Lost graphics contexts and memory remain likely causes of the owner's crashes.

## Validation evidence
| Check | Result |
|---|---|
| JTUT: Keep Practising from the last card, then a touch picks the ball up | fails before the fix with the crash's own call stack; PASS after |
| `unit` (perf8_test: a freed lane's view) | engine error before; PASS after |
| Release exports, Linux and Web, driven through the same touch | as in the table |
