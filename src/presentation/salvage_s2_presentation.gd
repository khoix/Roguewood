extends Node2D
## AV-S2 read-only Spread reach. No inventory, rules, physics or UI input writes.
const Rules = preload("res://src/rules/rival_rules.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
var lab: Control
var links: Dictionary = {}
var link_active: Dictionary = {}
var effects_enabled := true
var deck: Node3D
var map_art: Node2D
var _signature := ""
var metals: Dictionary = {}
var rail_path := PackedVector3Array()
var rail_launch := ""
var cued_launch := ""
var roll_glyph: Control

func _ready() -> void:
	process_priority = 12
	roll_glyph = preload("res://src/presentation/ability_glyph.gd").new()
	roll_glyph.size = Vector2(64,64)
	add_child(roll_glyph)
	map_art = Node2D.new()
	map_art.name = "SpreadReachArt"
	map_art.z_index = 2
	lab.pins_view.add_child(map_art)
	map_art.draw.connect(_draw_map)

func _process(_delta: float) -> void:
	if lab.run == null or lab.lane == null: return
	links.clear()
	for origin in lab.run.mod_links:
		var target := int(lab.run.mod_links[origin])
		if lab.run.rack.get(origin, {}).get("mod", "") == "pin_mod.spread" and target in lab.run.link_choices(origin):
			links[int(origin)] = target
	var effective: Dictionary = {} if links.is_empty() else Rules.frame_loadout(lab.active_rules(), lab.run.loadout(), lab.run.item).get("pin_mods", {})
	link_active.clear()
	for origin in links: link_active[origin] = effective.get(origin, "") == "pin_mod.spread"
	effects_enabled = lab.motion.sound.enabled
	var anchor = lab.lane.pins.get(1)
	var signature := str(links) + ":" + str(anchor.get_instance_id() if is_instance_valid(anchor) else 0)
	if signature != _signature or not is_instance_valid(deck) or deck.is_queued_for_deletion():
		_signature = signature
		_rebuild_deck()
	for origin in metals:
		var metal: StandardMaterial3D = metals[origin]
		metal.albedo_color = Color("edb16c") if link_active.get(origin, false) else Color("4b5359")
		# PERF-7: the glow by energy; emission stays on (switching it changes the shader).
		metal.emission_enabled = true
		metal.emission = Color("b8783c")
		metal.emission_energy_multiplier = .35 if link_active.get(origin, false) and effects_enabled else 0.0
	if is_instance_valid(deck): deck.visible = effects_enabled
	_update_attachments()
	_update_rail()
	_update_roll_cue()
	map_art.queue_redraw()
	queue_redraw()

func _point(position: int) -> Vector3:
	var spot := Lane.spot(position)
	return Lane.world(spot.x, spot.y, .025)

func _rebuild_deck() -> void:
	if is_instance_valid(deck) and not deck.is_queued_for_deletion():
		deck.get_parent().remove_child(deck)
		deck.queue_free()
	deck = Node3D.new()
	deck.name = "SpreadReach"
	lab.lane.add_child(deck)
	metals.clear()
	for origin in links:
		var metal := StandardMaterial3D.new()
		metal.metallic = .4
		metal.roughness = .5
		metals[origin] = metal
		var a := _point(origin)
		var b := _point(links[origin])
		var strap := BoxMesh.new()
		strap.size = Vector3(.022, .012, a.distance_to(b))
		var bridge := _mesh(strap, (a + b) * .5, metal)
		bridge.name = "Link_%d_%d" % [origin, links[origin]]
		bridge.look_at(b, Vector3.UP)
		bridge.set_meta("origin", origin)
		bridge.set_meta("target", links[origin])
		# Slot markers stay at the linked spots when a pin moves or falls.
		for point in [a, b]:
			var ring := TorusMesh.new()
			ring.inner_radius = .067
			ring.outer_radius = .090
			ring.rings = 24
			ring.ring_segments = 6
			_mesh(ring, point, metal)

func _mesh(shape: Mesh, at: Vector3, metal: StandardMaterial3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = metal
	node.position = at
	deck.add_child(node)
	return node

func _draw_map() -> void:
	if not effects_enabled or not lab.pins_view.visible: return
	for origin in links:
		var source: Control = lab.pins_view.tile("Pin_%d" % origin)
		var target: Control = lab.pins_view.tile("Pin_%d" % links[origin])
		if source == null or target == null: continue
		var a := source.get_global_rect()
		var b := target.get_global_rect()
		var direction := (b.get_center() - a.get_center()).normalized()
		var start := a.get_center()
		var end := b.get_center()
		# Terminate at card borders, never across their illustration or labels.
		if absf(direction.y) > .1:
			start.y += signf(direction.y) * a.size.y * .5
			end.y -= signf(direction.y) * b.size.y * .5
		else:
			start.x += signf(direction.x) * a.size.x * .5
			end.x -= signf(direction.x) * b.size.x * .5
		start = map_art.to_local(start)
		end = map_art.to_local(end)
		var color := Color("e8a35e") if link_active.get(origin, false) else Color("737b80")
		map_art.draw_line(start, end, Color("101820"), 6, true)
		map_art.draw_line(start, end, color, 3, true)
		var forward := (end - start).normalized()
		var normal := Vector2(-forward.y, forward.x)
		map_art.draw_polyline(PackedVector2Array([end-forward*6+normal*4,end,end-forward*6-normal*4]), color, 2, true)
		for rect in [a, b]:
			map_art.draw_rect(Rect2(map_art.to_local(rect.position),rect.size).grow(1),color,false,2)

func _update_attachments() -> void:
	var rules: Array = lab.active_rules()
	var has_box: bool = lab.run.rack.values().any(func(e): return e.get("mod", "") in ["pin_mod.strongbox", "pin_mod.patch"])
	var effective: Dictionary = Rules.frame_loadout(rules, lab.run.loadout(), lab.run.item).get("pin_mods", {}) if has_box else {}
	for position in lab.lane.pins:
		var overlay = lab.lane.pins[position].get_node_or_null("ModificationOverlay")
		if overlay != null and overlay.item_id in ["pin_mod.strongbox", "pin_mod.patch"]:
			overlay.set_active(effective.get(position, "") == overlay.item_id, effects_enabled)
	for uid in lab.card_hand.buttons:
		var badge = lab.card_hand.buttons[uid].get_node_or_null("ModificationBadge")
		if badge == null: continue
		var id: String = lab.run.card_mod(uid)
		if id in ["ball_mod.ballast", "ball_mod.true_rail"]:
			badge.set_meta("salvage_s2", true)
			badge.self_modulate = Color.WHITE if Rules.mod_plays(rules, lab.run.item(id)) else Color("686d72")
		elif badge.has_meta("salvage_s2"):
			badge.self_modulate = Color.WHITE
			badge.remove_meta("salvage_s2")
	for body in [lab.lane.ball, lab.lane.aim_ball]:
		if not is_instance_valid(body): continue
		var overlay = body.get_node_or_null("ModificationOverlay")
		if overlay != null and overlay.item_id in ["ball_mod.ballast", "ball_mod.true_rail"]:
			overlay.set_active(Rules.mod_plays(rules, lab.run.item(overlay.item_id)), effects_enabled)

func _update_rail() -> void:
	if lab.state != "rolling" or not effects_enabled or not bool(lab.lane.rules.get("drift_hold", false)) or lab.frame_mods.get(lab.roll_index, "") != "ball_mod.true_rail":
		rail_path.clear()
		rail_launch = ""
		return
	var launch_id: String = lab.lane.launch.get("launch_id", "")
	if launch_id != rail_launch:
		rail_path.clear()
		rail_launch = launch_id
	var point: Vector3 = lab.lane.ball.global_position
	point.y = .020
	if rail_path.is_empty() or rail_path[-1].distance_to(point) >= .08:
		rail_path.append(point)
		if rail_path.size() > 64: rail_path.remove_at(0)

func _draw() -> void:
	if rail_path.size() < 2: return
	var points := PackedVector2Array()
	for point in rail_path: points.append(lab.screen_point(point))
	draw_polyline(points,Color("15252b"),5,true)
	draw_polyline(points,Color("e3b577"),2,true)


func _update_roll_cue() -> void:
	roll_glyph.enabled = effects_enabled
	roll_glyph.visible = lab.state == "rolling" and not lab.settings_panel.visible
	# Stable HUD-adjacent position leaves the trajectory unobstructed.
	roll_glyph.position = Vector2(lab.size.x - 72, lab.hud.bar.get_global_rect().end.y - lab.get_global_rect().position.y + 6)
	if lab.state != "rolling": return
	var id: String = lab.frame_mods.get(lab.roll_index, "")
	var event := preload("res://src/presentation/salvage_s2_events.gd").launch_cue(id, lab.lane.launch, lab.lane.rules)
	if event.is_empty() or event.launch_id == cued_launch: return
	cued_launch = event.launch_id
	lab.motion.abilities.cue(id, "committed_launch", false, event)
	var assets = preload("res://src/presentation/item_assets.gd")
	roll_glyph.show_cue(assets.slot(id,"activation"), lab.settings.reduced_motion or lab.settings.reduced_flash, assets.slot(id,"icon"), event)
