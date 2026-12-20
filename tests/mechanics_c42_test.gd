extends RefCounted
## E18-C42 (W20-5, Foundry's rule primitives; docs/handoffs/E18-C42.md): the rule pieces
## the Foundry items need, on fixture items, before any item uses them.
## - Direct hits: per `direct`, conditions `all_direct` and `felled_direct`, a thrown
##   item's `toppled_value`, and a pin that relays its topples as the ball's own.
## - Cracking: a pin's `crack` chance after the frame (pin and modification lost) and an
##   `uncrackable` pin that never draws for it or for Brittle Rack.
## - Stored state: a pin's `charge` while standing, released by per `charge` when it falls
##   and lost at the match's end; a thrown item's `heat` and `overheat`.
## - Linked falls: a riveted pair falls together at the frame's end.
## - Bank thresholds: `prev_bank_min`, `prev_bank_under`, per `bank_streak:P` and a
##   Charm's once-a-match `bank_floor`; condition `match_kind`.
const ContentSet = preload("res://src/rules/content_set.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoringTest = preload("res://tests/scoring_test.gd")
const BLAST := "boss_rule.blast_doors"
const BRITTLE := "boss_rule.brittle_rack"
const GAUGE := "boss_rule.pressure_gauge"
const DULL := "boss_rule.dull_pins"
const WOOD := {"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue := _catalogue_with_fixtures()
	_expect(Contracts.validate("catalogue", catalogue).is_empty(), "every new primitive on its right fixture item satisfies the catalogue contract: %s" % str(Contracts.validate("catalogue", catalogue)), failures)
	_direct(catalogue, failures)
	_toppled(failures)
	_cracking(catalogue, failures)
	_charge(catalogue, failures)
	_heat(catalogue, failures)
	_rivet(catalogue, failures)
	_bank_thresholds(failures)
	_bank_floor(catalogue, failures)
	_match_kind(failures)
	_validation(failures)
	_catalogue_refusals(catalogue, failures)
	_text(catalogue, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c42: " + label)

static func _effect(op: String, amount: float, trigger: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"op": op, "amount": amount, "trigger": trigger, "scope": "frame"}
	out.merge(extra)
	return out

static func _pins(effects: Array = [WOOD]) -> Array:
	var pins: Array = []
	for position in range(1, 11):
		pins.append({"position": position, "item_id": "pin.wood", "effects": effects.duplicate(true)})
	return pins

## A roll: `fallen` in knockdown order; `direct` the ball's own (null: no list, as before E18-C35).
static func _roll(index: int, fallen: Array, direct: Variant = null, effects: Array = []) -> Dictionary:
	var sorted := fallen.duplicate()
	sorted.sort()
	var lead: int = fallen[0] if not fallen.is_empty() else 0
	var out := {"roll_index": index, "ball_id": "ball.house", "fallen_positions": sorted, "accuracy": "miss", "effects": effects.duplicate(true),
		"first_direct": lead, "last_fallen": fallen[-1] if not fallen.is_empty() else 0, "first_fallen": lead, "curved": false, "order": fallen.duplicate()}
	if direct != null:
		out["direct"] = direct
		out.first_direct = direct[0] if not direct.is_empty() else 0
	return out

static func _frame(rolls: Array, pins: Array = _pins(), charms: Array = [], rules: Array = [], context: Dictionary = {}) -> Dictionary:
	var base := {"match_frame": 1, "strike_streak": 0}
	base.merge(context, true)
	return {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": charms, "context": RivalRules.frame_context(rules, base)}

static func _charm(id: String, effects: Array) -> Dictionary:
	return {"item_id": id, "effects": effects, "growth": 0}

static func _texts(result: Dictionary, frame: Dictionary, names: Dictionary = {}, owners: Dictionary = {}) -> Array:
	return ScoreLog.steps(result, frame, names, owners).map(func(s): return String(s.text))

## The slice catalogue with one fixture item for each new primitive (test ids, never sold).
static func _catalogue_with_fixtures() -> Dictionary:
	var base: Dictionary = ContentSet.load_set("slice").catalogue.duplicate(true)
	var pick := func(category: String, id: String) -> Dictionary:
		var item: Dictionary = base.items.filter(func(i): return i.category == category and i.id != "pin.wood" and i.id != "ball.house").front().duplicate(true)
		item.id = id
		item.name = id.get_slice(".", 1).capitalize()
		for key in ["physics", "reach", "resists", "mends"]:
			item.erase(key)
		item.incompatibilities = []
		return item
	var wrecking: Dictionary = pick.call("ball", "ball.test_wrecking")
	wrecking.effects = [_effect("add_value", 10, "ball", {"per": "direct"}), _effect("toppled_value", 50, "ball")]
	var detonator: Dictionary = pick.call("pin", "pin.test_detonator")
	detonator.effects = []
	detonator["relays_direct"] = true
	var tempered: Dictionary = pick.call("pin", "pin.test_tempered")
	tempered.effects = [_effect("add_value", 25, "fallen")]
	tempered["uncrackable"] = true
	var boiler: Dictionary = pick.call("pin", "pin.test_boiler")
	boiler.effects = [_effect("charge", 8, "standing"), _effect("add_value", 1, "fallen", {"per": "charge"})]
	var hairline: Dictionary = pick.call("pin_mod", "pin_mod.test_hairline")
	hairline.effects = [_effect("add_value", 25, "fallen"), _effect("crack", 33, "fallen")]
	var rivet: Dictionary = pick.call("pin_mod", "pin_mod.test_rivet")
	rivet.effects = []
	rivet["reach"] = "chosen_neighbour"
	rivet["rivet"] = true
	var hot: Dictionary = pick.call("ball_mod", "ball_mod.test_hot_iron")
	hot.effects = [_effect("add_mult", 2, "ball", {"per": "heat", "condition": {"overheat": false}})]
	hot["heat"] = 4
	var clean: Dictionary = pick.call("charm", "charm.test_clean_hit")
	clean.effects = [_effect("add_mult", 3, "charm", {"condition": {"all_direct": true}})]
	var valve: Dictionary = pick.call("charm", "charm.test_safety_valve")
	valve.effects = [_effect("bank_floor", 20, "charm"), _effect("lose_mult", 1, "charm")]
	var redline: Dictionary = pick.call("charm", "charm.test_redline")
	redline.effects = [_effect("multiply_mult", 1.5, "charm", {"condition": {"prev_bank_min": 50}}), _effect("multiply_mult", 0.5, "charm", {"condition": {"prev_bank_under": 20}})]
	var cooker: Dictionary = pick.call("charm", "charm.test_pressure_cooker")
	cooker.effects = [_effect("add_mult", 1, "charm", {"per": "bank_streak:20", "per_max": 8})]
	var overtime: Dictionary = pick.call("charm", "charm.test_overtime")
	overtime.effects = [_effect("add_mult", 2, "charm", {"condition": {"match_kind": ["boss"]}}), _effect("lose_mult", 1, "charm", {"condition": {"match_kind": ["opener", "feature", "practice"]}})]
	var duty: Dictionary = pick.call("pin_mod", "pin_mod.test_heavy_duty")
	duty.effects = [_effect("add_value", 15, "fallen", {"condition": {"felled_direct": true}})]
	var out := base.duplicate(true)
	out.items.append_array([wrecking, detonator, tempered, boiler, hairline, rivet, hot, clean, valve, redline, cooker, overtime, duty])
	return out

static func _knockdowns(entries: Array) -> Array:
	var out: Array = []
	for i in entries.size():
		out.append({"position": entries[i][0], "sequence": i + 1, "tick": 100 + i, "cause": entries[i][1], "source_position": entries[i][2] if entries[i].size() > 2 else 0,
			"chain_depth": 1 if entries[i][1] == "ball" else 2, "reason": "tilt"})
	return out

## A report whose knockdown log names each pin's cause: [[position, cause, source], ...].
static func _caused(roll_index: int, entries: Array, racked: Array, ball: String = "ball.house") -> Dictionary:
	var fallen: Array = entries.map(func(e): return int(e[0]))
	var report := ScoringTest.report(roll_index, fallen, racked)
	report.knockdown_log.knockdowns = _knockdowns(entries)
	for key in ["launch", "roll_result", "knockdown_log"]:
		report[key].ball_id = ball
	return report

static func _loadout(pins: Dictionary = {}, extra: Dictionary = {}) -> Dictionary:
	var rack := {}
	for position in ALL:
		rack[position] = pins.get(position, "pin.wood")
	var out := {"pins": rack, "charms": []}
	out.merge(extra, true)
	return out

static func _direct(catalogue: Dictionary, failures: Array[String]) -> void:
	var log := {"knockdowns": _knockdowns([[1, "ball"], [2, "pin", 1], [4, "pin", 2], [3, "ball"], [6, "pin", 3], [5, "environment"]])}
	_expect(Builder.knockdown_order(log, [1, 2, 3, 4, 5, 6], true) == [1, 3], "direct: only the ball's own", failures)
	_expect(Builder.knockdown_order(log, [1, 2, 3, 4, 5, 6], true, [1]) == [1, 2, 3], "a relay pin at 1: the pin it toppled counts as the ball's own, one step only", failures)
	_expect(Builder.knockdown_order(log, [1, 2, 3, 4, 5, 6], true, [1, 2]) == [1, 2, 4, 3], "a relay pin toppled by a relay pin relays too, in knockdown order", failures)
	_expect(Builder.knockdown_order(log, [1, 2, 3, 4, 5, 6], false, [1]) == [1, 2, 4, 3, 6, 5], "the knockdown order is unchanged by relays", failures)
	var strike := [_caused(1, [[1, "ball"], [2, "pin", 1], [3, "ball"], [4, "pin", 2], [5, "pin", 3], [6, "pin", 3], [7, "pin", 4], [8, "pin", 5], [9, "pin", 6], [10, "pin", 6]], ALL)]
	var plain := Builder.build(_loadout(), catalogue, strike)
	var relayed := Builder.build(_loadout({1: "pin.test_detonator"}), catalogue, strike)
	_expect(plain.ok and plain.frame.rolls[0].direct == [1, 3], "FrameBuilder: the ball's own are 1 and 3", failures)
	_expect(relayed.ok and relayed.frame.rolls[0].direct == [1, 2, 3], "FrameBuilder: a Detonator at 1 relays its topple of 2 (%s)" % str(relayed.get("frame", {}).get("rolls", [{}])[0].get("direct", relayed.get("errors"))), failures)
	var sealed := Rules.resolve(Builder.build(_loadout({1: "pin.test_detonator"}), catalogue, strike, {}, RivalRules.frame_context([BLAST], {"match_frame": 1})).frame)
	_expect(sealed.ok and sealed.events.filter(func(e): return e.has("blocked_from")).size() == 7, "under Blast Doors the relayed pin scores: 7 blocked, not 8", failures)
	var wrecked := Builder.build(_loadout(), catalogue, [_caused(1, [[1, "ball"], [2, "pin", 1], [3, "ball"], [4, "pin", 2], [5, "ball"], [6, "pin", 3], [7, "pin", 4], [8, "pin", 5], [9, "pin", 6], [10, "pin", 6]], ALL, "ball.test_wrecking")])
	var ball: Dictionary = Rules.resolve(wrecked.frame) if wrecked.ok else {"ok": false}
	var per: Array = ball.get("events", []).filter(func(e): return e.get("per", "") == "direct")
	_expect(ball.ok and per.size() == 1 and int(per[0].count) == 3 and float(per[0].amount) == 30.0, "per direct on the ball: +10 for each of its three direct pins", failures)
	var charms := [_charm("charm.test_count", [_effect("add_mult", 1, "charm", {"per": "direct"})])]
	var spare := Rules.resolve(_frame([_roll(1, [1, 2, 3, 4], [1, 2]), _roll(2, [5, 6, 7, 8, 9, 10], [5])], _pins(), charms))
	_expect(spare.ok and spare.events.any(func(e): return e.phase == "charm" and int(e.get("count", 0)) == 3), "per direct elsewhere counts the frame's: 2 + 1", failures)
	var clean := [_charm("charm.test_clean_hit", [_effect("add_mult", 3, "charm", {"condition": {"all_direct": true}})])]
	var all_ball := Rules.resolve(_frame([_roll(1, [1, 2, 3], [1, 2, 3]), _roll(2, [5, 6], [5, 6])], _pins(), clean))
	var one_toppled := Rules.resolve(_frame([_roll(1, [1, 2, 3], [1, 2, 3]), _roll(2, [5, 6], [5])], _pins(), clean))
	var unlisted := Rules.resolve(_frame([_roll(1, [1, 2, 3]), _roll(2, [5, 6], [5, 6])], _pins(), clean))
	var gutter := Rules.resolve(_frame([_roll(1, [], []), _roll(2, [], [])], _pins(), clean))
	_expect(all_ball.ok and all_ball.mult == 4.0 and one_toppled.mult == 1.0 and unlisted.mult == 1.0 and gutter.mult == 1.0,
		"all_direct: every fallen pin the ball's own (Mult 1 + 3); one toppled, a roll with no direct list, or nothing down fails (%s, %s, %s, %s)" % [all_ball.get("mult"), one_toppled.get("mult"), unlisted.get("mult"), gutter.get("mult")], failures)
	var duty := _pins([WOOD, _effect("add_value", 15, "fallen", {"condition": {"felled_direct": true}})])
	var felled := Rules.resolve(_frame([_roll(1, ALL, [1, 3, 5])], duty))
	_expect(felled.ok and felled.pin_value == 40.0 + 100.0 + 45.0, "felled_direct: +15 on each of the three pins the ball knocked down itself (%s)" % str(felled.get("pin_value")), failures)

static func _toppled(failures: Array[String]) -> void:
	var half := [_effect("toppled_value", 50, "ball")]
	var frame := _frame([_roll(1, ALL, [1, 3], half)])
	var result := Rules.resolve(frame)
	_expect(result.ok and result.pin_value == 100.0 and result.score == 400, "a strike with two direct pins: 40 + 2 × 10 + 8 × 5 = 100 × 4 = 400 (%s)" % str(result.get("pin_value", result.get("errors"))), failures)
	var toppled: Array = result.events.filter(func(e): return e.has("toppled_from"))
	_expect(toppled.size() == 8 and toppled.all(func(e): return float(e.toppled_from) == 10.0 and float(e.amount) == 5.0 and int(e.toppled_share) == 50), "each toppled pin keeps half, the 10 kept as toppled_from", failures)
	_expect(_texts(result, frame).filter(func(t): return t.ends_with("(toppled by another pin: half of 10, rounded down)")).size() == 8, "the log says each toppled pin's share", failures)
	var sealed := Rules.resolve(_frame([_roll(1, ALL, [1, 3], half)], _pins(), [], [BLAST]))
	var both: Array = sealed.events.filter(func(e): return e.has("blocked_from")) if sealed.ok else []
	_expect(sealed.ok and sealed.pin_value == 60.0 and both.size() == 8 and both.all(func(e): return float(e.toppled_from) == 10.0 and float(e.blocked_from) == 5.0 and float(e.amount) == 0.0),
		"before Blast Doors: 10 → 5 → 0 (%s)" % str(sealed.get("pin_value")), failures)
	var dull := Rules.resolve(_frame([_roll(1, ALL, [1], half)], _pins(), [], [DULL]))
	var cut: Array = dull.events.filter(func(e): return e.has("toppled_from")) if dull.ok else []
	_expect(dull.ok and not cut.is_empty() and float(cut[0].dulled_from) == 10.0 and float(cut[0].toppled_from) == 7.0 and float(cut[0].amount) == 3.0 and dull.pin_value == 40.0 + 7.0 + 27.0,
		"after Dull Pins: 10 → 7 → 3 (%s)" % str(dull.get("pin_value")), failures)
	var later := Rules.resolve(_frame([_roll(1, [1, 2, 3], [1], half), _roll(2, [4, 5, 6, 7, 8, 9, 10], [7])], _pins()))
	_expect(later.ok and later.pin_value == 20.0 + 10.0 + 10.0 + 70.0, "only the item's own roll: roll 1's two toppled pins keep half, roll 2's keep all (%s)" % str(later.get("pin_value")), failures)
	var gated := Rules.resolve(_frame([_roll(1, ALL, [1], [_effect("toppled_value", 0, "ball", {"condition": {"category": ["spare"]}})])], _pins()))
	_expect(gated.ok and gated.pin_value == 140.0, "a toppled_value whose condition fails changes nothing", failures)
	var none := Rules.resolve(_frame([_roll(1, ALL, null, half)], _pins()))
	_expect(none.ok and none.pin_value == 140.0, "a roll with no direct list topples nothing", failures)
	var repeat := _pins()
	repeat[5]["retriggers"] = 1
	var repeated := Rules.resolve(_frame([_roll(1, ALL, [1], half)], repeat))
	_expect(repeated.ok and repeated.events.filter(func(e): return String(e.get("source", "")) == "pin:6" and e.has("toppled_from")).size() == 2, "a toppled pin's retrigger keeps the share too", failures)
	var rack := _pins()
	rack[4] = {"position": 5, "item_id": "pin.page", "effects": [_effect("copy_neighbour", 1, "fallen")]}
	rack[1] = {"position": 2, "item_id": "pin.prism", "effects": [_effect("add_value", 25, "fallen")]}
	var copied := Rules.resolve(_frame([_roll(1, ALL, [1, 5], half)], rack))
	_expect(copied.ok and copied.pin_value == 40.0 + 10.0 + 12.0 + 7 * 5.0 + 25.0,
		"a direct copier copies its toppled neighbour's full 25: 40 + 10 + 12 (half of 25) + 7 × 5 + 25 = 122 (%s)" % str(copied.get("pin_value", copied.get("errors"))), failures)

static func _inventory(catalogue: Dictionary, pins: Array, seed_value: int = 42) -> RefCounted:
	var run = Inventory.create(catalogue, pins, ["ball.hook"], 0)
	run.seed_effects(seed_value)
	return run

static func _all(id: String) -> Array:
	var out: Array = []
	for i in 10:
		out.append(id)
	return out

static func _cracking(catalogue: Dictionary, failures: Array[String]) -> void:
	var pins := _pins([WOOD, _effect("crack", 33, "fallen")])
	pins[0]["retriggers"] = 2
	var frame := _frame([_roll(1, ALL, ALL)], pins)
	var result := Rules.resolve(frame)
	var cracks: Array = result.get("future_effects", []).filter(func(e): return e.op == "crack")
	_expect(result.ok and cracks.size() == 10 and cracks.all(func(e): return int(e.amount) == 33 and e.phase == "after_bank") and result.pin_value == 160.0,
		"crack is deferred: one chance per fallen pin, never retriggered, and it adds nothing", failures)
	_expect(_texts(result, frame).any(func(t): return t.contains("33% chance to crack into Wood, losing its modification")), "the log reports the chance", failures)
	var run = _inventory(catalogue, _all("pin.ruby"))
	run.rack[3].mod = "pin_mod.test_hairline"
	run.rack[5] = Inventory._entry("pin.test_tempered", 0)
	run.rack[5].mod = "pin_mod.test_hairline"
	var built := Builder.build(run.loadout(), catalogue, [ScoringTest.report(1, ALL.duplicate(), ALL)])
	var resolved := Rules.resolve(built.frame)
	var mirror = _inventory(catalogue, _all("pin.ruby"))
	var drawn: int = mirror._draw_effect(100)
	run.apply_frame(resolved, built.frame)
	_expect(run.effects_state == mirror.effects_state, "one draw: the Hairline Crack at 3; the Tempered Pin at 5 never draws", failures)
	if drawn < 33:
		_expect(run.rack[3].item_id == "pin.wood" and String(run.rack[3].mod).is_empty() and run.transformed.size() == 1 and run.transformed[0].crack and run.transformed[0].lost == "pin_mod.test_hairline",
			"a crack (draw %d) leaves Wood and loses the modification" % drawn, failures)
	else:
		_expect(run.rack[3].item_id == "pin.ruby" and run.rack[3].mod == "pin_mod.test_hairline" and run.transformed.is_empty(), "no crack (draw %d) changes nothing" % drawn, failures)
	_expect(run.rack[5].item_id == "pin.test_tempered" and run.rack[5].mod == "pin_mod.test_hairline", "the Tempered Pin keeps pin and modification", failures)
	var cracked := 0
	var rounds := 0
	var long = _inventory(catalogue, _all("pin.ruby"), 7)
	long.rack[3].mod = "pin_mod.test_hairline"
	var one := Builder.build(long.loadout(), catalogue, [ScoringTest.report(1, ALL.duplicate(), ALL)])
	var single := Rules.resolve(one.frame)
	for i in 300:
		long.rack[3] = Inventory._entry("pin.ruby", 0)
		long.rack[3].mod = "pin_mod.test_hairline"
		long.apply_frame(single, one.frame)
		rounds += 1
		cracked += long.transformed.filter(func(t): return t.get("crack", false)).size()
	_expect(cracked > rounds * 0.25 and cracked < rounds * 0.42, "about one fall in three cracks (%d of %d)" % [cracked, rounds], failures)
	var brittle = _inventory(catalogue, _all("pin.test_tempered"))
	var still := int(brittle.effects_state)
	var plain := _frame([_roll(1, ALL, ALL)])
	brittle.apply_frame(Rules.resolve(plain), plain, 100)
	_expect(brittle.effects_state == still and brittle.transformed.is_empty(), "Brittle Rack at 100%: Tempered Pins never draw and never crack", failures)
	var order = _inventory(catalogue, _all("pin.ruby"), 3)
	order.rack[2].mod = "pin_mod.test_hairline"
	var order_built := Builder.build(order.loadout(), catalogue, [ScoringTest.report(1, ALL.duplicate(), ALL)])
	var twin = _inventory(catalogue, _all("pin.ruby"), 3)
	var crack_draw: int = twin._draw_effect(100)
	var rack_draws: Array = []
	for position in ALL:
		if position == 2 and crack_draw < 33:
			continue
		rack_draws.append(twin._draw_effect(100))
	order.apply_frame(Rules.resolve(order_built.frame), order_built.frame, 10)
	_expect(order.effects_state == twin.effects_state, "the crack draws before Brittle Rack, and a pin it cracked into Wood is not drawn again", failures)

static func _charge(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _inventory(catalogue, _all("pin.wood"))
	run.rack[7] = Inventory._entry("pin.test_boiler", 0)
	var stand := [ScoringTest.report(1, [1, 2, 3], ALL), ScoringTest.report(2, [4, 5], [4, 5, 6, 7, 8, 9, 10])]
	var events: Array = []
	for frame_number in 3:
		var built := Builder.build(run.loadout(), catalogue, stand)
		var result := Rules.resolve(built.frame)
		events.append(result.future_effects.filter(func(e): return e.op == "charge"))
		run.apply_frame(result, built.frame)
	_expect(events.all(func(list): return list.size() == 1 and String(list[0].source) == "pin:7" and int(list[0].amount) == 8) and int(run.rack[7].get("charge", 0)) == 24,
		"three frames standing store 3 × 8 = 24 (%s)" % str(run.rack[7]), failures)
	_expect(run.loadout().get("pin_charge", {}) == {7: 24}, "the loadout carries the store by spot", failures)
	var saved = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(int(saved.rack[7].get("charge", 0)) == 24 and not saved.rack[1].has("charge"), "the store survives a save; a pin without one saves no key", failures)
	var built := Builder.build(run.loadout(), catalogue, [ScoringTest.report(1, ALL.duplicate(), ALL)])
	_expect(built.ok and int(built.frame.pins[6].get("charge", 0)) == 24 and not built.frame.pins[0].has("charge"), "FrameBuilder gives the pin its store", failures)
	var result := Rules.resolve(built.frame)
	var release: Array = result.events.filter(func(e): return e.get("per", "") == "charge")
	_expect(result.ok and release.size() == 1 and float(release[0].amount) == 24.0 and result.pin_value == 40.0 + 90.0 + 24.0, "when it falls it adds the 24 it stored (%s)" % str(result.get("pin_value")), failures)
	run.apply_frame(result, built.frame)
	_expect(not run.rack[7].has("charge") and not run.loadout().has("pin_charge"), "falling releases the store", failures)
	var held = _inventory(catalogue, _all("pin.wood"))
	held.rack[7] = Inventory._entry("pin.test_boiler", 0)
	var first := Builder.build(held.loadout(), catalogue, stand)
	held.apply_frame(Rules.resolve(first.frame), first.frame)
	held.settle_match(1)
	_expect(not held.rack[7].has("charge"), "a store still standing at the match's end is lost", failures)
	var none := Rules.resolve(_frame([_roll(1, ALL, ALL)], _pins([_effect("add_value", 1, "fallen", {"per": "charge"})])))
	_expect(none.ok and none.pin_value == 40.0, "no store, nothing added", failures)

static func _heat(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _inventory(catalogue, _all("pin.wood"))
	var strike := [ScoringTest.report(1, ALL.duplicate(), ALL)]
	var mults: Array = []
	var heats: Array = []
	for i in 6:
		var built := Builder.build(run.loadout(), catalogue, strike, {1: ["ball_mod.test_hot_iron"]})
		var result := Rules.resolve(built.frame)
		heats.append(int(built.frame.rolls[0].get("heat", 0)))
		mults.append(result.mult)
		run.apply_frame(result, built.frame)
	_expect(heats == [1, 2, 3, 4, 1, 2] and mults == [6.0, 8.0, 10.0, 4.0, 6.0, 8.0],
		"heat counts rolls in a row: +2, +4, +6 Mult, the fourth overheats for nothing and starts again (%s, %s)" % [str(heats), str(mults)], failures)
	var cold := Builder.build(run.loadout(), catalogue, strike)
	run.apply_frame(Rules.resolve(cold.frame), cold.frame)
	_expect(not cold.frame.rolls[0].has("heat") and run.heat == 0, "a roll without the card ends the run of rolls", failures)
	var spare := [ScoringTest.report(1, [1, 2, 3], ALL), ScoringTest.report(2, [4, 5, 6, 7, 8, 9, 10], [4, 5, 6, 7, 8, 9, 10])]
	run.heat = 2
	var both := Builder.build(run.loadout(), catalogue, spare, {1: ["ball_mod.test_hot_iron"], 2: ["ball_mod.test_hot_iron"]})
	_expect(both.ok and both.frame.rolls[0].heat == 3 and both.frame.rolls[1].heat == 4 and both.frame.rolls[1].overheat and not both.frame.rolls[0].has("overheat"),
		"both rolls of a frame count: 3, then 4 overheats", failures)
	run.apply_frame(Rules.resolve(both.frame), both.frame)
	_expect(run.heat == 0, "an overheat starts the count again", failures)
	run.heat = 3
	var saved = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(saved.heat == 3 and run.loadout().heat == 3, "the run's heat is saved and in the loadout", failures)
	var hot := _frame([_roll(1, ALL, ALL, [_effect("add_mult", 1, "ball", {"condition": {"overheat": true}})]).merged({"heat": 4, "overheat": true})])
	_expect(Rules.resolve(hot).mult == 5.0, "condition overheat on the roll's own effects", failures)

static func _rivet(catalogue: Dictionary, failures: Array[String]) -> void:
	var loadout := _loadout({}, {"pin_mods": {3: "pin_mod.test_rivet"}, "pin_mod_links": {3: 6}})
	var open := [ScoringTest.report(1, [1, 2, 3], ALL), ScoringTest.report(2, [4, 5], [4, 5, 6, 7, 8, 9, 10])]
	var built := Builder.build(loadout, catalogue, open)
	var last: Dictionary = built.frame.rolls[1] if built.ok else {}
	_expect(built.ok and 6 in last.fallen_positions and last.order[-1] == 6 and last.riveted == [6] and 6 not in last.direct,
		"pin 3 fell: its rivet pulls pin 6 down at the frame's end, last in the order, never direct", failures)
	var result := Rules.resolve(built.frame)
	var linked: Array = result.events.filter(func(e): return e.phase == "linked")
	_expect(result.ok and result.pin_value == 60.0 and linked.size() == 1 and int(linked[0].spot) == 6, "pin 6 scores as fallen, one linked event", failures)
	var steps := ScoreLog.steps(result, built.frame)
	_expect(steps.any(func(s): return s.text == "Rivet: Pin 6 falls too, held to a pin that fell" and int(s.pin) == 6 and s.phase == "linked"), "the log says the rivet pulled it", failures)
	var back := Builder.build(loadout, catalogue, [ScoringTest.report(1, [5, 6], ALL), ScoringTest.report(2, [1], [1, 2, 3, 4, 7, 8, 9, 10])])
	_expect(back.ok and back.frame.rolls[1].riveted == [3], "either way: pin 6 fell, so pin 3 falls", failures)
	var together := Builder.build(loadout, catalogue, [ScoringTest.report(1, [3, 6], ALL), ScoringTest.report(2, [], [1, 2, 4, 5, 7, 8, 9, 10])])
	var apart := Builder.build(loadout, catalogue, [ScoringTest.report(1, [1], ALL), ScoringTest.report(2, [2], [2, 3, 4, 5, 6, 7, 8, 9, 10])])
	_expect(together.ok and apart.ok and not together.frame.rolls.any(func(r): return r.has("riveted")) and not apart.frame.rolls.any(func(r): return r.has("riveted")),
		"both down or both standing: nothing to pull", failures)
	var spare := Builder.build(loadout, catalogue, [ScoringTest.report(1, [1, 2, 3, 4, 5, 7, 8, 9, 10], ALL), ScoringTest.report(2, [], [6])])
	_expect(spare.ok and Rules.resolve(spare.frame).category == "spare", "a pin left standing after a miss is pulled down: a spare", failures)
	var chain := Builder.build(_loadout({}, {"pin_mods": {3: "pin_mod.test_rivet", 6: "pin_mod.test_rivet"}, "pin_mod_links": {3: 6, 6: 10}}), catalogue, open)
	_expect(chain.ok and chain.frame.rolls[1].riveted == [6, 10], "a pulled pin's own rivet pulls its partner", failures)
	var rusted := Builder.build(RivalRules.frame_loadout(["boss_rule.rust"], loadout, func(id): return Builder.item(catalogue, id)), catalogue, open)
	_expect(rusted.ok and not rusted.frame.rolls[1].has("riveted"), "under Rust the rivet does nothing", failures)
	var far := Builder.build(_loadout({}, {"pin_mods": {3: "pin_mod.test_rivet"}, "pin_mod_links": {3: 7}}), catalogue, open)
	_expect(not far.ok, "a rivet to a spot that is not a neighbour is refused", failures)
	var sealed := Rules.resolve(Builder.build(loadout, catalogue, open, {}, RivalRules.frame_context([BLAST], {"match_frame": 1})).frame)
	_expect(sealed.ok and sealed.events.any(func(e): return String(e.get("source", "")) == "pin:6" and e.has("blocked_from")), "under Blast Doors a riveted pin was not the ball's own: blocked", failures)
	var run = _inventory(catalogue, _all("pin.wood"))
	run.rack[3].mod = "pin_mod.test_rivet"
	_expect(run.link_mod(3, 6).is_empty() and run.loadout().get("pin_mod_links", {}) == {3: 6}, "a rivet takes its partner through the run's link (PROX-1)", failures)

static func _bank_thresholds(failures: Array[String]) -> void:
	_expect(Rules.share_of(400, 20) == 80 and Rules.share_of(403, 20) == 81 and Rules.share_of(400, 50) == 200 and Rules.share_of(403, 20) == RivalRules.needle([GAUGE], 403),
		"a share of the target rounds up, as Pressure Gauge's needle", failures)
	var red := [_charm("charm.test_redline", [_effect("multiply_mult", 1.5, "charm", {"condition": {"prev_bank_min": 50}}), _effect("multiply_mult", 0.5, "charm", {"condition": {"prev_bank_under": 20}})])]
	var strike := [_roll(1, ALL, ALL)]
	var mult := func(banks: Array, target: int) -> float:
		var r := Rules.resolve(_frame(strike, _pins(), red, [], {"match_banks": banks, "match_target": target}))
		return float(r.mult) if r.ok else -1.0
	_expect(mult.call([210], 400) == 6.0 and mult.call([200], 400) == 6.0 and mult.call([199], 400) == 4.0, "prev_bank_min 50: the previous frame banked at least half the target (×1.5)", failures)
	_expect(mult.call([79], 400) == 2.0 and mult.call([80], 400) == 4.0, "prev_bank_under 20: under a fifth (×0.5)", failures)
	_expect(mult.call([], 400) == 4.0 and mult.call([300], 0) == 4.0, "never on a match's first frame or in Practice", failures)
	_expect(mult.call([300, 50], 400) == 2.0, "only the previous frame counts", failures)
	var cooker := [_charm("charm.test_pressure_cooker", [_effect("add_mult", 1, "charm", {"per": "bank_streak:20", "per_max": 8})])]
	var streak := func(banks: Array, target: int) -> float:
		var r := Rules.resolve(_frame(strike, _pins(), cooker, [], {"match_banks": banks, "match_target": target}))
		return float(r.mult) if r.ok else -1.0
	_expect(streak.call([100, 50, 90, 85], 400) == 6.0 and streak.call([100, 90, 80], 400) == 7.0 and streak.call([100, 79], 400) == 4.0 and streak.call([100], 0) == 4.0,
		"bank_streak:20 counts the frames in a row back from the previous one at a fifth or more", failures)
	_expect(streak.call([90, 90, 90, 90, 90, 90, 90, 90, 90], 400) == 12.0, "capped by per_max 8", failures)
	var frame := _frame(strike, _pins(), red, [], {"match_banks": [210], "match_target": 400})
	var result := Rules.resolve(frame)
	_expect(result.ok and result.facts.prev_bank == 210 and _texts(result, frame).any(func(t): return t.ends_with("(last frame banked 210, at least half of the target)")), "the log shows the previous frame's bank", failures)

static func _bank_floor(catalogue: Dictionary, failures: Array[String]) -> void:
	var valve := _charm("charm.test_safety_valve", [_effect("bank_floor", 20, "charm"), _effect("lose_mult", 1, "charm")])
	var weak := [_roll(1, [1, 2], [1]), _roll(2, [3], [3])]
	var frame := _frame(weak, _pins(), [valve], [], {"match_target": 400})
	var result := Rules.resolve(frame)
	var floor: Array = result.events.filter(func(e): return e.phase == "floor")
	_expect(result.ok and result.score == 80 and result.floored and floor.size() == 1 and int(floor[0].from) == 30 and int(floor[0].score) == 80 and floor[0].source == "charm:1",
		"a frame banking 30 of a 400 target banks a fifth, 80 (%s)" % str(result.get("score", result.get("errors"))), failures)
	_expect(result.events[-1].phase == "floor" and result.events[-2].phase == "bank", "the floor follows the bank", failures)
	var steps := ScoreLog.steps(result, frame, {"charm.test_safety_valve": "Safety Valve"})
	_expect(steps[-1].text == "Safety Valve: Banks 80, a fifth of the target 400 (was 30)" and steps[-1].phase == "bank" and int(steps[-1].score) == 80, "the log ends on the raised bank: %s" % steps[-1].text, failures)
	_expect(RivalRules.bank([GAUGE], result).score == 80, "Pressure Gauge judges the raised score: 80 clears the needle", failures)
	var used := Rules.resolve(_frame(weak, _pins(), [valve], [], {"match_target": 400, "floor_used": true}))
	_expect(used.ok and used.score == 30 and not used.has("floored"), "once a match: a used floor raises nothing", failures)
	var high := Rules.resolve(_frame([_roll(1, ALL, ALL)], _pins(), [valve], [], {"match_target": 400}))
	_expect(high.ok and high.score == 420 and not high.has("floored"), "a frame already over the floor is unchanged (140 × 3, Safety Valve's −1 Mult)", failures)
	var practice := Rules.resolve(_frame(weak, _pins(), [valve], [], {"match_target": 0}))
	_expect(practice.ok and practice.score == 30, "no target, no floor", failures)
	var frozen := Rules.resolve(_frame(weak, _pins(), [valve], ["boss_rule.charm_freeze"], {"match_target": 400}))
	_expect(frozen.ok and frozen.score == 30, "a frozen Safety Valve floors nothing", failures)
	var copy := _charm("charm.test_copy", [_effect("copy_right", 1, "charm")])
	var copied := Rules.resolve(_frame(weak, _pins(), [copy, valve], [], {"match_target": 400}))
	var raised: Array = copied.events.filter(func(e): return e.phase == "floor") if copied.ok else []
	_expect(copied.ok and copied.score == 80 and raised.size() == 1 and raised[0].get("copy_of", "") == "charm.test_safety_valve" and raised[0].source == "charm:1",
		"a copy floors as the original does, and a frame is floored once", failures)
	var thawed := Rules.resolve(_frame(weak, _pins(), [copy, valve], ["boss_rule.charm_freeze"], {"match_target": 400}))
	var origin: Array = thawed.events.filter(func(e): return e.phase == "floor") if thawed.ok else []
	_expect(thawed.ok and thawed.score == 80 and origin.size() == 1 and not origin[0].has("copy_of") and origin[0].source == "charm:2",
		"the copy frozen in the leftmost slot, the original raises it", failures)
	var run = _inventory(catalogue, _all("pin.wood"))
	run.apply_frame(result, frame)
	_expect(run.floor_used and run.to_dict().get("floor_used", false), "the run marks the match's floor used and saves it", failures)
	var saved = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(saved.floor_used, "a used floor survives a save", failures)
	run.settle_match(1)
	_expect(not run.floor_used and not run.to_dict().has("floor_used"), "a new match has its floor again", failures)
	var context := {"match_frame": 3, "match_banks": [120, 40], "match_kind": "boss", "floor_used": true, "match_target": 400}
	var built := Builder.build(_loadout(), catalogue, [ScoringTest.report(1, ALL.duplicate(), ALL)], {}, context)
	_expect(built.ok and built.frame.context.match_banks == [120, 40] and built.frame.context.match_kind == "boss" and built.frame.context.floor_used,
		"FrameBuilder carries the match's banks, its kind and a used floor into the frame", failures)
	var fresh := Builder.build(_loadout(), catalogue, [ScoringTest.report(1, ALL.duplicate(), ALL)], {}, {"match_frame": 1, "match_banks": [], "match_kind": "", "floor_used": false})
	_expect(fresh.ok and not fresh.frame.context.has("match_banks") and not fresh.frame.context.has("match_kind") and not fresh.frame.context.has("floor_used"),
		"empty, they stay out of the frame", failures)

static func _match_kind(failures: Array[String]) -> void:
	var overtime := [_charm("charm.test_overtime", [_effect("add_mult", 2, "charm", {"condition": {"match_kind": ["boss"]}}), _effect("lose_mult", 1, "charm", {"condition": {"match_kind": ["opener", "feature", "practice"]}})])]
	var at := func(kind: String) -> float:
		var context := {"match_kind": kind} if not kind.is_empty() else {}
		var r := Rules.resolve(_frame([_roll(1, ALL, ALL)], _pins(), overtime, [], context))
		return float(r.mult) if r.ok else -1.0
	_expect(at.call("boss") == 6.0 and at.call("opener") == 3.0 and at.call("practice") == 3.0 and at.call("") == 4.0,
		"match_kind: +2 in a boss match, −1 in the others, nothing without the context", failures)

static func _validation(failures: Array[String]) -> void:
	var good := _frame([_roll(1, ALL, ALL)])
	_expect(Rules.validate(good).is_empty(), "the plain frame validates", failures)
	var wrong := {
		"match_banks that are not scores": func(f): f.context["match_banks"] = [10, -1],
		"a match_kind of no kind": func(f): f.context["match_kind"] = "final",
		"floor_used that is not a boolean": func(f): f.context["floor_used"] = 1,
		"a negative store": func(f): f.pins[0]["charge"] = -1,
		"heat 0": func(f): f.rolls[0]["heat"] = 0,
		"overheat without heat": func(f): f.rolls[0]["overheat"] = true,
		"a riveted pin that did not fall": func(f): f.rolls[0].fallen_positions = [1, 2]; f.rolls[0].order = [1, 2]; f.rolls[0].direct = [1]; f.rolls[0].last_fallen = 2; f.rolls[0]["riveted"] = [5]; f.rolls.append(_roll(2, [3], [3])),
		"toppled_value on a pin": func(f): f.pins[0].effects = [_effect("toppled_value", 50, "fallen")],
		"toppled_value of 100": func(f): f.rolls[0].effects = [_effect("toppled_value", 100, "ball")],
		"crack on a ball": func(f): f.rolls[0].effects = [_effect("crack", 33, "ball")],
		"crack of 0": func(f): f.pins[0].effects = [_effect("crack", 0, "fallen")],
		"charge on a fallen trigger": func(f): f.pins[0].effects = [_effect("charge", 8, "fallen")],
		"charge per count": func(f): f.pins[0].effects = [_effect("charge", 8, "standing", {"per": "fallen"})],
		"bank_floor on a pin": func(f): f.pins[0].effects = [_effect("bank_floor", 20, "fallen")],
		"bank_floor of 101": func(f): f.charms.append(_charm("charm.test_v", [_effect("bank_floor", 101, "charm")])),
		"per heat on a pin": func(f): f.pins[0].effects = [_effect("add_value", 1, "fallen", {"per": "heat"})],
		"per charge on a Charm": func(f): f.charms.append(_charm("charm.test_c", [_effect("add_value", 1, "charm", {"per": "charge"})])),
		"bank_streak:0": func(f): f.charms.append(_charm("charm.test_b", [_effect("add_mult", 1, "charm", {"per": "bank_streak:0"})])),
		"bank_streak without a percent": func(f): f.charms.append(_charm("charm.test_b", [_effect("add_mult", 1, "charm", {"per": "bank_streak"})])),
		"prev_bank_min 0": func(f): f.charms.append(_charm("charm.test_r", [_effect("add_mult", 1, "charm", {"condition": {"prev_bank_min": 0}})])),
		"felled_direct on a Charm": func(f): f.charms.append(_charm("charm.test_f", [_effect("add_mult", 1, "charm", {"condition": {"felled_direct": true}})])),
		"match_kind as a word": func(f): f.charms.append(_charm("charm.test_m", [_effect("add_mult", 1, "charm", {"condition": {"match_kind": "boss"}})])),
		"all_direct as a number": func(f): f.charms.append(_charm("charm.test_a", [_effect("add_mult", 1, "charm", {"condition": {"all_direct": 1}})])),
	}
	for label in wrong:
		var f := good.duplicate(true)
		wrong[label].call(f)
		_expect(not Rules.validate(f).is_empty(), "the frame contract refuses " + label, failures)

static func _catalogue_refusals(catalogue: Dictionary, failures: Array[String]) -> void:
	var find := func(c: Dictionary, id: String) -> Dictionary: return c.items.filter(func(i): return i.id == id).front()
	var wrong := {
		"relays_direct on a ball": func(c): find.call(c, "ball.test_wrecking")["relays_direct"] = true,
		"uncrackable false": func(c): find.call(c, "pin.test_tempered").uncrackable = false,
		"uncrackable on a modification": func(c): find.call(c, "pin_mod.test_hairline")["uncrackable"] = true,
		"a rivet that does not reach": func(c): find.call(c, "pin_mod.test_rivet").erase("reach"),
		"a rivet on a pin": func(c): find.call(c, "pin.test_detonator")["rivet"] = true,
		"heat 1": func(c): find.call(c, "ball_mod.test_hot_iron").heat = 1,
		"heat 11": func(c): find.call(c, "ball_mod.test_hot_iron").heat = 11,
		"heat on a pin": func(c): find.call(c, "pin.test_boiler")["heat"] = 4,
		"toppled_value on a Charm": func(c): find.call(c, "charm.test_clean_hit").effects = [_effect("toppled_value", 50, "charm")],
		"crack on a ball": func(c): find.call(c, "ball.test_wrecking").effects = [_effect("crack", 33, "ball")],
		"a fractional crack": func(c): find.call(c, "pin_mod.test_hairline").effects = [_effect("crack", 33.5, "fallen")],
		"a charge on a fallen trigger": func(c): find.call(c, "pin.test_boiler").effects = [_effect("charge", 8, "fallen")],
		"a bank_floor of 101": func(c): find.call(c, "charm.test_safety_valve").effects = [_effect("bank_floor", 101, "charm")],
		"per charge on a Charm": func(c): find.call(c, "charm.test_clean_hit").effects = [_effect("add_mult", 1, "charm", {"per": "charge"})],
		"per heat on a pin": func(c): find.call(c, "pin.test_boiler").effects = [_effect("add_value", 1, "fallen", {"per": "heat"})],
		"felled_direct on a ball": func(c): find.call(c, "ball.test_wrecking").effects = [_effect("add_value", 1, "ball", {"condition": {"felled_direct": true}})],
		"a match_kind of no kind": func(c): find.call(c, "charm.test_overtime").effects = [_effect("add_mult", 2, "charm", {"condition": {"match_kind": ["final"]}})],
		"bank_streak over 100": func(c): find.call(c, "charm.test_pressure_cooker").effects = [_effect("add_mult", 1, "charm", {"per": "bank_streak:101", "per_max": 8})],
	}
	for label in wrong:
		var c := catalogue.duplicate(true)
		wrong[label].call(c)
		_expect(not Contracts.validate("catalogue", c).is_empty(), "the catalogue contract refuses " + label, failures)
	var v1 := {"schema_version": 1, "items": [find.call(catalogue, "pin.test_tempered").duplicate(true)]}
	v1.items[0].effects = []
	_expect(Contracts.validate("catalogue", v1).any(func(e): return e.contains("need catalogue v2")), "a v1 catalogue cannot use the new keys", failures)

static func _text(catalogue: Dictionary, failures: Array[String]) -> void:
	var said := func(id: String) -> String: return ScoreLog.item_text(Builder.item(catalogue, id))
	var expected := {
		"ball.test_wrecking": "+10 Value per pin the ball knocks down itself · Pins other pins topple on its roll score half of their Value",
		"pin.test_detonator": "Pins it topples count as the ball's own hits",
		"pin.test_tempered": "+25 Value when down · It never cracks",
		"pin.test_boiler": "Stores +8 Value each frame it stands, lost at the match's end · Adds the Value it stored when down",
		"pin_mod.test_hairline": "+25 Value when down · When down, a 33% chance to crack into Wood and lose its modification",
		"pin_mod.test_rivet": "Riveted to a neighbour you choose: when either falls, the other falls at the frame's end",
		"ball_mod.test_hot_iron": "+2 Mult per roll in a row with it (not overheated) · Roll 4 in a row with it overheats, and the count starts again",
		"charm.test_clean_hit": "+3 Mult (every pin fell to the ball itself)",
		"charm.test_safety_valve": "Once a match, a frame that would bank under a fifth of the target banks a fifth · −1 Mult, never below 1,",
		"charm.test_redline": "×1.50 Mult (last frame banked at least half of the target) · ×0.50 Mult (last frame banked under a fifth of the target)",
		"charm.test_pressure_cooker": "+1 Mult per frame in a row that banked at least a fifth of the target, at most 8",
		"charm.test_overtime": "+2 Mult (in a boss match) · −1 Mult, never below 1, (in an opener or feature or practice match)",
		"pin_mod.test_heavy_duty": "+15 Value when down (knocked down by the ball itself)",
	}
	for id in expected:
		_expect(said.call(id) == expected[id], "%s reads \"%s\" (got \"%s\")" % [id, expected[id], said.call(id)], failures)
	for id in expected:
		for part in String(said.call(id)).split(" · "):
			_expect(part.length() > 0 and part[0] == part[0].to_upper(), "%s: every part starts with a capital (%s)" % [id, part], failures)
