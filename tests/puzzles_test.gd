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
	failures.append_array(_patterns(data, catalogue))
	# Owner's play notes, 2026-12-21: a finished puzzle's Next. The next spot (10 back
	# to 1); the next open pattern, in the menu's order, skipping locked ones.
	var nexts := {
		"puzzle.lms.4": Puzzles.next_id(Puzzles.find("puzzle.lms.4"), catalogue, []),
		"puzzle.lms.10": Puzzles.next_id(first, catalogue, []),
		"puzzle.pattern.diamond": Puzzles.next_id(Puzzles.find("puzzle.pattern.diamond"), catalogue, []),
	}
	if nexts != {"puzzle.lms.4": "puzzle.lms.5", "puzzle.lms.10": "puzzle.lms.1", "puzzle.pattern.diamond": "puzzle.pattern.center_line"}:
		failures.append("Play notes: Next goes to the next spot or pattern (%s)" % str(nexts))
	var open_patterns: Array = all.filter(func(p): return p.family == "pattern" and Puzzles.locked_pins(p, catalogue, []).is_empty())
	var last_open: Dictionary = open_patterns[-1]
	if open_patterns.size() == all.filter(func(p): return p.family == "pattern").size() or Puzzles.next_id(last_open, catalogue, []) != open_patterns[0].id:
		failures.append("Play notes: Next from the last open pattern wraps to the first, past the locked ones (%s)" % last_open.id)
	return failures

## W20-23..25 (owner, 2026-12-19: "make it playable now"): Pattern Recognition's
## twenty, their trays, frame medals, judging and locks; a practice match ends early.
static func _patterns(data: Dictionary, catalogue: Dictionary) -> Array[String]:
	var failures: Array[String] = []
	var patterns: Array = Puzzles.load_all().filter(func(p): return Puzzles.is_pattern(p))
	if patterns.size() != 20: failures.append("W20-25: twenty patterns (%d)" % patterns.size())
	var tiers := {"apprentice": 4, "journeyman": 3, "expert": 2}
	var last_tier := 0
	for puzzle in patterns:
		var tier := Puzzles.TIERS.find(String(puzzle.tier))
		if tier < last_tier: failures.append("W20-25: %s is out of tier order (easiest first)" % puzzle.id)
		last_tier = tier
		if int(puzzle.frames) != tiers.get(String(puzzle.tier), 0): failures.append("W20-25: %s has its tier's frames" % puzzle.id)
		if int(puzzle.held) < Puzzles.HELD_BAR: failures.append("W20-25: %s's line holds at least %d of 10 nudges" % [puzzle.id, Puzzles.HELD_BAR])
		var needs_phantom: bool = puzzle.rack.values().has("pin.phantom")
		if needs_phantom != puzzle.tray.has("pin.phantom"): failures.append("W20-25: %s offers the Phantom only when its line needs it (a locked red herring would lock it)" % puzzle.id)
		if String(puzzle.tier) == "apprentice" and puzzle.tray != ["pin.wood"]: failures.append("W20-25: %s (apprentice) offers only the types it needs" % puzzle.id)
		if String(puzzle.tier) == "expert" and (puzzle.tray.size() < 4 or puzzle.tray.size() > 6): failures.append("W20-25: %s (expert) offers four to six types" % puzzle.id)
	var phantoms: Array = patterns.filter(func(p): return p.tray.has("pin.phantom")).map(func(p): return p.name)
	phantoms.sort()
	if phantoms != ["Arrowhead", "Big Four", "Left Diamond", "Right Diamond"]: failures.append("W20-25: the four Phantom patterns (%s)" % str(phantoms))
	# Locks: a fresh Career has no Phantom; the Wisp's gate opens them.
	var diamond := Puzzles.find("puzzle.pattern.left_diamond")
	if Puzzles.locked_pins(diamond, catalogue, []) != ["pin.phantom"] or not Puzzles.locked_pins(diamond, catalogue, ["gate.wisp_cleared"]).is_empty():
		failures.append("W20-24: the Phantom locks Left Diamond until the Wisp is beaten")
	if not Puzzles.locked_pins(Puzzles.find("puzzle.pattern.picket_fence"), catalogue, []).is_empty(): failures.append("W20-24: Picket Fence is open from the start")
	# Judging every roll: exactly the pattern solves, a pattern pin down breaks, else on.
	var cases := [[[1, 2, 3, 5, 7], ""], [[5, 3, 2, 1], "solved"], [[1, 2, 3], "broken"], [[], "broken"], [range(1, 11), ""]]
	var kite := Puzzles.find("puzzle.pattern.diamond")
	for c in cases:
		if Puzzles.verdict(kite, c[0]) != c[1]: failures.append("W20-23: Diamond with %s standing is '%s' (%s)" % [str(c[0]), c[1], Puzzles.verdict(kite, c[0])])
	if Puzzles.broken_spot(kite, [1, 2, 3, 7]) != 5: failures.append("W20-23: Diamond broken at spot 5")
	# Frame medals: 4 frames gold in 2, silver 3, bronze 4; 2 frames gold in 1, bronze 2.
	var four: Dictionary = patterns.filter(func(p): return int(p.frames) == 4)[0]
	var two: Dictionary = patterns.filter(func(p): return int(p.frames) == 2)[0]
	var want := [[four, 1, "gold"], [four, 2, "gold"], [four, 3, "silver"], [four, 4, "bronze"], [four, 5, ""], [two, 1, "gold"], [two, 2, "bronze"], [two, 0, ""]]
	for w in want:
		if Puzzles.pattern_medal(w[0], w[1]) != w[2]: failures.append("W20-23: %s solved in %d frames earns '%s'" % [w[0].id, w[1], w[2]])
	if Puzzles.built_pins({"1": "pin.oak", "10": "pin.tin"}) != ["pin.oak", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.tin"]:
		failures.append("W20-24: a built rack becomes the kit's ten pins")
	# Validation of a pattern puzzle.
	var bad: Dictionary = data.duplicate(true)
	var at: int = bad.puzzles.find(bad.puzzles.filter(func(p): return p.family == "pattern")[0])
	bad.puzzles[at].tray = ["pin.wood", "pin.wood", "charm.lone_survivor"]
	bad.puzzles[at].rack = {"1": "pin.phantom"}
	bad.puzzles[at].tier = "legend"
	bad.puzzles[at].charms = ["charm.lone_survivor"]
	bad.puzzles[at].medals = {"bronze": 3, "silver": 2, "gold": 3}
	bad.puzzles[at + 1].tray = ["pin.wood", "pin.boiler"]
	# W20-12: Foundry is live and no League waits, so a League still to come is passed in.
	var problems := Puzzles.validate(bad, catalogue, {"league.next": ["pin.boiler"]})
	if Puzzles.validate(bad, catalogue).any(func(p): return "still to come" in p): failures.append("W20-12: the Boiler Pin is live with Foundry")
	for needle in ["a tray of different pins", "not in the tray", "tier must", "without Charms", "frame medals", "still to come"]:
		if not problems.any(func(p): return needle in p): failures.append("W20-23: validation reports '%s' (%s)" % [needle, str(problems)])
	# A practice match ends early (a try solved or broken); a League's cannot.
	var League = load("res://src/rules/league_run.gd")
	var spec: Dictionary = ContentSet.load_set("practice").divisions[0].duplicate(true)
	spec.frames_per_match = 3
	var practice = League.create([spec], true)
	practice.record_frame(40)
	if not practice.end_match().is_empty() or not practice.match_over() or not practice.next_match().is_empty() or practice.match_over() or practice.match_score != 0:
		failures.append("W20-23: a practice match ends early and the next starts")
	var league = League.create([spec], false)
	if league.end_match().is_empty(): failures.append("W20-23: a League match cannot end early")
	return failures
