extends RefCounted
const Code = preload("res://src/rules/run_code.gd")
const Sets = preload("res://src/rules/content_set.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var graph := Sets.career_graph(Sets.UNLOCKS)
	var kits := []
	for league in Sets.LEAGUES:
		for kit in Sets.league_kits(league):
			kits.append(kit.id)
	if kits != Code.KITS:
		failures.append("RW1 kits do not match the live Leagues")
	for gate in graph.items_by_gate:
		if gate not in Code.GATES:
			failures.append("RW1 cannot reproduce the %s shop pool" % gate)
	var sample := Code.start("neon", "kit.tournament", 2147483646, [Code.GATES[38], Code.GATES[0]])
	sample.build = "abcdef1"
	var text := "RW1-NEON-TOURNAMENT-2147483646-4000000001-ABCDEF1"
	if not Code.valid(sample) or Code.format_code(sample) != text or Code.parse(" " + text.to_lower() + "\n") != sample:
		failures.append("The portable code changed a seed, carried kit, pool or build")
	if Code.decode_pool(sample.pool) != [Code.GATES[0], Code.GATES[38]] or Code.decode_pool(Code.encode_pool(Code.GATES)) != Code.GATES:
		failures.append("The unlocked shop pool did not round trip")
	for change in [["RW1","RW2"], ["NEON","LAB"], ["TOURNAMENT","UNKNOWN"], ["2147483646","0"],
			["2147483646","2147483647"], ["2147483646","3.2"], ["4000000001","8000000000"],
			["4000000001","1"], ["ABCDEF1","bad"], ["ABCDEF1","ABCDEF1-ABC"]]:
		if not Code.parse(text.replace(change[0], change[1])).is_empty():
			failures.append("Invalid run code accepted (%s)" % str(change))
	var row := sample.merged({"initials": "ABC", "score": 199, "matches": 1})
	if not Code.valid_row(JSON.parse_string(JSON.stringify(row))):
		failures.append("Valid JSON leaderboard row rejected")
	for bad in [{"seed": "123"}, {"initials": "[X]"}, {"matches": 25}, {"build": null},
			{"pool": "400000000z"}, {"score": -1}, {"score": 0.5}, {"version": []}]:
		if Code.valid_row(row.merged(bad, true)):
			failures.append("Invalid leaderboard row accepted (%s)" % str(bad))
	return failures
