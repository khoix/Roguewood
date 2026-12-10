# ABOUT-1: the About page and the build version check

Owner, 2026-12-10, in the W18-8 phone check: "Yes, add a build version check. Also an about page to the hamburger menu where I can see version details."

## What changed
- **About in the Clubhouse menu** (between Player Data and Close; `src/bootstrap/about_page.gd`), on the menu sheet like Player Data. It shows:
  - Version: the commit from WEB-VER's stamp ("Development build" where the build is not stamped, as on native).
  - Built: the stamp's UTC time ("10 Dec 2026, 03:47 UTC").
  - Platform: "Web · installed app", "Web · browser tab", or the OS name.
  - Engine: "Godot 4.5.2 · Compatibility".
  - Graphics: the GPU or WebGL adapter, useful beside the Performance log.
  - Saves: the Career and run save formats.
  - Last update: the page's own last self-update ("c1da83f → c34330e"), shown only once it reached the running build. A lagging server's reload that did not land is not shown.
- **The version check.** Opening About checks the server's `version.json`. It then says one of four things:
  - "You have the latest version." (Check Again);
  - "A newer version is ready (abc1234)." (**Update Now**);
  - "Couldn't reach the server…" (Check Again);
  - on a build that is not stamped, "This build doesn't check for updates." (no button).
- **Update Now** saves the settings, then takes WEB-VER's reload path:
  - it clears Godot's stored copies;
  - it refetches the page and the engine script;
  - it updates the service worker;
  - it reloads.
  The Career and any run are saved as they are made.
- **The page's `rw-version` script** (export_presets.cfg's head include) is now one check with two callers:
  - the launch check, as before, which reloads a stale page once, with the same no-loop guard;
  - `window.rwCheckVersion()`, which only reports into `window.rwVersion` {state, server}.
  `window.rwUpdateNow()` reloads into the server's build. A page from before ABOUT-1 has neither function, and About then shows "This build doesn't check for updates".
- **`src/platform/build_info.gd`** reads all of the above. Its `fake` stands in for the page in tests.

## Tests
- `tests/about_test.gd` (unit) checks:
  - stamp parsing, including an unstamped checkout's "local";
  - bad stamps and the placeholder are refused;
  - the last-update rule;
  - native is not stamped and does not check.
- **JABOUT** (`e2e --journey JABOUT`, plain and rendered), in the real game:
  - Menu > About in portrait: the native details, no check, and Back focusing About;
  - then a stamped build through `BuildInfo.fake`: opening checks; then latest, newer (Update Now saves the settings and updates once), and offline (Check Again checks);
  - the page, and the menu with About, fit in landscape.
- **JW01** (`qa.py web`) in headless Chromium, after WEB-VER's steps (the test's later builds now keep the stamp's shape):
  - About gives the build, its UTC time and "Web · browser tab". The lagging server's reload, which did not land, is not shown as an update.
  - Opening About finds the newer build.
  - Once the server catches up, Update Now reloads once into it and keeps the player's data. Last update then names it, and the page says it is the latest.
  - Offline, Check Again says it couldn't reach the server.
- J11 expects About in the menu's entries.
- Mutations: skipping the check on opening, or the settings save before an update, fails JABOUT.

## Not done / for the owner
- The check runs at launch (WEB-VER) and when About opens. A game left open for days does not check by itself in between. A background check with a notice in the Clubhouse is a possible follow-up, if wanted.
- Native builds are not stamped; their About says "Development build". Store builds (E26) would stamp at export.
