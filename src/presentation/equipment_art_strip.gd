extends HFlowContainer
## Read-only visual inventory. Ordering comes from RunInventory; never handles input.
## A flow, so it wraps to the room its host gives it: one column in portrait's rail,
## rows in landscape's Charms panel.
const Assets = preload("res://src/presentation/item_assets.gd")
var lab: Control
var _signature := ""
const SLOT := 44.0

func _ready() -> void:
	name = "EquipmentArtStrip"
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("h_separation", 4)
	add_theme_constant_override("v_separation", 4)

static func _plain_frame() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101820")
	style.border_color = Color("c4b59c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(6)
	return style

var _kit_checked := "-"
var _kit_has_art := false
func _process(_delta: float) -> void:
	if lab.run == null: return
	visible = lab.state in ["aim", "holding", "rolling", "result", "frame_done"] and not lab.settings_panel.visible and not lab.score_panel.visible and not lab.hud.reaction.visible
	var ids: Array = lab.run.charms.map(func(entry): return String(entry.item_id))
	var kit_id: String = lab.content.get("kit", {}).get("id", "")
	# PERF-8: whether the kit has art is asked once per kit, not loaded every frame
	# (at Low texture detail, once its art had been swapped for a copy, every frame
	# loaded the kit's full-size sheet again).
	if kit_id != _kit_checked:
		_kit_checked = kit_id
		_kit_has_art = Assets.slot(kit_id, "in_play") is Texture2D
	if _kit_has_art: ids.push_front(kit_id)
	var signature := str(ids)
	if signature != _signature:
		_signature = signature
		for child in get_children():
			remove_child(child)
			child.queue_free()
		for id in ids:
			var texture := Assets.slot(id, "in_play") as Texture2D
			# Authored Charm contracts have an icon, not a separate in-play slot.
			# Reuse that identity in the hand-free inventory without inventing an ID.
			if texture == null and String(id).begins_with("charm."):
				texture = Assets.slot(id, "icon") as Texture2D
			# A Charm whose art is still to come keeps its slot: the Charm mark, dimmed
			# (coordinator: an owned Charm must never be missing from the inventory).
			var pending := texture == null and String(id).begins_with("charm.")
			if pending: texture = load("res://assets/ui/cards/charm.svg")
			if texture == null: continue
			var panel := PanelContainer.new()
			panel.name = id.replace(".", "_")
			panel.mouse_filter = MOUSE_FILTER_IGNORE
			panel.set_meta("art_pending", pending)
			var frame := Assets.slot(id, "rarity_treatment") as StyleBox
			panel.add_theme_stylebox_override("panel", frame if frame != null else _plain_frame())
			var box := VBoxContainer.new()
			box.name = "Body"
			box.mouse_filter = MOUSE_FILTER_IGNORE
			panel.add_child(box)
			var art := TextureRect.new()
			art.name = "Identity"
			art.texture = texture
			art.texture_filter = TEXTURE_FILTER_NEAREST
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art.custom_minimum_size = Vector2(48, 48)
			art.mouse_filter = MOUSE_FILTER_IGNORE
			if pending: art.modulate = Color(1, 1, 1, 0.45)
			box.add_child(art)
			var label := Label.new()
			label.text = String(lab.run.item(id).name).replace(" ", "\n")
			label.add_theme_font_size_override("font_size", 16)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.mouse_filter = MOUSE_FILTER_IGNORE
			box.add_child(label)
			add_child(panel)
	# UI-3 (Claude integration): the match layout seats the strip in its Charms
	# row as small icons, out of the lane; otherwise it floats centred as before.
	var hosted := get_parent() != null and get_parent().has_meta("hosts_equipment_strip")
	for panel in get_children():
		var body: Node = panel.get_node_or_null("Body")
		if body == null: continue
		# Hosted, every slot is 44 px square whatever its rarity frame's margins.
		var frame := (panel as Control).get_theme_stylebox("panel").get_minimum_size()
		(body.get_node("Identity") as Control).custom_minimum_size = Vector2(maxf(SLOT - frame.x, 20.0), maxf(SLOT - frame.y, 20.0)) if hosted else Vector2(48, 48)
		# Hosted, only the identity shows: a name or a counter under it (the Spare
		# Jar's) would make every slot in the rail as tall as the tallest.
		for child in body.get_children():
			if child.name != "Identity": child.visible = not hosted
	if not hosted:
		position = Vector2(maxf(16, (lab.size.x - get_combined_minimum_size().x) * 0.5), lab.status.position.y + lab.status.size.y + 12)
