extends RefCounted
## E18-C45 (DC-FO2, W20-8, batch E17-D37): Foundry's opening pool, fourteen initial items
## on E18-C42's and E18-C43's primitives, each scored through the real FrameBuilder and
## resolver (and the run's inventory for what a pin keeps after the frame):
## - balls: the Spark Ball (E17-D01) bursts the pins around the first pin it hits; the
##   Wrecking Ball pays +20 for each pin it knocks down itself, and a pin another pin
##   topples keeps half its Value (mass 1.6, hook 0.5);
## - ball modifications: Lead Core (E17-D04; mass ×1.2, hook ×0.85); Hot Iron (+4 Mult for
##   each roll in a row thrown with it; the fourth overheats); the Flux Coat (hops the
##   Rolling Mill's grooves and rolls over the Slag Heap's lumps; hook ×0.8); the
##   Shrapnel Coat (a blast beside the gutter; −1 Mult on a roll that stays on the lane);
## - pin modifications: Lead Weight (E17-D04; +15 Value, mass ×1.3); the Rivet (a chosen
##   neighbour falls with it); Hairline Crack (+25 Value, one fall in three cracks it);
##   Heat Sink (+20 Value when a blast fells its pin);
## - Charms: Blast Radius (+30 per pin a blast fells), Dead Weight (+2 Mult per heavy pin,
##   −1 per light one), Clean Hit (+3 Mult when every pin fell to the ball itself) and
##   the Safety Valve (once a match a small frame banks half the target; −1 Mult every frame).
## Each is the primitive W20-5 or W20-6 built and tested on its fixture item. They stayed
## out of every League but Foundry's own sets and fixtures (ContentSet.PENDING) until
## Foundry went live (W20-12).
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Authored = preload("res://src/content/authored_batches.gd")
const Sim = preload("res://tools/slice_strategies.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const C42 = preload("res://tests/mechanics_c42_test.gd")
const C43 = preload("res://tests/mechanics_c43_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["ball.spark", "ball.wrecking", "ball_mod.lead_core", "ball_mod.hot_iron", "ball_mod.flux_coat", "ball_mod.shrapnel_coat", "pin_mod.lead_weight",
	"pin_mod.rivet", "pin_mod.hairline_crack", "pin_mod.heat_sink", "charm.blast_radius", "charm.dead_weight", "charm.clean_hit", "charm.safety_valve"]
const LANDED := {"E17-D01": ["ball.spark"], "E17-D04": ["ball_mod.lead_core", "pin_mod.lead_weight"]}
const BURST := {"radius": 0.35, "impulse": 0.9}
## Each item and the W20-5 (C42) or W20-6 (C43) fixture it carries over exactly.
const TWINS := {"ball.spark": "ball.test_spark", "ball.wrecking": "ball.test_wrecking", "ball_mod.lead_core": "ball_mod.test_lead_core",
	"ball_mod.hot_iron": "ball_mod.test_hot_iron", "ball_mod.shrapnel_coat": "ball_mod.test_shrapnel", "pin_mod.lead_weight": "pin_mod.test_lead_weight",
	"pin_mod.rivet": "pin_mod.test_rivet", "pin_mod.hairline_crack": "pin_mod.test_hairline", "pin_mod.heat_sink": "pin_mod.test_heat_sink",
	"charm.blast_radius": "charm.test_blast_radius", "charm.dead_weight": "charm.test_dead_weight", "charm.clean_hit": "charm.test_clean_hit",
	"charm.safety_valve": "charm.test_safety_valve"}
## W20-14 raised these amounts after W20-5 and W20-6 built the fixtures: item -> effect
## index -> its amount now (handoffs/KIT-FO.md).
const TUNED := {"ball.wrecking": {0: 20}, "charm.dead_weight": {0: 2}, "charm.blast_radius": {0: 30}, "ball_mod.hot_iron": {0: 4},
	"charm.safety_valve": {0: 50}}

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("foundry_c45")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) > 0.0 and items[id].unlock.kind == "initial"),
		"the fourteen are in the opening-pool fixture's catalogue (J03C45), implemented, initial, offered (W20-12): %s" % str(content.errors), failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_batches(failures)
	_twins(items, failures)
	_balls(catalogue, items, failures)
	_hot_iron(catalogue, failures)
	_ball_mods(catalogue, items, failures)
	_pin_mods(catalogue, items, failures)
	_hairline(catalogue, failures)
	_charms(catalogue, failures)
	_safety_valve(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the fourteen validates", failures)
	_holds_refused(catalogue, failures)
	_simulator(catalogue, failures)
	return failures

## The simulator's players: a Flux-coated ball meets the Rolling Mill and the Slag Heap as
## House Oil (the same draws, the same strikes); a bare straight ball strikes less there.
static func _simulator(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = Inventory.create(catalogue, _all("pin.wood"), ["ball.house"], 0)
	for lane in [Lane.ROLLING_MILL, Lane.SLAG_HEAP]:
		var strikes := {}
		for case in [["flux", lane, "ball_mod.flux_coat"], ["house_oil", "", "ball_mod.flux_coat"], ["bare", lane, ""]]:
			var rng := RandomNumberGenerator.new()
			rng.seed = 45
			var count := 0
			for i in 400:
				if Sim._pinfall(rng, 1, ALL, "ball.house", 0.0, "strike", run, [], case[1], case[2]).size() == ALL.size():
					count += 1
			strikes[case[0]] = count
		_expect(strikes.flux == strikes.house_oil and strikes.bare < strikes.flux,
			"the simulator: on the %s a Flux-coated straight ball strikes as on House Oil, a bare one less (%s)" % [lane, str(strikes)], failures)

## The catalogue contract keeps the Flux Coat's holds true and on a ball modification.
static func _holds_refused(catalogue: Dictionary, failures: Array[String]) -> void:
	var find := func(c: Dictionary, id: String) -> Dictionary: return c.items.filter(func(i): return i.id == id)[0]
	var wrong := {
		"a groove hold on a pin modification": func(c): find.call(c, "pin_mod.lead_weight").physics["mill_hold"] = true,
		"a lump hold on a ball": func(c): find.call(c, "ball.wrecking").physics["slag_hold"] = true,
		"a groove hold on a Charm": func(c): find.call(c, "charm.dead_weight")["physics"] = {"mill_hold": true},
		"a lump hold that is false": func(c): find.call(c, "ball_mod.flux_coat").physics.slag_hold = false,
		"a groove hold that is a number": func(c): find.call(c, "ball_mod.flux_coat").physics.mill_hold = 1,
	}
	for label in wrong:
		var c: Dictionary = catalogue.duplicate(true)
		wrong[label].call(c)
		_expect(not Contracts.validate("catalogue", c).is_empty(), "the catalogue contract refuses " + label, failures)

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c45: " + label)

static func _loadout(pins: Dictionary = {}, extra: Dictionary = {}, charms: Array = []) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	var out := {"pins": rack, "charms": charms}
	out.merge(extra, true)
	return out

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, extras: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, extras, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

static func _inventory(catalogue: Dictionary, pins: Array, seed_value: int = 42) -> RefCounted:
	var run = Inventory.create(catalogue, pins, ["ball.hook"], 0)
	run.seed_effects(seed_value)
	return run

static func _all(id: String) -> Array:
	var out: Array = []
	for i in 10: out.append(id)
	return out

## Numbers as JSON reads them (a fixture's 10 and the catalogue's 10.0 are one amount).
static func _plain(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))

static func _events(result: Dictionary, source: String) -> Array:
	return result.get("events", []).filter(func(e): return String(e.get("source", "")) == source)

## W20-12 (E22-L06): Foundry is live, and its items are shared once unlocked (as Spectral's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "foundry", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all fourteen are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.foundry"), "ContentSet.PENDING no longer lists Foundry", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)

## E17-D37 lands the eleven new ones; E17-D01 and E17-D04 the three written before.
static func _batches(failures: Array[String]) -> void:
	var by_name := {}
	for batch in Authored.load_all():
		by_name[batch.data.batch] = batch.data
	var d37: Dictionary = by_name.get("E17-D37", {})
	var new_ids: Array = IDS.filter(func(id): return not (id in LANDED["E17-D01"] or id in LANDED["E17-D04"]))
	_expect(d37.get("definitions", [null]).is_empty() and d37.get("landed", []).map(func(l): return l.id) == new_ids and d37.landed.all(func(l): return l.landed_in == "E18-C45"),
		"batch E17-D37 lands the eleven new items in E18-C45", failures)
	for name in LANDED:
		var data: Dictionary = by_name.get(name, {})
		for id in LANDED[name]:
			_expect(data.get("landed", []).any(func(l): return l.id == id and l.landed_in == "E18-C45") and not data.get("definitions", []).any(func(d): return d.item.id == id),
				"%s lists %s landed by E18-C45" % [name, id], failures)

## Each item carries the primitive W20-5 or W20-6 tested on its fixture, exactly.
static func _twins(items: Dictionary, failures: Array[String]) -> void:
	var fixtures := {}
	for item in C42._catalogue_with_fixtures().items + C43._catalogue_with_fixtures().items:
		fixtures[item.id] = item
	for id in TWINS:
		var real: Dictionary = items[id]
		var twin: Dictionary = fixtures[TWINS[id]]
		var effects: Array = twin.effects.duplicate(true)
		for index in TUNED.get(id, {}):
			effects[index].amount = TUNED[id][index]
		var same: bool = _plain(real.effects) == _plain(effects)
		for key in ["physics", "heat", "rivet", "reach", "uncrackable", "relays_direct"]:
			if key == "physics" and id == "ball.wrecking":
				continue # W20-5's direct-hit fixture had no weight; the Wrecking Ball's is below
			same = same and _plain(real.get(key)) == _plain(twin.get(key))
		_expect(same, "%s carries %s's rules exactly (%s)" % [id, TWINS[id], str(real.effects)], failures)

static func _balls(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var spark: Dictionary = items["ball.spark"]
	_expect(ItemPhysics.ball(spark).get("contact_burst") == BURST and spark.effects.is_empty() and spark.rarity == "uncommon" and int(spark.purchase_price) == 6
		and spark.completeness.artwork and ResourceLoader.exists(String(spark.assets.card)),
		"the Spark Ball bursts at the first pin it hits (0.35 m, 0.9 N·s) and keeps its E17-D01 rarity, price and art", failures)
	var wreck_profile: Dictionary = ItemPhysics.ball(items["ball.wrecking"])
	_expect(is_equal_approx(float(wreck_profile.mass_scale), 1.6) and is_equal_approx(float(wreck_profile.spin_response), 0.5), "the Wrecking Ball weighs 1.6 House Balls and hooks half as much", failures)
	# The ball takes 1, 3 and 5; the other seven fall to pins.
	var hits := [[1, "ball"], [2, "pin", 1], [3, "ball"], [4, "pin", 2], [5, "ball"], [6, "pin", 3], [7, "pin", 4], [8, "pin", 5], [9, "pin", 6], [10, "pin", 6]]
	var house := _resolve(catalogue, _loadout(), [C42._caused(1, hits, ALL)])
	var wreck := _resolve(catalogue, _loadout(), [C42._caused(1, hits, ALL, "ball.wrecking")])
	var per: Array = _events(wreck, "roll:1").filter(func(e): return e.get("per", "") == "direct")
	_expect(house.ok and wreck.ok and per.size() == 1 and int(per[0].count) == 3 and wreck.pin_value == house.pin_value + 60.0 - 35.0,
		"a Wrecking strike: +20 for each of its three hits, and the seven toppled Wood Pins keep 5 each (%s against %s)" % [str(wreck.get("pin_value", wreck.get("errors"))), str(house.get("pin_value"))], failures)
	var clean := _resolve(catalogue, _loadout(), [C42._caused(1, [[1, "ball"], [3, "ball"]], ALL, "ball.wrecking"), C42._caused(2, [[2, "ball"]], [2, 4, 5, 6, 7, 8, 9, 10])])
	_expect(clean.ok and clean.pin_value == 30.0 + 40.0, "an open frame of its own hits keeps every Value and pays +20 for its roll's two (%s)" % str(clean.get("pin_value", clean.get("errors"))), failures)

static func _hot_iron(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _inventory(catalogue, _all("pin.wood"))
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var heats: Array = []
	var mults: Array = []
	for i in 6:
		var built := Builder.build(run.loadout(), catalogue, strike, {1: ["ball_mod.hot_iron"]})
		var result := Rules.resolve(built.frame)
		heats.append(int(built.frame.rolls[0].get("heat", 0)))
		mults.append(result.mult)
		run.apply_frame(result, built.frame)
	_expect(heats == [1, 2, 3, 4, 1, 2] and mults == [8.0, 12.0, 16.0, 4.0, 8.0, 12.0],
		"Hot Iron: +4, +8, +12 Mult for rolls in a row with it; the fourth overheats for nothing and the count starts again (%s, %s)" % [str(heats), str(mults)], failures)
	var cold := Builder.build(run.loadout(), catalogue, strike)
	run.apply_frame(Rules.resolve(cold.frame), cold.frame)
	_expect(run.heat == 0, "a roll without it ends the count", failures)
	var spare := [Scoring.report(1, [1, 2, 3], ALL), Scoring.report(2, [4, 5, 6, 7, 8, 9, 10], [4, 5, 6, 7, 8, 9, 10])]
	var both := Builder.build(run.loadout(), catalogue, spare, {1: ["ball_mod.hot_iron"], 2: ["ball_mod.hot_iron"]})
	_expect(both.ok and both.frame.rolls[0].heat == 1 and both.frame.rolls[1].heat == 2, "two cards wearing it, one each roll: 1, then 2", failures)

static func _ball_mods(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var house: Dictionary = Builder.item(catalogue, "ball.house")
	_expect(ItemPhysics.roll_rules(house, items["ball_mod.lead_core"]) == {"spin_scale": 0.85, "mass_scale": 1.2} and items["ball_mod.lead_core"].incompatibilities == ["ball.hammer"],
		"Lead Core: mass ×1.2 and hook ×0.85 for its ball's roll; it cannot core a Hammer Ball", failures)
	_expect(ItemPhysics.roll_rules(house, items["ball_mod.flux_coat"]) == {"spin_scale": 0.8, "mill_hold": true, "slag_hold": true} and items["ball_mod.flux_coat"].effects.is_empty(),
		"the Flux Coat: its ball hops the Rolling Mill's grooves and rolls over the Slag Heap's lumps, and hooks 0.8 as much (LaneWorld's mill_hold and slag_hold)", failures)
	_expect(ItemPhysics.roll_rules(house) == {} and ItemPhysics.roll_rules(house, items["ball_mod.shrapnel_coat"]) == {"gutter_burst": BURST},
		"the Shrapnel Coat brings its blast beside the gutter to its ball's roll", failures)
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var plain := _resolve(catalogue, _loadout(), strike)
	var coated := _resolve(catalogue, _loadout(), strike, {1: ["ball_mod.shrapnel_coat"]})
	var shrapnel := {"kind": "gutter", "source_position": 0, "moved": [6, 10]}
	var dropped := C43._report(1, [[10, "blast", 0, 1], [6, "blast", 0, 1], [9, "pin", 10, 1]], ALL, [shrapnel], {"gutter": true})
	var rest := Scoring.report(2, [], [1, 2, 3, 4, 5, 7, 8])
	var gutter := _resolve(catalogue, _loadout(), [dropped, rest], {1: ["ball_mod.shrapnel_coat"]})
	_expect(plain.ok and coated.ok and coated.mult == plain.mult - 1.0 and gutter.ok and gutter.mult == 1.0 and gutter.pin_value == 30.0 and gutter.frame.rolls[0].blasted == [10, 6, 9],
		"a roll that stays on the lane loses 1 Mult; one in the gutter loses nothing and keeps the three pins its blast knocked down (%s, %s)" % [str(coated.get("mult")), str(gutter.get("pin_value", gutter.get("errors")))], failures)

static func _pin_mods(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var wood := _resolve(catalogue, _loadout(), strike)
	var weighted := _resolve(catalogue, _loadout({}, {"pin_mods": {2: "pin_mod.lead_weight"}}), strike)
	_expect(weighted.ok and weighted.pin_value == wood.pin_value + 15.0 and is_equal_approx(float(weighted.frame.pins[1].get("mass", 0.0)), 1.3)
		and is_equal_approx(float(ItemPhysics.profiles(catalogue, {2: "pin.wood"}, {2: "pin_mod.lead_weight"}).pins[2].mass_scale), 1.3) and items["pin_mod.lead_weight"].incompatibilities == ["pin.anchor"],
		"Lead Weight: +15 Value when its pin falls, and its pin weighs 1.3 on the frame and the lane; never on an Anchor", failures)
	# The Rivet at 3, linked to 6 (PROX-1's link, as Spread's).
	var riveted := {"pin_mods": {3: "pin_mod.rivet"}, "pin_mod_links": {3: 6}}
	var open := [Scoring.report(1, [6, 9, 10], ALL), Scoring.report(2, [], [1, 2, 3, 4, 5, 7, 8])]
	var pulled := _resolve(catalogue, _loadout({}, riveted), open)
	_expect(pulled.ok and pulled.frame.rolls[1].get("riveted") == [3] and 3 not in pulled.frame.rolls[1].direct and pulled.pin_value == 40.0,
		"the Rivet: pin 6 fell, so its partner at 3 falls at the frame's end and scores (%s)" % str(pulled.get("pin_value", pulled.get("errors"))), failures)
	var both := _resolve(catalogue, _loadout({}, riveted), [Scoring.report(1, [3, 6], ALL), Scoring.report(2, [], [1, 2, 4, 5, 7, 8, 9, 10])])
	_expect(both.ok and not both.frame.rolls.any(func(r): return r.has("riveted")) and items["pin_mod.rivet"].effects.is_empty(), "both down: nothing to pull, and no Value of its own", failures)
	var run = _inventory(catalogue, _all("pin.wood"))
	run.rack[3].mod = "pin_mod.rivet"
	_expect(run.reaches("pin_mod.rivet") and run.link_choices(3) == [1, 2, 5, 6] and run.link_mod(3, 6).is_empty() and run.loadout().get("pin_mod_links", {}) == {3: 6},
		"it is fitted to a neighbour you choose, through the run's link", failures)
	# Heat Sinks at 3, 5, 6 and 9: the ball takes 3, whose blast fells 2 and 5; 5 topples 9
	# (the blast's pin, so its lineage, W20-6); 3 topples 6 (no blast's).
	var spark := {"kind": "contact", "source_position": 3, "moved": [2, 5]}
	var blasted := C43._report(1, [[3, "ball"], [2, "blast", 3, 1], [5, "blast", 3, 1], [9, "pin", 5, 1], [6, "pin", 3]], ALL, [spark])
	var rest := Scoring.report(2, [], [1, 4, 7, 8, 10])
	var sinks := {"pin_mods": {3: "pin_mod.heat_sink", 5: "pin_mod.heat_sink", 6: "pin_mod.heat_sink", 9: "pin_mod.heat_sink"}}
	var paid := _resolve(catalogue, _loadout({}, sinks), [blasted, rest])
	var by_sink := func(spot: int) -> float:
		return _events(paid, "pin:%d" % spot).filter(func(e): return e.get("op", "") == "add_value").reduce(func(a, e): return a + float(e.amount), 0.0)
	_expect(paid.ok and by_sink.call(5) == 30.0 and by_sink.call(9) == 30.0 and by_sink.call(3) == 10.0 and by_sink.call(6) == 10.0,
		"Heat Sink: +20 on a pin the blast felled (5) or set falling (9); nothing on the ball's own (3) or one its pin toppled (6): %s" % str([by_sink.call(3), by_sink.call(5), by_sink.call(6), by_sink.call(9)]), failures)

static func _hairline(catalogue: Dictionary, failures: Array[String]) -> void:
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var cracks := 0
	var kept := 0
	for seed_value in range(1, 25):
		var run = _inventory(catalogue, _all("pin.wood"), seed_value)
		run.rack[4].mod = "pin_mod.hairline_crack"
		var mirror = _inventory(catalogue, _all("pin.wood"), seed_value)
		var draw: int = mirror._draw_effect(100)
		var built := Builder.build(run.loadout(), catalogue, strike)
		var result := Rules.resolve(built.frame)
		run.apply_frame(result, built.frame)
		var cracked: bool = String(run.rack[4].mod).is_empty()
		if seed_value == 1:
			_expect(result.ok and result.pin_value == 40.0 + 100.0 + 25.0, "Hairline Crack: +25 Value when its pin falls (%s)" % str(result.get("pin_value")), failures)
		_expect(run.effects_state == mirror.effects_state and cracked == (draw < 33) and run.rack[4].item_id == "pin.wood",
			"seed %d: one draw (%d); under 33 cracks the pin into Wood and loses the modification" % [seed_value, draw], failures)
		cracks += 1 if cracked else 0
		kept += 0 if cracked else 1
	_expect(cracks > 0 and kept > cracks, "about one fall in three cracks it (%d of 24)" % cracks, failures)
	var standing = _inventory(catalogue, _all("pin.wood"))
	standing.rack[4].mod = "pin_mod.hairline_crack"
	var still := int(standing.effects_state)
	var missed := Builder.build(standing.loadout(), catalogue, [Scoring.report(1, [1, 2, 3], ALL), Scoring.report(2, [5, 6], [4, 5, 6, 7, 8, 9, 10])])
	standing.apply_frame(Rules.resolve(missed.frame), missed.frame)
	_expect(standing.effects_state == still and standing.rack[4].mod == "pin_mod.hairline_crack", "standing, it never draws", failures)

static func _charms(catalogue: Dictionary, failures: Array[String]) -> void:
	var spark := {"kind": "contact", "source_position": 3, "moved": [2, 5, 6]}
	var blasted := C43._report(1, [[3, "ball"], [2, "blast", 3, 1], [5, "blast", 3, 1], [8, "pin", 5, 1], [9, "pin", 3]], ALL, [spark])
	var rest := Scoring.report(2, [], [1, 4, 6, 7, 10])
	var radius := _resolve(catalogue, _loadout({}, {}, ["charm.blast_radius"]), [blasted, rest])
	var quiet := _resolve(catalogue, _loadout({}, {}, ["charm.blast_radius"]), [Scoring.report(1, [3, 2, 5, 8, 9], ALL), rest])
	_expect(radius.ok and radius.pin_value == 50.0 + 90.0 and quiet.ok and quiet.pin_value == 50.0,
		"Blast Radius: +30 for each of the three pins the blast knocked down (8 through its pin); nothing without a blast (%s, %s)" % [str(radius.get("pin_value")), str(quiet.get("pin_value"))], failures)
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var base := _resolve(catalogue, _loadout(), strike)
	var heavy := _resolve(catalogue, _loadout({8: "pin.oak"}, {"pin_mods": {2: "pin_mod.lead_weight"}}, ["charm.dead_weight"]), strike)
	var plain := _resolve(catalogue, _loadout({}, {}, ["charm.dead_weight"]), strike)
	var built := Builder.build(_loadout({}, {}, ["charm.dead_weight"]), catalogue, strike)
	for i in 3: built.frame.pins[i]["mass"] = 0.8
	var light := Rules.resolve(built.frame)
	_expect(heavy.ok and heavy.mult == base.mult + 4.0 and plain.ok and plain.mult == base.mult and light.ok and light.mult == base.mult - 3.0,
		"Dead Weight: +2 Mult for each heavy pin (an Oak Pin, a Lead Weight), nothing for Wood, −1 for each light one (%s, %s, %s)" % [str(heavy.get("mult")), str(plain.get("mult")), str(light.get("mult"))], failures)
	var own := [C42._caused(1, [[1, "ball"], [3, "ball"]], ALL), C42._caused(2, [[2, "ball"], [5, "ball"]], [2, 4, 5, 6, 7, 8, 9, 10])]
	var toppled := [C42._caused(1, [[1, "ball"], [3, "ball"], [6, "pin", 3]], ALL), C42._caused(2, [[2, "ball"]], [2, 4, 5, 7, 8, 9, 10])]
	var clean := _resolve(catalogue, _loadout({}, {}, ["charm.clean_hit"]), own)
	var none := _resolve(catalogue, _loadout(), own)
	var spoiled := _resolve(catalogue, _loadout({}, {}, ["charm.clean_hit"]), toppled)
	_expect(clean.ok and clean.mult == none.mult + 3.0 and spoiled.ok and spoiled.mult == _resolve(catalogue, _loadout(), toppled).mult,
		"Clean Hit: +3 Mult when every pin down fell to the ball itself; nothing once a pin topples another", failures)

static func _safety_valve(catalogue: Dictionary, failures: Array[String]) -> void:
	var weak := [Scoring.report(1, [1, 2], ALL), Scoring.report(2, [3], [3, 4, 5, 6, 7, 8, 9, 10])]
	var target := {"match_target": 400}
	var floored := _resolve(catalogue, _loadout({}, {}, ["charm.safety_valve"]), weak, {}, target)
	_expect(floored.ok and floored.score == 200 and floored.floored and RivalRules.bank(["boss_rule.pressure_gauge"], floored).score == 200,
		"the Safety Valve: a frame banking 30 of a 400 target banks half, 200, which Pressure Gauge passes (%s)" % str(floored.get("score", floored.get("errors"))), failures)
	var used := _resolve(catalogue, _loadout({}, {}, ["charm.safety_valve"]), weak, {}, {"match_target": 400, "floor_used": true})
	_expect(used.ok and used.score == 30 and not used.has("floored"), "once a match: a used floor raises nothing", failures)
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var base := _resolve(catalogue, _loadout(), strike, {}, target)
	var valve := _resolve(catalogue, _loadout({}, {}, ["charm.safety_valve"]), strike, {}, target)
	_expect(valve.ok and valve.mult == base.mult - 1.0 and not valve.has("floored"), "on every other frame it costs 1 Mult", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"ball.spark": "Bursts the pins around the first pin it hits",
		"ball.wrecking": "+20 Value per pin the ball knocks down itself · Pins other pins topple on its roll score half of their Value · Hook ×0.5 · Mass ×1.6",
		"ball_mod.lead_core": "Hook ×0.85 · Mass ×1.2",
		"ball_mod.hot_iron": "+4 Mult per roll in a row with it (not overheated) · Roll 4 in a row with it overheats, and the count starts again",
		"ball_mod.flux_coat": "Hook ×0.8 · Its ball hops the Rolling Mill's grooves, whatever its spin · Its ball rolls over the Slag Heap's lumps",
		"ball_mod.shrapnel_coat": "−1 Mult (stayed on the lane), never below 1 · When its ball drops into a gutter, it bursts at the gutter's edge beside the nearest pins",
		"pin_mod.lead_weight": "+15 Value when down · Mass ×1.3",
		"pin_mod.rivet": "Riveted to a neighbour you choose: When either falls, the other falls at the frame's end",
		"pin_mod.hairline_crack": "+25 Value when down · When down, a 33% chance to crack into Wood and lose its modification",
		"pin_mod.heat_sink": "+20 Value when down (knocked down by a blast)",
		"charm.blast_radius": "+30 Value per pin a blast knocks down",
		"charm.dead_weight": "+2 Mult per pin heavier than Wood on the rack · −1 Mult per pin lighter than Wood on the rack, never below 1",
		"charm.clean_hit": "+3 Mult (every pin fell to the ball itself)",
		"charm.safety_valve": "Once a match, a frame that would bank under half of the target banks half · −1 Mult, never below 1",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(text == texts[id], "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	# G2 (Wave 19): each face names the item's signature effect, not only its first.
	var faces := {"ball.spark": ["Bursts on impact", "First pin it hits"], "ball.wrecking": ["+20 Value", "Per pin it hits"], "ball_mod.lead_core": ["Hook ×0.85", "Mass ×1.2"],
		"ball_mod.hot_iron": ["+4 Mult", "Per roll in a row"], "ball_mod.flux_coat": ["Rides the steel", "Grooves and slag"], "ball_mod.shrapnel_coat": ["Gutter blast", "When it drops in"],
		"pin_mod.lead_weight": ["+15 Value", "Mass ×1.3"], "pin_mod.rivet": ["Riveted pair", "One falls, both fall"], "pin_mod.hairline_crack": ["+25 Value", "Cracks 1 in 3"],
		"pin_mod.heat_sink": ["+20 Value", "Felled by a blast"], "charm.blast_radius": ["+30 Value", "Per pin blasted"], "charm.dead_weight": ["+2 Mult", "Per heavy pin"],
		"charm.clean_hit": ["+3 Mult", "Ball's own hits only"], "charm.safety_valve": ["Saves a frame", "Once a match"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s / %s: %s" % [id, faces[id][0], faces[id][1], str(face)], failures)
	for id in IDS:
		_expect(String(items[id].downside).length() >= 20 and String(items[id].downside)[0] == String(items[id].downside)[0].to_upper(), "%s names its tradeoff" % id, failures)
