# AV-S1 — Salvage unlock-spine partial checkpoint

Status: IN_PROGRESS, 2026-12-01. Timer 01:18:28–01:28:28 UTC.
Coordinator 242fa0c (Wave 15 close/Wave 16 claims) merged with merge commit 6a5d3dd.
No main push, PR, rebase or force-push.

## Delivered in this checkpoint

Six original painted identities: pin.chain, pin.polished, pin_mod.copper_coating,
ball.rebuilt, ball_mod.title_weld, charm.carbon_copy. One intact 1536x1024 RGBA
source in assets/items/salvage/source.AV-S1.png; twelve icon/card AtlasTextures
and six rarity-treatment resources. Source prompts, provenance and SHA-256:
docs/art/briefs/AV-S1.md and docs/art/ASSET-LEDGER.md.

The canonical cards now show these illustrations. Completion flags remain false:
in_play, activation, sound and reduced_motion are still unfinished. Catalogue
changes are ONLY these six items' icon/card/rarity_treatment fields; no behaviour,
price, weight, unlock, condition, effect or completion flag changed. The authoring
script preserves every other catalogue byte: tools/author_salvage_s1_identities.py.
No AV-S2 assets begun; no Wave 17 work.

JAVS1C is an art-shard journey using the real CardView and ItemAssets resolver,
with three canonical cards per capture and each icon at 44/72px. All six complete
silhouettes fit; Chain versus Polished is visibly distinct, repaired plates,
copper tin, crown weld and linked duplicate plates read at small size. Original
PNG is unmodified, no resampling or alpha cleanup. PACK-A applied after import.

## Verification

PASS: pinned Godot 4.5.2 import, unit, content, JAVS1C and J03C23 headless and
rendered. J03C23 preserves all independent scoring/payout checks and real throws;
it does not capture the new art-specific cues, which are not implemented yet.
Both JAVS1C images visually reviewed, including after the lossy reimport.
web_textures.py --check and git diff --check pass. Authoring rerun is byte-identical;
a semantic catalogue audit confirms only the eighteen intended asset fields changed.

Local ignored captures (never committed):
- artifacts/av-s1/contact/rendered/identities_0.png: Chain/Polished/Copper.
- artifacts/av-s1/contact/rendered/identities_1.png: Rebuilt/Title Weld/Carbon Copy.
Native mechanics log: artifacts/e18-c23/{headless,rendered}/journey.log.

Web: first attempt blocked by absent 4.5.2 templates. Official archive downloaded
and SHA-512 checked against tools/godot-downloads.sha512, then Web templates
installed under /tmp/rw-xdg/data/godot/export_templates/4.5.2.stable. Chromium
installed with Playwright into /tmp/rw-playwright. Export produced index.pck
55,675,596 bytes (55.68 MB), below the unchanged 60 MB budget; see
artifacts/e26-w01/headless/sizes.json. Browser journey PASS (qa.py web, 76 s), including committed-roll resume and
WebGL context-loss/reload recovery. The initial missing-template failure is
retained in /tmp/rw6-web.log; successful retry /tmp/rw6-web-retry.log.
No physical-phone, speaker or performance claim.

## Exact resume (High effort)

1. Fetch and merge coordinator advances. Keep the six identity resources; finish
   AV-S1 before AV-S2. Read E17-D18 and E18-C23 plus latest catalogue values.
2. Add in-play pin/ball looks and modification treatment through existing art
   adapters, preserving all collision/physics and the rotating ball markers.
3. Add resolver-driven activation/sound and reduced-motion cues: Chain's actual
   fallen-neighbour links; Polished resisting Dull Pins; Copper's money versus
   Value under Frugal House; Rebuilt's activation (count now delivered); Title Weld
   surviving Rust while others dim; Carbon Copy's activation (rightward link now delivered) and the
   authoritative Copy of X log. No independent presentation reward arithmetic.
4. Extend the registered JAVS1 extension of J03C23 with remaining native art observations,
   shop/Binder captures and reduced/negative cases; add it to QA/CI's art shard.
   Extend contact evidence to activation/sound/reduced resources. Enable artwork
   and effects_audio only after all required slots and native checks resolve.
5. Run PACK-A, unit/content, affected headless/rendered journeys and qa.py web;
   inspect evidence, update this handoff/ledger/index and push a clean checkpoint.
6. Then AV-S2 (Medium–High): E17-D19/E18-C24, J03C24. Inspect existing Gold Ball
   assets first (E18-C24 says D01 art already exists). Spread must show the chosen
   neighbour in RunInventory.mod_links. Strongbox needs a standing-pin case:
   the inherited J03C24 strike-only flow does not pay Strongbox.

Runtime: see E21-R08 for pinned binary. This session discovered DISPLAY=:0 with
XAUTHORITY=/dev/shm/codex-orbit-desktop/runtime-rzvbzH/Xauthority, writable XDG
under /tmp/rw-xdg, LP_NUM_THREADS=2. Web retry also sets
PLAYWRIGHT_BROWSERS_PATH=/tmp/rw-playwright. Rediscover display path on resume.

## Session 2 — inventory cues (2026-12-01, 03:20:45–03:30:45 UTC limit)

Coordinator 60ff3b4 merged with merge commit 3f7c730. AV-S1 remains partial.
Added read-only salvage_s1_presentation.gd: Carbon Copy connects to the actual
next Charm and names it in its tooltip; Rebuilt Ball displays the actual card's
carried-modification count, including under Rust. Horizontal and wrapped layouts
have static connectors, identical under reduced motion. Both overlays hide when
ability effects are disabled. No catalogue fields or game mechanics changed.

JAVS1 is now registered in QA and CI's art shard. It inherits J03C23's actual
throws and independent score/log checks, adds twelve native captures, validates
inventory order, absent/rightmost source, counter data, reduced motion, effects
off, and unchanged inventory. Initial capture checks caught the intro reaction
hiding the Charm rail: the journey now waits for the rail to be visible.
Visual inspection also found the landscape panel hiding the connector; its
presentation layer now draws above that background.

This session: unit/content PASS; JAVS1 headless/rendered PASS before the final
layer fix, with final reruns recorded below. PACK-A found no image changes.
No new raster/audio source. Existing source hash is unchanged. The fixture uses
C20's unthemed lane, not the live Salvage environment; its legacy mural is not
an environment regression. No phone/audio/performance review claimed.

Owner review: artifacts/av-s1/native/rendered/s1_{moll,grimewell,rust}_{portrait,landscape}_{normal,reduced}.png.
Especially s1_grimewell_portrait_reduced.png (counter/link) and
s1_rust_landscape_normal.png (Rust/counter/link). Images remain ignored locally.

Exact next step: finish the six items' in_play resources, beginning with Chain,
Polished and Rebuilt, then Copper/Title Weld modification treatments. Finish
resolver-driven activations, sounds and reduced-motion resources and Title Weld's
visible Rust survival. Extend JAVS1 to these plus shop/Binder and negative cases.
Carbon Copy link and Rebuilt history count are already implemented; do not redo.
Completion flags remain false until every required slot and check resolves.
AV-S2 remains NOT_STARTED. Continue the checklist above from step 2.

Final validation: unit/content and PACK-A check PASS. Final-layer JAVS1 headless
PASS (17 s). Earlier Web PASS: index.pck 55,679,436 bytes (55.68/60 MB).
The first final-layer reruns hit sandbox socket/X11 access errors; rerun with
network/display access without weakening X access controls. See final result below.

Final-layer rendered JAVS1 PASS (21 s); Rust landscape capture visually
confirms the copper connector above the panel and the 2-mod counter.
Final-layer Web rerun was still pending while preparing the timed checkpoint;
resume by checking /tmp/rw7-z-web-retry.log if no result is recorded below.
