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
	_nature(failures)
	_nature_balls(failures)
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

## E22-L07 (W21-15): G21, a League's simulated shop offers its own items and the Leagues'
## before it, never a later one's; honey kept into a frame stops most strikes, less so in
## Beeswax; and an item is weighed over the whole year when what it pays turns with it.
static func _nature(failures: Array[String]) -> void:
	for case in [["house", 3], ["salvage", 3], ["royal", 4], ["foundry", 6], ["nature", 7], ["nature_c52", 0]]:
		if Sim.opens(case[0]) != Sim.ContentSet.LEAGUES.slice(0, case[1]): failures.append("%s opens %s" % [case[0], str(Sim.opens(case[0]))])
	var homes: Dictionary = Sim.Shop.Homes.data.homes
	var later: Array = homes.keys().filter(func(id): return homes[id] in ["royal", "spectral", "foundry", "nature"])
	if later.size() < 100: failures.append("The later Leagues' items were not read")
	for set_id in ["house", "nature"]:
		var content := Sim.ContentSet.load_set(set_id)
		var run = Sim.RunInventory.create(content.catalogue, content.kit.pins, ["ball.house"], 40)
		var seen := 0
		for seed_value in 60:
			var shop = Sim.Shop.create(content.catalogue, seed_value)
			shop.open_leagues = Sim.opens(set_id)
			shop.open_visit(run, 1)
			seen += shop.offers.filter(func(o): return later.has(o.item_id)).size()
		if (seen > 0) != (set_id == "nature"): failures.append("%s's shop offered %d of the later Leagues' items" % [set_id, seen])
	var bought: Array = Sim.simulate(8, false, "house", "accurate", ["random_buyer"]).summary.strategies.random_buyer.top_purchases
	if bought.is_empty() or bought.any(func(row): return row.get_slice("×", 0) in later): failures.append("A House run bought %s" % str(bought))
	var items := {}
	var nature := Sim.ContentSet.load_set("nature")
	for item in nature.catalogue.items: items[item.id] = item
	var kept := {"honey": {1: 25}}
	for case in [["", 1, 0.07], ["ball_mod.beeswax", 1, 0.45], ["", 2, 0.48], ["ball_mod.beeswax", 2, 0.85]]:
		var got := Sim._nature_scale("lane.house", false, case[1], 2, kept, true, items.get(case[0], {}))
		if not is_equal_approx(got, case[2]): failures.append("%s, roll %d, on honeyed pins: %.2f of the odds, not %.2f" % [case[0] if case[0] else "A bare ball", case[1], got, case[2]])
	Sim.profile = Sim.PROFILES.average
	var run = Sim.RunInventory.create(nature.catalogue, nature.kit.pins, ["ball.house"], 6)
	var deal := Sim._deal(run, Sim.strategies("nature").smart, [])
	var bare := Sim._frame_value(run, run.loadout(), nature.catalogue, [], deal)
	for id in ["charm.almanac", "charm.winter_store"]:
		run.charms = [{"item_id": id, "growth": 0}]
		if Sim._frame_value(run, run.loadout(), nature.catalogue, [], deal) <= bare: failures.append("%s is worth nothing over a year" % id)
	run.charms = []

## W21-16: Nature's players throw the kits' own balls before the House Ball, and a Hook Ball
## on the lanes that fight a straight one; an Acorn Ball strikes less at first and more grown.
static func _nature_balls(failures: Array[String]) -> void:
	var nature := Sim.ContentSet.load_set("nature")
	var run = Sim.RunInventory.create(nature.catalogue, nature.kit.pins, nature.kit.deck, 6)
	var smart: Dictionary = Sim.strategies("nature").smart
	var policy := RandomNumberGenerator.new()
	for case in [[nature.kit.deck, "", 1, [], "ball.hammer"], [["ball.acorn", "ball.homing"], "", 1, [], "ball.acorn"], [["ball.homing"], "", 1, [], "ball.homing"],
		[nature.kit.deck, Sim.Lane.THORNS, 1, [], "ball.hook"], [nature.kit.deck, Sim.Lane.WIND, 1, [], "ball.hook"], [nature.kit.deck, Sim.Lane.THORNS, 2, [], "ball.hammer"],
		[nature.kit.deck, Sim.Lane.THORNS, 1, ["boss_rule.dead_straight"], "ball.hammer"], [nature.kits[1].deck, "", 1, [], "ball.heartwood"]]:
		var hand := Hand.new(case[0].map(func(id): return {"kind": "ball", "uid": id, "item_id": id}))
		var got: String = Sim._pick_ball(smart, hand, policy, case[3], case[2], case[1]).item_id
		if got != case[4]: failures.append("Roll %d on %s with %s: the player throws %s, not %s" % [case[2], case[1] if case[1] else "a plain lane", str(case[0]), got, case[4]])
	if Sim.strategies("house").smart.has("lane_balls") or "ball.acorn" in Sim.strategies("foundry").smart.balls: failures.append("Nature's ball order reached another League")
	var uid := ""
	for key in run.cards:
		if run.cards[key].item_id == "ball.acorn": uid = key
	for case in [[0, -0.0225], [3, 0.0], [13, 0.075], [40, 0.075]]:
		run.cards[uid]["strikes"] = case[0]
		if not is_equal_approx(Sim.own_strike(run, "ball.acorn", uid), case[1]): failures.append("An Acorn Ball with %d strikes adds %.4f to its strike odds, not %.4f" % [case[0], Sim.own_strike(run, "ball.acorn", uid), case[1]])
	if Sim.own_strike(run, "ball.homing", "") != 0.0: failures.append("A Homing Ball strikes unlike a House Ball")

class Hand:
	var cards: Array
	func _init(value: Array) -> void: cards = value
	func options() -> Array: return cards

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
