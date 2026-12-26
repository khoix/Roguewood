extends Control
## Read-only tactical presentation; saved actions restore labels, never audio.
const Assets = preload("res://src/presentation/item_assets.gd")
var lab: Control
var marker: Label
var glyph: Control
var refit_glyph: Control
var played: Array = []
var waived := false
var audio_events: Array = []
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	marker = Label.new()
	marker.add_theme_font_size_override("font_size", 19)
	marker.add_theme_color_override("font_color", Color("f2d6a0"))
	marker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	marker.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(marker)
	glyph = preload("res://src/presentation/ability_glyph.gd").new()
	glyph.size = Vector2(48,48)
	add_child(glyph)
	refit_glyph = preload("res://src/presentation/ability_glyph.gd").new()
	refit_glyph.name = "RefitTransferCue"
	refit_glyph.hide()
	lab.card_hand.status_row.add_child(refit_glyph)
	lab.tactic_played.connect(_played)
	lab.hud.badge.draw.connect(_badge)
func _played(action: Dictionary) -> void:
	var id: String = action.item_id
	played.append(id)
	var target: Control = refit_glyph if id == "consumable.strip_and_refit" else glyph
	target.show_cue(Assets.slot(id,"activation"), lab.settings.reduced_motion or lab.settings.reduced_flash, Assets.slot(id,"icon"), action if action.kind in ["move_mod", "decree", "second_roll", "swap_charms", "keg", "quench", "brace", "blowdown", "replant", "turn_season", "tangle"] else {})
	var before: int = lab.motion.sound.played
	lab.motion.sound.cue(id, Assets.slot(id,"sound"), 2)
	audio_events.append(lab.motion.sound.played > before)
func _process(_delta: float) -> void:
	var lines: Array[String] = []
	waived = false
	for action in lab.frame_actions:
		match action.kind:
			"reserve_swap":
				if not action.get("restored", false): lines.append("Reserve Call · Pin %d · THIS FRAME ONLY" % action.position)
			"relocate_pin": lines.append("Nudge · Pin %d → spot %d" % [action.position, action.to])
			"waive_rule":
				waived = true
				lines.append("Rule Waiver · THIS FRAME ONLY")
			# W18-8 (AV-R4): Royal's two tacticals stay named for the frame they shape.
			"second_roll": lines.append("Second Audience · A second roll · THIS FRAME ONLY")
			"decree": lines.append("Royal Decree · Pin %d's Value ×2 · THIS FRAME ONLY" % int(action.position))
			# W19-10 (AV-SP3): Changeling names the two Charms it swapped.
			"swap_charms": lines.append("Changeling · Charms %d and %d swap · THIS FRAME ONLY" % [int(action.slots[0]), int(action.slots[1])])
			# W20-9 (E18-C46): Foundry's tacticals, named for the frame or roll they shape.
			"keg": lines.append("Powder Keg · Pin %d bursts as it falls · THIS FRAME ONLY" % int(action.position))
			"brace": lines.append("Hard Hat · Pins braced · ROLL %d" % int(action.roll))
			"blowdown": lines.append("Blowdown · Pressure Gauge lifted · THIS FRAME ONLY")
			# W21-12 (E18-C53): Nature's.
			"replant": lines.append("Replant · Pin %d stands again · THIS FRAME ONLY" % int(action.position))
			"turn_season": lines.append("Leap Year · Now %s · A SEASON AHEAD" % String(action.season).capitalize())
			"tangle": lines.append("Tanglevine · Pins %d and %d tied · THIS FRAME ONLY" % [int(action.spots[0]), int(action.spots[1])])
	if lab.match_mended: # E18-C26: lasts the match, so it shows on every frame after
		lines.append("Quick Fix · Rust lifted · THIS MATCH")
	if lab.match_quenched: # W20-9: likewise
		lines.append("Quench · No pin cracks · THIS MATCH")
	marker.text = "\n".join(lines)
	position = lab.card_hand.position + Vector2(0,-76)
	marker.position = Vector2(56,0)
	marker.size = Vector2(maxf(100, lab.card_hand.size.x-56),72)
	visible = lab.state in ["aim", "holding", "rolling", "result", "tactic"] and not lab.settings_panel.visible
	glyph.enabled = lab.motion.sound.enabled
	# W21-18: beside the assist panel the notices stand where the cue does, over it;
	# the cue then shows just above them.
	var told: Rect2 = lab.toasts.get_global_rect().grow(6)
	glyph.position = Vector2(0, told.position.y - position.y - glyph.size.y) if lab.toasts.is_visible_in_tree() and told.intersects(Rect2(position, glyph.size)) else Vector2.ZERO
	refit_glyph.enabled = lab.motion.sound.enabled
	refit_glyph.visible = refit_glyph.enabled and refit_glyph.style != null and refit_glyph.age < refit_glyph.style.duration and lab.state in ["aim","holding"] and not lab.settings_panel.visible and not lab.motion.sound.panel.visible
	lab.hud.badge.queue_redraw()
func _badge() -> void:
	if not waived: return
	var button: Button = lab.hud.badge
	button.draw_rect(Rect2(Vector2.ZERO,button.size), Color("f2d6a0"),false,2)
	button.draw_line(Vector2(5,3), Vector2(17,15), Color("f2d6a0"),2)
	button.draw_line(Vector2(17,3), Vector2(5,15), Color("f2d6a0"),2)
