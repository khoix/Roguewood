extends Node
## MUSIC-LOAD (W18-10): fetches the soundtrack's tracks that the Web pack leaves out
## (Soundtrack.WEB_ONLY), one at a time, from beside the page (music/<file>?v=<version>;
## the service worker keeps each one, tools/web_sw.py). An urgent track (the League a
## run is starting in) goes to the front and interrupts a background one, which is
## fetched again after it. A failed track (offline) is tried again the next time it is
## wanted. Natively every track is in the game's files, so nothing is fetched.
const Soundtrack = preload("res://src/presentation/soundtrack.gd")

signal arrived(key: String)
signal failed(key: String)

## The folder the files are fetched from; the page's own folder on the Web. A test sets
## it, or sets `fake` (key -> bytes, or null to fail) to answer without a network.
var base_url := ""
var fake = null
var hold := false # a test holds the queue (a slow network) until it lets go: release()
var state := {} # key -> "fetching", "ready" or "failed"
var _queue: Array = []
var _busy := ""
var _http: HTTPRequest

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.name = "MusicRequest"
	_http.timeout = 90.0
	# The request reads one chunk a frame (64 KB by default: a 3 MB track took 54 frames
	# in JW01, even from the service worker's store). A track is read in one or two.
	_http.download_chunk_size = 4 * 1024 * 1024
	add_child(_http)
	_http.request_completed.connect(_on_done)
	if base_url.is_empty() and OS.has_feature("web"):
		var at = JavaScriptBridge.eval("new URL('.', document.baseURI).href", true)
		if typeof(at) == TYPE_STRING: base_url = at

## Asks for a track. `urgent` puts it first.
func want(key: String, urgent: bool = false) -> void:
	if not Soundtrack.remote(key):
		if Soundtrack.has(key): state[key] = "ready"
		return
	if key == _busy: return
	_queue.erase(key)
	state[key] = "fetching"
	if urgent:
		_queue.push_front(key)
		if not _busy.is_empty():
			# The urgent one now: the background track starts again after it.
			_http.cancel_request()
			_queue.insert(1, _busy)
			_busy = ""
	else:
		_queue.append(key)
	_next.call_deferred()

func ready(key: String) -> bool:
	return Soundtrack.has(key)

func release() -> void:
	hold = false
	_next()

func _next() -> void:
	if hold or not _busy.is_empty() or _queue.is_empty(): return
	_busy = _queue.pop_front()
	if fake != null:
		_answer.call_deferred(_busy, fake.get(_busy))
		return
	if base_url.is_empty():
		_answer.call_deferred(_busy, null)
		return
	var error := _http.request(base_url + Soundtrack.web_path(_busy))
	if error != OK:
		_answer.call_deferred(_busy, null)

func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _busy.is_empty(): return
	_answer(_busy, body if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null)

func _answer(key: String, bytes) -> void:
	if key != _busy: return
	_busy = ""
	var track: AudioStream = Soundtrack.from_bytes(key, bytes) if bytes is PackedByteArray else null
	state[key] = "ready" if track != null else "failed"
	if track != null: arrived.emit(key)
	else: failed.emit(key)
	_next()
