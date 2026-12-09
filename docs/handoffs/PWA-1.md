# Agent task handoff — PWA-1, the Web game as an installable app

## Assignment
- **Objective** (owner, 2026-12-06): "make this app PWA compatible."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:** export_presets.cfg (the Web preset), tests/web/web_journey.mjs (JW01).

## What changed
- **Godot's PWA export is on** in the Web preset (`progressive_web_app/enabled=true`). The export now adds:
  - `index.manifest.json`: the name Roguewood, display `standalone` (no browser bar once installed), any orientation, background #0b1116, start page `./index.html`;
  - 144, 180 and 512 px icons, made from the project icon (`assets/brand/icon.png`);
  - `index.service.worker.js`, which stores the page, the engine and the game (`index.wasm`, `index.pck`) as they are first loaded and serves them from then on, so the game starts offline;
  - `index.offline.html`, shown if the game has never been loaded and there is no network.
- **Cross-origin isolation headers stay off** (`ensure_cross_origin_isolation_headers=false`): the build is single-threaded (E26-W01), so it needs none.
- **Updates after a deploy:** Godot's service worker serves the stored game first and takes over from an older one only once every window of the game has closed. A new script at the top of the page (`rw-sw-update` in the preset's head include) does two things at each launch:
  - if a newer worker is waiting, it tells it to take over, and the page reloads into the new build;
  - otherwise it asks the browser to look for a newer one now.
  So a Pages deploy is picked up at one launch and runs from the next.

## Validation evidence
| Command | Outcome |
|---|---|
| `python3 tools/qa.py web` (JW01) | PASS in 73 s. New checks:<br>- The manifest names Roguewood, opens standalone, background #0b1116, and its 144, 180 and 512 px icons are those sizes.<br>- After the reload, the service worker controls the page and has `index.html`, `index.js`, `index.wasm` and `index.pck` stored.<br>- With the browser offline, the launch address starts the game from the store (the loading screen goes, the canvas draws). |
| Export sizes | Unchanged game files; the new files add about 160 KB (icons, manifest, worker, offline page). `index.pck` 55.6 MB, under the 60 MB budget. |

## Limitations
- **Not tried on a phone.** Installing from Android Chrome, and the iPhone's Add to Home Screen opening standalone, need the owner's check on the next Pages deploy.
- **Offline, the loading screen's splash picture (`index.png`) is missing:** Godot's worker does not store it. The game itself starts.
- **The offline launch needs the plain address** (`index.html`): the worker matches stored pages by address, so `index.html?qa=1` offline is not served. Installed apps open the plain address.
- **Updates take two launches**, as above. A "new version, reload?" prompt in the game was not added. (WEB-VER, 2026-12-09: a deploy is now picked up at the first launch: docs/handoffs/WEB-VER.md.)
- **The stored game uses the phone's storage** (about 94 MB, the engine and the game). The browser can evict it; the game then downloads again.
