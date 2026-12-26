# Agent task handoff: TOP10-LOCAL (W21-5), a Top 10 kept on the device

## Assignment
- **Objective** (owner, 2026-12-24): "the top 10 can be local when the server is unavailable."
- **Owner:** Claude. **State:** DONE.
- **Paths:** src/persistence/device_scores.gd (new); src/platform/score_service.gd; src/presentation/top_ten.gd; src/persistence/save_store.gd, player_data.gd; src/bootstrap/bootstrap.gd (Manage Data's words, the reset); tools/qa.py (`--no-top10`).

## What the player has
- **A build with no score server** (the GitHub preview; an itch.io page) has the Top 10 tab again, with all three boards. A run's end asks for initials as it does online. The button is Save Score, the place is "Number 1 On This Device", and the tab says "These scores are kept on this device." Nothing is sent or asked for.
- **On the owner's site while the server does not answer,** a run's end keeps its score the same way (before, it was lost without a word), and the tab shows this device's scores under "The shared board is out of reach. These scores are kept on this device." When the server answers, the tab is the shared board.
- **Manage Data:** the device's Top 10 goes with Export to File, and Reset My Data deletes it. Both pages say so.

## Calls made
- **The boards travel with the export,** as the runs do. An import with a Top 10 replaces this device's; an older file, which has none, leaves it.
- **Same rules as the server:** the order, ten places, the earlier of two equal scores first, and one place for the same run. The blocked initials are not checked: nobody else sees them.
- **Never sent.** A device's scores stay there when the server is back. Sending a score later is W21-7, for runs that have a token (W21-6).
- **A run that wins the trophy case** on the owner's site still waits for the shared board (CASE-SCORE); with no server at all, this device's board asks once the case is up.
- **Serverless hosts by name:** `*.github.io`, `*.itch.io` and `*.itch.zone`. `window.rwScoresURL` still wins, for W21-6's shared board on itch.io.
- **Journeys about something else** run with `--no-top10`, or every finished run would stop to ask for initials.

## Validation evidence
| Check | Result |
|---|---|
| `unit` | PASS; new: the three device boards (order, ties, ten places, one place per run, a later start, a damaged file, a write that fails), the serverless hosts, the export with and without a Top 10. 17 of 17 deliberate breaks caught |
| JTOP10 (`qa.py scores`), headless and rendered | PASS; new in stages 2 (no server) and 3 (a server that does not answer): the empty tab, the prompt, the saved board upright and sideways, the tab after, each board its own, the trophy case |
| `web` (JW01 to JW04) | PASS; new in JW02: the preview's own Top 10 tab, and no request made |
| JDATA headless and rendered, J06, J11, JWORLD, J22L07, `content`, `integration` | PASS |

## Known limits
- Not tried on a phone. Browser QA never posts, so the prompt was played in the native game, not in a browser.
- JW04 failed once with three other suites running beside it, and passed alone and in the next full `web` run.
- When the server answers only after three seconds, the score goes to the device's board.
