# AV-S4 — Salvage repair pieces, upgrades and Kit

Current checkpoint: Session 6 below; Salvage **22/32**. Elbow Grease DONE.
Repair Bench/Scrap Stall effects and the Kit audit remain.

IN_PROGRESS. Session 1, 2026-12-04 11:17:47–11:27:47 UTC timebox.
Finished Salvage art: **17/32**. AV-S3 is complete; this identity checkpoint
keeps all AV-S4 artwork/effects_audio flags false. AV-S5/Royal not started.

## Scope and provenance

Fetched origin on codex/roguewood-build; coordinator f2c1a84 was already merged
at 03f320f, so no redundant merge. Read prompt, AGENTS, Wave 17 claims/roadmap,
ownership, execution limits, E18-C26/C27 and E17-D21/D22/D17. Existing PERF-7,
UI-62 and BAL-S5 rules preserved. Base checkpoint b9318dc.

Four identity sets, at the per-session ceiling:
- pin.patched: worn wooden pin with riveted tin belly repair.
- pin_mod.patch: teal cloth patch, copper cross-stitches and folded corner.
- consumable.quick_fix: steel wrench wrapped in ochre repair tape.
- kit.salvage: mismatched repaired pins and a dented heavy ball in a scrap kit.

Each supplies card/icon/rarity_treatment. No activation, sound, reduced or in-play
completion claim. Original OpenAI generation, no donor images. Repair atlas
received a transparency edit; original final source retained intact, top-row
512-square AtlasTexture regions. Kit uses its own square source. No local pixel
editing, no exclusive copyright claim. Prompts beside PNGs; hashes and provenance
in docs/art/ASSET-LEDGER.md. Before-work scope in docs/art/briefs/AV-S4.md.

## Evidence

JAVS4C: production cards with 44/72px icons, two contact captures.
JAVS4B: real Clubhouse Binder filters, item/Close inputs, resolved card identity
and preview bounds in portrait/landscape, including the Kit.
JAVS4S: real match into Shop, explicitly logged repair-item stock, real offer/Back
inputs, both layouts, unchanged wallet/inventory. The Kit is not sold in Shop.
All registered in qa.py and CI art shard. Captures are ignored artifacts:
- artifacts/av-s4/contact/rendered/identities_{0,1}.png
- artifacts/av-s4/binder/rendered/s4_binder_*_{portrait,landscape}.png
- artifacts/av-s4/shop/rendered/s4_shop_*_{portrait,landscape}.png

Initial three-item checks PASS: unit49s, content12s, JAVS4C11s/B16s/S14s;
rendered C7s/B11s/S10s. Inspected contact and all twelve native repair captures:
transparent windows, distinct silhouettes, complete objects, readable descriptions,
preview bounds fit both layouts. Final four-set checks follow below.

## Exact resume

Continue AV-S4 with Patched Pin, Patch and Quick Fix activation/sound/reduced and
in-play art. Reuse these identities. Read E18-C26/J03C26: Patched Pin protects its
own modification; Patch protects adjacent modifications; Quick Fix lifts Rust for
the match. Show mended pins and Rust passing them by, with native paid/quiet,
normal/reduced/flash and sound/settings evidence before flags. Bounded three
abilities. Then remaining four identities/effects: Strip and Refit, Elbow Grease,
Repair Bench, Scrap Stall. Kit card identity is supplied; audit remaining Kit slots
against its selection behavior without inventing gameplay activation. Repair Bench
must show its mended spot on rack map and Pins view. AV-S5 follows completed AV-S4.
Royal remains blocked until all 32 Salvage items finished and AV-S3/S4/S5 pushed.
Recommended effort Medium–High.

Requested next ten-minute session scheduled once for 2026-12-04 13:42:57 UTC
(05:42:57 Pacific), 2h25m after the scheduling request.

Final four-set checks PASS: unit48s, content12s, JAVS4C headless11s/rendered10s,
JAVS4B headless15s/rendered12s. Repair Shop unchanged since its passing run.
Texture policy: two new source imports set to lossy WebP0.9; no budget changes.
Semantic catalogue audit PASS: exactly twelve identity asset slots, all other
fields/flags/mechanics unchanged. Python syntax, source hash and diff checks PASS.
Inspected Kit card/icons and portrait Binder: complete compact group, clear
material contrast, no background plate; description and Close fit the viewport.
No physical phone or activation/audio behavior claimed. Final Web result below.

Resume implementation pointers from read-only inspection: ability_events.gd does
not yet project pin.patched, so add causal presentation projection for its real
fallen event (no re-scoring). Quick Fix already emits lab.tactic_played, consumed
by tactical_art.gd with audio_events and the persisted match_mended label. Reuse
that event, do not infer an activation from restored state. Any new aiming marker
must use card_hand.status_row per UI-62. J03C26 already drives native Quick Fix
confirmation and independently checks the protected/unprotected Brass Caps under
Rust and after the lift; extend it for art rather than replace its bank oracle.

Final isolated Web PASS (79s), including DATA-1 browser checks. index.pck is
54,988,640 bytes (54.99 MB), below the unchanged 60 MB budget. Source PNGs are
unchanged; text-file EOF whitespace corrected before the final clean diff check.
Four identity sets ready for coordinator integration; AV-S4 remains IN_PROGRESS,
Salvage 17/32. Stop at this coherent checkpoint; resume effects as recorded above.


## Session 2 — repair resources and native causal evidence

2026-12-04 13:43:48 UTC, ten-minute timebox. Fetched and merged coordinator
a7eb0c1 (UI-67/68/69). Read current brief, AGENTS, claims, roadmap and changed
handoffs. No rules, economy, persistence or coordinator UI behavior edits.

Patched Pin, Patch and Quick Fix now have activation/sound/reduced resources.
Patched Pin has an object-space wood/tin/rivet shader on the unchanged physics
body; Patch has a stitched cloth visual attachment. Original code-authored art
and deterministic foley (wood 530Hz, metal stitch taps1150Hz, wrench780Hz), mono
22050Hz, peak -6.745dBFS. Recipes/hashes: assets/audio/salvage_s4_sources.json,
tools/author_salvage_s4_audio.py and ASSET-LEDGER. Existing PNGs unchanged.

Causal scoring projection uses the effective Rust loadout's exact effect-index
ownership, positive fallen add_value only; no inferred payment from ownership.
Quick Fix reuses the existing confirmed tactic signal/audio. Its persistent icon
uses card_hand.status_row, shown from match_mended without replaying sound.
The Pins view reads the effective loadout: gold ticks for protected modifications,
gray slashes for suppressed ones, and a short Patch thread to protected neighbours.
No runtime shader-feature toggling added. Patch effects respect Sound & Effects.

JAVS4 extends C26's real throws and native Quick Fix confirm, retaining its
independent bank oracle and protected/unprotected Brass Cap checks. Checks paid
pin/Patch amounts and positions, sound dispatch, reduced cues, attached geometry,
Quick Fix status parent, Rust map states1/6/10 protected versus4 suppressed and
Patch link6→10. Captures are artifacts/av-s4/repair/{headless,rendered}/s4_*.png:
in_play, paid_pin_patched, paid_pin_mod_patch, quick_fix, rust_map_portrait and
rust_map_landscape. Registered QA and CI art shard.

Initial unit53s/content17s/JAVS4 headless61s/rendered67s PASS. With protection map,
unit52s/content16s/headless57s/rendered66s PASS. Visual review caught a pin-number
mark collision and a landscape capture before the sheet reopened after resize;
marks moved to bottom-right, input waits for layout and asserts sheet visibility.
Final revised-journey and Web results follow below. No hardware audio listening
or phone claim; Dummy driver checks dispatch only.

Exact resume (supersedes Session1): finish these three repair items' native
normal/reduced-flash, mute/skip/effects-off and quiet/no-Rust/restored-state evidence;
inspect in-play close views of Patched Pin and stitched Patch (wide lane capture
is not a close material review). Check Quick Fix status clears with the match and
is suppressed by effects-off. Audit all slots, then enable three pairs of flags.
Keep the existing four identities. After these three, remaining AV-S4 identities
and effects: Strip and Refit, Elbow Grease, Repair Bench, Scrap Stall; Kit slot
audit remains. AV-S5 follows; Royal stays blocked. Recommended Medium–High.
Salvage remains **17/32 finished**. This scheduled session ran; no new schedule.

Final revised JAVS4 PASS: headless49s, rendered56s. Inspected final landscape
Pins sheet: all pin numbers clear, protected1/6/10 ticks and suppressed4 slash,
Patch6→10 thread, complete centred description. Quick Fix icon visible at the
hand's top-left status row. Native screenshot evidence now matches assertions.
Semantic catalogue audit PASS: eleven new resource slots only, no flag/rule changes.
Audio hashes, texture policy, Python syntax and staged diff checks PASS.

Coordinator merge commit: 6a4a791. No rebase, force-push, main push or PR.
The pending settings/close-view work is a technical gap, not an owner approval gate.

Final isolated Web PASS (75s), including browser player-data flow. index.pck is
55,023,424 bytes (55.02 MB), below the unchanged 60 MB budget. Stop here;
resume Session2's remaining technical evidence. Salvage finished count:17/32.


## Session 3 — first three repair items DONE

2026-12-04 18:44:49 UTC, fifteen-minute timebox. Fetched origin and merged
coordinator 888c4e4 with merge commit f5135c6 (UI-70 through UI-74). Read current
prompt, AGENTS, claims, roadmap and relevant handoffs. No production art, rules,
economy, save or coordinator UI changes this session. Existing identities,
materials and foley reused; original PNG and all three audio hashes verified.

Completed IDs: **pin.patched, pin_mod.patch, consumable.quick_fix**. Their six
required slots resolve; pin and modification also retain their in_play resources.
Exactly six catalogue booleans changed: artwork/effects_audio true for those IDs.
No other catalogue fields changed. Salvage finished count: **20/32**.

JAVS4N/M/K/R/F/E share a native C26-derived settings journey: normal, muted,
skipped, reduced motion, reduced flash and effects off. Actual settings inputs,
throws and Quick Fix confirmation retain C26's independent bank oracle. A gutter
frame pays neither repair item and dispatches neither sound; no-Rust state has no
protection markers. Paid repair glyphs follow effects/motion settings, mute
suppresses audio, and skipped scoring events dispatch no sound. Quick Fix status
is absent before use, visible after confirmed use, suppressed by effects-off and
hidden at match completion. Native Clubhouse/Continue restores its status without
replaying the activation or sound. Normal mode additionally captures diagnostic
close cameras on the production pin bodies, asserting unchanged mass/colliders.
These camera views are material evidence, not new gameplay cameras.

All six modes passed headless and rendered. Final headless N53s/M54s/K25s,
R62s/F59s/E62s; rendered N92s/M85s/K27s/R54s/F51s/E49s. The initial N/M/K headless
runs preceded the argument-parser fix and are superseded by the final runs;
all final logs explicitly name their requested mode. Registered in qa.py and CI.
Unit43s/content12s PASS. Texture policy changed no imports; Python syntax,
semantic catalogue audit, audio/source hashes and diff checks PASS.

Inspected normal close views: timber grain, tin belly plate and copper rivets;
separate teal cloth Patch with copper cross-stitches. Inspected restored Quick Fix
status, effects-off absence and the landscape reduced-motion paid Patch capture:
status is in the hand row, paid amount remains readable, no input obstruction.
No physical phone or hardware audio listening claim; Dummy audio checks dispatch.
Captures remain ignored and reproducible:
- artifacts/av-s4/settings/<mode>/rendered/s4_settings_*.png
- normal/s4_settings_detail_{1,6}.png — close production materials.
- normal/s4_settings_restored.png — native Continue, no replay.
- reduced/s4_settings_paid_pin_mod_patch.png — landscape static paid cue.
- effects_off/s4_settings_quick_fix.png — cosmetic status suppressed.

Exact resume (supersedes Sessions1/2): **continue AV-S4 with Strip and Refit,
Elbow Grease, Repair Bench and Scrap Stall identities** (four-set ceiling); read
E18-C26/C27 and write the before-work brief. Reuse finished first-three resources.
Then supply their effects in batches of at most three abilities, preserving native
paid/quiet, settings and sound evidence. Repair Bench must show its selected mend
on the rack map and Pins description. Audit remaining Salvage Kit slots against
selection behavior; its card/icon/rarity are already supplied, flags still false.
Finish AV-S4 and push, then AV-S5. Royal remains blocked until all 32 Salvage items
are finished and AV-S3/S4/S5 pushed. Recommended effort Medium–High.
No new automation requested or created. Final isolated Web result follows below.

Final isolated Web PASS (72s), including browser player-data checks. index.pck is
55,024,464 bytes (55.02 MB), below the unchanged 60 MB budget. Checkpoint includes
no production resource changes beyond the six completion flags. Stop at this
coherent checkpoint; exact resume above. Salvage finished count: **20/32**.


## Session 4 — remaining four repair identities supplied

2026-12-04 19:00:35 UTC, ten-minute session. Base f0be558. Fetched origin;
coordinator 888c4e4 was already merged, so no redundant merge commit. Current
brief, AGENTS, claims and handoffs unchanged. Read E18-C27 and E17-D22's asset
requirements. Preserved PERF-7/UI-62/BAL-S5 and coordinator UI ownership.

Four identity sets (the session ceiling), each card/icon/rarity_treatment:
- consumable.strip_and_refit: red-handled pliers moving a brass pin cap.
- consumable.elbow_grease: open teal grease tin, lid and ochre rag.
- shop_upgrade.repair_bench: timber bench, teal vice, clamped pin and wrench.
- shop_upgrade.scrap_stall: ochre-awning counter with trays of loose modifications.

Original OpenAI transparent pixel-painted atlas, no donors or local pixel edits.
Immutable source.AV-S4b.png is 1254-square; four 627-square AtlasTexture regions.
Prompt beside source; SHA256 and provenance in ASSET-LEDGER. Source preserved;
WebP0.9 import follows unchanged policy. Twelve catalogue asset slots changed,
no flags or gameplay fields changed. **Salvage remains 20/32 finished**: these
four items need their activation/audio/reduced and causal presentation work.

Extended existing CI-registered JAVS4C/B/S. Contact now covers eight supplied
identities in three captures, with 44/72px icons. Binder uses real filters,
entry/Close controls, portrait/landscape bounds and resolved texture checks.
Shop earns its entry through a real match, logs the seven-item stock fixture,
uses the License slot for upgrades and actual offer/Back inputs; asserts title,
price, bounds, resolved texture and unchanged wallet/inventory. Kit stays Binder
only. No purchase/effect coverage claimed by these identity journeys.

PASS: unit49s; contact headless12s/rendered7s; Binder headless16s/rendered25s;
final content14s and Shop headless19s/rendered15s. Initial content found the new
engine import's default compression; web_textures.py set WebP0.9 after import.
Initial Shop parse needed an explicit int for its dynamic License slot. Both
failures are fixed and superseded by the passing final runs. Python syntax,
semantic catalogue audit (exactly twelve slots), source hash and diff checks PASS.

Inspected all four cards/icons, portrait Repair Bench and Elbow Grease Shop,
landscape Scrap Stall Shop and Strip and Refit Binder: distinct materials and
silhouettes, transparent windows, complete bench/stall, readable descriptions and
controls within the viewport. No phone or effects/audio evidence claimed.
Captures (ignored, reproducible):
- artifacts/av-s4/contact/rendered/identities_{1,2}.png
- artifacts/av-s4/binder/rendered/s4_binder_<item>_{portrait,landscape}.png
- artifacts/av-s4/shop/rendered/s4_shop_<item>_{portrait,landscape}.png

Exact resume (supersedes Session3): **finish AV-S4 effects for Strip and Refit,
Elbow Grease and Repair Bench first**, at most three abilities per batch, then
Scrap Stall and the Kit slot/selection audit. Reuse all painted identities.
Extend C27's native actions and independent scoring oracle: modification moves
8→1, Grease arms/throws with mass×1.5, Bench purchase picks rack spot3 and works
through Rust; Scrap Stall sells the modification while its host remains. Include
normal/reduced/flash, mute/skip/effects-off, quiet/cancel and restored-state checks.
Bench must mark its chosen mend on the shop rack map and Pins view description.
Enable each item's flags only after its resources and native evidence pass.

Implementation pointers from read-only review: Strip and Refit already emits
lab.tactic_played after a successful move, consumed by tactical_art.gd; reuse that
causal event. Elbow Grease is armed and consumed with a throw (C27 _grease), so do
not assume it emits the pre-throw tactic signal. upgrade_art.gd currently watches
six House upgrades, not these two. For new transaction cues, reuse a real ledger
cursor like salvage_s3_shop.gd, without replay on initial/restored ownership.
Keep all aiming markers in card_hand.status_row; do not change shader features
at runtime. Read E17-D17's Kit selection requirements before choosing its slots.

Finish/push AV-S4, then AV-S5; Royal stays blocked until all32 finished and all
three batches pushed. Recommended effort Medium–High. Requested next ten-minute
session scheduled for 2026-12-04 23:45:44 UTC (15:45:44 Pacific), once only.
Final isolated Web result follows below.

Final isolated Web PASS (86s), including browser player-data checks. index.pck is
55,597,656 bytes (55.60 MB), below the unchanged 60 MB budget. Also inspected the
portrait Strip and Refit/Scrap Stall Shop and Repair Bench Binder: descriptions,
price and Back/Buy/Close controls fit. Stop at the identity checkpoint; effects
resume above. Salvage finished count remains **20/32**.


## Session 5 — Strip and Refit transfer presentation

2026-12-04 23:46:18 UTC, ten-minute scheduled session. Base d9ec87a; fetched
origin, coordinator 888c4e4 still already merged. Read prompt, AGENTS, Wave17
claims/roadmap and latest checkpoint. One ability, no new identity/source PNG.
No rules, inventory, save or coordinator UI behavior changes.

consumable.strip_and_refit now has activation/sound/reduced resources. The real
successful move_mod tactic event supplies its source/destination pin numbers;
an ephemeral pliers icon, copper transfer dot/arrow and endpoint text appear in
card_hand.status_row. Reduced-motion/reduced-flash keep the cue static; effects
off hides it. Original 960Hz layered metal clicks, 0.42s, mono22050Hz, peak-6.745dBFS;
recipe/hashes in author_salvage_s4b_audio.py, salvage_s4b_sources.json and ledger.
Existing atlas unchanged. No shader features toggled or gameplay inferred from
ownership. No sound or cue on cancellation or restored transfer history.

JAVS4TN/TM/TK/TR/TF/TE extend C27's real successful transfer8→1 and independent
bank oracle through all three Divisions. Actual options/sound controls cover
normal/muted/skipped/reduced/flash/effects-off; cancellation at the second pick
keeps the full run/card unchanged. Check exactly one success cue, actual endpoint
values, correct parent, static mode, effects flag and audio dispatch. Inherited
native scoring Skip does not replay the pre-throw transfer cue. Normal mode leaves
to Clubhouse and Continues: the modification stays moved, cue/audio histories are
empty. Continue after the won match resumes the next match's aim state.
Registered in qa.py and CI art shard. Captures are ignored/reproducible:
artifacts/av-s4/refit/<mode>/rendered/refit_{cancel,transfer}.png, plus normal's
refit_restored.png. No hardware audio listening or physical phone claim.

Initial evidence caught a test's incorrect frame_done-only Continue expectation
and a visual overlap with the rival-rule panel at the legacy tactical position.
Corrected the state wait and gave this cue its own status-row control (UI-62);
all final runs use that placement. Inspected final normal portrait: full icon,
transfer arrow and8>1 visible above the cards, clear of rival text and buttons.
Final validation and completion status follow below.


Strip and Refit **DONE**: six asset slots resolve; artwork/effects_audio true.
Salvage finished count **21/32**. Semantic audit: exactly activation/sound/reduced
slots and this pair of flags changed; all other catalogue fields unchanged.
Source atlas unchanged, foley hash verified, texture policy and Python syntax PASS.
Final unit59s/content11s PASS. All twelve final native runs PASS (headless/rendered):
N29/37s, M24/37s, R22/36s, F21/34s, K22/35s, E20/25s. Final logs/results are in
artifacts/av-s4/refit/final-results.json; supersede all initial/aborted iterations.
Inspected normal portrait, reduced landscape and effects-off portrait: the
status-row transfer cue is readable, its static version fits, and it disappears
with effects disabled. No device/audio-listening claim; Dummy driver dispatch.

Exact resume (supersedes Session4): **Elbow Grease and Repair Bench effects next,
then Scrap Stall** (at most three abilities in a batch). Their identities are
already supplied. Reuse C27's native arming/throw, purchase/mend spot3, Rust and
modification-only sale oracles. Bench still needs its selected mend shown on the
shop rack map and in the Pins description; Grease needs a truthful heavy roll
cue from its committed throw, not the pre-throw tactic signal. Complete native
normal/reduced/flash/mute/effects-off, quiet/cancel/restored evidence before flags.
Then audit Salvage Kit's remaining slots/selection; finish/push AV-S4, then AV-S5.
Royal remains blocked until all32 and all three batches are finished/pushed.
Recommended Medium–High. This scheduled session ran; no new schedule requested.
Final flagged content and isolated Web results follow below.

Final flagged content PASS (8s). Concurrent headless flash run logged one Jolt
job-capacity warning and completed with the independent bank checks passing;
rendered runs logged the existing llvmpipe V-Sync capability warning. No final
journey failure or script error. These are software-rendered checks.

Final isolated Web PASS (68s), including browser player-data checks. index.pck is
55,605,692 bytes (55.61 MB), under the unchanged 60 MB budget. Strip and Refit
DONE; checkpoint at **21/32**. Resume the remaining three AV-S4 abilities above.


## Session 6 — Elbow Grease committed-throw art

2026-12-05 00:47:05 UTC, ten-minute session. Fetched origin and merged coordinator
b133a56 (UI-75) with merge commit85ec2f9. Read carousel handoff and current brief,
AGENTS, Wave17 claims/roadmap and AV-S4 checkpoint. Preserve new League carousel
and run-button behavior. One ability this session; no new painted identity.

consumable.elbow_grease activation/sound/reduced resources use the existing tin
and rag. A quiet armed icon sits in card_hand.status_row; disarming removes it.
The committed checkpoint event reads the actual consumed tactical from the saved
launch input and plays one original low thud, with a MASSx1.5 cue below the rival
reaction panel. A two-tone dark trail follows the observed ball path, at most64
points. Reduced-motion/reduced-flash use a static cue and no animated trail;
effects-off hides both; mute suppresses sound. Ordinary throws do not trigger it.
No inventory, rules, physics-body or save changes. Restoring state does not emit
a new committed event, so the presentation does not infer activation from ownership.
Audio recipe/hash/levels in the ledger and salvage_s4b_sources.json; prior Strip
and Refit WAV and all source PNGs unchanged.

JAVS4GN/GM/GK/GR/GF/GE extend C27's native heavy throw and three-Division independent
bank oracle. Actual sound/options controls, native arming/disarming and Throw.
Check quiet ordinary throws and disarming with unchanged run/card; status parent;
one committed cue/audio event; static/effects settings; bounded/no reduced trail;
spent card and trail clearing. Native scoring Skip does not replay the throw cue.
Normal mode leaves to Clubhouse/Continues after the won match: no replayed sound
or trail. Registered in qa.py and CI art shard. Captures (ignored/reproducible):
artifacts/av-s4/grease/<mode>/rendered/grease_{armed,quiet,roll}.png, plus normal's
grease_restored.png. No physical phone or hardware audio-listening claim.

Initial visual capture caught the roll cue inside the hand, which hides during
rolls. Moved that cue to a separate cosmetic layer below the actual rival reaction
bounds; the armed icon stays in the hand. Added is_visible_in_tree assertions.
Final validation/completion status follows below.

Read-only next-step finding: throw_lab._pin_entry already includes
"The Repair Bench mends this spot: its modification works through Rust."
for run.mended_spot. Preserve/reuse that existing Pins description and test it.
The shop choice map comes from ShopPanel.choice_map/show_choices; _rack_art()
currently supplies item/mod only. Add cosmetic mend marks through the art layer,
without taking ownership of coordinator map/selection behavior.


Session6 validation recovered at the next scheduled start (2026-12-05 04:51 UTC):
the prior turn ended before its push, but all final validation files remain.
Unit58s/content11s PASS; all twelve native modes PASS (headless/rendered):
N23/36s, M24/38s, R24/37s, F24/36s, K23/36s, E19/23s. The subsequent flagged
content log ends ROGUEWOOD_CONTENT_OK; isolated Web log ends ROGUEWOOD_JW01_OK,
including player-data flow, no script errors. Retained pack55,629,812 bytes
(55.63MB), under60MB. Do not invent an elapsed Web duration from the lost tool result.
All six slots resolve, only three slots and two flags changed; source/foley hashes
verified. Elbow Grease DONE, both art flags true; Salvage **22/32**.
Exact resume: Repair Bench effects/map marks first, then Scrap Stall, then Kit
slot/selection audit; AV-S5 after AV-S4. Existing identities and native C27 oracle
are ready. Royal blocked. Recommended Medium–High.
Requested four-hour follow-up was scheduled once for2026-12-05 04:47:18 UTC;
that scheduled session has now started. No further schedule requested.


## Session 7 — Repair Bench, Scrap Stall and the Kit (Claude, W17-1; AV-S4 DONE)

2026-12-07. Reassigned to Claude (owner, 2026-12-06). Started on the owner's go: "Go ahead, start W17-1".
- **Causal events:** the throw lab emits `spot_mended(spot)` when a Repair Bench's spot is picked, and `mod_sold(ref, mod_id, amount)` when the Scrap Stall sells a modification on its own. A restore emits neither, so nothing replays. Buying either upgrade is quiet.
- **Shop cue** (src/presentation/salvage_s4_shop.gd, wired in ability_director): a row under the shop's title with the glyph and a line. Repair Bench: "the N-pin's modification works through Rust". Scrap Stall: "sold the Keystone on its own for $4". The sound plays through the director's `cue`; the glyph is still under reduced motion or flash; effects off hides the row; mute silences it.
- **Rack map:** `_rack_art()` marks `mended`. The shop's placement and choice maps put the bench's icon in the corner of the mended pin's tile (`MendMark`). The Pins view already describes the mend (throw_lab `_pin_entry`).
- **Resources:** activation styles (`salvage_shop`), reduced-motion AtlasTextures, and sounds from tools/author_salvage_s4c_audio.py (assets/audio/salvage_s4c_sources.json; SHA256s in the ledger).
- **Salvage Kit audit:** a Kit is chosen on the League Board and has no ability, so like the House, Neon and Tournament Kits it has no activation or sound. Its reduced-motion slot is now set (the whole card); artwork is on, and effects_audio stays off, as for every Kit.
- **Flags:** Repair Bench and Scrap Stall artwork and effects_audio are on; the Kit's artwork is on.
- **JAVS4U** (tests/salvage_s4_upgrades_journey.gd), in N, M, R, F and E, headless and rendered (in CI's art shard), extends C27's native first shop:
  - no cue on entering, and buying each upgrade is quiet;
  - one cue each, for the mend and the sale, with the right spot and amount; sound follows mute, still follows reduced motion and flash, effects off hides it;
  - the Brass Cap's placement map marks only the 3-pin; cancelling it is quiet;
  - normal mode: back to the Clubhouse and Continue restores the shop with the mend and no cue.
- **Verification:** unit, content, J05, JUI86, J03C27, JAVS4N/S/B/C, JAVS3S, JAVS1S, J22L03 and JAVS4U (all five modes headless, N/M/R/F/E rendered) PASS. Not checked: a phone, or listening on hardware (Dummy audio driver).
- **AV-S4 DONE.** What remains of Salvage's art is W17-2: the effects and sound of the eight mastery items.
