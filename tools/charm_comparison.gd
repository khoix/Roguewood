extends SceneTree
## Review 5a. Compare both $5 Charms without editing the catalogue or E24a.
## godot --headless --path . --script res://tools/charm_comparison.gd -- \
##   --content=house --profile=novice --only=smart,spare_kit --variants=live --runs=60 --first-seed=301
## --runs=0 checks only the three controlled frames and a two-Charm shelf.
## Every run includes the historical control (uncapped Pin Counter, +6 Spare
## Change). Other items use current tuning throughout. The live row reads
## both Charms from the catalogue as shipped (+12 Spare Change in W19-12b).
## Omit --variants to include cap5, spare10 and both as well.
## Each simulation replays the same seed range with the real shop and synthetic
## pinfall. Only first shelves, before any rerolls, count as paired offers.
const Sim = preload("res://tools/slice_strategies.gd")
const COUNTER := "charm.pin_counter"
const SPARE := "charm.spare_change"
const VARIANTS := { # [Pin Counter ceiling (0 means none), Spare Change Mult]
	"historical": [0, 6], "cap5": [5, 6], "spare10": [0, 10], "both": [5, 10], "live": [],
}

func _init() -> void:
	var args := {"content": "house", "profile": "novice", "only": "smart,spare_kit", "runs": "4",
		"first-seed": "1", "variants": ",".join(VARIANTS.keys()), "out": ""}
	for option in OS.get_cmdline_user_args():
		var parts := option.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2 or not args.has(parts[0]):
			_fail("Unknown option " + option)
			return
		args[parts[0]] = parts[1]
	if args.content not in Sim.ContentSet.LEAGUES or not Sim.PROFILES.has(args.profile):
		_fail("Unknown League or player profile")
		return
	var policies := Sim.strategies(args.content)
	policies.merge(Sim.comparison_strategies())
	var names := Array(args.only.split(","))
	var variants := Array(args.variants.split(","))
	if not names.all(func(n): return policies.has(n)) or not variants.all(func(v): return VARIANTS.has(v)):
		_fail("Unknown strategy or tuning variant")
		return
	if not args.runs.is_valid_int() or not args["first-seed"].is_valid_int() or int(args.runs) < 0 or int(args["first-seed"]) < 1:
		_fail("Expected --runs >= 0 and --first-seed >= 1")
		return
	var content := Sim.ContentSet.load_set(args.content)
	if not content.errors.is_empty():
		_fail(str(content.errors))
		return
	var runs := int(args.runs)
	var first := int(args["first-seed"])
	var report := {"league": args.content, "profile": args.profile, "runs": runs, "first_seed": first, "variants": {}}
	Sim.profile = Sim.PROFILES[args.profile]
	var historical := {}
	var match_count := 0
	for division in content.divisions: match_count += division.matches.size()
	var stock: Dictionary = content.catalogue
	for key in VARIANTS:
		if key != "historical" and key not in variants: continue
		content.catalogue = stock if key == "live" else _catalogue(stock, VARIANTS[key])
		var inventory = Sim.RunInventory.create(content.catalogue, content.kit.pins, content.kit.deck)
		var counter_cap := int(inventory.item(COUNTER).effects[0].get("per_max", 0))
		var spare_mult := int(inventory.item(SPARE).effects[0].amount)
		var frames := _scores(content.catalogue, counter_cap, spare_mult)
		if frames.is_empty():
			_fail("Clean House scores disagree with the hand calculation for " + key)
			return
		var row := {"counter_cap": counter_cap, "spare_mult": spare_mult, "clean_house": frames, "strategies": {}}
		row["controlled_shelf"] = _controlled_shelf(content)
		report.variants[key] = row
		if runs == 0: continue
		for name in names:
			var stats := Sim.new_stats(match_count)
			var observations := {"shelves": [], "winning_charm_sets": {}}
			stats.on_shop = _observe_shelf.bind(observations)
			stats.on_attempt_end = _observe_title.bind(observations)
			for seed_value in range(first, first + runs):
				Sim._attempt(name, policies[name], seed_value, content, false, stats)
			if stats.by_seed.size() != runs:
				_fail("Incomplete attempt in " + key + "/" + name)
				return
			if key == "historical": historical[name] = stats.by_seed
			row.strategies[name] = _summary(stats, observations, historical[name], match_count)
	var json := JSON.stringify(report, "  ")
	if args.out.is_empty():
		print(json)
	else:
		var file := FileAccess.open(args.out, FileAccess.WRITE)
		if file == null:
			_fail("Cannot write " + args.out)
			return
		file.store_string(json)
	print("ROGUEWOOD_CHARM_COMPARISON_OK")
	quit(0)

func _fail(message: String) -> void:
	printerr(message)
	quit(1)

static func _catalogue(stock: Dictionary, tuning: Array) -> Dictionary:
	var catalogue := stock.duplicate(true)
	for item in catalogue.items:
		if item.id == COUNTER:
			item.effects[0].erase("per_max")
			if tuning[0] > 0: item.effects[0].per_max = tuning[0]
		if item.id == SPARE: item.effects[0].amount = tuning[1]
	return catalogue

## One Charm, ten Wood pins, a straight Clean House Ball. Check each bank
## independently of FrameRules, including the nine-pin open frame.
static func _scores(catalogue: Dictionary, counter_cap: int, spare_mult: int) -> Dictionary:
	var frames := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var pins := {}
	for position in Sim.ALL: pins[position] = "pin.wood"
	for outcome in ["strike", "spare", "open"]:
		var first: Array = Sim.ALL if outcome == "strike" else Sim.ALL.slice(0, 9)
		var reports := [Sim._report(1, first, Sim.ALL, "ball.house", 0.0, rng)]
		if outcome != "strike":
			reports.append(Sim._report(2, [10] if outcome == "spare" else [], [10], "ball.house", 0.0, rng))
		for roll in reports: roll.roll_result.accuracy = "clean"
		var value: int = {"strike": 150, "spare": 130, "open": 100}[outcome]
		var mult: int = {"strike": 4, "spare": 2, "open": 1}[outcome]
		frames[outcome] = {}
		for id in [COUNTER, SPARE]:
			var built := Sim.Builder.build({"pins": pins, "charms": [id]}, catalogue, reports)
			if not built.ok: return {}
			var result := Sim.Rules.resolve(built.frame)
			var bonus := spare_mult if outcome == "spare" else 0
			if id == COUNTER:
				bonus = mini(9 if outcome == "open" else 10, counter_cap if counter_cap > 0 else 10)
			if not result.ok or result.category != outcome or result.score != value * (mult + bonus): return {}
			frames[outcome][id] = result.score
	return frames

## Pairs can be rare. Give each buyer exactly $5 with its starting kit, no
## other offers and no upcoming boss. Test both orders to expose tie-breaking.
## An entry gives the purchase with Pin Counter first, then Spare Change first.
static func _controlled_shelf(content: Dictionary) -> Dictionary:
	var picks := {"smart": [], "spare_kit": []}
	for name in picks:
		var policy: Dictionary = Sim.comparison_strategies().spare_kit if name == "spare_kit" else {}
		for ids in [[COUNTER, SPARE], [SPARE, COUNTER]]:
			var run = Sim.RunInventory.create(content.catalogue, content.kit.pins, content.kit.deck, 5)
			var shop = Sim.Shop.create(content.catalogue, 1)
			for id in ids:
				shop.offers.append({"slot": shop.offers.size(), "item_id": id, "price": run.item(id).purchase_price, "sold": false})
			var stats := Sim.new_stats(0)
			Sim._smart_shop(run, shop, content.catalogue, stats, 0, [], 1, [], policy)
			picks[name].append(stats.bought.keys().front() if not stats.bought.is_empty() else "neither")
	return picks

## Keep the original offer records until the attempt finishes. Shop.buy marks
## each as sold. A reroll replaces the shelf without changing the old records.
static func _observe_shelf(run, shop, observations: Dictionary) -> void:
	var pair := {}
	for i in shop.offers.size():
		var offer: Dictionary = shop.offers[i]
		if offer.item_id in [COUNTER, SPARE] and shop.plan(i, run).ok:
			pair[offer.item_id] = offer
	if pair.size() == 2: observations.shelves.append(pair)

static func _observe_title(run, league, observations: Dictionary) -> void:
	if league.outcome != "won": return
	var ids: Array = run.charms.map(func(c): return c.item_id)
	ids.sort()
	var key := ",".join(ids)
	observations.winning_charm_sets[key] = observations.winning_charm_sets.get(key, 0) + 1

static func _summary(stats: Dictionary, observations: Dictionary, historical: Array, match_count: int) -> Dictionary:
	var pairs := {"neither": 0, "counter_only": 0, "spare_only": 0, "both": 0}
	for pair in observations.shelves:
		var counter: bool = pair[COUNTER].sold
		var spare: bool = pair[SPARE].sold
		if counter and spare: pairs.both += 1
		elif counter: pairs.counter_only += 1
		elif spare: pairs.spare_only += 1
		else: pairs.neither += 1
	var delta := {"more_matches": 0, "fewer_matches": 0, "titles_gained": 0, "titles_lost": 0}
	for i in historical.size():
		if stats.by_seed[i] > historical[i]: delta.more_matches += 1
		if stats.by_seed[i] < historical[i]: delta.fewer_matches += 1
		if stats.by_seed[i] == match_count and historical[i] < match_count: delta.titles_gained += 1
		if stats.by_seed[i] < match_count and historical[i] == match_count: delta.titles_lost += 1
	return {"titles": stats.won, "division1_clears": stats.d1, "matches_won_by_seed": stats.by_seed,
		"boss_by_division": Sim._boss_table(stats.bosses), "delta_vs_historical": delta,
		"paired_offers": pairs, "winning_charm_sets": observations.winning_charm_sets,
		"purchases": {COUNTER: stats.bought.get(COUNTER, 0), SPARE: stats.bought.get(SPARE, 0)}}
