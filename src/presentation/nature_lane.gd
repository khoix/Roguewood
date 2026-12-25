extends MultiMeshInstance3D
## E18-C49: what grows and blows on Nature's lanes, drawn in code over their finishes
## (assets/leagues/nature/lane.gdshader). Cosmetic: no collision, physics or scoring.
## - Thorns: a bramble stands on every clump (show_thorns): a leafy
##   green mound under arched canes with long pale thorns and wild roses, as wide as the
##   stretch that catches a ball, so it reads from the foul line (owner, 2026-12-25).
## - Moss: a strip painted into the finish for every earlier line (show_moss).
## - Wind: this node, dry leaves blowing low across the lane the way the wind does, faster
##   the stronger it is; they lie still under Reduced Motion.
const Lane = preload("res://src/simulation/lane_spec.gd")
const CANES := 4
const ROSES := 2
const SPIKES := 14
const LEAVES := 16
const LEAF_SPAN := 1.7 # m across the lane and a little past its edges, where a leaf comes round again
const MOUND := Color(0.2, 0.46, 0.13)
const MOUND_LIGHT := Color(0.5, 0.82, 0.24)
const CANE := Color(0.36, 0.15, 0.1)
const CANE_TIP := Color(0.56, 0.3, 0.16)
const THORN := Color(0.93, 0.85, 0.66)
const ROSE := Color(0.95, 0.27, 0.42)
const LEAF_COLOURS := [Color(0.86, 0.47, 0.14), Color(0.78, 0.29, 0.12), Color(0.9, 0.68, 0.22), Color(0.55, 0.6, 0.2)]

static var _brambles := {} # the last match's clumps -> their mesh (one build a match)
static var _bramble_look: StandardMaterial3D
static var _leaf_look: StandardMaterial3D

## The surface meshes a lane finish dresses, each with its own copy of the finish.
static func _finish(lane_world: Node3D, condition: String) -> Array:
	var out: Array = []
	var body := lane_world.get_node_or_null("Lane")
	for child in body.get_children() if body != null else []:
		if child is MeshInstance3D and child.material_override is ShaderMaterial and String(child.get_meta("lane_visual", "")) == "lane_visual." + condition:
			child.material_override = child.material_override.duplicate()
			out.append(child.material_override)
	return out

static func _look(sided: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	material.metallic_specular = 0.1
	if sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

## The Thorns' clumps this match ({x, f, r}) on a lane their finish dresses. True when shown.
static func show_thorns(lane_world: Node3D, clumps: Array) -> bool:
	if clumps.is_empty():
		return false
	var finishes := _finish(lane_world, Lane.THORNS)
	for finish in finishes:
		for key in ["x", "f", "r"]:
			finish.set_shader_parameter("thorn_" + key, PackedFloat32Array(clumps.map(func(c): return float(c[key]))))
		finish.set_shader_parameter("thorn_count", clumps.size())
	if finishes.is_empty():
		return false
	var key := hash(clumps)
	if not _brambles.has(key):
		_brambles = {key: _bramble_mesh(clumps)}
	if _bramble_look == null:
		_bramble_look = _look(true)
	var brambles := MeshInstance3D.new()
	brambles.name = "Brambles"
	brambles.mesh = _brambles[key]
	brambles.material_override = _bramble_look
	lane_world.add_child(brambles)
	return true

static func _bramble_mesh(clumps: Array) -> ArrayMesh:
	var made := {"at": PackedVector3Array(), "normal": PackedVector3Array(), "color": PackedColorArray()}
	for clump in clumps:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([clump.x, clump.f])
		var centre := Lane.world(float(clump.x), float(clump.f))
		var r := float(clump.r) * 1.2
		_mound(made, rng, centre, r)
		for i in CANES: # arched canes, end to end across the clump, each turned from the last
			var turn := PI * i / CANES + rng.randf_range(-0.2, 0.2)
			var out := Vector3(cos(turn), 0.0, sin(turn)) * r
			_cane(made, rng, centre - out, centre + Vector3(0.0, r * rng.randf_range(2.6, 3.6), 0.0), centre + out * rng.randf_range(0.8, 1.0))
		for i in SPIKES: # the thorns that make it read as one: all round, long and pale
			var turn := TAU * i / SPIKES + rng.randf_range(-0.15, 0.15)
			var out := (Vector3(cos(turn), 0.0, sin(turn)) + Vector3.UP * rng.randf_range(0.35, 1.5)).normalized()
			_spike(made, centre + Vector3(0.0, r * 0.25, 0.0) + out * r * 0.8, out, r * rng.randf_range(0.75, 1.05))
		for i in ROSES:
			var turn := TAU * i / ROSES + rng.randf_range(0.0, 1.2) # on the mound's shoulders
			_rose(made, centre + Vector3(cos(turn) * r * 0.75, r * rng.randf_range(0.8, 1.25), sin(turn) * r * 0.75))
	return _mesh(made)

static func _mesh(made: Dictionary) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = made.at
	arrays[Mesh.ARRAY_NORMAL] = made.normal
	arrays[Mesh.ARRAY_COLOR] = made.color
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## The leafy mound a clump's canes grow from: a lumpy dome, light and dark by the facet.
static func _mound(made: Dictionary, rng: RandomNumberGenerator, centre: Vector3, r: float) -> void:
	const AROUND := 9
	const RISE := [[1.0, 0.0], [1.0, 0.45], [0.74, 1.0], [0.0, 1.3]] # [out, up], in r
	var rings: Array = []
	for step in RISE:
		var ring: Array = []
		for k in AROUND:
			var out := Vector3(cos(TAU * k / AROUND), 0.0, sin(TAU * k / AROUND))
			ring.append(centre + out * r * float(step[0]) * rng.randf_range(0.88, 1.08) + Vector3(0.0, r * float(step[1]), 0.0))
		rings.append(ring)
	for i in RISE.size() - 1:
		for k in AROUND:
			var n := (k + 1) % AROUND
			for face in [[rings[i][k], rings[i + 1][n], rings[i + 1][k]], [rings[i][k], rings[i][n], rings[i + 1][n]]]:
				var color := MOUND.lerp(MOUND_LIGHT, rng.randf() * (0.35 + 0.3 * i))
				var normal: Vector3 = ((face[0] + face[1] + face[2]) / 3.0 - centre).normalized().lerp(Vector3.UP, 0.6).normalized() # light, like leaves
				for corner in face:
					_point(made, corner, normal, color)

## One arched cane: a four-sided tube along a curve, thickest at its foot, with long pale
## thorns standing out from its back.
static func _cane(made: Dictionary, rng: RandomNumberGenerator, from: Vector3, top: Vector3, to: Vector3) -> void:
	const STEPS := 7
	var last: Array = []
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var at := from.lerp(top, t).lerp(top.lerp(to, t), t)
		var along := (top.lerp(to, t) - from.lerp(top, t)).normalized()
		var side := along.cross(Vector3.UP).normalized()
		var up := side.cross(along).normalized()
		var color := CANE.lerp(CANE_TIP, t)
		var ring: Array = []
		for k in 4:
			var out := side * cos(TAU * k / 4.0) + up * sin(TAU * k / 4.0)
			ring.append([at + out * lerpf(0.02, 0.012, t), out, color])
		if not last.is_empty():
			for k in 4:
				var n := (k + 1) % 4
				for corner in [last[k], ring[n], ring[k], last[k], last[n], ring[n]]:
					_point(made, corner[0], corner[1], corner[2])
		last = ring
		if i % 2 == 1:
			var out := (up + side * rng.randf_range(-0.7, 0.7)).normalized()
			for wide in [along, side]:
				for corner in [at + wide * 0.016, at - wide * 0.016, at + out * rng.randf_range(0.06, 0.09)]:
					_point(made, corner, up, THORN)

## One thorn standing `long` out of the mound along `out`: a three-sided point.
static func _spike(made: Dictionary, from: Vector3, out: Vector3, long: float) -> void:
	const HALF := 0.016
	var side := out.cross(Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT).normalized()
	var up := side.cross(out).normalized()
	var foot := range(3).map(func(k): return from + (side * cos(TAU * k / 3.0) + up * sin(TAU * k / 3.0)) * HALF)
	for k in 3:
		for corner in [foot[k], foot[(k + 1) % 3], from + out * long]:
			_point(made, corner, Vector3.UP, THORN)

## A small wild rose, eight faces round.
static func _rose(made: Dictionary, at: Vector3) -> void:
	const R := 0.036
	var poles := [Vector3.UP, Vector3.DOWN]
	for k in 4:
		var a := Vector3(cos(TAU * k / 4.0), 0.0, sin(TAU * k / 4.0))
		var b := Vector3(cos(TAU * (k + 1) / 4.0), 0.0, sin(TAU * (k + 1) / 4.0))
		for pole in poles:
			for corner in [a, b, pole]:
				_point(made, at + corner * R, corner, ROSE)

static func _point(made: Dictionary, at: Vector3, normal: Vector3, color: Color) -> void:
	made.at.append(at)
	made.normal.append(normal)
	made.color.append(color)

## The Moss's strips (the match's earlier lines) painted into the finish. True when shown.
static func show_moss(lane_world: Node3D, strips: Array) -> bool:
	if strips.is_empty():
		return false
	var finishes := _finish(lane_world, Lane.MOSS)
	if finishes.is_empty():
		return false
	var map := ImageTexture.create_from_image(moss_image(strips))
	for finish in finishes:
		finish.set_shader_parameter("moss_map", map)
	return true

## The strips as a picture of the moss's stretch: the lane across, 10 to 45 ft up.
static func moss_image(strips: Array) -> Image:
	const WIDE := 128
	const TALL := 128
	var image := Image.create(WIDE, TALL, false, Image.FORMAT_L8)
	var half := Lane.MOSS_HALF_WIDTH / (Lane.LANE_HALF_WIDTH * 2.0) * WIDE
	for path in strips:
		for y in TALL:
			var at := float(y) / (TALL - 1) * (Lane.moss_samples() - 1)
			var i := mini(int(at), Lane.moss_samples() - 2)
			if i + 1 >= path.size():
				break
			var x: float = (lerpf(float(path[i]), float(path[i + 1]), at - i) / (Lane.LANE_HALF_WIDTH * 2.0) + 0.5) * WIDE
			for px in range(maxi(int(x - half * 1.6), 0), mini(int(x + half * 1.6) + 1, WIDE)):
				var grown := clampf(1.0 - (absf(px + 0.5 - x) - half * 0.55) / (half * 0.9), 0.0, 1.0)
				if grown > image.get_pixel(px, y).r:
					image.set_pixel(px, y, Color(grown, grown, grown))
	return image

# --- The Wind's leaves ----------------------------------------------------------

var wind: Callable # -> m/s², + to the bowler's right (ThrowLab.wind_now)
var reduced: Callable # -> true under Reduced Motion
var _leaves: Array = []
var _time := 0.0

## Leaves blowing across a Wind lane; null on any other.
static func show_wind(lane_world: Node3D, blows: Callable, still: Callable) -> MultiMeshInstance3D:
	if String(lane_world.lane_condition) != Lane.WIND:
		return null
	var leaves: MultiMeshInstance3D = load("res://src/presentation/nature_lane.gd").new()
	leaves.name = "WindLeaves"
	leaves.wind = blows
	leaves.reduced = still
	lane_world.add_child(leaves)
	return leaves

func _ready() -> void:
	if _leaf_look == null:
		_leaf_look = _look(true)
	material_override = _leaf_look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _leaf_mesh()
	multimesh.instance_count = LEAVES
	var rng := RandomNumberGenerator.new()
	rng.seed = 49
	for i in LEAVES:
		_leaves.append({"x": rng.randf_range(-0.5, 0.5) * LEAF_SPAN, "f": lerpf(3.0, 16.0, (i + rng.randf()) / LEAVES), "pace": rng.randf_range(0.75, 1.3), "phase": rng.randf() * TAU,
			"size": rng.randf_range(1.5, 2.2)})
		multimesh.set_instance_color(i, LEAF_COLOURS[i % LEAF_COLOURS.size()])
	_place()

static func _leaf_mesh() -> ArrayMesh:
	var made := {"at": PackedVector3Array(), "normal": PackedVector3Array(), "color": PackedColorArray()}
	var rim := [Vector3(0, 0, -0.045), Vector3(0.02, 0.006, -0.012), Vector3(0.014, 0.004, 0.022), Vector3(0, 0, 0.04), Vector3(-0.014, 0.004, 0.022), Vector3(-0.02, 0.006, -0.012)]
	for i in range(1, rim.size() - 1):
		for corner in [rim[0], rim[i], rim[i + 1]]:
			_point(made, corner, Vector3.UP, Color.WHITE)
	return _mesh(made)

func _process(delta: float) -> void:
	if not wind.is_valid() or bool(reduced.call()):
		return
	_time += delta
	var blows: float = wind.call()
	for leaf in _leaves: # as they look to be blown, not a physical speed
		leaf.x = wrapf(leaf.x + blows * 9.0 * leaf.pace * delta, -LEAF_SPAN * 0.5, LEAF_SPAN * 0.5)
	_place()

func _place() -> void:
	for i in _leaves.size():
		var leaf: Dictionary = _leaves[i]
		var tumble: float = _time * 3.2 * leaf.pace + leaf.phase
		var lift := 0.018 + 0.05 * absf(sin(tumble * 0.7))
		var turned := Basis(Vector3.UP, leaf.phase + _time * 0.9) * Basis(Vector3.RIGHT, 0.5 * sin(tumble))
		multimesh.set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * leaf.size), Lane.world(leaf.x, leaf.f, lift)))
