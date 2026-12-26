extends Control
## The Clubhouse (E16, design §16): the home screen between attempts. Five tabs:
## - Lanes: the League Board ("board" in code), with the shell's League, kit, Continue
##   and Enter controls (handed in by the shell), each League's record and titles, and
##   the latest unlocks;
## - Top 10: the shared boards, or this device's where there are none, and run codes
##   (top_ten.gd, handed in by the shell);
## - Binder: every collectible as Locked, Available, Discovered or Mastered, with
##   what unlocks it and its history (inspect a card for detail);
## - Trophies: League titles, mastery ribbons, rival plaques and club decorations;
## - Goals: every mastery objective as a card with its ribbon, progress and rewards
##   (goals_page.gd); follow up to three.
## It only reads the Career (ClubhouseModel), except for tracked goals and the trophy
## case's install, which it changes and announces with career_changed so the shell saves them. Art comes by
## asset ID through ClubhouseArt. E16-ART supplies final identities. No new currency.
signal career_changed
signal settled ## a page is open, or its trophy case is up: nothing plays
const Model = preload("res://src/clubhouse/clubhouse_model.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Art = preload("res://src/clubhouse/clubhouse_art.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const Career = preload("res://src/persistence/career_profile.gd")
const ItemAssets = preload("res://src/presentation/item_assets.gd")
const Scores = preload("res://src/platform/score_service.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const RulesText = preload("res://src/presentation/rules_text.gd")
const RivalLines = preload("res://src/presentation/rival_lines.gd")
const GoalsPage = preload("res://src/clubhouse/goals_page.gd")
const TABS := ["board", "scores", "binder", "trophies", "goals"]
const TAB_NAMES := {"board": "Lanes", "scores": "Top 10", "binder": "Binder", "trophies": "Trophies", "goals": "Goals"}
const FONT_SIZE := 22 # readable at phone size on the 720-wide portrait canvas
## UI-91 (owner, 2026-12-07: "scale up text size in the binder and trophy case by
## 1.25x", then "I meant scale size of the preview text, not the cards"): the text of
## the preview card the Binder and the trophy case open.
const TEXT_SCALE := 1.25
## Below this width (a phone held upright lays out 540 wide) the pages use their
## narrow layouts: five tabs on one row, stat tiles, trophy rows.
const NARROW := 700.0
const STATE_ORDER := ["locked", "available", "discovered", "mastered"]

var career: Dictionary = {}
var graph: Dictionary = {}
var league_sets: Array = [] # the content sets the League Board offers; empty lists every League
var current_tab := "board"
var category := ""
var selected_item := ""
var tabs := TABS.filter(func(tab): return tab != "scores" or Scores.available())
var tab_buttons: Dictionary = {}
var pages: Dictionary = {}
var records_label: Label
var scores_page: Control # the shell's Top 10 (adopt_scores)
var board_panel: Control # the shell's League panel (adopt_board)
const BOARD_MAX := 720.0
var latest_label: Label
var binder_counts: Label # the full sentence (read by tools and tests); the tiles show it
var binder_stats: HBoxContainer
var _narrow := false
var _fit_width := 0.0
var binder_filters: HBoxContainer
var binder_tabs: ScrollContainer
var binder_preview: Control
var preview_panel: PanelContainer
var preview_close: Button
var _press_scroll := 0
const SCROLL_SLOP := 12
var binder_grid: HFlowContainer
var binder_detail: Label
const GRID_PAD := 4
var binder_art: CenterContainer
var binder_sheet: VBoxContainer # UI-88: the styled preview
var preview_body: BoxContainer
var preview_scroll: ScrollContainer
var trophy_grid: VBoxContainer # UI-89: the case's shelves
var trophy_crown: Control
var goals_list: GoalsPage
const LOGO_PATH := "res://assets/brand/logo.png"
const FOOTER_TEXT := "Roguewood 2026 | khoix"
var logo: TextureRect
## BETA-1: the build's label at the logo's bottom right (the GitHub preview's "Beta"), or null.
var beta: Label
var league_cards: VBoxContainer
var unlock_list: VBoxContainer
## Owner, 2026-12-06: the room takes the highlighted League's colour, easing to it.
const ROOM := Color("101d25")
const ROOM_EASE := 5.0 # per second; about half a second to settle
var grade: ColorRect
var keep_cards: Control # the League carousel: its cards keep their own colours
var room_color := ROOM
var _room_target := ROOM

func _init() -> void:
	name = "Clubhouse"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var theme_override := Theme.new()
	theme_override.default_font_size = FONT_SIZE
	theme_override.set_color("font_color", "Label", Color("f4e9cf"))
	theme = theme_override
	var background := ColorRect.new()
	background.name = "ClubhouseBackdrop"
	background.color = Color("101d25")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	grade = ColorRect.new()
	grade.name = "LeagueGrade"
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.material = ShaderMaterial.new()
	grade.material.shader = preload("res://src/clubhouse/league_grade.gdshader")
	grade.hide()
	add_child(grade) # over the pages, under the Binder's preview
	set_process(false)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	# UI-9 (owner's play notes, 2026-11-15): the game's logo heads the Clubhouse, in
	# place of the club sign and "THE CLUBHOUSE".
	var masthead := CenterContainer.new()
	masthead.name = "Masthead"
	column.add_child(masthead)
	if ResourceLoader.exists(LOGO_PATH):
		logo = TextureRect.new()
		logo.name = "ClubhouseLogo"
		logo.texture = load(LOGO_PATH)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo.custom_minimum_size = Vector2(240, 80)
		masthead.add_child(logo)
		beta = preload("res://src/presentation/beta_badge.gd").attach(logo) # BETA-1
	else:
		var wordmark := Label.new()
		wordmark.name = "ClubhouseWordmark"
		wordmark.text = "ROGUEWOOD"
		wordmark.add_theme_font_size_override("font_size", 40)
		masthead.add_child(wordmark)
	# One row of five equal tabs in both orientations: a segmented strip, so they read as places to go, not as the board's tiles.
	var track := PanelContainer.new()
	track.name = "ClubhouseTabTrack"
	var track_style := Art.panel_style(Color("0b1519"), Color("2f474f"), 1)
	track_style.set_corner_radius_all(10)
	track_style.set_content_margin_all(4)
	track.add_theme_stylebox_override("panel", track_style)
	column.add_child(track)
	var bar := HBoxContainer.new()
	bar.name = "ClubhouseTabs"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 4)
	track.add_child(bar)
	for tab in tabs:
		var button := Button.new()
		button.name = "Tab" + tab.capitalize()
		button.text = TAB_NAMES[tab]
		button.toggle_mode = true
		segment_style(button)
		button.custom_minimum_size = Vector2(0, 52)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func(): show_tab(tab))
		bar.add_child(button)
		tab_buttons[tab] = button
	for tab in tabs:
		var scroll := ScrollContainer.new()
		scroll.name = "Page" + tab.capitalize()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER # UI-9: a finger scrolls; no bar
		column.add_child(scroll)
		var body := VBoxContainer.new()
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation", 16)
		scroll.add_child(body)
		pages[tab] = body
	_build_board()
	_build_binder()
	_build_trophies()
	_build_goals()
	resized.connect(_fit)
	_fit()
	show_tab("board")

## The room colour the Clubhouse eases to; the House's own hides the grade.
func set_room(color: Color, instant: bool = false) -> void:
	_room_target = color
	if instant: _apply_room(color)
	set_process(grade.visible or not room_color.is_equal_approx(color))

func _process(delta: float) -> void:
	if not room_color.is_equal_approx(_room_target):
		var next := room_color.lerp(_room_target, 1.0 - exp(-ROOM_EASE * delta))
		_apply_room(_room_target if _distance(next, _room_target) < 0.002 else next)
	if _binder_waiting(): _feed_cards()
	if not _art_queue.is_empty(): _feed_art()
	if grade.visible: _keep_cards() # the cards move with a turn and a scroll
	else: set_process(not room_color.is_equal_approx(_room_target) or not _art_queue.is_empty() or _binder_waiting())

func _apply_room(color: Color) -> void:
	room_color = color
	var gain := Vector3(color.r / ROOM.r, color.g / ROOM.g, color.b / ROOM.b)
	grade.visible = _distance(color, ROOM) > 0.002
	(grade.material as ShaderMaterial).set_shader_parameter("gain", gain)

## Where the League cards are, in the grade's pixels, so the grade leaves them be.
func _keep_cards() -> void:
	var material := grade.material as ShaderMaterial
	var origin := grade.get_global_rect().position
	var rects: Array = []
	var radii: Array = []
	var clip := Rect2()
	if keep_cards != null and keep_cards.is_visible_in_tree():
		clip = keep_cards.get_global_rect()
		var parent := keep_cards.get_parent()
		while parent != null and parent != self:
			if parent is Control and (parent as Control).clip_contents: clip = clip.intersection((parent as Control).get_global_rect())
			parent = parent.get_parent()
		for card in keep_cards.visible_cards():
			var r: Rect2 = card.rect
			rects.append(Vector4(r.position.x - origin.x, r.position.y - origin.y, r.end.x - origin.x, r.end.y - origin.y))
			radii.append(card.radius)
	while rects.size() < 4:
		rects.append(Vector4.ZERO)
		radii.append(0.0)
	material.set_shader_parameter("size", grade.size)
	material.set_shader_parameter("clip", Vector4(clip.position.x - origin.x, clip.position.y - origin.y, clip.end.x - origin.x, clip.end.y - origin.y))
	material.set_shader_parameter("cards", PackedVector4Array(rects.slice(0, 4)))
	material.set_shader_parameter("radii", PackedFloat32Array(radii.slice(0, 4)))

static func _distance(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)

## Narrow (phone) or wide: the tab words, then the visible page is laid out again.
func _fit() -> void:
	_fit_board()
	var narrow := size.x > 0.0 and size.x < NARROW
	if logo != null:
		# A short screen (a phone on its side) keeps the logo small, so the play card fits.
		logo.custom_minimum_size = Vector2(216, 72) if narrow else (Vector2(180, 60) if size.y < 800.0 else Vector2(270, 90))
	for tab in tabs:
		tab_buttons[tab].text = TAB_NAMES[tab]
		tab_buttons[tab].add_theme_font_size_override("font_size", 20 if narrow else FONT_SIZE)
	# A phone's pages size their cards and rows from the width.
	if narrow != _narrow or (narrow and not is_equal_approx(size.x, _fit_width)):
		_narrow = narrow
		_fit_width = size.x
		refresh()
	if binder_preview != null and binder_preview.visible: _place_preview() # UI-88: a turned phone re-lays the preview

## A number over its caption: the Career and binder summaries read at a glance.
static func stat_tile(value: String, caption: String, scale: float = 1.0) -> Control:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := Art.panel_style(Color("182b32"), Color("4d5f61"))
	style.set_content_margin_all(6)
	tile.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	tile.add_child(box)
	for row in [[value, 26, Color("f0d99b")], [caption, 16, Color("c9d3cf")]]:
		var label := Label.new()
		label.text = row[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", roundi(row[1] * scale))
		label.add_theme_color_override("font_color", row[2])
		box.add_child(label)
	return tile

## UI-9 (owner's play notes, 2026-11-15): the board's parts each get their own look,
## so a control never reads as a stat. The Career is a scoreboard (one panel, its
## columns divided by rules); the tabs are a segmented strip; a choice is an inset
## field under its caption; the action is a brass button.
static func score_column(value: String, caption: String, first: bool) -> Control:
	var column := PanelContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = Color("3a5158")
	style.border_width_left = 0 if first else 1
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	column.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	column.add_child(box)
	for row in [[value, 28, Color("f0d99b")], [caption.to_upper(), 13, Color("9aa8a6")]]:
		var label := Label.new()
		label.text = row[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", row[1])
		label.add_theme_color_override("font_color", row[2])
		box.add_child(label)
	return column

## The scoreboard's frame: a dark plate with a brass rule along its top.
static func scoreboard_style() -> StyleBoxFlat:
	var style := Art.panel_style(Color("0e1a1f"), Color("2f474f"), 1)
	style.border_color = Color("2f474f")
	style.border_width_top = 3
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	return style

## A section's caption: small capitals in brass over a thin rule.
static func caption(text: String, node_name: String = "Caption") -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text.to_upper()
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("d8b873"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

## A segment of the tab strip: quiet until chosen, then a lit plate with brass words.
static func segment_style(button: Button) -> void:
	var idle := StyleBoxFlat.new()
	idle.bg_color = Color(0, 0, 0, 0)
	idle.set_corner_radius_all(8)
	idle.set_content_margin_all(8)
	var hover := idle.duplicate()
	hover.bg_color = Color("16262d")
	var chosen := idle.duplicate()
	chosen.bg_color = Color("244047")
	chosen.border_color = Color("d8b873")
	chosen.border_width_bottom = 3
	var focus := idle.duplicate()
	focus.draw_center = false
	focus.border_color = Color("fff1c9")
	focus.set_border_width_all(2)
	for key in ["normal", "disabled"]: button.add_theme_stylebox_override(key, idle)
	button.add_theme_stylebox_override("hover", hover)
	for key in ["pressed", "hover_pressed"]: button.add_theme_stylebox_override(key, chosen)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", Color("9aa8a6"))
	button.add_theme_color_override("font_hover_color", Color("e6dcc4"))
	for key in ["font_pressed_color", "font_hover_pressed_color"]: button.add_theme_color_override(key, Color("f0d99b"))

## W19-13h (owner, 2026-12-17: "Color theme should be significantly different,
## also. Including a start button color change."): Puzzle Challenge's action, crimson
## with ivory words, in place of the brass.
const TOUR_ACTION := {"fill": Color("79dfca"), "lip": Color("237667"), "hover": Color("9df2d9"), "pressed": Color("57baa8"), "ink": Color("09212a")}
const PUZZLE_ACTION := {"fill": Color("c23a45"), "lip": Color("6e1820"), "hover": Color("d44e58"), "pressed": Color("a52f39"), "ink": Color("fff4e6")}

## The board's action: a brass plate with dark words and a pressed lip (or, given
## `palette`, the same plate in its colours: fill, lip, hover, pressed, ink).
static func primary_style(button: Button, font_size := 26, palette: Dictionary = {}) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = palette.get("fill", Color("d8b873"))
	normal.border_color = palette.get("lip", Color("8a6a32"))
	normal.border_width_bottom = 5
	normal.border_width_top = 1
	normal.border_width_left = 1
	normal.border_width_right = 1
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(12)
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 3)
	var hover := normal.duplicate()
	hover.bg_color = palette.get("hover", Color("e7c985"))
	var pressed := normal.duplicate()
	pressed.bg_color = palette.get("pressed", Color("c3a15e"))
	pressed.border_width_bottom = 2
	pressed.content_margin_top = 15
	var disabled := normal.duplicate()
	disabled.bg_color = Color("4d4a3f")
	disabled.border_color = Color("33312a")
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("fff1c9")
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(12)
	focus.set_expand_margin_all(4)
	for pair in [["normal", normal], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed], ["disabled", disabled], ["focus", focus]]:
		button.add_theme_stylebox_override(pair[0], pair[1])
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, palette.get("ink", Color("1c140a")))
	button.add_theme_color_override("font_disabled_color", Color("9a968a"))
	button.add_theme_font_size_override("font_size", font_size)

## A second action beside the brass one: brass words on a brass outline.
static func secondary_style(button: Button, font_size := 22) -> void:
	# UI-77 (owner, 2026-12-05: "Make the continue and new run button the same
	# height"): the same lip and shadow as the brass plate, so a pair reads level.
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("0e1a1f")
	normal.border_color = Color("d8b873")
	normal.set_border_width_all(2)
	normal.border_width_bottom = 5
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(10)
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 3)
	var hover := normal.duplicate()
	hover.bg_color = Color("1d3036")
	var pressed := hover.duplicate()
	pressed.border_width_bottom = 2
	pressed.content_margin_top = 13
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("fff1c9")
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(12)
	focus.set_expand_margin_all(4)
	for pair in [["normal", normal], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed], ["disabled", normal], ["focus", focus]]:
		button.add_theme_stylebox_override(pair[0], pair[1])
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, Color("f0d99b"))
	button.add_theme_font_size_override("font_size", font_size)

## A choice (the League, the kit): an inset field with a brass edge on its left.
static func selector_style(option: OptionButton) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("0a1418")
	normal.border_color = Color("3a5158")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 20
	normal.content_margin_right = 12
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var hover := normal.duplicate()
	hover.bg_color = Color("12232a")
	var focus := normal.duplicate()
	focus.draw_center = false
	focus.border_color = Color("fff1c9")
	focus.set_border_width_all(2)
	for pair in [["normal", normal], ["hover", hover], ["pressed", hover], ["hover_pressed", hover], ["disabled", normal], ["focus", focus]]:
		option.add_theme_stylebox_override(pair[0], pair[1])
	if option.get_node_or_null("BrassEdge") == null:
		var edge := ColorRect.new()
		edge.name = "BrassEdge"
		edge.color = Color("d8b873")
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edge.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		edge.offset_left = 0
		edge.offset_right = 6
		edge.offset_top = 0
		edge.offset_bottom = 0
		option.add_child(edge)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		option.add_theme_color_override(key, Color("f4e9cf"))
	option.add_theme_font_size_override("font_size", 22)
	option.custom_minimum_size.y = 56

## UI-9: a finger that lands on a row, a picture or a button and drags scrolls the
## page (UI-8 did this for the Binder's cards). Buttons still take a tap.
static func drag_through(node: Node) -> void:
	for child in node.get_children():
		if child is Control and (child is BaseButton or child is Range or child.mouse_filter == Control.MOUSE_FILTER_STOP):
			child.mouse_filter = Control.MOUSE_FILTER_PASS
		drag_through(child)

## A goal's progress: a bar with its count.
static func progress_row(progress: int, threshold: int, note: String = "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.max_value = maxi(threshold, 1)
	bar.value = clampi(progress, 0, threshold)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(120, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var back := Art.panel_style(Color("0c151a"), Color("4d5f61"))
	back.set_content_margin_all(0)
	bar.add_theme_stylebox_override("background", back)
	var fill := Art.panel_style(Color("d8b873"), Color("d8b873"))
	fill.set_content_margin_all(0)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	var count := Label.new()
	count.name = "Count"
	count.text = "%d/%d%s" % [mini(progress, threshold), threshold, "" if note.is_empty() else " · " + note]
	count.add_theme_font_size_override("font_size", 18)
	row.add_child(count)
	return row

func _label(parent: Node, node_name: String, size: int = FONT_SIZE) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(240, 0)
	if size != FONT_SIZE:
		label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label

func _heading(parent: Node, text: String) -> void:
	var label := _label(parent, "Heading", 30)
	label.text = text

## The shell's League controls go at the top of the board.
func adopt_board(panel: Control) -> void:
	var holder: CenterContainer = pages.board.get_node("BoardHolder")
	holder.add_child(panel)
	board_panel = panel
	_fit_board()

## The shell's Top 10 (top_ten.gd, `in_club`) fills its page, which asks for its board
## each time the tab is opened.
func adopt_scores(sheet: Control) -> void:
	scores_page = sheet
	pages.scores.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.scores.add_child(sheet)

## UI-8 (owner's play notes, 2026-11-15): the board's column is the page's width
## (at most BOARD_MAX), whatever League is chosen; before, it shrank to its widest
## line, so choosing Neon (one short kit name) narrowed the whole page.
func _fit_board() -> void:
	if board_panel == null or size.x <= 0.0: return
	board_panel.custom_minimum_size.x = minf(size.x - 32.0, BOARD_MAX)
	for child in board_panel.get_children():
		if child is OptionButton:
			child.clip_text = true # a long kit or League name is cut, never widens the column

func _build_board() -> void:
	var holder := CenterContainer.new()
	holder.name = "BoardHolder"
	pages.board.add_child(holder)
	var notes := VBoxContainer.new()
	notes.name = "BoardNotes"
	notes.add_theme_constant_override("separation", 10)
	pages.board.add_child(notes)
	# UI-9: each League's record is a card (its trophy, its name, four figures), and
	# each unlock a row (the item's picture, its name, how it was won). The full
	# sentences stay in records_label and latest_label for tools and tests, hidden.
	notes.add_child(caption("League records", "RecordsCaption"))
	league_cards = VBoxContainer.new()
	league_cards.name = "LeagueCards"
	league_cards.add_theme_constant_override("separation", 8)
	notes.add_child(league_cards)
	records_label = _label(notes, "LeagueRecords")
	records_label.hide()
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	notes.add_child(gap)
	notes.add_child(caption("Latest unlocks", "UnlocksCaption"))
	unlock_list = VBoxContainer.new()
	unlock_list.name = "UnlockList"
	unlock_list.add_theme_constant_override("separation", 8)
	notes.add_child(unlock_list)
	latest_label = _label(notes, "LatestUnlocks")
	latest_label.hide()
	pages.board.add_child(_footer())

## UI-10 (owner's play notes, 2026-11-15): a small footer at the bottom of the
## board, like a trademark line: a short brass rule, then "Roguewood 2026 | khoix".
func _footer() -> Control:
	var footer := VBoxContainer.new()
	footer.name = "BoardFooter"
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 6)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var space := Control.new()
	space.custom_minimum_size.y = 18
	footer.add_child(space)
	var rule := HBoxContainer.new()
	rule.name = "FooterRule"
	rule.alignment = BoxContainer.ALIGNMENT_CENTER
	rule.add_theme_constant_override("separation", 8)
	for part in ["line", "mark", "line"]:
		if part == "mark":
			var mark := Label.new()
			mark.text = "◆"
			mark.add_theme_font_size_override("font_size", 10)
			mark.add_theme_color_override("font_color", Color("8a6a32"))
			rule.add_child(mark)
		else:
			var line := ColorRect.new()
			line.color = Color("4a3c24")
			line.custom_minimum_size = Vector2(56, 1)
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rule.add_child(line)
	footer.add_child(rule)
	var credit := Label.new()
	credit.name = "FooterCredit"
	credit.text = FOOTER_TEXT
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_font_size_override("font_size", 13)
	credit.add_theme_color_override("font_color", Color("6f7c7b"))
	footer.add_child(credit)
	var bottom := Control.new()
	bottom.custom_minimum_size.y = 4
	footer.add_child(bottom)
	return footer

func _build_binder() -> void:
	binder_counts = _label(pages.binder, "BinderCounts")
	binder_counts.hide()
	binder_stats = HBoxContainer.new()
	binder_stats.name = "BinderStats"
	binder_stats.add_theme_constant_override("separation", 8)
	pages.binder.add_child(binder_stats)
	# UI-8 (owner's play notes, 2026-11-15): the categories are tabs, in one strip
	# under the Clubhouse tabs that stays in place while the grid scrolls and slides
	# sideways when it is wider than the screen.
	binder_tabs = ScrollContainer.new()
	binder_tabs.name = "BinderTabs"
	binder_tabs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	binder_tabs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	binder_tabs.custom_minimum_size.y = 52
	var column: Node = pages.binder.get_parent().get_parent()
	column.add_child(binder_tabs)
	column.move_child(binder_tabs, pages.binder.get_parent().get_index())
	binder_filters = HBoxContainer.new()
	binder_filters.name = "BinderFilters"
	binder_filters.add_theme_constant_override("separation", 2)
	# Owner (2026-11-17): centred when the strip fits the screen (landscape, wide
	# windows); it still slides sideways when it does not.
	binder_filters.alignment = BoxContainer.ALIGNMENT_CENTER
	binder_filters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	binder_tabs.add_child(binder_filters)
	# Margins keep a card's focus ring inside the page's clip; the rows leave room
	# for the state tab above a card (DISCOVERED, MASTERED).
	var grid_margin := MarginContainer.new()
	grid_margin.name = "BinderGridMargin"
	for side in ["left", "right", "bottom"]:
		grid_margin.add_theme_constant_override("margin_" + side, GRID_PAD)
	grid_margin.add_theme_constant_override("margin_top", 16)
	pages.binder.add_child(grid_margin)
	binder_grid = HFlowContainer.new()
	binder_grid.name = "BinderGrid"
	binder_grid.add_theme_constant_override("h_separation", 8)
	binder_grid.add_theme_constant_override("v_separation", 30)
	# Owner (2026-11-17): the cards centred on the page; a short last row lines up
	# under the first column rather than floating in the middle.
	binder_grid.alignment = FlowContainer.ALIGNMENT_CENTER
	binder_grid.last_wrap_alignment = FlowContainer.LAST_WRAP_ALIGNMENT_BEGIN
	grid_margin.add_child(binder_grid)
	_build_preview()

## UI-8: a tapped card opens over the page: its picture, its Career state and
## history, and Close. A tap outside the panel, Close or Escape closes it.
func _build_preview() -> void:
	binder_preview = Control.new()
	binder_preview.name = "BinderPreview"
	binder_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	binder_preview.mouse_filter = Control.MOUSE_FILTER_STOP
	binder_preview.hide()
	add_child(binder_preview)
	var shade := ColorRect.new()
	shade.color = UiTheme.SCRIM # UI-35: one scrim behind every overlay
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed: close_preview())
	binder_preview.add_child(shade)
	var center := CenterContainer.new()
	center.name = "PreviewCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	binder_preview.add_child(center)
	# UI-88: a sheet measured before its width is known is briefly very tall, and a
	# Control grown past its anchors never shrinks back; once the panel settles the
	# centring box is put back to the screen, or the panel sits off it.
	var settle := func(): center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_panel = PanelContainer.new()
	preview_panel.name = "PreviewPanel"
	preview_panel.add_theme_stylebox_override("panel", Art.panel_style(Color("16242b"), Color("d8b873"), 2))
	center.add_child(preview_panel)
	preview_panel.resized.connect(settle, CONNECT_DEFERRED)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	preview_panel.add_child(box)
	# UI-88: a short landscape screen puts the picture beside the sheet.
	preview_body = BoxContainer.new()
	preview_body.name = "PreviewBody"
	preview_body.vertical = true
	preview_body.add_theme_constant_override("separation", 14)
	# UI-91: larger text can make the sheet taller than a phone's screen; it scrolls.
	preview_scroll = ScrollContainer.new()
	preview_scroll.name = "PreviewScroll"
	preview_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preview_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.add_child(preview_scroll)
	preview_scroll.add_child(preview_body)
	preview_body.minimum_size_changed.connect(_fit_preview_height, CONNECT_DEFERRED)
	binder_art = CenterContainer.new()
	binder_art.name = "BinderArt"
	preview_body.add_child(binder_art)
	binder_detail = _label(box, "BinderText")
	binder_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	binder_detail.hide() # UI-88: the plain text, for tools and tests; the sheet shows it
	binder_sheet = VBoxContainer.new()
	binder_sheet.name = "BinderSheet"
	binder_sheet.add_theme_constant_override("separation", 10)
	binder_sheet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview_body.add_child(binder_sheet)
	preview_close = Button.new()
	preview_close.name = "BinderPreviewClose"
	preview_close.text = "Close"
	preview_close.custom_minimum_size = Vector2(0, 56)
	Art.button_style(preview_close)
	preview_close.pressed.connect(close_preview)
	box.add_child(preview_close)

var _preview_from: Control # what Close gives focus back to; a Binder card when null

func open_preview() -> void:
	_preview_from = null
	binder_preview.show()
	_place_preview()
	preview_close.grab_focus()

func close_preview() -> void:
	if not binder_preview.visible: return
	binder_preview.hide()
	if is_instance_valid(_preview_from) and _preview_from.is_visible_in_tree():
		_preview_from.grab_focus()
		return
	var card := entry_button(selected_item)
	if card != null: card.grab_focus()

func _place_preview() -> void:
	var side := _side_by_side()
	preview_body.vertical = not side
	var width := (minf(size.x - 48.0, 1000.0) - 24.0 - 14.0 - _art_side()) if side else (minf(size.x - 48.0, 560.0) - 24.0)
	width = minf(width, 520.0)
	binder_detail.custom_minimum_size = Vector2(width, 0)
	binder_sheet.custom_minimum_size = Vector2(width, 0)
	preview_scroll.scroll_vertical = 0
	_fit_preview_height.call_deferred()
	for picture in binder_art.get_children():
		picture.custom_minimum_size = Vector2.ONE * _art_side()
	for label in binder_sheet.find_children("*", "Label", true, false):
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			label.custom_minimum_size.x = width - float(label.get_meta("inset", 0)) if not label.has_meta("share") \
				else floorf((width - 22.0) / label.get_meta("share")) - 6.0 # one of a row of items
	for rules in binder_sheet.find_children("*", "RichTextLabel", true, false):
		rules.custom_minimum_size.x = width - (22.0 if rules.get_parent() is VBoxContainer and rules.get_parent().get_parent() is PanelContainer else 0.0)

## The preview's scrolling part is as tall as its content, at most what the screen
## leaves beside the panel's margins and Close.
func _fit_preview_height() -> void:
	if preview_scroll == null: return
	var room := maxf(size.y - 48.0 - 24.0 - 14.0 - 56.0, 160.0)
	preview_scroll.custom_minimum_size.y = minf(preview_body.get_combined_minimum_size().y, room)

## A screen wider than tall and short (a phone on its side) shows the picture beside the sheet.
func _side_by_side() -> bool:
	return size.x > size.y and size.y < 900.0

func _art_side() -> float:
	if _side_by_side(): return 220.0 if size.y < 800.0 else 240.0
	return 220.0 if _narrow else 260.0

var _keyed := false # the last press was a key's or a pad's, not a finger's or the mouse's

## Owner, 2026-12-25, of the ring left round a tapped trophy: "Anyway we can drop that
## highlight box?" The focus stays where the tap was, but only the keys need to see it.
func ringed(piece: Control) -> bool:
	return _keyed and piece.has_focus()

func _input(event: InputEvent) -> void:
	if not event.is_pressed(): return
	var keyed := not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventGesture)
	if keyed == _keyed: return
	_keyed = keyed
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null: focus.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if binder_preview != null and binder_preview.visible and event.is_action_pressed("ui_cancel"):
		close_preview()
		get_viewport().set_input_as_handled()

## UI-89 (owner's play notes, 2026-12-07: "there's a Trophy Case you win to hold your
## league titles, but it appears to do nothing. Perhaps the entire Trophies page
## should be designed as a trophy case."): the page's shelves are the sections (League
## titles, rival plaques, ribbons, Clubhouse), each row of pieces on a board.
## CASE-LOOK (owner, 2026-12-25): the page is bare, dusty shelves until the trophy case
## (a League title) is won, and then a lit cabinet; trophy_looks.gd draws both.
const Looks = preload("res://src/clubhouse/trophy_looks.gd")
const CASE_MAX := 1000.0
const SHELVES := [["trophy", "League titles"], ["plaque", "Rival plaques"], ["ribbon", "Mastery ribbons"], ["decoration", "Clubhouse"]]
const CASE_ID := "deco.trophy_case"
const CaseInstall = preload("res://src/clubhouse/case_install.gd")
var settings: Dictionary = {} # the shell's: Reduced Motion, Reduced Flash and the sound levels
var _cased := false # the trophy case is won and put up
var _waiting := false # CASE-INSTALL: won, and waiting for the player to install it
var installing: CaseInstall # the scene while it plays, or null

func _build_trophies() -> void:
	trophy_crown = CenterContainer.new()
	trophy_crown.name = "TrophyCrown"
	trophy_crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages.trophies.add_child(trophy_crown)
	var holder := CenterContainer.new()
	holder.name = "CaseHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages.trophies.add_child(holder)
	var frame := PanelContainer.new()
	frame.name = "TrophyCase"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func(): if frame.get_meta("cased", false): Looks.draw_cabinet(frame))
	holder.add_child(frame)
	var back := PanelContainer.new()
	back.name = "CaseBack"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.draw.connect(func():
		if frame.get_meta("cased", false): Looks.draw_back(back)
		else: Looks.draw_wall(back))
	frame.add_child(back)
	trophy_grid = VBoxContainer.new()
	trophy_grid.name = "TrophyGrid"
	trophy_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophy_grid.add_theme_constant_override("separation", 14)
	back.add_child(trophy_grid)
	var glass := Control.new()
	glass.name = "CaseGlass"
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.draw.connect(func(): Looks.draw_glass(glass))
	glass.resized.connect(glass.queue_redraw)
	back.add_child(glass)

func _build_goals() -> void:
	goals_list = GoalsPage.new(pages.goals.get_parent(), _tappable)
	goals_list.follow_pressed.connect(_toggle, CONNECT_DEFERRED) # the cards, the pressed star with them, are built again
	goals_list.goal_opened.connect(_open_goal)
	pages.goals.add_child(goals_list)

func show_tab(tab: String) -> void:
	end_install()
	current_tab = tab
	if scores_page != null and tab != "scores" and scores_page.visible: scores_page.close()
	for name_key in tabs:
		pages[name_key].get_parent().visible = name_key == tab
		tab_buttons[name_key].set_pressed_no_signal(name_key == tab)
	binder_tabs.visible = tab == "binder"
	binder_preview.hide() # a tab change closes any preview, Binder or trophy
	if tab == "binder": _binder_top()
	refresh()
	settled.emit()

## Rebuilds the visible page from the Career and graph.
func refresh() -> void:
	if career.is_empty() or graph.is_empty():
		return
	match current_tab:
		"board": _refresh_board()
		"scores": if scores_page != null and not scores_page.visible: scores_page.open()
		"binder": _refresh_binder()
		"trophies": _refresh_trophies()
		"goals": _refresh_goals()

func _refresh_board() -> void:
	var rows: Array = Model.board(career, graph, league_sets)
	records_label.text = "\n".join(rows.map(func(row): return Model.record_line(row) + ("" if row.access.is_empty() else " · " + row.access)))
	var latest: Array = Model.latest(career, graph)
	latest_label.text = "\n".join(latest.map(func(l): return l.text)) if not latest.is_empty() else "No unlocks yet. Beat a rival for the first time to add an item to the pool."
	_clear(league_cards)
	for row in rows:
		league_cards.add_child(_league_card(row))
	_clear(unlock_list)
	for entry in latest:
		unlock_list.add_child(_unlock_row(entry))
	if latest.is_empty():
		var empty := _label(unlock_list, "NoUnlocks", 18)
		empty.text = latest_label.text
		empty.add_theme_color_override("font_color", Color("9aa8a6"))
	drag_through(pages.board.get_node("BoardNotes"))

## One League's record: its trophy (lit once won), its name and titles, and its best
## figures, or "not played yet", or what opens it.
func _league_card(row: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "League_" + String(row.id).replace(".", "_")
	var style := Art.panel_style(Color("13232a"), Color("2f474f"), 1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	card.add_child(line)
	var trophy := Art.slot(row.trophy, 56 if _narrow else 64, int(row.titles) > 0)
	trophy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(trophy)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 4)
	line.add_child(text)
	var head := HBoxContainer.new()
	text.add_child(head)
	var name_label := _label(head, "Name", 22)
	name_label.custom_minimum_size.x = 100
	name_label.text = row.name
	name_label.add_theme_color_override("font_color", Color("f4e9cf"))
	if int(row.titles) > 0:
		var titles := Label.new()
		titles.name = "Titles"
		titles.text = "◆ %d Title%s" % [int(row.titles), "" if int(row.titles) == 1 else "s"]
		titles.add_theme_font_size_override("font_size", 17)
		titles.add_theme_color_override("font_color", Color("f0d99b"))
		head.add_child(titles)
	if not String(row.access).is_empty():
		var locked := _label(text, "Access", 17)
		locked.custom_minimum_size.x = 100
		locked.text = row.access
		locked.add_theme_color_override("font_color", Color(1.0, 0.75, 0.5))
	elif int(row.attempts) == 0 and int(row.practice_best_frame) == 0:
		var fresh := _label(text, "NotPlayed", 17)
		fresh.custom_minimum_size.x = 100
		fresh.text = "Not played yet"
		fresh.add_theme_color_override("font_color", Color("9aa8a6"))
	else:
		var figures := HBoxContainer.new()
		figures.name = "Figures"
		figures.add_theme_constant_override("separation", 4)
		text.add_child(figures)
		for pair in [[str(row.attempts), "runs" if int(row.attempts) != 1 else "run"], ["D%d" % int(row.best_division), "best"], [str(row.best_total), "top total"], [str(row.best_frame), "top frame"]]:
			var cell := VBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_theme_constant_override("separation", -2)
			figures.add_child(cell)
			var value := Label.new()
			value.text = pair[0]
			value.add_theme_font_size_override("font_size", 20)
			value.add_theme_color_override("font_color", Color("f0d99b"))
			cell.add_child(value)
			var what := Label.new()
			what.text = pair[1].to_upper()
			what.add_theme_font_size_override("font_size", 12)
			what.add_theme_color_override("font_color", Color("9aa8a6"))
			cell.add_child(what)
		if int(row.practice_best_frame) > 0:
			var practice := _label(text, "Practice", 15)
			practice.custom_minimum_size.x = 100
			practice.text = "Practice best frame %d" % int(row.practice_best_frame)
			practice.add_theme_color_override("font_color", Color("9aa8a6"))
	return card

## One unlock: the item's picture, its name, and how it was won.
func _unlock_row(entry: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.name = "Unlock_" + String(entry.gate).replace(".", "_")
	var style := Art.panel_style(Color("101e24"), Color("24383f"), 1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	row.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	row.add_child(line)
	if not String(entry.get("asset", "")).is_empty():
		var picture := Art.slot(entry.asset, 52)
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(picture)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 2)
	line.add_child(text)
	var what := _label(text, "What", 20)
	what.custom_minimum_size.x = 100
	var names: Array = entry.get("item_names", [])
	what.text = ", ".join(names) if not names.is_empty() else String(entry.name)
	what.add_theme_color_override("font_color", Color("f0d99b"))
	var how := _label(text, "How", 16)
	how.custom_minimum_size.x = 100
	how.text = String(entry.get("how", "")) + (" · In the shop from your next run" if not names.is_empty() else "")
	how.add_theme_color_override("font_color", Color("9aa8a6"))
	return row

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _refresh_binder() -> void:
	var catalogue: Dictionary = graph.get("catalogue", {})
	var all: Array = Model.binder(career, graph, catalogue)
	var counts := Model.binder_counts(all)
	binder_counts.text = "%d Locked · %d Available · %d Discovered · %d Mastered" % [counts.locked, counts.available, counts.discovered, counts.mastered]
	_clear(binder_stats)
	for state in STATE_ORDER:
		binder_stats.add_child(stat_tile(str(counts[state]), Model.STATE_NAMES[state]))
	_clear(binder_filters)
	var categories: Array = [""]
	for entry in all:
		if entry.category not in categories:
			categories.append(entry.category)
	for key in categories:
		var filter := Button.new()
		filter.name = "Filter" + (key.capitalize().replace(" ", "") if not key.is_empty() else "All")
		filter.text = Model.CATEGORY_NAMES.get(key, "All")
		filter.toggle_mode = true
		filter.button_pressed = key == category
		tab_style(filter)
		filter.mouse_filter = Control.MOUSE_FILTER_PASS # a drag along the strip slides it
		filter.pressed.connect(func(): _filter(key))
		binder_filters.add_child(filter)
	# BINDER-GROUPS: a page built again in place (a turned phone) keeps what was scrolled to.
	var kept := binder_grid.get_child_count()
	_clear(binder_grid)
	var shown: Array = all.filter(func(e): return category.is_empty() or e.category == category)
	if selected_item.is_empty() or shown.filter(func(e): return e.id == selected_item).is_empty():
		selected_item = shown[0].id if not shown.is_empty() else ""
	# A phone fits three cards across the page exactly; wider screens keep 150 px cards.
	_binder_card = Vector2(150, 214)
	if _narrow:
		var width := floorf((_binder_room() - 16.0) / 3.0)
		_binder_card = Vector2(width, floorf(width * 214.0 / 150.0))
	# UI-90 (the owner's phone log, 2026-12-07: "Significant lag when opening Binder and
	# when tapping individual cards"; 557 MB of textures, 3.7 s frames): the cards are
	# built without their pictures, which load a few a frame as they near the screen
	# (at Low texture detail, from their small copies). The item names are read once.
	_binder_names = {}
	for item in catalogue.get("items", []): _binder_names[item.id] = item.get("name", item.id)
	_art_queue.clear()
	_binder_shown = shown
	_binder_target = _binder_group_end(maxi(kept - _binder_group(), 0))
	_add_cards(_binder_target)
	set_process(true)
	_show_entry()

## BINDER-GROUPS (owner, 2026-12-24: "loading all cards is introducing latency. Need to
## load about 27 at a time (a multiple of however many fit in a row), then let the
## player scroll to the bottom to trigger loading the next group."): the first group is
## built with the page; the next starts when the last card is within half a screen of
## the page's foot, and is built a row a frame, so the scroll never stops for it.
const BINDER_GROUP := 27
var _binder_card := Vector2(150, 214)
var _binder_names: Dictionary = {}
var _binder_target := 0 # cards the grid is being filled to

## The grid's width: the page's less its margins and the grid's own (UI-9: no scroll bar).
func _binder_room() -> float:
	return size.x - 32.0 - 2.0 * GRID_PAD

func _binder_columns() -> int:
	var gap := float(binder_grid.get_theme_constant("h_separation"))
	return maxi(int((_binder_room() + gap) / (_binder_card.x + gap)), 1)

## About BINDER_GROUP cards, in full rows.
func _binder_group() -> int:
	var columns := _binder_columns()
	return maxi(roundi(float(BINDER_GROUP) / columns), 1) * columns

## Where the group after `count` cards ends: at a full row, whatever the width was before.
func _binder_group_end(count: int) -> int:
	var columns := _binder_columns()
	return ceili(float(count + _binder_group()) / columns) * columns

func _binder_waiting() -> bool:
	return current_tab == "binder" and binder_grid.get_child_count() < _binder_shown.size()

## The Binder from its top, with its first group only.
func _binder_top() -> void:
	_clear(binder_grid)
	(pages.binder.get_parent() as ScrollContainer).scroll_vertical = 0

func _feed_cards() -> void:
	if not pages.binder.is_visible_in_tree(): return
	var count := binder_grid.get_child_count()
	if count >= _binder_target:
		var page: ScrollContainer = pages.binder.get_parent()
		var last: Control = binder_grid.get_child(-1)
		if last.size.x <= 0.0 or last.get_global_rect().end.y > page.get_global_rect().end.y + page.size.y * 0.5: return
		_binder_target = _binder_group_end(count)
	_add_cards(mini(count + _binder_columns(), _binder_target))

## Fills the grid up to its first `count` cards.
func _add_cards(count: int) -> void:
	var page: ScrollContainer = pages.binder.get_parent()
	for entry in _binder_shown.slice(binder_grid.get_child_count(), count):
		# UI-1: binder entries are the playing cards themselves, with their Career state.
		var card := CardView.new()
		card.name = "Binder_" + entry.id.replace(".", "_")
		card.set_item(entry.id, _binder_names, "", null, true)
		_art_queue.append(card)
		var state_word: String = Model.STATE_NAMES[entry.state]
		card.set_state("locked" if entry.state == "locked" else "", "" if entry.state in ["locked", "available"] else ("%s %s" % [Art.STATE_MARKS[entry.state], state_word]).to_upper(), "",
			"%s\n%s  %s" % [entry.name, Art.STATE_MARKS[entry.state], state_word])
		card.toggle_mode = true
		card.button_pressed = entry.id == selected_item
		card.custom_minimum_size = _binder_card
		# UI-8: a finger that lands on a card and moves scrolls the page; the card does
		# not tilt, and the tap that turned into a scroll opens nothing.
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.tilt_enabled = false
		card.button_down.connect(func(): _press_scroll = page.scroll_vertical)
		card.pressed.connect(func():
			if absi(page.scroll_vertical - _press_scroll) > SCROLL_SLOP:
				card.set_pressed_no_signal(entry.id == selected_item) # a scroll, not a choice
				return
			_select(entry.id))
		binder_grid.add_child(card)

var _art_queue: Array = [] # Binder cards still to get their pictures
var _binder_shown: Array = []
const ART_PER_FRAME := 2

## UI-90: up to ART_PER_FRAME waiting cards that are on the Binder's page, or within
## half a screen above it or a screen below, get their pictures.
func _feed_art() -> void:
	if current_tab != "binder" or not pages.binder.is_visible_in_tree(): return
	var page: ScrollContainer = pages.binder.get_parent()
	var near := page.get_global_rect().grow_individual(0, page.size.y * 0.5, 0, page.size.y)
	var done := 0
	var i := 0
	while i < _art_queue.size() and done < ART_PER_FRAME:
		var card = _art_queue[i]
		if not is_instance_valid(card) or not card.art_deferred:
			_art_queue.remove_at(i)
			continue
		if card.size.x > 0.0 and near.intersects(card.get_global_rect()):
			card.load_art()
			_art_queue.remove_at(i)
			done += 1
		else:
			i += 1

## The chosen card in the preview (its picture, sheet and plain text).
func _show_entry() -> void:
	var catalogue: Dictionary = graph.get("catalogue", {})
	_clear(binder_art)
	_clear(binder_sheet)
	binder_detail.text = ""
	for entry in _binder_shown:
		if entry.id == selected_item:
			var picture := Art.slot(entry.asset, _art_side(), entry.state != "locked")
			if picture is TextureRect:
				var copy := ItemAssets.copy_of(picture.texture) # UI-90: Low's small copy
				if copy != null: picture.texture = copy
			if entry.state == "mastered": Art.mastered_finish(picture)
			binder_art.add_child(picture)
			binder_detail.text = Model.inspect(entry, catalogue)
			_fill_sheet(entry, _catalogue_item(catalogue, entry.id))
	_place_preview() # the sheet's widths are set before it is first laid out

const STATE_COLORS := {"locked": Color("8c939e"), "available": Color("c9d3cf"), "discovered": Color("a1c5c5"), "mastered": Color("f0d99b")}

static func _catalogue_item(catalogue: Dictionary, item_id: String) -> Dictionary:
	for item in catalogue.get("items", []):
		if item.id == item_id: return item
	return {}

## UI-88 (owner's play notes, 2026-12-07: "All the details in the previews on the
## Binder page need to follow the same design/style as the rest of the game--instead
## of a wall of text, stylize it."): the preview reads like the game's cards. The
## name, a brass meta line, a state chip, the rules with their amounts in colour and
## the tradeoff in its box (RulesText, as the card inspector), then the Career: how to
## unlock it, that it waits in the pool, or its runs and League wins as tiles.
func _fill_sheet(entry: Dictionary, item: Dictionary) -> void:
	var title := _sheet_label("SheetName", entry.name, roundi((28 if _narrow else 30) * TEXT_SCALE), Color("f4e9cf"))
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color("0b1418"))
	var kind: String = Model.CATEGORY_NAMES.get(entry.category, String(entry.category)).trim_suffix("s")
	_sheet_label("SheetMeta", ("%s %s" % [String(entry.rarity).capitalize(), kind]).to_upper(), roundi(15 * TEXT_SCALE), Color("d8b873"))
	binder_sheet.add_child(_state_chip("%s  %s" % [Art.STATE_MARKS[entry.state], String(Model.STATE_NAMES[entry.state]).to_upper()], STATE_COLORS[entry.state], entry.state == "mastered"))
	var rules := ScoreLog.item_text(item) if not item.is_empty() else ""
	if rules == "—": rules = "" # a kit has no effect of its own
	if not String(item.get("downside", "")).is_empty():
		rules += ("\n" if not rules.is_empty() else "") + "Tradeoff: " + item.downside
	if not rules.is_empty():
		binder_sheet.add_child(_sheet_rule())
		var said := RulesText.new()
		said.name = "SheetRules"
		said.font_size = roundi((19 if _narrow else 20) * TEXT_SCALE)
		said.text = rules
		binder_sheet.add_child(said)
	binder_sheet.add_child(_sheet_rule())
	match String(entry.state):
		"locked":
			binder_sheet.add_child(_sheet_box("SheetUnlock", "To unlock", Color("d8b873"),
				String(entry.requirement).trim_suffix(".") + ". It joins the pool from your next run."))
		"available":
			binder_sheet.add_child(_sheet_box("SheetPool", "In the pool", Color("95d9cb"),
				"Shops can offer it from your next run. Not owned in a run yet."))
		_:
			var tiles := HBoxContainer.new()
			tiles.name = "SheetRecord"
			tiles.add_theme_constant_override("separation", 8)
			tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tiles.add_child(stat_tile(str(entry.attempts), "Run Owned" if int(entry.attempts) == 1 else "Runs Owned", TEXT_SCALE))
			tiles.add_child(stat_tile(str(entry.league_wins), "League Win" if int(entry.league_wins) == 1 else "League Wins", TEXT_SCALE))
			binder_sheet.add_child(tiles)
			if entry.state == "discovered":
				binder_sheet.add_child(_sheet_box("SheetMaster", "To master", Color("d8b873"), "Win a League with it in your build."))

func _sheet_label(node_name: String, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	binder_sheet.add_child(label)
	return label

## A state as a pill: its mark and word in the state's colour.
static func _state_chip(text: String, accent: Color, strong: bool) -> Control:
	var holder := CenterContainer.new()
	holder.name = "SheetState"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent, 0.14)
	style.border_color = Color(accent, 0.8)
	style.set_border_width_all(2 if strong else 1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 3
	style.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", style)
	var word := Label.new()
	word.text = text
	word.add_theme_font_size_override("font_size", roundi(16 * TEXT_SCALE))
	word.add_theme_color_override("font_color", accent)
	chip.add_child(word)
	holder.add_child(chip)
	return holder

## A tinted box under a small caption, like the cards' tradeoff box.
func _sheet_box(node_name: String, caption_text: String, accent: Color, body: String) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = node_name
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent, 0.09)
	style.border_color = Color(accent, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 7
	box.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(column)
	var label := Label.new()
	label.name = "Label"
	label.text = caption_text.to_upper()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", roundi(14 * TEXT_SCALE))
	label.add_theme_color_override("font_color", accent)
	column.add_child(label)
	var said := Label.new()
	said.name = "Body"
	said.text = body
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	said.set_meta("inset", 22) # the box's margins and border
	said.add_theme_font_size_override("font_size", roundi(18 * TEXT_SCALE))
	said.add_theme_color_override("font_color", RulesText.SOFT)
	column.add_child(said)
	return box

static func _sheet_rule() -> ColorRect:
	var line := ColorRect.new()
	line.name = "Rule"
	line.color = Color("3a5158")
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

## A tab: flat, with a brass underline when chosen.
static func tab_style(tab: Button) -> void:
	var idle := StyleBoxFlat.new()
	idle.bg_color = Color(0, 0, 0, 0)
	idle.border_color = Color("2f474f")
	idle.border_width_bottom = 2
	idle.set_content_margin_all(10)
	idle.content_margin_left = 14
	idle.content_margin_right = 14
	var chosen := idle.duplicate()
	chosen.bg_color = Color("1d3138")
	chosen.border_color = Color("d8b873")
	chosen.border_width_bottom = 4
	chosen.corner_radius_top_left = 6
	chosen.corner_radius_top_right = 6
	var hover := idle.duplicate()
	hover.border_color = Color("697a7b")
	for key in ["normal", "disabled"]:
		tab.add_theme_stylebox_override(key, idle)
	tab.add_theme_stylebox_override("hover", hover)
	for key in ["pressed", "hover_pressed"]:
		tab.add_theme_stylebox_override(key, chosen)
	tab.add_theme_color_override("font_color", Color("9aa8a6"))
	tab.add_theme_color_override("font_pressed_color", Color("f0d99b"))
	tab.add_theme_color_override("font_hover_pressed_color", Color("f0d99b"))
	tab.add_theme_font_size_override("font_size", 20)
	tab.custom_minimum_size = Vector2(0, 48)

## A tapped card is chosen and opens in the preview; keyboard focus follows it.
## UI-90: only the choice and the preview change; the grid is not built again.
func _select(item_id: String) -> void:
	selected_item = item_id
	for card in binder_grid.get_children():
		card.set_pressed_no_signal(card.item_id == item_id)
	_show_entry()
	open_preview()

func _filter(key: String) -> void:
	category = key
	close_preview()
	_binder_top()
	_refresh_binder()
	var tab := filter_button(key)
	tab.grab_focus()
	binder_tabs.ensure_control_visible(tab)

## A Binder card by item; one asked for by name shows its picture now, and is built if
## the page has not been scrolled that far.
func entry_button(item_id: String) -> Button:
	for i in range(binder_grid.get_child_count(), _binder_shown.size()):
		if _binder_shown[i].id == item_id:
			_binder_target = maxi(_binder_target, _binder_group_end(i + 1 - _binder_group()))
			_add_cards(_binder_target)
			break
	var card: Button = binder_grid.get_node_or_null("Binder_" + item_id.replace(".", "_"))
	if card != null: card.load_art()
	return card

func filter_button(key: String) -> Button:
	return binder_filters.get_node_or_null("Filter" + (key.capitalize().replace(" ", "") if not key.is_empty() else "All"))

func _refresh_trophies() -> void:
	end_install()
	_lay_trophies()

func _lay_trophies() -> void:
	_clear(trophy_grid)
	var slots: Array = Model.trophies(career, graph, league_sets)
	_waiting = case_waiting()
	_cased = not _waiting and _case_won()
	var frame: Control = pages.trophies.get_node("CaseHolder/TrophyCase")
	frame.set_meta("cased", _cased) # each page draws as it was laid out: the install shows both
	var case_width := minf(maxf(size.x - 32.0, 280.0), CASE_MAX)
	frame.custom_minimum_size.x = case_width
	_crown(case_width)
	pages.trophies.add_theme_constant_override("separation", 0 if _cased else 16) # the top sits on its cabinet
	var back: Control = frame.get_node("CaseBack")
	frame.add_theme_stylebox_override("panel", Looks.frame_style(_cased))
	back.add_theme_stylebox_override("panel", Looks.back_style(_cased))
	back.get_node("CaseGlass").visible = _cased
	# The shelf's inside: the case's width less its margins (26 each side at most), with
	# room to spare.
	var inside := case_width - 64.0
	var gap := 10.0
	var columns := 3 if _narrow else clampi(int((inside + gap) / (180.0 + gap)), 3, 5)
	var piece := floorf((inside - gap * (columns - 1)) / columns)
	var shelf_number := 0
	for shelf in SHELVES:
		# UI-91 (owner, 2026-12-07: "it's curious that there's a trophy case trophy in
		# the trophy case"): the case is the cabinet itself, never a piece on its shelf.
		var pieces: Array = slots.filter(func(s): return s.kind == shelf[0] and s.id != CASE_ID)
		if pieces.is_empty(): continue
		var won := pieces.filter(func(s): return s.earned).size()
		trophy_grid.add_child(_shelf_heading(shelf[1], won, pieces.size()))
		for start in range(0, pieces.size(), columns):
			var row := HBoxContainer.new()
			row.name = "Row"
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", int(gap))
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for slot in pieces.slice(start, start + columns):
				row.add_child(_trophy_piece(slot, piece))
			var tier := VBoxContainer.new()
			tier.name = "Tier"
			tier.add_theme_constant_override("separation", 0)
			tier.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if _cased:
				var headroom := Control.new()
				headroom.name = "Headroom" # the lamps hang here
				headroom.custom_minimum_size.y = Looks.HEADROOM
				headroom.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tier.add_child(headroom)
			tier.add_child(row)
			shelf_number += 1
			tier.draw.connect(_draw_shelf.bind(tier, row, _piece_side(piece), shelf_number, _cased))
			tier.resized.connect(tier.queue_redraw)
			row.sort_children.connect(tier.queue_redraw) # the lamps follow the pieces when the screen turns
			trophy_grid.add_child(tier)
	drag_through(trophy_grid)

## A row's shelf, under its pieces: the cabinet's, lit from above, or a bare board.
func _draw_shelf(tier: Control, row: Control, side: float, number: int, cased: bool) -> void:
	if not cased:
		if tier.has_meta("loose"): Looks.draw_brackets(tier, side, number, tier.size.x) # the install has its board
		else: Looks.draw_rough_shelf(tier, side, number)
		return
	var spots := row.get_children().map(func(piece): return [row.position.x + piece.position.x + piece.size.x / 2, piece.get_meta("earned"), piece.get_meta("power", 1.0)])
	tier.set_meta("lamps", spots.map(func(spot): return spot[0])) # J11 checks them
	Looks.draw_lit_shelf(tier, side, spots, number)

## Over the shelves: the cabinet's top with its gold plate; before the case, a rough
## sign and how to win it.
func _crown(width: float) -> void:
	_clear(trophy_crown)
	var plate := PanelContainer.new()
	plate.name = "CrownPlate"
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", Looks.sign_style(_cased))
	var words := Label.new()
	words.name = "CrownText"
	words.text = "◆  TROPHY CASE  ◆" if _cased else "TROPHIES"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 23 if _cased else 18)
	words.add_theme_color_override("font_color", Color("2a1a0e") if _cased else Color("b3a792"))
	plate.add_child(words)
	if _cased:
		var top := MarginContainer.new()
		top.name = "CaseTop"
		top.custom_minimum_size = Vector2(width, Looks.TOP_HEIGHT)
		top.add_theme_constant_override("margin_bottom", 11)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.size_flags_vertical = Control.SIZE_SHRINK_END
		top.draw.connect(Looks.draw_top.bind(top))
		top.add_child(plate)
		trophy_crown.add_child(top)
		return
	plate.draw.connect(func(): Looks.draw_board(plate, Rect2(Vector2.ZERO, plate.size), 5))
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(plate)
	var hint := Label.new()
	hint.name = "CaseHint"
	hint.text = "Your Trophy Case Has Arrived" if _waiting else "Win a League title to install the glass trophy case."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = minf(maxf(size.x - 48.0, 240.0), 560.0)
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color("f0d99b") if _waiting else Color("9aa8a6"))
	column.add_child(hint)
	if _waiting: column.add_child(_install_button())
	trophy_crown.add_child(column)
	drag_through(trophy_crown)

## CASE-INSTALL (owner, 2026-12-25: "When the player wins the trophy case, does anything
## happen to introduce them to their new case? Do they have to install it?", then "Build
## it" on the clip): the won case waits on the Trophies page behind this button.
func _install_button() -> Control:
	var install := Button.new()
	install.name = "InstallCase"
	install.text = "Install Trophy Case"
	install.custom_minimum_size = Vector2(330, 62)
	install.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	primary_style(install, 25)
	var glow := func(amount: float):
		for key in ["normal", "hover", "pressed"]:
			var plate: StyleBoxFlat = install.get_theme_stylebox(key)
			plate.shadow_color = Color(1.0, 0.80, 0.38, 0.30 + 0.35 * amount)
			plate.shadow_size = int(8 + 12 * amount)
			plate.shadow_offset = Vector2.ZERO
	glow.call(0.6)
	if not bool(settings.get("reduced_motion", false)):
		install.ready.connect(func():
			var breath := install.create_tween().set_loops()
			for to in [1.0, 0.0]:
				breath.tween_method(glow, 1.0 - to, to, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	install.pressed.connect(install_case)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 12) # its glow stays clear of the shelves
	pad.add_child(install)
	return pad

func _case_won() -> bool:
	return Model.trophies(career, graph, league_sets).any(func(s): return s.id == CASE_ID and s.earned)

## The trophy case is won and not put up yet.
func case_waiting() -> bool:
	return not Career.case_installed(career) and _case_won()

## From the awards that brought the case: the Trophies page, with its button in hand.
func offer_case() -> void:
	show_tab("trophies")
	pages.trophies.get_parent().scroll_vertical = 0
	var install: Button = trophy_crown.find_child("InstallCase", true, false)
	if install != null: install.grab_focus()

## Puts the case up. It is saved at the tap, so a scene cut short leaves it installed.
func install_case() -> void:
	if installing != null or not case_waiting(): return
	Career.install_case(career)
	career_changed.emit()
	installing = CaseInstall.new()
	installing.begin(self)

## The page as the install leaves it, at once (a skip, another tab, a turned phone).
func end_install() -> void:
	if installing != null: installing.finish()

## A shelf's label, a small brass plate in the cabinet and plain words before it, and
## the count won.
func _shelf_heading(title: String, won: int, total: int) -> Control:
	var line := HBoxContainer.new()
	line.name = "Shelf_" + title.replace(" ", "")
	line.add_theme_constant_override("separation", 10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", Looks.heading_style(_cased))
	var name_label := Label.new()
	name_label.text = title.to_upper()
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.add_theme_color_override("font_color", Color("24180e") if _cased else Color("9d9484"))
	tag.add_child(name_label)
	line.add_child(tag)
	var rule := ColorRect.new()
	rule.color = Color("b08c48") if _cased else Color("2b3436")
	rule.custom_minimum_size.y = 1
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(rule)
	var count := Label.new()
	count.name = "Count"
	count.text = "%d/%d" % [won, total]
	count.add_theme_font_size_override("font_size", 15)
	count.add_theme_color_override("font_color", Looks.PALE if _cased else (Color("f0d99b") if won > 0 else Color("6f7c7b")))
	line.add_child(count)
	return line

func _piece_side(width: float) -> float:
	return minf(width - 16.0, 132.0 if _narrow else 140.0)

## One piece on a shelf: its art standing on the board (a dark silhouette until won) and
## its nameplate. CASE-LOOK (owner, 2026-12-25: "on the open shelves, don't provide the
## label for trophies you haven't won yet. And don't let the player tap on them to get
## more details."): before the case, a piece not yet won is only its silhouette.
## The node keeps the names tools and tests read: "Trophy_<id>", "Art", and "Name"
## (hidden; " (not yet)" marks a piece not yet won).
func _trophy_piece(slot: Dictionary, width: float) -> Control:
	var piece := VBoxContainer.new()
	piece.name = "Trophy_" + slot.id.replace(".", "_")
	piece.set_meta("earned", slot.earned)
	piece.custom_minimum_size.x = width
	piece.add_theme_constant_override("separation", 0)
	piece.mouse_filter = Control.MOUSE_FILTER_PASS
	var side := _piece_side(width)
	var stage := CenterContainer.new()
	stage.name = "Stage"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := Art.slot(slot.asset, side, slot.earned)
	if art is TextureRect: art.modulate = Looks.art_tint(slot.earned, _cased)
	stage.add_child(art)
	piece.add_child(stage)
	var ledge := Control.new()
	ledge.name = "Ledge" # the board is drawn here, under the art
	ledge.custom_minimum_size.y = 20
	ledge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piece.add_child(ledge)
	var hidden := Label.new()
	hidden.name = "Name"
	hidden.text = slot.name + ("" if slot.earned else " (not yet)")
	hidden.visible = false
	piece.add_child(hidden)
	var known: bool = slot.earned or _cased
	var plate := PanelContainer.new()
	plate.name = "Plate"
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", Looks.plate_style(slot.earned, _cased))
	var words := Label.new()
	words.name = "PlateText"
	words.text = String(slot.name).trim_suffix(" Title").trim_suffix(" Plaque").trim_suffix(" Ribbon")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = width - 18.0
	words.add_theme_font_size_override("font_size", 15)
	words.add_theme_color_override("font_color", Looks.plate_ink(slot.earned, _cased))
	plate.add_child(words)
	plate.visible = known
	piece.add_child(plate)
	# UI-92 (owner, 2026-12-07: "If the captions aren't providing unique details,
	# remove them"): the nameplate only; a silhouette already says not won, and the
	# preview tells the story.
	var bottom := Control.new()
	bottom.custom_minimum_size.y = 6
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piece.add_child(bottom)
	if known: _tappable(piece, func(): _open_trophy(slot, piece))
	return piece

## A shelf piece (or a goal's card) opens on a tap (not a drag that scrolled the page) or on Enter, and
## shows a brass ring while the keys are on it.
func _tappable(piece: Control, open: Callable, page: ScrollContainer = pages.trophies.get_parent()) -> void:
	piece.focus_mode = Control.FOCUS_ALL
	var ring := Art.panel_style(Color(0, 0, 0, 0), Color("fff1c9"), 3)
	piece.draw.connect(func():
		if ringed(piece): piece.draw_style_box(ring, Rect2(Vector2(-4, -4), piece.size + Vector2(8, 8))))
	piece.focus_entered.connect(piece.queue_redraw)
	piece.focus_exited.connect(piece.queue_redraw)
	piece.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press_scroll = page.scroll_vertical
			elif absi(page.scroll_vertical - _press_scroll) <= SCROLL_SLOP and Rect2(Vector2.ZERO, piece.size).has_point(event.position):
				open.call()
		elif event.is_action_pressed("ui_accept"):
			piece.accept_event()
			open.call())

## UI-91: a shelf piece in the preview card. UI-92: under its picture and name, only
## what the shelf cannot show: a short line (its League and Division, the number of
## Divisions, the kind of goal), its record or what earns it, what it opened, and a
## line from the rival it is about.
func _open_trophy(slot: Dictionary, from: Control) -> void:
	_clear(binder_art)
	_clear(binder_sheet)
	var picture := Art.slot(slot.asset, _art_side(), slot.earned)
	if not slot.earned and picture is TextureRect:
		picture.modulate = Color(0.0, 0.02, 0.03, 0.8)
	binder_art.add_child(picture)
	var story := Model.story(slot, career, graph)
	var title := _sheet_label("SheetName", slot.name, roundi((28 if _narrow else 30) * TEXT_SCALE), Color("f4e9cf"))
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color("0b1418"))
	if not String(story.meta).is_empty():
		_sheet_label("SheetMeta", String(story.meta).to_upper(), roundi(15 * TEXT_SCALE), Color("d8b873"))
	var lines: Array = [slot.name, story.meta]
	if not story.tiles.is_empty():
		var tiles := HBoxContainer.new()
		tiles.name = "SheetRecord"
		tiles.add_theme_constant_override("separation", 8)
		tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for tile in story.tiles:
			tiles.add_child(stat_tile(tile[0], tile[1], TEXT_SCALE))
			lines.append("%s %s" % tile)
		binder_sheet.add_child(tiles)
	binder_sheet.add_child(_sheet_rule())
	for box in story.boxes:
		binder_sheet.add_child(_sheet_box(box.name, box.caption, Color("d8b873") if box.earned else Color("95d9cb"), box.body))
		lines.append("%s: %s" % [box.caption, box.body])
		if box.name == "SheetStory" and not story.progress.is_empty():
			var bar := progress_row(story.progress.now, story.progress.of, story.progress.note)
			bar.name = "SheetProgress"
			bar.get_node("Count").add_theme_font_size_override("font_size", roundi(18 * TEXT_SCALE))
			binder_sheet.add_child(bar)
			lines.append("%d/%d" % [story.progress.now, story.progress.of])
	if not story.quote.is_empty():
		var said := _rival_says(story.quote.rival, story.quote.mood, slot.id)
		if not said.is_empty():
			binder_sheet.add_child(_quote_box(said, String(graph.rivals.get(story.quote.rival, {}).get("name", ""))))
			lines.append("“%s”" % said)
	binder_detail.text = "\n".join(lines.filter(func(l): return not String(l).is_empty()))
	_preview_from = from
	binder_preview.show()
	_place_preview()
	preview_close.grab_focus()

## UI-92: one of the rival's lines for a mood, the same one each time this piece opens.
func _rival_says(rival_id: String, mood: String, salt: String) -> String:
	var rival: Dictionary = graph.get("rivals", {}).get(rival_id, {})
	var options := RivalLines.candidates({"id": rival_id, "reactions": rival.get("reactions", {})}, mood)
	return String(options[absi(hash(salt + mood)) % options.size()]) if not options.is_empty() else ""

## The line in quotes, signed by the rival underneath.
func _quote_box(line: String, who: String) -> PanelContainer:
	var box := _sheet_box("SheetQuote", "— " + who, Color("e8a2b8"), "“%s”" % line)
	var column := box.get_child(0)
	column.move_child(column.get_node("Label"), -1)
	(column.get_node("Body") as Label).add_theme_color_override("font_color", Color("f4e9cf"))
	return box

func _refresh_goals() -> void:
	goals_list.show_goals(Model.goals(career, graph), _narrow)
	drag_through(goals_list)

func track_button(objective_id: String) -> Button:
	var card: Control = goals_list.card(objective_id)
	return card.find_child("Track", true, false) if card != null else null

## Follows or unfollows a goal and saves it; "" or why it was refused.
func _follow(objective_id: String) -> String:
	var refused := Career.toggle_tracked(career, objective_id, graph.get("objectives", []))
	if refused.is_empty(): career_changed.emit()
	_refresh_goals()
	return refused

func _toggle(objective_id: String) -> void:
	var refused := _follow(objective_id)
	if not refused.is_empty(): goals_list.refuse(objective_id, refused)
	track_button(objective_id).grab_focus()

## GOALS-CARDS (owner, 2026-12-24: "Ribbon Cards, but with the tapped popup from Ribbon
## Wall"): a goal in the preview card: its ribbon, what it asks, its progress, the items
## it wins by name, and Follow.
func _open_goal(objective_id: String, from: Control) -> void:
	_fill_goal(objective_id)
	_preview_from = from
	binder_preview.show()
	_place_preview()
	preview_close.grab_focus()

func _fill_goal(objective_id: String, refused: String = "") -> void:
	var goal: Dictionary = Model.goals(career, graph).filter(func(g): return g.id == objective_id)[0]
	_clear(binder_art)
	_clear(binder_sheet)
	binder_art.add_child(Art.slot(goal.asset, _art_side()))
	var title := _sheet_label("SheetName", goal.name, roundi((28 if _narrow else 30) * TEXT_SCALE), Color("f4e9cf"))
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color("0b1418"))
	_sheet_label("SheetAsks", goal.text, roundi(18 * TEXT_SCALE), RulesText.SOFT)
	var lines: Array = [goal.name, goal.text]
	if goal.done:
		var when := "Won on Run %d" % goal.done_on if goal.done_on > 0 else "Won"
		binder_sheet.add_child(_state_chip(when, GoalsPage.DONE, true))
		lines.append(when)
	else:
		var line := GoalsPage.progress_line(goal, Color("d8b873"), 18.0, roundi(18 * TEXT_SCALE), 10)
		line.name = "SheetProgress"
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(GoalsPage.scope_chip(goal, roundi(15 * TEXT_SCALE)))
		binder_sheet.add_child(line)
		lines.append("%d/%d · %s" % [goal.progress, goal.threshold, GoalsPage.SCOPES[goal.scope][0]])
	binder_sheet.add_child(_goal_wins(goal))
	lines.append_array(goal.items.map(func(item): return item.name))
	if not refused.is_empty():
		_sheet_label("SheetRefused", refused, 20, Color(1.0, 0.75, 0.5))
		lines.append(refused)
	if not goal.done:
		var follow := Button.new()
		follow.name = "SheetFollow"
		follow.text = "Stop Following" if goal.tracked else "Follow"
		follow.custom_minimum_size.y = 58
		if goal.tracked: secondary_style(follow, 24)
		else: primary_style(follow, 24)
		var ring: StyleBoxFlat = follow.get_theme_stylebox("focus")
		ring.set_expand_margin_all(0) # the sheet scrolls, and would clip a ring outside it
		follow.pressed.connect(func():
			_fill_goal(objective_id, _follow(objective_id))
			_preview_from = goals_list.card(objective_id) # the cards were built again
			_place_preview()
			binder_sheet.get_node("SheetFollow").grab_focus(), CONNECT_DEFERRED) # the sheet is built again
		binder_sheet.add_child(follow)
	binder_detail.text = "\n".join(lines)

## What a goal wins: its ribbon, and the items it opens, each pictured over its name.
func _goal_wins(goal: Dictionary) -> Control:
	var caption_text := ("Won the Ribbon" if goal.done else "Wins the Ribbon") + (" and" if not goal.items.is_empty() else "")
	var note := "" if goal.done or goal.items.is_empty() else "In the shop from your next run."
	var box := _sheet_box("SheetReward", caption_text, Color("d8b873"), note)
	var column := box.get_child(0)
	if note.is_empty(): column.get_node("Body").free()
	if goal.items.is_empty(): return box
	var row := HBoxContainer.new()
	row.name = "Items"
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	column.move_child(row, 1)
	for item in goal.items:
		var tile := VBoxContainer.new()
		tile.name = "Item_" + String(item.id).replace(".", "_")
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(GoalsPage.small_art("card." + item.id, Vector2(80, 88)))
		var named := Label.new()
		named.text = item.name
		named.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		named.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		named.set_meta("share", goal.items.size())
		named.add_theme_font_size_override("font_size", 18)
		tile.add_child(named)
		row.add_child(tile)
	return box
