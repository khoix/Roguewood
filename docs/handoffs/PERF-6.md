# Agent task handoff — PERF-6, the alley floor's light and shadow baked into maps

## Assignment
- **Owner:** Claude, found while chasing JW01's intermittent CI failures (2026-11-30).
- **State:** DONE (implementation and checks). Not tried on a phone.
- **Branch:** `claude/roguewood-build`.
- **Paths:** `src/presentation/alley_interior.gd` (`FLOOR_SHADER`, `_floor_material`, `_bake_light_maps`, `_texels`).

## What was wrong
- **JW01 failed now and then on CI:** "the flick commits a throw" timed out with the Web game at 5 fps (the roll cancelled as too slow). It failed on d882cad (a rerun passed) and on a100a60.
- **Locally the roll ran at 7 fps** in headless Chromium (software rendering), where the test's note says about 13 was usual.
- **The cause:** UI-A8b's floor shader looped, for every floor fragment, over up to 24 lamps and 48 blob shadows. With the loops switched off for a trial the roll ran at 9–11 fps. The floor covers much of the screen, so a phone's GPU likely paid this too.

## Change
- **Baked once per alley build:** two small maps over the whole floor at 0.1 m a texel (100 × 250):
  - the shadows' shade (L8);
  - the lamps' colour (rgb) and strength (a, halved so overlapping pools fit).
- **The shader samples both once** (linear filtering) and steps the strength into four levels, as before.
- **Kept the look:**
  - A lamp's faint tail below the first step lit nothing before, so the bake drops it from the strength; otherwise tails of neighbouring lamps added up into larger pools.
  - The colour is weighted by each lamp's whole falloff, so pool edges keep their hue rather than blending toward black.
  - The steps apply to the strength only, not per colour channel, so the hue doesn't shift.
- **Cost:** about 10 ms per alley build on desktop (GDScript, only the texels within each lamp's or shadow's radius); 125 KB of texture.

## Measured
- **Web roll frame rate (headless SwiftShader, not a device):** 7 before; 10–12 after.
- **Look:** JUIA8's rendered captures before and after differ in about 1–2 thousand pixels at 1280 × 720 (from 16–20 thousand with a first, plainer bake): the sky's animated twinkles and light-step contours shifted by about a pixel.

## Checks
- `web` (JW01) twice: PASS.
- `unit`, JUIA8 (headless and rendered), J01, J02 rendered, J22L02 rendered, J03C25: PASS.

## Later
- **2026-12-01:** JW01 failed once more on CI (`c83206f`, 6 fps). The cause was the test's flick: three equal 150 px steps left only the last step inside the game's release window, which reads as "slow" at 5–6 fps. The flick is now a short lift, then the rest of the stroke with the release. Locally it passes with the throw committed at 3–4 fps. The game's input rules are unchanged.
