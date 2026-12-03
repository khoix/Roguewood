# AV-S2 — Salvage opening-pool art

DONE, Session 21 (2026-12-03). This section supersedes
the historical checkpoints below. AV-S1 remains DONE at 4ff9e46.

Delivered for ball.gold, pin.iron, ball_mod.ballast, ball_mod.true_rail,
pin_mod.spread and pin_mod.strongbox: painted identities, rarity treatments,
applicable spatial materials/attachments, selected-neighbour map/deck links,
six resolver/launch-driven activations, six reduced resources and six sounds.
All 38 required resources loaded in pinned Godot 4.5.2. Spread's optional
in_play slot is deliberately empty: AuthoredBatches.SLOTS.default requires
six slots, and the production inventory-driven connector supplies its spatial
presentation. No placeholder or new exception is introduced.

Session 21 adds Strongbox standing under Rust: two real gutter throws leave
pin 10 standing, but no Strongbox log payment, success cue or sound occurs.
Tin pins still pay their own $2 total; the test does not mistake that for a
Strongbox payout. Spread diagnostic fixtures change 5->9 to 5->2, mend spot 5,
then restore the original link and repair state. Native Pins taps and production
deck captures show the correct endpoint, dim/active state and no stale bridge;
exact inventory restoration is asserted. The original purchase still chooses
5->9 through real shop inputs. The diagnostic does not claim a repair purchase.

Initial checks passed unit/content and every new art assertion but the extra
gutter frame prevented the champion win. Corrected the logged journey-only
target after the diagnostic to current score +1 (as J03C26 does); no production
targets or balance assertions change. Corrected JAVS2 PASS headless 92s and
rendered 140s. QA registration adds all seven captures to the existing art-shard
journey; no new CI path is needed. The earlier malformed batch invocation ran
no tests and is not counted as validation.

Final catalogue semantic audit: exactly twelve artwork/effects_audio booleans
change to true for these six IDs; mechanics, prices, weights, unlocks, assets
and integrated flags unchanged. Source hashes rechecked in ASSET-LEDGER.md.
Final after-flag PASS: unit 94s, content 24s, JAVS2N settings 95s, JAVS2B
Binder 34s and JAVS2S Shop 21s. Texture policy (zero import changes), QA
syntax, all seven new capture files and diff checks PASS. Final isolated Web PASS in 132s: index.pck 56,112,380 bytes (56.11 MB), below the 60 MB budget.

Exact resume: AV-S2 and Codex Wave 16 claims are complete. Stop; coordinator
integrates the branch and closes the wave. No Wave 17 work started. Proposed
effort for the next assigned Salvage art batch: Medium–High.

Owner review: artifacts/av-s2/native/rendered/s2_rust_strongbox_denied.png and
s2_spread_{alternate,repaired,restored}_{map,deck}.png. Inspected all seven,
plus the retained six-item normal/reduced-flash contact sheets from JAVS2N.
Other captures are indexed in WAVE16-CODEX.md. Device feel and subjective audio
listening remain unclaimed; native Dummy audio validates dispatch/suppression.

Coordinator-only text follow-up remains: Gold's compact caption omits the
per-three/cap-three payout; True Rail should say Holds the line; Spread's offer
subtitle incorrectly says Charm. The art communicates these identities and
signals; UI wording belongs to the coordinator. No missing art hook remains.

Timer: initial automated work 06:24:35 UTC, interrupted before checkpoint;
owner resumed at 11:25:04 UTC with a new deadline of 11:35:04 UTC. Fetch found
coordinator already merged; no rebase, force-push, main push or PR.

## Historical checkpoints

IN_PROGRESS, Session 11 (2026-12-01 23:53:45 UTC; deadline December 2 00:03:45).
Coordinator 61739d5 already integrated by f6abff7. AV-S1 remains DONE at 4ff9e46.

## Delivered checkpoint

IDs: ball.gold, pin.iron, ball_mod.ballast, ball_mod.true_rail, pin_mod.spread,
pin_mod.strongbox. Before-work slots/provenance/journey plan: docs/art/briefs/AV-S2.md.
Five new original painted identities provide icon, card and rarity_treatment slots.
Gold Ball retains its existing D01 identity and resources unchanged. The catalogue
semantic audit confirms exactly fifteen asset fields changed; all completion flags,
mechanics, prices, weights and unlocks remain unchanged. This is not batch completion.

Original generated atlas assets/items/salvage/source.AV-S2.png is retained intact,
SHA256 20bcac15e8e49ad63ae908e6c9de76b9146d6648f51228f3dce2fc21579f75bb.
Its prompt/provenance are in source.AV-S2.txt and docs/art/ASSET-LEDGER.md. Fixed
AtlasTexture regions bind five silhouettes without pixel editing. Gold source hash:
a023d9a258003e91be3ea7bdffc7c3be25b97dc21b78327ccf1d7e2e6a113771.
Authoring script: tools/author_salvage_s2_identities.py. OpenAI service terms apply;
no external donor art or recordings, no exclusive copyright claim.

JAVS2C shows canonical cards plus 44/72px icons. JAVS2 extends native J03C24,
asserts resolved art in the actual Spread offer and Gold hand, and retains its
real purchase, 5 -> 9 selected-neighbour, scoring and physics assertions. Both
are registered in qa.py and CI's art shard. New captures claim identity evidence,
not spatial treatment/activation completion. No new audio is supplied here.

## Validation and owner review

Pinned Godot 4.5.2; existing Xauthority discovered, no access controls weakened.
Unit PASS (52s). Final content PASS (17s), JAVS2C headless PASS (14s), JAVS2
headless PASS (24s); rendered JAVS2C PASS (11s), JAVS2 PASS (18s). Baseline
J03C24 also passed headless/rendered earlier in this session. Initial content
failed PACK-A because Godot first generated the new default import; rerunning
web_textures.py applied its lossy rule and the final content run passed.
Isolated Web PASS (68s): index.pck 56,052,780 bytes / 60 MB; no budget increase.

Owner captures (ignored local artifacts, reproducible via the registered journeys):
- artifacts/av-s2/contact/rendered/identities_0.png — Gold, Iron, Ballast.
- artifacts/av-s2/contact/rendered/identities_1.png — True Rail, Spread, Strongbox.
- artifacts/av-s2/native/rendered/s2_spread_offer.png — native purchase sheet.
- artifacts/av-s2/native/rendered/s2_{moll,grimewell,rust}_inventory.png — native hands.

Final lossy contact captures and native Spread/Moll captures visually inspected:
complete silhouettes, distinct identities, readable at card and icon sizes. Gold
is visible in the real hand. No phone hardware/listening check is claimed.

## Coordinator requests and exact resume

Existing UI text needs coordinator follow-up, without changing item mechanics:
Gold's compact card says '+$1 / Per pin this roll', omitting one dollar per three
fallen pins and cap three; True Rail reads 'Hook x0.9 / Spin response' rather
than 'Holds the line'. Spread's real offer subtitle says 'Charm · Uncommon'
although its identity is a pin modification. Ballast correctly shows Mass x1.3.
These are observed projection/text issues, not changes to this checkpoint's art.

Resume AV-S2 spatial treatments: inspect Gold's inherited D01 in_play resource
(it must not be mistaken for a live material), add actual Gold/Iron materials and
Ballast/True Rail/Strongbox overlays as applicable, and draw Spread's selected
neighbour reach using RunInventory.mod_links on the rack and pin deck. Preserve
Ballast mass and True Rail roll signals. Then add six resolver-driven activation,
sound and reduced resources; extend JAVS2 with paid/quiet/reduced/settings evidence,
including Strongbox standing versus fallen, and native Shop/Binder previews.
Enable artwork/effects_audio only after required slots and evidence are complete.
Run texture/unit/content, affected headless/rendered journeys and isolated Web;
append provenance and update this handoff/index. No Wave 17 work.

Session 12 resumed at the scheduled time; see the newer checkpoint below.


## Session 12 — live Gold and Iron checkpoint

2026-12-02 04:44:03 UTC start; deadline 04:54:03 UTC. Coordinator 61739d5
remains integrated; fetch/merge found no advancement. Previous pushed identity
checkpoint: 2dac8c1d3113b6800ac708e453fdcac971c4d653.

Gold's inherited in_play scene was a preview model: dress_ball only consumes a
Material, so it never dressed the live ball. The two new in_play materials now
use the existing adapters on actual Gold balls and Iron pins. Gold has brass
panels, dark seams, a coin slot and three pips; Iron has charcoal steel, rivets
and a copper collar. Local-coordinate markings turn with the physical bodies.
The three original finger holes and six roll spots remain. No new meshes,
colliders, animation, or gameplay writes.

Catalogue semantic audit: exactly ball.gold/assets/in_play and pin.iron/assets/in_play
changed. All flags, mechanics, prices and unlocks are unchanged. Source PNGs,
card/icon assets and D01's historical preview scene are unchanged. Shader and
resource hashes/provenance are in ASSET-LEDGER; before-work scope in AV-S2 brief.

JAVS2 now checks real held and thrown Gold materials and real Iron material,
two physical hulls/1.5x mass, retained ball holes/roll markers and unchanged
inventory. Diagnostic captures move the real camera and temporarily hide only
the assist controls; restore camera, controls and unarmed state before native
throws. Native independent bank/payout/physics assertions remain inherited.
No portrait normal-play visibility or physical phone experience is inferred
from the unobstructed diagnostic views: the assist panel covers the held ball
in this fixture's normal portrait view.

New owner review, under artifacts/av-s2/native/rendered/:
- s2_{moll,grimewell,rust}_held_gold.png — ordinary gameplay view.
- s2_{moll,grimewell,rust}_gold_detail.png — production Gold body, diagnostic camera.
- s2_{moll,grimewell,rust}_iron_detail.png — production Iron body, diagnostic camera.

Exact resume (supersedes the earlier Gold/Iron request): implement Ballast,
True Rail, Spread and Strongbox modification treatments. Spread must read the
actual selected neighbour (run.mod_links), drawn on rack map and pin deck;
use the effective loadout to dim suppressed modifications under Rust. Preserve
Ballast's mass and True Rail's held-line roll signals. Then six activations,
sounds and reduced resources, Strongbox standing/not-standing, paid/quiet and
native settings/Shop/Binder evidence before completion flags. Existing Gold,
True Rail and Spread text requests above still belong to the coordinator.
No Wave 17 work. Recommended next effort: Medium–High.

Session 12 final Godot validation: unit PASS (51s), content PASS (11s), JAVS2
headless PASS (29s), JAVS2 rendered PASS (33s). Texture policy and git diff checks
pass. Catalogue audit confirms exactly the two in_play slots above. Inspected
final Gold details under Moll/Rust and Iron under Grimewell, plus ordinary held
view; dark holes and roll markers remain, steel/copper reads independently of
Dull/Rust. Shader has no time dependency. No activation/audio or modifier
completion is claimed; no phone hardware check. The original art-shard CI step
already runs JAVS2 in both modes; its required capture list now includes all nine
new captures. No workflow rewrite was needed.

Final isolated Web PASS (65s): index.pck 56,056,340 bytes / 60 MB, +3,560 bytes
from the painted-identity checkpoint; budget unchanged. Session checkpoint is
ready for coordinator integration; AV-S2 as a whole remains IN_PROGRESS.


## Session 13 — Spread chosen-neighbour checkpoint

2026-12-02 10:09:04 UTC start; deadline 10:19:04 UTC. Started clean at
81e11900ac92b50d410ec9caf997b9d985129164. Coordinator 61739d5 remains integrated;
fetch and merge found no advancement. Before-work scope is in AV-S2 brief.

Delivered read-only Spread presentation: the native Pins map outlines source
and chosen neighbour with a directed connector between tile borders. The real
pin deck has copper slot rings and a brace joining exactly run.mod_links after
validation with link_choices. The markers stay at the slots if pins move/fall,
matching Spread's slot-based reach. No collision bodies or placement writes.
The effective frame_loadout determines active state separately for each origin,
so repair exceptions follow the existing rules. Rust dims suppressed links;
Ability Effects off removes both map and deck accents. Static, no motion or
flashing; no activation or paid effect is claimed. Empty-link runs skip loadout
projection. No new raster/audio, catalogue edits or completion flags.

JAVS2 retains the real purchase of Spread on 5 with neighbour 9 and every
independent bank/payout/roll assertion. Added native Pins taps, per-link endpoint
and Rust-state checks, collision-free art check, real Effects off/on controls,
and unchanged-inventory assertions. Its existing CI art-shard step covers the
extension; qa.py adds nine required captures.

Owner review, artifacts/av-s2/native/rendered/:
- s2_{moll,grimewell,rust}_spread_map.png — actual Pins sheet, source 5 selected.
- s2_{moll,grimewell,rust}_spread_deck.png — actual production deck, overhead
  diagnostic camera with assist controls hidden and subsequently restored.
- s2_{moll,grimewell,rust}_spread_off.png — native Ability Effects off.
Reviewed map endpoints/arrow, copper and Rust-grey deck connection, and the
absence of the map connector with effects off. Ordinary distant-camera and
phone readability are not established by the diagnostic deck captures. This
fixture uses Reduced Motion; static treatment has no time dependency. No new
Shop inventory-map overlay is supplied; the link is on the in-match Pins map.

Exact resume: Ballast, True Rail and Strongbox modification treatments next.
Then all six resolver-driven activations/sounds/reduced resources, Strongbox
standing/not-standing, normal/reduced/settings/quiet and Shop/Binder evidence
before completion flags. Check Spread across another selected neighbour and
portrait/landscape while extending native evidence; repair state reads the
existing effective loadout but a repaired Spread native case is not yet tested.
Keep the prior Gold/True Rail/Spread text requests for the coordinator. Do not
redo completed AV-S1 or Gold/Iron surfaces; do not start Wave 17.

Session 13 final checks: unit PASS (55s), content PASS (14s), JAVS2 headless
PASS (34s) and rendered PASS (37s), JUI53 headless PASS (21s) and rendered PASS
(9s). Texture-policy and diff checks pass; catalogue remains byte-for-byte
unchanged. The standard Pins view also passes without Spread present. No phone
hardware/listening evidence claimed. AV-S2 remains IN_PROGRESS.

Final isolated Web PASS (62s): index.pck 56,061,108 bytes / 60 MB; +4,768 bytes
from Session 12, no budget increase. This scoped checkpoint is ready for
coordinator integration; no PR or main push.


## Session 14 — Ballast, True Rail and Strongbox treatments

Started 2026-12-02 10:34:53 UTC, twelve-minute limit through 10:46:53 UTC.
Clean base 8c5dab9df7b399e441bbd9363fbee1bdffb18329. Coordinator 61739d5
already integrated; fetch/merge found no advancement. Source/provenance and
before-work plan: AV-S2 brief and ASSET-LEDGER. No new raster/audio sources.

Three optional in_play scenes now bind through existing ModificationArt:
Ballast's collar with six bolted weights; True Rail's steel-edged copper guide
bands; Strongbox's strapped locked box. Cosmetic meshes only, no colliders,
host material replacement, physics/placement/score writes. The real held and
rolling ball uses the same attachment. Rust dims ball attachments and their
owned-card badges. Strongbox follows the effective pin-mod loadout, retaining
existing repair exceptions. Effects-off keeps identity geometry without accents.

True Rail draws a bounded (64 positions) line along the real roll's past path,
using actual drift_hold and frame_mods; no predicted path or physics override.
It clears outside rolling, on suppression or with effects off. No time-driven
pulses/flashes; the trace follows physical motion in Reduced Motion as well.
Native capture on Warped Boards shows the straight held line. Ballast's roll
capture asserts the actual 1.3 mass_scale and attached weight model on Grit.
Strongbox identity is shown on the actual 10 pin; a paid standing-frame trigger
is still pending. No activation/sound/reduced resource completion is claimed.

Catalogue audit: exactly three in_play fields change (ball_mod.ballast,
ball_mod.true_rail, pin_mod.strongbox); all flags, mechanics, prices and unlocks
remain unchanged. New resources and presentation hashes are in ASSET-LEDGER.
JAVS2 adds native arm/unarm, actual throws, attachment/collision checks, owned
badge Rust assertions, native effects-off/positive controls and unchanged
inventory checks. C24 independent score/payout checks remain. Existing art CI
runs the extended journey in both modes; thirteen captures added to qa.py.

Owner review under artifacts/av-s2/native/rendered/:
- s2_{moll,grimewell,rust}_{ballast,rail,strongbox}_detail.png — real production
  bodies, diagnostic camera with assist controls temporarily hidden/restored.
- s2_true_rail_roll.png — actual straight roll on Warped Boards and bounded trace.
- s2_ballast_roll.png — actual weighted roll on Grit.
- s2_{ballast,rail}_effects_off.png — real settings, retained identity/no accents.
These extend the prior Spread/Gold/Iron evidence. No phone hardware/listening
claim; the diagnostic attachment views do not establish distant readability.

Exact resume: all six AV-S2 resolver-driven activations, sounds and reduced
resources next; no more base identity generation needed. Add Strongbox's paid
standing/not-standing native case, paid/quiet/settings and Shop/Binder evidence
before completion flags. Extend normal/reduced/portrait/landscape coverage and
Spread's alternate neighbour/repair case while doing native evidence. Prior
Gold/True Rail/Spread text requests remain for the coordinator. No Wave 17.
Next scheduled ten-minute session: 2026-12-02 15:15:13 UTC (07:15:13 PST).

Session 14 final Godot checks PASS: unit 49s, content 15s, JAVS2 headless 28s
and rendered 37s. PACK-A and diff checks pass. Inspected final held attachments,
Rust-grey guides/badges, effects-off retained weights, and native rolling views.
Catalogue scope audit passes with only the three in_play changes above.

Final polish moved True Rail's copper rim outside its steel backing so it remains
visible. Rechecked content PASS (10s), JAVS2 headless PASS (18s), rendered PASS
(25s); visually inspected the final rim. Unit PASS above precedes only this
geometry-clearance adjustment. Earlier isolated Web PASS (64s), index.pck
56,070,248 bytes / 60 MB; a final identical-scope export is recorded below.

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
