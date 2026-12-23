extends RefCounted
## W20-16 (AV-FO3): the Foundry cue projection (src/presentation/foundry_events.gd) on
## the resolver's own events, as spectral_events_test does for Spectral's. Each scored
## item is resolved in a frame where it pays, and the projection must cue it, as the
## ability director does (owners from the frame and its snapshot: the roll's modification
## and played card). A frame where the item does nothing must not cue it. What an item
## costs (Safety Valve's −1 Mult) is cued as a loss, which plays no sound. Every Foundry
## item is in exactly one of the projection's lists, and has its activation style and sound.
const ContentSet = preload("res://src/rules/content_set.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Opening = preload("res://src/presentation/salvage_s2_events.gd")
const Foundry = preload("res://src/presentation/foundry_events.gd")
const Glyph = preload("res://src/presentation/foundry_glyph.gd")
const LaneCues = preload("res://src/presentation/foundry_lane.gd")
const Scoring = preload("res://tests/scoring_test.gd")
const C36 = preload("res://tests/mechanics_c36_test.gd")
const C42 = preload("res://tests/mechanics_c42_test.gd")
const C43 = preload("res://tests/mechanics_c43_test.gd")
const C47 = preload("res://tests/mechanics_c47_test.gd")
const Homes = preload("res://content/catalogue/homes.json")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("foundry").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_lists(items, failures)
	var frames := _frames()
	_expect(Foundry.IDS.all(func(id): return frames.paying.has(id)) and frames.paying.keys().all(func(id): return id in Foundry.IDS), "every scored Foundry item has a paying frame here", failures)
	for id in frames.paying:
		var cues := _cues(catalogue, items, frames.paying[id])
		var mine: Array = cues.filter(func(c): return c.id == id and not c.get("lost", false))
		_expect(not mine.is_empty(), "%s: the projection cues it where it pays (%s)" % [id, str(cues.map(func(c): return c.id))], failures)
		for c in mine:
			_expect(not Glyph.caption(c).is_empty(), "%s: its cue is captioned" % id, failures)
	_captions(catalogue, items, frames.paying, failures)
	_details(catalogue, items, frames.paying, failures)
	for label in frames.losing:
		var setup: Array = frames.losing[label]
		var mine: Array = _cues(catalogue, items, setup[1]).filter(func(c): return c.id == setup[0] and c.get("lost", false))
		_expect(mine.size() == 1 and Glyph.caption(mine[0]) == setup[2], "%s is cued as a loss, %s (%s)" % [label, setup[2], str(mine.map(func(c): return Glyph.caption(c)))], failures)
	for id in frames.quiet:
		var cues := _cues(catalogue, items, frames.quiet[id])
		_expect(not cues.any(func(c): return c.id == id), "%s: no cue where it does nothing (%s)" % [id, str(cues.map(func(c): return c.id))], failures)
	_overheat(catalogue, items, failures)
	_blasts(failures)
	_places(failures)
	return failures

## The projection's lists cover Foundry's 36 items, each once, and each has its style and
## sound. (Whose an item is: content/catalogue/homes.json.)
static func _lists(items: Dictionary, failures: Array[String]) -> void:
	var listed: Array = Foundry.IDS + Foundry.PHYSICAL + Foundry.ELSEWHERE
	var foundry: Array = items.keys().filter(func(id): return Homes.data.homes.get(id, "") == "foundry" and String(id).get_slice(".", 0) not in ["boss_rule", "lane_condition", "kit"])
	_expect(listed.size() == 36 and foundry.size() == 36 and foundry.all(func(id): return listed.count(id) == 1),
		"each of Foundry's 36 items is cued from exactly one place (%d listed, %d in the catalogue; %s)" % [listed.size(), foundry.size(), str(foundry.filter(func(id): return listed.count(id) != 1))], failures)
	for id in foundry:
		var assets: Dictionary = items[id].get("assets", {})
		_expect(String(assets.get("activation", "")) == "res://assets/items/foundry/activation.%s.tres" % id and String(assets.get("sound", "")) == "res://assets/audio/sound.%s.wav" % id
			and bool(items[id].get("completeness", {}).get("effects_audio", false)) and ResourceLoader.exists(assets.get("activation", "")) and ResourceLoader.exists(assets.get("sound", "")),
			"%s has its activation style and sound, and effects_audio" % id, failures)

## id: [pins, extra loadout, charms, reports, extras by roll, context].
static func _frames() -> Dictionary:
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var heavy := [C47._thrown(1, C47._own(ALL), ALL, "ball.house", 2.0)]
	var light := [C47._thrown(1, C47._own(ALL), ALL, "ball.house", 0.85)]
	# The ball takes 1 and 3 itself; 3 topples 6 and 9. Roll 2 takes nothing.
	var wreck := [C42._caused(1, [[1, "ball"], [3, "ball"], [6, "pin", 3], [9, "pin", 6]], ALL, "ball.wrecking"), Scoring.report(2, [], [2, 4, 5, 7, 8, 10])]
	var own := [C42._caused(1, [[1, "ball"], [3, "ball"]], ALL), C42._caused(2, [[2, "ball"], [5, "ball"]], [2, 4, 5, 6, 7, 8, 9, 10])]
	var toppled := [C42._caused(1, [[1, "ball"], [3, "ball"], [6, "pin", 3]], ALL), Scoring.report(2, [], [2, 4, 5, 7, 8, 9, 10])]
	# The ball takes 3; the blast there fells 2 and 5; 5 topples 8 (the blast's too).
	var spark := {"kind": "contact", "source_position": 3, "moved": [2, 5, 6]}
	var blasted := [C43._report(1, [[3, "ball"], [2, "blast", 3, 1], [5, "blast", 3, 1], [8, "pin", 5, 1]], ALL, [spark]), Scoring.report(2, [], [1, 4, 6, 7, 9, 10])]
	var bare := [Scoring.report(1, [3, 2, 5, 8], ALL), Scoring.report(2, [], [1, 4, 6, 7, 9, 10])]
	var dropped := [C43._report(1, [[10, "blast", 0, 1]], ALL, [{"kind": "gutter", "source_position": 0, "moved": [6, 10]}], {"gutter": true}), Scoring.report(2, [], [1, 2, 3, 4, 5, 6, 7, 8, 9])]
	var weak := [Scoring.report(1, [1, 2], ALL), Scoring.report(2, [3], [3, 4, 5, 6, 7, 8, 9, 10])]
	var brace := [C42._caused(1, [[1, "ball"], [2, "pin", 1], [3, "ball"]], ALL), C42._caused(2, [[5, "ball"], [8, "ball"], [9, "ball"]], [4, 5, 6, 7, 8, 9, 10])]
	var rivet := {"pin_mods": {3: "pin_mod.rivet"}, "pin_mod_links": {3: 6}}
	var pulls := [Scoring.report(1, [6, 9, 10], ALL), Scoring.report(2, [], [1, 2, 3, 4, 5, 7, 8])]
	var target := {"match_target": 400}
	return {
		"paying": {
			"ball.wrecking": [{}, {}, [], wreck, {}, {}],
			"ball.cannonball": [{}, {}, [], [C47._thrown(1, C47._own(ALL), ALL, "ball.cannonball", 2.0)], {}, {}],
			"ball_mod.hot_iron": [{}, {"heat": 1}, [], strike, {1: ["ball_mod.hot_iron"]}, {}],
			"pin.tempered": [{4: "pin.tempered"}, {}, [], strike, {}, {}],
			"pin.boiler": [{7: "pin.boiler"}, {"pin_charge": {7: 80}}, [], strike, {}, {}],
			"pin.crucible": [{8: "pin.crucible"}, {}, [], blasted, {}, {}],
			"pin_mod.lead_weight": [{4: "pin.tempered"}, {"pin_mods": {4: "pin_mod.lead_weight"}}, [], strike, {}, {}],
			"pin_mod.rivet": [{}, rivet, [], pulls, {}, {}],
			"pin_mod.hairline_crack": [{}, {"pin_mods": {5: "pin_mod.hairline_crack"}}, [], strike, {}, {}],
			"pin_mod.heat_sink": [{}, {"pin_mods": {5: "pin_mod.heat_sink"}}, [], blasted, {}, {}],
			"charm.molten_core": [{}, {}, ["charm.molten_core"], heavy, {}, {}],
			"charm.blast_radius": [{}, {}, ["charm.blast_radius"], blasted, {}, {}],
			"charm.dead_weight": [{8: "pin.oak"}, {"pin_mods": {2: "pin_mod.lead_weight"}}, ["charm.dead_weight"], strike, {}, {}],
			"charm.clean_hit": [{}, {}, ["charm.clean_hit"], own, {}, {}],
			"charm.safety_valve": [{}, {}, ["charm.safety_valve"], weak, {}, target],
			"charm.momentum": [{}, {}, ["charm.momentum"], heavy, {}, {}],
			"charm.heavy_duty": [{1: "pin.oak", 3: "pin.oak", 6: "pin.oak"}, {}, ["charm.heavy_duty"],
				[C47._thrown(1, [[1, "ball"], [3, "ball"], [6, "pin", 3]], ALL, "ball.cannonball", 2.0), Scoring.report(2, [], [2, 4, 5, 7, 8, 9, 10])], {}, {}],
			"charm.powder_room": [{}, {"powder": 3}, ["charm.powder_room"], blasted, {}, {}],
			"charm.redline": [{}, {}, ["charm.redline"], strike, {}, {"match_banks": [1200], "match_target": 2400}],
			"charm.pressure_cooker": [{}, {}, ["charm.pressure_cooker"], strike, {}, {"match_banks": [500, 480, 600], "match_target": 2400}],
			"charm.overtime_shift": [{}, {}, ["charm.overtime_shift"], strike, {}, {"match_kind": "boss"}],
			"consumable.hard_hat": [{}, {}, [], brace, {2: ["consumable.hard_hat"]}, {}],
		},
		# label: [id, frame, caption]
		"losing": {
			"Molten Core on a House Ball's strike": ["charm.molten_core", [{}, {}, ["charm.molten_core"], strike, {}, {}], "×0.5 MULT"],
			"Safety Valve's cost": ["charm.safety_valve", [{}, {}, ["charm.safety_valve"], strike, {}, target], "−1 MULT"],
			"Momentum on a light ball": ["charm.momentum", [{}, {}, ["charm.momentum"], light, {}, {}], "−20 VALUE"],
			"Redline after a small frame": ["charm.redline", [{}, {}, ["charm.redline"], strike, {}, {"match_banks": [479], "match_target": 2400}], "×0.5 MULT"],
			"Overtime Shift in an opener": ["charm.overtime_shift", [{}, {}, ["charm.overtime_shift"], strike, {}, {"match_kind": "opener"}], "−1 MULT"],
			"the Shrapnel Coat on the lane": ["ball_mod.shrapnel_coat", [{}, {}, [], strike, {1: ["ball_mod.shrapnel_coat"]}, {}], "−1 MULT"],
		},
		"quiet": {
			"ball.cannonball": [{}, {}, [], [C47._thrown(1, C47._own([1, 2]), ALL, "ball.cannonball", 2.0), Scoring.report(2, [], [3, 4, 5, 6, 7, 8, 9, 10])], {}, {}],
			"pin.boiler": [{7: "pin.boiler"}, {}, [], strike, {}, {}],
			"pin.crucible": [{8: "pin.crucible"}, {}, [], bare, {}, {}],
			"pin_mod.rivet": [{}, rivet, [], strike, {}, {}],
			"pin_mod.heat_sink": [{}, {"pin_mods": {3: "pin_mod.heat_sink"}}, [], blasted, {}, {}],
			"charm.blast_radius": [{}, {}, ["charm.blast_radius"], bare, {}, {}],
			"charm.dead_weight": [{}, {}, ["charm.dead_weight"], strike, {}, {}],
			"charm.clean_hit": [{}, {}, ["charm.clean_hit"], toppled, {}, {}],
			"charm.momentum": [{}, {}, ["charm.momentum"], strike, {}, {}],
			"charm.redline": [{}, {}, ["charm.redline"], strike, {}, {"match_banks": [480], "match_target": 2400}],
			"charm.pressure_cooker": [{}, {}, ["charm.pressure_cooker"], strike, {}, {"match_banks": [500, 479], "match_target": 2400}],
			"charm.overtime_shift": [{}, {}, ["charm.overtime_shift"], strike, {}, {"match_kind": "checkpoint"}],
			"ball_mod.shrapnel_coat": [{}, {}, [], dropped, {1: ["ball_mod.shrapnel_coat"]}, {}],
		},
	}

## What each cue says, from the resolver's amounts.
static func _captions(catalogue: Dictionary, items: Dictionary, paying: Dictionary, failures: Array[String]) -> void:
	var says := {"ball.wrecking": "+40 VALUE", "ball.cannonball": "×1.5 MULT", "ball_mod.hot_iron": "+8 MULT", "pin.tempered": "+25 VALUE", "pin.boiler": "+80 VALUE",
		"pin.crucible": "+45 VALUE", "pin_mod.lead_weight": "+15 VALUE", "pin_mod.rivet": "PULLED", "pin_mod.hairline_crack": "+25 VALUE", "pin_mod.heat_sink": "+20 VALUE",
		"charm.molten_core": "×2 MULT", "charm.blast_radius": "+90 VALUE", "charm.dead_weight": "+4 MULT", "charm.clean_hit": "+3 MULT", "charm.safety_valve": "BANKS 200",
		"charm.momentum": "+400 VALUE", "charm.heavy_duty": "+30 VALUE", "charm.powder_room": "+4 MULT", "charm.redline": "×1.5 MULT", "charm.pressure_cooker": "+3 MULT",
		"charm.overtime_shift": "+2 MULT", "consumable.hard_hat": "+30 VALUE"}
	for id in says:
		var c := _first(catalogue, items, paying[id], id)
		_expect(Glyph.caption(c) == says[id], "%s says %s (%s)" % [id, says[id], Glyph.caption(c)], failures)
	# The Boiler's store is a cue of its own, after the bank.
	var stood := _cues(catalogue, items, [{7: "pin.boiler"}, {}, [], [Scoring.report(1, [1, 2, 3], ALL), Scoring.report(2, [], [4, 5, 6, 7, 8, 9, 10])], {}, {}]).filter(func(c): return c.id == "pin.boiler")
	_expect(stood.size() == 1 and Glyph.caption(stood[0]) == "+40 STORED", "standing, the Boiler Pin's cue is its store (%s)" % str(stood.map(func(c): return Glyph.caption(c))), failures)

## Counted facts: the rack spots each cue rings, from the frame, not the animation.
static func _details(catalogue: Dictionary, items: Dictionary, paying: Dictionary, failures: Array[String]) -> void:
	var rings := {"ball.wrecking": [1, 3], "pin.tempered": [4], "pin.boiler": [7], "pin.crucible": [2, 5, 8], "pin_mod.lead_weight": [4], "pin_mod.rivet": [6, 3],
		"pin_mod.hairline_crack": [5], "pin_mod.heat_sink": [5], "charm.blast_radius": [2, 5, 8], "charm.dead_weight": [2, 8], "charm.clean_hit": [1, 2, 3, 5],
		"charm.heavy_duty": [1, 3], "consumable.hard_hat": [5, 8, 9]}
	for id in rings:
		var c := _first(catalogue, items, paying[id], id)
		_expect(c.get("positions", []) == rings[id], "%s rings %s (%s)" % [id, str(rings[id]), str(c.get("positions"))], failures)
	for id in paying:
		if rings.has(id): continue
		_expect(_first(catalogue, items, paying[id], id).get("positions", []).is_empty(), "%s rings no pin" % id, failures)
	_expect(int(_first(catalogue, items, paying["pin.crucible"], "pin.crucible").get("position", 0)) == 8, "the Crucible Pin's cue keeps its own spot", failures)
	# The Rivet at 3 pulled from 6; fitted the other way round it rings the same pair.
	var turned: Array = paying["pin_mod.rivet"].duplicate(true)
	turned[1] = {"pin_mods": {6: "pin_mod.rivet"}, "pin_mod_links": {6: 3}}
	_expect(_first(catalogue, items, turned, "pin_mod.rivet").get("positions", []) == [6, 3], "a Rivet on the pin that fell pulls its partner too", failures)
	# A repeat belongs to what repeated it (the Revenant Ball), so the pin pays twice and
	# is cued once.
	var again: Array = [{5: "pin.tempered"}, {}, [], [C36._report(1, [5, 2, 4, 8, 9, 1, 3], ALL), C36._report(2, [6, 10, 7], [6, 7, 10], "ball.revenant")], {}, {}]
	var paid: Array = _frame(catalogue, items, again).result.events.filter(func(e): return String(e.get("source", "")) == "pin:5" and int(e.get("amount", 0)) == 25)
	var once: Array = _cues(catalogue, items, again).filter(func(c): return c.id == "pin.tempered")
	_expect(paid.size() == 2 and once.size() == 1, "a repeated Tempered Pin pays twice and is cued once (%d, %d)" % [paid.size(), once.size()], failures)
	# Under Blast Doors a pin a blast felled adds no Value, so its Heat Sink is not cued.
	var sealed: Array = paying["pin_mod.heat_sink"].duplicate(true)
	sealed[5] = RivalRules.frame_context(["boss_rule.blast_doors"], {"match_frame": 1})
	_expect(not _cues(catalogue, items, sealed).any(func(c): return c.id == "pin_mod.heat_sink"), "blocked by Blast Doors, a Heat Sink is not cued", failures)

## Hot Iron's overheat scores nothing, so it is an explained zero: a cue, no sound.
static func _overheat(catalogue: Dictionary, items: Dictionary, failures: Array[String]) -> void:
	var strike := [Scoring.report(1, ALL.duplicate(), ALL)]
	var hot := func(heat: int) -> Array:
		var made := _frame(catalogue, items, [{}, {"heat": heat} if heat > 0 else {}, [], strike, {1: ["ball_mod.hot_iron"]}, {}])
		return Foundry.unpaid(made.frame, made.owners)
	var over: Array = hot.call(3)
	_expect(over.size() == 1 and over[0].id == "ball_mod.hot_iron" and over[0].zero and Glyph.caption(over[0]) == "OVERHEAT" and hot.call(2).is_empty() and hot.call(0).is_empty(),
		"the fourth roll in a row overheats Hot Iron, cued without a sound (%s)" % str(over), failures)
	var plain := _frame(catalogue, items, [{}, {}, [], strike, {}, {}])
	_expect(Foundry.unpaid(plain.frame, plain.owners).is_empty(), "no Hot Iron, no overheat", failures)

## Whose a blast on the lane is: LaneWorld's kind and centre pin, the thrown card, the rack.
static func _blasts(failures: Array[String]) -> void:
	var rack := {4: "pin.fuse", 6: "pin.ruby"}
	var whose := func(kind: String, source: int, keg: int = 0) -> String:
		return Foundry.blast_owner({"kind": kind, "source_position": source}, "ball.spark", "ball_mod.shrapnel_coat", rack, keg)
	_expect(whose.call("contact", 1) == "ball.spark" and whose.call("gutter", 0) == "ball_mod.shrapnel_coat" and whose.call("chain", 9) == "charm.chain_reaction"
		and whose.call("fall", 4) == "pin.fuse" and whose.call("fall", 6, 6) == "consumable.powder_keg" and whose.call("fall", 4, 4) == "pin.fuse",
		"a blast is the Spark Ball's at the first pin, the Shrapnel Coat's at the gutter, Chain Reaction's when chained, the Fuse Pin's or the Powder Keg's as a pin falls", failures)

## Cues that show together on the lane (a chain of blasts) never cover each other: the
## first stands beside its mark, each later one takes the nearest free place on screen.
static func _places(failures: Array[String]) -> void:
	for screen in [Rect2(0, 72, 450, 728), Rect2(0, 72, 800, 378)]: # portrait and landscape, under the header
		for mark in [Vector2(290, 250), Vector2(400, 110), Vector2(20, 90)]:
			var taken: Array = []
			for i in 4:
				var box := Rect2(LaneCues.clear_of(mark, taken, screen) - LaneCues.BOX / 2, LaneCues.BOX)
				_expect(screen.encloses(box) and not taken.any(func(other): return other.intersects(box)),
					"lane cue %d at %s on %s is under the header, on screen and clear of the others (%s, %s)" % [i + 1, str(mark), str(screen), str(box), str(taken)], failures)
				taken.append(box)
	_expect(LaneCues.clear_of(Vector2(290, 250), [], Rect2(0, 72, 450, 728)) == Vector2(348, 204), "a lone lane cue stands beside its mark, up and to the right", failures)

static func _first(catalogue: Dictionary, items: Dictionary, setup: Array, id: String) -> Dictionary:
	var mine: Array = _cues(catalogue, items, setup).filter(func(x): return x.id == id and not x.get("lost", false))
	return mine[0] if not mine.is_empty() else {}

## The frame of a setup, resolved, with the director's owners and the rivets' links.
static func _frame(catalogue: Dictionary, items: Dictionary, setup: Array) -> Dictionary:
	var loadout := {"pins": {}, "charms": setup[2]}
	for p in ALL: loadout.pins[p] = setup[0].get(p, "pin.wood")
	loadout.merge(setup[1], true)
	var built := Builder.build(loadout, catalogue, setup[3], setup[4], setup[5])
	if not built.ok: return {"errors": built.errors}
	var snapshot := {"roll_mods": {}, "tactics": {}, "pin_mods": loadout.get("pin_mods", {}), "loadout": loadout}
	for roll in setup[4]:
		for extra in setup[4][roll]:
			if String(extra).begins_with("ball_mod."): snapshot.roll_mods[int(roll)] = extra
			else: snapshot.tactics[int(roll)] = snapshot.tactics.get(int(roll), []) + [extra]
	return {"frame": built.frame, "result": Rules.resolve(built.frame), "owners": Opening.owners(built.frame, items, snapshot), "links": loadout.get("pin_mod_links", {})}

## The projection over every resolver event of the frame.
static func _cues(catalogue: Dictionary, items: Dictionary, setup: Array) -> Array:
	var made := _frame(catalogue, items, setup)
	if made.has("errors"): return [{"id": "build failed: %s" % str(made.errors)}]
	if not made.result.get("ok", false): return [{"id": "resolve failed: %s" % str(made.result.get("errors"))}]
	var out: Array = []
	for event in made.result.events:
		out.append_array(Foundry.project(made.frame, event, made.owners, made.links))
	return out

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("foundry_events: " + label)
