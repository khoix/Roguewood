extends Node2D
## AV-S1: read-only inventory cues. No scoring, inventory or physics writes.
const Rules = preload("res://src/rules/rival_rules.gd")
var lab: Control
var copy_target := ""
var copy_path := PackedVector2Array()
var copy_arrow := PackedVector2Array()

static func right_target(charms: Array) -> String:
	for i in charms.size():
		if charms[i].get("item_id", "") == "charm.carbon_copy":
			return String(charms[i + 1].get("item_id", "")) if i + 1 < charms.size() else ""
	return ""

func _ready() -> void:
	process_priority = 10 # after hand/Charm-strip layout
	z_index = 20 # above the landscape Charm panel background

func _process(_delta: float) -> void:
	if lab.run == null: return
	_update_rebuilt_material()
	_update_modifications()
	copy_target = right_target(lab.run.charms)
	copy_path.clear()
	copy_arrow.clear()
	var strip: Control = lab.motion.equipment_art
	var source: Control = strip.get_node_or_null("charm_carbon_copy")
	if source != null:
		source.tooltip_text = "Copy of " + String(lab.run.item(copy_target).get("name", copy_target)) if not copy_target.is_empty() else "No Charm to the right"
		source.set_meta("copy_target", copy_target)
		var target: Control = strip.get_child(source.get_index() + 1) if not copy_target.is_empty() and source.get_index() + 1 < strip.get_child_count() else null
		if target != null and strip.is_visible_in_tree() and lab.motion.sound.enabled:
			var a := source.get_global_rect()
			var b := target.get_global_rect()
			var start := Vector2(a.end.x, a.get_center().y)
			var end := Vector2(b.position.x, b.get_center().y)
			var direction := Vector2.RIGHT
			if absf(a.get_center().y - b.get_center().y) > a.size.y * 0.5:
				end = Vector2(b.end.x, b.get_center().y)
				direction = Vector2.LEFT
				var edge := maxf(a.end.x, b.end.x) + 7.0
				copy_path = PackedVector2Array([to_local(start), to_local(Vector2(edge, start.y)), to_local(Vector2(edge, end.y)), to_local(end)])
			else:
				# Four-pixel slot gaps cannot carry a readable arrow: route below the row.
				start = Vector2(a.get_center().x, a.end.y)
				end = Vector2(b.get_center().x, b.end.y)
				direction = Vector2.UP
				var edge := maxf(a.end.y, b.end.y) + 7.0
				copy_path = PackedVector2Array([to_local(start), to_local(Vector2(start.x, edge)), to_local(Vector2(end.x, edge)), to_local(end)])
			var tip := to_local(end)
			var normal := Vector2(-direction.y, direction.x)
			copy_arrow = PackedVector2Array([tip - direction * 5.0 + normal * 4.0, tip, tip - direction * 5.0 - normal * 4.0])
	for uid in lab.card_hand.buttons:
		var card: Control = lab.card_hand.buttons[uid]
		var badge: Label = card.get_node_or_null("RebuiltHistory")
		var entry: Dictionary = lab.run.cards.get(uid, {})
		if entry.get("item_id", "") != "ball.rebuilt":
			if badge != null: badge.hide()
			continue
		if badge == null:
			badge = Label.new()
			badge.name = "RebuiltHistory"
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge.add_theme_color_override("font_color", Color("ffe2ad"))
			badge.add_theme_color_override("font_outline_color", Color("101820"))
			badge.add_theme_constant_override("outline_size", 6)
			card.add_child(badge)
		var carried := int(entry.get("growth", 0))
		badge.text = "%d mods" % carried
		badge.tooltip_text = "Modifications carried: %d" % carried
		badge.set_meta("carried_modifications", carried)
		badge.add_theme_font_size_override("font_size", 14 if card.size.x < 130 else 18)
		badge.position = Vector2(4, card.size.y * 0.68)
		badge.size = Vector2(card.size.x - 8, 24)
		badge.visible = lab.motion.sound.enabled
	queue_redraw()

func _draw() -> void:
	if copy_path.size() < 2: return
	draw_polyline(copy_path, Color("101820"), 5, true)
	draw_polyline(copy_path, Color("e8a35e"), 2, true)
	draw_polyline(copy_arrow, Color("ffe2ad"), 2, true)

func _update_rebuilt_material() -> void:
	if lab.lane == null: return
	var carried := int(lab.run.cards.get(lab.armed_ball, {}).get("growth", 0))
	if lab.state in ["rolling", "result", "scoring", "frame_done"]:
		carried = int(lab.frame_growth.get(lab.roll_index, 0))
	for body in [lab.lane.ball, lab.lane.aim_ball]:
		if not is_instance_valid(body) or body.get_meta("art_item_id", "") != "ball.rebuilt": continue
		for child in body.get_children():
			if child is MeshInstance3D and child.material_override is ShaderMaterial:
				var material: ShaderMaterial = child.material_override
				if not material.has_meta("salvage_private"):
					material = material.duplicate()
					material.set_meta("salvage_private", true)
					child.material_override = material
				material.set_shader_parameter("carried_modifications", carried)
				break

func _update_modifications() -> void:
	if lab.lane == null: return
	var rules: Array = lab.active_rules()
	var effective: Dictionary = Rules.frame_loadout(rules, lab.run.loadout(), lab.run.item).get("pin_mods", {})
	for position in lab.lane.pins:
		var overlay = lab.lane.pins[position].get_node_or_null("ModificationOverlay")
		if overlay != null and overlay.item_id == "pin_mod.copper_coating":
			overlay.set_active(effective.get(position, "") == overlay.item_id, lab.motion.sound.enabled)
	for body in [lab.lane.ball, lab.lane.aim_ball]:
		if not is_instance_valid(body): continue
		var overlay = body.get_node_or_null("ModificationOverlay")
		if overlay != null and overlay.item_id == "ball_mod.title_weld":
			overlay.set_active(Rules.mod_plays(rules, lab.run.item(overlay.item_id)), lab.motion.sound.enabled)
	for uid in lab.card_hand.buttons:
		var mod: String = lab.run.card_mod(uid)
		if mod != "ball_mod.title_weld": continue
		var badge = lab.card_hand.buttons[uid].get_node_or_null("ModificationBadge")
		if badge != null:
			var active: bool = Rules.mod_plays(rules, lab.run.item(mod))
			badge.self_modulate = Color.WHITE if active else Color("686d72")
			badge.tooltip_text = "Title Weld · active through Rust" if Rules.mods_off(rules) and active else "Title Weld"
