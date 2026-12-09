extends RefCounted
## PERF-9 (the owner's phone log, 2026-12-09): a ball modification's 3D overlay is
## added once to a body outside the tree (the aim ball while the ball rolls), and the
## League board's content is read and checked once, then handed out as a copy.
const ModificationArt = preload("res://src/presentation/modification_art.gd")
const ContentSet = preload("res://src/rules/content_set.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var body := Node3D.new() # outside the tree, as the aim ball is during a roll
	for frame in 5:
		ModificationArt.dress(body, "ball_mod.ballast", "ball.gold")
	var overlays := body.get_children().filter(func(c): return c.get("item_id") == "ball_mod.ballast")
	if overlays.size() != 1:
		failures.append("PERF-9: dressed every frame outside the tree, a ball keeps one Ballast overlay (%d)" % overlays.size())
	ModificationArt.dress(body, "", "ball.gold")
	if body.get_children().any(func(c): return c.get("item_id") == "ball_mod.ballast" and not c.is_queued_for_deletion()):
		failures.append("PERF-9: an undressed ball keeps no overlay")
	body.free()
	# A set is handed out as a copy: changing one does not change the next.
	var first := ContentSet.load_set("royal")
	first.kit = {"id": "changed"}
	first.catalogue.items.clear()
	first.divisions.clear()
	var second := ContentSet.load_set("royal")
	if second.kit.get("id") != "kit.royal" or second.catalogue.items.is_empty() or second.divisions.size() != 8 or not second.errors.is_empty():
		failures.append("PERF-9: each loaded set is its own copy (kit %s, %d items, %d Divisions)" % [second.kit.get("id"), second.catalogue.items.size(), second.divisions.size()])
	var kits := ContentSet.league_kits("royal")
	kits[0]["money"] = 999
	if int(ContentSet.league_kits("royal")[0].get("money", 0)) == 999:
		failures.append("PERF-9: a League's kits are handed out as copies")
	return failures
