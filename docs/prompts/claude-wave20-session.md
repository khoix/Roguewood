Roguewood — Claude, Wave 20, new session: the Foundry League, start to finish, by the League checklist.
Recommended effort: High for the spec (W20-2), the rules and lanes (W20-3), the primitives (W20-5, W20-6), go-live (W20-12), the route choice (W20-13), the kits (W20-14) and the Top 10 (W20-17); Medium–High for the item batches and the effects; Medium for the Nano prompts, art pack 2, the celebrations and the close.

Repository: https://github.com/khoix/Roguewood. You are the coordinator and builder.
- **Your branch:** `claude/roguewood-wave20` (D14), cut from main after the "Wave 19 closed" merge. Never push `codex/roguewood-build` or `main`.
- Codex pushes `codex/roguewood-build` and opens no PRs; you review and merge it into yours.

## What changed in Wave 19 (closed 2026-12-17)
- **The Spectral League is live and complete:** all its items with art, effects and sound; its music; its celebrations; two kits from its own items; it opens on any three of the first four titles.
- **Builds:** committed builds can win in every League: E24a's `builds` budget (W19-12b) asks three in the accurate player's title band and enforces it for House, Salvage and Royal; Neon and Spectral have two (G20, accepted by the owner). Mastery counts are proven reachable against the schedule (`mechanics_c39_test._reachable`).
- **The owner's style and capitals rules** are in AGENTS.md: everything a player sees is themed like the existing interface (never a wall of text), checked in rendered captures at portrait and landscape; every shown text starts with a capital, and so does each part after " · " (`--text-case-guard` in every native journey).
- **The slip** shows the run score with the frame boxes (W19-13a, W19-13b). The Board has Coming Soon cards for Foundry and Nature.
- **The Clubhouse menu** is How to Play, Sound & Effects, Game Settings and Close; Game Settings holds Throw Settings, Graphics, Manage Data and About. **Puzzle Challenge** is a crimson card of its own at the end of the League carousel, with its own Play Puzzle and loading screen (W19-13h). A new League's card goes before it.
- **From Astra's P2 review:** the result sheet's Breakdown (W19-13d), Leave One Standing, the Clubhouse puzzle (W19-13e, JPUZZLE), and the Web trims (W19-13f: index.pck 44.69 → 41.22 MB; JW01 checks the baked art; the Neon pack stays an opt-in pilot). The route choice and the Top 10 are Wave 20 items.
- **The Web pack's limit** is a 50 MB soft limit, reported, never a failure (G12).
- Details: docs/AI-HANDOFF.md, "Wave 19 close" and the Wave 19 checklist.

## Begin
1. **Get up to date:** fetch origin. If the owner has merged the "Wave 19 closed" PR, create `claude/roguewood-wave20` from main. Otherwise, wait: no Wave 20 work is pushed before that merge.
2. **Codex:** check `origin/codex/roguewood-build` for commits not in your branch. Review and merge them with a merge commit, then rerun what they touch.
3. **Read:** AGENTS.md; docs/AI-HANDOFF.md ("Read first", "Testing and CI", "Waves and merges", "Wave 20 claims" with the owner's decisions D1–D14 and the lessons table); docs/LEAGUE-CHECKLIST.md (every section; each line is owned by a Wave 20 item, see the coverage line); docs/ROADMAP.md ("Building a League, step by step"); the design, Roguewood-Game-Plan.md (the Foundry League line). The repo's state wins over this prompt.
4. **Tools:** Godot 4.5.2 (pinned in `.godot-version`). Run `python3 tools/qa.py doctor`, then `python3 tools/qa.py import`.

## The Wave 20 checklist (in order; the owner may reorder)
The items, W20-1 to W20-19, are in docs/AI-HANDOFF.md, "Wave 20 claims". In short:
1. W20-1, the owner's phone check carried from Wave 19 (the owner's part); fixes as lettered items.
2. W20-2, E17-L06, the Foundry spec (High), as E17-L05 did for Spectral, with the decisions D1–D14 as answered (no new owner decision needed unless the spec finds one: then ask).
3. W20-3, Foundry's boss rules and the two lane conditions, the Rolling Mill and the Slag Heap (D3: both change a straight throw, Foundry's identity), measured with the straight and the curved House ball and modelled in the simulator.
4. W20-4 to W20-12: Nano prompts (D2), the rule and physics primitives (W20-6 in its own session), the four item batches, the 20 celebrations, and go-live.
5. W20-13, the route choice (kept only on the evidence, D11); W20-14, Foundry's kits; W20-15 and W20-16, art pack 2 and the effects; W20-17, the Top 10 (D12).
6. W20-18, the owner's phone check of Foundry; W20-19, close Wave 20 (the full local matrix, "Wave 20 close", the Wave 21 claims and the next session's prompt).

## Standing rules (owner)
- **The checklist framework** ("Waves and merges"):
  - Items are numbered in order of execution, and work added mid-wave is lettered.
  - **One item, one PR:** once CI passes on an item, open its PR to main without asking; the owner merges it before the next item is pushed. Record CI runs, PRs and merges in docs/AI-HANDOFF.md.
  - After every task, report in your reply the open items in order and the proposed effort of the next one, and the owner's calls.
  - Keep a "Wave 20 gaps" list (G<k>); never delete a gap. A gap the plan should have caught is a lesson for docs/LEAGUE-CHECKLIST.md.
- **PRs:** `gh api -X POST repos/khoix/roguewood/pulls -f head=claude/roguewood-wave20 -f base=main -F title=@<file> -F body=@<file>`; update with `gh api -X PATCH repos/khoix/roguewood/pulls/<n> …`.
- **Verification:**
  - Run `python3 tools/qa.py batch --workers 3 <items>` with what a change touches (`J…:rendered` for rendered runs). Run `qa.py import` after adding scripts, and never run two batches or Godot probes at once.
  - Mutation-check new rules. Tuning is by measurement and evidence, never by the spec's number.
  - CI ("Bootstrap") is the gate. Wait for it with a background loop. A push cancels a running CI on the branch, so don't push code while it runs. Docs-only pushes skip CI.
- **Native journeys** drive the real game. Never report unrun tests as passed.
- **Style and capitals:** every screen a change adds or alters is themed (AGENTS.md's style rule) and checked in rendered captures at portrait and landscape; every shown text starts with a capital.
- **Git:** no empty commits, never force-push, no model IDs in the repo. Never commit screenshots, captures or probe scripts; send captures to the owner.
- **Art:** Nano, with you writing the prompts and integrating (D2; ASSET-LEDGER source "Nano"). Review every image at full size before integrating it, and give corrective prompts for what you cannot fix.
- **Owner's calls:** ask before deciding anything that is the owner's (mastery counts if the schedule forces a change, kit loadouts, any new rule or item idea beyond the spec).
- **Replies:** concise, main point first, brief progress lines during long work. Say honestly what wasn't tested.
