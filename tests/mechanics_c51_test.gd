extends RefCounted
## E18-C51 (DC-NA1, W21-10, batch E17-D41): Nature's six earned items on E18-C48's and
## E18-C50's rules, each scored through the real FrameBuilder and resolver (and the run's
## inventory for what outlives the frame):
## - Hive Ball (Queenie's reward; bees): honeys every pin it leaves on roll 1, each worth
##   +25 Value as it falls; hooks 0.7 as much;
## - Heartwood Ball (the title's): ×0.1 more Mult for each year in the deck, up to ×2;
## - Goose Pin (Wren's): +5 Value × its spot; moves one spot along each frame;
## - Mushroom Pin (Briar's): +5 Value, grows back before roll 2, then +20;
## - Winter Store (Burl's): a fifth of the Autumn frame's points joins the Winter frame;
## - Wildwood (the champion's): one fallen pin grows back each frame; ×2 Mult on a spare
##   that fells a regrown pin again.
## They stayed out of every League but Nature's own sets and fixtures (ContentSet.PENDING)
## until Nature went live (E22-L07, W21-15). J03C51 plays them in the real game.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Shop = preload("res://src/rules/shop.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Authored = preload("res://src/content/authored_batches.gd")
const LeagueSpecs = preload("res://src/content/league_specs.gd")
const C48 = preload("res://tests/mechanics_c48_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const WOOD_STRIKE := 140.0 # ten Wood Pins and a strike's own 40
const WOOD_SPARE := 120.0 # and a spare's own 20
const IDS := ["ball.hive", "ball.heartwood", "pin.goose", "pin.mushroom", "charm.winter_store", "charm.wildwood"]
## The gate that offers each: E17-L07's spine, as leagues/nature.json grants it.
const SPINE := {"pin.goose": "gate.wren_cleared", "pin.mushroom": "gate.briar_cleared", "ball.hive": "gate.queenie_cleared", "charm.winter_store": "gate.burl_cleared",
	"charm.wildwood": "gate.nature_champion_cleared", "ball.heartwood": "gate.nature_champion"}

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("nature_c51")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and not items[id].completeness.integrated and float(items[id].pool_weight) == 1.0),
		"the six are in the Nature fixture's catalogue (J03C51), implemented, at shop weight 1: %s" % str(content.errors), failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_pending(failures)
	_spine(failures)
	_hive(catalogue, items, failures)
	_heartwood(catalogue, failures)
	_goose(catalogue, failures)
	_mushroom(catalogue, failures)
	_winter_store(catalogue, failures)
	_wildwood(catalogue, failures)
	_together(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the six validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c51: " + label)

static func _loadout(pins: Dictionary = {}, charms: Array = []) -> Dictionary:
	return C48._loadout(pins, {}, charms)

static func _roll(roll: int, falls: Array, standing: Array, ball: String = "ball.house") -> Dictionary:
	return C48._report(roll, falls, standing, ball)

static func _strike(ball: String = "ball.house") -> Dictionary:
	return _roll(1, ALL, [], ball)

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, {}, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors, "score": -1, "pin_value": -1.0, "mult": -1.0, "category": ""}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

static func _run(catalogue: Dictionary, pins: Dictionary = {}, charms: Array = [], deck: Array = []) -> RefCounted:
	var run = Inventory.create(catalogue, ALL.map(func(p): return pins.get(p, "pin.wood")), deck, 50)
	for id in charms: run.charms.append(Inventory._entry(id, 0))
	run.seed_effects(77)
	return run

## What happens between the rolls, drawing the first pin offered.
static func _between(catalogue: Dictionary, loadout: Dictionary, first: Dictionary, charms: Array = []) -> Dictionary:
	var item_of := func(id: String) -> Dictionary: return Builder.item(catalogue, id)
	var kept := Regrowth.charms(charms.map(item_of))
	return Regrowth.between(loadout, item_of, first, {"charm_regrow": kept.regrow}, func(_n: int) -> int: return 0)

## W21-15 (E22-L07): Nature is live, and its items are shared once unlocked (as Foundry's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ContentSet.LEAGUES + ["slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all six are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.nature"), "ContentSet.PENDING no longer lists Nature", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)
	# Each waits for its gate: a shop with none open offers none of the six.
	var catalogue: Dictionary = ContentSet.load_set("nature_c51").catalogue
	var offered: Array = []
	for shop_seed in 40:
		var run = _run(catalogue)
		run.money = 100
		var shop = Shop.create(catalogue, shop_seed)
		shop.open_visit(run)
		offered.append_array(shop.offers.map(func(o): return o.item_id))
	_expect(offered.size() > 100 and not IDS.any(func(id): return id in offered), "and no shop offers one before its gate is open", failures)
	var homes: Dictionary = Contracts.read_json("res://content/catalogue/homes.json").homes
	_expect(IDS.all(func(id): return homes.get(id) == "nature"), "their home League is Nature", failures)

## The approved spine: each reward's gate is one nature.json grants, its item waits for it, and its
## design block says so.
static func _spine(failures: Array[String]) -> void:
	var designs: Dictionary = Authored.designs(Authored.load_all())
	var spec: Dictionary = LeagueSpecs.load_all().filter(func(s): return s.data.id == "league.nature").front().data
	var granted := {}
	for division in spec.divisions:
		for rival in division.rivals:
			for gate in rival.first_clear.unlocks: granted[gate] = true
	for gate in spec.championship.gates: granted[gate] = true
	_expect(_same(SPINE.values(), granted.keys()), "the League grants one gate for each of the six (%s)" % str(granted.keys()), failures)
	var items := {}
	for item in Contracts.read_json("res://content/catalogue.json").items: items[item.id] = item
	for id in SPINE:
		_expect(designs.has(id) and String(designs[id].pool).contains("(%s)" % SPINE[id]) and items[id].unlock.prerequisites == [SPINE[id]], "%s waits for its gate, %s, and its design names it" % [id, SPINE[id]], failures)

static func _same(a: Array, b: Array) -> bool:
	return a.size() == b.size() and a.all(func(x): return x in b)

static func _hive(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var profile: Dictionary = ItemPhysics.ball(items["ball.hive"])
	_expect(is_equal_approx(float(profile.spin_response), 0.7) and is_equal_approx(float(profile.mass_scale), 1.0), "it hooks 0.7 as much, at the House Ball's mass: %s" % str(profile), failures)
	var first := _roll(1, [1, 2, 3, 4, 5, 6, 8], [7, 9, 10], "ball.hive")
	var leave := _between(catalogue, _loadout(), first)
	_expect(leave == {"honey": {7: 25, 9: 25, 10: 25}}, "every pin it leaves is honeyed for 25 (%s)" % str(leave), failures)
	_expect(_between(catalogue, _loadout(), _roll(1, [1, 2, 3, 4, 5, 6, 8], [7, 9, 10])).is_empty(), "a House Ball honeys none", failures)
	_expect(_between(catalogue, _loadout(), _strike("ball.hive")).is_empty(), "nor does its own strike", failures)
	var spare := _resolve(catalogue, _loadout(), [first, _roll(2, [7, 9, 10], [])], leave)
	_expect(spare.ok and spare.category == "spare" and spare.pin_value == WOOD_SPARE + 75.0 and spare.mult == 2.0, "the spare pays 25 more for each honeyed pin (%s)" % str(spare.pin_value), failures)
	var one := _resolve(catalogue, _loadout(), [first, _roll(2, [9], [7, 10])], leave)
	_expect(one.ok and one.pin_value == 80.0 + 25.0, "one left standing pays nothing (%s)" % str(one.pin_value), failures)
	var strike := _resolve(catalogue, _loadout(), [_strike("ball.hive")])
	_expect(strike.score == _resolve(catalogue, _loadout(), [_strike()]).score, "it adds nothing else of its own", failures)

static func _heartwood(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, {}, [], ["ball.heartwood"])
	var uid: String = run.cards.keys().front()
	var mults: Array = []
	for m in 24:
		var loadout: Dictionary = run.loadout()
		loadout["roll_years"] = {1: run.card_years(uid)}
		mults.append(snappedf(_resolve(catalogue, loadout, [_strike("ball.heartwood")]).mult / 4.0, 0.001))
		run.settle_match(1)
	var wanted: Array = range(24).map(func(m): return snappedf(1.0 + 0.1 * mini(m / 2, 10), 0.001))
	_expect(mults == wanted, "×0.1 more for each two matches in the deck, ×2 from the tenth year (%s)" % str(mults), failures)
	var house: Dictionary = run.loadout()
	house["roll_years"] = {1: 9}
	_expect(_resolve(catalogue, house, [_strike()]).mult == 4.0, "another ball has no years to pay", failures)

static func _goose(catalogue: Dictionary, failures: Array[String]) -> void:
	var paid: Array = []
	var run = _run(catalogue, {8: "pin.goose"})
	run.rack[8]["growth"] = 3
	for i in 4:
		var spot: int = ALL.filter(func(p): return run.rack[p].item_id == "pin.goose").front()
		var result := _resolve(catalogue, run.loadout(), [_strike()])
		paid.append([spot, C48._sum(result, "pin:%d" % spot)])
		run.wander()
	_expect(paid == [[8, 40.0], [9, 45.0], [10, 50.0], [1, 5.0]], "it pays 5 × its spot, one spot further each frame, 10 around to 1 (%s)" % str(paid), failures)
	_expect(run.rack[2].item_id == "pin.goose" and int(run.rack[2].growth) == 3 and ALL.filter(func(p): return run.rack[p].item_id == "pin.goose").size() == 1, "the same pin all the way", failures)
	_expect(_resolve(catalogue, _loadout({8: "pin.goose"}), [_roll(1, [1, 2], [3, 4, 5, 6, 7, 8, 9, 10]), _roll(2, [], [3, 4, 5, 6, 7, 8, 9, 10])]).pin_value == 20.0, "standing, it pays nothing", failures)

static func _mushroom(catalogue: Dictionary, failures: Array[String]) -> void:
	var loadout := _loadout({3: "pin.mushroom"})
	var strike := _resolve(catalogue, loadout, [_strike()])
	_expect(strike.pin_value == WOOD_STRIKE - 5.0 and _between(catalogue, loadout, _strike()).is_empty(), "in a strike it pays 5 and stays down (%s)" % str(strike.pin_value), failures)
	var first := _roll(1, [1, 2, 3], [4, 5, 6, 7, 8, 9, 10])
	var back := _between(catalogue, loadout, first)
	_expect(back == {"regrown": [3]}, "felled on roll 1, it stands again before roll 2 (%s)" % str(back), failures)
	_expect(_between(catalogue, loadout, _roll(1, [1, 2], [3, 4, 5, 6, 7, 8, 9, 10])).is_empty(), "left standing, nothing grows", failures)
	var spare := _resolve(catalogue, loadout, [first, _roll(2, [3, 4, 5, 6, 7, 8, 9, 10], [])], back)
	_expect(spare.ok and spare.category == "spare" and C48._sum(spare, "pin:3") == 25.0 and spare.pin_value == WOOD_SPARE - 10.0 + 25.0, "down again it pays 20 more (%s)" % str(C48._sum(spare, "pin:3")), failures)
	var up := _resolve(catalogue, loadout, [first, _roll(2, [4, 5, 6, 7, 8, 9, 10], [3])], back)
	_expect(up.category == "open" and C48._sum(up, "pin:3") == 5.0, "left up, the frame is open and it keeps its first 5 (%s)" % up.category, failures)
	var late := _resolve(catalogue, loadout, [_roll(1, [1, 2], [3, 4, 5, 6, 7, 8, 9, 10]), _roll(2, [3], [4, 5, 6, 7, 8, 9, 10])])
	_expect(C48._sum(late, "pin:3") == 5.0, "a first fall on roll 2 pays 5", failures)

static func _winter_store(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, {}, ["charm.winter_store"])
	var seen: Array = []
	for season in ["summer", "autumn", "winter", "spring", "winter"]:
		var result := _resolve(catalogue, run.loadout(), [_strike()], {"season": season, "harvest": run.harvest})
		seen.append(int(result.score))
		run.store_harvest(season, 1234 if season == "autumn" else int(result.score))
	_expect(seen == [560, 560, 560 + 246, 560, 560], "a fifth of the Autumn frame joins the next Winter frame, once (%s)" % str(seen), failures)
	_expect(_resolve(catalogue, _loadout(), [_strike()], {"season": "winter", "harvest": 1234}).score == 560, "without the Charm nothing does", failures)

static func _wildwood(catalogue: Dictionary, failures: Array[String]) -> void:
	var loadout := _loadout({}, ["charm.wildwood"])
	var first := _roll(1, [1, 2, 3, 5], [4, 6, 7, 8, 9, 10])
	var back := _between(catalogue, loadout, first, ["charm.wildwood"])
	_expect(back == {"regrown": [1]} and _between(catalogue, loadout, _strike(), ["charm.wildwood"]).is_empty(), "one fallen pin grows back, never after a strike (%s)" % str(back), failures)
	var spare := _resolve(catalogue, loadout, [first, _roll(2, [1, 4, 6, 7, 8, 9, 10], [])], back)
	_expect(spare.category == "spare" and spare.mult == 4.0 and spare.pin_value == WOOD_SPARE + 10.0, "the spare pays ×2 Mult, and the pin a second time (%s)" % str(spare.mult), failures)
	_expect(_resolve(catalogue, loadout, [first, _roll(2, [4, 6, 7, 8, 9, 10], [1])], back).mult == 1.0, "not the open frame", failures)
	_expect(_resolve(catalogue, loadout, [_strike()]).mult == 4.0, "nor a strike", failures)

## A frame with several at once: the Mushroom grows back by itself and Wildwood picks from
## the others; the Hive Ball honeys the leave alone, not what grew back.
static func _together(catalogue: Dictionary, failures: Array[String]) -> void:
	var loadout := _loadout({3: "pin.mushroom", 10: "pin.goose"}, ["charm.wildwood"])
	var first := _roll(1, [1, 2, 3], [4, 5, 6, 7, 8, 9, 10], "ball.hive")
	var leave := _between(catalogue, loadout, first, ["charm.wildwood"])
	var honey := {}
	for p in [4, 5, 6, 7, 8, 9, 10]: honey[p] = 25
	_expect(leave == {"honey": honey, "regrown": [1, 3]}, "the Mushroom, one of the others, and honey only on the leave (%s)" % str(leave), failures)
	var spare := _resolve(catalogue, loadout, [first, _roll(2, [1, 3, 4, 5, 6, 7, 8, 9, 10], [])], leave)
	# Roll 1: 10 + 10 + 5. Roll 2: 10 (pin 1 again) + 20 + six Wood + the Goose's 50, 7 × 25, and a spare's 20.
	_expect(spare.ok and spare.pin_value == 25.0 + 30.0 + 60.0 + 50.0 + 175.0 + 20.0 and spare.mult == 4.0 and spare.score == 1440, "every item pays its own (%s × %s)" % [str(spare.pin_value), str(spare.mult)], failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"ball.hive": ["Honeys every pin its first roll leaves standing", "Only a square hit frees them", "+25 Value", "Hook ×0.7"],
		"ball.heartwood": ["+0.10 more per year in the deck", "up to ×2"],
		"pin.goose": ["+5 Value × its spot number", "moves one spot along"],
		"pin.mushroom": ["+5 Value when down (first fall)", "+20 Value when down (grew back)", "grows back before the second"],
		"charm.winter_store": ["Adds a fifth of the points your last Autumn frame banked", "in Winter"],
		"charm.wildwood": ["×2 Mult (spare, grew back)", "one pin the first roll knocked down grows back"],
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(texts[id].all(func(part): return text.contains(part)), "%s's rules text: %s" % [id, text], failures)
	var faces := {
		"ball.hive": ["ball", "Honeys the leave", "+25 Value each"], "ball.heartwood": ["mult", "Up to ×2 Mult", "+0.1 per year"],
		"pin.goose": ["value", "+5 Value × spot", "Moves every frame"], "pin.mushroom": ["value", "+5 Value, then +20", "Grows back once"],
		"charm.winter_store": ["charm", "A fifth of Autumn", "Banked in Winter"], "charm.wildwood": ["mult", "×2 Mult", "Spare · Pin regrows"],
	}
	for id in faces:
		var got := CardView.summary(items[id])
		_expect([got.icon, got.hint, got.detail] == faces[id], "%s's face names its signature effect: %s" % [id, str(got)], failures)
