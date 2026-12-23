extends ColorRect
## League-framed tour sheets. The shop also uses the target strip and rule seals.
const Ui = preload("res://src/presentation/house_ui_theme.gd")
const Score = preload("res://src/presentation/score_panel.gd")
const Art = preload("res://src/presentation/item_assets.gd")
const Tour = preload("res://src/rules/endless_run.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
const Carousel = preload("res://src/clubhouse/league_carousel.gd")
const TARGET = preload("res://assets/ui/icons/target.svg")
const LOCK = preload("res://assets/ui/icons/lock.svg")
const CYCLE = preload("res://assets/ui/icons/cycle.svg")
const BALL = preload("res://assets/ui/cards/ball.svg")
const PIN = preload("res://assets/ui/cards/pin.svg")
const MONEY = preload("res://assets/ui/cards/money.svg")
var focused := false
var max_width := 694.0
var rows := VBoxContainer.new()

static func show_on(host: Node, heading: String, caption := "", art: Texture2D = CYCLE):
	var board = load("res://src/presentation/endless_board.gd").new()
	board.name = "EndlessBoard"
	board.color = Ui.SCRIM
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(board)
	var center := CenterContainer.new()
	board.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.frame("panel", 18, 16))
	center.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	scroll.add_child(board.rows)
	board.rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.rows.add_theme_constant_override("separation", 10)
	var fit := func():
		scroll.custom_minimum_size = Vector2(minf(board.max_width, board.size.x-60), minf(board.size.y-60, board.rows.get_combined_minimum_size().y))
	board.resized.connect(fit)
	board.rows.minimum_size_changed.connect(fit)
	fit.call()
	var title := strip(board.rows)
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	icon(title, art, 32)
	ink(title, heading, 29, Ui.BRASS, false)
	if not caption.is_empty(): board.line(caption)
	return board

static func strip(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	return row

static func inset(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Score.inset_style(8))
	parent.add_child(panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	return stack

static func ink(parent: Control, value: String, pixels := 19, color := Ui.IVORY, wrap := true) -> Label:
	var label := Label.new()
	label.text = value
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

static func icon(parent: Control, art: Texture2D, extent: int) -> void:
	var image := TextureRect.new()
	image.texture = art
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2.ONE * extent
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(image)

static func plate(parent: Control, value: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Score.plate_style())
	parent.add_child(panel)
	ink(panel, value, 22 if value.length()<7 else 17, Ui.INK, false)

## UI-98 (owner, 2026-12-22: "League name should be left aligned with a league theme
## colored pill"): a League's name in its title card's own dress (LeagueCarousel.LOOKS).
static func league_pill(parent: Control, league: String) -> PanelContainer:
	var look: Dictionary = Carousel.LOOKS.get(league, Carousel.LOOKS.house)
	var style := StyleBoxFlat.new()
	style.bg_color = look.felt.lerp(look.edge, 0.12)
	style.border_color = look.edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 1
	style.content_margin_bottom = 3
	var pill := PanelContainer.new()
	pill.name = "LeaguePill"
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", style)
	parent.add_child(pill)
	ink(pill, league.capitalize()+" League", 18, look.ink, false)
	return pill

static func tally(parent: Control, captions: Array, values: Array) -> void:
	var row := strip(parent)
	for i in captions.size():
		var cell := inset(row)
		if captions[i]=="Checkpoint": cell.size_flags_stretch_ratio = 1.32
		ink(cell, captions[i], 16, Ui.SEA_GLASS)
		plate(cell, str(int(values[i])) if values[i] is float else str(values[i]))

static func targets(parent: Control, card: Dictionary) -> void:
	tally(parent, ["Opener", "Feature", "Checkpoint"], card.targets.map(func(n): return Tour.compact(int(n))))

## TOUR-SCALE: one side of what set High Stakes' targets, a filled bar under its figure.
static func meter(parent: Control, art: Texture2D, caption: String, value: String, filled: float, color: Color) -> void:
	var cell := inset(parent)
	var row := strip(cell)
	icon(row, art, 20)
	ink(row, caption, 16, Ui.SEA_GLASS).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ink(row, value, 17, Ui.IVORY, false)
	var bar := ProgressBar.new()
	bar.name = caption+"Meter"
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = clampf(filled, 0.0, 1.0)
	bar.custom_minimum_size.y = 9
	for part in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color if part=="fill" else Color(Ui.IVORY, 0.14)
		style.set_corner_radius_all(3)
		bar.add_theme_stylebox_override(part, style)
	cell.add_child(bar)

## High Stakes' Bowling (the usual frame against a strike) and Build (a strike's worth
## against Safe Lane's Checkpoint); before any frame, what the next legs will do.
static func reading(parent: Control, card: Dictionary) -> void:
	if int(card.get("share",0)) <= 0:
		ink(parent, "After this leg, targets follow your bowling and build.", 16, Ui.SEA_GLASS)
		return
	var row := strip(parent)
	var safe := maxf(1.0, card.targets[2]/(1.0+card.raise/100.0))
	meter(row, BALL, "Bowling", "%d%%"%roundi(card.share/10.0), card.share/1000.0, Ui.SEA_GLASS)
	meter(row, PIN, "Build", Tour.compact(int(card.power)), card.power/safe, Ui.BRASS)

static func seals(parent: Control, card: Dictionary, details := false) -> void:
	var descriptions := Tour.explanation(card).split("\n")
	for i in card.rules.size():
		var id: String = card.rules[i]
		var box := inset(parent)
		var row := strip(box)
		var badge := RivalArt.rule_badge(id)
		if badge==null:
			match id:
				"odd_pins_only","courtesy_pin","blind_rack": badge = preload("res://assets/ui/cards/pin.svg")
				"reverse_order": badge = preload("res://assets/ui/cards/charm.svg")
				"toll_lane": badge = MONEY
				"locked_line": badge = LOCK
				"crosswind","wrong_hand","speed_limit": badge = preload("res://assets/ui/cards/ball.svg")
				_: badge = TARGET
		icon(row, badge, 32)
		var title := id.trim_prefix("boss_rule.").capitalize()
		ink(row, title, 20, Ui.BRASS)
		if Tour.grade(card,id)>0: ink(row, "Grade %d"%card.grade, 16, Ui.SEA_GLASS, false)
		if details:
			var desc := descriptions[i].trim_prefix(title+" · ").trim_prefix(title+" — ")
			ink(box, desc.left(1).to_upper()+desc.substr(1), 19)

static func inspect_leg(panel: PanelContainer, card: Dictionary) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	var fit := func():
		var room := panel.get_viewport_rect().size.y-panel.position.y-52
		scroll.custom_minimum_size.y = minf(maxf(100,room),stack.get_combined_minimum_size().y)
	stack.minimum_size_changed.connect(fit)
	panel.resized.connect(fit)
	panel.visibility_changed.connect(fit)
	ink(stack,"Leg %d · %s · %s"%[card.leg, String(card.league).capitalize(),Tour.Routes[int(card.route)]],21,Ui.BRASS)
	targets(stack,card)
	seals(stack,card,true)

func line(value: String) -> void:
	ink(rows, value, 19, Ui.SEA_GLASS)

func grid(count := 2) -> GridContainer:
	var layout := GridContainer.new()
	layout.add_theme_constant_override("h_separation", 10)
	layout.add_theme_constant_override("v_separation", 8)
	rows.add_child(layout)
	var fit := func():
		layout.columns = 3 if count==3 and size.x>=1090 else (2 if size.x>=760 else 1)
	resized.connect(fit)
	fit.call()
	return layout

func action(label: String, callback: Callable, locked := false, parent: Control = rows, art: Texture2D = null) -> Button:
	var button := Button.new()
	button.text = label
	button.disabled = locked
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 56
	if art:
		button.icon = art
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 46)
		button.custom_minimum_size.y = 66
	button.add_theme_font_size_override("font_size", 21)
	parent.add_child(button)
	button.pressed.connect(func():
		if not visible: return
		hide()
		get_parent().remove_child(self)
		queue_free()
		callback.call(), CONNECT_DEFERRED) # the viewport is still handling the press
	if not locked and not focused:
		button.grab_focus()
		focused = true
	return button

func kit_tile(parent: Control, league: String, kit: Dictionary, best: int, available: bool, callback: Callable) -> void:
	var box := inset(parent)
	var head := strip(box)
	league_pill(head, league)
	head.add_spacer(false)
	if available: plate(head, "Best %d"%best if best>0 else "New")
	else: ink(head, "Win the title", 17, Ui.BRASS, false)
	action(kit.name, callback, not available, box, Art.slot(kit.id,"icon") if available else LOCK)

## W20-13: a League feature's two lanes (DivisionRun.route_preview), Safe Lane first.
func lanes(route: Dictionary, condition: String, callback: Callable) -> void:
	if not condition.is_empty(): line("Lane · " + condition)
	var row := strip(rows) # side by side on a phone too: the two compare at a glance
	row.add_theme_constant_override("separation", 10)
	for high in [false, true]:
		var box := inset(row)
		tally(box, ["Target", "Pay"], [str(int(route.high if high else route.normal)), "$%d" % int(route.high_pay if high else route.base_pay)])
		action("High Stakes" if high else "Safe Lane", callback.bind(high), false, box).name = "HighRoute" if high else "SafeRoute"
	line("A missed target ends the run.")

func routes(cards: Array, callback: Callable) -> void:
	if cards.size()==3: max_width = 1060.0
	var layout := grid(cards.size())
	for card in cards:
		var box := inset(layout)
		var head := strip(box)
		ink(head, "Leg %d · %s"%[card.leg,String(card.league).capitalize()], 21, Ui.BRASS)
		var high := int(card.route)==1
		if high: plate(head, "+%d%%"%int(card.raise)) # its Checkpoint over Safe Lane's
		else: ink(head, card.source, 17, Ui.SEA_GLASS, false)
		targets(box, card)
		if high: reading(box, card)
		seals(box, card)
		var pay := strip(box)
		icon(pay, MONEY, 24)
		ink(pay, ["Standard pay","Double base pay","$9 bonus + Rare"][int(card.route)], 17)
		ink(pay, ["1 pt","%d pts"%(int(Tour.Config.data.high_stakes.half_points)/2),"2 pts"][int(card.route)]+" / match", 17, Ui.SEA_GLASS)
		action(Tour.Routes[int(card.route)], callback.bind(card), false, box)
