extends Node3D
## Original cosmetic attachment: no collider, host-material or inventory writes.
@export var item_id := ""
var host_id := ""
var active := true
var effects_enabled := true
var materials: Array[StandardMaterial3D] = []
var coating: ShaderMaterial
var weld_surface: SurfaceTool
var _last_state := -1
const Lane = preload("res://src/simulation/lane_spec.gd")

func _ready() -> void:
	name = "ModificationOverlay"
	if item_id == "pin_mod.copper_coating":
		for child in get_parent().get_children():
			if child is MeshInstance3D:
				var skin := MeshInstance3D.new()
				skin.name = "CopperSkin"
				skin.mesh = child.mesh
				skin.transform = child.transform
				coating = ShaderMaterial.new()
				coating.shader = preload("res://assets/items/salvage/coating.gdshader")
				skin.material_override = coating
				add_child(skin)
				break
	elif item_id == "ball_mod.title_weld":
		weld_surface = SurfaceTool.new()
		weld_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 48:
			_stroke(_seam(i), _seam(i + 1))
		# Three crown teeth face the bowler, above the circumferential weld.
		var points := [Vector2(-.04,.018),Vector2(-.043,.048),Vector2(-.017,.032),Vector2(0,.064),Vector2(.017,.032),Vector2(.043,.048),Vector2(.04,.018)]
		for i in points.size() - 1:
			_stroke(_surface(points[i]), _surface(points[i + 1]))
		var node := MeshInstance3D.new()
		node.name = "TitleSeam"
		node.mesh = weld_surface.commit()
		var material := StandardMaterial3D.new()
		material.metallic = .55
		material.roughness = .35
		node.material_override = material
		materials.append(material)
		add_child(node)
	set_active(true, true)

func _seam(i: int) -> Vector3:
	var angle := float(i) * TAU / 48.0
	var y := -.025 + .004 * sin(angle * 12.0)
	var radius := sqrt(pow(Lane.BALL_RADIUS + .002, 2) - y * y)
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)

func _surface(at: Vector2) -> Vector3:
	var radius: float = Lane.BALL_RADIUS + .002
	return Vector3(at.x, at.y, sqrt(maxf(.001, radius * radius - at.length_squared())))

func _stroke(a: Vector3, b: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = .0018
	mesh.bottom_radius = .0018
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 6
	var transform := Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * .5)
	weld_surface.append_from(mesh, 0, transform)

func set_active(value: bool, effects: bool) -> void:
	var state := int(value) + 2 * int(effects)
	if state == _last_state: return
	_last_state = state
	active = value
	effects_enabled = effects
	if coating != null:
		coating.set_shader_parameter("active", active)
		coating.set_shader_parameter("effects_enabled", effects)
	for material in materials:
		material.albedo_color = Color("edbf55") if active else Color("42474b")
		# PERF-7: the glow is switched by its energy, never by enabling emission, which
		# changes the material's shader (a recompile on a phone's first draw of it).
		material.emission_enabled = true
		material.emission = Color("d39a37")
		material.emission_energy_multiplier = .3 if active and effects else 0.0
