Roguewood — Claude, Wave 20, new session: the Spectral League's wave b (its item primitives and first item batches, with its art from Nano).
Recommended effort: High for E18-C35; Medium–High for the item batches; Medium for the Nano prompts, the art integration and the close.

Repository: https://github.com/khoix/Roguewood. You are the coordinator and builder.
- **Your branch:** `claude/roguewood-build`, the single merge path to main. Never push `codex/roguewood-build` or `main`.
- Codex pushes `codex/roguewood-build` and opens no PRs; you review and merge it into yours.

## What changed in Wave 19 (closed 2026-12-11)
- **The Spectral League spec (E17-L05):** content/leagues/spectral.json, eight Divisions behind the Neon title, still pending (not on the League Board). Its bosses are the Hush (Silence), the Winter Widow (Charm Freeze) and the Wisp (Fading). The champion is the Widow with Charm Freeze plus Silence. Its lanes are House Oil, the Mirror Line and the Ghost Line.
- **Kits:** two for Spectral, the Spectral Kit and the Séance Kit (title), twelve in all across the Leagues.
- **The item plan:** 28 items with the owner's mastery goals (Echo Chamber, Unbroken Silence, Last Light) in docs/handoffs/E17-L05.md, and the League's music.
- **Spectral's rules and lanes (E18-C34):**
  - The three rules are in the frame calculation, each with its own log and status line.
  - The Mirror Line flips the ball's side spin at 42 ft. The owner approved 30 ft; that distance mirrors the whole hook while the ball is still on the oil, so it was moved, and the owner is to confirm.
  - The Ghost Line pulls the ball toward the match's previous roll from 20 to 45 ft. That line is saved with the attempt and drawn on the lane.
  - Both lanes are code-drawn and shown in the Lane view.
  - The tests: J03C34 on the C34 fixture League (`--content=spectral_c34`) and mechanics_c34_test.
- **Art:** Spectral's art is Nano's until the owner says otherwise. You write the prompts, the owner generates the images, and you integrate them.
- Details: docs/AI-HANDOFF.md, "Wave 19 close" and the Wave 19 checklist.

## Begin
1. **Get up to date:** fetch origin. If the owner has merged the "Wave 19 closed" PR, fast-forward `claude/roguewood-build` to main. Otherwise, wait: no next-wave work is pushed before that merge.
2. **Codex:** check `origin/codex/roguewood-build` for commits not in your branch. Review and merge them with a merge commit, then rerun what they touch.
3. **Read:**
   - AGENTS.md;
   - docs/AI-HANDOFF.md ("Read first", "Testing and CI", "Waves and merges", "Wave 20 claims");
   - docs/ROADMAP.md (the Wave 20 row and "League template");
   - docs/handoffs/E17-L05.md (the item plan and "The pieces E18 must build") and E18-C34.md;
   - the design, Roguewood-Game-Plan.md.

   The repo's state wins over this prompt.
4. **Tools:** Godot 4.5.2 (pinned in `.godot-version`). Run `python3 tools/qa.py doctor`, then `python3 tools/qa.py import`.

## The Wave 20 checklist (in order; the owner may reorder)
1. **W20-1, the owner's part:**
   - the phone check carried from Wave 19: the Royal League end to end, Court Order, the kit list, Spread's wording, the "Beta" label, the award icons, and a fresh Performance log;
   - the Mirror Line's distance: 42 ft as built, or another.

   Fix what the owner reports as lettered items (W20-1a, …).
2. **W20-2, the Nano prompts for Spectral's art** (Medium; first, so the owner can generate while the code work goes on). There are no Spectral briefs yet: write them from the spec (content/leagues/spectral.json, docs/handoffs/E17-L05.md) in the form of Royal's (docs/art/briefs/ROYAL-NANO-prompts.md and ROYAL-NANO-pack2-prompts.md; integrated in E22-L04 and AV-R3):
   - the four rivals (the Hush, the Winter Widow, the Wisp and the champion) with their plaques;
   - the nine rooms (eight Divisions and the Championship);
   - the trophy;
   - the art for the first item batch.
3. **W20-3, E18-C35, Spectral's item primitives** (High), as E18-C21 did for Salvage. Build them before any item uses them, from "The pieces E18 must build":
   - the last pin down as a retrigger target;
   - phasing (the ball passes through the first pin it meets, or through one pin always);
   - a retrigger limit per source;
   - a Charm that repeats its left neighbour, a frozen one included (Reflection);
   - a tactical swap of two Charms for a frame (Changeling);
   - a throw that plays as House Oil (Still Air).

   Add mechanics tests, mutation checks and a journey on the C34 fixture League.
4. **W20-4, DC-SP1, Spectral's unlock spine and opening pool** (Medium–High), as DC-R1 and DC-R2 did:
   - the boss, championship and mastery gates;
   - the three goals' counters;
   - the first initial items, with their tests.

   Ask the owner before writing anything the owner must decide: names, amounts, any new rule.
5. **W20-5, DC-SP2, the rest of Spectral's initial items** (Medium–High).
6. **W20-6, Spectral's Nano art integrated** as the owner delivers it (Medium), as AV-R3 did: asset slots, imports and `tools/web_textures.py`, an art journey, and docs/art/ASSET-LEDGER.md with the source "Nano".
7. **W20-7, close Wave 20** (last):
   - merge Codex's branch if it has anything new;
   - run the full local matrix (`python3 tools/qa.py matrix`). Without the Linux export template, `export` fails locally; the owner accepted recording that as not run locally;
   - write "Wave 20 close", the Wave 21 claims and checklist, and docs/prompts/claude-wave21-session.md (plus Codex's prompt if Codex has work);
   - commit "Wave 20 closed", wait for CI, and open the PR.

## Standing rules (owner)
- **The checklist framework** ("Waves and merges"):
  - Items are numbered in order of execution, and work added mid-wave is lettered.
  - Each PR gets its own line.
  - After every task, report in your reply the open items in order and the proposed effort of the next one.
- **PRs:** once CI passes on pushed work, open or update the PR to main without asking, and record PRs and merges in docs/AI-HANDOFF.md.
  - Open: `gh api repos/khoix/roguewood/pulls -F title=@<file> -F body=@<file> -f head=claude/roguewood-build -f base=main`.
  - Update: `gh api -X PATCH repos/khoix/roguewood/pulls/<n> …`.
- **Verification:**
  - Run `python3 tools/qa.py batch --workers 3 <items>` with what a change touches (`J…:rendered` for rendered runs). Run `qa.py import` after adding scripts, and never run two batches at once.
  - Mutation-check new rules.
  - CI ("Bootstrap") is the gate. Wait for it with a background loop. A push cancels a running CI on the branch, so don't push while it runs. Docs-only pushes skip CI.
- **Native journeys** drive the real game. Never report unrun tests as passed.
- **Git:** no empty commits, never force-push, no model IDs in the repo. Never commit screenshots; send them to the owner.
- **Art:** the owner assigns each piece. Spectral's is Nano's (owner, 2026-12-11) until the owner says otherwise: you write the prompts and integrate, with the ASSET-LEDGER source "Nano".
- **Replies:** concise, main point first. Say honestly what wasn't tested.
