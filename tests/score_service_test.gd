extends RefCounted
## W20-17: what the game makes of the score server's answers, and the letter wheels.
const Scores = preload("res://src/platform/score_service.gd")
const Wheel = preload("res://src/presentation/letter_wheel.gd")
const Code = preload("res://src/rules/run_code.gd")
const Device = preload("res://src/persistence/device_scores.gd")
const Store = preload("res://src/persistence/save_store.gd")
const OK_RESULT := HTTPRequest.RESULT_SUCCESS

static func run() -> Array[String]:
	var failures: Array[String] = []
	_answers(failures)
	_refusals(failures)
	_places(failures)
	_bodies(failures)
	_wheels(failures)
	_hosts(failures)
	_device(failures)
	return failures

static func _check(failures: Array[String], ok: bool, text: String) -> void:
	if not ok: failures.append("scores: " + text)

static func _read(board: String, code: int, data: Variant, result: int = OK_RESULT) -> Dictionary:
	return Scores.read(board, result, code, (data if data is String else JSON.stringify(data)).to_utf8_buffer())

static func _row(points: int) -> Dictionary:
	return Code.start("neon", "kit.neon", 123, [], ["house", "neon"]).merged({"initials": "ABC", "score": points, "matches": 1})

static func _tour(leg: int, half_points: float) -> Dictionary:
	return {"initials": "ABC", "seed": 77, "kit": "kit.neon", "leg": leg, "half_points": half_points}

static func _answers(failures: Array[String]) -> void:
	var got := _read("league", 200, {"scores": [_row(300), _row(200)]})
	_check(failures, got.state == "ok" and got.rows.map(func(r): return [r.place, int(r.score)]) == [[1, 300], [2, 200]] and got.rank == -1, "a board was read as %s" % str(got))
	got = _read("league", 200, {"scores": [_row(300)], "rank": 1})
	_check(failures, got.rank == 1, "a post's place was read as %s" % str(got.rank))
	got = _read("league", 200, {"scores": [_row(300)], "rank": 0})
	_check(failures, got.rank == 0, "a post outside the ten was read as %s" % str(got.rank))
	# A row this build cannot start (a newer League, say) leaves its place empty.
	got = _read("league", 200, {"scores": [_row(300), _row(250).merged({"league": "marsh"}, true), _row(200)]})
	_check(failures, got.state == "ok" and got.rows.map(func(r): return r.place) == [1, 3], "a row it cannot start was read as %s" % str(got.rows))
	got = _read("world", 200, {"scores": [{"initials": "ABC", "throws": 31}, {"initials": "<b>", "throws": 32}, {"initials": "TIE", "throws": 33.0}]})
	_check(failures, got.state == "ok" and got.rows.map(func(r): return [r.place, r.initials, int(r.throws)]) == [[1, "ABC", 31], [3, "TIE", 33]], "circuits were read as %s" % str(got.rows))
	# TOP10-TOUR: the Tour's rows, half points as the game keeps them.
	got = _read("endless", 200, {"scores": [_tour(12, 90), _tour(3, 18).merged({"kit": "kit.canopy"}, true), _tour(3, 17.0), _tour(0, 2), _tour(2, 0), _tour(2, 9.5), {"initials": "ABC"}]})
	_check(failures, got.state == "ok" and got.rows.map(func(r): return [r.place, int(r.leg), int(r.half_points)]) == [[1, 12, 90], [3, 3, 17]] and got.taken == 7, "Tours were read as %s" % str(got.rows))
	got = _read("league", 200, {"scores": range(40).map(func(i): return _row(100 - i))})
	_check(failures, got.rows.size() == 10, "showed %d rows" % got.rows.size())

static func _refusals(failures: Array[String]) -> void:
	_check(failures, _read("league", 422, {"error": "x"}).state == "blocked", "blocked initials")
	_check(failures, _read("league", 429, {"error": "x"}).state == "busy", "too many posts")
	_check(failures, _read("league", 401, {"error": "x"}).state == "expired", "a token out of time")
	for code in [400, 403, 409]: _check(failures, _read("league", code, {"error": "x"}).state == "refused", "%d refuses the run" % code)
	for case in [[404, {}], [500, {}], [200, "not json"], [200, ""], [200, []], [200, {}], [200, {"scores": 3}], [200, {"scores": [], "rank": 11}],
			[200, {"scores": [], "rank": -1}], [200, {"scores": [], "rank": "1"}], [200, {"scores": [], "rank": 0.5}]]:
		_check(failures, _read("league", case[0], case[1]).state == "offline", "%s was read as an answer" % str(case))
	_check(failures, _read("league", 200, {"scores": []}, HTTPRequest.RESULT_TIMEOUT).state == "offline", "a timeout was read as an answer")

## TOP10-PROMPT: the place a score would take, which decides whether a run's end asks for
## initials. 0: it would not be kept.
static func _places(failures: Array[String]) -> void:
	var full := _read("league", 200, {"scores": range(10).map(func(i): return _row(100 - i * 10))}) # 100 down to 10
	for case in [[101, 1], [100, 2], [55, 6], [11, 10], [10, 0], [5, 0], [0, 0]]: # a tie is the earlier run's
		_check(failures, Scores.place_for(full, case[0]) == case[1], "%d on a full board would be number %d, not %d" % [case[0], Scores.place_for(full, case[0]), case[1]])
	var short := _read("league", 200, {"scores": [_row(50), _row(40)]})
	_check(failures, Scores.place_for(short, 60) == 1 and Scores.place_for(short, 3) == 3 and Scores.place_for(short, 0) == 0, "an open place takes any score but none")
	_check(failures, Scores.place_for(_read("league", 200, {"scores": []}), 1) == 1, "the first score leads an empty board")
	# Rows this build cannot read still hold their places.
	var newer := _read("league", 200, {"scores": range(10).map(func(i): return _row(100 - i * 10) if i < 8 else _row(100 - i * 10).merged({"league": "marsh"}, true))})
	_check(failures, Scores.place_for(newer, 1) == 0 and Scores.place_for(newer, 35) == 8, "a newer League's rows hold their places (%d, %d)" % [Scores.place_for(newer, 1), Scores.place_for(newer, 35)])
	for state in ["offline", "busy"]:
		_check(failures, Scores.place_for({"state": state, "rows": [], "rank": -1, "taken": 0}, 500) == 0, "no answer (%s) is not an open board" % state)
	_check(failures, Scores.place_for({}, 500) == 0, "nothing asked is not an open board")
	# Around The World: the fewest throws lead.
	var circuits := _read("world", 200, {"scores": range(10).map(func(i): return {"initials": "ABC", "throws": 40 + i * 10})}).merged({"board": "world"}) # 40 to 130
	for case in [[31, 1], [40, 2], [45, 2], [129, 10], [130, 0], [500, 0]]:
		_check(failures, Scores.place_for(circuits, case[0]) == case[1], "%d throws would be number %d, not %d" % [case[0], Scores.place_for(circuits, case[0]), case[1]])

	# The Endless Tour (owner, 2026-12-23): "Primarily by leg ... Leg ranking tiebreakers settled by points."
	var tours := _read("endless", 200, {"scores": [_tour(9, 60), _tour(5, 40), _tour(5, 30), _tour(4, 60)]}).merged({"board": "endless"})
	for case in [[10, 54, 1], [9, 61, 1], [9, 60, 2], [8, 200, 2], [5, 41, 2], [5, 40, 3], [5, 30, 4], [4, 61, 4], [4, 60, 5], [1, 2, 5]]:
		_check(failures, Scores.place_for(tours, case[0], case[1]) == case[2], "leg %d with %d would be number %d, not %d" % [case[0], case[1], Scores.place_for(tours, case[0], case[1]), case[2]])
	var full_tours := _read("endless", 200, {"scores": range(10).map(func(i): return _tour(12 - i, 30))}).merged({"board": "endless"}) # legs 12 to 3
	_check(failures, Scores.place_for(full_tours, 3, 30) == 0 and Scores.place_for(full_tours, 3, 31) == 10 and Scores.place_for(full_tours, 2, 99) == 0, "a full board of Tours keeps ten")

static func _bodies(failures: Array[String]) -> void:
	var entry := _row(300)
	entry.erase("initials")
	entry.matches = [[300, 200, 2]]
	entry["pass"] = {"token": "t"}
	var sent := Scores.body(entry, "ACE")
	_check(failures, sent.keys().size() == 11 and sent.initials == "ACE" and sent.token == "t" and not sent.has("pass"), "posts %s" % str(sent))
	_check(failures, not entry.has("initials") and entry.has("pass"), "posting changed the run's own entry")

static func _wheels(failures: Array[String]) -> void:
	_check(failures, Wheel.turned("A", 1) == "B" and Wheel.turned("A", -1) == "Z" and Wheel.turned("Z", 1) == "A" and Wheel.turned("M", 27) == "N", "a wheel does not turn through the alphabet and round")
	_check(failures, Wheel.typed("q".unicode_at(0)) == "Q" and Wheel.typed("Q".unicode_at(0)) == "Q" and Wheel.typed("1".unicode_at(0)) == "" and Wheel.typed("é".unicode_at(0)) == "" and Wheel.typed(0) == "", "typed letters")

## TOP10-LOCAL (W21-5): where the page's own host keeps no scores, no request is made.
static func _hosts(failures: Array[String]) -> void:
	for host in ["khoix.github.io", "html-classic.itch.zone", "html.itch.zone", "someone.itch.io"]:
		_check(failures, Scores.serverless(host), "%s has no score server" % host)
	for host in ["khoix.net", "localhost", "127.0.0.1", "github.io.example.com", "notitch.io", ""]:
		_check(failures, not Scores.serverless(host), "%s may have a score server" % host)

static func _run_entry(points: int, run_seed := 123) -> Dictionary:
	return Code.start("neon", "kit.neon", run_seed, [], ["house", "neon"]).merged({"score": points, "matches": [[points, 9999, 2]]})

static func _tour_entry(leg: int, half_points: int, run_seed := 77) -> Dictionary:
	return {"seed": run_seed, "kit": "kit.neon", "leg": leg, "half_points": half_points, "routes": [leg, 0, 0]}

## The three boards kept on the device: ranked and trimmed as the server's are.
static func _device(failures: Array[String]) -> void:
	var folder := ProjectSettings.globalize_path("user://device_scores_test")
	DirAccess.make_dir_recursive_absolute(folder)
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	var store = Store.create(folder)
	var device = Device.new(store)
	var got: Dictionary = device.read("league")
	_check(failures, got.state == "ok" and got.rows == [] and got.taken == 0 and got.rank == -1 and got.device and not got.posted and got.board == "league", "an empty device board is %s" % str(got))
	_check(failures, not store.exists("boards"), "looking writes nothing")
	got = device.post("league", _run_entry(300), "ACE")
	_check(failures, got.state == "ok" and got.rank == 1 and got.posted and got.device and got.rows.size() == 1 and got.rows[0].initials == "ACE" and int(got.rows[0].matches) == 1, "a first run is kept as %s" % str(got))
	device.post("league", _run_entry(500, 5), "TOP")
	got = device.post("league", _run_entry(300, 6), "TIE")
	_check(failures, got.rank == 3 and got.rows.map(func(r): return [r.place, r.initials]) == [[1, "TOP"], [2, "ACE"], [3, "TIE"]], "a tie is the earlier run's (%s)" % str(got.rows.map(func(r): return r.initials)))
	got = device.post("league", _run_entry(300), "NEW")
	_check(failures, got.rank == 2 and got.rows.size() == 3 and got.rows[1].initials == "ACE", "the same run takes one place, whoever signs it")
	for i in 9: got = device.post("league", _run_entry(400 + i, 20 + i), "MID")
	_check(failures, got.rows.size() == 10 and got.taken == 10 and got.rows[0].initials == "TOP" and int(got.rows[9].score) == 400, "ten are kept (%s)" % str(got.rows.map(func(r): return int(r.score))))
	got = device.post("league", _run_entry(10, 99), "LOW")
	_check(failures, got.rank == 0 and got.rows.size() == 10, "one below them all is not")
	_check(failures, store.read("boards").payload.league.size() == 10, "and the file holds ten")
	_check(failures, Scores.place_for(device.read("league"), 450) == 2, "a run's end can ask it for a place")
	# The Tour and Around The World, by their own rules.
	for tour in [[3, 18, 1], [5, 10, 2], [3, 20, 3], [3, 18, 4]]: got = device.post("endless", _tour_entry(tour[0], tour[1], tour[2]), "TUR")
	_check(failures, got.rows.map(func(r): return int(r.seed)) == [2, 3, 1, 4] and got.rank == 4 and not got.rows[0].has("routes"), "Tours rank by leg, then points (%s)" % str(got.rows))
	_check(failures, device.post("endless", _tour_entry(3, 19, 1), "TUR").rows.size() == 5, "a Tour of the same seed and leg with other points is another Tour")
	for throws in [40, 31, 35]: got = device.post("world", {"trace": "0".repeat(throws)}, "ZOE")
	_check(failures, got.rows.map(func(r): return int(r.throws)) == [31, 35, 40] and got.rank == 2, "circuits rank by the fewest throws (%s)" % str(got.rows))
	got = device.post("world", {"trace": "0".repeat(35)}, "ZOE")
	_check(failures, got.rows.size() == 3 and got.rank == 2, "the same initials and throws take one place, as on the server")
	# A later start of the game reads the same boards.
	var later = Device.new(Store.create(folder))
	_check(failures, later.read("league") == device.read("league") and later.read("league").rows.size() == 10 and later.read("world").rows.size() == 3 and later.read("endless").rows.size() == 5, "the boards outlive the game")
	# What cannot be read is not shown, and does not stop the next score.
	store.write("boards", {"league": [_row(50), "junk", {"initials": "BAD"}], "world": 7})
	_check(failures, device.read("league").rows.size() == 1 and device.read("world").rows == [] and device.read("endless").rows == [], "a damaged board shows what can be read")
	_check(failures, device.post("league", _run_entry(60), "FIX").rank == 1 and device.post("world", {"trace": "0".repeat(32)}, "FIX").rank == 1, "and takes the next score")
	# No room to write: the player is told, not congratulated.
	store.directory = folder.path_join("missing/folder")
	got = device.post("league", _run_entry(70, 8), "ACE")
	_check(failures, got.state == "unsaved" and got.posted and got.rows == [], "a score that could not be written is not placed (%s)" % str(got))
