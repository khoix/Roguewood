extends RefCounted
## E18-C31 (DC-R2, batch E17-D26 and Spearhead from E17-D04): Royal's opening pool,
## each scored through the real FrameBuilder and resolver:
## - Marble Pin: +35 Value when it falls; 1.8× mass;
## - Coffer Pin: +5 Value, and +5 for every $5 held before the frame, at most +50 more
##   (the new per count `money`, from frame context `money`);
## - Scepter Ball: +30 Value when the head pin is the frame's first pin down; hook ×0.6;
## - Spearhead (pin modification): +30 Value when its pin is the frame's first down;
## - Precedence: +5 Mult when the head pin falls first;
## - Heirloom: +60 Value, −2 Mult (never below 1);
## - Coronation: ×1.5 Mult on a strike, ×2 more under One and Done.
## E22-L04 made Royal live: they are in every production catalogue, shared once unlocked.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["pin.marble", "pin.coffer", "ball.scepter", "pin_mod.spearhead", "charm.precedence", "charm.heirloom", "charm.coronation"]
const LED_BY_2 := [2, 1, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("royal_c29")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0 and items[id].unlock.kind == "initial"),
		"the seven are in the Royal fixture's catalogue, implemented, initial and offered (E22-L04)", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_marble(catalogue, items, failures)
	_coffer(catalogue, failures)
	_scepter(catalogue, items, failures)
	_spearhead(catalogue, items, failures)
	_precedence(catalogue, failures)
	_heirloom(catalogue, failures)
	_coronation(catalogue, failures)
	_contract(failures)
	_words(items, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c31: " + label)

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

static func _marble(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(float(items["pin.marble"].get("physics", {}).get("mass_scale", 1.0)) == 1.8, "the Marble Pin is 1.8× heavy", failures)
	var wood: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({5: "pin.marble"}), _strike())
	_expect(r.ok and r.pin_value == wood.pin_value + 25.0, "a fallen Marble Pin adds 35 where Wood adds 10 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	var stood := [Scoring.report(1, [1, 2, 3, 4, 6, 7, 8, 9, 10], ALL), Scoring.report(2, [], [5])]
	r = _resolve(catalogue, _loadout({5: "pin.marble"}), stood)
	_expect(r.ok and r.pin_value == _resolve(catalogue, _loadout(), stood).pin_value, "standing it adds nothing", failures)

static func _coffer(catalogue: Dictionary, failures: Array[String]) -> void:
	var wood: Dictionary = _resolve(catalogue, _loadout(), _strike())
	# Money held -> the Coffer Pin's Value (5 base, +5 per whole $5, at most +50 more).
	var cases := {0: 5.0, 4: 5.0, 5: 10.0, 23: 25.0, 50: 55.0, 500: 55.0}
	for money in cases:
		var r := _resolve(catalogue, _loadout({3: "pin.coffer"}), _strike(), {}, {"money": money})
		_expect(r.ok and r.pin_value == wood.pin_value - 10.0 + cases[money], "with $%d held a Coffer Pin adds %d (%s)" % [money, int(cases[money]), str(r.get("pin_value", r.get("errors")))], failures)
	var two := _resolve(catalogue, _loadout({3: "pin.coffer", 6: "pin.coffer"}), _strike(), {}, {"money": 30})
	_expect(two.ok and two.pin_value == wood.pin_value - 20.0 + 70.0, "two Coffer Pins each count the same purse", failures)
	var cap := RivalRules.frame_context(["boss_rule.mult_cap"], {"money": 50})
	var capped := _resolve(catalogue, _loadout({3: "pin.coffer"}, ["charm.pin_counter", "charm.pin_counter", "charm.pin_counter"]), _strike(), {}, cap)
	_expect(capped.ok and capped.mult == float(RivalRules.MULT_CAP) and capped.pin_value == wood.pin_value + 45.0, "under Mult Cap its Value is uncapped (%s)" % str(capped.get("pin_value", capped.get("errors"))), failures)
	var events: Array = capped.get("events", []).filter(func(e): return e.get("per", "") == "money")
	_expect(events.size() == 1 and int(events[0].count) == 10 and int(events[0].per_every) == 5, "the log's event counts ten steps of $5", failures)

static func _scepter(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(float(items["ball.scepter"].get("physics", {}).get("spin_response", 1.0)) == 0.6, "the Scepter Ball hooks 0.6×", failures)
	var plain: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout(), _with_ball(_strike(), "ball.scepter"))
	_expect(r.ok and r.pin_value == plain.pin_value + 30.0, "a strike led by the head pin, thrown with it: +30 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout(), _with_ball(_strike(LED_BY_2), "ball.scepter"))
	_expect(r.ok and r.pin_value == plain.pin_value, "led by pin 2: nothing", failures)
	var court := RivalRules.frame_context(["boss_rule.court_order"], {})
	r = _resolve(catalogue, _loadout(), _with_ball(_strike(), "ball.scepter"), {}, court)
	_expect(r.ok and r.pin_value == plain.pin_value + 30.0, "under Court Order a headed strike keeps its full Value and the +30", failures)

static func _spearhead(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(int(items["pin_mod.spearhead"].earliest_division) == 2, "Spearhead is offered from Division 2", failures)
	var wood: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({}, [], {1: "pin_mod.spearhead"}), _strike())
	_expect(r.ok and r.pin_value == wood.pin_value + 30.0, "on the head pin, which fell first: +30 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({}, [], {1: "pin_mod.spearhead"}), _strike(LED_BY_2))
	_expect(r.ok and r.pin_value == wood.pin_value, "on the head pin when pin 2 fell first: nothing", failures)
	r = _resolve(catalogue, _loadout({}, [], {2: "pin_mod.spearhead"}), _strike(LED_BY_2))
	_expect(r.ok and r.pin_value == wood.pin_value + 30.0, "on pin 2, which fell first: +30", failures)
	var late := [Scoring.report(1, [], ALL), Scoring.report(2, [3, 1, 2], ALL)]
	r = _resolve(catalogue, _loadout({}, [], {3: "pin_mod.spearhead"}), late)
	_expect(r.ok and r.pin_value == _resolve(catalogue, _loadout(), late).pin_value + 30.0, "after a gutter ball, on roll 2's first pin down: +30", failures)
	var dull := {"pin_value_scale": 0.5, "rival_rules": ["boss_rule.dull_pins"]}
	r = _resolve(catalogue, _loadout({}, [], {1: "pin_mod.spearhead"}), _strike(), {}, dull)
	_expect(r.ok and r.pin_value == _resolve(catalogue, _loadout(), _strike(), {}, dull).pin_value + 15.0, "Dull Pins halves it as its pin's Value", failures)

static func _precedence(catalogue: Dictionary, failures: Array[String]) -> void:
	var plain: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({}, ["charm.precedence"]), _strike())
	_expect(r.ok and r.mult == plain.mult + 5.0, "the head pin first: +5 Mult (%s)" % str(r.get("mult", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({}, ["charm.precedence"]), _strike(LED_BY_2))
	_expect(r.ok and r.mult == plain.mult, "pin 2 first: nothing", failures)
	var open := [Scoring.report(1, [1, 2, 4], ALL), Scoring.report(2, [], [3, 5, 6, 7, 8, 9, 10])]
	r = _resolve(catalogue, _loadout({}, ["charm.precedence"]), open)
	_expect(r.ok and r.mult == _resolve(catalogue, _loadout(), open).mult + 5.0, "an open frame led by the head pin pays too", failures)

static func _heirloom(catalogue: Dictionary, failures: Array[String]) -> void:
	var plain: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({}, ["charm.heirloom"]), _strike())
	_expect(r.ok and r.pin_value == plain.pin_value + 60.0 and r.mult == plain.mult - 2.0, "a strike: +60 Value, −2 Mult (%s)" % str(r.get("score", r.get("errors"))), failures)
	var open := [Scoring.report(1, [1, 2], ALL), Scoring.report(2, [], [3, 4, 5, 6, 7, 8, 9, 10])]
	r = _resolve(catalogue, _loadout({}, ["charm.heirloom"]), open)
	_expect(r.ok and r.mult == 1.0 and r.pin_value == _resolve(catalogue, _loadout(), open).pin_value + 60.0, "an open frame at Mult 1 stays at 1 (%s)" % str(r.get("mult", r.get("errors"))), failures)
	var cap := RivalRules.frame_context(["boss_rule.mult_cap"], {})
	var counters := ["charm.pin_counter", "charm.pin_counter", "charm.pin_counter"]
	var without := _resolve(catalogue, _loadout({}, counters), _strike(), {}, cap)
	r = _resolve(catalogue, _loadout({}, counters + ["charm.heirloom"]), _strike(), {}, cap)
	_expect(r.ok and without.ok and r.mult == float(RivalRules.MULT_CAP) and without.mult == float(RivalRules.MULT_CAP) and r.score == int((without.pin_value + 60.0) * RivalRules.MULT_CAP), "under Mult Cap the lost Mult was over the cap: +60 Value, nothing lost", failures)

static func _coronation(catalogue: Dictionary, failures: Array[String]) -> void:
	var plain: Dictionary = _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({}, ["charm.coronation"]), _strike())
	_expect(r.ok and r.mult == plain.mult * 1.5, "a strike: ×1.5 Mult (%s)" % str(r.get("mult", r.get("errors"))), failures)
	# The game's context names the rules in force (ThrowLab.frame_context), as here.
	var one := RivalRules.frame_context(["boss_rule.one_and_done"], {"rival_rules": ["boss_rule.one_and_done"]})
	r = _resolve(catalogue, _loadout({}, ["charm.coronation"]), _strike(), {}, one)
	_expect(r.ok and r.mult == plain.mult * 3.0, "a strike under One and Done: ×3 Mult (%s)" % str(r.get("mult", r.get("errors"))), failures)
	var leave := [Scoring.report(1, [1, 2, 3, 4, 5], ALL)]
	r = _resolve(catalogue, _loadout({}, ["charm.coronation"]), leave, {}, one)
	_expect(r.ok and r.mult == _resolve(catalogue, _loadout(), leave, {}, one).mult, "a roll that leaves pins under One and Done: nothing", failures)
	var spare := [Scoring.report(1, [1, 2, 3], ALL), Scoring.report(2, [4, 5, 6, 7, 8, 9, 10], [4, 5, 6, 7, 8, 9, 10])]
	r = _resolve(catalogue, _loadout({}, ["charm.coronation"]), spare)
	_expect(r.ok and r.mult == _resolve(catalogue, _loadout(), spare).mult, "a spare: nothing", failures)

## The money count: the catalogue and its schema take `money`; a frame's context money is
## whole dollars; a payout per money still needs a cap.
static func _contract(failures: Array[String]) -> void:
	var whole: Dictionary = Contracts.read_json("res://content/catalogue.json")
	_expect(Contracts.validate("catalogue", whole).is_empty(), "the catalogue with the seven validates", failures)
	var bad: Dictionary = whole.duplicate(true)
	for item in bad.items:
		if item.id == "pin.coffer": item.effects[1]["per"] = "money:pin.wood"
	_expect(not Contracts.validate("catalogue", bad).is_empty(), "the contract refuses money:<id>", failures)
	bad = whole.duplicate(true)
	for item in bad.items:
		if item.id == "pin.coffer": item.effects[1] = {"op": "payout", "amount": 1, "trigger": "fallen", "scope": "frame", "per": "money"}
	_expect(not Contracts.validate("catalogue", bad).is_empty(), "the contract refuses an uncapped payout per money", failures)
	var frame := {"schema_version": 2, "pins": [], "rolls": [], "charms": [], "context": {"money": -1}}
	_expect(Rules.validate(frame).any(func(e): return String(e).contains("context.money")), "a frame refuses negative money", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var names := {}
	for id in items: names[id] = items[id].name
	var texts := {
		"pin.marble": "+35 Value when down",
		"pin.coffer": "+5 Value for every $5 held, at most 50 when down",
		"ball.scepter": "+30 Value (the head pin fell first)",
		"pin_mod.spearhead": "+30 Value when down (fell first)",
		"charm.precedence": "+5 Mult (the head pin fell first)",
		"charm.heirloom": "−2 Mult, never below 1,",
		"charm.coronation": "×1.50 Mult (strike) · ×2 Mult (strike, under One and Done)",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id], names)
		_expect(text.contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	var faces := {"pin.marble": "+35 Value", "pin.coffer": "+5 Value", "ball.scepter": "+30 Value", "pin_mod.spearhead": "+30 Value",
		"charm.precedence": "+5 Mult", "charm.heirloom": "+60 Value", "charm.coronation": "×1.5 Mult"}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id] and not String(face.detail).is_empty(), "%s's face leads with %s: %s" % [id, faces[id], str(face)], failures)
