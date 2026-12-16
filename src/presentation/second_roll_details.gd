extends ColorRect
## Read-only, scrollable details. Populated only on a tap, separate from the
## animated ScorePanel so reviewing a previous bank can never bank it again.
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
var sheet: PanelContainer
var body: RichTextLabel
var close_button: Button

func _ready() -> void:
	name = "SecondRollDetails"
	color = UiTheme.SCRIM
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 20.0, 18.0))
	add_child(sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	sheet.add_child(box)
	var title := Label.new()
	title.text = "Second roll"
	title.add_theme_font_size_override("font_size", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	body = RichTextLabel.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", 19)
	body.add_theme_constant_override("line_separation", 4)
	body.focus_mode = FOCUS_ALL
	box.add_child(body)
	close_button = Button.new()
	close_button.text = "Back to the lane"
	close_button.custom_minimum_size.y = 56
	close_button.pressed.connect(hide)
	box.add_child(close_button)
	# Keep keyboard and controller navigation on this sheet.
	for control in [body, close_button]:
		var other: NodePath = control.get_path_to(body if control == close_button else close_button)
		control.focus_next = other
		control.focus_previous = other
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			control.set_focus_neighbor(side, other)
	resized.connect(_place)
	_place()
	hide()

func _place() -> void:
	sheet.size = Vector2(minf(size.x - 32, 492), minf(size.y - 56, 680))
	sheet.position = ((size - sheet.size) * 0.5).round()

func _heading(line: String) -> void:
	body.push_color(UiTheme.SEA_GLASS)
	body.add_text(line + "\n")
	body.pop()

func _score(label: String, outcome: Dictionary) -> void:
	if not outcome.is_empty():
		body.add_text("%s   %s × %s → %s\n" % [label, ScoreLog._n(outcome.value), ScoreLog._n(outcome.mult), ScoreLog._n(outcome.score)])

func open(data: Dictionary, last: Dictionary) -> void:
	body.clear()
	_heading("Standing pins")
	body.add_text(", ".join(data.standing.map(func(p): return str(p))) + "\n")
	if not data.nudge.is_empty():
		body.add_text("Pin %d moved to spot %d.\n" % [data.nudge.pin, data.nudge.spot])
	if not data.bonuses.is_empty():
		_heading("\nStanding bonuses")
		for bonus in data.bonuses:
			body.add_text(bonus.label + (" · pin %d" % bonus.position if bonus.position else "") + "\n")
	_heading("\nEstimates · Value × Mult")
	if data.sweep:
		body.add_text("Clean Sweep banks 0 for any open frame.\n")
	else:
		_score("Miss", data.leave)
	if data.spare.is_empty():
		body.add_text("Spare score depends on how the pins fall.\n")
	else:
		_score("Spare", data.spare)
	var line := "automatic hook" if data.auto_hook else "straight"
	body.add_text("\n%s · %s, no rebound. A miss leaves the rack." % [data.ball_name, line])
	if not data.spare.is_empty():
		body.add_text(" The spare assumes a Clean hit.")
	body.add_text("\n")
	if not last.is_empty():
		_heading("\nLast frame · %s banked" % ScoreLog._n(last.banked))
		for step in last.steps:
			body.add_text(str(step.text) + "\n")
	move_to_front()
	show()
	close_button.grab_focus()
	body.scroll_to_line(0)

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not sheet.get_rect().has_point(event.position):
		hide()
		accept_event()
