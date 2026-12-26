extends Node
## E22-L07 (W21-15): what Nature leaves on a pin, drawn on the pin itself so it reads from
## the foul line. Cosmetic: no collision, physics or scoring; the lab's own record (the
## roll's rules, `frame_leave`) is read and never written.
## - Honey: an amber coat runs down from the head of every honeyed pin (LaneWorld.honeyed).
##   A pin knocked down takes its honey with it.
## - Regrown: a pin that grew back before roll 2 stands in moss with two leaves on its head.
## - Vines: a vine winds up each of two tied pins and hangs between them until one is down
##   the pit (the Tanglevine).
## W21-18: how far an item has come shows on it too. An Orchard Pin wears the season (an
## Evergreen one its Autumn), a Cicada Pin's husk opens with each fall, a Heartwood Ball
## has a ring for each year, an Acorn Ball darkens as it gains mass; and each modification's
## mark (assets/items/nature/nature_mark.gd) shows its state: how high the Ivy has climbed,
## honey in the Honey Jar, Harvest Edge in Autumn, the neighbour a Graft was cut from.
## Everything is still, so Reduced Motion changes nothing. (The bees' flight and new growth
## rising are nature_items': `waiting` holds back a coat until its bee lands.)
const Lane = preload("res://src/simulation/lane_spec.gd")
const SEGMENTS := 20
const HONEY := 0
const MOSS := 1
const VINE := 2
const COATS := {HONEY: ["Honey", 0.0045], MOSS: ["Regrown", 0.004], VINE: ["Vine", 0.0065]} # name, thickness (m)
const LEAF := Color(0.42, 0.72, 0.22)
const LEAF_DARK := Color(0.20, 0.44, 0.13)
const STEM := Color(0.24, 0.40, 0.12)
const TIED_AT := 0.255 # the height on each pin the strand hangs from, its neck
const STRAND := 0.011 # half the strand's width
const LINKS := 14
const ACORN := [0.85, 1.5] # its mass at first and at most (content/catalogue.json)
const Assets = preload("res://src/presentation/item_assets.gd")
const Rules = preload("res://src/rules/rival_rules.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const COAT := "shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform int kind = 0;
varying vec3 at;
void vertex() { at = VERTEX; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 p = floor(at / 0.003) * 0.003;
	float turn = atan(p.z, p.x);
	float strip = floor((turn + 3.1416) / 6.2832 * 11.0);
	if (kind == 0) { // honey: a glossy cap, runs of different lengths, a bead at each end
		float run = 0.235 - 0.125 * hash(vec2(strip, 3.0)) - 0.035 * sin(turn * 2.0);
		float across = abs(fract((turn + 3.1416) / 6.2832 * 11.0) - 0.5);
		float foot = run + across * across * 0.16;
		if (p.y < foot) discard;
		ALBEDO = mix(vec3(0.93, 0.52, 0.05), vec3(1.0, 0.76, 0.18), clamp((p.y - foot) / 0.12, 0.0, 1.0));
		if (p.y < foot + 0.014) ALBEDO = vec3(0.80, 0.36, 0.02);
		if (across < 0.13 && p.y < foot + 0.06 && p.y > foot + 0.02) ALBEDO = vec3(1.0, 0.92, 0.60);
		EMISSION = ALBEDO * 0.22;
		ROUGHNESS = 0.12;
	} else if (kind == 1) { // regrown: moss up from the deck
		float top = 0.075 + 0.035 * hash(vec2(strip, 8.0)) + 0.015 * sin(turn * 3.0);
		if (p.y > top) discard;
		ALBEDO = mix(vec3(0.16, 0.34, 0.09), vec3(0.45, 0.68, 0.22), hash(floor(vec2(turn * 9.0, p.y * 190.0))) * 0.7 + p.y * 2.0);
		if (p.y > top - 0.008) ALBEDO = vec3(0.62, 0.84, 0.34);
		EMISSION = ALBEDO * 0.10;
		ROUGHNESS = 0.95;
	} else { // a vine: one stem winding up the pin, a leaf at every half turn
		float climb = fract(p.y / 0.105 - turn / 6.2832);
		float edge = abs(climb - 0.5);
		float leaf = abs(fract(turn / 6.2832 * 3.0 + p.y * 7.0) - 0.5);
		if (p.y < 0.012 || p.y > 0.30 || edge > 0.10 + max(0.0, 0.20 - leaf * 1.3)) discard;
		ALBEDO = edge < 0.07 ? vec3(0.22, 0.38, 0.10) : vec3(0.42, 0.72, 0.22);
		if (edge < 0.02) ALBEDO = vec3(0.60, 0.80, 0.36);
		EMISSION = ALBEDO * 0.12;
		ROUGHNESS = 0.8;
	}
}
"
static var _aged := {} # item and how far it has come -> its in-play material
static var _looks := {} # coat -> its material
static var _shells := {} # thickness -> its mesh, just outside the pin's own profile
static var _sprig: ArrayMesh
static var _leafy: StandardMaterial3D
var lab: Control
var strands: Array = [] # {a, b, reach, mesh}: a tie on show, following its two pins
var waiting := {} # honeyed spots whose bee is still in the air (nature_items)
var _lane_id := 0

func _ready() -> void: name = "NatureGrowth"

func _process(_delta: float) -> void:
	var lane: Node3D = lab.lane
	if lane == null or not is_instance_valid(lane):
		return
	if _lane_id != lane.get_instance_id():
		_lane_id = lane.get_instance_id()
		strands.clear() # the old lane took its meshes with it
	if lane.state in ["ready", "committed"]:
		if lab.run != null: _come_along(lane)
		var grown: Array = Array(lab.frame_leave.get("regrown", [])).map(func(p): return int(p))
		var ties: Array = Array(lane.rules.get("vines", [])).filter(func(t): return lane.pins.has(int(t[0])) and lane.pins.has(int(t[1])))
		var tied := {}
		for tie in ties:
			for spot in tie: tied[int(spot)] = true
		for spot in lane.pins:
			var pin: Node3D = lane.pins[spot]
			coat(pin, HONEY, not bool(lane.rules.get("honey_off", false)) and lane.honeyed(spot) and not waiting.has(spot))
			coat(pin, MOSS, spot in grown)
			coat(pin, VINE, tied.has(spot))
		if ties.size() != strands.size():
			for strand in strands: strand.mesh.queue_free()
			strands.clear()
			for tie in ties:
				var pair := [lane.pins[int(tie[0])], lane.pins[int(tie[1])]]
				var holder := MeshInstance3D.new()
				holder.name = "Strand"
				holder.mesh = ImmediateMesh.new()
				holder.material_override = _leaf_look()
				lane.add_child(holder)
				strands.append({"a": pair[0], "b": pair[1], "reach": pair[0].global_position.distance_to(pair[1].global_position), "mesh": holder})
	for strand in strands:
		_hang(strand)

## Each item's own growth, and each modification's state, on this lane's pins and ball.
func _come_along(lane: Node3D) -> void:
	var season := Seasons.ORDER.find(lab.season())
	var mods: Dictionary = {}
	if lab.run.rack.values().any(func(e): return String(e.get("mod", "")).begins_with("pin_mod.")):
		mods = Rules.frame_loadout(lab.active_rules(), lab.run.loadout(), lab.run.item).get("pin_mods", {})
	for spot in lane.pins:
		var pin: Node3D = lane.pins[spot]
		var entry: Dictionary = lab.run.rack.get(spot, {})
		match String(pin.get_meta("art_item_id", "")):
			"pin.orchard": wear(pin, "pin.orchard", 2.0 if mods.get(spot, "") == "pin_mod.evergreen" else float(season))
			"pin.cicada": wear(pin, "pin.cicada", float(int(entry.get("growth", 0)) % 4))
		var mark: Node = pin.get_node_or_null("ModificationOverlay")
		if mark == null: continue
		match String(mark.item_id):
			"pin_mod.ivy": mark.climb(mini(int(entry.get("rooted", 0)) if int(entry.get("root_spot", 0)) == spot else 0, 10) / 10.0)
			"pin_mod.honey_jar": mark.fill(lane.honeyed(spot) and not waiting.has(spot))
			"pin_mod.graft": mark.cut_from(String(lab.run.rack.get(int(lab.run.mod_links.get(spot, 0)), {}).get("item_id", "")))
	var card := String(lab.frame_cards.get(lab.roll_index, lab.armed_ball)) # the thrown card's, once it is thrown
	for ball in [lane.ball, lane.aim_ball]:
		if not is_instance_valid(ball): continue
		match String(ball.get_meta("art_item_id", "")):
			"ball.heartwood": wear(ball, "ball.heartwood", float(mini(lab.run.card_years(card), 10)))
			"ball.acorn": wear(ball, "ball.acorn", clampf(lab.run.card_strikes(card) * 0.05 / (ACORN[1] - ACORN[0]), 0.0, 1.0))
		var skin: Node = ball.get_node_or_null("ModificationOverlay")
		if skin != null and String(skin.item_id) == "ball_mod.harvest_edge": skin.glow(season == 2)

## The item's in-play look as far along as this one has come (`grown` in
## nature_identity.gdshader). The shared material is never changed: a card or another pin
## may show it.
static func look(item_id: String, grown: float) -> Material:
	var key := "%s:%.2f" % [item_id, grown]
	if not _aged.has(key):
		var base := Assets.slot(item_id, "in_play") as ShaderMaterial
		if base == null: return null
		_aged[key] = base.duplicate()
		_aged[key].set_shader_parameter("grown", grown)
	return _aged[key]

static func wear(body: Node3D, item_id: String, grown: float) -> void:
	var key := "%s:%.2f" % [item_id, grown]
	if body.get_meta("grown", "") == key and body.get_meta("grown_mesh").material_override == _aged.get(key): return
	for child in body.get_children():
		if child is MeshInstance3D:
			child.material_override = look(item_id, grown)
			body.set_meta("grown", key)
			body.set_meta("grown_mesh", child)
			return

## Puts a coat on a pin, or takes it off. Returns whether the pin wears it now.
static func coat(pin: Node3D, kind: int, on: bool) -> bool:
	var worn := pin.get_node_or_null(String(COATS[kind][0]))
	if on == (worn != null):
		return on
	if not on:
		pin.remove_child(worn)
		worn.queue_free()
		return false
	var shell := MeshInstance3D.new()
	shell.name = COATS[kind][0]
	shell.mesh = shell_mesh(float(COATS[kind][1]))
	shell.material_override = _look(kind)
	pin.add_child(shell)
	if kind == MOSS: # the new growth on its head
		var sprig := MeshInstance3D.new()
		sprig.name = "Sprig"
		sprig.mesh = _sprig_mesh()
		sprig.material_override = _leaf_look()
		sprig.position.y = Lane.PIN_HEIGHT - 0.006
		shell.add_child(sprig)
	return true

static func _look(kind: int) -> ShaderMaterial:
	if not _looks.has(kind):
		var material := ShaderMaterial.new()
		if _looks.is_empty():
			material.shader = Shader.new()
			material.shader.code = COAT
		else:
			material.shader = _looks.values()[0].shader
		material.set_shader_parameter("kind", kind)
		_looks[kind] = material
	return _looks[kind]

static func _leaf_look() -> StandardMaterial3D:
	if _leafy == null:
		_leafy = StandardMaterial3D.new()
		_leafy.vertex_color_use_as_albedo = true
		_leafy.cull_mode = BaseMaterial3D.CULL_DISABLED
		_leafy.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # a thin leaf reads whichever way it faces
	return _leafy

## A skin `out` metres off the pin's own profile.
static func shell_mesh(out: float) -> ArrayMesh:
	if not _shells.has(out):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var profile: Array = Lane.PIN_PROFILE.duplicate()
		profile.append([Lane.PIN_HEIGHT + out, 0.0])
		for ring in profile.size() - 1:
			for step in SEGMENTS:
				var corners: Array = []
				for corner in [[ring, step], [ring + 1, step], [ring + 1, step + 1], [ring, step + 1]]:
					var angle := TAU * float(corner[1]) / SEGMENTS
					var row: Array = profile[corner[0]]
					var radius: float = row[1] + (out if row[1] > 0.0 else 0.0)
					corners.append(Vector3(cos(angle) * radius, row[0], sin(angle) * radius))
				for index in [0, 2, 1, 0, 3, 2]:
					tool.set_smooth_group(0)
					tool.add_vertex(corners[index])
		tool.generate_normals()
		_shells[out] = tool.commit()
	return _shells[out]

## Two leaves on a short stem, as wide as the pin's belly.
static func _sprig_mesh() -> ArrayMesh:
	if _sprig == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for quad in [[Vector3(-0.004, 0, 0), Vector3(0.004, 0, 0), Vector3(0.004, 0.035, 0), Vector3(-0.004, 0.035, 0)]]:
			for index in [0, 1, 2, 0, 2, 3]:
				tool.set_color(STEM)
				tool.add_vertex(quad[index])
		for side: float in [-1.0, 1.0]:
			var root := Vector3(0.0, 0.03, 0.0)
			var tip := Vector3(side * 0.072, 0.068, 0.012)
			var below := Vector3(side * 0.045, 0.026, 0.01)
			var above := Vector3(side * 0.028, 0.072, 0.004)
			for half in [[root, below, tip, LEAF_DARK], [root, tip, above, LEAF]]:
				for k in 3:
					tool.set_color(half[3])
					tool.add_vertex(half[k])
		_sprig = tool.commit()
	return _sprig

## The strand from neck to neck, sagging, with leaves; gone once a pin is far away.
func _hang(strand: Dictionary) -> void:
	var holder: MeshInstance3D = strand.mesh
	if not is_instance_valid(strand.a) or not is_instance_valid(strand.b):
		holder.hide()
		return
	var from: Vector3 = strand.a.global_transform * Vector3(0, TIED_AT, 0)
	var to: Vector3 = strand.b.global_transform * Vector3(0, TIED_AT, 0)
	holder.visible = from.distance_to(to) < strand.reach + 0.45 and minf(from.y, to.y) > -0.05
	if not holder.visible:
		return
	if strand.get("drawn", []) == [from, to]:
		return # neither pin has moved
	strand["drawn"] = [from, to]
	holder.global_transform = Transform3D.IDENTITY
	var line: ImmediateMesh = holder.mesh
	line.clear_surfaces()
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var sag := 0.05 + 0.05 * minf(from.distance_to(to), 1.0)
	var last := from
	for link in range(1, LINKS + 1):
		var t := float(link) / LINKS
		var next := from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var up := Vector3(0, STRAND, 0) if absf((next - last).normalized().y) < 0.9 else Vector3(STRAND, 0, 0)
		_quad(line, last - up, next - up, next + up, last + up, STEM if link % 2 == 0 else STEM.lightened(0.2))
		if link < LINKS and link % 2 == 1: # a leaf hangs or stands at every other link
			var way := 1.0 if link % 4 == 1 else -1.0
			var tip := next + Vector3(0.018, way * 0.055, 0.02)
			_quad(line, next, next + Vector3(-0.022, way * 0.026, 0.012), tip, next + Vector3(0.028, way * 0.022, 0.012), LEAF if way > 0.0 else LEAF_DARK)
		last = next
	line.surface_end()

static func _quad(line: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for point in [a, b, c, a, c, d]:
		line.surface_set_color(color)
		line.surface_add_vertex(point)
