extends RefCounted
## W21-18 (AV-NA3): the Nature cue projection (src/presentation/nature_events.gd) on the
## resolver's own events, as foundry_events_test does for Foundry's. Each scored item is
## resolved in a frame where it pays, and the projection must cue it, as the ability
## director does (owners from the frame and its snapshot). A frame where the item does
## nothing must not cue it. Beeswax's −1 Mult is a loss and a Cicada Pin's count an
## explained zero, both silent. Honey pays whose bees it was. Every Nature item is in
## exactly one of the projection's lists, and has its activation style and sound.
const ContentSet = preload("res://src/rules/content_set.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Opening = preload("res://src/presentation/salvage_s2_events.gd")
const Mods = preload("res://src/presentation/modification_events.gd")
const Nature = preload("res://src/presentation/nature_events.gd")
const Glyph = preload("res://src/presentation/nature_glyph.gd")
const Growth = preload("res://src/presentation/nature_growth.gd")
const Items = preload("res://src/presentation/nature_items.gd")
const C42 = preload("res://tests/mechanics_c42_test.gd")
const C48 = preload("res://tests/mechanics_c48_test.gd")
const Homes = preload("res://content/catalogue/homes.json")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("nature").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_lists(items, failures)
	var frames := _frames()
	_expect(Nature.IDS.all(func(id): return frames.paying.has(id)) and frames.paying.keys().all(func(id): return id in Nature.IDS), "every scored Nature item has a paying frame here", failures)
	for id in frames.paying:
		var want: Array = frames.paying[id][1]
		var cues := _cues(catalogue, items, frames.paying[id][0])
		var mine: Array = cues.filter(func(c): return c.id == id and not c.get("lost", false) and not c.get("zero", false))
		_expect(mine.map(func(c): return Glyph.caption(c)) == want[0], "%s: the projection cues it where it pays, %s (%s; all %s)" % [id, str(want[0]), str(mine.map(func(c): return Glyph.caption(c))), str(cues.map(func(c): return c.id))], failures)
		if mine.is_empty(): continue
		_expect(mine[0].get("positions", []) == want[1], "%s rings %s (%s)" % [id, str(want[1]), str(mine[0].get("positions"))], failures)
	for id in frames.quiet:
		var cues := _cues(catalogue, items, frames.quiet[id])
		_expect(not cues.any(func(c): return c.id == id or String(c.id).begins_with("build") or String(c.id).begins_with("resolve")), "%s: no cue where it does nothing (%s)" % [id, str(cues.map(func(c): return c.id))], failures)
	_silent(catalogue, items, failures)
	_whose_honey(catalogue, items, failures)
	_coats(failures)
	return failures

## The projection's lists cover Nature's 31 items, each once, and each has its style and
## sound. (Whose an item is: content/catalogue/homes.json.)
static func _lists(items: Dictionary, failures: Array[String]) -> void:
	var listed: Array = Nature.IDS + Nature.PHYSICAL + Nature.ELSEWHERE
	var ours: Array = items.keys().filter(func(id): return Homes.data.homes.get(id, "") == "nature" and String(id).get_slice(".", 0) not in ["boss_rule", "lane_condition", "kit"])
	_expect(listed.size() == 31 and ours.size() == 31 and ours.all(func(id): return listed.count(id) == 1),
		"each of Nature's 31 items is cued from exactly one place (%d listed, %d in the catalogue; %s)" % [listed.size(), ours.size(), str(ours.filter(func(id): return listed.count(id) != 1))], failures)
	for id in ours:
		var assets: Dictionary = items[id].get("assets", {})
		_expect(String(assets.get("activation", "")) == "res://assets/items/nature/activation.%s.tres" % id and String(assets.get("sound", "")) == "res://assets/audio/sound.%s.wav" % id
			and bool(items[id].get("completeness", {}).get("effects_audio", false)) and ResourceLoader.exists(assets.get("activation", "")) and ResourceLoader.exists(assets.get("sound", "")),
			"%s has its activation style and sound, and effects_audio" % id, failures)

## paying: id: [[pins, extra loadout, charms, reports, extras by roll, context], [captions, rings]].
static func _frames() -> Dictionary:
	var strike := [C48._report(1, ALL, [])]
	var part := [1, 2, 3, 5, 6, 8, 9, 10]
	var spare := [C48._report(1, part, [4, 7]), C48._report(2, [4, 7], [])]
	var hive := [C48._report(1, part, [4, 7], "ball.hive"), C48._report(2, [4, 7], [])]
	var honey := {"honey": {4: 25, 7: 25}}
	var again := [C48._report(1, [1, 2, 3], [4, 5, 6, 7, 8, 9, 10]), C48._report(2, [2, 3, 4], [1, 5, 6, 7, 8, 9, 10])]
	var back := {"regrown": [1, 2, 3]}
	var chain := [C42._caused(1, [[1, "ball"], [2, "pin", 1], [3, "ball"], [4, "pin", 2]], ALL), C48._report(2, [], [5, 6, 7, 8, 9, 10])]
	var closed := [again[0], C48._report(2, ALL, [])]
	return {
		"paying": {
			"ball.heartwood": [[{}, {"roll_years": {1: 3}}, [], [C48._report(1, ALL, [], "ball.heartwood")], {}, {}], [["×1.3 MULT"], []]],
			"ball.hive": [[{}, {}, [], hive, {}, honey], [["+25 VALUE", "+25 VALUE"], [4]]],
			"pin.goose": [[{8: "pin.goose"}, {}, [], strike, {}, {}], [["+40 VALUE"], [8]]],
			"pin.mushroom": [[{2: "pin.mushroom"}, {}, [], again, {}, back], [["+5 VALUE", "+20 VALUE"], [2]]],
			"pin.honeycomb": [[{10: "pin.honeycomb"}, {}, [], spare, {}, honey], [["+25 VALUE", "+25 VALUE", "+10 VALUE"], [4]]],
			"pin.orchard": [[{3: "pin.orchard"}, {}, [], strike, {}, {"season": "autumn"}], [["+45 VALUE"], [3]]],
			"pin.clover": [[{7: "pin.clover"}, {}, [], strike, {}, {"luck": {7: [10, 90]}}], [["+5 VALUE", "LUCKY +50"], [7]]],
			"pin.cicada": [[{9: "pin.cicada"}, {"pin_growth": {9: 3}}, [], strike, {}, {}], [["+120 VALUE"], [9]]],
			"ball_mod.harvest_edge": [[{}, {}, [], strike, {1: ["ball_mod.harvest_edge"]}, {"season": "autumn"}], [["+6 MULT"], []]],
			"pin_mod.graft": [[{2: "pin.orchard"}, {"pin_mods": {2: "pin_mod.graft"}, "pin_mod_links": {2: 1}}, ["charm.wood_grain"], strike, {}, {"season": "summer"}], [["ALSO WOOD"], [2]]],
			"pin_mod.honey_jar": [[{}, {"pin_mods": {4: "pin_mod.honey_jar"}}, [], hive, {}, honey], [["+25 VALUE"], [4]]],
			"pin_mod.ivy": [[{}, {"pin_mods": {5: "pin_mod.ivy"}, "pin_rooted": {5: 4}}, [], strike, {}, {}], [["+12 VALUE"], [5]]],
			"pin_mod.evergreen": [[{3: "pin.orchard"}, {"pin_mods": {3: "pin_mod.evergreen"}}, [], strike, {}, {"season": "winter"}], [["+45 VALUE"], [3]]],
			"charm.winter_store": [[{}, {}, ["charm.winter_store"], strike, {}, {"season": "winter", "harvest": 1234}], [["BANKS +246"], []]],
			"charm.wildwood": [[{}, {}, ["charm.wildwood"], closed, {}, back], [["×2 MULT"], [1, 2, 3]]],
			"charm.almanac": [[{}, {}, ["charm.almanac"], strike, {}, {"season": "winter"}], [["+$2"], []]],
			"charm.busy_bees": [[{}, {}, ["charm.busy_bees"], hive, {}, honey], [["+6 MULT"], [4, 7]]],
			"charm.food_chain": [[{}, {}, ["charm.food_chain"], chain, {}, {}], [["+6 VALUE"], [2, 4]]],
			"charm.second_crop": [[{}, {}, ["charm.second_crop"], again, {}, back], [["+60 VALUE"], [2, 3]]],
			"charm.late_bloomer": [[{}, {"charm_growth": [4]}, ["charm.late_bloomer"], strike, {}, {}], [["×1.75 MULT"], []]],
			"charm.queen_bee": [[{}, {}, ["charm.queen_bee"], strike, {}, {"honey": {4: 45}}], [["+45 VALUE"], [4]]],
			"charm.compost": [[{}, {"charm_growth": [6]}, ["charm.compost"], again, {}, back], [["+6 VALUE", "+4 GROWN"], [2, 3]]],
			"ball_mod.beeswax": [[{}, {}, [], strike, {1: ["ball_mod.beeswax"]}, {"honey": {4: 45}}], [[], []]],
		},
		"quiet": {
			"ball.heartwood": [{}, {"roll_years": {1: 0}}, [], [C48._report(1, ALL, [], "ball.heartwood")], {}, {}],
			"ball.hive": [{}, {}, [], [C48._report(1, ALL, [], "ball.hive")], {}, {}],
			"ball_mod.harvest_edge": [{}, {}, [], strike, {1: ["ball_mod.harvest_edge"]}, {"season": "spring"}],
			"ball_mod.beeswax": [{}, {}, [], spare, {2: ["ball_mod.beeswax"]}, honey],
			"pin_mod.graft": [{2: "pin.orchard"}, {"pin_mods": {2: "pin_mod.graft"}, "pin_mod_links": {2: 1}}, [], strike, {}, {"season": "summer"}],
			"pin_mod.honey_jar": [{}, {"pin_mods": {4: "pin_mod.honey_jar"}}, [], spare, {}, {}],
			"pin_mod.ivy": [{}, {"pin_mods": {5: "pin_mod.ivy"}}, [], strike, {}, {}],
			"pin_mod.evergreen": [{3: "pin.orchard"}, {"pin_mods": {3: "pin_mod.evergreen"}}, [], strike, {}, {"season": "autumn"}],
			"charm.winter_store": [{}, {}, ["charm.winter_store"], strike, {}, {"season": "spring", "harvest": 1234}],
			"charm.wildwood": [{}, {}, ["charm.wildwood"], again, {}, back],
			"charm.busy_bees": [{}, {}, ["charm.busy_bees"], strike, {}, {}],
			"charm.food_chain": [{}, {}, ["charm.food_chain"], strike, {}, {}],
			"charm.second_crop": [{}, {}, ["charm.second_crop"], spare, {}, {}],
			"charm.late_bloomer": [{}, {"charm_growth": [3]}, ["charm.late_bloomer"], strike, {}, {}],
			"charm.queen_bee": [{}, {}, ["charm.queen_bee"], hive, {}, honey],
			"charm.compost": [{}, {}, ["charm.compost"], strike, {}, {}],
		},
	}

## Costs and explained zeros: a cue, never a sound (the director reads `lost` and `zero`).
static func _silent(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var strike := [C48._report(1, ALL, [])]
	var wax: Array = _cues(catalogue, items, [{}, {}, [], strike, {1: ["ball_mod.beeswax"]}, {}]).filter(func(c): return c.id == "ball_mod.beeswax")
	_expect(wax.size() == 1 and wax[0].lost and Glyph.caption(wax[0]) == "−1 MULT", "without honey Beeswax is cued as a loss (%s)" % str(wax), failures)
	var counts: Array = range(4).map(func(growth):
		return _cues(catalogue, items, [{9: "pin.cicada"}, {"pin_growth": {9: growth}}, [], strike, {}, {}]).filter(func(c): return c.id == "pin.cicada").map(func(c): return [Glyph.caption(c), c.get("zero", false)]))
	_expect(counts == [[["FALL 1 OF 4", true]], [["FALL 2 OF 4", true]], [["FALL 3 OF 4", true]], [["+120 VALUE", false]]], "a Cicada Pin's falls are counted without a sound, and the fourth pays with one (%s)" % str(counts), failures)

## Honey pays whose bees it was, and a honeyed pin of any League keeps its own cue.
static func _whose_honey(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var first := [1, 2, 3, 5, 6, 8, 9, 10]
	var frame := func(ball: String, pins: Dictionary, charms: Array) -> Array:
		return [pins, {}, charms, [C48._report(1, first, [4, 7], ball), C48._report(2, [4, 7], [])], {}, {"honey": {4: 25, 7: 25}}]
	var whose := func(setup: Array) -> Array:
		var made := _frame(catalogue, items, setup)
		return [4, 7].map(func(p): return Nature.honey_owner(made.frame, Nature._pin(made.frame, p)))
	_expect(whose.call(frame.call("ball.hive", {10: "pin.honeycomb"}, [])) == ["ball.hive", "ball.hive"] and whose.call(frame.call("ball.house", {10: "pin.honeycomb"}, ["charm.queen_bee"])) == ["pin.honeycomb", "pin.honeycomb"]
		and whose.call(frame.call("ball.house", {}, ["charm.queen_bee"])) == ["charm.queen_bee", "charm.queen_bee"], "honey is the Hive Ball's, the fallen Honeycomb Pin's, or what the Queen Bee kept", failures)
	var kept := _frame(catalogue, items, [{10: "pin.honeycomb"}, {}, ["charm.queen_bee"], [C48._report(1, ALL, [])], {}, {"honey": {4: 45}}])
	_expect(Nature.honey_owner(kept.frame, Nature._pin(kept.frame, 4)) == "charm.queen_bee", "a pin down on roll 1 fell with honey kept from before", failures)
	var ruby := _frame(catalogue, items, [{4: "pin.ruby"}, {}, [], [C48._report(1, first, [4, 7], "ball.hive"), C48._report(2, [4, 7], [])], {}, {"honey": {4: 25, 7: 25}}])
	var pin := Nature._pin(ruby.frame, 4)
	_expect(Mods.bare(pin).size() == pin.effects.size() - 1 and "pin.ruby" in ruby.owners.get("pin:4", []) and ruby.owners["pin:4"].size() == Mods.bare(pin).size(), "a honeyed Ruby Pin still owns its own payment (%s)" % str(ruby.owners.get("pin:4")), failures)

## A grown item's look is its own copy: the shared in-play material, which the cards and
## other pins show, is never changed.
static func _coats(failures: Array[String]) -> void:
	var assets = preload("res://src/presentation/item_assets.gd")
	_expect(Items.freed({"cause": "ball"}, 4, [4, 9]) and not Items.freed({"cause": "ball"}, 5, [4, 9]) and not Items.freed({"cause": "ball"}, 4, []) and not Items.freed({"cause": "vine"}, 4, [4]),
		"Beeswax frees a honeyed pin: no plain one, and none the vine pulled down", failures)
	for id in ["pin.orchard", "pin.cicada", "ball.heartwood", "ball.acorn"]:
		var shared = assets.slot(id, "in_play")
		_expect(Growth.look(id, 3.0) != shared and Growth.look(id, 3.0) == Growth.look(id, 3.0) and Growth.look(id, 1.0) != Growth.look(id, 3.0) and shared.get_shader_parameter("grown") == null,
			"%s's looks as it grows are copies of its in-play material, one each" % id, failures)

## The frame of a setup, resolved, with the director's owners.
static func _frame(catalogue: Dictionary, items: Dictionary, setup: Array) -> Dictionary:
	var loadout := {"pins": {}, "charms": setup[2]}
	for p in ALL: loadout.pins[p] = setup[0].get(p, "pin.wood")
	loadout.merge(setup[1], true)
	var built := Builder.build(loadout, catalogue, setup[3], setup[4], setup[5])
	if not built.ok: return {"errors": built.errors}
	var snapshot := {"roll_mods": {}, "tactics": {}, "pin_mods": loadout.get("pin_mods", {}), "loadout": loadout}
	for roll in setup[4]:
		for extra in setup[4][roll]: snapshot.roll_mods[int(roll)] = extra
	return {"frame": built.frame, "result": Rules.resolve(built.frame), "owners": Opening.owners(built.frame, items, snapshot)}

## The projection over every resolver event of the frame.
static func _cues(catalogue: Dictionary, items: Dictionary, setup: Array) -> Array:
	var made := _frame(catalogue, items, setup)
	if made.has("errors"): return [{"id": "build failed: %s" % str(made.errors)}]
	if not made.result.get("ok", false): return [{"id": "resolve failed: %s" % str(made.result.get("errors"))}]
	var out: Array = []
	for event in made.result.events + made.result.get("future_effects", []).filter(func(e): return e not in made.result.events):
		out.append_array(Nature.project(made.frame, event, made.owners, made.result.events))
	return out

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("nature_events: " + label)
