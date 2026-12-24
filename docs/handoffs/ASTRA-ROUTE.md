# Agent task handoff — W20-13, ASTRA-ROUTE, the route choice

## Assignment
- **Objective** (D11): Astra's P2 as the starting point: before a feature the shop offers Safe Lane or High Stakes, in every League. It stays only if the evidence supports it.
- **Owner's design** (2026-12-22): "there should be a route choice at D3 and D6 feature. In your tests, the risk should be tuned so 40-50% of test players win—expert/accurate players on the higher end." and "Winning both high stakes should net a total +10-15% title rate." On a decision card: a missed High Stakes target ends the run. Then: "Winning both should help an average player with a weak opening. The ceiling for accurate players should be +20%." They replace the owner's earlier "40-60% of safe won%" at Division 3 alone.
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:** src/rules/division_run.gd, league_run.gd, endless_run.gd; src/presentation/throw_lab.gd, shop_panel.gd; content/balance/E24a.json, content/leagues/*.json; tools/apply_balance.py, slice_strategies.gd, qa.py; tests/division_test.gd, league_spec_test.gd, endless_test.gd, strategy_comparison_test.gd, house_league_journey.gd (J22L01, which J22L02–J22L06 extend); docs/CONTRACTS.md.
- **Source:** branch `astra53/roguewood` (rules, buttons and their tests), rewritten so each League's numbers are content.

## What it does
Twice a run, in all six Leagues, a pane asks for the lane after the opener, before the shop opens (W20-14; W20-13 shipped it as two buttons in the shop's Next box):

| | House | Neon | Salvage | Royal | Spectral | Foundry | Base pay |
|---|---|---|---|---|---|---|---|
| **Division 3**, Safe Lane | 2200 | 2200 | 2200 | 2200 | 2200 | 2200 | $3 |
| High Stakes | 7600 | 6500 | 7700 | 8000 | 7100 | 6000 | $23 on a win |
| **Division 6**, Safe Lane | 8500 | 8500 | 8500 | 8500 | 8500 | 8500 | $3 |
| High Stakes | 16500 | 14000 | 18000 | 21500 | 16000 | 15500 | $23 on a win |

- A miss ends the run, as any lost match does.
- The first pick sticks, and the shop can't be read or used before it: it stands behind the pane in coarse pixel blocks, which clear on the pick (owner, 2026-12-22: "Let's just switch to a pane choice prompt overlay, and pixel blur the background shop."). W20-13 let a player read the offers first, and shopping or playing on without a pick took Safe Lane (Astra's rule).
- The Next line then shows the target and "High Stakes · $23 base" or "Safe Lane"; the payout slip says "High Stakes: $20 of the payout".
- A save keeps the choice alone. A run saved before this item, in that shop too, plays as before.
- The Endless Tour keeps its own per-leg routes; its legs drop the Leagues' `high_stakes`.

## Evidence (tools/slice_strategies.gd, the smart buyer)
"Won" is the feature's: the share won of the runs that reach it.

**Targets.** Each run's feature score against a target it cannot reach gives the share won at every target at once. 1,000 seeds per League and player at Division 3, 300 at Division 6 (reached on Safe Lane). High Stakes won, at the targets above:

| | House | Neon | Salvage | Royal | Spectral | Foundry | All six | Both players |
|---|---|---|---|---|---|---|---|---|
| Division 3, accurate | 51% | 53% | 51% | 54% | 50% | 51% | 51.5% | |
| Division 3, average | 40% | 37% | 39% | 36% | 40% | 39% | 38.3% | 45.8% |
| Division 6, accurate | 51% | 53% | 51% | 49% | 50% | 50% | 50.6% | |
| Division 6, average | 34% | 44% | 40% | 33% | 41% | 42% | 38.8% | 46.3% |

The gap between the two players is about 12 points, wider than the 40–50% band, so the target sits where the two straddle it.

**Reward.** Seeds 401–600 in all six Leagues, every run taking High Stakes both times; the title rate of the runs that win both, against the same seeds on Safe Lane (± one standard error):

| Extra pay each time | Accurate | Average | Average, weak opener |
|---|---|---|---|
| $0 | 32.1 → 35.9 (+3.8) | 24.6 → 24.6 (0) | 26.0 → 24.0 (−2) |
| $10 | 28.8 → 46.2 (+17.5 ± 3.3) | 19.1 → 30.2 (+11.1 ± 3.3) | 18.5 → 30.8 (+12.3 ± 5.6) |
| **$20** | 28.7 → 48.7 (**+20.0** ± 3.2) | 18.2 → 33.5 (**+15.3** ± 3.3) | 15.6 → 33.8 (**+18.2** ± 5.1) |

"Weak opener": Division 3's opener, at its pace over a whole match, is short of the High Stakes target. The $0 row is the check on the method: winning both picks out strong runs, and that alone is worth at most 4 points. The rest is the cash, which levels off after the first $10. The owner first asked for +10–15, then (2026-12-22) "Winning both should help an average player with a weak opening. The ceiling for accurate players should be +20%." $20 is that.

**When it is right** (D11: neither always nor never right for accurate players). Titles at $20 against always taking Safe Lane, seeds 401–600, all six Leagues, errors by seed because Leagues share seeds:

| | Accurate (Safe Lane 16.3%) | Average (Safe Lane 5.6%) |
|---|---|---|
| High Stakes both times | −2.3 ± 1.4 | −0.7 ± 0.8 |
| Only after an opener at 1.5 times its pace | +1.4 ± 0.8 (wins 82% of those) | not run |
| Only after an opener at twice its pace | +0.8 ± 0.6 (wins 83%) | +0.2 ± 0.2 (wins 68%) |

So always is wrong, and taking it after a strong opener is even to slightly good. Since a miss ends the run and about half miss, "always" stays below Safe Lane at any pay inside the owner's ceiling: only 29% of accurate runs win both.

**Astra's numbers** (+25% target, $3 extra, Division 3 only) were nearly free: accurate players won the feature 94.5% of the time against Safe Lane's 97.4%.

**The budgets** (`qa.py balance`, `--route=think`). The careful player there takes High Stakes after an opener at twice its pace (`--think=2`). At 1.5 Foundry, House and Salvage missed theirs (CI #1009, at $10). Seeds 1–200, accurate, at $20, the titles:

| | Safe Lane | Careful at 1.5 | Careful at 2 |
|---|---|---|---|
| Foundry, smart buyer (floor 6%) | 9.5% | 4.5% | 7.5% |
| House builds in 6–45% (3 needed) | 3 of 5 | 3 of 5 | 3 of 5 (echo_ruby 15.0, gold_growth 10.0, hook_artist 6.0, anchor_survivor 5.0, strike_chain 3.0) |
| Salvage builds in 6–45% (3 needed) | 3 of 4 | 2 of 4 | 3 of 4 (salvage_materials 7.0, strike_chain 6.5, salvage_copy 6.0, salvage_mods 5.0) |

House and Salvage sit at the edge of their three with or without the route, and Foundry's smart buyer near its floor: a content change can tip them (W20-14 tunes Foundry's builds). Foundry's two seed ranges disagree at 1.5 (−5.0 ± 2.0 on 1–200, a gain on 401–600), so read a single League's figure with care.

To measure again: `slice_strategies.gd --content=<league> --profile=<player> --only=smart --runs=200` with `--route=safe`, `high` or `think`; `routes` holds [times chosen, features won]. `--high-targets=<D3>,<D6>`, `--high-pay=` and `--think=` try other numbers without changing content.

## Verification
- division_test, league_spec_test, endless_test and strategy_comparison_test: the offer, the pick, the lock, saves (pending, chosen, tampered, older, and from a League without the route), the pay, the refusals, both Divisions in every League against the balance file (and no other Division), the Tour, the simulator's judging. Twenty-six deliberate breaks of the rules and the data, all caught.
- J22L01, headless and rendered: both Divisions' buttons, High Stakes through a resume, the HUD, the payout and the slip. J22L02–J22L06, rendered: both Divisions' buttons in each League's look, and a reroll taking Safe Lane.
- `qa.py unit`, content, integration; `qa.py balance` in all six Leagues and every journey in CI (CI #1010 PASS on `6993ab93`).
- Captures (portrait and landscape, every League; shared, not committed): j22_routes, j22_high_stakes, j22_route_payout, each `_d3` and `_d6`.
- **Not tested:** a real phone.

## Notes
- `qa.py balance` and `kits` now play with `--route=think`; `slice` and any other run keep Safe Lane.
- **Found on the way:** the HUD looked the match up in the schedule to number it, so a High Stakes feature would have read "Feature 0/3". It now uses the match's own index.
- **Not brought in:** tools/charm_comparison.gd from the same branch. W19-12b declined it (its question is settled).
- **Known limits:** the simulator's players are a model, not people. It also offers every live League's items in every League (handoffs/E22-L06.md); both arms share that.
