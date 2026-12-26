extends Node3D
## One roll's physics: static lane, standing pins and the House ball. Callers build a
## fresh instance inside a fresh World3D for every roll, so a roll is a function of
## its rack state and committed launch only. Outcomes leave as copied JSON data.
## Aiming moves a visual-only ball; the physical ball enters the world at the launch
## tick, so how long or where the player aimed never touches the physics history.
signal roll_finished(report: Dictionary)
## G13: the ball crossed the Mirror Line and its spin was turned (once a roll).
signal mirror_crossed
const Lane = preload("res://src/simulation/lane_spec.gd")
const Tracker = preload("res://src/simulation/knockdown_tracker.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const HULL_SEGMENTS := 12
const SEPARATION := 2.0 * Lane.PIN_BELLY_RADIUS + 0.002
const GUTTER_SEGMENTS := 8
const CONTACT_IMPULSE := 1e-4

var ball: RigidBody3D
var aim_ball: Node3D
var pins: Dictionary = {}
var tracker: Tracker
var launch: Dictionary = {}
var report: Dictionary = {}
var state := "ready"
var _tokens: Dictionary = {}
var _pending := false
var _dressing: Object
var _rack_in: Array = []
## Item physics (ItemPhysics.profiles): balls by id, pins by position. Empty keeps
## the House ball and Wood pins exactly.
var physics: Dictionary = {}
## Boss rules that change the roll (RivalRules.lane_rules, E17-L02): hook_scale
## (Oil Slick) scales the side spin, gutter_edge (Narrow Lane) is where a ball
## becomes a gutter ball, zone_scale (Strobe) narrows the ring's grades. Empty keeps
## the standard lane exactly.
## E18-C14 adds what the thrown card brings to its own roll (ItemPhysics.roll_rules):
## gutter_rebound (Bumper Guard: one rebound off the gutter edge), spin_scale (a
## modification's hook multiplier) and oil_hold (a ball that meets every lane as
## House Oil). E18-C24 adds mass_scale (a modification's weight, times the ball's)
## and drift_hold (no Warped Boards drift). W19-9a adds float (Apparition: the ball
## runs straight, with no side spin, as well as holding the oil). E18-C41 adds
## pin_mass_scale (Heavy Set: every pin's mass, times its own), mill_hold (a ball
## that hops the Rolling Mill's grooves whatever its spin) and slag_hold (a ball that
## rolls over the Slag Heap's lumps): the hooks Foundry's lane items use. E18-C49 adds
## thorn_hold and moss_hold (a ball the Thorns or the Moss leave alone), for Nature's.
## W20-6 (E18-C43) adds blasts: gutter_burst (a ball modification's blast beside the
## gutter when its ball drops into one; the Shrapnel Coat), burst_spots (rack spot ->
## a blast at that pin when it falls, as a Fuse Pin's; the Powder Keg's named pin),
## fall_burst_used (the frame has had its falling-pin blast: once a frame across them
## all) and chain_blast (Chain Reaction: a blast that fells `min` or more pins sets off
## one more at the farthest of them; ItemPhysics.charm_rules leaves it out once the
## frame has had it). Each blast is {radius (m), impulse (N·s)}.
## W20-9 (E18-C46) adds braced (Hard Hat): the standing pins stay fixed at the launch,
## so other pins and blasts cannot move them, and each is let go just before the ball
## (or a half) reaches it (`_unbrace`): only the ball can knock a pin down. A pin let go
## that the ball then misses is fixed again once the ball is past and it is at rest.
var rules: Dictionary = {}
## The rebound mirrors the ball's sideways speed, as a bumper does; this is the least
## it comes back with (m/s), so a ball creeping over the edge still returns.
const REBOUND_SPEED := 0.15
## Narrow Lane's rail speed (m/s): a ball ruled into the gutter is carried into it,
## so it never rolls on to pins that cannot count.
const RAIL_SPEED := 1.2
var _railed := false
## E18-C34: the Ghost Line's previous line (LaneSpec.ghost_target), set by the caller
## before the launch; this roll's own line (`path`, in the report on the Ghost Line),
## and whether the Mirror Line has turned this roll's spin (W20-6: a ball's own is its
## rider's `mirrored`; this is the first one's, for the signal).
var ghost_path: Array = []
var _path: Array = []
var _mirrored := false
## E18-C41: the Slag Heap's lumps this match (LaneSpec.slag_lumps), set by the caller
## before the launch, and the lumps this roll has crossed (their indices, in order).
## Whether this roll rides the Rolling Mill's grooves is decided at the launch.
var slag: Array = []
var _slag_hit: Array = []
var _rides := false
## E18-C49: Nature's lanes, set by the caller before the launch: the Thorns' clumps this
## match (LaneSpec.thorn_clumps), the wind locked at the release (LaneSpec.wind_at) and the
## match's earlier lines on the Moss (each a roll's report `moss_path`). The clumps this
## roll has met (their indices, in order), its own line, and how far it ran on moss (m).
var thorns: Array = []
var wind := 0.0
var moss: Array = []
var _thorn_hit: Array = []
var _moss_path: Array = []
var _moss_run := 0.0
## W20-16 (AV-FO3): where a Flux Coat held this roll (mill_hold, slag_hold), for its cue
## alone, never in a report: {kind "groove", x, f} once where the steel begins, when the
## ball would have ridden the grooves, and {kind "lump", x, f} at each lump rolled over.
## W21-18: likewise the Moss Wrap (thorn_hold, moss_hold): {kind "thorns", x, f} at each
## clump gone through, {kind "moss", x, f} once, where the ball first meets an old line.
var held: Array = []
var _would_ride := false
## Each ball on the lane and what the lane has done to it: the ball, and (W20-6) the
## second half once a split ball splits. {body, material (its friction), zone (the
## friction it has), mirrored, last_f (its distance last tick), slag_hit (lumps crossed)}.
var _riders: Array = []
## W20-6 (E18-C43): the thrown ball's profile and its mass against the House ball's
## (the report's `mass`); the second half once it splits (null until then).
var _profile: Dictionary = {}
var thrown_mass := 1.0
var half: RigidBody3D
var _split_done := false
## W20-6: the roll's blasts in order ({kind, source_position, moved, x, f, radius}), the pins each
## has felled so far (by its 1-based index), and which once-a-roll blasts are spent.
var blasts: Array = []
var _felled_by: Dictionary = {}
var _falls_seen := 0
var _blasting := false
var _contact_burst_done := false
var _fall_burst_done := false
var _gutter_burst_done := false
var _chain_done := false
## Where the Splitter Ball splits unless its profile says: the arrows, 15 ft (E17-D01).
const SPLIT_F := 4.572
## E18-C35: the pin a phasing ball passed through (0: none yet). The ball is never
## solid to that pin, or to a phantom pin, for the rest of the roll.
var phased := 0
## W20-9 (Hard Hat): the pins still braced this roll (position -> true), those let go
## for the ball that it has not touched yet (`_loose`), and the pairs of pins kept from
## meeting while one of them was loose (Vector2i(low, high) -> true).
var _braced: Dictionary = {}
var _loose: Dictionary = {}
var _apart: Dictionary = {}
## W21-2 (E18-C48): the honeyed pins this roll (position -> true). Each waits braced, as
## under Hard Hat, for a square hit: the ball's line within HONEY_REACH of its centre
## (rules.honey_reach, Beeswax's any contact). `sticky` in the rules lists their spots.
const HONEY_REACH := 0.08
var _sticky: Dictionary = {}
## W21-2: how a vine topples the pin it pulls: a push at the neck, toward the pin that
## fell, of this speed times the pin's mass.
const VINE_SPEED := 1.2
const VINE_HEIGHT := 0.28
## How far ahead (in steps of travel) a phasing ball looks for the pin it will meet,
## and the gap that counts as meeting it.
const PHASE_LOOKAHEAD := 2.0
const PHASE_GAP := 0.005

## dressing (optional) attaches presentation meshes; it never adds collision.
## item_physics (optional) gives per-item ball and pin profiles (ADR 008).
func setup(rack_state: Dictionary, dressing: Object = null, item_physics: Dictionary = {}) -> void:
	_dressing = dressing
	physics = item_physics
	# One seamless surface from approach to pit: abutting boxes create internal
	# edges that make a rolling ball hop. The oil pattern is the ball's friction (ADR 003).
	# Jolt combines friction by minimum and bounce by sum (measured E04): pin-pin
	# restitution is 2 x PIN_BOUNCE, ball-pin is BALL_BOUNCE + PIN_BOUNCE.
	var surface := _material(Lane.SURFACE_FRICTION, 0.0)
	var wall := _material(0.3, 0.2)
	var pit := _material(0.6, 0.0)
	var h := Lane.LANE_HALF_WIDTH
	var g := Lane.GUTTER_WIDTH
	_box("lane", -Lane.APPROACH_LENGTH, Lane.PIT_F, -h, h, -0.2, 0.0, surface, "lane")
	for side in [-1.0, 1.0]:
		var outer: float = side * (h + g)
		_gutter(side, surface)
		# A continuous cap; kickbacks stand back so no wall corner lies within Jolt's
		# speculative contact distance of a gutter ball (corners there cause ghost hits).
		var cap_edge: float = outer + side * 0.1
		_box("cap", 0.0, Lane.PIT_F + Lane.PIT_LENGTH, minf(outer, cap_edge), maxf(outer, cap_edge), -Lane.GUTTER_DEPTH, 0.03, wall, "cap")
		var back: float = outer + side * Lane.KICKBACK_SETBACK
		var back_edge: float = back + side * 0.1
		_box("kickback", Lane.KICKBACK_START_F, Lane.PIT_F + Lane.PIT_LENGTH, minf(back, back_edge), maxf(back, back_edge), -Lane.PIT_DEPTH, Lane.KICKBACK_HEIGHT, wall, "kickback")
	var w := h + g + Lane.KICKBACK_SETBACK
	_box("pit", Lane.PIT_F, Lane.PIT_F + Lane.PIT_LENGTH, -w, w, -Lane.PIT_DEPTH - 0.1, -Lane.PIT_DEPTH, pit, "pit")
	_box("cushion", Lane.PIT_F + Lane.PIT_LENGTH, Lane.PIT_F + Lane.PIT_LENGTH + 0.1, -w, w, -Lane.PIT_DEPTH, 1.0, pit, "cushion")
	_rack_in = resolve_overlaps(rack_state.standing)
	for entry in _rack_in:
		_add_pin(int(entry.position), float(entry.x), float(entry.f))
	_add_ball()

func _material(friction: float, bounce: float) -> PhysicsMaterial:
	var material := PhysicsMaterial.new()
	material.friction = friction
	material.bounce = bounce
	return material

func _box(label: String, f0: float, f1: float, x0: float, x1: float, y0: float, y1: float, material: PhysicsMaterial, role: String) -> void:
	var body := StaticBody3D.new()
	body.name = label.capitalize().replace(" ", "")
	body.physics_material_override = material
	var size := Vector3(x1 - x0, y1 - y0, f1 - f0)
	body.position = Lane.world((x0 + x1) * 0.5, (f0 + f1) * 0.5, (y0 + y1) * 0.5)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	add_child(body, true)
	_tokens[body.get_instance_id()] = "static"
	if _dressing:
		_dressing.dress_static(body, size, role)

## Concave arc channel (regulation width/depth) running the full lane length. Its
## long faces run parallel to travel, so a gutter ball meets no internal edges.
func _gutter(side: float, material: PhysicsMaterial) -> void:
	var chord := Lane.GUTTER_WIDTH * 0.5
	var radius := (chord * chord + Lane.GUTTER_DEPTH * Lane.GUTTER_DEPTH) / (2.0 * Lane.GUTTER_DEPTH)
	var center_x := side * (Lane.LANE_HALF_WIDTH + chord)
	var center_y := radius - Lane.GUTTER_DEPTH
	var half_angle := asin(chord / radius)
	var faces := PackedVector3Array()
	for segment in GUTTER_SEGMENTS:
		var angles := [lerpf(-half_angle, half_angle, float(segment) / GUTTER_SEGMENTS), lerpf(-half_angle, half_angle, float(segment + 1) / GUTTER_SEGMENTS)]
		var near: Array[Vector3] = []
		var far: Array[Vector3] = []
		for angle in angles:
			var x: float = center_x + sin(angle) * radius
			var y: float = center_y - cos(angle) * radius
			near.append(Lane.world(x, 0.0, y))
			far.append(Lane.world(x, Lane.PIT_F, y))
		faces.append_array([near[0], far[0], far[1], near[0], far[1], near[1]])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.name = "GutterLeft" if side < 0.0 else "GutterRight"
	body.physics_material_override = material
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.add_child(holder)
	add_child(body, true)
	_tokens[body.get_instance_id()] = "static"
	if _dressing:
		_dressing.dress_gutter(body, faces)

static func hull_points(first: int, last: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for index in range(first, last + 1):
		var ring: Array = Lane.PIN_PROFILE[index]
		for segment in HULL_SEGMENTS:
			var angle := TAU * segment / HULL_SEGMENTS
			points.append(Vector3(cos(angle) * ring[1], ring[0], sin(angle) * ring[1]))
	return points

func _add_pin(position: int, x: float, f: float) -> void:
	var pin := RigidBody3D.new()
	pin.name = "Pin%d" % position
	var profile: Dictionary = physics.get("pins", {}).get(position, {})
	pin.mass = _pin_mass(position)
	pin.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	pin.center_of_mass = Vector3(0.0, Lane.PIN_CENTER_OF_MASS_Y, 0.0)
	pin.physics_material_override = _material(0.35, float(profile.get("bounce", Lane.PIN_BOUNCE)))
	if profile.has("item_id"):
		pin.set_meta("item_id", profile.item_id)
	pin.continuous_cd = true
	pin.contact_monitor = true
	pin.max_contacts_reported = 8
	pin.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	pin.linear_damp = Lane.PIN_LINEAR_DAMP
	pin.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	pin.angular_damp = Lane.PIN_ANGULAR_DAMP
	pin.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	pin.freeze = true
	pin.position = Lane.world(x, f)
	for part in [[0, Lane.PIN_NECK_INDEX], [Lane.PIN_NECK_INDEX, Lane.PIN_PROFILE.size() - 1]]:
		var shape := CollisionShape3D.new()
		shape.shape = ConvexPolygonShape3D.new()
		shape.shape.points = hull_points(part[0], part[1])
		pin.add_child(shape)
	add_child(pin, true)
	pins[position] = pin
	_tokens[pin.get_instance_id()] = position
	if _dressing:
		_dressing.dress_pin(pin)

func _add_ball() -> void:
	aim_ball = Node3D.new()
	aim_ball.name = "AimBall"
	add_child(aim_ball, true)
	ball = RigidBody3D.new()
	ball.name = "Ball"
	ball.mass = Lane.BALL_MASS
	var zone := Lane.ball_friction(Lane.BALL_START_F)
	var material := _material(zone, Lane.BALL_BOUNCE)
	ball.physics_material_override = material
	_riders = [{"body": ball, "material": material, "zone": zone, "mirrored": false, "last_f": Lane.BALL_START_F, "slag_hit": [], "thorn_f": Lane.BALL_START_F, "thorn_hit": []}]
	ball.continuous_cd = true
	ball.contact_monitor = true
	ball.max_contacts_reported = 8
	ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.linear_damp = 0.04
	ball.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.angular_damp = 0.04
	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	shape.shape = SphereShape3D.new()
	shape.shape.radius = Lane.BALL_RADIUS
	ball.add_child(shape)
	_tokens[ball.get_instance_id()] = "ball"
	place_ball(0.0)
	if _dressing:
		_dressing.dress_ball(aim_ball)
		_dressing.dress_ball(ball)

## Aim-time placement of the visual ball only; ignored after commit.
func place_ball(start_x: float) -> void:
	if state == "ready":
		var reach := Lane.max_start_x(gutter_edge())
		aim_ball.position = Lane.world(clampf(start_x, -reach, reach) * Lane.LANE_HALF_WIDTH, Lane.BALL_START_F, Lane.BALL_RADIUS)
		aim_ball.scale = Vector3.ONE # a flat-spun held ball is drawn scaled (presentation)

## The visual ball's scale: 1 except while the lab draws a flat-spun held ball nearer
## the camera (ThrowLab._flat_held).
func ball_scale() -> float:
	return 1.0 if ball.get_parent() == self or not is_instance_valid(aim_ball) else aim_ball.basis.get_scale().x

## ASTRA-GUTTER: the rolling ball's collision radius (a split half is a copy of it), for
## the gutter rule's whole-ball line.
func ball_radius() -> float:
	return float((ball.get_node("Collision") as CollisionShape3D).shape.radius)

func gutter_edge() -> float:
	return float(rules.get("gutter_edge", Lane.LANE_HALF_WIDTH))

## Where the player sees the ball: the aim ball until launch, then the rolling ball.
func ball_position() -> Vector3:
	return ball.global_position if ball.get_parent() == self else aim_ball.global_position

## Validates and queues the launch for the next physics tick. Nothing changes on error.
func commit(record: Dictionary) -> Array[String]:
	var errors := Contracts.validate("launch", record)
	if state != "ready":
		errors.append("Lane already committed")
	if errors.is_empty():
		if absf(record.start_x) > Lane.max_start_x(gutter_edge()) + 1e-9:
			errors.append("start_x places the ball off the lane")
		if record.ball_id not in Lane.SIMULATED_BALLS and not physics.get("balls", {}).has(record.ball_id):
			errors.append("Ball is not simulated yet: " + record.ball_id)
	if errors.is_empty():
		launch = record.duplicate(true)
		state = "committed"
		_pending = true
	return errors

func _apply_launch() -> void:
	var direction := Vector3(launch.direction_x, 0.0, -launch.direction_forward).normalized()
	var velocity := direction * Lane.ball_speed(launch.power)
	remove_child(aim_ball)
	aim_ball.free()
	var profile: Dictionary = physics.get("balls", {}).get(launch.ball_id, {})
	_profile = profile
	if profile.has("speed_scale"):
		velocity *= float(profile.speed_scale) # W20-6: a slower (or faster) roll, the Cannonball's
	# E18-C24: a modification's weight multiplies the ball's own.
	ball.mass = Lane.BALL_MASS * float(profile.get("mass_scale", 1.0)) * float(rules.get("mass_scale", 1.0))
	thrown_mass = float(profile.get("mass_scale", 1.0)) * float(rules.get("mass_scale", 1.0))
	if profile.has("rack_mass"): # W20-6: the Counterweight's mass follows the rack
		var follow := _rack_mass(profile.rack_mass)
		ball.mass *= follow
		thrown_mass *= follow
	ball.position = Lane.world(launch.start_x * Lane.LANE_HALF_WIDTH, Lane.BALL_START_F, Lane.BALL_RADIUS)
	add_child(ball, true)
	ball.linear_velocity = velocity
	# True forward roll plus side rotation about the travel axis (positive hooks right);
	# a ball's spin response scales the side spin its charge produces.
	# Oil Slick halves the hook the charge produces; the committed spin is unchanged.
	var hook := float(profile.get("spin_response", 1.0)) * float(rules.get("hook_scale", 1.0)) * float(rules.get("spin_scale", 1.0))
	if bool(rules.get("float", false)):
		hook = 0.0 # W19-9a: Apparition's floating ball cannot hook
	ball.angular_velocity = Vector3.UP.cross(velocity) / Lane.BALL_RADIUS + direction * Lane.side_spin(launch.spin) * hook
	# E18-C41: a roll with too little side spin to hop them rides the Rolling Mill's grooves.
	_would_ride = Lane.rides_grooves(float(launch.spin) * hook)
	_rides = _would_ride and not bool(rules.get("mill_hold", false))
	_riders[0].last_f = Lane.BALL_START_F
	var brace := bool(rules.get("braced", false))
	_braced.clear()
	_loose.clear()
	_apart.clear()
	_sticky.clear()
	for spot in rules.get("sticky", []):
		# W21-2: a phantom pin is never sticky, or nothing could knock it down.
		if pins.has(int(spot)) and not bool(rules.get("honey_off", false)) and not bool(physics.get("pins", {}).get(int(spot), {}).get("phantom", false)):
			_sticky[int(spot)] = true
	for position in pins:
		pins[position].mass = _pin_mass(position) # E18-C41: the rules at the launch (a Rule Waiver lifts Heavy Set)
		pins[position].freeze = brace or _sticky.has(position) # W20-9: a braced pin waits for the ball (_unbrace); W21-2: so does a honeyed one
		if brace or _sticky.has(position):
			_braced[position] = true
		if bool(physics.get("pins", {}).get(position, {}).get("phantom", false)):
			ball.add_collision_exception_with(pins[position]) # E18-C35: a phantom pin
	tracker = Tracker.new(pins.keys(), gutter_edge(), 1 if bool(rules.get("gutter_rebound", false)) else 0, ball_radius())
	for pair in rules.get("vines", []): # W21-2: ties between two pins that both stand
		if pins.has(int(pair[0])) and pins.has(int(pair[1])):
			tracker.vines.append([int(pair[0]), int(pair[1])])
	# W20-6: whether anything in this roll can blast (otherwise no blast is looked for).
	_fall_burst_done = bool(rules.get("fall_burst_used", false))
	_blasting = profile.has("contact_burst") or rules.has("gutter_burst") or rules.has("chain_blast") or not Dictionary(rules.get("burst_spots", {})).is_empty() \
		or pins.keys().any(func(p): return physics.get("pins", {}).get(p, {}).has("burst"))
	state = "rolling"

## W20-6 (E18-C43): the Counterweight's mass at the launch (`rack_mass`): ×(1 + per_heavy)
## for each standing pin heavier than Wood (its material, its modification and Heavy Set),
## or all_wood when every standing pin weighs what Wood does.
func _rack_mass(params: Dictionary) -> float:
	var heavy := 0
	var wood := not pins.is_empty()
	for position in pins:
		var scale := float(physics.get("pins", {}).get(position, {}).get("mass_scale", 1.0)) * float(rules.get("pin_mass_scale", 1.0))
		if scale > 1.0 + 1e-6:
			heavy += 1
		if absf(scale - 1.0) > 1e-6:
			wood = false
	return float(params.get("all_wood", 1.0)) if wood else 1.0 + float(params.get("per_heavy", 0.0)) * heavy

## A pin's mass: its material's (ItemPhysics' mass_scale) times Heavy Set's
## pin_mass_scale when that is in force (E18-C41).
func _pin_mass(position: int) -> float:
	return Lane.PIN_MASS * float(physics.get("pins", {}).get(position, {}).get("mass_scale", 1.0)) * float(rules.get("pin_mass_scale", 1.0))

func _physics_process(_delta: float) -> void:
	if _pending:
		_pending = false
		var launching := Time.get_ticks_usec()
		_apply_launch()
		var gfx := get_node_or_null("/root/Graphics") # PERF-7: the ball enters the lane
		if gfx != null and gfx.has_method("span"): gfx.span("launch", launching)
	elif state == "rolling" and tracker.step(observe()):
		_finish()
	if state == "rolling":
		if not tracker.pulled.is_empty():
			_yank()
		_phase(_delta)
		_unbrace(_delta)
		_rebound()
		_rail()
		for rider in _riders:
			_oil_pattern(rider)
			_lane_push(rider)
			_inlay(rider, _delta)
			_mirror(rider)
			_ghost(rider)
			_mill(rider)
			_slag(rider)
			_thorns(rider)
			_wind(rider)
			_moss(rider, _delta)
		if _profile.has("split") and not _split_done:
			_split()
		if _blasting:
			_blasts()

## Bumper Guard: the tracker ruled a rebound at the gutter edge. The ball keeps its
## speed down the lane and its sideways speed is mirrored (at least REBOUND_SPEED),
## before it can sink into the channel (deterministic, once per roll).
func _rebound() -> void:
	var side := tracker.take_rebound()
	if side == 0.0:
		return
	var velocity := ball.linear_velocity
	velocity.x = -side * maxf(absf(velocity.x), REBOUND_SPEED)
	velocity.y = maxf(velocity.y, 0.0)
	ball.linear_velocity = velocity

## Narrow Lane: once the ball is ruled a gutter ball inside the physical lane, the
## rail carries it sideways into the gutter (deterministic, once per roll).
func _rail() -> void:
	if _railed or not tracker.gutter or gutter_edge() >= Lane.LANE_HALF_WIDTH:
		return
	_railed = true
	var side := signf(ball.global_position.x)
	ball.linear_velocity.x = side * maxf(absf(ball.linear_velocity.x), RAIL_SPEED)

## Sets the ball's friction for the zone it is in before the next step.
var lane_condition := "lane.house"

func _oil_pattern(rider: Dictionary) -> void:
	var body: RigidBody3D = rider.body
	var friction := Lane.ball_friction(-body.global_position.z, "lane.house" if bool(rules.get("oil_hold", false)) else lane_condition, body.global_position.x)
	if friction != rider.zone:
		rider.zone = friction
		rider.material.friction = friction

## Grit and Warped Boards (E18-C20): the lane's push for this step (none on House
## Oil, or for a ball that meets every lane as House Oil).
func _lane_push(rider: Dictionary) -> void:
	if rules.has("crosswind"):
		ball.apply_central_force(Vector3.RIGHT*ball.mass*float(rules.crosswind))
	if bool(rules.get("oil_hold", false)):
		return
	if bool(rules.get("drift_hold", false)) and lane_condition == Lane.WARPED_BOARDS:
		return # E18-C24: True Rail holds the line
	var body: RigidBody3D = rider.body
	var force := Lane.lane_force(lane_condition, -body.global_position.z, body.global_position.x, body.linear_velocity, body.mass)
	if force != Vector3.ZERO:
		body.apply_central_force(force)

## The Mirror Line (E18-C34): crossing it reverses the ball's side spin (about its line
## of travel), keeping its size and its forward roll; once a roll. A ball that meets
## every lane as House Oil is untouched.
func _mirror(rider: Dictionary) -> void:
	var body: RigidBody3D = rider.body
	if rider.mirrored or lane_condition != Lane.MIRROR or bool(rules.get("oil_hold", false)) or -body.global_position.z < Lane.MIRROR_F:
		return
	rider.mirrored = true
	if not _mirrored:
		_mirrored = true
		mirror_crossed.emit() # once a roll, for the first ball across
	var travel := Vector3(body.linear_velocity.x, 0.0, body.linear_velocity.z)
	if travel.length() < 0.01:
		return
	var axis := travel.normalized()
	body.angular_velocity -= axis * 2.0 * body.angular_velocity.dot(axis)

## The Ghost Line (E18-C34): records this roll's line (a sample a foot from 20 to 45 ft)
## and pulls the ball toward the previous roll's. A ball that meets every lane as House
## Oil records its line but feels no pull.
func _ghost(rider: Dictionary) -> void:
	if lane_condition != Lane.GHOST_LINE:
		return
	var body: RigidBody3D = rider.body
	var f := -body.global_position.z
	while body == ball and _path.size() < Lane.ghost_samples() and f >= Lane.GHOST_START_F + _path.size() * Lane.GHOST_STEP:
		_path.append(snappedf(body.global_position.x, 0.0001)) # the line is the ball's (the first half's)
	if bool(rules.get("oil_hold", false)):
		return
	var force := Lane.ghost_force(lane_condition, ghost_path, f, body.global_position.x, body.linear_velocity, body.mass)
	if force != Vector3.ZERO:
		body.apply_central_force(force)

## The Rolling Mill (E18-C41): a ball riding the grooves is pulled into the nearest one
## and runs along it. A ball that meets every lane as House Oil, or hops the grooves,
## is untouched.
func _mill(rider: Dictionary) -> void:
	if lane_condition != Lane.ROLLING_MILL or not _would_ride or bool(rules.get("oil_hold", false)):
		return
	if not _rides: # the Flux Coat hops them
		var at: Vector3 = rider.body.global_position
		if held.is_empty() and -at.z >= Lane.MILL_START_F and absf(at.x) <= Lane.LANE_HALF_WIDTH:
			held.append({"kind": "groove", "x": at.x, "f": -at.z})
		return
	var body: RigidBody3D = rider.body
	var force := Lane.mill_force(lane_condition, -body.global_position.z, body.global_position.x, body.linear_velocity, body.mass)
	if force != Vector3.ZERO:
		body.apply_central_force(force)

## The Slag Heap (E18-C41): a ball whose centre crosses a lump's distance within
## SLAG_RADIUS of it is knocked sideways, away from the lump, once per lump. A ball that
## meets every lane as House Oil, rolls over the lumps (slag_hold), or is in a gutter,
## is untouched.
func _slag(rider: Dictionary) -> void:
	var body: RigidBody3D = rider.body
	var f := -body.global_position.z
	var from: float = rider.last_f
	rider.last_f = f
	if lane_condition != Lane.SLAG_HEAP or bool(rules.get("oil_hold", false)) or absf(body.global_position.x) > Lane.LANE_HALF_WIDTH:
		return
	var holds := bool(rules.get("slag_hold", false))
	for i in slag.size():
		var lump: Dictionary = slag[i]
		if i in rider.slag_hit or from >= float(lump.f) or f < float(lump.f):
			continue
		var dx: float = body.global_position.x - float(lump.x)
		if absf(dx) > Lane.SLAG_RADIUS:
			continue
		rider.slag_hit.append(i)
		if holds: # the Flux Coat rolls over it: noted, and no knock
			held.append({"kind": "lump", "x": float(lump.x), "f": float(lump.f)})
			continue
		if i not in _slag_hit:
			_slag_hit.append(i) # the report's lumps, whichever half crossed them
		body.apply_central_impulse(Vector3((1.0 if dx >= 0.0 else -1.0) * Lane.SLAG_IMPULSE, 0.0, 0.0))

## Thorns (E18-C49): a ball whose centre crosses a clump keeps THORN_KEEP of its speed and
## spin (never slowed below THORN_SLOWEST, so it always reaches the pins) and is knocked
## sideways, away from the clump, once per clump. A ball that meets every lane as House
## Oil, that the thorns leave alone (thorn_hold), or that is in a gutter, is untouched.
func _thorns(rider: Dictionary) -> void:
	var body: RigidBody3D = rider.body
	var f := -body.global_position.z
	var from: float = rider.thorn_f
	rider.thorn_f = f
	if lane_condition != Lane.THORNS or bool(rules.get("oil_hold", false)) or absf(body.global_position.x) > Lane.LANE_HALF_WIDTH:
		return
	for i in thorns.size():
		var clump: Dictionary = thorns[i]
		var dx: float = body.global_position.x - float(clump.x)
		if i in rider.thorn_hit or from >= float(clump.f) or f < float(clump.f) or absf(dx) > float(clump.r):
			continue
		if bool(rules.get("thorn_hold", false)): # the Moss Wrap goes through: noted, and nothing caught
			held.append({"kind": "thorns", "x": float(clump.x), "f": float(clump.f)})
			continue
		rider.thorn_hit.append(i)
		if i not in _thorn_hit:
			_thorn_hit.append(i) # the report's clumps, whichever half met them
		var keep := maxf(Lane.THORN_KEEP, minf(1.0, Lane.THORN_SLOWEST / maxf(body.linear_velocity.length(), 0.01)))
		body.linear_velocity *= keep
		body.angular_velocity *= keep
		body.apply_central_impulse(Vector3((1.0 if dx >= 0.0 else -1.0) * Lane.THORN_IMPULSE, 0.0, 0.0))

## Wind (E18-C49): pushes a straight ball sideways all the way to the head pin, whatever
## its mass. A curved ball (its effective spin, as the Rolling Mill judges it), one that
## meets every lane as House Oil, and one in a gutter are untouched.
func _wind(rider: Dictionary) -> void:
	var at: Vector3 = rider.body.global_position
	if lane_condition != Lane.WIND or not _would_ride or bool(rules.get("oil_hold", false)) or absf(at.x) > Lane.LANE_HALF_WIDTH or -at.z >= Lane.HEAD_PIN_F:
		return
	rider.body.apply_central_force(Vector3(wind * rider.body.mass, 0.0, 0.0))

## Moss (E18-C49): records this roll's line (a sample a foot from 10 to 45 ft, while it is
## on the lane); wherever the ball is on an earlier roll's, the moss drags it and it slides
## off sideways. A ball that meets every lane as House Oil, or that the moss leaves alone
## (moss_hold), leaves its line but feels nothing.
func _moss(rider: Dictionary, delta: float) -> void:
	if lane_condition != Lane.MOSS:
		return
	var body: RigidBody3D = rider.body
	var f := -body.global_position.z
	var x := body.global_position.x
	while body == ball and absf(x) <= Lane.LANE_HALF_WIDTH and _moss_path.size() < Lane.moss_samples() and f >= Lane.MOSS_START_F + _moss_path.size() * Lane.MOSS_STEP:
		_moss_path.append(snappedf(x, 0.0001)) # the line is the ball's (the first half's)
	var off := Lane.moss_offset(moss, f, x)
	if is_nan(off) or bool(rules.get("oil_hold", false)):
		return
	if bool(rules.get("moss_hold", false)):
		if not held.any(func(h): return h.kind == "moss"): # noted once a roll
			held.append({"kind": "moss", "x": x, "f": f})
		return
	var travel := Vector3(body.linear_velocity.x, 0.0, body.linear_velocity.z)
	if body == ball:
		_moss_run += travel.length() * delta
	body.apply_central_force(-travel * Lane.MOSS_DRAG + Vector3((1.0 if off >= 0.0 else -1.0) * Lane.MOSS_SHED * body.mass, 0.0, 0.0))

## W20-6 (E18-C43): a splitting ball (`split`, the Splitter Ball) splits in two where it
## crosses its line (`at` m past the foul line, the arrows unless it says), unless the roll
## is already a gutter ball or the ball is off the lane there. The ball turns `angle`
## degrees to the left and a copy of it as far to the right, each keeping its speed and
## its spin (turned with it), each `mass` times the thrown ball's. The halves pass through
## each other, and through any pin the ball passes through. Deterministic; once a roll.
func _split() -> void:
	var params: Dictionary = _profile.split
	if -ball.global_position.z < float(params.get("at", SPLIT_F)):
		return
	_split_done = true
	if tracker.gutter or absf(ball.global_position.x) > Lane.LANE_HALF_WIDTH:
		return
	var turn := deg_to_rad(float(params.get("angle", 1.0)))
	var share := float(params.get("mass", 0.55))
	half = ball.duplicate() as RigidBody3D
	half.name = "BallHalf"
	var material := _material(_riders[0].zone, Lane.BALL_BOUNCE)
	half.physics_material_override = material
	half.mass = ball.mass * share
	ball.mass = ball.mass * share
	half.transform = ball.transform
	add_child(half, true)
	_tokens[half.get_instance_id()] = "ball"
	half.linear_velocity = ball.linear_velocity.rotated(Vector3.UP, -turn)
	half.angular_velocity = ball.angular_velocity.rotated(Vector3.UP, -turn)
	ball.linear_velocity = ball.linear_velocity.rotated(Vector3.UP, turn)
	ball.angular_velocity = ball.angular_velocity.rotated(Vector3.UP, turn)
	half.add_collision_exception_with(ball)
	ball.add_collision_exception_with(half)
	for position in pins:
		if ball.get_collision_exceptions().has(pins[position]): # a phantom or phased pin
			half.add_collision_exception_with(pins[position])
	var first: Dictionary = _riders[0]
	_riders.append({"body": half, "material": material, "zone": first.zone, "mirrored": first.mirrored, "last_f": first.last_f, "slag_hit": first.slag_hit.duplicate(),
		"thorn_f": first.thorn_f, "thorn_hit": first.thorn_hit.duplicate()})
	tracker.split_ball()

## W20-6 (E18-C43): the roll's blasts, in the order they can happen in one tick:
## - at the first pin the ball meets (`contact_burst`, the ball's; the Spark Ball);
## - at a pin as it falls (its profile's `burst`, or `burst_spots`): once a frame across
##   them all (`fall_burst_used`), as the Fuse Pin's trigger says;
## - at the farthest pin a blast has felled, once that blast has felled `min` (Chain
##   Reaction's `chain_blast`), once a roll;
## - at the gutter's edge beside the standing pin nearest it, as a ball ruled a gutter
##   ball draws level with that pin (`gutter_burst`, the Shrapnel Coat), once a roll.
func _blasts() -> void:
	if not _contact_burst_done and _profile.has("contact_burst") and tracker.first_ball_pin != 0:
		_contact_burst_done = true
		_burst("contact", tracker.first_ball_pin, _profile.contact_burst)
	while _falls_seen < tracker.sequence.size():
		var position: int = tracker.sequence[_falls_seen]
		_falls_seen += 1
		var lineage := int(tracker.pins[position].blast)
		if lineage > 0:
			_felled_by[lineage].append(position)
			_chain(lineage)
		var fuse: Dictionary = physics.get("pins", {}).get(position, {}).get("burst", Dictionary(rules.get("burst_spots", {})).get(position, {}))
		if not fuse.is_empty() and not _fall_burst_done:
			_fall_burst_done = true
			_burst("fall", position, fuse)
	if not _gutter_burst_done and rules.has("gutter_burst") and tracker.gutter:
		_gutter_burst()

## One blast: every standing pin whose centre lies within `radius` of the blast's centre
## (the source pin's, or `at` for a point) gets one horizontal impulse of `impulse` N·s
## away from it. The tracker credits the pins it moved first to it.
func _burst(kind: String, source: int, params: Dictionary, at: Vector3 = Vector3.ZERO) -> void:
	var centre: Vector3 = pins[source].global_position if source != 0 else at
	var radius := float(params.get("radius", 0.3))
	var impulse := float(params.get("impulse", 0.6))
	var moved: Array = []
	var spots: Array = pins.keys()
	spots.sort()
	for position in spots:
		if position == source or bool(tracker.pins[position].fallen) or _braced.has(position) or _loose.has(position): # W20-9: a braced pin takes no blast
			continue
		var body: RigidBody3D = pins[position]
		var away := Vector3(body.global_position.x - centre.x, 0.0, body.global_position.z - centre.z)
		if away.length() > radius:
			continue
		var push := away.normalized() if away.length() > 1e-6 else Vector3(0.0, 0.0, -1.0) # straight back when it is the centre
		body.apply_central_impulse(push * impulse)
		moved.append(position)
	blasts.append({"kind": kind, "source_position": source, "moved": moved, "x": centre.x, "f": -centre.z, "radius": radius}) # radius: for its ring (W20-16)
	_felled_by[blasts.size()] = []
	tracker.blast(blasts.size(), source, moved)

## Chain Reaction: blast `lineage` has felled enough; one more at the farthest of its pins.
func _chain(lineage: int) -> void:
	if _chain_done or not rules.has("chain_blast"):
		return
	var params: Dictionary = rules.chain_blast
	var felled: Array = _felled_by[lineage]
	if felled.size() < int(params.get("min", 3)):
		return
	_chain_done = true
	var from := Vector2(float(blasts[lineage - 1].x), float(blasts[lineage - 1].f))
	var far := 0
	var best := -1.0
	for position in felled:
		var at: Vector3 = pins[position].global_position
		var reach := Vector2(at.x, -at.z).distance_to(from)
		if reach > best + 1e-9:
			best = reach
			far = position
	_burst("chain", far, params)

## The Shrapnel Coat: the blast's point is the gutter's edge on the ball's side, level
## with the standing pin nearest that edge; it waits for the ball to draw level with it
## (or to stop). No standing pin, no blast.
func _gutter_burst() -> void:
	var side := 1.0 if ball.global_position.x >= 0.0 else -1.0
	var edge := side * Lane.LANE_HALF_WIDTH
	var nearest := 0
	var gap := INF
	var spots: Array = pins.keys()
	spots.sort()
	for position in spots:
		if bool(tracker.pins[position].fallen):
			continue
		var reach: float = absf(pins[position].global_position.x - edge)
		if reach < gap - 1e-9:
			gap = reach
			nearest = position
	if nearest == 0:
		_gutter_burst_done = true
		return
	var f: float = -pins[nearest].global_position.z
	if -ball.global_position.z < f and not tracker.ball_done:
		return
	_gutter_burst_done = true
	_burst("gutter", 0, rules.gutter_burst, Vector3(edge, 0.0, -f))

## Phasing (E18-C35): before the ball first meets a pin, the pin its path reaches within
## the next few steps is made one it passes through: no force either way, so the ball
## never knocks it down (other pins still can). Deterministic; once per roll.
func _phase(delta: float) -> void:
	if phased != 0 or not bool(rules.get("phase_first", false)):
		return
	var from := Vector2(ball.global_position.x, ball.global_position.z)
	var travel := Vector2(ball.linear_velocity.x, ball.linear_velocity.z) * delta * PHASE_LOOKAHEAD
	var reach := Lane.BALL_RADIUS + Lane.PIN_BELLY_RADIUS + PHASE_GAP
	var best := 0
	var best_t := INF
	for position in pins:
		var body: RigidBody3D = pins[position]
		if ball.get_collision_exceptions().has(body):
			continue
		var at := Vector2(body.global_position.x, body.global_position.z)
		var t := 0.0 if travel.length_squared() < 1e-12 else clampf((at - from).dot(travel) / travel.length_squared(), 0.0, 1.0)
		if (from + travel * t).distance_to(at) <= reach and t < best_t:
			best_t = t
			best = position
	if best != 0:
		phased = best
		ball.add_collision_exception_with(pins[best])
		if half != null:
			half.add_collision_exception_with(pins[best])

## Hard Hat (W20-9): a braced pin is let go the step before the ball (or the split
## ball's second half) would reach it, as phasing looks ahead, so the ball meets a pin
## that moves; until then it is fixed and other pins and blasts bounce off it. While it
## is loose and the ball has not touched it, the pins in motion pass through it (a pair
## kept apart stays apart for the roll, so nothing jumps). A loose pin the ball has not
## touched is fixed again once neither ball is about to reach it and it is at rest, so
## a near miss leaves it braced. Deterministic.
func _unbrace(delta: float) -> void:
	if _braced.is_empty() and _loose.is_empty():
		return
	var reach := ball_radius() + Lane.PIN_BELLY_RADIUS + PHASE_GAP
	var near := {}
	for body in [ball, half]:
		if body == null:
			continue
		var from := Vector2(body.global_position.x, body.global_position.z)
		var travel := Vector2(body.linear_velocity.x, body.linear_velocity.z) * delta * PHASE_LOOKAHEAD
		for position in _braced.keys() + _loose.keys():
			var pin: RigidBody3D = pins[position]
			var at := Vector2(pin.global_position.x, pin.global_position.z)
			var t := 0.0 if travel.length_squared() < 1e-12 else clampf((at - from).dot(travel) / travel.length_squared(), 0.0, 1.0)
			if (from + travel * t).distance_to(at) <= reach and (not _sticky.has(position) or _square(from, travel, at)):
				near[position] = true
	var spots: Array = _braced.keys() + _loose.keys()
	spots.sort()
	for position in spots:
		var pin: RigidBody3D = pins[position]
		if _braced.has(position):
			if near.has(position):
				pin.freeze = false
				_braced.erase(position)
				_loose[position] = true
		elif tracker.pins[position].cause == "ball" or bool(tracker.pins[position].fallen):
			_loose.erase(position) # in play now
		elif not near.has(position) and pin.linear_velocity.length() < Tracker.QUIET_LINEAR and pin.angular_velocity.length() < Tracker.QUIET_ANGULAR:
			pin.freeze = true # the ball missed it: braced again
			_loose.erase(position)
			_braced[position] = true
	var all: Array = pins.keys()
	all.sort()
	for position in _loose.keys(): # the pins in motion pass through a loose pin
		for other in all:
			var pair := Vector2i(mini(position, other), maxi(position, other))
			if other != position and not _braced.has(other) and not _apart.has(pair):
				pins[position].add_collision_exception_with(pins[other])
				_apart[pair] = true

## W21-2 (honey): whether a ball at `from` moving along `travel` is lined up on a pin at
## `at`: its line passes within the honey's reach of the pin's centre.
func _square(from: Vector2, travel: Vector2, at: Vector2) -> bool:
	return travel.length_squared() > 1e-12 and absf(travel.normalized().cross(at - from)) <= float(rules.get("honey_reach", HONEY_REACH))

## W21-2: a honeyed pin nothing has freed yet, for its look.
func honeyed(position: int) -> bool:
	return position in Array(rules.get("sticky", [])).map(func(p): return int(p)) if state in ["ready", "committed"] else _sticky.has(position) and not bool(tracker.pins[position].fallen)

## W21-2 (vines): topples each pin the tracker's ties pulled down, toward the pin that
## fell, free of honey and of Hard Hat; what it meets on the way down is its own.
func _yank() -> void:
	for pull in tracker.pulled:
		var pin: RigidBody3D = pins[pull[0]]
		var toward: Vector3 = pins[pull[1]].global_position - pin.global_position
		toward.y = 0.0
		_braced.erase(pull[0])
		_loose.erase(pull[0])
		_sticky.erase(pull[0])
		pin.freeze = false
		pin.apply_impulse((toward.normalized() if toward.length() > 1e-6 else Vector3(0.0, 0.0, -1.0)) * pin.mass * VINE_SPEED, pin.global_transform.basis.y * VINE_HEIGHT)
	tracker.pulled.clear()

## Whether a pin still waits for the ball (Hard Hat): braced, or let go just ahead of it.
func braced(position: int) -> bool:
	return bool(rules.get("braced", false)) and (state in ["ready", "committed"] or _braced.has(position) or _loose.has(position))

## Brass Inlay (E18-C29): on the strip the brass wipes the ball's side spin away (the
## spin about its line of travel), so it runs straight from there; its forward roll is
## kept. A ball that meets every lane as House Oil is untouched.
func _inlay(rider: Dictionary, delta: float) -> void:
	var body: RigidBody3D = rider.body
	if bool(rules.get("oil_hold", false)) or not Lane.on_inlay(lane_condition, -body.global_position.z, body.global_position.x):
		return
	var travel := Vector3(body.linear_velocity.x, 0.0, body.linear_velocity.z)
	if travel.length() < 0.01:
		return
	var axis := travel.normalized()
	var side := body.angular_velocity.dot(axis)
	body.angular_velocity -= axis * side * (1.0 - exp(-Lane.INLAY_SPIN_DRAIN * delta))

func observe() -> Dictionary:
	var contacts := {}
	for position in pins:
		contacts[position] = []
	for token in touching(ball):
		if typeof(token) == TYPE_INT:
			contacts[token].append("ball")
	if half != null: # W20-6: the second half is the roll's ball too
		for token in touching(half):
			if typeof(token) == TYPE_INT:
				contacts[token].append("ball")
	for position in pins:
		for token in touching(pins[position]):
			contacts[position].append(token)
			if typeof(token) == TYPE_INT:
				contacts[token].append(position)
	for position in _braced.keys() + _loose.keys():
		contacts[position] = contacts[position].filter(func(token): return token is String and token == "ball") # W20-9: only the ball moves a braced pin
	var seen := {}
	for position in pins:
		var pin: RigidBody3D = pins[position]
		var up := pin.global_transform.basis.y.normalized()
		var base := pin.global_position
		seen[position] = {"tilt": rad_to_deg(acos(clampf(up.dot(Vector3.UP), -1.0, 1.0))), "x": base.x, "y": base.y, "f": -base.z,
			"linear": pin.linear_velocity.length(), "angular": pin.angular_velocity.length(), "contacts": contacts[position]}
	var at := ball.global_position
	var seen_all := {"ball": {"x": at.x, "y": at.y, "f": -at.z, "speed": ball.linear_velocity.length()}, "pins": seen}
	if half != null:
		var other := half.global_position
		seen_all["second"] = {"x": other.x, "y": other.y, "f": -other.z, "speed": half.linear_velocity.length()}
	return seen_all

## Contacts that carried impulse in the last step. Jolt also reports speculative
## contacts up to 2 cm apart; those are near misses, not touches.
func touching(body: RigidBody3D) -> Array:
	var direct := PhysicsServer3D.body_get_direct_state(body.get_rid())
	var found: Array = []
	for index in direct.get_contact_count():
		if direct.get_contact_impulse(index).length() > CONTACT_IMPULSE:
			found.append(_tokens.get(direct.get_contact_collider_id(index), "static"))
	return found

func _notification(what: int) -> void:
	# An uncommitted ball is not our child, so free it with the lane.
	if what == NOTIFICATION_PREDELETE and ball and ball.get_parent() == null:
		ball.free()

func _finish() -> void:
	state = "finished"
	var fallen: Array = tracker.sequence.duplicate()
	fallen.sort()
	var survivors: Array = []
	for position in tracker.standing():
		var base: Vector3 = pins[position].global_position
		survivors.append({"position": position, "x": base.x, "f": -base.z})
	if tracker.gutter: # respotted where they stood, but for what a blast felled (W20-6)
		survivors = _rack_in.filter(func(e): return int(e.position) not in fallen).map(func(e): return e.duplicate(true))
	var final_state := {}
	for position in pins:
		var body: RigidBody3D = pins[position]
		final_state[str(position)] = _pose(body)
	final_state["ball"] = _pose(ball)
	if half != null:
		final_state["ball_2"] = _pose(half) # W20-6: the split ball's second half
	report = {
		"launch": launch.duplicate(true),
		"roll_result": {"schema_version": 1, "launch_id": launch.launch_id, "ball_id": launch.ball_id, "roll_index": launch.roll_index,
			"fallen_positions": fallen, "accuracy": Lane.grade_accuracy(tracker.target_crossed, tracker.target_offset() - launch.target_x, launch.ring_radius, float(rules.get("zone_scale", 1.0)))},
		"knockdown_log": {"schema_version": 1, "launch_id": launch.launch_id, "ball_id": launch.ball_id, "roll_index": launch.roll_index,
			"knockdowns": tracker.knockdowns(), "standing": tracker.standing(), "gutter": tracker.gutter, "voided_positions": tracker.voided, "target_crossed": tracker.target_crossed,
			"target_offset": tracker.target_offset(), "settle": tracker.settle, "ticks": tracker.tick},
		"rack_after": {"schema_version": 1, "standing": resolve_overlaps(survivors)},
		"final_state": final_state,
	}
	if tracker.rebounded:
		report.knockdown_log["rebounded"] = true # only when it happened: older logs stay as they were
	if tracker.left_side:
		report.knockdown_log["left_side"] = true # likewise only when true
	if phased != 0:
		report.knockdown_log["phased"] = phased # E18-C35: the pin the ball passed through
	if bool(rules.get("braced", false)):
		report.knockdown_log["braced"] = true # W20-9 (Hard Hat): only the ball could knock a pin down
	var stuck: Array = rules.get("sticky", []).filter(func(p): return pins.has(int(p)))
	if not stuck.is_empty() and not bool(rules.get("honey_off", false)):
		report.knockdown_log["honeyed"] = stuck.map(func(p): return int(p)) # W21-2: the pins honey held this roll
	if lane_condition == Lane.GHOST_LINE:
		report["ghost_path"] = _path.duplicate() # E18-C34: the next roll's Ghost Line
	if lane_condition == Lane.SLAG_HEAP:
		report["slag_hits"] = _slag_hit.duplicate() # E18-C41: the lumps this roll crossed
	if lane_condition == Lane.THORNS:
		report["thorn_hits"] = _thorn_hit.duplicate() # E18-C49: the clumps this roll met
	if lane_condition == Lane.WIND:
		report["wind"] = wind # E18-C49: the wind it was thrown in
	if lane_condition == Lane.MOSS:
		report["moss_path"] = _moss_path.duplicate() # E18-C49: the strip it leaves, and how far it ran on earlier ones (m)
		report["moss_run"] = snappedf(_moss_run, 0.01)
	# W20-6 (E18-C43), each only when it happened: the blasts, the thrown ball's mass
	# against the House ball's, and the split.
	if not blasts.is_empty():
		report.knockdown_log["blasts"] = blasts.map(func(b): return {"kind": b.kind, "source_position": b.source_position, "moved": b.moved.duplicate()})
	if absf(thrown_mass - 1.0) > 1e-9:
		report.knockdown_log["mass"] = snappedf(thrown_mass, 0.0001)
	if half != null:
		report.knockdown_log["split"] = true
		half.freeze = true
	for position in pins:
		pins[position].freeze = true
	ball.freeze = true
	roll_finished.emit(report.duplicate(true))

static func _pose(body: Node3D) -> Array:
	var q := body.global_transform.basis.get_rotation_quaternion()
	var p := body.global_position
	return [p.x, p.y, p.z, q.x, q.y, q.z, q.w]

## W21-2 (regrowth): the rack roll 1 left with these fallen pins standing in their home
## spots again, any that would touch a survivor set apart.
static func regrow(rack: Dictionary, spots: Array) -> Dictionary:
	var out := rack.duplicate(true)
	for spot in spots:
		var at := Lane.spot(int(spot))
		out.standing.append({"position": int(spot), "x": at.x, "f": at.y})
	out.standing = resolve_overlaps(out.standing)
	return out

## Pinsetter rule: survivors are re-spotted upright at their base. Deterministically
## separates any pair that would interpenetrate when set upright.
static func resolve_overlaps(standing: Array) -> Array:
	var result: Array = standing.duplicate(true)
	result.sort_custom(func(a, b): return a.position < b.position)
	for _pass in 4:
		for i in result.size():
			for j in range(i + 1, result.size()):
				var a := Vector2(result[i].x, result[i].f)
				var b := Vector2(result[j].x, result[j].f)
				var gap := a.distance_to(b)
				if gap < SEPARATION:
					var axis := Vector2.RIGHT if gap < 1e-9 else (b - a) / gap
					var push := axis * (SEPARATION - gap) * 0.5
					result[i].x = a.x - push.x
					result[i].f = a.y - push.y
					result[j].x = b.x + push.x
					result[j].f = b.y + push.y
	return result
