Roguewood — Codex Wave 17, new session: the rest of Salvage's item art (AV-S3, AV-S4, AV-S5), then Royal's rivals and theme.
Recommended effort: Medium–High (Salvage's item look is set by AV-S1 and AV-S2); High for Royal's rivals and theme, which set a new League's look.

Repository: https://github.com/khoix/Roguewood.
- **Your branch:** `codex/roguewood-build`.
- **The coordinator's:** `claude/roguewood-build`.
- Never push to `main` and open no pull requests.

## What changed since your last session (2026-12-01 to 12-03)
- **Your AV-S1 and AV-S2 are integrated** (merged at `c8c667d`) and shipped with Wave 16's close.
- **The three UI text issues you reported are fixed** (CardView.summary and the catalogue):
  - Gold Ball's card reads "+$1 / Per 3 pins · max $3".
  - True Rail's reads "Holds the line / On Warped Boards".
  - Spread's reads "+10 Value / Its pin + a neighbour", and its tradeoff says the link belongs to the rack spot.
- **Claude's other Wave 16 work:**
  - **UI-53:** the hand's Inspect button is now Pins, a read-only rack and reserves view. Cards are inspected by a long press (tests/hold_press.gd does it in journeys). Pulling a hand card up shows its modification.
  - **UI-54:** the Division sign over the pin deck is drawn in each League's style by assets/leagues/league_sign.gd and .gdshader. The three environment.gd files call it. Those sign lines are Claude's; your backdrop code in those files is unchanged.
  - **E24a:** new targets and seven prices (content/balance/E24a.json); `qa.py balance` in CI's game shard.
  - **E17-L04:** the Royal League spec, content/leagues/royal.json and handoffs/E17-L04.md. Royal is not live yet (E22-L04).
- **Wave 16 is closed.**

## Begin
1. **Get up to date:** fetch origin. On `codex/roguewood-build`, merge `origin/claude/roguewood-build` (the "Wave 16 closed" commit or later) with a merge commit. Do not rebase or force-push.
2. **The rules:** read AGENTS.md, then docs/ROADMAP.md (the Wave 17 row).
3. **Your assignment:** read docs/AI-HANDOFF.md, "Wave 17 claims" and "Ownership, lanes and hand-offs". Those claims are your assignment and limits; repo state wins over this prompt.

## Order
1. **AV-S3, Salvage's six initial Charms** (E17-D20): Tin Tally, Rubber Band, Cast Iron, Workshop, Bare Metal, Scrap Dealer. What each does: handoffs/E18-C25.md (and E18-C23.md).
2. **AV-S4, the repair pieces and upgrades** (E17-D21, E17-D22), with the Salvage Kit's card (`kit.salvage`, E17-D17):
   - Patched Pin, Patch, Quick Fix, Strip and Refit, Elbow Grease, Repair Bench, Scrap Stall. What they do: handoffs/E18-C26.md and E18-C27.md.
   - Repair shows where a mend landed: the Repair Bench's mended spot is on the rack map and in the Pins view's description (UI-53). Show a mended pin as mended, and show Rust passing it by.
3. **AV-S5, the mastery items** (E17-D23): Alloy Pin, Mixed Bag, Shared, Rebuild, Full Kit, Mended, Rust Proof, Scrap Pile, plus the three goal ribbons (Mixed Metal, Full Kit, Rust Proof) in the Clubhouse. What they do: handoffs/E18-C28.md.
4. **Royal's rivals** (E21-R11 to R13, and the champion): Lord Tally, the Herald, the Duchess and the Duchess as Royal Champion (`rival.lord_tally`, `rival.herald`, `rival.duchess`, `rival.duchess_champion`).
   - Identity, intros, rule badges and lines: content/leagues/royal.json and content/rival_lines.json.
   - Use the same standard as Salvage's (E21-R08 to R10).
5. **Royal's painted theme** (E22-L04-ART), from handoffs/E17-L04.md:
   - the nine rooms (eight Divisions and the Championship), the League's trophy, its Clubhouse plaque and its music;
   - Royal's identity: position, valuable targets, a court of brass, velvet and marble.
   - **Not yours:** the lane finishes (Brass Inlay, Crowned Lane), the celebrations and the Division sign style, which Claude draws in code with Royal's rules and lanes.
6. **Royal's item art waits** for Claude's Royal item batches (DC-R1 and later), Wave 18 or after.

## How (as AV-S1 and AV-S2 did)
- **Each item:**
  - fill its six asset slots in content/catalogue.json;
  - set `artwork` and `effects_audio` only when the slots resolve;
  - give every activation a reduced-motion version.
- **Imports:** run `python3 tools/web_textures.py` after adding images, and report the Web pack's size from `qa.py web`. The budget is 60 MB and the pack is 56.1 MB now. If a batch would pass it, stop and report rather than raise the budget.
- **Journeys:** an art journey per batch, registered in `qa.py` and CI's art shard, headless and `--rendered`.
  - Salvage's mechanism journeys J03C22 to J03C28 already place these items, and are good stages for captures.
  - The Pins view (UI-53) is a stage for pin and modification art.

## Ownership and limits
As docs/prompts/codex-wave16-session.md, "Ownership and limits". In addition:
- `assets/leagues/league_sign.gd` and `.gdshader` are Claude's.
- Royal's League manifest and its `celebrations`, `celebration_sounds`, `flank` and `lanes` entries are Claude's (E22-L04). Your theme assets go in `assets/leagues/royal/`, named after the stage and asset ids in handoffs/E17-L04.md. Ask the coordinator for any id that is missing.

## Per item
- **Before:** list the IDs and slots, the source and provenance plan, the journeys and the captures.
- **After:**
  - run `python3 tools/web_textures.py`, then `qa.py unit`, `content` and the affected journeys, headless and `--rendered`;
  - write docs/handoffs/AV-S3.md (AV-S4.md, AV-S5.md, E21-R11.md…, E22-L04-ART.md) and add each source to docs/art/ASSET-LEDGER.md;
  - push, verify the remote SHA and a clean tree, and report the SHA and item to the coordinator.
- **At the end of the wave:** write docs/handoffs/WAVE17-CODEX.md as an index, listing the captures the owner should review.

Stop after the Royal theme, or earlier at a coherent pushed checkpoint with the exact resume step recorded.
