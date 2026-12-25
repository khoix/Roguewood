extends RefCounted
## PERF-8 (the owner's phone log, 2026-12-06: long hitches at each new aim, and the
## browser losing the game's graphics three times at Low texture detail): shaders
## stay compiled across lanes, small views hold small copies of their art, and item
## art is dealt from Low's copies.
const Graphics = preload("res://src/platform/graphics.gd")
const ItemAssets = preload("res://src/presentation/item_assets.gd")
const ThrowLab = preload("res://src/presentation/throw_lab.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	# A copy no larger than asked; a small region of a large sheet is copied too, so
	# it does not keep the sheet.
	var wide := ImageTexture.create_from_image(Image.create(300, 200, false, Image.FORMAT_RGBA8))
	var small := ItemAssets.shrink(wide, 96)
	if small == null or small.get_size() != Vector2(96, 64):
		failures.append("PERF-8: a copy fits the side asked (%s)" % str(small.get_size() if small else null))
	var region := AtlasTexture.new()
	region.atlas = ImageTexture.create_from_image(Image.create(256, 256, false, Image.FORMAT_RGBA8))
	region.region = Rect2(0, 0, 64, 64)
	var cut := ItemAssets.shrink(region, 96)
	if cut is AtlasTexture or cut == null or cut.get_size() != Vector2(64, 64):
		failures.append("PERF-8: a small region of a large sheet becomes its own small copy, not enlarged")
	var tiny := ImageTexture.create_from_image(Image.create(32, 32, false, Image.FORMAT_RGBA8))
	if ItemAssets.shrink(tiny, 96) != tiny:
		failures.append("PERF-8: art already small is used as it is")
	# Whether an item has art is answered without loading it.
	ItemAssets._ensure()
	var with_icon := ""
	for id in ItemAssets._items:
		if not String(ItemAssets._items[id].get("assets", {}).get("icon", "")).is_empty():
			with_icon = id
			break
	if not ItemAssets.has_art(with_icon, "icon") or ItemAssets.has_art("", "icon") or ItemAssets.has_art("lab.no_such_item", "icon"):
		failures.append("PERF-8: has_art answers for an item with an icon (%s), none and an unknown item" % with_icon)
	# Graphics hands out its live copy at Low, never at Normal.
	var gfx: Node = Graphics.new()
	var copy := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	gfx._copies["res://perf8/art.tres"] = weakref(copy)
	gfx._made[copy.get_instance_id()] = "low"
	if gfx.copy_for("res://perf8/art.tres") != null:
		failures.append("PERF-8: Normal texture detail draws the original art")
	gfx.settings.textures = "low"
	if gfx.copy_for("res://perf8/art.tres") != copy or gfx.copy_for("res://perf8/other.tres") != null:
		failures.append("PERF-8: Low hands out the copy it made for that art, and only that")
	gfx.settings.textures = "high"
	if gfx.copy_for("res://perf8/art.tres") != null:
		failures.append("PERF-8: a copy made for another level is not handed out")
	# A held card not yet drawn takes its copy now: a region of a large sheet becomes a
	# region of the sheet's small copy, so the run does not hold the sheet.
	var big := ImageTexture.create_from_image(Image.create(1200, 400, false, Image.FORMAT_RGBA8))
	var card := AtlasTexture.new()
	card.atlas = big
	card.region = Rect2(600, 0, 600, 400)
	gfx.settings.textures = "normal"
	if gfx.copy_of(card) != null:
		failures.append("PERF-8: Normal texture detail holds the original card")
	gfx.settings.textures = "low"
	var made: Texture2D = gfx.copy_of(card)
	if not (made is AtlasTexture) or made.atlas == big or maxi(made.atlas.get_width(), made.atlas.get_height()) > Graphics.TEXTURE_CAP \
			or not made.region.is_equal_approx(Rect2(256, 0, 256, 170.666672)):
		failures.append("PERF-8: Low makes a held card's copy from a small copy of its sheet (%s)" % str(made.region if made is AtlasTexture else made))
	if gfx.copy_of(tiny) != null:
		failures.append("PERF-8: small art needs no copy")
	gfx.free()
	# One stand-in per shader: materials that differ only in colour and art share one;
	# a different feature makes another. A stand-in holds blank art, not the sheet.
	var before: int = ThrowLab._kept_looks.size()
	var sheet := ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	var first := StandardMaterial3D.new()
	first.albedo_color = Color.RED
	first.albedo_texture = sheet
	first.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	first.next_pass = StandardMaterial3D.new()
	var second := StandardMaterial3D.new()
	second.albedo_color = Color.BLUE
	second.albedo_texture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	second.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	ThrowLab._keep_look(first)
	ThrowLab._keep_look(second)
	if ThrowLab._kept_looks.size() != before + 1:
		failures.append("PERF-8: materials with the same features share one stand-in (%d new)" % (ThrowLab._kept_looks.size() - before))
	var other := first.duplicate() as StandardMaterial3D
	other.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ThrowLab._keep_look(other)
	if ThrowLab._kept_looks.size() != before + 2:
		failures.append("PERF-8: a different feature keeps its own stand-in")
	var stand_in: StandardMaterial3D = null
	for kept in ThrowLab._kept_looks.values():
		if kept.diffuse_mode == BaseMaterial3D.DIFFUSE_TOON and kept.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED: stand_in = kept
	if stand_in == null or stand_in.albedo_texture == sheet or stand_in.albedo_texture == null or stand_in.next_pass != null:
		failures.append("PERF-8: a stand-in keeps the shader's features with blank art and no next pass")
	# Art built later takes the Shader already made for the same code, and keeps its
	# own parameters; other code keeps its own Shader.
	var code := "shader_type spatial; render_mode unshaded; uniform vec4 perf8_tint; void fragment(){ ALBEDO = perf8_tint.rgb; }"
	var holder := Node3D.new()
	var shaded: Array = []
	for tint in [Color.RED, Color.BLUE]:
		var shader := Shader.new()
		shader.code = code
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("perf8_tint", tint)
		var mesh := MeshInstance3D.new()
		mesh.mesh = QuadMesh.new()
		mesh.material_override = material
		holder.add_child(mesh)
		shaded.append(material)
	var odd := Shader.new()
	odd.code = code.replace("unshaded", "unshaded, cull_disabled")
	var apart := ShaderMaterial.new()
	apart.shader = odd
	var other_mesh := MeshInstance3D.new()
	other_mesh.mesh = QuadMesh.new()
	other_mesh.material_override = apart
	holder.add_child(other_mesh)
	ThrowLab.share_shaders(holder)
	if shaded[0].shader != shaded[1].shader or apart.shader != odd:
		failures.append("PERF-8: materials with the same shader code share one Shader; other code keeps its own")
	if shaded[0].get_shader_parameter("perf8_tint") != Color.RED or shaded[1].get_shader_parameter("perf8_tint") != Color.BLUE:
		failures.append("PERF-8: a material keeps its parameters when its shader is shared")
	holder.free()
	# W21-19: the Performance Log asks nothing about a lane's view once the lane is gone. It
	# is an engine error (which fails this run), and would stand in the crash record as the last.
	var meter: Node = Graphics.new()
	var view := SubViewport.new()
	meter.measure_viewport(view)
	view.free()
	if meter._lane_render() != 0.0:
		failures.append("W21-19: a freed lane's view takes no time")
	meter.free()
	return failures
