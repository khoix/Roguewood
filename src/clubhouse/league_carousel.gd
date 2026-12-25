extends Control
## UI-75 (owner, 2026-12-05): the League choice is a looping carousel of title cards,
## one per League on the board, each dressed in its League's look: its felt and
## edge colours, its first Division's room behind its trophy, and its name on a
## plate. The chosen card sits in the middle at full size; its neighbours peek
## either side, smaller and dimmed, and the row wraps round from the last League
## to the first. A swipe, a tap on a neighbour, the arrows, or Left and Right on
## the keyboard turn it. The board's OptionButton stays the record of the choice
## (bootstrap.gd keeps `league` in step); this control only shows and turns it.
signal chosen(index: int)
## The Clubhouse's room colour under the carousel's place, blended between two cards
## while they turn (owner, 2026-12-06: the Clubhouse follows the highlighted League).
signal room_changed(color: Color)

const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const CARD_RATIO := 1.4 # height over width: a playing card
const SIDE_SCALE := 0.8
const SPACING := 0.74 # centre to neighbour, in card widths
const SLIDE_TIME := 0.28
const SWIPE := 32.0
const ARROW := Vector2(40, 72)

## Each League's dress. A League without one wears the House's. `room` is the
## Clubhouse's darkest panel colour while the League is highlighted; the House's is
## the Clubhouse's own, and a League still to come keeps it (owner, 2026-12-06).
const HOUSE_ROOM := Color("101d25")
const LOOKS := {
	"house": {"felt": Color("173a2f"), "felt_dark": Color("0d241c"), "edge": Color("d8b873"), "inner": Color("8a6a32"),
		"ink": Color("f4e6cd"), "accent": Color("b0363e"), "plate": Color("3b2414"), "room": HOUSE_ROOM},
	"neon": {"felt": Color("221139"), "felt_dark": Color("0f0820"), "edge": Color("49e8f2"), "inner": Color("d052f0"),
		"ink": Color("c8fbff"), "accent": Color("ff5ad9"), "plate": Color("14092a"), "room": Color("161329")},
	"salvage": {"felt": Color("2b363d"), "felt_dark": Color("151c21"), "edge": Color("c8703c"), "inner": Color("7d8b90"),
		"ink": Color("f1e2c6"), "accent": Color("e0a040"), "plate": Color("3a2a1f"), "room": Color("1b1a1a")},
	# E22-L04: Royal, live, in its plum and gold.
	"royal": {"felt": Color("2a1622"), "felt_dark": Color("160b12"), "edge": Color("c9a24a"), "inner": Color("6d4a5e"),
		"ink": Color("f2e6d8"), "accent": Color("8f2a44"), "plate": Color("241018"), "room": Color("1c0e18")},
	# E22-L05: Spectral, live, in its midnight teal and moonlit silver.
	"spectral": {"felt": Color("132a2e"), "felt_dark": Color("08171a"), "edge": Color("8fd8c8"), "inner": Color("4f7f86"),
		"ink": Color("e0f4ef"), "accent": Color("a6b8ff"), "plate": Color("0c1d20"), "room": Color("0c1424")},
	# E22-L06: Foundry, live, in its soot and molten orange.
	"foundry": {"felt": Color("2a1a14"), "felt_dark": Color("150c08"), "edge": Color("e0612a"), "inner": Color("6e4a36"),
		"ink": Color("f4e2cf"), "accent": Color("ffb347"), "plate": Color("2a140b"), "room": Color("1a120e")},
	"endless": {"felt": Color("104952"), "felt_dark": Color("08212c"), "edge": Color("f2cb80"), "inner": Color("37a89f"),
		"ink": Color("fff2d6"), "accent": Color("79efcf"), "plate": Color("09212a"), "room": Color("0a262b")},
	# Leagues still to come (owner, 2026-12-06): placeholder cards in a hint of their
	# planned dress, under "Coming Soon". Their painted themes replace these.
	# The Nature League (owner, 2026-12-17: "another Coming Soon card"): moss and leaf.
	"nature": {"felt": Color("1f2e1a"), "felt_dark": Color("0f180c"), "edge": Color("9ccc5a"), "inner": Color("4a6b3a"),
		"ink": Color("eef2dc"), "accent": Color("d9b44a"), "plate": Color("172312"), "room": HOUSE_ROOM},
	# W19-13h (owner, 2026-12-17): Puzzle Challenge, a card of its own after the
	# Leagues, "significantly different": crimson and ivory.
	"puzzle": {"felt": Color("4a1420"), "felt_dark": Color("23070d"), "edge": Color("f2e6d0"), "inner": Color("b0404c"),
		"ink": Color("fff4e6"), "accent": Color("ff7a6b"), "plate": Color("300a13"), "room": Color("240a10")},
}
const NUMERALS := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]

var entries: Array = [] # {name, look, subtitle, locked, pending, trophy, room, numeral}
var selected := 0
var _pos := 0.0 # the carousel's place, in cards; eases to `selected`
var _slide: Tween
var _press_at := Vector2.ZERO
var _press_pos := 0.0
var _pressing := false
var _dragging := false
var prev_button: Button
var next_button: Button

func _ready() -> void:
	name = "LeagueCarousel"
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	# UI-77 (owner, 2026-12-05): a finger that starts on the cards and moves up or
	# down scrolls the board. Presses pass on to the page's scroll; only a sideways
	# drag is kept here.
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(240, 330)
	prev_button = _arrow("CarouselPrev", -1)
	next_button = _arrow("CarouselNext", 1)
	resized.connect(_place_arrows)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

## The Leagues to show, in the board's order. `entry.look` names a dress in LOOKS.
func set_leagues(list: Array, index: int) -> void:
	var same := list.size() == entries.size() and index == selected
	entries = list
	selected = clampi(index, 0, maxi(entries.size() - 1, 0))
	if not same or not sliding(): _pos = selected # a turn under way carries on
	room_changed.emit(room_color())
	var turns := entries.size() > 1
	prev_button.visible = turns
	next_button.visible = turns
	queue_redraw()

## Shows the League at `index`, sliding the short way round unless `animate` is off.
func select(index: int, animate: bool = true) -> void:
	if entries.is_empty(): return
	var n := entries.size()
	var target := posmod(index, n)
	var goal := _pos + wrapf(float(target) - _pos, -n * 0.5, n * 0.5)
	var changed := target != selected
	selected = target
	if _slide != null: _slide.kill()
	if animate and is_visible_in_tree():
		_slide = create_tween()
		_slide.tween_method(_set_pos, _pos, goal, SLIDE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_slide.tween_callback(func(): _set_pos(float(selected)))
	else:
		_set_pos(float(selected))
	if changed: chosen.emit(selected)

func step(direction: int) -> void:
	select(selected + direction)

func sliding() -> bool:
	return _slide != null and _slide.is_running()

func _set_pos(value: float) -> void:
	_pos = value
	queue_redraw()
	room_changed.emit(room_color())

## The room colour at the carousel's place: one card's, or two blended mid-turn.
func room_color() -> Color:
	if entries.is_empty(): return HOUSE_ROOM
	var n := entries.size()
	var at := posmod(floori(_pos), n)
	var t := _pos - floorf(_pos)
	return _room(at).lerp(_room((at + 1) % n), t)

func _room(index: int) -> Color:
	var entry: Dictionary = entries[index]
	if entry.get("pending", false): return HOUSE_ROOM
	return LOOKS.get(entry.get("look", "house"), LOOKS.house).room

func card_size() -> Vector2:
	var w := minf(size.x * 0.5, (size.y - 8.0) / CARD_RATIO)
	return Vector2(w, w * CARD_RATIO)

## Where card `index` sits, in cards from the middle (wrapped round).
func offset(index: int) -> float:
	var n := entries.size()
	return wrapf(float(index) - _pos, -n * 0.5, n * 0.5) if n > 1 else 0.0

func card_rect(index: int) -> Rect2:
	var d := offset(index)
	var base := card_size()
	var s := lerpf(1.0, SIDE_SCALE, minf(absf(d), 1.0))
	var centre := Vector2(size.x * 0.5 + d * base.x * SPACING, size.y * 0.5)
	return Rect2(centre - base * s * 0.5, base * s)

## The cards on show, nearest the middle first: {rect (global), radius}.
func visible_cards() -> Array:
	var order: Array = range(entries.size()).filter(func(i): return absf(offset(i)) <= 1.5)
	order.sort_custom(func(a, b): return absf(offset(a)) < absf(offset(b)))
	var origin := get_global_rect().position
	return order.map(func(i):
		var r := card_rect(i)
		return {"rect": Rect2(origin + r.position, r.size), "radius": float(int(12.0 * r.size.x / 160.0))})

func _arrow(node_name: String, direction: int) -> Button:
	var button := Button.new()
	button.name = node_name
	button.focus_mode = Control.FOCUS_NONE # the carousel takes Left and Right itself
	button.flat = true
	button.custom_minimum_size = ARROW
	button.size = ARROW
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pressed.connect(func(): step(direction))
	button.draw.connect(func():
		var c := button.size * 0.5
		var lit := Color("fff1c9") if button.is_hovered() else Color("d8b873")
		button.draw_circle(c, 17.0, Color(0.04, 0.07, 0.09, 0.82))
		button.draw_arc(c, 17.0, 0.0, TAU, 32, Color(lit, 0.7), 1.5, true)
		var pts := PackedVector2Array([c + Vector2(-4 * direction, -8), c + Vector2(5 * direction, 0), c + Vector2(-4 * direction, 8)])
		button.draw_polyline(pts, lit, 3.0, true))
	add_child(button)
	return button

func _place_arrows() -> void:
	if prev_button == null: return
	prev_button.position = Vector2(0, (size.y - ARROW.y) * 0.5)
	next_button.position = Vector2(size.x - ARROW.x, (size.y - ARROW.y) * 0.5)

func _gui_input(event: InputEvent) -> void:
	if entries.size() > 1 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = true
			_dragging = false
			_press_at = event.position
			_press_pos = _pos
			if _slide != null: _slide.kill()
		elif _pressing:
			_pressing = false
			var dx: float = event.position.x - _press_at.x
			if _dragging:
				# Past a third of a card, or a quick flick, turns it; less springs back.
				var moved := _press_pos - _pos
				var turn := 0 if absf(moved) < 0.3 and absf(dx) < SWIPE else (1 if dx < 0 else -1)
				_settle(roundi(_press_pos) + turn)
				accept_event()
			elif absf(dx) < 12.0:
				# A tap on a neighbour brings it to the middle.
				for i in entries.size():
					if i != selected and absf(offset(i)) <= 1.01 and card_rect(i).has_point(event.position) and not card_rect(selected).has_point(event.position):
						step(1 if offset(i) > 0 else -1)
						accept_event()
						break
	elif entries.size() > 1 and event is InputEventMouseMotion and _pressing:
		var delta: Vector2 = event.position - _press_at
		if not _dragging and absf(delta.x) > 10.0 and absf(delta.x) > absf(delta.y):
			_dragging = true
		if _dragging:
			_set_pos(_press_pos - delta.x / (card_size().x * SPACING))
			accept_event()
	elif entries.size() > 1 and has_focus() and event.is_action_pressed("ui_left", true):
		step(-1)
		accept_event()
	elif entries.size() > 1 and has_focus() and event.is_action_pressed("ui_right", true):
		step(1)
		accept_event()

func _settle(index: int) -> void:
	var n := entries.size()
	var target := posmod(index, n)
	var changed := target != selected
	selected = target
	var goal := float(index)
	if _slide != null: _slide.kill()
	_slide = create_tween()
	_slide.tween_method(_set_pos, _pos, goal, SLIDE_TIME * 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide.tween_callback(func(): _set_pos(float(selected)))
	if changed: chosen.emit(selected)

func _draw() -> void:
	if entries.is_empty(): return
	var order: Array = range(entries.size())
	order.sort_custom(func(a, b): return absf(offset(a)) > absf(offset(b))) # the middle card last, on top
	for i in order:
		var d := absf(offset(i))
		if d > 1.5: continue
		var fade := clampf((1.5 - d) / 0.5, 0.0, 1.0) # a card wrapping round fades out and in
		var rect := card_rect(i)
		_draw_card(entries[i], rect, i, fade, minf(d, 1.0))
	if has_focus():
		var r := card_rect(selected).grow(5.0)
		draw_style_box(_focus_box(), r)

func _focus_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color("fff1c9")
	box.set_border_width_all(3)
	box.set_corner_radius_all(14)
	return box

func _draw_card(entry: Dictionary, rect: Rect2, index: int, fade: float, dim: float) -> void:
	var look: Dictionary = LOOKS.get(entry.get("look", "house"), LOOKS.house)
	var style: String = entry.get("look", "house")
	var k := rect.size.x / 160.0 # the card's own scale; it is laid out at 160 wide
	var a := fade
	# The card: a shadow, the felt, the edge.
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0, 0, 0, 0.45 * a)
	shadow.set_corner_radius_all(int(12 * k))
	draw_style_box(shadow, Rect2(rect.position + Vector2(0, 5 * k), rect.size))
	var felt := StyleBoxFlat.new()
	felt.bg_color = Color(look.felt, a)
	felt.border_color = Color(look.edge, a)
	felt.set_border_width_all(maxi(2, int(3 * k)))
	felt.set_corner_radius_all(int(12 * k))
	felt.anti_aliasing = true
	draw_style_box(felt, rect)
	var inset := rect.grow(-7.0 * k)
	# The League's own trim inside the edge.
	match style:
		"neon":
			for glow in [[6.0, 0.10], [3.5, 0.22], [1.5, 0.9]]:
				_round_line(inset, 9.0 * k, Color(look.inner, glow[1] * a), glow[0] * k)
			for glow in [[5.0, 0.12], [1.5, 0.85]]:
				_round_line(rect.grow(-2.0 * k), 11.0 * k, Color(look.edge, glow[1] * a), glow[0] * k)
		"salvage":
			_round_line(inset, 6.0 * k, Color(look.inner, 0.8 * a), 1.5 * k)
			for t in [0.4, 0.6, 0.8]:
				_rivet(Vector2(inset.position.x + 5.0 * k, lerpf(inset.position.y, inset.end.y, t)), 2.4 * k, look, a)
				_rivet(Vector2(inset.end.x - 5.0 * k, lerpf(inset.position.y, inset.end.y, t)), 2.4 * k, look, a)
		_:
			_round_line(inset, 8.0 * k, Color(look.inner, 0.9 * a), 1.5 * k)
			_round_line(inset.grow(-3.0 * k), 6.0 * k, Color(look.edge, 0.35 * a), 1.0 * k)
	# The picture: the League's first room, darkened, with its trophy over it.
	var art := Rect2(inset.position + Vector2(20, 14) * k, Vector2(inset.size.x - 40 * k, inset.size.y * 0.58))
	var room: Texture2D = entry.get("room")
	if room != null:
		draw_texture_rect(room, art, false, Color(0.62, 0.62, 0.66, a))
	else:
		draw_rect(art, Color(look.felt_dark, a))
	var vignette := Color(look.felt_dark, 0.55 * a)
	draw_rect(Rect2(art.position + Vector2(0, art.size.y * 0.62), Vector2(art.size.x, art.size.y * 0.38)), vignette)
	draw_rect(art, Color(look.inner, 0.9 * a), false, maxf(1.0, 1.5 * k))
	var trophy: Texture2D = entry.get("trophy")
	var pending: bool = entry.get("pending", false)
	if pending:
		# A League still to come: its trophy only a shadow, under a soft light.
		draw_circle(art.get_center() + Vector2(0, -art.size.y * 0.08), art.size.x * 0.36, Color(look.inner, 0.22 * a))
	if trophy != null:
		var side := art.size.y * 1.02
		var at := Rect2(Vector2(art.get_center().x - side * 0.5, art.end.y - side * 0.98), Vector2(side, side))
		draw_texture_rect(trophy, at, false, Color(look.felt_dark.darkened(0.4), 0.92 * a) if pending else Color(1, 1, 1, a))
	# The corner marks, as on a playing card: the League's numeral over a pin.
	var numeral: String = entry.get("numeral", NUMERALS[index % NUMERALS.size()]) # Puzzle Challenge: none
	var corner_size := int(maxf(10.0, 13.0 * k))
	for far in [false, true]:
		# The far corner's mark is the near one turned upside down.
		draw_set_transform(inset.end if far else inset.position, PI if far else 0.0, Vector2.ONE)
		var w := FONT.get_string_size(numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, corner_size).x
		draw_string(FONT, Vector2(10 * k - w * 0.5, 17 * k), numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, corner_size, Color(look.edge, a))
		_pin(Vector2(10, 22) * k, k * 1.4, look, a)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# The name plate and the line under it.
	var plate := Rect2(Vector2(art.position.x - 2 * k, art.end.y + 8 * k), Vector2(art.size.x + 4 * k, 34 * k))
	var plate_box := StyleBoxFlat.new()
	plate_box.bg_color = Color(look.plate, a)
	plate_box.border_color = Color(look.edge, 0.85 * a)
	plate_box.set_border_width_all(maxi(1, int(1.5 * k)))
	plate_box.set_corner_radius_all(int(5 * k))
	draw_style_box(plate_box, plate)
	var title: String = entry.get("name", "")
	var title_size := UiTheme.drawn_px(int(maxf(12.0, 19.0 * k)))
	while title_size > 10 and FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > plate.size.x - 10 * k:
		title_size -= 1
	var ink := Color(look.ink, a)
	var base_y := plate.position.y + plate.size.y * 0.5 + title_size * 0.36
	if style == "neon":
		for glow in [[2.0, 0.25]]:
			for o in [Vector2(-glow[0], 0), Vector2(glow[0], 0), Vector2(0, -glow[0]), Vector2(0, glow[0])]:
				draw_string(FONT, Vector2(plate.position.x, base_y) + o, title, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, title_size, Color(look.accent, glow[1] * a))
	draw_string(FONT, Vector2(plate.position.x, base_y), title, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, title_size, ink)
	var subtitle: String = entry.get("subtitle", "")
	if not subtitle.is_empty():
		var sub_size := UiTheme.fit_px(subtitle, int(maxf(10.0, 13.0 * k)), art.size.x)
		draw_string(FONT, Vector2(art.position.x, plate.end.y + 8 * k + sub_size * 0.8), subtitle, HORIZONTAL_ALIGNMENT_CENTER, art.size.x, sub_size, Color(look.edge, 0.9 * a))
	if pending:
		# "Coming Soon" stamped across the picture.
		var stamp_size := UiTheme.fit_px("COMING SOON", int(maxf(11.0, 16.0 * k)), art.size.x)
		var band := Rect2(Vector2(art.position.x, art.get_center().y - stamp_size * 0.9), Vector2(art.size.x, stamp_size * 1.8))
		draw_rect(band, Color(look.plate, 0.88 * a))
		draw_line(band.position, Vector2(band.end.x, band.position.y), Color(look.edge, 0.8 * a), maxf(1.0, k))
		draw_line(Vector2(band.position.x, band.end.y), band.end, Color(look.edge, 0.8 * a), maxf(1.0, k))
		draw_string(FONT, Vector2(band.position.x, band.get_center().y + stamp_size * 0.36), "COMING SOON", HORIZONTAL_ALIGNMENT_CENTER, band.size.x, stamp_size, Color(look.edge, a))
	# A locked League: barred, with the reason under its name.
	if entry.get("locked", false):
		draw_rect(art, Color(0, 0, 0, 0.55 * a))
		var lock := art.get_center()
		draw_rect(Rect2(lock + Vector2(-11, -2) * k, Vector2(22, 18) * k), Color(look.edge, a))
		draw_arc(lock + Vector2(0, -2) * k, 7.0 * k, PI, TAU, 16, Color(look.edge, a), 3.0 * k, true)
	# A neighbour sinks back.
	if dim > 0.0:
		var shade := StyleBoxFlat.new()
		shade.bg_color = Color(0.03, 0.05, 0.07, 0.55 * dim * a)
		shade.set_corner_radius_all(int(12 * k))
		draw_style_box(shade, rect)

func _round_line(rect: Rect2, radius: float, color: Color, width: float) -> void:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = color
	box.set_border_width_all(maxi(1, roundi(width)))
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	draw_style_box(box, rect)

func _rivet(at: Vector2, radius: float, look: Dictionary, a: float) -> void:
	draw_circle(at, radius, Color(look.edge.darkened(0.35), a))
	draw_circle(at - Vector2(radius, radius) * 0.3, radius * 0.45, Color(look.ink, 0.6 * a))

## A small bowling pin, the cards' suit.
func _pin(at: Vector2, k: float, look: Dictionary, a: float) -> void:
	var c := Color(look.ink, a)
	draw_circle(at + Vector2(0, 2) * k, 2.2 * k, c)
	draw_rect(Rect2(at + Vector2(-1.1, 3.5) * k, Vector2(2.2, 2.5) * k), c)
	draw_circle(at + Vector2(0, 8.5) * k, 3.4 * k, c)
	draw_rect(Rect2(at + Vector2(-2.4, 5.2) * k, Vector2(4.8, 3) * k), c)
	draw_rect(Rect2(at + Vector2(-1.6, 4.4) * k, Vector2(3.2, 1) * k), Color(look.accent, a))
