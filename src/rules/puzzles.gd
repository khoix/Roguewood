extends RefCounted
## W20-20 (owner, 2026-12-18): Puzzle Challenge's puzzles, read from
## content/puzzles/puzzles.json, their medals, and the record of today's best per
## puzzle (kept beside the saves, never inside them, as W19-13e's was).
##
## A puzzle: id ("puzzle.<family>.<name>"), family (last_man_standing or pattern),
## name, pattern (the spots that must be left standing, ascending), rack (spot -> pin
## id; the rest are Wood), charms, frames, medals {bronze, silver, gold}, solution
## (Assist throws the physics suite replays), held (of ten one-step nudges of its last
## throw, how many still leave the pattern), and an optional hint (short lines).
## Last Man Standing's medals are the score each needs (bronze solves).
##
## W20-23 (owner, 2026-12-19: "make it playable now"): Pattern Recognition. The player
## builds the rack from the puzzle's tray (every type unlimited; only pins unlocked in
## their Career), then has `frames` frames on a rack that is never reset to leave
## exactly the pattern standing. A pattern pin falling breaks the try; the try ends
## the moment exactly the pattern stands. Its rack is the recorded solution's (the
## solver's), its tier names the plan's difficulty, and its medals are the most
## frames a solve may use for each (bronze: all of them).
##
## Medals live in the Career (CareerProfile "puzzles": id -> {medal, best}), so they
## travel with Export Player Data; today's best does not.
const Contracts = preload("res://src/contracts/contracts.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const PATH := "res://content/puzzles/puzzles.json"
const FAMILIES := ["last_man_standing", "pattern"]
const MEDALS := ["bronze", "silver", "gold"] # lowest first
const FIRST := "puzzle.lms.10" # today's Leave One Standing, Last Man Standing's Spot 10
const HELD_BAR := 5 # W20-21: a shipped line survives at least 5 of 10 nudges
const THROW_KEYS := ["start_x", "angle_deg", "power", "spin"]
const TIERS := ["apprentice", "journeyman", "expert"] # W20-23: easiest first

static func is_pattern(puzzle: Dictionary) -> bool:
	return String(puzzle.get("family", "")) == "pattern"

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

## W20-23: a Pattern Recognition solve's medal, by the frames it used ("" past them all).
static func pattern_medal(puzzle: Dictionary, frames_used: int) -> String:
	for name in ["gold", "silver", "bronze"]:
		if frames_used >= 1 and frames_used <= int(puzzle.get("medals", {}).get(name, 0)): return name
	return ""

## W20-23: what the standing pins say about a pattern try: "solved" (exactly the
## pattern), "broken" (a pattern pin is down) or "" (keep going).
static func verdict(puzzle: Dictionary, standing: Array) -> String:
	var left := standing.map(func(s): return int(s))
	left.sort()
	var pattern: Array = puzzle.get("pattern", []).map(func(s): return int(s))
	if left == pattern: return "solved"
	return "broken" if pattern.any(func(s): return s not in left) else ""

## W20-23: the first pattern spot that is down (0 when none).
static func broken_spot(puzzle: Dictionary, standing: Array) -> int:
	var left := standing.map(func(s): return int(s))
	for spot in puzzle.get("pattern", []):
		if int(spot) not in left: return int(spot)
	return 0

## W20-23: the pins of a tray that are not unlocked (`gates` the Career's unlocked
## list). Any one locks the puzzle, a red herring too (owner Q7 and the plan).
static func locked_pins(puzzle: Dictionary, catalogue: Dictionary, gates: Array) -> Array:
	var out: Array = []
	for pin_id in puzzle.get("tray", []):
		for item in catalogue.get("items", []):
			if item.id == pin_id and not item.get("unlock", {}).get("prerequisites", []).all(func(g): return g in gates):
				out.append(pin_id)
	return out

## W20-24: the kit's ten pins for a rack the player built (spot -> pin id).
static func built_pins(built: Dictionary) -> Array:
	var out: Array = []
	for spot in range(1, 11):
		out.append(String(built.get(str(spot), built.get(spot, "pin.wood"))))
	return out

## Owner's play notes, 2026-12-21: a finished puzzle's Next. Last Man Standing goes
## to the next spot (10 back to 1); Pattern Recognition to the next open pattern in
## the menu's order (easiest first), wrapping. "" when there is no other to go to.
static func next_id(puzzle: Dictionary, catalogue: Dictionary, gates: Array, path: String = PATH) -> String:
	var family := String(puzzle.get("family", ""))
	var list: Array = load_all(path).filter(func(p): return p.family == family and locked_pins(p, catalogue, gates).is_empty())
	if family == "last_man_standing":
		list.sort_custom(func(a, b): return int(a.pattern[0]) < int(b.pattern[0]))
	var at := -1
	for i in list.size():
		if list[i].id == puzzle.get("id", ""): at = i
	if list.is_empty() or (list.size() == 1 and at == 0): return ""
	return String(list[(at + 1) % list.size()].id)

static func rank(medal_name: String) -> int:
	return MEDALS.find(medal_name)

## Every problem with the puzzles file, against the catalogue's ids.
## `pending`: the items of Leagues still to come (ContentSet.PENDING; a test may pass its own).
static func validate(data: Variant, catalogue: Dictionary, pending: Dictionary = ContentSet.PENDING) -> Array[String]:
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
		if is_pattern(puzzle):
			_validate_pattern(puzzle, items, at, errors, pending)
		else:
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

## W20-23: a pattern puzzle's tray (pins, no repeats, its rack's pins among them, and
## no League's pins still to come), its tier, its frame medals (gold <= silver <=
## bronze == frames) and no Charms (House Ball only, no cards, no Charms).
static func _validate_pattern(puzzle: Dictionary, items: Dictionary, at: String, errors: Array[String], pending_items: Dictionary) -> void:
	var tray: Array = puzzle.get("tray", [])
	if tray.is_empty() or tray.any(func(p): return items.get(String(p), {}).get("category", "") != "pin") or tray.size() != _unique(tray).size():
		errors.append(at + ": a tray of different pins")
	for spot in puzzle.get("rack", {}):
		if String(puzzle.rack[spot]) not in tray: errors.append(at + ": rack pin %s is not in the tray" % puzzle.rack[spot])
	for pending in pending_items.values():
		for pin_id in tray:
			if pin_id in pending: errors.append(at + ": %s belongs to a League still to come" % pin_id)
	if String(puzzle.get("tier", "")) not in TIERS: errors.append(at + ": tier must be one of " + ", ".join(TIERS))
	if not puzzle.get("charms", []).is_empty(): errors.append(at + ": Pattern Recognition plays without Charms")
	var medals: Dictionary = puzzle.get("medals", {})
	var gold := int(medals.get("gold", 0))
	var silver := int(medals.get("silver", 0))
	var bronze := int(medals.get("bronze", 0))
	if gold < 1 or gold > silver or silver > bronze or bronze != int(puzzle.get("frames", 0)):
		errors.append(at + ": frame medals must hold gold <= silver <= bronze == frames")

static func _unique(values: Array) -> Array:
	var out: Array = []
	for v in values:
		if v not in out: out.append(v)
	return out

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
