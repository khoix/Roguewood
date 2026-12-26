extends Node
## W20-17: the game's side of the shared boards (server/README.md): "league", the ten best
## League runs; "endless", the ten furthest Endless Tours (TOP10-TOUR); and "world", the ten
## shortest Around The World circuits. A board is asked for only when a player opens it, or
## finishes a run, Tour or circuit that can be posted; a score is sent only when they press
## Post.
signal answered(answer: Dictionary) ## as `read`, with `board` and `posted`
const RunCode = preload("res://src/rules/run_code.gd")
const PATHS := {"league": "", "endless": "/endless", "world": "/world"}
const PLACES := 10
var _request: HTTPRequest

## Where the shared boards are: beside the page on the Web, in the game's own folder
## (TOP10-HOST: a host may turn away requests outside its apps), except on a host that can
## keep none (`serverless`); a page can name another in window.rwScoresURL. Elsewhere
## --score-url. "" for none.
static func endpoint() -> String:
	if OS.has_feature("web"):
		var named := str(JavaScriptBridge.eval("window.rwScoresURL || ''", true))
		if not named.is_empty(): return named
		if serverless(str(JavaScriptBridge.eval("location.hostname", true))): return ""
		return str(JavaScriptBridge.eval("new URL('api/scores', location.href).href", true))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--score-url="): return arg.trim_prefix("--score-url=")
	return ""

## TOP10-LOCAL: GitHub Pages and itch.io serve files only, so nothing is asked of them.
static func serverless(host: String) -> bool:
	return [".github.io", ".itch.io", ".itch.zone"].any(func(ending): return host.ends_with(ending))

## Whether this build has the shared boards. Without them, or while they do not answer, the
## device's own are used (persistence/device_scores.gd).
static func shared() -> bool:
	return not endpoint().is_empty()

## False only for the native journeys that are about something else (qa.py passes
## --no-top10), so that a run's end does not stop to ask for initials.
static func available() -> bool:
	return "--no-top10" not in OS.get_cmdline_user_args()

## An answer as {state: "ok", "blocked" (the initials), "busy", "expired" (the run's token,
## TOP10-TOKEN), "refused" (the run) or "offline", rows, rank}. A row keeps its
## `place`; one this build cannot read is left out. rank: a post's place, 0 outside the
## ten, -1 when nothing was posted. taken: the places held, unread rows too.
static func read(board: String, result: int, code: int, body: PackedByteArray) -> Dictionary:
	var answer := {"state": "offline", "rows": [], "rank": -1, "taken": 0}
	if result != HTTPRequest.RESULT_SUCCESS: return answer
	if code == 422: return answer.merged({"state": "blocked"}, true)
	if code == 429: return answer.merged({"state": "busy"}, true)
	if code == 401: return answer.merged({"state": "expired"}, true)
	if code in [400, 403, 409]: return answer.merged({"state": "refused"}, true)
	var json := JSON.new()
	if code != 200 or json.parse(body.get_string_from_utf8()) != OK or not json.data is Dictionary or not json.data.get("scores") is Array:
		return answer
	if json.data.has("rank"):
		var rank: Variant = json.data.rank
		if typeof(rank) not in [TYPE_INT, TYPE_FLOAT] or rank < 0 or rank > PLACES or int(rank) != rank: return answer
		answer.rank = int(rank)
	return answer.merged(placed(board, json.data.scores), true)

## A board's own list, first place first, as an answer's `state`, `rows` and `taken`.
static func placed(board: String, list: Array) -> Dictionary:
	var found := list.slice(0, PLACES)
	var rows := []
	for i in found.size():
		if valid(board, found[i]): rows.append(found[i].merged({"place": i + 1}))
	return {"state": "ok", "rows": rows, "taken": found.size()}

## TOP10-PROMPT: the place a run's score, a circuit's throws or a Tour's leg (with its
## `half_points`) would take on an `answered` board, 0 when it would not be kept. A tie is
## the earlier run's.
static func place_for(answer: Dictionary, score: int, half_points := 0) -> int:
	if answer.get("state", "") != "ok" or score < 1: return 0
	for row in answer.rows:
		if beats(answer.get("board", ""), score, half_points, row): return int(row.place)
	return answer.taken + 1 if answer.taken < PLACES else 0

static func beats(board: String, score: int, half_points: int, row: Dictionary) -> bool:
	match board:
		"world": return score < int(row.throws)
		"endless": return score > int(row.leg) or (score == int(row.leg) and half_points > int(row.half_points))
	return score > int(row.score)

static func valid(board: String, row: Variant) -> bool:
	match board:
		"world": return valid_circuit(row)
		"endless": return valid_tour(row)
	return RunCode.valid_row(row)

static func _signed(row: Variant) -> bool:
	return row is Dictionary and row.get("initials") is String and row.initials.length() == 3 and RunCode.chars(row.initials, RunCode.LETTERS)

static func _whole(value: Variant, least: int, most: int) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and value >= least and value <= most and int(value) == value

static func valid_circuit(row: Variant) -> bool:
	return _signed(row) and _whole(row.get("throws"), 31, 8000)

static func valid_tour(row: Variant) -> bool:
	return _signed(row) and row.get("kit") in RunCode.KITS and _whole(row.get("leg"), 1, 1000000) and _whole(row.get("half_points"), 1, RunCode.MAX_SCORE)

static func body(entry: Dictionary, initials: String) -> Dictionary:
	return entry.merged({"initials": initials})

func fetch(board: String) -> void:
	_send(board, {})

func post(board: String, entry: Dictionary, initials: String) -> void:
	_send(board, body(entry, initials))

func waiting() -> bool:
	return _request != null

func cancel() -> void:
	if _request == null: return
	_request.cancel_request()
	_request.queue_free()
	_request = null

func _send(board: String, entry: Dictionary) -> void:
	cancel()
	var posting := not entry.is_empty()
	var mine := HTTPRequest.new()
	_request = mine
	mine.timeout = 12.0
	mine.body_size_limit = 32768
	mine.max_redirects = 0
	add_child(mine)
	var done := func(result: int, code: int, _headers: PackedStringArray, bytes: PackedByteArray):
		if mine != _request: return
		cancel()
		answered.emit(read(board, result, code, bytes).merged({"board": board, "posted": posting}))
	mine.request_completed.connect(done)
	var headers := PackedStringArray(["Accept: application/json"])
	if posting: headers.append("Content-Type: application/json")
	var url: String = endpoint().trim_suffix("/") + PATHS[board]
	if mine.request(url, headers, HTTPClient.METHOD_POST if posting else HTTPClient.METHOD_GET, JSON.stringify(entry) if posting else "") != OK:
		done.call_deferred(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
