extends RefCounted
## W19-10 (AV-SP3): the Spectral cue projection (src/presentation/spectral_events.gd)
## on the resolver's own events. Each scored item is resolved in a frame where it pays
## or repeats, and the projection must cue it, as the ability director does (owners
## from the frame and its snapshot: the roll's modification and thrown card). A frame
## where the item does nothing must not cue it. Every Spectral item is in exactly one
## of the projection's lists, and has its activation style and sound.
const ContentSet = preload("res://src/rules/content_set.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Mods = preload("res://src/presentation/modification_events.gd")
const Spectral = preload("res://src/presentation/spectral_events.gd")
const Glyph = preload("res://src/presentation/spectral_glyph.gd")
const C36 = preload("res://tests/mechanics_c36_test.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("spectral_c34").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_lists(items, failures)
	var strike := [C36._report(1, ALL, ALL)]
	var echo := [C36._report(1, ALL, ALL, "ball.echo")]
	var spare := [C36._report(1, [1, 2, 3, 4, 5, 6, 7], ALL), C36._report(2, [8, 9, 10], [8, 9, 10])]
	var open := [C36._report(1, [1, 2, 3, 4, 5, 6], ALL), C36._report(2, [7], [7, 8, 9, 10])]
	var late := [C36._report(1, [2, 3, 4, 5, 6, 7, 8, 9, 10, 1], ALL)]
	var fading := _under("boss_rule.fading")
	# id: [pins, charms, reports, context, extras by roll] where it pays or repeats
	var paying := {
		"ball.revenant": [{}, [], [C36._report(1, [5, 2, 4, 8, 9, 1, 3], ALL), C36._report(2, [6, 10, 7], [6, 7, 10], "ball.revenant")], {}, {}],
		"ball.spectre": [{}, [], [C36._report(1, [1, 3, 2, 5, 6, 4, 9, 8, 10, 7], ALL, "ball.spectre", [2, 4, 7, 8, 10])], {}, {}],
		"ball.wraith": [{}, [], [C36._report(1, [3, 1, 2, 5, 4, 6, 8, 9, 7, 10], ALL, "ball.wraith")], {}, {}],
		"consumable.echo_call": [{}, [], [C36._report(1, [3, 1, 2, 5, 4, 6, 8, 9, 7, 10], ALL)], {}, {1: ["consumable.echo_call"]}],
		"charm.requiem": [{}, ["charm.requiem"], [C36._report(1, [5, 1, 2, 3, 4, 6, 7, 8, 9, 10], ALL)], {}, {}],
		"pin.bell": [{3: "pin.bell"}, [], [C36._report(1, [1, 3, 2, 4, 5, 6, 7, 8, 9, 10], ALL)], {}, {}],
		"ball_mod.second_echo": [{}, [], echo, {}, {1: ["ball_mod.second_echo"]}],
		"pin.frost": [{7: "pin.frost"}, [], [C36._report(1, [1, 2, 3, 4, 5, 6], ALL), C36._report(2, [7, 8, 9, 10], [7, 8, 9, 10])], {}, {}],
		"pin.phantom": [{4: "pin.phantom"}, [], strike, {}, {}],
		"pin.echo": [{3: "pin.echo"}, [], strike, {}, {}],
		"charm.haunting": [{}, ["charm.haunting"], echo, {}, {}],
		"charm.reflection": [{}, ["charm.flat_bonus", "charm.reflection"], strike, {}, {}],
		"charm.last_rites": [{}, ["charm.last_rites"], late, {}, {}],
		"charm.second_sight": [{}, ["charm.second_sight"], spare, {}, {}],
		"charm.vigil": [{}, ["charm.vigil"], open, {}, {}],
		"charm.choir": [{}, ["charm.choir"], echo, {}, {}],
		"charm.bell_tower": [{}, ["charm.bell_tower"], echo, {}, {}],
		"charm.vow_of_silence": [{}, ["charm.vow_of_silence"], strike, {}, {}],
		"charm.stillness": [{}, ["charm.stillness"], strike, {}, {}],
		"charm.ember": [{}, ["charm.ember"], spare, {}, {}],
		"charm.wick": [{}, ["charm.wick"], spare, {}, {}],
	}
	_expect(paying.keys().all(func(id): return id in Spectral.IDS) and Spectral.IDS.all(func(id): return paying.has(id)), "every scored Spectral item has a paying frame here", failures)
	for id in paying:
		var cues := _cues(catalogue, items, paying[id])
		var mine: Array = cues.filter(func(c): return c.id == id)
		_expect(not mine.is_empty(), "%s: the projection cues it where it pays (%s)" % [id, str(cues.map(func(c): return c.id))], failures)
		for c in mine:
			_expect(not Glyph.caption(c).is_empty(), "%s: its cue is captioned" % id, failures)
			if id in Spectral.REPEATERS:
				_expect(c.phase == "retrigger" and int(c.repeat) >= 1 and c.positions == [int(c.position)], "%s: a repeat of the pin it rings (%s)" % [id, str(c.positions)], failures)
			elif id != "ball_mod.second_echo":
				_expect(float(c.amount) > 0, "%s: a payment (%s)" % [id, str(c.amount)], failures)
	_details(catalogue, items, paying, fading, failures)
	# Where they do nothing, nothing is cued.
	var quiet := {
		"charm.last_rites": [{}, ["charm.last_rites"], strike, {}, {}],
		"charm.second_sight": [{}, ["charm.second_sight"], strike, {}, {}],
		"charm.ember": [{}, ["charm.ember"], open, {}, {}],
		"charm.vow_of_silence": [{}, ["charm.vow_of_silence"], spare, _under("boss_rule.silence"), {}],
		"charm.reflection": [{}, ["charm.reflection", "charm.flat_bonus"], [C36._report(1, [1, 2, 3], ALL), C36._report(2, [4], [4, 5, 6, 7, 8, 9, 10])], {}, {}],
		"pin.echo": [{1: "pin.echo"}, [], strike, {}, {}],
		"pin.frost": [{7: "pin.frost"}, [], strike, {}, {}],
		"ball_mod.second_echo": [{}, [], strike, {}, {1: ["ball_mod.second_echo"]}],
		"ball.revenant": [{}, [], [C36._report(1, ALL, ALL, "ball.revenant")], {}, {}],
		"charm.choir": [{}, ["charm.choir"], strike, {}, {}],
	}
	for id in quiet:
		var cues := _cues(catalogue, items, quiet[id])
		_expect(not cues.any(func(c): return c.id == id), "%s: no cue where it does nothing (%s)" % [id, str(cues.map(func(c): return c.id))], failures)
	return failures

## The projection's lists cover Spectral's 30 items, each once, and each has its style
## and sound; the two removed upgrades are in none.
static func _lists(items: Dictionary, failures: Array[String]) -> void:
	var listed: Array = Spectral.IDS + Spectral.PHYSICAL + Spectral.ELSEWHERE
	# E22-L05: Spectral is live, so its 30 are the items whose activation is Spectral's.
	var spectral: Array = items.keys().filter(func(id): return String(items[id].get("assets", {}).get("activation", "")).begins_with("res://assets/items/spectral/"))
	_expect(listed.size() == 30 and spectral.size() == 30 and spectral.all(func(id): return listed.count(id) == 1), "each of Spectral's 30 items is cued from exactly one place", failures)
	_expect(not listed.any(func(id): return id in ["shop_upgrade.seance_table", "shop_upgrade.echo_stall"]), "the Séance Table and the Echo Stall cue nowhere", failures)
	for id in spectral:
		var item: Dictionary = items.get(id, {})
		var assets: Dictionary = item.get("assets", {})
		_expect(String(assets.get("activation", "")) == "res://assets/items/spectral/activation.%s.tres" % id and String(assets.get("sound", "")) == "res://assets/audio/sound.%s.wav" % id
			and bool(item.get("completeness", {}).get("effects_audio", false)) and ResourceLoader.exists(assets.get("activation", "")) and ResourceLoader.exists(assets.get("sound", "")),
			"%s has its activation style and sound, and effects_audio" % id, failures)

## Counted facts: the rack spots each cue rings, from the frame, not the animation.
static func _details(catalogue: Dictionary, items: Dictionary, paying: Dictionary, fading: Dictionary, failures: Array[String]) -> void:
	var c := _first(catalogue, items, paying["pin.echo"], "pin.echo")
	_expect(int(c.get("echo_spot", 0)) == 2 and c.get("positions", []) == [2, 3], "the Echo Pin down third rings the pin before it and its own (%s)" % str(c.get("positions")), failures)
	c = _first(catalogue, items, paying["charm.reflection"], "charm.reflection")
	_expect(c.get("copied", "") == "charm.flat_bonus", "Reflection names the Charm it copies (%s)" % str(c.get("copied")), failures)
	c = _first(catalogue, items, paying["charm.last_rites"], "charm.last_rites")
	_expect(c.get("positions", []) == [1], "Last Rites rings the head pin", failures)
	c = _first(catalogue, items, paying["charm.vigil"], "charm.vigil")
	_expect(c.get("positions", []) == [8, 9, 10] and not c.get("rule", true), "Vigil rings the three pins left standing (%s)" % str(c.get("positions")), failures)
	c = _first(catalogue, items, paying["charm.second_sight"], "charm.second_sight")
	_expect(c.get("positions", []) == [8, 9, 10], "Second Sight rings roll 2's pins", failures)
	var faded: Array = _cues(catalogue, items, [{}, ["charm.wick"], paying["charm.wick"][2], fading, {}]).filter(func(x): return x.id == "charm.wick")
	_expect(faded.any(func(x): return x.get("rule", false)), "under Fading, Wick's rule bonus is its own cue", failures)
	var echoes: Array = _cues(catalogue, items, paying["ball_mod.second_echo"]).filter(func(x): return x.id == "ball_mod.second_echo")
	_expect(not echoes.is_empty() and echoes.all(func(x): return int(x.repeat) >= 2 and Glyph.caption(x) == "TWICE"), "Second Echo cues the second repeat only, TWICE", failures)

static func _first(catalogue: Dictionary, items: Dictionary, setup: Array, id: String) -> Dictionary:
	var mine: Array = _cues(catalogue, items, setup).filter(func(x): return x.id == id)
	return mine[0] if not mine.is_empty() else {}

## The projection over every resolver event of the frame, with the director's owners.
static func _cues(catalogue: Dictionary, items: Dictionary, setup: Array) -> Array:
	var extras: Dictionary = setup[4]
	var built := Builder.build(C36._loadout(setup[0], setup[1]), catalogue, setup[2], extras, setup[3])
	if not built.ok: return [{"id": "build failed: %s" % str(built.errors)}]
	var result := Rules.resolve(built.frame)
	if not result.get("ok", false): return [{"id": "resolve failed"}]
	var snapshot := {"roll_mods": {}, "tactics": {}}
	for roll in extras:
		for extra in extras[roll]:
			if String(extra).begins_with("ball_mod."): snapshot.roll_mods[int(roll)] = extra
			else: snapshot.tactics[int(roll)] = snapshot.tactics.get(int(roll), []) + [extra]
	var owners: Dictionary = Mods.owners(built.frame, items, snapshot)
	var out: Array = []
	for event in result.get("events", []):
		out.append_array(Spectral.project(built.frame, event, owners))
	return out

static func _under(rule: String) -> Dictionary:
	var context := RivalRules.frame_context([rule], {})
	context["rival_rules"] = [rule]
	return context

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("spectral_events: " + label)
