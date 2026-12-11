Roguewood — Claude, Wave 19, new session: the Spectral League's wave a (its spec, then its rules and lane conditions).
Recommended effort: High for E17-L05 and the rules; Medium for the close.

Repository: https://github.com/khoix/Roguewood. You are the coordinator and builder.
- **Your branch:** `claude/roguewood-build`, the single merge path to main. Never push `codex/roguewood-build` or `main`.
- Codex pushes `codex/roguewood-build` and opens no PRs; you review and merge it into yours.

## What changed in Wave 18 (closed 2026-12-10)
- **The Royal League is live and complete:** all 27 items with art, effects and sound; its music; it opens on any two of the House, Neon and Salvage titles.
- **Kits:** every League's kits are built from its own items, Neon and Salvage have title kits, and an unlocked kit can be chosen in other Leagues (KIT-1's carry rules).
- **The Web build:**
  - The League tracks are fetched behind a themed loading screen (MUSIC-LOAD).
  - `tools/web_post.py <export dir>` is the one step after every Web export. The owner's production exporter (khoix.net, outside this repo) calls it; the GitHub preview passes `--label=Beta`.
  - A stale page reloads into the current build (WEB-VER), and Menu > About shows the version and checks for updates (ABOUT-1).
- **The owner's play notes:**
  - pins are always chosen on the Pins view, never a list of pin buttons;
  - the Pins view shows only pins that are up, unless the feature needs others;
  - Spread pays only when both pins fall in one roll;
  - Latest Unlocks show each award's icon.
- Details: docs/AI-HANDOFF.md, "Wave 18 close" and the Wave 18 checklist.

## Begin
1. **Get up to date:** fetch origin. If the owner has merged the "Wave 18 closed" PR, fast-forward `claude/roguewood-build` to main. Otherwise, wait: no next-wave work is pushed before that merge.
2. **Codex:** check `origin/codex/roguewood-build` for commits not in your branch. Review and merge them with a merge commit, then rerun what they touch.
3. **Read:** AGENTS.md; docs/AI-HANDOFF.md ("Read first", "Testing and CI", "Waves and merges", "Wave 19 claims"); docs/ROADMAP.md (the Wave 19 row and "League template"); the design, Roguewood-Game-Plan.md (the Spectral League line, "Phasing, echoes, and limited retriggers; strict event-order clarity"). The repo's state wins over this prompt.
4. **Tools:** Godot 4.5.2 (pinned in `.godot-version`). Run `python3 tools/qa.py doctor`, then `python3 tools/qa.py import`.

## The Wave 19 checklist (in order; the owner may reorder)
1. **W19-1, the owner's phone check carried from Wave 18** (the owner's part): the Royal League end to end, Court Order, the kit list, Spread's wording, the "Beta" label on the preview, the award icons, and a fresh Performance log. Fix what the owner reports as lettered items (W19-1a, …).
2. **W19-2, E17-L05, the Spectral League spec** (High), as E17-L04 did for Royal (docs/handoffs/E17-L04.md). It covers:
   - eight Divisions;
   - The Winter Widow (Charm Freeze), The Hush (Silence) and Wisp (Fading), plus a champion with a compatible two-rule set;
   - lanes and two lane conditions;
   - kits and rewards;
   - the item plan (phasing, echoes, limited retriggers), with initial, boss, championship and mastery unlocks that meet the availability targets;
   - the music from `source/`.

   Register `league.spectral` behind the Neon title, pending. Ask the owner before writing anything the owner must decide: mastery goals, kit loadouts, any new rule.
3. **W19-3, Spectral's rules and lane conditions** (High), as E18-C29 did: the three boss rules and the two lane conditions. The conditions are code-drawn and shown in the Lane view, with mechanics tests and a journey.
4. **W19-4, close Wave 19** (last):
   - merge Codex's branch if it has anything new;
   - run the full local matrix (`python3 tools/qa.py matrix`). If the container lacks the Linux export template, `export` fails there; the owner accepted recording that as not run locally, because CI runs it on every push;
   - write "Wave 19 close", the Wave 20 claims and checklist, and docs/prompts/claude-wave20-session.md (plus Codex's prompt if Codex has work);
   - commit "Wave 19 closed", wait for CI, and open the PR.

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
- **Art:** the owner assigns each piece (Codex, or Nano with you writing the prompts and integrating, ASSET-LEDGER source "Nano"). The Nano window ended 2026-12-10, so ask the owner before assuming who makes Spectral's art.
- **Replies:** concise, main point first. Say honestly what wasn't tested.
