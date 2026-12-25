extends PanelContainer
## Readable frame resolution: Pin Value × Mult counters, a flat ten-slot rack showing
## which roll took each pin, and the ordered calculation log revealed one step at a
## time at 1×/2×/4× (Skip shows everything). It only replays ScoreLog steps copied
## from the resolver, so nothing here can change the banked score.
## Developmental look; final presentation, VFX and audio are E12/E20.
signal step_revealed(step: Dictionary, index: int, skipped: bool)
signal finished
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const STEP_SEC := 0.3
## UI-83: a changed Value or Mult swells to this size, then settles, within one step.
const PULSE := 1.35
const PULSE_UP := 0.08
const PULSE_DOWN := 0.16
const ROLL_COLORS := [Color(0.95, 0.55, 0.25), Color(0.35, 0.8, 1.0)]
const HIGHLIGHT := Color(1.0, 0.9, 0.3)
const ICONS := "res://assets/ui/cards/"

var steps: Array = []
var shown := 0
var playing := false
var reduced_motion := false
var _accent: Tween
var header: Label
var counters: Label
var rack_view: Control
var log_list: VBoxContainer
var log_scroll: ScrollContainer
var hint: Label
var notes_scroll: ScrollContainer
var notes: HBoxContainer
var _note_edges: Control
var _taken_frame := -1
var _roll_of: Dictionary = {}
var _standing: Array = []
var _timer := 0.0
var _skipping := false
## UI-8 (owner's play notes, 2026-11-15): the log's text is sized to the review's
## width (the longest line of the frame fills it, between these sizes) instead of a
## fixed 21 px that left half the panel empty.
const LOG_MIN := 21
const LOG_MAX := 28
var log_font := LOG_MIN

func _ready() -> void:
	name = "ScorePanel"
	add_theme_stylebox_override("panel", preload("res://src/presentation/house_ui_theme.gd").frame("menu", 20.0, 16.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	box.sort_children.connect(_lift_notes.bind(box))
	var header_row := HBoxContainer.new()
	header_row.custom_minimum_size.y = 64
	box.add_child(header_row)
	header = Label.new()
	header.name = "ScoreHeader"
	header.add_theme_font_size_override("font_size", 30)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_row.add_child(header)
	# UI-80 (owner, 2026-12-05: "stylize the Value/Mult-Total area so it isn't just
	# plain text. Same for 'Frame' line"): the title as a FRAME plaque and the mark in
	# its colour, centred on the panel; `header` keeps the plain title for any reader.
	header.hide()
	_title_box = HBoxContainer.new()
	_title_box.name = "FrameTitle"
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_box.add_theme_constant_override("separation", 12)
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(_title_box)
	header_row.move_child(_title_box, 0)
	# Centred on the row itself: the ability glyph beside it in the row must not
	# push it left (the row has sorted its children when this signal fires).
	header_row.sort_children.connect(func():
		_title_box.size.x = _title_box.get_combined_minimum_size().x
		_title_box.position.x = (header_row.size.x - _title_box.size.x) / 2.0)
	# UI-50 (owner, 2026-11-24: "horizontally center the charm effects. And make sure
	# to handle x-overflow when there are more than fit the width"): the Charm notes
	# (Trophy Case, Late Rally, Spare Jar) share one row under the header, centred;
	# when they are wider than the panel the row scrolls sideways (a drag) inside it.
	notes_scroll = ScrollContainer.new()
	notes_scroll.name = "CharmNotes"
	notes_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# No scrollbar (it would push the rack down); a drag scrolls, and fades with
	# arrows at the edges show there is more.
	notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	notes_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	notes_scroll.hide()
	box.add_child(notes_scroll)
	notes = HBoxContainer.new()
	notes.name = "Notes"
	notes.alignment = BoxContainer.ALIGNMENT_CENTER
	notes.add_theme_constant_override("separation", 8)
	notes.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notes_scroll.add_child(notes)
	_note_edges = Control.new()
	_note_edges.name = "NoteEdges"
	_note_edges.top_level = true
	_note_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_edges.draw.connect(_draw_note_edges)
	notes_scroll.add_child(_note_edges)
	var row := HBoxContainer.new()
	_rack_row = row
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER # UI-3: the review is centred
	box.add_child(row)
	rack_view = Control.new()
	rack_view.name = "RackDiagram"
	rack_view.custom_minimum_size = Vector2(210, 190)
	rack_view.draw.connect(_draw_rack)
	row.add_child(rack_view)
	counters = Label.new()
	counters.name = "ScoreCounters"
	counters.add_theme_font_size_override("font_size", 34)
	counters.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# UI-49 (owner, 2026-11-24: "the pin status is moving laterally with text changes
	# and needs to be fixed in place"): the counters keep one width, their width at
	# three-digit numbers, so the centred row (and the rack in it) no longer moves as
	# the numbers change. Wider numbers shrink to fit it.
	counters.clip_text = true
	row.add_child(counters)
	# UI-80: the counters as a small tally: Value and Mult right-aligned with their
	# units, a brass rule, then the total on a brass plate. `counters` keeps the text.
	counters.hide()
	_tally = VBoxContainer.new()
	_tally.name = "ScoreTally"
	_tally.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tally.add_theme_constant_override("separation", 4)
	_tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_tally)
	_value_number = _tally_row("ValueRow", "", "VALUE", VALUE_INK)
	_mult_number = _tally_row("MultRow", "×", "MULT", MULT_INK)
	_tally_rule = ColorRect.new()
	_tally_rule.custom_minimum_size.y = 2
	_tally_rule.color = Color(BRASS, 0.55)
	_tally_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tally.add_child(_tally_rule)
	_total_plate = PanelContainer.new()
	_total_plate.name = "TotalPlate"
	_total_plate.add_theme_stylebox_override("panel", plate_style())
	_total_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tally.add_child(_total_plate)
	_total_number = Label.new()
	_total_number.name = "Total"
	_total_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_total_number.add_theme_color_override("font_color", Color("1c140a"))
	_total_plate.add_child(_total_number)
	log_scroll = ScrollContainer.new()
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	log_scroll.custom_minimum_size = Vector2(0, 150)
	log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# UI-79 (owner, 2026-12-05: "darkened the background of the pin tally log and give
	# it a very thin border"): a darker inset with a hairline edge.
	log_scroll.add_theme_stylebox_override("panel", inset_style())
	box.add_child(log_scroll)
	log_list = VBoxContainer.new()
	log_list.name = "CalculationLog"
	log_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_scroll.add_child(log_list)
	log_scroll.resized.connect(_fit_log)
	# UI-5 (owner, 2026-11-10): no Speed or Skip buttons. While the chain is still
	# counting, a tap on the review (or the accept key) finishes it at once.
	focus_mode = Control.FOCUS_ALL
	hint = Label.new()
	hint.name = "FinishHint"
	hint.text = "Tap to finish"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hint)

## A press anywhere on the review finishes a reveal that is still counting. The
## press is taken, so it never also lands on a chain line under the finger.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	var press: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not press or not get_global_rect().has_point(event.position):
		return
	if playing:
		_taken_frame = Engine.get_process_frames()
		skip()
		get_viewport().set_input_as_handled()
	elif _taken_frame == Engine.get_process_frames():
		get_viewport().set_input_as_handled() # the mouse press a touch also sends

func _gui_input(event: InputEvent) -> void:
	if playing and event.is_action_pressed("ui_accept"):
		skip()
		accept_event()

## UI-3: a shorter, centred review for portrait phones; the full size otherwise.
func fit(portrait: bool) -> void:
	header.get_parent().custom_minimum_size.y = 40 if portrait else 64
	header.add_theme_font_size_override("font_size", 26 if portrait else 30)
	rack_view.custom_minimum_size = Vector2(190, 160) if portrait else Vector2(210, 190)
	_counter_size = 32 if portrait else 34
	counters.add_theme_font_size_override("font_size", _counter_size)
	_fit_counters()
	log_scroll.custom_minimum_size.y = 72 if portrait else 150
	hint.add_theme_font_size_override("font_size", UiTheme.pick(16, 22))
	_rack_row.add_theme_constant_override("separation", UiTheme.pick(24, 10))
	for unit in _tally.find_children("Unit", "Label", true, false): unit.add_theme_font_size_override("font_size", _tally_unit())
	if UiTheme.large: # W21-4: a bigger rack and legend; sideways the list gives the room
		if not portrait: header.get_parent().custom_minimum_size.y = 36
		rack_view.custom_minimum_size = Vector2(258, 214) if portrait else Vector2(244, 178)
		_counter_size = 30
		log_scroll.custom_minimum_size.y = 72
		_fit_counters()
	rack_view.queue_redraw()

func _tally_unit() -> int:
	return UiTheme.pick(TALLY_UNIT, 24)

## reports: the frame's LaneWorld reports, used only for roll attribution.
## `_pace` is accepted and ignored: the reveal has one pace since UI-5, and the art
## journeys that replay a frame still pass the speed they used to choose.
func play(frame_steps: Array, reports: Array, title: String, _pace: int = 1) -> void:
	steps = frame_steps
	shown = 0
	_timer = 0.0
	playing = true
	header.text = title
	_show_title(title)
	_roll_of = {}
	for report in reports:
		for position in report.roll_result.fallen_positions:
			_roll_of[int(position)] = int(report.roll_result.roll_index)
	_standing = reports[-1].knockdown_log.standing.duplicate()
	for child in log_list.get_children():
		child.queue_free()
	_fit_log()
	hint.modulate.a = 1.0
	show()
	if is_inside_tree() and get_viewport().gui_get_focus_owner() == null: grab_focus()
	_reveal()

func _process(delta: float) -> void:
	_show_notes()
	if not playing:
		return
	_timer += delta
	while playing and _timer >= STEP_SEC:
		_timer -= STEP_SEC
		_reveal()

func _reveal() -> void:
	if shown >= steps.size():
		_finish()
		return
	var step: Dictionary = steps[shown]
	step_revealed.emit(step, shown, _skipping)
	log_list.add_child(_chain_line(step))
	var line: Control = log_list.get_child(-1)
	if not reduced_motion:
		line.modulate.a = 0.45
		create_tween().tween_property(line, "modulate:a", 1.0, 0.16)
	_scroll_to_end()
	var before := displayed()
	shown += 1
	_refresh_counters()
	var now := displayed()
	if _accent and _accent.is_running(): _accent.kill()
	for flash in [_value_number, _mult_number]:
		flash.modulate = Color.WHITE
		flash.scale = Vector2.ONE
	# UI-83 (owner, 2026-12-05: "Make the Value and Mult lines pulse each time they are
	# incremented"): a number that changed swells and settles as it flashes; one that
	# did not stays still. Reduced motion keeps them still.
	var changed: Array = []
	if before.is_empty() or before.pin_value != now.pin_value: changed.append(_value_number)
	if before.is_empty() or before.mult != now.mult: changed.append(_mult_number)
	if not reduced_motion and not changed.is_empty(): # the brass plate keeps its colour
		_accent = create_tween().set_parallel()
		for pulse in changed:
			pulse.pivot_offset = Vector2(pulse.size.x, pulse.size.y * 0.5) # right-aligned: swells from its right edge
			pulse.modulate = Color(0.65, 1.0, 0.9)
			_accent.tween_property(pulse, "modulate", Color.WHITE, PULSE_UP + PULSE_DOWN)
			_accent.tween_property(pulse, "scale", Vector2.ONE * PULSE, PULSE_UP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_accent.tween_property(pulse, "scale", Vector2.ONE, PULSE_DOWN).set_delay(PULSE_UP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rack_view.queue_redraw()
	if shown >= steps.size():
		_finish()

## UI-2: one link of the ordered score chain: the step's icon (pin, Value, Mult or
## $) then its text. A flat, untouchable Button so `text` stays the step's words.
func _chain_line(step: Dictionary) -> Button:
	var line := chain_button(step)
	_style_line(line)
	return line

## A chain line's look, shared with the second roll's details (W19-12b style rule):
## the icon, the step's words and its colour, untouchable.
static func chain_button(step: Dictionary) -> Button:
	var line := Button.new()
	line.text = "%s  %s" % [step.symbol, step.text] if not step.symbol.is_empty() else step.text
	line.flat = true
	line.focus_mode = Control.FOCUS_NONE
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.icon = load(ICONS + _chain_icon(step) + ".svg")
	for key in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		line.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	var color := Color("f4e6cd")
	if step.symbol == "×":
		color = Color(1.0, 0.45, 0.45)
	elif step.phase == "bank":
		color = HIGHLIGHT
	elif step.phase == "after_bank":
		color = Color("95d9cb")
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		line.add_theme_color_override(key, color)
	return line

func _style_line(line: Button) -> void:
	style_chain(line, log_font)

static func style_chain(line: Button, font_size: int) -> void:
	line.add_theme_constant_override("icon_max_width", int(round(font_size * ICON_SCALE)))
	line.add_theme_constant_override("h_separation", int(LOG_SEPARATION))
	line.add_theme_font_size_override("font_size", font_size)

## UI-9 (owner's play notes, 2026-11-15): the icon grows with the font (ICON_SCALE).
const ICON_SCALE := 1.15
const LOG_SEPARATION := 10.0
const LOG_SLACK := 6.0 # glyph rounding at larger sizes; a fitted line must never wrap at the chosen size
## UI-12 (2026-11-16) fitted the size to the frame's own lines, so a frame with longer
## lines read smaller. UI-71 (owner, 2026-12-04: "Still can't figure out why the pin
## tally log sometimes changes to a smaller font size"): the size follows the review's
## width only, the same for every frame on a screen; a long line wraps.
const LOG_PX_PER_SIZE := 15.0 # room in pixels per pixel of font size
const LOG_PAD := 8.0 # UI-79: the inset's margin on each side
static func size_for_width(width: float) -> int:
	var room := width - 2.0 * LOG_PAD - 16.0 - LOG_SEPARATION - LOG_SLACK # the inset's margins, the scroll bar's room and the icon's separation
	return clampi(int(floor(room / LOG_PX_PER_SIZE)), LOG_MIN, LOG_MAX)

func _fit_log() -> void:
	if log_scroll == null or log_scroll.size.x <= 0.0: return
	var wanted := size_for_width(log_scroll.size.x)
	if wanted == log_font: return
	log_font = wanted
	for line in log_list.get_children():
		if line is Button: _style_line(line)

## The card icon for a chain step (docs/art/ui: the score/category masters).
static func _chain_icon(step: Dictionary) -> String:
	var text := String(step.get("text", ""))
	match String(step.get("phase", "")):
		"category", "fallen", "linked": return "pin" # E18-C42: a rivet's pin
		"bank": return "value"
		"accuracy": return "mult" if text.ends_with("Mult") else "value" # BAL-1: a clean release adds Value
	if text.contains("+$") or text.contains(" $"): return "money"
	if text.ends_with("Mult") or text.contains(" Mult (") or step.get("symbol", "") == "×": return "mult"
	return "value"

## Waits for the new line's layout, then keeps the latest step in view.
func _scroll_to_end() -> void:
	await get_tree().process_frame
	if is_instance_valid(log_scroll):
		log_scroll.scroll_vertical = int(log_scroll.get_v_scroll_bar().max_value)

func skip() -> void:
	_skipping = true
	while playing:
		_reveal()
	_skipping = false

func _finish() -> void:
	if not playing:
		return
	playing = false
	hint.modulate.a = 0.0 # keeps its line, so the review does not jump
	finished.emit()

## Counters show the numbers of the last revealed step, never recomputed ones.
func displayed() -> Dictionary:
	if shown == 0:
		return {}
	var step: Dictionary = steps[shown - 1]
	return {"pin_value": step.pin_value, "mult": step.mult, "score": step.get("score", -1), "step": shown}

func _refresh_counters() -> void:
	var now := displayed()
	if now.is_empty():
		counters.text = ""
		_tally.hide()
		return
	counters.text = "%s Value\n× %s Mult" % [ScoreLog._n(now.pin_value), ScoreLog._n(now.mult)]
	if now.score >= 0:
		counters.text += "\n= %s" % ScoreLog._n(now.score)
	_tally.show()
	_value_number.text = ScoreLog._n(now.pin_value)
	_mult_number.text = ScoreLog._n(now.mult)
	# UI-82 (owner, 2026-12-05: "The Value and Mult line need to already be fixed at the
	# end position so they don't have to move when the total line renders"): the rule
	# and the plate always hold their place; they are only transparent until the total.
	_total_number.text = "= " + ScoreLog._n(now.score) if now.score >= 0 else ""
	_total_plate.modulate.a = 1.0 if now.score >= 0 else 0.0
	_tally_rule.modulate.a = 1.0 if now.score >= 0 else 0.0
	_fit_counters()

var _counter_size := 34
var _reference: Label
## UI-49: numbers wider than the counters' fixed width shrink to fit it.
func _fit_counters() -> void:
	if not counters.is_inside_tree(): return
	# Measured by a hidden Label of the review's own font, as the counters measured
	# themselves before UI-49: the width three-digit counters take.
	if _reference == null:
		_reference = Label.new()
		_reference.visible = false
		counters.add_child(_reference)
	var room := _measure("999 Value\n× 999 Mult", _counter_size)
	counters.custom_minimum_size.x = room
	var px := _counter_size
	while px > 16 and _measure(counters.text, px) > room:
		px -= 2
	counters.add_theme_font_size_override("font_size", px)
	# The tally keeps one fixed width; its numbers shrink together to fit it.
	# UI-84 (owner, 2026-12-05: "just the Value and Mult at 1.2x"): Value and Mult, with
	# their units, are 1.2 times the old counters' size, and so the tally's width; the
	# total on its plate keeps the old size.
	var big := int(round(_counter_size * TALLY_SCALE))
	var tally_room := _measure("999 Value\n× 999 Mult", big)
	_tally.custom_minimum_size.x = tally_room
	var unit := _measure("VALUE", _tally_unit()) + _measure("×", big) + 16.0
	var widest: String = [_value_number.text, _mult_number.text].reduce(func(a, b): return a if a.length() >= b.length() else b)
	var n := big
	while n > 16 and _measure(widest, n) + unit > tally_room:
		n -= 2
	for label in [_value_number, _mult_number]:
		label.add_theme_font_size_override("font_size", n)
	var t := _counter_size
	while t > 16 and _measure(_total_number.text, t) + 20.0 > tally_room:
		t -= 2
	_total_number.add_theme_font_size_override("font_size", t)
	# UI-82: the plate keeps its full-size height whatever the total's size (or none).
	_reference.add_theme_font_size_override("font_size", _counter_size)
	_reference.text = "0"
	_total_number.custom_minimum_size.y = _reference.get_minimum_size().y
	for sign in _tally.find_children("Sign", "Label", true, false):
		sign.add_theme_font_size_override("font_size", n)

func _measure(text: String, px: int) -> float:
	_reference.add_theme_font_size_override("font_size", px)
	_reference.text = text
	return _reference.get_minimum_size().x

var _rack_row: Control
## UI-49 (owner, 2026-11-24: shift the Charm note up "a little bit"; the layout stays
## as it was): a note row placed between the header and the rack (the Trophy Case
## and Late Rally cards) is lifted after the column is laid out, just clear of the
## rack's back-row highlight ring (drawn 176 px above the rack's bottom). Nothing
## else moves.
## UI-50: a Charm's note joins the centred notes row.
func add_note(note: Control) -> void:
	if note.get_parent() != null: note.get_parent().remove_child(note)
	notes.add_child(note)

## The row shows while any note does (an empty row would move the rack down).
func _show_notes() -> void:
	var any := notes.get_children().any(func(n): return n is Control and n.visible)
	if notes_scroll.visible != any: notes_scroll.visible = any
	if any:
		_note_edges.global_position = notes_scroll.global_position
		_note_edges.size = notes_scroll.size
		_note_edges.queue_redraw()

## Which sides have more notes past the edge: [left, right].
func notes_beyond() -> Array:
	var bar := notes_scroll.get_h_scroll_bar()
	var more := bar.max_value - bar.page > 1.0
	return [more and notes_scroll.scroll_horizontal > 0, more and notes_scroll.scroll_horizontal < bar.max_value - bar.page - 1.0]

func _draw_note_edges() -> void:
	var beyond := notes_beyond()
	var h := _note_edges.size.y
	var shade := Color(0.12, 0.11, 0.1)
	for side in 2:
		if not beyond[side]: continue
		var x0 := 0.0 if side == 0 else _note_edges.size.x
		var inward := 1.0 if side == 0 else -1.0
		for i in 12: # a soft fade over the notes at that edge
			_note_edges.draw_rect(Rect2(x0 + inward * i * 2.0 - (2.0 if side == 1 else 0.0), 0, 2, h), Color(shade, 0.85 * (1.0 - i / 12.0)))
		var cx := x0 + inward * 12.0
		var tip := cx - inward * 4.0
		_note_edges.draw_circle(Vector2(cx - inward * 1.0, h * 0.5), 11.0, Color(shade, 0.95))
		_note_edges.draw_arc(Vector2(cx - inward * 1.0, h * 0.5), 11.0, 0.0, TAU, 24, Color("e9b768", 0.6), 1.5, true)
		_note_edges.draw_polyline(PackedVector2Array([Vector2(cx, h * 0.5 - 7), Vector2(tip, h * 0.5), Vector2(cx, h * 0.5 + 7)]), Color("e9b768"), 3.0)

func _lift_notes(box: VBoxContainer) -> void:
	if _rack_row == null: return
	var lift := maxf(176.0 + 2.0 - rack_view.custom_minimum_size.y - box.get_theme_constant("separation"), 0.0)
	for child in box.get_children():
		if child == _rack_row: return
		if child is Control and child != header.get_parent():
			(child as Control).position.y -= lift

func current_pin() -> int:
	return steps[shown - 1].pin if shown > 0 and playing else 0

## Flat ten-slot rack, head pin nearest: colour shows which roll took each pin,
## an outline means it stood; the pin being scored is ringed.
func _draw_rack() -> void:
	var view_size := rack_view.size
	var font := get_theme_default_font()
	# W21-4: with Larger Text the rack is drawn `k` times its size (its box is bigger too).
	var lg := UiTheme.large
	var k := (1.36 if view_size.y > 200.0 else 1.1) if lg else 1.0
	var number_px := (24 if k > 1.2 else 21) if lg else 16
	var legend_px := 19 if lg else 13
	var legend_step := (88.0 if k > 1.2 else 80.0) if lg else 70.0
	for position in range(1, 11):
		var at := Lane.spot(position)
		var center := Vector2(view_size.x * 0.5 + at.x / Lane.PIN_SPACING * 44.0 * k, view_size.y - (52.0 if lg else 44.0) - (at.y - Lane.HEAD_PIN_F) / Lane.ROW_SPACING * 36.0 * k)
		var roll: int = _roll_of.get(position, 0)
		if roll > 0:
			rack_view.draw_circle(center, 17.0 * k, ROLL_COLORS[roll - 1])
		else:
			rack_view.draw_arc(center, 16.0 * k, 0.0, TAU, 24, Color.WHITE, 3.0, true)
		if current_pin() == position:
			rack_view.draw_arc(center, 22.0 * k, 0.0, TAU, 24, HIGHLIGHT, 4.0, true)
		var label := str(position)
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, number_px).x
		rack_view.draw_string(font, center + Vector2(-width * 0.5, 8.0 if lg else 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, number_px, Color.BLACK if roll > 0 else Color.WHITE)
	var legend := Vector2(4.0, view_size.y - 6.0)
	for roll in 2:
		rack_view.draw_circle(legend + Vector2(6.0 + roll * legend_step, -5.0), 6.0, ROLL_COLORS[roll])
		rack_view.draw_string(font, legend + Vector2(16.0 + roll * legend_step, 0.0), "Roll %d" % (roll + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, legend_px, Color(1, 1, 1, 0.8))
	rack_view.draw_arc(legend + Vector2(6.0 + 2.0 * legend_step, -5.0), 6.0, 0.0, TAU, 12, Color.WHITE, 2.0, true)
	rack_view.draw_string(font, legend + Vector2(16.0 + 2.0 * legend_step, 0.0), "Stood", HORIZONTAL_ALIGNMENT_LEFT, -1, legend_px, Color(1, 1, 1, 0.8))


# UI-80: the tally and the styled title.
const VALUE_INK := Color("95d9cb")
const MULT_INK := Color("ff8f8f")
const BRASS := Color("e7bc70")
const IVORY := Color("f4e6cd")
const TALLY_SCALE := 1.2 # UI-84
const TALLY_UNIT := 18 # UI-84: 15 × 1.2
var _tally: VBoxContainer
var _value_number: Label
var _mult_number: Label
var _tally_rule: ColorRect
var _total_plate: PanelContainer
var _total_number: Label
var _title_box: HBoxContainer

## One tally row: a sign, the number right-aligned, its unit in small capitals.
func _tally_row(node_name: String, sign_text: String, unit_text: String, ink: Color) -> Label:
	var row := HBoxContainer.new()
	row.name = node_name
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tally.add_child(row)
	var push := Control.new() # the sign sits beside its number, both to the right
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(push)
	var sign := Label.new()
	sign.name = "Sign"
	sign.text = sign_text
	sign.add_theme_color_override("font_color", Color(IVORY, 0.55))
	row.add_child(sign)
	var number := Label.new()
	number.name = "Number"
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.add_theme_color_override("font_color", ink)
	row.add_child(number)
	var unit := Label.new()
	unit.name = "Unit"
	unit.text = unit_text
	unit.custom_minimum_size.x = 52
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	unit.add_theme_font_size_override("font_size", _tally_unit())
	unit.add_theme_color_override("font_color", Color(ink, 0.7))
	row.add_child(unit)
	return number

## "Frame 7 — Strike" as a FRAME 7 plaque and the mark in its colour.
func _show_title(title: String) -> void:
	for child in _title_box.get_children(): child.free()
	var parts := title.split(" — ", false, 1)
	if parts.size() < 2 or not parts[0].begins_with("Frame "):
		var plain := Label.new()
		plain.text = title
		plain.add_theme_font_size_override("font_size", header.get_theme_font_size("font_size"))
		_title_box.add_child(plain)
		return
	# Two pills joined into one: the dark FRAME N half and the mark's half in
	# the mark's colour with dark lettering. They share the middle border.
	_title_box.add_theme_constant_override("separation", 0)
	var plaque := _title_pill("FramePlaque", Color(0.03, 0.05, 0.07, 0.7), true)
	_title_box.add_child(plaque)
	var frame := Label.new()
	frame.text = parts[0].to_upper()
	frame.add_theme_font_size_override("font_size", UiTheme.pick(17, 25))
	frame.add_theme_color_override("font_color", BRASS)
	plaque.add_child(frame)
	var ink: Color = {"Strike": Color(1.0, 0.85, 0.35), "Spare": VALUE_INK}.get(parts[1], IVORY)
	var pill := _title_pill("MarkPill", ink, false)
	_title_box.add_child(pill)
	var mark := Label.new()
	mark.name = "Mark"
	mark.text = parts[1].to_upper()
	mark.add_theme_font_size_override("font_size", UiTheme.pick(17, 25))
	mark.add_theme_color_override("font_color", Color(0.05, 0.06, 0.08))
	pill.add_child(mark)

## One half of the joined title pill: the left half has the outer left
## corners and the shared border; the right half has the outer right corners.
static func _title_pill(pill_name: String, fill: Color, left: bool) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.name = pill_name
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color(BRASS, 0.8)
	style.set_border_width_all(1)
	if not left: style.border_width_left = 0
	style.corner_radius_top_left = 4 if left else 0
	style.corner_radius_bottom_left = 4 if left else 0
	style.corner_radius_top_right = 0 if left else 4
	style.corner_radius_bottom_right = 0 if left else 4
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 1
	style.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", style)
	return pill

## The brass plate under the tally (UI-80), shared with the second roll's details.
static func plate_style() -> StyleBoxFlat:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("d8b873")
	plate.border_color = Color("8a6a32")
	plate.border_width_bottom = 4
	plate.set_corner_radius_all(6)
	plate.content_margin_left = 10
	plate.content_margin_right = 10
	plate.content_margin_top = 0
	plate.content_margin_bottom = 2
	return plate

## The log's dark inset with a hairline edge (UI-79), shared the same way.
static func inset_style(pad: float = LOG_PAD) -> StyleBoxFlat:
	var inset := StyleBoxFlat.new()
	inset.bg_color = Color(0.03, 0.05, 0.07, 0.7)
	inset.border_color = Color(0.957, 0.902, 0.804, 0.18) # ivory, faint
	inset.set_border_width_all(1)
	inset.set_corner_radius_all(6)
	inset.set_content_margin_all(pad)
	return inset
