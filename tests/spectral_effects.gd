extends RefCounted
## W19-10 (AV-SP3): the checks shared by JAVSP3A to JAVSP3E, the Spectral items' effects
## and sounds in the real game on J03C36 to J03C40's runs, as tests/royal_effects.gd
## does for Royal's. A cue on the score header is checked against the resolver's own
## event (its repeat, count and amount), the score rack's rings against the cue's
## counted spots, Reduced Motion against the setting; every Spectral cue the director
## played, scored or while the ball rolled, plays its sound (or was skipped).
const Spectral = preload("res://src/presentation/spectral_events.gd")
const Glyph = preload("res://src/presentation/spectral_glyph.gd")
const Assets = preload("res://src/presentation/item_assets.gd")

## While a Spectral cue shows on the score header: its checks. Returns the capture key
## for the first sighting of each item, still or in motion ("" otherwise).
static func inspect(j, seen: Dictionary) -> String:
	var lab = j.lab
	var director = lab.motion.abilities
	var glyph = director.glyph
	if glyph.style == null or glyph.age >= glyph.style.duration or glyph.style.item_id not in Spectral.IDS: return ""
	var id: String = glyph.style.item_id
	var d: Dictionary = glyph.details
	var reduced: bool = lab.settings.reduced_motion or lab.settings.reduced_flash
	var key := "sp3_" + id.replace(".", "_") + ("_reduced" if reduced else "")
	if seen.has(key): return ""
	seen[key] = true
	j._check(glyph.still == reduced, "%s cue respects Reduced Motion" % id)
	j._check(glyph.identity == Assets.slot(id, "icon"), "%s cue shows the item's own icon slot" % id)
	j._check(not Glyph.caption(d).is_empty(), "%s cue is captioned (%s)" % [id, Glyph.caption(d)])
	var positions: Array = d.get("positions", [])
	if not positions.is_empty():
		j._check(director.counted_rack_positions() == positions, "%s rings its counted spots on the score rack %s" % [id, str(positions)])
	var position := int(d.get("position", 0))
	var repeat := int(d.get("repeat", 0))
	if id in Spectral.REPEATERS:
		j._check(d.get("phase", "") == "retrigger" and repeat >= 1 and Glyph.caption(d) == "AGAIN" and positions == [position] and position >= 1,
			"%s cues a repeat of pin %d (repeat %d)" % [id, position, repeat])
	elif id == "ball_mod.second_echo":
		j._check(repeat >= 2 and Glyph.caption(d) == "TWICE", "Second Echo cues a pin's second repeat (%d)" % repeat)
	else:
		j._check(float(d.get("amount", 0)) > 0, "%s cue is a payment (%s)" % [id, str(d.get("amount"))])
	match id:
		"pin.echo":
			j._check(int(d.get("echo_spot", 0)) >= 1 and positions == [int(d.echo_spot), position], "the Echo Pin rings the pin it echoes and its own (%s)" % str(positions))
		"charm.reflection":
			j._check(not String(d.get("copied", "")).is_empty() and String(d.copied) != "charm.reflection", "Reflection names the Charm it copies (%s)" % str(d.get("copied")))
		"charm.last_rites":
			j._check(positions == [1], "Last Rites rings the head pin")
		"charm.vigil":
			if not bool(d.get("rule", false)):
				j._check(positions.size() == int(d.get("count", -1)), "Vigil rings each pin left standing (%d)" % positions.size())
	return key

## Every Spectral cue the director played that this journey has not checked yet played
## its sound, or was skipped; each is checked once. Returns the ids cued, by event.
static func sounded(j) -> Array:
	var ids: Array = []
	for e in j.lab.motion.abilities.history:
		if e.get("fx_checked", false): continue
		e.fx_checked = true
		if e.id not in Spectral.IDS and e.id not in Spectral.PHYSICAL and e.id not in Spectral.ELSEWHERE: continue
		if e.id not in ids: ids.append(e.id)
		j._check(e.audio_played or e.skipped, "%s plays its sound (%s)" % [e.id, e.event])
	return ids

## The director's cues of `id` while the ball rolled, by event.
static func rolled(j, id: String) -> Array:
	return j.lab.motion.abilities.history.filter(func(e): return e.id == id and e.event in ["phase", "held", "float", "ouija"])
