# E02 rules and data contracts

Version 1 is a deliberately small executable contract, not the complete item catalogue. `content/catalogue.json` is the production registry; since E13 it holds batch **E13-S01** (25 definitions, catalogue v2; see the E13 section and ADR 008), with artwork and effects/audio still false. `content/fixtures` is test data, excluded from catalogue counts. The full 270-definition target and six Leagues are unchanged. E17 authors production definitions; E18 extends the closed effect vocabulary with tested mechanics.

## Identity and content

Stable IDs use `category.snake_case`, lowercase ASCII, such as `pin.wood`. They are permanent identities, never display names or array indices. Do not reuse retired IDs. Changing data shape or semantics requires a schema version change and a migration at the persistence boundary (E10); unknown versions fail now.

The JSON schemas in `content/schemas` are the machine-readable contracts. `src/contracts/contracts.gd` executes their closed subset: type, properties, required, additionalProperties=false, items/count bounds, string length/pattern, enum, and finite numeric bounds. This is not a general JSON Schema implementation; adding a keyword requires validator/tests in the same change. Catalogue semantic checks additionally reject duplicate IDs, invalid category prefixes, invalid incompatibility references, malformed effect/owner combinations, resale above purchase, and false completeness claims. Legendary pool weights are zero for the reward-only initial policy. Prices and weights are unbalanced fixtures, not final economy tuning.

Every item declares category, rarity, weight, unlock condition, Division, prices, effects, limits/charges/exhaustion, downside, tags, incompatibilities and asset references. `charges=0` means no charge limit. Availability is independent of rarity. Unlock prerequisites reference future boss/championship/mastery gate IDs; E15 owns the gate registry, reachability/cycle checks and eligibility evaluation. They are not yet treated as catalogue item references.

Completeness separately tracks authored, mechanics, automated validation, artwork, effects/audio, unlock assigned, and integrated. The fixture leaves all false. No assets are claimed complete; asset existence/quality auditing remains E19/E27. Empty production data passes shape validation without implying content completeness.

## Input and simulation boundary

`launch` records contain version, unique caller-assigned launch ID, ball ID, roll index, normalized start/target x (-1 left, +1 right), a unit direction vector with positive forward component, power in [0,1], signed spin in [-1,1], and frozen ring radius normalized to lane half-width. These are logical lane coordinates, independent of pixels or engine meters. E04 maps to physical units; E05 decides gesture thresholds and clockwise sign mapping. Ring center forward plane is configured by the lane. Zero power is representable but the input layer must decide whether the gesture commits or cancels.

`roll_result` records identify the exact originating launch/ball/roll and list unique newly fallen rack positions 1–10 plus accuracy. Positions retain their original rack identity after motion. `validate_result_for_launch` rejects mismatches. The frame resolver additionally rejects pins credited in two rolls. Simulation owns causal attribution and accuracy measurement; the contracts do not infer either from a visual effect. Results cross the boundary as copied JSON-compatible data, never live scene nodes.

## E04 simulation records

E04 maps logical launches to physical units (see [ADR 002](decisions/002-throw-lab-physics.md)). The simulated `start_x` range is ±0.795; anything wider would put the ball over the gutter, so the lane rejects it rather than clamping. Only `ball.house` is simulated; any other ball is rejected explicitly, never ignored. `power` maps linearly to 4.5–9.0 m/s. `spin` (E05, [ADR 003](decisions/003-spin-curve-input.md)) is positive when clockwise as the bowler sees it, and hooks the ball right (+x). It is side rotation about the travel axis at up to 15 rad/s, acting through the lane oil pattern. A shot is curved when |spin| ≥ 0.25 (`LaneSpec.is_curved`); rules must use that function, never a visual judgement. `target_x` is where the player put the ring, and `ring_radius` is the ring's size frozen at release. Accuracy measures where the ball center crosses the ring plane and grades it with those frozen values (perfect ≤ 0.08, sweet ≤ 0.16, otherwise clean when inside). Gestures and the accessible controls build launches through the same `LaunchMapper` path.

`knockdown_log` (schema `knockdown_log.schema.json`, version 1) is the simulation's causal record for one roll, crossing the boundary as JSON data:

- `knockdowns`: credited pins in fall order, each with `sequence` 1..n, physics `tick`, `cause` (`ball` depth 1, `pin` with `source_position` and depth = source + 1, or `environment` depth 0), and `reason` (`tilt`, `off_deck`, `lean`).
- `standing`: survivors. Credited and standing pins partition the racked pins.
- `gutter` plus `voided_positions`: a ball that left the lane before touching any pin credits nothing; the pins it disturbed are respotted and listed as voided. Since ASTRA-GUTTER a ball has left the lane once the whole ball is past the edge (`KnockdownTracker._past_line`: centre beyond `gutter_edge + ball_radius`, `LaneWorld.ball_radius()`, the ball's collision radius; a split half is the same size); on Narrow Lane, once its centre passes the ruled edge. Bumper Guard rebounds at the edge itself, before the line.
- `target_crossed`/`target_offset` (normalized, relative to lane center), `settle` (`settled` or `timeout`), and the roll's `ticks`.

Semantic validation rejects double credit, gaps or reordering in the sequence, cause/source/depth mismatches, unknown source pins, credit on a gutter ball, voids without a gutter, and an offset on an uncrossed target. `Contracts.validate_log_for_result` requires the log to credit exactly the result's `fallen_positions` for the same launch, ball and roll. Future mechanics (Echo, Spark, Ghost, Crown, Gold) should read attribution and order from this log, not from visuals.

Rack state (`rack_after`) is simulation-internal version 1: `{schema_version, standing: [{position, x, f}]}` in lane meters, where survivors are re-spotted upright. It is not yet a validated persistence schema. E10 freezes it with a migration, and persisting it with full-precision JSON reproduces roll two exactly.

Enum checks compare numbers by value, so an engine-built record holding int `1` matches a schema's JSON-decoded `1.0`. Booleans never match numbers.

## Resolution boundary

`FrameRules.resolve(frame)` accepts `schema_version`, ten `pins`, one strike roll or two completed non-strike `rolls`, and zero to five ordered `charms`. Each pin has position, item_id, effects and optional retriggers; each roll has roll_index, ball_id, fallen_positions, accuracy and effects; each Charm has item_id and effects. `validate` is executable frame-shape validation. Only completed frames resolve. Callers must validate and hydrate item effects from the registry; UI cannot inject arbitrary effects.

Each effect has op, amount, trigger and scope. Supported ops are add_value, add_mult, multiply_mult, payout and grow_value. Supported lifetimes are roll, frame, match and run (run means League attempt; never Career). Scopes identify lifetime; this pure single-frame resolver does not enforce match/attempt quotas. Future owners must supply eligible effects and persist used counters. Do not interpret metadata as implemented cross-frame limits.

The trigger is eligibility: fallen, standing, ball, charm, or unconditional after_bank. Payout/grow_value can activate on those owner-appropriate triggers and always defer their mutation until after banking. Only payout/grow_value may use after_bank. This distinction lets a Gold/Grower pin require falling without altering the score mid-chain. Retriggers repeat only fallen Value/Mult effects, bounded at eight per pin; they never repeat payout, growth, physics or another retrigger. Selecting retrigger targets from actual collisions is later work.

Ordering is category → fallen pins by original position (including repeats) → standing pins by position → balls by roll index → best frame accuracy once (BAL-1, 2026-11-20: +10 Value when any roll is inside the ring, plus the grade's Mult; the accuracy event carries `amount` (Mult), `value_amount` and `pin_value`) → Charms in slot order → floor(Value × Mult) once at bank → deferred mutations. Declared effect-array order is preserved. The result returns ok, schema_version, category, pin_value, mult, integer score, ordered events and future_effects, or ok=false/errors. Event sources identify pin position, roll index or Charm slot; phase, op, amount, scope and repeat annotate effect events. Category, accuracy and bank events have their specific payloads. Event array order is authoritative. Presentation observes copies and never changes rules/RNG.

Godot JSON parsing represents numbers as floats; integer fields accept only finite integral values. Round-trip comparisons preserve numeric value and event order, rather than requiring an engine integer/float storage tag.

The current numeric range is finite nonnegative effect amounts up to one million, positive multipliers, and banked scores within the exact JSON integer range (2^53−1). Oversized scoring chains return an error instead of silently overflowing. A later large-number representation must be explicit. No random number generator is consumed here; probabilistic breakage and all physical operations remain future mechanics.

## E06 frame assembly and readable resolution

`FrameBuilder.build(loadout, catalogue, reports)` turns a completed frame's LaneWorld reports into a `FrameRules` frame. A frame is complete after a first-roll strike or a second roll. The builder:
- Revalidates each report's launch, result and knockdown-log contracts.
- Hydrates every pin, ball and Charm effect from the catalogue by stable ID; neither UI nor loadout can carry effects.
- Applies `FrameRules.validate`, which, among other checks, refuses a pin credited in both rolls.

The throw lab's loadout is ten `pin.wood` and `ball.house` from `content/fixtures/lab_catalogue.json`. That is a lab fixture outside the production registry, with every completeness flag false. E17/E18 replace it with authored items and Charms.

`ScoreLog.steps(result, frame, names, owners)` translates the authoritative event list into ordered calculation steps:
- The category base comes first, then fallen pins in rack order (with retriggers), standing pins, balls, the single best accuracy award, Charms, the single bank, and deferred effects last.
- Each step carries a text line, a symbol (`+` add, `×` multiply, `=` base or bank, `→` deferred), the pin to highlight, and the running Pin Value and Mult the resolver recorded.
- The score panel only reveals these steps (1×/2×/4×, or Skip), so presentation can never change a banked score. Unit tests and J03 compare every displayed number with an independent resolution.

## E07 equipment state (provisional, ADR 004)

Two equipment models share one interface: `start_match`, `start_frame(retain)`, `options()`, `play(uid, roll_index)`, `can_cycle`/`cycle(uid)`, `can_retain`, `counts`, `to_dict`:
- `CardDeck` (`src/rules/card_deck.gd`, model `"deck"`) is the experimental draw-and-cycle deck. Its saved form is `{schema_version: 1, model, cards: {uid: item_id}, draw_pile (last = top), hand, discard, exhausted, frame, cycled, reshuffles, tactical_rolls, seed, rng_state}`. `seed` and `rng_state` are decimal strings, so JSON cannot round the 64-bit values. `from_dict` continues the exact same shuffles.
- `DirectLoadout` (`src/rules/direct_loadout.gd`, model `"direct"`) is the comparison model: House plus two specials with two uses each per match, and directly chosen tactical items.

How the deck plays:
- Card uids (`card-N`) are stable per copy. The item id's category prefix decides how a card plays: `ball.` goes to discard after use; `consumable.` is exhausted for the run, at most one per roll.
- The House ball is never a card, and `ball.house` is thrown whenever nothing is armed.
- Every shuffle uses only the deck's own RNG stream, over uid-sorted piles, so physics and other systems never consume it.

`FrameBuilder.build(loadout, catalogue, reports, tactics)` takes `tactics` as roll index → tactical item ids. It appends their catalogue effects (category `consumable` only) to that roll's effects. It returns `owners` (roll index → the item id behind each roll effect), which `ScoreLog` uses to credit each step to the card that supplied it. Payout and growth steps keep the banked score on show. The lab fixture balls (`ball.lab_value`, `ball.lab_mult`, `ball.lab_coin`) are simulated with House physics (`LaneSpec.SIMULATED_BALLS`); any other ball id is still refused at commit.

## E08 run economy state (ADR 005)

`RunInventory` (`src/rules/run_inventory.gd`) is a League attempt's owned state, never Career-scoped. Its saved form (`to_dict`, schema 1) is:
- `money` and `match_number`.
- `rack`: positions "1".."10" mapped to entries.
- `reserves`: two entries or null.
- `charms`: an ordered list of entries.
- `cards`: uid mapped to entry, plus `next_card`.
- `ledger`: rows of `{match, kind, amount, item_id}`.

An entry is `{item_id, paid, mod, mod_paid}`. `paid` is the price actually paid (0 for the kit), and sale values derive from it. `mod` is the attached modification ("" for none), at most one per pin or ball card.

Places are refs: `rack:N`, `reserve:N`, `charm:N`, `card:<uid>`. Purchases go through `placements(item_id)`, which lists each possible target with what it would displace (`moves_to`) or replace and sell (`replaces`, `sale`). `place` accepts only a listed target, so nothing is dropped silently. PIN-KEEP (owner, 2026-12-22): plain Wood (a Wood Pin with no modification, or one handing its own on) never holds a reserve slot and is never sold: a pin placed over it just takes its spot. Any other replaced rack pin goes to a free reserve; with none free, its placement carries `gives_up`, the reserves whose pin could be sold for the slot, and `place(item_id, paid, target, give_up)` (as `Shop.buy` and `Shop.cast`) sells that one instead of the replaced pin. The lab asks before anything is paid. `RunInventory.tidy_reserves()` clears plain Wood from the reserves after a swap, a sale, a Smelter pour, a Reserve Call and a match, and when a shop, Pit Stop or route choice is restored. A pin placed where a modified pin stands takes over its modification (`keeps_mod`, UI-30), with what was paid for it, unless the new pin and the modification exclude each other; the old pin then moves or sells without it (its `sale` leaves the modification out).

`Shop` (`src/rules/shop.gd`, schema 1) saves its offers, visit, rerolls this visit, Division, unlocked prerequisites, selection log, seed and RNG state, with seed and state as decimal strings. `ineligibility(item, inventory)` is the executable eligibility rule. `plan(index, inventory)` previews a purchase without changing anything. `buy` and `remove_card` refuse without changing state.

`FrameBuilder.build(loadout, catalogue, reports, extras)`:
- Now hydrates `loadout.pin_mods` (position → `pin_mod` id) into that pin's effects.
- `extras` (roll → item ids) accepts `consumable` and `ball_mod` items.
- `owners` is keyed by event source (`pin:3`, `roll:1`). `ScoreLog` uses it to credit each step, deferred payouts included, to the item that supplied it. Charm steps are named ("Charm 1 Lab Tally +2 Mult").

`RunInventory.credit_frame(result, frame)` credits every payout in `future_effects` once, since FrameRules never retriggers payouts.

## E09 Division state (ADR 006)

A Division spec (`content/fixtures/lab_division.json`, schema 1) has `division`, `name`, `frames_per_match` and three `matches` (opener, feature, boss), each `{id, kind, name, target}`. The boss names a `rival`. Each rival is `{id, name, initials, color, rule, intro, first_clear: {unlocks, text}, reactions}`, and its `rule` must be a catalogue `boss_rule`. `DivisionRun.validate_spec` checks the order, rising targets, the boss's rival and the rule category.

`DivisionRun` saves `{schema_version, practice, match_index, match_score, frames_played, results: [{id, kind, target, score, frames, won}], outcome, started}`. `record_frame(banked)` ends a match the moment its target is reached, or when the budget is spent. It refuses frames after the match is over.

`RivalRules.bank(rule_ids, result)` returns what the match banks plus explanatory notes, and leaves the FrameRules result unchanged. Unknown rule ids are refused. The score log shows a rule as an extra `rule` step with symbol ✕.

The lab's scored-frame record now also carries `banked`, `match_score`, `match_over` and `match_won`. The session fixture adds `attempt` and `outcome`, and banks `banked` points.

## E10 save files (ADR 007)

Saves live in one directory: `user://saves`, or the shell's `--save-dir=`.
- **Files:** `attempt.json` and `career.json`, each with a `.bak` (the previous good save). A `.corrupt` file is a quarantined unreadable save; a `.tmp` file is an unfinished write and is ignored.
- **Envelope:** `{format: "roguewood", kind, schema_version, sequence, checksum, payload}`. `payload` is canonical JSON text (sorted keys, full float precision) and `checksum` its SHA-256. `SaveStore` writes through a verified temporary file and refuses newer or gapped versions.

**Attempt payload (schema 1)** is `{attempt, seed, phase, content: {catalogue, division}, lab, run, shop, division, equipment}`:
- `phase` is one of aim, committed, roll_resolved, frame_done, shop, intro, division_over.
- `content` holds SHA-256 hashes of the catalogue and Division spec files.
- `run`, `shop`, `division` and `equipment` are those modules' own `to_dict` forms (`CardDeck` or `DirectLoadout`, with `model`).
- `lab` has frame_number, roll_index, match_number, match_frame, total_score, launch_serial, rack (full precision), frame_reports, frame_tactics and frame_mods (roll → ids), kept_last_frame, equipment_model and settlement, plus three phase-specific fields:
  - `pending` `{launch, input}` in `committed`;
  - `last_scored` `{steps, title, banked, category, score, income, match_over, match_won, frame_number}` in `frame_done`;
  - `result` `{title, body, won}` in `division_over`.

`AttemptSnapshot.validate` refuses a payload with unknown phases, missing fields, or item ids absent from the current catalogue. Changed content hashes only produce a warning.

**Career payload (schema 1)** is `{first_clears: {rival_id: {attempt}}, unlocked: [gate ids], intros_seen: {rival_id: true}}`. `CareerProfile.record_first_clear` is idempotent.

**Career payload (schema 2, E15, ADR 010)** adds `awards` (gate → {source, career_attempt}), `attempts` (the uid counter), `championships` (league → {wins, first_attempt, last_attempt}), `mastery` (objective → {career_attempt}), `totals` (metric → count), `tally` ({uid, frame, practice, counts, materials}), `records` (league → {attempts, practice_attempts, best_division, best_total, best_frame, practice_best_frame, wins}) and `items` (item → {first_attempt, attempts, league_wins, last_attempt, last_win}); `first_clears` entries gain `career_attempt`. v1 migrates by adding the keys. Attempt snapshots may carry `career_attempt` (additive within attempt schema 2).

**Unlock registry (schema 1)**, `content/career/unlocks.json`: `{leagues: [{id, name, content_set, access: [gates], access_count?, access_reach?, championship: {gates, text}}], gates: [{id, kind (boss|championship|mastery), name}], objectives: [{id, name, text, metric (strikes|spares|curved_strikes|controlled_curves|rescues|pin_materials|two_tone_halves), threshold, scope (career|attempt), prerequisites, gates, reward, league?}], counters: {boss rule → [synergy tags]}}`. `UnlockGraph.build` validates it with the catalogue and the Leagues' rivals. `league` (GOALS-CARDS): the League an objective came with, which only groups the Goals page. `access_count` (ROYAL-ACCESS): how many of `access` a League needs, from 1 to their number (all when absent). `access_reach` (LEAGUE-ACCESS, owner 2026-12-22): `{leagues, division, count}`, a second way in: the League opens once the Career's `records` show `best_division` of at least `division` (1–8) in `count` of `leagues` (other Leagues of the registry, 1 to their number); reachability counts it once that many of them can be played. `access_met`, `league_open`, `opened_by` and `league_access` read the Career's `records`; `opened_by_reach` names the Leagues a League's new best Division opened.

**E16 additions:**
- **Registry:** `cosmetics: [{id: "deco.*", name, text, requires: {first_clears|championships|mastery: n}}]`. A League may set `provisional_rivals: true` (no plaques).
- **Career:** an optional `tracked: [objective ids]` (at most three) within schema 2.
- **Clubhouse asset IDs:** `trophy.<league suffix>`, `ribbon.<objective suffix>`, `plaque.<rival suffix>`, `deco.*`, and `card.<item id>`, unless the catalogue's `assets.card` names a `res://` path. Files go in `assets/clubhouse/<asset id>.png`.

`tests/fixtures/saves/v1` holds the frozen golden saves that every later version must load.

## E13 content contract v2 and the slice (ADR 008)

**Catalogue v2** (`schema_version: 2`) adds, all optional and closed:
- `effect.condition`: `category` (array of open/spare/strike), `match_frame` (1–8), `standing_count` (0–10), `curved` (bool), `all_house` (bool), `streak_min` (1–100). Every key must hold. Not allowed on `after_bank` or `match_end` effects.
- `effect.per`: `growth`, `retriggers`, `fallen` or `standing`, optionally `:<item id>` (which must exist). Only additions and growth scale.
- op `retrigger` (trigger `ball`, whole amount 1–8, never scaled): repeats the scoring effects of the roll's first directly knocked-down pin.
- trigger `match_end` (Charms only, op `grow_value` only).
- `item.physics`: balls `{mass_scale 0.5–2, spin_response 0–2}`, pins `{mass_scale, bounce 0–0.6}`; other categories have none.
A v1 catalogue using any of these is refused.

**Frame v2** (`FrameBuilder.build(loadout, catalogue, reports, extras, context)` always emits it): frame `context {match_frame, strike_streak}` (consecutive strikes before this frame; `match_frame` 1–10 since UI-39, for the practice lane's ten-frame games); pin and Charm `growth`; roll `first_direct` (0–10, must have fallen that roll) and `curved`. The resolver returns `strike_streak` (after this frame) and `retriggers`. Events gain `effect_index`, and `count`/`base`/`per`, `condition` and `cause` (the roll behind a retrigger) when they apply. v1 frames resolve exactly as before.

**Run state:** each owned entry has `growth`; the run has `strike_streak`. `apply_frame(result, frame)` banks growth and the streak; `settle_match` also grows match-end Charms and reports `grown`. `move_charm_left(slot)` reorders Charms. Missing fields default to 0.

**League spec** (`content/slice/league.json`, schema 1): `{id, name, batch, kit: {id, name, pins[10], deck, money}, divisions: [DivisionRun specs numbered 1..n]}`. `LeagueRun.validate` adds rising targets across Divisions and no repeated boss (rival) unless that Division has `championship: true` (E14); distinct bosses may share a rule. `LeagueRun` saves `{schema_version, index, practice, done: [DivisionRun dicts], current}`; `results` lists every match with its `division`. `division_cleared()` marks a beaten boss that is not the last; `upcoming()` describes the next match for previews.

**Boss rules:** `RivalRules` maps `boss_rule.clean_sweep` and the lab fixture to Clean Sweep, and `boss_rule.dead_straight` to Dead Straight (`spin_disabled`, `constrain_launch` → spin 0 before the launch is saved or simulated).

**Content sets** (`ContentSet.load_set("slice"|"lab")`): `{id, name, catalogue, divisions, kit, hashes, errors}`; the shell takes `--content=`.

**Attempt payload schema 2** adds `content_set` and stores `division` as the League dict. The store's migration v1 → v2 sets `content_set: "lab"` and wraps the v1 Division as a one-Division League. `AttemptSnapshot.validate(payload, catalogue, content_set)` refuses a save from another content set.

## Commands and evidence

`python3 tools/qa.py unit` exercises invalid data, JSON round-trips, pure scoring, lane geometry, knockdown bookkeeping and gesture recognition. `physics` runs launch fixtures through real Jolt worlds (see DEVELOPMENT.md). `content` lints the actual production registry. `integration` hydrates a frame from catalogue and launch/result fixtures and verifies its score and serialized events. These are headless contract tests, **not gameplay E2E**. E03 supplies real input-driven E2E. All commands use the pinned Godot engine and fail on engine script errors or a missing completion marker.

## E17 authored batch (schema 1)

`content/catalogue/batches/E17-Dxx.json` is `{schema_version: 1, batch, status, note, definitions: [{item, design}]}`:
- `item` is a catalogue v2 item with completeness `authored: true`, `unlock_assigned: true`, `mechanics: false` and `integrated: false`.
- `design` is `{trigger, primitives: ["area.name"], pool, presentation_needs, asset_ids: {slot: "<slot>.<item id>"}}`. Balls and pins have seven slots; other categories have no `in_play` slot.

Rules: rarity price bands (common $3–5, uncommon $5–7, rare $7–10, epic $10–14; legendary pool weight 0), resale is half the price rounded down, and no two definitions in a category may share effects, physics and primitives.

When E18 lands an authored item, it moves to `content/catalogue.json` and its design stays in the batch under `landed: [{id, landed_in: "E18-Cxx", design}]`. Definitions plus landed entries never exceed 12 per batch.

**E18-C02 transform:** a pin effect `{op: "transform", trigger: "fallen", amount: 1–100 (whole percent), into: "pin.*", scope}`. It is deferred: it never changes the bank and is never retriggered. `RunInventory.apply_frame` rolls it once on the attempt's effects stream (`run.effects_state`, saved, additive), and exposes the result as `transformed: [{position, from, into, roll}]`.

**E18-C14 (the Neon primitives):**
- **Knockdown log:** an optional `rebounded: true` when the roll rebounded off the gutter edge. It is written only when it happened, so older logs and saves are unchanged. A rebounded roll is not a gutter ball unless it left the lane again.
- **Frame v2:** a roll's optional `rebounded` (FrameBuilder copies it from the log). Op `lose_mult` (amount ≥ 0, unscaled): Mult falls by the amount, never below 1, and never rises. Conditions `rebounded` (on a roll's own effects: that roll; elsewhere: any roll), and, on a pin's `fallen` effects only, `felled_curved` (the roll that knocked the pin down was curved) and `first_hit` (the pin was the first that roll's ball knocked down directly).
- **Catalogue `physics`:** a ball may set `oil_hold: true` (it meets every lane as House Oil; boss rules still apply). A ball modification may carry `gutter_rebound: true` (one rebound in a frame for the roll thrown with its card) or `spin_response` (a multiplier on the hook the charge produces), and nothing else.
- **In the roll:** `ItemPhysics.roll_rules(ball, modification, rebound_used)` gives `LaneWorld.rules` the keys `oil_hold`, `gutter_rebound` and `spin_scale`, beside the boss rules' keys. The lab sets them when aiming, again at commit, and on resume from the saved input, so a restart re-simulates the same roll.

**E18-C17 (lane and side reading, a one-throw hook):**
- **Knockdown log:** an optional `left_side: true` when the ball was left of the centre board (x < 0) where it crossed 34 ft (10.3632 m, the line where Two-Tone's left oil ends), on any lane, and was not already a gutter ball. Written only when true, so older logs, saves and the physics digest are unchanged.
- **Frame v2:** a roll's optional `left_side` (FrameBuilder copies it from the log); context `lane_condition`, the match's lane (a `lane_condition.*` id, or the campaign's `lane.house` and `lane.dry`, which read as House Oil and Dry Backend; absent means House Oil). Conditions `left_side` (on a roll's own effects: that roll; elsewhere: any roll) and `lane` (a non-empty list of lane ids; the match's lane is one of them). The result's `facts.lane` names the lane, for the explanation.
- **Catalogue `physics`:** a tactical card may carry `spin_response`, and nothing else. Played with a throw, it multiplies that roll's hook on top of the ball modification's: `ItemPhysics.roll_rules(ball, modification, rebound_used, tactical)`. The lab reads the armed tactical card when aiming and at commit, and the saved input's `tactical` on resume.

**E18-C18 (accuracy, Controlled Curve, two Neon upgrades):**
- **Frame v2:** condition `accurate` (on a roll's own effects: that roll was graded sweet or perfect; elsewhere: any roll was).
- **Career metric `controlled_curves`** (career or attempt scope): a strike whose first roll was curved and graded sweet or perfect. Older Careers read 0.
- **Shop upgrades:** `sell_bonus` (Trade-In: a sale returns $1 more, never more than was paid; kit and reward items take the bonus on their base sale value) and `specialist_offer` (Specialist Shelf: one more offer, slot 7 "Specialist", of any category but only items carrying the League's specialist tags; never offered in a League without specialists).


**E18-C20 (the Salvage rules and lanes):**
- **Frame v2:** context `pin_value_scale` (a number, 0 < scale ≤ 1; FrameBuilder copies it below 1). Every `add_value` whose source is a pin is scaled (Dull Pins: ×0.75 since BAL-S5) and rounded down per effect, copies and retriggers included; the event keeps `dulled_from`. Ball and Charm Value and every Mult are unchanged.
- **Boss rules:** `RivalRules` maps `boss_rule.frugal_house` (`no_item_income`), `boss_rule.dull_pins` (`pin_value_scale`) and `boss_rule.rust` (`no_mods`).
  - `paid(rules, result)` returns `{result, kept}`, the result without payouts under Frugal House.
  - `frame_context(rules, context)` adds Dull Pins' scale.
  - `frame_loadout` drops `pin_mods` under Rust.
  - `mods_off(rules)` tells the lab to play no ball modification, in the scoring or the roll.
- **Lane conditions:** `LaneSpec.lane_force(condition, f, x, velocity, mass)`. Grit: −1.0 N per m/s of horizontal velocity before 9.144 m. Warped Boards: +0.12 m/s² × mass toward +x from 6.096 to 12.192 m. Zero off the lane surface and for a ball with `oil_hold`. The oil is unchanged.
- **Score steps:** a payout step under Frugal House may carry `struck: true`.

**E18-C21 (PROX-1, the neighbour items; docs/ideas/PROX-1.md):**
- **Neighbours:** `FrameRules.NEIGHBOURS`, the rack spots one pin-spacing apart (Nudge's adjacency): 1–2, 2–4, 3–4, 4–4, 5–6, 6–4, 7–2, 8–4, 9–4 and 10–2 neighbours.
- **Frame v2:** a pin's optional `modified` (boolean; FrameBuilder sets it when the pin carries a modification of its own).
  - Per counts `fallen_neighbours`, `standing_neighbours` and `modified_neighbours`.
  - Condition `all_neighbours_fallen` (boolean).
  - Both belong to a pin's own effects, its modification's included.
- **Op `copy_right`:** a Charm's only effect (trigger `charm`, amount 1, no condition or `per`).
  - The Charm acts as a full copy of the Charm to its right: that Charm's charm and after-bank effects, with its conditions and growth, payouts included.
  - Its `grow_value` is not copied; growth stays with the original.
  - A chain of copies resolves to the first Charm that is not a copy. The last slot, or a chain that runs off the row, copies nothing.
  - Copied events keep the copy's own source (`charm:N`) and add `copy_of` (the copied item) and `copy_slot`. The score log reads "Charm N <name> · Copy of <name>".
- **Catalogue v2:** op `copy_right` (a Charm's only effect); the per counts and condition above (pins and pin modifications only); item `reach: "chosen_neighbour"` (pin modifications only).
- **Spread's reach:** with `reach: "chosen_neighbour"`, FrameBuilder's `loadout.pin_mod_links` (position → neighbouring position) gives that modification's effects to the linked pin too.
  - The log names it after the modification.
  - That pin is not `modified` by it.
  - A link whose spot carries no such modification does nothing (Rust takes the modifications away). A link to a spot that is not a neighbour is an error.
  - Saving and choosing the link is the next claim (Spread's placement).

**E18-C22 (Salvage's rule pieces for its first items):**
- **Catalogue v2 `resists`** (a list of boss rule ids): a pin may resist `boss_rule.dull_pins`, a pin or ball modification `boss_rule.rust`, and nothing else. Each must be a catalogue boss rule.
- **Frame v2:**
  - A pin's optional `unscaled` (boolean; FrameBuilder sets it for a pin whose item resists Dull Pins): `pin_value_scale` does not apply to the Value from that pin, its modification's included.
  - Context `rival_rules` (the boss rule ids in force; FrameBuilder copies a non-empty list) and condition `rule` (a non-empty list of boss rule ids; one is in force). A catalogue condition must name catalogue boss rules.
  - A roll's optional `growth` (a whole count; FrameBuilder copies `loadout.roll_growth[roll]`), read by `per growth` on a ball's effects.
- **Rust:** `RivalRules.mod_plays(rules, mod_item)`. `frame_loadout(rules, loadout, item_of)` keeps the pin modifications that resist Rust (with no lookup it drops them all, as before). The lab plays a resisting ball modification in the roll and the scoring.
- **Run state:** fitting a ball modification to a ball card adds one to that card's `growth` (the modifications it has carried). The lab saves the thrown card's growth per roll (`frame_growth`, additive) and passes it as `roll_growth`.

**E18-C24 (Salvage batch 2's rule pieces):**
- **Frame and catalogue v2:**
  - Per count `fallen_roll` (a ball's own effects: the pins that roll knocked down).
  - `per_every` and `per_max` (whole 1–100) on a per-count effect: the count is divided by `per_every` in whole steps and capped at `per_max`; events carry both.
  - A payout may scale per count only with `per_max` (Gold Ball: $1 for every three pins a roll knocks down, at most $3).
- **Ball modification `physics`:**
  - `mass_scale` (Ballast): multiplies the ball's own mass in its roll.
  - `drift_hold` (True Rail): no Warped Boards drift.
  - `ItemPhysics.roll_rules` carries both into `LaneWorld.rules`, beside the earlier keys. Grit's drag is unchanged, so a heavier ball loses less speed to it.
- **The physics digest is unchanged:** the standard lane has neither.

**E18-C25 (Salvage's Charms):**
- **Frame and catalogue v2:**
  - Per count `modified` (the pins carrying a modification of their own).
  - Condition `unmodified` (boolean): no scored pin and no roll carries a modification. FrameBuilder sets a roll's `modified` when a ball modification was played with it; tactical cards do not count.
- **Charm trigger `sold`:** an unconditional, unscaled payout. RunInventory pays it (as `item_income`) when another item is sold or replaced in the shop; selling the Charm itself pays nothing. A frame accepts the trigger and never applies it, like `match_end`.


**E18-C26 (repair beats Rust; owner, 2026-11-30):**
- **Catalogue v2 item field `mends`:**
  - `"own"`, on a pin only (the Patched Pin): the modification on that pin keeps working through Rust.
  - `"neighbours"`, on a pin modification that itself resists Rust only (the Patch): the modifications on its pin's neighbours (FrameRules `NEIGHBOURS`) keep working through Rust.
  - `RivalRules.mended(loadout, position, item_of, rules)` decides it; `frame_loadout` keeps a mended modification on the scored rack. Ball modifications are not mended.
- **Tactic `mend_match` (Quick Fix):** played in a match with Rust (`no_mods`), once a match. Rust is lifted for the rest of the match: `Tactics.active_rules(rules, actions, mended)` drops it, and every other rule stays. The throw lab keeps it as `match_mended`, reset at each new match.
- **Attempt snapshot (additive, optional keys of `lab`):** `match_mended` (true when set) and `frame_growth` (roll to the thrown ball card's growth, E18-C22; it was restored but not written before). Older saves have neither.

**E18-C27 (Salvage's last tactical cards and its shop upgrades):**
- **Tactic `move_mod` (Strip and Refit):** an instant tactic. A modified rack pin's modification, with what was paid for it, moves to a pin without one, for the run (`RunInventory.refit`). Its link (Spread) moves along when the new pin is beside the old neighbour; otherwise it is dropped and the next shop asks again. The Repair Bench's spot does not move.
- **A tactical card's physics may carry `mass_scale`** (Elbow Grease), besides `spin_response`. `ItemPhysics.roll_rules` multiplies it into the roll's `mass_scale` (with a modification's).
- **Upgrade `mend_spot` (Repair Bench):** bought, it asks for a rack spot on the rack map (`RunInventory.mended_spot`, saved as `mended_spot`, additive). The loadout carries `mended_spots: [spot]` while a modification sits there, and `RivalRules.mended` counts it. Cancelled, the next shop asks again.
- **Upgrade `sell_mods` (Scrap Stall):** a host's modification sells on its own under the ref `mod-<host ref>` (`mod-rack:7`, `mod-card:card-2`), for its sale value (Trade-In applies). The host stays; a rack spot's link goes; a ball card keeps its growth. A `sold` Charm pays as for any sale.

**E18-C28 (Salvage's mastery items and goals; owner, 2026-11-30):**
- **Frame and catalogue v2, all optional:**
  - per `materials`: the distinct pin items among the fallen pins;
  - per `mended`: the pins carrying a modification while Rust (`boss_rule.rust`) is in force (on Rust's scored rack only what resists or is mended is left);
  - context `sold_count` (a whole count; items sold or replaced this run, from the run's ledger) and per `sold`;
  - condition `modified_min` (1..10): at least that many pins carry a modification.
- **Career metrics:** `modded_strikes` (a strike with five or more modified pins on the run's rack) and `rust_strikes` (a strike while Rust is in force), counted per frame like `strikes`, in Career and attempt scope. `frame_stats` takes a sixth argument, `{modified, rust}`.
- **The three goals** (Mixed Metal, Full Kit, Rust Proof) are written in batch E17-D23 under `mastery_goals`. E22-L03 binds them into content/career/unlocks.json with the items' unlock fields, so House and Neon never show them before Salvage is live.

**E18-C29 (the Royal rules and lanes, and the facts Royal's items need):**
- **Frame v2, all optional:**
  - Roll `first_fallen` (0..10, a pin that fell that roll; FrameBuilder: the lowest knockdown sequence, any cause). The frame's first pin down is roll 1's, or roll 2's when roll 1 felled nothing.
  - Condition `first_fallen`: `"self"` on a pin (it fell first) or a pin item id (the pin that fell first is that item).
  - Condition `at` (a pin's own effects): a list of rack spots 1..10; the pin stands at one of them.
  - Condition `slot` (a Charm's own effects): `"leftmost"` (slot 1) or `"rightmost"` (the last owned Charm). A copy Charm is judged at its own slot.
  - Op `copy_neighbour` (a pin's fallen effect, amount 1, no `per`): the pin adds the most Value any one of its fallen neighbours added this frame (that pin's fallen effects, its modification's and their retriggers, before Dull Pins), after every pin's fallen effects. Dull Pins then scales it as the owner's own Value. It is not retriggered and copies no copy. The event carries `copy_spot`.
  - Context `single_roll` (boolean, One and Done): a non-strike frame is roll 1 alone. `FrameBuilder.is_complete(reports, single_roll)`.
  - Context `first_pin_required` (boolean, Court Order): when the head pin is not the frame's first pin down, the Pin Value is halved after the Charms. Context `mult_cap` (whole, 1..1e6, Mult Cap): the Mult is held at the cap after that. Each that bites adds an event of phase `rule` (`rule`, `from`, `pin_value`, `mult`; Court Order adds `first_fallen`), shown as its own log step.
- **Boss rules:** `RivalRules` maps `boss_rule.one_and_done` (`single_roll`), `boss_rule.court_order` (`first_pin_required`) and `boss_rule.mult_cap` (`mult_cap`, 20). `frame_context` adds each; `single_roll(rules)` tells the lab and the simulation to end the frame after roll 1.
- **Lane conditions:**
  - Brass Inlay (`lane_condition.inlay`): `LaneSpec.on_inlay(condition, f, x)`, the strip of five boards (|x| ≤ 2.5 boards) before 12.192 m. On it the ball's friction is 0 and LaneWorld drains its side spin (the angular velocity about the travel axis) at 6 per second. Off it, House Oil.
  - The Crowned Lane (`lane_condition.crowned`): `lane_force` pushes +0.6 m/s² × x × mass along x from 4.572 to 13.716 m (outward, growing with the distance from the centre).
  - Neither applies to a ball with `oil_hold`, and the oil is unchanged; the physics digest is unchanged.

**E18-C30 to E18-C33 (Royal's items, DC-R1 to DC-R4; in the C29 fixture until E22-L04):**
- **Frame and catalogue v2, all optional:**
  - context `money` (a whole count, the run's money before the frame) and per `money`; a payout per count needs `per_max` (E18-C31);
  - per `rows_cleared`: the rack's rows (1; 2–3; 4–6; 7–10) with every spot down this frame (E18-C32);
  - context `decree` (a rack spot, 1..10; Royal Decree): every Value event from that pin is doubled (`decreed_from`), before Dull Pins (E18-C32).
- **Tactics** (E18-C32): kind `second_roll` (Second Audience: `Tactics.active_rules` drops One and Done for the frame; before roll 1, only in a match with One and Done) and kind `decree` (`Tactics.decree(actions)` gives the spot).
- **Shop upgrades** (E18-C32): `positional_offer` (Royal Warrant: slot 0 draws from the ordinary categories' items tagged `positional`; the selection log marks it `warrant`) and `rack_savings` (Treasury: `Upgrades.savings(run)`, $3 for each non-Wood rack pin, is added to the balance for interest; the cap still applies).
- **Career metrics** (E18-C33): `head_first` (a frame whose first pin down was the head pin), `one_and_done_strikes` (a strike while One and Done is in force, after any tactic) and `crown_strikes` (a strike with a Ruby, a Gold and a Throne Pin on the run's rack), counted per frame in Career and attempt scope. `frame_stats`' sixth argument adds `first_fallen` and `single_roll`.
- **The three goals** (Head of the Table, One Shot, Crown Jewels) are written in batch E17-D28 under `mastery_goals`; E22-L04 binds them.

**E18-C34 (the Spectral rules and lanes, W19-3):**
- **Frame v2, all optional booleans in the context:**
  - `silence` (Silence): every retrigger does nothing, a pin's own and a ball's; the result's `retriggers` stays 0. One event of phase `rule` (`rule`, `silenced`: the repeats stopped, `pin_value`, `mult`) after the pins, when any was stopped.
  - `charm_freeze` (Charm Freeze): the leftmost Charm (slot 1) applies none of its effects, charm or after-bank, and keeps its slot. One event of phase `rule` (`rule`, `charm`: its item id) where it would have applied.
  - `fading` (Fading): a pin's `add_value` is halved, rounded down per effect, when roll 1 knocked that pin down (its own effects, its modification's, a copy's and their retriggers); after Dull Pins. The event keeps the amount before as `faded_from`. A copy (`copy_neighbour`) copies the neighbour's amount before Dull Pins and Fading.
- **Boss rules:** `RivalRules` maps `boss_rule.silence` (`silence`), `boss_rule.charm_freeze` (`charm_freeze`) and `boss_rule.fading` (`fading`); `frame_context` adds each. `frozen(rules)` is true under Charm Freeze; `RunInventory.settle_match(frames, frozen)` and `grow_after_match(frozen)` then skip the leftmost Charm's match-end growth.
- **Lane conditions:**
  - The Mirror Line (`lane_condition.mirror`): crossing `LaneSpec.MIRROR_F` (12.8016 m, 42 ft) reverses the ball's side spin (the angular velocity about the travel axis), once a roll.
  - The Ghost Line (`lane_condition.ghost_line`): from 6.096 to 13.716 m, `ghost_force(condition, path, f, x, velocity, mass)` pulls along x toward the previous line, (2.0 × the gap + 2.8 × the line's sideways speed less the ball's), capped at ±0.2 m/s², × mass. A path is `ghost_samples()` (26) lateral offsets, one every 0.3048 m from 6.096 m; `ghost_target(path, f)` interpolates it. `LaneWorld.ghost_path` is set before the launch; on the Ghost Line the report carries the roll's own `ghost_path`. The lab keeps the match's last one (attempt snapshot lab key `ghost_path`, optional, floats), cleared at each match start.
  - Neither applies to a ball with `oil_hold`, and the oil is unchanged; the physics digest is unchanged.

**E18-C35 (Spectral's item primitives, W19-5):**
- **Frame v2 rolls, optional:** `order` (the pins the roll knocked down, by knockdown sequence) and `direct` (those the ball knocked down itself, in that order); each lists distinct pins that fell that roll. `FrameBuilder.knockdown_order(log, fallen, direct_only)` makes both. Without them a roll reads its pins by spot.
- **Retrigger targets** (effect key `target`, for `retrigger` only; the first listed is the default):
  - a roll's (ball, modification, tactical card; trigger `ball`): `first_direct`, `last_fallen` (the roll's last pin down), `direct` (each pin it knocked down itself) and `first_roll` (roll 1's pins in knockdown order). `limit` (1–10) caps `direct` and `first_roll`.
  - a pin's or its modification's (trigger `fallen`, target `next_fallen`, required): the next pin down after it in the frame's knockdown order (roll 1's, then roll 2's); none if it fell last.
  - a Charm's (trigger `charm`): `first_fallen` or `last_fallen`, the frame's. A frozen Charm grants nothing; a copy Charm grants what it copies.
  - Each target is repeated `amount` times. Grants are gathered rolls, then pins, then Charms; every one is stopped by Silence and counted in its rule event. A repeat's event carries `cause` (`roll:n`, `pin:n` or `charm:n`) and `cause_effect`, the index of the granting effect in that owner.
- **`retrigger_bonus`** (trigger `ball`, 1–8, unscaled, no target): the roll's first grant that reaches a fallen pin repeats `amount` more times. Nothing without a retrigger.
- **`copy_left`** (Reflection): as `copy_right`, a Charm's only effect, toward the left. `copy_target` skips copy Charms either way, so there is no copy of a copy. A frozen Charm can be copied (Charm Freeze stops only slot 1 itself).
- **`copy_previous`** (the Echo Pin; a pin's unscaled `fallen` effect of amount 1): the pin repeats the `add_value` and `add_mult` effects of the pin down just before it in the frame's order, judged by that pin's conditions; its Values are the owner's own (Royal Decree, Dull Pins and Fading judge the owner's spot). The events carry `echo_spot`. Nothing when it fell first; never payouts, growth, transforms or retriggers.
- **Conditions:** `felled_roll` (1 or 2; a pin's fallen effects): the roll that knocked the owner down. `last_fallen` may also be a rack spot (1: the head pin fell last).
- **Per count** `second_roll`: the pins the frame's second roll knocked down.
- **Physics** (catalogue `physics`):
  - `phase_first` (a ball, a ball modification or a tactical card) with optional `phase_roll` (1 or 2): `ItemPhysics.roll_rules(…, roll_index)` gives the roll `phase_first`. `LaneWorld` then makes the first pin the ball's path reaches (two steps of travel ahead, within the ball and pin radii and 5 mm) one it passes through for the rest of the roll; the knockdown log reports it as `phased` (only when it happened).
  - `phantom` (a pin): `ItemPhysics.pin` keeps it in the profile; the ball passes through that pin all roll, so only pins can fell it.
  - `oil_hold` on a tactical card (Still Air): its throw plays the lane as House Oil, as an oil-holding ball's does.
  - Without them the physics digest is unchanged.

**E18-C36 (DC-SP1, Spectral's unlock spine, batch E17-D30):**
- **Six items** on E18-C35's primitives: `ball.revenant`, `pin.frost`, `pin.phantom`, `charm.requiem`, `ball.spectre`, `pin.bell` (batch E17-D30, `landed_in` E18-C36). Shop weight 0 and unlock initial until E22-L05 assigns their gates.
- **`ContentSet.PENDING["league.spectral"]`** lists them: every content set leaves them out but Spectral's own and its fixtures (League ids beginning `league.spectral`, such as `league.spectral_c34`).
- **Card faces:** a retrigger with a `limit` reads "At most n"; one followed by a retrigger of the last pin down reads "And the last down". Requiem's face is shorthand ("Repeat first").

**E18-C37 (DC-SP2, Spectral's opening pool, batch E17-D31):**
- **Seven initial items** on E18-C35's primitives and existing pieces: `ball.wraith` (a roll's retrigger of its last pin down), `ball_mod.phase_coat` (physics `phase_first`, `phase_roll: 2`, no effects), `charm.haunting` (per `retriggers` with `per_max` 5), `charm.reflection` (`copy_left`), `charm.last_rites` (×2 Mult, condition `last_fallen: 1`), `charm.second_sight` (per `second_roll`), `charm.vigil` (per `standing`, and again with condition `rule: [boss_rule.fading]`). Batch E17-D31, `landed_in` E18-C37; shop weight 0 until E22-L05. W19-12b: the Wraith Ball repeats its last pin down twice (`amount` 2); Haunting is +4 Mult per `granted_retriggers`, a per kind that counts the retriggers Silence stops as well as those performed.
- **`ContentSet.PENDING["league.spectral"]`** now holds DC-SP1's six and these seven.
- **Names:** the plan's "Afterimage Ball" is the **Wraith Ball**: Neon already has a Charm called Afterimage.
- **Card faces** in UI-81's shorthand: "Repeat last down / Once a roll", "+2 Mult / Per retrigger, max 5", "+10 Value / Per pin, roll 2", "+6 Value / Pins left, ×2 Fading". W19-12b: the Wraith Ball's reads "Repeat last down / Twice a roll" and Haunting's "+4 Mult / Per retrigger, max 5".

**E18-C38 (DC-SP3, the rest of Spectral's initial items, batch E17-D32):**
- **Four initial items:** `consumable.ghost_step` (physics `phase_first`), `consumable.echo_call` (a roll's retrigger of its last pin down), `consumable.still_air` (physics `oil_hold`), all three thrown with a roll; `consumable.changeling` (tactic `swap_charms`). E18-C38 also landed two shop upgrades, `shop_upgrade.seance_table` (`echo_offer`) and `shop_upgrade.echo_stall` (`charm_copy`); W19-9a (E18-C40, below) removed them with their kinds, `Shop.ECHO`, `Shop.copyable` and `Upgrades.SEANCE_TAGS`.
- **Tactic `swap_charms`** (Changeling): before either roll, once a frame, with two Charms or more. The action `{kind, item_id, roll, slots: [a, b], charms: [id_a, id_b]}` is saved with the frame. `Tactics.swap_charms(loadout, actions)` swaps the two Charms and their growth in the frame's scoring loadout only; `Tactics.run_slots(result, actions)` names the run's own slots again in the deferred effects, so growth reaches the Charm that earned it. The log: "Changeling: Flat Bonus and Reflection changed places this frame." Both questions are asked on the list sheet ("Charm 1: Flat Bonus").

**E18-C39 (DC-SP4, Spectral's mastery goals and items, batch E17-D33):**
- **Career metrics:** `retriggers` (the resolved frame's `retriggers`; a repeat Silence stops does not count), `silence_strikes` (a strike while Silence is in force) and `fading_spares` (a spare while Fading is in force), each after any tactic, counted per frame in Career and attempt scope. `frame_stats`' sixth argument adds `retriggers`, `silence` and `fading`.
- **Goals** (batch E17-D33's `mastery_goals`, owner 2026-12-11; bound by E22-L05): `mastery.echo_chamber` (25 `retriggers`, Career), `mastery.unbroken_silence` (3 `silence_strikes`, one run) and `mastery.last_light` (5 `fading_spares`, Career; one run until W19-12b, owner 2026-12-15: a run allows only four), each opening `gate.mastery_<goal>`.
- **Nine items** (initial, weight 0 until E22-L05): `pin.echo` and `ball.ghost` (authored in E17-D01, landed in that batch's list), `charm.choir`, `charm.bell_tower`, `ball_mod.second_echo`, `charm.vow_of_silence`, `charm.stillness`, `charm.ember` and `charm.wick`. The Ghost Ball is physics `phase_first` on every roll. `ContentSet.PENDING["league.spectral"]` now holds all 28 of Spectral's items.

**E18-C40 (W19-9a, Spectral's own ideas, batch E17-D34; owner 2026-12-12):**
- **Four initial items** (weight 0 until E22-L05; `ContentSet.PENDING["league.spectral"]` holds Spectral's 30): `consumable.apparition`, `charm.ouija_ball`, `shop_upgrade.clairvoyance` and `shop_upgrade.wake_the_dead`, in place of the Séance Table and the Echo Stall.
- **Physics `float`** (a tactical card's alone, never with `spin_response`): `ItemPhysics.roll_rules` gives its throw `oil_hold` and `float`; `LaneWorld` launches a `float` roll with no side spin, and `ThrowLab.spirit_launch` commits its launch with spin 0, so the scoring facts call it straight. `ThrowLab.floating()`.
- **Physics `auto_hook`** (a Charm's only physics key, above 0 and at most 1): while that Charm is the frame's rightmost (`ThrowLab.frame_charms()`, Changeling's swap included) and works, `ThrowLab.ouija_spin()` is its hook toward the bowler's pocket (negative for a right hand) and `spirit_launch` commits it as the launch's spin in place of the player's. It does not work when Charm Freeze stops it (the leftmost Charm, so when it is alone), under Dead Straight, or for a floating ball. `charged_spin()` returns it while aiming, so the aim guide bends with it, drawn in `AimOverlay.SPIRIT_COLOR` with `SPIRIT_BEND`. The Charm has no effects: it adds no Value or Mult.
- **Upgrade `reroll_vision`** (Clairvoyance): `Shop.vision(inventory)` is what the visit's first reroll would offer, `[{slot, item_id, price}]` without the License offer, worked out on the shop's stream after paying, then put back exactly (offers, log, rerolls, RNG state and money); empty after the first reroll, without the upgrade, or when the reroll cannot be paid. The shop panel's `vision` line (`ShopPanel.vision`, view key `vision`, `ThrowLab.shop_vision()`).
- **Upgrade `sold_return`** (Wake the Dead): shop slot `Shop.RISEN` (8, "Risen") offers one of `Shop.returnable(inventory)`, evenly: the ledger's sold items that are not legendary, have a price, have not risen this run (`Shop.risen`, saved with the shop) and that the run could take (owned limit, a host for a modification, no incompatibility); pool weight, locks and the Division do not apply. Its price is half the purchase price rounded up, then `Upgrades.price` (`Shop._price(item, inventory, slot)`), never below the sale. `Shop.plan` refuses it with "cannot take it now" once it is not returnable. The selection log marks it `risen`.
- **Toasts:** `ThrowToasts.keep_only(lines)` drops the showing and waiting notices that are no longer true (alerts stay); the lab calls it on every aim's status, and a dropped line may show again once it is true.

**E18-C41 (W20-3, the Foundry rules and lanes, E17-L06):**
- **Boss rules:** `RivalRules` maps `boss_rule.heavy_set` (`pin_mass_scale`), `boss_rule.brittle_rack` (`crack_chance`), `boss_rule.blast_doors` (`direct_only`) and `boss_rule.pressure_gauge` (`min_bank`).
  - `pin_mass_scale` (`PIN_MASS_SCALE` 2.5, measured; the spec said 1.5): `lane_rules` gives the roll `pin_mass_scale`, and `LaneWorld._pin_mass` multiplies every pin's mass by it, after the pin's own; `bank` adds its note.
  - `crack_chance(rule_ids)` is 10 under Brittle Rack, else 0. `RunInventory.apply_frame(result, frame, crack)`: after the transforms, each rack spot the frame's rolls knocked down (`fallen_positions`, ascending) whose pin is not `pin.wood` draws `_draw_effect(100)` once and, under `crack`, becomes `pin.wood`, keeping `mod` and `mod_paid`; it is listed in `transformed` with `rule` `boss_rule.brittle_rack`. With 0 nothing is drawn.
  - `direct_only` (frame v2 context, optional boolean; `frame_context` adds it, `FrameBuilder` copies it): a pin's `add_value` (its own effects, its modification's, its retriggers', and a `copy_neighbour` copy) is 0 when a roll knocked that pin down and the pin is not in that roll's `direct` list; the event keeps the amount as `blocked_from` (after `dulled_from` and `faded_from`). A roll without `direct` blocks nothing. A copy copies its neighbour's amount before the block. One event of phase `rule` (`rule`, `blocked`: the count) after the pins, when any was blocked. Mult, payouts and every other op are untouched.
  - `needle(rule_ids, target)` is ceil(target / 5) under Pressure Gauge, else 0 (and 0 for target 0). `bank` banks 0, with a note, when the frame's score is under the needle; otherwise notes that it cleared it.
- **Lane conditions** (`LaneSpec`):
  - The Rolling Mill (`lane_condition.rolling_mill`): from `MILL_START_F` (4.572 m) to `MILL_END_F` (13.716 m), grooves every `GROOVE_SPACING` (four boards) from `GROOVE_OFFSET` (`grooves()`, `groove_x(x)`). A roll whose effective side spin at launch is under `CURVE_SPIN_THRESHOLD` (`rides_grooves`) gets `mill_force` each physics step: (`MILL_GAIN` × the gap to the nearest groove − `MILL_DAMP` × the sideways speed), capped at ±`MILL_MAX` m/s², × mass. Rules `mill_hold` and `oil_hold` skip it.
  - The Slag Heap (`lane_condition.slag_heap`): `LaneWorld.slag` is the match's lumps ([{x, f}], `slag_lumps(seed)`: three from `SLAG_START_F` to `SLAG_END_F`, one on each pocket's straight line, one anywhere). The lab seeds it with `hash([equipment_seed, match id])`, so nothing is saved. A ball whose centre passes a lump's `f` within `SLAG_RADIUS` of its `x` takes one sideways impulse of `SLAG_IMPULSE` N·s away from it, once per lump a roll; rules `slag_hold` and `oil_hold`, or a ball off the lane, skip it. The report's `slag_hits` lists the lumps hit, by index.
  - Neither changes the oil; the physics digest is unchanged.
- **Presentation:** `LaneView.spec(…, ghost_path, slag)` adds zones `mill` (`grooves`) and `slag` (`lumps`); `LeagueTheme.show_slag(lane_world, lumps)` lays the lumps on the Slag Heap's finish (`slag_x`, `slag_f`, `slag_count`). A score-log step with `cracked` is dressed as a Wood pin by `GlassPresentation`.
- **Content set `foundry_c41`:** the fixture League content/fixtures/foundry_c41_league.json and its registry foundry_c41_unlocks.json, on the production catalogue.

**E18-C42 (W20-5, Foundry's rule primitives, E17-L06):**
- **Direct hits** (frame v2, all optional):
  - per `direct`: on a roll's own effects the pins in that roll's `direct`; elsewhere the frame's (every roll's `direct`).
  - condition `all_direct` (boolean): at least one pin fell and every fallen pin is in its roll's `direct`; a roll that felled pins without a `direct` list fails it.
  - condition `felled_direct` (boolean; a pin's or its modification's `fallen` effects): the owner pin is in its roll's `direct`.
  - op `toppled_value` (a ball's, ball modification's or tactical card's `ball` effect; a whole 0–99, unscaled; structural): for the roll it is thrown with, when its conditions hold, each pin that roll knocked down that is not in its `direct` adds that percent of each `add_value` (its own, its modification's, a `copy_neighbour` copy's and their retriggers), rounded down per effect; the lowest of several applies. The event keeps `toppled_from` and `toppled_share`; it follows `dulled_from` and `faded_from` and comes before `blocked_from` (Blast Doors). A copy copies the neighbour's amount before it. A roll without `direct` topples nothing.
  - catalogue key `relays_direct: true` (a pin): `FrameBuilder.knockdown_order(log, fallen, direct_only, relays)` adds to `direct` a pin whose knockdown entry has `cause` `pin` and a `source_position` among `relays`, the spots of such pins on the frame's rack (one step: the pin it toppled, which relays in turn only if it is such a pin itself).
- **Cracking:**
  - op `crack` (a pin's or its modification's `fallen` effect; a whole 1–100, unscaled; deferred like `transform`, so never retriggered): the event, phase `after_bank`, reports the chance.
  - `RunInventory.apply_frame` draws `_draw_effect(100)` once for each `crack` event, in the resolver's order, after the transforms and before Brittle Rack; under `amount` the spot becomes `pin.wood` with no modification (`mod` "" and `mod_paid` 0), listed in `transformed` with `crack: true` and `lost` (the modification's id, or ""). The lab's line adds "and <modification> is lost", and the step is `cracked`.
  - catalogue key `uncrackable: true` (a pin): such a pin draws for neither `crack` nor Brittle Rack (`RunInventory.uncrackable(item_id)`).
- **Stored state:**
  - op `charge` (a pin's or its modification's `standing` effect; a whole 1–1,000,000, unscaled; deferred): `apply_frame` adds `amount` to the rack entry's `charge`, after every spot the frame knocked down has had its `charge` removed. `settle_match` removes every rack and reserve pin's `charge`. Entry key `charge` (whole, saved, present only above 0); `RunInventory.loadout().pin_charge` (spot → store, only when one is held); frame v2 pin key `charge` (whole, 0–1,000,000), set by `FrameBuilder` from it; per `charge` (a pin's own effects) counts it.
  - catalogue key `heat` (a ball, ball modification or tactical card; a whole 2–10, its overheat limit). `FrameBuilder` reads `loadout.heat` (the run's count before the frame): each roll thrown with a `heat` item (the ball or its extras) gets roll key `heat`, the count plus one, and `overheat: true` when that reaches the lowest such limit, which starts the count again at 0; a roll without one sets it to 0. `RunInventory.heat` follows the frame's rolls the same way (saved as `heat` when above 0; `loadout().heat` likewise). Per `heat` (a roll's own effects) counts the roll's `heat`; condition `overheat` (boolean) is the roll's own on a roll's effects, any roll's elsewhere.
- **Linked falls:** catalogue key `rivet: true` (a pin modification with `reach: "chosen_neighbour"`). For each link (`loadout.pin_mod_links`, by ascending spot) whose spot's modification has `rivet`, when exactly one of the two pins fell, `FrameBuilder` adds the other to the last roll's `fallen_positions`, the end of its `order` and its `riveted` (frame v2 roll key: distinct pins that fell that roll), until nothing changes (a chain). Never to `direct`. The resolver adds one event of phase `linked` (`spot`, `roll`) per riveted pin after the category; ScoreLog's step has phase `linked` and the pin. Under One and Done the last roll is roll 1, so a rivet can complete a strike.
- **Bank thresholds** (frame v2 context, optional): `match_banks` (the whole scores this match's earlier frames banked; the lab's `DivisionRun.match_points`, the simulator's own list), `match_kind` (`opener`, `feature`, `boss` or `practice`) and `floor_used` (boolean). `FrameRules.share_of(target, percent)` is the percent of the target rounded up (Pressure Gauge's needle at 20).
  - conditions `prev_bank_min` and `prev_bank_under` (1–100): the last of `match_banks` is at least, or under, that share of `match_target`; both fail with no earlier frame or no target.
  - per `bank_streak:P` (P 1–100): the frames at the end of `match_banks` that each banked at least the share; 0 with no target.
  - condition `match_kind` (a list of kinds): the context's kind is one of them.
  - op `bank_floor` (a Charm's `charm` effect; a whole 1–100, unscaled; structural): after the bank, when the match has a target and `floor_used` is not set, a frame whose score is under the highest floor a Charm holds (copy Charms included, a frozen Charm excluded) scores that share instead: one event of phase `floor` (`source`, `effect_index`, `percent`, `from`, `score`, `target`, and `copy_of`/`copy_slot` for a copy) and the result's `floored: true`. `RivalRules.bank` then judges the raised score. `apply_frame` sets `RunInventory.floor_used` (saved when true); `settle_match` clears it. ScoreLog's step for it has phase `bank` and the raised `score`. The result's `facts.prev_bank` is the last of `match_banks`, when there is one.
- **Lab and simulator:** `frame_context()` adds `match_banks`, `match_kind` (the current match's kind) and `floor_used`; `FrameBuilder` copies them when set. `tools/slice_strategies.gd` passes the same.
- **Catalogue v2 only:** a v1 catalogue may not use `relays_direct`, `uncrackable`, `rivet` or `heat`.

**E18-C43 (W20-6, Foundry's physics primitives, E17-L06):**
- **Item physics** (catalogue v2 `physics`, `ItemPhysics`; each key only when the item has it, so every other profile is unchanged):
  - a ball's `speed_scale` (0.5–1.5): the launch speed × it; `rack_mass` ({`per_heavy` 0–0.5, `all_wood` 0.5–1.5}): at the launch the ball's mass × (1 + `per_heavy` × the standing pins heavier than Wood: their material, their modification and `pin_mass_scale`), or × `all_wood` when every standing pin weighs what Wood does; `contact_burst` (a blast, below) at the first pin the ball touches; `split` ({`at` 1–15 m, `mass` 0.2–1.0, `angle` 0–20°}).
  - a pin's `burst` (a blast at it when it falls); a pin modification's `mass_scale` (its only physics key) multiplies its pin's (`ItemPhysics.pin(item, mod_item)`; `profiles(catalogue, rack_pins, pin_mods)`, where the lab passes the modifications that play under the rules, `RivalRules.frame_loadout`); a ball modification's `gutter_burst` (`roll_rules` gives it to the roll); a Charm's `chain_blast` (its only physics key, or `auto_hook` alone; {radius, impulse, `min` 2–10}; `ItemPhysics.charm_rules(charms, chain_used)`).
  - A blast is {`radius` 0.05–1 m, `impulse` 0.05–5 N·s}: every standing pin whose centre lies within `radius` of the blast's centre (horizontally) gets one horizontal central impulse of `impulse` away from it (straight back when on it); spots in ascending order.
- **LaneWorld rules** (optional): `gutter_burst`, `burst_spots` (spot → blast: that pin bursts as it falls, as a `burst` pin; the Powder Keg's named pin), `fall_burst_used` (the frame's falling-pin blast is spent: one a frame across every such pin) and `chain_blast`. The lab's `blast_rules()` sets `fall_burst_used` and leaves out `chain_blast` when the frame's earlier roll had that kind of blast; a frozen Charm brings none.
- **Blasts in a roll** (`LaneWorld._blasts`, each tick after the tracker's step): `contact` at `KnockdownTracker.first_ball_pin` (once a roll); `fall` at each pin as it falls, in knockdown order (once, unless spent); `chain` at the farthest (from that blast's centre) of the pins a blast has felled once it has felled `min` (once a roll); `gutter`, once the roll is a gutter ball, at the gutter's edge on the ball's side level with the standing pin nearest that edge, when the ball draws level with it or stops (once a roll; none with no pin standing).
- **Splitting:** where the ball's centre passes `split.at` (unless the roll is already a gutter ball or the ball is off the lane: then never), the ball turns `angle` degrees left and a duplicate as far right (velocity and spin rotated about the vertical), each `mass` × the thrown ball's mass; the halves never collide and keep every collision exception the ball had (phantom and phased pins). Both are the roll's ball: contacts from either are `ball`; the second half meets the lane as the first does (friction, the lane's push, the inlay, the Mirror Line, the Ghost Line's pull, the Rolling Mill, the Slag Heap). Only the first half's line is the Ghost Line's path, its target crossing and left side; only it rebounds or rides the rail. `final_state.ball_2` is its pose.
- **Knockdown log** (all optional, only when they happen): knockdown `cause` `blast` (`source_position` the pin at the centre, 0 for a point; `chain_depth` 1; it has `blast`), knockdown `blast` (1-based: the blast the pin fell to, directly or through the pins it moved: a `pin` knockdown inherits its source's); `blasts` ([{`kind` `contact`/`fall`/`chain`/`gutter`, `source_position`, `moved`}], in order; a pin blast names its pin and never moves it, a gutter blast names none); `mass` (the thrown ball's mass ÷ the House ball's: its profile, its modification and tactical card, `rack_mass`; 0.1–10, before any split); `split` (true). A gutter ball's pinfall is voided except knockdowns with a `blast`, which count, and `rack_after` respots every other racked pin where it stood.
- **Frame v2** (`FrameBuilder`): roll keys `mass` (from the log), `blasted` (`FrameBuilder.blasted(log, fallen)`: the counted pins with a `blast`, in knockdown order; it needs `blasts`), `blasts` (1–10) and `gutter` (true for a gutter ball); pin key `mass` (`ItemPhysics.pin(pin, mod).mass_scale`, only when not 1; 0.1–10).
- **Rules** (`FrameRules`): per `blasted` and `blasts` (a roll's own effects: that roll's; elsewhere the frame's); per `mass_above` / `mass_below` (whole tenths of the ball's mass above or below 1; a roll's own effects: its mass; elsewhere roll 1's); per `heavy_pins` / `light_pins` (the frame's pins whose `mass` is above or below 1); per `heavy_direct` (pins in a roll's `direct` whose `mass` is above 1, for rolls whose `mass` is above 1; own roll or the frame's); conditions `felled_blast` (a pin's or its modification's `fallen` effects: it is in a roll's `blasted`), `heavy_ball` (the `mass` a mass count reads is above 1), `heavy_pin` (a pin's or its modification's effects: its `mass` is above 1) and `gutter` (a roll's own effects: that roll; elsewhere any roll). `lose_mult` may scale per count (Mult never below 1); `multiply_mult` still may not.
- **The physics digest** is unchanged: none of this runs without such an item or rule.

**E18-C44 (DC-FO1, W20-7, Foundry's unlock spine, batch E17-D36):**
- **Seven items** on E18-C42's and E18-C43's primitives (batch E17-D36, `landed_in` E18-C44; the Splitter Ball moved from E17-D01's `definitions` to its `landed`): `ball.counterweight` (the Counterweight: physics `rack_mass` {`per_heavy` 0.05, `all_wood` 0.9}, no effects), `pin.tempered` (+25 Value when down, `uncrackable`, physics `mass_scale` 1.4), `pin.detonator` (`relays_direct`, no effects), `pin.boiler` (`charge` 40 while standing; +1 Value per `charge` when down), `charm.molten_core` (×2 Mult on a strike with `heavy_ball`, ×0.5 on a strike without), `ball.splitter` (physics `split` {`at` 4.572, `mass` 0.55, `angle` 1}, no effects) and `pin.crucible` (+15 Value per `blasted` when down). Shop weight 0 and unlock initial until W20-12 assigns their gates.
- **`ContentSet.PENDING["league.foundry"]`** lists them: every content set leaves them out but Foundry's own and its fixtures (League ids beginning `league.foundry`, such as `league.foundry_c41` and `league.foundry_c44`).
- **Content set `foundry_c44`:** the fixture League content/fixtures/foundry_c44_league.json (Gauge on House Oil, Foreman Kole on the Slag Heap, Glassjaw on the Rolling Mill, then the champion on the Slag Heap; its kit racks the Tempered Pin at 2, the Detonator at 3, the Crucible at 5 and the Boiler at 7 among six Ruby Pins, and deals the Counterweight and the Splitter Ball) and its registry foundry_c44_unlocks.json, on the production catalogue.
- **Card faces** (G2: each names the item's signature effect): `CardView.rule_summary` reads a ball's `split` ("Splits in two / At 15 ft"), a `rack_mass` ("Mass +5% / Per heavy pin"), a pin's `relays_direct` ("Ball's own hits / Pins it topples"), a store an item releases per `charge` ("Stores +40 Value / Per frame standing") and an `uncrackable` pin's fall ("Never cracks"); `SHORT` holds Molten Core's "Heavy-ball strike" and the Crucible Pin's "Per pin blasted". `CardView.NAME_LINE` (174 px at 20 px) is the full card's name banner; card_view_test measures every item's name against it, as it does the face lines.

**E18-C45 (DC-FO2, W20-8, Foundry's opening pool, batch E17-D37):**
- **Fourteen items** on E18-C42's and E18-C43's primitives (batch E17-D37, `landed_in` E18-C45; the Spark Ball moved from E17-D01's `definitions` to its `landed`, Lead Core and Lead Weight from E17-D04's): `ball.spark` (physics `contact_burst` {`radius` 0.35, `impulse` 0.9}), `ball.wrecking` (+20 Value per `direct`, `toppled_value` 50; physics `mass_scale` 1.6, `spin_response` 0.5), `ball_mod.lead_core` (physics `mass_scale` 1.2, `spin_response` 0.85; not on a Hammer Ball), `ball_mod.hot_iron` (+4 Mult per `heat` unless `overheat`; `heat` 4), `ball_mod.flux_coat` (physics `mill_hold`, `slag_hold`, `spin_response` 0.8), `ball_mod.shrapnel_coat` (−1 Mult unless `gutter`; physics `gutter_burst` {0.35, 0.9}), `pin_mod.lead_weight` (+15 Value when down; physics `mass_scale` 1.3; not on an Anchor Pin), `pin_mod.rivet` (`rivet`, `reach` `chosen_neighbour`, no effects), `pin_mod.hairline_crack` (+25 Value when down; `crack` 33), `pin_mod.heat_sink` (+20 Value when down with `felled_blast`), `charm.blast_radius` (+30 Value per `blasted`), `charm.dead_weight` (+2 Mult per `heavy_pins`, −1 per `light_pins`), `charm.clean_hit` (+3 Mult on `all_direct`) and `charm.safety_valve` (`bank_floor` 50; −1 Mult). Shop weight 0 and unlock initial; `ContentSet.PENDING["league.foundry"]` lists them with the spine's seven. Amounts as of W20-14 (at first: Wrecking +10, Hot Iron +2, Blast Radius +15, Dead Weight +1, the valve 20).
- **Physics `mill_hold` and `slag_hold`** (a ball modification's, `true` only; the catalogue contract refuses either on another category or with another value): `ItemPhysics.roll_rules` passes them to the roll's rules, where LaneWorld reads them (E18-C41): the ball hops the Rolling Mill's grooves whatever its spin, and rolls over the Slag Heap's lumps. The simulator's straight-ball scales for both lanes skip a ball wearing the Flux Coat.
- **Content set `foundry_c45`:** the fixture League content/fixtures/foundry_c45_league.json (Division 1: the Rolling Mill, the Slag Heap, then Foreman Kole on the Slag Heap; Division 2: House Oil, then Gauge; three frames a match; its kit racks Wood Pins with an Oak Pin at 8 and deals two Spark Balls and two Wrecking Balls) and its registry foundry_c45_unlocks.json, on the production catalogue.
- **Card faces** (G2): `CardView.rule_summary` reads a `contact_burst` ("Bursts on impact / First pin it hits"), a `gutter_burst` ("Gutter blast / When it drops in"), the holds ("Rides the steel / Grooves and slag"), a `rivet` ("Riveted pair / One falls, both fall") and a `bank_floor` ("Saves a frame / Once a match"); `SHORT` holds the Wrecking Ball's, Hot Iron's, Lead Weight's, Hairline Crack's, the Heat Sink's, Blast Radius's, Dead Weight's and Clean Hit's second lines.
- **Rules text:** `ScoreLog.item_text` writes a Mult loss as "−N Mult", then its scaling and condition, then ", never below 1" (it read "−N Mult, never below 1," before them); the holds read "its ball hops the Rolling Mill's grooves, whatever its spin" and "its ball rolls over the Slag Heap's lumps".
- **The lab:** a crack that leaves a Wood Pin Wood logs "Wood Pin at 4 cracked: Hairline Crack is lost."; a Rivet's neighbour pick asks for "the neighbour to rivet it to", shows "Rivet holds the 3-pin to the 6-pin / When either falls, the other falls too" with the verb Rivet, and the purchase reads "Bought Rivet: it holds the 6-pin and the 3-pin together." (Spread's wording is unchanged).

**E18-C46 (DC-FO3, W20-9, the rest of Foundry's initial items, batch E17-D38):**
- **Six items** (batch E17-D38, `landed_in` E18-C46): the tactical cards `consumable.powder_keg` (uncommon $5), `consumable.quench` (common $4), `consumable.hard_hat` (uncommon $5; +10 Value per `direct`, trigger `ball`, scope `roll`) and `consumable.blowdown` (common $3), two owned, one charge, consumed; the shop upgrades `shop_upgrade.smelter` and `shop_upgrade.pattern_shop` (uncommon $6, one owned, kept). Shop weight 0 and unlock initial; `ContentSet.PENDING["league.foundry"]` lists them with the spine's seven and the opening pool's fourteen; content/catalogue/homes.json homes them in Foundry.
- **Tactics** `keg`, `quench`, `brace`, `blowdown` (`Tactics.KINDS`): a frame action `{kind: "keg", position, pin}` before roll 1 (once a frame); `quench` (once a match, only when `Tactics.can_crack` is true under the rules in force); `{kind: "brace", roll: 2}` before roll 2 (once a roll); `blowdown` in a match with `min_bank`, once a frame, not under a waiver, paying `Tactics.BLOWDOWN_COST` (2) as it is played (`RunInventory` ledger kind `tactic`, in `SPEND`). `Tactics.active_rules` drops `min_bank` for a frame with a Blowdown.
- **FrameRules context `keg`** (an integer rack spot 1..10; refused otherwise): that pin's Value events, and its modification's, add 0 and keep `keg_from`; a copy (`added`) of them sees the full amount. `FrameBuilder` copies it from the frame context. `ScoreLog` writes " (Powder Keg: N lost in the burst)".
- **LaneWorld rules:** `burst_spots` may name the keg's spot with `Tactics.KEG_BURST` ({`radius` 0.3, `impulse` 0.6}, the Fuse Pin's); `braced` (`true` only): every standing pin is frozen at the launch, let go when the ball or its half is within a step of it (`_unbrace`), kept from every pin in motion by collision exceptions until the ball has touched it, frozen again if the ball passes it by and it is at rest, and skipped by every blast; only ball contacts count for it. The knockdown log adds `braced: true` (knockdown_log.schema.json); a roll without the rule is unchanged (physics digest 75d1a3c0).
- **`RunInventory.apply_frame(…, quenched)`:** no transform into Wood, no `crack` event and no Brittle Rack draw. ThrowLab keeps `match_quenched` (reset with each match) and `AttemptSnapshot` saves it, optional.
- **Upgrades `smelt` and `cast`** (`Upgrades.KINDS`; `Upgrades.CAST_DISCOUNT` 1). As of W20-14 (G17); at first the Smelter took two items of one category and rarity, and a copy cost $2 over its price.
  - `Shop.meltable(run)` lists refs (`rack:N`, `charm:N`, `card:ID`, `mod-card:ID`, `mod-rack:N`, as the shop's placements name them) in a worked category with a price and something a rarity up to pour (never an epic), never a Wood Pin, the House Ball or a ball card wearing a modification. `Shop.smelt_pool(run, ref, most)` is that pool: the items of its category one rarity up that the shop could offer once it is gone and that can stand in its place.
  - `Shop.smelt(ref, run)` removes the item (ledger kind `melt`, amount 0) and puts one of its pool, drawn by pool weight on the shop's stream, in its place; it returns {`errors`, `item_id`, `melted`: the id lost}.
  - `Shop.castable(run)` lists the run's own items with a price, room under `limits.max_owned` and a place; `Shop.cast_price` is the shop's price (a Clearance Tag counts) less $1, never under $1; `Shop.cast(id, target, run)` pays and places a copy.
  - Each once a visit: the shop saves the visits as `smelted` and `cast` (only when worked).
- **Content set `foundry_c46`:** the fixture League content/fixtures/foundry_c46_league.json (one Division of three matches, three frames each: House Oil, House Oil, then Gauge; its kit racks Wood Pins with a Ruby Pin at 6 and a Glass Pin at 10 and deals two Hook and two Hammer Balls) and its registry foundry_c46_unlocks.json, on the production catalogue.
- **Card faces** (`CardView.SHORT`), the tactical markers (`TacticalArt`) and the shop's workshop row (`ShopPanel.smelt_button`, `cast_button`, clipped with an ellipsis) as handoffs/E18-C46.md lists them.
- **tools/slice_strategies.gd:** arms `smart_smelter`, `smart_pattern`, their `_free` and `_d2` variants and the yardsticks `smart_clearance_d2`, `smart_punch_d2` (strategy keys `upgrade`, `upgrade_free`, `upgrade_division`; `--upgrade-price=N`); the summary's `workshop_per_run`. Strategies without `upgrade` are unchanged.

**E18-C47 (DC-FO4, W20-10, Foundry's mastery goals and items, batch E17-D39):**
- **Nine items** (batch E17-D39, `landed_in` E18-C47; the Fuse Pin moved from E17-D01's `definitions` to its `landed`, which leaves E17-D01 with none): `ball.cannonball` (×1.5 Mult on a strike, trigger `ball`; physics `mass_scale` 2, `spin_response` 0, `speed_scale` 0.85; two owned, from Division 2), `pin.fuse` (+10 Value when down; physics `burst` {0.3, 0.6}), `charm.momentum` (+40 Value per `mass_above`; −20 Value per `mass_below`, op `lose_value`), `charm.heavy_duty` (+15 Value per `heavy_direct`), `charm.chain_reaction` (physics `chain_blast` {0.35, 0.9, `min` 3}), `charm.powder_room` (+1 Mult per `powder`, `per_max` 10), `charm.redline` (×1.5 Mult on `prev_bank_min` 50, ×0.5 on `prev_bank_under` 20), `charm.pressure_cooker` (+1 Mult per `bank_streak:20`, `per_max` 8) and `charm.overtime_shift` (+2 Mult on `match_kind` [boss], −1 on [opener, feature, practice]). Shop weight 0 and unlock initial; `ContentSet.PENDING["league.foundry"]` lists them with the other twenty-seven; content/catalogue/homes.json homes them in Foundry.
- **Op `lose_value`** (a V2 op; the catalogue contract allows it only on a Charm's `charm` effect, with a positive amount; it may scale per count): takes its amount off the frame's Value, never below 0 (and never raises it). `ScoreLog` writes "−N Value", then its scaling, then ", never below 0", and a step "Momentum −20 Value (never below 0) (1 × −20 per …)"; a `lose_mult` count reads "−" the same way.
- **The run's blast store:** `RunInventory.powder` (0..`FrameRules.POWDER_MAX`, 10), updated by `apply_frame` for every run with `FrameRules.powder_after(before, blasts)` (the frame's blasts over both rolls: each adds one, at most 10; a frame without one takes one away, never below 0); in `loadout()` and the save (`powder`, additive, only when above 0; loaded clamped to 0..10). `FrameBuilder` copies the loadout's `powder` into the frame context; **FrameRules context `powder`** (an integer 0..10; refused otherwise) and **per `powder`** (the store after this frame: `powder_after(context.powder, the frame's blasts)`). `ScoreLog` reads " per blast in the run's store", and the item's text adds "Each blast adds one to the store, and a frame without one takes one away".
- **Metrics** `heavy_strikes`, `blast_pins`, `pressure_frames` (`CareerProfile.COUNTED`; `UnlockGraph.METRICS`, Career or attempt): `frame_stats` counts a strike whose first report's log `mass` is above 1; the counted pins with a `blast` knockdown (FrameBuilder's `blasted`); and a frame with the rack's `pressure` (a `min_bank` rule in force after tactics) whose `banked` × 2 is at least its `target` (0 in practice). ThrowLab passes `pressure`, `banked` and `target`.
- **Mastery goals** (E17-D39's `mastery_goals`, bound at W20-12): `mastery.heavy_hitter` (`heavy_strikes` 15, Career), `mastery.demolition` (`blast_pins` 30, Career), `mastery.under_pressure` (`pressure_frames` 3, one run), each opening `gate.mastery_<name>`.
- **Content set `foundry_c47`:** the fixture League content/fixtures/foundry_c47_league.json (one Division of three matches, three frames each, on House Oil: the opener, the feature, then Gauge; its kit racks Wood Pins with Oak Pins at 1 and 3 and Fuse Pins at 4 and 7 and deals two Cannonballs, a Spark Ball and a Gold Ball) and its registry foundry_c47_unlocks.json, on the production catalogue.
- **Rules text:** a `spin_response` of 0 reads "No hook at all". **Card faces** (`CardView.SHORT`) as handoffs/E18-C47.md lists them.

**E18-C48 (NATURE-2, W21-2, honey, regrowth and vines; no catalogue item yet):**
- **Item keys:** `honeys` (a pin or a ball; the Value each pin it honeys pays, 0 sticks only) and `regrows` (`true`, a pin). **Physics** `honey_reach` (a ball modification's, metres) and `honey_off` (`true`, a tactical card's). All need catalogue v2.
- **`Regrowth.between(loadout, item_of, report, more = {}, draw)`** (src/rules/regrowth.gd): after roll 1, {`honey`: {spot: Value}, `regrown`: [spots]}, each only when there is any; {} after a strike. `more` is what rules and Charms add: `honey` ([Value per source]) and `regrow` (how many more fallen pins, drawn with `draw(n)`).
- **`ThrowLab.frame_leave`** holds it for the frame; the checkpoint keeps it (`frame_leave`, optional, additive). `LaneWorld.regrow(rack, spots)` puts the regrown pins on the rack.
- **LaneWorld rules:** `sticky` ([spots], held until the ball's line passes within `honey_reach`, 0.08 by default, of the centre), `honey_reach`, `honey_off`, `vines` ([[spot, spot]]). `honeyed(position)` says whether honey still holds a pin.
- **Knockdown log:** cause and reason `vine` (its `source_position` the pin it was tied to, `chain_depth` at least 1); optional `honeyed` ([spots] honey held as the roll began).
- **FrameBuilder context** `honey` and `regrown`, as `frame_leave` has them. Frame: pin `honey` (0..`FrameRules.HONEY_MAX`), roll `vined`, and roll 2's `regrown`. Only a regrown pin may fall twice.
- **FrameRules:** condition and per `honeyed` and `regrown`; `standing_after(rolls)` is what stands at the frame's end. **Use it, never "ten less the pins that fell".** Events: phase `linked` with `kind` `vined` or `regrown` (a Rivet's has no `kind`); `regrown: true` on a second fall's own.
- **Tactics:** the frame action {`kind`: `tangle`, `item_id`, `roll`, `spots`: [a, b]} and `Tactics.vines(actions, reports)`, the ties still holding.

**E18-C49 (NATURE-4, W21-8, Nature's rivals and lanes; live with W21-15):**
- **Rule kinds** (`RivalRules.KINDS`): `rack_shift` (Migration), `regrow` (Overgrowth), `sticky_leave` (Honeytrap), `sleep_top_charm` (Hibernation). `between_rolls(rules)` is what they add to `Regrowth.between`, whose result gains `drawn` (the spots a rule grew back). `honey(rules, held)` is the honey in force: a waived Honeytrap's is dropped.
- **`RunInventory.shift_rack()`** moves every rack pin one spot along; `restore_rack()` puts the player's order back at the match's end. `shifted` (0..9) is saved, optional and additive. **Between them the rack is not the player's own order.**
- **Frame:** a Charm's `asleep` (optional boolean, v2): it does nothing but holds its slot and can be copied. The loadout carries it as `charm_asleep`; `ThrowLab.frame_loadout()` is the loadout as the frame plays it, `working_charms()` those that act on the lane.
- **LaneSpec:** `thorn_clumps(seed)` ([{`x`, `f`, `r`}]), `wind_at(seed, seconds)` (m/s², + to the bowler's right), `wind_strength` (0..1), `moss_offset(strips, f, x)`. All deterministic.
- **LaneWorld inputs**, set before the launch: `thorns`, `wind`, `moss` (earlier rolls' `moss_path`). Lane rules `thorn_hold` and `moss_hold` leave a ball alone; `oil_hold` covers all three lanes. **Report**, each on its own lane only: `thorn_hits`, `wind`, `moss_path` (a sample a foot from 10 to 45 ft), `moss_run` (m).
- **Save:** lab `moss` and `match_asleep`, and `pending.wind` beside the launch, all optional and additive.
- **`LaneView.spec`** takes a last argument `nature` {`thorns`, `moss`}. `MatchPanels.vane_at(layout, columns)` places the wind gauge.
- **Content set `nature_c49`:** a fixture League of three short Divisions.

**E18-C50 (NATURE-5, W21-9, seasons and Nature's item rules; the items come in W21-10 to W21-13):**
- **Seasons** (src/rules/seasons.gd): `Seasons.at(match_index, frame, shift)`, from the schedule, never from the frames thrown. `RunInventory.season(match_frame)`; `turn_season()` moves the year on (`season_shift` 0..3, saved).
- **Item keys:** `returns` (ball), `wanders` (pin), `grafts` and `evergreen` (pin_mod; a graft needs `reach: chosen_neighbour`), `keeps_honey` (Charm, 1..100), `regrows` also on a Charm. Physics: `strike_mass` {`per`, `max`} (ball), `thorn_hold` and `moss_hold` (ball_mod).
- **Effects:** conditions `season` ([names]), `growth_min`, `nth_fall` and `chance` (a pin's fallen effects); per `years` (ball), `rooted` (pin_mod), `spot` (pin), `toppled_rising`; `per_step` on a ×1 Mult with a `per`; op `bank_share` (a Charm's).
- **Frame:** context `season` and `harvest`; pin `season`, `luck` ([0..99], one a fall), `rooted`, `also` ([pin ids]); roll `years`. **Luck is a fact:** `RunInventory.draw_luck` draws it as the roll ends; FrameRules never rolls. Event phase `share`, after the bank and before a floor; result `share`; `evergreen: true` on an effect judged in its pin's own season.
- **After a frame banks** the game calls `settle_pins(rolls, honey, keeps)`, `store_harvest(season, banked)`, `card_struck(uid)` and `CardDeck.recall(uid)`, and `wander()` before the next rack (after Migration's shift, or after `restore_rack()`). `spot_before(position, by)` is where the next rack's pins stand now.
- **Regrowth:** `more` takes `charm_regrow` and `kept`; the result carries `kept`. `drawn` lists only a rule's pins. `charms(items)` reads the working Charms; `replant(leave, position)`.
- **Tactics:** frame actions `replant` {`position`} and `turn_season` {`season`}; `replant_options(reports, leave, rack)`. **Shop:** `keep(index, inventory)` and `keep_blocked`; a kept offer has `kept` and `waited`, and holds its slot.
- **Save,** all optional and additive: entries' `rooted`, `root_spot`, `honey`, `strikes`, `age`; run `season_shift` and `harvest`; lab `frame_cards`, `frame_luck` and `frame_leave.kept`; deck `returned`.

**E18-C51 (DC-NA1, W21-10, Nature's earned items):**
- **Batch E17-D41:** `ball.hive`, `ball.heartwood`, `pin.goose`, `pin.mushroom`, `charm.winter_store`, `charm.wildwood`, on E18-C48's and E18-C50's rules; no new rule. Home League `nature`, shop weight 0.
- **`ContentSet.PENDING["league.nature"]`** lists them until W21-15; each design block names its gate. A pending League's balls need no look on the lane yet (tests/ball_look_test.gd).
- **Content set `nature_c51`:** a fixture League of one Division whose kit holds the two pins and the two balls.
- **Score log:** condition `regrown: false` reads "first fall".

**E18-C52 (DC-NA2, W21-11, Nature's opening pool):**
- **Batches E17-D42 and E17-D43:** `ball.acorn`, `ball.homing`, `pin.honeycomb`, `pin.orchard`, `pin.clover`, `ball_mod.moss_wrap`, `ball_mod.beeswax`, `ball_mod.harvest_edge`; `pin_mod.graft`, `pin_mod.honey_jar`, `pin_mod.ivy`, `charm.almanac`, `charm.busy_bees`, `charm.food_chain`, `charm.second_crop`, `charm.late_bloomer`, on E18-C48's and E18-C50's rules; no new rule. Home League `nature`, unlock initial, shop weight 0, pending with W21-10's six.
- **Content set `nature_c52`:** a fixture League of one Division (House Oil, Thorns, Briar on the Moss) whose kit holds the three pins and the two balls.
- **`throw_lab._link_said(mod_id, position, to)`:** what a linked modification does, for the shop's line and the Pins view (Spread, Rivet, Graft).
- **tools/slice_strategies.gd `_nature_scale`** takes the thrown card's modification: `thorn_hold` and `moss_hold` leave the odds as on House Oil.

**E18-C53 (DC-NA3, W21-12, Nature's tactical cards and the Greenhouse):**
- **Batch E17-D44:** `consumable.smoker`, `consumable.leap_year`, `consumable.replant`, `consumable.tanglevine`, `shop_upgrade.greenhouse`, on E18-C48's and E18-C50's rules. Home League `nature`, unlock initial, shop weight 0, pending with W21-10's and W21-11's.
- **`Tactics.KINDS`:** `consumable.replant` → `replant` {position}, `consumable.leap_year` → `turn_season` {season}, `consumable.tanglevine` → `tangle` {spots: [a, b]}. `Tactics.blocked`'s `at` gains `reports` and `leave`.
- **`Tactics.vines(actions, reports)`:** a tie is spent by a fall in the rolls thrown **since it was made** (the action's `roll`), so a pin that grew back can be tied before roll 2. It counted every roll before.
- **`Tactics.tangle_options(rack, actions, reports)`:** [{position, to}], any two standing pins not already tied to each other.
- **`Tactics.armed_blocked(item, sticky)`:** why a card thrown with a ball cannot be armed now: one with `honey_off` waits for a honeyed standing pin.
- **`Seasons.after(season)`**; **`RunInventory.reads_season()`** is also true while a season card is owned.
- **`ShopPanel.offer_kept(index)`** and `keep_button`: an offer's data carries `keep` ("Keep", "Let Go" or ""); a kept offer's `status` is KEPT.
- **Content set `nature_c53`:** a fixture League of one Division (House Oil twice, Queenie on the Moss).

**E18-C54 (DC-NA4, W21-13, Nature's mastery goals and items):**
- **Batch E17-D45:** `pin.cicada`, `pin_mod.evergreen`, `charm.queen_bee`, `charm.compost`, on E18-C50's rules, pending as W21-10's to W21-12's; and `mastery_goals` `mastery.beekeeper`, `mastery.second_growth`, `mastery.four_seasons`, each with its own gate, bound by W21-15.
- **Metrics:** `honeyed_pins` and `regrown_pins` (career, attempt) and `season_strikes` (attempt: the different seasons struck in, `tally.seasons`, optional and additive).
- **A resolved frame's `facts`** may carry `honeyed` and `regrown`, the counts per `honeyed` and per `regrown` use, each only above 0. `CareerProfile.frame_stats`' `rack` takes `honeyed`, `regrown` and `season`.
- **`CareerProfile.follows(career, objectives, metric)`:** a followed goal, not yet complete, counts it. `ThrowLab.season_shown()` is also true while one counts `season_strikes`.
- **`ScoreLog.item_text`** leaves out the growth of an item whose effect asks for `nth_fall`: it is that count.
- **Content set `nature_c54`:** a fixture League of one Division whose registry also binds the three goals; run_tests.gd checks that this is all it adds to production's.

**E22-L03 (the Salvage League live):**
- **Content set `salvage`:** content/leagues/salvage.json on the production catalogue and registry (`league.salvage`, open from the start, third on the board).
- **`ContentSet.PENDING` is empty.** A later League lists its items there until it is live. Once unlocked, a League's items join every League's shop (owner, 2026-11-30).
- **The League theme manifest's `lanes`** may name finishes for any lane condition. Salvage's are ShaderMaterials of assets/leagues/salvage/lane.gdshader, with `finish` 0 (House Oil), 1 (Grit) or 2 (Warped Boards), drawn over the zones LaneSpec uses.
- **`LiveDressing.league_room`:** true in a lab wearing a League theme, where E11's fallback mural is not built.
- **Landed batch entries** may name an `E22-Lxx` integration as `landed_in` (the Salvage Kit, landed by E22-L03).

**E22-L04 (the Royal League live):**
- **Content set `royal`:** content/leagues/royal.json on the production catalogue and registry (`league.royal`, fourth on the board, `access: ["gate.house_champion"]`; its title is `gate.royal_champion`). Now (LEAGUE-ACCESS, 2026-12-22): `access` the House, Neon and Salvage titles with `access_count` 1, and `access_reach` `{leagues: [league.house, league.neon, league.salvage], division: 8, count: 2}`. `ContentSet.PENDING` is empty again.
- **The Royal and Court Kits** landed from E17-D24 (`landed_in` E22-L04); `kit.court` is a championship item on `gate.royal_champion`.
- **`Bootstrap.kit_lock(graph, gate)`** (KIT-FIX): a locked kit's label. A League's championship gate reads "win the <League> title"; any other gate "needs <gate name>".
- **League sign style 3** (`royal`) in assets/leagues/league_sign.gd and .gdshader.
- **The League theme manifest** may list `assets["trophy.<league>"]` (Royal's does).
- **tools/slice_strategies.gd** takes `--content=royal` (ROYAL_STRATEGIES, ROYAL_MODEL, ROYAL_GATES); `qa.py balance` checks House, Neon, Salvage and Royal.

**E22-L05 (the Spectral League live, W19-11):**
- **Content set `spectral`:** content/leagues/spectral.json on the production catalogue and registry (`league.spectral`, fifth on the board; `access` the four earlier titles with `access_count` 2 (LEAGUE-ACCESS, 2026-12-22; 3 before); its title is `gate.spectral_champion`). `ContentSet.LEAGUES` adds it; `ContentSet.PENDING` is empty; `Bootstrap.PENDING_LEAGUES` holds only the Foundry League.
- **Gates:** `gate.hush_cleared`, `gate.winter_widow_cleared`, `gate.wisp_cleared`, `gate.spectral_champion_cleared`, `gate.spectral_champion`, and the three mastery gates (`gate.mastery_echo_chamber`, `gate.mastery_unbroken_silence`, `gate.mastery_last_light`) with their goals. Every fixture registry mirrors them (lab excepted).
- **The Spectral and Séance Kits** landed from E17-D29 (`landed_in` E22-L05); `kit.seance` is a championship item on `gate.spectral_champion`. W19-12 (owner, 2026-12-14): the Spectral Kit is ten Wood pins, two Wraith, two Hook and two Spare Balls and $6; the Séance Kit is Frost Pins at 2 and 3, two Revenant and two Wraith Balls and $6.
- **League sign style 4** (`spectral`) in assets/leagues/league_sign.gd and .gdshader.
- **`LeagueTheme.FIXTURE_THEMES`** maps `league.spectral_c34` to `league.spectral`.
- **assets/items/spectral/spectral_identity.gdshader:** `identity` 0 Frost Pin, 1 Phantom Pin, 2 Bell Pin, 3 Revenant Ball, 4 Spectre Ball.
- **tools/slice_strategies.gd** takes `--content=spectral` (SPECTRAL_STRATEGIES, SPECTRAL_MODEL, SPECTRAL_GATES); `_pinfall` takes the Ghost Line's last first roll (`ghost`: 1, -1 or 0). `qa.py balance` checks all five live Leagues; content/balance/E24a.json's `leagues` lists `league.spectral`.

**E22-L06 (the Foundry League live, W20-12):**
- **Content set `foundry`:** content/leagues/foundry.json on the production catalogue and registry (`league.foundry`, sixth on the board; `access` the five earlier titles with `access_count` 3, LEAGUE-ACCESS; its title is `gate.foundry_champion`). `ContentSet.LEAGUES` adds it; `ContentSet.PENDING` is empty; `Bootstrap.PENDING_LEAGUES` holds only the Nature League.
- **Gates:** `gate.gauge_cleared`, `gate.iron_mae_cleared`, `gate.glassjaw_cleared`, `gate.foreman_kole_cleared`, `gate.foundry_champion_cleared`, `gate.foundry_champion`, and the three mastery gates (`gate.mastery_heavy_hitter`, `gate.mastery_demolition`, `gate.mastery_under_pressure`) with their goals. Every fixture registry mirrors them (lab excepted).
- **Items:** all 36 at shop weight 1; the seven rival and title rewards and the nine mastery items on their gates; `content/catalogue/homes.json` homes `kit.foundry` and `kit.forge` in Foundry.
- **The Foundry and Forge Kits** landed from E17-D35 (`landed_in` E22-L06); `kit.forge` is a championship item on `gate.foundry_champion`. Loadouts since W20-14 (the owner's picks; handoffs/KIT-FO.md): Foundry, Iron Pins at 7 and 10, two Wrecking, two Hammer and two Spark Balls, $6; Forge, Tempered Pins at 2 and 3, two Counterweights and two Wrecking Balls, $6.
- **`Puzzles.validate(data, catalogue, pending = ContentSet.PENDING)`:** the pending items a pattern may not use are an argument (puzzles_test passes its own).
- **League sign style 5** (`foundry`) in assets/leagues/league_sign.gd and .gdshader.
- **`LeagueTheme.FIXTURE_THEMES`** maps `league.foundry_c41` to `league.foundry`.
- **assets/items/foundry/foundry_identity.gdshader:** `identity` 0 Tempered Pin, 1 Detonator Pin, 2 Boiler Pin, 3 Crucible Pin, 4 Counterweight, 5 Wrecking Ball, 6 Cannonball (W20-15). A ball's look never paints finger holes: the lane's ball has its own (`lane_dressing.gd`). Hot Iron's in-play slot is a scene, `in_play.ball_mod.hot_iron.tscn`, laid over whichever ball carries it.
- **tools/slice_strategies.gd** takes `--content=foundry` (FOUNDRY_STRATEGIES, FOUNDRY_THEME, FOUNDRY_GATES; the builds `foundry_heavy`, `foundry_blast`, `foundry_pressure` and the theme buyer `foundry_first`). Its report carries `knockdown_log.mass` (`_thrown_mass`) and the roll's `blasts` (`_bursts`: the Spark Ball's contact burst, each falling Fuse Pin), omitted when empty as the contract asks. FOUNDRY_MODEL, measured (handoffs/E22-L06.md): `blast_third` 0.7 (2.7 direct hits a strike), `heavy_set_by_mass` [[1.0, 0.15], [1.15, 0.65], [1.35, 0.94]] (interpolated, held beyond), and on the Rolling Mill and the Slag Heap every strategy but the random buyer hooks, at the ball's effective spin (spin × `spin_response`). `qa.py balance` checks all six live Leagues; content/balance/E24a.json's `leagues` lists `league.foundry` and `builds.strategies.foundry` its five builds (not in `enforce`). Its Division measures (`D1`, `D2`, `D3`) count each seed's `matches_won_by_seed` (3n matches won clears Division n), not the sum of `matches_won_distribution`'s shares, which the report rounds to 0.001.

**STAGES (what stands beside the lane):**
- **`src/presentation/alley_sides.gd`** dresses the shoulders of the Leagues in `LEAGUES` (Royal, Spectral, Foundry, Nature); `alley_interior.gd` keeps the hall's shape, and the House's, Neon's and Salvage's shoulders. `dress(alley)` adds pieces through the alley's `_box` and `_slab`, `floor_look(league, room)` is [floor style, five colours], `palette(league, room)` the pieces' colours; room 9 is the Championship. Cosmetic: no collision, nothing over the lane or its gutters, and no two rooms or Leagues alike (lane_sides_test).

**E22-L07 (the Nature League live, W21-15):**
- **Content set `nature`:** content/leagues/nature.json on the production catalogue and registry (`league.nature`, seventh and last on the board; `access` the six earlier titles with `access_count` 4; its title is `gate.nature_champion`). `ContentSet.LEAGUES` adds it; `ContentSet.PENDING` and `Bootstrap.PENDING_LEAGUES` are empty.
- **Gates:** `gate.wren_cleared`, `gate.briar_cleared`, `gate.queenie_cleared`, `gate.burl_cleared`, `gate.nature_champion_cleared`, `gate.nature_champion`, and the three mastery gates (`gate.mastery_beekeeper`, `gate.mastery_second_growth`, `gate.mastery_four_seasons`) with their goals. Every fixture registry mirrors them (lab excepted). They, the League and both kits are at the ends of `RunCode.GATES`, `LEAGUES` and `KITS`, and in server/scores.mjs.
- **Items:** all 31 at shop weight 1 from Division 1; 21 initial, six on the rivals and the title, four on the goals. `kit.meadow` (initial) and `kit.grove` (`gate.nature_champion`) hold the owner's loadouts of W21-16 (handoffs/W21-16.md).
- **src/presentation/nature_growth.gd** (`NatureGrowth`, a child of the motion director): draws honey, vines and new growth on the lane's pins from `LaneWorld.honeyed`, the roll's `vines` rule and `frame_leave.regrown`. Read only; no collision; still.
- **`CardInspector.fallback_for(item_id, index)`** gives the fixture picture only to a card the catalogue does not know. A catalogue item without card art says "Art to come" in the hand and the inspector, as in the shop.
- **Pages follow the phone:** the Pins view (`_on_turned`), the shop's offer, sell and choice sheets and a tactical card's sheet are laid out again on a size change, keeping the pin picked and the question asked (JTURN). Sideways, an offer too tall for the screen puts its words beside the card.
- **League sign style 6** (`nature`) in assets/leagues/league_sign.gd and .gdshader. `LeagueTheme.FIXTURE_THEMES` maps `league.nature_c49` to `league.nature`.
- **assets/items/nature/nature_identity.gdshader:** `identity` 0 Goose Pin, 1 Mushroom Pin, 2 Hive Ball, 3 Heartwood Ball, 4 Acorn Ball, 5 Homing Ball, 6 Honeycomb Pin, 7 Orchard Pin, 8 Clover Pin, 9 Cicada Pin.
- **tools/slice_strategies.gd** takes `--content=nature` (NATURE_STRATEGIES, NATURE_THEME, NATURE_GATES; the builds `nature_beekeeper`, `nature_harvest`, `nature_second_growth` and the theme buyer `nature_first`). `opens(set_id)` is the simulated shop's `open_leagues` (G21): House, Neon and Salvage, and each later League up to the one played. `qa.py balance` checks all seven Leagues; `builds.strategies.nature` is reported, not in `enforce`, until W21-16.
- **`WEB_PCK_BUDGET_MB`** is 55 (was 50).

**E24a (balance data):**
- **content/balance/E24a.json:** the balance version.
  - `targets`: [[opener, feature, boss], …] for each of eight Divisions, the curve for every League it lists.
  - `high_stakes` (W20-13): [{`division`, `pay`, `targets`: {league id: points}}, …], High Stakes in each League's Divisions 3 and 6.
  - `previous_targets` and `prices` ({item: [before, after]}): the history.
  - `budgets`: the intended difficulty that `qa.py balance` checks.
- **tools/apply_balance.py** writes the curve and High Stakes into the League specs; `--check` and league_spec_test refuse a League that differs. Prices live in content/catalogue.json.
- **tools/slice_strategies.gd** takes:
  - `--profile=novice|average|accurate`;
  - `--only=` (a list of strategies);
  - `--targets=` (a curve file, for searches).
  - Its strategies include `smart` (values offers by real frames) and `saver` (keeps $15 for interest).

**UI-86 (rack editing in the shop):**
- **`RunInventory.swap_pins(a, b)`** takes rack spots 1–10 and reserve slots 1…N only; any other place is refused, and swapping a place with itself changes nothing.
- A rack spot is never left empty: a pin moved to an empty reserve leaves a Wood Pin in its spot (PIN-KEEP). A plain Wood moved to an empty reserve is refused, and one swapped off the rack is not kept.
- A modification moves with its pin. A Spread's link (`mod_links`) follows its pin to a rack spot that still borders the linked neighbour. Otherwise it drops, as with `refit`, and the next shop asks again. A pin sent to the reserves takes no link.
- The Repair Bench's spot stays where it is.
- **`PinsView.open(rack, reserves, hint, managing)`:** with `managing`, Move and Sell show. The view emits `swap_requested(from_tile, to_tile)` (deferred) and `sell_requested(tile)`; the lab applies them and saves.
- **The shop's view** carries `message_serial`. Each new notice is toasted once, even when its words repeat. `ShopPanel.toast(text, alert, icon)` shows one directly.

**ASTRA-ENDLESS (Endless Tour, ported from Astra's branch):**
- **Save kind `endless`** (`SaveStore.KINDS`, schema version 1): one Tour in progress, beside `attempt` and `career`, validated on load by `EndlessRun.valid_save` (the card regenerated from its seed and previous draw must match: League, targets, rules, lane, bags, base, grade). Export Player Data carries it; importing a file without one clears it; Reset Player Data clears it.
- **Scaled High Stakes** (TOUR-SCALE; `content/endless/endless.json` `high_stakes`): a card carries `recent` (the last twelve banked frames, each per mille of `EndlessRun.worth` when bowled, at most 5000), `share` (the usual frame, `EndlessRun.usual`: the middle two-frame average, filled in from `start` until twelve frames, falling at most a tenth a leg) and `previous.recent` / `previous.share`, the draw's inputs. A High Stakes card adds `worth` (a strike under its Checkpoint's scoring rules). No screen shows any of them, nor `source` for High Stakes. `offers(old, strength, rated)` takes `rated(rules, card) -> int` for `worth`. All are absent in saves from before it: no history is a share of 0, which asks for `first` (a quarter more), so those saves load unchanged.
- **Career key `endless`** (optional within schema 2): best leg, half points, highest cleared target, best frame, Leagues visited, medal, per kit; and `seen`, the Endless-only rules met (the glossary lists them).
- **Match kind `checkpoint`** (`FrameRules.MATCH_KINDS`): a rival-free match whose `rules` and `frames` (1 for Short Match) are its own (`DivisionRun.rules()`, `frames_per_match()`); boss-only effects do not fire. `context.match_score`, `match_target` and `mult_cap` accept whole numbers up to 2^53 − 1.
- **Home Leagues** (`content/catalogue/homes.json`): every catalogue item names the League it belongs to. `Shop.open_leagues` (saved only when set) refuses any item whose home is not listed ("League locked"); a League run lists the Leagues the Career had opened at its start, a Tour the Leagues it visits. `Shop.tour` adds the Tour's perks (first reroll of a visit at most $1; an extra Equipment and Workshop offer); `Shop.guarantee_rare` is the Gauntlet's Rare offer.
- **Endless-only rules** (`content/endless/endless.json` `extra`): Odd Pins Only (`FrameRules._odd_pins`: an even pin's Value is 0), Crosswind (`rules.crosswind`, a steady sideways force in `LaneWorld._lane_push`), and the rest judged by the lab (`EndlessRun.judge`: Called Shot, Wrong Hand, Speed Limit) or its controls (Locked Line, Blind Rack, Shrinking Ring, Toll Lane, Reverse Order, Courtesy Pin, Short Match).

**ASTRA-WORLD (Around The World, ported from Astra's branch):**
- **Puzzle id `puzzle.world.classic`** (`ID` in `src/rules/around_world.gd`): `Bootstrap.start_puzzle` runs it on the practice content with `content.world = true`, `content.puzzle.family = "world"` and `content.puzzle_record` = the save directory's `around-world-v2.dat`. Retry is hidden for it; Restart keeps the best.
- **Save file `around-world-v2.dat`** (no roll cap, owner 2026-12-21; `around-world-v1.dat`, the two-roll rule, gives up only its best) (`FileAccess.store_var`, written through a `.tmp` and renamed): `[trace: String, rack: Dictionary, best: int]`. `trace` holds one of `0123456789A` per throw. `rack` is the standing rack (`standing` entries with `position`, `x`, `f`) when the next roll carries it, else `{}`. On load the trace is replayed by the rules; any invalid symbol, impossible count, wrong rack or other shape leaves a fresh circuit. A best under 31 is ignored. Not part of the Career or Export Player Data.
- **`settle(rack_after)`** (around_world.gd) records the settled standing count of each throw, gutters included; targets 1–22 (21 and 22 are the bulls), finished at 23. A leave target carries the rack while more than its count stand and resets it when fewer do; `converting` marks an exact 11–19 leave; its spare gets one roll, and anything left standing re-racks (owner, 2026-12-21).
- **`ThrowLab`:** `world` (the circuit) and `world_board` (the dartboard in the hand area); signals `world_again` and `world_left` from the finish sheet; the lane-end sign reads "Around The World" over the target in play (`banner_words`).
- **The dart (ASTRA-WORLD-3):** `world_board.gd` `throw_dart(number, reduced)` (1–20, 21 outer bull, 22 inner) and `dart_spot(area, number)`; `ThrowLab.world_hit` is the number the last throw cleared (0 for none), thrown on the next aim or on the finish sheet, with `world_dart.wav` through PresentationAudio (`cue("world.dart", …, 2)`); `ThrowLab.world_darts` counts them.
- **Puzzle Challenge menu:** the `world` page uses the footer's action (Play or Resume; a closed board is `restart()`ed when the menu opens) beside Back, and shows the best as a `PillBest`. The finish puts Play Again and Return (`WorldActions`) on the bottom action row, the size and place of Retry and Next.

**W20-13 (ASTRA-ROUTE, the feature's route):**
- **A feature match's `high_stakes`** {`target`, `pay`} (optional; refused on any other match, with a target no higher than the match's own, or with a pay below 1). Every League's Division 3 and Division 6 features have it, written from content/balance/E24a.json. A miss loses the match, so the run, as any other does.
- **`DivisionRun.feature_route`**: `""` (none), `"pending"` (on offer), `"safe"` or `"high"`.
  - `offer_feature_route()` opens it once the opener is won; `ThrowLab._open_shop` calls it (League runs). The Endless Tour drops `high_stakes` from its legs (`EndlessRun.spec`) and keeps its own per-leg routes.
  - `choose_feature_route(high)`: the first choice sticks. `next_match()` takes Safe Lane when none was made (the game always asks first; the rules alone still play on).
  - `match_at(index)`, `current()` and `LeagueRun.upcoming()` give the feature with High Stakes' target once chosen; `spec` is never changed.
  - `route_preview()`: {`choice`, `normal`, `high`, `base_pay`, `high_pay`} while the shop before the feature is open, else `{}`.
  - `route_bonus()`: the extra pay once the feature is won on High Stakes; `RunInventory.settle_match`'s third argument, kept in the settlement as `route_bonus`.
- **Save:** the Division's `feature_route: {"choice": …}` alone; the target and pay are the League's. A run saved before W20-13, in that shop too, has no route.
- **The pick comes before the shop** (W20-14; owner, 2026-12-22). While the route is `pending`, `ThrowLab._enter_shop` (the shop's opening and a resume into it) shows `EndlessBoard.lanes(route, condition, callback)`, a pane with `SafeRoute` and `HighRoute`, over `ShopPanel.veil(true)`: the whole shop in 18-pixel blocks (`shop_veil.gdshader`, the node `Veil`), taking no tap and no focus. The pick saves, `veil(false)` shrinks the blocks away (0.35 s; at once with reduced motion), and only then does the shop ask what an item still needs (`_shop_asks`: a Spread's neighbour, the Repair Bench's spot).
- **Shop panel:** `next.route` is `route_preview()`; `NextRoute` is the chosen route's pill.
- `EndlessBoard.show_on(host, heading, caption, art)` takes the heading's icon (the Tour's arrows by default); its buttons act once the press has finished (deferred), so closing the pane never removes a button the viewport is still pressing.
- **tools/slice_strategies.gd:** `--route=safe|high|random|think` (`safe` by default; `think` takes High Stakes when the opener's points a frame, over a whole match, reach `--think=` (2) times its target; the random buyer flips a coin); `--high-targets=<D3>,<D6>` and `--high-pay=` for probes; `routes` in the report: {route: [times chosen, features won]}.

**AV-FO3 (Foundry items' effects and sound, W20-16):** presentation only; no score, save or report changes, and the physics digest is unchanged.
- **LaneWorld facts for the cues, never in a report:** `held` (Array of {`kind` `groove` or `lump`, `x`, `f`}: where the Flux Coat's `mill_hold` or `slag_hold` stopped what the lane would have done to the ball; `groove` once a roll), `braced(position)` (a standing pin the Hard Hat still braces) and a blast's `radius` in `blasts` (the knockdown log keeps `kind`, `source_position` and `moved` alone).
- **A crack's score step carries `lost`,** the modification it lost (`pin_mod.hairline_crack`), so its cue is Hairline Crack's and not a Glass Pin's.
- **Ability cues:** `details.lost` marks a cost and `details.zero` an explained zero; `AbilityDirector.cue` shows both and plays no sound for either.

**AV-NA3 (Nature items' effects, sounds and looks, W21-18):** presentation only; no score, save or report changes, and the physics digest is unchanged.
- **LaneWorld's `held`** gains the Moss Wrap's: `thorns` at each clump gone through (`thorn_hold`) and `moss` once a roll, where the ball first meets an old line (`moss_hold`). `foundry_lane` reads `groove` and `lump` alone, `nature_items` the two new kinds.
- **`ModificationEvents.bare(pin)`:** a pin's effects without the honey's. Index an effect by it, never by `pin.effects`: honey adds an effect to a pin of any League.
- **`NatureGrowth.look(item, amount)`:** a grown item's own copy of its in-play material (`grown`). The shared one is never changed.
- **`NatureGrowth.waiting`:** honeyed spots whose bee is still in the air; the coat waits for it.
- **`FoundryShop`** is the base of `NatureShop`: `_row_name`, `_busy`, `_baseline` and `_watch` are what a League's shop cues override.
- **A played card's cue** stands above `ThrowLab.toasts` when the two would overlap.

**W20-17 (ASTRA-TOP10, run codes and the Top 10):**
- **`src/rules/run_code.gd`,** version `RW2`: `RW2-LEAGUE-KIT-SEED-POOL-OPENS-BUILD`, upper case when written, any case when read. `POOL` is the hex of the unlocked gates' bits (`GATES`), `OPENS` of the open Leagues' (`LEAGUES`; 0 is no filter). **Both lists are bit positions: only ever add to their ends** (run_code_test fails when a live League, kit or item gate has no place). A change that would read an old code as a different start needs a new version.
  - `start(league, kit, seed, gates, leagues)` and `parse(text)` give the context: {`version`, `league`, `kit`, `seed`, `pool`, `opens`, `build`}. `problem(text)` is the refusal a player reads. `completed(lab)` is a finished League run's context with `score` and `matches` ([points, target, frames] each), or {}.
- **`ThrowLab.shared`:** the context a shared seed was started from, {} otherwise. Its shop takes `unlocked` and `open_leagues` from it; `_uncounted()` (practice or shared) goes wherever the Career is written; `career` is a fresh one, never written. Its checkpoints go to the save store's own kind, `seed` (SEED-SAVE): an attempt's payload and version with the context beside it as `shared`; `Bootstrap._continue_seed()` resumes it, and it travels with Export Player Data. `Bootstrap._begin_attempt(attempt, saved, shared)` starts it; `_return_league` puts the board's League back.
- **`src/platform/score_service.gd`:** `endpoint()` is `window.rwScoresURL`, else `api/scores` beside the page, in its own folder (TOP10-HOST), "" on hosts that serve files only (`serverless`: GitHub Pages, itch.io); natively `--score-url=`. `shared()`: whether there is one. `available()` is false only under `--no-top10`, which `qa.py e2e` passes to journeys that are about something else. `answered` carries {`board`, `posted`, `state` (`ok`, `blocked`, `busy`, `expired`, `refused`, `offline`), `rows`, `rank`}. Every row is checked before it is shown.
- **`src/platform/clip.gd`:** Copy and Paste. On the Web `window.rwClip` holds both buttons' rectangles and acts in the canvas's own `pointerup`; the buttons' press handlers then do nothing for two seconds.
- **The Clubhouse's tab (TOP10-TAB):** `TopTen.in_club`, set before it enters the tree, makes the sheet the Clubhouse's `scores` page (`Clubhouse.adopt_scores`, `scores_page`); `show_tab` opens and closes it. `Bootstrap.scores` is the other one, for a run's code, its end's prompt and the menu's Try Seed (`open()` with no entry), the only place to paste a code. Without a score server it shows this device's boards (TOP10-LOCAL). `Clip.covered` must be true while anything is open over a page's Copy or Paste.
- **`throw_settings["initials"]`:** the last initials posted.
- **The end's prompt (TOP10-PROMPT):** `TopTen.offer(entry)` is the only way to post. `entry` is `RunCode.completed(lab)` or a circuit's `{trace}`; it returns when the player has posted or skipped, or at once when `ScoreService.place_for(answer, score)` is 0. With no shared board, or none that answers within three seconds, this device's is asked (TOP10-LOCAL); a run the shared board knows of is then saved to be posted later (TOP10-LATER). `look_ahead(entry)`, on `ThrowLab.attempt_finished`, asks for the board early. `Bootstrap._run_to_post()` says what may be posted ({} for a shared seed, a Tour still going, practice and browser QA), and `_after_score(then)` puts the prompt before any new way out of a finished run; `exit_to_clubhouse` has its own, after the awards. An answer's `taken` counts the places held, rows this build cannot read included.
- **The device's boards (TOP10-LOCAL, W21-5):** `src/persistence/device_scores.gd`, save kind `boards` ({`league`, `endless`, `world`}, each a list of rows, first place first). `read(board)` and `post(board, entry, initials)` answer as `ScoreService.answered` does, with `device` true; state `unsaved` when the file could not be written. The order is `ScoreService.beats`, and `SAME` mirrors the server's `UNIQUE`: change them together. Player data export carries them; an import without them leaves this device's.
- **Run tokens (TOP10-TOKEN, W21-6):** `src/platform/run_pass.gd`, `Bootstrap.passes`. A pass is {`board`, `start`, `token`}; each board's last one is saved (kind `passes`, never exported, deleted by the reset). `_play_pass(fresh)` hands `play(board, start, progress, fresh)` every run that could be posted, as its lab opens; `_clear_lab` ends it with `leave()`. The token is renewed every minute while the run is open, and at once when it is continued. A run whose first token has not come by the end of its first match has none. `_run_to_post()` puts `held()` in the entry as `pass`: without a usable one `TopTen.offer` asks for this device's board. An owed score keeps its pass, rewritten at each `renewed`. `progress_of(entry)` is what the server is told; `server/scores.mjs` (`progress`, `follows`, `startOf`) reads it, so change them together. `ScoreService.post(board, entry, initials)` sends `token` in place of the pass and renews once when it is `expired`; `TopTen` offers this device's board when the answer is `refused`.
- **Scores sent later (TOP10-LATER, W21-7):** `src/platform/unsent_scores.gd`, `Bootstrap.unsent`, save kind `unsent` ({`scores`: [{`board`, `entry`, `initials`}]}, never exported, deleted by the reset). `add` keeps one; `send()`, called as a Clubhouse page opens and every minute, posts them in order until the board does not answer; `settled(words)` tells the player. `may` keeps it to the Clubhouse. The server takes a card it already has from a run as the same one, so sending again is safe.
- **The Endless Tour's board (TOP10-TOUR):** board `endless`, `/api/scores/endless`. `EndlessRun.completed(card)` is a finished Tour's entry, {`seed`, `kit`, `leg`, `half_points`, `routes`}, or {} without a point; `ThrowLab._tour_result` emits `attempt_finished("lost")`. A row is {`initials`, `seed`, `kit`, `leg`, `half_points`}. It ranks by `leg`, then `half_points`, then the earlier post, in the server's `ORDER BY` and in `ScoreService.place_for(answer, leg, half_points)` alike. The server refuses points that the routes could not pay (`tourPay` in server/scores.mjs): change it with the Tour's pay.
- **The server** (`server/serve.mjs`, `server/scores.mjs`, `server/runs.mjs`, `server/devices.mjs`; Node 22.13 or newer, no packages): `GET` and `POST` on `/api/scores`, `/api/scores/endless` and `/api/scores/world`, `POST` on `/api/scores/run`; the fields, limits and status codes are in server/README.md. `server/mount.cjs` answers the same paths inside a host's own Node app. It reads the League specs at its start, so it is updated with the game.
- **Browser QA** (`?qa=1`) takes tokens and never posts; its status has `top10` and `shared`.
