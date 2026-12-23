# Roguewood endless mode plan

Design by @Kenny Gee · December 18, 2026 · Proposed name **Endless Tour**

**Design only.** This document records the updated plan for E23. The [decisions table](#decisions-for-kenny) distinguishes the brief and Kenny’s decisions from recommendations. Numbers are starting values for playtesting.

Start a separate run from the Clubhouse with any unlocked kit. Tour the open Leagues three matches at a time. Every third match is a Checkpoint with rival rules and no rival. Clear it, choose the next route, then shop for the challenge you just picked. Survive as many legs as you can while the requirement rises with distance and the strength of your build.

## At a glance

```mermaid
flowchart TD
    A["Clubhouse · Choose an unlocked kit"] --> B["Seed the first League and post the first leg"]
    B --> C["Opener"]
    C -->|Clear| D["Pit stop · Set the lineup"]
    D --> E["Feature"]
    E -->|Clear| F["Pit stop · Review the rules"]
    F --> G["Checkpoint · No rival"]
    G -->|Clear| H["Choose the next League and route"]
    H --> I["Shop once · See all three targets"]
    I --> J["Load the next leg"]
    J --> C
    C -->|Miss| K["Run result and records"]
    E -->|Miss| K
    G -->|Miss| K
```

Each cleared match pays out. The first two clears give the player time to rearrange the rack and Charms. Only the Checkpoint unlocks a shop. A miss ends the run when the match runs out of frames.

## Run structure

A leg uses the three-match shape of a Division. Reuse `DivisionRun` for match progression with an explicit Checkpoint finish. Normal matches allow two frames. Short Match is the one-frame exception.

| Unit | What it is | Ends when |
| --- | --- | --- |
| Run | Consecutive legs with no last leg | A match target is missed after the available frames |
| Lap | One leg in each League the player has opened, in a seeded shuffle | Every opened League has had a leg |
| Leg | Opener, Feature and Checkpoint in one League | The Checkpoint is cleared, followed by route choice and one shop |
| Match | A posted target and a frame budget | The target is reached or the budget runs out |

- **League rotation.** Seed the first League. Visit each opened League once per lap, letting route choices determine the order among those still unplayed. Keep the previous League out of the first draw of a new lap to avoid back-to-back visits.
- **Kenny’s decision, December 18.** Only opened Leagues supply legs, lanes, rules, music and items. Foundry joins when live (W20-12) and open to that player.
- **Proposed eligibility snapshot.** Record the eligible content at the start so an unlock in a parallel League attempt applies to the next tour.
- **Lanes and look.** Use the League’s theme, music and Division-style sign. Start on House Oil. Rotate the Feature and Checkpoint through the League’s eligible lanes by leg number, following `ContentSet.assign_lanes`. Respect the Checkpoint rules’ lane restrictions.
- **Shop bias.** Weight specialist offers toward the coming League so the player can prepare for its lanes and Checkpoint.
- **Seed.** Give Leagues, lanes and rules their own random streams. With the same seed, unlocked pool, build and decisions, the same offers and matches must appear after a restart. Validate the saved leg on resume, following `CampaignGenerator.validate_schedule`.
- **Records.** The result reports distance and Tour Points. There is no final opponent, championship or title.

## Checkpoints

Every leg ends with a rival-free third match. The Opener and Feature have no rival rules, so the player has two matches to prepare for the Checkpoint.

**Rule rotation.** Each League has a bag of its rival rules for this run. House has four. Neon, Salvage, Royal and Spectral each have three. Foundry adds four when live. Draw the main rule from the leg’s League without replacement and refill only when empty. A player sees every Neon main rule before any repeats. Extra rules come from a separate draw so they cannot exhaust another League’s bag.

**Difficulty stages.** Count legs from the start of the run. A lap can last a different number of legs for different players.

| Stage | Legs | Checkpoint rules | Example (a Royal leg) |
| --- | --- | --- | --- |
| 1 | 1 to 8 | One rule from the leg’s League | One and Done |
| 2 | 9 to 16 | One League rule at grade 2, where the rule has a strength setting | Mult Cap at 20 instead of 25 |
| 3 | 17 to 24 | The League rule plus one rule from any opened League, a champion-style pair | Court Order + Charm Freeze |
| 4 | 25 on | The pair plus one endless-only rule, with grade increases every 8 legs where available | Court Order + Charm Freeze + Odd Pins Only |

**Legal combinations.** Keep exclusions in `content/endless/endless.json`. Exclude One and Done with Fading, which would halve every pin’s Value, and One and Done with Clean Sweep. Reject duplicate rules and conflicting requirements. For example, Courtesy Pin requires one pin left standing and cannot coexist with a rule requiring a full clear.

Build each rule’s `compatible_lanes` list from the lanes on its authored rival matches. Intersect these lists with the current League’s lanes. Court Order and Charm Freeze can meet on House Oil, which both use today. If the intersection is empty, keep the home rule and try the next eligible secondary rule in seeded order. Validate that every home rule has a legal continuation at each stage before shipping a pool.

Validate every offered combination, including Gauntlet variants, against the starting kits in CI. Test physical feasibility separately from late-game scoring. A starter must have a legal way to satisfy the rule on that lane (§10). Use developed builds to test whether the late-game score targets are fair.

**Numeric limits.** Keep Mult Cap usable as scores reach the millions by scaling the grade’s cap with the square root of floor growth. Calibrate the reference floor in EN-16. Pressure Gauge reads a fraction of the final posted Checkpoint target, as it does with a boss target today.

**Presentation.** Preview the Checkpoint in the shop and on the leg sign. Before the match, show a short, skippable plaque in the League’s style with the target, one badge and one line per rule. Omit portraits, reactions, rival rewards and first-clear events.

## Route choice

After a cleared Checkpoint, show two or three route cards before the shop. Each names a League, all three targets, the Checkpoint rules, the payout and the Tour Point multiplier. A harder route pays more if the player survives.

| Route | Effect on the coming leg | Rewards | Offered from |
| --- | --- | --- | --- |
| Safe Lane | Standard targets | Normal pay and 1 Tour Point per cleared match | Leg 1 |
| High Stakes | Targets follow the player: 60, 80 and 100% of a usual match with this build, at least 10% over Safe Lane; +25% on the first leg. The game never says so (TOUR-SCALE, 2026-12-23) | Double the $3 base pay and earn 3 Tour Points per cleared match | Leg 1 |
| Gauntlet | Add a Checkpoint rule or raise a rule one grade, with standard target scaling | 2 Tour Points per cleared match, a $9 Checkpoint bonus and a guaranteed Rare or better offer in the next shop after clearing it | Leg 9 (stage 2) |

- **The route also picks the League.** Draw cards from unvisited Leagues in the current lap. When only one League is left, every card names it and varies the risk. Previewing a card consumes no rule or League. Only the selected card advances the tour.
- **Commit before shopping.** Lock the route and its posted targets together. Open the shop with the League, all three targets and the Checkpoint plaque visible. Buying, rearranging or reloading cannot change the route.
- **Risk applies to one leg.** The 1.1 × R(n−1) term uses the leg’s base requirement, before the route’s own increase. A single High Stakes choice cannot raise every later target.
- **Tour Points.** Add points on each clear, keeping the points earned in a partially completed leg. Show leg reached first and use Tour Points to break ties. Track legs cleared separately so losing the Opener of leg 9 still shows eight clears. The shared Endless Tour Top 10 ranks the same way (TOP10-TOUR; owner, 2026-12-23: "Primarily by leg, and include tour points as well. Leg ranking tiebreakers settled by points.").
- **Balance check.** As in W20-13, an accurate player should sometimes prefer each riskier route and sometimes turn it down. Compare choices on matched seeds, including the benefit of spending the extra pay at the following shop.

**Proposed first-leg treatment for EN-1.** Offer Safe Lane and High Stakes for the same seeded League after kit selection. Display the rules before commitment. Start the Opener directly, with the first shop earned by clearing the first Checkpoint.

If Wave 20 adopts W20-13, reuse its route rules and buttons. Otherwise build the route choice within Endless. Routes give players a reason to risk a shorter run for more resources and points.

## New rules

Generate variety by grading existing rival rules and combining them with twelve new authored rules. Only tested mechanics and combinations can enter the draw (§15).

### Graded rival rules

Eight of the twenty rules across the six Leagues have a strength setting. Grades 2 and 3 are exclusive to Endless. Advance only to a tested grade. When no higher tested grade exists, keep the current grade as the floor continues to climb.

| Rule | Grade 1 | Grade 2 | Grade 3 |
| --- | --- | --- | --- |
| Oil Slick | Hook ×0.5 | ×0.35 | ×0.25 |
| Narrow Lane | 2 boards in | 3 boards | 4 boards |
| Strobe | Ring bands ×0.5 | ×0.35 | ×0.25 |
| Dull Pins | Pin Value ×0.75 | ×0.6 | ×0.5 |
| Mult Cap | Mult 25 (scaled with the floor) | 20 | 16 |
| Heavy Set | Pin mass ×2.5 | ×3 | ×3.5 |
| Brittle Rack | 10% crack | 20% | 30% |
| Pressure Gauge | Frame under 1/5 of target banks 0 | 1/4 | 1/3 |

Use the grade values as simulation inputs. Measure Oil Slick, Narrow Lane and Heavy Set on the actual lane before release, as W20-3 did for Heavy Set.

### New Endless rules

Ten come from the ideas Kenny liked in `docs/ideas/boss-rules.md`, including the three marked as owner ideas. Reverse Order and Short Match are new here. Batch A uses existing mechanics. Each Batch B rule needs its own new mechanic and a High-effort item.

| Rule | What it does | Origin | Batch |
| --- | --- | --- | --- |
| Odd Pins Only | Only odd-numbered pins add Value | Ideas list | A |
| Courtesy Pin | A frame banks only if exactly one pin stands. A strike banks 0 | Owner’s idea | A |
| Locked Line | Keep the first throw’s aim point for the rest of the match | Ideas list | A |
| Shrinking Ring | The ring’s sweet and perfect bands shrink each frame | Ideas list | A |
| Toll Lane | Each roll costs $1, taken from what you bring to the next shop | Ideas list | A |
| Reverse Order | Charms resolve right to left for the match | New | A |
| Short Match | Play one frame at 60% of the normal target | New | A |
| Called Shot | Before each roll a seeded pin is named. If it stays up, the frame’s Value halves | Ideas list | B (pin marker) |
| Wrong Hand | Every throw must hook against your own hand, or it scores no Value | Owner’s idea | B (hook direction) |
| Blind Rack | Standing pins are hidden after the first roll until the throw | Ideas list | B (rack hiding) |
| Crosswind | A steady sideways drift on the ball, shown by an arrow | Ideas list | B (lane force) |
| Speed Limit | A ball over the limit scores no Value | Owner’s idea | B (speed readout) |

Each rule must work with Assist Controls and Reduced Motion, require no shot clock, fit its lanes and reproduce under the seed. Prepare a Nano prompt for each badge so Kenny can generate the art.

Before adding a rule to the draw, specify how a player sees its condition, when it is checked and how the score review explains the result. For Called Shot, choose a standing pin. For Toll Lane, settle the cost against the next shop balance without blocking a roll at $0. Exclude Wrong Hand where another rule forbids hooking.

## Score requirement

Before the next route is chosen, calculate one base requirement for the coming leg. Show all adjusted targets on the route cards. Confirm them when the shop opens and keep them fixed throughout the leg (§18). For the first leg, use the starting kit and set the previous requirement to zero.

```math
R(n) = \max\big(F(n),\ \beta(n)\cdot P_n,\ 1.1\cdot R(n-1)\big)
```

- **F(n) is the floor.** Use E24a’s eight boss targets, then apply the growth rate for each subsequent leg to the previous floor. Keep this calculation independent of the player’s build and route premiums.
- **Pₙ measures build power.** Dry-run `FrameRules` on a copy of the build immediately before shopping. Knock down all ten racked pins on roll one with the House Ball, no accuracy bonus and Charms in the player’s order. Use neutral conditions. Do not spend cards, grow items, pay money, change live random streams or credit Career progress.
- **β(n) sets the pressure.** Start at zero and climb toward the value of two reference strikes. At leg 25 the proposed coefficient is 1.05. It reaches 1.80 at leg 40. EN-1 should specify whether it stops at 2.00 or keeps increasing.
- **1.1 × R(n−1) preserves progress.** The base requirement rises at least 10% from leg to leg. Use the previous base before any rule discount or route premium. A weak throw or a sale cannot reset it.

| Stage | Legs | Floor growth per leg | Floor at the stage’s end | β |
| --- | --- | --- | --- | --- |
| 1 | 1 to 8 | E24a curve | 18,000 | 0 (legs 1 to 4), 0.5 (5 to 8) |
| 2 | 9 to 16 | ×1.3 | about 147,000 | 0.75 |
| 3 | 17 to 24 | ×1.4 | about 2.2 million | 1.0 |
| 4 | 25 on | ×1.5 | about 55 million at leg 32, 1.4 billion at leg 40 | 1.0 + 0.05 × (leg − 24) |

A player who buys a strong upgrade gets a full leg to use it before the build is measured again. Throwing poorly does nothing to the reference strike. The rising floor catches builds that gain most of their strength from effects the reference strike misses.

### Posting the three targets

Use the following E24a values in the first eight legs. The last column feeds the formula, so the actual Checkpoint can already differ from it.

| Leg | Opener | Feature | Floor |
| --- | ---: | ---: | ---: |
| 1 | 200 | 350 | 600 |
| 2 | 750 | 1,100 | 1,500 |
| 3 | 1,700 | 2,200 | 2,800 |
| 4 | 3,100 | 3,800 | 4,500 |
| 5 | 4,750 | 6,000 | 7,000 |
| 6 | 7,250 | 8,500 | 10,000 |
| 7 | 10,100 | 11,500 | 13,500 |
| 8 | 13,600 | 15,500 | 18,000 |

From leg 9, set the Opener at 60% and the Feature at 80% of R(n). Multiply R(n) by a measured factor for the Checkpoint rules. A heavy pair might warrant 0.70. Short Match’s 60% belongs in the adjustment exactly once. Apply High Stakes to all three targets last.

**Proposed rounding and order for EN-1.** If a rule discount would put the Feature at or above the Checkpoint, bring the Feature down to 80% of the adjusted Checkpoint. Lower the Opener to 60% of that Checkpoint if needed to keep it below the Feature. Round posted targets up to whole points and verify `Opener < Feature < Checkpoint`. The base rises across legs. Individual posted targets can vary with the rules and route.

### Worked example · Leg 9

Suppose leg 8’s base was 18,000 and the pre-shop reference strike is worth 40,000. The floor is 18,000 × 1.3 = 23,400. The build contributes 0.75 × 40,000 = 30,000 and the previous base contributes 19,800. **The build sets R(9) to 30,000.**

| Route with a neutral rule factor | Opener | Feature | Checkpoint |
| --- | ---: | ---: | ---: |
| Safe Lane | 18,000 | 24,000 | 30,000 |
| High Stakes | 22,500 | 30,000 | 37,500 |

On either route, the previous-base term for leg 10 is 33,000. If purchases raise the reference strike to 48,000, the build term becomes 36,000 and beats the new floor of 30,420. The leg 9 shop never changes the three targets already on its sign.

### Large scores

The proposed floor reaches about 949 million at leg 39 and 1.42 billion at leg 40. `CampaignGenerator._valid_targets` caps campaign targets at one billion. `FrameRules.MAX_SAFE_SCORE` already allows 2^53 − 1 (9,007,199,254,740,991), the safe whole-number limit for the game’s JSON number round trips. Frame context checks have separate limits on banks and money.

EN-4 must cover target validation, frame and match arithmetic, records, saves and display together. Keep money limits independent. Show compact figures such as **12.4M** and **1.42B** on the HUD, plaques and review, with the exact value on inspect.

**Open engineering decision.** Even the floor alone exceeds the safe integer range at leg 79. Specify a tested representation for larger totals before shipping, for example versioned decimal strings in saves backed by exact arithmetic. Test the transition with synthetic runs. A numerical limit must never silently flatten the curve, wrap the score or end the tour. The [Balatro example](#sources) illustrates the risk.

## Shop and economy

The only shop visit comes between legs. Players arrive with three matches of earnings and already know which League and Checkpoint they are buying for.

- **Pay.** `RunInventory.settle_match` grants $1 per $5 held, up to $3, before adding $3 match pay plus $1 per unused frame. Pay a further $3 on a cleared Checkpoint, or $9 on Gauntlet. High Stakes doubles only the base pay. Calculate unused frames from the actual match budget so Short Match cannot grant a bonus for a nonexistent second frame.
- **Offers.** Replace three visits per Division with one larger visit per leg. Add a second Equipment slot and a second Workshop slot. The first reroll costs $1 instead of $2 unless an upgrade makes it free.
- **Rarity.** Use `min(upcoming_leg, 8)` for `earliest_division`. After leg 8 all Division gates are satisfied. Keep the real leg or visit ID for the License slot so the offer stays fixed on rerolls and can refresh on each later visit.
- **Opened Leagues only.** Apply both the Career unlock check and `home_league` to shop items, rewards and Risen offers. A player with House, Neon and Salvage open cannot receive a Royal, Spectral or Foundry item. Keep this filter on rerolls, replacements and guaranteed Rare offers.
- **Specialist weights.** Use the selected League before drawing any offers, including rerolls.
- **Pit stops.** After the Opener and Feature show the payout tally. Let the player rearrange the rack, swap reserves, reorder Charms and set up the deck. Disable buying and selling. Keep the lineup locked during each match.
- **Consumables** keep working between matches. A Tactical that says “in the shop” waits for the next shop.

**First shop example.** Start Safe Lane with $6 and assume no item effects. The player reaches the first route choice with $25 and spends it only after choosing the next route.

| Match | Frames used | Interest | Match pay | Bonus | Balance |
| --- | ---: | ---: | ---: | ---: | ---: |
| Opener | 2 | $1 | $3 | $0 | $10 |
| Feature | 1 | $2 | $4 | $0 | $16 |
| Checkpoint | 2 | $3 | $3 | $3 | $25 |

Measure cash on arrival and departure, useful offers per leg, reroll cost and the share of earnings from interest. Tune until good buyers can afford upgrades without letting interest dominate (§15).

## Entry and kits

Endless gets its own entry on the Clubhouse board beside the Leagues and Puzzle Challenge, with its own colour and action button (as Puzzle Challenge got in W19-13h).

- **Entry gate (D2).** Endless opens upon reaching Division 8 in any League or winning a League title. Until then the locked tile shows the condition.
- **Kit picker.** Group every unlocked kit by home League. List its starter once the League is open and each title kit once its gate is held. These include Tournament, Afterglow, Scrapyard, Court, Séance and eventually Forge. Use `UnlockGraph.league_open` with `KitCarry.open_at_home`. KIT-1’s ten-deep-runs or title requirement applies only to carrying a kit between ordinary Leagues. Show eligible Leagues’ locked kits in grey with the unlock conditions.
- **Separate resume slots.** Save one Endless run alongside the existing League attempt. Starting, resuming, losing or abandoning either leaves the other intact.
- **Kit records.** The picker shows each kit’s best endless leg, so trying every kit is a goal in itself.

## Career

Keep separate records and cosmetic medals. Count play toward mastery tallies and discoveries without granting gameplay unlocks through Endless (§16).

| Career piece | In endless | Why |
| --- | --- | --- |
| Mastery tallies (spares, curves, materials) | Count | It is real play, and losing players still make progress |
| Rival first clears | None | There are no rivals |
| League titles, title kits, League access | None | Those belong to the Leagues |
| KIT-1 deep runs, League records | Not counted | They measure League play |
| Item discoveries | Count | Buying an item is discovering it, as now |
| Endless records | New | Best leg and most Tour Points, overall and per kit, best frame, highest requirement beaten, Leagues toured |
| Endless medals | New, cosmetic | Bronze at leg 8, Silver at 16, Gold at 24, Platinum at 32, shown on the trophy shelf |

Add an optional `endless` key within Career schema 2, as with puzzle medals. Have `fresh()` supply defaults and `validate()` accept older profiles without the key. Include records in Export Player Data. Add each new rule to the Glossary when first encountered.

**Mastery boundary for EN-1.** The current Career path can award gates when a tally crosses a threshold. If D9 counts tallies, separate recording stats from awarding gates. Specify when League play next evaluates mastery and test crossing a threshold during a tour. No mid-tour unlock may change the eligible pool.

## Screens

Use the plaques, pills, brass plates and tiles specified by `AGENTS.md`. Render numbers as styled elements. Inspect captures at phone portrait and landscape sizes.

| Screen | What it shows | Built from |
| --- | --- | --- |
| Clubhouse entry | Endless tile with best leg and medal, plus a locked state with its condition | The League carousel and Puzzle Challenge tile |
| Kit picker | Unlocked kits by home League, each with its best leg | KIT-1’s picker |
| Leg sign | “Leg 7 · Neon League” and the stage, in the League’s sign style | UI-54’s Division signs |
| HUD | Leg, match, target with compact numbers, rule badges at the Checkpoint | `division_hud.gd` |
| Pit stop | Payout tally, rack and Charm editing, next match’s target and lane | Score panel tally, Pins view |
| Shop | Coming League, three targets, Checkpoint plaque and a chip naming the deciding term (Floor, Build or Previous Leg) | `shop_panel.gd` |
| Checkpoint card | Rule plaque and target, skippable, shorter once seen | The rival intro, without a portrait |
| League change | The coming League’s loading screen and music (fetched on the Web) | `league_loading.gd`, `music_fetch.gd` |
| Run result | Legs cleared, Tour Points, routes taken, Checkpoints passed, best frame, final requirement, Leagues toured, new records and medal | The score review and run awards |
| Route board | Two or three route cards with League, targets, Checkpoint rules, reward and Tour Point multiplier | W20-13’s shop buttons, the shop’s tiles |

Start every label with a capital, including each part after “ · ”. Run the native journey with `--text-case-guard`.

## Proposed code changes

Reuse the throw simulation, frame calculation, shop and match controller. Generate only the next leg. Keep the current League rules and championship path isolated from the Endless changes.

| Path | Change | New or changed |
| --- | --- | --- |
| `content/endless/endless.json` | Floor curve, growth, β table, stage rules, grades, rule factors, compatibility table, shop tweaks, medal legs | New |
| `src/procedural/endless_generator.gd` | Generate seeded candidates with League, lanes, rules and targets. Recompute the current leg from saved inputs for validation. | New |
| `src/rules/endless_run.gd` | Chain legs, keep a bounded summary, track route and points, finish on a loss. Follow the interface of `league_run.gd`. | New |
| `src/rules/division_run.gd` | Admit an explicit `checkpoint` in the third slot of an Endless leg. Read its own `rules`, support a match frame budget and complete the leg without `is_boss()` or a rival. | Changed |
| `src/rules/rival_rules.gd` | Resolve grades and add the 12 new rules to `KINDS` and `KNOWN` | Changed |
| `src/rules/frame_rules.gd`, `roll_preview.gd` | Reference strike, Odd Pins Only, Courtesy Pin, Reverse Order and consistent previews | Changed |
| `src/rules/run_inventory.gd`, `shop.gd`, `economy.gd` | Separate settlement from shop entry, add slots, reroll pricing, bonuses and Toll Lane charges | Changed |
| `src/rules/content_set.gd` | Build an Endless set from the production catalogue and opened Leagues’ lanes, kits and specialists | Changed |
| `src/persistence/save_store.gd`, `career_profile.gd` | Add an `endless` save kind beside `attempt` and optional Career records | Changed |
| `src/presentation/throw_lab.gd`, `division_hud.gd`, `shop_panel.gd` | Pit stop between matches, shop once per leg, theme change between legs, compact numbers | Changed |
| `src/clubhouse/clubhouse.gd`, `src/bootstrap/bootstrap.gd` | Board entry, kit picker, start and resume | Changed |
| `content/catalogue.json`, `tools/qa.py content` | Give every item a `home_league`, treating pre-League items as House. Validate coverage and filter the Endless pool. | Changed |

### Save, resume and recovery

Use a separate versioned save with the existing atomic write and backup behavior. Keep enough state to validate the current leg without regenerating an unbounded campaign.

- Store the seed, generator and tuning versions, kit, eligible pool, leg and lap numbers, remaining Leagues, rule bags and random stream positions.
- Store the committed route or pending choice, previous base, reference power, current base, three targets, lane IDs, rules and grades. Preserve the pre-shop inputs so resuming with a better rack cannot reprice the leg.
- Save the active match, inventory, pending payouts, shop offers, purchases, Tour Points and a compact summary of earlier legs. Track route counts and bests instead of appending every completed Division or every transaction forever.
- Persist the current step of the loop. Reopening a pit stop, route board or shop must restore the exact state without granting another payout, free reroll, bag draw or medal. If validation fails, try the known-good backup and leave the League slot alone.

### Integration risks

1. **Settlement.** Today `throw_lab._open_shop` calls `settle_match`. Move settlement to the match-clear transition so a pit stop still credits pay, growth and interest exactly once. Route to either the pit stop or the route board after settlement.
2. **Changing League.** The current theme, music and lane art are selected on load. Change them together between legs while preserving the inventory, next target and input settings. Give this its own item and native and Web coverage.
3. **Legacy campaign.** The provisional campaign’s “Continue Endless” button and `campaign_generator.extend_endless` follow a campaign win and never appear in the live Leagues. Retire both in the same item, update J09 and define recovery for older campaign saves. Keep the campaign’s 256-Division recovery bound separate from the tour.

## Testing and balance

Use simulation to tune the curve and Kenny’s play to judge it, following E24a. The figures below are proposed budgets.

### Balance budgets

Extend `python3 tools/qa.py balance` with Endless runs for every kit using the novice, average and accurate profiles in `tools/slice_strategies.gd`. Pair smart and random buyers on the same seeds. Test fresh, partially unlocked and full collections.

| Player profile | Median ending leg with smart buying | Also checked |
| --- | --- | --- |
| Novice | Leg 2 to 4 | Clears leg 1 in most runs |
| Average | Leg 6 to 10 | Rarely passes leg 16 |
| Accurate | Leg 12 to 20 | No sampled run passes leg 45 |
| Random buyer | Below the smart buyer for each skill profile | Good purchases improve survival |

Leg 45 is a simulation check. Play continues for as long as the player clears targets. Report survival by kit, route and stage, route choice rates, cash flow and clear rates by rule combination. Use the latter to tune the Checkpoint factors. Investigate extremes per kit and pool before relying on overall medians.

Use test fixtures to start at each stage boundary and at very large scores. Natural runs alone may never exercise late grades, a full Gauntlet or overflow handling.

### Acceptance tests

- **Generation.** Replay identical seeds, choices and builds. Exercise the last League of a lap and the first of the next, unopened content, the first Foundry-eligible tour and rule bag refills. Reject illegal pairs and ensure browsing unchosen routes never changes a later draw.
- **Targets.** Check all E24a triples, transitions at legs 5, 9, 17 and 25, the worked example, Short Match, heavy-pair discounts and switching from High Stakes to Safe Lane. Reorder Charms after posting. Verify a fixed leg, rising bases and no live side effects from the reference strike.
- **Extreme scores (J13).** Bank, compare, save, reload, inspect and export values around one billion and the safe integer boundary. Exercise the chosen larger-number representation beyond that boundary.
- **Content.** Validate every referenced rule and grade against `RivalRules`. Test feasibility of full combinations on permitted lanes, including Assist Controls, incompatible triples, exhausted draws and Gauntlet upgrades. Verify all item origins.
- **Persistence and economy.** Restart at both pit stops, before and after route confirmation and after a purchase. Assert exactly one settlement per clear, correct rewards and no duplicate purchases or points. Reject inconsistent saves, recover a backup, export and import Career data and confirm a concurrent League save is untouched.
- **Native journey (JENDLESS).** Choose an unlocked starter that does not yet carry. Play a full leg with two pit stops and no early shop. Clear the rival-free Checkpoint, choose a route, buy in the only shop, watch the League change, restart, resume and lose. Inspect the result, records and absence of League rewards. Repeat with a title kit.
- **Web (JW01).** Verify the next League’s theme, lane and track at the transition and resume in the browser. Repeated changes must not retain every past League scene in memory.
- **Visual review.** Share rendered captures of every new screen in portrait and landscape with Kenny at the end of each item.

## Build plan

Propose a dedicated wave after Wave 20 (Foundry) for the Endless part of E23. One item per PR, with Kenny merging each before the next. EN-8 delivers a playable loop with the twenty rival rules and their grades. EN-10 introduces the first Endless-only rules. **EN-18 lands before EN-16** so the balance pass includes route decisions. The identifiers below retain the numbering of the updated plan.

| Item | Scope | Effort | Needs |
| --- | --- | --- | --- |
| EN-1 | Record decisions, draft `endless.json`, define eligibility, rounding, fallback and reward rules, and record wave claims in AI-HANDOFF | Medium | Kenny’s decisions below |
| EN-2 | Support rival-free Checkpoints, graded rules and per-match frame counts | High | EN-1 |
| EN-3 | Add generator, run controller, save kind and unit tests. Retire the campaign continuation with J09 coverage. | High | EN-2 |
| EN-4 | Handle scores through 2^53 − 1 and beyond, add compact display and test extreme scores | Medium | EN-3 |
| EN-5 | Add pit stops, one shop per leg, extra offers, cheaper first reroll and Checkpoint bonus | High | EN-3 |
| EN-6 | Change League theme, lane art, music and loading screen between legs | High | EN-3 |
| EN-7 | Clubhouse entry, kit picker, leg sign, HUD, Checkpoint card, run result | High | EN-5, EN-6 |
| EN-8 | Add Career records and medals, native JENDLESS and Web coverage | Medium | EN-4, EN-7 |
| EN-9 | Prepare Nano prompts for twelve rule badges, the Endless tile and four medals for Kenny to generate | Medium | EN-1, can run alongside the rest |
| EN-10 | Add seven Batch A rules using existing mechanics | High | EN-8 |
| EN-18 | Add the route board, High Stakes and Gauntlet rewards, Tour Points and simulator choices. Extend JENDLESS for routes. Reuse W20-13 if adopted. | High | EN-8, before EN-16 |
| EN-16 | Tune budgets, floor, β, grades and rule factors in `qa.py balance` | High | EN-10, EN-18 |
| EN-11 | Called Shot and a pin marker | High | EN-10 |
| EN-12 | Wrong Hand and hook-direction checks | High | EN-10 |
| EN-13 | Blind Rack and rack visibility | High | EN-10 |
| EN-14 | Crosswind and lane force | High | EN-10 |
| EN-15 | Speed Limit and speed readout | High | EN-10 |
| EN-17 | Integrate delivered art, repeat balance with Batch B, run Kenny’s phone check and close the wave | Medium | All preceding items |

**Staging.** Until EN-18, use the seeded League order and Safe Lane rewards. Until EN-10, exercise late legs with the strongest available legal rival pair. Keep the full stage and route tests for the completed build. A shorter first wave could stop at EN-8 and leave the same remaining items for a second wave.

## Decisions for Kenny

D3 follows the request for any unlocked kit. D4 records Kenny’s December 18 decision. The remaining answers are recommendations for EN-1.

| ID | Decision | Options | Recommendation or direction |
| --- | --- | --- | --- |
| D1 | Name | Endless, Endless Tour, The Circuit | Endless Tour |
| D2 | When it opens | Career progress in any League | Reach Division 8 or win a League title |
| D3 | Which kits | All unlocked kits or only KIT-1 carry kits | **Brief** · Every unlocked kit |
| D4 | Which Leagues rotate | Applies to destinations, lanes, rules, music and items | **Decided December 18** · Only opened Leagues and their items |
| D5 | Leg length | 3, 4 or 5 matches | 3, the shape of a Division |
| D6 | What the requirement adapts to | Build power, actual scores or both | Build power, so deliberately poor throws cannot lower it |
| D7 | What gets generated | Combinations only, or new authored rules plus grades and combinations | Both new rules and generated variations |
| D8 | Which new rules | All 12 immediately or Batch A first | Batch A first, Batch B after the initial balance pass |
| D9 | Mastery progress | Count or exclude | Count tallies without awarding gameplay unlocks |
| D10 | Medal legs | Pick milestones now or after simulation | Start with 8, 16, 24 and 32 |
| D11 | When to build | One wave after Wave 20 or two shorter waves | One wave after Wave 20 |
| D12 | Routes on offer | Safe Lane and High Stakes, with or without Gauntlet | Add Gauntlet from leg 9 |
| D13 | Does the route pick the next League? | Name the League on each card or keep the order fixed | Name the League on each card |
| D14 | Separate Endless Top 10 by Tour Points | Include now or defer | Defer until after W20-17 ships |

**Details to resolve in EN-1.** Confirm the first-leg offer, Mult Cap’s reference floor, β beyond leg 44, target rounding, medal timing on reaching or clearing a leg, and when mastery tallies trigger evaluation. Specify what Gauntlet does when no stronger legal combination exists. A deterministic fallback should always leave a playable Safe Lane.

## Sources

- Kenny Gee’s *Roguewood endless mode plan*, December 18, 2026, is the design source. The worked examples and integration notes here explain how to apply it.
- [Roguewood at `788bf21`](https://github.com/khoix/Roguewood/tree/788bf21a17fcfc043a17a43ada25564066d23997), the design baseline. See `Roguewood-Game-Plan.md` §§4, 6, 10, 15, 16 and 18, `docs/ideas/boss-rules.md`, E23 in `docs/EXECUTION-PLAN.md`, `docs/ROADMAP.md`, `content/leagues/*.json` and `content/balance/E24a.json`.
- [Integration reference at `19ef599`](https://github.com/khoix/Roguewood/tree/19ef599b8f8e2ae63804eabad497a9a8f46f1da1). See `docs/AI-HANDOFF.md` for Wave 20 and the files in [Proposed code changes](#proposed-code-changes), plus `src/rules/league_run.gd`, `src/procedural/campaign_generator.gd`, `src/career/kit_carry.gd` and `src/career/unlock_graph.gd`.
- PC Gamer, December 26, 2024 · [Turns out that Balatro, like Tetris before it, can only be ‘finished’ by scoring so high it crashes the game](https://www.pcgamer.com/games/roguelike/turns-out-that-balatro-like-tetris-before-it-can-only-be-finished-by-scoring-so-high-it-crashes-the-game)
