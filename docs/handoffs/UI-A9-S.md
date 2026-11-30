# Agent task handoff — UI-A9-S, the Salvage celebrations and stings

## Assignment
- **Objective:** Wave 15 (moved from Codex by the owner, 2026-11-24, "Assign yourself anything you can do"): Salvage's alley-screen celebrations and their stings, on the UI-A9-H contract and to the standard of UI-A9-N (Neon).
- **Owner:** Claude. Reviewer: the repository owner, by PR.
- **State:** DONE for the scenes and stings. They go live when Salvage's theme is bound (E22-L03, after Codex's E22-L03-ART): the scene list is copied into `assets/leagues/salvage/manifest.json`.
- **Branch:** `claude/roguewood-build`.
- **Paths:**
  - assets/ui/alley_screen/salvage/: `salvage_kit.gd`, `celebration.gd`, 18 `.tscn`, `strike.wav`, `spare.wav`, `boss_defeated.wav`, `celebrations.json` (the scene list);
  - tools/author_salvage_celebration_stings.py;
  - tests/salvage_celebration_journey.gd (JUIA9S), tools/qa.py and the CI art shard (add-only);
  - docs/art/ASSET-LEDGER.md.

## What it is
- **The look:** a scrapyard at night under a work lamp.
  - A corrugated iron wall, a gravel floor and drifting dust.
  - A hazard-striped frame with corner rivets, drawn again over each scene, so things entering from off the screen pass behind it.
  - Stencilled words with a dark shadow.
- **Strikes (1.8 s):**
  - Crusher: a press stamps the scattered pins into a cube ("CRUSHED IT").
  - Magnet: a crane magnet carries every pin away ("CLEAN SWEEP").
  - Weld: a weld bead writes STRIKE! in hot metal that cools ("SEAMLESS").
  - Conveyor: the knocked pins ride a belt into a shredder ("ALL TEN SCRAPPED").
  - Scrap Heap: the pins land on a heap and a flag goes up ("TOP OF THE HEAP").
- **Spares (1.6 s):**
  - Wrench: a tumbling wrench knocks the last two ("TIGHTENED UP").
  - Hook: a crane hook yanks the last pin ("PICKED CLEAN").
  - Patch: a plate is riveted over the last hole ("PATCHED UP").
  - Tin Cans: cans clatter off a rail ("CANS DOWN").
  - Spare Parts: a gear, a bolt, a spring and a nut fly into a row ("SPARE PARTS").
- **Rival endings (3.0 s), each turning the rival's rule on them:**
  - **Miser Moll:** her till springs open and the coins fly ("TILL'S OPEN"); her IOU lands and is stamped PAID ("PAID IN FULL").
  - **Grimewell:** a rag scrubs the grime off his portrait ("SCRUBBED CLEAN"); a dull pin is buffed to a shine ("SHINE'S BACK").
  - **Scrapjack:** the press stamps SCRAPPED across his portrait ("STRIPPED BARE"); the rust flakes off his frame ("RUST OFF").
  - **Scrapjack, Salvage Champion:** a crown welded from scrap, then gilded ("CROWNED IN SCRAP"); the trophy rises out of the heap ("TITLE CLAIMED"). Both have the gold flourish.
- **The contract:**
  - play/skip/duration/finished;
  - reduced motion holds the final tableau;
  - reduced flash (or reduced motion) stops the shakes, the magnet's pulse and the moving belt and sparks.
- **Stings** (original synthesis, deterministic):
  - Voices: struck metal (four inharmonic partials), a ratchet, a brass chord and a thud.
  - Lengths: 0.85, 0.65 and 1.25 s, as House and Neon.
  - Each about -20.5 dBFS RMS after a gentle soft clip, peak at most -6 dBFS.
  - Not auditioned by Claude.
- **Portraits:** Miser Moll's and Grimewell's sheets (Codex's E21-R08 and E21-R09, integrated 2026-11-30) appear in their endings. Scrapjack's two (E21-R10) are not delivered yet; his frames show a "?" until they land, with no code change needed.

## Checks
- **JUIA9S (headless and rendered):**
  - the list passes `LeagueTheme.celebration_gaps` (five strikes, five spares, two per rival, all present), and each scene is listed once;
  - the three stings load and are short;
  - every scene lasts its time, finishes once at its end and once on skip, and moves over its play;
  - each holds one still tableau under reduced motion;
  - a rival with a delivered portrait shows it.
  - Contact sheets: `artifacts/ui-a9-s/scenes/rendered/` (not committed).
- **Batch, local (2026-11-30), all PASS:** unit, content, JUIA9S (headless and rendered), JUIA9N.
- **Fixes after looking at the captures:**
  - text was drawn by its baseline (now from the top of its box);
  - the rival props moved clear of the words;
  - the belt moved clear of the tagline;
  - the champion's tagline no longer repeats "Salvage Champion";
  - the border is drawn over the scene.

## Next
- **E22-L03:** copy `celebrations.json`'s three keys into Salvage's manifest when its theme is bound. A boss journey like JUIA9NB then checks them live.
- **Salvage's pin deck, alley and backdrop, and music:** Claude's next.
