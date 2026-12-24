# Agent task handoff — KIT-FO (W20-14: Foundry's kits, its builds, its two workshop upgrades, and the lane pane)

## Assignment
- **Objective:** W20-14 (docs/AI-HANDOFF.md, Wave 20; High):
  - the Foundry and Forge Kits rebuilt from Foundry's own items, the loadouts the owner's from Claude's probes; the kit-art prompts; `qa.py kits` and a balance re-run;
  - Foundry's committed builds in the accurate player's 0.06–0.45 title band (G14, G15, G20; owner, 2026-12-22, W20-12's card; W20-12 measured 0 of 5);
  - the Smelter's and the Pattern Shop's price or effect (G17);
  - added by the owner while W20-13 was under review (2026-12-22): the lane is picked in a pane before the shop, over the shop in pixel blocks.
- **Owner:** Claude. **Reviewer:** the repository owner, by PR.
- **State:** built, both loadouts picked by the owner (2026-12-22, decision cards); PR #188, merged 2026-12-22.
- **Branch:** `claude/roguewood-wave20`.

## The kits
Both hold only what the player can already see: the starting kit takes items that are in the shop from the first run; the title kit may take the rivals' items too.

| Kit | Pins | Balls | Money |
|---|---|---|---|
| **Foundry Kit** (start) | Iron at 7 and 10, Wood elsewhere | 2 Wrecking, 2 Hammer, 2 Spark | $6 |
| **Forge Kit** (Foundry title) | Tempered at 2 and 3, Wood elsewhere | 2 Counterweight, 2 Wrecking | $6 |

Both are the owner's picks from Claude's options (two decision cards, 2026-12-22). The Foundry Kit's others were two Spare Balls for the Spark Balls, and the interim kit; the Forge Kit's were a Detonator with Spark Balls, a Boiler, and the interim kit.

**Foundry Kit probes** (smart buyer, `--route=think`; accurate 200 seeds, the others 100):

| Loadout | Accurate title | Average title / Division 3 | Novice Division 1 |
|---|---|---|---|
| **2 Wrecking, 2 Hammer, 2 Spark** | 0.160 | 0.06 / 0.72 | 0.86 |
| The interim kit (W20-2) | 0.075 | 0.00 / 0.65 | 0.68 |

On an earlier tuning (Hot Iron at +6, toppled pins at half Value under Blast Doors), two Spare Balls in place of the Spark Balls played the same. An all-Wood rack with 2 Wrecking, 2 Spark and 2 Spare played about the same too (0.175) and lost the League's Iron.

**Forge Kit probes** (accurate, everything unlocked, 100 seeds):

| Loadout | Title |
|---|---|
| **Tempered at 2 and 3; 2 Counterweight, 2 Wrecking; $6** | 0.35 |
| The same with a Boiler at 5 | 0.32 |
| Tempered at 2 and 3, Detonator at 5; 2 Wrecking, 2 Spark; $6 | 0.32 |
| Three Tempered, $10 | 0.59 (too strong) |
| The interim kit (W20-2) | 0.21 |
| The Tournament Kit in Foundry, for scale | 0.07 |

**Carried to other Leagues, and the other kits in Foundry** (smart buyer, 60 seeds):

| Kit and League | Accurate title | Average title / Division 3 | Novice Division 1 |
|---|---|---|---|
| Foundry Kit in House | 0.23 | 0.03 / 0.70 | 0.65 |
| in Neon | 0.33 | 0.05 / 0.78 | 0.60 |
| in Salvage | 0.32 | 0.07 / 0.67 | 0.58 |
| in Royal | 0.07 | 0.00 / 0.57 | 0.63 |
| in Spectral | 0.27 | 0.08 / 0.60 | 0.63 |
| Forge Kit in House | 0.27 | 0.05 / 0.67 | 0.72 |
| in Neon | 0.43 | **0.28** / 0.77 | 0.67 |
| in Salvage | 0.38 | **0.23** / 0.75 | 0.60 |
| in Royal | 0.33 | 0.00 / 0.78 | 0.68 |
| in Spectral | 0.42 | 0.15 / 0.68 | 0.70 |
| Forge Kit in Foundry | 0.42 | 0.18 / 0.75 | 0.90 |

- **The Foundry Kit** meets every budget in every League.
- **The Forge Kit** runs strong away from home. Average players pass their 0.20 title limit in Neon and Salvage, and without buying it clears Division 2 18–25% of the time in House, Neon, Royal and Spectral (limit 15%). The live Scrapyard and Court Kits do so too (handoffs/KIT-1.md), and the owner accepted title kits as rewards that are not held to the starting kits' budgets (2026-12-09), so it was left.
- **Six visiting kits are weak in Foundry** for an accurate player, under 0.06: Afterglow and Neon 0.03, Tournament 0.02, Salvage, Séance and Spectral 0.05. The House, Royal, Court and Scrapyard Kits are inside (0.07 to 0.15).

## The items tuned
| Item | Was | Now |
|---|---|---|
| Wrecking Ball | +10 Value per pin it hits itself | +20 |
| Dead Weight | +1 Mult per pin heavier than Wood (−1 per lighter) | +2 (−1) |
| Blast Radius | +15 Value per blasted pin | +30 |
| Hot Iron | +2 Mult per roll in a row | +4 |
| Safety Valve | saves a frame at a fifth of the target | at half of it |

Prices, rarities and rules are unchanged. Pressure Gauge, Blast Doors and every rival are unchanged: half Value for toppled pins under Blast Doors was measured too (blast build 0.085 at Blast Radius +15) and was not needed.

## The builds
Accurate player, the new Foundry Kit, `--route=think`, 200 seeds a cell (standard error about 0.02):

| Build | W20-12 | Seeds 1–200 | Seeds 201–400 (never tuned on) |
|---|---|---|---|
| foundry_heavy | 0.025 | 0.140 | 0.135 |
| foundry_blast | 0.010 | 0.110 | 0.145 |
| foundry_pressure | 0.015 | 0.065 | 0.065 |
| foundry_first | 0.010 | 0.075 | 0.055 |
| strike_chain | 0.005 | 0.030 | 0.030 |

**Four of five are in the band** on seeds 1–200, which `qa.py balance` checks, and three on 201–400, where the theme buyer falls just under it. Pressure and the theme buyer sit near its floor. The strike chain is a House build and has no part made for Foundry.

**Part of the 0 of 5 was the simulator.** It is corrected for what was measured in the real physics (240 wide-aim throws a ball):
- It scored no ball modification for any League; it does now, except under Rust. Hot Iron, Heavy Set and every other one had counted for nothing.
- Foundry's players counted one direct hit a roll; real throws make 2.4 (2.7 under Blast Doors), a Spark Ball 1.25.
- A Spark Ball's burst felled 2 pins in the simulator and 5.9 in the lane, by itself or through the pins it moves.
- The Wrecking Ball strikes about as often as the Hammer (+0.10 in the simulator's table), the Spark Ball a little more than the House Ball (+0.03).
- Foundry's players throw the Wrecking Ball before the Hammer, and the theme buyer passes over the Flux Coat, the Shrapnel Coat and Rivet, whose worth is in the lane and not in the simulator's throws.

The direct hits and the ball order are Foundry's only. The other five Leagues' reports change only where a ball modification scores.

## The workshop upgrades (G17)
Smart buyer, accurate, 200 paired seeds, the difference from the same player without the upgrade. "Bought" is at its $6 at the first Division 2 visit; "given" is free at the first visit.

On the shipped code and the new Foundry Kit, beside two live upgrades:

| Upgrade, bought | Titles (0.160 without) | Matches a run | Used a run |
|---|---|---|---|
| **Smelter** | 0.130 | −2.40 ±0.92 | 1.5 melts |
| **Pattern Shop** | 0.085 | −3.03 ±0.83 | 3.4 copies |
| Clearance Tag (live) | 0.080 | −2.44 ±0.87 | |
| Punch Card (live) | 0.075 | −2.60 ±0.85 | |

The probes that chose the change were run on the same kit, while the items were still being tuned (Hot Iron at +2, Heat Sink at +40, Blast Doors at half Value); each line compares two players with the same items:

| Upgrade | Titles (0.110 without) | Matches a run | Used a run |
|---|---|---|---|
| **Smelter, one item into one rarer; bought** | 0.150 | −1.02 ±0.91 | |
| Smelter, one item; given | 0.195 | +0.73 ±0.86 | 1.4 melts |
| Smelter as it was (two into one); given | 0.100 | −0.13 ±0.24 | 0.1 melts |
| **Pattern Shop at $1 under the price; bought** | 0.155 | −1.22 ±0.77 | 3.8 copies |
| Pattern Shop at the price; bought / given | 0.100 / 0.200 | −1.85 ±0.81 / −0.01 ±0.61 | 3.3 copies (given) |
| Pattern Shop at $2 under; bought / given | 0.220 / 0.315 | −0.10 ±0.85 / +1.48 ±0.66 | 4.9 copies (given) |
| Pattern Shop as it was (+$2); given | 0.160 | +0.08 ±0.24 | 0.8 copies |
| Clearance Tag (live), bought | 0.145 | −0.83 ±0.82 | |
| Punch Card (live), bought | 0.140 | −0.90 ±0.81 | |

- **The Smelter melts one item, not two.** A run seldom held two of one kind and rarity that it could spare: given for nothing it melted 0.13 times a run. Choosing the pour (best of three) or paying $4 a melt changed nothing. Melting one item into a random one a rarity up is used 1.4 times a run.
- **The Pattern Shop's copy costs $1 less than its price, not $2 more.** At the price itself it earned back less than the live upgrades do; at $2 under it won twice the titles, which is too much for $6.
- **G17 is closed:** each now costs this buyer what a live upgrade does, within the measurement's error, and is used in most runs. No upgrade earns its $6 back in the simulator, live ones included: this buyer values held money above any upgrade, as W20-9 found. The Pattern Shop reads lowest of the four, by half a match, less than its error.

## The lane pane
CONTRACTS, W20-13, "The pick comes before the shop". Owner's words, 2026-12-22: "Let's just switch to a pane choice prompt overlay, and pixel blur the background shop"; approved from captures the same day ("Yes, use it"). J22L01 plays it at Divisions 3 and 6 (the pane before the shop, no tap or focus reaching the shop behind, the pick kept through a restart, both lanes), and each League's full journey picks its lanes on it. Six deliberate breaks were caught.

## Files
- `content/leagues/foundry.json`: both kits. `content/catalogue.json` with batches E17-D35 (kits, upgrades), E17-D37 and E17-D38 (the items' amounts): `apply_balance.py --check` holds them together.
- `src/rules/shop.gd`: `meltable`, `smelt_pool`, `smelt` (one item), `cast_price`; the partner search is gone. `src/rules/upgrades.gd`: `CAST_DISCOUNT` and the two texts.
- `src/presentation/`: `throw_lab.gd` and `card_view.gd` (the one-question Smelter sheet, the faces), `shop_panel.gd` (the dim covers the whole screen after a turn), `endless_board.gd` and the new `shop_veil.gdshader` (the lane pane).
- `tools/slice_strategies.gd`: the corrections above and the one-item melt.
- `content/balance/E24a.json`: Foundry's committed builds are now enforced.
- `docs/art/briefs/KIT-FO-NANO-prompts.md`: one image with both kits, for W20-15 (now image 15 of FOUNDRY-NANO-pack2-prompts.md).
- Tests: mechanics_c45, mechanics_c46, strategy_comparison, league_foundry, league_spec; J03C45, J03C46, J22L01, J22L06.

## Validation evidence
| Command | Outcome |
|---|---|
| `qa.py unit` (with main at PR #187 merged in), `content`, `apply_balance.py --check` | PASS. The rules are in mechanics_c45_test and mechanics_c46_test, the kits in league_foundry_test and league_spec_test, the simulator's melt and ball order in strategy_comparison_test. |
| `qa.py balance --league foundry` | PASS: smart title 0.07 accurate and 0.08 average, average Division 3 0.72, novice Division 1 0.85, House items only 0.00 at Division 2, random buyer 0.00; committed builds 4 of 5, now enforced. The other five Leagues' run in CI. |
| Kit pairings, as `qa.py kits` plays them (60 seeds, three players): the two new kits in all six Leagues, and the other ten in Foundry | Run: 66 simulations, 132 checks, 12 outside the budgets, reported and not enforced (below). The other fifty pairings hold no kit or League this item changed and were not run again. |
| J03C46 headless and rendered | PASS: the one-question Smelter sheet and the Pattern Shop's price, by touch and keys, in portrait and landscape; captures looked at. |
| J22L01 headless and rendered | PASS: the lane pane at Divisions 3 and 6; captures looked at in both orientations, and approved by the owner. |
| J22L06 headless | PASS with the new Foundry Kit. |
| Mutations | Twenty-four caught: 6 on the lane pane, 14 on the Smelter's and the Pattern Shop's rules and price, 4 on the kits and the ball order. |
| CI | Bootstrap #1013 (`0cb1fc87`) and #1016 (`0a37bf37`), the lane pane: PASS. #1017 (`53de51df`), the tuned items on the interim kit: FAIL on one check, Foundry's smart title 0.05 against 0.06; the new kit is the fix. #1019 was superseded by the next push. #1021 (`2dba1cb4`), the final code with main at PR #187 merged in: PASS, every suite, every journey and all six Leagues' `balance`. |

## Limitations
- **The simulator is a model.** Its worths for the Hammer, the Wrecking Ball and the Spark Ball come from wide-aim throws in the real physics, and the Hammer's +0.10 is more than those throws show; it was left because every League's saved figures use it.
- **The pressure build and the theme buyer sit near the band's floor** (0.065 and 0.055 at their lowest). The check needs three of five; the heavy and blast builds are well inside, so it holds while one of the other two does.
- **The smart buyer's 60 seeds** in `qa.py balance` give 0.067 against a floor of 0.06; the same player wins 0.160 over seeds 1–200 and 0.200 over 201–400. The first 60 seeds are unlucky ones, so a small later change to Foundry can trip this check without the League being harder.
- **The Counterweight does little in the Forge Kit's own rack.** It pays once more heavy pins are bought.
- **The kits have no art.** Their cards stay without a picture until W20-15.
- **No person has played it.** The wording, the feel of the Smelter and the pane on a phone are the owner's play test.

## Hand-off
- **Next:** W20-15 (AV-FO2): art pack 2, the kit cards from the brief above (after the Wrecking Ball's art), the ribbons.
- `kits` was not run whole; the pairings this item can change were (see the evidence).
