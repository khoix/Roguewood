extends PanelContainer
## The equipment row: the current hand (deck model) or the always-visible bag
## (direct model), a Cycle button and pile counts. A view only: it shows what the
## lab tells it and reports presses; the lab and the rules models own every
## decision. Buttons work by touch, mouse and keyboard/gamepad focus.
## Cards are UI-1's CardView: the UI-A1 playing-card face with art, rules and states.
const ItemAssets = preload("res://src/presentation/item_assets.gd")
const CardView = preload("res://src/presentation/card_view.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
signal card_pressed(uid: String)
signal cycle_pressed
signal inspect_requested(card: Dictionary, origin: Control)
signal pins_pressed # UI-53: the Pins button (was Inspect)
signal lane_pressed # UI-61: the Lane button, the lane from above

var cards_row: HFlowContainer
var cycle_button: Button
var info: Label
var pins_button: Button
var lane_button: Button # UI-61
## UI-62 (owner, 2026-12-03: "Putting the status icon by the ball is strange. Put it
## in the top left of the hand section instead of tethered to the ball."): small
## status icons (an owned Charm's tick, an armed tactic) at the hand's top left.
var status_row: HBoxContainer
var card_data: Dictionary = {}
var buttons: Dictionary = {} # uid -> CardView (a Button)
var reduced_motion := false
## Tallest a hand card may be (the lab keeps the hand clear of the ball).
var max_card_height := 150.0
## "row" (one row, as before), "flank" (two columns, actions below) or "fan".
var mode := "row"
var _left_handed := false
var body: BoxContainer
var actions: BoxContainer
var header: HBoxContainer
## Of a card's width, and the most a keep fan overlaps (UI-9). With Larger Text on
## (W21-4) the cards stand side by side, so no effect is hidden under the next card.
static var FAN_OVERLAP: float:
	get: return UiTheme.pick(0.3, 0.03)
static var KEEP_OVERLAP: float:
	get: return UiTheme.pick(0.5, 0.03)
## UI-8 (owner's play notes, 2026-11-15): choosing a card to keep after a frame, the
## hand has no Cycle or Inspect button; the cards fan the whole section, and two quick
## taps on the same card inspect it (the second tap undoes the first, so the keep
## choice is as it was). Elsewhere a quick tap-tap arms and disarms a card, so only a
## long press inspects there.
var keep_mode := false
const DOUBLE_TAP_MSEC := 350
var _last_tap := {"uid": "", "at": -100000}

const SHORT_HEADER := 24 # characters; a header this short never wraps

func _ready() -> void:
	name = "CardHand"
	add_theme_stylebox_override("panel", UiTheme.frame("panel", 14.0, 10.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	info = Label.new()
	info.name = "EquipmentInfo"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_font_size_override("font_size", 20)
	header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	status_row = HBoxContainer.new()
	status_row.name = "StatusIcons"
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_theme_constant_override("separation", 6)
	header.add_child(status_row)
	header.add_child(info)
	# UI-2: cards and actions; "flank" stacks them (landscape), "fan" puts the
	# actions on a thumb rail beside a fanned hand (portrait, mirrored for left hands).
	body = BoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	cards_row = HFlowContainer.new()
	cards_row.name = "Cards"
	cards_row.add_theme_constant_override("h_separation", 8)
	cards_row.add_theme_constant_override("v_separation", 8)
	cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cards_row)
	actions = BoxContainer.new()
	actions.vertical = true
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	body.add_child(actions)
	cycle_button = Button.new()
	cycle_button.name = "CycleCard"
	cycle_button.text = "Cycle"
	cycle_button.custom_minimum_size = Vector2(110, 48)
	cycle_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cycle_button.pressed.connect(func(): cycle_pressed.emit())
	actions.add_child(cycle_button)
	# UI-53 (owner, 2026-12-01): the Inspect button became Pins, the rack and reserves.
	# A card is inspected by holding it (UI-1's long press).
	pins_button = Button.new()
	pins_button.name = "PinsButton"
	pins_button.text = "Pins"
	pins_button.custom_minimum_size = Vector2(110,48)
	pins_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pins_button.pressed.connect(func(): pins_pressed.emit())
	actions.add_child(pins_button)
	# UI-61 (owner, 2026-12-03): the lane's conditions from above, beside Pins.
	lane_button = Button.new()
	lane_button.name = "LaneButton"
	lane_button.text = "Lane"
	lane_button.custom_minimum_size = Vector2(110,48)
	lane_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lane_button.pressed.connect(func(): lane_pressed.emit())
	actions.add_child(lane_button)

## cards: [{uid, title, detail, kind}], marks: uid -> "ball"/"tactical"/"keep"/"cycle".
## cycle_supported hides the Cycle button for models without one.
func show_cards(cards: Array, marks: Dictionary, header: String, cycle_supported: bool, can_cycle: bool, enabled: bool) -> void:
	var wanted: Array = cards.map(func(card): return card.uid)
	for uid in buttons.keys():
		if uid not in wanted:
			# Detach now (the name may return this frame); free once any press settles.
			cards_row.remove_child(buttons[uid])
			buttons[uid].queue_free()
			buttons.erase(uid)
	for card in cards:
		card = card.duplicate()
		card["item_id"] = ItemAssets.identify(card)
		card_data[card.uid] = card
		var button: CardView = buttons.get(card.uid)
		var dealt := button == null
		if button == null:
			button = CardView.new()
			button.name = "Card_" + card.uid.replace("-", "_").replace(".", "_")
			var uid: String = card.uid
			button.pressed.connect(func():
				if button.consume_long_press(): return
				card_pressed.emit(uid)
				var now := Time.get_ticks_msec()
				if keep_mode and _last_tap.uid == uid and now - int(_last_tap.at) <= DOUBLE_TAP_MSEC:
					_last_tap = {"uid": "", "at": -100000}
					inspect_requested.emit(card_data[uid], buttons[uid])
				else:
					_last_tap = {"uid": uid, "at": now}, CONNECT_DEFERRED)
			# Long press opens inspection directly (UI-1).
			button.long_pressed.connect(func(): inspect_requested.emit(card_data[uid], buttons[uid]))
			cards_row.add_child(button)
			buttons[card.uid] = button
		button.reduced_motion = reduced_motion
		button.pull_enabled = not keep_mode # UI-53: pull a card up to read it and its modification
		button.peek_text = String(card.get("peek", "%s\n%s" % [card.title, card.detail]))
		cards_row.move_child(button, wanted.find(card.uid))
		if button.item_id != card.item_id or button.item_id.is_empty():
			button.set_item(card.item_id, {}, card.title, preload("res://src/presentation/card_inspector.gd").fallback_for(card.item_id, int(card.get("art_index", 2))))
		var mark: String = marks.get(card.uid, "")
		var tag: String = {"ball": "ARMED", "tactical": "TACTIC", "keep": "KEEP"}.get(mark, "")
		var state: String = {"ball": "armed", "tactical": "tactic", "keep": "keep"}.get(mark, "")
		button.set_state(state, tag, "", "%s\n%s\n%s%s" % [card.title, card.detail, ItemAssets.rarity_mark(card.item_id), ("\n▶ " + tag) if not tag.is_empty() else ""])
		button.tooltip_text = "%s · %s\n%s" % [card.title, ItemAssets.rarity_mark(card.item_id), card.detail]
		if dealt:
			button.deal_in(0.035 * wanted.find(card.uid))
		button.disabled = not enabled
		# UI-43: a ball the rule in force forbids reads as unavailable (it can still be
		# tapped, and the toast says why).
		button.modulate = Color(1, 1, 1, 0.45) if bool(card.get("barred", false)) else Color.WHITE
		button.set_meta("barred", bool(card.get("barred", false)))
	pins_button.disabled = not enabled
	lane_button.disabled = not enabled
	info.text = header
	# UI-72 (owner, 2026-12-04: "Select discard:" with word wrap off): a short prompt
	# keeps one line; a longer header still wraps.
	info.autowrap_mode = TextServer.AUTOWRAP_OFF if header.length() <= SHORT_HEADER else TextServer.AUTOWRAP_WORD_SMART
	# UI-61: with no header (the pile counts are gone) the line takes no room, except
	# in the fan, where it keeps the buttons at the header's end.
	info.visible = not header.is_empty() or mode == "fan" or status_row.get_children().any(func(c): return c.visible)
	_size_cards()
	cycle_button.visible = cycle_supported
	cycle_button.disabled = not (can_cycle and enabled)
	actions.visible = not keep_mode

## UI-9: the height the keep section needs besides its cards: the panel's padding,
## the header line, the row's separation, the fan's drop at the outer cards and a
## focus ring's margin.
const FAN_DROP := 10.0
func keep_reserve() -> float:
	var panel := get_theme_stylebox("panel")
	var pad := panel.get_margin(SIDE_TOP) + panel.get_margin(SIDE_BOTTOM) if panel != null else 20.0
	var line := header.get_combined_minimum_size().y if header != null else 26.0 # two lines when the header wraps
	return ceilf(pad + line + 6.0 + FAN_DROP + 8.0)

func button_for(uid: String) -> Button:
	return buttons.get(uid)

## Sizes the cards so the whole hand shows at once, at playing-card proportions.
## Cards get their size as they are created (show_cards), so a tap right after the
## hand changes lands where the card is drawn; this keeps it right after resizes.
func _process(_delta: float) -> void:
	_size_cards()
	# Shrink back to the content when the cards get smaller (UI-3: the raised hand).
	var want := maxf(custom_minimum_size.y, get_combined_minimum_size().y)
	if not is_equal_approx(size.y, want):
		size.y = want

## The tallest a card may be now: the lab's limit and, keeping a card, the section's
## height less its chrome (the header as it reads now).
func _tallest() -> float:
	var tallest := max_card_height
	# The section the lab gives the hand, not its own size: that grows with its
	# content, and the cards would feed back into a section that runs past it.
	var section := custom_minimum_size.y if custom_minimum_size.y > 0.0 else size.y
	if keep_mode and section > 0.0:
		tallest = minf(tallest, maxf(section - keep_reserve(), 120.0))
	return tallest

func _card_size() -> Vector2:
	var gap := 8.0
	var count := maxi(buttons.size(), 1)
	var width_available := cards_row.size.x if cards_row.size.x > 0.0 else 480.0
	var width: float
	match mode:
		"flank":
			width = (width_available - gap) / 2.0
			# UI-53: the rows and the actions below them fit the section the lab gives
			# the hand, so Cycle and Pins stay on screen in a short landscape.
			if custom_minimum_size.y > 0.0:
				var rows := ceili(count / 2.0)
				var room := custom_minimum_size.y - keep_reserve() + FAN_DROP - (0.0 if UiTheme.large and not actions.visible else actions.get_combined_minimum_size().y + 10.0) - gap * (rows - 1)
				width = minf(width, maxf(room / rows, 60.0) / CardView.ASPECT)
		"fan":
			width = width_available / (1.0 + (1.0 - FAN_OVERLAP) * (count - 1))
			# UI-9: keeping a card, a full hand overlaps more (up to KEEP_OVERLAP) so the
			# cards grow toward the section's height instead of leaving it half empty.
			if keep_mode and count > 1:
				width = minf(width_available / (1.0 + (1.0 - KEEP_OVERLAP) * (count - 1)), _tallest() / CardView.ASPECT)
		_:
			var per_row := count if size.x >= size.y * 1.4 or count <= 2 else ceili(count / 2.0)
			width = (width_available - gap * (per_row - 1)) / per_row
	width = minf(width, _tallest() / CardView.ASPECT)
	return Vector2(floorf(width), floorf(width * CardView.ASPECT))

## UI-2 layout modes; `left_handed` puts the fan's thumb rail on the left.
## "fan" (portrait, UI-3): Cycle and Pins sit in the header beside the counts,
## mirrored for left hands, so the fan gets the panel's full width. "flank"
## (landscape): two columns with the actions below.
func set_mode(new_mode: String, left_handed: bool = false) -> void:
	if mode == new_mode and _left_handed == left_handed and actions.get_parent() != null and actions.get_parent() != body: return
	mode = new_mode
	_left_handed = left_handed
	body.vertical = mode == "flank"
	actions.vertical = false
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.get_parent().remove_child(actions)
	if mode == "fan":
		header.add_child(actions)
		header.move_child(actions, 0 if left_handed else -1)
		header.move_child(status_row, 1 if left_handed else 0) # UI-62: the icons stay at the cards' top left
	else:
		body.add_child(actions)
	_size_words()
	for button in [cycle_button, pins_button, lane_button]:
		button.custom_minimum_size = Vector2(0 if mode == "flank" else 96, 44)
	_size_cards()

func _size_words() -> void:
	info.add_theme_font_size_override("font_size", UiTheme.pick(16 if mode == "flank" else 18, 22))
	for button in [cycle_button, pins_button, lane_button]:
		if UiTheme.large: button.add_theme_font_size_override("font_size", 25)
		else: button.remove_theme_font_size_override("font_size")

func _large_text_changed() -> void:
	_size_words()
	_size_cards()

func _size_cards() -> void:
	if buttons.is_empty(): return
	var want := _card_size()
	var fan := mode == "fan"
	var separation := -int(roundf(want.x * FAN_OVERLAP)) if fan else 8
	# UI-8: when the cards are as tall as the section allows and the overlapped fan
	# would leave room, it spreads (up to a small gap) and centres across the section.
	var count_cards := cards_row.get_child_count()
	if fan and count_cards > 1 and cards_row.size.x > 0.0:
		var spread := floori((cards_row.size.x - 2.0 - count_cards * want.x) / (count_cards - 1))
		separation = clampi(spread, -int(roundf(want.x * (KEEP_OVERLAP if keep_mode else FAN_OVERLAP))), 16)
	cards_row.alignment = FlowContainer.ALIGNMENT_CENTER if fan else FlowContainer.ALIGNMENT_BEGIN
	if cards_row.get_theme_constant("h_separation") != separation:
		cards_row.add_theme_constant_override("h_separation", separation)
	var count := cards_row.get_child_count()
	for i in count:
		var button: CardView = cards_row.get_child(i)
		if button.custom_minimum_size != want:
			button.custom_minimum_size = want
		# A gentle arc: outer cards turn out and sit a little lower.
		var t := (i - (count - 1) * 0.5) / maxf((count - 1) * 0.5, 1.0) if fan and count > 1 else 0.0
		button.set_fan(6.0 * t, FAN_DROP * t * t)
