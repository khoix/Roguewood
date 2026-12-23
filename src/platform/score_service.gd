extends Node
## W20-17: the game's side of the two shared boards (server/README.md): "league", the ten
## best League runs, and "world", the ten shortest Around The World circuits. A board is
## asked for only when a player opens it, or finishes a run or circuit that can be posted;
## a score is sent only when they press Post.
signal answered(answer: Dictionary) ## as `read`, with `board` and `posted`
const RunCode = preload("res://src/rules/run_code.gd")
const PATHS := {"league": "", "world": "/world"}
const PLACES := 10
var _request: HTTPRequest

## Where the boards are: beside the page on the Web, in the game's own folder (TOP10-HOST: a
## host may turn away requests outside its apps), except on GitHub Pages, which has no
## server (owner, D12: "run codes and Try seed but no shared board"); a page can name
## another in window.rwScoresURL. Elsewhere --score-url. "" for none.
static func endpoint() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("window.rwScoresURL || (location.hostname.endsWith('.github.io') ? '' : new URL('api/scores', location.href).href)", true))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--score-url="): return arg.trim_prefix("--score-url=")
	return ""

static func available() -> bool:
	return not endpoint().is_empty()

## An answer as {state: "ok", "blocked", "busy" or "offline", rows, rank}. A row keeps its
## `place`; one this build cannot read is left out. rank: a post's place, 0 outside the
## ten, -1 when nothing was posted. taken: the places held, unread rows too.
static func read(board: String, result: int, code: int, body: PackedByteArray) -> Dictionary:
	var answer := {"state": "offline", "rows": [], "rank": -1, "taken": 0}
	if result != HTTPRequest.RESULT_SUCCESS: return answer
	if code == 422: return answer.merged({"state": "blocked"}, true)
	if code == 429: return answer.merged({"state": "busy"}, true)
	var json := JSON.new()
	if code != 200 or json.parse(body.get_string_from_utf8()) != OK or not json.data is Dictionary or not json.data.get("scores") is Array:
		return answer
	if json.data.has("rank"):
		var rank: Variant = json.data.rank
		if typeof(rank) not in [TYPE_INT, TYPE_FLOAT] or rank < 0 or rank > PLACES or int(rank) != rank: return answer
		answer.rank = int(rank)
	var rows: Array = json.data.scores.slice(0, PLACES)
	answer.taken = rows.size()
	for i in rows.size():
		if RunCode.valid_row(rows[i]) if board == "league" else valid_circuit(rows[i]):
			answer.rows.append(rows[i].merged({"place": i + 1}))
	answer.state = "ok"
	return answer

## TOP10-PROMPT: the place a run's score, or a circuit's throws, would take on an
## `answered` board, 0 when it would not be kept. A tie is the earlier run's.
static func place_for(answer: Dictionary, score: int) -> int:
	if answer.get("state", "") != "ok" or score < 1: return 0
	for row in answer.rows:
		if score < int(row.throws) if answer.get("board", "") == "world" else score > int(row.score): return int(row.place)
	return answer.taken + 1 if answer.taken < PLACES else 0

static func valid_circuit(row: Variant) -> bool:
	return row is Dictionary and row.get("initials") is String and row.initials.length() == 3 and RunCode.chars(row.initials, RunCode.LETTERS) \
		and typeof(row.get("throws")) in [TYPE_INT, TYPE_FLOAT] and row.throws >= 31 and row.throws <= 8000 and int(row.throws) == row.throws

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
