extends Node2D
## W20-16 (AV-FO3): what Foundry's items do on the lane, read from LaneWorld's own
## records (`blasts`, the split, `held`, the tracker's causes, the thrown mass) and never
## written back. Each event is cued once a roll through the ability director, and drawn:
## - a blast as a ring of its real radius on the deck, an outline that hides no pin;
## - a Detonator Pin's spark to each pin it topples (those count as the ball's own);
## - a trail behind each half of a split ball, and a skid where the Flux Coat holds;
## - a hard hat over each pin still braced, a lit fuse on the Powder Keg's pin, and the
##   Rivet's strap between its two pins.
## Reduced Motion or flash: the ring and the sparks stand still, and there is no trail.
const Lane = preload("res://src/simulation/lane_spec.gd")
const Rules = preload("res://src/rules/rival_rules.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Foundry = preload("res://src/presentation/foundry_events.gd")
const Glyph = preload("res://src/presentation/foundry_glyph.gd")
const HOT := Color("ffb35c")
const DARK := Color("2a1710")
const STEEL := Color("c9d3d9")
const HAT := Color("f2c14b")
const BOX := Vector2(64, 64) # a cue's box on the screen
const SHOWN := 0.7 # seconds a ring, spark or skid stays
var lab: Control
var director: Node
var rings: Array = [] # {x, f, radius, age}
var sparks: Array = [] # {from, to, age}: rack spots
var skids: Array = [] # {x, f, age}
var split_from := Vector3.ZERO
var split_age := 10.0
var straps: Array = [] # [spot, spot] while both stand
var _roll := -1 # the roll (lab.history.size()) these cursors read
var _lane_id := 0
var _blasts := 0
var _held := 0
var _falls := 0
var _relayed := false
var _split := false
var _rack: Dictionary = {} # the roll's pins as the rules score them

func _process(delta: float) -> void:
	for list in [rings, sparks, skids]:
		for mark in list: mark.age += delta
	rings = rings.filter(func(m): return m.age < SHOWN)
	sparks = sparks.filter(func(m): return m.age < SHOWN)
	skids = skids.filter(func(m): return m.age < SHOWN)
	split_age += delta
	queue_redraw()
	if lab.lane == null or lab.run == null: return
	straps = _straps()
	if lab.state != "rolling" or lab.lane.tracker == null: return # until the launch's first physics tick
	var lane = lab.lane
	if _roll != lab.history.size() or _lane_id != lane.get_instance_id():
		_roll = lab.history.size()
		_lane_id = lane.get_instance_id()
		_blasts = 0
		_held = 0
		_falls = 0
		_relayed = false
		_split = false
		_rack = Rules.frame_loadout(lab.active_rules(), lab.run.loadout(), lab.run.item).pins
		_weigh(lane)
	if lane.half != null and not _split:
		_split = true
		split_from = lane.ball_position()
		split_age = 0.0
		_cue("ball.splitter", "split", split_from, {"caption": "SPLITS"})
	while _held < lane.held.size():
		var hold: Dictionary = lane.held[_held]
		_held += 1
		if hold.kind not in ["groove", "lump"]: continue # W21-18: the Moss Wrap's (nature_items)
		skids.append({"x": float(hold.x), "f": float(hold.f), "age": 0.0})
		_cue("ball_mod.flux_coat", "held", Lane.world(hold.x, hold.f), {"caption": "HOLDS", "on": hold.kind})
	while _blasts < lane.blasts.size():
		var blast: Dictionary = lane.blasts[_blasts]
		_blasts += 1
		rings.append({"x": float(blast.x), "f": float(blast.f), "radius": float(blast.radius), "age": 0.0})
		var id: String = Foundry.blast_owner(blast, String(lane.launch.ball_id), _mod(), _rack, Tactics.keg(lab.frame_actions))
		_cue(id, "blast", Lane.world(blast.x, blast.f), {"caption": "CHAIN" if blast.kind == "chain" else "BLAST", "blast": blast.kind, "source": int(blast.source_position), "moved": blast.moved.duplicate()})
	while _falls < lane.tracker.sequence.size():
		var spot: int = lane.tracker.sequence[_falls]
		_falls += 1
		var fall: Dictionary = lane.tracker.pins[spot]
		var source := int(fall.source)
		if fall.cause != "pin" or not bool(lab.run.item(String(_rack.get(source, ""))).get("relays_direct", false)): continue
		sparks.append({"from": source, "to": spot, "age": 0.0})
		if not _relayed: # one sound a roll; each pin has its spark
			_relayed = true
			var at := Lane.spot(source)
			_cue("pin.detonator", "relay", Lane.world(at.x, at.y), {"caption": "DIRECT", "source": source, "toppled": spot})

## The thrown ball's weight at the launch, where an item changed it.
func _weigh(lane) -> void:
	var details := {"caption": Glyph.weight(lane.thrown_mass), "mass": lane.thrown_mass}
	if String(lane.launch.ball_id) == "ball.counterweight": _cue("ball.counterweight", "weigh", lane.ball_position(), details)
	if _mod() == "ball_mod.lead_core": _cue("ball_mod.lead_core", "weigh", lane.ball_position(), details)

## This roll's ball modification, "" when a rule stops it (Rust).
func _mod() -> String:
	var id := String(lab.frame_mods.get(lab.roll_index, ""))
	return id if not id.is_empty() and Rules.mod_plays(lab.active_rules(), lab.run.item(id)) else ""

func _cue(id: String, event: String, at: Vector3, details: Dictionary) -> void:
	details["roll"] = _roll
	var shown: Array = director.world_glyphs.filter(func(m): return m.style != null and m.age <= m.style.duration)
	var top: float = lab.regions.top_bar.end.y + 4.0
	director._world_cue(id, event, clear_of(lab.screen_point(at), shown.map(func(m): return Rect2(m.position, BOX)), Rect2(0, top, lab.size.x, lab.size.y - top)), details)

## The centre of a new cue's box: beside its mark, not over it (pins are small), or the
## nearest place in the area (the screen under the header) no cue still showing covers
## (blasts can chain at once).
static func clear_of(mark: Vector2, taken: Array, area: Rect2) -> Vector2:
	var first := Vector2.INF
	for row in [0, -1, 1, -2, 2]:
		for aside in [58, -58, 123]:
			var at := (mark + Vector2(aside, -46 + 65 * row)).clamp(area.position + BOX / 2, area.end - BOX / 2)
			if first == Vector2.INF: first = at
			if not taken.any(func(box): return box.intersects(Rect2(at - BOX / 2, BOX))): return at
	return first

## Riveted pairs still standing: [the Rivet's spot, its partner].
func _straps() -> Array:
	if not lab.run.rack.values().any(func(entry): return String(entry.mod) == "pin_mod.rivet"): return []
	var loadout: Dictionary = Rules.frame_loadout(lab.active_rules(), lab.run.loadout(), lab.run.item)
	var links: Dictionary = loadout.get("pin_mod_links", {})
	return links.keys().filter(func(from): return bool(lab.run.item(String(loadout.get("pin_mods", {}).get(from, ""))).get("rivet", false)) and _stands(int(from)) and _stands(int(links[from]))) \
		.map(func(from): return [int(from), int(links[from])])

## The pins in a hard hat: braced on the lane as the ball rolls, and from the card's play
## on, before the roll it braces.
func hats() -> Array:
	if lab.state != "rolling":
		return lab.lane.pins.keys().filter(_stands) if Tactics.braced(lab.frame_actions, lab.frame_reports.size() + 1) else []
	return lab.lane.pins.keys().filter(func(spot): return _stands(spot) and lab.lane.braced(spot))

## The pin the Powder Keg primed, while it stands (0 for none).
func fuse() -> int:
	var keg: int = Tactics.keg(lab.frame_actions)
	return keg if keg > 0 and _stands(keg) else 0

func _stands(spot: int) -> bool:
	return lab.lane.pins.has(spot) and (lab.lane.tracker == null or not bool(lab.lane.tracker.pins.get(spot, {}).get("fallen", false)))

func _draw() -> void:
	if lab.lane == null or lab.run == null or not lab.motion.sound.enabled or lab.settings_panel.visible or lab.state not in ["aim", "holding", "rolling", "tactic"]: return
	var still: bool = lab.settings.reduced_motion or lab.settings.reduced_flash
	for pair in straps:
		var a := _at(lab.lane.pins[pair[0]], 0.12)
		var b := _at(lab.lane.pins[pair[1]], 0.12)
		draw_line(a, b, DARK, 5, true)
		draw_line(a, b, STEEL, 2.5, true)
		for end in [a, b]: draw_circle(end, 2.5, STEEL)
	for spot in hats(): _hat(lab.lane.pins[spot])
	if fuse() > 0: _fuse(lab.lane.pins[fuse()], still)
	for ring in rings:
		var t := 1.0 if still else clampf(ring.age / SHOWN * 2.0, 0.1, 1.0)
		var fade := 1.0 if still else clampf(2.0 - ring.age / SHOWN * 2.0, 0.0, 1.0)
		var points := PackedVector2Array()
		for j in 33:
			var a := TAU * j / 32.0
			points.append(lab.screen_point(Lane.world(ring.x + cos(a) * ring.radius * t, ring.f + sin(a) * ring.radius * t, 0.01)))
		draw_polyline(points, Color(DARK, fade), 5, true)
		draw_polyline(points, Color(HOT, fade), 2.5, true)
	for spark in sparks:
		var from: Vector2 = Lane.spot(spark.from)
		var to: Vector2 = Lane.spot(spark.to)
		var a: Vector2 = lab.screen_point(Lane.world(from.x, from.y, 0.2))
		var b: Vector2 = lab.screen_point(Lane.world(to.x, to.y, 0.2))
		var tip := b if still else a.lerp(b, clampf(spark.age / SHOWN * 3.0, 0.1, 1.0))
		var bend := (tip - a).orthogonal() * 0.12
		var line := PackedVector2Array([a, a.lerp(tip, .4) + bend, a.lerp(tip, .6) - bend, tip])
		draw_polyline(line, DARK, 4, true)
		draw_polyline(line, HOT, 2, true)
	for skid in skids:
		var a: Vector2 = lab.screen_point(Lane.world(skid.x, skid.f - 0.3, 0.01))
		var b: Vector2 = lab.screen_point(Lane.world(skid.x, skid.f + 0.5, 0.01))
		for side in [-4, 4]: draw_line(a + Vector2(side, 0), b + Vector2(side, 0), STEEL, 2, true)
	if split_age < SHOWN and lab.lane.half != null and not still:
		var fade := 1.0 - split_age / SHOWN
		var from: Vector2 = lab.screen_point(split_from)
		for body in [lab.lane.ball, lab.lane.half]: draw_line(from, lab.screen_point(body.global_position), Color(HOT, fade), 2, true)

func _at(body: Node3D, height: float) -> Vector2:
	return lab.screen_point(body.global_transform * Vector3(0, height, 0))

## A hat on the pin's crown, drawn to the pin's own size on the screen.
func _hat(body: Node3D) -> void:
	var crown := _at(body, Lane.PIN_HEIGHT * 0.92)
	var w := maxf(absf(_at(body, 0.0).y - crown.y) * 0.17, 2.0)
	var dome := PackedVector2Array()
	for j in 9: dome.append(crown + Vector2.from_angle(PI + PI * j / 8.0) * Vector2(w * .85, w * 1.2))
	draw_colored_polygon(dome, HAT)
	var brim := Vector2(w * 1.05, 0)
	draw_line(crown - brim, crown + brim, DARK, maxf(w * 0.6, 1.4), true)
	draw_line(crown - brim, crown + brim, HAT, maxf(w * 0.32, 0.7), true)

## The Powder Keg's lit fuse on the pin it primed.
func _fuse(body: Node3D, still: bool) -> void:
	var crown := _at(body, Lane.PIN_HEIGHT)
	var w := maxf(absf(_at(body, 0.0).y - crown.y) * 0.24, 4.0)
	var tip := crown + Vector2(w * 0.8, -w * 1.4)
	draw_polyline(PackedVector2Array([crown, crown + Vector2(0, -w), tip]), DARK, 2.5, true)
	var size := w * (0.55 if still else 0.45 + 0.2 * absf(sin(Time.get_ticks_msec() * 0.012)))
	draw_circle(tip, size + 1.5, DARK)
	draw_circle(tip, size, HOT)
