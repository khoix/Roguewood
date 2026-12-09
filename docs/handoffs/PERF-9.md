# Agent task handoff — PERF-9, the owner's phone log of 2026-12-09

## Assignment
- **Owner:** Claude, from the owner's phone log (Web, density 2.0, resolution Low, textures Low): "Let's do one more perf eval before W18-9", and the play note "The ballast ball mod also creates latency when the ball is rolled (see last log entry)".
- **State:** DONE (W18-8e) for what reproduces off the phone. Not tried on a phone.
- **Paths:** `src/presentation/modification_art.gd` (`dress`), `src/rules/content_set.gd` (`load_set`, `_catalogue`, `league_kits`), `src/bootstrap/bootstrap.gd` (`_show_menu(turned)`); `tests/perf9_test.gd` (unit).

## What the log showed
- **The menu:** a 250–300 ms frame every few seconds while the owner turned the League carousel (06:18–06:21), with almost no script, render or physics time.
- **Ballast:** 4,444–4,462 draws (about 200 is usual) in the shop and at the next match (`next match 1440 ms`).
- **Earlier in the log:** 1,100–1,450 draws at shops and match intros; `launch` frames of 130–200 ms at the release; stalls of 5–9 s while rolling, one followed by "WebGL context lost".
- **Shop openings** of 120–550 ms (`shop` step) and **new roll / next match** of 0.5–1.4 s.

## Causes and changes
- **Ball modification overlays multiplied.** `ModificationArt.dress` runs every frame for the rolling ball and the aim ball. It looks for a child named `ModificationOverlay`, and the overlay gave itself that name in `_ready`, which runs only once the node is in the tree. The rolling ball is outside the tree while the player aims, and the aim ball while the ball rolls, so each frame added another overlay (Ballast: 19 meshes and 19 materials each). At the release all of them entered the lane at once. The overlay is now named before it is added.
  - Desktop, a House roll with Ballast: 39 overlays and 803 meshes after one roll before; 1 overlay and 81 meshes after. Most draws while rolling: 913 before, 223 after; in the shop 946 → 214.
  - Any ball modification with art did this (an in-play scene, or the D04 overlay drawn for the rest), in every League.
  - On a phone, seconds of aiming meant hundreds of overlays: thousands of draws, the `launch` step, and most likely the stalls after the release and the lost contexts first logged in PERF-7 ("late in a Salvage run") and PERF-8 (memory pressure, unconfirmed then).
- **The carousel reloaded a League's content at each turn.** `ContentSet.load_set` read the 300 KB catalogue, validated it against its schema (about 28 ms of the 40–55 ms on desktop), re-read the League spec and hashed both files; `_refresh_kits` read every other League's spec again. Now:
  - the catalogue is read and validated once per file version, shared by the Leagues;
  - a loaded set is kept per file version and handed out as a deep copy (about 2–5 ms), so no caller's change reaches the next;
  - a League's kits are kept and handed out as copies;
  - a turn on the board (`_show_menu(turned)`) does not rebuild the Career line and the board's records, which no League changes.
  - Desktop, a full turn: 58–95 ms, growing turn by turn, before; 8–13 ms after.

## Checks
| Check | Outcome |
|---|---|
| `perf9_test` (in `unit`) | An overlay dressed five times on a ball outside the tree is one overlay, and is removed when undressed; a set and a League's kits are handed out as copies. **Mutation:** without naming the overlay first, the test counts 5 overlays and fails. |
| A rendered desktop probe (House, Ballast armed, three rolls, Normal and Low textures) | The numbers above. |
| `unit`, `content`, J11, J22L02, JKIT1, J03C24, JAVS2 (rendered), J04, J22L03 | see the commit's record |

## Later
- **Shop openings** (120–550 ms on the phone) take under 4 ms on desktop, at Low too, so the phone's cost is not reproduced here; the next phone log shows whether they remain once the overlays are gone.
- **New roll and next match** (0.5–1.4 s) include freeing and rebuilding the lane, with the multiplied overlays; the lane is still rebuilt at each roll (PERF-8, Later).
