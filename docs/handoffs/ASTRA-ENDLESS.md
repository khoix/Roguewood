# Endless Tour · playable build

Branch `astra53/roguewood` · [Design and acceptance criteria](../../astra63-endless-mode.md)

## Play

Reach Division 4 in any League. Open the Clubhouse menu and choose **Endless Tour**. Pick any kit unlocked at home, even if it cannot travel in a regular run. The tour takes a snapshot of opened Leagues and item unlocks. This branch has five Leagues. Foundry content and its grades are outside this build.

Choose Safe Lane or High Stakes. Clear the Opener and Feature with a pit stop after each. The Checkpoint uses rival rules without a rival. Choose the next route before visiting the shop. The next three targets stay fixed through purchases and resume. Gauntlet joins at leg 9. Pairs start at 17 and Endless-only rules join the standard rotation at 25.

The tour has its own save. Return through the same menu to resume. League attempts and League leaderboards stay separate. The result shows points, route counts, best frame, highest cleared target and medal. This version uses existing interface components and text for medals and rule names.

## Evidence and reproduction

- Run `python3 tools/qa.py unit` for the reference strike, home mapping, seeded route offers, bag refill, save validation, shop gates and target tests. The generator checks 1,080 legs across three unlock pools.
- Run `python3 tools/qa.py e2e --journey JENDLESS --rendered` on a display or under Xvfb. The journey starts a League attempt, enters a tour, bowls, resumes both pit stops and the route board, rerolls, buys a Charm, resumes the shop, changes League, verifies the purchase, loses, checks the League save checksum and starts a new tour with a title kit. Captures go under `artifacts/endless/rendered`.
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
