extends RefCounted
## E18-C27 (DC-S4b, batch E17-D22): Salvage's last tactical cards and its two shop
## upgrades, with their pieces:
## - tactic `move_mod` (Strip and Refit): RunInventory.refit moves a pin's modification,
##   with its link when the new pin is beside the old neighbour;
## - a tactical card's `mass_scale` (Elbow Grease), multiplied into the roll's weight;
## - upgrade `mend_spot` (Repair Bench): RunInventory.mended_spot, a rack spot whose
##   modification works through Rust (loadout `mended_spots`);
## - upgrade `sell_mods` (Scrap Stall): a modification sold on its own ("mod-<ref>").
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["consumable.strip_and_refit", "consumable.elbow_grease", "shop_upgrade.repair_bench", "shop_upgrade.scrap_stall"]
const RUST := "boss_rule.rust"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("salvage_c20").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect(IDS.all(func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) == 1.0),
		"the four are in the Salvage fixture's catalogue, implemented and offered (E22-L03)", failures)
	for set_id in ["house", "neon"]:
		var there: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in there), "%s has them too, once unlocked (E22-L03; owner, 2026-11-30)" % set_id, failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_grease(items, failures)
	_refit(catalogue, failures)
	_bench(catalogue, items, failures)
	_stall(catalogue, failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c27: " + label)

static func _run(catalogue: Dictionary) -> RefCounted:
	var Inventory = load("res://src/rules/run_inventory.gd")
	var pins: Array = []
	for p in ALL: pins.append("pin.wood")
	return Inventory.create(catalogue, pins, ["ball.hammer", "ball.hook"])

static func _grease(items: Dictionary, failures: Array[String]) -> void:
	var ball: Dictionary = items["ball.hammer"]
	_expect(is_equal_approx(float(ItemPhysics.roll_rules(ball, {}, false, items["consumable.elbow_grease"]).get("mass_scale", 0.0)), 1.5), "Elbow Grease: the throw weighs ×1.5", failures)
	_expect(is_equal_approx(float(ItemPhysics.roll_rules(ball, items["ball_mod.ballast"], false, items["consumable.elbow_grease"]).get("mass_scale", 0.0)), 1.3 * 1.5), "on a Ballast card, ×1.3 × 1.5", failures)
	_expect(not ItemPhysics.roll_rules(ball, {}, false, {}).has("mass_scale"), "without it, nothing", failures)
	_expect(ScoreLog.item_text(items["consumable.elbow_grease"]).contains("mass ×1.5"), "its card says so", failures)

static func _refit(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue)
	_expect(Tactics.refit_options(run).is_empty(), "no modification, nothing to move", failures)
	_expect(Tactics.blocked("consumable.strip_and_refit", {"run": run, "rules": [], "actions": []}) == "Strip and Refit needs a modified pin and a pin without a modification.", "and the card is refused", failures)
	run.rack[5].mod = "pin_mod.spread"
	run.rack[5].mod_paid = 6
	run.mod_links[5] = 9
	var options: Array = Tactics.refit_options(run)
	_expect(options.size() == 1 and options[0].position == 5 and options[0].to.size() == 9 and 5 not in options[0].to, "Spread on 5 can move to any of the nine others", failures)
	_expect(Tactics.blocked("consumable.strip_and_refit", {"run": run, "rules": [], "actions": []}) == "", "the card plays", failures)
	_expect(run.refit(5, 6).is_empty() and run.rack[6].mod == "pin_mod.spread" and int(run.rack[6].mod_paid) == 6 and run.rack[5].mod == "" and int(run.mod_links.get(6, 0)) == 9 and not run.mod_links.has(5),
		"5 → 6: Spread moves with its price, and keeps 9, which is beside 6 too", failures)
	_expect(run.refit(6, 1).is_empty() and run.rack[1].mod == "pin_mod.spread" and run.mod_links.is_empty(), "6 → 1: 9 is not beside 1, so the link drops", failures)
	run.rack[2].mod = "pin_mod.brass_cap"
	_expect(not run.refit(1, 2).is_empty() and run.rack[1].mod == "pin_mod.spread", "never onto a pin that has one", failures)
	_expect(not run.refit(3, 4).is_empty(), "nor from a pin with none", failures)
	_expect(Tactics.text({"kind": "move_mod", "mod": "pin_mod.spread", "position": 5, "to": 6}, {"pin_mod.spread": "Spread"}) == "Strip and Refit: Spread moved from pin 5 to pin 6.", "the log line", failures)
	_expect(Tactics.describe("consumable.strip_and_refit") == "Move a pin's modification to a pin without one · kept", "the card text", failures)

static func _bench(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue)
	run.rack[3].mod = "pin_mod.brass_cap"
	run.rack[7].mod = "pin_mod.brass_cap"
	var item_of := func(id): return items.get(id, {})
	_expect(not run.loadout().has("mended_spots"), "no bench, no mended spot", failures)
	run.mended_spot = 3
	_expect(run.loadout().get("mended_spots", []) == [3], "the bench's spot is in the loadout", failures)
	_expect(RivalRules.frame_loadout([RUST], run.loadout(), item_of).pin_mods == {3: "pin_mod.brass_cap"}, "under Rust the spot's Brass Cap works; the other does not", failures)
	run.mended_spot = 4
	_expect(not run.loadout().has("mended_spots"), "a mended spot with no modification is left out", failures)
	var Inventory = load("res://src/rules/run_inventory.gd")
	var back = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(back.mended_spot == 4, "the spot is saved", failures)
	_expect(Upgrades.kind("shop_upgrade.repair_bench") == "mend_spot" and Upgrades.describe("shop_upgrade.repair_bench") == "One rack spot's modification works through Rust · kept", "the bench's card", failures)

static func _stall(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue)
	run.rack[5].mod = "pin_mod.spread"
	run.rack[5].mod_paid = 6
	run.mod_links[5] = 9
	var uid: String = run.cards.keys()[0]
	run.cards[uid].mod = "ball_mod.ballast"
	run.cards[uid].mod_paid = 5
	run.cards[uid].growth = 1
	_expect(not run.can_sell("mod-rack:5") and not run.can_sell("mod-card:" + uid), "without the stall a modification is not sold alone", failures)
	run.upgrades.append({"item_id": "shop_upgrade.scrap_stall", "paid": 4, "mod": "", "mod_paid": 0, "growth": 0})
	_expect(run.can_sell("mod-rack:5") and run.can_sell("mod-card:" + uid) and not run.can_sell("mod-rack:4"), "with it, each modification can be; a bare pin has nothing to sell", failures)
	run.charms = [{"item_id": "charm.scrap_dealer", "paid": 4, "mod": "", "mod_paid": 0, "growth": 0}]
	var value: int = run.sale_value("mod-rack:5")
	_expect(value == 3, "Spread sells for its sale value ($%d)" % value, failures)
	var before: int = run.money
	_expect(run.sell("mod-rack:5").is_empty() and run.money == before + value + 2, "selling it pays its value, and Scrap Dealer its $2", failures)
	_expect(run.rack[5].item_id == "pin.wood" and run.rack[5].mod == "" and int(run.rack[5].mod_paid) == 0 and not run.mod_links.has(5), "the pin stays, bare, and the link goes", failures)
	_expect(run.sell("mod-card:" + uid).is_empty() and run.cards.has(uid) and run.cards[uid].mod == "" and int(run.cards[uid].growth) == 1, "a ball card keeps itself and its count", failures)
	_expect(not run.can_sell("mod-rack:5"), "nothing left to sell there", failures)
