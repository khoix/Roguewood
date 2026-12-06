# Agent task handoff — PERF-8, the owner's phone log of 2026-12-06

## Assignment
- **Owner:** Claude, from the owner's phone log (2026-12-06): "Lengthy lag in throws and a number of restarts", then "some of these were because my phone was in low battery mode. But not all of them."
- **State:** DONE (implementation and checks) for what reproduces off the phone. Not tried on a phone. The long stalls while the ball rolls do not reproduce on desktop or in headless Chromium (see Later).
- **Branch:** `claude/roguewood-build`.
- **Paths:**
  - `src/presentation/throw_lab.gd`: `_new_roll`, `dress_stage`, `_materials_in`, `_keep_lane_shaders`, `_keep_look`, `share_shaders`, `_on_pins_swap`, `_shop_stale`;
  - `src/presentation/pins_view.gd` (`restock`), `src/presentation/shop_panel.gd` (`toast_message`);
  - `src/presentation/item_assets.gd`: `slot`, `hold`, `has_art`, `small_icon`, `shrink`, `level_copy`, `copy_of`;
  - `src/platform/graphics.gd`: `copy_for`, `copy_of`;
  - `src/bootstrap/bootstrap.gd` (carousel art), `src/bootstrap/title_screen.gd` (the title ball's art);
  - views that set art every frame or refresh: `motion_director.gd`, `match_panels.gd`, `ability_glyph.gd`, `division_hud.gd`, `equipment_art_strip.gd`, `upgrade_art.gd`, `modification_art.gd`, `live_dressing.gd`, `neon_item_presentation.gd`, `neon_n3/n4/n5_presentation.gd`;
  - `tests/perf8_test.gd` (unit), `tests/shop_notes_journey.gd` (JUI86).

## What the log showed
- **Settings:** Web, density 2.0, resolution Low, textures Low.
- **Stalls of 5.5–8.2 s while the ball rolled,** and three "WebGL context lost; the page reloaded".
- **Aim frames up to 1.1 s** at a new roll or match, naming `next match`, `new roll` and `hud` (79–85 ms).
- **Shop frames** of `physics 352 ms · save 15 ms` (physics includes deferred calls; the Pins view's Move ran there).
- **Low Power Mode** on an iPhone slows the CPU and GPU, so script-heavy frames roughly double. The owner says some of the log was taken in it. It does not explain the context losses or the per-roll shader work below.

## What was wrong
- **Every new roll compiled 18 shader programs again.** `_new_roll` freed the old lane before building the new one. Godot frees a StandardMaterial3D's generated shader with the last material that uses it, so each roll threw the lane's shaders away and compiled them again. A phone's browser links each WebGL program slowly. Counted in the Web build by wrapping `linkProgram` in headless Chromium.
- **Low texture detail fought itself.** The Graphics sweep (PERF-2) swaps drawn art for 512 px copies and lets the full-size art go. Several views set their art again every frame or refresh (the rival portrait in `show_rival`, the HUD's rule badge, the kit strip, the Neon seals, the reroll Punch Card, modification badges). Each put the full-size art back, kept its sheet loaded, and, after the sweep let it go, loaded the sheet again from the pack: the `hud 80 ms` steps.
- **Full-size sheets stayed loaded at Low anyway:**
  - the run's held item art (PERF-4) held each card's original until a copy existed, and a card not yet dealt never got one, so each card held its whole sheet (about 6 MB);
  - small views (status rows, lane notes, Neon panels) drew an item's full icon sheet at a few dozen pixels;
  - the title's ball art was a `preload`, kept for the whole session;
  - the Clubhouse carousel loaded trophies and rooms at full size.
- **Duplicate shaders compiled again:** the Web build compiles every `Shader` object anew, even with the same code. The boss lane's finish is its own resource with the same code as the opener's, and each League environment builds a new `Shader` for its backdrop, so the first boss and each Division's first aim compiled 5–6 programs again.
- **A pin swap in the Pins view rebuilt the shop and every tile:** about 30 ms on desktop per Move.

## Change
- **Shaders stay compiled across lanes:**
  - `_new_roll` builds and dresses the new lane before freeing the old one, so the new lane's materials share the shaders still in use.
  - Materials found only on the old lane (a boss's lane art, a Division's sign) keep their shader through a stand-in: a copy of the material with a 1 × 1 blank texture in each texture slot and no next pass, one per set of shader features, kept for the session. A custom shader is kept itself.
  - The League environment and the alley, which sit beside the lane and are replaced at a stage change, are kept the same way before they go (`dress_stage`).
  - **One `Shader` per code** (`share_shaders`): a new lane, environment or alley takes the `Shader` already made for the same code. A material keeps its parameters when its shader is swapped (the parameters live on the material). Nothing in the game edits a 3D shader's code after it is set.
  - A stand-in asks for its render ID (`get_rid()`) when made. Godot sets a material up lazily, so a stand-in never drawn held no shader: the first Web probe with stand-ins still compiled the boss lane's shaders at each boss (12, 6 and 6 programs). Checked natively with Mesa's shader dump (`MESA_GLSL=dump`, `MESA_SHADER_CACHE_DISABLE=true`, and Godot's shader cache off through a temporary `override.cfg`): a material drawn again after its last user was freed compiled again with a plain stand-in, and compiled nothing with `get_rid()` called or with the stand-in on a hidden mesh.
- **Art is set once, not every frame:** each of the views above sets its art when what it shows changes (the rival's id, the badge's rule, the kit, the owned item), so the sweep's copy stays in place.
- **Item art is dealt from Low's copies:**
  - `ItemAssets.slot` returns the copy Graphics already made for that art (`Graphics.copy_for`) before loading the original.
  - `ItemAssets.hold` holds the copy; a card not yet drawn has its copy made at once (`Graphics.copy_of`; a region of a sheet already copied costs nothing), so the run holds no full-size sheet.
  - `ItemAssets.has_art` answers whether an item has art without loading it.
  - `ItemAssets.small_icon` gives small views a 96 px copy, made once.
- **The title's ball art** is loaded when the title is built, not preloaded.
- **The carousel** draws trophies at 512 px and rooms at 768 px, from copies made once.
- **A Pins view swap** (`_on_pins_swap`) rebuilds only the tiles that changed (`PinsView.restock`), and the shop refreshes when the view closes (`_shop_stale`), with the notice as a toast meanwhile.

## Measured (desktop and headless Chromium, not a device)
- **Shader programs linked (Web build, headless Chromium, the House League's first two Divisions, 9 rolls):**
  - Per new roll: 18 before; 0 after.
  - Whole session: 137 before; 125 after. Division 2's first aim: 6 before, 0 after (its 0.4 s gap is gone). The second boss: 6 before, 0 after. The first boss: 12 before and after (7 first uses, 5 again; see Later).
- **Pins view Move:** about 30 ms before; about 10 ms after.
- **Texture memory in a House run at Low** (the renderer's own count, `RENDER_TEXTURE_MEM_USED`, 4 s after the first aim of the Division):
  - Division 1: 146 MB before; 46.5 MB after.
  - Division 4: 118.7 MB before; 72.2 MB after.
  - Division 7: 92.4 MB with the earlier fixes but before the held-copy change; 67.1 MB after.
  - The only full-size sheet still loaded is the House environment (6 MB; see Later).

## Checks
- `unit` (with perf8_test): PASS.
- Before the held-copy change: JUI86, J04, J05, JUI53, JUI61, JAVN3, JAVN4, JAVN5, J08A06R, J03C05, J21R03, JAVS1N, JAVH4BC: PASS.
- After it: J01, J02 rendered, J04, J05, J10, J11, J22L01, JUI86, JUI87: PASS.
- After the stand-in fix: `unit` and J02 rendered: PASS.
- After shader sharing: `unit`, JUIA8 rendered, JAVS5P rendered, J22L01 rendered, J22L02 rendered, J22L03, J02 rendered, J06, JUIA9N, and `web` (JW01): PASS.

## Later
- **The stalls while the ball rolls** (5.5–8.2 s) did not reproduce. No shader compiles while rolling in the Web build. One stall came just before a lost context, so memory pressure on the phone is the likeliest cause; this work lowers the memory held at Low. A phone log from the next build will show whether they remain.
- **The lane environment's backdrop** (each League's `environment.png`, 1536 × 1024, about 6 MB) stays loaded at Low: the environment scene holds it as an export, though the sweep draws a copy. Releasing it needs a change to the League environments (`assets/leagues/*/environment.gd`, Codex's lane).
- **The first boss compiles 5 programs again** that the first aim compiled: a plain lit StandardMaterial3D's shader (default features, the rival's lane trim among its users). Natively, a material with those features stays on every lane, so what lets the shader go in the Web build between the first aim and the first boss was not found. Once per run, during the boss's intro screen.
- **The lane is still rebuilt at every roll** (`new roll`, `next match`); reusing it is a larger change.
