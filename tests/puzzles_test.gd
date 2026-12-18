extends RefCounted
## W20-20: Puzzle Challenge's data (content/puzzles/puzzles.json), its medals, today's
## best per puzzle and the Career's medal record. The physics suite replays every
## puzzle's recorded solution (physics_test._puzzles).
const Puzzles = preload("res://src/rules/puzzles.gd")
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const RECORD := "user://w20_20_puzzle_record.cfg"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("practice").catalogue
	var data = Contracts.read_json(Puzzles.PATH)
	for e in Puzzles.validate(data, catalogue): failures.append("W20-20: " + e)
	var all: Array = Puzzles.load_all()
	var spots: Array = all.filter(func(p): return p.family == "last_man_standing").map(func(p): return int(p.pattern[0]))
	spots.sort()
	if spots != range(1, 11): failures.append("W20-20: Last Man Standing has a puzzle for every spot (%s)" % str(spots))
	for puzzle in all:
		if puzzle.family == "last_man_standing" and (puzzle.id != "puzzle.lms.%d" % int(puzzle.pattern[0]) or puzzle.name != "Spot %d" % int(puzzle.pattern[0])
				or Puzzles.pins(puzzle)[int(puzzle.pattern[0]) - 1] != "pin.anchor" or Puzzles.pins(puzzle).count("pin.wood") != 9
				or puzzle.charms != ["charm.lone_survivor"] or int(puzzle.frames) != 1):
			failures.append("W20-20: %s is Wood with the Anchor in its spot, Lone Survivor and one frame" % puzzle.id)
	# Today's puzzle, unchanged: Spot 10, goal 1,000, its hint, medals 1,000/1,200/1,500.
	var first := Puzzles.find(Puzzles.FIRST)
	if Puzzles.goal(first) != 1000 or first.get("hint", []).size() != 2 or Puzzles.pins(first)[9] != "pin.anchor":
		failures.append("W20-20: Spot 10 is today's puzzle (goal 1000, its hint, the Anchor at 10)")
	var expected := {999: "", 1000: "bronze", 1080: "bronze", 1200: "silver", 1499: "silver", 1500: "gold", 1800: "gold"}
	for score in expected:
		if Puzzles.medal(first, score) != expected[score]: failures.append("W20-20: %d earns %s" % [score, expected[score]])
	# Validation catches a bad puzzle.
	var bad: Dictionary = data.duplicate(true)
	bad.puzzles[0].pattern = [3, 1]
	bad.puzzles[0].rack = {"11": "pin.anchor"}
	bad.puzzles[0].medals = {"bronze": 10, "silver": 5, "gold": 20}
	bad.puzzles[0].solution = []
	bad.puzzles[1].id = bad.puzzles[0].id
	bad.puzzles[2].charms = ["pin.wood"]
	bad.puzzles[3].hint = ["lowercase"]
	var problems := Puzzles.validate(bad, catalogue)
	for needle in ["ascending", "not a pin in a spot", "medal scores", "a solution", "repeated", "not a Charm", "capital"]:
		if not problems.any(func(p): return needle in p): failures.append("W20-20: validation reports '%s' (%s)" % [needle, str(problems)])
	# Today's best per puzzle; W19-13e's single "best" section reads as Spot 10's.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORD))
	var old := ConfigFile.new()
	old.set_value("best", "date", Time.get_date_string_from_system())
	old.set_value("best", "score", 1200)
	old.save(RECORD)
	if Puzzles.best_today(RECORD) != 1200 or Puzzles.best_today(RECORD, "puzzle.lms.4") != 0:
		failures.append("W20-20: the old record is Spot 10's best today, and no other puzzle's")
	Puzzles.store_best(RECORD, "puzzle.lms.4", 1080)
	if Puzzles.best_today(RECORD) != 1200 or Puzzles.best_today(RECORD, "puzzle.lms.4") != 1080:
		failures.append("W20-20: storing one puzzle's best keeps the others (and moves the old record to Spot 10)")
	var yesterday := ConfigFile.new()
	yesterday.set_value("puzzle.lms.10", "date", "2000-01-01")
	yesterday.set_value("puzzle.lms.10", "score", 1500)
	yesterday.save(RECORD)
	if Puzzles.best_today(RECORD) != 0: failures.append("W20-20: an old day's best is not today's")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORD))
	# Medals in the Career: optional within schema 2, kept by normalized(), best kept.
	var career := CareerProfile.fresh()
	career.erase("puzzles")
	if not CareerProfile.validate(career).is_empty() or not CareerProfile.normalized(career).has("puzzles"):
		failures.append("W20-20: a Career without puzzles is valid and gains an empty record")
	career = CareerProfile.fresh()
	var steps := [["silver", 1200, true], ["bronze", 1080, false], ["bronze", 1300, true], ["gold", 1500, true], ["", 2000, false]]
	for step in steps:
		if CareerProfile.record_puzzle(career, "puzzle.lms.10", step[0], step[1]) != step[2]:
			failures.append("W20-20: recording %s %d returns %s" % [step[0], step[1], str(step[2])])
	if career.puzzles != {"puzzle.lms.10": {"medal": "gold", "best": 1500}}:
		failures.append("W20-20: the Career keeps the best medal and the best score (%s)" % str(career.puzzles))
	if CareerProfile.normalized(career).puzzles != career.puzzles:
		failures.append("W20-20: normalized() keeps the medals")
	return failures
