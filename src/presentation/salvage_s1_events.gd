extends RefCounted
## Read-only projection of resolver events, including the existing payout filter.
const IDS = ["pin.chain", "pin.polished", "pin_mod.copper_coating", "ball.rebuilt", "ball_mod.title_weld", "charm.carbon_copy"]
static func project(frame: Dictionary, event: Dictionary, owners: Dictionary, result: Dictionary) -> Array:
	var source: String = event.get("source", "")
	var index := int(event.get("effect_index", -1))
	var ids: Array = owners.get(source, [])
	var id := ""
	if source.begins_with("charm:"):
		id = preload("res://src/presentation/ability_events.gd").owner(frame, source)
	elif index >= 0 and index < ids.size(): id = ids[index]
	if id not in IDS or float(event.get("amount", 0)) <= 0: return []
	var rules: Array = frame.get("context", {}).get("rival_rules", [])
	if event.get("op", "") == "payout":
		var paid := preload("res://src/rules/rival_rules.gd").paid(rules, result)
		if not paid.result.get("future_effects", []).has(event): return []
	var cue := event.duplicate(true)
	cue.id = id
	cue.key = "s1:%s:%s:%s:%d:%d" % [id, source, event.phase, index, int(event.get("repeat", 0))]
	cue.position = int(source.get_slice(":", 1))
	cue.positions = []
	cue.resisted_dull = id == "pin.polished" and "boss_rule.dull_pins" in rules
	if id == "pin.chain" and event.get("per", "") == "fallen_neighbours":
		var fallen: Array = preload("res://src/presentation/house_tactical_events.gd").fallen_positions(frame)
		for position in preload("res://src/rules/frame_rules.gd").NEIGHBOURS.get(cue.position, []):
			if position in fallen: cue.positions.append(position)
	return [cue]
