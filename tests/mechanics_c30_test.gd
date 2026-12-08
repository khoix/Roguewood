extends RefCounted
## E18-C30 (DC-R1, batch E17-D25): Royal's unlock spine, six items on E18-C29's frame
## facts, each scored through the real FrameBuilder and resolver:
## - Page Pin (initial, PROX-1 P4): copies the most Value a fallen neighbour added;
## - Throne Pin (Lord Tally's reward): +10 Value, +40 more at the head spot;
## - Herald's Call (the Herald's): ×2 Mult when the head pin is the frame's first down;
## - Regent Ball (the Duchess's): ×2 Mult on a strike; heavy, half the hook;
## - Sash (the Royal title's): +40 Value when its pin is the last to fall;
## - Bookends (the champion's, PROX-1 C3): ×2 Mult rightmost, +40 Value leftmost.
## The contract takes a rack spot for first_fallen and "self" on a pin modification, and
## refuses the spot and slot conditions on the wrong items. They stayed out of House,
## Neon and Salvage (ContentSet.PENDING) until Royal went live (E22-L04).
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["pin.page", "pin.throne", "consumable.heralds_call", "ball.regent", "pin_mod.sash", "charm.bookends"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("royal_c29")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0),
		"the six are in the Royal fixture's catalogue, implemented, and offered (E22-L04)", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_page(catalogue, failures)
	_throne(catalogue, failures)
	_herald(catalogue, failures)
	_regent(catalogue, items, failures)
	_sash(catalogue, failures)
	_bookends(catalogue, items, failures)
	_contract(failures)
	_words(items, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c30: " + label)

## A wood rack (ten Wood pins), with `pins` replacing some positions.
static func _loadout(pins: Dictionary = {}, charms: Array = [], pin_mods: Dictionary = {}) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	return {"pins": rack, "charms": charms, "pin_mods": pin_mods}

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, extras: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, extras, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

## A strike whose pins fall in `order` (the first is the frame's first pin down).
static func _strike(order: Array = ALL) -> Array:
	return [Scoring.report(1, order, ALL)]

static func _with_ball(reports: Array, ball_id: String) -> Array:
	for r in reports:
		r.launch.ball_id = ball_id
		r.roll_result.ball_id = ball_id
		r.knockdown_log.ball_id = ball_id
	return reports

## E22-L04: Royal is live, and its items are shared once unlocked (as Salvage's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all of them are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.royal"), "ContentSet.PENDING no longer lists Royal", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)

static func _page(catalogue: Dictionary, failures: Array[String]) -> void:
	var wood: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({5: "pin.page"}), _strike())
	_expect(r.ok and r.pin_value == wood.pin_value, "among Wood pins a Page at 5 copies a Wood pin's 10 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({1: "pin.throne", 2: "pin.page"}), _strike())
	_expect(r.ok and r.pin_value == wood.pin_value + 40.0 + 40.0, "beside a Throne Pin at the head the Page at 2 copies its 50 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	var copy: Array = r.get("events", []).filter(func(e): return e.get("source", "") == "pin:2" and e.has("copy_spot"))
	_expect(copy.size() == 1 and int(copy[0].copy_spot) == 1, "the copy names the pin it copied", failures)
	var alone := [Scoring.report(1, [2], ALL), Scoring.report(2, [], [1, 3, 4, 5, 6, 7, 8, 9, 10])]
	r = _resolve(catalogue, _loadout({2: "pin.page"}), alone)
	_expect(r.ok and r.pin_value == 0.0, "with no neighbour down it adds nothing (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	var dull := {"pin_value_scale": 0.5, "rival_rules": ["boss_rule.dull_pins"]}
	var dulled: Dictionary = _resolve(catalogue, _loadout(), _strike(), {}, dull)
	r = _resolve(catalogue, _loadout({1: "pin.throne", 2: "pin.page"}), _strike(), {}, dull)
	_expect(r.ok and r.pin_value == dulled.pin_value + 20.0 + 20.0, "Dull Pins halves the copy as the Page's own Value (%s)" % str(r.get("pin_value", r.get("errors"))), failures)

static func _throne(catalogue: Dictionary, failures: Array[String]) -> void:
	var wood: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({1: "pin.throne"}), _strike())
	_expect(r.ok and r.pin_value == wood.pin_value + 40.0, "a Throne Pin at the head spot adds 10 and 40 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({5: "pin.throne"}), _strike())
	_expect(r.ok and r.pin_value == wood.pin_value, "anywhere else it is Wood", failures)
	var cap := RivalRules.frame_context(["boss_rule.mult_cap"], {})
	var capped := _resolve(catalogue, _loadout({1: "pin.throne"}), _strike(), {}, cap)
	_expect(capped.ok and capped.pin_value == wood.pin_value + 40.0 and capped.score == int(capped.pin_value * capped.mult), "its Value is never capped under Mult Cap", failures)

static func _herald(catalogue: Dictionary, failures: Array[String]) -> void:
	var call := {1: ["consumable.heralds_call"]}
	var plain: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout(), _strike(), call)
	_expect(r.ok and r.mult == plain.mult * 2.0, "played with a strike led by the head pin: ×2 Mult (%s)" % str(r.get("mult", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout(), _strike([2, 1, 3, 4, 5, 6, 7, 8, 9, 10]), call)
	_expect(r.ok and r.mult == plain.mult, "led by pin 2 it pays nothing", failures)
	var late := [Scoring.report(1, [], ALL), Scoring.report(2, [1, 2, 3], ALL)]
	r = _resolve(catalogue, _loadout(), late, {2: ["consumable.heralds_call"]})
	_expect(r.ok and r.mult == _resolve(catalogue, _loadout(), late).mult * 2.0, "played with roll 2, the frame's first pin down is roll 2's head pin: ×2", failures)
	var court := RivalRules.frame_context(["boss_rule.court_order"], {})
	r = _resolve(catalogue, _loadout(), _strike(), call, court)
	_expect(r.ok and r.score == int(plain.pin_value * plain.mult * 2.0), "under Court Order a headed strike is not halved and doubles", failures)

static func _regent(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var physics: Dictionary = items["ball.regent"].get("physics", {})
	_expect(float(physics.get("spin_response", 1.0)) == 0.5 and float(physics.get("mass_scale", 1.0)) == 1.2, "the Regent Ball is heavy and hooks half as much", failures)
	var plain: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout(), _with_ball(_strike(), "ball.regent"))
	_expect(r.ok and r.mult == plain.mult * 2.0, "a strike thrown with it: ×2 Mult (%s)" % str(r.get("mult", r.get("errors"))), failures)
	var open := _with_ball([Scoring.report(1, [1, 2, 3, 4, 5, 6], ALL)], "ball.regent")
	var one := RivalRules.frame_context(["boss_rule.one_and_done"], {})
	r = _resolve(catalogue, _loadout(), open, {}, one)
	var house := _resolve(catalogue, _loadout(), [Scoring.report(1, [1, 2, 3, 4, 5, 6], ALL)], {}, one)
	_expect(r.ok and house.ok and r.mult == house.mult, "under One and Done a roll that leaves pins earns nothing from it", failures)

static func _sash(catalogue: Dictionary, failures: Array[String]) -> void:
	var wood: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({}, [], {10: "pin_mod.sash"}), _strike())
	_expect(r.ok and r.pin_value == wood.pin_value + 40.0, "a Sash on pin 10, the last to fall: +40 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({}, [], {7: "pin_mod.sash"}), _strike())
	_expect(r.ok and r.pin_value == wood.pin_value, "on pin 7, which did not fall last: nothing", failures)
	r = _resolve(catalogue, _loadout({1: "pin.throne"}, [], {1: "pin_mod.sash"}), _strike([2, 3, 4, 5, 6, 7, 8, 9, 10, 1]))
	_expect(r.ok and r.pin_value == wood.pin_value + 40.0 + 40.0, "on a Throne Pin picked off last at the head: 10 + 40 + 40", failures)
	var spare := [Scoring.report(1, [1, 2, 3, 4, 5, 6, 8, 9, 10], ALL), Scoring.report(2, [7], [7])]
	r = _resolve(catalogue, _loadout({}, [], {7: "pin_mod.sash"}), spare)
	_expect(r.ok and r.pin_value == _resolve(catalogue, _loadout(), spare).pin_value + 40.0, "a spare that picks off its pin last: +40", failures)

static func _bookends(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(int(items["charm.bookends"].limits.max_owned) == 1, "at most one Bookends is owned", failures)
	var plain: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var flat: Dictionary = _resolve(catalogue, _loadout({}, ["charm.flat_bonus"]), _strike())
	var r := _resolve(catalogue, _loadout({}, ["charm.bookends"]), _strike())
	_expect(r.ok and r.pin_value == plain.pin_value + 40.0 and r.mult == plain.mult * 2.0, "alone in the row it is both ends: +40 Value and ×2 Mult (%s)" % str(r.get("score", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({}, ["charm.bookends", "charm.flat_bonus"]), _strike())
	_expect(r.ok and r.pin_value == plain.pin_value + 40.0 and r.mult == flat.mult, "leftmost: +40 Value only", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.flat_bonus", "charm.bookends"]), _strike())
	_expect(r.ok and r.pin_value == plain.pin_value and r.mult == flat.mult * 2.0, "rightmost: ×2 Mult only, after the Charm before it", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.flat_bonus", "charm.bookends", "charm.flat_bonus"]), _strike())
	var two: Dictionary = _resolve(catalogue, _loadout({}, ["charm.flat_bonus", "charm.flat_bonus"]), _strike())
	_expect(r.ok and r.score == two.score, "in a middle slot it does nothing", failures)

## The catalogue contract: a rack spot for first_fallen, "self" on a pin modification,
## and the spot and slot conditions only on the items they belong to.
static func _contract(failures: Array[String]) -> void:
	var whole: Dictionary = Contracts.read_json("res://content/catalogue.json")
	_expect(Contracts.validate("catalogue", whole).is_empty(), "the catalogue with the six validates", failures)
	var cases := {
		"a ball naming rack spot 11 first": ["ball.regent", {"first_fallen": 11}],
		"a Charm with a rack spot (at)": ["charm.bookends", {"at": [1]}],
		"a pin with a Charm slot": ["pin.throne", {"slot": "leftmost"}],
		"a ball with \"self\" last": ["ball.regent", {"last_fallen": "self"}],
		"a Charm slot that is not an end": ["charm.bookends", {"slot": "middle"}],
	}
	for label in cases:
		var bad: Dictionary = whole.duplicate(true)
		for item in bad.items:
			if item.id == cases[label][0]:
				item.effects[0]["condition"] = cases[label][1]
		_expect(not Contracts.validate("catalogue", bad).is_empty(), "the contract refuses " + label, failures)
	var copy: Dictionary = whole.duplicate(true)
	for item in copy.items:
		if item.id == "charm.bookends": item.effects[0] = {"op": "copy_neighbour", "amount": 1, "trigger": "charm", "scope": "frame"}
	_expect(not Contracts.validate("catalogue", copy).is_empty(), "the contract refuses a copy_neighbour off a pin", failures)

## The rules text and the card faces say what each does.
static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"pin.page": "Copies the Value of its best fallen neighbour when down",
		"pin.throne": "+40 Value when down (at spot 1)",
		"consumable.heralds_call": "×2 Mult (the head pin fell first)",
		"pin_mod.sash": "+40 Value when down (fell last)",
		"charm.bookends": "×2 Mult (in the rightmost slot)",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(text.contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	var faces := {"pin.page": "Copies Value", "pin.throne": "+40 Value", "consumable.heralds_call": "×2 Mult", "ball.regent": "×2 Mult", "pin_mod.sash": "+40 Value", "charm.bookends": "×2 Mult"}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id] and not String(face.detail).is_empty(), "%s's face leads with %s: %s" % [id, faces[id], str(face)], failures)
