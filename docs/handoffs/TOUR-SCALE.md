# Agent task handoff — TOUR-SCALE, Endless High Stakes follows the player

## Assignment
- **Objective** (owner, 2026-12-23): "To be clear, I want it to challenge all bowlers, not just good ones. But right now, it only challenges poor bowlers. The challenge should scale with the game being played, yes. Putting it in the high stakes makes perfect sense." and "Make sure it isn't just accounting for bowling skill, but also the build." The proposal ([doc](https://claude.ai/artifact/BS8cBmhWubEexk5pm7G8RH)) was approved on a decision card: "Build it as proposed".
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:** src/rules/endless_run.gd; content/endless/endless.json (`high_stakes`); src/presentation/throw_lab.gd, endless_board.gd, shop_panel.gd; tests/endless_test.gd, endless_journey.gd (JENDLESS); tools/endless_balance.gd; docs/CONTRACTS.md, docs/ideas/endless-tour.md.

## The rule
Only the Endless Tour's High Stakes changes. Safe Lane, Gauntlet and the Leagues' High Stakes (W20-13) are as they were.

- **The build:** what one reference strike banks (`EndlessRun.worth`), under the Checkpoint's scoring rules for the Checkpoint. Rules of the roll or the throw don't change it.
- **The bowling:** each banked frame as a share of a strike's worth when it was bowled; the last twelve are kept. The usual frame is the middle of all two-frame averages. Until twelve frames, an average bowler's four fill in. It falls at most 10% a leg, so bowling badly on purpose buys little.
- **The targets:** a usual match is two usual frames with the build at the route choice. Opener 60%, Feature 80%, Checkpoint 100% of it (one frame for Short Match), each at least Safe Lane and 10%. They lock before the shop, as before.
- **Always rising:** when the Checkpoint's rules cut the build, the Opener and Feature ask 60 and 80% of the Checkpoint instead. This was not in the proposal: without it a Feature could ask more than its Checkpoint.
- **No history** (the first leg, or a Tour saved before this): Safe Lane and 25%, the old rule.
- **Pay:** 3 Tour Points a match (was 1.5); double base pay stays.
- **The card says nothing of it** (owner, 2026-12-23, on the proposal's Bowling and Build meters: "Remove those. We don't need to expose to the player how or where we're ranking them. That defeats the purpose of the gamble."): no meters, no rise over Safe Lane, and no Floor, Build or Previous Leg tag on High Stakes, on the route card, in the shop's Next box or in the rules sheet. The targets, the rule, the pay and the points show. Safe Lane and Gauntlet keep their tag.
- **Each route card wears its League's colors** (owner, 2026-12-23: "for the routes prompt, thematically color each option by its league."): felt, edge, plates and button from `LeagueCarousel.LOOKS`, by `EndlessBoard.dress`. The focus ring stays the screen's own.

## Evidence
Simulated players (tools/slice_strategies.gd's profiles) on fresh seeds, legs 2 on, with this code. Each leg is played out on a copy against Safe Lane, against the old 25% on Safe Lane's leg, and against the High Stakes card.

Six kits, a smart and a random buyer, 90 seeds each; thirds by the build against its Checkpoint:

| Clears all three matches | Safe Lane | Old +25% | New |
|---|---|---|---|
| Novice: weak / middling / strong build | 28 / 47 / 79% | 24 / 36 / 74% | 41 / 43 / 40% |
| Average: weak / middling / strong build | 54 / 68 / 87% | 35 / 54 / 78% | 42 / 49 / 51% |
| Accurate: weak / middling / strong build | 73 / 91 / 91% | 49 / 84 / 84% | 57 / 70 / 52% |
| All legs: novice, average, accurate | 51, 70, 85% | 45, 56, 72% | 41, 47, 60% |

Players who spend everything in every shop (60 seeds):

| Legs | Average, old | Average, new | Accurate, old | Accurate, new |
|---|---|---|---|---|
| 2–3 | 82% | 80% | 97% | 87% |
| 4–6 | 91% | 67% | 95% | 69% |
| 7–9 | 90% | 52% | 91% | 54% |
| 10–13 | 83% | 44% | 78% | 46% |

The points and cash tests are in the proposal: at 1.5 points High Stakes cost average and accurate players points at every stage; at 3 it gains early and late and costs a little between.

## Verification
- `endless_test`: the shares, the usual frame, the targets, the rules in a strike's worth, Safe Lane unmoved, every generated leg to 45 valid after a save round trip, altered cards refused, a card from before the rule. Twenty-one deliberate breaks of the rule, all caught.
- JENDLESS headless and rendered: the first leg's card, no rating on it before or after real throws, the same offer after a resume, 3 points and the pay for a High Stakes match. Every League's colors on its card and button. Captures opening, routes, late_routes and routes_* (all six Leagues), portrait and landscape, looked at (shared, not committed).
- `qa.py unit`, content, integration.
- **Not tested:** a real phone; legs past 16 with simulated players.

## Notes
- **Known limit:** legs 2 and 3 stay soft for players who shop well, because one early shop can double a build after the targets lock. Predicting that growth made the route far too hard for everyone else.
- To tune: `high_stakes` in content/endless/endless.json (`shares`, `least`, `hold`, `half_points`).
