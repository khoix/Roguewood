extends Node3D
## AV-S2 cosmetic attachments. Host geometry, collisions and physics are untouched.
@export var item_id := ""
var host_id := ""
var active := true
var effects_enabled := true
var metals: Array[StandardMaterial3D] = []
var colors: Array[Color] = []
var _last := -1

func _ready() -> void:
	name = "ModificationOverlay"
	if item_id == "ball_mod.ballast":
		_ring(.102, .117, Vector3.ZERO, Color("535d60"))
		for i in 6:
			var angle := TAU * i / 6.0
			var at := Vector3(cos(angle), 0, sin(angle)) * .111
			var block := _box(Vector3(.050,.032,.029),at,Color("464d50"))
			block.rotation.y = -angle + PI * .5
			var stud := CylinderMesh.new()
			stud.top_radius = .006
			stud.bottom_radius = .006
			stud.height = .007
			stud.radial_segments = 6
			_mesh(stud, at + Vector3(0,.019,0), Color("bb7c45"))
			var face := _mesh(stud, at.normalized() * .130, Color("cb9458"))
			face.basis = Basis(Quaternion(Vector3.UP, at.normalized()))
	elif item_id == "ball_mod.true_rail":
		for side in [-1,1]:
			var edge := _ring(.092,.102,Vector3(side*.053,0,0),Color("26383f"))
			edge.rotation.z = PI * .5
			var ring := _ring(.100,.105,Vector3(side*.053,0,0),Color("d2a361"))
			ring.rotation.z = PI * .5
			_box(Vector3(.012,.020,.018),Vector3(side*.053,.015,.094),Color("515f65"))
	elif item_id == "pin_mod.strongbox":
		_ring(.060,.067,Vector3(0,.125,0),Color("654c35"))
		_box(Vector3(.075,.065,.035),Vector3(0,.125,.068),Color("3e484e"))
		_box(Vector3(.080,.012,.039),Vector3(0,.156,.070),Color("8d603c"))
		_box(Vector3(.027,.030,.006),Vector3(0,.123,.089),Color("c7954e"))
		_box(Vector3(.006,.014,.003),Vector3(0,.121,.093),Color("182126"))
		for side in [-1,1]:
			_box(Vector3(.010,.060,.007),Vector3(side*.028,.126,.089),Color("b97d43"))
	set_active(true,true)

func _mesh(shape: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = at
	var metal := StandardMaterial3D.new()
	metal.metallic = .55
	metal.roughness = .48
	node.material_override = metal
	metals.append(metal)
	colors.append(color)
	add_child(node)
	return node

func _box(dimensions: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _mesh(mesh,at,color)

func _ring(inner: float, outer: float, at: Vector3, color: Color) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	ring.rings = 32
	ring.ring_segments = 6
	return _mesh(ring,at,color)

func set_active(value: bool, effects: bool) -> void:
	var state := int(value) + 2 * int(effects)
	if state == _last: return
	_last = state
	active = value
	effects_enabled = effects
	for i in metals.size():
		metals[i].albedo_color = colors[i] if active else Color("343b40")
		# PERF-7: the glow is switched by its energy, never by enabling emission, which
		# changes the material's shader (a recompile on a phone's first draw of it).
		metals[i].emission_enabled = true
		metals[i].emission = colors[i]
		metals[i].emission_energy_multiplier = .08 if active and effects else 0.0
