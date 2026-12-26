extends "res://assets/items/d04/overlay.gd"
## W21-18 (AV-NA3): Nature's modifications on their pin or ball, so each can be told on the
## lane. Dressing only: no collider, and no rule read here; NatureGrowth says how far each
## has come. Still, so Reduced Motion changes nothing.
## - Ivy climbs its pin with each frame it has stood there; the Honey Jar hangs at the neck
##   and fills when its pin is honeyed; the Evergreen is a sprig of fir; a Graft is a bound
##   cutting with a tag showing the neighbour it was cut from;
## - Moss Wrap, Beeswax and Harvest Edge lie on the ball and roll with it. The copper band
##   glows in Autumn.
const Lane = preload("res://src/simulation/lane_spec.gd")
const Growth = preload("res://src/presentation/nature_growth.gd")
const SKIN = preload("res://assets/items/nature/nature_mark.gdshader")
const FIR := Color(0.13, 0.42, 0.24)
const FIR_LIGHT := Color(0.33, 0.66, 0.38)
const BARK := Color(0.42, 0.28, 0.16)
const GLASS := Color(0.80, 0.88, 0.86)
const AMBER := Color(1.0, 0.68, 0.12)
var skin: ShaderMaterial
var honey: MeshInstance3D
var tag: MeshInstance3D
var kin := ""
var amount := 0.0 # ivy's height or the copper's glow, kept until the mark is built
var filled := false

func _ready() -> void:
	name = "ModificationOverlay"
	match item_id:
		"pin_mod.ivy": _skin(0, Growth.shell_mesh(0.005))
		"pin_mod.honey_jar": _jar()
		"pin_mod.evergreen": _sprig()
		"pin_mod.graft": _skin(4, Growth.shell_mesh(0.004)); _cutting()
		"ball_mod.moss_wrap": _skin(1, _round(0.0016))
		"ball_mod.beeswax": _skin(2, _round(0.0012))
		"ball_mod.harvest_edge": _skin(3, _round(0.0016))

## Ivy: 0 newly fitted, 1 as high as it grows.
func climb(how_far: float) -> void:
	amount = how_far
	if skin != null: skin.set_shader_parameter("amount", amount)

## Harvest Edge in Autumn.
func glow(on: bool) -> void:
	climb(1.0 if on else 0.0)

## The Honey Jar while its pin is honeyed.
func fill(on: bool) -> void:
	filled = on
	if honey != null: honey.visible = on

## A Graft's tag: the neighbour's own picture, none until one is chosen.
func cut_from(id: String) -> void:
	if id == kin: return
	kin = id
	if tag != null: tag.queue_free()
	tag = null
	if preload("res://src/presentation/item_assets.gd").slot(id, "icon") is AtlasTexture:
		tag = _decal(id, 0.205, 0.060, Vector2(0.044, 0.052))
		tag.name = "Tag"

func _skin(kind: int, shape: Mesh) -> void:
	skin = ShaderMaterial.new()
	skin.shader = SKIN
	skin.set_shader_parameter("kind", kind)
	skin.set_shader_parameter("amount", amount)
	var node := MeshInstance3D.new()
	node.name = "Skin"
	node.mesh = shape
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _round(out: float) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = Lane.BALL_RADIUS + out
	ball.height = ball.radius * 2.0
	return ball

func _jar() -> void:
	var at := Vector3(0.0, 0.236, 0.052)
	for part in [["Glass", 0.019, 0.036, 0.0, GLASS], ["Honey", 0.0202, 0.027, -0.004, AMBER], ["Lid", 0.0175, 0.009, 0.022, Color("c43d2f")]]:
		var shape := CylinderMesh.new()
		shape.top_radius = part[1]
		shape.bottom_radius = part[1]
		shape.height = part[2]
		shape.radial_segments = 14
		_mesh(shape, at + Vector3(0, part[3], 0), part[4])
		get_child(-1).name = part[0]
	honey = get_node("Honey")
	(honey.material_override as StandardMaterial3D).emission_energy_multiplier = 0.9
	honey.visible = filled

## A flat branch of fir across the neck, needles both ways, seen from the front.
func _sprig() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := Vector3(-0.030, 0.205, 0.046)
	var to := Vector3(0.034, 0.292, 0.046)
	var along := (to - from).normalized()
	var side := along.cross(Vector3.BACK)
	_blade(tool, from, to, side * 0.0035, BARK)
	for j in 9:
		var foot := from.lerp(to, 0.10 + j * 0.10)
		var long := 0.030 - 0.0018 * j
		for way in [-1.0, 1.0]: _blade(tool, foot, foot + (along * 0.62 + side * way).normalized() * long, along * 0.0055, FIR if (j + int(way > 0.0)) % 2 == 0 else FIR_LIGHT)
	_blade(tool, to - along * 0.01, to + along * 0.022, side * 0.005, FIR_LIGHT)
	var node := MeshInstance3D.new()
	node.name = "Sprig"
	node.mesh = tool.commit()
	node.material_override = Growth._leaf_look()
	add_child(node)

## The cutting a Graft binds on: a twig and two leaves out of the twine.
func _cutting() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := Vector3(0.026, 0.226, 0.034)
	var to := Vector3(0.056, 0.318, 0.040)
	_blade(tool, from, to, Vector3(0.0045, 0, 0), BARK)
	_blade(tool, from.lerp(to, .55), Vector3(0.088, 0.300, 0.044), Vector3(-0.004, 0.011, 0), FIR_LIGHT)
	_blade(tool, from.lerp(to, .85), Vector3(0.034, 0.350, 0.044), Vector3(0.010, 0.004, 0), FIR)
	var node := MeshInstance3D.new()
	node.name = "Cutting"
	node.mesh = tool.commit()
	node.material_override = Growth._leaf_look()
	add_child(node)

## A thin leaf from `a` to `b`, `half` wide each way at its middle.
func _blade(tool: SurfaceTool, a: Vector3, b: Vector3, half: Vector3, color: Color) -> void:
	var middle := a.lerp(b, .45)
	for point in [a, middle - half, b, a, b, middle + half]:
		tool.set_color(color)
		tool.add_vertex(point)
