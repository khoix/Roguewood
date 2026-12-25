extends RefCounted
## ASTRA-ENDLESS, the owner's backlog (2026-12-20: "During a league game, only items
## from unlocked leagues should ever appear in the shop"): every catalogue item has a
## home League (content/catalogue/homes.json); a League run's shop, given the Leagues
## the player has opened, offers nothing from any other, and keeps that list in its save.
const Shop = preload("res://src/rules/shop.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ThrowLab = preload("res://src/presentation/throw_lab.gd")
const HOMES := ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var house := ContentSet.load_set("house")
	var catalogue: Dictionary = Contracts.read_json("res://content/catalogue.json")
	var homes: Dictionary = Shop.Homes.data.homes
	for item in catalogue.items:
		_expect(String(homes.get(item.id, "")) in HOMES, "%s has a home League (%s)" % [item.id, homes.get(item.id, "none")], failures)
	for id in homes:
		_expect(catalogue.items.any(func(i): return i.id == id), "the home map names a catalogue item: %s" % id, failures)
	var graph := ContentSet.career_graph(house.get("unlocks", ContentSet.LAB_UNLOCKS))
	var fresh := CareerProfile.fresh()
	var opened: Array = ThrowLab.opened_leagues(graph, fresh)
	_expect("house" in opened and "royal" not in opened and "spectral" not in opened, "a new Career has not opened Royal or Spectral (%s)" % str(opened), failures)
	var inv = Inventory.create(catalogue, house.kit.pins, house.kit.deck, int(house.kit.money))
	var shop = Shop.create(catalogue, 41)
	shop.open_leagues = ["house"]
	var away: Array = catalogue.items.filter(func(i): return homes.get(i.id, "") != "house" and float(i.pool_weight) > 0.0 and i.rarity != "legendary" and i.unlock.kind == "initial")
	_expect(not away.is_empty() and away.all(func(i): return shop.ineligibility(i, inv) == "League locked"), "another League's initial items are locked out (%d)" % away.size(), failures)
	for visit in 60:
		shop.open_visit(inv, 1 + visit % 8)
		for offer in shop.offers:
			_expect(offer.item_id == "" or homes[offer.item_id] == "house", "a House-only run is offered a House item (%s)" % offer.item_id, failures)
	var both = Shop.create(catalogue, 41)
	both.open_leagues = ["house", "royal"]
	var royal: Array = away.filter(func(i): return homes[i.id] == "royal")
	_expect(not royal.is_empty() and royal.all(func(i): return both.ineligibility(i, inv) != "League locked"), "an opened League's items may be offered", failures)
	var saved = Shop.from_dict(JSON.parse_string(JSON.stringify(shop.to_dict())), catalogue)
	_expect(saved.open_leagues == ["house"], "the opened Leagues survive a save", failures)
	var old: Dictionary = shop.to_dict()
	old.erase("open_leagues")
	_expect(Shop.from_dict(old, catalogue).open_leagues.is_empty(), "a run saved before the filter keeps its whole pool", failures)
	_expect(not shop.tour and shop.reroll_cost(inv) == Shop.create(catalogue, 41).reroll_cost(inv), "a League shop keeps its reroll price (the tour's $1 is the tour's)", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("league_shop: " + label)
