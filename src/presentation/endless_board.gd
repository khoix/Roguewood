extends ColorRect
## Shared, scrollable route, kit and intermission plaques.
var focused := false
var rows := VBoxContainer.new()

static func show_on(host: Node, heading: String, caption: String):
	var board = load("res://src/presentation/endless_board.gd").new()
	board.name = "EndlessBoard"
	board.color = Color("09131fea")
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(board)
	var center := CenterContainer.new()
	board.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	panel.add_child(margin)
	for edge in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+edge,16)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	margin.add_child(scroll)
	var fit := func():
		scroll.custom_minimum_size = Vector2(minf(650, board.size.x-96),minf(minf(690, board.size.y-100),board.rows.get_combined_minimum_size().y))
	board.resized.connect(fit)
	board.rows.minimum_size_changed.connect(fit)
	fit.call()
	scroll.add_child(board.rows)
	board.rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.rows.add_theme_constant_override("separation",12)
	board.line(heading,32,Color("ffda89"))
	board.line(caption,21,Color("c1e0e3"))
	return board

func line(text: String, font_size := 21, tint := Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	rows.add_child(label)

func action(label: String, callback: Callable, locked := false) -> Button:
	var button := Button.new()
	button.text = label
	button.disabled = locked
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 60
	button.add_theme_font_size_override("font_size",21)
	rows.add_child(button)
	button.pressed.connect(func():
		if not visible: return
		hide()
		get_parent().remove_child(self)
		queue_free()
		callback.call())
	if not locked and not focused:
		button.grab_focus()
		focused = true
	return button
