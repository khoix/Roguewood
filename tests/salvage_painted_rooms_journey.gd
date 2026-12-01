extends "res://tests/backdrop_journey.gd"
## Painted-room preview only; inherited alley/collision/drift assertions retained.
const LaneSpec = preload("res://src/simulation/lane_spec.gd")
func _run() -> void:
	await _painted_rooms()
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_PAINT_OK")
	quit(0 if failures.is_empty() else 1)

func _painted_rooms() -> void:
	root.size = Vector2i(540, 960)
	var scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _wait(func(): return scene.get("enter") != null and scene.enter.is_visible_in_tree())
	for i in 5: await process_frame
	scene._begin_attempt(1)
	_check(await _wait(func(): return scene.lab != null and scene.lab.state == "aim"), "salvage: the stand-in match reaches aim")
	var lab = scene.lab
	var yard: Control = load("res://assets/ui/backdrops/salvage_normal.tscn").instantiate()
	lab.backdrop.add_sibling(yard)
	lab.backdrop.visible = false
	lab.backdrop = yard
	var still_scene: Control = load("res://assets/ui/backdrops/salvage_reduced.tscn").instantiate()
	_check(still_scene.reduced, "salvage: the reduced backdrop scene starts still")
	still_scene.free()
	var deck: Material = load("res://assets/leagues/salvage/pin_deck.tres")
	_check(deck is ShaderMaterial and not "TIME" in (deck as ShaderMaterial).shader.code, "salvage: the pin-deck finish is a static shader")
	for body in lab.lane.get_children():
		if body is StaticBody3D and (String(body.name).begins_with("Kickback") or body.name == "Cushion"):
			for child in body.get_children():
				if child is MeshInstance3D: child.material_override = deck
	# E11's 4.5x2.7m mural at z=-20.5 used to occlude every League room. E22-L03 leaves
	# it out whenever a League theme is on (LiveDressing.league_room); the paired
	# diagnostic below adds one back to show what it hid.
	var legacy_murals := 0
	for child in lab.lane.get_node("Lane").get_children():
		if child is MeshInstance3D and child.mesh == lab._dressing._mural_mesh:
			legacy_murals += 1
	_check(legacy_murals == 0 and lab._dressing.league_room, "a League's lab builds no legacy lane mural")
	lab._dressing._mural()
	var legacy_mural: MeshInstance3D = lab._dressing._mesh_child(lab.lane.get_node("Lane"), lab._dressing._mural_mesh, lab._dressing._mural_material, LaneSpec.world(0, 20.5, 2.0) - lab.lane.get_node("Lane").position)
	legacy_mural.visible = false
	# Test-only replacement of the stand-in House room. Production hook is Claude's.
	var room_parent = lab.league_theme.environment.get_parent()
	room_parent.remove_child(lab.league_theme.environment)
	lab.league_theme.environment.queue_free()
	lab.league_theme.environment = null
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new(); quad.size = Vector2(9, 6)
	wall.mesh = quad; wall.position = Vector3(0, 3, -21)
	room_parent.add_child(wall)
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded; uniform sampler2D art:source_color,filter_nearest; uniform vec4 region; void fragment(){ALBEDO=texture(art,region.xy+UV*region.zw).rgb;}"
	var material := ShaderMaterial.new(); material.shader = shader
	wall.material_override = material
	var alley = lab.alley
	var pictures := {}
	# Let the initial hand transition settle before recording room evidence.
	for i in 45: await process_frame
	for spec in [[1, false], [2, false], [3, false], [4, false], [5, false], [6, false], [7, false], [8, false], [8, true]]:
		var room_key := "championship" if spec[1] else "division_%02d" % spec[0]
		var texture := load("res://assets/leagues/salvage/backdrop.league.salvage." + room_key + ".tres") as AtlasTexture
		_check(texture != null, "painted room resolves " + room_key)
		material.set_shader_parameter("art", texture.atlas)
		var extent := Vector2(texture.atlas.get_size())
		material.set_shader_parameter("region", Vector4(texture.region.position.x/extent.x, texture.region.position.y/extent.y, texture.region.size.x/extent.x, texture.region.size.y/extent.y))
		alley.build("salvage", spec[0], spec[1])
		yard.set_stage(spec[0], spec[1])
		_check(alley.league == "salvage" and alley.get_child_count() > 0, "salvage: room %s builds" % str(spec))
		_check(alley.find_children("*", "CollisionObject3D", true, false).is_empty(), "salvage: room %s has no collision" % str(spec))
		_check_no_shared_faces("salvage room %s" % str(spec), lab, alley)
		yard.phase = 7.0
		var key := "d%d%s" % [spec[0], "c" if spec[1] else ""]
		for size in [Vector2i(540, 960), Vector2i(1280, 720)]:
			root.size = size
			for i in 6: await process_frame
			var image := await _shot()
			if size.x == 540: pictures[key] = image
			if _rendered():
				# A changing alley alone cannot satisfy painted-wall visibility.
				wall.visible = false
				var hidden := await _shot()
				var wall_share := _changed_share(image, hidden)
				_check(wall_share > 0.005, "painted wall visible %s %s (%.3f)" % [key, str(size), wall_share])
				wall.visible = true
				if key == "d1" and size.x == 1280 and legacy_mural != null:
					legacy_mural.visible = true
					var overlap := await _shot()
					_check(_changed_share(image, overlap) > 0.005, "legacy mural masks the painted wall")
					if not artifact_dir.is_empty(): overlap.save_png(artifact_dir.path_join("legacy_mural_overlap.png"))
					legacy_mural.visible = false
			if _rendered() and not artifact_dir.is_empty():
				image.save_png(artifact_dir.path_join("salvage_%s_%s.png" % [key, "portrait" if size.x == 540 else "landscape"]))
	if _rendered():
		var distinct := {}
		for key in pictures: distinct[hash(pictures[key].get_data())] = true
		_check(distinct.size() == pictures.size(), "salvage: every room differs (%d of %d)" % [distinct.size(), pictures.size()])
	root.size = Vector2i(540, 960)
	alley.build("salvage", 3, false)
	yard.set_stage(3, false)
	yard.phase = 2.0
	var a := await _shot()
	yard.phase = 3.5
	var b := await _shot()
	if _rendered():
		var share := _changed_share(a, b)
		report["salvage_drift_share_1_5s"] = share
		_check(a.get_data() != b.get_data() and share < 0.05, "salvage: the backdrop moves, ambient (%.2f%% of the screen over 1.5 s)" % (share * 100.0))
	yard.reduced = true
	yard.phase = 1.0
	var still_a := await _shot()
	yard.phase = 9.0
	var still_b := await _shot()
	_check(not _rendered() or still_a.get_data() == still_b.get_data(), "salvage: reduced motion holds one still picture")
	scene.queue_free()
	for i in 5: await process_frame
