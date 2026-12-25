extends Control
## UI-53 (owner, 2026-12-01: "Change the inspection button in the card section to
## 'Pins'. This should let you see the same pins overview that you get in the shop,
## but static. Should also show reserves. And let you tap them to get a detailed
## description."). A read-only sheet over the match: the rack map in the shop's
## triangle (the shop's own tiles, art and modification badges), the reserve slots,
## and the description of the pin tapped. Nothing here changes the run.
## Shop play notes (owner, 2026-12-06: "when player taps the visual pins, open the pin
## view window and let them modify and manage pins"): opened from the shop's Payout &
## Rack slip, the same sheet manages the pins (`manage`): Move swaps the selected pin
## with the next place tapped (rack or reserve, design §"Rack editing"), Sell opens
## its sale. The lab applies both; this view only asks.
## PIN-PICK (owner, 2026-12-09: "no feature should ever use this format of selecting a
## pin again unless explicitly requested. If a pin needs to be selected from the rack,
## use the pin view and modify it as needed"): `open_pick` asks a question over the
## same rack map. Only the places the question allows can be tapped; the others are
## dimmed. A tap rings the pin and reads it; Choose answers with that place. Close
## (or the scrim, or Cancel on the keys) is the question's Cancel.
signal closed
signal swap_requested(from_tile: String, to_tile: String)
signal sell_requested(tile_name: String)
signal picked(tile_name: String) # PIN-PICK: Choose, with the ringed place
signal pick_cancelled

const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const RulesText = preload("res://src/presentation/rules_text.gd")
const RACK_ROWS := [[7, 8, 9, 10], [4, 5, 6], [2, 3], [1]]

var make_tile: Callable # the shop's tile builder (ShopPanel._tile)
var sheet: PanelContainer
var title: Label
var rack_map: VBoxContainer
var body: BoxContainer # the rack beside its description in landscape, above it in portrait
var side: VBoxContainer
var reserves_row: HFlowContainer
var detail: RulesText # UI-57: the pin's rules, read as parts
var close_button: Button
var actions: HBoxContainer
var move_button: Button
var sell_button: Button
var choose_button: Button # PIN-PICK
var allow_sales := true
var manage := false
var picking := false # PIN-PICK: a question is open
var _allowed: Array = [] # PIN-PICK: the tile names the question accepts
var _source := "" # PIN-PICK: the pin a second question moves
var _asked: Array = [] # G28: the open question as asked, to ask it again when the phone turns
var _misfits := 0 # frames in a row the sheet has not fitted its content
var _texts: Dictionary = {} # tile name -> its description
var _entries: Dictionary = {} # tile name -> its entry (manage: item_id, sellable, value)
var _selected := ""
var _moving := "" # manage: the tile whose pin is being moved
var _tiles: Array[Button] = []

func _ready() -> void:
	name = "PinsView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP # the lane under it takes no touch
	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = UiTheme.SCRIM
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.gui_input.connect(func(event): if _released(event): close())
	add_child(scrim)
	sheet = PanelContainer.new()
	sheet.name = "PinsSheet"
	sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 20.0, 16.0))
	add_child(sheet)
	# The tiles and the wrapped description settle over a frame or two: follow them.
	resized.connect(_on_turned)
	sheet.minimum_size_changed.connect(func(): if visible: _fit.call_deferred())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	sheet.add_child(box)
	title = _label(box, "PinsTitle", 26, "Your Pins")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # a question can be two lines
	body = BoxContainer.new()
	body.name = "PinsBody"
	body.vertical = true
	body.add_theme_constant_override("separation", 12)
	box.add_child(body)
	rack_map = VBoxContainer.new()
	rack_map.name = "RackMap"
	rack_map.alignment = BoxContainer.ALIGNMENT_CENTER
	rack_map.add_theme_constant_override("separation", 6)
	body.add_child(rack_map)
	side = VBoxContainer.new()
	side.name = "PinsSide"
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	body.add_child(side)
	_label(side, "ReservesTitle", 18, "Reserves")
	reserves_row = HFlowContainer.new()
	reserves_row.name = "Reserves"
	reserves_row.alignment = FlowContainer.ALIGNMENT_CENTER
	reserves_row.add_theme_constant_override("h_separation", 8)
	side.add_child(reserves_row)
	detail = RulesText.new()
	detail.name = "PinDetail"
	detail.font_size = 19
	detail.centered = true # UI-69 (owner, 2026-12-04): the caption centred, as the Lane view's
	detail.custom_minimum_size.y = 96
	side.add_child(detail)
	actions = HBoxContainer.new()
	actions.name = "PinsActions"
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	move_button = _action("MovePin", "Move", _toggle_move)
	sell_button = _action("SellPin", "Sell", func(): if not _selected.is_empty(): sell_requested.emit(_selected))
	choose_button = _action("ChoosePin", "Choose", _choose)
	close_button = _action("ClosePins", "Close", close)
	hide()

func _action(node_name: String, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(160, 56)
	button.pressed.connect(action)
	actions.add_child(button)
	return button

func _label(parent: Control, node_name: String, font_size: int, text: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _released(event: InputEvent) -> bool:
	return (event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and not event.pressed)

## rack: 10 entries {item_id, mod, text} by position (1..10); reserves: [{item_id,
## mod, text} or {}]; hint: the line shown before a pin is tapped. `managing` opens it
## from the shop with Move and Sell (each entry then also says `sellable` and `value`).
func open(rack: Array, reserves: Array, hint: String, managing: bool = false, sales := true) -> void:
	allow_sales = sales
	for box in [rack_map, reserves_row]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_texts.clear()
	_entries.clear()
	_tiles.clear()
	manage = managing
	picking = false
	_allowed = []
	_source = ""
	_selected = ""
	_moving = ""
	title.text = "Manage Your Pins" if manage else "Your Pins"
	var viewport_size := get_viewport_rect().size
	var landscape := viewport_size.y < viewport_size.x
	var width := minf(600.0, viewport_size.x - 32.0)
	var pin := floorf(clampf((width - 64.0) / 4.0, 64.0, 104.0))
	if landscape: # the rack on the left, the reserves and description on the right
		width = minf(1000.0, viewport_size.x - 32.0)
		pin = floorf(clampf((viewport_size.y - 260.0) / 5.2, 48.0, 84.0))
	body.vertical = not landscape
	side.custom_minimum_size.x = clampf(width - pin * 4.0 - 120.0, 240.0, 460.0) if landscape else 0.0
	var pin_size := Vector2(pin, floorf(pin * 0.8))
	for row_positions in RACK_ROWS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		rack_map.add_child(row)
		for position in row_positions:
			var entry: Dictionary = rack[position - 1] if rack.size() >= position else {}
			_add(row, "Pin_%d" % position, entry, str(position), pin_size)
	for i in reserves.size():
		var entry: Dictionary = reserves[i] if reserves[i] is Dictionary else {}
		_add(reserves_row, "Reserve_%d" % (i + 1), entry, "R%d" % (i + 1), Vector2(floorf(pin * 1.0), floorf(pin * 0.8)))
		bench(_tiles[-1]) # restock benches a rebuilt reserve the same way
	if reserves.is_empty():
		_label(reserves_row, "NoReserves", 16, "No reserve slots")
	detail.text = hint
	_show_actions()
	sheet.custom_minimum_size.x = width
	show()
	move_to_front()
	_fit()
	close_button.grab_focus()

## PIN-PICK: the rack map asks `question`; only the tiles named in `allowed` ("Pin_3",
## "Reserve_1") can be tapped and chosen. `choose_text` names the answer ("Double",
## "Move here"). Answers with `picked`, or `pick_cancelled` on Close.
## `source` (a second question's first answer, as the pin that moves) stays bright and
## ringed in sea-glass, though it cannot be chosen.
func open_pick(rack: Array, reserves: Array, question: String, allowed: Array, hint: String, choose_text: String = "Choose", source: String = "") -> void:
	open(rack, reserves, hint)
	picking = true
	_asked = [rack, reserves, question, allowed, hint, choose_text, source]
	_allowed = allowed.duplicate()
	_source = source
	title.text = question
	choose_button.text = choose_text
	for t in _tiles:
		var open_to := String(t.name) in _allowed
		t.disabled = not open_to
		t.focus_mode = Control.FOCUS_ALL if open_to else Control.FOCUS_NONE
		if open_to and String(_entries.get(String(t.name), {}).get("item_id", "")).is_empty():
			t.modulate.a = 0.85 # an empty spot it can go to reads as a place, not a gap
		elif not open_to and String(t.name) != source:
			t.modulate.a = 0.35
		var ring := t.get_node_or_null("Selected") as CanvasItem
		if ring != null and String(t.name) == source:
			ring.visible = true
			ring.modulate = UiTheme.SEA_GLASS
	_show_actions()
	_fit()
	if _allowed.size() == 1: select(_allowed[0]) # one answer: ringed, ready to Choose
	var first := tile(_allowed[0]) if not _allowed.is_empty() else null
	if first != null: first.grab_focus()

func _choose() -> void:
	if not picking or _selected not in _allowed: return
	var chosen := _selected
	picking = false
	hide()
	picked.emit(chosen)

## The phone turned: the view open is laid out again for the new screen, with the pin that
## was picked (G28, W21-15; until then only the pit stop's rack was).
func _on_turned() -> void:
	if not visible or _tiles.size() < 10: return
	if picking:
		var ringed := _selected
		open_pick.callv(_asked)
		if ringed in _allowed: select(ringed)
		return
	var hint := detail.text if _selected.is_empty() else ""
	var moving := _moving
	var rack := []
	var reserves := []
	for i in 10: rack.append(_entries["Pin_%d"%(i+1)])
	for i in _tiles.size()-10: reserves.append(_entries["Reserve_%d"%(i+1)])
	var chosen := _selected
	open(rack, reserves, hint, manage, allow_sales)
	if not chosen.is_empty(): select(chosen)
	if not moving.is_empty(): _toggle_move()

## Shrinks the sheet to its content and centres it on the screen. The description
## wraps, so its height is right only once it has the sheet's width: the width is
## set first, the height after.
func _fit() -> void:
	var viewport_size := get_viewport_rect().size
	sheet.size = Vector2(sheet.custom_minimum_size.x, 0.0)
	sheet.size = sheet.get_combined_minimum_size()
	sheet.position = ((viewport_size - sheet.size) * 0.5).floor().max(Vector2.ZERO)

## The wrapped text can settle after the fit it asked for, and say nothing (W21-15: with
## Larger Text, the shop's pins could open twice the screen's height): fit it again. A
## text still settling reads too tall for a frame, so only a height that stays wrong counts.
func _process(_delta: float) -> void:
	var fits := not visible or is_equal_approx(sheet.size.y, sheet.get_combined_minimum_size().y)
	_misfits = 0 if fits else _misfits + 1
	if _misfits < 3: return
	_misfits = 0
	_fit()

func _add(parent: Control, node_name: String, entry: Dictionary, caption: String, tile_size: Vector2) -> void:
	_tiles.append(_make(parent, node_name, entry, caption, tile_size))

func _make(parent: Control, node_name: String, entry: Dictionary, caption: String, tile_size: Vector2) -> Button:
	var tile: Button = make_tile.call(parent, node_name, String(entry.get("item_id", "")), String(entry.get("mod", "")), caption, tile_size, true)
	_texts[node_name] = String(entry.get("text", "Empty"))
	_entries[node_name] = entry
	if String(entry.get("item_id", "")).is_empty():
		tile.modulate.a = 0.55
	tile.pressed.connect(func(): select(node_name))
	return tile

## PERF-8 (the owner's phone log: about 350 ms for each Move in the shop): after a
## swap, only the tiles whose pin changed are built again; the others keep their
## nodes and take their new descriptions. Different places (a reserve slot added)
## open the view afresh.
func restock(rack: Array, reserves: Array) -> void:
	var fresh := {}
	for position in range(1, rack.size() + 1):
		fresh["Pin_%d" % position] = rack[position - 1]
	for i in reserves.size():
		fresh["Reserve_%d" % (i + 1)] = reserves[i] if reserves[i] is Dictionary else {}
	if fresh.size() != _tiles.size() or _tiles.any(func(t): return not fresh.has(String(t.name))):
		open(rack, reserves, detail.text, manage, allow_sales)
		return
	_moving = ""
	for i in _tiles.size():
		var old: Button = _tiles[i]
		var node_name := String(old.name)
		var entry: Dictionary = fresh[node_name]
		var before: Dictionary = _entries.get(node_name, {})
		_texts[node_name] = String(entry.get("text", "Empty"))
		_entries[node_name] = entry
		if String(entry.get("item_id", "")) == String(before.get("item_id", "")) and String(entry.get("mod", "")) == String(before.get("mod", "")):
			continue
		var parent := old.get_parent()
		var index := old.get_index()
		parent.remove_child(old)
		old.queue_free()
		var reserve := node_name.begins_with("Reserve_")
		var caption := ("R" if reserve else "") + node_name.get_slice("_", 1)
		var made := _make(parent, node_name, entry, caption, old.custom_minimum_size)
		parent.move_child(made, index)
		if reserve: bench(made)
		_tiles[i] = made
	if get_viewport().gui_get_focus_owner() == null: close_button.grab_focus()

## UI-70 (owner, 2026-12-04: the reserve slots "look too much like the regular pin
## slots ... varied ... in a minimalistic way"): a reserve is on the bench, not the
## deck: a plain thin sea-glass outline on a darker fill instead of the rack's brass
## frame, and its number in sea-glass. The selection ring and focus stay as the rack's.
const BENCH_FILL := Color("0e1a1f")
const BENCH_LINE := Color(UiTheme.SEA_GLASS, 0.5)

static func bench_style(hover: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BENCH_FILL.lightened(0.06) if hover else BENCH_FILL
	style.border_color = Color(UiTheme.SEA_GLASS, 0.75) if hover else BENCH_LINE
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	return style

## UI-76: the shop's placement sheet draws its reserve tiles the same way.
static func bench(tile: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		tile.add_theme_stylebox_override(state, bench_style(state in ["hover", "pressed"]))
	var number := tile.get_node_or_null("Number") as Label
	if number != null: number.add_theme_color_override("font_color", UiTheme.SEA_GLASS)
	tile.set_meta("bench", true)

## Shows the description of the tile with this name, and rings it. While a pin is
## being moved, the tile tapped is where it goes (the same tile again cancels).
func select(node_name: String) -> void:
	if picking and node_name not in _allowed: return
	if manage and not _moving.is_empty():
		var from := _moving
		_moving = ""
		if node_name != from:
			# Deferred: the lab rebuilds the tiles, this one among them, mid-press otherwise.
			swap_requested.emit.call_deferred(from, node_name)
			return
	_selected = node_name
	for tile in _tiles:
		var ring := tile.get_node_or_null("Selected")
		if ring != null: ring.visible = tile.name == node_name or tile.name == _source
	detail.text = _texts.get(node_name, "")
	_show_actions()

func _has_pin(node_name: String) -> bool:
	return not String(_entries.get(node_name, {}).get("item_id", "")).is_empty()

func _toggle_move() -> void:
	if not _moving.is_empty():
		_moving = ""
		select(_selected)
		return
	if not _has_pin(_selected): return
	_moving = _selected
	var name_text := String(_entries[_selected].get("name", "this pin"))
	detail.text = "Move %s: Tap the place it goes. A pin there swaps with it." % name_text
	_show_actions()

## Move and Sell show only when managing, and act on the selected pin; Choose only
## while a question is open, once an allowed pin is ringed.
func _show_actions() -> void:
	move_button.visible = manage
	sell_button.visible = manage and allow_sales
	choose_button.visible = picking
	choose_button.disabled = _selected not in _allowed
	close_button.text = "Cancel" if picking else "Close"
	if picking:
		for button in [choose_button, close_button]:
			button.custom_minimum_size.x = 0.0
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	# Three buttons share a phone's width (each at 160 px they widened the sheet off it).
	for button in [move_button, sell_button, close_button]:
		button.custom_minimum_size.x = 0.0 if manage else 160.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if manage else Control.SIZE_SHRINK_CENTER
	move_button.text = "Cancel Move" if not _moving.is_empty() else "Move"
	move_button.disabled = _moving.is_empty() and not _has_pin(_selected)
	var entry: Dictionary = _entries.get(_selected, {})
	sell_button.disabled = not _moving.is_empty() or not bool(entry.get("sellable", false))
	sell_button.text = "Sell +$%d" % int(entry.value) if entry.has("value") and bool(entry.get("sellable", false)) else "Sell"

func tile(node_name: String) -> Button:
	for t in _tiles:
		if t.name == node_name: return t
	return null

func close() -> void:
	if not visible: return
	hide()
	if picking:
		picking = false
		pick_cancelled.emit()
		return
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
