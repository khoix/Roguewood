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
	Sim.profile = previous_profile
	Sim.FIRST_SEED = previous_seed
	return failures
