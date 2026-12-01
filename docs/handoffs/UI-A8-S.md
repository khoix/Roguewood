# Agent task handoff — UI-A8-S, Salvage's alley, backdrop and pin deck (the code-drawn theme)

## Assignment
- **Objective:** Wave 15 (moved from Codex by the owner, 2026-11-24): Salvage's code-drawn theme pieces to the UI-A8 and UI-A6 standards: its version of the 3D alley, its backdrop beyond it and its pin-deck finish. The celebrations are UI-A9-S, and the music is in AI-HANDOFF.
- **Owner:** Claude. Reviewer: the repository owner, by PR.
- **State:** DONE. They go live when Salvage is bound (E22-L03; checklist below). Until then JUIA8 runs them inside a House match.
- **Branch:** `claude/roguewood-build`.
- **Paths:**
  - src/presentation/alley_interior.gd (the Salvage branch, floor style 2);
  - src/presentation/throw_lab.gd (`dress_stage` builds the alley for `salvage` too);
  - assets/ui/backdrops/salvage_yard.gd, salvage_normal.tscn, salvage_reduced.tscn;
  - assets/leagues/salvage/pin_deck.gdshader and pin_deck.tres;
  - tests/backdrop_journey.gd (JUIA8 `_salvage`).

## What it is
- **The alley (the T):**
  - The floor is steel tread plate in 1.2 m riveted plates, with rust patches, the same shading, shadows and lamp pools as UI-A8b.
  - Rust-red girders for columns, corrugated iron round the pin deck, a dark corrugated roof.
  - Sodium work lamps hang on chains under the crossbar's front beam.
  - Each shoulder has a chain barrier on hazard-striped posts, and sodium lamp posts.
  - **By Division:** oil drums (1–2), tyre stacks (3–4), scrap piles with a gear and a bent pipe (5–6), crushed-car cubes two high (7–8).
  - **The Championship:** trophies on crates and hazard-tape bunting.
- **The backdrop:** the scrapyard at night.
  - A smoggy sky over a sodium glow, darker through the Divisions, with stars coming through, and smoke drifting slowly.
  - Junk heaps and car shapes along the skyline.
  - Two lattice cranes in the side zones, their jibs swinging slowly, each with a steady red lamp; one has a hanging car.
  - Crushed-car stacks under sodium lamps, and a gravel yard with tyre tracks.
  - A welding arc's glow from Division 3 and the furnace's from Division 6.
  - The Championship adds floodlights and slow rising sparks.
  - No strobe; reduced holds still. The horizon follows the camera, as UI-A8.
- **The pin deck:** rusted steel panels with rust streaks and riveted joins, under a narrow hazard band along the top. Static; only materials change, with no geometry or collision.

## Binding checklist for E22-L03 (when Salvage goes live)
In `assets/leagues/salvage/manifest.json`:
- **Pin deck:** `"pin_deck": "res://assets/leagues/salvage/pin_deck.tres"`.
- **Flank:** `"flank": {"normal": "backdrop.ui.salvage.normal", "reduced": "backdrop.ui.salvage.reduced"}`, with those two ids in `assets` pointing at `salvage_normal.tscn` and `salvage_reduced.tscn`.
- **Celebrations:** the three keys from `assets/ui/alley_screen/salvage/celebrations.json` (UI-A9-S).

Elsewhere:
- **Music:** `Soundtrack.TRACKS["league.salvage"]` is already set. Remove its WEB_EXCLUDE line in tools/web_textures.py.
- **The alley:** builds itself for the `league.salvage` theme (`dress_stage`).
- **JUIA8:** moves Salvage from the stand-in pass to the real League.

## Checks
- **JUIA8 (headless and rendered), all PASS:**
  - every room builds and differs;
  - no collision, and no alley face on a pin-deck wall's face;
  - ambient drift (well under 5% of the screen in 1.5 s) and a still reduced picture;
  - the reduced scene starts still, and the pin-deck shader is static.
  - Captures: `artifacts/ui-a8/rendered/salvage_*` (not committed).
- **Batch:** see the commit.
- **Not tried on a phone.** The room picture behind the T is still House's in the stand-in; Codex paints Salvage's (E22-L03-ART).

## Later
- **E22-L03 (2026-11-30):** the checklist is done: the manifest binds the pin deck, flank and celebrations; the music and the painted rooms ship on the Web; JUIA8 keeps its stand-in pass, and J22L03 plays the real League.
