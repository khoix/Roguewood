extends ColorRect
## The board is fetched only on demand. Copying and playing codes works offline.
signal play_requested(context: Dictionary)
signal closed
const RunCode = preload("res://src/rules/run_code.gd")
const Ui = preload("res://src/presentation/house_ui_theme.gd")
const INK := Ui.INK
const GOLD := Ui.BRASS
const TEAL := Ui.SEA_GLASS
const WHITE := Ui.IVORY
var sheet: PanelContainer
var rows: VBoxContainer
var board_scroll: ScrollContainer
var refresh_button: Button
var close_button: Button
var code: LineEdit
var play_button: Button
var copy_button: Button
var initials: LineEdit
var submit_button: Button
var status: Label
var selection: Label
var _result_bar: HBoxContainer
var _result_score: Label
var _footer: Label
var _entry: Dictionary = {}
var _request: HTTPRequest
var _posted := false
var _posting := false
var _choices: Array = []

func _ready() -> void:
	name = "TopScores"
	color = Ui.SCRIM
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sheet = PanelContainer.new()
	add_child(sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	sheet.add_child(box)
	var top := _row(box)
	var title := _label(top, "Top 10", 35, GOLD)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	refresh_button = _button(top, "Refresh", refresh_scores)
	close_button = _button(top, "Back", close)
	_result_bar = _row(box)
	_result_score = _label(_result_bar, "", 22, GOLD)
	_result_score.size_flags_horizontal = SIZE_EXPAND_FILL
	initials = _input_box(_result_bar, 3, "ABC")
	initials.custom_minimum_size.x = 88
	initials.text_changed.connect(func(_s): _update_buttons())
	submit_button = _button(_result_bar, "Post score", _submit)
	status = _label(box, "", 18, WHITE)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.frame("hud", 8, 8))
	card.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(card)
	board_scroll = ScrollContainer.new()
	board_scroll.follow_focus = true
	board_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(board_scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 5)
	board_scroll.add_child(rows)
	selection = _label(box, "Run code", 20, TEAL)
	selection.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	code = _input_box(box, 72, "Paste a run code")
	code.size_flags_horizontal = SIZE_EXPAND_FILL
	code.add_theme_font_size_override("font_size", 18)
	code.text_changed.connect(_select_code)
	code.text_submitted.connect(func(_s): _play())
	var actions := _row(box)
	copy_button = _button(actions, "Copy code", _copy_code)
	copy_button.size_flags_horizontal = SIZE_EXPAND_FILL
	play_button = _button(actions, "Try seed", _play)
	play_button.size_flags_horizontal = SIZE_EXPAND_FILL
	_footer = _label(box, "", 17, WHITE)
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resized.connect(_place)
	sheet.minimum_size_changed.connect(_place)
	_place()
	hide()

func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	return row

func _label(parent: Node, text: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 54
	button.add_theme_font_size_override("font_size", 21)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _input_box(parent: Node, length: int, hint: String) -> LineEdit:
	var line := LineEdit.new()
	line.placeholder_text = hint
	line.max_length = length
	line.custom_minimum_size.y = 52
	line.expand_to_text_length = false
	line.add_theme_stylebox_override("normal", Ui.frame("slip", 12, 8))
	line.add_theme_color_override("font_color", INK)
	line.add_theme_color_override("caret_color", INK)
	line.add_theme_color_override("font_placeholder_color", Color(INK, 0.65))
	parent.add_child(line)
	return line

func _place() -> void:
	sheet.size = Vector2(minf(size.x - 24, 690), minf(size.y - 32, 1140))
	sheet.position = ((size - sheet.size) / 2).round()

## A result has a score to share. Only a fresh League attempt is eligible.
func open(entry: Dictionary = {}, can_post := false) -> void:
	_entry = entry
	_posted = false
	_result_bar.visible = can_post and entry.get("score", 0) > 0 and not endpoint().is_empty()
	_result_score.text = "Your score\n%d" % int(entry.get("score", 0))
	initials.text = ""
	_footer.text = "Choose a row or paste a code. Trying a seed leaves your Career and saved run untouched."
	if _result_bar.visible:
		_footer.text = "Posting shares initials, score and run setup publicly. Try seed from the Clubhouse."
	elif not entry.is_empty():
		_footer.text = "Copy a code to share it. Try a seed from the Clubhouse."
	code.text = RunCode.format_code(entry) if not entry.is_empty() else ""
	_select_code(code.text)
	play_button.visible = entry.is_empty()
	theme = Ui.build()
	sheet.add_theme_stylebox_override("panel", Ui.frame("menu", 18, 16))
	move_to_front()
	show()
	_place()
	close_button.grab_focus()
	_clear_rows()
	refresh_scores()

func _select_code(text: String) -> void:
	var parsed := RunCode.parse(text)
	if parsed.is_empty():
		selection.text = "Run code" if text.is_empty() else "Check the code and its RW1 version"
	else:
		selection.text = "%s · %s Kit · Seed %d" % [parsed.league.capitalize(), parsed.kit.trim_prefix("kit.").capitalize(), parsed.seed]
	_update_buttons()

func _update_buttons() -> void:
	var invalid := RunCode.parse(code.text).is_empty()
	copy_button.disabled = invalid
	play_button.disabled = invalid
	var name_text := initials.text.to_upper()
	submit_button.disabled = _posted or _posting or name_text.length() != 3 or not RunCode._chars(name_text, "ABCDEFGHIJKLMNOPQRSTUVWXYZ")

func _copy_code() -> void:
	var parsed := RunCode.parse(code.text)
	if parsed.is_empty(): return
	code.text = RunCode.format_code(parsed)
	code.grab_focus()
	code.select_all()
	DisplayServer.clipboard_set(code.text)
	status.text = "Code selected. If copying is blocked, use your device’s Copy command."

func _play() -> void:
	var parsed := RunCode.parse(code.text)
	if not _entry.is_empty() or parsed.is_empty(): return
	close()
	play_requested.emit(parsed)

func close() -> void:
	if _request != null:
		_request.cancel_request()
		_request.queue_free()
		_request = null
	_posting = false
	hide()
	closed.emit()

func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		get_viewport().set_input_as_handled()
		var order := [refresh_button, close_button, initials, submit_button] + _choices + [code, copy_button, play_button]
		order = order.filter(func(c): return c.is_visible_in_tree() and not (c is Button and c.disabled))
		var i := order.find(get_viewport().gui_get_focus_owner())
		var step := 1 if event.is_action_pressed("ui_focus_next") else -1
		order[posmod(i + step, order.size())].grab_focus()

static func endpoint() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("window.rwScoresURL || (location.hostname.endsWith('.github.io') ? '' : new URL('/api/scores', location.href).href)", true))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--score-url="): return arg.trim_prefix("--score-url=")
	return ProjectSettings.get_setting("roguewood/scores/url", "")

func refresh_scores() -> void:
	_send({})

func _submit() -> void:
	if submit_button.disabled or not _result_bar.visible: return
	_send(_entry.merged({"initials": initials.text.to_upper()}))

func _send(entry: Dictionary) -> void:
	var url := endpoint()
	if url.is_empty():
		_disconnected()
		return
	_posting = not entry.is_empty()
	if _request != null:
		_request.cancel_request()
		_request.queue_free()
	_request = HTTPRequest.new()
	_request.timeout = 12.0
	_request.body_size_limit = 32768
	_request.max_redirects = 0
	add_child(_request)
	_request.request_completed.connect(_received.bind(_request))
	refresh_button.disabled = true
	status.text = "Posting score…" if _posting else "Checking the leaderboard…"
	_update_buttons()
	var headers := PackedStringArray(["Accept: application/json"])
	if _posting: headers.append("Content-Type: application/json")
	var err := _request.request(url, headers, HTTPClient.METHOD_POST if _posting else HTTPClient.METHOD_GET, JSON.stringify(entry) if _posting else "")
	if err != OK: _disconnected()

func _disconnected() -> void:
	status.text = "Top 10 unavailable. You can still copy or enter a run code."
	refresh_button.disabled = false
	_posting = false
	_update_buttons()

func _received(result: int, response: int, _headers: PackedStringArray, body: PackedByteArray, source: HTTPRequest) -> void:
	if source != _request: return
	source.queue_free()
	_request = null
	var sent := _posting
	_posting = false
	refresh_button.disabled = false
	if sent and result == HTTPRequest.RESULT_SUCCESS and response == 422:
		status.text = "Choose different initials."
		_update_buttons()
		return
	var json := JSON.new()
	if result != HTTPRequest.RESULT_SUCCESS or response != 200 or json.parse(body.get_string_from_utf8()) != OK:
		_disconnected()
		if response == 429: status.text = "Too many requests. Please try again later."
		elif sent: status.text = "Couldn’t confirm your score. Check the board or try again."
		return
	var data = json.data
	if not data is Dictionary or not data.get("scores") is Array or data.scores.size() > 10 \
			or not data.scores.all(RunCode.valid_row):
		_disconnected()
		return
	_clear_rows()
	for i in data.scores.size():
		_add_rank(i + 1, data.scores[i])
	status.text = "Community scores · Select a row for its run code." if not data.scores.is_empty() else "No scores yet. Finish a League run to post one."
	if sent:
		if typeof(data.get("rank")) not in [TYPE_FLOAT, TYPE_INT] or data.rank < 0 or data.rank > data.scores.size() or int(data.rank) != data.rank:
			_disconnected()
			return
		_posted = true
		var rank := int(data.rank)
		status.text = "You placed #%d!" % rank if rank > 0 else "Run received. It fell outside the Top 10."
	_update_buttons()

func _clear_rows() -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	_choices.clear()
	board_scroll.scroll_vertical = 0

func _add_rank(rank: int, entry: Dictionary) -> void:
	var button := _button(rows, "", func():
		code.text = RunCode.format_code(entry)
		_select_code(code.text))
	button.name = "Rank%d" % rank
	button.custom_minimum_size.y = 73
	button.accessibility_name = "Rank %d. %s. %d points. %s League. Seed %d." % [rank, entry.initials, entry.score, entry.league, entry.seed]
	_choices.append(button)
	var line := _row(button)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	line.offset_left = 16
	line.offset_right = -16
	var badge := _label(line, "#%d" % rank, 24, GOLD if rank <= 3 else TEAL)
	badge.custom_minimum_size.x = 49
	var player := _label(line, "%s  ·  %s\nSeed %d" % [entry.initials, entry.league.capitalize(), entry.seed], 18, WHITE)
	player.size_flags_horizontal = SIZE_EXPAND_FILL
	player.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label(line, str(int(entry.score)), 24 if entry.score < 1000000000 else 16, GOLD)
	_label(line, "›", 28, TEAL)
