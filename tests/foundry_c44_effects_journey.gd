extends "res://tests/foundry_c44_journey.gd"
## JAVFO3A (W20-16, AV-FO3): DC-FO1's seven items' effects and sounds in the real game,
## on J03C44's run (--content=foundry_c44). J03C44 turns Reduced Motion on, so the
## opener's cues show still; from the Splitter Ball on they are played with motion. The
## fixture's Spark Ball is mechanics_c43's, which has no cue of its own: only its ring.
const EXPECTED := ["ball.counterweight", "pin.tempered", "pin.detonator", "pin.boiler", "charm.molten_core", "ball.splitter", "pin.crucible"]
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

func _split_feature() -> void:
	await Fx.motion_setting(self, false)
	await super._split_feature()

func _champion() -> void:
	await super._champion()
	Fx.cued(self, "JAVFO3A", EXPECTED, ["charm.molten_core"])
