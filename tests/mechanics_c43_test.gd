extends RefCounted
## E18-C43 (W20-6, Foundry's physics primitives; docs/handoffs/E18-C43.md): mass, blasts
## and splitting as the rules and the catalogue see them, on fixture items, before any
## item uses them. physics_test (`_blasting`, `_foundry_mass`) rolls them on a real lane.
## - Profiles: a ball's speed, rack-following mass, first-contact blast and split; a pin's
##   blast when it falls; a pin modification's weight; a ball modification's blast beside
##   the gutter; a Charm's chain blast (once a frame).
## - The tracker (synthetic ticks): a blast's pins, their lineage, a gutter ball's blast
##   pinfall and a split ball's two halves.
## - The knockdown log: cause "blast", each pin's blast, the roll's blasts, its mass and
##   split; a gutter ball keeps only what a blast felled.
## - FrameBuilder: roll `mass`, `blasted`, `blasts` and `gutter`; pin `mass`.
## - FrameRules: per `blasted`, `blasts`, `mass_above`, `mass_below`, `heavy_pins`,
##   `light_pins`, `heavy_direct`; conditions `felled_blast`, `heavy_ball`, `heavy_pin`,
##   `gutter`; a Mult loss per count.
const ContentSet = preload("res://src/rules/content_set.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const ScoringTest = preload("res://tests/scoring_test.gd")
const SimTest = preload("res://tests/simulation_test.gd")
const Tracker = preload("res://src/simulation/knockdown_tracker.gd")
const WOOD := {"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const BURST := {"radius": 0.35, "impulse": 0.9}
const RUST := "boss_rule.rust"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue := _catalogue_with_fixtures()
	_expect(Contracts.validate("catalogue", catalogue).is_empty(), "every new primitive on its fixture item satisfies the catalogue contract: %s" % str(Contracts.validate("catalogue", catalogue)), failures)
	_profiles(catalogue, failures)
	_log_contract(failures)
	_builder(catalogue, failures)
	_blast_scoring(failures)
	_mass_scoring(failures)
	_gutter(failures)
	_tracker(failures)
	_validation(failures)
	_catalogue_refusals(catalogue, failures)
	_text(catalogue, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c43: " + label)

static func _effect(op: String, amount: float, trigger: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"op": op, "amount": amount, "trigger": trigger, "scope": "frame"}
	out.merge(extra)
	return out

static func _pins(effects: Array = [WOOD], masses: Dictionary = {}) -> Array:
	var pins: Array = []
	for position in range(1, 11):
		pins.append({"position": position, "item_id": "pin.wood", "effects": effects.duplicate(true)})
		if masses.has(position):
			pins[-1]["mass"] = masses[position]
	return pins

## A roll: `fallen` in knockdown order; `direct` the ball's own; `extra` its new keys.
static func _roll(index: int, fallen: Array, direct: Array = [], effects: Array = [], extra: Dictionary = {}) -> Dictionary:
	var sorted := fallen.duplicate()
	sorted.sort()
	var out := {"roll_index": index, "ball_id": "ball.house", "fallen_positions": sorted, "accuracy": "miss", "effects": effects.duplicate(true),
		"first_direct": direct[0] if not direct.is_empty() else 0, "last_fallen": fallen[-1] if not fallen.is_empty() else 0,
		"first_fallen": fallen[0] if not fallen.is_empty() else 0, "curved": false, "order": fallen.duplicate(), "direct": direct.duplicate()}
	out.merge(extra, true)
	return out

static func _frame(rolls: Array, pins: Array = _pins(), charms: Array = []) -> Dictionary:
	return {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": charms, "context": {"match_frame": 1, "strike_streak": 0}}

static func _charm(id: String, effects: Array) -> Dictionary:
	return {"item_id": id, "effects": effects, "growth": 0}

## The slice catalogue with one fixture item for each new primitive (test ids, never sold).
static func _catalogue_with_fixtures() -> Dictionary:
	var base: Dictionary = ContentSet.load_set("slice").catalogue.duplicate(true)
	var pick := func(category: String, id: String, effects: Array = [], physics: Dictionary = {}) -> Dictionary:
		var item: Dictionary = base.items.filter(func(i): return i.category == category and i.id != "pin.wood" and i.id != "ball.house").front().duplicate(true)
		item.id = id
		item.name = id.get_slice(".", 1).capitalize()
		for key in ["physics", "reach", "resists", "mends"]:
			item.erase(key)
		item.incompatibilities = []
		item.effects = effects
		if not physics.is_empty():
			item["physics"] = physics
		return item
	var out := base.duplicate(true)
	out.items.append_array([
		pick.call("ball", "ball.test_spark", [], {"contact_burst": BURST}),
		pick.call("ball", "ball.test_splitter", [], {"split": {"at": 4.572, "mass": 0.55, "angle": 1.0}}),
		pick.call("ball", "ball.test_counterweight", [], {"rack_mass": {"per_heavy": 0.05, "all_wood": 0.9}}),
		pick.call("ball", "ball.test_cannonball", [_effect("multiply_mult", 1.5, "ball", {"condition": {"category": ["strike"]}})], {"mass_scale": 2.0, "speed_scale": 0.85}),
		pick.call("pin", "pin.test_fuse", [_effect("add_value", 10, "fallen")], {"burst": {"radius": 0.3, "impulse": 0.6}}),
		pick.call("pin", "pin.test_crucible", [_effect("add_value", 15, "fallen", {"per": "blasted"})]),
		pick.call("pin", "pin.test_heavy", [_effect("add_value", 25, "fallen")], {"mass_scale": 1.4}),
		pick.call("pin_mod", "pin_mod.test_lead_weight", [_effect("add_value", 15, "fallen")], {"mass_scale": 1.3}),
		pick.call("pin_mod", "pin_mod.test_heat_sink", [_effect("add_value", 20, "fallen", {"condition": {"felled_blast": true}})]),
		pick.call("ball_mod", "ball_mod.test_lead_core", [], {"mass_scale": 1.2, "spin_response": 0.85}),
		pick.call("ball_mod", "ball_mod.test_shrapnel", [_effect("lose_mult", 1, "ball", {"condition": {"gutter": false}})], {"gutter_burst": BURST}),
		pick.call("charm", "charm.test_blast_radius", [_effect("add_value", 15, "charm", {"per": "blasted"})]),
		pick.call("charm", "charm.test_dead_weight", [_effect("add_mult", 1, "charm", {"per": "heavy_pins"}), _effect("lose_mult", 1, "charm", {"per": "light_pins"})]),
		pick.call("charm", "charm.test_molten_core", [_effect("multiply_mult", 2, "charm", {"condition": {"category": ["strike"], "heavy_ball": true}}),
			_effect("multiply_mult", 0.5, "charm", {"condition": {"category": ["strike"], "heavy_ball": false}})]),
		pick.call("charm", "charm.test_momentum", [_effect("add_value", 40, "charm", {"per": "mass_above"})]),
		pick.call("charm", "charm.test_featherweight", [_effect("add_mult", 1, "charm", {"per": "mass_below"})]),
		pick.call("charm", "charm.test_heavy_duty", [_effect("add_value", 15, "charm", {"per": "heavy_direct"})]),
		pick.call("charm", "charm.test_chain", [], {"chain_blast": {"radius": 0.35, "impulse": 0.9, "min": 3}}),
		pick.call("charm", "charm.test_powder", [_effect("add_mult", 1, "charm", {"per": "blasts", "per_max": 10})]),
	])
	return out

static func _profiles(catalogue: Dictionary, failures: Array[String]) -> void:
	var item := func(id: String) -> Dictionary: return Builder.item(catalogue, id)
	_expect(ItemPhysics.ball(item.call("ball.house")) == ItemPhysics.BALL_DEFAULT and ItemPhysics.pin(item.call("pin.wood")) == ItemPhysics.PIN_DEFAULT,
		"the House Ball and a Wood pin keep their profiles exactly", failures)
	_expect(ItemPhysics.ball(item.call("ball.test_spark")).contact_burst == BURST and ItemPhysics.ball(item.call("ball.test_splitter")).split.angle == 1.0
		and ItemPhysics.ball(item.call("ball.test_counterweight")).rack_mass.all_wood == 0.9 and ItemPhysics.ball(item.call("ball.test_cannonball")).speed_scale == 0.85,
		"a ball's blast, split, rack-following mass and speed reach its profile", failures)
	_expect(ItemPhysics.pin(item.call("pin.test_fuse")).burst == {"radius": 0.3, "impulse": 0.6} and not ItemPhysics.pin(item.call("pin.wood")).has("burst"), "a Fuse Pin's blast reaches its profile", failures)
	_expect(is_equal_approx(float(ItemPhysics.pin(item.call("pin.wood"), item.call("pin_mod.test_lead_weight")).mass_scale), 1.3)
		and is_equal_approx(float(ItemPhysics.pin(item.call("pin.test_heavy"), item.call("pin_mod.test_lead_weight")).mass_scale), 1.82)
		and ItemPhysics.pin(item.call("pin.wood"), item.call("pin_mod.test_heat_sink")) == ItemPhysics.PIN_DEFAULT,
		"a pin modification's weight multiplies the pin's own (1.3, 1.4 × 1.3); one without weighs nothing", failures)
	var table := ItemPhysics.profiles(catalogue, {1: "pin.wood", 2: "pin.test_heavy", 3: "pin.wood"}, {1: "pin_mod.test_lead_weight", 3: "pin_mod.test_heat_sink"})
	var bare := ItemPhysics.profiles(catalogue, {1: "pin.wood", 2: "pin.test_heavy"})
	_expect(is_equal_approx(float(table.pins[1].mass_scale), 1.3) and is_equal_approx(float(table.pins[2].mass_scale), 1.4) and float(table.pins[3].mass_scale) == 1.0 and float(bare.pins[1].mass_scale) == 1.0,
		"profiles weigh each pin with the modification on its spot, and only then", failures)
	_expect(ItemPhysics.roll_rules(item.call("ball.house"), item.call("ball_mod.test_lead_core")) == {"spin_scale": 0.85, "mass_scale": 1.2}, "Lead Core: mass ×1.2 and hook ×0.85 for its ball's roll", failures)
	_expect(ItemPhysics.roll_rules(item.call("ball.house"), item.call("ball_mod.test_shrapnel")) == {"gutter_burst": BURST} and ItemPhysics.roll_rules(item.call("ball.test_spark")).is_empty(),
		"the Shrapnel Coat brings its blast to its ball's roll; a ball's own blast stays in its profile", failures)
	_expect(ItemPhysics.charm_rules([item.call("charm.test_blast_radius"), item.call("charm.test_chain")]) == {"chain_blast": {"radius": 0.35, "impulse": 0.9, "min": 3}}
		and ItemPhysics.charm_rules([item.call("charm.test_chain")], true).is_empty() and ItemPhysics.charm_rules([item.call("charm.test_blast_radius")]).is_empty(),
		"Chain Reaction's blast comes from its Charm, once a frame", failures)

## knockdowns: [[position, cause, source, blast], ...] (blast 0: none).
static func _entries(entries: Array) -> Array:
	var out: Array = []
	for i in entries.size():
		var e: Array = entries[i]
		var cause: String = e[1]
		out.append({"position": e[0], "sequence": i + 1, "tick": 100 + i, "cause": cause, "source_position": e[2] if e.size() > 2 else 0,
			"chain_depth": 1 if cause in ["ball", "blast"] else 2, "reason": "tilt"})
		if e.size() > 3 and int(e[3]) > 0:
			out[-1]["blast"] = int(e[3])
	return out

## A report whose log has blasts: entries as _entries, `blasts` the roll's, `log` more keys.
static func _report(roll_index: int, entries: Array, racked: Array, blasts: Array = [], log: Dictionary = {}) -> Dictionary:
	var fallen: Array = entries.map(func(e): return int(e[0]))
	var report := ScoringTest.report(roll_index, fallen, racked)
	report.knockdown_log.knockdowns = _entries(entries)
	if not blasts.is_empty():
		report.knockdown_log["blasts"] = blasts
	report.knockdown_log.merge(log, true)
	return report

static func _log_contract(failures: Array[String]) -> void:
	var spark := {"kind": "contact", "source_position": 3, "moved": [2, 5, 6]}
	var good: Dictionary = _report(1, [[3, "ball"], [2, "blast", 3, 1], [5, "blast", 3, 1], [8, "pin", 5, 1], [9, "pin", 3]], ALL, [spark], {"mass": 1.2}).knockdown_log
	_expect(Contracts.validate("knockdown_log", good).is_empty(), "a blast's log passes the contract: %s" % str(Contracts.validate("knockdown_log", good)), failures)
	var shrapnel: Dictionary = _report(1, [[10, "blast", 0, 1], [9, "pin", 10, 1]], ALL, [{"kind": "gutter", "source_position": 0, "moved": [6, 10]}], {"gutter": true}).knockdown_log
	_expect(Contracts.validate("knockdown_log", shrapnel).is_empty(), "a gutter ball may credit what its blast felled: %s" % str(Contracts.validate("knockdown_log", shrapnel)), failures)
	var wrong := {
		"a blast knockdown at depth 2": func(l): l.knockdowns[1].chain_depth = 2,
		"a blast knockdown without its blast": func(l): l.knockdowns[1].erase("blast"),
		"a blast knockdown that is its own source": func(l): l.knockdowns[1].source_position = 2,
		"a pin naming a blast the roll did not have": func(l): l.knockdowns[1].blast = 2,
		"a blast that moves its own pin": func(l): l.blasts[0].moved = [3, 5],
		"a pin's blast with no pin": func(l): l.blasts[0].source_position = 0,
		"an unknown kind of blast": func(l): l.blasts[0].kind = "boom",
		"a mass of 0": func(l): l.mass = 0.0,
		"a split that is not a boolean": func(l): l["split"] = 1,
		"a gutter ball crediting the ball's pin": func(l): l.gutter = true,
	}
	for label in wrong:
		var log: Dictionary = good.duplicate(true)
		wrong[label].call(log)
		_expect(not Contracts.validate("knockdown_log", log).is_empty(), "the log contract refuses " + label, failures)
	var aside: Dictionary = shrapnel.duplicate(true)
	aside.blasts[0].source_position = 6
	aside.blasts[0].moved = [10]
	_expect(not Contracts.validate("knockdown_log", aside).is_empty(), "the log contract refuses a blast beside the gutter with a centre pin", failures)

static func _loadout(pins: Dictionary = {}, mods: Dictionary = {}) -> Dictionary:
	var rack := {}
	for position in ALL:
		rack[position] = pins.get(position, "pin.wood")
	return {"pins": rack, "charms": [], "pin_mods": mods}

static func _builder(catalogue: Dictionary, failures: Array[String]) -> void:
	var spark := {"kind": "contact", "source_position": 3, "moved": [2, 5, 6]}
	var report := _report(1, [[3, "ball"], [2, "blast", 3, 1], [5, "blast", 3, 1], [8, "pin", 5, 1], [9, "pin", 3]], ALL, [spark], {"mass": 1.2})
	var built := Builder.build(_loadout({2: "pin.test_heavy"}, {1: "pin_mod.test_lead_weight"}), catalogue, [report, _report(2, [[1, "ball"]], [1, 4, 6, 7, 10])])
	var roll: Dictionary = built.frame.rolls[0] if built.ok else {}
	_expect(built.ok and roll.get("blasted") == [2, 5, 8] and roll.get("blasts") == 1 and is_equal_approx(float(roll.get("mass", 0.0)), 1.2) and roll.get("direct") == [3],
		"FrameBuilder: the pins blasts felled in order (8 through the pin it moved), one blast, the thrown mass (%s)" % str(roll if built.ok else built.errors), failures)
	var second: Dictionary = built.frame.rolls[1] if built.ok else {}
	_expect(built.ok and not second.has("blasted") and not second.has("blasts") and not second.has("mass") and not second.has("gutter"), "a roll with no blast, a standard ball and on the lane adds none of the keys", failures)
	var pins: Array = built.frame.pins if built.ok else []
	_expect(built.ok and is_equal_approx(float(pins[0].get("mass", 0.0)), 1.3) and is_equal_approx(float(pins[1].get("mass", 0.0)), 1.4) and not pins[2].has("mass"),
		"FrameBuilder: a pin's mass against Wood's, its material's and its modification's; Wood adds none", failures)
	var rusted := RivalRules.frame_loadout([RUST], _loadout({2: "pin.test_heavy"}, {1: "pin_mod.test_lead_weight"}), func(id): return Builder.item(catalogue, id))
	var off := Builder.build(rusted, catalogue, [report, _report(2, [[1, "ball"]], [1, 4, 6, 7, 10])])
	_expect(off.ok and not off.frame.pins[0].has("mass") and is_equal_approx(float(off.frame.pins[1].get("mass", 0.0)), 1.4), "under Rust the modification weighs nothing; the pin keeps its own", failures)
	var gutter := _report(1, [[10, "blast", 0, 1], [9, "pin", 10, 1]], ALL, [{"kind": "gutter", "source_position": 0, "moved": [6, 10]}], {"gutter": true})
	var guttered := Builder.build(_loadout(), catalogue, [gutter, _report(2, [], [1, 2, 3, 4, 5, 6, 7, 8])])
	_expect(guttered.ok and guttered.frame.rolls[0].get("gutter") == true and guttered.frame.rolls[0].get("blasted") == [10, 9] and guttered.frame.rolls[0].fallen_positions == [10, 9],
		"FrameBuilder: a gutter ball's roll says so and keeps what its blast felled (%s)" % str(guttered.get("frame", {}).get("rolls", [{}])[0] if guttered.ok else guttered.errors), failures)
	_expect(Builder.blasted({"knockdowns": _entries([[3, "ball"], [2, "blast", 3, 1], [5, "blast", 3, 1]])}, [3, 5]) == [5], "only pins the result counts are a blast's", failures)

static func _blast_scoring(failures: Array[String]) -> void:
	var blasted := {"blasted": [2, 5, 8], "blasts": 1}
	var radius := [_charm("charm.test_blast_radius", [_effect("add_value", 15, "charm", {"per": "blasted"})])]
	var result := Rules.resolve(_frame([_roll(1, [3, 2, 5, 8, 9], [3], [], blasted), _roll(2, [], [])], _pins(), radius))
	var by_charm: Array = result.get("events", []).filter(func(e): return e.phase == "charm" and e.get("per", "") == "blasted")
	_expect(result.ok and by_charm.size() == 1 and int(by_charm[0].count) == 3 and float(by_charm[0].amount) == 45.0, "Blast Radius: +15 for each of the three pins blasts felled (%s)" % str(by_charm), failures)
	var crucible := _pins()
	crucible[8].effects = [WOOD, _effect("add_value", 15, "fallen", {"per": "blasted"})]
	var paid := Rules.resolve(_frame([_roll(1, [3, 2, 5, 8, 9], [3], [], blasted), _roll(2, [], [])], crucible))
	var unpaid := Rules.resolve(_frame([_roll(1, [3, 2, 5, 8, 9], [3, 2, 5, 8, 9]), _roll(2, [], [])], crucible))
	_expect(paid.ok and paid.pin_value == 50.0 + 45.0 and unpaid.ok and unpaid.pin_value == 50.0, "Crucible Pin: +15 per blast-felled pin when it falls; a frame with no blast pays nothing (%s, %s)" % [paid.get("pin_value"), unpaid.get("pin_value")], failures)
	var sink := _pins()
	for i in [1, 8]:
		sink[i].effects = [WOOD, _effect("add_value", 20, "fallen", {"condition": {"felled_blast": true}})]
	var sunk := Rules.resolve(_frame([_roll(1, [3, 2, 5, 8, 9], [3], [], blasted), _roll(2, [], [])], sink))
	_expect(sunk.ok and sunk.pin_value == 50.0 + 20.0, "Heat Sink: +20 on pin 2, which a blast felled, nothing on pin 9 (%s)" % str(sunk.get("pin_value")), failures)
	var own := [_effect("add_value", 5, "ball", {"per": "blasted"}), _effect("add_mult", 1, "ball", {"per": "blasts"})]
	var counts := [_charm("charm.test_c", [_effect("add_mult", 1, "charm", {"per": "blasted"})]), _charm("charm.test_p", [_effect("add_mult", 1, "charm", {"per": "blasts", "per_max": 10})])]
	var two := Rules.resolve(_frame([_roll(1, [1, 2], [1], [], {"blasted": [2], "blasts": 1}), _roll(2, [6, 7, 10], [10], own, {"blasted": [6, 7], "blasts": 2})], _pins(), counts))
	var roll_events: Array = two.get("events", []).filter(func(e): return e.phase == "ball")
	var charm_events: Array = two.get("events", []).filter(func(e): return e.phase == "charm")
	_expect(two.ok and roll_events.any(func(e): return e.per == "blasted" and int(e.count) == 2 and float(e.amount) == 10.0) and roll_events.any(func(e): return e.per == "blasts" and int(e.count) == 2),
		"on a roll's own effects, per blasted and blasts count that roll's (2 pins, 2 blasts)", failures)
	_expect(two.ok and charm_events.any(func(e): return e.per == "blasted" and int(e.count) == 3) and charm_events.any(func(e): return e.per == "blasts" and int(e.count) == 3),
		"elsewhere they count the frame's (3 pins, 3 blasts)", failures)

static func _mass_scoring(failures: Array[String]) -> void:
	var momentum := [_charm("charm.test_momentum", [_effect("add_value", 40, "charm", {"per": "mass_above"})])]
	var paid := func(mass: float) -> float:
		var r := Rules.resolve(_frame([_roll(1, [1, 2], [1], [], {"mass": mass} if mass != 1.0 else {}), _roll(2, [], [])], _pins(), momentum))
		return float(r.get("events", []).filter(func(e): return e.phase == "charm").reduce(func(a, e): return a + float(e.amount), 0.0)) if r.ok else -1.0
	_expect(paid.call(1.2) == 80.0 and paid.call(1.15) == 40.0 and paid.call(2.0) == 400.0 and paid.call(1.0) == 0.0 and paid.call(0.9) == 0.0,
		"Momentum: +40 for each whole 0.1× above standard (1.2: 80, 1.15: 40, 2.0: 400; nothing at or below standard) (%s %s %s %s %s)" % [paid.call(1.2), paid.call(1.15), paid.call(2.0), paid.call(1.0), paid.call(0.9)], failures)
	var light := [_charm("charm.test_featherweight", [_effect("add_mult", 1, "charm", {"per": "mass_below"})])]
	var below := func(mass: float) -> float: return float(Rules.resolve(_frame([_roll(1, [1, 2], [1], [], {"mass": mass}), _roll(2, [], [])], _pins(), light)).get("mult", -1.0))
	_expect(below.call(0.9) == 2.0 and below.call(0.8) == 3.0 and below.call(1.2) == 1.0, "per mass_below: 0.9 is one tenth, 0.8 two, a heavy ball none", failures)
	var own := Rules.resolve(_frame([_roll(1, [1, 2], [1]), _roll(2, [3, 4], [3], [_effect("add_value", 10, "ball", {"per": "mass_above"})], {"mass": 1.3})], _pins(), momentum))
	var own_events: Array = own.get("events", []).filter(func(e): return e.get("per", "") == "mass_above")
	_expect(own.ok and own_events.size() == 1 and own_events[0].phase == "ball" and float(own_events[0].amount) == 30.0,
		"on a roll's own effects its own ball's mass (roll 2's 1.3: +30); elsewhere the first roll's (a standard ball: nothing)", failures)
	var molten := [_charm("charm.test_molten_core", [_effect("multiply_mult", 2, "charm", {"condition": {"category": ["strike"], "heavy_ball": true}}),
		_effect("multiply_mult", 0.5, "charm", {"condition": {"category": ["strike"], "heavy_ball": false}})])]
	var base_strike := Rules.resolve(_frame([_roll(1, ALL, ALL)], _pins(), [_charm("charm.test_m", [_effect("add_mult", 3, "charm")])]))
	var heavy_strike := Rules.resolve(_frame([_roll(1, ALL, ALL, [], {"mass": 1.3})], _pins(), [_charm("charm.test_m", [_effect("add_mult", 3, "charm")])] + molten))
	var plain_strike := Rules.resolve(_frame([_roll(1, ALL, ALL)], _pins(), [_charm("charm.test_m", [_effect("add_mult", 3, "charm")])] + molten))
	var open := Rules.resolve(_frame([_roll(1, [1], [1], [], {"mass": 1.3}), _roll(2, [2], [2])], _pins(), [_charm("charm.test_m", [_effect("add_mult", 3, "charm")])] + molten))
	_expect(heavy_strike.mult == base_strike.mult * 2.0 and plain_strike.mult == base_strike.mult * 0.5 and open.mult == 4.0,
		"Molten Core: ×2 on a heavy ball's strike, ×0.5 on any other strike, nothing on an open frame (%s, %s against %s; %s)" % [heavy_strike.mult, plain_strike.mult, base_strike.mult, open.mult], failures)
	var dead := [_charm("charm.test_dead_weight", [_effect("add_mult", 1, "charm", {"per": "heavy_pins"}), _effect("lose_mult", 1, "charm", {"per": "light_pins"})])]
	var mixed := Rules.resolve(_frame([_roll(1, [1], [1]), _roll(2, [], [])], _pins([WOOD], {2: 1.4, 4: 1.3, 7: 0.8}), [_charm("charm.test_m", [_effect("add_mult", 3, "charm")])] + dead))
	var all_light := Rules.resolve(_frame([_roll(1, [1], [1]), _roll(2, [], [])], _pins([WOOD], {2: 0.8, 4: 0.8, 7: 0.8, 9: 0.8, 10: 0.8}), dead))
	_expect(mixed.ok and mixed.mult == 4.0 + 2.0 - 1.0 and all_light.ok and all_light.mult == 1.0,
		"Dead Weight: +1 per heavy pin on the rack (standing or not), −1 per light one, never below 1 (%s, %s)" % [mixed.get("mult"), all_light.get("mult")], failures)
	var duty := [_charm("charm.test_heavy_duty", [_effect("add_value", 15, "charm", {"per": "heavy_direct"})])]
	var masses := {1: 1.4, 5: 1.4, 6: 1.4}
	var heavy := Rules.resolve(_frame([_roll(1, [1, 3, 5, 6, 2], [1, 3, 5], [], {"mass": 1.3}), _roll(2, [], [])], _pins([WOOD], masses), duty))
	var light_ball := Rules.resolve(_frame([_roll(1, [1, 3, 5, 6, 2], [1, 3, 5], [], {"mass": 0.9}), _roll(2, [], [])], _pins([WOOD], masses), duty))
	var duty_events: Array = heavy.get("events", []).filter(func(e): return e.get("per", "") == "heavy_direct")
	_expect(heavy.ok and duty_events.size() == 1 and int(duty_events[0].count) == 2 and not light_ball.events.any(func(e): return e.get("per", "") == "heavy_direct"),
		"Heavy Duty: +15 for each heavy pin a heavy ball knocked down itself (1 and 5; 6 was toppled); nothing for a light ball", failures)
	var own_pin := _pins([WOOD, _effect("add_value", 10, "fallen", {"condition": {"heavy_pin": true}})], {1: 1.4})
	var weighed := Rules.resolve(_frame([_roll(1, [1, 2], [1, 2]), _roll(2, [], [])], own_pin))
	_expect(weighed.ok and weighed.pin_value == 20.0 + 10.0, "heavy_pin: only the heavy pin's own effect holds (%s)" % str(weighed.get("pin_value")), failures)

static func _gutter(failures: Array[String]) -> void:
	var coat := [_effect("add_mult", 2, "ball", {"condition": {"gutter": true}})]
	var dropped := Rules.resolve(_frame([_roll(1, [], [], coat, {"gutter": true}), _roll(2, [1], [1])]))
	var stayed := Rules.resolve(_frame([_roll(1, [2], [2], coat), _roll(2, [1], [1])]))
	var watch := [_charm("charm.test_g", [_effect("add_mult", 1, "charm", {"condition": {"gutter": true}})])]
	var any := Rules.resolve(_frame([_roll(1, [2], [2]), _roll(2, [], [], [], {"gutter": true})], _pins(), watch))
	_expect(dropped.ok and dropped.mult == 3.0 and stayed.ok and stayed.mult == 1.0 and any.ok and any.mult == 2.0,
		"gutter: on a roll's own effects that roll dropped into a gutter; elsewhere any roll (%s, %s, %s)" % [dropped.get("mult"), stayed.get("mult"), any.get("mult")], failures)

static func _validation(failures: Array[String]) -> void:
	var good := _frame([_roll(1, [3, 2, 5], [3], [], {"blasted": [2, 5], "blasts": 1, "mass": 1.2, "gutter": false}), _roll(2, [], [])], _pins([WOOD], {1: 1.3}))
	_expect(Rules.validate(good).is_empty(), "the frame with the new keys validates: %s" % str(Rules.validate(good)), failures)
	var wrong := {
		"a roll mass of 0": func(f): f.rolls[0].mass = 0.0,
		"a roll mass as a word": func(f): f.rolls[0].mass = "heavy",
		"blasts 0": func(f): f.rolls[0].blasts = 0,
		"blasts 11": func(f): f.rolls[0].blasts = 11,
		"blasted pins without the roll's blasts": func(f): f.rolls[0].erase("blasts"),
		"a blasted pin that did not fall": func(f): f.rolls[0].blasted = [2, 9],
		"gutter as a number": func(f): f.rolls[0].gutter = 1,
		"a pin mass of 0.05": func(f): f.pins[0].mass = 0.05,
		"felled_blast on a Charm": func(f): f.charms.append(_charm("charm.test_f", [_effect("add_mult", 1, "charm", {"condition": {"felled_blast": true}})])),
		"felled_blast on a standing effect": func(f): f.pins[0].effects = [_effect("add_value", 1, "standing", {"condition": {"felled_blast": true}})],
		"heavy_pin on a Charm": func(f): f.charms.append(_charm("charm.test_h", [_effect("add_mult", 1, "charm", {"condition": {"heavy_pin": true}})])),
		"heavy_ball as a number": func(f): f.charms.append(_charm("charm.test_b", [_effect("add_mult", 1, "charm", {"condition": {"heavy_ball": 1}})])),
		"a multiplier per count": func(f): f.charms.append(_charm("charm.test_x", [_effect("multiply_mult", 2, "charm", {"per": "heavy_pins"})])),
		"mass_above with a suffix": func(f): f.charms.append(_charm("charm.test_s", [_effect("add_mult", 1, "charm", {"per": "mass_above:2"})])),
	}
	for label in wrong:
		var f := good.duplicate(true)
		wrong[label].call(f)
		_expect(not Rules.validate(f).is_empty(), "the frame contract refuses " + label, failures)

static func _catalogue_refusals(catalogue: Dictionary, failures: Array[String]) -> void:
	var find := func(c: Dictionary, id: String) -> Dictionary: return c.items.filter(func(i): return i.id == id).front()
	var wrong := {
		"a first-contact blast on a pin": func(c): find.call(c, "pin.test_heavy").physics["contact_burst"] = BURST,
		"a falling blast on a ball": func(c): find.call(c, "ball.test_spark").physics["burst"] = BURST,
		"a gutter blast on a ball": func(c): find.call(c, "ball.test_spark").physics["gutter_burst"] = BURST,
		"a chain blast on a ball": func(c): find.call(c, "ball.test_spark").physics["chain_blast"] = {"radius": 0.3, "impulse": 0.6, "min": 3},
		"a split on a modification": func(c): find.call(c, "ball_mod.test_lead_core").physics["split"] = {"at": 4.572, "mass": 0.55, "angle": 1.0},
		"a rack-following mass on a pin": func(c): find.call(c, "pin.test_heavy").physics["rack_mass"] = {"per_heavy": 0.05, "all_wood": 0.9},
		"a speed on a pin": func(c): find.call(c, "pin.test_heavy").physics["speed_scale"] = 0.9,
		"a pin modification that bounces": func(c): find.call(c, "pin_mod.test_lead_weight").physics["bounce"] = 0.3,
		"a Charm's chain blast with an auto hook": func(c): find.call(c, "charm.test_chain").physics["auto_hook"] = 0.5,
		"a blast of radius 0": func(c): find.call(c, "ball.test_spark").physics.contact_burst = {"radius": 0.0, "impulse": 0.9},
		"a chain after one pin": func(c): find.call(c, "charm.test_chain").physics.chain_blast = {"radius": 0.35, "impulse": 0.9, "min": 1},
		"a half heavier than the ball": func(c): find.call(c, "ball.test_splitter").physics.split = {"at": 4.572, "mass": 1.5, "angle": 1.0},
		"felled_blast on a Charm": func(c): find.call(c, "charm.test_blast_radius").effects = [_effect("add_value", 15, "charm", {"condition": {"felled_blast": true}})],
		"heavy_pin on a ball": func(c): find.call(c, "ball.test_cannonball").effects = [_effect("add_value", 1, "ball", {"condition": {"heavy_pin": true}})],
		"a multiplier per heavy pin": func(c): find.call(c, "charm.test_dead_weight").effects = [_effect("multiply_mult", 2, "charm", {"per": "heavy_pins"})],
	}
	for label in wrong:
		var c := catalogue.duplicate(true)
		wrong[label].call(c)
		_expect(not Contracts.validate("catalogue", c).is_empty(), "the catalogue contract refuses " + label, failures)
	var v1 := {"schema_version": 1, "items": [find.call(catalogue, "pin_mod.test_lead_weight").duplicate(true)]}
	v1.items[0].effects = []
	_expect(Contracts.validate("catalogue", v1).any(func(e): return e.contains("need catalogue v2")), "a v1 catalogue cannot weigh a modification", failures)

static func _text(catalogue: Dictionary, failures: Array[String]) -> void:
	var said := func(id: String) -> String: return ScoreLog.item_text(Builder.item(catalogue, id))
	var expected := {
		"ball.test_spark": "Bursts the pins around the first pin it hits",
		"ball.test_splitter": "Splits in two at 15 ft, each half ×0.55 mass",
		"ball.test_counterweight": "Mass +5% for each standing pin heavier than Wood, ×0.9 on a rack of nothing but Wood",
		"ball.test_cannonball": "×1.50 Mult (strike) · Mass ×2.0 · Rolls slower (speed ×0.85)",
		"pin.test_fuse": "+10 Value when down · Bursts the pins beside it when it falls, once a frame",
		"pin.test_crucible": "+15 Value per pin a blast knocks down when down",
		"pin_mod.test_lead_weight": "+15 Value when down · Mass ×1.3",
		"pin_mod.test_heat_sink": "+20 Value when down (knocked down by a blast)",
		"ball_mod.test_lead_core": "Hook ×0.85 · Mass ×1.2",
		"ball_mod.test_shrapnel": "−1 Mult (stayed on the lane), never below 1 · When its ball drops into a gutter, it bursts at the gutter's edge beside the nearest pins",
		"charm.test_blast_radius": "+15 Value per pin a blast knocks down",
		"charm.test_dead_weight": "+1 Mult per pin heavier than Wood on the rack · −1 Mult per pin lighter than Wood on the rack, never below 1",
		"charm.test_molten_core": "×2 Mult (strike, thrown with a heavy ball) · ×0.50 Mult (strike, not thrown with a heavy ball)",
		"charm.test_momentum": "+40 Value per 0.1× of the ball's mass above standard",
		"charm.test_featherweight": "+1 Mult per 0.1× of the ball's mass below standard",
		"charm.test_heavy_duty": "+15 Value per pin heavier than Wood a heavy ball knocks down itself",
		"charm.test_chain": "A blast that knocks down 3 or more pins sets off one more at the farthest of them, once a frame",
		"charm.test_powder": "+1 Mult per blast, at most 10",
	}
	for id in expected:
		_expect(said.call(id) == expected[id], "%s reads \"%s\" (got \"%s\")" % [id, expected[id], said.call(id)], failures)
	for id in expected:
		for part in String(said.call(id)).split(" · "):
			_expect(part.length() > 0 and part[0] == part[0].to_upper(), "%s: every part starts with a capital (%s)" % [id, part], failures)
	var condition := ScoreLog.condition_text({"felled_blast": true, "heavy_ball": false, "heavy_pin": true, "gutter": true})
	_expect(condition == "knocked down by a blast, not thrown with a heavy ball, heavier than Wood, dropped into a gutter", "the log's words for the new conditions (%s)" % condition, failures)

## The tracker on synthetic ticks: what a blast takes, what its pins topple, what a
## gutter ball keeps, and when a split ball is a gutter ball.
static func _tracker(failures: Array[String]) -> void:
	var tracker := Tracker.new(range(1, 11))
	tracker.step(SimTest.observation(18.1, 0.0, {1: {"contacts": ["ball"]}}))
	tracker.blast(1, 1, [1, 2, 3])
	_expect(tracker.pins[1].cause == "ball" and int(tracker.pins[1].blast) == 0, "a pin the ball struck is not the blast's", failures)
	_expect(tracker.pins[2].cause == "blast" and tracker.pins[2].source == 1 and tracker.pins[2].depth == 1 and int(tracker.pins[2].blast) == 1,
		"a standing pin a blast moves is the blast's, from the pin at its centre", failures)
	tracker.step(SimTest.observation(18.3, 0.0, {4: {"contacts": [2]}, 5: {"contacts": [1]}}))
	tracker.step(SimTest.observation(18.5, 0.0, {7: {"contacts": [4]}}))
	_expect(int(tracker.pins[4].blast) == 1 and tracker.pins[4].depth == 2 and int(tracker.pins[7].blast) == 1 and tracker.pins[7].depth == 3,
		"every pin a blast's pin topples in turn keeps the blast (its lineage)", failures)
	_expect(int(tracker.pins[5].blast) == 0 and tracker.pins[5].cause == "pin", "a pin the ball's pin topples is not the blast's", failures)
	tracker.blast(2, 3, [4, 8])
	_expect(int(tracker.pins[4].blast) == 1 and tracker.pins[8].cause == "blast" and int(tracker.pins[8].blast) == 2, "a later blast takes only pins nothing has disturbed", failures)
	var stray := Tracker.new(range(1, 11))
	stray.step(SimTest.observation(5.0, Lane.LANE_HALF_WIDTH + Lane.BALL_RADIUS + 0.05))
	stray.blast(1, 0, [6])
	stray.step(SimTest.observation(19.0, 0.4, {6: {"tilt": 90.0}, 10: {"contacts": [6]}}))
	stray.step(SimTest.observation(19.2, 0.4, {10: {"tilt": 90.0}, 9: {"tilt": 90.0}}))
	while not stray.finished and stray.tick < Tracker.MAX_TICKS + 5:
		stray.step(SimTest.observation(20.0, 0.4))
	var kept: Array = stray.knockdowns()
	_expect(stray.gutter and kept.map(func(k): return k.position) == [6, 10] and kept.all(func(k): return int(k.get("blast", 0)) == 1),
		"a gutter ball keeps the pins a blast felled, and the ones they toppled (%s)" % str(kept), failures)
	_expect(kept.size() == 2 and kept[0].cause == "blast" and kept[0].source_position == 0 and kept[1].cause == "pin" and kept[1].source_position == 6,
		"a blast beside the gutter has no pin at its centre", failures)
	_expect(stray.voided == [9] and stray.standing() == [1, 2, 3, 4, 5, 7, 8, 9], "the rest of a gutter ball's pinfall is voided and respotted", failures)
	var halves := Tracker.new(range(1, 11))
	halves.step(SimTest.observation(4.0, 0.0))
	halves.split_ball()
	halves.step(_halves(5.0, Lane.LANE_HALF_WIDTH + Lane.BALL_RADIUS + 0.05, 0.1))
	_expect(not halves.gutter, "one half over the edge is not a gutter ball while the other is on the lane", failures)
	halves.step(_halves(6.0, Lane.LANE_HALF_WIDTH + Lane.BALL_RADIUS + 0.05, -Lane.LANE_HALF_WIDTH - Lane.BALL_RADIUS - 0.05))
	_expect(halves.gutter, "both halves over the edge before any pin is a gutter ball", failures)
	var saved := Tracker.new(range(1, 11))
	saved.step(SimTest.observation(4.0, 0.0))
	saved.split_ball()
	saved.step(_halves(5.0, Lane.LANE_HALF_WIDTH + Lane.BALL_RADIUS + 0.05, 0.1))
	saved.step(_halves(18.2, Lane.LANE_HALF_WIDTH + Lane.BALL_RADIUS + 0.05, 0.0, {1: {"contacts": ["ball"]}}))
	saved.step(_halves(19.0, Lane.LANE_HALF_WIDTH + Lane.BALL_RADIUS + 0.05, -Lane.LANE_HALF_WIDTH - Lane.BALL_RADIUS - 0.05))
	_expect(not saved.gutter and saved.pins[1].cause == "ball", "a half that reaches the pins first saves the roll", failures)
	_expect(not saved.ball_done, "the roll waits for both halves", failures)
	saved.step(_halves(20.5, Lane.LANE_HALF_WIDTH + Lane.BALL_RADIUS + 0.05, 0.0, {}, 15.0))
	_expect(not saved.ball_done, "one half past the pit is not the end", failures)
	saved.step(_halves(20.5, Lane.LANE_HALF_WIDTH + Lane.BALL_RADIUS + 0.05, 0.0, {}, 20.5))
	_expect(saved.ball_done, "both halves past the pit end the ball's part", failures)

## A tick with the split ball's halves at (x0, f) and (x1, f1; f when f1 is negative).
static func _halves(f: float, x0: float, x1: float, changes: Dictionary = {}, f1: float = -1.0) -> Dictionary:
	var seen := SimTest.observation(f, x0, changes)
	seen["second"] = {"x": x1, "y": Lane.BALL_RADIUS, "f": f if f1 < 0.0 else f1, "speed": 7.0}
	return seen
