extends RefCounted
## The Career record kept apart from attempt saves (E10; E15 schema 2, design §16,
## ADR 010). It holds horizontal progress only: unlock gates, first clears,
## championships, mastery objectives, records and the collection. Nothing here
## raises a score, a payout or starting money.
##
## Schema 2 (schema 1 migrates by adding the new keys):
##   first_clears   rival id -> {attempt, career_attempt}
##   unlocked       gate ids in the order they were banked (an attempt copies them)
##   awards         gate id -> {source, career_attempt}: why each gate is held
##   intros_seen    rival id -> true
##   attempts       attempts begun in this Career; each attempt's career_attempt
##                  (its uid) is the count when it began, so uids never repeat
##   championships  league id -> {wins, first_attempt, last_attempt}
##   mastery        objective id -> {career_attempt}: completed objectives
##   totals         metric -> count over normal attempts (cumulative objectives)
##   tally          the attempt being counted: {uid, frame, practice, counts, materials}
##   records        league id -> {attempts, practice_attempts, best_division,
##                  best_total, best_frame, practice_best_frame, wins, deep_runs}
##                  (KIT-1: deep_runs counts normal attempts that played a frame in
##                  Division DEEP_DIVISION or later; absent in older records)
##   items          item id -> {first_attempt, attempts, league_wins, last_attempt,
##                  last_win}: discovered items and their history
##   tracked        up to three objective ids the player follows (E16; optional,
##                  added by normalized(); empty means the first three open goals)
##   puzzles        puzzle id -> {medal, best}: Puzzle Challenge's best medal and
##                  best score (W20-20; optional within schema 2, like tracked)
##   club           the player's Clubhouse: {case_installed}: the won trophy case is put
##                  up (CASE-INSTALL; optional within schema 2, like tracked)
##
## Every award is banked the moment it is earned, before the attempt snapshot
## records the step that earned it, and every update is idempotent: a gate is held
## once; a frame counts once (tally.frame marks the last frame counted for that
## uid); a championship or an item's attempt counts once per uid. A reload after a
## crash between the two writes therefore neither repeats nor loses a reward.
## Practice attempts record discoveries and practice records but never gameplay
## unlocks, mastery progress or championships.
const SCHEMA_VERSION := 2
const MODDED_PINS := 5 # E18-C28: Full Kit's rack (owner, 2026-11-30)
const COUNTED := ["strikes", "spares", "curved_strikes", "controlled_curves", "rescues", "modded_strikes", "rust_strikes",
	"head_first", "one_and_done_strikes", "crown_strikes", "retriggers", "silence_strikes", "fading_spares", # E18-C39
	"heavy_strikes", "blast_pins", "pressure_frames", # W20-10 (E18-C47)
	"honeyed_pins", "regrown_pins"] # W21-13 (E18-C54)
const DEEP_DIVISION := 4 # KIT-1 (owner, 2026-12-08): a run "of D4 or more"
const CROWN_JEWELS := ["pin.ruby", "pin.gold", "pin.throne"] # E18-C33: Crown Jewels' rack (owner, 2026-12-07)

static func fresh() -> Dictionary:
	return {"first_clears": {}, "unlocked": [], "awards": {}, "intros_seen": {}, "attempts": 0, "championships": {},
		"mastery": {}, "totals": {}, "tally": {}, "records": {}, "items": {}, "tracked": [], "tutorial": {}, "puzzles": {}, "endless": {}, "club": {}}

## Fills missing keys (and drops unknown ones) so older in-memory records fit.
static func normalized(data: Dictionary) -> Dictionary:
	var out := fresh()
	for key in out:
		if data.has(key) and (typeof(data[key]) == typeof(out[key]) or (key == "attempts" and data[key] is float)):
			out[key] = data[key].duplicate(true) if data[key] is Dictionary or data[key] is Array else int(data[key])
	return out

## Career v1 -> v2: the new records start empty; each held gate is attributed to a
## first clear (v1 could only bank boss gates).
static func migrate_v1(payload: Dictionary) -> Dictionary:
	var out := normalized(payload)
	for gate in out.unlocked:
		out.awards[gate] = {"source": "boss (from a v1 Career)", "career_attempt": 0}
	return out

static func validate(data: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not data is Dictionary:
		errors.append("not a record")
		return errors
	for key in fresh():
		if not data.has(key) and key not in ["tracked", "tutorial", "puzzles", "endless", "club"]: # all arrived within schema 2 (E16, UI-13, W20-20, CASE-INSTALL)
			errors.append("missing " + key)
	return errors

## Gates and items the Career names that the current graph no longer declares:
## kept (a later version may bring them back), but reported.
static func unknown_ids(career: Dictionary, graph: Dictionary) -> Array:
	var out: Array = []
	for gate in career.unlocked:
		if not graph.get("gates", {}).has(gate):
			out.append(gate)
	return out

## W20-20: a solved puzzle. Keeps the best medal and the best score (each may come
## from a different try); returns true when either improved. Practice never matters
## here: puzzles are played on Practice's lane but their medals are the Career's.
static func record_puzzle(career: Dictionary, puzzle_id: String, medal: String, score: int) -> bool:
	if medal not in ["bronze", "silver", "gold"]:
		return false
	if not career.has("puzzles"):
		career.puzzles = {}
	var entry: Dictionary = career.puzzles.get(puzzle_id, {"medal": "", "best": 0})
	var order := ["", "bronze", "silver", "gold"]
	var better_medal: bool = order.find(medal) > order.find(String(entry.get("medal", "")))
	var better_score: bool = score > int(entry.get("best", 0))
	if not better_medal and not better_score:
		return false
	career.puzzles[puzzle_id] = {"medal": medal if better_medal else String(entry.medal), "best": maxi(score, int(entry.get("best", 0)))}
	return true

## CASE-INSTALL: the player put the won trophy case up. It is asked for once.
static func case_installed(career: Dictionary) -> bool:
	return bool(career.get("club", {}).get("case_installed", false))

static func install_case(career: Dictionary) -> void:
	career.get_or_add("club", {})["case_installed"] = true

## Begins an attempt: returns its uid. Counting starts with its first banked frame.
static func begin_attempt(career: Dictionary) -> int:
	career.attempts = int(career.attempts) + 1
	career.tally = {"uid": career.attempts, "frame": 0, "practice": false, "counts": {}, "materials": []}
	return int(career.attempts)

static func _award(career: Dictionary, gate: String, source: String, uid: int) -> bool:
	if gate in career.unlocked:
		return false
	career.unlocked.append(gate)
	career.awards[gate] = {"source": source, "career_attempt": uid}
	return true

## Banks a rival's first clear; returns true only the first time. Practice never banks.
static func record_first_clear(career: Dictionary, rival: Dictionary, attempt: int, uid: int = 0, practice: bool = false) -> bool:
	if practice or career.first_clears.has(rival.id):
		return false
	career.first_clears[rival.id] = {"attempt": attempt, "career_attempt": uid}
	for gate in rival.first_clear.unlocks:
		_award(career, gate, "boss:" + rival.id, uid)
	return true

## A League won. The first win awards its championship gates; later wins add to
## the record only. Items owned in the winning build count a League win. Idempotent
## per uid. Returns {counted, first, gates (newly held)}.
static func record_championship(career: Dictionary, league: Dictionary, uid: int, owned: Array, practice: bool = false) -> Dictionary:
	var out := {"counted": false, "first": false, "gates": []}
	if practice:
		return out
	var entry: Dictionary = career.championships.get(league.id, {"wins": 0, "first_attempt": uid, "last_attempt": 0})
	if int(entry.last_attempt) == uid:
		return out
	out.counted = true
	out.first = int(entry.wins) == 0
	entry.wins = int(entry.wins) + 1
	entry.last_attempt = uid
	career.championships[league.id] = entry
	if out.first:
		for gate in league.championship.gates:
			if _award(career, gate, "championship:" + league.id, uid):
				out.gates.append(gate)
	_record(career, league.id).wins = int(entry.wins)
	for id in owned:
		var item: Dictionary = career.items.get(id, {})
		if not item.is_empty() and int(item.get("last_win", 0)) != uid:
			item.league_wins = int(item.league_wins) + 1
			item.last_win = uid
	return out

## Discovered items: each owned item notes this attempt once. Practice discovers too.
static func record_items(career: Dictionary, ids: Array, uid: int) -> bool:
	var changed := false
	for id in ids:
		var item: Dictionary = career.items.get(id, {})
		if item.is_empty():
			item = {"first_attempt": uid, "attempts": 0, "league_wins": 0, "last_attempt": 0, "last_win": 0}
			career.items[id] = item
			changed = true
		if int(item.last_attempt) != uid:
			item.attempts = int(item.attempts) + 1
			item.last_attempt = uid
			changed = true
	return changed

static func _record(career: Dictionary, league_id: String) -> Dictionary:
	if not career.records.has(league_id):
		career.records[league_id] = {"attempts": 0, "practice_attempts": 0, "best_division": 0, "best_total": 0, "best_frame": 0,
			"practice_best_frame": 0, "wins": 0, "deep_runs": 0}
	return career.records[league_id]

## A frame banked in attempt uid. stats: frame_stats() of the frame. context:
## {league, practice, division, total, frame_score}. Counts once per frame number;
## completes objectives whose progress reaches the threshold (normal attempts only).
## Returns {counted, completed: [objectives], gates: [newly held]}.
static func bank_frame(career: Dictionary, uid: int, frame_number: int, stats: Dictionary, context: Dictionary, objectives: Array) -> Dictionary:
	var out := {"counted": false, "completed": [], "gates": []}
	var practice: bool = context.get("practice", false)
	if career.tally.is_empty() or int(career.tally.uid) != uid:
		# A resumed attempt that is not the latest begun: count it from here.
		career.tally = {"uid": uid, "frame": 0, "practice": practice, "counts": {}, "materials": []}
	var tally: Dictionary = career.tally
	if frame_number <= int(tally.frame):
		return out
	out.counted = true
	var record := _record(career, context.get("league", ""))
	if int(tally.frame) == 0 or bool(tally.practice) != practice:
		# The attempt's first counted frame (or practice switched before throwing).
		record["practice_attempts" if practice else "attempts"] = int(record["practice_attempts" if practice else "attempts"]) + 1
	tally.frame = frame_number
	tally.practice = practice
	if practice:
		record.practice_best_frame = maxi(int(record.practice_best_frame), int(context.get("frame_score", 0)))
		return out
	record.best_frame = maxi(int(record.best_frame), int(context.get("frame_score", 0)))
	record.best_total = maxi(int(record.best_total), int(context.get("total", 0)))
	record.best_division = maxi(int(record.best_division), int(context.get("division", 0)))
	if int(context.get("division", 0)) >= DEEP_DIVISION and not bool(tally.get("deep", false)):
		tally["deep"] = true # once per attempt
		record["deep_runs"] = int(record.get("deep_runs", 0)) + 1
	for metric in COUNTED:
		var n := int(stats.get(metric, 0))
		tally.counts[metric] = int(tally.counts.get(metric, 0)) + n
		career.totals[metric] = int(career.totals.get(metric, 0)) + n
	for id in stats.get("materials", []):
		if id not in tally.materials:
			tally.materials.append(id)
	# E18-C19: the halves of a Two-Tone lane struck from this attempt (older tallies have none).
	for half in stats.get("halves", []):
		if half not in tally.get("halves", []):
			tally["halves"] = tally.get("halves", []) + [half]
	# E18-C54: the seasons struck in this attempt.
	for season in stats.get("seasons", []):
		if season not in tally.get("seasons", []):
			tally["seasons"] = tally.get("seasons", []) + [season]
	_check_mastery(career, uid, objectives, out)
	return out

## Earlier Careers already counted Fading spares, even while Last Light required
## five in a single run. Check cumulative goals on load, before the next shop
## pool is frozen. As with v1 awards, uid 0 keeps old credit out of a resumed run.
static func credit_prior_totals(career: Dictionary, objectives: Array) -> bool:
	var out := {"completed": [], "gates": []}
	_check_mastery(career, 0, objectives.filter(func(o): return o.scope == "career"), out)
	return not out.completed.is_empty()

static func _check_mastery(career: Dictionary, uid: int, objectives: Array, out: Dictionary) -> void:
	for objective in objectives:
		if career.mastery.has(objective.id) or not objective.prerequisites.all(func(g): return g in career.unlocked):
			continue
		if progress(career, objective, uid) >= int(objective.threshold):
			career.mastery[objective.id] = {"career_attempt": uid}
			out.completed.append(objective)
			for gate in objective.gates:
				if _award(career, gate, "mastery:" + objective.id, uid):
					out.gates.append(gate)

## An objective's progress: Career totals, or this attempt's tally (0 for another uid).
static func progress(career: Dictionary, objective: Dictionary, uid: int) -> int:
	if career.mastery.has(objective.id):
		return int(objective.threshold)
	if objective.scope == "career":
		return int(career.totals.get(objective.metric, 0))
	if career.tally.is_empty() or int(career.tally.uid) != uid:
		return 0
	if objective.metric == "pin_materials":
		return career.tally.materials.size()
	if objective.metric == "two_tone_halves":
		return career.tally.get("halves", []).size()
	if objective.metric == "season_strikes":
		return career.tally.get("seasons", []).size()
	return int(career.tally.counts.get(objective.metric, 0))

## What one scored frame contributes: {strikes, spares, curved_strikes (a strike
## whose first roll was curved), controlled_curves (such a strike released sweet or
## perfect, E18-C18), materials (distinct pin items knocked down), and E18-C19's
## rescues (a spare or strike with a roll that rebounded off the gutter edge) and
## halves (a strike on Two-Tone: "left" or "right", the first roll's side at 34 ft)}, and
## E18-C28's modded_strikes (a strike with five or more modified pins on the rack) and
## rust_strikes (a strike while Rust is in force); E18-C33's head_first (a frame whose
## first pin down was the head pin), one_and_done_strikes (a strike while One and Done
## is in force) and crown_strikes (a strike with a Ruby, a Gold and a Throne Pin all on
## the rack); E18-C39's retriggers (the frame's repeats that happened: Silence's
## stopped ones do not count), silence_strikes (a strike while Silence is in force) and
## fading_spares (a spare while Fading is in force); W20-10's heavy_strikes (a strike whose
## first roll's ball was heavier than standard: its own, its modification's and a tactical
## card's mass, as the roll's log reports it), blast_pins (the pins blasts knocked down,
## directly or through the pins they moved, as FrameBuilder counts them) and
## pressure_frames (a frame that banked at least half the match target while Pressure
## Gauge was in force); W21-13's honeyed_pins and regrown_pins (the honeyed pins the frame
## knocked down and the regrown pins it knocked down again, as the result counts them) and
## seasons (the frame's season, for a strike).
## `lane`: the match's lane condition. `rack`: {modified (pins carrying a modification
## on the run's rack), rust (Rust in force), first_fallen (the frame's first pin down,
## 0 for none), single_roll (One and Done in force), retriggers (the resolved frame's),
## silence and fading (each rule in force, after any tactic), and W20-10's pressure
## (Pressure Gauge in force, after any tactic), banked (what the frame banked) and target
## (the match target), and W21-13's honeyed, regrown (the result's counts) and season}.
static func frame_stats(category: String, reports: Array, pins: Dictionary, curved: Callable, lane: String = "", rack: Dictionary = {}) -> Dictionary:
	var materials: Array = []
	for report in reports:
		for position in report.roll_result.fallen_positions:
			var id: String = pins.get(int(position), pins.get(str(int(position)), ""))
			if not id.is_empty() and id not in materials:
				materials.append(id)
	var strike := category == "strike"
	var curved_strike: bool = strike and not reports.is_empty() and curved.call(float(reports[0].launch.spin))
	var controlled: bool = curved_strike and String(reports[0].roll_result.get("accuracy", "")) in ["sweet", "perfect"]
	var rescued: bool = category in ["strike", "spare"] and reports.any(func(r): return bool(r.get("knockdown_log", {}).get("rebounded", false)))
	var halves: Array = []
	if strike and lane == "lane_condition.two_tone" and not reports.is_empty():
		halves.append("left" if bool(reports[0].get("knockdown_log", {}).get("left_side", false)) else "right")
	return {"strikes": 1 if strike else 0, "spares": 1 if category == "spare" else 0,
		"curved_strikes": 1 if curved_strike else 0, "controlled_curves": 1 if controlled else 0, "materials": materials,
		"rescues": 1 if rescued else 0, "halves": halves,
		"modded_strikes": 1 if strike and int(rack.get("modified", 0)) >= MODDED_PINS else 0, "rust_strikes": 1 if strike and bool(rack.get("rust", false)) else 0,
		"head_first": 1 if int(rack.get("first_fallen", 0)) == 1 else 0, "one_and_done_strikes": 1 if strike and bool(rack.get("single_roll", false)) else 0,
		"crown_strikes": 1 if strike and CROWN_JEWELS.all(func(id): return pins.values().has(id)) else 0,
		"retriggers": maxi(int(rack.get("retriggers", 0)), 0), "silence_strikes": 1 if strike and bool(rack.get("silence", false)) else 0,
		"fading_spares": 1 if category == "spare" and bool(rack.get("fading", false)) else 0,
		"heavy_strikes": 1 if strike and not reports.is_empty() and float(reports[0].get("knockdown_log", {}).get("mass", 1.0)) > 1.0 + 1e-6 else 0,
		"blast_pins": _blast_pins(reports),
		"pressure_frames": 1 if bool(rack.get("pressure", false)) and int(rack.get("target", 0)) > 0 and int(rack.get("banked", 0)) * 2 >= int(rack.target) else 0,
		"honeyed_pins": maxi(int(rack.get("honeyed", 0)), 0), "regrown_pins": maxi(int(rack.get("regrown", 0)), 0),
		"seasons": [String(rack.season)] if strike and not String(rack.get("season", "")).is_empty() else []}

## W20-10: the pins blasts knocked down in a frame (FrameBuilder.blasted's count: a fallen
## pin whose knockdown names a blast, directly or through the pins it moved).
static func _blast_pins(reports: Array) -> int:
	var n := 0
	for report in reports:
		var fallen: Array = report.get("roll_result", {}).get("fallen_positions", []).map(func(p): return int(p))
		n += report.get("knockdown_log", {}).get("knockdowns", []).filter(func(e): return int(e.position) in fallen and int(e.get("blast", 0)) > 0).size()
	return n

## Locked, Available, Discovered or Mastered (owned in a League win), per §16.
static func collection_state(career: Dictionary, item: Dictionary) -> String:
	if item.unlock.kind != "initial" and not item.unlock.prerequisites.all(func(g): return g in career.unlocked):
		return "locked"
	var history: Dictionary = career.items.get(item.id, {})
	if history.is_empty():
		return "available"
	return "mastered" if int(history.league_wins) > 0 else "discovered"

## Gates banked during attempt uid, in order.
static func gates_from(career: Dictionary, uid: int) -> Array:
	return career.unlocked.filter(func(g): return int(career.awards.get(g, {}).get("career_attempt", -1)) == uid)

const TRACK_LIMIT := 3

## Up to three goals not yet complete, with progress, for results and the menu:
## the tracked ones first (E16), then the first open ones.
static func goals(career: Dictionary, objectives: Array, uid: int, limit: int = TRACK_LIMIT) -> Array:
	var out: Array = []
	var ordered: Array = objectives.filter(func(o): return o.id in career.get("tracked", []) and not career.mastery.has(o.id))
	if ordered.is_empty():
		ordered = objectives
	for objective in ordered:
		if career.mastery.has(objective.id) or not objective.prerequisites.all(func(g): return g in career.unlocked):
			continue
		out.append({"id": objective.id, "name": objective.name, "text": objective.text, "progress": progress(career, objective, uid), "threshold": int(objective.threshold)})
		if out.size() == limit:
			break
	return out

## The followed goals not yet complete, with progress; empty when none is followed.
static func followed(career: Dictionary, objectives: Array, uid: int) -> Array:
	return goals(career, objectives, uid).filter(func(g): return g.id in career.get("tracked", []))

## Whether a followed goal still open counts this metric.
static func follows(career: Dictionary, objectives: Array, metric: String) -> bool:
	return objectives.any(func(o): return o.metric == metric and o.id in career.get("tracked", []) and not career.get("mastery", {}).has(o.id))

## One line for the menu.
static func summary(career: Dictionary, objectives: Array) -> String:
	var s := stats(career, objectives)
	return "Career: %d Rival%s Cleared · %d Championship%s · %d/%d Mastery Goals · %d Run%s" % [s.rivals,
		"" if s.rivals == 1 else "s", s.titles, "" if s.titles == 1 else "s", s.mastered, s.goals,
		s.attempts, "" if s.attempts == 1 else "s"]

## The summary's numbers, for the League Board's tiles: {rivals, titles, mastered, goals, attempts}.
static func stats(career: Dictionary, objectives: Array) -> Dictionary:
	var titles := 0
	for entry in career.championships.values():
		titles += int(entry.wins)
	return {"rivals": career.first_clears.size(), "titles": titles, "mastered": career.mastery.size(),
		"goals": objectives.size(), "attempts": int(career.attempts)}

## Tracks or untracks an objective (E16): at most TRACK_LIMIT, open goals only.
## Returns "" or why it was refused.
static func toggle_tracked(career: Dictionary, objective_id: String, objectives: Array) -> String:
	if not career.has("tracked"):
		career.tracked = []
	if objective_id in career.tracked:
		career.tracked.erase(objective_id)
		return ""
	if objectives.filter(func(o): return o.id == objective_id).is_empty():
		return "unknown goal"
	if career.mastery.has(objective_id):
		return "already complete"
	career.tracked = career.tracked.filter(func(id): return not career.mastery.has(id))
	if career.tracked.size() >= TRACK_LIMIT:
		return "You can follow %d goals at once. Stop following one first." % TRACK_LIMIT
	career.tracked.append(objective_id)
	return ""
