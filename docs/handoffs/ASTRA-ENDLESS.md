# Endless Tour · playable build

Ported to main from branch `astra53/roguewood` (5dd93c3) · [Design and acceptance criteria](../ideas/endless-tour.md)

## Play

Reach Division 8 in any League or win a League title. On the Clubhouse board, turn one card left from House to **Endless Tour** and select **Join Tour**. Pick any kit unlocked at home, even if it cannot travel in a regular run. The tour takes a snapshot of opened Leagues and item unlocks. Five Leagues are playable. Wave 20’s Foundry items and rules are mapped to Foundry, which remains locked and outside the Tour rotation.

Choose Safe Lane or High Stakes. After clearing the Opener or Feature, choose **Continue** to advance directly or **Pit Stop** to manage the rack and Charms. Both choices pay out once. The Checkpoint uses rival rules without a rival. Choose the next route before visiting the shop. The next three targets stay fixed through purchases and resume. Gauntlet joins at leg 9. Pairs start at 17 and Endless-only rules join the standard rotation at 25.

The tour has its own save. Return to the card and select **Continue Tour** to resume. League attempts and League leaderboards stay separate. The result shows points, route counts, best frame, highest cleared target and medal. This version uses existing interface components and text for medals and rule names.

## Evidence and reproduction

- Run `python3 tools/qa.py unit` for the reference strike, home mapping, seeded route offers, bag refill, save validation, shop gates and target tests. The generator checks 1,080 legs across three unlock pools.
- Run `python3 tools/qa.py e2e --journey JENDLESS --rendered` on a display or under Xvfb. The journey starts a League attempt, enters a tour, bowls, resumes the first pit stop, skips the second with Continue, resumes the route board, rerolls, buys a Charm, resumes the shop, changes League, verifies the purchase, loses, checks the League save checksum and starts a new tour with a title kit. Captures go under `artifacts/endless/rendered`.
- Run `python3 tools/qa.py balance --endless --runs 8` to sample eight seeds per kit, skill and policy. Output in `artifacts/qa/endless-balance.log` contains ending legs and Checkpoint counts. A 51 means survival through the simulation horizon. The game has no leg-50 cutoff.
- The design's opening curve caused 60 first-leg losses in 100 average Safe Lane trials. The new first Checkpoint asks for 350. An exploratory subset with five starters, all Leagues open, eight paired seeds, three profiles and two buying policies yielded these median ending legs.

| Profile | Safe Lane with smart buying | Safe Lane with random buying | Design range |
| --- | ---: | ---: | ---: |
| Novice | 2 | 2 | 2–4 |
| Average | 5 | 3 | 6–10 |
| Accurate | 13.5 | 5 | 12–20 |

## Remaining release checks

- The simulation models pinfall. Verify physical feasibility, especially late combinations and Assist Controls. Sample more seeds and partially unlocked collections before fixing the final curve. No run in the 240-run subset reached leg 25.
- Exercise full tour transitions in Chromium, including repeated League changes, music and memory. JW01 covers the existing browser journey.
- The current base saturates at the JSON safe integer limit. High Stakes can exceed that limit sooner. Exact larger totals and their save format remain unresolved. Do not treat the extreme-score acceptance criteria as passed.
- Dedicated artwork, the future League and its rule grades, and any retirement of the legacy campaign continuation remain separate follow-ups.

## Tour interface review

The Tour sheets use the active League frame, shared scrim, Pixelify Sans, score-review insets and brass tally plates. The kit selector uses catalogue art. Route cards, the shop preview, the HUD inspector and Checkpoint sheets share target strips and rule seals. Existing rival badges and card icons stand in for dedicated Endless artwork. The pit stop uses the shop's deck tiles and the Pins view with Move available and Sell hidden.

The original Tour menu entry was removed. The carousel places Endless Tour between Puzzle Challenge and House. The Clubhouse and session menus follow the W19-13h and UI-96 layouts from main. JABOUT passed locally both headless and rendered. JENDLESS captures the locked entry, menu, kits, route choices, rack, rule inspector, shop, resume and results in both orientations. Its leg 25 preview uses a generated fixture to review three simultaneous offers. Captures stay outside Git.

## Wave 20 integration

Merged main through `19ef599` into `astra53/roguewood`. The Board keeps Wave 20’s Puzzle Challenge picker two steps left from House. Endless Tour sits one step left and uses Join Tour. The scorer now accepts Checkpoint as a distinct match kind so a rival-free Checkpoint can bank frames without activating boss-only effects. Foundry catalogue entries belong to the unopened Foundry League.

Local checks passed for unit, content, integration, J06, J11, JPUZZLE, rendered scores and both headless and rendered JENDLESS. The Tour journey covered the first Checkpoint, shop save and resume, transfer to another League and return to the board. The opening carousel section of J22L03 also passed separately.

## Tour access

The carousel and saved Tours now require reaching Division 8 or winning a title in any League. A saved Tour stays on disk while locked. J22L01 verified entry before the first D8 throw. JENDLESS covered D7 with repeated deep runs, a title in another League, and D8 without a title. The rendered run also checked the saved Tour lock and subsequent resume.

## Port to main (ASTRA-ENDLESS, 2026-12-21)

The owner asked for the branch's additions right after W20-8, one feature at a time. This item brings the Tour alone; the Division 3 route choice stays W20-13's and run codes and the Top 10 stay W20-17's, so neither is on main yet. Around The World is its own item.

- **Taken:** the Tour (`src/rules/endless_run.gd`, `content/endless/endless.json`, `src/presentation/endless_board.gd`, its paths in `throw_lab.gd` and `bootstrap.gd`), the `endless` save kind and its export, the Checkpoint match kind (`DivisionRun.rules()` and `frames_per_match()` read a Checkpoint's own), the Endless-only rules (Crosswind in `LaneWorld._lane_push`), the carousel card and gate, the Pit Stop's sell-less Pins view, the glossary's discovered rules, `endless_test`, JENDLESS and `qa.py balance --endless`. The design note moved to [docs/ideas/endless-tour.md](../ideas/endless-tour.md).
- **Left out:** everything belonging to the route choice (`DivisionRun.feature_route`, the shop's route buttons), run codes, Try seed, the Top 10 screens and `server/`, and the charm comparison tool. `RunInventory.settle_match` keeps its bonus argument: High Stakes pays through it.
- **Changed in the port:**
  - The home map moved to `content/catalogue/homes.json`, with W20-8's fourteen Foundry items added (the Tour's test requires a home for every item).
  - The shop's filter and the Tour's perks are separate: `open_leagues` (no offer from another League) and `tour` (the first reroll of a visit at most $1, and an extra Equipment and Workshop offer). A League run now sets `open_leagues` to the Leagues the Career has opened, snapshot at the run's start and kept in its save: the owner's backlog item (2026-12-20). A run saved before keeps its whole pool. `league_shop_test` covers it.
  - Odd Pins Only is its own step (`FrameRules._odd_pins`) beside Fading, not inside it.
- **Open, as on the branch:** scores past 2^53; the curve against the design range (median ending legs short of it); Tour seeds use the engine's `hash()`, which an engine upgrade could change; dedicated Tour and medal art; retiring the campaign's old "Continue Endless". The simulator does not model the League shop's filter yet, so `qa.py balance` still assumes the whole pool.
