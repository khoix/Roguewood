extends RefCounted
## Roll two has no settled direction, grade or order yet. Compare two explicitly
## labelled examples on a copy of the frame. No throws, inventory or RNG are used.
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Rival = preload("res://src/rules/rival_rules.gd")

static func compare(first: Dictionary, catalogue: Dictionary, loadout: Dictionary, extras: Dictionary,
		context: Dictionary, ball_id: String, rules: Array, forced_spin: float = 0.0) -> Dictionary:
	var standing: Array = first.knockdown_log.standing.map(func(p): return int(p))
	for spot in context.get("regrown", []): # W21-2: pins that grew back stand for roll 2 too
		if int(spot) not in standing: standing.append(int(spot))
	if standing.is_empty() or Rival.single_roll(rules) or context.get("single_roll", false):
		return {}
	standing.sort()
	var preview := {"standing": standing, "active": [], "bonuses": [], "leave": {}, "spare": {},
		"auto_hook": not is_zero_approx(forced_spin), "nudge": {},
		"sweep": rules.any(func(id): return Rival.kind(id) == "clean_sweep")}
	var built := Builder.build(loadout, catalogue, [first, _miss(ball_id, standing, forced_spin)], extras, context)
	if not built.ok: return preview
	var frame: Dictionary = built.frame
	var leave := Rules.resolve(frame)
	if not leave.ok: return preview
	preview.leave = _estimate(leave, rules)
	_standing_effects(preview, built, leave, rules)

	# The frame builder has hydrated the roll's ball, its modification, tactics
	# and growth. Change only the hypothetical outcome on this private frame.
	if standing.size() > 1 and _order_matters(frame): return preview
	var roll: Dictionary = frame.rolls[1]
	roll.fallen_positions = standing.duplicate()
	roll.accuracy = "clean"
	roll.first_fallen = standing.front()
	roll.first_direct = standing.front()
	roll.last_fallen = standing.back()
	roll.order = standing.duplicate()
	roll.direct = [standing.front()]
	var spare := Rules.resolve(frame)
	if spare.ok: preview.spare = _estimate(spare, rules)
	return preview

## Inspect effects that actually fired. Frozen Charms and payouts kept by the
## house must not light up a pin. Use the effect's owner to name modifications.
static func _standing_effects(preview: Dictionary, built: Dictionary, result: Dictionary, rules: Array) -> void:
	var frame: Dictionary = built.frame
	var paid: Array = Rival.paid(rules, result).result.future_effects
	for event in result.events:
		if event.get("trigger", event.phase) == "standing":
			if event.op == "payout" and event not in paid: continue
			var pos := int(event.source.trim_prefix("pin:"))
			if pos not in preview.active: preview.active.append(pos)
			preview.bonuses.append({"id": built.owners[event.source][event.effect_index], "position": pos})
		elif event.phase == "charm":
			var slot := int(event.get("copy_slot", event.source.trim_prefix("charm:")))
			var charm: Dictionary = frame.charms[slot - 1]
			var effect: Dictionary = charm.effects[event.effect_index]
			var per := String(effect.get("per", ""))
			if per.get_slice(":", 0) != "standing" and not effect.get("condition", {}).has("standing_count"):
				continue
			for pin in frame.pins:
				if per.contains(":") and per.get_slice(":", 1) != pin.item_id and per.get_slice(":", 1) not in pin.get("also", []): continue
				if pin.position in preview.standing and pin.position not in preview.active:
					preview.active.append(pin.position)
			var bonus := {"id": charm.item_id, "position": 0}
			if bonus not in preview.bonuses: preview.bonuses.append(bonus)

static func _estimate(result: Dictionary, rules: Array) -> Dictionary:
	return {"value": result.pin_value, "mult": result.mult, "score": Rival.bank(rules, result).score}

## Multiple survivors can fall in different orders, or by contact with one
## another. Withhold a point estimate if those facts can change the result.
static func _order_matters(frame: Dictionary) -> bool:
	if frame.context.get("first_pin_required", false) and frame.rolls[0].fallen_positions.is_empty():
		return true
	# Even an earlier ball can score on the first pin of the entire frame
	# when the opener missed (Scepter).
	var rolls: Array = frame.rolls if frame.rolls[0].fallen_positions.is_empty() else [frame.rolls[1]]
	for owner in frame.pins + frame.charms + rolls:
		for effect in owner.effects:
			if effect.op in ["retrigger", "copy_previous"] or effect.get("per", "") == "toppled_rising": return true
			var when: Dictionary = effect.get("condition", {})
			if when.has("first_hit") or when.has("first_fallen") or when.has("last_fallen"): return true
	# E18-C50: whether a standing Clover Pin pays its luck is drawn as it falls.
	var first: Array = frame.rolls[0].fallen_positions
	return frame.pins.any(func(p): return (int(p.position) not in first or int(p.position) in frame.rolls[1].get("regrown", [])) and p.effects.any(func(e): return e.get("condition", {}).has("chance")))

## A miss with the selected ball and any forced hook. Build it through the normal validated
## report path, without disabling validation for gameplay or altering roll one.
static func _miss(ball: String, standing: Array, spin: float) -> Dictionary:
	var id := "preview-2"
	return {
		"launch": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": 2,
			"start_x": 0.0, "direction_x": 0.0, "direction_forward": 1.0, "power": 0.5,
			"spin": spin, "target_x": 0.0, "ring_radius": 0.3},
		"roll_result": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": 2,
			"fallen_positions": [], "accuracy": "miss"},
		"knockdown_log": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": 2,
			"knockdowns": [], "standing": standing.duplicate(), "gutter": false, "voided_positions": [],
			"target_crossed": false, "target_offset": 0.0, "settle": "settled", "ticks": 1}
	}
