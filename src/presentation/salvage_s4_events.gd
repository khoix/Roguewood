extends RefCounted
## Paid repair effects use the effective Rust loadout's exact effect-index owners.
const IDS = ["pin.patched", "pin_mod.patch"]
static func project(event: Dictionary, owners: Dictionary) -> Array:
	var source: String = event.get("source", "")
	var ids: Array = owners.get(source, [])
	var index := int(event.get("effect_index", -1))
	if index < 0 or index >= ids.size() or ids[index] not in IDS: return []
	if event.get("phase", "") != "fallen" or event.get("op", "") != "add_value" or float(event.get("amount", 0)) <= 0: return []
	var cue := event.duplicate(true)
	cue.id = ids[index]
	cue.position = int(source.get_slice(":", 1))
	cue.key = "s4:%s:%s:%d:%d" % [cue.id, source, index, int(event.get("repeat", 0))]
	return [cue]
