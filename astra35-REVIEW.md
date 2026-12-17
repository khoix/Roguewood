# Roguewood review for future evaluation

Reviewed [main at 01ad3e4](https://github.com/khoix/Roguewood/tree/01ad3e45c19aa4eeaab785d9b13bc2f62b56d3b7) using Godot 4.5.2 and the matching GitHub Pages beta.

**Implementation update.** [Last Light and aiming](docs/handoffs/ASTRA-P0.md) are implemented on `astra53/roguewood`. See [P1 implementation and experiments](docs/handoffs/ASTRA-P1.md) for items 4–6. See [the P2 implementation and measurements](docs/handoffs/ASTRA-P2.md) for items 7–9, including the server-backed Top 10 requested in place of the practice rematch. The music proposal was excluded. The observations below describe the reviewed build.

**The design opportunity is to make the player reconsider which pins to knock down.** Give that decision a visible payoff on the second roll, then let players explore it in short challenges and longer League runs.

These are proposals for consideration. Priorities and numerical changes are provisional. Check the current code and roadmap before adopting them. The review used a headless Chromium playthrough of the opening frame, targeted native physics and scoring tests, and selected seeded simulations. The full balance matrix and physical phone tests remain outstanding. The experiments below used temporary scripts outside the game repository.

## Suggested order

| Priority | Proposal | Effort | First decision |
| --- | --- | --- | --- |
| P0 | 1. Last Light | Low | Make the objective achievable |
| P0 | 2. Aiming | Low–medium | Remove repeated layout work |
| P0 | 3. Music | Low | Let the player start when the lane is ready |
| P1 | 4. Balance simulation | Medium | Model how each kit is played |
| P1 | 5. Charms and card removal | Medium | Restore meaningful trade-offs |
| P1 | 6. Second-roll feedback | Medium | Show the remaining rack and scoring stakes |
| P2 | 7. One-frame challenges | Medium | Playtest the verified Anchor puzzle |
| P2 | 8. League downloads | High | Measure a small pack on real phones |
| P2 | 9. Routes and shared scores | Medium–high | Test one route choice and a seeded Top 10 |

## 1. Make Last Light achievable

[Last Light](content/career/unlocks.json#L487-L498) requires five Fading spares in one attempt. Across the five live Leagues, only Wisp in Spectral [Division 3](content/leagues/spectral.json#L200-L238) and [Division 6](content/leagues/spectral.json#L368-L406) applies Fading. Each match allows two frames and can end early. The maximum is four spares. Ghost Ball, Ember and Wick depend on that gate.

**Recommendation.** Count five Fading spares across a Career. The existing Career total can preserve earlier progress. If a single-run challenge is important, require one spare in each Wisp match and track the two encounters separately.

**Check.** The [current test](tests/mechanics_c39_test.gd#L148-L157) supplies five synthetic frames. Add a schedule-based test that computes the upper bound for each rule-specific objective. Verify a legal unlock, save and resume, exclusion of Practice, and reward availability on the next attempt. Check Royal's One Shot too. Five strikes across three One and Done matches can reward deliberately avoiding early wins.

## 2. Keep reticle movement inexpensive

The [target handler](src/presentation/throw_lab.gd#L2523-L2534) calls the [full status refresh](src/presentation/throw_lab.gd#L2723-L2738). The [HUD layout](src/presentation/division_hud.gd#L470-L510) removes and reattaches five controls and fits the bar twice. In a native headless House test at 540 × 1168, 60 calls moving the reticle caused 300 control reattachments, measured with tree-entered signals.

Update the ring, magnifier, assist slider and affected text directly. Refresh the hand when its contents change and rearrange the HUD when its layout changes. Preserve the 120 Hz physics settings and gesture timing.

**Check.** Repeat the sweep and expect zero reattachments while the layout stays fixed. Measure the 95th percentile of drag-to-paint and release-to-first-motion time on phones. Test rotation, assist mode, handedness and the transition to the compact roll view. The node count establishes redundant work. Device frame-time savings still need measurement.

## 3. Let players bowl while music loads

The [loading screen](src/bootstrap/bootstrap.gd#L1178-L1246) normally waits for music. Play Now becomes available after a failure or five seconds of game time once the stage is ready. In one constrained Chromium session the House track failed and Play Now recovered the session. This observation gives no estimate of failure frequency on phones.

Offer Play Now immediately when the lane is ready. Automatically continue on mute or zero music volume. Reuse the existing late fade-in. The House track is 3.12 MB and the queued Championship and Awards tracks add 5.09 MB. Fetch the latter during idle time or closer to the finale, with an option to cache tracks for offline use.

**Check.** Extend [JW01](tests/web/web_journey.mjs) to cover slow, missing, cached and muted audio. Measure time to the first accepted throw and confirm that late music neither restarts play nor overlaps another track.

## 4. Test the strategies the kits encourage

The [smart buyer](tools/slice_strategies.gd#L499-L566) values a strike and an eight-plus-one open frame using Hammer. It throws Hammer or House without spin. It overlooks spare payouts and the Neon Kit's two [Prism Pins](content/catalogue.json#L5766-L5794), which score 25 Value each on a curved knockdown and zero on a straight one.

### Neon opener experiment

A temporary copy of the [strategy simulator](tools/slice_strategies.gd) stopped after the first match, before purchases. Each policy used the Neon Kit, novice profile, 200-point target and seeds 1–500. The curved House policy copied the House-only policy and enabled spin at 0.6. Pinfall was synthetic and scoring used the game resolver.

| Policy | Cleared opener | Rate |
| --- | ---: | ---: |
| Straight House Ball | 385 / 500 | 77.0% |
| Existing smart buyer | 385 / 500 | 77.0% |
| Curved House Ball | 471 / 500 | 94.2% |
| Existing Neon curve strategy | 470 / 500 | 94.0% |

A second comparison passed zero spin to the pinfall model for both House policies while retaining the actual spin in scoring. Curved scoring alone cleared 467 of 500 openers against 385 straight. This isolates a scoring incentive. It does not establish how often beginners can execute a curve.

**Recommendation.** Highlight Prism Pins when spin qualifies. Before lowering targets, add policies that pursue spares, deliberate leaves, curves, retriggers and specific knockdown orders. Evaluate cards in hand, boss rules and realistic Career unlocks. For Spectral, test an intentional head-pin-last strategy and protect key Charms from the leftmost freeze. Compare with the [earlier Spectral study](docs/handoffs/E22-L05.md#L56-L68).

**Check.** Compare policies on matched seeds and report survival conditional on reaching each boss. In separate 60-seed House samples, the smart buyer lost to the Division 2 Custodian in 18 of 36 novice encounters and 18 of 55 average encounters. Test spare preparation and the visibility of Clean Sweep before changing the 1,500 target. Recheck [existing budgets](content/balance/E24a.json) and compare results with human playtests.

## 5. Give specialists and shop services distinct value

### Pin Counter and Spare Change

With the House Ball, ten Wood pins, Clean accuracy, no boss rule and only the named Charm, the [frame resolver](src/rules/frame_rules.gd#L251-L304) produced these scores.

| Outcome | Pin Counter, $5 | Spare Change, $5 |
| --- | ---: | ---: |
| Strike | 2,100 | 600 |
| Spare, nine then one | 1,560 | 1,040 |
| Open, nine then zero | 1,000 | 100 |

The generalist wins even on a spare and clears the Custodian's target in one frame. Try capping [Pin Counter](content/catalogue.json#L1320-L1340) at +5 Mult and increasing [Spare Change](content/catalogue.json#L644-L674) to +10. At Clean accuracy that would move the spare scores to 910 and 1,560 respectively. Test each change separately and together. Compare choices when both are offered, novice survival, boss clears and winning build diversity.

### Remove a Card and Inventory sales

I tested both paths with the [House Kit](content/leagues/house.json#L31-L39). Selling the two Echo Balls earns $6. Paying to remove them costs $6. Both leave the same four cards, so every remaining card appears in the opening hand. The $12 difference makes paid removal a trap.

Replace paid removal with a once-per-Division exchange. Try $3 to surrender a card and choose one of two same-rarity alternatives without receiving sale proceeds. Keep ordinary sales available. Compare how often players sell down to four cards, use exchanges or accumulate excessive cash. Test interactions with sale-triggered effects and the Risen shelf.

See [removal](src/rules/shop.gd#L340-L349), [sales](src/rules/run_inventory.gd#L492-L512) and [draw rules](src/rules/card_deck.gd#L74-L90).

## 6. Make the second roll a visible decision

In the 390 × 844 browser test, nine pins fell. The [score slip](src/presentation/match_panels.gd#L270-L282) still read “No frame yet.” Opening Pins confirmed that the 7-pin remained.

During the second roll, use the slip for a miniature rack and a line such as “9 down · 7-pin standing.” Highlight active standing-pin effects. When the result is predictable, compare the provisional Value and Mult for leaving the rack versus converting the spare. Label estimates clearly and account for Clean Sweep, which banks zero for an open frame.

**Check.** Ask first-time players to identify the remaining pin and explain which outcome pays more without opening another panel. Keep the magnifier and previous-frame breakdown accessible.

## 7. Pilot a daily one-frame puzzle

**Leave One Standing** gives the player one frame to score 1,000 with the House Ball, nine Wood pins, an Anchor at position 10 and Lone Survivor. Use House Oil with no other effects.

| Outcome | Score |
| --- | ---: |
| Clean spare | 260 |
| Clean strike | 600 |
| Perfect strike | 900 |
| Clean open frame with only the Anchor upright | 1,200 |

**Verified solution.** Using the [Jolt fixture harness](tests/physics_test.gd) with the catalogue's Anchor mass, set normalized start X to −0.60 and then +0.11. Both throws use zero angle, zero spin, 0.7 power and the default target and ring. Roll one felled pins 2–8. Roll two took 1 and 9. The best grade was Clean. The resolver awarded 100 Value × (1 + 3) × 3 = 1,200. I repeated this pair in isolation.

First playtest the puzzle with instant retries and an optional hint after a failed strike. If players understand the reversal, rotate a small set of verified puzzles locally, record personal bests and award cosmetic medals. Keep the solution in tests so physics changes cannot silently break a puzzle.

## 8. Reduce the cold web download

Measured on the matching GitHub Pages beta using Chromium resource timing. Sizes are decimal MB and exclude other requests, including music.

| Resource | Decoded | Gzip transfer |
| --- | ---: | ---: |
| index.pck | 43.49 | 40.98 |
| index.wasm | 38.05 | 9.44 |
| Total | 81.54 | 50.42 |

1. Bake small previews for the [League carousel](src/bootstrap/bootstrap.gd#L1411-L1446) during export to avoid loading and shrinking every full-size trophy and room on first use.
2. Continue [PACK-B](docs/ideas/PACK-1.md) with one League. The beta pack contains about 5.91 MB of non-House rival art and 2.29 MB of non-House rooms. These are gross pack bytes before compression and preview overhead. Keep shared items in the base. Cache optional packs by version and verify offline Continue after updates.
3. Benchmark a size-optimized Godot template retaining Jolt and the required 3D features. Compare startup, physics repeatability and maintenance cost before adopting it.

**Check.** Track actual bytes transferred through the first playable throw alongside the existing [pack-size warning](tools/qa.py#L611-L640). Treat under 40 MB as a stretch goal. The identified art alone cannot close that gap. Compare cold, cached and offline launches on iOS Safari and Android Chrome.

## 9. Give returning players choices and a way to learn from losses

The five live Leagues share a 24-match target curve. The [lane assignment](src/rules/content_set.gd#L122-L132) is predictable by Division. Preserve the boss schedule for mastery planning. Pilot one choice before shopping for the Division 3 feature, then consider Divisions 5 and 7.

| Route | Constraint | Candidate reward |
| --- | --- | --- |
| Safe lane | Standard target | Normal payout |
| High stakes | Target raised by 25% | Double match payout |
| Trick shot | Special lane condition | Choose a rare Charm |
| Workshop | Restricted equipment | Free modification for the rest of the run |

Offer two compatible routes at a time. Save the choice and reward before play. Compare pick rates, survival in the following Division and whether bonus income makes one route dominant.

**Revised scope.** Add a shared **Top 10** backed by a persistent score file on the game server. Let players post their result, copy the run code for any entry or try the seed directly. Include the game version, League, kit and unlock context. Each try begins at the start of the League and leaves Career and any existing save untouched. Show the biggest scoring contributions in the run summary and explain order-dependent Charm combinations.

## How to evaluate the next iteration

Start with the unreachable goal and the two input delays. Then test the second-roll display alongside the Anchor puzzle. Measure whether players can explain a deliberate leave and try it in a later League run. Compare immediate retries after losses, first-Division completion, winning build diversity and time to first throw. Record sample sizes and separate simulator results from human sessions. Keep changes that improve repeat play without making the same purchase or route optimal every time.
