# Agent task handoff — BAL-S5, Dull Pins eased

## Assignment
- **Objective** (owner, 2026-12-03): "The rule for D5 Boss on Salvage league may need some adjustments. I've yet to beat it. If you test it and discover the same, some possible options may be reduce pin value by 25%, or lower the point threshold. Don't want to break the scoring theme, but we can start first by seeing if you see the same."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Paths:** src/rules/rival_rules.gd (`PIN_VALUE_SCALE`), src/rules/score_log.gd, src/presentation/throw_lab.gd (comment); content/catalogue.json, content/catalogue/batches/E17-D03.json and E17-D18.json, content/leagues/rivals.json, content/leagues/salvage.json, content/fixtures/salvage_c20_league.json; docs/CONTRACTS.md; tests/mechanics_c20_test.gd, tests/salvage_c20_journey.gd, tests/salvage_c23_journey.gd.

## Finding
The simulation shows the same thing. The Salvage D5 boss (Grimewell's Dull Pins) is the hardest wall in any League for every profile:
- novice players lose 53% of the runs that reach it;
- average players lose 34%;
- accurate players lose 15%.

The same boss in the other Leagues is close to free: House D5 0 / 0 / 6%, Neon D5 0 / 15 / 12%.

Dull Pins halved every pin's Value, while the target curve is the same for every League. The Salvage Charms and Mult builds, the intended answer, could not make up a half.

## What changed
- **The owner's first option:** Dull Pins takes a quarter off every Value a pin adds (×0.75, rounded down per effect), instead of halving it.
  - The theme holds: pins still score less, and the rule still rewards Charm Value and Mult.
  - The target curve is unchanged.
- **Where it applies:** all three Dull Pins matches move with it (Grimewell in D2 and D5, and the D8 Championship with Rust).
- **Wording:** every text that said "halved" now says "cut by a quarter" or "three quarters". This covers the rule summary, the rule line, the score log ("Dull Pins: Three quarters of 10, rounded down"), the catalogue downside, Grimewell's signature and introductions, and the Polished Pin's "cannot dull it".

## Before and after
`qa.py balance` simulation: Salvage, the smart strategy, 60 seeded runs per profile. "Before" is the E24a baseline. "After" is `qa.py balance` on this commit.

| Profile | Lose the D5 boss (of runs reaching it) | Title rate | Championship lost | Reach D3 |
|---|---|---|---|---|
| Novice | 53% → **33%** | 0.00 → 0.02 | 100% → 75% | 0.40 → 0.44 |
| Average | 34% → **11%** | 0.02 → 0.12 | 90% → 56% | 0.62 → 0.67 |
| Accurate | 15% → **10%** | 0.18 → 0.35 | 63% → 36% | 0.90 → 0.93 |

- **Noise:** 60 runs per profile is noisy. An earlier scratch run of the same change gave D5 losses of 41 / 18 / 8% and titles of 0.00 / 0.07 / 0.27. Both runs point the same way.
- **Budgets:** every E24a budget still holds (content/balance/E24a.json), for example the accurate title rate of 0.06–0.45 and the average title rate of at most 0.2. `qa.py balance` passed.
- **Random buyer:** it still never wins a title.
- **The lower threshold** (the owner's second option) was not needed. The target curve is shared by every eight-Division League, so changing it for one League would also need a per-League override.

## Validation evidence
| Command | Outcome |
|---|---|
| `qa.py balance` | PASS: every budget holds; the figures are above. |
| `unit`, `content` | mechanics_c20 recomputed at ×0.75: a Wood strike scores 440 (it was 360), Tin's 5 rounds down to 3, and the log reads "Three quarters of 10". |
| J03C20, J03C23–J03C28, J22L03, JAVS1, JAVS2, J21R09 | PASS: rule text, log lines and the Polished Pin under the new scale. JAVS2's Spread check took 5 or 10 as the paid amount; under ×0.75 a dulled 10 is 7. |

## Limitations
- This is a simulation, not play. The owner's next attempts at D5 are the real test. If it is still a wall, the next step is a smaller cut (×0.8) or a per-League target override for Salvage D5.
