# AV-S5 — Salvage mastery items and goal ribbons

**Owner:** Claude (reassigned from Codex by the owner, 2026-12-06: "give it a shot at
finishing the Salvage artwork"). Reviewer: the owner, by PR. Branch: `claude/roguewood-build`.

**State:** art DONE for the eight items and the three ribbons; effects and sound not
started (next, with the rest of AV-S4: Repair Bench, Scrap Stall, the Salvage Kit).
Salvage items with both flags: 22 of 32; with painted art: 30 of 32 (Repair Bench and
Scrap Stall have Codex's cards, flags off until their effects).

## How the art was made

The owner tested Google's Nano Banana Pro against Codex's briefs (Tin Tally, Scrapjack's
Champion, all six Charms; each in one try), then generated these from Claude's prompts
(docs/art/briefs/AV-S5-prompts.md). Two fixes: Full Kit's ribbon was asked again with
the two good ribbons as its only reference; Rebuild's blueprint drew 12 pins and an
edit still drew 1-4-5, so tools/author_salvage_s5_art.py redraws a 1-2-3-4 rack.
Provenance, hashes and the processing: docs/art/ASSET-LEDGER.md, "AV-S5".

## Evidence (2026-12-06)

| Check | Result |
|---|---|
| `qa.py unit`, `content` | PASS (art flags backed by icon, card, rarity, reduced and, for the pin, in-play) |
| JAVS5C headless and rendered | PASS: the eight cards in CardView, icons at 44 and 72 px |
| JAVS5P headless and rendered | PASS: the Alloy Pin's lane material on the game's pin mesh beside Wood, Polished, Iron and Chain, close and far |
| JAVS5B headless and rendered | PASS: the eight in the real Binder (portrait, landscape); the three ribbons on the Trophies and Goals tabs, checked to be the painted files |
| JAVS5S headless and rendered | PASS: the eight in the real Shop's offer sheet after a real match (presentation stock, no purchase) |
| J03C28 | PASS (mechanics unchanged) |

CI: "Salvage mastery items and goal ribbons (AV-S5)", art shard.

## Limits

- The ribbons are taller and narrower than House's and Neon's, so in the Trophies list
  their rosettes read smaller.
- Rebuild's redrawn pins are slimmer than the generated ones.
- Effects and sound for these eight are not done; their effects_audio flags stay off.
