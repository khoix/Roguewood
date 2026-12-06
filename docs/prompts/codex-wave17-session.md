Roguewood — Codex Wave 17, new session: the rest of Salvage's item art (AV-S3, AV-S4, AV-S5), then Royal's rivals and theme.
Recommended effort: Medium–High (Salvage's item look is set by AV-S1 and AV-S2); High for Royal's rivals and theme, which set a new League's look.

Repository: https://github.com/khoix/Roguewood.
- **Your branch:** `codex/roguewood-build`.
- **The coordinator's:** `claude/roguewood-build`.
- Never push to `main` and open no pull requests.

## What changed since your last session (2026-12-01 to 12-03)
Updated 2026-12-03 after the owner's play notes; you had not started Wave 17.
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

## Since Wave 16's close: the owner's play notes (2026-12-03; PRs #77 and #78, merged)
Claude fixed these mid-wave. Three touched files in your lane; read their handoffs before you change those files.
- **In your files:**
  - **PERF-7** (handoffs/PERF-7.md): stalls of seconds after releasing the ball, on the phone.
    - Your overlays (`assets/items/neon/overlay_n2.gd`, `assets/items/salvage/modification.gd` and `opening_modification.gd`, `src/presentation/salvage_s2_presentation.gd`) no longer turn emission on and off. Emission stays enabled and the glow is switched by its energy (zero when off).
    - **Rule for new art:** never toggle `emission_enabled` (or any flag that changes a material's shader) at runtime. A phone compiles a shader the first time it is drawn, which can stall for seconds. Switch energy, colour or alpha instead.
  - **UI-62** (handoffs/UI-62.md): the Metronome's tick and Steady Hand's marker were drawn beside the ball while aiming. They are now Controls in the hand's status row at its top left (`card_hand.status_row`), placed by `src/presentation/neon_n4_presentation.gd`. Their art, timing and conditions are unchanged.
    - **Rule for new art:** a marker shown while aiming goes in `card_hand.status_row`, not beside the ball. Roll-time cues still play on the lane.
  - **BAL-S5** (handoffs/BAL-S5.md): Grimewell's Dull Pins now takes a quarter off pin Value (×0.75, was half). The texts in rivals.json, salvage.json and the catalogue say so; the rival's art needs nothing.
- **Elsewhere, for context:**
  - **UI-55, UI-56:** the boss intro's lane chip widens for long names; League's End names the loss ("Boss Loss (D4)") and shows the rival's larger portrait.
  - **UI-57:** rules text in the Pins view, the card inspector and the shop is styled by `src/presentation/rules_text.gd` (heading, effect, tradeoff, modification boxes). UI-60 sets the offer's effect at the title's size.
  - **UI-58:** two boss emblems flank the Division sign (`src/presentation/rival_lane_art.gd`).
  - **UI-59:** throw settings are saved in settings.json.
  - **UI-61, UI-63:** a Lane button in the hand opens the lane from above (`src/presentation/lane_view.gd`): oil, dry backend, Grit, Warped Boards, Narrow Lane. The pile counts are gone from the hand. Claude adds Royal's lanes to it in E18-C29.
  - **UI-64:** League's End shows each frame's mark (X, /, the pins down) under each match's score.

## Begin
1. **Get up to date:** fetch origin. On `codex/roguewood-build`, merge `origin/claude/roguewood-build` (the UI-63 and UI-64 commit or later; it contains the "Wave 16 closed" commit and PRs #77 and #78) with a merge commit. Do not rebase or force-push.
2. **The rules:** read AGENTS.md, then docs/ROADMAP.md (the Wave 17 row).
3. **Your assignment:** read docs/AI-HANDOFF.md, "Wave 17 claims" and "Ownership, lanes and hand-offs". Those claims are your assignment and limits; repo state wins over this prompt.

## Order
**Salvage's art comes first and is this wave's goal** (owner, 2026-12-03). Salvage is live with 11 of its 32 items painted; the other 21 show placeholder art in every League's shop. Do not start Royal (steps 4 and 5) until AV-S3, AV-S4 and AV-S5 are all pushed, with every Salvage item's `artwork` and `effects_audio` flags on. Royal is not live until after Claude's Royal batches, so its art is not yet needed. In each report, give the count of Salvage items with finished art (now 11 of 32).

**Reassigned (owner, 2026-12-06):** Claude finishes Salvage's art while you are away: the rest of AV-S4 (Repair Bench and Scrap Stall's effects and sound, the Salvage Kit's) and all of AV-S5, with the mastery art generated outside Codex. AV-S3 and your AV-S4 work stand. When you return, check docs/AI-HANDOFF.md: if Salvage's 32 are finished, skip steps 1 to 3 and start Royal (step 4).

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
- **Journeys:** an art journey per batch, registered in `qa.py` and in CI's art shard, headless and `--rendered`. Since QA-10 (2026-12-05) CI's list is `tools/ci_suites.yml`, not the workflow: add the journey's two lines to a suite there with `shard: art`. Its commands run three at a time, in any order, across two jobs, so each must stand alone.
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

Stop after the Royal theme (only once Salvage's 32 items are finished), or earlier at a coherent pushed checkpoint with the exact resume step recorded.
