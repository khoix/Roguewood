extends Node2D
## Read-only committed-throw art. Restoring a launch never emits a checkpoint cue.
const ID = "consumable.elbow_grease"
const Assets = preload("res://src/presentation/item_assets.gd")
var lab: Control
var glyph: Control
var armed_icon: TextureRect
var history: Array = []
var trail := PackedVector3Array()
var launch_id := ""
func _ready() -> void:
	glyph = preload("res://src/presentation/ability_glyph.gd").new()
	glyph.size = Vector2(64,64)
	glyph.hide()
	add_child(glyph)
	armed_icon = TextureRect.new()
	armed_icon.name = "ElbowGreaseArmed"
	armed_icon.texture = Assets.slot(ID,"icon")
	armed_icon.custom_minimum_size = Vector2(40,40)
	armed_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	armed_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	armed_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	armed_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	armed_icon.tooltip_text = "Elbow Grease · Mass ×1.5 · next throw"
	armed_icon.hide()
	lab.card_hand.status_row.add_child(armed_icon)
	lab.checkpoint_written.connect(_checkpoint)
func _checkpoint(phase: String) -> void:
	if phase != "committed" or lab._last_input.get("equipment",{}).get("tactical","") != ID: return
	var id: String = lab.lane.launch.get("launch_id","")
	if history.any(func(e): return e.launch_id == id): return
	var before: int = lab.motion.sound.played
	lab.motion.sound.cue(ID,Assets.slot(ID,"sound"),2)
	history.append({"launch_id":id,"audio":lab.motion.sound.played>before})
	glyph.show_cue(Assets.slot(ID,"activation"),lab.settings.reduced_motion or lab.settings.reduced_flash,Assets.slot(ID,"icon"))
func _process(_delta: float) -> void:
	if lab.run == null or lab.lane == null: return
	var enabled: bool = lab.motion.sound.enabled
	armed_icon.visible = enabled and lab.state in ["aim","holding"] and not lab.armed_tactical.is_empty() and lab._item_of(lab.armed_tactical) == ID and not lab.settings_panel.visible and not lab.motion.sound.panel.visible
	var active: bool = lab.state == "rolling" and lab._last_input.get("equipment",{}).get("tactical","") == ID
	var top: float = lab.hud.bar.get_global_rect().end.y
	if lab.hud.reaction.visible: top = maxf(top,lab.hud.reaction.get_global_rect().end.y)
	glyph.position = Vector2(12,top-lab.get_global_rect().position.y+8)
	glyph.enabled = enabled
	glyph.visible = active and enabled and glyph.style != null and glyph.age < glyph.style.duration and not lab.settings_panel.visible
	if not active or not enabled or lab.settings.reduced_motion or lab.settings.reduced_flash:
		trail.clear(); launch_id = ""
	else:
		var id: String = lab.lane.launch.get("launch_id","")
		if id != launch_id: trail.clear(); launch_id = id
		if is_instance_valid(lab.lane.ball):
			var at: Vector3 = lab.lane.ball.global_position
			at.y = .022
			if trail.is_empty() or trail[-1].distance_to(at) >= .08:
				trail.append(at)
				if trail.size() > 64: trail.remove_at(0)
	queue_redraw()
func _draw() -> void:
	if trail.size() < 2: return
	var points := PackedVector2Array()
	for at in trail: points.append(lab.screen_point(at))
	draw_polyline(points,Color("201c18"),9,true)
	draw_polyline(points,Color("6c5032"),3,true)
