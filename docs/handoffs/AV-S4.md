# AV-S4 — Salvage repair pieces, upgrades and Kit

Current checkpoint: Session 4 below; Salvage **20/32**. First three repair items
DONE; all four remaining repair identities supplied, effects pending. AV-S4 IN_PROGRESS.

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
