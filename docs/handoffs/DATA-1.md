# Agent task handoff — DATA-1, export and import player data

## Assignment
- **Objective** (owner, 2026-12-04): "Need a way to export/import player data between games. You can add the feature to the hamburger menu." Then: "Go ahead with export/import, file download and upload."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:**
  - src/persistence/player_data.gd (new: the file format, parse, apply);
  - src/platform/data_files.gd (new: download and file picker on the Web, FileDialog elsewhere);
  - src/bootstrap/bootstrap.gd (the Clubhouse menu's Player Data page), src/platform/web_qa.gd (its status for JW01);
  - tests/save_test.gd (unit), tests/player_data_journey.gd (JDATA, new), tests/web/web_journey.mjs (JW01);
  - tools/qa.py, .github/workflows/bootstrap.yml (JDATA in the game shard), AGENTS.md.

## What changed
- **Menu > Player Data** (the Clubhouse's hamburger menu), between Graphics and Close:
  - a note: what is carried (the Career, any run in progress, the throw and sound settings) and that Graphics stays with the device;
  - **Export to File:** on the Web a download, `roguewood-player-data-YYYY-MM-DD.json`; on desktop a save dialog. The page says where it went;
  - **Import from File:** the browser's file picker (desktop: an open dialog). The whole file is checked first. A bad file is refused with a reason and nothing changes. A good one is described ("This file (date): N rivals cleared, N runs, a run in progress") and the button becomes **Replace My Data**, with **Cancel**;
  - Replace My Data writes the Career, the run (or clears this game's run if the file has none) and the settings, then returns to the Clubhouse with "Player data imported." and Continue for an imported run.
- **The file** is JSON: `{format: "roguewood-player-data", version: 1, exported, career, attempt, settings}`. Career and run are `{schema_version, payload}`, so an older export is migrated by the save store's own chains; a newer one is refused ("Update the game first").
- **Not in the file:** graphics.json (per device) and the performance log.
- **The Web's picker** must open inside the tap's own browser event (Safari strictly; Chrome refused it once Godot had handled the tap). While Import from File shows, its rectangle is kept in `window.rwPicker`, and a `pointerup` inside it opens the picker at once. A key press falls back to opening it from the game.
- **Import is in the Clubhouse menu only**, not a match's menu, so no live run is replaced under the player.

## Validation evidence
| Command | Outcome |
|---|---|
| `unit` | PASS. New (save_test): round trip of Career, run and settings; seven bad files refused; a v1 Career migrated; a file with no run clears the run. |
| JDATA (both modes) | PASS. Three restarts: export through the dialog; another game refuses a non-data file, describes the export, Cancel changes nothing, Replace My Data imports; after a restart the Career, run and setting remain and Continue resumes run 1; landscape fits. |
| `qa.py web` (JW01, headless Chromium) | PASS. Real taps: Export downloads the file; Import from File opens the browser's file picker (user activation true); an edited copy (7 runs) is described, then Replace My Data makes it the game's; Continue still resumes. No script errors. |
| J07, J11, JSEED, `content` | PASS. |

## Limitations
- Not tried on a phone. On iPhone, Safari's picker offers Files, iCloud Drive and the like; the downloaded file lands in Downloads (Files app). Not tested there.
- A run in a League this version no longer has is imported but not offered (the existing save check).
- Exports carry no signature: an edited file that is still valid JSON in the format is accepted (it is the player's own data).
