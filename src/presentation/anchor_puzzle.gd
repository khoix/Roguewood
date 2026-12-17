extends PanelContainer
## Leave One Standing uses Practice's lane, physical rack and frame resolver.
## The only durable state is today's local best, separate from the League saves.
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const Items = preload("res://src/presentation/item_assets.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const GOAL := 1000

var best := 0
var hint_button: Button
var hint: Label
var _header: BoxContainer
var _bonuses: BoxContainer
var _headline: Label
var _record: Label
var _path := ""
var _date := ""

func _ready() -> void:
	name = "AnchorPuzzle"
	add_theme_stylebox_override("panel", UiTheme.frame("menu", 14, 12))
	var body := VBoxContainer.new()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(body)
	body.add_theme_constant_override("separation", 8)
	_header = BoxContainer.new()
	body.add_child(_header)
	_headline = _line(_header, "", UiTheme.BRASS, 20)
	_record = _line(_header, "", UiTheme.SEA_GLASS, 18)
	_bonuses = BoxContainer.new()
	_bonuses.add_theme_constant_override("separation", 10)
	body.add_child(_bonuses)
	_bonus("pin.anchor", "Anchor Pin · 10", "+3 Mult if standing")
	_bonus("charm.lone_survivor", "Lone Survivor", "×3 Mult for 1 left")
	hint = _line(body, "A Perfect strike scores 900. Start on the left. Leave only the Anchor at the back right.", UiTheme.IVORY, 20)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.hide()
	hint_button = Button.new()
	hint_button.text = "Show Hint"
	hint_button.custom_minimum_size.y = 50
	hint_button.pressed.connect(func():
		hint.visible = not hint.visible
		_bonuses.visible = not hint.visible
		hint_button.text = "Show Bonuses" if hint.visible else "Show Hint")
	hint_button.hide()
	body.add_child(hint_button)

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

func load_record(path: String) -> void:
	_path = path
	_date = Time.get_date_string_from_system()
	var saved := ConfigFile.new()
	if saved.load(_path) == OK and saved.get_value("best", "date", "") == _date:
		best = int(saved.get_value("best", "score", 0))

func finish(score: int) -> void:
	_today()
	if score < GOAL:
		_headline.text = "%s short" % ScoreLog._n(GOAL - score)
		hint_button.show()
	else:
		_headline.text = "Solved · %s" % _medal(score)
		hint_button.hide()
		hint_button.text = "Show Hint"
		hint.hide()
		_bonuses.show()
	if score > best:
		best = score
		var saved := ConfigFile.new()
		saved.set_value("best", "date", _date)
		saved.set_value("best", "score", best)
		if saved.save(_path) != OK:
			push_warning("Could not store today's puzzle score")

func _medal(score: int) -> String:
	if score >= 1500: return "Gold"
	if score >= 1200: return "Silver"
	return "Bronze"

func _today() -> void:
	var today := Time.get_date_string_from_system()
	if today != _date:
		_date = today
		best = 0

func present(rect: Rect2, state: String) -> void:
	visible = state in ["aim", "frame_done"]
	if not visible: return
	_today()
	if state == "aim":
		_headline.text = "%s in one frame" % ScoreLog._n(GOAL)
	_record.text = "Best today  %s" % ScoreLog._n(best)
	var stack := rect.size.x < 448.0
	_header.vertical = stack
	_bonuses.vertical = stack
	size = Vector2(rect.size.x, minf(rect.size.y, 428.0 if stack else 300.0))
	position = rect.position
