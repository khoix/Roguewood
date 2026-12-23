# Agent task handoff: TOP10-TOUR, the Endless Tour's Top 10

## Assignment
- **Objective** (owner, 2026-12-23, asked whether to rank by leg or by points): "Primarily by leg, and include tour points as well. Leg ranking tiebreakers settled by points." Posted as a League run's score is, from a prompt at the Tour's end (TOP10-PROMPT).
- **Owner:** Claude. **State:** DONE.
- **Paths:** server/ (scores.mjs, serve.mjs, mount.cjs, README.md); src/platform/score_service.gd, web_qa.gd; src/presentation/top_ten.gd; src/rules/endless_run.gd (`completed`); one line in throw_lab.gd; bootstrap.gd (`_run_to_post`, `_restart_tour`).

## What the player has
- **After Tour's End,** on the way to the Clubhouse or to the menu's Restart: "You Made The Top 10!", the leg reached, the Tour Points under it, the place, three letter wheels, Post Score and Skip. Then the board with their row lit.
- **A third tab in Top 10,** Endless Tour: place, initials, the kit's icon, the leg and the points.

## Calls made
- **The leg is the one the Tour ended on,** as Tour's End and the Career's best leg count it, not the legs cleared.
- **A Tour without a point is not asked about,** as an empty League score is not.
- **A Tour given up is not posted:** Abandon Tour, or Restart before it is lost.
- **A Tour begun before TOUR-SCALE can post.** Its High Stakes matches paid 1.5 points, so the server takes 1.5 or 3 a match.
- **No run code for a Tour.** The rows are to look at, as Around The World's are.

## For the owner's host
Nothing to set up: `server/mount.cjs` answers the new address, and the score file gains its table on the next start. The host's app must restart with the update, as `syncapp` does.

## Validation evidence
| Check | Result |
|---|---|
| `node --test server/scores.test.mjs` | 12 of 12; new: the points each set of routes can pay, the ranking, ties, a resent Tour, a restart, and the address inside a host's own app |
| `unit` | PASS; what a finished Tour posts, and `place_for` on legs and points |
| JTOP10 (`qa.py scores`), headless and rendered | PASS; new: a Tour lost with real throws, its prompt, place and post, both orientations; a Tour without a point; Restart from a Tour's end; the tab |
| Deliberate breaks | 14 tried in the server, the rules, the ranking and the prompt: all caught |
| JENDLESS, J11, JWORLD, JDATA | PASS |

## Known limits
- `web` (JW01, JW02, which now opens the Tour's tab) was left to CI.
- Scores are self-reported (D12): the server refuses points that the routes could not pay, and cannot see the throws.
