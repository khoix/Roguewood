extends RefCounted
## E18-C21 (PROX-1, docs/ideas/PROX-1.md): the engine pieces Salvage's neighbour items
## need (E17-L03b), built and tested before any item uses them.
## - NEIGHBOURS: the rack spots one pin-spacing apart, checked against the lane's
##   geometry and PROX-1's table.
## - Pin counts `fallen_neighbours`, `standing_neighbours` and `modified_neighbours`, the
##   pin flag `modified`, and condition `all_neighbours_fallen`.
## - Op `copy_right`: a Charm acts as a full copy of the Charm to its right.
## - A modification's `reach: "chosen_neighbour"` (Spread): FrameBuilder also gives its
##   effects to the neighbour linked in `pin_mod_links`.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const PROX_TABLE := {1: 2, 2: 4, 3: 4, 4: 4, 5: 6, 6: 4, 7: 2, 8: 4, 9: 4, 10: 2}
const COPY := {"op": "copy_right", "amount": 1, "trigger": "charm", "scope": "frame"}

static func run() -> Array[String]:
	var failures: Array[String] = []
	_neighbours(failures)
	_pin_counts(failures)
	_copy(failures)
	_validation(failures)
	_spread(failures)
	_catalogue(failures)
	_inventory(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c21: " + label)

static func _effect(op: String, amount: float, trigger: String, extra: Dictionary = {}) -> Dictionary:
	var e := {"op": op, "amount": amount, "trigger": trigger, "scope": "frame"}
	e.merge(extra)
	return e

## A v2 frame of Wood pins (10 Value each) with the given rolls.
static func _frame(first: Array, second: Array = []) -> Dictionary:
	var pins: Array = []
	for p in ALL:
		pins.append({"position": p, "item_id": "pin.wood", "effects": [_effect("add_value", 10, "fallen")]})
	var rolls: Array = [{"roll_index": 1, "ball_id": "ball.house", "fallen_positions": first, "accuracy": "miss", "effects": []}]
	if first.size() != 10:
		rolls.append({"roll_index": 2, "ball_id": "ball.house", "fallen_positions": second, "accuracy": "miss", "effects": []})
	return {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": [], "context": {"match_frame": 1}}

static func _neighbours(failures: Array[String]) -> void:
	var geometric := true
	var symmetric := true
	for p in ALL:
		for q in ALL:
			if p == q: continue
			var near: bool = Lane.spot(p).distance_to(Lane.spot(q)) < Lane.PIN_SPACING * 1.05
			geometric = geometric and near == (q in Rules.NEIGHBOURS[p])
			symmetric = symmetric and (q in Rules.NEIGHBOURS[p]) == (p in Rules.NEIGHBOURS[q])
		_expect(Rules.NEIGHBOURS[p].size() == PROX_TABLE[p], "spot %d has %d neighbours, as PROX-1's table says" % [p, PROX_TABLE[p]], failures)
	_expect(geometric, "the neighbours are the spots one pin-spacing apart (Nudge's adjacency)", failures)
	_expect(symmetric, "being neighbours is mutual", failures)

static func _pin_counts(failures: Array[String]) -> void:
	# A Chain-like 5-pin: +3 Value per fallen neighbour. First roll 1–4 and 6 down; second 8.
	var f := _frame([1, 2, 3, 4, 6], [8])
	f.pins[4].effects.append(_effect("add_value", 3, "fallen", {"per": "fallen_neighbours"}))
	var r := Rules.resolve(f)
	_expect(r.ok and r.score == 60, "the 5-pin stood, so its fallen count pays nothing: 6 × 10 = 60 (%s)" % str(r.get("score", r.get("errors"))), failures)
	f.rolls[1].fallen_positions = [5, 8]
	r = Rules.resolve(f)
	# 5's neighbours are 2, 3, 4, 6, 8 and 9; 2, 3, 4, 6 and 8 fell: 5 × 3 = 15.
	var event: Dictionary = r.events.filter(func(e): return e.get("per", "") == "fallen_neighbours").front() if r.ok else {}
	_expect(r.ok and int(event.get("count", 0)) == 5 and float(event.amount) == 15.0 and r.score == 70 + 15, "the 5-pin counts its five fallen neighbours (+15 Value)", failures)
	# Standing neighbours: the 1-pin standing pays +2 Mult per standing neighbour.
	var s := _frame([4, 5, 6, 7, 8, 9, 10], [])
	s.pins[0].effects.append(_effect("add_mult", 2, "standing", {"per": "standing_neighbours"}))
	r = Rules.resolve(s)
	_expect(r.ok and r.mult == 1.0 + 4.0, "the standing 1-pin counts its two standing neighbours (+4 Mult)", failures)
	# Modified neighbours: only pins flagged `modified` count.
	var m := _frame(ALL)
	m.pins[4].effects.append(_effect("add_value", 4, "fallen", {"per": "modified_neighbours"}))
	for p in [2, 9, 10]:
		m.pins[p - 1]["modified"] = true
	r = Rules.resolve(m)
	_expect(r.ok and r.pin_value == 40.0 + 100.0 + 8.0, "the 5-pin counts its two modified neighbours, not the 10-pin (+8 Value)", failures)
	# All neighbours down.
	var a := _frame([1, 2, 3, 5, 6], [])
	a.pins[2].effects.append(_effect("add_mult", 5, "fallen", {"condition": {"all_neighbours_fallen": true}}))
	r = Rules.resolve(a)
	_expect(r.ok and r.mult == 6.0, "the 3-pin with 1, 2, 5 and 6 down meets all_neighbours_fallen", failures)
	a.rolls[0].fallen_positions = [1, 2, 3, 5]
	a.rolls[1].fallen_positions = []
	r = Rules.resolve(a)
	_expect(r.ok and r.mult == 1.0, "with the 6-pin standing it does not", failures)
	var steps := ScoreLog.steps(Rules.resolve(_with_chain()), _with_chain())
	_expect(steps.any(func(s): return String(s.get("text", "")).contains("per neighbouring pin down")), "the score log names the neighbour count", failures)

static func _with_chain() -> Dictionary:
	var f := _frame(ALL)
	f.pins[4].effects.append(_effect("add_value", 3, "fallen", {"per": "fallen_neighbours"}))
	return f

static func _copy(failures: Array[String]) -> void:
	var plus := {"item_id": "charm.flat_bonus", "effects": [_effect("add_mult", 4, "charm")]}
	var times := {"item_id": "charm.finisher", "effects": [_effect("multiply_mult", 2, "charm")]}
	var copy := {"item_id": "charm.carbon_copy", "effects": [COPY.duplicate()]}
	var strike := _frame(ALL) # 140 Value × 4 Mult before Charms
	var cases := [
		[[copy, plus], 12.0, "a copy of +4 Mult adds 4 more"],
		[[copy, times], 16.0, "a copy of ×2 Mult doubles again"],
		[[plus, copy, times], 32.0, "order still matters: (4 + 4) × 2 × 2"],
		[[copy, copy, times], 32.0, "a chain of copies resolves to the first real Charm: ×2 three times"],
		[[plus, copy], 8.0, "a copy in the last slot copies nothing"],
		[[copy, copy], 4.0, "a chain that runs off the row copies nothing"],
	]
	for case in cases:
		var f := strike.duplicate(true)
		f.charms = case[0].duplicate(true)
		var r := Rules.resolve(f)
		_expect(r.ok and r.mult == case[1], "%s (Mult %s, wanted %s)" % [case[2], str(r.get("mult", r.get("errors"))), str(case[1])], failures)
	var saved := strike.duplicate(true)
	saved.charms = [copy, plus]
	var direct := Rules.resolve(saved)
	var restored := Rules.resolve(JSON.parse_string(JSON.stringify(saved)))
	_expect(direct.ok and restored.ok and restored.score == direct.score and restored.events.size() == direct.events.size(), "a copy frame resolves the same after a JSON round trip", failures)
	# Growth: the copy reads the original's growth; the copy itself never grows.
	var grower := {"item_id": "charm.grower", "growth": 3, "effects": [_effect("add_mult", 1, "charm", {"per": "growth"}), _effect("grow_value", 1, "charm")]}
	var g := strike.duplicate(true)
	g.charms = [copy, grower]
	var r := Rules.resolve(g)
	_expect(r.ok and r.mult == 4.0 + 3.0 + 3.0, "a copy uses the copied Charm's growth (+3 twice)", failures)
	_expect(r.ok and r.future_effects.filter(func(e): return e.op == "grow_value").size() == 1 and r.future_effects.all(func(e): return e.op != "grow_value" or e.source == "charm:2"),
		"growth stays with the original: one grow_value, from slot 2", failures)
	# Payouts are copied, in the after-bank phase too.
	var tip := {"item_id": "charm.tip_jar", "effects": [_effect("payout", 2, "charm"), _effect("payout", 1, "after_bank")]}
	var p := strike.duplicate(true)
	p.charms = [copy, tip]
	r = Rules.resolve(p)
	var paid: Array = r.future_effects.filter(func(e): return e.op == "payout") if r.ok else []
	_expect(paid.size() == 4 and paid.filter(func(e): return e.source == "charm:1" and e.get("copy_of") == "charm.tip_jar" and int(e.copy_slot) == 2).size() == 2,
		"payouts are copied, in both phases, and name what they copy", failures)
	# The score log says "Copy of X".
	var t := strike.duplicate(true)
	t.charms = [copy, times]
	var steps := ScoreLog.steps(Rules.resolve(t), t, {"charm.carbon_copy": "Carbon Copy", "charm.finisher": "Finisher"})
	_expect(steps.any(func(s): return String(s.get("text", "")) == "Charm 1 Carbon Copy · Copy of Finisher ×2 Mult"), "the score log reads \"Charm 1 Carbon Copy · Copy of Finisher ×2 Mult\": %s" % str(steps.map(func(s): return s.text)), failures)
	_expect(ScoreLog.item_text({"id": "charm.carbon_copy", "category": "charm", "effects": [COPY]}) == "Copies the Charm to its right", "the card's rules read \"Copies the Charm to its right\"", failures)

static func _validation(failures: Array[String]) -> void:
	var bad := {
		"a copy on a pin": func(f): f.pins[0].effects.append(COPY.duplicate()),
		"a copy with another effect": func(f): f.charms = [{"item_id": "charm.c", "effects": [COPY.duplicate(), _effect("add_mult", 1, "charm")]}],
		"a copy of amount 2": func(f): f.charms = [{"item_id": "charm.c", "effects": [_effect("copy_right", 2, "charm")]}],
		"a conditional copy": func(f): f.charms = [{"item_id": "charm.c", "effects": [_effect("copy_right", 1, "charm", {"condition": {"category": ["strike"]}})]}],
		"a neighbour count on a Charm": func(f): f.charms = [{"item_id": "charm.c", "effects": [_effect("add_mult", 1, "charm", {"per": "fallen_neighbours"})]}],
		"all_neighbours_fallen on a Charm": func(f): f.charms = [{"item_id": "charm.c", "effects": [_effect("add_mult", 1, "charm", {"condition": {"all_neighbours_fallen": true}})]}],
		"a modified flag that is not a boolean": func(f): f.pins[0]["modified"] = 1,
	}
	for label in bad:
		var f := _frame(ALL)
		bad[label].call(f)
		_expect(not Rules.validate(f).is_empty(), "refused: " + label, failures)
	var v1 := _frame(ALL)
	v1.schema_version = 1
	v1.erase("context")
	v1.charms = [{"item_id": "charm.c", "effects": [COPY.duplicate()]}]
	_expect(not Rules.validate(v1).is_empty(), "a v1 frame cannot copy", failures)

static func _spread(failures: Array[String]) -> void:
	var catalogue: Dictionary = Contracts.read_json(Builder.LAB_CATALOGUE)
	catalogue = catalogue.duplicate(true)
	catalogue.items.append({"id": "pin_mod.test_spread", "category": "pin_mod", "reach": "chosen_neighbour", "effects": [_effect("add_value", 7, "fallen")]})
	catalogue.items.append({"id": "pin_mod.test_plain", "category": "pin_mod", "effects": [_effect("add_value", 7, "fallen")]})
	var loadout := Builder.lab_loadout()
	loadout.pin_mods = {5: "pin_mod.test_spread"}
	loadout.pin_mod_links = {5: 6}
	var reports := [Scoring.report(1, ALL, ALL)]
	var built := Builder.build(loadout, catalogue, reports)
	_expect(built.ok, "a Spread link builds: %s" % str(built.get("errors")), failures)
	if not built.ok: return
	var pins: Dictionary = {}
	for pin in built.frame.pins: pins[int(pin.position)] = pin
	_expect(pins[6].effects.any(func(e): return float(e.amount) == 7.0) and built.owners["pin:6"].has("pin_mod.test_spread"), "its effects join the linked neighbour, named after the modification", failures)
	_expect(bool(pins[5].get("modified", false)) and not pins[6].has("modified"), "the pin carrying it is modified; the one it reaches is not", failures)
	var r := Rules.resolve(built.frame)
	var plain_strike: int = Scoring.scored(reports).score
	_expect(r.ok and r.score == plain_strike + 14 * 4, "both pins add its +7 Value (%d against %d)" % [r.get("score", -1), plain_strike], failures)
	var names := {"pin_mod.test_spread": "Spread"}
	var steps := ScoreLog.steps(r, built.frame, names, built.owners)
	_expect(steps.any(func(s): return String(s.text).begins_with("Pin 6 Spread +7 Value")), "the log names it on the neighbour: \"Pin 6 Spread +7 Value\"", failures)
	loadout.pin_mod_links = {5: 10}
	_expect(not Builder.build(loadout, catalogue, reports).ok, "a link to a spot that is not a neighbour is refused", failures)
	loadout.pin_mods = {}
	loadout.pin_mod_links = {5: 6}
	_expect(Builder.build(loadout, catalogue, reports).ok, "a link with no modification at its spot does nothing (Rust took it)", failures)
	loadout.pin_mods = {5: "pin_mod.test_plain"}
	built = Builder.build(loadout, catalogue, reports)
	_expect(built.ok and not built.frame.pins.filter(func(p): return int(p.position) == 6).front().effects.any(func(e): return float(e.amount) == 7.0),
		"a modification without reach stays on its own pin", failures)

## The catalogue contract: copy_right, the neighbour counts and reach on the right items.
static func _catalogue(failures: Array[String]) -> void:
	var base: Dictionary = ContentSet.load_set("slice").catalogue.duplicate(true)
	var charm: Dictionary = base.items.filter(func(i): return i.category == "charm").front().duplicate(true)
	var mod: Dictionary = base.items.filter(func(i): return i.category == "pin_mod").front().duplicate(true)
	var pin: Dictionary = base.items.filter(func(i): return i.category == "pin" and i.id != "pin.wood").front().duplicate(true)
	charm.id = "charm.test_copy"
	charm.effects = [COPY.duplicate()]
	mod.id = "pin_mod.test_spread"
	mod["reach"] = "chosen_neighbour"
	pin.id = "pin.test_chain"
	pin.effects = [_effect("add_value", 3, "fallen", {"per": "fallen_neighbours"}), _effect("add_mult", 1, "fallen", {"condition": {"all_neighbours_fallen": true}})]
	var good := base.duplicate(true)
	good.items.append_array([charm, mod, pin])
	_expect(Contracts.validate("catalogue", good).is_empty(), "a copy Charm, a reaching modification and a neighbour pin satisfy the catalogue contract: %s" % str(Contracts.validate("catalogue", good)), failures)
	var wrong := {
		"reach on a Charm": func(c): c.items.filter(func(i): return i.id == "charm.test_copy").front()["reach"] = "chosen_neighbour",
		"a copy with another effect": func(c): c.items.filter(func(i): return i.id == "charm.test_copy").front().effects.append(_effect("add_mult", 1, "charm")),
		"a neighbour count on a Charm": func(c): c.items.filter(func(i): return i.id == "charm.test_copy").front().effects = [_effect("add_mult", 1, "charm", {"per": "standing_neighbours"})],
	}
	for label in wrong:
		var c := good.duplicate(true)
		wrong[label].call(c)
		_expect(not Contracts.validate("catalogue", c).is_empty(), "the catalogue contract refuses " + label, failures)

## RunInventory keeps Spread's link by rack spot, saves it, and gives it to the loadout
## only while that spot's modification reaches.
static func _inventory(failures: Array[String]) -> void:
	var Inventory = load("res://src/rules/run_inventory.gd")
	var catalogue: Dictionary = Contracts.read_json(Builder.LAB_CATALOGUE).duplicate(true)
	var spread: Dictionary = catalogue.items.filter(func(i): return i.id == "pin_mod.lab_oak").front().duplicate(true)
	spread.id = "pin_mod.lab_spread"
	spread["reach"] = "chosen_neighbour"
	catalogue.items.append(spread)
	var pins: Array = []
	for p in ALL: pins.append("pin.wood")
	var run = Inventory.create(catalogue, pins, [])
	run.rack[5].mod = "pin_mod.lab_oak"
	_expect(run.link_choices(5).is_empty() and not run.link_mod(5, 6).is_empty(), "a modification without reach has no link", failures)
	run.rack[5].mod = spread.id
	_expect(run.link_choices(5) == [2, 3, 4, 6, 8, 9], "Spread on the 5-pin can reach its six neighbours", failures)
	_expect(not run.link_mod(5, 7).is_empty() and run.mod_links.is_empty(), "the 7-pin is not next to the 5-pin: refused, nothing changed", failures)
	_expect(run.link_mod(5, 6).is_empty() and run.loadout().get("pin_mod_links", {}) == {5: 6}, "a link reaches the loadout", failures)
	var back = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(back.mod_links == {5: 6} and back.loadout().get("pin_mod_links", {}) == {5: 6}, "the link survives a save", failures)
	var old = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())).merged({"mod_links": {}}, true), catalogue)
	_expect(old.mod_links.is_empty() and not run.to_dict().is_empty(), "a save without links loads none", failures)
	run.rack[5] = {"item_id": "pin.wood", "paid": 0, "mod": spread.id, "mod_paid": 3, "growth": 0}
	_expect(run.loadout().get("pin_mod_links", {}) == {5: 6}, "a new pin at the spot keeps the spot's link", failures)
	run.rack[5].mod = ""
	_expect(not run.loadout().has("pin_mod_links"), "with no Spread at the spot, the link does nothing", failures)
	var plain = Inventory.create(catalogue, pins, [])
	_expect(not plain.to_dict().has("mod_links"), "a run with no links saves no field (older saves unchanged)", failures)

