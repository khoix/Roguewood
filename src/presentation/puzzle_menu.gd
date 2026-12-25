extends Control
## W20-22 (owner, 2026-12-18: "For the Puzzle Challenges, after the loading screen,
## the player should be menu prompted for type. Right now, that's either Last Man
## Standing or Pattern Recognition. Those should drop into submenus for the various
## challenges."). Four pages in Puzzle Challenge's crimson:
## - types: the kinds of challenge, each with its progress;
## - lms: Last Man Standing's ten spots, laid out as the rack;
## - pattern: Pattern Recognition's twenty patterns.
## - world: Around The World rules and saved progress.
## A tile picks a challenge and shows it beside the tiles (its rack, medals and best);
## Play starts it. Back goes up a page, and from the first page out of the menu.
## W20-24 (owner, 2026-12-19: "make it playable now"): a pattern's Play opens its
## rack builder (page "build"): the tray's pin types, each as many as wanted, painted
## onto the rack's ten spots (the pattern's ringed); Start once all ten are filled.
signal chosen(puzzle_id: String, rack: Dictionary)
signal left

const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Circuit = preload("res://src/rules/around_world.gd")
const Dial = preload("res://src/presentation/world_board.gd")
var circuit := Circuit.new()
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const LeagueCarousel = preload("res://src/clubhouse/league_carousel.gd")
const Clubhouse = preload("res://src/clubhouse/clubhouse.gd")
const Puzzles = preload("res://src/rules/puzzles.gd")
const Items = preload("res://src/presentation/item_assets.gd")
const RACK_ROWS := [[7, 8, 9, 10], [4, 5, 6], [2, 3], [1]]
const MEDAL_INK := {"bronze": Color("d08a4e"), "silver": Color("cfd8de"), "gold": Color("f0c75e")}
const TYPES := {
	"world": {"name": "Around The World", "caption": "Clear 20 targets. Close with two strikes."},
	"lms": {"name": "Last Man Standing", "caption": "Leave one pin standing. Ten spots, one frame each."},
	"pattern": {"name": "Pattern Recognition", "caption": "Build your own rack. End the match with a pattern standing."},
}
const TIER_NAMES := {"apprentice": "Apprentice", "journeyman": "Journeyman", "expert": "Expert"}

var records: Dictionary = {} # the Career's puzzles: id -> {medal, best}
var unlocked: Array = [] # the Career's gates
var catalogue: Dictionary = {}
var page := "types"
var selected := {} # the challenge shown beside the tiles
var _lms: Array = []
var _patterns: Array = [] # W20-25: Pattern Recognition's puzzles, easiest first
var racks: Dictionary = {} # W20-24: puzzle id -> the rack last built for it (kept by the shell)
var building: Dictionary = {} # W20-24: the pattern puzzle on the build page
var built: Dictionary = {} # W20-24: its rack so far, spot ("1".."10") -> pin id
var brush := "" # W20-24: the tray's pin type being placed
var spot_buttons: Dictionary = {} # W20-24: spot -> its Button on the build page
var tray_buttons: Array[Button] = []
var start_button: Button # the action button on the build page
var fill_note: Label # the build page's count of spots still empty
var _k := 1.0
var reduced := false # the player's Reduced Motion: the lights hold still
## Owner, 2026-12-18: "ambient blurred roaming bokeh lights in the background of the
## selection page". Soft discs in the palette's warm colours, drifting and breathing.
var _lights: Array = [] # {at (0..1 of the screen), vel, radius, color, phase}
var _glow: Texture2D
var _clock := 0.0

var title: Label
var caption: Label
var body: BoxContainer # tiles beside the detail in landscape, above it in portrait
var tiles_box: Control
var detail: VBoxContainer
var back_button: Button
var action_button: Button # the footer's Play (Start on the build page), beside Back
var play_button: Button # the action button while a challenge page shows it
var tiles: Array[Button] = []

func _ready() -> void:
	name = "PuzzleMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_lms = Puzzles.load_all().filter(func(p): return p.family == "last_man_standing")
	_patterns = Puzzles.load_all().filter(func(p): return p.family == "pattern")
	var l := palette()
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	title = _label(column, "Title", 40, l.ink)
	caption = _label(column, "Caption", 17, Color(l.edge, 0.85))
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	column.add_child(gap)
	body = BoxContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	column.add_child(body)
	# Owner's play notes, 2026-12-21: Back and Play (Start on the build page) "at the
	# bottom, on the same row, equal width, and spanning the screen width", on every page.
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", 12)
	column.add_child(footer)
	back_button = Button.new()
	back_button.name = "Back"
	back_button.text = "Back"
	back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plate(back_button, false)
	back_button.pressed.connect(go_back)
	footer.add_child(back_button)
	action_button = Button.new()
	action_button.name = "Play"
	action_button.text = "Play"
	action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Clubhouse.primary_style(action_button, 26, Clubhouse.PUZZLE_ACTION)
	action_button.add_theme_font_override("font", FONT)
	action_button.pressed.connect(_on_action)
	footer.add_child(action_button)
	resized.connect(_fit)
	_make_lights()
	open("types")

func _make_lights() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.45, Color(1, 1, 1, 0.55))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	_glow = texture
	var l := palette()
	var shades: Array = [l.accent, l.inner, l.edge, Color("f0c75e"), l.accent]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026_12_18 # the same lights every visit
	for i in 22:
		_lights.append({"at": Vector2(rng.randf(), rng.randf()), "vel": Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.008, 0.025),
			"radius": rng.randf_range(30.0, 110.0), "color": shades[i % shades.size()], "alpha": rng.randf_range(0.16, 0.34), "phase": rng.randf() * TAU})

func palette() -> Dictionary:
	return LeagueCarousel.LOOKS.puzzle

## A page: "types", "lms", "pattern", "world" or "build" (open_build).
func open(next: String) -> void:
	if body.resized.is_connected(_balance_world): body.resized.disconnect(_balance_world)
	page = next
	selected = {}
	tiles.clear()
	spot_buttons = {}
	tray_buttons.clear()
	start_button = null
	fill_note = null
	play_button = null
	# The action shows on challenge and build pages; the types page has Back alone.
	action_button.visible = next != "types"
	action_button.disabled = false
	action_button.name = "Play"
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	if page == "build":
		_build_page()
	elif page == "types":
		title.text = "Puzzle Challenge"
		caption.text = "Choose a challenge."
		tiles_box = BoxContainer.new()
		tiles_box.name = "Types"
		tiles_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tiles_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tiles_box.add_theme_constant_override("separation", 16)
		body.add_child(tiles_box)
		for kind in ["lms", "pattern", "world"]:
			var tile := _tile(tiles_box, "Type_" + kind, {"kind": kind})
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
			tile.pressed.connect(open.bind(kind), CONNECT_DEFERRED)
		detail = null
	elif page == "world":
		_world_page()
	else:
		title.text = TYPES[page].name
		caption.text = TYPES[page].caption
		if page == "lms":
			tiles_box = VBoxContainer.new()
			tiles_box.name = "Rack"
			tiles_box.alignment = BoxContainer.ALIGNMENT_CENTER
			tiles_box.add_theme_constant_override("separation", 6)
			for row in RACK_ROWS:
				var line := HBoxContainer.new()
				line.alignment = BoxContainer.ALIGNMENT_CENTER
				line.add_theme_constant_override("separation", 6)
				tiles_box.add_child(line)
				for spot in row:
					var puzzle := _spot(spot)
					if not puzzle.is_empty(): _tile(line, "Spot%d" % spot, {"puzzle": puzzle, "pattern": [spot], "label": str(spot)})
			body.add_child(tiles_box)
		else:
			# Owner's play notes, 2026-12-21: "instead of making the selection menu
			# scrollable, better use the space so it doesn't need to be": the twenty
			# tiles are sized to fit (_fit), the detail beside its rack in one row.
			tiles_box = GridContainer.new()
			tiles_box.name = "Patterns"
			# Centred on the page (owner's play notes, 2026-12-21: "the selections aren't
			# centered and they should be"); a grid packs its cells to the left when filled.
			tiles_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tiles_box.add_theme_constant_override("h_separation", 6)
			tiles_box.add_theme_constant_override("v_separation", 6)
			tiles_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			body.add_child(tiles_box)
			# Owner's play notes, 2026-12-21: "Locked patterns should be at the bottom of
			# the selection menu, not spread out." The open ones first, easiest first.
			var open_ones: Array = _patterns.filter(func(p): return Puzzles.locked_pins(p, catalogue, unlocked).is_empty())
			var listed: Array = open_ones + _patterns.filter(func(p): return p not in open_ones)
			for i in listed.size():
				var puzzle: Dictionary = listed[i]
				_tile(tiles_box, "Pattern%d" % (i + 1), {"puzzle": puzzle, "pattern": puzzle.pattern.map(func(s): return int(s)), "label": str(i + 1), "name": puzzle.name,
					"locked": puzzle not in open_ones})

		detail = VBoxContainer.new()
		detail.name = "Detail"
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.add_theme_constant_override("separation", 8)
		body.add_child(detail)
	_fit()
	if not tiles.is_empty():
		_select(tiles[0])
		tiles[0].grab_focus()

func go_back() -> void:
	if page == "types": left.emit()
	elif page == "build":
		var from: String = building.get("id", "")
		open("pattern")
		for tile in tiles:
			if tile.get_meta("entry").get("puzzle", {}).get("id", "") == from: tile.grab_focus()
	else:
		var from := page
		open("types")
		var tile: Button = tiles_box.get_node_or_null("Type_" + from)
		if tile != null: tile.grab_focus()

func _spot(spot: int) -> Dictionary:
	for puzzle in _lms:
		if puzzle.pattern.size() == 1 and int(puzzle.pattern[0]) == spot: return puzzle
	return {}

## A pin is the player's once every gate it needs is in the Career (owner, Q7).
func pin_unlocked(pin_id: String) -> bool:
	for item in catalogue.get("items", []):
		if item.id == pin_id:
			return item.get("unlock", {}).get("prerequisites", []).all(func(g): return g in unlocked)
	return false

func _record(puzzle: Dictionary) -> Dictionary:
	return records.get(String(puzzle.get("id", "")), {})

## Medals so far for a type's tile: {gold, silver, bronze, solved, total}.
func progress(kind: String) -> Dictionary:
	var list: Array = _lms if kind == "lms" else _patterns
	var out := {"gold": 0, "silver": 0, "bronze": 0, "solved": 0, "total": list.size()}
	for puzzle in list:
		var medal := String(_record(puzzle).get("medal", ""))
		if medal in Puzzles.MEDALS:
			out[medal] += 1
			out.solved += 1
	return out

func _tile(parent: Control, node_name: String, entry: Dictionary) -> Button:
	var tile := Button.new()
	tile.name = node_name
	tile.set_meta("entry", entry)
	tile.focus_mode = Control.FOCUS_ALL
	tile.clip_contents = true
	_tile_style(tile, false)
	tile.draw.connect(_draw_tile.bind(tile))
	tile.focus_entered.connect(_select.bind(tile))
	if not entry.has("kind"):
		# Owner, 2026-12-19: "Selecting should just select and require the play
		# button to play." A tap (or Enter) on a tile only chooses it.
		tile.pressed.connect(_select.bind(tile))
	parent.add_child(tile)
	tiles.append(tile)
	return tile

func _tile_style(tile: Button, on: bool) -> void:
	var l := palette()
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.draw_center = state != "focus"
		box.bg_color = Color(l.plate, 0.78) if state == "normal" else Color(l.felt, 0.88) # the lights glow through
		box.border_color = l.edge if on or state == "focus" else Color(l.inner, 0.9)
		box.set_border_width_all(3 if on or state == "focus" else 2)
		box.border_width_bottom = 5
		box.set_corner_radius_all(10)
		tile.add_theme_stylebox_override(state, box)

func _select(tile: Button) -> void:
	var entry: Dictionary = tile.get_meta("entry")
	if entry.has("kind"): return
	selected = entry
	for other in tiles:
		_tile_style(other, other == tile)
		other.queue_redraw()
	_show_detail()

## Beside the tiles: the challenge picked, its rack, its medals and Play.
func _show_detail() -> void:
	if detail == null or selected.is_empty(): return
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var l := palette()
	var puzzle: Dictionary = selected.get("puzzle", {})
	var lms := not Puzzles.is_pattern(puzzle)
	# Owner's play notes, 2026-12-21: in portrait the name, its line and the medals
	# sit in one row beside the rack, leaving the tiles the room; landscape stacks them.
	var wide := size.x > size.y
	var info: VBoxContainer = detail
	var rack := Control.new()
	rack.name = "RackDiagram"
	rack.draw.connect(func(): _draw_rack(rack, Rect2(Vector2.ZERO, rack.size).grow(-4), selected.pattern, true))
	if wide:
		rack.custom_minimum_size = Vector2(0, 118.0 * _k)
	else:
		var row := HBoxContainer.new()
		row.name = "Row"
		row.add_theme_constant_override("separation", int(12 * _k))
		detail.add_child(row)
		rack.custom_minimum_size = Vector2(118, 104) * _k
		rack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(rack)
		info = VBoxContainer.new()
		info.name = "Info"
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", int(6 * _k))
		row.add_child(info)
	var heading := _label(info, "Name", 30, l.ink)
	heading.text = String(puzzle.name)
	if wide:
		detail.add_child(rack)
	var line := _label(info, "Line", 17, Color(l.edge, 0.9))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if lms:
		line.text = "Leave only the Anchor standing. One frame."
		var medals := HFlowContainer.new()
		medals.name = "Medals"
		medals.alignment = FlowContainer.ALIGNMENT_CENTER
		medals.add_theme_constant_override("h_separation", 8)
		info.add_child(medals)
		var record := _record(puzzle)
		var earned := Puzzles.rank(String(record.get("medal", "")))
		for i in Puzzles.MEDALS.size():
			var medal: String = Puzzles.MEDALS[i]
			_pill(medals, medal.capitalize(), str(int(puzzle.medals[medal])), MEDAL_INK[medal], i <= earned)
		if record.has("best"):
			_pill(medals, "Best", str(int(record.best)), l.ink, true)
	else:
		var frames := int(puzzle.frames)
		line.text = "%s · %d Frames. Build your rack, then leave only these pins standing." % [TIER_NAMES.get(String(puzzle.get("tier", "")), "Pattern"), frames]
		var medals := HFlowContainer.new()
		medals.name = "Medals"
		medals.alignment = FlowContainer.ALIGNMENT_CENTER
		medals.add_theme_constant_override("h_separation", 8)
		info.add_child(medals)
		var earned := Puzzles.rank(String(_record(puzzle).get("medal", "")))
		for i in Puzzles.MEDALS.size():
			var medal: String = Puzzles.MEDALS[i]
			var within := int(puzzle.medals[medal])
			if medal == "silver" and within == int(puzzle.medals.gold): continue # a two-frame puzzle: gold or bronze
			_pill(medals, medal.capitalize(), "%d Frame%s" % [within, "" if within == 1 else "s"], MEDAL_INK[medal], i <= earned)
		if selected.get("locked", false):
			var lock := _label(info, "Locked", 17, l.accent)
			lock.text = "Locked · Win more pins in the Leagues."
	play_button = action_button
	play_button.name = "Play"
	play_button.text = "Locked" if selected.get("locked", false) else "Play"
	play_button.disabled = selected.get("locked", false)

## The footer's action: Play on a challenge page, Start on the build page.
func _on_action() -> void:
	if page == "build":
		start_built()
		return
	if page == "world": # ASTRA-WORLD
		chosen.emit(Circuit.ID, {})
		return
	var puzzle: Dictionary = selected.get("puzzle", {})
	if puzzle.is_empty() or selected.get("locked", false): return
	if Puzzles.is_pattern(puzzle): open_build(puzzle)
	else: chosen.emit(String(puzzle.id), {})

## W20-24: the rack builder for a pattern puzzle, on the rack last built for it.
func open_build(puzzle: Dictionary) -> void:
	building = puzzle
	built = racks.get(String(puzzle.id), {}).duplicate()
	var tray: Array = puzzle.get("tray", [])
	brush = String(tray[0]) if not tray.is_empty() else "pin.wood"
	open("build")
	tray_buttons[0].grab_focus()

func _build_page() -> void:
	var l := palette()
	title.text = String(building.name)
	caption.text = "Fill all ten spots from the tray. Ringed spots must stay standing."
	tiles_box = VBoxContainer.new()
	tiles_box.name = "BuildRack"
	tiles_box.alignment = BoxContainer.ALIGNMENT_CENTER
	tiles_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tiles_box.add_theme_constant_override("separation", 6)
	body.add_child(tiles_box)
	for row in RACK_ROWS:
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 6)
		tiles_box.add_child(line)
		for spot in row:
			var button := Button.new()
			button.name = "Spot%d" % spot
			button.focus_mode = Control.FOCUS_ALL
			_tile_style(button, false)
			button.draw.connect(_draw_build_spot.bind(button, spot))
			button.pressed.connect(place.bind(spot))
			line.add_child(button)
			spot_buttons[spot] = button
	detail = VBoxContainer.new()
	detail.name = "Builder"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	body.add_child(detail)
	var tray_title := _label(detail, "TrayTitle", 18, Color(l.edge, 0.9))
	tray_title.text = "Tray · Tap a pin, then tap spots"
	var tray := HFlowContainer.new()
	tray.name = "Tray"
	tray.alignment = FlowContainer.ALIGNMENT_CENTER
	tray.add_theme_constant_override("h_separation", 8)
	tray.add_theme_constant_override("v_separation", 8)
	detail.add_child(tray)
	for pin_id in building.get("tray", []):
		var chip := Button.new()
		chip.name = "Tray_" + String(pin_id).get_slice(".", 1)
		chip.set_meta("pin", String(pin_id))
		chip.focus_mode = Control.FOCUS_ALL
		chip.text = _pin_name(String(pin_id))
		chip.icon = Items.small_icon(String(pin_id))
		chip.add_theme_font_override("font", FONT)
		chip.add_theme_color_override("font_color", l.ink)
		chip.add_theme_color_override("font_focus_color", l.ink)
		chip.add_theme_color_override("font_hover_color", l.ink)
		chip.add_theme_color_override("font_pressed_color", l.ink)
		chip.pressed.connect(_set_brush.bind(String(pin_id)))
		tray.add_child(chip)
		tray_buttons.append(chip)
	var tools := HBoxContainer.new()
	tools.name = "Tools"
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_theme_constant_override("separation", 10)
	detail.add_child(tools)
	for spec in [["FillEmpty", "Fill Empty", fill_empty], ["Clear", "Clear", clear_rack]]:
		var button := Button.new()
		button.name = spec[0]
		button.text = spec[1]
		_plate(button, false)
		button.pressed.connect(spec[2])
		tools.add_child(button)
	fill_note = _label(detail, "ToFill", 17, Color(l.edge, 0.85))
	start_button = action_button
	start_button.name = "Start"
	start_button.text = "Start"
	_refresh_build()

func _pin_name(pin_id: String) -> String:
	for item in catalogue.get("items", []):
		if item.id == pin_id: return String(item.name).trim_suffix(" Pin")
	return pin_id.get_slice(".", 1).capitalize()

func _set_brush(pin_id: String) -> void:
	brush = pin_id
	_refresh_build()

## Puts the tray's chosen pin in a spot (replacing what was there).
func place(spot: int) -> void:
	if page != "build" or brush.is_empty(): return
	built[str(spot)] = brush
	_refresh_build()

func fill_empty() -> void:
	for spot in range(1, 11):
		if not built.has(str(spot)): built[str(spot)] = brush
	_refresh_build()

func clear_rack() -> void:
	built = {}
	_refresh_build()

func rack_full() -> bool:
	return range(1, 11).all(func(spot): return built.has(str(spot)))

func start_built() -> void:
	if not rack_full(): return
	racks[String(building.id)] = built.duplicate()
	chosen.emit(String(building.id), built.duplicate())

func _refresh_build() -> void:
	var l := palette()
	for chip in tray_buttons:
		var on: bool = chip.get_meta("pin") == brush
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.draw_center = state != "focus"
			box.bg_color = Color(l.inner, 0.85) if on else Color(l.plate, 0.85)
			box.border_color = l.edge if on or state == "focus" else Color(l.inner, 0.9)
			box.set_border_width_all(3 if on or state == "focus" else 2)
			box.set_corner_radius_all(10)
			box.content_margin_left = 8
			box.content_margin_right = 12
			box.content_margin_top = 4
			box.content_margin_bottom = 4
			chip.add_theme_stylebox_override(state, box)
	for spot in spot_buttons:
		spot_buttons[spot].queue_redraw()
	if start_button != null:
		start_button.disabled = not rack_full()
		fill_note.text = "Rack full · Ready to start" if rack_full() else "%d Spot%s to Fill" % [10 - built.size(), "" if 10 - built.size() == 1 else "s"]

## A build spot: its pin's art (or an empty socket), its number, a brass ring when
## the pattern needs it standing.
func _draw_build_spot(button: Button, spot: int) -> void:
	var l := palette()
	var r := Rect2(Vector2.ZERO, button.size)
	var ringed: bool = spot in building.get("pattern", []).map(func(s): return int(s))
	var c := r.get_center()
	var radius := minf(r.size.x, r.size.y) * 0.36
	if ringed:
		button.draw_arc(c, radius, 0, TAU, 32, Color("f0c75e"), maxf(2.0, 3.5 * _k))
	var pin_id := String(built.get(str(spot), ""))
	if pin_id.is_empty():
		button.draw_arc(c, radius * 0.5, 0, TAU, 20, Color(l.edge, 0.35), maxf(1.0, 1.5 * _k))
	else:
		var art := Items.small_icon(pin_id)
		if art != null:
			var h := radius * 1.6
			var w := h * art.get_width() / maxf(1.0, art.get_height())
			button.draw_texture_rect(art, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), false)
	var fs := int(clampf(r.size.y * 0.2, 11, 22))
	button.draw_string(FONT, Vector2(6 * _k, 4 * _k + fs), str(spot), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(l.ink, 0.8))

func _pill(parent: Control, word: String, value: String, ink: Color, lit: bool) -> void:
	var l := palette()
	var pill := PanelContainer.new()
	pill.name = "Pill" + word
	var box := StyleBoxFlat.new()
	box.bg_color = Color(l.felt_dark, 0.9)
	box.border_color = Color(ink, 1.0 if lit else 0.35)
	box.set_border_width_all(2)
	box.set_corner_radius_all(14)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", box)
	var text := _label(pill, "Text", 16, Color(ink, 1.0 if lit else 0.45))
	text.text = word if value.is_empty() else "%s · %s" % [word, value]
	parent.add_child(pill)

func _label(parent: Control, node_name: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.set_meta("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _plate(button: Button, primary: bool) -> void:
	var l := palette()
	if primary:
		Clubhouse.primary_style(button, 24, Clubhouse.PUZZLE_ACTION)
	else:
		Clubhouse.secondary_style(button, 22)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var box: StyleBoxFlat = button.get_theme_stylebox(state).duplicate()
			box.bg_color = Color(l.plate) if state == "normal" else Color(l.felt)
			box.border_color = l.edge
			button.add_theme_stylebox_override(state, box)
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(key, l.ink)
	button.add_theme_font_override("font", FONT)

## Portrait stacks; landscape sets the tiles beside the detail. Sizes follow the screen.
func _fit() -> void:
	if body == null: return
	var wide := size.x > size.y
	_k = clampf(minf(size.x, size.y) / 450.0, 0.75, 1.6)
	var margin: MarginContainer = get_node("Margin")
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, int(18 * _k))
	margin.add_theme_constant_override("margin_top", int((14 if wide else 34) * _k))
	margin.add_theme_constant_override("margin_bottom", int(14 * _k))
	for label in [title, caption]:
		label.add_theme_font_size_override("font_size", int(label.get_meta("font_size") * _k * (0.8 if wide else 1.0)))
	for button in [back_button, action_button]:
		button.custom_minimum_size = Vector2(0, 56 * _k * (0.8 if wide else 1.0))
		button.add_theme_font_size_override("font_size", int(24 * _k * (0.85 if wide else 1.0)))
	body.vertical = not wide
	if page == "world": _balance_world.call_deferred()
	if tiles_box == null: return
	if page == "types":
		(tiles_box as BoxContainer).vertical = not wide
	elif page == "lms":
		var room := Vector2(size.x * (0.5 if wide else 1.0) - 40 * _k, size.y * (0.62 if wide else 0.4))
		var side := minf(room.x / 4.6, room.y / 4.4)
		for tile in tiles: tile.custom_minimum_size = Vector2(side, side)
	elif page == "build":
		var room := Vector2(size.x * (0.5 if wide else 1.0) - 40 * _k, size.y * (0.66 if wide else 0.38))
		var side := minf(room.x / 4.6, room.y / 4.4)
		for spot in spot_buttons: spot_buttons[spot].custom_minimum_size = Vector2(side, side)
		for chip in tray_buttons:
			chip.custom_minimum_size = Vector2(0, 46 * _k)
			chip.add_theme_font_size_override("font_size", int(18 * _k))
			chip.add_theme_constant_override("icon_max_width", int(26 * _k))
		for button in detail.get_node("Tools").get_children():
			button.custom_minimum_size = Vector2(130, 44) * _k
			button.add_theme_font_size_override("font_size", int(18 * _k))
		detail.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_SHRINK_BEGIN
		detail.alignment = BoxContainer.ALIGNMENT_CENTER
		return
	else:
		# Sized to fit, no scrolling (owner's play notes, 2026-12-21): 4 across and 5 down
		# in portrait, above the detail; 5 across and 4 down in landscape, beside it.
		var cols := 5 if wide else 4
		(tiles_box as GridContainer).columns = cols
		var across := size.x * (0.55 if wide else 1.0) - 50 * _k
		var down := size.y * (0.7 if wide else 0.48)
		var w := across / cols - 6
		var h := minf(w * 0.95, down / ceili(float(tiles.size()) / cols) - 6)
		for tile in tiles: tile.custom_minimum_size = Vector2(minf(w, h / 0.8), h)
	if detail != null:
		detail.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_SHRINK_BEGIN
		detail.alignment = BoxContainer.ALIGNMENT_CENTER
		_show_detail()

func _draw() -> void:
	var l := palette()
	var full := Rect2(Vector2.ZERO, size)
	draw_rect(full, l.felt_dark)
	for light in _lights:
		var breathe := 0.75 + 0.25 * sin(_clock * 0.6 + light.phase)
		var r: float = light.radius * _k * (0.9 + 0.1 * breathe)
		var at: Vector2 = light.at * size
		draw_texture_rect(_glow, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(light.color, light.alpha * breathe))
	# Felt bands behind the heading and the footer, as the loading screen's.
	var top := (caption.get_global_rect().end.y - global_position.y + 8.0) if caption != null else 90.0
	draw_rect(Rect2(0, 0, size.x, top), Color(l.felt, 0.55))
	draw_line(Vector2(size.x * 0.2, top), Vector2(size.x * 0.8, top), Color(l.edge, 0.7), maxf(1.0, 2.0 * _k))
	if back_button != null:
		var foot := back_button.get_global_rect().position.y - global_position.y - 10.0
		draw_rect(Rect2(0, foot, size.x, size.y - foot), Color(l.felt, 0.4))

func _process(delta: float) -> void:
	if not reduced:
		_clock += delta
		for light in _lights:
			# Each drifts slowly and wraps past the edges, its disc out of sight first.
			light.at += light.vel * delta
			var m: float = light.radius * _k / maxf(1.0, minf(size.x, size.y))
			light.at.x = wrapf(light.at.x, -m, 1.0 + m)
			light.at.y = wrapf(light.at.y, -m, 1.0 + m)
	queue_redraw()

## A tile: a type (its rack, name, caption and medals so far) or a challenge (its
## number, its pattern on a small rack and its medal).
func _draw_tile(tile: Button) -> void:
	var l := palette()
	var entry: Dictionary = tile.get_meta("entry")
	var r := Rect2(Vector2.ZERO, tile.size)
	var k := _k
	if entry.has("kind"):
		var kind: String = entry.kind
		var wide := r.size.x > r.size.y * 1.6
		var glyph := Rect2(r.position + Vector2(14, 14) * k, Vector2(r.size.y - 28 * k, r.size.y - 28 * k) * (0.9 if wide else 0.0))
		var lit: Array = [10] if kind == "lms" else [1, 2, 3, 5]
		var text_x := 14.0 * k
		var text_w := r.size.x - 28.0 * k
		var name_y := r.size.y * 0.5
		if wide:
			if kind == "world": Dial.dial(tile, glyph, circuit.target)
			else: _draw_rack(tile, glyph, lit, false)
			text_x = glyph.end.x + 14 * k
			text_w = r.size.x - text_x - 14 * k
		else:
			glyph = Rect2(Vector2((r.size.x - r.size.y * 0.42) * 0.5, 12 * k), Vector2(r.size.y * 0.42, r.size.y * 0.36))
			if kind == "world": Dial.dial(tile, glyph, circuit.target)
			else: _draw_rack(tile, glyph, lit, false)
			name_y = glyph.end.y + 34 * k
		var name_size := int(28 * k)
		while name_size > 14 and FONT.get_string_size(TYPES[kind].name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > text_w: name_size -= 2
		var align := HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER
		if wide: name_y = r.size.y * UiTheme.pick(0.36, 0.28)
		tile.draw_string(FONT, Vector2(text_x, name_y), TYPES[kind].name, align, text_w, name_size, l.ink)
		var cap_size := UiTheme.drawn_px(int(16 * k))
		var cap_lines: int = UiTheme.pick(2, 3) # W21-4: larger words can take a third line
		tile.draw_multiline_string(FONT, Vector2(text_x, name_y + 8 * k + cap_size), TYPES[kind].caption, align, text_w, cap_size, cap_lines, Color(l.edge, 0.8))
		if UiTheme.large: # what follows moves down by the lines the caption takes past two
			name_y += maxf(0.0, FONT.get_multiline_string_size(TYPES[kind].caption, HORIZONTAL_ALIGNMENT_LEFT, text_w, cap_size, cap_lines).y - cap_size * 2.0)
		if kind == "world":
			var detail_text := "Best · %d Throws" % circuit.best if circuit.best else "Perfect game · 31"
			if circuit.trace and not circuit.finished(): detail_text = "Resume · " + circuit.label()
			tile.draw_string(FONT,Vector2(text_x,name_y + 12*k + cap_size*3),detail_text,align,text_w,cap_size,l.ink)
			return
		# Progress: a pip per challenge, in its medal's colour.
		var done := progress(kind)
		var pip := 7.0 * k
		var count: int = done.total
		var span := minf(text_w, count * pip * 2.6)
		var x0 := text_x + (0.0 if wide else (text_w - span) * 0.5)
		var y := name_y + 8 * k + cap_size * 2 + 26 * k
		var shades: Array = []
		for medal in ["gold", "silver", "bronze"]:
			for i in int(done[medal]): shades.append(MEDAL_INK[medal])
		for i in count:
			var at := Vector2(x0 + pip + i * span / count, y)
			if i < shades.size(): tile.draw_circle(at, pip, shades[i])
			else: tile.draw_arc(at, pip - 1, 0, TAU, 16, Color(l.edge, 0.4), maxf(1.0, 1.5 * k))
		var tally := "%d of %d solved" % [done.solved, count]
		tile.draw_string(FONT, Vector2(x0, y + pip + 20 * k), tally, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.drawn_px(int(15 * k)), Color(l.edge, 0.75))
		return
	# A challenge: its number top left, its medal top right, its pattern below.
	var locked: bool = entry.get("locked", false)
	var ink: Color = Color(l.ink, 0.45) if locked else l.ink
	var num_size := int(clampf(r.size.y * 0.2, 12, 26))
	tile.draw_string(FONT, Vector2(8 * k, 6 * k + num_size), String(entry.label), HORIZONTAL_ALIGNMENT_LEFT, -1, num_size, ink)
	var medal := String(_record(entry.get("puzzle", {})).get("medal", ""))
	if medal in MEDAL_INK:
		var c := Vector2(r.size.x - 12 * k, 13 * k)
		tile.draw_circle(c, 7 * k, MEDAL_INK[medal])
		tile.draw_circle(c, 3 * k, Color(l.felt_dark, 0.6))
	if locked:
		_draw_lock(tile, Vector2(r.size.x - 13 * k, 14 * k), 6.0 * k, Color(l.accent, 0.9))
	var name_h := 0.0
	if entry.has("name"):
		name_h = 16 * k
		var name_size := UiTheme.drawn_px(int(13 * k))
		var n: String = entry.name
		if UiTheme.large and n.contains(" ") and FONT.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > r.size.x - 8:
			# W21-4: two lines rather than smaller letters
			name_h += name_size
			tile.draw_string(FONT, Vector2(4, r.size.y - 7 * k - name_size), n.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8, name_size, ink)
			n = n.substr(n.find(" ") + 1)
		while name_size > 9 and FONT.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > r.size.x - 8: name_size -= 1
		tile.draw_string(FONT, Vector2(4, r.size.y - 7 * k), n, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8, name_size, ink)
	var top := 6 * k + num_size * 0.6
	var g := Rect2(Vector2(r.size.x * 0.16, top), Vector2(r.size.x * 0.68, r.size.y - top - name_h - 10 * k))
	_draw_rack(tile, g, entry.pattern, false, locked)

## Ten spots in the rack's triangle (7 to 10 at the back); the pattern's lit, the rest ghosted.
func _draw_rack(item: CanvasItem, area: Rect2, lit: Array, large: bool, dim: bool = false) -> void:
	var l := palette()
	var cell := minf(area.size.x / 4.0, area.size.y / 4.0 * 1.15)
	var radius := cell * (0.32 if large else 0.3)
	var height := cell * 3.0 / 1.15
	var origin := area.position + Vector2(area.size.x * 0.5, (area.size.y - height) * 0.5 + radius * 0.5)
	for row in RACK_ROWS.size():
		var spots: Array = RACK_ROWS[row]
		for i in spots.size():
			var spot: int = spots[i]
			var at := origin + Vector2((i - (spots.size() - 1) * 0.5) * cell, row * cell / 1.15)
			if spot in lit:
				var fill: Color = Color(l.ink, 0.5) if dim else l.ink
				item.draw_circle(at, radius, fill)
				item.draw_arc(at, radius * 0.62, 0, TAU, 20, Color(l.accent, 0.5 if dim else 1.0), maxf(1.0, radius * 0.22))
				if large:
					var digits := str(spot)
					var fs := int(radius * 1.0)
					var w := FONT.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					item.draw_string(FONT, at + Vector2(-w * 0.5, fs * 0.36), digits, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, l.felt_dark)
			else:
				item.draw_arc(at, radius * 0.85, 0, TAU, 20, Color(l.inner, 0.55), maxf(1.0, radius * 0.18))

func _draw_lock(item: CanvasItem, at: Vector2, s: float, color: Color) -> void:
	item.draw_rect(Rect2(at + Vector2(-s, -s * 0.1), Vector2(s * 2, s * 1.4)), color)
	item.draw_arc(at + Vector2(0, -s * 0.1), s * 0.62, PI, TAU, 12, color, maxf(1.0, s * 0.3))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		accept_event()

func _world_page() -> void:
	title.text = "Around The World"
	caption.text = "Fewest throws wins · A perfect game takes 31"
	tiles_box = null
	var dial := Dial.new()
	dial.name = "WorldDial"
	dial.game = circuit
	dial.dial_only = true
	dial.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(dial)
	var above := Control.new() # portrait: the space between the board and the rules
	above.name = "WorldAbove"
	body.add_child(above)
	detail = VBoxContainer.new()
	detail.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(detail)
	var below := Control.new() # portrait: the space between the rules and the buttons
	below.name = "WorldBelow"
	body.add_child(below)
	body.resized.connect(_balance_world, CONNECT_DEFERRED)
	_balance_world.call_deferred()
	var ink: Color = palette().ink
	detail.add_theme_constant_override("separation", 6)
	for rule in [["1–9","Leave that many standing"],["10","Strike"],["11–19","Leave 9 to 1, then spare in one roll"],["20","Strike"],["Bulls","Two strikes in a row"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		detail.add_child(row)
		_pill(row, rule[0], "", Color("ffd27e"), true)
		row.get_child(0).custom_minimum_size.x = 85
		var instruction := _label(row, "Instruction", 18, ink)
		instruction.text = rule[1]
		instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		instruction.size_flags_horizontal = SIZE_EXPAND_FILL
		instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if circuit.best: # owner, 2026-12-21: no "no roll cap" notice; the best alone
		_pill(detail, "Best", "%d Throws" % circuit.best, palette().ink, true) # owner, 2026-12-22: a pill
		detail.get_child(-1).size_flags_horizontal = SIZE_SHRINK_CENTER
	# The footer's action, beside Back, as on the other challenge pages.
	play_button = action_button
	play_button.name = "PlayWorld"
	play_button.text = "Play" # a closed board was restarted on the way in
	if not circuit.trace.is_empty(): play_button.text = "Resume" # equal halves with Back; the board shows the target
	play_button.grab_focus.call_deferred()

## Owner, 2026-12-21: "Equal the padding space above and below the instructions so
## they aren't too close to the buttons." In portrait the board takes what the rules
## leave, and the gap from the board's rim to the rules matches the gap from the
## rules to the footer's band. In landscape the board and the rules sit side by side.
func world_gaps() -> Vector2:
	var dial: Control = body.get_node_or_null("WorldDial")
	if dial == null or detail == null: return Vector2.ZERO
	var r := dial.get_global_rect()
	var rim := r.get_center().y + minf(r.size.x, r.size.y) * 0.49
	var rules := detail.get_global_rect()
	var band := back_button.get_global_rect().position.y - 10.0
	return Vector2(rules.position.y - rim, band - rules.end.y)

func _balance_world() -> void:
	var dial: Control = body.get_node_or_null("WorldDial")
	if dial == null or detail == null: return
	var above: Control = body.get_node("WorldAbove")
	var below: Control = body.get_node("WorldBelow")
	var wide := size.x > size.y
	above.visible = not wide
	below.visible = not wide
	if wide:
		dial.custom_minimum_size = Vector2.ZERO
		dial.size_flags_vertical = SIZE_EXPAND_FILL
		detail.size_flags_vertical = SIZE_EXPAND_FILL
		return
	detail.size_flags_vertical = SIZE_SHRINK_BEGIN
	dial.size_flags_vertical = SIZE_SHRINK_BEGIN
	below.size_flags_vertical = SIZE_EXPAND_FILL
	var sep := float(body.get_theme_constant("separation"))
	var column: VBoxContainer = body.get_parent()
	var to_band := float(column.get_theme_constant("separation")) - 10.0 # body's end to the band
	var room := body.size.y - detail.get_combined_minimum_size().y - 4.0 * sep
	var side := clampf(minf(body.size.x, room - 2.0 * 16.0 * _k), 60.0, body.size.x)
	dial.custom_minimum_size = Vector2(0, side)
	var slack := (side - minf(body.size.x, side) * 0.98) / 2.0 # inside the board's square
	# rim gap = slack + 2 sep + above; footer gap = sep + below + to_band
	above.custom_minimum_size.y = maxf(0.0, (room - side + to_band - slack) / 2.0)
	if is_inside_tree() and not get_tree().process_frame.is_connected(_settle_world):
		get_tree().process_frame.connect(_settle_world, CONNECT_ONE_SHOT)

## After the containers sort: split whatever the estimate missed between the gaps.
func _settle_world() -> void:
	var above: Control = body.get_node_or_null("WorldAbove")
	if above == null or not above.visible: return
	var gaps := world_gaps()
	if absf(gaps.y - gaps.x) > 1.0:
		above.custom_minimum_size.y = maxf(0.0, above.custom_minimum_size.y + (gaps.y - gaps.x) / 2.0)

