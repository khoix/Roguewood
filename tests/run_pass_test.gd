extends RefCounted
## TOP10-TOKEN (W21-6): what the game keeps of a run's token, and tells the server of the run.
## JTOP10 plays the exchange itself against a private server.
const RunPass = preload("res://src/platform/run_pass.gd")
const Store = preload("res://src/persistence/save_store.gd")
const PlayerData = preload("res://src/persistence/player_data.gd")
const Code = preload("res://src/rules/run_code.gd")
const Tour = preload("res://src/rules/endless_run.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	_answers(failures)
	_progress(failures)
	_kept(failures)
	return failures

static func _check(failures: Array[String], ok: bool, text: String) -> void:
	if not ok: failures.append("run pass: " + text)

static func _answers(failures: Array[String]) -> void:
	# [the result, the status, the body, what it means, the token then held]
	var done := HTTPRequest.RESULT_SUCCESS
	for case in [[done, 200, '{"token": "new"}', "ok", "new"], [HTTPRequest.RESULT_TIMEOUT, 0, "", "offline", "old"], [done, 429, '{"error": "x"}', "offline", "old"],
			[done, 503, "", "offline", "old"], [done, 401, '{"error": "x"}', "refused", ""], [done, 403, "{}", "refused", ""], [done, 409, "{}", "refused", ""],
			[done, 404, "<html>", "refused", ""], [done, 200, "<html>", "refused", ""], [done, 200, "[]", "refused", ""], [done, 200, '{"token": 7}', "refused", ""], [done, 200, '{"token": ""}', "refused", ""]]:
		var pass_ := {"board": "world", "start": {}, "token": "old"}
		var state := RunPass.read(pass_, case[0], case[1], case[2].to_utf8_buffer())
		_check(failures, state == case[3] and pass_.token == case[4], "%s was read as %s, holding '%s'" % [str(case), state, pass_.token])

## The words the server checks (server/scores.mjs), whole numbers again after a save.
static func _progress(failures: Array[String]) -> void:
	var league := RunPass.progress_of(Code.start("neon", "kit.neon", 5, [], []).merged({"score": 300.0, "matches": [[200.0, 150.0, 2.0], [100.0, 180.0, 2.0]]}))
	_check(failures, JSON.stringify(league) == '{"matches":[[200,150,2],[100,180,2]]}', "a League run is told as %s" % JSON.stringify(league))
	var tour := RunPass.progress_of(Tour.completed({"seed": 7, "kit": "kit.neon", "leg": 2.0, "half_points": 6.0, "routes": [2.0, 0.0, 0.0]}))
	_check(failures, JSON.stringify(tour) == '{"half_points":6,"leg":2,"routes":[2,0,0]}', "a Tour is told as %s" % JSON.stringify(tour))
	_check(failures, RunPass.progress_of({"trace": "12A", "pass": {}}) == {"trace": "12A"}, "a circuit is told by its throws alone")
	for begun in [{"matches": []}, {"trace": ""}, {"leg": 1, "half_points": 0, "routes": [1, 0, 0]}]:
		_check(failures, RunPass.nothing_yet(begun), "%s is a run just begun" % str(begun))
	for on in [{"matches": [[1, 2, 2]]}, {"trace": "A"}, {"leg": 1, "half_points": 2, "routes": [1, 0, 0]}, {"leg": 2, "half_points": 0, "routes": [2, 0, 0]}]:
		_check(failures, not RunPass.nothing_yet(on), "%s is a run under way" % str(on))
	var start := Code.start("neon", "kit.neon", 5, [], [])
	_check(failures, RunPass._same(JSON.parse_string(JSON.stringify(start)), start.merged({"build": "abcdef1"}, true)), "a saved run on a newer build is the same run")
	_check(failures, not RunPass._same(start, start.merged({"seed": 6}, true)) and not RunPass._same(start, start.merged({"kit": "kit.afterglow"}, true)) and not RunPass._same({}, start), "another seed or kit is another run")
	var device := RunPass.device()
	_check(failures, device.keys().size() == 4 and device.ua is String and device.screen.size() == 2 and device.touch is int and device.driven is bool, "the device is told as %s" % str(device))

static func _kept(failures: Array[String]) -> void:
	var folder := ProjectSettings.globalize_path("user://run_pass_test")
	DirAccess.make_dir_recursive_absolute(folder)
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	var store = Store.create(folder)
	var good := {"board": "world", "start": {}, "token": "t1"}
	store.write("passes", {"world": good, "league": {"board": "league", "start": {}, "token": ""}, "endless": {"board": "world", "start": {}, "token": "t2"}, "junk": 7})
	store.write("career", preload("res://src/persistence/career_profile.gd").fresh())
	_check(failures, "t1" not in PlayerData.export_text(store, folder), "a token leaves with the player's data")
	var passes := RunPass.new(store)
	_check(failures, passes._passes == {"world": good}, "read back as %s" % str(passes._passes))
	_check(failures, passes.held().is_empty(), "no run is on the lane")
	# Without a server, as in these tests, no run takes a pass.
	passes.play("world", {}, func(): return {"trace": ""}, true)
	_check(failures, passes.held().is_empty() and passes._passes == {"world": good}, "a build with no server asks for no token")
	passes.clear()
	_check(failures, not store.exists("passes") and passes._passes.is_empty(), "a reset forgets them")
	passes.free()
	store.write("passes", {"world": 3, "league": [], "endless": {"board": "endless", "start": 4, "token": "t"}})
	passes = RunPass.new(store)
	_check(failures, passes._passes.is_empty(), "damaged passes are no passes")
	passes.free()
