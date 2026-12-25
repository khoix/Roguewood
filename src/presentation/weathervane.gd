extends Control
## E18-C49: the weathervane on the left of a Wind lane (owner, 2026-12-24: "The player
## should get a small weathervane icon on the left to let them know which way the wind is
## blowing, and intensity (by shaking and changing color to red vs. blue for gentle),
## before they throw"). Its arrow points the way the wind pushes the ball; the stronger the
## wind, the harder it shakes and the redder it is, with one to three pips lit so it reads
## without colour or motion. It keeps turning until the release, then holds. Small and
## plain, at the side of the screen like a gauge (owner, 2026-12-25).
const Lane = preload("res://src/simulation/lane_spec.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const WIDE := 52.0 # as wide as the Charm rail across the lane from it
const TALL := 54.0
const GENTLE := Color("5cb8ff")
const MIDDLING := Color("ffd166")
const STRONG := Color("ff5a48")
const STAND := Color("8d9a9e")
const OFF := Color(1.0, 1.0, 1.0, 0.16)

var wind := 0.0 # m/s², + to the bowler's right
var held := false # the ball is thrown: the wind is locked
var reduced := false
var _time := 0.0
var _plate: StyleBoxFlat

func _init() -> void:
	name = "Weathervane"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, TALL)
	size = custom_minimum_size
	_plate = StyleBoxFlat.new() # the Charm rail's own
	_plate.bg_color = Color(0.06, 0.09, 0.12, 0.6)
	_plate.set_corner_radius_all(8)

func show_wind(now: float, locked: bool, still: bool) -> void:
	wind = now
	held = locked
	reduced = still
	size = Vector2(WIDE, TALL) * UiTheme.pick(1.0, 1.35) # Larger Text
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta

static func color_of(strength: float) -> Color:
	return GENTLE.lerp(MIDDLING, strength * 2.0) if strength < 0.5 else MIDDLING.lerp(STRONG, strength * 2.0 - 1.0)

## One pip for a gentle wind, two for a middling one, three for a strong one.
static func gusts(strength: float) -> int:
	return 1 + int(strength >= 1.0 / 3.0) + int(strength >= 2.0 / 3.0)

func _draw() -> void:
	var strength := Lane.wind_strength(wind)
	var color := color_of(strength)
	var scaled := size.x / WIDE
	draw_style_box(_plate, Rect2(Vector2.ZERO, size))
	if held: # locked: a bright edge says the wind has stopped changing
		draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), color, false, 2.0)
	var middle := Vector2(size.x * 0.5, 22.0 * scaled)
	draw_line(middle, middle + Vector2(0, 14) * scaled, STAND, 2.0 * scaled, true)
	# The arrow turns about the post: as the wind swings across, it foreshortens and comes
	# round. It shakes with the wind, but not once thrown nor under Reduced Motion.
	var turned := clampf(wind / Lane.WIND_MIN, -1.0, 1.0)
	turned = signf(turned) * maxf(absf(turned), 0.12) if turned != 0.0 else 0.12
	var shake := 0.0
	if not held and not reduced:
		shake = deg_to_rad(lerpf(1.0, 9.0, strength)) * (sin(_time * lerpf(9.0, 34.0, strength)) * 0.7 + sin(_time * lerpf(13.0, 47.0, strength) + 1.3) * 0.3)
	draw_set_transform(middle, shake, Vector2(turned, 1.0) * scaled)
	draw_line(Vector2(-18, 0), Vector2(14, 0), color, 2.6, true)
	draw_colored_polygon(PackedVector2Array([Vector2(10, -6.5), Vector2(20, 0), Vector2(10, 6.5)]), color)
	for x in [-17.0, -12.0]: # the fletching
		draw_polyline(PackedVector2Array([Vector2(x - 4, -5), Vector2(x, 0), Vector2(x - 4, 5)]), color, 2.0, true)
	# The gauge: one, two or three pips for a gentle, a middling and a strong wind.
	draw_set_transform(Vector2(size.x * 0.5, 0.0), 0.0, Vector2.ONE * scaled)
	for i in 3:
		draw_rect(Rect2(-17.0 + i * 12.0, 43.0, 10.0, 4.0), color if i < gusts(strength) else OFF)
