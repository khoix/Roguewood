# Roguewood agent operating rules

Read docs/AI-HANDOFF.md first, then docs/EXECUTION-PLAN.md and the relevant design sections. The design is Roguewood-Game-Plan.md; use repo state over conversation memory. Do not implement future milestones merely because a session has time remaining.

## Owner-directed completion policy

The owner’s merge is approval. Record the agent’s implementation and verification
status only: DONE when that work is complete. Record branch/merge facts separately.
Never leave a completed milestone in REVIEW or “pending owner/user” status solely
for subjective approval. Technical gaps remain explicit limitations or scoped
follow-up work; they do not imply an additional owner approval queue after merge.
This policy supersedes older review-gate wording in plans and historical handoffs.
Codex uses `codex/roguewood-build` across milestones; do not create a new branch
per milestone. Existing milestone branches remain historical delivery references.

## Multi-agent coordination

- Ownership (owner directive, 2026-10-28; re-planned the same day): Codex handles every art component (briefs, identity art, effects, audio, rivals, League themes) plus the asset audit; Claude handles content, rules, League configuration and integration, UI, platforms (E26) and release. The plan to release, by phase and wave, is docs/ROADMAP.md; lanes, split milestones and hand-offs are in docs/AI-HANDOFF.md, "Ownership, lanes and hand-offs".

- Waves (owner directive, 2026-10-28): each wave is a fixed set of claims. The single merge path to main is `claude/roguewood-build`, merged after its "Wave N closed" commit passes CI. Codex pushes `codex/roguewood-build` for integration and opens no PRs to main. See docs/AI-HANDOFF.md, "Waves and merges".
- One coordinator owns docs/AI-HANDOFF.md, integration order, and shared contract changes. Workers own scoped task files and docs/handoffs/<task-id>.md only.
- Coordinator commits/pushes a claim before dispatch: owner, reviewer, dependencies, explicit item scope, exclusive paths, base SHA, and branch.
- E01 establishes <agent_name>/roguewood-build without inventing an agent name. Keep that integration branch across sessions. Worker branches/worktrees derive from a recorded integration SHA; resume their exact names later.
- Never share a mutable worktree or branch between concurrent workers. Coordinate shared schemas, project settings, global scenes, CI, and manifests explicitly.
- Review and integrate finished worker tasks; rerun affected integration checks. No force-pushing over other work. No reassigning stale claims without inspecting remote state and reconciling ownership.

## Completion discipline

Implement only the assigned execution/child. Respect the full-release content and premium visuals; a prototype does not fulfill final art or catalogue requirements. Use bounded batches, stable IDs, and independent content completeness flags.

Verify a change with what it touches (`python3 tools/qa.py batch …`, in parallel, quiet); CI's full run on every push is the gate, and the full local matrix (`qa.py matrix`) is for wave closes or a CI outage (owner, 2026-11-20; docs/AI-HANDOFF.md, "Testing and CI"). Add meaningful unit/integration and targeted E2E coverage with user-visible features. Native game E2E must drive the real game, not just call rule functions. Device feel, visual review, and platform exports need actual evidence. Never report unrun tests as passed or missing assets as finished.

Before stopping: inspect status/diff, validate, commit intended work, push task branch, verify remote SHA, confirm clean status, and update task handoff. Report blockers and exact resume actions. Coordinator updates central state after integration. DONE records completed implementation/verification with durable evidence; owner merge constitutes approval.

E01 provides doctor/import/smoke/export commands in tools/qa.py. E02 supplies unit/content/contract-integration commands; E03 supplies native J01 via e2e --journey J01, with --rendered captures; E04 adds `physics` and J02 (`e2e --journey J02`), which E05 extends with curves, target, mouse, assist controls and resize; E06 adds J03 scoring (`e2e --journey J03`); E07 adds J04 equipment (`e2e --journey J04`) and the ADR 004 `experiment`; E08 adds J05 shop and economy (`e2e --journey J05`); E09 adds J06 Division and rival (`e2e --journey J06`); E10 adds J07 save recovery across real restarts (`e2e --journey J07`, multi-stage) and gives every journey its own save directory; E12 adds J08 motion; E13 makes the production slice the default content (`--content=lab` keeps the fixtures for mechanism journeys), plays it in J06 stage 1 (`e2e --journey J06`, two stages) and adds the seeded strategy simulation (`slice`); E14 adds J09 (`e2e --journey J09`) for seeded campaign, recovery and endless; E15 adds J10 Career unlocks across real restarts (`e2e --journey J10`, three stages) and validates the unlock graph in `content`; E16 adds J11 Clubhouse (`e2e --journey J11`, two stages); E22-L01 makes the eight-Division House League (`--content=house`) the default content, keeps the two-Division slice for its journeys (`--content=slice`), and adds J22L01, the full House League end to end (`e2e --journey J22L01`); E22-L02 makes the Neon League live beside it (`--content=neon`, or chosen on the League Board) and adds J22L02, the full Neon League end to end (`e2e --journey J22L02`); E22-L03 makes the Salvage League live third (`--content=salvage`) and adds J22L03, the full Salvage League end to end (`e2e --journey J22L03`); E24a adds `balance`, the target-and-price budgets on fixed-seed simulations with novice, average and accurate players (`python3 tools/qa.py balance`; content/balance/E24a.json, applied by tools/apply_balance.py); E26-W01 adds the single-threaded Web export and JW01, a headless-Chromium browser journey (`python3 tools/qa.py web`; Node and Playwright required); UI-13 adds the tutorial's practice lane (`--content=tutorial`) and JTUT, Learn to Bowl end to end (`e2e --journey JTUT`); UI-19 adds JSEED, a fresh seed for every real-game run, kept across a restart (`e2e --journey JSEED`, two stages); UI-53 adds JUI53, the hand's Pins view and the card pull (`e2e --journey JUI53`); UI-61 adds JUI61, the hand's Lane view (`e2e --journey JUI61`); DATA-1 adds JDATA, player data exported and imported across real restarts (`e2e --journey JDATA`, three stages; JW01 drives the browser's download and file picker); later journeys remain unimplemented. Never commit screenshots or rendered captures; share new ones with the user at the end of each session. At milestone completion, report the proposed effort level for the next pending milestone. Follow the checkpoint for the active execution. Record engine/platform decisions once and reuse them unless a concrete failing case requires change. Keep gameplay source Git-backed; do not create duplicate external artifact copies of the repository.
