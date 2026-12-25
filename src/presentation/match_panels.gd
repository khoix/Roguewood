extends Control
## UI-2: the approved match screen (docs/art/ui/UI-A1.md, "Wave 10 layout revision —
## UI-A1-C"). Computes the screen regions for both orientations and owns the
## panels that only show information: the score slip, the rival panel and the
## Charms row, plus the two fold toggles that narrow landscape screens use.
## A view only: the lab supplies every value.
const SecondRollSlip = preload("res://src/presentation/second_roll_slip.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const ItemAssets = preload("res://src/presentation/item_assets.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const MARGIN := 24.0
const FLANK := 0.19 # of the screen width, landscape
const FLANK_MIN := 240.0 # below this, or under 1.5:1, landscape folds
const FOLD_ASPECT := 1.5
const PORTRAIT_MARGIN := 12.0
const BALL_AT := 0.667 # of the lane region's height
const BALL_AT_PORTRAIT := 0.76
const INK := Color("101820")
## W19-13 (owner's phone check, 2026-12-17: "show the run score so far"; look E without
## the pill colours): the slip is a scoresheet: the run score, then this match's frame
## boxes, each with its mark (X, /, the pins down) and its banked points.
const SLIP_BROWN := Color("6b4f2a")
const SLIP_PAPER := Color("fbf1dc")
const SLIP_RUST := Color("993d12")
## UI-5: the session menu button. UI-8 (owner's play notes, 2026-11-15): it sits
## inside the top bar's top-right corner, so the bar spans the screen; the bar's top
## row keeps MENU_ROOM clear for it (DivisionHud.menu_room).
const MENU_PORTRAIT := Vector2(52, 44)
const MENU_LANDSCAPE := Vector2(56, 48)
const MENU_INSET := Vector2(10, 8) # from the bar's top-right corner
const MENU_GAP := 8.0
const LANDSCAPE_TOP := 16.0

signal fold_changed

var slip: PanelContainer
var slip_card: BoxContainer # the run score, then the frame boxes (W19-13)
var slip_heading: Label # "SCORE" above the total (landscape, three frames)
var slip_word: VBoxContainer # SCORE, left of the total (portrait, two frames)
var slip_score: BoxContainer
var slip_total: Label
var slip_frames: HBoxContainer
var _slip_args: Dictionary = {} # the last show_slip, redrawn when the layout changes
var _slip_drawn := ""
var second_roll: SecondRollSlip
var rival: PanelContainer
var rival_portrait: TextureRect
var rival_text: Label
var charms: PanelContainer
var charm_icons: HFlowContainer
var charm_count: Label
var charm_heading: Label
var charm_head: BoxContainer
## Portrait's Charm rail leaves while a frame is reviewed: the hand and the review
## take the whole screen below the info row then (the lab sets this before apply).
var rail_hidden := false
## W21-4: on a sideways screen that is not a wide phone's, the Larger Text review needs the
## details' side too (the lab sets this before apply).
var details_hidden := false
var practice := false # UI-39: How to Play's practice lane (no rival, no Charms)
const RAIL_WIDTH := 52.0
var _charm_frame: StyleBox
var _charm_plate: StyleBoxFlat
var fold_bar: PanelContainer
var hand_toggle: Button
var details_toggle: Button
var show_hand := false
var show_details := false
var regions: Dictionary = {}

func _ready() -> void:
	name = "MatchPanels"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip = _panel("ScoreSlip", "slip")
	_build_slip_card()
	second_roll = SecondRollSlip.new()
	slip.add_child(second_roll)
	rival = _panel("RivalPanel", "panel")
	var rival_row := HBoxContainer.new()
	rival_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rival_row.add_theme_constant_override("separation", 8)
	rival.add_child(rival_row)
	rival_portrait = TextureRect.new()
	rival_portrait.name = "RivalPortrait"
	rival_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rival_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rival_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rival_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rival_row.add_child(rival_portrait)
	rival_text = _text(rival_row, "RivalText", UiTheme.IVORY)
	rival.gui_input.connect(_on_rival_input)
	# The Charms: a heading with the slot count, then the identities, which wrap to
	# the room they have (rows in landscape's panel, one column in portrait's rail).
	charms = _panel("CharmsRow", "panel")
	_charm_frame = charms.get_theme_stylebox("panel")
	_charm_plate = StyleBoxFlat.new()
	_charm_plate.bg_color = Color(0.06, 0.09, 0.12, 0.6)
	_charm_plate.set_corner_radius_all(8)
	_charm_plate.set_content_margin_all(4)
	var charm_col := VBoxContainer.new()
	charm_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	charm_col.add_theme_constant_override("separation", 6)
	charms.add_child(charm_col)
	charm_head = BoxContainer.new()
	charm_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	charm_head.add_theme_constant_override("separation", 2)
	charm_col.add_child(charm_head)
	var heading := Label.new()
	charm_heading = heading
	heading.text = "CHARMS"
	heading.add_theme_color_override("font_color", UiTheme.BRASS)
	heading.add_theme_font_size_override("font_size", 18)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	charm_head.add_child(heading)
	charm_count = Label.new()
	charm_count.name = "CharmCount"
	charm_count.add_theme_font_size_override("font_size", 18)
	charm_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	charm_head.add_child(charm_count)
	# UI-47: a tap on the rail opens a Charm's quick view (ThrowLab resolves which).
	charms.mouse_filter = Control.MOUSE_FILTER_STOP
	charms.gui_input.connect(_on_charms_input)
	charm_icons = HFlowContainer.new()
	charm_icons.name = "CharmIcons"
	charm_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	charm_icons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	charm_icons.add_theme_constant_override("h_separation", 8)
	charm_icons.add_theme_constant_override("v_separation", 6)
	charm_col.add_child(charm_icons)
	fold_bar = _panel("FoldBar", "hud")
	fold_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	var fold_row := HBoxContainer.new()
	fold_bar.add_child(fold_row)
	hand_toggle = Button.new()
	hand_toggle.name = "HandToggle"
	hand_toggle.custom_minimum_size = Vector2(180, 48)
	hand_toggle.pressed.connect(func():
		show_hand = not show_hand
		show_details = false
		fold_changed.emit())
	fold_row.add_child(hand_toggle)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fold_row.add_child(spacer)
	details_toggle = Button.new()
	details_toggle.name = "DetailsToggle"
	details_toggle.text = "Slip · Rival · Charms"
	details_toggle.custom_minimum_size = Vector2(300, 48)
	details_toggle.pressed.connect(func():
		show_details = not show_details
		show_hand = false
		fold_changed.emit())
	fold_row.add_child(details_toggle)

func _panel(node_name: String, kind: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UiTheme.frame(kind, 14.0, 6.0))
	add_child(panel)
	return panel

func _text(parent: Control, node_name: String, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_FILL # Labels default to shrink-center
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

## The screen regions for a lab of `screen` size. Portrait: a two-row top bar, the
## slip and rival chips, the Charms row, the lane, and the hand at the thumbs.
## Landscape: a one-row top bar, the hand flank and the details flank (mirrored for
## left-handed play), folding into a second bar row when the screen is narrow.
## `compact` is the roll view (UI-3): while the ball rolls and the frame scores, the
## hand and details leave and the top bar shrinks to one slim line.
## Where the shell puts the session menu button (UI-5); the top bar stops short of it.
static func menu_rect(screen: Vector2) -> Rect2:
	if screen.y >= screen.x:
		return Rect2(screen.x - PORTRAIT_MARGIN - MENU_INSET.x - MENU_PORTRAIT.x, PORTRAIT_MARGIN + MENU_INSET.y, MENU_PORTRAIT.x, MENU_PORTRAIT.y)
	return Rect2(screen.x - MARGIN - MENU_INSET.x - MENU_LANDSCAPE.x, LANDSCAPE_TOP + MENU_INSET.y + 2.0, MENU_LANDSCAPE.x, MENU_LANDSCAPE.y)

## Width the bar's top row keeps clear at its right end for the button.
static func menu_room(screen: Vector2) -> float:
	return (MENU_PORTRAIT.x if screen.y >= screen.x else MENU_LANDSCAPE.x) + MENU_GAP

## `bar_extra`: added height for portrait's top bar when its rule badge takes two
## lines (a champion's two rules); everything below moves down with it.
static func compute(screen: Vector2, left_handed: bool, hand_height: float, compact: bool = false, bar_extra: float = 0.0) -> Dictionary:
	var w := screen.x
	var h := screen.y
	var r := {"portrait": h >= w, "fold": false, "left_handed": left_handed, "compact": compact}
	if r.portrait:
		# UI-3 (owner phone trial, 2026-11-08): narrow margins, a two-row bar, one
		# info row (slip, rival, Charms), the lane, and the fanned hand at the thumbs.
		# The prompt sits above the hand, out of the pins' way.
		var m := PORTRAIT_MARGIN
		# UI-5: the bar starts at the top (the session buttons are one menu button
		# at its right), so the lane gains the row they took.
		var bar_w := w - 2 * m # the menu button is inside the bar (UI-8)
		# W21-4: Larger Text gives the bar, the info row and the rail the room its sizes need.
		var bar_h: float = UiTheme.pick(100.0, 118.0) + bar_extra
		var info_h: float = UiTheme.pick(56.0, 78.0)
		var rail_w: float = UiTheme.pick(RAIL_WIDTH, RAIL_WIDTH + 18.0)
		r.top_bar = Rect2(m, m, bar_w, bar_h)
		var row_y := m + bar_h + 8.0
		# The row is the slip and the rival; the Charms are a rail down the lane's
		# right flank, where six of them fit (in the row, three ran off the screen).
		var slip_w := floorf((w - 2 * m - 8) * 0.52)
		r.slip = Rect2(m, row_y, slip_w, info_h)
		r.rival = Rect2(m + slip_w + 8, row_y, w - 2 * m - 8 - slip_w, info_h)
		r.charms = Rect2(w - m - rail_w, row_y + info_h + 8.0, rail_w, 0) # as tall as its Charms
		r.hand = Rect2(m, h - m - hand_height, w - 2 * m, hand_height)
		r.lane = Rect2(m, row_y + info_h + 8.0, w - 2 * m, r.hand.position.y - 16.0 - row_y - info_h)
		r.prompt = Rect2(m, r.hand.position.y - 8, w - 2 * m, 0) # bottom edge
		r.kit = Rect2(m, row_y + info_h + 12.0, 64, 0)
		r.bubble = Rect2(m, row_y, w - 2 * m, 0)
		r.corridor = Rect2(w * 0.3, r.lane.position.y, w * 0.4, r.lane.size.y)
		if compact:
			r.top_bar = Rect2(m, m, bar_w, 60) # tall enough for the menu button inside it
			r.prompt = Rect2(m, h - 16, w - 2 * m, 0)
	else:
		var side := floorf(w * FLANK)
		r.fold = w / h < FOLD_ASPECT or side < FLANK_MIN
		r.top_bar = Rect2(MARGIN, LANDSCAPE_TOP, w - 2 * MARGIN, 68)
		var top := LANDSCAPE_TOP + 84.0
		if r.fold:
			r.fold_bar = Rect2(MARGIN, LANDSCAPE_TOP + 72.0, w - 2 * MARGIN, 68)
			top = LANDSCAPE_TOP + 156.0
			side = maxf(side, floorf(w * 0.27))
		var hand_x := w - MARGIN - side if left_handed else MARGIN
		var detail_x := MARGIN if left_handed else w - MARGIN - side
		r.hand = Rect2(hand_x, top, side, h - top - MARGIN)
		r.slip = Rect2(detail_x, top, side, 148)
		r.rival = Rect2(detail_x, top + 164, side, 142)
		r.charms = Rect2(detail_x, top + 322, side, 136)
		r.details = Rect2(detail_x, top, side, h - top - MARGIN)
		if UiTheme.large: _large_flanks(r, w, h, left_handed)
		top = r.hand.position.y
		side = r.hand.size.x
		detail_x = r.rival.position.x
		r.lane = Rect2(MARGIN, top, w - 2 * MARGIN, h - top - MARGIN)
		r.corridor = Rect2(w * 0.32, top, w * 0.36, h - top - MARGIN)
		var inner := MARGIN + side + 16
		r.prompt = Rect2(inner, h - MARGIN, w - 2 * inner, 0) # bottom edge, between the flanks
		r.kit = Rect2(inner, top, 64, 0)
		r.bubble = Rect2(detail_x, r.rival.position.y, r.rival.size.x, 0)
	# Portrait puts the ball lower (UI-3) so the pins clear the info row on short screens.
	r.ball_y = r.lane.position.y + r.lane.size.y * (BALL_AT_PORTRAIT if r.portrait else BALL_AT)
	return r

## E18-C49: where the weathervane stands, always on the left: down the lane's left flank in
## portrait, across from the Charm rail; in landscape at the top, beside whichever of
## `columns` (the hand, the slip) shows on the left.
static func vane_at(layout: Dictionary, columns: Array) -> Vector2:
	if layout.portrait:
		return Vector2(PORTRAIT_MARGIN, layout.charms.position.y)
	var clear := MARGIN
	for column: Control in columns:
		var taken := column.get_global_rect()
		if column.is_visible_in_tree() and taken.get_center().x < layout.lane.get_center().x:
			clear = maxf(clear, taken.end.x + 12.0)
	return Vector2(clear, layout.lane.position.y)

## W21-4: sideways with Larger Text, everything stays on the screen (no fold): a wider
## hand whose cards can show their effects, and the slip in one row so that the rival
## and the Charms fit under it.
const LARGE_HAND := 306.0
const LARGE_DETAILS := 270.0
static func _large_flanks(r: Dictionary, w: float, h: float, left_handed: bool) -> void:
	r.fold = false
	r.erase("fold_bar")
	var top := LANDSCAPE_TOP + 78.0
	var x := MARGIN if left_handed else w - MARGIN - LARGE_DETAILS
	r.hand = Rect2(w - MARGIN - LARGE_HAND if left_handed else MARGIN, top, LARGE_HAND, h - top - 12.0)
	r.slip = Rect2(x, top, LARGE_DETAILS, 96)
	r.rival = Rect2(x, top + 104, LARGE_DETAILS, 150)
	r.charms = Rect2(x, top + 262, LARGE_DETAILS, 150)
	r.details = Rect2(x, top, LARGE_DETAILS, h - top - 12.0)

func _large_text_changed() -> void:
	_slip_drawn = ""

## Places the panels for `layout` (compute()); `playing` hides them outside a match.
func apply(layout: Dictionary, playing: bool) -> void:
	regions = layout
	var fold: bool = layout.fold
	fold_bar.visible = playing and fold and not practice # UI-39: no hand or details to fold
	if fold:
		_place(fold_bar, layout.fold_bar)
	var details_shown: bool = playing and (not fold or show_details) and not layout.get("compact", false) and not details_hidden
	var portrait: bool = layout.portrait
	charms.add_theme_stylebox_override("panel", _charm_plate if portrait else _charm_frame)
	charm_head.vertical = portrait
	charm_heading.text = "Charms" if portrait else "CHARMS"
	charm_heading.add_theme_font_size_override("font_size", UiTheme.pick(13, 18) if portrait else UiTheme.pick(18, 22))
	charm_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
	charm_count.add_theme_font_size_override("font_size", UiTheme.pick(16 if portrait else 18, 23))
	charm_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_RIGHT
	for pair in [[slip, "slip"], [rival, "rival"], [charms, "charms"]]:
		pair[0].visible = details_shown
		_place(pair[0], layout[pair[1]])
	if portrait:
		charms.visible = details_shown and not rail_hidden
	if practice: # UI-39: the practice lane has no rival and no Charms
		rival.visible = false
		charms.visible = false
	if _strip is FlowContainer:
		_strip.alignment = FlowContainer.ALIGNMENT_CENTER if portrait else FlowContainer.ALIGNMENT_BEGIN
	rival_portrait.custom_minimum_size = Vector2.ONE * (UiTheme.pick(34, 48) if portrait else 64)
	rival_text.add_theme_font_size_override("font_size", UiTheme.pick(15 if portrait else 18, 21))
	rival_text.max_lines_visible = UiTheme.pick(2, 3) if portrait else 4
	rival.mouse_filter = Control.MOUSE_FILTER_STOP if UiTheme.large and portrait else Control.MOUSE_FILTER_IGNORE
	_draw_slip() # a rotation redraws the slip for its new room
	_fit_rival()

## W21-4: the largest of Larger Text's sizes at which the rival's lines all show.
func _fit_rival() -> void:
	if not UiTheme.large or not regions.has("rival"): return
	var room: float = regions.rival.size.x - rival.get_theme_stylebox("panel").get_minimum_size().x
	if rival_portrait.visible: room -= rival_portrait.custom_minimum_size.x + rival_text.get_parent().get_theme_constant("separation")
	for px in range(21, UiTheme.floor_px() - 1, -1):
		rival_text.add_theme_font_size_override("font_size", px)
		var lines := 0
		for line in rival_text.text.split("\n"): lines += CardView.text_lines(line, px, room)
		if lines <= rival_text.max_lines_visible: return

func _place(control: Control, rect: Rect2) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position
	control.size = rect.size
	control.custom_minimum_size = rect.size

## The run score so far and the current match's frames: `marks` and `points` are the
## banked frames' marks and points (DivisionRun.match_marks, match_points), `per` the
## match's frames. A second roll's preview takes the slip's place while it is aimed.
func show_slip(total: int, marks: Array, points: Array, per: int, preview: Dictionary = {}) -> void:
	second_roll.show_preview(preview)
	slip_card.visible = preview.is_empty()
	_slip_args = {"total": total, "marks": marks.duplicate(), "points": points.duplicate(), "per": maxi(per, 1)}
	_draw_slip()

func _build_slip_card() -> void:
	slip_card = BoxContainer.new()
	slip_card.name = "SlipCard"
	slip_card.alignment = BoxContainer.ALIGNMENT_CENTER
	slip_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip_card.add_theme_constant_override("separation", 8)
	slip.add_child(slip_card)
	var score := BoxContainer.new()
	score.name = "RunScore"
	score.alignment = BoxContainer.ALIGNMENT_CENTER
	score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip_card.add_child(score)
	slip_score = score
	slip_heading = _slip_label("RunScoreHeading", SLIP_BROWN)
	slip_heading.text = "SCORE"
	score.add_child(slip_heading)
	# Owner's play notes (2026-12-17): SCORE alone, centred beside the total.
	slip_word = VBoxContainer.new()
	slip_word.name = "RunScoreWord"
	slip_word.alignment = BoxContainer.ALIGNMENT_CENTER
	slip_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip_word.add_theme_constant_override("separation", -4)
	score.add_child(slip_word)
	var word := _slip_label("Score", SLIP_BROWN)
	word.text = "SCORE"
	slip_word.add_child(word)
	slip_total = _slip_label("RunScoreTotal", INK)
	score.add_child(slip_total)
	slip_frames = HBoxContainer.new()
	slip_frames.name = "FrameBoxes"
	slip_frames.alignment = BoxContainer.ALIGNMENT_CENTER
	slip_frames.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip_frames.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slip_card.add_child(slip_frames)

func _slip_label(node_name: String, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

## One frame's box: paper with a brown rule, the mark at its top right, the points below.
func _frame_box() -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "Frame%d" % (slip_frames.get_child_count() + 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(1)
	box.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(column)
	column.add_child(_slip_label("Mark", SLIP_BROWN))
	column.add_child(_slip_label("Points", INK))
	slip_frames.add_child(box)
	return box

## Draws the slip for its room: portrait puts the run score left of the boxes,
## landscape above them; numbers shrink to fit (a long run total, a big frame).
func _draw_slip() -> void:
	if _slip_args.is_empty() or not regions.has("slip"): return
	var portrait: bool = regions.get("portrait", true)
	var room: Vector2 = regions.slip.size - slip.get_theme_stylebox("panel").get_minimum_size()
	var key := str([_slip_args, portrait, room])
	if key == _slip_drawn: return
	_slip_drawn = key
	var per: int = _slip_args.per
	var marks: Array = _slip_args.marks
	var points: Array = _slip_args.points
	# Portrait with two frames: SCORE, vertically centred left of the total, then the boxes, all
	# centred and bigger (owner's play note, 2026-12-17). Three frames need the room:
	# SCORE goes back above the total. Landscape stacks the score above the boxes.
	# Larger Text (W21-4) keeps that row in both orientations, with SCORE above the total.
	var lg := UiTheme.large
	var side := (portrait and per <= 2) or lg
	var gap := 4.0 if side else (2.0 if portrait else 8.0)
	var box := Vector2(62 if portrait else 66, 60) if lg else (Vector2(50, 42) if side else (Vector2(42, 42) if portrait else Vector2(64, 64)))
	var word_size := 20 if lg else 14
	var word_w := 0.0
	if side:
		word_w = slip_heading.get_theme_font("font").get_string_size("SCORE", HORIZONTAL_ALIGNMENT_LEFT, -1, word_size).x
	var card_gap := 10.0 if side else 8.0
	# Portrait keeps at least 90 px for the run score beside the boxes.
	var box_room := (room.x - card_gap - maxf(90.0, word_w + (12.0 if lg else 60.0))) if portrait or lg else room.x
	box.x = minf(box.x, floorf((box_room - gap * (per - 1)) / per))
	slip_card.vertical = not portrait and not lg
	slip_card.add_theme_constant_override("separation", int(card_gap))
	slip_frames.add_theme_constant_override("separation", int(gap))
	slip_score.vertical = not side or lg
	slip_score.add_theme_constant_override("separation", -8 if lg else (8 if side else -4))
	slip_heading.visible = not side
	slip_word.visible = side
	slip_heading.add_theme_font_size_override("font_size", 12 if portrait else 16)
	slip_word.get_node("Score").add_theme_font_size_override("font_size", word_size)
	slip_total.text = _n(_slip_args.total)
	var score_room := (room.x - card_gap - (box.x * per + gap * (per - 1)) - (word_w + 8.0 if side else 0.0)) if portrait else room.x
	if lg: score_room = room.x - card_gap - (box.x * per + gap * (per - 1))
	_fit(slip_total, 34 if lg else (32 if side else (26 if portrait else 38)), score_room)
	while slip_frames.get_child_count() < per:
		_frame_box()
	for i in slip_frames.get_child_count():
		var cell: PanelContainer = slip_frames.get_child(i)
		cell.visible = i < per
		if i >= per: continue
		var played := i < marks.size()
		var style: StyleBoxFlat = cell.get_theme_stylebox("panel")
		style.bg_color = SLIP_PAPER if played else Color(SLIP_PAPER, 0.0)
		style.border_color = Color(SLIP_BROWN, 1.0 if played else 0.45)
		cell.custom_minimum_size = box
		var column: VBoxContainer = cell.get_node("Column")
		column.add_theme_constant_override("separation", -4)
		var mark: Label = column.get_node("Mark")
		var pts: Label = column.get_node("Points")
		mark.text = String(marks[i]) if played else str(i + 1)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if played else HORIZONTAL_ALIGNMENT_CENTER
		mark.add_theme_color_override("font_color", (SLIP_RUST if mark.text in ["X", "/"] else SLIP_BROWN) if played else Color(SLIP_BROWN, 0.5))
		pts.text = _n(points[i]) if played and i < points.size() else "" # a save from before W19-13 kept only marks
		mark.add_theme_font_size_override("font_size", 20 if lg else (14 if side else (13 if portrait else 18)))
		_fit(pts, 28 if lg else (22 if side else (20 if portrait else 28)), box.x - 4.0)

## Sets `label`'s font size to `size`, or smaller until its text fits `width`.
func _fit(label: Label, size: int, width: float) -> void:
	var font := label.get_theme_font("font")
	while size > 9 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	label.add_theme_font_size_override("font_size", size)

## The match's rival and rule; practice and early matches name the boss to come.
## The rival's latest line (show_quote) follows in landscape.
var _portrait_for := "" # PERF-8: the rival whose portrait is shown
func show_rival(rival_entry: Dictionary, rule_line: String, boss_now: bool) -> void:
	if rival_entry.is_empty():
		rival_text.text = "Practice · No rival"
		rival_portrait.texture = null
		rival_portrait.visible = false
		_portrait_for = ""
		return
	# PERF-8 (the owner's phone log, 2026-12-06: "hud 80 ms" at most frame ends and
	# shops): the portrait is set when the rival changes. Set at every refresh, it put
	# the full-size art back over Low texture detail's copy, and once that art had been
	# freed, loaded the rival's sheet again from the pack.
	var portrait_for := String(rival_entry.get("id", ""))
	if portrait_for != _portrait_for:
		_portrait_for = portrait_for
		rival_portrait.texture = RivalArt.portrait(portrait_for, "entrance")
	rival_portrait.visible = rival_portrait.texture != null
	var name_line: String = rival_entry.get("name", "")
	if regions.get("portrait", true):
		rival_text.text = "%s\n%s" % [name_line, rule_line] if boss_now else "Next boss\n%s" % name_line
	else:
		rival_text.text = "%s\n%s" % [name_line, rule_line] if boss_now else "BOSS AHEAD\n%s\n%s" % [name_line, rule_line]
		if not quote.is_empty() and boss_now:
			rival_text.text += "\n“%s”" % quote
	_fit_rival()

var quote := ""
## The rival's latest spoken line (E12 reactions).
func show_quote(line: String) -> void:
	quote = line

## The equipped Charms in slot order (left to right), with the slot count.
func show_charms(item_ids: Array, slots: int, names: Dictionary) -> void:
	if charm_icons.get_meta("ids", []) != item_ids:
		charm_icons.set_meta("ids", item_ids.duplicate())
		for child in charm_icons.get_children():
			charm_icons.remove_child(child)
			child.queue_free()
		for id in item_ids:
			var art := ItemAssets.slot(id, "icon") as Texture2D
			if art == null:
				# No identity art (lab fixtures): the Charm's name stands in.
				var tag := Label.new()
				tag.name = "Charm_" + String(id).replace(".", "_")
				tag.text = names.get(id, id)
				tag.add_theme_font_size_override("font_size", 14)
				tag.clip_text = true # portrait's rail is narrow; a fixture's name is cut, not the rail widened
				tag.custom_minimum_size = Vector2(RAIL_WIDTH - 8.0, 0)
				tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
				charm_icons.add_child(tag)
				continue
			var icon := TextureRect.new()
			icon.name = "Charm_" + String(id).replace(".", "_")
			icon.texture = art
			icon.tooltip_text = names.get(id, id)
			icon.custom_minimum_size = Vector2(32, 32)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			charm_icons.add_child(icon)
	charm_count.text = "%d/%d" % [item_ids.size(), slots]

## Seats Codex's equipment art strip (kit and Charm identities) in the Charms row;
## this row's own name tags then stand in only for Charms without identity art.
func host_equipment_strip(strip: Control) -> void:
	strip.get_parent().remove_child(strip)
	charm_icons.get_parent().set_meta("hosts_equipment_strip", true)
	charm_icons.get_parent().add_child(strip)
	charm_icons.get_parent().move_child(strip, charm_icons.get_index())
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip = strip

var _strip: Control

func _process(_delta: float) -> void:
	if _strip != null:
		charm_icons.visible = _strip.get_child_count() == 0
	if regions.get("portrait", false) and charms.visible:
		# The rail is as tall as its Charms and hangs from the row's right end.
		charms.reset_size()
		charms.position.x = regions.charms.end.x - charms.size.x

## Controls that take touches (the lab never starts a throw over them).
func blocking_controls() -> Array:
	var blocks := [fold_bar, charms]
	if second_roll.visible: blocks.append(slip)
	if _rival_opens_rules(): blocks.append(rival)
	return blocks

## W21-4: upright with Larger Text the bar has no room for the rule badge, and the
## panel under it names the boss anyway, so a tap on that panel opens the rules.
signal rival_tapped
func _rival_opens_rules() -> bool:
	return UiTheme.large and rival.visible and bool(regions.get("portrait", false))

func _on_rival_input(event: InputEvent) -> void:
	if not _rival_opens_rules(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		rival_tapped.emit()

## UI-47 (owner, 2026-11-24): a tap (not a drag) on the Charm rail, in global
## coordinates; ThrowLab finds the Charm under it and opens its quick view.
signal charms_tapped(at: Vector2)
var _press_at := Vector2.INF
func _on_charms_input(event: InputEvent) -> void:
	var pressed: bool
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION: return # the touch itself counts
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT: pressed = event.pressed
	elif event is InputEventScreenTouch: pressed = event.pressed
	else: return
	var at: Vector2 = charms.get_global_transform() * event.position
	if pressed:
		_press_at = at
	elif _press_at != Vector2.INF and _press_at.distance_to(at) < 16.0:
		_press_at = Vector2.INF
		charms_tapped.emit(at)
	charms.accept_event()

## The rail's pieces under a global point: [node, its global rect], or [] (the art
## strip's tiles, else this row's own icons and name tags).
func charm_piece_at(at: Vector2) -> Array:
	var holders: Array = []
	if _strip != null and _strip.visible: holders.append(_strip)
	holders.append(charm_icons)
	for holder in holders:
		for piece in holder.get_children():
			if piece is Control and piece.visible and piece.get_global_rect().has_point(at):
				return [piece, piece.get_global_rect()]
	return []

static func _n(number: Variant) -> String:
	return preload("res://src/rules/score_log.gd")._n(number)
