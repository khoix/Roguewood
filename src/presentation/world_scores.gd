extends VBoxContainer
## Optional fixed-rules board on the same host as League scores.
const Scores = preload("res://src/clubhouse/top_scores.gd")
const Sheet = preload("res://src/presentation/endless_board.gd")
var request := HTTPRequest.new()
var status: Label
var entries := VBoxContainer.new()
var initials: LineEdit
var post: Button
var trace := ""
var legacy_throws := 0
var submitted := false

static func available() -> bool:
	return not Scores.endpoint().is_empty()

static func open(host: Control, game, back: Callable) -> void:
	var sheet = Sheet.show_on(host, "Around The World · Top 10", "Fewest throws wins")
	var panel = load("res://src/presentation/world_scores.gd").new()
	sheet.rows.add_child(panel)
	panel.setup(game)
	sheet.action("Back",back)

func setup(game) -> void:
	name = "WorldScores"
	add_theme_constant_override("separation", 6)
	request.timeout = 10
	request.max_redirects = 0
	request.body_size_limit = 8192
	add_child(request)
	request.request_completed.connect(_received)
	if game.finished() and game.trace.length() <= 8000:
		trace = game.trace
		legacy_throws = game.legacy_throws
		var row := Sheet.strip(self)
		Sheet.plate(row, str(trace.length()))
		initials = LineEdit.new()
		initials.max_length = 3
		initials.placeholder_text = "ABC"
		initials.alignment = HORIZONTAL_ALIGNMENT_CENTER
		initials.custom_minimum_size.x = 94
		row.add_child(initials)
		post = Button.new()
		post.text = "Post score"
		post.size_flags_horizontal = SIZE_EXPAND_FILL
		post.custom_minimum_size.y = 52
		row.add_child(post)
		post.pressed.connect(_send.bind(true))
	status = Sheet.ink(self, "Loading…", 18, Sheet.Ui.SEA_GLASS)
	add_child(entries)
	_send(false)

func _send(posting: bool) -> void:
	var body := ""
	if posting:
		var tag := initials.text.to_upper()
		if tag.length()!=3 or not Array(tag.split("")).all(func(c): return c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"):
			status.text = "Enter three letters or digits."
			return
		body = JSON.stringify({"initials":tag,"trace":trace,"legacyThrows":legacy_throws})
		status.text = "Posting…"
	if post: post.disabled = true
	var method := HTTPClient.METHOD_POST if posting else HTTPClient.METHOD_GET
	var headers := PackedStringArray(["Content-Type: application/json"]) if posting else PackedStringArray()
	if request.request(Scores.endpoint().trim_suffix("/") + "/world", headers, method, body) != OK:
		_offline()

func _offline() -> void:
	status.text = "Top 10 unavailable · Play offline"
	if post: post.disabled = submitted

func _received(result: int, code: int, _headers: PackedStringArray, bytes: PackedByteArray) -> void:
	if post and result == HTTPRequest.RESULT_SUCCESS and code == 422:
		status.text = "Choose different initials."
		post.disabled = false
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_offline()
		return
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary or not json.data.get("scores") is Array:
		_offline()
		return
	var data: Dictionary = json.data
	for child in entries.get_children(): child.queue_free()
	var place := 0
	for entry in data.scores.slice(0,10):
		if not entry is Dictionary or not entry.get("initials") is String or typeof(entry.get("throws")) not in [TYPE_INT, TYPE_FLOAT]: continue
		place += 1
		var row := Sheet.strip(Sheet.inset(entries))
		Sheet.plate(row, str(place))
		Sheet.ink(row,entry.initials.left(3),21,Sheet.Ui.BRASS)
		Sheet.ink(row,"%d throws" % int(entry.throws),19)
	status.text = "First place is open" if place == 0 else "Classic · All time"
	if data.has("rank"):
		submitted = true
		status.text = "Rank %d" % int(data.rank) if int(data.rank)>0 else "Outside the Top 10"
	if post: post.disabled = submitted
