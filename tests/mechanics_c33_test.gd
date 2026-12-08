extends RefCounted
## E18-C33 (DC-R4, batch E17-D28): Royal's seven mastery items and the metrics of its
## three mastery goals, through the real FrameBuilder and resolver and CareerProfile:
## - Orb Ball: thrown with it, +3 Mult when the head pin falls first; hook ×0.7;
## - Chamberlain: ×1.5 Mult on a strike led by the head pin;
## - Single Combat: +100 Value on a strike under One and Done;
## - Grace: +8 Value per pin down when One and Done ends a frame open;
## - Signet Pin: +10 Value, +60 more when every neighbouring pin falls too;
## - Regalia: +25 Value per material (kind of pin) down;
## - Royal Mint: on a strike, $1 per material down, at most $3;
## - the goals: head_first (Head of the Table, 10), one_and_done_strikes (One Shot, 5),
##   crown_strikes (Crown Jewels, 1).
## They stay out of House, Neon and Salvage (ContentSet.PENDING) until E22-L04.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const LED_BY_2 := [2, 1, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["ball.orb", "charm.chamberlain", "charm.single_combat", "charm.grace", "pin.signet", "charm.regalia", "charm.royal_mint"]
const OAD := "boss_rule.one_and_done"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("royal_c29")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 0.0 and items[id].unlock.kind == "initial"),
		"the seven are in the Royal fixture's catalogue, implemented, initial and not yet offered", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_orb(catalogue, items, failures)
	_chamberlain(catalogue, failures)
	_single_combat(catalogue, failures)
	_grace(catalogue, failures)
	_signet(catalogue, failures)
	_regalia(catalogue, failures)
	_mint(catalogue, failures)
	_goals(failures)
	_words(items, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c33: " + label)

static func _loadout(pins: Dictionary = {}, charms: Array = []) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	return {"pins": rack, "charms": charms, "pin_mods": {}}

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, {}, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	result["owners"] = built.owners
	return result

static func _strike(order: Array = ALL) -> Array:
	return [Scoring.report(1, order, ALL)]

## Roll 1 felling `first`, roll 2 the rest of `down`.
static func _frame(first: Array, down: Array) -> Array:
	var standing: Array = ALL.filter(func(p): return p not in first)
	return [Scoring.report(1, first, ALL), Scoring.report(2, down.filter(func(p): return p not in first), standing)]

static func _with_ball(reports: Array, ball_id: String) -> Array:
	for r in reports:
		r.launch.ball_id = ball_id
		r.roll_result.ball_id = ball_id
		r.knockdown_log.ball_id = ball_id
	return reports

static func _oad() -> Dictionary:
	return RivalRules.frame_context([OAD], {"rival_rules": [OAD]})

## What a Charm adds to `key` over the same frame without it.
static func _gain(catalogue: Dictionary, charm: String, reports: Array, key: String, context: Dictionary = {}, pins: Dictionary = {}) -> float:
	var with := _resolve(catalogue, _loadout(pins, [charm]), reports, context)
	var without := _resolve(catalogue, _loadout(pins), reports, context)
	return float(with[key]) - float(without[key]) if with.ok and without.ok else -999.0

static func _payouts(result: Dictionary) -> int:
	var n := 0
	for e in result.get("future_effects", []):
		if e.op == "payout": n += int(e.amount)
	return n

static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(not IDS.any(func(id): return id in ids), "%s: none of the seven is in its catalogue" % set_id, failures)
	_expect(IDS.all(func(id): return id in ContentSet.PENDING.get("league.royal", [])), "ContentSet.PENDING lists the seven under Royal", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and not graph.catalogue.items.any(func(i): return i.id in IDS), "the production Career graph leaves them out", failures)
	_expect(not graph.objectives.any(func(o): return String(o.id) in ["mastery.head_of_the_table", "mastery.one_shot", "mastery.crown_jewels"]), "and no Goals board shows Royal's goals yet", failures)

static func _orb(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(float(items["ball.orb"].get("physics", {}).get("spin_response", 1.0)) == 0.7, "the Orb Ball hooks 0.7×", failures)
	var plain := _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout(), _with_ball(_strike(), "ball.orb"))
	_expect(r.ok and r.mult == plain.mult + 3.0, "a strike led by the head pin, thrown with it: +3 Mult (%s)" % str(r.get("mult", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout(), _with_ball(_strike(LED_BY_2), "ball.orb"))
	_expect(r.ok and r.mult == plain.mult, "led by pin 2: nothing", failures)
	var cap := RivalRules.frame_context(["boss_rule.mult_cap"], {})
	r = _resolve(catalogue, _loadout({}, ["charm.pin_counter", "charm.pin_counter"]), _with_ball(_strike(), "ball.orb"), cap)
	_expect(r.ok and r.mult == 20.0, "Mult Cap holds it (%s)" % str(r.get("mult")), failures)

static func _chamberlain(catalogue: Dictionary, failures: Array[String]) -> void:
	var c := "charm.chamberlain"
	var plain := _resolve(catalogue, _loadout(), _strike())
	var r := _resolve(catalogue, _loadout({}, [c]), _strike())
	_expect(r.ok and r.mult == plain.mult * 1.5, "a strike led by the head pin: ×1.5 Mult (%s)" % str(r.get("mult")), failures)
	_expect(_gain(catalogue, c, _strike(LED_BY_2), "mult") == 0.0, "a strike led by pin 2: nothing", failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3], ALL), "mult") == 0.0, "a spare led by the head pin: nothing", failures)

static func _single_combat(catalogue: Dictionary, failures: Array[String]) -> void:
	var c := "charm.single_combat"
	_expect(_gain(catalogue, c, _strike(), "pin_value", _oad()) == 100.0, "a strike under One and Done: +100 Value", failures)
	_expect(_gain(catalogue, c, _strike(), "pin_value") == 0.0, "a strike without the rule: nothing", failures)
	var open := [Scoring.report(1, [1, 2, 3], ALL)]
	_expect(_gain(catalogue, c, open, "pin_value", _oad()) == 0.0, "an open frame under it: nothing", failures)
	var lifted := RivalRules.frame_context(Tactics.active_rules([OAD], [{"kind": "second_roll"}]), {"rival_rules": Tactics.active_rules([OAD], [{"kind": "second_roll"}])})
	_expect(_gain(catalogue, c, _strike(), "pin_value", lifted) == 0.0, "nothing while Second Audience lifts the rule", failures)

static func _grace(catalogue: Dictionary, failures: Array[String]) -> void:
	var c := "charm.grace"
	var open := [Scoring.report(1, [1, 2, 3, 5, 6], ALL)]
	_expect(_gain(catalogue, c, open, "pin_value", _oad()) == 40.0, "One and Done ends a frame open with five down: +40", failures)
	_expect(_gain(catalogue, c, [Scoring.report(1, [], ALL)], "pin_value", _oad()) == 0.0, "a gutter ball: nothing", failures)
	_expect(_gain(catalogue, c, _strike(), "pin_value", _oad()) == 0.0, "a strike: nothing", failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3, 5, 6], [1, 2, 3, 5, 6]), "pin_value") == 0.0, "an open frame without the rule: nothing", failures)

static func _signet(catalogue: Dictionary, failures: Array[String]) -> void:
	var wood := _resolve(catalogue, _loadout(), _frame([1, 2, 3], [1, 2, 3]))
	var r := _resolve(catalogue, _loadout({1: "pin.signet"}), _frame([1, 2, 3], [1, 2, 3]))
	_expect(r.ok and r.pin_value == wood.pin_value + 60.0, "at the head with 2 and 3 down: 70 where Wood adds 10 (%s)" % str(r.get("pin_value")), failures)
	r = _resolve(catalogue, _loadout({1: "pin.signet"}), _frame([1, 2], [1, 2]))
	_expect(r.ok and r.pin_value == _resolve(catalogue, _loadout(), _frame([1, 2], [1, 2])).pin_value, "with pin 3 standing: Wood's 10", failures)
	var around := [2, 3, 4, 5, 6, 8, 9]
	r = _resolve(catalogue, _loadout({5: "pin.signet"}), _frame(around, around))
	_expect(r.ok and r.pin_value == _resolve(catalogue, _loadout(), _frame(around, around)).pin_value + 60.0, "at 5 with all six neighbours down: +60", failures)
	var short := [2, 3, 4, 5, 6, 8]
	r = _resolve(catalogue, _loadout({5: "pin.signet"}), _frame(short, short))
	_expect(r.ok and r.pin_value == _resolve(catalogue, _loadout(), _frame(short, short)).pin_value, "at 5 with 9 standing: nothing more", failures)

static func _regalia(catalogue: Dictionary, failures: Array[String]) -> void:
	var c := "charm.regalia"
	var rich := {1: "pin.ruby", 2: "pin.gold", 3: "pin.gold", 7: "pin.marble"}
	_expect(_gain(catalogue, c, _strike(), "pin_value") == 25.0, "an all-Wood strike: one material, +25", failures)
	_expect(_gain(catalogue, c, _strike(), "pin_value", {}, rich) == 100.0, "Wood, Ruby, Gold and Marble down: +100 (two Golds count once)", failures)
	_expect(_gain(catalogue, c, _frame([4, 5, 6], [4, 5, 6]), "pin_value", {}, rich) == 25.0, "only Wood down: +25", failures)
	var cap := RivalRules.frame_context(["boss_rule.mult_cap"], {})
	_expect(_gain(catalogue, c, _strike(), "pin_value", cap, rich) == 100.0, "Value: Mult Cap leaves it whole", failures)

static func _mint(catalogue: Dictionary, failures: Array[String]) -> void:
	var c := "charm.royal_mint"
	var rich := {1: "pin.ruby", 2: "pin.gold", 7: "pin.marble"}
	var r := _resolve(catalogue, _loadout({}, [c]), _strike())
	_expect(r.ok and _payouts(r) == 1, "an all-Wood strike: $1 (%d)" % _payouts(r), failures)
	r = _resolve(catalogue, _loadout(rich, [c]), _strike())
	var gold := _payouts(_resolve(catalogue, _loadout(rich), _strike()))
	_expect(r.ok and _payouts(r) - gold == 3, "four materials on a strike: $3, the cap (%d over the Gold Pin's own)" % (_payouts(r) - gold), failures)
	r = _resolve(catalogue, _loadout(rich, [c]), _frame([1, 2, 3], ALL))
	_expect(r.ok and _payouts(r) == _payouts(_resolve(catalogue, _loadout(rich), _frame([1, 2, 3], ALL))), "a spare: nothing", failures)

static func _goals(failures: Array[String]) -> void:
	var curved := func(_s): return false
	var strike := _strike()
	var wood := {}
	for p in ALL: wood[p] = "pin.wood"
	var jewels: Dictionary = wood.duplicate()
	jewels[1] = "pin.throne"
	jewels[7] = "pin.ruby"
	jewels[10] = "pin.gold"
	var stats := CareerProfile.frame_stats("strike", strike, jewels, curved, "", {"first_fallen": 1, "single_roll": true})
	_expect(int(stats.head_first) == 1 and int(stats.one_and_done_strikes) == 1 and int(stats.crown_strikes) == 1, "a headed strike under One and Done with the three jewels counts for all three: %s" % str(stats), failures)
	stats = CareerProfile.frame_stats("open", [Scoring.report(1, [1, 2], ALL)], jewels, curved, "", {"first_fallen": 1, "single_roll": true})
	_expect(int(stats.head_first) == 1 and int(stats.one_and_done_strikes) == 0 and int(stats.crown_strikes) == 0, "an open frame led by the head pin counts for Head of the Table only", failures)
	var two_jewels: Dictionary = jewels.duplicate()
	two_jewels[10] = "pin.wood"
	stats = CareerProfile.frame_stats("strike", _strike(LED_BY_2), two_jewels, curved, "", {"first_fallen": 2, "single_roll": false})
	_expect(int(stats.head_first) == 0 and int(stats.one_and_done_strikes) == 0 and int(stats.crown_strikes) == 0, "led by pin 2, no rule, no Gold Pin: none", failures)
	stats = CareerProfile.frame_stats("strike", strike, wood, curved, "", {})
	_expect(int(stats.head_first) == 0, "without a first pin reported, Head of the Table does not count", failures)
	var batch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/batches/E17-D28.json"))
	var goals: Array = batch.get("mastery_goals", [])
	_expect(goals.size() == 3 and goals.all(func(g): return UnlockGraph.METRICS.has(g.metric) and g.scope in UnlockGraph.METRICS[g.metric] and g.scope == "attempt"),
		"the three goals use known metrics, one run each", failures)
	var thresholds := {}
	for g in goals: thresholds[g.id] = int(g.threshold)
	_expect(thresholds == {"mastery.head_of_the_table": 10, "mastery.one_shot": 5, "mastery.crown_jewels": 1}, "the approved thresholds: %s" % str(thresholds), failures)
	var landed: Array = batch.landed.map(func(l): return l.id)
	_expect(landed == IDS, "the batch lands the seven: %s" % str(landed), failures)
	# Banked through CareerProfile: One Shot completes on the fifth strike and opens its gate.
	var career: Dictionary = CareerProfile.fresh()
	var shot: Dictionary = goals.filter(func(g): return g.id == "mastery.one_shot").front()
	for frame in range(1, 6):
		var out := CareerProfile.bank_frame(career, 1, frame, CareerProfile.frame_stats("strike", strike, wood, curved, "", {"first_fallen": 1, "single_roll": true}),
			{"league": "league.royal", "practice": false, "division": 3, "total": 0, "frame_score": 0}, [shot])
		_expect(out.completed.is_empty() == (frame < 5), "One Shot completes on the fifth strike under One and Done (frame %d)" % frame, failures)
	_expect("gate.mastery_one_shot" in career.unlocked, "and opens its gate", failures)
	var head: Dictionary = goals.filter(func(g): return g.id == "mastery.head_of_the_table").front()
	career = CareerProfile.fresh()
	for frame in range(1, 11):
		CareerProfile.bank_frame(career, 7, frame, CareerProfile.frame_stats("open", [Scoring.report(1, [1], ALL)], wood, curved, "", {"first_fallen": 1}),
			{"league": "league.royal", "practice": true, "division": 1, "total": 0, "frame_score": 0}, [head])
	_expect(not career.mastery.has(head.id), "practice frames never count toward a goal", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var names := {}
	for id in items: names[id] = items[id].name
	var texts := {
		"ball.orb": "+3 Mult (the head pin fell first) · hook ×0.7",
		"charm.chamberlain": "×1.50 Mult (strike, the head pin fell first)",
		"charm.single_combat": "+100 Value (strike, under One and Done)",
		"charm.grace": "+8 Value per pin down (open, under One and Done)",
		"pin.signet": "+60 Value when down (every neighbouring pin down)",
		"charm.regalia": "+25 Value per material down",
		"charm.royal_mint": "+$1 per material down, at most $3 (strike)",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id], names)
		_expect(text.contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	var faces := {"ball.orb": ["+3 Mult", "Head pin first"], "charm.chamberlain": ["×1.5 Mult", "Headed strike"], "pin.signet": ["+60 Value", "Neighbours all down"],
		"charm.grace": ["+8 Value", "Per pin, open frame"], "charm.royal_mint": ["+$1", "Per material, strike"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face: %s" % [id, str(face)], failures)
