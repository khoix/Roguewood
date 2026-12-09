# Agent task handoff — WEB-VER, a stale stored web build reloads into the current one

## Assignment
- **Objective** (owner's play note, 2026-12-09): playing the Royal League on a phone, the game restarted without warning and came back as an old build: the League dropdown with its "League" caption (removed by UI-75 on 2026-12-05), no carousel, "Your Career holds 2 unlock(s) this version does not use" and "The saved attempt no longer fits this version's content (made with the royal content, not house)". The owner's go-ahead: a version stamp and a launch check.
- **Owner:** Claude. **State:** DONE (W18-8b).
- **Paths:** tools/web_version.py (new), export_presets.cfg (`rw-version`), tools/web_sw.py, tools/qa.py (`web`), .github/workflows/web-preview.yml, tests/web/web_journey.mjs (JW01).

## Diagnosis (what is known, and what is not)
- The build shown predates UI-75 (on main 2026-12-04); the service worker (PWA-1) reached main on 2026-12-06. So no service-worker cache ever held that build: the copy came from the browser's own storage on the phone. It could not be reproduced here (the network policy blocks the Pages site), so which store, and why it was used, is not confirmed. The restart itself was most likely the browser reclaiming the page's memory.
- Nothing was lost: that old build keeps the unlocks it does not know and does not delete the saved run.

## What changed
- **Each deploy is stamped** (`tools/web_version.py`, after export in `qa.py web` and the Pages workflow): the commit and the export time, written into `index.html` (the page's `window.rwBuild`) and `version.json`.
- **The launch check** (`rw-version`, first in the page's head): it fetches `version.json` from the network, bypassing every cache.
  - Older page than the deploy: it clears the service worker's stored copies, refreshes the browser's copies of `index.html` and `index.js`, asks for the new service worker and reloads, once. A server still serving the older page gets one reload, never a loop (the attempt is kept for the tab's session).
  - Current page: once per build, it refreshes the browser's own copies of the start files (`index.html`, `index.js`, the folder), so an older entry page cannot stay stored behind the service worker.
  - Offline, nothing changes: the stored game starts as before.
- **The service worker** (WEB-SW1's handler) lets a request asking for a fresh copy (`cache: 'reload'` or `'no-store'`) go to the network.
- A deploy is now picked up at the first launch after it (it was the second: docs/handoffs/PWA-1.md).

## Validation evidence
| Command | Outcome |
|---|---|
| The page script alone in headless Chromium (a page stamped A, `version.json` B) | The stale page reloads once and records "A -> B"; with the server still on A, no second reload; a page stamped B loads once and records its build. |
| `python3 tools/qa.py web` (JW01) | New checks: the page knows its build as `version.json` does; after a new build is put on the server, the stored page reloads once into it and keeps the player's data (Continue, 7 runs); a lagging server gets one reload, never a loop. **PASS in CI #797** (dc8c482; the Web export template is not installed in this container). |

## Limitations
- **A build from before this change cannot be fixed after the fact**: it has no check. This change makes the current page replace the stored start files, so an old entry page should not come back; whether the phone's own store behaves as Chromium's does is for the owner's phone check.
- The memory restart itself is not addressed here.
