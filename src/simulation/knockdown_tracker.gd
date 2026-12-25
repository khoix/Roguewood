extends RefCounted
## Pure per-tick knockdown bookkeeping for one roll. No scene or physics access:
## the lane world feeds observations; identical observations give identical reports.
## A pin is credited once, at the first tick it exceeds the fall tilt or leaves the
## deck, and is never resurrected. Attribution is the first disturbing contact, and
## its tick is kept (`struck`): the order the pins were hit, which a fall's tilt can
## reverse (a head pin driven back tips past 45° after the 3-pin beside it).
## Gutter rule (USBC illegal pinfall): a ball that leaves the lane before touching
## any pin is a gutter ball; pins it disturbs are voided and respotted, not credited.
## ASTRA-GUTTER: a ball has left the lane only once the whole ball is past the edge,
## its centre beyond `gutter_edge + ball_radius` (equal still touches the line), so a
## ball riding the lip that meets a corner pin first keeps its pinfall. Narrow Lane's
## edge, inside the lane, still rules on the ball's centre.
## W20-6 (E18-C43): blasts. A standing pin a blast moves before anything else disturbed
## it is the blast's (cause "blast", from the pin at the blast's centre or 0 for a point
## beside the gutter, depth 1), and every pin it topples in turn keeps the blast's index
## (`blast`, its lineage). A gutter ball's pinfall is voided except what a blast felled.
## A split ball (the Splitter Ball): both halves are the roll's ball; the roll is a gutter
## ball only when both leave the lane before either touches a pin.
## W21-2 (E18-C48): vines. Two tied pins fall as one: as either falls, whatever felled it,
## the other falls on the same tick (cause and reason "vine", from the first), keeping a
## blast's lineage. A pin that something had already set moving keeps that cause. A tie
## holds for one fall, and snaps when both go together.
const Lane = preload("res://src/simulation/lane_spec.gd")

const TICKS_PER_SECOND := 120
const FALL_TILT_DEG := 45.0
const LEAN_TILT_DEG := 12.0 # at rest beyond this a pin cannot stand unsupported
const OFF_DECK_DROP := 0.03
const QUIET_LINEAR := 0.03
const QUIET_ANGULAR := 0.35
const SETTLE_TICKS := 30
const BALL_STALL_TICKS := 60
const PIN_ACTION_TICKS := 540 # 4.5 s after first pin contact
const MAX_TICKS := 1440 # 12 s after release

var tick := 0
var pins: Dictionary = {}
var positions: Array[int] = []
var sequence: Array[int] = []
var gutter := false
var voided: Array[int] = []
var ball_touched_pins := false
var ball_done := false
var target_crossed := false
var target_offset_m := 0.0
var first_contact_tick := -1
var finished := false
var settle := ""
var _quiet := 0
var _stalled := 0
var _last_ball: Variant = null

## gutter_edge: the lane's edge for the gutter rule (Narrow Lane, E17-L02, moves it two
## boards in). A ball that has touched no pin is a gutter ball once its centre is more
## than ball_radius (the ball's collision radius) beyond the real edge, or beyond
## Narrow Lane's edge at all.
var gutter_edge := Lane.LANE_HALF_WIDTH
var ball_radius := Lane.BALL_RADIUS
## E18-C14 (`physics.gutter_rebound`, Bumper Guard): how many times this roll a ball
## whose centre reaches the gutter edge before touching a pin rebounds instead of going
## on to be a gutter ball (the bumper stands at the edge, not at the scoring line). The tracker only decides and records it; the lane world turns the
## ball (take_rebound). For REBOUND_GRACE ticks afterwards the ball may still be
## over the edge on its way back; if it is still out after that, it is a gutter ball.
const REBOUND_GRACE := 24
var rebounds_left := 0
var rebounded := false
## E18-C17: the ball was left of the centre board where it crossed 34 ft (the line
## where Two-Tone's left oil ends), on any lane.
var left_side := false
var _side_read := false
var _rebound_side := 0.0
var _grace := 0
## W20-6: the pin the ball touched first (0 until it touches one; the lowest spot when it
## meets two in one tick), whether the ball has split, and each half's leaving the lane.
var first_ball_pin := 0
var split := false
## W21-2: the ties still holding ([[spot, spot]]), and what they pulled since the lane last
## looked ([[pin pulled, pin that fell]]).
var vines: Array = []
var pulled: Array = []
var _out := [false, false]
var _done := [false, false]
var _stalls := [0, 0]

func _init(standing_positions: Array, edge: float = Lane.LANE_HALF_WIDTH, rebounds: int = 0, radius: float = Lane.BALL_RADIUS) -> void:
	gutter_edge = edge
	rebounds_left = rebounds
	ball_radius = radius
	for position in standing_positions:
		positions.append(int(position))
	positions.sort()
	for position in positions:
		pins[position] = {"cause": "", "source": 0, "depth": 0, "fallen": false, "reason": "", "tick": -1, "tilt": 0.0, "struck": -1, "blast": 0}

## observation = {"ball": {x, y, f, speed}, "pins": {position: {tilt, x, y, f, linear, angular, contacts}}}
## contacts lists "ball", other rack positions (int) or "static". Returns true once finished.
func step(observation: Dictionary) -> bool:
	if finished:
		return true
	tick += 1
	for position in positions:
		if "ball" in observation.pins[position].contacts:
			if not ball_touched_pins:
				first_ball_pin = position
			ball_touched_pins = true
	if split:
		_track_half(0, observation.ball)
		_track_half(1, observation.second)
		ball_done = _done[0] and _done[1]
	else:
		_track_ball(observation.ball)
	var disturbed := {}
	for position in positions:
		if pins[position].depth > 0:
			disturbed[position] = pins[position].depth
	var quiet := true
	for position in positions:
		var pin: Dictionary = pins[position]
		var seen: Dictionary = observation.pins[position]
		pin.tilt = float(seen.tilt)
		if pin.depth == 0:
			_attribute(pin, seen.contacts, disturbed)
		if not pin.fallen:
			if _off_deck(seen):
				_fall(position, "off_deck")
			elif pin.tilt > FALL_TILT_DEG:
				_fall(position, "tilt")
		if pin.reason != "off_deck" and (seen.linear > QUIET_LINEAR or seen.angular > QUIET_ANGULAR):
			quiet = false
	if not vines.is_empty():
		_pull(observation.pins)
	_quiet = _quiet + 1 if quiet and ball_done else 0
	if _quiet >= SETTLE_TICKS:
		_finish("settled")
	elif tick >= MAX_TICKS or (first_contact_tick >= 0 and tick - first_contact_tick >= PIN_ACTION_TICKS):
		_finish("timeout")
	return finished

func _track_ball(ball: Dictionary) -> void:
	var x := float(ball.x)
	var f := float(ball.f)
	_grace = maxi(_grace - 1, 0)
	if not ball_touched_pins and not gutter and f > 0.0 and f < Lane.PIT_F and _grace == 0:
		if rebounds_left > 0 and absf(x) > gutter_edge:
			rebounds_left -= 1
			rebounded = true
			_rebound_side = signf(x)
			_grace = REBOUND_GRACE
		elif _past_line(x):
			gutter = true
	if _last_ball != null and not _side_read and _last_ball.f < Lane.TWO_TONE_LEFT_END_F and f >= Lane.TWO_TONE_LEFT_END_F:
		_side_read = true
		left_side = lerpf(_last_ball.x, x, (Lane.TWO_TONE_LEFT_END_F - _last_ball.f) / (f - _last_ball.f)) < 0.0 and not gutter
	if _last_ball != null and not target_crossed and _last_ball.f < Lane.TARGET_PLANE_F and f >= Lane.TARGET_PLANE_F:
		var t: float = (Lane.TARGET_PLANE_F - _last_ball.f) / (f - _last_ball.f)
		target_crossed = true
		target_offset_m = lerpf(_last_ball.x, x, t)
	_last_ball = {"x": x, "f": f}
	_stalled = _stalled + 1 if float(ball.speed) < 0.05 else 0
	if f > Lane.PIT_F + Lane.BALL_RADIUS or float(ball.y) < -0.15 or _stalled >= BALL_STALL_TICKS:
		ball_done = true

## W20-6: after the split, each half (0: the ball, 1: the second half). A half that leaves
## the lane before either touches a pin is out (the ball may still rebound once); when both
## are, the roll is a gutter ball. The target and left-side lines stay the first half's.
func _track_half(half: int, ball: Dictionary) -> void:
	var x := float(ball.x)
	var f := float(ball.f)
	if half == 0:
		_grace = maxi(_grace - 1, 0)
	if not ball_touched_pins and not gutter and not _out[half] and f > 0.0 and f < Lane.PIT_F and (half == 1 or _grace == 0):
		if half == 0 and rebounds_left > 0 and absf(x) > gutter_edge:
			rebounds_left -= 1
			rebounded = true
			_rebound_side = signf(x)
			_grace = REBOUND_GRACE
		elif _past_line(x):
			_out[half] = true
			gutter = _out[0] and _out[1]
	if half == 0:
		if _last_ball != null and not target_crossed and _last_ball.f < Lane.TARGET_PLANE_F and f >= Lane.TARGET_PLANE_F:
			target_crossed = true
			target_offset_m = lerpf(_last_ball.x, x, (Lane.TARGET_PLANE_F - _last_ball.f) / (f - _last_ball.f))
		if _last_ball != null and not _side_read and _last_ball.f < Lane.TWO_TONE_LEFT_END_F and f >= Lane.TWO_TONE_LEFT_END_F:
			_side_read = true
			left_side = lerpf(_last_ball.x, x, (Lane.TWO_TONE_LEFT_END_F - _last_ball.f) / (f - _last_ball.f)) < 0.0 and not gutter
		_last_ball = {"x": x, "f": f}
	_stalls[half] = _stalls[half] + 1 if float(ball.speed) < 0.05 else 0
	if f > Lane.PIT_F + Lane.BALL_RADIUS or float(ball.y) < -0.15 or _stalls[half] >= BALL_STALL_TICKS:
		_done[half] = true

## ASTRA-GUTTER: at the lane's real edge, the whole ball (or half: each is the thrown
## ball's size) is past it; exactly on the line still touches it. Narrow Lane's edge is a
## line on the wood, not a channel, so there the centre crossing it is out, as before.
func _past_line(x: float) -> bool:
	return absf(x) > (gutter_edge + ball_radius if gutter_edge >= Lane.LANE_HALF_WIDTH else gutter_edge)

## W20-6: the ball split in two (LaneWorld, at its line). Before it, the ball was on the lane.
func split_ball() -> void:
	split = true
	_stalls[0] = _stalled

## W20-6: a blast (its 1-based index this roll) moved these standing pins away from its
## centre: a pin nothing has disturbed yet is the blast's. `source` is the pin at the
## centre (0: a point beside the gutter). The pins' fall clock starts if it had not.
func blast(index: int, source: int, moved: Array) -> void:
	for position in moved:
		var pin: Dictionary = pins[int(position)]
		if pin.depth > 0 or pin.fallen:
			continue
		pin.cause = "blast"
		pin.source = source
		pin.depth = 1
		pin.struck = tick
		pin.blast = index
	if first_contact_tick < 0:
		first_contact_tick = tick

## The side (-1 or 1) the ball must be turned back from, once per rebound; 0 otherwise.
func take_rebound() -> float:
	var side := _rebound_side
	_rebound_side = 0.0
	return side

func _attribute(pin: Dictionary, contacts: Array, disturbed: Dictionary) -> void:
	if "ball" in contacts:
		pin.cause = "ball"
		pin.depth = 1
		pin.struck = tick
	else:
		var best := 0
		for other in contacts:
			if typeof(other) == TYPE_INT and disturbed.has(other):
				if best == 0 or disturbed[other] < disturbed[best] or (disturbed[other] == disturbed[best] and other < best):
					best = other
		if best == 0:
			return
		pin.cause = "pin"
		pin.source = best
		pin.depth = disturbed[best] + 1
		pin.struck = tick
		pin.blast = int(pins[best].blast) # W20-6: a blast's lineage
	if first_contact_tick < 0:
		first_contact_tick = tick

func _off_deck(seen: Dictionary) -> bool:
	return float(seen.y) < -OFF_DECK_DROP or absf(float(seen.x)) > Lane.LANE_HALF_WIDTH + 0.01 or float(seen.f) > Lane.PIT_F

func _fall(position: int, reason: String) -> void:
	var pin: Dictionary = pins[position]
	pin.fallen = true
	pin.reason = reason
	pin.tick = tick
	if pin.cause.is_empty():
		pin.cause = "environment"
	sequence.append(position)

## W21-2: every tie with one pin down pulls the other (a pulled pin can pull in its turn).
func _pull(seen: Dictionary = {}) -> void:
	var again := true
	while again:
		again = false
		for pair in vines.duplicate():
			var a := int(pair[0])
			var b := int(pair[1])
			if not pins[a].fallen and not pins[b].fallen:
				continue
			vines.erase(pair) # it holds for one fall
			if pins[a].fallen and pins[b].fallen:
				continue
			var from: Dictionary = pins[a] if pins[a].fallen else pins[b]
			var to: Dictionary = pins[b] if pins[a].fallen else pins[a]
			var spot := b if pins[a].fallen else a
			var moving: bool = seen.has(spot) and (seen[spot].linear > QUIET_LINEAR or seen[spot].angular > QUIET_ANGULAR)
			if to.depth == 0 or not moving:
				to.cause = "vine"
				to.source = a if spot == b else b
				to.depth = int(from.depth) + 1
				to.blast = int(from.blast)
				if to.struck < 0:
					to.struck = tick
			_fall(spot, "vine")
			pulled.append([spot, a if spot == b else b])
			again = true

func _finish(kind: String) -> void:
	for position in positions:
		if not pins[position].fallen and pins[position].tilt > LEAN_TILT_DEG:
			_fall(position, "lean")
	if not vines.is_empty():
		_pull()
	if gutter:
		# W20-6: what a blast felled still counts (the Shrapnel Coat's burst).
		var kept: Array[int] = []
		for position in sequence:
			if int(pins[position].blast) > 0:
				kept.append(position)
			else:
				voided.append(position)
		voided.sort()
		sequence = kept
		for position in positions:
			if int(pins[position].blast) == 0:
				pins[position].fallen = false
	settle = kind
	finished = true

func standing() -> Array[int]:
	var result: Array[int] = []
	for position in positions:
		if not pins[position].fallen:
			result.append(position)
	return result

func knockdowns() -> Array:
	var result: Array = []
	for index in sequence.size():
		var pin: Dictionary = pins[sequence[index]]
		var entry := {"position": sequence[index], "sequence": index + 1, "tick": pin.tick, "cause": pin.cause,
			"source_position": pin.source, "chain_depth": pin.depth, "reason": pin.reason}
		if pin.struck >= 0: entry["struck"] = pin.struck # first contact (not for an uncaused fall)
		if int(pin.blast) > 0: entry["blast"] = int(pin.blast) # W20-6: the blast it fell to
		result.append(entry)
	return result

func target_offset() -> float:
	return target_offset_m / Lane.LANE_HALF_WIDTH
