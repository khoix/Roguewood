extends RefCounted
## CRASH-1 (W21-1): the crash record that is always on. What each kind of ending leaves for
## the next start, on the device's own file store (the browser's is JW04's).
const Record = preload("res://src/platform/crash_record.gd")
const DIR := "user://crash-test"

class Shell extends Node:
	var screen := "menu"
	var lab = null
	var clubhouse = null
	var content := {"id": "house", "name": "House League"}
class Division extends RefCounted:
	var match_index := 1
	func division_number() -> int: return 3
class Lab extends Node:
	var state := "rolling"
	var frame_number := 14
	var match_frame := 2
	var roll_index := 1
	var shared := {}
	var tour := {}
	var division := Division.new()
	var content := {}

static func run() -> Array[String]:
	var failures: Array[String] = []
	var expect := func(ok: bool, what: String):
		if not ok: failures.append("CRASH-1: " + what)
	_wipe()
	_verdicts(expect)
	_places(expect)
	_sessions(expect)
	_kept(expect)
	_noticed(expect)
	_wipe()
	return failures

static func _wipe() -> void:
	for file in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		DirAccess.remove_absolute(DIR.path_join(file))

static func _start(place := "Clubhouse · Lanes") -> Node:
	var record: Node = Record.new()
	record.save_dir = DIR
	record.begin()
	record.note(place)
	return record

static func _verdicts(expect: Callable) -> void:
	for sample in [[{}, "view"], [{"away": "12:00"}, "background"], [{"closed": "12:00"}, ""], [{"away": "12:00", "closed": "12:01"}, ""],
			[{"lost": "12:00"}, "lost"], [{"lost": "12:00", "closed": "12:01"}, "lost"], [{"stopped": "12:00", "closed": "12:01"}, "stopped"],
			[{"lost": "12:00", "away": "12:00"}, "lost"]]:
		expect.call(Record.verdict(sample[0]) == sample[1], "%s is judged '%s', not '%s'" % [sample[0], sample[1], Record.verdict(sample[0])])

static func _places(expect: Callable) -> void:
	var shell := Shell.new()
	expect.call(Record.place(null) == "Starting", "no shell yet (%s)" % Record.place(null))
	expect.call(Record.place(shell) == "Clubhouse", "the Clubhouse (%s)" % Record.place(shell))
	shell.screen = "session"
	var lab := Lab.new()
	shell.lab = lab
	var at := "Division 3 · Match 2 · Frame 2 · Roll 1 · Rolling"
	for sample in [
			["a League run", {}, {}, {"id": "house", "name": "House League"}, "House League · " + at],
			["a seed run", {"seed": 5}, {}, {"id": "neon", "name": "Neon League"}, "Seed Run · Neon League · " + at],
			["the Tour", {}, {"leg": 4}, {"id": "royal", "name": "Royal League"}, "Endless Tour · Leg 4 · Royal League · " + at],
			["a puzzle", {}, {}, {"id": "practice", "name": "Practice", "puzzle_record": "x", "puzzle": {"id": "puzzle.lms.4"}}, "Puzzle · Lms 4 · Frame 2 · Roll 1 · Rolling"],
			["Around The World", {}, {}, {"id": "practice", "name": "Practice", "puzzle_record": "x", "world": true}, "Around The World · Frame 2 · Roll 1 · Rolling"]]:
		lab.shared = sample[1]
		lab.tour = sample[2]
		lab.content = sample[3]
		expect.call(Record.place(shell) == sample[4], "%s is named (%s)" % [sample[0], Record.place(shell)])
	lab.free()
	shell.free()

static func _sessions(expect: Callable) -> void:
	# A process that ends with no word leaves a crash, with its place, for the next start.
	_start("Seed Run · Neon League · Division 2").free()
	var next := _start()
	expect.call(next.entries.size() == 1 and next.entries[0].kind == "view" and next.entries[0].game.where == "Seed Run · Neon League · Division 2",
		"a session that never closed is a crash, with its place (%s)" % [next.entries])
	# The record itself outlives the starts after it, and a clean exit adds nothing.
	next.close()
	next.free()
	var third := _start()
	expect.call(third.entries.size() == 1, "a clean exit leaves nothing new (%d kept)" % third.entries.size())
	# In the background a phone may end the app as it likes; back in view it may not.
	third.away(true)
	third.free()
	var fourth := _start()
	expect.call(fourth.entries.size() == 2 and fourth.entries[1].kind == "background" and fourth.crashes().size() == 1,
		"an app ended in the background is told apart from a crash (%s)" % [fourth.entries.map(func(e): return e.kind)])
	fourth.away(true)
	fourth.away(false)
	fourth.free()
	var fifth := _start()
	expect.call(fifth.entries.size() == 3 and fifth.entries[2].kind == "view", "back in view, an ending is a crash again")
	fifth.clear()
	fifth.close()
	fifth.free()
	var sixth := _start()
	expect.call(sixth.entries.is_empty(), "Clear empties the record for good")
	sixth.close()
	sixth.free()
	# A file torn by the crash itself is no session and stops nothing.
	for file in ["crash_session.json", "crash_log.json"]:
		var torn := FileAccess.open(DIR.path_join(file), FileAccess.WRITE)
		torn.store_string("{\"page\": {\"be")
		torn.close()
	var seventh := _start()
	expect.call(seventh.entries.is_empty(), "a torn file is read as nothing")
	seventh.close()
	seventh.free()

static func _kept(expect: Callable) -> void:
	var record := _start()
	for i in Record.KEEP_CRASHES + 5: record.keep({"id": "c%d" % i, "page": {}, "game": {"where": "Crash %d" % i}})
	for i in Record.KEEP_BACKGROUND + 5: record.keep({"id": "b%d" % i, "page": {"away": "x"}, "game": {"where": "Away %d" % i}})
	var crashes: Array = record.crashes()
	expect.call(crashes.size() == Record.KEEP_CRASHES and crashes.back().game.where == "Crash %d" % (Record.KEEP_CRASHES + 4), "the newest crashes are kept (%d)" % crashes.size())
	expect.call(record.entries.size() == Record.KEEP_CRASHES + Record.KEEP_BACKGROUND, "background endings never push a crash out (%d)" % record.entries.size())
	record.clear()
	record.close()
	record.free()

static func _noticed(expect: Callable) -> void:
	var record := _start("Clubhouse · Binder")
	record.long_frame(412.4)
	record.error("Index 4 out of bounds", "res://src/a.gd:12")
	record.error("Index 4 out of bounds", "res://src/a.gd:12")
	record.note("Clubhouse · Binder") # a repeat waits for the next note
	record.free()
	var next := _start()
	var game: Dictionary = next.entries[0].game
	expect.call(int(game.long.ms) == 412 and game.long.where == "Clubhouse · Binder", "the last long frame and its place (%s)" % [game.get("long")])
	expect.call(game.error.text == "Index 4 out of bounds" and game.error.source == "res://src/a.gd:12" and int(game.error.count) == 2, "the last error, counted (%s)" % [game.get("error")])
	expect.call(game.has("vram") and game.has("peak") and game.settings.resolution == "normal", "GPU memory and the settings (%s)" % [game])
	var text: String = next.text()
	for part in ["1 crash", "Clubhouse · Binder", "412 ms", "Index 4 out of bounds", "res://src/a.gd:12", "GPU"]:
		expect.call(text.contains(part), "the copied record says %s:\n%s" % [part, text])
	next.clear()
	expect.call(next.text().contains("No crashes recorded"), "an empty record says so")
	next.close()
	next.free()
