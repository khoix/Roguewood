extends RefCounted
## E18-C44 (DC-FO1, W20-7, batch E17-D36): Foundry's unlock spine, seven items on
## E18-C42's and E18-C43's primitives, each scored through the real FrameBuilder and
## resolver (and the run's inventory for what a pin keeps after the frame):
## - the Counterweight, a ball (Iron Mae's reward): its mass follows the rack (+5% for each
##   standing pin heavier than Wood, ×0.9 on a rack of nothing but Wood);
## - Tempered Pin (Glassjaw's): +25 Value, never cracks, 1.4 times as heavy;
## - Detonator Pin (Foreman Kole's): the pins it topples count as the ball's own hits;
##   no Value of its own;
## - Boiler Pin (Gauge's): stores +40 Value each frame it stands, added when it falls,
##   lost at the match's end;
## - Molten Core (the champion's): ×2 Mult on a heavy ball's strike, ×0.5 on any other;
## - Splitter Ball (the title's; E17-D01): splits in two at 15 ft, 1° each way;
## - Crucible Pin (the title's): +15 Value per pin a blast knocked down this frame.
## They stayed out of every League but Foundry's own sets and fixtures (ContentSet.PENDING)
## until Foundry went live (W20-12).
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
const Scoring = preload("res://tests/scoring_test.gd")
const C42 = preload("res://tests/mechanics_c42_test.gd")
const C43 = preload("res://tests/mechanics_c43_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["ball.counterweight", "pin.tempered", "pin.detonator", "pin.boiler", "charm.molten_core", "ball.splitter", "pin.crucible"]
const BLAST_DOORS := "boss_rule.blast_doors"
## W20-12: the gate that offers each (E17-L06's spine).
const SPINE := {"ball.counterweight": "gate.iron_mae_cleared", "pin.tempered": "gate.glassjaw_cleared", "pin.detonator": "gate.foreman_kole_cleared", "pin.boiler": "gate.gauge_cleared",
	"charm.molten_core": "gate.foundry_champion_cleared", "ball.splitter": "gate.foundry_champion", "pin.crucible": "gate.foundry_champion"}

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("foundry_c44")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) > 0.0 and items[id].unlock.prerequisites == [SPINE[id]]),
		"the seven are in the Foundry spine fixture's catalogue (J03C44), implemented, offered once their gate is held (W20-12)", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_counterweight(items, failures)
	_tempered(catalogue, items, failures)
	_detonator(catalogue, failures)
	_boiler(catalogue, failures)
	_molten_core(catalogue, failures)
	_splitter(items, failures)
	_crucible(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the seven validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c44: " + label)

static func _loadout(pins: Dictionary = {}, charms: Array = []) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	return {"pins": rack, "charms": charms}

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, {}, context)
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

## W20-12 (E22-L06): Foundry is live, and its items are shared once unlocked (as Spectral's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "foundry", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all seven are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.foundry"), "ContentSet.PENDING no longer lists Foundry", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)

static func _counterweight(items: Dictionary, failures: Array[String]) -> void:
	var profile: Dictionary = ItemPhysics.ball(items["ball.counterweight"])
	_expect(profile.get("rack_mass") == {"per_heavy": 0.05, "all_wood": 0.9} and is_equal_approx(float(profile.mass_scale), 1.0) and is_equal_approx(float(profile.spin_response), 1.0),
		"the Counterweight's mass follows the rack (+5%% a heavy pin, ×0.9 on all Wood) and it hooks as the House Ball: %s" % str(profile), failures)
	_expect(items["ball.counterweight"].effects.is_empty(), "it adds no Value or Mult of its own", failures)

static func _tempered(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var wood := _resolve(catalogue, _loadout(), strike)
	var r := _resolve(catalogue, _loadout({5: "pin.tempered"}), strike)
	_expect(r.ok and r.pin_value == wood.pin_value + 15.0 and is_equal_approx(float(r.frame.pins[4].get("mass", 0.0)), 1.4) and not r.frame.pins[0].has("mass"),
		"when it falls: +25 Value (15 over Wood), and the frame weighs it at 1.4 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	_expect(is_equal_approx(float(ItemPhysics.profiles(catalogue, {5: "pin.tempered"}).pins[5].mass_scale), 1.4), "the lane weighs it at 1.4 times Wood", failures)
	var brittle = _inventory(catalogue, _all("pin.tempered"))
	var still := int(brittle.effects_state)
	var built := Builder.build(brittle.loadout(), catalogue, strike)
	brittle.apply_frame(Rules.resolve(built.frame), built.frame, 100)
	_expect(brittle.uncrackable("pin.tempered") and brittle.effects_state == still and brittle.transformed.is_empty() and brittle.rack.values().all(func(e): return e.item_id == "pin.tempered"),
		"Brittle Rack at 100%: ten fallen Tempered Pins never draw and never crack", failures)
	var mixed = _inventory(catalogue, ["pin.ruby", "pin.tempered", "pin.ruby", "pin.tempered", "pin.ruby", "pin.tempered", "pin.ruby", "pin.tempered", "pin.ruby", "pin.tempered"])
	var twin = _inventory(catalogue, _all("pin.wood"))
	for i in 5: twin._draw_effect(100)
	built = Builder.build(mixed.loadout(), catalogue, strike)
	mixed.apply_frame(Rules.resolve(built.frame), built.frame, 100)
	_expect(mixed.effects_state == twin.effects_state and mixed.transformed.map(func(t): return int(t.position)) == [1, 3, 5, 7, 9] and [2, 4, 6, 8, 10].all(func(p): return mixed.rack[p].item_id == "pin.tempered"),
		"beside five Ruby Pins: only the Rubies draw (five draws) and crack; the Tempered Pins stay", failures)
	# With a crack chance of its own (W20-5's Hairline Crack fixture until W20-8 lands it).
	var with_mod := catalogue.duplicate(true)
	with_mod.items.append(C42._catalogue_with_fixtures().items.filter(func(i): return i.id == "pin_mod.test_hairline")[0])
	var cracked = _inventory(with_mod, _all("pin.wood"))
	cracked.rack[5] = Inventory._entry("pin.tempered", 0)
	cracked.rack[5].mod = "pin_mod.test_hairline"
	var before := int(cracked.effects_state)
	var modded := Builder.build(cracked.loadout(), with_mod, strike)
	var paid := Rules.resolve(modded.frame)
	cracked.apply_frame(paid, modded.frame)
	_expect(paid.ok and paid.pin_value == wood.pin_value + 15.0 + 25.0 and cracked.effects_state == before and cracked.rack[5].item_id == "pin.tempered" and cracked.rack[5].mod == "pin_mod.test_hairline",
		"wearing a crack chance: +25 and +25, no draw, pin and modification kept", failures)

static func _detonator(catalogue: Dictionary, failures: Array[String]) -> void:
	# The ball takes 1 and 3; 3 topples 5 and 6, which topple 8, 9 and 10; 1 topples 2, which topples 4 and 7.
	var strike := [C42._caused(1, [[1, "ball"], [3, "ball"], [2, "pin", 1], [5, "pin", 3], [6, "pin", 3], [4, "pin", 2], [8, "pin", 5], [9, "pin", 6], [10, "pin", 6], [7, "pin", 4]], ALL)]
	var plain := _resolve(catalogue, _loadout(), strike)
	var relayed := _resolve(catalogue, _loadout({3: "pin.detonator"}), strike)
	_expect(plain.ok and plain.frame.rolls[0].direct == [1, 3] and relayed.ok and relayed.frame.rolls[0].direct == [1, 3, 5, 6],
		"a Detonator at 3: the two pins it toppled (5 and 6) count as the ball's own, one step only (%s)" % str(relayed.get("frame", {}).get("rolls", [{}])[0].get("direct", relayed.get("errors"))), failures)
	_expect(relayed.pin_value == plain.pin_value - 10.0, "it scores no Value of its own (%s against Wood's %s)" % [str(relayed.get("pin_value")), str(plain.get("pin_value"))], failures)
	var sealed := RivalRules.frame_context([BLAST_DOORS], {"match_frame": 1})
	var shut := _resolve(catalogue, _loadout(), strike, sealed)
	var open := _resolve(catalogue, _loadout({3: "pin.detonator"}), strike, sealed)
	var blocked := func(r: Dictionary) -> Array: return r.get("events", []).filter(func(e): return e.has("blocked_from")).map(func(e): return int(String(e.source).trim_prefix("pin:")))
	_expect(shut.ok and blocked.call(shut).size() == 8 and open.ok and blocked.call(open).size() == 6 and not (5 in blocked.call(open)) and not (6 in blocked.call(open)) and open.pin_value == 40.0 + 30.0,
		"under Blast Doors 5 and 6 score through the Detonator: 6 blocked, not 8 (the strike's 40, and 1, 5 and 6 at 10: %s)" % str(open.get("pin_value")), failures)

static func _boiler(catalogue: Dictionary, failures: Array[String]) -> void:
	var stand := [Scoring.report(1, [1, 2, 3], ALL), Scoring.report(2, [4, 5], [4, 5, 6, 7, 8, 9, 10])]
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var run = _inventory(catalogue, _all("pin.wood"))
	run.rack[7] = Inventory._entry("pin.boiler", 0)
	var first := Builder.build(run.loadout(), catalogue, stand)
	var stood := Rules.resolve(first.frame)
	run.apply_frame(stood, first.frame)
	_expect(stood.ok and int(run.rack[7].get("charge", 0)) == 40, "a frame standing stores +40 (%s)" % str(run.rack[7]), failures)
	var second := Builder.build(run.loadout(), catalogue, strike)
	var released := Rules.resolve(second.frame)
	_expect(released.ok and released.pin_value == 40.0 + 90.0 + 40.0, "falling in the next frame adds the 40 it stored to the strike's 40 and nine Wood Pins' 90 (%s)" % str(released.get("pin_value")), failures)
	run.apply_frame(released, second.frame)
	_expect(not run.rack[7].has("charge"), "and empties the store", failures)
	var cold := _resolve(catalogue, _loadout({7: "pin.boiler"}), strike)
	_expect(cold.ok and cold.pin_value == 40.0 + 90.0, "down with nothing stored (a match's first frame): no Value (%s)" % str(cold.get("pin_value")), failures)
	var held = _inventory(catalogue, _all("pin.wood"))
	held.rack[7] = Inventory._entry("pin.boiler", 0)
	var once := Builder.build(held.loadout(), catalogue, stand)
	held.apply_frame(Rules.resolve(once.frame), once.frame)
	held.settle_match(1)
	_expect(not held.rack[7].has("charge"), "a store still standing when the match ends is lost", failures)

static func _molten_core(catalogue: Dictionary, failures: Array[String]) -> void:
	var heavy := Scoring.report(1, ALL.duplicate(), ALL)
	heavy.knockdown_log["mass"] = 1.5
	var light := Scoring.report(1, ALL.duplicate(), ALL)
	var none := _resolve(catalogue, _loadout(), [heavy])
	var hot := _resolve(catalogue, _loadout({}, ["charm.molten_core"]), [heavy])
	var cold := _resolve(catalogue, _loadout({}, ["charm.molten_core"]), [light])
	_expect(hot.ok and hot.mult == none.mult * 2.0 and cold.ok and cold.mult == none.mult * 0.5,
		"×2 Mult on a strike thrown with a heavy ball (1.5), ×0.5 on a House Ball strike (%s, %s against %s)" % [str(hot.get("mult")), str(cold.get("mult")), str(none.get("mult"))], failures)
	var spare_roll := Scoring.report(1, [1, 2, 3], ALL)
	spare_roll.knockdown_log["mass"] = 1.5
	var spare := [spare_roll, Scoring.report(2, [4, 5, 6, 7, 8, 9, 10], [4, 5, 6, 7, 8, 9, 10])]
	var plain_spare := _resolve(catalogue, _loadout(), spare)
	var heavy_spare := _resolve(catalogue, _loadout({}, ["charm.molten_core"]), spare)
	_expect(heavy_spare.ok and heavy_spare.category == "spare" and heavy_spare.mult == plain_spare.mult, "a spare, even with a heavy ball: nothing", failures)

static func _splitter(items: Dictionary, failures: Array[String]) -> void:
	var item: Dictionary = items["ball.splitter"]
	_expect(ItemPhysics.ball(item).get("split") == {"at": 4.572, "mass": 0.55, "angle": 1.0} and item.effects.is_empty(),
		"the Splitter Ball splits in two at 15 ft, 1° each way (the owner's, 2026-12-18), each half 0.55 of its mass", failures)
	_expect(item.rarity == "epic" and int(item.purchase_price) == 11 and int(item.earliest_division) == 3 and item.completeness.artwork and ResourceLoader.exists(String(item.assets.card)),
		"it keeps its E17-D01 rarity, price, Division and art", failures)
	var d01: Dictionary = Authored.load_all()[0].data
	_expect(d01.landed.any(func(l): return l.id == "ball.splitter" and l.landed_in == "E18-C44" and String(l.design.pool).contains("gate.foundry_champion"))
		and not d01.definitions.any(func(d): return d.item.id == "ball.splitter"), "E17-D01 lists it landed by E18-C44, for the Foundry title", failures)

static func _crucible(catalogue: Dictionary, failures: Array[String]) -> void:
	var spark := {"kind": "contact", "source_position": 3, "moved": [2, 5, 6]}
	var blasted := C43._report(1, [[3, "ball"], [2, "blast", 3, 1], [5, "blast", 3, 1], [8, "pin", 5, 1], [9, "pin", 3]], ALL, [spark])
	var rest := Scoring.report(2, [], [1, 4, 6, 7, 10])
	var r := _resolve(catalogue, _loadout({8: "pin.crucible"}), [blasted, rest])
	_expect(r.ok and r.frame.rolls[0].get("blasted") == [2, 5, 8] and r.pin_value == 40.0 + 45.0,
		"down in a frame whose blast felled three pins (itself among them): +45, and four Wood Pins' 40 (%s)" % str(r.get("pin_value", r.get("errors"))), failures)
	var quiet := _resolve(catalogue, _loadout({8: "pin.crucible"}), [Scoring.report(1, [3, 2, 5, 8, 9], ALL), rest])
	_expect(quiet.ok and quiet.pin_value == 40.0, "a frame with no blast pays nothing for it", failures)
	var second := C43._report(2, [[6, "blast", 0, 1]], [1, 4, 6, 7, 10], [{"kind": "gutter", "source_position": 0, "moved": [6]}], {"gutter": true})
	var later := _resolve(catalogue, _loadout({8: "pin.crucible"}), [Scoring.report(1, [3, 2, 5, 8, 9], ALL), second])
	_expect(later.ok and later.pin_value == 50.0 + 15.0, "a blast on the other roll counts too: the frame's, one pin, +15 (%s)" % str(later.get("pin_value", later.get("errors"))), failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"ball.counterweight": "Mass +5% for each standing pin heavier than Wood, ×0.9 on a rack of nothing but Wood",
		"pin.tempered": "+25 Value when down · It never cracks · Mass ×1.4",
		"pin.detonator": "Pins it topples count as the ball's own hits",
		"pin.boiler": "Stores +40 Value each frame it stands, lost at the match's end · Adds the Value it stored when down",
		"charm.molten_core": "×2 Mult (strike, thrown with a heavy ball)",
		"ball.splitter": "Splits in two at 15 ft, each half ×0.55 mass",
		"pin.crucible": "+15 Value per pin a blast knocks down when down",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(text.contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	# G2 (Wave 19): each face names the item's signature effect, not only its first.
	var faces := {"ball.counterweight": ["Mass +5%", "Per heavy pin"], "pin.tempered": ["+25 Value", "Never cracks"], "pin.detonator": ["Ball's own hits", "Pins it topples"],
		"pin.boiler": ["Stores +40 Value", "Per frame standing"], "charm.molten_core": ["×2 Mult", "Heavy-ball strike"], "ball.splitter": ["Splits in two", "At 15 ft"], "pin.crucible": ["+15 Value", "Per pin blasted"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s / %s: %s" % [id, faces[id][0], faces[id][1], str(face)], failures)
	for id in IDS:
		_expect(String(items[id].downside).length() >= 20 and items[id].downside[0] == items[id].downside[0].to_upper(), "%s names its tradeoff" % id, failures)
