extends RefCounted
## KIT-1 (W18-7): kits carry across Leagues. The Career counts a League's deep runs
## (Division 4 or later, once per attempt, normal attempts only); a starter kit carries
## after ten of them or its League's title, a title kit once its gate is held; the
## picker lists a League's own kits first, then the other live Leagues' kits that carry,
## and hides those that do not; a kit is found by id in any live League.
const Career = preload("res://src/persistence/career_profile.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const KitCarry = preload("res://src/career/kit_carry.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	_deep_runs(failures)
	_carries(failures)
	_picker(failures)
	_find(failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)

static func _frame(career: Dictionary, uid: int, frame: int, division: int, practice: bool = false) -> void:
	Career.bank_frame(career, uid, frame, {}, {"league": "league.neon", "practice": practice, "division": division, "total": 100, "frame_score": 10}, [])

static func _deep_runs(failures: Array[String]) -> void:
	var career := Career.fresh()
	_frame(career, 1, 1, 3)
	_expect(int(career.records["league.neon"].deep_runs) == 0, "a run in Division 3 is not deep", failures)
	_frame(career, 1, 2, 4)
	_frame(career, 1, 3, 4)
	_frame(career, 1, 4, 5)
	_expect(int(career.records["league.neon"].deep_runs) == 1, "a run counts once when it reaches Division 4, however many frames it plays there", failures)
	_frame(career, 2, 1, 4, true)
	_expect(int(career.records["league.neon"].deep_runs) == 1, "a practice run is never deep", failures)
	_frame(career, 3, 1, 6)
	_expect(int(career.records["league.neon"].deep_runs) == 2, "the next run that reaches Division 4 counts again", failures)
	_expect(Career.DEEP_DIVISION == 4 and KitCarry.DEEP_RUNS == 10, "the owner's thresholds: ten runs of Division 4 or more", failures)
	var old := Career.fresh()
	old.records["league.neon"] = {"attempts": 3, "practice_attempts": 0, "best_division": 5, "best_total": 0, "best_frame": 0, "practice_best_frame": 0, "wins": 0}
	_frame(old, 4, 1, 4)
	_expect(int(old.records["league.neon"].deep_runs) == 1, "an older record without deep_runs starts counting from zero", failures)

static func _carries(failures: Array[String]) -> void:
	var neon := {"id": "kit.neon", "unlock": "initial"}
	var afterglow := {"id": "kit.afterglow", "unlock": "gate.neon_champion"}
	var career := Career.fresh()
	_expect(not KitCarry.carries(neon, "league.neon", career) and not KitCarry.carries(afterglow, "league.neon", career), "a fresh Career carries no kit", failures)
	career.records["league.neon"] = {"deep_runs": 9}
	_expect(not KitCarry.carries(neon, "league.neon", career), "nine deep runs are not enough", failures)
	career.records["league.neon"].deep_runs = 10
	_expect(KitCarry.carries(neon, "league.neon", career), "ten deep runs carry the starter kit", failures)
	_expect(not KitCarry.carries(afterglow, "league.neon", career), "deep runs do not carry a title kit", failures)
	_expect(not KitCarry.carries(neon, "league.salvage", career), "deep runs count in the kit's own League only", failures)
	var champion := Career.fresh()
	champion.championships["league.neon"] = {"wins": 1}
	champion.unlocked.append("gate.neon_champion")
	_expect(KitCarry.carries(neon, "league.neon", champion) and KitCarry.carries(afterglow, "league.neon", champion), "the League's title carries both its kits", failures)
	var graph := ContentSet.career_graph(ContentSet.UNLOCKS)
	var gate_only := Career.fresh()
	gate_only.unlocked.append("gate.neon_champion")
	_expect(KitCarry.carries(neon, "league.neon", gate_only, graph) and not KitCarry.carries(neon, "league.neon", gate_only),
		"the League's title gate also shows the title (with the graph that names it)", failures)

static func _ids(entries: Array) -> Array:
	return entries.map(func(e): return String(e.kit.id))

static func _picker(failures: Array[String]) -> void:
	var graph := ContentSet.career_graph(ContentSet.UNLOCKS)
	var house_kits := ContentSet.league_kits("house")
	var fresh := KitCarry.picker("house", house_kits, Career.fresh(), graph)
	_expect(_ids(fresh) == ["kit.house", "kit.tournament"] and fresh[0].open and not fresh[1].open and fresh.all(func(e): return e.own),
		"a fresh Career: House lists its own two kits, the Tournament Kit locked, and no other League's: %s" % str(_ids(fresh)), failures)
	var career := Career.fresh()
	career.championships["league.neon"] = {"wins": 1}
	career.unlocked.append("gate.neon_champion")
	career.records["league.royal"] = {"deep_runs": 10}
	var list := KitCarry.picker("house", house_kits, career, graph)
	_expect(_ids(list) == ["kit.house", "kit.tournament", "kit.neon", "kit.afterglow", "kit.royal"],
		"own kits first, then the carried ones in board order; Salvage's and the Court Kit hidden: %s" % str(_ids(list)), failures)
	_expect(list.slice(2).all(func(e): return e.open and not e.own) and list[2].home_name == "Neon League" and list[4].home_name == "Royal League" and list[3].home_set == "neon",
		"carried kits are open and name their home League", failures)
	var neon := KitCarry.picker("neon", ContentSet.league_kits("neon"), career, graph)
	_expect(_ids(neon) == ["kit.neon", "kit.afterglow", "kit.royal"] and neon[1].own and neon[1].open,
		"Neon lists its kits once, as its own, with the Royal Kit after them: %s" % str(_ids(neon)), failures)
	var slice := KitCarry.picker("slice", house_kits, career, ContentSet.career_graph(ContentSet.SLICE_UNLOCKS))
	_expect(_ids(slice) == ["kit.house", "kit.tournament"], "a set that is not a live League lists only its own kits", failures)

static func _find(failures: Array[String]) -> void:
	_expect(ContentSet.find_kit("kit.court", "house").get("name") == "Court Kit" and ContentSet.find_kit("kit.neon", "neon").get("money") == 6,
		"a kit is found in its own League or another", failures)
	_expect(ContentSet.find_kit("kit.none", "house").is_empty() and ContentSet.league_kits("lab").is_empty(), "an unknown kit is not found; the lab is not a League", failures)
	_expect(ContentSet.LEAGUES.all(func(l): return not ContentSet.league_kits(l).is_empty()), "every live League lists its kits", failures)
