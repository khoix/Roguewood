# Agent task handoff: SEED-SAVE, a seed run can be continued

## Assignment
- **Objective** (owner's play note, 2026-12-24): "A game crashed while I was trying a seed, and I was given no opportunity to resume the game after restart. Typically there is a continue run option."
- **Owner:** Claude. **State:** DONE for the lost run. The crash itself was not reproduced (below).
- **Paths:** src/bootstrap/bootstrap.gd (`_continue_seed`, `_place_seed_action`), src/presentation/throw_lab.gd (`_checkpoint`), src/persistence/save_store.gd, player_data.gd.

## Why there was no Continue
W20-17 started a code's run with no save store at all, to keep the player's own run and Career untouched. A crash, a reload or leaving lost it.

## What the player has
- **Continue Seed Run** on the League Board, with its League and match. With no run of the player's own saved it stands where Continue Run does, beside Start Run, and is the brass one; with one, it has a row of its own below.
- **Leaving a seed run** keeps it: "This seed run is saved. Continue it from the Clubhouse."
- **Still apart:** the player's own run and the Career are never written by a seed run, and it cannot be posted.

## Calls made
- **One seed run at a time.** Trying another code replaces it, as New Run replaces a run.
- **It travels** with Export Player Data, and Reset Player Data deletes it, as the other runs.
- **"Match", not "match",** on Continue Run's second line, now that the two buttons stand together (Capitals rule).

## The crash
Three whole Leagues (House, Neon, Foundry) were played headless as seed runs from code, 24 matches each, with every shop item unlocked, High Stakes taken and offers bought: no script error during play, and the object count levelled off. That does not test an iPhone's memory limit or its graphics, where earlier crashes came from (PERF-2, PERF-8). The Performance Log (Game Settings, Graphics; off by default) records where the game was when the browser lost its graphics.

## Validation evidence
| Check | Result |
|---|---|
| JSEED, headless and rendered | PASS; new: a process ended in the middle of a seed run, between two rolls; after the restart both runs are offered, the seed run has the same hand, pins and shop items, is left and continued again, and is not offered once lost; the own run and the Career are byte for byte the same; the buttons at phone, portrait and landscape sizes |
| `web` (JW02) | PASS; new: the browser tab is killed in the middle of a seed run, and a new tab continues it |
| `unit` | PASS; new: the seed run in an export, and cleared by an import without one |
| `scores` (JTOP10), JDATA, J06, J07, J11, J22L02, JENDLESS, JPUZZLE, JTUT | PASS |
