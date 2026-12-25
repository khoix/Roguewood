extends RefCounted
## E18-C48 (W21-2, Nature's primitives; docs/handoffs/E18-C48.md): honey, regrowth and
## vines as the rules, the catalogue and the save see them, on fixture items, before any
## item uses them. physics_test (`_nature`) rolls them on a real lane, J03C48 in
## the real game.
## - Regrowth (src/rules/regrowth.gd): who sends bees, who grows back, and the draws.
## - FrameBuilder: a honeyed pin's Value as an effect of its own, `regrown`, `vined`.
## - FrameRules: a regrown pin falls and scores twice, each fall by its own roll's facts;
##   what stands at the end decides the frame; honey pays on a first fall only.
## - The tracker (synthetic ticks): ties, what they pull and when they snap.
## - The knockdown log, the snapshot, the words, and what is refused.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const LaneWorld = preload("res://src/simulation/lane_world.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Tracker = preload("res://src/simulation/knockdown_tracker.gd")
const Preview = preload("res://src/rules/roll_preview.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const FoundryEvents = preload("res://src/presentation/foundry_events.gd")
const Snapshot = preload("res://src/persistence/attempt_snapshot.gd")
const C43 = preload("res://tests/mechanics_c43_test.gd")
const WOOD := {"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}
const HONEYED := {"condition": {"honeyed": true}}
const REGROWN := {"condition": {"regrown": true}}

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue := fixtures()
	_expect(Contracts.validate("catalogue", catalogue).is_empty(), "every new primitive on its fixture item satisfies the catalogue contract: %s" % str(Contracts.validate("catalogue", catalogue)), failures)
	_between(catalogue, failures)
	_builder(catalogue, failures)
	_second_falls(failures)
	_fall_facts(failures)
	_repeats(failures)
	_honey(failures)
	_ties(failures)
	_log_contract(failures)
	_lane(catalogue, failures)
	_once(catalogue, failures)
	_saved(failures)
	_validation(failures)
	_refusals(catalogue, failures)
	_text(catalogue, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c48: " + label)

## The slice catalogue with one fixture item for each new primitive (test ids, never sold).
static func fixtures() -> Dictionary:
	var base: Dictionary = C43._catalogue_with_fixtures()
	var pick := func(category: String, id: String, effects: Array = [], more: Dictionary = {}) -> Dictionary:
		var item: Dictionary = base.items.filter(func(i): return i.category == category and i.id != "pin.wood" and i.id != "ball.house").front().duplicate(true)
		item.id = id
		item.name = id.get_slice(".", 1).capitalize()
		for key in ["physics", "reach", "resists", "mends"]:
			item.erase(key)
		item.incompatibilities = []
		item.effects = effects
		item.merge(more, true)
		return item
	base.items.append_array([
		pick.call("ball", "ball.test_hive", [], {"honeys": 25, "physics": {"spin_response": 0.7}}),
		pick.call("pin", "pin.test_honeycomb", [WOOD.duplicate()], {"honeys": 25}),
		pick.call("pin", "pin.test_mushroom", [C43._effect("add_value", 5, "fallen", {"condition": {"regrown": false}}), C43._effect("add_value", 20, "fallen", REGROWN)], {"regrows": true}),
		pick.call("pin_mod", "pin_mod.test_honey_jar", [C43._effect("add_value", 25, "fallen", HONEYED)]),
		pick.call("ball_mod", "ball_mod.test_beeswax", [C43._effect("lose_mult", 1, "ball", {"condition": {"honeyed": false}})], {"physics": {"honey_reach": 0.5}}),
		pick.call("consumable", "consumable.test_smoker", [], {"physics": {"honey_off": true}}),
		pick.call("charm", "charm.test_busy_bees", [C43._effect("add_mult", 3, "charm", {"per": "honeyed"})]),
		pick.call("charm", "charm.test_second_crop", [C43._effect("add_value", 30, "charm", {"per": "regrown"})]),
	])
	return base

static func _loadout(pins: Dictionary = {}, mods: Dictionary = {}, charms: Array = []) -> Dictionary:
	var all := {}
	for position in range(1, 11):
		all[position] = pins.get(position, "pin.wood")
	return {"pins": all, "charms": charms, "pin_mods": mods}

## A roll's report: `falls` in order, each a spot (the ball's) or {position, cause, source}.
static func _report(roll: int, falls: Array, standing: Array, ball: String = "ball.house") -> Dictionary:
	var knocked: Array = []
	for i in falls.size():
		var fall: Dictionary = falls[i] if falls[i] is Dictionary else {"position": falls[i], "cause": "ball", "source": 0}
		knocked.append({"position": fall.position, "sequence": i + 1, "tick": 200 + i, "cause": fall.cause, "source_position": fall.source,
			"chain_depth": 1 if fall.cause == "ball" else 2, "reason": "vine" if fall.cause == "vine" else "tilt", "struck": 190 + i})
	var fallen: Array = knocked.map(func(k): return k.position)
	fallen.sort()
	var id := "c48-%d" % roll
	return {"launch": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": roll, "start_x": 0.0, "direction_x": 0.0, "direction_forward": 1.0,
			"power": 0.5, "spin": 0.0, "target_x": 0.0, "ring_radius": 0.3},
		"roll_result": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": roll, "fallen_positions": fallen, "accuracy": "miss"},
		"knockdown_log": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": roll, "knockdowns": knocked, "standing": standing.duplicate(),
			"gutter": false, "voided_positions": [], "target_crossed": false, "target_offset": 0.0, "settle": "settled", "ticks": 400}}

static func _between(catalogue: Dictionary, failures: Array[String]) -> void:
	var item_of := func(id: String) -> Dictionary: return Builder.item(catalogue, id)
	var first := _report(1, [1, 2, 3, 5], [4, 6, 7, 8, 9, 10])
	_expect(Regrowth.between(_loadout(), item_of, first).is_empty(), "a rack of Wood leaves nothing between the rolls", failures)
	var honeyed := Regrowth.between(_loadout({5: "pin.test_honeycomb"}), item_of, first)
	_expect(honeyed == {"honey": {4: 25, 6: 25, 7: 25, 8: 25, 9: 25, 10: 25}}, "a Honeycomb Pin that fell honeys every pin left standing (%s)" % str(honeyed), failures)
	_expect(Regrowth.between(_loadout({6: "pin.test_honeycomb"}), item_of, first).is_empty(), "one that still stands sends no bees", failures)
	var twice := Regrowth.between(_loadout({5: "pin.test_honeycomb"}), item_of, _report(1, [1, 2, 3, 5], [4, 6, 7, 8, 9, 10], "ball.test_hive"), {"honey": [0]})
	_expect(twice.honey.values().all(func(v): return v == 50), "a second source adds its Value, and a rule's honey adds none", failures)
	_expect(Regrowth.between(_loadout(), item_of, first, {"honey": [0]}) == {"honey": {4: 0, 6: 0, 7: 0, 8: 0, 9: 0, 10: 0}}, "a rule's honey alone sticks and pays nothing", failures)
	_expect(Regrowth.between(_loadout({5: "pin.test_honeycomb", 1: "pin.test_mushroom"}), item_of, _report(1, range(1, 11), [], "ball.test_hive")).is_empty(), "a strike ends the frame: no bees and nothing grows back", failures)
	var back := Regrowth.between(_loadout({2: "pin.test_mushroom", 5: "pin.test_honeycomb", 6: "pin.test_mushroom"}), item_of, first)
	_expect(back.regrown == [2] and not back.honey.has(2), "a Mushroom Pin that fell grows back, clean of honey; one that stands does not (%s)" % str(back), failures)
	var asked: Array = []
	var draw := func(n: int) -> int:
		asked.append(n)
		return n - 1
	var random := Regrowth.between(_loadout({2: "pin.test_mushroom"}), item_of, first, {"regrow": 2}, draw)
	_expect(random.regrown == [2, 3, 5] and asked == [3, 2], "a rule's regrowth draws from the other fallen pins, one draw each (%s, %s)" % [str(random), str(asked)], failures)
	var few := Regrowth.between(_loadout(), item_of, _report(1, [7], [1, 2, 3, 4, 5, 6, 8, 9, 10]), {"regrow": 3}, draw)
	_expect(few.regrown == [7], "never more than fell", failures)

static func _builder(catalogue: Dictionary, failures: Array[String]) -> void:
	var loadout := _loadout({2: "pin.test_mushroom"}, {8: "pin_mod.test_honey_jar"})
	var first := _report(1, [1, 2, 3, 4, 5, 6, 7], [8, 9, 10])
	var second := _report(2, [2, 8, {"position": 10, "cause": "vine", "source": 8}], [9])
	var plain := Builder.build(loadout, catalogue, [first, _report(2, [8], [9, 10])])
	_expect(plain.ok and not plain.frame.pins[7].has("honey") and not plain.frame.rolls[1].has("regrown") and not plain.frame.rolls[1].has("vined"), "a frame without them names none of them", failures)
	# A save's JSON keys: honey by string spot.
	var built := Builder.build(loadout, catalogue, [first, second], {}, {"honey": {"8": 25.0, 9: 0, 10: 25}, "regrown": [2.0]})
	_expect(built.ok, "a frame with honey, a regrown pin and a vine builds: %s" % str(built.get("errors")), failures)
	if not built.ok: return
	var pins: Array = built.frame.pins
	_expect(int(pins[7].honey) == 25 and int(pins[8].honey) == 0 and not pins[1].has("honey"), "each honeyed pin carries its honey, one that pays nothing too", failures)
	_expect(pins[7].effects.size() == 3 and built.owners["pin:8"][-1] == "Honey" and pins[8].effects.size() == 1, "honey's Value is an effect of the pin, named Honey; honey that pays nothing adds none", failures)
	_expect(built.frame.rolls[1].regrown == [2] and built.frame.rolls[1].vined == [10] and not built.frame.rolls[0].has("regrown"), "roll 2 names what grew back and what a vine pulled", failures)
	_expect(built.frame.rolls[1].direct == [2, 8], "a vine's pin is not the ball's own hit", failures)
	var result := Rules.resolve(built.frame)
	# 7 first falls (six Wood, the Mushroom's 5), 8 (10 + the Jar's 25 + honey 25), 10 (10 + 25), and the Mushroom's second fall (20).
	_expect(result.ok and result.category == "open" and result.pin_value == 60.0 + 5.0 + 60.0 + 35.0 + 20.0, "it scores by hand (%s)" % str(result.get("pin_value")), failures)
	# A rivet reads who still stands: 2 grew back and stands, tied to 1, which fell.
	var riveted: Dictionary = catalogue.items.filter(func(i): return bool(i.get("rivet", false))).front() if catalogue.items.any(func(i): return bool(i.get("rivet", false))) else {}
	if riveted.is_empty():
		riveted = Builder.item(catalogue, "pin_mod.test_honey_jar").duplicate(true)
		riveted.merge({"id": "pin_mod.test_rivet", "effects": [], "reach": "chosen_neighbour", "rivet": true}, true)
		catalogue = catalogue.duplicate(true)
		catalogue.items.append(riveted)
	var held := _loadout({2: "pin.test_mushroom"}, {1: riveted.id})
	held["pin_mod_links"] = {1: 2}
	var pull := Builder.build(held, catalogue, [first, _report(2, [8], [2, 9, 10])], {}, {"regrown": [2]})
	_expect(pull.ok and pull.frame.rolls[1].get("riveted", []) == [2], "a rivet pulls down its regrown pin: %s" % str(pull.get("errors")), failures)

## Ten pins of `effects`, roll 1's falls and roll 2's, with what grew back between them.
static func _regrown_frame(first: Array, second: Array, back: Array, effects: Array = [WOOD], extra: Dictionary = {}) -> Dictionary:
	var two := {"regrown": back}
	two.merge(extra)
	return C43._frame([C43._roll(1, first, first), C43._roll(2, second, second, [], two)], C43._pins(effects))

static func _sum(result: Dictionary, source: String, op: String = "add_value") -> float:
	return result.get("events", []).filter(func(e): return e.get("source", "") == source and e.get("op", "") == op).reduce(func(total, e): return total + float(e.amount), 0.0)

static func _second_falls(failures: Array[String]) -> void:
	var spare := Rules.resolve(_regrown_frame([1, 2, 3, 4, 5, 6, 7], [8, 3, 9, 10], [3]))
	_expect(spare.ok and spare.category == "spare" and spare.pin_value == 20.0 + 110.0 and spare.mult == 2.0 and spare.score == 260, "a regrown pin falls and pays again, and a cleared rack is a spare (%s)" % str(spare), failures)
	_expect(spare.events.filter(func(e): return e.get("source", "") == "pin:3").map(func(e): return bool(e.get("regrown", false))) == [false, true], "its second fall says so", failures)
	_expect(spare.events.any(func(e): return e.phase == "linked" and e.get("kind", "") == "regrown" and e.spot == 3 and e.roll == 2), "the log hears what grew back", failures)
	var left := Rules.resolve(_regrown_frame([1, 2, 3, 4, 5, 6, 7], [8, 9, 10], [3]))
	_expect(left.ok and left.category == "open" and left.pin_value == 100.0, "every spot fell, but a regrown pin left standing leaves the frame open (%s)" % left.get("category"), failures)
	# What stands: per standing, its standing effects, standing_count and neighbours.
	var standing := _regrown_frame([1, 2, 3, 4, 5, 6, 7], [8, 9, 10], [3], [WOOD, C43._effect("add_value", 7, "standing"), C43._effect("add_value", 1, "fallen", {"per": "standing_neighbours"})])
	standing.charms = [C43._charm("charm.a", [C43._effect("add_value", 100, "charm", {"per": "standing"}), C43._effect("add_value", 1000, "charm", {"condition": {"standing_count": 1}}), C43._effect("add_mult", 1, "charm", {"per": "fallen"})])]
	var stood := Rules.resolve(standing)
	_expect(_sum(stood, "pin:3") == 10.0 + 7.0 and _sum(stood, "charm:1") == 1100.0 and stood.mult == 11.0, "a regrown pin left standing counts as standing (%s)" % str(_sum(stood, "charm:1")), failures)
	_expect(_sum(stood, "pin:2") == 11.0 and _sum(stood, "pin:9") == 10.0, "and as a standing neighbour", failures)
	var counts := _regrown_frame([1, 2, 3, 4], [3, 4, 5, 6], [2, 3, 4])
	counts.charms = [C43._charm("charm.a", [C43._effect("add_value", 1, "charm", {"per": "fallen"}), C43._effect("add_value", 100, "charm", {"per": "regrown"}), C43._effect("add_value", 10000, "charm", {"per": "direct"}), C43._effect("add_value", 1000000, "charm", {"per": "second_roll"})])]
	var counted := Rules.resolve(counts)
	_expect(_sum(counted, "charm:1") == 8.0 + 200.0 + 80000.0 + 4000000.0, "Charms count each fall, and each regrown pin down again (%s)" % str(_sum(counted, "charm:1")), failures)
	_expect(Rules.standing_after(counts.rolls).keys() == [2, 7, 8, 9, 10], "what stands after the frame (%s)" % str(Rules.standing_after(counts.rolls).keys()), failures)
	# A store pays once.
	var stored := _regrown_frame([1, 2], [1], [1], [C43._effect("add_value", 1, "fallen", {"per": "charge"})])
	stored.pins[0]["charge"] = 40
	_expect(_sum(Rules.resolve(stored), "pin:1") == 40.0, "a store is released by the first fall alone", failures)

## Each fall is judged by the roll it happened on.
static func _fall_facts(failures: Array[String]) -> void:
	var by_roll := Rules.resolve(_regrown_frame([1, 2, 3], [2], [2], [C43._effect("add_value", 1, "fallen", {"condition": {"felled_roll": 1}}), C43._effect("add_value", 100, "fallen", {"condition": {"felled_roll": 2}}),
		C43._effect("add_value", 10000, "fallen", {"condition": {"regrown": false}}), C43._effect("add_value", 1000000, "fallen", REGROWN)]))
	_expect(_sum(by_roll, "pin:2") == 1010101.0 and _sum(by_roll, "pin:1") == 10001.0, "a second fall reads roll 2, the first roll 1 (%s)" % str(_sum(by_roll, "pin:2")), failures)
	# Pin 2: toppled by a pin on roll 1, the ball's own on roll 2 (and pin 3 the other way round).
	var doors := C43._frame([C43._roll(1, [1, 3, 2], [1, 3]), C43._roll(2, [2, 3], [2], [], {"regrown": [2, 3]})])
	doors.context["direct_only"] = true
	var blocked := Rules.resolve(doors)
	var paid := func(result: Dictionary, source: String) -> Array: return result.events.filter(func(e): return e.get("source", "") == source).map(func(e): return float(e.amount))
	_expect(paid.call(blocked, "pin:2") == [0.0, 10.0] and paid.call(blocked, "pin:3") == [10.0, 0.0], "Blast Doors judges each fall by what toppled it (%s, %s)" % [str(paid.call(blocked, "pin:2")), str(paid.call(blocked, "pin:3"))], failures)
	_expect(blocked.events.any(func(e): return e.get("rule", "") == Rules.BLAST_DOORS and int(e.blocked) == 2), "and counts both blocked falls", failures)
	var wrecking := C43._frame([C43._roll(1, [1, 2], [1]), C43._roll(2, [1, 2], [2], [C43._effect("toppled_value", 50, "ball")], {"regrown": [1, 2]})])
	var toppled := Rules.resolve(wrecking)
	_expect(paid.call(toppled, "pin:1") == [10.0, 5.0] and paid.call(toppled, "pin:2") == [10.0, 10.0], "a roll's share for toppled pins is its own roll's", failures)
	var fading := _regrown_frame([1, 2], [2], [2])
	fading.context["fading"] = true
	_expect(paid.call(Rules.resolve(fading), "pin:2") == [5.0, 10.0], "Fading halves the first roll's fall, not the second's", failures)
	# A copy (P4) and the Spread's linked pin.
	var linked := Rules.resolve(_regrown_frame([1, 2, 3], [2, 3], [2, 3], [C43._effect("add_value", 1, "fallen", {"condition": {"linked_fallen": 3}})]))
	_expect(_sum(linked, "pin:2") == 2.0 and _sum(linked, "pin:1") == 1.0, "a link pays each time both fall together (%s)" % str(_sum(linked, "pin:2")), failures)
	var apart := Rules.resolve(_regrown_frame([1, 2, 3], [2], [2, 3], [C43._effect("add_value", 1, "fallen", {"condition": {"linked_fallen": 3}})]))
	_expect(_sum(apart, "pin:2") == 1.0, "and not when only one falls again", failures)
	# First and last down.
	var ends := [C43._effect("add_value", 1, "fallen", {"condition": {"first_fallen": "self"}}), C43._effect("add_value", 100, "fallen", {"condition": {"last_fallen": "self"}}),
		C43._effect("add_value", 10000, "fallen", {"condition": {"first_hit": true}})]
	var both := Rules.resolve(_regrown_frame([2, 1], [2], [2], ends))
	_expect(paid.call(both, "pin:2") == [1.0, 10000.0, 100.0, 10000.0], "a pin first down and last down is each once (%s)" % str(paid.call(both, "pin:2")), failures)
	var blast := C43._frame([C43._roll(1, [1, 2], [1], [], {"blasts": 1, "blasted": [2]}), C43._roll(2, [2], [2], [], {"regrown": [2]})], C43._pins([C43._effect("add_value", 1, "fallen", {"condition": {"felled_blast": true}}), C43._effect("add_value", 10, "fallen", {"condition": {"felled_direct": true}})]))
	_expect(paid.call(Rules.resolve(blast), "pin:2") == [1.0, 10.0], "a blast felled it once, the ball once", failures)
	blast.charms = [C43._charm("charm.a", [C43._effect("add_mult", 5, "charm", {"condition": {"all_direct": true}}), C43._effect("add_value", 1, "charm", {"per": "blasted"})])]
	var again := Rules.resolve(blast)
	_expect(_sum(again, "charm:1", "add_mult") == 0.0 and _sum(again, "charm:1") == 1.0, "a clean hit needs every fall to be the ball's", failures)
	blast.rolls = [C43._roll(1, [1, 2], [1, 2], [], {"blasts": 1}), C43._roll(2, [2], [], [], {"regrown": [2], "blasts": 1, "blasted": [2]})]
	var later := Rules.resolve(blast)
	_expect(later.ok and _sum(later, "charm:1", "add_mult") == 0.0 and _sum(later, "charm:1") == 1.0, "the second fall as much as the first", failures)
	blast.rolls = [C43._roll(1, [1, 2], [1], [], {"blasts": 1, "blasted": [2]}), C43._roll(2, [2], [], [], {"regrown": [2], "blasts": 1, "blasted": [2]})]
	_expect(_sum(Rules.resolve(blast), "charm:1") == 2.0, "a pin two blasts felled counts twice", failures)

static func _repeats(failures: Array[String]) -> void:
	var source := func(result: Dictionary, spot: int) -> Array:
		return result.events.filter(func(e): return e.get("source", "") == "pin:%d" % spot and int(e.repeat) > 0).map(func(e): return bool(e.get("regrown", false)))
	var on_two := _regrown_frame([1, 2, 3], [2], [2])
	on_two.rolls[1].effects = [C43._effect("retrigger", 1, "ball")]
	_expect(source.call(Rules.resolve(on_two), 2) == [true], "a roll 2 retrigger repeats the second fall", failures)
	var echo := _regrown_frame([1, 2, 3], [2], [2])
	echo.rolls[1].effects = [C43._effect("retrigger", 1, "ball", {"target": "first_roll"})]
	_expect(source.call(Rules.resolve(echo), 2) == [false], "one that repeats roll 1's pins repeats the first", failures)
	var last := _regrown_frame([2, 1], [2], [2])
	last.charms = [C43._charm("charm.a", [C43._effect("retrigger", 1, "charm", {"target": "last_fallen"})])]
	_expect(source.call(Rules.resolve(last), 2) == [true], "the frame's last pin down is its second fall", failures)
	last.charms = [C43._charm("charm.a", [C43._effect("retrigger", 1, "charm", {"target": "first_fallen"})])]
	_expect(source.call(Rules.resolve(last), 2) == [false], "its first pin down is the first", failures)
	# A chain pin (its fall repeats the next pin down), falling twice: 1 then 2, 1 then 3.
	var chain := _regrown_frame([1, 2], [1, 3], [1])
	chain.pins[0].effects = [C43._effect("retrigger", 1, "fallen", {"target": "next_fallen"})]
	var chained := Rules.resolve(chain)
	_expect(source.call(chained, 2) == [false] and source.call(chained, 3) == [false], "each of its falls repeats the pin down after it", failures)
	# The Echo Pin at 4 falls after 2's second fall, which reads as that fall.
	var copy := _regrown_frame([1, 2], [2, 4], [2])
	copy.pins[1].effects = [C43._effect("add_value", 5, "fallen", {"condition": {"regrown": false}}), C43._effect("add_value", 20, "fallen", REGROWN)]
	copy.pins[3].effects = [C43._effect("copy_previous", 1, "fallen")]
	_expect(_sum(Rules.resolve(copy), "pin:4") == 20.0, "an Echo Pin copies the fall just before it (%s)" % str(_sum(Rules.resolve(copy), "pin:4")), failures)
	var silent := _regrown_frame([1, 2, 3], [2], [2])
	silent.rolls[1].effects = [C43._effect("retrigger", 2, "ball")]
	silent.context["silence"] = true
	var hushed := Rules.resolve(silent)
	_expect(hushed.retriggers == 0 and hushed.events.any(func(e): return int(e.get("silenced", 0)) == 2), "Silence stops a second fall's repeats too", failures)

static func _honey(failures: Array[String]) -> void:
	var pays := [WOOD, C43._effect("add_value", 25, "fallen", HONEYED)]
	var frame := C43._frame([C43._roll(1, [1, 2, 3], [1, 2, 3]), C43._roll(2, [4, 5], [4], [C43._effect("lose_mult", 1, "ball", {"condition": {"honeyed": false}})])], C43._pins(pays))
	for spot in [4, 6]: frame.pins[spot - 1]["honey"] = 25
	frame.pins[4]["honey"] = 0
	frame.charms = [C43._charm("charm.bees", [C43._effect("add_mult", 3, "charm", {"per": "honeyed"}), C43._effect("add_value", 1000, "charm", HONEYED)])]
	var result := Rules.resolve(frame)
	_expect(_sum(result, "pin:4") == 35.0 and _sum(result, "pin:5") == 35.0 and _sum(result, "pin:1") == 10.0 and _sum(result, "pin:6") == 0.0, "a honeyed pin pays as it falls, honey that pays nothing still counts as honey, and one left standing pays nothing", failures)
	_expect(_sum(result, "charm:1", "add_mult") == 6.0 and _sum(result, "charm:1") == 1000.0, "Busy Bees counts the honeyed pins that fell", failures)
	_expect(_sum(result, "roll:2", "lose_mult") == 0.0, "a frame with honey costs Beeswax nothing", failures)
	for pin in frame.pins: pin.erase("honey")
	frame.rolls[1].effects.append(C43._effect("add_mult", 9, "ball"))
	frame.rolls[1].effects.reverse()
	_expect(_sum(Rules.resolve(frame), "roll:2", "lose_mult") == 1.0, "one without does", failures)
	# Honey that was on a pin before roll 1 is gone once it has fallen.
	var spent := _regrown_frame([1, 2], [1], [1], pays)
	spent.pins[0]["honey"] = 25
	_expect(_sum(Rules.resolve(spent), "pin:1") == 45.0, "honey pays on a first fall only (%s)" % str(_sum(Rules.resolve(spent), "pin:1")), failures)

## Ten pins standing still; `more` overrides a pin's reading.
static func _seen(more: Dictionary = {}) -> Dictionary:
	var pins := {}
	for position in range(1, 11):
		var at := Lane.spot(position)
		pins[position] = {"tilt": 0.0, "x": at.x, "y": 0.0, "f": at.y, "linear": 0.0, "angular": 0.0, "contacts": []}
		pins[position].merge(more.get(position, {}), true)
	return {"ball": {"x": 0.0, "y": 0.1, "f": 18.0, "speed": 5.0}, "pins": pins}

static func _tied(pairs: Array) -> Tracker:
	var tracker := Tracker.new(range(1, 11))
	tracker.vines = pairs
	return tracker

static func _ties(failures: Array[String]) -> void:
	var tracker := _tied([[7, 10]])
	tracker.step(_seen({7: {"contacts": ["ball"], "tilt": 5.0, "linear": 1.0}}))
	_expect(tracker.sequence.is_empty() and tracker.vines.size() == 1, "a tie holds while both stand", failures)
	tracker.step(_seen({7: {"tilt": 50.0, "linear": 1.0}}))
	_expect(tracker.sequence == [7, 10] and tracker.pulled == [[10, 7]] and tracker.vines.is_empty(), "as one falls so does the other, at any distance, and the vine snaps", failures)
	tracker._finish("settled")
	var pulled: Dictionary = tracker.knockdowns()[1]
	_expect(pulled.cause == "vine" and pulled.reason == "vine" and int(pulled.source_position) == 7 and int(pulled.chain_depth) == 2 and int(pulled.tick) == 2, "the log names the vine and the pin it was tied to (%s)" % str(pulled), failures)
	# A pin already on its way down keeps what set it moving; one the ball only brushed (honey held it) does not.
	var both := _tied([[2, 3]])
	both.step(_seen({2: {"contacts": ["ball"], "linear": 1.0}, 3: {"contacts": ["ball"], "linear": 1.0}}))
	both.step(_seen({2: {"tilt": 50.0, "linear": 1.0}, 3: {"tilt": 30.0, "linear": 1.0}}))
	_expect(both.knockdowns().map(func(k): return k.cause) == ["ball", "ball"], "a pin the ball had already set falling stays the ball's", failures)
	var brushed := _tied([[2, 3]])
	brushed.step(_seen({2: {"contacts": ["ball"], "linear": 1.0}, 3: {"contacts": ["ball"]}}))
	brushed.step(_seen({2: {"tilt": 50.0, "linear": 1.0}}))
	_expect(brushed.knockdowns().map(func(k): return k.cause) == ["ball", "vine"], "one it brushed and left standing is the vine's", failures)
	var together := _tied([[2, 3]])
	together.step(_seen({2: {"tilt": 50.0}, 3: {"tilt": 50.0}}))
	_expect(together.pulled.is_empty() and together.vines.is_empty() and together.sequence == [2, 3], "two that fall on one tick pull nothing", failures)
	var chain := _tied([[1, 4], [4, 9]])
	chain.step(_seen({1: {"tilt": 50.0, "contacts": ["ball"]}}))
	_expect(chain.sequence == [1, 4, 9], "a pulled pin pulls its own partner", failures)
	var backward := _tied([[4, 9], [1, 4]])
	backward.step(_seen({1: {"tilt": 50.0, "contacts": ["ball"]}}))
	_expect(backward.sequence == [1, 4, 9], "whichever tie came first", failures)
	var lean := _tied([[7, 10]])
	lean.step(_seen({7: {"tilt": 20.0, "contacts": ["ball"]}}))
	lean._finish("settled")
	_expect(lean.sequence == [7, 10] and lean.standing().size() == 8, "a lean at the finish pulls too", failures)
	var gutter := _tied([[7, 10]])
	gutter.gutter = true
	gutter.step(_seen({7: {"tilt": 50.0}}))
	gutter._finish("settled")
	_expect(gutter.sequence.is_empty() and gutter.voided == [7, 10], "a gutter ball voids the pull with the rest", failures)
	var blast := _tied([[7, 10]])
	blast.step(_seen())
	blast.blast(1, 0, [7])
	blast.step(_seen({7: {"tilt": 50.0}}))
	_expect(int(blast.pins[10].blast) == 1, "a vine passes a blast on", failures)
	# The frame's ties, from its actions: spent once either pin has fallen.
	var actions := [{"kind": "tangle", "item_id": "consumable.x", "roll": 1, "spots": [7.0, 10.0]}, {"kind": "keg", "position": 3}]
	_expect(Tactics.vines(actions, []) == [[7, 10]] and Tactics.vines(actions, [_report(1, [1], [2])]) == [[7, 10]] and Tactics.vines(actions, [_report(1, [10], [7])]).is_empty(), "a tie lasts the frame, until one of its pins has fallen", failures)

static func _log_contract(failures: Array[String]) -> void:
	var log: Dictionary = _report(2, [7, {"position": 10, "cause": "vine", "source": 7}], [1, 2]).knockdown_log
	log["honeyed"] = [1, 7]
	_expect(Contracts.validate("knockdown_log", log).is_empty(), "a log with a vine and honeyed pins satisfies its contract: %s" % str(Contracts.validate("knockdown_log", log)), failures)
	for wrong in [{"source_position": 0}, {"source_position": 10}, {"chain_depth": 0}]:
		var bad := log.duplicate(true)
		bad.knockdowns[1].merge(wrong, true)
		_expect(not Contracts.validate("knockdown_log", bad).is_empty(), "refused: a vine's knockdown with %s" % str(wrong), failures)

static func _lane(catalogue: Dictionary, failures: Array[String]) -> void:
	var item := func(id: String) -> Dictionary: return Builder.item(catalogue, id)
	_expect(ItemPhysics.roll_rules(item.call("ball.house"), item.call("ball_mod.test_beeswax")) == {"honey_reach": 0.5}, "Beeswax widens its roll's reach", failures)
	_expect(ItemPhysics.roll_rules(item.call("ball.house"), {}, false, item.call("consumable.test_smoker")) == {"honey_off": true}, "Smoker lifts the honey for its roll", failures)
	var rack := {"schema_version": 1, "standing": [{"position": 10, "x": Lane.spot(10).x, "f": Lane.spot(10).y}, {"position": 2, "x": Lane.spot(4).x, "f": Lane.spot(4).y}]}
	var grown: Dictionary = LaneWorld.regrow(rack, [1, 4])
	_expect(grown.standing.map(func(e): return int(e.position)) == [1, 2, 4, 10] and rack.standing.size() == 2, "regrown pins join the rack, in order", failures)
	var at := func(spot: int) -> Vector2:
		var entry: Dictionary = grown.standing.filter(func(e): return int(e.position) == spot).front()
		return Vector2(entry.x, entry.f)
	_expect(at.call(1).is_equal_approx(Lane.spot(1)) and at.call(2).distance_to(at.call(4)) >= LaneWorld.SEPARATION - 1e-6, "in their own spots, set apart from a pin that slid there", failures)

## What a pin's second fall does outside the score: it breaks or cracks once, the preview
## counts it among roll 2's pins, and the lane's cues leave its events to Nature's own.
static func _once(catalogue: Dictionary, failures: Array[String]) -> void:
	var breaks := {"op": "transform", "amount": 100, "trigger": "fallen", "scope": "run", "into": "pin.wood"}
	var cracks := {"op": "crack", "amount": 100, "trigger": "fallen", "scope": "run"}
	for effect in [breaks, cracks]:
		var frame := _regrown_frame([1, 2], [2], [2], [WOOD, effect])
		var result := Rules.resolve(frame)
		var run = Inventory.create(catalogue, range(10).map(func(_i): return "pin.test_honeycomb"), ["ball.house"], 0)
		for spot in run.rack: run.rack[spot].mod = "pin_mod.test_honey_jar"
		var changes: Array = run.apply_frame(result, frame)
		var spots: Array = run.transformed.map(func(t): return int(t.position))
		_expect(result.ok and result.future_effects.size() == 3 and spots == [1, 2], "a pin that fell twice has one %s (%s, %s)" % [effect.op, str(spots), str(changes)], failures)
	var first := _report(1, [1, 2, 3, 4, 5, 6, 7], [8, 9, 10])
	var preview := Preview.compare(first, catalogue, _loadout(), {}, {"regrown": [2]}, "ball.house", [])
	_expect(preview.standing == [2, 8, 9, 10] and int(preview.spare.get("score", 0)) == int(Preview.compare(first, catalogue, _loadout(), {}, {}, "ball.house", []).spare.get("score", 0)) + 20,
		"the preview has the regrown pin stand, and a spare fell it again (%s)" % str(preview), failures)
	for kind in ["vined", "regrown"]:
		_expect(FoundryEvents.project({}, {"phase": "linked", "kind": kind, "spot": 2, "roll": 2}, {}).is_empty(), "a %s pin is no Rivet's cue" % kind, failures)

static func _saved(failures: Array[String]) -> void:
	var lab := {"frame_number": 1, "roll_index": 2, "match_number": 1, "match_frame": 1, "total_score": 0, "launch_serial": 1, "frame_tactics": {}, "frame_mods": {}, "frame_reports": [], "pending": null,
		"frame_leave": {"honey": {4: 25, 10: 0}, "regrown": [2, 3]}}
	var back := Snapshot.normalized_lab(JSON.parse_string(JSON.stringify(lab)))
	_expect(back.frame_leave == lab.frame_leave and typeof(back.frame_leave.regrown[0]) == TYPE_INT, "honey and regrowth come back from a save as they were (%s)" % str(back.frame_leave), failures)
	lab.erase("frame_leave")
	_expect(Snapshot.normalized_lab(JSON.parse_string(JSON.stringify(lab))).frame_leave == {}, "an older save has none", failures)

static func _validation(failures: Array[String]) -> void:
	var refused := func(label: String, change: Callable) -> void:
		var frame := _regrown_frame([1, 2, 3], [2, 4], [2, 3])
		change.call(frame)
		_expect(not Rules.resolve(frame).ok, "refused: " + label, failures)
	_expect(Rules.resolve(_regrown_frame([1, 2, 3], [2, 4], [2, 3])).ok, "a regrown frame is valid", failures)
	refused.call("a pin that falls twice without growing back", func(f): f.rolls[1].regrown = [3])
	refused.call("a pin that falls twice in a frame with no regrowth", func(f): f.rolls[1].erase("regrown"))
	refused.call("a regrown pin roll 1 left standing", func(f): f.rolls[1].regrown = [2, 5])
	refused.call("one listed twice", func(f): f.rolls[1].regrown = [2, 2])
	refused.call("an empty list", func(f): f.rolls[1].fallen_positions = [4]; f.rolls[1].regrown = [])
	refused.call("regrowth before roll 1", func(f): f.rolls[0]["regrown"] = [2])
	refused.call("one pin twice in one roll", func(f): f.rolls[0].fallen_positions = [1, 2, 3, 3])
	refused.call("a vine's pin that did not fall", func(f): f.rolls[1]["vined"] = [9])
	refused.call("honey that is not a whole Value", func(f): f.pins[0]["honey"] = 2.5)
	refused.call("a honeyed condition that is not true or false", func(f): f.pins[0].effects[0]["condition"] = {"honeyed": 1})

static func _refusals(catalogue: Dictionary, failures: Array[String]) -> void:
	var refused := func(label: String, id: String, change: Callable) -> void:
		var copy := catalogue.duplicate(true)
		change.call(Builder.item(copy, id))
		_expect(not Contracts.validate("catalogue", copy).is_empty(), "refused: " + label, failures)
	refused.call("a Charm that honeys", "charm.test_busy_bees", func(i): i["honeys"] = 25)
	refused.call("a ball that grows back", "ball.test_hive", func(i): i["regrows"] = true)
	refused.call("regrows false", "pin.test_mushroom", func(i): i["regrows"] = false)
	refused.call("a ball with Beeswax's reach", "ball.test_hive", func(i): i.physics["honey_reach"] = 0.2)
	refused.call("a modification that lifts honey", "ball_mod.test_beeswax", func(i): i.physics["honey_off"] = true)
	var old := {"schema_version": 1, "items": [Builder.item(catalogue, "pin.test_honeycomb").duplicate(true)]}
	_expect(Contracts.validate("catalogue", old).any(func(e): return "catalogue v2" in e), "refused: honey in a v1 catalogue", failures)

static func _text(catalogue: Dictionary, failures: Array[String]) -> void:
	var said := {
		"pin.test_honeycomb": "honeys every pin left standing", "ball.test_hive": "Honeys every pin its first roll leaves standing", "pin.test_mushroom": "grows back before the second",
		"pin_mod.test_honey_jar": "+25 Value when down (honeyed)", "ball_mod.test_beeswax": "rees honeyed pins on any contact", "consumable.test_smoker": "oneyed pins fall like any other this roll",
		"charm.test_busy_bees": "+3 Mult per honeyed pin down", "charm.test_second_crop": "+30 Value per regrown pin down again"}
	for id in said:
		var text := ScoreLog.item_text(Builder.item(catalogue, id))
		_expect(said[id] in text, "%s says its rule (%s)" % [id, text], failures)
		_expect(text.left(1) == text.left(1).to_upper(), "%s starts with a capital" % id, failures)
	var built := Builder.build(_loadout({2: "pin.test_mushroom"}), catalogue, [_report(1, [1, 2, 3, 4, 5, 6, 7], [8, 9, 10]), _report(2, [2, 8, {"position": 10, "cause": "vine", "source": 8}], [9])], {}, {"honey": {8: 25}, "regrown": [2]})
	var lines: Array = ScoreLog.steps(Rules.resolve(built.frame), built.frame, {"pin.wood": "Wood Pin", "pin.test_mushroom": "Mushroom Pin"}, built.owners).map(func(s): return String(s.text))
	for wanted in ["Regrowth: Pin 2 stands up again before the second roll", "Vine: Pin 10 falls too, tied to a pin that fell", "Pin 8 Honey +25 Value (honeyed)", "Pin 2 Mushroom Pin +20 Value (grew back)"]:
		_expect(wanted in lines, "the log says \"%s\" (%s)" % [wanted, str(lines)], failures)
	var wood := _regrown_frame([1, 2], [2], [2])
	lines = ScoreLog.steps(Rules.resolve(wood), wood, {}, {}).map(func(st): return String(st.text))
	_expect(lines.filter(func(l): return l.begins_with("Pin 2 ")).size() == 2 and lines.filter(func(l): return l.begins_with("Pin 2 ") and l.ends_with("(grew back)")).size() == 1, "and any pin's second fall (%s)" % str(lines), failures)
