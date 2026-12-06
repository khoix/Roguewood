extends SceneTree
## AV-S5 (Claude, 2026-12-06): the Alloy Pin's in-play material on the game's pin mesh,
## beside Salvage's other pins, close up and at the bowler's distance. Checks the slot
## resolves to the authored material; captures only when rendered.
const Assets = preload("res://src/presentation/item_assets.gd")
const Dressing = preload("res://src/presentation/lane_dressing.gd")
const PINS = ["pin.wood", "pin.alloy", "pin.polished", "pin.iron", "pin.chain"]
var destination := ""
var failed := false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): destination = arg.trim_prefix("--artifact-dir=")
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	var lighting := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("101820")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c0d1d3")
	environment.ambient_light_energy = 0.65
	lighting.environment = environment
	world.add_child(lighting)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-35, -30, 0)
	lamp.light_energy = 1.4
	world.add_child(lamp)
	var dresser := Dressing.new()
	var mesh: ArrayMesh = dresser._lathe()
	for index in PINS.size():
		var material := Assets.slot(PINS[index], "in_play") as Material
		if material == null:
			failed = true
			push_error("No in-play material for " + PINS[index])
		var pin := MeshInstance3D.new()
		pin.name = PINS[index]
		pin.mesh = mesh
		pin.material_override = material
		pin.position = Vector3((index - 2) * 0.2, 0, 0)
		world.add_child(pin)
	var alloy := Assets.slot("pin.alloy", "in_play") as ShaderMaterial
	if alloy == null or not alloy.shader.resource_path.ends_with("alloy.gdshader"):
		failed = true
		push_error("Alloy Pin does not resolve to alloy.gdshader")
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	for view in [["close", Vector3(0, 0.30, 1.05), Vector3(0, 0.17, 0)], ["far", Vector3(0, 0.9, 6.0), Vector3(0, 0.17, 0)]]:
		camera.position = view[1]
		camera.look_at(view[2])
		for i in 10: await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(destination.path_join("s5_pins_%s.png" % view[0])) != OK: failed = true
	if not failed: print("ROGUEWOOD_SALVAGE_S5_PINS_OK")
	quit(1 if failed else 0)
