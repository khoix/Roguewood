extends RefCounted
## E18-C41 (W20-3, the rules and lanes of E17-L06): the Foundry League's four boss rules
## and two lane conditions.
## - Heavy Set: every pin's mass ×2.5 in the roll (lane_rules; the spec's ×1.5 was
##   measured and raised, handoffs/E18-C41.md); a line in the log.
## - Brittle Rack: after the frame banks, each fallen pin that is not Wood draws once on
##   the effects stream and cracks into Wood under 10% (RunInventory.apply_frame).
## - Blast Doors: pins another pin toppled add no Value (FrameRules `direct_only`); Mult
##   and payouts still apply; one rule line.
## - Pressure Gauge: a frame banking under a fifth of the target banks 0 (RivalRules.bank).
## - Rolling Mill: a ball with little side spin is pulled into the nearest groove from 15
##   to 45 ft. Slag Heap: three seeded lumps between 20 and 40 ft knock a ball aside.
##   The physics suite rolls both, and Heavy Set, through a real lane (physics_test
##   `_foundry`).
const ContentSet = preload("res://src/rules/content_set.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Division = preload("res://src/rules/division_run.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const SliceTest = preload("res://tests/slice_test.gd")
const HEAVY := "boss_rule.heavy_set"
const BRITTLE := "boss_rule.brittle_rack"
const BLAST := "boss_rule.blast_doors"
const GAUGE := "boss_rule.pressure_gauge"
const DULL := "boss_rule.dull_pins"
const IDS := [HEAVY, BRITTLE, BLAST, GAUGE, "lane_condition.rolling_mill", "lane_condition.slag_heap"]
const WOOD := {"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("slice").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and items[id].completeness.automated_validation and float(items[id].pool_weight) == 0.0),
		"the four Foundry rules and two Foundry lanes are in the catalogue, never sold", failures)
	_expect(RivalRules.unknown([HEAVY, BRITTLE, BLAST, GAUGE]).is_empty(), "the Foundry rules are known rules", failures)
	for rule in [HEAVY, BRITTLE, BLAST, GAUGE]:
		_expect(RivalRules.summary(rule).length() > 30 and RivalRules.summary(rule) != rule, "%s has a summary" % rule, failures)
	_expect(RivalRules.lane_rules([HEAVY]) == {"pin_mass_scale": 2.5} and [BRITTLE, BLAST, GAUGE].all(func(r): return RivalRules.lane_rules([r]).is_empty()),
		"only Heavy Set changes the roll: every pin ×2.5", failures)
	_expect(RivalRules.frame_context([BLAST], {"match_frame": 2}) == {"match_frame": 2, "direct_only": true}
		and RivalRules.frame_context([HEAVY, BRITTLE, GAUGE], {"match_frame": 2}) == {"match_frame": 2},
		"Blast Doors sets its frame context; the other three leave it alone", failures)
	_expect(RivalRules.crack_chance([GAUGE, BRITTLE]) == 10 and RivalRules.crack_chance([HEAVY, BLAST, GAUGE]) == 0, "only Brittle Rack cracks pins, 10 in 100", failures)
	_blast_doors(catalogue, failures)
	_brittle_rack(catalogue, failures)
	_pressure_gauge(failures)
	_heavy_set(failures)
	_lanes(failures)
	var foundry: Dictionary = Contracts.read_json("res://content/leagues/foundry.json")
	for d in foundry.divisions:
		var errors := Division.validate_spec(d, catalogue)
		_expect(errors.is_empty(), "Foundry Division %d validates against the shipped catalogue: %s" % [int(d.division), str(errors)], failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c41: " + label)

static func _pins(effects: Array = [WOOD], item_id: String = "pin.wood") -> Array:
	var pins: Array = []
	for position in range(1, 11):
		pins.append({"position": position, "item_id": item_id, "effects": effects.duplicate(true)})
	return pins

## A roll; `direct` lists the pins the ball itself knocked down (omitted when null).
static func _roll(index: int, fallen: Array, direct: Variant = null) -> Dictionary:
	var lead: int = fallen[0] if not fallen.is_empty() else 0
	var out := {"roll_index": index, "ball_id": "ball.house", "fallen_positions": fallen, "accuracy": "miss", "effects": [],
		"first_direct": lead, "last_fallen": fallen[-1] if not fallen.is_empty() else 0, "first_fallen": lead, "curved": false, "order": fallen.duplicate()}
	if direct != null:
		out["direct"] = direct
	return out

static func _frame(rolls: Array, pins: Array = _pins(), charms: Array = [], rules: Array = []) -> Dictionary:
	return {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": charms,
		"context": RivalRules.frame_context(rules, {"match_frame": 1, "strike_streak": 0})}

static func _rule_events(result: Dictionary) -> Array:
	return result.get("events", []).filter(func(e): return e.get("phase", "") == "rule")

static func _texts(result: Dictionary, frame: Dictionary) -> Array:
	return ScoreLog.steps(result, frame).map(func(s): return String(s.text))

static func _blast_doors(catalogue: Dictionary, failures: Array[String]) -> void:
	var frame := _frame([_roll(1, ALL, [1, 3])], _pins(), [], [BLAST])
	var sealed: Dictionary = Rules.resolve(frame)
	_expect(sealed.ok and sealed.pin_value == 60.0 and sealed.score == 240,
		"a strike where the ball felled pins 1 and 3: only they add Value, 40 + 20 = 60 × 4 = 240 (%s)" % str(sealed.get("score", sealed.get("errors"))), failures)
	var events := _rule_events(sealed)
	_expect(events.size() == 1 and events[0].rule == Rules.BLAST_DOORS and int(events[0].blocked) == 8, "one rule event counts the eight pins another pin toppled", failures)
	var blocked: Array = sealed.events.filter(func(e): return e.has("blocked_from"))
	_expect(blocked.size() == 8 and blocked.all(func(e): return float(e.amount) == 0.0 and float(e.blocked_from) == 10.0 and String(e.source) not in ["pin:1", "pin:3"]),
		"each toppled pin's Value is 0, keeping the 10 it would have added", failures)
	var texts := _texts(sealed, frame)
	_expect(texts.has("Blast Doors: 8 pins toppled by another pin added no Value") and texts.filter(func(t): return t.ends_with("(Blast Doors: 10 blocked, another pin toppled it)")).size() == 8,
		"the log says what Blast Doors blocked, pin by pin and in all", failures)
	_expect(Rules.resolve(_frame([_roll(1, ALL, [1, 3])])).score == 560, "without the rule the same strike banks 140 × 4 = 560", failures)
	var ruby := {"op": "add_mult", "amount": 2, "trigger": "fallen", "scope": "frame"}
	var gold := {"op": "payout", "amount": 1, "trigger": "fallen", "scope": "frame"}
	var rich: Dictionary = Rules.resolve(_frame([_roll(1, ALL, [1])], _pins([WOOD, ruby, gold]), [], [BLAST]))
	_expect(rich.ok and rich.pin_value == 50.0 and rich.mult == 24.0 and rich.future_effects.filter(func(e): return e.op == "payout").size() == 10,
		"Mult and payouts still apply: 50 Value, Mult 4 + 20, ten payouts (%s, %s)" % [str(rich.get("pin_value")), str(rich.get("mult"))], failures)
	var spare: Dictionary = Rules.resolve(_frame([_roll(1, [1, 2, 3], [1]), _roll(2, [4, 5, 6, 7, 8, 9, 10], [7])], _pins(), [], [BLAST]))
	_expect(spare.ok and spare.pin_value == 40.0 and int(_rule_events(spare)[0].blocked) == 8 if spare.ok and not _rule_events(spare).is_empty() else false,
		"a spare: each roll's own direct hits count (pins 1 and 7), 20 + 20 = 40", failures)
	var untold: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [], [BLAST]))
	_expect(untold.ok and untold.pin_value == 140.0 and _rule_events(untold).is_empty(), "a roll with no direct list (written before E18-C35) blocks nothing", failures)
	var straight: Dictionary = Rules.resolve(_frame([_roll(1, ALL, ALL)], _pins(), [], [BLAST]))
	_expect(straight.ok and straight.pin_value == 140.0 and _rule_events(straight).is_empty(), "when the ball felled every pin there is nothing to block and no rule line", failures)
	var rack := _pins()
	rack[4] = {"position": 5, "item_id": "pin.page", "effects": [{"op": "copy_neighbour", "amount": 1, "trigger": "fallen", "scope": "frame"}]}
	rack[1] = {"position": 2, "item_id": "pin.prism", "effects": [{"op": "add_value", "amount": 25, "trigger": "fallen", "scope": "frame"}]}
	var copied: Dictionary = Rules.resolve(_frame([_roll(1, ALL, [1, 5])], rack, [], [BLAST]))
	_expect(copied.ok and copied.pin_value == 75.0,
		"a direct copier copies its toppled neighbour's full 25: 40 + 10 + 25 = 75 (%s)" % str(copied.get("pin_value", copied.get("errors"))), failures)
	var lost: Dictionary = Rules.resolve(_frame([_roll(1, ALL, [1, 2])], rack, [], [BLAST]))
	_expect(lost.ok and lost.pin_value == 75.0 and lost.events.any(func(e): return String(e.get("source", "")) == "pin:5" and e.has("blocked_from") and float(e.blocked_from) == 25.0),
		"a toppled copier's copy is blocked: 40 + 10 + 25 = 75, the copy's 25 kept as blocked (%s)" % str(lost.get("pin_value", lost.get("errors"))), failures)
	var repeat := _pins()
	repeat[5]["retriggers"] = 1
	var repeated: Dictionary = Rules.resolve(_frame([_roll(1, ALL, [1])], repeat, [], [BLAST]))
	_expect(repeated.ok and repeated.pin_value == 50.0 and repeated.events.filter(func(e): return String(e.get("source", "")) == "pin:6" and e.has("blocked_from")).size() == 2,
		"a toppled pin's retrigger adds nothing either", failures)
	var dull: Dictionary = Rules.resolve(_frame([_roll(1, ALL, [1])], _pins(), [], [DULL, BLAST]))
	var after: Array = dull.events.filter(func(e): return e.has("blocked_from")) if dull.ok else []
	_expect(dull.ok and dull.pin_value == 47.0 and not after.is_empty() and float(after[0].dulled_from) == 10.0 and float(after[0].blocked_from) == 7.0,
		"after Dull Pins: 10 → 7 → 0 for a toppled pin, 7 for the ball's own (%s)" % str(dull.get("pin_value", dull.get("errors"))), failures)
	var built := Builder.build(SliceTest._loadout(), catalogue, SliceTest._strike(), {}, RivalRules.frame_context([BLAST], {"match_frame": 1, "strike_streak": 0}))
	_expect(built.ok and bool(built.frame.context.get("direct_only", false)) and built.frame.rolls[0].has("direct"),
		"FrameBuilder carries Blast Doors into the frame with each roll's direct hits", failures)
	var bad := _frame([_roll(1, ALL, [1])], _pins(), [], [BLAST])
	bad.context["direct_only"] = "yes"
	_expect(not Rules.validate(bad).is_empty(), "direct_only must be a boolean", failures)

static func _rubies(catalogue: Dictionary) -> RefCounted:
	var pins: Array = []
	for i in 10:
		pins.append("pin.ruby")
	var run = Inventory.create(catalogue, pins, ["ball.hook"], 0)
	run.seed_effects(41)
	return run

static func _brittle_rack(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _rubies(catalogue)
	run.rack[3].mod = "pin_mod.brass_cap"
	var frame := _frame([_roll(1, ALL, [1])], _pins())
	var result: Dictionary = Rules.resolve(frame)
	var mirror = _rubies(catalogue)
	var expected: Array = []
	for position in ALL:
		if mirror._draw_effect(100) < RivalRules.CRACK_CHANCE:
			expected.append(position)
	run.apply_frame(result, frame, RivalRules.crack_chance([BRITTLE]))
	_expect(run.effects_state == mirror.effects_state and run.transformed.map(func(t): return t.position) == expected,
		"each of the ten fallen Rubies draws once on the effects stream, in rack order, and cracks under 10: %s" % str(expected), failures)
	_expect(run.transformed.all(func(t): return t.from == "pin.ruby" and t.into == "pin.wood" and t.rule == BRITTLE and run.rack[int(t.position)].item_id == "pin.wood"),
		"a cracked pin is Wood in its slot from now on, and says Brittle Rack cracked it", failures)
	_expect(String(run.rack[3].mod) == "pin_mod.brass_cap" or 3 not in expected, "a cracked pin keeps its modification", failures)
	var draws := 0
	var cracks := 0
	var long = _rubies(catalogue)
	for i in 60:
		for position in ALL:
			long.rack[position] = Inventory._entry("pin.ruby", 0)
		long.apply_frame(result, frame, 10)
		draws += 10
		cracks += long.transformed.size()
	_expect(cracks > draws * 0.05 and cracks < draws * 0.15, "about one fallen pin in ten cracks (%d of %d)" % [cracks, draws], failures)
	var standing = _rubies(catalogue)
	var partial := _frame([_roll(1, [1, 2, 3], [1])], _pins())
	var before := int(standing.effects_state)
	var counter = _rubies(catalogue)
	for i in 3:
		counter._draw_effect(100)
	standing.apply_frame(Rules.resolve(partial), partial, 10)
	_expect(standing.effects_state == counter.effects_state and standing.effects_state != before and standing.transformed.all(func(t): return int(t.position) in [1, 2, 3]),
		"only fallen pins draw: three down, three draws; standing pins never crack", failures)
	var wood = Inventory.create(catalogue, ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"], ["ball.hook"], 0)
	wood.seed_effects(41)
	var still := int(wood.effects_state)
	wood.apply_frame(result, frame, 10)
	_expect(wood.effects_state == still and wood.transformed.is_empty(), "Wood never draws and never cracks", failures)
	var calm = _rubies(catalogue)
	var unchanged := int(calm.effects_state)
	calm.apply_frame(result, frame)
	_expect(calm.effects_state == unchanged and calm.transformed.is_empty() and calm.rack.values().all(func(e): return e.item_id == "pin.ruby"),
		"without the rule nothing draws and nothing cracks", failures)

static func _banked(score: int, target: int, rules: Array = [GAUGE]) -> Dictionary:
	return RivalRules.bank(rules, {"score": score, "category": "open", "facts": {"match_target": target}})

static func _pressure_gauge(failures: Array[String]) -> void:
	_expect(RivalRules.needle([GAUGE], 500) == 100 and RivalRules.needle([GAUGE], 503) == 101 and RivalRules.needle([GAUGE], 0) == 0 and RivalRules.needle([HEAVY], 500) == 0,
		"the needle is a fifth of the target, rounded up; none in Practice or without the rule", failures)
	var low := _banked(99, 500)
	_expect(low.score == 0 and low.notes == ["Pressure Gauge: 99 is under the needle at 100, a fifth of 500 (99 → 0)"], "a frame under a fifth of the target banks 0, and the log says so: %s" % str(low.notes), failures)
	var even := _banked(100, 500)
	_expect(even.score == 100 and even.notes == ["Pressure Gauge: 100 cleared the needle at 100"], "a frame at the needle banks in full", failures)
	_expect(_banked(100, 503).score == 0 and _banked(101, 503).score == 101, "a fifth of 503 is 100.6: 100 banks 0, 101 banks", failures)
	var practice := _banked(5, 0)
	_expect(practice.score == 5 and practice.notes.is_empty(), "Practice has no target, so no needle", failures)
	_expect(_banked(99, 500, [HEAVY]).score == 99, "without the rule a small frame banks", failures)
	var champion := _banked(99, 500, [HEAVY, GAUGE])
	_expect(champion.score == 0 and champion.notes.size() == 2 and String(champion.notes[0]).begins_with("Heavy Set:"), "the champion's two rules each have their line", failures)

static func _heavy_set(failures: Array[String]) -> void:
	var noted := RivalRules.bank([HEAVY], {"score": 300, "category": "strike", "facts": {}})
	_expect(noted.score == 300 and noted.notes == ["Heavy Set: Every pin weighed two and a half times as much"], "Heavy Set banks in full and says the pins were heavy", failures)
	_expect(is_equal_approx(RivalRules.PIN_MASS_SCALE, 2.5), "Heavy Set's pins are two and a half times as heavy (measured)", failures)

static func _lanes(failures: Array[String]) -> void:
	var grooves := Lane.grooves()
	var pocket := Lane.DEFAULT_TARGET_X * Lane.LANE_HALF_WIDTH
	_expect(grooves.size() >= 9 and absf(float(grooves[1]) - float(grooves[0]) - Lane.LANE_HALF_WIDTH * 2.0 / 39.0 * 4.0) < 0.001, "a groove every four boards across the lane (%d)" % grooves.size(), failures)
	_expect(absf(Lane.groove_x(pocket) - pocket) > Lane.GROOVE_SPACING * 0.49 and grooves.any(func(g): return absf(float(g)) < 0.005),
		"the pocket lies halfway between two grooves; one runs within 5 mm of the centre", failures)
	_expect(Lane.rides_grooves(0.0) and Lane.rides_grooves(0.2) and not Lane.rides_grooves(0.25) and not Lane.rides_grooves(-0.5),
		"a ball under the curve threshold rides the grooves; a curve hops them", failures)
	var v := Vector3(0.0, 0.0, -6.0)
	var near := Lane.groove_x(0.03)
	var pull := Lane.mill_force(Lane.ROLLING_MILL, 8.0, 0.03, v, Lane.BALL_MASS)
	_expect(signf(pull.x) == signf(near - 0.03) and pull.y == 0.0 and pull.z == 0.0, "a ball between grooves is pulled toward the nearest", failures)
	_expect(Lane.mill_force(Lane.ROLLING_MILL, 8.0, near, v, Lane.BALL_MASS) == Vector3.ZERO, "in the groove, no pull", failures)
	_expect(Lane.mill_force(Lane.ROLLING_MILL, 8.0, near, Vector3(0.2, 0.0, -6.0), Lane.BALL_MASS).x < 0.0, "rolling out of the groove, it is held back", failures)
	_expect(absf(Lane.mill_force(Lane.ROLLING_MILL, 8.0, near + Lane.GROOVE_SPACING * 0.45, Vector3(-3.0, 0.0, -6.0), Lane.BALL_MASS).x) <= Lane.MILL_MAX * Lane.BALL_MASS + 0.0001, "the pull is capped", failures)
	_expect(Lane.mill_force(Lane.ROLLING_MILL, 4.0, 0.03, v, Lane.BALL_MASS) == Vector3.ZERO and Lane.mill_force(Lane.ROLLING_MILL, 14.0, 0.03, v, Lane.BALL_MASS) == Vector3.ZERO
		and Lane.mill_force(Lane.SLAG_HEAP, 8.0, 0.03, v, Lane.BALL_MASS) == Vector3.ZERO and Lane.mill_force(Lane.ROLLING_MILL, 8.0, Lane.LANE_HALF_WIDTH + 0.05, v, Lane.BALL_MASS) == Vector3.ZERO,
		"no pull before 15 ft, past 45 ft, on another lane or in the gutter", failures)
	_expect(is_equal_approx(Lane.mill_force(Lane.ROLLING_MILL, 8.0, 0.03, v, Lane.BALL_MASS * 1.6).x / (Lane.BALL_MASS * 1.6), pull.x / Lane.BALL_MASS), "the same pull whatever the ball's mass", failures)
	var lumps := Lane.slag_lumps(41)
	_expect(lumps == Lane.slag_lumps(41) and lumps != Lane.slag_lumps(42), "the lumps follow their seed: the same seed lays the same lumps", failures)
	var laid := 0
	var on_lines := 0
	for seed in range(1, 41):
		var set := Lane.slag_lumps(seed)
		if set.size() == Lane.SLAG_COUNT and set.all(func(l): return float(l.f) >= Lane.SLAG_START_F and float(l.f) <= Lane.SLAG_END_F and absf(float(l.x)) < Lane.LANE_HALF_WIDTH):
			laid += 1
		var right := set.any(func(l): return absf(float(l.x) - pocket * float(l.f) / Lane.TARGET_PLANE_F) < 0.002)
		var left := set.any(func(l): return absf(float(l.x) + pocket * float(l.f) / Lane.TARGET_PLANE_F) < 0.002)
		if right and left:
			on_lines += 1
	_expect(laid == 40 and on_lines == 40, "every match lays three lumps from 20 to 40 ft, one on each pocket's line (%d, %d of 40)" % [laid, on_lines], failures)
	_expect(Lane.lane_force(Lane.ROLLING_MILL, 8.0, 0.2, v, Lane.BALL_MASS) == Vector3.ZERO and Lane.lane_force(Lane.SLAG_HEAP, 8.0, 0.2, v, Lane.BALL_MASS) == Vector3.ZERO
		and Lane.ball_friction(3.0, Lane.ROLLING_MILL, 0.0) == Lane.ball_friction(3.0, "lane_condition.house_oil", 0.0)
		and Lane.ball_friction(13.0, Lane.SLAG_HEAP, 0.0) == Lane.ball_friction(13.0, "lane_condition.house_oil", 0.0),
		"the oil and the other lane forces are House Oil's on both", failures)
