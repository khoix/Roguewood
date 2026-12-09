extends RefCounted
## W18-8 (AV-R4): the checks shared by JAVR4A to JAVR4D, the Royal items' effects and
## sounds in the real game on J03C30 to J03C33's runs. A cue on screen is checked
## against the resolver's own event (its count and amount), the score rack's rings
## against the cue's counted spots, Reduced Motion against the setting; every cue a
## scored event made plays its sound (or was skipped).
const Royal = preload("res://src/presentation/royal_events.gd")
const NEIGHBOURS = preload("res://src/rules/frame_rules.gd").NEIGHBOURS

## While a Royal cue shows on the score header: its checks. Returns the capture key
## for the first sighting of each item, still or in motion ("" otherwise).
static func inspect(j, seen: Dictionary) -> String:
	var lab = j.lab
	var director = lab.motion.abilities
	var glyph = director.glyph
	if glyph.style == null or glyph.age >= glyph.style.duration or glyph.style.item_id not in Royal.IDS: return ""
	var id: String = glyph.style.item_id
	var d: Dictionary = glyph.details
	var reduced: bool = lab.settings.reduced_motion or lab.settings.reduced_flash
	var key := "r4_" + id.replace(".", "_") + ("_reduced" if reduced else "")
	if seen.has(key): return ""
	seen[key] = true
	j._check(glyph.still == reduced, "%s cue respects Reduced Motion" % id)
	j._check(glyph.identity != null, "%s cue shows its icon" % id)
	j._check(float(d.get("amount", 0)) > 0 and not preload("res://src/presentation/royal_glyph.gd").caption(d).is_empty(), "%s cue is a payment, captioned (%s)" % [id, str(d.get("amount"))])
	var positions: Array = d.get("positions", [])
	if not positions.is_empty():
		j._check(director.counted_rack_positions() == positions, "%s rings its counted spots on the score rack %s" % [id, str(positions)])
	var amount := float(d.get("amount", 0))
	var count := int(d.get("count", 0))
	var position := int(d.get("position", 0))
	match id:
		"pin.page": j._check(int(d.get("copy_spot", 0)) in NEIGHBOURS.get(position, []), "the Page Pin copies a neighbour (%d from %d)" % [position, int(d.get("copy_spot", 0))])
		"pin.throne": j._check(position == 1 and amount in [40.0, 80.0], "the Throne Pin's cue is its head-spot 40 (%s)" % str(amount))
		"pin.coffer": j._check(count >= 1 and amount == 5.0 * count, "the Coffer Pin counts $5 steps (%d, +%s)" % [count, str(amount)])
		"pin.marble": j._check(amount in [35.0, 70.0], "the Marble Pin pays 35 (%s)" % str(amount))
		"pin.signet": j._check(positions == NEIGHBOURS.get(position, []).map(func(q): return int(q)), "the Signet rings its neighbours %s" % str(positions))
		"charm.rear_guard": j._check(positions == [7, 8, 9, 10] and amount == 60.0, "Rear Guard counts the back row (+60)")
		"charm.sentries": j._check(positions == [7, 10] and amount == 70.0, "Sentries counts both corners (+70)")
		"charm.rank_and_file": j._check(amount == 2.0 * count and Royal.ROWS.filter(func(r): return r.all(func(p): return p in positions)).size() == count, "Rank and File: +2 Mult for each of %d rows, ringed" % count)
		"charm.grace": j._check(amount == 8.0 * count, "Grace adds 8 per pin down (%d)" % count)
		"charm.regalia": j._check(amount == 25.0 * count, "Regalia adds 25 per material (%d)" % count)
		"charm.royal_mint": j._check(d.get("op", "") == "payout" and amount >= 1 and amount <= 3, "Royal Mint pays $1 to $3 (%s)" % str(amount))
		"charm.heirloom": j._check(amount == 60.0 and int(d.get("lose", 0)) == 2, "Heirloom: +60 Value, drawn with its −2 Mult")
		"charm.coronation": j._check(amount == (2.0 if d.get("court", false) else 1.5), "Coronation ×1.5, or ×2 under One and Done")
		"consumable.royal_decree": j._check(float(d.get("decreed_from", 0)) > 0 and amount == 2.0 * float(d.decreed_from) and positions == [position], "Royal Decree doubles its pin's %s" % str(d.get("decreed_from")))
		"charm.bookends": j._check((d.get("side", "") == "left" and amount == 40.0) or (d.get("side", "") == "right" and amount == 2.0), "Bookends pays at its %s end" % d.get("side", ""))
	return key

## Every Royal cue in the director's history since `start` played its sound, or was
## skipped. Returns the ids cued.
static func sounded(j, start: int) -> Array:
	var ids: Array = []
	for e in j.lab.motion.abilities.history.slice(start):
		if e.id not in Royal.IDS and e.id not in Royal.ELSEWHERE: continue
		if e.id not in ids: ids.append(e.id)
		j._check(e.audio_played or e.skipped, "%s plays its sound" % e.id)
	return ids
