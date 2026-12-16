extends SceneTree
## The control uses the review's original Charms, with today's other items.
const Probe = preload("res://tools/charm_comparison.gd")
const Sim = Probe.Sim

func _initialize() -> void:
	var failures := run()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("ROGUEWOOD_CHARM_COMPARISON_TEST_OK")
	quit(0 if failures.is_empty() else 1)

static func run() -> Array[String]:
	var failures: Array[String] = []
	var content := Sim.ContentSet.load_set("house")
	var stock: Dictionary = content.catalogue
	var before := stock.duplicate(true)
	var expected := {"historical": [1560, 1040], "cap5": [910, 1040], "spare10": [1560, 1560],
		"both": [910, 1560], "live": [1560, 1820]}
	for key in expected:
		var catalogue := stock if key == "live" else Probe._catalogue(stock, Probe.VARIANTS[key])
		var inventory = Sim.RunInventory.create(catalogue, content.kit.pins, content.kit.deck)
		var scores := Probe._scores(catalogue, int(inventory.item(Probe.COUNTER).effects[0].get("per_max", 0)),
			int(inventory.item(Probe.SPARE).effects[0].amount))
		if scores.is_empty() or [scores.spare[Probe.COUNTER], scores.spare[Probe.SPARE]] != expected[key]:
			failures.append("Unexpected nine-plus-one result for " + key)
	if stock != before: failures.append("A tuning probe modified the live catalogue")
	var previous_profile := Sim.profile
	Sim.profile = Sim.PROFILES.novice
	var shelf := Probe._controlled_shelf(content)
	Sim.profile = previous_profile
	for name in ["smart", "spare_kit"]:
		if shelf[name] != [Probe.COUNTER, Probe.COUNTER]:
			failures.append("Unexpected novice $5 choice for " + name)

	# One sale on an affordable shelf, followed by a replacement shelf and a title.
	var buyer = Sim.RunInventory.create(stock, content.kit.pins, content.kit.deck, 5)
	var shop = Sim.Shop.create(stock, 1)
	var observations := {"shelves": [], "winning_charm_sets": {}}
	for id in [Probe.COUNTER, Probe.SPARE]:
		shop.offers.append({"slot": shop.offers.size(), "item_id": id, "price": 5, "sold": false})
	Probe._observe_shelf(buyer, shop, observations)
	var errors: Array = shop.buy(1, "charm:new", buyer)
	if not errors.is_empty(): failures.append("Could not buy Spare Change " + str(errors))
	shop.offers = []
	Probe._observe_title(buyer, {"outcome": "lost"}, observations)
	Probe._observe_title(buyer, {"outcome": "won"}, observations)
	var stats := Sim.new_stats(24)
	stats.won = 1
	stats.by_seed = [2, 24, 23]
	var summary := Probe._summary(stats, observations, [2, 23, 24], 24)
	if summary.paired_offers != {"neither": 0, "counter_only": 0, "spare_only": 1, "both": 0}:
		failures.append("Lost a purchase when the shelf changed")
	if summary.winning_charm_sets != {Probe.SPARE: 1}:
		failures.append("Incorrect winning Charm set")
	if summary.delta_vs_historical != {"more_matches": 1, "fewer_matches": 1, "titles_gained": 1, "titles_lost": 1}:
		failures.append("Did not compare titles by seed")
	return failures
