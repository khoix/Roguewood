Roguewood — Codex Wave 18, new session: Royal's rivals and painted theme, then the art for Royal's first six items.
Recommended effort: High for the rivals and theme, which set a new League's look; Medium–High for the item art.

Repository: https://github.com/khoix/Roguewood.
- **Your branch:** `codex/roguewood-build`.
- **The coordinator's:** `claude/roguewood-build`.
- Never push to `main` and open no pull requests.

## What changed since your last session (2026-12-05 to 12-07)
- **Salvage's art is finished: 32 of 32 items** (owner, 2026-12-06: reassigned to Claude while you were away). Claude did:
  - the rest of AV-S4 (Repair Bench and Scrap Stall's effects, sound and reduced motion; the Salvage Kit's slots audited): handoffs/AV-S4.md, Session 7;
  - all of AV-S5 (the eight mastery items and three goal ribbons; painted art made outside Codex, effects and sound in code): handoffs/AV-S5.md and docs/art/ASSET-LEDGER.md.
  - Your AV-S3 and AV-S4 work stands as you left it. Skip steps 1 to 3 of docs/prompts/codex-wave17-session.md.
- **Royal's rules and lanes are in** (E18-C29, handoffs/E18-C29.md): One and Done, Mult Cap and Court Order; Brass Inlay and the Crowned Lane, code-drawn by Claude and shown in the Lane view.
- **Royal's first six items are in** (DC-R1, E18-C30, batch E17-D25; handoffs/E18-C30.md): Page Pin, Throne Pin, Herald's Call, Regent Ball, Sash and Bookends. They show the marked placeholder art and are held back from every live League until Royal goes live (E22-L04).
- **W17-3:** the ability director no longer plays a payout cue for money the house keeps under Frugal House (any item). Your Tin Pin's art is unchanged.
- **UI-95:** a boss's quote toast stays up until the pin tally ends.
- **UI-94:** the Inventory's Charm tiles show names only, fitted.
- **Wave 17 is closed.**

## The art is split this wave
The owner is generating much of Royal's art in Nano (2026-12-07), and Claude integrates those pieces. Do only the pieces docs/AI-HANDOFF.md ("Wave 18 claims") or the owner assigns to you; anything marked Nano is not yours, even if it is in the order below. If nothing is assigned yet, ask the owner before starting.

## Begin
1. **Get up to date:** fetch origin. On `codex/roguewood-build`, merge `origin/claude/roguewood-build` (the "Wave 17 closed" commit or later) with a merge commit. Do not rebase or force-push.
2. **The rules:** read AGENTS.md, then docs/ROADMAP.md (the Wave 18 row).
3. **Your assignment:** read docs/AI-HANDOFF.md, "Wave 18 claims" and "Ownership, lanes and hand-offs". Those claims are your assignment and limits; repo state wins over this prompt.

## Order
1. **Royal's rivals** (E21-R11 to R13, and the champion): Lord Tally, the Herald, the Duchess and the Duchess as Royal Champion (`rival.lord_tally`, `rival.herald`, `rival.duchess`, `rival.duchess_champion`).
   - Identity, intros, rule badges and lines: content/leagues/royal.json and content/rival_lines.json.
   - Use the same standard as Salvage's (E21-R08 to R10).
2. **Royal's painted theme** (E22-L04-ART), from handoffs/E17-L04.md:
   - the nine rooms (eight Divisions and the Championship), the League's trophy, its Clubhouse plaque and its music;
   - Royal's identity: position, valuable targets, a court of brass, velvet and marble.
   - **Not yours:** the lane finishes (Brass Inlay, Crowned Lane), the celebrations and the Division sign style, which Claude draws in code.
3. **AV-R1, art for Royal's first six items** (E17-D25): the asset ids and presentation needs are in that batch. Notably:
   - the Page Pin's ribbon to the neighbour it copies (the frame event's `copy_spot`);
   - the Herald's Call's pocket marker on the lane while it is armed (a marker shown while aiming goes in `card_hand.status_row` or on the lane, never beside the ball);
   - the Sash unfurling when its pin falls last; Bookends lighting the end of the row it works at.
   - J03C30 (tests/royal_c30_journey.gd, `--content=royal_c29`) places all six and is a good stage for captures.

## How, ownership and limits
As docs/prompts/codex-wave17-session.md, "How (as AV-S1 and AV-S2 did)", "Ownership and limits" and "Per item". In particular:
- Run `python3 tools/web_textures.py` after adding images and report the Web pack's size from `qa.py web` (budget 60 MB). If a batch would pass it, stop and report rather than raise the budget.
- An art journey per batch, registered in `qa.py` and in `tools/ci_suites.yml` with `shard: art`, headless and `--rendered`; each must stand alone.
- Never toggle `emission_enabled` (or any shader-changing flag) at runtime (PERF-7).
- Royal's League manifest and its `celebrations`, `celebration_sounds`, `flank` and `lanes` entries are Claude's (E22-L04). Your theme assets go in `assets/leagues/royal/`.

## At the end
Write docs/handoffs/WAVE18-CODEX.md as an index, listing the captures the owner should review. Stop after AV-R1, or earlier at a coherent pushed checkpoint with the exact resume step recorded.
