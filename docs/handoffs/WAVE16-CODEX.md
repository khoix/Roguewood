# Wave 16 Codex — delivery index

Wave IN_PROGRESS. Branch codex/roguewood-build. Session 14:
2026-12-02 10:34:53–10:46:53 UTC (twelve-minute limit).
Coordinator 61739d5 already merged by f6abff7. No main push, PR, rebase or force-push.

| Item | State | Handoff |
|---|---|---|
| AV-S1: six unlock-spine items | DONE; all required art/effects flags enabled | [AV-S1.md](AV-S1.md), Session 10 |
| AV-S2: six opening-pool items | IN_PROGRESS; identities and spatial treatments delivered; effects/flags pending | [AV-S2.md](AV-S2.md) |

AV-S1 delivers Chain Pin, Polished Pin, Copper Coating, Rebuilt Ball, Title Weld
and Carbon Copy: painted card/icon identities, rarity treatments, applicable
spatial treatments, copy link/history count, resolver-driven activation/sounds
and reduced-motion resources. Only their artwork/effects_audio flags changed in
Session 10's catalogue diff. No mechanics, prices, unlocks or integrated flags
change. Source hashes are unchanged; see ASSET-LEDGER and the AV-S1 brief.

Owner review (local ignored captures, regenerable via registered art journeys):
- JAVS1N: artifacts/av-s1/negative/rendered/s1_paid_{unmuted,reduced}_{pin_chain,pin_polished,pin_mod_copper_coating,ball_rebuilt,ball_mod_title_weld,charm_carbon_copy}.png — twelve paid normal/reduced cues, all reviewed.
- Same folder: s1_native_{muted,skipped,unmuted,reduced,effects_off}.png — all-six native controls and outcomes; effects-off hides accents while scoring remains unchanged.
- JAVS1COPY: artifacts/av-s1/copy/rendered/s1_copy_{multiplier,payout,zero,missing}.png — copied ×Mult/dollars and quiet cases, all reviewed.
- JAVS1: artifacts/av-s1/native/rendered/s1_{moll,grimewell,rust}_{portrait,landscape}_{normal,reduced}.png; corresponding rack_detail and effects_off captures. Paid Polished/Dull and Title/Rust captures are s1_paid_polished_dull.png and s1_paid_title_rust.png.
- JAVS1S: artifacts/av-s1/shop/rendered/s1_shop_{pin_chain,pin_polished,pin_mod_copper_coating,ball_rebuilt,ball_mod_title_weld,charm_carbon_copy}_{portrait,landscape}.png — twelve native offer sheets. Four locked items remain correctly locked.
- JAVS1B: artifacts/av-s1/binder/rendered/s1_binder_{pin_chain,pin_polished,pin_mod_copper_coating,ball_rebuilt,ball_mod_title_weld,charm_carbon_copy}.png — native collection previews.
- JAVS1C: artifacts/av-s1/contact/rendered/identities_{0,1}.png — six original painted identities at card/icon sizes.

Session 10 final after-flag regression: unit 56 s, content 16 s; headless JAVS1
90 s, JAVS1N 41 s, JAVS1COPY 31 s, JAVS1S 13 s and JAVS1B 11 s. All seven
passed. Final JAVS1N rendered 58 s; JAVS1COPY rendered 32 s. The unchanged
boss/Shop/Binder rendered journeys passed in Sessions 7–8. PACK-A and diff checks
pass; catalogue audit proves exactly twelve art/effects flags changed. Engine
Dummy audio checks dispatch/suppression; phone hardware/listening not claimed.

AV-S1 completed and pushed at 4ff9e46. Its final isolated Web PASS was
55,793,524 bytes; see AV-S1.md for the completed evidence.

Session 11: AV-S2 adds Iron Pin, Ballast, True Rail, Spread and Strongbox painted
identities, retaining Gold Ball's D01 art. Fifteen identity asset fields change;
completion flags and mechanics remain unchanged. Unit/content and JAVS2C/JAVS2
headless/rendered pass. Isolated Web PASS: 56,052,780 bytes / 60 MB.

Owner review:
- artifacts/av-s2/contact/rendered/identities_{0,1}.png — all six cards and 44/72px icons.
- artifacts/av-s2/native/rendered/s2_spread_offer.png — real purchase sheet.
- artifacts/av-s2/native/rendered/s2_{moll,grimewell,rust}_inventory.png — native Gold hands.

Session 12 adds actual Gold/Iron spatial materials through existing adapters;
only two in_play slots change. JAVS2 adds real held/thrown material assertions,
Iron hull/mass checks and nine native/diagnostic captures. See AV-S2.md Session 12.

Exact resume: follow AV-S2.md Session 14: six activation/audio/reduced resources
and native paid/quiet/settings/Shop/Binder checks before completion flags. All
base identities and spatial treatments are now present; evidence gaps remain
explicit in the latest handoff. Coordinator requests for Gold/True Rail/Spread
UI text are recorded there. Wave 16 remains open; no Wave 17 work.
The scheduled 04:44 UTC session has run. No further automation created.
Owner review: artifacts/av-s2/native/rendered/s2_{moll,grimewell,rust}_{held_gold,gold_detail,iron_detail}.png.
Gold/Iron detail views are diagnostic camera captures with assist controls hidden.

Session 12 final checks: unit 51s, content 11s, JAVS2 headless 29s and rendered
33s, all PASS. Texture policy/diff/catalogue scope checks PASS. Reviewed native
and diagnostic surfaces; assistance-panel occlusion in the ordinary portrait
fixture is documented rather than hidden by the diagnostic evidence.
Final isolated Web PASS (65s): index.pck 56,056,340 bytes / 60 MB; budget unchanged.


Session 13: Spread's actual selected-neighbour connection is drawn on the Pins
map and production pin deck, dimmed using the effective loadout under Rust and
hidden with Ability Effects off. Catalogue/flags unchanged. See AV-S2.md Session
13 for exact limits and resume. Owner captures under artifacts/av-s2/native/rendered:
s2_{moll,grimewell,rust}_spread_{map,deck,off}.png; deck views are diagnostic.
Session 13 final Godot checks PASS: unit 55s, content 14s, JAVS2 headless 34s /
rendered 37s, JUI53 headless 21s / rendered 9s. Texture/diff checks PASS; no
catalogue changes. Remaining scoped work is recorded in AV-S2.md.
Session 13 isolated Web PASS (62s): index.pck 56,061,108 bytes / 60 MB; budget unchanged.


Session 14 adds Ballast, True Rail and Strongbox in_play attachments plus True
Rail's bounded actual-roll trace. Three optional in_play slots only; flags and
mechanics unchanged. JAVS2 captures: s2_{moll,grimewell,rust}_{ballast,rail,strongbox}_detail.png,
s2_true_rail_roll.png, s2_ballast_roll.png, s2_{ballast,rail}_effects_off.png under
artifacts/av-s2/native/rendered/. Details are diagnostic views of production bodies.
Next ten-minute session scheduled for 2026-12-02 15:15:13 UTC (07:15:13 PST).
Session 14 final Godot checks PASS: unit 49s, content 15s, JAVS2 headless 28s /
rendered 37s. Texture policy, diff and catalogue scope checks PASS. Base spatial
work is present; activation/audio completion and broader native evidence remain.
True Rail rim clearance polished and visually rechecked: content 10s, JAVS2
headless 18s/rendered 25s PASS. Earlier isolated Web 56,070,248 bytes / 60 MB.

Final post-polish isolated Web PASS (60s): index.pck 56,070,248 bytes / 60 MB; budget unchanged.


## Session 15 — four paid scoring activations (2026-12-02)

Delivered resolver-driven activation and reduced-motion slots for ball.gold,
pin.iron, pin_mod.spread and pin_mod.strongbox. Gold shows actual capped paid
coins; Iron distinguishes its first-hit bonus; Spread identifies the actual
recipient and paid amount (including Dull); Strongbox projects only an actual
standing payout. The pre-score loadout snapshot preserves selected-neighbour
ownership, and RivalRules.paid filters unpaid Frugal rewards. No mechanics,
prices, unlocks or completion flags changed. Eight catalogue asset fields only.
Existing painted icons are reused; no new raster or audio source.

Validation: web_textures.py and --check PASS (zero import edits); unit PASS
114s, content PASS 48s; final JAVS2 headless PASS 30s and rendered PASS 47s.
New unit coverage checks strike/standing, Frugal and Rust. Native journey checks
paid Gold, Iron first/base and Spread host/recipient, including reduced mode.
Inspected rendered Gold +$3, Iron +12 FIRST and Spread recipient 9 +10 against
the real score log. Captures under artifacts/av-s2/native/rendered/:
s2_paid_ball_gold.png, s2_paid_pin_iron_first.png, s2_paid_pin_iron_base.png,
s2_paid_pin_mod_spread_5.png, s2_paid_pin_mod_spread_9.png.
Initial test runs exposed a boolean first_hit assumption and numeric Variant
membership assertion; both corrected before the final passing native runs.

Web was not rerun within this timed session. Last verified Session 14 pack is
56,070,248 bytes / 60 MB; that is not a measurement of this checkpoint.
Strongbox standing payout has unit evidence, not a native paid screenshot yet.
No audio/listening or full completion claim. AV-S2 remains IN PROGRESS.

Exact resume: run isolated qa.py web first, then implement Ballast/True Rail
resolver-driven activations/reduced resources and all six sounds. Add native
Strongbox standing/not-standing, negative/quiet/settings and Shop/Binder
coverage, normal/reduced and portrait/landscape evidence, and Spread alternate
neighbour/repair case before setting any completion flags. No Wave 17.
Timer: 15:12:51–15:22:51 UTC; no new automation requested this session.


## Session 16 — Ballast and True Rail launch activations (2026-12-02)

Added ball_mod.ballast and ball_mod.true_rail activation/reduced_motion slots.
A read-only projection checks the committed launch ID and actual applied lane
rules before showing MASS ×1.3 or HOLDS LINE beside the HUD. Cues dispatch once
per launch, suppress under Rust, follow Ability Effects visibility and freeze
under reduced motion/flash. No score payout is invented for these physics mods.
Four catalogue asset fields only; all flags, mechanics/prices/unlocks unchanged.
No new rasters or sounds. Source hashes recorded in ASSET-LEDGER.

JAVS2 now checks one cue per actual modified launch, Rust suppression and reduced
mode, with s2_ballast_activation.png and s2_true_rail_activation.png under
artifacts/av-s2/native/rendered/. Existing CI art shard runs this journey.
Validation results are appended below after completion.

Exact resume: six AV-S2 sounds and native audio/settings/negative evidence next.
Strongbox needs native standing/not-standing paid evidence; add Shop/Binder,
normal/reduced and portrait/landscape coverage, and Spread alternate-neighbour/
repair evidence before completion flags. Base art and all six visual activation
resources now exist, but AV-S2 remains IN PROGRESS. No Wave 17.
Next ten-minute session scheduled for 2026-12-02 20:18:36 UTC / 12:18:36 PST.
This eight-minute session started 17:53:22 UTC and stops by 18:01:22 UTC.

Session 16 final native validation: unit PASS 107s, content PASS 37s, JAVS2
headless PASS 50s and rendered PASS 62s (4/4 batch). Texture policy, diff check
and semantic catalogue scope audit PASS. Inspected both new rendered launch
captures: copper guide/weight silhouette and caption remain beside the HUD,
clear of the rolling ball and lane. These captures are reduced-motion portrait;
normal-mode/landscape and audio evidence remain pending as noted above.
The pre-change Web check passed in 150s, index.pck 56,081,864 bytes; a final
isolated export for this session's new resources is running and recorded below.

Final isolated Web PASS (98s): index.pck 56,087,184 bytes / 60 MB. Budget unchanged.
All checks for this bounded checkpoint passed; no unfinished check is reported
as complete. Continue with six sounds and the native evidence gaps above.


## Session 17 — six sounds and native Strongbox payout (2026-12-02)

Bound six sound slots: Gold coin pair (1450 Hz), dense Iron ring (285 Hz),
Ballast weight double knock (105 Hz), True Rail slide/catch (840 Hz), Spread
linked clinks (640 Hz), Strongbox latch/clunk (220 Hz). Original deterministic
material synthesis; no external recordings. tools/author_salvage_s2_audio.py
regenerates all six and records recipes, hashes, peak/RMS in
assets/audio/salvage_s2_sources.json; sources also listed in ASSET-LEDGER.
Mono 22,050 Hz/16-bit, 0.28–0.38s, peaks -6.745 dBFS, tapered endpoints,
Godot compression mode 2. Six unique source hashes and bounded PCM verified.
Only six catalogue sound slots changed; all flags/mechanics/prices/unlocks kept.

JAVS2 now throws two real gutter balls in the opener before continuing the
normal winning journey. Strongbox on pin 10 remains standing, pays $2, reveals
its authored glyph and dispatches its sound. The independent resolution checks
bank/payout. Strike frames assert no Strongbox payout cue. Existing Frugal and
Rust assertions remain. Score reveals are wall-time paced for Dummy mixing.
All six items must have real unskipped audio dispatch in director history, with
at most four simultaneous voices. Replays of each observed event check skipped
and muted silence plus an unmuted positive control; these probes set the audio
service mute directly and do not claim native settings-navigation evidence.

Owner capture: artifacts/av-s2/native/rendered/s2_paid_pin_mod_strongbox.png.
Inspected the $2 STAND glyph, outlined standing rack and actual Strongbox +$2
log row. Existing launch/paid captures regenerated by this journey. Dummy audio
verifies engine dispatch/suppression, not subjective listening or phone mix.
Validation results follow below. AV-S2 remains IN PROGRESS.

Exact resume: complete native settings/negative evidence using actual controls,
normal and reduced motion/flash, portrait/landscape; Strongbox standing under
Frugal/Rust, Spread alternate selected neighbour/repair, and six-item Shop/Binder
evidence. All six sounds and visual activation/reduced resources now exist;
do not regenerate base identities. Preserve completion flags until that evidence
is complete. No Wave 17. The scheduled session has run; no new schedule requested.
Timer start 20:23:34 UTC; deadline 20:33:34 UTC.

Session 17 native checks PASS: unit 89s, content 25s, JAVS2 headless 106s and
rendered 120s (4/4 batch). Texture policy, diff check, sound-only catalogue
audit, PCM/source hashes and import compression checks PASS. No subjective
listening claim. Final isolated Web result recorded below.

Final isolated Web PASS (106s): index.pck 56,112,204 bytes / 60 MB; budget
unchanged. All bounded Session 17 checks passed. Stop at this coherent audio
checkpoint; resume the native settings/negative/Shop/Binder evidence above.


## Session 18 — native Shop/Binder layouts and Frugal standing case (2026-12-02)

Added JAVS2B and JAVS2S, registered in qa.py and CI's art shard. All six AV-S2
IDs are opened through actual controls in portrait and landscape. Binder uses
real filters, entry selection and Close, verifies the painted resource and
actual preview-panel bounds. Shop is reached by winning a real match; explicitly
logged offer-stock fixtures then display each item with its actual calculated
price. No purchases occur, no unlock is granted and the run/wallet stay unchanged.
Stock is restored. Strongbox's locked Binder art and disabled Buy are expected
on this fresh fixture profile, not evidence of unlocked availability.

Reviewed all 24 generated captures (montages plus full-size Ballast portrait and
Spread landscape): identities, titles, text and controls fit. Owner review:
artifacts/av-s2/{binder,shop}/rendered/s2_{binder,shop}_{id}_{portrait,landscape}.png
for ball_gold, pin_iron, ball_mod_ballast, ball_mod_true_rail, pin_mod_spread,
pin_mod_strongbox. Captures are generated artifacts, never committed.

Also extended JAVS2 with two real gutter throws against Miser Moll before the
winning frame. It requires Strongbox's pin 10 to stand, zero income and unchanged
wallet, the log to explain the withheld Strongbox payout, and no success cue or
audio in the native history. Capture: s2_moll_strongbox_denied.png under
artifacts/av-s2/native/rendered/. This keeps independent score/payout resolution.
Final validation and visual review of this added case are recorded below.

Coordinator text follow-up (existing production projection, outside this art
change): Gold's compact card still says “Per pin this roll” despite its full
Shop text correctly saying every 3, maximum $3. True Rail's compact card shows
“Spin response” instead of its drift-hold identity. Spread's compact summary
omits the chosen neighbour and its tradeoff says “only where its link points”
without explaining the host. The Shop category now correctly says Workshop;
the old Charm-category observation should not be carried forward as current.
No new rule hook requested; leave mechanics and owned UI/content text to Claude.

No source art/audio, catalogue slots/flags or production code changed. Existing
source provenance and hashes remain in ASSET-LEDGER. AV-S2 stays IN PROGRESS.
Exact resume: native actual Mute/Skip/effects-off controls during paid frames,
normal/reduced motion and reduced-flash coverage of all six activations plus
portrait/landscape live cues; Strongbox standing under Rust; Spread alternate
neighbour/repair. Do not redo Shop/Binder or regenerate assets. Then completeness
flags and final affected checks when remaining technical evidence is complete.
No Wave 17. Next ten-minute session scheduled for 2026-12-03 01:28:04 UTC
(2026-12-02 17:28:04 PST). Current timer 21:48:04–21:58:04 UTC.

Session 18 checks PASS: unit 106s, content 18s; JAVS2S headless 18s/rendered
31s; final strengthened JAVS2B headless 18s/rendered 22s; extended JAVS2 headless
108s/rendered 131s. PACK-A applied (0 edits), diff check PASS. Inspected Frugal
capture: pin 10 stands, the log says Strongbox +$2 kept by the house, total item
payout is zero. The small legacy Tin glyph visible at the header is a different
item; history assertions verify no Strongbox cue/audio. Existing Tin payout
presentation under Frugal is outside AV-S2 and warrants coordinator follow-up.
No source assets or catalogue fields changed; this checkpoint adds evidence.
Final isolated Web PASS in 104s: index.pck 56,112,396 bytes (56.11 MB), below the 60 MB budget. Inspected the final six-item reduced-mode contact sheet as well; the launch cues clear the HUD. AV-S2 remains incomplete pending the exact resume above.

Final isolated Web PASS (135s): index.pck 56,112,316 bytes / 60 MB; budget
unchanged. QA/CI syntax and scope audit PASS (no assets, catalogue or production
changes). All Session 18 checks complete; resume the settings/Rust/Spread
evidence above. No completion flags changed.


## Session 19 — native settings and live cue modes (2026-12-03)

Added JAVS2N to qa.py and CI art shard. Logged target-free practice/C24 fixture
plus Spread 5->9; real gutters leave Strongbox standing and real strikes pay
Gold/Iron/Spread. True Rail and Ballast are armed through actual card taps for
the corresponding real launches. Each frame checks an independent resolution.
Actual Sound & Effects and Options inputs select Mute, normal sound, Ability
Effects, Reduced Motion and Reduced Flash; actual score-panel Skip advances the
reveal. All six IDs must occur in every mode. Mute suppresses all six sounds;
Skip suppresses the skipped scoring events (launch sounds occurred before Skip).
Unmuted/reduced/flash/effects-off cases require real audio dispatch for all six.
Effects-off disables scoring and roll glyphs and Spread accents while sound
continues, matching the existing setting's semantics.

Required captures: 12 frame outcomes s2_settings_{mode}_{standing,strike}.png;
18 cue captures s2_settings_paid_{unmuted,reduced,flash}_{id}.png under
artifacts/av-s2/settings/rendered/. Normal is portrait; reduced is landscape;
reduced-flash is portrait. These prove the actual resolved icon and still flag,
not phone-device feel or subjective listening. No new raster/audio or catalogue
slots/flags. Source provenance unchanged except the presentation hash below.

Visual inspection found the fixed y=62 roll glyph overlapped landscape's taller
HUD. Its y now comes from the actual HUD lower edge plus six pixels; the journey
asserts at least four pixels of clearance. No HUD layout or mechanics change.
An initial harness assertion assumed ability_effects was stored at its default;
corrected to get(..., true). Initial failing runs are not counted as passing.
Final verification results and post-fix capture inspection are recorded below.

Exact resume: Strongbox standing under Rust, Spread alternate-neighbour/repair
native evidence, then audit applicable six slots and set completion flags only
when those remaining checks pass. Do not redo Shop/Binder or regenerate art or
sounds. AV-S2 remains IN PROGRESS. No Wave 17. This scheduled session ran;
no new automation requested. Timer 01:27:24–01:37:24 UTC.

Final post-fix checks PASS: unit 83s, content 25s, JAVS2N headless 77s and
rendered 124s. All 30 required captures generated. QA/CI syntax, texture policy
(0 imports changed) and diff check PASS. The initial default-dictionary failures
were corrected before these runs. Inspected the fresh landscape True Rail cue:
its complete guide and caption now clear the HUD. Independent scoring/payout,
all-six native Mute and unmuted audio controls, actual Skip silence and all-six
normal/reduced/flash cue requirements passed. No catalogue changes.
Final isolated Web PASS in 104s: index.pck 56,112,396 bytes (56.11 MB), below the 60 MB budget. Inspected the final six-item reduced-mode contact sheet as well; the launch cues clear the HUD. AV-S2 remains incomplete pending the exact resume above.


### Session 20 — two-minute static slot audit (2026-12-03)
Timer 02:37:43–02:39:43 UTC. Fetched origin; coordinator already merged.
Audited ball.gold, pin.iron, ball_mod.ballast, ball_mod.true_rail,
pin_mod.spread and pin_mod.strongbox. All 41 populated catalogue asset paths
and their recursively referenced .tres/.tscn external source paths exist
(46 unique source files). This is a filesystem audit, not a new native render.
Spread's in_play slot is empty; its live map/deck reach is currently built by
salvage_s2_presentation.gd from RunInventory.mod_links. Resolve whether this
needs a catalogue-backed resource or an explicit applicable-slot exception
before completion; do not fill it with an unrelated placeholder.
No asset, runtime, catalogue or completeness-flag changes. Existing source
provenance remains unchanged. Texture-policy --check PASS. No new captures;
unit/native/Web were not rerun for this documentation-only checkpoint.
Exact resume: Strongbox standing under Rust, then Spread alternate-neighbour
and repair native evidence; resolve the Spread in_play applicability above,
then completion audit/flags and final tests. AV-S2 remains IN PROGRESS.
Another ten-minute session is scheduled for 2026-12-03 06:27:59 UTC.
Content validation PASS in 13s; final diff check PASS.
