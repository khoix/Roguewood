extends VBoxContainer
## GOALS-CARDS (owner, 2026-12-24: "the goal page is very much just a bunch of text. We
## need to adjust it to align with the style", then "I like 1#, Ribbon Cards, but with
## the tapped popup from Ribbon Wall"): the Goals page. A tray of the followed goals
## over each League's goals, each a card: its ribbon on the League's felt, what it asks,
## its progress in pins (or a bar), what it wins as pictures, and a star that follows
## it. A tap on a card asks the Clubhouse to open the goal's preview.
##
## It draws ClubhouseModel.goals() rows and changes nothing itself. The pictures are the
## small copies tools/author_goal_art.py cuts, so the page never loads full sheets.
signal follow_pressed(goal_id: String)
signal goal_opened(goal_id: String, from: Control)
const Art = preload("res://src/clubhouse/clubhouse_art.gd")
const ItemAssets = preload("res://src/presentation/item_assets.gd")
const LOOKS := preload("res://src/clubhouse/league_carousel.gd").LOOKS
const ART_DIR := "res://assets/clubhouse/goals/"
const SLOTS := 3 # as many as Career.TRACK_LIMIT
const PINS_MAX := 5 # a longer goal shows a bar
const CARD_WIDTH := 400.0 # a wide page fits as many columns as keep this, up to three
const GAP := 12.0
const GOLD := Color("f0d99b")
const BRASS := Color("d8b873")
const IVORY := Color("f4e9cf")
const SOFT := Color("c9d3cf")
const QUIET := Color("9aa8a6")
const DONE := Color("a8e0b0")
const SCOPES := {"attempt": ["In One Run", Color("e8b27a")], "career": ["Career", Color("95d9cb")]}

const SCROLL_SLOP := 12 # as the Clubhouse's
var _page: ScrollContainer
var _tappable: Callable # Clubhouse._tappable(piece, open, page)
var _press_scroll := 0

func _init(page: ScrollContainer, tappable: Callable) -> void:
	_page = page
	_tappable = tappable
	name = "GoalsList"
	add_theme_constant_override("separation", 14)

## The columns follow the page's own width, so a turned phone needs nothing rebuilt; no
## card asks for a width, or a page once wide could never shrink again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: _fit_columns()

func _fit_columns() -> void:
	var columns := clampi(int((size.x + GAP) / (CARD_WIDTH + GAP)), 1, 3)
	for grid in find_children("Goals_*", "GridContainer", false, false):
		if grid.columns != columns: grid.columns = columns

func show_goals(goals: Array, narrow: bool) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	add_child(_tray(goals.filter(func(g): return g.tracked and not g.done), narrow))
	var leagues: Array = []
	for goal in goals:
		if goal.league not in leagues: leagues.append(goal.league)
	for league in leagues:
		var own: Array = goals.filter(func(g): return g.league == league)
		add_child(_heading(own))
		var grid := GridContainer.new()
		grid.name = "Goals_" + String(league).get_slice(".", 1)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_theme_constant_override("h_separation", int(GAP))
		grid.add_theme_constant_override("v_separation", 10)
		add_child(grid)
		for goal in own: grid.add_child(_card(goal))
	_fit_columns()

func card(goal_id: String) -> Control:
	return find_child("Goal_" + goal_id.replace(".", "_"), true, false) as Control

## Why a goal could not be followed, on its own card (the page may be scrolled far
## from its top).
func refuse(goal_id: String, reason: String) -> void:
	var said: Label = card(goal_id).find_child("Refused", true, false)
	said.text = reason
	said.show()

# ---- the tray

## The followed goals in framed slots, an empty slot for each still to pick.
func _tray(followed: Array, narrow: bool) -> Control:
	var tray := PanelContainer.new()
	tray.name = "FollowingTray"
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _box(Color("0e1a1f"), Color("8a6a32"), 1, 8, 10)
	style.border_width_top = 3
	tray.add_theme_stylebox_override("panel", style)
	var column := _column(8)
	tray.add_child(column)
	var head := _row(8)
	column.add_child(head)
	var title := _text("FOLLOWING", 16, BRASS)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var count := _text("%d of %d" % [followed.size(), SLOTS], 16, GOLD)
	count.name = "FollowingCount"
	head.add_child(count)
	var slots := _row(8)
	slots.name = "Slots"
	column.add_child(slots)
	for i in SLOTS:
		var slot := _slot(followed[i], narrow) if i < followed.size() else _empty_slot()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_stretch_ratio = 1.0
		slot.custom_minimum_size.x = 80
		slots.add_child(slot)
	var note := _text("Shown after every run. Practice does not count.", 15, QUIET, true)
	note.name = "GoalsHint"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	return tray

func _slot(goal: Dictionary, narrow: bool) -> Control:
	var slot := _panel(_box(Color("16262d"), BRASS, 1, 8, 6))
	slot.name = "Slot_" + String(goal.id).replace(".", "_")
	slot.mouse_filter = Control.MOUSE_FILTER_PASS
	var line: BoxContainer = _column(2) if narrow else _row(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	slot.add_child(line)
	line.add_child(small_art(goal.asset, Vector2(70, 76)))
	var words := _column(3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var title := _text(goal.name, 17 if narrow else 20, IVORY, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narrow else HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(title)
	var progress := progress_line(goal, BRASS, 12.0, 16, 6)
	progress.alignment = BoxContainer.ALIGNMENT_CENTER if narrow else BoxContainer.ALIGNMENT_BEGIN
	words.add_child(progress)
	_tappable.call(slot, func(): goal_opened.emit(goal.id, slot), _page)
	return slot

func _empty_slot() -> Control:
	var slot := _panel(_box(Color("0b1418"), Color("33474d"), 1, 8, 6))
	slot.name = "EmptySlot"
	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(middle)
	var column := _column(2)
	middle.add_child(column)
	var star := Control.new()
	star.custom_minimum_size = Vector2(36, 36)
	star.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.draw.connect(func(): _draw_star(star, star.size * 0.5, 17.0, false, false))
	column.add_child(star)
	column.add_child(_text("Pick a Goal", 16, QUIET))
	return slot

# ---- the cards

## A League's plate in its own colours, a rule, and how many of its goals are won.
func _heading(goals: Array) -> Control:
	var look := _look(goals[0])
	var line := _row(10)
	line.name = "Heading_" + String(goals[0].league).get_slice(".", 1)
	var style := _box(look.plate, look.edge, 1, 4, 0)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 2
	style.content_margin_bottom = 3
	var plate := _panel(style)
	plate.add_child(_text(String(goals[0].league_name).trim_suffix(" League").to_upper(), 16, look.ink))
	line.add_child(plate)
	var rule := ColorRect.new()
	rule.color = Color(look.edge, 0.45)
	rule.custom_minimum_size.y = 1
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(rule)
	var count := _text("%d/%d" % [goals.filter(func(g): return g.done).size(), goals.size()], 16, GOLD)
	count.name = "Count"
	line.add_child(count)
	return line

func _card(goal: Dictionary) -> Control:
	var look := _look(goal)
	var edge := GOLD if goal.tracked and not goal.done else (Color("a5833f") if goal.done else Color("2f474f"))
	var card := _panel(_box(Color("2a2415") if goal.done else Color("13232a"), edge, 2 if goal.tracked and not goal.done else 1, 10, 0))
	card.name = "Goal_" + String(goal.id).replace(".", "_")
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := _row(0)
	card.add_child(line)
	# The ribbon on its League's felt, under a faint lamp.
	var felt_style := _box(look.felt, Color(look.edge, 0.7), 0, 9, 8)
	felt_style.corner_radius_top_right = 0
	felt_style.corner_radius_bottom_right = 0
	felt_style.border_width_right = 2
	var felt := _panel(felt_style)
	line.add_child(felt)
	var stage := CenterContainer.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.draw.connect(func():
		for i in 6: stage.draw_circle(stage.size * Vector2(0.5, 0.42), 56.0 - i * 8.0, Color(look.edge, 0.05)))
	felt.add_child(stage)
	stage.add_child(small_art(goal.asset, Vector2(92, 112)))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in [["left", 12], ["right", 10], ["top", 10], ["bottom", 10]]:
		margin.add_theme_constant_override("margin_" + side[0], side[1])
	line.add_child(margin)
	var column := _column(6)
	margin.add_child(column)
	var head := MarginContainer.new() # keeps the name clear of the star over its corner
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("margin_right", 46)
	column.add_child(head)
	var title := _text(goal.name, 24, GOLD, true)
	title.name = "Name"
	head.add_child(title)
	var asks := _text(goal.text, 17, SOFT, true)
	asks.name = "Text"
	column.add_child(asks)
	var refused := _text("", 17, Color(1.0, 0.75, 0.5), true)
	refused.name = "Refused"
	refused.hide()
	column.add_child(refused)
	var space := Control.new() # cards in a row share a height: their feet line up
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(space)
	if not goal.done:
		var progress := progress_line(goal, look.edge, 16.0, 17, 8)
		progress.name = "Progress"
		column.add_child(progress)
		if goal.threshold <= PINS_MAX:
			var push := Control.new()
			push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			push.mouse_filter = Control.MOUSE_FILTER_IGNORE
			progress.add_child(push)
		progress.add_child(scope_chip(goal, 14))
	var wins := _row(6)
	wins.name = "Wins"
	column.add_child(wins)
	wins.add_child(_text("WON" if goal.done else "WINS", 14, DONE if goal.done else QUIET))
	if goal.items.is_empty():
		wins.add_child(_text("Ribbon", 16, IVORY))
	for item in goal.items:
		var tile := _panel(_box(Color("0c161b"), Color("8a6a32") if goal.done else Color("3a5158"), 1, 5, 2))
		tile.name = "Item_" + String(item.id).replace(".", "_")
		tile.add_child(small_art("card." + item.id, Vector2(40, 40)))
		wins.add_child(tile)
	# A press on the star reaches the card under it too: it follows the goal, and never
	# opens it as well. A won goal's tick is part of the card.
	var star := _star(goal)
	card.add_child(star)
	var on_star := [false]
	star.button_down.connect(func(): on_star[0] = true)
	star.button_up.connect(func(): on_star.set.call_deferred(0, false))
	_tappable.call(card, func(): if not on_star[0]: goal_opened.emit(goal.id, card), _page)
	return card

## The star at a card's top right: outlined, gold while followed, a tick once won.
func _star(goal: Dictionary) -> Button:
	var star := Button.new()
	star.name = "Track"
	star.toggle_mode = true
	star.set_pressed_no_signal(goal.tracked and not goal.done)
	star.disabled = goal.done
	star.focus_mode = Control.FOCUS_NONE if goal.done else Control.FOCUS_ALL
	star.tooltip_text = "Done" if goal.done else ("Following" if goal.tracked else "Follow")
	star.custom_minimum_size = Vector2(60, 60) # a full fingertip; the mark itself is 36 across
	star.size_flags_horizontal = Control.SIZE_SHRINK_END
	star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for key in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		star.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	star.draw.connect(func():
		var at := Vector2(star.size.x - 28.0, 26.0)
		_draw_star(star, at, 18.0, goal.tracked, goal.done)
		if star.has_focus(): star.draw_arc(at, 22.5, 0.0, TAU, 40, Color("fff1c9"), 3.0, true))
	# UI-9: a drag that starts on the star scrolls the page and follows nothing.
	star.button_down.connect(func(): _press_scroll = _page.scroll_vertical)
	star.pressed.connect(func():
		if absi(_page.scroll_vertical - _press_scroll) > SCROLL_SLOP:
			star.set_pressed_no_signal(goal.tracked)
			return
		follow_pressed.emit(goal.id))
	return star

static func _draw_star(on: Control, at: Vector2, radius: float, followed: bool, done: bool) -> void:
	if done:
		on.draw_circle(at, radius, Color("2f6b4d"))
		on.draw_arc(at, radius, 0.0, TAU, 40, DONE, 2.0, true)
		on.draw_polyline(PackedVector2Array([at + Vector2(-0.44, 0.0) * radius, at + Vector2(-0.1, 0.38) * radius, at + Vector2(0.5, -0.38) * radius]), Color("e8ffe9"), 4.0, true)
		return
	on.draw_circle(at, radius, Color("0b1519"))
	on.draw_arc(at, radius, 0.0, TAU, 40, BRASS if followed else Color("4d6168"), 2.0, true)
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.UP.rotated(i * TAU / 10.0) * radius * (0.66 if i % 2 == 0 else 0.29))
	if followed: on.draw_colored_polygon(points, GOLD)
	points.append(points[0])
	on.draw_polyline(points, GOLD if followed else Color("8b9a9b"), 1.8, true)

# ---- shared with the preview

## A picture from the page's small copies; the full art where a new goal has none yet.
static func small_art(asset: String, box: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = "Art"
	var path := ART_DIR + asset + ".png"
	if ResourceLoader.exists(path):
		picture.texture = load(path)
	elif asset.begins_with("card."):
		picture.texture = ItemAssets.slot(asset.trim_prefix("card."), "card") as Texture2D
	elif Art.has_art(asset):
		picture.texture = load(Art.path_for(asset))
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = box
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture

## A goal's progress: one pin for each time it asks, ivory once done; a goal that asks
## for more than PINS_MAX shows a bar. Its count follows.
static func progress_line(goal: Dictionary, color: Color, pin_width: float, font_size: int, gap: int) -> HBoxContainer:
	var line := _row(gap)
	var marks := Control.new()
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if goal.threshold > PINS_MAX:
		marks.name = "Bar"
		marks.custom_minimum_size = Vector2(60, 16)
		marks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var back := _box(Color("0a1418"), Color("3a5158"), 1, 8, 0)
		var fill := _box(color, color.lightened(0.35), 1, 6, 0)
		marks.draw.connect(func():
			marks.draw_style_box(back, Rect2(Vector2.ZERO, marks.size))
			if goal.progress > 0:
				marks.draw_style_box(fill, Rect2(2, 2, maxf((marks.size.x - 4.0) * goal.progress / goal.threshold, 12.0), marks.size.y - 4.0)))
	else:
		marks.name = "Pins"
		var step := pin_width + 8.0
		var height := pin_width * 1.7
		marks.custom_minimum_size = Vector2(goal.threshold * step, height)
		marks.draw.connect(func():
			for i in goal.threshold: _draw_pin(marks, Vector2(pin_width * 0.5 + 2.0 + i * step, 0.0), height, i < goal.progress, color))
	line.add_child(marks)
	var count := _text("%d/%d" % [goal.progress, goal.threshold], font_size, GOLD)
	count.name = "Count"
	line.add_child(count)
	return line

const PIN := [[0.0, 0.05], [0.03, 0.11], [0.12, 0.14], [0.22, 0.12], [0.32, 0.09], [0.42, 0.13], [0.55, 0.21], [0.68, 0.24], [0.82, 0.21], [0.95, 0.14], [1.0, 0.12]]

static func _draw_pin(on: Control, top: Vector2, height: float, lit: bool, color: Color) -> void:
	var points := PackedVector2Array()
	for at in PIN: points.append(top + Vector2(at[1], at[0]) * height)
	for i in range(PIN.size() - 1, -1, -1): points.append(top + Vector2(-PIN[i][1], PIN[i][0]) * height)
	on.draw_colored_polygon(points, Color("f6ecd8") if lit else Color("0a1418"))
	if lit: on.draw_rect(Rect2(top + Vector2(-0.11, 0.27) * height, Vector2(0.22, 0.07) * height), Color("c23a45"))
	points.append(points[0])
	on.draw_polyline(points, color if lit else Color("61767c"), 1.4, true)

## Whether a goal is met in one run or adds up across the Career, as a pill.
static func scope_chip(goal: Dictionary, font_size: int) -> Control:
	var scope: Array = SCOPES[goal.scope]
	var style := _box(Color(scope[1], 0.13), Color(scope[1], 0.65), 1, 12, 0)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 1
	style.content_margin_bottom = 2
	var chip := _panel(style)
	chip.name = "Scope"
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_child(_text(scope[0], font_size, scope[1]))
	return chip

static func _look(goal: Dictionary) -> Dictionary:
	return LOOKS.get(String(goal.league).get_slice(".", 1), LOOKS.house)

static func _text(text: String, font_size: int, color: Color, wrap := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 80
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

static func _box(fill: Color, edge: Color, border: int, radius: int, margin: int) -> StyleBoxFlat:
	var style := Art.panel_style(fill, edge, border)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style

static func _panel(style: StyleBox) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

static func _row(gap: int) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", gap)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

static func _column(gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return column
