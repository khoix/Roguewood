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
	_places(failures)
	_bodies(failures)
	_wheels(failures)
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
	got = _read("league", 200, {"scores": [_row(300), _row(250).merged({"league": "nature"}, true), _row(200)]})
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
	for case in [[404, {}], [500, {}], [400, {"error": "x"}], [200, "not json"], [200, ""], [200, []], [200, {}], [200, {"scores": 3}], [200, {"scores": [], "rank": 11}],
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
	var newer := _read("league", 200, {"scores": range(10).map(func(i): return _row(100 - i * 10) if i < 8 else _row(100 - i * 10).merged({"league": "nature"}, true))})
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
	_check(failures, Scores.body(entry, "ACE").keys().size() == 10 and Scores.body(entry, "ACE").initials == "ACE", "posts %s" % str(Scores.body(entry, "ACE")))
	_check(failures, not entry.has("initials"), "posting changed the run's own entry")

static func _wheels(failures: Array[String]) -> void:
	_check(failures, Wheel.turned("A", 1) == "B" and Wheel.turned("A", -1) == "Z" and Wheel.turned("Z", 1) == "A" and Wheel.turned("M", 27) == "N", "a wheel does not turn through the alphabet and round")
	_check(failures, Wheel.typed("q".unicode_at(0)) == "Q" and Wheel.typed("Q".unicode_at(0)) == "Q" and Wheel.typed("1".unicode_at(0)) == "" and Wheel.typed("é".unicode_at(0)) == "" and Wheel.typed(0) == "", "typed letters")
