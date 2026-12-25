extends RefCounted
## E18-C46 (DC-FO3, W20-9, batch E17-D38): the rest of Foundry's initial items, four
## instant tactical cards and two shop upgrades (D13), each through the real rules:
## - the Powder Keg: before roll 1 a rack pin is named; this frame it bursts as it falls
##   (LaneWorld's burst_spots, the Fuse Pin's rule) and adds no Value (context `keg`);
## - Quench: no pin cracks for the rest of the match (RunInventory.apply_frame's
##   `quenched`: Brittle Rack, Hairline Crack and a Glass Pin's break draw nothing);
## - the Hard Hat: before roll 2 the standing pins are braced (LaneWorld's `braced`,
##   physics_test's _braced), and each pin the ball knocks down itself pays +10 Value;
## - Blowdown: in a Pressure Gauge match, $2 paid as it is played, the frame banks in full;
## - the Smelter: once a visit, an owned item melts into a random one of its category a
##   rarity up, in its place (two of one rarity at first; W20-14, G17);
## - the Pattern Shop: once a visit, another copy of an owned item for $1 less than its
##   price (+$2 at first; W20-14, G17).
## They stayed out of every League but Foundry's own sets and fixtures (ContentSet.PENDING)
## until Foundry went live (W20-12).
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Authored = preload("res://src/content/authored_batches.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Shop = preload("res://src/rules/shop.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const C42 = preload("res://tests/mechanics_c42_test.gd")
const Homes = preload("res://content/catalogue/homes.json")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const CARDS := ["consumable.powder_keg", "consumable.quench", "consumable.hard_hat", "consumable.blowdown"]
const IDS := ["consumable.powder_keg", "consumable.quench", "consumable.hard_hat", "consumable.blowdown", "shop_upgrade.smelter", "shop_upgrade.pattern_shop"]
const GAUGE := "boss_rule.pressure_gauge"
const BRITTLE := "boss_rule.brittle_rack"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = Contracts.read_json("res://content/catalogue.json")
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	var ready := func(id): return items.has(id) and items[id].completeness.mechanics and float(items[id].pool_weight) > 0.0 and items[id].unlock.kind == "initial" and int(items[id].earliest_division) == 1 and Homes.data.homes.get(id, "") == "foundry"
	_expect(IDS.all(ready),
		"the six are in the catalogue, implemented, initial, Foundry's, offered (W20-12)", failures)
	if not IDS.all(func(id): return items.has(id)):
		return failures
	_pending(failures)
	_batches(failures)
	_keg(catalogue, failures)
	_quench(catalogue, failures)
	_hard_hat(catalogue, failures)
	_blowdown(catalogue, failures)
	_smelter(catalogue, failures)
	_smelt_places(catalogue, failures)
	_pattern_shop(catalogue, failures)
	_saves(catalogue, failures)
	_words(items, failures)
	_expect(Contracts.validate("catalogue", catalogue).is_empty(), "the catalogue with the six validates", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c46: " + label)

static func _loadout(pins: Dictionary = {}, extra: Dictionary = {}) -> Dictionary:
	var rack := {}
	for p in ALL: rack[p] = pins.get(p, "pin.wood")
	var out := {"pins": rack, "charms": []}
	out.merge(extra, true)
	return out

static func _resolve(catalogue: Dictionary, loadout: Dictionary, reports: Array, extras: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	var built := Builder.build(loadout, catalogue, reports, extras, context)
	if not built.ok:
		return {"ok": false, "errors": built.errors}
	var result := Rules.resolve(built.frame)
	result["frame"] = built.frame
	return result

static func _all(id: String) -> Array:
	var out: Array = []
	for i in 10: out.append(id)
	return out

static func _run(catalogue: Dictionary, pins: Array = _all("pin.wood"), deck: Array = ["ball.house"], money: int = 30) -> RefCounted:
	var run = Inventory.create(catalogue, pins, deck, money)
	run.seed_effects(46)
	return run

static func _at(roll_index: int, rules: Array = [], actions: Array = [], run: RefCounted = null, thrown: int = 0, quenched: bool = false) -> Dictionary:
	return {"roll_index": roll_index, "thrown": thrown, "boss": not rules.is_empty(), "rules": rules, "rack": {}, "run": run, "actions": actions, "mended": false, "quenched": quenched}

## Numbers as JSON reads them (a literal's 2 and the catalogue's 2.0 are one amount).
static func _plain(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))

static func _events(result: Dictionary, source: String) -> Array:
	return result.get("events", []).filter(func(e): return String(e.get("source", "")) == source)

## W20-12 (E22-L06): Foundry is live, and its items are shared once unlocked (as Spectral's).
static func _pending(failures: Array[String]) -> void:
	for set_id in ["house", "neon", "salvage", "royal", "spectral", "foundry", "slice"]:
		var ids: Array = ContentSet.load_set(set_id).catalogue.items.map(func(i): return i.id)
		_expect(IDS.all(func(id): return id in ids), "%s: all six are in its catalogue" % set_id, failures)
	_expect(not ContentSet.PENDING.has("league.foundry"), "ContentSet.PENDING no longer lists Foundry", failures)
	var graph: Dictionary = ContentSet.career_graph()
	_expect(graph.errors.is_empty() and IDS.all(func(id): return graph.catalogue.items.any(func(i): return i.id == id)), "the production Career graph has them", failures)

## E17-D38 lands the six in E18-C46.
static func _batches(failures: Array[String]) -> void:
	var by_name := {}
	for batch in Authored.load_all():
		by_name[batch.data.batch] = batch.data
	var d38: Dictionary = by_name.get("E17-D38", {})
	_expect(d38.get("definitions", [null]).is_empty() and d38.get("landed", []).map(func(l): return l.id) == IDS and d38.landed.all(func(l): return l.landed_in == "E18-C46"),
		"batch E17-D38 lands the six in E18-C46", failures)

static func _keg(catalogue: Dictionary, failures: Array[String]) -> void:
	var id := "consumable.powder_keg"
	var primed := [{"kind": "keg", "item_id": id, "roll": 1, "position": 5, "pin": "pin.ruby"}]
	_expect(Tactics.kind(id) == "keg" and Tactics.blocked(id, _at(1)).is_empty(), "the Powder Keg is an instant tactic played before roll 1", failures)
	_expect(Tactics.blocked(id, _at(2)) == "Powder Keg is played at the start of a frame, before roll 1." and not Tactics.blocked(id, _at(1, [], [], null, 1)).is_empty(),
		"refused once a roll is thrown", failures)
	_expect(Tactics.keg(primed) == 5 and Tactics.keg([]) == 0 and Tactics.blocked(id, _at(1, [], primed)) == "Powder Keg: A pin is already primed this frame.", "the spot it primed; one a frame", failures)
	# A strike on a Wood rack with a Ruby Pin at 5 wearing a Lead Weight (+15 Value), and a
	# Page Pin at 6 (it copies a neighbour's Value): the keg's pin adds no Value.
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var rack := {5: "pin.ruby", 6: "pin.page"}
	var mods := {"pin_mods": {5: "pin_mod.lead_weight"}}
	var plain := _resolve(catalogue, _loadout(rack, mods), strike)
	var kegged := _resolve(catalogue, _loadout(rack, mods), strike, {}, {"keg": 5})
	var five: Array = _events(kegged, "pin:5").filter(func(e): return e.op == "add_value")
	var five_plain: float = _events(plain, "pin:5").filter(func(e): return e.op == "add_value").reduce(func(a, e): return a + float(e.amount), 0.0)
	var page: float = _events(kegged, "pin:6").filter(func(e): return e.op == "add_value").reduce(func(a, e): return a + float(e.amount), 0.0)
	var page_plain: float = _events(plain, "pin:6").filter(func(e): return e.op == "add_value").reduce(func(a, e): return a + float(e.amount), 0.0)
	_expect(plain.ok and kegged.ok and five.size() >= 2 and five.all(func(e): return float(e.amount) == 0.0 and float(e.get("keg_from", 0.0)) > 0.0)
		and kegged.pin_value == plain.pin_value - five_plain and page == page_plain,
		"the keg's pin adds no Value, its own or its modification's (%s lost), and a neighbour's copy still sees the full Value (%s)" % [str(five_plain), str(page)], failures)
	var lines: Array = ScoreLog.steps(kegged, kegged.frame).map(func(s): return String(s.text))
	_expect(lines.any(func(l): return l.begins_with("Pin 5 ") and l.contains("(Powder Keg: 10 lost in the burst)")) and lines.any(func(l): return l.contains("(Powder Keg: 15 lost in the burst)")),
		"the log names what the burst cost, the pin's and its modification's: %s" % str(lines.filter(func(l): return l.contains("Pin 5"))), failures)
	var bad: Dictionary = kegged.frame.duplicate(true)
	bad.context["keg"] = 11
	_expect(Rules.validate(bad).has("context.keg is a rack spot, 1..10"), "a keg off the rack is refused", failures)
	_expect(Tactics.text(primed[0], {"pin.ruby": "Ruby Pin"}) == "Powder Keg: Pin 5 (Ruby Pin) was primed to burst as it fell, and added no Value this frame.", "the keg's rule line", failures)
	_expect(Tactics.KEG_BURST == {"radius": 0.3, "impulse": 0.6}, "the keg bursts as a Fuse Pin does (0.3 m, 0.6 N·s)", failures)

static func _quench(catalogue: Dictionary, failures: Array[String]) -> void:
	var id := "consumable.quench"
	_expect(Tactics.kind(id) == "quench", "Quench is an instant tactic", failures)
	var wood = _run(catalogue)
	var glass = _run(catalogue)
	glass.rack[3] = Inventory._entry("pin.glass", 6)
	var hairline = _run(catalogue)
	hairline.rack[4].mod = "pin_mod.hairline_crack"
	var ruby = _run(catalogue)
	ruby.rack[2] = Inventory._entry("pin.ruby", 5)
	_expect(Tactics.blocked(id, _at(1, [], [], wood)) == "Quench is played when a pin can crack: Brittle Rack, Hairline Crack or a Glass Pin."
		and not Tactics.blocked(id, _at(1, [BRITTLE], [], wood)).is_empty(), "refused when nothing can crack (all Wood, even under Brittle Rack)", failures)
	_expect(Tactics.blocked(id, _at(1, [], [], glass)).is_empty() and Tactics.blocked(id, _at(2, [], [], hairline)).is_empty() and Tactics.blocked(id, _at(1, [BRITTLE], [], ruby)).is_empty()
		and not Tactics.blocked(id, _at(1, [], [], ruby)).is_empty(),
		"played before any roll when a Glass Pin, a Hairline Crack, or a pin under Brittle Rack can crack", failures)
	_expect(Tactics.blocked(id, _at(1, [], [], glass, 0, true)) == "Quench: No pin can crack for the rest of this match already.", "once a match", failures)
	var waived := [{"kind": "waive_rule", "item_id": "consumable.rule_waiver", "roll": 1, "rules": [BRITTLE]}]
	_expect(not Tactics.blocked(id, _at(1, [BRITTLE], waived, ruby)).is_empty(), "nothing to quench once a Rule Waiver lifted Brittle Rack", failures)
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	# A Glass Pin breaks into Wood half the time; quenched it never draws.
	for pair in [[glass, 3, "pin.glass"], [hairline, 4, "pin_mod.hairline_crack"]]:
		var quenched = Inventory.from_dict(pair[0].to_dict(), catalogue)
		var open = Inventory.from_dict(pair[0].to_dict(), catalogue)
		var built := Builder.build(quenched.loadout(), catalogue, strike)
		var result := Rules.resolve(built.frame)
		var state := int(quenched.effects_state)
		quenched.apply_frame(result, built.frame, 0, true)
		open.apply_frame(result, built.frame)
		var kept: String = quenched.rack[pair[1]].item_id if pair[2].begins_with("pin.") else quenched.rack[pair[1]].mod
		_expect(int(quenched.effects_state) == state and kept == pair[2] and quenched.transformed.is_empty() and int(open.effects_state) != state,
			"quenched, the %s draws nothing and stays (an unquenched run draws)" % pair[2], failures)
	# Brittle Rack at 100%: every fallen pin but Wood cracks; quenched, none does.
	var brittle = Inventory.from_dict(ruby.to_dict(), catalogue)
	var calm = Inventory.from_dict(ruby.to_dict(), catalogue)
	var built := Builder.build(brittle.loadout(), catalogue, strike)
	var result := Rules.resolve(built.frame)
	brittle.apply_frame(result, built.frame, 100)
	var state := int(calm.effects_state)
	calm.apply_frame(result, built.frame, 100, true)
	_expect(brittle.rack[2].item_id == "pin.wood" and calm.rack[2].item_id == "pin.ruby" and int(calm.effects_state) == state, "under Brittle Rack the Ruby Pin cracks; quenched it stays Ruby", failures)
	_expect(Tactics.text({"kind": "quench", "item_id": id, "roll": 1}, {}) == "Quench: No pin cracks for the rest of this match.", "Quench's rule line", failures)

static func _hard_hat(catalogue: Dictionary, failures: Array[String]) -> void:
	var id := "consumable.hard_hat"
	var played := [{"kind": "brace", "item_id": id, "roll": 2}]
	_expect(Tactics.kind(id) == "brace" and Tactics.blocked(id, _at(2)).is_empty() and Tactics.blocked(id, _at(1)) == "Hard Hat is played before roll 2.",
		"the Hard Hat is played before roll 2 only", failures)
	_expect(Tactics.braced(played, 2) and not Tactics.braced(played, 1) and not Tactics.braced([], 2) and Tactics.blocked(id, _at(2, [], played)) == "Hard Hat: The pins are already braced this roll.",
		"it braces that roll; one a roll", failures)
	var first := C42._caused(1, [[1, "ball"], [2, "pin", 1], [3, "ball"]], ALL)
	var standing := [4, 5, 6, 7, 8, 9, 10]
	var second := C42._caused(2, [[5, "ball"], [8, "ball"], [9, "ball"]], standing)
	var plain := _resolve(catalogue, _loadout(), [first, second])
	var braced := _resolve(catalogue, _loadout(), [first, second], {2: [id]})
	var per: Array = _events(braced, "roll:2").filter(func(e): return e.get("per", "") == "direct")
	_expect(plain.ok and braced.ok and per.size() == 1 and int(per[0].count) == 3 and braced.pin_value == plain.pin_value + 30.0 and _events(braced, "roll:1").filter(func(e): return e.get("per", "") == "direct").is_empty(),
		"each of the three pins the ball knocks down itself on roll 2 pays +10; roll 1 pays nothing (%s against %s)" % [str(braced.get("pin_value", braced.get("errors"))), str(plain.get("pin_value"))], failures)
	_expect(Tactics.text(played[0], {}) == "Hard Hat: Only the ball could knock pins down on roll 2, +10 Value for each.", "the Hard Hat's rule line", failures)

static func _blowdown(catalogue: Dictionary, failures: Array[String]) -> void:
	var id := "consumable.blowdown"
	var rich = _run(catalogue)
	var poor = _run(catalogue, _all("pin.wood"), ["ball.house"], 1)
	var blown := [{"kind": "blowdown", "item_id": id, "roll": 1}]
	_expect(Tactics.kind(id) == "blowdown" and Tactics.blocked(id, _at(1, [GAUGE], [], rich)).is_empty() and Tactics.blocked(id, _at(2, [GAUGE, "boss_rule.heavy_set"], [], rich)).is_empty(),
		"Blowdown is played before either roll in a Pressure Gauge match", failures)
	_expect(Tactics.blocked(id, _at(1, [BRITTLE], [], rich)) == "Blowdown is played in a match with Pressure Gauge." and Tactics.blocked(id, _at(1, [GAUGE], [], poor)) == "Blowdown costs $2 to play."
		and Tactics.blocked(id, _at(1, [GAUGE], blown, rich)) == "Blowdown: Pressure Gauge is already lifted this frame.",
		"refused without Pressure Gauge, without $2, or once played this frame", failures)
	var waived := [{"kind": "waive_rule", "item_id": "consumable.rule_waiver", "roll": 1, "rules": [GAUGE]}]
	_expect(not Tactics.blocked(id, _at(1, [GAUGE], waived, rich)).is_empty(), "refused once a Rule Waiver lifted the rules", failures)
	_expect(Tactics.active_rules([GAUGE, "boss_rule.heavy_set"], blown) == ["boss_rule.heavy_set"] and Tactics.active_rules([GAUGE], []) == [GAUGE], "it lifts Pressure Gauge, and only it, for the frame", failures)
	var small := _resolve(catalogue, _loadout(), [Scoring.report(1, [1, 2], ALL), Scoring.report(2, [], [3, 4, 5, 6, 7, 8, 9, 10])], {}, {"match_target": 1000})
	var gauged := RivalRules.bank([GAUGE], small)
	var lifted := RivalRules.bank(Tactics.active_rules([GAUGE], blown), small)
	_expect(small.ok and int(gauged.score) == 0 and int(lifted.score) == int(small.score) and int(small.score) > 0, "a frame under the needle banks nothing under Pressure Gauge, and in full when blown down (%d)" % int(small.score), failures)
	var money: int = rich.money
	_expect(rich.pay(Tactics.BLOWDOWN_COST, "tactic", id).is_empty() and rich.money == money - 2 and rich.ledger[-1].kind == "tactic" and int(rich.ledger[-1].amount) == 2,
		"its $2 is paid as a tactic (%s)" % str(rich.ledger[-1]), failures)
	_expect(Tactics.text(blown[0], {}) == "Blowdown: Pressure Gauge was lifted for this frame ($2 paid).", "Blowdown's rule line", failures)

static func _smelter(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue)
	var shop = Shop.create(catalogue, 46)
	shop.open_visit(run, 1)
	for id in ["charm.flat_bonus", "charm.house_favorite"]:
		run.place(id, 4, "charm:new")
	_expect(shop.meltable(run).is_empty(), "without the Smelter nothing melts", failures)
	_expect(run.place("shop_upgrade.smelter", 6, "upgrade:new").is_empty() and Upgrades.kind("shop_upgrade.smelter") == "smelt", "the Smelter is a shop upgrade (smelt)", failures)
	_expect(shop.meltable(run) == ["charm:1", "charm:2"], "either common Charm can melt; the Wood Pins and the House Ball cannot (%s)" % str(shop.meltable(run)), failures)
	var pool: Array = shop.smelt_pool(run, "charm:1")
	_expect(not pool.is_empty() and pool.all(func(i): return i.category == "charm" and i.rarity == "uncommon" and float(i.pool_weight) > 0.0), "one pours an uncommon Charm the shop could offer (%d)" % pool.size(), failures)
	_expect(Shop.next_rarity("common") == "uncommon" and Shop.next_rarity("rare") == "epic" and Shop.next_rarity("epic").is_empty() and Shop.next_rarity("legendary").is_empty(),
		"one rarity up; an epic has none the shop sells", failures)
	for ref in ["rack:1", "charm:9", "upgrade:1"]:
		_expect(not shop.smelt(ref, run).errors.is_empty() and run.charms.size() == 2 and shop.smelted == 0, "%s cannot melt, and asking changes nothing" % ref, failures)
	var twin = Inventory.from_dict(run.to_dict(), catalogue)
	var twin_shop = Shop.from_dict(shop.to_dict(), catalogue)
	var money: int = run.money
	var poured: Dictionary = shop.smelt("charm:1", run)
	_expect(poured.errors.is_empty() and run.charms.size() == 2 and run.charms[0].item_id == poured.item_id and int(run.charms[0].paid) == 0 and pool.any(func(i): return i.id == poured.item_id)
		and run.charms[1].item_id == "charm.house_favorite" and poured.melted == "charm.flat_bonus" and run.money == money,
		"the first melts into one %s in its own slot, for nothing; the second is untouched (%s)" % [poured.item_id, str(poured)], failures)
	_expect(run.ledger.filter(func(r): return r.kind == "melt").map(func(r): return r.item_id) == ["charm.flat_bonus"] and shop.smelted == shop.visit
		and shop.selection_log[-1].slot == Shop.SMELTER and shop.selection_log[-1].melted == poured.melted, "the ledger keeps the melt; the shop logs the pour", failures)
	var again: Dictionary = twin_shop.smelt("charm:1", twin)
	_expect(again.item_id == poured.item_id, "the pour is the shop stream's: the same state pours the same (%s)" % again.item_id, failures)
	_expect(shop.meltable(run).is_empty() and not shop.smelt("charm:2", run).errors.is_empty() and run.charms[1].item_id == "charm.house_favorite", "once a visit", failures)
	shop.open_visit(run, 1)
	_expect("charm:2" in shop.meltable(run), "the next visit melts again (%s)" % str(shop.meltable(run)), failures)
	var later: Dictionary = shop.smelt("charm:2", run)
	_expect(later.errors.is_empty() and run.charms.map(func(c): return c.item_id) == [poured.item_id, later.item_id], "a pour takes the melted one's place in the row (%s)" % str(run.charms.map(func(c): return c.item_id)), failures)
	# No partner is needed (W20-14): one of each kind and rarity, and each melts alone.
	var mixed = _run(catalogue)
	mixed.place("shop_upgrade.smelter", 6, "upgrade:new")
	mixed.place("charm.flat_bonus", 4, "charm:new")
	mixed.place("charm.finisher", 6, "charm:new")
	mixed.rack[2] = Inventory._entry("pin.oak", 4)
	var mixed_shop = Shop.create(catalogue, 46)
	mixed_shop.open_visit(mixed, 1)
	var alone: Array = mixed_shop.meltable(mixed)
	alone.sort()
	_expect(alone == ["charm:1", "charm:2", "rack:2"], "a lone Charm of each rarity and a lone pin can each melt (%s)" % str(alone), failures)
	_expect(mixed_shop.smelt_pool(mixed, "charm:2").all(func(i): return i.category == "charm" and i.rarity == "rare"), "an uncommon Charm pours a rare one", failures)

## A rack pin's place, a modification and a modified ball card.
static func _smelt_places(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, _all("pin.wood"), ["ball.hook", "ball.hammer", "ball.workhorse"])
	run.place("shop_upgrade.smelter", 6, "upgrade:new")
	run.rack[2] = Inventory._entry("pin.oak", 4)
	run.rack[2].mod = "pin_mod.brass_cap"
	run.rack[3] = Inventory._entry("pin.gold", 4)
	var shop = Shop.create(catalogue, 46)
	shop.open_visit(run, 1)
	var uids: Array = run.cards.keys()
	uids.sort()
	run.place("ball_mod.chalk_grip", 4, "card:" + uids[0])
	var among: Array = shop.meltable(run)
	_expect("rack:2" in among and "rack:3" in among and "mod-rack:2" in among and "mod-card:" + uids[0] in among and "card:" + uids[2] in among and "card:" + uids[0] not in among and "rack:1" not in among,
		"pins, modifications and bare ball cards can melt; a ball card wearing a modification cannot, nor a Wood Pin (%s)" % str(among), failures)
	var pins: Dictionary = shop.smelt("rack:2", run)
	_expect(pins.errors.is_empty() and run.rack[2].item_id == pins.item_id and run.item(pins.item_id).rarity == "uncommon" and run.rack[2].mod == "pin_mod.brass_cap" and run.rack[3].item_id == "pin.gold",
		"the pour stands in the 2-spot, keeping its Brass Cap; the 3-spot is untouched (%s)" % str([run.rack[2], run.rack[3]]), failures)
	shop.open_visit(run, 1)
	var mods: Dictionary = shop.smelt("mod-card:" + uids[0], run)
	_expect(mods.errors.is_empty() and run.card_mod(uids[0]) == mods.item_id and run.item(mods.item_id).category == "ball_mod" and run.item(mods.item_id).rarity == "uncommon",
		"a ball modification pours one rarer on its own ball (%s)" % mods.item_id, failures)
	var bare = _run(catalogue)
	bare.place("shop_upgrade.smelter", 6, "upgrade:new")
	var bare_shop = Shop.create(catalogue, 46)
	bare_shop.open_visit(bare, 1)
	_expect(bare_shop.meltable(bare).is_empty(), "a rack of Wood Pins melts nothing", failures)
	# A pour never breaks a modification's rule (no shipped pair can yet: Gilt Leaf refuses
	# only the common Gold Pin, so here Gold is made uncommon).
	var odd: Dictionary = catalogue.duplicate(true)
	for item in odd.items:
		if item.id == "pin.gold": item.rarity = "uncommon"
	var gilt = _run(odd)
	gilt.place("shop_upgrade.smelter", 6, "upgrade:new")
	for spot in [2, 3]: gilt.rack[spot] = Inventory._entry("pin.oak", 4)
	gilt.rack[2].mod = "pin_mod.gilt_leaf"
	var odd_shop = Shop.create(odd, 46)
	odd_shop.open_visit(gilt, 1)
	var golds: Array = [2, 3].map(func(spot): return odd_shop.smelt_pool(gilt, "rack:%d" % spot).any(func(i): return i.id == "pin.gold"))
	_expect(golds == [false, true], "a Gold Pin is never poured under a Gilt Leaf (%s)" % str(golds), failures)
	# The run's own melt and put, beneath the shop's.
	var raw = _run(catalogue)
	raw.rack[5] = Inventory._entry("pin.ruby", 5)
	raw.rack[5].mod = "pin_mod.rivet"
	raw.mod_links[5] = 6
	_expect(raw.melt("mod-rack:5") == "pin_mod.rivet" and String(raw.rack[5].mod).is_empty() and not raw.mod_links.has(5), "a melted modification leaves its pin bare and its link gone", failures)
	_expect(raw.melt("upgrade:1").is_empty() and raw.melt("charm:1").is_empty(), "nothing melts from an empty place or an upgrade", failures)
	_expect(not raw.put("pin.ruby", "reserve:9").is_empty() and raw.put("pin.ruby", "reserve:1").is_empty() and raw.reserves[0].item_id == "pin.ruby", "a pin is put only where there is room", failures)

static func _pattern_shop(catalogue: Dictionary, failures: Array[String]) -> void:
	var run = _run(catalogue, _all("pin.wood"), ["ball.house", "ball.hook"])
	run.rack[5] = Inventory._entry("pin.ruby", 5)
	run.place("charm.flat_bonus", 4, "charm:new")
	var shop = Shop.create(catalogue, 46)
	shop.open_visit(run, 1)
	_expect(shop.castable(run).is_empty(), "without the Pattern Shop nothing is cast", failures)
	_expect(run.place("shop_upgrade.pattern_shop", 6, "upgrade:new").is_empty() and Upgrades.kind("shop_upgrade.pattern_shop") == "cast", "the Pattern Shop is a shop upgrade (cast)", failures)
	var castable: Array = shop.castable(run)
	castable.sort()
	_expect(castable == ["ball.hook", "pin.ruby"], "it casts the run's own items with a price and room for a copy: never Wood, the House Ball or a Charm (one of each at most) (%s)" % str(castable), failures)
	_expect(shop.cast_price("pin.ruby", run) == 4 and shop.cast_price("ball.hook", run) == 4, "a copy costs $1 less than its price", failures)
	var money: int = run.money
	_expect(not shop.cast("pin.ruby", "charm:new", run).is_empty() and run.money == money and shop.cast_visit == 0, "a cast to a place it cannot go changes nothing", failures)
	var wood: int = run.sale_value("rack:3")
	_expect(shop.cast("pin.ruby", "rack:3", run).is_empty() and run.rack[3].item_id == "pin.ruby" and int(run.rack[3].paid) == 4 and run.rack[5].item_id == "pin.ruby" and run.money == money - 4 + wood
		and run.ledger.any(func(r): return r.kind == "purchase" and int(r.amount) == 4 and r.item_id == "pin.ruby") and shop.cast_visit == shop.visit and shop.selection_log[-1].slot == Shop.PATTERN,
		"a second Ruby Pin is cast for $4 onto the 3-spot (the Wood Pin there sold for $%d), and logged" % wood, failures)
	_expect(shop.castable(run).is_empty() and not shop.cast("ball.hook", "card:new", run).is_empty(), "once a visit", failures)
	shop.open_visit(run, 1)
	_expect("pin.ruby" in shop.castable(run), "the next visit casts again", failures)
	run.place("shop_upgrade.clearance_tag", 6, "upgrade:new")
	_expect(shop.cast_price("pin.ruby", run) == 3, "a Clearance Tag takes its dollar off a copy too (%d)" % shop.cast_price("pin.ruby", run), failures)
	var cheap: Dictionary = catalogue.duplicate(true)
	for item in cheap.items:
		if item.id == "pin.ruby": item.purchase_price = 1
	_expect(Shop.create(cheap, 46).cast_price("pin.ruby", _run(cheap)) == 1, "a copy never costs less than $1", failures)
	var poor = _run(catalogue, _all("pin.wood"), ["ball.house"], 3)
	poor.place("shop_upgrade.pattern_shop", 0, "upgrade:new")
	poor.rack[5] = Inventory._entry("pin.ruby", 5)
	var poor_shop = Shop.create(catalogue, 46)
	poor_shop.open_visit(poor, 1)
	_expect(poor_shop.cast_plan("pin.ruby", poor).get("reason") == "insufficient funds", "a copy it cannot pay for is refused", failures)
	# A tactical card at its owned limit: no copy.
	var full = _run(catalogue)
	full.place("shop_upgrade.pattern_shop", 0, "upgrade:new")
	var limit: int = full.copy_limit("consumable.nudge")
	for i in limit:
		full.place("consumable.nudge", 0, "card:new")
	var full_shop = Shop.create(catalogue, 46)
	full_shop.open_visit(full, 1)
	_expect(limit == 2 and full.owned_count("consumable.nudge") == limit and "consumable.nudge" not in full_shop.castable(full), "never past an item's owned limit (%d)" % limit, failures)

static func _saves(catalogue: Dictionary, failures: Array[String]) -> void:
	var shop = Shop.create(catalogue, 46)
	shop.visit = 3
	_expect(not shop.to_dict().has("smelted") and not shop.to_dict().has("cast"), "a shop that never melted or cast saves neither", failures)
	shop.smelted = 3
	shop.cast_visit = 2
	var back = Shop.from_dict(JSON.parse_string(JSON.stringify(shop.to_dict())), catalogue)
	_expect(back.smelted == 3 and back.cast_visit == 2, "the visits it last melted and cast in round-trip through a save", failures)

static func _words(items: Dictionary, failures: Array[String]) -> void:
	var texts := {
		"consumable.powder_keg": "Before roll 1: A rack pin bursts when it falls, and adds no Value · Once",
		"consumable.quench": "No pin cracks for the rest of the match · Once",
		"consumable.hard_hat": "Before roll 2: Only the ball knocks pins down · +10 Value per pin the ball knocks down itself · Once",
		"consumable.blowdown": "Pressure Gauge match: This frame banks in full · $2 to play · Once",
		"shop_upgrade.smelter": "Once a visit: Melt an item into a random rarer one · Kept",
		"shop_upgrade.pattern_shop": "Once a visit: Copy an item you own for $1 less · Kept",
	}
	for id in texts:
		var text := ScoreLog.item_text(items[id])
		_expect(text == texts[id], "%s reads \"%s\": %s" % [id, texts[id], text], failures)
	var faces := {"consumable.powder_keg": ["Bursts as it falls", "A pin, before roll 1"], "consumable.quench": ["No pin cracks", "Rest of the match"],
		"consumable.hard_hat": ["Braced pins", "+10 Value per hit"], "consumable.blowdown": ["Gauge lifted", "This frame · $2"],
		"shop_upgrade.smelter": ["Melt an item", "Into a rarer one"], "shop_upgrade.pattern_shop": ["Copy an item", "For $1 less"]}
	for id in faces:
		var face := CardView.summary(items[id])
		_expect(face.hint == faces[id][0] and face.detail == faces[id][1], "%s's face reads %s / %s: %s" % [id, faces[id][0], faces[id][1], str(face)], failures)
	for id in IDS:
		_expect(String(items[id].downside).length() >= 20 and String(items[id].downside)[0] == String(items[id].downside)[0].to_upper(), "%s names its tradeoff" % id, failures)
	for id in CARDS:
		_expect(_plain(items[id].limits) == _plain({"max_owned": 2, "charges": 1, "exhaustion": "consume"}), "%s is a one-use tactical card, two at most (%s)" % [id, str(items[id].limits)], failures)
	for id in ["shop_upgrade.smelter", "shop_upgrade.pattern_shop"]:
		_expect(_plain(items[id].limits) == _plain({"max_owned": 1, "charges": 0, "exhaustion": "none"}) and items[id].rarity == "uncommon" and int(items[id].purchase_price) == 6, "%s is an uncommon $6 upgrade, kept" % id, failures)
