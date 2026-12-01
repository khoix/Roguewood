extends RefCounted
## E18-C26 (DC-S4a, batch E17-D21): repair beats Rust (owner, 2026-11-30).
## - item field `mends`: a pin's own modification ("own", the Patched Pin) or the
##   modifications on its pin's neighbours ("neighbours", the Patch, which itself resists
##   Rust) keep working through Rust (RivalRules.mended, frame_loadout);
## - tactic `mend_match` (Quick Fix): Rust is lifted for the rest of the match
##   (Tactics.active_rules with the lab's match_mended), saved with the attempt.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const Snapshot = preload("res://src/persistence/attempt_snapshot.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["pin.patched", "pin_mod.patch", "consumable.quick_fix"]
const RUST := "boss_rule.rust"
const DULL := "boss_rule.dull_pins"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("salvage_c20").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0),
		"the three repair pieces are in the Salvage fixture's catalogue, implemented and offered (E22-L03)", failures)
	for set_id in ["house", "neon"]:
		var there: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in there), "%s has them too, once unlocked (E22-L03; owner, 2026-11-30)" % set_id, failures)
	if not IDS.all(func(id): return items.has(id)) or not ["pin_mod.brass_cap", "pin_mod.keystone"].all(func(id): return items.has(id)):
		_expect(false, "the fixture has the repair pieces and two House modifications", failures)
		return failures
	var item_of := func(id): return items.get(id, {})
	_mended(item_of, failures)
	_scored(catalogue, item_of, failures)
	_quick_fix(failures)
	_text(items, failures)
	_contract(catalogue, failures)
	_saved(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c26: " + label)

## The fixture rack: a Patched Pin at 1 carrying a Brass Cap; a Patch on 6 beside a
## Keystone on 10; another Brass Cap on 4, next to neither.
static func _loadout() -> Dictionary:
	var pins := {}
	for p in ALL: pins[p] = "pin.wood"
	pins[1] = "pin.patched"
	return {"pins": pins, "charms": [], "pin_mods": {1: "pin_mod.brass_cap", 6: "pin_mod.patch", 10: "pin_mod.keystone", 4: "pin_mod.brass_cap"}}

static func _mended(item_of: Callable, failures: Array[String]) -> void:
	var loadout := _loadout()
	var scored := RivalRules.frame_loadout([RUST], loadout, item_of)
	_expect(scored.pin_mods == {1: "pin_mod.brass_cap", 6: "pin_mod.patch", 10: "pin_mod.keystone"},
		"under Rust the Patched Pin's Brass Cap, the Patch and its neighbour's Keystone stay; the Brass Cap on 4 goes (%s)" % str(scored.pin_mods), failures)
	_expect(RivalRules.mended(loadout, 1, item_of, [RUST]) and RivalRules.mended(loadout, 10, item_of, [RUST]) and not RivalRules.mended(loadout, 4, item_of, [RUST]),
		"mended: the Patched Pin's own and the Patch's neighbour, not the pin beyond", failures)
	_expect(RivalRules.mended(loadout, 3, item_of, [RUST]) and RivalRules.mended(loadout, 9, item_of, [RUST]),
		"every spot beside the Patch is mended (3 and 9 too, though they carry nothing)", failures)
	_expect(RivalRules.frame_loadout([DULL], loadout, item_of) == loadout, "without Rust nothing changes", failures)
	var moved := loadout.duplicate(true)
	moved.pin_mods.erase(6)
	moved.pin_mods[5] = "pin_mod.patch"
	_expect(not RivalRules.frame_loadout([RUST], moved, item_of).pin_mods.has(10), "moved off 10's side, the Patch no longer mends it", failures)
	_expect(RivalRules.frame_loadout([RUST], moved, item_of).pin_mods.has(4), "and mends the Brass Cap on 4 instead", failures)

static func _resolve(catalogue: Dictionary, loadout: Dictionary) -> Dictionary:
	var built := Builder.build(loadout, catalogue, [Scoring.report(1, ALL, ALL)])
	if not built.ok: return {"ok": false, "errors": built.errors}
	return Rules.resolve(built.frame)

static func _scored(catalogue: Dictionary, item_of: Callable, failures: Array[String]) -> void:
	var loadout := _loadout()
	var bare := loadout.duplicate(true)
	bare.pin_mods = {}
	var none := _resolve(catalogue, bare)
	var rusted := _resolve(catalogue, RivalRules.frame_loadout([RUST], loadout, item_of))
	var lifted := _resolve(catalogue, RivalRules.frame_loadout(Tactics.active_rules([RUST], [], true), loadout, item_of))
	_expect(rusted.ok and rusted.pin_value == none.pin_value + 5.0 + 40.0 and rusted.mult == none.mult + 1.0,
		"under Rust a strike scores the Patch's +5, the Keystone's +4 per pin and the Brass Cap's +1 Mult (%s)" % str([none.get("pin_value"), none.get("mult"), rusted.get("pin_value"), rusted.get("mult"), lifted.get("pin_value"), lifted.get("mult"), rusted.get("errors", "")]), failures)
	_expect(lifted.ok and lifted.mult == none.mult + 2.0, "with Rust lifted the Brass Cap on 4 scores too", failures)

static func _quick_fix(failures: Array[String]) -> void:
	var at := {"roll_index": 1, "thrown": 0, "boss": true, "rules": [RUST, DULL], "rack": {}, "run": null, "actions": [], "mended": false}
	_expect(Tactics.kind("consumable.quick_fix") == "mend_match" and Tactics.blocked("consumable.quick_fix", at) == "", "Quick Fix plays in a match with Rust", failures)
	var later := at.duplicate()
	later.roll_index = 2
	later.thrown = 1
	_expect(Tactics.blocked("consumable.quick_fix", later) == "", "at any roll", failures)
	var no_rust := at.duplicate()
	no_rust.rules = [DULL]
	_expect(Tactics.blocked("consumable.quick_fix", no_rust) == "Quick Fix is played in a match with Rust.", "not in a match without Rust", failures)
	var done := at.duplicate()
	done.mended = true
	_expect(Tactics.blocked("consumable.quick_fix", done) == "Quick Fix: Rust is already lifted this match.", "nor twice in a match", failures)
	_expect(Tactics.active_rules([RUST, DULL], [], true) == [DULL], "lifted: Rust is gone and Dull Pins stays", failures)
	_expect(Tactics.active_rules([RUST, DULL], [], false) == [RUST, DULL], "not lifted: both rules", failures)
	_expect(Tactics.active_rules([RUST, DULL], [{"kind": "waive_rule"}], true).is_empty(), "a Rule Waiver still takes everything off", failures)
	_expect(Tactics.text({"kind": "mend_match"}, {}) == "Quick Fix: Rust lifted for the rest of this match.", "the log line", failures)

static func _text(items: Dictionary, failures: Array[String]) -> void:
	_expect(ScoreLog.item_text(items["pin.patched"]).contains("its modification works through Rust"), "the Patched Pin's card says so", failures)
	var patch := ScoreLog.item_text(items["pin_mod.patch"])
	_expect(patch.contains("Rust cannot switch it off") and patch.contains("its neighbours' modifications work through Rust"), "the Patch's card says so: " + patch, failures)
	_expect(Tactics.describe("consumable.quick_fix") == "Rust match: Rust is lifted for the rest of the match", "Quick Fix's card says so", failures)

static func _contract(catalogue: Dictionary, failures: Array[String]) -> void:
	_expect(Contracts.validate("catalogue", catalogue).is_empty(), "the fixture catalogue satisfies the contract: %s" % str(Contracts.validate("catalogue", catalogue)), failures)
	var wrong := {
		"a modification mending its own pin": func(c): c.items.filter(func(i): return i.id == "pin_mod.patch").front().mends = "own",
		"a pin mending its neighbours": func(c): c.items.filter(func(i): return i.id == "pin.patched").front().mends = "neighbours",
		"a neighbour mender that does not resist Rust": func(c): c.items.filter(func(i): return i.id == "pin_mod.patch").front().erase("resists"),
	}
	for label in wrong:
		var c := catalogue.duplicate(true)
		wrong[label].call(c)
		_expect(not Contracts.validate("catalogue", c).is_empty(), "the contract refuses " + label, failures)

## The attempt snapshot keeps a Quick Fix's lift and each ball card's growth this frame.
static func _saved(failures: Array[String]) -> void:
	var lab := {"frame_number": 3, "roll_index": 2, "match_number": 2, "match_frame": 1, "total_score": 0, "launch_serial": 0, "rack": {},
		"frame_reports": [], "frame_tactics": {}, "frame_mods": {}, "frame_growth": {"1": 2}, "match_mended": true, "pending": null}
	var back: Dictionary = Snapshot.normalized_lab(JSON.parse_string(JSON.stringify(lab)))
	_expect(back.match_mended == true and back.frame_growth == {1: 2}, "a reload keeps the lift and the growth (%s)" % str([back.match_mended, back.frame_growth]), failures)
	lab.erase("match_mended")
	lab.erase("frame_growth")
	back = Snapshot.normalized_lab(lab)
	_expect(back.match_mended == false and back.frame_growth.is_empty(), "older saves have neither", failures)
