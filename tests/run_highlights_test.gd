extends RefCounted
## The score breakdown reflects the bank, and swapping Charms only re-runs
## scoring. The shot and inventory themselves stay in the played order.
const Highlights = preload("res://src/rules/run_highlights.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const Contracts = preload("res://src/contracts/contracts.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = Contracts.read_json("res://content/catalogue.json")
	var loadout := Builder.lab_loadout()
	loadout.charms = ["charm.flat_bonus", "charm.finisher"]
	var strike := Scoring.report(1, range(1, 11), range(1, 11))
	var built := Builder.build(loadout, catalogue, [strike])
	var original := built.duplicate(true)
	var resolved := Rules.resolve(built.frame)
	var data := {}
	Highlights.record(data, 1, built, resolved, resolved.score)
	var recap := Highlights.summary(data, {"charm.finisher": "Finisher"})
	if built != original or recap.total != 3360 or recap.order.get("swapped") != 2240 or recap.order.get("delta") != 1120:
		failures.append("Flat Bonus before Finisher should beat swapping them by 1120 points on Wood")
	if recap.gains != [{"id": "charm.finisher", "name": "Finisher", "points": 2240},
			{"id": "charm.flat_bonus", "name": "charm.flat_bonus", "points": 560},
			{"id": "pin.wood", "name": "pin.wood", "points": 400}]:
		failures.append("The three biggest gains should credit the exact score change at each step")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(data))
	loadout.charms.reverse()
	built = Builder.build(loadout, catalogue, [strike])
	resolved = Rules.resolve(built.frame)
	Highlights.record(restored, 2, built, resolved, resolved.score)
	if restored.total != 5600 or restored.order.frame != 1 or restored.points["pin.wood"] != 800:
		failures.append("Only new points should accrue after a reload, preserving the first best example")
	# A cap neutralises the swap. Court Order can also cut the pin Value in half.
	strike = Scoring.report(1, [2, 1, 3, 4, 5, 6, 7, 8, 9, 10], range(1, 11))
	built = Builder.build(loadout, catalogue, [strike], {}, {"mult_cap": 5, "first_pin_required": true})
	resolved = Rules.resolve(built.frame)
	data = {}
	Highlights.record(data, 7, built, resolved, resolved.score)
	if data.total != 350 or data.points.values().reduce(func(a, b): return a + b, 0) != 350 or not data.order.is_empty() or data.first != 7:
		failures.append("Apply both bank limits before crediting gains, with no suggestion when swapping is a tie")
	# W19-13d: every base has a shown name that starts with a capital (the capitals rule).
	var bases := Highlights.summary({"first": 1, "total": 30, "order": {}, "points": {"open": 10, "strike": 10, "accuracy": 10}}, {})
	if bases.gains.map(func(g): return g.name) != ["Accuracy", "Open frame", "Strike base"]:
		failures.append("W19-13d: the bases are named Accuracy, Open frame and Strike base")
	return failures
