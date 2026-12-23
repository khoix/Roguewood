extends Control
## W20-17: one initial on a scoreboard drum. The Web build has no on-screen keyboard, so a
## phone player turns the letters: tap above or below the middle one, or drag. On a
## keyboard, Up and Down turn it and a typed letter sets it (`typed_letter`: go on to the
## next drum).
signal changed
signal typed_letter
const Ui = preload("res://src/presentation/house_ui_theme.gd")
const Score = preload("res://src/presentation/score_panel.gd")
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const STEP := 40.0 # a drag's length per letter
const TALL := 132.0
const BIG := Vector2(96, 192) # the run's end prompt
var letter := "A"
var reduced := false
var _drag := 0.0
var _moved := false
var _down := false
var _slide := 0.0 # letters still to roll past, for the drum's turn

static func turned(from: String, by: int) -> String:
	return LETTERS[posmod(LETTERS.find(from) + by, LETTERS.length())]

static func typed(unicode: int) -> String:
	var key := char(unicode).to_upper() if unicode > 0 else ""
	return key if key.length() == 1 and key in LETTERS else ""

func _init() -> void:
	custom_minimum_size = Vector2(62, TALL)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = false
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	_name_it()

func turn(by: int) -> void:
	letter = turned(letter, by)
	_slide = 0.0 if reduced else clampf(_slide + by, -2.0, 2.0)
	set_process(true)
	_name_it()
	queue_redraw()
	changed.emit()

func _name_it() -> void:
	accessibility_name = "Initial %s" % letter

func _process(delta: float) -> void:
	_slide = move_toward(_slide, 0.0, delta * 9.0)
	if _slide == 0.0: set_process(false)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
			_moved = false
			_drag = 0.0
			grab_focus()
		elif _down:
			_down = false
			if not _moved and Rect2(Vector2.ZERO, size).has_point(event.position):
				if event.position.y < size.y / 3.0: turn(-1)
				elif event.position.y > size.y * 2.0 / 3.0: turn(1)
		accept_event()
	elif event is InputEventMouseMotion and _down:
		_drag += event.relative.y
		while absf(_drag) >= STEP: # dragged down, the letter above comes in
			_moved = true
			turn(-1 if _drag > 0.0 else 1)
			_drag -= signf(_drag) * STEP
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		turn(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		accept_event()
	elif event.is_action_pressed("ui_up", true):
		turn(-1)
		accept_event()
	elif event.is_action_pressed("ui_down", true):
		turn(1)
		accept_event()
	elif event is InputEventKey and event.pressed and not event.echo and not typed(event.unicode).is_empty():
		letter = typed(event.unicode)
		_name_it()
		queue_redraw()
		changed.emit()
		typed_letter.emit()
		accept_event()

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_style_box(Score.inset_style(0), area)
	var third := size.y / 3.0
	# The drum's curve: darker toward its top and bottom edges.
	for i in 6:
		var shade := Color(0, 0, 0, 0.30 - i * 0.05)
		draw_rect(Rect2(1, 1 + i * 4, size.x - 2, 4), shade)
		draw_rect(Rect2(1, size.y - 5 - i * 4, size.x - 2, 4), shade)
	draw_style_box(Score.plate_style(), Rect2(4, third, size.x - 8, third))
	for step: int in [-1, 0, 1]:
		var at := size.y / 2.0 + (step + _slide) * third
		if at < third * 0.4 or at > size.y - third * 0.4: continue
		var middle := absf(at - size.y / 2.0) < third * 0.5
		var px := int((34 if middle else 21) * size.y / TALL)
		var ink := Ui.INK if middle else Color(Ui.IVORY, 0.55)
		draw_string(Ui.FONT, Vector2(0, at + px * 0.36), turned(letter, step), HORIZONTAL_ALIGNMENT_CENTER, size.x, px, ink)
	for up in [true, false]: # a chevron at each end: this way for the next letter
		var y := 8.0 if up else size.y - 8.0
		var tip := -4.0 if up else 4.0
		draw_polyline(PackedVector2Array([Vector2(size.x / 2.0 - 7, y - tip / 2.0), Vector2(size.x / 2.0, y + tip / 2.0), Vector2(size.x / 2.0 + 7, y - tip / 2.0)]), Ui.BRASS, 2.0, true)
	if has_focus():
		draw_style_box(get_theme_stylebox("focus", "Button"), area)
