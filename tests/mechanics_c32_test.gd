extends RefCounted
## E18-C32 (DC-R3, batch E17-D27): the rest of Royal's initial items, through the real
## FrameBuilder and resolver, the tactics, the shop and the run's settlement:
## - Rear Guard: +60 Value once, when 7, 8, 9 and 10 have all fallen;
## - Sentries: +70 Value once, when both corners (7 and 10) have fallen;
## - Rank and File: +2 Mult for each row of the rack cleared (per `rows_cleared`);
## - Second Audience: under One and Done, played before roll 1, the frame gets its
##   second roll (Tactics.active_rules drops One and Done for the frame);
## - Royal Decree: before roll 1, one rack pin's Value counts double this frame
##   (context `decree`), before Dull Pins;
## - Royal Warrant: the first offer of every visit and reroll is a positional item;
## - Treasury: for interest, each non-Wood rack pin counts as $3 held.
## They stay out of House, Neon and Salvage (ContentSet.PENDING) until E22-L04.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Shop = preload("res://src/rules/shop.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["charm.rear_guard", "charm.sentries", "charm.rank_and_file", "consumable.second_audience", "consumable.royal_decree",
	"shop_upgrade.royal_warrant", "shop_upgrade.treasury"]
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
	_rear_guard(catalogue, failures)
	_sentries(catalogue, failures)
	_rank_and_file(catalogue, failures)
	_second_audience(failures)
	_decree(catalogue, failures)
	_warrant(content, failures)
	_treasury(catalogue, failures)
	_contract(failures)
	_words(items, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c32: " + label)

static func _loadout(pins: Dictionary = {}, charms: Array = [], pin_mods: Dictionary = {}) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	return {"pins": rack, "charms": charms, "pin_mods": pin_mods}

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, {}, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	result["owners"] = built.owners
	return result

static func _strike() -> Array:
	return [Scoring.report(1, ALL, ALL)]

## Roll 1 felling `first`, roll 2 the rest of `down` (a spare when `down` is all ten).
static func _frame(first: Array, down: Array) -> Array:
	var standing: Array = ALL.filter(func(p): return p not in first)
	return [Scoring.report(1, first, ALL), Scoring.report(2, down.filter(func(p): return p not in first), standing)]

static func _gain(catalogue: Dictionary, charm: String, reports: Array, key: String) -> float:
	var with := _resolve(catalogue, _loadout({}, [charm]), reports)
	var without := _resolve(catalogue, _loadout(), reports)
	return float(with[key]) - float(without[key]) if with.ok and without.ok else -1.0

static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(not IDS.any(func(id): return id in ids), "%s: none of the seven is in its catalogue (no shop, no collection)" % set_id, failures)
	_expect(IDS.all(func(id): return id in ContentSet.PENDING.get("league.royal", [])), "ContentSet.PENDING lists the seven under Royal", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and not graph.catalogue.items.any(func(i): return i.id in IDS), "the production Career graph leaves them out", failures)

static func _rear_guard(catalogue: Dictionary, failures: Array[String]) -> void:
	var c := "charm.rear_guard"
	_expect(_gain(catalogue, c, _strike(), "pin_value") == 60.0, "a strike: +60 once (%s)" % _gain(catalogue, c, _strike(), "pin_value"), failures)
	var back := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].filter(func(p): return p != 5)
	_expect(_gain(catalogue, c, _frame(back, back), "pin_value") == 60.0, "the back row down with pin 5 standing: +60", failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3, 4, 5, 6, 7, 8, 9], [1, 2, 3, 4, 5, 6, 7, 8, 9]), "pin_value") == 0.0, "three of the four (the 10 standing): nothing", failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3, 7, 8], ALL), "pin_value") == 60.0, "a spare that finishes the back row on roll 2: +60", failures)
	var r := _resolve(catalogue, _loadout({}, [c]), _strike())
	var event: Dictionary = r.events.filter(func(e): return e.get("source", "") == "charm:1")[0] if r.ok else {}
	_expect(int(event.get("count", 0)) == 1, "one payment, not one per pin (count %s)" % str(event.get("count")), failures)

static func _sentries(catalogue: Dictionary, failures: Array[String]) -> void:
	var c := "charm.sentries"
	_expect(_gain(catalogue, c, _strike(), "pin_value") == 70.0, "a strike: +70 once", failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3, 4, 5, 6, 8, 9], ALL), "pin_value") == 70.0, "the 7-10 split converted: +70", failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3, 4, 5, 6, 8, 9], [1, 2, 3, 4, 5, 6, 8, 9, 10]), "pin_value") == 0.0, "the 10 alone: nothing", failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3, 4, 5, 6, 8, 9, 10], [1, 2, 3, 4, 5, 6, 8, 9, 10]), "pin_value") == 0.0, "the 7 standing: nothing", failures)

static func _rank_and_file(catalogue: Dictionary, failures: Array[String]) -> void:
	var c := "charm.rank_and_file"
	_expect(_gain(catalogue, c, _strike(), "mult") == 8.0, "a strike clears four rows: +8 Mult (%s)" % _gain(catalogue, c, _strike(), "mult"), failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3], [1, 2, 3]), "mult") == 4.0, "the head pin and 2-3: two rows, +4", failures)
	_expect(_gain(catalogue, c, _frame([1, 2, 3, 4, 5, 6, 7, 8, 9], [1, 2, 3, 4, 5, 6, 7, 8, 9]), "mult") == 6.0, "the 10 standing: three rows, +6", failures)
	_expect(_gain(catalogue, c, _frame([2, 3, 4, 5, 6, 7, 8, 9, 10], [2, 3, 4, 5, 6, 7, 8, 9, 10]), "mult") == 6.0, "the head pin standing: three rows, +6", failures)
	_expect(_gain(catalogue, c, _frame([2, 4, 7], [2, 4, 7]), "mult") == 0.0, "no whole row: nothing", failures)
	var cap := RivalRules.frame_context(["boss_rule.mult_cap"], {})
	var r := _resolve(catalogue, _loadout({}, ["charm.pin_counter", "charm.pin_counter", c]), _strike(), cap)
	_expect(r.ok and float(r.mult) == 20.0, "Mult Cap holds it at 20 (%s)" % str(r.get("mult")), failures)

static func _at(roll_index: int, rules: Array, actions: Array = [], thrown: int = 0) -> Dictionary:
	return {"roll_index": roll_index, "thrown": thrown, "boss": true, "rules": rules, "rack": {}, "run": null, "actions": actions, "mended": false}

static func _second_audience(failures: Array[String]) -> void:
	var id := "consumable.second_audience"
	_expect(Tactics.kind(id) == "second_roll", "a tactic (second_roll)", failures)
	_expect(Tactics.blocked(id, _at(1, [OAD])).is_empty(), "plays before roll 1 under One and Done", failures)
	_expect(Tactics.blocked(id, _at(1, ["boss_rule.mult_cap"])) == "Second Audience is played in a match with One and Done.", "refused without One and Done", failures)
	_expect(not Tactics.blocked(id, _at(1, [OAD], [], 1)).is_empty() and not Tactics.blocked(id, _at(2, [OAD])).is_empty(), "refused once a roll is thrown", failures)
	var played := [{"kind": "second_roll", "item_id": id, "roll": 1}]
	_expect(Tactics.blocked(id, _at(1, [OAD], played)) == "Second Audience: This frame already has its second roll.", "one a frame", failures)
	_expect(not Tactics.blocked(id, _at(1, [OAD], [{"kind": "waive_rule", "item_id": "consumable.rule_waiver", "roll": 1, "rules": [OAD]}])).is_empty(), "refused once a Rule Waiver lifted the rules", failures)
	var champion := [OAD, "boss_rule.court_order"]
	_expect(Tactics.active_rules(champion, played) == ["boss_rule.court_order"], "it lifts One and Done only; Court Order stays", failures)
	_expect(not RivalRules.single_roll(Tactics.active_rules(champion, played)) and RivalRules.single_roll(Tactics.active_rules(champion, [])), "the frame is no longer single-roll", failures)
	# The resolver then takes the two-roll frame (no single_roll in the context).
	var reports := [Scoring.report(1, [1, 2, 3, 4, 5], ALL), Scoring.report(2, [6, 7, 8, 9, 10], [6, 7, 8, 9, 10])]
	_expect(Builder.is_complete(reports, false) and not Builder.is_complete(reports.slice(0, 1), false), "the frame completes with its second roll", failures)

static func _decree(catalogue: Dictionary, failures: Array[String]) -> void:
	var id := "consumable.royal_decree"
	_expect(Tactics.kind(id) == "decree", "a tactic (decree)", failures)
	_expect(Tactics.blocked(id, _at(1, [])).is_empty() and not Tactics.blocked(id, _at(2, [])).is_empty() and not Tactics.blocked(id, _at(1, [], [], 1)).is_empty(), "played before roll 1 only", failures)
	var played := [{"kind": "decree", "item_id": id, "roll": 1, "position": 7, "pin": "pin.wood"}]
	_expect(Tactics.decree(played) == 7 and Tactics.decree([]) == 0 and not Tactics.blocked(id, _at(1, [], played)).is_empty(), "the spot it decreed; one a frame", failures)
	var plain := _resolve(catalogue, _loadout({7: "pin.glass"}), _strike())
	var r := _resolve(catalogue, _loadout({7: "pin.glass"}), _strike(), {"decree": 7})
	_expect(r.ok and plain.ok and float(r.pin_value) - float(plain.pin_value) == float(_spot_value(plain, 7)), "a decreed Glass Pin's Value counts twice (+%s)" % str(_spot_value(plain, 7)), failures)
	var decreed: Array = r.events.filter(func(e): return e.has("decreed_from")) if r.ok else []
	_expect(not decreed.is_empty() and decreed.all(func(e): return e.get("source", "") == "pin:7" and float(e.amount) == float(e.decreed_from) * 2.0), "only pin 7's events are doubled, and they say so", failures)
	var standing := [Scoring.report(1, ALL.filter(func(p): return p != 7), ALL), Scoring.report(2, [], [7])]
	var stood := _resolve(catalogue, _loadout(), standing, {"decree": 7})
	_expect(stood.ok and stood.pin_value == _resolve(catalogue, _loadout(), standing).pin_value, "a decreed pin left standing adds nothing more", failures)
	# A modification's Value on the spot is the pin's too; Dull Pins scales the doubled Value.
	var mod := _resolve(catalogue, _loadout({}, [], {1: "pin_mod.spearhead"}), _strike(), {"decree": 1})
	var mod_plain := _resolve(catalogue, _loadout({}, [], {1: "pin_mod.spearhead"}), _strike())
	_expect(mod.ok and float(mod.pin_value) - float(mod_plain.pin_value) == float(_spot_value(mod_plain, 1)), "Spearhead on the decreed head pin doubles too", failures)
	var dull := RivalRules.frame_context(["boss_rule.dull_pins"], {"decree": 1})
	var dulled := _resolve(catalogue, _loadout(), _strike(), dull)
	var head: Array = dulled.events.filter(func(e): return e.get("source", "") == "pin:1" and e.get("op", "") == "add_value") if dulled.ok else []
	_expect(not head.is_empty() and float(head[0].amount) == floorf(20.0 * float(dull.pin_value_scale)) and float(head[0].dulled_from) == 20.0, "under Dull Pins the doubled 20 is scaled (%s)" % str(head), failures)
	var frame := {"schema_version": 2, "pins": [], "rolls": [], "charms": [], "context": {"decree": 11}}
	_expect(Rules.validate(frame).any(func(e): return String(e).contains("context.decree")), "a frame refuses a decree off the rack", failures)

static func _spot_value(result: Dictionary, spot: int) -> float:
	var total := 0.0
	for e in result.get("events", []):
		if e.get("source", "") == "pin:%d" % spot and e.get("op", "") == "add_value": total += float(e.amount)
	return total

static func _warrant(content: Dictionary, failures: Array[String]) -> void:
	# Royal's positional items are offered once Royal is live; here the fixture's
	# catalogue with their weight set, as E22-L04 will.
	var catalogue: Dictionary = content.catalogue.duplicate(true)
	for item in catalogue.items:
		if item.id in ContentSet.PENDING["league.royal"]: item.pool_weight = 1
	var positional := func(id): return Upgrades.POSITIONAL in content.catalogue.items.filter(func(i): return i.id == id)[0].synergy_tags
	var seen_positional := 0
	var seen_other_category := false
	for seed in range(1, 25):
		var run = Inventory.create(catalogue, content.kit.pins, content.kit.deck, 100)
		run.upgrades.append(Inventory._entry("shop_upgrade.royal_warrant", 6))
		var shop = Shop.create(catalogue, seed)
		shop.open_visit(run, 3)
		for i in 2:
			var first: Dictionary = shop.offers.filter(func(o): return o.slot == 0)[0]
			if first.item_id != "" and positional.call(first.item_id): seen_positional += 1
			if first.item_id != "" and not run.item(first.item_id).category == "charm": seen_other_category = true
			_expect(shop.selection_log.filter(func(e): return e.slot == 0)[-1].get("warrant", false), "seed %d: the first offer was drawn under the Warrant" % seed, failures)
			shop.reroll(run)
	_expect(seen_positional == 48, "every first offer (24 visits, each rerolled once) is positional (%d)" % seen_positional, failures)
	_expect(seen_other_category, "it can be a pin, ball, modification or tactical card, not only a Charm", failures)
	var plain = Inventory.create(catalogue, content.kit.pins, content.kit.deck, 100)
	var shop = Shop.create(catalogue, 3)
	shop.open_visit(plain, 3)
	_expect(not shop.selection_log.any(func(e): return e.get("warrant", false)) and plain.item(shop.offers[0].item_id).category == "charm", "without it the first offer is a Charm, as before", failures)

static func _treasury(catalogue: Dictionary, failures: Array[String]) -> void:
	var pins := ["pin.ruby", "pin.gold", "pin.gold", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]
	var run = Inventory.create(catalogue, pins, ["ball.hammer"], 0)
	_expect(Upgrades.interest(0, run) == 0 and Upgrades.savings(run) == 0, "without it: no savings, no interest at $0", failures)
	run.upgrades.append(Inventory._entry("shop_upgrade.treasury", 5))
	_expect(Upgrades.savings(run) == 9 and Upgrades.interest(0, run) == 1, "three non-Wood pins count as $9: $1 of interest at $0 held (%d)" % Upgrades.interest(0, run), failures)
	_expect(Upgrades.interest(6, run) == 3 and Upgrades.interest(100, run) == 3, "the cap still applies ($15 counted, $3)", failures)
	run.upgrades.append(Inventory._entry("shop_upgrade.savings_book", 6))
	_expect(Upgrades.interest(100, run) == 5, "with a Savings Book the cap is $5", failures)
	run.money = 1
	var summary: Dictionary = run.settle_match(2)
	_expect(int(summary.interest) == 2, "the match's settlement pays it ($1 + $9 counted: $2)", failures)

## The rows count: the catalogue and its schema take `rows_cleared`, with no item id.
static func _contract(failures: Array[String]) -> void:
	var whole: Dictionary = Contracts.read_json("res://content/catalogue.json")
	_expect(Contracts.validate("catalogue", whole).is_empty(), "the catalogue with the seven validates", failures)
	var bad: Dictionary = whole.duplicate(true)
	for item in bad.items:
		if item.id == "charm.rank_and_file": item.effects[0]["per"] = "rows_cleared:pin.wood"
	_expect(not Contracts.validate("catalogue", bad).is_empty(), "the contract refuses rows_cleared:<id>", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var names := {}
	for id in items: names[id] = items[id].name
	var texts := {
		"charm.rear_guard": "+60 Value when 7, 8, 9 and 10 are all down",
		"charm.sentries": "+70 Value when 7 and 10 are both down",
		"charm.rank_and_file": "+2 Mult per row of the rack cleared",
		"consumable.second_audience": "One and Done: This frame gets its second roll",
		"consumable.royal_decree": "Before roll 1: One rack pin's Value counts double this frame",
		"shop_upgrade.royal_warrant": "The first offer is always a positional item · kept",
		"shop_upgrade.treasury": "Interest counts each non-Wood rack pin as $3 held · kept",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id], names)
		_expect(text.contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	var faces := {"charm.rear_guard": "+60 Value", "charm.sentries": "+70 Value", "charm.rank_and_file": "+2 Mult"}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id] and not String(face.detail).is_empty(), "%s's face leads with %s: %s" % [id, faces[id], str(face)], failures)
	var catalogue: Dictionary = ContentSet.load_set("royal_c29").catalogue
	var r := _resolve(catalogue, _loadout({}, ["charm.rear_guard"]), _strike())
	var steps := ScoreLog.steps(r, r.frame, names, r.owners)
	_expect(steps.any(func(s): return String(s.text).contains("Rear Guard +60 Value (7, 8, 9 and 10 down)")), "the log: Rear Guard +60 Value (7, 8, 9 and 10 down): %s" % str(steps.map(func(s): return s.text)), failures)
	r = _resolve(catalogue, _loadout(), _strike(), {"decree": 1})
	steps = ScoreLog.steps(r, r.frame, names, r.owners)
	_expect(steps.any(func(s): return String(s.text).contains("(Royal Decree: twice 10)")), "the log names the decree on the pin's line: %s" % str(steps.map(func(s): return s.text)), failures)
	_expect(Tactics.text({"kind": "decree", "position": 3, "pin": "pin.ruby"}, {"pin.ruby": "Ruby Pin"}) == "Royal Decree: pin 3 (Ruby Pin) counted double this frame.", "the decree's rule line", failures)
