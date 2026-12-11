extends RefCounted
## E18-C38 (DC-SP3, batch E17-D32): the rest of Spectral's thirteen initial items:
## - Ghost Step (tactical): the throw's ball passes through the first pin it meets;
## - Echo Call (tactical): the last pin its throw knocks down scores again;
## - Changeling (tactical, new `swap_charms`): two Charms change places for the frame;
## - Still Air (tactical): the throw plays the lane as House Oil;
## - Séance Table (upgrade, new `echo_offer`): the first offer is a retrigger or phase item;
## - Echo Stall (upgrade, new `charm_copy`): an offer copies a Charm the run owns.
## They stay out of every League but Spectral's own sets and fixtures (ContentSet.PENDING)
## until E22-L05.
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Shop = preload("res://src/rules/shop.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const C36 = preload("res://tests/mechanics_c36_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["consumable.ghost_step", "consumable.echo_call", "consumable.changeling", "consumable.still_air", "shop_upgrade.seance_table", "shop_upgrade.echo_stall"]
const WOOD := ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := ContentSet.load_set("spectral_c34")
	var catalogue: Dictionary = content.catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(content.errors.is_empty() and IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 0.0 and items[id].unlock.kind == "initial"),
		"the six are in the Spectral fixture's catalogue, initial, implemented, not yet offered", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_throws(catalogue, items, failures)
	_changeling(catalogue, failures)
	_seance(catalogue, failures)
	_echo_stall(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the six validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c38: " + label)

static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(not IDS.any(func(id): return id in ids), "%s leaves the six out" % set_id, failures)
	var spectral: Array = ContentSet.PENDING.get("league.spectral", [])
	_expect(IDS.all(func(id): return id in spectral) and spectral.size() == 19, "ContentSet.PENDING holds Spectral's nineteen (the spine's six and the thirteen initial)", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and not graph.catalogue.items.any(func(i): return i.id in IDS), "the production Career graph leaves them out", failures)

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

## Spectral's items offered as E22-L05 will (shop weight 1).
static func _live(catalogue: Dictionary) -> Dictionary:
	var out := catalogue.duplicate(true)
	for item in out.items:
		if item.id in ContentSet.PENDING.get("league.spectral", []) and not item.category in ["shop_upgrade"]:
			item.pool_weight = 1
	return out

static func _seance(catalogue: Dictionary, failures: Array[String]) -> void:
	var live := _live(catalogue)
	var tagged := func(id): return Inventory.create(live, WOOD, ["ball.echo"], 0).item(id).get("synergy_tags", []).any(func(t): return t in Upgrades.SEANCE_TAGS)
	var seen := 0
	var spectral := false
	for seed in range(1, 25):
		var run = Inventory.create(live, WOOD, ["ball.echo"], 100)
		run.upgrades.append(Inventory._entry("shop_upgrade.seance_table", 6))
		var shop = Shop.create(live, seed)
		shop.open_visit(run, 3)
		for i in 2:
			var first: Dictionary = shop.offers.filter(func(o): return o.slot == 0)[0]
			if first.item_id != "" and tagged.call(first.item_id): seen += 1
			if first.item_id in ContentSet.PENDING["league.spectral"]: spectral = true
			_expect(shop.selection_log.filter(func(e): return e.slot == 0)[-1].get("seance", false), "seed %d: the first offer was drawn under the Séance Table" % seed, failures)
			shop.reroll(run)
	_expect(seen == 48 and spectral, "every first offer (24 visits, each rerolled once) is a retrigger or phase item, Spectral's among them (%d)" % seen, failures)
	var both = Inventory.create(live, WOOD, ["ball.echo"], 100)
	both.upgrades.append(Inventory._entry("shop_upgrade.royal_warrant", 6))
	both.upgrades.append(Inventory._entry("shop_upgrade.seance_table", 6))
	var shop = Shop.create(live, 5)
	shop.open_visit(both, 3)
	_expect(shop.selection_log[0].get("warrant", false) and shop.selection_log[1].get("seance", false) and tagged.call(shop.offers[1].item_id),
		"beside a Royal Warrant, the second offer is the Séance Table's", failures)
	var plain = Inventory.create(live, WOOD, ["ball.echo"], 100)
	shop = Shop.create(live, 3)
	shop.open_visit(plain, 3)
	_expect(not shop.selection_log.any(func(e): return e.get("seance", false)) and plain.item(shop.offers[0].item_id).category == "charm", "without it the first offer is a Charm, as before", failures)

static func _echo_stall(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = Inventory.create(catalogue, WOOD, ["ball.echo"], 1000) # enough for every reroll
	run.upgrades.append(Inventory._entry("shop_upgrade.echo_stall", 8))
	var shop = Shop.create(catalogue, 7)
	shop.open_visit(run, 2)
	_expect(not shop.offers.any(func(o): return o.slot == Shop.ECHO), "no Charm owned: no Echo Stall offer", failures)
	run.charms = [Inventory._entry("charm.flat_bonus", 4), Inventory._entry("charm.vigil", 4)]
	var copies := {}
	for i in 12:
		shop.reroll(run)
		var echo: Array = shop.offers.filter(func(o): return o.slot == Shop.ECHO)
		_expect(echo.size() == 1 and echo[0].item_id in ["charm.flat_bonus", "charm.vigil"] and echo[0].price == int(run.item(echo[0].item_id).purchase_price),
			"one Echo Stall offer, a Charm the run owns at its price (%s)" % str(echo), failures)
		if not echo.is_empty(): copies[echo[0].item_id] = true
	_expect(copies.size() == 2, "either Charm may be copied (%s)" % str(copies.keys()), failures)
	var index: int = shop.offers.find(shop.offers.filter(func(o): return o.slot == Shop.ECHO)[0])
	var copied: String = shop.offers[index].item_id
	_expect(not shop.ineligibility(run.item(copied), run).is_empty(), "an ordinary offer of it would be refused (owned limit)", failures)
	var p: Dictionary = shop.plan(index, run)
	_expect(p.ok and p.placements.any(func(o): return o.target == "charm:new"), "the copy can be bought though the run owns it: %s" % str(p), failures)
	_expect(shop.buy(index, "charm:new", run).is_empty() and run.charms.filter(func(c): return c.item_id == copied).size() == 2, "bought: two of %s side by side" % copied, failures)
	var saved = Shop.from_dict(shop.to_dict(), catalogue)
	_expect(saved.offers.any(func(o): return o.slot == Shop.ECHO and o.item_id == copied and o.sold), "the offer survives a save and load", failures)
	_expect(Shop.SLOT_NAMES[Shop.ECHO] == "Echo Stall", "its shelf is named Echo Stall", failures)
	_expect(shop.reroll(run).is_empty(), "a fresh reroll", failures)
	var echo_index: int = shop.offers.find(shop.offers.filter(func(o): return o.slot == Shop.ECHO)[0])
	var offered: String = shop.offers[echo_index].item_id
	run.charms = run.charms.filter(func(c): return c.item_id != offered)
	_expect(shop.plan(echo_index, run).get("reason", "") == "no longer owned", "sold meanwhile: the copy is refused", failures)
	var full = Inventory.create(catalogue, WOOD, ["ball.echo"], 100)
	full.upgrades.append(Inventory._entry("shop_upgrade.echo_stall", 8))
	for charm in ["charm.flat_bonus", "charm.vigil", "charm.haunting", "charm.second_sight", "charm.reflection"]:
		full.charms.append(Inventory._entry(charm, 4))
	shop = Shop.create(catalogue, 9)
	shop.open_visit(full, 2)
	var at: int = shop.offers.find(shop.offers.filter(func(o): return o.slot == Shop.ECHO)[0])
	_expect(shop.plan(at, full).ok and shop.plan(at, full).placements.all(func(o): return o.target.begins_with("charm:") and o.target != "charm:new"),
		"with the row full, the copy replaces a Charm (sold), as any Charm offer does", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var faces := {"consumable.ghost_step": ["Phases", "First pin it meets"], "consumable.echo_call": ["Repeat last down", "Once"],
		"consumable.changeling": ["Swap two Charms", "Before a roll · once"], "consumable.still_air": ["House Oil", "For one throw"],
		"shop_upgrade.seance_table": ["Retrigger first", "Kept for the run"], "shop_upgrade.echo_stall": ["Copies a Charm", "Kept for the run"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s: %s" % [id, str(faces[id]), str(face)], failures)
	var texts := {"consumable.ghost_step": "passes through the first pin it meets", "consumable.echo_call": "Retriggers the last pin it knocks down",
		"consumable.changeling": "Two Charms change places for this frame", "consumable.still_air": "House Oil",
		"shop_upgrade.seance_table": "a retrigger or phase item", "shop_upgrade.echo_stall": "A copy of a Charm you own"}
	for id in texts:
		_expect(ScoreLog.item_text(items[id]).contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], ScoreLog.item_text(items[id])], failures)
