extends Node
## CRASH-1 (W21-1; owner, 2026-12-24: "I have been seeing intermittent crashes, but the
## performance log was not on, and they're very hard to reproduce"): a record that is always
## on. While the game runs it keeps one small note of where the game is, its GPU memory, the
## last long frame, the last error and the settings. The next start reads the notes that no
## clean exit closed and keeps them:
## - "lost": the browser took the WebGL context back;
## - "stopped": the engine itself stopped (a WebAssembly trap; the page stays, frozen);
## - "view": the page or app ended while in view;
## - "background": it ended while away, which phones do as a matter of course: no crash.
##
## On the Web the note is the page's own (`window.rwSession`, tools/author_loader.py): it is
## open before the engine loads, sees the page hidden, closed or trapped when the engine
## cannot, and lives in localStorage, which outlives a killed tab where user:// may not have
## been flushed. Elsewhere it is a file beside the saves. Nothing leaves the device.
##
## It runs in every build, so it must never be what crashes: a release build does not check a
## call on null or on a freed object, it ends there. Everything read here is checked first.
const BuildInfo = preload("res://src/platform/build_info.gd")
const KEEP_CRASHES := 20
const KEEP_BACKGROUND := 5
const BEAT := 5.0 # seconds between notes while nothing changes
const SAMPLE := 0.5 # seconds between looks at GPU memory, for the peak
const LONG_FRAME_MS := 150.0
const AWAY_MS := 10000.0 # a longer gap is time away from the app, not a frame (PERF-3)
const ERROR_GAP := 0.25 # a repeated error is written at most this often

var save_dir := "user://saves"
var settings := {"resolution": "normal", "textures": "normal", "perf_log": false} # the Graphics page's own
var entries: Array = [] # {id, kind, page, game}, oldest first
var write_usec := 0 # the last note's cost, and the worst (tests hold it to a budget)
var worst_usec := 0
var _page := {} # this session's file, away from the Web: {began, at, away}
var _id := ""
var _game := {}
var _web: JavaScriptObject
var _open := false
var _saving := false
var _shell: Node
var _seen: Array = []
var _beat_at := 0.0
var _sample_at := 0.0
var _error_at := -1.0
var _last_usec := 0
var _away := false
var _listener: Logger

func _ready() -> void:
	name = "CrashRecord"
	process_mode = Node.PROCESS_MODE_ALWAYS
	begin()
	_listener = Listener.new()
	_listener.heard = error
	OS.add_logger(_listener)

func _exit_tree() -> void:
	if _listener != null: OS.remove_logger(_listener)
	_listener = null
	close()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED: away(true)
		NOTIFICATION_APPLICATION_RESUMED: away(false)
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT: _away = true

# --- The sessions ---------------------------------------------------------------

## What an ended session was, from its page's own words; "" for a clean exit.
static func verdict(page: Dictionary) -> String:
	if not String(page.get("lost", "")).is_empty(): return "lost"
	if not String(page.get("stopped", "")).is_empty(): return "stopped"
	if not String(page.get("closed", "")).is_empty(): return ""
	return "view" if String(page.get("away", "")).is_empty() else "background"

## Reads what ended before this start, then opens this session's note.
func begin() -> void:
	if OS.has_feature("web"): _web = JavaScriptBridge.get_interface("rwSession")
	if OS.has_feature("web") and _web == null: return # a page without the loader's script
	var kept = _parse(str(_web.kept()) if _web != null else _read("crash_log.json"))
	entries = kept.filter(_whole) if kept is Array else []
	var ended = _parse(str(_web.ended()) if _web != null else "[%s]" % _read("crash_session.json"))
	if ended is Array and not ended.is_empty():
		for session in ended:
			if _whole(session): keep(session)
		_save_entries() # before the notes are let go: a crash between the two loses nothing
	if _web != null: _web.forget()
	_id = "%d-%d-%d" % [int(Time.get_unix_time_from_system()), OS.get_process_id(), Time.get_ticks_usec()]
	_page = {"began": _now(), "at": _now(), "away": ""}
	_game = {"where": "Starting", "vram": 0.0, "peak": 0.0, "settings": settings}
	_open = true
	_save()

## Adds an ended session (a clean one leaves nothing) and trims each kind to its own size,
## so that background endings never push a crash out.
func keep(session: Dictionary) -> void:
	var kind := verdict(session.page)
	if kind.is_empty() or entries.any(func(e): return e.id == session.id): return
	entries.append({"id": session.id, "kind": kind, "page": session.page, "game": session.game if session.get("game") is Dictionary else {}})
	var room := {"crash": KEEP_CRASHES, "background": KEEP_BACKGROUND}
	for i in range(entries.size() - 1, -1, -1):
		var of: String = "background" if entries[i].kind == "background" else "crash"
		room[of] -= 1
		if room[of] < 0: entries.remove_at(i)

func crashes() -> Array:
	return entries.filter(func(e): return e.kind != "background")

func clear() -> void:
	entries.clear()
	_save_entries()

## A clean exit: this session leaves nothing. (The Web page closes its own note.)
func close() -> void:
	if not _open: return
	_open = false
	if _web == null: DirAccess.remove_absolute(save_dir.path_join("crash_session.json"))

## The app went to the background, or came back. (The Web page sees this itself.)
func away(gone: bool) -> void:
	_away = true # the gap is not a long frame, either way
	_page.away = _now() if gone else ""
	_save()

static func _whole(session) -> bool:
	return session is Dictionary and session.get("id") is String and session.get("page") is Dictionary

static func _parse(text: String) -> Variant:
	var json := JSON.new() # its parse reports nothing, where JSON.parse_string logs an error
	return json.data if json.parse(text) == OK else null

# --- This session's note ----------------------------------------------------------

func note(where: String) -> void:
	_game.where = where
	_save()

func long_frame(ms: float) -> void:
	_game.long = {"ms": roundi(ms), "where": _game.where, "at": _now(), "count": int(_game.get("long", {}).get("count", 0)) + 1}
	_save()

## The last error, from the engine or a script. A run of the same one is counted.
func error(text: String, source: String) -> void:
	if _saving or not _open: return
	var last: Dictionary = _game.get("error", {})
	var same: bool = last.get("text", "") == text and last.get("source", "") == source
	_game.error = {"text": text.left(300), "source": source, "where": _game.where, "at": _now(), "count": int(last.count) + 1 if same else 1}
	var now := Time.get_ticks_msec() / 1000.0
	if now - _error_at < ERROR_GAP and _error_at >= 0.0: return # the next note carries it
	_error_at = now
	_save()

func _sample() -> void:
	_game.vram = _mb(Performance.RENDER_VIDEO_MEM_USED)
	_game.tex = _mb(Performance.RENDER_TEXTURE_MEM_USED)
	_game.peak = maxf(_game.peak, _game.vram)

static func _mb(monitor: Performance.Monitor) -> float:
	return snappedf(Performance.get_monitor(monitor) / 1048576.0, 0.1)

func _save() -> void:
	if not _open or _saving: return
	_saving = true
	var start := Time.get_ticks_usec()
	_beat_at = 0.0
	_sample()
	_game.up = roundi(Time.get_ticks_msec() / 1000.0)
	if _web != null:
		# The engine's own memory: a phone's browser ends a page for all it uses, not the GPU's alone.
		var heap = JavaScriptBridge.eval("typeof HEAPU8 !== 'undefined' ? HEAPU8.length : 0", false)
		if heap != null: _game.heap = roundi(float(heap) / 1048576.0)
		_web.note(JSON.stringify(_game))
	else:
		_page.at = _now()
		_write("crash_session.json", JSON.stringify({"id": _id, "page": _page, "game": _game}))
	write_usec = Time.get_ticks_usec() - start
	worst_usec = maxi(worst_usec, write_usec)
	_saving = false

func _save_entries() -> void:
	if _web != null: _web.keep(JSON.stringify(entries))
	else: _write("crash_log.json", JSON.stringify(entries))

func _read(file: String) -> String:
	var path := save_dir.path_join(file)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

func _write(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(save_dir)
	var out := FileAccess.open(save_dir.path_join(file), FileAccess.WRITE)
	if out != null: out.store_string(text)

static func _now() -> String:
	return Time.get_datetime_string_from_system(false, true)

func _process(delta: float) -> void:
	if not _open: return
	var now := Time.get_ticks_usec()
	var ms := (now - _last_usec) / 1000.0
	if _last_usec > 0 and ms >= LONG_FRAME_MS and ms < AWAY_MS and not _away: long_frame(ms)
	_away = false
	_last_usec = now
	# A change of place is written at once: a crash often follows one.
	var seen := _signature()
	if seen != _seen:
		_seen = seen
		note(place(_shell))
	_beat_at += delta
	_sample_at += delta
	if _sample_at >= SAMPLE:
		_sample_at = 0.0
		_sample()
	if _beat_at >= BEAT: note(place(_shell))

# --- Where the game is --------------------------------------------------------------

## What a change of place shows in, cheap enough for every frame.
func _signature() -> Array:
	if not is_instance_valid(_shell):
		_shell = null
		for child in get_tree().root.get_children():
			if "screen" in child and "lab" in child: _shell = child
		if _shell == null: return []
	var lab = _lab(_shell)
	return [_shell.screen, _tab(_shell), _loading(_shell), lab.state if lab != null else "", lab.roll_index if lab != null else 0]

static func _lab(shell: Node) -> Node:
	var lab = shell.get("lab")
	return lab if is_instance_valid(lab) and "state" in lab else null

static func _tab(shell: Node) -> String:
	var house = shell.get("clubhouse")
	if not is_instance_valid(house) or not "tab_buttons" in house: return ""
	var button = house.tab_buttons.get(house.current_tab) # its words: "Lanes" is the tab "board"
	return String(button.text) if is_instance_valid(button) else String(house.current_tab)

static func _loading(shell: Node) -> bool:
	return shell.has_method("loading_shown") and shell.loading_shown()

## "Seed Run · Neon League · Division 2 · Match 1 · Frame 3 · Roll 2 · Rolling".
static func place(shell: Node) -> String:
	if not is_instance_valid(shell): return "Starting"
	var screen := String(shell.screen)
	var lab := _lab(shell)
	if screen != "session" or lab == null:
		var tab := _tab(shell)
		return ("Clubhouse" + (" · " + tab if not tab.is_empty() else "")) if screen == "menu" else screen.capitalize()
	var parts: Array = []
	var content: Dictionary = lab.content
	var puzzle: bool = content.has("puzzle_record")
	if not lab.shared.is_empty(): parts.append("Seed Run")
	if not lab.tour.is_empty(): parts.append_array(["Endless Tour", "Leg %d" % int(lab.tour.get("leg", 0))])
	if content.has("world"): parts.append("Around The World")
	elif puzzle: parts.append_array(["Puzzle", String(content.get("puzzle", {}).get("id", "")).trim_prefix("puzzle.").replace(".", " ").capitalize()])
	else: parts.append(String(content.get("name", "")))
	if lab.division != null and not puzzle and content.get("id", "") not in ["tutorial", "practice"]:
		parts.append_array(["Division %d" % lab.division.division_number(), "Match %d" % (int(lab.division.match_index) + 1)])
	parts.append_array(["Frame %d" % int(lab.match_frame), "Roll %d" % int(lab.roll_index), String(lab.state).capitalize()])
	if _loading(shell): parts.append("Loading")
	return " · ".join(parts)

# --- To read and send ------------------------------------------------------------------

const TITLES := {"lost": "Lost Its Picture", "stopped": "The Game Stopped", "view": "Closed on Its Own", "background": "Closed in the Background"}
const MEANINGS := {
	"lost": "The browser took back its graphics memory.",
	"stopped": "The game's own code stopped.",
	"view": "The page ended while it was on screen.",
	"background": "Phones do this to save memory. Not a crash."}

## The whole record, to paste into a message.
func text() -> String:
	var found := crashes().size()
	var lines: Array = ["Roguewood crash record · %s · %s · %s · %s" % ["%d crash%s" % [found, "" if found == 1 else "es"] if found > 0 else "No crashes recorded", # text-case: not shown (the copied record)
		BuildInfo.platform(), BuildInfo.engine(), BuildInfo.graphics()]]
	if _web != null: lines.append(str(_web.agent()))
	for i in range(entries.size() - 1, -1, -1): lines.append_array(describe(entries[i]))
	return "\n".join(lines)

static func describe(entry: Dictionary) -> Array:
	var page: Dictionary = entry.page
	var game: Dictionary = entry.game
	var lines: Array = ["", "%s  %s" % [page.get("at", ""), TITLES[entry.kind]], "  " + String(game.get("where", "Loading the Game"))]
	if game.has("vram"):
		var memory := "GPU %.0f MB, most %.0f MB, textures %.0f MB" % [float(game.vram), float(game.get("peak", 0.0)), float(game.get("tex", 0.0))]
		if game.has("heap"): memory += " · Engine memory %d MB" % int(game.heap)
		lines.append("  %s · Played %d min" % [memory, int(game.get("up", 0)) / 60])
	if game.get("long") is Dictionary:
		lines.append("  Last long frame %d ms at %s (%s), %d in all" % [int(game.long.ms), String(game.long.at).get_slice(" ", 1), game.long.where, int(game.long.count)])
	if game.get("error") is Dictionary:
		lines.append("  Last error at %s, %d times: %s (%s; %s)" % [String(game.error.at).get_slice(" ", 1), int(game.error.count), game.error.text, game.error.source, game.error.where])
	if not String(page.get("error", "")).is_empty(): lines.append("  Page error: " + String(page.error))
	var marks: Array = []
	for mark in [["began", "Began"], ["lost", "Lost its picture"], ["stopped", "Stopped"], ["away", "In the background since"], ["blur", "Out of focus since"], ["closed", "Closed"]]:
		if not String(page.get(mark[0], "")).is_empty(): marks.append("%s %s" % [mark[1], page[mark[0]]])
	lines.append("  " + " · ".join(marks))
	var own: Dictionary = game.get("settings", {})
	lines.append("  Build %s · Resolution %s · Textures %s · Performance log %s" % [page.get("build", "") if not String(page.get("build", "")).is_empty() else "not stamped",
		own.get("resolution", "?"), own.get("textures", "?"), "on" if own.get("perf_log", false) else "off"])
	return lines

## Hears every error the engine or a script reports. It may be called from any thread.
class Listener extends Logger:
	var heard := Callable()
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_WARNING or not heard.is_valid(): return
		var source := "%s:%d %s" % [file, line, function]
		for trace in traces:
			if trace != null and trace.get_frame_count() > 0:
				source = "%s:%d %s" % [trace.get_frame_file(0), trace.get_frame_line(0), trace.get_frame_function(0)]
		var said := rationale if not rationale.is_empty() else code
		if OS.get_thread_caller_id() == OS.get_main_thread_id(): heard.call(said, source)
		else: heard.call_deferred(said, source)
