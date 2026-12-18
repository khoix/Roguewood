extends RefCounted
## Compact League recap. Credit a scoring step with the change in the running
## score, including any repeats. Keep one counter per source, not a frame history.
const Rules = preload("res://src/rules/frame_rules.gd")
const Rivals = preload("res://src/rules/rival_rules.gd")
const BASES := {"strike": "Strike base", "spare": "Spare base", "open": "Open frame", "accuracy": "Accuracy"}

static func record(data: Dictionary, number: int, built: Dictionary, result: Dictionary, banked: int) -> void:
	if data.is_empty():
		data.merge({"first": number, "points": {}, "total": 0, "order": {}})
	if banked == 0: return # including open frames under Clean Sweep
	data.total = int(data.total) + banked
	# Apply the bank's constraints to every subtotal so gains sum to what
	# actually counted. Neither a capped Mult nor the lost half can win a spot.
	var context: Dictionary = built.frame.context
	var half := bool(context.get("first_pin_required", false)) and int(result.facts.first_fallen) != 1
	var cap := float(context.get("mult_cap", INF))
	var previous := 0
	var plus := {}
	var times := {}
	for event in result.events:
		if event.phase == "bank": break # no after-bank money, transformations or growth
		if event.phase in ["rule", "linked"]: continue # E18-C42: a rivet's pin adds nothing itself
		var id: String
		match event.phase:
			"category": id = result.category
			"accuracy": id = "accuracy"
			"charm":
				var slot := int(String(event.source).get_slice(":", 1))
				id = built.frame.charms[slot - 1].item_id
				# Choose one strong pair for a single comparison on this frame.
				if event.op == "add_mult" and event.amount > plus.get("amount", 0):
					plus = {"id": id, "slot": slot, "amount": event.amount, "op": "+"}
				if event.op == "multiply_mult" and event.amount > times.get("amount", 1):
					times = {"id": id, "slot": slot, "amount": event.amount, "op": "×"}
			_: id = built.owners[event.source][int(event.effect_index)]
		var subtotal := floori(float(event.pin_value) * (0.5 if half else 1.0) * minf(cap, event.mult))
		if subtotal != previous:
			data.points[id] = int(data.points.get(id, 0)) + subtotal - previous
			previous = subtotal
	if not plus.is_empty() and not times.is_empty() and plus.slot != times.slot:
		_compare(data, number, built.frame, banked, plus, times)

## Replay just the pure calculation. Swapping actual slots respects copy targets,
## slot conditions and rival rules, without touching the rack, inventory or RNG.
static func _compare(data: Dictionary, number: int, frame: Dictionary, banked: int, plus: Dictionary, times: Dictionary) -> void:
	var trial := frame.duplicate()
	trial.charms = frame.charms.duplicate()
	trial.charms[plus.slot - 1] = frame.charms[times.slot - 1]
	trial.charms[times.slot - 1] = frame.charms[plus.slot - 1]
	var result := Rules.resolve(trial)
	if not result.ok: return
	var swapped := int(Rivals.bank(frame.context.get("rival_rules", []), result).score)
	var delta := absi(banked - swapped)
	if delta > int(data.order.get("delta", 0)):
		data.order = {"frame": number, "banked": banked, "swapped": swapped, "delta": delta,
			"slots": [plus, times] if plus.slot < times.slot else [times, plus]}

static func summary(data: Dictionary, names: Dictionary) -> Dictionary:
	if data.is_empty(): return {}
	var gains := []
	for id in data.points:
		var points := int(data.points[id])
		if points > 0:
			gains.append({"id": id, "name": names.get(id, BASES.get(id, id)), "points": points})
	gains.sort_custom(func(a, b): return a.id < b.id if a.points == b.points else a.points > b.points)
	var order: Dictionary = data.order.duplicate(true)
	for entry in order.get("slots", []):
		entry.name = names.get(entry.id, entry.id)
	return {"total": int(data.total), "first": int(data.first), "gains": gains.slice(0, 3), "order": order}
