extends RefCounted
## Exact, read-only paid-event projection. Never infer payment from inventory.
const IDS = ["ball.gold", "pin.iron", "pin_mod.spread", "pin_mod.strongbox"]
const Mods = preload("res://src/presentation/modification_events.gd")
static func owners(frame: Dictionary, items: Dictionary, snapshot: Dictionary) -> Dictionary:
	var out := Mods.owners(frame,items,snapshot)
	var loadout: Dictionary = snapshot.get("loadout", {})
	if loadout.is_empty(): return out
	var rules: Array = frame.get("context",{}).get("rival_rules",[])
	var effective := preload("res://src/rules/rival_rules.gd").frame_loadout(rules,loadout,func(id): return items.get(id,{}))
	var mods: Dictionary = effective.get("pin_mods",{})
	for pin in frame.get("pins",[]):
		var extras: Array = [mods.get(int(pin.position),"")]
		for origin in effective.get("pin_mod_links",{}):
			if int(effective.pin_mod_links[origin]) == int(pin.position) and mods.get(origin,"") == "pin_mod.spread": extras.append("pin_mod.spread")
		out["pin:%d" % pin.position] = Mods._joined(Mods.bare(pin),items.get(pin.item_id,{}),extras,items)
	return out

static func project(frame: Dictionary, event: Dictionary, owners_by_source: Dictionary, result: Dictionary) -> Array:
	var source: String = event.get("source","")
	var index := int(event.get("effect_index",-1))
	var ids: Array = owners_by_source.get(source,[])
	if index < 0 or index >= ids.size(): return []
	var id: String = ids[index]
	if id not in IDS or float(event.get("amount",0)) <= 0: return []
	if event.get("op","") == "payout":
		var rules: Array = frame.get("context",{}).get("rival_rules",[])
		var paid := preload("res://src/rules/rival_rules.gd").paid(rules,result)
		if not paid.result.get("future_effects",[]).has(event): return []
	var cue := event.duplicate(true)
	cue.id = id
	cue.position = int(source.get_slice(":",1))
	cue.key = "s2:%s:%s:%s:%d:%d" % [id,source,event.phase,index,int(event.get("repeat",0))]
	cue.first_hit = id == "pin.iron" and bool(event.get("condition",{}).get("first_hit",false))
	return [cue]


const ROLL_IDS = ["ball_mod.ballast", "ball_mod.true_rail"]
static func launch_cue(id: String, launch: Dictionary, applied: Dictionary) -> Dictionary:
	if id not in ROLL_IDS or str(launch.get("launch_id", "")).is_empty(): return {}
	if id == "ball_mod.ballast" and not is_equal_approx(float(applied.get("mass_scale", 1.0)), 1.3): return {}
	if id == "ball_mod.true_rail" and not bool(applied.get("drift_hold", false)): return {}
	return {"id":id, "launch_id":launch.launch_id, "mass_scale":float(applied.get("mass_scale",1.0)), "drift_hold":bool(applied.get("drift_hold",false))}
