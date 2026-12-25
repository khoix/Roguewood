extends RefCounted
## E18-C52 (DC-NA2, W21-11, batches E17-D42 and E17-D43): Nature's opening pool, sixteen
## initial items on E18-C48's and E18-C50's rules, each carrying its fixture's rules
## exactly and scored through the real FrameBuilder and resolver:
## - balls: Acorn (gains weight with each strike), Homing (returns to the hand after one);
## - pins: Honeycomb (honeys the leave; bees), Orchard (pays by the season), Clover (one
##   fall in four adds 50);
## - ball modifications: Moss Wrap (through Thorns and moss), Beeswax (frees honeyed pins
##   on any contact; bees), Harvest Edge (+6 Mult in Autumn);
## - pin modifications: Graft (a neighbour's kind too), Honey Jar (+25 honeyed; bees), Ivy
##   (+3 Value a frame in place);
## - Charms: Almanac, Busy Bees (bees), Food Chain, Second Crop, Late Bloomer.
## They stayed out of every League but Nature's own sets and fixtures (ContentSet.PENDING)
## until Nature went live (E22-L07, W21-15). J03C52 plays them in the real game.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Deck = preload("res://src/rules/card_deck.gd")
const Authored = preload("res://src/content/authored_batches.gd")
const C42 = preload("res://tests/mechanics_c42_test.gd")
const C48 = preload("res://tests/mechanics_c48_test.gd")
const C50 = preload("res://tests/mechanics_c50_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const D42 := ["ball.acorn", "ball.homing", "pin.honeycomb", "pin.orchard", "pin.clover", "ball_mod.moss_wrap", "ball_mod.beeswax", "ball_mod.harvest_edge"]
const D43 := ["pin_mod.graft", "pin_mod.honey_jar", "pin_mod.ivy", "charm.almanac", "charm.busy_bees", "charm.food_chain", "charm.second_crop", "charm.late_bloomer"]
const IDS := D42 + D43
## The bee items: supplemental to the League (owner, 2026-12-22).
const BEES := ["pin.honeycomb", "ball_mod.beeswax", "pin_mod.honey_jar", "charm.busy_bees"]
const RULES := ["effects", "physics", "honeys", "regrows", "returns", "wanders", "grafts", "evergreen", "keeps_honey", "reach"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("nature_c52")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.size() == 16 and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and not items[id].completeness.integrated and float(items[id].pool_weight) == 1.0 and items[id].unlock == {"kind": "initial", "prerequisites": []}), "the sixteen are in the Nature fixture's catalogue (J03C52), implemented, initial, at shop weight 1: %s" % str(content.errors), failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_pending(items, failures)
	_twins(items, failures)
	_balls(catalogue, items, failures)
	_honey(catalogue, items, failures)
	_seasons(catalogue, failures)
	_clover(catalogue, failures)
	_pin_mods(catalogue, failures)
	_charms(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the sixteen validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c52: " + label)

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, context: Dictionary = {}, extras: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, extras, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors, "score": -1, "pin_value": -1.0, "mult": -1.0, "category": "", "events": [], "future_effects": []}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

static func _roll(roll: int, falls: Array, standing: Array, ball: String = "ball.house") -> Dictionary:
	return C48._report(roll, falls, standing, ball)

static func _strike() -> Dictionary:
	return _roll(1, ALL, [])

static func _run(catalogue: Dictionary, pins: Dictionary = {}, charms: Array = [], deck: Array = []) -> RefCounted:
	return C50._run(catalogue, pins, {}, charms, deck)

## W21-15 (E22-L07): Nature is live, and its items are shared once unlocked (as Foundry's).
static func _pending(items: Dictionary, failures: Array[String]) -> void:
	for set_id in ContentSet.LEAGUES + ["slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all sixteen are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.nature"), "ContentSet.PENDING no longer lists Nature", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)
	var homes: Dictionary = Contracts.read_json("res://content/catalogue/homes.json").homes
	_expect(IDS.all(func(id): return homes.get(id) == "nature"), "their home League is Nature", failures)
	var by_name := {}
	for batch in Authored.load_all():
		by_name[batch.data.batch] = batch.data
	for pair in [["E17-D42", D42], ["E17-D43", D43]]:
		var data: Dictionary = by_name.get(pair[0], {})
		_expect(data.get("definitions", [null]).is_empty() and data.get("landed", []).map(func(l): return l.id) == pair[1] and data.landed.all(func(l): return l.landed_in == "E18-C52"), "%s lands its eight in E18-C52" % pair[0], failures)
	_expect(IDS.filter(func(id): return "honey" in items[id].synergy_tags) == BEES, "four of the sixteen are bee items, tagged so (%s)" % str(IDS.filter(func(id): return "honey" in items[id].synergy_tags)), failures)
	_expect(IDS.all(func(id): return "nature" in items[id].synergy_tags and String(items[id].downside).length() > 20), "each is tagged Nature and names its tradeoff", failures)

## Each item carries what E18-C48 or E18-C50 tested on its fixture, exactly.
static func _twins(items: Dictionary, failures: Array[String]) -> void:
	var fixtures := {}
	for item in C50.fixtures().items: # which holds mechanics_c48's too
		fixtures[item.id] = item
	for id in IDS:
		var twin: Dictionary = fixtures.get(String(id).replace(".", ".test_"), {})
		_expect(not twin.is_empty() and RULES.all(func(key): return JSON.parse_string(JSON.stringify(items[id].get(key))) == JSON.parse_string(JSON.stringify(twin.get(key)))),
			"%s carries its fixture's rules exactly (%s)" % [id, str(RULES.filter(func(key): return JSON.stringify(items[id].get(key)) != JSON.stringify(twin.get(key))))], failures)

static func _balls(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, {}, [], ["ball.acorn", "ball.homing"])
	var acorn: Dictionary = items["ball.acorn"]
	var weights: Array = []
	for i in 16:
		weights.append(snappedf(float(ItemPhysics.ball(acorn).mass_scale) * float(ItemPhysics.roll_rules(acorn, {}, false, {}, 1, run.card_strikes("card-1")).get("mass_scale", 1.0)), 0.001))
		run.card_struck("card-1")
		run.card_struck("card-2")
	_expect(weights == range(16).map(func(i): return snappedf(minf(0.85 + 0.05 * i, 1.5), 0.001)), "the Acorn Ball gains 0.05 with each strike, from 0.85 to 1.5 (%s)" % str(weights), failures)
	_expect(run.card_strikes("card-1") == 16 and run.card_strikes("card-2") == 0, "on its own card: the Homing Ball keeps no count", failures)
	_expect(bool(items["ball.homing"].returns) and items["ball.homing"].effects.is_empty() and not acorn.has("returns"), "only the Homing Ball returns", failures)
	var deck = Deck.create(["ball.homing", "ball.acorn", "ball.hook"], 5)
	deck.start_frame()
	deck.play("card-1", 1)
	_expect("card-1" in deck.discard and deck.recall("card-1") and "card-1" in deck.hand and "card-1" not in deck.discard, "a thrown Homing Ball's card can come back from the discard pile", failures)
	_expect(ItemPhysics.roll_rules(items["ball.hook"], items["ball_mod.moss_wrap"]).get("thorn_hold", false) and ItemPhysics.roll_rules(items["ball.hook"], items["ball_mod.moss_wrap"]).get("moss_hold", false)
		and is_equal_approx(float(ItemPhysics.roll_rules(items["ball.hook"], items["ball_mod.moss_wrap"]).spin_scale), 0.85), "Moss Wrap holds its ball through Thorns and moss, at 0.85 of its hook", failures)

static func _honey(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var item_of := func(id: String) -> Dictionary: return Builder.item(catalogue, id)
	var loadout := C48._loadout({10: "pin.honeycomb"}, {4: "pin_mod.honey_jar"}, ["charm.busy_bees"])
	var first := _roll(1, [1, 2, 3, 5, 6, 8, 9, 10], [4, 7])
	var leave := Regrowth.between(loadout, item_of, first)
	_expect(leave == {"honey": {4: 25, 7: 25}} and Regrowth.between(loadout, item_of, _strike()).is_empty() and Regrowth.between(loadout, item_of, _roll(1, [1, 2], [3, 4, 5, 6, 7, 8, 9, 10])).is_empty(),
		"the Honeycomb Pin down on roll 1 honeys the leave; a strike, or itself left standing, honeys none (%s)" % str(leave), failures)
	var two := Regrowth.between(C48._loadout({10: "pin.honeycomb", 9: "pin.honeycomb"}), item_of, first)
	_expect(two == {"honey": {4: 50, 7: 50}}, "two Honeycomb Pins add their honey together (%s)" % str(two), failures)
	var spare := _resolve(catalogue, loadout, [first, _roll(2, [4, 7], [])], leave, {2: ["ball_mod.beeswax"]})
	_expect(spare.category == "spare" and spare.pin_value == 120.0 + 50.0 + 25.0 and spare.mult == 2.0 + 6.0, "the spare pays 25 for each honeyed pin, the Honey Jar 25 more, Busy Bees +3 Mult each and Beeswax costs nothing (%s × %s)" % [str(spare.pin_value), str(spare.mult)], failures)
	var dry := _resolve(catalogue, C48._loadout({}, {4: "pin_mod.honey_jar"}, ["charm.busy_bees"]), [first, _roll(2, [4, 7], [])], {}, {2: ["ball_mod.beeswax"]})
	_expect(dry.pin_value == 120.0 and dry.mult == 1.0, "without honey none of them pays, and Beeswax costs 1 Mult (%s × %s)" % [str(dry.pin_value), str(dry.mult)], failures)
	_expect(is_equal_approx(float(ItemPhysics.roll_rules(items["ball.hook"], items["ball_mod.beeswax"]).get("honey_reach", 0.0)), 0.5), "Beeswax frees on any contact", failures)

static func _seasons(catalogue: Dictionary, failures: Array[String]) -> void:
	var paid := {}
	for season in Seasons.ORDER:
		var r := _resolve(catalogue, C48._loadout({3: "pin.orchard"}, {}, ["charm.almanac"]), [_strike()], {"season": season}, {1: ["ball_mod.harvest_edge"]})
		paid[season] = [C48._sum(r, "pin:3"), C48._sum(r, "roll:1", "add_mult"), C48._sum(r, "charm:1"), r.mult, r.future_effects.reduce(func(t, e): return t + float(e.amount), 0.0)]
	_expect(paid == {"spring": [5.0, 0.0, 40.0, 4.0, 0.0], "summer": [15.0, 0.0, 0.0, 10.0, 0.0], "autumn": [45.0, 6.0, 0.0, 15.0, 0.0], "winter": [5.0, 0.0, 0.0, 4.0, 2.0]},
		"by season: the Orchard Pin, Harvest Edge, and the Almanac's Value, Mult and money (%s)" % str(paid), failures)

static func _clover(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, {7: "pin.clover"})
	var lucky := 0
	for i in 400:
		var luck: Dictionary = run.draw_luck([7], {})
		var got := C48._sum(_resolve(catalogue, run.loadout(), [_strike()], {"luck": luck}), "pin:7")
		if got != (55.0 if int(luck[7][0]) < 25 else 5.0):
			_expect(false, "a Clover Pin's fall pays 5, or 55 on a draw under 25 (%s for %s)" % [str(got), str(luck)], failures)
			return
		lucky += int(got == 55.0)
	_expect(lucky > 70 and lucky < 130, "about one fall in four is lucky (%d of 400)" % lucky, failures)

static func _pin_mods(catalogue: Dictionary, failures: Array[String]) -> void:
	# Graft: an Orchard Pin grafted from its Wood neighbour counts as Wood too.
	var loadout := C48._loadout({2: "pin.orchard", 3: "pin.orchard"}, {2: "pin_mod.graft"}, ["charm.wood_grain"])
	var grain := func(links: Dictionary) -> float:
		var with_links: Dictionary = loadout.duplicate(true)
		with_links["pin_mod_links"] = links
		return C48._sum(_resolve(catalogue, with_links, [_strike()], {"season": "summer"}), "charm:1")
	_expect(grain.call({2: 1}) - grain.call({}) == 3.0 and grain.call({}) == 24.0 and grain.call({2: 3}) == 24.0, "Wood Grain counts it as the ninth Wood Pin, and not when it is grafted from its own kind (%s, %s)" % [str(grain.call({2: 1})), str(grain.call({}))], failures)
	# Ivy: 3 for each frame in place, up to 30; moved, it starts again.
	var run = _run(catalogue)
	run.rack[5].mod = "pin_mod.ivy"
	var paid: Array = []
	for i in 13:
		var r := _resolve(catalogue, run.loadout(), [_strike()])
		paid.append(C48._sum(r, "pin:5") - 10.0)
		run.settle_pins(r.frame.rolls, {}, 0)
	_expect(paid == range(13).map(func(i): return 3.0 * mini(i, 10)), "Ivy adds 3 for each frame in place, up to 30 (%s)" % str(paid), failures)
	run.shift_rack()
	_expect(run.rack[6].mod == "pin_mod.ivy" and C48._sum(_resolve(catalogue, run.loadout(), [_strike()]), "pin:6") == 10.0, "moved along, it starts again", failures)

static func _charms(catalogue: Dictionary, failures: Array[String]) -> void:
	# Food Chain: the ball takes 1, 3 and 5; seven fall to other pins.
	var hits := [[1, "ball"], [2, "pin", 1], [3, "ball"], [4, "pin", 2], [5, "ball"], [6, "pin", 3], [7, "pin", 4], [8, "pin", 5], [9, "pin", 6], [10, "pin", 6]]
	var chain := _resolve(catalogue, C48._loadout({}, {}, ["charm.food_chain"]), [C42._caused(1, hits, ALL)])
	_expect(C48._sum(chain, "charm:1") == 56.0, "Food Chain pays 2, 4, 6 and on: 56 for seven toppled pins (%s)" % str(C48._sum(chain, "charm:1")), failures)
	var regrown := [_roll(1, [1, 2, 3], [4, 5, 6, 7, 8, 9, 10]), _roll(2, [2, 3], [1, 4, 5, 6, 7, 8, 9, 10])]
	var crop := _resolve(catalogue, C48._loadout({}, {}, ["charm.second_crop"]), regrown, {"regrown": [1, 2, 3]})
	_expect(C48._sum(crop, "charm:1") == 60.0, "Second Crop pays 30 for each of the two regrown pins down again, not the one left up (%s)" % str(C48._sum(crop, "charm:1")), failures)
	var run = _run(catalogue, {}, ["charm.late_bloomer"])
	var mults: Array = []
	for m in 7:
		mults.append(_resolve(catalogue, run.loadout(), [_strike()]).mult)
		run.settle_match(1)
	_expect(mults == [4.0, 4.0, 4.0, 4.0, 7.0, 7.0, 7.0], "Late Bloomer sleeps for four matches, then ×1.75 for good (%s)" % str(mults), failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"ball.acorn": ["Mass ×0.85", "Mass +0.05 with each strike it throws, up to ×1.5"], "ball.homing": ["A strike brings it back to your hand for the next frame"],
		"pin.honeycomb": ["+10 Value when down", "When it falls on the first roll, it honeys every pin left standing", "+25 Value"],
		"pin.orchard": ["+5 Value when down (in Spring or Winter)", "+15 Value when down (in Summer)", "+45 Value when down (in Autumn)"], "pin.clover": ["+5 Value when down", "+50 Value when down (one fall in four)"],
		"ball_mod.moss_wrap": ["Hook ×0.85", "Its ball rolls straight through the Thorns", "Moss never slows its ball"], "ball_mod.beeswax": ["−1 Mult (no honey), never below 1", "Frees honeyed pins on any contact"],
		"ball_mod.harvest_edge": ["+6 Mult (in Autumn)"], "pin_mod.graft": ["Its pin also counts as the kind of a neighbour you choose"], "pin_mod.honey_jar": ["+25 Value when down (honeyed)"],
		"pin_mod.ivy": ["+3 Value per frame its pin has stayed on its spot, at most 30 when down"], "charm.almanac": ["+40 Value (in Spring)", "+6 Mult (in Summer)", "×1.50 Mult (in Autumn)", "+$2 (in Winter)"],
		"charm.busy_bees": ["+3 Mult per honeyed pin down"], "charm.food_chain": ["Each pin another pin topples pays more than the last: +2, +4, +6 and so on"],
		"charm.second_crop": ["+30 Value per regrown pin down again"], "charm.late_bloomer": ["×1.75 Mult (once grown to 4)", "Grows +1 after each match"],
	}
	_expect(texts.size() == IDS.size(), "every item's words are checked", failures)
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(texts[id].all(func(part): return text.contains(part)), "%s's rules text: %s" % [id, text], failures)
