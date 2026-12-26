extends RefCounted
## W20-17: a run code (src/rules/run_code.gd) names a run's whole start: League, kit,
## seed, unlocked shop items, opened Leagues and the build it was made on.
const Code = preload("res://src/rules/run_code.gd")
const Sets = preload("res://src/rules/content_set.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	_covers_the_game(failures)
	_round_trip(failures)
	_refusals(failures)
	_older_codes(failures)
	_rows(failures)
	_builds(failures)
	return failures

static func _check(failures: Array[String], ok: bool, text: String) -> void:
	if not ok: failures.append("run code: " + text)

## Every live League, kit and gate that opens an item has its place in the code. A gate's
## bit never moves: the first ones are written out here.
static func _covers_the_game(failures: Array[String]) -> void:
	var graph := Sets.career_graph(Sets.UNLOCKS)
	for league in Sets.LEAGUES:
		_check(failures, league in Code.LEAGUES, "no place for the %s League" % league)
		for kit in Sets.league_kits(league):
			_check(failures, kit.id in Code.KITS, "no place for %s" % kit.id)
	for gate in graph.items_by_gate:
		_check(failures, gate in Code.GATES, "cannot carry %s, so its shop items would be missing" % gate)
	for list in [Code.LEAGUES, Code.KITS, Code.GATES]:
		var seen := {}
		for id in list: seen[id] = true
		_check(failures, seen.size() == list.size(), "an entry is listed twice")
	_check(failures, Code.LEAGUES.slice(0, 7) == ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"], "the League bits moved")
	_check(failures, Code.GATES[0] == "gate.custodian_cleared" and Code.GATES[38] == "gate.wisp_cleared" and Code.GATES[47] == "gate.mastery_under_pressure" and Code.GATES.size() == 57, "the gate bits moved (%d gates)" % Code.GATES.size())
	_check(failures, Code.GATES.size() <= 60, "the pool no longer fits its 15 digits")

static func _sample() -> Dictionary:
	var made := Code.start("foundry", "kit.forge", 2147483646, [Code.GATES[38], Code.GATES[0]], ["house", "foundry"])
	made.build = "abcdef1"
	return made

const TEXT := "RW2-FOUNDRY-FORGE-2147483646-4000000001-21-ABCDEF1"

static func _round_trip(failures: Array[String]) -> void:
	var sample := _sample()
	_check(failures, Code.valid(sample), "a fresh start is not valid (%s)" % str(sample))
	_check(failures, Code.format_code(sample) == TEXT, "written as %s" % Code.format_code(sample))
	_check(failures, Code.parse("  " + TEXT.to_lower() + "\n") == sample, "read back as %s" % str(Code.parse(TEXT)))
	_check(failures, Code.unlocked(sample) == [Code.GATES[0], Code.GATES[38]], "the unlocks came back as %s" % str(Code.unlocked(sample)))
	_check(failures, Code.opened(sample) == ["house", "foundry"], "the open Leagues came back as %s" % str(Code.opened(sample)))
	var all := Code.start("house", "kit.house", 1, Code.GATES, Code.LEAGUES)
	_check(failures, Code.unlocked(Code.parse(Code.format_code(all))) == Code.GATES and Code.opened(Code.parse(Code.format_code(all))) == Code.LEAGUES, "a full Career did not come back")
	var fresh := Code.start("house", "kit.house", 7, [], ["house", "neon", "salvage"])
	_check(failures, Code.format_code(fresh).begins_with("RW2-HOUSE-HOUSE-7-0-7-"), "a new player's code is %s" % Code.format_code(fresh))
	# A run saved before shops followed the open Leagues has none recorded: 0, no filter.
	_check(failures, Code.opened(Code.start("house", "kit.house", 7, [], [])) == [], "a run without a League filter gained one")
	_check(failures, Code.start("house", "kit.house", 7, ["gate.mastery_spare_hand"], []).pool == "0", "a gate that opens nothing changed the code")

static func _refusals(failures: Array[String]) -> void:
	for change in [["FOUNDRY", "LAB"], ["FOUNDRY", "MARSH"], ["FORGE", "UNKNOWN"], ["2147483646", "0"],
			["2147483646", "2147483647"], ["2147483646", "3.2"], ["2147483646", "02"], ["2147483646", "-5"], ["4000000001", "0004000000001"], ["4000000001", "200000000000000"],
			["4000000001", "4000000000000000000001"], ["4000000001", "G"], ["4000000001", ""], ["-21-", "-80-"], ["-21-", "-021-"], ["-21-", "--"],
			["ABCDEF1", "BAD"], ["ABCDEF1", "ABCDEF1-ABC"], ["ABCDEF1", "ABCDEFG"]]:
		var text := TEXT.replace(change[0], change[1])
		_check(failures, Code.parse(text).is_empty(), "accepted %s" % text)
		_check(failures, Code.problem(text) == "That is not a run code.", "says of %s: %s" % [text, Code.problem(text)])
	_check(failures, Code.problem(TEXT) == "", "a good code has a problem: %s" % Code.problem(TEXT))
	_check(failures, Code.parse("x".repeat(100000)).is_empty() and Code.parse("").is_empty(), "accepted a long or empty text")

## RW1 was the first form of the code, on a branch: five Leagues, one route choice, no
## open Leagues. It is named as old, never read as something else.
static func _older_codes(failures: Array[String]) -> void:
	for old in ["RW1-NEON-TOURNAMENT-2147483646-4000000001-ABCDEF1", TEXT.replace("RW2", "RW1")]:
		_check(failures, Code.parse(old).is_empty(), "read the old code %s" % old)
		_check(failures, Code.problem(old) == "That code is from an older version of the game.", "says of an old code: %s" % Code.problem(old))
	_check(failures, Code.problem(TEXT.replace("RW2", "RW3")) == "That code is from a newer version of the game.", "says of a newer code: %s" % Code.problem(TEXT.replace("RW2", "RW3")))

## A row from the server is checked like a code before it is shown.
static func _rows(failures: Array[String]) -> void:
	var row := _sample().merged({"initials": "ABC", "score": 199, "matches": 1})
	_check(failures, Code.valid_row(JSON.parse_string(JSON.stringify(row))), "a good row was refused")
	for bad in [{"seed": "123"}, {"initials": "[X]"}, {"initials": "AB"}, {"initials": "abc"}, {"matches": 25}, {"matches": 0}, {"build": null},
			{"pool": "400000000z"}, {"opens": 33}, {"score": -1}, {"score": 0.5}, {"score": 1e300}, {"version": []}, {"version": "RW1"}]:
		_check(failures, not Code.valid_row(row.merged(bad, true)), "a bad row was accepted (%s)" % str(bad))
	_check(failures, not Code.valid_row([]) and not Code.valid_row(null), "something that is not a row was accepted")

## A code from another build starts the same way only if the items did not change since.
static func _builds(failures: Array[String]) -> void:
	var here := _sample()
	_check(failures, Code.same_build(here, "abcdef1") and not Code.same_build(here, "1234567"), "cannot tell its own build from another")
