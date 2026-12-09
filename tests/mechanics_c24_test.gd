extends RefCounted
## E18-C24 (DC-S2, batches E17-D19 and E17-D01's Gold Ball): the rule pieces and the
## second Salvage batch.
## - per `fallen_roll` with `per_every` and `per_max`: Gold Ball pays $1 for every three
##   pins its roll knocks down, at most $3; a payout scales per count only with a cap;
## - a ball modification's weight (Ballast) and drift hold (True Rail), carried into the
##   roll by ItemPhysics.roll_rules (physics_test rolls them on Grit and Warped Boards);
## - the items: Gold Ball, Iron Pin, Ballast, True Rail, Spread, Strongbox.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["ball.gold", "pin.iron", "ball_mod.ballast", "ball_mod.true_rail", "pin_mod.spread", "pin_mod.strongbox"]
const GOLD := {"op": "payout", "amount": 1, "trigger": "ball", "scope": "frame", "per": "fallen_roll", "per_every": 3, "per_max": 3}

static func run() -> Array[String]:
	var failures: Array[String] = []
	_stepped(failures)
	_validation(failures)
	var catalogue: Dictionary = ContentSet.load_set("salvage_c20").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0),
		"the six are in the Salvage fixture's catalogue, implemented and offered (E22-L03)", failures)
	for set_id in ["house", "neon"]:
		var there: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in there), "%s has them too, once unlocked (E22-L03; owner, 2026-11-30)" % set_id, failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_physics(items, failures)
	_items(catalogue, items, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c24: " + label)

static func _frame(first: Array, second: Array = []) -> Dictionary:
	var pins: Array = []
	for p in ALL:
		pins.append({"position": p, "item_id": "pin.wood", "effects": [{"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}]})
	var rolls: Array = [{"roll_index": 1, "ball_id": "ball.gold", "fallen_positions": first, "accuracy": "miss", "effects": [GOLD.duplicate()]}]
	if first.size() != 10:
		rolls.append({"roll_index": 2, "ball_id": "ball.gold", "fallen_positions": second, "accuracy": "miss", "effects": [GOLD.duplicate()]})
	return {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": [], "context": {"match_frame": 1}}

static func _paid(result: Dictionary) -> Array:
	return result.get("future_effects", []).filter(func(e): return e.op == "payout").map(func(e): return [e.source, int(e.amount)])

static func _stepped(failures: Array[String]) -> void:
	_expect(_paid(Rules.resolve(_frame(ALL))) == [["roll:1", 3]], "a strike's ten pins pay $3 (three steps, at the cap)", failures)
	_expect(_paid(Rules.resolve(_frame([1, 2, 3, 4, 5, 6, 7], [8, 9]))) == [["roll:1", 2]], "seven then two: $2 for the first roll, nothing for two pins", failures)
	_expect(_paid(Rules.resolve(_frame([1, 2], [3, 4, 5, 6, 7, 8]))) == [["roll:2", 2]], "each roll counts its own pins", failures)
	var steps := ScoreLog.steps(Rules.resolve(_frame(ALL)), _frame(ALL), {"ball.gold": "Gold Ball"})
	_expect(steps.any(func(s): return String(s.text).contains("+$3 (3 × $1 for every 3 pins this roll)")), "the log shows the steps", failures)
	_expect(ScoreLog.item_text({"id": "ball.gold", "category": "ball", "effects": [GOLD]}) == "+$1 for every 3 pins this roll, at most $3", "the card reads \"+$1 for every 3 pins this roll, at most $3\": %s" % ScoreLog.item_text({"id": "ball.gold", "category": "ball", "effects": [GOLD]}), failures)

static func _validation(failures: Array[String]) -> void:
	var bad := {
		"an uncapped payout per count": func(f): f.rolls[0].effects = [{"op": "payout", "amount": 1, "trigger": "ball", "scope": "frame", "per": "fallen_roll"}],
		"per_every without a per count": func(f): f.rolls[0].effects = [{"op": "add_mult", "amount": 1, "trigger": "ball", "scope": "frame", "per_every": 2}],
		"per_max of 0": func(f): f.rolls[0].effects[0].per_max = 0,
		"fallen_roll on a pin": func(f): f.pins[0].effects.append({"op": "add_value", "amount": 1, "trigger": "fallen", "scope": "frame", "per": "fallen_roll"}),
	}
	for label in bad:
		var f := _frame(ALL)
		bad[label].call(f)
		_expect(not Rules.validate(f).is_empty(), "refused: " + label, failures)

static func _physics(items: Dictionary, failures: Array[String]) -> void:
	var house: Dictionary = items.get("ball.house", {})
	var ballast := ItemPhysics.roll_rules(house, items["ball_mod.ballast"])
	_expect(is_equal_approx(float(ballast.get("mass_scale", 0.0)), 1.3) and is_equal_approx(float(ballast.get("spin_scale", 0.0)), 0.85), "Ballast brings 1.3× weight and 0.85× hook to its roll", failures)
	var rail := ItemPhysics.roll_rules(house, items["ball_mod.true_rail"])
	_expect(bool(rail.get("drift_hold", false)) and not rail.has("mass_scale"), "True Rail brings the drift hold to its roll", failures)
	_expect(ItemPhysics.roll_rules(house, {}).is_empty(), "a plain card brings nothing", failures)

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, extras: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, extras)
	return Rules.resolve(built.frame) if built.ok else {"ok": false, "errors": built.errors}

static func _loadout(pins: Dictionary = {}, pin_mods: Dictionary = {}, links: Dictionary = {}) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	var out := {"pins": rack, "charms": [], "pin_mods": pin_mods}
	if not links.is_empty(): out["pin_mod_links"] = links
	return out

static func _items(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	# Gold Ball through the real builder.
	var report := Scoring.report(1, ALL, ALL)
	for key in ["launch", "roll_result", "knockdown_log"]: report[key].ball_id = "ball.gold"
	var r := _resolve(catalogue, _loadout(), [report])
	_expect(r.ok and _paid(r) == [["roll:1", 3]], "a Gold Ball strike pays $3: %s" % str(r.get("errors", _paid(r))), failures)
	# Iron Pin: +8, and +12 more when the ball hits it first (the report's first knockdown).
	var wood: float = _resolve(catalogue, _loadout(), [Scoring.report(1, ALL, ALL)]).pin_value
	r = _resolve(catalogue, _loadout({1: "pin.iron"}), [Scoring.report(1, ALL, ALL)])
	_expect(r.ok and r.pin_value == wood - 10.0 + 20.0, "an Iron Pin hit first adds 8 + 12 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({4: "pin.iron"}), [Scoring.report(1, ALL, ALL)])
	_expect(r.ok and r.pin_value == wood - 10.0 + 8.0, "hit by another pin it adds 8", failures)
	_expect(float(items["pin.iron"].physics.mass_scale) == 1.5, "and it is heavy (1.5×)", failures)
	# Spread (SPREAD-2, owner 2026-12-09): +10 on its pin and on the linked neighbour,
	# only when both fall in the same roll.
	r = _resolve(catalogue, _loadout({}, {5: "pin_mod.spread"}, {5: 9}), [Scoring.report(1, ALL, ALL)])
	_expect(r.ok and r.pin_value == wood + 20.0, "Spread on 5 linked to 9, both down in one roll: 10 on each", failures)
	r = _resolve(catalogue, _loadout({}, {5: "pin_mod.spread"}), [Scoring.report(1, ALL, ALL)])
	_expect(r.ok and r.pin_value == wood, "unlinked, it pays nothing (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	var without_9 := [Scoring.report(1, [1, 2, 3, 4, 5, 6, 7, 8, 10], ALL), Scoring.report(2, [], [9])]
	var plain: float = _resolve(catalogue, _loadout(), without_9).pin_value
	r = _resolve(catalogue, _loadout({}, {5: "pin_mod.spread"}, {5: 9}), without_9)
	_expect(r.ok and r.pin_value == plain, "5 down and 9 standing: nothing on either (%s vs %s)" % [str(r.get("pin_value", r.get("errors"))), plain], failures)
	var apart := [Scoring.report(1, [1, 2, 3, 4, 5, 6, 7, 8, 10], ALL), Scoring.report(2, [9], [9])]
	plain = _resolve(catalogue, _loadout(), apart).pin_value
	r = _resolve(catalogue, _loadout({}, {5: "pin_mod.spread"}, {5: 9}), apart)
	_expect(r.ok and r.pin_value == plain, "5 down in the first roll, 9 in the second: nothing (%s vs %s)" % [str(r.get("pin_value", r.get("errors"))), plain], failures)
	var together := [Scoring.report(1, [1, 2, 3, 4, 6, 7, 8, 10], ALL), Scoring.report(2, [5, 9], [5, 9])]
	plain = _resolve(catalogue, _loadout(), together).pin_value
	r = _resolve(catalogue, _loadout({}, {5: "pin_mod.spread"}, {5: 9}), together)
	_expect(r.ok and r.pin_value == plain + 20.0, "both down in the second roll: 10 on each", failures)
	var why := ScoreLog.item_text(items["pin_mod.spread"])
	_expect(why == "+10 Value when down (with its linked pin, in the same roll)", "the card's rules say so: %s" % why, failures)
	# Strongbox: $2 when its pin stands at the end of the frame.
	var open := [Scoring.report(1, [1, 2, 3, 4, 5, 6, 8, 9], ALL), Scoring.report(2, [], [7, 10])]
	r = _resolve(catalogue, _loadout({}, {7: "pin_mod.strongbox"}), open)
	_expect(r.ok and _paid(r) == [["pin:7", 2]], "a Strongbox on a standing 7 pays $2: %s" % str(r.get("errors", _paid(r))), failures)
	r = _resolve(catalogue, _loadout({}, {7: "pin_mod.strongbox"}), [Scoring.report(1, ALL, ALL)])
	_expect(r.ok and _paid(r).is_empty(), "on a strike it pays nothing", failures)
