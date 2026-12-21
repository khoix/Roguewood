# Around The World · Classic

**Open for Claude on resume** · [Whole-ball gutter detection across all modes](ASTRA-GUTTER.md). Includes the target 8 corner-pin reproduction.

The [proposal](../../astra-around-the-world.md) landed first in 6f5cf49. Pick **Puzzle Challenge → Around The World**. This is a separate challenge on the existing practice lane. The League carousel still shows the featured Anchor goal. Use the normal hamburger for restart and Puzzle Select.

## Rules and persistence

- At 1–9 an exact leave advances immediately. Too many standing gives one more roll on the same rack. At 11–19 only an exact leave earns a spare attempt. The strike at 20 starts neither bull. A miss on either bull requires two fresh strikes.
- The rules replay one standing count per throw. The separate local file `around-world-v1.dat` holds this trace, the actual pending spare rack and personal best. A new attempt retains the best. This file is independent of the Career export.
- Open **Top 10** from completed results. The rules page keeps the primary action and Back. The optional [server board](../../server/README.md#around-the-world) ranks Classic by lowest throws in its own table. It uses the same game server, database file and origin settings as League scores. All players face a fixed circuit. Submission is voluntary and counts are self-reported.
- The crimson picker, Pixelify Sans, shared HUD, score plates, results sheet and hamburger carry over. The dartboard shows progress alongside instructions. The normal bowling score slip and strike banner stay out of this mode.

## Verification

Run `python3 tools/qa.py batch unit JPUZZLE JWORLD JENDLESS --workers 3` and `node --test server/*.test.mjs`. Run JPUZZLE and JWORLD with `python3 tools/qa.py e2e --journey JWORLD --rendered` under a display, substituting the journey name. Inspect both orientations. For the optional native posting check, run the Godot JWORLD script with a fresh save directory and an empty test server. Pass `--world-server-test --score-url=http://127.0.0.1:8080/api/scores` after the engine argument separator. This variant takes out pin 10 at target 8, resumes on the saved rack and takes out pin 7. It posts 32 throws as ABC and expects first place.

The physics journey completes 31 real throws, returns to Puzzle Select after the nine-pin leave at 11, restores the spare rack, closes both bulls and replays with the best intact. It uses a touch on the picker, keyboard Assist throws and a touch flick after replay. The local Node test returned rank 1. The Web release export and post-processing passed. Screenshots stay out of Git.

## Playtest next

The medal thresholds are provisional. A nine-pin leave worked at +0.30 position, +1° aim and 70% power with a straight ball. Eight standing required finer positioning at −0.48, +2.25° and 60%. Test unaided touch on phones before tuning awards. The automated 31 establishes feasibility. Typical completion times still need measurement.
