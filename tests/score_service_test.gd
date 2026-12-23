extends RefCounted
## W20-17: what the game makes of the score server's answers, and the letter wheels.
const Scores = preload("res://src/platform/score_service.gd")
const Wheel = preload("res://src/presentation/letter_wheel.gd")
const Code = preload("res://src/rules/run_code.gd")
const OK_RESULT := HTTPRequest.RESULT_SUCCESS

static func run() -> Array[String]:
	var failures: Array[String] = []
	_answers(failures)
	_refusals(failures)
	_bodies(failures)
	_wheels(failures)
	return failures

static func _check(failures: Array[String], ok: bool, text: String) -> void:
	if not ok: failures.append("scores: " + text)

static func _read(board: String, code: int, data: Variant, result: int = OK_RESULT) -> Dictionary:
	return Scores.read(board, result, code, (data if data is String else JSON.stringify(data)).to_utf8_buffer())

static func _row(points: int) -> Dictionary:
	return Code.start("neon", "kit.neon", 123, [], ["house", "neon"]).merged({"initials": "ABC", "score": points, "matches": 1})

static func _answers(failures: Array[String]) -> void:
	var got := _read("league", 200, {"scores": [_row(300), _row(200)]})
	_check(failures, got.state == "ok" and got.rows.map(func(r): return [r.place, int(r.score)]) == [[1, 300], [2, 200]] and got.rank == -1, "a board was read as %s" % str(got))
	got = _read("league", 200, {"scores": [_row(300)], "rank": 1})
	_check(failures, got.rank == 1, "a post's place was read as %s" % str(got.rank))
	got = _read("league", 200, {"scores": [_row(300)], "rank": 0})
	_check(failures, got.rank == 0, "a post outside the ten was read as %s" % str(got.rank))
	# A row this build cannot start (a newer League, say) leaves its place empty.
	got = _read("league", 200, {"scores": [_row(300), _row(250).merged({"league": "nature"}, true), _row(200)]})
	_check(failures, got.state == "ok" and got.rows.map(func(r): return r.place) == [1, 3], "a row it cannot start was read as %s" % str(got.rows))
	got = _read("world", 200, {"scores": [{"initials": "ABC", "throws": 31}, {"initials": "<b>", "throws": 32}, {"initials": "TIE", "throws": 33.0}]})
	_check(failures, got.state == "ok" and got.rows.map(func(r): return [r.place, r.initials, int(r.throws)]) == [[1, "ABC", 31], [3, "TIE", 33]], "circuits were read as %s" % str(got.rows))
	got = _read("league", 200, {"scores": range(40).map(func(i): return _row(100 - i))})
	_check(failures, got.rows.size() == 10, "showed %d rows" % got.rows.size())

static func _refusals(failures: Array[String]) -> void:
	_check(failures, _read("league", 422, {"error": "x"}).state == "blocked", "blocked initials")
	_check(failures, _read("league", 429, {"error": "x"}).state == "busy", "too many posts")
	for case in [[404, {}], [500, {}], [400, {"error": "x"}], [200, "not json"], [200, ""], [200, []], [200, {}], [200, {"scores": 3}], [200, {"scores": [], "rank": 11}],
			[200, {"scores": [], "rank": -1}], [200, {"scores": [], "rank": "1"}], [200, {"scores": [], "rank": 0.5}]]:
		_check(failures, _read("league", case[0], case[1]).state == "offline", "%s was read as an answer" % str(case))
	_check(failures, _read("league", 200, {"scores": []}, HTTPRequest.RESULT_TIMEOUT).state == "offline", "a timeout was read as an answer")

static func _bodies(failures: Array[String]) -> void:
	var entry := _row(300)
	entry.erase("initials")
	entry.matches = [[300, 200, 2]]
	_check(failures, Scores.body(entry, "ACE").keys().size() == 10 and Scores.body(entry, "ACE").initials == "ACE", "posts %s" % str(Scores.body(entry, "ACE")))
	_check(failures, not entry.has("initials"), "posting changed the run's own entry")

static func _wheels(failures: Array[String]) -> void:
	_check(failures, Wheel.turned("A", 1) == "B" and Wheel.turned("A", -1) == "Z" and Wheel.turned("Z", 1) == "A" and Wheel.turned("M", 27) == "N", "a wheel does not turn through the alphabet and round")
	_check(failures, Wheel.typed("q".unicode_at(0)) == "Q" and Wheel.typed("Q".unicode_at(0)) == "Q" and Wheel.typed("1".unicode_at(0)) == "" and Wheel.typed("é".unicode_at(0)) == "" and Wheel.typed(0) == "", "typed letters")
