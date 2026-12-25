extends RefCounted
## Physical lane units for the throw lab (E04, hook E05). Meters, kilograms, seconds.
## World axes: +x is the bowler's right, +y up, forward distance f runs along -z
## from the foul line (f = 0). Contract coordinates normalize x by LANE_HALF_WIDTH.
## Dimensions follow regulation ten-pin geometry; masses/materials are lab values.

const LANE_HALF_WIDTH := 0.52705 # 41.5 in lane
const APPROACH_LENGTH := 4.572
const HEAD_PIN_F := 18.288 # foul line to head pin center
const PIN_SPACING := 0.3048
const ROW_SPACING := 0.263965 # PIN_SPACING * cos(30 deg)
const PIT_F := 19.1564 # foul line to pit edge
const PIT_DEPTH := 0.35
const PIT_LENGTH := 0.9
const GUTTER_WIDTH := 0.235
const GUTTER_DEPTH := 0.0476
const KICKBACK_START_F := 17.6
const KICKBACK_HEIGHT := 0.75
const KICKBACK_SETBACK := 0.03
const SURFACE_FRICTION := 0.4 # lane side; the ball's friction (min-combined) sets the oil pattern
const PIN_BOUNCE := 0.25 # pin-pin restitution 0.5 under sum combine
const PIN_LINEAR_DAMP := 0.6
const PIN_ANGULAR_DAMP := 1.5
const BALL_BOUNCE := 0.4 # ball-pin restitution 0.65

## E05 oil pattern, applied as the ball's friction by forward distance. Jolt
## combines friction by minimum, so the ball's value is the lane contact value.
## The deck zone keeps E04's ball-pin/deck friction.
const OIL_END_F := 12.192 # 40 ft house pattern
const OIL_FRICTION := 0.002
const BACKEND_FRICTION := 0.2
const DECK_ZONE_F := HEAD_PIN_F - 1.0
const BALL_PIN_FRICTION := 0.12
## Positive spin is clockwise as the bowler sees it and hooks right (+x). It is
## side rotation about the travel axis on top of a true forward roll, so friction
## acts sideways only: little in the oil, strongly in the backend. Slower balls
## spend longer in the backend and hook more.
const MAX_SIDE_SPIN := 15.0 # rad/s at |spin| = 1 for the House ball
const CURVE_SPIN_THRESHOLD := 0.25 # |spin| at or above this is a curved shot

## Ball ids the lane can simulate. Lab fixture balls (E07) differ only in scoring
## effects and share the House physics; real special-ball physics is E17/E18.
const SIMULATED_BALLS := ["ball.house", "ball.lab_value", "ball.lab_mult", "ball.lab_coin"]

const BALL_RADIUS := 0.108
const BALL_MASS := 6.35 # 14 lb House ball
const BALL_START_F := 0.25
const MIN_BALL_SPEED := 4.5
const MAX_BALL_SPEED := 9.0

const PIN_HEIGHT := 0.381
const PIN_MASS := 1.55
const PIN_CENTER_OF_MASS_Y := 0.145
const PIN_BELLY_RADIUS := 0.06053
## Regulation profile, [height, radius] from base to crown.
const PIN_PROFILE := [
	[0.0, 0.02579], [0.01905, 0.03592], [0.05715, 0.04961], [0.08573, 0.05728],
	[0.11430, 0.06053], [0.14923, 0.05795], [0.18415, 0.04703], [0.21908, 0.03139],
	[0.23813, 0.02282], [0.25400, 0.02375], [0.27623, 0.02659], [0.29845, 0.03056],
	[0.34290, 0.03235], [0.36195, 0.02837], [0.37465, 0.01800], [0.38100, 0.00500],
]
const PIN_NECK_INDEX := 8

## Ring center plane: where a pocket ball first meets the head pin.
const TARGET_PLANE_F := HEAD_PIN_F - PIN_BELLY_RADIUS - BALL_RADIUS
## Provisional E04 target: right-hand 1-3 pocket with a fixed ring. E05 owns the
## contracting ring, target movement and grade tuning.
const DEFAULT_TARGET_X := 0.11
const DEFAULT_RING_RADIUS := 0.25
const PERFECT_RING := 0.08
const SWEET_RING := 0.16

const MAX_START_X := (LANE_HALF_WIDTH - BALL_RADIUS) / LANE_HALF_WIDTH

## Rack spots by stable position: 1 head pin, 7 left corner, 10 right corner.
static func spot(position: int) -> Vector2:
	var rows := [[1], [2, 3], [4, 5, 6], [7, 8, 9, 10]]
	for row in rows.size():
		var index: int = rows[row].find(position)
		if index >= 0:
			var x: float = (index - (rows[row].size() - 1) * 0.5) * PIN_SPACING
			return Vector2(x, HEAD_PIN_F + row * ROW_SPACING)
	push_error("Unknown rack position %d" % position)
	return Vector2.ZERO

static func world(x: float, f: float, y: float = 0.0) -> Vector3:
	return Vector3(x, y, -f)

static func lane_point(point: Vector3) -> Vector2:
	return Vector2(point.x, -point.z)

static func fresh_rack() -> Dictionary:
	var standing: Array = []
	for position in range(1, 11):
		var at := spot(position)
		standing.append({"position": position, "x": at.x, "f": at.y})
	return {"schema_version": 1, "standing": standing}

static func ball_speed(power: float) -> float:
	return lerpf(MIN_BALL_SPEED, MAX_BALL_SPEED, clampf(power, 0.0, 1.0))

## Simulation measures the crossing; rules award the grade once per frame.
## zone_scale < 1 (Strobe, E17-L02) narrows the perfect and sweet bands of the
## contracting ring by that factor, measured from its smallest radius (ZONE_FLOOR,
## TargetRing.RING_MIN), so both stay reachable; clean and miss are unchanged.
static func grade_accuracy(crossed: bool, offset: float, ring_radius: float, zone_scale: float = 1.0) -> String:
	if not crossed or absf(offset) > ring_radius:
		return "miss"
	if ring_radius <= perfect_ring(zone_scale):
		return "perfect"
	if ring_radius <= sweet_ring(zone_scale):
		return "sweet"
	return "clean"

const ZONE_FLOOR := 0.06

static func perfect_ring(zone_scale: float = 1.0) -> float:
	return PERFECT_RING if zone_scale == 1.0 else ZONE_FLOOR + (PERFECT_RING - ZONE_FLOOR) * zone_scale

static func sweet_ring(zone_scale: float = 1.0) -> float:
	return SWEET_RING if zone_scale == 1.0 else perfect_ring(zone_scale) + (SWEET_RING - PERFECT_RING) * zone_scale

## Lane conditions that raise the backend's friction: the campaign fixture id and the
## catalogue lane condition (E18-C05) are the same condition.
const DRY_BACKEND := ["lane.dry", "lane_condition.dry_backend"]
const DRY_BACKEND_FRICTION := 0.3
## Neon lane conditions (E17-L02) move where the oil ends. Long Oil runs it to 47 ft
## everywhere; Two-Tone ends it at 34 ft on the bowler's left of the centre board
## (x < 0) and keeps 40 ft on the right. The backend's friction is unchanged.
const LONG_OIL := "lane_condition.long_oil"
const TWO_TONE := "lane_condition.two_tone"
const LONG_OIL_END_F := 14.3256 # 47 ft
const TWO_TONE_LEFT_END_F := 10.3632 # 34 ft

## Where the oil ends for a lane condition and the ball's side of the lane.
static func oil_end(condition: String = "lane.house", x: float = 0.0) -> float:
	if condition == LONG_OIL:
		return LONG_OIL_END_F
	if condition == TWO_TONE and x < 0.0:
		return TWO_TONE_LEFT_END_F
	return OIL_END_F

## Salvage lane conditions (E18-C20) push on the ball instead of moving the oil.
## Grit drags it on the front 30 ft: a force against its travel of GRIT_DRAG newtons
## per m/s, so it loses about GRIT_DRAG / mass m/s of speed for every metre of grit
## (the House ball about 1.4 m/s across the grit, a heavier ball less). Warped Boards
## pushes it toward the right gutter between 20 and 40 ft at WARP_DRIFT m/s², whatever
## its mass. The oil, its friction and the hook are unchanged, so House Oil is exact.
const GRIT := "lane_condition.grit"
const WARPED_BOARDS := "lane_condition.warped_boards"
const GRIT_END_F := 9.144 # 30 ft
const GRIT_DRAG := 1.0 # N per m/s
const WARP_START_F := 6.096 # 20 ft
const WARP_END_F := 12.192 # 40 ft
const WARP_DRIFT := 0.12 # m/s² toward +x (the bowler's right)

## Royal lane conditions (E18-C29). Brass Inlay is a polished strip down the centre five
## boards (boards 18 to 22, |x| up to 2.5 boards) from the foul line to 40 ft. On it the
## ball has no friction, so it keeps its speed and cannot hook, and the brass wipes its
## side spin away (INLAY_SPIN_DRAIN per second): a ball that rolls onto the strip runs
## straight from there, even past its end. Off the strip it is House Oil.
## The Crowned Lane is higher along its centre from 15 to 45 ft: a ball off the centre
## line is pushed away from it, toward the nearer gutter, at CROWN_GAIN m/s² for every
## metre it is out (so the push grows with the distance, and the centre runs true),
## whatever its mass. The oil and the hook are unchanged on both.
const INLAY := "lane_condition.inlay"
const CROWNED := "lane_condition.crowned"
const INLAY_HALF_WIDTH := LANE_HALF_WIDTH * 2.0 / 39.0 * 2.5 # five boards across
const INLAY_END_F := 12.192 # 40 ft
const INLAY_FRICTION := 0.0
const INLAY_SPIN_DRAIN := 6.0 # per second: about 5% of the side spin is left after half a second
const CROWN_START_F := 4.572 # 15 ft
const CROWN_END_F := 13.716 # 45 ft
const CROWN_GAIN := 0.6 # m/s² per metre off the centre line

## Spectral lane conditions (E18-C34, owner 2026-12-11). The Mirror Line is a silvered
## line across the lane at MIRROR_F: when the ball crosses it, its side spin (the spin
## about its line of travel) reverses, keeping its size, once a roll; a hook that has
## begun bends back the other way, and a straight ball runs on unchanged. It sits past
## the oil (40 ft), where a hook has started: on the oil there is almost no hook, so a
## line there would only mirror the whole hook rather than bend it back.
## The Ghost Line remembers the match's previous roll: from 20 to 45 ft the ball is
## pulled sideways toward that roll's line at the same distance, at GHOST_GAIN m/s² per
## metre apart, damped toward that line's own sideways speed (GHOST_DAMP per second) so
## it settles onto the line rather than swinging past it, capped at GHOST_MAX m/s²,
## whatever its mass. The previous line is the
## ball's lateral offset sampled every GHOST_STEP from GHOST_START_F (ghost_samples());
## the match's first roll has none and plays as House Oil. The oil and hook are
## unchanged on both.
const MIRROR := "lane_condition.mirror"
const GHOST_LINE := "lane_condition.ghost_line"
const MIRROR_F := 12.8016 # 42 ft: 2 ft past the oil (measured, E18-C34)
const GHOST_START_F := 6.096 # 20 ft
const GHOST_END_F := 13.716 # 45 ft
const GHOST_STEP := 0.3048 # one sample a foot: 26 from 20 to 45 ft
const GHOST_GAIN := 2.0 # m/s² per metre between the ball and the previous line
const GHOST_DAMP := 2.8 # per second, toward the previous line's sideways speed (about critical)
const GHOST_MAX := 0.2 # m/s²

## How many samples a Ghost Line path holds.
static func ghost_samples() -> int:
	return int(round((GHOST_END_F - GHOST_START_F) / GHOST_STEP)) + 1

## The previous roll's lateral offset at forward distance f, from its sampled path
## (NAN outside the Ghost Line's zone or past the path's end).
static func ghost_target(path: Array, f: float) -> float:
	if path.is_empty() or f < GHOST_START_F or f >= GHOST_END_F:
		return NAN
	var at := (f - GHOST_START_F) / GHOST_STEP
	var i := int(floor(at))
	if i + 1 >= path.size():
		return float(path[-1]) if i < path.size() else NAN
	return lerpf(float(path[i]), float(path[i + 1]), at - i)

## The Ghost Line's pull on a ball at (f, x), moving at `velocity` (m/s, world axes),
## of the given mass toward `path` (zero on another lane, off the lane's surface,
## outside the zone or with no path).
static func ghost_force(condition: String, path: Array, f: float, x: float, velocity: Vector3, mass: float) -> Vector3:
	if condition != GHOST_LINE or absf(x) > LANE_HALF_WIDTH:
		return Vector3.ZERO
	var target := ghost_target(path, f)
	if is_nan(target):
		return Vector3.ZERO
	var ahead := ghost_target(path, f + 0.05)
	var slope := 0.0 if is_nan(ahead) else (ahead - target) / 0.05
	var drift := slope * -velocity.z - velocity.x # the line's sideways speed less the ball's
	return Vector3(clampf(GHOST_GAIN * (target - x) + GHOST_DAMP * drift, -GHOST_MAX, GHOST_MAX) * mass, 0.0, 0.0)

## Foundry lane conditions (E18-C41, owner 2026-12-17, D3: both change a straight throw).
## The Rolling Mill is rolled steel from 15 to 45 ft with a shallow groove every four
## boards, laid so the right-hand pocket (DEFAULT_TARGET_X, normalized: 0.058 m) lies
## halfway between two, and so, very nearly, the left-hand one: one groove runs within
## a few millimetres of the centre board, the head-on line. A ball whose side spin is under the curve
## threshold (rides_grooves()) is pulled sideways toward the nearest groove's centre at
## MILL_GAIN m/s² per metre, damped against its sideways speed (MILL_DAMP per second) so
## it settles into the groove and leaves the steel running along it, capped at MILL_MAX,
## whatever its mass. A ball with more spin hops the grooves and plays as House Oil.
## The Slag Heap lays SLAG_COUNT lumps of cooled slag between 20 and 40 ft, anew each
## match (slag_lumps(), from the attempt's seed and the match, so a saved attempt meets
## the same lumps): one on the straight line from the centre of the foul line to each
## pocket (right and left, at different distances), one anywhere. A ball whose centre
## crosses a lump's distance within SLAG_RADIUS of it is knocked sideways, away from the
## lump's centre, by one impulse of SLAG_IMPULSE N·s: a heavier ball is moved less (the
## House ball SLAG_IMPULSE / 6.35 m/s). Once per lump per roll. The oil and hook are
## unchanged on both.
const ROLLING_MILL := "lane_condition.rolling_mill"
const SLAG_HEAP := "lane_condition.slag_heap"
const MILL_START_F := 4.572 # 15 ft
const MILL_END_F := 13.716 # 45 ft
const GROOVE_SPACING := LANE_HALF_WIDTH * 2.0 / 39.0 * 4.0 # four boards, about 0.108 m
const GROOVE_OFFSET := DEFAULT_TARGET_X * LANE_HALF_WIDTH - GROOVE_SPACING * 0.5 # the pocket (0.058 m) lies between two grooves
const MILL_GAIN := 24.0 # m/s² per metre between the ball and the groove's centre
const MILL_DAMP := 9.0 # per second, against the ball's sideways speed (about critical)
const MILL_MAX := 1.2 # m/s²
const SLAG_START_F := 6.096 # 20 ft
const SLAG_END_F := 12.192 # 40 ft
const SLAG_COUNT := 3
const SLAG_RADIUS := 0.07 # m: a ball whose centre passes this close rolls over the lump
const SLAG_IMPULSE := 0.5 # N·s sideways, away from the lump's centre

## Nature lane conditions (E18-C49, owner 2026-12-24: Thorns and Wind fight straight
## throws, Moss a repeated line).
## Thorns grow in THORN_COUNT clumps scattered between 8 and 45 ft, anew each match
## (thorn_clumps(), from the attempt's seed and the match, so a saved attempt meets the
## same ones), never in a row: two hold the far corners (from THORN_FAR_F), one each side,
## one stands within THORN_NEAR_F and the others fall anywhere between, drawn again until
## every straight line from any start to the middle of the rack crosses one
## (thorns_block()). The boards outside THORN_REACH stay clear on both sides, for a curve.
## A ball whose centre crosses a
## clump keeps THORN_KEEP of its speed and spin and is knocked sideways, away from the
## clump's centre, by THORN_IMPULSE N·s (a heavier ball less), once per clump per roll.
## Wind blows across the whole lane at up to WIND_MAX m/s², whatever the ball's mass,
## left or right, never weaker than WIND_MIN but for the moment it swings across. It
## changes gradually while the player aims (wind_at(), from the attempt's seed, match,
## frame and roll) and the caller locks it at the release (LaneWorld.wind). A ball with
## side spin at or past the curve threshold is not pushed (rides_grooves()).
## Moss grows where the match's earlier rolls ran, between 10 and 45 ft: each leaves a
## strip MOSS_HALF_WIDTH to either side of its line (`moss_samples()` lateral offsets, one
## every MOSS_STEP), and a ball on any strip is dragged by MOSS_DRAG newtons per m/s, as
## Grit does, and slides off it sideways at MOSS_SHED m/s², away from its middle. (Drag
## alone cost a repeated hook its strikes and a repeated straight throw almost nothing;
## with the slide both lose about the same, E18-C49.) The match's first roll meets none.
## The oil and hook are unchanged on all.
const THORNS := "lane_condition.thorns"
const WIND := "lane_condition.wind"
const MOSS := "lane_condition.moss"
const THORN_COUNT := 6
const THORN_START_F := 2.4384 # 8 ft
const THORN_NEAR_F := 3.9624 # 13 ft: one clump always stands this near, plain to see from the foul line
const THORN_END_F := 13.716 # 45 ft
const THORN_FAR_F := 11.5824 # 38 ft: from here on, one clump each side holds the widest lines
const THORN_INNER := 0.14 # m from the centre line: where the other clumps are centred
const THORN_REACH := 0.26 # m from the centre line: no clump grows past it
const THORN_FAR_REACH := 0.215 # m: nor the two far ones past this, where a curve comes back in
const THORN_RADIUS := [0.09, 0.12] # m: a ball whose centre passes this close is caught
const THORN_GAP := 0.45 # m between two clumps' centres, at least
const THORN_KEEP := 0.55 # of the ball's speed and spin
const THORN_SLOWEST := 2.0 # m/s: no clump slows a ball below this, so none creeps for ten seconds
const THORN_IMPULSE := 0.8 # N·s sideways, away from the clump's centre
const THORN_AIM := 0.1 # m either side of the head pin a straight strike line may end
const WIND_MIN := 0.04 # m/s²
const WIND_MAX := 0.14
const WIND_LEG := 2.5 # s from one of the course's marks to the next (measured, E18-C49)
const WIND_SWING := 0.4 # s the wind takes to swing across
const WIND_TURN := 0.45 # how often the next mark is on the other side
const MOSS_START_F := 3.048 # 10 ft
const MOSS_END_F := 13.716 # 45 ft
const MOSS_STEP := 0.3048 # one sample a foot
const MOSS_HALF_WIDTH := 0.04 # m either side of an earlier roll's line: three boards
const MOSS_DRAG := 1.0 # N per m/s
const MOSS_SHED := 0.08 # m/s² away from the strip's middle

## The Thorns' clumps for one match ({x, f, r} each, metres), from a seed the caller makes
## of the attempt's seed and the match (hash([seed, match id])). Deterministic.
static func thorn_clumps(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	while true:
		var clumps: Array = []
		var grow := func(r: float, x: float, f: float) -> void:
			var at := Vector2(snappedf(x, 0.001), snappedf(f, 0.001))
			if clumps.all(func(c): return Vector2(c.x, c.f).distance_to(at) > THORN_GAP):
				clumps.append({"x": at.x, "f": at.y, "r": r})
		for side in [-1.0, 1.0]:
			var r := snappedf(rng.randf_range(THORN_RADIUS[0], THORN_RADIUS[1]), 0.001)
			grow.call(r, side * (THORN_FAR_REACH - r - rng.randf_range(0.0, 0.03)), rng.randf_range(THORN_FAR_F, THORN_END_F))
		if clumps.size() < 2: # the second fell too near the first
			continue
		grow.call(snappedf(rng.randf_range(THORN_RADIUS[0], THORN_RADIUS[1]), 0.001), rng.randf_range(-THORN_INNER, THORN_INNER), rng.randf_range(THORN_START_F, THORN_NEAR_F))
		for attempt in 60:
			if clumps.size() == THORN_COUNT:
				break
			grow.call(snappedf(rng.randf_range(THORN_RADIUS[0], THORN_RADIUS[1]), 0.001), rng.randf_range(-THORN_INNER, THORN_INNER), rng.randf_range(THORN_NEAR_F, THORN_FAR_F))
		if clumps.size() == THORN_COUNT and thorns_block(clumps):
			return clumps
	return []

## Whether every straight line from a start on the lane to within THORN_AIM of the head
## pin's line crosses a clump.
static func thorns_block(clumps: Array) -> bool:
	for i in range(-21, 22):
		var from := i * 0.02
		for j in range(-5, 6):
			var to := j * THORN_AIM / 5.0
			var caught := false
			for c in clumps:
				if absf(from + (to - from) * (c.f - BALL_START_F) / (TARGET_PLANE_F - BALL_START_F) - c.x) <= c.r:
					caught = true
					break
			if not caught:
				return false
	return true

## The wind (m/s², + to the bowler's right) `seconds` into a roll's course, from a seed the
## caller makes of the attempt's seed, match, frame and roll. The course runs smoothly from
## one mark to the next, a mark every WIND_LEG seconds; between marks on opposite sides it
## drops to WIND_MIN, swings across in WIND_SWING and rises again. Deterministic.
static func wind_at(seed: int, seconds: float) -> float:
	var leg := int(floor(maxf(seconds, 0.0) / WIND_LEG))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var from := side * rng.randf_range(WIND_MIN, WIND_MAX)
	var to := from
	for mark in leg + 1:
		if mark > 0:
			from = to
		if rng.randf() < WIND_TURN:
			side = -side
		to = side * rng.randf_range(WIND_MIN, WIND_MAX)
	var at := maxf(seconds, 0.0) - leg * WIND_LEG
	if signf(from) == signf(to):
		return lerpf(from, to, smoothstep(0.0, WIND_LEG, at))
	var turn := (WIND_LEG - WIND_SWING) * 0.5
	if at < turn:
		return lerpf(from, signf(from) * WIND_MIN, smoothstep(0.0, turn, at))
	if at < turn + WIND_SWING:
		return lerpf(signf(from) * WIND_MIN, signf(to) * WIND_MIN, smoothstep(turn, turn + WIND_SWING, at))
	return lerpf(signf(to) * WIND_MIN, to, smoothstep(turn + WIND_SWING, WIND_LEG, at))

## How strong a wind is, from 0 (gentlest) to 1 (strongest).
static func wind_strength(wind: float) -> float:
	return clampf((absf(wind) - WIND_MIN) / (WIND_MAX - WIND_MIN), 0.0, 1.0)

## How many samples a Moss strip holds.
static func moss_samples() -> int:
	return int(round((MOSS_END_F - MOSS_START_F) / MOSS_STEP)) + 1

## How far a ball at (f, x) is from the middle of the nearest of the match's strips it is
## on (`strips`: earlier rolls' sampled lines; + to its right), NAN when it is on none. A
## line that left the lane early ends there.
static func moss_offset(strips: Array, f: float, x: float) -> float:
	if f < MOSS_START_F or f >= MOSS_END_F or absf(x) > LANE_HALF_WIDTH:
		return NAN
	var at := (f - MOSS_START_F) / MOSS_STEP
	var i := int(floor(at))
	var nearest := NAN
	for path in strips:
		if i + 1 >= path.size():
			continue
		var off: float = x - lerpf(float(path[i]), float(path[i + 1]), at - i)
		if absf(off) <= MOSS_HALF_WIDTH and (is_nan(nearest) or absf(off) < absf(nearest)):
			nearest = off
	return nearest

## The centre of the Rolling Mill's groove nearest lane offset x.
static func groove_x(x: float) -> float:
	return GROOVE_OFFSET + roundf((x - GROOVE_OFFSET) / GROOVE_SPACING) * GROOVE_SPACING

## Every groove's centre on the lane, left to right.
static func grooves() -> Array:
	var out: Array = []
	var x := groove_x(-LANE_HALF_WIDTH)
	if x < -LANE_HALF_WIDTH + 0.02:
		x += GROOVE_SPACING
	while x < LANE_HALF_WIDTH - 0.02:
		out.append(snappedf(x, 0.0001))
		x += GROOVE_SPACING
	return out

## True when a roll's side spin (the committed spin times what scales its hook) is too
## little to hop the Rolling Mill's grooves: the same threshold that makes a roll curved.
static func rides_grooves(effective_spin: float) -> bool:
	return absf(effective_spin) < CURVE_SPIN_THRESHOLD

## The Rolling Mill's pull on a ball riding its grooves at (f, x), moving at `velocity`
## (m/s, world axes), of the given mass (zero on another lane, off the lane's surface
## or outside the steel).
static func mill_force(condition: String, f: float, x: float, velocity: Vector3, mass: float) -> Vector3:
	if condition != ROLLING_MILL or absf(x) > LANE_HALF_WIDTH or f < MILL_START_F or f >= MILL_END_F:
		return Vector3.ZERO
	return Vector3(clampf(MILL_GAIN * (groove_x(x) - x) - MILL_DAMP * velocity.x, -MILL_MAX, MILL_MAX) * mass, 0.0, 0.0)

## The Slag Heap's lumps for one match ({x, f} each, metres), from a seed the caller
## makes of the attempt's seed and the match (hash([seed, match id])). Deterministic.
static func slag_lumps(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var near := rng.randf_range(SLAG_START_F + 0.6, (SLAG_START_F + SLAG_END_F) * 0.5)
	var far := rng.randf_range((SLAG_START_F + SLAG_END_F) * 0.5 + 0.3, SLAG_END_F - 0.3)
	var side := 1.0 if rng.randf() < 0.5 else -1.0 # which pocket's line has the nearer lump
	var lumps: Array = [_on_line(side, near), _on_line(-side, far)]
	for attempt in 12: # the third anywhere, clear of the other two
		var lump := {"x": snappedf(rng.randf_range(-0.36, 0.36), 0.001), "f": snappedf(rng.randf_range(SLAG_START_F + 0.3, SLAG_END_F - 0.3), 0.001)}
		if lumps.all(func(l): return Vector2(l.x, l.f).distance_to(Vector2(lump.x, lump.f)) > 0.6) or attempt == 11:
			lumps.append(lump)
			break
	return lumps

## A lump on the straight line from the centre of the foul line to a pocket (side +1 the
## right-hand pocket, -1 the left), at distance f.
static func _on_line(side: float, f: float) -> Dictionary:
	return {"x": snappedf(side * DEFAULT_TARGET_X * LANE_HALF_WIDTH * f / TARGET_PLANE_F, 0.001), "f": snappedf(f, 0.001)}

## True when a ball at forward distance f and lane offset x is on Brass Inlay's strip.
static func on_inlay(condition: String, f: float, x: float) -> bool:
	return condition == INLAY and f < INLAY_END_F and absf(x) <= INLAY_HALF_WIDTH

## The lane condition's push on a ball at forward distance f and lane offset x, moving
## at `velocity` (m/s, world axes), of the given mass (kg). Zero off the lane's
## surface (a ball in a gutter) and outside the condition's zone.
static func lane_force(condition: String, f: float, x: float, velocity: Vector3, mass: float) -> Vector3:
	if absf(x) > LANE_HALF_WIDTH:
		return Vector3.ZERO
	if condition == GRIT and f < GRIT_END_F:
		return -Vector3(velocity.x, 0.0, velocity.z) * GRIT_DRAG
	if condition == WARPED_BOARDS and f >= WARP_START_F and f < WARP_END_F:
		return Vector3(WARP_DRIFT * mass, 0.0, 0.0)
	if condition == CROWNED and f >= CROWN_START_F and f < CROWN_END_F:
		return Vector3(CROWN_GAIN * x * mass, 0.0, 0.0)
	return Vector3.ZERO

static func ball_friction(f: float, condition: String = "lane.house", x: float = 0.0) -> float:
	if f >= DECK_ZONE_F:
		return BALL_PIN_FRICTION
	if on_inlay(condition, f, x):
		return INLAY_FRICTION
	return OIL_FRICTION if f < oil_end(condition, x) else (DRY_BACKEND_FRICTION if condition in DRY_BACKEND else BACKEND_FRICTION)

## A board is one of the lane's 39 (Narrow Lane moves each gutter edge two in).
const BOARD_WIDTH := LANE_HALF_WIDTH * 2.0 / 39.0

## The farthest start (normalized, like start_x) that keeps the whole ball inside a
## lane whose gutter edges are `edge` meters from the centre.
static func max_start_x(edge: float = LANE_HALF_WIDTH) -> float:
	return MAX_START_X if edge >= LANE_HALF_WIDTH else (edge - BALL_RADIUS) / LANE_HALF_WIDTH

static func side_spin(spin: float) -> float:
	return clampf(spin, -1.0, 1.0) * MAX_SIDE_SPIN

static func is_curved(spin: float) -> bool:
	return absf(spin) >= CURVE_SPIN_THRESHOLD

## Lateral hook in meters where the ball crossed the target plane, relative to
## the straight launch line. NAN if the ball never reached the plane.
static func hook_at_target(launch: Dictionary, knockdown_log: Dictionary) -> float:
	if not knockdown_log.target_crossed:
		return NAN
	var straight: float = launch.start_x * LANE_HALF_WIDTH + launch.direction_x / launch.direction_forward * (TARGET_PLANE_F - BALL_START_F)
	return knockdown_log.target_offset * LANE_HALF_WIDTH - straight
