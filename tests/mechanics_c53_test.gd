extends RefCounted
## E18-C53 (DC-NA3, W21-12, batch E17-D44): Nature's four initial tactical cards and its
## shop upgrade, on the rules E18-C48 and E18-C50 built:
## - the Smoker, thrown with a ball: honeyed pins fall to any contact this roll and still
##   pay; it cannot be armed while honey holds no pin;
## - Leap Year: the season moves on by one for the rest of the run;
## - Replant: before roll 2, a fallen pin stands back up;
## - Tanglevine: before either roll, two standing pins are tied for the frame;
## - the Greenhouse: one offer waits for the next visit, $1 cheaper each time.
## They stayed out of every League but Nature's own sets and fixtures (ContentSet.PENDING)
## until Nature went live (E22-L07, W21-15). J03C53 plays them in the real game.
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Shop = preload("res://src/rules/shop.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Authored = preload("res://src/content/authored_batches.gd")
const C48 = preload("res://tests/mechanics_c48_test.gd")
const C50 = preload("res://tests/mechanics_c50_test.gd")
const C52 = preload("res://tests/mechanics_c52_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["consumable.smoker", "consumable.leap_year", "consumable.replant", "consumable.tanglevine", "shop_upgrade.greenhouse"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("nature_c53")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and not items[id].completeness.integrated and float(items[id].pool_weight) == 1.0 and items[id].unlock == {"kind": "initial", "prerequisites": []}),
		"the five are in the Nature fixture's catalogue (J03C53), implemented, initial, at shop weight 1: %s" % str(content.errors), failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_pending(items, failures)
	_smoker(catalogue, items, failures)
	_leap_year(catalogue, failures)
	_replant(failures)
	_tanglevine(failures)
	_greenhouse(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the five validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c53: " + label)

## W21-15 (E22-L07): Nature is live, and its items are shared once unlocked (as Foundry's).
static func _pending(items: Dictionary, failures: Array[String]) -> void:
	for set_id in ContentSet.LEAGUES + ["slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all five are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.nature"), "ContentSet.PENDING no longer lists Nature", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)
	var homes: Dictionary = Contracts.read_json("res://content/catalogue/homes.json").homes
	_expect(IDS.all(func(id): return homes.get(id) == "nature"), "their home League is Nature", failures)
	var d44: Dictionary = Authored.load_all().map(func(b): return b.data).filter(func(d): return d.batch == "E17-D44").front()
	_expect(d44.definitions.is_empty() and d44.landed.map(func(l): return l.id) == IDS and d44.landed.all(func(l): return l.landed_in == "E18-C53"), "batch E17-D44 lands the five in E18-C53", failures)
	_expect(IDS.filter(func(id): return "honey" in items[id].synergy_tags) == ["consumable.smoker"], "one of the five is a bee item", failures)
	_expect(IDS.slice(0, 4).all(func(id): return items[id].limits == {"max_owned": 2.0, "charges": 1.0, "exhaustion": "consume"} and items[id].effects.is_empty()) and items[IDS[4]].limits.max_owned == 1, "each card is spent once played, two at most, and the Greenhouse is one", failures)

## What the lab asks a tactic: `rack` as standing spots, `reports` the frame's rolls so far.
static func _at(roll_index: int, standing: Array, reports: Array = [], leave: Dictionary = {}, actions: Array = []) -> Dictionary:
	return {"roll_index": roll_index, "thrown": reports.size(), "boss": false, "rules": [], "run": null, "actions": actions, "reports": reports, "leave": leave,
		"rack": {"standing": standing.map(func(p): return {"position": p, "x": Lane.spot(p).x, "f": Lane.spot(p).y})}}

static func _smoker(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var smoker: Dictionary = items["consumable.smoker"]
	_expect(Tactics.kind(smoker.id).is_empty() and ItemPhysics.roll_rules(items["ball.hook"], {}, false, smoker) == {"honey_off": true}, "the Smoker is thrown with a ball, and lifts the honey for its roll", failures)
	_expect(Tactics.armed_blocked(smoker, []) == "Smoker is played while honey holds a standing pin." and Tactics.armed_blocked(smoker, [4]).is_empty(), "it waits for a honeyed pin", failures)
	_expect(["consumable.hook_shot", "consumable.still_air", "consumable.ghost_step"].all(func(id): return Tactics.armed_blocked(items[id], []).is_empty()), "no other thrown card waits for one", failures)
	# A honeyed spare thrown with it still pays its honey, and the card itself adds nothing.
	var first := C48._report(1, [1, 2, 3, 5, 6, 8, 9, 10], [4, 7])
	var second := C48._report(2, [4, 7], [])
	var honey := {"honey": {4: 25, 7: 25}}
	var bare := C52._resolve(catalogue, C48._loadout(), [first, second], honey)
	var smoked := C52._resolve(catalogue, C48._loadout(), [first, second], honey, {2: ["consumable.smoker"]})
	_expect(smoked.pin_value == 120.0 + 50.0 and smoked.pin_value == bare.pin_value and smoked.mult == bare.mult, "smoked pins still pay their honey, and no more (%s, %s)" % [str(smoked.pin_value), str(bare.pin_value)], failures)

static func _leap_year(catalogue: Dictionary, failures: Array[String]) -> void:
	var id := "consumable.leap_year"
	_expect(Tactics.kind(id) == "turn_season" and Tactics.blocked(id, _at(1, ALL)).is_empty() and Tactics.blocked(id, _at(2, [4, 7], [C48._report(1, [1], [4, 7])])).is_empty(), "Leap Year is played before either roll", failures)
	_expect(Seasons.ORDER.map(func(s): return Seasons.after(s)) == ["summer", "autumn", "winter", "spring"], "each season turns to the next", failures)
	var run = C50._run(catalogue)
	_expect(not run.reads_season(), "a run with nothing seasonal is not shown the season", failures)
	run.place(id, 5, "card:new")
	_expect(run.reads_season(), "one that holds a Leap Year is", failures)
	for season in Seasons.ORDER:
		var before: String = run.season(1)
		run.turn_season()
		_expect(run.season(1) == Seasons.after(before), "what the sheet promises is what comes (%s to %s)" % [before, run.season(1)], failures)

static func _replant(failures: Array[String]) -> void:
	var id := "consumable.replant"
	var first := C48._report(1, [6, 9, 10], [1, 2, 3, 4, 5, 7, 8])
	var left := [1, 2, 3, 4, 5, 7, 8]
	_expect(Tactics.kind(id) == "replant" and Tactics.blocked(id, _at(2, left, [first])).is_empty(), "Replant is played before roll 2", failures)
	_expect(Tactics.blocked(id, _at(1, ALL)) == "Replant is played before roll 2.", "and not before roll 1", failures)
	_expect(Tactics.blocked(id, _at(2, left + [6, 9, 10], [first], {"regrown": [6, 9, 10]})) == "Replant: No fallen pin can stand back up.", "nor when every fallen pin has grown back", failures)
	_expect(not Tactics.blocked(id, _at(2, [1, 2, 3, 4, 5, 7, 8], [first], {"regrown": [6, 9, 10]})).is_empty(), "nor does a pin grow back twice, whatever stands on its spot", failures)
	_expect(Tactics.blocked(id, _at(2, ALL, [C48._report(1, [], ALL)])) == "Replant: No fallen pin can stand back up.", "nor after a miss", failures)

static func _tanglevine(failures: Array[String]) -> void:
	var id := "consumable.tanglevine"
	_expect(Tactics.kind(id) == "tangle" and Tactics.blocked(id, _at(1, ALL)).is_empty() and Tactics.blocked(id, _at(2, [7, 10], [C48._report(1, [1], [7, 10])])).is_empty(), "Tanglevine is played before either roll", failures)
	var none := "Tanglevine needs two standing pins that are not tied yet."
	var tie := {"kind": "tangle", "item_id": id, "roll": 2, "spots": [7, 10]}
	_expect(Tactics.blocked(id, _at(2, [7])) == none and Tactics.blocked(id, _at(2, [7, 10], [C48._report(1, [1], [7, 10])], {}, [tie])) == none, "one pin has nothing to be tied to, and a pair is tied once", failures)
	var three: Array = Tactics.tangle_options(_at(2, [4, 7, 10]).rack, [tie], [C48._report(1, [1], [4, 7, 10])])
	_expect(three == [{"position": 4, "to": [7, 10]}, {"position": 7, "to": [4]}, {"position": 10, "to": [4]}], "any two standing pins, at any distance (%s)" % str(three), failures)
	# A tie counts from the roll it was made for: a pin that grew back can be tied.
	var fell := C48._report(1, [6, 9, 10], [1, 2, 3, 4, 5, 7, 8])
	var early := {"kind": "tangle", "item_id": id, "roll": 1, "spots": [6, 7]}
	var late := {"kind": "tangle", "item_id": id, "roll": 2.0, "spots": [6.0, 7.0]}
	_expect(Tactics.vines([early], []) == [[6, 7]] and Tactics.vines([early], [fell]).is_empty(), "a tie made before roll 1 is spent when a pin of it falls", failures)
	_expect(Tactics.vines([late], [fell]) == [[6, 7]] and Tactics.vines([late], [fell, C48._report(2, [6], [7])]).is_empty(), "one made before roll 2 on a regrown pin holds, as saved (%s)" % str(Tactics.vines([late], [fell])), failures)

static func _greenhouse(catalogue: Dictionary, failures: Array[String]) -> void:
	_expect(Upgrades.kind("shop_upgrade.greenhouse") == "keep_offer", "the Greenhouse keeps an offer", failures)
	var run = C50._run(catalogue)
	run.money = 50
	var shop = Shop.create(catalogue, 5)
	shop.open_visit(run)
	_expect(shop.keep_blocked(0, run) == "no Greenhouse" and run.place("shop_upgrade.greenhouse", 6, "upgrade:new").is_empty() and shop.keep_blocked(0, run).is_empty(), "bought as a License, it opens the choice", failures)
	var full: int = shop.offers[0].price
	var id: String = shop.offers[0].item_id
	shop.keep(0, run)
	shop.open_visit(run)
	_expect(shop.offers[0].item_id == id and shop.offers[0].price == full - 1, "and the offer waits for the next visit, $1 cheaper (%s)" % str(shop.offers[0]), failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"consumable.smoker": "Honeyed pins fall like any other this roll, and still pay",
		"consumable.leap_year": "Before a roll: The season moves on by one, for the rest of the run",
		"consumable.replant": "Before roll 2: A fallen pin stands back up, and pays again if it falls",
		"consumable.tanglevine": "Before a roll: Tie two standing pins. When one falls, so does the other",
		"shop_upgrade.greenhouse": "Keep one offer for the next visit: $1 cheaper each visit it waits · Kept",
	}
	for id in texts:
		_expect(ScoreLog.item_text(items[id]).containsn(texts[id]), "%s's rules text: %s" % [id, ScoreLog.item_text(items[id])], failures)
