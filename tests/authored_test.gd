extends RefCounted
## E17 authored batches: the shipped batches validate against the catalogue and the
## prospective unlock graph; each rule refuses a mutated copy (price band, resale,
## catalogue clash, recolor, asset IDs, completeness, trigger, batch size, an
## unreachable or circular unlock). Counts and the E18 primitive list are reported.
## Definitions built only from existing frame-rule pieces (D02's seven Charms) are
## also scored through the real FrameBuilder and FrameRules against their trigger text.
const Authored = preload("res://src/content/authored_batches.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const SliceTest = preload("res://tests/slice_test.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("slice").catalogue
	var batches: Array = Authored.load_all()
	_expect(batches.size() >= 1 and batches[0].data.batch == "E17-D01", "batch E17-D01 is present", failures)
	# E18-C23: landed entries are checked against the whole catalogue; the slice leaves
	# out the items of Leagues not live yet (ContentSet.PENDING).
	var full: Dictionary = load("res://src/contracts/contracts.gd").read_json("res://content/catalogue.json")
	_expect(_errors(batches, full).is_empty(), "the shipped batches validate: %s" % str(_errors(batches, full)), failures)
	var d01: Array = batches[0].data.definitions
	_expect(d01.is_empty() and batches[0].data.landed.map(func(l): return l.id) == ["pin.glass", "pin.crown", "consumable.nudge", "consumable.reserve_call", "consumable.rule_waiver", "ball.gold", "pin.echo", "ball.ghost", "ball.splitter", "ball.spark", "pin.fuse"],
		"D01: every definition landed: Glass Pin by E18-C02, Crown Pin by E18-C03, the three tactical cards by E18-C06, Gold Ball by E18-C24, Echo Pin and Ghost Ball by E18-C39, Splitter Ball by E18-C44, Spark Ball by E18-C45, Fuse Pin by E18-C47", failures)
	var counts := Authored.counts(catalogue, batches)
	_expect(counts.ball == {"implemented": 24, "authored": 0, "target": 28} and counts.consumable == {"implemented": 25, "authored": 0, "target": 29}
		and counts.shop_upgrade == {"implemented": 16, "authored": 0, "target": 17} and counts.charm == {"implemented": 101, "authored": 0, "target": 110}
		and counts.boss_rule == {"implemented": 24, "authored": 0, "target": 24} and counts.lane_condition == {"implemented": 15, "authored": 0, "target": 15} and counts.kit == {"implemented": 12, "authored": 2, "target": 14},
		"counts per category against the targets: Foundry (W20-12) met the first six Leagues'; Nature's plan (E17-L07) raises them, with its rules and lanes built (E18-C49) and its kits written: %s" % str(counts), failures)
	_expect(not Authored.primitives(batches).has("physics.pin_burst") and not Authored.primitives(batches).has("physics.impact_burst") and not Authored.primitives(batches).has("physics.split_ball")
		and not Authored.primitives(batches).has("condition.last_fallen"), "the E18 primitive list holds only primitives still to build", failures)
	var d02: Array = batches[1].data.definitions if batches.size() > 1 else []
	_expect(d02.is_empty() and batches[1].data.landed.size() == 12 and batches[1].data.landed.filter(func(l): return l.landed_in == "E18-C03").size() == 5,
		"D02: all twelve Charms landed (C01 six, C02 Glass Cutter, C03 five)", failures)
	_expect(Authored.designs(batches).has("charm.pin_counter") and Authored.designs(batches)["charm.pin_counter"].asset_ids.card == "card.charm.pin_counter",
		"a landed item keeps its design block and asset IDs in the batch", failures)
	_refuses(func(b): b[1].data.landed[0].id = "charm.nowhere", catalogue, "a landed entry names a catalogue item", "a landed entry for an item not in the catalogue", failures)
	_expressible(catalogue, batches, failures)
	_boss_rules(catalogue, batches, failures)
	_modifications(catalogue, batches, failures)
	_expect(batches.filter(func(b): return not b.data.definitions.is_empty()).map(func(b): return b.data.batch) == ["E17-D40"] and ContentSet.load_set("slice").catalogue.items.any(func(i): return i.id == "ball.spark"),
		"every definition has landed, and Foundry's are playable (W20-12); only the Nature League's rules, lanes and kits wait (E17-D40)", failures)
	# Each rule refuses a mutation. E18-C47 landed the Fuse Pin, the last authored item
	# definition, so each refusal first seeds E17-D01 with a probe made from it as it was
	# authored (no mechanics yet, its design block, asset IDs under the probe's id); a
	# refusal that needs a second adds a copy of it.
	var fuse: Dictionary = full.items.filter(func(i): return i.id == "pin.fuse")[0].duplicate(true)
	fuse.id = "pin.refusal_base"
	fuse.pool_weight = 1
	fuse.erase("physics")
	for key in ["mechanics", "automated_validation", "artwork", "effects_audio"]:
		fuse.completeness[key] = false
	var design: Dictionary = batches[0].data.landed.filter(func(l): return l.id == "pin.fuse")[0].design.duplicate(true)
	for slot in design.asset_ids:
		design.asset_ids[slot] = "%s.%s" % [slot, fuse.id]
	var probe := {"item": fuse, "design": design}
	var seeded := func(b: Array) -> void:
		if b[0].data.definitions.is_empty():
			b[0].data.definitions.append(probe.duplicate(true))
	_expect(_errors_seeded(batches, catalogue, seeded).is_empty(), "the probe definition validates as authored: %s" % str(_errors_seeded(batches, catalogue, seeded)), failures)
	var second := func(b: Array) -> Dictionary:
		seeded.call(b)
		var copy: Dictionary = b[0].data.definitions[0].duplicate(true)
		copy.item.id = "pin.refusal_probe"
		b[0].data.definitions.append(copy)
		return copy
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].item.purchase_price = 9; b[0].data.definitions[0].item.resale_price = 4, catalogue, "price $9 outside", "a price outside its rarity band", failures)
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].item.resale_price = 1, catalogue, "resale is half the price", "resale not half the price", failures)
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].item.id = "ball.echo", catalogue, "already in the catalogue", "an ID already in the catalogue", failures)
	_refuses(func(b): second.call(b), catalogue, "a recolor is not a new type", "two pins with the same behaviour", failures)
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].design.asset_ids.erase("in_play"), catalogue, "asset IDs for", "a missing asset slot", failures)
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].item.completeness.mechanics = true, catalogue, "no mechanics or integration yet", "claiming mechanics before E18", failures)
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].design.trigger = "Pays money.", catalogue, "needs an exact trigger", "a vague trigger", failures)
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].item.downside = "", catalogue, "needs a real tradeoff", "a missing tradeoff", failures)
	_refuses(func(b):
		seeded.call(b)
		var extra: Array = []
		for i in 2:
			var copy: Dictionary = b[0].data.definitions[0].duplicate(true)
			copy.item.id = "ball.extra_%d" % i
			copy.design.primitives = ["physics.extra_%d" % i]
			extra.append(copy)
		b[0].data.definitions.append_array(extra), catalogue, "1 to 12 definitions", "more than twelve definitions", failures)
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].item.unlock.prerequisites = ["gate.nowhere"], catalogue, "requires undeclared gate gate.nowhere", "an unlock on an undeclared gate", failures)
	_refuses(func(b): seeded.call(b); b[0].data.definitions[0].item.unlock = {"kind": "mastery", "prerequisites": ["gate.mastery_spare_hand"]}; b[0].data.definitions[0].item.incompatibilities = ["ball.nope"],
		catalogue, "invalid incompatibility ball.nope", "an incompatibility naming no item", failures)
	_refuses(func(b): b[0].data.batch = "E17-1", catalogue, "batch id must be E17-Dxx", "a malformed batch id", failures)
	return failures

## The expressible D02 Charms, scored on a Wood rack against their written triggers.
static func _expressible(catalogue: Dictionary, batches: Array, failures: Array[String]) -> void:
	var cat := catalogue.duplicate(true)
	cat.items.append_array(Authored.items(batches))
	var base := func(reports: Array, context: Dictionary = {}, pins: Dictionary = {}) -> Dictionary:
		return SliceTest._score(cat, SliceTest._loadout(pins), reports, context)
	var with := func(charm: String, reports: Array, context: Dictionary = {}, pins: Dictionary = {}) -> Dictionary:
		return SliceTest._score(cat, SliceTest._loadout(pins, [charm]), reports, context)
	var strike: Dictionary = base.call(SliceTest._strike())
	var plus := func(r: Dictionary, k: float) -> int: return int(r.pin_value * (r.mult + k))
	_expect(with.call("charm.pin_counter", SliceTest._strike()).score == plus.call(strike, 10), "Pin Counter: a strike adds +10 Mult", failures)
	var open := SliceTest._open([1, 2, 3], [])
	_expect(with.call("charm.pin_counter", open).score == plus.call(base.call(open), 3), "Pin Counter: three pins add +3 Mult", failures)
	_expect(with.call("charm.hot_streak", SliceTest._strike(), {"strike_streak": 1}).score == plus.call(base.call(SliceTest._strike(), {"strike_streak": 1}), 6)
		and with.call("charm.hot_streak", SliceTest._strike()).score == strike.score, "Hot Streak: +6 Mult from the second strike in a row only", failures)
	var leave := SliceTest._open([1, 2, 3, 4, 5, 6, 7], [])
	_expect(with.call("charm.last_stand", leave).score == plus.call(base.call(leave), 6) and with.call("charm.last_stand", SliceTest._strike()).score == strike.score,
		"Last Stand: three standing add +6 Mult; a strike adds nothing", failures)
	var spare := SliceTest._spare([1, 2, 3, 4, 5, 6, 7])
	var tip: Dictionary = with.call("charm.tip_jar", spare)
	_expect(tip.score == base.call(spare).score and tip.future_effects.any(func(e): return e.op == "payout" and e.amount == 1)
		and not with.call("charm.tip_jar", SliceTest._strike()).future_effects.any(func(e): return e.op == "payout"), "Tip Jar: $1 after a spare, nothing on a strike", failures)
	var curved: Array = SliceTest._strike("ball.house", 0.6)
	_expect(with.call("charm.banana_ball", curved).score == int(base.call(curved).score * 1.5) and with.call("charm.banana_ball", SliceTest._strike()).score == strike.score,
		"Banana Ball: ×1.5 on a curved strike only", failures)
	_expect(with.call("charm.plumb_line", SliceTest._strike()).score == plus.call(strike, 5) and with.call("charm.plumb_line", curved).score == base.call(curved).score,
		"Plumb Line: +5 Mult when no roll curved; nothing after a curve", failures)
	var glass := {1: "pin.glass", 2: "pin.glass"}
	_expect(with.call("charm.glass_cutter", SliceTest._strike(), {}, glass).score == plus.call(base.call(SliceTest._strike(), {}, glass), 8),
		"Glass Cutter: two Glass pins down add +8 Mult", failures)

## D03: nine boss rules, each with counterplay and counter tags that the shipped,
## initially available catalogue already satisfies (no rule without an answer).
static func _boss_rules(catalogue: Dictionary, batches: Array, failures: Array[String]) -> void:
	var d03: Array = batches.filter(func(b): return b.data.batch == "E17-D03")
	var d03_designs: Array = d03[0].data.definitions.map(func(d): return d.design) + d03[0].data.landed.map(func(l): return l.design) if d03.size() == 1 else []
	_expect(d03.size() == 1 and d03_designs.size() == 9 and d03[0].data.definitions.all(func(d): return d.item.category == "boss_rule") and d03_designs.all(func(d): return d.counterplay.length() > 20),
		"D03: nine boss rules (House Rules landed by E18-C05), each naming its counterplay", failures)
	if d03.is_empty():
		return
	var counters: Dictionary = preload("res://src/career/unlock_graph.gd").read(ContentSet.UNLOCKS).counters
	for id in d03[0].data.definitions.map(func(d): return d.item.id) + d03[0].data.landed.map(func(l): return l.id):
		var tags: Array = counters.get(id, [])
		var answer: bool = catalogue.items.any(func(i): return i.unlock.kind == "initial" and float(i.pool_weight) > 0 and i.synergy_tags.any(func(t): return t in tags))
		_expect(not tags.is_empty() and answer, "%s has counter tags met by an initially available item" % id, failures)
	var index := batches.find(d03[0])
	# E18-C41 landed the last of D03's rules (Heavy Set): the refusals run on a copy of it
	# put back in the batch under a new id.
	var probe := func(b: Array) -> Dictionary:
		var item: Dictionary = catalogue.items.filter(func(i): return i.id == "boss_rule.heavy_set")[0].duplicate(true)
		item.id = "boss_rule.refusal_probe"
		var design: Dictionary = b[index].data.landed.filter(func(l): return l.id == "boss_rule.heavy_set")[0].design.duplicate(true)
		b[index].data.definitions.append({"item": item, "design": design})
		return b[index].data.definitions[-1]
	_refuses(func(b): probe.call(b).item.purchase_price = 4, catalogue, "is never sold", "a priced boss rule", failures)
	_refuses(func(b): probe.call(b).design.counterplay = "", catalogue, "names its counterplay", "a boss rule without counterplay", failures)

## D04: six ball and six pin modifications (Spearhead landed by E18-C31; Lead Core and Lead
## Weight by E18-C45, held for Foundry until W20-12). The nine built from existing pieces are
## scored through the real FrameBuilder: ball modifications join the roll they are
## thrown with, pin modifications the rack position they are attached to.
static func _modifications(catalogue: Dictionary, batches: Array, failures: Array[String]) -> void:
	var d04: Array = batches.filter(func(b): return b.data.batch == "E17-D04")
	var d04_ids: Array = d04[0].data.definitions.map(func(d): return d.item.id) + d04[0].data.landed.map(func(l): return l.id) if d04.size() == 1 else []
	_expect(d04_ids.filter(func(id): return id.begins_with("ball_mod.")).size() == 6 and d04_ids.filter(func(id): return id.begins_with("pin_mod.")).size() == 6
		and d04[0].data.definitions.is_empty() and d04[0].data.landed.size() == 12 and d04[0].data.landed.filter(func(l): return l.landed_in == "E18-C04").size() == 8
		and d04[0].data.landed[-4].id == "ball_mod.bumper_guard" and d04[0].data.landed[-4].landed_in == "E18-C15"
		and d04[0].data.landed[-3].id == "pin_mod.spearhead" and d04[0].data.landed[-3].landed_in == "E18-C31"
		and d04[0].data.landed.slice(-2).map(func(l): return [l.id, l.landed_in]) == [["ball_mod.lead_core", "E18-C45"], ["pin_mod.lead_weight", "E18-C45"]],
		"D04: six ball and six pin modifications, all landed: eight by E18-C04, Bumper Guard by E18-C15, Spearhead by E18-C31, Lead Core and Lead Weight by E18-C45", failures)
	var cat := catalogue.duplicate(true)
	cat.items.append_array(Authored.items(batches))
	# E18-C45: Lead Weight is in the catalogue, held out of the slice for Foundry.
	var full: Dictionary = load("res://src/contracts/contracts.gd").read_json("res://content/catalogue.json")
	cat.items.append_array(full.items.filter(func(i): return i.id == "pin_mod.lead_weight"))
	var score := func(reports: Array, ball_mod: String = "", pin_mods: Dictionary = {}) -> Dictionary:
		var loadout := SliceTest._loadout()
		loadout["pin_mods"] = pin_mods
		var extras := {}
		if not ball_mod.is_empty():
			for r in reports:
				extras[int(r.roll_result.roll_index)] = [ball_mod]
		var built := Builder.build(loadout, cat, reports, extras)
		return Rules.resolve(built.frame) if built.ok else {"score": -1, "errors": built.errors}
	var strike := SliceTest._strike()
	var spare := SliceTest._spare([1, 2, 3, 4, 5, 6, 7])
	var open := SliceTest._open([1, 2, 3], [4])
	var mult := func(r: Dictionary, k: float) -> int: return int(r.pin_value * (r.mult + k))
	var b_spare: Dictionary = score.call(spare)
	_expect(score.call(spare, "ball_mod.chalk_grip").score == mult.call(b_spare, 4) and score.call(strike, "ball_mod.chalk_grip").score == score.call(strike).score,
		"Chalk Grip: +2 Mult per roll in a spare frame; nothing on a strike", failures)
	var curved: Array = SliceTest._strike("ball.house", 0.6)
	_expect(score.call(curved, "ball_mod.spin_wax").score == mult.call(score.call(curved), 4) and score.call(strike, "ball_mod.spin_wax").score == score.call(strike).score,
		"Spin Wax: +4 Mult in a curved frame only", failures)
	var coin: Dictionary = score.call(strike, "ball_mod.coin_slot")
	_expect(coin.score == score.call(strike).score and coin.future_effects.any(func(e): return e.op == "payout" and e.amount == 2)
		and not score.call(spare, "ball_mod.coin_slot").future_effects.any(func(e): return e.op == "payout"), "Coin Slot: $2 after a strike, nothing on a spare", failures)
	_expect(score.call(strike, "ball_mod.echo_charge").retriggers == 1, "Echo Charge: retriggers the first direct pin once", failures)
	_expect(score.call(strike, "", {5: "pin_mod.brass_cap"}).score == mult.call(score.call(strike), 1)
		and score.call(open, "", {9: "pin_mod.brass_cap"}).score == score.call(open).score, "Brass Cap: +1 Mult when its pin falls", failures)
	var gilt: Dictionary = score.call(open, "", {1: "pin_mod.gilt_leaf"})
	_expect(gilt.score == score.call(open).score and gilt.future_effects.filter(func(e): return e.op == "payout").size() == 1, "Gilt Leaf: $1 when its pin falls", failures)
	_expect(score.call(open, "", {9: "pin_mod.lantern"}).score == mult.call(score.call(open), 6)
		and score.call(strike, "", {9: "pin_mod.lantern"}).score == score.call(strike).score, "Lantern: +1 Mult per standing pin while it stands", failures)
	var b_strike: Dictionary = score.call(strike)
	_expect(score.call(strike, "", {5: "pin_mod.keystone"}).score == int((b_strike.pin_value + 40) * b_strike.mult)
		and score.call(open, "", {9: "pin_mod.keystone"}).score == score.call(open).score, "Keystone: +4 Value per pin down when it falls; nothing standing", failures)
	_expect(score.call(open, "", {2: "pin_mod.lead_weight"}).score == int((score.call(open).pin_value + 15) * score.call(open).mult), "Lead Weight: +15 Value when its pin falls", failures)
	# Every D04 modification has landed: the refusal runs on Lead Weight put back in the batch
	# as a definition under a new id (as _boss_rules does for D03).
	_refuses(func(b):
		var index: int = b.find(b.filter(func(x): return x.data.batch == "E17-D04")[0])
		var item: Dictionary = full.items.filter(func(i): return i.id == "pin_mod.lead_weight")[0].duplicate(true)
		item.id = "pin_mod.refusal_probe"
		item.incompatibilities = ["ball.nope"]
		b[index].data.definitions.append({"item": item, "design": b[index].data.landed.filter(func(l): return l.id == "pin_mod.lead_weight")[0].design.duplicate(true)}),
		catalogue, "invalid incompatibility ball.nope", "a modification excluding an unknown host", failures)

static func _errors(batches: Array, catalogue: Dictionary) -> Array[String]:
	var graph := ContentSet.career_graph(ContentSet.UNLOCKS, Authored.items(batches))
	return Authored.validate(batches, catalogue, graph.errors)

## E18-C47: the errors a seeded probe adds to the shipped batches' (none, if it is sound).
static func _errors_seeded(batches: Array, catalogue: Dictionary, seed: Callable) -> Array:
	var before := _errors(batches, catalogue)
	var copy: Array = batches.duplicate(true)
	seed.call(copy)
	return _errors(copy, catalogue).filter(func(e): return e not in before)

static func _refuses(change: Callable, catalogue: Dictionary, text: String, label: String, failures: Array[String]) -> void:
	var batches: Array = Authored.load_all().duplicate(true)
	change.call(batches)
	var errors := _errors(batches, catalogue)
	_expect(errors.any(func(e): return e.contains(text)), "%s is refused (%s): %s" % [label, text, str(errors)], failures)

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
