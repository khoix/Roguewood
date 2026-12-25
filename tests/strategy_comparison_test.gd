extends SceneTree
## Standalone or via run(). The opt-in policies must leave E24a unchanged.
const Sim = preload("res://tools/slice_strategies.gd")

func _initialize() -> void:
	var failures := run()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("ROGUEWOOD_STRATEGY_COMPARISON_OK")
	quit(0 if failures.is_empty() else 1)

static func run() -> Array[String]:
	var failures: Array[String] = []
	var previous_profile := Sim.profile
	var previous_seed := Sim.FIRST_SEED
	var probes := Sim.comparison_strategies()
	if Sim.strategies("spectral").has("head_last"): failures.append("Probe leaked into baseline policies")
	Sim.FIRST_SEED = 17
	var controls := ["house_only", "curve_score", "curve_house"]
	var report := Sim.simulate(2, false, "neon", "novice", controls, "", "", true)
	if report != Sim.simulate(2, false, "neon", "novice", controls, "", "", true):
		failures.append("Repeated seed range changed")
	if report.summary.comparison.first_seed != 17 or report.summary.comparison.last_seed != 18:
		failures.append("Wrong matched seed range")
	for name in controls:
		var result: Dictionary = report.summary.strategies[name]
		var pairs: Dictionary = result.paired_matches_won
		if pairs.same + pairs.more + pairs.fewer != 2 or (name == "house_only" and pairs.same != 2):
			failures.append("Wrong paired count for " + name)
		if result.play.balls.keys() != ["ball.house"]: failures.append("Control used a card")

	Sim.profile = Sim.PROFILES.average
	var content := Sim.ContentSet.load_set("spectral")
	var catalogue: Dictionary = content.catalogue
	var run = Sim.RunInventory.create(catalogue, content.kit.pins, ["ball.hammer"], 6)
	var deal := Sim._deal(run, probes.spare_kit, [])
	if deal.first != "ball.hammer" or deal.second != "ball.house": failures.append("Played a discarded card twice")
	var house := Sim._deal(run, probes.spare_kit, ["boss_rule.house_rules"])
	if house.first != "ball.house" or house.second != "ball.house": failures.append("House Rules ignored")
	if Sim._deal(run, probes.curve_kit, ["boss_rule.dead_straight"]).spin: failures.append("Dead Straight ignored")
	var cleanup = Sim.RunInventory.create(catalogue, content.kit.pins, ["ball.hammer", "ball.spare_ball"], 6)
	var pair := Sim._deal(cleanup, probes.spare_kit, [])
	if pair.first != "ball.hammer" or pair.second != "ball.spare_ball": failures.append("Did not save Spare Ball for cleanup")
	var basic: Dictionary = run.loadout()
	run.charms = [{"item_id": "charm.spare_change", "growth": 0}]
	var trial: Dictionary = run.loadout()
	if Sim._frame_value(run, trial, catalogue, [], deal) <= Sim._frame_value(run, basic, catalogue, [], deal):
		failures.append("Spare Change has no value under a spare forecast")
	var one := ["boss_rule.one_and_done"]
	if Sim._frame_value(run, trial, catalogue, one, deal) != Sim._frame_value(run, basic, catalogue, one, deal):
		failures.append("Forecast a spare during One and Done")
	run.charms.push_front({"item_id": "charm.pin_counter", "growth": 0})
	if not Sim._shield_charms(run, catalogue, probes.order_kit, ["boss_rule.charm_freeze"]) or run.charms[1].item_id != "charm.pin_counter":
		failures.append("Failed to protect Pin Counter from Charm Freeze")

	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 41
	b.seed = 41
	for i in 20:
		var roll := 1 + i % 2
		var rack := Sim.ALL if roll == 1 else [1, 3, 5]
		var normal := Sim._pinfall(a, roll, rack, "ball.house", 0.0, "strike", run)
		var aimed := Sim._pinfall(b, roll, rack, "ball.house", 0.0, "strike", run, [], "", "", 0, true)
		if normal.size() != aimed.size() or (1 in aimed and (aimed.size() < rack.size() or aimed.back() != 1)):
			failures.append("Head-last control changed counts or missed order")
	var career := preload("res://src/persistence/career_profile.gd").fresh()
	var data := {"format": "roguewood-player-data", "version": 1, "career": {"schema_version": 2, "payload": career}}
	if not Sim.career_gates(JSON.stringify(data), "spectral", "").has("error"): failures.append("Fresh Career entered Spectral")
	if not Sim.career_gates(JSON.stringify(data), "house", "kit.tournament").has("error"): failures.append("Fresh Career borrowed a locked kit")
	career.unlocked = ["gate.house_champion", "gate.neon_champion", "gate.royal_champion"]
	var ready := Sim.career_gates(JSON.stringify(data), "spectral", "kit.tournament")
	if ready.get("gates", []) != career.unlocked: failures.append("Career cannot carry an earned kit into an unlocked League")
	_routes(failures)
	_measured(failures)
	_wrapped(failures)
	_melts_one(failures)
	Sim.profile = previous_profile
	Sim.FIRST_SEED = previous_seed
	return failures

## W20-13: the simulated players' route. A careful player takes High Stakes when the opener's
## points a frame, over a whole match, are twice its target.
static func _routes(failures: Array[String]) -> void:
	var previous := Sim.ROUTE
	var spec: Dictionary = Sim.ContentSet.load_set("house").divisions[2]
	var target := int(spec.matches[1].high_stakes.target)
	var strong := target # in one frame of two
	for case in [["think", [strong], true], ["think", [strong - 1], false], ["think", [strong, 0], true], ["think", [1699, strong], false],
			["safe", [target], false], ["high", [1700], true]]:
		var league = Sim.League.create([spec])
		for banked in case[1]:
			if not league.match_over(): league.record_frame(banked)
		if Sim._route_high({}, league, 1, "smart"): failures.append("A route before one is offered")
		league.active.offer_feature_route()
		Sim.ROUTE = case[0]
		if Sim._route_high({}, league, 1, "smart") != case[2]: failures.append("Route %s after an opener of %s" % [case[0], str(case[1])])
	Sim.ROUTE = "think"
	var coins := range(40).map(func(seed_value):
		var league = Sim.League.create([spec])
		league.record_frame(1700)
		league.active.offer_feature_route()
		return Sim._route_high({"random": true}, league, seed_value, "random_buyer"))
	if coins.count(true) < 10 or coins.count(true) > 30: failures.append("The random buyer's coin is not fair: %d of 40" % coins.count(true))
	Sim.ROUTE = previous

## W20-14: a played frame scores its cards' ball modifications (Rust still switches them
## off), and the Foundry League counts the ball's own hits as measured.
static func _measured(failures: Array[String]) -> void:
	var content := Sim.ContentSet.load_set("foundry")
	var run = Sim.RunInventory.create(content.catalogue, content.kit.pins, ["ball.hammer"], 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var strike := [Sim._report(1, Sim.ALL, Sim.ALL, "ball.hammer", 0.0, rng)]
	var score := func(rules: Array, mods: Dictionary) -> int:
		return int(Sim.Rules.resolve(Sim._played_frame(run, rules, content.catalogue, strike, mods, {"match_frame": 1}).frame).score)
	if score.call([], {1: "ball_mod.hot_iron"}) <= score.call([], {1: ""}): failures.append("Hot Iron scores nothing in the simulator")
	if score.call(["boss_rule.rust"], {1: "ball_mod.hot_iron"}) != score.call(["boss_rule.rust"], {1: ""}): failures.append("Rust let a ball modification score")

	for case in [[true, "ball.house", [], 2.4], [true, "ball.spark", [], 1.25], [false, "ball.house", [], 1.0], [true, "ball.house", ["boss_rule.blast_doors"], 2.7]]:
		Sim.MEASURED_HITS = case[0]
		var hits := 0
		for i in 400:
			var log: Dictionary = Sim._report(1, Sim.ALL, Sim.ALL, case[1], 0.0, rng, case[2], 1.0, Sim._bursts(run, case[1], [])).knockdown_log
			hits += log.knockdowns.filter(func(k): return k.cause == "ball").size()
		if absf(hits / 400.0 - case[3]) > 0.1: failures.append("%s hits %.2f pins itself, not %.2f %s" % [case[1], hits / 400.0, case[3], str(case[2])])
	Sim.MEASURED_HITS = true
	var blasted := 0
	for i in 400: # 240 real throws, wide aim: the Spark Ball's burst fells 5.9 pins, by itself or through the pins it moves
		blasted += Sim.Builder.blasted(Sim._report(1, Sim.ALL, Sim.ALL, "ball.spark", 0.0, rng, [], 1.0, Sim._bursts(run, "ball.spark", [])).knockdown_log, Sim.ALL).size()
	if absf(blasted / 400.0 - 5.9) > 0.2: failures.append("A Spark Ball's burst fells %.2f pins, not 5.9" % (blasted / 400.0))
	Sim.MEASURED_HITS = false
	for id in ["ball.wrecking", "ball.hammer"]:
		if float(Sim.BALL_STRIKE.get(id, 0.0)) != 0.10: failures.append("%s has not the heavy ball's measured strikes" % id)
	if float(Sim.BALL_STRIKE.get("ball.spark", 0.0)) != 0.03: failures.append("The Spark Ball has not its measured strikes")
	# The Foundry player throws the Wrecking Ball before the Hammer, and the theme buyer passes
	# over the three items its simulated throws get little or nothing from.
	var foundry: Dictionary = Sim.strategies("foundry")
	for name in ["smart", "saver", "strike_chain", "foundry_pressure"]:
		if foundry[name].balls.find("ball.wrecking") != 0: failures.append("%s leaves the Wrecking Ball in the hand" % name)
	for name in ["smart", "saver", "strike_chain"]: # the Forge Kit's Counterweights: no measured strikes of their own, but heavier than a House Ball beside any heavy pin
		if foundry[name].balls.slice(-2) != ["ball.counterweight", "ball.house"]: failures.append("%s leaves the Counterweight in the hand" % name)
	if Sim.strategies("house").smart.balls != ["ball.hammer", "ball.house"] or Sim.strategies("house").strike_chain.balls != ["ball.hammer", "ball.hook", "ball.house"]:
		failures.append("Foundry's ball order reached the House League")
	for id in ["ball_mod.flux_coat", "ball_mod.shrapnel_coat", "pin_mod.rivet"]:
		if id in foundry.foundry_first.theme: failures.append("The theme buyer pays for %s, which its throws cannot use" % id)
	Sim.simulate(1, false, "foundry", "novice", ["house_only"])
	if not Sim.MEASURED_HITS: failures.append("The Foundry League does not count the measured hits")
	Sim.simulate(1, false, "house", "novice", ["house_only"])
	if Sim.MEASURED_HITS: failures.append("Another League counts Foundry's measured hits")

## E18-C52: a Moss Wrap takes the Thorns and the moss out of a throw's odds, and nothing else.
static func _wrapped(failures: Array[String]) -> void:
	var items := {}
	for item in Sim.ContentSet.load_set("nature_c52").catalogue.items: items[item.id] = item
	var odds := func(lane: String, mod: String, roll_index: int = 1) -> float:
		return Sim._nature_scale(lane, false, roll_index, 2, {"honey": {4: 25}} if roll_index == 2 else {}, true, items.get(mod, {}))
	for case in [[Sim.Lane.THORNS, 0.05, 1.0], [Sim.Lane.MOSS, 0.5, 1.0], [Sim.Lane.WIND, 0.8, 0.8], ["lane.house", 1.0, 1.0]]:
		for pair in [["", case[1]], ["ball_mod.beeswax", case[1]], ["ball_mod.moss_wrap", case[2]]]:
			if odds.call(case[0], pair[0]) != pair[1]: failures.append("%s on %s: %.2f of the odds, not %.2f" % [pair[0] if pair[0] else "A bare ball", case[0], odds.call(case[0], pair[0]), pair[1]])
	if odds.call(Sim.Lane.THORNS, "ball_mod.moss_wrap", 2) != 0.48: failures.append("A Moss Wrap frees honeyed pins")

## W20-14: the Smelter takes one item, so the buyer melts the least of a mixed row, once a
## visit; without the Smelter it melts nothing.
static func _melts_one(failures: Array[String]) -> void:
	var content := Sim.ContentSet.load_set("foundry")
	var run = Sim.RunInventory.create(content.catalogue, content.kit.pins, ["ball.house"], 40)
	for id in ["charm.spare_change", "charm.finisher"]: # a common Charm that adds no score, an uncommon one that does
		if not run.place(id, 4, "charm:new").is_empty(): failures.append("%s has no slot" % id)
	var shop = Sim.Shop.create(content.catalogue, 7)
	shop.open_visit(run, 1)
	var stats := {"workshop": {}, "bought": {}}
	Sim._smelt(run, shop, content.catalogue, stats, [], {}, {})
	if not stats.workshop.is_empty(): failures.append("The buyer melted without a Smelter")
	run.place("shop_upgrade.smelter", 6, "upgrade:new")
	for i in 2: Sim._smelt(run, shop, content.catalogue, stats, [], {}, {})
	var held: Array = run.charms.map(func(c): return c.item_id)
	if stats.workshop.get("smelt", 0) != 1 or "charm.spare_change" in held or "charm.finisher" not in held or held.size() != 2:
		failures.append("The buyer did not melt the lone Spare Change, once: %s, %s" % [str(stats.workshop), str(held)])
