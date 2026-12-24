Roguewood — Claude, Wave 21, new session: the Nature League, readable small text, the intermittent crashes and the Top 10 with and without its server.
Recommended effort: High for the primitives (W21-2), the readable-text setting (W21-4), the rivals and lanes (W21-8), the item rules (W21-9), the run tokens (W21-6), go-live (W21-15), the kits (W21-16) and the crash fix (W21-19); Medium–High for the scores sent later (W21-7), the item batches and the effects; Medium for the crash record (W21-1), the previews (W21-3), the local Top 10 (W21-5), the celebrations, art pack 2 and the close.

Repository: https://github.com/khoix/Roguewood.
- **Your branch:** your thread's own, cut from main after the "Wave 20 closed" merge. Never push `main` or `codex/roguewood-build`.
- The wave's four parts may run side by side in their own threads. Inside a part, one item, one PR, merged by the owner before the next.

## What changed in Wave 20 (closed 2026-12-24)
- **The Foundry League is live and complete:** 36 items with art, effects and sound, 20 celebrations, the Foundry and Forge Kits, High Stakes targets, committed builds that win. New physics: mass, splitting and blasts.
- **League access** (LEAGUE-ACCESS): Royal on one title or Division 8 in two Leagues, Spectral on two titles, Foundry on three, Nature on four. League shops offer only items from the Leagues a Career has opened.
- **High Stakes** at the Division 3 and 6 features; **run codes, Try Seed and three Top 10 boards**, served by `server/`; a run's end asks for initials.
- **The Endless Tour and Around The World**, from Astra's branch; **Last Man Standing and Pattern Recognition** in Puzzle Challenge.
- **A seed run is saved** and can be continued (SEED-SAVE). One menu everywhere (UI-97). The Clubhouse's tabs are Lanes, Top 10, Binder, Trophies and Goals; the Goals page is ribbon cards.
- **The GitHub preview has a PIN screen** (WEB-PIN); production has none. Never write the PIN down.
- **The capitals rule** has two checks that stop a slip (AGENTS.md).
- Details: docs/AI-HANDOFF.md, "Wave 20 close" and the Wave 20 checklist.

## Begin
1. **Get up to date:** fetch origin. If the "Wave 20 closed" PR has merged, bring your branch up to main. Otherwise wait: no Wave 21 code is pushed before that merge.
2. **Read:** AGENTS.md; docs/AI-HANDOFF.md ("Read first", "Testing and CI", "Waves and merges", "Wave 21 claims"); then your part's own papers:
   - Nature: docs/handoffs/E17-L07.md (the spec, the owner's decisions, the figures, the build order), docs/LEAGUE-CHECKLIST.md, docs/art/briefs/NATURE-NANO-prompts.md;
   - small text: https://claude.ai/artifact/WM1xXGoYmqwQCmP5kC5aGe (the research and the owner's decision);
   - crashes: "What is known about the crashes" in the claims; docs/handoffs/SEED-SAVE.md, PERF-1.md, PERF-2.md and PERF-8.md; `src/platform/graphics.gd`; `tools/author_loader.py`.
   - Top 10: docs/handoffs/ASTRA-TOP10.md, TOP10-HOST.md, TOP10-PROMPT.md, TOP10-TOUR.md and TOP10-TAB.md; server/README.md; `src/platform/score_service.gd`.
   The repo's state wins over this prompt.
3. **Tools:** Godot 4.5.2 (pinned in `.godot-version`; checksums in tools/godot-downloads.sha512). Run `python3 tools/qa.py doctor`, then `python3 tools/qa.py import`.

## The Wave 21 checklist (in order; the owner may reorder)
The items, W21-1 to W21-21, are in docs/AI-HANDOFF.md, "Wave 21 claims". In short:
1. W21-1, a crash record that is always on, first, so it gathers evidence while the rest is built.
2. W21-2, Nature's primitives: honey, regrowth and vines, with every other League's digest unchanged.
3. W21-3 and W21-4, the readable-text setting: previews for the owner first, then one switch, off by default; off is today's look exactly.
4. W21-5 to W21-7, the Top 10: kept on the device where the shared board cannot be used; signed run tokens that expire after two minutes (the owner's decisions are in the claims); then a score made while the server is out of reach, sent when it answers again, and never twice.
5. W21-8 to W21-18, Nature's rivals and lanes, rules, 31 items in four batches, celebrations, go-live, kits, art pack 2, effects and sound.
6. W21-19, the crashes' cause and fix, as soon as there is evidence, whatever number the wave is at.
7. W21-20, the owner's phone check; W21-21, close Wave 21 (the full local matrix, "Wave 21 close", the next wave's claims and session prompt).
- **docs/LEAGUE-CHECKLIST.md sections this wave covers:** §2 to §11b for Nature (§0, §1 and §3 are done). The claims' coverage line names each section's item.

## Standing rules (owner)
- **The checklist framework** ("Waves and merges"): items are numbered in order of execution and work added mid-wave is lettered; record CI runs, PRs and merges in docs/AI-HANDOFF.md; keep the "Wave 21 gaps" list and never delete a gap; after every task, report the open items in order, the next one's proposed effort and the owner's calls.
- **PRs:** once CI passes on an item, open its PR to main without asking.
- **Verification:**
  - Run `python3 tools/qa.py batch --workers 3 <items>` with what a change touches (`J…:rendered` for rendered runs), `qa.py import` after adding scripts, and never two batches at once.
  - Mutation-check new rules. Tune by measurement, never by the spec's number.
  - CI ("Bootstrap") is the gate. A push cancels a running CI on the branch. Docs-only pushes skip CI.
- **Native journeys** drive the real game. Never report unrun tests as passed.
- **Style and capitals:** every screen a change adds or alters is themed and checked in rendered captures at portrait and landscape; the owner sees a preview before a visual change is committed; every shown text starts with a capital.
- **No hidden buttons:** ask the player at the moment a thing matters.
- **Bees and honey are supplemental** to Nature, never its lead.
- **Git:** no empty commits, never force-push, no model IDs in the repo. Never commit screenshots, captures or probe scripts; send captures to the owner.
- **Art:** Nano, with you writing the prompts and integrating. Review every image at full size and give corrective prompts for what you cannot fix.
- **Owner's calls:** kit loadouts, mastery counts if the schedule forces a change, and any rule or item idea beyond the spec.
- **Replies:** concise, main point first. Say honestly what wasn't tested, a phone above all.
