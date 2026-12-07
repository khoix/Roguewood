# Agent task handoff — WEB-SW1, page loads that never fail while the game is stored

## Assignment
- **Objective** (owner, 2026-12-07): "Getting intermittent page load errors now." Safari showed: "Safari can't open the page. The error was: 'FetchEvent.respondWith received an error: TypeError: Load failed'."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:** tools/web_sw.py (new); tools/qa.py (`web`); .github/workflows/web-preview.yml; tests/web/web_journey.mjs (JW01).

## Cause
- The error comes from the Web build's service worker: Godot's generated `index.service.worker.js`.
- **Exact address:** it answers a page load from its store only when the address is exactly `index.html`. Any other address goes to the network: the site's folder (`…/Roguewood/`), an address with a query, or a reload after an update (`clients.navigate`).
- **Uncaught error:** on that path a network error, or a failed navigation preload, is not caught. Safari then shows its error page instead of the stored game.
- **Why it is intermittent:** it shows only when that network request fails, such as a weak signal, a phone waking up, or GitHub Pages mid-deploy.
- **Not proven on the phone:** this is the code path that gives exactly this message, and JW01 reproduces it with the network off.

## What changed
- `tools/web_sw.py` rewrites the worker's fetch handler after each Web export (`qa.py web` and the Pages deploy). It fails loudly if Godot's worker changes shape.
- **Whole game stored:** a page load at the folder, at `index.html` or with any query is the stored `index.html`. The page reads its own address, so the query still works.
- **Otherwise** it uses the network as before. On a network failure, in order:
  1. the stored page, if the game is stored;
  2. Godot's offline page;
  3. a small "couldn't reach the network — Try again" page.

  It never returns an error.
- **Small hardenings:**
  - A failed navigation preload falls back to a plain fetch.
  - A failed cache write is ignored, and only good responses are cached.
- **Unchanged:** requests for the engine and the game behave as Godot's worker does. Updates still work as in PWA-1: a new build's worker has a new cache name, so its first page load goes to the network until the game is stored again.

## Verification
- **JW01** (`python3 tools/qa.py web`), with the network off:
  - the folder address and `index.html?from=home` start the stored game;
  - **without the patch**, both new checks FAIL ("opened false"), reproducing the bug;
  - **with it**, both PASS, with the earlier PWA checks (manifest, stored files, offline launch at `index.html`).
- **Not tested:** a real iPhone. The Pages deploy runs the patch after the next merge to main.
