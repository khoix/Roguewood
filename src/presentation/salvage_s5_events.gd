extends RefCounted
## W17-2 (AV-S5): read-only projection of the Salvage mastery items' paid resolver events.
## The resolver emits an event only when its condition holds and its count is above zero,
## so a projected cue is always a real payment; nothing here rescores or reads inventory.
const IDS = ["pin.alloy", "pin_mod.shared", "consumable.rebuild", "charm.mixed_bag", "charm.full_kit",
	"charm.mended", "charm.rust_proof", "charm.scrap_pile"]
## The rack-map highlight follows these counted pins (see ability_director).
const COUNTED = ["charm.full_kit", "charm.mended"]

static func project(frame: Dictionary, event: Dictionary, owners: Dictionary) -> Array:
	var source: String = event.get("source", "")
	var index := int(event.get("effect_index", -1))
	var ids: Array = owners.get(source, [])
	var id := ""
	if source.begins_with("charm:"):
		id = preload("res://src/presentation/ability_events.gd").owner(frame, source)
	elif index >= 0 and index < ids.size(): id = ids[index]
	if id not in IDS or float(event.get("amount", 0)) <= 0: return []
	# The Alloy Pin's flat +10 stays quiet; its cue is the per-material payment.
	if id == "pin.alloy" and event.get("per", "") != "materials": return []
	var modified: Array = []
	for pin in frame.get("pins", []):
		if bool(pin.get("modified", false)): modified.append(int(pin.position))
	modified.sort()
	var cue := event.duplicate(true)
	cue.id = id
	cue.position = int(source.get_slice(":", 1)) if not source.begins_with("charm:") else 0
	cue.key = "s5:%s:%s:%s:%d:%d" % [id, source, event.get("phase", ""), index, int(event.get("repeat", 0))]
	cue.modified = modified.size()
	cue.positions = []
	match id:
		"pin_mod.shared":
			for q in preload("res://src/rules/frame_rules.gd").NEIGHBOURS.get(cue.position, []):
				if int(q) in modified: cue.positions.append(int(q))
		"charm.full_kit", "charm.mended", "consumable.rebuild":
			cue.positions = modified.duplicate()
	return [cue]
