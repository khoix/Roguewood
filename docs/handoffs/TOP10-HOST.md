# Agent task handoff: TOP10-HOST, the Top 10 inside the game's own app

## Assignment
- **Objective** (owner, 2026-12-23): serve the Top 10 within the production host's existing setup, "registered like the other web apps", with no change to its main server, and as simply as it can be.
- **Owner:** Claude. **State:** DONE in code; the one line in the host's own `server.cjs` is the owner's.
- **Paths:** server/mount.cjs (new), server/scores.test.mjs, server/README.md, src/platform/score_service.gd, docs/CONTRACTS.md.

## Why
The host turns away visitors who ask for addresses that none of its apps has. W20-17's game asked for `/api/scores` at the root of the site, which no app has, so opening Top 10 could get a player blocked (reproduced with the host's own file).

## What changed
- **The Web game asks beside its own page:** at `/roguewood/` that is `/roguewood/api/scores`. A game at the root of its site still asks at `/api/scores`. `window.rwScoresURL`, GitHub Pages (no board) and native `--score-url=` are as before.
- **`server/mount.cjs`** puts the boards inside the Node app that already serves the game: one line in the host's `server.cjs`, no second process, port or registration.

## Keep in mind
Any address the Web game fetches must stay inside its own folder.
