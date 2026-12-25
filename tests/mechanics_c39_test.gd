extends RefCounted
## E18-C39 (DC-SP4, batch E17-D33 and two of E17-D01): Spectral's three mastery goals
## (owner, 2026-12-11), the metrics they count and the nine items they unlock, each
## scored through the real FrameBuilder and resolver:
## - metrics: retriggers (the resolved frame's), silence_strikes, fading_spares;
## - Echo Chamber (25 retriggers across the Career): Echo Pin, Choir, Bell Tower;
## - Unbroken Silence (3 strikes under Silence in one run): Second Echo, Vow of
##   Silence, Stillness;
## - Last Light (5 spares under Fading across the Career; one run until W19-12b, G16:
##   Fading is only Wisp's, two matches of two frames a run): Ghost Ball, Ember, Wick.
## The items stayed out of every League but Spectral's own sets and fixtures
## (ContentSet.PENDING), and the goals out of the Career graph, until E22-L05 bound them.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const DivisionRun = preload("res://src/rules/division_run.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Shop = preload("res://src/rules/shop.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const C36 = preload("res://tests/mechanics_c36_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["pin.echo", "charm.choir", "charm.bell_tower", "ball_mod.second_echo", "charm.vow_of_silence", "charm.stillness", "ball.ghost", "charm.ember", "charm.wick"]
const SILENCE := "boss_rule.silence"
const FADING := "boss_rule.fading"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("spectral_c34")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0 and items[id].unlock.kind == "mastery"),
		"the nine are in the Spectral fixture's catalogue, behind their goals, implemented, offered (E22-L05)", failures)
	_pending(failures)
	_metrics(failures)
	_goals(failures)
	_reachable(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_echo_pin(catalogue, failures)
	_choir(catalogue, failures)
	_bell_tower(catalogue, failures)
	_second_echo(catalogue, failures)
	_vow(catalogue, failures)
	_stillness(catalogue, failures)
	_ghost(items, failures)
	_ember(catalogue, failures)
	_wick(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the nine validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c39: " + label)

static func _resolve(catalogue: Dictionary, pins: Dictionary, charms: Array, reports: Array, context: Dictionary = {}, extras: Dictionary = {}) -> Dictionary:
	var built := Builder.build(C36._loadout(pins, charms), catalogue, reports, extras, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	return Rules.resolve(built.frame)

## A frame context with `rule` in force, carrying the rules as ThrowLab's does.
static func _under(rule: String) -> Dictionary:
	var context := RivalRules.frame_context([rule], {})
	context["rival_rules"] = [rule]
	return context

static func _payouts(result: Dictionary) -> int:
	var n := 0
	for e in result.get("future_effects", []):
		if e.op == "payout": n += int(e.amount)
	return n

## E22-L05: Spectral is live, and its items are shared once unlocked (as Royal's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all nine are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.spectral"), "ContentSet.PENDING no longer lists Spectral", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)
	_expect(["mastery.echo_chamber", "mastery.unbroken_silence", "mastery.last_light"].all(func(g): return graph.get("objectives", []).any(func(o): return String(o.id) == g)),
		"and has the three goals (E22-L05 bound them)", failures)

## frame_stats counts what ThrowLab passes it: the frame's retriggers, a strike with
## Silence in force, a spare with Fading in force.
static func _metrics(failures: Array[String]) -> void:
	for metric in ["retriggers", "silence_strikes", "fading_spares"]:
		_expect(UnlockGraph.METRICS.get(metric, []) == ["career", "attempt"] and metric in CareerProfile.COUNTED, "%s is a Career metric, counted for the Career or a run" % metric, failures)
	var wood := {}
	for p in ALL: wood[p] = "pin.wood"
	var flat := func(_s): return false
	var strike := [C36._report(1, ALL, ALL)]
	var spare := [C36._report(1, [1, 2, 3], ALL), C36._report(2, [4, 5, 6, 7, 8, 9, 10], [4, 5, 6, 7, 8, 9, 10])]
	var stats := CareerProfile.frame_stats("strike", strike, wood, flat, "", {"retriggers": 3, "silence": true})
	_expect(int(stats.retriggers) == 3 and int(stats.silence_strikes) == 1 and int(stats.fading_spares) == 0, "a strike under Silence with three retriggers: %s" % str(stats), failures)
	stats = CareerProfile.frame_stats("spare", spare, wood, flat, "", {"silence": true, "fading": true})
	_expect(int(stats.retriggers) == 0 and int(stats.silence_strikes) == 0 and int(stats.fading_spares) == 1, "a spare under Silence and Fading counts for Fading only: %s" % str(stats), failures)
	stats = CareerProfile.frame_stats("strike", strike, wood, flat, "", {"fading": true, "retriggers": -2})
	_expect(int(stats.retriggers) == 0 and int(stats.silence_strikes) == 0 and int(stats.fading_spares) == 0, "a strike under Fading: none (and never fewer than none)", failures)
	stats = CareerProfile.frame_stats("strike", strike, wood, flat)
	_expect(int(stats.retriggers) == 0 and int(stats.silence_strikes) == 0 and int(stats.fading_spares) == 0, "no rule, no retrigger: none", failures)

static func _goals(failures: Array[String]) -> void:
	var batch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/batches/E17-D33.json"))
	var goals: Array = batch.get("mastery_goals", [])
	var by_id := {}
	for g in goals:
		by_id[g.id] = g
		_expect(UnlockGraph.METRICS.has(g.metric) and g.scope in UnlockGraph.METRICS[g.metric] and g.gates == ["gate.mastery_" + String(g.id).trim_prefix("mastery.")],
			"%s uses a known metric and opens its own gate" % g.id, failures)
	var shape := {}
	for g in goals: shape[g.id] = [g.metric, int(g.threshold), g.scope]
	_expect(shape == {"mastery.echo_chamber": ["retriggers", 25, "career"], "mastery.unbroken_silence": ["silence_strikes", 3, "attempt"], "mastery.last_light": ["fading_spares", 5, "career"]},
		"the owner's three goals: %s" % str(shape), failures)
	_expect(batch.landed.map(func(l): return l.id) == ["charm.choir", "charm.bell_tower", "ball_mod.second_echo", "charm.vow_of_silence", "charm.stillness", "charm.ember", "charm.wick"],
		"the batch lands the seven new items (the Echo Pin and Ghost Ball land in E17-D01's list)", failures)
	if by_id.size() != 3:
		return
	var at := func(league: String, practice: bool = false) -> Dictionary:
		return {"league": league, "practice": practice, "division": 2, "total": 0, "frame_score": 0}
	var stats := func(rack: Dictionary, category: String = "strike") -> Dictionary:
		return {"strikes": 1 if category == "strike" else 0, "spares": 1 if category == "spare" else 0, "retriggers": int(rack.get("retriggers", 0)),
			"silence_strikes": 1 if category == "strike" and rack.get("silence", false) else 0, "fading_spares": 1 if category == "spare" and rack.get("fading", false) else 0}
	# Echo Chamber: retriggers add up across runs.
	var career: Dictionary = CareerProfile.fresh()
	var echo: Dictionary = by_id["mastery.echo_chamber"]
	var done: Array = []
	for frame in [1, 2]:
		done.append_array(CareerProfile.bank_frame(career, 1, frame, stats.call({"retriggers": 10}), at.call("league.spectral"), [echo]).completed)
	_expect(done.is_empty(), "twenty retriggers in one run: not yet", failures)
	done = CareerProfile.bank_frame(career, 2, 1, stats.call({"retriggers": 5}), at.call("league.spectral"), [echo]).completed
	_expect(not done.is_empty() and "gate.mastery_echo_chamber" in career.unlocked, "five more in the next run: Echo Chamber complete, its gate open", failures)
	# Unbroken Silence: three strikes in the same run.
	career = CareerProfile.fresh()
	var silence: Dictionary = by_id["mastery.unbroken_silence"]
	for frame in [1, 2]:
		CareerProfile.bank_frame(career, 1, frame, stats.call({"silence": true}), at.call("league.spectral"), [silence])
	CareerProfile.bank_frame(career, 1, 3, stats.call({}), at.call("league.spectral"), [silence])
	_expect(not career.mastery.has(silence.id), "two strikes under Silence and one without: not yet", failures)
	for frame in [1, 2, 3]:
		done = CareerProfile.bank_frame(career, 2, frame, stats.call({"silence": true}), at.call("league.spectral"), [silence]).completed
		_expect(done.is_empty() == (frame < 3), "a new run starts again: complete on its third strike under Silence (frame %d)" % frame, failures)
	_expect("gate.mastery_unbroken_silence" in career.unlocked, "and opens its gate", failures)
	# Last Light: five spares under Fading across the Career (W19-12b, G16); practice
	# never counts, a spare without Fading never counts, and a new run keeps the count.
	career = CareerProfile.fresh()
	var light: Dictionary = by_id["mastery.last_light"]
	for frame in range(1, 6):
		CareerProfile.bank_frame(career, 1, frame, stats.call({"fading": true}, "spare"), at.call("league.spectral", true), [light])
	_expect(not career.mastery.has(light.id), "practice frames never count", failures)
	CareerProfile.bank_frame(career, 2, 1, stats.call({}, "spare"), at.call("league.spectral"), [light])
	for frame in range(1, 5):
		done = CareerProfile.bank_frame(career, 3, frame, stats.call({"fading": true}, "spare"), at.call("league.spectral"), [light]).completed
		_expect(done.is_empty(), "four spares under Fading in one run: not yet (frame %d)" % frame, failures)
	done = CareerProfile.bank_frame(career, 4, 1, stats.call({"fading": true}, "spare"), at.call("league.spectral"), [light]).completed
	_expect(not done.is_empty(), "the fifth, in a later run, completes it", failures)
	_expect("gate.mastery_last_light" in career.unlocked, "and opens its gate", failures)
	_expect(not CareerProfile.credit_prior_totals(career, goals) and career.mastery[light.id].career_attempt == 4,
		"loading an earned Last Light leaves the award with its original run", failures)
	var league := ContentSet.load_set("spectral")
	var run = Inventory.create(league.catalogue, league.kit.pins, league.kit.deck, int(league.kit.money))
	var shop = Shop.create(league.catalogue, 5)
	shop.unlocked = career.unlocked.duplicate()
	for id in ["charm.ember", "charm.wick", "ball.ghost"]:
		shop.division = 1
		_expect(shop.ineligibility(run.item(id), run) == ("later Division" if id == "ball.ghost" else ""),
			"%s respects its earliest Division on the next run" % id, failures)
		shop.division = 2
		_expect(shop.ineligibility(run.item(id), run).is_empty(), "%s is eligible by Division 2" % id, failures)

## W19-12b (G16): a goal counted within one run must fit the most frames that run can
## play under its rule or lane. A match ends when its target is met, so this is the
## upper bound, not what a player will see. Last Light asked five spares under Fading
## where a Spectral run has four such frames.
## W20-10 (E18-C47) adds Foundry's Under Pressure: frames under Pressure Gauge, which a
## Foundry run plays from its own League file until W20-12 binds it with its goals.
const RULE_METRICS := {"fading_spares": "boss_rule.fading", "silence_strikes": "boss_rule.silence",
	"one_and_done_strikes": "boss_rule.one_and_done", "rust_strikes": "boss_rule.rust", "two_tone_halves": "lane_condition.two_tone",
	"pressure_frames": "boss_rule.pressure_gauge"}

static func _frames_under(league: Dictionary, rule: String) -> int:
	var frames := 0
	for division in league.divisions:
		var run = DivisionRun.create(division)
		for index in division.matches.size():
			run.match_index = index
			var rules: Array = run.rules()
			if rule == "boss_rule.fading" and "boss_rule.one_and_done" in rules:
				continue # A single roll cannot produce a spare.
			if rule in rules or rule == run.current().get("lane_condition", ""):
				frames += run.frames_per_match()
	return frames

## W21-13 (E18-C54): the different seasons a run's frames come in, without a Leap Year.
static func _seasons_of(league: Dictionary) -> int:
	var seasons := {}
	var match_index := 0
	for division in league.divisions:
		var run = DivisionRun.create(division)
		for index in division.matches.size():
			run.match_index = index
			for frame in run.frames_per_match():
				seasons[Seasons.at(match_index, frame + 1)] = true
			match_index += 1
	return seasons.size()

static func _reachable(failures: Array[String]) -> void:
	var registry: Dictionary = Contracts.read_json("res://content/career/unlocks.json")
	var most := {}
	var leagues: Array = ContentSet.LEAGUES.map(func(id): return ContentSet.load_set(id))
	var foundry: Dictionary = Contracts.read_json("res://content/leagues/foundry.json")
	leagues.append({"divisions": ContentSet.assign_lanes(foundry.get("divisions", []))}) # W20-10: not live until W20-12
	var nature: Dictionary = Contracts.read_json("res://content/leagues/nature.json")
	leagues.append({"divisions": ContentSet.assign_lanes(nature.get("divisions", []))}) # W21-13: not live until W21-15
	for league in leagues:
		for metric in RULE_METRICS:
			most[metric] = maxi(int(most.get(metric, 0)), _frames_under(league, RULE_METRICS[metric]))
	most["season_strikes"] = _seasons_of(leagues[-1]) # W21-13: only distinct seasons count
	_expect(most == {"fading_spares": 4, "silence_strikes": 8, "one_and_done_strikes": 6, "rust_strikes": 6, "two_tone_halves": 14, "pressure_frames": 6, "season_strikes": 4},
		"the most frames a run plays under each rule: %s" % str(most), failures)
	var goals: Array = registry.get("objectives", []).duplicate()
	var d39: Variant = Contracts.read_json("res://content/catalogue/batches/E17-D39.json")
	goals.append_array(d39.get("mastery_goals", []) if d39 is Dictionary else []) # W20-10: Foundry's, bound at W20-12
	goals.append_array(Contracts.read_json("res://content/catalogue/batches/E17-D45.json").get("mastery_goals", [])) # W21-13: Nature's, bound at W21-15
	_expect(goals.any(func(g): return g.get("id", "") == "mastery.four_seasons"), "Nature's Four Seasons is among the goals checked", failures)
	_expect(goals.any(func(g): return g.get("id", "") == "mastery.under_pressure"), "Foundry's Under Pressure is among the goals checked", failures)
	var checked := 0
	for goal in goals:
		if goal.get("scope", "") != "attempt" or not most.has(goal.get("metric", "")):
			continue
		checked += 1
		var limit := int(most[goal.metric])
		if goal.metric == "two_tone_halves":
			limit = mini(2, limit) # Only distinct sides count.
		_expect(int(goal.threshold) <= limit,
			"%s asks %d %s in one run; a run allows %d" % [goal.id, int(goal.threshold), goal.metric, limit], failures)
	_expect(checked >= 6, "the per-run rule goals are checked (%d)" % checked, failures)

static func _echo_pin(catalogue: Dictionary, failures: Array[String]) -> void:
	var strike := [C36._report(1, ALL, ALL)]
	var plain := _resolve(catalogue, {}, [], strike)
	var first := _resolve(catalogue, {1: "pin.echo"}, [], strike)
	var third := _resolve(catalogue, {3: "pin.echo"}, [], strike)
	_expect(first.ok and first.pin_value == plain.pin_value, "down first: only its own +10, a Wood Pin's worth (%s over %s)" % [str(first.get("pin_value")), str(plain.get("pin_value"))], failures)
	_expect(third.ok and third.pin_value == plain.pin_value + 10.0, "down third: it also echoes the Wood Pin before it, +10 more (%s)" % str(third.get("pin_value")), failures)

static func _choir(catalogue: Dictionary, failures: Array[String]) -> void:
	var echo := [C36._report(1, ALL, ALL, "ball.echo")]
	var r := _resolve(catalogue, {}, ["charm.choir"], echo)
	_expect(r.ok and r.retriggers == 1 and r.pin_value == _resolve(catalogue, {}, [], echo).pin_value + 20.0, "one retrigger: +20 Value", failures)
	var many := [C36._report(1, [1, 3, 2, 5, 6, 4, 9, 8, 10, 7], ALL, "ball.spectre", [2, 4, 7, 8, 10])]
	r = _resolve(catalogue, {3: "pin.bell"}, ["charm.requiem", "charm.choir"], many)
	_expect(r.ok and r.retriggers == 6 and r.pin_value == _resolve(catalogue, {3: "pin.bell"}, ["charm.requiem"], many).pin_value + 120.0, "six retriggers: +120 Value, no cap", failures)
	r = _resolve(catalogue, {}, ["charm.choir"], echo, _under(SILENCE))
	_expect(r.ok and r.retriggers == 0 and r.pin_value == _resolve(catalogue, {}, [], echo, _under(SILENCE)).pin_value, "under Silence: nothing", failures)

static func _bell_tower(catalogue: Dictionary, failures: Array[String]) -> void:
	var echo := [C36._report(1, ALL, ALL, "ball.echo")]
	var r := _resolve(catalogue, {}, ["charm.bell_tower"], echo)
	_expect(r.ok and _payouts(r) == 1 and r.score == _resolve(catalogue, {}, [], echo).score, "one retrigger: $1 after the frame banks, no score", failures)
	var many := [C36._report(1, [1, 3, 2, 5, 6, 4, 9, 8, 10, 7], ALL, "ball.spectre", [2, 4, 7, 8, 10])]
	r = _resolve(catalogue, {}, ["charm.requiem", "charm.bell_tower"], many)
	_expect(r.ok and r.retriggers == 5 and _payouts(r) == 3, "five retriggers: $3, the cap (%d)" % _payouts(r), failures)
	r = _resolve(catalogue, {}, ["charm.bell_tower"], [C36._report(1, ALL, ALL)])
	_expect(r.ok and _payouts(r) == 0, "no retrigger: nothing", failures)

static func _second_echo(catalogue: Dictionary, failures: Array[String]) -> void:
	var echo := [C36._report(1, ALL, ALL, "ball.echo")]
	var r := _resolve(catalogue, {}, [], echo, {}, {1: ["ball_mod.second_echo"]})
	var once := _resolve(catalogue, {}, [], echo)
	_expect(r.ok and r.retriggers == 2 and C36._repeated(r).size() == 2 and C36._repeated(r)[0] == C36._repeated(r)[1] and C36._repeated(r)[0] == C36._repeated(once)[0],
		"on the Echo Ball: its repeat happens twice (%s)" % str(C36._repeated(r)), failures)
	var spare := [C36._report(1, [1, 2, 4], ALL, "ball.wraith"), C36._report(2, [3, 6], [3, 5, 6, 7, 8, 9, 10], "ball.wraith")]
	r = _resolve(catalogue, {}, [], spare, {}, {1: ["ball_mod.second_echo"], 2: ["ball_mod.second_echo"]})
	_expect(r.ok and C36._repeated(r) == [4, 4, 4, 6, 6, 6], "on the Wraith Ball (two repeats a roll since W19-12b), each roll's first repeat twice: three (%s)" % str(C36._repeated(r)), failures)
	r = _resolve(catalogue, {}, [], [C36._report(1, ALL, ALL)], {}, {1: ["ball_mod.second_echo"]})
	_expect(r.ok and r.retriggers == 0, "on a ball that repeats nothing: nothing", failures)
	r = _resolve(catalogue, {}, [], echo, _under(SILENCE), {1: ["ball_mod.second_echo"]})
	_expect(r.ok and r.retriggers == 0, "under Silence: nothing", failures)

static func _vow(catalogue: Dictionary, failures: Array[String]) -> void:
	var strike := [C36._report(1, ALL, ALL)]
	var r := _resolve(catalogue, {}, ["charm.vow_of_silence"], strike)
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], strike).pin_value + 60.0, "a strike: +60 Value", failures)
	r = _resolve(catalogue, {}, ["charm.vow_of_silence"], strike, _under(SILENCE))
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], strike, _under(SILENCE)).pin_value + 120.0, "a strike under Silence: +120 Value", failures)
	r = _resolve(catalogue, {}, ["charm.vow_of_silence"], strike, _under(FADING))
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], strike, _under(FADING)).pin_value + 60.0, "under another rule (Fading): +60 only", failures)
	var spare := [C36._report(1, [1, 2, 3], ALL), C36._report(2, [4, 5, 6, 7, 8, 9, 10], [4, 5, 6, 7, 8, 9, 10])]
	r = _resolve(catalogue, {}, ["charm.vow_of_silence"], spare, _under(SILENCE))
	_expect(r.ok and r.pin_value == _resolve(catalogue, {}, [], spare, _under(SILENCE)).pin_value, "a spare: nothing", failures)

static func _stillness(catalogue: Dictionary, failures: Array[String]) -> void:
	var straight := [C36._report(1, ALL, ALL)]
	var r := _resolve(catalogue, {}, ["charm.stillness"], straight)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], straight).mult * 1.5, "a straight strike: ×1.5 Mult", failures)
	var hooked := [C36._report(1, ALL, ALL)]
	hooked[0].launch.spin = 0.5
	r = _resolve(catalogue, {}, ["charm.stillness"], hooked)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], hooked).mult, "a curved strike: nothing", failures)
	var spare := [C36._report(1, [1, 2, 3], ALL), C36._report(2, [4, 5, 6, 7, 8, 9, 10], [4, 5, 6, 7, 8, 9, 10])]
	r = _resolve(catalogue, {}, ["charm.stillness"], spare)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], spare).mult, "a straight spare: nothing", failures)

static func _ghost(items: Dictionary, failures: Array[String]) -> void:
	var ghost: Dictionary = items["ball.ghost"]
	_expect(ghost.effects.is_empty() and ItemPhysics.roll_rules(ghost, {}, false, {}, 1) == {"phase_first": true} and ItemPhysics.roll_rules(ghost, {}, false, {}, 2) == {"phase_first": true},
		"the Ghost Ball phases through its first pin on every roll", failures)

static func _ember(catalogue: Dictionary, failures: Array[String]) -> void:
	var spare := [C36._report(1, [1, 2, 3, 4, 5, 6, 7], ALL), C36._report(2, [8, 9, 10], [8, 9, 10])]
	var r := _resolve(catalogue, {}, ["charm.ember"], spare)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], spare).mult + 9.0, "a spare whose second ball takes 3: +9 Mult", failures)
	var open := [C36._report(1, [1, 2, 3, 4, 5, 6], ALL), C36._report(2, [7], [7, 8, 9, 10])]
	r = _resolve(catalogue, {}, ["charm.ember"], open)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], open).mult, "an open frame: nothing", failures)
	var strike := [C36._report(1, ALL, ALL)]
	r = _resolve(catalogue, {}, ["charm.ember"], strike)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], strike).mult, "a strike: nothing", failures)

static func _wick(catalogue: Dictionary, failures: Array[String]) -> void:
	var spare := [C36._report(1, [1, 2, 3, 4, 5, 6, 7], ALL), C36._report(2, [8, 9, 10], [8, 9, 10])]
	var r := _resolve(catalogue, {}, ["charm.wick"], spare)
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], spare).mult * 1.5, "a spare: ×1.5 Mult", failures)
	r = _resolve(catalogue, {}, ["charm.wick"], spare, _under(FADING))
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], spare, _under(FADING)).mult * 2.25, "a spare under Fading: ×2.25 Mult", failures)
	var strike := [C36._report(1, ALL, ALL)]
	r = _resolve(catalogue, {}, ["charm.wick"], strike, _under(FADING))
	_expect(r.ok and r.mult == _resolve(catalogue, {}, [], strike, _under(FADING)).mult, "a strike: nothing", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"pin.echo": "+10 Value",
		"charm.choir": "+20 Value per retrigger",
		"charm.bell_tower": "+$1 per retrigger, at most $3",
		"ball_mod.second_echo": "first retrigger",
		"charm.vow_of_silence": "+60 Value (strike) · +60 Value (strike, under Silence)",
		"charm.stillness": "×1.50 Mult (strike, straight)",
		"charm.ember": "+3 Mult per pin the second roll knocks down (spare)",
		"charm.wick": "×1.50 Mult (spare) · ×1.50 Mult (spare, under Fading)",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(text.contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	var faces := {"pin.echo": ["Echoes a pin", "The pin before it"], "charm.choir": ["+20 Value", "Per retrigger"], "charm.bell_tower": ["+$1", "Per retrigger, max 3"],
		"ball_mod.second_echo": ["+1 Repeat", "First retrigger"], "charm.vow_of_silence": ["+60 Value", "Strike, ×2 Silence"], "charm.stillness": ["×1.5 Mult", "Strike, straight"],
		"ball.ghost": ["Phases", "Past the first pin"], "charm.ember": ["+3 Mult", "Spare: Per pin, roll 2"], "charm.wick": ["×1.5 Mult", "Spare, ×2.25 Fading"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s: %s" % [id, str(faces[id]), str(face)], failures)
