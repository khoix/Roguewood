# Last Light and aiming

Status **DONE** for the two selected P0 changes.

The owner selected proposals 1 and 2 from [astra35-REVIEW.md](../../astra35-REVIEW.md) and excluded music loading. The review describes the original build at `01ad3e4`. The changes are on `astra53/roguewood`.

## Integration

The branch merges cleanly with `main` at `ee66187`. It includes the two Wave 19 fixes from `0222679` (G16) and `a6c7d3c` (G18), cherry-picked as `b0b86d0` and `f51086f`. No other Wave 19 gameplay changes are included.

For Wave 19 at `aa26b2f`, those original fixes are already present. A direct merge conflicts in `throw_lab.gd` and `throw_journey.gd`. The three follow-up code and test commits `6b6e2c2`, `b17d4c6` and `187cda8` apply cleanly as a group. The documentation update depends on the original review in `b08e90d`.

## Career progress

- Last Light requires five Fading spares across the Career. Wisp offers at most four such frames per run. Practice and ordinary spares do not count.
- Loading or importing a Career checks its existing totals against cumulative goals. Newly credited historical awards use attempt ID 0, the convention for earlier progress. A saved run keeps its original shop pool. On the next run Ember and Wick are eligible from Division 1 and Ghost Ball from Division 2.
- The schedule test in `tests/mechanics_c39_test.gd` checks rule-specific objectives against the live League schedules, including resolved lane assignments, extra rules and distinct Two-Tone halves. These are upper bounds. Royal's One Shot still asks for five strikes in up to six qualifying frames. Early wins can leave fewer chances.

## Aiming

A drag updates the target and its text while preserving the hand and HUD. The HUD moves its controls only when first built or switching between one and two rows. Assist uses the target slider's existing step for both the preview and the throw. Gestures keep their full precision. Physics and gesture timing are unchanged.

## Verification

Godot 4.5.2 stable on Linux passed the unit, content and integration suites. The focused C39 checks also passed against the final schedule test.

| Check | Result |
| --- | --- |
| J03C39 | A fixture seeded four earlier Fading spares. A spare played against Wisp banked the fifth and saved the gate once. The current shop had no new gate. |
| J10 and JDATA | Career progression, legacy import, restart and resume passed. An import with six Fading spares earned Last Light once, leaving the resumed shop unchanged. |
| J02 rendered | Passed 60 drag events per orientation, magnifier tracking, hold and cancel, left-handed Assist, keyboard changes, a touch between slider steps and the compact roll. No HUD or hand controls reattached during the sweeps and the card descriptions stayed intact. |
| House sweep | At 540 × 1168, 60 native target changes caused zero reattachments of the five measured controls, down from 300 in the review. |
| JW01 in Chromium | The exported game passed the reticle drag, release, throw, save, reload, import and offline checks. The first run timed out at 1 FPS waiting for the periodic status sample. Reporting magnifier transitions immediately in QA mode fixed the wait. The web pack measured 43.49 MB. |

The remaining performance measurement needs physical phones. Record the 95th percentile of drag-to-paint and release-to-first-motion latency on iOS Safari and Android Chrome. The control counts show how much repeated UI work was removed. Software rendering in headless Chromium cannot establish the phone latency improvement.
