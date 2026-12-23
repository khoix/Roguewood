extends RefCounted
## W19-9a (E18-C40, batch E17-D34): Spectral's own ideas (owner, 2026-12-12), in place of
## E18-C38's Séance Table and Echo Stall, which reused earlier Leagues' patterns:
## - Apparition (tactical, physics `float`): the throw's ball floats, so it runs straight
##   past the oil and every lane condition (physics_test `_floating`);
## - Ouija Ball (Charm, physics `auto_hook`): while it is the rightmost Charm the ball
##   hooks by itself (ThrowLab.ouija_spin; journey J03C40), adding no Value or Mult;
## - Clairvoyance (upgrade, new `reroll_vision`): the visit's first reroll, seen first;
## - Wake the Dead (upgrade, new `sold_return`): the Risen shelf offers an item the run
##   sold, at half price, each item once a run.
## They stayed out of every League but Spectral's own sets and fixtures (ContentSet.PENDING)
## until Spectral went live (E22-L05).
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Shop = preload("res://src/rules/shop.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const C36 = preload("res://tests/mechanics_c36_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const IDS := ["consumable.apparition", "charm.ouija_ball", "shop_upgrade.clairvoyance", "shop_upgrade.wake_the_dead"]
const GONE := ["shop_upgrade.seance_table", "shop_upgrade.echo_stall"]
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
	_expect(not GONE.any(func(id): return items.has(id) or id in Upgrades.KINDS), "the Séance Table and the Echo Stall are gone", failures)
	_pending(failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_apparition(items, failures)
	_ouija(catalogue, items, failures)
	_contracts(failures)
	_clairvoyance(catalogue, failures)
	_wake_the_dead(catalogue, failures)
	_words(items, failures)
	var batch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/batches/E17-D34.json"))
	_expect(batch.landed.map(func(e): return e.id) == IDS and batch.landed.all(func(e): return e.landed_in == "E18-C40"), "batch E17-D34 lands the four in E18-C40", failures)
	var d32: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue/batches/E17-D32.json"))
	_expect(not d32.landed.any(func(e): return e.id in GONE), "batch E17-D32 no longer lists the replaced upgrades", failures)
	_expect(Contracts.validate("catalogue", Contracts.read_json("res://content/catalogue.json")).is_empty(), "the catalogue with the four validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c40: " + label)

## E22-L05: Spectral is live, and its items are shared once unlocked (as Royal's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all four are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.spectral"), "ContentSet.PENDING no longer lists Spectral", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)
	_expect(not GONE.any(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "not the two they replace", failures)

## Apparition is thrown with a ball; its throw holds the oil and floats (no hook).
static func _apparition(items: Dictionary, failures: Array[String]) -> void:
	var house := {"id": "ball.house"}
	var id := "consumable.apparition"
	_expect(Tactics.kind(id).is_empty(), "Apparition is played with a throw, not as an instant tactic", failures)
	_expect(ItemPhysics.roll_rules(house, {}, false, items[id]) == {"oil_hold": true, "float": true}
		and ItemPhysics.roll_rules(house, {}, false, items[id], 2) == {"oil_hold": true, "float": true}, "its throw floats and meets the lane as House Oil, on either roll", failures)
	_expect(not ItemPhysics.roll_rules(house, {}, false, items["consumable.still_air"]).has("float"), "Still Air is unchanged: it holds the oil but may still hook", failures)

## The Ouija Ball's hook is a curve, and the Charm adds nothing to the frame.
static func _ouija(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var item: Dictionary = items["charm.ouija_ball"]
	var hook := float(item.physics.auto_hook)
	_expect(item.effects.is_empty() and Lane.is_curved(hook) and Lane.is_curved(-hook) and hook <= 1.0, "its hook (%.2f) is a curve either way, and it has no effects" % hook, failures)
	var strike := [C36._report(1, ALL, ALL)]
	var open := [C36._report(1, [1, 2, 3, 4, 5, 6], ALL), C36._report(2, [7], [7, 8, 9, 10])]
	for reports in [strike, open]:
		var alone := C36._resolve(catalogue, C36._loadout({}, ["charm.flat_bonus"]), reports)
		var beside := C36._resolve(catalogue, C36._loadout({}, ["charm.flat_bonus", "charm.ouija_ball"]), reports)
		var only := C36._resolve(catalogue, C36._loadout({}, ["charm.ouija_ball"]), reports)
		var none := C36._resolve(catalogue, C36._loadout(), reports)
		_expect(alone.ok and beside.ok and only.ok and beside.score == alone.score and only.score == none.score and beside.mult == alone.mult and beside.pin_value == alone.pin_value,
			"it adds no Value or Mult (%s against %s)" % [str(beside.get("score")), str(alone.get("score"))], failures)
	_expect(ItemPhysics.roll_rules({"id": "ball.house"}, {}, false, item).is_empty(), "it changes no lane rule: its hook is the launch's spin", failures)

static func _contracts(failures: Array[String]) -> void:
	var catalogue: Dictionary = Contracts.read_json("res://content/catalogue.json")
	var refused := func(id: String, physics: Dictionary, words: String) -> bool:
		var copy: Dictionary = catalogue.duplicate(true)
		for item in copy.items:
			if item.id == id: item["physics"] = physics
		return Contracts.validate("catalogue", copy).any(func(e): return String(e).contains(words))
	_expect(refused.call("ball.house", {"float": true}, "only a tactical card floats"), "a ball cannot float", failures)
	_expect(refused.call("consumable.apparition", {"float": true, "spin_response": 1.2}, "no hook to scale"), "a floating throw scales no hook", failures)
	_expect(refused.call("consumable.apparition", {"auto_hook": 0.6}, "tactical card's physics"), "a tactical card has no auto_hook", failures)
	_expect(refused.call("charm.ouija_ball", {"auto_hook": 0.6, "oil_hold": true}, "auto_hook alone"), "a Charm's physics is auto_hook alone", failures)
	_expect(refused.call("charm.ouija_ball", {"auto_hook": 0.0}, "auto_hook alone"), "an auto_hook of 0 is refused", failures)
	_expect(refused.call("charm.flat_bonus", {"mass_scale": 1.2}, "auto_hook alone"), "no other Charm physics", failures)

## Clairvoyance: the vision is exactly what the reroll then offers, and seeing it
## changes nothing.
static func _clairvoyance(catalogue: Dictionary, failures: Array[String]) -> void:
	var matched := 0
	for seed in range(1, 13):
		var run = Inventory.create(catalogue, WOOD, ["ball.echo"], 40)
		run.upgrades.append(Inventory._entry("shop_upgrade.clairvoyance", 6))
		var shop = Shop.create(catalogue, seed)
		shop.open_visit(run, 2)
		var before: Dictionary = shop.to_dict()
		var seen: Array = shop.vision(run)
		_expect(shop.to_dict() == before and run.money == 40, "seed %d: seeing the vision changes nothing" % seed, failures)
		_expect(shop.vision(run) == seen, "seed %d: the vision is the same each time it is seen" % seed, failures)
		if seed % 2 == 0: # a purchase first: the vision follows it
			var index: int = shop.offers.find(shop.offers.filter(func(o): return shop.plan(shop.offers.find(o), run).get("ok", false))[0])
			shop.buy(index, shop.plan(index, run).placements[0].target, run)
			seen = shop.vision(run)
		_expect(not seen.is_empty() and shop.reroll(run).is_empty(), "seed %d: a vision, then the reroll" % seed, failures)
		var offered: Array = shop.offers.filter(func(o): return o.slot != Shop.LICENSE).map(func(o): return {"slot": o.slot, "item_id": o.item_id, "price": o.price})
		if offered == seen: matched += 1
		_expect(shop.vision(run).is_empty(), "seed %d: after the first reroll, no more vision that visit" % seed, failures)
		shop.open_visit(run, 2)
		_expect(not shop.vision(run).is_empty(), "seed %d: a new visit, a new vision" % seed, failures)
	_expect(matched == 12, "the reroll offers what the vision showed, every time (%d of 12)" % matched, failures)
	var plain = Inventory.create(catalogue, WOOD, ["ball.echo"], 40)
	var shop = Shop.create(catalogue, 3)
	shop.open_visit(plain, 2)
	_expect(shop.vision(plain).is_empty(), "without Clairvoyance there is no vision", failures)
	var poor = Inventory.create(catalogue, WOOD, ["ball.echo"], 0)
	poor.upgrades.append(Inventory._entry("shop_upgrade.clairvoyance", 6))
	shop = Shop.create(catalogue, 3)
	shop.open_visit(poor, 2)
	_expect(shop.vision(poor).is_empty(), "a run that cannot pay for the reroll sees nothing", failures)
	poor.upgrades.append(Inventory._entry("shop_upgrade.punch_card", 5))
	_expect(not shop.vision(poor).is_empty(), "with a Punch Card's free reroll it sees again", failures)

## Wake the Dead: a sold item returns on the Risen shelf at half price, once.
static func _wake_the_dead(catalogue: Dictionary, failures: Array[String]) -> void:
	_expect(Shop.SLOT_NAMES[Shop.RISEN] == "Risen", "its shelf is named Risen", failures)
	var run = Inventory.create(catalogue, WOOD, ["ball.echo"], 200)
	run.upgrades.append(Inventory._entry("shop_upgrade.wake_the_dead", 8))
	var shop = Shop.create(catalogue, 7)
	shop.open_visit(run, 2)
	_expect(not shop.offers.any(func(o): return o.slot == Shop.RISEN), "nothing sold: no Risen offer", failures)
	run.charms = [Inventory._entry("charm.flat_bonus", 4), Inventory._entry("charm.vigil", 4)]
	var got_before: int = run.money
	_expect(run.sell("charm:1").is_empty(), "the run sells Flat Bonus", failures)
	var got: int = run.money - got_before
	shop.reroll(run)
	var risen: Array = shop.offers.filter(func(o): return o.slot == Shop.RISEN)
	var half := ceili(int(run.item("charm.flat_bonus").purchase_price) / 2.0)
	_expect(risen.size() == 1 and risen[0].item_id == "charm.flat_bonus" and int(risen[0].price) == half and half >= got,
		"it rises at half its price, rounded up, never under what it sold for (%s; sold for $%d)" % [str(risen), got], failures)
	_expect(shop.selection_log.any(func(e): return e.get("risen", false) and e.item_id == "charm.flat_bonus"), "the pick is logged as risen", failures)
	var discounted = Inventory.create(catalogue, WOOD, ["ball.echo"], 200)
	discounted.upgrades = [Inventory._entry("shop_upgrade.wake_the_dead", 8), Inventory._entry("shop_upgrade.clearance_tag", 5)]
	discounted.charms = [Inventory._entry("charm.flat_bonus", 4)]
	discounted.sell("charm:1")
	var cheap = Shop.create(catalogue, 7)
	cheap.open_visit(discounted, 2)
	_expect(cheap.offers.filter(func(o): return o.slot == Shop.RISEN).map(func(o): return o.price) == [Upgrades.price(half, discounted)], "the Clearance Tag still takes its dollar", failures)
	var index: int = shop.offers.find(risen[0])
	var p: Dictionary = shop.plan(index, run)
	_expect(p.ok and shop.buy(index, p.placements[0].target, run).is_empty() and run.charms.any(func(c): return c.item_id == "charm.flat_bonus") and "charm.flat_bonus" in shop.risen,
		"bought back: Flat Bonus is the run's again (%s)" % str(p), failures)
	var saved = Shop.from_dict(shop.to_dict(), catalogue)
	_expect(saved.risen == ["charm.flat_bonus"], "what has risen survives a save and load", failures)
	run.sell("charm:%d" % (run.charms.map(func(c): return c.item_id).find("charm.flat_bonus") + 1))
	for i in 4:
		shop.reroll(run)
		_expect(not shop.offers.any(func(o): return o.slot == Shop.RISEN and o.item_id == "charm.flat_bonus"), "sold again, it does not rise twice", failures)
	run.sell("charm:1") # Vigil
	shop.reroll(run)
	_expect(shop.offers.filter(func(o): return o.slot == Shop.RISEN).map(func(o): return o.item_id) == ["charm.vigil"], "another sold item rises in its place", failures)
	run.charms.append(Inventory._entry("charm.vigil", 4)) # bought again from an ordinary shelf
	_expect(not "charm.vigil" in shop.returnable(run) and shop.plan(shop.offers.find(shop.offers.filter(func(o): return o.slot == Shop.RISEN)[0]), run).get("reason", "") == "cannot take it now",
		"owned again: it no longer rises, and its offer is refused", failures)
	var full = Inventory.create(catalogue, WOOD, ["ball.echo"], 200)
	full.ledger.append({"match": 1, "kind": "sale", "amount": 0, "item_id": "ball.house"})
	_expect(full.item("ball.house").purchase_price == 0 and shop.returnable(full).is_empty(), "an item with no price never rises", failures)
	var legend: Array = catalogue.items.filter(func(i): return i.rarity == "legendary" and i.category == "charm" and int(i.purchase_price) > 0)
	if not legend.is_empty():
		full.ledger.append({"match": 1, "kind": "sale", "amount": 1, "item_id": legend[0].id})
		_expect(not legend[0].id in shop.returnable(full), "a legendary never rises", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var faces := {"consumable.apparition": ["Floats", "Straight, no lane"], "charm.ouija_ball": ["Hooks by itself", "Rightmost Charm"],
		"shop_upgrade.clairvoyance": ["Sees the reroll", "Kept for the run"], "shop_upgrade.wake_the_dead": ["Sold items return", "Kept for the run"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s: %s" % [id, str(faces[id]), str(face)], failures)
	var texts := {"consumable.apparition": "The ball floats: It runs straight, past the oil and every lane condition", "charm.ouija_ball": "the ball hooks by itself",
		"shop_upgrade.clairvoyance": "See the first reroll's offers before you pay", "shop_upgrade.wake_the_dead": "An item you sold, at half price"}
	for id in texts:
		_expect(ScoreLog.item_text(items[id]).contains(texts[id]), "%s reads \"%s\": %s" % [id, texts[id], ScoreLog.item_text(items[id])], failures)
