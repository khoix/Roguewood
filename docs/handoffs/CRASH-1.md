# Agent task handoff: CRASH-1, a crash record that is always on (W21-1)

## Assignment
- **Objective** (owner, 2026-12-24): "I have been seeing intermittent crashes, but the performance log was not on, and they're very hard to reproduce. We can roll that into wave 21." The next crash must leave evidence whether or not the Performance Log is on.
- **Owner:** Claude. **State:** DONE (implementation and checks). Not tried on a phone. The crashes' cause is W21-19.
- **Paths:** new `src/platform/crash_record.gd`, `src/presentation/crash_list.gd`, `tests/crash_test.gd`, `tests/web/crash_journey.mjs` (JW04); `tools/author_loader.py` (`SESSION`) and the generated `export_presets.cfg`; `src/platform/graphics.gd`, `src/platform/web_qa.gd`, `tools/qa.py`. Also G24: `tools/capture_ball_art.gd` makes its own folder.

## What the player has
- (Since ABOUT-2, 2026-12-25, its own page from About.) **Graphics page, above the Performance Log: Crash Record.** Always on, no switch. A count, and the newest three endings as slips: what happened, when, where the game was, GPU memory (at the end and at its most), the last long frame, and whether an error was noted. **Copy Record** copies all of it; **Clear** empties it.
- Nothing is sent. It stays on the device, and is not part of Export Player Data (as Graphics is not).

## What it tells apart
| Ending | Shown as | A crash |
|---|---|---|
| The browser took the WebGL context back | Lost Its Picture | yes |
| The engine trapped; the page stays, frozen | The Game Stopped | yes |
| The page or app ended in view | Closed on Its Own | yes |
| It ended in the background | Closed in the Background | no; phones do this |
| Closed, reloaded or updated by the player | nothing | no |

Twenty crashes and five background endings are kept, each trimmed apart, so background endings never push a crash out.

## How it works
- **One note per session**, rewritten at each change of place (screen, Clubhouse tab, match state, roll, loading) and every 5 s. The next start keeps every note that no clean exit closed.
- **On the Web the page owns the note** (`window.rwSession`, before the engine loads), in localStorage: it outlives a killed tab, where the engine's own saves may not have been flushed; it covers the load; and only the page sees itself hidden, closed (`pagehide`), its context lost, or the engine trapped.
- **Tabs:** each page holds a Web Lock for its life, so another tab still open is not read as a crash. A browser without Web Locks cannot tell, and would record it.
- **The place** is read by `CrashRecord.place`: "Seed Run · Neon League · Division 2 · Match 1 · Frame 3 · Roll 2 · Rolling"; also the Endless Tour, Around The World and puzzles.
- **The engine's memory** (`heap`) is in the copied record too, on the Web: a phone's browser ends a page for all it uses, not the GPU's alone.
- The Performance log's "WebGL context lost" line now takes its place from the record (it was empty or stale with the log off). `rw.where` is gone.

## Found while building it: a script error freezes a released game (for W21-19)
Measured with Godot 4.5.2's own release templates, on a small project:

| A script calls a method on | Test build | Release, Linux | Release, Web (Chromium) |
|---|---|---|---|
| a null object (`queue_free`, typed variable) | an error message; the game goes on | the process ends (segmentation fault) | nothing; the game goes on |
| a freed object (`get_child_count`, untyped variable) | not measured | the process ends (segmentation fault) | **the engine traps ("function signature mismatch") and the page freezes** |

The release printed no script error in any of these. So a mistake that only prints a line in the test build can stop the released one, now and then, depending on what the freed memory holds. It is a **possible** cause of the owner's crashes, not a shown one; lost contexts and memory (PERF-2, PERF-8) remain as likely. The record tells them apart: this one is "The Game Stopped", with the trap's own message.

## Limits
- **Not tried on a phone.** "Closed on Its Own" also covers a phone that runs out of power and, possibly, an app swiped away before iOS reports it hidden; the copied record says if the window had lost focus.
- A hang that never ends leaves no long frame, only the place it began.
- In a release build the engine reports its own errors to the record, and not the script errors above.

## Validation evidence
| Check | Result |
|---|---|
| JW04 (new, in `qa.py web`): real tabs killed in play, killed while loading, killed in the background, closed by the player; a real lost context; a WebAssembly trap; a second tab open beside the first | PASS |
| JW04 with the page's lock, its close note or its hidden note taken out | fails each time, as it should |
| `web` (JW01 to JW04) | PASS, before the puzzle's wording below; index.pck 47.33 MB of 50 |
| J11, headless and rendered: the page, its slips at portrait and landscape, Copy, Clear | PASS |
| JSEED, JENDLESS, JPUZZLE, JWORLD: the place, read in the real run | PASS |
| `unit` (crash_test), J01, J06, J07, JABOUT, JDATA, J22L02 | PASS |
| A note's cost | JW04: 1.9 ms at worst in headless Chromium, not a device; J11 holds it under 50 ms |
| G24: the ball art tool with no folder there | PASS |
