Roguewood — Codex Wave 16, new session: Salvage's item art (AV-S1, AV-S2).
Recommended effort: High for the first batch (it sets Salvage's item look); Medium–High after.

Repository: https://github.com/khoix/Roguewood.
- **Your branch:** `codex/roguewood-build`.
- **The coordinator's:** `claude/roguewood-build`.
- Never push to `main` and open no pull requests.

## What changed since your last session (2026-11-30 to 12-01)
- **Your E22-L03-ART is integrated** (merged at `e5e6047`) and bound live by Claude's E22-L03:
  - the nine rooms show with native signs ("SALVAGE", the Division);
  - `trophy.salvage` is the League's trophy.
- **The legacy mural you found is fixed:** E11's fallback mural is no longer built when a League theme is on (`LiveDressing.league_room`). Your J22L03PAINT now expects no mural and adds one back for its paired diagnostic.
- **The Salvage League is live,** third on the League Board, open from the start, with the Salvage Kit (`kit.salvage`).
  - **All 33 items are written and in the shop pool,** shared with every League once unlocked (owner, 2026-11-30).
  - **No item has art yet,** so every Salvage card shows the "art to come" mark. That is your Wave 16 and 17 work.
- **Salvage's lanes have finishes now,** drawn in code by Claude: Grit and Warped Boards (`assets/leagues/salvage/lane.gdshader`).
- **The full League journey is J22L03** (`e2e --journey J22L03`, both modes).
- **Wave 15 is closed.**

## Begin
1. **Get up to date:** fetch origin. On `codex/roguewood-build`, merge `origin/claude/roguewood-build` (the "Wave 15 closed" commit or later) with a merge commit. Do not rebase or force-push.
2. **The rules:** read AGENTS.md, then docs/ROADMAP.md (the Wave 16 row).
3. **Your assignment:** read docs/AI-HANDOFF.md, "Wave 16 claims" and "Ownership, lanes and hand-offs". Those claims are your assignment and limits; repo state wins over this prompt.
4. **The items:**
   - **What each one needs:** batches content/catalogue/batches/E17-D18.json and E17-D19.json. Each landed entry has the item's trigger, its presentation needs and its six asset ids (icon, card, rarity treatment, activation, sound, reduced motion).
   - **What each one does:** the handoffs docs/handoffs/E18-C23.md (DC-S1) and E18-C24.md (DC-S2).

## Order
1. **AV-S1, Salvage's unlock spine (E17-D18):** Chain Pin, Polished Pin, Copper Coating, Rebuilt Ball, Title Weld, Carbon Copy.
   - **Carbon Copy** (the champion's first clear; the copy Charm, PROX-1) copies the Charm to its right. Its presentation carries:
     - a link to the copied Charm in the Charm row;
     - the log's "Copy of X" (already in the score log, from E18-C21).
   - **Rebuilt Ball** counts the modifications its card has carried; show the count.
   - **Title Weld** works through Rust; show it surviving where Rust dims the others.
2. **AV-S2, Salvage's second batch (E17-D19):** Gold Ball, Iron Pin, Ballast, True Rail, Spread, Strongbox.
   - **Spread** works on its own pin and on one neighbour the player picks (`RunInventory.mod_links`, shown on the rack map since PROX-1). Show the reach to that neighbour.
   - **Ballast and True Rail** change the roll (weight, a held line on Warped Boards); their cards already read "Mass ×1.3" and "Holds the line".
3. **Wave 17 (do not start in Wave 16):**
   - AV-S3 (the six initial Charms, E17-D20);
   - AV-S4 (the repair pieces and upgrades, E17-D21 and E17-D22, with the Salvage Kit card from E17-D17);
   - AV-S5 (the eight mastery items and the three goal ribbons, E17-D23);
   - Royal's rivals and painted theme once Claude's E17-L04 spec lands.

## How (as AV-N1 to AV-N5 did for Neon)
- **Look:** the House and Neon item art standard (pixel scale, rarity treatments, card layout). Salvage's look is scrap metal, rivets, rust and repaired parts, in the League's sodium-orange and steel palette (the code-drawn theme in `assets/ui/alley_screen/salvage/` and `assets/ui/backdrops/salvage_yard.gd` shows it).
- **Each item:**
  - fill its six asset slots in content/catalogue.json;
  - set `artwork` and `effects_audio` only when the slots resolve;
  - give every activation a reduced-motion version.
- **Imports:** after adding images, run `python3 tools/web_textures.py`. `qa.py content` fails on any image off the rule. Report the Web pack's size from `qa.py web`; its budget is 60 MB and it is 53.3 MB now.
- **Journeys:** an art journey per batch, like the AV-N ones, registered in `qa.py` and CI's art shard, headless and `--rendered`. Salvage's mechanism journeys J03C23 and J03C24 already place these items on the C20 fixture League (`--content=salvage_c20`) and are a good stage for captures.

## Ownership and limits
As docs/prompts/codex-wave14-session.md, "Ownership and limits". In addition:
- `assets/ui/alley_screen/`, `assets/ui/backdrops/`, `assets/leagues/*/lane.gdshader` and the League manifests' `celebrations`, `celebration_sounds`, `flank` and `lanes` entries are Claude's.
- **The Division signs** over the pin deck are Claude's since UI-54 (assets/leagues/league_sign.gd and .gdshader); the environment scripts call them. Leave those lines as they are.
- Item behaviour (catalogue effects, prices, weights, unlocks) is Claude's. Change only asset slots and completeness art and effects flags.

## Per item
- **Before:** list the IDs and slots, the source and provenance plan, the journeys and the captures.
- **After:**
  - run `python3 tools/web_textures.py`, then `qa.py unit`, `content` and the affected journeys, headless and `--rendered`;
  - write docs/handoffs/AV-S1.md (and AV-S2.md) and add each source to docs/art/ASSET-LEDGER.md;
  - push, verify the remote SHA and a clean tree, and report the SHA and item to the coordinator.
- **At the end of the wave:** write docs/handoffs/WAVE16-CODEX.md as an index, listing the captures the owner should review.

Stop after AV-S1 and AV-S2, or earlier at a coherent pushed checkpoint with the exact resume step recorded.
