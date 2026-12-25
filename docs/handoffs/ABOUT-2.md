# ABOUT-2: the Crash Record and the Performance Log move to About

Owner, 2026-12-25: "Let's move the crash record and the performance log from under Graphics to two separate buttons under About." Then: "Also, under Performance Log, provide an option for hiding the FPS HUD."

**State:** DONE (implementation and checks). Not tried on a phone.

## What changed
- **About** (Clubhouse and run menus) has two more buttons, **Crash Record** and **Performance Log**, between the update check and Back. Each opens its own page; Back, Escape or a tap outside returns to About on that button, without a second update check. In a run the lane stays paused.
- **Graphics** holds Resolution and Texture Detail only.
- **Performance Log** has two switches: **Keep a Log** (the old Performance Log switch, off by default) and **Show FPS HUD** (`perf_hud` in `graphics.json`, on by default; greyed out while no log is kept). Hiding the HUD changes nothing in the log.
- **Found and fixed:** with the log left on, the HUD was missing after a restart until the Graphics page was opened, because the page built it. It now shows from the start, unless hidden.
- The three pages are as tall as what they hold, up to the screen, where they scroll; Graphics filled the screen before.
- Sideways with Larger Text on, About's two buttons stand side by side, as the screen is too short for the stack.

## How
- `src/platform/graphics.gd`: `open(on_back, which)` with `which` "graphics", "crash" or "log"; `pages`, `_sheet()`, `_show_readout()`.
- `src/bootstrap/about_page.gd`: `record_pressed`, `resume()`, `_fit()`. `src/bootstrap/bootstrap.gd`: `open_record()`.

## Checks
`qa.py unit`; J11 headless and rendered (both pages from the Clubhouse, both switches, what a later session shows); JABOUT headless and rendered (both buttons, fit upright and sideways, Larger Text on and off); JPUZZLE (both pages from a run's About); JLARGE, J03C18, JDATA: PASS.
