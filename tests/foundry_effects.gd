extends RefCounted
## W20-16 (AV-FO3): the checks shared by JAVFO3A to JAVFO3D, the Foundry items' effects
## and sounds in the real game on J03C44 to J03C47's runs, as tests/spectral_effects.gd
## does for Spectral's. A cue on the score header is checked against the resolver's own
## event, the score rack's rings against the cue's counted spots, Reduced Motion against
## the setting; the lane's cues against each roll's own report (its blasts, its split, the
## thrown mass, what a Detonator Pin toppled). Every cue the director played sounds, but a
## cost or an explained zero, which never does.
const Foundry = preload("res://src/presentation/foundry_events.gd")
const Glyph = preload("res://src/presentation/foundry_glyph.gd")
const Assets = preload("res://src/presentation/item_assets.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const LANE_EVENTS := ["weigh", "split", "blast", "held", "relay"]

static func ours(id: String) -> bool:
	return id in Foundry.IDS or id in Foundry.PHYSICAL or id in Foundry.ELSEWHERE

static func _still(j) -> bool:
	return j.lab.settings.reduced_motion or j.lab.settings.reduced_flash

static func _key(id: String, tail: String, reduced: bool) -> String:
	return "fo3_" + id.replace(".", "_") + tail + ("_reduced" if reduced else "")

## "_landscape" while the window is turned (`turned`).
static func _shape(j) -> String:
	return "_landscape" if j.fx.has("upright") else ""

## The score, played through without a skip: each cue's first sighting, still and in
## motion, checked and captured; then the frame's cues.
static func scored(j, limit: int) -> Dictionary:
	for tick in limit:
		# Dummy audio mixes on wall time even when simulation uses fixed fps.
		OS.delay_msec(16)
		turned(j)
		if j.lab.state in ["scoring", "frame_done"]:
			var key := inspect(j)
			if not key.is_empty(): await j._capture(key)
		if j.lab.state == "frame_done":
			sounded(j)
			for serial in range(j.fx.rolls, j.lab.history.size()): rolled(j, serial)
			j.fx.rolls = j.lab.history.size()
			return j.lab.scored_frames[-1]
		await j.process_frame
	j._check(false, "unskipped Foundry cues finish")
	return j.lab.scored_frames[-1]

## While a Foundry cue shows on the score header: its checks. Returns the capture key for
## the first sighting of each item's payment or cost, still or in motion ("" otherwise).
static func inspect(j) -> String:
	var director = j.lab.motion.abilities
	var glyph = director.glyph
	if glyph.style == null or glyph.age >= glyph.style.duration or not ours(glyph.style.item_id): return ""
	var id: String = glyph.style.item_id
	var d: Dictionary = glyph.details
	if d.get("event", d.get("phase", "")) in LANE_EVENTS or d.has("roll"): return "" # the lane's cue, still fading
	var key := _key(id, "_cost" if d.get("lost", false) else ("_" + String(d.phase) if d.get("phase", "") in ["cracked", "overheat", "after_bank"] else ""), _still(j)) + _shape(j)
	if j.fx.seen.has(key): return ""
	j.fx.seen[key] = true
	j._check(glyph.still == _still(j), "%s cue respects Reduced Motion" % id)
	j._check(glyph.identity == Assets.slot(id, "icon"), "%s cue shows the item's own icon slot" % id)
	j._check(not Glyph.caption(d).is_empty() and Glyph.size_for(Glyph.caption(d)) >= 9, "%s cue is captioned, inside its box (%s)" % [id, Glyph.caption(d)])
	var spots: Array = d.get("positions", [])
	if not spots.is_empty():
		j._check(director.counted_rack_positions() == spots, "%s rings its counted spots on the score rack %s" % [id, str(spots)])
	if not String(d.get("source", "")).is_empty(): # the resolver's own event, unchanged
		var same: Array = j.lab.scored_frames[-1].result.events.filter(func(e): return e.get("source", "") == d.source and e.get("phase", "") == d.phase and int(e.get("effect_index", -1)) == int(d.effect_index))
		j._check(same.any(func(e): return e.get("amount", null) == d.get("amount", null) and e.get("op", "") == d.get("op", "")), "%s cue is the resolver's event (%s)" % [id, Glyph.caption(d)])
	return key

## Every Foundry cue the director played that this journey has not checked yet: its sound
## played, unless skipped; a cost's or a zero's never did.
static func sounded(j) -> void:
	for e in j.lab.motion.abilities.history:
		if e.get("fx_checked", false) or not ours(e.id): continue
		e.fx_checked = true
		var silent: bool = e.details.get("lost", false) or e.details.get("zero", false)
		if not silent: j.fx.ids[e.id] = true
		else: j.fx.costs[e.id] = true
		j._check((not e.audio_played) if silent else (e.audio_played or e.skipped), "%s %s (%s)" % [e.id, "costs or explains, so it is silent" if silent else "plays its sound", e.event])

## The lane's cues of one roll against its report.
static func rolled(j, serial: int) -> void:
	var report: Dictionary = j.lab.history[serial]
	var log: Dictionary = report.knockdown_log
	var cues: Array = j.lab.motion.abilities.history.filter(func(e): return int(e.details.get("roll", -1)) == serial and e.event in LANE_EVENTS)
	var of := func(event: String) -> Array: return cues.filter(func(e): return e.event == event)
	var known: Array = Array(log.get("blasts", [])).filter(func(b): return String(b.kind) != "contact" or ours(report.roll_result.ball_id))
	j._check(of.call("blast").map(func(e): return [e.details.blast, e.details.source, e.details.moved]) == known.map(func(b): return [b.kind, int(b.source_position), b.moved]),
		"roll %d: each blast is cued once, in order (%s)" % [serial, str(known.map(func(b): return [b.kind, b.source_position]))])
	j._check(of.call("split").size() == (1 if bool(log.get("split", false)) else 0), "roll %d: a split is cued once, and only when the ball split" % serial)
	j._check(of.call("held").size() == int(j.fx.get("held", {}).get(serial, 0)), "roll %d: each groove or lump the Flux Coat holds over is cued once (%d of %d)" % [serial, of.call("held").size(), int(j.fx.get("held", {}).get(serial, 0))])
	for e in of.call("weigh"):
		j._check(is_equal_approx(float(e.details.mass), float(log.get("mass", 1.0))), "roll %d: %s cues the thrown mass, %s" % [serial, e.id, e.details.caption])
	if report.roll_result.ball_id == "ball.counterweight":
		j._check(of.call("weigh").any(func(e): return e.id == "ball.counterweight"), "roll %d: the Counterweight cues its weight" % serial)
	for e in of.call("relay"):
		j._check(log.knockdowns.any(func(k): return k.cause == "pin" and int(k.source_position) == int(e.details.source) and int(k.position) == int(e.details.toppled)), "roll %d: the Detonator's cue is a pin it toppled (%s)" % [serial, str(e.details)])

## While the ball rolls: the first sighting of each lane cue, captured with what the lane
## draws for it.
static func lane(j) -> void:
	var director = j.lab.motion.abilities
	var shown: Array = director.world_glyphs.filter(func(m): return m.style != null and m.age <= m.style.duration and ours(m.style.item_id))
	for a in shown.size():
		for b in a:
			var apart: bool = not Rect2(shown[a].position, shown[a].size).intersects(Rect2(shown[b].position, shown[b].size))
			if not apart: j._check(false, "%s and %s cue on the lane clear of each other" % [shown[b].style.item_id, shown[a].style.item_id])
	if not j.fx.has("held"): j.fx.held = {}
	j.fx.held[j.lab.history.size()] = j.lab.lane.held.size()
	await drawn(j)
	for marker in director.world_glyphs:
		if marker.style == null or marker.age > marker.style.duration or not ours(marker.style.item_id): continue
		var id: String = marker.style.item_id
		var key := _key(id, "_lane", _still(j)) + _shape(j)
		if j.fx.seen.has(key) or marker.age < 0.12: continue
		j.fx.seen[key] = true
		j._check(marker.still == _still(j) and Glyph.size_for(Glyph.caption(marker.details)) >= 9, "%s on the lane: respects Reduced Motion, captioned %s" % [id, Glyph.caption(marker.details)])
		if marker.details.has("blast"):
			var rings: Array = director.foundry_lane.rings
			j._check(not rings.is_empty() and rings.all(func(r): return float(r.radius) > 0.0), "%s draws its blast's ring (%s)" % [id, str(rings)])
			var room := Rect2(0, j.lab.regions.top_bar.end.y, j.lab.size.x, j.lab.size.y - j.lab.regions.top_bar.end.y)
			j._check(marker.is_visible_in_tree() and room.encloses(marker.get_rect()), "%s's cue is whole on the screen, under the header (%s)" % [id, str(marker.get_global_rect())])
		await j._capture(key)

## What the lane draws on its pins: a hat on each braced pin, the Powder Keg's fuse and
## the Rivet's strap, each captured once in a close view (or at once when the view is still).
static func drawn(j) -> void:
	var lane = j.lab.motion.abilities.foundry_lane
	var near: bool = _still(j) or j.lab.lane.ball_position().z < Lane.world(0.0, 14.0).z
	if not near: return
	var marks := {"hats": not lane.hats().is_empty(), "fuse": lane.fuse() > 0, "strap": not lane.straps.is_empty()}
	for mark in marks:
		var key := "fo3_drawn_%s%s%s" % [mark, "_reduced" if _still(j) else "", _shape(j)]
		if not marks[mark] or j.fx.seen.has(key): continue
		j.fx.seen[key] = true
		await j._capture(key)

## A roll seen in landscape, once for a journey with `fx.wide`: the window turns before the
## ball is far down the lane, so its cues are placed for that shape, and back once the
## roll and its score are done.
static func turned(j) -> void:
	var root: Window = j.root
	if j.lab.state == "rolling" and j.fx.get("wide", false) and not _still(j) and root.size.x < root.size.y:
		j.fx.wide = false
		j.fx.upright = root.size
		root.size = Vector2i(root.size.y, root.size.x)
	elif j.lab.state not in ["rolling", "scoring"] and j.fx.has("upright"):
		root.size = j.fx.upright
		j.fx.erase("upright")

## Sets Reduced Motion through the real settings.
static func motion_setting(j, reduced: bool) -> void:
	if j.lab.settings.reduced_motion == reduced: return
	await j._focus_accept(j.scene.options)
	await j._focus_accept(j.lab.settings_panel.reduced_motion)
	await j._focus_accept(j.lab.settings_panel.close)
	await j._focus_accept(j.scene.resume)
	j._check(j.lab.settings.reduced_motion == reduced, "native Reduced Motion setting applies")

## The run's cues: each expected item cued with its sound, each expected cost cued silently.
static func cued(j, name: String, expected: Array, costs: Array = []) -> void:
	sounded(j)
	print("%s cued: %s; costs: %s" % [name, str(j.fx.ids.keys()), str(j.fx.costs.keys())])
	print("%s captures: %s" % [name, str(j.fx.seen.keys())])
	for id in expected: j._check(j.fx.ids.has(id), "%s cued in the run" % id)
	for id in costs: j._check(j.fx.costs.has(id), "%s's cost cued in the run" % id)
