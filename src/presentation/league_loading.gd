extends Control
## MUSIC-LOAD (W18-10; owner, 2026-12-09: "a thematic preload screen for each league to
## get that music", and "the league preload screen could be used to give the stage time
## to render as well before showing it"). Over a run as it starts: the League's first
## room behind, darkened, its trophy and name in its own colours (the board's card
## dress, LeagueCarousel.LOOKS), and the loader's ball rolling down a lane to a pin
## (the page's own loader, drawn here) as the stage is drawn behind and the League's
## track arrives. The pin tips when both are done; the screen then fades. If the track
## is slow or the network is gone, "Play Now" starts the run and the music follows.
const LeagueCarousel = preload("res://src/clubhouse/league_carousel.gd")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const FADE := 0.3
## Owner, 2026-12-09: "Don't tell the player what you're preloading. But feel free to
## include thematic, quirky quotes or statements." One shows at a time, the next after
## LINE_TIME while the screen stays up.
const LINES := {
	"house": ["Somebody's re-chalking the scoreboard.", "The shoe counter smells like Tuesday.", "The pins are gossiping in the back.",
		"Bring your own luck. We supply the pins.", "Lane four swears it's level.", "The regulars saved you a seat. Not a good one."],
	"neon": ["Charging the glow sticks.", "Don't stare directly at the gutter lights.", "Every pin here has a nickname.",
		"The arcade cabinets are watching.", "Brightness: Maximum. Subtlety: Off.", "The floor is lava. The lane is laser."],
	"salvage": ["Hammering the dents out of lane three.", "The rust is load-bearing.", "Tightening the bolts that hold the bolts.",
		"One person's scrap is another's strike.", "Someone sold the pinsetter. Someone else bought it back.", "Mind the sparks. They bite."],
	"royal": ["The Herald is practising your name.", "Lord Tally is counting the counters.", "Mind the carpet. It's older than the kingdom.",
		"The Duchess will see you shortly.", "Bow to the head pin. It insists.", "The crown jewels are on loan to the pins."],
	"spectral": ["The Hush asks that you knock quietly.", "Wisp has borrowed the lane lights again.", "Dusting the sheets off the pinsetter.",
		"The Winter Widow keeps the thermostat at frost.", "The pins were here before you. Long before.", "If the ball rolls back on its own, let it."],
	"foundry": ["Gauge is tapping the dial again.", "Iron Mae is warming up with the anvil.", "Mind the slag. It's still warm.",
		"Glassjaw is cooling a fresh rack.", "Foreman Kole wants to see your hard hat.", "The night shift never clocks out."],
	"nature": ["The geese know the way. Ask Wren.", "Briar left the gate open. Something grew through it.", "Queenie says the bees are only curious.",
		"Burl will be up in the spring. Or sooner.", "Someone watered the lane.", "Mind the brambles. They were here first."],
	# W19-13h (owner, 2026-12-17: "It also needs a load screen as well."): Puzzle Challenge's.
	"puzzle": ["The Anchor has outlasted three lanes.", "Someone bolted the Anchor to the floor.", "The Anchor practised its stubborn face.",
		"One frame. No excuses.", "Nine pins volunteered. One refused.", "Chalk up. One frame to get it right."],
}
const LINE_TIME := 10.0 # owner, 2026-12-10: "give 10 seconds for each quote"

signal play_now

var look := "house"
var league_name := ""
var room: Texture2D
var trophy: Texture2D
var reduced := false
## 0..1: how far the ball has rolled (the stage and the track, half each).
var progress := 0.0
var line := "" # the quip on show (LINES), chosen when the screen opens
var _line_at := 0.0
var done := false
var play_button: Button
var _shown := 0.0 # the ball's drawn place, easing to `progress`
var _clock := 0.0
var _tip := 0.0 # the pin's fall, 0..1, once done

func _ready() -> void:
	name = "LeagueLoading"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	var l: Dictionary = palette()
	play_button = Button.new()
	play_button.name = "PlayNow"
	play_button.text = "Play Now"
	play_button.tooltip_text = "Start the run"
	play_button.custom_minimum_size = Vector2(260, 64)
	play_button.add_theme_font_override("font", FONT)
	play_button.add_theme_font_size_override("font_size", 26)
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(l.plate, 0.95) if state != "pressed" else Color(l.felt, 1.0)
		box.border_color = l.edge if state != "focus" else l.ink
		box.set_border_width_all(3)
		box.set_corner_radius_all(6)
		box.content_margin_left = 18
		box.content_margin_right = 18
		play_button.add_theme_stylebox_override(state, box)
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		play_button.add_theme_color_override(color, l.ink)
	play_button.pressed.connect(func(): play_now.emit())
	play_button.hide()
	add_child(play_button)
	resized.connect(_place)
	_place()
	if line.is_empty(): line = _next_line()

static func lines_for(league_look: String) -> Array:
	return LINES.get(league_look, LINES.house)

func _next_line() -> String:
	var pool: Array = lines_for(look).filter(func(l): return l != line)
	return pool[randi() % pool.size()]

func palette() -> Dictionary:
	return LeagueCarousel.LOOKS.get(look, LeagueCarousel.LOOKS.house)

func offer_play_now(on: bool) -> void:
	if play_button.visible == on: return
	play_button.visible = on
	if on: play_button.grab_focus()

## The pin tips, then the screen fades and frees itself.
func finish() -> void:
	if done: return
	done = true
	progress = 1.0
	play_button.hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := create_tween()
	if not reduced: t.tween_interval(0.25) # the pin falls first
	t.tween_property(self, "modulate:a", 0.0, FADE)
	t.tween_callback(queue_free)

func _place() -> void:
	if play_button == null: return
	play_button.size = play_button.custom_minimum_size
	play_button.position = Vector2((size.x - play_button.size.x) * 0.5, size.y * 0.80)

func _process(delta: float) -> void:
	_clock += delta
	if not done and _clock - _line_at >= LINE_TIME:
		_line_at = _clock
		line = _next_line()
	_shown = progress if reduced else move_toward(_shown, progress, delta * 1.6)
	if done and _shown >= 0.999: _tip = 1.0 if reduced else minf(1.0, _tip + delta * 4.0)
	queue_redraw()

func _draw() -> void:
	var l: Dictionary = palette()
	var full := Rect2(Vector2.ZERO, size)
	draw_rect(full, l.felt_dark)
	# The League's first room, filling the screen, darkened.
	if room != null:
		var ts := room.get_size()
		var fit := maxf(size.x / ts.x, size.y / ts.y)
		var drawn := ts * fit
		draw_texture_rect(room, Rect2((size - drawn) * 0.5, drawn), false, Color(0.42, 0.42, 0.46))
	# Darker at the top and bottom, for the name and the lane.
	draw_rect(Rect2(0, 0, size.x, size.y * 0.22), Color(l.felt_dark, 0.55))
	draw_rect(Rect2(0, size.y * 0.62, size.x, size.y * 0.38), Color(l.felt_dark, 0.78))
	var k := minf(size.x / 540.0, size.y / 960.0)
	var width := minf(size.x * 0.84, 620.0)
	var left := (size.x - width) * 0.5
	# The trophy, centred above the name plate.
	if trophy != null:
		var side := minf(size.x * 0.58, size.y * 0.34)
		draw_texture_rect(trophy, Rect2(Vector2((size.x - side) * 0.5, size.y * 0.24), Vector2(side, side)), false)
	# The name, in the League's ink (Neon's glows).
	var name_size := int(48 * k)
	while name_size > 18 and FONT.get_string_size(league_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > width:
		name_size -= 2
	var base := size.y * 0.62 + name_size * 0.4
	if look == "neon":
		for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			draw_string(FONT, Vector2(left, base) + o, league_name, HORIZONTAL_ALIGNMENT_CENTER, width, name_size, Color(l.accent, 0.3))
	draw_string(FONT, Vector2(left, base), league_name, HORIZONTAL_ALIGNMENT_CENTER, width, name_size, l.ink)
	var rule_y := base + 18 * k
	draw_line(Vector2(left + width * 0.2, rule_y), Vector2(left + width * 0.8, rule_y), Color(l.edge, 0.8), maxf(1.0, 2.0 * k))
	# A quip of the League's, wrapped to two lines if it needs them.
	var line_size := int(maxf(15.0, 22.0 * k))
	draw_multiline_string(FONT, Vector2(left, rule_y + 20 * k + line_size), line, HORIZONTAL_ALIGNMENT_CENTER, width, line_size, 2, Color(l.edge, 0.95))
	# The lane: a strip of boards toward a pin; the ball rolls with the progress.
	var lane_w := minf(width * 0.8, 440.0)
	var lane_x := (size.x - lane_w) * 0.5
	var lane_y := size.y * 0.75
	draw_rect(Rect2(lane_x, lane_y, lane_w, 6 * k), Color(l.inner, 0.9))
	draw_rect(Rect2(lane_x, lane_y, lane_w * _shown, 6 * k), l.edge)
	var r := 14.0 * k
	var bob := 0.0 if reduced or done else absf(sin(_clock * 8.7)) * 3.0 * k
	var ball_at := Vector2(lane_x + r + (lane_w - 2.0 * r - 20.0 * k) * _shown, lane_y - r - bob)
	draw_circle(ball_at, r, l.accent)
	draw_circle(ball_at + Vector2(-r * 0.35, -r * 0.35), r * 0.32, Color(1, 1, 1, 0.35))
	if not reduced:
		var spin := _clock * 9.0
		for i in 3:
			var a := spin + i * TAU / 3.0
			draw_circle(ball_at + Vector2(cos(a), sin(a)) * r * 0.45, r * 0.12, Color(l.felt_dark, 0.85))
	# The pin at the end, tipping over once everything is ready.
	var foot := Vector2(lane_x + lane_w - 8.0 * k, lane_y)
	draw_set_transform(foot, _tip * deg_to_rad(70.0), Vector2.ONE)
	var pin_h := 40.0 * k
	draw_rect(Rect2(-5 * k, -pin_h * 0.55, 10 * k, pin_h * 0.55), l.ink)
	draw_circle(Vector2(0, -pin_h * 0.72), 5.5 * k, l.ink)
	draw_rect(Rect2(-4.5 * k, -pin_h * 0.5, 9 * k, 3 * k), l.accent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and play_button.visible:
		play_now.emit()
		accept_event()
