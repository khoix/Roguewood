extends RefCounted
## E18-C37 (DC-SP2, batch E17-D31): Spectral's opening pool, seven of its thirteen initial
## items on E18-C35's primitives, each scored through the real FrameBuilder and resolver:
## - Wraith Ball: the last pin it knocks down in its roll again (the Echo Ball's mirror);
## - Phase Coat: on roll 2 the ball passes through the first pin it meets;
## - Haunting: +2 Mult per retrigger this frame, at most +10;
## - Reflection: copies the Charm to its left, a frozen one included;
## - Last Rites: ×2 Mult when the head pin is the frame's last pin down;
## - Second Sight: +10 Value per pin the second roll knocks down;
## - Vigil: +6 Value per pin standing, +6 more under Fading.
## They stayed out of every League but Spectral's own sets and fixtures (ContentSet.PENDING)
## until Spectral went live (E22-L05).
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const C36 = preload("res://tests/mechanics_c36_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["ball.wraith", "ball_mod.phase_coat", "charm.haunting", "charm.reflection", "charm.last_rites", "charm.second_sight", "charm.vigil"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("spectral_c34")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0 and items[id].unlock.kind == "initial"),
		"the seven are in the Spectral fixture's catalogue, initial, implemented, offered (E22-L05)", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_wraith(catalogue, failures)
	_phase_coat(items, failures)
	_haunting(catalogue, failures)
	_reflection(catalogue, failures)
	_last_rites(catalogue, failures)
	_second_sight(catalogue, failures)
	_vigil(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the seven validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c37: " + label)

static func _resolve(catalogue: Dictionary, pins: Dictionary, charms: Array, reports: Array, context: Dictionary = {}) -> Dictionary:
	return C36._resolve(catalogue, C36._loadout(pins, charms), reports, context)

## E22-L05: Spectral is live, and its items are shared once unlocked (as Royal's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all seven are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.spectral"), "ContentSet.PENDING no longer lists Spectral", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)

static func _wraith(catalogue: Dictionary, failures: Array[String]) -> void:
	var r := _resolve(catalogue, {}, [], [C36._report(1, [3, 1, 2, 5, 4, 6, 8, 9, 7, 10], ALL, "ball.wraith")])
	_expect(r.ok and C36._repeated(r) == [10, 10], "a strike: the last pin down (10) twice more (W19-12b) (%s)" % str(C36._repeated(r)), failures)
	r = _resolve(catalogue, {}, [], [C36._report(1, [1, 2, 4], ALL, "ball.wraith"), C36._report(2, [3, 6], [3, 5, 6, 7, 8, 9, 10], "ball.wraith")])
	_expect(r.ok and C36._repeated(r) == [4, 4, 6, 6], "each roll its own last pin (4, then 6), twice each (%s)" % str(C36._repeated(r)), failures)
	r = _resolve(catalogue, {}, [], [C36._report(1, [1, 2, 4], ALL), C36._report(2, [3, 6], [3, 5, 6, 7, 8, 9, 10], "ball.wraith")])
	_expect(r.ok and C36._repeated(r) == [6, 6], "thrown on roll 2 alone: roll 2's last pin (6), twice", failures)
	var hushed := _resolve(catalogue, {}, [], [C36._report(1, ALL, ALL, "ball.wraith")], RivalRules.frame_context(["boss_rule.silence"], {}))
	_expect(hushed.ok and C36._repeated(hushed).is_empty(), "Silence stops it", failures)

static func _phase_coat(items: Dictionary, failures: Array[String]) -> void:
	var house := {"id": "ball.house"}
	var coat: Dictionary = items["ball_mod.phase_coat"]
	_expect(coat.effects.is_empty() and ItemPhysics.roll_rules(house, coat, false, {}, 2) == {"phase_first": true} and ItemPhysics.roll_rules(house, coat).is_empty(),
		"the ball phases through its first pin on roll 2, never on roll 1", failures)

static func _haunting(catalogue: Dictionary, failures: Array[String]) -> void:
	var echo := [C36._report(1, ALL, ALL, "ball.echo")]
	var plain := _resolve(catalogue, {}, [], echo)
	var r := _resolve(catalogue, {}, ["charm.haunting"], echo)
	_expect(r.ok and r.retriggers == 1 and r.mult == plain.mult + 4.0, "one retrigger: +4 Mult (W19-12b) (%s over %s)" % [str(r.get("mult")), str(plain.get("mult"))], failures)
	var many := [C36._report(1, [1, 3, 2, 5, 6, 4, 9, 8, 10, 7], ALL, "ball.spectre", [2, 4, 7, 8, 10])]
	plain = _resolve(catalogue, {}, ["charm.requiem"], many)
	r = _resolve(catalogue, {}, ["charm.requiem", "charm.haunting"], many)
	_expect(r.ok and r.retriggers == 5 and r.mult == plain.mult + 20.0, "five retriggers: +20 Mult", failures)
	plain = _resolve(catalogue, {3: "pin.bell"}, ["charm.requiem"], many)
	r = _resolve(catalogue, {3: "pin.bell"}, ["charm.requiem", "charm.haunting"], many)
	_expect(r.ok and r.retriggers == 6 and r.mult == plain.mult + 20.0, "six retriggers: still +20 Mult (at most five count)", failures)
	var hushed := RivalRules.frame_context(["boss_rule.silence"], {})
	r = _resolve(catalogue, {}, ["charm.haunting"], echo, hushed)
	# W19-12b (owner, 2026-12-16: "Strengthen their theme items"): what Silence stops still haunts.
	_expect(r.ok and r.retriggers == 0 and r.mult == _resolve(catalogue, {}, [], echo, hushed).mult + 4.0, "under Silence nothing repeats, yet the stopped repeat counts: +4 Mult", failures)
	var wraith := [C36._report(1, ALL, ALL, "ball.wraith")]
	r = _resolve(catalogue, {}, ["charm.haunting"], wraith, hushed)
	_expect(r.ok and r.retriggers == 0 and r.mult == _resolve(catalogue, {}, [], wraith, hushed).mult + 8.0, "the Wraith Ball's two stopped repeats: +8 Mult", failures)
	_expect(r.ok and r.events.any(func(e): return e.get("source") == "charm:1" and int(e.get("count", -1)) == 2), "its event counts the two stopped repeats", failures)
	r = _resolve(catalogue, {}, ["charm.haunting"], [C36._report(1, ALL, ALL)], hushed)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], [C36._report(1, ALL, ALL)], hushed).mult, "nothing granted, nothing stopped: nothing", failures)

static func _reflection(catalogue: Dictionary, failures: Array[String]) -> void:
	var strike := [C36._report(1, ALL, ALL)]
	var none := _resolve(catalogue, {}, [], strike)
	var r := _resolve(catalogue, {}, ["charm.flat_bonus", "charm.reflection"], strike)
	_expect(r.ok and r.mult == none.mult + 8.0, "after Flat Bonus (+4 Mult): it twice (+8)", failures)
	r = _resolve(catalogue, {}, ["charm.reflection", "charm.flat_bonus"], strike)
	_expect(r.ok and r.mult == none.mult + 4.0, "in the first slot it copies nothing", failures)
	var frozen := RivalRules.frame_context(["boss_rule.charm_freeze"], {})
	r = _resolve(catalogue, {}, ["charm.flat_bonus", "charm.reflection"], strike, frozen)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], strike, frozen).mult + 4.0, "under Charm Freeze the frozen Flat Bonus still pays once, through Reflection", failures)

static func _last_rites(catalogue: Dictionary, failures: Array[String]) -> void:
	var late := [C36._report(1, [2, 3, 4, 5, 6, 7, 8, 9, 10, 1], ALL)]
	var r := _resolve(catalogue, {}, ["charm.last_rites"], late)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], late).mult * 2.0, "the head pin down last: ×2 Mult", failures)
	var headed := [C36._report(1, ALL, ALL)]
	r = _resolve(catalogue, {}, ["charm.last_rites"], headed)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], headed).mult, "the head pin down first: nothing", failures)
	var left := [C36._report(1, [2, 3, 4, 5, 6, 7, 8, 9, 10], ALL), C36._report(2, [1], [1])]
	r = _resolve(catalogue, {}, ["charm.last_rites"], left)
	_expect(r.ok and r.category == "spare" and r.mult == _resolve(catalogue, {}, [], left).mult * 2.0, "the head pin left for roll 2: ×2 Mult", failures)

static func _second_sight(catalogue: Dictionary, failures: Array[String]) -> void:
	var spare := [C36._report(1, [1, 2, 3, 4, 5, 6, 7], ALL), C36._report(2, [8, 9, 10], [8, 9, 10])]
	var r := _resolve(catalogue, {}, ["charm.second_sight"], spare)
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], spare).pin_value + 30.0, "a spare whose second ball takes 3: +30 Value", failures)
	var faded := RivalRules.frame_context(["boss_rule.fading"], {})
	r = _resolve(catalogue, {}, ["charm.second_sight"], spare, faded)
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], spare, faded).pin_value + 30.0, "under Fading the whole +30 (a Charm's Value is not faded)", failures)
	var strike := [C36._report(1, ALL, ALL)]
	r = _resolve(catalogue, {}, ["charm.second_sight"], strike)
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], strike).pin_value, "a strike: nothing", failures)

static func _vigil(catalogue: Dictionary, failures: Array[String]) -> void:
	var open := [C36._report(1, [1, 2, 3, 4, 5, 6], ALL), C36._report(2, [7], [7, 8, 9, 10])]
	var r := _resolve(catalogue, {}, ["charm.vigil"], open)
	_expect(r.ok and r.category == "open" and r.pin_value == _resolve(catalogue, {}, [], open).pin_value + 18.0, "three pins standing: +18 Value", failures)
	var faded := RivalRules.frame_context(["boss_rule.fading"], {})
	faded["rival_rules"] = ["boss_rule.fading"] # as ThrowLab's frame context carries the rules in force
	r = _resolve(catalogue, {}, ["charm.vigil"], open, faded)
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], open, faded).pin_value + 36.0, "under Fading: +36 Value", failures)
	var hushed := RivalRules.frame_context(["boss_rule.silence"], {})
	hushed["rival_rules"] = ["boss_rule.silence"]
	r = _resolve(catalogue, {}, ["charm.vigil"], open, hushed)
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], open, hushed).pin_value + 18.0, "under another rule (Silence): +18 only", failures)
	var strike := [C36._report(1, ALL, ALL)]
	r = _resolve(catalogue, {}, ["charm.vigil"], strike, faded)
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], strike, faded).pin_value, "a strike: nothing", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"ball.wraith": "Retriggers the last pin it knocks down",
		"ball_mod.phase_coat": "passes through the first pin it meets on roll 2",
		"charm.haunting": "+4 Mult per retrigger, even one Silence stops, at most 20",
		"charm.reflection": "Copies the Charm to its left, even a frozen one",
		"charm.last_rites": "×2 Mult (the head pin fell last)",
		"charm.second_sight": "+10 Value per pin the second roll knocks down",
		"charm.vigil": "+6 Value per pin standing (under Fading)",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(text.contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	var faces := {"ball.wraith": ["Repeat last down", "Twice a roll"], "ball_mod.phase_coat": ["Phases", "Roll 2 · first pin"],
		"charm.haunting": ["+4 Mult", "Per retrigger, max 5"], "charm.reflection": ["Copies a Charm", "The one to its left"],
		"charm.last_rites": ["×2 Mult", "The head pin fell last"], "charm.second_sight": ["+10 Value", "Per pin, roll 2"],
		"charm.vigil": ["+6 Value", "Pins left, ×2 Fading"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s: %s" % [id, str(faces[id]), str(face)], failures)
