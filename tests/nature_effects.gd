extends RefCounted
## W21-18 (AV-NA3): the checks shared by JAVNA3A to JAVNA3D, the Nature items' effects and
## sounds in the real game on J03C51 to J03C54's runs, as tests/foundry_effects.gd does for
## Foundry's. A cue on the score header is checked against the resolver's own event, the
## score rack's rings against the cue's counted spots, Reduced Motion against the setting;
## the lane's cues against each roll's own report and what the frame's leave says grew back
## or turned sticky. Every cue played sounds, but a cost or an explained zero, which never
## does.
const Nature = preload("res://src/presentation/nature_events.gd")
const Glyph = preload("res://src/presentation/nature_glyph.gd")
const Foundry = preload("res://src/presentation/foundry_glyph.gd")
const Assets = preload("res://src/presentation/item_assets.gd")
const LANE_EVENTS := ["weigh", "through", "freed", "pulled", "smoked"]

static func ours(id: String) -> bool:
	return id in Nature.IDS or id in Nature.PHYSICAL or id in Nature.ELSEWHERE

static func _still(j) -> bool:
	return j.lab.settings.reduced_motion or j.lab.settings.reduced_flash

static func _key(j, id: String, tail: String = "") -> String:
	return "na3_" + id.replace(".", "_") + tail + ("_reduced" if _still(j) else "")

static func _captioned(d: Dictionary) -> bool:
	return not Glyph.caption(d).is_empty() and Foundry.size_for(Glyph.caption(d)) >= 9

## The score, played through without a skip: each cue's first sighting, still and in
## motion, checked and captured; then the frame's cues.
static func scored(j, limit: int) -> Dictionary:
	for tick in limit:
		# Dummy audio mixes on wall time even when simulation uses fixed fps.
		OS.delay_msec(16)
		if j.lab.state in ["scoring", "frame_done"]:
			var key := inspect(j)
			if not key.is_empty(): await j._capture(key)
		if j.lab.state == "frame_done":
			await j.process_frame # the Homing Ball's own, once the score is done
			sounded(j)
			for serial in range(j.fx.rolls, j.lab.history.size()): rolled(j, serial)
			j.fx.rolls = j.lab.history.size()
			return j.lab.scored_frames[-1]
		await j.process_frame
	j._check(false, "unskipped Nature cues finish")
	return j.lab.scored_frames[-1]

## While a Nature cue shows on the score header: its checks. Returns the capture key for
## the first sighting of each item's payment or cost, still or in motion ("" otherwise).
static func inspect(j) -> String:
	var director = j.lab.motion.abilities
	var glyph = director.glyph
	if glyph.style == null or glyph.age >= glyph.style.duration or not ours(glyph.style.item_id): return ""
	var id: String = glyph.style.item_id
	var d: Dictionary = glyph.details
	if d.has("roll"): return "" # the lane's cue, still fading
	var key := _key(j, id, "_cost" if d.get("lost", false) else ("_count" if d.get("zero", false) else ("_lucky" if d.get("lucky", false) else "")))
	if j.fx.seen.has(key): return ""
	j.fx.seen[key] = true
	j._check(glyph.still == _still(j), "%s cue respects Reduced Motion" % id)
	j._check(glyph.identity == Assets.slot(id, "icon"), "%s cue shows the item's own icon slot" % id)
	j._check(_captioned(d), "%s cue is captioned, inside its box (%s)" % [id, Glyph.caption(d)])
	var spots: Array = d.get("positions", [])
	if not spots.is_empty():
		j._check(director.counted_rack_positions() == spots, "%s rings its counted spots on the score rack %s" % [id, str(spots)])
	if not String(d.get("source", "")).is_empty(): # the resolver's own event, unchanged
		var same: Array = j.lab.scored_frames[-1].result.events.filter(func(e): return e.get("source", "") == d.source and e.get("phase", "") == d.phase and int(e.get("effect_index", -1)) == int(d.effect_index))
		j._check(same.any(func(e): return e.get("amount", null) == d.get("amount", null) and e.get("op", "") == d.get("op", "")), "%s cue is the resolver's event (%s)" % [id, Glyph.caption(d)])
	return key

## Every Nature cue played that this journey has not checked yet: its sound played, unless
## skipped; a cost's or a zero's never did.
static func sounded(j) -> void:
	for e in j.lab.motion.abilities.history + j.lab.motion.abilities.nature_items.history:
		if e.get("fx_checked", false) or not ours(e.id): continue
		e.fx_checked = true
		var silent: bool = e.details.get("lost", false) or e.details.get("zero", false)
		if silent: j.fx.costs[e.id] = true
		else: j.fx.ids[e.id] = true
		j._check((not e.audio_played) if silent else (e.audio_played or e.get("skipped", false)), "%s %s (%s)" % [e.id, "costs or explains, so it is silent" if silent else "plays its sound", e.event])

## The lane's cues of one roll against its report.
static func rolled(j, serial: int) -> void:
	var report: Dictionary = j.lab.history[serial]
	var log: Dictionary = report.knockdown_log
	var cues: Array = j.lab.motion.abilities.history.filter(func(e): return int(e.details.get("roll", -1)) == serial and e.event in LANE_EVENTS and ours(e.id))
	var of := func(event: String) -> Array: return cues.filter(func(e): return e.event == event)
	var vined: Array = Array(log.knockdowns).filter(func(k): return k.cause == "vine").map(func(k): return int(k.position))
	j._check(of.call("pulled").map(func(e): return int(e.details.toppled)) == vined, "roll %d: each pin the vine pulled is cued once (%s)" % [serial, str(vined)])
	j._check(of.call("weigh").size() == (1 if report.roll_result.ball_id == "ball.acorn" else 0)
		and of.call("weigh").all(func(e): return is_equal_approx(float(e.details.mass), float(log.get("mass", 1.0)))), "roll %d: the Acorn Ball alone cues its thrown mass" % serial)
	j._check(of.call("through").size() == int(j.fx.get("held", {}).get(serial, 0)), "roll %d: each clump or old line the Moss Wrap went through is cued once (%d)" % [serial, of.call("through").size()])
	for e in of.call("freed"):
		j._check(int(e.details.toppled) in Array(log.get("honeyed", [])).map(func(p): return int(p)) and int(e.details.toppled) in report.roll_result.fallen_positions.map(func(p): return int(p)), "roll %d: Beeswax freed a honeyed pin (%s)" % [serial, str(e.details)])

## While a roll is aimed or the ball rolls: what the items do on the lane, each first
## sighting captured.
static func lane(j) -> void:
	var director = j.lab.motion.abilities
	var items = director.nature_items
	var rolling: bool = j.lab.state == "rolling"
	if rolling:
		if not j.fx.has("held"): j.fx.held = {}
		j.fx.held[j.lab.history.size()] = j.lab.lane.held.filter(func(h): return h.kind in ["thorns", "moss"]).size()
	var shown: Array = (director.world_glyphs if rolling else items.marks).filter(func(m): return m.style != null and m.visible and m.age <= m.style.duration and ours(m.style.item_id))
	for a in shown.size():
		for b in a:
			if Rect2(shown[a].position, shown[a].size).intersects(Rect2(shown[b].position, shown[b].size)): j._check(false, "%s and %s cue on the lane clear of each other" % [shown[b].style.item_id, shown[a].style.item_id])
	for marker in shown:
		var id: String = marker.style.item_id
		var key := _key(j, id, "_lane")
		if j.fx.seen.has(key) or marker.age < 0.12: continue
		j.fx.seen[key] = true
		j._check(marker.still == _still(j) and _captioned(marker.details), "%s on the lane: respects Reduced Motion, captioned %s" % [id, Glyph.caption(marker.details)])
		var room := Rect2(0, j.lab.regions.top_bar.end.y, j.lab.size.x, j.lab.size.y - j.lab.regions.top_bar.end.y)
		j._check(marker.is_visible_in_tree() and room.encloses(marker.get_rect()), "%s's cue is whole on the screen, under the header (%s)" % [id, str(marker.get_global_rect())])
		await j._capture(key)
	var moving := {"bees": items.bees.size() > 0 and items.bees[0].age > 0.35, "rise": items.moves.any(func(m): return m.kind == "rise" and m.age > 0.2),
		"walk": items.moves.any(func(m): return m.kind == "walk" and m.age > 0.2), "smoke": items.smoke.any(func(s): return s.age > 0.3)}
	for what in moving:
		if not moving[what] or j.fx.seen.has("na3_moving_" + what + ("_reduced" if _still(j) else "")): continue
		j.fx.seen["na3_moving_" + what + ("_reduced" if _still(j) else "")] = true
		j._check(not _still(j) or what == "smoke", "%s: nothing flies or rises under Reduced Motion" % what)
		if what == "bees": j._check(items.bees.all(func(b): return not j.lab.lane.pins[b.to].has_node("Honey")), "a pin's honey shows when its bee lands")
		await j._capture("na3_moving_" + what + ("_reduced" if _still(j) else ""))

## Between the rolls: the cues for what the leave says, once the lane is ready.
static func between(j) -> Array:
	return j.lab.motion.abilities.nature_items.history.filter(func(e): return int(e.details.roll) == j.lab.history.size())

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
