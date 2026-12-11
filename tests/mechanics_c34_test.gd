extends RefCounted
## E18-C34 (W19-3, the rules and lanes of E17-L05): the Spectral League's three boss
## rules and two lane conditions.
## - Silence: every retrigger does nothing (pin and ball retriggers alike); one rule line.
## - Charm Freeze: the leftmost Charm does nothing, frame, after-bank and match-end
##   growth; it keeps its slot.
## - Fading: a Value a pin adds is halved, rounded down, when roll 1 knocked it down;
##   after Dull Pins; Charm Value and Mult are untouched.
## - Mirror Line: the ball's side spin reverses once at 42 ft. Ghost Line: from 20 to
##   45 ft the ball is pulled toward the previous roll's line. The physics suite rolls
##   both through a real lane (physics_test `_spectral`).
const ContentSet = preload("res://src/rules/content_set.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Division = preload("res://src/rules/division_run.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const SILENCE := "boss_rule.silence"
const FREEZE := "boss_rule.charm_freeze"
const FADING := "boss_rule.fading"
const DULL := "boss_rule.dull_pins"
const IDS := [SILENCE, FREEZE, FADING, "lane_condition.mirror", "lane_condition.ghost_line"]
const WOOD := {"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}
const ECHO := {"op": "retrigger", "amount": 1, "trigger": "ball", "scope": "roll"}
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("slice").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 0.0),
		"the three Spectral rules and two Spectral lanes are in the catalogue, never sold", failures)
	_expect(RivalRules.unknown([SILENCE, FREEZE, FADING]).is_empty(), "the Spectral rules are known rules", failures)
	for rule in [SILENCE, FREEZE, FADING]:
		_expect(RivalRules.summary(rule).length() > 30 and RivalRules.summary(rule) != rule, "%s has a summary" % rule, failures)
		_expect(RivalRules.lane_rules([rule]).is_empty(), "%s does not change the roll's physics" % rule, failures)
	_expect(RivalRules.frame_context([SILENCE, FREEZE, FADING], {"match_frame": 2}) == {"match_frame": 2, "silence": true, "charm_freeze": true, "fading": true}
		and RivalRules.frame_context([DULL], {"match_frame": 2}) == {"match_frame": 2, "pin_value_scale": 0.75},
		"each Spectral rule sets its own frame context; the others leave it alone", failures)
	_expect(RivalRules.frozen([FADING, FREEZE]) and not RivalRules.frozen([SILENCE, FADING]), "only Charm Freeze freezes the leftmost Charm", failures)
	_silence(failures)
	_charm_freeze(catalogue, failures)
	_fading(failures)
	_lanes(failures)
	var spectral: Dictionary = Contracts.read_json("res://content/leagues/spectral.json")
	for d in spectral.divisions:
		var errors := Division.validate_spec(d, catalogue)
		_expect(errors.is_empty(), "Spectral Division %d validates against the shipped catalogue: %s" % [int(d.division), str(errors)], failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c34: " + label)

static func _pins(effects: Array = [WOOD], item_id: String = "pin.wood") -> Array:
	var pins: Array = []
	for position in range(1, 11):
		pins.append({"position": position, "item_id": item_id, "effects": effects.duplicate(true)})
	return pins

static func _roll(index: int, fallen: Array, first: int = -1, effects: Array = []) -> Dictionary:
	var lead: int = first if first >= 0 else (fallen[0] if not fallen.is_empty() else 0)
	return {"roll_index": index, "ball_id": "ball.house", "fallen_positions": fallen, "accuracy": "miss", "effects": effects.duplicate(true),
		"first_direct": lead, "last_fallen": fallen[-1] if not fallen.is_empty() else 0, "first_fallen": lead, "curved": false}

static func _frame(rolls: Array, pins: Array = _pins(), charms: Array = [], rules: Array = []) -> Dictionary:
	return {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": charms,
		"context": RivalRules.frame_context(rules, {"match_frame": 1, "strike_streak": 0})}

static func _charm(id: String, effects: Array) -> Dictionary:
	return {"item_id": id, "effects": effects, "growth": 0}

static func _rule_events(result: Dictionary) -> Array:
	return result.get("events", []).filter(func(e): return e.get("phase", "") == "rule")

static func _texts(result: Dictionary, frame: Dictionary) -> Array:
	return ScoreLog.steps(result, frame).map(func(s): return String(s.text))

static func _silence(failures: Array[String]) -> void:
	var plain: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 2, [ECHO])]))
	_expect(plain.ok and plain.pin_value == 150.0, "without the rule an Echo on pin 2 adds its 10 again: 150 (%s)" % str(plain.get("pin_value", plain.get("errors"))), failures)
	var frame := _frame([_roll(1, ALL, 2, [ECHO])], _pins(), [], [SILENCE])
	var hushed: Dictionary = Rules.resolve(frame)
	_expect(hushed.ok and hushed.pin_value == 140.0 and hushed.score == 560 and not hushed.events.any(func(e): return int(e.get("repeat", 0)) > 0),
		"under Silence the Echo does nothing: 140 × 4 = 560, no repeat applied (%s)" % str(hushed.get("score", hushed.get("errors"))), failures)
	var events := _rule_events(hushed)
	_expect(events.size() == 1 and events[0].rule == Rules.SILENCE and int(events[0].silenced) == 1, "one rule event counts the stopped retrigger", failures)
	_expect(_texts(hushed, frame).has("Silence: 1 retrigger did nothing"), "the log says what Silence stopped", failures)
	var rack := _pins()
	rack[0]["retriggers"] = 1
	var two := _frame([_roll(1, ALL, 1, [ECHO])], rack, [], [SILENCE])
	var both: Dictionary = Rules.resolve(two)
	_expect(both.ok and both.pin_value == 140.0 and _texts(both, two).has("Silence: 2 retriggers did nothing"),
		"a pin's own retrigger and a ball's are both stopped: 140, two counted (%s)" % str(both.get("pin_value", both.get("errors"))), failures)
	var quiet: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [], [SILENCE]))
	_expect(quiet.ok and quiet.score == 560 and _rule_events(quiet).is_empty(), "with nothing to stop there is no rule line", failures)
	var counter := _charm("charm.echo_counter", [{"op": "add_mult", "amount": 1, "trigger": "charm", "scope": "frame", "per": "retriggers"}])
	var counted: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 2, [ECHO])], _pins(), [counter], [SILENCE]))
	_expect(counted.ok and counted.mult == 4.0, "a Charm paid per retrigger is paid nothing under Silence (Mult %s)" % str(counted.get("mult")), failures)
	var mimic := _pins()
	mimic[4] = {"position": 5, "item_id": "pin.mimic", "effects": [{"op": "copy_neighbour", "amount": 1, "trigger": "fallen", "scope": "frame"}]}
	mimic[1] = {"position": 2, "item_id": "pin.rich", "effects": [{"op": "add_value", "amount": 25, "trigger": "fallen", "scope": "frame"}]}
	var copied: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 2, [ECHO])], mimic, [], [SILENCE]))
	_expect(copied.ok and copied.pin_value == 170.0, "the mimic copies its neighbour's single Value, not a stopped repeat: 40 + 80 + 25 + 25 = 170 (%s)" % str(copied.get("pin_value", copied.get("errors"))), failures)
	var bad := _frame([_roll(1, ALL)], _pins(), [], [SILENCE])
	bad.context["silence"] = "yes"
	_expect(not Rules.validate(bad).is_empty(), "silence must be a boolean", failures)

static func _charm_freeze(catalogue: Dictionary, failures: Array[String]) -> void:
	var big := _charm("charm.big", [{"op": "add_mult", "amount": 30, "trigger": "charm", "scope": "frame"}])
	var flat := _charm("charm.flat_bonus", [{"op": "add_value", "amount": 60, "trigger": "charm", "scope": "frame"}])
	var frame := _frame([_roll(1, ALL)], _pins(), [big, flat], [FREEZE])
	var frozen: Dictionary = Rules.resolve(frame)
	_expect(frozen.ok and frozen.mult == 4.0 and frozen.pin_value == 200.0 and frozen.score == 800,
		"the leftmost Charm (+30 Mult) does nothing; the second adds its 60: 200 × 4 = 800 (%s)" % str(frozen.get("score", frozen.get("errors"))), failures)
	var events := _rule_events(frozen)
	_expect(events.size() == 1 and events[0].rule == Rules.CHARM_FREEZE and events[0].charm == "charm.big", "one rule event names the frozen Charm", failures)
	_expect(_texts(frozen, frame).has("Charm Freeze: Big, the leftmost Charm, did nothing"), "the log names the frozen Charm", failures)
	var swapped: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [flat, big], [FREEZE]))
	_expect(swapped.ok and swapped.mult == 34.0 and swapped.pin_value == 140.0, "moved to the left, the other Charm is the frozen one", failures)
	_expect(Rules.resolve(_frame([_roll(1, ALL)], _pins(), [big, flat])).score == 200 * 34, "without the rule both apply", failures)
	var ends := _charm("charm.ends_of_the_row", [{"op": "add_value", "amount": 30, "trigger": "charm", "scope": "frame", "condition": {"slot": "leftmost"}},
		{"op": "multiply_mult", "amount": 2, "trigger": "charm", "scope": "frame", "condition": {"slot": "rightmost"}}])
	var right: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [flat, ends], [FREEZE]))
	_expect(right.ok and right.mult == 8.0 and right.pin_value == 140.0, "the frozen Charm keeps its slot: the second is still rightmost (×2), not leftmost", failures)
	var none: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [], [FREEZE]))
	_expect(none.ok and none.score == 560 and _rule_events(none).is_empty(), "with no Charm there is nothing to freeze and no rule line", failures)
	var trophy := _charm("charm.trophy_case", [{"op": "grow_value", "amount": 1, "trigger": "charm", "scope": "run", "condition": {"category": ["strike"]}}])
	var grows: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [flat, trophy], [FREEZE]))
	var still: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [trophy, flat], [FREEZE]))
	_expect(grows.future_effects.any(func(e): return e.op == "grow_value") and not still.future_effects.any(func(e): return e.op == "grow_value"),
		"a frozen Charm's growth waits: none in the leftmost slot, as ever in the second", failures)
	var run = Inventory.create(catalogue, ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"], ["ball.hook"], 0)
	run.charms.append(Inventory._entry("charm.patient_investor", 5))
	run.charms.append(Inventory._entry("charm.patient_investor", 5))
	var summary: Dictionary = run.settle_match(2, true)
	_expect(int(run.charms[0].get("growth", 0)) == 0 and int(run.charms[1].get("growth", 0)) == 1 and summary.grown.size() == 1,
		"at match end the leftmost Charm does not grow under Charm Freeze; the second does", failures)
	run.settle_match(2)
	_expect(int(run.charms[0].get("growth", 0)) == 1, "the next match, without the rule, it grows again", failures)
	var bad := _frame([_roll(1, ALL)], _pins(), [big], [FREEZE])
	bad.context["charm_freeze"] = 1
	_expect(not Rules.validate(bad).is_empty(), "charm_freeze must be a boolean", failures)

static func _fading(failures: Array[String]) -> void:
	var frame := _frame([_roll(1, ALL)], _pins(), [], [FADING])
	var faded: Dictionary = Rules.resolve(frame)
	_expect(faded.ok and faded.pin_value == 90.0 and faded.score == 360, "a Fading strike: ten Wood pins add 5 each, 50 + 40 = 90 × 4 = 360 (%s)" % str(faded.get("score", faded.get("errors"))), failures)
	_expect(_texts(faded, frame).any(func(t): return t.ends_with("(Fading: half of 10, rounded down)")), "the log says each pin's Value was halved", failures)
	var spare := [_roll(1, [1, 2, 3, 4, 5, 6]), _roll(2, [7, 8, 9, 10])]
	var plain_spare: Dictionary = Rules.resolve(_frame(spare))
	var faded_spare: Dictionary = Rules.resolve(_frame(spare, _pins(), [], [FADING]))
	_expect(faded_spare.ok and plain_spare.pin_value - faded_spare.pin_value == 30.0, "a spare: only roll 1's six pins are halved (30 less)", failures)
	var odd: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins([{"op": "add_value", "amount": 7, "trigger": "fallen", "scope": "frame"}]), [], [FADING]))
	_expect(odd.ok and odd.pin_value == 70.0, "halves are rounded down per pin: 7 → 3, 30 + 40 = 70", failures)
	var both_frame := _frame([_roll(1, ALL)], _pins(), [], [DULL, FADING])
	var both: Dictionary = Rules.resolve(both_frame)
	var event: Dictionary = both.events.filter(func(e): return e.has("faded_from"))[0] if both.ok and both.events.any(func(e): return e.has("faded_from")) else {}
	_expect(both.ok and both.pin_value == 70.0 and float(event.get("dulled_from", 0)) == 10.0 and float(event.get("faded_from", 0)) == 7.0,
		"after Dull Pins: 10 → 7 → 3, 30 + 40 = 70 (%s)" % str(both.get("pin_value", both.get("errors"))), failures)
	var flat := _charm("charm.flat_bonus", [{"op": "add_value", "amount": 60, "trigger": "charm", "scope": "frame"}])
	var big := _charm("charm.big", [{"op": "add_mult", "amount": 2, "trigger": "charm", "scope": "frame"}])
	var charmed: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [flat, big], [FADING]))
	_expect(charmed.ok and charmed.pin_value == 150.0 and charmed.mult == 6.0, "Charm Value and Mult are not halved: 90 + 60, Mult 6", failures)
	var echoed: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 2, [ECHO])], _pins(), [], [FADING]))
	_expect(echoed.ok and echoed.pin_value == 95.0, "a retriggered first-roll pin is halved each time: 90 + 5", failures)
	var rack := _pins()
	rack[4] = {"position": 5, "item_id": "pin.mimic", "effects": [{"op": "copy_neighbour", "amount": 1, "trigger": "fallen", "scope": "frame"}]}
	rack[1] = {"position": 2, "item_id": "pin.rich", "effects": [{"op": "add_value", "amount": 25, "trigger": "fallen", "scope": "frame"}]}
	var copied: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], rack, [], [FADING]))
	_expect(copied.ok and copied.pin_value == 104.0, "the mimic copies pin 2's full 25, then it is halved as its own: 40 + 8 × 5 + 12 + 12 = 104 (%s)" % str(copied.get("pin_value", copied.get("errors"))), failures)
	var late := _frame([_roll(1, []), _roll(2, ALL)], _pins(), [], [FADING])
	var unfaded: Dictionary = Rules.resolve(late)
	_expect(unfaded.ok and unfaded.pin_value == Rules.resolve(_frame([_roll(1, []), _roll(2, ALL)])).pin_value and not unfaded.events.any(func(e): return e.has("faded_from")),
		"after a gutter ball, roll 2's pins are not halved", failures)
	var bad := _frame([_roll(1, ALL)], _pins(), [], [FADING])
	bad.context["fading"] = "yes"
	_expect(not Rules.validate(bad).is_empty(), "fading must be a boolean", failures)

static func _lanes(failures: Array[String]) -> void:
	_expect(is_equal_approx(Lane.MIRROR_F, 42.0 * 0.3048), "the Mirror Line sits at 42 ft, past the oil", failures)
	_expect(Lane.ghost_samples() == 26, "a Ghost Line path holds a sample a foot from 20 to 45 ft (26)", failures)
	var path: Array = []
	for i in Lane.ghost_samples():
		path.append(0.1)
	var v := Vector3(0.0, 0.0, -6.0)
	_expect(is_equal_approx(Lane.ghost_target(path, 8.0), 0.1) and is_nan(Lane.ghost_target(path, 5.0)) and is_nan(Lane.ghost_target(path, 14.0)) and is_nan(Lane.ghost_target([], 8.0)),
		"the previous line is read from 20 to 45 ft, nowhere else", failures)
	var ramp: Array = []
	for i in Lane.ghost_samples():
		ramp.append(i * 0.01)
	_expect(is_equal_approx(Lane.ghost_target(ramp, Lane.GHOST_START_F + 2.5 * Lane.GHOST_STEP), 0.025), "between samples the line is interpolated", failures)
	var pull := Lane.ghost_force(Lane.GHOST_LINE, path, 8.0, 0.0, v, Lane.BALL_MASS)
	_expect(pull.x > 0.0 and is_equal_approx(pull.x, Lane.GHOST_GAIN * 0.1 * Lane.BALL_MASS) and pull.y == 0.0 and pull.z == 0.0,
		"the ball is pulled sideways toward the previous line", failures)
	_expect(Lane.ghost_force(Lane.GHOST_LINE, path, 8.0, 0.2, v, Lane.BALL_MASS).x < 0.0, "from the other side, the other way", failures)
	_expect(Lane.ghost_force(Lane.GHOST_LINE, path, 8.0, 0.1, v, Lane.BALL_MASS) == Vector3.ZERO, "on the line, no pull", failures)
	_expect(Lane.ghost_force(Lane.GHOST_LINE, path, 8.0, 0.0, Vector3(0.1, 0.0, -6.0), Lane.BALL_MASS).x < pull.x, "moving toward the line, the pull is damped", failures)
	_expect(is_equal_approx(Lane.ghost_force(Lane.GHOST_LINE, path, 8.0, -0.4, v, Lane.BALL_MASS).x, Lane.GHOST_MAX * Lane.BALL_MASS), "the pull is capped", failures)
	_expect(Lane.ghost_force(Lane.GHOST_LINE, [], 8.0, 0.0, v, Lane.BALL_MASS) == Vector3.ZERO and Lane.ghost_force(Lane.MIRROR, path, 8.0, 0.0, v, Lane.BALL_MASS) == Vector3.ZERO
		and Lane.ghost_force(Lane.GHOST_LINE, path, 4.0, 0.0, v, Lane.BALL_MASS) == Vector3.ZERO and Lane.ghost_force(Lane.GHOST_LINE, path, 8.0, Lane.LANE_HALF_WIDTH + 0.05, v, Lane.BALL_MASS) == Vector3.ZERO,
		"no pull with no previous roll, on another lane, before 20 ft or in the gutter", failures)
	_expect(is_equal_approx(Lane.ghost_force(Lane.GHOST_LINE, path, 8.0, 0.0, v, Lane.BALL_MASS * 1.6).x / (Lane.BALL_MASS * 1.6), pull.x / Lane.BALL_MASS), "the same drift whatever the ball's mass", failures)
	_expect(Lane.lane_force(Lane.MIRROR, 8.0, 0.2, v, Lane.BALL_MASS) == Vector3.ZERO and Lane.lane_force(Lane.GHOST_LINE, 8.0, 0.2, v, Lane.BALL_MASS) == Vector3.ZERO
		and Lane.ball_friction(3.0, Lane.MIRROR, 0.0) == Lane.ball_friction(3.0, "lane_condition.house_oil", 0.0)
		and Lane.ball_friction(13.0, Lane.GHOST_LINE, 0.0) == Lane.ball_friction(13.0, "lane_condition.house_oil", 0.0),
		"the oil and the other lane forces are House Oil's on both", failures)
