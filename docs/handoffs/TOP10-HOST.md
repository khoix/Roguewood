# Agent task handoff: TOP10-HOST, the Top 10 at an address the production host knows

## Assignment
- **Objective** (owner, 2026-12-23): the production host's `main-server.js` "works as intended"; the score server must be "registered like the other web apps main-server manages so traffic is allowed".
- **Owner:** Claude. **State:** DONE in code; the host's own registration is the owner's.
- **Paths:** src/platform/score_service.gd, server/serve.mjs, server/scores.test.mjs, server/README.md, tests/web/scores_journey.mjs, docs/CONTRACTS.md.

## Why
The host turns away visitors who ask for addresses that none of its apps has. W20-17's game asked for `/api/scores` at the root of the site, which no app has, so opening Top 10 could get a player blocked (reproduced with the host's own file).

## What changed
- **The Web game asks at `/roguewood-scores/api/scores`** (and `/world`). `window.rwScoresURL`, GitHub Pages (no board) and native `--score-url=` are as before.
- **`serve.mjs` answers there and at `/api/scores`,** so a host of its own and the native journeys need nothing new.
- **On the host,** the boards are to be an app of their own (the owner registers it) at `/roguewood-scores`: a small `server.cjs`, outside this repository like the host's other files, loads `scoreServer` from this checkout. Its scores stay outside every app's folder.

## Keep in mind
Any new address the Web game fetches outside its own folder needs an app on the host first.
