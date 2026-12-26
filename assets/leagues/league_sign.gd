extends RefCounted
## UI-54 (owner, 2026-12-01: "I like the division posters, but if you're going to
## have them, they need to be thematically stylized to fit each league"). Builds the
## Division sign over the pin deck in the League's own style, drawn in code:
##   House: a walnut marquee with a brass bezel, lit bulbs and a pin either side;
##   Neon: a gridded board ringed by magenta and cyan tubes, tube-lit lettering;
##   Salvage: a torch-cut, riveted, rusting plate in hazard stripes, hung on chains,
##   the Division stamped on a bolted tag;
##   Royal (E22-L04): plum velvet in a gilt frame under a crown, rubies at the corners;
##   Spectral (E22-L05): frosted indigo velvet in tarnished silver, a bell, icicles;
##   Foundry (E22-L06): a bolted cast-iron plaque, molten lettering, a brass Division
##   plate and the mould's heat glowing along its foot;
##   Nature (E22-L07): a slab of oak, bark still on, ivy over one corner and honeycomb
##   in the other, the Division carved on a pale planed strip.
## Static, as the room's contract asks (no animated lighting). The lettering nodes
## keep their names and stay direct children of the room (`<title_name>`,
## "DivisionTitle"), as the League journeys read them.
const SHADER = preload("res://assets/leagues/league_sign.gdshader")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const CENTRE := Vector3(0.0, 1.62, -20.76)

const STYLES := {
	"house": {
		"code": 0, "size": Vector2(3.1, 1.1), "grid": Vector2(186, 66), "tilt": 0.0,
		"title": {"size": 160, "pixel": 0.0021, "color": "f4e6cd", "outline": "6b4020", "outline_size": 8, "embolden": 0.0, "spacing": 2, "shadow": "07161a"},
		"subtitle": {"size": 104, "pixel": 0.0020, "color": "e3c27a", "outline": "10282e", "outline_size": 6, "embolden": 0.0, "spacing": 3},
	},
	"neon": {
		"code": 1, "size": Vector2(3.2, 1.15), "grid": Vector2(192, 69), "tilt": 0.0,
		"title": {"size": 160, "pixel": 0.0021, "color": "ffe8fb", "outline": "ff4fd8", "outline_size": 14, "embolden": 0.0, "spacing": 4, "halo": "ff4fd8"},
		"subtitle": {"size": 104, "pixel": 0.0020, "color": "e6feff", "outline": "2fd9ff", "outline_size": 10, "embolden": 0.0, "spacing": 3, "halo": "2fd9ff"},
	},
	"salvage": {
		"code": 2, "size": Vector2(3.2, 1.2), "grid": Vector2(192, 72), "tilt": -1.6,
		"title": {"size": 160, "pixel": 0.0021, "color": "ff9a2e", "outline": "1a1208", "outline_size": 12, "embolden": 0.6, "spacing": 3, "shadow": "3a1a08"},
		"subtitle": {"size": 100, "pixel": 0.0020, "color": "15191b", "outline": "d0d7d9", "outline_size": 3, "embolden": 0.7, "spacing": 4},
	},
	# E22-L04: plum velvet in a gilt frame under a crown; ivory lettering on gold.
	"royal": {
		"code": 3, "size": Vector2(3.2, 1.3), "grid": Vector2(192, 78), "tilt": 0.0,
		"title": {"size": 160, "pixel": 0.0021, "color": "f4ead8", "outline": "8a6420", "outline_size": 10, "embolden": 0.0, "spacing": 4, "shadow": "1a0810"},
		"subtitle": {"size": 104, "pixel": 0.0020, "color": "e6b84a", "outline": "2a0c1a", "outline_size": 6, "embolden": 0.0, "spacing": 3},
	},
	# E22-L05: frosted indigo velvet in tarnished silver; frost-white lettering, teal Division.
	"spectral": {
		"code": 4, "size": Vector2(3.3, 1.3), "grid": Vector2(198, 78), "tilt": 0.0,
		"title": {"size": 150, "pixel": 0.0021, "color": "eef6fa", "outline": "2a3a5a", "outline_size": 10, "embolden": 0.0, "spacing": 4, "shadow": "05070f"},
		"subtitle": {"size": 100, "pixel": 0.0020, "color": "8ff0dc", "outline": "0a1024", "outline_size": 6, "embolden": 0.0, "spacing": 3},
	},
	# E22-L06: a bolted cast-iron plaque; molten-orange lettering, the Division stamped on brass.
	"foundry": {
		"code": 5, "size": Vector2(3.2, 1.2), "grid": Vector2(192, 72), "tilt": 0.0,
		"title": {"size": 160, "pixel": 0.0021, "color": "ffb347", "outline": "2a0e04", "outline_size": 12, "embolden": 0.4, "spacing": 4, "shadow": "5a1a04"},
		"subtitle": {"size": 100, "pixel": 0.0020, "color": "1a1008", "outline": "e8c070", "outline_size": 3, "embolden": 0.7, "spacing": 4},
	},
	# E22-L07: a slab of oak with its bark on; leaf-pale lettering, the Division carved on a planed strip.
	"nature": {
		"code": 6, "size": Vector2(3.2, 1.2), "grid": Vector2(192, 72), "tilt": 0.0,
		"title": {"size": 176, "pixel": 0.0024, "color": "f4f6e0", "outline": "7a9a3a", "outline_size": 10, "embolden": 0.7, "spacing": 8, "shadow": "140c06"},
		"subtitle": {"size": 100, "pixel": 0.0020, "color": "2a1a0c", "outline": "e2c894", "outline_size": 3, "embolden": 0.7, "spacing": 4},
	},
}

## Adds the sign to `room` (the League environment, at the lane world's origin).
## `signage` carries league_title, subtitle and championship.
static func build(room: Node3D, league: String, signage: Resource, title_name: String = "LeagueTitle") -> void:
	var style: Dictionary = STYLES.get(league, STYLES.house)
	var size: Vector2 = style.size
	var tilt := deg_to_rad(float(style.tilt))
	var board := MeshInstance3D.new()
	board.name = "DivisionSign"
	var quad := QuadMesh.new()
	quad.size = size
	board.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("style", int(style.code))
	material.set_shader_parameter("grid", style.grid)
	material.set_shader_parameter("championship", bool(signage.championship))
	material.set_shader_parameter("subtitle_row", 0.5 + 0.19 / size.y)
	material.set_shader_parameter("subtitle_half", _half_width(String(signage.subtitle), style.subtitle) / size.x)
	board.material_override = material
	board.position = CENTRE
	board.rotation.z = tilt
	room.add_child(board)
	_lettering(room, title_name, String(signage.league_title), Vector2(0.0, 0.17), style.title, tilt)
	_lettering(room, "DivisionTitle", String(signage.subtitle), Vector2(0.0, -0.19), style.subtitle, tilt)
	if league == "salvage":
		for side in [-1.0, 1.0]:
			_chain(room, Vector2(side * (size.x * 0.5 - 0.22), size.y * 0.5).rotated(tilt))

## Owner's play notes, 2026-12-21: "The banner at the end of the lane should reflect
## what's being played for all non-league modes, not just the league banner." Puts
## new words on a built sign (the League's look kept): its title line and its
## Division line, each layer (glow, shadow, face) alike. A line too long for the
## board is set smaller to fit; the board's flourishes beside the Division line move
## with its width. False when `room` has no sign.
static func retitle(room: Node3D, title: String, subtitle: String) -> bool:
	var board: MeshInstance3D = room.get_node_or_null("DivisionSign")
	if board == null or not (board.material_override is ShaderMaterial): return false
	if board.get_meta("banner", []) == [title, subtitle]: return true # set already (every roll asks)
	board.set_meta("banner", [title, subtitle])
	var material: ShaderMaterial = board.material_override
	var style: Dictionary = STYLES.house
	for key in STYLES:
		if int(STYLES[key].code) == int(material.get_shader_parameter("style")): style = STYLES[key]
	var size: Vector2 = style.size
	var lines := {"title": [title, style.title, size.x * 0.78], "subtitle": [subtitle, style.subtitle, size.x * 0.6]}
	var fitted := {}
	for line in lines:
		var words: String = lines[line][0]
		var text: Dictionary = lines[line][1]
		var full := _half_width(words, text) * 2.0
		fitted[line] = minf(1.0, float(lines[line][2]) / maxf(full, 0.001))
	for child in room.get_children():
		if not (child is Label3D) or not String(child.name).contains("Title"): continue
		var line := "subtitle" if String(child.name).begins_with("DivisionTitle") else "title"
		child.text = lines[line][0]
		child.pixel_size = float(lines[line][1].pixel) * float(fitted[line])
	material.set_shader_parameter("subtitle_half", _half_width(subtitle, style.subtitle) * float(fitted.subtitle) / size.x)
	return true

## About half the width of a line of lettering, in metres (Pixelify's capitals, with a
## margin, run about 0.68 em, plus the letter spacing).
static func _half_width(words: String, text: Dictionary) -> float:
	return words.length() * (float(text.size) * 0.68 + float(text.spacing)) * float(text.pixel) * 0.5

static func _lettering(room: Node3D, node_name: String, words: String, offset: Vector2, text: Dictionary, tilt: float) -> void:
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_embolden = float(text.embolden)
	font.set_spacing(TextServer.SPACING_GLYPH, int(text.spacing))
	var at := offset.rotated(tilt)
	var layers := []
	if text.has("halo"): # a neon tube's glow, behind the tube
		var glow := Color(String(text.halo))
		layers.append({"name": node_name + "Glow", "color": Color(glow, 0.22), "outline": Color(glow, 0.22), "outline_size": int(text.outline_size) * 3, "shift": Vector2.ZERO, "z": 0.012})
	if text.has("shadow"): # painted or cast lettering's drop shadow
		var shade := Color(String(text.shadow))
		layers.append({"name": node_name + "Shadow", "color": shade, "outline": shade, "outline_size": int(text.outline_size), "shift": Vector2(0.018, -0.018), "z": 0.014})
	layers.append({"name": node_name, "color": Color(String(text.color)), "outline": Color(String(text.outline)), "outline_size": int(text.outline_size), "shift": Vector2.ZERO, "z": 0.02})
	var priority := 0
	for layer in layers:
		var label := Label3D.new()
		label.name = layer.name
		label.text = words
		label.font = font
		label.font_size = int(text.size)
		label.pixel_size = float(text.pixel)
		label.modulate = layer.color
		label.outline_modulate = layer.outline
		label.outline_size = layer.outline_size
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		label.render_priority = priority
		label.outline_render_priority = priority - 1
		priority += 2
		label.position = CENTRE + Vector3(at.x + layer.shift.x, at.y + layer.shift.y, layer.z)
		label.rotation.z = tilt
		room.add_child(label)

## A chain from the sign's top corner (`top`, from its centre) up out of view.
static func _chain(room: Node3D, top: Vector2) -> void:
	var steel := StandardMaterial3D.new()
	steel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steel.albedo_color = Color("5a6266")
	var lit := steel.duplicate()
	lit.albedo_color = Color("9aa3a7")
	for i in 14:
		var link := MeshInstance3D.new()
		link.name = "ChainLink"
		var box := BoxMesh.new()
		var flat := i % 2 == 0
		box.size = Vector3(0.06 if flat else 0.022, 0.11, 0.022 if flat else 0.06)
		link.mesh = box
		link.material_override = lit if flat else steel
		link.position = CENTRE + Vector3(top.x, top.y + 0.04 + i * 0.085, -0.01)
		room.add_child(link)
