extends RefCounted
## E18-C22 (Salvage's rule pieces for its first items, E17-L03 and E17-L03b), built and
## tested before the items that use them:
## - `resists`: a pin that resists Dull Pins keeps its full Value (pin `unscaled`); a
##   modification that resists Rust still plays (RivalRules.mod_plays, frame_loadout);
## - condition `rule` on the match's rival rules in force (context `rival_rules`);
## - a ball card's growth: one for every modification fitted to it, carried into its
##   roll (`roll_growth`) and read by `per growth` on the ball's effects.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const DULL := "boss_rule.dull_pins"
const RUST := "boss_rule.rust"
const FRUGAL := "boss_rule.frugal_house"

static func run() -> Array[String]:
	var failures: Array[String] = []
	_unscaled(failures)
	_rule_condition(failures)
	_roll_growth(failures)
	_rust(failures)
	_inventory(failures)
	_catalogue(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c22: " + label)

static func _effect(op: String, amount: float, trigger: String, extra: Dictionary = {}) -> Dictionary:
	var e := {"op": op, "amount": amount, "trigger": trigger, "scope": "frame"}
	e.merge(extra)
	return e

static func _frame(context: Dictionary = {}) -> Dictionary:
	var pins: Array = []
	for p in ALL:
		pins.append({"position": p, "item_id": "pin.wood", "effects": [_effect("add_value", 10, "fallen")]})
	var rolls: Array = [{"roll_index": 1, "ball_id": "ball.house", "fallen_positions": ALL, "accuracy": "miss", "effects": []}]
	var ctx := {"match_frame": 1}
	ctx.merge(context, true)
	return {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": [], "context": ctx}

## A lab catalogue with test items (never shipped) for the builder and the inventory.
static func _catalogue_with(extra: Array) -> Dictionary:
	var catalogue: Dictionary = Contracts.read_json(Builder.LAB_CATALOGUE).duplicate(true)
	catalogue.items.append_array(extra)
	return catalogue

static func _unscaled(failures: Array[String]) -> void:
	var f := _frame({"pin_value_scale": 0.5})
	var r := Rules.resolve(f)
	_expect(r.ok and r.pin_value == 40.0 + 50.0, "under Dull Pins every Wood pin adds 5", failures)
	f.pins[0]["unscaled"] = true
	r = Rules.resolve(f)
	_expect(r.ok and r.pin_value == 40.0 + 45.0 + 10.0, "a pin that resists Dull Pins keeps its full 10 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	_expect(not r.events.any(func(e): return e.get("source") == "pin:1" and e.has("dulled_from")), "and its event is not marked dulled", failures)
	var bad := _frame()
	bad.pins[0]["unscaled"] = 1
	_expect(not Rules.validate(bad).is_empty(), "unscaled must be a boolean", failures)
	# FrameBuilder sets it from the item's `resists`.
	var polished := {"id": "pin.test_polished", "category": "pin", "resists": [DULL], "effects": [_effect("add_value", 12, "fallen")]}
	var loadout := Builder.lab_loadout()
	loadout.pins[1] = polished.id
	var built := Builder.build(loadout, _catalogue_with([polished]), [Scoring.report(1, ALL, ALL)], {}, {"pin_value_scale": 0.5})
	_expect(built.ok and bool(built.frame.pins[0].get("unscaled", false)) and not built.frame.pins[1].has("unscaled"), "FrameBuilder marks the resisting pin, and only it", failures)

static func _rule_condition(failures: Array[String]) -> void:
	var f := _frame()
	f.pins[4].effects.append(_effect("add_value", 20, "fallen", {"condition": {"rule": [FRUGAL]}}))
	var r := Rules.resolve(f)
	_expect(r.ok and r.pin_value == 140.0, "with no rival rule in force the condition does not hold", failures)
	f.context["rival_rules"] = [DULL]
	_expect(Rules.resolve(f).pin_value == 140.0, "nor under another rule", failures)
	f.context["rival_rules"] = [RUST, FRUGAL]
	r = Rules.resolve(f)
	_expect(r.ok and r.pin_value == 160.0, "under Frugal House it holds (+20)", failures)
	var steps := ScoreLog.steps(r, f, {FRUGAL: "Frugal House"})
	_expect(steps.any(func(s): return String(s.text).contains("under Frugal House")), "the log says which rule", failures)
	var bad := _frame({"rival_rules": ["rule.frugal"]})
	_expect(not Rules.validate(bad).is_empty(), "rival_rules must be boss rule ids", failures)
	var built := Builder.build(Builder.lab_loadout(), Contracts.read_json(Builder.LAB_CATALOGUE), [Scoring.report(1, ALL, ALL)], {}, {"rival_rules": [FRUGAL]})
	_expect(built.ok and built.frame.context.get("rival_rules", []) == [FRUGAL], "FrameBuilder carries the rules in force", failures)
	built = Builder.build(Builder.lab_loadout(), Contracts.read_json(Builder.LAB_CATALOGUE), [Scoring.report(1, ALL, ALL)], {}, {"rival_rules": []})
	_expect(built.ok and not built.frame.context.has("rival_rules"), "and leaves them out when none are (older frames unchanged)", failures)

static func _roll_growth(failures: Array[String]) -> void:
	var f := _frame()
	f.rolls[0].effects.append(_effect("add_mult", 2, "ball", {"per": "growth"}))
	_expect(Rules.resolve(f).mult == 4.0, "a ball that has carried nothing adds nothing", failures)
	f.rolls[0]["growth"] = 3
	var r := Rules.resolve(f)
	_expect(r.ok and r.mult == 4.0 + 6.0, "three modifications carried: +2 Mult three times", failures)
	var bad := _frame()
	bad.rolls[0]["growth"] = -1
	_expect(not Rules.validate(bad).is_empty(), "roll growth must be a whole count", failures)
	var rebuilt := {"id": "ball.test_rebuilt", "category": "ball", "effects": [_effect("add_mult", 2, "ball", {"per": "growth"})]}
	var report := Scoring.report(1, ALL, ALL)
	report.launch.ball_id = rebuilt.id
	report.roll_result.ball_id = rebuilt.id
	report.knockdown_log.ball_id = rebuilt.id
	var loadout := Builder.lab_loadout()
	loadout["roll_growth"] = {"1": 2}
	var built := Builder.build(loadout, _catalogue_with([rebuilt]), [report])
	_expect(built.ok and int(built.frame.rolls[0].get("growth", 0)) == 2 and Rules.resolve(built.frame).mult == 4.0 + 4.0,
		"FrameBuilder carries the card's growth into its roll: %s" % str(built.get("errors", "")), failures)

static func _rust(failures: Array[String]) -> void:
	var tough := {"id": "pin_mod.test_tough", "resists": [RUST]}
	var plain := {"id": "pin_mod.test_plain"}
	var items := {tough.id: tough, plain.id: plain}
	var item_of := func(id): return items.get(id, {})
	_expect(RivalRules.mod_plays([], plain) and RivalRules.mod_plays([DULL], plain), "with no Rust every modification plays", failures)
	_expect(not RivalRules.mod_plays([RUST], plain) and RivalRules.mod_plays([RUST], tough), "under Rust only the one that resists it plays", failures)
	var loadout := {"pins": {}, "charms": [], "pin_mods": {3: plain.id, 7: tough.id}}
	var scored := RivalRules.frame_loadout([RUST], loadout, item_of)
	_expect(scored.pin_mods == {7: tough.id}, "Rust takes the rack's modifications off, but not the resisting one (%s)" % str(scored.pin_mods), failures)
	_expect(RivalRules.frame_loadout([RUST], loadout).pin_mods.is_empty(), "without an item lookup Rust takes them all (as before)", failures)
	_expect(RivalRules.frame_loadout([DULL], loadout, item_of) == loadout, "other rules leave the loadout alone", failures)

static func _inventory(failures: Array[String]) -> void:
	var Inventory = load("res://src/rules/run_inventory.gd")
	var catalogue: Dictionary = Contracts.read_json(Builder.LAB_CATALOGUE)
	var mods: Array = catalogue.items.filter(func(i): return i.category == "ball_mod")
	var balls: Array = catalogue.items.filter(func(i): return i.category == "ball" and i.id != "ball.house")
	if mods.is_empty() or balls.is_empty():
		_expect(false, "the lab catalogue has a ball and a ball modification to fit", failures)
		return
	var pins: Array = []
	for p in ALL: pins.append("pin.wood")
	var run = Inventory.create(catalogue, pins, [balls[0].id])
	var uid: String = run.cards.keys()[0]
	_expect(int(run.cards[uid].growth) == 0, "a new card has carried nothing", failures)
	_expect(run.place(mods[0].id, 3, "card:" + uid).is_empty() and int(run.cards[uid].growth) == 1, "fitting a modification to a ball card grows it by one", failures)
	var back = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(int(back.cards[uid].growth) == 1, "the count is saved", failures)

static func _catalogue(failures: Array[String]) -> void:
	var base: Dictionary = ContentSet.load_set("slice").catalogue.duplicate(true)
	var pin: Dictionary = base.items.filter(func(i): return i.category == "pin" and i.id != "pin.wood").front().duplicate(true)
	pin.id = "pin.test_polished"
	pin["resists"] = [DULL]
	var mod: Dictionary = base.items.filter(func(i): return i.category == "pin_mod").front().duplicate(true)
	mod.id = "pin_mod.test_tough"
	mod["resists"] = [RUST]
	mod.effects = [_effect("add_value", 5, "fallen", {"condition": {"rule": [FRUGAL]}})]
	var good := base.duplicate(true)
	good.items.append_array([pin, mod])
	var has_rules: bool = [DULL, RUST, FRUGAL].all(func(r): return good.items.any(func(i): return i.id == r))
	if not has_rules:
		return # the slice predates Salvage's rules; the shipped catalogue is checked by `content`
	_expect(Contracts.validate("catalogue", good).is_empty(), "a pin resisting Dull Pins and a modification resisting Rust, conditional on Frugal House, satisfy the contract: %s" % str(Contracts.validate("catalogue", good)), failures)
	var wrong := {
		"a pin resisting Rust": func(c): c.items.filter(func(i): return i.id == "pin.test_polished").front().resists = [RUST],
		"a modification resisting Dull Pins": func(c): c.items.filter(func(i): return i.id == "pin_mod.test_tough").front().resists = [DULL],
		"a condition on an unknown rule": func(c): c.items.filter(func(i): return i.id == "pin_mod.test_tough").front().effects[0].condition.rule = ["boss_rule.nothing_here"],
	}
	for label in wrong:
		var c := good.duplicate(true)
		wrong[label].call(c)
		_expect(not Contracts.validate("catalogue", c).is_empty(), "the catalogue contract refuses " + label, failures)
