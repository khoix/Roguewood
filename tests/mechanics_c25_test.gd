extends RefCounted
## E18-C25 (DC-S3, batch E17-D20): Salvage's six initial Charms and their rule pieces:
## - per `modified` (pins carrying a modification) and condition `unmodified` (no pin,
##   and no roll's ball, carries one; FrameBuilder marks a roll thrown with a ball
##   modification);
## - the Charm trigger `sold`: RunInventory pays it when another item is sold or
##   replaced, and a frame accepts it without applying it.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["charm.tin_tally", "charm.rubber_band", "charm.cast_iron", "charm.workshop", "charm.bare_metal", "charm.scrap_dealer"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("salvage_c20").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0),
		"the six Charms are in the Salvage fixture's catalogue, implemented and offered (E22-L03)", failures)
	for set_id in ["house", "neon"]:
		var there: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in there), "%s has them too, once unlocked (E22-L03; owner, 2026-11-30)" % set_id, failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_materials(catalogue, failures)
	_modified(catalogue, failures)
	_sold(catalogue, failures)
	_validation(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c25: " + label)

static func _loadout(pins: Dictionary = {}, charms: Array = [], pin_mods: Dictionary = {}) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	return {"pins": rack, "charms": charms, "pin_mods": pin_mods}

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array = [Scoring.report(1, ALL, ALL)], extras: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, extras)
	if not built.ok: return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

static func _materials(catalogue: Dictionary, failures: Array[String]) -> void:
	var rack := {7: "pin.tin", 10: "pin.tin", 2: "pin.rubber", 1: "pin.iron"}
	var plain := _resolve(catalogue, _loadout(rack))
	var r := _resolve(catalogue, _loadout(rack, ["charm.tin_tally"]))
	_expect(r.ok and r.mult == plain.mult + 6.0, "Tin Tally: +3 Mult for each of two Tin pins", failures)
	r = _resolve(catalogue, _loadout(rack, ["charm.rubber_band"]))
	_expect(r.ok and r.pin_value == plain.pin_value + 15.0, "Rubber Band: +15 Value for the Rubber pin", failures)
	r = _resolve(catalogue, _loadout(rack, ["charm.cast_iron"]))
	_expect(r.ok and r.mult == plain.mult + 4.0, "Cast Iron: +4 Mult for the Iron Pin", failures)
	var open := [Scoring.report(1, [1, 2, 3, 4, 5, 6, 8, 9], ALL), Scoring.report(2, [], [7, 10])]
	r = _resolve(catalogue, _loadout(rack, ["charm.tin_tally"]), open)
	_expect(r.ok and r.mult == 1.0, "Tin pins left standing count nothing", failures)

static func _modified(catalogue: Dictionary, failures: Array[String]) -> void:
	var mods := {3: "pin_mod.spread", 6: "pin_mod.strongbox"}
	var r := _resolve(catalogue, _loadout({}, ["charm.workshop"], mods))
	_expect(r.ok and r.mult == 4.0 + 4.0, "Workshop: +2 Mult for each of two modified pins", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.workshop"]))
	_expect(r.ok and r.mult == 4.0, "with none, nothing", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.bare_metal"]))
	_expect(r.ok and r.mult == 8.0, "Bare Metal doubles a bare frame", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.bare_metal"], {3: "pin_mod.spread"}))
	_expect(r.ok and r.mult == 4.0, "one modified pin and it does nothing", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.bare_metal"]), [Scoring.report(1, ALL, ALL)], {1: ["ball_mod.ballast"]})
	_expect(r.ok and r.mult == 4.0 and bool(r.frame.rolls[0].get("modified", false)), "nor with a ball modification on the roll's card", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.bare_metal"]), [Scoring.report(1, ALL, ALL)], {1: ["consumable.nudge"]} if catalogue.items.any(func(i): return i.id == "consumable.nudge") else {})
	_expect(r.ok and r.mult == 8.0, "a tactical card is not a modification", failures)
	var steps := ScoreLog.steps(_resolve(catalogue, _loadout({}, ["charm.bare_metal"])), _resolve(catalogue, _loadout({}, ["charm.bare_metal"])).frame, {"charm.bare_metal": "Bare Metal"})
	_expect(steps.any(func(s): return String(s.text).contains("Bare Metal ×2 Mult (nothing modified)")), "the log says why", failures)

static func _sold(catalogue: Dictionary, failures: Array[String]) -> void:
	var Inventory = load("res://src/rules/run_inventory.gd")
	var pins: Array = []
	for p in ALL: pins.append("pin.wood")
	var run = Inventory.create(catalogue, pins, ["ball.hammer", "ball.hook"])
	run.charms = [{"item_id": "charm.scrap_dealer", "paid": 4, "mod": "", "mod_paid": 0, "growth": 0}]
	var uid: String = run.cards.keys()[0]
	var before: int = run.money
	var value: int = run.sale_value("card:" + uid)
	_expect(run.sell("card:" + uid).is_empty() and run.money == before + value + 2, "selling a card pays its value and Scrap Dealer's $2", failures)
	_expect(run.ledger.any(func(row): return row.kind == "item_income" and row.item_id == "charm.scrap_dealer" and int(row.amount) == 2), "the $2 is item income in the ledger", failures)
	before = run.money
	value = run.sale_value("charm:1")
	_expect(run.sell("charm:1").is_empty() and run.money == before + value, "selling Scrap Dealer itself pays only its value", failures)
	# A frame accepts the sale trigger and never applies it.
	var r := _resolve(catalogue, _loadout({}, ["charm.scrap_dealer"]))
	_expect(r.ok and r.future_effects.is_empty() and r.mult == 4.0, "in a frame Scrap Dealer does nothing", failures)
	_expect(ScoreLog.item_text({"id": "charm.scrap_dealer", "category": "charm", "effects": [{"op": "payout", "amount": 2, "trigger": "sold", "scope": "run"}]}) == "+$2 when you sell or replace an item", "its card reads \"+$2 when you sell or replace an item\"", failures)

static func _validation(failures: Array[String]) -> void:
	var f := {"schema_version": 2, "pins": [], "rolls": [{"roll_index": 1, "ball_id": "ball.house", "fallen_positions": ALL, "accuracy": "miss", "effects": []}], "charms": [], "context": {"match_frame": 1}}
	for p in ALL: f.pins.append({"position": p, "item_id": "pin.wood", "effects": []})
	var bad := {
		"a conditional sale": [{"op": "payout", "amount": 2, "trigger": "sold", "scope": "run", "condition": {"curved": true}}],
		"a sale that adds Mult": [{"op": "add_mult", "amount": 2, "trigger": "sold", "scope": "run"}],
		"unmodified that is not a boolean": [{"op": "add_mult", "amount": 2, "trigger": "charm", "scope": "frame", "condition": {"unmodified": 1}}],
	}
	for label in bad:
		var g: Dictionary = f.duplicate(true)
		g.charms = [{"item_id": "charm.x", "effects": bad[label]}]
		_expect(not Rules.validate(g).is_empty(), "refused: " + label, failures)
