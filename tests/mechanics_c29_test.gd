extends RefCounted
## E18-C29 (the rules and lanes of E17-L04): the Royal League's three boss rules, two
## lane conditions and the frame facts its items need.
## - One and Done: every frame is roll 1 alone (no spares); a non-strike is open.
## - Court Order: unless the head pin falls first, the frame's Pin Value is halved after
##   the Charms, before banking.
## - Mult Cap: the frame's Mult is held at 30 (20 before E22-L04) after the Charms and Court Order.
## - Facts: the frame's first pin down (`first_fallen`, roll 1's, else roll 2's), a
##   pin's rack spot (`at`), a Charm's slot (`slot`), and `copy_neighbour` (P4).
## - Brass Inlay: no friction on the centre strip to 40 ft; the Crowned Lane pushes an
##   off-centre ball outward between 15 and 45 ft. The physics suite rolls both through
##   a real lane (physics_test `_royal`).
const ContentSet = preload("res://src/rules/content_set.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Division = preload("res://src/rules/division_run.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ONE := "boss_rule.one_and_done"
const COURT := "boss_rule.court_order"
const CAP := "boss_rule.mult_cap"
const DULL := "boss_rule.dull_pins"
const IDS := [ONE, COURT, CAP, "lane_condition.inlay", "lane_condition.crowned"]
const WOOD := {"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("slice").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 0.0),
		"the three Royal rules and two Royal lanes are in the catalogue, never sold", failures)
	_expect(RivalRules.unknown([ONE, COURT, CAP]).is_empty(), "the Royal rules are known rules", failures)
	for rule in [ONE, COURT, CAP]:
		_expect(RivalRules.summary(rule).length() > 30 and RivalRules.summary(rule) != rule, "%s has a summary" % rule, failures)
		_expect(RivalRules.lane_rules([rule]).is_empty(), "%s does not change the roll's physics" % rule, failures)
	_expect(RivalRules.frame_context([ONE, COURT, CAP], {"match_frame": 2}) == {"match_frame": 2, "single_roll": true, "first_pin_required": true, "mult_cap": 25}
		and RivalRules.frame_context([DULL], {"match_frame": 2}) == {"match_frame": 2, "pin_value_scale": 0.75},
		"each Royal rule sets its own frame context; the others leave it alone", failures)
	_one_and_done(failures)
	_court_order(failures)
	_mult_cap(failures)
	_first_fallen(failures)
	_at_and_slot(failures)
	_copy_neighbour(failures)
	_lanes(failures)
	var royal: Dictionary = Contracts.read_json("res://content/leagues/royal.json")
	for d in royal.divisions:
		var errors := Division.validate_spec(d, catalogue)
		_expect(errors.is_empty(), "Royal Division %d validates against the shipped catalogue: %s" % [int(d.division), str(errors)], failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)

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

static func _one_and_done(failures: Array[String]) -> void:
	var open := _frame([_roll(1, [1, 2, 3, 4, 5, 6])], _pins(), [], [ONE])
	var resolved: Dictionary = Rules.resolve(open)
	_expect(Rules.validate(open).is_empty() and resolved.ok and resolved.category == "open" and resolved.score == 60,
		"under One and Done a six-pin first roll is a whole open frame: 60 × 1 = 60 (%s)" % str(resolved.get("score", resolved.get("errors"))), failures)
	var plain := _frame([_roll(1, [1, 2, 3, 4, 5, 6])])
	_expect(not Rules.validate(plain).is_empty(), "without the rule the same frame is incomplete", failures)
	var two := _frame([_roll(1, [1, 2, 3]), _roll(2, [4, 5])], _pins(), [], [ONE])
	_expect(Rules.validate(two).any(func(e): return String(e).contains("roll 1 alone")), "under One and Done a second roll is refused", failures)
	var strike: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [], [ONE]))
	_expect(strike.ok and strike.score == 560, "a strike under One and Done scores as ever: 560", failures)
	var one_roll := [{"roll_result": {"fallen_positions": [1, 2, 3]}}]
	var two_rolls := [{"roll_result": {"fallen_positions": [1, 2, 3]}}, {"roll_result": {"fallen_positions": [4]}}]
	_expect(Builder.is_complete(one_roll, true) and not Builder.is_complete(one_roll) and not Builder.is_complete(two_rolls, true) and Builder.is_complete(two_rolls),
		"the builder ends a frame after roll 1 under One and Done, after roll 2 otherwise", failures)
	_expect(RivalRules.single_roll([ONE, COURT]) and not RivalRules.single_roll([COURT, CAP]), "only One and Done makes every frame a single roll", failures)
	_expect(RivalRules.bank([ONE], resolved).notes == ["One and Done: The frame ended after its first roll"] and RivalRules.bank([ONE], strike).notes.is_empty(),
		"the log says an open frame ended after its first roll, and says nothing after a strike", failures)

static func _court_order(failures: Array[String]) -> void:
	var headed: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 1)], _pins(), [], [COURT]))
	_expect(headed.ok and headed.score == 560 and _rule_events(headed).is_empty(), "the head pin first: the strike banks 560, no rule step", failures)
	var frame := _frame([_roll(1, ALL, 3)], _pins(), [], [COURT])
	var crooked: Dictionary = Rules.resolve(frame)
	_expect(crooked.ok and crooked.pin_value == 70.0 and crooked.score == 280, "pin 3 first: (40 + 100) halved to 70, × 4 = 280 (%s)" % str(crooked.get("score", crooked.get("errors"))), failures)
	var event: Dictionary = _rule_events(crooked)[0] if not _rule_events(crooked).is_empty() else {}
	_expect(event.get("rule", "") == Rules.COURT_ORDER and float(event.get("from", 0)) == 140.0 and int(event.get("first_fallen", 0)) == 3 and crooked.get("facts", {}).get("first_fallen", 0) == 3,
		"the rule event keeps the Value before and the pin that fell first", failures)
	var steps := ScoreLog.steps(crooked, frame)
	_expect(steps.any(func(s): return String(s.text) == "Court Order: pin 3 fell first, not the head pin, so the Value is halved (140 → 70)"), "the log explains the halving", failures)
	var favourite := _charm("charm.flat_bonus", [{"op": "add_value", "amount": 60, "trigger": "charm", "scope": "frame"}])
	var charmed: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 3)], _pins(), [favourite], [COURT]))
	_expect(charmed.ok and charmed.pin_value == 100.0, "the halving comes after the Charms: (140 + 60) / 2 = 100", failures)
	var late: Dictionary = Rules.resolve(_frame([_roll(1, []), _roll(2, [1, 2, 3])], _pins(), [], [COURT]))
	_expect(late.ok and late.pin_value == 30.0 and _rule_events(late).is_empty(), "a gutter ball, then the head pin first on roll 2: not halved (30)", failures)
	var nothing := _frame([_roll(1, []), _roll(2, [])], _pins(), [], [COURT])
	var blank: Dictionary = Rules.resolve(nothing)
	_expect(blank.ok and blank.score == 0 and ScoreLog.steps(blank, nothing).any(func(s): return String(s.text).begins_with("Court Order: no pin fell")), "no pin down: halved, and the log says no pin fell", failures)
	_expect(Rules.resolve(_frame([_roll(1, ALL, 3)])).score == 560, "without the rule the order does not matter", failures)
	var bad := _frame([_roll(1, ALL, 3)], _pins(), [], [COURT])
	bad.context["first_pin_required"] = "yes"
	_expect(not Rules.validate(bad).is_empty(), "first_pin_required must be a boolean", failures)

static func _mult_cap(failures: Array[String]) -> void:
	var big := _charm("charm.big", [{"op": "add_mult", "amount": 30, "trigger": "charm", "scope": "frame"}])
	var frame := _frame([_roll(1, ALL)], _pins(), [big], [CAP])
	var capped: Dictionary = Rules.resolve(frame)
	_expect(capped.ok and capped.mult == 25.0 and capped.score == 3500, "a strike with +30 Mult: 34 held at 25, 140 × 25 = 3500 (%s)" % str(capped.get("score", capped.get("errors"))), failures)
	_expect(ScoreLog.steps(capped, frame).any(func(s): return String(s.text) == "Mult Cap: Mult is held at 25 (was 34)"), "the log names the cap and the Mult it held", failures)
	var under: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [], [CAP]))
	_expect(under.ok and under.score == 560 and _rule_events(under).is_empty(), "a Mult under the cap is untouched, with no rule step", failures)
	var rich := _pins([{"op": "add_value", "amount": 100, "trigger": "fallen", "scope": "frame"}])
	var valued: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], rich, [big], [CAP]))
	_expect(valued.ok and valued.pin_value == 1040.0 and valued.score == 26000, "Value is never capped: 1040 × 25", failures)
	var both: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 3)], _pins(), [big], [COURT, CAP]))
	var order: Array = _rule_events(both).map(func(e): return e.rule)
	_expect(both.ok and both.score == 1750 and order == [Rules.COURT_ORDER, Rules.MULT_CAP], "Court Order then Mult Cap: 70 × 25 = 1750", failures)
	var bad := _frame([_roll(1, ALL)], _pins(), [], [CAP])
	bad.context["mult_cap"] = 0
	_expect(not Rules.validate(bad).is_empty(), "a Mult cap below 1 is refused", failures)

static func _first_fallen(failures: Array[String]) -> void:
	var spear := {"op": "add_value", "amount": 5, "trigger": "fallen", "scope": "frame", "condition": {"first_fallen": "self"}}
	var pins := _pins([WOOD, spear])
	var head: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 1)], pins))
	var five: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 5)], pins))
	_expect(head.ok and head.pin_value == 145.0 and five.ok and five.pin_value == 145.0, "first_fallen \"self\": only the pin that fell first adds its 5", failures)
	var late: Dictionary = Rules.resolve(_frame([_roll(1, []), _roll(2, [3, 5], 3)], pins))
	_expect(late.ok and late.facts.first_fallen == 3 and late.pin_value == 25.0, "after a gutter ball the frame's first pin down is roll 2's", failures)
	var both: Dictionary = Rules.resolve(_frame([_roll(1, [2, 4], 4), _roll(2, [1], 1)], pins))
	_expect(both.ok and both.facts.first_fallen == 4, "roll 1's first pin down wins over roll 2's", failures)
	var mixed := _pins()
	mixed[2] = {"position": 3, "item_id": "pin.ruby", "effects": [WOOD]}
	var named := _charm("charm.royal_watch", [{"op": "add_mult", "amount": 3, "trigger": "charm", "scope": "frame", "condition": {"first_fallen": "pin.ruby"}}])
	_expect(Rules.resolve(_frame([_roll(1, ALL, 3)], mixed, [named])).mult == 7.0 and Rules.resolve(_frame([_roll(1, ALL, 1)], mixed, [named])).mult == 4.0,
		"first_fallen naming a pin item holds when that item fell first", failures)
	var bad := _frame([_roll(1, [1, 2], 7), _roll(2, [])])
	_expect(not Rules.validate(bad).is_empty(), "a roll's first pin down must be one that fell", failures)
	var wrong := _pins([WOOD, {"op": "add_value", "amount": 5, "trigger": "fallen", "scope": "frame", "condition": {"first_fallen": "ball.house"}}])
	_expect(not Rules.validate(_frame([_roll(1, ALL)], wrong)).is_empty(), "first_fallen names \"self\" or a pin item", failures)
	var built := Builder.first_fallen({"knockdowns": [{"position": 6, "sequence": 4, "cause": "pin"}, {"position": 3, "sequence": 2, "cause": "pin"}, {"position": 1, "sequence": 3, "cause": "ball"}]})
	_expect(built == 3 and Builder.first_fallen({"knockdowns": []}) == 0, "the builder takes the lowest knockdown sequence, whatever knocked it down", failures)
	# Play note (owner, 2026-12-09): a pocket strike where the ball meets the head pin
	# first, but pin 3 tips past the fall tilt first. The head pin fell first.
	var pocket := {"knockdowns": [
		{"position": 3, "sequence": 1, "tick": 108, "struck": 102, "cause": "ball"},
		{"position": 1, "sequence": 2, "tick": 114, "struck": 100, "cause": "ball"},
		{"position": 6, "sequence": 3, "tick": 120, "struck": 110, "cause": "pin"},
		{"position": 9, "sequence": 4, "tick": 125, "cause": "environment"}]}
	_expect(Builder.first_fallen(pocket) == 1, "the pin struck first that went down fell first, though another tipped before it", failures)
	pocket.knockdowns[1].struck = 102
	_expect(Builder.first_fallen(pocket) == 3, "struck together, the knockdown order decides", failures)
	pocket.knockdowns[0].erase("struck")
	pocket.knockdowns[1].erase("struck")
	_expect(Builder.first_fallen(pocket) == 3, "a log saved without first contacts keeps the knockdown order", failures)

static func _at_and_slot(failures: Array[String]) -> void:
	var corners := {"op": "add_value", "amount": 7, "trigger": "fallen", "scope": "frame", "condition": {"at": [7, 10]}}
	var at: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins([WOOD, corners])))
	_expect(at.ok and at.pin_value == 154.0, "`at` [7, 10]: only the corner pins add their 7 (140 + 14)", failures)
	var ends := _charm("charm.ends_of_the_row", [{"op": "add_value", "amount": 30, "trigger": "charm", "scope": "frame", "condition": {"slot": "leftmost"}},
		{"op": "multiply_mult", "amount": 2, "trigger": "charm", "scope": "frame", "condition": {"slot": "rightmost"}}])
	var other := _charm("charm.flat_bonus", [{"op": "add_value", "amount": 0, "trigger": "charm", "scope": "frame"}])
	var left: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [ends, other]))
	var right: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [other, ends]))
	var middle: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [other, ends, other]))
	var alone: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [ends]))
	_expect(left.pin_value == 170.0 and left.mult == 4.0, "in the leftmost slot: +30 Value only", failures)
	_expect(right.pin_value == 140.0 and right.mult == 8.0, "in the rightmost slot: ×2 Mult only", failures)
	_expect(middle.pin_value == 140.0 and middle.mult == 4.0, "in a middle slot: neither", failures)
	_expect(alone.pin_value == 170.0 and alone.mult == 8.0, "alone in the row it is both leftmost and rightmost", failures)
	var copy := _charm("charm.copycat", [{"op": "copy_right", "amount": 1, "trigger": "charm", "scope": "frame"}])
	var copied: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [copy, ends, other]))
	_expect(copied.ok and copied.pin_value == 170.0 and copied.mult == 4.0, "a copy is judged at its own slot: the copy at slot 1 adds +30; the original at slot 2 adds nothing (%s)" % str([copied.get("pin_value"), copied.get("mult")]), failures)
	var pin_slot := _pins([WOOD, {"op": "add_value", "amount": 5, "trigger": "fallen", "scope": "frame", "condition": {"slot": "leftmost"}}])
	_expect(not Rules.validate(_frame([_roll(1, ALL)], pin_slot)).is_empty(), "`slot` is a Charm's condition, refused on a pin", failures)
	var charm_at := _charm("charm.nope", [{"op": "add_value", "amount": 5, "trigger": "charm", "scope": "frame", "condition": {"at": [1]}}])
	_expect(not Rules.validate(_frame([_roll(1, ALL)], _pins(), [charm_at])).is_empty(), "`at` is a pin's condition, refused on a Charm", failures)
	var far := _pins([WOOD, {"op": "add_value", "amount": 5, "trigger": "fallen", "scope": "frame", "condition": {"at": [11]}}])
	_expect(not Rules.validate(_frame([_roll(1, ALL)], far)).is_empty(), "`at` lists rack spots 1 to 10", failures)

static func _copy_neighbour(failures: Array[String]) -> void:
	var mimic := {"position": 5, "item_id": "pin.mimic", "effects": [{"op": "copy_neighbour", "amount": 1, "trigger": "fallen", "scope": "frame"}]}
	var rack := _pins()
	rack[4] = mimic
	rack[1] = {"position": 2, "item_id": "pin.rich", "effects": [{"op": "add_value", "amount": 25, "trigger": "fallen", "scope": "frame"}]}
	var frame := _frame([_roll(1, ALL)], rack)
	var strike: Dictionary = Rules.resolve(frame)
	_expect(strike.ok and strike.pin_value == 170.0, "the mimic at 5 copies its richest fallen neighbour, pin 2's 25: 40 + 80 + 25 + 25 = 170 (%s)" % str(strike.get("pin_value", strike.get("errors"))), failures)
	var event: Dictionary = strike.events.filter(func(e): return e.has("copy_spot"))[0] if strike.ok and strike.events.any(func(e): return e.has("copy_spot")) else {}
	_expect(int(event.get("copy_spot", 0)) == 2 and event.get("source", "") == "pin:5", "the copy names the spot it copied", failures)
	_expect(ScoreLog.steps(strike, frame).any(func(s): return String(s.text).contains("(copies pin 2's Value)")), "the log says whose Value was copied", failures)
	var standing: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 4, 5, 6, 8, 9]), _roll(2, [])], rack))
	_expect(standing.ok and standing.pin_value == 70.0, "with pin 2 standing it copies a Wood neighbour's 10: 60 + 10", failures)
	var echoed: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 2, [{"op": "retrigger", "amount": 1, "trigger": "ball", "scope": "roll"}])], rack))
	_expect(echoed.ok and echoed.pin_value == 220.0, "a retriggered neighbour's whole Value is copied: 40 + 80 + 50 + 50 = 220 (%s)" % str(echoed.get("pin_value", echoed.get("errors"))), failures)
	var echo_mimic: Dictionary = Rules.resolve(_frame([_roll(1, ALL, 5, [{"op": "retrigger", "amount": 1, "trigger": "ball", "scope": "roll"}])], rack))
	_expect(echo_mimic.ok and echo_mimic.pin_value == 170.0, "the copy itself is not retriggered (%s)" % str(echo_mimic.get("pin_value", echo_mimic.get("errors"))), failures)
	var dull: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], rack, [], [DULL]))
	_expect(dull.ok and dull.pin_value == 132.0, "under Dull Pins the full 25 is copied, then dulled as the mimic's own: 40 + 8 × 7 + 18 + 18 = 132 (%s)" % str(dull.get("pin_value", dull.get("errors"))), failures)
	var alone: Dictionary = Rules.resolve(_frame([_roll(1, [5]), _roll(2, [])], rack))
	_expect(alone.ok and alone.pin_value == 0.0, "with no fallen neighbour there is nothing to copy", failures)
	var bad := rack.duplicate(true)
	bad[4].effects[0].amount = 2
	_expect(not Rules.validate(_frame([_roll(1, ALL)], bad)).is_empty(), "copy_neighbour has amount 1", failures)
	var on_charm := _charm("charm.nope", [{"op": "copy_neighbour", "amount": 1, "trigger": "fallen", "scope": "frame"}])
	_expect(not Rules.validate(_frame([_roll(1, ALL)], _pins(), [on_charm])).is_empty(), "copy_neighbour is a pin's effect", failures)

static func _lanes(failures: Array[String]) -> void:
	var v := Vector3(0.0, 0.0, -6.0)
	_expect(Lane.on_inlay(Lane.INLAY, 3.0, 0.0) and Lane.on_inlay(Lane.INLAY, 3.0, -Lane.INLAY_HALF_WIDTH) and not Lane.on_inlay(Lane.INLAY, 3.0, Lane.INLAY_HALF_WIDTH + 0.01)
		and not Lane.on_inlay(Lane.INLAY, Lane.INLAY_END_F, 0.0) and not Lane.on_inlay("lane_condition.house_oil", 3.0, 0.0),
		"the strip is five boards down the middle to 40 ft, on Brass Inlay only", failures)
	_expect(is_equal_approx(Lane.INLAY_HALF_WIDTH * 2.0, Lane.BOARD_WIDTH * 5.0), "five boards across", failures)
	_expect(Lane.ball_friction(3.0, Lane.INLAY, 0.0) == Lane.INLAY_FRICTION and Lane.ball_friction(3.0, Lane.INLAY, 0.3) == Lane.OIL_FRICTION
		and Lane.ball_friction(13.0, Lane.INLAY, 0.0) == Lane.ball_friction(13.0, "lane_condition.house_oil", 0.0), "no friction on the strip; House Oil off it and past 40 ft", failures)
	_expect(Lane.lane_force(Lane.INLAY, 3.0, 0.0, v, Lane.BALL_MASS) == Vector3.ZERO, "Brass Inlay pushes nothing", failures)
	var out := Lane.lane_force(Lane.CROWNED, 8.0, 0.2, v, Lane.BALL_MASS)
	_expect(out.is_equal_approx(Vector3(Lane.CROWN_GAIN * 0.2 * Lane.BALL_MASS, 0.0, 0.0)) and Lane.lane_force(Lane.CROWNED, 8.0, -0.2, v, Lane.BALL_MASS).is_equal_approx(-out),
		"the crown pushes an off-centre ball outward, either side", failures)
	_expect(Lane.lane_force(Lane.CROWNED, 8.0, 0.4, v, Lane.BALL_MASS).x > out.x and Lane.lane_force(Lane.CROWNED, 8.0, 0.0, v, Lane.BALL_MASS) == Vector3.ZERO,
		"the push grows with the distance off the centre, which runs true", failures)
	_expect(Lane.lane_force(Lane.CROWNED, 4.0, 0.2, v, Lane.BALL_MASS) == Vector3.ZERO and Lane.lane_force(Lane.CROWNED, 14.0, 0.2, v, Lane.BALL_MASS) == Vector3.ZERO
		and Lane.lane_force(Lane.CROWNED, 8.0, Lane.LANE_HALF_WIDTH + 0.05, v, Lane.BALL_MASS) == Vector3.ZERO, "only between 15 and 45 ft, and not in the gutter", failures)
	_expect(is_equal_approx(Lane.lane_force(Lane.CROWNED, 8.0, 0.2, v, Lane.BALL_MASS * 1.6).x / (Lane.BALL_MASS * 1.6), out.x / Lane.BALL_MASS), "the same drift whatever the ball's mass", failures)
