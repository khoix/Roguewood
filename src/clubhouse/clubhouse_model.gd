extends RefCounted
## What the Clubhouse shows (E16, design §16), computed from the Career, the
## validated unlock graph and the catalogue. Pure: no nodes, files or writes, so
## unit tests check every view, and the screen only lays these rows out.
##
## Views:
## - board:    each League with its access, record, titles and trophy;
## - binder:   every collectible item as Locked, Available, Discovered or Mastered,
##             with what unlocks it and its history;
## - trophies: League titles, mastery ribbons, rival plaques and club decorations,
##             each earned or still to earn;
## - goals:    every mastery objective with its League, progress, the items it wins and
##             whether it is tracked;
## - latest:   the most recent unlocks, newest first.
## Every visual slot names a stable asset ID; ClubhouseArt draws the file when one
## exists and a marked placeholder otherwise (E16-ART supplies the files).
const Career = preload("res://src/persistence/career_profile.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
## Categories a player collects; boss rules appear on rival plaques instead.
const BINDER_CATEGORIES := ["ball", "pin", "charm", "consumable", "ball_mod", "pin_mod", "shop_upgrade", "kit"]
const CATEGORY_NAMES := {"ball": "Balls", "pin": "Pins", "charm": "Charms", "consumable": "Tactical", "ball_mod": "Ball Mods",
	"pin_mod": "Pin Mods", "shop_upgrade": "Upgrades", "kit": "Kits"}
const STATE_NAMES := {"locked": "Locked", "available": "Available", "discovered": "Discovered", "mastered": "Mastered"}

## Asset ID for a Clubhouse slot: trophy.<league>, ribbon.<objective>, plaque.<rival>,
## deco.<name>, card.<item id> (unless the catalogue names the item's card art).
static func asset_id(kind: String, id: String) -> String:
	var tail := id.get_slice(".", 1) if id.contains(".") else id
	match kind:
		"trophy": return "trophy." + tail
		"ribbon": return "ribbon." + tail
		"plaque": return "plaque." + tail
		"card": return "card." + id
	return id

## Who or what awards a gate, in the player's words.
static func source_text(graph: Dictionary, source: String) -> String:
	if source.begins_with("mastery:") or source.begins_with("mastery."):
		var objective_id := source.trim_prefix("mastery:")
		for objective in graph.get("objectives", []):
			if objective.id == objective_id:
				return "Complete %s: %s" % [objective.name, objective.text]
		return "Complete a mastery goal"
	if source.begins_with("championship:") or graph.get("leagues", {}).has(source):
		var league_id := source.trim_prefix("championship:")
		return "Win the %s" % graph.leagues.get(league_id, {}).get("name", league_id)
	if not source.contains(":"):
		return "A rival's first clear"
	var rival_id := source.get_slice(":", 1)
	var rival: Dictionary = graph.get("rivals", {}).get(rival_id, {})
	var league: String = graph.get("leagues", {}).get(rival.get("league", ""), {}).get("name", "")
	return "Beat %s%s" % [rival.get("name", rival_id), " (%s)" % league if not league.is_empty() else ""]

## What a locked item waits for: one line per gate, each naming its sources.
static func requirement(graph: Dictionary, item: Dictionary) -> String:
	var lines: Array = []
	for gate in item.get("unlock", {}).get("prerequisites", []):
		lines.append(_sources_text(graph, gate))
	return "; ".join(lines)

## A gate's sources, each named once: a rival who recurs in later Divisions (E22-L01)
## awards the same gate from every Division it bosses.
static func _sources_text(graph: Dictionary, gate: String) -> String:
	var texts: Array = []
	for source in graph.get("gates", {}).get(gate, {}).get("sources", []):
		var text := source_text(graph, source)
		if text not in texts:
			texts.append(text)
	return " or ".join(texts)

## The Leagues this game can play: those whose content set is in `sets` (all of them
## when `sets` is empty). UI-37 (owner, 2026-11-21): a League the board does not offer,
## like the provisional House Campaign outside the test slice, has no record or trophy.
static func leagues(graph: Dictionary, sets: Array = []) -> Array:
	return graph.get("leagues", {}).keys().filter(func(id): return sets.is_empty() or graph.leagues[id].get("content_set", "") in sets)

static func board(career: Dictionary, graph: Dictionary, sets: Array = []) -> Array:
	var rows: Array = []
	for league_id in leagues(graph, sets):
		var league: Dictionary = graph.leagues[league_id]
		var record: Dictionary = career.records.get(league_id, {})
		rows.append({"id": league_id, "name": league.name, "content_set": league.content_set,
			"access": _access(career, graph, league_id),
			"attempts": int(record.get("attempts", 0)), "best_division": int(record.get("best_division", 0)),
			"best_total": int(record.get("best_total", 0)), "best_frame": int(record.get("best_frame", 0)),
			"practice_best_frame": int(record.get("practice_best_frame", 0)),
			"titles": int(career.championships.get(league_id, {}).get("wins", 0)), "trophy": asset_id("trophy", league_id)})
	return rows

static func _access(career: Dictionary, graph: Dictionary, league_id: String) -> String:
	var league: Dictionary = graph.leagues[league_id]
	var records: Dictionary = career.get("records", {})
	if UnlockGraph.league_open(league, career.unlocked, records):
		return ""
	var missing: Array = league.access.filter(func(g): return g not in career.unlocked)
	var needed := UnlockGraph.access_needed(league)
	var text := "Locked: " + "; ".join(missing.map(func(g): return _sources_text(graph, g)))
	if needed < league.access.size():
		# KIT-1: "any 2 of the first 3 titles": how many more, then the choices.
		var held: int = league.access.size() - missing.size()
		text = "Locked: %d %sof these: %s" % [needed - held, "more " if held > 0 else "", "; ".join(missing.map(func(g): return _sources_text(graph, g)))]
	# LEAGUE-ACCESS (owner, 2026-12-22): or reach a Division in enough of its Leagues.
	var reach: Dictionary = league.get("access_reach", {})
	if not reach.is_empty():
		var done := UnlockGraph.reached(league, records)
		var left: Array = reach.leagues.filter(func(id): return id not in done)
		text += ". Or reach Division %d in %s%d %sof %s" % [int(reach.division), "any " if done.is_empty() else "", int(reach.count) - done.size(), "more " if not done.is_empty() else "",
			_listed(left.map(func(id): return "the " + String(graph.leagues.get(id, {}).get("name", id))))]
	return text

## One line per League for the board.
static func record_line(row: Dictionary) -> String:
	if row.attempts == 0 and row.practice_best_frame == 0:
		return "%s · Not played yet" % row.name
	var text := "%s · %d Run%s · Best Division %d · Best total %d · Best frame %d · %d Title%s" % [row.name, row.attempts,
		"" if row.attempts == 1 else "s", row.best_division, row.best_total, row.best_frame, row.titles, "" if row.titles == 1 else "s"]
	if row.practice_best_frame > 0:
		text += " · Practice best frame %d" % row.practice_best_frame
	return text

## Binder entries in catalogue order. category "" lists every collectible category.
static func binder(career: Dictionary, graph: Dictionary, catalogue: Dictionary, category: String = "") -> Array:
	var out: Array = []
	for item in catalogue.get("items", []):
		if item.category not in BINDER_CATEGORIES or (not category.is_empty() and item.category != category):
			continue
		var state := Career.collection_state(career, item)
		var history: Dictionary = career.items.get(item.id, {})
		var card: String = String(item.get("assets", {}).get("card", ""))
		out.append({"id": item.id, "name": item.name, "category": item.category, "rarity": item.rarity, "state": state,
			"requirement": requirement(graph, item) if state == "locked" else "",
			"attempts": int(history.get("attempts", 0)), "league_wins": int(history.get("league_wins", 0)),
			"asset": card if not card.is_empty() else asset_id("card", item.id)})
	return out

## Counts per state across the binder, for the header.
static func binder_counts(entries: Array) -> Dictionary:
	var counts := {"locked": 0, "available": 0, "discovered": 0, "mastered": 0}
	for entry in entries:
		counts[entry.state] += 1
	return counts

## Detail text for one binder entry (the inspect view).
static func inspect(entry: Dictionary, catalogue: Dictionary) -> String:
	var item: Dictionary = {}
	for candidate in catalogue.get("items", []):
		if candidate.id == entry.id:
			item = candidate
	var lines: Array = ["%s · %s %s · %s" % [entry.name, String(entry.rarity).capitalize(), CATEGORY_NAMES.get(entry.category, entry.category).trim_suffix("s"), STATE_NAMES[entry.state]]]
	match entry.state:
		"locked":
			lines.append("Unlock: " + String(entry.requirement).trim_suffix(".") + ". It then joins the pool from your next run.")  # a goal's text ends in its own full stop
		"available":
			lines.append("In the pool. Not owned in a run yet.")
		_:
			lines.append("Owned in %d run%s and %d League win%s." % [entry.attempts, "" if entry.attempts == 1 else "s", entry.league_wins, "" if entry.league_wins == 1 else "s"])
	if entry.state == "discovered":
		lines.append("Win a League with it in your build to master it.")
	if not String(item.get("downside", "")).is_empty():
		lines.append("Tradeoff: " + item.downside)
	return "\n".join(lines)

## Shelf slots: titles, ribbons, plaques, then decorations.
static func trophies(career: Dictionary, graph: Dictionary, sets: Array = []) -> Array:
	var out: Array = []
	for league_id in leagues(graph, sets):
		var wins := int(career.championships.get(league_id, {}).get("wins", 0))
		out.append({"kind": "trophy", "id": league_id, "name": "%s Title" % graph.leagues[league_id].name, "earned": wins > 0,
			"detail": ("Won %d time%s" % [wins, "" if wins == 1 else "s"]) if wins > 0 else "Win the %s" % graph.leagues[league_id].name,
			"asset": asset_id("trophy", league_id)})
	for objective in graph.get("objectives", []):
		var done: bool = career.mastery.has(objective.id)
		out.append({"kind": "ribbon", "id": objective.id, "name": "%s Ribbon" % objective.name, "earned": done,
			"detail": objective.reward if done else objective.text, "asset": asset_id("ribbon", objective.id)})
	var rival_ids: Array = graph.get("rivals", {}).keys()
	rival_ids.sort()
	for rival_id in rival_ids:
		var rival: Dictionary = graph.rivals[rival_id]
		if not rival.plaque:
			continue
		var cleared: bool = career.first_clears.has(rival_id)
		out.append({"kind": "plaque", "id": rival_id, "name": "%s Plaque" % rival.name, "earned": cleared,
			"detail": "First cleared" if cleared else source_text(graph, rival.league + ":" + rival_id), "asset": asset_id("plaque", rival_id)})
	for cosmetic in graph.get("cosmetics", []):
		var earned := milestone_count(career, cosmetic.requires.keys()[0]) >= int(cosmetic.requires.values()[0])
		out.append({"kind": "decoration", "id": cosmetic.id, "name": cosmetic.name, "earned": earned,
			"detail": cosmetic.get("text", "") if earned else _milestone_text(cosmetic.requires), "asset": cosmetic.id})
	return out

## UI-92 (owner, 2026-12-07: "use the record/reward sections to actually clarify when
## and how the award was won. Maybe even include a nice quote from the relevant
## rival"): what a trophy-case piece's preview says, beyond its name and picture,
## with nothing that repeats the name or the earned look. Returns {meta (a short
## line under the name), tiles ([value, caption]), boxes ([{name, caption, body,
## earned}]), progress ({now, of, note}, or empty), quote ({rival, mood}, or empty:
## the screen picks the rival's line; UI-93: only on a piece won)}.
static func story(slot: Dictionary, career: Dictionary, graph: Dictionary) -> Dictionary:
	var out := {"meta": "", "tiles": [], "boxes": [], "progress": {}, "quote": {}}
	var earned: bool = slot.get("earned", false)
	var add_box := func(node: String, caption: String, body: String) -> void:
		if not body.is_empty():
			out.boxes.append({"name": node, "caption": caption, "body": body, "earned": earned})
	match String(slot.kind):
		"trophy":
			var league_id: String = slot.id
			var league: Dictionary = graph.leagues.get(league_id, {})
			var champion: Dictionary = graph.get("champions", {}).get(league_id, {})
			var divisions := int(champion.get("division", 0))
			var record: Dictionary = career.get("records", {}).get(league_id, {})
			var won: Dictionary = career.get("championships", {}).get(league_id, {})
			out.meta = ("%d Divisions" % divisions) if divisions > 0 else ""
			if earned:
				var wins := int(won.get("wins", 0))
				out.tiles = [[str(wins), "Title" if wins == 1 else "Titles"], [str(int(record.get("attempts", 0))), "Runs"],
					[str(int(record.get("best_total", 0))), "Best Total"]]
				var when := "First won on run %d of your Career" % int(won.get("first_attempt", 0))
				if wins > 1:
					when += ", most recently on run %d" % int(won.get("last_attempt", 0))
				var how := ""
				if not champion.is_empty():
					how = ", beating %s in the final Division" % graph.rivals.get(champion.rival, {}).get("name", champion.rival)
				add_box.call("SheetStory", "Record", when + how + ".")
			else:
				var parts: Array = ["Clear all %d Divisions" % divisions if divisions > 0 else "Clear every Division"]
				if not champion.is_empty():
					parts.append("then beat %s" % graph.rivals.get(champion.rival, {}).get("name", champion.rival))
				add_box.call("SheetStory", "To earn", ", ".join(parts) + ".")
				if int(record.get("attempts", 0)) > 0 and divisions > 0:
					out.progress = {"now": mini(int(record.get("best_division", 0)), divisions), "of": divisions,
						"note": "Best Division in %d run%s" % [int(record.attempts), "" if int(record.attempts) == 1 else "s"]}
			add_box.call("SheetReward", "Opened" if earned else "Opens", gate_rewards(graph, league.get("championship", {}).get("gates", [])))
			if earned and not champion.is_empty(): # UI-93: a line only once the title is won
				out.quote = {"rival": champion.rival, "mood": "defeated"}
		"plaque":
			var rival: Dictionary = graph.get("rivals", {}).get(slot.id, {})
			var league_name: String = graph.leagues.get(rival.get("league", ""), {}).get("name", "")
			out.meta = "%s · Division %d" % [league_name, int(rival.get("division", 1))] if not league_name.is_empty() else ""
			if earned:
				var clear: Dictionary = career.get("first_clears", {}).get(slot.id, {})
				var run := int(clear.get("career_attempt", 0))
				add_box.call("SheetStory", "Record", "First beaten on run %d of your Career." % run if run > 0 else "Beaten in an early Career.")
			else:
				add_box.call("SheetStory", "To earn", "Beat %s in Division %d of the %s." % [rival.get("name", slot.id), int(rival.get("division", 1)), league_name])
			var gates: Array = []
			for gate in graph.get("gates", {}):
				if "%s:%s" % [rival.get("league", ""), slot.id] in graph.gates[gate].get("sources", []):
					gates.append(gate)
			add_box.call("SheetReward", "Opened" if earned else "Opens", gate_rewards(graph, gates))
			if earned:
				out.quote = {"rival": slot.id, "mood": "defeated"}
		"ribbon":
			for objective in graph.get("objectives", []):
				if objective.id != slot.id:
					continue
				out.meta = "Career goal" if objective.scope == "career" else "One-run goal"
				if earned:
					var run := int(career.get("mastery", {}).get(objective.id, {}).get("career_attempt", 0))
					add_box.call("SheetStory", "Record", "%s Done on run %d of your Career." % [objective.text, run] if run > 0 else String(objective.text))
				else:
					add_box.call("SheetStory", "To earn", objective.text)
					out.progress = {"now": mini(Career.progress(career, objective, 0), int(objective.threshold)), "of": int(objective.threshold),
						"note": "In one run" if objective.scope == "attempt" else "Across your Career"}
				add_box.call("SheetReward", "Opened" if earned else "Opens", gate_rewards(graph, objective.gates))
		"decoration":
			out.meta = "Clubhouse decoration"
			for cosmetic in graph.get("cosmetics", []):
				if cosmetic.id != slot.id:
					continue
				var kind: String = cosmetic.requires.keys()[0]
				var n := int(cosmetic.requires.values()[0])
				if earned:
					add_box.call("SheetStory", "Installed", "%s Earned %s." % [cosmetic.get("text", ""), _milestone_past(kind, n)])
				else:
					add_box.call("SheetStory", "To earn", _milestone_text(cosmetic.requires) + ".")
					out.progress = {"now": mini(milestone_count(career, kind), n), "of": n, "note": ""}
	return out

## What a set of gates opens, in the player's words: the items that join the shop
## pool, and any League they give access to.
static func gate_rewards(graph: Dictionary, gates: Array) -> String:
	var names: Array = []
	var leagues_opened: Array = []
	var leagues_toward: Array = []
	for gate in gates:
		for id in graph.get("items_by_gate", {}).get(gate, []):
			var name := _item_name(graph, id)
			if name not in names:
				names.append(name)
		for league_id in graph.get("leagues", {}):
			var league: Dictionary = graph.leagues[league_id]
			if gate not in league.get("access", []):
				continue
			# KIT-1: a gate that is one of several needed only counts toward the League.
			var into: Array = leagues_opened if UnlockGraph.access_needed(league) <= 1 else leagues_toward
			if league.name not in into:
				into.append(league.name)
	var parts: Array = []
	if not names.is_empty():
		parts.append("%s for the shop" % _listed(names))
	if not leagues_opened.is_empty():
		parts.append("the %s" % _listed(leagues_opened))
	if not leagues_toward.is_empty():
		parts.append("a step toward the %s" % _listed(leagues_toward))
	return (_listed(parts) + ".") if not parts.is_empty() else ""

static func _listed(words: Array) -> String:
	if words.size() <= 1:
		return "".join(words)
	return "%s and %s" % [", ".join(words.slice(0, words.size() - 1)), words[-1]]

static func _milestone_past(kind: String, n: int) -> String:
	match kind:
		"first_clears": return "with your first rival clear" if n == 1 else "for clearing %d rivals" % n
		"mastery": return "with your first mastery goal" if n == 1 else "for %d mastery goals" % n
	return "with your first League title" if n == 1 else "for %d League titles" % n

static func milestone_count(career: Dictionary, kind: String) -> int:
	match kind:
		"first_clears": return career.first_clears.size()
		"mastery": return career.mastery.size()
		"championships":
			var titles := 0
			for entry in career.championships.values():
				titles += int(entry.wins)
			return titles
	return 0

static func _milestone_text(requires: Dictionary) -> String:
	var n := int(requires.values()[0])
	match requires.keys()[0]:
		"first_clears": return "Clear %d rival%s for the first time" % [n, "" if n == 1 else "s"]
		"mastery": return "Complete %d mastery goal%s" % [n, "" if n == 1 else "s"]
	return "Win %d League title%s" % [n, "" if n == 1 else "s"]

## Every objective with progress (Career totals, or 0 for a single-attempt goal
## between attempts) and its tracked flag.
static func goals(career: Dictionary, graph: Dictionary) -> Array:
	var out: Array = []
	for objective in graph.get("objectives", []):
		var done: bool = career.mastery.has(objective.id)
		var league: String = objective.get("league", "league.house")
		var items: Array = []
		for gate in objective.gates:
			for id in graph.get("items_by_gate", {}).get(gate, []): items.append({"id": id, "name": _item_name(graph, id)})
		out.append({"id": objective.id, "name": objective.name, "text": objective.text, "reward": objective.reward, "done": done,
			"progress": mini(Career.progress(career, objective, 0), int(objective.threshold)), "threshold": int(objective.threshold),
			"scope": objective.scope, "tracked": objective.id in career.get("tracked", []), "asset": asset_id("ribbon", objective.id),
			"league": league, "league_name": graph.get("leagues", {}).get(league, {}).get("name", "House League"), "items": items,
			"done_on": int(career.mastery.get(objective.id, {}).get("career_attempt", 0))})
	return out

## The newest unlocks first: {gate, name, text}.
static func latest(career: Dictionary, graph: Dictionary, limit: int = 3) -> Array:
	var out: Array = []
	var gates: Array = career.unlocked.duplicate()
	gates.reverse()
	for gate in gates.slice(0, limit):
		var items: Array = graph.get("items_by_gate", {}).get(gate, [])
		var names: Array = items.map(func(id): return _item_name(graph, id))
		var source: String = String(career.awards.get(gate, {}).get("source", ""))
		var how := source_text(graph, source)
		var text: String = "%s: %s join%s the shop pool from your next run." % [how, ", ".join(names), "s" if names.size() == 1 else ""] \
			if not names.is_empty() else "%s: %s." % [how, graph.get("gates", {}).get(gate, {}).get("name", gate)]
		# UI-9: the board shows each unlock as its items' pictures and names over how it was won.
		out.append({"gate": gate, "name": graph.get("gates", {}).get(gate, {}).get("name", gate), "text": text, "items": items.duplicate(), "item_names": names, "how": how,
			"asset": _item_card(graph, items[0]) if not items.is_empty() else award_asset(graph, source)})
	return out

## UI-95 (owner, 2026-12-10: "Should the house cleared one have an icon?"): an unlock
## that adds no item shows what it awarded: a rival's first clear its plaque, a title
## the League's trophy, a goal its ribbon ("" where there is none).
static func award_asset(graph: Dictionary, source: String) -> String:
	if source.begins_with("mastery:") or source.begins_with("mastery."):
		return asset_id("ribbon", source.trim_prefix("mastery:"))
	if source.begins_with("championship:") or graph.get("leagues", {}).has(source):
		return asset_id("trophy", source.trim_prefix("championship:"))
	if source.contains(":"):
		var rival_id := source.get_slice(":", 1)
		var rival: Dictionary = graph.get("rivals", {}).get(rival_id, {})
		if rival.get("plaque", false): return asset_id("plaque", rival_id)
		if not String(rival.get("league", "")).is_empty(): return asset_id("trophy", rival.league)
	return ""

static func _item_card(graph: Dictionary, id: String) -> String:
	for item in graph.get("catalogue", {}).get("items", []):
		if item.id == id:
			var card: String = String(item.get("assets", {}).get("card", ""))
			return card if not card.is_empty() else asset_id("card", id)
	return asset_id("card", id)

static func _item_name(graph: Dictionary, id: String) -> String:
	for item in graph.get("catalogue", {}).get("items", []):
		if item.id == id:
			return item.name
	return id
