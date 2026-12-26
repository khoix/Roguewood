extends Node2D
## W21-18 (AV-NA3): what Nature's items do on the lane, read from the lab's and LaneWorld's
## own records (`frame_leave`, the roll reports, `held`, the tracker's causes, the thrown
## mass) and never written back. Each event is cued once.
## Between the rolls and between frames:
## - bees fly out of the Honeycomb Pin's or the Hive Ball's cue to every pin they honey,
##   whose coat shows as its bee lands (nature_growth);
## - a pin that grew back rises from the boards; a Goose Pin waddles to its next spot; the
##   honey a Queen Bee kept is named as the frame begins.
## As the ball is thrown and rolls: the Acorn Ball's weight, the Smoker's drift over the
## honeyed pins, the Moss Wrap through thorns and moss, Beeswax freeing a pin, and the vine
## as it pulls the second pin. After the frame, the Homing Ball's flight back to the hand.
## Reduced Motion or flash: no flight, drift or rise; the honey and the pins are there at
## once, and each cue stands still. A restored game replays nothing.
const Lane = preload("res://src/simulation/lane_spec.gd")
const Assets = preload("res://src/presentation/item_assets.gd")
const Glyph = preload("res://src/presentation/nature_glyph.gd")
const FoundryGlyph = preload("res://src/presentation/foundry_glyph.gd")
const FoundryLane = preload("res://src/presentation/foundry_lane.gd") # clear_of
const BOX := Vector2(64, 64)
const FLIGHT := 0.9 # seconds a bee, a rise or a waddle takes
const DRIFT := 1.3 # and the smoke
const HOME := 0.7 # and the Homing Ball's card
const SMOKE := Color(0.86, 0.90, 0.88)
const EARTH := Color("5a3d24")
var lab: Control
var director: Node
var growth: Node # NatureGrowth
var marks: Array = [] # the cues shown while a roll is aimed; a rolling ball's are the director's
var bees: Array = [] # {from: a point on the screen, to: spot, age}
var smoke: Array = [] # {spot, age}
var moves: Array = [] # {pin, from: its look's offset, kind "rise" or "walk", age}
var home := {} # {id, age}: the Homing Ball's card on its way back
var history: Array = [] # {id, event, details}: what this node cued before a roll
var _lane_id := 0
var _run: RefCounted
var _rolled := -1 # the last roll seen rolling (lab.history.size() as it began)
var _between := -1 # the last roll whose leave was shown
var _grown: Array = [] # the frame's pins already seen to grow back
var _frame := -1
var _goose: Array = [] # where the Goose Pins stood
var _roll := -1 # the roll these cursors read
var _held := 0
var _falls := 0
var _stuck: Array = []
var _waxed := false
var _returned: Array = []

func _ready() -> void:
	name = "NatureItems"
	process_priority = -1 # before nature_growth, which leaves off a coat still on its way
	for i in 3:
		var mark := preload("res://src/presentation/ability_glyph.gd").new()
		mark.size = BOX
		mark.hide()
		add_child(mark)
		marks.append(mark)

func _still() -> bool:
	return lab.settings.reduced_motion or lab.settings.reduced_flash

func _process(delta: float) -> void:
	_age(delta)
	queue_redraw()
	if lab.lane == null or lab.run == null: return
	if _run != lab.run: # another run, or one read back: what stands now is the baseline
		_run = lab.run
		_rolled = -1
		_frame = lab.frame_number
		_goose = _geese()
		_grown = _regrown()
		_returned = lab.equipment.returned.duplicate()
	if _lane_id != lab.lane.get_instance_id():
		_lane_id = lab.lane.get_instance_id()
		bees.clear()
		smoke.clear()
		moves.clear()
		growth.waiting.clear()
		_new_lane()
	if lab.state == "rolling" and lab.lane.tracker != null: _rolling()
	elif lab.state == "frame_done": _done()

func _age(delta: float) -> void:
	for list in [bees, smoke, moves]:
		for mark in list: mark.age += delta
	for bee in bees:
		if bee.age >= FLIGHT: growth.waiting.erase(bee.to)
	bees = bees.filter(func(b): return b.age < FLIGHT)
	smoke = smoke.filter(func(s): return s.age < DRIFT)
	for move in moves: _place(move)
	moves = moves.filter(func(m): return m.age < FLIGHT)
	if not home.is_empty():
		home.age += delta
		if home.age >= HOME: home = {}
	for mark in marks:
		mark.enabled = lab.motion.sound.enabled
		mark.visible = lab.state in ["aim", "holding"] and mark.style != null and mark.age <= mark.style.duration and not lab.settings_panel.visible

## A new lane: a roll is about to be aimed. What came between is shown once, and only when
## the roll before it was seen.
func _new_lane() -> void:
	if lab.frame_number != _frame:
		_frame = lab.frame_number
		_grown = []
		var were := _goose
		_goose = _geese()
		_waddle(were)
		var kept: Array = lab.frame_leave.get("kept", {}).keys().map(func(p): return int(p)).filter(func(p): return lab.lane.pins.has(p))
		if not kept.is_empty() and _rolled >= 0:
			kept.sort()
			_mark("charm.queen_bee", "kept", _head(kept[0]), {"count": kept.size(), "positions": kept, "caption": "%d KEPT" % kept.size()})
	if lab.roll_index == 2 and _rolled == lab.history.size() - 1 and _between != _rolled and not lab.frame_reports.is_empty():
		_between = _rolled
		_leave(lab.frame_reports[-1])
	var fresh := _regrown().filter(func(p): return p not in _grown and lab.lane.pins.has(p))
	_grown = _regrown()
	if _rolled >= 0:
		for spot in fresh: _rise(spot)

func _regrown() -> Array:
	return Array(lab.frame_leave.get("regrown", [])).map(func(p): return int(p))

## What roll 1 left: whose bees flew where, and which pins grew back by themselves.
func _leave(report: Dictionary) -> void:
	var fallen: Array = Array(report.roll_result.fallen_positions).map(func(p): return int(p))
	var up: Array = Array(report.knockdown_log.standing).map(func(p): return int(p))
	var honeyed: Array = lab.frame_leave.get("honey", {}).keys().map(func(p): return int(p)).filter(func(p): return p in up)
	honeyed.sort()
	var hives: Array = [] # the item of each
	if String(report.roll_result.ball_id) == "ball.hive": hives.append("ball.hive")
	for spot in fallen:
		if lab.run.rack[spot].item_id == "pin.honeycomb": hives.append("pin.honeycomb")
	if not honeyed.is_empty():
		for i in hives.size():
			var hive := _mark(hives[i], "honey", _head(honeyed[mini(i, honeyed.size() - 1)]), {"count": honeyed.size(), "positions": honeyed, "caption": "%d HONEYED" % honeyed.size()}, "%d" % i)
			if _still(): continue
			for spot in honeyed:
				bees.append({"from": hive, "to": spot, "age": -0.06 * bees.size()})
				growth.waiting[spot] = true
	var back := _regrown().filter(func(p): return p in fallen)
	var own := back.filter(func(p): return lab.run.rack[p].item_id == "pin.mushroom")
	if not own.is_empty(): _mark("pin.mushroom", "regrown", _head(own[0]), {"count": own.size(), "positions": own, "caption": "GROWS BACK"})
	var drawn: Array = Array(lab.frame_leave.get("drawn", [])).map(func(p): return int(p)) # Overgrowth's, a rule and no item
	var charm := back.filter(func(p): return p not in own and p not in drawn)
	if not charm.is_empty() and lab.run.charms.any(func(e): return e.item_id == "charm.wildwood"):
		_mark("charm.wildwood", "regrown", _head(charm[0]), {"count": charm.size(), "positions": charm, "caption": "GROWS BACK"})

func _geese() -> Array:
	return range(1, 11).filter(func(p): return lab.run.rack[p].item_id == "pin.goose")

## Each Goose Pin walks in from the spot it stood on, and the pin it passed goes back.
func _waddle(were: Array) -> void:
	if _still() or were.is_empty() or _rolled < 0: return
	for spot in _goose:
		var from: int = wrapi(spot - 1, 1, 11)
		if from not in were or not lab.lane.pins.has(spot): continue
		for step in [[spot, from]] + ([[from, spot]] if from not in _goose and lab.lane.pins.has(from) else []):
			var a := Lane.spot(step[1])
			var b := Lane.spot(step[0])
			moves.append({"pin": lab.lane.pins[step[0]], "from": Vector3(a.x - b.x, 0.0, b.y - a.y), "kind": "walk", "age": 0.0})
	for move in moves: _place(move)

func _rise(spot: int) -> void:
	if _still(): return
	moves.append({"pin": lab.lane.pins[spot], "spot": spot, "from": Vector3(0, -Lane.PIN_HEIGHT, 0), "kind": "rise", "age": 0.0})
	_place(moves[-1])

## A pin's look on its way, its body where it is: every visible part moves together, and
## each goes back to its own place at the end.
func _place(move: Dictionary) -> void:
	if not is_instance_valid(move.pin): return
	var t := clampf(move.age / FLIGHT, 0.0, 1.0)
	var off: Vector3 = move.from * (1.0 - ease(t, 0.45))
	if move.kind == "walk": off.y = 0.028 * absf(sin(t * PI * 4.0))
	for part in move.pin.get_children():
		if not part is Node3D or part is CollisionShape3D: continue
		if not part.has_meta("home"): part.set_meta("home", part.position)
		part.position = part.get_meta("home") + off
		if move.kind == "walk": part.rotation.z = 0.16 * sin(t * PI * 4.0)
		if t >= 1.0:
			part.position = part.get_meta("home")
			part.remove_meta("home")

func _rolling() -> void:
	var lane = lab.lane
	if _roll != lab.history.size():
		_roll = lab.history.size()
		_rolled = _roll
		_held = 0
		_falls = 0
		_waxed = false
		_stuck = [] if bool(lane.rules.get("honey_off", false)) else Array(lane.rules.get("sticky", [])).map(func(p): return int(p))
		_launch(lane)
	while _held < lane.held.size():
		var hold: Dictionary = lane.held[_held]
		_held += 1
		if hold.kind in ["thorns", "moss"]:
			_cue("ball_mod.moss_wrap", "through", Lane.world(hold.x, hold.f), {"caption": "THROUGH", "on": hold.kind})
	while _falls < lane.tracker.sequence.size():
		var spot: int = lane.tracker.sequence[_falls]
		_falls += 1
		var fall: Dictionary = lane.tracker.pins[spot]
		if fall.cause == "vine":
			_cue("consumable.tanglevine", "pulled", lane.pins[spot].global_position, {"caption": "PULLED", "source": int(fall.source), "toppled": spot})
		elif freed(fall, spot, _stuck) and not _waxed and _mod() == "ball_mod.beeswax":
			_waxed = true
			_cue("ball_mod.beeswax", "freed", lane.pins[spot].global_position, {"caption": "FREED", "toppled": spot})

## Whether a fall is one the wax can have made: a honeyed pin's, and not the vine's doing.
static func freed(fall: Dictionary, spot: int, stuck: Array) -> bool:
	return fall.cause != "vine" and spot in stuck

## The throw itself: the Acorn Ball's weight, and the Smoker over the pins honey held.
func _launch(lane) -> void:
	if String(lane.launch.ball_id) == "ball.acorn":
		_cue("ball.acorn", "weigh", lane.ball_position(), {"caption": FoundryGlyph.weight(lane.thrown_mass), "mass": lane.thrown_mass})
	if "consumable.smoker" in lab.frame_tactics.get(lab.roll_index, []):
		var spots: Array = Array(lane.rules.get("sticky", [])).map(func(p): return int(p)).filter(func(p): return lane.pins.has(p))
		spots.sort()
		for spot in spots: smoke.append({"spot": spot, "age": 0.0})
		_cue("consumable.smoker", "smoked", lane.pins[spots[0]].global_position if not spots.is_empty() else lane.ball_position(), {"caption": "%d FREE" % spots.size(), "positions": spots})

## This roll's ball modification, "" when a rule stops it (Rust).
func _mod() -> String:
	var id := String(lab.frame_mods.get(lab.roll_index, ""))
	return id if not id.is_empty() and preload("res://src/rules/rival_rules.gd").mod_plays(lab.active_rules(), lab.run.item(id)) else ""

## The frame is over and explained: a Homing Ball whose strike brought it back.
func _done() -> void:
	var now: Array = lab.equipment.returned
	if now == _returned: return
	var fresh := now.filter(func(uid): return uid not in _returned)
	_returned = now.duplicate()
	if fresh.is_empty() or _rolled < 0: return
	var id: String = lab.run.cards.get(fresh[0], {}).get("item_id", "")
	if id != "ball.homing": return
	director.cue(id, "returned", false, {"caption": "BACK IN HAND", "card": fresh[0]})
	if not _still(): home = {"id": id, "age": 0.0}

## A cue while the ball rolls, beside its mark and clear of the others.
func _cue(id: String, event: String, at: Vector3, details: Dictionary) -> void:
	details["roll"] = _roll
	var shown: Array = director.world_glyphs.filter(func(m): return m.style != null and m.age <= m.style.duration)
	director._world_cue(id, event, _clear(at, shown), details)

## A cue before the ball is thrown, on this node's own marks. Returns where it shows (with
## no mark free, where it points).
func _mark(id: String, event: String, at: Vector3, details: Dictionary, apart: String = "") -> Vector2:
	var recipe := Assets.slot(id, "activation")
	if recipe == null: return lab.screen_point(at)
	details["roll"] = lab.history.size()
	var before: int = lab.motion.sound.played
	lab.motion.sound.cue(id + ":" + apart if not apart.is_empty() else id, Assets.slot(id, "sound"), 3)
	history.append({"id": id, "event": event, "details": details, "audio_played": lab.motion.sound.played > before})
	if history.size() > 128: history.pop_front()
	var shown: Array = marks.filter(func(m): return m.style != null and m.age <= m.style.duration)
	if shown.size() == marks.size(): return lab.screen_point(at)
	var mark: Control = marks.filter(func(m): return m not in shown)[0]
	mark.position = _clear(at, shown) - BOX / 2
	mark.show_cue(recipe, _still(), Assets.slot(id, "icon"), details)
	mark.show()
	return mark.position + BOX / 2

func _clear(at: Vector3, shown: Array) -> Vector2:
	var top: float = lab.regions.top_bar.end.y + 4.0
	return FoundryLane.clear_of(lab.screen_point(at), shown.map(func(m): return Rect2(m.position, BOX)), Rect2(0, top, lab.size.x, lab.size.y - top))

func _head(spot: int) -> Vector3:
	var at := Lane.spot(spot)
	return Lane.world(at.x, at.y, Lane.PIN_HEIGHT * 0.6)

func _draw() -> void:
	if lab.lane == null or lab.run == null or not lab.motion.sound.enabled or lab.settings_panel.visible: return
	if lab.state in ["aim", "holding", "rolling", "tactic"]:
		for move in moves:
			if move.kind == "rise": _earth(move)
		for bee in bees:
			if bee.age < 0.0: continue
			var t: float = smoothstep(0.0, 1.0, bee.age / FLIGHT)
			var spot: Vector2 = Lane.spot(bee.to)
			var at: Vector2 = bee.from.lerp(lab.screen_point(Lane.world(spot.x, spot.y, Lane.PIN_HEIGHT * 0.8)), t)
			# A bee weaves, and grows small as it nears its pin.
			at += Vector2(sin(t * 11.0 + bee.to * 1.7), 0.6 * cos(t * 17.0 + bee.to)) * 13.0 * sin(t * PI)
			Glyph.bee(self, at, Glyph.HONEY, lerpf(1.7, 1.0, t))
		for puff in smoke: _puff(puff)
	if not home.is_empty() and lab.state == "frame_done":
		var art := Assets.slot(home.id, "icon") as Texture2D
		var from: Vector2 = lab.score_panel.get_global_rect().get_center()
		var to: Vector2 = lab.card_hand.get_global_rect().get_center()
		var t: float = ease(home.age / HOME, 0.6)
		var at: Vector2 = to_local(from.lerp(to, t) + Vector2(80.0 * sin(t * PI), 0))
		if art != null: draw_texture_rect(art, Rect2(at - Vector2(26, 26), Vector2(52, 52)), false, Color(1, 1, 1, clampf(3.0 - 3.0 * t, 0.0, 1.0)))

## Screen pixels in a pin's height, at a place on the deck.
func _scale(at: Vector2) -> float:
	return absf(lab.screen_point(Lane.world(at.x, at.y, 0.0)).y - lab.screen_point(Lane.world(at.x, at.y, Lane.PIN_HEIGHT)).y)

## A few crumbs of turned earth round a rising pin's foot.
func _earth(move: Dictionary) -> void:
	var at: Vector2 = Lane.spot(int(move.spot))
	var tall := _scale(at)
	var foot: Vector2 = lab.screen_point(Lane.world(at.x, at.y, 0.0))
	var t := clampf(move.age / FLIGHT, 0.0, 1.0)
	for j in 7:
		var way := -1.0 + 2.0 * j / 6.0
		var hop := sin(minf(t * 1.6, 1.0) * PI) * (0.16 + 0.06 * (j % 3))
		draw_circle(foot + Vector2(way * (0.14 + 0.12 * t), -hop) * tall, maxf(tall * 0.03, 1.2), Color(EARTH.lightened(0.12 * (j % 3)), 1.0 - t * t))

## The Smoker's drift over a honeyed pin: three soft puffs.
func _puff(puff: Dictionary) -> void:
	var at: Vector2 = Lane.spot(int(puff.spot))
	var tall := _scale(at)
	var head: Vector2 = lab.screen_point(Lane.world(at.x, at.y, Lane.PIN_HEIGHT * 0.75))
	var t: float = 0.45 if _still() else puff.age / DRIFT
	for j in 3:
		var along := t + j * 0.16
		draw_circle(head + Vector2(sin(along * 5.0 + puff.spot) * 0.14, 0.1 - along * 0.7) * tall, tall * (0.10 + 0.10 * along), Color(SMOKE, 0.5 * clampf(1.4 - along * 1.2, 0.0, 1.0)))
