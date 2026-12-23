extends RefCounted
## E18-C36 (DC-SP1, batch E17-D30): Spectral's unlock spine, six items on E18-C35's
## primitives, each scored through the real FrameBuilder and resolver:
## - Revenant Ball (the Hush's reward): on a spare, roll 1's first three pins down again;
## - Frost Pin (the Winter Widow's): +10 Value, +30 more when roll 2 knocks it down;
## - Phantom Pin (Wisp's): +50 Value; the ball passes through it (physics `phantom`);
## - Requiem (the champion's): the frame's first and last pins down again;
## - Spectre Ball (the title's): each pin it knocks down itself again, at most three; light;
## - Bell Pin (the title's): +10 Value, and the next pin down after it again.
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
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["ball.revenant", "pin.frost", "pin.phantom", "charm.requiem", "ball.spectre", "pin.bell"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("spectral_c34")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0),
		"the six are in the Spectral fixture's catalogue, implemented, offered (E22-L05)", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_revenant(catalogue, failures)
	_frost(catalogue, failures)
	_phantom(catalogue, items, failures)
	_requiem(catalogue, failures)
	_spectre(catalogue, items, failures)
	_bell(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the six validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c36: " + label)

static func _loadout(pins: Dictionary = {}, charms: Array = []) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	return {"pins": rack, "charms": charms}

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, {}, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

## A roll whose pins fall in `order`; those in `by_pins` were knocked down by other pins.
static func _report(index: int, order: Array, racked: Array, ball_id: String = "ball.house", by_pins: Array = []) -> Dictionary:
	var r := Scoring.report(index, order, racked)
	var knocked: Array = r.knockdown_log.knockdowns
	for i in knocked.size():
		if int(knocked[i].position) in by_pins and i > 0:
			knocked[i].cause = "pin"
			knocked[i].source_position = int(knocked[i - 1].position)
			knocked[i].chain_depth = 2
	r.launch.ball_id = ball_id
	r.roll_result.ball_id = ball_id
	r.knockdown_log.ball_id = ball_id
	return r

static func _repeated(result: Dictionary) -> Array:
	return result.get("events", []).filter(func(e): return int(e.get("repeat", 0)) > 0).map(func(e): return int(String(e.source).trim_prefix("pin:")))

## E22-L05: Spectral is live, and its items are shared once unlocked (as Royal's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all six are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.spectral"), "ContentSet.PENDING no longer lists Spectral", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)

static func _revenant(catalogue: Dictionary, failures: Array[String]) -> void:
	var spare := [_report(1, [5, 2, 4, 8, 9, 1, 3], ALL), _report(2, [6, 10, 7], [6, 7, 10], "ball.revenant")]
	var r := _resolve(catalogue, _loadout(), spare)
	var plain := _resolve(catalogue, _loadout(), [_report(1, [5, 2, 4, 8, 9, 1, 3], ALL), _report(2, [6, 10, 7], [6, 7, 10])])
	_expect(r.ok and r.category == "spare" and _repeated(r) == [2, 4, 5] and r.pin_value == plain.pin_value + 30.0,
		"a spare thrown with it: roll 1's first three pins down (5, 2, 4) again, +30 (%s)" % str(_repeated(r)), failures)
	var open := _resolve(catalogue, _loadout(), [_report(1, [5, 2, 4], ALL), _report(2, [6], [1, 3, 6, 7, 8, 9, 10], "ball.revenant")])
	_expect(open.ok and _repeated(open).is_empty(), "an open frame: nothing", failures)
	var strike := _resolve(catalogue, _loadout(), [_report(1, ALL, ALL, "ball.revenant")])
	_expect(strike.ok and _repeated(strike).is_empty(), "a strike: nothing", failures)
	var hushed := _resolve(catalogue, _loadout(), spare, RivalRules.frame_context(["boss_rule.silence"], {}))
	_expect(hushed.ok and hushed.pin_value == plain.pin_value, "Silence stops it", failures)

static func _frost(catalogue: Dictionary, failures: Array[String]) -> void:
	var late := [_report(1, [1, 2, 3, 4, 5, 6], ALL), _report(2, [7, 8, 9, 10], [7, 8, 9, 10])]
	var wood := _resolve(catalogue, _loadout(), late)
	var r := _resolve(catalogue, _loadout({7: "pin.frost"}), late)
	_expect(r.ok and r.pin_value == wood.pin_value + 30.0, "knocked down by roll 2: 10 + 30 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({1: "pin.frost"}), late)
	_expect(r.ok and r.pin_value == wood.pin_value, "by roll 1: Wood", failures)
	var faded := RivalRules.frame_context(["boss_rule.fading"], {})
	r = _resolve(catalogue, _loadout({7: "pin.frost"}), late, faded)
	_expect(r.ok and r.pin_value == _resolve(catalogue, _loadout(), late, faded).pin_value + 30.0, "under Fading it keeps its whole 40 (roll 2 took it)", failures)

static func _phantom(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(bool(items["pin.phantom"].physics.get("phantom", false)) and ItemPhysics.profiles(catalogue, {4: "pin.phantom"}).pins[4].get("phantom", false),
		"the ball passes through it (physics `phantom`, in the lane's profile)", failures)
	var wood := _resolve(catalogue, _loadout(), [_report(1, ALL, ALL)])
	var r := _resolve(catalogue, _loadout({4: "pin.phantom"}), [_report(1, ALL, ALL)])
	_expect(r.ok and r.pin_value == wood.pin_value + 40.0, "when it falls: +50 Value (40 over Wood)", failures)

static func _requiem(catalogue: Dictionary, failures: Array[String]) -> void:
	var order := [3, 1, 2, 5, 4, 6, 8, 9, 7, 10]
	var wood := _resolve(catalogue, _loadout(), [_report(1, order, ALL)])
	var r := _resolve(catalogue, _loadout({}, ["charm.requiem"]), [_report(1, order, ALL)])
	_expect(r.ok and _repeated(r) == [3, 10] and r.pin_value == wood.pin_value + 20.0, "the frame's first (3) and last (10) pins down again (%s)" % str(_repeated(r)), failures)
	var frozen := RivalRules.frame_context(["boss_rule.charm_freeze"], {})
	r = _resolve(catalogue, _loadout({}, ["charm.requiem", "charm.flat_bonus"]), [_report(1, order, ALL)], frozen)
	_expect(r.ok and _repeated(r).is_empty(), "frozen in the leftmost slot, nothing", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.flat_bonus", "charm.requiem"]), [_report(1, order, ALL)], frozen)
	_expect(r.ok and _repeated(r) == [3, 10], "in the second slot under Charm Freeze, both", failures)
	var one := _resolve(catalogue, _loadout({}, ["charm.requiem"]), [_report(1, [5], ALL), _report(2, [], [1, 2, 3, 4, 6, 7, 8, 9, 10])])
	_expect(one.ok and _repeated(one) == [5, 5], "one pin down is first and last: twice", failures)

static func _spectre(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(is_equal_approx(float(items["ball.spectre"].physics.mass_scale), 0.85), "the Spectre Ball is light (0.85)", failures)
	var strike := [_report(1, [1, 3, 2, 5, 6, 4, 9, 8, 10, 7], ALL, "ball.spectre", [2, 4, 7, 8, 10])]
	var r := _resolve(catalogue, _loadout(), strike)
	_expect(r.ok and _repeated(r) == [1, 3, 5], "the first three pins it hit itself (1, 3, 5; not 6 or 9, nor pins felled by pins) again (%s)" % str(_repeated(r)), failures)
	var two := [_report(1, [1, 2, 4], ALL, "ball.spectre", [2, 4]), _report(2, [3, 6], [3, 5, 6, 7, 8, 9, 10], "ball.spectre", [6])]
	r = _resolve(catalogue, _loadout(), two)
	_expect(r.ok and _repeated(r) == [1, 3], "each roll its own: 1 from roll 1, 3 from roll 2", failures)
	var steps: Array = ScoreLog.steps(r, r.frame, {"ball.spectre": "Spectre Ball", "pin.wood": "Wood Pin"}, Builder.build(_loadout(), catalogue, two).owners).map(func(s): return String(s.text))
	_expect(steps.any(func(l): return l.contains("retrigger 1 · Roll 2 Spectre Ball")), "the log names the roll and the ball: %s" % str(steps), failures)

static func _bell(catalogue: Dictionary, failures: Array[String]) -> void:
	var r := _resolve(catalogue, _loadout({3: "pin.bell"}), [_report(1, [1, 3, 2, 4, 5, 6, 7, 8, 9, 10], ALL)])
	_expect(r.ok and _repeated(r) == [2], "the next pin down after it (2) again (%s)" % str(_repeated(r)), failures)
	r = _resolve(catalogue, _loadout({10: "pin.bell"}), [_report(1, ALL, ALL)])
	_expect(r.ok and _repeated(r).is_empty(), "down last, nothing", failures)
	r = _resolve(catalogue, _loadout({3: "pin.bell"}), [_report(1, [1, 3], ALL), _report(2, [2], [2, 4, 5, 6, 7, 8, 9, 10])])
	_expect(r.ok and _repeated(r) == [2], "the next pin may fall to roll 2", failures)
	var built := Builder.build(_loadout({3: "pin.bell"}), catalogue, [_report(1, [1, 3, 2, 4, 5, 6, 7, 8, 9, 10], ALL)])
	var steps: Array = ScoreLog.steps(Rules.resolve(built.frame), built.frame, {"pin.bell": "Bell Pin", "pin.wood": "Wood Pin"}, built.owners).map(func(s): return String(s.text))
	_expect(steps.any(func(l): return l.contains("Pin 2 Wood Pin +10 Value (retrigger 1 · Pin 3 Bell Pin)")), "the log names the Bell Pin: %s" % str(steps), failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"ball.revenant": "Retriggers up to 3 pins the first roll knocked down (spare)",
		"pin.frost": "+30 Value when down (knocked down by roll 2)",
		"pin.phantom": "The ball passes through it. Only pins can fell it",
		"charm.requiem": "Retriggers the frame's last pin down",
		"ball.spectre": "Retriggers each pin it knocks down directly, at most 3",
		"pin.bell": "Retriggers the next pin down after it",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(text.contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	var faces := {"ball.revenant": "Repeat roll 1", "pin.frost": "+30 Value", "pin.phantom": "+50 Value", "charm.requiem": "Repeat first", "ball.spectre": "Repeat each hit", "pin.bell": "Repeat next down"} # W19-9b: the Frost Pin leads with its roll-2 bonus
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id] and not String(face.detail).is_empty(), "%s's face leads with %s: %s" % [id, faces[id], str(face)], failures)
