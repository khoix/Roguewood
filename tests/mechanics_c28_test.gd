extends RefCounted
## E18-C28 (DC-S5, batch E17-D23): Salvage's mastery items and goals (owner, 2026-11-30):
## - per `materials` (distinct pin items down), per `mended` (modified pins while Rust is
##   in force), context `sold_count` with per `sold`, condition `modified_min`;
## - Career metrics `modded_strikes` (a strike with five or more modified pins on the
##   rack) and `rust_strikes` (a strike under Rust), for the Full Kit and Rust Proof goals;
##   Mixed Metal counts the existing `pin_materials`.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["pin.alloy", "pin_mod.shared", "consumable.rebuild", "charm.mixed_bag", "charm.full_kit", "charm.mended", "charm.rust_proof", "charm.scrap_pile"]
const RUST := "boss_rule.rust"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("salvage_c20").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0),
		"the eight are in the Salvage fixture's catalogue, implemented and offered (E22-L03)", failures)
	for set_id in ["house", "neon"]:
		var there: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in there), "%s has them too, once unlocked (E22-L03; owner, 2026-11-30)" % set_id, failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_materials(catalogue, failures)
	_modified(catalogue, items, failures)
	_sold(catalogue, failures)
	_goals(failures)
	_validation(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c28: " + label)

static func _loadout(pins: Dictionary = {}, charms: Array = [], pin_mods: Dictionary = {}) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	return {"pins": rack, "charms": charms, "pin_mods": pin_mods}

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array = [Scoring.report(1, ALL, ALL)], extras: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, extras, context)
	if not built.ok: return {"ok": false, "errors": built.errors}
	return Rules.resolve(built.frame)

static func _materials(catalogue: Dictionary, failures: Array[String]) -> void:
	var rack := {1: "pin.alloy", 7: "pin.tin", 10: "pin.tin", 4: "pin.iron"}
	var plain := _resolve(catalogue, _loadout({7: "pin.tin", 10: "pin.tin", 4: "pin.iron"}))
	var r := _resolve(catalogue, _loadout(rack))
	# Wood, Tin, Iron and the Alloy Pin itself: four materials down.
	_expect(r.ok and r.pin_value == plain.pin_value + 5.0 * 4.0, "Alloy Pin: +10, and +5 for each of four materials down (%s)" % str([plain.get("pin_value"), r.get("pin_value"), r.get("errors", "")]), failures)
	r = _resolve(catalogue, _loadout(rack, ["charm.mixed_bag"]))
	_expect(r.ok and r.mult == 4.0 + 8.0, "Mixed Bag: +2 Mult per material down", failures)
	var open := [Scoring.report(1, [2, 3, 5, 6, 8, 9], ALL), Scoring.report(2, [], [1, 4, 7, 10])]
	r = _resolve(catalogue, _loadout(rack, ["charm.mixed_bag"]), open)
	_expect(r.ok and r.mult == 1.0 + 2.0, "with only Wood down, one material", failures)

static func _modified(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var mods := {2: "pin_mod.brass_cap", 3: "pin_mod.brass_cap", 5: "pin_mod.shared", 8: "pin_mod.brass_cap", 9: "pin_mod.brass_cap"}
	var bare := _resolve(catalogue, _loadout({}, [], {}))
	var r := _resolve(catalogue, _loadout({}, [], mods))
	# Shared on 5: its neighbours 2, 3, 8 and 9 carry Brass Caps (+1 Mult each).
	_expect(r.ok and r.pin_value == bare.pin_value + 8.0 * 4.0, "Shared: +8 Value for each of four modified neighbours", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.full_kit"], mods))
	_expect(r.ok and r.mult == (4.0 + 4.0) * 2.0, "Full Kit: five modified pins double the Mult", failures)
	var four := mods.duplicate()
	four.erase(9)
	r = _resolve(catalogue, _loadout({}, ["charm.full_kit"], four))
	_expect(r.ok and r.mult == 4.0 + 3.0, "four, and it waits", failures)
	r = _resolve(catalogue, _loadout({}, [], mods), [Scoring.report(1, ALL, ALL)], {1: ["consumable.rebuild"]})
	_expect(r.ok and r.mult == 4.0 + 4.0 + 3.0 * 5.0, "Rebuild: +3 Mult for each of five modified pins", failures)
	# Mended under Rust: a Patch on 6 mends 3, 5, 9 and 10; only those and the Patch stay.
	var rusty := {3: "pin_mod.brass_cap", 6: "pin_mod.patch", 10: "pin_mod.brass_cap", 1: "pin_mod.brass_cap"}
	var item_of := func(id): return items.get(id, {})
	var scored := RivalRules.frame_loadout([RUST], _loadout({}, ["charm.mended"], rusty), item_of)
	r = _resolve(catalogue, scored, [Scoring.report(1, ALL, ALL)], {}, {"rival_rules": [RUST]})
	_expect(r.ok and scored.pin_mods.size() == 3 and r.mult == 4.0 + 2.0 + 3.0 * 3.0, "Mended: +3 Mult for each of the three still working under Rust (%s)" % str([scored.pin_mods, r.get("mult")]), failures)
	r = _resolve(catalogue, _loadout({}, ["charm.mended"], rusty))
	_expect(r.ok and r.mult == 4.0 + 3.0, "without Rust, Mended counts nothing", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.rust_proof"]), [Scoring.report(1, ALL, ALL)], {}, {"rival_rules": [RUST, "boss_rule.dull_pins"]})
	_expect(r.ok and r.mult == 8.0, "Rust Proof doubles the Mult under Rust", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.rust_proof"]), [Scoring.report(1, ALL, ALL)], {}, {"rival_rules": ["boss_rule.dull_pins"]})
	_expect(r.ok and r.mult == 4.0, "and nothing without it", failures)

static func _sold(catalogue: Dictionary, failures: Array[String]) -> void:
	var r := _resolve(catalogue, _loadout({}, ["charm.scrap_pile"]), [Scoring.report(1, ALL, ALL)], {}, {"sold_count": 6})
	_expect(r.ok and r.mult == 4.0 + 6.0, "Scrap Pile: +1 Mult per item sold this run", failures)
	r = _resolve(catalogue, _loadout({}, ["charm.scrap_pile"]))
	_expect(r.ok and r.mult == 4.0, "none sold, nothing", failures)
	var names := {"charm.scrap_pile": "Scrap Pile"}
	_expect(ScoreLog.item_text({"id": "charm.scrap_pile", "category": "charm", "effects": [{"op": "add_mult", "amount": 1, "trigger": "charm", "scope": "frame", "per": "sold"}]}, names).contains("per item sold or replaced this run"), "its card says so", failures)

static func _goals(failures: Array[String]) -> void:
	var curved := func(_s): return false
	var strike := [Scoring.report(1, ALL, ALL)]
	var stats := CareerProfile.frame_stats("strike", strike, {}, curved, "", {"modified": 5, "rust": true})
	_expect(int(stats.modded_strikes) == 1 and int(stats.rust_strikes) == 1, "a strike with five modified pins under Rust counts for both", failures)
	stats = CareerProfile.frame_stats("strike", strike, {}, curved, "", {"modified": 4, "rust": false})
	_expect(int(stats.modded_strikes) == 0 and int(stats.rust_strikes) == 0, "four modified pins and no Rust count for neither", failures)
	stats = CareerProfile.frame_stats("spare", [Scoring.report(1, [1, 2, 3], ALL), Scoring.report(2, [4, 5, 6, 7, 8, 9, 10], [4, 5, 6, 7, 8, 9, 10])], {}, curved, "", {"modified": 6, "rust": true})
	_expect(int(stats.modded_strikes) == 0 and int(stats.rust_strikes) == 0, "a spare counts for neither", failures)
	# The goals as E17-D23 writes them, banked through CareerProfile.
	var batch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/batches/E17-D23.json"))
	var goals: Array = batch.get("mastery_goals", [])
	_expect(goals.size() == 3 and goals.all(func(g): return UnlockGraph.METRICS.has(g.metric) and g.scope in UnlockGraph.METRICS[g.metric]), "the three goals use known metrics in a known scope", failures)
	var career: Dictionary = CareerProfile.fresh()
	var rust: Dictionary = goals.filter(func(g): return g.id == "mastery.rust_proof").front()
	for frame in [1, 2, 3]:
		var out := CareerProfile.bank_frame(career, 1, frame, CareerProfile.frame_stats("strike", strike, {}, curved, "", {"modified": 0, "rust": true}), {"league": "league.salvage", "practice": false, "division": 3, "total": 0, "frame_score": 0}, [rust])
		_expect(out.completed.is_empty() == (frame < 3), "Rust Proof completes on the third strike under Rust (frame %d)" % frame, failures)
	_expect("gate.mastery_rust_proof" in career.unlocked, "and opens its gate", failures)

static func _validation(failures: Array[String]) -> void:
	var f := {"schema_version": 2, "pins": [], "rolls": [{"roll_index": 1, "ball_id": "ball.house", "fallen_positions": ALL, "accuracy": "miss", "effects": []}], "charms": [], "context": {"match_frame": 1}}
	for p in ALL: f.pins.append({"position": p, "item_id": "pin.wood", "effects": []})
	var bad := {
		"modified_min of 0": {"charms": [{"item_id": "charm.x", "effects": [{"op": "multiply_mult", "amount": 2, "trigger": "charm", "scope": "frame", "condition": {"modified_min": 0}}]}]},
		"a negative sold_count": {"context": {"match_frame": 1, "sold_count": -1}},
	}
	for label in bad:
		var g: Dictionary = f.duplicate(true)
		g.merge(bad[label], true)
		_expect(not Rules.validate(g).is_empty(), "refused: " + label, failures)
