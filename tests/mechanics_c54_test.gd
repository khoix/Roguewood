extends RefCounted
## E18-C54 (DC-NA4, W21-13, batch E17-D45): Nature's three mastery goals, the metrics they
## count and the four items they unlock:
## - metrics: honeyed_pins (the honeyed pins a frame knocked down), regrown_pins (the
##   regrown pins it knocked down again), both as the resolved frame counts them, and
##   season_strikes (the different seasons struck in, within one run);
## - Beekeeper (40 honeyed pins across the Career): the Queen Bee;
## - Second Growth (25 regrown pins across the Career): Compost;
## - Four Seasons (a strike in every season of one run): the Cicada Pin and Evergreen.
## The items' rules are E18-C50's, tested on its fixtures; here each carries them exactly.
## They stayed out of every League but Nature's own sets and fixtures
## (ContentSet.PENDING), and the goals out of the Career graph, until E22-L07 bound them.
## J03C54 plays the items and completes the goals in the real game.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const Authored = preload("res://src/content/authored_batches.gd")
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const C48 = preload("res://tests/mechanics_c48_test.gd")
const C50 = preload("res://tests/mechanics_c50_test.gd")
const C52 = preload("res://tests/mechanics_c52_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["pin.cicada", "pin_mod.evergreen", "charm.queen_bee", "charm.compost"]
const GATE_OF := {"pin.cicada": "gate.mastery_four_seasons", "pin_mod.evergreen": "gate.mastery_four_seasons", "charm.queen_bee": "gate.mastery_beekeeper", "charm.compost": "gate.mastery_second_growth"}
## Each goal: its metric, threshold, scope and the items it unlocks (the approved plan).
const GOALS := {"mastery.beekeeper": ["honeyed_pins", 40, "career", ["charm.queen_bee"]],
	"mastery.second_growth": ["regrown_pins", 25, "career", ["charm.compost"]],
	"mastery.four_seasons": ["season_strikes", 4, "attempt", ["pin.cicada", "pin_mod.evergreen"]]}

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("nature_c54")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and not items[id].completeness.integrated and float(items[id].pool_weight) == 1.0 and items[id].unlock == {"kind": "mastery", "prerequisites": [GATE_OF[id]]}),
		"the four are in the Nature fixture's catalogue (J03C54), implemented, behind their goals, at shop weight 1: %s" % str(content.errors), failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_pending(items, failures)
	_twins(items, failures)
	_metrics(failures)
	_facts(catalogue, failures)
	_goals(items, failures)
	_follows(failures)
	_items(catalogue, items, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the four validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c54: " + label)

## W21-15 (E22-L07): Nature is live, and its items are shared once unlocked (as Foundry's).
static func _pending(items: Dictionary, failures: Array[String]) -> void:
	for set_id in ContentSet.LEAGUES + ["slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all four are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.nature"), "ContentSet.PENDING no longer lists Nature", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)
	_expect(GOALS.keys().all(func(g): return graph.get("objectives", []).any(func(o): return String(o.id) == g and o.league == "league.nature")), "and the three goals: W21-15 bound them", failures)
	var homes: Dictionary = Contracts.read_json("res://content/catalogue/homes.json").homes
	_expect(IDS.all(func(id): return homes.get(id) == "nature"), "their home League is Nature", failures)
	var d45: Dictionary = Authored.load_all().map(func(b): return b.data).filter(func(d): return d.batch == "E17-D45").front()
	_expect(d45.definitions.is_empty() and d45.landed.map(func(l): return l.id) == IDS and d45.landed.all(func(l): return l.landed_in == "E18-C54"), "batch E17-D45 lands the four in E18-C54", failures)
	_expect(d45.mastery_goals.map(func(g): return g.id) == GOALS.keys(), "and carries the three goals", failures)
	_expect(IDS.filter(func(id): return "honey" in items[id].synergy_tags) == ["charm.queen_bee"], "one of the four is a bee item", failures)
	var nature: Array = Contracts.read_json("res://content/catalogue.json").items.filter(func(i): return homes.get(i.id) == "nature" and i.category not in ["boss_rule", "lane_condition", "kit"])
	_expect(nature.size() == 31, "Nature's thirty-one items are all here (%d)" % nature.size(), failures)
	var bees: Array = nature.filter(func(i): return "honey" in i.synergy_tags)
	_expect(bees.size() == 7, "seven of them bee items: Bees and honey are supplemental (%d)" % bees.size(), failures)
	_expect(IDS.all(func(id): return "nature" in items[id].synergy_tags and String(items[id].downside).length() > 20), "each is tagged Nature and names its tradeoff", failures)

## Each item carries what E18-C50 tested on its fixture; what is kept for the run is
## written so (scope), as every growing item's is.
static func _twins(items: Dictionary, failures: Array[String]) -> void:
	var fixtures := {}
	for item in C50.fixtures().items:
		fixtures[item.id] = item
	for id in IDS:
		var twin: Dictionary = fixtures.get(String(id).replace(".", ".test_"), {})
		for effect in twin.get("effects", []):
			if effect.op == "grow_value" or effect.get("per", "") == "growth": effect["scope"] = "run"
		var off: Array = C52.RULES.filter(func(key): return JSON.parse_string(JSON.stringify(items[id].get(key))) != JSON.parse_string(JSON.stringify(twin.get(key))))
		_expect(not twin.is_empty() and off.is_empty(), "%s carries its fixture's rules exactly (%s)" % [id, str(off)], failures)

static func _stats(category: String, rack: Dictionary) -> Dictionary:
	var wood := {}
	for p in ALL: wood[p] = "pin.wood"
	return CareerProfile.frame_stats(category, [C48._report(1, ALL, [])], wood, func(_s): return false, "", rack)

## frame_stats counts what ThrowLab passes it.
static func _metrics(failures: Array[String]) -> void:
	for metric in ["honeyed_pins", "regrown_pins"]:
		_expect(UnlockGraph.METRICS.get(metric, []) == ["career", "attempt"] and metric in CareerProfile.COUNTED, "%s is a Career metric, counted for the Career or a run" % metric, failures)
	_expect(UnlockGraph.METRICS.get("season_strikes", []) == ["attempt"] and "season_strikes" not in CareerProfile.COUNTED, "season_strikes is a run's: Which seasons, not how many strikes", failures)
	var stats := _stats("spare", {"honeyed": 4, "regrown": 2, "season": "summer"})
	_expect(stats.honeyed_pins == 4 and stats.regrown_pins == 2 and stats.seasons == [], "a spare counts its honeyed and regrown pins, and no season (%s)" % str(stats), failures)
	_expect(_stats("strike", {"season": "autumn"}).seasons == ["autumn"] and _stats("strike", {}).seasons == [], "a strike counts its season", failures)
	stats = _stats("open", {"honeyed": -1, "regrown": -3})
	_expect(stats.honeyed_pins == 0 and stats.regrown_pins == 0 and _stats("open", {}).honeyed_pins == 0, "and never fewer than none", failures)

## The resolved frame counts them: a honeyed pin once, whatever its honey pays; a regrown
## pin when it falls again.
static func _facts(catalogue: Dictionary, failures: Array[String]) -> void:
	var first := C48._report(1, [1, 2, 3, 5, 6], [4, 7, 8, 9, 10])
	var second := C48._report(2, [4, 7, 2], [3, 8, 9, 10])
	var facts := func(context: Dictionary) -> Dictionary:
		var out := C52._resolve(catalogue, C48._loadout(), [first, second if context.has("regrown") else C48._report(2, [4, 7], [8, 9, 10])], context)
		return out.facts if out.ok else {"bad": out.errors}
	var both: Dictionary = facts.call({"honey": {4: 25, 7: 25, 8: 25, 9: 25, 10: 25}, "regrown": [2, 3]})
	_expect(int(both.get("honeyed", 0)) == 2 and int(both.get("regrown", 0)) == 1, "4 and 7 fell honeyed; 2 fell again, 3 did not (%s)" % str(both), failures)
	_expect(int(facts.call({"honey": {4: 0, 7: 0, 8: 0, 9: 0, 10: 0}}).get("honeyed", 0)) == 2, "Honeytrap's honey counts, though it pays nothing", failures)
	var none: Dictionary = facts.call({"honey": {8: 25}})
	_expect(not none.has("honeyed") and not none.has("regrown") and not none.has("bad"), "honey on a pin that stands is not counted, and a plain frame says nothing", failures)

static func _goals(items: Dictionary, failures: Array[String]) -> void:
	var by_id := {}
	for g in Contracts.read_json("res://content/catalogue/batches/E17-D45.json").get("mastery_goals", []):
		by_id[g.id] = g
		var shape: Array = GOALS.get(g.id, [])
		_expect(not shape.is_empty() and g.metric == shape[0] and int(g.threshold) == shape[1] and g.scope == shape[2] and g.scope in UnlockGraph.METRICS.get(g.metric, [])
			and g.gates == ["gate.mastery_" + String(g.id).trim_prefix("mastery.")] and g.prerequisites.is_empty(),
			"%s counts %s, %d (%s), and opens its own gate" % [g.id, str(g.get("metric")), int(g.get("threshold", 0)), str(g.get("scope"))], failures)
		if not shape.is_empty():
			_expect(shape[3].all(func(id): return String(g.reward).contains(items[id].name)) and (shape[0] == "season_strikes" or String(g.text).contains(str(shape[1]))), "%s's reward names what it unlocks: %s" % [g.id, g.reward], failures)
		# The fixture's registry binds the same goal, so J03C54 completes the real ones.
		var bound: Array = Contracts.read_json("res://content/fixtures/nature_c54_unlocks.json").objectives.filter(func(o): return o.id == g.id)
		_expect(bound.size() == 1 and g.keys().all(func(key): return bound[0].get(key) == g[key]) and bound[0].league == "league.nature", "%s is bound to the Nature League as written" % g.id, failures)
	if by_id.size() != 3:
		_expect(false, "the batch carries three goals", failures)
		return
	var at := func(practice: bool = false) -> Dictionary:
		return {"league": "league.nature", "practice": practice, "division": 2, "total": 0, "frame_score": 0}
	for goal in [["mastery.beekeeper", "honeyed_pins", 39], ["mastery.second_growth", "regrown_pins", 24]]:
		var career: Dictionary = CareerProfile.fresh()
		var objective: Dictionary = by_id[goal[0]]
		CareerProfile.bank_frame(career, 1, 1, {goal[1]: 60}, at.call(true), [objective])
		_expect(not career.mastery.has(objective.id) and int(career.totals.get(goal[1], 0)) == 0, "%s: practice never counts" % objective.name, failures)
		CareerProfile.bank_frame(career, 2, 1, {goal[1]: goal[2]}, at.call(), [objective])
		_expect(not career.mastery.has(objective.id), "%s: not at %d" % [objective.name, goal[2]], failures)
		var done: Array = CareerProfile.bank_frame(career, 3, 1, {goal[1]: 1}, at.call(), [objective]).completed
		_expect(not done.is_empty() and objective.gates[0] in career.unlocked, "%s: one more, in a later run, completes it and opens its gate" % objective.name, failures)
	# Four Seasons: a strike in each, in any order, in the same run.
	var seasons: Dictionary = by_id["mastery.four_seasons"]
	var career: Dictionary = CareerProfile.fresh()
	var struck := func(uid: int, frame: int, season: String) -> bool:
		return not CareerProfile.bank_frame(career, uid, frame, {"strikes": 1, "seasons": [season]}, at.call(), [seasons]).completed.is_empty()
	for i in 6:
		_expect(not struck.call(1, i + 1, ["winter", "spring", "spring", "autumn", "winter", "spring"][i]), "three seasons, however many strikes: Not yet (%d)" % (i + 1), failures)
	_expect(CareerProfile.progress(career, seasons, 1) == 3 and CareerProfile.progress(career, seasons, 2) == 0, "the goal reads 3 of 4 in this run, and none in another", failures)
	_expect(not struck.call(2, 1, "summer") and CareerProfile.progress(career, seasons, 2) == 1, "the last one in a new run starts the year again", failures)
	CareerProfile.bank_frame(career, 2, 2, {"strikes": 0, "seasons": []}, at.call(), [seasons])
	var last: Array = ["autumn", "winter", "spring"].map(func(s): return struck.call(2, 3 + ["autumn", "winter", "spring"].find(s), s))
	_expect(last == [false, false, true] and "gate.mastery_four_seasons" in career.unlocked, "the fourth season completes it (%s)" % str(last), failures)
	var read: Variant = JSON.parse_string(JSON.stringify(career))
	_expect(read.tally.seasons == ["summer", "autumn", "winter", "spring"] and CareerProfile.validate(read).is_empty(), "the seasons struck are saved with the run's tally", failures)

## A followed goal that counts seasons shows the season in any League.
static func _follows(failures: Array[String]) -> void:
	var goals: Array = Contracts.read_json("res://content/catalogue/batches/E17-D45.json").mastery_goals
	var career: Dictionary = CareerProfile.fresh()
	_expect(not CareerProfile.follows(career, goals, "season_strikes"), "nothing followed, nothing shown", failures)
	career.tracked = ["mastery.beekeeper"]
	_expect(CareerProfile.follows(career, goals, "honeyed_pins") and not CareerProfile.follows(career, goals, "season_strikes"), "only what a followed goal counts", failures)
	career.tracked = ["mastery.four_seasons"]
	_expect(CareerProfile.follows(career, goals, "season_strikes"), "Four Seasons followed", failures)
	career.mastery["mastery.four_seasons"] = {"career_attempt": 1}
	_expect(not CareerProfile.follows(career, goals, "season_strikes"), "and not once it is complete", failures)

static func _items(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(IDS.map(func(id): return [items[id].rarity, int(items[id].purchase_price), int(items[id].limits.max_owned)]) == [["rare", 8, 4], ["rare", 7, 3], ["rare", 8, 1], ["uncommon", 6, 1]], "rarity, price and limit", failures)
	# The Cicada Pin: over eight strikes it pays 240, three Wood Pins' worth.
	var run = C50._run(catalogue, {2: "pin.cicada"})
	var falls: Array = range(8).map(func(_i): return C50._sum(C50._settle(run, Builder.build(run.loadout(), catalogue, [C52._strike()])), "pin:2"))
	_expect(falls == [0.0, 0.0, 0.0, 120.0, 0.0, 0.0, 0.0, 120.0], "the Cicada Pin pays on every fourth fall (%s)" % str(falls), failures)
	# Evergreen: an Orchard Pin pays its Autumn's 45 all year, and Wood nothing more.
	var green := func(season: String, pin: String) -> float:
		return C50._sum(C52._resolve(catalogue, C48._loadout({3: pin}, {3: "pin_mod.evergreen"}), [C52._strike()], {"season": season}), "pin:3")
	_expect(Seasons.ORDER.all(func(s): return green.call(s, "pin.orchard") == 45.0 and green.call(s, "pin.wood") == 10.0), "Evergreen keeps the Orchard Pin in Autumn", failures)
	# The Queen Bee: a pin honeyed for 25 that waits two frames pays 45.
	var keeps := Regrowth.charms([items["charm.queen_bee"]])
	_expect(int(keeps.keeps) == 10 and int(keeps.regrow) == 0, "the Queen Bee keeps honey, +10 a frame (%s)" % str(keeps), failures)
	run = C50._run(catalogue, {}, {}, ["charm.queen_bee"])
	run.settle_pins([], {4: 25}, int(keeps.keeps))
	run.settle_pins([], run.kept_honey(), int(keeps.keeps))
	var paid := C52._resolve(catalogue, run.loadout(), [C52._strike()], {"honey": run.kept_honey()})
	_expect(run.kept_honey() == {4: 45} and C50._sum(paid, "pin:4") == 55.0 and int(paid.facts.honeyed) == 1, "a pin that waited two frames pays its 10 and 45, and counts for Beekeeper (%s)" % str(run.kept_honey()), failures)
	# Compost: two regrown pins down again a frame add 4 to every later one, a strike too.
	run = C50._run(catalogue, {}, {}, ["charm.compost"])
	var regrown := [C48._report(1, [1, 2, 3], [4, 5, 6, 7, 8, 9, 10]), C48._report(2, [2, 3], [4, 5, 6, 7, 8, 9, 10])]
	var added: Array = []
	for i in 3:
		added.append(C50._sum(C50._settle(run, Builder.build(run.loadout(), catalogue, regrown, {}, {"regrown": [2, 3]})), "charm:1"))
	added.append(C50._sum(C52._resolve(catalogue, run.loadout(), [C52._strike()]), "charm:1"))
	_expect(added == [0.0, 4.0, 8.0, 12.0], "Compost gathers +2 per regrown pin and pays it in every frame (%s)" % str(added), failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"pin.cicada": "+120 Value when down (every fourth fall)",
		"pin_mod.evergreen": "Its pin is always in its best season",
		"charm.queen_bee": "Honey stays on a pin until it falls, and pays +10 Value more each frame",
		"charm.compost": "Grows +2 per regrown pin down again",
	}
	for id in texts:
		_expect(ScoreLog.item_text(items[id]).contains(texts[id]), "%s's rules text: %s" % [id, ScoreLog.item_text(items[id])], failures)
	_expect(not ScoreLog.item_text(items["pin.cicada"]).contains("Grows"), "the Cicada Pin's own count is not told as Value: %s" % ScoreLog.item_text(items["pin.cicada"]), failures)
