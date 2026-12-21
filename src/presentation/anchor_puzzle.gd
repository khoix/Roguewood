extends PanelContainer
## Leave One Standing uses Practice's lane, physical rack and frame resolver.
## W20-20: the puzzle comes from content/puzzles/puzzles.json (Puzzles); today's
## best is kept per puzzle beside the saves, and a solve's medal goes to the Career
## through `solved` (the lab plays on a throwaway Career).
## W20-23: Pattern Recognition's tries use it too: the goal is the pattern's name, the
## brass plate counts the frames left, and a small rack map in place of the bonuses
## shows the pattern spots (ringed), the pins standing, and a broken spot in red.
signal solved(puzzle_id: String, medal: String, score: int)
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Items = preload("res://src/presentation/item_assets.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ScorePanel = preload("res://src/presentation/score_panel.gd")
const Puzzles = preload("res://src/rules/puzzles.gd")
const DARK := Color(0.03, 0.05, 0.07, 0.7)
const PLATE_INK := Color("1c140a")
## W19-13e style check: the medal's plate colour (gold is the brass plate itself).
const MEDALS := {"Gold": Color("e7bc70"), "Silver": Color("c9ced6"), "Bronze": Color("c98d5c")}

var best := 0
var puzzle: Dictionary = {} # set before it enters the tree (Puzzles.find)
var hint_button: Button
var hint: Control
var _header: BoxContainer
var _bonuses: BoxContainer
var _status: Label # the status pill's left half: GOAL, SHORT or SOLVED
var _headline: Label # its right half: the goal, the points short or the medal
var _headline_pill: PanelContainer
var _record: Label # the number on today's best plate
var _hint_icon: TextureRect
var _target := Vector2.ZERO # the size present() last asked for
var _path := ""
var _date := ""
var standing: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10] # W20-23: the pins up now
var frames_left := 0 # W20-23: this try's frames still to play
var broken := 0 # W20-23: the pattern spot that fell (0: none)
var _plate_caption: Label
var _map: Control
var _map_row: BoxContainer # the rack map beside its words (stacked in a narrow column)

func _ready() -> void:
	name = "AnchorPuzzle"
	if puzzle.is_empty(): puzzle = Puzzles.find(Puzzles.FIRST)
	add_theme_stylebox_override("panel", UiTheme.frame("menu", 14, 12))
	# A wrapped hint first measures itself narrow and tall; once it has its width the
	# panel shrinks back to the size present() asked for instead of keeping that height.
	minimum_size_changed.connect(func():
		if _target != Vector2.ZERO: set_deferred("size", _target))
	var body := VBoxContainer.new()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(body)
	body.add_theme_constant_override("separation", 8)
	_header = BoxContainer.new()
	_header.alignment = BoxContainer.ALIGNMENT_CENTER
	_header.add_theme_constant_override("separation", 14)
	body.add_child(_header)
	_status_pill()
	_best_plate()
	_bonuses = BoxContainer.new()
	_bonuses.add_theme_constant_override("separation", 10)
	body.add_child(_bonuses)
	if is_pattern():
		_pattern_map()
	else:
		_bonus("pin.anchor", "Anchor Pin · %d" % spot(), "+3 Mult if standing")
		_bonus("charm.lone_survivor", "Lone Survivor", "×3 Mult for 1 left")
	_hint()
	body.add_child(hint)
	hint_button = Button.new()
	hint_button.text = "Show Hint"
	hint_button.custom_minimum_size.y = 50
	hint_button.pressed.connect(func():
		hint.visible = not hint.visible
		_bonuses.visible = not hint.visible
		hint_button.text = "Show Bonuses" if hint.visible else "Show Hint")
	hint_button.hide()
	body.add_child(hint_button)

## GOAL | 1000, SHORT | 400 or SOLVED | SILVER, joined like the slip's frame pill.
func _status_pill() -> void:
	var joined := HBoxContainer.new()
	joined.name = "PuzzleStatus"
	joined.alignment = BoxContainer.ALIGNMENT_CENTER
	joined.add_theme_constant_override("separation", 0)
	_header.add_child(joined)
	var plaque := ScorePanel._title_pill("StatusPlaque", DARK, true)
	_status = _text("GOAL", 20, UiTheme.BRASS)
	plaque.add_child(_status)
	joined.add_child(plaque)
	_headline_pill = ScorePanel._title_pill("StatusPill", UiTheme.IVORY, false)
	_headline = _text("", 20, PLATE_INK)
	_headline.name = "StatusValue"
	_headline_pill.add_child(_headline)
	joined.add_child(_headline_pill)

## Today's best on the brass plate, its caption beside the number.
func _best_plate() -> void:
	var plate := PanelContainer.new()
	plate.name = "BestPlate"
	plate.size_flags_horizontal = SIZE_SHRINK_CENTER
	plate.size_flags_vertical = SIZE_SHRINK_CENTER
	plate.add_theme_stylebox_override("panel", ScorePanel.plate_style())
	_header.add_child(plate)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	plate.add_child(line)
	var caption := _text("FRAMES LEFT" if is_pattern() else "BEST TODAY", 14, Color(PLATE_INK, 0.75))
	caption.size_flags_vertical = SIZE_SHRINK_CENTER # owner's play notes, 2026-12-21: centred beside the number
	line.add_child(caption)
	_plate_caption = caption
	_record = _text("0", 24, PLATE_INK)
	_record.name = "BestValue"
	line.add_child(_record)

## The hint sits in the log's inset beside the Anchor's art, in place of the bonuses.
func _hint() -> void:
	var inset := PanelContainer.new()
	inset.name = "PuzzleHint"
	inset.add_theme_stylebox_override("panel", ScorePanel.inset_style(10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	inset.add_child(row)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(44, 66)
	icon.texture = Items.small_icon("pin.wood" if is_pattern() else "pin.anchor")
	row.add_child(icon)
	_hint_icon = icon
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 2)
	row.add_child(lines)
	for text in puzzle.get("hint", []):
		var line := _line(lines, text, UiTheme.IVORY, 19)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inset.hide()
	hint = inset

func _set_status(word: String, value: String, fill: Color) -> void:
	_status.text = word
	_headline.text = value
	(_headline_pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = fill

func _text(value: String, pixels: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", ink)
	return label

func _line(parent: Container, value: String, color: Color, pixels: int) -> Label:
	var label := Label.new()
	label.text = value
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", pixels)
	parent.add_child(label)
	return label

func _bonus(id: String, title: String, rule: String) -> void:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", UiTheme.frame("hud", 8, 8))
	_bonuses.add_child(tile)
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	tile.add_child(row)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(66, 66)
	icon.texture = Items.small_icon(id)
	row.add_child(icon)
	_line(row, title, UiTheme.BRASS, 20)
	_line(row, rule, UiTheme.IVORY, 18)

## W20-23: the rack map in place of the bonuses: the pattern spots ringed in brass,
## the pins standing in ivory, the fallen as faint outlines, a broken spot in red.
func _pattern_map() -> void:
	var tile := PanelContainer.new()
	tile.name = "PatternMap"
	tile.size_flags_horizontal = SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", UiTheme.frame("hud", 8, 8))
	_bonuses.add_child(tile)
	_map_row = BoxContainer.new()
	_map_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_map_row.add_theme_constant_override("separation", 10)
	tile.add_child(_map_row)
	_map = Control.new()
	_map.name = "Rack"
	_map.custom_minimum_size = Vector2(120, 84)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	_map_row.add_child(_map)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	_map_row.add_child(words)
	_line(words, String(puzzle.get("name", "")), UiTheme.BRASS, 20)
	var rule := _line(words, "Leave only the ringed pins", UiTheme.IVORY, 18)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

const MAP_ROWS := [[7, 8, 9, 10], [4, 5, 6], [2, 3], [1]]
func _draw_map() -> void:
	var r := Rect2(Vector2.ZERO, _map.size)
	var cell := minf(r.size.x / 4.4, r.size.y / 3.6)
	var radius := cell * 0.3
	var pattern: Array = puzzle.get("pattern", []).map(func(s): return int(s))
	var up := standing.map(func(s): return int(s))
	for row in MAP_ROWS.size():
		var spots: Array = MAP_ROWS[row]
		for i in spots.size():
			var spot_n: int = spots[i]
			var at := Vector2(r.size.x * 0.5 + (i - (spots.size() - 1) * 0.5) * cell, cell * 0.55 + row * cell * 0.85)
			var is_up := spot_n in up
			if spot_n == broken:
				_map.draw_circle(at, radius, ScorePanel.MULT_INK)
			elif is_up:
				_map.draw_circle(at, radius, UiTheme.IVORY)
			else:
				_map.draw_arc(at, radius * 0.8, 0, TAU, 18, Color(UiTheme.IVORY, 0.3), 1.5)
			if spot_n in pattern:
				_map.draw_arc(at, radius + 3.0, 0, TAU, 24, UiTheme.BRASS, 2.5)

func is_pattern() -> bool:
	return Puzzles.is_pattern(puzzle)

## W20-23: the pins standing now and the frames still to play, for the map and plate.
func track(up: Array, left: int) -> void:
	standing = up.duplicate()
	frames_left = left
	if _map != null: _map.queue_redraw()

## The spot the Anchor guards (Last Man Standing's single pattern pin).
func spot() -> int:
	return int(puzzle.get("pattern", [10])[0])

func goal() -> int:
	return Puzzles.goal(puzzle)

func load_record(path: String) -> void:
	_path = path
	_date = Time.get_date_string_from_system()
	best = Puzzles.best_today(_path, String(puzzle.get("id", Puzzles.FIRST)))

## A try's banked score and what it left standing: the status, today's best, and
## (when solved) the medal. It solves when exactly the pattern stands and the score
## reaches bronze.
func finish(score: int, standing_now: Array, frames_used: int = 1) -> void:
	if is_pattern():
		_finish_pattern(standing_now, frames_used)
		return
	_today()
	var left := standing_now.map(func(s): return int(s))
	left.sort()
	var medal := Puzzles.medal(puzzle, score) if left == puzzle.get("pattern", []).map(func(s): return int(s)) else ""
	if medal.is_empty():
		_set_status("SHORT", ScoreLog._n(goal() - score), ScorePanel.MULT_INK)
		hint_button.visible = not puzzle.get("hint", []).is_empty()
	else:
		var shown := medal.capitalize()
		_set_status("SOLVED", shown.to_upper(), MEDALS[shown])
		hint_button.hide()
		hint_button.text = "Show Hint"
		hint.hide()
		_bonuses.show()
		solved.emit(String(puzzle.get("id", "")), medal, score)
	if score > best:
		best = score
		if not Puzzles.store_best(_path, String(puzzle.get("id", Puzzles.FIRST)), best):
			push_warning("Could not store today's puzzle score")

## W20-23: SOLVED | GOLD (by the frames used), BROKEN | SPOT 5, or OUT | NO FRAMES.
func _finish_pattern(standing_now: Array, frames_used: int) -> void:
	track(standing_now, maxi(0, int(puzzle.get("frames", 0)) - frames_used))
	var verdict := Puzzles.verdict(puzzle, standing_now)
	broken = Puzzles.broken_spot(puzzle, standing_now) if verdict == "broken" else 0
	var medal := Puzzles.pattern_medal(puzzle, frames_used) if verdict == "solved" else ""
	if medal.is_empty():
		if broken > 0: _set_status("BROKEN", "SPOT %d" % broken, ScorePanel.MULT_INK)
		else: _set_status("OUT", "NO FRAMES LEFT", ScorePanel.MULT_INK)
		hint_button.visible = not puzzle.get("hint", []).is_empty()
	else:
		var shown := medal.capitalize()
		_set_status("SOLVED", shown.to_upper(), MEDALS[shown])
		hint_button.hide()
		hint_button.text = "Show Hint"
		hint.hide()
		_bonuses.show()
		solved.emit(String(puzzle.get("id", "")), medal, frames_left)
	_record.text = str(frames_left)
	if _map != null: _map.queue_redraw()

func _today() -> void:
	var today := Time.get_date_string_from_system()
	if today != _date:
		_date = today
		best = 0

func present(rect: Rect2, state: String) -> void:
	visible = state in ["aim", "frame_done"]
	if not visible: return
	if is_pattern():
		if state == "aim":
			broken = 0
			_set_status("GOAL", String(puzzle.get("name", "")).to_upper(), UiTheme.IVORY)
			_record.text = str(frames_left)
	else:
		_today()
		if state == "aim":
			_set_status("GOAL", "%s IN ONE FRAME" % ScoreLog._n(goal()), UiTheme.IVORY)
		_record.text = ScoreLog._n(best)
	var stack := rect.size.x < 448.0
	_header.vertical = stack
	_bonuses.vertical = stack
	_hint_icon.visible = not stack # the side column keeps its width for the words
	if _map_row != null: _map_row.vertical = stack
	_target = Vector2(rect.size.x, minf(rect.size.y, 428.0 if stack else 300.0))
	size = _target
	position = rect.position
