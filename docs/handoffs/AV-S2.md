# AV-S2 — Salvage opening-pool art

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

Next timed session scheduled for 2026-12-02 04:44:03 UTC (ten minutes).
