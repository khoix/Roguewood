extends RefCounted
## E18-C23 (DC-S1, batch E17-D18): Salvage's unlock spine, six items on E18-C21's and
## E18-C22's rule pieces, each scored through the real FrameBuilder and resolver:
## - Chain Pin: +6 Value, +5 per fallen neighbour;
## - Polished Pin (Grimewell's reward): +12 Value that Dull Pins cannot halve;
## - Copper Coating (Miser Moll's): $1 when its pin falls; +25 Value under Frugal House;
## - Rebuilt Ball (Scrapjack's): +2 Mult per modification its card has carried;
## - Title Weld (the Salvage title's): +4 Mult that Rust cannot switch off;
## - Carbon Copy (the champion's): a full copy of the Charm to its right; one owned.
## And they stay out of House and Neon (ContentSet.PENDING) until Salvage is live.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["pin.chain", "pin.polished", "pin_mod.copper_coating", "ball.rebuilt", "ball_mod.title_weld", "charm.carbon_copy"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("salvage_c20")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0),
		"the six are in the Salvage fixture's catalogue, implemented, and offered (E22-L03)", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_chain(catalogue, failures)
	_polished(catalogue, failures)
	_coating(catalogue, failures)
	_rebuilt(catalogue, failures)
	_weld(catalogue, items, failures)
	_copy(catalogue, items, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c23: " + label)

## A wood rack (ten Wood pins), with `pins` replacing some positions.
static func _loadout(pins: Dictionary = {}, charms: Array = [], pin_mods: Dictionary = {}) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	return {"pins": rack, "charms": charms, "pin_mods": pin_mods}

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, extras: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, extras, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

static func _strike() -> Array:
	return [Scoring.report(1, ALL, ALL)]

static func _with_ball(reports: Array, ball_id: String) -> Array:
	for r in reports:
		r.launch.ball_id = ball_id
		r.roll_result.ball_id = ball_id
		r.knockdown_log.ball_id = ball_id
	return reports

## E22-L03: Salvage is live, and its items are shared once unlocked (owner, 2026-11-30).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all six are in its catalogue" % set_id, failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)
	var gates := {"pin.polished": "gate.grimewell_cleared", "ball.rebuilt": "gate.scrapjack_cleared", "ball_mod.title_weld": "gate.salvage_champion", "charm.carbon_copy": "gate.salvage_champion_cleared"}
	for id in gates:
		var item: Dictionary = graph.catalogue.items.filter(func(i): return i.id == id).front() if graph.catalogue.items.any(func(i): return i.id == id) else {}
		_expect(item.get("unlock", {}).get("prerequisites", []) == [gates[id]], "%s waits for %s" % [id, gates[id]], failures)

static func _chain(catalogue: Dictionary, failures: Array[String]) -> void:
	var wood: int = _resolve(catalogue, _loadout(), _strike()).score
	var r := _resolve(catalogue, _loadout({5: "pin.chain"}), _strike())
	# A strike: Chain at 5 gives 6 + 5 × 6 neighbours = 36 Value in place of Wood's 10.
	_expect(r.ok and r.score == wood + (36 - 10) * 4, "Chain Pin at 5 on a strike: +6 and +5 for each of six neighbours (%s)" % str(r.get("score", r.get("errors"))), failures)
	var open := [Scoring.report(1, [1, 2, 5], ALL), Scoring.report(2, [], [3, 4, 6, 7, 8, 9, 10])]
	r = _resolve(catalogue, _loadout({5: "pin.chain"}), open)
	_expect(r.ok and r.pin_value == 10.0 + 10.0 + 6.0 + 5.0, "with only 2 beside it down, +6 and +5 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)

static func _polished(catalogue: Dictionary, failures: Array[String]) -> void:
	var dull := {"pin_value_scale": 0.5, "rival_rules": ["boss_rule.dull_pins"]}
	var r := _resolve(catalogue, _loadout({1: "pin.polished"}), _strike(), {}, dull)
	_expect(r.ok and r.pin_value == 40.0 + 12.0 + 9 * 5.0, "under Dull Pins the Polished Pin keeps its 12; the Wood pins add 5 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({1: "pin.polished"}), _strike())
	_expect(r.ok and r.pin_value == 40.0 + 12.0 + 90.0, "elsewhere it adds 12", failures)

static func _coating(catalogue: Dictionary, failures: Array[String]) -> void:
	var r := _resolve(catalogue, _loadout({}, [], {3: "pin_mod.copper_coating"}), _strike())
	var paid: Array = r.future_effects.filter(func(e): return e.op == "payout") if r.ok else []
	_expect(r.ok and paid.size() == 1 and int(paid[0].amount) == 1 and r.pin_value == 140.0, "with no Frugal House it pays $1 when its pin falls", failures)
	var frugal := {"rival_rules": ["boss_rule.frugal_house"]}
	r = _resolve(catalogue, _loadout({}, [], {3: "pin_mod.copper_coating"}), _strike(), {}, frugal)
	_expect(r.ok and r.pin_value == 140.0 + 25.0, "under Frugal House it adds +25 Value", failures)
	var kept := RivalRules.paid(["boss_rule.frugal_house"], r)
	_expect(kept.kept == 1 and not kept.result.future_effects.any(func(e): return e.op == "payout"), "and the house keeps its $1", failures)

static func _rebuilt(catalogue: Dictionary, failures: Array[String]) -> void:
	var reports := _with_ball(_strike(), "ball.rebuilt")
	var r := _resolve(catalogue, _loadout(), reports)
	_expect(r.ok and r.mult == 4.0, "a Rebuilt Ball that has carried nothing adds nothing", failures)
	var loadout := _loadout()
	loadout["roll_growth"] = {1: 3}
	r = _resolve(catalogue, loadout, _with_ball(_strike(), "ball.rebuilt"))
	_expect(r.ok and r.mult == 4.0 + 6.0, "three modifications carried: +6 Mult (%s)" % str(r.get("mult", r.get("errors"))), failures)

static func _weld(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var rust := ["boss_rule.rust"]
	_expect(RivalRules.mod_plays(rust, items["ball_mod.title_weld"]), "Rust cannot switch the Title Weld off", failures)
	var plain: Array = items.values().filter(func(i): return i.category == "ball_mod" and not i.has("resists"))
	_expect(not plain.is_empty() and not RivalRules.mod_plays(rust, plain[0]), "while it switches the other ball modifications off", failures)
	var r := _resolve(catalogue, _loadout(), _strike(), {1: ["ball_mod.title_weld"]}, {"rival_rules": rust})
	_expect(r.ok and r.mult == 4.0 + 4.0, "thrown with its card: +4 Mult", failures)

static func _copy(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	_expect(int(items["charm.carbon_copy"].limits.max_owned) == 1, "at most one Carbon Copy is owned", failures)
	var base: int = _resolve(catalogue, _loadout({}, ["charm.flat_bonus"]), _strike()).score
	var r := _resolve(catalogue, _loadout({}, ["charm.carbon_copy", "charm.flat_bonus"]), _strike())
	var flat: float = float(items["charm.flat_bonus"].effects[0].amount)
	_expect(r.ok and r.mult == 4.0 + 2.0 * flat and r.score > base, "Carbon Copy before Flat Bonus doubles it (Mult %s)" % str(r.get("mult", r.get("errors"))), failures)
	r = _resolve(catalogue, _loadout({}, ["charm.flat_bonus", "charm.carbon_copy"]), _strike())
	_expect(r.ok and r.score == base, "in the last slot it copies nothing", failures)
