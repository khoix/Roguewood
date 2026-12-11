extends RefCounted
## E18-C35 (W19-3b): Spectral's item primitives, for its item batches. No item uses
## them yet.
## - Roll facts `order` (knockdown order) and `direct` (the ball's own, in order).
## - Retrigger targets: a roll's last pin down, each direct pin (capped by `limit`) or
##   roll 1's pins (capped); a pin's next pin down; a Charm's first or last pin down.
##   A frozen Charm grants nothing; Silence stops every grant.
## - `retrigger_bonus`: a roll's first retrigger repeats more times.
## - `copy_left` (Reflection): a frozen Charm can be copied, a copy cannot.
## - `copy_previous` (the Echo Pin): the pin down just before it, Value and Mult.
## - Condition `felled_roll`, `last_fallen` as a rack spot, per `second_roll`.
## - Physics: phasing (`phase_first`, `phase_roll`), a `phantom` pin and a tactical
##   card's `oil_hold` (Still Air); physics_test `_phasing` rolls them on a real lane.
const ContentSet = preload("res://src/rules/content_set.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const WOOD := {"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	_builder(failures)
	_roll_targets(failures)
	_pin_and_charm(failures)
	_reflection(failures)
	_echo_pin(failures)
	_conditions(failures)
	_validation(failures)
	_text(failures)
	_physics(failures)
	_catalogue(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c35: " + label)

static func _effect(op: String, amount: float, trigger: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"op": op, "amount": amount, "trigger": trigger, "scope": "frame"}
	out.merge(extra)
	return out

static func _pins(effects: Array = [WOOD]) -> Array:
	var pins: Array = []
	for position in range(1, 11):
		pins.append({"position": position, "item_id": "pin.wood", "effects": effects.duplicate(true)})
	return pins

## order: the knockdown order (the fallen pins); direct: the ball's own, in order.
static func _roll(index: int, order: Array, direct: Array = [], effects: Array = []) -> Dictionary:
	var fallen := order.duplicate()
	fallen.sort()
	var hit: Array = direct if not direct.is_empty() else order.slice(0, 1)
	return {"roll_index": index, "ball_id": "ball.house", "fallen_positions": fallen, "accuracy": "miss", "effects": effects.duplicate(true),
		"first_direct": hit[0] if not hit.is_empty() else 0, "last_fallen": order[-1] if not order.is_empty() else 0, "first_fallen": order[0] if not order.is_empty() else 0,
		"curved": false, "order": order.duplicate(), "direct": hit.duplicate()}

static func _frame(rolls: Array, pins: Array = _pins(), charms: Array = [], rules: Array = []) -> Dictionary:
	return {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": charms,
		"context": RivalRules.frame_context(rules, {"match_frame": 1, "strike_streak": 0})}

static func _charm(id: String, effects: Array) -> Dictionary:
	return {"item_id": id, "effects": effects, "growth": 0}

## Spots repeated, in event order (one entry per repeat).
static func _repeated(result: Dictionary) -> Array:
	return result.get("events", []).filter(func(e): return int(e.get("repeat", 0)) > 0).map(func(e): return int(String(e.source).trim_prefix("pin:")))

static func _texts(result: Dictionary, frame: Dictionary, owners: Dictionary = {}) -> Array:
	return ScoreLog.steps(result, frame, {}, owners).map(func(s): return String(s.text))

## FrameBuilder reads the knockdown log into `order` and `direct`.
static func _builder(failures: Array[String]) -> void:
	var log := {"knockdowns": [
		{"position": 5, "sequence": 3, "cause": "pin"}, {"position": 1, "sequence": 1, "cause": "ball"},
		{"position": 3, "sequence": 2, "cause": "ball"}, {"position": 9, "sequence": 4, "cause": "ball"}, {"position": 8, "sequence": 5, "cause": "environment"}]}
	_expect(Builder.knockdown_order(log, [1, 3, 5, 8, 9]) == [1, 3, 5, 9, 8], "order: every pin down, by knockdown sequence", failures)
	_expect(Builder.knockdown_order(log, [1, 3, 5, 8, 9], true) == [1, 3, 9], "direct: the ball's own, in order", failures)
	_expect(Builder.knockdown_order(log, [1, 5]) == [1, 5], "only pins the result counts as fallen", failures)

static func _roll_targets(failures: Array[String]) -> void:
	var echo := _effect("retrigger", 1, "ball")
	var plain: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10], [1, 3, 5], [echo])]))
	_expect(plain.ok and _repeated(plain) == [1], "the default target is still the first pin it hit directly", failures)
	var after: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10], [1, 3, 5], [_effect("retrigger", 1, "ball", {"target": "last_fallen"})])]))
	_expect(after.ok and _repeated(after) == [10], "last_fallen (the Afterimage Ball): the last pin down that roll", failures)
	var spectre := _effect("retrigger", 1, "ball", {"target": "direct", "limit": 3})
	var each: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10], [1, 3, 5, 9, 10], [spectre])]))
	_expect(each.ok and _repeated(each) == [1, 3, 5], "direct with limit 3 (the Spectre Ball): the first three pins it hit itself (%s)" % str(_repeated(each)), failures)
	var unlimited: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10], [1, 3, 5, 9, 10], [_effect("retrigger", 1, "ball", {"target": "direct"})])]))
	_expect(unlimited.ok and _repeated(unlimited) == [1, 3, 5, 9, 10], "direct without a limit: each one", failures)
	var revenant := _effect("retrigger", 1, "ball", {"target": "first_roll", "limit": 3, "condition": {"category": ["spare"]}})
	var spare: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 6]), _roll(2, [4, 7, 8, 9, 10], [], [revenant])]))
	_expect(spare.ok and spare.category == "spare" and _repeated(spare) == [1, 2, 3], "first_roll with limit 3 (the Revenant Ball): on a spare, roll 1's first three pins down (%s)" % str(_repeated(spare)), failures)
	_expect(spare.events.filter(func(e): return int(e.get("repeat", 0)) > 0).all(func(e): return e.cause == "roll:2" and int(e.cause_effect) == 0), "each repeat names its roll and its effect", failures)
	var open: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 6]), _roll(2, [4, 7], [], [revenant])]))
	_expect(open.ok and _repeated(open).is_empty(), "and nothing on an open frame", failures)
	var bonus := _effect("retrigger_bonus", 1, "ball")
	var second: Dictionary = Rules.resolve(_frame([_roll(1, ALL, [2], [echo, bonus])]))
	_expect(second.ok and _repeated(second) == [2, 2] and second.pin_value == 160.0, "retrigger_bonus (Second Echo): the first retrigger happens twice: 140 + 20 = 160", failures)
	var spread: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10], [1, 3, 5], [bonus, spectre])]))
	_expect(spread.ok and _repeated(spread) == [1, 1, 3, 5], "only the first pin it reaches gets the bonus (%s)" % str(_repeated(spread)), failures)
	var none: Dictionary = Rules.resolve(_frame([_roll(1, ALL, [2], [bonus])]))
	_expect(none.ok and _repeated(none).is_empty(), "with no retrigger the bonus does nothing", failures)
	var hushed: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10], [1, 3, 5], [spectre, bonus])], _pins(), [], ["boss_rule.silence"]))
	_expect(hushed.ok and _repeated(hushed).is_empty() and hushed.events.any(func(e): return e.get("rule", "") == Rules.SILENCE and int(e.silenced) == 4),
		"Silence stops every new grant and counts them (4)", failures)

static func _pin_and_charm(failures: Array[String]) -> void:
	var bell := _pins()
	bell[2] = {"position": 3, "item_id": "pin.bell", "effects": [WOOD.duplicate(), _effect("retrigger", 1, "fallen", {"target": "next_fallen"})]}
	var rang: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10])], bell))
	_expect(rang.ok and _repeated(rang) == [2], "next_fallen (the Bell Pin): the pin down after it (%s)" % str(_repeated(rang)), failures)
	var across: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3]), _roll(2, [2, 4])], bell))
	_expect(across.ok and _repeated(across) == [2], "the next pin down may be the second roll's first", failures)
	var last: Dictionary = Rules.resolve(_frame([_roll(1, [1, 2]), _roll(2, [4, 3])], bell))
	_expect(last.ok and _repeated(last).is_empty(), "down last, it rings for nothing", failures)
	var requiem := _charm("charm.requiem", [_effect("retrigger", 1, "charm", {"target": "first_fallen"}), _effect("retrigger", 1, "charm", {"target": "last_fallen"})])
	var flat := _charm("charm.flat", [_effect("add_value", 5, "charm")])
	var sung: Dictionary = Rules.resolve(_frame([_roll(1, [5, 3, 2, 1, 4, 6, 9, 8, 7, 10])], _pins(), [requiem]))
	_expect(sung.ok and _repeated(sung) == [5, 10] and sung.pin_value == 160.0, "a Charm's first_fallen and last_fallen (Requiem): the frame's first and last pins down (%s)" % str(_repeated(sung)), failures)
	var frozen: Dictionary = Rules.resolve(_frame([_roll(1, [5, 3, 2, 1, 4, 6, 9, 8, 7, 10])], _pins(), [requiem, flat], ["boss_rule.charm_freeze"]))
	_expect(frozen.ok and _repeated(frozen).is_empty(), "frozen in the leftmost slot, it grants nothing", failures)
	var second: Dictionary = Rules.resolve(_frame([_roll(1, [5, 3, 2, 1, 4, 6, 9, 8, 7, 10])], _pins(), [flat, requiem], ["boss_rule.charm_freeze"]))
	_expect(second.ok and _repeated(second) == [5, 10], "in the second slot it still sings", failures)
	var copied: Dictionary = Rules.resolve(_frame([_roll(1, [5, 3, 2, 1, 4, 6, 9, 8, 7, 10])], _pins(), [_charm("charm.copy", [_effect("copy_right", 1, "charm")]), requiem]))
	_expect(copied.ok and _repeated(copied).size() == 4, "a copy of it grants again", failures)
	var hushed: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10])], bell, [requiem], ["boss_rule.silence"]))
	_expect(hushed.ok and _repeated(hushed).is_empty() and hushed.events.any(func(e): return e.get("rule", "") == Rules.SILENCE and int(e.silenced) == 3),
		"Silence stops the Bell Pin's and the Charm's grants too (3)", failures)

static func _reflection(failures: Array[String]) -> void:
	var big := _charm("charm.big", [_effect("add_mult", 3, "charm")])
	var mirror := _charm("charm.reflection", [_effect("copy_left", 1, "charm")])
	var twice: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [big, mirror]))
	_expect(twice.ok and twice.mult == 10.0, "copy_left (Reflection) repeats the Charm to its left: 4 + 3 + 3 = 10", failures)
	_expect(twice.events.any(func(e): return e.get("copy_slot", 0) == 1 and e.source == "charm:2"), "its event names the slot it copies", failures)
	var frozen: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [big, mirror], ["boss_rule.charm_freeze"]))
	_expect(frozen.ok and frozen.mult == 7.0, "Charm Freeze stops the leftmost Charm but not its reflection: 4 + 3 = 7 (%s)" % str(frozen.get("mult")), failures)
	var right := _charm("charm.copy", [_effect("copy_right", 1, "charm")])
	var chain: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [big, right, mirror]))
	_expect(chain.ok and chain.mult == 10.0, "no copy of a copy: past the copy at its left it reflects the Charm beyond (a right copy with nothing to its right adds nothing)", failures)
	var alone: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [mirror, big]))
	_expect(alone.ok and alone.mult == 7.0, "in the leftmost slot it has nothing to reflect", failures)
	_expect(Rules.copy_target([big, right, mirror], 2) == 0 and Rules.copy_target([mirror, big], 0) == -1 and Rules.copy_target([big, right, mirror], 1) == -1, "copy_target runs both ways", failures)

static func _echo_pin(failures: Array[String]) -> void:
	var pins := _pins()
	pins[0] = {"position": 1, "item_id": "pin.rich", "effects": [_effect("add_value", 25, "fallen"), _effect("add_mult", 2, "fallen"), _effect("payout", 1, "fallen")]}
	pins[2] = {"position": 3, "item_id": "pin.echo", "effects": [WOOD.duplicate(), _effect("copy_previous", 1, "fallen")]}
	var echoed: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3, 2, 4, 5, 6, 7, 8, 9, 10])], pins))
	_expect(echoed.ok and echoed.pin_value == 40.0 + 25 + 90 + 25 and echoed.mult == 8.0,
		"copy_previous (the Echo Pin): pin 1's +25 Value and +2 Mult again, not its payout: 180 × 8 (%s × %s)" % [str(echoed.get("pin_value")), str(echoed.get("mult"))], failures)
	_expect(echoed.events.filter(func(e): return int(e.get("echo_spot", 0)) == 1 and e.source == "pin:3").size() == 2, "its events are its own, naming the pin echoed", failures)
	var first: Dictionary = Rules.resolve(_frame([_roll(1, [3, 1, 2, 4, 5, 6, 7, 8, 9, 10])], pins))
	_expect(first.ok and first.pin_value == 40.0 + 25 + 90 and first.mult == 6.0, "down first, it echoes nothing", failures)
	var faded: Dictionary = Rules.resolve(_frame([_roll(1, [1, 3]), _roll(2, [2, 4, 5, 6, 7, 8, 9, 10])], pins, [], ["boss_rule.fading"]))
	var echo_value: Array = faded.events.filter(func(e): return int(e.get("echo_spot", 0)) == 1 and e.op == "add_value")
	_expect(faded.ok and echo_value.size() == 1 and float(echo_value[0].amount) == 12.0, "Fading halves the echoed Value as the Echo Pin's own (25 → 12)", failures)

static func _conditions(failures: Array[String]) -> void:
	var frost := _pins()
	frost[6] = {"position": 7, "item_id": "pin.frost", "effects": [WOOD.duplicate(), _effect("add_value", 30, "fallen", {"condition": {"felled_roll": 2}})]}
	var late: Dictionary = Rules.resolve(_frame([_roll(1, [1, 2, 3, 4, 5, 6]), _roll(2, [7, 8, 9, 10])], frost))
	var early: Dictionary = Rules.resolve(_frame([_roll(1, [1, 2, 3, 4, 5, 6, 7]), _roll(2, [8, 9, 10])], frost))
	_expect(late.ok and early.ok and late.pin_value == early.pin_value + 30, "felled_roll 2 (the Frost Pin): worth 30 more when roll 2 knocks it down", failures)
	var head_last := _charm("charm.last_rites", [_effect("multiply_mult", 2, "charm", {"condition": {"last_fallen": 1}})])
	var yes: Dictionary = Rules.resolve(_frame([_roll(1, [2, 3, 4, 5, 6, 7, 8, 9, 10, 1])], _pins(), [head_last]))
	var no: Dictionary = Rules.resolve(_frame([_roll(1, ALL)], _pins(), [head_last]))
	_expect(yes.ok and no.ok and yes.mult == 8.0 and no.mult == 4.0, "last_fallen 1: ×2 Mult only when the head pin falls last", failures)
	var mop := _charm("charm.mop_up", [_effect("add_value", 5, "charm", {"per": "second_roll"})])
	var paid: Dictionary = Rules.resolve(_frame([_roll(1, [1, 2, 3, 4, 5, 6]), _roll(2, [7, 8, 9])], _pins(), [mop]))
	_expect(paid.ok and paid.events.any(func(e): return e.get("op") == "add_value" and e.get("source") == "charm:1" and int(e.count) == 3), "per second_roll: the pins roll 2 knocked down (3)", failures)

static func _validation(failures: Array[String]) -> void:
	var wrong := {
		"a roll's next_fallen": _frame([_roll(1, ALL, [], [_effect("retrigger", 1, "ball", {"target": "next_fallen"})])]),
		"a limit on first_direct": _frame([_roll(1, ALL, [], [_effect("retrigger", 1, "ball", {"limit": 2})])]),
		"a limit of 0": _frame([_roll(1, ALL, [], [_effect("retrigger", 1, "ball", {"target": "direct", "limit": 0})])]),
		"a target on another op": _frame([_roll(1, ALL, [], [_effect("add_value", 1, "ball", {"target": "direct"})])]),
		"a scaled bonus": _frame([_roll(1, ALL, [], [_effect("retrigger_bonus", 1, "ball", {"per": "accurate"})])]),
		"a pin's retrigger without its target": _frame([_roll(1, ALL)], _pins([WOOD, _effect("retrigger", 1, "fallen")])),
		"a Charm's bonus": _frame([_roll(1, ALL)], _pins(), [_charm("charm.x", [_effect("retrigger_bonus", 1, "charm")])]),
		"a conditional reflection": _frame([_roll(1, ALL)], _pins(), [_charm("charm.x", [_effect("copy_left", 1, "charm", {"condition": {"category": ["strike"]}})])]),
		"a reflection with another effect": _frame([_roll(1, ALL)], _pins(), [_charm("charm.x", [_effect("copy_left", 1, "charm"), _effect("add_mult", 1, "charm")])]),
		"copy_previous on a Charm": _frame([_roll(1, ALL)], _pins(), [_charm("charm.x", [_effect("copy_previous", 1, "charm")])]),
		"felled_roll 3": _frame([_roll(1, ALL)], _pins([_effect("add_value", 1, "fallen", {"condition": {"felled_roll": 3}})])),
		"felled_roll on a Charm": _frame([_roll(1, ALL)], _pins(), [_charm("charm.x", [_effect("add_mult", 1, "charm", {"condition": {"felled_roll": 2}})])]),
	}
	for label in wrong:
		_expect(not Rules.validate(wrong[label]).is_empty(), "the frame contract refuses " + label, failures)
	var stray := _frame([_roll(1, [1, 2, 3])])
	stray.rolls[0].order = [1, 2, 3, 4]
	var twice := _frame([_roll(1, [1, 2, 3])])
	twice.rolls[0].direct = [1, 1]
	_expect(not Rules.validate(stray).is_empty() and not Rules.validate(twice).is_empty(), "order and direct list distinct pins that fell that roll", failures)

static func _text(failures: Array[String]) -> void:
	var bell := _pins()
	bell[2] = {"position": 3, "item_id": "pin.bell", "effects": [WOOD.duplicate(), _effect("retrigger", 1, "fallen", {"target": "next_fallen"})]}
	var frame := _frame([_roll(1, [1, 3, 2, 5, 4, 6, 9, 8, 7, 10])], bell)
	var owners := {"pin:3": ["pin.bell", "pin.bell"]}
	var lines := ScoreLog.steps(Rules.resolve(frame), frame, {"pin.bell": "Bell Pin", "pin.wood": "Wood Pin"}, owners).map(func(s): return String(s.text))
	_expect(lines.any(func(l): return l.contains("retrigger 1 · Pin 3 Bell Pin")), "the log names the pin that rang: %s" % str(lines), failures)
	var texts := {
		"Retriggers the last pin it knocks down": {"effects": [_effect("retrigger", 1, "ball", {"target": "last_fallen"})]},
		"Retriggers each pin it knocks down directly, at most 3": {"effects": [_effect("retrigger", 1, "ball", {"target": "direct", "limit": 3})]},
		"Retriggers up to 3 pins the first roll knocked down": {"effects": [_effect("retrigger", 1, "ball", {"target": "first_roll", "limit": 3})]},
		"Retriggers the next pin down after it": {"effects": [_effect("retrigger", 1, "fallen", {"target": "next_fallen"})]},
		"Retriggers the frame's first pin down": {"effects": [_effect("retrigger", 1, "charm", {"target": "first_fallen"})]},
		"its first retrigger each frame repeats 1 more time": {"effects": [_effect("retrigger_bonus", 1, "ball")]},
		"Copies the Charm to its left, even a frozen one": {"effects": [_effect("copy_left", 1, "charm")]},
		"Repeats the Value and Mult of the pin down just before it": {"effects": [_effect("copy_previous", 1, "fallen")]},
		"the head pin fell last": {"effects": [_effect("multiply_mult", 2, "charm", {"condition": {"last_fallen": 1}})]},
		"knocked down by roll 2": {"effects": [_effect("add_value", 30, "fallen", {"condition": {"felled_roll": 2}})]},
		"per pin the second roll knocks down": {"effects": [_effect("add_value", 5, "charm", {"per": "second_roll"})]},
		"passes through the first pin it meets on roll 2": {"effects": [], "physics": {"phase_first": true, "phase_roll": 2}},
		"the ball passes through it": {"effects": [], "physics": {"phantom": true}},
		"the throw plays on House Oil": {"category": "consumable", "effects": [], "physics": {"oil_hold": true}},
	}
	for wanted in texts:
		var said := ScoreLog.item_text(texts[wanted])
		_expect(said.contains(wanted), "item text says \"%s\": %s" % [wanted, said], failures)

static func _physics(failures: Array[String]) -> void:
	var ghost := {"id": "ball.ghost", "physics": {"phase_first": true}}
	var coat := {"id": "ball_mod.phase_coat", "physics": {"phase_first": true, "phase_roll": 2}}
	var step := {"id": "consumable.ghost_step", "physics": {"phase_first": true}}
	var still := {"id": "consumable.still_air", "physics": {"oil_hold": true}}
	var house := {"id": "ball.house"}
	_expect(ItemPhysics.roll_rules(ghost) == {"phase_first": true} and ItemPhysics.roll_rules(ghost, {}, false, {}, 2) == {"phase_first": true}, "a phasing ball phases every roll", failures)
	_expect(ItemPhysics.roll_rules(house, coat, false, {}, 2) == {"phase_first": true} and ItemPhysics.roll_rules(house, coat).is_empty(), "phase_roll 2 (Phase Coat): on roll 2 alone", failures)
	_expect(ItemPhysics.roll_rules(house, {}, false, step) == {"phase_first": true}, "a tactical card phases its throw (Ghost Step)", failures)
	_expect(ItemPhysics.roll_rules(house, {}, false, still) == {"oil_hold": true}, "a tactical card's oil_hold plays its throw on House Oil (Still Air)", failures)
	_expect(ItemPhysics.pin({"physics": {"phantom": true}}).get("phantom", false) and not ItemPhysics.pin({}).has("phantom"), "a phantom pin's profile says so; a plain pin's is unchanged", failures)

static func _catalogue(failures: Array[String]) -> void:
	var base: Dictionary = ContentSet.load_set("slice").catalogue.duplicate(true)
	var pick := func(category: String, id: String) -> Dictionary:
		var item: Dictionary = base.items.filter(func(i): return i.category == category and i.id != "pin.wood" and i.id != "ball.house").front().duplicate(true)
		item.id = id
		item.erase("physics")
		return item
	var ball: Dictionary = pick.call("ball", "ball.test_spectre")
	ball.effects = [_effect("retrigger", 1, "ball", {"target": "direct", "limit": 3})]
	ball["physics"] = {"phase_first": true}
	var mod: Dictionary = pick.call("ball_mod", "ball_mod.test_coat")
	mod.effects = [_effect("retrigger_bonus", 1, "ball")]
	mod["physics"] = {"phase_first": true, "phase_roll": 2}
	var tactic: Dictionary = pick.call("consumable", "consumable.test_still")
	tactic.effects = [_effect("retrigger", 1, "ball", {"target": "last_fallen"})]
	tactic["physics"] = {"oil_hold": true}
	var pin: Dictionary = pick.call("pin", "pin.test_bell")
	pin.effects = [_effect("retrigger", 1, "fallen", {"target": "next_fallen"}), _effect("add_value", 5, "fallen", {"condition": {"felled_roll": 2}})]
	pin["physics"] = {"phantom": true}
	var echo: Dictionary = pick.call("pin", "pin.test_echo")
	echo.effects = [_effect("copy_previous", 1, "fallen")]
	var requiem: Dictionary = pick.call("charm", "charm.test_requiem")
	requiem.effects = [_effect("retrigger", 1, "charm", {"target": "last_fallen"}), _effect("add_mult", 1, "charm", {"per": "second_roll", "condition": {"last_fallen": 1}})]
	var mirror: Dictionary = pick.call("charm", "charm.test_reflection")
	mirror.effects = [_effect("copy_left", 1, "charm")]
	var good := base.duplicate(true)
	good.items.append_array([ball, mod, tactic, pin, echo, requiem, mirror])
	_expect(Contracts.validate("catalogue", good).is_empty(), "every new primitive on its right item satisfies the catalogue contract: %s" % str(Contracts.validate("catalogue", good)), failures)
	var find := func(c: Dictionary, id: String) -> Dictionary: return c.items.filter(func(i): return i.id == id).front()
	var wrong := {
		"a phantom ball": func(c): find.call(c, "ball.test_spectre").physics = {"phantom": true},
		"phasing on a pin": func(c): find.call(c, "pin.test_bell").physics = {"phase_first": true},
		"phase_roll alone": func(c): find.call(c, "ball_mod.test_coat").physics = {"phase_roll": 2},
		"a pin's retrigger without a target": func(c): find.call(c, "pin.test_bell").effects = [_effect("retrigger", 1, "fallen")],
		"a ball's next_fallen": func(c): find.call(c, "ball.test_spectre").effects = [_effect("retrigger", 1, "ball", {"target": "next_fallen"})],
		"a limit on last_fallen": func(c): find.call(c, "consumable.test_still").effects = [_effect("retrigger", 1, "ball", {"target": "last_fallen", "limit": 2})],
		"a Charm's bonus": func(c): find.call(c, "charm.test_requiem").effects = [_effect("retrigger_bonus", 1, "charm")],
		"a reflection with another effect": func(c): find.call(c, "charm.test_reflection").effects.append(_effect("add_mult", 1, "charm")),
		"copy_previous on a Charm": func(c): find.call(c, "charm.test_reflection").effects = [_effect("copy_previous", 1, "charm")],
		"felled_roll on a ball": func(c): find.call(c, "ball.test_spectre").effects = [_effect("add_value", 5, "ball", {"condition": {"felled_roll": 2}})],
		"oil_hold on a modification": func(c): find.call(c, "ball_mod.test_coat").physics = {"oil_hold": true},
	}
	for label in wrong:
		var c := good.duplicate(true)
		wrong[label].call(c)
		_expect(not Contracts.validate("catalogue", c).is_empty(), "the catalogue contract refuses " + label, failures)
