extends RefCounted
## Pure, versioned frame resolver. Physical results are inputs, never simulated here.
## Scope labels describe lifetime; match/run growth and streaks belong to the run
## (RunInventory), which supplies them as frame context and applies the result.
##
## Frame v2 (E13, ADR 008) adds, all optional and all closed vocabularies:
## - effect `condition` (every key must hold): category, match_frame, standing_count,
##   curved (any roll's committed spin passed the curve threshold), all_house (every
##   roll used the House ball) and streak_min (consecutive strikes including this one);
## - effect `per`: the amount is multiplied by a count (growth: the owner's growth;
##   retriggers: repeats performed this frame; fallen/standing, optionally ":item_id"),
##   and a zero count applies nothing;
## - op `retrigger` on a ball: repeats the scoring effects of the first pin the ball
##   knocked down directly that roll (roll.first_direct), in that pin's rack slot;
## - pin/charm `growth`, roll `first_direct` and `curved`, frame `context`
##   {match_frame, strike_streak (consecutive strikes before this frame)}.
## - op `transform` (E18-C02) on a pin's `fallen` trigger, with `into` (a pin item
##   id) and an integer percent `amount` (1..100): deferred like a payout, so it
##   never touches the score, is never retriggered, and only reports the chance;
##   the run inventory rolls it on the attempt's effects stream after banking.
##
## E18-C03 adds, all optional:
## - roll `last_fallen`: the pin that roll knocked down last (highest knockdown
##   sequence; 0 if none). The frame's last fallen pin is the last roll's that felled any;
## - context `match_score` and `match_target`: the match before this frame (target 0 in
##   Practice, which has none);
## - conditions `leave_min` (the first roll left at least n standing), `behind` (the match
##   score is below half its target; never in Practice) and `last_fallen` ("self": the
##   owner pin fell last; a pin item id: the pin that fell last is that item);
## - per `accurate` (rolls graded sweet or perfect) and `fallen_at:7,8,9,10` (fallen pins
##   at the listed positions).
##
## E18-C14 adds, all optional:
## - roll `rebounded`: the roll rebounded off the gutter edge (Bumper Guard);
## - op `lose_mult`: Mult falls by the amount, never below 1 (and never rises);
## - conditions `rebounded` (on a roll's own effects: that roll rebounded; elsewhere:
##   any roll did), `felled_curved` (a pin's own effects: the roll that knocked it
##   down was curved) and `first_hit` (a pin's own effects: it was the first pin that
##   roll's ball knocked down directly).
##
## E18-C17 adds, all optional:
## - roll `left_side`: the ball was on the bowler's left of the centre board where it
##   crossed 34 ft, the line where Two-Tone's left oil ends (the knockdown log's flag);
## - context `lane_condition`: the match's lane ("lane.house" and "lane.dry" are the
##   campaign's names for House Oil and Dry Backend, and read as those);
## - conditions `left_side` (on a roll's own effects: that roll; elsewhere: any roll)
##   and `lane` (a list of lane condition ids; the match's lane is one of them).
##
## E18-C18 adds condition `accurate` (on a roll's own effects: that roll was graded
## sweet or perfect; elsewhere: any roll was).
##
## E18-C21 (PROX-1, the neighbour items; docs/ideas/PROX-1.md) adds, all optional:
## - NEIGHBOURS: rack spots one pin-spacing apart (Nudge's adjacency, src/rules/tactics.gd);
## - pin `modified`: the pin carries a modification of its own (FrameBuilder sets it);
## - per `fallen_neighbours`, `standing_neighbours` and `modified_neighbours` (a pin's
##   own effects: its neighbouring pins that fell, stood, or carry a modification);
## - condition `linked_fallen` (SPREAD-2, owner 2026-12-09: a pin's fallen effects pay
##   only when the pin and the spot it is linked to fall in the same roll): `true` in
##   the catalogue, a rack spot once FrameBuilder knows the link; with no link it fails;
## - condition `all_neighbours_fallen` (a pin's own effects: every neighbour fell);
## - op `copy_right` (a Charm's only effect, trigger "charm", amount 1): the Charm acts as
##   a full copy of the Charm to its right, with that Charm's conditions and growth, in
##   both the charm and after_bank phases (payouts included; growth stays with the
##   original). A chain of copies resolves to the first Charm that is not a copy; the
##   last slot, or a chain that reaches it, copies nothing. Copied events keep the copy's
##   own source and add `copy_of` (the copied item) and `copy_slot`.
##
## E18-C22 (Salvage's rule pieces for its first items) adds, all optional:
## - pin `unscaled`: Dull Pins' `pin_value_scale` does not apply to this pin's Value
##   (an item that resists Dull Pins; FrameBuilder sets it);
## - context `rival_rules` (the match's boss rule ids in force) and condition `rule`
##   (a list of boss rule ids; one of them is in force);
## - roll `growth` (the thrown ball card's growth: the modifications it has carried),
##   read by `per growth` on a ball's effects.
##
## E18-C24 adds, all optional:
## - per `fallen_roll` (a roll's own effects: the pins that roll knocked down);
## - `per_every` and `per_max` on a per-count effect: the count is divided by
##   `per_every` (whole steps) and capped at `per_max`. A payout may scale per count
##   only with a cap (Gold Ball: $1 for every three pins a roll knocks down, at most $3).
##
## E18-C25 (Salvage's Charms) adds, all optional:
## - per `modified` (the pins carrying a modification of their own) and condition
##   `unmodified` (no scored pin and no roll carries a modification; roll `modified`
##   marks a roll thrown with a ball modification, FrameBuilder sets it);
## - Charm trigger `sold` (paid by RunInventory when the player sells or replaces an
##   item in the shop), which a frame accepts and never applies, like `match_end`.
##
## E18-C28 (Salvage's mastery items) adds, all optional:
## - per `materials` (the distinct pin items among the fallen pins);
## - per `mended` (the pins carrying a modification while Rust is in force: on the
##   scored rack under Rust, only what resists or is mended is left);
## - context `sold_count` (items sold or replaced this run) and per `sold`;
## - condition `modified_min` (at least that many pins carry a modification).
##
## E18-C29 (Royal's rules and the facts its items need) adds, all optional:
## - roll `first_fallen`: the pin that roll knocked down first (lowest knockdown
##   sequence, any cause; 0 if none). The frame's first pin down is roll 1's, or roll 2's
##   when roll 1 felled nothing;
## - condition `first_fallen` ("self": the owner pin fell first; a pin item id: the pin
##   that fell first is that item; DC-R1: a rack spot, 1 for the head pin), the mirror of
##   `last_fallen` (Spearhead, Court Order, the Herald's Call);
## - condition `at` (a pin's own effects: its rack spot is one of the listed positions);
## - condition `slot` ("leftmost" or "rightmost": a Charm's own effects, its place in the
##   row of Charms; a copy Charm is judged at its own slot) (PROX-1's C3);
## - op `copy_neighbour` (a pin's fallen effect, amount 1; PROX-1's P4): the pin adds the
##   most Value any one of its fallen neighbours added this frame (that pin's own fallen
##   effects, its modification's and their retriggers, before Dull Pins), applied after
##   every pin's fallen effects; Dull Pins then scales the copy as the owner's own Value.
##   It is not retriggered and copies no copy;
## - context `single_roll` (One and Done): every frame ends after roll 1, so a frame that
##   is not a strike is open with its pins standing (there are no spares);
## - context `first_pin_required` (Court Order): when the head pin (position 1) is not the
##   frame's first pin down, the frame's Pin Value is halved after the Charms, before
##   banking (an event of phase "rule");
## - context `mult_cap` (Mult Cap): the frame's Mult is held at the cap after the Charms
##   and Court Order, just before banking (an event of phase "rule" when it bites).
##
## E18-C31 (DC-R2, Royal's opening pool) adds, optional: context `money` (the run's money
## before this frame) and per `money` (the Coffer Pin: Value for every $5 held, capped).
## E18-C32 (DC-R3, the rest of Royal's initial items) adds, optional:
## - per `rows_cleared`: the rack's rows (the head pin; 2-3; 4-6; 7-10) whose every
##   spot fell this frame (Rank and File);
## - context `decree` (a rack spot, 1..10; Royal Decree): every Value that spot's pin
##   adds this frame (its own effects, its modification's, copies and retriggers) is
##   doubled, before Dull Pins; the event keeps `decreed_from`, and what it copies to a
##   neighbour (P4) is the doubled Value.
##
## E18-C34 (W19-3, Spectral's rules) adds, all optional booleans:
## - context `silence` (Silence): every retrigger does nothing, pin retriggers and ball
##   retriggers alike, so each fallen pin scores once and `retriggers` stays 0; one
##   event of phase "rule" (`silenced`: how many repeats were stopped) after the pins;
## - context `charm_freeze` (Charm Freeze): the leftmost Charm (slot 1) does nothing,
##   neither its charm nor its after-bank effects; it still holds its slot (a Charm is
##   still judged at its own slot, and the rightmost is still the last); one event of
##   phase "rule" (`charm`: its item id) where it would have applied;
## - context `fading` (Fading): every Value a pin adds is halved and rounded down per
##   effect when roll 1 knocked that pin down (its own effects, its modification's, a
##   copy's and their retriggers); the event keeps the amount before as `faded_from`.
##   After Dull Pins when both apply. Charm, ball and frame Value and every Mult are
##   unchanged.
## E18-C49 (W21-8, Nature's Hibernation) adds a Charm's `asleep` (optional boolean): it
## does nothing, neither its charm nor its after-bank effects, but holds its slot and can
## still be copied, as under Charm Freeze; one event of phase "rule" where it would apply.
##
## E18-C35 (W19-5, Spectral's item primitives) adds, all optional: roll `order` and
## `direct` (knockdown order, and the ball's own pins in it); a retrigger's `target`
## and `limit` (RETRIGGER_TARGETS: a roll's, a pin's next pin down, a Charm's first or
## last pin down); `retrigger_bonus` (a roll's first grant repeats more); `copy_left`
## (Reflection); `copy_previous` (the Echo Pin); condition `felled_roll`, `last_fallen`
## as a rack spot, and per `second_roll`. A repeat's event names its `cause_effect`.
##
## W19-12b (owner, 2026-12-16: "Strengthen their theme items") adds per
## `granted_retriggers` (Haunting): the frame's retriggers and the repeats Silence
## stopped, so what is hushed still counts. The result's `retriggers` and the Career's
## count are unchanged: a stopped repeat is still not a retrigger.
##
## E18-C41 (W20-3, Foundry's rules) adds, optional: context `direct_only` (Blast Doors):
## a pin that fell but was not knocked down by its roll's ball itself (not in that roll's
## `direct`) adds no Value: its own effects, its modification's, a copy's and their
## retriggers each add 0, and the event keeps the amount before as `blocked_from`. After
## Dull Pins and Fading. A neighbour's copy (P4) still copies the blocked pin's full
## Value. Mult, payouts, Charm, ball and frame Value are unchanged; one event of phase
## "rule" (`blocked`: how many fallen pins added no Value) after the pins. A roll with
## no `direct` list (a frame written before E18-C35) blocks nothing.
##
## W20-9 (E18-C46) adds, optional: context `keg` (a rack spot, 1..10; the Powder Keg):
## every Value that spot's pin adds this frame (its own effects, its modification's,
## copies and retriggers) is 0, after Blast Doors; the event keeps `keg_from`.
##
## E18-C42 (W20-5, Foundry's rule primitives; docs/handoffs/E18-C42.md) adds, all optional:
## - direct hits: per `direct` (on a roll's own effects, the pins that roll's ball knocked
##   down itself, its `direct`; elsewhere the frame's), condition `all_direct` (at least one
##   pin fell and every fallen pin is in its roll's `direct`; a roll without the list never
##   is) and `felled_direct` (a pin's fallen effects: it is in its roll's `direct`); op
##   `toppled_value` (a thrown item's ball effect, a whole percent 0..99): a pin that roll
##   felled but not directly adds that share of each Value, rounded down per effect (its own,
##   its modification's, a copy's and their retriggers), keeping `toppled_from`; after Dull
##   Pins and Fading, before Blast Doors. FrameBuilder counts pins a `relays_direct` pin
##   topples as direct (the Detonator Pin);
## - cracking: op `crack` (a pin's fallen effect, a whole percent 1..100): deferred like a
##   transform, it reports the chance and RunInventory draws it after the frame;
## - stored state: op `charge` (a pin's standing effect): deferred, it adds its amount to
##   the pin's store, which pin `charge` carries into the next frame and per `charge` reads;
##   roll `heat` (consecutive rolls thrown with a heat item, this one included) and
##   `overheat` (it reached the item's limit), read by per `heat` and condition `overheat`
##   (on a roll's own effects: that roll; elsewhere: any roll);
## - linked falls: roll `riveted` (pins FrameBuilder added to the frame's last roll because
##   a rivet held them to a pin that fell), one event of phase "linked" each;
## - bank thresholds: context `match_banks` (what this match's earlier frames banked) and
##   conditions `prev_bank_min` / `prev_bank_under` (the previous frame banked at least, or
##   under, that percent of the match target, rounded up; never on a match's first frame
##   or in Practice); per `bank_streak:P` (the frames in a row, back from the previous one,
##   that banked at least P percent); op `bank_floor` (a Charm's charm effect, a whole
##   percent 1..100): once a match (context `floor_used`), a frame that would bank under
##   that share of the target banks it instead; one event of phase "floor" after the bank,
##   and the result's `floored`. A rival's bank rule (Pressure Gauge) judges the raised score;
## - context `match_kind` ("opener", "feature", "boss" or "practice") and condition
##   `match_kind` (a list of them).
##
## W20-6 (E18-C43, Foundry's physics primitives; docs/handoffs/E18-C43.md) adds, all
## optional (FrameBuilder writes them from the roll's knockdown log and the rack):
## - mass: roll `mass` (the thrown ball's mass against the House ball's: its own, its
##   modification's, a tactical card's and the Counterweight's rack) and pin `mass` (the
##   pin's against Wood's: its material and its modification). Per `mass_above` and
##   `mass_below` (each 0.1× above or below standard, whole tenths), condition `heavy_ball`
##   (above standard): on a roll's own effects that roll's ball, elsewhere the frame's first
##   roll's. Per `heavy_pins` / `light_pins` (the rack's pins heavier or lighter than Wood,
##   standing or not), condition `heavy_pin` (the owner pin is heavier than Wood), per
##   `heavy_direct` (pins heavier than Wood a heavy ball knocked down itself);
## - blasts: roll `blasted` (the pins a blast felled, directly or through the pins it
##   moved, in knockdown order) and `blasts` (how many blasts the roll had). Per `blasted`
##   and `blasts` (on a roll's own effects that roll's, elsewhere the frame's), condition
##   `felled_blast` (a pin's fallen effects: a blast felled it);
## - roll `gutter` (its ball was a gutter ball) and condition `gutter` (on a roll's own
##   effects that roll; elsewhere any roll), the Shrapnel Coat's tradeoff;
## - `lose_mult` may scale per count (Mult still never below 1): Dead Weight's −1 per
##   lighter pin.
##
## W20-10 (E18-C47, Foundry's mastery items; docs/handoffs/E18-C47.md) adds:
## - op `lose_value`: takes its amount (or amount × count) off the frame's Value, never
##   below 0 (Momentum's −20 per tenth of mass below standard);
## - context `powder` (the run's blast store before this frame, 0..POWDER_MAX) and per
##   `powder` (the store after this frame: each blast adds one, at most POWDER_MAX, and a
##   frame without a blast takes one away; powder_after()). RunInventory keeps the store.
##
## W21-2 (E18-C48, Nature's primitives; docs/handoffs/E18-C48.md) adds, all optional:
## - regrowth: roll 2's `regrown` (pins that fell on roll 1 and stood up again before roll
##   2). Such a pin may fall again on roll 2, and scores once per fall: every pin's first
##   fall in rack order, then each second fall, judged by roll 2's facts (what felled it,
##   Fading, Blast Doors, repeats). What stands at the end is what the rack holds then, so a
##   regrown pin left standing leaves the frame open. A store (`charge`) pays once. Per
##   `fallen` counts falls, `regrown` the regrown pins that fell again. Condition `regrown`:
##   on a pin's fallen effects, this fall is its second; on its other effects, it grew back;
##   elsewhere, any pin did;
## - honey: pin `honey` (the Value its honey pays, 0 for honey that only sticks): the pin
##   was honeyed before it fell, so it lasts for its first fall. FrameBuilder adds the Value
##   as an effect of the pin. Per `honeyed` counts the honeyed pins that fell; condition
##   `honeyed`: on a pin's effects, that pin; elsewhere, any pin of the rack;
## - vines: roll `vined` (pins the tie to a falling pin pulled down), each named by an event
##   of phase "linked", as a rivet's pins are; never the ball's own (`direct`).
##
## W21-9 (E18-C50, Nature's item rules; docs/handoffs/E18-C50.md) adds, all optional:
## - seasons (src/rules/seasons.gd): context `season` and condition `season` (a list of them;
##   the frame's is one). A pin with its own `season` (Evergreen) is judged in that one;
## - counts an owner keeps: per `years` (a roll's `years`, the thrown card's in the deck), per
##   `rooted` (a pin's: the frames in a row it has stood on its spot), per `spot` (a pin's
##   rack spot, 1..10), condition `growth_min` (the owner's growth is at least n), condition
##   `nth_fall` (a pin's fallen effects: this is its nth, 2nth… fall, the falls before the
##   frame being its growth);
## - `per_step` on a ×Mult: with a `per` count, the multiplier is 1 + per_step × count;
## - condition `chance` (a pin's fallen effects, a whole percent): this fall's draw is under
##   it. The draws are facts, not rolled here: pin `luck` holds one (0..99) for each fall, and
##   a fall without one never pays;
## - per `toppled_rising`: 1 + 2 + … + n for the n pins that fell but not to the ball itself
##   (Food Chain: each pays more than the last);
## - op `bank_share` (a Charm's charm effect, a whole percent 1..100): that share of context
##   `harvest` (what the run's last Autumn frame banked), rounded down, joins what the frame
##   banks; one event of phase "share", after the bank and before a floor;
## - pin `also` (Graft): pin items the pin counts as besides its own, for `fallen` and
##   `standing` counts of an item, `materials` and the first or last pin down. It is one pin
##   in every other count.
##
## E18-C20 adds context `pin_value_scale` (Dull Pins, 0 < scale <= 1): every Value a
## pin adds (its own effects, its modification's, and copies or retriggers of them)
## is scaled and rounded down per effect; the event keeps the full amount as
## `dulled_from`. Charm and ball Value and every Mult are unchanged.
const Seasons = preload("res://src/rules/seasons.gd")
const SCOPES = ["roll", "frame", "match", "run"]
const OPS = ["add_value", "add_mult", "multiply_mult", "payout", "grow_value"]
const V2_OPS = ["retrigger", "transform", "lose_mult", "lose_value", "copy_right", "copy_neighbour", "copy_left", "retrigger_bonus", "copy_previous",
	"toppled_value", "crack", "charge", "bank_floor", "bank_share"]
## E18-C35: what a retrigger repeats, by its owner's trigger (the first is the default).
## A roll's: the first pin it knocked down directly, the last pin it knocked down, each
## pin it knocked down directly, or roll 1's pins in knockdown order (`limit` caps the
## last two); a pin's: the next pin down after it in the frame; a Charm's: the frame's
## first or last pin down.
const RETRIGGER_TARGETS := {"ball": ["first_direct", "last_fallen", "direct", "first_roll"], "fallen": ["next_fallen"], "charm": ["first_fallen", "last_fallen"]}
## Ops a resolver applies itself rather than as score steps.
const STRUCTURAL := ["retrigger", "copy_right", "copy_left", "copy_neighbour", "retrigger_bonus", "copy_previous", "toppled_value", "bank_floor", "bank_share"]
const GRADES = {"miss": 0, "clean": 0, "sweet": 1, "perfect": 2} # Mult a frame's best release adds
## BAL-1 (owner, 2026-11-20): "It seems odd to credit the player with a clean throw,
## but give them nothing for it." A release inside the ring (clean or better) adds a
## pin's worth of Value; sweet and perfect add their Mult on top, so each grade
## includes the one below. A plain strike: 560 / 600 / 750 / 900.
const INSIDE_VALUE := 10.0
const MAX_SAFE_SCORE = 9007199254740991.0
const MAX_RETRIGGERS := 8
const HOUSE := "ball.house"
const RUST := "boss_rule.rust" # per `mended` (E18-C28)
const CONDITIONS := ["category", "match_frame", "standing_count", "curved", "all_house", "streak_min", "leave_min", "behind", "last_fallen",
	"rebounded", "felled_curved", "first_hit", "left_side", "lane", "accurate", "all_neighbours_fallen", "linked_fallen", "rule", "unmodified", "modified_min",
	"first_fallen", "at", "slot", "felled_roll", "all_direct", "felled_direct", "overheat", "prev_bank_min", "prev_bank_under", "match_kind",
	"felled_blast", "heavy_ball", "heavy_pin", "gutter", "honeyed", "regrown", "season", "growth_min", "nth_fall", "chance"]
## E18-C42: the kinds of match a frame can be played in (DivisionRun's, and Practice).
const MATCH_KINDS := ["opener", "feature", "boss", "practice", "checkpoint"]
const COURT_ORDER := "boss_rule.court_order"
const MULT_CAP := "boss_rule.mult_cap"
const SILENCE := "boss_rule.silence"
const CHARM_FREEZE := "boss_rule.charm_freeze"
const HIBERNATION := "boss_rule.hibernation"
const FADING_SCALE := 0.5 # Fading: a first-roll pin's Value
const BLAST_DOORS := "boss_rule.blast_doors"
const LANE_ALIASES := {"lane.house": "lane_condition.house_oil", "lane.dry": "lane_condition.dry_backend"}
const PER_KINDS := ["growth", "retriggers", "fallen", "standing", "accurate", "fallen_at", "fallen_neighbours", "standing_neighbours", "modified_neighbours", "fallen_roll", "modified", "materials", "mended", "sold", "money", "rows_cleared", "second_roll", "granted_retriggers",
	"direct", "charge", "heat", "bank_streak", "blasted", "blasts", "mass_above", "mass_below", "heavy_pins", "light_pins", "heavy_direct", "powder", "honeyed", "regrown", "years", "rooted", "spot", "toppled_rising"]
const PIN_ONLY_PER := ["fallen_neighbours", "standing_neighbours", "modified_neighbours", "rooted", "spot"]
## Each rack spot's neighbours: the spots one pin-spacing apart (E18-C21; the same
## adjacency as Nudge, checked against the lane's geometry in rules_test).
const NEIGHBOURS := {1: [2, 3], 2: [1, 3, 4, 5], 3: [1, 2, 5, 6], 4: [2, 5, 7, 8], 5: [2, 3, 4, 6, 8, 9],
	6: [3, 5, 9, 10], 7: [4, 8], 8: [4, 5, 7, 9], 9: [5, 6, 8, 10], 10: [6, 9]}
## E18-C32: the rack's rows, front to back (Rank and File's per `rows_cleared`).
const ROWS := [[1], [2, 3], [4, 5, 6], [7, 8, 9, 10]]
const DEFERRED := ["payout", "grow_value", "transform", "crack", "charge"]
## W20-6: how far from standard a mass must be to count as heavier or lighter.
const MASS_EPSILON := 1e-6
## W21-2 (E18-C48): a fall's id is its spot, and a regrown pin's second fall its spot + AGAIN.
const AGAIN := 10
const HONEY_MAX := 1000
## W20-10 (E18-C47): the most a run's blast store holds (Powder Room's +10 Mult).
const POWDER_MAX := 10
## E18-C42: each new op's owner (in a frame), trigger and whole amount range.
const SHAPED := {"toppled_value": ["ball.", "ball", 0, 99], "crack": ["pin.", "fallen", 1, 100], "charge": ["pin.", "standing", 1, 1000000], "bank_floor": ["charm.", "charm", 1, 100],
	"bank_share": ["charm.", "charm", 1, 100]}

## W19-12b: the balance simulations value every shop offer by building and resolving
## frames from the same synthetic reports their played frames check. While `trusted`,
## FrameBuilder.build and resolve check neither those reports nor the frame: the
## simulations set it around a valuation only; the game never does.
static var trusted := false

static func resolve(frame: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	if not trusted:
		errors = validate(frame)
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	var pins: Array = frame.pins.duplicate(true)
	pins.sort_custom(func(a, b): return a.position < b.position)
	var rolls: Array = frame.rolls.duplicate(true)
	rolls.sort_custom(func(a, b): return a.roll_index < b.roll_index)
	var fallen: Dictionary = {}
	var again: Dictionary = {} # W21-2: the regrown pins that fell a second time
	var accuracy: int = 0
	for roll in rolls:
		accuracy = maxi(accuracy, GRADES[roll.accuracy])
		for position in roll.fallen_positions:
			if fallen.has(int(position)):
				again[int(position)] = true
			else:
				fallen[int(position)] = int(roll.roll_index)
	var up := standing_after(rolls)
	var category: String = "open"
	if rolls[0].fallen_positions.size() == 10:
		category = "strike"
	elif up.is_empty():
		category = "spare"
	var context: Dictionary = frame.get("context", {})
	var last_fallen := 0
	var first_fallen := 0
	for roll in rolls:
		if int(roll.get("last_fallen", 0)) > 0:
			last_fallen = int(roll.last_fallen)
		if first_fallen == 0 and int(roll.get("first_fallen", 0)) > 0:
			first_fallen = int(roll.first_fallen)
	var match_target := int(context.get("match_target", 0))
	var facts := {"category": category, "match_frame": int(context.get("match_frame", 1)), "standing_count": up.size(),
		"curved": rolls.any(func(r): return bool(r.get("curved", false))), "all_house": rolls.all(func(r): return r.ball_id == HOUSE),
		"streak": int(context.get("strike_streak", 0)) + 1 if category == "strike" else 0, "retriggers": 0, "fallen": {}, "standing": {},
		"leave": 10 - rolls[0].fallen_positions.size(), "behind": match_target > 0 and int(context.get("match_score", 0)) * 2 < match_target,
		"last_fallen": last_fallen, "last_item": "", "accurate": rolls.filter(func(r): return GRADES[r.accuracy] > 0).size(), "fallen_at": fallen,
		"rolls": {}, "lane": lane_id(String(context.get("lane_condition", "lane.house"))), "pin_value_scale": float(context.get("pin_value_scale", 1.0)),
		"modified": {}, "unscaled": {}, "rival_rules": context.get("rival_rules", []).duplicate(), "sold": int(context.get("sold_count", 0)), "money": int(context.get("money", 0)), "decree": int(context.get("decree", 0)), "keg": int(context.get("keg", 0)),
		"first_fallen": first_fallen, "first_item": "", "charm_count": frame.charms.size(), "added": {},
		"up": up, "again": again, "now": {}, "second": {"blocked": {}, "toppled": {}, "direct": {}, "blasted": {}}, "regrown": {}, "honey": {}, "last_second": false,
		"faded": {}, "frozen": bool(context.get("charm_freeze", false)), "powder_before": int(context.get("powder", 0)),
		"season": String(context.get("season", "")), "seasons": {}, "luck": {}, "harvest": int(context.get("harvest", 0)),
		"also_fallen": {}, "also_standing": {}, "last_also": [], "first_also": [], "toppled_falls": 0}
	for roll in rolls: # W21-2: the pins that grew back, and whether the last pin down was one of them
		for position in roll.get("regrown", []):
			facts.regrown[int(position)] = true
		if int(roll.get("last_fallen", 0)) > 0:
			facts.last_second = _second(roll, int(roll.last_fallen), again)
	for pin in pins:
		if pin.has("honey"):
			facts.honey[int(pin.position)] = int(pin.honey)
		if pin.has("season"): # E18-C50: Evergreen's
			facts.seasons[int(pin.position)] = String(pin.season)
		if pin.has("luck"):
			facts.luck[int(pin.position)] = pin.luck
	if bool(context.get("fading", false)): # E18-C34: the pins roll 1 knocked down
		for position in rolls[0].fallen_positions:
			facts.faded["pin:%d" % int(position)] = true
	facts["blocked"] = {}
	if bool(context.get("direct_only", false)): # E18-C41: Blast Doors, the pins another pin toppled
		for roll in rolls:
			if not roll.has("direct"):
				continue
			var direct: Array = roll.direct.map(func(p): return int(p))
			for position in roll.fallen_positions:
				if int(position) not in direct:
					(facts.second if _second(roll, int(position), again) else facts).blocked["pin:%d" % int(position)] = true
	var order: Array = [] # E18-C35: the frame's knockdown order
	# E18-C42: the pins each roll's ball knocked down itself (and what a relay pin toppled).
	facts["direct"] = {}
	facts["all_direct"] = not fallen.is_empty()
	for roll in rolls:
		order.append_array(_order(roll).map(func(p): return _fall_id(roll, p, again)))
		facts.rolls[int(roll.roll_index)] = {"curved": bool(roll.get("curved", false)), "rebounded": bool(roll.get("rebounded", false)), "first_direct": int(roll.get("first_direct", 0)),
			"left_side": bool(roll.get("left_side", false)), "accurate": GRADES[roll.accuracy] > 0, "fallen": roll.fallen_positions.size(),
			"modified": bool(roll.get("modified", false)), "direct": Array(roll.get("direct", [])).size(),
			"heat": int(roll.get("heat", 0)), "overheat": bool(roll.get("overheat", false)),
			"mass": float(roll.get("mass", 1.0)), "blasted": Array(roll.get("blasted", [])).size(), "blasts": int(roll.get("blasts", 0)), "gutter": bool(roll.get("gutter", false))}
		for position in roll.get("direct", []):
			(facts.second if _second(roll, int(position), again) else facts).direct[int(position)] = true
		if not roll.fallen_positions.is_empty() and not roll.has("direct"):
			facts.all_direct = false
	for position in fallen:
		if not facts.direct.has(position) or (again.has(position) and not facts.second.direct.has(position)):
			facts.all_direct = false
	facts["directs"] = facts.direct.size() + facts.second.direct.size()
	for roll in rolls: # E18-C50: the pins that fell, but not to the ball itself
		if roll.has("direct"):
			facts.rolls[int(roll.roll_index)]["toppled"] = roll.fallen_positions.size() - roll.direct.size()
			facts.toppled_falls += roll.fallen_positions.size() - roll.direct.size()
	# W20-6 (E18-C43): mass and blasts. A pin's mass against Wood's; the pins blasts felled.
	facts["pin_mass"] = {}
	for pin in pins:
		facts.pin_mass[int(pin.position)] = float(pin.get("mass", 1.0))
	facts["blasted"] = {}
	facts["blasts"] = 0
	for roll in rolls:
		for position in roll.get("blasted", []):
			(facts.second if _second(roll, int(position), again) else facts).blasted[int(position)] = true
		facts.blasts += int(roll.get("blasts", 0))
		var heavy_direct := 0
		if float(roll.get("mass", 1.0)) > 1.0 + MASS_EPSILON:
			for position in roll.get("direct", []):
				if float(facts.pin_mass.get(int(position), 1.0)) > 1.0 + MASS_EPSILON:
					heavy_direct += 1
		facts.rolls[int(roll.roll_index)]["heavy_direct"] = heavy_direct
	facts["blast_falls"] = facts.blasted.size() + facts.second.blasted.size()
	# E18-C42: bank thresholds on this match's earlier frames, and the kind of match.
	facts["target"] = match_target
	facts["match_banks"] = Array(context.get("match_banks", [])).map(func(b): return int(b))
	facts["match_kind"] = String(context.get("match_kind", ""))
	# E18-C42: a thrown item's `toppled_value`: the share a pin its roll toppled keeps.
	facts["toppled"] = {}
	for roll in rolls:
		if not roll.has("direct"):
			continue
		var share := 100
		for effect in roll.effects:
			if effect.op == "toppled_value" and effect.trigger == "ball" and _holds(effect, facts, roll):
				share = mini(share, int(effect.amount))
		if share >= 100:
			continue
		for position in roll.fallen_positions:
			if int(position) not in roll.direct.map(func(p): return int(p)):
				(facts.second if _second(roll, int(position), again) else facts).toppled["pin:%d" % int(position)] = share
	for pin in pins:
		var falls := (1 if fallen.has(int(pin.position)) else 0) + (1 if again.has(int(pin.position)) else 0)
		if falls > 0:
			facts.fallen[pin.item_id] = int(facts.fallen.get(pin.item_id, 0)) + falls
		if up.has(int(pin.position)): # W21-2: a regrown pin left standing fell once and stands
			facts.standing[pin.item_id] = int(facts.standing.get(pin.item_id, 0)) + 1
		for other in pin.get("also", []): # E18-C50: a grafted pin counts as its neighbour's kind too
			if falls > 0:
				facts.also_fallen[other] = int(facts.also_fallen.get(other, 0)) + falls
			if up.has(int(pin.position)):
				facts.also_standing[other] = int(facts.also_standing.get(other, 0)) + 1
		if int(pin.position) == last_fallen:
			facts.last_item = pin.item_id
			facts.last_also = pin.get("also", [])
		if int(pin.position) == first_fallen:
			facts.first_item = pin.item_id
			facts.first_also = pin.get("also", [])
		if bool(pin.get("modified", false)):
			facts.modified[int(pin.position)] = true
		if bool(pin.get("unscaled", false)):
			facts.unscaled["pin:%d" % int(pin.position)] = true
	var bases: Dictionary = {"open": [0.0, 1.0], "spare": [20.0, 2.0], "strike": [40.0, 4.0]}
	var state: Dictionary = {"value": bases[category][0], "mult": bases[category][1], "events": [], "future": [], "facts": facts}
	state.events.append({"phase": "category", "category": category, "pin_value": state.value, "mult": state.mult})
	for roll in rolls: # E18-C42: pins a rivet pulled down at the frame's end
		for position in roll.get("riveted", []):
			state.events.append({"phase": "linked", "spot": int(position), "roll": int(roll.roll_index), "pin_value": state.value, "mult": state.mult})
	for roll in rolls: # W21-2: the pins that grew back before the roll, and those a vine pulled down on it
		for kind in ["regrown", "vined"]:
			for position in roll.get(kind, []):
				state.events.append({"phase": "linked", "kind": kind, "spot": int(position), "roll": int(roll.roll_index), "pin_value": state.value, "mult": state.mult})
	var falls: Array = [] # [pin, fall id]: every pin's first fall, then (W21-2) the second falls
	for pin in pins:
		if fallen.has(int(pin.position)):
			falls.append([pin, int(pin.position)])
	for pin in pins:
		if again.has(int(pin.position)):
			var spent: Dictionary = pin.duplicate()
			spent.erase("charge") # its store was released by its first fall
			falls.append([spent, int(pin.position) + AGAIN])
	var granted := _grants(frame, rolls, pins, fallen, order, facts) # fall id -> [[cause, effect index]], one per repeat
	var silenced := 0
	for fall in falls:
		var pin: Dictionary = fall[0]
		var kept := _enter(facts, fall[1])
		var source := "pin:%d" % pin.position
		_apply_effects(state, pin, "fallen", source)
		var causes: Array = []
		for i in int(pin.get("retriggers", 0)):
			causes.append(["", -1])
		causes.append_array(granted.get(fall[1], []))
		if bool(context.get("silence", false)): # E18-C34: Silence stops every repeat
			silenced += mini(causes.size(), MAX_RETRIGGERS)
		else:
			for repeat in range(mini(causes.size(), MAX_RETRIGGERS)):
				facts.retriggers += 1
				_apply_effects(state, pin, "fallen", source, repeat + 1, causes[repeat][0], 0, int(causes[repeat][1]))
		_leave(facts, kept)
	# E18-C29 (P4): a pin that copies a neighbour's Value, once every pin has fallen.
	for fall in falls:
		var kept := _enter(facts, fall[1])
		_copy_neighbour(state, fall[0])
		_leave(facts, kept)
	# E18-C35: the Echo Pin repeats the pin down just before it (its Value and Mult).
	for fall in falls:
		var kept := _enter(facts, fall[1])
		_copy_previous(state, fall[0], pins, order, fall[1])
		_leave(facts, kept)
	facts["silenced"] = silenced # W19-12b: per granted_retriggers counts these too
	if silenced > 0:
		state.events.append({"phase": "rule", "rule": SILENCE, "silenced": silenced, "pin_value": state.value, "mult": state.mult})
	var blocked: int = facts.blocked.size() + facts.second.blocked.size()
	if blocked > 0: # E18-C41: Blast Doors
		state.events.append({"phase": "rule", "rule": BLAST_DOORS, "blocked": blocked, "pin_value": state.value, "mult": state.mult})
	for pin in pins:
		if up.has(int(pin.position)):
			_apply_effects(state, pin, "standing", "pin:%d" % pin.position)
	for roll in rolls:
		_apply_effects(state, roll, "ball", "roll:%d" % roll.roll_index)
	var inside: float = INSIDE_VALUE if rolls.any(func(r): return r.accuracy != "miss") else 0.0
	state.value += inside
	state.mult += accuracy
	state.events.append({"phase": "accuracy", "amount": accuracy, "value_amount": inside, "pin_value": state.value, "mult": state.mult})
	for i in range(frame.charms.size()):
		_apply_charm(state, frame.charms, i, "charm")
	# E18-C29: Royal's rules, after the Charms and before banking.
	if bool(context.get("first_pin_required", false)) and first_fallen != 1:
		var halved: float = float(state.value) * 0.5
		state.events.append({"phase": "rule", "rule": COURT_ORDER, "from": state.value, "first_fallen": first_fallen, "pin_value": halved, "mult": state.mult})
		state.value = halved
	if context.has("mult_cap") and state.mult > float(context.mult_cap):
		state.events.append({"phase": "rule", "rule": MULT_CAP, "from": state.mult, "pin_value": state.value, "mult": float(context.mult_cap)})
		state.mult = float(context.mult_cap)
	var total: float = state.value * state.mult
	if not is_finite(total) or total > MAX_SAFE_SCORE or total < 0:
		return {"ok": false, "errors": ["score exceeds exact supported numeric range"]}
	var score: int = floori(total)
	state.events.append({"phase": "bank", "score": score, "pin_value": state.value, "mult": state.mult})
	var share := _bank_share(state, frame.charms, score) # E18-C50: a share of the Autumn frame's points
	score += share
	if score > MAX_SAFE_SCORE:
		return {"ok": false, "errors": ["score exceeds exact supported numeric range"]}
	var floored := false
	if match_target > 0 and not bool(context.get("floor_used", false)): # E18-C42: a bank floor, once a match
		var floor_at := _bank_floor(frame.charms, facts)
		if not floor_at.is_empty() and score < share_of(match_target, int(floor_at.percent)):
			var raised := share_of(match_target, int(floor_at.percent))
			var event := {"phase": "floor", "source": floor_at.source, "effect_index": floor_at.index, "percent": int(floor_at.percent), "from": score, "score": raised,
				"target": match_target, "pin_value": state.value, "mult": state.mult}
			if floor_at.has("copy_of"):
				event["copy_of"] = floor_at.copy_of
				event["copy_slot"] = floor_at.copy_slot
			state.events.append(event)
			score = raised
			floored = true
	# Explicit after-bank effects are gathered in the same stable owner order.
	for pin in pins:
		_apply_effects(state, pin, "after_bank", "pin:%d" % pin.position)
	for roll in rolls:
		_apply_effects(state, roll, "after_bank", "roll:%d" % roll.roll_index)
	for i in range(frame.charms.size()):
		_apply_charm(state, frame.charms, i, "after_bank")
	for effect in state.future:
		state.events.append(effect.duplicate(true))
	var out := {"ok": true, "schema_version": int(frame.schema_version), "category": category, "pin_value": state.value,
		"mult": state.mult, "score": score, "events": state.events, "future_effects": state.future,
		"strike_streak": facts.streak, "retriggers": facts.retriggers,
		"facts": {"leave": facts.leave, "last_fallen": facts.last_fallen, "first_fallen": facts.first_fallen, "accurate": facts.accurate, "behind": facts.behind,
			"match_score": int(context.get("match_score", 0)), "match_target": match_target, "lane": facts.lane}}
	if not facts.match_banks.is_empty(): # E18-C42: what the previous frame banked, for the log
		out.facts["prev_bank"] = int(facts.match_banks[-1])
	for kind in ["honeyed", "regrown"]: # E18-C54: for the Career's counts
		if _count(kind, {}, facts) > 0:
			out.facts[kind] = _count(kind, {}, facts)
	if floored:
		out["floored"] = true
	if share > 0:
		out["share"] = share
	return out

## W21-2 (E18-C48): the rack spots standing after a frame's rolls, as a set: a pin that
## fell is down unless it grew back and has not fallen since.
static func standing_after(rolls: Array) -> Dictionary:
	var down := {}
	var ordered := rolls.duplicate()
	ordered.sort_custom(func(a, b): return int(a.roll_index) < int(b.roll_index))
	for roll in ordered:
		for position in roll.get("regrown", []):
			down.erase(int(position))
		for position in roll.fallen_positions:
			down[int(position)] = true
	var up := {}
	for position in range(1, 11):
		if not down.has(position):
			up[position] = true
	return up

## W21-2: whether a pin's fall on this roll is its second of the frame, and that fall's id.
static func _second(roll: Dictionary, position: int, again: Dictionary) -> bool:
	return int(roll.roll_index) == 2 and again.has(position)

static func _fall_id(roll: Dictionary, position: int, again: Dictionary) -> int:
	return position + AGAIN if _second(roll, position, again) else position

## W21-2: the pin facts that belong to a fall, by spot or by "pin:N" source.
const FALL_FACTS := {"fallen_at": false, "faded": true, "blocked": true, "toppled": true, "direct": false, "blasted": false}

## W21-2: while a regrown pin's second fall is judged, its spot reads that fall's facts
## (roll 2 felled it, and how). Returns what _leave puts back; nothing for a first fall.
static func _enter(facts: Dictionary, id: int) -> Dictionary:
	if id <= AGAIN or facts.now.has(id - AGAIN):
		return {}
	var position := id - AGAIN
	var kept := {"spot": position}
	facts.now[position] = true
	for key in FALL_FACTS:
		var at: Variant = "pin:%d" % position if FALL_FACTS[key] else position
		if facts[key].has(at):
			kept[key] = facts[key][at]
			facts[key].erase(at)
		if key == "fallen_at":
			facts[key][at] = 2
		elif facts.second.get(key, {}).has(at):
			facts[key][at] = facts.second[key][at]
	return kept

static func _leave(facts: Dictionary, kept: Dictionary) -> void:
	if kept.is_empty():
		return
	facts.now.erase(kept.spot)
	for key in FALL_FACTS:
		var at: Variant = "pin:%d" % kept.spot if FALL_FACTS[key] else kept.spot
		facts[key].erase(at)
		if kept.has(key):
			facts[key][at] = kept[key]

## W21-2: whether the fall being judged is the pin's second (`second`) or its first; any
## fall for a pin that fell once, and for effects that are not a fall's.
static func _that_fall(effect: Dictionary, facts: Dictionary, position: int, second: bool) -> bool:
	return effect.get("trigger") != "fallen" or not facts.again.has(position) or facts.now.has(position) == second

## W20-10 (E18-C47): the run's blast store after a frame: each blast adds one, at most
## POWDER_MAX; a frame without a blast takes one away, never below 0.
static func powder_after(before: int, blasts: int) -> int:
	return mini(before + blasts, POWDER_MAX) if blasts > 0 else maxi(before - 1, 0)

## E18-C42: `percent` of a match target, rounded up (Pressure Gauge's needle is 20).
static func share_of(target: int, percent: int) -> int:
	return (target * percent + 99) / 100

## E18-C42: the highest bank floor a Charm holds this frame ({} when none): each Charm in
## slot order, a copy Charm with what it copies, a frozen one with nothing.
static func _bank_floor(charms: Array, facts: Dictionary) -> Dictionary:
	var best := {}
	for i in charms.size():
		if _off(charms, i, facts):
			continue
		var owners := [charms[i]]
		if is_copy(charms[i]) and copy_target(charms, i) >= 0:
			owners.append(charms[copy_target(charms, i)])
		for k in owners.size():
			var charm := _at_slot(owners[k], i)
			for index in charm.effects.size():
				var effect: Dictionary = charm.effects[index]
				if effect.op != "bank_floor" or effect.trigger != "charm" or not _holds(effect, facts, charm):
					continue
				if best.is_empty() or int(effect.amount) > int(best.percent):
					best = {"percent": int(effect.amount), "source": "charm:%d" % (i + 1), "index": index}
					if k > 0:
						best["copy_of"] = owners[k].item_id
						best["copy_slot"] = copy_target(charms, i) + 1
	return best

## E18-C50 (Winter Store): what the Charms' `bank_share`s add to a frame that banked `score`,
## each Charm in slot order, a copy Charm with what it copies, one that does nothing with
## nothing. Each writes its event.
static func _bank_share(state: Dictionary, charms: Array, score: int) -> int:
	var added := 0
	for i in charms.size():
		if _off(charms, i, state.facts):
			continue
		var owners := [charms[i]]
		if is_copy(charms[i]) and copy_target(charms, i) >= 0:
			owners.append(charms[copy_target(charms, i)])
		for k in owners.size():
			var charm := _at_slot(owners[k], i)
			for index in charm.effects.size():
				var effect: Dictionary = charm.effects[index]
				if effect.op != "bank_share" or effect.trigger != "charm" or not _holds(effect, state.facts, charm):
					continue
				var amount := int(state.facts.harvest) * int(effect.amount) / 100
				if amount <= 0:
					continue
				var event := {"phase": "share", "source": "charm:%d" % (i + 1), "effect_index": index, "percent": int(effect.amount), "harvest": int(state.facts.harvest),
					"amount": amount, "from": score + added, "score": score + added + amount, "pin_value": state.value, "mult": state.mult}
				if k > 0:
					event["copy_of"] = owners[k].item_id
					event["copy_slot"] = copy_target(charms, i) + 1
				state.events.append(event)
				added += amount
	return added

## Every repeat this frame grants, by the pin repeated: [cause, effect index] each,
## in owner order (rolls, pins, Charms). E18-C35: a retrigger's `target` (see
## RETRIGGER_TARGETS) and `limit`; a roll's `retrigger_bonus` adds repeats to the
## first pin its retriggers reach; a frozen Charm grants nothing, a copy Charm grants
## what it copies. A pin must have fallen to be repeated.
static func _grants(frame: Dictionary, rolls: Array, pins: Array, fallen: Dictionary, order: Array, facts: Dictionary) -> Dictionary:
	var granted := {}
	for roll in rolls:
		var bonus := 0
		for effect in roll.effects:
			if effect.op == "retrigger_bonus" and _holds(effect, facts, roll):
				bonus += int(effect.amount)
		for index in roll.effects.size():
			var effect: Dictionary = roll.effects[index]
			if effect.op != "retrigger" or not _holds(effect, facts, roll):
				continue
			var on: Dictionary = rolls[0] if String(effect.get("target", "")) == "first_roll" else roll
			for spot in _roll_targets(effect, roll, rolls):
				var target := _fall_id(on, spot, facts.again)
				if fallen.has(spot):
					_grant(granted, target, "roll:%d" % roll.roll_index, index, int(effect.amount) + bonus)
					bonus = 0
	for pin in pins:
		for id in [int(pin.position), int(pin.position) + AGAIN]: # W21-2: each fall repeats the next one
			var at := order.find(id)
			if at < 0 or at + 1 >= order.size():
				continue
			var kept := _enter(facts, id)
			for index in pin.effects.size():
				var effect: Dictionary = pin.effects[index]
				if effect.op == "retrigger" and effect.trigger == "fallen" and _holds(effect, facts, pin):
					_grant(granted, int(order[at + 1]), "pin:%d" % int(pin.position), index, int(effect.amount))
			_leave(facts, kept)
	for i in frame.charms.size():
		if _off(frame.charms, i, facts):
			continue
		var owners := [frame.charms[i]]
		if is_copy(frame.charms[i]) and copy_target(frame.charms, i) >= 0:
			owners.append(frame.charms[copy_target(frame.charms, i)])
		for owner in owners:
			var charm := _at_slot(owner, i)
			for index in charm.effects.size():
				var effect: Dictionary = charm.effects[index]
				if effect.op != "retrigger" or effect.trigger != "charm" or not _holds(effect, facts, charm):
					continue
				var ending := String(effect.get("target", "first_fallen")) == "last_fallen"
				var target := int(facts.last_fallen if ending else facts.first_fallen)
				if fallen.has(target):
					if ending and bool(facts.last_second):
						target += AGAIN
					_grant(granted, target, "charm:%d" % (i + 1), index, int(effect.amount))
	return granted

static func _grant(granted: Dictionary, position: int, cause: String, index: int, times: int) -> void:
	for i in times:
		granted[position] = granted.get(position, []) + [[cause, index]]

## The pins a roll's retrigger repeats (E18-C35), each once per `amount`.
static func _roll_targets(effect: Dictionary, roll: Dictionary, rolls: Array) -> Array:
	var limit := int(effect.get("limit", 10))
	match String(effect.get("target", "first_direct")):
		"last_fallen":
			return [int(roll.get("last_fallen", 0))]
		"direct":
			return Array(roll.get("direct", [int(roll.get("first_direct", 0))])).map(func(p): return int(p)).slice(0, limit)
		"first_roll":
			for first in rolls:
				if int(first.roll_index) == 1:
					return _order(first).slice(0, limit)
			return []
	return [int(roll.get("first_direct", 0))]

## A roll's pins in knockdown order (E18-C35's `order`; by spot for a frame without it).
static func _order(roll: Dictionary) -> Array:
	var listed: Array = roll.get("order", [])
	if listed.is_empty():
		listed = roll.fallen_positions.duplicate()
		listed.sort()
	return listed.map(func(p): return int(p))

## A Charm's effects for a trigger, then, for a copy Charm, the copied Charm's (E18-C21).
## E18-C29: each Charm is judged at its own slot (`slot`), a copy at the copy's.
static func _apply_charm(state: Dictionary, charms: Array, i: int, trigger: String) -> void:
	var source := "charm:%d" % (i + 1)
	if i == 0 and bool(state.facts.frozen): # E18-C34: Charm Freeze
		if trigger == "charm":
			state.events.append({"phase": "rule", "rule": CHARM_FREEZE, "charm": charms[0].item_id, "pin_value": state.value, "mult": state.mult})
		return
	if bool(charms[i].get("asleep", false)): # E18-C49: Hibernation
		if trigger == "charm":
			state.events.append({"phase": "rule", "rule": HIBERNATION, "charm": charms[i].item_id, "pin_value": state.value, "mult": state.mult})
		return
	_apply_effects(state, _at_slot(charms[i], i), trigger, source)
	if not is_copy(charms[i]):
		return
	var target := copy_target(charms, i)
	if target >= 0:
		_apply_effects(state, _at_slot(charms[target], i), trigger, source, 0, "", target + 1)

## Whether the Charm at slot i (0-based) does nothing this frame: the leftmost under Charm
## Freeze, or one asleep under Hibernation.
static func _off(charms: Array, i: int, facts: Dictionary) -> bool:
	return (i == 0 and bool(facts.frozen)) or bool(charms[i].get("asleep", false))

static func _at_slot(charm: Dictionary, i: int) -> Dictionary:
	var out := charm.duplicate()
	out["slot"] = i + 1
	return out

## P4 (E18-C29): the owner adds the most Value one fallen neighbour added this frame.
static func _copy_neighbour(state: Dictionary, pin: Dictionary) -> void:
	var source := "pin:%d" % int(pin.position)
	for index in pin.effects.size():
		var effect: Dictionary = pin.effects[index]
		if effect.op != "copy_neighbour" or effect.trigger != "fallen" or not _holds(effect, state.facts, pin):
			continue
		var best := 0.0
		var from := 0
		for q in NEIGHBOURS.get(int(pin.position), []):
			if state.facts.fallen_at.has(int(q)) and float(state.facts.added.get(int(q), 0.0)) > best:
				best = float(state.facts.added[int(q)])
				from = int(q)
		if from == 0:
			continue
		var event := {"phase": "fallen", "source": source, "op": "add_value", "amount": best, "scope": effect.scope, "repeat": 0,
			"effect_index": index, "copy_spot": from}
		if state.facts.now.has(int(pin.position)): # W21-2: a regrown pin's second fall
			event["regrown"] = true
		_decree(event, state.facts)
		if float(state.facts.pin_value_scale) < 1.0 and not state.facts.unscaled.has(source):
			event["dulled_from"] = best
			event.amount = floorf(best * float(state.facts.pin_value_scale))
		_odd_pins(event, state.facts, source)
		_fade(event, state.facts, source)
		_topple(event, state.facts, source)
		_block(event, state.facts, source)
		state.value += event.amount
		event["pin_value"] = state.value
		event["mult"] = state.mult
		state.events.append(event)

## E18-C35 (the Echo Pin): the owner repeats the basic Value and Mult effects (add_value,
## add_mult) of the pin that fell just before it in the frame's knockdown order, judged as
## that pin's conditions; nothing when it fell first. The Values are the owner's own
## (Royal Decree, Dull Pins and Fading judge the owner's spot), with `echo_spot`.
static func _copy_previous(state: Dictionary, pin: Dictionary, pins: Array, order: Array, id: int) -> void:
	var echo := -1
	for index in pin.effects.size():
		if echo < 0 and pin.effects[index].op == "copy_previous" and pin.effects[index].trigger == "fallen" and _holds(pin.effects[index], state.facts, pin):
			echo = index
	if echo < 0:
		return
	var at := order.find(id)
	if at <= 0:
		return
	var before := int(order[at - 1]) # W21-2: that fall's facts too, if it was a second one
	for other in pins:
		if int(other.position) != (before - AGAIN if before > AGAIN else before):
			continue
		var kept := _enter(state.facts, before)
		var basic: Dictionary = other.duplicate()
		basic.effects = other.effects.filter(func(e): return e.op in ["add_value", "add_mult"])
		var from: int = state.events.size()
		_apply_effects(state, basic, "fallen", "pin:%d" % int(pin.position))
		for event in state.events.slice(from):
			event["echo_spot"] = int(other.position)
			event.effect_index = echo
		_leave(state.facts, kept)

## E18-C32: Royal Decree doubles a Value its spot's pin adds (before Dull Pins).
static func _decree(event: Dictionary, facts: Dictionary) -> void:
	if int(facts.decree) > 0 and String(event.source) == "pin:%d" % int(facts.decree):
		event["decreed_from"] = event.amount
		event.amount = float(event.amount) * 2.0

## ASTRA-ENDLESS, Odd Pins Only (an Endless Checkpoint rule): a Value an even-numbered
## pin adds is 0 (before Fading, which then has nothing to halve).
static func _odd_pins(event: Dictionary, facts: Dictionary, source: String) -> void:
	if "boss_rule.odd_pins_only" in facts.rival_rules and int(source.get_slice(":", 1)) % 2 == 0:
		event.amount = 0

## Fading (E18-C34): a Value a pin felled by roll 1 adds is halved, rounded down.
static func _fade(event: Dictionary, facts: Dictionary, source: String) -> void:
	if facts.faded.has(source):
		event["faded_from"] = event.amount
		event.amount = floorf(float(event.amount) * FADING_SCALE)

## E18-C42 (the Wrecking Ball): a Value a pin its roll toppled adds keeps the roll's share.
static func _topple(event: Dictionary, facts: Dictionary, source: String) -> void:
	if facts.toppled.has(source):
		event["toppled_from"] = event.amount
		event["toppled_share"] = int(facts.toppled[source])
		event.amount = floorf(float(event.amount) * float(facts.toppled[source]) / 100.0)

## Blast Doors (E18-C41): a Value a pin another pin toppled adds is 0. W20-9: so is every
## Value the Powder Keg's pin adds this frame (`keg_from`).
static func _block(event: Dictionary, facts: Dictionary, source: String) -> void:
	if facts.blocked.has(source):
		event["blocked_from"] = event.amount
		event.amount = 0.0
	if int(facts.get("keg", 0)) > 0 and source == "pin:%d" % int(facts.keg) and float(event.amount) != 0.0:
		event["keg_from"] = event.amount
		event.amount = 0.0

## True for a Charm whose effect copies a neighbour Charm (right, or E18-C35's left).
static func is_copy(charm: Dictionary) -> bool:
	return charm.get("effects", []).any(func(e): return e is Dictionary and e.get("op") in ["copy_right", "copy_left"])

## The slot (0-based) a copy Charm at slot i copies: the first Charm on its side (right;
## E18-C35's Reflection, left) that is not itself a copy, so there is no copy of a copy;
## -1 when the row runs out. A frozen Charm can be copied (Charm Freeze stops only its slot).
static func copy_target(charms: Array, i: int) -> int:
	var step := -1 if charms[i].get("effects", []).any(func(e): return e is Dictionary and e.get("op") == "copy_left") else 1
	var j := i + step
	while j >= 0 and j < charms.size() and is_copy(charms[j]):
		j += step
	return j if j >= 0 and j < charms.size() else -1

## Every condition key must hold for this frame.
static func _holds(effect: Dictionary, facts: Dictionary, owner: Dictionary = {}) -> bool:
	var condition: Dictionary = effect.get("condition", {})
	for key in condition:
		var wanted: Variant = condition[key]
		match key:
			"category":
				if facts.category not in wanted: return false
			"match_frame":
				if facts.match_frame != int(wanted): return false
			"standing_count":
				if facts.standing_count != int(wanted): return false
			"curved", "all_house":
				if bool(facts[key]) != bool(wanted): return false
			"streak_min":
				if facts.streak < int(wanted): return false
			"leave_min":
				if facts.leave < int(wanted): return false
			"behind":
				if facts.behind != bool(wanted): return false
			"last_fallen":
				# E18-C35: a rack spot too (1: the head pin fell last).
				var last: int = facts.last_fallen
				var ended: bool = (last == int(wanted)) if not wanted is String else (int(owner.get("position", 0)) == last and _that_fall(effect, facts, last, bool(facts.last_second)) if wanted == "self" else facts.last_item == wanted or wanted in facts.last_also)
				if last == 0 or not ended: return false
			"first_fallen":
				# DC-R1: a rack spot (1 = the head pin) as well as "self" or a pin item id.
				var first: int = facts.first_fallen
				var led: bool = (first == int(wanted)) if not wanted is String else (int(owner.get("position", 0)) == first and _that_fall(effect, facts, first, false) if wanted == "self" else facts.first_item == wanted or wanted in facts.first_also)
				if first == 0 or not led: return false
			"at":
				if int(owner.get("position", 0)) not in wanted.map(func(p): return int(p)): return false
			"slot":
				var slot := int(owner.get("slot", 0))
				if slot == 0 or slot != (1 if wanted == "leftmost" else int(facts.charm_count)): return false
			"rebounded", "left_side", "accurate", "gutter":
				var did: bool = bool(facts.rolls.get(int(owner.roll_index), {}).get(key, false)) if owner.has("roll_index") \
					else facts.rolls.values().any(func(r): return r[key])
				if did != bool(wanted): return false
			"lane":
				if facts.lane not in wanted.map(func(l): return lane_id(String(l))): return false
			"rule":
				if not wanted.any(func(r): return r in facts.rival_rules): return false
			"modified_min":
				if facts.modified.size() < int(wanted): return false
			"unmodified":
				var bare: bool = facts.modified.is_empty() and not facts.rolls.values().any(func(r): return bool(r.get("modified", false)))
				if bare != bool(wanted): return false
			"all_neighbours_fallen":
				var around: Array = NEIGHBOURS.get(int(owner.get("position", 0)), [])
				var all_down: bool = not around.is_empty() and around.all(func(q): return facts.fallen_at.has(int(q)))
				if all_down != bool(wanted): return false
			"linked_fallen":
				# SPREAD-2: the pin and its linked spot, down in the same roll.
				var own := int(owner.get("position", 0))
				var together: bool = wanted is int and facts.fallen_at.has(own) and facts.fallen_at.has(int(wanted)) \
					and (int(facts.fallen_at[own]) == int(facts.fallen_at[int(wanted)]) or (int(facts.fallen_at[own]) == 2 and facts.again.has(int(wanted)))) # W21-2: its second fall too
				if not together: return false
			"all_direct": # E18-C42: every pin that fell, the ball's own (Clean Hit)
				if bool(facts.all_direct) != bool(wanted): return false
			"felled_direct": # E18-C42: the owner pin, knocked down by its roll's ball itself
				if facts.direct.has(int(owner.get("position", 0))) != bool(wanted): return false
			"felled_blast": # W20-6: the owner pin, felled by a blast
				if facts.blasted.has(int(owner.get("position", 0))) != bool(wanted): return false
			"heavy_ball": # W20-6: the roll's ball (elsewhere the frame's first roll's) above standard
				if (_roll_mass(owner, facts) > 1.0 + MASS_EPSILON) != bool(wanted): return false
			"heavy_pin": # W20-6: the owner pin heavier than Wood
				if (float(facts.pin_mass.get(int(owner.get("position", 0)), 1.0)) > 1.0 + MASS_EPSILON) != bool(wanted): return false
			"overheat":
				var hot: bool = bool(facts.rolls.get(int(owner.roll_index), {}).get("overheat", false)) if owner.has("roll_index") \
					else facts.rolls.values().any(func(r): return bool(r.overheat))
				if hot != bool(wanted): return false
			"prev_bank_min", "prev_bank_under":
				# E18-C42: the previous frame of this match against a share of its target.
				if int(facts.target) <= 0 or facts.match_banks.is_empty(): return false
				var met: bool = int(facts.match_banks[-1]) >= share_of(int(facts.target), int(wanted))
				if met != (key == "prev_bank_min"): return false
			"match_kind":
				if facts.match_kind not in wanted: return false
			"felled_roll": # E18-C35: the roll that knocked the owner pin down
				if int(facts.fallen_at.get(int(owner.get("position", 0)), 0)) != int(wanted): return false
			"honeyed": # W21-2: the owner pin's honey (gone by a second fall); elsewhere any pin's
				var sticky: bool = (facts.honey.has(int(owner.position)) and _that_fall(effect, facts, int(owner.position), false)) if owner.has("position") else not facts.honey.is_empty()
				if sticky != bool(wanted): return false
			"regrown": # W21-2: the owner pin's second fall, or that it grew back; elsewhere any pin did
				var back: bool = not facts.regrown.is_empty()
				if owner.has("position"):
					back = facts.now.has(int(owner.position)) if effect.get("trigger") == "fallen" else facts.regrown.has(int(owner.position))
				if back != bool(wanted): return false
			"season": # E18-C50: the frame's, or an evergreen pin's own
				if String(facts.seasons.get(int(owner.get("position", 0)), facts.season)) not in wanted: return false
			"growth_min":
				if int(owner.get("growth", 0)) < int(wanted): return false
			"nth_fall": # E18-C50: a pin's growth counts its falls before this frame
				if (int(owner.get("growth", 0)) + (2 if facts.now.has(int(owner.get("position", 0))) else 1)) % int(wanted) != 0: return false
			"chance": # E18-C50: this fall's own draw
				var draws: Array = facts.luck.get(int(owner.get("position", 0)), [])
				var nth := 1 if facts.now.has(int(owner.get("position", 0))) else 0
				if nth >= draws.size() or int(draws[nth]) >= int(wanted): return false
			"felled_curved", "first_hit":
				# A pin's own facts: the roll that knocked the owner down.
				var by: Dictionary = facts.rolls.get(int(facts.fallen_at.get(int(owner.get("position", 0)), 0)), {})
				var holds: bool = not by.is_empty() and (bool(by.curved) if key == "felled_curved" else int(by.first_direct) == int(owner.get("position", 0)))
				if holds != bool(wanted): return false
	return true

## W20-6: the thrown ball's mass a mass count or condition reads: on a roll's own effects
## that roll's; elsewhere the frame's first roll's.
static func _roll_mass(owner: Dictionary, facts: Dictionary) -> float:
	return float(facts.rolls.get(int(owner.get("roll_index", 1)), {}).get("mass", 1.0))

## A lane condition's catalogue id (the campaign's short names read as theirs).
static func lane_id(lane: String) -> String:
	return LANE_ALIASES.get(lane, lane)

## The count a `per` effect scales by, from this frame's facts or its owner.
static func _count(per: String, owner: Dictionary, facts: Dictionary) -> int:
	var kind := per.get_slice(":", 0)
	var item_id := per.get_slice(":", 1) if per.contains(":") else ""
	match kind:
		"growth": return int(owner.get("growth", 0))
		"retriggers": return int(facts.retriggers)
		"granted_retriggers": return int(facts.retriggers) + int(facts.get("silenced", 0)) # W19-12b
		"accurate": return int(facts.accurate)
		"fallen_at":
			return Array(per.get_slice(":", 1).split(",")).filter(func(p): return facts.fallen_at.has(int(p))).size()
		"modified":
			return facts.modified.size()
		"materials": # E18-C28
			return facts.fallen.size() + facts.also_fallen.keys().filter(func(id): return not facts.fallen.has(id)).size() # E18-C50: a graft's too
		"years": # E18-C50: the thrown card's in the deck
			return int(owner.get("years", 0))
		"rooted":
			return int(owner.get("rooted", 0))
		"spot":
			return int(owner.get("position", 0))
		"toppled_rising":
			var n := int(facts.rolls.get(int(owner.roll_index), {}).get("toppled", 0)) if owner.has("roll_index") else int(facts.toppled_falls)
			return n * (n + 1) / 2
		"mended":
			return facts.modified.size() if RUST in facts.rival_rules else 0
		"sold":
			return int(facts.sold)
		"money": # E18-C31: the run's money before this frame
			return int(facts.money)
		"rows_cleared": # E18-C32: rows whose every spot fell
			return ROWS.filter(func(row): return row.all(func(p): return facts.fallen_at.has(p))).size()
		"direct": # E18-C42: a roll's own direct pins; elsewhere the frame's
			return int(facts.rolls.get(int(owner.roll_index), {}).get("direct", 0)) if owner.has("roll_index") else int(facts.directs)
		"charge": # E18-C42: the owner pin's store
			return int(owner.get("charge", 0))
		# W20-6 (E18-C43): blasts and mass.
		"blasted":
			return int(facts.rolls.get(int(owner.roll_index), {}).get("blasted", 0)) if owner.has("roll_index") else int(facts.blast_falls)
		"honeyed": # W21-2: the honeyed pins that fell
			return facts.honey.keys().filter(func(p): return facts.fallen_at.has(p)).size()
		"regrown": # W21-2: the regrown pins that fell again
			return facts.again.size()
		"blasts":
			return int(facts.rolls.get(int(owner.roll_index), {}).get("blasts", 0)) if owner.has("roll_index") else int(facts.blasts)
		"mass_above", "mass_below":
			var off := _roll_mass(owner, facts) - 1.0
			if kind == "mass_below":
				off = -off
			return int(floor(off * 10.0 + MASS_EPSILON)) if off > MASS_EPSILON else 0
		"heavy_pins", "light_pins":
			var n := 0
			for position in facts.pin_mass:
				var mass := float(facts.pin_mass[position])
				n += 1 if (mass > 1.0 + MASS_EPSILON if kind == "heavy_pins" else mass < 1.0 - MASS_EPSILON) else 0
			return n
		"heavy_direct":
			if owner.has("roll_index"):
				return int(facts.rolls.get(int(owner.roll_index), {}).get("heavy_direct", 0))
			var n := 0
			for r in facts.rolls.values():
				n += int(r.get("heavy_direct", 0))
			return n
		"heat":
			return int(facts.rolls.get(int(owner.get("roll_index", 0)), {}).get("heat", 0)) if owner.has("roll_index") else 0
		"powder": # W20-10: the run's blast store, this frame's blasts counted
			return powder_after(int(facts.powder_before), int(facts.blasts))
		"bank_streak": # E18-C42: earlier frames in a row that banked at least the share
			if int(facts.target) <= 0:
				return 0
			var least := share_of(int(facts.target), int(per.get_slice(":", 1)))
			var n := 0
			for i in range(facts.match_banks.size() - 1, -1, -1):
				if int(facts.match_banks[i]) < least:
					break
				n += 1
			return n
		"second_roll": # E18-C35: the pins the frame's second roll knocked down
			return int(facts.rolls.get(2, {}).get("fallen", 0))
		"fallen_roll":
			return int(facts.rolls.get(int(owner.get("roll_index", 0)), {}).get("fallen", 0)) if owner.has("roll_index") else 0
		"fallen_neighbours", "standing_neighbours", "modified_neighbours":
			var n := 0
			for q in NEIGHBOURS.get(int(owner.get("position", 0)), []):
				match kind:
					"fallen_neighbours": n += 1 if facts.fallen_at.has(int(q)) else 0
					"standing_neighbours": n += 1 if facts.up.has(int(q)) else 0
					"modified_neighbours": n += 1 if facts.modified.has(int(q)) else 0
			return n
		"fallen", "standing":
			var bucket: Dictionary = facts[kind]
			if not item_id.is_empty():
				return int(bucket.get(item_id, 0)) + int(facts["also_" + kind].get(item_id, 0))
			var n := 0
			for id in bucket:
				n += int(bucket[id])
			return n
	return 0

## copy_slot (E18-C21): the 1-based slot of the Charm a copy Charm is copying (0: none);
## its growth effects stay with the original.
## cause_effect (E18-C35): the index of the effect, in the cause's owner, that granted a repeat.
static func _apply_effects(state: Dictionary, owner: Dictionary, trigger: String, source: String, repeat: int = 0, cause: String = "", copy_slot: int = 0, cause_effect: int = -1) -> void:
	var effects: Array = owner.effects
	for index in effects.size():
		var effect: Dictionary = effects[index]
		if effect.trigger != trigger or effect.op in STRUCTURAL:
			continue
		var op: String = effect.op
		if repeat > 0 and op in DEFERRED:
			continue
		if copy_slot > 0 and op == "grow_value":
			continue
		if not _holds(effect, state.facts, owner):
			continue
		var amount: float = effect.amount
		var event: Dictionary = {"phase": trigger, "source": source, "op": op,
			"amount": amount, "scope": effect.scope, "repeat": repeat, "effect_index": index}
		if effect.has("per"):
			var count := _count(effect.per, owner, state.facts)
			if effect.has("per_every"):
				count = count / int(effect.per_every)
			if effect.has("per_max"):
				count = mini(count, int(effect.per_max))
			if count <= 0:
				continue
			event.amount = amount * count
			if op == "multiply_mult": # E18-C50: ×1 and per_step more for each
				event.amount = roundf((amount + float(effect.per_step) * count) * 1000.0) / 1000.0
				event["per_step"] = float(effect.per_step)
			event["per"] = effect.per
			event["count"] = count
			event["base"] = amount
			for key in ["per_every", "per_max"]:
				if effect.has(key): event[key] = int(effect[key])
		if op == "add_value":
			_decree(event, state.facts)
		if op == "add_value" and source.begins_with("pin:") and float(state.facts.pin_value_scale) < 1.0 and not state.facts.unscaled.has(source):
			event["dulled_from"] = event.amount
			event.amount = floorf(float(event.amount) * float(state.facts.pin_value_scale))
		if op == "add_value" and source.begins_with("pin:"):
			_odd_pins(event, state.facts, source)
			_fade(event, state.facts, source)
			_topple(event, state.facts, source)
			_block(event, state.facts, source)
		if effect.has("condition"):
			event["condition"] = effect.condition.duplicate(true)
			if effect.condition.has("season") and owner.has("season"): # E18-C50: judged in its own season
				event["evergreen"] = true
		if trigger == "fallen" and not state.facts.now.is_empty() and state.facts.now.has(int(owner.get("position", 0))): # W21-2: a regrown pin's second fall
			event["regrown"] = true
		if effect.has("into"):
			event["into"] = effect.into
		if not cause.is_empty():
			event["cause"] = cause
			if cause_effect >= 0:
				event["cause_effect"] = cause_effect
		if copy_slot > 0:
			event["copy_of"] = owner.item_id
			event["copy_slot"] = copy_slot
		if op in DEFERRED:
			event.phase = "after_bank"
			event["trigger"] = trigger
			state.future.append(event)
			continue
		if op == "add_value" and trigger == "fallen" and source.begins_with("pin:"):
			# P4: what each pin added, before Dull Pins (a copy copies the full Value).
			var spot := int(source.trim_prefix("pin:"))
			state.facts.added[spot] = float(state.facts.added.get(spot, 0.0)) + float(event.get("dulled_from", event.get("faded_from", event.get("toppled_from", event.get("blocked_from", event.get("keg_from", event.amount))))))
		match op:
			"add_value": state.value += event.amount
			"add_mult": state.mult += event.amount
			"multiply_mult": state.mult *= event.amount
			"lose_mult": state.mult = minf(state.mult, maxf(state.mult - event.amount, 1.0))
			"lose_value": state.value = minf(state.value, maxf(state.value - event.amount, 0.0)) # W20-10
		event["pin_value"] = state.value
		event["mult"] = state.mult
		state.events.append(event)

static func validate(frame: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var v2: bool = frame.get("schema_version") is int or frame.get("schema_version") is float
	v2 = v2 and int(frame.schema_version) == 2
	_unknown_keys(frame, ["schema_version", "pins", "rolls", "charms"] + (["context"] if v2 else []), errors)
	if not _integer_between(frame.get("schema_version"), 1, 2):
		errors.append("frame.schema_version must be 1 or 2")
	for key in ["pins", "rolls", "charms"]:
		if not frame.get(key) is Array:
			errors.append("frame.%s must be an array" % key)
	if frame.has("context"):
		var context: Variant = frame.context
		if not context is Dictionary:
			errors.append("frame.context must be an object")
		else:
			_unknown_keys(context, ["match_frame", "strike_streak", "match_score", "match_target", "lane_condition", "pin_value_scale", "rival_rules", "sold_count", "money",
				"decree", "single_roll", "first_pin_required", "mult_cap", "silence", "charm_freeze", "fading", "direct_only", "match_banks", "match_kind", "floor_used", "keg", "powder", "season", "harvest"], errors)
			if context.has("season") and not context.season in Seasons.ORDER: # E18-C50
				errors.append("context.season is spring, summer, autumn or winter")
			if context.has("harvest") and not _integer_between(context.harvest, 0, 1000000000000):
				errors.append("context.harvest is what the last Autumn frame banked")
			for key in ["single_roll", "first_pin_required", "silence", "charm_freeze", "fading", "direct_only", "floor_used"]:
				if context.has(key) and typeof(context[key]) != TYPE_BOOL:
					errors.append("context.%s must be a boolean" % key)
			if context.has("mult_cap") and not _integer_between(context.mult_cap, 1, 9007199254740991):
				errors.append("context.mult_cap must be a whole Mult of at least 1")
			if context.has("sold_count") and not _integer_between(context.sold_count, 0, 100000):
				errors.append("context.sold_count is a whole count")
			if context.has("money") and not _integer_between(context.money, 0, 1000000000):
				errors.append("context.money is whole dollars held")
			# E18-C42: this match's earlier frames, what each banked; and the kind of match.
			if context.has("match_banks") and (not context.match_banks is Array or context.match_banks.size() > 100 or not context.match_banks.all(func(b): return _integer_between(b, 0, 1000000000000))):
				errors.append("context.match_banks lists the whole scores this match's earlier frames banked")
			if context.has("match_kind") and not context.match_kind in MATCH_KINDS:
				errors.append("context.match_kind is opener, feature, boss, practice or checkpoint")
			if context.has("decree") and not _integer_between(context.decree, 1, 10):
				errors.append("context.decree is a rack spot, 1..10")
			if context.has("powder") and not _integer_between(context.powder, 0, POWDER_MAX): # W20-10: the run's blast store
				errors.append("context.powder is the run's blast store, 0..%d" % POWDER_MAX)
			if context.has("keg") and not _integer_between(context.keg, 1, 10): # W20-9: the Powder Keg's spot
				errors.append("context.keg is a rack spot, 1..10")
			if context.has("rival_rules") and (not context.rival_rules is Array or not context.rival_rules.all(func(r): return _valid_id(r, "boss_rule."))):
				errors.append("context.rival_rules lists boss rule ids")
			if context.has("pin_value_scale") and not (_number(context.pin_value_scale) and float(context.pin_value_scale) > 0.0 and float(context.pin_value_scale) <= 1.0):
				errors.append("context.pin_value_scale must be a number in (0, 1]")
			if context.has("lane_condition") and not _lane_name(context.lane_condition):
				errors.append("context.lane_condition must be a lane condition id")
			for key in ["match_score", "match_target"]:
				if not _integer_between(context.get(key, 0), 0, 9007199254740991):
					errors.append("context.%s must be a whole score" % key)
			# UI-39: up to 10 (the practice lane's games are ten frames; matches are 1..8).
			if not _integer_between(context.get("match_frame", 1), 1, 10):
				errors.append("context.match_frame must be 1..10")
			if not _integer_between(context.get("strike_streak", 0), 0, 100000):
				errors.append("context.strike_streak must be a count")
	if not errors.is_empty():
		return errors
	if frame.pins.size() != 10:
		errors.append("frame requires exactly ten pins")
	if frame.rolls.size() < 1 or frame.rolls.size() > 2:
		errors.append("frame requires one or two rolls")
	if frame.charms.size() > 5:
		errors.append("frame permits at most five Charms")
	var positions: Dictionary = {}
	for pin in frame.pins:
		if not pin is Dictionary:
			errors.append("pin must be an object")
			continue
		_unknown_keys(pin, ["position", "item_id", "effects", "retriggers"] + (["growth", "modified", "unscaled", "charge", "mass", "honey", "season", "luck", "rooted", "also"] if v2 else []), errors)
		if pin.has("season") and not pin.season in Seasons.ORDER: # E18-C50
			errors.append("pin season is spring, summer, autumn or winter")
		if pin.has("luck") and (not pin.luck is Array or pin.luck.size() > 2 or not pin.luck.all(func(d): return _integer_between(d, 0, 99))):
			errors.append("pin luck holds a draw, 0..99, for each fall")
		if not _integer_between(pin.get("rooted", 0), 0, 1000000):
			errors.append("pin rooted must be a whole count of frames")
		if pin.has("also") and (not pin.also is Array or not pin.also.all(func(id): return _valid_id(id, "pin.") and id != pin.get("item_id"))):
			errors.append("pin also lists other pin items it counts as")
		if pin.has("mass") and not (_number(pin.mass) and float(pin.mass) >= 0.1 and float(pin.mass) <= 10.0): # W20-6
			errors.append("pin mass must be a number 0.1..10")
		if not _integer_between(pin.get("honey", 0), 0, HONEY_MAX): # W21-2: what the pin's honey pays
			errors.append("pin honey must be a whole Value")
		if not _integer_between(pin.get("charge", 0), 0, 1000000): # E18-C42: the pin's store
			errors.append("pin charge must be a whole store")
		if pin.has("unscaled") and typeof(pin.unscaled) != TYPE_BOOL:
			errors.append("pin unscaled must be a boolean")
		if pin.has("modified") and typeof(pin.modified) != TYPE_BOOL:
			errors.append("pin modified must be a boolean")
		if not _integer_between(pin.get("growth", 0), 0, 1000000):
			errors.append("pin growth must be a whole count")
		if not _integer_between(pin.get("position"), 1, 10):
			errors.append("pin position must be 1..10")
		elif positions.has(int(pin.position)):
			errors.append("duplicate pin position")
		else:
			positions[int(pin.position)] = true
		if not _integer_between(pin.get("retriggers", 0), 0, 8):
			errors.append("pin retriggers must be 0..8")
		_validate_owner(pin, "item_id", "pin.", ["fallen", "standing", "after_bank"], errors, v2)
	var roll_indices: Dictionary = {}
	var fallen: Dictionary = {}
	var first_count: int = -1
	var regrown := _regrown(frame.rolls, errors)
	for roll in frame.rolls:
		if not roll is Dictionary:
			errors.append("roll must be an object")
			continue
		_unknown_keys(roll, ["roll_index", "ball_id", "fallen_positions", "accuracy", "effects"] + (["first_direct", "curved", "last_fallen", "first_fallen", "rebounded", "left_side", "growth", "modified", "order", "direct",
			"heat", "overheat", "riveted", "mass", "blasted", "blasts", "gutter", "regrown", "vined", "years"] if v2 else []), errors)
		if not _integer_between(roll.get("years", 0), 0, 100000): # E18-C50: the thrown card's in the deck
			errors.append("roll years must be a whole count")
		# W20-6 (E18-C43): the thrown ball's mass, the pins blasts felled and how many blasts.
		if roll.has("mass") and not (_number(roll.mass) and float(roll.mass) >= 0.1 and float(roll.mass) <= 10.0):
			errors.append("roll mass must be a number 0.1..10")
		if roll.has("blasts") and not _integer_between(roll.blasts, 1, 10):
			errors.append("roll blasts must be a count 1..10")
		if roll.has("blasted") and not roll.has("blasts"):
			errors.append("blasted pins need the roll's blasts")
		# E18-C42: heat (rolls in a row with a heat item, this one included) and its overheat.
		if roll.has("heat") and not _integer_between(roll.heat, 1, 100000):
			errors.append("roll heat must be a count of rolls in a row, at least 1")
		if roll.has("overheat") and (typeof(roll.overheat) != TYPE_BOOL or not roll.has("heat")):
			errors.append("roll overheat is a boolean on a roll with heat")
		for key in ["order", "direct", "riveted", "blasted", "vined"]: # E18-C35: knockdown order, and the ball's own in it; E18-C42: a rivet's pins; W20-6: a blast's
			if roll.has(key) and (not roll[key] is Array or not roll.get("fallen_positions") is Array or not _subset(roll[key], roll.fallen_positions)):
				errors.append("%s lists distinct pins that fell that roll" % key)
		if roll.has("modified") and typeof(roll.modified) != TYPE_BOOL:
			errors.append("roll modified must be a boolean")
		if not _integer_between(roll.get("growth", 0), 0, 1000000):
			errors.append("roll growth must be a whole count")
		for flag in ["rebounded", "left_side", "gutter"]:
			if roll.has(flag) and typeof(roll[flag]) != TYPE_BOOL:
				errors.append("%s must be a boolean" % flag)
		for key in ["first_direct", "last_fallen", "first_fallen"]:
			if not _integer_between(roll.get(key, 0), 0, 10):
				errors.append("%s must be 0..10" % key)
			elif int(roll.get(key, 0)) > 0 and roll.get("fallen_positions") is Array and int(roll[key]) not in roll.fallen_positions.map(func(p): return int(p)):
				errors.append("%s must be a pin that fell that roll" % key)
		if roll.has("curved") and typeof(roll.curved) != TYPE_BOOL:
			errors.append("curved must be a boolean")
		if not _integer_between(roll.get("roll_index"), 1, 2):
			errors.append("roll_index must be 1 or 2")
		elif roll_indices.has(int(roll.roll_index)):
			errors.append("duplicate roll_index")
		else:
			roll_indices[int(roll.roll_index)] = true
		if not roll.get("accuracy") is String or not GRADES.has(roll.get("accuracy")):
			errors.append("unknown accuracy grade")
		if not roll.get("fallen_positions") is Array:
			errors.append("fallen_positions must be an array")
		else:
			if roll.get("roll_index") == 1:
				first_count = roll.fallen_positions.size()
			var here := {}
			for position in roll.fallen_positions:
				if not _integer_between(position, 1, 10):
					errors.append("fallen position must be 1..10")
				elif here.has(int(position)) or (fallen.has(int(position)) and int(position) not in regrown):
					errors.append("pin cannot fall twice in a frame")
				else:
					here[int(position)] = true
					fallen[int(position)] = true
		_validate_owner(roll, "ball_id", "ball.", ["ball", "after_bank"], errors, v2)
	if first_count == 10 and frame.rolls.size() != 1:
		errors.append("a strike ends the frame immediately")
	var single: bool = frame.get("context", {}) is Dictionary and bool(frame.get("context", {}).get("single_roll", false))
	if single and first_count != 10 and (frame.rolls.size() != 1 or not roll_indices.has(1)):
		errors.append("under One and Done a frame is roll 1 alone")
	elif not single and first_count != 10 and (frame.rolls.size() != 2 or not roll_indices.has(1) or not roll_indices.has(2)):
		errors.append("a non-strike completed frame requires rolls 1 and 2")
	for charm in frame.charms:
		if not charm is Dictionary:
			errors.append("Charm must be an object")
		else:
			_unknown_keys(charm, ["item_id", "effects"] + (["growth", "asleep"] if v2 else []), errors)
			if typeof(charm.get("asleep", false)) != TYPE_BOOL: # E18-C49: Hibernation
				errors.append("Charm asleep must be a boolean")
			if not _integer_between(charm.get("growth", 0), 0, 1000000):
				errors.append("Charm growth must be a whole count")
			_validate_owner(charm, "item_id", "charm.", ["charm", "after_bank", "match_end"] + (["sold"] if v2 else []), errors, v2)
			if charm.get("effects") is Array and is_copy(charm) and charm.effects.size() != 1:
				errors.append("a copy Charm has no other effects")
	return errors

static func _validate_owner(owner: Dictionary, id_key: String, prefix: String, triggers: Array, errors: Array[String], v2: bool = false) -> void:
	var item_id: Variant = owner.get(id_key)
	if not _valid_id(item_id, prefix):
		errors.append("invalid %s" % id_key)
	if not owner.get("effects") is Array:
		errors.append("effects must be an array")
		return
	if owner.effects.size() > 64:
		errors.append("at most 64 effects per owner")
	for effect in owner.effects:
		if not effect is Dictionary:
			errors.append("effect must be an object")
			continue
		_unknown_keys(effect, ["op", "amount", "trigger", "scope"] + (["condition", "per", "per_every", "per_max", "per_step"] if v2 else []) + (["into"] if v2 and effect.get("op") == "transform" else [])
			+ (["target", "limit"] if v2 and effect.get("op") == "retrigger" else []), errors)
		if effect.get("op") == "transform" and (effect.get("trigger") != "fallen" or not _integer_between(effect.get("amount"), 1, 100) or not _valid_id(effect.get("into"), "pin.") or effect.has("per")):
			errors.append("transform is a fallen pin's 1..100 percent chance to become another pin (into), unscaled")
		if not effect.get("op") in OPS + (V2_OPS if v2 else []):
			errors.append("unsupported effect op")
		if effect.get("trigger") == "match_end" and not v2:
			errors.append("unsupported effect trigger for owner")
		if effect.get("trigger") == "match_end" and effect.get("op") != "grow_value":
			errors.append("match_end only permits growth")
		if effect.get("trigger") == "sold" and (effect.get("op") != "payout" or effect.has("per") or effect.has("condition")):
			errors.append("sold only permits an unconditional, unscaled payout")
		if effect.get("op") in ["copy_right", "copy_left"] and (prefix != "charm." or effect.get("trigger") != "charm" or effect.get("amount") != 1 or effect.has("per") or effect.has("condition")):
			errors.append("%s is a Charm's unconditional, unscaled charm effect of amount 1" % effect.get("op"))
		if effect.get("op") == "copy_previous" and (prefix != "pin." or effect.get("trigger") != "fallen" or effect.get("amount") != 1 or effect.has("per")):
			errors.append("copy_previous is a pin's unscaled fallen effect of amount 1")
		# E18-C42: Foundry's primitives, each unscaled on its owner and trigger.
		if SHAPED.has(effect.get("op")):
			var shape: Array = SHAPED[effect.op]
			if prefix != shape[0] or effect.get("trigger") != shape[1] or not _integer_between(effect.get("amount"), shape[2], shape[3]) or effect.has("per"):
				errors.append("%s is a whole %d..%d on a %s's %s effect, unscaled" % [effect.op, shape[2], shape[3], prefix.trim_suffix("."), shape[1]])
		if effect.get("op") == "copy_neighbour" and (prefix != "pin." or effect.get("trigger") != "fallen" or effect.get("amount") != 1 or effect.has("per")):
			errors.append("copy_neighbour is a pin's unscaled fallen effect of amount 1")
		if effect.get("op") in ["retrigger", "retrigger_bonus"] and (not _retrigger_owner(effect, prefix) or not _integer_between(effect.get("amount"), 1, MAX_RETRIGGERS) or effect.has("per")):
			errors.append("retrigger is 1..8 unscaled repeats: from a ball (a bonus too), a fallen pin (the next pin down) or a Charm (the first or last pin down)")
		if effect.get("op") == "retrigger" and effect.has("target") and not effect.target in RETRIGGER_TARGETS.get(effect.get("trigger"), []):
			errors.append("unknown retrigger target for its trigger")
		if effect.has("limit") and (not effect.get("target") in ["direct", "first_roll"] or not _integer_between(effect.limit, 1, 10)):
			errors.append("limit caps a direct or first_roll retrigger at 1..10 pins")
		if effect.has("condition"):
			if not effect.condition is Dictionary:
				errors.append("condition must be an object")
			else:
				_unknown_keys(effect.condition, CONDITIONS, errors)
				var c: Dictionary = effect.condition
				if c.has("category") and (not c.category is Array or c.category.is_empty() or not c.category.all(func(k): return k in ["open", "spare", "strike"])):
					errors.append("condition.category lists frame categories")
				for key in ["match_frame", "standing_count", "streak_min", "leave_min", "modified_min"]:
					if c.has(key) and not _integer_between(c[key], 0 if key == "standing_count" else 1, 10 if key in ["standing_count", "leave_min", "modified_min"] else 100):
						errors.append("condition.%s out of range" % key)
				if c.has("last_fallen") and not (c.last_fallen is String and c.last_fallen == "self" and prefix == "pin.") and not _valid_id(c.last_fallen, "pin.") and not _integer_between(c.last_fallen, 1, 10):
					errors.append("condition.last_fallen is \"self\" on a pin (it fell last), a pin item id or a rack spot")
				if c.has("felled_roll") and (not _integer_between(c.felled_roll, 1, 2) or prefix not in ["pin.", "pin_mod."] or effect.get("trigger") != "fallen"):
					errors.append("condition.felled_roll is roll 1 or 2, on a pin's fallen effects")
				if c.has("first_fallen") and not (c.first_fallen is String and c.first_fallen == "self" and prefix == "pin.") and not _valid_id(c.first_fallen, "pin.") and not _integer_between(c.first_fallen, 1, 10):
					errors.append("condition.first_fallen is \"self\" on a pin (it fell first), a pin item id or a rack spot")
				if c.has("at") and (prefix != "pin." or not c.at is Array or c.at.is_empty() or not c.at.all(func(p): return _integer_between(p, 1, 10))):
					errors.append("condition.at lists rack spots, on a pin's effects")
				if c.has("slot") and (prefix != "charm." or not c.slot in ["leftmost", "rightmost"]):
					errors.append("condition.slot is \"leftmost\" or \"rightmost\", on a Charm's effects")
				if c.has("lane") and (not c.lane is Array or c.lane.is_empty() or not c.lane.all(func(l): return _lane_name(l))):
					errors.append("condition.lane lists lane condition ids")
				for key in ["prev_bank_min", "prev_bank_under"]: # E18-C42: a percent of the match target
					if c.has(key) and not _integer_between(c[key], 1, 100):
						errors.append("condition.%s is a percent of the target, 1..100" % key)
				if c.has("match_kind") and (not c.match_kind is Array or c.match_kind.is_empty() or not c.match_kind.all(func(k): return k in MATCH_KINDS)):
					errors.append("condition.match_kind lists kinds of match")
				if c.has("felled_direct") and (prefix != "pin." or effect.get("trigger") != "fallen"):
					errors.append("condition.felled_direct belongs to a pin's fallen effects")
				if c.has("felled_blast") and (prefix != "pin." or effect.get("trigger") != "fallen"): # W20-6
					errors.append("condition.felled_blast belongs to a pin's fallen effects")
				if c.has("heavy_pin") and prefix != "pin.":
					errors.append("condition.heavy_pin belongs to a pin's effects")
				for key in ["curved", "all_house", "behind", "rebounded", "felled_curved", "first_hit", "left_side", "accurate", "unmodified", "all_direct", "felled_direct", "overheat",
						"felled_blast", "heavy_ball", "heavy_pin", "gutter", "honeyed", "regrown"]:
					if c.has(key) and typeof(c[key]) != TYPE_BOOL:
						errors.append("condition.%s must be a boolean" % key)
				# E18-C50: seasons, an owner's own counts and a fall's draw.
				if c.has("season") and (not c.season is Array or c.season.is_empty() or not c.season.all(func(k): return k in Seasons.ORDER)):
					errors.append("condition.season lists seasons")
				if c.has("growth_min") and not _integer_between(c.growth_min, 1, 1000):
					errors.append("condition.growth_min is a whole count of at least 1")
				if c.has("nth_fall") and (not _integer_between(c.nth_fall, 2, 10) or prefix != "pin." or effect.get("trigger") != "fallen"):
					errors.append("condition.nth_fall is 2..10, on a pin's fallen effects")
				if c.has("chance") and (not _integer_between(c.chance, 1, 99) or prefix != "pin." or effect.get("trigger") != "fallen"):
					errors.append("condition.chance is a percent 1..99, on a pin's fallen effects")
				for key in ["felled_curved", "first_hit"]:
					if c.has(key) and (prefix != "pin." or effect.get("trigger") != "fallen"):
						errors.append("condition.%s belongs to a pin's fallen effects" % key)
				if c.has("rule") and (not c.rule is Array or c.rule.is_empty() or not c.rule.all(func(r): return _valid_id(r, "boss_rule."))):
					errors.append("condition.rule lists boss rule ids")
				if c.has("linked_fallen") and (not (typeof(c.linked_fallen) == TYPE_BOOL and c.linked_fallen) and not _integer_between(c.linked_fallen, 1, 10) or prefix not in ["pin.", "pin_mod."] or effect.get("trigger") != "fallen"):
					errors.append("condition.linked_fallen is true (or the linked rack spot) on a pin's fallen effects")
				if c.has("all_neighbours_fallen") and (typeof(c.all_neighbours_fallen) != TYPE_BOOL or prefix != "pin."):
					errors.append("condition.all_neighbours_fallen is a boolean on a pin's effects")
		for key in ["per_every", "per_max"]:
			if effect.has(key) and (not effect.has("per") or not _integer_between(effect[key], 1, 100)):
				errors.append("%s is a whole 1..100 that shapes a per count" % key)
		if effect.has("per_step") and (effect.get("op") != "multiply_mult" or not effect.has("per") or effect.get("amount") != 1 or not _number(effect.per_step) or effect.per_step <= 0 or effect.per_step > 10):
			errors.append("per_step is what each count adds to a ×1 Mult") # E18-C50
		if effect.has("per"):
			var per: Variant = effect.per
			var kind: String = String(per).get_slice(":", 0) if per is String else ""
			if kind not in PER_KINDS or not _valid_per(String(per)):
				errors.append("unsupported per count")
			elif (effect.get("op") == "multiply_mult" and not effect.has("per_step")) or (effect.get("op") == "payout" and not effect.has("per_max")):
				errors.append("only additions, Mult losses, growth and capped payouts scale per count") # W20-6: a Mult loss per count (Dead Weight)
			elif kind in PIN_ONLY_PER and prefix != "pin.":
				errors.append("neighbour, rooted and spot counts belong to a pin's effects")
			elif kind == "fallen_roll" and prefix != "ball.":
				errors.append("fallen_roll counts a roll's own pins")
			elif kind == "charge" and prefix != "pin.": # E18-C42
				errors.append("charge counts a pin's own store")
			elif kind == "heat" and prefix != "ball.":
				errors.append("heat counts a roll's own rolls in a row")
			elif kind == "years" and prefix != "ball.": # E18-C50
				errors.append("years counts the thrown card's own")
		if not effect.get("scope") in SCOPES:
			errors.append("unsupported effect scope")
		if not effect.get("trigger") in triggers:
			errors.append("unsupported effect trigger for owner")
		if not _number(effect.get("amount")) or effect.get("amount", -1) < 0 or effect.get("amount", 0) > 1000000:
			errors.append("effect amount must be finite and within 0..1e6")
		if effect.get("op") == "multiply_mult" and _number(effect.get("amount")) and effect.amount <= 0:
			errors.append("multiply_mult amount must be positive")
		if effect.get("trigger") == "after_bank" and not effect.get("op") in DEFERRED:
			errors.append("after_bank only permits deferred mutations")

## A per count's suffix: an item id for fallen/standing, positions for fallen_at, none otherwise.
static func _valid_per(per: String) -> bool:
	var kind := per.get_slice(":", 0)
	var suffix := per.trim_prefix(kind + ":") if per.contains(":") else ""
	match kind:
		"fallen", "standing": return suffix.is_empty() or _valid_id(suffix, "")
		"bank_streak": return suffix.is_valid_int() and int(suffix) >= 1 and int(suffix) <= 100 and str(int(suffix)) == suffix # E18-C42: a percent
		"fallen_at":
			var positions := Array(suffix.split(",")).map(func(p): return int(p) if String(p).is_valid_int() else 0)
			var unique := {}
			for p in positions: unique[p] = true
			return not suffix.is_empty() and positions.all(func(p): return p >= 1 and p <= 10) and unique.size() == positions.size()
	return suffix.is_empty()

## E18-C35: a retrigger's owner and trigger (a bonus is a roll's alone).
static func _retrigger_owner(effect: Dictionary, prefix: String) -> bool:
	if effect.get("op") == "retrigger_bonus":
		return prefix == "ball." and effect.get("trigger") == "ball" and not effect.has("target")
	return {"ball.": "ball", "pin.": "fallen", "charm.": "charm"}.get(prefix, "") == effect.get("trigger") and (effect.get("trigger") != "fallen" or effect.get("target") == "next_fallen")

## W21-2 (E18-C48): the spots that grew back before roll 2: distinct pins roll 1 knocked
## down. Only they may fall twice.
static func _regrown(rolls: Array, errors: Array[String]) -> Array:
	var out: Array = []
	var first: Array = []
	for roll in rolls:
		if roll is Dictionary and roll.get("roll_index") == 1 and roll.get("fallen_positions") is Array:
			first = roll.fallen_positions
	for roll in rolls:
		if not roll is Dictionary or not roll.has("regrown"):
			continue
		if roll.get("roll_index") != 2 or not roll.regrown is Array or roll.regrown.is_empty() or not first.all(func(p): return _integer_between(p, 1, 10)) or not _subset(roll.regrown, first):
			errors.append("regrown lists distinct pins roll 1 knocked down, on roll 2")
		else:
			out = roll.regrown.map(func(p): return int(p))
	return out

static func _subset(listed: Array, fallen: Array) -> bool:
	var seen := {}
	for p in listed:
		if not _integer_between(p, 1, 10) or seen.has(int(p)) or int(p) not in fallen.map(func(q): return int(q)):
			return false
		seen[int(p)] = true
	return true

static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func _integer_between(value: Variant, low: int, high: int) -> bool:
	return _number(value) and value == floor(value) and value >= low and value <= high

static func _lane_name(value: Variant) -> bool:
	return value is String and (LANE_ALIASES.has(value) or RegEx.create_from_string("^lane_condition\\.[a-z][a-z0-9_]*$").search(value) != null)

static func _valid_id(value: Variant, prefix: String) -> bool:
	if not value is String or not value.begins_with(prefix):
		return false
	var pattern: RegEx = RegEx.new()
	pattern.compile("^[a-z][a-z0-9_]*\\.[a-z][a-z0-9_]*$")
	return pattern.search(value) != null

static func _unknown_keys(record: Dictionary, allowed: Array, errors: Array[String]) -> void:
	for key in record:
		if key not in allowed:
			errors.append("unknown field: %s" % str(key))
