extends RefCounted
## KIT-1 (W18-7, owner 2026-12-08): a kit, once earned, can be chosen in any live
## League. A League's picker lists its own kits first (a locked one names how to earn
## it), then every other live League's kit that carries, marked with its home League.
## Another League's kits that do not carry yet are hidden (owner).
## - A title kit (one with an unlock gate: Tournament, Afterglow, Scrapyard, Court)
##   carries once its gate is held.
## - A starter kit carries after DEEP_RUNS runs in its home League that reach Division
##   4 or later (CareerProfile.DEEP_DIVISION), or after that League's title (owner:
##   "After 10 runs of D4 or more in its league, or a title in its league").
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const DEEP_RUNS := 10

## Whether `kit`, at home in League `league_id`, can be chosen in another League.
## graph: the unlock graph, whose championship gates also show a title.
static func carries(kit: Dictionary, league_id: String, career: Dictionary, graph: Dictionary = {}) -> bool:
	var unlock := String(kit.get("unlock", "initial"))
	if unlock != "initial":
		return unlock in career.get("unlocked", [])
	if title_won(league_id, career, graph):
		return true
	return int(career.get("records", {}).get(league_id, {}).get("deep_runs", 0)) >= DEEP_RUNS

## A title in League `league_id`: a championship win, or one of its title gates held.
static func title_won(league_id: String, career: Dictionary, graph: Dictionary = {}) -> bool:
	if int(career.get("championships", {}).get(league_id, {}).get("wins", 0)) > 0:
		return true
	var gates: Array = graph.get("leagues", {}).get(league_id, {}).get("championship", {}).get("gates", [])
	return gates.any(func(g): return g in career.get("unlocked", []))

## Whether a kit is open in its own League: a starter, or a title kit whose gate is held.
static func open_at_home(kit: Dictionary, career: Dictionary) -> bool:
	var unlock := String(kit.get("unlock", "initial"))
	return unlock == "initial" or unlock in career.get("unlocked", [])

## The picker for `set_id`: [{kit, own, open, home_set, home_league, home_name}], its own
## kits first in spec order, then the other live Leagues' kits that carry, in board
## order. A set outside ContentSet.LEAGUES (the slice, the lab, fixtures) lists only its
## own kits, from `own_kits`.
static func picker(set_id: String, own_kits: Array, career: Dictionary, graph: Dictionary) -> Array:
	var out: Array = []
	var home_league := String(graph.get("league_of_set", {}).get(set_id, ""))
	for kit in own_kits:
		out.append({"kit": kit, "own": true, "open": open_at_home(kit, career), "home_set": set_id, "home_league": home_league,
			"home_name": String(graph.get("leagues", {}).get(home_league, {}).get("name", ""))})
	if set_id not in ContentSet.LEAGUES:
		return out
	var seen := {}
	for entry in out:
		seen[String(entry.kit.get("id", ""))] = true
	for other in ContentSet.LEAGUES:
		if other == set_id: continue
		var league_id := String(graph.get("league_of_set", {}).get(other, ""))
		for kit in ContentSet.league_kits(other):
			var id := String(kit.get("id", ""))
			if seen.has(id) or not carries(kit, league_id, career, graph): continue
			seen[id] = true
			out.append({"kit": kit, "own": false, "open": true, "home_set": other, "home_league": league_id,
				"home_name": String(graph.get("leagues", {}).get(league_id, {}).get("name", other.capitalize() + " League"))})
	return out
