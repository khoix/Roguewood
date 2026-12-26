# Agent task handoff: TOP10-TOKEN (W21-6), signed run tokens

## Assignment
- **Objective** (owner, 2026-12-24): a score on the shared Top 10 needs a run behind it. The server signs a token when a run starts, the token is renewed as the run is played, and it expires after two minutes "regardless of if the game is paused". "If they come back to continue a run, a new token should be generated. I do not want permanent tokens circulating."
- **Owner:** Claude. **State:** DONE.
- **Paths:** server/runs.mjs, devices.mjs, review.mjs (new), scores.mjs, serve.mjs, mount.cjs; src/platform/run_pass.gd (new), score_service.gd; src/presentation/top_ten.gd; src/bootstrap/bootstrap.gd; src/rules/run_code.gd; src/persistence/save_store.gd.

## The threat, and the defence
- **The threat:** the boards took the player's word. Anyone could post a valid scorecard with one request, without opening the game.
- **The defence** is the usual one for a client that cannot be trusted: short-lived signed tokens that the server issues, renews and retires, and a record of each run that the server keeps itself.

| An attempt | What stops it |
|---|---|
| a scorecard with no run | no token, no score |
| a token made or edited by hand | the signature (HMAC-SHA256; the key never leaves the host) |
| a token copied from another run | its seed, League and kit must be the score's |
| an old token used again | each buys one renewal; any older one is refused and flagged |
| a whole run "played" in seconds | at least 4 seconds a frame, 3 a throw Around The World. The fastest frame the game can play took 5.65 |
| a run that changes its past | matches, throws and legs may only be added to what was reported |
| a script or an old browser | refused as a device that cannot play |

- **What is left:** someone patient can still feed the server a made-up run at a human pace. That costs as long as bowling it, and leaves a record.

## What the player has
- **Nothing to do.** A League run, an Endless Tour and a circuit take a token as they begin, and another when they are continued.
- **A run the server never heard of,** begun offline or before this version, asks for this device's Top 10 instead: "The shared board could not confirm this run. Saving keeps your score on this device." So does one that is refused.
- A shared seed, practice and the tutorial take no token: they never posted.

## Settled (Claude's calls)
- **Flagged scores show on the board.** The owner reads them with `node server/review.mjs` on the host and takes one off with `--remove`.
- **A lost answer locks nobody out:** the token before the newest buys a fresh copy of the newest, until that one has been used. A score sent twice is the same score, with one row.
- **The key** is made on the first start, beside the scores, readable by the server's own user only.
- **Records** are kept 90 days after a run was last played, the newest 20,000 at most, so a run put down in autumn can be finished in winter.
- **Device limits, from what the game needs:** Godot 4.5's engine needs WebAssembly SIMD, so Chrome 91, Firefox 89 and Safari 16.4 are the oldest that start it. The least screen is 240 by 400, under any phone that runs those. An iPad that calls itself a Mac, or an app opened from the Home Screen, is not flagged.
- **Dropped:** a flag for renewals timed like a machine's. The game's own timer is a machine.
- **Said in server/README.md,** not in the game (owner: no "we collect this" notice): what is stored.

## Validation evidence
| Check | Result |
|---|---|
| `node --test server/*.test.mjs` | 25 of 25; tokens forged, edited, expired, copied and used twice, runs too fast or changed, every device rule, the limits, the key and the review |
| `unit`, `content`, `integration` | PASS; new: run_pass_test.gd |
| JTOP10 (`qa.py scores`) | PASS; every post now has its run's token. New stage 6: a run renewed as it is played, a token out of time at the post, one never signed, a changed score, and a run with none. Rendered too |
| `web` (JW01 to JW04) | PASS; new in JW02: a real browser takes a token, and after its page is closed the continued run takes the next |
| J06, J07, J11, JENDLESS, JWORLD, JSEED, JDATA, JLOAD, JTUT | PASS |
| Deliberate breaks | 41, all caught but one, which changes nothing: the header check, since the signature covers the header |

## Known limits
- Not tried on a phone, or on the owner's host.
- A run exported to another device leaves its token behind, so it ends on that device's own board.
- Runs under way when the server is updated have no token, and end on the device's board.
- The device's word is its own: these checks catch the careless.
