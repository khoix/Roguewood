extends RefCounted
## E18-C50 (W21-9, Nature's item rules; docs/handoffs/E18-C50.md): seasons and the other
## rules the Nature items need, on fixture items, before any item uses them. physics_test
## (`_nature_lanes`) rolls the thorns and moss a hold skips; J03C50 plays the real game.
## - Seasons: the year from the schedule, Leap Year, what a season asks, Evergreen.
## - Counts an owner keeps: strikes and years on a ball card, frames on a spot, falls.
## - Luck: one draw a fall. Food Chain, Winter Store, a graft's two kinds.
## - Between the rolls: Wildwood, Replant, and honey that stays.
## - The deck's returning ball, the wandering pin, the Greenhouse's kept offer.
## - The save, the words, and what is refused.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Preview = preload("res://src/rules/roll_preview.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Shop = preload("res://src/rules/shop.gd")
const Deck = preload("res://src/rules/card_deck.gd")
const Snapshot = preload("res://src/persistence/attempt_snapshot.gd")
const C43 = preload("res://tests/mechanics_c43_test.gd")
const C48 = preload("res://tests/mechanics_c48_test.gd")
const WOOD := {"op": "add_value", "amount": 10, "trigger": "fallen", "scope": "frame"}
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue := fixtures()
	_expect(Contracts.validate("catalogue", catalogue).is_empty(), "every new rule on its fixture item satisfies the catalogue contract: %s" % str(Contracts.validate("catalogue", catalogue)), failures)
	_year(failures)
	_season_effects(catalogue, failures)
	_ball_counts(catalogue, failures)
	_pin_counts(catalogue, failures)
	_luck(catalogue, failures)
	_food_chain(failures)
	_winter_store(catalogue, failures)
	_graft(catalogue, failures)
	_growth(failures)
	_between(catalogue, failures)
	_lasting_honey(catalogue, failures)
	_homing(failures)
	_goose(catalogue, failures)
	_greenhouse(catalogue, failures)
	_saved(catalogue, failures)
	_validation(failures)
	_refusals(catalogue, failures)
	_text(catalogue, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c50: " + label)

static func _e(op: String, amount: float, trigger: String, extra: Dictionary = {}) -> Dictionary:
	return C43._effect(op, amount, trigger, extra)

static func _in(seasons: Array, more: Dictionary = {}) -> Dictionary:
	return {"condition": {"season": seasons}}.merged(more)

## mechanics_c48's catalogue with one fixture item for each new rule (test ids, never sold;
## the Greenhouse keeps its own id, which its rule is read by).
static func fixtures() -> Dictionary:
	var base: Dictionary = C48.fixtures()
	var pick := func(category: String, id: String, effects: Array = [], more: Dictionary = {}) -> Dictionary:
		var item: Dictionary = base.items.filter(func(i): return i.category == category and i.id != "pin.wood" and i.id != "ball.house").front().duplicate(true)
		item.id = id
		item.name = id.get_slice(".", 1).trim_prefix("test_").capitalize()
		for key in ["physics", "reach", "resists", "mends"]:
			item.erase(key)
		item.incompatibilities = []
		item.effects = effects
		item.merge(more, true)
		return item
	base.items.append_array([
		pick.call("ball", "ball.test_acorn", [], {"physics": {"mass_scale": 0.85, "strike_mass": {"per": 0.05, "max": 1.5}}}),
		pick.call("ball", "ball.test_homing", [], {"returns": true}),
		pick.call("ball", "ball.test_heartwood", [_e("multiply_mult", 1, "ball", {"per": "years", "per_step": 0.1, "per_max": 10})]),
		pick.call("pin", "pin.test_orchard", [_e("add_value", 5, "fallen", _in(["spring", "winter"])), _e("add_value", 15, "fallen", _in(["summer"])), _e("add_value", 45, "fallen", _in(["autumn"]))]),
		pick.call("pin", "pin.test_clover", [_e("add_value", 5, "fallen"), _e("add_value", 50, "fallen", {"condition": {"chance": 25}})]),
		pick.call("pin", "pin.test_goose", [_e("add_value", 5, "fallen", {"per": "spot"})], {"wanders": true}),
		pick.call("pin", "pin.test_cicada", [_e("add_value", 120, "fallen", {"condition": {"nth_fall": 4}}), _e("grow_value", 1, "fallen", {"scope": "run"})]),
		pick.call("ball_mod", "ball_mod.test_moss_wrap", [], {"physics": {"thorn_hold": true, "moss_hold": true, "spin_response": 0.85}}),
		pick.call("ball_mod", "ball_mod.test_harvest_edge", [_e("add_mult", 6, "ball", _in(["autumn"]))]),
		pick.call("pin_mod", "pin_mod.test_graft", [], {"reach": "chosen_neighbour", "grafts": true}),
		pick.call("pin_mod", "pin_mod.test_ivy", [_e("add_value", 3, "fallen", {"per": "rooted", "per_max": 10})]),
		pick.call("pin_mod", "pin_mod.test_evergreen", [], {"evergreen": true}),
		pick.call("charm", "charm.test_almanac", [_e("add_value", 40, "charm", _in(["spring"])), _e("add_mult", 6, "charm", _in(["summer"])), _e("multiply_mult", 1.5, "charm", _in(["autumn"])), _e("payout", 2, "charm", _in(["winter"]))]),
		pick.call("charm", "charm.test_food_chain", [_e("add_value", 2, "charm", {"per": "toppled_rising"})]),
		pick.call("charm", "charm.test_late_bloomer", [_e("multiply_mult", 1.75, "charm", {"condition": {"growth_min": 4}}), _e("grow_value", 1, "match_end").merged({"scope": "run"}, true)]),
		pick.call("charm", "charm.test_winter_store", [_e("bank_share", 20, "charm", _in(["winter"]))]),
		pick.call("charm", "charm.test_wildwood", [_e("multiply_mult", 2, "charm", {"condition": {"category": ["spare"], "regrown": true}})], {"regrows": true}),
		pick.call("charm", "charm.test_queen_bee", [], {"keeps_honey": 10}),
		pick.call("charm", "charm.test_compost", [_e("add_value", 1, "charm", {"per": "growth"}), _e("grow_value", 2, "charm", {"per": "regrown", "scope": "run"})]),
		pick.call("shop_upgrade", "shop_upgrade.greenhouse", []),
	])
	return base

static func _item(catalogue: Dictionary, id: String) -> Dictionary:
	return Builder.item(catalogue, id)

static func _sum(result: Dictionary, source: String, op: String = "add_value") -> float:
	return C48._sum(result, source, op)

## A run whose rack holds `pins` (spot -> item), with modifications and Charms.
static func _run(catalogue: Dictionary, pins: Dictionary = {}, mods: Dictionary = {}, charms: Array = [], deck: Array = []) -> RefCounted:
	var run = Inventory.create(catalogue, range(1, 11).map(func(p): return pins.get(p, "pin.wood")), deck, 50)
	for spot in mods: run.rack[spot].mod = mods[spot]
	for id in charms: run.charms.append(Inventory._entry(id, 0))
	run.seed_effects(77)
	return run

static func _strike(ball: String = "ball.house") -> Dictionary:
	return C48._report(1, ALL, [], ball)

## Everything a banked frame does to the run, as the lab does it.
static func _settle(run: RefCounted, built: Dictionary, honey: Dictionary = {}, keeps: int = 0) -> Dictionary:
	var result := Rules.resolve(built.frame)
	run.apply_frame(result, built.frame)
	run.settle_pins(built.frame.rolls, honey, keeps)
	return result

static func _year(failures: Array[String]) -> void:
	var seen: Array = []
	for m in 4: # two years: each match is two frames, won in one or not
		for frame in [1, 2]: seen.append(Seasons.at(m, frame))
	_expect(seen == ["spring", "summer", "autumn", "winter", "spring", "summer", "autumn", "winter"], "a match is two seasons, two matches a year (%s)" % str(seen), failures)
	_expect(range(0, 24).filter(func(m): return Seasons.at(m, 1) == "autumn").size() == 12 and Seasons.at(23, 1) == "autumn" and Seasons.at(23, 2) == "winter", "the Championship's boss is played in Autumn and Winter", failures)
	_expect(Seasons.at(0, 5) == "spring" and Seasons.at(0, 1, 1) == "summer" and Seasons.at(1, 2, 3) == "autumn", "a longer match goes round the year, and Leap Year moves it on", failures)
	_expect([0, 1, 2, 3, 19, 20].map(func(m): return Seasons.years(m)) == [0, 0, 1, 1, 9, 10], "a year is two finished matches", failures)
	var run = _run(fixtures())
	_expect(run.season(1) == "spring" and run.season(2) == "summer", "a run starts in Spring", failures)
	run.settle_match(1) # won in one frame
	_expect(run.season(1) == "autumn", "a match won in one frame still ends its half of the year", failures)
	run.turn_season()
	_expect(run.season(1) == "winter" and run.season(2) == "spring", "a Leap Year moves the rest of the run on", failures)
	for i in 3: run.turn_season()
	_expect(run.season(1) == "autumn" and run.season_shift == 0, "four of them are none", failures)

static func _season_effects(catalogue: Dictionary, failures: Array[String]) -> void:
	var paid := {}
	var almanac := {}
	var edge := {}
	for season in Seasons.ORDER:
		var built := Builder.build(C48._loadout({3: "pin.test_orchard"}, {}, ["charm.test_almanac"]), catalogue, [_strike()], {1: ["ball_mod.test_harvest_edge"]}, {"season": season})
		_expect(built.ok and built.frame.context.season == season, "a frame knows its season: %s" % str(built.get("errors")), failures)
		var result := Rules.resolve(built.frame)
		paid[season] = _sum(result, "pin:3")
		almanac[season] = [_sum(result, "charm:1"), _sum(result, "charm:1", "add_mult"), _sum(result, "charm:1", "multiply_mult"), result.future_effects.reduce(func(t, e): return t + float(e.amount), 0.0)]
		edge[season] = _sum(result, "roll:1", "add_mult")
	_expect(paid == {"spring": 5.0, "summer": 15.0, "autumn": 45.0, "winter": 5.0}, "the Orchard Pin pays by the season (%s)" % str(paid), failures)
	_expect(almanac == {"spring": [40.0, 0.0, 0.0, 0.0], "summer": [0.0, 6.0, 0.0, 0.0], "autumn": [0.0, 0.0, 1.5, 0.0], "winter": [0.0, 0.0, 0.0, 2.0]}, "the Almanac pays one thing a season (%s)" % str(almanac), failures)
	_expect(edge == {"spring": 0.0, "summer": 0.0, "autumn": 6.0, "winter": 0.0}, "Harvest Edge pays in Autumn (%s)" % str(edge), failures)
	var none := Builder.build(C48._loadout({3: "pin.test_orchard"}), catalogue, [_strike()])
	_expect(none.ok and not none.frame.context.has("season") and _sum(Rules.resolve(none.frame), "pin:3") == 0.0, "a frame without a season pays none of them", failures)
	# Evergreen: its pin alone is always in its best season.
	var green := Builder.build(C48._loadout({3: "pin.test_orchard", 4: "pin.test_orchard"}, {3: "pin_mod.test_evergreen", 5: "pin_mod.test_evergreen"}), catalogue, [_strike()], {}, {"season": "spring"})
	var grown := Rules.resolve(green.frame)
	_expect(green.frame.pins[2].get("season", "") == "autumn" and _sum(grown, "pin:3") == 45.0 and _sum(grown, "pin:4") == 5.0, "Evergreen keeps its pin in its best season (%s, %s)" % [str(_sum(grown, "pin:3")), str(_sum(grown, "pin:4"))], failures)
	_expect(grown.events.filter(func(e): return e.get("source", "") == "pin:3").all(func(e): return e.get("evergreen", false)) and _sum(grown, "pin:5") == 10.0, "its events say so, and a pin without seasons pays as ever", failures)
	_expect(Seasons.best([_e("add_value", 9, "fallen", _in(["winter"])), _e("add_mult", 1, "fallen", _in(["summer"]))], "spring") == "winter" and Seasons.best([_e("add_mult", 1, "fallen", _in(["summer"]))], "spring") == "summer"
		and Seasons.best([_e("add_value", 9, "fallen", _in(["winter", "summer"]))], "spring") == "summer" and Seasons.best([WOOD], "spring") == "spring", "the best season is the most Value, then the most Mult, then the earliest", failures)
	var reader = _run(catalogue)
	_expect(not reader.reads_season(), "a run without season items does not ask for the season", failures)
	reader.rack[4].mod = "pin_mod.test_evergreen"
	_expect(reader.reads_season() and _run(catalogue, {}, {}, ["charm.test_winter_store"]).reads_season(), "one with them does", failures)

static func _ball_counts(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, {}, {}, [], ["ball.test_acorn", "ball.test_heartwood", "ball.hook"])
	var acorn: Dictionary = _item(catalogue, "ball.test_acorn")
	_expect(run.card_strikes("card-1") == 0 and not ItemPhysics.roll_rules(acorn).has("mass_scale") and is_equal_approx(ItemPhysics.ball(acorn).mass_scale, 0.85), "an Acorn Ball starts light", failures)
	run.card_struck("card-1")
	run.card_struck("card-1")
	run.card_struck("card-3")
	run.card_struck("")
	_expect(run.card_strikes("card-1") == 2 and not run.cards["card-3"].has("strikes") and run.card_strikes("") == 0, "its card counts the strikes it throws; other balls keep no count", failures)
	var weights: Array = [1, 2, 13, 40].map(func(n): return snappedf(0.85 * float(ItemPhysics.roll_rules(acorn, {}, false, {}, 1, n).mass_scale), 0.0001))
	_expect(str(weights) == "[0.9, 0.95, 1.5, 1.5]", "0.05 heavier with each, up to 1.5 (%s)" % str(weights), failures)
	_expect(is_equal_approx(ItemPhysics.roll_rules(acorn, {"physics": {"mass_scale": 1.3}}, false, {}, 1, 3).mass_scale, 1.3 * 1.0 / 0.85) and not ItemPhysics.roll_rules(_item(catalogue, "ball.hook"), {}, false, {}, 1, 9).has("mass_scale"), "on top of a modification's weight, and no other ball grows", failures)
	var wrap := ItemPhysics.roll_rules(_item(catalogue, "ball.hook"), _item(catalogue, "ball_mod.test_moss_wrap"))
	_expect(wrap.get("thorn_hold", false) and wrap.get("moss_hold", false) and not wrap.has("oil_hold") and not wrap.has("drift_hold"), "Moss Wrap holds against the Thorns and the Moss, not the Wind (%s)" % str(wrap), failures)
	for i in 5: run.settle_match(2)
	_expect(run.card_years("card-2") == 2 and int(run.cards["card-2"].age) == 5 and not run.cards["card-1"].has("age") and run.card_years("card-1") == 0, "the Heartwood Ball's card ages a year every two matches", failures)
	var mult := func(years: int) -> Array:
		var loadout := C48._loadout()
		loadout["roll_years"] = {"1": float(years)}
		var built := Builder.build(loadout, catalogue, [_strike("ball.test_heartwood")])
		var result := Rules.resolve(built.frame)
		return [built.frame.rolls[0].get("years", 0), result.mult, result.score]
	_expect(mult.call(0) == [0, 4.0, 560] and mult.call(3) == [3, 5.2, 728] and mult.call(10) == [10, 8.0, 1120] and mult.call(14) == [14, 8.0, 1120], "×0.1 more Mult a year, up to ×2 (%s, %s, %s)" % [str(mult.call(0)), str(mult.call(3)), str(mult.call(14))], failures)

static func _pin_counts(catalogue: Dictionary, failures: Array[String]) -> void:
	# Ivy: three Value for each frame its pin has stayed on its spot.
	var run = _run(catalogue, {}, {4: "pin_mod.test_ivy"})
	var frame := func() -> float:
		var built := Builder.build(run.loadout(), catalogue, [_strike()])
		return _sum(_settle(run, built), "pin:4") - 10.0
	_expect(range(4).map(func(_i): return frame.call()) == [0.0, 3.0, 6.0, 9.0], "Ivy grows with each frame its pin stands on its spot", failures)
	for i in 10: frame.call()
	_expect(frame.call() == 30.0 and int(run.loadout().pin_rooted[4]) == 15, "up to 30", failures)
	run.settle_match(2)
	_expect(frame.call() == 30.0, "a new match does not disturb it", failures)
	run.swap_pins("rack:4", "rack:9")
	_expect(not run.loadout().has("pin_rooted"), "moving the pin starts it again", failures)
	_expect(range(2).map(func(_i): return _sum(_settle(run, Builder.build(run.loadout(), catalogue, [_strike()])), "pin:9") - 10.0) == [0.0, 3.0], "on its new spot", failures)
	run.shift_rack()
	_settle(run, Builder.build(run.loadout(), catalogue, [_strike()]))
	run.restore_rack()
	_expect(not run.loadout().has("pin_rooted"), "Migration moves it as well", failures)
	_settle(run, Builder.build(run.loadout(), catalogue, [_strike()]))
	run.reserves[0] = Inventory._entry("pin.iron", 0)
	Tactics.swap_reserve(run, 1, 9)
	_settle(run, Builder.build(run.loadout(), catalogue, [_strike()]))
	Tactics.swap_reserve(run, 1, 9)
	_expect(not run.loadout().has("pin_rooted") and not run.rack[9].has("root_spot") and not run.rack[9].has("rooted"), "a pin called off the rack for a frame has left its spot", failures)
	_settle(run, Builder.build(run.loadout(), catalogue, [_strike()]))
	run.rack[9].mod = ""
	_settle(run, Builder.build(run.loadout(), catalogue, [_strike()]))
	_expect(not run.rack[9].has("rooted"), "without the Ivy nothing is counted", failures)
	# The Goose Pin's spot, and the Cicada Pin's every fourth fall.
	var goose := Rules.resolve(Builder.build(C48._loadout({7: "pin.test_goose", 10: "pin.test_goose"}), catalogue, [_strike()]).frame)
	_expect(_sum(goose, "pin:7") == 35.0 and _sum(goose, "pin:10") == 50.0, "the Goose Pin pays 5 times its spot", failures)
	var cicada = _run(catalogue, {2: "pin.test_cicada"})
	var falls: Array = []
	for i in 9:
		falls.append(_sum(_settle(cicada, Builder.build(cicada.loadout(), catalogue, [_strike()])), "pin:2"))
	_expect(falls == [0.0, 0.0, 0.0, 120.0, 0.0, 0.0, 0.0, 120.0, 0.0], "the Cicada Pin pays on every fourth fall (%s)" % str(falls), failures)
	# A regrown pin falls twice in a frame: the fourth fall may be the second.
	var twice := func(growth: int) -> Array:
		var loadout := C48._loadout({2: "pin.test_cicada"})
		loadout["pin_growth"] = {2: growth}
		var built := Builder.build(loadout, catalogue, [C48._report(1, [1, 2, 3], [4, 5, 6, 7, 8, 9, 10]), C48._report(2, [2], [4, 5, 6, 7, 8, 9, 10])], {}, {"regrown": [2]})
		var result := Rules.resolve(built.frame)
		return [result.events.filter(func(e): return e.get("source", "") == "pin:2" and e.get("op", "") == "add_value").map(func(e): return bool(e.get("regrown", false))), result.future_effects.size()]
	_expect(twice.call(2) == [[true], 2] and twice.call(3) == [[false], 2] and twice.call(1) == [[], 2], "each fall of a frame is counted (%s, %s)" % [str(twice.call(2)), str(twice.call(3))], failures)

static func _luck(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, {2: "pin.test_clover", 8: "pin.test_clover"})
	var twin = _run(catalogue)
	var state: int = run.effects_state
	_expect(run.draw_luck([1, 3], {}).is_empty() and run.effects_state == state, "no draw without a Clover Pin down", failures)
	var luck: Dictionary = run.draw_luck([8, 1, 2], {})
	var expected := {2: [twin._draw_effect(100)], 8: [twin._draw_effect(100)]}
	_expect(luck == expected and run.effects_state == twin.effects_state, "one draw a fall on the effects stream, in rack order (%s)" % str(luck), failures)
	var more: Dictionary = run.draw_luck([2], luck)
	_expect(more[2] == expected[2] + [twin._draw_effect(100)] and luck == expected, "a second fall draws again, on a copy", failures)
	var lucky := 0
	for i in 2000: lucky += int(int(run.draw_luck([2], {})[2][0]) < 25)
	_expect(lucky > 430 and lucky < 570, "about one in four (%d of 2000)" % lucky, failures)
	var paid := func(draws: Variant, regrown: Array = []) -> float:
		var reports: Array = [_strike()] if regrown.is_empty() else [C48._report(1, [1, 2, 3], [4, 5, 6, 7, 8, 9, 10]), C48._report(2, regrown, [4, 5, 6, 7, 8, 9, 10])]
		var context := {"regrown": regrown}
		if draws != null: context["luck"] = {"2": draws}
		var built := Builder.build(C48._loadout({2: "pin.test_clover"}), catalogue, reports, {}, context)
		return _sum(Rules.resolve(built.frame), "pin:2") if built.ok else -1.0
	_expect(paid.call([24.0]) == 55.0 and paid.call([25]) == 5.0 and paid.call(null) == 5.0, "a draw under 25 pays 50 more; a fall without a draw never does", failures)
	_expect(paid.call([80, 3], [2]) == 60.0 and paid.call([3, 80], [2]) == 60.0 and paid.call([3, 4], [2]) == 110.0, "each fall by its own draw", failures)
	# The preview: what a standing Clover Pin will pay is not known, so no estimate is shown.
	var preview := func(left: Array) -> bool:
		var first := C48._report(1, ALL.filter(func(p): return p not in left), left)
		return Preview.compare(first, catalogue, C48._loadout({2: "pin.test_clover"}), {}, {"luck": {2: [3]}}, "ball.house", []).spare.is_empty()
	_expect(preview.call([2, 9]) and not preview.call([8, 9]), "the preview keeps quiet while a Clover Pin still stands", failures)

static func _food_chain(failures: Array[String]) -> void:
	var paid := func(rolls: Array) -> float:
		return _sum(Rules.resolve(C43._frame(rolls, C43._pins(), [C43._charm("charm.a", [_e("add_value", 2, "charm", {"per": "toppled_rising"})])])), "charm:1")
	_expect(paid.call([C43._roll(1, ALL, [1, 2, 3])]) == 56.0, "seven toppled pins pay 2, 4 … 14 (%s)" % str(paid.call([C43._roll(1, ALL, [1, 2, 3])])), failures)
	_expect(paid.call([C43._roll(1, [1, 2, 3], [1, 2]), C43._roll(2, [4, 5, 2], [4], [], {"regrown": [2]})]) == 12.0, "the chain runs on through the frame's second roll and a second fall", failures)
	_expect(paid.call([C43._roll(1, ALL, ALL)]) == 0.0, "pins the ball itself knocks down are not in it", failures)
	var bare := C43._roll(1, ALL)
	bare.erase("direct")
	_expect(paid.call([bare]) == 0.0, "nor is a roll that does not say", failures)
	var own := C43._frame([C43._roll(1, [1, 2], [1], [_e("add_value", 1, "ball", {"per": "toppled_rising"})]), C43._roll(2, [3, 4, 5], [3], [_e("add_value", 1, "ball", {"per": "toppled_rising"})])])
	_expect(_sum(Rules.resolve(own), "roll:1") == 1.0 and _sum(Rules.resolve(own), "roll:2") == 3.0, "on a ball it counts that roll's", failures)

static func _winter_store(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, {}, {}, ["charm.test_winter_store"])
	run.store_harvest("summer", 900)
	_expect(run.harvest == 0, "only an Autumn frame is stored", failures)
	run.store_harvest("autumn", 1234)
	_expect(run.harvest == 1234, "the Autumn frame's points are stored", failures)
	run.store_harvest("spring", 50)
	_expect(run.harvest == 1234, "until a Winter frame", failures)
	var bank := func(context: Dictionary, charms: Array = ["charm.test_winter_store"]) -> Dictionary:
		return Rules.resolve(Builder.build(C48._loadout({}, {}, charms), catalogue, [_strike()], {}, context).frame)
	var winter: Dictionary = bank.call({"season": "winter", "harvest": run.harvest})
	_expect(winter.score == 560 + 246 and winter.share == 246, "a fifth of it, rounded down, joins the Winter frame (%s)" % str(winter.score), failures)
	_expect(winter.pin_value * winter.mult == 560.0 and winter.events.any(func(e): return e.phase == "share" and e["from"] == 560 and e.score == 806 and e.amount == 246 and e.harvest == 1234), "after the bank, as a step of its own", failures)
	_expect(bank.call({"season": "autumn", "harvest": 1234}).score == 560 and not bank.call({"season": "winter"}).has("share"), "in no other season, and nothing from an empty store", failures)
	run.store_harvest("winter", 806)
	_expect(run.harvest == 0, "and the store is spent", failures)
	run.store_harvest("autumn", 500)
	run.charms.clear()
	run.store_harvest("summer", 1)
	_expect(run.harvest == 0, "a run without the Charm stores nothing", failures)
	run.store_harvest("autumn", 500)
	_expect(run.harvest == 0, "even in Autumn", failures)
	# A copy, a sleeping Charm, Charm Freeze, a bank floor and the needle.
	var copier: Dictionary = catalogue.items.filter(func(i): return i.effects.any(func(e): return e.op == "copy_right")).front()
	var copied: Dictionary = bank.call({"season": "winter", "harvest": 1000}, [copier.id, "charm.test_winter_store"])
	_expect(copied.score == 960 and copied.events.any(func(e): return e.phase == "share" and e.get("copy_of", "") == "charm.test_winter_store" and int(e.copy_slot) == 2), "a copy adds its own fifth (%s)" % str(copied.score), failures)
	_expect(copied.events.filter(func(e): return e.phase == "share").map(func(e): return [e["from"], e.score]) == [[560, 760], [760, 960]], "one after the other", failures)
	_expect(not bank.call({"season": "winter", "harvest": 4}).events.any(func(e): return e.phase == "share"), "a store too small to share says nothing", failures)
	_expect(bank.call({"season": "winter", "harvest": 1000, "charm_freeze": true}).score == 560, "a frozen Winter Store adds nothing", failures)
	var asleep := C48._loadout({}, {}, ["charm.test_winter_store"])
	asleep["charm_asleep"] = [true]
	_expect(Rules.resolve(Builder.build(asleep, catalogue, [_strike()], {}, {"season": "winter", "harvest": 1000}).frame).score == 560, "nor a sleeping one", failures)
	var floored := C43._frame([C43._roll(1, [1], [1]), C43._roll(2, [])], C43._pins(), [C43._charm("charm.a", [_e("bank_share", 20, "charm")]), C43._charm("charm.b", [_e("bank_floor", 25, "charm")])])
	floored.context.merge({"harvest": 500, "match_target": 1000, "match_score": 0})
	var raised := Rules.resolve(floored)
	_expect(raised.score == 250 and raised.floored and raised.events.any(func(e): return e.phase == "floor" and e["from"] == 110), "a bank floor judges the frame with the store in it (%s)" % str(raised.score), failures)
	_expect(int(RivalRules.top_charm(C43._frame([C43._roll(1, ALL, ALL)], C43._pins(), [C43._charm("charm.a", [_e("add_value", 1, "charm")]), C43._charm("charm.b", [_e("bank_share", 20, "charm")])]).merged({"context": {"harvest": 1000}}, true), 564 + 200).slot) == 2, "Hibernation counts what it added", failures)

static func _graft(catalogue: Dictionary, failures: Array[String]) -> void:
	var loadout := C48._loadout({2: "pin.iron", 3: "pin.glass"}, {1: "pin_mod.test_graft"})
	loadout["pin_mod_links"] = {"1": 2}
	var built := Builder.build(loadout, catalogue, [C48._report(1, [1, 3], [2, 4, 5, 6, 7, 8, 9, 10]), C48._report(2, [2], [4, 5, 6, 7, 8, 9, 10])])
	_expect(built.ok and built.frame.pins[0].also == ["pin.iron"], "a grafted pin counts as its neighbour's kind too: %s" % str(built.get("errors")), failures)
	var count := func(effect: Dictionary, frame: Dictionary = built.frame) -> float:
		var one := frame.duplicate(true)
		one.charms = [C43._charm("charm.a", [effect])]
		return _sum(Rules.resolve(one), "charm:1")
	var per := func(what: String) -> Dictionary: return _e("add_value", 1, "charm", {"per": what})
	_expect(count.call(per.call("fallen:pin.iron")) == 2.0 and count.call(per.call("fallen:pin.wood")) == 1.0 and count.call(per.call("fallen")) == 3.0, "as both kinds, and as one pin", failures)
	_expect(count.call(per.call("materials")) == 3.0, "Wood, Glass and Iron fell", failures)
	var alone := Builder.build(loadout, catalogue, [C48._report(1, [1], [2, 3, 4, 5, 6, 7, 8, 9, 10]), C48._report(2, [], [2, 3, 4, 5, 6, 7, 8, 9, 10])])
	_expect(count.call(per.call("materials"), alone.frame) == 2.0 and count.call(per.call("standing:pin.iron"), alone.frame) == 1.0, "a graft brings a kind of its own", failures)
	_expect(count.call(_e("add_value", 7, "charm", {"condition": {"first_fallen": "pin.iron"}}), alone.frame) == 7.0 and count.call(_e("add_value", 7, "charm", {"condition": {"last_fallen": "pin.iron"}}), alone.frame) == 7.0 and count.call(_e("add_value", 7, "charm", {"condition": {"last_fallen": "pin.wood"}}), alone.frame) == 7.0, "first and last down as either", failures)
	var up := Builder.build(loadout, catalogue, [C48._report(1, [3], [1, 2, 4, 5, 6, 7, 8, 9, 10]), C48._report(2, [], [1, 2, 4, 5, 6, 7, 8, 9, 10])])
	_expect(count.call(per.call("standing:pin.iron"), up.frame) == 2.0 and count.call(per.call("standing"), up.frame) == 9.0, "standing as well", failures)
	loadout.pin_mod_links = {1: 3}
	_expect(Builder.build(loadout, catalogue, [_strike()]).frame.pins[0].also == ["pin.glass"], "the neighbour the player links", failures)
	loadout.erase("pin_mod_links")
	_expect(not Builder.build(loadout, catalogue, [_strike()]).frame.pins[0].has("also"), "none without a link", failures)
	loadout["pin_mod_links"] = {1: 2}
	loadout.pins[2] = "pin.wood"
	_expect(not Builder.build(loadout, catalogue, [_strike()]).frame.pins[0].has("also"), "nor beside a pin of its own kind", failures)

static func _growth(failures: Array[String]) -> void:
	var catalogue := fixtures()
	var run = _run(catalogue, {}, {}, ["charm.test_late_bloomer", "charm.test_compost"])
	var mults: Array = []
	for m in 6:
		mults.append(Rules.resolve(Builder.build(run.loadout(), catalogue, [_strike()]).frame).mult)
		run.settle_match(1)
	_expect(mults == [4.0, 4.0, 4.0, 4.0, 7.0, 7.0], "Late Bloomer does nothing for four matches, then ×1.75 (%s)" % str(mults), failures)
	# Compost: each regrown pin that falls adds 2 to every later frame.
	var regrown := [C48._report(1, [1, 2, 3], [4, 5, 6, 7, 8, 9, 10]), C48._report(2, [2, 3], [4, 5, 6, 7, 8, 9, 10])]
	var paid: Array = []
	for i in 3:
		paid.append(_sum(_settle(run, Builder.build(run.loadout(), catalogue, regrown, {}, {"regrown": [2, 3]})), "charm:2"))
	_expect(paid == [0.0, 4.0, 8.0], "Compost adds up from frame to frame (%s)" % str(paid), failures)

static func _between(catalogue: Dictionary, failures: Array[String]) -> void:
	var item_of := func(id: String) -> Dictionary: return _item(catalogue, id)
	var charms := Regrowth.charms([_item(catalogue, "charm.test_wildwood"), _item(catalogue, "charm.test_queen_bee"), _item(catalogue, "charm.test_almanac")])
	_expect(charms == {"regrow": 1, "keeps": 10} and Regrowth.charms([]) == {"regrow": 0, "keeps": 0}, "what the Charms do between the rolls (%s)" % str(charms), failures)
	var first := C48._report(1, [1, 2, 3, 5], [4, 6, 7, 8, 9, 10])
	var asked: Array = []
	var draw := func(n: int) -> int:
		asked.append(n)
		return 0
	var wild := Regrowth.between(C48._loadout(), item_of, first, {"charm_regrow": 1}, draw)
	_expect(wild == {"regrown": [1]} and asked == [4], "Wildwood grows one of the fallen pins back (%s)" % str(wild), failures)
	var both := Regrowth.between(C48._loadout(), item_of, first, {"regrow": 1, "charm_regrow": 1}, draw)
	_expect(both == {"regrown": [1, 2], "drawn": [1]}, "after a rule's own, which alone the rule is told for (%s)" % str(both), failures)
	_expect(Regrowth.between(C48._loadout(), item_of, _strike(), {"charm_regrow": 1}, draw).is_empty(), "never after a strike", failures)
	var spare := func(regrown: Array, second: Array, left: Array) -> float:
		return Rules.resolve(Builder.build(C48._loadout({}, {}, ["charm.test_wildwood"]), catalogue, [first, C48._report(2, second, left)], {}, {"regrown": regrown}).frame).mult
	_expect(spare.call([1], [1, 4, 6, 7, 8, 9, 10], []) == 4.0 and spare.call([1], [4, 6, 7, 8, 9, 10], [1]) == 1.0 and spare.call([], [4, 6, 7, 8, 9, 10], []) == 2.0, "×2 Mult for the spare, the regrown pin included", failures)
	# Replant.
	var rack := {"standing": first.knockdown_log.standing.map(func(p): return {"position": p, "x": Lane.spot(p).x, "f": Lane.spot(p).y})}
	_expect(Tactics.replant_options([first], {"regrown": [2]}, rack) == [1, 3, 5] and Tactics.replant_options([], {}, rack).is_empty() and Tactics.replant_options([first, first], {}, rack).is_empty(), "Replant takes a fallen pin that has not grown back, before roll 2", failures)
	rack.standing[0].x = Lane.spot(5).x
	rack.standing[0].f = Lane.spot(5).y
	_expect(Tactics.replant_options([first], {}, rack) == [1, 2, 3], "and whose spot is free", failures)
	var leave := {"regrown": [2], "honey": {4: 25}}
	_expect(Regrowth.replant(leave, 1) == {"regrown": [1, 2], "honey": {4: 25}} and leave.regrown == [2] and Regrowth.replant({}, 5) == {"regrown": [5]} and Regrowth.replant(leave, 2).regrown == [2], "it stands with those that grew back", failures)

static func _lasting_honey(catalogue: Dictionary, failures: Array[String]) -> void:
	var item_of := func(id: String) -> Dictionary: return _item(catalogue, id)
	var run = _run(catalogue, {}, {}, ["charm.test_queen_bee"])
	# Frame 1: bees honey the leave; 8 falls, 9 and 10 stay up.
	var reports := [C48._report(1, [1, 2, 3, 4, 5, 6, 7], [8, 9, 10]), C48._report(2, [8], [9, 10])]
	var leave := Regrowth.between(C48._loadout({1: "pin.test_honeycomb"}), item_of, reports[0], {"kept": {}})
	_expect(leave == {"honey": {8: 25, 9: 25, 10: 25}}, "no honey kept, none listed (%s)" % str(leave), failures)
	run.settle_pins(reports.map(func(r): return r.roll_result), leave.honey, 10)
	_expect(run.kept_honey() == {9: 35, 10: 35}, "honey stays on the pins left standing and gains 10 (%s)" % str(run.kept_honey()), failures)
	# Frame 2 starts sticky; 9 falls on roll 1 and pays, 10 gets more bees and falls on roll 2.
	var kept: Dictionary = run.kept_honey()
	var second := [C48._report(1, [1, 9], [2, 3, 4, 5, 6, 7, 8, 10]), C48._report(2, [10], [2, 3, 4, 5, 6, 7, 8])]
	var more := Regrowth.between(C48._loadout({1: "pin.test_honeycomb"}), item_of, second[0], {"kept": kept})
	_expect(int(more.honey[9]) == 35 and int(more.honey[10]) == 60 and int(more.honey[2]) == 25 and more.kept == kept and kept == {9: 35, 10: 35}, "new honey adds to old, and a fallen pin's is still to pay (%s)" % str(more), failures)
	var result := Rules.resolve(Builder.build(C48._loadout({}, {}, ["charm.test_busy_bees"]), catalogue, second, {}, {"honey": more.honey}).frame)
	_expect(_sum(result, "pin:9") == 45.0 and _sum(result, "pin:10") == 70.0 and _sum(result, "charm:1", "add_mult") == 6.0, "each pays as it falls, on either roll", failures)
	var strike := Rules.resolve(Builder.build(C48._loadout(), catalogue, [_strike()], {}, {"honey": kept}).frame)
	_expect(_sum(strike, "pin:9") == 45.0 and _sum(strike, "pin:8") == 10.0, "a strike frees and pays what was kept", failures)
	_expect(Regrowth.between(C48._loadout(), item_of, _strike(), {"kept": kept}) == {"honey": kept, "kept": kept}, "and keeps it listed", failures)
	run.settle_pins([{"fallen_positions": [9]}], {9: 35, 10: 0, 3: 995}, 10)
	_expect(run.kept_honey() == {10: 10, 3: 1000} or run.kept_honey() == {3: 1000, 10: 10}, "a trap's honey that pays nothing starts to, and there is a most (%s)" % str(run.kept_honey()), failures)
	run.swap_pins("rack:10", "rack:7")
	_expect(run.kept_honey().has(7) and not run.kept_honey().has(10), "honey is the pin's, wherever it stands", failures)
	run.settle_pins([], run.kept_honey(), 0)
	_expect(run.kept_honey().is_empty() and not run.rack[7].has("honey"), "without the Queen Bee it washes off", failures)
	_expect(Regrowth.between(C48._loadout(), item_of, second[0], {"kept": {2: 990}, "honey": [25]}).honey[2] == 1000, "no more than the rules allow", failures)
	var trap := RivalRules.leave_notes(["boss_rule.honeytrap"], {"honey": {2: 0, 3: 10}, "kept": {3: 10}})
	_expect(trap == ["Honeytrap: 1 standing pin turned sticky after the first roll"] and RivalRules.leave_notes(["boss_rule.honeytrap"], {"honey": {3: 10}, "kept": {3: 10}}).is_empty(), "Honeytrap tells only the pins it caught (%s)" % str(trap), failures)

static func _homing(failures: Array[String]) -> void:
	var deck = Deck.create(["ball.test_homing", "ball.hook", "ball.bounce", "ball.heavy", "ball.echo", "ball.ghost", "consumable.nudge"], 5)
	deck.start_frame()
	while "card-1" not in deck.hand: # draw until it comes up
		deck.start_frame()
	var hand_before: Array = deck.hand.duplicate()
	deck.play("card-1", 1)
	_expect(deck.recall("card-1") and "card-1" in deck.hand and "card-1" not in deck.discard, "a ball comes back to the hand", failures)
	_expect(not deck.recall("card-1") and not deck.recall("card-99"), "once, and only from the discard pile", failures)
	var keep: String = hand_before.filter(func(uid): return uid != "card-1").front()
	var copy = Deck.from_dict(JSON.parse_string(JSON.stringify(deck.to_dict())))
	for d in [deck, copy]:
		d.start_frame(keep)
		_expect("card-1" in d.hand and keep in d.hand and d.hand.size() == Deck.HAND_SIZE and d.returned.is_empty(), "it stays beside the card the player keeps (%s)" % str(d.hand), failures)
	_expect(copy.hand == deck.hand, "and a saved deck deals the same", failures)
	deck.start_frame()
	_expect(deck.hand.size() == Deck.HAND_SIZE and not deck.to_dict().has("returned"), "for one frame", failures)
	var all: Array = deck.hand + deck.draw_pile + deck.discard
	all.sort()
	_expect(all == deck.cards.keys(), "no card is lost or doubled (%s)" % str(all), failures)
	while "card-1" not in deck.hand: deck.start_frame()
	deck.play("card-1", 1)
	deck.recall("card-1")
	deck.start_match()
	_expect(deck.returned.is_empty() and deck.hand.is_empty(), "a new match shuffles it in", failures)
	var card: String = deck.cards.keys().filter(func(u): return deck.cards[u] == "consumable.nudge").front()
	while card not in deck.hand: deck.start_frame()
	for pile in [deck.hand, deck.draw_pile]: pile.erase(card)
	deck.discard.append(card)
	_expect( not deck.recall(card), "a tactical card never comes back", failures)
	while card not in deck.hand: deck.start_frame()
	deck.play(card, 1)
	_expect(not deck.recall(card), "spent or not", failures)

static func _goose(catalogue: Dictionary, failures: Array[String]) -> void:
	var ids := func(run) -> Array: return range(1, 11).filter(func(p): return run.rack[p].item_id == "pin.test_goose")
	var run = _run(catalogue, {4: "pin.test_goose"}, {4: "pin_mod.test_ivy", 5: "pin_mod.test_evergreen"})
	run.rack[4].growth = 3
	_expect(run.wander() == [{"from": 4, "to": 5}] and ids.call(run) == [5] and run.rack[5].mod == "pin_mod.test_ivy" and int(run.rack[5].growth) == 3 and run.rack[4].mod == "pin_mod.test_evergreen", "a Goose Pin changes places with the next pin, each with its own", failures)
	for i in 6: run.wander()
	_expect(ids.call(run) == [1], "from 10 around to 1 (%s)" % str(ids.call(run)), failures)
	var flock = _run(catalogue, {9: "pin.test_goose", 10: "pin.test_goose", 1: "pin.test_goose", 4: "pin.test_goose"})
	flock.wander()
	_expect(ids.call(flock) == [1, 2, 5, 10], "a flock moves together (%s)" % str(ids.call(flock)), failures)
	var full = _run(catalogue, {1: "pin.test_goose", 2: "pin.test_goose", 3: "pin.test_goose", 4: "pin.test_goose", 5: "pin.test_goose", 6: "pin.test_goose", 7: "pin.test_goose", 8: "pin.test_goose", 9: "pin.test_goose", 10: "pin.test_goose"})
	_expect(full.wander().is_empty() and _run(catalogue).wander().is_empty(), "a rack of nothing else, or without one, does not move", failures)
	# What the Pins view shows between frames is what the next frame racks.
	for by in [0, 1, 9]:
		var before = _run(catalogue, {3: "pin.test_goose", 10: "pin.test_goose", 9: "pin.test_goose"})
		for p in range(1, 11): before.rack[p]["paid"] = p # tells them apart
		var shown: Array = range(1, 11).map(func(p): return before.spot_before(p, by))
		for i in by: before.shift_rack()
		before.wander()
		_expect(range(1, 11).map(func(p): return int(before.rack[p].paid)) == shown, "the next rack is known before it moves (by %d: %s)" % [by, str(shown)], failures)

static func _greenhouse(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue)
	run.money = 100
	var shop = Shop.create(catalogue, 11)
	shop.open_visit(run)
	_expect(shop.keep(1, run) == ["no Greenhouse"] and not shop.offers[1].has("kept"), "an offer waits only in a Greenhouse", failures)
	run.upgrades.append(Inventory._entry("shop_upgrade.greenhouse", 6))
	var license: int = range(shop.offers.size()).filter(func(i): return shop.offers[i].slot == Shop.LICENSE).front()
	_expect(not shop.keep(license, run).is_empty() and not shop.keep(99, run).is_empty() and not shop.keep(-1, run).is_empty(), "not the License, nor an offer that is not there", failures)
	_expect(shop.keep(1, run).is_empty() and shop.offers[1].kept and shop.keep(2, run).is_empty() and not shop.offers[1].has("kept") and shop.offers[2].kept, "one offer at a time", failures)
	_expect(shop.keep(2, run).is_empty() and not shop.offers.any(func(o): return o.has("kept")), "and it can be let go", failures)
	shop.keep(2, run)
	var id: String = shop.offers[2].item_id
	var full: int = shop.offers[2].price
	shop.reroll(run)
	_expect(shop.offers[2].item_id == id and shop.offers[2].price == full and shop.offers.filter(func(o): return o.item_id == id).size() == 1, "a reroll leaves it", failures)
	var prices: Array = []
	for i in 3:
		shop.open_visit(run)
		prices.append(shop.offers[2].price)
		shop = Shop.from_dict(JSON.parse_string(JSON.stringify(shop.to_dict())), catalogue)
		_expect(shop.offers[2].item_id == id and shop.offers[2].slot == 2 and shop.offers.size() == license + 1 and int(shop.offers[2].waited) == i + 1, "it waits in its own slot, saved (%s)" % str(shop.offers[2]), failures)
	_expect(prices == [full - 1, full - 2, full - 3].map(func(p): return maxi(p, 1)), "a dollar cheaper each visit (%s from %d)" % [str(prices), full], failures)
	for i in 30: shop.open_visit(run)
	_expect(shop.offers[2].price == 1, "never free", failures)
	var money: int = run.money
	var target: String = shop.plan(2, run).placements.front().target
	_expect(shop.buy(2, target, run).is_empty() and run.money == money - 1, "and sold at that price", failures)
	_expect(shop.keep(2, run) == ["nothing to keep"], "a sold offer cannot be kept", failures)
	shop.open_visit(run)
	_expect(not shop.offers.any(func(o): return o.has("kept")), "and its slot is free again", failures)
	# Nor is it offered twice: with few Charms to sell, the slot before it would soon draw it.
	var charms: Array = catalogue.items.filter(func(item): return item.category == "charm" and shop.ineligibility(item, run).is_empty() and item.rarity == "common").slice(0, 3)
	var few = Shop.create(catalogue.merged({"items": catalogue.items.filter(func(item): return item.category != "charm") + charms}, true), 5)
	few.open_visit(run)
	_expect(charms.size() == 3 and few.keep(1, run).is_empty(), "the second Charm offer is kept", failures)
	for i in 20:
		few.open_visit(run)
		_expect(few.offers[0].item_id != few.offers[1].item_id and few.offers[1].has("kept"), "a kept offer is not offered twice", failures)
	shop.keep(3, run)
	var glass: Array = run.upgrades.duplicate()
	var last := 3
	_expect(shop.offers[last].has("kept"), "a tactical offer is kept", failures)
	run.upgrades = []
	shop.open_visit(run)
	_expect(not shop.offers[last].has("kept"), "without the Greenhouse nothing waits", failures)
	run.upgrades = glass
	# An offer the run can no longer take is let go.
	shop.keep(0, run)
	var gone: String = shop.offers[0].item_id
	for i in 5: run.charms.append(Inventory._entry(gone, 0))
	shop.open_visit(run)
	_expect(shop.offers[0].item_id != gone and not shop.offers[0].has("kept"), "one the run cannot take any more makes way", failures)
	# A shop with nothing affordable must not overwrite it.
	run.charms.clear()
	shop.open_visit(run)
	for slot in 5:
		var poor = Shop.from_dict(shop.to_dict(), catalogue)
		if not poor.keep(slot, run).is_empty(): continue
		var held: String = poor.offers[slot].item_id
		run.money = 0
		poor.open_visit(run)
		poor.guarantee_rare(run)
		run.money = 100
		_expect(poor.offers[slot].item_id == held, "nothing takes slot %d from it" % slot, failures)

static func _saved(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, {}, {4: "pin_mod.test_ivy"}, ["charm.test_winter_store"], ["ball.test_acorn", "ball.test_heartwood"])
	run.turn_season()
	run.store_harvest("autumn", 777)
	run.card_struck("card-1")
	run.settle_match(2)
	run.settle_pins([], {6: 25}, 10)
	var back = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(back.season_shift == 1 and back.harvest == 777 and back.card_strikes("card-1") == 1 and int(back.cards["card-2"].age) == 1 and back.kept_honey() == {6: 35} and back.loadout().pin_rooted == {4: 1}, "a saved run keeps every count", failures)
	_expect(JSON.stringify(back.to_dict()) == JSON.stringify(run.to_dict()), "exactly", failures)
	var plain: Dictionary = _run(catalogue).to_dict()
	_expect(not plain.has("season_shift") and not plain.has("harvest") and plain.rack["4"].keys() == ["item_id", "paid", "mod", "mod_paid", "growth"], "a run without them is saved as before", failures)
	var lab := {}
	for key in Snapshot.LAB_KEYS: lab[key] = 0
	lab.merge({"frame_reports": [], "frame_tactics": {}, "frame_mods": {}, "pending": null, "frame_cards": {"1": "card-3"}, "frame_luck": {"2": [17.0, 80.0]}, "frame_leave": {"honey": {"9": 35.0}, "kept": {"9": 35.0}}}, true)
	var read := Snapshot.normalized_lab(lab)
	_expect(read.frame_cards == {1: "card-3"} and read.frame_luck == {2: [17, 80]} and read.frame_leave == {"honey": {9: 35}, "kept": {9: 35}}, "the frame's cards, luck and honey come back as they were (%s)" % str(read.frame_luck), failures)
	lab.erase("frame_cards")
	lab.erase("frame_luck")
	_expect(Snapshot.normalized_lab(lab).frame_cards == {} and Snapshot.normalized_lab(lab).frame_luck == {}, "an older save has none", failures)

static func _validation(failures: Array[String]) -> void:
	var refused := func(change: Callable) -> bool:
		var frame := C43._frame([C43._roll(1, ALL, ALL)], C43._pins(), [C43._charm("charm.a", [])])
		change.call(frame)
		return not Rules.validate(frame).is_empty()
	_expect(not refused.call(func(_f): pass), "the plain frame is fine", failures)
	var bad := {
		"season": func(f): f.context["season"] = "monsoon",
		"harvest": func(f): f.context["harvest"] = -1,
		"pin season": func(f): f.pins[0]["season"] = "dry",
		"luck over 99": func(f): f.pins[0]["luck"] = [100],
		"three draws": func(f): f.pins[0]["luck"] = [1, 2, 3],
		"rooted": func(f): f.pins[0]["rooted"] = 1.5,
		"also itself": func(f): f.pins[0]["also"] = ["pin.wood"],
		"also a ball": func(f): f.pins[0]["also"] = ["ball.hook"],
		"years": func(f): f.rolls[0]["years"] = -2,
		"a season that is none": func(f): f.charms[0].effects = [_e("add_value", 1, "charm", _in(["monsoon"]))],
		"no season": func(f): f.charms[0].effects = [_e("add_value", 1, "charm", _in([]))],
		"growth_min": func(f): f.charms[0].effects = [_e("add_value", 1, "charm", {"condition": {"growth_min": 0}})],
		"a Charm's fall": func(f): f.charms[0].effects = [_e("add_value", 1, "charm", {"condition": {"nth_fall": 4}})],
		"every fall": func(f): f.pins[0].effects = [_e("add_value", 1, "fallen", {"condition": {"nth_fall": 1}})],
		"a Charm's luck": func(f): f.charms[0].effects = [_e("add_value", 1, "charm", {"condition": {"chance": 25}})],
		"certain luck": func(f): f.pins[0].effects = [_e("add_value", 1, "fallen", {"condition": {"chance": 100}})],
		"a scaled ×Mult without a step": func(f): f.charms[0].effects = [_e("multiply_mult", 1, "charm", {"per": "fallen"})],
		"a step from ×2": func(f): f.charms[0].effects = [_e("multiply_mult", 2, "charm", {"per": "fallen", "per_step": 0.1})],
		"a step without a count": func(f): f.charms[0].effects = [_e("multiply_mult", 1, "charm", {"per_step": 0.1})],
		"a step on Value": func(f): f.charms[0].effects = [_e("add_value", 1, "charm", {"per": "fallen", "per_step": 0.1})],
		"a pin's years": func(f): f.pins[0].effects = [_e("add_value", 1, "fallen", {"per": "years"})],
		"a Charm's spot": func(f): f.charms[0].effects = [_e("add_value", 1, "charm", {"per": "spot"})],
		"a Charm's roots": func(f): f.charms[0].effects = [_e("add_value", 1, "charm", {"per": "rooted"})],
		"a share of more than all": func(f): f.charms[0].effects = [_e("bank_share", 101, "charm")],
		"a pin's share": func(f): f.pins[0].effects = [_e("bank_share", 20, "fallen")],
	}
	for label in bad:
		_expect(refused.call(bad[label]), "refused: %s" % label, failures)
	var step := C43._frame([C43._roll(1, ALL, ALL)], C43._pins(), [C43._charm("charm.a", [_e("multiply_mult", 1, "charm", {"per": "fallen", "per_step": 0.1})])])
	_expect(Rules.resolve(step).mult == 8.0, "a step counts anything", failures)

static func _refusals(catalogue: Dictionary, failures: Array[String]) -> void:
	var refused := func(id: String, change: Callable) -> bool:
		var bad := catalogue.duplicate(true)
		change.call(Builder.item(bad, id))
		return not Contracts.validate("catalogue", bad).is_empty()
	var cases := {
		"a pin that returns": ["pin.test_clover", func(i): i["returns"] = true],
		"returns false": ["ball.test_homing", func(i): i.returns = false],
		"a ball that wanders": ["ball.test_homing", func(i): i["wanders"] = true],
		"a ball that regrows": ["ball.test_homing", func(i): i["regrows"] = true],
		"a graft without reach": ["pin_mod.test_graft", func(i): i.erase("reach")],
		"an evergreen pin": ["pin.test_orchard", func(i): i["evergreen"] = true],
		"a pin that keeps honey": ["pin.test_orchard", func(i): i["keeps_honey"] = 10],
		"a ball without thorns": ["ball.test_homing", func(i): i["physics"] = {"thorn_hold": true}],
		"moss_hold false": ["ball_mod.test_moss_wrap", func(i): i.physics.moss_hold = false],
		"a modification that grows by strikes": ["ball_mod.test_harvest_edge", func(i): i["physics"] = {"strike_mass": {"per": 0.05, "max": 1.5}}],
		"growth to less": ["ball.test_acorn", func(i): i.physics.strike_mass.max = 0.8],
		"a modification's luck": ["pin_mod.test_ivy", func(i): i.effects = [_e("add_value", 1, "fallen", {"condition": {"chance": 25}})]],
		"a standing pin's luck": ["pin.test_clover", func(i): i.effects = [_e("add_value", 1, "standing", {"condition": {"chance": 25}})]],
		"falls that are not counted": ["pin.test_cicada", func(i): i.effects.pop_back()],
		"falls counted by two": ["pin.test_cicada", func(i): i.effects[1].amount = 2],
		"growth_min without growth": ["charm.test_late_bloomer", func(i): i.effects.pop_back()],
		"a Charm's years": ["charm.test_compost", func(i): i.effects = [_e("add_value", 1, "charm", {"per": "years"})]],
		"a pin's roots": ["pin.test_goose", func(i): i.effects = [_e("add_value", 1, "fallen", {"per": "rooted"})]],
		"a modification's spot": ["pin_mod.test_ivy", func(i): i.effects = [_e("add_value", 1, "fallen", {"per": "spot"})]],
		"a step from ×2": ["ball.test_heartwood", func(i): i.effects[0].amount = 2],
		"a ×Mult for each": ["charm.test_almanac", func(i): i.effects = [_e("multiply_mult", 1.5, "charm", {"per": "fallen"})]],
		"a step on Mult": ["charm.test_almanac", func(i): i.effects = [_e("add_mult", 1, "charm", {"per": "fallen", "per_step": 0.1})]],
		"a season that is none": ["charm.test_almanac", func(i): i.effects = [_e("add_mult", 1, "charm", _in(["fall"]))]],
		"half a percent": ["charm.test_winter_store", func(i): i.effects[0].amount = 20.5],
		"a ball's share": ["ball.test_heartwood", func(i): i.effects = [_e("bank_share", 20, "ball")]],
	}
	for label in cases:
		_expect(refused.call(cases[label][0], cases[label][1]), "the catalogue refuses %s" % label, failures)
	var old := catalogue.duplicate(true)
	old.schema_version = 1
	old.items = [_item(catalogue, "ball.house"), _item(catalogue, "pin_mod.test_evergreen")]
	_expect(Contracts.validate("catalogue", old).any(func(e): return "catalogue v2" in e), "an older catalogue has none of them", failures)

static func _text(catalogue: Dictionary, failures: Array[String]) -> void:
	var wanted := {
		"ball.test_acorn": "Mass ×0.85 · Mass +0.05 with each strike it throws, up to ×1.5",
		"ball.test_homing": "A strike brings it back to your hand for the next frame",
		"ball.test_heartwood": "×1 Mult, +0.10 more per year in the deck, up to ×2",
		"pin.test_orchard": "+5 Value when down (in Spring or Winter) · +15 Value when down (in Summer) · +45 Value when down (in Autumn)",
		"pin.test_clover": "+5 Value when down · +50 Value when down (one fall in four)",
		"pin.test_goose": "+5 Value × its spot number when down · After each frame it moves one spot along, changing places with the pin there",
		"pin.test_cicada": "+120 Value when down (every fourth fall) · Grows +1 when down",
		"ball_mod.test_moss_wrap": "Hook ×0.85 · Its ball rolls straight through the Thorns · Moss never slows its ball",
		"ball_mod.test_harvest_edge": "+6 Mult (in Autumn)",
		"pin_mod.test_graft": "Its pin also counts as the kind of a neighbour you choose",
		"pin_mod.test_ivy": "+3 Value per frame its pin has stayed on its spot, at most 30 when down",
		"pin_mod.test_evergreen": "Its pin is always in its best season",
		"charm.test_almanac": "+40 Value (in Spring) · +6 Mult (in Summer) · ×1.50 Mult (in Autumn) · +$2 (in Winter)",
		"charm.test_food_chain": "Each pin another pin topples pays more than the last: +2, +4, +6 and so on",
		"charm.test_late_bloomer": "×1.75 Mult (once grown to 4) · Grows +1 after each match",
		"charm.test_winter_store": "Adds a fifth of the points your last Autumn frame banked (in Winter)",
		"charm.test_wildwood": "×2 Mult (spare, grew back) · Each frame, one pin the first roll knocked down grows back before the second",
		"charm.test_queen_bee": "Honey stays on a pin until it falls, and pays +10 Value more each frame",
		"charm.test_compost": "+1 Value per growth · Grows +2 per regrown pin down again",
		"shop_upgrade.greenhouse": "Keep one offer for the next visit: $1 cheaper each visit it waits · Kept",
	}
	for id in wanted:
		var text := ScoreLog.item_text(_item(catalogue, id))
		_expect(text == wanted[id], "%s reads: %s" % [id, text], failures)
	var names := {}
	for item in catalogue.items: names[item.id] = item.name
	var loadout := C48._loadout({3: "pin.test_orchard", 2: "pin.test_clover", 5: "pin.test_goose"}, {3: "pin_mod.test_evergreen"}, ["charm.test_food_chain", "charm.test_winter_store"])
	loadout["roll_years"] = {1: 3}
	var falls: Array = ALL.map(func(p): return p if p < 8 else {"position": p, "cause": "pin", "source": 1})
	var built := Builder.build(loadout, catalogue, [C48._report(1, falls, [], "ball.test_heartwood")], {}, {"season": "winter", "harvest": 1000, "luck": {2: [3]}})
	var result := Rules.resolve(built.frame)
	var lines: Array = ScoreLog.steps(result, built.frame, names, built.owners).map(func(s): return s.text)
	for line in ["Pin 3 Orchard +45 Value (in Autumn) (Evergreen: Always its best season)", "Pin 2 Clover +50 Value (one fall in four)", "Pin 5 Goose +25 Value (Spot 5 × +5)",
			"Roll 1 Heartwood ×1.30 Mult (3 × +0.10 per year in the deck)", "Charm 1 Food Chain +12 Value (3 toppled pins: +2, +4, +6)",
			"Winter Store: Banks 200 more, a fifth of the 1000 the Autumn frame banked = %d" % result.score]:
		_expect(line in lines, "the log says: %s (%s)" % [line, str(lines.slice(1))], failures)
	var steps := ScoreLog.steps(result, built.frame, names, built.owners)
	_expect(int(steps.filter(func(s): return s.phase == "bank")[-1].score) == result.score, "its last bank is the frame's", failures)
	_expect(Tactics.text({"kind": "replant", "position": 4}, {}) == "Replant: Pin 4 was stood back up before roll 2." and Tactics.text({"kind": "turn_season", "season": "autumn"}, {}).begins_with("Leap Year: The season moved on to Autumn"), "the tactics say what they did", failures)
