extends RefCounted
## W20-20 (owner, 2026-12-18): Puzzle Challenge's puzzles, read from
## content/puzzles/puzzles.json, their medals, and the record of today's best per
## puzzle (kept beside the saves, never inside them, as W19-13e's was).
##
## A puzzle: id ("puzzle.<family>.<name>"), family (last_man_standing; pattern from
## W20-23), name, pattern (the spots that must be left standing, ascending), rack
## (spot -> pin id; the rest are Wood), charms, frames, medals {bronze, silver, gold}
## (the score each needs; bronze solves), solution (Assist throws the physics suite
## replays), held (of ten one-step nudges of its last throw, how many still leave the
## pattern), and an optional hint (short lines).
##
## Medals live in the Career (CareerProfile "puzzles": id -> {medal, best}), so they
## travel with Export Player Data; today's best does not.
const Contracts = preload("res://src/contracts/contracts.gd")
const PATH := "res://content/puzzles/puzzles.json"
const FAMILIES := ["last_man_standing", "pattern"]
const MEDALS := ["bronze", "silver", "gold"] # lowest first
const FIRST := "puzzle.lms.10" # today's Leave One Standing, Last Man Standing's Spot 10
const HELD_BAR := 5 # W20-21: a shipped line survives at least 5 of 10 nudges
const THROW_KEYS := ["start_x", "angle_deg", "power", "spin"]

static func load_all(path: String = PATH) -> Array:
	var data = Contracts.read_json(path)
	return data.get("puzzles", []) if data is Dictionary else []

static func find(id: String, path: String = PATH) -> Dictionary:
	for puzzle in load_all(path):
		if puzzle.id == id: return puzzle
	return {}

## The kit's ten pins for a puzzle: Wood, with its rack's pins in their spots.
static func pins(puzzle: Dictionary) -> Array:
	var out: Array = []
	for spot in range(1, 11):
		out.append(String(puzzle.get("rack", {}).get(str(spot), "pin.wood")))
	return out

static func goal(puzzle: Dictionary) -> int:
	return int(puzzle.get("medals", {}).get("bronze", 0))

## The medal a score earns ("" when it falls short of bronze).
static func medal(puzzle: Dictionary, score: int) -> String:
	var earned := ""
	for name in MEDALS:
		if score >= int(puzzle.get("medals", {}).get(name, 0)): earned = name
	return earned

static func rank(medal_name: String) -> int:
	return MEDALS.find(medal_name)

## Every problem with the puzzles file, against the catalogue's ids.
static func validate(data: Variant, catalogue: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not data is Dictionary or int(data.get("schema_version", 0)) != 1 or not data.get("puzzles") is Array:
		errors.append("puzzles: not a schema 1 record with a puzzles list")
		return errors
	var items := {}
	for entry in catalogue.get("items", []):
		items[entry.id] = entry
	var seen := {}
	for puzzle in data.puzzles:
		var id := String(puzzle.get("id", ""))
		var at := "puzzles: " + (id if not id.is_empty() else "(no id)")
		if not id.begins_with("puzzle.") or seen.has(id): errors.append(at + ": id missing, malformed or repeated")
		seen[id] = true
		if String(puzzle.get("family", "")) not in FAMILIES: errors.append(at + ": unknown family")
		if String(puzzle.get("name", "")).is_empty(): errors.append(at + ": no name")
		var pattern: Array = puzzle.get("pattern", [])
		var sorted_pattern := pattern.duplicate()
		sorted_pattern.sort()
		if pattern.is_empty() or pattern != sorted_pattern or pattern.any(func(s): return int(s) < 1 or int(s) > 10 or float(s) != int(s)):
			errors.append(at + ": pattern must list spots 1 to 10, ascending")
		for spot in puzzle.get("rack", {}):
			var pin_id := String(puzzle.rack[spot])
			if not spot.is_valid_int() or int(spot) < 1 or int(spot) > 10 or items.get(pin_id, {}).get("category", "") != "pin":
				errors.append(at + ": rack %s:%s is not a pin in a spot" % [spot, pin_id])
		for charm in puzzle.get("charms", []):
			if items.get(String(charm), {}).get("category", "") != "charm": errors.append(at + ": %s is not a Charm" % charm)
		if int(puzzle.get("frames", 0)) < 1: errors.append(at + ": frames must be 1 or more")
		var medals: Dictionary = puzzle.get("medals", {})
		var last := 0
		for name in MEDALS:
			if int(medals.get(name, 0)) <= last: errors.append(at + ": medal scores must rise bronze, silver, gold")
			last = int(medals.get(name, 0))
		var solution: Array = puzzle.get("solution", [])
		if solution.is_empty() or solution.size() > 2 * int(puzzle.get("frames", 0)) or solution.any(func(t): return not t is Dictionary or THROW_KEYS.any(func(k): return not t.has(k))):
			errors.append(at + ": a solution of Assist throws within its frames")
		if puzzle.get("family", "") == "last_man_standing" and pattern.size() != 1:
			errors.append(at + ": Last Man Standing leaves one pin")
		for line in puzzle.get("hint", []):
			if not line is String or line.is_empty() or line[0] != line[0].to_upper(): errors.append(at + ": hint lines start with a capital")
	return errors

## Today's best for a puzzle in the record at `path` (0 when none today). W19-13e's
## record held one puzzle in a "best" section: it reads as Spot 10's.
static func best_today(path: String, id: String = FIRST) -> int:
	var saved := ConfigFile.new()
	if saved.load(path) != OK: return 0
	var section := id if saved.has_section(id) else ("best" if id == FIRST else "")
	if section.is_empty() or saved.get_value(section, "date", "") != Time.get_date_string_from_system(): return 0
	return int(saved.get_value(section, "score", 0))

## Stores today's best for a puzzle (keeping the other puzzles' sections).
static func store_best(path: String, id: String, score: int) -> bool:
	var saved := ConfigFile.new()
	saved.load(path) # a missing or unreadable record starts empty
	if saved.has_section("best"):
		if id != FIRST and saved.get_value("best", "date", "") == Time.get_date_string_from_system():
			saved.set_value(FIRST, "date", saved.get_value("best", "date"))
			saved.set_value(FIRST, "score", saved.get_value("best", "score", 0))
		saved.erase_section("best")
	saved.set_value(id, "date", Time.get_date_string_from_system())
	saved.set_value(id, "score", score)
	return saved.save(path) == OK
