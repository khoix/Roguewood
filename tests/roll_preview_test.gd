extends RefCounted
## Compare a leave with the actual bank for each of the two illustrated throws.
const Preview = preload("res://src/rules/roll_preview.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const Rival = preload("res://src/rules/rival_rules.gd")

static func _matches(estimate: Dictionary, bank: Dictionary) -> bool:
	return bank.ok and estimate.get("value") == bank.pin_value and estimate.get("mult") == bank.mult and estimate.get("score") == bank.score

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = Contracts.read_json("res://content/catalogue.json")
	var rack := Builder.lab_loadout()
	var all := range(1, 11)
	var first := Scoring.report(1, [1, 2, 3, 4, 5, 6, 8, 9, 10], all)
	var before := [first, rack].duplicate(true)
	var wood := Preview.compare(first, catalogue, rack, {}, {}, "ball.house", [])
	var miss := Scoring.scored([first, Scoring.report(2, [], [7])])
	var clean := Scoring.scored([first, Scoring.report(2, [7], [7], "clean")])
	if wood.get("standing") != [7] or wood.get("active") != []:
		failures.append("Roll preview must identify the 7-pin and leave plain Wood unmarked")
	if not _matches(wood.get("leave", {}), miss) or not _matches(wood.get("spare", {}), clean):
		failures.append("Roll preview must match the completed Wood frames for a miss and a Clean spare")
	if [first, rack] != before:
		failures.append("Estimating a score changed the roll or the rack")

	rack.pins[7] = "pin.anchor"
	var anchor := Preview.compare(first, catalogue, rack, {}, {}, "ball.house", [])
	if anchor.get("active") != [7] or anchor.get("leave", {}).get("score") != 360 or anchor.get("spare", {}).get("score") != 260:
		failures.append("The standing Anchor adds 3 Mult and makes the leave worth more than the spare")
	var survivor_rack := Builder.lab_loadout()
	survivor_rack.charms = ["charm.lone_survivor"]
	var survivor := Preview.compare(first, catalogue, survivor_rack, {}, {}, "ball.house", [])
	if survivor.active != [7] or survivor.leave.score != 270 or survivor.bonuses != [{"id": "charm.lone_survivor", "position": 0}]:
		failures.append("A single surviving Wood pin lights up for Lone Survivor")
	var freeze := ["boss_rule.charm_freeze"]
	if not Preview.compare(first, catalogue, survivor_rack, {}, Rival.frame_context(freeze, {}), "ball.house", freeze).active.is_empty():
		failures.append("Frozen Charms grant no standing bonus")
	var payout_rack := Builder.lab_loadout()
	payout_rack.pins[7] = "pin.tin"
	var frugal := ["boss_rule.frugal_house"]
	if Preview.compare(first, catalogue, payout_rack, {}, {}, "ball.house", []).active != [7] \
			or not Preview.compare(first, catalogue, payout_rack, {}, Rival.frame_context(frugal, {}), "ball.house", frugal).active.is_empty():
		failures.append("A standing Tin only glows when the house pays out")
	var sweep := ["boss_rule.clean_sweep"]
	var boss := Preview.compare(first, catalogue, rack, {}, Rival.frame_context(sweep, {}), "ball.house", sweep)
	if boss.get("leave", {}).get("score") != 0 or boss.get("spare", {}).get("score") != 260:
		failures.append("Clean Sweep banks zero for the open frame even with a standing Anchor")

	# Echo repeats the first direct hit. Either the Anchor or the Ruby could fall first.
	rack.pins[10] = "pin.ruby"
	var split := Scoring.report(1, [1, 2, 3, 4, 5, 6, 8, 9], all)
	var echo := Preview.compare(split, catalogue, rack, {}, {}, "ball.echo", [])
	if echo.get("standing") != [7, 10] or echo.get("spare") != {}:
		failures.append("An order-dependent spare shows the split without predicting Echo's target")
	var gutter := Scoring.report(1, [], all)
	for record in gutter.values():
		record.ball_id = "ball.scepter"
	var order := Preview.compare(gutter, catalogue, Builder.lab_loadout(), {}, {}, "ball.house", [])
	if order.leave.is_empty() or not order.spare.is_empty():
		failures.append("After a miss, Scepter can still depend on the first pin felled on roll two")
	var prism_rack := Builder.lab_loadout()
	prism_rack.pins[7] = "pin.prism"
	var hook := Preview.compare(first, catalogue, prism_rack, {}, {}, "ball.house", [], 0.6)
	if not hook.auto_hook or hook.spare.score != 290:
		failures.append("An automatic hook counts as curved for the last Prism Pin")
	var one := ["boss_rule.one_and_done"]
	if not Preview.compare(first, catalogue, rack, {}, Rival.frame_context(one, {}), "ball.house", one).is_empty() \
			or not Preview.compare(Scoring.report(1, all, all), catalogue, rack, {}, {}, "ball.house", []).is_empty():
		failures.append("One and Done and strikes have no second-roll preview")
	return failures
