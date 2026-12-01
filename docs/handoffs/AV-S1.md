# AV-S1 — Salvage unlock-spine art

Status: **DONE**, Codex implementation and verification, 2026-12-01.
Branch: codex/roguewood-build. Latest verification: **Session 10** below.
Coordinator 61739d5 was merged by f6abff7; coordinator integration of this
completion checkpoint is separate from implementation status.

All six items have their required painted identities, spatial treatments,
resolver-driven activations, sounds and reduced resources, with native normal,
reduced, negative, rule, Shop and Binder evidence. The artwork/effects_audio
flags are true. No scoring, prices, unlocks or integrated flags changed.
Next: AV-S2, Medium–High effort. Exact resume and owner captures: Session 10.

The earlier sections below are chronological checkpoint history; their partial
statuses and pending steps are superseded by Session 10 and this DONE status.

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

## Session 3 — three in-play finishes (2026-12-01, eight-minute checkpoint)

Timer 03:44:30–03:52:30 UTC. Coordinator c83206f merged by 66e57de.
Chain Pin now uses linked iron bands with copper collars; Polished Pin uses
bright satin steel with a gold collar; Rebuilt Ball uses patched steel and copper
weld seams. Rebuilt's repair studs follow the actual carried-modification count
and the recorded frame_growth during a throw. Twelve studs maximum are shown;
the existing numeric badge remains the exact count above that. Shared materials
are duplicated before instance-specific count updates. No geometry, collision,
physics, scoring or inventory mutation. Existing grip/rotation markers retained.

Only three catalogue in_play fields changed; semantic audit confirms all other
fields and completeness flags identical. No new raster/audio. PACK-A applied
(0 image changes); shader source hash and provenance in the ledger. AV-S1 stays
IN_PROGRESS and AV-S2 NOT_STARTED.

JAVS1 now checks actual pin/held-ball materials and the two-stud history, in both
layouts and motion modes. Three extra rack-detail captures use a diagnostic
camera on the actual production meshes; gameplay camera restored before throws.
The initial extension failed because its post-resize tap missed the card and
left it armed. Added a layout wait and a restored-unarmed assertion; inherited
independent scores and log checks then passed. No mechanics tests weakened.
Close-up review caught Polished too dark; its static satin reflection was
brightened for the final rerun. This is not the pending Dull Pins activation.

Owner captures: artifacts/av-s1/native/rendered/s1_grimewell_rack_detail.png
(Polished in front, Chain behind), s1_grimewell_landscape_normal.png (held
Rebuilt), s1_rust_portrait_reduced.png (history/link under Rust). All fifteen
captures remain local/ignored. C20 fixture still uses the unthemed lane.

Exact resume: Copper Coating and Title Weld modification treatments, including
Title Weld visibly surviving Rust while the Coating dims. Then finish all six
resolver-driven activations/sounds/reduced-motion slots; add native activation,
negative and shop/Binder evidence. The three in-play slots above are now bound;
do not regenerate the painted identities or redo the Copy/history overlays.
Keep completion flags false until every required slot resolves. Then AV-S2.

Validation so far: unit (71 s), content (17 s), PACK-A and catalogue semantic
audit PASS. Corrected JAVS1 passed headless (14 s) and rendered (21 s); final
Polished/camera rerun results follow. Previous session's late Web rerun failed
at title-screen timeout. This session exported 55,718,776 bytes (55.72/60 MB),
but concurrent Web testing failed loading-animation geometry and a slow flick
(5 fps). Retrying separately; no browser/performance pass claimed from that run.

Final material/camera JAVS1 PASS: headless 26 s, rendered 40 s. Final rack
detail reviewed: Chain links visible behind the bright satin Polished pin; held
Rebuilt has copper plate seams and preserved rotation spots. PACK-A check and
diff check PASS. Web retry still hit slow-flick cancellation at 3 fps; it
overlapped the final native rerun. One final isolated Web check is running.

Final isolated Web PASS (68 s): index.pck **55,718,920 bytes** (55.72 MB),
below the unchanged 60 MB budget. This final export includes the satin adjustment.
Successful log: /tmp/rw8-final-web.log; earlier failed logs are preserved.
All required checks for this scoped checkpoint now pass. AV-S1 remains partial.
Next ten-minute session is scheduled for 2026-12-01 08:24 UTC.

## Session 4 — Copper Coating and Title Weld (2026-12-01)

Timed session 08:28:37–08:38:37 UTC maximum. Coordinator 687f6ad merged by
9161747, including E24a; no coordinator-owned balance data edited afterward.
AV-S1 remains IN_PROGRESS; AV-S2 NOT_STARTED. Completion flags remain false.

Delivered two in_play scenes. Copper adds a scratched copper sheen to the real
pin, turning matte charcoal when suppressed. Title Weld adds a gold weld ring
and crown teeth on the real ball, staying gold through Rust. It is one combined
visual mesh per ball; holes, rotation spots, host materials and colliders are
untouched. Cached material updates only run when active/effects state changes.
No new PNG/audio; original source hashes are recorded in ASSET-LEDGER.md.

The read-only adapter uses RivalRules.frame_loadout for Copper (including the
existing repair exceptions), and mod_plays for Title Weld. No presentation reward
calculation, rule duplication or inventory writes. Title Weld's hand badge names
its active-through-Rust state. Ability-effects-off removes emission; normal and
reduced motion retain the same static identity. No moving or flashing treatment.

JAVS1 checks actual overlay nodes, shader active state and gold material/emission
under Moll, Grimewell and Rust, plus effects-off. Existing independent scores,
log assertions, unchanged-inventory and layout checks remain intact. All fifteen
captures regenerated. Visually reviewed paired s1_grimewell_rack_detail.png /
s1_rust_rack_detail.png (copper versus charcoal), and s1_rust_landscape_normal.png
(gold seam under Rust). These are in artifacts/av-s1/native/rendered/, ignored.
The rack detail is a diagnostic camera on actual meshes; native layouts are also
captured. This fixture is not live Salvage environment evidence.

Initial verification PASS: import 7 s, unit 53 s, content 15 s, JAVS1 headless
29 s and rendered 36 s. PACK-A made no image changes. Semantic catalogue audit:
only Copper and Title Weld in_play fields changed relative to merged HEAD;
effects, prices, unlocks, weights and flags identical. Final checks below.

Exact resume: author the six activation/sound/reduced_motion resources. Read
ability_director.gd _step, ability_score_rows.gd and modification_events.gd to
project authoritative events. Copper must distinguish actual money from Value
under Frugal House; Title Weld's paid cue survives Rust. Chain counts actual
fallen neighbours; Polished signals resistance to Dull Pins; Rebuilt uses recorded
growth; Carbon Copy names the actual copied Charm. No fabricated reward math.
Extend JAVS1 with native paid/negative/reduced/skip evidence and shop/Binder
captures, then enable completion flags only when every required slot resolves.
The five in-play materials/scenes and Copy/history overlays are already bound.
Then AV-S2. Do not start Wave 17. No new session scheduled by this automated run.

Final validation PASS: JAVS1 headless 17 s / rendered 26 s; PACK-A check,
diff check and semantic audit. Isolated Web PASS in 87 s; index.pck is
**55,729,316 bytes (55.73 MB / 60 MB)**. Logs: /tmp/rw9-batch.log,
/tmp/rw9-final-headless.log, /tmp/rw9-final-native.log and /tmp/rw9-web.log.
No hardware-phone, speaker or performance claim. AV-S1 remains partial.

## Session 5 — six visual activations (2026-12-01)

Timer 11:42:31–11:52:31 UTC maximum. Coordinator origin at 687f6ad already
merged; no new coordinator commits. AV-S1 remains IN_PROGRESS, AV-S2 untouched.

Bound all six activation and reduced_motion resources. Original copper/ivory
annotations surround existing identity art. Chain marks actual fallen neighbours
and draws links from its rack position; Polished has a glint and Dull-resistance
accent; Copper distinguishes money from Frugal Value; Rebuilt shows recorded
modification studs/count; Title Weld has a crown/weld cue; Carbon Copy retains
copy_of and the authoritative Copy of X log and existing neighbour link.
Copied payouts and multiplier operations retain their proper label units.

salvage_s1_events.gd reads exact effect-index ownership and resolver events,
including phase, amount, count, operation and copy_of. Chain's links use the
shared neighbour table intersected with the actual fallen set, not reward math.
The existing RivalRules.paid filter rejects suppressed income cues. Generic
projections for these six are replaced to avoid duplicate activations. Keys include
effect index so Chain's base and neighbour contributions remain distinct.

No new images/audio; six reduced AtlasTexture views preserve the intact painted
source. Cues remain static under reduced motion/flash using the existing glyph
contract. Existing skip/effects-off routing is retained. Only twelve catalogue
activation/reduced_motion fields changed; semantic audit confirms flags, rules,
prices and unlocks unchanged. Sound slots remain empty and both flags stay false.

JAVS1 now allows natural score reveals and captures seven paid cases, while
retaining independent banks/payouts and all earlier native observations. It checks
actual copied identity, Rebuilt count/amount, Chain linked count, Copper units,
Frugal no-money and Rust no-Copper cases. Initial negative assertion incorrectly
included earlier matches' payout history; fixed by limiting it to the current
frame. Captures include early unruled matches, Moll's Value conversion, and
Grimewell's Rebuilt/Title cues. This is not full all-items × all-settings coverage.

New owner captures (artifacts/av-s1/native/rendered/):
- s1_paid_pin_chain_add_value.png: six counted neighbours and rack links.
- s1_paid_pin_polished_add_value.png: Polished paid cue (unruled match).
- s1_paid_pin_mod_copper_coating_add_value.png: Moll's +25 Value.
- s1_paid_pin_mod_copper_coating_payout.png: actual +$1 in an unruled match.
- s1_paid_ball_rebuilt_add_mult.png: recorded growth +4 Mult.
- s1_paid_ball_mod_title_weld_add_mult.png: Title's +4 Mult.
- s1_paid_charm_carbon_copy_add_mult.png: Copy of Flat Bonus.
All are local/ignored; QA now requires 22 captures. Reviewed links, conversion
and Title cue; review caught a caption/arc overlap, adjusted for final rerun.

Unit 61 s and content 23 s PASS. Corrected JAVS1 headless 18 s / rendered 30 s
PASS. PACK-A unchanged, semantic audit and diff check PASS. Final validation below.

Exact resume: synthesize/author six distinct item sounds, bind sound slots and
verify real playback/voice bounds via the native cues. Finish native shop/Binder
captures, deliberate skip/effects-off paid cases, normal/reduced coverage for
all six, and targeted Dull-resistance/Title-under-Rust activation captures.
Review Copy against more than Flat Bonus (payout/multiplier cases) and quiet
zero/missing-target cases. Run unit/content, affected journeys in both modes,
PACK-A and isolated Web. Only then enable artwork/effects_audio where the full
contract is satisfied. Visual identities/in-play/activation/reduced slots are
already bound; do not regenerate them. Then AV-S2, no Wave 17 work.
Next ten-minute session scheduled for 2026-12-01 14:22 UTC (06:22 Pacific).

Final native PASS: JAVS1 headless 34 s / rendered 57 s. Final Title caption,
Carbon Copy +4 Mult with Copy of Flat Bonus log, and actual Copper +$1 capture
visually reviewed. All 22 required captures exist. First Web export PASS (91 s),
55,745,564 bytes; final caption-version export is rerunning. No audio/hardware
claim, and no completion flags enabled.

Final caption-version Web PASS (79 s): index.pck **55,745,756 bytes**
(55.75 MB / 60 MB). Logs /tmp/rw10-final-headless.log,
/tmp/rw10-final-native.log, /tmp/rw10-final-web.log; initial assertion failure
retained in /tmp/rw10-batch.log. This scoped checkpoint is validated; AV-S1
remains incomplete for the exact resume work above.

## Session 6 — six original item sounds (2026-12-01)

Timer 14:19:15–14:29:15 UTC maximum. Coordinator 0fcc7bb (UI-53) merged with
236654f. New Pins view/card interactions retained; no coordinator-owned changes.
AV-S1 remains IN_PROGRESS; AV-S2 untouched. Neither completion flag is enabled.

Bound six sound slots: Chain iron triplet (420 Hz), Polished bright steel ping
(1180 Hz), Copper paired ticks (760 Hz), Rebuilt low repair knock (185 Hz), Title
Weld rising metal notes (540 Hz), Carbon Copy paired paper impressions (680 Hz).
Original procedural foley plus deterministic layered rhythms, no donor samples
or recordings. Sources are 0.30–0.42 s, mono 22050 Hz 16-bit PCM, -6.745 dBFS
peak. Zero-valued endpoints and short fades avoid boundary clicks. Godot imports
use the existing QOA convention, without looping. Regeneration is byte-identical;
all six hashes are distinct. Recipes, measured RMS and hashes are in
assets/audio/salvage_s1_sources.json and ASSET-LEDGER.md.

JAVS1 now paces score reveals against wall time (Dummy audio mixes independently
of fixed-fps simulation). It requires native audio_played history for each item
and a nonzero maximum of at most four simultaneous voices. Probes replay an
observed Title Weld event through the real bridge: skipped and muted calls are
silent; after voices/debounce expire, an unmuted positive control plays. These
are adapter probes, not a claim of real user taps on mute/skip controls. Existing
independent scoring, payouts and all visual checks remain intact.

Added two required native captures: s1_paid_polished_dull.png and
s1_paid_title_rust.png under artifacts/av-s1/native/rendered/. Prior 22 captures
remain required. These show the paid resistance accents, complementing the
previous spatial Copper/Title comparison. No capture is committed.

Initial PASS: unit 52 s, content 20 s, JAVS1 headless 84 s and rendered 99 s
(includes all-six native audio dispatch). Source audit confirms six unique,
reproducible files with zero endpoints, peak below -6 dBFS and expected formats.
Catalogue audit confirms ONLY six sound fields changed relative to merged HEAD;
mechanics, prices, unlocks and flags are identical. PACK-A unchanged. Final
capture/probe validation and Web result recorded below.

Exact resume: complete shop/Binder captures for all six; native deliberate
skip/effects-off/settings cases; normal/reduced activation coverage for every
item; Carbon Copy beyond Flat Bonus (payout/multiplier and quiet zero/missing
neighbour). The Dull/Rust targeted activation captures are now registered.
All prior spatial treatments, visual/reduced cues and sounds are bound; do not
regenerate them. Subjective listening/phone mix was not checked; this session uses Dummy and
claims engine playback dispatch only. Keep flags false until the
remaining contract evidence resolves, then run the required checks and finish
AV-S1 before AV-S2. High effort remains appropriate. No Wave 17 work.
This is the scheduled session; no further session was scheduled here.

Final native PASS: JAVS1 headless 73 s / rendered 86 s, with all six native
audio dispatch assertions, four-voice bound, skip/mute silence and unmuted
positive control. All 24 required captures produced. Dull-resistance and
Title-under-Rust captures visually reviewed. PACK-A and diff checks PASS.
Final logs: /tmp/rw11-final-headless.log and /tmp/rw11-final-native.log.

Isolated Web PASS (68 s): index.pck **55,782,644 bytes** (55.78 MB / 60 MB).
Log /tmp/rw11-web.log; no budget change. Scoped audio checkpoint validated;
AV-S1 remains incomplete for the explicit resume work above.


## Session 7 — native Binder evidence (2026-12-01)

Eight-minute session began 14:29:32 UTC, deadline 14:37:32 UTC. Fetch completed;
coordinator 0fcc7bb is already merged (236654f); no new merge needed.

Added JAVS1B (tests/salvage_s1_binder_journey.gd), registered in qa.py and CI art
shard. Real keyboard input opens the Clubhouse Binder, selects each category and
all six entries, and opens/closes each native preview. Assertions check selected
identity, preview visibility, resolved texture and absence of the pending-art
mark on the actual CardView. No inventory fixtures, catalogue changes or new art
sources. Existing provenance and source hashes remain valid.

Six portrait captures visually reviewed in artifacts/av-s1/binder/rendered/:
- s1_binder_pin_chain.png
- s1_binder_pin_polished.png
- s1_binder_pin_mod_copper_coating.png
- s1_binder_ball_rebuilt.png
- s1_binder_ball_mod_title_weld.png
- s1_binder_charm_carbon_copy.png

All six show the painted identity with legible native text and Close control.
Polished, Rebuilt, Title Weld and Carbon Copy correctly show locked/dim art on
this fresh career; Chain and Copper show available art. This is fresh-career
Binder evidence, not earned/unlocked or Shop coverage. No production changes.

Checks: web_textures.py PASS (0 updated), final JAVS1B headless 25 s/rendered
25 s PASS, unit 53 s PASS, content 23 s PASS. Existing JAVS1 was not rerun because
only the separate Binder journey/QA registration/documentation changed; Session 6
records the last native activation validation. Web result follows below.

Exact resume: start with six real Pro Shop offer-sheet captures (logged fixture
stock is acceptable for presentation evidence; do not claim random availability),
then native deliberate skip/effects-off/settings cases, normal/reduced paid
activation coverage for every item and Carbon Copy payout/multiplier/quiet-zero/
missing-neighbour cases. Binder fresh-career evidence is done. Keep completion
flags false until remaining contract evidence passes; then final AV-S1 validation
and AV-S2. No Wave 17 work. Next scheduled ten-minute session: 19:29:32 UTC.

Isolated Web PASS (78 s), index.pck 55,782,692 bytes (55.78 / 60 MB).
PACK-A --check and git diff --check PASS. Captures are local/ignored and
regenerable using JAVS1B; CI art shard now requires the same six images.


## Session 8 — Shop previews and real settings input (2026-12-01)

Scheduled ten-minute session began 19:28:06 UTC; deadline 19:38:06 UTC.
Fetched coordinator 61739d5 and merged with merge commit f6abff7 (UI-54's
Division signs). No conflicts; Claude's sign/theme files left unchanged afterward.

JAVS1S reaches the real Pro Shop by a real opener strike (560 banked, independent
resolution 560), then logs temporary stock for each of the six AV-S1 IDs at its
production price. Real focused offer input opens each sheet; Back closes it.
The test checks the actual resolved CardView texture, identity/name/price,
viewport fit and unchanged inventory/wallet after every preview. Original stock
is restored. No purchases or unlock bypasses; four locked items show the native
"Can't buy: Locked" message and disabled Buy. The fixture only proves presentation,
not natural random stock availability or purchase/unlock behavior.

Twelve captures reviewed: artifacts/av-s1/shop/rendered/
s1_shop_{pin_chain,pin_polished,pin_mod_copper_coating,ball_rebuilt,
ball_mod_title_weld,charm_carbon_copy}_{portrait,landscape}.png.
Cards, silhouettes, titles, full tradeoff text and controls fit in both layouts.
Initial test compared logical canvas rectangles with physical root dimensions;
corrected the assertion to scene.get_viewport_rect(). No production layout fix.

JAVS1 now changes Reduced Motion and Ability Effects through actual Options /
Sound & Effects button input, replacing its direct variable writes. Three new
landscape captures, artifacts/av-s1/native/rendered/s1_{moll,grimewell,rust}_effects_off.png,
reviewed: no Copy connector or Rebuilt-history overlay, no Copper/Title emission;
painted identities remain and Title Weld remains mechanically active through Rust.
Settings restoration and unchanged inventory are asserted. All independent
scoring/payout checks and existing native audio-dispatch checks remain intact.

Checks PASS: unit 45 s, content 14 s; JAVS1S headless 19 s / rendered 22 s;
final JAVS1 headless 72 s / rendered 86 s (27 required captures); texture policy
(0 updated; --check also passes); git diff --check. Unit/content ran after Shop
addition; subsequent edits only changed the tested JAVS1 journey/QA capture list.
Logs: /tmp/rw13-{headless,native}.log, artifacts/av-s1/{shop,native}/{headless,rendered}/journey.log.
Web result follows below. No assets, catalogue slots/flags, or production code
changed. Source PNG hash reverified against ASSET-LEDGER; no new provenance.

Exact resume: finish paid normal/reduced coverage for every item (existing paid
captures do not cover every item in both modes), native deliberate scoring Skip
and muted/effects-off paid cases (existing silent probes replay observed events,
not native Skip/Mute input), and Carbon Copy beyond Flat Bonus: payout/multiplier,
quiet zero and missing-right-neighbour cases. Native Reduced Motion and Ability
Effects toggles plus effects-off spatial captures are DONE; do not redo Shop or
Binder previews. Keep flags false until technical coverage is complete, then
final AV-S1 checks and AV-S2 (Medium–High). AV-S1 remains High. No Wave 17 work.
No further session scheduled during this automation.

Isolated Web PASS (66 s): index.pck 55,793,444 bytes (55.79 / 60 MB).
Log /tmp/rw13-web.log. Budget unchanged; all scoped checks complete. Stop at this
coherent checkpoint within the ten-minute limit; AV-S1 remains IN_PROGRESS.


## Session 9 — native Mute and score Skip (2026-12-01)

Five-minute session started 22:21:29 UTC; deadline 22:26:29 UTC. Fetch/merge:
coordinator 61739d5 already merged by f6abff7; no new merge needed.

Added JAVS1N to qa.py and CI art shard. Logged practice/C23 rack fixture; real
throws and Sound & Effects Mute input, then real score-panel Skip, then unmuted
positive-control throw. Checks require Chain, Polished, Copper and Carbon Copy
in every frame's native cue history. Muted events never dispatch audio; skipped
remaining events never dispatch audio; the unmuted control dispatches each of
the four. All three throws bank 2016 and pay $1, matching independent resolution.
Three native outcome captures reviewed in artifacts/av-s1/negative/rendered/:
s1_native_muted.png, s1_native_skipped.png, s1_native_unmuted.png. Score/log and
navigation remain legible. Captures show outcomes; engine histories prove sound
dispatch/suppression (Dummy audio, not subjective listening).

No new source assets, production code or catalogue changes. Existing source
hashes/provenance unchanged. web_textures.py reports 0 updates. Unit/content and
final headless/rendered/Web results follow below. The older JAVS1 was not rerun:
this session adds an independent journey with its inherited scoring checks.

Exact resume: remaining normal/reduced paid coverage for every item; extend
native Mute/Skip to Rebuilt and Title Weld, and test effects-off paid cases;
Carbon Copy payout/multiplier/quiet-zero/missing-neighbour cases. Chain, Polished,
Copper and Copy native Mute/Skip are done. Preserve the existing Shop/Binder and
motion/effects controls evidence. Completion flags stay false; finish AV-S1
before AV-S2. No Wave 17 work. Recommended AV-S1 effort remains High.

PASS: unit 49 s, content 20 s; final JAVS1N headless 20 s/rendered 23 s,
including per-item event presence in all three frames. Captures re-generated by
the final run; PACK-A --check and diff check PASS. Source PNG hash reverified
unchanged. Logs: /tmp/rw14-{batch,native-final,headless-final}.log.
Isolated Web PASS (65 s), index.pck 55,793,492 bytes (55.79 / 60 MB).
Log /tmp/rw14-web.log. All scoped checks complete; stop within five minutes.

## Session 10 — completion evidence (2026-12-01)

Ten-minute session began 23:41:33 UTC; deadline 23:51:33 UTC. Coordinator
61739d5 is already merged (f6abff7). No new merge or ownership changes.

JAVS1N now uses all six AV-S1 items, including the logged Rebuilt card with two
carried modifications and Title Weld from J03C23. Five real throws cover native
Mute, score Skip, unmuted normal, reduced motion and effects-off. Every frame
requires all six identities in its resolver-driven cue history and independently
checks score/payout. Both paid modes require a visible cue for each item, exact
icon resource, positive resolver amount and the expected still/animated mode.
Effects-off hides the paid glyph throughout scoring and the Copy connector;
sounds continue normally, as the existing Ability Effects control specifies.
The real between-match Shop is crossed without purchases; no match targets,
prices, scoring or unlock behavior is changed.

JAVS1COPY (new, qa.py and CI art shard) checks four logged Charm-row fixtures by
real throws: Finisher (Copy ×2 Mult; total bank 2240), Tip Jar on a spare (Copy
+$1, total payout $2 and bank 240), Last Stand on a strike (zero; no Copy success
cue or sound; bank 560), and no right neighbour (no connector/cue/sound; bank 560).
The tooltip, connector, copied identity/op/amount and "Copy of X" score-log text
are checked. Quiet outcomes use event-history absence, not only screenshots.
All scores and payouts match an independent build/resolution.

New owner-review evidence, local/ignored and regenerable:
- artifacts/av-s1/negative/rendered/s1_paid_{unmuted,reduced}_{pin_chain,pin_polished,pin_mod_copper_coating,ball_rebuilt,ball_mod_title_weld,charm_carbon_copy}.png: twelve paid cues reviewed, including actual Chain neighbour links, Rebuilt's two count studs, Title Weld and paid Copper.
- Same directory: s1_native_{muted,skipped,unmuted,reduced,effects_off}.png: five outcomes; effects-off reviewed, identities/scoring remain.
- artifacts/av-s1/copy/rendered/s1_copy_{multiplier,payout,zero,missing}.png: four cases reviewed; the two paid captions distinguish ×Mult from dollars.
- Existing JAVS1 boss captures retain Copper/Frugal/Rust and Polished/Dull evidence; Shop/Binder evidence is in Sessions 7–8.

Asset audit: every required slot resolves to an existing authored resource.
Carbon Copy uses its icon/row connector in play (Charms do not require the
optional spatial in_play slot). Its six required slots resolve. Source PNG hash
reverified: 05bed1c0246d57bce1ea33e3beabc104ee4b95e96c8efe546fd470bf1def8b80.
No new artwork/audio sources or changed derivatives. Catalogue semantic audit
proves ONLY artwork/effects_audio changed false→true for the six AV-S1 IDs;
all other item fields, including integrated, remain identical. PACK-A 0 updates.

Verification: expanded JAVS1N and new JAVS1COPY passed headless/rendered before
flagging. Final after-flag unit/content and affected journey results follow below.
JAVS1COPY rendered PASS 32 s; final JAVS1N rendered PASS 58 s. Prior unchanged
JAVS1/Shop/Binder rendered evidence remains from Sessions 7–8; all are rerun
headless in the final regression batch. No phone/speaker trial is claimed;
Dummy audio verifies actual engine dispatch/suppression. These are existing
platform/device limitations, not an additional approval queue.

Exact resume after final checks: AV-S2 (E17-D19 / E18-C24), Medium–High effort:
Gold Ball, Iron Pin, Ballast, True Rail, Spread and Strongbox. Begin with their
ID/slot/provenance/capture plan; preserve Spread's chosen-neighbour link and
Ballast/True Rail's roll signals. No AV-S2 art started here. No Wave 17 work.


Final regression PASS after flags: unit 56 s, content 16 s; headless JAVS1
90 s, JAVS1N 41 s, JAVS1COPY 31 s, JAVS1S 13 s, JAVS1B 11 s (7/7 batch).
Final JAVS1N rendered 58 s; JAVS1COPY rendered 32 s. All required current captures
produced. PACK-A --check, diff check and twelve-flags-only catalogue audit PASS.
Logs: /tmp/rw15-final-batch.log, /tmp/rw15-final-native.log,
/tmp/rw15-copy-native.log. Web result appended below.


Final isolated Web PASS (66 s): index.pck 55,793,524 bytes (55.79 / 60 MB).
Log /tmp/rw15-web.log. AV-S1 implementation/verification is DONE. Coordinator:
integrate this Codex checkpoint, retain JAVS1N/JAVS1COPY CI art coverage and the
six artwork/effects_audio flag pairs. No missing hook requested. AV-S2 remains
NOT_STARTED and is the exact next task; no Wave 17 work.
