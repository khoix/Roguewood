extends Node
## TOP10-TOKEN (W21-6; owner, 2026-12-24): the signed tokens that show the score server a run
## was played (server/runs.mjs). A run that could be posted takes one as it begins and trades
## it for the next as it is played. Each lasts two minutes, paused or not. A run put down is
## picked up with its last token, which buys the next one, once.
##
## A pass is {board, start, token}: the run it belongs to and its newest token, "" until the
## server has answered, and again once it has refused. The last pass of each board is saved
## on the device (kind "passes") and never exported. A run without one, such as a run begun
## out of the server's reach, is kept on the device's board (TOP10-LOCAL).
signal renewed ## a pass has another token, or none any more
const Scores = preload("res://src/platform/score_service.gd")
const KIND := "passes"
const RENEW := 60000 # ms: a token has as long again to live when the first try is lost
const RETRY := 15000 # to begin, with no answer yet
const FRESH := 90000 # a token younger than this has time to post
var store: RefCounted # SaveStore
var _passes := {} # board -> its last pass
var _live := {} # the pass of the run being played, {} for none
var _progress := Callable() # -> how far that run has come, as the server wants it
var _asked := 0 # ms, when the server was last asked for it
var _busy := false
var _taken := {} # token -> ms, when it came

func _init(saves: RefCounted) -> void:
	store = saves
	process_mode = PROCESS_MODE_ALWAYS
	var saved: Dictionary = store.read(KIND) if store.exists(KIND) else {"ok": false}
	if not saved.ok: return
	for board in Scores.PATHS:
		if usable(saved.payload.get(board)) and saved.payload[board].board == board: _passes[board] = saved.payload[board]

static func usable(pass_: Variant) -> bool:
	return pass_ is Dictionary and pass_.get("board") in Scores.PATHS and pass_.get("start") is Dictionary and pass_.get("token") is String and not pass_.token.is_empty()

## A run that could be posted is on the lane. `fresh`: it begins now, whatever is on record.
func play(board: String, start: Dictionary, progress: Callable, fresh: bool) -> void:
	leave()
	if not Scores.available() or not Scores.shared(): return
	var kept: Dictionary = _passes.get(board, {})
	if fresh or not usable(kept) or not _same(kept.start, start):
		if not nothing_yet(progress.call()): return # begun without the server
		kept = {"board": board, "start": start, "token": ""}
		_passes[board] = kept
		_save()
	_live = kept
	_progress = progress
	_check_in()

## The run is off the lane. Its token runs out, and its pass waits for it to be continued.
func leave() -> void:
	_live = {}
	_progress = Callable()

## The pass of the run being played, {} when the server knows of none.
func held() -> Dictionary:
	return _live if usable(_live) else {}

func clear() -> void:
	leave()
	_passes.clear()
	store.clear(KIND)

func _process(_delta: float) -> void:
	if _live.is_empty() or _busy: return
	if Time.get_ticks_msec() - _asked >= (RETRY if _live.token.is_empty() else RENEW): _check_in()

func _check_in() -> void:
	var mine := _live
	_asked = Time.get_ticks_msec()
	while _busy: await get_tree().process_frame
	if not is_same(mine, _live): return
	if not mine.token.is_empty(): await _ask(mine, _progress.call())
	elif nothing_yet(_progress.call()): await _ask(mine)
	else: leave() # its first match was over before the server answered

## Whether a finished run (as TopTen.offer takes it) can post now: "ok", "refused" for good,
## or "offline". `again`: its token was turned away.
func ready_to_post(entry: Dictionary, again := false) -> String:
	while _busy: await get_tree().process_frame
	var pass_: Dictionary = entry.get("pass", {})
	if not usable(pass_): return "refused"
	if not again and Time.get_ticks_msec() - int(_taken.get(pass_.token, -FRESH)) < FRESH: return "ok"
	return await _ask(pass_, progress_of(entry))

## A pass's next token for the run's progress, or its first with none.
func _ask(pass_: Dictionary, progress := {}) -> String:
	_busy = true
	var body := {"board": pass_.board, "start": pass_.start} if pass_.token.is_empty() else {"token": pass_.token, "progress": progress}
	body.device = device()
	var request := HTTPRequest.new()
	request.timeout = 12.0
	request.body_size_limit = 8192
	request.max_redirects = 0
	add_child(request)
	var state := "offline"
	if request.request(Scores.endpoint().trim_suffix("/") + "/run", ["Accept: application/json", "Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) == OK:
		var answer: Array = await request.request_completed
		state = read(pass_, answer[0], answer[1], answer[3])
	request.queue_free()
	_busy = false
	if state == "offline": return state
	_taken = {pass_.token: Time.get_ticks_msec()}
	if state == "refused" and is_same(_live, pass_): leave()
	if is_same(_passes.get(pass_.board), pass_): _save()
	renewed.emit()
	return state

## The server's answer, put on the pass. No answer, or a server too busy for one, leaves the
## token as it was.
static func read(pass_: Dictionary, result: int, code: int, bytes: PackedByteArray) -> String:
	if result != HTTPRequest.RESULT_SUCCESS or code == 429 or code >= 500: return "offline"
	var json := JSON.new()
	var token: Variant = json.data.get("token") if code == 200 and json.parse(bytes.get_string_from_utf8()) == OK and json.data is Dictionary else null
	pass_.token = token if token is String else ""
	return "ok" if usable(pass_) else "refused"

func _save() -> void:
	var errors: Array[String] = store.write(KIND, _passes)
	if not errors.is_empty(): push_warning("Run passes not saved: " + str(errors))

## Two starts of one run. A game updated in between is another build.
static func _same(a: Dictionary, b: Dictionary) -> bool:
	return b.keys().all(func(key): return key == "build" or a.get(key) == b[key])

## What the server is told of a League run, a Tour or a circuit, from its entry for the board
## (TopTen.offer) or from the run on the lane.
static func progress_of(run: Dictionary) -> Dictionary:
	if run.has("trace"): return {"trace": run.trace}
	if run.has("leg"): return {"leg": int(run.leg), "half_points": int(run.half_points), "routes": whole(run.routes)}
	return {"matches": run.matches.map(whole)}

## Whole numbers, as they were before a save made them fractions.
static func whole(list: Array) -> Array:
	return list.map(func(n): return int(n))

static func nothing_yet(progress: Dictionary) -> bool:
	if progress.has("trace"): return progress.trace.is_empty()
	if progress.has("leg"): return progress.leg <= 1 and progress.half_points == 0
	return progress.matches.is_empty()

## Owner, 2026-12-24: the device's user agent and screen, as signs of whether a run is
## legitimate. The server judges them (server/devices.mjs).
static func device() -> Dictionary:
	if OS.has_feature("web"):
		var found: Variant = JSON.parse_string(str(JavaScriptBridge.eval("JSON.stringify({ua: navigator.userAgent.slice(0, 512), screen: [screen.width, screen.height], touch: navigator.maxTouchPoints || 0, driven: !!navigator.webdriver})", true)))
		if found is Dictionary: return found.merged({"touch": int(found.touch)}, true)
	var size := DisplayServer.screen_get_size()
	return {"ua": "Roguewood on " + OS.get_name(), "screen": [size.x, size.y], "touch": int(DisplayServer.is_touchscreen_available()), "driven": false}
