extends "res://tests/foundry_c45_journey.gd"
## JAVFO3B (W20-16, AV-FO3): DC-FO2's fourteen items' effects and sounds in the real
## game, on J03C45's run (--content=foundry_c45): the Flux Coat holds once on the steel and
## at the lump it rolls over, Hot Iron's overheat is explained without a sound, and the
## Rivet rings both its pins. Division 1 shows Reduced Motion; Division 2 on, motion.
const EXPECTED := ["ball.spark", "ball.wrecking", "ball_mod.lead_core", "ball_mod.hot_iron", "ball_mod.flux_coat", "ball_mod.shrapnel_coat", "pin_mod.lead_weight",
	"pin_mod.rivet", "pin_mod.hairline_crack", "pin_mod.heat_sink", "charm.blast_radius", "charm.dead_weight", "charm.clean_hit", "charm.safety_valve"]
const Fx = preload("res://tests/foundry_effects.gd")
var fx := {"seen": {}, "ids": {}, "costs": {}, "rolls": 0}

## slice_journey's wait, which also captures each lane cue's first sighting.
func _wait_for(predicate: Callable, label: String, frames: int = 240) -> bool:
	for i in frames:
		if predicate.call(): return true
		if lab != null and lab.state == "rolling": await Fx.lane(self)
		await process_frame
	if predicate.call(): return true
	_check(false, "Timeout: " + label)
	return false

func _scored() -> Dictionary:
	return await Fx.scored(self, ROLL_FRAMES * 4)

func _mill_opener() -> void:
	await super._mill_opener()
	_check(_holds() == ["groove"], "the Flux Coat cues once on the Rolling Mill, where its straight ball hops the grooves (%s)" % str(_holds()))

func _slag_feature() -> void:
	await super._slag_feature()
	_check(_holds().size() >= 2 and _holds().slice(1).all(func(on): return on == "lump"), "and on the Slag Heap at each lump it rolls over (%s)" % str(_holds()))

func _holds() -> Array:
	return lab.motion.abilities.history.filter(func(e): return e.id == "ball_mod.flux_coat" and e.event == "held").map(func(e): return e.details.on)

func _house_opener() -> void:
	await Fx.motion_setting(self, false)
	await super._house_opener()

func _gauge() -> void:
	await super._gauge()
	var breaks: Array = lab.motion.abilities.history.filter(func(e): return e.event in ["cracked", "after_bank_break"]).map(func(e): return [e.id, e.event])
	_check(not breaks.is_empty() and breaks.all(func(b): return b == ["pin_mod.hairline_crack", "cracked"]), "a Hairline Crack's draw cues it, never as a Glass Pin's break (%s)" % str(breaks))
	Fx.cued(self, "JAVFO3B", EXPECTED, ["ball_mod.hot_iron", "charm.safety_valve"])
