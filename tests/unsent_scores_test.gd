extends RefCounted
## TOP10-LATER (W21-7): the scores that wait on the device, and what the player is told of
## each. JTOP10's stage 7 sends them, to a server that went away and came back.
const Unsent = preload("res://src/platform/unsent_scores.gd")
const RunPass = preload("res://src/platform/run_pass.gd")
const Store = preload("res://src/persistence/save_store.gd")
const PlayerData = preload("res://src/persistence/player_data.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	_kept(failures)
	_words(failures)
	return failures

static func _check(failures: Array[String], ok: bool, text: String) -> void:
	if not ok: failures.append("unsent scores: " + text)

static func _circuit(token := "t") -> Dictionary:
	return {"trace": "0".repeat(40), "pass": {"board": "world", "start": {}, "token": token}}

static func _kept(failures: Array[String]) -> void:
	var folder := ProjectSettings.globalize_path("user://unsent_scores_test")
	DirAccess.make_dir_recursive_absolute(folder)
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	var store = Store.create(folder)
	var passes := RunPass.new(store)
	var unsent := Unsent.new(store, passes)
	_check(failures, unsent.count("world") == 0 and not store.exists("unsent"), "nothing waits at first")
	var mine := _circuit()
	_check(failures, unsent.add("world", mine, "ACE") and unsent.add("world", _circuit("u"), "ZOE") and unsent.add("world", mine, "ACE"), "a score is kept")
	_check(failures, unsent.count("world") == 2 and unsent.count("league") == 0, "once, however often it is saved (%d)" % unsent.count("world"))
	unsent.send() # these tests have no server
	_check(failures, unsent.count("world") == 2, "and stays with no server to send it to")
	store.write("career", preload("res://src/persistence/career_profile.gd").fresh())
	_check(failures, "\"t\"" not in PlayerData.export_text(store, folder), "it does not leave with the player's data")
	var later := Unsent.new(store, passes)
	_check(failures, later._waiting.map(func(score): return [score.initials, score.entry["pass"].token]) == [["ZOE", "u"], ["ACE", "t"]], "a later start of the game has them (%s)" % str(later._waiting))
	later.clear()
	_check(failures, later.count("world") == 0 and not store.exists("unsent"), "a reset forgets them")
	later.free()
	store.write("unsent", {"scores": [7, {"board": "world"}, {"board": "world", "initials": "ACE", "entry": _circuit("")}, {"board": "moon", "initials": "ACE", "entry": _circuit()}, {"board": "world", "initials": "FIT", "entry": _circuit()}]})
	later = Unsent.new(store, passes)
	_check(failures, later._waiting.size() == 1 and later._waiting[0].initials == "FIT", "what cannot be sent is not kept")
	later.free()
	store.directory = folder.path_join("missing/folder")
	_check(failures, not unsent.add("world", _circuit("v"), "NEW") and unsent.count("world") == 2, "a score that could not be written is not promised")
	unsent.free()
	passes.free()

static func _words(failures: Array[String]) -> void:
	var run := {"board": "league", "entry": {"score": 70.0, "matches": []}}
	for case in [[run, {"state": "ok", "rank": 7}, "Your score of 70 is now number 7 on the shared Top 10."],
			[run, {"state": "ok", "rank": 0}, "Your score of 70 was sent. The Top 10 is still ahead of it."],
			[run, {"state": "blocked", "rank": -1}, "Your score of 70 was not posted. Its initials are not allowed."],
			[run, {"state": "refused", "rank": -1}, "Your score of 70 was not posted. The shared board could not confirm it."],
			[{"board": "endless", "entry": {"leg": 3.0}}, {"state": "ok", "rank": 2}, "Your Tour to leg 3 is now number 2 on the shared Top 10."],
			[{"board": "world", "entry": _circuit()}, {"state": "expired", "rank": -1}, "Your circuit of 40 throws was not posted. The shared board could not confirm it."]]:
		_check(failures, Unsent.words(case[0], case[1]) == case[2], "said: %s" % Unsent.words(case[0], case[1]))
