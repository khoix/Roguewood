extends Node2D
## Cosmetic Rust protection map. Effective loadout is read; no rules/UI input writes.
const Rules = preload("res://src/rules/rival_rules.gd")
const Neighbours = preload("res://src/rules/frame_rules.gd")
var lab: Control
var states: Dictionary = {}
var links: Array = []
var map_art: Node2D
var quick_status: TextureRect
func _ready() -> void:
	quick_status = TextureRect.new()
	quick_status.name = "QuickFixStatus"
	quick_status.texture = preload("res://src/presentation/item_assets.gd").slot("consumable.quick_fix","icon")
	quick_status.custom_minimum_size = Vector2(40,40)
	quick_status.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quick_status.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	quick_status.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	quick_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_status.tooltip_text = "Quick Fix · Rust lifted · THIS MATCH"
	quick_status.hide()
	lab.card_hand.status_row.add_child(quick_status)
	map_art = Node2D.new()
	map_art.name = "RepairProtectionArt"
	map_art.z_index = 3
	lab.pins_view.add_child(map_art)
	map_art.draw.connect(_draw_map)
func _process(_delta: float) -> void:
	quick_status.visible = lab.match_mended and lab.state in ["aim","holding"] and lab.motion.sound.enabled and not lab.settings_panel.visible and not lab.motion.sound.panel.visible
	states.clear(); links.clear()
	if lab.run != null and Rules.mods_off(lab.active_rules()):
		var loadout: Dictionary = lab.run.loadout()
		var effective: Dictionary = Rules.frame_loadout(lab.active_rules(),loadout,lab.run.item).get("pin_mods",{})
		for position in loadout.get("pin_mods",{}): states[position] = effective.has(position)
		for origin in loadout.get("pin_mods",{}):
			if loadout.pin_mods[origin] != "pin_mod.patch": continue
			for target in Neighbours.NEIGHBOURS.get(origin,[]):
				if states.get(target,false): links.append([origin,target])
	map_art.queue_redraw()
func _draw_map() -> void:
	if not lab.pins_view.visible or not lab.motion.sound.enabled: return
	for pair in links:
		var a: Control = lab.pins_view.tile("Pin_%d" % pair[0])
		var b: Control = lab.pins_view.tile("Pin_%d" % pair[1])
		if a == null or b == null: continue
		var ar := a.get_global_rect(); var br := b.get_global_rect()
		var start := ar.get_center(); var end := br.get_center()
		var direction := (end-start).normalized()
		start += direction * minf(ar.size.x,ar.size.y)*.5
		end -= direction * minf(br.size.x,br.size.y)*.5
		map_art.draw_line(map_art.to_local(start),map_art.to_local(end),Color("e8a35e"),2,true)
	for position in states:
		var tile: Control = lab.pins_view.tile("Pin_%d" % position)
		if tile == null: continue
		var rect := tile.get_global_rect()
		var at := map_art.to_local(rect.end)-Vector2(17,17)
		var color := Color("edbd76") if states[position] else Color("92989a")
		if states[position]:
			map_art.draw_polyline(PackedVector2Array([at+Vector2(0,4),at+Vector2(3,7),at+Vector2(9,0)]),color,2,true)
		else: map_art.draw_line(at,at+Vector2(8,8),color,2,true)
