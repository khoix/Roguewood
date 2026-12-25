extends Control
## UI-61 (owner, 2026-12-03: "Warped boards are mildly visible when near them, but
## very hard to spot before you throw. Maybe add a lane view button by the Pin button
## in the hand section that gives you a bird's eye view of lane conditions."). A
## read-only sheet over the match: the lane from above, foul line at the bottom and
## the rack at the top, drawn from LaneSpec's own numbers, so it shows what the roll
## will meet:
## - the oil, to where it ends on each side (Long Oil, Two-Tone's short left);
## - a dry backend;
## - Grit's front 30 ft and Warped Boards' band from 20 to 40 ft, with its push;
## - Brass Inlay's centre strip to 40 ft and the Crowned Lane's band from 15 to 45 ft,
##   with its outward push (E18-C29);
## - the Mirror Line across the lane at 42 ft, and the Ghost Line's band from 20 to
##   45 ft with the match's previous line drawn in it (E18-C34);
## - the Rolling Mill's steel from 15 to 45 ft with its grooves, and the Slag Heap's band
##   from 20 to 40 ft with this match's lumps (E18-C41);
## - the Thorns' band from 8 to 45 ft with this match's clumps, the Wind over the whole
##   lane, and the Moss's band from 10 to 45 ft with this match's strips (E18-C49);
## - Narrow Lane's lost boards;
## - distance marks every 10 ft;
## - the lane's description and the rules in force that change the roll.
## Nothing here changes the run.
signal closed

const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const RulesText = preload("res://src/presentation/rules_text.gd")

const OIL := Color(0.3, 0.62, 1.0)
const DRY := Color(1.0, 0.62, 0.3)
const GRIT := Color(0.62, 0.46, 0.3)
const WARP := Color(0.78, 0.55, 1.0)
const BRASS := Color(0.96, 0.8, 0.36)
const CROWN := Color(0.95, 0.5, 0.75)
const MIRROR := Color(0.86, 0.92, 1.0)
const GHOST := Color(0.55, 0.95, 0.9)
const STEEL := Color(0.62, 0.68, 0.76)
const SLAG := Color(1.0, 0.48, 0.16)
const THORN := Color(0.93, 0.5, 0.42)
const BRAMBLE := Color(0.33, 0.6, 0.18)
const BREEZE := Color(0.72, 0.9, 1.0)
const MOSS := Color(0.55, 0.8, 0.28)
const ZONE_COLOURS := {"thorns": THORN, "wind": BREEZE, "moss": MOSS, "grit": GRIT, "warp": WARP, "inlay": BRASS, "crown": CROWN, "mirror": MIRROR, "ghost": GHOST, "mill": STEEL, "slag": SLAG}
const NARROW := Color(0.95, 0.35, 0.3)
const WOOD := Color("c59a62")
const WOOD_DARK := Color("8f6a3e")
const GUTTER := Color("1c2328")
const MARK := Color("e8dcc4")
const FOOT := 0.3048

var sheet: PanelContainer
var title: Label
var map: Control # the drawn lane (LaneMap)
var body: BoxContainer # the map beside its notes in landscape, above them in portrait
var notes: RulesText
var notes_frame: PanelContainer # UI-69: the notes' thin frame
var close_button: Button
var spec_shown: Dictionary = {}

## What the view draws, from the lane's condition and the rules in force:
## {name, oil_left, oil_right (m), dry (bool), zones: [{kind, from, to, label}],
## edge (m from the centre), text}. `rules` is LaneWorld.rules (RivalRules.lane_rules).
## `ghost_path`: the Ghost Line's previous line this match (E18-C34), drawn in its band.
## `slag`: the Slag Heap's lumps this match (E18-C41, LaneSpec.slag_lumps), drawn in its band.
## `nature` (E18-C49): `thorns`, this match's clumps, and `moss`, its earlier lines.
static func spec(condition: String, rules: Dictionary, name: String, text: String, ghost_path: Array = [], slag: Array = [], nature: Dictionary = {}) -> Dictionary:
	var out := {"name": name, "oil_left": Lane.oil_end(condition, -0.1), "oil_right": Lane.oil_end(condition, 0.1),
		"dry": condition in Lane.DRY_BACKEND, "zones": [], "edge": float(rules.get("gutter_edge", Lane.LANE_HALF_WIDTH)), "text": text}
	if condition == Lane.GRIT:
		out.zones.append({"kind": "grit", "from": 0.0, "to": Lane.GRIT_END_F, "label": "Grit · 0–%d ft\nSlows the ball" % _ft(Lane.GRIT_END_F)})
	if condition == Lane.WARPED_BOARDS:
		out.zones.append({"kind": "warp", "from": Lane.WARP_START_F, "to": Lane.WARP_END_F,
			"label": "Warped · %d–%d ft\nPushes it right →" % [_ft(Lane.WARP_START_F), _ft(Lane.WARP_END_F)]})
	if condition == Lane.INLAY:
		out.zones.append({"kind": "inlay", "from": 0.0, "to": Lane.INLAY_END_F, "half_width": Lane.INLAY_HALF_WIDTH,
			"label": "Inlay · 0–%d ft\nNo hook on the strip" % _ft(Lane.INLAY_END_F)})
	if condition == Lane.CROWNED:
		out.zones.append({"kind": "crown", "from": Lane.CROWN_START_F, "to": Lane.CROWN_END_F,
			"label": "Crowned · %d–%d ft\nPushes it outward" % [_ft(Lane.CROWN_START_F), _ft(Lane.CROWN_END_F)]})
	if condition == Lane.MIRROR:
		out.zones.append({"kind": "mirror", "from": Lane.MIRROR_F - 0.2, "to": Lane.MIRROR_F + 0.2, "at": Lane.MIRROR_F,
			"label": "Mirror · %d ft\nThe hook turns back" % _ft(Lane.MIRROR_F)})
	if condition == Lane.GHOST_LINE:
		out.zones.append({"kind": "ghost", "from": Lane.GHOST_START_F, "to": Lane.GHOST_END_F, "path": ghost_path.duplicate(),
			"label": ("Ghost · %d–%d ft\nDrawn to the last line" if not ghost_path.is_empty() else "Ghost · %d–%d ft\nNo line yet") % [_ft(Lane.GHOST_START_F), _ft(Lane.GHOST_END_F)]})
	if condition == Lane.ROLLING_MILL:
		out.zones.append({"kind": "mill", "from": Lane.MILL_START_F, "to": Lane.MILL_END_F, "grooves": Lane.grooves(),
			"label": "Mill · %d–%d ft\nGrooves steer it" % [_ft(Lane.MILL_START_F), _ft(Lane.MILL_END_F)]})
	if condition == Lane.SLAG_HEAP:
		out.zones.append({"kind": "slag", "from": Lane.SLAG_START_F, "to": Lane.SLAG_END_F, "lumps": slag.duplicate(true),
			"label": "Slag · %d–%d ft\nKnocks it aside" % [_ft(Lane.SLAG_START_F), _ft(Lane.SLAG_END_F)]})
	if condition == Lane.THORNS:
		out.zones.append({"kind": "thorns", "from": Lane.THORN_START_F, "to": Lane.THORN_END_F, "clumps": nature.get("thorns", []).duplicate(true),
			"label": "Thorns · %d–%d ft\nCurve around them" % [_ft(Lane.THORN_START_F), _ft(Lane.THORN_END_F)]})
	if condition == Lane.WIND:
		out.zones.append({"kind": "wind", "from": 0.0, "to": Lane.HEAD_PIN_F, "label": "Wind · All the way\nCurves ignore it"})
	if condition == Lane.MOSS:
		out.zones.append({"kind": "moss", "from": Lane.MOSS_START_F, "to": Lane.MOSS_END_F, "strips": nature.get("moss", []).duplicate(true),
			"label": ("Moss · %d–%d ft\nKeep off old lines" if not nature.get("moss", []).is_empty() else "Moss · %d–%d ft\nNone grown yet") % [_ft(Lane.MOSS_START_F), _ft(Lane.MOSS_END_F)]})
	return out

static func _ft(metres: float) -> int:
	return roundi(metres / FOOT)

func _ready() -> void:
	name = "LaneView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP # the lane under it takes no touch
	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = UiTheme.SCRIM
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.gui_input.connect(func(event): if _released(event): close())
	add_child(scrim)
	sheet = PanelContainer.new()
	sheet.name = "LaneSheet"
	sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 20.0, 16.0))
	add_child(sheet)
	sheet.minimum_size_changed.connect(func(): if visible: _fit.call_deferred())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	sheet.add_child(box)
	title = Label.new()
	title.name = "LaneTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	body = BoxContainer.new()
	body.name = "LaneBody"
	body.vertical = true
	body.add_theme_constant_override("separation", 12)
	box.add_child(body)
	map = LaneMap.new()
	map.name = "LaneMap"
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(map)
	# UI-69 (owner, 2026-12-04: "The caption also needs to be centered, and maybe
	# minimally stylized with a border"): centred, in a thin brass frame.
	notes_frame = PanelContainer.new()
	notes_frame.name = "LaneNotesFrame"
	notes_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101b20", 0.6)
	style.border_color = Color(UiTheme.BRASS, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	notes_frame.add_theme_stylebox_override("panel", style)
	body.add_child(notes_frame)
	notes = RulesText.new()
	notes.name = "LaneNotes"
	notes.font_size = 18
	notes.centered = true
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_frame.add_child(notes)
	close_button = Button.new()
	close_button.name = "CloseLane"
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(160, 56)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	box.add_child(close_button)
	hide()

func _released(event: InputEvent) -> bool:
	return (event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and not event.pressed)

## Opens the view on a spec (spec()).
func open(lane_spec: Dictionary) -> void:
	spec_shown = lane_spec
	title.text = "The Lane: %s" % String(lane_spec.get("name", "House Oil"))
	var viewport_size := get_viewport_rect().size
	var landscape := viewport_size.y < viewport_size.x
	body.vertical = not landscape
	var width := minf(600.0, viewport_size.x - 32.0)
	var tall := clampf(viewport_size.y - 430.0, 300.0, 560.0)
	if landscape:
		width = minf(960.0, viewport_size.x - 32.0)
		tall = clampf(viewport_size.y - UiTheme.pick(170.0, 190.0), 240.0, 600.0)
	map.custom_minimum_size = Vector2(minf(width - 40.0, UiTheme.pick(420.0, 480.0)) if landscape else 0.0, tall)
	notes_frame.custom_minimum_size.x = clampf(width - UiTheme.pick(460.0, 520.0), 260.0, 480.0) if landscape else 0.0
	map.spec = lane_spec
	map.queue_redraw()
	notes.text = String(lane_spec.get("text", ""))
	notes_frame.visible = not notes.text.is_empty()
	sheet.custom_minimum_size.x = width
	show()
	move_to_front()
	_fit()
	# A new note is measured before it is laid out, and when it comes out as tall as the
	# last lane's the sheet never says its size changed (E18-C49: Wind, then Moss, or any lane
	# once the phone was turned). So the sheet is fitted again as its boxes settle, all
	# before the frame is drawn.
	_settle.call_deferred(10)
	close_button.grab_focus()

func _settle(times: int) -> void:
	if not visible: return
	_fit()
	if times > 1: _settle.call_deferred(times - 1)

func _fit() -> void:
	var viewport_size := get_viewport_rect().size
	sheet.size = Vector2(sheet.custom_minimum_size.x, 0.0)
	sheet.size = sheet.get_combined_minimum_size()
	sheet.position = ((viewport_size - sheet.size) * 0.5).floor().max(Vector2.ZERO)

func close() -> void:
	if not visible: return
	hide()
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

## The lane from above, as LaneView's spec describes it.
class LaneMap extends Control:
	var spec: Dictionary = {}
	const F_MAX := 19.35 # just past the rack's back row
	const GUTTER_PX := 9.0
	const TICKS_PX := 46.0 # the distance marks' column on the left
	func ticks_px() -> float: return UiTheme.pick(TICKS_PX, 60.0)
	const LANE_SHARE := 0.45 # of the map's width, the rest for the labels
	const FOOT_INV := 1.0 / 0.3048

	const LABEL_GAP := 30.0 # from the right gutter to the labels' text

	## Where the lane is drawn: its surface, between the gutters. The whole
	## drawing (distance marks, lane, labels) is centred in the map (UI-63).
	func lane_rect() -> Rect2:
		var lane_w := clampf((size.x - ticks_px()) * LANE_SHARE, 90.0, 170.0)
		if UiTheme.large: lane_w = clampf(size.x - content_width(0.0) - 4.0, 80.0, lane_w) # the labels are not cut
		var left := maxf(0.0, floorf((size.x - content_width(lane_w)) * 0.5))
		return Rect2(left + ticks_px() + GUTTER_PX, 14.0, lane_w, size.y - 40.0)

	## The drawing's width: distance marks, gutters, lane and the widest label.
	func content_width(lane_w: float) -> float:
		return ticks_px() + GUTTER_PX * 2.0 + lane_w + LABEL_GAP + labels_width()

	func labels_width() -> float:
		var font := get_theme_default_font()
		var widest := 0.0
		var items := _items()
		for i in items.size():
			var lines := String(items[i].text).split("\n")
			for j in lines.size():
				widest = maxf(widest, 3.0 * i + font.get_string_size(lines[j], HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.drawn_px(17 if j == 0 else 15)).x)
		return widest

	## The point on the map of lane offset x (m, + to the right) and distance f (m).
	func at(x: float, f: float) -> Vector2:
		var r := lane_rect()
		return Vector2(r.position.x + (x / Lane.LANE_HALF_WIDTH * 0.5 + 0.5) * r.size.x, r.end.y - clampf(f / F_MAX, 0.0, 1.0) * r.size.y)

	func _draw() -> void:
		if spec.is_empty(): return
		var r := lane_rect()
		var font := get_theme_default_font()
		draw_rect(Rect2(r.position.x - GUTTER_PX, r.position.y, r.size.x + GUTTER_PX * 2.0, r.size.y), GUTTER)
		draw_rect(r, WOOD)
		for board in range(5, 39, 5): # a line every five boards
			var x := r.position.x + r.size.x * board / 39.0
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), WOOD_DARK, 1.0)
		# The oil, to where it ends on each side.
		var mid := r.position.x + r.size.x * 0.5
		for side in [[r.position.x, float(spec.oil_left)], [mid, float(spec.oil_right)]]:
			var top := at(0.0, side[1]).y
			draw_rect(Rect2(side[0], top, r.size.x * 0.5, r.end.y - top), Color(OIL, 0.55))
			draw_line(Vector2(side[0], top), Vector2(side[0] + r.size.x * 0.5, top), Color(OIL, 0.9), 2.0)
		if bool(spec.get("dry", false)):
			var deck := at(0.0, Lane.DECK_ZONE_F).y
			var oil_top := at(0.0, maxf(float(spec.oil_left), float(spec.oil_right))).y
			draw_rect(Rect2(r.position.x, deck, r.size.x, oil_top - deck), Color(DRY, 0.3))
		for zone in spec.get("zones", []):
			var y0 := at(0.0, float(zone.to)).y
			var y1 := at(0.0, float(zone.from)).y
			var band := Rect2(r.position.x, y0, r.size.x, y1 - y0)
			match String(zone.kind):
				"grit":
					draw_rect(band, Color(GRIT, 0.4))
					var row := 0
					for y in range(int(y0) + 4, int(y1), 7): # a fixed stipple
						for x in range(int(r.position.x) + 3 + (row % 2) * 4, int(r.end.x), 8):
							draw_circle(Vector2(x, y), 1.2, Color(GRIT.darkened(0.45), 0.8))
						row += 1
				"warp":
					draw_rect(band, Color(WARP, 0.34))
					draw_rect(band, Color(WARP, 0.95), false, 2.0)
					# Chevrons pointing to the right gutter: the push.
					var step := maxf(band.size.y / 4.0, 14.0)
					var y := band.position.y + step * 0.5
					while y < band.end.y:
						for i in 3:
							var cx := r.position.x + r.size.x * (0.25 + 0.25 * i)
							draw_polyline(PackedVector2Array([Vector2(cx - 5, y - 6), Vector2(cx + 3, y), Vector2(cx - 5, y + 6)]), Color(1, 1, 1, 0.9), 2.5)
						y += step
				"inlay":
					# The polished strip down the middle, ending at a clear line.
					var half := float(zone.get("half_width", Lane.INLAY_HALF_WIDTH))
					var strip := Rect2(at(-half, 0.0).x, y0, at(half, 0.0).x - at(-half, 0.0).x, y1 - y0)
					draw_rect(strip, Color(BRASS, 0.85))
					draw_line(Vector2(strip.position.x, y0), Vector2(strip.position.x, y1), BRASS.darkened(0.35), 1.5)
					draw_line(Vector2(strip.end.x, y0), Vector2(strip.end.x, y1), BRASS.darkened(0.35), 1.5)
					draw_line(Vector2(r.position.x, y0), Vector2(r.end.x, y0), Color(BRASS, 0.95), 2.5)
				"mirror":
					# A silvered line across the lane with a pair of arrows turning back, and
					# the back lane silvered past it to the deck, as the lane wears it (G13).
					var y := at(0.0, float(zone.get("at", Lane.MIRROR_F))).y
					var deck := at(0.0, Lane.DECK_ZONE_F).y
					var back := Rect2(r.position.x, deck, r.size.x, y - deck)
					draw_rect(back, Color(MIRROR, 0.55))
					for i in 3: # a mirror's sheen, three pale strokes across the silver
						var sx := back.position.x + back.size.x * (0.2 + 0.28 * i)
						draw_line(Vector2(sx, back.end.y - 6), Vector2(sx + back.size.x * 0.12, back.position.y + 6), Color(1, 1, 1, 0.45), 3.0)
					draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(MIRROR, 0.95), 4.0)
					draw_line(Vector2(r.position.x, y - 3), Vector2(r.end.x, y - 3), Color(0.35, 0.4, 0.5, 0.9), 1.0)
					for sign in [-1.0, 1.0]:
						var cx: float = r.position.x + r.size.x * (0.5 + sign * 0.22)
						draw_polyline(PackedVector2Array([Vector2(cx - sign * 10, y + 16), Vector2(cx, y + 4), Vector2(cx + sign * 10, y + 16)]), Color(1, 1, 1, 0.9), 2.5)
				"ghost":
					draw_rect(band, Color(GHOST, 0.14))
					draw_rect(band, Color(GHOST, 0.8), false, 1.5)
					# The match's previous line, a sample a foot, as a pale trail.
					var path: Array = zone.get("path", [])
					var points := PackedVector2Array()
					for i in path.size():
						points.append(at(clampf(float(path[i]), -Lane.LANE_HALF_WIDTH, Lane.LANE_HALF_WIDTH), Lane.GHOST_START_F + i * Lane.GHOST_STEP))
					if points.size() > 1:
						draw_polyline(points, Color(GHOST, 0.35), 9.0)
						draw_polyline(points, Color(1, 1, 1, 0.9), 2.0)
				"mill":
					# Rolled steel with its grooves running up the lane (E18-C41): a dark
					# channel with a bright lip, so the lines read without colour.
					draw_rect(band, Color(STEEL, 0.62))
					draw_rect(band, Color(STEEL.lightened(0.3), 0.95), false, 2.0)
					for gx in zone.get("grooves", []):
						var x0 := at(float(gx), 0.0).x
						draw_line(Vector2(x0, y0 + 2), Vector2(x0, y1 - 2), Color(0.12, 0.14, 0.18, 0.95), 3.0)
						draw_line(Vector2(x0 + 2.0, y0 + 2), Vector2(x0 + 2.0, y1 - 2), Color(1, 1, 1, 0.6), 1.0)
				"slag":
					# Cooled slag (E18-C41): an ash tint over the band and this match's lumps,
					# dark crusts with a glowing rim, as wide as the stretch that knocks a ball.
					draw_rect(band, Color(0.35, 0.3, 0.28, 0.3))
					draw_rect(band, Color(SLAG, 0.8), false, 1.5)
					var radius := maxf(at(Lane.SLAG_RADIUS, 0.0).x - at(0.0, 0.0).x, 5.0)
					for lump in zone.get("lumps", []):
						var c := at(float(lump.x), float(lump.f))
						draw_circle(c, radius + 2.5, Color(SLAG, 0.9))
						draw_circle(c, radius, Color(0.16, 0.13, 0.12))
						draw_arc(c, radius * 0.55, 0.4, 2.6, 8, Color(SLAG.lightened(0.3), 0.9), 1.5)
				"thorns":
					# A bramble at each clump (E18-C49): a green tangle as wide as the stretch
					# that catches a ball, with pale thorns round it.
					draw_rect(band, Color(0.24, 0.3, 0.12, 0.28))
					draw_rect(band, Color(THORN, 0.8), false, 1.5)
					for clump in zone.get("clumps", []):
						var c := at(float(clump.x), float(clump.f))
						var radius := maxf(at(float(clump.r), 0.0).x - at(0.0, 0.0).x, 5.0)
						for spike in 9:
							var out := Vector2.from_angle(TAU * spike / 9.0)
							draw_line(c + out * radius * 0.6, c + out * (radius + 5.0), Color(1.0, 0.95, 0.78), 2.0)
						draw_circle(c, radius, BRAMBLE)
						for leaf in 3: # its leaves, and a wild rose
							draw_line(c, c + Vector2.from_angle(TAU * leaf / 3.0 + 0.5) * radius * 0.7, BRAMBLE.darkened(0.4), 1.6)
						draw_circle(c, radius * 0.28, Color(0.95, 0.35, 0.5))
				"wind":
					# The wind blows either way (E18-C49): long gust strokes in both directions.
					draw_rect(band, Color(BREEZE, 0.12))
					var gust := maxf(band.size.y / 9.0, 20.0)
					var gy := band.position.y + gust * 0.5
					var way := 1.0
					while gy < band.end.y:
						var gx := r.position.x + r.size.x * (0.5 - way * 0.3)
						var tip := Vector2(gx + way * r.size.x * 0.6, gy)
						draw_line(Vector2(gx, gy), tip, Color(1, 1, 1, 0.85), 2.2, true)
						draw_polyline(PackedVector2Array([tip + Vector2(-way * 9.0, -6.0), tip, tip + Vector2(-way * 9.0, 6.0)]), Color(1, 1, 1, 0.85), 2.2, true)
						way = -way
						gy += gust
				"moss":
					# A green strip on every earlier line of the match (E18-C49).
					draw_rect(band, Color(MOSS, 0.14))
					draw_rect(band, Color(MOSS, 0.8), false, 1.5)
					var broad := (at(Lane.MOSS_HALF_WIDTH, 0.0).x - at(0.0, 0.0).x) * 2.0
					for path in zone.get("strips", []):
						var line := PackedVector2Array()
						for i in path.size():
							line.append(at(clampf(float(path[i]), -Lane.LANE_HALF_WIDTH, Lane.LANE_HALF_WIDTH), Lane.MOSS_START_F + i * Lane.MOSS_STEP))
						if line.size() > 1:
							draw_polyline(line, MOSS.darkened(0.45), broad + 3.0)
							draw_polyline(line, MOSS, maxf(broad - 1.0, 3.0))
				"crown":
					draw_rect(band, Color(CROWN, 0.26))
					draw_rect(band, Color(CROWN, 0.95), false, 2.0)
					var mid_x := at(0.0, 0.0).x
					_dashes(Vector2(mid_x, y0), Vector2(mid_x, y1), Color(CROWN, 0.95))
					# Chevrons pointing away from the centre on each side: the push outward.
					var step := maxf(band.size.y / 4.0, 14.0)
					var y := band.position.y + step * 0.5
					while y < band.end.y:
						for sign in [-1.0, 1.0]:
							for i in 2:
								var cx: float = mid_x + sign * r.size.x * (0.14 + 0.18 * i)
								draw_polyline(PackedVector2Array([Vector2(cx - sign * 4, y - 6), Vector2(cx + sign * 4, y), Vector2(cx - sign * 4, y + 6)]), Color(1, 1, 1, 0.9), 2.5)
						y += step
		# Narrow Lane: the boards lost at each edge.
		var edge := float(spec.get("edge", Lane.LANE_HALF_WIDTH))
		if edge < Lane.LANE_HALF_WIDTH - 0.001:
			for sign in [-1.0, 1.0]:
				var inner := at(sign * edge, 0.0).x
				var outer := r.position.x if sign < 0.0 else r.end.x
				draw_rect(Rect2(minf(inner, outer), r.position.y, absf(outer - inner), r.size.y), Color(NARROW, 0.45))
				_dashes(Vector2(inner, r.position.y), Vector2(inner, r.end.y), NARROW)
		# The foul line, the aiming arrows at 15 ft and the rack.
		draw_line(Vector2(r.position.x - GUTTER_PX, r.end.y), Vector2(r.end.x + GUTTER_PX, r.end.y), Color("d8473c"), 3.0)
		for board in [5, 10, 15, 20, 25, 30, 35]:
			var p := Vector2(r.position.x + r.size.x * board / 39.0, at(0.0, 15.0 * FOOT + (absf(board - 20) * 0.04)).y)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(3, 3), p + Vector2(-3, 3)]), Color(MARK, 0.85))
		for position in range(1, 11):
			var s := Lane.spot(position)
			var p := at(s.x, s.y)
			draw_circle(p, 4.5, Color.WHITE)
			draw_arc(p, 4.5, 0.0, TAU, 12, Color(0.1, 0.1, 0.1), 1.0)
		# Distance marks every 10 ft, on the left.
		for ft in range(0, 70, 10):
			var y := at(0.0, ft * FOOT).y
			var left := r.position.x - GUTTER_PX - ticks_px()
			draw_line(Vector2(left + ticks_px() - 6.0, y), Vector2(r.position.x - GUTTER_PX, y), Color(MARK, 0.6), 1.0)
			draw_string(font, Vector2(left, y + 5.0), "%d ft" % ft, HORIZONTAL_ALIGNMENT_RIGHT, ticks_px() - 10.0, UiTheme.drawn_px(14), Color(MARK, 0.8))
		_labels(font, r)

	## Labels on the right, each with a bracket over the stretch it names; pushed
	## apart so they never overlap.
	func _labels(font: Font, r: Rect2) -> void:
		var items := _items()
		var x := r.end.x + GUTTER_PX + 12.0
		var width := size.x - x
		var last := -INF
		for i in items.size():
			var item: Dictionary = items[i]
			var y0 := at(0.0, float(item.to)).y
			var y1 := at(0.0, float(item.from)).y
			var bx := x + 3.0 * i
			draw_line(Vector2(bx, y0 + 1), Vector2(bx, y1 - 1), item.color, 3.0)
			draw_line(Vector2(bx, y0 + 1), Vector2(bx - 6, y0 + 1), item.color, 2.0)
			draw_line(Vector2(bx, y1 - 1), Vector2(bx - 6, y1 - 1), item.color, 2.0)
			var lines := String(item.text).split("\n")
			var y := maxf((y0 + y1) * 0.5 - lines.size() * 9.0 + 14.0, last + 6.0)
			for j in lines.size():
				draw_string(font, Vector2(x + 18.0, y + j * 19.0), lines[j], HORIZONTAL_ALIGNMENT_LEFT, width - 20.0, UiTheme.drawn_px(17 if j == 0 else 15), item.color.lightened(0.35) if j == 0 else Color(MARK, 0.85))
			last = y + (lines.size() - 1) * 19.0 + 8.0

	## The labels, top of the map first.
	func _items() -> Array:
		var items: Array = []
		if spec.is_empty(): return items
		var oil_l := float(spec.oil_left)
		var oil_r := float(spec.oil_right)
		if is_equal_approx(oil_l, oil_r):
			items.append({"from": 0.0, "to": oil_r, "color": OIL, "text": "Oil · %d ft" % roundi(FOOT_INV * oil_r)})
		else:
			items.append({"from": 0.0, "to": oil_r, "color": OIL, "text": "Oil · %d ft right\n%d ft left" % [roundi(FOOT_INV * oil_r), roundi(FOOT_INV * oil_l)]})
		if bool(spec.get("dry", false)):
			items.append({"from": maxf(oil_l, oil_r), "to": Lane.DECK_ZONE_F, "color": DRY, "text": "Dry backend\nHooks harder"})
		for zone in spec.get("zones", []):
			items.append({"from": float(zone.from), "to": float(zone.to), "color": ZONE_COLOURS.get(String(zone.kind), WARP), "text": String(zone.label)})
		if float(spec.get("edge", Lane.LANE_HALF_WIDTH)) < Lane.LANE_HALF_WIDTH - 0.001:
			items.append({"from": 0.0, "to": F_MAX, "color": NARROW, "text": "Narrow Lane\n2 boards in"})
		items.sort_custom(func(a, b): return float(a.from + a.to) > float(b.from + b.to))
		return items

	func _dashes(a: Vector2, b: Vector2, color: Color) -> void:
		var length := a.distance_to(b)
		var t := 0.0
		while t < length:
			draw_line(a.lerp(b, t / length), a.lerp(b, minf(t + 8.0, length) / length), color, 2.0)
			t += 14.0

