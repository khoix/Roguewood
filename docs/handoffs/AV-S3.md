# AV-S3 — Salvage Charm art

IN_PROGRESS. Session 1, 2026-12-03, 22:27:40–22:37:40 UTC timebox.
Finished Salvage items: **11 of 32**; this identity checkpoint does not increase
that count. AV-S4, AV-S5 and Royal have not started.

## Delivered checkpoint

Fetched origin and merged coordinator 45533adfb4874b8e5cd41d84c0393b81ec3cae07
with merge commit 5f105d2d6af72e03c84f66d84aa1231bb5004df3. Read merged prompt,
AGENTS, Wave 17 claims/roadmap, execution limits, and PERF-7/UI-62/BAL-S5.

Three identity sets: charm.tin_tally, charm.rubber_band, charm.cast_iron.
Original painted transparent atlas supplies card/icon; original copper/charcoal
rarity resources complete this checkpoint's nine asset-slot edits. All mechanics,
prices, unlocks and completion flags are unchanged. No activation/audio claim.
Before-work scope: docs/art/briefs/AV-S3.md. Source and edit prompts plus provenance
are beside source.AV-S3a.png; SHA256 and licence note in ASSET-LEDGER.md.

JAVS3C shows production cards with 44/72px icons. JAVS3B drives actual Clubhouse
filter, entry and Close controls for each item in portrait/landscape, asserting
resolved textures and preview bounds. Both registered in qa.py and CI art shard.
Binder availability is not an owned-in-run or purchase claim.

## Verification

Pinned Godot 4.5.2 engine and Web templates downloaded from official releases;
both verified against tools/godot-downloads.sha512. Installed default is 4.7.2;
do not use it for this repository's checks. Local engine:
/workspace/toolchain/Godot_v4.5.2-stable_linux.x86_64 (GODOT_BIN).
XDG_DATA_HOME=/workspace/toolchain/data, XDG_CACHE_HOME=/workspace/toolchain/cache,
XDG_CONFIG_HOME=/workspace/toolchain/config. Rendered checks used the active
Cloud display, without changing display access controls; xvfb-run is absent.

Initial import failed on sandbox config/socket access; corrected with writable
XDG directories and normal approved execution. Initial unit check caught opaque
card borders; replaced the initial generated plate with an OpenAI transparency
edit, preserving atlas positions. No exception added to transparency checks.
Final unit PASS (42s), content PASS (11s), JAVS3C headless PASS (10s), JAVS3B
headless PASS (12s), JAVS3C rendered PASS (7s), JAVS3B rendered PASS (14s).
Texture policy (0 further edits), semantic catalogue audit (exactly nine slots,
no other item fields) and diff checks PASS. Web result appended below.

Owner captures (ignored, never committed):
- artifacts/av-s3/contact/rendered/identities_0.png
- artifacts/av-s3/binder/rendered/s3_binder_charm_{tin_tally,rubber_band,cast_iron}_{portrait,landscape}.png

Inspected final contact sheet and native Binder captures: complete silhouettes,
transparent windows, distinct icons, fitting cards/preview panels. No physical
phone, subjective audio, activation or native purchase evidence claimed.

## Exact resume / hand-off

Next implement Tin Tally, Rubber Band and Cast Iron resolver-driven activations,
sounds and reduced resources (maximum three abilities per session). Extend
J03C25 as JAVS3 with actual paid/quiet material-pin frames; add a Rubber-pin
fixture because baseline J03C25 lacks one. Preserve independent bank assertions.
Then Workshop, Bare Metal and Scrap Dealer identities/effects/audio, with native
sale/replacement and Rust suppression evidence. Finish Shop/settings/negative
checks for all six before enabling artwork/effects_audio. Keep aiming markers in
card_hand.status_row and never toggle shader flags at runtime. Reuse these three
identities; do not regenerate them. Re-run texture/unit/content, affected journeys
in both modes, and isolated Web before flags/push. Next effort: Medium–High.

After AV-S3, continue AV-S4 (including Salvage Kit), then AV-S5. Royal stays
blocked until every Salvage item is finished and all three batches are pushed.
Coordinator can integrate this identity checkpoint; AV-S3 is not DONE.

Catalogue count audit: E17-D18 through E17-D23 contain 32 distinct Salvage
items; 11 have both artwork/effects_audio true. Gold Ball is an additional
inherited House item, already finished, and is not added to this denominator.
All seven final captures inspected. CI YAML and Python syntax checks PASS.

Final isolated Web PASS (63s): index.pck 54,308,224 bytes (54.31 MB), under the
60 MB budget. Initial browser attempt lacked Playwright's matching Chromium;
installed its official headless shell in the task toolchain and reran successfully.
No repository dependency or budget changes. Checkpoint ready for branch push.
