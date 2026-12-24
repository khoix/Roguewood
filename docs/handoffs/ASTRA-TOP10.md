# Agent task handoff — ASTRA-TOP10 (run codes and the Top 10)

## Assignment
- **Objective:** Wave 20, W20-17 (owner's D12): Astra's run codes and Try Seed, the shared Top 10 on a score server, Around The World's own board, the screens rebuilt to the style rule, the server's tests in CI.
- **Owner:** Claude. **Reviewer:** the repository owner, by PR.
- **State:** DONE (2026-12-23). The owner approved the screens from captures before the commit ("Yes, use them", 2026-12-22 ET).
- **Branch:** `claude/roguewood-wave20`. Ported from `astra53/roguewood` (docs/handoffs/ASTRA-P2.md §9 there).

## To turn the boards on (the owner's host)
Run `server/serve.mjs` on the production host and pass `/api/scores` on to it, with the score file outside the export: **server/README.md, "Run it"**. Until then the production game's Top 10 says "The board is out of reach. Run codes still work." The GitHub preview has run codes and never asks for a board.

## What the player has
- **A run code** for every finished League run: `RW2-FOUNDRY-FORGE-2147483646-4000000001-21-ABCDEF1` names the League, the kit, the seed, the shop items unlocked, the Leagues open and the build. On another build the start may differ, and the game says so.
- **Try Seed** plays a code's start on a throwaway Career: nothing counts (since SEED-SAVE, handoffs/SEED-SAVE.md, the run itself is saved apart and can be continued), it cannot be posted, and the saved run, the Career and the chosen League are as they were afterwards. Restart Run deals the same hand again.
- **Top 10** in the Clubhouse's menu: two boards behind tabs, League Runs and Around The World. A row puts its code on the paper ticket, to copy or try. Paste reads a friend's code.
- **Posting,** only by pressing Post, when a run's end asks for initials (since TOP10-PROMPT, handoffs/TOP10-PROMPT.md; at first from the result's Run tile and the closed Around The World board): three initials on letter wheels (tap, drag, or type), kept for next time.
- **Without a server** the same menu entry reads "Run Codes" and the result's tile "Run Code": the ticket alone.

## What changed from Astra's
- **RW2, not RW1.** RW1 knew five Leagues and no open-Leagues filter, so its codes would start a different run here. They are named as old, never read. A code from a later version is named as newer.
- **High Stakes** at Divisions 3 and 6 is in the server's schedule; Foundry is on both sides.
- **Two boards on one server** (`league_scores`, `world_circuits`). A file from Astra's branch keeps its old tables, unread. `legacyThrows` is gone, as in ASTRA-WORLD.
- **The screens** are the game's: framed sheet, League pills, a brass score plate, letter wheels in place of text fields (the Web build has no on-screen keyboard).
- **Copy and Paste on the Web** run inside the tap's own handler, as DATA-1's file picker does; where a browser refuses the clipboard, Paste opens the browser's own text prompt.
- **Not taken:** Astra's score Breakdown (the score review and the chain already show it) and the engine's extra packaging.

## Calls made
- **One League Top 10 across all Leagues,** as D12 and Astra's design have it, not one a League.
- **A shared seed's run cannot be posted.** A board of runs played over and over from one code would only measure patience.
- **The Endless Tour has no board here** (D14: its Top 10 comes after this item; since TOP10-TOUR it has one, handoffs/TOP10-TOUR.md).
- **The board never shows on its own:** it is asked for only when opened.

## Validation evidence
| Check | Result |
|---|---|
| `import`, `unit`, `content`, `integration`, `physics` | PASS; physics digest `75d1a3c0…` unchanged. `run_code_test` and `score_service_test` are new. |
| `node --test server/scores.test.mjs` | 9 of 9: ranking, ties, restarts, the blocklist, schedules on both lanes, origins, sizes, the rate limit, files, circuits replayed. |
| JTOP10 headless and rendered (`qa.py scores`) | PASS: both boards, a post on each, a refused one, a shared seed with a saved run waiting, its restart and return; the server restarted keeps the board; a second stage with no server. |
| JW01 and JW02 (`qa.py web`) | PASS: the board, Copy, Paste and Try Seed in Chromium at phone size on the game's own server; then as the GitHub preview, which shows codes and makes no request for a board. |
| JSEED, JWORLD, JENDLESS, JPUZZLE, JTUT, J06, J07, J10, J11, J22L01, J22L06, JABOUT, JDATA, JKIT1, JLOAD, JUI87 | PASS (J11 and JPUZZLE expect the new menu entry). |
| Mutations | 31 tried: 30 caught, and one changes nothing (a spare can never leave more pins than its leave). Two gaps they showed were closed: a shared run's frames on its own Career, and a spare that misses every pin. |

## Known limits
- **Pressing Post in a real browser is not tested.** The browser's test driver cannot post, by design. The parts are: the native game presses Post in JTOP10, and in JW02 the game's own page posts to its server.
- **Copy and Paste on a real iPhone** are the owner's check (W20-18). Safari may show its own "Paste" bubble; tap it.
- **Scores are self-reported** (D12). The server refuses what no run could score, and cannot see the throws.
- **The blocklist is short** and matches whole initials only. server/README.md has how to take a row off.
