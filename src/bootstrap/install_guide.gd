extends Control
## UI-87 (owner, 2026-12-06): "an install icon in the top right corner of the title
## screen. When clicked, a properly themed popup overlay should visually instruct the
## player on how to install the app for Android (PWA) or iOS (Add to Homescreen)."
## Over the dimmed title, a framed card: two tabs (Android, iPhone & iPad), a drawn
## phone showing where the browser's button is, and four numbered steps, each with
## its icon. It opens on the player's own platform when the browser says which.
## "Got It", Escape or a tap on the dim closes it; the title never starts under it.
## The title offers it only where the game is not installed already: a browser tab,
## not the Home Screen app, and not a native phone build.
signal closed

const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const NIGHT := Color("0b1116")
const INK := Color("101820")
const BRASS := Color("e7bc70")
const IVORY := Color("f4e6cd")
const SEA_GLASS := Color("95d9cb")

## Each platform's browser and steps: [glyph, words]. Quoted names are the browser's
## own labels (checked 2026-12: Chrome's menu, then Add to Home screen, then Install;
## Safari's Share, then Add to Home Screen, with Open as Web App on by default).
const STEPS := {
	"android": {
		"browser": "In Chrome",
		"steps": [
			["kebab", "Tap Chrome's menu, the [color=#e7bc70]three dots[/color] at the top right."],
			["add_home", "Tap [color=#e7bc70]Add to Home screen[/color]."],
			["download", "Tap [color=#e7bc70]Install[/color]."],
			["home", "Play Roguewood from your Home screen."],
		],
	},
	"ios": {
		"browser": "In Safari",
		"steps": [
			["share", "Tap [color=#e7bc70]Share[/color]. If it is hidden, tap the [color=#e7bc70]three dots[/color] first."],
			["plus_square", "Scroll down and tap [color=#e7bc70]Add to Home Screen[/color]."],
			["toggle", "Keep [color=#e7bc70]Open as Web App[/color] on, then tap [color=#e7bc70]Add[/color]."],
			["home", "Play Roguewood from your Home Screen."],
		],
	},
}

var platform := "android"
var reduced_motion := false
var card: PanelContainer
var heading: Label
var subline: Label
var android_tab: Button
var ios_tab: Button
var phone: PhoneSketch
var browser: Label
var steps: VBoxContainer
var body: BoxContainer
var close_button: Button
var _return_focus: Control


## A 24-unit pixel glyph drawn in code, so it stays crisp at any size.
class InstallGlyph extends Control:
	var kind := "install"
	var color := Color("e7bc70")
	func _init(glyph: String = "install") -> void:
		kind = glyph
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	## A stroke with round caps and joins (UI-87, the owner's reference icon).
	func _line(points: Array, u: float, origin: Vector2, weight: float = 2.0) -> void:
		var out := PackedVector2Array()
		for p in points: out.append(origin + Vector2(p[0], p[1]) * u)
		var width := maxf(2.0, u * weight)
		draw_polyline(out, color, width)
		for at in out: draw_circle(at, width * 0.5, color)
	func _shape(parts: Array, cuts: Array, u: float, origin: Vector2, fill: Color) -> void:
		var shapes: Array = [parts[0]]
		for part in parts.slice(1):
			var merged: Array = []
			for shape in shapes: merged.append_array(Geometry2D.merge_polygons(shape, part))
			shapes = merged.filter(func(poly): return not Geometry2D.is_polygon_clockwise(poly))
		for cut in cuts:
			var kept: Array = []
			for shape in shapes: kept.append_array(Geometry2D.clip_polygons(shape, cut))
			shapes = kept.filter(func(poly): return not Geometry2D.is_polygon_clockwise(poly))
		for shape in shapes:
			var placed := PackedVector2Array()
			for point in shape: placed.append(origin + point * u)
			draw_colored_polygon(placed, fill)
	static func _ellipse(centre: Vector2, radii: Vector2, turn: float = 0.0, steps: int = 28) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in steps:
			var a := TAU * i / steps
			out.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(turn))
		return out
	func _box(a: Vector2, b: Vector2, u: float, origin: Vector2) -> void:
		_line([[a.x, a.y], [b.x, a.y], [b.x, b.y], [a.x, b.y], [a.x, a.y]], u, origin)
	func _draw() -> void:
		var u := minf(size.x, size.y) / 24.0
		var o := (size - Vector2.ONE * 24.0 * u) * 0.5
		match kind:
			"install": # the owner's reference: an arrow down into an open tray
				_line([[12, 3.5], [12, 14.5]], u, o, 2.6)
				_line([[7.5, 10], [12, 14.5], [16.5, 10]], u, o, 2.6)
				_line([[4.5, 14.5], [4.5, 18], [5.2, 19.6], [6.8, 20.3], [17.2, 20.3], [18.8, 19.6], [19.5, 18], [19.5, 14.5]], u, o, 2.6)
			"android": # the Android robot's head: dome, antennae, eyes
				var green := Color("3ddc84")
				var dome := PackedVector2Array()
				for i in 25: dome.append(o + (Vector2(12, 18) + Vector2.from_angle(PI + PI * i / 24.0) * 10.0) * u)
				draw_colored_polygon(dome, green)
				for side in [-1.0, 1.0]:
					var foot := o + Vector2(12 + side * 5.2, 9.6) * u
					var tip := o + Vector2(12 + side * 7.6, 4.6) * u
					draw_line(foot, tip, green, maxf(2.0, u * 1.4))
					draw_circle(tip, maxf(1.0, u * 0.7), green)
					draw_circle(o + Vector2(12 + side * 4.4, 13.6) * u, 1.3 * u, Color("101820"))
			"apple": # an apple with a bite and a leaf
				_shape([_ellipse(Vector2(9.1, 14.6), Vector2(6.3, 7.4)), _ellipse(Vector2(14.9, 14.6), Vector2(6.3, 7.4)), _ellipse(Vector2(12, 12.5), Vector2(6, 5))],
					[_ellipse(Vector2(22.4, 12.2), Vector2(3.6, 3.6))], u, o, color)
				_shape([_ellipse(Vector2(14.2, 4.4), Vector2(1.7, 3.5), 0.72)], [], u, o, color)
			"kebab":
				for y in [5.0, 12.0, 19.0]: draw_circle(o + Vector2(12, y) * u, 2.4 * u, color)
			"add_home":
				_box(Vector2(6, 2), Vector2(18, 22), u, o)
				_line([[12, 8], [12, 16]], u, o)
				_line([[8, 12], [16, 12]], u, o)
			"download":
				_line([[4, 15], [4, 20], [20, 20], [20, 15]], u, o)
				_line([[12, 3], [12, 15]], u, o)
				_line([[7.5, 10.5], [12, 15], [16.5, 10.5]], u, o)
			"home":
				_line([[3, 12], [12, 4], [21, 12]], u, o)
				_line([[6, 10], [6, 21], [18, 21], [18, 10]], u, o)
				_box(Vector2(10.5, 15), Vector2(13.5, 21), u, o)
			"share":
				_line([[8.5, 9], [5, 9], [5, 21], [19, 21], [19, 9], [15.5, 9]], u, o)
				_line([[12, 2.5], [12, 15]], u, o)
				_line([[8, 6.5], [12, 2.5], [16, 6.5]], u, o)
			"plus_square":
				_box(Vector2(4, 4), Vector2(20, 20), u, o)
				_line([[12, 8], [12, 16]], u, o)
				_line([[8, 12], [16, 12]], u, o)
			"toggle":
				var track := Color("4caf7a")
				draw_circle(o + Vector2(7, 12) * u, 5.0 * u, track)
				draw_circle(o + Vector2(17, 12) * u, 5.0 * u, track)
				draw_rect(Rect2(o + Vector2(7, 7) * u, Vector2(10, 10) * u), track)
				draw_circle(o + Vector2(17, 12) * u, 3.8 * u, Color("f4e6cd"))


## A small phone with the browser's bar, the game on its screen, and a ring on the
## button the first step taps: Chrome's menu at the top right, Safari's Share below.
class PhoneSketch extends Control:
	var platform := "android"
	var still := false
	var clock := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(delta: float) -> void:
		if still or not is_visible_in_tree(): return
		clock += delta
		queue_redraw()
	func spot() -> Vector2:
		var body := _body()
		return Vector2(body.end.x - body.size.x * 0.17, body.position.y + body.size.y * 0.12) if platform == "android" \
			else Vector2(body.get_center().x, body.end.y - body.size.y * 0.12)
	func _body() -> Rect2:
		var h := size.y
		var w := minf(size.x, h * 0.56)
		return Rect2(Vector2((size.x - w) * 0.5, 0), Vector2(w, h))
	func _draw() -> void:
		var body := _body()
		var shell := StyleBoxFlat.new()
		shell.bg_color = Color("1b2630")
		shell.border_color = Color("e7bc70")
		shell.set_border_width_all(3)
		shell.set_corner_radius_all(int(body.size.x * 0.14))
		draw_style_box(shell, body)
		var screen := body.grow(-7.0)
		draw_rect(screen, Color("0b1116"))
		var bar_h := body.size.y * 0.13
		var bar := Rect2(screen.position.x, screen.position.y + 4.0, screen.size.x, bar_h) if platform == "android" \
			else Rect2(screen.position.x, screen.end.y - bar_h - 4.0, screen.size.x, bar_h)
		draw_rect(bar, Color("223240"))
		var pill_w := screen.size.x * (0.62 if platform == "android" else 0.72)
		var pill := Rect2(bar.position + Vector2(6, bar_h * 0.22), Vector2(pill_w, bar_h * 0.56)) if platform == "android" \
			else Rect2(Vector2(bar.get_center().x - pill_w * 0.5, bar.position.y - bar_h * 0.95), Vector2(pill_w, bar_h * 0.6))
		var pill_box := StyleBoxFlat.new()
		pill_box.bg_color = Color("3a4c5a")
		pill_box.set_corner_radius_all(int(pill.size.y * 0.5))
		draw_style_box(pill_box, pill)
		var at := spot()
		var dim := Color("c9d3cf")
		if platform == "android":
			for i in 3: draw_circle(at + Vector2(0, (i - 1) * bar_h * 0.22), 1.8, dim)
		else:
			var s := bar_h * 0.18
			draw_polyline(PackedVector2Array([at + Vector2(-s * 0.6, -s * 0.2), at + Vector2(-s, -s * 0.2), at + Vector2(-s, s * 1.2), at + Vector2(s, s * 1.2), at + Vector2(s, -s * 0.2), at + Vector2(s * 0.6, -s * 0.2)]), dim, 1.5)
			draw_line(at + Vector2(0, -s * 1.3), at + Vector2(0, s * 0.5), dim, 1.5)
			for side in [-1.0, 1.0]: draw_line(at + Vector2(0, -s * 1.3), at + Vector2(side * s * 0.5, -s * 0.8), dim, 1.5)
		# The game on the screen: the brass wordmark between the bars.
		var font: Font = load("res://assets/ui/fonts/PixelifySans.ttf")
		var mark := int(clampf(screen.size.x * 0.15, 8, 14))
		draw_string(font, Vector2(screen.position.x, screen.get_center().y + mark * 0.35), "ROGUEWOOD", HORIZONTAL_ALIGNMENT_CENTER, screen.size.x, mark, Color("e7bc70"))
		draw_circle(screen.get_center() + Vector2(0, mark * 1.6), mark * 0.8, Color("23506a"))
		# The ring on the button to tap: it breathes unless motion is reduced.
		var pulse := 0.0 if still else fposmod(clock / 1.4, 1.0)
		var radius := bar_h * (0.42 + 0.22 * pulse)
		draw_arc(at, radius, 0, TAU, 32, Color(0.91, 0.74, 0.44, 1.0 - pulse * 0.7), 2.5)
		if not still: draw_arc(at, bar_h * 0.42, 0, TAU, 32, Color("e7bc70"), 2.0)


func _ready() -> void:
	name = "InstallGuide"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiTheme.SCRIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event):
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed: close())
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	card = PanelContainer.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", UiTheme.frame("menu", 22.0, 18.0))
	centre.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	heading = Label.new()
	heading.name = "Heading"
	heading.text = "Install Roguewood"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 35)
	heading.add_theme_color_override("font_color", BRASS)
	box.add_child(heading)
	subline = Label.new()
	subline.name = "Subline"
	subline.text = "Full screen from your Home Screen, even offline."
	subline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subline.add_theme_font_size_override("font_size", 20)
	subline.add_theme_color_override("font_color", IVORY)
	box.add_child(subline)
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	var group := ButtonGroup.new()
	android_tab = _tab(tabs, "InstallTabAndroid", "Android", group, "android")
	ios_tab = _tab(tabs, "InstallTabIos", "iPhone & iPad", group, "ios")
	body = BoxContainer.new()
	body.name = "Body"
	body.vertical = true
	body.add_theme_constant_override("separation", 12)
	box.add_child(body)
	phone = PhoneSketch.new()
	phone.name = "PhoneSketch"
	phone.custom_minimum_size = Vector2(110, 150)
	body.add_child(phone)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	body.add_child(column)
	browser = Label.new()
	browser.name = "Browser"
	browser.add_theme_font_size_override("font_size", 21)
	browser.add_theme_color_override("font_color", SEA_GLASS)
	column.add_child(browser)
	steps = VBoxContainer.new()
	steps.name = "Steps"
	steps.add_theme_constant_override("separation", 8)
	column.add_child(steps)
	var gap := Control.new() # the button's frame and focus ring reach past its rect
	gap.custom_minimum_size.y = 2
	box.add_child(gap)
	close_button = Button.new()
	close_button.name = "InstallClose"
	close_button.text = "Got It"
	close_button.custom_minimum_size = Vector2(0, 66)
	close_button.add_theme_font_size_override("font_size", 28)
	close_button.pressed.connect(close)
	box.add_child(close_button)
	resized.connect(_layout)
	show_platform(platform)

func _tab(row: Node, node_name: String, words: String, group: ButtonGroup, which: String) -> Button:
	var tab := Button.new()
	tab.name = node_name
	tab.tooltip_text = words
	# The platform's logo beside its name (owner, 2026-12-06).
	var face := HBoxContainer.new()
	face.name = "Face"
	face.alignment = BoxContainer.ALIGNMENT_CENTER
	face.add_theme_constant_override("separation", 8)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tab.add_child(face)
	var logo := InstallGlyph.new("android" if which == "android" else "apple")
	logo.name = "Logo"
	logo.color = IVORY
	logo.custom_minimum_size = Vector2(30, 30)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.add_child(logo)
	var label := Label.new()
	label.name = "Words"
	label.text = words
	label.add_theme_font_size_override("font_size", 23)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(label)
	tab.toggle_mode = true
	tab.button_group = group
	tab.custom_minimum_size = Vector2(0, 58)
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.pressed.connect(show_platform.bind(which))
	row.add_child(tab)
	return tab

## The guide's steps for "android" or "ios".
func show_platform(which: String) -> void:
	platform = which if STEPS.has(which) else "android"
	android_tab.set_pressed_no_signal(platform == "android")
	ios_tab.set_pressed_no_signal(platform == "ios")
	for tab in [android_tab, ios_tab]:
		var chosen: bool = tab.button_pressed
		tab.modulate = Color.WHITE if chosen else Color(1, 1, 1, 0.62)
		var words: Label = tab.get_node("Face/Words")
		if chosen: words.add_theme_color_override("font_color", BRASS)
		else: words.add_theme_color_override("font_color", IVORY)
	browser.text = STEPS[platform].browser
	phone.platform = platform
	phone.queue_redraw()
	for old in steps.get_children():
		steps.remove_child(old)
		old.queue_free()
	var number := 0
	for step in STEPS[platform].steps:
		number += 1
		steps.add_child(_step(number, step[0], step[1]))

func _step(number: int, glyph: String, words: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "Step%d" % number
	row.add_theme_constant_override("separation", 10)
	var count := Label.new()
	count.text = str(number)
	count.custom_minimum_size = Vector2(20, 0)
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.add_theme_font_size_override("font_size", 25)
	count.add_theme_color_override("font_color", BRASS)
	row.add_child(count)
	var tile := PanelContainer.new()
	tile.name = "Icon"
	tile.custom_minimum_size = Vector2(42, 42)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var plate := StyleBoxFlat.new()
	plate.bg_color = INK
	plate.border_color = Color(BRASS, 0.75)
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(6)
	plate.set_content_margin_all(7)
	tile.add_theme_stylebox_override("panel", plate)
	var mark := InstallGlyph.new(glyph)
	mark.name = "Glyph"
	tile.add_child(mark)
	row.add_child(tile)
	var text := RichTextLabel.new()
	text.name = "Words"
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_override("normal_font", FONT)
	text.add_theme_font_size_override("normal_font_size", 21)
	text.add_theme_color_override("default_color", IVORY)
	text.text = words
	row.add_child(text)
	return row

## The words of the steps shown, without their colour tags, for tests and tools.
func step_texts() -> Array[String]:
	var out: Array[String] = []
	for row in steps.get_children():
		var words := row.get_node_or_null("Words") as RichTextLabel
		if words != null: out.append(words.get_parsed_text())
	return out

func open(reduced: bool, which: String = "") -> void:
	reduced_motion = reduced
	phone.still = reduced
	phone.clock = 0.0
	phone.set_process(not reduced)
	show_platform(which if not which.is_empty() else default_platform())
	_return_focus = get_viewport().gui_get_focus_owner()
	move_to_front()
	show()
	_layout()
	(ios_tab if platform == "ios" else android_tab).grab_focus()

func is_open() -> bool:
	return visible

func close() -> void:
	if not visible: return
	hide()
	phone.set_process(false)
	if _return_focus != null and is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	closed.emit()

## Escape (or a gamepad's back) closes; the title under the guide never sees a key.
func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

## Portrait stacks the phone over the steps; landscape sets them side by side and
## drops the subline, so the card fits a 450-pixel-tall screen. The owner
## (2026-12-06): the guide's text at 1.25 times its first size.
func _layout() -> void:
	if card == null: return
	var portrait := size.y >= size.x
	body.vertical = portrait
	subline.visible = portrait
	phone.custom_minimum_size = Vector2(110, 150) if portrait else Vector2(120, 170)
	card.custom_minimum_size.x = minf(480.0, size.x - 32.0) if portrait else minf(760.0, size.x - 48.0)

## Whether the title offers the guide: only where the game is not installed already.
static func offered() -> bool:
	if OS.has_feature("web"):
		var installed = JavaScriptBridge.eval("!!((window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) || window.navigator.standalone === true)", true)
		return not bool(installed)
	return not (OS.has_feature("android") or OS.has_feature("ios"))

## The player's platform when the browser says (an iPad says "Macintosh" with touch).
static func default_platform() -> String:
	if OS.has_feature("web"):
		var apple = JavaScriptBridge.eval("/iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)", true)
		return "ios" if bool(apple) else "android"
	return "ios" if OS.has_feature("ios") else "android"

## The title's round-cornered brass icon button for the guide, top right: an arrow
## down into a tray (the owner's reference icon, 2026-12-06).
static func make_button() -> Button:
	var button := Button.new()
	button.name = "InstallButton"
	button.tooltip_text = "Install the app"
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(56, 56)
	button.size = Vector2(56, 56)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(INK, 0.86) if state != "pressed" and state != "hover_pressed" else Color("1b2630")
		plate.border_color = BRASS if state != "normal" else Color(BRASS, 0.8)
		plate.set_border_width_all(3 if state == "focus" else 2)
		plate.set_corner_radius_all(8)
		if state == "focus": plate.draw_center = false
		plate.shadow_color = Color(0, 0, 0, 0.45)
		plate.shadow_size = 4 if state != "focus" else 0
		button.add_theme_stylebox_override(state, plate)
	var mark := InstallGlyph.new("install")
	mark.name = "Glyph"
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mark.offset_left = 12
	mark.offset_top = 12
	mark.offset_right = -12
	mark.offset_bottom = -12
	button.add_child(mark)
	return button
