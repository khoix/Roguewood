extends Control
## Division presentation (E09): a match bar (match, target, score, frames left) with
## an inspectable rule/boss badge, a rival reaction bubble that never takes input,
## a skippable rival introduction, and the attempt result with Retry and Clubhouse.
## A view only: the lab and the pure DivisionRun own every rule and number.
## E21 portraits resolve exact authored rival IDs; lab badges remain developmental.
const RivalArt = preload("res://src/presentation/rival_art.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const ItemArt = preload("res://src/presentation/item_assets.gd")
const ScorePanel = preload("res://src/presentation/score_panel.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
signal intro_done
signal endless_pressed
signal retry_pressed
signal menu_pressed
signal scores_pressed


const RivalLines = preload("res://src/presentation/rival_lines.gd")
var last_line := "" # the reaction line on show (owner, 2026-11-19: drawn from a library)
var intro_line := "" # the introduction's entrance line
var bar: PanelContainer
var info: Label
var extra_rule_badges: HBoxContainer
var badge: Button
var rule_panel: PanelContainer
var rule_text: Label
var reaction: PanelContainer
var reaction_portrait: Portrait
var reaction_text: Label
var intro: PanelContainer
var intro_portrait: Portrait
var intro_title: Label
var intro_body: Label
var intro_button: Button
var result: PanelContainer
var result_title: Label
var result_body: Label
var endless_button: Button
var retry_button: Button
var menu_button: Button
var scores_label := "" # W20-17: the Run tile as a button ("Run Code"); the shell sets it for a League
var scores_button: Button
var result_portrait: Portrait
var intro_reward: TextureRect
var result_reward: TextureRect
var current_rival: Dictionary = {}
var reduced_motion := false
var side_box: BoxContainer
var money: Label
var money_hidden := false # UI-39: the practice lane has no money
var title_label: Label
var _titles := ["", ""] # the bar's title, and the short one the slim roll-view bar shows
var _slim := false
var _result_width := 0.0
var score_label: Label
var frames_label: Label
var _top_row: HBoxContainer
var _bottom_row: HBoxContainer

## A developmental rival badge: a coloured disc, initials and a mood mouth.
class Portrait extends Control:
	var color := Color(0.6, 0.8, 1.0)
	var initials := ""
	var mood := "entrance"
	var texture: Texture2D
	var still := false
	var age := 0.0
	func _process(delta: float) -> void:
		age += delta
		if texture != null and visible: queue_redraw()
	func _draw() -> void:
		if texture != null:
			draw_texture_rect(texture, Rect2(Vector2(0, 0 if still else roundf(sin(age * 1.8))), size), false)
			return
		var r: float = minf(size.x, size.y) * 0.5
		var c := size * 0.5
		draw_circle(c, r, color.darkened(0.55))
		draw_circle(c, r * 0.9, color)
		var font := get_theme_default_font()
		var font_size := int(r * 0.6)
		draw_string(font, c + Vector2(-r, -r * 0.05), initials, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, font_size, Color(0.08, 0.06, 0.12))
		var mouth := c + Vector2(0, r * 0.45)
		var w := r * 0.4
		match mood:
			"impressed", "threatened":
				draw_arc(mouth, w * 0.35, 0.0, TAU, 16, Color(0.08, 0.06, 0.12), 3.0)
			"defeated":
				draw_arc(mouth + Vector2(0, w * 0.5), w, PI * 1.15, PI * 1.85, 12, Color(0.08, 0.06, 0.12), 3.0)
			_:
				draw_arc(mouth - Vector2(0, w * 0.6), w, PI * 0.15, PI * 0.85, 12, Color(0.08, 0.06, 0.12), 3.0)

func _ready() -> void:
	name = "DivisionHud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar = PanelContainer.new()
	bar.name = "MatchBar"
	bar.add_theme_stylebox_override("panel", UiTheme.frame("hud", 18.0, 10.0))
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 12.0
	bar.offset_right = -12.0
	add_child(bar)
	# UI-3: the bar shows the match as a title, a big score against target and the
	# frames left; `info` keeps the full sentence (read by tools and tests) unshown.
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	bar.add_child(rows)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	rows.add_child(row)
	_top_row = row
	_bottom_row = HBoxContainer.new()
	_bottom_row.add_theme_constant_override("separation", 12)
	rows.add_child(_bottom_row)
	info = Label.new()
	info.name = "MatchInfo"
	info.visible = false
	row.add_child(info)
	title_label = _bar_label(row, "MatchTitle", 20, UiTheme.IVORY)
	# UI-8: room at the top row's right end for the session menu button, which sits
	# inside the bar's corner (its width is set with the layout).
	menu_room = Control.new()
	menu_room.name = "MenuRoom"
	menu_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.clip_text = true
	title_label.resized.connect(_fit_title)
	score_label = _bar_label(_bottom_row, "MatchScore", 28, UiTheme.IVORY)
	frames_label = _bar_label(_bottom_row, "FramesLeft", 18, UiTheme.SEA_GLASS)
	frames_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# UI-2: the rule badge, its extra seals and the money slot; one row in
	# landscape, stacked at the right of portrait's two-row bar.
	side_box = BoxContainer.new()
	side_box.name = "BarSide"
	side_box.alignment = BoxContainer.ALIGNMENT_CENTER
	side_box.add_theme_constant_override("separation", 8)
	row.add_child(side_box)
	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 6)
	side_box.add_child(badges)
	badge = Button.new()
	badge.name = "RuleBadge"
	badge.custom_minimum_size = Vector2(200, 48)
	badge.add_theme_font_size_override("font_size", 18)
	badge.pressed.connect(toggle_rules)
	badges.add_child(badge)
	extra_rule_badges = HBoxContainer.new()
	extra_rule_badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges.add_child(extra_rule_badges)
	var money_slot := PanelContainer.new()
	money_slot.name = "MoneySlot"
	money_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money_slot.add_theme_stylebox_override("panel", UiTheme.frame("panel", 14.0, 4.0))
	money_slot.custom_minimum_size = Vector2(120, 44)
	side_box.add_child(money_slot)
	money = Label.new()
	money.name = "Money"
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	money.add_theme_font_size_override("font_size", 26)
	money.add_theme_color_override("font_color", UiTheme.BRASS)
	money_slot.add_child(money)
	rule_panel = PanelContainer.new()
	rule_panel.name = "RulePanel"
	rule_panel.add_theme_stylebox_override("panel", UiTheme.frame("menu", 18.0, 14.0))
	rule_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	rule_panel.offset_left = 12.0 # the bar's own edges, so it covers the row beneath it cleanly
	rule_panel.offset_right = -12.0
	rule_panel.hide()
	add_child(rule_panel)
	rule_panel.gui_input.connect(func(event): # W21-4: it covers the rival's panel, which opened it
		if UiTheme.large and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed: rule_panel.hide())
	rule_text = _label(rule_panel, "RuleText", 22)
	# Reaction bubble: purely visual, so it can never take a touch or block a throw.
	reaction = PanelContainer.new()
	reaction.name = "Reaction"
	reaction.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reaction.add_theme_stylebox_override("panel", UiTheme.frame("panel", 14.0, 10.0))
	reaction.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	reaction.custom_minimum_size = Vector2(420, 0)
	reaction.hide()
	add_child(reaction)
	var reaction_row := HBoxContainer.new()
	reaction_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reaction_row.add_theme_constant_override("separation", 10)
	reaction.add_child(reaction_row)
	reaction_portrait = Portrait.new()
	reaction_portrait.custom_minimum_size = Vector2(72, 72)
	reaction_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reaction_portrait.texture_filter = TEXTURE_FILTER_NEAREST
	reaction_row.add_child(reaction_portrait)
	reaction_text = Label.new()
	reaction_text.name = "ReactionText"
	reaction_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reaction_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reaction_text.custom_minimum_size = Vector2(320, 0)
	reaction_text.add_theme_font_size_override("font_size", 20)
	reaction_row.add_child(reaction_text)
	_build_intro()
	result = _sheet("AttemptResult")
	var result_box: VBoxContainer = result.get_child(0)
	result_portrait = Portrait.new()
	result_portrait.custom_minimum_size = Vector2(96,96)
	result_portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result_portrait.texture_filter = TEXTURE_FILTER_NEAREST
	result_box.add_child(result_portrait)
	result_reward = _reward(result_box)
	result_title = _label(result_box, "ResultTitle", 36)
	var result_scroll := ScrollContainer.new()
	result_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	result_box.add_child(result_scroll)
	# UI-8 (owner's play notes, 2026-11-15: the end screen read as a wall of text):
	# sections under the title (a one-line outcome, stat tiles, each Division's
	# matches as chips, rewards, goals with bars, notes). `result_body` keeps the full
	# text for tools and tests, and shows only for a save older than the sections.
	result_sections = VBoxContainer.new()
	result_sections.name = "ResultSections"
	result_sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_sections.add_theme_constant_override("separation", 14)
	result_scroll.add_child(result_sections)
	result_body = _label(result_sections, "ResultBody", 22)
	result_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_view = VBoxContainer.new()
	result_view.name = "ResultView"
	result_view.add_theme_constant_override("separation", 14)
	result_sections.add_child(result_view)
	endless_button = _button(result_box, "ContinueEndless", "Continue Endless", func(): endless_pressed.emit())
	endless_button.hide()
	retry_button = _button(result_box, "RetryDivision", "Retry Division", func(): retry_pressed.emit())
	menu_button = _button(result_box, "ResultClubhouse", "Clubhouse", func(): menu_pressed.emit())

## UI-2: panels use the House frame kit (the color argument is kept for callers).
func _style(_color: Color) -> StyleBox:
	return UiTheme.frame("panel", 14.0, 12.0)

func _label(parent: Control, node_name: String, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _button(parent: Control, node_name: String, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(360, 72)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action, CONNECT_DEFERRED)
	parent.add_child(button)
	return button

func _sheet(node_name: String) -> PanelContainer:
	var sheet := PanelContainer.new()
	sheet.name = node_name
	sheet.add_theme_stylebox_override("panel", UiTheme.frame("menu", 18.0, 16.0))
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.hide()
	add_child(sheet)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	sheet.add_child(box)
	return sheet

## UI-9 (owner's play notes, 2026-11-15): the introduction reads as parts, not a
## paragraph. Who: a kicker (Boss or Championship, the Division), the rival's name,
## the portrait and their line in a speech bubble. What: one card per rule (its
## seal, its name, what it does), the match's figures (target, frames, lane), the
## first-clear reward, and the rival's story behind "Scouting report". Portrait
## stacks the two; landscape sets them side by side. The full text stays in
## intro_body, hidden, for tools and tests.
var intro_columns: BoxContainer
var intro_kicker: Label
var intro_quote: PanelContainer
var intro_quote_text: Label
var intro_rules: VBoxContainer
var intro_facts: HBoxContainer
var intro_reward_text: Label
var intro_story_button: Button
var intro_story: Label
var intro_scroll: ScrollContainer

func _build_intro() -> void:
	intro = _sheet("RivalIntro")
	var intro_box: VBoxContainer = intro.get_child(0)
	intro_box.add_theme_constant_override("separation", 12)
	intro_scroll = ScrollContainer.new()
	intro_scroll.name = "IntroScroll"
	intro_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	intro_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	intro_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	intro_box.add_child(intro_scroll)
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	intro_scroll.add_child(centre)
	intro_columns = BoxContainer.new()
	intro_columns.name = "IntroColumns"
	intro_columns.vertical = true
	intro_columns.alignment = BoxContainer.ALIGNMENT_CENTER
	intro_columns.add_theme_constant_override("separation", 14)
	centre.add_child(intro_columns)
	var who := VBoxContainer.new()
	who.name = "IntroWho"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_theme_constant_override("separation", 6)
	intro_columns.add_child(who)
	intro_kicker = _label(who, "IntroKicker", 16)
	intro_kicker.add_theme_color_override("font_color", UiTheme.BRASS)
	intro_title = _label(who, "IntroTitle", 34)
	intro_portrait = Portrait.new()
	intro_portrait.custom_minimum_size = Vector2(160, 160)
	intro_portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro_portrait.texture_filter = TEXTURE_FILTER_NEAREST
	who.add_child(intro_portrait)
	intro_quote = PanelContainer.new()
	intro_quote.name = "IntroQuote"
	intro_quote.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bubble := StyleBoxFlat.new()
	bubble.bg_color = Color("f1e6cc")
	bubble.set_corner_radius_all(14)
	bubble.content_margin_left = 16
	bubble.content_margin_right = 16
	bubble.content_margin_top = 8
	bubble.content_margin_bottom = 8
	intro_quote.add_theme_stylebox_override("panel", bubble)
	who.add_child(intro_quote)
	intro_quote_text = _label(intro_quote, "IntroQuoteText", 19)
	intro_quote_text.add_theme_color_override("font_color", Color("2a2016"))
	var what := VBoxContainer.new()
	what.name = "IntroWhat"
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.alignment = BoxContainer.ALIGNMENT_CENTER
	what.add_theme_constant_override("separation", 10)
	intro_columns.add_child(what)
	intro_rules = VBoxContainer.new()
	intro_rules.name = "IntroRules"
	intro_rules.add_theme_constant_override("separation", 8)
	what.add_child(intro_rules)
	intro_facts = HBoxContainer.new()
	intro_facts.name = "IntroFacts"
	intro_facts.add_theme_constant_override("separation", 8)
	what.add_child(intro_facts)
	var reward_row := HBoxContainer.new()
	reward_row.name = "IntroRewardRow"
	reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_row.add_theme_constant_override("separation", 10)
	what.add_child(reward_row)
	intro_reward = _reward(reward_row)
	intro_reward_text = _label(reward_row, "IntroReward", 17)
	intro_reward_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro_reward_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	intro_reward_text.add_theme_color_override("font_color", Color("cfe3d6"))
	intro_story_button = Button.new()
	intro_story_button.name = "IntroStoryToggle"
	intro_story_button.flat = true
	intro_story_button.text = "Scouting Report +"
	intro_story_button.add_theme_font_size_override("font_size", 18)
	intro_story_button.add_theme_color_override("font_color", UiTheme.BRASS)
	intro_story_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro_story_button.pressed.connect(func(): _toggle_story())
	what.add_child(intro_story_button)
	intro_story = _label(what, "IntroStory", 18)
	intro_story.add_theme_color_override("font_color", Color("c9d3cf"))
	intro_story.hide()
	intro_body = _label(intro_box, "IntroBody", 22)
	intro_body.hide() # UI-9: the full text, for tools and tests
	intro_button = _button(intro_box, "IntroBegin", "Begin", func(): _finish_intro())

func _toggle_story() -> void:
	intro_story.visible = not intro_story.visible
	intro_story_button.text = "Scouting Report −" if intro_story.visible else "Scouting Report +"

## One rule as a card: its seal, its name and what it does.
func _rule_card(rule: String) -> Control:
	var card := PanelContainer.new()
	card.name = "Rule_" + rule.trim_prefix("boss_rule.")
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0d181d")
	style.border_color = UiTheme.BRASS
	style.border_width_left = 4
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var seal := TextureRect.new()
	seal.name = "Seal"
	seal.texture = RivalArt.rule_badge(rule)
	seal.custom_minimum_size = Vector2(44, 44)
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.visible = seal.texture != null
	row.add_child(seal)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)
	var summary := RivalRules.summary(rule)
	var parts := summary.split(" — ", true, 1)
	var title := _label(text, "RuleName", 21)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.text = parts[0]
	title.add_theme_color_override("font_color", UiTheme.BRASS)
	var effect := _label(text, "RuleEffect", 18)
	effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	effect.text = parts[1].capitalize().substr(0, 1) + parts[1].substr(1) if parts.size() > 1 else ""
	effect.visible = parts.size() > 1
	return card

## A figure of the match: its value over a small caption.
func _fact(value: String, caption: String) -> Control:
	var chip := PanelContainer.new()
	chip.name = "Fact_" + caption.replace(" ", "")
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("13232a")
	style.border_color = Color("3a5158")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	chip.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	chip.add_child(box)
	var number := _label(box, "Value", 22)
	number.text = value
	number.add_theme_color_override("font_color", Color("f0d99b"))
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.clip_text = true
	# UI-55 (owner, 2026-12-03: "Warped Board" cut off on the boss intro): a long
	# value takes more of the row and shrinks to fit its chip, never clipped.
	chip.size_flags_stretch_ratio = clampf(value.length() / 6.0, 1.0, 2.2)
	number.resized.connect(_fit_value.bind(number, 22))
	var what := _label(box, "Caption", 13)
	what.text = caption.to_upper()
	what.add_theme_color_override("font_color", Color("9aa8a6"))
	return chip

## The largest font size, down to 12, at which the label's text fits its width.
static func _fit_value(label: Label, largest: int) -> void:
	var room := label.size.x
	if room <= 0.0: return
	var font := label.get_theme_font("font")
	var size := largest
	while size > 12 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	if label.get_theme_font_size("font_size") != size:
		label.add_theme_font_size_override("font_size", size)

## Places the bar under the session controls; the bubble sits below the status.
func layout(top: float, bubble_top: float) -> void:
	bar.offset_top = top
	bar.offset_bottom = top
	rule_panel.offset_top = top + 64.0
	rule_panel.offset_bottom = top + 64.0
	reaction.position = Vector2(16.0, bubble_top)
	for sheet in [intro, result]:
		sheet.offset_top = top
		sheet.offset_left = 12.0
		sheet.offset_right = -12.0
		sheet.offset_bottom = -12.0

## UI-2: the top bar at `bar_rect` (two rows in portrait) and the reaction bubble
## over the rival's panel at `bubble`.
## `sheet_top` (UI-5): the introduction and result sheets start below the session
## menu button, which stays in reach over them.
func layout_regions(bar_rect: Rect2, bubble: Rect2, portrait: bool, slim: bool = false, sheet_top: float = -1.0, menu_width: float = 0.0) -> void:
	side_box.vertical = false
	# Portrait: title and money on top, score, frames and the rule badge below.
	# Landscape: one row.
	var badges: Control = badge.get_parent()
	var money_slot: Control = money.get_parent()
	# Only the first layout and a change between one and two rows move controls.
	# A hold, cancel or score update can still resize the same row in place.
	if menu_room.get_parent() == null or portrait != _bar_portrait:
		for node in [score_label, frames_label, badges, money_slot]:
			node.get_parent().remove_child(node)
		if menu_room.get_parent() != null:
			menu_room.get_parent().remove_child(menu_room)
		if portrait:
			_top_row.add_child(money_slot)
			for node in [score_label, frames_label, badges]: _bottom_row.add_child(node)
		else:
			for node in [score_label, frames_label, badges, money_slot]: _top_row.add_child(node)
		_top_row.add_child(menu_room)
	menu_room.custom_minimum_size = Vector2(menu_width, 0)
	_bottom_row.visible = portrait
	badge.custom_minimum_size = Vector2(0, 40)
	# The roll view's slim bar: the match and its score only.
	badges.visible = not slim and not (UiTheme.large and portrait) # W21-4: the rival panel opens the rules
	title_label.add_theme_font_size_override("font_size", UiTheme.pick(20, 25))
	_fit_title.call_deferred()
	money.add_theme_font_size_override("font_size", UiTheme.pick(26, 30))
	money_slot.visible = not slim and not money_hidden
	frames_label.visible = not slim
	_bar_width = bar_rect.size.x
	_bar_portrait = portrait
	_set_badge()
	_bar_slim = slim
	_fit_bar()
	# A phone's slim bar has no room for the Division or the rival; a wide one has.
	_slim = slim and bar_rect.size.x < 400.0
	title_label.text = _titles[1 if _slim else 0]
	title_label.custom_minimum_size.x = 0
	# Placed after the rows are rearranged, so the bar shrinks to the new content.
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.custom_minimum_size = bar_rect.size
	bar.position = bar_rect.position
	bar.size = Vector2.ZERO
	bar.size = bar_rect.size
	_fit_bar() # again with the title in place
	bar.size = Vector2.ZERO
	bar.size = bar_rect.size
	rule_panel.offset_top = bar_rect.end.y + 8.0
	rule_panel.offset_bottom = bar_rect.end.y + 8.0
	reaction.position = bubble.position
	reaction.custom_minimum_size = Vector2(bubble.size.x, 0)
	reaction.size = Vector2(bubble.size.x, 0)
	# Portrait: the bubble covers the info row and no more (it used to run over the
	# top of the hand under it), so its portrait and text are sized to that row.
	reaction_portrait.custom_minimum_size = Vector2(56, 56) if not portrait else Vector2(40, 40)
	if portrait != _reaction_portrait:
		_reaction_portrait = portrait
		reaction.add_theme_stylebox_override("panel", UiTheme.frame("panel", 14.0, 8.0 if portrait else 10.0))
	reaction_text.custom_minimum_size.x = maxf(bubble.size.x - 28.0 - reaction_portrait.custom_minimum_size.x - 10.0, 80.0)
	reaction_text.add_theme_font_size_override("font_size", UiTheme.pick(18 if portrait else 17, 22))
	for sheet in [intro, result]:
		sheet.offset_top = sheet_top if sheet_top >= 0.0 else bar_rect.position.y
		sheet.offset_left = 12.0
		sheet.offset_right = -12.0
		sheet.offset_bottom = -12.0
	if result.visible and not is_equal_approx(result.size.x, _result_width):
		_result_width = result.size.x
		_fit_result()

## The bar never grows past its region (it would run under the session menu
## button): a long score, frame count and two-rule badge step down in size until
## the row fits, and as a last resort the frame count is cut short.
const BAR_STEPS := [[28, 18, 18], [28, 16, 16], [26, 15, 16], [24, 15, 15], [22, 14, 15], [20, 14, 14]] # score, frames, badge
## W21-4: the same steps with Larger Text on, for portrait's two rows (which have no
## badge) and for a single row; none goes under the setting's floor.
const LARGE_STEPS := [[40, 26, 22], [34, 24, 22], [30, 22, 20], [26, 20, 20], [24, 20, 20], [22, 20, 20]]
const LARGE_ROW_STEPS := [[34, 25, 23], [30, 23, 21], [28, 22, 20], [26, 20, 20], [24, 20, 20], [22, 20, 20]]
var result_sections: VBoxContainer
var result_view: VBoxContainer
var menu_room: Control
var _bar_width := 0.0
var _bar_slim := false

var _reaction_portrait := false
var _badge_raw := ""
var _bar_portrait := true
## Portrait stacks a champion's two rules; landscape has room for one line.
func _set_badge() -> void:
	badge.text = _badge_raw.replace(" + ", " +\n") if _bar_portrait else _badge_raw

## Lines the rule badge takes on a portrait bar: two for a champion's two rules.
func badge_lines() -> int:
	return _badge_raw.count(" + ") + 1

## How much taller than its usual two rows portrait's bar must be for the badge as
## it really measures: a stacked two-rule badge, or one whose ⓘ falls back to a
## taller system font on another machine. The lab reserves this much more.
const BAR_USUAL := 106.0 # frame, the money row, the gap and a 40 px badge row
func bar_extra() -> float:
	if _badge_raw.is_empty() or UiTheme.large: # W21-4: no badge in that bar
		return 0.0
	var rows: float = bar.get_theme_stylebox("panel").get_minimum_size().y + money.get_parent().custom_minimum_size.y + 2.0
	return maxf(0.0, ceilf(rows + badge.get_parent().get_combined_minimum_size().y - BAR_USUAL))

func toggle_rules() -> void:
	rule_panel.visible = not rule_panel.visible

## W21-4: with Larger Text a long title steps down, then gives way to its short form
## ("Boss 3/3": the panel under the bar names the rival), so it is not cut mid-word.
func _fit_title() -> void:
	if not UiTheme.large or title_label.size.x <= 0.0: return
	var room := title_label.size.x
	for words in ([_titles[1]] if _slim else _titles):
		for px in range(25, UiTheme.floor_px() - 1, -1):
			if title_label.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room: continue
			title_label.text = words
			title_label.add_theme_font_size_override("font_size", px)
			return
	title_label.text = _titles[1] if room > 90.0 else ""

func _fit_bar() -> void:
	if _bar_width <= 0.0:
		return
	var row: Control = score_label.get_parent()
	var room: float = _bar_width - bar.get_theme_stylebox("panel").get_minimum_size().x
	frames_label.clip_text = false
	frames_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var steps: Array = BAR_STEPS.slice(4 if _bar_slim else 0)
	if UiTheme.large: steps = LARGE_STEPS if _bar_portrait and not _bar_slim else LARGE_ROW_STEPS
	for step in steps:
		score_label.add_theme_font_size_override("font_size", step[0])
		frames_label.add_theme_font_size_override("font_size", step[1])
		# A stacked two-rule badge is 16 at most, so the bar's extra height is fixed.
		badge.add_theme_font_size_override("font_size", mini(step[2], 16) if badge.text.contains("\n") else step[2])
		# Measured here: a Label's own minimum size lags a font change by a frame.
		var need := 0.0
		for child in row.get_children():
			if not child.visible: continue
			if need > 0.0: need += row.get_theme_constant("separation")
			if child is Label and not child.clip_text:
				need += child.get_theme_font("font").get_string_size(child.text, HORIZONTAL_ALIGNMENT_LEFT, -1, child.get_theme_font_size("font_size")).x
			else:
				need += child.get_combined_minimum_size().x
		if need <= room:
			return
	frames_label.clip_text = true
	frames_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _bar_label(parent: Control, node_name: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

## The money slot (UI-A1-C keeps $ in its own place on the bar).
func show_money(amount: int) -> void:
	money.text = "$%d" % amount

## view: {text, badge ("" hides it), rule_text}
func show_match(view: Dictionary) -> void:
	info.text = view.text
	_titles = [view.get("title", view.text), view.get("short_title", view.get("title", view.text))]
	title_label.text = _titles[1 if _slim else 0]
	_fit_title()
	score_label.text = view.get("score", "")
	frames_label.text = view.get("frames", "")
	_badge_raw = view.badge
	_set_badge()
	badge.visible = not view.badge.is_empty()
	_fit_bar()
	rule_text.text = view.rule_text
	if badge.visible == false:
		rule_panel.hide()

func show_reaction(rival: Dictionary, key: String) -> void:
	if key.is_empty():
		reaction.hide()
		return
	_portrait(reaction_portrait, rival, key)
	last_line = RivalLines.line(rival, key)
	reaction_text.text = "%s: “%s”" % [rival.name, last_line]
	reaction.show()

func hide_reaction() -> void:
	reaction.hide()

func _portrait(portrait: Portrait, rival: Dictionary, mood: String) -> void:
	current_rival = rival
	portrait.texture = RivalArt.portrait(rival.get("id", ""), mood)
	portrait.color = Color.from_string(rival.get("color", "#9fd8ff"), Color(0.6, 0.8, 1.0))
	portrait.initials = rival.get("initials", "")
	portrait.mood = mood
	portrait.still = reduced_motion
	portrait.age = 0
	portrait.queue_redraw()

## The rival's entrance. It stays until the player presses its button (UI-8, owner's
## play notes, 2026-11-15: it used to advance on its own after a few seconds); a rival
## already met gets the short version. Reduced motion: no fade.
## `match_info` (UI-9): {rules (ids), frames, lane (its name, "" for House Oil), kicker}.
func show_intro(rival: Dictionary, target: int, rule_summary: String, reward: String, seen_before: bool, match_info: Dictionary = {}) -> void:
	_portrait(intro_portrait, rival, "entrance")
	intro_reward.texture = ItemArt.slot(RivalArt.entry(rival.get("id", "")).get("reward", ""), "icon")
	intro_reward.visible = intro_reward.texture != null
	intro_button.icon = RivalArt.rule_badge(rival.get("rule", ""))
	intro_button.expand_icon = true
	intro_button.add_theme_constant_override("icon_max_width",32)
	UiTheme.centre_words(intro_button, 32 if intro_button.icon != null else 0)
	intro_title.text = String(rival.name)
	var frames := int(match_info.get("frames", 2))
	var frames_words := {1: "one frame", 2: "two frames", 3: "three frames"}
	var body := "Posted target %d in %s.\n%s\n%s" % [target, frames_words.get(frames, str(frames) + " frames"), rule_summary, reward]
	var entrance := RivalLines.line(rival, "entrance") # one line for the whole introduction
	intro_line = entrance
	if not seen_before:
		body = rival.intro + "\n\n" + body + "\n\n“%s”" % entrance
	intro_body.text = body
	intro_kicker.text = String(match_info.get("kicker", "Boss match")).to_upper()
	intro_quote_text.text = "“%s”" % entrance
	intro_quote.visible = not entrance.is_empty()
	for child in intro_rules.get_children():
		intro_rules.remove_child(child)
		child.queue_free()
	var rules: Array = match_info.get("rules", [rival.get("rule", "")] + rival.get("extra_rules", []))
	for rule in rules:
		if not String(rule).is_empty(): intro_rules.add_child(_rule_card(rule))
	for child in intro_facts.get_children():
		intro_facts.remove_child(child)
		child.queue_free()
	intro_facts.add_child(_fact(str(target), "Target"))
	intro_facts.add_child(_fact(str(frames), "Frames"))
	if not String(match_info.get("lane", "")).is_empty():
		intro_facts.add_child(_fact(String(match_info.lane), "Lane"))
	intro_reward_text.text = reward # the whole line: "First clear: …" or already earned (UI-73)
	intro_story.text = String(rival.get("intro", ""))
	intro_story.visible = false
	intro_story_button.text = "Scouting Report +"
	intro_story_button.visible = not intro_story.text.is_empty()
	intro_scroll.scroll_vertical = 0
	intro.show()
	intro.modulate.a = 1.0
	if not reduced_motion:
		intro.modulate.a = 0.0
		create_tween().tween_property(intro, "modulate:a", 1.0, 0.3)
	intro_button.grab_focus()

func _process(delta: float) -> void:
	var compact := size.x > size.y
	# UI-9: landscape sets who and what side by side; portrait stacks them.
	intro_columns.vertical = not compact
	intro_portrait.custom_minimum_size = Vector2(120,120) if compact else Vector2(160,160)
	intro_button.custom_minimum_size.y = 52 if compact else 72
	intro.get_child(0).add_theme_constant_override("separation", 6 if compact else 12)
	intro_title.add_theme_font_size_override("font_size", 28 if compact else 34)
	intro_quote_text.custom_minimum_size.x = minf(maxf(intro.size.x * (0.4 if compact else 0.8) - 40.0, 160.0), 460.0)
	# UI-56 (owner, 2026-12-03: "use the larger image of the rival"): the sheet has room.
	# UI-65: it gives up height (to 150) before the sheet would scroll.
	result_portrait.custom_minimum_size = Vector2(112,112) if compact else Vector2.ONE * result_portrait_fit
	result.get_child(0).add_theme_constant_override("separation",4 if compact else 12)
	for portrait in [intro_portrait, reaction_portrait, result_portrait]: portrait.still = reduced_motion

func _finish_intro() -> void:
	if not intro.visible:
		return
	intro.hide()
	intro_done.emit()

func show_result(title: String, body: String, won: bool, retry_label: String = "Retry Division", sections: Dictionary = {}) -> void:
	_portrait(result_portrait, current_rival, "defeated" if won else "victorious")
	result_portrait.visible = result_portrait.texture != null
	result_reward.texture = ItemArt.slot(RivalArt.entry(current_rival.get("id", "")).get("reward", ""), "icon")
	result_reward.visible = won and result_reward.texture != null
	result_title.text = title
	result_body.text = body
	result_body.visible = sections.is_empty()
	result_title.visible = sections.is_empty() # the sections carry a shorter headline
	_build_sections(sections, won)
	_fit_result()
	_reveal_last_division()
	retry_button.text = "New Run" if won else retry_label
	endless_button.hide()
	result.show()
	retry_button.grab_focus()

## UI-68 (owner, 2026-12-04: "have the Matches window open and visually scroll to
## the last division"): once the sheet has settled, a beat at D1, then the matches
## ease sideways to the last Division played. Reduced motion jumps there. A touch,
## click or wheel on the matches stops the glide where it is.
const REVEAL_WAIT := 0.45
const REVEAL_TIME := 0.9
var matches_scroll: ScrollContainer
var _reveal: Tween

func _reveal_last_division() -> void:
	if _reveal != null: _reveal.kill()
	var scroll := matches_scroll
	if scroll == null: return
	for i in 6: # after _fit_result's four frames, so the widths are final
		await get_tree().process_frame
		if not is_instance_valid(scroll) or not scroll.is_visible_in_tree(): return
	var end := _matches_end(scroll)
	if end <= 0: return
	if reduced_motion:
		scroll.scroll_horizontal = end
		return
	_reveal = create_tween()
	_reveal.tween_interval(REVEAL_WAIT)
	_reveal.tween_property(scroll, "scroll_horizontal", end, REVEAL_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

## How far the matches scroll at most: the last Division's column at the right edge.
static func _matches_end(scroll: ScrollContainer) -> int:
	var bar := scroll.get_h_scroll_bar()
	return int(maxf(bar.max_value - bar.page, 0.0))

## True while the matches are gliding to the last Division.
func revealing_matches() -> bool:
	return _reveal != null and _reveal.is_valid() and _reveal.is_running()

## The result reads as one centred block: the body takes the height its text needs
## (scrolling only when the sheet cannot hold it), not all the height there is.
var result_portrait_fit := 240.0

func _fit_result() -> void:
	var scroll: ScrollContainer = result_sections.get_parent()
	var box: VBoxContainer = scroll.get_parent()
	scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result_portrait_fit = 240.0
	for i in 4:
		await get_tree().process_frame
		if not is_inside_tree() or not result.visible: return
		var others := 0.0
		for child in box.get_children():
			if child != scroll and (child as Control).visible:
				others += (child as Control).get_combined_minimum_size().y + box.get_theme_constant("separation")
		var room := maxf(result.size.y - 32.0 - others, 80.0)
		var needed := result_sections.get_combined_minimum_size().y
		scroll.custom_minimum_size.y = minf(needed, room)
		# UI-65 (owner, 2026-12-04: only the matches scroll): in portrait, a smaller
		# portrait makes room before the sheet scrolls.
		if needed > room + 0.5 and result_portrait.visible and size.y > size.x:
			result_portrait_fit = maxf(150.0, result_portrait.custom_minimum_size.y - (needed - room))
			result_portrait.custom_minimum_size = Vector2.ONE * result_portrait_fit

const WON := Color("95d9cb")
const LOST := Color("e08a7a")
const NOTE := Color("9aa8a6")

## sections: {subtitle, stats: [[value, caption]], matches: [{division, kind, score,
## target, won}], highlights: [text], goals: [{name, progress, threshold}], notes: [text]}.
func _build_sections(sections: Dictionary, won: bool) -> void:
	for child in result_view.get_children():
		result_view.remove_child(child)
		child.queue_free()
	result_view.visible = not sections.is_empty()
	matches_scroll = null
	if sections.is_empty(): return
	# UI-11: a rival's parting shot is a quote, set a little smaller than a title.
	var headline := _label(result_view, "ResultHeadline", 28 if bool(sections.get("quip", false)) else 34)
	headline.text = String(sections.get("headline", ""))
	var subtitle := _label(result_view, "ResultSubtitle", 22 if won else 36) # UI-56: a loss in large type
	subtitle.text = String(sections.get("subtitle", ""))
	subtitle.add_theme_color_override("font_color", WON if won else LOST)
	var tiles := HBoxContainer.new()
	tiles.name = "ResultStats"
	tiles.add_theme_constant_override("separation", 8)
	result_view.add_child(tiles)
	var recap: Dictionary = sections.get("recap", {})
	for stat in sections.get("stats", []):
		if stat[1] == "Total" and not recap.is_empty():
			var details := _tile_button(String(stat[0]), "Breakdown")
			tiles.add_child(details)
			details.accessibility_name = "Total %s. Score breakdown" % stat[0]
			details.pressed.connect(_show_breakdown.bind(recap, details))
		elif stat[1] == "Run" and not scores_label.is_empty():
			scores_button = _tile_button("Run %s" % stat[0], scores_label)
			scores_button.name = "ResultScores"
			scores_button.accessibility_name = "Run %s. %s" % [stat[0], scores_label]
			scores_button.pressed.connect(func(): scores_pressed.emit())
			tiles.add_child(scores_button)
		else:
			tiles.add_child(_tile(String(stat[0]), String(stat[1])))
	# UI-40 (owner, 2026-11-23): what was kept and the goals are on the award page.
	var matches: Array = sections.get("matches", [])
	if not matches.is_empty():
		_section_heading("Matches")
		result_view.add_child(_matches_frame(matches))
	# UI-40: the Career's progress as a bar of rivals defeated (was a line of text).
	var rivals: Dictionary = sections.get("rivals", {})
	if int(rivals.get("threshold", 0)) > 0 and int(rivals.get("progress", 0)) > 0:
		_section_heading("Career")
		var bar := _goal_row(rivals)
		bar.name = "ResultRivals"
		result_view.add_child(bar)
	for text in sections.get("notes", []):
		var note := _label(result_view, "ResultNote", 16)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		note.text = String(text)
		note.add_theme_color_override("font_color", NOTE)

## UI-65 (owner, 2026-12-04): the matches sit in their own frame, the only part of
## the sheet that scrolls: one row per match kind (named in a fixed column on the
## left) and one column per Division, scrolling sideways. Every row is the same
## height so the kind names line up with their chips.
const CHIP_SIZE := Vector2(150, 66)
const MATCH_HEAD := 26.0

func _matches_frame(matches: Array) -> Control:
	var frame := PanelContainer.new()
	frame.name = "ResultMatches"
	var style := _flat(Color("101b20", 0.7), Color(UiTheme.BRASS, 0.55))
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 6
	frame.add_theme_stylebox_override("panel", style)
	# The stylized part: a brass diamond on each corner, over the thin line.
	frame.draw.connect(func():
		for corner in [Vector2.ZERO, Vector2(frame.size.x, 0), Vector2(0, frame.size.y), frame.size]:
			var c := Vector2(4.0 if corner.x == 0 else frame.size.x - 4.0, 4.0 if corner.y == 0 else frame.size.y - 4.0)
			frame.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]), UiTheme.BRASS))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	frame.add_child(body)
	var kinds: Array = []
	var divisions: Array = []
	for m in matches:
		if String(m.get("kind", "")) not in kinds: kinds.append(String(m.get("kind", "")))
		if int(m.get("division", 1)) not in divisions: divisions.append(int(m.get("division", 1)))
	# UI-74 (owner, 2026-12-04: "a shade lighter ... or a right border"): the kind
	# names sit on a lighter column with a thin line at its right, so chips scrolling
	# under its edge read as passing behind it.
	var column := PanelContainer.new()
	column.name = "MatchKindsColumn"
	var column_style := _flat(Color("1c2c33"), Color(UiTheme.BRASS, 0.45))
	column_style.set_border_width_all(0)
	column_style.border_width_right = 1
	column_style.set_corner_radius_all(4)
	column_style.content_margin_left = 8
	column_style.content_margin_right = 10
	column_style.content_margin_top = 0
	column_style.content_margin_bottom = 12 # level with the chips above the scroll bar
	column.add_theme_stylebox_override("panel", column_style)
	body.add_child(column)
	var names := VBoxContainer.new()
	names.name = "MatchKinds"
	names.add_theme_constant_override("separation", 6)
	column.add_child(names)
	var corner_gap := Control.new()
	corner_gap.custom_minimum_size.y = MATCH_HEAD
	names.add_child(corner_gap)
	for kind in kinds:
		var label := Label.new()
		label.name = "MatchKind"
		label.text = kind.capitalize()
		label.custom_minimum_size.y = CHIP_SIZE.y
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override("font_color", NOTE)
		names.add_child(label)
	var scroll := ScrollContainer.new()
	scroll.name = "MatchesScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	matches_scroll = scroll
	scroll.gui_input.connect(func(event): # the player takes over from the glide
		if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventScreenDrag:
			if _reveal != null: _reveal.kill())
	var pad := MarginContainer.new() # room under the chips for the scroll bar
	pad.add_theme_constant_override("margin_bottom", 12)
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL # UI-66: fills a frame it does not span
	scroll.add_child(pad)
	var grid := GridContainer.new()
	grid.name = "MatchesGrid"
	grid.columns = divisions.size()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	pad.add_child(grid)
	for d in divisions:
		var label := Label.new()
		label.name = "MatchDivision"
		label.text = "D%d" % d
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.y = MATCH_HEAD
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", NOTE)
		grid.add_child(label)
	for kind in kinds:
		for d in divisions:
			var found: Array = matches.filter(func(m): return String(m.get("kind", "")) == kind and int(m.get("division", 1)) == d)
			if found.is_empty(): # a Division that ended before this match
				var gap := Control.new()
				gap.custom_minimum_size = CHIP_SIZE
				gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(gap)
			else:
				grid.add_child(_match_chip(found[0]))
	return frame

func _section_heading(text: String) -> void:
	var heading := _label(result_view, "ResultHeading", 20)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.text = text.to_upper()
	heading.add_theme_color_override("font_color", UiTheme.SEA_GLASS)

static func _flat(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	return style

func _tile(value: String, caption: String) -> Control:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", _flat(Color("16242b"), Color("2f474f")))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	tile.add_child(box)
	var number := Label.new()
	number.text = value
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 26)
	number.add_theme_color_override("font_color", UiTheme.IVORY)
	box.add_child(number)
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", NOTE)
	box.add_child(label)
	return tile

## W19-13d (Astra's P2 recap; owner, 2026-12-17: adopted with a style/layout check):
## the Total tile opens the run's Breakdown. The whole tile is the button: the tile's
## look, with a brass caption and edge to show it opens, and a brass edge on focus.
func _tile_button(value: String, caption: String) -> Button:
	var button := Button.new()
	button.name = "Breakdown"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal := _flat(Color("16242b"), Color(UiTheme.BRASS, 0.55))
	var lit := _flat(Color("1d3038"), UiTheme.BRASS)
	for key in ["normal", "disabled"]:
		button.add_theme_stylebox_override(key, normal)
	for key in ["hover", "pressed", "hover_pressed", "focus"]:
		button.add_theme_stylebox_override(key, lit)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(box)
	var number := _text(value, 26, UiTheme.IVORY)
	number.name = "Value"
	box.add_child(number)
	box.add_child(_text(caption, 15, UiTheme.BRASS))
	return button

## The Breakdown, a second side of the result sheet (so the sheet and its matches keep
## their height), drawn as the score review is: the RUN plaque joined to its pill and
## the run's points on the brass plate; the biggest gains in an inset, each with its
## art, its points and its share of the run; and, when two Charms' order mattered, the
## pair by slot with the score as played and as swapped on brass plates. Back returns
## to the same place on the sheet.
const BREAKDOWN_WIDTH := 520.0
const CAPTION := Color(0.957, 0.902, 0.804, 0.62) # ivory, quiet (the rack stats' caption)
const PLATE_INK := Color("1c140a")
const DARK := Color(0.03, 0.05, 0.07, 0.7)

func _show_breakdown(recap: Dictionary, trigger: Button) -> void:
	var overview: Control = result.get_child(0)
	overview.hide()
	var scroll := ScrollContainer.new()
	scroll.name = "RunBreakdown"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	result.add_child(scroll)
	var page := VBoxContainer.new()
	page.name = "Page"
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 14)
	scroll.add_child(page)
	var order: Dictionary = recap.order
	var wide := size.x > size.y and not order.is_empty()
	# Turning the screen while it is open lays the page out again for the new shape.
	scroll.resized.connect(func():
		if is_instance_valid(scroll) and not scroll.is_queued_for_deletion() and (size.x > size.y and not order.is_empty()) != wide:
			result.remove_child(scroll) # the new page keeps the name RunBreakdown
			scroll.queue_free()
			_show_breakdown(recap, trigger), CONNECT_DEFERRED)
	_breakdown_head(page, recap)
	var columns: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	columns.name = "Columns"
	columns.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columns.add_theme_constant_override("separation", 28 if wide else 14)
	page.add_child(columns)
	var width := minf(BREAKDOWN_WIDTH, maxf(result.size.x - 48.0, 280.0))
	var gains := _breakdown_column(columns, "GainsColumn", width)
	_breakdown_section(gains, "Biggest Gains")
	var list := PanelContainer.new()
	list.name = "Gains"
	list.add_theme_stylebox_override("panel", ScorePanel.inset_style(10.0))
	gains.add_child(list)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	list.add_child(rows)
	for i in recap.gains.size():
		_gain_row(rows, recap.gains[i], i + 1, int(recap.total))
	if recap.gains.is_empty():
		_breakdown_caption(rows, "No points banked.")
	else:
		_breakdown_caption(gains, "Each repeat counts toward the item that scored.")
	if not order.is_empty():
		_charm_order(_breakdown_column(columns, "OrderColumn", width), order)
	var back := _button(page, "BackToResults", "Back to Results", func():
		scroll.queue_free()
		overview.show()
		trigger.grab_focus()
		_fit_result())
	back.custom_minimum_size.y = 56
	back.grab_focus()

func _breakdown_column(parent: Control, node_name: String, width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = node_name
	column.custom_minimum_size.x = width
	column.add_theme_constant_override("separation", 10)
	parent.add_child(column)
	return column

## "RUN" on the dark plaque joined to "BREAKDOWN" on an ivory pill, and the points
## banked on the brass plate (since the first frame the recap saw, for an older save).
func _breakdown_head(parent: Control, recap: Dictionary) -> void:
	var head := HBoxContainer.new()
	head.name = "BreakdownHead"
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 14)
	parent.add_child(head)
	var joined := HBoxContainer.new()
	joined.add_theme_constant_override("separation", 0)
	head.add_child(joined)
	var plaque := ScorePanel._title_pill("RunPlaque", DARK, true)
	plaque.add_child(_text("RUN", 20, UiTheme.BRASS))
	joined.add_child(plaque)
	var pill := ScorePanel._title_pill("BreakdownPill", UiTheme.IVORY, false)
	pill.add_child(_text("BREAKDOWN", 20, Color(0.05, 0.06, 0.08)))
	joined.add_child(pill)
	var plate := PanelContainer.new()
	plate.name = "TotalPlate"
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.add_theme_stylebox_override("panel", ScorePanel.plate_style())
	head.add_child(plate)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	plate.add_child(line)
	var total := _text(str(int(recap.total)), 26, PLATE_INK)
	total.name = "BreakdownTotal"
	line.add_child(total)
	var unit := _text("PTS" if int(recap.first) <= 1 else "PTS SINCE FRAME %d" % int(recap.first), 14, Color(PLATE_INK, 0.75))
	unit.name = "TotalUnit"
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	line.add_child(unit)

## One gain: its rank on a dark chip, the item's art (a card icon for a base), its
## name, the points it added and, under them, its share of the run as a bar.
func _gain_row(parent: Control, entry: Dictionary, rank: int, total: int) -> void:
	var holder := VBoxContainer.new()
	holder.name = "Gain%d" % rank
	holder.add_theme_constant_override("separation", 4)
	parent.add_child(holder)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	holder.add_child(row)
	var chip := ScorePanel._title_pill("Rank", DARK, true)
	(chip.get_theme_stylebox("panel") as StyleBoxFlat).set_corner_radius_all(4)
	chip.add_child(_text(str(rank), 16, UiTheme.BRASS))
	row.add_child(chip)
	row.add_child(_art(entry.id))
	var named := _text(String(entry.name), 20, UiTheme.IVORY)
	named.name = "Source"
	named.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.clip_text = true
	named.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(named)
	var gain := _text("+%d" % int(entry.points), 22, ScorePanel.VALUE_INK)
	gain.name = "Gain"
	row.add_child(gain)
	var unit := _text("PTS", 13, Color(ScorePanel.VALUE_INK, 0.7))
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(unit)
	var share := ProgressBar.new()
	share.name = "Share"
	share.show_percentage = false
	share.custom_minimum_size.y = 5
	share.max_value = maxi(total, 1)
	share.value = int(entry.points)
	share.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(UiTheme.IVORY, 0.08)
	back.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(ScorePanel.VALUE_INK, 0.85)
	fill.set_corner_radius_all(2)
	share.add_theme_stylebox_override("background", back)
	share.add_theme_stylebox_override("fill", fill)
	holder.add_child(share)

## The frame where two Charms' order mattered most: each by slot with its Mult on a
## pill, then the frame as played and as swapped on brass plates.
func _charm_order(column: VBoxContainer, order: Dictionary) -> void:
	_breakdown_section(column, "Charm Order")
	var frame := ScorePanel._title_pill("FramePlaque", DARK, true)
	(frame.get_theme_stylebox("panel") as StyleBoxFlat).set_corner_radius_all(4)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.add_child(_text("FRAME %d" % int(order.frame), 16, UiTheme.BRASS))
	column.add_child(frame)
	var list := PanelContainer.new()
	list.name = "OrderCharms"
	list.add_theme_stylebox_override("panel", ScorePanel.inset_style(10.0))
	column.add_child(list)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	list.add_child(rows)
	for entry in order.slots:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		rows.add_child(row)
		var chip := ScorePanel._title_pill("Slot", DARK, true)
		(chip.get_theme_stylebox("panel") as StyleBoxFlat).set_corner_radius_all(4)
		chip.add_child(_text("SLOT %d" % int(entry.slot), 14, UiTheme.BRASS))
		row.add_child(chip)
		row.add_child(_art(entry.id))
		var named := _text(String(entry.name), 20, UiTheme.IVORY)
		named.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		named.clip_text = true
		named.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(named)
		var pill := ScorePanel._title_pill("MultPill", ScorePanel.MULT_INK, true)
		(pill.get_theme_stylebox("panel") as StyleBoxFlat).set_corner_radius_all(4)
		pill.add_child(_text("%s%s MULT" % [entry.op, String.num(float(entry.amount), 2).trim_suffix(".0")], 15, Color(0.05, 0.06, 0.08)))
		row.add_child(pill)
	var plates := HBoxContainer.new()
	plates.name = "OrderPlates"
	plates.add_theme_constant_override("separation", 10)
	column.add_child(plates)
	_order_plate(plates, "PLAYED", int(order.banked), int(order.banked) >= int(order.swapped))
	_order_plate(plates, "SWAPPED", int(order.swapped), int(order.swapped) > int(order.banked))
	var better := int(order.banked) - int(order.swapped)
	_breakdown_caption(column, ("Your order scored %d more." % better) if better >= 0 else ("Swapped, it would have scored %d more." % -better))
	_breakdown_caption(column, "×Mult also multiplies earlier +Mult bonuses.")

func _order_plate(parent: Control, kind: String, points: int, best: bool) -> void:
	var card := PanelContainer.new()
	card.name = kind.capitalize() + "Order"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ScorePanel.inset_style(8.0))
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(_text(kind, 15, UiTheme.BRASS if best else CAPTION))
	var plate := PanelContainer.new()
	plate.name = "Plate"
	plate.add_theme_stylebox_override("panel", ScorePanel.plate_style())
	plate.modulate = Color.WHITE if best else Color(1, 1, 1, 0.55)
	box.add_child(plate)
	var shown := _text(str(points), 24, PLATE_INK)
	shown.name = "Points"
	plate.add_child(shown)

## The item's card art, or the card icon for a base or a clean release.
func _art(id: String) -> TextureRect:
	var art := TextureRect.new()
	art.custom_minimum_size = Vector2(34, 34)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.texture = ItemArt.slot(id, "icon") as Texture2D
	if art.texture == null:
		art.texture = load("res://assets/ui/cards/%s.svg" % ("value" if id == "accuracy" else "pin"))
	return art

## A small-capitals heading between two hairline brass rules (the rack stats' heading).
func _breakdown_section(parent: Control, text: String) -> void:
	var row := HBoxContainer.new()
	row.name = text.to_pascal_case() + "Heading"
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	for side in 2:
		var rule := ColorRect.new()
		rule.custom_minimum_size.y = 1
		rule.color = Color(UiTheme.BRASS, 0.4)
		rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(rule)
		if side == 0:
			row.add_child(_text(text.to_upper(), 15, UiTheme.BRASS))

func _breakdown_caption(parent: Control, text: String) -> void:
	var said := _text(text, 15, CAPTION)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(said)

func _text(text: String, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	return label

func _match_chip(m: Dictionary) -> Control:
	var won: bool = bool(m.get("won", false))
	var chip := PanelContainer.new()
	chip.custom_minimum_size = CHIP_SIZE
	# UI-66 (owner, 2026-12-04): too few Divisions to span the frame, the chips widen to fill it.
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _flat(Color("1b3330") if won else Color("3a2224"), WON if won else LOST))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(box)
	var label := Label.new()
	label.text = "%s  %d / %d" % ["✓" if won else "✗", int(m.get("score", 0)), int(m.get("target", 0))]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18) # UI-65: a little larger
	label.add_theme_color_override("font_color", UiTheme.IVORY)
	box.add_child(label)
	# UI-64 (owner, 2026-12-03): each frame's mark under the score, as a scorecard's
	# boxes: X a strike, / a spare, else the pins down.
	var marks: Array = m.get("marks", [])
	if not marks.is_empty():
		var row := HBoxContainer.new()
		row.name = "FrameMarks"
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 4)
		box.add_child(row)
		for mark in marks:
			var cell := Label.new()
			cell.name = "FrameMark"
			cell.text = String(mark)
			cell.custom_minimum_size = Vector2(26, 24)
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cell.add_theme_font_size_override("font_size", 16)
			var special := String(mark) in ["X", "/"]
			cell.add_theme_color_override("font_color", UiTheme.BRASS if special else UiTheme.IVORY)
			var cell_style := _flat(Color(UiTheme.BRASS, 0.14) if special else Color("0d161b"), Color(WON if won else LOST, 0.45))
			cell_style.set_border_width_all(1)
			cell_style.set_corner_radius_all(3)
			cell_style.set_content_margin_all(1)
			cell.add_theme_stylebox_override("normal", cell_style)
			row.add_child(cell)
	return chip

func _goal_row(goal: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_label := Label.new()
	name_label.text = String(goal.get("name", ""))
	name_label.custom_minimum_size.x = 170
	name_label.add_theme_font_size_override("font_size", 18)
	row.add_child(name_label)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = maxi(int(goal.get("threshold", 1)), 1)
	bar.value = mini(int(goal.get("progress", 0)), int(bar.max_value))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 14
	bar.add_theme_stylebox_override("background", _flat(Color("0d161b"), Color("2f474f")))
	var fill := _flat(UiTheme.BRASS, UiTheme.BRASS)
	fill.set_content_margin_all(0)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	var count := Label.new()
	count.text = "%d/%d" % [mini(int(goal.get("progress", 0)), int(goal.get("threshold", 1))), int(goal.get("threshold", 1))]
	count.add_theme_font_size_override("font_size", 18)
	row.add_child(count)
	return row

func hide_result() -> void:
	result.hide()

## Controls that take touches (the lab ignores throws over them).
func blocking_controls() -> Array:
	return [bar, rule_panel, intro, result]

func _reward(parent: Node) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "RewardIdentity"
	icon.custom_minimum_size = Vector2(40,40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

## Adjacent, stable rule seals; inspectable text remains on the existing button.
func show_extra_rule_badges(rules: Array) -> void:
	# PERF-8: called every frame; the seals' art is looked up only when the rules change.
	if extra_rule_badges.get_meta("rules", []) == rules:
		extra_rule_badges.visible = badge.visible and bool(extra_rule_badges.get_meta("any_art", false))
		return
	extra_rule_badges.set_meta("rules", rules.duplicate())
	extra_rule_badges.set_meta("any_art", rules.any(func(r): return RivalArt.rule_badge(r) != null))
	extra_rule_badges.visible = badge.visible and bool(extra_rule_badges.get_meta("any_art"))
	for child in extra_rule_badges.get_children():
		extra_rule_badges.remove_child(child)
		child.queue_free()
	for rule in rules:
		if RivalArt.rule_badge(rule) == null: continue # no seal art yet: no empty slot on the bar
		var seal := TextureRect.new()
		seal.texture = RivalArt.rule_badge(rule)
		seal.custom_minimum_size = Vector2(32, 32)
		seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.texture_filter = TEXTURE_FILTER_NEAREST
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal.set_meta("rule", rule)
		extra_rule_badges.add_child(seal)
