extends RefCounted
## E18-C38 (DC-SP3, batch E17-D32): four of Spectral's initial items:
## - Ghost Step (tactical): the throw's ball passes through the first pin it meets;
## - Echo Call (tactical): the last pin its throw knocks down scores again;
## - Changeling (tactical, new `swap_charms`): two Charms change places for the frame;
## - Still Air (tactical): the throw plays the lane as House Oil.
## E18-C38's two shop upgrades, the Séance Table and the Echo Stall, were replaced by
## W19-9a's Clairvoyance and Wake the Dead (mechanics_c40_test).
## They stayed out of every League but Spectral's own sets and fixtures (ContentSet.PENDING)
## until Spectral went live (E22-L05).
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const C36 = preload("res://tests/mechanics_c36_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["consumable.ghost_step", "consumable.echo_call", "consumable.changeling", "consumable.still_air"]
const WOOD := ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("spectral_c34")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0 and items[id].unlock.kind == "initial"),
		"the four are in the Spectral fixture's catalogue, initial, implemented, offered (E22-L05)", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_throws(catalogue, items, failures)
	_changeling(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the four validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c38: " + label)

## E22-L05: Spectral is live, and its items are shared once unlocked (as Royal's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all four are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.spectral"), "ContentSet.PENDING no longer lists Spectral", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)

## Ghost Step, Still Air and Echo Call are thrown with a ball (not instant tactics).
static func _throws(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var house := {"id": "ball.house"}
	for id in ["consumable.ghost_step", "consumable.echo_call", "consumable.still_air"]:
		_expect(Tactics.kind(id).is_empty(), "%s is played with a throw, not as an instant tactic" % id, failures)
	_expect(ItemPhysics.roll_rules(house, {}, false, items["consumable.ghost_step"]) == {"phase_first": true}
		and ItemPhysics.roll_rules(house, {}, false, items["consumable.ghost_step"], 2) == {"phase_first": true}, "Ghost Step: the throw phases, on either roll", failures)
	_expect(ItemPhysics.roll_rules(house, {}, false, items["consumable.still_air"]) == {"oil_hold": true}, "Still Air: the throw plays on House Oil", failures)
	var order := [3, 1, 2, 5, 4, 6, 8, 9, 7, 10]
	var plain := C36._resolve(catalogue, C36._loadout(), [C36._report(1, order, ALL)])
	var built := Builder.build(C36._loadout(), catalogue, [C36._report(1, order, ALL)], {1: ["consumable.echo_call"]})
	var r := Rules.resolve(built.frame)
	_expect(built.ok and r.ok and C36._repeated(r) == [10] and r.pin_value == plain.pin_value + 10.0, "Echo Call: the throw's last pin down (10) again, +10 (%s)" % str(C36._repeated(r)), failures)
	var steps: Array = ScoreLog.steps(r, built.frame, {"consumable.echo_call": "Echo Call", "pin.wood": "Wood Pin"}, built.owners).map(func(s): return String(s.text))
	_expect(steps.any(func(l): return l.contains("Echo Call)")), "the log names Echo Call: %s" % str(steps), failures)

static func _changeling(catalogue: Dictionary, failures: Array[String]) -> void:
	var id := "consumable.changeling"
	_expect(Tactics.kind(id) == "swap_charms", "Changeling is an instant tactic (swap_charms)", failures)
	var run = Inventory.create(catalogue, WOOD, ["ball.echo"], 0)
	var at := func(roll: int, actions: Array): return {"roll_index": roll, "thrown": roll - 1, "boss": false, "rules": [], "rack": {}, "run": run, "actions": actions, "mended": false}
	run.charms = [Inventory._entry("charm.flat_bonus", 0)]
	_expect(Tactics.blocked(id, at.call(1, [])) == "Changeling needs two Charms.", "refused with one Charm", failures)
	run.charms.append(Inventory._entry("charm.haunting", 0))
	var played := [{"kind": "swap_charms", "item_id": id, "roll": 1, "slots": [1, 2], "charms": ["charm.flat_bonus", "charm.haunting"]}]
	_expect(Tactics.blocked(id, at.call(1, [])).is_empty() and Tactics.blocked(id, at.call(2, [])).is_empty(), "played before either roll", failures)
	_expect(not Tactics.blocked(id, at.call(1, played)).is_empty(), "one a frame", failures)
	var loadout: Dictionary = {"pins": C36._loadout().pins, "charms": ["charm.flat_bonus", "charm.reflection", "charm.vigil"], "charm_growth": [0, 5, 9]}
	var swapped := Tactics.swap_charms(loadout, [{"kind": "swap_charms", "slots": [1, 3], "charms": ["charm.flat_bonus", "charm.vigil"]}])
	_expect(swapped.charms == ["charm.vigil", "charm.reflection", "charm.flat_bonus"] and swapped.charm_growth == [9, 5, 0] and loadout.charms[0] == "charm.flat_bonus",
		"the frame's row swaps the two Charms and their growth; the run's own is untouched", failures)
	var strike := [C36._report(1, ALL, ALL)]
	var frozen := RivalRules.frame_context(["boss_rule.charm_freeze"], {})
	var row := C36._loadout({}, ["charm.flat_bonus", "charm.reflection"])
	var before := C36._resolve(catalogue, row, strike, frozen)
	var after := C36._resolve(catalogue, Tactics.swap_charms(row, [{"kind": "swap_charms", "slots": [1, 2], "charms": ["charm.flat_bonus", "charm.reflection"]}]), strike, frozen)
	var none := C36._resolve(catalogue, C36._loadout(), strike, frozen)
	_expect(before.mult == none.mult + 4.0 and after.mult == none.mult + 4.0 and after.events.any(func(e): return e.get("rule", "") == "boss_rule.charm_freeze" and e.charm == "charm.reflection"),
		"under Charm Freeze, swapped: Reflection is frozen and Flat Bonus pays itself (+4 either way)", failures)
	var loud := C36._loadout({}, ["charm.flat_bonus", "charm.reflection"])
	var turned := C36._resolve(catalogue, Tactics.swap_charms(loud, played), strike)
	_expect(turned.mult == none.mult + 4.0 and C36._resolve(catalogue, loud, strike).mult == none.mult + 8.0, "Reflection moved to the first slot copies nothing (+4, not +8)", failures)
	var result := {"future_effects": [{"source": "charm:1", "op": "grow_value", "amount": 1}, {"source": "pin:3", "op": "grow_value", "amount": 1}]}
	var back := Tactics.run_slots(result, played)
	_expect(back.future_effects[0].source == "charm:2" and back.future_effects[1].source == "pin:3" and result.future_effects[0].source == "charm:1",
		"growth earned in frame slot 1 goes back to the run's slot 2", failures)
	_expect(Tactics.text(played[0], {"charm.flat_bonus": "Flat Bonus", "charm.haunting": "Haunting"}) == "Changeling: Flat Bonus and Haunting changed places this frame.", "the log line", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var faces := {"consumable.ghost_step": ["Phases", "First pin it meets"], "consumable.echo_call": ["Repeat last down", "Once"],
		"consumable.changeling": ["Swap two Charms", "Before a roll · once"], "consumable.still_air": ["House Oil", "For one throw"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s: %s" % [id, str(faces[id]), str(face)], failures)
	var texts := {"consumable.ghost_step": "passes through the first pin it meets", "consumable.echo_call": "Retriggers the last pin it knocks down",
		"consumable.changeling": "Two Charms change places for this frame", "consumable.still_air": "House Oil"}
	for id in texts:
		_expect(ScoreLog.item_text(items[id]).contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], ScoreLog.item_text(items[id])], failures)
