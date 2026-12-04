# AV-S4 — Salvage repair pieces, upgrades and Kit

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
