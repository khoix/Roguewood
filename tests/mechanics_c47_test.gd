extends RefCounted
## E18-C47 (DC-FO4, W20-10, batch E17-D39 and E17-D01's Fuse Pin): Foundry's three
## mastery goals (owner, 2026-12-18), the metrics they count and the nine items they
## unlock, each scored through the real FrameBuilder and resolver:
## - metrics: heavy_strikes (a strike whose first roll's ball was heavier than standard),
##   blast_pins (the pins blasts knocked down, as FrameBuilder counts them) and
##   pressure_frames (a frame banking at least half the match target while Pressure Gauge
##   is in force, after any tactic);
## - Heavy Hitter (15 heavy strikes across the Career): the Cannonball, Momentum and
##   Heavy Duty;
## - Demolition (30 pins knocked down by blasts across the Career): the Fuse Pin, Chain
##   Reaction and Powder Room;
## - Under Pressure (three such frames in one run; G16: a Foundry run plays six frames
##   under Pressure Gauge): Redline, Pressure Cooker and Overtime Shift.
## Two rules are new: op `lose_value` (Momentum's −20 Value for each tenth of mass below
## standard, never below 0) and the run's blast store (Powder Room: context and per
## `powder`; RunInventory.powder, saved with the run). Each item carries the primitive
## W20-5 or W20-6 tested on its fixture. The items stay out of every League but Foundry's
## own sets and fixtures (ContentSet.PENDING), and the goals out of the Career graph,
## until Foundry goes live (W20-12).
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
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const C42 = preload("res://tests/mechanics_c42_test.gd")
const C43 = preload("res://tests/mechanics_c43_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["ball.cannonball", "charm.momentum", "charm.heavy_duty", "pin.fuse", "charm.chain_reaction", "charm.powder_room", "charm.redline", "charm.pressure_cooker", "charm.overtime_shift"]
const GAUGE := "boss_rule.pressure_gauge"
## Each goal: its metric, threshold, scope and the three items it unlocks (owner, 2026-12-18).
const GOALS := {"mastery.heavy_hitter": ["heavy_strikes", 15, "career", ["ball.cannonball", "charm.momentum", "charm.heavy_duty"]],
	"mastery.demolition": ["blast_pins", 30, "career", ["pin.fuse", "charm.chain_reaction", "charm.powder_room"]],
	"mastery.under_pressure": ["pressure_frames", 3, "attempt", ["charm.redline", "charm.pressure_cooker", "charm.overtime_shift"]]}
## Each item and the W20-5 (C42) or W20-6 (C43) fixture it carries over.
const TWINS := {"ball.cannonball": "ball.test_cannonball", "pin.fuse": "pin.test_fuse", "charm.momentum": "charm.test_momentum", "charm.heavy_duty": "charm.test_heavy_duty",
	"charm.chain_reaction": "charm.test_chain", "charm.powder_room": "charm.test_powder", "charm.redline": "charm.test_redline", "charm.pressure_cooker": "charm.test_pressure_cooker",
	"charm.overtime_shift": "charm.test_overtime"}

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("foundry_c47")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 0.0 and items[id].unlock.kind == "initial"),
		"the nine are in the mastery fixture's catalogue (J03C47), implemented, initial, not yet offered: %s" % str(content.errors), failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_batches(failures)
	_twins(items, failures)
	_metrics(catalogue, failures)
	_goals(failures)
	_cannonball(catalogue, items, failures)
	_momentum(catalogue, failures)
	_heavy_duty(catalogue, failures)
	_blast_items(catalogue, items, failures)
	_powder(catalogue, failures)
	_bank_charms(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the nine validates", failures)
	_refusals(catalogue, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c47: " + label)

static func _loadout(pins: Dictionary = {}, extra: Dictionary = {}, charms: Array = []) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	var out := {"pins": rack, "charms": charms}
	out.merge(extra, true)
	return out

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, {}, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

## A report thrown with `ball`, its log's mass `mass` (as LaneWorld writes it off standard).
static func _thrown(roll_index: int, entries: Array, racked: Array, ball: String, mass: float = 1.0) -> Dictionary:
	var report := C42._caused(roll_index, entries, racked, ball)
	if absf(mass - 1.0) > 1e-9:
		report.knockdown_log["mass"] = mass
	return report

## Every pin down to the ball itself, in rack order.
static func _own(fallen: Array) -> Array:
	return fallen.map(func(p): return [p, "ball"])

## A strike roll whose log has `n` blasts (each a pin bursting as it fell), and the pins
## those blasts knocked down (`felled`, each by the first blast).
static func _blasting(n: int, felled: Array = []) -> Dictionary:
	var entries: Array = []
	for p in ALL:
		entries.append([p, "blast", 1, 1] if p in felled else [p, "ball"])
	var blasts: Array = []
	for i in n:
		blasts.append({"kind": "fall", "source_position": i + 1, "moved": [((i + 1) % 10) + 1]})
	return C43._report(1, entries, ALL, blasts)

static func _sum(result: Dictionary, op: String, phase: String = "charm") -> float:
	return float(result.get("events", []).filter(func(e): return e.get("op", "") == op and e.get("phase", "") == phase).reduce(func(a, e): return a + float(e.amount), 0.0))

## Numbers as JSON reads them (a fixture's 10 and the catalogue's 10.0 are one amount).
static func _plain(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))

## W20-12: Foundry goes live. Until then only its own sets and fixtures hold them.
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(not IDS.any(func(id): return id in ids), "%s leaves the nine out" % set_id, failures)
	for set_id in ["foundry_c41", "foundry_c44", "foundry_c45", "foundry_c46", "foundry_c47"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "Foundry's fixture %s keeps them" % set_id, failures)
	var pending: Array = ContentSet.PENDING.get("league.foundry", [])
	_expect(IDS.all(func(id): return id in pending) and ContentSet.PENDING.size() == 1, "ContentSet.PENDING lists the nine for Foundry, and no other League's", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and not graph.catalogue.items.any(func(i): return i.id in IDS), "the production Career graph leaves them out", failures)
	_expect(not graph.get("objectives", []).any(func(o): return String(o.id) in GOALS), "and the three goals: W20-12 binds them", failures)

## E17-D39 lands the eight new ones with the goals; E17-D01 the Fuse Pin, its last definition.
static func _batches(failures: Array[String]) -> void:
	var by_name := {}
	for batch in Authored.load_all():
		by_name[batch.data.batch] = batch.data
	var d39: Dictionary = by_name.get("E17-D39", {})
	var new_ids: Array = IDS.filter(func(id): return id != "pin.fuse")
	new_ids.sort()
	var landed: Array = d39.get("landed", []).map(func(l): return l.id)
	landed.sort()
	_expect(d39.get("definitions", [null]).is_empty() and landed == new_ids and d39.landed.all(func(l): return l.landed_in == "E18-C47"),
		"batch E17-D39 lands the eight new items in E18-C47 (%s)" % str(landed), failures)
	_expect(d39.get("mastery_goals", []).map(func(g): return g.id) == GOALS.keys(), "and carries the three goals", failures)
	var d01: Dictionary = by_name.get("E17-D01", {})
	_expect(d01.get("landed", []).any(func(l): return l.id == "pin.fuse" and l.landed_in == "E18-C47") and d01.get("definitions", [null]).is_empty(),
		"E17-D01 lists the Fuse Pin landed by E18-C47, its last definition", failures)

## Each item carries the primitive W20-5 or W20-6 tested on its fixture; three add to it.
static func _twins(items: Dictionary, failures: Array[String]) -> void:
	var fixtures := {}
	for item in C42._catalogue_with_fixtures().items + C43._catalogue_with_fixtures().items:
		fixtures[item.id] = item
	for id in TWINS:
		var real: Dictionary = items[id]
		var twin: Dictionary = fixtures[TWINS[id]]
		var effects: Array = _plain(twin.effects)
		var physics: Variant = _plain(twin.get("physics"))
		match id:
			"charm.momentum": # its downside: −20 per tenth below standard
				effects.append(_plain(C43._effect("lose_value", 20, "charm", {"per": "mass_below"})))
			"ball.cannonball": # no hook at all
				physics["spin_response"] = 0.0
			"charm.powder_room": # the run's store, not the frame's blasts
				effects[0]["per"] = "powder"
		_expect(_plain(real.effects) == effects and _plain(real.get("physics")) == physics, "%s carries %s's rules (%s)" % [id, TWINS[id], str(real.effects)], failures)

## frame_stats counts what ThrowLab passes it, and the metrics are the Career's.
static func _metrics(catalogue: Dictionary, failures: Array[String]) -> void:
	for metric in ["heavy_strikes", "blast_pins", "pressure_frames"]:
		_expect(UnlockGraph.METRICS.get(metric, []) == ["career", "attempt"] and metric in CareerProfile.COUNTED, "%s is a Career metric, counted for the Career or a run" % metric, failures)
	var wood := {}
	for p in ALL: wood[p] = "pin.wood"
	var flat := func(_s): return false
	var stats := func(category: String, reports: Array, rack: Dictionary = {}) -> Dictionary:
		return CareerProfile.frame_stats(category, reports, wood, flat, "", rack)
	var heavy := [_thrown(1, _own(ALL), ALL, "ball.cannonball", 2.0)]
	_expect(int(stats.call("strike", heavy).heavy_strikes) == 1, "heavy_strikes: a Cannonball's strike counts", failures)
	_expect(int(stats.call("strike", [_thrown(1, _own(ALL), ALL, "ball.house")]).heavy_strikes) == 0 and int(stats.call("strike", [_thrown(1, _own(ALL), ALL, "ball.gold", 0.85)]).heavy_strikes) == 0,
		"a standard or light ball's strike does not", failures)
	var spare := [_thrown(1, _own([1, 2, 3]), ALL, "ball.cannonball", 2.0), _thrown(2, _own([4, 5, 6, 7, 8, 9, 10]), [4, 5, 6, 7, 8, 9, 10], "ball.cannonball", 2.0)]
	_expect(int(stats.call("spare", spare).heavy_strikes) == 0, "nor a heavy ball's spare", failures)
	var late := [_thrown(1, _own([1, 2, 3]), ALL, "ball.house"), _thrown(2, _own([4, 5, 6, 7, 8, 9, 10]), [4, 5, 6, 7, 8, 9, 10], "ball.cannonball", 2.0)]
	_expect(int(stats.call("spare", late).heavy_strikes) == 0, "nor a heavy ball on roll 2", failures)
	var tenths := [_thrown(1, _own(ALL), ALL, "ball.house", 1.0 + 1e-7)]
	_expect(int(stats.call("strike", tenths).heavy_strikes) == 0, "a mass a hair off standard is standard", failures)
	# blast_pins: the fallen pins whose knockdown names a blast, as FrameBuilder counts them.
	var spark := {"kind": "contact", "source_position": 3, "moved": [2, 5, 6]}
	var roll1 := C43._report(1, [[3, "ball"], [2, "blast", 3, 1], [5, "blast", 3, 1], [8, "pin", 5, 1], [9, "pin", 3]], ALL, [spark])
	var roll2 := C43._report(2, [[4, "ball"], [7, "blast", 4, 1]], [1, 4, 6, 7, 10], [{"kind": "fall", "source_position": 4, "moved": [7]}])
	var counted := int(stats.call("open", [roll1, roll2]).blast_pins)
	var built := Builder.build(_loadout(), catalogue, [roll1, roll2])
	var by_builder: int = built.frame.rolls.reduce(func(a, r): return a + Array(r.get("blasted", [])).size(), 0) if built.ok else -1
	_expect(counted == 4 and counted == by_builder, "blast_pins: 2, 5 and 8 (through 5) on roll 1, 7 on roll 2; 9 another pin's (%d, FrameBuilder %d)" % [counted, by_builder], failures)
	var stood := roll1.duplicate(true)
	stood.roll_result.fallen_positions = [3, 2, 9]
	_expect(int(stats.call("open", [stood]).blast_pins) == 1, "a pin the result does not count is not counted", failures)
	_expect(int(stats.call("strike", heavy).blast_pins) == 0, "no blast, none", failures)
	# pressure_frames: half the match target or more, under Pressure Gauge.
	var at := func(rack: Dictionary) -> int: return int(stats.call("open", [_thrown(1, _own([1]), ALL, "ball.house")], rack).pressure_frames)
	_expect(at.call({"pressure": true, "banked": 1200, "target": 2400}) == 1 and at.call({"pressure": true, "banked": 1201, "target": 2401}) == 1 and at.call({"pressure": true, "banked": 1199, "target": 2400}) == 0,
		"pressure_frames: a frame banking half the target (rounded up) counts; one under does not", failures)
	_expect(at.call({"pressure": false, "banked": 2000, "target": 2400}) == 0 and at.call({"pressure": true, "banked": 2000, "target": 0}) == 0 and at.call({}) == 0,
		"not without Pressure Gauge (or Blowdown's frame), nor without a target", failures)

static func _goals(failures: Array[String]) -> void:
	var batch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/batches/E17-D39.json"))
	var goals: Array = batch.get("mastery_goals", [])
	var by_id := {}
	var names := {}
	for item in Contracts.read_json("res://content/catalogue.json").items:
		names[item.id] = item.name
	for g in goals:
		by_id[g.id] = g
		var shape: Array = GOALS.get(g.id, [])
		_expect(not shape.is_empty() and g.metric == shape[0] and int(g.threshold) == shape[1] and g.scope == shape[2] and g.scope in UnlockGraph.METRICS.get(g.metric, [])
			and g.gates == ["gate.mastery_" + String(g.id).trim_prefix("mastery.")] and g.prerequisites.is_empty(),
			"%s counts %s, %d (%s), and opens its own gate" % [g.id, str(g.get("metric")), int(g.get("threshold", 0)), str(g.get("scope"))], failures)
		if not shape.is_empty():
			_expect(shape[3].all(func(id): return String(g.reward).contains(names[id])) and String(g.text)[0] == String(g.text)[0].to_upper(),
				"%s's reward names the three it unlocks: %s" % [g.id, g.reward], failures)
	if by_id.size() != 3:
		_expect(false, "the batch carries three goals", failures)
		return
	var at := func(practice: bool = false) -> Dictionary:
		return {"league": "league.foundry", "practice": practice, "division": 2, "total": 0, "frame_score": 0}
	# Heavy Hitter: heavy strikes add up across runs.
	var career: Dictionary = CareerProfile.fresh()
	var hitter: Dictionary = by_id["mastery.heavy_hitter"]
	for frame in range(1, 15):
		_expect(CareerProfile.bank_frame(career, 1, frame, {"strikes": 1, "heavy_strikes": 1}, at.call(), [hitter]).completed.is_empty(), "fourteen heavy strikes: not yet (frame %d)" % frame, failures)
	var done: Array = CareerProfile.bank_frame(career, 2, 1, {"strikes": 1, "heavy_strikes": 1}, at.call(), [hitter]).completed
	_expect(not done.is_empty() and "gate.mastery_heavy_hitter" in career.unlocked, "the fifteenth, in the next run: Heavy Hitter complete, its gate open", failures)
	# Demolition: blast pins add up across runs; practice never counts.
	career = CareerProfile.fresh()
	var demolition: Dictionary = by_id["mastery.demolition"]
	for frame in range(1, 6):
		CareerProfile.bank_frame(career, 1, frame, {"blast_pins": 8}, at.call(true), [demolition])
	_expect(not career.mastery.has(demolition.id) and int(career.totals.get("blast_pins", 0)) == 0, "practice frames never count", failures)
	CareerProfile.bank_frame(career, 2, 1, {"blast_pins": 29}, at.call(), [demolition])
	_expect(not career.mastery.has(demolition.id), "29 pins: not yet", failures)
	done = CareerProfile.bank_frame(career, 3, 1, {"blast_pins": 1}, at.call(), [demolition]).completed
	_expect(not done.is_empty() and "gate.mastery_demolition" in career.unlocked, "the thirtieth, in a later run, completes it", failures)
	# Under Pressure: three such frames in the same run.
	career = CareerProfile.fresh()
	var pressure: Dictionary = by_id["mastery.under_pressure"]
	for frame in [1, 2]:
		CareerProfile.bank_frame(career, 1, frame, {"pressure_frames": 1}, at.call(), [pressure])
	CareerProfile.bank_frame(career, 1, 3, {}, at.call(), [pressure])
	_expect(not career.mastery.has(pressure.id), "two in a run and a frame without: not yet", failures)
	for frame in [1, 2, 3]:
		done = CareerProfile.bank_frame(career, 2, frame, {"pressure_frames": 1}, at.call(), [pressure]).completed
		_expect(done.is_empty() == (frame < 3), "a new run starts again: complete on its third (frame %d)" % frame, failures)
	_expect("gate.mastery_under_pressure" in career.unlocked, "and opens its gate", failures)

static func _cannonball(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var cannon: Dictionary = items["ball.cannonball"]
	var profile: Dictionary = ItemPhysics.ball(cannon)
	_expect(is_equal_approx(float(profile.mass_scale), 2.0) and float(profile.spin_response) == 0.0 and is_equal_approx(float(profile.speed_scale), 0.85),
		"the Cannonball weighs two House Balls, never hooks and rolls at 0.85 of the speed (%s)" % str(profile), failures)
	_expect(cannon.rarity == "rare" and int(cannon.purchase_price) == 8 and int(cannon.earliest_division) == 2 and int(cannon.limits.max_owned) == 2 and cannon.limits.exhaustion == "cycle",
		"rare, $8, from Division 2, two at most, a card that cycles", failures)
	var house := _resolve(catalogue, _loadout(), [_thrown(1, _own(ALL), ALL, "ball.house")])
	var strike := _resolve(catalogue, _loadout(), [_thrown(1, _own(ALL), ALL, "ball.cannonball", 2.0)])
	_expect(house.ok and strike.ok and strike.mult == house.mult * 1.5 and strike.pin_value == house.pin_value and float(strike.frame.rolls[0].mass) == 2.0,
		"its strike: ×1.5 Mult, and the frame knows its roll weighed 2.0 (%s against %s)" % [str(strike.get("mult", strike.get("errors"))), str(house.get("mult"))], failures)
	var spare := _resolve(catalogue, _loadout(), [_thrown(1, _own([1, 2]), ALL, "ball.cannonball", 2.0), _thrown(2, _own([3, 4, 5, 6, 7, 8, 9, 10]), [3, 4, 5, 6, 7, 8, 9, 10], "ball.cannonball", 2.0)])
	var plain := _resolve(catalogue, _loadout(), [_thrown(1, _own([1, 2]), ALL, "ball.house"), _thrown(2, _own([3, 4, 5, 6, 7, 8, 9, 10]), [3, 4, 5, 6, 7, 8, 9, 10], "ball.house")])
	_expect(spare.ok and plain.ok and spare.mult == plain.mult, "nothing on a spare", failures)

static func _momentum(catalogue: Dictionary, failures: Array[String]) -> void:
	var paid := func(mass: float, fallen: Array = ALL) -> Dictionary:
		var r := _resolve(catalogue, _loadout({}, {}, ["charm.momentum"]), [_thrown(1, _own(fallen), ALL, "ball.house", mass), _thrown(2, [], ALL.filter(func(p): return p not in fallen), "ball.house")] if fallen.size() < 10 else [_thrown(1, _own(fallen), ALL, "ball.house", mass)])
		var bare := _resolve(catalogue, _loadout(), [_thrown(1, _own(fallen), ALL, "ball.house", mass), _thrown(2, [], ALL.filter(func(p): return p not in fallen), "ball.house")] if fallen.size() < 10 else [_thrown(1, _own(fallen), ALL, "ball.house", mass)])
		if not (r.ok and bare.ok):
			return {"gain": -1.0, "value": -1.0, "lost": -1.0, "ok": false}
		return {"gain": float(r.pin_value) - float(bare.pin_value), "value": float(r.pin_value), "lost": _sum(r, "lose_value"), "ok": true}
	var at := {}
	for mass in [2.0, 1.3, 1.15, 1.0, 0.85, 0.8]:
		at[mass] = paid.call(mass)
	_expect(at.values().all(func(p): return p.ok) and at[2.0].gain == 400.0 and at[1.3].gain == 120.0 and at[1.15].gain == 40.0 and at[1.0].gain == 0.0,
		"Momentum: +40 for each whole tenth above standard (2.0: 400, 1.3: 120, 1.15: 40; standard nothing): %s" % str(at.values().map(func(p): return p.gain)), failures)
	_expect(at[0.85].gain == -20.0 and at[0.8].gain == -40.0 and at[0.85].lost == 20.0 and at[0.8].lost == 40.0 and at[1.3].lost == 0.0,
		"and −20 for each whole tenth below (0.85: −20, 0.8: −40): %s" % str([at[0.85].gain, at[0.8].gain]), failures)
	var light: Dictionary = paid.call(0.5, [1])
	_expect(light.ok and light.value == 0.0 and light.lost == 100.0, "never below 0: one Wood Pin's 10 less 100 leaves 0 (%s)" % str(light), failures)

static func _heavy_duty(catalogue: Dictionary, failures: Array[String]) -> void:
	# Oak Pins (1.3) at 1, 3 and 6: the Cannonball takes 1, 3 and 5 itself; 3 topples 6.
	var hits := [[1, "ball"], [3, "ball"], [5, "ball"], [6, "pin", 3], [2, "pin", 1]]
	var oaks := {1: "pin.oak", 3: "pin.oak", 6: "pin.oak"}
	var rest := ALL.filter(func(p): return p not in [1, 2, 3, 5, 6])
	var duty := func(ball: String, mass: float) -> float:
		var r := _resolve(catalogue, _loadout(oaks, {}, ["charm.heavy_duty"]), [_thrown(1, hits, ALL, ball, mass), _thrown(2, [], rest, "ball.house")])
		var bare := _resolve(catalogue, _loadout(oaks), [_thrown(1, hits, ALL, ball, mass), _thrown(2, [], rest, "ball.house")])
		return float(r.pin_value) - float(bare.pin_value) if r.ok and bare.ok else -1.0
	_expect(duty.call("ball.cannonball", 2.0) == 30.0 and duty.call("ball.house", 1.0) == 0.0 and duty.call("ball.gold", 0.85) == 0.0,
		"Heavy Duty: +15 for each Oak Pin the Cannonball took itself (1 and 3; 6 was toppled); nothing for a standard or light ball (%s %s %s)" % [duty.call("ball.cannonball", 2.0), duty.call("ball.house", 1.0), duty.call("ball.gold", 0.85)], failures)

static func _blast_items(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var fuse: Dictionary = items["pin.fuse"]
	_expect(ItemPhysics.pin(fuse).get("burst") == {"radius": 0.3, "impulse": 0.6} and fuse.rarity == "uncommon" and int(fuse.purchase_price) == 5 and fuse.completeness.artwork and ResourceLoader.exists(String(fuse.assets.card)),
		"the Fuse Pin bursts as it falls (0.3 m, 0.6 N·s) and keeps its E17-D01 rarity, price and art", failures)
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var wood := _resolve(catalogue, _loadout(), strike)
	var fused := _resolve(catalogue, _loadout({4: "pin.fuse", 7: "pin.fuse"}), strike)
	_expect(fused.ok and fused.pin_value == wood.pin_value and _plain(fused.frame.pins[3].effects) == _plain(fuse.effects), "and adds its +10 Value when it falls, as a Wood Pin does", failures)
	var chain: Dictionary = items["charm.chain_reaction"]
	_expect(_plain(ItemPhysics.charm_rules([chain])) == _plain({"chain_blast": {"radius": 0.35, "impulse": 0.9, "min": 3}}) and ItemPhysics.charm_rules([chain], true).is_empty() and chain.effects.is_empty(),
		"Chain Reaction brings its chain blast to the lane (once a frame) and scores nothing itself", failures)
	_expect(fuse.unlock.kind == "initial" and float(fuse.pool_weight) == 0.0 and fuse.id in ContentSet.PENDING["league.foundry"], "the Fuse Pin waits for Demolition (W20-12), out of every live pool", failures)

## Powder Room: the run's blast store (+1 a blast, at most 10; −1 on a frame without one).
static func _powder(catalogue: Dictionary, failures: Array[String]) -> void:
	_expect(Rules.powder_after(0, 3) == 3 and Rules.powder_after(8, 5) == 10 and Rules.powder_after(4, 0) == 3 and Rules.powder_after(0, 0) == 0 and Rules.POWDER_MAX == 10,
		"the store: +1 a blast, at most 10; a frame without one takes one away, never below 0", failures)
	var run = Inventory.create(catalogue, C42._all("pin.wood"), ["ball.hook"], 0)
	run.place("charm.powder_room", 0, "charm:new")
	var stores: Array = []
	var mults: Array = []
	var bare_mults: Array = []
	for blasts in [2, 0, 9, 3, 0, 0]:
		var reports := [_blasting(blasts, [2, 3] if blasts > 0 else [])] if blasts > 0 else [Scoring.report(1, ALL.duplicate(), ALL)]
		var built := Builder.build(run.loadout(), catalogue, reports)
		var result := Rules.resolve(built.frame)
		var bare := Rules.resolve(Builder.build(_loadout(), catalogue, reports).frame)
		mults.append(result.mult - bare.mult)
		bare_mults.append(bare.mult)
		run.apply_frame(result, built.frame)
		stores.append(run.powder)
	_expect(stores == [2, 1, 10, 10, 9, 8] and mults == [2.0, 1.0, 10.0, 10.0, 9.0, 8.0],
		"frames of 2, 0, 9, 3, 0 and 0 blasts: the store reads 2, 1, 10, 10, 9, 8, and each frame pays it, its own blasts counted (%s, %s)" % [str(stores), str(mults)], failures)
	# Both rolls' blasts count: two on roll 1, one on roll 2.
	var spare := [C43._report(1, [[1, "ball"], [2, "blast", 1, 1], [3, "blast", 1, 1]], ALL, [{"kind": "contact", "source_position": 1, "moved": [2, 3]}, {"kind": "fall", "source_position": 2, "moved": [4]}]),
		C43._report(2, [[5, "ball"], [4, "blast", 5, 1], [6, "ball"], [7, "ball"], [8, "ball"], [9, "ball"], [10, "ball"]], [4, 5, 6, 7, 8, 9, 10], [{"kind": "contact", "source_position": 5, "moved": [4]}])]
	var both := Builder.build(run.loadout(), catalogue, spare)
	var paid_both := Rules.resolve(both.frame)
	var held: int = run.powder
	run.apply_frame(paid_both, both.frame)
	_expect(both.ok and run.powder == mini(held + 3, 10) and paid_both.mult - Rules.resolve(Builder.build(_loadout(), catalogue, spare).frame).mult == float(run.powder),
		"a spare's blasts on both rolls count: %d and 3 blasts make %d" % [held, run.powder], failures)
	run.powder = 8
	var saved = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(saved.powder == 8 and saved.loadout().get("powder", 0) == 8 and int(Builder.build(saved.loadout(), catalogue, [Scoring.report(1, ALL.duplicate(), ALL)]).frame.context.get("powder", 0)) == 8,
		"the store survives a save and reaches the frame's context", failures)
	var unowned = Inventory.create(catalogue, C42._all("pin.wood"), ["ball.hook"], 0)
	var built := Builder.build(unowned.loadout(), catalogue, [_blasting(4, [2])])
	unowned.apply_frame(Rules.resolve(built.frame), built.frame)
	_expect(unowned.powder == 4, "the run keeps the store whether or not it holds Powder Room (one bought later finds it)", failures)
	var empty = Inventory.create(catalogue, C42._all("pin.wood"), ["ball.hook"], 0)
	_expect(not empty.loadout().has("powder") and not empty.to_dict().has("powder") and not Builder.build(empty.loadout(), catalogue, [Scoring.report(1, ALL.duplicate(), ALL)]).frame.context.has("powder"),
		"an empty store stays out of the loadout, the save and the frame (older saves read the same)", failures)
	var over: Dictionary = run.to_dict()
	over["powder"] = 14
	_expect(Inventory.from_dict(over, catalogue).powder == 10, "a save past the cap loads at the cap", failures)
	var frame: Dictionary = Builder.build(_loadout(), catalogue, [Scoring.report(1, ALL.duplicate(), ALL)]).frame
	for bad in [11, -1, 2.5, "3"]:
		var f: Dictionary = frame.duplicate(true)
		f.context["powder"] = bad
		_expect(not Rules.validate(f).is_empty(), "a frame refuses a store of %s" % str(bad), failures)
	frame.context["powder"] = 10
	_expect(Rules.validate(frame).is_empty(), "and keeps one of 10", failures)

static func _bank_charms(catalogue: Dictionary, failures: Array[String]) -> void:
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var mult := func(charm: String, context: Dictionary) -> float:
		var r := _resolve(catalogue, _loadout({}, {}, [charm]), strike, context)
		var bare := _resolve(catalogue, _loadout(), strike, context)
		return float(r.mult) / float(bare.mult) if r.ok and bare.ok else -1.0
	_expect(mult.call("charm.redline", {"match_banks": [1200], "match_target": 2400}) == 1.5 and mult.call("charm.redline", {"match_banks": [479], "match_target": 2400}) == 0.5
		and mult.call("charm.redline", {"match_banks": [480], "match_target": 2400}) == 1.0 and mult.call("charm.redline", {"match_target": 2400}) == 1.0,
		"Redline: ×1.5 after a frame banking half the target, ×0.5 after one under a fifth, nothing between or on a match's first frame", failures)
	var add := func(charm: String, context: Dictionary) -> float:
		var r := _resolve(catalogue, _loadout({}, {}, [charm]), strike, context)
		var bare := _resolve(catalogue, _loadout(), strike, context)
		return float(r.mult) - float(bare.mult) if r.ok and bare.ok else -99.0
	_expect(add.call("charm.pressure_cooker", {"match_banks": [500, 480, 600], "match_target": 2400}) == 3.0 and add.call("charm.pressure_cooker", {"match_banks": [500, 479], "match_target": 2400}) == 0.0,
		"Pressure Cooker: +1 for each frame in a row back from the last that banked a fifth or more", failures)
	_expect(add.call("charm.overtime_shift", {"match_kind": "boss"}) == 2.0 and add.call("charm.overtime_shift", {"match_kind": "opener"}) == -1.0 and add.call("charm.overtime_shift", {"match_kind": "feature"}) == -1.0
		and add.call("charm.overtime_shift", {"match_kind": "practice"}) == -1.0 and add.call("charm.overtime_shift", {"match_kind": "checkpoint"}) == 0.0,
		"Overtime Shift: +2 in a boss match, −1 in an opener, a feature or practice; an Endless Tour Checkpoint neither", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"ball.cannonball": "×1.50 Mult (strike) · No hook at all · Mass ×2.0 · Rolls slower (speed ×0.85)",
		"pin.fuse": "+10 Value when down · Bursts the pins beside it when it falls, once a frame",
		"charm.momentum": "+40 Value per 0.1× of the ball's mass above standard · −20 Value per 0.1× of the ball's mass below standard, never below 0",
		"charm.heavy_duty": "+15 Value per pin heavier than Wood a heavy ball knocks down itself",
		"charm.chain_reaction": "A blast that knocks down 3 or more pins sets off one more at the farthest of them, once a frame",
		"charm.powder_room": "+1 Mult per blast in the run's store, at most 10 · Each blast adds one to the store, and a frame without one takes one away",
		"charm.redline": "×1.50 Mult (last frame banked at least half of the target) · ×0.50 Mult (last frame banked under a fifth of the target)",
		"charm.pressure_cooker": "+1 Mult per frame in a row that banked at least a fifth of the target, at most 8",
		"charm.overtime_shift": "+2 Mult (in a boss match) · −1 Mult (in an opener or feature or practice match), never below 1",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(text == texts[id], "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	# G2 (Wave 19): each face names the item's signature effect, not only its first.
	var faces := {"ball.cannonball": ["×1.5 Mult strike", "Mass ×2 · No hook"], "pin.fuse": ["+10 Value", "Bursts as it falls"], "charm.momentum": ["+40 Value", "Per 0.1× mass"],
		"charm.heavy_duty": ["+15 Value", "Heavy ball, heavy pin"], "charm.chain_reaction": ["Chain blast", "When 3 pins blast"], "charm.powder_room": ["+1 Mult", "Per blast stored"],
		"charm.redline": ["×1.5 Mult", "After a big frame"], "charm.pressure_cooker": ["+1 Mult", "Per steady frame"], "charm.overtime_shift": ["+2 Mult", "In a boss match"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s / %s: %s" % [id, faces[id][0], faces[id][1], str(face)], failures)
	for id in IDS:
		_expect(String(items[id].downside).length() >= 20 and String(items[id].downside)[0] == String(items[id].downside)[0].to_upper(), "%s names its tradeoff" % id, failures)
	var steps := ScoreLog.steps(_resolve(Contracts.read_json("res://content/catalogue.json"), _loadout({}, {}, ["charm.momentum"]), [_thrown(1, _own(ALL), ALL, "ball.gold", 0.85)]),
		Builder.build(_loadout({}, {}, ["charm.momentum"]), Contracts.read_json("res://content/catalogue.json"), [_thrown(1, _own(ALL), ALL, "ball.gold", 0.85)]).frame, {"charm.momentum": "Momentum"})
	_expect(steps.any(func(s): return String(s.text) == "Charm 1 Momentum −20 Value (never below 0) (1 × −20 per 0.1× of the ball's mass below standard)"), "the log reads Momentum's loss: %s" % str(steps.map(func(s): return s.text)), failures)

## The catalogue contract keeps a Value loss on a Charm, and positive.
static func _refusals(catalogue: Dictionary, failures: Array[String]) -> void:
	var find := func(c: Dictionary, id: String) -> Dictionary: return c.items.filter(func(i): return i.id == id)[0]
	var wrong := {
		"a Value loss on a pin": func(c): find.call(c, "pin.fuse").effects.append({"op": "lose_value", "amount": 5, "trigger": "fallen", "scope": "frame"}),
		"a Value loss on a ball": func(c): find.call(c, "ball.cannonball").effects.append({"op": "lose_value", "amount": 5, "trigger": "ball", "scope": "frame"}),
		"a Value loss of nothing": func(c): find.call(c, "charm.momentum").effects[1].amount = 0,
		"a Value loss below nothing": func(c): find.call(c, "charm.momentum").effects[1].amount = -20,
		"a store counted per powder with a suffix": func(c): find.call(c, "charm.powder_room").effects[0].per = "powder:2",
	}
	for label in wrong:
		var c: Dictionary = catalogue.duplicate(true)
		wrong[label].call(c)
		_expect(not Contracts.validate("catalogue", c).is_empty(), "the catalogue contract refuses " + label, failures)
