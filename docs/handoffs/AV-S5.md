# AV-S5 — Salvage mastery items and goal ribbons

**Owner:** Claude (reassigned from Codex by the owner, 2026-12-06: "give it a shot at
finishing the Salvage artwork"). Reviewer: the owner, by PR. Branch: `claude/roguewood-build`.

**State:** DONE (2026-12-07). Art for the eight items and the three ribbons
(2026-12-06); effects and sound for the eight (W17-2). All 32 sold Salvage items now
have both flags; the Salvage Kit keeps effects_audio off, as every Kit does.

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
- The cues' count motifs are small (64 px glyph); the score log beside them carries the
  full sentence.

## Session 2 — effects and sound (Claude, W17-2, 2026-12-07)

- **Cues:** `src/presentation/salvage_s5_events.gd` projects the resolver's paid events
  by effect index (the resolver emits one only when its condition holds and its count
  is above zero). The Alloy Pin cues its per-material payment, not its flat +10. A
  claimed event also drops a ball's generic cue on the same roll, so a Rebuild's Mult
  is never shown as the ball's. `salvage_s5_glyph.gd` draws each item's motif from the
  resolver's count (see docs/art/ASSET-LEDGER.md, "W17-2"). Full Kit and Mended ring
  their counted pins on the score rack; Shared links its pin to them.
- **Sound:** eight original foley sounds and the activation styles from
  `tools/author_salvage_s5_audio.py`; flags on.
- **UI-94 (folded in by the owner):** the Inventory's Charm tiles show the name only
  (the price stays on the sale sheet); names break only between words, a word too
  long shrinks the text (13 down to 9 px), and the icon is a little smaller so two
  lines fit. A deferred focus restore in the Inventory is now guarded: a second
  rebuild in the same frame could remove its tile first (an engine error at exit).

| Check | Result |
|---|---|
| JAVS5E headless and rendered | PASS: Moll's five cues still (Reduced Motion), Mended and Rust Proof silent, no Rebuild; the champion's eight with motion; counts match the resolver (Dull Pins included); rack rings match; skipped and muted replays silent |
| JUI94 headless and rendered | PASS: names only, whole words, fit below the icon, at 450x800, 390x844 and 844x390 |
| J03C28, J05, JUI86, `unit`, `content` | PASS |

CI: JAVS5E in "Salvage mastery items and goal ribbons (AV-S5)" (art shard); JUI94 beside
JUI86.
