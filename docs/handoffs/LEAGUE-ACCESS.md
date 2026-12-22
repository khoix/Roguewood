# Agent task handoff — LEAGUE-ACCESS, fewer titles per League and a Division 8 route into Royal

## Assignment
- **Objective:** the owner's new access rule for every League from Royal on, replacing the 2026-12-12 rule (Royal any two of the first three titles, Spectral any three of the first four, Foundry any four of the first five).
- **Owner, 2026-12-22:** "Let's adjust that. One title (or two D8s) unlocks Royal. Two titles unlock Spectral. 3 for Foundry. 4 for Nature when it lands." And: "No, not clearing D8s, getting to D8."
- **Owner:** Claude. Reviewer: the repository owner, by PR.
- **State:** DONE.
- **Branch:** `claude/roguewood-wave20`, its own PR after the Around The World spare fix (PR #177) and before W20-12.
- **Paths:** src/career/unlock_graph.gd, src/clubhouse/clubhouse_model.gd, src/presentation/throw_lab.gd; content/career/unlocks.json and the eleven fixture registries; content/leagues/royal.json, spectral.json, foundry.json, house.json, neon.json; the kit pool notes in batches E17-D24, E17-D29 and E17-D35.

## The rule
- **Royal:** any one of the House, Neon and Salvage titles (`access_count` 1), or Division 8 reached in two of those three Leagues.
- **Spectral:** any two of the House, Neon, Salvage and Royal titles (`access_count` 2).
- **Foundry:** any three of the first five titles (`access_count` 3 in foundry.json; W20-12 registers it with that count).
- **Nature:** any four of the first six titles, when it is built. It has no content yet (W19-13c), so this is recorded in LEAGUE-CHECKLIST §1 for its spec.
- **"Getting to D8" (Claude's reading, said in the thread):** a League counts once a run's first roll in Division 8 is thrown, the moment the Career's `best_division` for that League becomes 8. That is the Endless Tour's test (`Tour.UNLOCK_DIVISION`). Winning Division 8 is not needed.
- **The Division 8 route is Royal's only** (the owner named it for Royal). Spectral and Foundry open on titles alone.

## How it is built
- **The registry:** a League may name `access_reach`: `{leagues, division, count}`. `UnlockGraph.build` refuses one whose `leagues` is empty or names a League not in the registry (or itself), whose `division` is not a whole number from 1 to 8, or whose `count` is not a whole number from 1 to its Leagues. Royal's is `{leagues: [league.house, league.neon, league.salvage], division: 8, count: 2}`, in unlocks.json, every fixture registry and royal.json.
- **The Career's records decide it,** not a gate: `access_met`, `league_open`, `opened_by` and `league_access` take the Career's `records`. A saved Career that already reached Division 8 in two of the three Leagues finds Royal open on its next load; nothing has to be migrated.
- **Reachability:** a reach route counts once enough of its Leagues can be played from a fresh Career (`_played`, a fixpoint over the Leagues the gates open). The cycle check follows a reach route's Leagues as it follows access gates.
- **The notice:** at a run's first roll in Division 8, the lab saves the new best Division and, when that opened a League (`opened_by_reach`), the aim line reads "Division 8 reached: The Royal League is open." It shows once: not for the first League to reach Division 8, not again later, and not when a title had opened Royal already.
- **The award page:** a title's run names Royal only when Royal was still locked, so the first title opens it and the second does not name it again; a Career that opened Royal by Division 8 does not see it named at all.

## What the player sees
- The League Board, fresh: "Locked: Needs 1 of: House League champion, Neon League champion, Salvage League champion; or Division 8 reached in 2 of: House League, Neon League, Salvage League". With Division 8 reached in the House League: "...; or Division 8 reached in 1 more of: Neon League, Salvage League".
- Spectral on the Board: "Locked: Needs 2 of: House League champion, Neon League champion, Salvage League champion, Royal League champion", then "Locked: Needs 1 more of: ..." naming the titles not yet won.
- The Clubhouse records: "Locked: 1 of these: Win the House League; Win the Neon League; Win the Salvage League; or reach Division 8 in any 2 of the House League, the Neon League and the Salvage League", then "... in 1 more of the House League and the Salvage League". Spectral: "Locked: 2 of these: ...".
- A title's sheet: the House, Neon and Salvage titles open the Royal League; each is a step toward Spectral ("the Royal League and a step toward the Spectral League.").
- The House and Neon champions' first-clear lines now say their title opens the Royal League (any one of the first three titles); Neon's no longer says it opens Spectral, which had been out of date since 2026-12-12.
- The kit pool notes (Royal, Spectral and Foundry kits) give the new counts.

## Balance
- No target, price or reward changes. A new Career reaches Royal after one title (or two Division 8 runs) instead of two titles, so the Royal Kit and Court Kit arrive sooner and Spectral one title earlier. The per-League balance checks are unaffected: each League's simulation starts from its own kit.

## Validation evidence
| Command | Outcome |
|---|---|
| `qa.py import` | PASS |
| `qa.py unit` | PASS (career_test: `access_reach` validation and reachability; league_royal_test, league_spectral_test, league_spec_test, clubhouse_test) |
| `qa.py content`, `integration` | PASS |
| `qa.py e2e` J22L01, J22L02, J22L04, J22L05, JKIT1, J10, J11 | PASS. J22L02 reaches Division 8 in the Neon League with the House League's Division 8 set through the Career API (J22L01 reaches it in play) and sees the notice and Royal open; J22L01 sees no notice and Royal still locked; J22L04 shows the Division 8 progress text, then one title opens Royal; J22L05 opens Spectral on two titles |
| Mutation check (scratch, not committed) | 7 of 7 caught: the reach route ignored; Division 8 not enough (> for >=); the notice on every Division 8 roll; reachability without the route; the Board's records text without the route; Spectral back to 3; the `access_reach` validation off |

## Captures
Rendered at phone portrait (450 × 800) and landscape (800 × 450), shared with the owner (not committed): the Board's Royal card with Division 8 reached in the House League ("...; or Division 8 reached in 1 more of: Neon League, Salvage League"), Spectral's card ("Locked: Needs 2 of: ..."), and the lab's notice in a Neon run's Division 8 ("Division 8 reached: The Royal League is open.", a toast above the aim hint). Each uses the existing Board and toast styling; nothing new is drawn.
