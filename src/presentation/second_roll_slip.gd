extends Button
## The slip is one large touch target. The tiny rack uses the same orientation
## and spot numbers as the alley, with the head pin nearest the player.
const Lane = preload("res://src/simulation/lane_spec.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const INK := Color("211a19")
const BONUS := Color("993d12")
const TEAL := Color("095550")
var preview: Dictionary = {}

func _init() -> void:
	name = "SecondRoll"
	flat = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	hide()

func show_preview(data: Dictionary) -> void:
	preview = data
	visible = not data.is_empty()
	if visible:
		accessibility_name = summary() + ". " + stakes() + ". Show score details"
		queue_redraw()

func summary() -> String:
	return summary_of(preview)

## The details sheet titles itself the same way.
static func summary_of(data: Dictionary) -> String:
	var left: Array = data.standing
	if left.size() == 1:
		if not data.nudge.is_empty():
			return "9 Down · %d at Spot %d" % [left[0], data.nudge.spot]
		return "9 Down · %d-Pin Left" % left[0]
	return "%d Down · %d Left" % [10 - left.size(), left.size()]

func stakes() -> String:
	if preview.sweep:
		return "Clean Sweep · 0 Open"
	if preview.leave.is_empty():
		return "See standing pins"
	if preview.spare.is_empty():
		return "Est. %d on miss" % preview.leave.score
	return "Est. %d Miss · %d Spare" % [preview.leave.score, preview.spare.score]

## Nudge moves the dot, but bonuses and scoring keep the pin's original number.
func pin_at_spot(spot: int) -> int:
	return pin_at(preview, spot)

static func pin_at(data: Dictionary, spot: int) -> int:
	var moved: Dictionary = data.nudge
	if not moved.is_empty():
		if spot == moved.spot: return moved.pin
		if spot == moved.pin: return 0
	return spot if spot in data.standing else 0

func _draw() -> void:
	if preview.is_empty(): return
	var tall := size.y > 86
	var rack_size := minf(size.y - 2, 62)
	var center := Vector2(size.x * 0.5, 31) if tall else Vector2(rack_size * 0.5, size.y * 0.5)
	var spacing := rack_size / 4.0
	for position in range(1, 11):
		var spot := Lane.spot(position)
		var at := center + Vector2(spot.x / Lane.PIN_SPACING, 1.5 - (spot.y - Lane.HEAD_PIN_F) / Lane.ROW_SPACING) * spacing
		var pin := pin_at_spot(position)
		if pin == 0:
			draw_circle(at, spacing * 0.21, Color(INK, 0.28), true, -1, true)
		elif pin in preview.active:
			draw_circle(at, spacing * 0.49, BONUS, true, -1, true)
			draw_circle(at, spacing * 0.2, Color.WHITE, true, -1, true)
		else:
			draw_circle(at, spacing * 0.38, TEAL, true, -1, true)
	var left := 0.0 if tall else rack_size + 4
	var width := size.x - left - 12
	var middle := (size.y + (64 if tall else 0)) * 0.5
	if UiTheme.large: # W21-4: each as big as its line allows, the estimate over two
		_large_lines(left, middle, width)
		_arrow()
		return
	_line(summary(), left, middle - 11, width, 18, BONUS if not preview.active.is_empty() else INK)
	_line(stakes(), left, middle + 10, width, 16, BONUS if preview.sweep else TEAL)
	_arrow()

func _large_lines(left: float, middle: float, width: float) -> void:
	var least := UiTheme.floor_px()
	var ink := BONUS if preview.sweep else TEAL
	var parts := stakes().split(" · ")
	var step := 21.0
	var top := middle - step * parts.size() * 0.5
	_line(summary(), left, top, width, least + 1, BONUS if not preview.active.is_empty() else INK, least)
	for i in parts.size():
		_line(parts[i], left, top + step * (i + 1), width, least, ink, least)

func _arrow() -> void:
	var tip := Vector2(size.x - 3, size.y * 0.5)
	draw_polyline(PackedVector2Array([tip + Vector2(-5, -5), tip, tip + Vector2(-5, 5)]), INK, 2.0, true)

func _line(label: String, left: float, middle: float, width: float, px: int, ink: Color, least: int = 12) -> void:
	var font := get_theme_font("font")
	while px > least and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	if font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		label = "Score estimates"
	draw_string(font, Vector2(left, middle + (font.get_ascent(px) - font.get_descent(px)) * 0.5).round(),
		label, HORIZONTAL_ALIGNMENT_CENTER, width, px, ink)
