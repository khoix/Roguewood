extends "res://tests/foundry_c47_journey.gd"
## JAVFO3D (W20-16, AV-FO3): DC-FO4's nine mastery items' effects and sounds in the real
## game, on J03C47's run (--content=foundry_c47): the Fuse Pin's blast and Chain
## Reaction's each with its ring, and the costs of Momentum and Overtime Shift shown
## without a sound. The opener shows Reduced Motion; from the feature on, motion.
const EXPECTED := ["ball.cannonball", "pin.fuse", "charm.momentum", "charm.heavy_duty", "charm.chain_reaction", "charm.powder_room", "charm.redline", "charm.pressure_cooker", "charm.overtime_shift"]
const Fx = preload("res://tests/foundry_effects.gd")
var fx := {"seen": {}, "ids": {}, "costs": {}, "rolls": 0, "wide": true}

## slice_journey's wait, which also captures each lane cue's first sighting.
func _wait_for(predicate: Callable, label: String, frames: int = 240) -> bool:
	for i in frames:
		if lab != null: Fx.turned(self)
		if predicate.call(): return true
		if lab != null and lab.state == "rolling": await Fx.lane(self)
		await process_frame
	if predicate.call(): return true
	_check(false, "Timeout: " + label)
	return false

func _scored() -> Dictionary:
	return await Fx.scored(self, ROLL_FRAMES * 4)

func _feature() -> void:
	await Fx.motion_setting(self, false)
	await super._feature()

func _gauge() -> void:
	await super._gauge()
	Fx.cued(self, "JAVFO3D", EXPECTED, ["charm.momentum", "charm.overtime_shift"])
