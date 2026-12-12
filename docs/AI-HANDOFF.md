# Roguewood — agent checkpoint

Updated: 2026-12-01. Current state only; everything older is in docs/AI-HANDOFF-HISTORY.md (moved verbatim by QA-6, owner 2026-11-20, so this file stays under about 200 lines). E01–E16 DONE and merged; E17–E22 IN_PROGRESS; E23–E29 NOT_STARTED. Waves 1–15 are closed (**Wave 15 closed** 2026-12-01 on the full local matrix; its merges are PRs #69–#74, latest main `5bb073d`, then this wave's closing PR). **Wave 16 is open** ("Wave 16 claims" below). The plan to release is docs/ROADMAP.md. Provisional decisions: the E07 equipment model, E08 prices, targets (E24). Device gates (E05, E12, E13) and E26 need phone hardware.

## Read first

1. ../AGENTS.md
2. This file; "Testing and CI" below says how to verify a change.
3. EXECUTION-PLAN.md (assigned execution only after overview)
4. ../Roguewood-Game-Plan.md (relevant sections)
5. handoffs/<assigned-task-id>.md when it exists. Older checkpoint entries: AI-HANDOFF-HISTORY.md (read only when you need a past decision or result).

## Testing and CI (QA-1…QA-10, owner 2026-11-20 and 2026-12-05)
The owner asked for tests that take less time and fewer tokens. For both agents:
- **qa.py is quiet.** A pass prints one `PASS … in N s` line; a failure prints its error lines and the last 40 lines, and names the full log. Every engine run's full output is in a log (the journey's own, or `artifacts/qa/`). `--verbose` or `QA_VERBOSE=1` prints everything (CI sets it).
- **Run what a change touches, in parallel:** `python3 tools/qa.py batch unit content J05 J06:rendered` (three at a time; one line each; failures' tails at the end; results in `artifacts/qa/batch/`).
  - Logic, rules or content: `unit`, `integration`, `content`, and the headless journeys that play it (BAL-1 missed `integration` once; CI #538 caught it).
  - A screen or art: those journeys headless and rendered (`Jxx:rendered`), and look at their captures.
  - Docs only: nothing.
- **CI is the full gate.** Every push runs the whole list (`linux-bootstrap (game)`, `(art 1/2)` and `(art 2/2)`); a pull request shows its head commit's push checks. The full local matrix is no longer run before every PR. Run it (`python3 tools/qa.py matrix`, CI's own list, or `--shard game|art`; `--list` prints it) for a wave close, when CI is down, or when a change could reach everything.
- **CI's test list is `tools/ci_suites.yml` (QA-10), not the workflow.** To add a journey to CI, add its two lines (headless, and `xvfb-run -a … --rendered`) to its suite there, or a new suite with a name and `shard: game` or `art`. Every command must stand alone: each job runs its share three at a time in any order, and an art suite's commands are dealt across both art jobs.
- **CI:**
  - one run per commit (no `pull_request` trigger);
  - a newer push to a branch cancels its older run (never on main);
  - a push of only docs or Markdown runs nothing;
  - package installs are capped and retried (`tools/ci_retry.sh`), so a mirror outage fails in minutes.
  - code that already passed is not tested again (QA-10, `tools/ci_already_passed.py`): a PR's merge into main, or the same commit pushed to a second branch, shows skipped shards and a notice naming the run that passed;
  - three jobs (game, art 1/2, art 2/2), each running three commands at a time; every command's log is in the job's `journeys-*` artifact (`artifacts/qa/matrix/`), and a failure's is printed at the end of the test step.
- **Rendered journeys draw only the frames a capture waits for** (plus every 30th), through `src/platform/qa_render.gd` (the `QaRender` autoload, inert in the game). The logic still runs every frame, and `_draw()` errors still surface. `--draw=all` draws every frame. Verified identical captures before it became the default; see handoffs/QA.md.
- **The slice strategy simulation** runs 50 seeded games per strategy by default (it only has to run); `python3 tools/qa.py slice --runs 400` regenerates ADR 008's balance report.
- **Tokens:** read logs and captures only when a check fails or a visual needs judging; use one long background wait, not repeated check-ins.

## Current state
- **Integration:** the owner merges `claude/roguewood-build` into main by PR. Claude restarts or fast-forwards it from main after each merge. Codex pushes `codex/roguewood-build` and opens no PRs.
- **Merged:** PRs #51 (main `5f4df32`), #52 (`4c54786`), #53 (`b78b7c2`), #54 (`2605a3b`), #55 (`6536427`) #56 (`6204f4c`), #57 (`7f5f45f`), #58 (`90ed9d3`), #59 (`14a1652`), #60 (`a8622be`), #61 (`388c7bc`), #62 (`e82f0d0`), #63 (`0eaa9fb`), #64 (`4847f85`) and #65 (`3b86e26`), 2026-11-20/24.
- **For the next PR** (merged into `claude/roguewood-build` after #51): QA-1…QA-8, the testing changes above. Full local matrix: 28 min (was 64). CI #533 PASS: game 21 min, art 31 min (were 44–60 and 60–77).
- **UI-32 DONE** (handoffs/UI-32.md; the owner's play notes, 2026-11-20): the shop's **Inventory** (Charms in a drag-to-reorder row on top, the other items below, tap to review or sell) and the payout and rack as a themed slip (payout rows and total; the rack as a triangle of pin art; reserves; Charms and Deck chips). Checks: `unit`, `content` and all 73 shop journeys headless; J05, J06, JTUT, JAVC04B, J03C07–C10 and J11 rendered: PASS.
- **BAL-1 DONE** (handoffs/BAL-1.md; agreed with the owner, 2026-11-20): a release inside the ring adds 10 Value; sweet and perfect add +1 and +2 Mult on top (a plain strike 560 / 600 / 750 / 900). The simulation moves 0–5 points of League wins and 4–9 of Division 1 clears; the targets stay. New fixed values: J03 600/260/70, J05 match 2 25920.
- **UI-33 DONE** (handoffs/UI-33.md; the owner's play notes, 2026-11-20): the ball's finger holes face the bowler, and ivory roll spots mark the rolling circle and the sides, so the held spin and the roll and hook down the lane read. Visual only; physics unchanged.
- **PR #52 merged** (owner, 2026-11-20; main `4c54786`): UI-32, BAL-1, UI-33 and QA-1…QA-8.
- **UI-33b DONE** (handoffs/UI-33.md, follow-up; the owner's play notes after PR #52): the Spare Ball's stripe was fixed to the world, Echo's rings were symmetric about the spin axis, and Laser's line was too thin to see turn. All three now turn visibly with the ball. J02 (rendered) turns every catalogue ball about both axes and requires its own surface to change.
- **PR #53 merged** (owner, 2026-11-20; main `b78b7c2`): UI-33b.
- **UI-34 DONE** (handoffs/UI-34.md; the owner's play notes after PR #53): a tapped Inventory item shows its full rules (effect, tradeoff, modification), with no "sells for $" line; a long press lifts a Charm into a card that follows the finger to its new slot (replacing Godot's drag and drop, which showed nothing moving on a phone).
- **PR #54 merged** (owner, 2026-11-20; main `2605a3b`): UI-34.
- **UI-35 DONE** (handoffs/UI-35.md; the owner's play notes): one scrim (`UiTheme.SCRIM`) behind every overlay; the shop's dim sits under the topmost sheet, so an item over the Inventory darkens it; a tap outside closes only the top sheet.
- **PR #55 merged** (owner, 2026-11-20; main `6536427`): UI-35.
- **UI-36 DONE** (handoffs/UI-36.md; the owner's play notes): the web loader lagged on phones and its knockdown rarely showed. Its spin, bob and roll are now CSS (the browser keeps them playing while the game starts); it still follows the real progress (a roll-and-knock loop is only a fallback for an unknown total); and when the engine removes its overlay, the knockdown plays out and the overlay fades over about a second. JW01 checks all three. Not tested on a real phone.
- **PR #56 merged** (owner, 2026-11-21; main `6204f4c`): UI-36 at `f6c07ff`. Its correction (`dbc665e`: the loader always follows real progress, since the engine takes file sizes from the export) landed after the merge and goes in the next PR.
- **UI-37 DONE** (handoffs/UI-37.md; the owner's question): the League records and the trophy shelf list only the Leagues the League Board offers, so the provisional House Campaign (off the board since UI-16) no longer shows in the game. Beside the test slice it is still offered and listed.
- **PR #57 merged** (owner, 2026-11-21; main `7f5f45f`): UI-37 and UI-36's corrected cause.
- **UI-38 DONE** (handoffs/UI-38.md; the owner's play notes): on desktop the loader's pin fell as soon as the download reached 100%, while the ball was still rolling. The pin now falls when the ball reaches it (and in the fallback loop and the finale). JW01 checks it.
- **UI-38b DONE** (handoffs/UI-38.md; the owner's play notes): on the award screen, while the last award shows (the last goal, or the last trophy with no goals, or the summary after Skip), the sound effects ease down over 5 s to half the awards music's volume; sounds already playing follow. Without the awards track they stay as they are. J06 checks it.
- **PR #58 merged** (owner, 2026-11-21; main `90ed9d3`): UI-38 and UI-38b.
- **PERF-1 DONE** (handoffs/PERF-1.md; the owner's play notes and direction): a **Graphics** page (match and Clubhouse menus, saved on the device): Resolution (Low ≤2× density / Normal / High +2× lane anti-aliasing), Texture Detail (Low 512 px copies / Normal / High smoothed mipmaps), and a Performance Log (frames over 150 ms and lost contexts, with Copy). A lost WebGL context shows a Tap to Reload screen instead of the alert. Low textures: a House match 142 → 77 MB GPU. Defaults change nothing. Not tried on a phone.
- **PR #59 merged** (owner, 2026-11-21; main `14a1652`): PERF-1.
- **PERF-1b DONE** (handoffs/PERF-1.md, follow-up; the owner's report that Low or High textures dropped a phone under 20 fps): the art sweep reloaded every full-size original each pass. It now skips art already at its level, follows only art nodes, caches shader samplers and makes one copy a frame: 0.03 ms a frame. J11 holds it to a budget.
- **UI-39 DONE** (handoffs/UI-39.md; the owner's request): How to Play's **Practice**: the House Ball and ten Wood pins, no shop, rules, cards or Charms; endless ten-frame games scored as normal (Next Game; best game on the bar); nothing counts. Throw Settings' Practice toggle is gone (a test fixture, `use_practice()`, keeps E09's target-free Division for journeys). Frame context `match_frame` 1–10.
- **PR #60 merged** (owner, 2026-11-21; main `a8622be`): PERF-1b and UI-39.
- **Codex integrated** (2026-11-23; `codex/roguewood-build` at `e1cae49`, merged into `claude/roguewood-build` with a merge commit; reviewed against the session's write rules: league_theme.gd changes only UI-A6's pin-deck hook, catalogue.json only its items' `assets` slots and completeness flags, qa.py, run_tests.gd and the workflow add-only):
  - **AV-N4 DONE** (handoffs/AV-N4.md): art, effects and sounds for Trade-In, Specialist Shelf, Comet Ball, Metronome and Steady Hand, and the Controlled Curve ribbon; JAVN4, JAVN4R, JAVN4C, JAVN4BC.
  - **AV-N5 DONE** (handoffs/AV-N5.md): Compass Pin, Split Pattern, Dry Run, Long Game and Second Chance, and the Both Halves and Rebound Rescue ribbons; JAVN5, JAVN5R, JAVN5C, JAVN5BC. All 28 Neon items now have final art.
  - **UI-A6 DONE** (handoffs/UI-A6.md): each League manifest names its pin-deck finish (`pin_deck`); House has its own; Neon's is unchanged; a League without one keeps plain walls. JUIA6 (the full House League).
  - **AV-FIX1 DONE** (handoffs/AV-FIX1.md): Spare Jar's glass repainted with transparency; the card guard has no exceptions left. JAVFIX1B, JAVFIX1BB, JAVFIX1S, JAVFIX1SB.
  - **Comet Ball** (`b5338c9`): its markings are painted in the mesh's own space, so they turn with the ball through roll and spin.
  - **E12 motion review repaired** (`e1cae49`, handoffs/E12.md): it had failed on most Codex pushes since 2026-11-16 with "Missing portrait-full/reveal.png". UI-16 removed the inspector's reveal preview; tools/capture_motion.py still required its capture. It now requires the seven current captures per mode; J08's assertions are unchanged. Codex reports `ROGUEWOOD_E12_MATRIX_OK` locally, and the E12 motion review passes in CI on `e1cae49` (run 45170994021).
  - **Checks** (merged tree): `unit`, `content`, `integration`, `web`; J02 (both modes), J03C18, J03C19, J11, J11ART (rendered), J22L01, J22L02, JAVN4 (both modes), JAVN5, JUIA6 and JAVFIX1B: 17 of 17 PASS. CI Bootstrap #564 on `3dcd75a` PASS (game and art, which runs every AV-N4, AV-N5, UI-A6 and AV-FIX1 journey); E11 still review PASS.
- **Codex integrated** (2026-11-24; `codex/roguewood-build` at `b59ae54`, merged with a merge commit; within its write rules: the workflow and qa.py add-only, its own celebration script, tests and docs): UI-A9-H polish. The delivery story's ball stays clear of its caption, and a boss story with no rival name reads "RIVAL". JUIA9HV checks the live House manifest's triggers. UI-A9-H stays IN_PROGRESS in Codex's handoff (sting audition). Checks: `unit`, `content`, JUIA9HV (both modes), JUIA9HB, JUIA9H (rendered), J22L01: 7 of 7 PASS.
- **Reassigned to Claude** (owner, 2026-11-24, while Codex is out until Sunday): UI-A9-N (the Neon celebrations, from Wave 15) and AV-UI1 (the button sounds). Owner's choices: Neon goes live at once, with sound; the owner reviews in play.
- **UI-A9-N DONE** (handoffs/UI-A9-N.md): 18 Neon celebrations drawn in code (5 strikes, 5 spares, 2 endings per rival, the champion's with a gold flourish) and three synth stings, live in the Neon manifest (`celebrations_complete`). The preview's three are kept. JUIA9N (all 18 scenes, both modes) and JUIA9NB (the full Neon League's boss wins and strikes, both modes) are in CI's art shard. Not tried on a phone; the stings were not listened to.
- **UI-50 DONE** (handoffs/UI-50.md; owner's play notes): the frame review's Charm notes share one centred row, which scrolls sideways inside the panel when they overflow. Its edges show which side has more, and the rack does not move. Codex's two note scripts each changed one line, to use `ScorePanel.add_note`.
- **AV-UI1 DONE** (handoffs/AV-UI1.md): the final button sounds (House wood and brass at the same paths) and Neon's synth clicks, played during a Neon match. They are levelled to the provisional set's loudness. Not listened to.
- **House stings:** the owner asked Claude to pick one of Codex's "three candidates". They are one sting each for strike, spare and boss, already live since UI-A9-H went live, so there was nothing to choose between. The owner reviews them in play.
- **Codex's queue:** UI-A9-H (House celebrations; live since 2026-11-24 at the owner's word, polish and the sting audition remain; brief docs/prompts/codex-wave14-ui-a9.md), AV-UI1 is now Claude's (see above). **Checkpoint `cec80a1`** (2026-11-23, IN_PROGRESS; handoffs/UI-A9-H.md on Codex's branch): 20 celebration candidates, three sting candidates and native review journeys (JUIA9H, JUIA9HR, JUIA9HB). The live manifest stays off. Codex stopped at a 20-minute deadline, with the full-frame benchmark timed out. CI on `cec80a1`: Bootstrap, E11 and E12 PASS. It is not integrated: next come visual and audio review, then performance and Web checks before activation.
- **PERF-2 DONE** (handoffs/PERF-2.md; the owner's PERF-1 phone log): GPU memory climbed to 385 MB at Low and the page then reloaded, most likely ended for memory. Low's copy cache never let go, and full-size sheets stayed loaded beside their copies (rival portraits, scripted views, the Sell list). Now copies live while drawn plus 24 MB of recent ones; portraits and reaction frames are held weakly; the sweep follows scripted `texture` and `identity` and stops after 8 ms a frame. The log keeps 200 entries, groups a run of long frames into one line, and notes CPU time and draw calls. House League at Low: textures 213 → 165 MB, copies steady at about 110 (were 223 and climbing). Codex's follow-up: the Neon presentations and the House backdrop keep icons in variables. Not tried on a phone.
- **PR #61 merged** (owner, 2026-11-23; main `388c7bc`): Codex's AV-N4, AV-N5, UI-A6, AV-FIX1, the Comet fix and the E12 repair; PERF-2.
- **DONE (owner's play notes, 2026-11-23; Claude, Wave 14, one PR; handoffs/UI-40.md to UI-43.md):**
  - **UI-40:** League's End loses Kept, Goals and "Rule in force"; the award page gains a Kept section (unlocks); "Career progress kept" becomes a bar of rivals defeated (owner: "just like the existing text").
  - **UI-41:** Talk the Talk's Sweet & Perfect matches BAL-1 (Clean +10 Value; Sweet and Perfect add +1 and +2 Mult on top).
  - **UI-42:** the League Record says "runs", not "attempts".
  - **UI-43:** no wall of text under the ball. The aim hint is one line in a pill just above the cards and stays until the player touches the ball; the rule, the lane, tactics and alerts are brief toasts above it, one at a time, at the start of every aim (owner). The stack never rises above the ball's lower edge and keeps clear of the assist panel; nothing shows while the ball is held or rolls. A ball a rule forbids is dimmed in the hand. The status text is unchanged.
  - **Checks:** see each handoff (J02, J03C05, J06, J10, J11, J22L01, J22L02, JTUT and others, headless and rendered).
- **UI-44 DONE** (handoffs/UI-44.md; owner: "Make the kept and goal sections thematically appropriate for this page"): the award page shows "New in the Shop" under a gold banner, as framed tiles with item art, plus tickets for a new League or kit. Goals are velvet award cards under their own banner. The repeated first-clear and title text is gone (the shelf shows those). Codex follow-up: kit and League art for the tickets. **UI-45** (owner): New in the Shop is a bordered panel with one sideways-scrolling row, under a gold rule below the shelf.
- **PR #64 merged** (owner, 2026-11-24; main `4847f85`): UI-A9-H live (the House celebrations) and UI-47.
- **PR #65 merged** (owner, 2026-11-24; main `3b86e26`): PERF-3 and UI-48.
- **PR #66 merged** (owner, 2026-11-24; main `4f6938f`): UI-49 (revised), PERF-4, Codex's UI-A9-H polish, UI-A9-N (the Neon celebrations, live) and AV-UI1 (the final button sounds). CI Bootstrap #593 PASS on `116fdef`.
- **PR #67 merged** (owner, 2026-11-24; main `4d7c23a`): UI-50. CI Bootstrap #595 PASS on `e0a9fad`.
- **PR #68 merged** (owner, 2026-11-24; main `aff4df3`, published to Pages 22:11 UTC): PACK-A. CI Bootstrap #597 PASS on `1d7c194`.
- **PR #69 merged** (owner, 2026-11-25; main `21fe95b`): Wave 14 closed (full matrix 296 of 296), the Wave 15 claims, Codex's Wave 15 brief.
- **PR #73 merged** (owner, 2026-11-30; main `9b7da06`): UI-52, PROX-1 (E17-L03b, E18-C21, Spread's placement), Codex's E21-R08/R09, Salvage's code-drawn theme (UI-A9-S, music, UI-A8-S). Fast-forwarded into `claude/roguewood-build`.
- **Codex integrated** (2026-11-30, `codex/roguewood-build` at `8100280`): E21-R10 Scrapjack and Scrapjack, Salvage Champion (sheets, plaques, J21R10/J21R10C/J21R10SJ in the art shard). Local: unit, content, all three journeys headless and rendered, and JUIA9S rendered (Scrapjack's celebrations now show his portrait) PASS. Codex's next: E22-L03-ART.
- **PR #72 merged** (owner, 2026-11-25): UI-A8c (the House moon's arch). CI Bootstrap on `9a22add` PASS; main `73adfe1`, fast-forwarded into `claude/roguewood-build`.
- **PR #71 merged** (owner, 2026-11-25): UI-A8b (the alley's shoulders, the pin deck's flicker). CI Bootstrap on `d71dbb5` PASS; main `5670404`, fast-forwarded into `claude/roguewood-build`.
- **PR #70 merged** (owner, 2026-11-25): UI-A8 (the League backdrops and the alley), UI-51 (the pin placement sheet), the roadmap update. CI Bootstrap #601 and #602 PASS.
- **PACK-1 proposed** (docs/ideas/PACK-1.md; owner's request, not started): League asset packs fetched at New Run, after Web image compression (PACK-A). The owner approved PACK-A and moved it to Claude (2026-11-24); PACK-B awaits a decision.
- **PACK-A DONE** (handoffs/PACK-A.md): painted art imports as lossy WebP 0.9 (`tools/web_textures.py`), and the Web export leaves out never-loaded art. The Web `index.pck` went from 124.7 to 46.4 MB (download ~163 → ~85 MB). `qa.py web` enforces a 55 MB budget, and `qa.py content` checks the import rule. The review captures show no visible change at phone size.
- **PERF-4 DONE** (handoffs/PERF-4.md; the owner's log on PERF-3's build): the per-aim hitch remained. The log now names timed steps, which showed the hand building a 1983 px fixture illustration for every card dealt; it is built only for items without art. The run's cards and Charms keep their art loaded. Desktop: new-aim long frames 10 → 1 over four Divisions. Follow-ups: shop openings (full-size art); the phone's draw-call and roll-time memory spikes.
- **UI-49 DONE** (handoffs/UI-49.md; owner's play notes; revised the same day at the owner's word): the frame review's layout is as before. The Charm notes above the rack are lifted 10 px in portrait, clear of the back row's ring. The counters keep a fixed width, so the rack holds its place. The first version's taller rack area and half-row split, which shrank the tally log, are reverted.
- **UI-48 DONE** (owner's question, 2026-11-24): Late Rally's tradeoff said it "does nothing in Practice, which has no target", a leftover from E09's target-free Practice setting, which UI-39 removed (today's Practice has no Charms). It now reads "Needs a bad first frame to pay." Checks: content, unit, integration.
- **PERF-3 DONE** (handoffs/PERF-3.md; the owner's phone log of 2026-11-23): a 250–470 ms frame at almost every new aim. `_new_roll` rebuilds the lane per roll (kept), and its dressing wrote a new mural `Shader` (recompiled every aim), new materials and meshes each time. They are now made once per session (desktop `lane.setup` 50 → 13 ms). The log no longer counts time away, and shows script and render time instead of the misleading engine sample. Follow-ups: first-time card art loads; Codex's d04 overlay shaders.
- **UI-47 DONE** (handoffs/UI-47.md; owner): a tap on a Charm (or the kit) in the match's rail opens a quick view beside it (name, rarity and kind, its rules); another Charm switches, the same or any tap closes, a throw or 6 s closes; the rail never throws or moves the target. J22L01 checks it by real taps.
- **PR #63 merged** (owner, 2026-11-24; main `0eaa9fb`): PERF-2c.
- **UI-A9-H live** (owner, 2026-11-24: "If there are viable strike/spare/etc animations from Codex now, you can enable that feature"):
  - **Integrated:** `codex/roguewood-build` at `e8223a6` (merge commit; Codex's scope only: alley-screen art, its tests, add-only qa.py and CI).
  - **Reviewed:** rendered all twenty scenes (JUIA9H) and judged them viable (each its own gag, legible text, the right portraits).
  - **Switched on:** the House manifest lists them (5 strikes, 5 spares, 2 per rival), the three stings, and `celebrations_complete`.
  - **Journeys:** slice_journey waits for Division Result after a boss celebration, as a player does; Codex's JUIA9HB counts only boss scenes now that strikes play too.
  - **Checks:** J22L01 checks that real strikes and the champion's defeat play the manifest's scenes.
  - **Not done:** the stings have not been listened to (no audio here or in Codex's sessions); no phone. UI-A9-H stays Codex's to close, including its art polish.
- **PR #62 merged** (owner, 2026-11-24; main `e82f0d0`): UI-40 to UI-46 and PERF-2b.
- **PERF-2c DONE** (handoffs/PERF-2.md; owner: "Just move the perf stats to the bottom right"): the readout sits right-aligned in the bottom-right corner, clear of the rounded corner.
- **UI-46 DONE** (handoffs/UI-46.md; owner): the slow fade to the Clubhouse plays only from League's End (the result sheet) and after the awards; the match menu's Clubhouse and the tutorial's end go there at once.
- **PERF-2b DONE** (handoffs/PERF-2.md; owner: the top of the screen is blurred, the readout unreadable): iOS 26 blurs the band below the status bar in an installed web app; the readout moved to the bottom-left corner. To confirm on the phone: whether the band also softens the match's top bar.
- **Waiting on the owner:** a second phone log with PERF-2 (Graphics → Low and Low, Performance Log on, then Copy Log). Its lines now say whether long frames are CPU or GPU, and it covers a whole session.
- **Follow-up:** the Splitter Ball (E17-D01, not in the game) unlocks on the first House Campaign title, which players can no longer reach (UI-16); it needs another unlock when it lands.

## Decisions and invariants

Title Roguewood; no subtitle. Premium dynamic pixel artwork is mandatory. Behind-ball perspective; hold/spin/flick with curved roll. Named rivals set visible score/rule challenges, never simulated opponent turns. Career persists unlocks and records; Leagues contain eight Divisions. The full catalogue and six themes are release scope, not prototype scope.

Godot 4.5.2 stable / GDScript / Compatibility renderer pinned for bootstrap in decisions/001-foundation.md. E04 physics: Jolt at 120 Hz, a fresh World3D per roll, regulation lane and pins, a gutter-void rule and impulse-based attribution, per decisions/002-throw-lab-physics.md. Primary iOS 16+/iPhone 13 Pro class; secondary Android 10+ and Windows 11; Linux x86-64 development/CI. Device testing remains outstanding. Same-build physics repeatability is shown on x86-64 Linux (E04); device feel, hook, the final deck-loop decision (ADR 004 is provisional; E13 playtest decides), item definitions/values/unlocks and visual target remain later decisions. Resolve through assigned executions; do not repeatedly redesign settled decisions.

## Execution ledger

All NOT_STARTED tasks are dependency-ineligible until their prerequisites are accepted. Batch family status aggregates child statuses; only the coordinator updates this table.

| Family | State | Owner | Worker branch | Evidence / blocker |
|---|---|---|---|---|
| E01 — Architecture and project bootstrap | DONE | Codex | codex/roguewood-build | f50f916; CI 40230415594 PASS; E01 handoff |
| E02 — Headless rules and content contracts | DONE | Codex | codex/roguewood-build | cdb4859; CI40245188289 PASS; E02 handoff |
| E03 — Application shell and E2E harness | DONE | Codex | codex/roguewood-build | 78b1740; CI40256553911 PASS; E03 handoff |
| E04 — Straight throw and pin collision lab | DONE | Claude | claude/roguewood-build → main (PR #2) | 44bbd7e; CI 40262418442 PASS; owner merge |
| E05 — Spin, curve, and mobile gesture feel | DONE (device gate open) | Claude | main (PR #3) | 0ad08c2; CI 40324357857 PASS; owner merge; real-phone trials NOT RUN |
| E06 — Frame scoring and readable resolution | DONE | Claude | main (PR #3) | b325c56; CI 40375789785 PASS; owner merge |
| E07 — Deck draw and cycle experiment | DONE (decision provisional) | Claude | main (PR #5) | bec3341; owner merge; CI 40435623701 PASS (run on `e1c8f9b`, which adds only the checkpoint; artifact `journeys` 12704037055); J04 and experiment output identical to local; ADR 004 provisional; E07 handoff |
| E08 — Shop and match economy | DONE (prices provisional) | Claude | main (PR #6) | 7b57919; owner merge; CI 40442532881 PASS; ADR 005 provisional; E08 handoff |
| E09 — Single Division loop and rival | DONE (targets provisional) | Claude | main (PR #7) | fcea7f3; CI 40451844709 PASS; ADR 006 provisional; E09 handoff |
| E10 — Attempt saves and recovery | DONE | Claude | main (PR #9) | 8e4edd5; CI 40460928513 PASS; ADR 007; E10 handoff |
| E11 — Art bible and representative still scene | DONE | Codex | main (PR #4) | 2882483; E11 CI 40428621822 PASS; owner approval by merge (confirmed 2026-10-27) |
| E12 — Representative motion and visual review | DONE | Codex | main (PR #8) | Implementation 90f5690; handoff 046d109; CI 40444945503 + 40444945245 PASS; merged by PR #8 (main 9225f7c) |
| E13 — Vertical-slice integration | DONE (device play session blocked) | Claude | main (PR #9) | 98cc2aa (with 5aac9d2, aea54e0); CI 40524506207 PASS; ADR 008; E13 handoff |
| E14 — Seeded eight-Division progression | DONE | Codex | codex/roguewood-build | 71b2bd2; local unit/content/integration/physics, J01/J06/J07 and native J09 headless/rendered PASS; handoffs/E14.md |
| E15 — Career persistence and unlock graph | DONE | Claude | main (PR #10) | 2cdedb1 (+ 8c19905); local suites and J01–J10 headless/rendered PASS; CI 40577363221 and 40581437392 PASS; ADR 010; E15 handoff |
| E16 — Clubhouse and collection UI | DONE (core and E16-ART) | Claude core · Codex E16-ART | claude/roguewood-build · codex/roguewood-build | Core b01fb4d; CI 40616441249 PASS; J11; handoffs/E16.md (Art hand-off) |
| E17 — Catalogue and unlock authoring batches | IN_PROGRESS (D01–D09 and L01 DONE; D01-ART to D04-ART DONE) | Claude definitions · Codex visual briefs | claude/roguewood-build · codex/roguewood-build | Split per batch; see Ownership |
| E18 — Content mechanics batches | IN_PROGRESS (C01–C16 DONE) | Claude | claude/roguewood-build | C01: six D02 Charms; C02: transform primitive, Glass Pin and Glass Cutter; C03: five primitives, Crown Pin and the last five D02 Charms; C04: eight modifications; C05: House rules, lanes, two-rule champions; C06: tactical primitives and three cards; C07: shop upgrades and six House upgrades; C08–C10: 18 House items (DC-H1…H3); handoffs/E18-Cxx.md |
| E19 — Final item artwork batches | IN_PROGRESS (A01–A16 and AV-C03 DONE) | Codex | codex/roguewood-build | E13-S01, E17-D01 and E17-D02 identities; artwork set on the seven C01/C02 Charms and Glass Pin; C03 flags (A17) and D03 identities (A18) in Wave 5 |
| E20 — Ability effects and audio batches | IN_PROGRESS (V01–V08, the House AV batches and AV-T01 DONE) | Codex | codex/roguewood-build | E13-S01's 23 abilities; V08: the eight C01/C02 items; C03's six in Wave 5 (V09) |
| E21 — Rival presentation batches | IN_PROGRESS (R01, R02 DONE) | Codex | codex/roguewood-build | Later rivals after E17 defines them |
| E22 — League theme integration batches | IN_PROGRESS (L01 House and L02 Neon live; Neon theme pending) | Claude configuration and integration · Codex theme art | claude/roguewood-build · codex/roguewood-build | One League per roadmap step (docs/ROADMAP.md); L01 House in Waves 6–8 |
| E23 — Starting kits, mastery, difficulty, and endless | NOT_STARTED | Claude · Codex E23-ART | claude/roguewood-build · codex/roguewood-build | Kits per League bundle; tiers, medals and endless in Phase 4 |
| E24 — Economy and procedural balance study | NOT_STARTED | Claude | claude/roguewood-build | See Ownership |
| E25 — Onboarding and accessibility completion | NOT_STARTED | Claude core · Codex E25-ART | claude/roguewood-build · codex/roguewood-build | Split; see Ownership |
| E26 — Platform packaging and performance | NOT_STARTED (BLOCKED: hardware) | Claude · Codex art-budget fixes | claude/roguewood-build | Phase 5; needs phones and toolchains (owner decision in docs/ROADMAP.md) |
| E27 — Content and asset completeness audit | NOT_STARTED | Claude content audit · Codex asset audit | claude/roguewood-build · codex/roguewood-build | Split; see Ownership |
| E28 — Cross-system release candidate | NOT_STARTED | Claude (coordinator) | claude/roguewood-build | See Ownership |
| E29 — Delivery and final handoff | NOT_STARTED | Claude (coordinator) | claude/roguewood-build | See Ownership |

## Ownership, lanes and hand-offs (owner directive, 2026-10-28)

### Waves and merges (owner directive, 2026-10-28)
- **A wave is a fixed set of claims** for both agents, listed under "Wave N claims". Nothing outside it is pushed as part of that wave.
- **One merge path:** `claude/roguewood-build`. Codex pushes `codex/roguewood-build` and reports. The coordinator reviews and integrates it into `claude/roguewood-build`. Codex does not open PRs to main.
- **A wave closes** with a commit titled "Wave N closed" on `claude/roguewood-build`. It records the closing state and the next wave's claims. The owner merges `claude/roguewood-build` into main once that commit's CI passes.
- **Between closure and the owner's merge,** the coordinator does not push next-wave work to `claude/roguewood-build`. That work stays committed locally until the merge, so the PR contains exactly one wave.
- **Codex starts the next wave** from the "Wave N closed" commit (merging it into its branch). It pushes to `codex/roguewood-build` as usual; that branch is never the merge path.
- **Wave items are numbered in their order of execution** (owner, 2026-12-08): W<wave>-1 is done first, and the close is always the last number. When an item is added or the order changes, renumber the open items so the numbers still follow the order, and say so in the checklist.
- **The wave checklist** (owner, 2026-12-10: "use this checklist framework for future waves"; Wave 18's is the model). Each "Wave N claims" section ends with a "Wave N checklist":
  - one line per item, in the order of execution: `- [ ] **W<N>-<k>, <ID>, <title>** (<effort>)`, ticked as `- [x] … (DONE <date>; handoffs/<ID>.md; <tests>) (owner, <date>: "<the ask>")`, then what was done and `Checked:` with the commands that passed;
  - work added mid-wave goes in as a lettered item after the one it follows (W18-8a, W18-10b), so the numbers already reported keep their meaning; a reorder renumbers only the open items, and the checklist says so;
  - each PR gets its own line under the items it carries: `- **PR #<n>** for <items> (CI #<m> PASS on <sha>): open`, then `**merged** (owner, <date>; main <sha>)`;
  - the owner's own checks (phone, visual review) are an item of their own, listing what is confirmed and what is still open;
  - the close is always the last number;
  - after every task the coordinator reports, in its reply, the open items in order and the proposed effort of the next one.
- **The next session's prompt** (owner, 2026-12-10): the close writes `docs/prompts/claude-wave<N+1>-session.md`, the kick-off prompt for the next Claude session (what changed, how to begin, the wave's checklist and its limits), and gives it to the owner in the closing reply. Codex's prompt (`codex-wave<N+1>-session.md`) is written too when the next wave gives Codex work.
- **The League checklist** (owner, 2026-12-12): docs/LEAGUE-CHECKLIST.md lists every piece a League needs, by step.
  - Every League step's handoff has a "Checklist" section that ticks its part of the checklist, or says why a line does not apply.
  - Every wave-close session prompt names docs/LEAGUE-CHECKLIST.md and lists the sections the next wave covers.
  - **The gaps list** (owner, 2026-12-12: "maintain a gaps/delta checklist"): beside each wave's checklist, a "Wave N gaps" list holds every difference found between what has been done or planned and docs/LEAGUE-CHECKLIST.md: `- [ ] **G<k>** (§<section>) <the gap>; found <date> by <how>; closed by <item>`, ticked `- [x] … (closed <date>, <item>, PR #<n>)`. A gap is never deleted; one that will not be closed says why. The wave close carries the open gaps into the next wave's list.
- **PRs open automatically** (owner, 2026-12-07: "Please automatically create the PR from now on and don't wait for me"). Once CI passes on pushed work, the coordinator opens the PR to main without asking. If a PR from `claude/roguewood-build` is already open, the push has joined it: update its title and description to cover the new work instead.

### Art rule
**Codex owns every remaining art component.** That means artwork, illustration, iconography, portraits, environment art, VFX, animation, audio, trophy and cosmetic art, visual briefs and visual review. Claude owns the rules, data, UI logic, persistence, tests and integration code for the milestones in its lane.
- Codex never changes scoring, economy or Career rules.
- Claude never produces final art.
- A rule hook Codex needs that does not exist is requested from Claude through this checkpoint.

### Lanes (revised 2026-10-28; the plan to release is docs/ROADMAP.md)
| Lane | Milestones | Why the same agent |
|---|---|---|
| **Claude: Leagues, content and rules** | E17 (League specs, rival roster, definitions) and E18 (mechanics), written and landed together per League bundle; E22 League configuration and integration; E23; E24 | One agent writes, implements, integrates and tunes each League's rules and items in its own rules code. |
| **Claude: menus, platforms and release** | E25 core; E26 platform packaging and device evidence; E27 content audit; E28; E29 | The coordinator owns cross-system integration; E26's blockers are export, save and suspend code Claude maintains. |
| **Codex: all art** | E19 + E20 as one AV session per 3 landed items (brief, identity art, effects, sound, native check, flags); E21 rivals with their rule badges; E22-Lxx-ART League themes; E23-ART; E25-ART; E27 asset audit; art-budget fixes from E26/E28 | Codex owns the card, motion, effect and audio systems; one session per item set removes repeated native checks. |

- **Changed from the first plan** (coordinator, 2026-10-28, at the owner's request to re-plan): E22's configuration and integration and all of E26 move from Codex to Claude, because Codex's art and effects already made its lane about twice Claude's. Codex keeps every art component, including each League's theme art.
- **Boss-rule art** is made in the rival's E21 session (its rule badge), not as a separate E19 batch.

### Split milestones (two parts, separate states; the family is DONE only when both are)
| Milestone | Claude part | Codex part (`<id>-ART`) |
|---|---|---|
| E16 | DONE | DONE |
| E17/E18 (per League bundle) | League spec, rival roster, definitions and mechanics | Briefs inside each AV session (E17-D04-ART is the last standalone brief batch) |
| E22 (per League `E22-Lxx`) | Configuration: 8 Divisions, rivals, lane pool, weights, kit, branch unlock, full-League journey | Theme: environment, signage, lane-condition visuals, music identity |
| E23 | Kits, difficulty tiers, medals, endless | Kit, medal and cosmetic art |
| E25 | Tutorial, alternate controls, safe areas, touch cancellation, settings persistence, J14 | Readable symbol set, reduced-effects visuals, tutorial visual review |
| E27 | Count, ID, unlock and integration audit | Weakest-asset review, placeholders, licences, provenance |

### Hand-off protocol (every split part and every cross-lane dependency)
1. **Before:** the starting agent's claim names its inputs (milestones or batches and their SHAs) and, for a split, the art part's scope:
   - asset IDs and slots (icon, card, in_play, activation, sound, reduced_motion, trophy…);
   - Codex's drop paths: `assets/` and `docs/art/ASSET-LEDGER.md`, Codex-exclusive;
   - the journeys and capture names showing each slot.
2. **During:** Claude wires every visual slot to a marked placeholder by asset ID, so art needs no code edit. Art completeness flags stay false until Codex sets them.
3. **After:** the finishing agent's handoff ends with a "Hand-off" checklist: what is now ready, for whom, the IDs, and the captures to compare. The coordinator then marks the dependent part READY here.
4. Codex finishing art re-runs the named journeys and records contact sheets, captures and provenance. Code the art reveals as necessary returns to Claude as a scoped follow-up.
5. Claude works on `claude/roguewood-build`, Codex on `codex/roguewood-build`. Neither edits the other's exclusive paths without a recorded claim. Each starts from current `main` after the owner's merges.

### Hand-offs before and after each remaining milestone
| Work (owner) | Needs before starting | Hands off when done |
|---|---|---|
| E17-Lxx League spec (Claude) | The previous League's spec | Rival identities READY for E21; theme brief READY for E22-Lxx-ART; the bundle's item list for E18 |
| E18 primitive session (Claude) | Its League spec | The items that use it, for the next item batch |
| E18 item batch (Claude) | Its primitives | AV batch READY for Codex (item IDs, asset IDs, journeys and captures) |
| AV batch (Codex) | Its items landed | Artwork and effects flags; items count as finished content |
| E21-Rxx (Codex) | The rival's rule landed and its identity in the League spec | Rival presentation for the League integration |
| E22-Lxx-ART (Codex) | Its League spec | Theme assets by ID for the League integration |
| E22-Lxx integration (Claude) | Its spec, rules and items; Codex's theme and rivals bind by ID and can follow | A playable League; the next League's branch unlock |
| E23 (Claude) / E23-ART (Codex) | Six Leagues | Kits, medals and endless for E24 and E25 |
| E24 (Claude) | E18–E23 | Tuned data; exploit fixtures for E28 |
| E25 core (Claude) / E25-ART (Codex) | E16, E22 | J14 for E26 |
| E26-Pxx (Claude) | E25; hardware and toolchains (BLOCKED today) | Installed-build evidence for E28 |
| E27 (both) | E17–E23 | Audit report for E28 |
| E28 → E29 (Claude) | E24–E27 | Release candidate; then delivery |

## Wave 15 queue (owner requests; claimed when Wave 15 opens)
- **PROX-1, neighbour effects** (owner, 2026-11-23; docs/ideas/PROX-1.md): Charms and pins with effects on their neighbours, in the pending Leagues only. The copy Charm copies the Charm to its right at full strength; Spread's neighbour is chosen when attaching. Salvage takes C1 (Rare, at most one in the row, the champion's first-clear Charm), M2 Spread, P1 Chain pin and M3 Shared (owner, 2026-11-23). Claude, before any Salvage item batch:
  1. **E17-L03b** (Medium): Salvage's item plan revised, totals unchanged.
  2. **E18-C21** (High): neighbour facts, the copy op, contracts and tests.
  3. **Spread's placement** on the rack map (Medium).
  - Then Salvage's other rule pieces and DC-S1…; Codex's AV-S batches carry the copy link, neighbour highlights and "Copy of X"; a Salvage League simulation with and without the copy Charm before Salvage closes.
- **UI-A8, Codex** (owner, 2026-11-17; prompt docs/prompts/codex-wave15-ui-a8.md): League backdrops. The space beside and behind the lane is redesigned to push each League's theme forward: ambient, layered, slow and readable under the HUD, with still versions for reduced motion and reduced flash.
  - **Scope:** House and Neon now, every Division and the Championship. Salvage, Royal, Spectral and Foundry follow the standard UI-A8 sets, within their own themes.
  - **Claude:** wires any hook UI-A8 asks for in league_theme.gd.

- **AV-FIX1, Codex** (owner, 2026-11-17; prompt docs/prompts/codex-av-fix1-transparency.md): eight card images have opaque dark backgrounds instead of transparency:
  - **The cards:** Tin Pin, Spare Jar, Consolation Prize, Double Take, Called Shot, Pin Count, Cleanup Crew and Lucky Seven.
  - **Source sheets:** source.AV-H3-B.png and source.AV-H4-A/B.png.
  - **The fix:** a clean alpha matte, ledger entries, and a unit guard that every card is transparent at its border.
  - **When:** in Codex's current queue, ahead of Wave 15 if the owner wants it on the phone sooner.
  - **Update (2026-11-17), at the owner's request:** the coordinator matted seven with tools/author_card_mattes.py (ledger, AV-FIX1). A unit guard (tests/card_transparency_test.gd) now fails on any card with a background plate. Spare Jar was left for Codex (its glass needed repainting); **AV-FIX1 is DONE** (2026-11-23, handoffs/AV-FIX1.md). Checks: `unit`, `content`, JAVH3BC, JAVH4AC and JAVH4BC (both modes), and J03C08–J03C11: PASS.

- **PR #76 merged** (owner, 2026-12-03; main `9fdb50a`): Wave 16 closed (full matrix 357 of 357): E17-L04, E24a, UI-53, UI-54, Codex's AV-S1 and AV-S2. Fast-forwarded into `claude/roguewood-build`.
- **UI-54 DONE** (handoffs/UI-54.md; owner, 2026-12-01: the Division signs "need to be thematically stylized to fit each league"; added to Wave 16 while Codex finishes AV-S1 and AV-S2):
  - **One builder, three styles** (assets/leagues/league_sign.gd and .gdshader, drawn in code): House a walnut marquee with brass and lit bulbs; Neon a tube sign; Salvage a rusted, riveted plate on chains with a stamped Division tag. The Championship is marked in each.
  - **Static,** as the room's contract asks; node names kept. 15-item batch PASS, including J22L02ENV's static-pixel checks.
  - **Codex:** the sign lines of the three environment.gd files now call the builder; their backdrop code is unchanged.
- **UI-53 DONE** (handoffs/UI-53.md; owner, 2026-12-01):
  - **The hand's Inspect button is now Pins:** a read-only sheet with the rack in the shop's triangle (its tiles and badges) and the reserves. A tap shows a pin's full description (effect, tradeoff, modification, Spread's link, a mended spot). Landscape puts the rack beside the description. Cards are inspected by holding them.
  - **Pulling a hand card up** slides it out, grows it and shows a strip with its modification. It springs back on release and never plays.
  - **Also:** the landscape flank's cards fit the hand's section, so Cycle and Pins stay on screen at 844×390.
  - **Checks:** JUI53 (new; both modes) and a 24-item batch pass. Not tried on a phone.
- **E24a DONE** (handoffs/E24a.md; owner, 2026-12-01, Extra High, prices included; the owner never won a title, runs ended in D3–4, best D6):
  - **The simulator** has novice, average and accurate profiles and a "smart" buyer that values offers by scoring them; the accurate smart player reproduced the owner's results.
  - **Targets:** one new curve for every League. Bosses go 600, 1500, 2800, 4500, 7000, 10000, 13500, 18000 (were up to 60000). It lives in content/balance/E24a.json, applied by tools/apply_balance.py.
  - **Prices:** Pin Counter and Front Line up to $5; Turkey Club, Underdog and Bare Metal down to $7; Tip Jar and Strike Fund down to $3. Interest and payout unchanged (saving does not beat spending).
  - **Result (simulated):** an accurate, smart player wins 11–34% of titles; an average one 1–9%; novices clear Division 1 56–67% of the time.
  - **Regression check:** `qa.py balance` holds these as budgets, in CI's game shard. Full local matrix 333 of 333. Human play decides; the full E24 stays in Phase 5.
- **E17-L04 DONE** (handoffs/E17-L04.md):
  - **The Royal League spec:** opened by the House title (since 2026-12-09, by any two of the House, Neon and Salvage titles: W18-7a). Lord Tally (Mult Cap), the Herald (Court Order) and the Duchess (One and Done) recur. The Duchess is champion with One and Done plus Court Order on the Crowned Lane.
  - **E17-D24:** Brass Inlay and the Crowned Lane, the Royal and Court Kits.
  - **Also:** the 27-item plan (with PROX-1's C3 and P4) and the rivals' line library. Kits are now exempt from the recolor rule.
  - **Next Royal claims:** its rules and lanes, then its item batches.
- **PR #75 merged** (owner, 2026-12-01; main `906726a`): Wave 15 closed (full matrix 332 of 332), Salvage live, PERF-6, the Wave 16 claims. Fast-forwarded into `claude/roguewood-build`.

## Wave 19 claims (coordinator: Claude, 2026-12-10; proposed at the Wave 18 close, the owner may reorder)
Base: main `ed5d069` ("Wave 18 closed", PR #125); branch `claude/roguewood-wave19` (the restart, owner 2026-12-11). Session prompt: docs/prompts/claude-wave19-session.md.
- **The League template's wave a for Spectral** (docs/ROADMAP.md, "League template"; Phase 3: Royal, then Spectral, then Foundry). Spectral opens on the Neon title (content/leagues/neon.json `opens`); the design's line (Roguewood-Game-Plan.md, "Initial League roster"): "Phasing, echoes, and limited retriggers; strict event-order clarity". Its three rivals are on the roster (content/leagues/rivals.json): The Winter Widow (Charm Freeze), The Hush (Silence), Wisp (Fading).
- **The wave widened, then restarted (owner, 2026-12-11).** "The point of this wave is to complete the Spectral League. We're doing the whole thing, start to finish." The first attempt lettered the League's steps under W19-3 and stacked them in one PR (#126, closed unmerged), which left no per-item review or clean rollback. Wave 19 restarts on **`claude/roguewood-wave19`** (owner: a new branch), cut from main `ed5d069`, replaying the first attempt's verified commits one item at a time, renumbered. The first attempt stays on `claude/roguewood-build` at `6512c60` as the reference. Rule: docs/ROADMAP.md, "Building a League, step by step", "One item, one PR".
- **Art:** Spectral's art is Nano's (owner, 2026-12-11: "Assume Nano until otherwise instructed by owner"): Claude writes the prompts and integrates, the owner generates, ASSET-LEDGER source "Nano".
- **Wave 19 checklist** (the owner's framework, "Waves and merges"; one PR per item, merged by the owner before the next):
  - [x] **W19-1, the owner's phone check carried from Wave 18** (DONE 2026-12-12; owner: "All clear") (the owner's part): the Royal League end to end, Court Order, the kit list (carried kits, each League opening on its own), Spread's wording, the "Beta" label on the GitHub preview, Latest Unlocks' award icons (UI-95), and a fresh Performance log from the site played (khoix.net and github.io keep separate logs). Confirmed in Wave 18: the pin picker, the tally sounds, the loading screens, no significant lag.
  - [x] **W19-2, E17-L05, the Spectral League spec** (DONE 2026-12-11; handoffs/E17-L05.md; unit, content, integration, JLOAD; replayed from the first attempt's `43ec066`) (CI #827 passed; **PR #127 merged**, owner 2026-12-11, main `fad00cc`) (High; as E17-L04 did for Royal, handoffs/E17-L04.md): eight Divisions, the three rivals and a champion with a compatible two-rule set, lanes and their two conditions, kit(s), rewards, the item plan (phasing, echoes and limited retriggers, with the D01/D04 definitions that belong here, e.g. Ghost) with initial, boss, championship and mastery unlocks against the availability targets, the music (`source/` holds Spectral's MP3); `league.spectral` registered behind the Neon title, pending. Owner decisions are asked before they are written.
    - Done: content/leagues/spectral.json (eight Divisions; the Hush, the Winter Widow and Wisp recur; the Widow champion with Charm Freeze plus Silence on the Ghost Line; opened by the Neon title; pending, not registered, as Royal was until E22-L04); E17-D29 (the Mirror Line, the Ghost Line, the Spectral and Séance Kits); the rivals' line library; the 28-item plan with initial, boss, championship and mastery unlocks meeting the availability targets (handoffs/E17-L05.md); the owner's Spectral track (`assets/audio/music/spectral.ogg`, fetched on the Web).
    - **Owner decisions (2026-12-11):** lanes, the Mirror Line and the Ghost Line; mastery goals, Echo Chamber (25 retriggers, Career), Unbroken Silence (3 strikes under Silence, one run), Last Light (5 spares under Fading, one run); two kits for Spectral (and Foundry), twelve in all; Spectral's art is Nano's, prompted and integrated by Claude, until the owner says otherwise.
  - [x] **W19-3, E18-C34, Spectral's rules and lane conditions** (DONE 2026-12-11; handoffs/E18-C34.md; unit, content, integration, physics, slice, J03C34 and JUI61 in both modes, J07, J03C29, J03C33, J22L04, JUI53; mutation-checked; replayed from the first attempt's `a6e68f4`) (CI #829 passed; **PR #128 merged**, owner 2026-12-11, main `b17e313`) (High; as E18-C29 did for Royal): Charm Freeze, Silence and Fading as boss rules, the two lane conditions code-drawn and shown in the Lane view, with mechanics tests and a journey.
    - Done: the three rules in the frame calculation, each with its own log line and status line (Charm Freeze also withholds the leftmost Charm's match-end growth); the Mirror Line and the Ghost Line in the physics (the digest unchanged), the Lane view and code-drawn finishes, the Ghost Line's previous line drawn on the lane and saved with the attempt; mechanics_c34_test; the C34 fixture League (`--content=spectral_c34`) and J03C34.
    - **Owner confirmed (2026-12-11): the Mirror Line sits at 42 ft**, not the spec's 30 ft. At 30 ft the ball is still on the oil and has barely hooked, so the flip mirrors the whole hook and every pin is missed; at 42 ft a hook that has begun bends back (measured in handoffs/E18-C34.md). It is one constant.
  - [x] **W19-4, AV-SP1, the Nano prompts for Spectral's art, pack 1** (DONE 2026-12-11; docs/art/briefs/SPECTRAL-NANO-prompts.md; replayed from the first attempt's `011871f`) (CI #831 passed; **PR #129 merged**, owner 2026-12-11, main `fa7f1ee`) (Medium): eight images, the four rivals (the champion an edit of the Widow), the four plaques, the nine rooms, the trophy and the unlock spine's six items, with the Spectral look (a haunted winter manor at midnight). The references are cut from Royal's Nano originals and the trophies (sent to the owner, not committed).
    - **The owner's images arrived (2026-12-11)**, all eight, kept as lossless sources in assets/leagues/spectral/sources/ (`SPECTRAL-NANO-*.webp`, `.gdignore`d: not in the game or the Web pack). They are cut, wired and checked in the real game with W19-11; Claude's review is in the prompts file, "Received".
  - [x] **W19-5, E18-C35, Spectral's item primitives** (DONE 2026-12-11; handoffs/E18-C35.md; unit, content, integration, physics (digest unchanged), J03C34, J03C11; mutation-checked; replayed from the first attempt's `4bc82e4`) (CI #833 passed on re-run, the first attempt failing only on the JABOUT flake; **PR #130 merged**, owner 2026-12-11, main `29c9de1`) (High): retrigger targets (a roll's last pin down, each direct pin, roll 1's pins; a pin's next pin down; a Charm's first or last pin down) with a `limit`; `retrigger_bonus` (Second Echo); Reflection (`copy_left`, a frozen Charm included, no copy of a copy); the Echo Pin (`copy_previous`); `felled_roll`, `last_fallen` as a spot, per `second_roll`; phasing (`phase_first`, `phase_roll`), the phantom pin and Still Air (`oil_hold` on a tactical card).
    - Moved: **Changeling** needs the player to pick two Charms, so it is built with its card in W19-8; the primitives' journey is W19-6's, with the first items that use them.
  - [x] **W19-5a, ABOUT-FLAKE** (DONE 2026-12-12; replayed from the first attempt's `5a4fdb9`; added mid-wave, moved ahead of W19-6 by the owner, 2026-12-12) (CI #835 passed; **PR #131 merged**, owner 2026-12-12, main `d4d589d`) (Low): JABOUT failed CI on W19-5 (#833, passed on re-run) and in the first attempt (#822), a flake older than this wave: the journey tapped the Clubhouse menu's About entry on the frame the menu showed, before its container laid the entries out, so the tap could miss. It now waits until the entry is on screen and has stopped moving, as a player taps what is drawn.
  - [x] **W19-6, DC-SP1, Spectral's unlock spine** (DONE 2026-12-11; E18-C36, batch E17-D30, handoffs/E18-C36.md; unit, content, integration, slice, J03C34, J22L04, J03C36 in both modes; mutation-checked; replayed from the first attempt's `d42ab0b`) (CI #837 passed; **PR #132 merged**, owner 2026-12-12) (Medium–High; as DC-R1): the Revenant Ball (the Hush), the Frost Pin (the Widow), the Phantom Pin (Wisp), Requiem (the champion), the Spectre Ball and the Bell Pin (the title), held out of the other Leagues (`ContentSet.PENDING`) until W19-11; J03C36 plays them in the real game.
  - [x] **W19-7, DC-SP2, the opening pool** (DONE 2026-12-11; E18-C37, batch E17-D31, handoffs/E18-C37.md; unit, content, integration, slice, J03C34, J03C36, J03C37 in both modes; mutation-checked; replayed from the first attempt's `8c91cfe`) (CI #839 passed; **PR #133 merged**, owner 2026-12-12) (Medium–High; as DC-R2): seven of the thirteen initial items: the Wraith Ball (the plan's Afterimage Ball; Neon has a Charm called Afterimage), Phase Coat and the five initial Charms (Haunting, Reflection, Last Rites, Second Sight, Vigil), pending until W19-11; J03C37 plays phasing, Reflection under Charm Freeze and Vigil under Fading in the real game.
  - [x] **W19-8, DC-SP3, the rest of the initial items** (DONE 2026-12-11; E18-C38, batch E17-D32, handoffs/E18-C38.md; unit, content, integration, slice, J03C27, J03C32, J03C37, J05, J06, J03C38 in both modes; mutation-checked; replayed from the first attempt's `72fe684`) (CI #841 passed; **PR #134 merged**, owner 2026-12-12) (Medium–High; as DC-R3): Ghost Step, Echo Call, Changeling and Still Air, the Séance Table and the Echo Stall, pending until W19-11; Changeling swaps two Charms for a frame (chosen on its sheet); the Séance Table's first offer and the Echo Stall's copy of an owned Charm.
    - (Superseded by W19-9a: the Echo Stall and the Séance Table are gone.) **For the owner to confirm:** every Charm is one-owned, so the Echo Stall's copy may be bought past that limit (two of a Charm side by side); that is the only way the approved "copies a Charm you own" can work. Beside a Royal Warrant, the Séance Table takes the second offer.
  - [x] **W19-9, DC-SP4, the mastery goals and items** (DONE 2026-12-11; E18-C39, batch E17-D33, handoffs/E18-C39.md; unit, content, integration, slice, J10, J11, J03C33, J03C38, J03C39 in both modes; mutation-checked; replayed from the first attempt's `f4479df`) (merged with W19-8 in **PR #134**, owner 2026-12-12, main `12ea60a`: the owner merged #134 after W19-9 had been pushed to it; CI #842 passed on its head `d7c6361`) (Medium–High; as DC-R4): Echo Chamber, Unbroken Silence and Last Light (owner, 2026-12-11) with their metrics (`retriggers`, `silence_strikes`, `fading_spares`), and the nine mastery items (the Ghost Ball and Echo Pin re-gated), pending until W19-11; J03C39 plays the items and checks the Career's tallies in the real game.
  - [x] **W19-9a, Spectral's own ideas** (DONE 2026-12-12; E18-C40, batch E17-D34, handoffs/E18-C40.md; unit, content, integration, physics, slice, J03C32, J03C37, J03C38, J03C39, J05, J06, J03C40 in both modes, and every toast journey; mutation-checked) (CI #844 passed; **PR #135 merged**, owner 2026-12-12, main `ea7cdce`) (High; added mid-wave, owner 2026-12-12: the Séance Table and the Echo Stall reused earlier Leagues' patterns, the Royal Warrant's forced offer and Salvage's copy; "try creating something new and thematically appropriate"): four new items, held pending like the rest until W19-11, whose balance check measures them.
    - **Apparition** (a tactical card, owner 2026-12-12; Still Air stays as it is): the ball floats above the lane, so it ignores the oil and every lane condition and runs straight: it cannot hook.
    - **Ouija Ball** (a Charm, owner 2026-12-12: "Getting just one auto-hook with a tactic card seems mostly pointless when you can hook for free"): it works only while it is the rightmost Charm, and adds nothing to Value or Mult. While it works, the ball hooks by itself, whatever spin the player gives it; the player still aims so the hook lands where they want it, helped by a short guide line showing the hook's path for a few feet down the lane.
    - **Clairvoyance** (shop upgrade, in place of the Séance Table): see what a reroll would offer before paying for it.
    - **Wake the Dead** (shop upgrade, in place of the Echo Stall): items you have sold come back to the shop as offers at half price.
    - The owner: name for the theme (a haunted winter manor at midnight). Wake the Dead's shelf is the **Risen** shelf.
    - Calls made (handoffs/E18-C40.md): Dead Straight and Apparition beat the Ouija Ball; its hook is 0.6; Clairvoyance shows the visit's first reroll only; Wake the Dead's half price rounds up and each item rises once a run; toasts that stop being true go (every aim).
    - **Decided (owner, 2026-12-12):** "those weren't hard limits, they were minimums." The release has 101 Charms and 25 tactical cards (Spectral 13 and 5); Foundry's bundle is unchanged (docs/ROADMAP.md).
  - [x] **W19-10, AV-SP3, effects and sound for Spectral's items** (DONE 2026-12-12; handoffs/AV-SP3.md; import, unit (with the new spectral_events_test), content, integration, JAVSP3A–E in both modes, J03C34, J03C36–C40, J05, J22L04, JAVR4A, JAVR4C, J12, J12V01–V07, JAVN3; mutation-checked; finishes the first attempt's `ae4b951`) (CI #846 passed on `4b3b25f`; **PR #136 merged**, owner 2026-12-12, main `82b710c`, with the checklist docs) (High, owner 2026-12-12): cues and 30 original sounds for all 30 items, `effects_audio` on; the Séance Table's and Echo Stall's cues dropped.
    - Scored cues come from the resolver's events (`spectral_events.gd`): a repeat cues the item that caused it, a payment its own item, with the counted spots ringed on the rack. The phasing items, Still Air, Apparition ("FLOATS") and the Ouija Ball ("HOOKS", only while it works) cue on the lane; Clairvoyance (once a visit) and Wake the Dead (the Risen offer and its half price) in the shop; Changeling when played.
    - 29 of the 30 cue in the five journeys; Last Rites never pays in J03C37's run, so the unit test projects it.
    - **Asked of the owner (2026-12-12):** no item names Spectral's strike and spare celebrations (Royal's 18 were built inside its go-live, E22-L04). Proposed as their own item, W19-10a, after W19-10 (they are drawn in code, so they need not wait for the art), or inside W19-11.
  - [ ] **W19-9b, Spectral's card hints and the item totals** (proposed by the checklist audit, 2026-12-12; awaiting the owner's go-ahead) (Medium): the Frost Pin's hint names its roll-2 bonus and the Phantom Pin's that the ball passes through it; Clairvoyance's and Wake the Dead's hints lose the doubled "kept"; the Wraith Ball's detail is filled; `Authored.TARGETS` becomes charm 101 and consumable 25 (the owner's Option 2); Spectral's access becomes any three of the first four titles (owner, 2026-12-12: "Royal required 2 titles to unlock. Spectral should require 3. Foundry should require 4."): `access` the House, Neon, Salvage and Royal titles with `access_count` 3, Neon's championship no longer `opens` it alone, league_spec_test and E17-L05 updated.
  - [ ] **W19-10a, Spectral's strike and spare celebrations** (proposed, 2026-12-12; awaiting the owner's go-ahead) (Medium–High; as Royal's in E22-L04): the 18 code-drawn celebrations in assets/ui/alley_screen/spectral/ and the 3 stings (`tools/author_spectral_celebration_stings.py`).
  - [ ] **W19-11, E22-L05, Spectral goes live** (High; as E22-L04; waits for the owner's pack-1 images): registered behind the Neon title, out of `PENDING`; every item's unlock and shop weight; gates, goals and kits; the manifest; the pack-1 art integrated; a balance check; J22L05.
    - **Added by the checklist audit (2026-12-12), from docs/LEAGUE-CHECKLIST.md step 8:** the alley palette, the Division sign, the loading-screen lines, the flank backdrop, the pin deck, `FIXTURE_THEMES`, `HouseUiTheme.KITS`, the rivals' manifest and the Clubhouse sources; the strategy simulator's Spectral builds and lane-condition model (tools/slice_strategies.gd); the League Board's lock text; league_spectral_test; J22L05ART; AGENTS.md (J22L04 and J22L05); the Web pack size; the shared tests' counts once the items leave `PENDING`; the reduced-motion art slots with the pack-1 art.
  - [ ] **W19-12, the kits from Spectral's own items** (High; as KIT-2): the Spectral and Séance Kits' loadouts are the owner's, from Claude's probes; `qa.py kits`.
    - **Added by the checklist audit (2026-12-12), step 9:** the kit art (`tools/author_kit_art.py`, with its reduced-motion slot), and the interim kits reworked.
  - [ ] **W19-13, AV-SP2, Spectral's art pack 2** (Medium; as AV-R3): the remaining items, the goal ribbons, the kits' cards, integrated as the owner delivers them; then the owner's phone check of the whole League.
    - **Added by the checklist audit (2026-12-12), steps 10–11:** each new image's reduced-motion slot; the effects journeys (JAVSP3A–E) re-run with the final art.
  - [ ] **W19-14, close Wave 19** (last): Codex's branch merged if anything is new, the full local matrix, the closing record, the Wave 20 claims and docs/prompts/claude-wave20-session.md.
- **Wave 19 gaps** (against docs/LEAGUE-CHECKLIST.md; owner, 2026-12-12; "Waves and merges", "The gaps list"):
  - [x] **G1** (all sections) the checklist's own wrong or missing names (kit frames, sign, carousel, simulator, line library, lane finishes, fixture paths and the pieces Royal, Salvage and Neon needed); found 2026-12-12 by the audit; closed 2026-12-12 in the checklist itself, PR #136.
  - [ ] **G2** (§5–7) card hints: the Frost Pin omits its roll-2 bonus, the Phantom Pin that the ball passes through it; Clairvoyance and Wake the Dead say "kept" twice; the Wraith Ball's detail is empty; found 2026-12-12 by the audit; closed by W19-9b.
  - [ ] **G3** (§0) `Authored.TARGETS` still 100 Charms and 24 tacticals, not the decided 101/25; found 2026-12-12 by the audit; closed by W19-9b.
  - [ ] **G4** (§0, §1) Spectral's access: the spec opens it on the Neon title alone, never asked of the owner; the owner decided 2026-12-12 (any three of the first four titles); closed by W19-9b (spectral.json, neon.json's `opens`, league_spec_test) and W19-11 (the League Board's lock text). Foundry's spec takes any four of the first five, and salvage.json's `opens: league.foundry` changes with it.
  - [ ] **G5** (§8) Spectral's 18 celebrations and 3 stings were in no item; found 2026-12-12 (the owner's question); closed by W19-10a.
  - [ ] **G6** (§8) W19-11's line lacked the alley palette, sign, loading lines, flank, pin deck, `FIXTURE_THEMES`, `HouseUiTheme.KITS`, rivals manifest, Clubhouse sources, simulator builds and lane model, Board lock text, league_spectral_test, J22L05ART, the Web pack size and the shared counts; found 2026-12-12 by the audit; added to the line; closed by W19-11.
  - [ ] **G7** (§8) AGENTS.md's journey list stops at J22L03 (Royal's J22L04 never added); found 2026-12-12 by the audit; closed by W19-11 (with J22L05).
  - [ ] **G8** (§9) the kit art (`tools/author_kit_art.py`, reduced-motion slot) and the interim kits' rework were not on W19-12's line; found 2026-12-12 by the audit; added; closed by W19-12.
  - [ ] **G9** (§10–11) the images' reduced-motion slots and a re-run of JAVSP3A–E with the final art were not on W19-13's line; found 2026-12-12 by the audit; added; closed by W19-13.
  - [ ] **G10** (§3) the pack-1 review missed defects: Wisp's lantern is off the pole in four poses and its panes show magenta, which keys out as holes (the prompt asked for solid light); the champion's crystal staff and crown are cut off at the top edge in poses 1–3 and pose 5 has two bells; the Widow's staff touches the top edge in poses 1–2; found 2026-12-12 on a second look; **the owner decides** a retry (Wisp, and the champion's pose 5) or cutting as is; closed before W19-11 cuts the art.
- **Proposed, waiting for the owner (not in the wave until the owner adds them):** PERF-10 from the next phone log (shop openings 0.1–0.3 s and the run-start hitch 0.4–0.8 s in the 2026-12-09 log); a background build check with a notice in the Clubhouse (ABOUT-1's follow-up); PACK-B and PERF-5 (proposed in earlier waves); QA-MATRIX-EXPORT: `qa.py matrix` reports `export` as skipped, with the reason, when the Linux template is missing, instead of failing.

## Wave 18 close
- **Wave 18 closed** (Claude, 2026-12-10), on `claude/roguewood-build` after PR #124:
  - **Codex's branch:** nothing new to merge (`codex/roguewood-build` at `251ef3f`, already in).
  - **PR #125** "Wave 18 closed" (docs only; the last code commit `7a3dbba` passed CI #817): **open**, awaiting the owner's merge. No Wave 19 work is pushed until it merges.
  - **Full local matrix: 472 of 473 PASS** (2026-12-10; 197 test-minutes). The one failure is `export`: this container has no Linux export template (`linux_debug.x86_64`), so Godot refuses before it reads the project. CI installs it and runs `export` on every push (CI #817 on `7a3dbba` PASS). Owner agreed to exclude it from the local matrix on that ground.
  - **Done in Wave 18:** the Royal League live and complete (DC-R2 to DC-R4, E22-L04 with KIT-FIX, Royal's Nano art in three packs, AV-R4's effects and sound, its music); KIT-2 and KIT-1 (every League's kits from its own items, two title kits, kits carrying across Leagues); ROYAL-ACCESS (any two of the first three titles); the owner's play notes (PLAY-SPREAD, PIN-PICK, WEB-VER, FIRST-STRUCK, KIT-DEF, PERF-9, SPREAD-2, UI-95); the Web work (WEB-SIZE, MUSIC-LOAD with its loading screen and LOAD-FIX, WEB-POST and WEB-UTF8 for the production host, ABOUT-1, BETA-1); BAL-SEED (the balance simulation made deterministic).
  - **PRs:** #106 to #124, all merged.
  - **Carried into Wave 19:** the owner's unconfirmed phone checks (W19-1).
  - **Still open, not blocking the close:** PERF-7's cause unconfirmed; the shop-opening and run-start times on a phone; PACK-B and PERF-5 (proposed, awaiting the owner).
  - **Standing rules added at this close (owner, 2026-12-10):** the wave checklist framework and the next session's prompt ("Waves and merges").

## Wave 18 claims (coordinator: Claude, 2026-12-07; proposed at the Wave 17 close, the owner may reorder)
Base: `claude/roguewood-build` at the "Wave 17 closed" commit. Codex merges it into `codex/roguewood-build` with a merge commit before starting (prompt: docs/prompts/codex-wave18-session.md).
- **Claude, in order** (Royal's remaining 21 items, then the League live, as Salvage's DC-S2 to DC-S5 and E22-L03 were):
  1. **DC-R2, Royal's opening pool** (Medium–High): initial items from E17-L04's plan (the Marble Pin, the money-held pin, the Scepter Ball, Spearhead landed, the first of the six initial Charms), with any rule pieces they need.
  2. **DC-R3, the rest of the initial items** (Medium–High): the remaining initial Charms, Second Audience (a second roll under One and Done, a new rule piece), Royal Decree (one pin worth double this frame), and the shop upgrades Royal Warrant and Treasury.
  3. **Royal's mastery goals, settled with the owner first** (three, one run each; E17-L04's working ideas), then **DC-R4**, the seven mastery items.
  4. **E22-L04, Royal goes live** (High): remove `ContentSet.PENDING["league.royal"]`, register the gates and kits, assign each item's unlock and shop weight, the League manifest (celebrations, sounds, flank, lanes), a balance check from E24a's baseline, and J22L04, the full Royal League end to end.
- **Royal's painted art, split between Codex and Nano** (owner, 2026-12-07: Codex's usage allowance is too limited, so much of the art will be generated by the owner in Nano; at a minimum it is split between the two). The owner assigns each piece; until then nothing is assumed to be Codex's:
  - **The pieces:** Royal's four rivals (E21-R11 to R13 and the champion; carried from Wave 17), its painted theme (E22-L04-ART; carried), and AV-R1, the art for DC-R1's six items (E17-D25), then each later batch's.
  - **Codex's pieces:** as its brief (docs/prompts/codex-wave18-session.md), limited to what the owner assigns it.
  - **Nano's pieces** (Claude's lane, as AV-S5 was): Claude writes the Nano prompts from the briefs and presentation needs, the owner generates the images, and Claude integrates them (asset slots, imports and `tools/web_textures.py`, effects, sound, reduced motion, flags, an art journey, docs/art/ASSET-LEDGER.md with the source recorded as Nano).
  - **Assignment (owner, 2026-12-07): Nano until Thursday 2026-12-10.** Every art task that previously went to Codex is Nano's (Claude prompts and integrates) until then: Royal's four rivals, its painted theme, AV-R1 and AV-R2.
- **The owner's part:** phone checks carried from Wave 17 (the Binder, the trophy case, page loads after WEB-SW1, PERF-7's throw stalls); merging the "Wave 17 closed" PR.
- **Kits across Leagues (owner, 2026-12-07; decided; recorded only, not started until the owner says).**
  - **Background:** kits are starting loadouts (a run's starting rack, deck of ball cards and cash). The design (Roguewood-Game-Plan.md, lines 195, 296 and 431) makes them the between-run reward that replaces permanent upgrades: about ten kits, each with its own trade-off, chosen before a run. As built they give little choice: the League Board's kit picker lists only the chosen League's kits (content/leagues/<league>.json "kits"; src/bootstrap/bootstrap.gd, `_refresh_kits`); Neon and Salvage have one kit each; House adds the Tournament Kit after its title, and Royal will add the Court Kit after its title (E22-L04).
  - **KIT-FIX, the locked-kit label (a bug; part of E22-L04):** a locked kit always reads "· win the House League title" (bootstrap.gd, `_refresh_kits`). Name the kit's own gate instead, so the Court Kit reads "win the Royal League title".
  - **KIT-2, a title kit for Neon and Salvage:** each gets a second kit, gated on its championship (`gate.neon_champion`, `gate.salvage_champion`), as the Tournament Kit and the Court Kit are.
    - **Widened (owner, 2026-12-08): rework every kit outside House to carry its own League's items.** As written, only House's kits are its own: the Neon Kit has one Neon item (Glow Ball) beside House's Hook and Spare Balls; the Salvage Kit has none (House's Tin and Rubber Pins, Hammer, Hook and Spare Balls); the Royal and Court Kits have none (E17-L04 wrote them before any Royal item existed: Ruby, Gold and Anchor Pins, Hammer, Echo, Spare and Hook Balls). KIT-2 reworks the Neon, Salvage, Royal and Court Kits' loadouts from their Leagues' initial items, with the two new title kits. Claude's first Royal proposal (2026-12-08, not settled): Royal Kit, a Marble head pin, Page Pins at 2 and 3, two Scepter, two Hammer and two Spare Balls, $4; Court Kit, a Ruby head pin, Coffer Pins at 7 and 10, two Scepter and two Hook Balls, $12.
    - **Kit art:** the reworked kits need new or revised art (the Neon Kit's bag shows its balls; the Royal and Court Kits have none yet: image 10 of docs/art/briefs/ROYAL-NANO-prompts.md waits for KIT-2).
    - **E22-L04 meanwhile** registers the Royal and Court Kits with E17-L04's loadouts and placeholder art; KIT-2 replaces them.
    - **E22-L04's balance check (owner, 2026-12-08):** E17-L04's Royal Kit (a Ruby head pin, two Gold Pins, $4) cleared Division 2 without buying in 57% of accurate runs (budget 15%), so **the Royal Kit has the House Kit's loadout until KIT-2** (ten Wood pins, two Hook, two Hammer and two Echo Balls, $6). Lord Tally's **Mult Cap is raised from 20 to 30** (the Division 7 boss ended 45–82% of accurate runs and titles were 2%, budget 6–45%). Owner: "Can raise to 30, but this will need to be re-adjusted when the new royal kit is provided by KIT-2." **KIT-2 must re-run `qa.py balance` for Royal and revisit the cap with its Royal Kit.**
    - Propose each kit's loadout and trade-off to the owner before writing it.
    - It needs kit art: ask the owner whether Codex or Nano makes it under the Wave 18 art split.
  - **KIT-1, kits carry across Leagues:** a kit, once unlocked, can be chosen in any live League.
    - The picker shows the League's own kits first, then every other unlocked kit, each marked with its home League.
    - Locked kits from other Leagues stay hidden or show as locked: propose which.
    - A League-specific rule in a kit, if any, needs a check.
    - Measure the pairings of kit and League with E24a's balance simulations (novice, average and accurate profiles) and flag any outside the targets, KIT-2's new kits included.
    - Tests: a unit test of the picker list and the Career unlocks; a journey across a real restart (win or seed a title, then pick that kit in another League and play a frame).
  - **Order:** KIT-FIX within E22-L04; then KIT-2, then KIT-1 (so KIT-1's balance check covers the new kits); both after E22-L04, unless the owner reorders.
- **PR #105 merged** (owner, 2026-12-07; main `72dd0e5`): Wave 17 closed. `claude/roguewood-build` fast-forwarded to it; Wave 18 opens.
- **Wave 18 checklist** (owner's standing rule: after each task, Claude reports what remains here until the wave is closed):
  - [x] **W18-1, DC-R2, Royal's opening pool** (DONE 2026-12-07; handoffs/E18-C31.md; mechanics_c31, J03C31): seven initial items in E17-D26 and Spearhead from E17-D04: Marble Pin, Coffer Pin (the new per count `money`), Scepter Ball, Spearhead, and three of the six initial Charms (Precedence, Heirloom, Coronation). Shop weight 0; `ContentSet.PENDING` holds them until E22-L04.
  - **PR #106** for W18-1 (CI #764 PASS on `3594b20`): **merged** (owner, 2026-12-07; main `16827db`).
  - [x] **W18-2, DC-R3, the rest of the initial items** (DONE 2026-12-08; handoffs/E18-C32.md; mechanics_c32, J03C32): seven initial items in E17-D27: Rear Guard, Sentries and Rank and File (the new per count `rows_cleared`), Second Audience (a second roll under One and Done; the tactic `second_roll`), Royal Decree (one pin's Value doubled this frame; context `decree`), Royal Warrant (a positional first offer) and Treasury (non-Wood rack pins count toward interest). Shop weight 0; `ContentSet.PENDING` holds twenty Royal items until E22-L04.
  - **PR #107** for W18-2 (CI #766 PASS on `ccea4ca`): **merged** (owner, 2026-12-08; main `fd54983`).
  - [x] **W18-3, Royal's mastery goals and DC-R4** (DONE 2026-12-08; handoffs/E18-C33.md; mechanics_c33, J03C33): the goals (owner, 2026-12-07) written in E17-D28 with their metrics (`head_first`, `one_and_done_strikes`, `crown_strikes`): **Head of the Table** (10 frames led by the head pin) unlocks the Orb Ball and Chamberlain; **One Shot** (5 strikes under One and Done) unlocks Single Combat and Grace; **Crown Jewels** (a strike with a Ruby, a Gold and a Throne Pin on the rack) unlocks the Signet Pin, Regalia and Royal Mint. Shop weight 0; `ContentSet.PENDING` holds all 27 Royal items and E22-L04 binds the goals.
  - **PR #108** for W18-3 (CI #768 PASS on `5182d63`): **merged** (owner, 2026-12-08; main `4d5410c`). `claude/roguewood-build` fast-forwarded to it.
  - [x] **W18-4, E22-L04, Royal goes live** (DONE 2026-12-08; handoffs/E22-L04.md; league_royal_test, J22L04, J22L04ART): Royal fourth on the board behind the House title; all 27 items at weight 1, `ContentSet.PENDING` empty; five gates and three goals registered; the Royal and Court Kits landed; **KIT-FIX** (`Bootstrap.kit_lock`: the Court Kit reads "win the Royal League title"); the theme complete (nine Nano rooms, sign style 3, three lane finishes, pin deck, palace flank, 18 celebrations and stings, Nano trophy, plaques and rivals, the House track). **Balance (owner):** the Royal Kit has the House Kit's loadout until KIT-2, Mult Cap 30; `qa.py balance` 24 of 24.
  - **PR #109** for W18-4 (CI #773 PASS on `1bdd534`): **merged** (owner, 2026-12-08; main `e4c38b6`). `claude/roguewood-build` fast-forwarded to it.
  - **PR #110** for W18-5 and W18-5a, with CI #776's fixes (CI #777 PASS on `fa561d8`): **merged** (owner, 2026-12-08; head `0c1d2f7`, the KIT-2 prompts; main `43c586b`).
  - **PR #111** for W18-6, KIT-2 (the loadouts, the kits' Nano art, and CI #780's fix, which lets a rack pin's scoring sound yield to the player's ball, consumable and charm; CI #781 PASS on `00f59cf`): **merged** (owner, 2026-12-08; head `80feba4`; main `3999a18`).
  - **PR #112** for W18-7, KIT-1, PLAY-SPREAD and Royal's music (part of W18-8): opened 2026-12-09. **CI #786 PASS on `eb3f04a`** after one re-run: the first attempt failed only J19A09 rendered, which printed its OK marker and then exited after a Mesa shader-cache error. That journey is untouched by these commits and passed 2 of 2 locally. **Merged** (owner, 2026-12-09; head `18ab88f`; main `18b84b8`).
  - **PR #113** for W18-7a, Royal's access (CI #789 PASS on `f173525`): opened 2026-12-09. **Merged** (owner, 2026-12-09; head `7ed4599`; main `7a7ef31`).
  - **PR #114** for W18-8 AV-R4, the effects and sounds for Royal's 27 items (CI #791 PASS on `e356bf2`): opened 2026-12-09. **Merged** (owner, 2026-12-09; head `e356bf2`; main `d04f622`).
  - **PR #115** for the play notes after #114 (no Pin Caddy pocket preview in the shop; every late tally step keeps its sound, and the audio's repeat guard counts game time) (CI #794 PASS on `410ca04`): **merged** (owner, 2026-12-09; main `4ceca4e`).
  - **PR #116** for W18-8a to W18-8d (pins chosen on the Pins view; a stale web build reloads into the current one; "fell first" is the first pin struck; each League's kit picker opens on its own kit) (CI #798 PASS on `d6e49e4`): **merged** (owner, 2026-12-09; main `7cce653`).
  - **PR #117** for W18-8e, PERF-9 (one overlay per modded ball; the League carousel keeps loaded Leagues) (CI #800 PASS on `a9416d2`): **merged** (owner, 2026-12-09; main `138ae28`).
  - **PR #118** for W18-8f, SPREAD-2 (Spread pays only when both pins fall in one roll) (CI #802 PASS on `7896d8a`): **merged** (owner, 2026-12-09; main `e35eafb`).
  - **PR #119** for W18-9, WEB-SIZE (CI #804 PASS on `079f30b`), then W18-10, MUSIC-LOAD, and BAL-SEED (**CI #806 PASS on `721a066`**): **merged** (owner, 2026-12-10; head `92c764d`; main `d5c14b3`).
  - **Owner, 2026-12-08: "We shouldn't close this wave before we address all the other aforementioned issues."** Everything left open by W18-4 is now in the wave, before the close, numbered in the order of execution (renumbered 2026-12-08: AV-R3 W18-5, KIT-2 W18-6, KIT-1 W18-7, AV-R4 W18-8, WEB-SIZE W18-9, the close W18-10). KIT-2 and KIT-1 are no longer "recorded only"; KIT-2's loadouts are still proposed to the owner before they are written.
  - [x] **Royal's art, pack 1** (Nano; prompts 2026-12-07, integrated with W18-4): nine of the ten images in docs/art/briefs/ROYAL-NANO-prompts.md (four rival sheets, four plaques, the trophy, the nine rooms, DC-R1's and DC-R2's 13 items); raw sources kept as lossless WebP; J22L04ART (`shard: art`); docs/art/ASSET-LEDGER.md (source Nano). Image 10 (the Royal and Court Kits) moved to KIT-2.
  - [x] **W18-5, AV-R3, Royal's art pack 2** (DONE 2026-12-08; handoffs/AV-R3.md; league_royal_test, J22L04ART): the owner generated images 11 to 13 of docs/art/briefs/ROYAL-NANO-pack2-prompts.md in Nano; `tools/author_royal_art.py --pack2` cut them (each edge unmixed against its own cell's magenta, which varied) into `assets/items/royal/source.royal_items_2.png` and the ribbons `assets/clubhouse/ribbon.{head_of_the_table,one_shot,crown_jewels}.png`. All 27 Royal items now have icons, cards, frames and reduced-motion slots and `artwork` true; the Orb Ball and Signet Pin have in-play looks drawn in code (royal_identity.gdshader identities 6 and 7). Raw sources as lossless WebP; ASSET-LEDGER (source Nano). Effects and sound stay W18-8.
  - [x] **W18-5a, the Signet Pin redrawn in ivory** (DONE 2026-12-08; `author_royal_art.py --signet`, handoffs/AV-R3.md) (owner, 2026-12-08): Nano drew pack 2's Signet Pin with a marble body, too close to the Marble Pin. Prompt: "Fix 1" in docs/art/briefs/ROYAL-NANO-pack2-prompts.md; the owner generates it, and Claude replaces atlas cell 1 of source.royal_items_2.png and brings the in-play look (royal_identity.gdshader identity 7) back to ivory.
  - [x] **W18-6, KIT-2, kits with their own Leagues' items** (High; handoffs/KIT-2.md). **DONE (2026-12-08).** The loadouts are the owner's, from Claude's probes, with Mult Cap 25 and balance 24 of 24. The kits' art comes from the owner's Nano images K1 to K3, integrated by Claude (ASSET-LEDGER "W18-6, KIT-2").
    - **Owner's loadouts (2026-12-08, from Claude's probes):**
      - Neon Kit: Prism Pins at 7 and 10, two Glow, Hook and Spare Balls, $6.
      - Salvage Kit: Chain Pin at 5, Patched Pins at 7 and 10, two Hammer, Hook and Spare Balls, $6.
      - Royal Kit: Page Pins at 2 and 3, two Scepter, Hook and Hammer Balls, $5.
      - Court Kit: Throne head pin, Coffer Pins at 7 and 10, two Regent and two Scepter Balls, $10.
      - New title kits:
        - Afterglow Kit (`gate.neon_champion`): Tempo head pin, two Laser and two Oilskin Balls, $10.
        - Scrapyard Kit (`gate.salvage_champion`): Polished Pins at 1 to 3, Chain Pin at 5, two Rebuilt and two Hammer Balls, $6.
    - **Mult Cap 25** (owner): 20 failed the title floor with the new Royal Kit (5%), and 30 made Royal the easiest League.
    - `qa.py balance` 24 of 24. **Neon novice D1 sits at its 45% floor** (56% before); see the handoff.
    - **Kit art (done):** K1 (Royal and Court), K2 (Afterglow and Scrapyard) and K3 (the Salvage Kit revised), integrated 2026-12-08.
  - [x] **W18-7, KIT-1, kits carry across Leagues** (DONE 2026-12-08; handoffs/KIT-1.md; kit_carry_test, JKIT1, `qa.py kits`).
    - **Owner's rules:** another League's kits stay hidden until they carry. A starter kit carries "after 10 runs of D4 or more in its league, or a title in its league" (the Career counts `deep_runs`). A title kit carries once its gate is held.
    - **The picker:** the League's own kits, then the carried ones, each marked with its home League ("Afterglow Kit · Neon League").
    - **Saves:** a saved run keeps its kit (`kit_id` in the snapshot; before, a resumed run fell back to its League's first kit).
    - **Pairings:** 176 of 192 budget checks pass. The Court Kit is over the starter budgets in every League, at home included; the Scrapyard Kit and the carried Salvage Kit are next. **Owner (2026-12-09): "Let's accept the Court kit as a reward for now."** Title kits are rewards and are not held to the starter budgets; no loadout changed. **Recorded for later (owner):** "we might make Royal one of the last leagues you unlock so its kit doesn't throw off the balance of all leagues after it."
  - [x] **W18-7a, ROYAL-ACCESS, Royal opens on any two of the first three titles** (DONE 2026-12-09; handoffs/KIT-1.md, "Royal's access") (owner, 2026-12-09: "instead of requiring House title to unlock a 4th league (currently), it should be any 2 of the first 3 titles"). A League in the registry may name `access_count`, how many of its access gates it needs (all of them without one); Royal needs 2 of `gate.house_champion`, `gate.neon_champion` and `gate.salvage_champion`. `UnlockGraph.access_needed`, `access_met`, `league_open` and `opened_by` serve the graph's checks, the board's lock text ("Locked: Needs 2 of: …", then "Needs 1 more of: …"), the Clubhouse's ("2 of these: Win the House League; …") and the award page, which names a League for the run whose title opened it (House's single `opens` is gone). A title sheet reads "a step toward the Royal League". Tests: career_test (the count's validation and reachability), league_royal_test (each title alone, each pair, the award page), clubhouse_test, J22L04 (one title is not enough on the board) and J22L01 (the House title no longer opens Royal). Mutation: with the count ignored, unit fails (the count, board, Clubhouse and Royal checks); with `opened_by` not comparing before and after, it fails the award-page check.
  - [x] **PLAY-SPREAD** (owner's play notes, 2026-12-08; DONE): "After buying Spread, if the player attaches, but cancels picking a neighbor, the purchase settles as sold and the player never gets a chance to pick a neighbor. Canceling should back up to allow the player to choose the pin to attach." Spread offered for a rack pin now asks for its neighbour before it is bought (`throw_lab._ask_buy_link`, `RunInventory.reach_choices`). Picking the neighbour buys, fits and links it in one saved transaction; Cancel goes back to the pin picker with nothing bought. The ask at the next shop stays for a Spread whose link was lost by moving it. J05 checks Cancel backing up (nothing bought, the offer unsold), then the purchase at its price with its link. J03C24 checks that the rack map closes after the purchase. Mutation: without the back-up, J05 fails three checks.
  - [x] **W18-8, AV-R4, effects and sound for Royal's items, Royal's music and the phone check** (Claude, as W17-2 was for Salvage's mastery items; closed 2026-12-10 when the owner moved to the close, with the unconfirmed phone checks carried into Wave 19's owner item):
    - **activations and sounds for the 27 items (DONE 2026-12-09; handoffs/AV-R4.md; JAVR4A–D):** `royal_events.gd` projects each item's paid resolver events (the Decree's doubled payment, the Page's copied spot); `royal_glyph.gd` draws the item's icon with a gold motif and the payment, still under Reduced Motion; counted spots ring on the score rack; `royal_shop.gd` cues the Royal Warrant's first offers and the Treasury's added interest; Second Audience and Royal Decree also cue when played. 27 original foley sounds (`tools/author_royal_audio.py`; ASSET-LEDGER "W18-8"); `effects_audio` on. The kits have no ability, so no cue, as for every kit;
    - **Royal's music (done 2026-12-09):** the owner's `source/royal.mp3` had been in the repository since 2026-11-20, and E22-L04 missed it. It is now a seamless loop, `assets/audio/music/royal.ogg`, and `Soundtrack.TRACKS["league.royal"]` (ASSET-LEDGER "Royal League music"). Folded in from the owner's part (owner, 2026-12-09);
    - **the owner's phone check** of the Royal League, with the carried Wave 17 checks (owner, 2026-12-09: part of W18-8).
  - [x] **W18-8a, PIN-PICK, pins are chosen on the Pins view** (DONE 2026-12-09; handoffs/PIN-PICK.md; J03C06, J03C27, J03C32, JAVS4T*) (owner's play notes, 2026-12-09, on Royal Decree's list of ten pin buttons: "no feature should ever use this format of selecting a pin again unless explicitly requested … use the pin view and modify it as needed"; and "the pin view shouldn't show pins not currently up in-game unless it makes sense for the mod/feature"). Royal Decree, Nudge, Reserve Call and Strip and Refit ask on the Pins view (`PinsView.open_pick`): only the places the question allows can be tapped, a tap reads the pin, a named button answers (Double, Move Here, Swap In, Refit). The pins down this roll show as empty spots in play, in a question and in the hand's Pins view; Strip and Refit, which lasts the run, keeps the full rack. Recorded under "Standing user preferences".
  - [x] **W18-8b, WEB-VER, a stale cached web build reloads into the current one** (DONE 2026-12-09; handoffs/WEB-VER.md; JW01 in CI #797) (owner's play note, 2026-12-09: the game restarted mid-run in Royal and came back as a build from before 2026-12-05, without the carousel or the Royal League). Each deploy is stamped with its version; the page checks it at launch and, on an older build, reloads into the current one before the game starts, keeping the saves; a browser test serves an old build.
  - [x] **W18-8c, FIRST-STRUCK, "fell first" is the first pin struck** (DONE 2026-12-09; handoffs/FIRST-STRUCK.md; mechanics_c29_test, simulation_test, J03C29) (owner's play note, 2026-12-09, a Herald strike halved as "pin 3 fell first, not the head pin": "it definitely did"). The first pin down was the first to tip past 45°; a head pin driven straight back tips after the 3-pin the ball meets next. The knockdown log now keeps each pin's first contact (`struck`, optional in the schema), and `FrameBuilder.first_fallen` takes the pin struck first among those knocked down (a tie, or a log saved before, keeps the knockdown order). It serves Court Order, Spearhead and the head-pin items. On 48 Jolt rolls the head pin led 20 times before, 31 after. `qa.py balance` 24 of 24 and `slice` PASS.
  - [x] **W18-8d, KIT-DEF, each League opens on its own kit** (DONE 2026-12-09; JKIT1) (owner's play note, 2026-12-09: "Kit dropdown menu should default to that league's kit—sometimes defaulting to House for Royal league."). The picker kept the kit id chosen on the last League, and House's kit, once it carries, is listed on Royal's picker too, so the carousel brought it along. A choice is now kept for the League it was made on (`kit_choices`, this session): each League opens on the kit last chosen there, else its own first open kit. JKIT1 turns from House (the Afterglow Kit chosen) to Neon, which opens on the Neon Kit, and back, where the Afterglow Kit is still chosen. **Mutation:** keying the choice by the previous League fails JKIT1. JKIT1, J22L02, J22L04, J11, unit PASS.
  - [x] **W18-8e, PERF-9, the owner's phone log of 2026-12-09** (DONE 2026-12-09; handoffs/PERF-9.md; perf9_test) ("Let's do one more perf eval before W18-9"; play note: "The ballast ball mod also creates latency when the ball is rolled"). Two causes found and fixed; neither tried on a phone.
    - **A ball modification's overlay was added every frame to a ball outside the tree.** The overlay named itself in `_ready`, which waits for the tree; the rolling ball is outside it while you aim, and the aim ball while it rolls, so the lookup missed it and added another each frame. They all entered the lane at the release. Desktop, one roll with Ballast: 39 overlays and 803 meshes before, 1 and 81 after; draws while rolling 913 → 223. Any ball modification with art did this. The log's 4,444 draws, its 1,100–1,450-draw shops and match intros, the `launch` frames (130–200 ms) and, likely, the 5–9 s stalls after the release with the lost contexts (PERF-7, PERF-8) follow from it.
    - **Each turn of the League carousel read and checked the whole catalogue again** (the menu's 250–300 ms frames). The catalogue is read and validated once, a League's set is kept and handed out as a copy, a League's kits are kept, and a turn does not rebuild the Career line and the board's records. Desktop turn: 58–95 ms (growing) → 8–13 ms.
    - **Left for the next phone log:** shop openings (120–550 ms on the phone, under 4 ms on desktop at Low) and new roll or next match (0.5–1.4 s, part of it the overlays above).
  - [x] **W18-8f, SPREAD-2, Spread pays only when both pins fall in one roll** (DONE 2026-12-09; mechanics_c24_test, card_view_test, salvage_s2_events_test) (owner, 2026-12-09: "Does Spread mean both pins have to be knocked down to get the +10? If not, I would like to add that caveat and make that clear in the language on the card"; the +10 on each, and "they both have to fall in the same roll"). Before, its pin and the linked neighbour each paid +10 when it fell. A new condition, `linked_fallen` (`true` in the catalogue; FrameBuilder writes the linked spot on each side), pays each +10 only when both are down in the same roll; an unlinked Spread pays nothing. The card reads "+10 Value · Both down, same roll", the rules "+10 Value when down (with its linked pin, in the same roll)", and its trade-off starts "Pays only when its pin and the neighbour it links to fall in the same roll". The paid-effect cue (AV-S2) matches the item with any linked spot. **Mutation:** pins down in different rolls counted as together fails mechanics_c24. unit, content, J03C24, J03C25, J03C27, J22L03, JAVS2 (rendered), JAVS2S, JAVS2B and `balance` (Salvage within its budgets) PASS.
  - [x] **W18-9, WEB-SIZE, the Web pack measured** (DONE 2026-12-09; handoffs/WEB-SIZE.md): `qa.py web` prints `index.pck`'s size on its PASS line, and `qa.py batch` (CI) carries it onto its own. **index.pck 57.65 MB of 60 MB** (JW01 PASS locally, WEB-VER's checks included; CI #804's log reads `PASS 82 s python3 tools/qa.py web · index.pck 57.65 MB of 60 MB (57,648,988 bytes)`). Royal cost about 7.4 MB in all: 59.89 MB once live (W18-4, +3.24 of art), 53.83 MB after CI #776 took the House and Neon WAV loops out of the Web export (−6.78) with pack 2 (+0.66), then Royal's track (+3.23) and the kits' art (+0.66). Music is 20.1 MB of the pack (seven OGG tracks at 160 kbps). **For the owner:** 2.35 MB is left, and a League has cost about 7 MB; options for later: raise the budget, encode the music lower, or PACK-B.
  - [x] **W18-10, MUSIC-LOAD, League tracks fetched on the Web; the League's loading screen** (DONE 2026-12-09; handoffs/MUSIC-LOAD.md; music_load_test, JLOAD, JW01) (owner, 2026-12-09: "Initial preload could just grab the clubhouse music, then maybe a thematic preload screen for each league to get that music"; "the league preload screen could be used to give the stage time to render as well before showing it"; "Run it now in this wave"; "Don't tell the player what you're preloading. But feel free to include thematic, quirky quotes or statements"). The Web pack keeps only the Clubhouse track: **index.pck 40.13 MB** (was 57.65; budget lowered from 60 to 45 MB). `tools/web_music.py` copies the six other tracks (17.05 MB) beside the page as `music/<file>?v=<version>` (the file's SHA-256, checked against `Soundtrack.VERSIONS`); `MusicFetch` fetches the League's track first when a run starts, then the Championship's and the Awards'; the service worker keeps them in their own store (`Roguewood-music`, left alone by deploys; the first worker now claims the page so the first visit's tracks are kept). On the Web, Start Run, Continue and Retry in a League open **the League's loading screen** (its room, trophy and colours; a ball rolling to a pin; a League quip, never what it waits for): it lifts once three frames of the stage have drawn behind it, the track has arrived and 0.6 s have passed. Slow or offline, **Play Now** appears once the stage is drawn (or after 5 s) and the music fades in when it arrives. Natively every track is in the game and the screen shows only when a test asks (`loading_always`), so the other journeys keep their timing. **JW01** (browser): the screen, the fetched House track playing at the reveal (53 frames drawn first), the background tracks and the store; Continue lifts at 0.6 s with the stored track. **Mutation:** lifting without the track fails JLOAD. **Not tried on a phone**, and boss lanes are not pre-warmed.
  - **CI #805 on `cee98b0` (W18-10):** 113 of 114 PASS (JW01 `index.pck 40.13 MB of 45 MB`, JLOAD both); `balance` failed on "neon novice smart D1 = 0.45 (budget 0.45..1)". **Cause, older than W18-10:** the smart buyer's frame valuation (`tools/slice_strategies.gd` `_frame_value`, since E24a) drew each accuracy grade from a new, randomly seeded generator, so one commit gave 0.50 and then 0.435 locally. **BAL-SEED:** a fixed seed per valuation play; two Neon novice runs are now identical (D1 0.517); `qa.py balance` 24 of 24 locally and in CI #806. PR #119 carries it.
  - [x] **W18-10a, LOAD-FIX, the League loading screen on the owner's phone** (DONE 2026-12-10; handoffs/MUSIC-LOAD.md; JLOAD, JW01) (owner's play notes, 2026-12-10: "League loading screen just sits at halfway and never moves. Also, give 10 seconds for each quote, they're going by too fast to even read."). Two causes, neither reproducible here (the live site is not reachable from this container, and JW01 runs Chromium): (1) **the service worker waited for its stored copy of a track before handing the track to the game.** Chrome buffers a split stream; Safari can hold one branch until the other is read, which would leave the game's request hanging. The copy is now stored alongside (`event.waitUntil`), never first. (2) **the ball's second half moved only with the track's known size**, so with none it sat at halfway; it now creeps toward the pin while the track comes (never reaching it). Quotes hold 10 s (was 4). JLOAD holds the fetch 10.5 s: the ball keeps rolling short of the pin, the quote stays 10 s and then changes, Play Now at 5 s. **Mutation:** without the creep, JLOAD fails at "0.50, then 0.50" (the owner's symptom). JW01: a launch-check reload during a page read (WEB-VER's lagging-server step failed once locally, then passed) is now read again on the new page.
  - **PR #120** for W18-10a, LOAD-FIX (CI #808 PASS on `c1da83f`): **merged** (owner, 2026-12-10; head `b686f75`; main `75a5cf2`).
  - [x] **W18-10b, WEB-POST, one post-export step for every Web build** (DONE 2026-12-10; handoffs/MUSIC-LOAD.md) (owner, 2026-12-10: the League tracks played from khoix.github.io but answered 404 on khoix.net; the owner's local agent found that the production host builds with its own exporter (`npm run build`, Godot's export swapped into the served folder; its package.json and server are outside this repository), which never ran the post-export steps listed in `qa.py web` and web-preview.yml: no `music/`, no `version.json`, the `__RW_BUILD__` placeholder left in the page, Godot's own service worker). **`tools/web_post.py <export dir>`** runs WEB-SW1, WEB-VER and MUSIC-LOAD in order, then checks its own output (every Web-only track in `music/` at the repository's size, `version.json` matching the page's stamp, no placeholder, the worker's WEB-SW1 and music store) and exits non-zero on any gap, so a host can keep the previous build live. It refuses an export it has already processed. `qa.py web` and web-preview.yml call it instead of listing the steps; AGENTS.md records that anything fetched beside the page is made there. Needs python3 (standard library) and the repository checkout; git optional (else `$GITHUB_SHA`, else "local"). Checked: a fresh export into a scratch folder, run from another directory, is ready to serve; a second run is refused; a removed track is reported; JW01 PASS. **For the owner's host:** its exporter runs `python3 tools/web_post.py <scratch folder>` before the swap.
  - **PR #121** for W18-10b, WEB-POST (CI #810 PASS on `ec2e41c`): **merged** (owner, 2026-12-10; main `c34330e`). The owner's host is to call `web_post.py` from its exporter (instructions given to the owner's local agent).
  - **The owner's host runs WEB-POST** (owner, 2026-12-10): its exporter calls `python3 tools/web_post.py <scratch folder>` before the swap and keeps the previous build on a non-zero exit; on khoix.net `music/house.ogg?v=169634cd4255` answers 200 (audio/ogg, 3,124,769 bytes, sha256 matching), `version.json` matches the page (`c34330e-20261210034757`), the manifest is JSON. Its first build failed in `web_sw.py` on the host's Latin-1 locale and left the old build live.
  - [x] **W18-10c, WEB-UTF8, the Web scripts read and write UTF-8 whatever the locale** (DONE 2026-12-10; handoffs/MUSIC-LOAD.md): every `read_text()`/`write_text()` in `tools/web_*.py` passes `encoding="utf-8"`. Checked: a fresh export, `web_post.py` under an ASCII locale (`LC_ALL=C PYTHONCOERCECLOCALE=0 python3 -X utf8=0`) fails before (UnicodeDecodeError, byte 0xe2) and is ready to serve after; `web_textures.py --check` passes there and regenerating changes nothing.
  - **PR #122** for W18-10c, WEB-UTF8 (CI #812 PASS on `b6a2d3d`): **merged** (owner, 2026-12-10; main `cd8671b`).
  - **The owner's W18-8 phone check, 2026-12-10:**
    - The pin picker and tally sounds are good, and so are the loading screens.
    - Owner: "No significant lags observed". The Performance log they sent runs from 2026-12-07 to 2026-12-09 23:48. Its last WebGL context loss is on 2026-12-07, before PERF-9 merged (2026-12-09). The 12-09 entries show the known first-aim hitch at run start (0.4 to 0.8 s) and shop opens of 0.1 to 0.3 s. The log has no 2026-12-10 entries, so it says nothing of today's build (each site, khoix.net or github.io, keeps its own log).
    - The owner asked for ABOUT-1 (W18-10d).
  - [x] **W18-10d, ABOUT-1, the About page and the build version check** (DONE 2026-12-10; handoffs/ABOUT-1.md; about_test, JABOUT, JW01) (owner, 2026-12-10: "add a build version check. Also an about page to the hamburger menu where I can see version details"):
    - The Clubhouse menu's About shows the version (WEB-VER's commit), the build time (UTC), platform, engine, graphics adapter, save formats and the page's last self-update.
    - Opening it checks the server's `version.json`: latest, newer (Update Now: saves the settings, then WEB-VER's reload path) or offline. An unstamped build says it doesn't check.
    - The head include's `rw-version` script now gives `rwCheckVersion()` and `rwUpdateNow()` beside its unchanged launch check.
    - Checked:
      - unit and JABOUT (plain and rendered), in portrait and landscape;
      - JW01's Update Now reloads once into the server's build, keeping the data; offline is reported;
      - J11, J11ART, JDATA, JTUT, JUI87, JLOAD and content pass;
      - the mutations fail JABOUT.
  - **PR #123** for W18-10d, ABOUT-1 (CI #814 PASS on `02a9571`): **merged** (owner, 2026-12-10).
  - [x] **W18-10e, BETA-1, "Beta" by the logo on the GitHub preview** (DONE 2026-12-10; handoffs/BETA-1.md; about_test, JABOUT, JW01) (owner, 2026-12-10: "Beta" under the Roguewood title of the loading screen, the title screen and the Clubhouse, "bottom right, near the D"):
    - `web_post.py --label=Beta` (web-preview.yml only; production passes none) writes `window.rwLabel`.
    - The loading screen's `rw-label-js` and `beta_badge.gd` on the title's and the Clubhouse's logos place it under the D, at the lettering's right end.
    - `qa.py web` builds labelled, as the preview does.
    - Checked: unit, JABOUT (plain and rendered), JW01 (the loading screen's label within 3 px of the D's right end; the title and the Clubhouse carry it), J11, J11ART, JUI87 and content; an unlabelled export carries an empty label.
  - BETA-1: CI #816 PASS on `b473141`.
  - [x] **W18-10f, UI-95, an unlock that adds no item shows what it awarded** (DONE 2026-12-10; clubhouse_test) (owner, 2026-12-10, of Latest Unlocks' "The House champion cleared": "Should the house cleared one have an icon?"): `ClubhouseModel.award_asset`: a rival's first clear shows its plaque (else its League's trophy), a title the League's trophy, a goal its ribbon. Checked: every rival, title and goal in every League resolves to art that exists (unit); a rendered board shows the Custodian's plaque beside "The House champion cleared"; J11, J11ART pass.
  - **PR #124** for W18-10e BETA-1 and W18-10f UI-95 (CI #817 PASS on `7a3dbba`): **merged** (owner, 2026-12-10; main `7600935`).
  - [x] **W18-11, close Wave 18** (DONE 2026-12-10; "Wave 18 close" below): Codex's branch had nothing new; the full local matrix; the closing record; the Wave 19 claims and checklist; docs/prompts/claude-wave19-session.md.

## Wave 17 close
- **Wave 17 closed** (Claude, 2026-12-07), on `claude/roguewood-build` after PR #104:
  - **Codex's branch:** nothing new to merge (`codex/roguewood-build` at `251ef3f`, 2026-12-05, already in; AV-S3 and part of AV-S4).
  - **Full local matrix: 450 of 450 PASS** (2026-12-07; 215 test-minutes).
  - **Done in Wave 17:**
    - the owner's play notes (PERF-7, UI-55 to UI-95, DATA-1, QA-9, QA-10, PERF-8, WEB-SW1, PWA-1 and the rest in docs/ROADMAP.md's Wave 17 row);
    - E18-C29 (Royal's rules and lanes) and DC-R1 (Royal's unlock spine, E18-C30);
    - Salvage's art finished, 32 of 32: Codex's AV-S3 and most of AV-S4, then Claude's W17-1 (AV-S4's rest) and W17-2 (AV-S5's effects and sound, with the painted art made outside Codex); W17-3 (no payout cue for money the house keeps).
  - **Carried into Wave 18:** Royal's rivals and theme (not started in Wave 17), now split between Codex and Nano.
  - **Still open, not blocking the close:** the owner's phone checks; PERF-7's cause unconfirmed; PACK-B and PERF-5 (proposed, awaiting the owner).

## Wave 16 close
- **Wave 16 closed** (Claude, 2026-12-03), on `claude/roguewood-build`:
  - **Codex's branch merged** at `c8c667d` (`codex/roguewood-build` `ac99059`): AV-S1 and AV-S2 DONE (handoffs/AV-S1.md, AV-S2.md, WAVE16-CODEX.md).
    - Salvage's first twelve items have painted art, activations, reduced versions and sounds; their art and effects flags are on.
    - Eleven art-shard journeys (JAVS1…, JAVS2…). The Web pack is 56.1 of 60 MB.
  - **Codex's three text notes, fixed at the close** (CardView.summary, the catalogue):
    - Gold Ball's card reads "+$1 / Per 3 pins · max $3" (it said "Per pin this roll").
    - True Rail's reads "Holds the line / On Warped Boards" (it said "Spin response").
    - Spread's reads "+10 Value / Its pin + a neighbour", and its tradeoff says the link belongs to the rack spot.
    - card_view_test holds all three.
  - **Full local matrix: 357 of 357 PASS** (2026-12-03; 186 test-minutes), on the merge with Codex's eleven new art journeys.
    - The three card-text fixes landed while it ran, so the journeys that show those cards were run again on the final tree: unit, content, J03C24, JAVS2, JAVS2B and JAVS2S (both modes), J05, J22L03: 12 of 12 PASS.
  - **Done in Wave 16:** E17-L04 (the Royal spec), E24a (targets and prices), UI-53 (the Pins view, the card pull), UI-54 (League-styled Division signs), and Codex's AV-S1 and AV-S2.
  - **Still open, not blocking the close:**
    - the owner's phone checks of UI-53 and UI-54, and of E24a's balance in real play;
    - Codex's note that the Tin Pin's payout reads oddly under Frugal (AV-S2.md, Session 20), to look at in Wave 17;
    - PACK-B and PERF-5 (proposed, awaiting the owner).

## Wave 17 claims (coordinator: Claude, 2026-12-03)
Base: `claude/roguewood-build` at the "Wave 16 closed" commit. Codex merges it into `codex/roguewood-build` with a merge commit before starting (prompt: docs/prompts/codex-wave17-session.md). Proposed at the close; the owner may reorder.
- **Claude, in order:**
  1. **E18-C29, Royal's rules and lanes** (High, as E18-C20 was for Salvage):
     - the rules One and Done, Mult Cap and Court Order;
     - the lanes Brass Inlay (`lane.centre_strip`) and the Crowned Lane (`lane.crown_drift`), measured against the physics digest, with code-drawn finishes;
     - the frame facts Royal's items need: the first pin down, a pin's rack spot, a Charm's slot in the row (C3), and a pin copying a neighbour's Value (P4);
     - mechanism journeys on a Royal fixture League.
  2. **DC-R1, Royal's first item batch** (Medium–High): the unlock spine (each rival's first clear, the champion's, the title's), as DC-S1 was for Salvage.
  3. **The Tin Pin under Frugal** (Low): look at Codex's note and fix the text if it is wrong.
- **Codex (painted art):**
  - **AV-S3:** Salvage's six initial Charms (E17-D20).
  - **AV-S4:** the repair pieces and upgrades (E17-D21, E17-D22), with the Salvage Kit's card.
  - **AV-S5:** the eight mastery items and the three goal ribbons (E17-D23).
  - **Then:** Royal's rivals (E21-R11 to R13 and the champion) and Royal's painted theme (E22-L04-ART), from handoffs/E17-L04.md. These may carry into Wave 18.
  - **Salvage first** (owner, 2026-12-03, "Shouldn't Codex be finishing the Salvage art first?"): Salvage's art is the wave's goal. 11 of its 32 items are painted; Royal's art starts only after AV-S3 to AV-S5 are pushed with every Salvage item's art flags on.
- **Added from the owner's play notes (2026-12-03), Claude, before the list above:**
  - **Second notes (2026-12-03, after PR #77):**
    - **UI-58:** the boss emblem sat over the Division sign's lettering. DONE: two emblems flank the sign (handoffs/UI-58.md).
    - **UI-59:** throw settings were lost on restart. DONE: saved in settings.json beside the saves (handoffs/UI-59.md).
    - **BAL-S5:** Salvage's Division 5 boss (Grimewell, Dull Pins on Grit) was too hard: the simulation agreed (novice / average / accurate lost 53 / 34 / 15% of the runs reaching it). DONE: Dull Pins now takes a quarter off pin Value (×0.75), the owner's first option; the losses fall to 33 / 11 / 10% (`qa.py balance`) and every E24a budget holds (handoffs/BAL-S5.md).
    - **UI-60:** the offer's effect line (owner's screenshot of the Glass Pin). DONE: no second "when down" for an effect without words of its own; the effect at the title's size, no longer read as the kind line (handoffs/UI-60.md).
    - **UI-61:** lane conditions were hard to see before a throw. DONE: a Lane button beside Pins opens the lane from above (oil, dry backend, Grit, Warped Boards and its push, Narrow Lane, with the rules in force); the pile counts are gone; JUI61 (handoffs/UI-61.md). E18-C29 adds Royal's lanes to it.
    - **UI-62:** the Metronome's tick and Steady Hand's marker were drawn beside the ball while aiming. DONE: a status row at the hand's top left holds them (a placement change in AV-N4's presentation, Codex's lane; art unchanged) (handoffs/UI-62.md). Any later aiming marker goes in `card_hand.status_row`.
    - **PR #78 merged** (owner, 2026-12-03; main `90f4538`): UI-58 to UI-62 and BAL-S5. Fast-forwarded into `claude/roguewood-build`.
  - **Third notes (2026-12-03, after PR #78):**
    - **UI-63:** the Lane view drew from the map's left edge. DONE: the drawing is centred (handoffs/UI-63.md).
    - **UI-64:** League's End showed only each match's score. DONE: each chip shows its frames' marks (X, /, the pins down) under the score; marks are saved with the match (handoffs/UI-64.md).
    - **PR #79** merged (owner; main `8f6dbb7`), opened 2026-12-03 for UI-63, UI-64 and Codex's updated brief (CI PASS on 8e0ab52; 45533ad is docs only).
  - **Fourth notes (2026-12-04, after PR #79):**
    - **UI-65:** League's End's matches grid was Divisions down, kinds across, and scrolled with the page. DONE: the matches sit in their own thin brass frame, kinds down a fixed column, Divisions across and scrolling sideways; larger score text; the portrait shrinks before the page would scroll (handoffs/UI-65.md).
    - **UI-66:** with too few Divisions to span the frame, the chips widen to fill it (handoffs/UI-65.md).
    - **PR #80 merged** (owner; main `90ca3aa`): UI-65 and UI-66. Fast-forwarded into `claude/roguewood-build`.
    - **DATA-1:** the owner asked to export and import player data between games, from the hamburger menu, as a file download and upload. DONE: Menu > Player Data in the Clubhouse; the Career, the run and the settings in one JSON file; checked whole and described before Replace My Data; JDATA (three restarts) and JW01's browser download and file picker (handoffs/DATA-1.md). CI passed on 4900312; PR #81 opened.
    - **PR #81 merged** (owner; main `e5c6530`): DATA-1. Fast-forwarded into `claude/roguewood-build`.
    - **UI-67:** the owner asked for Reset on the Player Data page and pop-up confirmations instead of a button that changes to "Press Again". DONE: one pop-up (Cancel focused; Escape or a tap outside cancels) for Reset My Data, the match menu's Clubhouse and Restart Run (handoffs/UI-67.md).
    - **UI-68:** the owner asked League's End's matches to open and visibly scroll to the last Division. DONE: a beat at D1, then a 0.9 s glide to the last Division; reduced motion jumps; a touch stops it (handoffs/UI-65.md).
    - **UI-69:** the Lane and Pins views' captions were set from the left. DONE: both centred; the Lane view's in a thin brass frame (handoffs/UI-69.md).
    - **PR #82** opened for UI-67, UI-68 and UI-69 (CI PASS on a7eb0c1). UI-70 (the Pins view's reserves) waits on `claude/roguewood-coordinator-builder-inu2hb` (7a82427) for the next PR, at the owner's request.
    - **PR #82 merged** (owner; main `991358a`). Fast-forwarded, then UI-70's branch merged in (`c0acf5d`).
    - **UI-70:** the Pins view's reserves looked like the rack's slots. DONE: drawn as a bench, a plain sea-glass outline with sea-glass numbers (handoffs/UI-70.md).
    - **UI-71 to UI-74** (the owner's phone notes): the tally log one size for every frame (it was fitted to each frame's lines); "Select discard:" on one line; "Reward already earned in an earlier run." instead of "First clear: already cleared"; the Matches name column lighter, with a right line (handoffs/UI-71.md).
    - **PR #83** opened for UI-70 to UI-74 (CI PASS on 31cc17d).
    - **PR #83 merged** (owner; main `b7e2add`). Fast-forwarded into `claude/roguewood-build`.
    - **UI-75:** the owner asked for the League choice as a looping carousel of themed title cards, and Continue and New Run on one row (Start Run alone when no run is saved); previewed locally and approved first. DONE: `LeagueCarousel` (swipe, tap, arrows, keys; it wraps round), each League's card in its own look with its trophy and first room; the hidden League list stays the record of the choice (handoffs/UI-75.md).
    - **PR #84** opened for UI-75 (CI PASS on 1330048).
    - **PR #84 merged** (owner; main `c9f7840`). Fast-forwarded, then UI-76's branch merged in.
    - **UI-76:** the owner found the shop's placement sheet ("Set the Prism Pin") still drew the reserves like the rack: UI-70 had changed only the in-match Pins view. DONE: the sheet's reserve tiles use the same bench look (handoffs/UI-70.md).
    - **UI-77:** the owner's notes on the new board: Continue and New Run should look the same height, and a drag starting on the cards could not scroll the page. DONE: the outlined button takes the brass plate's lip and shadow; the play card and the cards pass touches to the page's scroll (handoffs/UI-75.md).
    - **PR #85** opened for UI-76 and UI-77 (CI PASS on 0c6e2d6).
    - **PR #85 merged** (owner; main `67bf8e3`). Fast-forwarded into `claude/roguewood-build`.
    - **UI-78:** the owner found Continue changed height when the cards turned. Each turn rebuilt the menu, and the brass style's passing 26-pt font grew Continue to 88; it kept that size when its font went back to 20, while the row stayed 74. DONE: the styles take their final font size at once and the row lays out again; J22L02 checks the heights after the cards wrap (handoffs/UI-75.md).
    - **PR #86** opened for UI-78 (CI PASS on 3785b34). UI-79 and UI-80 wait on `claude/roguewood-coordinator-builder-inu2hb` (905c9c9) for its merge.
    - **PR #86 merged** (owner; main `0ac2bdf`). Fast-forwarded, then the UI-79 and UI-80 branch merged in.
    - **UI-79:** the owner asked for the shop's Next line styled minimally, and the frame review's tally log darker with a hairline edge; three ideas were previewed locally, then a mix. DONE: a brass-edged bar with NEXT, the match and its rival, the target and lane as pills (one line with only a target); the log on a dark inset (handoffs/UI-79.md).
    - **UI-80:** the owner asked for the Value × Mult total and the Frame line to be more than plain text, centred. DONE: a FRAME plaque and the mark in its colour, centred on the panel; Value and Mult right-aligned with units over a brass rule and the total on a brass plate (handoffs/UI-79.md).
    - **PR #87** opened for UI-79 and UI-80 (CI PASS on f5d7e15).
    - **PR #87 merged** (owner; main `cc84a0d`). Fast-forwarded into `claude/roguewood-build`.
    - **Codex's Wave 17 art integrated** (2026-12-05; Codex is out of tokens until 2026-12-10): `codex/roguewood-build` at `251ef3f` merged cleanly. 11 more Salvage items have both art flags on, **22 of 32**: AV-S3's six Charms (Tin Tally, Rubber Band, Cast Iron, Workshop, Bare Metal, Scrap Dealer) DONE; AV-S4's Patched Pin, Patch, Quick Fix, Strip and Refit and Elbow Grease DONE. Repair Bench, Scrap Stall and the Salvage Kit have their painted cards only (flags off); AV-S5 not started. Resume: handoffs/WAVE17-CODEX.md. Checked after the merge: unit, content, J05, J03C17, J03C26, J03C27 and 12 AV-S3/AV-S4 journeys (four rendered) PASS.
    - **QA-9:** "E12 motion review" had failed on every Codex push since Codex merged UI-59: the four motion modes shared a save, and UI-59's saved settings let the second mode's Assist tap turn Assist off. DONE: each mode starts from its own save (handoffs/QA.md).
    - **UI-81:** the owner asked whether the effect was cut off on most cards: 41 of 157 faces ended in "…". The owner chose shorthand over wrapping or smaller text, with the full rules left to the tap preview. DONE: 42 cards have a short face line ("Per Sweet+ roll", "Lifts Rust", "Rarer offers"); unit measures every card's face so none is cut again (handoffs/UI-81.md).
    - **PR #88** opened for Codex's Wave 17 art, UI-81 and QA-9 (CI PASS on 8be14b1, Bootstrap #713).
    - **PR #88 merged** (owner; main `265fc0d`). Fast-forwarded into `claude/roguewood-build`, and UI-82 merged in from `claude/roguewood-coordinator-builder-inu2hb`.
    - **UI-82:** the owner asked that Value and Mult not shift up when the total appears. DONE: the rule and the total's plate hold their place, unseen, from the chain's first step; J03C17 checks Value's height at step 1 against the end (handoffs/UI-82.md).
    - **QA-10:** the owner asked for more CI savings ("One of the last ones was 1h26m long") and chose three of the five found (handoffs/QA.md). DONE: CI's list moved to `tools/ci_suites.yml`; each job runs its share three at a time; art is two jobs; code that already passed is not tested again. Not chosen: the Neon art journeys' headless frame sleep (Codex's files) and `balance`'s run-to-run variation (0.27–0.52 on the same code; it failed main's #711). CI #719 PASS in 27 min (was 85–90; #715 and #716 hit the 90-minute limit); #720, the same commit on the side branch, skipped its tests in 19 s.
    - **PR #89** opened for UI-82 and QA-10 (CI #719 PASS on `aeee7ea`).
    - **PR #89 merged** (owner; main `ad2846f`). Fast-forwarded into `claude/roguewood-build`.
    - **UI-83 and UI-84:** the owner asked for Value and Mult to pulse each time they rise, then for Value and Mult (not the total) at 1.2×. DONE: a changed number swells to 1.35× and settles within its step; Value and Mult at 1.2× the counters' size; J03C17 checks both (handoffs/UI-83.md).
    - **PR #90** opened for UI-83 and UI-84 (CI #722 PASS on `ddd9bcf`, 21 min).
    - **PR #90 merged** (owner; main `6fbf355`). Fast-forwarded into `claude/roguewood-build`.
    - **Art generator test** (owner, 2026-12-06; Codex out of tokens until 2026-12-10): the owner asked for an alternative to ChatGPT's image allotment. Three one-try tests in Google's Nano Banana Pro (Gemini 3 Pro Image) from Codex's briefs: Tin Tally from two Salvage Charms as style references, Scrapjack's Champion as an edit of his sheet, and all six Salvage Charms on one sheet from other Salvage items. Content, set consistency and character likeness held; the single-item test was pixel-true, the six-Charm sheet drifted to smooth painting, so the prompts now ask for hard pixel steps and silhouettes readable at 44 px.
    - **AV-S4 (rest) and AV-S5 reassigned to Claude** (owner, 2026-12-06, "give it a shot at finishing the Salvage artwork"): Repair Bench, Scrap Stall and the Salvage Kit's effects and sound (their cards are Codex's); the eight mastery items' art, effects and sound; the three goal ribbons. Images: Nano Banana Pro, generated by the owner from Claude's prompts; each is reviewed in the real game before commit. Provenance in docs/art/ASSET-LEDGER.md as Google-generated. Codex starts Royal (E21-R11) on its return if all 32 are finished (docs/prompts/codex-wave17-session.md).
    - **Codex's prompt** updated for what changed since Wave 16's close (docs/prompts/codex-wave17-session.md); Codex had not started Wave 17.
    - **PWA-1** (owner, 2026-12-06, "make this app PWA compatible", in a PR of its own beside the Salvage art): DONE. Godot's PWA export is on: a manifest (Roguewood, standalone, any orientation), 144/180/512 px icons, an offline page, and a service worker that stores the engine and the game so it starts offline. A launch script applies a waiting newer build, so a Pages deploy runs from the second launch. JW01 checks the manifest, the store and an offline start (handoffs/PWA-1.md). Not tried on a phone.
    - **UI-85** (owner, 2026-12-06; demo approved): DONE. Royal, Spectral and Foundry follow the live Leagues on the carousel as Coming Soon cards (not enterable; the board keeps the last live League; Continue still works). The Clubhouse's dark tones ease into the highlighted League's colours (Neon violet, Salvage warm charcoal; House and Coming Soon keep the House's), by a full-screen grade that leaves the cards in their own dress. J22L02 and J22L03 check both (handoffs/UI-85.md).
    - **PR #91** opened for PWA-1 and UI-85 (CI PASS on `756d018`).
    - **PR #91 merged** (owner; main `3847718`, at `3ce210d`: PWA-1 and UI-85). Merged into `claude/roguewood-build`. The AV-S5 art merge below came after its head, so it goes to main with E18-C29 in the next PR.
    - **AV-S5's art** (the eight mastery items and the three goal ribbons, handoffs/AV-S5.md) merged into `claude/roguewood-build` from `claude/roguewood-coordinator-builder-inu2hb` (`6770198`), meant for PR #91 (owner, 2026-12-06: "You can commit/PR everything now"). Checked on the merge: unit, content, J11, J22L03, J03C28, JAVS5C, JAVS5P, JAVS5B and JAVS5S PASS. Salvage: 30 of 32 painted, 22 of 32 with both flags; the effects and sound of Repair Bench, Scrap Stall, the Salvage Kit and the eight mastery items remain (Claude, after E18-C29 unless the owner reorders).
    - **E18-C29, Royal's rules and lanes** (owner, 2026-12-06: "Then begin on Royal"): DONE. One and Done ends every frame after roll 1; Court Order halves the frame's Value unless the head pin falls first; Mult Cap holds the Mult at 20 (both after the Charms, each a log step of its own). The facts Royal's items need: the first pin down, a pin's rack spot (`at`), a Charm's slot (C3) and P4's `copy_neighbour`. Brass Inlay takes friction and side spin away on a five-board strip to 40 ft (a curve down the middle hooks 0.03 m instead of 0.30 m); the Crowned Lane pushes an off-centre ball outward from 15 to 45 ft (0.16 m from 0.3 m out). Physics digest unchanged. Code-drawn finishes and the Lane view show both. mechanics_c29_test, physics `_royal`, J03C29 on the royal_c29 fixture League (handoffs/E18-C29.md). Next: DC-R1 (Medium–High).
    - **PR #92** opened for AV-S5's art and E18-C29 (CI #732 PASS on `c2de51b`; the head `d8f6b86` added only docs). **Merged** (owner; main `e64f707`; main's CI #733 and the web preview PASS). `claude/roguewood-build` fast-forwarded to it.
    - **UI-86** (owner's play notes, 2026-12-06; demo approved, "All approved"): DONE. The frame review's header is one joined pill (the mark filled in its colour, dark lettering); the shop's notices are brief toasts above the actions (Patient Investor's with its icon); Reroll, Remove and Next Match span their row; the rack row under Inventory is gone and the slip reads "(1) Grower Pin"; a tap on the slip's pins opens the Pins view to manage them (Move swaps two places, Sell opens the sale). JUI86 checks it (handoffs/UI-86.md).
    - **PR #93** opened for UI-86 (CI #735 PASS on `247a8c2`; #734 had failed in an art job, JUI86 then moved to the game shard). **Merged** (owner; main `760cdee`; main's CI #736 and the web preview PASS). `claude/roguewood-build` fast-forwarded to it.
    - **UI-87** (owner, 2026-12-06: an install icon at the title's top right opening a themed guide for Android and iOS): DONE. A brass icon button sits at the top right of the title, above its full-screen start. It opens a framed pop-up over the dimmed title with Android and iPhone & iPad tabs, a drawn phone ringing the button to tap, and four numbered steps with drawn icons (Chrome: menu, Add to Home screen, Install; Safari: Share, Add to Home Screen, Open as Web App, Add). It opens on the player's platform in a browser, and is not offered in the Home Screen app or a native phone build. The title never starts under it. JUI87 and JW01 check it (handoffs/UI-87.md). Not tried on a phone.
    - **PR #94** opened for UI-87 (CI #738 PASS on `4bc74e8`; the tray icon and the tab logos are the owner's follow-up, 2026-12-06, kept as drawn: "just leave it as it is").
    - **PR #94 merged** (owner; main `2bcf1ad`). `claude/roguewood-build` fast-forwarded to it.
    - **UI-87b** (owner, 2026-12-06: "Scale text on install guide by 1.25"): DONE. Every text in the guide is 1.25 times larger; the card widens to hold it and still fits portrait and landscape. JUI87 PASS (handoffs/UI-87.md).
    - **PR #95** opened for UI-87b (CI #740 PASS on `52d5530`).
    - **PR #95 merged** (owner; main `cb5656d`). `claude/roguewood-build` fast-forwarded to it.
    - **PERF-8** (the owner's phone log, 2026-12-06: "Lengthy lag in throws and a number of restarts"; partly in Low Power Mode): DONE for what reproduces off the phone. Each new roll compiled 18 shader programs again (now 0: the old lane is freed after the new one is built, stand-ins keep the shaders of art not on every lane, and art with the same shader code shares one Shader; a session's links 137 to 125). Views that set their art every frame or refresh put Low's full-size art back and re-read its sheet (the `hud 80 ms` steps); they now set it when it changes. At Low, the run's cards are held and dealt from small copies, small views draw 96 px copies, and the title and carousel art no longer stay full size. A Pins view Move rebuilds only the changed tiles (about 30 to 10 ms). The 5–8 s stalls while rolling did not reproduce off the phone; memory pressure is the likeliest cause (handoffs/PERF-8.md). Not tried on a phone.
    - **PR #96** opened for PERF-8 (owner, 2026-12-06: "Open the PR once CI passes"; CI #744 PASS on `fabb73b`; the head adds only docs).
    - **UI-88** (owner's play notes, 2026-12-07: the Binder previews "instead of a wall of text, stylize it"): DONE. The preview is a sheet: name, brass meta line, a state chip, the item's rules through RulesText (amounts coloured, tradeoff boxed), and the Career as an unlock box, a pool box or record tiles; a short landscape screen puts the picture beside it. The plain text stays hidden for tests (handoffs/UI-88.md).
    - **UI-89** (same notes: the Trophies page over-scrolls, and the won Trophy Case "appears to do nothing"): DONE. The page is a walnut trophy case with shelves per section, pieces on planks with nameplates, silhouettes for pieces not won; winning the case glazes it under a brass crown plate. The page ends at the case's foot (handoffs/UI-89.md).
    - **PR #96** updated to carry UI-88, UI-89 and KIT-ART (CI #745 PASS on `d029bff`); the owner's standing rule since 2026-12-07 is to open or update the PR once CI passes, without asking.
    - **PR #96 merged** (owner; main `6b619c1`). `claude/roguewood-build` fast-forwarded to it.
    - **KIT-ART** (same notes): DONE. Claude's Nano Banana prompts (docs/art/briefs/KIT-ART-prompts.md); the owner's generations are cut out by tools/author_kit_art.py and are the Neon Kit's and the Tournament Kit's card, icon and reduced-motion art, artwork flags on (handoffs/KIT-ART.md).
    - **PR #97** opened for KIT-ART (CI #747 PASS on `aefd87e`).
    - **UI-90** (play notes 2026-12-07b: "Significant lag when opening Binder and when tapping individual cards"): DONE. Taps no longer rebuild the grid; cards load their art lazily near the view, two a frame, as small copies at Graphics Low. Locally: a tap ~237 → ~6 ms, opening 2.0 → ~0.45 s, texture memory after opening 500 → 47 MB; not measured on a phone (handoffs/UI-90.md).
    - **UI-91** (same notes): DONE. Shelf pieces show a nameplate and one brief line; tapping one opens the preview card with the full text; the Trophy Case is off its own shelf; the preview's text is 1.25× (handoffs/UI-91.md).
    - **PR #97 merged** by the owner (main `e2aa487`); origin/main merged into `claude/roguewood-build` (`045d30b`, no file changes). UI-90 and UI-91 go in a new PR.
    - **PR #98** opened for UI-90 and UI-91 (CI #750 PASS on `a4b60ec`; #749 had failed J19A13N/J19A14N on the removed binder icon override, now checking the drawn art).
    - **PR #98 merged** by the owner (main `146072b`); origin/main merged into `claude/roguewood-build`.
    - **UI-92** (same day's notes: "The trophy case is very redundant"): DONE. The shelf shows nameplates only; the preview drops the pill and kind line and tells the record (the run, the champion beaten), what the piece opened, progress when not won, and a signed rival line. The pixel font's broken "fi" ligature is off (handoffs/UI-92.md).
    - **PR #99** opened for UI-92 (CI #752 PASS on `687f12a`).
    - **PR #99 merged** by the owner (main `a535962`); origin/main merged into `claude/roguewood-build`.
    - **UI-93** (owner: "Rival quote shouldn't appear on the trophy until the trophy has been earned/won"): DONE. Only won titles and plaques show a rival's line (handoffs/UI-93.md).
    - **WEB-SW1** (owner: intermittent "FetchEvent.respondWith received an error: TypeError: Load failed"): DONE. Godot's service worker served a page load from its store only at exactly `index.html` and did not catch a network error otherwise; tools/web_sw.py rewrites its fetch handler after export (qa.py web, the Pages deploy) so a stored game always opens and a failure falls back to a page, never an error. JW01 checks the folder and query addresses offline (fail without the patch, pass with it) (handoffs/WEB-SW1.md).
    - **PR #100** opened for UI-93 and WEB-SW1 (CI #755 PASS on `e71467a`).
    - **Wave 17 checklist to close** (owner, 2026-12-07: "Turn that into a check list and briefly report on pending after each task until Wave 17 is closed"). After each task, Claude reports what remains on this list.
      - [x] **W17-1, AV-S4 (rest)** (DONE 2026-12-07; handoffs/AV-S4.md, Session 7; JAVS4U): Repair Bench and Scrap Stall effects, sound and reduced-motion art; audit the Salvage Kit's slots; flags on. Their painted cards are in the game already.
      - [x] **W17-2, AV-S5 effects and sound** (DONE 2026-12-07; handoffs/AV-S5.md, Session 2; JAVS5E): the eight mastery items (Alloy Pin, Shared, Rebuild, Mixed Bag, Full Kit, Mended, Rust Proof, Scrap Pile); flags on. Their painted art is in the game already, so no Nano prompts are needed.
        - [x] **With it, UI-94, the Inventory's Charm tiles** (DONE 2026-12-07; JUI94; owner, 2026-12-07, with a screenshot: "Remove the price from the charm boxes and fix overflow"; folded into W17-2 as a small fix): no sale price on the tiles; names fit without breaking mid-word ("Patient Investo / r") or spilling out of the tile.
      - [x] **W17-3, the Tin Pin under Frugal** (DONE 2026-12-07; JAVS2): Codex's note (AV-S2.md, Session 18, filed as Session 20) was that the Tin's payout cue still showed under Frugal House. The log's text was right (struck, "kept by the house"); the cue was wrong: a coin and the money sound for a dollar the house keeps. The ability director now drops any payout cue the house keeps, for every item (Tin, Gold, the payout Charms). JAVS2's Frugal frame checks the Tins' log line and that they play no cue; J03C10 still sees the Tin's paid cue. A mutation (the fix reverted) fails the check.
        - [x] **With it, UI-95, the rival quote toast** (DONE 2026-12-07; JAVS2: the quote stays up through every boss tally, outlasts its 2.5 s while one runs, and leaves once the tally is done; fails with the fix reverted) (owner, 2026-12-07: "Extend the time for the rival quote toast until the pin tally is completed, giving enough time to read it"; folded into W17-3 as a small fix): the rival's quote stays up until the pin tally finishes.
      - [x] **W17-4, DC-R1, Royal's unlock spine** (DONE 2026-12-07; handoffs/E18-C30.md; mechanics_c30, J03C30): six items in E17-D25 (Page Pin initial; Throne Pin, Lord Tally; Herald's Call, the Herald; Regent Ball, the Duchess; Bookends, the champion; Sash, the title), shop weight 0 and held back by `ContentSet.PENDING` until E22-L04. `first_fallen` takes a rack spot; the contract allows "self" on a pin modification. The Herald's Call doubles the Mult when the head pin leads; the plan's pocket marker is left to its art.
      - [x] **W17-5, close Wave 17** (DONE 2026-12-07; "Wave 17 close" below): the full matrix, the records, the "Wave 17 closed" commit and the PR (#105, open).
      - **The owner's part:** merge PR #100; phone checks of the Binder, the trophy case, the page loads (WEB-SW1) and PERF-7's throw stalls.
      - **PR #100 merged** (owner); origin/main merged into `claude/roguewood-build`.
      - **PR #101** opened for W17-1 (CI #757 PASS on `cdee0c4`; later commits docs only).
      - **PR #101 merged** (owner); origin/main merged into `claude/roguewood-build`.
      - **PR #102** opened for W17-2 and UI-94 (CI #759 PASS on `b0ee234`; later commits docs only and the merge of main).
      - **PR #102 merged** (owner); origin/main merged into `claude/roguewood-build`.
      - **PR #103** opened for W17-3 and UI-95 (CI #761 PASS on `67a8d50`; later commits docs only).
      - **PR #103 merged** (owner); origin/main merged into `claude/roguewood-build`.
      - **PR #104** opened for W17-4 (CI #763 PASS on `3200dd7`; later commits the merge of main and docs only).
      - **PR #104 merged** (owner); origin/main merged into `claude/roguewood-build`.
      - **Offered, not on the list:** a stat tile and a citation line for earned ribbons; building the Binder's cards faster (about 0.45 s).
  - **PR #77** (opened 2026-12-03 after CI passed on `fd4f590`): these four fixes, mid-wave. Owner, 2026-12-03: "How am I supposed to test the change if you don't open a PR?" The web preview deploys only from main, so fixes the owner must test open their own PR once CI passes, without waiting for the wave to close.
  - **PERF-7:** stalls of 5 to 9 s just after releasing the ball, late in a Salvage run, on the phone. The log now times physics and the lane's own render; the Salvage and Neon overlays no longer switch their material's emission. DONE as instrumentation and a likely fix; the cause is unconfirmed (handoffs/PERF-7.md).
  - **UI-55:** the boss intro cuts off a long lane name ("Warped Boards"). DONE: the chip widens with its value and shrinks the font if it must (handoffs/UI-55.md).
  - **UI-56:** League's End after a loss: a large "Opener/Feature/Boss Loss (D#)" in place of the red line under the rival's quote, and the rival's larger portrait. DONE (handoffs/UI-56.md).
  - **UI-57:** styled description text: names, amounts and the tradeoff set apart for reading. DONE for the Pins view, the card inspector, the shop's offer and owned-item sheets; the Charm bubble, peek strip, preview and score log are not yet styled (handoffs/UI-57.md).

## Wave 15 close
- **Wave 15 closed** (Claude, 2026-12-01), on `claude/roguewood-build` after PR #74:
  - **Full local matrix: 332 of 332 PASS** (2026-12-01; 117 test-minutes).
    - The run itself scored 330; J03C07 failed in both modes.
    - Cause: the shared pool let its License draw Salvage's Repair Bench, whose spot picker then blocked the test.
    - J03C07 now picks the spot with real taps, and both modes then PASS on the fixed tree.
    - CI's game shard had earlier stopped on J03C06 for the same reason (fewer tactical cards per reroll); its fixture now tops up money.
  - **Done in Wave 15:**
    - UI-A8, UI-A8b, UI-A8c, UI-51, UI-52;
    - PROX-1 (E17-L03b, E18-C21, Spread's placement);
    - Salvage's code-drawn theme (UI-A9-S, UI-A8-S, music);
    - E18-C22 to C28 (DC-S1 to DC-S5, all 33 Salvage items);
    - PERF-6;
    - E22-L03, the Salvage League live;
    - Codex's E21-R08 to R10 and E22-L03-ART.
  - **The copy-Charm simulation** PROX-1 asked for before Salvage closes is in handoffs/E22-L03.md: no runaway.
  - **Still open, not blocking the close:**
    - Salvage's item art (AV-S, Waves 16–17);
    - the owner's phone check of Salvage;
    - PACK-B and PERF-5 (proposed, awaiting the owner).

## Wave 16 claims (coordinator: Claude, 2026-12-01)
Owner, 2026-12-01: "Add the (partial) balance study to your Wave 16. Also add the Royal spec." Base: `claude/roguewood-build` at the "Wave 15 closed" commit. Codex merges it into `codex/roguewood-build` with a merge commit before starting (prompt: docs/prompts/codex-wave16-session.md).
- **Claude, in order:**
  1. **E17-L04, the Royal League spec** (High; Phase 3 started early). Royal opens when the House League is won (design §16: "position-sensitive scoring, valuable targets, and demanding clear objectives").
     - **The spec:** eight Divisions, three rivals and a champion with their rules, the lanes, the kit, the rewards and the specialist tags, and the item plan for its batches. Includes PROX-1's C3 (the ends of the Charm row) and P4 (the mimic pin), settled with the owner on 2026-11-23.
     - **Registration:** deferred to E22-L04 (see handoffs/E17-L04.md): a registered League would show on the board before its rules exist.
     - Written as E17-L02 and E17-L03 were.
  2. **E24a, a partial balance study** (High; the scoped early part of E24, which stays in Phase 5):
     - **Three player profiles in the simulator** (tools/slice_strategies.gd): novice, average and accurate.
     - **A fixed-seed report for the three live Leagues,** kept as a regression baseline (a `qa.py` check against its budgets, J13-style).
     - **A first, versioned adjustment of targets and prices,** so an accurate player with a coherent build can win titles. Today no build wins one in any League.
     - **Royal's targets** start from the adjusted curve.
     - **Final tuning, E23's difficulty tiers and human playtests** stay in Phase 5. A simulation is never presented as proof of fun.
  3. **UI-53, a Pins view in the match** (owner, 2026-12-01; Medium–High):
     - **The button:** the card section's Inspect button becomes "Pins".
     - **The view:** it opens the shop's rack map, static, with the reserves beside it. A tap on a pin opens its detailed description: the pin, its modification, Spread's link and a mended spot.
     - **The hand:** cards can be dragged out a little further, far enough to read their modifications.
     - **Tests:** a journey with real taps and drags, in both modes.
- **Codex (painted art):**
  - **AV-S1:** Salvage's unlock spine (E17-D18): Chain Pin, Polished Pin, Copper Coating, Rebuilt Ball, Title Weld and Carbon Copy. Carbon Copy's presentation carries the copy link and "Copy of X".
  - **AV-S2:** Salvage's second batch (E17-D19): Gold Ball, Iron Pin, Ballast, True Rail, Spread and Strongbox. Spread shows its chosen neighbour.
  - **Wave 17:** AV-S3 to AV-S5 (the Charms, the repair pieces and upgrades with the Salvage Kit card, and the mastery items with the three goal ribbons).
  - **Wave 17:** Royal's rivals and painted theme, once E17-L04 lands.

## Wave 15 claims (coordinator: Claude, 2026-11-24)
Owner, 2026-11-24: "Assign yourself anything you can do. Taking as much off of Codex as possible. And yes, I would like for backdrop to jump the queue as next." Claude takes every art piece drawn in code or a shader, plus audio. Codex keeps the painted raster art. Base: `claude/roguewood-build` at the "Wave 14 closed" commit.
- **Claude, in order:**
  1. **UI-A8, League backdrops** (moved from Codex; brief docs/prompts/codex-wave15-ui-a8.md):
     - House and Neon, every Division and the Championship, drawn in code and shaders: ambient, layered and slow, with still versions for reduced motion and reduced flash.
     - A demo for the owner first.
     - Writes the standard the later Leagues follow.
  2. **PROX-1** (docs/ideas/PROX-1.md): E17-L03b (Salvage's item plan revised), E18-C21 (the neighbour facts and the copy op), then Spread's placement on the rack map.
  3. **Salvage's theme, the parts drawn in code** (moved from Codex's E22-L03-ART):
     - **UI-A9-S**, the Salvage celebrations: 5 strikes, 5 spares, and 2 endings each for Miser Moll, Grimewell, Scrapjack and the Salvage Champion, with their stings;
     - the pin-deck finish (the UI-A6 standard) and the flank backdrop (the UI-A8 standard);
     - the music, converted from `assets/audio/music/source/salvage.mp3` as MUSIC-1 did;
     - rule badges, if drawn in code.
  4. **Salvage's other rule pieces and first items** (DC-S…).
- **Codex (painted art only):**
  - E21, Salvage's rival portrait sheets and Clubhouse plaques;
  - E22-L03-ART's painted parts: the environment and Division rooms, and the trophy;
  - any painted far-view art UI-A8 asks for;
  - later, the AV-S item art.
- **Already done early (Wave 14):** UI-A9-N, AV-UI1, PACK-A.

## Wave 14 claims (coordinator: Claude, 2026-11-15)
Open: Wave 13 is merged (PR #33, main `4aefda6`). Base: `claude/roguewood-build` at the "Wave 13 closed" commit or later. Codex merges it into `codex/roguewood-build` with a merge commit before starting (prompt: docs/prompts/codex-wave14-session.md, a new session from 2026-11-15 with AV-T02 first; it replaces codex-wave14.md). Scope: docs/ROADMAP.md, the Wave 14 row and "League template" (wave a for Salvage).
- **Claude:**
  1. **E17-L03** (High; moved from Wave 13 by the owner, 2026-11-15): the Salvage League spec, as E17-L02 was for Neon.
     - The League's eight Divisions, its three rivals and champion, their rules, its lanes, kit, rewards and specialist tags.
     - The 33-item plan for its batches (the ROADMAP's Salvage bundle), and the definitions the spec itself needs.
  2. **Salvage's rules and lane conditions** (High, as E18-C13 was for Neon): built and tested before any item uses them.
  3. **E05-R5, the flywheel spin** (High; owner, 2026-11-15): the rotation while charging a curve, after the mobile ball-throwing reference. Codex's reconstruction (PR #35) is reference only and stays unmerged until this is confirmed. Build both options to choose on the phone: A (the swing plus a flywheel) and B (spin in place).
  4. **UI-20** (owner, 2026-11-19; spec handoffs/UI-20.md): the alley screen. Celebrations for strikes, spares and boss wins in the aim magnifier's window, on a small CRT screen, per League from its theme manifest, with placeholders until UI-A9.
- **Codex:**
  1. **AV-N3** (DC-N3's six items; J03C17).
  2. **AV-N4** (DC-N4's five items and the Controlled Curve ribbon; J03C18).
  3. **AV-N5** (DC-N5's five items and the Both Halves and Rebound Rescue ribbons; J03C19).
  - Each with native checks, artwork and effects flags, sounds and reduced-motion versions, as AV-N1 and AV-N2 were.
  4. **UI-A6** (added by the owner's play notes of 2026-11-15; prompt docs/prompts/codex-wave14-ui-a6.md): a themed pin deck for every League. The House League's kickbacks and cushion are still plain, because the pin-deck finish is applied only to Neon. Make the hook manifest-driven and give the House League its finish.
  5. **AV-T02** (owner, 2026-11-15; prompt docs/prompts/codex-wave14-av-t02.md): the spinning held ball's look for the flywheel. Readable spin at every speed, a clear full state, reduced motion still.
  6. **AV-T03** (the owner's play notes, 2026-11-15; prompt docs/prompts/codex-wave14-av-t03.md; next after the item in hand): the charge feedback as a trail of colored particles behind the ball's path, growing with the charge, in place of the text tab and the fixed sparkles.
  7. **UI-A7** (the same notes; prompt docs/prompts/codex-wave14-ui-a7.md; after AV-T03): the title's motion. No shifting or shaking; twinkling stars; plants in a light wind; a pixel-style 3D ball turning about Y. Optionally, the loader's sprites.
  8. **UI-A9-H** (owner, 2026-11-19; prompt docs/prompts/codex-wave14-ui-a9.md; after AV-N4, AV-N5 and UI-A6, once UI-20 is merged): the House celebrations, 20 animations (5 or more strikes, 5 or more spares, 2 per boss including the champion), their stings and the final CRT look. Also the standard the later Leagues follow. UI-A9-N (Neon, 18) is Wave 15.
  - Salvage's rivals and theme follow its spec (Wave 15).
- **Owner:** play UI-8 on the phone, in particular dragging across Binder cards (no touchscreen in the test environment).

## Wave 14 progress
The full log (every entry and its checks) is in AI-HANDOFF-HISTORY.md; each item's handoff has its evidence.
- **Claude, DONE and merged** (PRs #34, #36–#50):
  - E17-L03 (the Salvage spec), E18-C20 (Salvage's rules and lanes), E05-R5 (the flywheel; the owner chose model A);
  - the owner's notes: UI-9 to UI-29, MUSIC-1, the soundtrack;
  - the E12 motion review fix.
- **Codex, DONE and merged:** AV-T02, AV-T03, UI-A7 and AV-N3. **DONE and integrated** into `claude/roguewood-build` (2026-11-23): AV-N4, AV-N5, UI-A6, AV-FIX1, the Comet fix and the E12 repair.
- **Owner's choices on record:** spin model A; at least 5 strike and 5 spare celebrations per League and 2 per boss (UI-A9-H in Wave 14, UI-A9-N in Wave 15); the alley screen (UI-20) stays off until Codex's art.
- **PR #50 merged** (owner, 2026-11-20; main `75d2dfa`): UI-27, UI-28 and UI-29.
- **UI-30 DONE** (handoffs/UI-30.md), owner 2026-11-20: a new pin placed where a modified pin stands takes over its modification (unless they exclude each other); the old pin moves or sells without it, and the placement sheet says so. Held on `claude/gracious-hopper-2npyl2` at the owner's request until #50 merged, then merged into `claude/roguewood-build` for the next PR.
- **UI-31 DONE** (handoffs/UI-31.md), owner 2026-11-20: the award page opens only for real progress (a within-run goal counts only when completed); the fade out is halved (1.5 s + 0.15 s); and a continuous show runs the whole time the award screen is up: fireworks of five kinds, salvos with bottle rockets, confetti from the top, corner cannons and streamers, with their own sounds.
- **Full CI matrix (local) on `90330f6`** (UI-30 and UI-31): 252 of 252 commands PASS.
- **UI-31 follow-up** (owner, 2026-11-20): a League title won again is no new award; it no longer opens or appears on the award page. CI #529 failed on J12R01 because the show's sound throttle used the wall clock; it now counts the ceremony's own time. #528's art job hung in `apt-get update` (Ubuntu mirror) until the 90-minute limit.
- **UI-A8 DONE** (Wave 15, first; handoffs/UI-A8.md):
  - the League backdrops (House night, Neon city), drawn in code, whose horizon follows the camera;
  - the alley around the lane in 3D: a T whose top edge is the back wall, no columns along the alleyway, decorated shoulders, every Division dressed, building to the Championship;
  - JUIA8 in the art shard.
  - Shaped with the owner in six preview rounds (2026-11-25). Not tried on a phone.
- **UI-A8b DONE** (handoffs/UI-A8b.md; owner's play notes on PR #70): the alley's shoulders finished (a pixel board or tile floor with shading, shadows and lamp light; outlined, contact-shaded pieces; a trim board by each gutter), and the pin deck's flicker fixed (UI-A8's low back wall sat 0.4 mm from the cushion's face). JUIA8 now checks that no alley face lies on a pin-deck wall's face. Not tried on a phone.
- **UI-A8c DONE** (handoffs/UI-A8c.md; owner, 2026-11-25: "Have the moon arch across the sky"): the House moon rises from the trees at the left, crosses in 3 minutes (behind the alley's roof at its peak in portrait), sets at the right and rises again 20 s later; it keeps below the HUD where the sky allows. Not tried on a phone.
- **PR #74 merged** (owner, 2026-11-30; main `5bb073d`): Scrapjack (E21-R10), E18-C22, DC-S1. Fast-forwarded into `claude/roguewood-build`.
- **E22-L03 DONE: the Salvage League is live** (handoffs/E22-L03.md; owner, 2026-11-30: go live now; Salvage's items shared once unlocked):
  - **On the League Board:** third, open from the start, with the Salvage Kit.
  - **Registry:** its gates and the three mastery goals; all 33 items on their gates or initial, weight 1; `PENDING` emptied.
  - **Theme:** Codex's nine rooms and trophy bound, with native signs; code-drawn Grit and Warped Boards finishes; the rest of the theme.
  - **Legacy mural:** removed in front of every League's room (House and Neon too).
  - **Simulation:** includes Salvage. **Journey:** J22L03 plays it end to end.
  - **Web:** 53.3 MB package.
  - **Codex next:** AV-S, Salvage's item art.
- **Codex's E22-L03-ART integrated** (2026-11-30; `codex/roguewood-build` at `e5e6047`, merged into `claude/roguewood-build`):
  - **Delivered:** Salvage's nine painted rooms (one atlas, nine regions) and its League trophy.
  - **Checks on the merged tree:** unit, content, J22L03PAINT and J22L03TROPHY in both modes, and JUIA8 all PASS.
  - **Codex's Wave 15 painted claims are complete.** Its handoff asks Claude to fix the legacy mural that overlaps League rooms, as part of E22-L03.
- **E18-C28 (DC-S5) DONE** (handoffs/E18-C28.md; the owner approved the design, 2026-11-30):
  - **Goals:** three run-scoped Salvage mastery goals (Mixed Metal, Full Kit, Rust Proof), written in E17-D23 for E22-L03 to bind.
  - **Items:** eight mastery items: Alloy Pin, Mixed Bag, Shared, Rebuild, Full Kit, Mended, Rust Proof, Scrap Pile.
  - **Rule pieces:** per `materials`, `mended` and `sold`, condition `modified_min`, and Career metrics `modded_strikes` and `rust_strikes`.
  - **Journey:** J03C28.
  - **Salvage's 33 items are now all written;** E22-L03 is next.
- **E18-C27 (DC-S4b) DONE** (handoffs/E18-C27.md):
  - **Items:** Strip and Refit (move a modification), Elbow Grease (a heavier throw against Grit), the Repair Bench (one rack spot mended through Rust) and the Scrap Stall (sell a modification on its own).
  - **Rule pieces:** tactic `move_mod`, a tactical card's `mass_scale`, upgrades `mend_spot` and `sell_mods`.
  - **Journey:** J03C27 uses each with real taps.
- **Owner's decision (2026-11-30):** Salvage's "repair" means keeping modifications working through Rust.
- **E18-C26 (DC-S4a) DONE** (handoffs/E18-C26.md):
  - **Rule pieces:** item field `mends` (a pin its own modification, a Rust-proof pin modification its neighbours') and tactic `mend_match` (Rust lifted for the rest of a match).
  - **Items:** Patched Pin, Patch and Quick Fix.
  - **Fix:** the attempt snapshot now writes a ball card's growth this frame (E18-C22), which a reload mid-frame had lost.
  - **Journey:** J03C26 plays Quick Fix with real taps under the champion's Rust.
- **PERF-6 DONE** (handoffs/PERF-6.md): JW01 failed now and then on CI at 5 fps. The cause was UI-A8b's floor shader, which looped over every lamp and shadow per fragment. The light and shadow are now baked into two small maps at each alley build, and the shader samples them once. The Web roll runs at 10–12 fps locally, up from 7. The look is unchanged apart from pixel-level contour shifts. Not tried on a phone.
- **E18-C25 (DC-S3) DONE** (handoffs/E18-C25.md):
  - **Charms:** Salvage's six initial Charms: Tin Tally, Rubber Band, Cast Iron, Workshop, Bare Metal (a Rust counter) and Scrap Dealer.
  - **Rule pieces:** per `modified`, condition `unmodified`, and the Charm trigger `sold` (a shop payout).
  - **Journey:** J03C25 sells through the Sell sheet.
- **E18-C24 (DC-S2) DONE** (handoffs/E18-C24.md):
  - **Rule pieces:** a stepped, capped per count (`fallen_roll`, `per_every`, `per_max`) and a ball modification's weight and drift hold.
  - **Items:** Gold Ball, Iron Pin, Ballast, True Rail, Spread (initial), and Strongbox (Miser Moll's reward).
  - **Correction:** Copper Coating moves to initial.
  - J03C24 buys Spread and links it with real taps.
- **E18-C23 (DC-S1) DONE** (handoffs/E18-C23.md):
  - Salvage's unlock spine: Chain Pin, Polished Pin (Grimewell), Copper Coating (Miser Moll), Rebuilt Ball (Scrapjack), Title Weld (the title), Carbon Copy (the champion).
  - They land with shop weight 0, and `ContentSet.PENDING` keeps them out of House and Neon until E22-L03.
  - J03C23 plays them on the C20 fixture.
  - Codex: AV-S art for the six (E17-D18 lists the asset ids).
- **E18-C22 DONE** (handoffs/E18-C22.md): Salvage's rule pieces for its first items:
  - `resists`: a pin that Dull Pins cannot dull; a modification that Rust cannot switch off;
  - condition `rule` on the match's rival rules (context `rival_rules`);
  - a ball card's growth, one per modification fitted, carried into its roll (`roll_growth`).
  - mechanics_c22 in `unit`. Next: DC-S1, the six unlock-spine items.
- **UI-A8-S DONE** (handoffs/UI-A8-S.md): Salvage's alley (tread-plate floor, girders, sodium lamps, chain barriers; drums, tyres, scrap and crushed cars by Division; trophies and hazard bunting at the Championship), its scrapyard backdrop (cranes, car stacks, sodium glow) and its pin-deck finish (rusted panels, hazard band). JUIA8 checks them in a House stand-in until E22-L03 binds them (the handoff lists the manifest lines).
- **Salvage music DONE** (2026-11-30; MUSIC-1's method, handoffs/MUSIC-1.md):
  - The owner's `assets/audio/music/source/salvage.mp3` is now a seamless OGG loop (`assets/audio/music/salvage.ogg`, 2 min 39 s, 2.7 MB, imported looping) and `Soundtrack.TRACKS["league.salvage"]`. Unit checks it with every track.
  - It is left out of the Web build until Salvage goes live: E22-L03 removes its WEB_EXCLUDE line in tools/web_textures.py. `--check` now accepts non-image entries.
  - Royal's, Spectral's and Foundry's MP3s are also in `source/`, converted when each League is built.
- **UI-A9-S DONE** (handoffs/UI-A9-S.md): the 18 Salvage celebrations (a scrapyard CRT: Crusher, Magnet, Weld, Conveyor, Scrap Heap; Wrench, Hook, Patch, Tin Cans, Spare Parts; two endings per rival turning their rules on them) and three metal stings. JUIA9S in the art shard. Live with E22-L03 (the list waits in `assets/ui/alley_screen/salvage/celebrations.json`). Scrapjack's frames show "?" until E21-R10.
- **Codex integrated** (2026-11-30, `codex/roguewood-build` at `c45f409`, merged with a merge commit): E21-R08 Miser Moll and E21-R09 Grimewell (six-mood portrait sheets, Clubhouse plaques, contact and native journeys J21R08/J21R08C/J21R09/J21R09C, already in the art shard). Local: unit, content and all four journeys headless and rendered PASS. Codex's next: E21-R10 (Scrapjack and his champion), then E22-L03-ART.
- **PROX-1 step 3 DONE** (handoffs/PROX-1-SPREAD.md): fitting Spread to a rack pin asks, on the rack map, which neighbour it reaches. The link belongs to the spot (`RunInventory.mod_links`, saved) and feeds `pin_mod_links`. Cancel leaves it on its own pin, and the next shop asks again. The rack line shows "→6". J05 drives it. PROX-1's engine and placement are complete; Salvage's batches write the four items.
- **E18-C21 DONE** (handoffs/E18-C21.md; PROX-1 step 2): neighbour facts for pins (`fallen_neighbours`, `standing_neighbours`, `modified_neighbours`, `all_neighbours_fallen`, the pin `modified` flag), the copy op `copy_right` (a full copy of the Charm to its right; growth stays with the original; chains resolve; "Copy of X" in the log) and Spread's reach (`reach: "chosen_neighbour"`, FrameBuilder's `pin_mod_links`). mechanics_c21 in `unit`. Next: Spread's placement.
- **E17-L03b DONE** (handoffs/E17-L03b.md; PROX-1 step 1): Salvage's item plan takes the copy Charm (`charm.carbon_copy`, the champion's first clear), the Chain Pin (`pin.chain`, initial), Spread (`pin_mod.spread`, initial) and Shared (`pin_mod.shared`, mastery), in place of the champion's open Charm, the scrap pin, the rivet and the mastery modification. Totals unchanged. Next: E18-C21.
- **UI-52 DONE** (handoffs/UI-52.md; owner, 2026-11-25: "Reset the circular reticle to center at the beginning of every frame"): each frame's first ball aims from the start position again; a spare ball keeps the frame's aim. J02 checks both.
- **UI-51 DONE** (handoffs/UI-51.md; owner's play notes): the pin placement sheet's numbers sit in each tile's top-left corner, and the tiles are about 25% shorter. Its words are rewritten: each thing said once, in bowling terms ("1-pin: Grower Pin, keeping the Brass Cap / Wood Pin goes to Reserve 1").
- **Wave 14 closed** (Claude, 2026-11-25), on `claude/roguewood-build` after PR #68:
  - Full local matrix: **296 of 296 PASS** (2026-11-25; 97 test-minutes; code as main `aff4df3`, PR #68, plus docs).
  - **UI-A9-H DONE:** the House celebrations are live and merged (PR #64, Codex's polish in #66). Codex's handoff stayed IN_PROGRESS only for the sting audition; under AGENTS.md's completion policy the owner's merge is the approval. The owner reviews the stings in play and sends notes, which become follow-ups.
  - **Done early from Wave 15, at the owner's word while Codex was away:** UI-A9-N (the Neon celebrations), AV-UI1 (the button sounds), PACK-A (the Web art compression).
  - **Also done:** UI-40 to UI-50 and PERF-2 to PERF-4 (the owner's play notes and phone logs).
  - **Still open, not blocking the close:** the owner's phone check of dragging across Binder cards (UI-8); PACK-B and PERF-5 (proposed, awaiting the owner).

## Standing user preferences
- Log agent work only; owner merge means approval. Do not mark completed milestones pending the owner. Integration facts are separate.
- Codex uses codex/roguewood-build across milestones, not new milestone branches.
- At the end of each milestone, state the proposed effort level for the next pending milestone.
- At the end of every session, share newly produced screenshots with the user (as files in chat). Never commit screenshots or other rendered captures to the repository; CI's uploaded artifact is their durable copy.
- **Choosing pins (owner, 2026-12-09):** "no feature should ever use this format of selecting a pin again unless explicitly requested. If a pin needs to be selected from the rack, use the pin view and modify it as needed." A question about rack or reserve pins is asked on the Pins view (`PinsView.open_pick`, `ThrowLab._ask_pins`), never as a list of pin buttons. The list sheet (`tactic_sheet.gd`) keeps only confirmations.
- **Pins shown in play (owner, 2026-12-09):** "the pin view shouldn't show pins not currently up in-game unless it makes sense for the mod/feature." In play, the pins down this roll show as empty spots and cannot be chosen; the full rack shows only where the choice outlasts the roll (Strip and Refit's modification stays for the run), between frames, and in the shop.

## Blockers and limitations
No local blocker. The native Apple toolchain, signing, the Android SDK and mobile hardware are not available in this Linux execution, so the device gates (E05 trials, E13 play session, E26) stay open until a device build exists. Physical feel, visual review on a phone and balance are NOT VALIDATED.

## Session handoff protocol

Workers copy AGENT-TASK-TEMPLATE.md to docs/handoffs/<task-id>.md on their own branch. Push code and handoff together; send coordinator branch/SHA and validation summary. Coordinator reviews and integrates, records the integrated code SHA and relevant test evidence, clears stale claims, updates the next action, and pushes checkpoint. Preserve unfinished tasks honestly; no running diary.

Do not insert the checkpoint's own future commit SHA. Record already-known implementation commits; the Git history identifies the checkpoint commit. On resume inspect remote changes before accepting an old ownership claim. Stop after the assigned execution is durably saved.
