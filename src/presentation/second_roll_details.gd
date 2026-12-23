extends ColorRect
## Read-only details of the second roll, populated only on a tap, separate from the
## animated ScorePanel so reviewing a previous bank can never bank it again.
## Owner's play notes (2026-12-16: "The rack stats page should be appropriately
## themed/stylized, not just a wall of text"): the sheet is built from the game's own
## pieces, not a text body: the ROLL 2 plaque, the standing rack in the shop's tiles
## (as the Pins view draws them), the Miss and Spare estimates as the score review's
## tally (Value, × Mult, the brass plate), the standing bonuses as item rows, the
## assumptions as a caption, and the last frame as the score review's coloured chain
## in its dark inset.
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const ScorePanel = preload("res://src/presentation/score_panel.gd")
const Slip = preload("res://src/presentation/second_roll_slip.gd")
const ItemAssets = preload("res://src/presentation/item_assets.gd")
const RACK_ROWS := [[7, 8, 9, 10], [4, 5, 6], [2, 3], [1]] # spots, the head pin nearest the player
const CAPTION := Color(0.957, 0.902, 0.804, 0.62) # ivory, quiet
const PLATE_INK := Color("1c140a")
const DARK := Color(0.03, 0.05, 0.07, 0.7)
const LOG_FONT := 18
const PORTRAIT_WIDTH := 520.0
const LANDSCAPE_WIDTH := 940.0
const MARGIN_Y := 60.0 # clear of the top bar's menu button

var make_tile: Callable # the shop's tile builder (ShopPanel._tile), as the Pins view uses it
var sheet: PanelContainer
var title_box: HBoxContainer
var body: ScrollContainer # the details: they scroll, and take focus for the keys
var content: VBoxContainer
var rack_map: VBoxContainer
var miss_total: Label
var spare_total: Label
var bonus_list: VBoxContainer
var last_log: VBoxContainer
var banked: Label
var close_button: Button
var _data: Dictionary = {}
var _last: Dictionary = {}
var _pins: Array = []

func _ready() -> void:
	name = "SecondRollDetails"
	color = UiTheme.SCRIM
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sheet = PanelContainer.new()
	sheet.name = "DetailsSheet"
	sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 20.0, 16.0))
	add_child(sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	sheet.add_child(box)
	title_box = HBoxContainer.new()
	title_box.name = "DetailsTitle"
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 0)
	box.add_child(title_box)
	body = ScrollContainer.new()
	body.name = "DetailsScroll"
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.focus_mode = FOCUS_ALL
	body.gui_input.connect(_scroll_keys)
	box.add_child(body)
	content = VBoxContainer.new()
	content.name = "Details"
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	body.add_child(content)
	# Wrapped captions settle over a frame or two: follow them.
	content.minimum_size_changed.connect(func(): if visible: _fit.call_deferred())
	close_button = Button.new()
	close_button.text = "Back to the lane"
	close_button.custom_minimum_size.y = 56
	close_button.pressed.connect(hide)
	box.add_child(close_button)
	# Keep keyboard and controller navigation on this sheet.
	for control in [body, close_button]:
		var other: NodePath = control.get_path_to(body if control == close_button else close_button)
		control.focus_next = other
		control.focus_previous = other
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			control.set_focus_neighbor(side, other)
	resized.connect(func(): if visible: _build())
	hide()

## data: RollPreview.compare's result, named by the lab (ball_name, bonus labels);
## last: the frame banked before this one, or {}; pins: the rack's ten entries
## {item_id, mod} by pin number, for the tiles' art.
func open(data: Dictionary, last: Dictionary, pins: Array = []) -> void:
	_data = data
	_last = last
	_pins = pins
	_build()
	move_to_front()
	show()
	close_button.grab_focus()
	body.scroll_vertical = 0
	_fit.call_deferred()

func _portrait() -> bool:
	return size.y >= size.x

func _width() -> float:
	return minf(size.x - 32.0, PORTRAIT_WIDTH if _portrait() else LANDSCAPE_WIDTH)

func _build() -> void:
	if _data.is_empty(): return
	for holder in [title_box, content]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	miss_total = null
	spare_total = null
	bonus_list = null
	last_log = null
	banked = null
	_title()
	var portrait := _portrait()
	var top := BoxContainer.new()
	top.name = "DetailsTop"
	top.vertical = portrait
	top.add_theme_constant_override("separation", 14 if portrait else 24)
	content.add_child(top)
	var rack_side := VBoxContainer.new()
	rack_side.name = "RackSide"
	rack_side.size_flags_vertical = SIZE_SHRINK_BEGIN # beside the estimates, at the top
	rack_side.add_theme_constant_override("separation", 6)
	top.add_child(rack_side)
	_rack(rack_side, _tile_size(portrait))
	var side := VBoxContainer.new()
	side.name = "EstimateSide"
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	top.add_child(side)
	_estimates(side)
	if not _data.bonuses.is_empty():
		_bonuses(side)
	if not _last.is_empty():
		_last_frame(content)
	sheet.custom_minimum_size.x = _width()
	_fit()

## Shrinks the sheet to its details, up to the screen, and centres it; the details
## scroll when they are taller than the room left.
func _fit() -> void:
	if not visible and _data.is_empty(): return
	var width := _width()
	body.custom_minimum_size.y = 0.0
	sheet.size = Vector2(width, 0.0)
	var fixed := sheet.get_combined_minimum_size().y
	var margin := clampf(size.y * 0.075, 12.0, MARGIN_Y) # less on a short landscape screen
	var room := maxf(size.y - 2.0 * margin - fixed, 80.0)
	body.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, room)
	sheet.size = Vector2(width, 0.0)
	sheet.size = sheet.get_combined_minimum_size()
	sheet.position = ((size - sheet.size) * 0.5).floor().max(Vector2.ZERO)

## "ROLL 2" on the dark plaque joined to the leave on an ivory pill, as the score
## review titles a frame.
func _title() -> void:
	var plaque := ScorePanel._title_pill("RollPlaque", DARK, true)
	title_box.add_child(plaque)
	plaque.add_child(_label("ROLL 2", 18, UiTheme.BRASS))
	var pill := ScorePanel._title_pill("LeavePill", UiTheme.IVORY, false)
	title_box.add_child(pill)
	var leave := _label(Slip.summary_of(_data).to_upper(), 18, Color(0.05, 0.06, 0.08))
	leave.name = "Leave"
	pill.add_child(leave)

func _tile_size(portrait: bool) -> Vector2:
	var across := floorf(clampf((_width() - 64.0 - 18.0) / 4.0 * 0.72, 44.0, 72.0)) if portrait \
		else floorf(clampf((size.y - 230.0) / 3.4, 36.0, 64.0))
	return Vector2(across, floorf(across * 0.8))

## The rack by spot: each standing pin's tile (its art and modification), a fallen
## spot dimmed. A standing bonus is ringed in brass; a pin Nudge moved, in sea-glass.
func _rack(parent: Control, tile_size: Vector2) -> void:
	rack_map = VBoxContainer.new()
	rack_map.name = "RackMap"
	rack_map.alignment = BoxContainer.ALIGNMENT_CENTER
	rack_map.add_theme_constant_override("separation", 5)
	parent.add_child(rack_map)
	var moved := int(_data.nudge.get("pin", 0)) if not _data.nudge.is_empty() else 0
	for spots in RACK_ROWS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 5)
		rack_map.add_child(row)
		for spot in spots:
			var pin := Slip.pin_at(_data, spot)
			var entry: Dictionary = _pins[pin - 1] if pin > 0 and _pins.size() >= pin and _pins[pin - 1] is Dictionary else {}
			var tile := _tile(row, "Spot_%d" % spot, entry, str(pin if pin > 0 else spot), tile_size, pin > 0)
			if pin == 0:
				tile.modulate.a = 0.28
			var ring := tile.get_node_or_null("Selected") as CanvasItem
			if ring != null and pin > 0 and (pin in _data.active or pin == moved):
				ring.visible = true
				ring.modulate = Color.WHITE if pin in _data.active else UiTheme.SEA_GLASS
	if not _data.active.is_empty():
		_caption(parent, "Ringed in brass: A standing bonus", UiTheme.BRASS)
	if moved > 0:
		_caption(parent, "Pin %d moved to spot %d." % [moved, int(_data.nudge.spot)], UiTheme.SEA_GLASS)

func _tile(parent: Control, node_name: String, entry: Dictionary, caption: String, tile_size: Vector2, standing: bool) -> Control:
	var item_id := String(entry.get("item_id", ""))
	var tile: Control
	if make_tile.is_valid():
		tile = make_tile.call(parent, node_name, item_id, String(entry.get("mod", "")), caption, tile_size, true)
		if standing and item_id.is_empty(): # no art to show: the number stands in for it
			tile.text = caption
			tile.add_theme_font_size_override("font_size", 20)
	else: # without the shop (a test's own sheet): a plain numbered tile
		tile = Button.new()
		tile.name = node_name
		tile.text = caption
		tile.custom_minimum_size = tile_size
		parent.add_child(tile)
	tile.focus_mode = FOCUS_NONE
	tile.mouse_filter = MOUSE_FILTER_IGNORE # read-only: a drag scrolls the sheet
	return tile

func _estimates(parent: Control) -> void:
	_section(parent, "Estimates")
	var row := HBoxContainer.new()
	row.name = "Outcomes"
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	if _data.sweep:
		miss_total = _outcome(row, "Miss", {}, "Clean Sweep banks 0 for any open frame.", "0", true)
	else:
		miss_total = _outcome(row, "Miss", _data.leave, "", "", false)
	spare_total = _outcome(row, "Spare", _data.spare, "Depends on how the pins fall.", "?", false)
	var line := "Automatic hook" if _data.auto_hook else "Straight"
	var said := "%s · %s, no rebound. A miss leaves the rack." % [_data.ball_name, line]
	if not _data.spare.is_empty():
		said += " The spare assumes a Clean hit."
	_caption(parent, said, CAPTION)

## One estimate as the score review's tally: Value, × Mult, the brass rule and the
## total on its brass plate. Without one, a short note and a stand-in total.
func _outcome(parent: Control, kind: String, outcome: Dictionary, note: String, stand_in: String, warn: bool) -> Label:
	var card := PanelContainer.new()
	card.name = kind + "Estimate"
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ScorePanel.inset_style(10.0))
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(_label(kind.to_upper(), 15, UiTheme.BRASS))
	if warn:
		var pill := ScorePanel._title_pill("SweepPill", ScorePanel.MULT_INK, true)
		var style := pill.get_theme_stylebox("panel") as StyleBoxFlat
		style.set_corner_radius_all(4)
		pill.size_flags_horizontal = SIZE_SHRINK_CENTER
		pill.add_child(_label("CLEAN SWEEP", 14, Color(0.05, 0.06, 0.08)))
		box.add_child(pill)
	if outcome.is_empty():
		var said := _label(note, 15, CAPTION)
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.size_flags_vertical = SIZE_EXPAND_FILL
		said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(said)
	else:
		_tally_row(box, "", outcome.value, "VALUE", ScorePanel.VALUE_INK)
		_tally_row(box, "×", outcome.mult, "MULT", ScorePanel.MULT_INK)
		var rule := ColorRect.new()
		rule.custom_minimum_size.y = 2
		rule.color = Color(UiTheme.BRASS, 0.55)
		box.add_child(rule)
	var plate := PanelContainer.new()
	plate.name = "Plate"
	plate.add_theme_stylebox_override("panel", ScorePanel.plate_style())
	box.add_child(plate)
	var total := _label(stand_in if outcome.is_empty() else ScoreLog._n(outcome.score), 26, PLATE_INK)
	total.name = "Total"
	plate.add_child(total)
	return total

## A sign, the number right-aligned, its unit in small capitals (the score review's row).
func _tally_row(parent: Control, sign_text: String, number: Variant, unit_text: String, ink: Color) -> void:
	var row := HBoxContainer.new()
	row.name = unit_text.capitalize() + "Row"
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var push := Control.new()
	push.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(push)
	row.add_child(_label(sign_text, 22, Color(UiTheme.IVORY, 0.55)))
	var shown := _label(ScoreLog._n(number), 24, ink)
	shown.name = "Number"
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(shown)
	var unit := _label(unit_text, 14, Color(ink, 0.7))
	unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	unit.custom_minimum_size.x = 44
	unit.size_flags_vertical = SIZE_SHRINK_END
	row.add_child(unit)

## The bonuses the standing pins pay: each Item's art, its name, and the pin it rides.
func _bonuses(parent: Control) -> void:
	_section(parent, "Standing bonuses")
	bonus_list = VBoxContainer.new()
	bonus_list.name = "Bonuses"
	bonus_list.add_theme_constant_override("separation", 6)
	parent.add_child(bonus_list)
	for bonus in _data.bonuses:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		bonus_list.add_child(row)
		var art := TextureRect.new()
		art.texture = ItemAssets.slot(String(bonus.id), "icon") as Texture2D
		art.custom_minimum_size = Vector2(32, 32)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(art)
		var named := _label(String(bonus.label), 18, UiTheme.IVORY)
		named.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		named.size_flags_horizontal = SIZE_EXPAND_FILL
		named.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(named)
		if int(bonus.position) > 0:
			var chip := ScorePanel._title_pill("PinChip", DARK, true)
			(chip.get_theme_stylebox("panel") as StyleBoxFlat).set_corner_radius_all(4)
			chip.add_child(_label("PIN %d" % int(bonus.position), 14, UiTheme.BRASS))
			row.add_child(chip)

## The frame banked before this one: its FRAME plaque and mark, the banked plate,
## and its score chain as the score review shows it.
func _last_frame(parent: Control) -> void:
	_section(parent, "Last frame")
	var head := HBoxContainer.new()
	head.name = "LastFrameHead"
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 12)
	parent.add_child(head)
	var parts := String(_last.get("title", "")).split(" — ", false, 1)
	if parts.size() == 2:
		var joined := HBoxContainer.new()
		joined.add_theme_constant_override("separation", 0)
		head.add_child(joined)
		var plaque := ScorePanel._title_pill("FramePlaque", DARK, true)
		plaque.add_child(_label(parts[0].to_upper(), 16, UiTheme.BRASS))
		joined.add_child(plaque)
		var ink: Color = {"Strike": Color(1.0, 0.85, 0.35), "Spare": ScorePanel.VALUE_INK}.get(parts[1], UiTheme.IVORY)
		var mark := ScorePanel._title_pill("MarkPill", ink, false)
		mark.add_child(_label(parts[1].to_upper(), 16, Color(0.05, 0.06, 0.08)))
		joined.add_child(mark)
	var plate := PanelContainer.new()
	plate.name = "BankedPlate"
	plate.size_flags_vertical = SIZE_SHRINK_CENTER
	plate.add_theme_stylebox_override("panel", ScorePanel.plate_style())
	head.add_child(plate)
	banked = _label("%s BANKED" % ScoreLog._n(_last.banked), 16, PLATE_INK)
	banked.name = "Banked"
	plate.add_child(banked)
	var inset := PanelContainer.new()
	inset.name = "LastFrameChain"
	inset.add_theme_stylebox_override("panel", ScorePanel.inset_style(8.0))
	parent.add_child(inset)
	last_log = VBoxContainer.new()
	last_log.add_theme_constant_override("separation", 0)
	inset.add_child(last_log)
	for step in _last.get("steps", []):
		var line := ScorePanel.chain_button(step)
		ScorePanel.style_chain(line, LOG_FONT)
		last_log.add_child(line)

## A small-capitals heading between two hairline brass rules.
func _section(parent: Control, text: String) -> void:
	var row := HBoxContainer.new()
	row.name = text.to_pascal_case() + "Heading"
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	for side in 2:
		var rule := ColorRect.new()
		rule.custom_minimum_size.y = 1
		rule.color = Color(UiTheme.BRASS, 0.4)
		rule.size_flags_horizontal = SIZE_EXPAND_FILL
		rule.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(rule)
		if side == 0:
			row.add_child(_label(text.to_upper(), 15, UiTheme.BRASS))

func _caption(parent: Control, text: String, ink: Color) -> void:
	var said := _label(text, 15, ink)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(said)

func _label(text: String, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	return label

## The keys scroll the details; at either end they move on to the button.
func _scroll_keys(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed("ui_down", true): step = 48
	elif event.is_action_pressed("ui_up", true): step = -48
	elif event.is_action_pressed("ui_page_down", true): step = int(body.size.y * 0.8)
	elif event.is_action_pressed("ui_page_up", true): step = -int(body.size.y * 0.8)
	if step == 0: return
	var bar := body.get_v_scroll_bar()
	var end := bar.max_value - bar.page
	if (step > 0 and body.scroll_vertical >= end - 1.0) or (step < 0 and body.scroll_vertical <= 0):
		return
	body.scroll_vertical += step
	body.accept_event()

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not sheet.get_rect().has_point(event.position):
		hide()
		accept_event()
