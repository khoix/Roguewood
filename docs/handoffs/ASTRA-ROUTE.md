# Agent task handoff — W20-13, ASTRA-ROUTE, the route choice

## Assignment
- **Objective** (D11): Astra's P2 as the starting point: after Division 3's opener the shop offers Safe Lane or High Stakes, in every League. It stays only if the evidence supports it.
- **Owner's change** (2026-12-22): "Adjust high stakes variables so it equal 40-60% of safe won%."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:** src/rules/division_run.gd, league_run.gd, endless_run.gd; src/presentation/throw_lab.gd, shop_panel.gd; content/balance/E24a.json, content/leagues/*.json; tools/apply_balance.py, slice_strategies.gd, qa.py; tests/division_test.gd, league_spec_test.gd, endless_test.gd, strategy_comparison_test.gd, house_league_journey.gd (J22L01, which J22L02–J22L06 extend); docs/CONTRACTS.md.
- **Source:** branch `astra53/roguewood` (rules, buttons and their tests), rewritten so each League's numbers are content.

## What it does
Once a run, in all six Leagues, the shop after Division 3's opener shows two buttons in its Next box:

| | House | Neon | Salvage | Royal | Spectral | Foundry | Base pay |
|---|---|---|---|---|---|---|---|
| **Safe Lane** | 2200 | 2200 | 2200 | 2200 | 2200 | 2200 | $3 |
| **High Stakes** | 7300 | 6300 | 7300 | 7600 | 6700 | 5900 | $13 on a win |

- The first pick sticks. Buying, selling, rerolling, melting, casting or playing on without a pick takes Safe Lane (Astra's rule; the melt and the cast are newer than Astra's branch).
- The Next line then shows the target and "High Stakes · $13 base" or "Safe Lane"; the payout slip says "High Stakes: $10 of the payout".
- A save keeps the choice alone. A run saved before this item, in that shop too, plays as before.
- The Endless Tour keeps its own per-leg routes; its legs drop the Leagues' `high_stakes`.

## Evidence (tools/slice_strategies.gd, the smart buyer, main `5edd6ef`)
"Won %" is the feature's: the share won of the runs that reach it.

**Astra's numbers were nearly free.** At +25% (2750) with $3 extra, accurate players won the feature 94.5% of the time against Safe Lane's 97.4%, and a player who judges by the opener took High Stakes 92–96% of the time. Even +50% was taken 87–93% of the time.

**Targets.** Each run's feature score against a target it cannot reach gives the share won at every target at once (checked against real runs at 6900: identical counts). On 1,000 seeds per League and player, High Stakes' wins as a share of Safe Lane's:

| | House | Neon | Salvage | Royal | Spectral | Foundry |
|---|---|---|---|---|---|---|
| Accurate | 55.6% | 56.2% | 55.9% | 58.1% | 55.4% | 55.1% |
| Average | 43.5% | 42.8% | 44.7% | 40.3% | 45.3% | 43.8% |
| Targets that keep both in 40–60% | 7000–7600 | 6100–6400 | 6900–7700 | 7500–7600 | 6400–7200 | 5600–6100 |

One target for every League puts at most 9 of the 12 in the band. The standard error of a share is about 2 points. The 400 seeds tried first gave targets 100–400 points apart from these, and Leagues share seeds, so error bars are by seed.

**Pay.** Full runs on seeds 401–600, all six Leagues; feature won % / title won %, then titles against always taking Safe Lane (± one standard error). "Judging" takes High Stakes when the opener's points a frame, over a whole match, reach its target.

| | Safe Lane (as before) | High Stakes | Always High, titles | Judging, titles |
|---|---|---|---|---|
| Accurate, $3 extra | 98.4 / 16.3 | 56.9 / 13.0 | −3.3 ± 1.3 | −0.2 ± 0.9 |
| **Accurate, $10 extra** | 98.4 / 16.3 | 56.9 / 16.1 | −0.3 ± 1.4 | +1.5 ± 1.0 |
| Average, $3 extra | 96.0 / 5.6 | 41.8 / 4.5 | −1.1 ± 0.8 | −0.3 ± 0.5 |
| **Average, $10 extra** | 96.0 / 5.6 | 41.8 / 5.4 | −0.2 ± 0.8 | +0.2 ± 0.6 |

At $10, always taking High Stakes is as good as never taking it. A judging accurate player takes it 50% of the time and wins 80% of those. So it is neither always nor never right (D11), though the gain from judging is within about 1.5 standard errors.

To measure again: `slice_strategies.gd --content=<league> --profile=<player> --only=smart --runs=400` with `--route=safe`, then `--route=high`; `routes` holds [times chosen, features won]. `--high-target=` and `--high-pay=` try other numbers without changing content.

## Verification
- division_test, league_spec_test, endless_test and strategy_comparison_test: the offer, the pick, the lock, saves (pending, chosen, tampered, older, and from a League without the route), the pay, the refusals, every League's numbers against the balance file, the Tour, the simulator's judging. Twenty deliberate breaks of the rules, all caught.
- J22L01, headless and rendered: both buttons, High Stakes through a resume, the HUD, the payout and the slip. J22L02–J22L06: both buttons in each League's look, and a reroll taking Safe Lane.
- Also PASS: `qa.py unit`, content, integration; J05, J06, J07, J11, J03C46, JDATA, JENDLESS, JUI86.
- Captures (portrait and landscape, every League; shared, not committed): j22_routes, j22_high_stakes, j22_route_payout.
- **Not tested:** a real phone.

## Notes
- `qa.py balance` and `kits` now play with `--route=think` (the random buyer flips a coin); `slice` and any other run keep Safe Lane.
- **Found on the way:** the HUD looked the match up in the schedule to number it, so a High Stakes feature would have read "Feature 0/3". It now uses the match's own index.
- **Not brought in:** tools/charm_comparison.gd from the same branch. W19-12b declined it (its question is settled).
- **Known limits:** the simulator's players are a model, not people. It also offers every live League's items in every League (handoffs/E22-L06.md), which makes builds a little stronger or weaker than a real Career's; both arms share that.
