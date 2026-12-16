# Roguewood P1 follow-up

**DONE** on `astra53/roguewood`. [GitHub Actions #874](https://github.com/khoix/Roguewood/actions/runs/49892087587) passed on `191d4a5`, including the game, both art jobs and both simulation jobs covering all five Leagues.

This covers items 4–6 of [astra35-REVIEW.md](../../astra35-REVIEW.md). The branch includes [Wave 19's completed decisions](W19-12b.md) through `345d8e4` (PR #142). The owner asked to work on P1 here, including the second-roll slip previously deferred as G19. No League targets, E24a thresholds or music loading changes in this follow-up.

## 4. Compare how kits play

Use Godot 4.5.2 from the project root. The comparison policies are opt-in. The regular simulator and CI budgets keep their existing policies.

```sh
godot --headless --path . --script res://tools/slice_strategies.gd -- --compare --content=neon --profile=novice --only=house_only,curve_score,curve_house --runs=500
godot --headless --path . --script res://tools/slice_strategies.gd -- --compare --content=house --profile=novice --only=smart,spare_kit,leave_kit --first-seed=201 --runs=12
godot --headless --path . --script res://tools/slice_strategies.gd -- --compare --content=spectral --profile=average --returning --only=order_kit,head_last,echo_kit --first-seed=201 --runs=12
```

- The first policy is the reference. Reports pair matches won by starting seed, count openers, outcomes, balls, retriggers and moves against Charm Freeze, and show each boss's reach count, conditional clear rate and score relative to target. Choices may change later draws.
- Played frames use the real seeded hand. For shop comparisons, each collection gets a fixed illustrative four-card deal. The forecast spends the opener before picking the cleanup ball and values spares, opens and strikes under upcoming rules. `curve_kit` shops for curves. `leave_kit` aims to leave one when Lone Survivor pays and avoids doing so under Clean Sweep. The probes try moving a weaker Charm into the frozen slot before the boss.
- `--career=path/to/export.json` reads a Player Data export for actual shop gates and League and kit eligibility. Use it instead of either unlock flag. The tests use generated profiles. No player export is required or included.

| Novice Neon, seeds 1–500 | Opener clears | D1 boss clears among those reaching it |
| --- | ---: | ---: |
| Straight House | 385/500 | 42/192 |
| Curved scoring with straight pinfall | 467/500 | 131/338 |
| Curved scoring and pinfall | 471/500 | 141/353 |

The curved House strategy won more matches on 250 seeds, tied on 236 and won fewer on 14. These are synthetic throws. The large scoring difference supports showing the incentive. A static split-color jewel now marks each standing Prism Pin while the charged spin qualifies. The comparison uses the same spin threshold as scoring, before changes to hook strength. House Pins suppresses the cue.

| Average Spectral, returning pool, seeds 201–212 | Mean matches won | D2 boss | D6 boss | Freeze moves |
| --- | ---: | ---: | ---: | ---: |
| Order | 11.67 | 9/11 | 2/4 | 8 |
| Head pin last | 14.67 | 10/11 | 5/6 | 9 |
| Echo | 16.00 | 10/11 | 4/10 | 9 |

The head-last experiment places the head pin last in the synthetic order while preserving the knockdown count. Compared with order, six attempts went farther, five tied and one fell short. Echo recorded 456 retriggers. This checks sensitivity to order under optimistic control. [E22-L05](E22-L05.md) measured 3.3 and 3.9 matches for order and echo before Wave 19, and W19-12b measured 11.4 and 14.2. The pools, policies and samples differ. Keep the existing G20 caveat about Neon and Spectral's third build.

## 5. Charms and sales

```sh
godot --headless --path . --script res://tools/charm_comparison.gd -- --runs=0
godot --headless --path . --script res://tools/charm_comparison.gd -- --content=house --profile=novice --only=smart,spare_kit --first-seed=301 --runs=60 --variants=live
godot --headless --path . --script res://tools/charm_comparison.gd -- --content=salvage --profile=accurate --only=strike_chain --first-seed=301 --runs=24 --variants=live
```

All probes keep other items at Wave 19 values and operate on catalogue copies. Both tools accept `--out=path.json`. Omit `--variants` to compare every row. With ten Wood pins, a Clean House Ball, no boss and a single $5 Charm, the nine-plus-one scores are as follows.

| Variant | Pin Counter | Spare Change |
| --- | ---: | ---: |
| Historical +6 | 1,560 | 1,040 |
| Counter capped at +5 | 910 | 1,040 |
| Spare Change +10 | 1,560 | 1,560 |
| Both proposals | 910 | 1,560 |
| Wave 19 live +12 | 1,560 | 1,820 |

- Keep the shipped +12 and uncapped Pin Counter. The specialist wins the spare, while both novice buyers still take Pin Counter in both orders on a controlled $5 shelf. No eligible pair appeared naturally on the original shelves in the 60-seed House comparison.
- Novice House, +6 versus +12, produced the same match count on every matched seed for each policy. Smart cleared D1 in 33/60 and the Custodian in 18/27 encounters. Spare kit cleared D1 in 30/60 and the Custodian in 15/22. Spare kit bought Spare Change three times at +6 and four times at +12. Neither policy won a title. The ten-seed comparison of all five variants (301–310) had no Pin Counter purchases, limiting what it says about the cap.
- Accurate Salvage strike chain went farther on six seeds and fell short on two. Titles and distinct winning Charm sets went from three to four out of 24 attempts. Two seeds gained titles and one lost a title. These small samples do not establish a general survival improvement.
- W19-12b retired paid removal at the owner's direction. Sales stay available. No paid exchange was added. Existing sale, replacement and legacy ledger behavior stays intact.

## 6. Second-roll decision

During roll-two aim the slip shows the remaining rack, the number down, the spot of a sole survivor and estimated banks. Rings mark standing bonuses that actually fire, including Charms and eligible payouts. Tap the slip for the active items, Value × Mult, assumptions and the previous frame's available scoring steps. The previous explanation uses session history. The feature adds no save fields.

Nudge moves the dot to its new spot and keeps the pin number for scoring. The details sheet keeps keyboard focus inside it, returns focus to the slip on close and waits for a reticle drag to end before opening.

The preview shares the live loadout, modifiers, tactics, growth, frame context and banking rules. It resolves a straight miss and a straight Clean conversion on a private frame using the selected ball, without spending cards. An active Ouija hook replaces the straight assumption. Clean Sweep explicitly warns that an open frame banks zero. Phasing or an uncertain knockdown order suppresses the spare estimate. The cached comparison is independent of reticle motion and charges. Actual throws can differ in grade, spin, side, contact and rebound.

## Verification

Godot 4.5.2 stable on Linux, with software rendering for the captured journeys.

| Check | Evidence |
| --- | --- |
| Unit, content, integration | Passed. The preview tests cover bank parity, immutability, standing and frozen bonuses, declined payouts, Scepter, Echo, automatic hooks, strikes and One and Done. The simulator tests cover seed pairing, deck usage, rule restrictions, purchases and Career eligibility. |
| Simulator controls | The default average Neon output for two seeds with `house_only,smart,neon_curve,neon_straight` matched `345d8e4` byte for byte. Every controlled Charm score passed. |
| J02 rendered | The miniature rack matched the three survivors. Review left the target, history and score intact. The breakdown retained focus. The next frame's ten-pin leave still offered the prior scoring steps. |
| J03C06 and J03C16 rendered | Nudge moved the miniature dot to the new spot. Curved cleanup marked only the surviving Prism. |
| J22L02, J05, JUI86, JUI53 and JTUT | Passed the Neon League, shop, sales, Pins view and tutorial journeys. A separate touch-gesture capture verified both Neon markers without Assist. |
| Controlled 390 × 844 fixture | A Clean nine with an Anchor at spot 7 showed 400 on a miss and 260 on a Clean spare. The Division 2 Custodian changed those banks to 0 and 260. The fixture supplied the first-roll report and used the actual match screen. |
| JW01 in Chromium | Passed the 390 × 844 interaction, the same rack and estimate after reload and import, and offline play. Web pack 43,511,564 bytes under the 50 MB budget. One earlier concurrent run failed an unrelated loader animation assertion. The full isolated rerun passed with no loader changes. |

No physical phone or first-time-player testing was performed. A useful next playtest is to ask whether players can name the remaining spot and pick the higher-paying outcome in the two Anchor cases before opening the breakdown.
